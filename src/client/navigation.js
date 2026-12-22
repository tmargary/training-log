const SECTIONS = {
  today: {},
  workout: {train:'nav.train', history:'nav.history'},
  progress: {weight:'nav.weight', strength:'nav.strength', measurements:'nav.measurements'},
  library: {exercises:'nav.exercises', routines:'nav.routines'},
};

const lastPane = {};
const routeScroll = new Map();

function currentPane(tab = S.tab){
  return lastPane[tab] || Object.keys(SECTIONS[tab] || {})[0] || '';
}

function legacyRoute(hash){
  if (/^#food(?:\/(?:meals|targets|checkin))?$/.test(hash)) return '#progress/weight';
  if (/^#program(?:\/(?:overview|review|library))?$/.test(hash)) return '#library/exercises';
  if (hash === '#program/routines') return '#library/routines';
  return null;
}

function readRoute(hash){
  hash = legacyRoute(hash) || hash;
  const [tab, pane, extra] = hash.slice(1).split('/');
  if (!Object.hasOwn(SECTIONS, tab) || extra !== undefined) return null;
  if (pane && !Object.hasOwn(SECTIONS[tab], pane)) return null;
  return {tab,pane:pane || Object.keys(SECTIONS[tab])[0] || ''};
}

function migrateLegacyRoute(){
  const target = legacyRoute(location.hash);
  if (target) window.history.replaceState(null, '', target);
}

function routeState(tab, pane){
  S.tab = tab;
  if (pane) lastPane[tab] = pane;
  lsSet(TAB_KEY, tab);
}

function showRoute(tab, pane = currentPane(tab), {write = true, reset = false} = {}){
  if (!Object.hasOwn(SECTIONS, tab) || (pane && !Object.hasOwn(SECTIONS[tab], pane))) return;
  const before = S.tab + '/' + currentPane();
  const after = tab + '/' + pane;
  const hash = '#' + tab + (pane ? '/' + pane : '');
  const main = $('main');
  if (before !== after) routeScroll.set(before, main.scrollTop);
  if (write && location.hash !== hash) {
    if (!readRoute(location.hash) && before !== after) {
      // Give a page opened without a deep link an explicit back destination.
      const previous = currentPane();
      window.history.replaceState(null, '', '#' + S.tab + (previous ? '/' + previous : ''));
    }
    window.history.pushState(null, '', hash);
  }
  routeState(tab, pane);
  closeSheet();
  render();
  if (before !== after || reset) main.scrollTop = reset ? 0 : routeScroll.get(after) || 0;
}

function sectionNav(tab){
  const selected = currentPane(tab);
  return '<nav class="section-nav" aria-label="' + window.trainingLocale.message('nav.sections') + '" data-k="section-nav" data-gesture="sections">'
    + Object.entries(SECTIONS[tab]).map(([pane,label]) =>
      '<button type="button" data-act="pane" data-k="' + pane + '" data-pane="' + pane + '" aria-current="'
      + (selected === pane ? 'page' : 'false') + '">' + window.trainingLocale.message(label) + '</button>').join('') + '</nav>';
}

function routeNext(surface, step){
  const items = surface === 'areas' ? Object.keys(SECTIONS) : Object.keys(SECTIONS[S.tab]);
  const selected = surface === 'areas' ? S.tab : currentPane();
  const next = items[items.indexOf(selected) + step];
  if (next) {
    if (surface === 'areas') showRoute(next);
    else showRoute(S.tab, next);
  }
}
