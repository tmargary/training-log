const MUSCLE_LABELS = {
  chest:'muscle.chest',
  shoulders:'muscle.shoulders',
  upperTraps:'muscle.upperTraps',
  upperBack:'muscle.upperBack',
  lats:'muscle.lats',
  biceps:'muscle.biceps',
  triceps:'muscle.triceps',
  forearms:'muscle.forearms',
  core:'muscle.core',
  lowerBack:'muscle.lowerBack',
  glutes:'muscle.glutes',
  quads:'muscle.quads',
  hamstrings:'muscle.hamstrings',
  adductors:'muscle.adductors',
  calves:'muscle.calves',
};

function muscleName(id){
  return window.trainingLocale.message(MUSCLE_LABELS[id]);
}

const MUSCLE_EXERCISES = [
  ['chest', 'incline_db flat_db db_floor_press incline_machine machine_press bench iso_lateral_press incline_barbell smith_incline smith_flat decline_bench push_up wall_push dip cable_fly pec_deck incline_db_fly'],
  ['shoulders', 'db_ohp machine_ohp lat_raise db_lat_raise lateral_raise_machine'],
  ['shoulders upperBack', 'face_pull rev_pec prone_w kettlebell_upright_row'],
  ['upperTraps', 'db_shrug barbell_shrug machine_shrug shrug shrugs'],
  ['upperBack lats', 'cs_row sa_row seated_row machine_row plate_tbar bent_barbell_row'],
  ['chest lats', 'db_pullover'],
  ['lats', 'lat_pd neutral_pd pull_up chin_up straight_arm_pd'],
  ['biceps', 'ez_curl db_curl incline_db_curl hammer_curl preacher_curl cable_curl'],
  ['triceps', 'pushdown single_arm_pushdown oh_ext db_oh_ext ez_skullcrusher dip'],
  ['forearms', 'hammer_curl carry farmer db_reverse_curl db_wrist_curl'],
  ['core', 'plank side_plank pallof dead_bug knee_raise captain hyper_bw carry cable_crunch ab_crunch_machine hollow_hold'],
  ['lowerBack', 'back_ext prone_back_extension conv_dl trap_dl'],
  ['quads glutes', 'squat leg_press lunge hack_squat goblet bss reverse_lunge chair_squat single_leg_press pendulum_squat smith_squat trap_dl'],
  ['quads', 'leg_extension bulgarian_hack_squat'],
  ['hamstrings', 'leg_curl lying_curl heel_dig_bridge'],
  ['hamstrings glutes', 'rdl db_rdl kettlebell_swing'],
  ['glutes', 'conv_dl glute_bridge hip_thrust hip_thrust_machine hip_abduction cable_kickback'],
  ['adductors', 'hip_adduction side_lying_adduction'],
  ['calves', 'calf seated_calf lp_calf bw_calf'],
];

const MUSCLES_BY_EXERCISE = new Map();
for (const [groups, ids] of MUSCLE_EXERCISES) {
  for (const id of ids.split(' ')) {
    MUSCLES_BY_EXERCISE.set(id, [...(MUSCLES_BY_EXERCISE.get(id) || []), ...groups.split(' ')]);
  }
}
const MUSCLE_IMPORT_ALIASES = new Map([
  ['lat pull down','lat_pd'],
  ['single arm rope tricep extension','single_arm_pushdown'],
  ['hack leg press dual','hack_squat'], ['seated leg curl machine','leg_curl'],
  ['single arm cable tricep extension','oh_ext'], ['seated calf raise machine','seated_calf'],
  ['hyperextension','back_ext'], ['45 degree back extension','back_ext'],
  ['lying hamstring curl','lying_curl'], ['seated hamstring curl','leg_curl'],
  ['hip adductor machine','hip_adduction'], ['dumbbell wrist curls','db_wrist_curl'],
]);

function exerciseMuscles(id){
  const canonical = canonicalMuscleExerciseId(id);
  return MUSCLES_BY_EXERCISE.get(canonical) || repDbExercise(canonical)?.primary || [];
}

