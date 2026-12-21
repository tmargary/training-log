/* ---------- timer + dock ---------- */
let audioCtx = null;
let audioResume = null;
function unlockAudio(preview = false){
  if (!preview && S.settings.beep === false) return;
  try {
    const Audio = window.AudioContext || window.webkitAudioContext;
    if (!audioCtx || audioCtx.state === 'closed') {
      if (!Audio) return;
      audioCtx = new Audio();
      audioResume = null;
    }
    if (audioCtx.state !== 'running' && !audioResume) {
      const pending = Promise.resolve(audioCtx.resume()).catch(() => {});
      audioResume = pending;
      pending.then(() => { if (audioResume === pending) audioResume = null; });
    }
    return audioCtx;
  } catch {}
}

const TIMER_CUES = {
  tick: {tones:[1040], duration:0.07, volume:0.08},
  go: {tones:[1040], vibration:120, duration:0.18, volume:0.22},
  rest: {tones:[740, 990], vibration:[160, 90, 200], duration:0.19, volume:0.22},
  hold: {tones:[990, 740], vibration:[160, 90, 200], duration:0.19, volume:0.22},
};
function playTimerCue(mode, stillCurrent = () => true, preview = false){
  const enabled = () => preview || S.settings.beep !== false;
  if (!enabled() || !stillCurrent()) return;
  const {tones, vibration, duration, volume} = TIMER_CUES[mode] || TIMER_CUES.rest;
  if (vibration) {
    try { window.navigator?.vibrate?.(vibration); } catch {}
  }
  const requestedAt = Date.now();
  const context = unlockAudio(preview);
  if (!context) return;
  const play = () => {
    if (context.state !== 'running' || !enabled() ||
        Date.now() - requestedAt > 1000 || !stillCurrent()) return;
    try {
      const start = context.currentTime + 0.01;
      tones.forEach((frequency, index) => {
        const oscillator = context.createOscillator();
        const gain = context.createGain();
        const at = start + index * (duration + 0.07);
        oscillator.frequency.value = frequency;
        gain.gain.setValueAtTime(0, at);
        gain.gain.linearRampToValueAtTime(volume, at + 0.012);
        gain.gain.linearRampToValueAtTime(0, at + duration);
        oscillator.connect(gain);
        gain.connect(context.destination);
        oscillator.onended = () => { oscillator.disconnect(); gain.disconnect(); };
        oscillator.start(at);
        oscillator.stop(at + duration);
      });
    } catch {}
  };
  if (context.state === 'running') play();
  else audioResume?.then(play);
}

function timerFinished(mode, key, stillCurrent, exercise){
  if (document.hidden) return;
  const {message} = window.trainingLocale;
  const heading = message(key);
  toast(exercise ? message('timer.withNextExercise',{heading,exercise:workoutExerciseName(exercise)}) : heading, exercise?.ex);
  playTimerCue(mode, () => !document.hidden && stillCurrent());
}

