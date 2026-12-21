/* Workout records stay plain JSON. A sequence is built for one render or action. */
function findSlot(id, preferredLayout){
  for (const name of [preferredLayout,'full','pdf']) {
    const layout = LAYOUTS[name];
    if (!layout) continue;
    for (const day of ORDER) {
      const slot = layout[day]?.slots.find(entry => entry.id === id || (ALTS[entry.id] || []).includes(id));
      if (slot) return slot;
    }
  }
  return null;
}

function slotOf(record, exercise, settings){
  if (exercise.prescription) return exercise.prescription;
  const layout = LAYOUTS[record.layout] || layoutOf(settings);
  return layout[record.day]?.slots.find(slot => slot.id === exercise.slot)
    || findSlot(exercise.slot,record.layout)
    || {id:exercise.slot,sets:3,lo:8,hi:12,rir:[1,2],rest:90,why:''};
}

function workoutBlocks(record, settings){
  const routine = (LAYOUTS[record.layout] || layoutOf(settings))[record.day];
  const exercises = record.exercises || [];
  const blocks = [];
  exercises.forEach((exercise,ei) => {
    const last = blocks.at(-1);
    if (exercise.g && last?.g === exercise.g) last.members.push(ei);
    else blocks.push({g:exercise.g || '#' + ei,members:[ei]});
  });
  return blocks.map((block,index) => {
    const meta = block.members.length > 1
      ? {t:'superset',rest:90,go:20,...routine?.groups?.[block.g]}
      : {t:'single',rest:rxFor(slotOf(record,exercises[block.members[0]],settings),record.week,settings).rest,go:0};
    return {...block,letter:String.fromCharCode(65 + index),meta};
  });
}

function workoutMemberRounds(exercise){
  const rounds = [], drops = [];
  (exercise.sets || []).forEach((set,si) => {
    if (!set) return;
    const position = {si,drop:!!set.drop};
    if (set.drop) drops.push(position);
    else rounds.push([position]);
  });
  if (drops.length) {
    if (rounds.length) rounds.at(-1).push(...drops);
    else rounds.push(drops);
  }
  return rounds;
}

class WorkoutSequence {
  #record;
  #positions;

  constructor(record, settings){
    this.#record = record;
    this.blocks = workoutBlocks(record,settings);
  }

