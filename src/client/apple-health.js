/* ---------- Apple Health handoff ---------- */
let pendingAppleHealth = null;
const HEALTH_FIELDS = [
  ['weight','weightDate','health.weightKg',1,500,false],
  ['steps','stepsDate','health.steps',0,200000,true],
  ['sleep','sleepDate','health.sleepMinutes',0,1440,true],
];

function validHealthDate(date, currentDate){
  return /^\d{4}-\d{2}-\d{2}$/.test(date) && iso(pd(date)) === date
    && date >= '1900-01-01' && date <= currentDate;
}

function readHealthLink(hash, currentDate){
  if (!hash.startsWith('#health-sync?') || hash.length > 1024) return [];
  const params = new URLSearchParams(hash.slice('#health-sync?'.length));
  return HEALTH_FIELDS.flatMap(([key,dateKey,label,min,max,whole]) => {
    const raw = params.get(key)?.trim();
    if (!raw) return [];
    const parts = raw.match(/^(\d+(?:[.,]\d+)?)\s*(kg|kilograms?|lbs?|pounds?)?$/i);
    const unit = parts?.[2]?.toLowerCase();
    const parsed = parts && (!unit || key === 'weight') ? Number(parts[1].replace(',','.')) : NaN;
    const quantity = unit && /^(lb|pound)/.test(unit) ? parsed * 0.45359237 : parsed;
    const value = Number.isFinite(quantity) && quantity >= min && quantity <= max
      && (!whole || Number.isInteger(quantity)) ? Math.round(quantity * 100) / 100 : null;
    const date = params.get(dateKey)?.trim().match(/^(\d{4}-\d{2}-\d{2})(?:$|[T ]\d{2}:\d{2})/)?.[1];
    return [{key,date:validHealthDate(date,currentDate) ? date : null,label,value}];
  });
}

function routeHealthLink(hash){
  if (!hash.startsWith('#health-sync?')) return false;
  pendingAppleHealth = readHealthLink(hash, today());
  location.replace(location.pathname + location.search + '#progress/health');
  showRoute('progress', 'health', {write:false, reset:true});
  openHealthReview();
  return true;
}

function openHealthReview(){
  const {message} = window.trainingLocale;
  const samples = pendingAppleHealth || [];
  const usable = samples.some(sample => sample.value !== null);
  const rows = samples.map(({key,label,date,value}) => {
    if (value === null) return '<div class="li"><span>' + esc(message(label))
      + '</span><p class="small muted">' + message('health.invalidReading') + '</p></div>';
    if (date) return '<div class="li"><span>' + esc(message(label)) + ' · ' + esc(date)
      + '</span><b>' + fmt(value,2) + '</b></div>';
    return '<div class="li"><div class="main"><b>' + esc(message(label)) + ' · ' + fmt(value,2)
      + '</b><label class="f">' + message('health.chooseDate')
      + dateField('health-date-' + key,'',{max:today()}) + '</label></div></div>';
  }).join('');
  openSheet('<h2>Apple Health</h2>' + (samples.length
    ? '<p>' + message('health.review') + '</p><div class="list">' + rows + '</div>'
      + (usable
        ? '<p class="small muted">' + message('health.merge') + '</p>'
          + '<div class="row"><button class="btn" data-act="saveHealthSync">' + message('health.save') + '</button>'
          + '<button class="btn quiet" data-act="cancelHealthSync">' + message('workout.cancel') + '</button></div>'
        : '<p class="small muted">' + message('health.weightHelp') + '</p>'
          + '<button class="btn quiet" data-act="closeSheet">' + message('history.close') + '</button>')
    : '<p>' + message('health.empty') + '</p><p class="small muted">' + message('health.permissionHelp') + '</p>'
      + '<button class="btn quiet" data-act="closeSheet">' + message('history.close') + '</button>'));
}

