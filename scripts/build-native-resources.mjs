// Generate native reference data from the same catalog, muscle mappings and media as the web app.
import fs from 'node:fs';
import vm from 'node:vm';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const read = name => fs.readFileSync(path.join(root, name), 'utf8');
const locale = JSON.parse(read('locale.en.json'));
const exercises = JSON.parse(read('src/client/exercises.json'));
const repdb = JSON.parse(read('src/client/repdb-catalog.json'));
// Exercises that RepDB doesn't have, in its format. Their pictures are RepDB's of other exercises that show the same movement and
// equipment, cropped with #xywh=x,y,width,height in pixels where needed. The id is the one RepDB would get, so workouts keep it if RepDB adds the exercise.
const addedPictures = {};
for (const [id, {pictures, ...entry}] of Object.entries(JSON.parse(read('scripts/library-additions.json')))) {
  if (Object.hasOwn(repdb.exercises, id)) throw new Error('RepDB has '+id+' now. Remove it from scripts/library-additions.json');
  // A start and an end picture make the animation. A hold has one.
  if (!(pictures?.length >= (entry.unit === 's' ? 1 : 2))) throw new Error('No animation in scripts/library-additions.json for '+id);
  addedPictures[id] = pictures.map(picture => {
    const [name, crop] = picture.split('#');
    return `https://raw.githubusercontent.com/RepDB/exercise-dataset/${repdb.revision}/images/flat/${name}.webp${crop ? '#'+crop : ''}`;
  });
  repdb.exercises[id] = entry;
}
const context = vm.createContext({ALTS:{}, EX:exercises, EXERCISE_NAMES:locale.exerciseNames, REPDB_CATALOG:repdb, REPDB_EXERCISES:repdb.exercises});
vm.runInContext(`function exerciseNameKey(v) { return String(v ?? '').trim().toLowerCase().replace(/[\\s_()‐‑–—-]+/g,' ').trim(); }
function repDbExercise(id) { return REPDB_EXERCISES[id]; }`, context);
const domain = read('src/client/training-domain.js');
vm.runInContext(domain.slice(domain.indexOf('const ALTS ='),domain.indexOf('// where each exercise')), context);
const library = read('src/client/exercise-library.js');
vm.runInContext(library.slice(0, library.indexOf('function exerciseDetailName')), context);
const muscles = read('src/client/muscle-coverage.js');
vm.runInContext(muscles.slice(0, muscles.indexOf('function coverageTime')), context);
vm.runInContext(read('src/client/adaptive-planner.js'), context);
const barSource = domain.match(/^const BAR = (\{.*?\});/m);
if (!barSource) throw new Error('Bar weights not found');
context.BAR = vm.runInNewContext('(' + barSource[1] + ')');
// Equipment, muscle names in both languages and other names, so search finds an exercise by any of them.
const searchAliases = read('src/client/sheets.js').match(/const EXERCISE_SEARCH_ALIASES = (\{[\s\S]*?\n\});/);
if (!searchAliases) throw new Error('Search aliases not found');
context.SEARCH_ALIASES = vm.runInNewContext('(' + searchAliases[1] + ')');
context.UI_MESSAGES = locale.messages;
vm.runInContext(`function searchWords(id) {
  const source = repDbExercise(exerciseVisualId(id));
  const muscles = Object.keys(muscleRoles(id)).filter(muscle => muscleRoles(id)[muscle] === 1).flatMap(muscle => Object.values(UI_MESSAGES[MUSCLE_LABELS[muscle]]));
  return [EX[id]?.search,SEARCH_ALIASES[id],source?.en,source?.equipment,source?.category,...(EXERCISE_EQUIVALENTS[id] ?? []),...muscles].filter(Boolean).join(' ');
}`, context);
const profiles = vm.runInContext(`Object.fromEntries(Object.keys(EX).map(id => [id, {
  roles:muscleRoles(id), pattern:MOVEMENT_BY_ID.get(id)?.pattern ?? '', area:MOVEMENT_BY_ID.get(id)?.area ?? '',
  demand:ADAPTIVE_HEAVY.has(id) ? 3 : COMPOUND_PATTERNS.has(MOVEMENT_BY_ID.get(id)?.pattern) && !ADAPTIVE_BODYWEIGHT.has(id) ? 2 : 1,
  bodyweight:ADAPTIVE_BODYWEIGHT.has(id), dumbbell:ADAPTIVE_DUMBBELL.has(id), increment:EX[id].inc ?? 0, bar:BAR[id] ?? null,
  noEstimate:!!EX[id].noE1, frames:exerciseFrames(id), guide:EXERCISE_GUIDES[id] ?? {},
  range:EX[id].range ?? [8,12], search:searchWords(id), bothSides:!!EX[id].ps
}]))`, context);
// The rest of the RepDB library. An entry that shows the same movement as one of ours names it as its twin.
context.SOURCES = JSON.parse(read('exercise-media-sources.json')).repDB.exercises;
const extras = vm.runInContext(`(() => {
  const ours = new Map(Object.entries(SOURCES).filter(([id]) => Object.hasOwn(EX,id)).map(([id,slug]) => [slug,id]));
  return Object.entries(REPDB_EXERCISES).filter(([id]) => !Object.hasOwn(EX,id)).map(([id,entry]) => {
    const named = EXERCISE_CATALOGUE.get(exerciseNameKey(entry.en)) ?? EQUIPMENT_EXERCISE_ALIASES.get(exerciseNameKey(entry.en));
    return {id,en:entry.en,unit:entry.unit ?? 'reps',roles:muscleRoles(id),bodyweight:entry.equipment === 'bodyweight',increment:entry.inc ?? 2.5,
      noEstimate:!!entry.noE1,frames:exerciseFrames(id),search:searchWords(id),twin:ours.get(entry.slug) ?? (Object.hasOwn(EX,named) ? named : null)};
  });
})()`, context);
const libraryNames = JSON.parse(read('scripts/library-names-hy.json'));
for (const entry of extras) {
  entry.hy = libraryNames[entry.id];
  entry.frames = addedPictures[entry.id] ?? entry.frames;
  if (!entry.hy) throw new Error('No Armenian name in scripts/library-names-hy.json for '+entry.id);
}
const media = JSON.parse(read('src/server/guide-media.json'));
const resourceDir = path.join(root,'ios/App/Resources');
const mediaDir = path.join(resourceDir,'ExerciseMedia');
fs.mkdirSync(mediaDir,{recursive:true});
for (const [id, p] of Object.entries(profiles)) {
  p.formHy = locale.messages[p.guide.formKey]?.hy ?? p.guide.form ?? '';
  p.formEn = locale.messages[p.guide.formKey]?.en ?? locale[p.guide.form] ?? '';
  p.mistakesHy = locale.messages[p.guide.mistakesKey]?.hy ?? p.guide.mistakes ?? '';
  p.mistakesEn = locale.messages[p.guide.mistakesKey]?.en ?? locale[p.guide.mistakes] ?? '';
  p.video = p.guide.reel ?? '';
  delete p.guide;
  p.frames = p.frames.map(url => {
    if (!media[url]) return url;
    const name = path.basename(url);
    fs.writeFileSync(path.join(mediaDir,name),Buffer.from(media[url],'base64'));
    return name;
  });
}
fs.writeFileSync(path.join(resourceDir,'ExerciseProfiles.json'),JSON.stringify(profiles,null,2)+'\n');
fs.writeFileSync(path.join(resourceDir,'ExerciseLibrary.json'),'[\n'+extras.map(entry=>JSON.stringify(entry)).join(',\n')+'\n]\n');
// Stretching sessions are planned from bodyweight holds, listed in the order to do them: standing first, then on the floor. RepDB's
// instructions say which are done once on each side. The other stretches are named so that no session of them counts as training.
const stretches = JSON.parse(read('scripts/stretches.json'));
for (const {id} of stretches) {
  const entry = extras.find(extra => extra.id === id);
  if (entry?.unit !== 's' || !entry.bodyweight || repdb.exercises[id].category !== 'stretching') throw new Error('Not a bodyweight hold in scripts/stretches.json: '+id);
}
const plannedStretches = new Set(stretches.map(({id}) => id));
const otherStretches = Object.keys(repdb.exercises).filter(id => repdb.exercises[id].category === 'stretching' && !plannedStretches.has(id));
fs.writeFileSync(path.join(root,'ios/TrainingCore/Sources/TrainingCore/Resources/Stretches.json'),
  JSON.stringify({planned:stretches,others:otherStretches},null,2)+'\n');
