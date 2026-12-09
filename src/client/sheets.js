/* ---------- sheets ---------- */
function openSheet(html){ $('sheetIn').innerHTML = '<div class="grab" data-gesture="dismiss" aria-hidden="true"></div>' + html; $('sheet').hidden = false; }
function languageSettings(){
  const {message} = window.trainingLocale;
  return '<section class="settings-group"><h3>' + message('settings.language') + '</h3><div class="seg" role="group" aria-label="' + message('settings.language') + '">'
    + [['hy','Հայերեն'],['en','English']].map(([value,label]) =>
      '<button type="button" lang="'+value+'" translate="no" data-act="setLanguage" data-language="'+value
      +'" aria-pressed="'+(document.documentElement.lang===value)+'">'+label+'</button>').join('')
    + '</div><button class="btn ghost" data-act="translationTable">' + message('settings.translationTable') + '</button></section>';
}
function translationTableSheet(){
  const {message} = window.trainingLocale;
  return '<h2>' + message('settings.translationTable') + '</h2>'
    + '<label class="f">' + message('settings.searchTranslations') + '<input type="search" name="translationSearch" autocomplete="off"></label>'
    + '<div class="translation-table"><table><thead><tr><th scope="col">' + message('settings.armenian') + '</th><th scope="col">' + message('settings.english') + '</th></tr></thead>'
    + '<tbody id="translationRows"></tbody></table></div><p id="translationEmpty" role="status" hidden>' + message('settings.noTranslationsFound') + '</p>'
    + '<button class="btn quiet" data-act="closeSheet">' + message('history.close') + '</button>';
}
function renderTranslationRows(query){
  const term = query.trim().toLocaleLowerCase();
  const entries = window.trainingLocale.entries.filter(row => row.some(text => text.toLocaleLowerCase().includes(term)));
  $('translationRows').innerHTML = entries.map(([hy,en]) =>
    '<tr><td lang="hy" translate="no">' + esc(hy) + '</td><td lang="en" translate="no">' + esc(en) + '</td></tr>').join('');
  $('translationEmpty').hidden = entries.length > 0;
}
function workoutBackupsButton(){
  const {message} = window.trainingLocale;
  return completions.size ? '<button class="btn ghost" data-act="workoutBackups">' + message('settings.workoutBackups') + '</button>' : '';
}
function workoutBackupsSheet(){
  const {message} = window.trainingLocale;
  return '<h2>' + message('settings.workoutBackups') + '</h2><div class="list">'
    + [...completions.values()].sort((a,b) => b.savedAt - a.savedAt).map(({workout}) =>
      '<div class="li"><div class="main"><b>' + esc(workoutHistoryTitle(workout)) + '</b>'
      + '<p class="small muted">' + esc(workoutHistoryDate(workout.date)) + '</p><p class="small" data-completion-status="'
      + esc(workout.id) + '">' + esc(completionStatus(workout.id)) + '</p></div>'
      + '<button class="btn sm ghost" data-act="exportWorkout" data-id="' + esc(workout.id) + '">' + message('settings.exportThisWorkout') + '</button></div>'
    ).join('') + '</div><button class="btn quiet" data-act="closeSheet">' + message('history.close') + '</button>';
}
function recoveryExportButton(){
  const {message} = window.trainingLocale;
  return '<button class="btn ghost" data-act="recoveryExport">' + message('settings.downloadRecoveryBundle') + '</button>';
}