function startTimer(sec, label, mode){ S.timer = { end: Date.now() + sec*1000, total: sec, label, mode: mode || 'rest', beeped:false }; renderDock(); }
function timerTxt(){ const t = S.timer; if (!t) return ''; const left = t.hold ? Math.max(0,Math.ceil((t.end - Date.now())/1000)) : Math.round((t.end - Date.now())/1000), a = Math.abs(left); return (!t.hold && left <= 0 ? '+' : '') + Math.floor(a/60) + ':' + String(a%60).padStart(2,'0'); }
function timerLab(timer = S.timer, now = Date.now()){
  if (!timer) return '';
  const {message} = window.trainingLocale;
  if (timer.hold) {
    if (timer.mode === 'switch') return message('timer.switchSide');
    if (timer.hold.sides === 2) return message('timer.side',{side:timer.hold.side});
    return message('timer.hold');
  }
  if (timer.end <= now) return message('timer.next');
  return timer.mode === 'go' ? message('timer.transition') : message('timer.rest');
}
function renderTimer(){
  const t = S.timer, tab = document.querySelector('.tab[data-tab="workout"] .tab-timer'), txt = timerTxt();
  const elapsed = document.querySelector('[data-workout-elapsed]');
  if (elapsed && S.draft?.startedAt) {
    const duration = workoutElapsed(S.draft.startedAt);
    if (elapsed.textContent !== duration) elapsed.textContent = duration;
  }
  if (S.draft?.status === 'active' && t && !t.hold && t.end <= Date.now() && !t.beeped && !document.hidden) {
    t.beeped = true;
    const draft = S.draft, end = t.end;
    const key = t.mode === 'go' ? 'timer.transitionComplete' : 'timer.restComplete';
    timerFinished(t.mode,key,
      () => S.draft === draft && S.timer === t && t.end === end,dkTarget()?.e);
  }
  const box = document.querySelector('#dock .tbox');
  if (box && t) { box.classList.toggle('over', t.end <= Date.now()); const tt = box.querySelector('.tt'), tm = box.querySelector('.tm'), lab = timerLab(); if (tt && tt.textContent !== txt) tt.textContent = txt; if (tm && tm.textContent !== lab) tm.textContent = lab; }
  if (tab) {
    tab.hidden = !t || (S.tab === 'workout' && currentPane() === 'train');
    if (tab.textContent !== txt) tab.textContent = txt;
    tab.closest('.tab').classList.toggle('has-session', S.draft?.status === 'active');
  }
}
setInterval(() => { if (S.timer?.hold) advanceHold(); const t = S.timer; if (t && !t.hold && Date.now() - t.end > (t.mode === 'go' ? 6000 : 180000)) { S.timer = null; renderDock(); } renderTimer(); }, 500);
function startHold(){
  const target = dkTarget();
  if (!target || target.d.status !== 'active') return;
  const info = exInfo(target.e.ex);
  if (info.unit !== 's') return;
  const rx = rxFor(holdPrescription(slotOf(target.d,target.e,S.settings),info),target.d.week,S.settings);
  const duration = holdSeconds(target.st) === '' ? rx.lo : Number(holdSeconds(target.st));
  if (!Number.isInteger(duration) || duration < 1 || duration > 300) { toast('Մուտքագրիր 1–300 վայրկյան։'); return; }
  unlockAudio();
  const now = Date.now();
  S.timer = {mode:'work',end:now + duration*1000,hold:{
    draft:target.d,exercise:target.e,set:target.st,side:1,sides:info.ps ? 2 : 1,duration,started:now,
  }};
  renderDock();
}

function holdTransition(timer,now,early = false){
  const {hold,mode,end} = timer;
  if (mode === 'switch') {
    return now >= end ? {mode:'work',end:now + hold.duration*1000,hold:{...hold,side:2,started:now}} : null;
  }
  if (!early && now < end) return null;
  const elapsed = Math.min(hold.duration,Math.max(0,Math.floor((now-hold.started)/1000)));
  if (early && !elapsed) return null;
  if (hold.sides === 2 && hold.side === 1)
    return {mode:'switch',end:now+5000,hold:{...hold,firstSeconds:elapsed}};
  return {seconds:hold.sides === 2 ? Math.min(hold.firstSeconds,elapsed) : elapsed};
}

function advanceHold(early = false){
  const timer = S.timer;
  if (!timer?.hold) return;
  const {hold} = timer, target = dkTarget(), now = Date.now();
  if (target?.d !== hold.draft || target.e !== hold.exercise || target.st !== hold.set || target.st.done) {
    S.timer = null; renderDock(); return;
  }
  const next = holdTransition(timer,now,early);
  if (!next) {
    const remaining = Math.ceil((timer.end-now)/1000);
    if (!document.hidden && timer.mode === 'work' && remaining > 0 && remaining <= 3 && timer.lastTick !== remaining) {
      timer.lastTick = remaining; playTimerCue('tick', () => !document.hidden && S.timer === timer && Date.now() < timer.end);
    }
    return;
  }
  if (next.mode) {
    S.timer = next;
    if (now >= timer.end) timerFinished('go', next.mode === 'switch' ? 'timer.switchSide' : 'timer.startSecondSide',
      () => S.timer === next);
    renderDock(); return;
  }
  S.timer = null;
  enterSetValue(target.st,'seconds',next.seconds);
  if (tickSet(target.nx.ei,target.nx.si)) {
    afterTick(target.nx.ei,target.nx.si);
    const rest = S.timer;
    if (now >= timer.end) timerFinished('hold', 'timer.holdComplete',
      () => S.draft === hold.draft && S.timer === rest);
  }
  else renderDock();
}

