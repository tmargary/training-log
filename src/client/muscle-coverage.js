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
  ['chest', 'incline_db flat_db db_floor_press incline_machine machine_press bench incline_barbell smith_incline smith_flat decline_bench push_up wall_push dip cable_fly pec_deck incline_db_fly'],
  ['shoulders', 'db_ohp machine_ohp lat_raise db_lat_raise lateral_raise_machine'],
  ['shoulders upperBack', 'face_pull rev_pec prone_w'],
  ['upperTraps', 'db_shrug barbell_shrug machine_shrug shrug shrugs'],
  ['upperBack lats', 'cs_row sa_row seated_row machine_row plate_tbar bent_barbell_row'],
  ['lats', 'lat_pd neutral_pd pull_up chin_up straight_arm_pd'],
  ['biceps', 'ez_curl db_curl incline_db_curl hammer_curl preacher_curl cable_curl'],
  ['triceps', 'pushdown oh_ext db_oh_ext ez_skullcrusher dip'],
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
  ['iso lateral chest press machine','machine_press'], ['lat pull down','lat_pd'],
  ['single arm rope tricep extension','oh_ext'], ['single leg extensions','leg_extension'],
  ['hack leg press dual','leg_press'], ['seated leg curl machine','leg_curl'],
  ['single arm cable tricep extension','oh_ext'], ['seated calf raise machine','seated_calf'],
  ['hyperextension','back_ext'], ['45 degree back extension','back_ext'],
  ['lying hamstring curl','lying_curl'], ['seated hamstring curl','leg_curl'],
  ['hip adductor machine','hip_adduction'], ['dumbbell wrist curls','db_wrist_curl'],
]);

function exerciseMuscles(id){
  return MUSCLES_BY_EXERCISE.get(canonicalMuscleExerciseId(id)) || [];
}

const EXPOSURE_TARGET = 2;
const COVERAGE_HOURS = 168;
const SECONDARY_MUSCLES = [
  ['triceps shoulders','incline_db flat_db db_floor_press incline_machine machine_press bench incline_barbell smith_incline smith_flat decline_bench push_up wall_push'],
  ['triceps','db_ohp machine_ohp'],
  ['biceps forearms','cs_row sa_row seated_row machine_row plate_tbar bent_barbell_row lat_pd neutral_pd pull_up'],
  ['biceps','chin_up'], ['shoulders','dip'], ['adductors','squat goblet bss smith_squat lunge reverse_lunge'],
  ['biceps','db_reverse_curl'], ['glutes','heel_dig_bridge bulgarian_hack_squat'],
  ['forearms','rdl db_rdl conv_dl trap_dl'],
];
const SECONDARY_BY_EXERCISE = new Map(SECONDARY_MUSCLES.flatMap(([groups,ids]) =>
  ids.split(' ').map(id => [id,groups.split(' ')])));

