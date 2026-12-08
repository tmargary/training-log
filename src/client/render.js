/* ---------- render engine: keyed DOM morph (keeps focus, typed text, <details> state and the node under the finger) ---------- */
const $ = id => document.getElementById(id);
function morph(el, html){ const tpl = document.createElement('template'); tpl.innerHTML = html; morphChildren(el, tpl.content); }
function morphChildren(from, to){
  const keyed = new Map();
  for (let c = from.firstChild; c; c = c.nextSibling) if (c.nodeType === 1) { const k = c.getAttribute('data-k'); if (k) keyed.set(k, c); }
  const want = new Set(); for (let c = to.firstChild; c; c = c.nextSibling) if (c.nodeType === 1) { const k = c.getAttribute('data-k'); if (k) want.add(k); }
  let cur = from.firstChild, nc = to.firstChild;
  while (nc) {
    while (cur && cur.nodeType === 1 && cur.getAttribute('data-k') && !want.has(cur.getAttribute('data-k'))) { const n = cur.nextSibling; from.removeChild(cur); cur = n; }
    const next = nc.nextSibling; let match = null;
    if (nc.nodeType === 1) {
      const k = nc.getAttribute('data-k');
      if (k) { const m = keyed.get(k); if (m && m.tagName === nc.tagName) { match = m; keyed.delete(k); } }
      else if (cur && cur.nodeType === 1 && cur.tagName === nc.tagName && !cur.getAttribute('data-k')) match = cur;
    } else if (cur && cur.nodeType === nc.nodeType) match = cur;
    if (match) { if (match === cur) cur = cur.nextSibling; else from.insertBefore(match, cur); morphNode(match, nc); }
    else from.insertBefore(nc, cur);
    nc = next;
  }
  while (cur) { const n = cur.nextSibling; from.removeChild(cur); cur = n; }
}
function morphNode(a, b){
  if (a.nodeType !== 1) { if (a.nodeValue !== b.nodeValue) a.nodeValue = b.nodeValue; return; }
  const tag = a.tagName, focused = a === document.activeElement;
  for (const at of Array.from(b.attributes)) { if ((tag === 'DETAILS' && at.name === 'open') || (tag === 'INPUT' && at.name === 'value')) continue; if (a.getAttribute(at.name) !== at.value) a.setAttribute(at.name, at.value); }
  for (const at of Array.from(a.attributes)) { if (tag === 'DETAILS' && at.name === 'open') continue; if (!b.hasAttribute(at.name)) a.removeAttribute(at.name); }
  if (tag === 'INPUT') {
    const ty = (b.getAttribute('type') || '').toLowerCase();
    if (ty === 'checkbox' || ty === 'radio') { const ch = b.hasAttribute('checked'); if (!focused && a.checked !== ch) a.checked = ch; }
    else { const v = b.getAttribute('value') || ''; if (!focused && a.value !== v) a.value = v; }
    return;
  }
  if (tag === 'TEXTAREA') { const v = b.textContent; if (!focused && a.value !== v) a.value = v; return; }
  morphChildren(a, b);
  if (tag === 'SELECT' && !focused) { const o = b.querySelector('option[selected]') || b.querySelector('option'); const v = o ? (o.getAttribute('value') != null ? o.getAttribute('value') : o.textContent) : ''; if (a.value !== v) a.value = v; }
}
/* form state: every uncontrolled field keeps its typed text in S.form, so a re-render never wipes it */
function fv(id, def){ return S.form[id] != null ? S.form[id] : (def == null ? '' : def); }
function fclear(){ for (const id of arguments) delete S.form[id]; }
function trackField(e){ const t = e.target; if (!t || !t.id || (t.dataset && (t.dataset.f || t.dataset.df || t.dataset.answer))) return; S.form[t.id] = t.type === 'checkbox' ? t.checked : t.value; }
document.addEventListener('input', trackField, true);
document.addEventListener('change', trackField, true);

