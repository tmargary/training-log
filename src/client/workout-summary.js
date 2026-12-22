// Completion calculations and presentation are separate. All UI strings come
// directly from the bilingual catalog, not the legacy DOM phrase translator.
function workoutSummaryModel(d){
  const s = d.day === 'adaptive' ? ctx().s : S.settings;
  const prior = doneSessions(S.sessions)
    .filter(x => x.id !== d.id && x.day === d.day && sessKey(x) < sessKey(d)).pop();
  const volume = tonnage(d);
  const previousVolume = prior ? tonnage(prior) : 0;
  const week = weekOf(d.date,s.startDate);
  return {
    id:d.id, title:workoutHistoryTitle(d), date:dShort(d.date),
    records:sessionPRs(d,S.sessions), volume,
    sets:(d.exercises||[]).reduce((total,e)=>total+(e.sets||[]).filter(z=>z.done).length,0),
    minutes:sessMinutes(d), estimate:d.estimatedMinutes || estMinutes(d.day,s,Math.max(1,d.week||1)),
    week, completed:weekCount(S.sessions,s.startDate,week),
    target:weekNeed(Math.max(1,week),s), streak:streak(S.sessions,s,today()),
    volumeChange:previousVolume > 0 ? (volume/previousVolume-1)*100 : null,
  };
}

function renderWorkoutSummary(model){
  const {message,number} = window.trainingLocale;
  const t = (key,values) => esc(message(key,values));
  const n = (value,digits=1,signed=false) => esc(number(value,{digits,signed}));
  const {id,title,date,records,volume,sets,minutes,estimate,week,completed,target,streak,volumeChange} = model;
  const top = records[0];
  const remaining = Math.max(0,target-completed);
  const count = t(sets===1?'summary.setsOne':'summary.setsMany',{count:sets});
  const kg = t('workout.kg');
  let h = '<div class="workout-summary" data-locale-rendered="true"><p class="small" role="status" data-completion-status="' + esc(id) + '">' + esc(completionStatus(id)) + '</p>'
    + '<div class="poster"><span class="tag">' + esc(title) + ' · ' + t('workout.week',{week:week||'—'}) + ' · ' + esc(date) + '</span>';
  if (top) h += '<div class="pz">' + t('summary.heading') + '</div><div class="giant">' + n(top.now) + '<small> ' + kg + '</small></div><div class="sub">' + exerciseIdentity(top.ex) + ' · e1RM ' + n(top.pct,1,true) + '%</div>';
  else h += '<div class="pz">' + t('summary.completed') + '</div><div class="giant">' + n(volume,0) + '<small> ' + kg + '</small></div><div class="sub">' + t('summary.totalVolume') + '</div>';
  h += '<div class="bar"><span>' + count + (minutes ? ' · ' + t('workout.minutes',{minutes}) : '') + '</span><span>' + t('summary.weekProgress',{completed,target}) + '</span></div></div>';
  if (minutes && estimate) h += '<p class="small muted">' + t('summary.duration',{minutes,estimate:Math.max(1,estimate-8)}) + (minutes > estimate+5 ? ' ' + t('summary.durationHint') : '') + '</p>';
  h += '<div class="stats"><div class="stat"><span class="k">' + t('workout.sessionVolume') + '</span><span class="v">' + n(volume,0) + ' <small>' + kg + '</small></span><span class="d">'
    + (volumeChange===null ? t('summary.firstSession') : t('summary.volumeChange',{change:number(volumeChange,{digits:0,signed:true})})) + '</span></div>'
    + '<div class="stat"><span class="k">' + t('summary.streak') + '</span><span class="v">' + n(streak,0) + ' <small>' + t(streak===1?'summary.weeksOne':'summary.weeksMany') + '</small></span><span class="d">'
    + (remaining===0 ? t('summary.weekComplete') : t(remaining===1?'summary.remainingOne':'summary.remainingMany',{count:remaining})) + '</span></div></div>';
  if (records.length>1) h += '<div class="card flat"><h3>' + t('summary.moreRecords') + '</h3><div class="list">' + records.slice(1).map(p=>
    '<div class="li"><div class="main"><div class="t">' + exerciseIdentity(p.ex) + '</div><div class="s">e1RM ' + n(p.prev) + ' → ' + n(p.now) + ' ' + kg + '</div></div><span class="prchip">' + n(p.pct,1,true) + '%</span></div>').join('') + '</div></div>';
  return h + '</div>';
}

function summarySheet(d){
  const {message} = window.trainingLocale;
  const model = workoutSummaryModel(d);
  return renderWorkoutSummary(model) + workoutMuscleMap([d])
    + '<div class="import-history">' + completedSessionDetails(d) + '</div>'
    + (!model.records.length ? '<p class="small muted" data-locale-rendered="true">' + esc(message('summary.noRecord')) + '</p>' : '')
    + '<button class="btn ghost block" data-locale-rendered="true" data-act="exportWorkout" data-id="' + esc(d.id) + '">' + esc(message('settings.exportThisWorkout')) + '</button>'
    + '<button class="btn block" data-locale-rendered="true" data-act="closeSheet">' + esc(message('summary.done')) + '</button>';
}