function settingsSheet(){
  const {message} = window.trainingLocale;
  if(personalPlan){
    const checked = S.settings.beep !== false ? ' checked' : '';
    return '<h2>' + message('settings.settings') + '</h2>' + languageSettings()
      + '<section class="settings-group"><h3>Apple Health</h3><button class="btn ghost" data-act="healthSetup">' + message('health.setup') + '</button></section>'
      + '<section class="settings-group"><h3>' + message('settings.program') + '</h3><div><button class="btn ghost" data-act="editIntake">' + message('settings.myAnswers') + '</button></div></section>'
      + '<section class="settings-group"><h3>' + message('settings.timer') + '</h3><label class="settings-check"><input type="checkbox" id="personalBeep"'+checked+'>' + message('settings.restTimerAlert') + '</label></section>'
      + '<section class="settings-group"><h3>' + message('settings.data') + '</h3><div class="row"><button class="btn ghost" data-act="importPick">' + message('settings.importJson') + '</button><button class="btn ghost" data-act="importHistory">' + message('settings.importedWorkouts') + '</button><button class="btn ghost" data-act="export">' + message('settings.exportJson') + '</button>' + workoutBackupsButton() + recoveryExportButton() + '</div></section>'
      + exerciseMediaCredit() + '<button class="btn quiet" data-act="closeSheet">' + message('history.close') + '</button>';
  }
  const s = S.settings;
  return '<h2>' + message('settings.settings') + '</h2>' + languageSettings()
      + '<section class="settings-group"><h3>Apple Health</h3><button class="btn ghost" data-act="healthSetup">' + message('health.setup') + '</button></section>'
    + '<div><span class="small muted">' + message('settings.setFormatForNewWorkouts') + '</span><div class="seg" role="group"><button data-act="setGrouping" data-v="1" aria-pressed="' + (s.grouping !== false) + '">' + message('settings.supersetsAndDropSets') + '</button><button data-act="setGrouping" data-v="0" aria-pressed="' + (s.grouping === false) + '">' + message('settings.straightSets') + '</button></div><p class="small muted" style="margin-top:6px">' + message('settings.exerciseHistoryCarriesOverWhenYou') + '</p></div>'
    + '<div class="fields"><label class="f" for="sStart">' + message('settings.programStart') + dateField('sStart',fv('sStart', s.startDate)) + '</label><label class="f" for="sBed">' + message('settings.bedtime') + '<input type="time" id="sBed" value="' + esc(fv('sBed', s.bedtime)) + '"></label><label class="f" for="sH">' + message('settings.heightCm') + '<input id="sH" inputmode="decimal" value="' + esc(fv('sH', s.heightCm)) + '"></label><label class="f" for="sM">' + message('settings.baselineMaintenanceKcal') + '<input id="sM" inputmode="numeric" value="' + esc(fv('sM', s.M)) + '"></label><label class="f" for="sW">' + message('settings.referenceWeightKg') + '<input id="sW" inputmode="decimal" value="' + esc(fv('sW', fmtF(s.Wref,1))) + '"></label></div>'
    + '<label class="row" for="sBeep" style="gap:10px"><input type="checkbox" id="sBeep" style="width:22px;min-height:22px" ' + (fv('sBeep', s.beep) ? 'checked' : '') + '> ' + message('settings.soundAndVibrationAfterRest') + '</label>'
    + '<button class="btn" data-act="saveSettings">' + message('settings.save') + '</button>'
    + '<hr style="border:0;border-top:1px solid var(--rule);width:100%">'
    + '<div class="prose"><p><b>' + message('settings.dataLabel') + '</b> ' + (S.mode === 'cloud' ? message('settings.cloudStorageDescription') : message('settings.localStorageDescription')) + '</p><p class="small muted">' + message('settings.version') + ' ' + VER + '</p></div>'
    + '<div class="row"><button class="btn ghost" data-act="export">' + message('settings.exportJsonLabel') + '</button><button class="btn ghost" data-act="importPick">' + message('settings.import') + '</button>' + workoutBackupsButton() + recoveryExportButton() + '</div>'
    + '<button class="btn danger" data-act="wipe1">' + message('settings.deleteAllData') + '</button>'
    + exerciseMediaCredit() + '<button class="btn quiet" data-act="closeSheet">' + message('history.close') + '</button>';
}
function syncSheet(){
  const {message} = window.trainingLocale;
  const st = Store.state(), keys = Object.keys(Store.pend), e = Store.lastErr, ago = t => t ? Math.max(0, Math.round((Date.now() - t)/1000)) + message('sync.ago') : '—';
  const NM = { settings:message('sync.settings'), weights:message('sync.weight'), sessions:message('sync.workout'), body:message('sync.measurement'), inbody:'InBody', health:'Apple Health', exercises:message('sync.exercises') };
  return '<h2>' + message('sync.heading') + '</h2><div class="stats"><div class="stat"><span class="k">' + message('sync.status') + '</span><span class="v" style="font-size:22px">' + esc(st.txt) + '</span><span class="d">' + (S.mode === 'cloud' ? message('sync.response') + ago(Store.lastOk) : S.mode === 'local' ? message('sync.deviceOnly') : message('sync.connection')) + '</span></div><div class="stat"><span class="k">' + message('sync.uploads') + '</span><span class="v">' + keys.length + '</span><span class="d">' + (keys.length ? keys.slice(0, 4).map(k => NM[k.split('/')[0]] || esc(k)).join(', ') + (keys.length > 4 ? '…' : '') : message('sync.sent')) + '</span></div></div>'
    + (e ? '<p class="small muted">' + message('sync.error') + esc(e.code) + ' · ' + esc(e.msg).slice(0, 120) + ' · ' + ago(e.at) + '</p>' : '')
    + '<p class="small muted">' + message('sync.description') + '</p>'
    + '<div class="row"><button class="btn" data-act="syncRetry">' + message('sync.retry') + '</button><button class="btn ghost" data-act="diagShow">' + message('sync.diagnostics') + '</button>' + recoveryExportButton() + '<button class="btn quiet" data-act="closeSheet">' + message('history.close') + '</button></div>';
}
function workoutExerciseName(exercise){
  return exercise.displayName || exerciseDetailName(exercise.ex);
}
function exerciseOrderSheet(d){
  return '<h2>Վարժությունների հերթը</h2><div class="exercise-order-list">'
    + d.exercises.map((exercise, index) => '<div class="exercise-order-row"><span class="exercise-identity">' + exerciseThumbnail(exercise.ex) + '<span class="exercise-name"><b class="num">'
      + blockLabel(d,index) + '</b> <span translate="no">' + esc(workoutExerciseName(exercise))
      + '</span></span></span><button class="btn sm ghost" data-act="moveExerciseOpen" data-ei="' + index
      + '" aria-label="Տեղափոխել · ' + esc(workoutExerciseName(exercise)) + '">Տեղափոխել</button></div>').join('')
    + '</div><button class="btn ghost" data-act="addExOpen">Ավելացնել վարժություն</button>'
    + '<button class="btn quiet" data-act="closeSheet">Փակել</button>';
}
function exercisePositions(d, moving = -1){
  const after = sessBlocks(d).map(block => block.members.filter(index => index !== moving)).filter(members => members.length);
  return '<option value="-1">Մարզման սկզբում</option>' + after.map(members => '<option value="'
    + members.at(-1) + '" data-exercises="' + members.join(',') + '">Հետո՝ ' + members.map(index => esc(workoutExerciseName(d.exercises[index]))).join(' + ')
    + '</option>').join('');
}
function exercisePositionField(d, moving = -1){
  return '<label class="f">Դիրքը մարզման մեջ<span class="exercise-position-field">'
    + '<select name="exercisePosition" aria-label="Դիրքը մարզման մեջ">' + exercisePositions(d,moving) + '</select>'
    + '<span class="exercise-position-images" aria-hidden="true"></span></span></label>';
}

