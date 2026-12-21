/* ---------- sheets ---------- */
let sheetOpener;
function openSheet(html, trigger){
  const sheet = $('sheet');
  const panel = $('sheetIn').parentElement;
  const active = document.activeElement;
  if (sheet.hidden) {
    sheetOpener = trigger || active;
    sheet.toggleAttribute('data-instant', !!sheetOpener?.matches(':focus-visible'));
  }
  resetSheetDrag();
  $('sheetIn').innerHTML = '<div class="grab" data-gesture="dismiss" aria-hidden="true"></div>' + html;
  const heading = panel.querySelector('h2,h3');
  if (heading && !heading.id) heading.id = 'sheet-heading';
  if (heading) panel.setAttribute('aria-labelledby',heading.id);
  else panel.removeAttribute('aria-labelledby');
  document.querySelector('.app-shell').inert = true;
  sheet.hidden = false;
  panel.scrollTop = 0;
  panel.focus({preventScroll:true});
}
function languageSettings(){
  const {message} = window.trainingLocale;
  return '<div class="settings-list" role="group" aria-label="' + esc(message('settings.language')) + '">'
    + [['hy','Հայերեն'],['en','English']].map(([value,label]) =>
      '<button class="settings-option" type="button" lang="'+value+'" translate="no" data-act="setLanguage" data-language="'+value
      +'" aria-pressed="'+(document.documentElement.lang===value)+'"><span>'+label+'</span>'
      + (document.documentElement.lang===value ? workoutIcon('check') : '') + '</button>').join('') + '</div>';
}
function translationTableSheet(){
  const {message} = window.trainingLocale;
  return settingsHeader('settings.translationTable','advanced')
    + '<label class="f">' + message('settings.searchTranslations') + '<input type="search" name="translationSearch" autocomplete="off"></label>'
    + '<div class="translation-table"><table><thead><tr><th scope="col">' + message('settings.armenian') + '</th><th scope="col">' + message('settings.english') + '</th></tr></thead>'
    + '<tbody id="translationRows"></tbody></table></div><p id="translationEmpty" role="status" hidden>' + message('settings.noTranslationsFound') + '</p>';
}
function renderTranslationRows(query){
  const term = query.trim().toLocaleLowerCase();
  const entries = window.trainingLocale.entries.filter(row => row.some(text => text.toLocaleLowerCase().includes(term)));
  $('translationRows').innerHTML = entries.map(([hy,en]) =>
    '<tr><td lang="hy" translate="no">' + esc(hy) + '</td><td lang="en" translate="no">' + esc(en) + '</td></tr>').join('');
  $('translationEmpty').hidden = entries.length > 0;
}
function workoutBackupsSheet(){
  const {message} = window.trainingLocale;
  return settingsHeader('settings.workoutBackups','data') + '<div class="list">'
    + [...completions.values()].sort((a,b) => b.savedAt - a.savedAt).map(({workout}) =>
      '<div class="li"><div class="main"><b>' + esc(workoutHistoryTitle(workout)) + '</b>'
      + '<p class="small muted">' + esc(workoutHistoryDate(workout.date)) + '</p><p class="small" data-completion-status="'
      + esc(workout.id) + '">' + esc(completionStatus(workout.id)) + '</p></div>'
      + '<button class="btn sm ghost" data-act="exportWorkout" data-id="' + esc(workout.id) + '">' + message('settings.exportThisWorkout') + '</button></div>'
    ).join('') + '</div>';
}
function settingsHeader(title,parent,page){
  const {message} = window.trainingLocale;
  return '<header class="settings-header"' + (page ? ' data-settings-page="' + page + '"' : '') + '>'
    + (parent ? '<button type="button" class="settings-icon-button" data-act="settingsPage" data-page="' + parent
      + '" aria-label="' + esc(message('settings.back')) + '">' + workoutIcon('chevronLeft') + '</button>' : '')
    + '<h2>' + esc(message(title)) + '</h2>'
    + '<button type="button" class="settings-icon-button" data-act="closeSheet" aria-label="'
    + esc(message('history.close')) + '">' + workoutIcon('close') + '</button></header>';
}

