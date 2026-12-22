/* ---------- TODAY ---------- */
/* ---------- WORKOUT ---------- */
function newDraft(day, date, adaptive = null){
  const s = ctx().s, L = layoutOf(s), wk = weekOf(date, s.startDate);
  const d = { id: 's-' + crypto.randomUUID(), date, day, week: wk, status:'active', startedAt: Date.now(), layout: adaptive || personalPlan ? 'personal' : s.layout, deload: isDeload(Math.max(1,wk), s), sleep:'', note:'', bw:'', ver:5, exercises: [] };
  if (adaptive) {
    d.estimatedMinutes = adaptive.minutes;
    for (const item of adaptive.items) {
      const exercise = buildEx(item.slot,item.id,d);
      if (item.bonus) exercise.optional = true;
      d.exercises.push(exercise);
    }
  } else {
    for (const slot of L[day].slots) d.exercises.push(buildEx(slot,effId(slot.id,s),d));
  }
  return d;
}
function buildEx(slot, exId, d){
  const info = exInfo(exId), timed = info.unit === 's';
  slot = holdPrescription(slot, info);
  const s = d.layout === 'personal' ? {...S.settings,grouping:false} : S.settings, rx = rxFor(slot, d.week, s), sg = timed ? null : suggest(exId, rx, exerciseWorkoutHistory(exId, S.sessions, d, rx.coached), s);
  const seconds = timed ? suggestedHold(exId,rx,S.sessions,d) : '';
  const sets = []; for (let i = 0; i < rx.sets; i++) sets.push(timed ? {seconds,w:'',r:'',rir:null,done:false} : {w:sg.load != null ? String(sg.load) : '',r:String(sg.reps[i] ?? rx.lo),rir:null,done:false});
  if (rx.drop) sets.push({ w: sg.load != null ? String(dropLoad(sg.load, incOf(exId, s))) : '', r: String(Math.max(6, rx.lo - 2)), rir: null, done: false, drop: true, auto: true });
  const e = { slot: slot.id, ex: exId, sets, ...(d.layout === 'personal' ? { prescription:slot } : {}) }, D = (LAYOUTS[d.layout] || {})[d.day];
  if (slot.g && s.grouping !== false && D && D.groups && D.slots.includes(slot)) e.g = slot.g;
  return e;
}
function hhmm(ts){ const d = new Date(ts); return String(d.getHours()).padStart(2,'0') + ':' + String(d.getMinutes()).padStart(2,'0'); }
const HISTORY_TITLES = {
  'csv-20261126-1910':'history.title.shouldersChestLegs',
  'csv-20261130-2234':'history.title.backRearDelts',
  'csv-20261201-2155':'history.title.chestLegs',
  'notion-416503b1fce980a3a6a5cad7f3c048be':'history.title.upper',
  'notion-41b503b1fce98000a2a2d47bc4eab5a8':'history.title.lower',
  'notion-41e503b1fce980dfbe59d4539b907817':'history.title.chest',
  'notion-420503b1fce981d6a020d96e6505d5ab':'history.title.fullSplit',
  'notion-422503b1fce98187aa09d88f924f981d':'history.title.full',
};
function workoutHistoryTitle(session){
  const {message} = window.trainingLocale;
  if (session.day === 'adaptive') return message('history.title.suggested');
  if (Object.hasOwn(UPPER_CALF_ROUTINES,session.day)) return workoutRoutineName(session.day,UPPER_CALF_ROUTINES);
  return Object.hasOwn(HISTORY_TITLES,session.id) ? message(HISTORY_TITLES[session.id])
    : Object.hasOwn(FOCUS_ROUTINES,session.day) ? workoutRoutineName(session.day,FOCUS_ROUTINES) : session.day;
}

function workoutHistoryDate(value){
  const date = pd(value);
  if (!Number.isFinite(date.getTime())) return value;
  const locale = document.documentElement.lang === 'hy' ? 'hy-AM' : 'en-GB';
  return new Intl.DateTimeFormat(locale,{weekday:'short',day:'numeric',month:'short'}).format(date);
}

function workoutAmountUnit(info){
  const {message} = window.trainingLocale;
  if (info.unit === 's') return message('workout.seconds');
  if (info.unit === 'm') return message('workout.meters');
  return message('workout.reps');
}