const EXPOSURE_TARGET = 2;
const COVERAGE_HOURS = 168;
const SECONDARY_MUSCLES = [
  ['triceps shoulders','incline_db flat_db db_floor_press incline_machine machine_press bench iso_lateral_press incline_barbell smith_incline smith_flat decline_bench push_up wall_push'],
  ['triceps','db_pullover'],
  ['triceps','db_ohp machine_ohp'],
  ['biceps forearms','cs_row sa_row seated_row machine_row plate_tbar bent_barbell_row lat_pd neutral_pd pull_up'],
  ['biceps','chin_up'], ['shoulders','dip'], ['adductors','squat goblet bss smith_squat lunge reverse_lunge'],
  ['biceps','db_reverse_curl kettlebell_upright_row'], ['glutes','heel_dig_bridge bulgarian_hack_squat'],
  ['forearms','rdl db_rdl conv_dl trap_dl'],
];
const SECONDARY_BY_EXERCISE = new Map(SECONDARY_MUSCLES.flatMap(([groups,ids]) =>
  ids.split(' ').map(id => [id,groups.split(' ')])));

function canonicalMuscleExerciseId(id){
  const key = exerciseNameKey(id);
  return EXERCISE_CATALOGUE.get(key) || MUSCLE_IMPORT_ALIASES.get(key) || exerciseVisualId(id) || id;
}
function suggestsLess(settings,id){
  return Array.isArray(settings?.suggestLess) && settings.suggestLess.includes(canonicalMuscleExerciseId(id));
}
function muscleRoles(id){
  const canonical = canonicalMuscleExerciseId(id);
  const source = Object.hasOwn(EX,canonical) ? null : repDbExercise(canonical);
  if (source && ['stretching','cardio'].includes(source.category)) return {};
  const primary = exerciseMuscles(canonical);
  const secondary = SECONDARY_BY_EXERCISE.get(canonical) || source?.secondary || [];
  return Object.fromEntries([...secondary.map(group => [group,0.5]),
    ...primary.map(group => [group,1])]);
}

function completedWork(set){
  return !!set?.done && !set.warmup && !set.warmUp && !set.isWarmup
    && ![set.type,set.kind,set.setType,set.source?.['Set Type'],set.source?.['Set type']]
      .some(type => typeof type === 'string' && /^warm[ -]?up$/i.test(type.trim()));
}

function coverageTime(set, workout, now){
  const startsOnDate = Number.isFinite(workout.startedAt) && iso(new Date(workout.startedAt)) === workout.date;
  const candidates = [set.at, workout.lastAt, workout.finishedAt, workout.startedAt];
  for (const stamp of candidates) {
    if (!Number.isFinite(stamp) || stamp <= 0) continue;
    const sameDay = iso(new Date(stamp)) === workout.date;
    const crossesMidnight = stamp === set.at && startsOnDate && stamp >= workout.startedAt
      && stamp - workout.startedAt <= 12 * 3600000;
    if (sameDay || crossesMidnight) return stamp;
  }
  return null;
}

const EXERCISE_REPEAT_WINDOW = 72 * 3600000;

function recentExerciseHistory(sessions, draft, now = Date.now()){
  const ids = new Set();
  const today = iso(new Date(now));
  const cutoff = now - EXERCISE_REPEAT_WINDOW;
  const earliest = iso(new Date(cutoff));
  let nextChange = Infinity;
  const workouts = doneSessions(sessions).filter(workout => workout.id !== draft?.id || draft?.status !== 'active');
  if (draft?.status === 'active') workouts.push(draft);
  for (const workout of workouts) {
    if (!/^\d{4}-\d{2}-\d{2}$/.test(workout.date || '')
        || workout.date < addDays(earliest,-1) || workout.date > today) continue;
    for (const exercise of workout.exercises || []) {
      for (const set of exercise.sets || []) {
        if (!completedWork(set)) continue;
        const recorded = coverageTime(set,workout,now);
        // Date-only imports count on the workout date and the next two calendar dates.
        const expires = recorded == null ? pd(addDays(workout.date,3)).getTime() : recorded + EXERCISE_REPEAT_WINDOW;
        if (recorded > now || !(expires > now)) continue;
        ids.add(exerciseNameKey(canonicalMuscleExerciseId(exercise.ex)));
        nextChange = Math.min(nextChange,expires);
      }
    }
  }
  return {ids,nextChange};
}

