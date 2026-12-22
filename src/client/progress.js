/* ---------- PROGRESS ---------- */
let showAllWeighIns = false;
const BODY_FIELDS = [['bWaist','waist'],['bChest','chest'],['bHips','hips'],['bNeck','neck'],['bArm','arm'],['bThigh','thigh']];

const INBODY_FIELDS = [
  ['iW','weight','progress.weightKg'], ['iPbf','pbf','progress.fatPercent'],
  ['iSmm','smm','progress.muscleKg'], ['iFfm','ffm','progress.leanKg'],
];
const REVIEW_CHOICES = {
  undecided:'progress.undecided', continue:'progress.continue', maintain:'progress.maintain',
  gain:'progress.gain', cut:'progress.cut',
};

function programReviewDate(c){
  return personalPlan?.weeks ? weekStart(Math.max(1, Math.ceil(personalPlan.weeks / 2)), c.s.startDate) : null;
}

function progressStat(label, value, detail = ''){
  return '<div class="stat"><span class="k">' + label + '</span><span class="v">' + value
    + '</span>' + (detail ? '<span class="d">' + detail + '</span>' : '') + '</div>';
}

function programReview(c, scans, lifts){
  const {message} = window.trainingLocale;
  if (!personalPlan) return '';
  const reviewDate = programReviewDate(c);
  const saved = c.s.programReview?.start === c.s.startDate ? c.s.programReview : null;
  const last = scans.find(scan => scan.date >= c.s.startDate && scan.date <= c.t && scan.pbf != null);
  const drops = lifts.filter(lift => MAIN_LIFTS.includes(lift.id)).map(lift => {
    const series = lift.ser.filter(point => point.date >= c.s.startDate && point.date <= c.t && !point.deload);
    if (series.length < 3) return null;
    const peak = Math.max(...series.map(point => point.v));
    return 100 * (peak - series.at(-1).v) / peak;
  }).filter(value => value !== null);
  const choice = fv('reviewChoice',saved?.choice || 'undecided');
  return '<section class="sec" data-k="program-review"><header><h2>' + message('progress.reviewTitle') + '</h2><p class="lede">'
    + (reviewDate ? message('progress.midpoint') + ' ' + dShort(reviewDate) : message('progress.reviewIntro'))
    + '</p></header><div class="card"><div class="stats">'
    + progressStat(message('progress.latestFat'), last ? fmt(last.pbf,1) + ' %' : '—', last ? dShort(last.date) : message('progress.noEntry'))
    + progressStat(message('progress.strengthDrop'), drops.length ? fmtF(median(drops),1) + ' %' : '—',
      drops.length ? message('progress.medianLift') : message('progress.needThree'))
    + '</div><label class="f">' + message('progress.nextStep') + '<select id="reviewChoice">' + Object.entries(REVIEW_CHOICES).map(([key,label]) =>
      '<option value="' + key + '"' + (key === choice ? ' selected' : '') + '>' + esc(message(label)) + '</option>').join('')
    + '</select></label><label class="f">' + message('progress.decisionNote') + '<textarea id="reviewNote" rows="2">'
    + esc(fv('reviewNote',saved?.note)) + '</textarea></label><button class="btn" data-act="saveProgramReview">' + message('progress.saveDecision') + '</button>'
    + (saved ? '<p class="small muted">' + message('progress.lastDecision') + ' ' + esc(dShort(saved.date)) + '</p>' : '')
    + '</div></section>';
}

function strengthProgress(c){
  const series = new Map();
  for (const session of doneSessions(S.sessions)) {
    if (session.date > c.t) continue;
    const best = new Map();
    for (const exercise of session.exercises || []) {
      const id = EXERCISE_CATALOGUE.get(exerciseNameKey(exercise.ex)) || exercise.ex;
      if (!id || exInfo(id).noE1) continue;
      const value = bestE1(setsOf(exercise));
      if (value > (best.get(id) || 0)) best.set(id,value);
    }
    for (const [id,value] of best) {
      if (!series.has(id)) series.set(id,[]);
      series.get(id).push({date:session.date,v:value,deload:session.deload});
    }
  }
  return [...series].map(([id,ser]) => ({
    id, ser, best:ser.reduce((a,b) => a.v >= b.v ? a : b),
  }));
}