function updatePositionImages(field,draft){
  const members = field.selectedOptions[0]?.dataset.exercises;
  field.nextElementSibling.innerHTML = members && draft
    ? members.split(',').map(index => exerciseThumbnail(draft.exercises[index].ex)).join('') : '';
}
function exerciseMenu(ei){
  const d = S.draft, e = d.exercises[ei], id = esc(e.ex);
  return '<h2>' + exerciseIdentity(e.ex,workoutExerciseName(e)) + '</h2><div class="exercise-options">'
    + '<button class="btn ghost" data-act="swapSearch" data-ei="' + ei + '">Փոխարինել վարժությունը</button>'
    + '<button class="btn ghost" data-act="moveExerciseOpen" data-ei="' + ei + '">Տեղափոխել</button>'
    + '<button class="btn ghost" data-act="renameExerciseOpen" data-ei="' + ei + '">Վերանվանել</button></div>'
    + '<details><summary>Քաշի կարգավորումներ</summary><div class="exercise-options">'
    + '<label class="f" for="incIn">Քաշի քայլը, կգ<input id="incIn" inputmode="decimal" value="'
    + esc(fmt(incOf(e.ex,S.settings),2)) + '"></label><button class="btn ghost" data-act="saveInc" data-id="' + id + '">Պահել քայլը</button>'
    + (barOf(e.ex,S.settings) != null ? '<label class="f" for="barIn">Ձողի քաշը, կգ<input id="barIn" inputmode="decimal" value="'
      + esc(fmt(barOf(e.ex,S.settings),2)) + '"></label><button class="btn ghost" data-act="saveBar" data-id="' + id + '">Պահել ձողի քաշը</button>' : '')
    + '</div></details><button class="btn quiet" data-act="closeSheet">Փակել</button>';
}
const EXERCISE_SEARCH_ALIASES = {
  flat_db:'dumbbell bench chest press', incline_db:'incline dumbbell bench chest press',
  incline_machine:'inclined bench press incline machine chest press leverage plate loaded upper chest', cable_fly:'cable crossover chest fly',
  pec_deck:'machine chest fly butterfly', rdl:'barbell rdl', db_rdl:'dumbbell rdl',
  plank:'forearm plank', calf:'calf raise machine', hack_squat:'hack squat sled',
};
function exerciseSearchKey(value){
  return exerciseNameKey(value).replace(/\bdb\b/g,'dumbbell').replace(/\bbb\b/g,'barbell');
}
function workoutExerciseCatalogue(d, exercise){
  const preferred = exercise ? [exercise.slot, ...(ALTS[exercise.slot] || [])] : [];
  const ids = new Set([...Object.keys(EX),...Object.keys(S.exercises)]);
  for (const session of [...doneSessions(S.sessions),d]) {
    for (const entry of session.exercises || []) {
      const key = exerciseNameKey(entry.ex);
      if (key) ids.add(EXERCISE_CATALOGUE.get(key) ?? entry.ex);
    }
  }
  return [...ids].map(id => {
    const name = exerciseDetailName(id);
    const aliases = d.exercises
      .filter(entry => entry.displayName && (EXERCISE_CATALOGUE.get(exerciseNameKey(entry.ex)) ?? entry.ex) === id)
      .map(entry => entry.displayName);
    return {id,name,muscles:exerciseMuscles(id),preferred:preferred.includes(id),
      search:exerciseSearchKey([...exerciseSearchTerms(id),EXERCISE_SEARCH_ALIASES[id],...aliases].join(' '))};
  }).sort((a,b) => Number(b.preferred) - Number(a.preferred) || a.name.localeCompare(b.name));
}
let exercisePicker = null;
function openExercisePicker(button, replacing){
  const d = S.draft, index = replacing ? +button.dataset.ei : -1, e = d.exercises[index];
  const hasDone = e?.sets.some(set => set.done);
  const canSaveDefault = e && !e.added && d.status === 'active' && Object.hasOwn(EX,e.slot);
  exercisePicker = {draft:d,exercise:e,muscle:null,items:workoutExerciseCatalogue(d,e)};
  const female = /^(կին|female|woman)$/i.test(personalPlan?.answers?.sex || '');
  openSheet('<h2>' + (e ? esc(window.trainingLocale.message('picker.replace')) : esc(window.trainingLocale.message('picker.add'))) + '</h2>'
    + (hasDone ? '<p class="small muted">' + esc(window.trainingLocale.message('picker.keepCompleted')) + '</p>' : '')
    + (!e ? exercisePositionField(d) : '')
    + (canSaveDefault ? '<label class="row"><input type="checkbox" name="saveExerciseDefault" style="width:22px;min-height:22px"> ' + esc(window.trainingLocale.message('picker.saveDefault')) + '</label>' : '')
    + '<label class="f">' + esc(window.trainingLocale.message('picker.search')) + '<input type="search" name="exerciseSearch" autocomplete="off" placeholder="' + esc(window.trainingLocale.message('picker.searchHint')) + '"></label>'
    + (!e ? '<div id="exercise-coverage">' + muscleCoveragePanel(muscleCoverage(S.sessions,d),female) + '</div>' : '')
    + '<div class="exercise-picker-list" aria-label="' + esc(window.trainingLocale.message('picker.results')) + '"></div>'
    + '<button class="btn quiet" data-act="closeSheet">' + esc(window.trainingLocale.message('picker.close')) + '</button>');
  const position = $('sheetIn').querySelector('[name="exercisePosition"]');
  if (position) {
    position.value = String(d.exercises.length - 1);
    updatePositionImages(position,d);
  }
  renderExerciseChoices('');
  if (!e) refreshPickerCoverage(true);
}
function refreshPickerCoverage(force = false){
  const el = $('exercise-coverage');
  if (!el || !exercisePicker) return;
  const picker = exercisePicker, now = Date.now();
  if (!force && picker.coverage?.sessions === S.sessions && now < picker.coverage.nextChange) return;
  const coverage = muscleCoverage(S.sessions,picker.draft,now);
  picker.coverage = {sessions:S.sessions,nextChange:coverage.nextChange};
  const female = /^(կին|female|woman)$/i.test(personalPlan?.answers?.sex || '');
  morph(el,muscleCoveragePanel(coverage,female));
  const query = $('sheetIn').querySelector('[name="exerciseSearch"]').value.trim();
  el.firstElementChild.hidden = !!query;
  for (const button of el.querySelectorAll('.muscle-filter'))
    button.setAttribute('aria-pressed',String(button.dataset.muscle === picker.muscle));
  for (const region of el.querySelectorAll('[data-muscle-shape]'))
    region.classList.toggle('selected',region.dataset.muscle === picker.muscle);
  scheduleCoverageRefresh(coverage.nextChange);
}
function renderExerciseChoices(query){
  const list = $('sheetIn').querySelector('.exercise-picker-list');
  if (!list || !exercisePicker) return;
  exercisePicker.items = workoutExerciseCatalogue(exercisePicker.draft,exercisePicker.exercise);
  const words = exerciseSearchKey(query).split(' ').filter(Boolean);
  const current = exercisePicker.exercise?.ex;
  const muscle = exercisePicker.muscle;
  const panel = $('sheetIn').querySelector('.muscle-coverage');
  if (panel) panel.hidden = words.length > 0;
  const matches = exercisePicker.items.filter(item => words.every(word => item.search.includes(word)));
  const items = matches.filter(item => !muscle || item.muscles.includes(muscle));
  const name = customExerciseName(query);
  list.innerHTML = items.map(item => {
    const same = current != null && (EXERCISE_CATALOGUE.get(exerciseNameKey(current)) ?? current) === item.id;
    return '<div class="exercise-picker-row"><button class="opt' + (same ? ' cur' : '')
      + '" data-act="chooseExercise" data-id="' + esc(item.id) + '"' + (same ? ' disabled' : '')
      + '><span class="exercise-identity">' + exerciseThumbnail(item.id) + '<span class="exercise-name"><b translate="no">' + esc(item.name) + '</b>'
      + (item.muscles.length ? '<span>' + item.muscles.map(id => esc(muscleName(id))).join(' · ') + '</span>' : '')
      + (same ? '<span>' + esc(window.trainingLocale.message('picker.current')) + '</span>' : item.preferred ? '<span>' + esc(window.trainingLocale.message('picker.suggested')) + '</span>' : '')
      + '</span></span></button>' + formButton(item.id) + '</div>';
  }).join('') || '<p class="empty" role="status">' + esc(window.trainingLocale.message('picker.empty')) + '</p>'
    + (words.length && matches.length ? '<button class="btn ghost" data-act="clearExerciseFilter">' + esc(window.trainingLocale.message('picker.clearFilter')) + '</button>'
      : name ? '<button class="btn" data-act="createExercise">' + esc(window.trainingLocale.message('picker.create')) + ' <span translate="no">' + esc(name) + '</span></button>' : '');
}