function saveHealthSync(){
  const {message} = window.trainingLocale;
  const samples = (pendingAppleHealth || []).filter(sample => sample.value !== null).map(sample => ({
    ...sample, date:sample.date || $('health-date-' + sample.key)?.value,
  }));
  if (!samples.length) return;
  if (samples.some(sample => !validHealthDate(sample.date,today()))) {
    toast(message('health.chooseDate'));
    return;
  }
  if (S.mode === 'loading' || (S.mode === 'cloud' && !S.loaded.weights && samples.some(s => s.key === 'weight'))
    || (S.mode === 'cloud' && !S.loaded.health && samples.some(s => s.key !== 'weight'))) {
    toast(message('health.loading'));
    return;
  }
  const days = new Map();
  let written = 0;
  for (const {key,date,value} of samples) {
    if (key === 'weight') {
      if (S.weights[date]) continue;
      Store.put('weights',date,{date,kg:value,src:'apple_health_shortcut',at:Date.now()});
      written++;
    } else {
      const record = days.get(date) || {...S.health[date],date};
      if (record[key] === value) continue;
      record[key] = value;
      days.set(date,record);
      written++;
    }
  }
  for (const [date,record] of days) Store.put('health',date,record);
  pendingAppleHealth = null;
  closeSheet();
  render();
  toast(written ? message('health.saved') : message('health.noNew'));
}

function appleHealthSetup(){
  const {message} = window.trainingLocale;
  const template = location.origin + '/#health-sync?weight=Weight&weightDate=WeightDate&steps=Steps&stepsDate=StepsDate&sleep=SleepMinutes&sleepDate=WakeDate';
  return '<h2>Apple Health</h2><p>' + message('health.setupIntro') + '</p>'
    + '<ol class="health-instructions">'
    + '<li>' + message('health.setupWeight') + '</li>'
    + '<li>' + message('health.setupStepsSleep') + '</li>'
    + '<li>' + message('health.setupDates') + '</li>'
    + '<li>' + message('health.setupPermission') + '</li></ol>'
    + '<label class="f" for="healthLinkTemplate">' + message('health.template') + '</label>'
    + '<textarea id="healthLinkTemplate" rows="3" readonly spellcheck="false" translate="no">' + esc(template) + '</textarea>'
    + '<p class="small muted">' + message('health.skip') + '</p>'
    + '<div class="row"><button class="btn ghost" data-act="copyHealthTemplate">' + message('health.copy') + '</button>'
    + '<button class="btn quiet" data-act="closeSheet">' + message('history.close') + '</button></div>';
}

function healthProgress(c){
  const {message} = window.trainingLocale;
  const entries = Object.values(S.health).filter(entry => entry?.date && entry.date <= c.t)
    .sort((a,b) => b.date.localeCompare(a.date));
  const lastSteps = entries.find(entry => entry.steps != null);
  const lastSleep = entries.find(entry => entry.sleep != null);
  const sleepValue = minutes => message('health.duration',{hours:Math.floor(minutes / 60),minutes:minutes % 60});
  return '<section class="sec" data-k="apple-health"><header class="card-h"><h2>Apple Health</h2>'
    + '<button class="btn sm ghost" data-act="healthSetup">' + message('health.setup') + '</button></header><div class="card">'
    + (entries.length ? '<div class="stats">'
      + progressStat(message('health.steps'),lastSteps ? fmt(lastSteps.steps,0) : '—',lastSteps ? esc(lastSteps.date) : '')
      + progressStat(message('health.sleep'),lastSleep ? sleepValue(lastSleep.sleep) : '—',lastSleep ? esc(lastSleep.date) : '')
      + '</div><details class="note" data-k="health-history"><summary>' + message('health.history') + '</summary>'
      + '<div class="scroll"><table><thead><tr><th>' + message('workout.date') + '</th><th class="n">' + message('health.steps') + '</th><th class="n">' + message('health.sleep') + '</th></tr></thead><tbody>'
      + entries.map(entry => '<tr><td>' + esc(entry.date) + '</td><td class="n">' + fmt(entry.steps,0)
        + '</td><td class="n">' + (entry.sleep == null ? '—' : sleepValue(entry.sleep)) + '</td></tr>').join('')
      + '</tbody></table></div></details>'
      : '<p class="muted">' + message('health.firstSync') + '</p>')
    + '</div></section>';
}