function weightChart(s){
  const {message} = window.trainingLocale;
  const ser = rollingSeries(S.weights).filter(point => point.date <= today()); if (!ser.length) return '<div class="empty">' + message('progress.noWeights') + '</div>';
  const W = 340, H = 180, pl = 34, pr = 10, pt = 10, pb = 22;
  const start = personalPlan ? ser[0].date : s.startDate, x0 = Math.min(0, daysBetween(start, ser[0].date)), x1 = Math.max(daysBetween(start, today()), 13);
  const ys = ser.map(p => p.kg); let y0 = Math.floor(Math.min(...ys) - 0.5), y1 = Math.ceil(Math.max(...ys) + 0.5); if (y1 - y0 < 2) { y0 -= 1; y1 += 1; }
  const X = d => pl + (daysBetween(start, d) - x0)/(x1 - x0)*(W - pl - pr), Y = v => pt + (y1 - v)/(y1 - y0)*(H - pt - pb);
  let g = '';
  const bx0 = pl + (70 - x0)/(x1 - x0)*(W-pl-pr), bx1 = pl + (84 - x0)/(x1 - x0)*(W-pl-pr);
  if (!personalPlan && x1 > 70 && s.decision !== 'B') g += '<rect class="brkband" x="' + Math.max(pl,bx0).toFixed(1) + '" y="' + pt + '" width="' + Math.max(0, Math.min(W-pr,bx1) - Math.max(pl,bx0)).toFixed(1) + '" height="' + (H-pt-pb) + '"/>';
  const step = (y1 - y0) > 6 ? 2 : 1;
  for (let v = y0; v <= y1; v += step) g += '<line class="grid" x1="' + pl + '" x2="' + (W-pr) + '" y1="' + Y(v).toFixed(1) + '" y2="' + Y(v).toFixed(1) + '"/><text class="axis" x="' + (pl-6) + '" y="' + (Y(v)+3).toFixed(1) + '" text-anchor="end">' + v + '</text>';
  const wStep = x1 - x0 > 120 ? 4 : x1 - x0 > 50 ? 2 : 1;
  if (personalPlan) {
    const step = Math.max(7, Math.ceil(x1 / 35) * 7);
    for (let day = 0; day <= x1; day += step) {
      const date = addDays(start, day);
      g += '<text class="axis" x="' + X(date).toFixed(1) + '" y="' + (H-6) + '" text-anchor="middle">' + dShort(date) + '</text>';
    }
  } else for (let w = 1; (w-1)*7 <= x1; w += wStep) { const xd = (w-1)*7; if (xd < x0) continue; const xx = pl + (xd - x0)/(x1-x0)*(W-pl-pr); g += '<text class="axis" x="' + xx.toFixed(1) + '" y="' + (H-6) + '" text-anchor="middle">' + message('progress.weekPrefix') + w + '</text>'; }
  g += ser.map(p => '<circle class="dot" cx="' + X(p.date).toFixed(1) + '" cy="' + Y(p.kg).toFixed(1) + '" r="2.4"/>').join('');
  const ln = ser.filter(p => p.n >= 3);
  if (ln.length > 1) g += '<polyline class="line" points="' + ln.map(p => X(p.date).toFixed(1) + ',' + Y(p.avg).toFixed(1)).join(' ') + '"/>';
  if (ln.length) { const e = ln[ln.length-1]; g += '<circle class="end" cx="' + X(e.date).toFixed(1) + '" cy="' + Y(e.avg).toFixed(1) + '" r="4"/>'; }
  return '<div class="chart"><svg viewBox="0 0 ' + W + ' ' + H + '" role="img" aria-label="' + message('progress.weightChart') + '">' + g + '</svg></div><p class="small muted">' + message('progress.chartLegend')
    + (!personalPlan && x1 > 70 && s.decision !== 'B' ? ' ' + message('progress.chartBreak') : '') + '</p>';
}
function smallLine(points, cls){
  if (points.length < 2) return '';
  const W = 200, H = 38, xs = points.map(p => p.x), ys = points.map(p => p.y), xa = Math.min(...xs), xb = Math.max(...xs), ya = Math.min(...ys), yb = Math.max(...ys);
  const X = x => 4 + (x - xa)/((xb - xa) || 1)*(W-8), Y = y => 4 + (yb - y)/((yb - ya) || 1)*(H-8);
  const e = points[points.length-1];
  return '<svg viewBox="0 0 ' + W + ' ' + H + '" preserveAspectRatio="none" aria-hidden="true"><polyline class="spark' + (cls||'') + '" points="' + points.map(p => X(p.x).toFixed(1) + ',' + Y(p.y).toFixed(1)).join(' ') + '"/><circle class="sdot" cx="' + X(e.x).toFixed(1) + '" cy="' + Y(e.y).toFixed(1) + '" r="3"/></svg>';
}
function labeledDataTable(label){
  return '<div class="scroll" data-row-label tabindex="0" role="region" aria-label="' + esc(label) + '">';
}
function viewProgress(c){
  const views = {weight:progressWeight, strength:progressStrength, measurements:progressMeasurements};
  return '<div class="page">' + views[currentPane()](c) + '</div>';
}
function progressWeight(c){
  const {message} = window.trainingLocale;
  let h = '<section class="sec"><header><div class="card-h"><h2>' + message('progress.weightHeading')
    + '</h2><button class="btn ghost" data-act="logWeight">' + message('progress.logWeight')
    + '</button></div></header><div class="card">' + weightChart(c.s);
  const weights = weightList(S.weights).reverse(), wf = weightFlags(S.weights);
  const visibleWeights = showAllWeighIns ? weights : weights.slice(0, 12);
  if (visibleWeights.length) h += '<section class="weigh-in-history" data-k="wlist"><h3>' + message('progress.weightHistory',{count:weights.length}) + '</h3>'
    + (weights.length > 12 ? '<button class="btn ghost" data-act="toggleWeighIns" aria-controls="weigh-in-history-entries" aria-expanded="' + showAllWeighIns
      + '">' + (showAllWeighIns ? message('progress.recentWeights') : message('progress.allWeights')) + '</button>' : '')
    + '<div class="list" id="weigh-in-history-entries">' + visibleWeights.map(entry => {
      const source = S.weights[entry.date];
      const stamp = source.localTime ? entry.date + ' · ' + source.localTime : workoutHistoryDate(entry.date);
      return '<div class="li" data-k="w' + esc(entry.date) + '"><div class="main"><span class="num">'
        + fmt(entry.kg,2) + ' ' + message('workout.kg') + '</span> <span class="muted small">' + esc(stamp) + '</span>'
        + (wf[entry.date] != null ? ' <span class="chip warn">' + sgn(wf[entry.date],1) + ' ' + message('progress.outlier') + '</span>' : '')
        + '</div><div class="row weigh-actions"><button class="btn sm ghost" data-act="editWeight" data-id="'
        + esc(entry.date) + '">' + message('workout.edit') + '</button><button class="btn sm quiet" data-act="delWeight" data-id="'
        + esc(entry.date) + '">' + message('workout.delete') + '</button></div></div>';
    }).join('') + '</div></section>';
  h += '</div></section>';
  return h;
}
function inBodyEntries(){
  return Object.values(S.inbody).filter(Boolean).sort((a,b) => b.date.localeCompare(a.date));
}
function progressMeasurements(c){
  const {message} = window.trainingLocale;
  const s = c.s;
  let h = '';
  const bl = Object.values(S.body).filter(Boolean).sort((a,b) => a.date < b.date ? 1 : -1);
  const lastWaist = bl.find(x => x.waist);
  h += '<section class="sec"><header><h2>' + message('progress.measurements') + '</h2><p class="lede">' + message('progress.measureHelp') + '</p></header><div class="card">';
  h += '<div class="fields"><label class="f" for="bDate">' + message('workout.date') + dateField('bDate',fv('bDate', c.t)) + '</label>' + [['bWaist',message('progress.waist')],['bChest',message('muscle.chest')],['bHips',message('progress.hips')],['bNeck',message('progress.neck')],['bArm',message('progress.arm')],['bThigh',message('progress.thigh')]].map(([id,l]) => '<label class="f" for="' + id + '">' + l + ', ' + message('progress.cmField') + '<input id="' + id + '" inputmode="decimal" autocomplete="off" value="' + esc(fv(id)) + '"></label>').join('') + '</div><button class="btn" data-act="saveBody">' + message('progress.saveMeasurement') + '</button>';
  if (lastWaist) h += '<div class="stats"><div class="stat"><span class="k">' + message('progress.waistHeight') + '</span><span class="v">' + fmtF(lastWaist.waist/s.heightCm, 3) + '</span><span class="d">' + message('progress.threshold') + ' ' + dShort(lastWaist.date) + '</span></div><div class="stat"><span class="k">' + message('progress.waist') + '</span><span class="v">' + fmt(lastWaist.waist,1) + ' <small>' + message('progress.cmField') + '</small></span><span class="d">' + message('progress.recorded') + '</span></div></div>';
  const wser = bl.filter(x => x.waist).slice().reverse().map(x => ({ x: daysBetween(s.startDate, x.date), y: x.waist }));
  if (wser.length > 1) h += '<div class="lift"><span class="t">' + message('progress.waistTrend') + '</span>' + smallLine(wser) + '</div>';
  if (bl.length) h += labeledDataTable(message('progress.measurements')) + '<table class="wide"><thead><tr><th>' + message('workout.date') + '</th><th class="n">' + message('progress.waistShort') + '</th><th class="n">' + message('muscle.chest') + '</th><th class="n">' + message('progress.hips') + '</th><th class="n">' + message('progress.neck') + '</th><th class="n">' + message('progress.arm') + '</th><th class="n">' + message('progress.thigh') + '</th><th></th></tr></thead><tbody>' + bl.map(x => '<tr><td>' + dShort(x.date) + '</td>' + ['waist','chest','hips','neck','arm','thigh'].map(k => '<td class="n">' + fmt(x[k],1) + '</td>').join('') + '<td><div class="row weigh-actions"><button class="btn sm ghost" data-act="editBody" data-id="' + esc(x.date) + '">' + message('workout.edit') + '</button><button class="btn sm quiet" data-act="delBody" aria-label="' + message('progress.deleteMeasurement') + '" data-id="' + esc(x.date) + '">✕</button></div></td></tr>').join('') + '</tbody></table></div>';
  h += '</div></section>';
  // inbody
  const il = inBodyEntries();
  h += '<section class="sec" id="inbody"><header><h2>InBody</h2><p class="lede">' + message('progress.scanHelp') + '</p></header><div class="card">';
  h += '<div class="fields"><label class="f" for="iDate">' + message('workout.date')
    + dateField('iDate',fv('iDate', c.t)) + '</label>' + INBODY_FIELDS.map(([id,,label]) =>
      '<label class="f" for="' + id + '">' + esc(message(label)) + '<input id="' + id + '" inputmode="decimal" value="'
      + esc(fv(id)) + '"></label>').join('') + '</div><button class="btn" data-act="saveInbody">' + message('progress.saveScan') + '</button>';
  if (personalPlan) h += '<div class="weight-form inbody-schedule"><label class="f" for="nextInbodyDate">' + message('progress.nextScan')
    + dateField('nextInbodyDate',fv('nextInbodyDate', s.nextInbodyDate)) + '</label>'
    + '<button class="btn ghost" data-act="saveInbodyDate">' + message('progress.saveDate') + '</button></div>';
  if (il.length) h += labeledDataTable('InBody') + '<table class="wide"><thead><tr><th>' + message('workout.date') + '</th><th class="n">' + message('progress.weekShort') + '</th><th class="n">' + message('progress.weight') + '</th><th class="n">' + message('progress.fatPct') + '</th><th class="n">SMM</th><th class="n">FFM</th><th class="n">' + message('progress.fatKg') + '</th><th></th></tr></thead><tbody>' + il.map(x => '<tr><td>' + dShort(x.date) + '</td><td class="n">' + weekOf(x.date, s.startDate) + '</td><td class="n">' + fmt(x.weight,1) + '</td><td class="n">' + fmt(x.pbf,1) + '</td><td class="n">' + fmt(x.smm,1) + '</td><td class="n">' + fmt(x.ffm,1) + '</td><td class="n">' + (x.weight != null && x.pbf != null ? fmt(x.weight*x.pbf/100,1) : '—') + '</td><td><div class="row weigh-actions"><button class="btn sm ghost" data-act="editInbody" data-id="' + esc(x.date)
    + '">' + message('workout.edit') + '</button><button class="btn sm quiet" data-act="delInbody" data-id="' + esc(x.date) + '" aria-label="' + message('progress.deleteScan') + '">✕</button></div></td></tr>').join('') + '</tbody></table></div>';
  else h += '<div class="empty">' + message('progress.noScans') + '</div>';
  const scanTrends = INBODY_FIELDS.slice(1).map(([,key,label]) => ({
    label, points:il.filter(scan => scan.date <= c.t && scan[key] != null).reverse()
      .map(scan => ({x:daysBetween(c.s.startDate,scan.date), y:scan[key]})),
  })).filter(item => item.points.length >= 2);
  if (scanTrends.length) h += '<div class="lifts">' + scanTrends.map(({label,points}) =>
    '<div class="lift"><b>' + esc(message(label)) + '</b><span class="v">' + fmt(points.at(-1).y,1) + ' · '
    + sgn(points.at(-1).y - points[0].y,1) + ' ' + message('progress.since') + '</span>' + smallLine(points) + '</div>').join('') + '</div>';
  h += '</div></section>';
  return h;
}
function progressStrength(c){
  const {message} = window.trainingLocale;
  let h = '<section class="sec"><header><h2>' + message('progress.strength') + '</h2><p class="lede">' + message('progress.strengthHelp') + '</p></header>';
  const recs = strengthProgress(c);
  const lifts = recs.filter(lift => lift.ser.length > 1).sort((a,b) =>
    Number(MAIN_LIFTS.includes(b.id)) - Number(MAIN_LIFTS.includes(a.id)) || b.ser.length - a.ser.length);
  if (!lifts.length) h += '<div class="empty">' + message('progress.needTwo') + '</div>';
  else h += '<div class="lifts">' + lifts.map(({id,ser}) => {
    const first = ser[0], last = ser.at(-1);
    return '<div class="lift">' + exerciseNameButton(id,'t') + '<span class="v">' + fmt(last.v,1)
      + ' ' + message('progress.kgDot') + ' ' + sgn((last.v/first.v-1)*100,1) + message('progress.percentSince') + '</span>'
      + smallLine(ser.map(point => ({x:daysBetween(first.date,point.date), y:point.v}))) + '</div>';
  }).join('') + '</div>';
  h += '</section>';
  if (recs.length || doneSessions(S.sessions).some(session => countDone(session) > 0)) {
    h += '<section class="sec"><header><div class="card-h"><h2>' + message('progress.records') + '</h2>'
      + '<button type="button" class="btn ghost" data-act="exerciseIndex">' + message('progress.exerciseHistory') + '</button></div>';
    if (recs.length) {
      h += '<p class="lede">' + message('progress.bestEstimate') + '</p></header><div class="card flat"><div class="list">'
        + recs.sort((a,b) => b.best.v - a.best.v).map(r =>
          '<button type="button" class="li exercise-record" data-act="exerciseHistory" data-id="' + esc(r.id) + '">' + exerciseThumbnail(r.id) + '<span class="main"><span class="t" translate="no">'
          + esc(exerciseDetailName(r.id)) + '</span><span class="s">' + dShort(r.best.date) + ' · ' + (r.ser.length === 1 ? message('progress.oneWorkout') : message('progress.workout',{count:r.ser.length})) + '</span></span>'
          + '<span class="record-value">' + fmt(r.best.v,1) + ' ' + message('workout.kg') + '</span></button>').join('') + '</div></div>';
    } else {
      h += '</header>';
    }
    h += '</section>';
  }
  return h;
}
/* ---------- PROGRAM ---------- */
function routineExercises(day, settings, week){
  const rows = [], notes = [];
  for (const block of planBlocks(day, settings)) {
    const grouped = block.members.length > 1;
    block.members.forEach((slot, index) => {
      const id = effId(slot.id, settings), info = exInfo(id);
      const rx = rxFor(holdPrescription(slot,info),week,settings);
      const label = block.letter + (grouped ? index + 1 : '');
      const range = rx.lo === rx.hi ? rx.lo : rx.lo + '–' + rx.hi;
      const unit = info.unit === 's' ? (info.ps ? ' վրկ/կողմ' : ' վրկ') : info.unit === 'm' ? ' մ' : info.unit === 'side' ? '/կողմ' : '';
      const effort = rx.rlo == null ? '' : ' · RIR ' + (rx.rlo === rx.rhi ? rx.rlo : rx.rlo + '–' + rx.rhi);
      const transition = grouped && index < block.members.length - 1;
      const rest = transition ? 'Անցում ' + restTxt(block.meta.go) : 'Հանգիստ ' + restTxt(grouped ? block.meta.rest : rx.rest);
      const method = [
        grouped && index === 0 ? GT[block.meta.t] : '',
        rx.drop ? 'Drop set' : '',
        grouped && slot.ser ? 'սուպերսերիա' : '',
      ].filter(Boolean);
      rows.push(exercisePreviewRow(id,label,rx.sets + ' × ' + range + unit + effort + ' · ' + rest,method));
      const alternatives = (ALTS[slot.id] || []).filter(alternative => alternative !== id);
      if (slot.why || id !== slot.id || alternatives.length) {
        notes.push('<li><b translate="no">' + esc(exerciseDetailName(id)) + '</b>'
          + (id !== slot.id ? '<p>Փոխարինում է ' + exerciseIdentity(slot.id) + '</p>' : '')
          + (slot.why ? '<p>' + esc(slot.why) + '</p>' : '')
          + (alternatives.length ? '<p>Փոխարինողներ՝</p><div class="routine-alternatives">'
            + alternatives.map(alternative => exerciseNameButton(alternative)).join('') + '</div>' : '') + '</li>');
      }
    });
  }
  return '<ol class="exercise-preview-list">' + rows.join('') + '</ol>'
    + (notes.length ? '<details class="routine-notes"><summary>Նշումներ և փոխարինողներ</summary><ul>' + notes.join('') + '</ul></details>' : '');
}
