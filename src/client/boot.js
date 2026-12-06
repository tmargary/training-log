/* ---------- boot ---------- */
(function boot(){
  const h = location.hash.slice(1);
  S.tab = ['today','workout','progress','food','program'].includes(h) ? h : (lsGet(TAB_KEY, 'today') || 'today');
  browserAtStartup = captureBrowserData();
  Store.init();
  routeHealthLink(location.hash);
})();
