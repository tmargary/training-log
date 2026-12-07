const PLANNER = Object.freeze({
  defaultMinutes:60, minMinutes:10, maxMinutes:180, warmupSeconds:480, transitionSeconds:75,
  fatigueHours:48, hardRir:1, difficultThreshold:1.25, moderateThreshold:2.1,
  starterExercises:5, maxExercises:8,
});

const ADAPTIVE_MOVEMENTS = {
  push: ['upper','wall_push push_up machine_press incline_db flat_db bench incline_barbell incline_machine smith_incline smith_flat decline_bench dip'],
  pull: ['upper','lat_pd neutral_pd pull_up chin_up'],
  row: ['upper','prone_w sa_row seated_row machine_row cs_row plate_tbar bent_barbell_row'],
  knee: ['lower','chair_squat goblet leg_press single_leg_press squat hack_squat smith_squat pendulum_squat bss lunge reverse_lunge'],
  hinge: ['lower','glute_bridge rdl db_rdl trap_dl conv_dl hip_thrust hip_thrust_machine kettlebell_swing'],
  press: ['upper','db_ohp machine_ohp'],
  chest: ['upper','pec_deck cable_fly incline_db_fly'],
  shoulders: ['upper','db_lat_raise lat_raise lateral_raise_machine face_pull rev_pec'],
  biceps: ['upper','db_curl ez_curl incline_db_curl hammer_curl preacher_curl cable_curl'],
  triceps: ['upper','pushdown oh_ext db_oh_ext ez_skullcrusher'],
  lats: ['upper','straight_arm_pd'],
  calves: ['lower','bw_calf calf seated_calf lp_calf'],
  hamstrings: ['lower','leg_curl lying_curl'],
  quads: ['lower','leg_extension'],
  hips: ['lower','hip_abduction hip_adduction cable_kickback'],
  trunk: ['core','dead_bug hyper_bw plank side_plank pallof knee_raise captain hollow_hold cable_crunch ab_crunch_machine'],
  carry: ['core','carry farmer'],
  lowerBack: ['lower','back_ext'],
};
const MOVEMENT_BY_ID = new Map(Object.entries(ADAPTIVE_MOVEMENTS).flatMap(([pattern,[area,ids]]) =>
  ids.split(' ').map(id => [id,{pattern,area}])));
const ADAPTIVE_BODYWEIGHT = new Set('wall_push push_up prone_w chair_squat glute_bridge bw_calf dead_bug hyper_bw plank side_plank hollow_hold'.split(' '));
const ADAPTIVE_DUMBBELL = new Set('flat_db sa_row goblet db_rdl db_ohp db_lat_raise db_curl incline_db_curl hammer_curl db_oh_ext carry farmer'.split(' '));
const ADAPTIVE_HEAVY = new Set('bench incline_barbell decline_bench squat hack_squat smith_squat pendulum_squat rdl db_rdl trap_dl conv_dl bent_barbell_row bss pull_up chin_up plate_tbar kettlebell_swing'.split(' '));
const COMPOUND_PATTERNS = new Set(['push','pull','row','knee','hinge','press']);

function checkInValues({energy, minutes, sore} = {}){
  const blank = String(minutes ?? '').trim() === '';
  const amount = Number(minutes);
  const valid = Number.isInteger(amount) && amount >= PLANNER.minMinutes && amount <= PLANNER.maxMinutes;
  return {
    energy:['low','normal','high'].includes(energy) ? energy : 'normal',
    minutes:valid && !blank ? amount : PLANNER.defaultMinutes, invalidTime:!blank && !valid,
    sore:new Set([...(sore || [])].filter(id => Object.hasOwn(MUSCLE_LABELS,id))),
  };
}

function workoutRecovery(evidence, now){
  const bouts = new Map();
  for (const set of evidence) {
    const remaining = Math.max(0,1 - (now - set.stamp)/(PLANNER.fatigueHours*3600000));
    if (!remaining) continue;
    const id = exerciseNameKey(set.id);
    const key = set.workoutId + '\u0001' + id;
    const bout = bouts.get(key) || {id,roles:set.roles,load:0,hard:0,unknown:0};
    const hard = set.effort != null && set.effort <= PLANNER.hardRir;
    bout.load += remaining * (hard ? 1.6 : set.effort == null ? 0.95 : 0.45);
    if (hard) bout.hard += remaining;
    if (set.effort == null) bout.unknown += remaining;
    bouts.set(key,bout);
  }
  const muscles = {}, exercises = {};
  for (const bout of bouts.values()) {
    const load = Math.min(bout.load,4);
    exercises[bout.id] = (exercises[bout.id] || 0) + load;
    for (const [muscle,credit] of Object.entries(bout.roles)) {
      const info = muscles[muscle] ||= {load:0,hard:0,unknown:0};
      info.load += load * credit;
      info.hard += bout.hard * credit;
      info.unknown += bout.unknown * credit;
    }
  }
  return {muscles,exercises};
}