function muscleCoverage(sessions, draft = null, now = Date.now()){
  const end = iso(new Date(now)), start = addDays(end,-6);
  const groups = Object.keys(MUSCLE_LABELS);
  const credits = Object.fromEntries(groups.map(id => [id,0]));
  const workSets = Object.fromEntries(groups.map(id => [id,0]));
  const queued = new Set(), loggedInDraft = new Set(), unmapped = new Set(), records = new Map(), evidence = [];
  const daily = {};
  const cutoff = now - COVERAGE_HOURS * 3600000;
  let nextChange = pd(addDays(end,1)).getTime();
  let usable = 0;
  for (const session of Object.values(sessions || {})) {
    if (!session?.id || !['active','done'].includes(session.status)) continue;
    const previous = records.get(session.id);
    if (!previous || (previous.status !== 'done' && session.status === 'done')) records.set(session.id,session);
  }
  if (draft?.id && draft.status === 'active') records.set(draft.id,draft);

  for (const workout of records.values()) {
    if (!/^\d{4}-\d{2}-\d{2}$/.test(workout.date || '') || workout.date > end || workout.date < addDays(end,-7)) continue;
    const strongest = {};
    for (const exercise of workout.exercises || []) {
      const roles = muscleRoles(exercise.ex);
      if (workout === draft && exercise.sets?.some(set => !set?.done))
        Object.keys(roles).forEach(id => queued.add(id));
      for (const set of exercise.sets || []) {
        if (!completedWork(set)) continue;
        const stamp = coverageTime(set,workout,now);
        if (stamp == null ? workout.date < start : stamp > now || stamp <= cutoff) continue;
        if (stamp != null) nextChange = Math.min(nextChange,stamp + COVERAGE_HOURS * 3600000);
        const ids = Object.keys(roles);
        if (!ids.length) {
          const source = repDbExercise(canonicalMuscleExerciseId(exercise.ex));
          if (!['stretching','cardio'].includes(source?.category)) unmapped.add(exerciseNameKey(exercise.ex));
          continue;
        }
        usable++;
        const rir = set.rir == null || set.rir === '' ? null : Number(set.rir);
        const date = stamp == null ? workout.date : iso(new Date(stamp));
        evidence.push({
          id:canonicalMuscleExerciseId(exercise.ex),
          exerciseId:exercise.ex,
          displayName:exercise.displayName,
          date, roles, workoutId:workout.id,
          stamp:stamp ?? Math.min(now,pd(addDays(workout.date,1)).getTime()-1),
          effort:Number.isFinite(rir) && rir >= 0 ? rir : null,
        });
        for (const id of ids) {
          // Attribute each workout to the first set earning its strongest role.
          if (!strongest[id] || roles[id] > strongest[id].credit) {
            strongest[id] = {credit:roles[id],date};
          }
          workSets[id]++;
          if (workout === draft) loggedInDraft.add(id);
        }
      }
    }
    for (const [id,{credit,date}] of Object.entries(strongest)) {
      credits[id] += credit;
      daily[date] ??= {};
      daily[date][id] = (daily[date][id] || 0) + credit;
    }
  }
  const gaps = Object.fromEntries(groups.map(id => [id,Math.max(0,EXPOSURE_TARGET - credits[id])]));
  return {start,end,credits,daily,gaps,workSets,evidence,queued,loggedInDraft,unmapped,usable,nextChange};
}

