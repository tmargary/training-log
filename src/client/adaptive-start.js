let adaptiveStart = null;
let coverageTimer = 0;

const PLANNER_MESSAGES = {
  sore:'planner.defer.sore', recovery:'planner.defer.recovery',
  equipment:'planner.defer.equipment', recent:'planner.defer.recent', time:'planner.defer.time',
};

const ADAPTIVE_GEAR = [
  [/hack[ -]?squat|հաք մեքենա/i,'hack_squat bulgarian_hack_squat'],
  [/cables?|բլոկ|кроссовер/i,'lat_pd neutral_pd seated_row cable_fly lat_raise face_pull pushdown single_arm_pushdown oh_ext straight_arm_pd cable_curl pallof cable_crunch cable_kickback'],
  [/barbells?|ձող|штанг/i,'bench incline_barbell decline_bench squat rdl conv_dl bent_barbell_row barbell_shrug ez_curl ez_skullcrusher hip_thrust'],
  [/machines?|մեքենա|тренаж/i,'machine_shrug machine_press iso_lateral_press incline_machine machine_row cs_row plate_tbar machine_ohp leg_press single_leg_press hack_squat bulgarian_hack_squat pendulum_squat smith_squat leg_extension leg_curl lying_curl seated_calf calf lp_calf pec_deck rev_pec lateral_raise_machine ab_crunch_machine hip_abduction hip_adduction hip_thrust_machine back_ext'],
  [/dumbbells?|\bdbs?\b|հանտել|гантел/i,[...ADAPTIVE_DUMBBELL].join(' ')],
  [/kettlebells?|գիրա|гир[яи]/i,'kettlebell_swing'],
  [/back extension bench|roman chair|hyperextension bench/i,'back_ext'],
  [/pull.?up|ձգաձող|турник/i,'pull_up chin_up knee_raise'],
];
const BODYWEIGHT_ONLY = /^(?:none|no|ոչ|չկա|нет)$|no equipment|without equipment|body[ -]?weight only|միայն սեփական քաշ|առանց սարքավոր|без оборудования/i;
const EQUIPMENT_LIMIT = /\b(?:no|without|only|just|home|except|limited)\b|don't have|do not have|չկա|առանց|միայն|տանը|без |только|дома/i;
const FULL_GYM = /\b(?:gym|all equipment|fully equipped|everything|all available)\b|դահլիճ|բոլոր սարք|ամեն ինչ|\bзал\b/i;
const BENCH_GEAR = new Set('bench incline_barbell decline_bench incline_db flat_db incline_db_curl incline_db_fly cs_row preacher_curl'.split(' '));

