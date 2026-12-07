let adaptiveStart = null;
let coverageTimer = 0;

const PLANNER_MESSAGES = {
  sore:'Նշված մկանային ցավոտություն', recovery:'Վերջին մարզումից հետո վերականգնում',
  equipment:'Առկա սարքավորմամբ տարբերակ չկա', time:'Մնում է հաջորդ մարզումներին',
};

const ADAPTIVE_GEAR = [
  [/cables?|բլոկ|кроссовер/i,'lat_pd neutral_pd seated_row cable_fly lat_raise face_pull pushdown oh_ext straight_arm_pd cable_curl pallof cable_crunch cable_kickback'],
  [/barbells?|ձող|штанг/i,'bench incline_barbell decline_bench squat rdl conv_dl bent_barbell_row ez_curl ez_skullcrusher hip_thrust'],
  [/machines?|մեքենա|тренаж/i,'machine_press incline_machine machine_row cs_row plate_tbar machine_ohp leg_press single_leg_press hack_squat pendulum_squat smith_squat leg_extension leg_curl lying_curl seated_calf calf lp_calf pec_deck rev_pec lateral_raise_machine ab_crunch_machine hip_abduction hip_adduction hip_thrust_machine back_ext'],
  [/dumbbells?|հանտել|гантел/i,[...ADAPTIVE_DUMBBELL].join(' ')],
  [/kettlebells?|գիրա|гир[яи]/i,'kettlebell_swing'],
  [/back extension bench|roman chair|hyperextension bench/i,'back_ext'],
  [/pull.?up|ձգաձող|турник/i,'pull_up chin_up knee_raise'],
];
const FULL_GYM = /\b(?:gym|all equipment)\b|դահլիճ|բոլոր սարք|\bзал\b/i;
const BENCH_GEAR = new Set('bench incline_barbell decline_bench incline_db flat_db incline_db_curl incline_db_fly cs_row preacher_curl'.split(' '));