function settingsOption(action,label,{page,icon,detail,destructive} = {}){
  const {message} = window.trainingLocale;
  return '<button type="button" class="settings-option' + (destructive ? ' destructive' : '') + '" data-act="' + action + '"'
    + (page ? ' data-page="' + page + '"' : '') + '>'
    + (icon ? '<span class="settings-option-icon">' + workoutIcon(icon) + '</span>' : '')
    + '<span class="settings-option-copy"><span>' + esc(message(label)) + '</span>'
    + (detail ? '<small>' + esc(detail) + '</small>' : '') + '</span>'
    + (page ? workoutIcon('chevronRight') : '') + '</button>';
}

function settingsProgram(){
  const {message} = window.trainingLocale;
  const s = S.settings;
  if (personalPlan) {
    return '<div class="settings-list">' + settingsOption('editIntake','settings.myAnswers',{icon:'edit'}) + '</div>';
  }
  return '<div><span class="small muted">' + message('settings.setFormatForNewWorkouts') + '</span><div class="seg" role="group"><button data-act="setGrouping" data-v="1" aria-pressed="' + (s.grouping !== false) + '">' + message('settings.supersetsAndDropSets') + '</button><button data-act="setGrouping" data-v="0" aria-pressed="' + (s.grouping === false) + '">' + message('settings.straightSets') + '</button></div><p class="small muted">' + message('settings.exerciseHistoryCarriesOverWhenYou') + '</p></div>'
    + '<div class="fields"><label class="f" for="sStart">' + message('settings.programStart') + dateField('sStart',fv('sStart', s.startDate)) + '</label><label class="f" for="sBed">' + message('settings.bedtime') + '<input type="time" id="sBed" value="' + esc(fv('sBed', s.bedtime)) + '"></label><label class="f" for="sH">' + message('settings.heightCm') + '<input id="sH" inputmode="decimal" value="' + esc(fv('sH', s.heightCm)) + '"></label><label class="f" for="sM">' + message('settings.baselineMaintenanceKcal') + '<input id="sM" inputmode="numeric" value="' + esc(fv('sM', s.M)) + '"></label><label class="f" for="sW">' + message('settings.referenceWeightKg') + '<input id="sW" inputmode="decimal" value="' + esc(fv('sW', fmtF(s.Wref,1))) + '"></label></div>'
    + '<button class="btn" data-act="saveSettings">' + message('settings.save') + '</button>';
}