// Both views share the silhouette. Each muscle retains its stable coverage ID.
const MUSCLE_OUTLINE = 'M70 4C62 4 58 10 58 18C55 20 56 25 59 27L62 34L61 40C56 45 39 45 36 57L32 67C27 74 23 83 18 91L10 103C7 106 3 108 2 112Q1 115 6 114Q1 119 4 123Q8 126 14 122C19 119 20 114 22 110L35 94L46 77C48 84 51 95 48 104C43 116 43 129 45 147L46 169C43 181 43 192 46 205C49 218 49 224 42 229Q37 233 41 233L55 233Q59 231 57 226C55 216 57 203 59 191L61 170L67 142Q70 132 70 130Q70 132 73 142L79 170L81 191C83 203 85 216 83 226Q81 231 85 233L99 233Q103 233 98 229C91 224 91 218 94 205C97 192 97 181 94 169L95 147C97 129 97 116 92 104C89 95 92 84 94 77L105 94L118 110C120 114 121 119 126 122Q132 126 136 123Q139 119 134 114Q139 115 138 112C137 108 133 106 130 103L122 91C117 83 113 74 108 67L104 57C101 45 84 45 79 40L78 34L81 27C84 25 85 20 82 18C82 10 78 4 70 4Z';
const MUSCLE_MAP_FRONT = [
  ['shoulders','M37 60C39 52 44 49 51 49Q45 55 41 63Q38 65 37 60Z',42,56,true],
  ['chest','M43 63Q47 53 62 53Q68 53 68 59L68 69Q65 76 52 73Q45 71 43 63Z',56,64,true],
  ['biceps','M38 65Q42 63 43 68C42 73 37 79 33 82Q29 85 28 81C29 75 34 68 38 65Z',35,74,true],
  ['forearms','M25 86Q29 83 33 86C35 89 28 98 22 103L17 108Q13 111 14 106C17 98 20 91 25 86Z',24,95,true],
  ['core','M68 78Q67 76 60 77Q56 78 57 83Q60 85 68 83Z M68 86Q62 84 58 88Q57 91 60 92L68 91Z M68 94Q59 92 59 98Q60 102 68 100Z M68 103Q61 101 60 105Q61 115 68 116Z M55 78Q51 87 54 96L50 103Q48 95 48 88Q49 81 55 78Z',70,94,true],
  ['quads','M49 119Q53 114 58 119Q64 125 63 137L58 159Q55 169 50 163Q46 157 47 144Z',54,143,true],
  ['adductors','M66 118Q69 122 67 132L61 154Q62 133 61 128Z',70,127,true],
  ['calves','M49 177Q53 172 56 177Q59 186 55 199L51 214Q48 213 48 200Q46 187 49 177Z',52,191,true],
];
const MUSCLE_MAP_BACK = [
  ['shoulders','M37 61Q39 51 47 49Q51 50 55 55C51 59 44 64 39 65Q37 65 37 61Z',44,55,true,false],
  ['upperTraps','M63 32Q66 32 69 33L69 41Q65 42 61 45L62 39Z',70,37,true],
  ['upperBack','M45 48Q56 46 69 42L69 74Q64 74 61 64Q57 58 56 55Z',70,54,true],
  ['lats','M56 58Q60 62 63 69Q65 74 68 77Q62 83 55 93Q53 92 52 84L49 68Z',57,77,true],
  ['triceps','M42 64Q47 65 45 70C43 76 37 81 33 83Q29 84 29 80C30 74 35 67 42 64Z',36,73,true],
  ['forearms','M25 87Q29 84 33 87C34 91 28 98 23 102L18 107Q14 110 15 105C18 97 21 91 25 87Z',24,95,true,false],
  ['lowerBack','M69 79L69 103L57 96Q61 87 69 79Z',70,94,true],
  ['glutes','M55 99Q64 102 68 111Q71 119 61 121Q50 124 48 117Q47 109 55 99Z',57,110,true],
  ['hamstrings','M52 124Q55 123 59 124Q63 130 61 146Q59 169 53 168Q48 167 47 149L47 136Q47 128 52 124Z M64 124L67 126L64 144Z',54,145,true],
  ['calves','M49 177Q54 172 58 177Q60 191 53 211Q49 215 48 203Q46 189 49 177Z',53,191,true],
];