function availableAdaptiveExercises(profile, approved){
  const text = profile?.answers?.equipment || '';
  const unrestricted = FULL_GYM.test(text);
  const explicitOnly = /\bonly\b|\bjust\b|միայն|только/i.test(text)
    && !/\bgym only\b|միայն դահլիճ|только зал/i.test(text);
  const missing = text.split(/[,;.]|\band\b/i).filter(part => /\bno\b|\bwithout\b|don't have|do not have|չկա|առանց|\bбез\b/i.test(part));
  const named = ADAPTIVE_GEAR.filter(([pattern]) => pattern.test(text) && !missing.some(part => pattern.test(part)));
  const compatible = new Set(named.flatMap(([,ids]) => ids.split(' ')));
  const forbidden = new Set(ADAPTIVE_GEAR.filter(([pattern]) => missing.some(part => pattern.test(part)))
    .flatMap(([,ids]) => ids.split(' ')));
  const lacksBench = missing.some(part => /bench|նստարան|скамь/i.test(part));
  const hasBench = unrestricted || (/bench|նստարան|скамь/i.test(text) && !lacksBench);
  const bounded = explicitOnly || (named.length > 0 && !unrestricted);
  if (lacksBench || (bounded && !hasBench)) for (const id of BENCH_GEAR) forbidden.add(id);
  return id => !forbidden.has(id) && (ADAPTIVE_BODYWEIGHT.has(id) || compatible.has(id)
    || (!bounded && (profile?.gym || (profile?.dumbbell && ADAPTIVE_DUMBBELL.has(id)) || approved.has(id))));
}

function adaptiveCatalogue(c){
  const slots = Object.values(layoutOf(c.s)).flatMap(routine => routine.slots);
  const approved = new Set(slots.map(slot => slot.id));
  const substitutions = new Map(slots.map(slot => [slot.id,effId(slot.id,c.s)]));
  const permitted = availableAdaptiveExercises(personalPlan,approved);
  const candidates = [];
  for (const [id,movement] of MOVEMENT_BY_ID) {
    if (!permitted(id) || personalPlan?.isExcluded(id)) continue;
    const compound = COMPOUND_PATTERNS.has(movement.pattern);
    const demand = ADAPTIVE_HEAVY.has(id) ? 3 : compound && !ADAPTIVE_BODYWEIGHT.has(id) ? 2 : 1;
    const routineSlot = slots.find(slot => slot.id === id)
      || slots.find(slot => substitutions.get(slot.id) === id);
    const base = routineSlot || sl(id,2,8,12,[3,4],compound ? 120 : 90,'','');
    const slot = holdPrescription({...base,id,g:undefined,drop:false,ser:false},exInfo(id));
    const ready = rxFor(slot,c.wk,c.s);
    const work = exInfo(id).unit === 's' ? Math.max(workSec(id),slot.hi) : workSec(id);
    const setup = demand === 3 ? 90 : demand === 2 ? 45 : 15;
    const seconds = ready.sets*work + Math.max(0,ready.sets-1)*ready.rest + setup;
    const extendedSlot = {...slot,sets:slot.sets+1};
    const extended = rxFor(extendedSlot,c.wk,c.s);
    const extension = ready.sets < 3 && extended.sets === ready.sets+1 && !ready.flags?.includes('deload')
      ? {slot:extendedSlot,sets:extended.sets,seconds:seconds+work+ready.rest} : null;
    candidates.push({id,...movement,compound,demand,roles:muscleRoles(id),slot,sets:ready.sets,
      seconds,extension,
      preferred:slots.some(entry => entry.id !== id && substitutions.get(entry.id) === id)});
  }
  return candidates;
}

function plannerPriorities(){
  const text = personalPlan?.answers?.priorities || '';
  return [
    [/կրծ|կուրծ|chest/i,['chest']], [/մեջք|back|lats/i,['upperBack','lats']], [/սրունք|calf|calves/i,['calves']],
  ].flatMap(([pattern,groups]) => pattern.test(text) ? groups : []);
}

function openAdaptiveStart(){
  if (S.draft) { showRoute('workout','train'); return; }
  if (S.remoteDraft && S.sessions[S.remoteDraft]) { showRoute('workout','train'); return; }
  adaptiveStart = {energy:'',minutes:'',sore:new Set(),swaps:new Map(),base:null};
  openSheet('<div class="adaptive-start"><h2>Առաջարկվող հաջորդ մարզումը</h2>'
    + '<div class="adaptive-fields"><label class="f">Էներգիա<select name="adaptive-energy">'
    + '<option value="">Նորմալ (կանխադրված)</option><option value="low">Ցածր</option><option value="normal">Նորմալ</option><option value="high">Բարձր</option></select></label>'
    + '<label class="f">Առկա ժամանակը, րոպե<input name="adaptive-minutes" inputmode="numeric" maxlength="4" placeholder="'
    + PLANNER.defaultMinutes + '"></label></div>'
    + '<div class="row adaptive-presets">' + [30,45,60].map(minutes => '<button type="button" class="btn ghost sm" data-act="adaptiveMinutes" data-minutes="' + minutes + '">' + minutes + ' ր</button>').join('')
    + '<button type="button" class="btn quiet sm" data-act="adaptiveMinutes" data-minutes="">Մաքրել ժամանակը</button></div>'
    + '<p class="small muted" id="adaptive-time-error" hidden></p>'
    + '<details class="adaptive-soreness"><summary>Ցավոտ մկաններ կա՞ն<span id="adaptive-sore-summary"></span></summary>'
    + '<div class="muscle-filters">' + Object.entries(MUSCLE_LABELS).map(([id,label]) =>
      '<button type="button" class="muscle-filter" data-act="adaptiveSore" data-muscle="' + id + '" aria-pressed="false">' + label + '</button>').join('')
    + '</div><button type="button" class="btn quiet sm" data-act="adaptiveSore" data-muscle="">Մաքրել ընտրությունը</button></details>'
    + '<div id="adaptive-preview" class="adaptive-preview"></div>'
    + '<div class="adaptive-actions"><button class="btn" data-act="adaptiveBegin">Սկսել մարզումը</button>'
    + '<button class="btn ghost" data-act="adaptiveManual">Ընտրել պատրաստի մարզում</button>'
    + '<button class="btn quiet" data-act="closeSheet">Չեղարկել</button></div></div>');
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
    else if (exercisePicker?.coverage) refreshPickerCoverage(true);
  },Math.max(20,nextChange-Date.now()+5));
}

function refreshAdaptivePreview(force = false){
  const element = $('adaptive-preview');
  if (!element || !adaptiveStart) return;
  const k = adaptiveStart, now = Date.now(), c = ctx();
  const partial = !S.loaded.sessions || S.mode !== 'cloud' || !navigator.onLine;
  if (!force && k.base?.sessions === S.sessions && k.base?.settings === S.settings
      && k.base?.partial === partial && k.base?.profile === personalPlan && now < k.base.nextChange) return;
  const prefs = checkInValues(k);
  const error = $('adaptive-time-error');
  error.hidden = !prefs.invalidTime;
  error.textContent = prefs.invalidTime ? 'Գրիր 10–180 ամբողջ րոպե կամ շարունակիր 60 րոպեով։' : '';
  $('adaptive-sore-summary').textContent = k.sore.size ? ' · ' + [...k.sore].map(id => MUSCLE_LABELS[id]).join(', ') : '';
  $('sheetIn').querySelectorAll('[data-act="adaptiveSore"][aria-pressed]').forEach(button =>
    button.setAttribute('aria-pressed',String(k.sore.has(button.dataset.muscle))));
  const start = $('sheetIn').querySelector('[data-act="adaptiveBegin"]');
  try {
    const coverage = muscleCoverage(S.sessions,null,now), catalog = adaptiveCatalogue(c);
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
    k.base = {sessions:S.sessions,settings:S.settings,profile:personalPlan,partial,nextChange:coverage.nextChange};
    start.disabled = !items.length;
    morph(element,adaptivePreviewMarkup(k.plan,assessed,prefs,partial,coverage));
    scheduleCoverageRefresh(coverage.nextChange);
  } catch(err) {
    Diag.log('adaptive workout',err);
    k.plan = null;
    start.disabled = true;
    element.innerHTML = '<p role="status">Առաջարկը չբեռնվեց։ Կարող ես ընտրել պատրաստի մարզում։</p>';
  }
}

