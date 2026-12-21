/* ---------- actions ---------- */
function startSheet(day, date){
  const s = ctx().s, D = layoutOf(s)[day], wk = Math.max(1, weekOf(date, s.startDate)), em = estMinutes(day, s, wk);
  const same = doneSessions(S.sessions).filter(x => x.date === date);
  let h = '<h2>' + esc(workoutRoutineName(day,layoutOf(s))) + '</h2><p class="small muted">' + dWd(date) + ' · շաբաթ ' + wk + ' · ' + D.slots.reduce((t,x) => t + rxFor(x, wk, s).sets, 0) + ' սեթ · ≈ ' + em + ' ր</p>';
  if (same.length) h += '<div class="alert warn"><b>Այս օրվա համար արդեն կա ավարտված մարզում (' + same.map(x => esc(workoutHistoryTitle(x))).join(', ') + ')</b><p>Սկսիր միայն, եթե իսկապես երկրորդ մարզումն է։</p></div>';
  h += '<ol class="exercise-preview-list start-preview">' + planBlocks(D, s).flatMap(block =>
    block.members.map((slot,index) => exercisePreviewRow(effId(slot.id,s),block.letter + (block.members.length > 1 ? index + 1 : '')))
  ).join('') + '</ol>';
  return h + '<div class="row sheet-start-actions"><button type="button" class="btn brass" data-act="startDayOk" data-day="' + esc(day) + '" data-date="' + esc(date) + '">Սկսել մարզումը</button><button class="btn quiet" data-act="closeSheet">Չեղարկել</button></div>';
}
function reqWake(){ try { if (navigator.wakeLock && document.visibilityState === 'visible') navigator.wakeLock.request('screen').catch(() => {}); } catch(e){} }
const ACT = {
  muscleLibrary(button){
    const id = button.dataset.muscle;
    if (!Object.hasOwn(MUSCLE_LABELS,id)) return;
    openSheet(muscleLibrarySheet(id,muscleCoverage(S.sessions,S.draft)));
    $('sheetIn').parentElement.scrollTop = 0;
  },
  translationTable(){ openSheet(translationTableSheet()); renderTranslationRows(''); },
  createExercise(){ createCustomExercise(); },
  clearExerciseFilter(){
    if (!exercisePicker) return;
    exercisePicker.muscle = null;
    refreshPickerCoverage();
    renderExerciseChoices($('sheetIn').querySelector('[name="exerciseSearch"]').value);
  },
  saveExerciseCard(button){
    const id = button.dataset.id;
    if (!Object.hasOwn(S.exercises,id)) return;
    const content = $('exerciseGuideContent');
    const form = content.querySelector('[name="exerciseCardForm"]').value.trim().slice(0,2000);
    const mistakes = content.querySelector('[name="exerciseCardMistakes"]').value.trim().slice(0,2000);
    Store.put('exercises',id,{...S.exercises[id],form,mistakes});
    showExerciseGuide(id);
  },
  exerciseGuide(b){ showExerciseGuide(b.dataset.id); },
  exerciseHistory(b){ showExerciseGuide(b.dataset.id, true); },
  historyMetric(b){ exerciseHistoryView.metric = b.dataset.metric; renderExerciseHistory(b); },
  historyPage(b){ exerciseHistoryView.page += Number(b.dataset.step); renderExerciseHistory(b); },
  exerciseIndex(){ openSheet(exerciseHistoryIndex()); },
  moreWorkoutHistory(){
    const results = $('historyResults');
    const previous = workoutHistoryLimit;
    workoutHistoryLimit += HISTORY_BATCH_SIZE;
    morph(results,workoutHistoryRows(doneSessions(S.sessions).reverse(),S.form.historySearch || ''));
    results.querySelectorAll('[data-act="openSession"]')[previous]?.focus();
  },
  historyCalendarDay(button){
    if (!historyCalendarDate(button.dataset.day)) return;
    workoutHistoryDay = button.dataset.day;
    render();
  },
  historyCalendarMonth(button){
    const first = button.dataset.month + '-01', step = Number(button.dataset.step);
    if (!historyCalendarDate(first) || Math.abs(step) !== 1) return;
    const date = pd(first);
    date.setMonth(date.getMonth() + step);
    const day = iso(date), month = day.slice(0,7);
    workoutHistoryDay = doneSessions(S.sessions).reverse().find(session =>
      historyCalendarDate(session.date) && session.date.startsWith(month))?.date || day;
    render();
  },
  guideFrame(b){ stopGuidePlayback(); selectGuideFrame(b); },
  guidePlay(b){ if (guidePlayback) stopGuidePlayback(); else startGuidePlayback(b); },
  closeGuide(){ stopGuidePlayback(); $('exerciseGuide').close(); },
  tab(b){
    const {tab, pane} = b.dataset;
    const resume = tab === 'workout' && S.tab !== 'workout' && S.draft?.status === 'active' && b.classList.contains('tab');
    showRoute(tab, pane || (resume ? 'train' : undefined));
  },
  pane(b){ showRoute(S.tab, b.dataset.pane); },
  startDay(b){
    if (S.draft) { showRoute('workout', 'train'); return; }
    const dIn = $('startDate'), dv = b.dataset.date || dIn?.value || fv('startDate', today()) || today(), date = /^\d{4}-\d{2}-\d{2}$/.test(dv) ? dv : today();
    if(layoutOf(ctx().s)[b.dataset.day])openSheet(startSheet(b.dataset.day, date));
  },
  startDayOk(b){
    if (S.draft) { showRoute('workout', 'train'); return; }
    const date = b.dataset.date || today();
    if(!layoutOf(ctx().s)[b.dataset.day]){closeSheet();return;}
    activateWorkout(newDraft(b.dataset.day,date));
  },
  adaptiveOpen(button){ openAdaptiveStart(button); },
  adaptiveManual(){ showRoute('workout','train',{reset:true}); },
  adaptiveDumbbells(){
    if (!adaptiveStart) return;
    adaptiveStart.dumbbellsToday = !adaptiveStart.dumbbellsToday;
    adaptiveStart.swaps.clear();
    refreshAdaptivePreview(true);
  },
  adaptiveMinutes(button){
    const field = $('sheetIn').querySelector('[name="adaptive-minutes"]');
    if (!field) return;
    field.value = button.dataset.minutes;
    plannerInputsChanged();
  },
  adaptiveSore(button){
    if (!adaptiveStart) return;
    const id = button.dataset.muscle, selected = adaptiveStart.sore;
    if (!id) selected.clear();
    else if (selected.has(id)) selected.delete(id);
    else selected.add(id);
    adaptiveStart.swaps.clear();
    refreshAdaptivePreview(true);
  },
  adaptiveSwap(button){
    if (!adaptiveStart) return;
    const { original, id } = button.dataset;
    adaptiveStart.swaps.set(original,id);
    button.closest('details').open = false;
    refreshAdaptivePreview(true);
    [...$('adaptive-preview').querySelectorAll('[data-original]')].find(row => row.dataset.original === original)
      ?.querySelector('summary')?.focus({preventScroll:true});
  },
  adaptiveBegin(){
    if (S.draft) { showRoute('workout','train'); return; }
    if (S.remoteDraft && S.sessions[S.remoteDraft]) { showRoute('workout','train'); return; }
    refreshAdaptivePreview();
    const plan = adaptiveStart?.plan;
    if (!plan?.items.length) return;
    activateWorkout(newDraft('adaptive',today(),plan));
  },
  setDone(b){ markSet(+b.dataset.ei, +b.dataset.si); },
  dkWork(){ startHold(); },
  dkDone(){ if (S.timer?.hold) { advanceHold(true); return; } const x = dkTarget(); if (x) markSet(x.nx.ei, x.nx.si); },
  dkRound(){ const x = dkTarget(); if (!x) return; unlockAudio(); const items = x.sequence.openRound(x.nx), t0 = Date.now(); let last = null;
    let miss = null; for (let i = 0; i < items.length; i++) { if (tickSet(items[i].ei, items[i].si, t0 + i)) last = items[i]; else if (!miss) miss = items[i]; }
    if (miss) x.d.ptr = { ei: miss.ei, si: miss.si };   // the dock stays on the set that still needs a number
    if (last) afterTick(last.ei, last.si); else render(); },
  dkSkip(){ moveDockSelection(1); },
  dkAim(b){ const d = S.draft; if (!d || d.status !== 'active') return; const ei = +b.dataset.ei, si = +b.dataset.si, t = d.exercises[ei] && d.exercises[ei].sets[si]; if (!t || t.done) return; d.ptr = { ei, si }; saveDraft(); render(); },
  dkW(b){ const x = dkTarget(); if (!x) return; const inc = incOf(x.e.ex, S.settings) || 1, cur = parseNum(x.st.w); let base = isFinite(cur) ? cur : 0;
    const nw = Math.max(0, Math.round((base + (+b.dataset.d)*inc)*100)/100); setWeight(x.e, x.nx.si, nw); saveDraft(); render(); },
  dkR(b){ const x = dkTarget(); if (!x) return;
    if(exInfo(x.e.ex).unit==='s'){
      if (S.timer?.hold) return;
      const starting = Number(holdSeconds(x.st)) || holdPrescription(slotOf(x.d,x.e,S.settings),exInfo(x.e.ex)).lo;
      enterSetValue(x.st,'seconds',clamp(starting+(+b.dataset.d)*5,1,300));
      saveDraft(); render(); return;
    }
    const m = exInfo(x.e.ex).unit === 'm', cur = parseNum(x.st.r), step = m ? 5 : 1;
    setReps(x.e,x.nx.si,clamp((isFinite(cur) ? cur : 0) + (+b.dataset.d)*step, 0, m ? 200 : 30)); saveDraft(); render(); },
  dkRir(b){ const x = dkTarget(); if (!x) return; const v = +b.dataset.v; x.st.rir = x.st.rir === v ? null : v; saveDraft(); render(); },
  dkGo(){
    const target = dkTarget();
    if (!target) return;
    const row = document.querySelector('#ex' + target.nx.ei + ' [data-k="r' + target.nx.si + (target.st.drop ? 'd' : '') + '"]');
    if (!row) return;
    const main = $('main');
    const rowRect = row.getBoundingClientRect();
    const top = main.scrollTop + rowRect.top - main.getBoundingClientRect().top - (main.clientHeight - rowRect.height) / 2;
    main.scrollTo({top, behavior:matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth'});
  },
  exerciseRest(button){
    const draft = S.draft, ei = Number(button.dataset.ei), exercise = draft?.exercises[ei];
    if (draft?.status !== 'active' || !exercise) return;
    const seconds = clamp(Number(button.dataset.seconds) || 90,15,600);
    const group = new WorkoutSequence(draft,S.settings).blocks.find(block => block.members.includes(ei));
    openSheet(exerciseRestSheet(exercise,ei,seconds,group?.members.length > 1),button);
  },
  exerciseRestChange(button){
    const output = $('restDuration');
    const seconds = clamp(Number(button.dataset.seconds ?? (Number(output.dataset.seconds) + Number(button.dataset.step))),15,600);
    output.dataset.seconds = String(seconds);
    output.value = workoutClock(seconds);
    for (const choice of $('sheetIn').querySelectorAll('[data-act="exerciseRestChange"]')) {
      if (choice.dataset.step) choice.disabled = Number(choice.dataset.step) < 0 ? seconds === 15 : seconds === 600;
      else choice.setAttribute('aria-pressed',String(Number(choice.dataset.seconds) === seconds));
    }
  },
  exerciseRestSave(button){
    const draft = S.draft, ei = Number(button.dataset.ei), exercise = draft?.exercises[ei];
    const seconds = Number($('restDuration')?.dataset.seconds);
    if (draft?.status !== 'active' || !exercise || !Number.isInteger(seconds) || seconds < 15 || seconds > 600) return;
    const group = new WorkoutSequence(draft,S.settings).blocks.find(block => block.members.includes(ei));
    for (const member of group?.members || [ei]) draft.exercises[member].restSeconds = seconds;
    saveDraft();
    closeSheet();
    if (button.hasAttribute('data-start') && !S.timer?.hold) {
      unlockAudio();
      startTimer(seconds,workoutExerciseName(exercise),'rest');
    }
    render();
  },
  exerciseNote(summary,event){
    event.preventDefault();
    const note = summary.parentElement;
    note.open = !note.open;
    if (note.open) note.querySelector('textarea').focus();
  },
  addSet(button){
    const draft = S.draft, ei = Number(button.dataset.ei), exercise = draft?.exercises[ei];
    if (!exercise) return;
    const last = exercise.sets.findLast(set => !set.drop) || {w:'',r:''};
    const dropIndex = exercise.sets.findIndex(set => set.drop);
    const index = dropIndex < 0 ? exercise.sets.length : dropIndex;
    exercise.sets.splice(index,0,{w:last.w,r:last.r,...(exInfo(exercise.ex).unit === 's' ? {seconds:holdSeconds(last)} : {}),rir:null,done:false});
    if (draft.ptr?.ei === ei && draft.ptr.si >= index) draft.ptr.si++;
    saveDraft();
    if (!$('sheet').hidden) closeSheet();
    render();
  },
  removeSetRow(button){
    const ei = Number(button.dataset.ei), si = Number(button.dataset.si);
    const row = button.closest('.set-swipe-row');
    const animate = typeof row.animate === 'function' && !matchMedia('(prefers-reduced-motion: reduce)').matches;
    const height = animate ? row.getBoundingClientRect().height : 0;
    const tray = animate ? button.parentElement.cloneNode(true) : null;
    if (!removeWorkoutSet(S.draft,ei,si,S.timer?.hold)) return;
    if (row.contains(document.activeElement)) document.activeElement.blur();
    row.removeAttribute('data-revealed');
    saveDraft(); render();
    const list = document.querySelector('#ex' + ei + ' .sets');
    const nextRow = Math.min(si,S.draft.exercises[ei].sets.length - 1);
    const focusTarget = nextRow >= 0 ? list?.querySelector('[data-act="dkAim"][data-si="' + nextRow + '"]')
      : document.querySelector('#ex' + ei + ' .exercise-more');
    focusTarget?.focus({preventScroll:true});
    if (!tray || !list || !height) return;

    // Update the real controls immediately. Only the departing row's visual remains.
    const exit = document.createElement('div');
    exit.className = 'set-removal-exit';
    exit.inert = true;
    exit.setAttribute('aria-hidden','true');
    exit.append(tray);
    list.insertBefore(exit,list.querySelector('[data-k="set-row-' + si + '"]'));
    const gap = parseFloat(getComputedStyle(list).rowGap) || 0;
    exit.animate([
      {height:height + 'px',marginBottom:'0px',opacity:1,translate:'0 0'},
      {height:'0px',marginBottom:-gap + 'px',opacity:0,translate:'-14px 0'},
    ],{duration:190,easing:'cubic-bezier(.2,.75,.25,1)',fill:'forwards'})
      .finished.then(() => exit.remove(),() => exit.remove());
  },
  delSet(button){
    const ei = Number(button.dataset.ei), exercise = S.draft.exercises[ei];
    if (!removeWorkoutSet(S.draft,ei,exercise.sets.findLastIndex(set => !set.drop),S.timer?.hold)) return;
    saveDraft(); closeSheet(); render();
  },
  dropToggle(b){ const ei = Number(b.dataset.ei), e = S.draft.exercises[ei], di = e.sets.findIndex(t => t.drop);
    if (di >= 0) {
      if (!removeWorkoutSet(S.draft,ei,di,S.timer?.hold)) return;
    } else { const regs = e.sets.filter(t => !t.drop), l = regs[regs.length-1], w = l ? parseNum(l.w) : NaN, slot = slotOf(S.draft,e,S.settings);
      e.sets.push({ w: isFinite(w) ? String(dropLoad(w, incOf(e.ex, S.settings))) : '', r: String(Math.max(6, (slot.lo || 10) - 2)), rir:null, done:false, drop:true, auto:true }); }
    saveDraft(); closeSheet(); render(); },
  swapOpen(b){ openSheet(exerciseMenu(+b.dataset.ei),b); },
  delExerciseOpen(button){
    const ei = Number(button.dataset.ei), draft = S.draft, exercise = draft?.exercises[ei];
    if (!exercise) return;
    const {message} = window.trainingLocale;
    openSheet(confirmSheet(
      esc(message('workout.confirmRemoveExercise',{exercise:workoutExerciseName(exercise)})),
      esc(message('workout.removeExerciseSets')),
      'delExerciseOk',
      esc(message('workout.menuRemoveExercise')),
      ' data-ei="' + ei + '" data-draft="' + esc(draft.id) + '" data-exercise="' + esc(exercise.ex) + '"',
    ));
  },
  delExerciseOk(button){
    const ei = Number(button.dataset.ei), draft = S.draft;
    if (!draft || draft.id !== button.dataset.draft || draft.exercises[ei]?.ex !== button.dataset.exercise) {
      closeSheet();
      return;
    }
    const removed = removeWorkoutExercise(draft,ei);
    const hold = S.timer?.hold;
    if (hold?.draft === draft) {
      if (hold.exercise === removed) S.timer = null;
      else draft.ptr = {ei:draft.exercises.indexOf(hold.exercise),si:hold.exercise.sets.indexOf(hold.set)};
    }
    if (draft.status === 'active' && !dkTarget()) S.timer = null;
    saveDraft(true);
    closeSheet();
    render();
    const nextIndex = Math.min(ei,draft.exercises.length - 1);
    (document.querySelector('#ex' + nextIndex + ' .exercise-more')
      || $('main').querySelector('[data-act="addExOpen"]'))?.focus({preventScroll:true});
  },
  toggleSuggestLess(button){
    const exercise = S.draft?.exercises[Number(button.dataset.ei)];
    if (!exercise) return;
    const id = canonicalMuscleExerciseId(exercise.ex);
    const previous = Array.isArray(S.settings.suggestLess) ? S.settings.suggestLess : [];
    const restore = suggestsLess(S.settings,id);
    const suggestLess = restore ? previous.filter(entry => entry !== id) : [...previous,id];
    Store.put('settings',null,{suggestLess});
    closeSheet();
    toast(window.trainingLocale.message(restore ? 'workout.suggestionsRestored' : 'workout.suggestLessSaved',
      {exercise:workoutExerciseName(exercise)}));
  },
  swapSearch(b){ openExercisePicker(b,true); },
  chooseExercise(b){ applyExerciseChoice(b.dataset.id); },
  exerciseOrder(button){ openExerciseOrder(button); },
  moveExerciseOpen(button){ openExerciseOrder(button,Number(button.dataset.ei)); },
  exerciseOrderControls(button){ toggleExerciseOrderControls(Number(button.dataset.index)); },
  exerciseOrderMove(button){ stepExerciseOrder(Number(button.dataset.index),Number(button.dataset.direction)); },
  exerciseOrderRemove(button){ removeExerciseOrderRow(Number(button.dataset.index)); },
  exerciseOrderDone(){ finishExerciseOrder(true); },
  exerciseOrderCancel(){ finishExerciseOrder(false); },
  renameExerciseOpen(b){
    const i = +b.dataset.ei, e = S.draft.exercises[i];
    openSheet('<h2>Վերանվանել վարժությունը</h2><p>' + exerciseIdentity(e.ex,workoutExerciseName(e)) + '</p><form class="exercise-options" data-exercise-rename="' + i + '">'
      + '<label class="f">Ցուցադրվող անունը<input type="text" name="exerciseName" maxlength="80" value="'
      + esc(e.displayName || '') + '" placeholder="' + esc(exerciseDetailName(e.ex)) + '"></label>'
      + '<p class="small muted">Անունը կպահվի այս մարզման համար։ Դատարկ թողնելիս կերևա սկզբնական անունը։</p>'
      + '<button class="btn" type="submit">Պահել անունը</button></form><button class="btn quiet" data-act="closeSheet">Փակել</button>');
  },
  saveInc(b){ const v = parseNum($('incIn').value); if (!(v >= 0 && v <= 20)) { toast('Քայլը պետք է լինի 0–20 կգ'); return; } const inc = Object.assign({}, S.settings.inc, { [b.dataset.id]: v }); Store.put('settings', null, { inc }); closeSheet(); toast('Քայլը պահված է'); render(); },
  saveBar(b){ const v = parseNum($('barIn').value); if (!(v >= 5 && v <= 40)) { toast('Ձողի քաշը՝ 5–40 կգ'); return; } const bar = Object.assign({}, S.settings.bar, { [b.dataset.id]: v }); Store.put('settings', null, { bar }); closeSheet(); toast('Ձողի քաշը պահված է'); render(); },
  addExOpen(b){ openExercisePicker(b,false); },
  filterExerciseMuscle(button){
    if (!exercisePicker) return;
    const id = button.dataset.muscle;
    exercisePicker.muscle = exercisePicker.muscle === id ? null : id;
    const sheet = $('sheetIn');
    sheet.querySelectorAll('.coverage-row[aria-pressed]').forEach(filter => {
      filter.setAttribute('aria-pressed', String(filter.dataset.muscle === exercisePicker.muscle));
    });
    sheet.querySelectorAll('[data-muscle-shape]').forEach(region => {
      region.classList.toggle('selected', region.dataset.muscle === exercisePicker.muscle);
    });
    renderExerciseChoices(sheet.querySelector('[name="exerciseSearch"]').value);
    if (exercisePicker.muscle) sheet.querySelector('.exercise-picker-list').scrollIntoView({block:'nearest'});
  },
  finish(){
    const d = S.draft; if (!d) return; const open = d.exercises.reduce((t,e) => t + e.sets.filter(x => !x.done).length, 0);
    if (open) openSheet(confirmSheet('Ավարտե՞լ', open + ' սեթ նշված չէ որպես արված. դրանք չեն մտնի պատմության և առաջարկների մեջ։', 'finishOk', 'Ավարտել'));
    else ACT.finishOk();
  },
  finishOk(b, ev, at){
    const d = S.draft; if (!d) { closeSheet(); render(); return; }
    cancelPendingDraftSave(); finishSession(d,S.settings,at);
    if (d.bw !== '' && d.bw != null) { const bw = parseNum(d.bw); if (bw > 30 && bw < 250) Store.put('weights', d.date, { date: d.date, kg: Math.round(bw*10)/10, at: Date.now(), src:'gym' }); else toast('Կշիռը (' + d.bw + ') չպահվեց. ստուգիր թիվը'); }
    saveCompletedWorkout(d); S.draft = null; lsSet(DRAFT_KEY, null); S.timer = null;
    closeSheet(); render(); $('main').scrollTop = 0;
    try { openSheet(summarySheet(d)); } catch(err){ Diag.log('summary', err); toast(completionStatus(d.id)); }
  },
  staleFinish(){ const d = S.draft; if (d) ACT.finishOk(null, null, lastActivity(d)); },
  staleKeep(){ if (S.draft) { S.draft.staleOk = Date.now(); saveDraft(); render(); } },
  discard(){ if (!S.draft) return; openSheet(confirmSheet(S.draft.status === 'done' ? 'Չեղարկե՞լ փոփոխությունները' : 'Ջնջե՞լ այս մարզումը', S.draft.status === 'done' ? 'Պատմության մեջ կմնա նախկին տարբերակը։' : 'Մարզումը կհեռացվի ցուցակից։ Ամպ հասած մարզումը կմնա վերականգնման ֆայլում։', 'discardOk', 'Այո')); },
  discardOk(){ const d = S.draft; cancelPendingDraftSave(); if (d) { if (d.status !== 'done') { markClosed(d.id); Store.del('sessions', d.id); } } S.draft = null; lsSet(DRAFT_KEY, null); S.timer = null; closeSheet(); render(); },
  adoptRemote(){ if (S.draft) { toast('Նախ ավարտիր ընթացիկ մարզումը'); return; } const x = S.remoteDraft && S.sessions[S.remoteDraft]; if (!x) return; S.draft = clone(x); S.remoteDraft = null; lsSet(DRAFT_KEY, S.draft); showRoute('workout', 'train', {reset:true}); },
  closeRemote(){ const x0 = S.remoteDraft && S.sessions[S.remoteDraft]; if (!x0) return; const x = finishSession(clone(x0),S.settings,lastActivity(x0)); saveCompletedWorkout(x); S.remoteDraft = null; toast('Մարզումը փակված է գրանցված սեթերով'); render(); },
  openSession(b){
    const session = S.sessions[b.dataset.id];
    if (!session) return;
    openSheet(workoutHistoryPreview(session),b);
  },
  editFinishedWorkout(b){
    const session = S.sessions[b.dataset.id];
    if (!session || session.status !== 'done' || S.draft) return;
    closeSheet();
    S.draft = clone(session);
    showRoute('workout', 'train', {reset:true});
  },
  delSession(b){ openSheet(confirmSheet('Ջնջե՞լ մարզումը', 'Մարզումը կհեռացվի պատմությունից և հաշվարկներից։ Պատճենը կմնա վերականգնման ֆայլում։', 'delSessionOk', 'Ջնջել', ' data-id="' + esc(b.dataset.id) + '"')); },
  delSessionOk(b){ markClosed(b.dataset.id); Store.del('sessions', b.dataset.id); S.draft = null; lsSet(DRAFT_KEY, null); closeSheet(); render(); },
  saveWeight(){ const dIn = $('wDate'), kIn = $('wKg'); const date = (dIn && dIn.value) || today(), kg = parseNum(kIn ? kIn.value : fv('wKg'));
    if (!(kg > 30 && kg < 250)) { toast(window.trainingLocale.message('progress.invalidWeight')); return; }
    const entry = S.weights[date] || {at:Date.now(),src:'gym'};
    Store.put('weights', date, {...entry,date,kg:Math.round(kg*100)/100});
    fclear('wKg', 'wDate'); toast(window.trainingLocale.message('progress.weightSaved',{weight:fmt(kg,2),date:dShort(date)})); if (kIn) kIn.blur(); render(); },
  toggleWeighIns(){ showAllWeighIns = !showAllWeighIns; render(); },
  logWeight(){
    showRoute('today');
    $('wKg')?.focus();
  },
  editWeight(b){
    const date = b.dataset.id;
    if (!S.weights[date]) return;
    S.form.wDate = date;
    fclear('wKg');
    ACT.logWeight();
  },
  delWeight(b){
    const date = b.dataset.id;
    openSheet(confirmSheet(window.trainingLocale.message('progress.deleteWeight'), workoutHistoryDate(date), 'delWeightOk', window.trainingLocale.message('workout.delete'), ' data-id="' + esc(date) + '"'));
  },
  delWeightOk(b){ Store.del('weights', b.dataset.id); closeSheet(); render(); },
  nutritionDisplay(button){
    const {unit} = button.dataset;
    if (unit !== 'hand' && unit !== 'grams') return;
    Store.put('settings',null,{nutritionDisplay:unit});
    render();
  },
  saveNutritionTargets(){
    const values = NUTRITION_FIELDS.map(([key]) => {
      const input = $('nutrition-' + key).value.trim();
      return [key, input === '' ? null : Number(input.replace(',', '.'))];
    });
    if (values.some(([key, value]) => value !== null && (!Number.isFinite(value)
        || (['kcal','maintenance'].includes(key) ? value <= 0 || !Number.isInteger(value) : value < 0)))) {
      toast(window.trainingLocale.message('nutrition.checkThePortionsEnterCaloriesAs'));
      return;
    }
    const targets = Object.fromEntries(values.map(([key,value]) =>
      [key, value === null ? null : Math.round(value * 100) / 100]));
    const previous = S.settings.nutritionTargets || {};
    if (NUTRITION_FIELDS.some(([key]) => (previous[key] ?? null) !== targets[key])) {
      const changes = S.settings.nutritionChanges || [];
      Store.put('settings', null, {nutritionTargets:targets,
        nutritionChanges:[...changes, {date:today(), targets}].slice(-40)});
    }
    fclear(...NUTRITION_FIELDS.map(([key]) => 'nutrition-' + key));
    toast(window.trainingLocale.message('nutrition.nutritionTargetsSaved'));
    render();
  },
  saveProgramReview(){
    const choice = $('reviewChoice').value;
    if (!Object.hasOwn(REVIEW_CHOICES, choice)) return;
    Store.put('settings', null, {programReview:{
      start:ctx().s.startDate, date:today(), choice, note:$('reviewNote').value.trim(),
    }});
    fclear('reviewChoice','reviewNote');
    toast(window.trainingLocale.message('progress.decisionSaved'));
    render();
  },
  saveInbodyDate(){
    Store.put('settings', null, {nextInbodyDate:$('nextInbodyDate').value || null});
    fclear('nextInbodyDate');
    toast(window.trainingLocale.message('progress.dateSaved'));
    render();
  },
  saveBody(){ const date = $('bDate').value || today(), o = { date }; let any = false; const F = BODY_FIELDS;
    F.forEach(([id,k]) => { const v = parseNum($(id).value); if (v > 10 && v < 250) { o[k] = Math.round(v*10)/10; any = true; } }); if (!any) { toast(window.trainingLocale.message('progress.needMeasurement')); return; }
    Store.put('body', date, Object.assign({}, S.body[date]||{}, o)); fclear('bDate', ...F.map(f => f[0])); toast(window.trainingLocale.message('progress.measurementSaved')); render(); },
  editBody(b){
    const entry = S.body[b.dataset.id];
    if (!entry) return;
    S.form.bDate = entry.date;
    for (const [input,key] of BODY_FIELDS) S.form[input] = entry[key] ?? '';
    render();
    $('bDate')?.focus();
  },
  delBody(b){ Store.del('body', b.dataset.id); render(); },
  saveInbody(){
    const date = $('iDate').value || today(), values = {};
    for (const [id,key] of INBODY_FIELDS) {
      const raw = $(id).value.trim();
      if (!raw) continue;
      const value = Number(raw.replace(',', '.'));
      if (!(value > 0 && value <= (key === 'pbf' ? 100 : 300))) {
        toast(window.trainingLocale.message('progress.invalidScan'));
        $(id).focus();
        return;
      }
      values[key] = Math.round(value * 10) / 10;
    }
    if (!Object.keys(values).length) { toast(window.trainingLocale.message('progress.needMeasurement')); return; }
    Store.put('inbody', date, {...S.inbody[date], ...values, date});
    fclear('iDate', ...INBODY_FIELDS.map(([id]) => id));
    toast(window.trainingLocale.message('progress.scanSaved'));
    render();
  },
  editInbody(b){
    const entry = S.inbody[b.dataset.id];
    if (!entry) return;
    S.form.iDate = entry.date;
    for (const [id,key] of INBODY_FIELDS) S.form[id] = entry[key] ?? '';
    render();
    $('iDate')?.focus();
  },
  delInbody(b){
    const date = b.dataset.id;
    openSheet(confirmSheet(window.trainingLocale.message('progress.confirmDeleteScan'),workoutHistoryDate(date),'delInbodyOk',window.trainingLocale.message('workout.delete'),
      ' data-id="' + esc(date) + '"'));
  },
  delInbodyOk(b){ Store.del('inbody', b.dataset.id); closeSheet(); render(); },
  addEvent(){ const tEl = $('evType'), dEl = $('evDate'), type = (tEl && tEl.value) || 'creatine_stop', date = (dEl && dEl.value) || today();
    if (!EVT[type] || !/^\d{4}-\d{2}-\d{2}$/.test(date)) { toast(window.trainingLocale.message('nutrition.chooseATypeAndDate')); return; }
    const evs = (S.settings.events || []).slice(); if (evs.some(e => e.type === type && e.date === date)) { toast(window.trainingLocale.message('nutrition.alreadyLogged')); return; }
    evs.push({ type, date, at: Date.now() }); Store.put('settings', null, { events: evs }); fclear('evType', 'evDate'); toast(window.trainingLocale.message('nutrition.loggedIncludedInTrendAnalysis')); render(); },
  delEvent(b){ const list = eventsOf(S.settings), e = list[+b.dataset.i]; if (!e) return; const evs = (S.settings.events || []).filter(x => !(x.type === e.type && x.date === e.date)); Store.put('settings', null, { events: evs }); render(); },
  applyRec(){
    const ev = evaluate(S.settings, S.weights, today()), r = ev.rec; if (!r) return; const adj = (S.settings.adjustments||[]).slice();
    if (r.kind === 'calibrate') { adj.push({ week:3, kind:'calibrate', delta:r.delta, newM:r.newM, date:today() }); Store.put('settings', null, { M:r.newM, Wref:r.Wref, calibrated:true, adjustments:adj }); toast('Պահպանման բազան՝ ' + r.newM + ' կկալ'); }
    else if (r.kind === 'adjust') { adj.push({ week:r.week, kind:'adjust', delta:r.delta, date:today() }); Store.put('settings', null, { adjustments:adj }); toast('Ուղղումը կիրառված է՝ ' + sgn(r.delta,0) + ' կկալ'); }
    render();
  },
  skipRec(b){ const w = +b.dataset.week, adj = (S.settings.adjustments||[]).slice(); adj.push({ week:w, kind:'skip', delta:0, date:today() }); const patch = { adjustments:adj }; if (w === 3) patch.calibrated = true; Store.put('settings', null, patch); render(); },
  undoAdj(b){
    const w = +b.dataset.week, adj = (S.settings.adjustments||[]).slice(), i = adj.map(a => a.week).lastIndexOf(w); if (i < 0) return; const a = adj.splice(i, 1)[0], patch = { adjustments:adj };
    if (a.kind === 'calibrate') { patch.M = a.newM - a.delta; patch.calibrated = false; } if (a.kind === 'skip' && w === 3) patch.calibrated = false;
    Store.put('settings', null, patch); render();
  },
  decide(b){ Store.put('settings', null, { decision: b.dataset.v || null }); render(); },
  manualDeload(){ const wk = weekOf(today(), S.settings.startDate), md = (S.settings.manualDeloads||[]).slice(); if (!md.includes(wk)) md.push(wk); Store.put('settings', null, { manualDeloads: md }); toast('Շաբաթ ' + wk + '-ը նշված է որպես deload'); render(); },
  openSettings(button){ openSheet(settingsSheet(),button); },
  settingsPage(button){
    const parent = button.closest('.settings-header');
    const previous = parent?.dataset.settingsPage;
    const {page} = button.dataset;
    openSheet(page === 'sync' || page === 'settingsSync' ? syncSheet(page === 'settingsSync') : settingsSheet(page));
    if (previous) {
      $('sheetIn').querySelector('.settings-option[data-page="' + previous + '"]')?.focus({preventScroll:true});
    }
  },
  setLanguage(button){
    const language = button.dataset.language;
    if (!window.trainingLocale.setLanguage(language)) return;
    render();
    openSheet(settingsSheet('language'));
    $('sheetIn').querySelector('[data-language="'+language+'"]')?.focus({preventScroll:true});
  },
  editIntake(){ closeSheet(); return Intake.open(); },
  async retryProfile(button){
    button.disabled = true;
    try { await Intake.load(); }
    finally { button.disabled = false; }
  },
  closeSheet(){ closeSheet(); render(); },
  syncInfo(button){ openSheet(syncSheet(button.classList.contains('settings-option')),button); },
  syncRetry(){ Store.retry(); },
  diagShow(button){
    const {message} = window.trainingLocale;
    const log = JSON.stringify({ver:VER,mode:S.mode,pend:Object.keys(Store.pend),lastErr:Store.lastErr,errs:Diag.ring.slice(-20)},null,1);
    openSheet(settingsHeader('sync.title',button.dataset.page)
      + '<p class="small muted">' + esc(message('sync.help')) + '</p>'
      + '<textarea id="expTxt" rows="10" readonly aria-label="' + esc(message('sync.diagnostics')) + '">' + esc(log) + '</textarea>'
      + '<button type="button" class="btn block" data-act="copyExp">' + esc(message('sync.copy')) + '</button>');
  },
  setLayout(b){ Store.put('settings', null, { layout: b.dataset.v }); openSheet(settingsSheet()); render(); toast(b.dataset.v === 'pdf' ? window.trainingLocale.message('settings.pdfRoutineLayoutSelected') : window.trainingLocale.message('settings.fullBodyLayoutEnabled')); },
  setGrouping(b){ Store.put('settings', null, { grouping: b.dataset.v === '1' }); openSheet(settingsSheet('program')); render(); toast(b.dataset.v === '1' ? window.trainingLocale.message('settings.newWorkoutsUseSupersetsAndDrop') : window.trainingLocale.message('settings.newWorkoutsUseStraightSets')); },
  saveSettings(){
    const st = $('sStart').value, bed = $('sBed').value, H = parseNum($('sH').value), M = parseNum($('sM').value), Wr = parseNum($('sW').value);
    const patch = {};
    if (/^\d{4}-\d{2}-\d{2}$/.test(st)) patch.startDate = st; if (/^\d{2}:\d{2}$/.test(bed)) patch.bedtime = bed;
    if (H > 120 && H < 230) patch.heightCm = H; if (M > 1200 && M < 5000) patch.M = Math.round(M); if (Wr > 30 && Wr < 250) patch.Wref = Math.round(Wr*10)/10;
    Store.put('settings', null, patch); closeSheet(); toast(window.trainingLocale.message('settings.settingsSaved')); render();
  },
  workoutBackups(){ openSheet(workoutBackupsSheet()); },
  exportWorkout(b){
    const id = b.dataset.id;
    const workout = completions.get(id)?.workout || S.sessions[id];
    if (workout) return ACT.exportBackup({sessions:{[id]:workout}},'workout-' + workout.date + '.json');
  },
  export(){
    const sessions = {...S.sessions};
    if (S.draft?.status === 'active' && sessions[S.draft.id]?.status !== 'done') sessions[S.draft.id] = S.draft;
    for (const [id,receipt] of completions) {
      if (!receipt.seen && (!receipt.confirmed || sessions[id]) && sessions[id]?.status !== 'done') sessions[id] = receipt.workout;
    }
    return ACT.exportBackup({settings:S.settings,weights:S.weights,sessions,body:S.body,inbody:S.inbody,exercises:S.exercises},'26-shabat-' + today() + '.json');
  },
  async recoveryExport(button){
    const {message} = window.trainingLocale;
    openSheet('<section class="recovery-export">' + settingsHeader('settings.recoveryTitle',button?.dataset.page || (button?.classList.contains('settings-option') ? 'data' : null))
      + '<p id="recoveryStatus" role="status">' + esc(message('settings.preparingRecovery')) + '</p><div id="recoveryActions" class="row"></div></section>');
    const status = $('recoveryStatus');
    const actions = $('recoveryActions');
    const bundle = {
      app:'w26-recovery',version:1,exportedAt:new Date().toISOString(),appVersion:VER,
      browserAtStartup,
      browser:captureBrowserData(),
      live:clone({
        settings:S.settings,
        collections:Object.fromEntries(COLLS.map(name => [name,S[name]])),
        draft:S.draft, remoteDraft:S.remoteDraft,
        completionBackups:[...completions.values()],
        sync:{mode:S.mode,loaded:S.loaded,offline:!navigator.onLine,lastSuccess:Store.lastOk,lastError:Store.lastErr,
          pending:Store.pend,inFlight:Store.busy},
        diagnostics:Diag.ring
      })
    };
    bundle.cloud = await captureCloudData();
    if (!status.isConnected) return;

    const text = JSON.stringify(bundle,null,1);
    const file = new File([text],'training-log-recovery-' + today() + '.json',{type:'application/json'});
    status.textContent = bundle.cloud.status === 'complete'
      ? 'Այս սարքի և ամպի տվյալները պատրաստ են։'
      : 'Ամպի տվյալները թերի են։ Այս սարքի տվյալներն ու հասանելի ամպային գրառումները պատրաստ են։';
    actions.innerHTML = '<button type="button" class="btn" data-recovery-share hidden>Կիսվել կամ պահել</button>'
      + '<a class="btn ghost" data-recovery-download>Ներբեռնել JSON</a>'
      + '<button type="button" class="btn ghost" data-recovery-copy>Պատճենել JSON-ը</button>';
    const share = actions.querySelector('[data-recovery-share]');
    const download = actions.querySelector('[data-recovery-download]');
    const copy = actions.querySelector('[data-recovery-copy]');
    const url = URL.createObjectURL(file);
    download.download = file.name;
    download.href = url;
    download.addEventListener('click', () => {
      status.textContent = 'Եթե ֆայլը չբացվի, սեղմիր «Պատճենել JSON-ը»։';
    });

    const payload = {files:[file]};
    if (typeof navigator.share === 'function' && navigator.canShare?.(payload)) {
      share.hidden = false;
      share.addEventListener('click', async () => {
        try {
          await navigator.share(payload);
        } catch (error) {
          if (error.name !== 'AbortError') status.textContent = 'Կիսվել չհաջողվեց։ Փորձիր ներբեռնել կամ պատճենել JSON-ը։';
        }
      });
    }
    copy.addEventListener('click', async () => {
      try {
        await navigator.clipboard.writeText(text);
        status.textContent = 'JSON-ը պատճենված է։';
      } catch {
        if (!actions.isConnected) return;
        let field = $('recoveryText');
        if (!field) {
          field = document.createElement('textarea');
          field.id = 'recoveryText';
          field.readOnly = true;
          field.rows = 6;
          field.setAttribute('aria-label',window.trainingLocale.text('Վերականգնման ֆայլ'));
          field.value = text;
          actions.after(field);
        }
        field.focus();
        field.select();
        status.textContent = 'Տեքստն ընտրված է։ Սեղմիր «Պատճենել» քո սարքի ընտրացանկում։';
      }
    });
    const observer = new MutationObserver(() => {
      if (actions.isConnected) return;
      observer.disconnect();
      setTimeout(() => URL.revokeObjectURL(url),30000);
    });
    observer.observe($('sheetIn'),{childList:true});
  },
  exportExerciseList(button){
    const id = button.dataset.id;
    const session = id ? S.sessions[id] : null;
    if (id && session?.status !== 'done') return;
    const scope = session ? 'completed-workout-exercises' : 'exercise-library';
    const contents = {scope,exercises:exerciseExportRows(session)};
    if (session) contents.workoutDate = session.date;
    return ACT.exportBackup(contents,'training-log-' + scope + '-' + (session?.date || today()) + '.json');
  },
  async exportBackup(contents,filename){
    const data = JSON.stringify({app:'w26',version:1,exportedAt:new Date().toISOString(),...contents},null,1);
    let dl = null; try { dl = await window.trainingPlatform.use('downloads'); } catch(e){}
    if (dl) { try { await dl.save({ filename, data }); toast('Ֆայլը պահված է'); return; } catch(e){ if (e && e.code === 'declined') return; } }
    openSheet('<h2>Արտահանում</h2><p class="small muted">Ֆայլի ներբեռնումն այստեղ հասանելի չէ. պատճենիր տեքստը և պահիր։</p><textarea id="expTxt" rows="10" readonly>' + esc(data) + '</textarea><div class="row"><button class="btn" data-act="copyExp">Պատճենել</button><button class="btn quiet" data-act="closeSheet">Փակել</button></div>');
  },
  copyExp(){ const t = $('expTxt'); try { navigator.clipboard.writeText(t.value).then(() => toast(window.trainingLocale.message('progress.copied')), () => { t.select(); toast('Ընտրված է. պատճենիր ձեռքով'); }); } catch(e){ t.select(); } },
  importPick(){ $('importFile').click(); },
  importHistory(){ openSheet(importHistorySheet()); },
  wipe1(){ openSheet(confirmSheet('Ջնջե՞լ ամեն ինչ', 'Կմաքրվեն մարզումների պատմությունը, չափումները և կարգավորումները։ Ամպում պահված մարզումների պատճենները կմնան վերականգնման ֆայլում։', 'wipe2', 'Այո, ջնջել')); },
  async wipe2(){
    closeSheet(); toast('Ջնջվում է…');
    for (const c of COLLS) for (const id of Object.keys(S[c])) await Store.del(c, id);
    for (const id of completions.keys()) lsSet(COMPLETION_PREFIX + id,null);
    completions.clear();
    S.draft = null; lsSet(DRAFT_KEY, null); await Store.put('settings', null, Object.assign({}, DEFAULTS)); toast('Հավելվածի պատմությունը մաքրված է'); render();
  },
  timerAlertTest(){ playTimerCue('rest', undefined, true); },
  timerAdd(){ if (S.timer && !S.timer.hold) { unlockAudio(); S.timer.end = Math.max(S.timer.end, Date.now()) + 30000; S.timer.beeped = false; renderDock(); } },
  timerStop(){ S.timer = null; renderDock(); }
};
function closeSheet(){
  resetExerciseOrder();
  resetSheetDrag();
  adaptiveStart = null;
  clearTimeout(coverageTimer);
  exercisePicker = null;
  $('sheet').hidden = true;
  $('sheetIn').innerHTML = '';
  document.querySelector('.app-shell').inert = false;
  if (sheetOpener?.isConnected) sheetOpener.focus({preventScroll:true});
  sheetOpener = null;
  fclear('sStart','sBed','sH','sM','sW');
}
$('sheet').addEventListener('keydown',event => {
  if (event.defaultPrevented || $('exerciseGuide').open || $('intake').open) return;
  if (event.key === 'Escape') {
    event.preventDefault();
    closeSheet();
  }
  if (event.key !== 'Tab') return;
  const panel = $('sheetIn').parentElement;
  const stops = [...panel.querySelectorAll('button,a[href],input,select,textarea,summary,[tabindex]')]
    .filter(el => el.tabIndex >= 0 && !el.matches(':disabled') && el.getClientRects().length);
  const first = stops[0], last = stops.at(-1);
  if (!first || (event.shiftKey ? document.activeElement === first || document.activeElement === panel
    : document.activeElement === last)) {
    event.preventDefault();
    (event.shiftKey ? last || panel : first || panel).focus();
  }
});
function handleAction(e){
  const b = e.target.closest?.('[data-act]');
  if (!b || b.disabled) return;
  const f = ACT[b.dataset.act]; if (!f) return;
  if (b.tagName === 'A') e.preventDefault();
  try { const r = f(b, e); if (r && r.catch) r.catch(err => { Diag.log('act ' + b.dataset.act, err); toast('Սխալ. ' + ((err && err.message) || 'անհայտ')); }); }
  catch(err){ console.error(err); Diag.log('act ' + b.dataset.act, err); toast('Սխալ. ' + (err && err.message ? err.message : 'անհայտ')); render(); }
}
for (const root of [document.body, $('sheet'), $('exerciseGuide')]) {
  root.addEventListener('click', e => {
    if (e.currentTarget !== document.body) e.stopPropagation();
    handleAction(e);
  });
}
$('sheetIn').addEventListener('input', e => {
  if (e.target.name === 'translationSearch') renderTranslationRows(e.target.value);
  if (e.target.name === 'exerciseSearch') renderExerciseChoices(e.target.value);
  if (e.target.name === 'adaptive-minutes') plannerInputsChanged();
});
$('sheetIn').addEventListener('change', e => {
  const field = e.target;
  if (field.name === 'adaptive-energy') plannerInputsChanged();
  if (field.name === 'exercisePosition') updatePositionImages(field,S.draft);
});
$('sheetIn').addEventListener('submit', e => {
  if (!e.target.matches('[data-exercise-rename]')) return;
  e.preventDefault();
  const entry = S.draft?.exercises[Number(e.target.dataset.exerciseRename)];
  if (!entry) return;
  const name = e.target.elements.exerciseName.value.trim().slice(0,80);
  if (name) entry.displayName = name;
  else delete entry.displayName;
  saveDraft(true);
  closeSheet();
  render();
});
function saveSetInput(input, immediate = false){
  const {ei, si, f:field} = input.dataset;
  const exercise = S.draft?.exercises[+ei], set = exercise?.sets[+si];
  if (!set) return;
  let suggestionsUpdated = false;
  if (field === 'rir') set.rir = input.value === '' ? null : +input.value;
  else {
    if (field === 'w') suggestionsUpdated = setWeight(exercise,+si,input.value);
    else if (field === 'r') suggestionsUpdated = setReps(exercise,+si,input.value);
    else enterSetValue(set,field,input.value);
    if (input.hasAttribute('data-suggestion')) {
      input.removeAttribute('data-suggestion');
      input.placeholder = field === 'w' ? window.trainingLocale.text(set.drop ? '≈75%' : 'կգ')
        : field === 'seconds' ? window.trainingLocale.text('վրկ') : '';
    }
  }
  saveDraft(immediate);
  if (immediate || suggestionsUpdated || input.tagName === 'SELECT') scheduleRender();
}
$('main').addEventListener('input', e => {
  const t = e.target, d = S.draft;
  if (t.id === 'librarySearch' || t.id === 'libraryMuscle') {
    morph($('libraryResults'),exerciseLibraryRows(S.form.librarySearch || '',S.form.libraryMuscle || ''));
    return;
  }
  if (t.id === 'historySearch') {
    workoutHistoryLimit = HISTORY_BATCH_SIZE;
    morph($('historyResults'),workoutHistoryResults(doneSessions(S.sessions).reverse(),t.value));
    return;
  }
  if (!d) return;
  if (t.dataset.f) saveSetInput(t);
  else if (t.dataset.exNote != null) {
    const exercise = d.exercises[Number(t.dataset.exNote)];
    if (!exercise) return;
    exercise.sessionNote = t.value;
    t.parentElement.querySelector('.exercise-note-mark').hidden = !t.value.trim();
    saveDraft();
  }
  else if (t.dataset.df) { d[t.dataset.df] = t.value; if (t.dataset.df === 'date' && t.value) d.week = weekOf(t.value, d.layout==='personal' ? ctx().s.startDate : S.settings.startDate); saveDraft(); }
});
$('main').addEventListener('change', e => { const t = e.target; if (t.id === 'wDate' || t.id === 'startDate') { scheduleRender(); return; } if (!S.draft) return; if (t.dataset.df === 'date' || (t.dataset.f === 'w' && t.dataset.si === '0')) scheduleRender(); });
$('main').addEventListener('keydown', e => {
  if (e.key !== 'Enter' || e.isComposing) return;
  const input = e.target;
  if (input.id === 'wKg') { e.preventDefault(); ACT.saveWeight(); return; }
  if (input.tagName !== 'INPUT' || ['date','time'].includes(input.type)) return;
  e.preventDefault();
  if (input.dataset.f) {
    if (input.value === '' && input.hasAttribute('data-suggestion')) input.value = input.dataset.suggestion;
    saveSetInput(input,true);
  }
  input.blur();
});
document.addEventListener('visibilitychange', () => { if (document.visibilityState === 'hidden') { if (S.draft) lsSet(DRAFT_KEY, S.draft.status === 'active' ? S.draft : null); return; } Store.retry(); renderTimer(); if (S.draft && S.draft.status === 'active') reqWake(); scheduleRender(); });
window.addEventListener('online', () => { Store.retry(); scheduleRender(); });
window.addEventListener('offline', () => { updateSync(); scheduleRender(); });
window.addEventListener('pageshow', () => Store.retry());
function importHistorySheet(receipt){
  const items = doneSessions(S.sessions).reverse().filter(session =>
    receipt ? receipt.ids.has(session.id) : ['csv','notion'].includes(session.source));
  let h = settingsHeader('settings.importedWorkouts',receipt ? null : 'data');
  if (receipt) {
    h += '<p role="status">Ավելացվել է՝ ' + receipt.added + ' մարզում։ Արդեն կար՝ ' + receipt.existing + '։</p>';
    if (items.some(x => Store.pend['sessions/' + x.id]) || S.mode !== 'cloud') {
      h += '<p class="muted small">Մարզումները երևում են այս սարքում։ Ամպային պահպանման վիճակը տես վերևի կարգավիճակի կոճակով։</p>';
    }
  }
  if (!items.length) h += '<p>Ներմուծված մարզումներ չկան։</p>';
  else {
    h += '<div class="import-history">' + items.map(session => {
      const exercises = completedSessionDetails(session);
      return '<details><summary>' + esc(workoutHistoryTitle(session)) + ' · ' + esc(session.date) + ' · ' + countDone(session)
        + ' սեթ</summary>' + exercises + '</details>';
    }).join('') + '</div>';
  }
  return h;
}

function workoutHistoryPreview(session){
  const {message} = window.trainingLocale;
  const index = perfIndex(session,S.sessions);
  const detail = [workoutHistoryDate(session.date),session.week > 0 ? message('workout.week',{week:session.week}) : '',
    index != null ? 'e1RM ' + sgn(index,1) + '%' : '',session.sleep ? message('workout.sleep',{hours:session.sleep}) : ''];
  return '<h2>' + esc(workoutHistoryTitle(session)) + '</h2><p class="muted">' + esc(detail.filter(Boolean).join(' · '))
    + '</p>' + workoutMuscleMap([session]) + '<div class="import-history">' + completedSessionDetails(session)
    + '</div><button type="button" class="btn ghost" data-act="exportExerciseList" data-id="' + esc(session.id) + '">' + esc(message('exerciseExport.workout')) + '</button>'
    + (S.draft ? '' : '<button class="btn ghost" data-act="editFinishedWorkout" data-id="' + esc(session.id) + '">' + esc(message('history.editWorkout')) + '</button>')
    + '<button class="btn quiet" data-act="closeSheet">' + esc(message('history.close')) + '</button>';
}

function completedSessionDetails(session){
  const {message} = window.trainingLocale;
  const exercises = (session.exercises || []).map(exercise => {
    const sets = (exercise.sets || []).filter(set => set?.done).map(set => {
      const seconds = holdSeconds(set);
      if (seconds !== '') return esc(message('workout.secondsValue',{seconds}));
      const weight = set.w === '' || set.w == null ? '' : esc(message('workout.weightValue',{weight:set.w})) + ' × ';
      const amount = exInfo(exercise.ex).unit === 'm' ? message('history.metres',{value:set.r}) : message('workout.repsValue',{reps:set.r});
      return weight + esc(amount) + (set.rir != null && set.rir !== '' ? ' · RIR ' + esc(set.rir) : '');
    });
    if (!sets.length) return '';
    return '<dt>' + exerciseNameButton(exercise.ex,'',workoutExerciseName(exercise)) + '</dt><dd>' + sets.join(' · ')
      + (exercise.sessionNote ? '<p class="small" translate="no">' + esc(exercise.sessionNote) + '</p>' : '') + '</dd>';
  }).join('');
  return (exercises ? '<dl>' + exercises + '</dl>' : '<p>' + esc(message('history.noLoggedSets')) + '</p>') + (session.note ? '<p class="small" translate="no">' + esc(session.note) + '</p>' : '');
}
async function importBackup(j){
  if (!j || j.app !== 'w26') throw new Error('Սա այս հավելվածի JSON ֆայլ չէ');
  const entries = Object.entries(j.sessions || {}).filter(([, value]) => value);
  for (const [id, session] of entries) {
    if (id !== session.id || !Array.isArray(session.exercises)
      || !session.exercises.every(exercise => exercise && typeof exercise.ex === 'string' && Array.isArray(exercise.sets) && exercise.sets.every(Boolean))) {
      throw new Error('Մարզման գրառման ձևաչափը սխալ է');
    }
  }
  const receipt = {ids:new Set(),added:0,existing:0};
  if (j.settings) await Store.put('settings', null, Object.assign({}, DEFAULTS, j.settings));
  for (const c of COLLS) {
    for (const [id, value] of Object.entries(j[c] || {})) {
      if (!value) continue;
      if (c === 'sessions' && value.status === 'done') {
        receipt.ids.add(id);
        if (Object.hasOwn(S.sessions, id) && value.source === 'csv') {
          receipt.existing++;
          continue;
        }
        receipt.added++;
      }
      await Store.put(c, id, value);
    }
  }
  return receipt;
}
$('importFile').addEventListener('change', async e => {
  const f = e.target.files?.[0];
  if (!f) return;
  try {
    const raw = await f.text();
    const receipt = await importBackup(JSON.parse(raw.replace(/^\uFEFF/, '')));
    render();
    if (receipt.ids.size) openSheet(importHistorySheet(receipt));
    else toast('Ներմուծումն ավարտված է։ Ֆայլում ավարտված մարզումներ չկան։');
  } catch(err) {
    Diag.log('import', err);
    toast('Չհաջողվեց ներմուծել ֆայլը. ' + err.message);
  } finally {
    e.target.value = '';
  }
});
window.addEventListener('hashchange', () => {
  const route = readRoute(location.hash);
  if (route && (route.tab !== S.tab || route.pane !== currentPane())) {
    showRoute(route.tab, route.pane, {write:false});
  }
});

let personalPlan = null;
const planMuscles = { push:'Կուրծք', row:'Մեջք', pull:'Մեջք', knee:'Քառագլուխ', hinge:'Ազդրի հետև', calf:'Սրունք', shoulder:'Ուսեր', core:'Կորիզ' };

function makePlan(answers, date){
  const read = key => typeof answers[key] === 'string' ? answers[key].trim() : '';
  const number = key => Number((read(key).match(/^(\d+)(?:\s*(?:րոպե|շաբաթ))?$/) || [])[1]) || null;
  const requestedDays = number('days');
  const days = [2,3,4].includes(requestedDays) ? requestedDays : requestedDays === 5 ? 4 : 2;
  const minutes = number('minutes');
  const duration = read('duration'), weeksInput = number('duration');
  const startInput = read('start');
  const start = /^\d{4}-\d{2}-\d{2}$/.test(startInput) && iso(pd(startInput)) === startInput ? startInput : date;
  const end = /^\d{4}-\d{2}-\d{2}$/.test(duration) && iso(pd(duration)) === duration ? duration : '';
  const months = Number(duration.match(/^(\d+)\s*(?:ամիս|months?)$/i)?.[1]);
  let monthWeeks = null;
  if (months >= 1 && months <= 12) {
    const startDay = pd(start), year = startDay.getFullYear(), month = startDay.getMonth() + months;
    const endDay = Math.min(startDay.getDate(), new Date(year, month + 1, 0).getDate());
    monthWeeks = Math.ceil(daysBetween(start, iso(new Date(year, month, endDay))) / 7);
  }
  const weeks = weeksInput >= 1 && weeksInput <= 52 ? weeksInput : end && daysBetween(start,end) >= 0 && daysBetween(start,end) < 364 ? Math.ceil((daysBetween(start,end)+1)/7) : monthWeeks;
  const equipment = read('equipment');
  const gym = /դահլիճ|մեքենա|բլոկ|բոլոր|ամեն ինչ|gym|machine|cable|зал|тренаж/i.test(equipment);
  const dumbbell = gym || /հանտել|dumbbell|гантел/i.test(equipment);
  const catalog = {
    push:gym?['machine_press','incline_db','flat_db']:dumbbell?['flat_db']:['wall_push'],
    row:gym?['seated_row','machine_row','sa_row']:dumbbell?['sa_row']:['prone_w'],
    pull:gym?['neutral_pd','lat_pd','seated_row']:dumbbell?['sa_row']:['prone_w'],
    knee:gym?['leg_press','goblet']:dumbbell?['goblet','chair_squat']:['chair_squat'],
    hinge:gym?['leg_curl','lying_curl','glute_bridge']:['glute_bridge'],
    calf:gym?['seated_calf','bw_calf']:['bw_calf'],
    shoulder:dumbbell?['db_lat_raise']:['prone_w'], core:['dead_bug']
  };
  const priorities = read('priorities').toLowerCase();
  const fav = read('liked').toLowerCase();
  const excluded = (read('disliked')+' '+read('technique')+' '+read('limits')).toLowerCase();
  const isExcluded = id => [EXERCISE_NAMES[id]?.en,EXERCISE_NAMES[id]?.hy,EX[id]?.ru]
    .some(name => name && excluded.includes(name.toLowerCase()));
  const chosen = kind => {
    const options = catalog[kind].filter(id=>!isExcluded(id));
    return options.find(id=>fav.includes(EXERCISE_NAMES[id].en.toLowerCase())) || options[0];
  };
  const upperA = ['push','row','pull','shoulder'], upperB = ['pull','push','row','shoulder'];
  const lower = ['knee','hinge','calf','core'];
  const full = [['push','row','knee','hinge','calf','core'],['pull','push','knee','hinge','calf','core'],['push','row','knee','hinge','shoulder','calf']];
  const splits = days === 4 ? [upperA,lower,upperB,lower] : full.slice(0,days);
  const focus = /կրծ|կուրծ|chest/.test(priorities)?'push':/մեջք|back/.test(priorities)?'pull':/սրունք|calf/.test(priorities)?'calf':null;
  const layout = {};
  splits.forEach((kinds,index)=>{
    const day = String.fromCharCode(65+index), seen = new Set();
    const slots = kinds.flatMap((kind,pos)=>{
      const id = chosen(kind);
      if(!id || seen.has(id)) return [];
      seen.add(id);
      const sets = kind===focus && (!minutes || minutes>=45) ? 3 : 2;
      const slot = sl(id,sets,kind==='calf'?12:8,kind==='calf'?15:12,[3,4],pos<2?120:90,'',String.fromCharCode(65+pos));
      return [{...slot,muscle:kind}];
    });
    layout[day]={
      name:days===4?(index%2?'Ստորին մարմին':'Վերին մարմին'):'Ամբողջ մարմին',
      sub:'Դասական սեթեր',groups:{},slots,
    };
  });
  return {answers,layout,days,requestedDays,minutes,start,weeks,duration,startKnown:start===startInput,gym,dumbbell,isExcluded};
}
function applyProfile(profile){
  personalPlan = profile?.complete ? makePlan(profile.answers || {}, /^\d{4}-\d{2}-\d{2}T/.test(profile.updatedAt||'') ? profile.updatedAt.slice(0,10) : today()) : null;
  if(personalPlan){
    const p = personalPlan;
    ORDER.splice(0,ORDER.length,...Object.keys(p.layout));
    for(const day of [...ORDER]){
      const slots=p.layout[day].slots;
      while(p.minutes && slots.length>2 && Math.ceil(estMinutes(day,{...S.settings,grouping:false,swaps:{}},4)*1.4)>p.minutes){
        const last=slots.pop();
        if(last.muscle==='calf' && slots.length>2) slots.splice(-1,1,last);
      }
      if (!slots.length) {
        delete p.layout[day];
        ORDER.splice(ORDER.indexOf(day),1);
        continue;
      }
      const routine = p.layout[day];
      const has = (...kinds) => kinds.every(kind => slots.some(slot => slot.muscle === kind));
      const names = {
        A:has('push','core') ? 'Կուրծք և կորիզ' : '',
        B:has('pull','core') ? 'Մեջք և կորիզ' : '',
        C:has('push','shoulder') ? 'Կուրծք և ուսեր' : '',
      };
      if (p.days !== 4) routine.displayName = names[day] || routine.name + ' · ' + day;
      else routine.displayName = routine.name + ' · ' + day;
    }
    p.workoutLayout = {...p.layout, ...FOCUS_ROUTINES, ...UPPER_CALF_ROUTINES};
    PLAN.decision=null;
    PLAN.inbody=[];
    PLAN.phases=[{from:1,to:3,p:'base'}];
    PLAN.after='brk';
    PLAN.deloads=Array.from({length:Math.floor((p.weeks||52)/6)},(_,i)=>(i+1)*6);
  }
  scheduleRender();
}

function profileGate(){
  const {message} = window.trainingLocale;
  const unavailable = profileStatus === 'unavailable';
  return '<div class="page"><section class="card"><h2>' + esc(message('profile.setupShort')) + '</h2><p>'
    + (unavailable ? esc(message('profile.unavailable')) : 'Լրացրու հարցաշարը և պահիր պատասխանները։')
    + '</p><button class="btn" data-act="' + (unavailable ? 'retryProfile' : 'editIntake') + '">'
    + (unavailable ? esc(message('profile.retry')) : 'Բացել հարցաշարը') + '</button></section></div>';
}
function personalPhase(w){
  return w < 1 ? PH.pre.s : w <= 3 ? 'Վերաադապտացիա' : 'Ուժային մարզում';
}

function todayTimeline(c){
  const {wk, s, t} = c;
  const weeks = personalPlan.weeks;
  const total = weeks || Math.max(6, Math.ceil(wk / 6) * 6);
  const ended = !!weeks && wk > weeks;
  const inbodyWeek = s.nextInbodyDate ? weekOf(s.nextInbodyDate, s.startDate) : 0;
  const cells = Array.from({length:total}, (_, index) => {
    const week = index + 1;
    const classes = [week <= 3 ? 'base' : 'gain', week === wk ? 'cur' : week < wk ? 'past' : '',
      isDeload(week, s) ? 'dl' : '', week === inbodyWeek ? 'ib' : ''];
    return '<i class="' + classes.join(' ') + '" title="Շաբաթ ' + week + ' · ' + esc(personalPhase(week))
      + (isDeload(week, s) ? ' · Թեթևացում' : '') + (week === inbodyWeek ? ' · InBody' : '') + '"></i>';
  }).join('');
  return '<section class="hero today-plan" data-k="today-plan"><div class="hero-top"><div class="bign">'
    + (weeks ? Math.min(wk, weeks) : wk) + (weeks ? '<small>/' + weeks + '</small>' : '')
    + '</div><div class="ht"><span class="wk">Շաբաթ</span><span class="when">' + esc(dLong(t))
    + '</span></div></div><h1>' + esc(ended ? 'Ծրագրի ժամկետն ավարտվել է' : personalPhase(wk))
    + '</h1>' + (wk >= 1 && !ended && personalPlan.answers.goal
      ? '<p class="today-meta">' + esc(personalPlan.answers.goal) + '</p>' : '')
    + '<div class="tl today-timeline" style="--weeks:' + total
    + '" aria-hidden="true">' + cells + '</div><div class="tl-legend">'
    + '<span><i class="sw" style="background:var(--steel)"></i>Վերաադապտացիա</span>'
    + '<span><i class="sw" style="background:var(--blue)"></i>Ուժային մարզում</span>'
    + '<span>− Թեթևացում</span>' + (inbodyWeek > 0 && inbodyWeek <= total ? '<span>• InBody</span>' : '')
    + '</div></section>';
}

function todayMilestones(c){
  const {s, t, wk} = c, total = personalPlan.weeks;
  const next = Math.max(1, wk);
  const last = total || next + 12;
  const events = [];
  const add = (date, label) => { if (date >= t) events.push({date, label, days:daysBetween(t,date)}); };
  if (s.startDate > t) add(s.startDate, 'Ծրագրի մեկնարկ');
  for (let w = next; w <= last; w++) {
    if (isDeload(w, s)) add(w === wk ? t : weekStart(w, s.startDate), 'Թեթևացում · շաբաթ ' + w);
  }
  if (s.nextInbodyDate) add(s.nextInbodyDate, 'InBody');
  const reviewDate = programReviewDate(c);
  if (reviewDate && s.programReview?.start !== s.startDate) add(reviewDate, 'Ծրագրի վերանայում');
  if (total) add(weekStart(total + 1, s.startDate), 'Ծրագրի ավարտ');
  events.sort((a,b) => a.days - b.days);
  const [first, ...later] = events.slice(0, 3);
  if (!first) return '';
  return '<section class="card today-milestones" data-k="milestones"><div class="card-h"><h2>Հաջորդ նշաձողը</h2>'
    + '<span class="muted">' + dShort(first.date) + '</span></div><div class="ms-big"><span class="d">' + first.days
    + '</span><div><span class="muted">' + (first.days === 0 ? 'Այսօր' : 'օր մինչև') + '</span><br><b>' + esc(first.label)
    + '</b></div></div><div class="ms-list">' + later.map(event => '<div><span>' + esc(event.label)
    + '</span><span><b>' + event.days + '</b> օր մնաց</span></div>').join('') + '</div></section>';
}

let todayCoverageTimer;
function planToday(c){
  const {s, t, wk} = c, week = Math.max(1, wk);
  const button = S.draft ? '<button class="btn block" data-act="tab" data-tab="workout" data-pane="train">Շարունակել մարզումը</button>'
    : profileStatus === 'unavailable' ? '' : '<button class="btn block" data-act="adaptiveOpen">Սկսել մարզումը</button>';
  const coverage = muscleCoverage(S.sessions,S.draft);
  const female = /^(կին|female|woman)$/i.test(personalPlan?.answers?.sex || '');
  const {message} = window.trainingLocale;
  const workoutHeading = '<div class="today-workout-heading"><h2>' + esc(message('today.workoutHeading'))
    + '</h2><p class="small">' + esc(dateFieldLabel(t)) + '</p></div>';
  const dashboard = todayMuscleDashboard(coverage,female);
  clearTimeout(todayCoverageTimer);
  todayCoverageTimer = setTimeout(() => {
    if (S.tab === 'today') scheduleRender();
  }, Math.max(20,coverage.nextChange - Date.now() + 5));
  if (!personalPlan && !S.draft) return '<div class="page today-page">'
    + (button ? '<section class="card today-workout" data-k="today-workout">' + workoutHeading + button + '</section>' : '')
    + dashboard + profileGate() + '</div>';
  const workouts = doneSessions(S.sessions).filter(session => session.date <= t && countDone(session) > 0);
  const completed = Object.fromEntries(workouts.map(session => [session.id, session]));
  const last = workouts.at(-1);
  const done = wk < 1 ? 0 : weekCount(completed, s.startDate, wk), target = weekNeed(week, s);
  const run = streak(completed, s, t);
  const weightDate = fv('wDate', t);
  const weight = fv('wKg', S.weights[weightDate]?.kg ?? '');
  const weighIns = weightList(S.weights).filter(entry => entry.date <= t);
  const recent = weighIns.filter(entry => daysBetween(entry.date, t) < 14);
  const means = weeklyMeans(Object.fromEntries(weighIns.map(entry => [entry.date, entry])), s.startDate);
  const change = means[wk] && means[wk - 1] ? means[wk].mean - means[wk - 1].mean : null;
  return '<div class="page today-page">'
    + (wk >= 1 && isDeload(wk, s) ? '<section class="alert warn" data-k="deload"><b>Թեթևացման շաբաթ</b><p>Այս շաբաթվա մարզումներում սեթերն ու պահուստային կրկնություններն արդեն հարմարեցված են։</p></section>' : '')
    + '<section class="card today-workout" data-k="today-workout">' + workoutHeading + button
    + '<div class="today-week"><div class="ringrow">' + ringSvg(done,target) + '<div><p class="today-meta">Այս շաբաթվա մարզումները</p>'
    + (run ? '<p class="small muted">Հաջորդական շաբաթներ · ' + run + '</p>' : '')
    + (last && !S.draft ? '<p class="last-workout small muted">Վերջին մարզումը · ' + esc(dWd(last.date)) + '</p>' : '')
    + '</div></div></div></section>'
    + dashboard
    + '<div class="route-links" data-k="today-links"><button class="btn quiet" data-act="tab" data-tab="workout" data-pane="history">Մարզումների պատմություն</button></div>'
    + '<section class="card today-weight" data-k="today-weight"><div class="card-h"><h2>Մարմնի քաշ</h2><button class="btn quiet trend-link" data-act="tab" data-tab="progress" data-pane="weight">Քաշի միտում</button></div><div class="weight-form">'
    + '<label class="f" for="wDate">Ամսաթիվ' + dateField('wDate',weightDate) + '</label>'
    + '<label class="f" for="wKg">Քաշ, կգ<input id="wKg" inputmode="decimal" enterkeyhint="done" autocomplete="off" value="' + esc(weight) + '"></label>'
    + '<button class="btn block" data-act="saveWeight">Պահել քաշը</button></div><div class="stats">'
    + '<div class="stat"><span class="k">14-օրյա միջին</span><span class="v">' + fmtF(mean(recent.map(entry => entry.kg)), 1)
    + ' <small>կգ</small></span><span class="d">Այս շաբաթվա կշռումները · ' + (means[wk]?.n || 0) + '</span></div>'
    + '<div class="stat"><span class="k">Նախորդ շաբաթվա համեմատ</span><span class="v">' + sgn(change,1)
    + ' <small>կգ</small></span>' + (change === null ? '<span class="d">Պետք է կշռում երկու շաբաթում</span>' : '')
    + '</div></div></section>'
    + '<section class="card today-nutrition" data-k="today-nutrition"><h2>Այսօրվա սնունդը</h2>'
    + nutritionSummary(s.nutritionTargets,s.nutritionDisplay) + '<button class="btn ghost block" data-act="tab" data-tab="food" data-pane="meals">Օրվա սննդի բաշխումը</button></section>' + (personalPlan ? todayTimeline(c) + todayMilestones(c) : '') + '</div>';
}

const MACRO_FIELDS = [['proteinG','nutrition.proteinG'],['carbsG','nutrition.carbsG'],['fatG','nutrition.fatG']];
const NUTRITION_FIELDS = [
  ['kcal','nutrition.calorieTargetKcal'], ['palms','nutrition.proteinFoodsPalms'],
  ['cups','nutrition.carbFoodsCuppedHands'], ['thumbs','nutrition.fatFoodsThumbs'], ['fists','nutrition.vegetablesFists'],
  ['maintenance','nutrition.maintenanceEstimateKcal'], ...MACRO_FIELDS,
];

function nutritionSummary(targets,unit){
  const {message} = window.trainingLocale;
  const t = targets || {};
  if (!NUTRITION_FIELDS.some(([key]) => key !== 'maintenance' && t[key] != null)) return '<p class="muted">' + message('nutrition.noNutritionTargetsSet') + '</p>';
  const grams = unit === 'grams';
  const portions = (grams ? MACRO_FIELDS : PORTION_GUIDE.map(([key,,label]) => [key,label])).filter(([key]) => t[key] != null);
  return (t.kcal != null ? '<p class="nutrition-kcal"><b>' + fmt(t.kcal,0) + '</b> <span>' + message('nutrition.kcalTarget') + '</span></p>' : '')
    + (portions.length ? '<div class="por">' + portions.map(([key,label]) => '<div><b>' + fmt(t[key],2)
      + '</b><span>' + esc(message(label)) + '</span></div>').join('') + '</div>' : '');
}

function planFood(c){
  const {message} = window.trainingLocale;
  if(!personalPlan)return profileGate();
  const a=personalPlan.answers;
  const targets = S.settings.nutritionTargets || {};
  const pane = currentPane();
  const targetForm = '<section class="card today-nutrition"><h2>' + message('nutrition.dailyNutritionTargets') + '</h2>'
    + '<p class="muted">' + message('nutrition.targetFormHelp') + '</p>'
    + '<div class="fields">' + NUTRITION_FIELDS.map(([key,label]) => '<label class="f">' + esc(message(label))
      + '<input id="nutrition-' + key + '" inputmode="decimal" value="' + esc(fv('nutrition-' + key, targets[key])) + '"></label>').join('')
    + '</div><button class="btn block" data-act="saveNutritionTargets">' + message('nutrition.saveTargets') + '</button></section>';
  const guide = '<section class="card prose"><h2>' + message('nutrition.nutritionGuide') + '</h2><p>' + message('nutrition.targetGuidance') + '</p><p>' + message('nutrition.mealPatternGuidance') + '</p><dl><dt>' + message('nutrition.trackingMethod') + '</dt><dd>'+esc(a.tracking ? window.trainingLocale.text(a.tracking) : message('nutrition.notSpecified'))+'</dd><dt>' + message('nutrition.restrictions') + '</dt><dd>'+(a.diet ? '<span translate="no">'+esc(a.diet)+'</span>' : message('nutrition.notSpecified'))+'</dd><dt>' + message('nutrition.mealPreparation') + '</dt><dd>'+(a.cooking ? '<span translate="no">'+esc(a.cooking)+'</span>' : message('nutrition.notSpecified'))+'</dd><dt>' + message('nutrition.supplements') + '</dt><dd>'+(a.supplements ? '<span translate="no">'+esc(a.supplements)+'</span>' : message('nutrition.notSpecified'))+'</dd></dl></section>';
  return '<div class="page">' + (pane === 'targets' ? targetForm : '') + foodDetails(c, targets, pane)
    + (pane === 'meals' ? guide : '') + '</div>';
}
function routineProgram(settings){
  const layout = layoutOf(settings);
  const week = Math.max(1,ctx().wk);
  return '<section class="routine-program" aria-label="Մարզումների ցանկ">'
    + workoutRoutineIds(layout).map(day => {
      const minutes = Math.ceil(estMinutes(day,settings,week) * 1.4);
      return '<details class="routine-detail" data-k="routine-' + esc(day) + '"><summary>'
        + '<span>' + esc(workoutRoutineName(day,layout)) + '</span>'
        + '<small>≈ ' + minutes + ' ր</small></summary>'
        + routineExercises(layout[day],settings,week) + '</details>';
    }).join('') + '</section>';
}
function planProgram(c){
  const pane = currentPane();
  if (pane === 'library') return exerciseLibraryPage();
  if(!personalPlan)return profileGate();
  if (pane === 'review') return '<div class="page">' + programReview(c, inBodyEntries(), strengthProgress(c)) + '</div>';
  const p=personalPlan,a=p.answers,counts={};
  ORDER.forEach(d=>p.layout[d].slots.forEach(slot=>{const group=planMuscles[slot.muscle]; counts[group]=(counts[group]||0)+slot.sets;}));
  const dates=p.startKnown?'Մեկնարկը՝ '+p.start+'։':'Մեկնարկի օրը չի նշվել։ Հավելվածն օգտագործում է հարցաշարի վերջին պահպանման օրը։';
  const time=p.minutes?'Նշված ժամանակը՝ '+p.minutes+' րոպե։':'Մարզման տևողությունը չի նշվել։';
  const schedule=p.requestedDays===5?'Հինգ օրվա ցանկության դեպքում ծրագիրը սկսում է չորս ուժային օրից։':!p.requestedDays?'Օրերի թիվը չի նշվել, առաջարկվում է երկու օր։':'';
  const duration=p.weeks?p.weeks+' շաբաթ։':p.duration?'Քո նշած ժամկետը՝ '+'<span translate="no">'+esc(p.duration)+'</span>։':'Ծրագրի ժամկետը չի նշվել։';
  const overview = '<section class="card prose"><h2>Քո մարզման ծրագիրը</h2><p>'+esc(a.goal||'Նպատակը չի նշվել')+' · '+ORDER.length+' մարզում շաբաթական։ '+duration+'</p><p>'+dates+' '+schedule+' '+time+'</p><p><span>Առաջնահերթություններ՝</span> '+(a.priorities ? '<span translate="no">'+esc(a.priorities)+'</span>' : 'չեն նշվել')+'։ <span>Ընդհատումներ՝</span> '+(a.breaks ? '<span translate="no">'+esc(a.breaks)+'</span>' : 'չեն նշվել')+'։ <span>Ընդհատումից հետո շարունակիր հերթական օրից։</span></p><p>Առաջին երեք շաբաթը՝ տեխնիկա և վերահսկելի աշխատանք։ Հետո ամեն վեցերորդ շաբաթը թեթև է։ Սեթերի և հանգստի թվերը մեկնարկային ընտրություններ են։ Եթե տեխնիկան կայուն է, նախ ավելացրու կրկնությունները, հետո՝ փոքր քայլով քաշը։</p><p>Մարզման սահմանափակումները և ծանրությունների անվտանգ միջակայքը համաձայնեցրու բուժող բժշկի հետ։ Առաջին մարզմանը աշխատանքային կգ ընտրիր թեթև փորձնական սեթերից։</p><button class="btn ghost" data-act="editIntake">Խմբագրել պրոֆիլը</button></section>';
  const routines = routineProgram(c.s)+'<section class="card"><h2>Սեթերի շաբաթական ծավալ</h2><table><thead><tr><th>Մկանախումբ</th><th>Ուղիղ սեթ</th></tr></thead><tbody>'+Object.entries(counts).map(([group,n])=>'<tr><td>'+group+'</td><td>'+n+'</td></tr>').join('')+'</tbody></table><p>Աղյուսակը սկզբնական մարզումների օրինակելի շաբաթվա համար է։ Իրական ծավալը կախված է ընտրած մարզումներից։</p></section>';
  const sources = '<section class="card prose"><h2>Աղբյուրներ</h2><p>Ստուգվել են 04.12.2026-ին։</p><ul><li><a href="https://pubmed.ncbi.nlm.nih.gov/19204579/">ACSM</a>՝ ուժային մարզման կառուցվածք և առաջընթաց։</li><li><a href="https://kdigo.org/wp-content/uploads/2025/01/KDIGO-2025-ADPKD-Guideline.pdf">KDIGO 2025, գլուխ 7</a>՝ ակտիվության և սննդի անհատական սահմաններ։</li></ul></section>';
  return '<div class="page">' + (pane === 'routines' ? routines : overview + sources) + '</div>';
}


