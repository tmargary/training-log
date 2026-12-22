function routineExercises(day, settings, week){
  const {message} = window.trainingLocale;
  const rows = [], notes = [];
  for (const block of planBlocks(day, settings)) {
    const grouped = block.members.length > 1;
    block.members.forEach((slot, index) => {
      const id = effId(slot.id, settings), info = exInfo(id);
      const rx = rxFor(holdPrescription(slot,info),week,settings);
      const label = block.letter + (grouped ? index + 1 : '');
      const range = rx.lo === rx.hi ? rx.lo : rx.lo + '–' + rx.hi;
      const unit = workoutTargetUnit(info);
      const effort = rx.rlo == null ? '' : ' · RIR ' + (rx.rlo === rx.rhi ? rx.rlo : rx.rlo + '–' + rx.rhi);
      const transition = grouped && index < block.members.length - 1;
      const rest = transition ? message('library.transition',{time:workoutClock(block.meta.go)}) : message('workout.prescribedRest',{time:workoutClock(grouped ? block.meta.rest : rx.rest)});
      const method = [
        grouped && index === 0 ? message(({single:'library.group.single',superset:'library.group.superset',triset:'library.group.triset',giant:'library.group.giant'})[block.meta.t]) : '',
        rx.drop ? message('workout.dropSet') : '',
        grouped && slot.ser ? message('workout.sameMuscle') : '',
      ].filter(Boolean);
      rows.push(exercisePreviewRow(id,label,rx.sets + ' × ' + range + unit + effort + ' · ' + rest,method));
      const alternatives = (ALTS[slot.id] || []).filter(alternative => alternative !== id);
      if (slot.why || id !== slot.id || alternatives.length) {
        notes.push('<li><b translate="no">' + esc(exerciseDetailName(id)) + '</b>'
          + (id !== slot.id ? '<p>' + esc(message('library.replaces')) + ' ' + exerciseIdentity(slot.id) + '</p>' : '')
          + (slot.why ? '<p>' + esc(slot.why) + '</p>' : '')
          + (alternatives.length ? '<p>' + esc(message('library.alternatives')) + '</p><div class="routine-alternatives">'
            + alternatives.map(alternative => exerciseNameButton(alternative)).join('') + '</div>' : '') + '</li>');
      }
    });
  }
  return '<ol class="exercise-preview-list">' + rows.join('') + '</ol>'
    + (notes.length ? '<details class="routine-notes"><summary>' + esc(message('library.notes')) + '</summary><ul>' + notes.join('') + '</ul></details>' : '');
}

function viewLibrary(c){
  if (currentPane() !== 'routines') return exerciseLibraryPage();
  if (!personalPlan) return profileGate();
  const {message} = window.trainingLocale;
  const layout = layoutOf(c.s), week = Math.max(1,c.wk);
  const unfinished = S.draft || (S.remoteDraft && S.sessions[S.remoteDraft]);
  return '<div class="page"><section class="routine-program" aria-label="' + esc(message('nav.routines')) + '">'
    + workoutRoutineIds(layout).map(day => {
      const minutes = Math.ceil(estMinutes(day,c.s,week) * 1.4);
      return '<details class="routine-detail" data-k="routine-' + esc(day) + '"><summary>'
        + '<span>' + esc(workoutRoutineName(day,layout)) + '</span>'
        + '<small>≈ ' + esc(message('workout.minutes',{minutes})) + '</small></summary>'
        + '<div class="routine-start"><button type="button" class="btn block" data-act="startDay" data-day="' + esc(day)
        + '" data-date="' + esc(c.t) + '">' + esc(message(unfinished ? 'library.resume' : 'library.start')) + '</button></div>'
        + routineExercises(layout[day],c.s,week) + '</details>';
    }).join('') + '</section></div>';
}
