/* ---------- Apple Health handoff ---------- */
let pendingAppleHealth = null;
const HEALTH_FIELDS = [
  ['weight','weightDate','Քաշ, կգ',1,500,false],
  ['steps','stepsDate','Քայլեր',0,200000,true],
  ['sleep','sleepDate','Քուն, րոպե',0,1440,true],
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
  const samples = pendingAppleHealth || [];
  const usable = samples.some(sample => sample.value !== null);
  const rows = samples.map(({key,label,date,value}) => {
    if (value === null) return '<div class="li"><span>' + esc(label)
      + '</span><p class="small muted">Shortcuts-ից թիվ չի ստացվել։</p></div>';
    if (date) return '<div class="li"><span>' + esc(label) + ' · ' + esc(date)
      + '</span><b>' + fmt(value,2) + '</b></div>';
    return '<div class="li"><div class="main"><b>' + esc(label) + ' · ' + fmt(value,2)
      + '</b><label class="f">Ընտրիր չափման ամսաթիվը<input id="health-date-' + key
      + '" type="date" max="' + today() + '"></label></div></div>';
  }).join('');
  openSheet('<h2>Apple Health</h2>' + (samples.length
    ? '<p>Ստուգիր Shortcuts-ից ստացված գրառումները։</p><div class="list">' + rows + '</div>'
      + (usable
        ? '<p class="small muted">Նույն ամսաթվի գրանցված քաշը կպահպանվի։ Քայլերն ու քունը կթարմացվեն ըստ ամսաթվի։</p>'
          + '<div class="row"><button class="btn" data-act="saveHealthSync">Պահել տվյալները</button>'
          + '<button class="btn quiet" data-act="cancelHealthSync">Չեղարկել</button></div>'
        : '<p class="small muted">Քաշի համար ընտրիր Get Value գործողության արդյունքը և ստուգիր Health-ի թույլտվությունը։</p>'
          + '<button class="btn quiet" data-act="closeSheet">Փակել</button>')
    : '<p>Հղումից վավեր գրառում չի ստացվել։</p><p class="small muted">Ստուգիր Health-ի թույլտվությունը և վերջին 7 օրվա քաշի գրառումները։</p>'
      + '<button class="btn quiet" data-act="closeSheet">Փակել</button>'));
}

function saveHealthSync(){
  const samples = (pendingAppleHealth || []).filter(sample => sample.value !== null).map(sample => ({
    ...sample, date:sample.date || $('health-date-' + sample.key)?.value,
  }));
  if (!samples.length) return;
  if (samples.some(sample => !validHealthDate(sample.date,today()))) {
    toast('Ընտրիր չափման ամսաթիվը');
    return;
  }
  if (S.mode === 'loading' || (S.mode === 'cloud' && !S.loaded.weights && samples.some(s => s.key === 'weight'))
    || (S.mode === 'cloud' && !S.loaded.health && samples.some(s => s.key !== 'weight'))) {
    toast('Սպասիր տվյալների բեռնմանը և փորձիր նորից։');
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
  toast(written ? 'Apple Health-ի տվյալները պահված են' : 'Նոր գրառումներ չկան։');
}

function appleHealthSetup(){
  const template = location.origin + '/#health-sync?weight=Weight&weightDate=WeightDate&steps=Steps&stepsDate=StepsDate&sleep=SleepMinutes&sleepDate=WakeDate';
  return '<h2>Apple Health</h2><p>iPhone-ի Shortcuts հավելվածում ստեղծիր «Sync Health» հրամանը։</p>'
    + '<ol class="health-instructions">'
    + '<li>Find Health Samples գործողությամբ գտիր վերջին քաշը (կգ) և դրա ամսաթիվը։</li>'
    + '<li>Քայլերի համար վերցրու նախորդ օրվա ամբողջ թիվը մեկ աղբյուրից։ Քնի համար գումարիր քնած հատվածների րոպեները մեկ աղբյուրից և օգտագործիր արթնանալու ամսաթիվը։</li>'
    + '<li>Ամսաթվերը ձևաչափիր yyyy-MM-dd ձևով։ URL դաշտում փոխարինիր նշված անունները Shortcuts-ի փոփոխականներով, ապա ավելացրու Open URLs գործողությունը։</li>'
    + '<li>Առաջին գործարկման ժամանակ թույլ տուր հասանելիությունը Health-ում։ Բացված էջում ստուգիր թվերը և պահիր։</li></ol>'
    + '<label class="f" for="healthLinkTemplate">Shortcuts-ի հղման ձևանմուշ</label>'
    + '<textarea id="healthLinkTemplate" rows="3" readonly spellcheck="false" translate="no">' + esc(template) + '</textarea>'
    + '<p class="small muted">Առանձին չափում բաց թողնելու համար դրա արժեքը թող դատարկ։</p>'
    + '<div class="row"><button class="btn ghost" data-act="copyHealthTemplate">Պատճենել հղումը</button>'
    + '<button class="btn quiet" data-act="closeSheet">Փակել</button></div>';
}

function healthProgress(c){
  const entries = Object.values(S.health).filter(entry => entry?.date && entry.date <= c.t)
    .sort((a,b) => b.date.localeCompare(a.date));
  const lastSteps = entries.find(entry => entry.steps != null);
  const lastSleep = entries.find(entry => entry.sleep != null);
  const sleepValue = minutes => Math.floor(minutes / 60) + ' ժ ' + minutes % 60 + ' րոպե';
  return '<section class="sec" data-k="apple-health"><header class="card-h"><h2>Apple Health</h2>'
    + '<button class="btn sm ghost" data-act="healthSetup">Կարգավորել համաժամացումը</button></header><div class="card">'
    + (entries.length ? '<div class="stats">'
      + progressStat('Քայլեր',lastSteps ? fmt(lastSteps.steps,0) : '—',lastSteps ? esc(lastSteps.date) : '')
      + progressStat('Քնի տևողություն',lastSleep ? sleepValue(lastSleep.sleep) : '—',lastSleep ? esc(lastSleep.date) : '')
      + '</div><details class="note" data-k="health-history"><summary>Քայլերի և քնի պատմություն</summary>'
      + '<div class="scroll"><table><thead><tr><th>Ամսաթիվ</th><th class="n">Քայլեր</th><th class="n">Քնի տևողություն</th></tr></thead><tbody>'
      + entries.map(entry => '<tr><td>' + esc(entry.date) + '</td><td class="n">' + fmt(entry.steps,0)
        + '</td><td class="n">' + (entry.sleep == null ? '—' : sleepValue(entry.sleep)) + '</td></tr>').join('')
      + '</tbody></table></div></details>'
      : '<p class="muted">Քայլերն ու քնի տևողությունը այստեղ կերևան առաջին համաժամացումից հետո։</p>')
    + '</div></section>';
}