function muscleFigure(values, back, female, action = 'filterExerciseMuscle'){
  const regions = back ? MUSCLE_MAP_BACK : MUSCLE_MAP_FRONT;
  const outline = female ? MUSCLE_OUTLINE.replace('C48 84 51 95 48 104C43 116 43 129 45 147','C49 84 53 95 48 104C41 116 42 129 45 147')
    .replace('C97 129 97 116 92 104C89 95 92 84 94 77','C98 129 99 116 92 104C87 95 91 84 94 77') : MUSCLE_OUTLINE;
  const paths = regions.map(([id,path,,,mirror]) => {
    const shape = '<path d="' + path + '"/>';
    const strength = action ? (values[id] >= EXPOSURE_TARGET ? 2 : Number(values[id] > 0))
      : values[id] === 1 ? 2 : Number(values[id] > 0);
    const target = action ? ' data-act="' + action + '" data-muscle="' + id + '"' : '';
    return '<g class="muscle-region n' + strength + '" data-muscle-shape="' + id + '"' + target + '>'
      + shape + (mirror ? '<g transform="translate(140 0) scale(-1 1)">' + shape + '</g>' : '') + '</g>';
  }).join('');
  const counters = action ? regions.filter(([, , , , ,show]) => show !== false).map(([id,,x,y]) =>
    '<text data-act="' + action + '" data-muscle="' + id + '" x="' + x + '" y="' + y + '">' + (values[id] || 0) + '×</text>').join('') : '';
  return '<figure><svg viewBox="0 0 140 236" aria-hidden="true" class="muscle-figure">'
    + '<path class="muscle-outline" d="' + outline + '"/>' + paths + counters
    + '</svg><figcaption>' + window.trainingLocale.message(back ? 'coverage.back' : 'coverage.front') + '</figcaption></figure>';
}

function workoutMuscleRoles(workouts){
  const roles = {};
  for (const workout of workouts) {
    for (const exercise of workout.exercises || []) {
      if (!exercise.sets?.some(completedWork)) continue;
      for (const [group,credit] of Object.entries(muscleRoles(exercise.ex))) {
        roles[group] = Math.max(roles[group] || 0,credit);
      }
    }
  }
  return roles;
}

function workoutMuscleMap(workouts){
  const {message} = window.trainingLocale;
  const roles = workoutMuscleRoles(workouts);
  if (!Object.keys(roles).length) return '';
  const legend = [[1,'coverage.sessionPrimary'],[0.5,'coverage.sessionSecondary'],[0,'coverage.sessionUntargeted']].map(([role,key]) => {
    const label = message(key);
    const groups = role ? Object.keys(MUSCLE_LABELS).filter(id => roles[id] === role).map(muscleName) : [];
    return '<li><i class="muscle-key-' + role * 2 + '" aria-hidden="true"></i><span>' + esc(label)
      + (groups.length ? '<span class="muscle-key-groups"> · ' + esc(groups.join(', ')) + '</span>' : '') + '</span></li>';
  }).join('');
  return '<section class="session-muscle-map" data-k="session-muscle-map"><h4>' + esc(message('coverage.sessionHeading')) + '</h4>'
    + '<div class="muscle-maps">' + muscleFigure(roles,false,false,null) + muscleFigure(roles,true,false,null)
    + '</div><ul class="muscle-map-key">' + legend + '</ul></section>';
}

function muscleCoveragePanel(coverage, female, draftId){
  const {message} = window.trainingLocale;
  const currentSets = {};
  if (draftId) {
    for (const set of coverage.evidence) {
      if (set.workoutId !== draftId) continue;
      for (const id of Object.keys(set.roles)) currentSets[id] = (currentSets[id] || 0) + 1;
    }
  }
  const planned = [...coverage.queued].filter(id => !coverage.loggedInDraft.has(id));
  return '<section class="muscle-coverage" aria-label="' + esc(message('coverage.frequency')) + '">'
    + '<div class="muscle-coverage-head"><h3>' + esc(message('coverage.heading')) + '</h3><span class="small muted num">'
    + dShort(coverage.start) + '–' + dShort(coverage.end) + '</span></div>'
    + '<div class="muscle-maps">' + muscleFigure(coverage.credits,false,female) + muscleFigure(coverage.credits,true,female) + '</div>'
    + '<p class="small muted">' + esc(message('coverage.targetReached')) + '</p>'
    + '<p class="small muted">' + esc(message('coverage.instructions')) + '</p>'
    + (draftId ? '<p class="small muted">' + esc(message('coverage.includesCurrent')) + '</p>' : '')
    + '<div class="coverage-grid">' + muscleCoverageRows(coverage,{filter:true,currentSets}) + '</div>'
    + (planned.length ? '<p class="small muted"><b>' + esc(message('coverage.planned')) + '</b>' + planned.map(muscleName).map(esc).join(' · ') + '</p>' : '')
    + (coverage.unmapped.size ? '<p class="small muted">' + esc(message('coverage.unmapped')) + coverage.unmapped.size + '</p>' : '')
    + '</section>';
}

