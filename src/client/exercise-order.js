let exerciseOrderEditor = null;
let exerciseOrderDrag = null;
let exerciseOrderIgnoreClick = false;

function orderRemovalAllowed(draft, exercise){
  const hold = S.timer?.hold;
  return exercise && !exercise.sets.some(set => set.done) && !(hold?.draft === draft && hold.exercise === exercise);
}

function orderDestination(rows, from, to){
  const group = rows[to]?.group;
  if (!group || from === to) return to;
  const direction = Math.sign(to - from);
  while (rows[to + direction]?.group === group) to += direction;
  return to;
}

function moveOrderRow(rows, from, to){
  if (!rows[from] || !rows[to] || from === to) return false;
  const destination = orderDestination(rows,from,to);
  const [row] = rows.splice(from,1);
  row.group = undefined;
  rows.splice(destination,0,row);
  return true;
}

function openExerciseOrder(button, selected){
  const draft = S.draft;
  if (!draft?.exercises.length) return;
  const original = draft.exercises.slice();
  exerciseOrderEditor = {
    draft,original,button,rows:original.map(exercise => ({exercise,group:exercise.g})),
    controls:original[selected] || null,
  };
  const {message} = window.trainingLocale;
  openSheet('<div class="exercise-order-editor"><header class="exercise-order-heading">'
    + '<h2 id="exercise-order-title">' + esc(message('workout.orderTitle')) + '</h2>'
    + '<button type="button" class="btn quiet" data-act="exerciseOrderCancel">' + esc(message('workout.cancel')) + '</button></header>'
    + '<p class="exercise-order-hint" id="exercise-order-hint">' + esc(message('workout.orderHint')) + '</p>'
    + '<ol class="exercise-order-list" aria-labelledby="exercise-order-title"></ol>'
    + '<footer class="exercise-order-footer"><button type="button" class="btn block" data-act="exerciseOrderDone">'
    + esc(message('workout.orderDone')) + '</button></footer></div>');
  const dialog = $('sheetIn').parentElement;
  dialog.setAttribute('aria-labelledby','exercise-order-title');
  dialog.setAttribute('aria-describedby','exercise-order-hint');
  renderExerciseOrder(exerciseOrderEditor.controls);
  if (!exerciseOrderEditor.controls) dialog.querySelector('[data-act="exerciseOrderCancel"]').focus();
}

function renderExerciseOrder(focusExercise){
  const {draft,rows,controls} = exerciseOrderEditor;
  const {message} = window.trainingLocale;
  const list = $('sheetIn').querySelector('.exercise-order-list');
  const offset = list.scrollTop;
  list.innerHTML = rows.map(({exercise,group},index) => {
    const name = workoutExerciseName(exercise), expanded = exercise === controls;
    const removable = rows.length > 1 && orderRemovalAllowed(draft,exercise);
    const groupLabel = group ? '<small>' + esc(message('workout.orderGroup',{group})) + '</small>' : '';
    const moveButtons = expanded ? '<div class="exercise-order-steps">'
      + [[-1,'workout.orderUp'],[1,'workout.orderDown']].map(([direction,key]) =>
        '<button type="button" class="btn ghost sm" data-act="exerciseOrderMove" data-index="' + index
        + '" data-direction="' + direction + '"' + (rows[index+direction] ? '' : ' disabled')
        + '>' + esc(message(key)) + '</button>').join('') + '</div>' : '';
    const handleLabel = esc(message('workout.orderMove',{exercise:name}));
    const removeLabel = esc(message('workout.orderRemove',{exercise:name}));
    return '<li class="exercise-order-row" data-order-index="' + index + '">'
      + '<button type="button" class="exercise-order-remove" data-act="exerciseOrderRemove" data-index="' + index
      + '" aria-label="' + removeLabel + '"' + (removable ? '' : ' disabled') + '><span>' + workoutIcon('minus') + '</span></button>'
      + '<span class="exercise-identity">' + exerciseThumbnail(exercise.ex) + '<span class="exercise-order-name"><span translate="no">'
      + esc(name) + '</span>' + groupLabel + '</span></span>'
      + '<button type="button" class="exercise-order-handle" data-act="exerciseOrderControls" data-index="' + index
      + '" aria-label="' + handleLabel + '" aria-expanded="' + expanded + '">' + workoutIcon('grip') + '</button>'
      + moveButtons + '</li>';
  }).join('');
  list.scrollTop = offset;
  if (focusExercise) list.querySelectorAll('.exercise-order-handle')[rows.findIndex(row => row.exercise === focusExercise)]?.focus();
}

