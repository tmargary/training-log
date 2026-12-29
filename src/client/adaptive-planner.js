const PLANNER = Object.freeze({
  defaultMinutes:60, minMinutes:10, maxMinutes:180, warmupSeconds:480, transitionSeconds:75,
  fatigueHours:48, hardRir:1, heavyShare:0.7, difficultThreshold:1.25, moderateThreshold:2.1,
  maxExercises:10, followUpLoadLimit:1.6,
});

const ADAPTIVE_MOVEMENTS = {
  push: ['upper','wall_push push_up db_floor_press machine_press incline_db flat_db bench incline_barbell incline_machine smith_incline smith_flat decline_bench dip iso_lateral_press'],
  pull: ['upper','lat_pd neutral_pd pull_up chin_up'],
  row: ['upper','prone_w sa_row seated_row machine_row cs_row plate_tbar bent_barbell_row'],
  knee: ['lower','chair_squat goblet leg_press single_leg_press squat hack_squat bulgarian_hack_squat smith_squat pendulum_squat bss lunge reverse_lunge'],
  hinge: ['lower','glute_bridge rdl db_rdl trap_dl conv_dl hip_thrust hip_thrust_machine kettlebell_swing'],
  press: ['upper','db_ohp machine_ohp'],
  chest: ['upper','pec_deck cable_fly incline_db_fly'],
  shoulders: ['upper','db_lat_raise lat_raise lateral_raise_machine face_pull rev_pec'],
  biceps: ['upper','db_curl ez_curl incline_db_curl hammer_curl preacher_curl cable_curl'],
  triceps: ['upper','pushdown single_arm_pushdown oh_ext db_oh_ext ez_skullcrusher'],
  shrug: ['upper','db_shrug barbell_shrug machine_shrug'],
  lats: ['upper','straight_arm_pd'],
  calves: ['lower','bw_calf calf seated_calf lp_calf'],
  hamstrings: ['lower','leg_curl lying_curl heel_dig_bridge'],
  quads: ['lower','leg_extension'],
  adductors: ['lower','hip_adduction side_lying_adduction'],
  hips: ['lower','hip_abduction cable_kickback'],
  forearms: ['upper','db_reverse_curl db_wrist_curl'],
  trunk: ['core','dead_bug hyper_bw plank side_plank pallof knee_raise captain hollow_hold cable_crunch ab_crunch_machine'],
  carry: ['core','carry farmer'],
  lowerBack: ['lower','back_ext prone_back_extension'],
};
const MOVEMENT_BY_ID = new Map(Object.entries(ADAPTIVE_MOVEMENTS).flatMap(([pattern,[area,ids]]) =>
  ids.split(' ').map(id => [id,{pattern,area}])));
const ADAPTIVE_BODYWEIGHT = new Set('wall_push push_up prone_w chair_squat glute_bridge bw_calf dead_bug hyper_bw plank side_plank hollow_hold heel_dig_bridge side_lying_adduction prone_back_extension'.split(' '));
const ADAPTIVE_DUMBBELL = new Set('db_floor_press flat_db incline_db incline_db_fly db_reverse_curl db_wrist_curl db_shrug sa_row goblet db_rdl db_ohp db_lat_raise db_curl incline_db_curl hammer_curl db_oh_ext carry farmer'.split(' '));
const ADAPTIVE_HEAVY = new Set('bench incline_barbell decline_bench squat hack_squat bulgarian_hack_squat smith_squat pendulum_squat rdl db_rdl trap_dl conv_dl bent_barbell_row bss pull_up chin_up plate_tbar kettlebell_swing'.split(' '));
// How demanding a lift is, from the muscles it works at once and the weight that has to be controlled:
// 5 heavy free lifts for the whole body, 4 other heavy lifts, 3 free weights and big leg machines, 2 guided or lighter
// multi-joint work, 1 single-joint work and core, 0 beginner versions for training without equipment.
const LIFT_RANKS = {
  5: 'squat conv_dl trap_dl rdl bent_barbell_row',
  4: 'bench incline_barbell decline_bench pull_up chin_up dip bss bulgarian_hack_squat hack_squat pendulum_squat smith_squat db_rdl plate_tbar',
  3: 'incline_db flat_db db_ohp leg_press lunge reverse_lunge goblet sa_row hip_thrust kettlebell_swing smith_incline smith_flat',
  2: 'machine_press incline_machine iso_lateral_press db_floor_press push_up machine_ohp lat_pd neutral_pd seated_row machine_row cs_row single_leg_press hip_thrust_machine carry farmer',
  0: 'wall_push chair_squat prone_w glute_bridge bw_calf heel_dig_bridge side_lying_adduction prone_back_extension',
};
const RANK_BY_ID = new Map(Object.entries(LIFT_RANKS).flatMap(([rank,ids]) => ids.split(' ').map(id => [id,Number(rank)])));
const liftRank = id => RANK_BY_ID.get(id) ?? 1;
const GYM_ALTERNATIVES = {
  chair_squat:['leg_press','goblet','squat','hack_squat','smith_squat','pendulum_squat','single_leg_press'],
  prone_w:['face_pull','rev_pec','cs_row','seated_row','machine_row','sa_row','plate_tbar','bent_barbell_row'],
  heel_dig_bridge:['leg_curl','lying_curl'],
  prone_back_extension:['back_ext'],
};
const COMPOUND_PATTERNS = new Set(['push','pull','row','knee','hinge','press']);