function renderDock(){
  const el = $('dock'), d = S.draft, show = !!(d && d.status === 'active' && Array.isArray(d.exercises) && S.tab === 'workout' && currentPane() === 'train' && S.view !== 'crash');
  document.body.classList.toggle('has-dock', show);
  if (!show) { if (!el.hidden) { el.hidden = true; el.innerHTML = ''; } renderTimer(); return; }
  el.hidden = false; morph(el, dockHtml(d)); renderTimer();
}
function moveDockSelection(direction) {
  const target = dkTarget();
  if (!target) return;
  const {d,nx,sequence} = target;
  const open = sequence.pending();
  if (open.length < 2) {
    toast('Սա վերջին բաց սեթն է');
    return;
  }
  const index = open.findIndex(({ei,si}) => ei === nx.ei && si === nx.si);
  const next = open[(index + direction + open.length) % open.length];
  d.ptr = {ei:next.ei,si:next.si};
  saveDraft();
  render();
}

function dockHtml(d){
  const {message} = window.trainingLocale;
  const sequence = new WorkoutSequence(d,S.settings);
  const nx = sequence.next(), t = S.timer;
  const progress = workoutProgress(d);
  const track = progress.total ? workoutProgressTrack(progress) : '';
  const tbox = t ? (t.hold ? '' : '<button class="dk-sm" data-act="timerAdd" aria-label="' + esc(message('timer.addThirty')) + '">+30</button>') + '<button class="tbox' + (t.mode === 'go' ? ' go' : '') + (t.end <= Date.now() ? ' over' : '') + '" data-act="timerStop" aria-label="' + esc(message('timer.stop')) + '"><span class="tt">' + timerTxt() + '</span><span class="tm">' + timerLab() + '</span></button>' : '';
  if (!nx) return '<div class="dock-in">' + track + '<div class="dk-top"><span class="dk-what"><b>' + esc(message('workout.allDone')) + '</b><span>' + esc(message('workout.doneCount',{count:countDone(d)})) + ' · ' + esc(message('workout.finishToSave')) + '</span></span>' + tbox + '</div><div class="dk-done"><button class="btn brass block" data-act="finish">' + esc(message('workout.finish')) + '</button></div></div>';
  const e = d.exercises[nx.ei], st = e.sets[nx.si], info = exInfo(e.ex), timed = info.unit === 's', rx = rxFor(holdPrescription(slotOf(d,e,S.settings),info),d.week,S.settings);
  const nReg = e.sets.filter(x => !x.drop).length, idx = e.sets.slice(0, nx.si + 1).filter(x => !x.drop).length;
  const wn = parseNum(st.w), rn = parseNum(timed ? (holdSeconds(st) === '' ? rx.lo : holdSeconds(st)) : st.r), wv = isFinite(wn) ? fmt(wn, 2) : '—', rv = isFinite(rn) ? fmt(rn, 0) : '—';
  const tgt = st.drop ? message('workout.dropTarget') : message('workout.setPosition',{index:idx,total:nReg}) + ' · ' + rx.lo + '–' + rx.hi + workoutTargetUnit(info) + (rx.rlo != null ? ' · RIR ' + (rx.rlo === rx.rhi ? rx.rlo : rx.rlo + '–' + rx.rhi) : '');
  const rnd = sequence.openRound(nx);
  let h = '<div class="dock-in">' + track + '<div class="dk-top"><span class="dk-badge' + (st.drop ? ' drop' : '') + '">' + esc(sequence.labelFor(nx.ei)) + '</span><button class="dk-what" data-gesture="sets" data-act="dkGo" aria-label="' + esc(message('workout.showSet')) + '"><span class="exercise-identity">' + exerciseThumbnail(e.ex) + '<span class="exercise-name"><b translate="no">' + esc(workoutExerciseName(e)) + '</b><span>' + esc(tgt) + '</span></span></span></button>' + tbox + '</div>';
  h += '<div class="dk-ctl'+(timed?' timed':'')+'">';
  if(!timed) h += '<div class="stp"><button data-act="dkW" data-d="-1" aria-label="' + esc(message('workout.lessWeight')) + '">' + workoutIcon('minus') + '</button><span class="v">' + wv + '<small>' + esc(message('workout.kg')) + '</small></span><button data-act="dkW" data-d="1" aria-label="' + esc(message('workout.moreWeight')) + '">' + workoutIcon('plus') + '</button></div>';
  h += '<div class="stp"><button data-act="dkR" data-d="-1" aria-label="' + esc(timed ? message('workout.lessTime') : message('workout.lessReps')) + '">' + workoutIcon('minus') + '</button><span class="v">' + rv + '<small>' + esc(workoutAmountUnit(info)) + '</small></span><button data-act="dkR" data-d="1" aria-label="' + esc(timed ? message('workout.moreTime') : message('workout.moreReps')) + '">' + workoutIcon('plus') + '</button></div>';
  if (timed && !t?.hold) h += '<button class="dk-ok" data-act="dkWork" aria-label="' + esc(message('workout.startHold')) + '">' + workoutIcon('play') + ' ' + rv + '</button>';
  else h += '<button class="dk-ok" data-act="dkDone" aria-label="' + esc(t?.hold ? message('workout.finishHold') : message('workout.markDone'))
    + '"' + (t?.mode === 'switch' ? ' disabled' : '') + '>' + workoutIcon('check') + '</button>';
  h += '</div>';
  h += '<div class="dk-bot">' + (timed?'':'<div class="rir"><span class="lab">RIR</span>' + [0,1,2,3,4].map(v => '<button data-act="dkRir" data-v="' + v + '" aria-pressed="' + (st.rir === v) + '">' + (v === 4 ? '4+' : v) + '</button>').join('') + '</div>')
    + (rnd.length > 1 ? '<button class="dk-rnd" data-act="dkRound" aria-label="' + esc(message('workout.markRound')) + '">' + esc(message('workout.roundCount',{count:rnd.length})) + '</button>' : '')
    + '<button class="dk-sm" data-act="dkSkip" aria-label="' + esc(message('workout.skipSet')) + '">' + workoutIcon('skip') + '</button></div></div>';
  return h;
}
/* ---------- marking a set: validation, timer, records ---------- */
function tickSet(ei, si, stamp){
  const d = S.draft, e = d.exercises[ei], t = e && e.sets[si]; if (!t || t.done) return false;
  const info = exInfo(e.ex), r = parseNum(t.r), lab = new WorkoutSequence(d,S.settings).labelFor(ei) + ' ' + workoutExerciseName(e) + '. ';
  const exerciseToast = msg => toast(msg,e.ex);
  if(info.unit==='s'){
    const seconds=Number(holdSeconds(t));
    if(!Number.isInteger(seconds)||seconds<1||seconds>999){exerciseToast(lab+'նշիր տևողությունը վայրկյաններով (1–999)');return false;}
    enterSetValue(t,'seconds',seconds); t.done=true; t.at=stamp||Date.now(); delete t.warn; delete d.ptr;
    return true;
  }
  if (!(r > 0)) { exerciseToast(lab + 'նշիր կրկնությունների քանակը'); return false; }
  if (info.unit !== 'm' && r > 30) { exerciseToast(lab + 'կրկնություններ՝ ' + fmt(r, 0) + '։ Ստուգիր թիվը. 30-ից ավելին այստեղ անհավանական է'); return false; }
  if (info.unit === 'm' && r > 200) { exerciseToast(lab + 'մետրեր՝ ' + fmt(r, 0) + '։ Ստուգիր թիվը'); return false; }
  let w = parseNum(t.w);
  if (t.w === '' || t.w == null || !isFinite(w)) { if (incOf(e.ex, S.settings) > 0 && !info.noE1) { exerciseToast(lab + 'նշիր քաշը (առանց քաշի՝ 0)'); return false; } w = 0; }
  if (w < 0 || w > 400) { exerciseToast(lab + 'քաշ՝ ' + t.w + '։ Ստուգիր թիվը'); return false; }
  enterSetValue(t,'w',String(w)); enterSetValue(t,'r',String(r)); delete t.warn;
  if (!t.drop && w > 0) { const h = exerciseWorkoutHistory(e.ex, S.sessions, d), ref = h.length ? modeLoad(h[0].sets) : null;
    if (ref > 0 && Math.abs(w/ref - 1) > 0.6) { t.warn = true; exerciseToast(lab + 'քաշը նախորդից (' + fmt(ref, 2) + ' կգ) տարբերվում է ' + sgn((w/ref - 1)*100, 0) + '%-ով։ Եթե սխալ է, ուղղիր դաշտում'); } }
  t.done = true; t.at = stamp || Date.now(); delete d.ptr;
  if (!info.noE1 && !t.drop && !e.prToast && !t.warn) { const prev = bestBefore(e.ex, S.sessions, d), v = e1rm({ w, r, rir: t.rir }, 2);
    if (prev != null && v != null && v > prev + 0.05) { e.prToast = true; exerciseToast('Նոր ռեկորդ · ' + workoutExerciseName(e) + ' · e1RM ' + fmt(v,1) + ' կգ (' + sgn((v/prev-1)*100,1) + '%)'); } }
  return true;
}
function afterTick(ei, si){
  const d = S.draft, e = d.exercises[ei], sequence = new WorkoutSequence(d,S.settings);
  const {cur,next:nx} = sequence.after(ei,si);
  if (nx && cur) {
    const b = sequence.blocks[cur.bi], sameRound = nx.bi === cur.bi && nx.round === cur.round, lab = sequence.labelFor(nx.ei) + ' · ' + workoutExerciseName(d.exercises[nx.ei]);
    if (sameRound) startTimer(nx.ei === ei ? 10 : (b.meta.go || 15), lab, 'go');
    else startTimer(workoutRestSeconds(e,b.meta.rest), lab, 'rest');
  } else S.timer = null;
  saveDraft(true); render();
}
function markSet(ei, si){
  const d = S.draft; if (!d || !Array.isArray(d.exercises)) return; const e = d.exercises[ei], t = e && e.sets[si]; if (!t) return;
  unlockAudio();
  if (t.done) { if (Date.now() - (t.at || 0) < 1200) return; t.done = false; delete t.at; delete t.warn; saveDraft(true); render(); return; }
  if (tickSet(ei, si)) afterTick(ei, si);
}
function dkTarget(){
  const d = S.draft;
  if (!d) return null;
  const sequence = new WorkoutSequence(d,S.settings);
  const nx = sequence.next();
  if (!nx) return null;
  const e = d.exercises[nx.ei];
  return {d,sequence,nx,e,st:e.sets[nx.si]};
}
function enterSetValue(set, field, value){
  set[field] = value;
  (set.entered ||= {})[field] = true;
}
function setReps(exercise, index, value, draft = S.draft){
  const set = exercise.sets[index];
  enterSetValue(set,'r',String(value));
  const unit = exInfo(exercise.ex).unit, reps = Number(value);
  if (draft?.status !== 'active' || set.drop || unit === 's' || unit === 'm'
      || !Number.isInteger(reps) || reps < 1 || reps > 30) return false;

  let updated = false;
  for (const next of exercise.sets.slice(index+1)) {
    if (next.done || next.drop || next.entered?.r) continue;
    next.r = String(reps);
    // Later weight changes should use the new rep suggestion as their reference.
    next.loadSuggestionBase = {weight:parseNum(next.w) || 0,reps};
    updated = true;
  }
  return updated;
}
function setWeight(exercise, index, value, draft = S.draft){
  const set = exercise.sets[index];
  enterSetValue(set,'w',String(value));
  if (set.drop) {
    set.auto = false;
    return false;
  }
  const raw = String(value).trim().replace(',', '.');
  const weight = Number(raw);
  if (draft?.status !== 'active' || set.done || !/^\d*\.?\d+$/.test(raw) || weight > 400) return false;

  const unit = exInfo(exercise.ex).unit;
  const repBased = unit !== 's' && unit !== 'm';
  const repLimit = Math.min(30, slotOf(draft,exercise,S.settings).hi || 30);
  let updated = false;
  for (const next of exercise.sets.slice(index+1)) {
    if (next.done || next.entered?.w) continue;
    if (next.drop) {
      if (next.auto !== false) {
        next.w = String(dropLoad(weight,incOf(exercise.ex,S.settings)));
        updated = true;
      }
      continue;
    }
    const base = next.loadSuggestionBase ??= {weight:parseNum(next.w) || 0,reps:parseNum(next.r) || 0};
    next.w = String(weight);
    if (repBased && !next.entered?.r && base.reps > 0) {
      // Keep the original reference across edits to avoid accumulating rounding errors.
      const estimate = weight > 0 && base.weight > 0 ? Math.round((base.weight/weight)*(30+base.reps)-30) : base.reps;
      next.r = String(clamp(estimate,1,Math.max(repLimit,base.reps)));
    }
    updated = true;
  }
  return updated;
}