function toggleExerciseOrderControls(index){
  const editor = exerciseOrderEditor;
  const exercise = editor?.rows[index]?.exercise;
  if (!exercise) return;
  editor.controls = editor.controls === exercise ? null : exercise;
  renderExerciseOrder(exercise);
}

function stepExerciseOrder(index, direction){
  const editor = exerciseOrderEditor;
  const exercise = editor?.rows[index]?.exercise;
  if (exercise && moveOrderRow(editor.rows,index,index + direction)) renderExerciseOrder(exercise);
}

function removeExerciseOrderRow(index){
  const editor = exerciseOrderEditor;
  const exercise = editor?.rows[index]?.exercise;
  if (!editor || editor.rows.length < 2 || !orderRemovalAllowed(editor.draft,exercise)) return;
  editor.rows.splice(index,1);
  if (editor.controls === exercise) editor.controls = null;
  renderExerciseOrder(editor.rows[Math.min(index,editor.rows.length-1)].exercise);
}

function finishExerciseOrder(save){
  const editor = exerciseOrderEditor;
  if (!editor) return;
  const {draft,original,rows,button} = editor;
  if (save) {
    const kept = new Set(rows.map(row => row.exercise));
    const conflict = draft !== S.draft || draft.exercises.length !== original.length
      || original.some((exercise,index) => draft.exercises[index] !== exercise)
      || original.some(exercise => !kept.has(exercise) && !orderRemovalAllowed(draft,exercise));
    if (conflict) {
      closeSheet();
      toast(window.trainingLocale.message('workout.orderConflict'));
      button?.focus();
      return;
    }
    const changed = rows.length !== original.length
      || rows.some(({exercise,group},index) => exercise !== original[index] || group !== exercise.g);
    if (changed) {
      const hold = S.timer?.hold;
      draft.exercises = rows.map(({exercise,group}) => {
        if (!group) delete exercise.g;
        return exercise;
      });
      const pending = new WorkoutSequence(draft,S.settings).pending();
      const next = (hold?.draft === draft && pending.find(({ei,si}) =>
        draft.exercises[ei] === hold.exercise && hold.exercise.sets[si] === hold.set)) || pending[0];
      draft.ptr = next ? {ei:next.ei,si:next.si} : null;
      saveDraft(true);
    }
  }
  closeSheet();
  if (save) render();
  if (button?.isConnected && !button.closest('#sheet')) button.focus();
  else $('main').querySelector('.workout-session-details > summary')?.focus();
}

function resetExerciseOrder(){
  if (!exerciseOrderEditor) return;
  cancelAnimationFrame(exerciseOrderDrag?.frame);
  exerciseOrderDrag = null;
  exerciseOrderEditor = null;
  const dialog = $('sheetIn').parentElement;
  dialog.removeAttribute('aria-labelledby');
  dialog.removeAttribute('aria-describedby');
}