  get positions(){
    if (this.#positions) return this.#positions;
    const positions = [];
    this.blocks.forEach((block,bi) => {
      const rounds = block.members.map(ei => workoutMemberRounds(this.#record.exercises[ei]));
      const count = Math.max(...rounds.map(member => member.length));
      for (let round = 0; round < count; round++) {
        block.members.forEach((ei,member) => {
          for (const set of rounds[member][round] || []) positions.push({ei,si:set.si,bi,round,drop:set.drop});
        });
      }
    });
    this.#positions = positions;
    return positions;
  }

  #isPending(position){
    return !this.#record.exercises[position.ei].sets[position.si].done;
  }

  pending(){
    return this.positions.filter(position => this.#isPending(position));
  }

  openRound({bi,round}){
    return this.positions.filter(position => position.bi === bi && position.round === round && this.#isPending(position));
  }

  next(){
    const record = this.#record;
    if (record.ptr) {
      const aimed = this.positions.find(({ei,si}) => ei === record.ptr.ei && si === record.ptr.si);
      if (aimed && this.#isPending(aimed)) return aimed;
    }
    let latest;
    (record.exercises || []).forEach((exercise,ei) => (exercise.sets || []).forEach((set,si) => {
      if (set?.done && set.at && (!latest || set.at >= latest.at)) latest = {ei,si,at:set.at};
    }));
    return latest ? this.after(latest.ei,latest.si).next : this.pending()[0] || null;
  }

  after(ei, si){
    const positions = this.positions;
    const i = positions.findIndex(position => position.ei === ei && position.si === si);
    const pending = position => this.#isPending(position);
    return {
      cur:positions[i] || null,
      next:positions.slice(i+1).find(pending) || positions.slice(0,Math.max(0,i)).find(pending) || null,
    };
  }

  labelFor(ei){
    const block = this.blocks.find(entry => entry.members.includes(ei));
    if (!block) return '';
    return block.letter + (block.members.length > 1 ? block.members.indexOf(ei) + 1 : '');
  }
}

function canRemoveWorkoutSet(set,hold){
  return !!set && hold?.set !== set;
}

function removeWorkoutSet(draft,ei,si,hold){
  const exercise = draft?.exercises[ei];
  if (!canRemoveWorkoutSet(exercise?.sets[si],hold)) return false;
  exercise.sets.splice(si,1);
  if (draft.ptr?.ei === ei) {
    if (draft.ptr.si === si) delete draft.ptr;
    else if (draft.ptr.si > si) draft.ptr.si--;
  }
  return true;
}

function removeWorkoutExercise(draft,ei){
  const exercise = draft?.exercises[ei];
  if (!exercise) return null;
  draft.exercises.splice(ei,1);
  if (draft.ptr?.ei === ei) delete draft.ptr;
  else if (draft.ptr?.ei > ei) draft.ptr.ei--;
  return exercise;
}

function workoutRestSeconds(exercise, fallback){
  return Number.isInteger(exercise.restSeconds) && exercise.restSeconds >= 15 && exercise.restSeconds <= 600
    ? exercise.restSeconds : fallback;
}

function countDone(record){
  return (record.exercises || []).reduce((total,exercise) => total + (exercise.sets || []).filter(set => set?.done).length,0);
}
function workoutProgress(record){
  let completed = 0, total = 0;
  for (const exercise of record.exercises || []) {
    for (const set of exercise?.sets || []) {
      if (!set) continue;
      total++;
      if (set.done) completed++;
    }
  }
  const remaining = total - completed;
  const stage = total === 0 ? 'empty' : completed === 0 ? 'start'
    : remaining === 0 ? 'complete' : remaining === 1 ? 'last'
    : completed * 2 >= total ? 'half' : 'underway';
  return {completed, total, stage, fraction: total ? completed / total : 0};
}
function lastActivity(record){
  let latest = record.startedAt || 0;
  for (const exercise of record.exercises || []) {
    for (const set of exercise.sets || []) if (set?.at > latest) latest = set.at;
  }
  return latest;
}
function isStale(record, now = Date.now()){
  const limit = 6*3600e3;
  return record?.status === 'active' && now - lastActivity(record) > limit
    && !(record.staleOk && now - record.staleOk < limit);
}
function hoursOpen(record, now = Date.now()){
  return Math.max(1,Math.round((now - (record.startedAt || now))/3600e3));
}
function sessMinutes(record){
  if (record.firstAt && record.lastAt) return Math.max(1,Math.round((record.lastAt - record.firstAt)/60000) + 1);
  if (!record.finishedAt || !record.startedAt) return null;
  const minutes = Math.round((record.finishedAt - record.startedAt)/60000);
  return minutes > 0 && minutes < 240 ? minutes : null;
}

function finishSession(record, settings, at){
  let first = Infinity, last = -Infinity;
  for (const exercise of record.exercises || []) {
    delete exercise.prToast;
    for (const set of exercise.sets || []) {
      if (!set) continue;
      if (set.done && set.at) {
        first = Math.min(first,set.at);
        last = Math.max(last,set.at);
      }
      delete set.auto;
      delete set.entered;
      delete set.loadSuggestionBase;
    }
  }
  record.status = 'done';
  record.finishedAt = at || record.finishedAt || Date.now();
  if (first !== Infinity) {
    record.firstAt = first;
    record.lastAt = last;
  }
  if (record.layout !== 'personal') {
    record.week = weekOf(record.date,settings.startDate);
    record.deload = isDeload(Math.max(1,record.week),settings);
  }
  return record;
}
