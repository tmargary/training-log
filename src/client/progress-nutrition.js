/* ---------- PROGRESS ---------- */
let showAllWeighIns = false;
const BODY_FIELDS = [['bWaist','waist'],['bChest','chest'],['bHips','hips'],['bNeck','neck'],['bArm','arm'],['bThigh','thigh']];

const INBODY_FIELDS = [
  ['iW','weight','health.weightKg'], ['iPbf','pbf','progress.fatPercent'],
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
function personalWeeklyWeight(c){
  const {message} = window.trainingLocale;
  const byWeek = new Map();
  for (const entry of weightList(S.weights)) {
    if (entry.date > c.t) break;
    const week = Math.floor(daysBetween(c.s.startDate, entry.date) / 7) + 1;
    if (!byWeek.has(week)) byWeek.set(week, []);
    byWeek.get(week).push(entry.kg);
  }
  if (!byWeek.size) return '';
  const trend = trendWindow(S.weights, c.s, c.t, addDays(c.t, -(TREND.win-1)));
  return '<div class="scroll"><table class="weekly-weight"><thead><tr><th>' + message('progress.week') + '</th><th>' + message('progress.phase') + '</th>'
    + '<th class="n">' + message('progress.weighIns') + '</th><th class="n">' + message('progress.averageKg') + '</th></tr></thead><tbody>'
    + [...byWeek].reverse().map(([week, entries]) => {
      const start = weekStart(week, c.s.startDate), end = addDays(start, 6);
      return '<tr><td>' + dShort(start) + '–' + dShort(end) + '</td><td>' + esc(window.trainingLocale.text(personalPhase(week)))
        + '</td><td class="n">' + entries.length + '</td><td class="n">' + fmtF(mean(entries),1) + '</td></tr>';
    }).join('') + '</tbody></table></div>'
    + (trend.enough ? '<p class="small muted">' + message('progress.trendLabel') + ' ' + sgn(trend.kgWk,2) + ' ' + message('progress.kgWeek')
      + (trend.se > TREND.maxSe ? ' ' + message('progress.variable') : '') + '</p>' : '');
}

function viewProgress(c){
  const views = {weight:progressWeight, strength:progressStrength, measurements:progressMeasurements, health:healthProgress};
  return '<div class="page">' + views[currentPane()](c) + '</div>';
}
function progressWeight(c){
  const {message} = window.trainingLocale;
  const s = c.s, ev = personalPlan ? null : evaluate(s, S.weights, c.t);
  let h = '<section class="sec"><header><div class="card-h"><h2>' + message('progress.weightHeading') + '</h2><button class="btn ghost" data-act="logWeight">' + message('progress.logWeight') + '</button></div></header><div class="card">' + weightChart(s);
  if (personalPlan) h += personalWeeklyWeight(c);
  else if (ev.rows.length) {
    h += '<div class="scroll"><table class="wide"><thead><tr><th>' + message('progress.weekShort') + '</th><th>' + message('progress.phase') + '</th><th class="n">' + message('progress.weighIns') + '</th><th class="n">' + message('progress.average') + '</th><th class="n">' + message('progress.weeklyTrend') + '</th><th>' + message('progress.assessment') + '</th></tr></thead><tbody>';
    const ST = { ok:['good',message('progress.onTarget')], slow:['warn',message('progress.slow')], fast:['stop',message('progress.fast')], water:['', message('progress.water')], maint:['slate',message('progress.maintenance')], base:['slate',message('progress.baseline')], few:['', message('progress.few')], noisy:['', message('progress.noisy')] };
    h += ev.rows.slice().reverse().map(r => '<tr><td class="n">' + r.w + '</td><td>' + esc(window.trainingLocale.text(PH[r.phase].s)) + '</td><td class="n">' + r.nw + '</td><td class="n">' + fmtF(r.mean,1) + '</td><td class="n">' + (r.pct != null && r.n >= 3 ? sgn(r.pct,2) + ' ±' + fmtF(r.se,2) : '—') + '</td><td><span class="chip ' + (ST[r.status]||ST.few)[0] + '">' + (ST[r.status]||ST.few)[1] + '</span></td></tr>').join('');
    h += '</tbody></table></div><p class="small muted">' + message('progress.trendHelp') + '</p>';
  }
  const weights = weightList(S.weights).reverse(), wf = weightFlags(S.weights);
  const visibleWeights = showAllWeighIns ? weights : weights.slice(0, 12);
  if (visibleWeights.length) h += '<details class="note" data-k="wlist"><summary>' + message('progress.weightHistory',{count:weights.length}) + '</summary>'
    + (weights.length > 12 ? '<button class="btn ghost" data-act="toggleWeighIns" aria-expanded="' + showAllWeighIns
      + '">' + (showAllWeighIns ? message('progress.recentWeights') : message('progress.allWeights')) + '</button>' : '')
    + '<div class="list">' + visibleWeights.map(entry => {
      const source = S.weights[entry.date];
      const stamp = source.localTime ? entry.date + ' · ' + source.localTime : workoutHistoryDate(entry.date);
      return '<div class="li" data-k="w' + esc(entry.date) + '"><div class="main"><span class="num">'
        + fmt(entry.kg,2) + ' ' + message('workout.kg') + '</span> <span class="muted small">' + esc(stamp) + '</span>'
        + (wf[entry.date] != null ? ' <span class="chip warn">' + sgn(wf[entry.date],1) + ' ' + message('progress.outlier') + '</span>' : '')
        + '</div><div class="row weigh-actions"><button class="btn sm ghost" data-act="editWeight" data-id="'
        + esc(entry.date) + '">' + message('workout.edit') + '</button><button class="btn sm quiet" data-act="delWeight" data-id="'
        + esc(entry.date) + '">' + message('workout.delete') + '</button></div></div>';
    }).join('') + '</div></details>';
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
  if (bl.length) h += '<div class="scroll"><table class="wide"><thead><tr><th>' + message('workout.date') + '</th><th class="n">' + message('progress.waistShort') + '</th><th class="n">' + message('muscle.chest') + '</th><th class="n">' + message('progress.hips') + '</th><th class="n">' + message('progress.neck') + '</th><th class="n">' + message('progress.arm') + '</th><th class="n">' + message('progress.thigh') + '</th><th></th></tr></thead><tbody>' + bl.map(x => '<tr><td>' + dShort(x.date) + '</td>' + ['waist','chest','hips','neck','arm','thigh'].map(k => '<td class="n">' + fmt(x[k],1) + '</td>').join('') + '<td><div class="row weigh-actions"><button class="btn sm ghost" data-act="editBody" data-id="' + esc(x.date) + '">' + message('workout.edit') + '</button><button class="btn sm quiet" data-act="delBody" aria-label="' + message('progress.deleteMeasurement') + '" data-id="' + esc(x.date) + '">✕</button></div></td></tr>').join('') + '</tbody></table></div>';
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
  if (il.length) h += '<div class="scroll"><table class="wide"><thead><tr><th>' + message('workout.date') + '</th><th class="n">' + message('progress.weekShort') + '</th><th class="n">' + message('progress.weight') + '</th><th class="n">' + message('progress.fatPct') + '</th><th class="n">SMM</th><th class="n">FFM</th><th class="n">' + message('progress.fatKg') + '</th><th></th></tr></thead><tbody>' + il.map(x => '<tr><td>' + dShort(x.date) + '</td><td class="n">' + weekOf(x.date, s.startDate) + '</td><td class="n">' + fmt(x.weight,1) + '</td><td class="n">' + fmt(x.pbf,1) + '</td><td class="n">' + fmt(x.smm,1) + '</td><td class="n">' + fmt(x.ffm,1) + '</td><td class="n">' + (x.weight != null && x.pbf != null ? fmt(x.weight*x.pbf/100,1) : '—') + '</td><td><div class="row weigh-actions"><button class="btn sm ghost" data-act="editInbody" data-id="' + esc(x.date)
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
/* ---------- FOOD ---------- */
const PORTION_GUIDE = [
  ['palms','palm','nutrition.palms','nutrition.proteinFoods','nutrition.eggsMeatFishYogurtTofu'],
  ['cups','cup','nutrition.cuppedHands','nutrition.carbFoods','nutrition.riceOatsPotatoesFruit'],
  ['thumbs','thumb','nutrition.thumbs','nutrition.fatFoods','nutrition.oilNutsSeeds'],
  ['fists','fist','nutrition.fists','nutrition.vegetables','nutrition.cucumbersPeppersLeafyGreens'],
];
const EVENT_LABELS = {
  sick:'nutrition.illness', travel:'nutrition.travel',
  creatine_start:'nutrition.startedCreatine', creatine_stop:'nutrition.stoppedCreatine',
};

function mealSplit(targets,columns = PORTION_GUIDE){
  const weights = [[2,2,1,2],[2,2,2,2],[1,2,1,2],[1,2,0,2]];
  const meals = [[],[],[],[]];
  columns.forEach(([key], index) => {
    if (targets[key] == null) { meals.forEach(meal => meal.push(null)); return; }
    const factor = Number.isInteger(targets[key]*2) ? 2 : 100;
    const units = Math.round(targets[key]*factor), split = weights[index];
    const total = split.reduce((sum,weight) => sum + weight,0);
    const values = split.map(weight => units * weight / total);
    const rounded = values.map(Math.floor);
    const remainder = units - rounded.reduce((sum,value) => sum + value,0);
    const order = values.map((value,i) => i).sort((a,b) => (values[b]-rounded[b])-(values[a]-rounded[a]));
    order.slice(0,remainder).forEach(i => rounded[i]++);
    meals.forEach((meal,i) => meal.push(rounded[i]/factor));
  });
  return meals;
}

function foodDetails(c, targets, pane){
  const {message} = window.trainingLocale;
  const weighIns = weightList(S.weights).filter(entry => entry.date <= c.t && daysBetween(entry.date,c.t) < 14);
  const average = mean(weighIns.map(entry => entry.kg));
  const delta = targets.kcal != null && targets.maintenance != null ? targets.kcal - targets.maintenance : null;
  const macros = PORTION_GUIDE.every(([key]) => targets[key] != null)
    ? ['k','p','c','f'].map(metric => Math.round(PORTION_GUIDE.reduce((sum,[key,portion]) => sum + targets[key]*PN[portion][metric],0)))
    : null;
  const reviewWeek = c.wk - 1;
  const trend = reviewWeek > 0 ? trendWindow(S.weights,c.s,addDays(weekStart(reviewWeek,c.s.startDate),6),c.s.startDate) : null;
  const status = !trend?.enough ? message('nutrition.moreWeighInsNeededForA') : trend.se > TREND.maxSe
    ? message('nutrition.highVariability') : message('nutrition.trendAvailable');
  const stats = '<div class="stats">'
    + progressStat(message('nutrition.maintenanceEstimateKcal'), fmt(targets.maintenance,0),
      delta === null ? message('nutrition.manuallyEntered') : message('nutrition.targetDifference') + ' · ' + sgn(delta,0) + ' ' + message('nutrition.kcal'))
    + progressStat(message('nutrition.fortnightAverage'), average === null ? '—' : fmtF(average,1) + ' ' + message('workout.kg'), weighIns.length + ' ' + message('nutrition.weighIns'))
    + '</div>';
  const grams = c.s.nutritionDisplay === 'grams';
  const columns = grams ? MACRO_FIELDS.map(([key,label])=>[key,null,label]) : PORTION_GUIDE;
  const viewMode = '<div class="seg" role="group" aria-label="' + message('nutrition.nutritionDisplayMode') + '">'
    + '<button data-act="nutritionDisplay" data-unit="hand" aria-pressed="' + !grams + '">' + message('nutrition.handPortions') + '</button>'
    + '<button data-act="nutritionDisplay" data-unit="grams" aria-pressed="' + grams + '">' + message('nutrition.grams') + '</button></div>';
  const hasPortions = columns.some(([key]) => targets[key] != null);
  const mealTable = !hasPortions ? '<p class="muted">' + (grams ? message('nutrition.emptyGrams') : message('nutrition.emptyPortions')) + '</p>'
    : '<div class="scroll"><table class="meal-table"><thead><tr><th>' + message('nutrition.nutrition') + '</th>'
      + columns.map(([,,label]) => '<th class="n">' + message(label) + '</th>').join('') + '</tr></thead><tbody>'
      + mealSplit(targets,columns).map((meal,i) => '<tr><th scope="row">'
        + [message('nutrition.breakfast'),message('nutrition.lunch'),message('nutrition.aroundYourWorkout'),message('nutrition.dinner')][i] + '</th>'
        + meal.map(value => '<td class="n">' + fmt(value,2) + '</td>').join('') + '</tr>').join('')
      + '</tbody><tfoot><tr><th>' + message('nutrition.total') + '</th>' + columns.map(([key]) => '<td class="n">'
        + fmt(targets[key],2) + '</td>').join('') + '</tr></tfoot></table></div>';
  const changes = (c.s.nutritionChanges || []).slice().reverse();
  const evt = eventsOf(c.s);
  const meals = '<section class="card today-nutrition" data-k="food-summary"><h2>' + message('nutrition.nutritionSummary') + '</h2>' + viewMode + nutritionSummary(targets,c.s.nutritionDisplay)
    + (!grams && macros ? '<p class="small muted">' + message('nutrition.estimatedFromHandPortions') + ' · ' + macros[0] + ' ' + message('nutrition.kcal') + ' · '
      + macros[1] + ' ' + message('nutrition.gProtein') + ' · ' + macros[2] + ' ' + message('nutrition.gCarbohydrate') + ' · ' + macros[3] + ' ' + message('nutrition.gFat') + '</p>' : '')
    + stats + '</section><section class="card" data-k="meal-split"><h2>' + message('nutrition.dailyMealBreakdown') + '</h2>'
    + '<p class="small muted">' + message('nutrition.exampleSplit') + '</p>' + mealTable
    + '</section>';
  const check = '<section class="card" data-k="food-check"><h2>' + message('nutrition.weeklyCheckIn') + '</h2><b>' + status + '</b>'
    + (trend ? '<p class="small muted">' + message('progress.week') + ' ' + reviewWeek + ' · ' + trend.n + ' ' + message('nutrition.weighIns')
      + (trend.enough ? ' · ' + sgn(trend.pct,2) + ' ± ' + fmtF(trend.se,2) + ' ' + message('nutrition.wk') : '')
      + (trend.excl ? ' · ' + message('nutrition.excludedWeighIns') + ' · ' + trend.excl : '') + '</p>' : '')
    + '<details class="note" data-k="trend-method"><summary>' + message('nutrition.howTheTrendIsCalculated') + '</summary>'
    + '<p class="small muted">' + message('nutrition.trendMethod') + '</p>'
    + '<p class="small muted">' + message('nutrition.weighInGuidance') + '</p></details></section>'
    + '<section class="card" data-k="food-events"><h2>' + message('nutrition.eventsAffectingWeighIns') + '</h2><div class="fields">'
    + '<label class="f">' + message('nutrition.type') + '<select id="evType">' + Object.entries(EVENT_LABELS).map(([key,label]) =>
      '<option value="' + key + '"' + (fv('evType','sick') === key ? ' selected' : '') + '>' + message(label) + '</option>').join('')
    + '</select></label><label class="f" for="evDate">' + message('workout.date') + dateField('evDate',fv('evDate',c.t))
    + '</label></div><button class="btn ghost" data-act="addEvent">' + message('nutrition.logEvent') + '</button>'
    + (evt.length ? '<div class="list">' + evt.map((event,index) => '<div class="li"><span>' + message(EVENT_LABELS[event.type])
      + ' · ' + dShort(event.date) + '</span><button class="btn sm quiet" data-act="delEvent" data-i="' + index
      + '">' + message('workout.delete') + '</button></div>').join('') + '</div>' : '') + '</section>';
  const targetHistory = '<details class="card" data-k="target-history"><summary>' + message('nutrition.targetChangeHistory') + '</summary>'
    + (changes.length ? '<div class="scroll"><table><thead><tr><th>' + message('workout.date') + '</th>'
      + NUTRITION_FIELDS.map(([,label]) => '<th class="n">' + message(label) + '</th>').join('') + '</tr></thead><tbody>'
      + changes.map(entry => '<tr><td>' + esc(entry.date) + '</td>' + NUTRITION_FIELDS.map(([key]) =>
        '<td class="n">' + fmt(entry.targets?.[key],2) + '</td>').join('') + '</tr>').join('')
      + '</tbody></table></div>' : '<p class="muted">' + message('nutrition.noChangesYet') + '</p>') + '</details>';
  const portionGuide = '<details class="card" data-k="portion-guide"><summary>' + message('nutrition.handPortionGuide') + '</summary>'
    + '<div class="scroll"><table><thead><tr><th>' + message('nutrition.portion') + '</th><th class="n">' + message('nutrition.approxKcal') + '</th><th>' + message('nutrition.examples') + '</th></tr></thead><tbody>'
    + PORTION_GUIDE.map(([,portion,label,group,examples]) => '<tr><th scope="row">' + message(label) + ' · ' + message(group)
      + '</th><td class="n">' + PN[portion].k + '</td><td>' + message(examples) + '</td></tr>').join('')
    + '</tbody></table></div><p class="small muted">' + message('nutrition.estimatesVaryByFoodAndServing') + '</p>'
    + '<a href="https://www.precisionnutrition.com/hand-portion-faq" rel="noopener">Precision Nutrition</a></details>';
  return pane === 'targets' ? targetHistory : pane === 'checkin' ? check : meals + portionGuide;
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