function workoutTargetUnit(info){
  const {message} = window.trainingLocale;
  if (info.unit === 's') return ' ' + (info.ps ? message('workout.secondsPerSide') : message('workout.seconds'));
  if (info.unit === 'm') return ' ' + message('workout.meterShort');
  return info.unit === 'side' ? message('workout.perSide') : '';
}

function viewWorkout(c){
  if (currentPane() === 'history') return viewWorkoutHistory();
  if (S.draft && Array.isArray(S.draft.exercises)) return viewLogger(c);
  return viewWorkoutHome(c);
}
function workoutDayButtons(days, layout, settings, week, nextDayId){
  return '<div class="start-days">' + days.map(id => {
    const minutes = estMinutes(id, settings, week);
    const sets = layout[id].slots.reduce((total, slot) => total + rxFor(slot, week, settings).sets, 0);
    const next = id === nextDayId;
    return '<button type="button" class="dayb' + (next ? ' next' : '') + '" data-k="routine-' + esc(id) + '" data-act="startDay" data-day="' + esc(id) + '">'
      + '<span class="n"><b>' + esc(workoutRoutineName(id,layout)) + '</b><span>'
      + sets + ' սեթ' + (minutes ? ' · ≈ ' + minutes + ' ր' : '')
      + '</span></span>' + (next ? '<span class="next-label">Առաջարկվող</span>' : '') + '</button>';
  }).join('') + '</div>';
}
function viewWorkoutHome(c){
  const s = c.s, L = layoutOf(s), nd = nextDay(S.sessions, s);
  const date = fv('startDate', c.t) || c.t, wk = Math.max(1, weekOf(date, s.startDate));
  let h = '<div class="page">';
  const rd = S.remoteDraft && S.sessions[S.remoteDraft];
  if (rd) h += '<div class="alert warn" data-k="remote"><b>Կա չավարտված մարզում՝ այլ սարքից կամ նախորդ բացումից</b><p>' + esc(rd.day) + ' · ' + dWd(rd.date) + ' · նշված է ' + countDone(rd) + ' սեթ։ Ինքնաբերաբար չի բացվում, որ մի սարքի փոփոխությունները չջնջեն մյուսինը։</p><div class="row"><button class="btn sm brass" data-act="adoptRemote">Շարունակել այստեղ</button><button class="btn sm ghost" data-act="closeRemote">Ավարտել գրանցվածով</button></div></div>';
  if (profileStatus === 'unavailable') return h + profileGate() + '</div>';
  h += '<button class="btn block" data-act="adaptiveOpen">Սկսել առաջարկվող մարզումը</button>';
  h += '<section class="sec" data-k="pick"><header class="workout-picker-heading"><h2>Ընտրիր մարզումը</h2>'
    + '</header>';
  const days = workoutRoutineIds(L);
  const visibleDays = nd ? [nd,...days.filter(id => id !== nd)] : days;
  h += workoutDayButtons(visibleDays,L,s,wk,nd)
    + '<p class="small muted">Տևողությունը մոտավոր է և ներառում է հանգիստը։</p>';
  h += '<label class="f" for="startDate">Ամսաթիվ (եթե գրանցում ես անցյալ մարզում)' + dateField('startDate',fv('startDate', c.t)) + '</label></section>';
  return h + '</div>';
}
const HISTORY_BATCH_SIZE = 24;
let workoutHistoryLimit = HISTORY_BATCH_SIZE;
let workoutHistoryDay = '';

function historyCalendarDays(day){
  const first = pd(day);
  first.setDate(1);
  const offset = (first.getDay() + 6) % 7;
  const days = new Date(first.getFullYear(),first.getMonth() + 1,0).getDate();
  return Array.from({length:Math.ceil((offset + days) / 7) * 7},(_,index) =>
    index >= offset && index < offset + days ? addDays(iso(first),index - offset) : '');
}

function historyCalendarDate(value){
  return /^\d{4}-\d{2}-\d{2}$/.test(value) && iso(pd(value)) === value;
}