fs.copyFileSync(path.join(root,'exercise-media-sources.json'),path.join(resourceDir,'MediaAttribution.json'));
const aliases = vm.runInContext(`Object.fromEntries([...EXERCISE_CATALOGUE, ...MUSCLE_IMPORT_ALIASES, ...EQUIPMENT_EXERCISE_ALIASES])`,context);
fs.writeFileSync(path.join(resourceDir,'ExerciseAliases.json'),JSON.stringify(aliases,null,2)+'\n');
console.log('Generated native profiles, aliases and bundled exercise media for',Object.keys(profiles).length,'exercises.');

// Share calculation code, not HTML or browser storage. The native adapter supplies JSON only.
const actions = read('src/client/actions.js');
const adaptiveStart = read('src/client/adaptive-start.js');
const progress = read('src/client/progress.js');
const rules = [
  `const EX = ${JSON.stringify(exercises)}; const EXERCISE_NAMES = ${JSON.stringify(locale.exerciseNames)}; const REPDB_CATALOG = ${JSON.stringify(repdb)};`,
  `let S = {}; let nativeNow = 0; function today(){return iso(new Date(nativeNow));} function scheduleRender(){}`,
  domain.slice(0,domain.indexOf('/*LOGIC-END*/')),
  library.slice(0,library.indexOf('function exerciseDetailName')),
  muscles.slice(0,muscles.indexOf('// Both views share')),
  read('src/client/adaptive-planner.js'),
  adaptiveStart.slice(0,adaptiveStart.indexOf('function openAdaptiveStart')),
  adaptiveStart.slice(adaptiveStart.indexOf('function suggestedWeightPace'),adaptiveStart.indexOf('function adaptivePreviewMarkup')),
  actions.slice(actions.indexOf('let personalPlan = null;'),actions.indexOf('function profileGate')),
  progress.slice(progress.indexOf('function strengthProgress'),progress.indexOf('function weightChart')),
  // Answers that only the iPhone app acts on. A strength goal trains the main lifts with fewer reps and longer rest.
  `const webRxFor = rxFor;
  rxFor = (slot,week,s) => {
    const rx = webRxFor(slot,week,s);
    const strength = /^(?:Ուժ|strength)$/i.test(S.settings?.nativeProfile?.goal || '');
    const main = COMPOUND_PATTERNS.has(MOVEMENT_BY_ID.get(slot.id)?.pattern) && !ADAPTIVE_BODYWEIGHT.has(slot.id) && exInfo(slot.id).unit !== 's';
    return strength && main ? {...rx,lo:5,hi:8,rest:Math.max(rx.rest,180)} : rx;
  };
  // A session of nothing but stretches is no workout of the week.
  const webWeekCount = weekCount;
  weekCount = (sessions,start,week) => webWeekCount(Object.fromEntries(Object.entries(sessions || {}).filter(([,session]) => {
    const trained = (session?.exercises || []).filter(exercise => exercise.sets?.some(set => set.done));
    return !trained.length || trained.some(exercise => repDbExercise(exercise.ex)?.category !== 'stretching');
  })),start,week);
  // Exercises can be liked or left out before the preferences are saved. Those lists alone do not make a program.
  function nativeAnswers(){
    const profile = S.settings.nativeProfile;
    return profile && Object.keys(profile).some(key => !['liked','disliked'].includes(key)) ? profile : null;
  }
  function nativeListed(answer){
    const names = String(S.settings.nativeProfile?.[answer] || '').toLowerCase().split(/[,;\\n]/).map(name=>name.trim()).filter(Boolean);
    return id => [EXERCISE_NAMES[id]?.en,EXERCISE_NAMES[id]?.hy].some(name => name && names.includes(name.toLowerCase()));
  }`,
  // The iPhone app lets the user choose the muscles of their own exercises.
  `const webMuscleRoles = muscleRoles;
  muscleRoles = id => {
    const known = webMuscleRoles(id), own = S.exercises?.[id]?.muscles;
    if (Object.keys(known).length || !own || typeof own !== 'object') return known;
    return Object.fromEntries(Object.entries(own).filter(([muscle,role]) => Object.hasOwn(MUSCLE_LABELS,muscle) && (role === 1 || role === 0.5)));
  };`,
  // Sets can be wide, narrow or one-sided in the iPhone app. Loads, records and trends compare one style: the one of the latest
  // session, or its most frequent one. Muscle work and volume count every set.
  `const SET_STYLES = ['standard','wide','narrow','single'];
  const styleOf = set => SET_STYLES.includes(set?.style) ? set.style : 'standard';
  const styleKey = id => sharedExerciseId(id) ?? id;
  const withSets = (session,keep) => ({...session,exercises:(session.exercises || []).map(entry => ({...entry,sets:(entry.sets || []).filter(set => keep(entry,set))}))});
  const eachSession = (sessions,change) => Object.fromEntries(Object.entries(sessions || {}).map(([id,session]) => [id,change(session)]));
  const usesStyles = sessions => Object.values(sessions || {}).some(session => session?.exercises?.some(entry => entry.sets?.some(set => styleOf(set) !== 'standard')));
  function currentStyles(sessions){
    const styles = {};
    if (!usesStyles(sessions)) return styles;
    for (const session of doneSessions(sessions)) {
      const counts = {};
      for (const entry of session.exercises || []) for (const set of entry.sets || []) if (completedWork(set) && !set.drop)
        ((counts[styleKey(entry.ex)] ??= {})[styleOf(set)] ??= 0, counts[styleKey(entry.ex)][styleOf(set)]++);
      for (const [id,count] of Object.entries(counts)) styles[id] = SET_STYLES.reduce((best,style) => (count[style] || 0) > (count[best] || 0) ? style : best);
    }
    return styles;
  }
  function comparableSessions(sessions){
    if (!usesStyles(sessions)) return sessions;
    const styles = currentStyles(sessions);
    return eachSession(sessions,session => withSets(session,(entry,set) => styleOf(set) === (styles[styleKey(entry.ex)] ?? 'standard')));
  }
  // The best record of each exercise over all styles.
  function styleRecords(session,sessions){
    if (!usesStyles(sessions)) return sessionPRs(session,sessions);
    const best = new Map();
    for (const style of SET_STYLES) {
      const only = value => withSets(value,(entry,set) => styleOf(set) === style);
      for (const record of sessionPRs(only(session),eachSession(sessions,only)))
        if (!(best.get(record.ex)?.pct >= record.pct)) best.set(record.ex,{...record,style});
    }
    return [...best.values()].sort((a,b) => b.pct - a.pct);
  }`,
  // Beginner versions of a lift (rank 0) count as big lifts and need no recovery, so they would open a workout while the
  // real lifts rest. Someone who has a weighted exercise for the same muscles is never offered them, nor push-ups on a hard
  // day, unless they are favourites.
  `function withoutBeginnerMoves(catalog,{hard,favorite}){
    const weighted = new Set(catalog.filter(item => !ADAPTIVE_BODYWEIGHT.has(item.id))
      .flatMap(item => Object.keys(item.roles).filter(id => item.roles[id] === 1)));
    const easy = id => liftRank(id) === 0 || (hard && id === 'push_up');
    return catalog.filter(item => !easy(item.id) || favorite(item.id)
      || !Object.keys(item.roles).filter(id => item.roles[id] === 1).every(id => weighted.has(id)));
  }`,
  // One exercise with the weight and repetitions that follow from its history.
  `function nativePrescription(id,rx,sets,{s,cur,styles,comparable}){
    const suggestion = suggest(id,rx,exerciseWorkoutHistory(id,comparable,cur,true),s);
    const amounts = exInfo(id).unit === 's' ? Array(sets).fill(suggestedHold(id,rx,S.sessions,cur))
      : Array.from({length:sets},(_,i) => suggestion.reps[Math.min(i,suggestion.reps.length-1)]);
    return {id,sets,low:rx.lo,high:rx.hi,rest:rx.rest,load:suggestion.load,amount:amounts[0],amounts,reason:suggestion.kind,style:styles[styleKey(id)]};
  }
  // Exercises that were planned for a day get their weights on that day. Their sets and ranges stay as planned.
  function nativePrescribe(inputJSON) {
    const input = JSON.parse(inputJSON); nativeNow = input.now;
    const backup = input.backup;
    S = {settings:{...DEFAULTS,...backup.settings}, sessions:backup.sessions || {}, exercises:backup.exercises || {}};
    const profile = nativeAnswers();
    if (profile) applyProfile({complete:true,answers:profile,updatedAt:new Date(nativeNow).toISOString()});
    const s = personalPlan ? {...S.settings,startDate:personalPlan.start,grouping:false,decision:null} : S.settings;
    const context = {s,cur:{id:'native-preview',date:today(),startedAt:nativeNow},styles:currentStyles(S.sessions),comparable:comparableSessions(S.sessions)};
    const flags = isDeload(Math.max(1,weekOf(today(),s.startDate)),s) ? ['deload'] : [];
    return JSON.stringify(input.items.map(({id,sets,low,high,rir,rest}) => ({
      ...nativePrescription(id,{sets,coached:true,lo:low,hi:high,rlo:rir ?? null,rhi:rir ?? null,rest,flags,baseRlo:rir ?? null},sets,context),rir})));
  }`,
  `function nativePlan(inputJSON) {
    const input = JSON.parse(inputJSON); nativeNow = input.now;
    const backup = input.backup;
    S = {settings:{...DEFAULTS,...backup.settings}, sessions:backup.sessions || {}, exercises:backup.exercises || {}};
    const profile = nativeAnswers();
    if (profile) applyProfile({complete:true,answers:profile,updatedAt:new Date(nativeNow).toISOString()});
    const s = personalPlan ? {...S.settings,startDate:personalPlan.start,grouping:false,decision:null} : S.settings;
    const c = {s,wk:weekOf(today(),s.startDate),t:today()};
    const active = Object.values(S.sessions).find(x=>x.status==='active') || null;
    const coverage = muscleCoverage(S.sessions,active,nativeNow);
    const recent = recentExerciseHistory(S.sessions,active,nativeNow);
    const policy = suggestedWorkoutPolicy(coverage.evidence,nativeNow);
    const checkIn = input.checkIn;
    const excluded = personalPlan?.isExcluded ?? nativeListed('disliked');
    const targets = checkIn.targets?.length ? checkIn.targets : plannerPriorities();
    const favorite = nativeListed('liked');
    const available = adaptiveCatalogue(c,coverage,!!checkIn.dumbbellsToday,S.sessions,policy).filter(item => !excluded(item.id));
    // Judged after the lifts that are never suggested are gone, so that a muscle keeps its beginner version when nothing else is left.
    const suggestable = available.filter(item => !SUGGESTED_BACK_EXCLUSIONS.has(item.id));
    const catalog = adjustSuggestedCandidates(withoutBeginnerMoves(suggestable,{hard:checkIn.energy === 'high',favorite})
      .filter(item => !checkIn.onlyTargets || targets.some(id => item.roles[id] === 1)),policy,nativeNow,recent.ids);
    // A hard day gives every multi-joint lift one more set, before the time is shared out. It is added to what the
    // week prescribes, so an easing-in week keeps it. A deload week does not.
    if (checkIn.energy === 'high') for (const item of catalog) {
      if (!item.compound || exInfo(item.id).unit === 's') continue;
      const rx = rxFor(item.slot,c.wk,s);
      if (rx.flags.includes('deload')) continue;
      Object.assign(item,{extraSet:1, sets:rx.sets+1, extension:null, seconds:item.seconds + workSec(item.id) + rx.rest});
    }
    // Enough to win its movement pattern. Recovery, time and sore muscles still decide first.
    const sore = new Set(checkIn.sore);
    for (const item of catalog)
      if (favorite(item.id) && !Object.keys(item.roles).some(id => sore.has(id))) item.continuity = (item.continuity || 0) + 6;
    const suggested = adaptiveWorkout({coverage,catalog,checkIn,now:nativeNow,priorities:targets,preferGym:Boolean(personalPlan?.gym),
      targets,fill:true,focused:!!checkIn.onlyTargets,heavy:checkIn.energy === 'high'});
    // Chosen exchanges, by the same rules as the web preview: they must be usable, distinct and fit in the time.
    const prefs = checkInValues(checkIn), recovery = workoutRecovery(coverage.evidence,nativeNow);
    const assessed = catalog.map(item => evaluatePlannerCandidate(item,recovery,prefs));
    let chosen = suggested.items.map(item => {
      const swap = assessed.find(other => other.id === checkIn.swaps?.[item.id]);
      return swap && !swap.blocked ? {...swap,bonus:item.bonus,original:item.id} : {...item,original:item.id};
    });
    if (new Set(chosen.map(item => item.id)).size !== chosen.length || adaptiveSeconds(chosen) > prefs.minutes*60)
      chosen = suggested.items.map(item => ({...item,original:item.id}));
    const plan = describeAdaptivePlan(orderAdaptiveItems(chosen,targets),coverage,assessed,prefs);
    // Muscles that were not asked for today are not missing from the plan.
    if (checkIn.onlyTargets) plan.deferred = plan.deferred.filter(({id}) => targets.includes(id));
    // Say so when the user's own list of exercises to leave out is why nothing is left for a muscle.
    for (const entry of plan.deferred) if (entry.reason === 'equipment'
      && [...MOVEMENT_BY_ID.keys()].some(id => muscleRoles(id)[entry.id] === 1 && excluded(id))) entry.reason = 'excluded';
    const planned = new Set(plan.items.map(item => item.id));
    const alternatives = Object.fromEntries(plan.items.map((item,index) => [item.id,assessed.filter(other => !other.blocked && other.penalty < 3
      && !planned.has(other.id) && other.area === item.area && !plan.items.some(entry => entry !== item && entry.pattern === other.pattern)
      && adaptiveSeconds(plan.items.map((current,i) => i === index ? other : current)) <= prefs.minutes*60)
      .sort((a,b) => Number(b.pattern === item.pattern)-Number(a.pattern === item.pattern) || Number(!!a.suggestLess)-Number(!!b.suggestLess)).map(other => other.id)]));
    const offersDumbbells = !!checkIn.dumbbellsToday || plan.deferred.some(({id,reason}) => reason === 'equipment' && coverage.credits[id] === 0
      && [...ADAPTIVE_DUMBBELL].some(key => !BENCH_GEAR.has(key) && muscleRoles(key)[id] === 1 && !excluded(key)));
    const goal = String(S.settings.nativeProfile?.goal || '').trim() || 'Build muscle';
    const gainsWeightFast = !!(personalPlan && suggestedWeightPace(backup.weights || {},s,today(),goal));
    const cur = {id:'native-preview',date:today(),startedAt:nativeNow};
    const styles = currentStyles(S.sessions), comparable = comparableSessions(S.sessions);
    const prescribe = item => {
      // The weight follows the usual prescription. A hard day changes only the sets and how close to failure they end.
      const rx = rxFor(item.slot,c.wk,s), sets = rx.sets + (item.extraSet || 0);
      const harder = checkIn.energy === 'high' && !rx.flags.includes('deload') && rx.rlo != null;
      const rir = harder ? Math.min(2,Math.max(1,rx.rlo-1)) : rx.rlo;
      return {...nativePrescription(item.id,rx,sets,{s,cur,styles,comparable}),rir};
    };
    const items = plan.items.map(prescribe);
    // What the AI chooses from. On a hard day a movement offers only its three most demanding lifts.
    const demanding = (item,index,all) => checkIn.energy !== 'high' || !item.compound
      || all.filter(other => other.pattern === item.pattern && liftRank(other.id) > liftRank(item.id)).length < 3;
    const candidates = checkIn.pool ? assessed.filter(item => !item.sore.length && item.blocked !== 'sore' && !(item.backSensitive && item.blocked === 'recovery'))
      .filter(demanding).sort((a,b) => Number(!!a.blocked)-Number(!!b.blocked) || Number(planned.has(b.id))-Number(planned.has(a.id))
        || Number(b.compound)-Number(a.compound) || liftRank(b.id)-liftRank(a.id))
      .slice(0,30).map(item => ({exercise:prescribe(item),roles:item.roles,compound:!!item.compound,movement:item.pattern,difficulty:liftRank(item.id),seconds:item.seconds})) : undefined;
    return JSON.stringify({items,candidates,minutes:plan.minutes,credits:coverage.credits,gaps:coverage.gaps,unmapped:[...coverage.unmapped],deferred:plan.deferred,unknownEffort:plan.unknownEffort,
      alternatives,originals:Object.fromEntries(plan.items.map(item=>[item.id,item.original])),offersDumbbells,gainsWeightFast});
  }`,
  `function nativeRoutines(inputJSON) {
    const input=JSON.parse(inputJSON); nativeNow=input.now;
    const backup=input.backup;
    S={settings:{...DEFAULTS,...backup.settings},sessions:backup.sessions||{},exercises:backup.exercises||{}};
    const profile = nativeAnswers();
    if (!profile) return '[]';
    applyProfile({complete:true,answers:profile,updatedAt:new Date(nativeNow).toISOString()});
    const s={...S.settings,startDate:personalPlan.start,grouping:false,decision:null};
    const layout=layoutOf(s), week=Math.max(1,weekOf(today(),s.startDate));
    const translations=${JSON.stringify(locale)};
    const cur={id:'native-preview',date:today(),startedAt:nativeNow};
    const styles=currentStyles(S.sessions),comparable=comparableSessions(S.sessions);
    return JSON.stringify(workoutRoutineIds(layout).map(id=>{
      const routine=layout[id], hy=routine.displayName||routine.name||id;
      const name=translations.messages[routine.nameKey];
      const parts=hy.split(' · ');
      const en=translations[hy]||parts.map(part=>translations[part]||part).join(' · ');
      const items=planBlocks(routine,s).flatMap(block=>block.members.map(slot=>{
        const ex=effId(slot.id,s), rx=rxFor(holdPrescription(slot,exInfo(ex)),week,s);
        const suggestion=suggest(ex,rx,exerciseWorkoutHistory(ex,comparable,cur,true),s);
        return {id:ex,sets:rx.sets,low:rx.lo,high:rx.hi,rir:rx.rlo,rest:rx.rest,load:suggestion.load,
          amount:exInfo(ex).unit==='s'?suggestedHold(ex,rx,S.sessions,cur):suggestion.reps[0],amounts:exInfo(ex).unit==='s'?Array(rx.sets).fill(suggestedHold(ex,rx,S.sessions,cur)):suggestion.reps,reason:suggestion.kind,style:styles[styleKey(ex)]};
      }));
      return {id,en:name?.en||en,hy:name?.hy||hy,plan:{items,minutes:Math.ceil(estMinutes(id,s,week)*1.4),
        credits:{},gaps:{},unmapped:[],deferred:[],unknownEffort:false}};
    }));
  }`,
  `function nativeDashboard(inputJSON) {
    const input=JSON.parse(inputJSON); nativeNow=input.now;
    const backup=input.backup;
    S={settings:{...DEFAULTS,...backup.settings},sessions:backup.sessions||{},exercises:backup.exercises||{}};
    const profile=nativeAnswers();
    if(profile) applyProfile({complete:true,answers:profile,updatedAt:new Date(nativeNow).toISOString()});
    const s=personalPlan?{...S.settings,startDate:personalPlan.start,grouping:false,decision:null}:S.settings;
    const t=today(), week=weekOf(t,s.startDate);
    const active=Object.values(S.sessions).find(x=>x.status==='active')||null;
    const coverage=muscleCoverage(S.sessions,active,nativeNow);
    const completed=Object.fromEntries(doneSessions(S.sessions).filter(x=>x.date<=t&&x.exercises?.some(e=>e.sets?.some(z=>z.done))).map(x=>[x.id,x]));
    const weights=weightList(backup.weights||{}).filter(x=>x.date<=t);
    const recent=weights.filter(x=>daysBetween(x.date,t)<14);
    let program=null;
    if(personalPlan){
      const means=weeklyMeans(Object.fromEntries(weights.map(x=>[x.date,x])),s.startDate);
      const milestones=[];
      const add=(date,kind,week=null)=>{if(date>=t)milestones.push({date,kind,week,days:daysBetween(t,date)});};
      add(s.startDate,'start');
      for(let w=Math.max(1,week);w<=Math.min(personalPlan.weeks||week+12,Math.max(1,week)+52);w++) if(isDeload(w,s))add(w===week?t:weekStart(w,s.startDate),'deload',w);
      if(s.nextInbodyDate)add(s.nextInbodyDate,'inbody');
      if(personalPlan.weeks)add(weekStart(personalPlan.weeks+1,s.startDate),'finish');
      program={week,completed:week<1?0:weekCount(completed,s.startDate,week),target:weekNeed(Math.max(1,week),s),
        streak:streak(completed,s,t),totalWeeks:personalPlan.weeks,deload:week>=1&&isDeload(week,s),
        deloadWeeks:[...new Set([...PLAN.deloads,...(s.manualDeloads||[])])],milestones:milestones.sort((a,b)=>a.date.localeCompare(b.date)).slice(0,3),
        weightChange:means[week]&&means[week-1]?means[week].mean-means[week-1].mean:null};
    }
    return JSON.stringify({credits:coverage.credits,daily:coverage.daily,unmapped:[...coverage.unmapped],nextChange:coverage.nextChange,
      start:coverage.start,end:coverage.end,program,weightAverage:mean(recent.map(x=>x.kg)),lastWorkout:doneSessions(completed).at(-1)?.date||null});
  }`,
  `function nativeCompletion(inputJSON) {
    const input=JSON.parse(inputJSON); nativeNow=input.now;
    const backup=input.backup;
    S={settings:{...DEFAULTS,...backup.settings},sessions:backup.sessions||{},exercises:backup.exercises||{}};
    const profile=nativeAnswers();
    if(profile)applyProfile({complete:true,answers:profile,updatedAt:new Date(nativeNow).toISOString()});
    const s=personalPlan?{...S.settings,startDate:personalPlan.start,grouping:false,decision:null}:S.settings;
    const d=S.sessions[input.id];
    if(!d||d.status!=='done')throw Error('Missing completed workout');
    const previous=doneSessions(S.sessions).filter(x=>x.id!==d.id&&x.day===d.day&&sessKey(x)<sessKey(d)).at(-1);
    const roles={};
    for(const e of d.exercises||[])if(e.sets?.some(completedWork))for(const [id,role] of Object.entries(muscleRoles(e.ex)))roles[id]=Math.max(roles[id]||0,role);
    const volume=tonnage(d),prior=previous?tonnage(previous):0,week=weekOf(d.date,s.startDate);
    const completed=Object.fromEntries(doneSessions(S.sessions).filter(x=>x.date<=d.date).map(x=>[x.id,x]));
    return JSON.stringify({volume,records:styleRecords(d,S.sessions),roles,volumeChange:prior>0?(volume/prior-1)*100:null,
      week:personalPlan?week:null,completed:personalPlan?weekCount(completed,s.startDate,week):null,
      target:personalPlan?weekNeed(Math.max(1,week),s):null,streak:personalPlan?streak(completed,s,d.date):null});
  }`,
  `function nativeInsights(inputJSON) {
    const input=JSON.parse(inputJSON); nativeNow=input.now;
    const backup=input.backup;
    const s={...DEFAULTS,...backup.settings};
    if(s.nativeProfile?.start) s.startDate=s.nativeProfile.start;
    S={settings:s,sessions:comparableSessions(backup.sessions),exercises:backup.exercises||{}};
    const t=today(), weights=backup.weights||{};
    return JSON.stringify({weights:rollingSeries(weights).filter(point=>point.date<=t),
      trend:trendWindow(weights,s,t,s.startDate), strength:strengthProgress({s,t}), outliers:weightFlags(weights)});
  }`,
].join('\n');
const rulesDirectory = path.join(root,'ios/TrainingCore/Sources/TrainingCore/Resources');
fs.mkdirSync(rulesDirectory,{recursive:true});
fs.writeFileSync(path.join(rulesDirectory,'TrainingRules.js'),rules);
const smoke = vm.createContext({});
vm.runInContext(rules,smoke);
const smokeInput = JSON.stringify({now:1796126400000,backup:{},checkIn:{minutes:45,energy:'normal',sore:[]}});
const result = JSON.parse(smoke.nativePlan(smokeInput));
if (!result.items.length || result.minutes > 45) throw new Error('Native rules smoke test failed');
const planned = JSON.parse(smoke.nativePrescribe(JSON.stringify({now:1796126400000,backup:{},items:[{id:'bench',sets:3,low:8,high:12,rir:2,rest:120}]})));
if (planned[0].sets !== 3 || planned[0].amounts.length !== 3) throw new Error('Planned exercises smoke test failed');
console.log('Generated shared training rules; smoke plan:',result.items.length,'exercises.');

