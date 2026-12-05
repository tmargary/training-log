/* ---------- PROGRESS ---------- */
const BODY_FIELDS = [['bWaist','waist'],['bChest','chest'],['bHips','hips'],['bNeck','neck'],['bArm','arm'],['bThigh','thigh']];

function weightChart(s){
  const ser = rollingSeries(S.weights).filter(point => point.date <= today()); if (!ser.length) return '<div class="empty">Կշիռ դեռ գրանցված չէ։ Գրիր այն մարզման էջում («Կշիռ դահլիճում») կամ «Այսօր» էջից։</div>';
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
  } else for (let w = 1; (w-1)*7 <= x1; w += wStep) { const xd = (w-1)*7; if (xd < x0) continue; const xx = pl + (xd - x0)/(x1-x0)*(W-pl-pr); g += '<text class="axis" x="' + xx.toFixed(1) + '" y="' + (H-6) + '" text-anchor="middle">Շ' + w + '</text>'; }
  g += ser.map(p => '<circle class="dot" cx="' + X(p.date).toFixed(1) + '" cy="' + Y(p.kg).toFixed(1) + '" r="2.4"/>').join('');
  const ln = ser.filter(p => p.n >= 3);
  if (ln.length > 1) g += '<polyline class="line" points="' + ln.map(p => X(p.date).toFixed(1) + ',' + Y(p.avg).toFixed(1)).join(' ') + '"/>';
  if (ln.length) { const e = ln[ln.length-1]; g += '<circle class="end" cx="' + X(e.date).toFixed(1) + '" cy="' + Y(e.avg).toFixed(1) + '" r="4"/>'; }
  return '<div class="chart"><svg viewBox="0 0 ' + W + ' ' + H + '" role="img" aria-label="Կշռի գրաֆիկ. կետերը՝ կշռումներ, գիծը՝ 14-օրյա միջին">' + g + '</svg></div><p class="small muted">Կետերը՝ կշռումներ, գիծը՝ 14-օրյա սահող միջին (3+ կշռումից)։'
    + (!personalPlan && x1 > 70 && s.decision !== 'B' ? ' Դեղին գոտին՝ տոների դադարը։' : '') + '</p>';
}
function smallLine(points, cls){
  if (points.length < 2) return '';
  const W = 200, H = 38, xs = points.map(p => p.x), ys = points.map(p => p.y), xa = Math.min(...xs), xb = Math.max(...xs), ya = Math.min(...ys), yb = Math.max(...ys);
  const X = x => 4 + (x - xa)/((xb - xa) || 1)*(W-8), Y = y => 4 + (yb - y)/((yb - ya) || 1)*(H-8);
  const e = points[points.length-1];
  return '<svg viewBox="0 0 ' + W + ' ' + H + '" preserveAspectRatio="none" aria-hidden="true"><polyline class="spark' + (cls||'') + '" points="' + points.map(p => X(p.x).toFixed(1) + ',' + Y(p.y).toFixed(1)).join(' ') + '"/><circle class="sdot" cx="' + X(e.x).toFixed(1) + '" cy="' + Y(e.y).toFixed(1) + '" r="3"/></svg>';
}
function personalWeeklyWeight(c){
  const byWeek = new Map();
  for (const entry of weightList(S.weights)) {
    if (entry.date > c.t) break;
    const week = Math.floor(daysBetween(c.s.startDate, entry.date) / 7) + 1;
    if (!byWeek.has(week)) byWeek.set(week, []);
    byWeek.get(week).push(entry.kg);
  }
  if (!byWeek.size) return '';
  const trend = trendWindow(S.weights, c.s, c.t, addDays(c.t, -(TREND.win-1)));
  return '<div class="scroll"><table class="weekly-weight"><thead><tr><th>Շաբաթ</th><th>Փուլ</th>'
    + '<th class="n">Կշռ.</th><th class="n">Միջին, կգ</th></tr></thead><tbody>'
    + [...byWeek].reverse().map(([week, entries]) => {
      const start = weekStart(week, c.s.startDate), end = addDays(start, 6);
      return '<tr><td>' + dShort(start) + '–' + dShort(end) + '</td><td>' + esc(personalPhase(week))
        + '</td><td class="n">' + entries.length + '</td><td class="n">' + fmtF(mean(entries),1) + '</td></tr>';
    }).join('') + '</tbody></table></div>'
    + (trend.enough ? '<p class="small muted">28-օրյա միտում · ' + sgn(trend.kgWk,2) + ' կգ/շաբաթ'
      + (trend.se > TREND.maxSe ? ' · Բարձր տատանում' : '') + '</p>' : '');
}