function workoutHistoryCalendar(sessions){
  const {message} = window.trainingLocale;
  const records = new Map();
  for (const workout of sessions) {
    if (!historyCalendarDate(workout.date)) continue;
    if (!records.has(workout.date)) records.set(workout.date,[]);
    records.get(workout.date).push(workout);
  }
  const today = iso(new Date());
  const day = workoutHistoryDay || records.keys().next().value || today;
  const month = day.slice(0,7);
  const locale = document.documentElement.lang === 'hy' ? 'hy-AM' : 'en-GB';
  const monthLabel = new Intl.DateTimeFormat(locale,{month:'long',year:'numeric'}).format(pd(day));
  const weekday = new Intl.DateTimeFormat(locale,{weekday:'short'});
  const header = Array.from({length:7},(_,index) => '<span aria-hidden="true">'
    + esc(weekday.format(new Date(2024,0,index + 1))) + '</span>').join('');
  const cells = historyCalendarDays(day).map(date => {
    if (!date) return '<span aria-hidden="true"></span>';
    const count = records.get(date)?.length || 0;
    const dots = count ? '<span class="history-day-dots" aria-hidden="true">' + '<i></i>'.repeat(Math.min(3,count)) + '</span>' : '';
    const label = workoutHistoryDate(date) + (count ? ' · ' + message('history.calendarCount',{count}) : '');
    return '<button type="button" class="history-calendar-day" data-k="' + date + '" data-act="historyCalendarDay" data-day="' + date
      + '" aria-label="' + esc(label) + '" aria-pressed="' + (date === day) + '"' + (date === today ? ' aria-current="date"' : '')
      + '><span>' + Number(date.slice(-2)) + '</span>' + dots + '</button>';
  }).join('');
  const move = (direction,label) => '<button type="button" class="icon-btn history-calendar-arrow" data-act="historyCalendarMonth" data-month="'
      + month + '" data-step="' + direction + '" aria-label="' + esc(message(label)) + '">'
      + workoutIcon(direction < 0 ? 'chevronLeft' : 'chevronRight') + '</button>';
  const workouts = records.get(day) || [];
  return '<section class="history-calendar" data-k="history-calendar"><header>'
    + move(-1,'history.previousMonth') + '<h3 aria-live="polite">' + esc(monthLabel) + '</h3>' + move(1,'history.nextMonth')
    + '</header><div class="history-calendar-weekdays">' + header + '</div><div class="history-calendar-grid">' + cells + '</div></section>'
    + '<section class="history-day-detail" data-k="history-day-detail"><h3>' + esc(workoutHistoryDate(day)) + '</h3>'
    + (workouts.length ? workoutMuscleMap(workouts) + workouts.map(session => '<article class="history-day-workout" data-k="' + esc(session.id) + '"><header><div><h4>'
      + esc(workoutHistoryTitle(session)) + '</h4><span class="small muted">'
      + esc(message('workout.doneCount',{count:countDone(session)})) + '</span></div>'
      + (session.deload ? '<span class="chip brass">' + esc(message('workout.deload')) + '</span>' : '') + '</header>'
      + '<div class="import-history">' + completedSessionDetails(session)
      + '</div><button type="button" class="btn sm ghost" data-act="openSession" data-id="' + esc(session.id) + '">'
      + esc(message('history.open')) + '</button></article>').join('')
      : '<p class="empty" role="status">' + esc(message('history.calendarEmptyDay')) + '</p>') + '</section>';
}

function workoutHistoryResults(sessions,query){
  return query.trim() ? workoutHistoryRows(sessions,query) : workoutHistoryCalendar(sessions);
}

function matchWorkoutHistory(sessions, query){
  const terms = exerciseSearchKey(query).split(' ').filter(Boolean);
  return sessions.filter(session => {
    if (!terms.length) return true;
    const exercises = (session.exercises || []).filter(exercise => exercise.sets?.some(set => set?.done));
    const fields = [workoutHistoryTitle(session),session.date,workoutHistoryDate(session.date),dShort(session.date),
      ...exercises.flatMap(exercise => [exercise.displayName,...exerciseSearchTerms(exercise.ex)])];
    const text = exerciseSearchKey(fields.join(' '));
    return terms.every(term => text.includes(term));
  });
}