function settingsSheet(page = 'home'){
  const {message} = window.trainingLocale;
  const link = (page,label,icon,detail) => settingsOption('settingsPage',label,{page,icon,detail});
  const list = (items) => '<div class="settings-list">' + items.join('') + '</div>';
  const timerEnabled = S.settings.beep !== false;
  switch (page) {
    case 'language':
      return settingsHeader('settings.language','home','language') + languageSettings();
    case 'program':
      return settingsHeader('settings.trainingProgram','home','program') + settingsProgram();
    case 'timer':
      return settingsHeader('settings.timerAlerts','home','timer') + list([
        '<label class="settings-option settings-toggle"><span class="settings-option-copy"><span>'
          + esc(message('settings.timerAlertsEnabled')) + '</span></span><input type="checkbox" role="switch" id="personalBeep"'
          + (timerEnabled ? ' checked' : '') + '></label>',
        settingsOption('timerAlertTest','settings.testTimerAlert',{icon:'play'})
      ]);
    case 'data':
      return settingsHeader('settings.dataBackups','home','data') + list([
        settingsOption('export','settings.exportJson',{icon:'download'}),
        settingsOption('importPick','settings.importJson',{icon:'upload'}),
        ...(personalPlan ? [settingsOption('importHistory','settings.importedWorkouts',{icon:'restore'})] : []),
        ...(completions.size ? [settingsOption('workoutBackups','settings.workoutBackups',{icon:'archive'})] : [])
      ]) + '<h3 class="settings-subheading">' + esc(message('settings.syncRecovery')) + '</h3>' + list([
        settingsOption('syncInfo','sync.heading',{icon:'cloud'}),
        settingsOption('recoveryExport','settings.downloadRecoveryBundle',{icon:'restore'})
      ]);
    case 'advanced':
      return settingsHeader('settings.advanced','home','advanced') + list([
        settingsOption('translationTable','settings.translationTable',{icon:'language'})
      ]) + '<p class="small muted">' + esc(message('settings.version') + ' ' + VER) + '</p>' + exerciseMediaCredit()
        + (personalPlan ? '' : list([settingsOption('wipe1','settings.deleteAllData',{icon:'trash',destructive:true})]));
    default:
      return settingsHeader('settings.settings') + list([
        link('program','settings.trainingProgram','note',message(personalPlan ? 'settings.myAnswers' : 'settings.programStart')),
        link('timer','settings.timerAlerts','timer',message(timerEnabled ? 'settings.enabled' : 'settings.disabled')),
        link('language','settings.language','language',message(document.documentElement.lang === 'en' ? 'settings.english' : 'settings.armenian'))
      ]) + list([
        link('data','settings.dataBackups','archive',message('settings.backupTools')),
        link('advanced','settings.advanced','more')
      ]);
  }
}
const SYNC_PRESENTATION = {
  saved:['check','sync.summary.saved','sync.detail.saved'],
  connecting:['cloud','sync.summary.connecting','sync.detail.connecting'],
  device:['device','sync.summary.device','sync.detail.device'],
  offline:['cloud','sync.summary.offline','sync.detail.offline'],
  saving:['restore','sync.summary.saving','sync.detail.saving'],
  pending:['timer','sync.summary.pending','sync.detail.pending'],
  conflict:['alert','sync.summary.conflict','sync.detail.conflict']
};
function syncCurrent({kind,count}){
  const {message} = window.trainingLocale;
  const [icon,title,description] = SYNC_PRESENTATION[kind];
  const canRetry = ['device','offline','pending'].includes(kind) && navigator.onLine !== false;
  const waiting = count > 0
    ? '<span class="sync-queue">' + esc(message(count === 1 ? 'sync.queueOne' : 'sync.queueMany',{count})) + '</span>'
    : '';
  return '<div class="sync-summary" data-status="' + kind + '" role="status" tabindex="-1">'
    + '<div class="sync-symbol">' + workoutIcon(icon) + '</div>'
    + '<div class="sync-copy"><strong>' + esc(message(title)) + '</strong>'
    + '<p>' + esc(message(kind === 'device' && Store.lastErr?.code === 'local_storage' ? 'sync.detail.deviceError' : description)) + '</p>'
    + waiting + '</div></div>'
    + (canRetry ? '<button type="button" class="btn ghost block" data-act="syncRetry">' + esc(message('sync.retry')) + '</button>' : '');
}
function syncSheet(fromSettings = false){
  const {message} = window.trainingLocale;
  const page = fromSettings ? 'settingsSync' : 'sync';
  return settingsHeader('sync.heading',fromSettings ? 'data' : null)
    + '<div class="sync-current" id="syncCurrent">' + syncCurrent(Store.state()) + '</div>'
    + '<h3 class="settings-subheading">' + esc(message('sync.troubleshooting')) + '</h3>'
    + '<div class="settings-list">'
    + settingsOption('recoveryExport','settings.downloadRecoveryBundle',{icon:'download',page})
    + settingsOption('diagShow','sync.diagnostics',{icon:'note',page}) + '</div>';
}
function workoutExerciseName(exercise){
  return exercise.displayName || exerciseDetailName(exercise.ex);
}
function exercisePositions(d, moving = -1){
  const after = workoutBlocks(d,S.settings).map(block => block.members.filter(index => index !== moving)).filter(members => members.length);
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
function exerciseRestSheet(exercise,ei,seconds,grouped){
  const {message} = window.trainingLocale;
  const presets = [60,90,120,150,180];
  const step = (delta,icon,label) => '<button type="button" class="btn ghost" data-act="exerciseRestChange" data-step="'
    + delta + '" aria-label="' + esc(message(label)) + '"' + ((delta < 0 ? seconds === 15 : seconds === 600) ? ' disabled' : '')
    + '>' + workoutIcon(icon) + '</button>';
  return '<h2>' + esc(message('timer.configureRest')) + '</h2><p class="muted">'
    + esc(grouped ? message('timer.groupRest') : workoutExerciseName(exercise)) + '</p>'
    + '<div class="rest-duration-stepper">' + step(-15,'minus','timer.minusFifteen')
    + '<output id="restDuration" data-seconds="' + seconds + '" aria-label="' + esc(message('timer.configureRest'))
    + '">' + workoutClock(seconds) + '</output>' + step(15,'plus','timer.plusFifteen') + '</div>'
    + '<div class="rest-duration-presets">' + presets.map(time => '<button type="button" class="btn ghost" data-act="exerciseRestChange" data-seconds="'
      + time + '" aria-pressed="' + (seconds === time) + '">' + workoutClock(time) + '</button>').join('') + '</div>'
    + '<button type="button" class="btn block" data-act="exerciseRestSave" data-ei="' + ei + '">' + esc(message('workout.orderDone')) + '</button>'
    + '<button type="button" class="btn quiet block" data-act="exerciseRestSave" data-ei="' + ei + '" data-start'
    + (S.timer?.hold ? ' disabled' : '') + '>' + esc(message('timer.startRest')) + '</button>';
}
function exerciseMenu(ei){
  const {message} = window.trainingLocale;
  const d = S.draft, e = d.exercises[ei], id = esc(e.ex);
  const regular = e.sets.filter(set => !set.drop);
  const drop = e.sets.find(set => set.drop);
  const hold = S.timer?.hold;
  const last = regular.at(-1);
  const less = suggestsLess(S.settings,e.ex);
  const option = (action, label, icon, disabled = false, destructive = false) =>
    '<button type="button" class="exercise-option' + (destructive ? ' destructive' : '') + '" data-act="' + action + '" data-ei="' + ei
    + '"' + (disabled ? ' disabled' : '') + '>' + workoutIcon(icon) + esc(message(label)) + '</button>';
  return '<h2>' + exerciseIdentity(e.ex,workoutExerciseName(e)) + '</h2><div class="exercise-option-list">'
    + option('addSet','workout.menuAddSet','plus')
    + option('delSet','workout.menuRemoveSet','minus',!canRemoveWorkoutSet(last,hold))
    + (drop || !exInfo(e.ex).noE1 ? option('dropToggle',drop ? 'workout.menuRemoveDrop' : 'workout.menuAddDrop',
      drop ? 'minus' : 'plus',drop && !canRemoveWorkoutSet(drop,hold)) : '')
    + '</div><div class="exercise-option-list">'
    + option('moveExerciseOpen','workout.orderTitle','reorder')
    + option('swapSearch','picker.replace','swap')
    + option('renameExerciseOpen','workout.menuRename','edit')
    + option('toggleSuggestLess',less ? 'workout.restoreSuggestions' : 'workout.suggestLess',less ? 'restore' : 'down') + '</div>'
    + '<details><summary>Քաշի կարգավորումներ</summary><div class="exercise-options">'
    + '<label class="f" for="incIn">Քաշի քայլը, կգ<input id="incIn" inputmode="decimal" value="'
    + esc(fmt(incOf(e.ex,S.settings),2)) + '"></label><button class="btn ghost" data-act="saveInc" data-id="' + id + '">Պահել քայլը</button>'
    + (barOf(e.ex,S.settings) != null ? '<label class="f" for="barIn">Ձողի քաշը, կգ<input id="barIn" inputmode="decimal" value="'
      + esc(fmt(barOf(e.ex,S.settings),2)) + '"></label><button class="btn ghost" data-act="saveBar" data-id="' + id + '">Պահել ձողի քաշը</button>' : '')
      + '</div></details><div class="exercise-option-list">'
      + option('delExerciseOpen','workout.menuRemoveExercise','trash',false,true)
      + '</div><button class="btn quiet" data-act="closeSheet">Փակել</button>';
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
function workoutExerciseCatalogue(d, exercise, includeRepDb = false){
  const preferred = exercise ? [exercise.slot, ...(ALTS[exercise.slot] || [])] : [];
  const known = new Set();
  const aliasesById = new Map();
  for (const session of [...doneSessions(S.sessions),d]) {
    for (const entry of session.exercises || []) {
      if (!exerciseNameKey(entry.ex)) continue;
      const visual = exerciseVisualId(entry.ex);
      const id = sharedExerciseId(entry.ex) ?? (Object.hasOwn(S.exercises,entry.ex) ? entry.ex
        : repDbExercise(visual) || visual === 'db_pullover' ? visual
          : EXERCISE_CATALOGUE.get(exerciseNameKey(entry.ex)) ?? entry.ex);
      known.add(id);
      if (!aliasesById.has(id)) aliasesById.set(id,new Set());
      if (entry.ex !== id) aliasesById.get(id).add(entry.ex);
      if (entry.displayName) aliasesById.get(id).add(entry.displayName);
    }
  }
  return exerciseListIds(includeRepDb,known).map(id => {
    const name = exerciseDetailName(id);
    const aliases = aliasesById.get(id) || [];
    return {id,name,muscles:exerciseMuscles(id),preferred:preferred.includes(id),familiar:known.has(id) || Object.hasOwn(EX,id) || Object.hasOwn(S.exercises,id),
      search:exerciseSearchKey([...exerciseSearchTerms(id),EXERCISE_SEARCH_ALIASES[id],...aliases].join(' '))};
  }).sort((a,b) => Number(b.preferred) - Number(a.preferred) || Number(b.familiar) - Number(a.familiar) || a.name.localeCompare(b.name));
}
let exercisePicker = null;
function openExercisePicker(button, replacing){
  const d = S.draft, index = replacing ? +button.dataset.ei : -1, e = d.exercises[index];
  const hasDone = e?.sets.some(set => set.done);
  const canSaveDefault = e && !e.added && d.status === 'active' && Object.hasOwn(EX,e.slot);
  exercisePicker = {draft:d,exercise:e,muscle:null,items:workoutExerciseCatalogue(d,e)};
  openSheet('<h2>' + (e ? esc(window.trainingLocale.message('picker.replace')) : esc(window.trainingLocale.message('picker.add'))) + '</h2>'
    + (hasDone ? '<p class="small muted">' + esc(window.trainingLocale.message('picker.keepCompleted')) + '</p>' : '')
    + (!e ? exercisePositionField(d) : '')
    + (canSaveDefault ? '<label class="row"><input type="checkbox" name="saveExerciseDefault" style="width:22px;min-height:22px"> ' + esc(window.trainingLocale.message('picker.saveDefault')) + '</label>' : '')
    + '<label class="f">' + esc(window.trainingLocale.message('picker.search')) + '<input type="search" name="exerciseSearch" autocomplete="off" placeholder="' + esc(window.trainingLocale.message('picker.searchHint')) + '"></label>'
    + (!e ? '<div id="exercise-coverage"></div>' : '')
    + '<div class="exercise-picker-list" aria-label="' + esc(window.trainingLocale.message('picker.results')) + '"></div>'
    + '<button class="btn quiet" data-act="closeSheet">' + esc(window.trainingLocale.message('picker.close')) + '</button>',button);
  const position = $('sheetIn').querySelector('[name="exercisePosition"]');
  if (position) {
    position.value = String(d.exercises.length - 1);
    updatePositionImages(position,d);
  }
  renderExerciseChoices('');
  if (!e) refreshPickerCoverage();
}
function refreshPickerCoverage(){
  const el = $('exercise-coverage');
  if (!el || !exercisePicker) return;
  const picker = exercisePicker;
  const coverage = muscleCoverage(S.sessions,picker.draft);
  picker.coverage = true;
  const female = /^(կին|female|woman)$/i.test(personalPlan?.answers?.sex || '');
  morph(el,muscleCoveragePanel(coverage,female,picker.draft.status === 'active' ? picker.draft.id : null));
  const query = $('sheetIn').querySelector('[name="exerciseSearch"]').value.trim();
  el.firstElementChild.hidden = !!exerciseSearchKey(query);
  for (const button of el.querySelectorAll('.coverage-row'))
    button.setAttribute('aria-pressed',String(button.dataset.muscle === picker.muscle));
  for (const region of el.querySelectorAll('[data-muscle-shape]'))
    region.classList.toggle('selected',region.dataset.muscle === picker.muscle);
  scheduleCoverageRefresh(coverage.nextChange);
}
function renderExerciseChoices(query){
  const list = $('sheetIn').querySelector('.exercise-picker-list');
  if (!list || !exercisePicker) return;
  const words = exerciseSearchKey(query).split(' ').filter(Boolean);
  exercisePicker.items = workoutExerciseCatalogue(exercisePicker.draft,exercisePicker.exercise,words.length > 0);
  const current = exercisePicker.exercise?.ex;
  const muscle = exercisePicker.muscle;
  const panel = $('sheetIn').querySelector('.muscle-coverage');
  if (panel) panel.hidden = words.length > 0;
  const matches = exercisePicker.items.filter(item => words.every(word => item.search.includes(word)));
  const primary = current ? exerciseMuscles(current) : [];
  const currentId = current != null ? canonicalMuscleExerciseId(current) : null;
  const sameGroup = item => item.muscles.some(id => primary.includes(id));
  const recent = current != null ? recentExerciseHistory(S.sessions,exercisePicker.draft).ids : null;
  const suggested = item => item.familiar && sameGroup(item) && !recent?.has(exerciseNameKey(canonicalMuscleExerciseId(item.id)));
  const items = matches.filter(item => {
    if (current != null) return canonicalMuscleExerciseId(item.id) !== currentId && (words.length > 0 || suggested(item));
    return !muscle || item.muscles.includes(muscle);
  });
  if (current != null) {
    const suggestionRank = item => suggested(item) ? (suggestsLess(S.settings,item.id) ? 1 : 2) : 0;
    items.sort((a,b) => suggestionRank(b)-suggestionRank(a));
  }
  const name = customExerciseName(query);
  const visible = words.length ? items.slice(0,EXERCISE_SEARCH_LIMIT) : items;
  list.innerHTML = visible.map(item => {
    return '<div class="exercise-picker-row"><button class="opt" data-act="chooseExercise" data-id="' + esc(item.id) + '"'
      + '><span class="exercise-identity">' + exerciseThumbnail(item.id) + '<span class="exercise-name"><b translate="no">' + esc(item.name) + '</b>'
      + (item.muscles.length ? '<span>' + item.muscles.map(id => esc(muscleName(id))).join(' · ') + '</span>' : '')
      + ((current != null ? suggested(item) : item.preferred) ? '<span>' + esc(window.trainingLocale.message('picker.suggested')) + '</span>' : '')
      + '</span></span></button>' + formButton(item.id) + '</div>';
  }).join('') + (visible.length < items.length ? '<p class="small muted">'
    + esc(window.trainingLocale.message('picker.moreMatches',{shown:visible.length,total:items.length})) + '</p>' : '')
    || '<p class="empty" role="status">' + esc(window.trainingLocale.message(current != null && !words.length ? 'picker.searchReplacement' : 'picker.empty')) + '</p>'
    + (muscle && words.length && matches.length ? '<button class="btn ghost" data-act="clearExerciseFilter">' + esc(window.trainingLocale.message('picker.clearFilter')) + '</button>'
      : name && !matches.length ? '<button class="btn" data-act="createExercise">' + esc(window.trainingLocale.message('picker.create')) + ' <span translate="no">' + esc(name) + '</span></button>' : '');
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
  const existing = workoutExerciseCatalogue(S.draft,exercisePicker.exercise,true)
    .find(item => item.id === exerciseVisualId(name)
      || exerciseSearchTerms(item.id).slice(0,3).some(term => exerciseSearchKey(term) === key));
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
  const slot = e && sameUnit ? {...slotOf(d,e,S.settings),why:''} : {...(matching || fallback),id,why:'',g:undefined,drop:false};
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
      ? workoutBlocks(d,S.settings).find(block => block.members.includes(i)).members.at(-1)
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
  h += workoutMuscleMap([d]) + '<div class="import-history">' + completedSessionDetails(d) + '</div>';
  if (!top && !prs.length) h += '<p class="small muted">Ռեկորդ չկա, և դա նորմալ է։ Դեֆիցիտում նպատակը ուժը պահելն է, ոչ ամեն անգամ աճը։</p>';
  return h + '<button class="btn ghost block" data-act="exportWorkout" data-id="' + esc(d.id) + '">Արտահանել այս մարզումը</button>'
    + '<button class="btn block" data-act="closeSheet">Լավ</button>';
}
function confirmSheet(title, text, act, label, extra){ return '<h2>' + title + '</h2><p>' + text + '</p><div class="row"><button class="btn ghost" data-act="closeSheet">Ոչ</button><button class="btn ' + (/wipe|del|discard/.test(act) ? 'danger' : 'brass') + '" data-act="' + act + '"' + (extra||'') + '>' + label + '</button></div>'; }