function availableAdaptiveExercises(profile, approved){
  const text = String(profile?.answers?.equipment || '').trim();
  if (BODYWEIGHT_ONLY.test(text)) return id => ADAPTIVE_BODYWEIGHT.has(id);
  const unrestricted = FULL_GYM.test(text);
  const explicitOnly = /\bonly\b|\bjust\b|միայն|только/i.test(text)
    && !/\bgym only\b|միայն դահլիճ|только зал/i.test(text);
  const missing = text.split(/[,;.]|\band\b/i).filter(part => /\bno\b|\bwithout\b|don't have|do not have|չկա|առանց|\bбез\b/i.test(part));
  const named = ADAPTIVE_GEAR.filter(([pattern]) => pattern.test(text) && !missing.some(part => pattern.test(part)));
  const compatible = new Set(named.flatMap(([,ids]) => ids.split(' ')));
  const forbidden = new Set(ADAPTIVE_GEAR.filter(([pattern]) => missing.some(part => pattern.test(part)))
    .flatMap(([,ids]) => ids.split(' ')));
  if (missing.some(part => /free weights|ազատ քաշ|свободн/i.test(part))) {
    for (const id of ADAPTIVE_DUMBBELL) forbidden.add(id);
    for (const id of ADAPTIVE_GEAR.find(([pattern]) => pattern.test('barbell'))[1].split(' ')) forbidden.add(id);
  }
  const lacksBench = missing.some(part => /bench|նստարան|скамь/i.test(part));
  const hasBench = unrestricted || (/bench|նստարան|скамь/i.test(text) && !lacksBench);
  const bounded = explicitOnly || (named.length > 0 && !unrestricted);
  if (lacksBench || (bounded && !hasBench)) for (const id of BENCH_GEAR) forbidden.add(id);
  return id => !forbidden.has(id) && (ADAPTIVE_BODYWEIGHT.has(id) || compatible.has(id)
    || (!bounded && (unrestricted || profile?.gym || (profile?.dumbbell && ADAPTIVE_DUMBBELL.has(id)) || approved.has(id))));
}

function adaptiveCatalogue(c, coverage, dumbbellsToday = false, sessions = {}, policy = null){
  const slots = Object.values(layoutOf(c.s)).flatMap(routine => routine.slots);
  const approved = new Set(slots.map(slot => slot.id));
  const substitutions = new Map(slots.map(slot => [slot.id,effId(slot.id,c.s)]));
  // A weight range or an unrecognized answer can still describe a gym profile.
  const text = String(personalPlan?.answers?.equipment || '').trim();
  const listed = ADAPTIVE_GEAR.some(([pattern]) => pattern.test(text));
  if (!listed && !EQUIPMENT_LIMIT.test(text) && !BODYWEIGHT_ONLY.test(text)) {
    for (const set of coverage?.evidence || []) approved.add(set.id);
    // Completed lifts remain evidence of equipment after they leave the coverage window.
    for (const workout of Object.values(sessions)) {
      if (workout?.status !== 'done') continue;
      for (const exercise of workout.exercises || []) {
        if (exercise.sets?.some(completedWork)) approved.add(canonicalMuscleExerciseId(exercise.ex));
      }
    }
    const hasDumbbells = [...approved].some(id => ADAPTIVE_DUMBBELL.has(id));
    if (hasDumbbells) {
      const hasBench = [...approved].some(id => BENCH_GEAR.has(id));
      for (const id of ADAPTIVE_DUMBBELL)
        if (hasBench || !BENCH_GEAR.has(id)) approved.add(id);
    }
    const gymLayout = approved.has('machine_row') && approved.has('machine_press');
    if (gymLayout || [...approved].some(id => ADAPTIVE_DUMBBELL.has(id))) approved.add('db_shrug');
    if (['bench','squat','rdl','conv_dl','bent_barbell_row'].some(id => approved.has(id))) approved.add('barbell_shrug');
  }
  const permitted = availableAdaptiveExercises(personalPlan,approved);
  const candidates = [];
  for (const [id,movement] of MOVEMENT_BY_ID) {
    const confirmed = dumbbellsToday && ADAPTIVE_DUMBBELL.has(id) && !BENCH_GEAR.has(id);
    if ((!permitted(id) && !confirmed) || personalPlan?.isExcluded(id)) continue;
    const compound = COMPOUND_PATTERNS.has(movement.pattern);
    const demand = ADAPTIVE_HEAVY.has(id) ? 3 : compound && !ADAPTIVE_BODYWEIGHT.has(id) ? 2 : 1;
    const routineSlot = slots.find(slot => slot.id === id)
      || slots.find(slot => substitutions.get(slot.id) === id);
    const base = routineSlot || sl(id,2,8,12,[3,4],compound ? 120 : 90,'','');
    const lateral = LATERAL_RAISES.has(id);
    const coached = policy ? {coached:true, sets:2, rir:policy.easeOff ? [3,4] : [2,3],
      ...(lateral ? {lo:12,hi:20} : {})} : {};
    const slot = holdPrescription({...base,...coached,id,g:undefined,drop:false,ser:false},exInfo(id));
    const ready = rxFor(slot,c.wk,c.s);
    const work = exInfo(id).unit === 's' ? Math.max(workSec(id),slot.hi) : workSec(id);
    const setup = demand === 3 ? 90 : demand === 2 ? 45 : 15;
    const seconds = ready.sets*work + Math.max(0,ready.sets-1)*ready.rest + setup;
    const extendedSlot = {...slot,sets:slot.sets+1};
    const extended = rxFor(extendedSlot,c.wk,c.s);
    const extension = !policy && ready.sets < 3 && extended.sets === ready.sets+1 && !ready.flags?.includes('deload')
      ? {slot:extendedSlot,sets:extended.sets,seconds:seconds+work+ready.rest} : null;
    candidates.push({id,...movement,compound,demand,roles:muscleRoles(id),slot,sets:ready.sets,
      seconds,extension,suggestLess:suggestsLess(c.s,id),
      preferred:slots.some(entry => entry.id !== id && substitutions.get(entry.id) === id)});
  }
  return candidates;
}

function plannerPriorities(){
  const text = personalPlan?.answers?.priorities || '';
  return [
    [/կրծ|կուրծ|chest/i,['chest']], [/մեջք|back|lats/i,['upperBack','lats']], [/սրունք|calf|calves/i,['calves']],
    [/ուսեր|shoulder|delts/i,['shoulders']], [/ձեռք|arms|biceps|triceps/i,['biceps','triceps']], [/կորիզ|որովայն|core|abs/i,['core']],
    [/հետույք|glute/i,['glutes']], [/ոտք|legs|quads|hamstring/i,['quads','hamstrings']],
  ].flatMap(([pattern,groups]) => pattern.test(text) ? groups : []);
}

function openAdaptiveStart(button){
  if (S.draft) { showRoute('workout','train'); return; }
  if (S.remoteDraft && S.sessions[S.remoteDraft]) { showRoute('workout','train'); return; }
  const {message} = window.trainingLocale;
  adaptiveStart = {energy:'',minutes:'',sore:new Set(),swaps:new Map(),base:null};
  openSheet('<div class="adaptive-start"><div class="adaptive-start-content"><h2>' + esc(message('planner.heading')) + '</h2>'
    + '<div class="adaptive-fields"><label class="f">' + esc(message('planner.energy')) + '<select name="adaptive-energy">'
    + '<option value="">' + esc(message('planner.defaultEnergy')) + '</option><option value="low">' + esc(message('planner.low')) + '</option><option value="normal">' + esc(message('planner.normal')) + '</option><option value="high">' + esc(message('planner.high')) + '</option></select></label>'
    + '<label class="f">' + esc(message('planner.timeAvailable')) + '<input name="adaptive-minutes" inputmode="numeric" maxlength="4" placeholder="'
    + PLANNER.defaultMinutes + '"></label></div>'
    + '<div class="row adaptive-presets">' + [30,45,60].map(minutes => '<button type="button" class="btn ghost sm" data-act="adaptiveMinutes" data-minutes="' + minutes + '">' + esc(message('planner.minutes',{count:minutes})) + '</button>').join('')
    + '<button type="button" class="btn quiet sm" data-act="adaptiveMinutes" data-minutes="">' + esc(message('planner.clearTime')) + '</button></div>'
    + '<p class="small muted" id="adaptive-time-error" hidden></p>'
    + '<details class="adaptive-soreness"><summary>' + esc(message('planner.soreQuestion')) + '<span id="adaptive-sore-summary"></span></summary>'
    + '<div class="muscle-filters">' + Object.keys(MUSCLE_LABELS).map(id =>
      '<button type="button" class="muscle-filter" data-act="adaptiveSore" data-muscle="' + id + '" aria-pressed="false">' + esc(muscleName(id)) + '</button>').join('')
    + '</div><button type="button" class="btn quiet sm" data-act="adaptiveSore" data-muscle="">' + esc(message('planner.clearSelection')) + '</button></details>'
    + '<div id="adaptive-preview" class="adaptive-preview"></div></div>'
    + '<footer class="adaptive-actions"><button type="button" class="btn" data-act="adaptiveBegin">' + esc(message('planner.start')) + '</button>'
    + '<button type="button" class="btn ghost" data-act="adaptiveManual">' + esc(message('planner.manual')) + '</button>'
    + '<button type="button" class="btn quiet" data-act="closeSheet">' + esc(message('workout.cancel')) + '</button></footer></div>',button);
  refreshAdaptivePreview(true);
}

function plannerInputsChanged(){
  if (!adaptiveStart) return;
  adaptiveStart.minutes = $('sheetIn').querySelector('[name="adaptive-minutes"]').value;
  adaptiveStart.energy = $('sheetIn').querySelector('[name="adaptive-energy"]').value;
  adaptiveStart.swaps.clear();
  refreshAdaptivePreview(true);
}

function scheduleCoverageRefresh(nextChange){
  clearTimeout(coverageTimer);
  coverageTimer = setTimeout(() => {
    if (adaptiveStart) refreshAdaptivePreview(true);
    else if (exercisePicker?.coverage) refreshPickerCoverage();
  },Math.max(20,nextChange-Date.now()+5));
}

function refreshAdaptivePreview(force = false){
  const {message} = window.trainingLocale;
  const element = $('adaptive-preview');
  if (!element || !adaptiveStart) return;
  const k = adaptiveStart, now = Date.now(), c = ctx();
  const partial = !S.loaded.sessions || S.mode !== 'cloud' || !navigator.onLine;
  if (!force && k.base?.sessions === S.sessions && k.base?.settings === S.settings
      && k.base?.weights === S.weights && k.base?.partial === partial && k.base?.profile === personalPlan && now < k.base.nextChange) return;
  const prefs = checkInValues(k);
  const error = $('adaptive-time-error');
  error.hidden = !prefs.invalidTime;
  error.textContent = prefs.invalidTime ? message('planner.invalidTime') : '';
  $('adaptive-sore-summary').textContent = k.sore.size ? ' · ' + [...k.sore].map(muscleName).join(', ') : '';
  $('sheetIn').querySelectorAll('[data-act="adaptiveSore"][aria-pressed]').forEach(button =>
    button.setAttribute('aria-pressed',String(k.sore.has(button.dataset.muscle))));
  const start = $('sheetIn').querySelector('[data-act="adaptiveBegin"]');
  try {
    const coverage = muscleCoverage(S.sessions,null,now);
    const recent = recentExerciseHistory(S.sessions,S.draft,now);
    const policy = suggestedWorkoutPolicy(coverage.evidence,now);
    const catalog = adjustSuggestedCandidates(adaptiveCatalogue(c,coverage,k.dumbbellsToday,S.sessions,policy),policy,now,recent.ids);
    const preferGym = Boolean(personalPlan?.gym || FULL_GYM.test(personalPlan?.answers?.equipment || ''));
    const plan = adaptiveWorkout({coverage,catalog,checkIn:k,now,priorities:plannerPriorities(),preferGym});
    const recovery = workoutRecovery(coverage.evidence,now);
    const assessed = catalog.map(item => evaluatePlannerCandidate(item,recovery,prefs));
    const items = plan.items.map(item => {
      const swap = assessed.find(candidate => candidate.id === k.swaps.get(item.id));
      return swap && !swap.blocked ? {...swap,bonus:item.bonus,original:item.id} : {...item,original:item.id};
    });
    if (new Set(items.map(item => item.id)).size !== items.length || adaptiveSeconds(items) > prefs.minutes*60) {
      k.swaps.clear();
      items.splice(0,items.length,...plan.items.map(item => ({...item,original:item.id})));
    }
    k.plan = describeAdaptivePlan(orderAdaptiveItems(items),coverage,assessed,prefs);
    k.plan.effortTarget = policy.easeOff ? '3–4' : '2–3';
    k.plan.weightPace = suggestedWeightPace(S.weights,c.s,iso(new Date(now)),personalPlan?.answers?.goal);
    k.plan.dumbbellsToday = !!k.dumbbellsToday;
    k.plan.offerDumbbells = k.plan.deferred.some(({id,reason}) => reason === 'equipment' && coverage.credits[id] === 0
      && [...ADAPTIVE_DUMBBELL].some(key => !BENCH_GEAR.has(key) && muscleRoles(key)[id] === 1 && !personalPlan?.isExcluded(key)));
    k.base = {sessions:S.sessions,weights:S.weights,settings:S.settings,profile:personalPlan,partial,nextChange:Math.min(coverage.nextChange,recent.nextChange,
      ...[...policy.last.values()].map(stamp => stamp + PLANNER.fatigueHours*3600000).filter(stamp => stamp > now))};
    start.disabled = !items.length;
    morph(element,adaptivePreviewMarkup(k.plan,assessed,prefs,partial,coverage));
    scheduleCoverageRefresh(k.base.nextChange);
  } catch(err) {
    Diag.log('adaptive workout',err);
    k.plan = null;
    start.disabled = true;
    element.innerHTML = '<p role="status">' + esc(message('planner.failure')) + '</p>';
  }
}

function suggestedWeightPace(weights,settings,date,goal){
  if (!/^(?:Մկանային զանգված|Build muscle)$/i.test(goal || '') || !settings.startDate) return false;
  const trend = trendWindow(weights,settings,date);
  return trend.enough && trend.se <= TREND.maxSe && trend.kgWk - trend.se*trend.level/100 > 0.25;
}

function adaptivePreviewMarkup(plan,assessed,prefs,partial,coverage){

  const {message} = window.trainingLocale;
  const names = ids => ids.map(muscleName).map(esc).join(' · ');
  const ids = new Set(plan.items.map(item => item.id));
  const rows = plan.items.map((item,index) => {
    const alternatives = assessed.filter(other => !other.blocked && other.penalty < 3 && !ids.has(other.id)
      && other.area === item.area && !plan.items.some(entry => entry !== item && entry.pattern === other.pattern) && adaptiveSeconds(plan.items.map((current,i) => i === index ? other : current)) <= prefs.minutes*60)
      .sort((a,b) => Number(!!a.suggestLess)-Number(!!b.suggestLess));
    return '<li data-k="' + esc(item.original) + '" data-original="' + esc(item.original) + '"><div class="adaptive-exercise-head">'
      + '<div><b translate="no">' + esc(exerciseDetailName(item.id)) + '</b><p class="small muted">'
      + esc(item.sets === 1 ? message('planner.set',{count:1}) : message('planner.sets',{count:item.sets})) + (item.bonus ? ' · ' + esc(message('workout.optional')) : '') + ' · ' + names(Object.keys(item.roles))
      + '</p></div>' + exerciseThumbnail(item.id) + '</div>'
      + (alternatives.length ? '<details class="adaptive-swap"><summary>' + esc(message('planner.swap')) + '</summary><ul>'
        + alternatives.map(other => '<li><button type="button" class="opt" data-act="adaptiveSwap" data-id="' + esc(other.id)
          + '" data-original="' + esc(item.original) + '">' + exerciseIdentity(other.id) + '</button></li>').join('')
        + '</ul></details>' : '') + '</li>';
  }).join('');
  const deferred = Object.entries(PLANNER_MESSAGES).map(([reason,label]) => {
    const groups = plan.deferred.filter(item => item.reason === reason).map(item => item.id);
    return groups.length ? '<li><b>' + esc(message(label)) + '</b><span>' + names(groups) + '</span></li>' : '';
  }).join('');
  const skipped = plan.starter ? '' : plan.deferred.filter(({id}) => coverage.credits[id] === 0).map(({id,reason}) =>
    '<p class="small muted">' + esc(muscleName(id)) + ' · 0× · ' + esc(message(PLANNER_MESSAGES[reason])) + '</p>'
  ).join('');
  const held = assessed.filter(item => item.compound && item.blocked
    && Object.keys(item.roles).some(id => coverage.gaps[id] > 0));
  const logged = Object.entries(coverage.credits).map(([id,credit]) =>
    '<span>' + esc(muscleName(id)) + ' <b>' + credit + '/' + EXPOSURE_TARGET + '</b></span>');
  return '<p class="adaptive-estimate" role="status"><b>≈ ' + esc(message('planner.minutes',{count:plan.minutes})) + '</b><span> / ' + esc(message('planner.available',{count:prefs.minutes})) + '</span></p>'
    + (partial ? '<p class="small muted">' + esc(message('planner.partial')) + '</p>' : '')
    + (plan.starter ? '<p class="small muted">' + esc(message('planner.starter')) + '</p>' : '')
    + (rows && plan.effortTarget ? '<p class="small muted">' + esc(message('planner.effortTarget',{range:plan.effortTarget})) + '</p>' : '')
    + skipped
    + (plan.offerDumbbells || plan.dumbbellsToday ? '<button type="button" class="btn ghost sm" data-act="adaptiveDumbbells" aria-pressed="'
      + String(plan.dumbbellsToday) + '">' + esc(message(plan.dumbbellsToday ? 'planner.undoDumbbells' : 'planner.addDumbbells')) + '</button>' : '')
    + (rows ? '<ol class="adaptive-exercises">' + rows + '</ol>'
      : '<p role="status">' + esc(message('planner.noFit')) + '</p>')
    + (rows && prefs.minutes - plan.minutes >= 10 ? '<p class="small muted">' + esc(message('planner.unfilled')) + '</p>' : '')
    + (plan.covered.length ? '<p class="small">' + esc(message('planner.projected')) + names(plan.covered) + '</p>' : '')
    + '<details class="adaptive-why" data-k="adaptive-why"><summary>' + esc(message('planner.why')) + '</summary>'
    + '<p class="small muted">' + esc(message('planner.logged')) + '</p>'
    + '<div class="adaptive-credits small">' + logged.join('') + '</div>'
    + (deferred ? '<ul class="adaptive-deferred small">' + deferred + '</ul>' : '')
    + ['sore','recovery'].map(reason => {
      const names = held.filter(item => item.blocked === reason).slice(0,3).map(item =>
        exerciseIdentity(item.id));
      return names.length ? '<p class="small muted">' + esc(message(PLANNER_MESSAGES[reason])) + ' · ' + names.join(', ') + '</p>' : '';
    }).join('')
    + (plan.weightPace ? '<p class="small muted">' + esc(message('planner.weightPace')) + '</p>' : '')
    + (plan.unknownEffort ? '<p class="small muted">' + esc(message('planner.unknownEffort')) + '</p>' : '')
    + '<p class="small muted">' + esc(message('planner.creditRules')) + '</p>'
    + '</details>';
}

function activateWorkout(draft){
  S.draft = draft;
  fclear('startDate');
  closeSheet();
  saveDraft(true);
  reqWake();
  unlockAudio();
  showRoute('workout','train',{reset:true});
}
