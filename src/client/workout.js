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
  const s = d.layout === 'personal' ? {...S.settings,grouping:false} : S.settings, rx = rxFor(slot, d.week, s), sg = timed ? null : suggest(exId, rx, exerciseWorkoutHistory(exId, S.sessions, d), s);
  const seconds = timed ? suggestedHold(exId,rx,S.sessions,d) : '';
  const sets = []; for (let i = 0; i < rx.sets; i++) sets.push(timed ? {seconds,w:'',r:'',rir:null,done:false} : {w:sg.load != null ? String(sg.load) : '',r:String(sg.reps[i] ?? rx.lo),rir:null,done:false});
  if (rx.drop) sets.push({ w: sg.load != null ? String(dropLoad(sg.load, incOf(exId, s))) : '', r: String(Math.max(6, rx.lo - 2)), rir: null, done: false, drop: true, auto: true });
  const e = { slot: slot.id, ex: exId, sets, ...(d.layout === 'personal' ? { prescription:slot } : {}) }, D = (LAYOUTS[d.layout] || {})[d.day];
  if (slot.g && s.grouping !== false && D && D.groups && D.slots.includes(slot)) e.g = slot.g;
  return e;
}
function findSlot(id, pref){ for (const lay of [pref, 'full', 'pdf']) { const L = LAYOUTS[lay]; if (!L) continue; for (const k of ORDER) { const x = L[k]?.slots.find(z => z.id === id || (ALTS[z.id]||[]).includes(id)); if (x) return x; } } return null; }
function slotOf(d, e){ if(e.prescription)return e.prescription; const L = LAYOUTS[d.layout] || layoutOf(S.settings); return (L[d.day] && L[d.day].slots.find(x => x.id === e.slot)) || findSlot(e.slot, d.layout) || { id:e.slot, sets:3, lo:8, hi:12, rir:[1,2], rest:90, why:'' }; }
/* blocks of the session as it was built (e.g = block letter of the plan) */
function sessBlocks(d){
  const D = (LAYOUTS[d.layout] || layoutOf(S.settings))[d.day] || {}, out = [];
  (d.exercises || []).forEach((e, ei) => { const g = e.g || null, last = out[out.length-1]; if (g && last && last.g === g) last.members.push(ei); else out.push({ g: g || '#' + ei, members:[ei] }); });
  out.forEach((b, bi) => { b.letter = String.fromCharCode(65 + bi);
    if (b.members.length > 1) b.meta = Object.assign({ t:'superset', rest:90, go:20 }, (D.groups && D.groups[b.g]) || {});
    else b.meta = { t:'single', rest: rxFor(slotOf(d, d.exercises[b.members[0]]), d.week, S.settings).rest, go:0 }; });
  return out;
}
function memberSeq(e){ const reg = [], out = []; (e.sets||[]).forEach((t, si) => { if (!t.drop) reg.push(si); }); reg.forEach((si, r) => out.push({ si, round:r })); (e.sets||[]).forEach((t, si) => { if (t.drop) out.push({ si, round: Math.max(0, reg.length - 1), drop:true }); }); return out; }
// the order sets are meant to be done in: round by round inside a block (B1 s1, B2 s1, B1 s2 …), a drop right after its top set
function orderOf(d){
  const list = [];
  sessBlocks(d).forEach((b, bi) => {
    const seqs = b.members.map(ei => memberSeq(d.exercises[ei]));
    const R = Math.max(0, ...seqs.map(q => q.reduce((m, x) => Math.max(m, x.round + 1), 0)));
    for (let r = 0; r < R; r++) b.members.forEach((ei, mi) => seqs[mi].filter(x => x.round === r).sort((x, y) => (x.drop ? 1 : 0) - (y.drop ? 1 : 0)).forEach(x => list.push({ ei, si: x.si, bi, round: r, drop: !!x.drop })));
  });
  return list;
}
function lastTicked(d){ let b = null; (d.exercises||[]).forEach((e, ei) => (e.sets||[]).forEach((t, si) => { if (t && t.done && t.at && (!b || t.at >= b.at)) b = { ei, si, at: t.at }; })); return b; }
// the dock follows the lifter: an explicit aim (tap on a set number / skip), else the first open set after the last ticked one, else the first open set
function nextSet(d){
  const L = orderOf(d), pend = o => !d.exercises[o.ei].sets[o.si].done;
  if (d.ptr) { const p = L.find(o => o.ei === d.ptr.ei && o.si === d.ptr.si); if (p && pend(p)) return p; }
  const lt = lastTicked(d), i = lt ? L.findIndex(o => o.ei === lt.ei && o.si === lt.si) : -1;
  return L.slice(i + 1).find(pend) || L.find(pend) || null;
}
function nextAfter(d, ei, si){ const L = orderOf(d), i = L.findIndex(o => o.ei === ei && o.si === si), pend = o => !d.exercises[o.ei].sets[o.si].done; return { cur: L[i] || null, next: L.slice(i + 1).find(pend) || L.slice(0, Math.max(0, i)).find(pend) || null }; }
function blockLabel(d, ei){ for (const b of sessBlocks(d)) { const i = b.members.indexOf(ei); if (i >= 0) return b.letter + (b.members.length > 1 ? (i + 1) : ''); } return ''; }
function countDone(x){ return (x.exercises||[]).reduce((t,e) => t + (e.sets||[]).filter(z => z && z.done).length, 0); }
function lastActivity(d){ let m = d.startedAt || 0; for (const e of d.exercises || []) for (const t of e.sets || []) if (t && t.at && t.at > m) m = t.at; return m; }
function isStale(d){ return !!d && d.status === 'active' && Date.now() - lastActivity(d) > 6*3600e3 && !(d.staleOk && Date.now() - d.staleOk < 6*3600e3); }
function hoursOpen(d){ return Math.max(1, Math.round((Date.now() - (d.startedAt || Date.now()))/3600e3)); }
function hhmm(ts){ const d = new Date(ts); return String(d.getHours()).padStart(2,'0') + ':' + String(d.getMinutes()).padStart(2,'0'); }
function sessMinutes(x){ if (x.firstAt && x.lastAt) return Math.max(1, Math.round((x.lastAt - x.firstAt)/60000) + 1); if (x.finishedAt && x.startedAt) { const m = Math.round((x.finishedAt - x.startedAt)/60000); return m > 0 && m < 240 ? m : null; } return null; }
let draftT = 0;
function saveDraft(immediate){
  if (!S.draft) return;
  const saved = lsSet(DRAFT_KEY,S.draft.status === 'active' ? S.draft : null);
  if (!saved && S.draft.status === 'active') {
    toast('Այս սարքում պահելը չհաջողվեց։ Մարզումն ավարտելուց հետո ստուգիր ամպային պահպանումը։');
  }
  clearTimeout(draftT);
  if (S.draft.status !== 'active') return;
  const go = () => { if (S.draft && S.draft.status === 'active') Store.put('sessions', S.draft.id, clone(S.draft)); };
  if (immediate) go(); else draftT = setTimeout(go, 1500);
}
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
  return Object.hasOwn(HISTORY_TITLES,session.id) ? message(HISTORY_TITLES[session.id])
    : Object.hasOwn(FOCUS_ROUTINES,session.day) ? FOCUS_ROUTINES[session.day].name : session.day;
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
function viewWorkoutHistory(){
  const {message} = window.trainingLocale;
  const ds = doneSessions(S.sessions).reverse();
  let h = '<div class="page"><section class="sec" data-k="hist"><header><h2>' + esc(message('history.heading')) + '</h2></header>';
  if (!ds.length) h += '<div class="empty">' + esc(message('history.empty')) + '</div>';
  else { h += '<div class="card flat"><div class="list">' + ds.slice(0, 40).map(x => { const n = countDone(x), pi = perfIndex(x, S.sessions), mins = sessMinutes(x);
      return '<div class="li" data-k="h' + esc(x.id) + '"><div class="main"><div class="t">' + esc(workoutHistoryTitle(x)) + (x.deload ? ' <span class="chip brass">' + esc(message('workout.deload')) + '</span>' : '') + '</div><div class="s">' + esc(workoutHistoryDate(x.date)) + (x.week > 0 ? ' · ' + esc(message('workout.week',{week:x.week})) : '') + ' · ' + esc(message('workout.doneCount',{count:n})) + (mins ? ' · ' + esc(message('workout.minutes',{minutes:mins})) : '') + (pi != null ? ' · e1RM ' + sgn(pi,1) + '%' : '') + (x.sleep ? ' · ' + esc(message('workout.sleep',{hours:x.sleep})) : '') + '</div></div><button class="btn sm ghost" data-act="openSession" data-id="' + esc(x.id) + '">' + esc(message('history.open')) + '</button></div>'; }).join('') + '</div></div>'; }
  h += '</section></div>';
  return h;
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
function exCard(d, ei, label, nx, editing, s, single){
  const {message} = window.trainingLocale;
  const e = d.exercises[ei], info = exInfo(e.ex), slot = holdPrescription(slotOf(d,e),info), rx = rxFor(slot, d.week, s), hist = exerciseWorkoutHistory(e.ex, S.sessions, d), sg = suggest(e.ex, rx, hist, s);
  const timed = info.unit === 's', regularSets = e.sets.filter(set => !set.drop).length;
  const allDone = e.sets.length && e.sets.every(t => t.done), isCur = !!nx && nx.ei === ei, hasDrop = e.sets.some(t => t.drop);
  let prevBest = null; for (const x of hist) { const v = bestE1(x.sets); if (v != null && (prevBest == null || v > prevBest)) prevBest = v; }
  const nowBest = info.noE1 ? null : bestE1(setsOf(e)), isPR = prevBest != null && nowBest != null && nowBest > prevBest + 0.05;
  const rirTxt = rx.rlo == null ? '' : ' · RIR ' + (rx.rlo === rx.rhi ? rx.rlo : rx.rlo + '–' + rx.rhi);
  const lastTxt = sg.last ? 'Նախորդ մարզումը (' + dShort(sg.last.date) + ')՝ ' + sg.last.sets.map(t => fmt(t.w,2) + '×' + t.r + (t.rir != null ? '@' + t.rir : '')).join(', ') : '';
  const loadTxt = sg.load != null ? 'Առաջարկվող քաշը՝ <span class="num">' + (sg.load === 0 ? 'սեփական քաշ' : fmt(sg.load, 2) + ' կգ') + '</span> · Կրկնություններ ըստ սեթերի՝ <span class="num">' + sg.reps.slice(0,regularSets).join(', ') + '</span>' : '';
  let h = '<div class="excard' + (isPR ? ' pr' : isCur ? ' cur' : allDone ? ' done' : '') + '" data-k="e' + ei + '-' + esc(e.ex) + '" id="ex' + ei + '"><div class="ex-h"><div class="nm"><button type="button" class="exercise-link exercise-identity" data-act="exerciseHistory" data-id="' + esc(e.ex) + '">' + exerciseThumbnail(e.ex) + '<span class="exercise-name"><b><span class="lbl">' + esc(label) + '</span><span translate="no">' + esc(workoutExerciseName(e)) + '</span></b></span></button>';
  const chips = []; if (e.optional) chips.push('<span class="chip">' + esc(message('workout.optional')) + '</span>'); if (hasDrop) chips.push('<span class="tech drop">' + esc(message('workout.dropSet')) + '</span>'); if (slot.ser && e.g) chips.push('<span class="tech ser">' + esc(message('workout.sameMuscle')) + '</span>');
  if (isPR) chips.push('<span class="prchip">Նոր ռեկորդ · e1RM ' + fmt(nowBest,1) + '</span>');
  if (chips.length) h += '<span class="row" style="margin-top:6px;gap:6px">' + chips.join('') + '</span>';
  h += '</div><div class="ex-actions">' + formButton(e.ex) + exerciseHistoryButton(e.ex) + '<button class="btn sm ghost" data-act="swapOpen" data-ei="' + ei + '" aria-label="' + esc(message('workout.editExercise')) + '">' + esc(message('workout.edit')) + '</button></div></div>';
  if(!editing) h += '<div class="rx">' + regularSets + ' × ' + rx.lo + '–' + rx.hi + esc(workoutTargetUnit(info)) + rirTxt + (single ? ' · ' + esc(message('workout.prescribedRest',{time:window.trainingLocale.text(restTxt(rx.rest))})) : '') + (rx.flags.includes('tech') ? ' · ' + esc(message('workout.techniqueFlag')) : '') + (barOf(e.ex, s) != null ? ' · ' + esc(message('workout.barWeight')) : '') + '</div>';
  if(!editing && !timed) h += '<div class="sug ' + sg.kind + '"><span class="main">' + KIND[sg.kind] + (sg.kind === 'up' ? ' (+' + fmt(sg.inc,2) + ' կգ)' : '') + '</span>' + (loadTxt ? '<span>' + loadTxt + '</span>' : '') + (lastTxt ? '<span class="last">' + esc(lastTxt) + '</span>' : '') + '</div>';
  if (!editing && !timed && barOf(e.ex, s) != null) { const w0 = parseNum(e.sets[0] && e.sets[0].w); h += plateStrip(isFinite(w0) && w0 > 0 ? w0 : sg.load, e.ex, s); }
  h += '<div class="sets"><div class="set hdr'+(timed?' timed':'')+'" data-k="hdr"><span>#</span>'
    +(timed?'<span>' + esc(message('workout.durationSeconds')) + '</span>':'<span>'+esc(message('workout.kg'))+'</span><span>'+esc(workoutAmountUnit(info))+'</span><span>RIR</span>')+'<span></span></div>';
  let reg = 0;
  e.sets.forEach((t, si) => {
    if (!t.drop) reg++;
    const isNext = isCur && nx.si === si, lab = t.drop ? '↓' : String(reg), nm = t.drop ? message('workout.dropSet') : message('workout.setNumber',{number:reg});
    h += '<div class="set ' + (timed?'timed ':'') + (t.done ? 'ok' : 'pending') + (t.drop ? ' drop' : '') + (isNext ? ' next' : '') + (t.warn ? ' warn' : '') + '" data-k="r' + si + (t.drop ? 'd' : '') + '"><button class="i" data-act="dkAim" data-ei="' + ei + '" data-si="' + si + '" aria-label="' + esc(message('workout.focusSet',{set:nm})) + '">' + lab + '</button>';
    if(timed){
      h += setNumberInput('seconds',holdSeconds(t),t,editing,ei,si,message('workout.setDuration',{set:nm}),message('workout.seconds'));
    } else {
      h += setNumberInput('w',t.w,t,editing,ei,si,message('workout.setWeight',{set:nm}),t.drop ? '≈75%' : message('workout.kg'));
      h += setNumberInput('r',t.r,t,editing,ei,si,message('workout.setReps',{set:nm}));
      h += '<select aria-label="' + esc(nm) + ' RIR" data-f="rir" data-ei="' + ei + '" data-si="' + si + '"><option value=""' + (t.rir == null ? ' selected' : '') + '>' + (rx.rlo == null ? '—' : 'RIR') + '</option>' + [0,1,2,3,4].map(v => '<option value="' + v + '"' + (t.rir === v ? ' selected' : '') + '>' + (v === 4 ? '4+' : v) + '</option>').join('') + '</select>';
    }
    h += '<button class="chk" data-act="setDone" data-ei="' + ei + '" data-si="' + si + '" aria-label="' + esc(message('workout.setComplete',{set:nm})) + '" aria-pressed="' + (t.done ? 'true' : 'false') + '"><svg viewBox="0 0 24 24"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg></button></div>';
  });
  h += '</div><div class="ex-f"><button class="btn sm ghost" data-act="addSet" data-ei="' + ei + '">' + esc(message('workout.addSet')) + '</button><button class="btn sm quiet" data-act="delSet" data-ei="' + ei + '">' + esc(message('workout.removeSet')) + '</button>' + (info.noE1 ? '' : '<button class="btn sm quiet" data-act="dropToggle" data-ei="' + ei + '">' + (hasDrop ? esc(message('workout.removeDrop')) : esc(message('workout.addDrop'))) + '</button>') + '<span class="spacer"></span></div>';
  const notes = [info.note, slot.why ? 'Ինչու այստեղ. ' + slot.why : '', hasDrop ? 'Drop-սեթ. վերջին սեթից անմիջապես հետո քաշը ≈ 25%-ով իջեցրու և շարունակիր մինչև RIR 0–1։ Այն չի մտնում քաշի առաջարկի և e1RM-ի հաշվարկի մեջ։' : ''].filter(Boolean);
  if (notes.length) h += '<details class="note"><summary>' + esc(message('workout.technique')) + '</summary><p>' + notes.map(esc).join('</p><p>') + '</p></details>';
  return h + '</div>';
}
function viewLogger(c){
  const {message} = window.trainingLocale;
  const d = S.draft, s = c.s, editing = d.status === 'done', D = (LAYOUTS[d.layout] || layoutOf(s))[d.day] || { name: d.day };
  const title = d.day === 'adaptive' || (editing && Object.hasOwn(HISTORY_TITLES, d.id)) ? workoutHistoryTitle(d)
    : d.day === D.name ? d.day : d.day + ' · ' + D.name;
  const flags = []; if (d.week >= 1 && d.week <= 3) flags.push('<span class="chip">' + esc(message('workout.readaptation')) + '</span>'); if (d.deload) flags.push('<span class="chip brass">' + esc(message('workout.deload')) + '</span>');
  const nx = editing ? null : nextSet(d), em = d.estimatedMinutes || estMinutes(d.day, s, Math.max(1, d.week || 1));
  let h = '<div class="page">';
  if (!editing && isStale(d)) { const la = lastActivity(d); h += '<div class="alert warn" data-k="stale"><b>Այս մարզումը բաց է ' + hoursOpen(d) + ' ժամ</b><p>Վերջին գործողությունը՝ ' + dWd(iso(new Date(la))) + ', ' + hhmm(la) + '։ Եթե մարզումն արդեն ավարտվել է, փակիր այն գրանցված սեթերով. տևողությունը կհաշվվի մինչև վերջին նշված սեթը։</p><div class="row"><button class="btn sm brass" data-act="staleFinish">Ավարտել գրանցվածով</button><button class="btn sm ghost" data-act="staleKeep">Շարունակել</button><button class="btn sm quiet" data-act="discard">Ջնջել</button></div></div>'; }
  h += '<section class="sess-head" data-k="head"><span class="eyebrow">' + esc(editing ? message('workout.editing') : message('workout.active')) + '</span><h2>' + esc(title) + '</h2><div class="row">' + flags.join('') + (d.week>0?'<span class="chip">'+esc(message('workout.week',{week:d.week}))+'</span>':'') + (em && !editing ? '<span class="chip">≈ ' + esc(message('workout.minutes',{minutes:em})) + '</span>' : '') + '<span class="chip">' + esc(message('workout.doneCount',{count:countDone(d)})) + '</span></div><button class="btn sm ghost" data-act="exerciseOrder">' + esc(message('workout.order')) + '</button>';
  h += '<div class="sess-meta"><label class="f" for="dDate">' + esc(message('workout.date')) + dateField('dDate',d.date,{draftField:'date'}) + '</label><label class="f" for="dBw">' + esc(message('workout.bodyWeight')) + '<input id="dBw" data-df="bw" inputmode="decimal" enterkeyhint="done" autocomplete="off" placeholder="' + (c.Wt ? fmtF(c.Wt,1) : '—') + '" value="' + esc(d.bw||'') + '"></label><label class="f" for="dSleep">' + esc(message('workout.sleepHours')) + '<input id="dSleep" data-df="sleep" inputmode="decimal" enterkeyhint="done" placeholder="—" value="' + esc(d.sleep||'') + '"></label></div></section>';
  sessBlocks(d).forEach((b, bi) => {
    const multi = b.members.length > 1;
    if (multi) { const R = Math.max(...b.members.map(ei => d.exercises[ei].sets.filter(t => !t.drop).length));
      h += '<section class="blk ' + b.meta.t + '" data-k="b' + bi + '-' + esc(b.g) + '"><div class="blk-h"><span class="bl">' + b.letter + '</span><span class="bt">' + GT[b.meta.t] + '</span><span class="bs">' + R + ' շրջան · ' + b.members.map((ei, i) => b.letter + (i+1)).join(' → ') + ' → հանգիստ ' + restTxt(b.meta.rest) + (b.meta.hy ? ' · ' + esc(b.meta.hy) : '') + '</span></div>'; }
    b.members.forEach((ei, mi) => { h += exCard(d, ei, multi ? b.letter + (mi + 1) : b.letter, nx, editing, s, !multi); });
    if (multi) h += '</section>';
  });
  h += '<button class="btn ghost block" data-act="addExOpen" data-k="addEx">+ Ավելացնել վարժություն</button>';
  h += '<label class="f" for="dNote" data-k="note">' + esc(message('workout.notes')) + '<textarea id="dNote" data-df="note" rows="2">' + esc(d.note||'') + '</textarea></label>';
  h += '<div class="sticky-actions" data-k="acts"><button class="btn danger" data-act="discard">' + esc(editing ? message('workout.cancel') : message('workout.delete')) + '</button><button class="btn brass block" data-act="finish">' + esc(editing ? message('workout.saveChanges') : message('workout.finish')) + '</button></div>';
  if (editing) h += '<button class="btn quiet" data-act="delSession" data-id="' + esc(d.id) + '" data-k="delS">' + esc(message('workout.deleteHistory')) + '</button>';
  h += '</div>';
  return h;
}

