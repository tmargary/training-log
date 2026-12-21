function swipeDirection(kind, dx, dy) {
  const horizontal = ['set-delete','sets','frames','sections','areas'].includes(kind);
  if (horizontal && Math.abs(dx) >= 44 && Math.abs(dx) >= Math.abs(dy) * 1.5) {
    return dx < 0 ? 1 : -1;
  }
  return 0;
}

function useSwipe({kind,surface}, direction) {
  if (kind === 'sections' || kind === 'areas') {
    if ($('sheet').hidden && !$('exerciseGuide').open && !$('intake').open) routeNext(kind, direction);
    return;
  }
  if (kind === 'sets' && $('sheet').hidden && !$('exerciseGuide').open && !$('intake').open) {
    moveDockSelection(direction);
    return;
  }
  if (kind !== 'frames' || !$('exerciseGuide').open) return;

  const frames = [...surface.closest('.guide-frames').querySelectorAll('[data-act="guideFrame"]')];
  const index = frames.findIndex(frame => frame.getAttribute('aria-pressed') === 'true');
  if (index < 0) return;
  stopGuidePlayback();
  const frame = frames[index + direction];
  if (frame) selectGuideFrame(frame);
}

{
  let gesture;
  let suppressClick;
  let revealedSet;

  function clearSetDrag(swipe){
    if (!swipe?.draggingSet) return;
    swipe.surface.removeAttribute('data-swiping');
    swipe.surface.style.removeProperty('--set-swipe-progress');
  }

  document.addEventListener('pointerdown', event => {
    suppressClick = null;
    clearSetDrag(gesture);
    gesture = null;
    if (!event.isPrimary || event.button !== 0) return;
    const surface = event.target.closest?.('[data-gesture]');
    if (revealedSet && surface !== revealedSet) {
      revealedSet.removeAttribute('data-revealed');
      revealedSet = null;
    }
    if (!surface || surface.dataset.gesture === 'dismiss' || event.target.closest?.('.set-swipe-action')) return;
    if (['sections','areas'].includes(surface.dataset.gesture) &&
        (event.pointerType !== 'touch' || event.clientX < 24 || event.clientX > window.innerWidth - 24)) return;
    gesture = {surface,kind:surface.dataset.gesture,id:event.pointerId,x:event.clientX,y:event.clientY};
  },true);

  document.addEventListener('pointermove', event => {
    const swipe = gesture;
    if (swipe?.id !== event.pointerId || swipe.kind !== 'set-delete') return;
    const dx = event.clientX - swipe.x, dy = event.clientY - swipe.y;
    if (!swipe.draggingSet) {
      if (Math.abs(dx) < 12 || Math.abs(dx) < Math.abs(dy) * 1.5) return;
      if (dx > 0 && !swipe.surface.hasAttribute('data-revealed')) return;
      swipe.draggingSet = true;
      swipe.surface.setAttribute('data-swiping','');
      swipe.width = swipe.surface.querySelector('.set-swipe-action').offsetWidth;
      swipe.startOffset = swipe.surface.hasAttribute('data-revealed') ? -swipe.width : 0;
    }
    const offset = Math.max(-swipe.width,Math.min(0,swipe.startOffset + dx));
    swipe.surface.style.setProperty('--set-swipe-progress',String(-offset / swipe.width));
  },true);

  document.addEventListener('pointercancel', event => {
    if (gesture?.id !== event.pointerId) return;
    clearSetDrag(gesture);
    gesture = null;
  },true);

  document.addEventListener('pointerup', event => {
    if (gesture?.id !== event.pointerId) return;
    const swipe = gesture;
    gesture = null;
    clearSetDrag(swipe);
    if (!swipe.surface.isConnected) return;
    const direction = swipeDirection(swipe.kind,event.clientX - swipe.x,event.clientY - swipe.y);
    if (!direction && !swipe.draggingSet) return;
    suppressClick = {x:event.clientX,y:event.clientY,at:performance.now()};
    if (event.cancelable) event.preventDefault();
    if (swipe.kind === 'set-delete') {
      if (!direction) return;
      swipe.surface.toggleAttribute('data-revealed',direction > 0);
      revealedSet = direction > 0 ? swipe.surface : null;
      return;
    }
    useSwipe(swipe,direction);
  },true);

  // A browser may still synthesize a click after a swipe that began on a button.
  document.addEventListener('click', event => {
    if (!suppressClick || !event.detail || performance.now() - suppressClick.at > 500) return;
    if (Math.hypot(event.clientX - suppressClick.x,event.clientY - suppressClick.y) > 20) return;
    suppressClick = null;
    event.preventDefault();
    event.stopImmediatePropagation();
  },true);
}