function workoutHistoryRows(sessions,query){
  const {message} = window.trainingLocale;
  const matches = matchWorkoutHistory(sessions,query);
  if (!matches.length) return '<p class="empty" role="status">' + esc(message('history.noMatches')) + '</p>';
  const months = new Map();
  for (const workout of matches.slice(0,workoutHistoryLimit)) {
    const month = String(workout.date || '').slice(0,7);
    if (!months.has(month)) months.set(month,[]);
    months.get(month).push(workout);
  }
  const locale = document.documentElement.lang === 'hy' ? 'hy-AM' : 'en-GB';
  const label = new Intl.DateTimeFormat(locale,{month:'long',year:'numeric'});
  return [...months].map(([month,workouts]) => {
    const date = pd(workouts[0].date);
    return '<section class="history-month" data-k="' + esc(month) + '">'
      + (Number.isFinite(date.getTime()) ? '<h3>' + esc(label.format(date)) + '</h3>' : '')
      + '<div class="browse-list">' + workouts.map(workout => {
        const minutes = sessMinutes(workout);
        const summary = [workoutHistoryDate(workout.date),message('workout.doneCount',{count:countDone(workout)}),
          minutes ? message('workout.minutes',{minutes}) : ''];
        return '<button type="button" class="list-entry" data-k="' + esc(workout.id) + '" data-act="openSession" data-id="' + esc(workout.id) + '">'
          + '<span class="list-entry-text"><b>' + esc(workoutHistoryTitle(workout)) + '</b>'
          + '<span class="small muted">' + esc(summary.filter(Boolean).join(' · ')) + '</span>'
          + '</span>' + (workout.deload ? '<span class="chip brass">' + esc(message('workout.deload')) + '</span>' : '') + '</button>';
      }).join('') + '</div></section>';
  }).join('') + (matches.length > workoutHistoryLimit ? '<button type="button" class="btn ghost block" data-act="moreWorkoutHistory">'
    + esc(message('history.showMore')) + '</button>' : '');
}

