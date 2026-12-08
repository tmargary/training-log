const WORKOUT_RECORD_FORMAT = 1;
const MAX_WORKOUT_HISTORY = 8;

export function readWorkoutRecord(value, uploadedAt = null) {
  if (value?._workoutJournal?.format === WORKOUT_RECORD_FORMAT) {
    const {_workoutJournal:journal,...workout} = value;
    return {...journal,current:journal.deletedAt ? null : workout};
  }
  return {format:WORKOUT_RECORD_FORMAT, current:value, at:uploadedAt, revision:0, history:[]};
}

function isSameWorkout(a, b) {
  return JSON.stringify(a) === JSON.stringify(b);
}

function countCompletedSets(workout) {
  return (workout?.exercises || []).reduce((total, exercise) =>
    total + (exercise.sets || []).filter(set => set?.done).length, 0);
}

export function workoutChange(record, operation, at) {
  const {current, history} = record;
  const {workout, deleting, baseToken, deleteStatus, snapshot} = operation;
  if ((deleting && record.deletedAt) || (!deleting && isSameWorkout(current, workout))) return {status:'saved', record};
  if (deleting) {
    if (current?.status === 'done' && (deleteStatus !== 'done' || baseToken !== (current.saveToken || ''))) {
      return {status:'conflict', record};
    }
    const recoverable = countCompletedSets(snapshot) > countCompletedSets(current) && current?.status !== 'done'
      ? snapshot : current;
    const entry = recoverable ? [{at:record.at ?? at, reason:'removed', workout:recoverable}] : [];
    return {status:'saved', record:{...record, current:null, deletedAt:at, at,
      revision:record.revision + 1, history:[...entry,...history].slice(0,MAX_WORKOUT_HISTORY)}};
  }

  const replacesCompleted = current?.status === 'done' && workout.status === 'done';
  const currentToken = current?.saveToken || '';
  const validRevision = baseToken === currentToken &&
    typeof workout.saveToken === 'string' && workout.saveToken.trim() !== '' && workout.saveToken !== currentToken;
  if (record.deletedAt || (replacesCompleted && !validRevision)) {
    const reason = record.deletedAt ? 'removed-workout-conflict' : 'completed-workout-conflict';
    // Keep the competing copy and return a conflict so the client never reports it as the active cloud version.
    if (history.some(entry => entry.reason === reason && isSameWorkout(entry.workout,workout))) return {status:'conflict', record};
    const nextHistory = [...history];
    nextHistory.splice(record.deletedAt && history[0]?.reason === 'removed' ? 1 : 0,0,{at,reason,workout});
    return {status:'conflict', record:{...record, history:nextHistory.slice(0,MAX_WORKOUT_HISTORY)}};
  }
  if (current?.status === 'done' && workout.status === 'active') return {status:'superseded', record};

  const entry = current ? [{at:record.at ?? at, reason:'previous-save', workout:current}] : [];
  return {status:'saved', record:{...record, current:workout, at,
    revision:record.revision + 1, history:[...entry,...history].slice(0,MAX_WORKOUT_HISTORY)}};
}

export async function changeStoredWorkout(bucket, path, operation) {
  for (let attempt = 0; attempt < 5; attempt++) {
    const object = await bucket.get(path);
    const record = readWorkoutRecord(object ? await object.json() : null,object?.uploaded?.toISOString());
    const result = workoutChange(record,operation,new Date().toISOString());
    if (result.record === record) return result;
    const onlyIf = object ? {etagMatches:object.etag} : new Headers({'If-None-Match':'*'});
    const {current,...journal} = result.record;
    // Keep the current workout at the top level for older releases reading the same bucket.
    const stored = {...(current || {id:path.split('/').at(-1),status:'removed'}),_workoutJournal:journal};
    const written = await bucket.put(path,JSON.stringify(stored),{onlyIf,httpMetadata:{contentType:'application/json'}});
    if (written !== null) return result;
  }
  return {status:'retry'};
}