const LATERAL_RAISES = new Set(['db_lat_raise','lat_raise','lateral_raise_machine']);
// Heavy hinges are not suggested. Light back extensions are: they are the only other direct work for the lower back.
const SUGGESTED_BACK_EXCLUSIONS = new Set(['rdl','db_rdl','trap_dl','conv_dl','heel_dig_bridge','kettlebell_swing']);
const BACK_SENSITIVE_LIFTS = new Set(['bent_barbell_row','plate_tbar','squat','smith_squat','goblet','carry','farmer']);
const REPEATABLE_PATTERNS = new Set(['push','pull','row','knee','quads','hamstrings','calves']);

function suggestedWorkoutPolicy(evidence,now){
  const last = new Map(), visits = new Map(), lateralDays = new Set();
  let rated = 0, hard = 0, recentBackWork = false;
  for (const set of evidence) {
    last.set(set.id,Math.max(last.get(set.id) || 0,set.stamp));
    if (!visits.has(set.id)) visits.set(set.id,new Set());
    visits.get(set.id).add(set.workoutId);
    if (LATERAL_RAISES.has(set.id)) lateralDays.add(set.date);
    if (set.effort != null) {
      rated++;
      if (set.effort <= PLANNER.hardRir) hard++;
    }
    if (now - set.stamp < EXERCISE_REPEAT_WINDOW &&
        (SUGGESTED_BACK_EXCLUSIONS.has(set.id) || BACK_SENSITIVE_LIFTS.has(set.id))) recentBackWork = true;
  }
  return {last,visits,recentBackWork,needsLateralRaises:lateralDays.size < 2,
    easeOff:rated >= 4 && hard * 2 >= rated};
}

function adjustSuggestedCandidates(catalog,policy,now,recentIds){
  return catalog.filter(item => !SUGGESTED_BACK_EXCLUSIONS.has(item.id)).map(item => {
    const lateral = LATERAL_RAISES.has(item.id);
    const repeatable = REPEATABLE_PATTERNS.has(item.pattern) || lateral;
    const last = policy.last.get(item.id);
    const repeats = repeatable && last != null && now - last >= PLANNER.fatigueHours*3600000;
    const increment = policy.visits.get(item.id)?.size || 0;
    return {...item,
      continuity:repeats ? 1.25 + Math.min(increment,2)*0.25 : 0,
      directLateral:lateral && policy.needsLateralRaises,
      backSensitive:BACK_SENSITIVE_LIFTS.has(item.id),
      backRecovering:policy.recentBackWork,
      recentlyTrained:recentIds.has(exerciseNameKey(item.id)) && !repeats
    };
  });
}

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
  const blocked = item.backSensitive && checkIn.sore.has('lowerBack') ? 'sore'
    : item.backSensitive && item.backRecovering ? 'recovery'
    : item.directLateral && checkIn.sore.has('shoulders') ? 'sore'
    : (item.demand >= 2 && (soreOverlap === 1 || sore.length > 1)) || (item.demand === 3 && soreOverlap > 0)
    ? 'sore' : item.demand >= 2 && load >= (item.demand === 3 ? PLANNER.difficultThreshold : PLANNER.moderateThreshold)
      ? 'recovery' : '';
  return {...item,blocked:blocked || (item.recentlyTrained ? 'recent' : ''),load,sore:sore.map(([id]) => id),penalty:load * (0.35 + item.demand * 0.19) + soreOverlap * item.demand * 3.3};
}

function adaptiveSeconds(items){
  return items.length ? PLANNER.warmupSeconds + items.reduce((sum,item) => sum + item.seconds,0)
    + (items.length-1)*PLANNER.transitionSeconds : 0;
}