function dateFieldLabel(value){
  if (!value) return '—';
  const date = new Date(value + 'T12:00:00');
  if (!Number.isFinite(date.getTime())) return '—';
  return new Intl.DateTimeFormat(document.documentElement.lang === 'hy' ? 'hy-AM' : 'en-GB', {
    day:'numeric', month:'short', year:'numeric',
  }).format(date);
}

function dateField(id, value, {max, draftField, answer} = {}){
  return '<span class="date-field"><span aria-hidden="true">' + esc(dateFieldLabel(value))
    + '</span><input type="date" id="' + esc(id) + '" value="' + esc(value) + '"'
    + (max ? ' max="' + esc(max) + '"' : '')
    + (draftField ? ' data-df="' + esc(draftField) + '"' : '')
    + (answer ? ' data-answer="' + esc(answer) + '"' : '') + '></span>';
}

function refreshDateField(event){
  const input = event.target;
  if (!input.matches('.date-field > input')) return;
  input.previousElementSibling.textContent = dateFieldLabel(input.value);
}
document.addEventListener('input', refreshDateField, true);
document.addEventListener('change', refreshDateField, true);
document.addEventListener('click', event => {
  const input = event.target;
  if (input.matches('.date-field > input') && typeof input.showPicker === 'function') {
    try { input.showPicker(); } catch {}
  }
});
$('sheetIn').addEventListener('change', e => {
  if(e.target.id === 'personalBeep') Store.put('settings', null, {beep:e.target.checked});
});
/* never swap DOM under a finger: renders requested while a pointer is down wait until it lifts */
let rafId = 0, ptrDown = false, ptrT = 0;
document.addEventListener('pointerdown', e => {
  if (!e.isPrimary) return;
  ptrDown = true;
  clearTimeout(ptrT);
}, true);
const workoutFooter = $('workout-footer');
const viewport = window.visualViewport;
let footerPositionFrame = 0;
function positionWorkoutFooter(){
  if (footerPositionFrame) return;
  footerPositionFrame = requestAnimationFrame(() => {
    footerPositionFrame = 0;
    const bottom = viewport && Math.abs(viewport.scale - 1) < 0.01
      ? Math.round(document.documentElement.clientHeight - viewport.offsetTop - viewport.height) : 0;
    workoutFooter.style.setProperty('--viewport-bottom', bottom + 'px');
  });
}
window.addEventListener('resize', positionWorkoutFooter);
viewport?.addEventListener('resize', positionWorkoutFooter);
viewport?.addEventListener('scroll', positionWorkoutFooter);
new ResizeObserver(() => {
  const height = workoutFooter.offsetHeight;
  if (height) document.body.style.setProperty('--footer-height',height + 'px');
}).observe(workoutFooter);
positionWorkoutFooter();

function updateKeyboardLayout(){ document.body.classList.toggle('kbd', isTextField(document.activeElement)); }
function ptrUp(e){
  if (!e.isPrimary) return;
  clearTimeout(ptrT);
  ptrT = setTimeout(() => {
    ptrDown = false;
    updateKeyboardLayout();
    if (S.renderPending) scheduleRender();
  }, 160);
}
document.addEventListener('pointerup', ptrUp, true);
document.addEventListener('pointercancel', ptrUp, true);
function scheduleRender(){
  S.renderPending = true;
  if (ptrDown || rafId) return;
  rafId = requestAnimationFrame(() => {
    rafId = 0;
    if (!ptrDown && S.renderPending) render();
  });
}
const isTextField = el => !!el && ((el.tagName === 'INPUT' && !/^(checkbox|radio|button|submit|range|color|file|date|time|month|week)$/i.test(el.type)) || el.tagName === 'TEXTAREA');
document.addEventListener('focusin', () => { if (!ptrDown) updateKeyboardLayout(); });
document.addEventListener('focusout', () => setTimeout(() => { if (!ptrDown) updateKeyboardLayout(); }, 120));
let toastT = 0;
function toast(msg, exerciseId){
  const t = $('toast');
  if (exerciseId) t.innerHTML = '<span class="exercise-identity">' + exerciseThumbnail(exerciseId)
    + '<span class="exercise-name">' + esc(msg) + '</span></span>';
  else t.textContent = msg;
  t.hidden = false;
  clearTimeout(toastT);
  toastT = setTimeout(() => { t.hidden = true; }, 3800);
}

