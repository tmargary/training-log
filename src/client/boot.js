/* ---------- boot ---------- */
(function boot(){
  const route = readRoute(location.hash) || readRoute('#' + lsGet(TAB_KEY, 'today'));
  if (route) routeState(route.tab, route.pane);
  if ('scrollRestoration' in window.history) window.history.scrollRestoration = 'manual';
  browserAtStartup = captureBrowserData();
  Store.init();
  routeHealthLink(location.hash);
})();