function customExerciseName(value){
  const name = value.trim().replace(/\s+/g,' ');
  return name.length <= 80 && /[\p{L}\p{N}]/u.test(name) ? name : '';
}

function createCustomExercise(){
  if (!exercisePicker || exercisePicker.draft !== S.draft) return;
  const name = customExerciseName($('sheetIn').querySelector('[name="exerciseSearch"]').value);
  if (!name) return;
  const key = exerciseSearchKey(name);
  const existing = workoutExerciseCatalogue(S.draft,exercisePicker.exercise)
    .find(item => exerciseSearchTerms(item.id).slice(0,3).some(term => exerciseSearchKey(term) === key));
  if (existing) {
    exercisePicker.items = [existing,...exercisePicker.items];
    applyExerciseChoice(existing.id);
    return;
  }
  const id = 'custom-' + crypto.randomUUID();
  Store.put('exercises',id,{id,name,form:'',mistakes:''});
  exercisePicker.items = workoutExerciseCatalogue(S.draft,exercisePicker.exercise);
  applyExerciseChoice(id);
}
function applyExerciseChoice(id){
  const picker = exercisePicker, d = S.draft;
  if (!picker || picker.draft !== d || !picker.items.some(item => item.id === id)) return;
  const e = picker.exercise, i = e ? d.exercises.indexOf(e) : -1;
  if (e && (i < 0 || (EXERCISE_CATALOGUE.get(exerciseNameKey(e.ex)) ?? e.ex) === id)) return;
  const completed = e?.sets.filter(set => set.done) || [];
  const sameUnit = e && exInfo(e.ex).unit === exInfo(id).unit;
  const fallback = {id,sets:3,lo:8,hi:12,rir:[1,2],rest:90,why:''};
  const matching = findSlot(id,d.layout);
  const slot = e && sameUnit ? {...slotOf(d,e),why:''} : {...(matching || fallback),id,why:'',g:undefined,drop:false};
  const next = buildEx(slot,id,d);
  next.prescription = holdPrescription(slot,exInfo(id));
  if (Object.hasOwn(S.exercises,id)) next.displayName = S.exercises[id].name;
  next.added = !e || !!e.added || completed.length > 0;
  if (e && $('sheetIn').querySelector('[name="saveExerciseDefault"]')?.checked) {
    const swaps = {...S.settings.swaps};
    if (id === e.slot) delete swaps[e.slot]; else swaps[e.slot] = id;
    Store.put('settings',null,{swaps});
  }
  if (e && !completed.length) {
    next.slot = e.slot;
    if (sameUnit && e.g) next.g = e.g;
    d.exercises[i] = next;
    if (d.ptr?.ei === i) d.ptr = {ei:i,si:0};
  } else {
    const after = e
      ? sessBlocks(d).find(block => block.members.includes(i)).members.at(-1)
      : Number($('sheetIn').querySelector('[name="exercisePosition"]').value);
    if (completed.length) {
      const remaining = e.sets.filter(set => !set.done && !set.drop).length;
      if (remaining) next.sets = next.sets.slice(0,remaining);
      e.sets = completed;
    }
    d.exercises.splice(after+1,0,next);
    if (d.ptr && d.ptr.ei > after) d.ptr.ei++;
    if (e && d.status === 'active') d.ptr = {ei:after+1,si:0};
    if (!e && d.status === 'active' && !countDone(d)) d.ptr = null;
  }
  saveDraft(true);
  closeSheet();
  render();
}
function summarySheet(d){
  const s = d.day === 'adaptive' ? ctx().s : S.settings, prs = sessionPRs(d, S.sessions), ton = tonnage(d), nSets = (d.exercises||[]).reduce((t,e) => t + (e.sets||[]).filter(z => z.done).length, 0);
  const prevSame = doneSessions(S.sessions).filter(x => x.id !== d.id && x.day === d.day && sessKey(x) < sessKey(d)).pop();
  const tonPrev = prevSame ? tonnage(prevSame) : null, mins = sessMinutes(d), em = d.estimatedMinutes || estMinutes(d.day, s, Math.max(1, d.week || 1));
  const wk = weekOf(d.date, s.startDate), wc = weekCount(S.sessions, s.startDate, wk), need = weekNeed(Math.max(1,wk), s), stk = streak(S.sessions, s, today());
  const top = prs[0];
  let h = '<p class="small" role="status" data-completion-status="' + esc(d.id) + '">' + esc(completionStatus(d.id)) + '</p>'
    + '<div class="poster"><span class="tag">' + esc(d.day === 'adaptive' ? workoutHistoryTitle(d) : d.day) + ' · շաբաթ ' + (wk||'—') + ' · ' + dShort(d.date) + '</span>';
  if (top) h += '<div class="pz">Նոր ռեկորդ</div><div class="giant">' + fmt(top.now,1) + '<small> կգ</small></div><div class="sub">' + exerciseIdentity(top.ex) + ' · e1RM ' + sgn(top.pct,1) + '%</div>';
  else h += '<div class="pz">Մարզումն ավարտված է</div><div class="giant">' + ton + '<small> կգ</small></div><div class="sub">ընդհանուր տոննաժ</div>';
  h += '<div class="bar"><span>' + nSets + ' սեթ' + (mins ? ' · ' + mins + ' րոպե' : '') + '</span><span>' + wc + '/' + need + ' այս շաբաթ</span></div></div>';
  if (mins && em) h += '<p class="small muted">Առաջին ✓-ից վերջինը՝ ' + mins + ' րոպե (գնահատականը՝ ≈ ' + Math.max(1, em - 8) + ' առանց տաքացման)։' + (mins > em + 5 ? ' Տարբերությունը սովորաբար երկար հանգիստն է. ժամաչափը հուշում է ճիշտ պահը։' : '') + '</p>';
  h += '<div class="stats"><div class="stat"><span class="k">Տոննաժ</span><span class="v">' + ton + ' <small>կգ</small></span><span class="d">' + (tonPrev ? 'նախորդ ' + esc(d.day) + '-ի համեմատ ' + sgn((ton/tonPrev - 1)*100, 0) + '%' : 'առաջին ' + esc(d.day) + ' օրը') + '</span></div><div class="stat"><span class="k">Շարք</span><span class="v">' + stk + ' <small>շաբ.</small></span><span class="d">' + (wc >= need ? 'շաբաթը փակված է' : 'մնաց ' + (need - wc) + ' մարզում') + '</span></div></div>';
  if (prs.length > 1) h += '<div class="card flat"><h3>Մնացած ռեկորդները</h3><div class="list">' + prs.slice(1).map(p => '<div class="li"><div class="main"><div class="t">' + exerciseIdentity(p.ex) + '</div><div class="s">e1RM ' + fmt(p.prev,1) + ' → ' + fmt(p.now,1) + ' կգ</div></div><span class="prchip">' + sgn(p.pct,1) + '%</span></div>').join('') + '</div></div>';
  const ups = [];
  for (const e of d.exercises||[]) { const slot = slotOf(d, e), rx = rxFor(slot, wk + (wk >= 1 ? 0 : 1), s), sg = suggest(e.ex, rx, exerciseWorkoutHistory(e.ex, S.sessions, { id:'next', date:'9999-12-31', startedAt:0 }), s); if (sg.kind === 'up') ups.push(exerciseIdentity(e.ex,workoutExerciseName(e)) + ' → ' + fmt(sg.load,2) + ' կգ'); }
  if (ups.length) h += '<div class="alert good"><b>Հաջորդ անգամ քաշը բարձրանում է</b><p>' + ups.join('<br>') + '</p></div>';
  if (!top && !prs.length) h += '<p class="small muted">Ռեկորդ չկա, և դա նորմալ է։ Դեֆիցիտում նպատակը ուժը պահելն է, ոչ ամեն անգամ աճը։</p>';
  return h + '<button class="btn ghost block" data-act="exportWorkout" data-id="' + esc(d.id) + '">Արտահանել այս մարզումը</button>'
    + '<button class="btn block" data-act="closeSheet">Լավ</button>';
}
function confirmSheet(title, text, act, label, extra){ return '<h2>' + title + '</h2><p>' + text + '</p><div class="row"><button class="btn ghost" data-act="closeSheet">Ոչ</button><button class="btn ' + (/wipe|del|discard/.test(act) ? 'danger' : 'brass') + '" data-act="' + act + '"' + (extra||'') + '>' + label + '</button></div>'; }