function ctx(){
  if(personalPlan){const s={...S.settings,startDate:personalPlan.start,grouping:false,decision:null},t=today(),wk=weekOf(t,s.startDate);return {s,t,wk,phase:phaseOf(wk,null),Wt:trendWeight(S.weights,t)};}
  const s = S.settings, t = today(), wk = weekOf(t, s.startDate), Wt = trendWeight(S.weights, t);
  return { s, t, wk, phase: phaseOf(wk, s.decision), Wt, target: targetFor(Math.max(1, wk), s, Wt) };
}
function render(){
  S.renderPending = false;
  let c = null;
  try {
    c = ctx();
    $('mark').textContent = c.wk >= 1 ? String(c.wk) : '0';
    $('hdrSub').textContent = c.wk >= 1 ? 'Շ. ' + c.wk + (personalPlan?.weeks ? '/'+personalPlan.weeks : '') + ' · ' + (personalPlan ? personalPhase(c.wk) : PH[c.phase].s) : 'Մեկնարկը՝ ' + dShort(c.s.startDate);
    document.querySelectorAll('.tab').forEach(b => b.setAttribute('aria-current', b.dataset.tab === S.tab ? 'page' : 'false'));
    const key = S.tab + '/' + currentPane() + (S.tab === 'workout' ? (S.draft ? ':d:' + S.draft.id : ':home') : '');
    const view = S.tab === 'progress' ? viewProgress : viewWorkout;
    const html = S.tab === 'today' ? planToday(c) : S.tab === 'food' ? planFood(c) : S.tab === 'program' ? planProgram(c) : view(c);
    morph($('main'), (currentPane() ? sectionNav(S.tab) : '') + '<div data-k="view-' + esc(key) + '">' + html + '</div>');
    S.view = key;
  } catch (err) {
    console.error(err); Diag.log('render ' + S.tab, err); S.view = 'crash';
    $('main').innerHTML = '<div class="page"><div class="crash"><b>Այս էջը ցուցադրելիս սխալ առաջացավ</b><p class="small">Տվյալները չեն կորել. դրանք պահված են այս սարքում' + (S.mode === 'cloud' ? ' և ամպում' : '') + '։ Փորձիր մյուս բաժինները կամ թարմացրու էջը։</p><pre>' + esc(String((err && err.stack) || err).slice(0, 600)) + '</pre><div class="row"><button class="btn sm ghost" data-act="tab" data-tab="today">Այսօր</button>' + (S.draft ? '<button class="btn sm danger" data-act="discard">Փակել ընթացիկ մարզումը…</button>' : '') + '</div></div></div>';
  }
  try { renderDock(); } catch (err) { Diag.log('dock', err); $('dock').hidden = true; document.body.classList.remove('has-dock'); }
  if (adaptiveStart) refreshAdaptivePreview();
  else if (exercisePicker?.coverage) refreshPickerCoverage();
  updateSync();
}