{
  const sheet = $('sheetIn');
  sheet.addEventListener('keydown',event => {
    if (!exerciseOrderEditor) return;
    if (event.key === 'Escape') {
      event.preventDefault();
      finishExerciseOrder(false);
    } else if (event.key === 'Tab') {
      const buttons = [...sheet.querySelectorAll('.exercise-order-editor button:not(:disabled)')];
      const first = buttons[0], last = buttons.at(-1);
      if (event.shiftKey ? document.activeElement === first : document.activeElement === last) {
        event.preventDefault();
        (event.shiftKey ? last : first).focus();
      }
    } else if (event.target.matches('.exercise-order-handle') && ['ArrowUp','ArrowDown'].includes(event.key)) {
      event.preventDefault();
      stepExerciseOrder(Number(event.target.dataset.index),event.key === 'ArrowUp' ? -1 : 1);
    }
  });

  sheet.addEventListener('pointerdown',event => {
    exerciseOrderIgnoreClick = false;
    const handle = event.target.closest('.exercise-order-handle');
    if (!handle || !exerciseOrderEditor || event.button !== 0 || !event.isPrimary) return;
    handle.setPointerCapture(event.pointerId);
    const row = handle.closest('.exercise-order-row');
    const list = row.parentElement;
    const from = Number(row.dataset.orderIndex);
    const siblings = Array.from(list.children);
    const gap = siblings.length > 1 ? siblings[1].offsetTop - siblings[0].offsetTop - siblings[0].offsetHeight : 0;
    exerciseOrderDrag = {row,list,siblings,from,to:from,space:row.offsetHeight+gap,pointer:event.pointerId,
      startY:event.clientY,y:event.clientY,startScroll:list.scrollTop,active:false,frame:0};
  });

  function drawOrderDrag(final = false){
    const drag = exerciseOrderDrag;
    if (!drag?.active) return;
    const {list,row,siblings,from} = drag;
    if (!final) {
      const bounds = list.getBoundingClientRect();
      const edge = 46;
      if (drag.y < bounds.top + edge) list.scrollTop -= Math.min(16,(bounds.top+edge-drag.y)/3);
      else if (drag.y > bounds.bottom - edge) list.scrollTop += Math.min(16,(drag.y-bounds.bottom+edge)/3);
    }
    const delta = drag.y - drag.startY + list.scrollTop - drag.startScroll;
    // Compare layout offsets so sliding rows can't move their own drop thresholds.
    const center = row.offsetTop + row.offsetHeight / 2 + delta;
    let target = from;
    for (let i = 0; i < siblings.length; i++) {
      const sibling = siblings[i], midpoint = sibling.offsetTop + sibling.offsetHeight / 2;
      if (i < from && center < midpoint) { target = i; break; }
      if (i > from && center > midpoint) target = i;
    }
    const destination = orderDestination(exerciseOrderEditor.rows,from,target);
    row.style.transform = 'translateY(' + delta + 'px)';
    if (destination !== drag.to) {
      siblings.forEach((sibling,index) => {
        if (index === from) return;
        const shift = index >= destination && index < from ? drag.space
          : index > from && index <= destination ? -drag.space : 0;
        sibling.style.transform = shift ? 'translateY(' + shift + 'px)' : '';
      });
      drag.to = destination;
    }
    if (!final) drag.frame = requestAnimationFrame(() => drawOrderDrag());
  }

  sheet.addEventListener('pointermove',event => {
    const drag = exerciseOrderDrag;
    if (drag?.pointer !== event.pointerId) return;
    drag.y = event.clientY;
    if (drag.active || Math.abs(drag.y-drag.startY) < 6) return;
    drag.active = true;
    drag.row.classList.add('is-dragging');
    drawOrderDrag();
  });

  function endOrderDrag(event){
    const drag = exerciseOrderDrag;
    if (drag?.pointer !== event.pointerId) return;
    cancelAnimationFrame(drag.frame);
    if (drag.active && event.type === 'pointerup') {
      drag.y = event.clientY;
      drawOrderDrag(true);
    }
    exerciseOrderDrag = null;
    if (!drag.active) return;
    exerciseOrderIgnoreClick = true;
    const editor = exerciseOrderEditor;
    const exercise = editor.rows[drag.from].exercise;
    if (event.type === 'pointerup') moveOrderRow(editor.rows,drag.from,drag.to);
    editor.controls = null;
    renderExerciseOrder(exercise);
  }

  for (const type of ['pointerup','pointercancel','lostpointercapture']) sheet.addEventListener(type,endOrderDrag);
  sheet.addEventListener('click',event => {
    if (!exerciseOrderIgnoreClick || !event.detail) return;
    exerciseOrderIgnoreClick = false;
    event.stopPropagation();
    event.preventDefault();
  },true);
}
