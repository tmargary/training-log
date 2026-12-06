function swipeDirection(kind, dx, dy) {
  const horizontal = ['sets','frames','sections','areas'].includes(kind);
  if (horizontal && Math.abs(dx) >= 44 && Math.abs(dx) >= Math.abs(dy) * 1.5) {
    return dx < 0 ? 1 : -1;
  }
  if (kind === 'dismiss' && dy >= 54 && dy >= Math.abs(dx) * 1.5) return 1;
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
  if (kind === 'dismiss' && !$('sheet').hidden) {
    closeSheet();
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

  document.addEventListener('pointerdown', event => {
    suppressClick = null;
    gesture = null;
    if (!event.isPrimary || event.button !== 0) return;
    const surface = event.target.closest?.('[data-gesture]');
    if (!surface) return;
    if (['sections','areas'].includes(surface.dataset.gesture) &&
        (event.pointerType !== 'touch' || event.clientX < 24 || event.clientX > window.innerWidth - 24)) return;
    gesture = {surface,kind:surface.dataset.gesture,id:event.pointerId,x:event.clientX,y:event.clientY};
  },true);

  document.addEventListener('pointercancel', event => {
    if (gesture?.id === event.pointerId) gesture = null;
  },true);

  document.addEventListener('pointerup', event => {
    if (gesture?.id !== event.pointerId) return;
    const swipe = gesture;
    gesture = null;
    if (!swipe.surface.isConnected) return;
    const direction = swipeDirection(swipe.kind,event.clientX - swipe.x,event.clientY - swipe.y);
    if (!direction) return;
    suppressClick = {x:event.clientX,y:event.clientY,at:performance.now()};
    if (event.cancelable) event.preventDefault();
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