function timeline(c, axis){
  let h = '<div class="tl" role="img" aria-label="26 շաբաթի փուլերը, ընթացիկ շաբաթը նշված է">';
  for (let w = 1; w <= 26; w++) {
    const p = phaseOf(w, c.s.decision), cls = [p];
    if (w < c.wk) cls.push('past'); if (w === c.wk) cls.push('cur');
    if (PLAN.inbody.includes(w)) cls.push('ib'); if (isDeload(w, c.s)) cls.push('dl');
    h += '<i class="' + cls.join(' ') + '" title="Շաբաթ ' + w + ' · ' + PH[p].s + '"></i>';
  }
  h += '</div>';
  if (axis) { h += '<div class="tl-axis">'; for (let w = 1; w <= 26; w++) h += '<span>' + ([1,4,11,13,18,24,26].includes(w) ? w : '') + '</span>'; h += '</div>'; }
  h += '<div class="tl-legend"><span><i class="sw" style="background:var(--steel)"></i>Բլոկ 0</span><span><i class="sw" style="background:var(--yellow)"></i>Դեֆիցիտ</span><span><i class="sw" style="background:#6B5A1C"></i>Դադար</span><span><i class="sw" style="background:var(--blue)"></i>Վերադարձ/աճ</span><span>• InBody</span></div>';
  return h;
}
function porBlock(tg){
  return '<div class="por"><div><b>' + fmt(tg.palms) + '</b><span>ափ</span></div><div><b>' + fmt(tg.cups) + '</b><span>բուռ</span></div><div><b>' + fmt(tg.thumbs) + '</b><span>բութ</span></div><div><b>' + fmt(tg.fists) + '</b><span>բռունցք</span></div></div>'
    + '<p class="small muted">Ափերով ≈ <span class="num">' + tg.pk + '</span> կկալ · սպիտակուց ≈ <span class="num">' + tg.pp + '</span> գ (որից սպիտակուցային սննդից՝ <span class="num">' + tg.proteinFood + '</span>) · ածխաջուր ≈ <span class="num">' + tg.pc + '</span> գ · ճարպ ≈ <span class="num">' + tg.pf + '</span> գ</p>';
}

function ringSvg(done, total){
  const R0 = 26, C = 36, gap = total > 1 ? 14 : 0; let h = '<svg class="ring" viewBox="0 0 72 72" role="img" aria-label="' + done + '/' + total + '">';
  for (let i = 0; i < total; i++) { const a0 = -90 + i*360/total + gap/2, a1 = -90 + (i+1)*360/total - gap/2, pt = a => [C + R0*Math.cos(a*Math.PI/180), C + R0*Math.sin(a*Math.PI/180)];
    const [x0,y0] = pt(a0), [x1,y1] = pt(a1); h += '<path class="' + (i < done ? 'on' : 'off') + '" d="M' + x0.toFixed(2) + ' ' + y0.toFixed(2) + ' A' + R0 + ' ' + R0 + ' 0 0 1 ' + x1.toFixed(2) + ' ' + y1.toFixed(2) + '"/>'; }
  return h + '<text x="36" y="42" text-anchor="middle">' + done + '/' + total + '</text></svg>';
}
function plateStrip(total, exId, s){
  const bar = barOf(exId, s), r = platesFor(total, bar); if (!r) return '';
  if (r.rest < 0) return '<div class="plates"><span class="pl-note" style="margin:0">Քաշը ձողից (' + fmt(bar,2) + ' կգ) թեթև է. ստուգիր ձողի քաշը ⇄-ում</span></div>';
  const ht = p => Math.round(16 + p/25*44), wd = p => p >= 15 ? 13 : p >= 5 ? 10 : 7;
  return '<div class="plates" aria-label="Սկավառակներ ձողի մեկ կողմում"><i class="pl-bar"></i>' + r.side.map(p => '<i class="pl" style="height:' + ht(p) + 'px;width:' + wd(p) + 'px;background:' + PLATE_COLOR[p] + '"></i>').join('') + '<i class="pl-sleeve"></i>'
    + '<span class="pl-note">' + (r.side.length ? r.side.map(p => fmt(p,2)).join(' + ') + ' / կողմ' : 'միայն ձողը') + ' · ձող ' + fmt(bar,2) + (r.rest > 0.01 ? ' · ' + fmt(r.rest*2,2) + ' կգ չի հավաքվում' : '') + '</span></div>';
}