function adaptivePreviewMarkup(plan,assessed,prefs,partial,coverage){

  const names = ids => ids.map(id => MUSCLE_LABELS[id]).join(' · ');
  const ids = new Set(plan.items.map(item => item.id));
  const rows = plan.items.map((item,index) => {
    const alternatives = assessed.filter(other => !other.blocked && other.penalty < 3 && !ids.has(other.id)
      && other.area === item.area && !plan.items.some(entry => entry !== item && entry.pattern === other.pattern) && adaptiveSeconds(plan.items.map((current,i) => i === index ? other : current)) <= prefs.minutes*60);
    return '<li data-k="' + esc(item.original) + '" data-original="' + esc(item.original) + '"><div class="adaptive-exercise-head">'
      + '<div><b translate="no">' + esc(exerciseDetailName(item.id)) + '</b><p class="small muted">'
      + item.sets + ' սեթ' + (item.bonus ? ' · Ըստ ցանկության' : '') + ' · ' + names(Object.keys(item.roles))
      + '</p></div>' + exerciseThumbnail(item.id) + '</div>'
      + (alternatives.length ? '<details class="adaptive-swap"><summary>Փոխարինել</summary><ul>'
        + alternatives.map(other => '<li><button type="button" class="opt" data-act="adaptiveSwap" data-id="' + esc(other.id)
          + '" data-original="' + esc(item.original) + '">' + exerciseIdentity(other.id) + '</button></li>').join('')
        + '</ul></details>' : '') + '</li>';
  }).join('');
  const deferred = Object.entries(PLANNER_MESSAGES).map(([reason,label]) => {
    const groups = plan.deferred.filter(item => item.reason === reason).map(item => item.id);
    return groups.length ? '<li><b>' + label + '</b><span>' + names(groups) + '</span></li>' : '';
  }).join('');
  const held = assessed.filter(item => item.compound && item.blocked
    && Object.keys(item.roles).some(id => coverage.gaps[id] > 0));
  const logged = Object.entries(coverage.credits).map(([id,credit]) =>
    '<span>' + MUSCLE_LABELS[id] + ' <b>' + credit + '/' + EXPOSURE_TARGET + '</b></span>');
  return '<p class="adaptive-estimate" role="status"><b>≈ ' + plan.minutes + ' ր</b><span> / ' + prefs.minutes + ' ր հասանելի</span></p>'
    + (partial ? '<p class="small muted">Առաջարկը հիմնված է այս սարքում առկա մարզումների վրա։</p>' : '')
    + (plan.starter ? '<p class="small muted">Մեկնարկային մարզում՝ բավարար գրանցումներ դեռ չկան։</p>' : '')
    + (rows ? '<ol class="adaptive-exercises">' + rows + '</ol>'
      : '<p role="status">Հարմար վարժություններ չեն տեղավորվել։ Փոխիր այսօրվա տվյալները կամ ընտրիր պատրաստի մարզում։</p>')
    + (rows && prefs.minutes - plan.minutes >= 10 ? '<p class="small muted">Մնացած ժամանակի համար պլանը հաշվի է առել առկա սարքավորումը, կրկնվող շարժումները և վերականգնումը։</p>' : '')
    + (plan.covered.length ? '<p class="small">Պլանով լրացվող բացեր · ' + names(plan.covered) + '</p>' : '')
    + '<details class="adaptive-why" data-k="adaptive-why"><summary>Ինչո՞ւ այս մարզումը</summary>'
    + '<p class="small muted">Գրանցված միավորներ · վերջին 7 օրը</p>'
    + '<div class="adaptive-credits small">' + logged.join('') + '</div>'
    + (deferred ? '<ul class="adaptive-deferred small">' + deferred + '</ul>' : '')
    + ['sore','recovery'].map(reason => {
      const names = held.filter(item => item.blocked === reason).slice(0,3).map(item =>
        exerciseIdentity(item.id));
      return names.length ? '<p class="small muted">' + PLANNER_MESSAGES[reason] + ' · ' + names.join(', ') + '</p>' : '';
    }).join('')
    + (plan.unknownEffort ? '<p class="small muted">Որոշ սեթերի RIR-ը բացակայում է. հաշվի են առնվել ժամանակը և ավարտված սեթերը։</p>' : '')
    + '<p class="small muted">Հիմնական մկան՝ 1, օժանդակ՝ ½՝ յուրաքանչյուր մարզման համար։ Հին գրառումներն առանց ժամի հաշվվում են ըստ տեղական օրվա։ Կանխատեսումը գրանցված միավոր չէ։</p>'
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