function canonicalMuscleExerciseId(id){
  const key = exerciseNameKey(id);
  return EXERCISE_CATALOGUE.get(key) || MUSCLE_IMPORT_ALIASES.get(key) || EQUIPMENT_EXERCISE_ALIASES.get(key) || id;
}
function muscleRoles(id){
  const canonical = canonicalMuscleExerciseId(id);
  const primary = exerciseMuscles(canonical);
  return Object.fromEntries([...(SECONDARY_BY_EXERCISE.get(canonical) || []).map(group => [group,0.5]),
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
        if (!ids.length) { unmapped.add(exerciseNameKey(exercise.ex)); continue; }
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

// Regions and counter positions use the same 112 × 236 coordinate space.
const MUSCLE_MAP_FRONT = [
  ['shoulders', 'M32 43Q21 42 17 61L28 66L35 54Z', 23,55,true],
  ['chest', 'M34 48Q44 42 54 50L54 68Q44 73 32 64Z', 44,57,true],
  ['biceps', 'M18 64L28 68L23 88L13 86Z', 18,78,true],
  ['forearms','M12 89L22 91L15 116L6 115Z', 13,102,true],
  ['core','M34 68Q45 75 56 71Q67 75 78 68L72 106L56 116L40 106Z', 56,90],
  ['quads','M38 113L52 120L49 165Q41 175 32 164L32 140Z', 41,143,true],
  ['adductors','M53 126L55 134L52 161L49 160Z M59 126L57 134L60 161L63 160Z',56,135],
  ['calves','M33 176L47 175L42 217L33 217Z M79 176L65 175L70 217L79 217Z',41,194],
];
const MUSCLE_MAP_BACK = [
  ['shoulders','M32 43Q21 42 17 61L29 66L35 53Z',23,54,true,false],
  ['upperTraps','M47 33L65 33L66 39L77 43L62 38L56 40L50 38L35 43L46 39Z',56,34],
  ['upperBack','M34 45L50 40L56 42L62 40L78 45L70 63L56 76L42 63Z',56,54],
  ['lats','M32 57L42 65L54 77L50 94L38 89L33 74Z',40,76,true],
  ['triceps','M18 63L29 67L23 88L13 86Z',18,78,true],
  ['forearms','M12 89L22 91L15 116L6 115Z',13,101,true,false],
  ['lowerBack','M42 90L54 95L56 83L58 95L70 90L73 108L56 113L39 108Z',56,103],
  ['glutes','M39 110Q46 110 54 115L55 128Q49 135 33 132L34 120Z',43,122,true],
  ['hamstrings','M33 135L52 134L49 162Q45 174 32 166Z',42,151,true],
  ['calves','M34 176Q42 172 47 178L43 200L40 216L33 216L30 193Z',39,193,true],
];

function muscleFigure(coverage, back, female, action = 'filterExerciseMuscle'){
  const regions = back ? MUSCLE_MAP_BACK : MUSCLE_MAP_FRONT;
  const outline = 'M47 31L46 39L29 43Q19 43 15 58L9 85L3 115L3 126Q6 132 12 127L24 91L32 69L39 96L33 118L30 150L31 173L29 196L32 222L28 230Q31 234 44 231L46 219L49 191L51 167L55 136L57 136L61 167L63 191L66 219L68 231Q81 234 84 230L80 222L83 196L81 173L82 150L79 118L73 96L80 69L88 91L100 127Q106 132 109 126L109 115L103 85L97 58Q93 43 83 43L66 39L65 31Q70 24 69 16Q69 5 56 4Q43 5 43 16Q42 24 47 31Z';
  const silhouette = female ? outline
    .replace('L29 43Q19 43 15 58','L33 45Q20 45 15 58')
    .replace('L39 96L33 118L30 150','L42 96L30 118L29 150')
    .replace('L82 150L79 118L73 96','L83 150L82 118L70 96')
    .replace('Q93 43 83 43','Q92 45 79 45') : outline;
  const paths = regions.map(([id,path,,,mirror]) => {
    const shape = '<path d="' + path + '"/>';
    return '<g class="muscle-region n' + (coverage.credits[id] >= EXPOSURE_TARGET ? 2 : Number(coverage.credits[id] > 0)) + '" data-muscle-shape="' + id + '" data-act="' + action + '" data-muscle="' + id + '">'
      + shape + (mirror ? '<g transform="translate(112 0) scale(-1 1)">' + shape + '</g>' : '') + '</g>';
  }).join('');
  const counters = regions.filter(([, , , , ,show]) => show !== false).map(([id,,x,y]) =>
    '<text data-act="' + action + '" data-muscle="' + id + '" x="' + x + '" y="' + y + '">' + coverage.credits[id] + '×</text>').join('');
  return '<figure><svg viewBox="0 0 112 236" aria-hidden="true" class="muscle-figure' + (female ? ' female' : '') + '">'
    + '<g class="muscle-anatomy"><path class="muscle-outline" d="' + silhouette + '"/>' + paths + '</g>'
    + counters + '</svg><figcaption>' + (back ? window.trainingLocale.message('coverage.back') : window.trainingLocale.message('coverage.front')) + '</figcaption></figure>';
}

function muscleCoveragePanel(coverage, female){
  const {message} = window.trainingLocale;
  const filters = Object.keys(MUSCLE_LABELS).sort((a,b) => coverage.credits[a] - coverage.credits[b]);
  const buttons = filters.map(id => {
    const count = coverage.credits[id];
    return '<button type="button" class="muscle-filter" data-act="filterExerciseMuscle" data-muscle="' + id
      + '" data-count="' + (count >= EXPOSURE_TARGET ? 2 : Number(count > 0)) + '" aria-pressed="false"><span>' + esc(muscleName(id)) + '</span><b>' + count + '×</b></button>';
  }).join('');
  const planned = [...coverage.queued].filter(id => !coverage.loggedInDraft.has(id));
  return '<section class="muscle-coverage" aria-label="' + esc(message('coverage.frequency')) + '">'
    + '<div class="muscle-coverage-head"><h3>' + esc(message('coverage.heading')) + '</h3><span class="small muted num">'
    + dShort(coverage.start) + '–' + dShort(coverage.end) + '</span></div>'
    + '<div class="muscle-maps">' + muscleFigure(coverage,false,female) + muscleFigure(coverage,true,female) + '</div>'
    + '<p class="small muted">' + esc(message('coverage.targetReached')) + '</p>'
    + '<p class="small muted">' + esc(message('coverage.instructions')) + '</p>'
    + '<div class="muscle-filters">' + buttons + '</div>'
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

function todayMuscleDashboard(coverage, female, workoutButton){
  const {message} = window.trainingLocale;
  const groups = Object.keys(MUSCLE_LABELS).sort((a,b) => coverage.credits[a] - coverage.credits[b]);
  const count = groups.filter(id => !coverage.gaps[id]).length;
  const days = coverageDays(coverage);
  const maximum = Math.max(1,...days.flatMap(day => Object.values(day.values)));
  const rows = groups.map(id => {
    const credits = coverage.credits[id];
    const bars = days.map(day => {
      const value = day.values[id] || 0;
      return '<span class="coverage-day" data-today="' + (day.date === coverage.end) + '" data-trained="' + (value > 0)
        + '" title="' + esc(day.label) + ' · ' + value + '×"><i style="height:' + (100 * value / maximum) + '%"></i>'
        + '<span>' + esc(day.initial) + '</span></span>';
    }).join('');
    const total = credits + '/' + EXPOSURE_TARGET;
    const label = [muscleName(id),total,trainingDates(days,id)].filter(Boolean).join(' · ');
    return '<button type="button" class="coverage-row" data-reached="' + (credits >= EXPOSURE_TARGET) + '" data-k="coverage-' + id + '" data-act="muscleLibrary" data-muscle="' + id
      + '" aria-haspopup="dialog" aria-label="' + esc(label) + '"><span>' + esc(muscleName(id)) + '</span><b>' + total + '</b>'
      + '<span class="coverage-bars" aria-hidden="true">' + bars + '</span></button>';
  }).join('');
  return '<section class="card coverage-home" data-k="today-coverage">'
    + '<header><h2>' + esc(message('coverage.heading')) + '</h2><p class="small muted">'
    + esc(message('coverage.reached',{count,total:groups.length})) + '</p></header>'
    + '<div class="muscle-maps">' + muscleFigure(coverage,false,female,'muscleLibrary')
    + muscleFigure(coverage,true,female,'muscleLibrary') + '</div>'
    + '<p class="small muted">' + esc(message('coverage.explore')) + '</p>' + workoutButton
    + '<p class="small">' + esc(message('coverage.goal',{target:EXPOSURE_TARGET})) + '</p>'
    + '<div class="coverage-grid">' + rows + '</div>'
    + (coverage.unmapped.size ? '<p class="small muted">' + esc(message('coverage.unmapped')) + coverage.unmapped.size + '</p>' : '')
    + '</section>';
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