// `targets` are muscles the user wants to train whatever the week already holds. `fill` uses the whole time.
// `heavy` puts difficult and multi-joint exercises before easier ones, within the same limits on soreness and recovery.
function adaptiveWorkout({coverage, catalog, now, checkIn, priorities = [], preferGym = false, targets = [], fill = false, focused = false, heavy = false}){
  const prefs = checkInValues(checkIn);
  const recovery = workoutRecovery(coverage.evidence,now);
  const assessed = catalog.map(item => evaluatePlannerCandidate(item,recovery,prefs));
  const usable = assessed.filter(item => !item.blocked);
  const selected = [], areas = new Set(), patterns = new Set(), projected = {};
  const starter = !coverage.usable;
  const volume = coverage.workSets || {};
  const lastWorked = {};
  for (const set of coverage.evidence) {
    for (const id of Object.keys(set.roles))
      lastWorked[id] = Math.max(lastWorked[id] || 0, set.stamp);
  }
  const focusAreas = starter ? ['upper','lower'] : [];
  const record = item => {
    selected.push({...item,bonus:false});
    areas.add(item.area);
    patterns.add(item.pattern);
    for (const [id,role] of Object.entries(item.roles)) projected[id] = Math.max(projected[id] || 0,role);
  };
  const fits = item => adaptiveSeconds([...selected,item]) <= prefs.minutes*60;
  // Only soreness and a recovering back rule an exercise out here. A busy week does not.
  const allowed = item => !item.sore.length && item.blocked !== 'sore' && !(item.backSensitive && item.blocked === 'recovery')
    && !selected.some(other => other.id === item.id);
  const count = key => item => selected.filter(other => other[key] === item[key]).length;
  const samePattern = count('pattern');
  const trains = (item,muscle) => item.roles[muscle] === 1;
  const harder = (a,b) => heavy ? liftRank(b.id) - liftRank(a.id) : 0;
  // Among the allowed: what the user does, on real weights, before what a spare minute could hold.
  const done = new Set(coverage.evidence.map(set => exerciseNameKey(set.id)));
  const usual = item => done.has(exerciseNameKey(item.id));
  const rank = (a,b) => Number(!!a.suggestLess) - Number(!!b.suggestLess) || samePattern(a) - samePattern(b)
    || Number(!!b.preferred) - Number(!!a.preferred) || harder(a,b) || Number(usual(b)) - Number(usual(a))
    || Number(ADAPTIVE_BODYWEIGHT.has(a.id)) - Number(ADAPTIVE_BODYWEIGHT.has(b.id))
    || Number(b.compound) - Number(a.compound) || a.load - b.load || (a.id < b.id ? -1 : 1);
  // Gains level off at about eleven sets for a muscle in one session.
  const setsOf = item => (item.slot?.sets || 2) + (item.extraSet || 0);
  const over = item => Object.entries(item.roles).some(([id,credit]) => credit === 1
    && selected.reduce((sum,other) => sum + (other.roles[id] || 0)*setsOf(other),0) + setsOf(item) > 11);
  // Targets come first and take up to three quarters of the time, in turns when there are several.
  for (let added = true; added && selected.length < PLANNER.maxExercises;) {
    added = false;
    for (const muscle of targets) {
      const next = assessed.filter(item => trains(item,muscle) && allowed(item) && !over(item) && samePattern(item) < 2
        && selected.filter(other => trains(other,muscle)).length < 4 && adaptiveSeconds([...selected,item]) <= prefs.minutes*45
        && selected.length < PLANNER.maxExercises).sort(rank)[0];
      if (next) { record(next); added = true; }
    }
  }
  while (selected.length < PLANNER.maxExercises) {
    const candidates = usable.filter(item => !patterns.has(item.pattern) && fits(item)).map(item => {
      const roles = Object.entries(item.roles);
      const gap = roles.reduce((sum,[id,credit]) =>
        sum + Math.max(0,Math.min(coverage.gaps[id],credit)-Math.min(coverage.gaps[id],projected[id]||0)),0);
      const newArea = !areas.has(item.area);
      const breadth = newArea && item.area !== 'core' ? 1.8 : 0;
      const energy = prefs.energy === 'low' ? -0.7*(item.demand-1) : prefs.energy === 'high' && item.compound ? (heavy ? 0.8*(liftRank(item.id)-2) : 0.22*(item.demand-1)) : 0;
      const preference = (roles.some(([id]) => priorities.includes(id)) ? 0.07 : 0) + (item.preferred ? 0.05 : 0);
      const primary = roles.filter(([,credit]) => credit === 1);
      const freshness = Math.max(0,...primary.map(([id]) => {
        const days = (now - (lastWorked[id] || 0))/86400000;
        return Math.min(1,days/4) + 1/(1+(volume[id]||0)/4);
      }));
      const newWork = primary.some(([id]) => (projected[id] || 0) < 1);
      // A tired assisting muscle can lower rank without vetoing light work for a fresh primary.
      const primaryLoad = Math.max(0,...primary.map(([id]) => recovery.muscles[id]?.load || 0));
      const lightAlternative = item.demand === 1 && primaryLoad < PLANNER.followUpLoadLimit
        && item.load < PLANNER.moderateThreshold;
      const usefulFollowUp = newWork && !item.sore.length
        && (item.load < PLANNER.followUpLoadLimit || lightAlternative);
      const value = (item.compound ? 0.65 : 0) + (newArea ? 0.7 : 0) + freshness;
      // A heavy lift takes longer. On a hard day that is no reason to pass it over.
      const cost = heavy && item.compound ? 1 : 1 + item.seconds/390;
      const continuity = item.continuity || 0;
      const preferenceCost = item.suggestLess ? 2 : 1;
      const untrained = !starter && !item.sore.length && item.load < PLANNER.followUpLoadLimit
        && primary.some(([id]) => coverage.gaps[id] === EXPOSURE_TARGET && projected[id] !== 1);
      return {item,gap,untrained,
        score:(gap*3 + breadth + energy + preference + continuity - item.penalty)/(cost * preferenceCost),
        followUp:usefulFollowUp ? (value + energy + preference + continuity)/(cost * preferenceCost * (1 + item.penalty)) : 0,
      };
    });
    const compare = key => (a,b) => b[key] - a[key] || (a.item.id < b.item.id ? -1 : 1);
    const hasGymAlternative = (entry,pool) => preferGym && !entry.item.preferred
      && Object.hasOwn(GYM_ALTERNATIVES,entry.item.id) && pool.some(other =>
        GYM_ALTERNATIVES[entry.item.id].includes(other.item.id)
        && (!other.item.suggestLess || entry.item.suggestLess)
        && !other.item.sore.length && other.item.load < PLANNER.followUpLoadLimit
        && Object.entries(entry.item.roles).every(([id,credit]) => credit < 1 || other.item.roles[id] === 1
          || projected[id] === 1 || (entry.gap > 0 && coverage.gaps[id] === 0)));
    const gapChoices = candidates.filter(entry => entry.score > 0 && (entry.gap > 0 || focusAreas.some(area =>
      area === entry.item.area && !areas.has(area))));
    const gaps = gapChoices.filter(entry => !hasGymAlternative(entry,gapChoices)).sort(compare('score'));
    const balanced = selected.length < 2 && gaps.find(({item}) => item.area !== 'core'
      && !areas.has(item.area) && item.penalty < 2);
    const followUpChoices = candidates.filter(entry => entry.followUp > 0);
    const followUps = followUpChoices.filter(entry => !hasGymAlternative(entry,followUpChoices)).sort(compare('followUp'));
    const directGap = gaps.find(entry => entry.untrained);
    const lateral = (selected.length >= 2 || !balanced) && !patterns.has('shoulders')
      && candidates.filter(({item}) => item.directLateral && !item.sore.length && item.load < PLANNER.moderateThreshold)
        .sort(compare('score'))[0];
    // On a hard day the big lifts, one of each movement, take most of the session before the small ones.
    const big = heavy && adaptiveSeconds(selected) < prefs.minutes*60*PLANNER.heavyShare
      && candidates.filter(({item}) => item.demand >= 2 && !item.suggestLess && !item.sore.length && item.load < PLANNER.moderateThreshold)
        .sort((a,b) => Number(areas.has(a.item.area)) - Number(areas.has(b.item.area)) || compare('score')(a,b))[0];
    const choice = big || lateral || directGap || balanced || gaps[0] || followUps[0];
    if (!choice) break;
    record(choice.item);
  }
  // A muscle below the week's goal is left out only when it is sore, still recovering or has no exercise at all. When time or
  // places have run out, it takes those of an exercise for muscles that have reached the goal.
  const spare = item => !targets.some(id => trains(item,id))
    && !Object.entries(item.roles).some(([id,credit]) => credit === 1 && coverage.gaps[id] > 0);
  const missed = starter ? [] : Object.keys(coverage.gaps).filter(id => coverage.gaps[id] > 0 && !projected[id])
    .sort((a,b) => coverage.gaps[b] - coverage.gaps[a] || (volume[a] || 0) - (volume[b] || 0));
  // Whoever fills the whole time may repeat an exercise after two days, sooner than for variety alone.
  const rested = item => item.blocked !== 'recent' || (fill && now - Math.max(0,...coverage.evidence
    .filter(set => exerciseNameKey(set.id) === exerciseNameKey(item.id)).map(set => set.stamp)) >= PLANNER.fatigueHours*3600000);
  for (const muscle of missed) {
    if (projected[muscle]) continue;
    const options = assessed.filter(item => trains(item,muscle) && allowed(item) && rested(item) && item.load < PLANNER.followUpLoadLimit)
      .sort((a,b) => Number(!!a.blocked) - Number(!!b.blocked) || rank(a,b) || a.seconds - b.seconds);
    const room = (item,without) => adaptiveSeconds([...selected.filter(other => other !== without),item]) <= prefs.minutes*60
      && selected.length - (without ? 1 : 0) < PLANNER.maxExercises;
    let next = options.find(item => room(item));
    if (!next) for (const without of selected.filter(spare).reverse()) {
      next = options.find(item => room(item,without));
      if (!next) continue;
      selected.splice(selected.indexOf(without),1);
      for (const id of Object.keys(projected)) delete projected[id];
      for (const item of selected) for (const [id,role] of Object.entries(item.roles)) projected[id] = Math.max(projected[id] || 0,role);
      break;
    }
    if (next) record(next);
  }
  // Time left after the week's gaps still gets exercises: the freshest and least repeated ones.
  const most = Math.max(PLANNER.maxExercises,Math.ceil(prefs.minutes/4));
  while (fill && selected.length < most) {
    const worked = item => Math.max(0,...Object.entries(item.roles).filter(([,credit]) => credit === 1)
      .map(([id]) => (volume[id] || 0) + 4*selected.filter(other => trains(other,id)).length));
    const next = assessed.filter(item => allowed(item) && !over(item) && fits(item) && samePattern(item) < (focused ? 4 : 2))
      .sort((a,b) => Number(!!a.suggestLess) - Number(!!b.suggestLess)
        || Number(ADAPTIVE_BODYWEIGHT.has(a.id)) - Number(ADAPTIVE_BODYWEIGHT.has(b.id))
        || samePattern(a) - samePattern(b) || Number(!!a.blocked) - Number(!!b.blocked) || harder(a,b)
        || (a.blocked ? a.demand - b.demand : 0) || worked(a) - worked(b) || rank(a,b))[0];
    if (!next) break;
    record(next);
  }
  orderAdaptiveItems(selected,targets);
  // When useful distinct work is exhausted, use spare time for a modest third set.
  if (prefs.energy !== 'low' && selected.length >= 3) {
    const expandable = selected.filter(item => item.extension && !item.sore.length && item.load < 1
      && Object.entries(item.roles).some(([id,credit]) => credit === 1 && (volume[id] || 0) < 8));
    for (const item of expandable.slice(0,3)) {
      if (adaptiveSeconds(selected) + item.extension.seconds - item.seconds <= prefs.minutes*60)
        Object.assign(item,item.extension);
    }
  }
  return describeAdaptivePlan(selected,coverage,assessed,prefs);
}