function viewProgress(c){
  const s = c.s, ev = personalPlan ? null : evaluate(s, S.weights, c.t);
  let h = '<div class="page">';
  // weight
  h += '<section class="sec"><header><span class="eyebrow">Առաջընթաց</span><h2>Կշիռ և շաբաթական միջիններ</h2></header><div class="card">' + weightChart(s);
  if (personalPlan) h += personalWeeklyWeight(c);
  else if (ev.rows.length) {
    h += '<div class="scroll"><table class="wide"><thead><tr><th>Շաբ.</th><th>Փուլ</th><th class="n">Կշռ.</th><th class="n">Միջին</th><th class="n">Միտում, %/շաբ</th><th>Գնահատ.</th></tr></thead><tbody>';
    const ST = { ok:['good','թիրախում'], slow:['warn','դանդաղ'], fast:['stop','արագ'], water:['', 'ջուր (չի հաշվվում)'], maint:['slate','պահպանում'], base:['slate','Բլոկ 0'], few:['', 'քիչ տվյալ'], noisy:['', 'աղմկոտ'] };
    h += ev.rows.slice().reverse().map(r => '<tr><td class="n">' + r.w + '</td><td>' + PH[r.phase].s + '</td><td class="n">' + r.nw + '</td><td class="n">' + fmtF(r.mean,1) + '</td><td class="n">' + (r.pct != null && r.n >= 3 ? sgn(r.pct,2) + ' ±' + fmtF(r.se,2) : '—') + '</td><td><span class="chip ' + (ST[r.status]||ST.few)[0] + '">' + (ST[r.status]||ST.few)[1] + '</span></td></tr>').join('');
    h += '</tbody></table></div><p class="small muted">Միտումը՝ վերջին ≤ 28 օրվա կշռումների գծային ռեգրեսիա (առանց դեֆիցիտի առաջին շաբաթի և նշված իրադարձությունների)։ «±»-ը թեքության ստանդարտ սխալն է. «աղմկոտ»՝ եթե այն > 0,30%։</p>';
  }
  const wl = weightList(S.weights).slice(-12).reverse(), wf = weightFlags(S.weights);
  if (wl.length) h += '<details class="note" data-k="wlist"><summary>Վերջին կշռումները (' + wl.length + ')</summary><div class="list">' + wl.map(e => '<div class="li" data-k="w' + e.date + '"><div class="main"><span class="num">' + fmtF(e.kg,1) + ' կգ</span> <span class="muted small">' + dWd(e.date) + '</span>' + (wf[e.date] != null ? ' <span class="chip warn">' + sgn(wf[e.date],1) + ' կգ հարևաններից. սխա՞լ է</span>' : '') + '</div><div class="row weigh-actions"><button class="btn sm ghost" data-act="editWeight" data-id="' + esc(e.date) + '">Խմբագրել</button><button class="btn sm quiet" data-act="delWeight" data-id="' + esc(e.date) + '">Ջնջել</button></div></div>').join('') + '</div></details>';
  h += '</div></section>';
  // measurements
  const bl = Object.values(S.body).filter(Boolean).sort((a,b) => a.date < b.date ? 1 : -1);
  const lastWaist = bl.find(x => x.waist);
  h += '<section class="sec"><header><h2>Գոտկատեղ և չափումներ</h2><p class="lede">Գոտկատեղը՝ ամեն շաբաթ նույն առավոտ, պորտի մակարդակում, հանգիստ արտաշնչման վերջում։ Մնացածը՝ InBody-ի շաբաթներին։</p></header><div class="card">';
  h += '<div class="fields"><label class="f" for="bDate">Ամսաթիվ<input type="date" id="bDate" value="' + esc(fv('bDate', c.t)) + '"></label>' + [['bWaist','Գոտկատեղ'],['bChest','Կուրծք'],['bHips','Կոնք'],['bNeck','Պարանոց'],['bArm','Բազուկ'],['bThigh','Ազդր']].map(([id,l]) => '<label class="f" for="' + id + '">' + l + ', սմ<input id="' + id + '" inputmode="decimal" autocomplete="off" value="' + esc(fv(id)) + '"></label>').join('') + '</div><button class="btn" data-act="saveBody">Պահել չափումը</button>';
  if (lastWaist) h += '<div class="stats"><div class="stat"><span class="k">Գոտկատեղ / հասակ</span><span class="v">' + fmtF(lastWaist.waist/s.heightCm, 3) + '</span><span class="d">շեմը՝ 0,500 · ' + dShort(lastWaist.date) + '</span></div><div class="stat"><span class="k">Գոտկատեղ</span><span class="v">' + fmt(lastWaist.waist,1) + ' <small>սմ</small></span><span class="d">գրանցված չափում</span></div></div>';
  const wser = bl.filter(x => x.waist).slice().reverse().map(x => ({ x: daysBetween(s.startDate, x.date), y: x.waist }));
  if (wser.length > 1) h += '<div class="lift"><span class="t">Գոտկատեղի միտում</span>' + smallLine(wser) + '</div>';
  if (bl.length) h += '<div class="scroll"><table class="wide"><thead><tr><th>Ամսաթիվ</th><th class="n">Գոտկ.</th><th class="n">Կուրծք</th><th class="n">Կոնք</th><th class="n">Պարանոց</th><th class="n">Բազուկ</th><th class="n">Ազդր</th><th></th></tr></thead><tbody>' + bl.map(x => '<tr><td>' + dShort(x.date) + '</td>' + ['waist','chest','hips','neck','arm','thigh'].map(k => '<td class="n">' + fmt(x[k],1) + '</td>').join('') + '<td><div class="row weigh-actions"><button class="btn sm ghost" data-act="editBody" data-id="' + esc(x.date) + '">Խմբագրել</button><button class="btn sm quiet" data-act="delBody" aria-label="Ջնջել չափումը" data-id="' + esc(x.date) + '">✕</button></div></td></tr>').join('') + '</tbody></table></div>';
  h += '</div></section>';
  // inbody
  const il = Object.values(S.inbody).filter(Boolean).sort((a,b) => a.date < b.date ? 1 : -1);
  h += '<section class="sec"><header><h2>InBody</h2><p class="lede">Գրանցիր, եթե չափել ես։</p></header><div class="card">';
  h += '<div class="fields"><label class="f" for="iDate">Ամսաթիվ<input type="date" id="iDate" value="' + esc(fv('iDate', c.t)) + '"></label><label class="f" for="iW">Քաշ, կգ<input id="iW" inputmode="decimal" value="' + esc(fv('iW')) + '"></label><label class="f" for="iPbf">Ճարպ, %<input id="iPbf" inputmode="decimal" value="' + esc(fv('iPbf')) + '"></label><label class="f" for="iSmm">Կմախքային մկան (SMM), կգ<input id="iSmm" inputmode="decimal" value="' + esc(fv('iSmm')) + '"></label><label class="f" for="iFfm">Ոչ-ճարպային (FFM), կգ<input id="iFfm" inputmode="decimal" value="' + esc(fv('iFfm')) + '"></label></div><button class="btn" data-act="saveInbody">Պահել InBody-ն</button>';
  if (personalPlan) h += '<div class="weight-form inbody-schedule"><label class="f" for="nextInbodyDate">Հաջորդ InBody-ի ամսաթիվը'
    + '<input type="date" id="nextInbodyDate" value="' + esc(fv('nextInbodyDate', s.nextInbodyDate)) + '"></label>'
    + '<button class="btn ghost" data-act="saveInbodyDate">Պահել ամսաթիվը</button></div>';
  if (il.length) h += '<div class="scroll"><table class="wide"><thead><tr><th>Ամսաթիվ</th><th class="n">Շաբ.</th><th class="n">Քաշ</th><th class="n">Ճարպ %</th><th class="n">SMM</th><th class="n">FFM</th><th class="n">Ճարպ, կգ</th><th></th></tr></thead><tbody>' + il.map(x => '<tr><td>' + dShort(x.date) + '</td><td class="n">' + weekOf(x.date, s.startDate) + '</td><td class="n">' + fmt(x.weight,1) + '</td><td class="n">' + fmt(x.pbf,1) + '</td><td class="n">' + fmt(x.smm,1) + '</td><td class="n">' + fmt(x.ffm,1) + '</td><td class="n">' + (x.weight && x.pbf ? fmt(x.weight*x.pbf/100,1) : '—') + '</td><td><button class="btn sm quiet" data-act="delInbody" data-id="' + x.date + '">✕</button></td></tr>').join('') + '</tbody></table></div>';
  else h += '<div class="empty">InBody դեռ գրանցված չէ։</div>';
  h += '</div></section>';
  // strength
  h += '<section class="sec"><header><h2>Ուժ (e1RM)</h2><p class="lede">Գնահատված 1 կրկնության առավելագույնը՝ ամեն սեթից (Epley + RIR)։ Դեֆիցիտում նպատակը հարթ կամ աճող գիծն է. դա մկանի պահպանման ամենահասանելի ցուցիչն է։</p></header>';
  const lifts = MAIN_LIFTS.map(id => ({ id, ser: liftSeries(id, S.sessions) })).filter(x => x.ser.length);
  if (!lifts.length) h += '<div class="empty">Գրաֆիկները կհայտնվեն առաջին ավարտված մարզումներից հետո։</div>';
  else h += '<div class="lifts">' + lifts.map(x => { const f = x.ser[0].v, l = x.ser[x.ser.length-1].v; return '<div class="lift">' + exerciseNameButton(x.id, 't') + '<span class="v">' + fmt(l,1) + ' կգ · ' + (x.ser.length > 1 ? sgn((l/f-1)*100,1) + '% սկզբից' : 'առաջին չափում') + '</span>' + smallLine(x.ser.map((p,i) => ({ x:i, y:p.v }))) + '</div>'; }).join('') + '</div>';
  h += '</section>';
  const recs = [];
  for (const id of Object.keys(EX)) { if (EX[id].noE1) continue; const ser = liftSeries(id, S.sessions); if (!ser.length) continue; let best = ser[0]; for (const p of ser) if (p.v > best.v) best = p; recs.push({ id, best, n: ser.length }); }
  if (recs.length || doneSessions(S.sessions).some(session => countDone(session) > 0)) {
    h += '<section class="sec"><header><div class="card-h"><h2>Ռեկորդներ</h2>'
      + '<button type="button" class="btn ghost" data-act="exerciseIndex">Վարժությունների պատմություն</button></div>';
    if (recs.length) {
      h += '<p class="lede">Լավագույն e1RM-ը յուրաքանչյուր վարժությունում։</p></header><div class="card flat"><div class="list">'
        + recs.sort((a,b) => b.best.v - a.best.v).map(r =>
          '<button type="button" class="li exercise-record" data-act="exerciseGuide" data-id="' + esc(r.id) + '"><span class="main"><span class="t">'
          + esc(exInfo(r.id).en) + '</span><span class="s">' + dShort(r.best.date) + ' · ' + r.n + ' մարզում</span></span>'
          + '<span class="record-value">' + fmt(r.best.v,1) + ' կգ</span></button>').join('') + '</div></div>';
    } else {
      h += '</header>';
    }
    h += '</section>';
  }
  // decision
  if (!personalPlan) return h + '</div>';
  return h + '</div>';
}
/* ---------- FOOD ---------- */
function mealSplit(tg){
  const W = [[2,2,1,2],[2,2,2,2],[1,2,1,2],[1,2,0,2]];
  const keys = ['palms','cups','thumbs','fists'], out = [[],[],[],[]];
  keys.forEach((k, ki) => {
    const base = W[ki], tot = base.reduce((a,b) => a+b, 0); let arr = base.map(b => rHalf(tg[k]*b/tot));
    let diff = rHalf(tg[k] - arr.reduce((a,b) => a+b, 0)); let i = 3;
    while (Math.abs(diff) >= 0.5 && i >= 0) { if (base[i] > 0 && arr[i] + Math.sign(diff)*0.5 >= 0) { arr[i] += Math.sign(diff)*0.5; diff -= Math.sign(diff)*0.5; } else i--; }
    arr.forEach((v, mi) => out[mi][ki] = v);
  });
  return out;
}
/* ---------- PROGRAM ---------- */
function dayTable(k, L, s, showHeading = true){
  const D = L[k], wk = Math.max(1, weekOf(today(), s.startDate)), em = estMinutes(k, s, wk);
  let h = '<div class="daycard">' + (showHeading ? '<header><span class="L">' + k + '</span><b>' + esc(D.name) + '</b><span class="muted small">' + D.slots.reduce((t,x) => t + x.sets, 0) + ' սեթ · <span class="est">≈ ' + em + ' ր</span></span></header>' : '') + '<div class="scroll"><table class="wide"><thead><tr><th>Բլոկ</th><th>Վարժություն</th><th class="n">Սեթ × կրկն.</th><th class="n">RIR</th><th class="n">Հանգիստ</th></tr></thead><tbody>';
  planBlocks(D, s).forEach(b => { const multi = b.members.length > 1;
    b.members.forEach((x, mi) => {
      const id = effId(x.id, s), i = exInfo(id), sw = id !== x.id, tech = [];
      if (multi && mi === 0) tech.push('<span class="tech ' + (b.meta.t === 'superset' ? 'ss' : 'tri') + '">' + GT[b.meta.t] + '</span>');
      if (x.drop && s.grouping !== false) tech.push('<span class="tech drop">drop</span>'); if (x.ser && multi) tech.push('<span class="tech ser">սուպերսերիա</span>');
      const from = '';
      h += '<tr><td class="n" style="text-align:left;color:var(--ink);font-weight:700">' + b.letter + (multi ? (mi + 1) : '') + '</td><td class="ex">' + esc(i.en) + formButton(id) + from + (tech.length ? ' ' + tech.join(' ') : '') + '<small class="ru">' + esc(i.ru) + '</small>' + (sw ? '<small>Փոխարինում է ' + esc(exInfo(x.id).en) + '</small>' : '') + (x.why ? '<small>' + esc(x.why) + '</small>' : '') + ((ALTS[x.id]||[]).length ? '<small>Փոխարինողներ՝ ' + ALTS[x.id].map(a => esc(exInfo(a).en)).join(', ') + '</small>' : '') + '</td><td class="n">' + x.sets + ' × ' + x.lo + '–' + x.hi + (i.unit === 'm' ? ' մ' : '') + '</td><td class="n">' + (x.rir ? (x.rir[0] === x.rir[1] ? x.rir[0] : x.rir[0] + '–' + x.rir[1]) : '—') + '</td><td class="n">' + (multi ? (mi === b.members.length - 1 ? restTxt(b.meta.rest) : '→ ' + b.meta.go + ' վ') : restTxt(x.rest)) + '</td></tr>';
    }); });
  return h + '</tbody></table></div></div>';
}