// The sheet's scroll area scrolls normally. Only the grab handle takes over the pointer.
let sheetDrag, sheetSettle;
function resetSheetDrag(){
  if (!sheetDrag && !sheetSettle) return;
  sheetDrag = null;
  sheetSettle?.forEach(animation => animation.cancel());
  sheetSettle = null;
  const sheet = $('sheet');
  sheet.removeAttribute('data-drag');
  $('sheetIn').parentElement.style.removeProperty('translate');
  sheet.querySelector('.sheet-bg').style.removeProperty('opacity');
}

function sheetShouldDismiss(offset,height,velocity){
  return offset >= Math.min(110,Math.max(60,height * .24)) || (offset >= 18 && velocity >= .5);
}

{
  const sheet = $('sheet');
  const panel = $('sheetIn').parentElement;
  const backdrop = sheet.querySelector('.sheet-bg');
  const reduced = matchMedia('(prefers-reduced-motion: reduce)');
  const translate = offset => '0 ' + offset + 'px';
  const opacity = drag => Math.max(0,1 - Math.max(0,drag.offset) / drag.height);

  sheet.addEventListener('pointerdown',event => {
    const handle = event.target.closest('.grab');
    if (!handle || !event.isPrimary || event.button !== 0) return;
    const start = parseFloat(getComputedStyle(panel).translate.split(' ')[1]) || 0;
    const shade = getComputedStyle(backdrop).opacity;
    resetSheetDrag();
    sheet.setAttribute('data-drag','');
    sheetDrag = {id:event.pointerId,start,y:event.clientY,x:event.clientX,offset:start,
      height:panel.offsetHeight,lastY:event.clientY,lastTime:event.timeStamp,velocity:0};
    if (!reduced.matches) {
      panel.style.translate = translate(start);
      backdrop.style.opacity = shade;
    }
    handle.setPointerCapture(event.pointerId);
  });

  sheet.addEventListener('pointermove',event => {
    const drag = sheetDrag;
    if (drag?.id !== event.pointerId) return;
    const elapsed = event.timeStamp - drag.lastTime;
    if (elapsed > 0) drag.velocity = (event.clientY - drag.lastY) / elapsed;
    drag.lastY = event.clientY;
    drag.lastTime = event.timeStamp;
    const offset = drag.start + event.clientY - drag.y;
    drag.offset = offset < 0 ? Math.max(-24,offset * .2) : offset;
    if (reduced.matches) return;
    panel.style.translate = translate(drag.offset);
    backdrop.style.opacity = String(opacity(drag));
  });

  function release(event){
    const drag = sheetDrag;
    if (drag?.id !== event.pointerId) return;
    const velocity = event.timeStamp - drag.lastTime > 95 ? 0 : drag.velocity;
    const distance = drag.start + event.clientY - drag.y;
    const dismiss = event.type === 'pointerup' && distance >= Math.abs(event.clientX - drag.x) &&
      sheetShouldDismiss(distance,drag.height,velocity);
    sheetDrag = null;
    if (reduced.matches || typeof panel.animate !== 'function') {
      sheet.removeAttribute('data-drag');
      panel.style.removeProperty('translate');
      backdrop.style.removeProperty('opacity');
      if (dismiss) closeSheet();
      return;
    }
    const end = dismiss ? drag.height : 0;
    const duration = dismiss ? Math.min(240,Math.max(110,(end - drag.offset) / Math.max(1.5,velocity))) : 190;
    const timing = { duration, easing:'cubic-bezier(.32,.72,0,1)', fill:'both' };
    const animations = [
      panel.animate([{translate:translate(drag.offset)},{translate:translate(end)}],timing),
      backdrop.animate([{opacity:getComputedStyle(backdrop).opacity},{opacity:dismiss ? 0 : 1}],timing),
    ];
    sheetSettle = animations;
    animations[0].finished.then(() => {
      if (sheetSettle !== animations) return;
      if (dismiss) closeSheet();
      else resetSheetDrag();
    },() => {});
  }
  for (const type of ['pointerup','pointercancel','lostpointercapture']) sheet.addEventListener(type,release);
}
