const workoutIconPaths = {
  device:'<rect x="7" y="3" width="10" height="18" rx="2"/><path d="M11 17h2"/>',
  alert:'<circle cx="12" cy="12" r="9"/><path d="M12 7v6m0 3h.01"/>',
  close:'<path d="m6 6 12 12M18 6 6 18"/>',
  archive:'<path d="M4 4h16v4H4zm1 4v12h14V8m-9 4h4"/>',
  download:'<path d="M12 3v12m-4-4 4 4 4-4M4 16v4h16v-4"/>',
  upload:'<path d="M12 15V3m-4 4 4-4 4 4M4 16v4h16v-4"/>',
  cloud:'<path d="M6.5 18a4.5 4.5 0 0 1-.4-9A6 6 0 0 1 17.5 11h.5a3.5 3.5 0 0 1 0 7z"/>',
  language:'<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3a14 14 0 0 0 0 18m0-18a14 14 0 0 1 0 18"/>',
  plus:'<path d="M12 5v14M5 12h14"/>',
  minus:'<path d="M5 12h14"/>',
  check:'<path d="m5 12.5 4.5 4.5L19 7.5"/>',
  more:'<circle cx="5" cy="12" r="1"/><circle cx="12" cy="12" r="1"/><circle cx="19" cy="12" r="1"/>',
  reorder:'<path d="M8 19V5m-4 4 4-4 4 4m4-4v14m-4-4 4 4 4-4"/>',
  swap:'<path d="M4 8h16m-4-4 4 4-4 4M20 16H4m4-4-4 4 4 4"/>',
  edit:'<path d="m14 5 5 5M4 20l4-1 12-12a1.5 1.5 0 0 0 0-2l-1-1a1.5 1.5 0 0 0-2 0L5 16l-1 4Z"/>',
  down:'<path d="M12 5v14m-5-5 5 5 5-5"/>',
  restore:'<path d="M4 11a8 8 0 1 1 1.8 6M4 5v6h6"/>',
  trash:'<path d="M4 7h16m-13 0 1 13h8l1-13m-7 0V4h4v3m-3 4v5m2-5v5"/>',
  play:'<path d="m8 5 11 7-11 7z"/>',
  skip:'<path d="m5 6 6 6-6 6m8-12 6 6-6 6"/>',
  grip:'<path d="M4 7h16M4 12h16M4 17h16"/>',
  timer:'<circle cx="12" cy="14" r="7"/><path d="M9 3h6m-3 7v4l2 2"/>',
  chevronDown:'<path d="m6 9 6 6 6-6"/>',
  chevronLeft:'<path d="m15 6-6 6 6 6"/>',
  chevronRight:'<path d="m9 6 6 6-6 6"/>',
  note:'<path d="M7 3h7l4 4v14H6V3zm7 0v5h4M9 12h6m-6 4h6"/>',
};
function workoutIcon(name){
  return '<svg class="workout-icon" viewBox="0 0 24 24" aria-hidden="true" focusable="false">'
    + workoutIconPaths[name] + '</svg>';
}