function coverageDays(coverage){
  const locale = document.documentElement.lang === 'hy' ? 'hy-AM' : 'en-GB';
  const weekday = new Intl.DateTimeFormat(locale,{weekday:'long'});
  const dates = Array.from({length:7},(_,index) => addDays(coverage.start,index));
  // The rolling 168 hours can include part of the previous week's same weekday.
  const boundary = addDays(coverage.start,-1);
  if (coverage.daily[boundary]) dates.unshift(boundary);
  return dates.map(date => {
    const name = weekday.format(pd(date));
    const initial = name.startsWith('ու') ? 'Ու' : name[0].toLocaleUpperCase(locale);
    return {date,label:name + ' ' + dShort(date),initial,values:coverage.daily[date] || {}};
  });
}

function trainingDates(days,id){
  return days.filter(day => day.values[id]).map(day => day.label + ' · ' + day.values[id] + '×').join(', ');
}

function muscleCoverageRows(coverage,{filter = false,currentSets = {}} = {}){
  const {message} = window.trainingLocale;
  const groups = Object.keys(MUSCLE_LABELS).sort((a,b) => coverage.credits[a] - coverage.credits[b]);
  const days = coverageDays(coverage);
  const maximum = Math.max(1,...days.flatMap(day => Object.values(day.values)));
  return groups.map(id => {
    const credits = coverage.credits[id];
    const bars = days.map(day => {
      const value = day.values[id] || 0;
      return '<span class="coverage-day" data-today="' + (day.date === coverage.end) + '" data-trained="' + (value > 0)
        + '" title="' + esc(day.label) + ' · ' + value + '×"><i style="height:' + (100 * value / maximum) + '%"></i>'
        + '<span>' + esc(day.initial) + '</span></span>';
    }).join('');
    const total = credits + '/' + EXPOSURE_TARGET;
    const current = currentSets[id] ? message('coverage.currentSets',{count:currentSets[id]}) : '';
    const label = [muscleName(id),total,trainingDates(days,id),current].filter(Boolean).join(' · ');
    const action = filter ? 'filterExerciseMuscle' : 'muscleLibrary';
    return '<button type="button" class="coverage-row" data-reached="' + (credits >= EXPOSURE_TARGET)
      + '" data-k="coverage-' + id + '" data-act="' + action + '" data-muscle="' + id + '"'
      + (filter ? ' aria-pressed="false"' : ' aria-haspopup="dialog"') + ' aria-label="' + esc(label) + '">'
      + '<span>' + esc(muscleName(id)) + '</span><b>' + total + '</b>'
      + '<span class="coverage-bars" aria-hidden="true">' + bars + '</span>'
      + (current ? '<small class="coverage-current">' + esc(current) + '</small>' : '') + '</button>';
  }).join('');
}