// Convert the existing web muscle artwork into native drawing commands at build time.
const mapSource = muscles.slice(muscles.indexOf('const MUSCLE_OUTLINE'), muscles.indexOf('function muscleFigure'));
// The web app draws the female figure by changing two curves of the outline.
const femaleSource = muscles.match(/const outline = female \? ([\s\S]*?) : MUSCLE_OUTLINE;/);
if (!femaleSource) throw new Error('Female outline not found');
const map = vm.runInNewContext(mapSource + '\n({outline:MUSCLE_OUTLINE,outlineFemale:' + femaleSource[1] + ',front:MUSCLE_MAP_FRONT,back:MUSCLE_MAP_BACK})');
function pathCommands(path) {
  const tokens = path.match(/[A-Z]|-?\d+(?:\.\d+)?/g) || [];
  const lengths = {M:2,L:2,Q:4,C:6,Z:0};
  const commands = [];
  for(let i=0;i<tokens.length;) {
    const op=tokens[i++], count=lengths[op];
    if(count===undefined) throw new Error('Unsupported muscle drawing command '+op);
    const points=tokens.slice(i,i+count).map(Number); i+=count;
    if(points.length!==count||points.some(x=>!Number.isFinite(x))) throw new Error('Invalid muscle drawing');
    commands.push({op,points});
  }
  return commands;
}
const regions = rows => rows.map(([id,path,x,y,mirror,show])=>({id,commands:pathCommands(path),x,y,mirror,show:show!==false}));
fs.writeFileSync(path.join(resourceDir,'MuscleMap.json'),JSON.stringify({outline:pathCommands(map.outline),outlineFemale:pathCommands(map.outlineFemale),front:regions(map.front),back:regions(map.back)},null,2)+'\n');