function orderAdaptiveItems(items,targets = []){
  const first = item => Number(targets.some(id => item.roles[id] === 1));
  return items.sort((a,b) => Number(a.bonus)-Number(b.bonus) || Number(b.compound)-Number(a.compound) || first(b)-first(a)
    || (a.compound && b.compound ? liftRank(b.id)-liftRank(a.id) : 0));
}

function describeAdaptivePlan(items,coverage,assessed,prefs){
  const projected = {};
  for (const item of items.filter(item => !item.bonus))
    for (const [id,credit] of Object.entries(item.roles)) projected[id] = Math.max(projected[id]||0,credit);
  const covered = Object.keys(projected).filter(id => coverage.gaps[id] > 0);
  // A single session can add at most one exposure per muscle, even when its rolling gap is larger.
  const deferred = Object.entries(coverage.gaps).filter(([id,gap]) => gap > 0 && !projected[id]).map(([id]) => {
    const matching = assessed.filter(item => item.roles[id] > 0);
    const options = matching.filter(item => item.blocked !== 'recent');
    const workable = options.filter(item => !item.blocked && item.penalty < 3);
    const reason = !options.length ? (matching.length ? 'recent' : 'equipment') : workable.length ? 'time'
      : options.some(item => item.blocked === 'sore' || item.sore.length) ? 'sore' : 'recovery';
    return {id,reason};
  });
  return {items,minutes:Math.ceil(adaptiveSeconds(items)/60),covered,deferred,projected,
    starter:!coverage.usable,unknownEffort:coverage.evidence.some(set => set.effort == null)};
}