function todayMuscleDashboard(coverage, female){
  const {message} = window.trainingLocale;
  const groups = Object.keys(MUSCLE_LABELS);
  const count = groups.filter(id => !coverage.gaps[id]).length;
  return '<section class="card coverage-home" data-k="today-coverage">'
    + '<header><h2>' + esc(message('coverage.heading')) + '</h2><p>'
    + esc(message('coverage.reached',{count,total:groups.length})) + '</p>'
    + '<div class="coverage-progress" aria-hidden="true"><i style="width:' + count / groups.length * 100 + '%"></i></div></header>'
    + '<div class="coverage-stage"><div class="muscle-maps">' + muscleFigure(coverage.credits,false,female,'muscleLibrary')
    + muscleFigure(coverage.credits,true,female,'muscleLibrary') + '</div>'
    + '<p class="small muted">' + esc(message('coverage.explore')) + '</p></div>'
    + '<details class="coverage-breakdown"><summary>' + esc(message('coverage.byMuscle')) + '</summary>'
    + '<p class="small muted">' + esc(message('coverage.goal',{target:EXPOSURE_TARGET})) + '</p>'
    + '<div class="coverage-grid">' + muscleCoverageRows(coverage) + '</div>'
    + (coverage.unmapped.size ? '<p class="small muted">' + esc(message('coverage.unmapped')) + coverage.unmapped.size + '</p>' : '')
    + '</details></section>';
}

function muscleExerciseLog(sets, muscle, days){
  const {message} = window.trainingLocale;
  if (!sets.length) return '<p class="muted small">' + esc(message('coverage.noLoggedExercises')) + '</p>';
  const byDate = new Map();
  for (const set of sets) {
    if (!byDate.has(set.date)) byDate.set(set.date,new Map());
    const exercises = byDate.get(set.date);
    const key = JSON.stringify([set.exerciseId,set.displayName || '']);
    if (!exercises.has(key)) exercises.set(key,{...set,count:0});
    exercises.get(key).count++;
  }
  const locale = document.documentElement.lang === 'hy' ? 'hy-AM' : 'en-GB';
  const weekday = new Intl.DateTimeFormat(locale,{weekday:'long'});
  const labels = new Map(days.map(day => [day.date,day.label]));
  return [...byDate.keys()].sort().reverse().map(date =>
    '<h4 class="small muted coverage-log-date">' + esc(labels.get(date) || weekday.format(pd(date)) + ' ' + dShort(date)) + '</h4>'
    + '<ul class="list coverage-log">' + [...byDate.get(date).values()].map(set =>
      '<li class="li"><div class="main">' + exerciseIdentity(set.exerciseId,set.displayName || exerciseDetailName(set.exerciseId))
      + '<p class="small muted">' + esc(message(set.roles[muscle] === 1 ? 'coverage.loggedPrimary' : 'coverage.loggedAssisting',
        {count:set.count})) + '</p></div></li>'
    ).join('') + '</ul>'
  ).join('');
}

function muscleLibrarySheet(id, coverage){
  const {message} = window.trainingLocale;
  const days = coverageDays(coverage);
  const dates = trainingDates(days,id);
  const sets = coverage.evidence.filter(set => set.roles[id]);
  const direct = sets.filter(set => set.roles[id] === 1).length;
  const assisting = coverage.workSets[id] - direct;
  const items = Object.keys(EX).filter(key => exerciseMuscles(key).includes(id))
    .sort((a,b) => exerciseDetailName(a).localeCompare(exerciseDetailName(b),document.documentElement.lang));
  return '<div class="card-h"><h2>' + esc(muscleName(id)) + '</h2><button class="btn sm ghost" data-act="closeSheet">'
    + esc(message('history.close')) + '</button></div><p>' + esc(message('coverage.earned',{credits:coverage.credits[id],target:EXPOSURE_TARGET})) + '</p>'
    + (dates ? '<p class="small muted">' + esc(dates) + '</p>' : '')
    + '<div class="stats"><div class="stat"><span class="k">' + esc(message('coverage.direct')) + '</span><b class="v">' + direct + '</b></div>'
    + '<div class="stat"><span class="k">' + esc(message('coverage.assisting')) + '</span><b class="v">' + assisting + '</b></div></div>'
    + '<h3>' + esc(message('coverage.loggedExercises')) + '</h3>' + muscleExerciseLog(sets,id,days)
    + '<p class="muted small">' + esc(message('coverage.rule')) + '</p><h3>' + esc(message('coverage.primaryList')) + '</h3>'
    + '<div class="list coverage-library">' + items.map(key => '<div class="li">' + exerciseNameButton(key) + '</div>').join('') + '</div>';
}