function viewWorkoutHistory(){
  const {message} = window.trainingLocale;
  const sessions = doneSessions(S.sessions).reverse(), query = S.form.historySearch || '';
  return '<div class="page"><section class="sec" data-k="hist"><header><h2>' + esc(message('history.heading')) + '</h2></header>'
    + (sessions.length ? '<label class="f">' + esc(message('history.search')) + '<input type="search" id="historySearch" value="' + esc(query)
      + '" placeholder="' + esc(message('history.searchHint')) + '" autocomplete="off" enterkeyhint="search"></label>' : '')
    + '<div class="history-results" id="historyResults">' + workoutHistoryResults(sessions,sessions.length ? query : '') + '</div>'
    + '</section></div>';
}
function setNumberInput(field, value, set, editing, ei, si, label, placeholder = ''){
  const proposed = !editing && !set.done && !set.entered?.[field] && value != null && value !== '';
  const weight = field === 'w';
  return '<input aria-label="' + esc(label) + '" inputmode="' + (weight ? 'decimal' : 'numeric')
    + '" enterkeyhint="done" maxlength="' + (weight ? 6 : 3) + '" data-f="' + field
    + '" data-ei="' + ei + '" data-si="' + si + '" value="' + esc(proposed ? '' : value) + '"'
    + ' placeholder="' + esc(proposed ? value : placeholder) + '"'
    + (proposed ? ' data-suggestion="' + esc(value) + '"' : '') + '>';
}
function exCard(d, ei, label, nx, editing, s, groupRest){
  const {message} = window.trainingLocale;
  const e = d.exercises[ei], info = exInfo(e.ex), slot = holdPrescription(slotOf(d,e,S.settings),info), rx = rxFor(slot, d.week, s), hist = exerciseWorkoutHistory(e.ex, S.sessions, d, rx.coached), sg = suggest(e.ex, rx, hist, s);
  const timed = info.unit === 's', regularSets = e.sets.filter(set => !set.drop).length;
  const allDone = e.sets.length && e.sets.every(t => t.done), isCur = !!nx && nx.ei === ei, hasDrop = e.sets.some(t => t.drop);
  let prevBest = null; for (const x of hist) { const v = bestE1(x.sets); if (v != null && (prevBest == null || v > prevBest)) prevBest = v; }
  const nowBest = info.noE1 ? null : bestE1(setsOf(e)), isPR = prevBest != null && nowBest != null && nowBest > prevBest + 0.05;
  const rirTxt = rx.rlo == null ? '' : ' · RIR ' + (rx.rlo === rx.rhi ? rx.rlo : rx.rlo + '–' + rx.rhi);
  const loadTxt = sg.load != null ? 'Առաջարկվող քաշը՝ <span class="num">' + (sg.load === 0 ? 'սեփական քաշ' : fmt(sg.load, 2) + ' կգ') + '</span> · Կրկնություններ ըստ սեթերի՝ <span class="num">' + sg.reps.slice(0,regularSets).join(', ') + '</span>' : '';
  let h = '<div class="excard' + (isPR ? ' pr' : isCur ? ' cur' : allDone ? ' done' : '') + '" data-k="e' + ei + '-' + esc(e.ex) + '" id="ex' + ei + '"><div class="ex-h"><div class="nm"><button type="button" class="exercise-link exercise-identity" data-act="exerciseHistory" data-id="' + esc(e.ex) + '">' + exerciseThumbnail(e.ex) + '<span class="exercise-name"><b><span class="lbl">' + esc(label) + '</span><span translate="no">' + esc(workoutExerciseName(e)) + '</span></b></span></button>';
  const optionsLabel = message('workout.exerciseOptions',{exercise:workoutExerciseName(e)});
  h += '</div><button type="button" class="icon-btn exercise-more" data-act="swapOpen" data-ei="' + ei
    + '" aria-haspopup="dialog" aria-label="' + esc(optionsLabel) + '">' + workoutIcon('more') + '</button>';
  const chips = []; if (e.optional) chips.push('<span class="chip">' + esc(message('workout.optional')) + '</span>'); if (hasDrop) chips.push('<span class="tech drop">' + esc(message('workout.dropSet')) + '</span>'); if (slot.ser && e.g) chips.push('<span class="tech ser">' + esc(message('workout.sameMuscle')) + '</span>');
  if (!editing && allDone) chips.push('<span class="exercise-complete">' + workoutIcon('check') + esc(message('workout.exerciseComplete')) + '</span>');
  if (isPR) chips.push('<span class="prchip">Նոր ռեկորդ · e1RM ' + fmt(nowBest,1) + '</span>');
  if (chips.length) h += '<div class="exercise-card-chips row">' + chips.join('') + '</div>';
  h += '</div>';
  const rest = workoutRestSeconds(e,groupRest ?? rx.rest);
  h += '<div class="exercise-log-tools" data-k="tools">'
    + (editing ? '' : '<button type="button" class="exercise-log-tool" data-act="exerciseRest" data-ei="' + ei
      + '" data-seconds="' + rest + '">' + workoutIcon('timer')
      + esc(message('workout.prescribedRest',{time:workoutClock(rest)})) + '</button>')
    + '<details class="exercise-log-note"><summary class="exercise-log-tool" data-act="exerciseNote">'
    + workoutIcon('note') + esc(message('workout.exerciseNote')) + '<span class="exercise-note-mark"' + (e.sessionNote?.trim() ? '' : ' hidden') + '></span>'
    + '</summary><textarea data-ex-note="' + ei + '" rows="2" maxlength="1000" aria-label="' + esc(message('workout.exerciseNote'))
    + '" placeholder="' + esc(message('workout.exerciseNotePlaceholder')) + '">' + esc(e.sessionNote || '') + '</textarea></details></div>';
  if(!editing) h += '<div class="rx">' + regularSets + ' × ' + rx.lo + '–' + rx.hi + esc(workoutTargetUnit(info)) + rirTxt + (rx.flags.includes('tech') ? ' · ' + esc(message('workout.techniqueFlag')) : '') + (barOf(e.ex, s) != null ? ' · ' + esc(message('workout.barWeight')) : '') + '</div>';
  if(!editing && !timed) h += '<details class="sug ' + sg.kind + '"><summary>' + esc(message('workout.trainingSuggestion')) + '</summary><span class="main">' + (sg.kind === 'recover' ? esc(message('planner.loadRecover')) : sg.kind === 'steady' || (rx.coached && sg.kind === 'reps')
    ? esc(message('planner.loadSteady')) : KIND[sg.kind]) + (sg.kind === 'up' ? ' (+' + fmt(sg.inc,2) + ' կգ)' : '') + '</span>' + (loadTxt ? '<span>' + loadTxt + '</span>' : '') + '</details>';
  if (!editing && !timed && barOf(e.ex, s) != null) { const w0 = parseNum(e.sets[0] && e.sets[0].w); h += plateStrip(isFinite(w0) && w0 > 0 ? w0 : sg.load, e.ex, s); }
  const setGrid = timed ? ' timed' : ' with-previous';
  h += '<div class="sets"><div class="set hdr'+setGrid+'" data-k="hdr"><span>#</span>'
    +(timed?'<span>' + esc(message('workout.durationSeconds')) + '</span>':'<span>' + esc(message('workout.previousSet')) + '</span><span>'+esc(message('workout.kg'))+'</span><span>'+esc(workoutAmountUnit(info))+'</span><span>RIR</span>')+'<span class="set-header-check">'+workoutIcon('check')+'</span></div>';
  let reg = 0;
  e.sets.forEach((t, si) => {
    if (!t.drop) reg++;
    const isNext = isCur && nx.si === si, lab = t.drop ? '↓' : String(reg), nm = t.drop ? message('workout.dropSet') : message('workout.setNumber',{number:reg});
    const removable = canRemoveWorkoutSet(t,S.timer?.hold);
    h += '<div class="set-swipe-row" data-k="set-row-' + si + '"' + (removable ? ' data-gesture="set-delete"' : '') + '>';
    h += '<div class="set ' + setGrid + ' ' + (t.done ? 'ok' : 'pending') + (t.drop ? ' drop' : '') + (isNext ? ' next' : '') + (t.warn ? ' warn' : '') + '" data-k="r' + si + (t.drop ? 'd' : '') + '"><button class="i" data-act="dkAim" data-ei="' + ei + '" data-si="' + si + '" aria-label="' + esc(message('workout.focusSet',{set:nm})) + '">' + lab + '</button>';
    if(timed){
      h += setNumberInput('seconds',holdSeconds(t),t,editing,ei,si,message('workout.setDuration',{set:nm}),message('workout.seconds'));
    } else {
      const previous = t.drop ? null : hist[0]?.sets[reg - 1];
      h += '<span class="set-previous">' + (previous ? esc(fmt(previous.w,2)) + ' × ' + esc(previous.r) : '—') + '</span>';
      h += setNumberInput('w',t.w,t,editing,ei,si,message('workout.setWeight',{set:nm}),t.drop ? '≈75%' : message('workout.kg'));
      h += setNumberInput('r',t.r,t,editing,ei,si,message('workout.setReps',{set:nm}));
      h += '<span class="set-rir-select"><select aria-label="' + esc(nm) + ' RIR" data-f="rir" data-ei="' + ei + '" data-si="' + si + '"><option value=""' + (t.rir == null || t.rir === '' ? ' selected' : '') + '>—</option>'
        + [0,1,2,3,4].map(v => '<option value="' + v + '"' + (t.rir !== '' && t.rir != null && Number(t.rir) === v ? ' selected' : '') + '>' + (v === 4 ? '4+' : v) + '</option>').join('')
        + '</select>' + workoutIcon('chevronDown') + '</span>';
    }
    h += '<button class="chk" data-act="setDone" data-ei="' + ei + '" data-si="' + si + '" aria-label="' + esc(message('workout.setComplete',{set:nm})) + '" aria-pressed="' + (t.done ? 'true' : 'false') + '">' + workoutIcon('check') + '</button></div>';
    if (removable) {
      h += '<div class="set-swipe-tray"><span aria-hidden="true">' + esc(nm)
        + '</span><button type="button" class="set-swipe-action" data-act="removeSetRow" data-ei="' + ei
        + '" data-si="' + si + '" aria-label="' + esc(message('workout.deleteSetLabel',{set:nm})) + '">'
        + workoutIcon('trash') + esc(message('workout.delete')) + '</button></div>';
    }
    h += '</div>';
  });
  h += '</div><button type="button" class="exercise-add-set" data-act="addSet" data-ei="' + ei + '">'
    + workoutIcon('plus') + esc(message('workout.menuAddSet')) + '</button>';
  const notes = [info.note, slot.why ? 'Ինչու այստեղ. ' + slot.why : '', hasDrop ? 'Drop-սեթ. վերջին սեթից անմիջապես հետո քաշը ≈ 25%-ով իջեցրու և շարունակիր մինչև RIR 0–1։ Այն չի մտնում քաշի առաջարկի և e1RM-ի հաշվարկի մեջ։' : ''].filter(Boolean);
  if (notes.length) h += '<details class="note"><summary>' + esc(message('workout.technique')) + '</summary><p>' + notes.map(esc).join('</p><p>') + '</p></details>';
  return h + '</div>';
}
function workoutProgressTrack(progress){
  return '<div class="session-progress-track" aria-hidden="true" style="--completion:' + progress.fraction + '"><span></span></div>';
}
function workoutClock(seconds){
  return Math.floor(seconds / 60) + ':' + String(seconds % 60).padStart(2,'0');
}
function workoutElapsed(startedAt, now = Date.now()){
  return workoutClock(Math.max(0,Math.floor((now - startedAt) / 1000)));
}
function workoutSessionMetrics(draft, progress){
  const {message} = window.trainingLocale;
  const volume = draft.exercises.reduce((total,exercise) => {
    if (['m','s'].includes(exInfo(exercise.ex).unit)) return total;
    return total + exercise.sets.reduce((sum,set) => sum + (completedWork(set) ? num(set.w) * num(set.r) : 0),0);
  },0);
  return '<dl class="workout-metrics" data-k="metrics"><div><dt>' + esc(message('workout.sessionDuration')) + '</dt>'
    + '<dd data-workout-elapsed>' + (draft.startedAt ? workoutElapsed(draft.startedAt) : '—') + '</dd></div>'
    + '<div><dt>' + esc(message('workout.sessionVolume')) + '</dt><dd>' + esc(message('workout.weightValue',{weight:fmt(volume,1)})) + '</dd></div>'
    + '<div><dt>' + esc(message('workout.sessionSets')) + '</dt><dd>' + progress.completed + '<small> / ' + progress.total + '</small></dd></div></dl>';
}
function workoutProgressCard(progress){
  const {message} = window.trainingLocale;
  if (progress.stage === 'empty') return '';
  const milestoneKeys = {
    start:'workout.progress.start', underway:'workout.progress.underway', half:'workout.progress.half',
    last:'workout.progress.last', complete:'workout.progress.complete',
  };
  const title = message('workout.progressTitle');
  const tally = message('workout.progressCount',{completed:progress.completed,total:progress.total});
  return '<div class="session-progress" data-k="session-progress" data-stage="' + progress.stage + '">'
    + '<div class="session-progress-heading"><span>' + esc(title) + '</span><strong>' + esc(tally) + '</strong></div>'
    + '<div role="progressbar" aria-label="' + esc(title) + '" aria-valuemin="0" aria-valuemax="' + progress.total + '" aria-valuenow="' + progress.completed + '" aria-valuetext="' + esc(tally) + '">'
    + workoutProgressTrack(progress) + '</div>'
    + '<p class="session-progress-note" role="status">' + esc(message(milestoneKeys[progress.stage])) + '</p></div>';
}
function viewLogger(c){
  const {message} = window.trainingLocale;
  const d = S.draft, s = c.s, editing = d.status === 'done', D = (LAYOUTS[d.layout] || layoutOf(s))[d.day] || { name: d.day };
  const title = d.day === 'adaptive' || Object.hasOwn(UPPER_CALF_ROUTINES,d.day)
    || (editing && Object.hasOwn(HISTORY_TITLES, d.id)) ? workoutHistoryTitle(d)
    : d.day === D.name ? d.day : d.day + ' · ' + D.name;
  const flags = []; if (d.week >= 1 && d.week <= 3) flags.push('<span class="chip">' + esc(message('workout.readaptation')) + '</span>'); if (d.deload) flags.push('<span class="chip brass">' + esc(message('workout.deload')) + '</span>');
  const sequence = new WorkoutSequence(d,S.settings);
  const nx = editing ? null : sequence.next(), em = d.estimatedMinutes || estMinutes(d.day, s, Math.max(1, d.week || 1));
  let h = '<div class="page workout-page">';
  if (!editing && isStale(d)) { const la = lastActivity(d); h += '<div class="alert warn" data-k="stale"><b>Այս մարզումը բաց է ' + hoursOpen(d) + ' ժամ</b><p>Վերջին գործողությունը՝ ' + dWd(iso(new Date(la))) + ', ' + hhmm(la) + '։ Եթե մարզումն արդեն ավարտվել է, փակիր այն գրանցված սեթերով. տևողությունը կհաշվվի մինչև վերջին նշված սեթը։</p><div class="row"><button class="btn sm brass" data-act="staleFinish">Ավարտել գրանցվածով</button><button class="btn sm ghost" data-act="staleKeep">Շարունակել</button><button class="btn sm quiet" data-act="discard">Ջնջել</button></div></div>'; }
  const progress = workoutProgress(d);
  h += '<section class="sess-head" data-k="head"><div class="workout-session-title"><div><span class="eyebrow">' + esc(editing ? message('workout.editing') : message('workout.active')) + '</span><h2>' + esc(title) + '</h2></div>'
    + (editing ? '' : '<button type="button" class="btn brass" data-act="finish">' + esc(message('workout.finishShort')) + '</button>') + '</div>'
    + (editing ? '' : workoutSessionMetrics(d,progress) + workoutProgressCard(progress))
    + '<details class="workout-session-details"><summary>' + esc(message('workout.sessionDetails')) + '</summary><div class="row">' + flags.join('') + (d.week>0?'<span class="chip">'+esc(message('workout.week',{week:d.week}))+'</span>':'') + (em && !editing ? '<span class="chip">≈ ' + esc(message('workout.minutes',{minutes:em})) + '</span>' : '') + (editing ? '<span class="chip">' + esc(message('workout.doneCount',{count:countDone(d)})) + '</span>' : '') + '</div>' + '<button class="btn sm ghost" data-act="exerciseOrder">' + esc(message('workout.order')) + '</button>';
  h += '<div class="sess-meta"><label class="f" for="dDate">' + esc(message('workout.date')) + dateField('dDate',d.date,{draftField:'date'}) + '</label><label class="f" for="dBw">' + esc(message('workout.bodyWeight')) + '<input id="dBw" data-df="bw" inputmode="decimal" enterkeyhint="done" autocomplete="off" placeholder="' + (c.Wt ? fmtF(c.Wt,1) : '—') + '" value="' + esc(d.bw||'') + '"></label><label class="f" for="dSleep">' + esc(message('workout.sleepHours')) + '<input id="dSleep" data-df="sleep" inputmode="decimal" enterkeyhint="done" placeholder="—" value="' + esc(d.sleep||'') + '"></label></div></details></section>';
  sequence.blocks.forEach((b, bi) => {
    const multi = b.members.length > 1;
    if (multi) { const R = Math.max(...b.members.map(ei => d.exercises[ei].sets.filter(t => !t.drop).length));
      h += '<section class="blk ' + b.meta.t + '" data-k="b' + bi + '-' + esc(b.g) + '"><div class="blk-h"><span class="bl">' + b.letter + '</span><span class="bt">' + GT[b.meta.t] + '</span><span class="bs">' + R + ' շրջան · ' + b.members.map((ei, i) => b.letter + (i+1)).join(' → ') + ' → հանգիստ ' + workoutClock(workoutRestSeconds(d.exercises[b.members[0]],b.meta.rest)) + (b.meta.hy ? ' · ' + esc(b.meta.hy) : '') + '</span></div>'; }
    b.members.forEach((ei, mi) => { h += exCard(d, ei, multi ? b.letter + (mi + 1) : b.letter, nx, editing, s, multi ? b.meta.rest : null); });
    if (multi) h += '</section>';
  });
  h += '<button class="btn ghost block" data-act="addExOpen" data-k="addEx">+ Ավելացնել վարժություն</button>';
  h += '<label class="f" for="dNote" data-k="note">' + esc(message('workout.notes')) + '<textarea id="dNote" data-df="note" rows="2">' + esc(d.note||'') + '</textarea></label>';
  h += '<div class="workout-actions" data-k="acts">'
    + (editing ? '<button class="btn quiet" data-act="discard">' + esc(message('workout.cancel')) + '</button>' : '')
    + '<button class="btn brass block" data-act="finish">' + esc(editing ? message('workout.saveChanges') : message('workout.finish')) + '</button></div>';
  h += '<div class="workout-discard" data-k="workout-discard">'
    + (editing ? '<button class="btn quiet" data-act="delSession" data-id="' + esc(d.id) + '">' + esc(message('workout.deleteHistory')) + '</button>'
      : '<button class="btn quiet" data-act="discard">' + esc(message('workout.discardActive')) + '</button>')
    + '</div>';
  h += '</div>';
  return h;
}