function evaluatePlannerCandidate(item, recovery, checkIn){
  const roles = Object.entries(item.roles);
  const sore = roles.filter(([id]) => checkIn.sore.has(id));
  const soreOverlap = Math.max(0,...sore.map(([,credit]) => credit));
  const localLoad = Math.max(0,...roles.map(([id,credit]) => (recovery.muscles[id]?.load || 0) * credit));
  const load = Math.max(localLoad,(recovery.exercises[exerciseNameKey(item.id)] || 0));
  const blocked = (item.demand >= 2 && (soreOverlap === 1 || sore.length > 1)) || (item.demand === 3 && soreOverlap > 0)
    ? 'sore' : item.demand >= 2 && load >= (item.demand === 3 ? PLANNER.difficultThreshold : PLANNER.moderateThreshold)
      ? 'recovery' : '';
  return {...item,blocked,sore:sore.map(([id]) => id),penalty:load * (0.35 + item.demand * 0.19) + soreOverlap * item.demand * 3.3};
}

function adaptiveSeconds(items){
  return items.length ? PLANNER.warmupSeconds + items.reduce((sum,item) => sum + item.seconds,0)
    + (items.length-1)*PLANNER.transitionSeconds : 0;
}

function adaptiveWorkout({coverage, catalog, now, checkIn, priorities = []}){
  const prefs = checkInValues(checkIn);
  const recovery = workoutRecovery(coverage.evidence,now);
  const assessed = catalog.map(item => evaluatePlannerCandidate(item,recovery,prefs));
  const usable = assessed.filter(item => !item.blocked);
  const selected = [], areas = new Set(), patterns = new Set(), projected = {};
  const starter = !coverage.usable;
  const requiredAreas = new Set(usable.map(item => item.area));
  const fits = item => adaptiveSeconds([...selected,item]) <= prefs.minutes*60;
  while (selected.length < PLANNER.maxExercises) {
    const candidates = usable.filter(item => !patterns.has(item.pattern) && fits(item)).map(item => {
      const gap = Object.entries(item.roles).reduce((sum,[id,credit]) =>
        sum + Math.max(0,Math.min(coverage.gaps[id],credit)-Math.min(coverage.gaps[id],projected[id]||0)),0);
      const breadth = !areas.has(item.area) && (item.area !== 'core' || starter) ? 1.8 : 0;
      const energy = prefs.energy === 'low' ? -0.7*(item.demand-1) : prefs.energy === 'high' && item.compound ? 0.22*(item.demand-1) : 0;
      const preference = (Object.keys(item.roles).some(id => priorities.includes(id)) ? 0.07 : 0) + (item.preferred ? 0.05 : 0);
      const starterValue = starter && item.compound ? 0.7 : 0;
      return {item,gap,score:(gap*3 + breadth + energy + starterValue + preference - item.penalty)/(1+item.seconds/390)};
    }).filter(({item,gap}) => gap > 0 || (!areas.has(item.area) && item.area !== 'core'));
    candidates.sort((a,b) => b.score - a.score || (a.item.id < b.item.id ? -1 : 1));
    const unusedAreas = [...requiredAreas].filter(area => area !== 'core' && !areas.has(area));
    const balanced = candidates.find(({item}) => unusedAreas.includes(item.area) && item.penalty < 2);
    const choice = (selected.length < 2 && balanced) || candidates[0];
    if (!choice || choice.score <= 0 || (starter && selected.length >= PLANNER.starterExercises)) break;
    const {item} = choice;
    selected.push({...item,bonus:false});
    areas.add(item.area);
    patterns.add(item.pattern);
    for (const [id,role] of Object.entries(item.roles)) projected[id] = Math.max(projected[id]||0,role);
  }
  const priorityBonus = coverage.usable && selected.length >= 3 && prefs.energy !== 'low' && usable
    .filter(item => item.demand === 1 && !item.compound && item.penalty < 0.3 && !patterns.has(item.pattern) && fits(item))
    .find(item => priorities.some(id => item.roles[id] === 1 && !projected[id] && coverage.gaps[id] === 0));
  if (priorityBonus) selected.push({...priorityBonus,bonus:true});
  return describeAdaptivePlan(orderAdaptiveItems(selected),coverage,assessed,prefs);
}

function orderAdaptiveItems(items){
  return items.sort((a,b) => Number(a.bonus)-Number(b.bonus) || Number(b.compound)-Number(a.compound)
    || (a.compound && b.compound ? b.demand-a.demand : 0));
}

function describeAdaptivePlan(items,coverage,assessed,prefs){
  const projected = {};
  for (const item of items.filter(item => !item.bonus))
    for (const [id,credit] of Object.entries(item.roles)) projected[id] = Math.max(projected[id]||0,credit);
  const covered = Object.keys(projected).filter(id => coverage.gaps[id] > 0);
  const deferred = Object.entries(coverage.gaps).filter(([id,gap]) => gap > (projected[id]||0)).map(([id]) => {
    const options = assessed.filter(item => item.roles[id] >= 1);
    const workable = options.filter(item => !item.blocked && item.penalty < 3);
    const hasSore = options.some(item => item.blocked === 'sore' || item.sore.length);
    const reason = !options.length ? 'equipment' : prefs.sore.has(id) && !workable.length ? 'sore'
      : !workable.length && hasSore ? 'sore' : !workable.length ? 'recovery' : 'time';
    return {id,reason};
  });
  return {items,minutes:Math.ceil(adaptiveSeconds(items)/60),covered,deferred,projected,
    starter:!coverage.usable,unknownEffort:coverage.evidence.some(set => set.effort == null)};
}
