import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const read = name => readFileSync(new URL('../src/client/' + name + '.js', import.meta.url),'utf8');
const library = read('exercise-library');
const sheetsSource = read('sheets');
const actionsSource = read('actions');
const completedDetailsSource = actionsSource.slice(actionsSource.indexOf('function completedSessionDetails'),actionsSource.indexOf('async function importBackup'));
const exerciseSearchSource = sheetsSource.slice(sheetsSource.indexOf('function exerciseSearchKey'),sheetsSource.indexOf('function workoutExerciseCatalogue'));
const catalogue = JSON.parse(readFileSync(new URL('../src/client/exercises.json',import.meta.url),'utf8'));
const {exerciseNames, messages, ...english} = JSON.parse(readFileSync(new URL('../locale.en.json',import.meta.url),'utf8'));
const context = vm.createContext({
  EX:catalogue,EXERCISE_NAMES:exerciseNames,UI_MESSAGES:messages,ENGLISH:english,
  document:{documentElement:{lang:'en'},body:{nodeType:0}},window:{},
  Node:{ELEMENT_NODE:1},MutationObserver:class { observe(){} },
});
function loadLocale(target) {
  target.SHELL_MESSAGES = {title:{en:'Training Log',hy:'Մարզման օրագիր'}};
  vm.runInContext(read('language'),target);
  vm.runInContext(read('locale'),target);
}
loadLocale(context);
const domain = vm.runInContext([
  read('training-domain'),
  library.slice(0,library.indexOf('function recordedExerciseGroups')),
  read('muscle-coverage'),read('adaptive-planner'),read('adaptive-start'),
  '({iso,addDays,muscleCoverage,muscleRoles,adaptiveWorkout,checkInValues,workoutRecovery,evaluatePlannerCandidate,adaptiveCatalogue,availableAdaptiveExercises,adaptivePreviewMarkup,exerciseThumbnail,exerciseIdentity,exerciseFrames,exerciseGuideKey,REPDB_FRAMES,EXERCISE_GUIDES,MUSCLE_LABELS})',
].join('\n'),context);
const now = new Date(2026,11,8,12).getTime();
const hour = 3600000;
const day = domain.iso(new Date(now));
const set = (at, extra = {}) => ({done:true,at,rir:2,...extra});
const workout = (id, date, exercises, status = 'done') => ({id,date,status,exercises:Object.entries(exercises).map(([ex,sets]) => ({ex,sets}))});
const stamp = hours => now - hours*hour;
const session = (id,hours,exercises,status) => workout(id,domain.iso(new Date(stamp(hours))),exercises,status);
const plain = value => JSON.parse(JSON.stringify(value));

test('credits: max role per stable workout, completed work only, 168-hour cutoff, distinct same-date sessions',()=>{
  const a = session('a',24,{bench:[set(stamp(24)),set(stamp(24)),set(stamp(24),{type:'warm-up'}),{done:false}],pushdown:[set(stamp(24))]});
  const b = session('b',25,{bench:[set(stamp(25))]});
  const active = session('draft',1,{bench:[set(stamp(1)),{done:false}]},'active');
  const old = session('old',168,{bench:[set(stamp(168))]});
  const exact = session('exact',167.99,{calf:[set(stamp(167.99))]});
  const future = session('future',-1,{bench:[set(stamp(-1))]});
  const legacy = workout('local',domain.addDays(day,-6),{incline_db:[{done:true}]});
  const legacyOutside = workout('local-old',domain.addDays(day,-7),{incline_db:[{done:true}]});
  const warmOnly = workout('warm',day,{rdl:[set(now,{source:{'Set Type':'warm up'}})]});
  const coverage = domain.muscleCoverage({a,b,duplicate:a,active,old,exact,future,legacy,legacyOutside,warmOnly},active,now);
  assert.equal(coverage.credits.chest,4);
  assert.equal(coverage.credits.triceps,2.5);
  assert.equal(coverage.workSets.chest,5);
  assert.equal(coverage.gaps.chest,0);
  assert.equal(coverage.credits.calves,1);
  assert.equal(coverage.credits.hamstrings,0);
  assert.equal(domain.muscleCoverage({exact},null,now+0.02*hour).credits.calves,0);
});

test('check-in inputs default independently and invalid minutes remain actionable',()=>{
  const fields = [{energy:'low'},{minutes:'30'},{sore:['calves']}];
  for (const mask of [0,1,2,3,4,5,6,7]) {
    const check = domain.checkInValues(Object.assign({},...fields.filter((_,i)=>mask&(1<<i))));
    assert.equal(check.energy,mask&1 ? 'low' : 'normal');
    assert.equal(check.minutes,mask&2 ? 30 : 60);
    assert.equal(check.sore.has('calves'),!!(mask&4));
  }
  assert.equal(domain.checkInValues({minutes:'0',energy:'high',sore:['calves']}).invalidTime,true);
  assert.equal(domain.checkInValues({minutes:'0'}).minutes,60);
  assert.equal(domain.checkInValues({minutes:''}).invalidTime,false);
});

const item = (id, pattern, area, demand, seconds, compound = false) =>
  ({id,pattern,area,demand,seconds,compound,roles:domain.muscleRoles(id)});
const catalog = [
  item('bench','push','upper',3,300,true),item('machine_press','push','upper',2,270,true),
  item('pec_deck','chest','upper',1,190),item('neutral_pd','pull','upper',2,220,true),
  item('seated_row','row','upper',2,260,true),item('goblet','knee','lower',2,240,true),
  item('rdl','hinge','lower',3,300,true),item('db_curl','biceps','upper',1,170),
  item('seated_calf','calves','lower',1,195),item('dead_bug','trunk','core',1,160),
];
const compute = (coverage,checkIn={}, candidates=catalog) => domain.adaptiveWorkout({now,coverage,checkIn,catalog:candidates});

test('selection: balanced starter, compound ordering, time caps, deterministic, and meaningful work when covered',()=>{
  const blank = domain.muscleCoverage({},null,now);
  const starter = compute(blank);
  assert.deepEqual(plain(starter),plain(compute(blank)));
  assert.ok(starter.items.some(i=>i.area==='upper') && starter.items.some(i=>i.area==='lower'));
  assert.equal(starter.items[0].compound,true);
  assert.ok(compute(blank,{minutes:30}).minutes <= 30);
  assert.ok(compute(blank,{minutes:60}).items.length > compute(blank,{minutes:30}).items.length);
  assert.equal(compute(blank,{minutes:10}).items.length,0);
  assert.equal(compute(blank,{},[]).items.length,0);
  const covered = {...blank,usable:1,gaps:Object.fromEntries(Object.keys(domain.MUSCLE_LABELS).map(id=>[id,0]))};
  const followUp = compute(covered);
  assert.ok(followUp.items.length >= 5);
  assert.equal(new Set(followUp.items.map(i=>i.pattern)).size,followUp.items.length);
  assert.equal(followUp.covered.length,0);
});

test('recent hard bench affects another press, and missing effort is handled conservatively',()=>{
  const make = rir => domain.muscleCoverage({bench:session('previous',22,{bench:Array.from({length:3},()=>set(stamp(22),{rir}))})},null,now);
  const cHard = make(0), cEasy = make(4), cUnknown = make(null);
  assert.equal(cHard.gaps.chest,1);
  const inspect = (c,i) => domain.evaluatePlannerCandidate(i,domain.workoutRecovery(c.evidence,now),domain.checkInValues());
  assert.equal(inspect(cHard,catalog[0]).blocked,'recovery');
  assert.equal(inspect(cEasy,catalog[0]).blocked,'');
  assert.ok(inspect(cHard,catalog[1]).penalty > inspect(cEasy,catalog[1]).penalty);
  assert.ok(inspect(cUnknown,catalog[1]).penalty > inspect(cEasy,catalog[1]).penalty);
  assert.ok(!compute(cHard).items.some(item=>item.id==='bench'));
  assert.equal(compute(cUnknown).unknownEffort,true);
  console.log('Hard chest yesterday:',compute(cHard).items.map(i=>i.id).join(', '));
});

test('isolation fills biceps when back is covered and soreness holds even with high energy',()=>{
  const empty = domain.muscleCoverage({},null,now);
  const coverage = {...empty,usable:1,gaps:{...Object.fromEntries(Object.keys(domain.MUSCLE_LABELS).map(id=>[id,0])),biceps:1,quads:1}};
  assert.ok(compute(coverage).items.some(i=>i.id==='db_curl'));
  const options = catalog.slice(0,3);
  const sore = compute(empty,{energy:'high',sore:['triceps','shoulders']},options);
  assert.ok(sore.items.every(i=>i.id!=='bench'));
  assert.ok(!sore.items.some(i=>i.id==='machine_press'));
  assert.deepEqual(plain(compute(empty,{sore:[]},options)),plain(compute(empty,{},options)));
  const low = compute(empty,{energy:'low'},options);
  const high = compute(empty,{energy:'high'},options);
  assert.ok(low.items[0].demand <= high.items[0].demand);
  console.log('Back covered, biceps behind:',compute(coverage).items.map(i=>i.id).join(', '));
});

test('equipment limits keep narrow catalogues useful without recommending unavailable gear',()=>{
  const onlyCable = domain.availableAdaptiveExercises({gym:true,answers:{equipment:'Cable only'}},new Set(['bench']));
  assert.equal(onlyCable('lat_pd'),true);
  assert.equal(onlyCable('bench'),false);
  assert.equal(onlyCable('dead_bug'),true);
  const noBench = domain.availableAdaptiveExercises({gym:true,answers:{equipment:'Full gym, no bench'}},new Set());
  assert.equal(noBench('bench'),false);
  assert.equal(noBench('machine_press'),true);
  const noProfile = domain.availableAdaptiveExercises(null,new Set());
  assert.equal(noProfile('wall_push'),true);
  assert.equal(noProfile('machine_press'),false);
  const dumbbells = domain.availableAdaptiveExercises({gym:false,answers:{equipment:'Dumbbells only'}},new Set());
  for (const id of ['db_floor_press','db_wrist_curl','db_reverse_curl','heel_dig_bridge','side_lying_adduction','prone_back_extension'])
    assert.ok(dumbbells(id),id);
  for (const id of ['flat_db','hip_adduction','leg_curl','back_ext'])
    assert.ok(!dumbbells(id),id);
  const listed = domain.availableAdaptiveExercises({gym:true,answers:{equipment:'Dumbbells, cable, bench'}},new Set());
  assert.ok(listed('flat_db'));
  assert.ok(listed('lat_pd'));
  assert.ok(!listed('leg_curl'));
});

test('a mostly covered week still yields a useful hour-long gym suggestion',()=>{
  const empty = domain.muscleCoverage({},null,now);
  const credits = {...empty.credits,chest:3,shoulders:1.5,upperBack:2,lats:2,biceps:2,triceps:2,
    forearms:1,core:2,glutes:3,quads:3,hamstrings:1,calves:2};
  const gaps = Object.fromEntries(Object.entries(credits).map(([id,value])=>[id,Math.max(0,2-value)]));
  const recent = session('upper',23,{bench:[set(stamp(23),{rir:0}),set(stamp(23),{rir:0}),set(stamp(23),{rir:0})]});
  const coverage = {...domain.muscleCoverage({recent},null,now),credits,gaps};
  vm.runInContext("personalPlan = {gym:true, answers:{equipment:'Full gym'},isExcluded:()=>false};",context);
  const options = domain.adaptiveCatalogue({s:{},wk:1});
  const plan = domain.adaptiveWorkout({now,coverage,catalog:options,checkIn:{minutes:60},preferGym:true});
  const short = domain.adaptiveWorkout({now,coverage,catalog:options,checkIn:{minutes:30},preferGym:true});
  assert.ok(plan.items.every(item=>item.id !== 'chair_squat'));
  assert.ok(plan.minutes >= 48 && plan.minutes <= 60, String(plan.minutes));
  assert.ok(plan.items.length >= 6 && plan.items.length > short.items.length);
  assert.ok(!plan.items.some(item=>item.id==='bench'));
  assert.equal(new Set(plan.items.map(i=>i.pattern)).size,plan.items.length);
  for (const id of ['forearms','hamstrings','lowerBack','adductors'])
    assert.ok(plan.covered.includes(id), id);
  assert.equal(coverage.credits.lowerBack,0);
  assert.equal(coverage.credits.adductors,0);
  console.log('Mostly covered week:',plan.minutes,'minutes;',plan.items.map(i=>i.id).join(', '));
  vm.runInContext("personalPlan = null;",context);
});

test('suggested workouts repeat recovered lifts, fill direct lateral work and protect the lower back',()=>{
  const {suggestedWorkoutPolicy,adjustSuggestedCandidates} = vm.runInContext(
    '({suggestedWorkoutPolicy,adjustSuggestedCandidates})',context);
  const older = session('older',55,{machine_press:[set(stamp(55))],face_pull:[set(stamp(55))]});
  const hard = session('hard',26,{rdl:Array.from({length:4},()=>set(stamp(26),{rir:0}))});
  const coverage = domain.muscleCoverage({older,hard},null,now);
  const policy = suggestedWorkoutPolicy(coverage.evidence,now);
  assert.equal(policy.easeOff,true);
  assert.equal(policy.needsLateralRaises,true);
  const candidates = [...catalog,item('db_lat_raise','shoulders','upper',1,190),
    item('back_ext','lowerBack','lower',1,160),item('bent_barbell_row','row','upper',3,260,true)];
  const prepared = adjustSuggestedCandidates(candidates,policy,now,new Set(['machine press','rdl']));
  const press = prepared.find(item=>item.id==='machine_press');
  assert.equal(press.recentlyTrained,false);
  assert.ok(press.continuity > 0);
  assert.ok(!prepared.some(item=>item.id==='rdl'),'no heavy hinges');
  assert.ok(prepared.some(item=>item.id==='back_ext'),'light direct work for the lower back stays');
  const plan = compute(coverage,{minutes:30},prepared);
  assert.ok(plan.items.some(item=>item.id==='db_lat_raise'));
  assert.ok(plan.items.every(item=>item.id!=='bent_barbell_row'));
  assert.ok(plan.minutes<=30);
  assert.ok(compute(coverage,{sore:['shoulders']},prepared).items.every(item=>item.id!=='db_lat_raise'));
});

test('a muscle under the weekly goal takes the place of one that reached it',()=>{
  const {suggestedWorkoutPolicy,adjustSuggestedCandidates} = vm.runInContext(
    '({suggestedWorkoutPolicy,adjustSuggestedCandidates})',context);
  const empty = domain.muscleCoverage({},null,now);
  const older = session('older',80,{bench:[set(stamp(80))]});
  const credits = Object.fromEntries(Object.keys(empty.credits).map(id=>[id,id==='lowerBack' ? 1 : 3]));
  const gaps = Object.fromEntries(Object.entries(credits).map(([id,value])=>[id,Math.max(0,2-value)]));
  const coverage = {...domain.muscleCoverage({older},null,now),credits,gaps};
  vm.runInContext("personalPlan = {gym:true, answers:{equipment:'gym'},isExcluded:()=>false};",context);
  const policy = suggestedWorkoutPolicy(coverage.evidence,now);
  const options = recent => adjustSuggestedCandidates(domain.adaptiveCatalogue({s:{},wk:1},coverage,false,{},policy),policy,now,recent);
  const plan = (minutes,extra = {}) => domain.adaptiveWorkout({now,coverage,catalog:options(extra.recent || new Set()),
    checkIn:{minutes,sore:extra.sore || []},targets:['chest','calves','glutes'],fill:true,preferGym:true});
  const back = result => result.items.some(item => item.roles.lowerBack === 1);
  for (const minutes of [30,45,60]) {
    const result = plan(minutes);
    assert.ok(back(result),minutes+' minutes: '+result.items.map(item=>item.id));
    assert.ok(result.minutes <= minutes);
    assert.deepEqual(plain(result.deferred),[]);
  }
  // Having done the exercise lately is no reason to leave the muscle out. Soreness is.
  const key = vm.runInContext('exerciseNameKey',context);
  assert.ok(options(new Set([key('back_ext')])).some(item => item.id === 'back_ext' && item.recentlyTrained));
  assert.ok(back(plan(60,{recent:new Set([key('back_ext')])})));
  const sore = plan(60,{sore:['lowerBack']});
  assert.ok(!back(sore));
  assert.deepEqual(plain(sore.deferred),[{id:'lowerBack',reason:'sore'}]);
  vm.runInContext('personalPlan = null;',context);
});

test('suggested load increases require two visits at the rep ceiling with reserve',()=>{
  const {rxFor,suggest,suggestedWeightPace} = vm.runInContext('({rxFor,suggest,suggestedWeightPace})',context);
  const rx = rxFor({id:'machine_press',coached:true,sets:2,lo:8,hi:12,rir:[3,4]},2,{});
  assert.equal(rx.rlo,3);
  const visit = rir => ({sets:[{w:50,r:12,rir:null},{w:50,r:12,rir}]});
  assert.equal(suggest('machine_press',rx,[visit(3)],{}).load,50);
  assert.ok(suggest('machine_press',rx,[visit(0),visit(3)],{}).load<50);
  assert.ok(suggest('machine_press',rx,[visit(3),visit(4)],{}).load>50);
  const kind = (...visits) => suggest('machine_press',rx,visits,{inc:{machine_press:5}}).kind;
  assert.equal(kind(visit(null),visit(null)),'up','two visits at the ceiling are enough without RIR');
  assert.equal(kind(visit(null),visit(3)),'up');
  assert.equal(kind(visit(null)),'steady');
  assert.equal(kind(visit(null),visit(2)),'steady','a recorded effort above the target still counts');
  const light = (r,rir=null) => ({sets:[{w:20,r,rir:null},{w:20,r,rir}]});
  assert.equal(kind(light(12),light(12)),'steady','a step of 25% needs proof');
  assert.equal(kind(light(14),light(14)),'up');
  assert.equal(kind(light(12,3),light(12,3)),'up');
  const next = suggest('machine_press',rx,[{sets:[{w:50,r:10,rir:null},{w:50,r:9,rir:null}]}],{});
  assert.equal(next.kind,'reps');
  assert.deepEqual([...next.reps],[11,10]);
  const settings = {startDate:domain.addDays(day,-20)};
  const weights = Object.fromEntries(Array.from({length:8},(_,i)=>[
    domain.addDays(day,(i-7)*3),{kg:69+i*0.18}
  ]));
  assert.equal(suggestedWeightPace(weights,settings,day,'Build muscle'),true);
  assert.equal(suggestedWeightPace(weights,settings,day,'Maintenance'),false);
  assert.equal(suggestedWeightPace({},settings,day,'Build muscle'),false);
});

test('the workout in progress never changes its own suggested load',()=>{
  const {exerciseWorkoutHistory} = vm.runInContext('({exerciseWorkoutHistory})',context);
  const past = session('past',48,{machine_press:[set(stamp(48),{w:50,r:12,rir:3})]});
  const current = {...session('current',1,{machine_press:[set(stamp(1),{w:50,r:12,rir:0})]}),status:'active'};
  const history = exerciseWorkoutHistory('machine_press',{past,current},{id:'preview',date:day,startedAt:now},true);
  assert.deepEqual([...history].map(visit=>visit.id),['past']);
});

test('new library entries and legacy names contribute to the appropriate coverage groups',()=>{
  const a = session('a',100,{hyperextension:[set(stamp(100))],'Dumbbell Wrist Curl':[set(stamp(100))]});
  const b = session('b',101,{heel_dig_bridge:[set(stamp(101))],'Side-Lying Hip Adduction':[set(stamp(101))]});
  const coverage = domain.muscleCoverage({a,b},null,now);
  assert.equal(coverage.credits.lowerBack,1);
  assert.equal(coverage.credits.forearms,1);
  assert.equal(coverage.credits.hamstrings,1);
  assert.equal(coverage.credits.glutes,0.5);
  assert.equal(coverage.credits.adductors,1);
  assert.equal(coverage.credits.core,0);
});

test('selector exceptions expose the manual fallback and never enable starting a phantom plan',()=>{
  const preview = {innerHTML:''}, button = {disabled:false};
  const fields = {'adaptive-preview':preview,'adaptive-time-error':{},'adaptive-sore-summary':{},
    sheetIn:{querySelector:()=>button,querySelectorAll:()=>[]}};
  const sandbox = vm.createContext({
    window:context.window,esc:vm.runInContext('esc',context), $:id=>fields[id], S:{sessions:{},settings:{},loaded:{}}, navigator:{onLine:false},
    ctx:()=>({}), personalPlan:null, checkInValues:()=>({invalidTime:false}),
    muscleCoverage:()=>({}), adaptiveWorkout:()=>{throw new Error('fixture selector error');},
    layoutOf:()=>({}), holdPrescription:x=>x, exInfo:()=>({}), sl:()=>({}),
    rxFor:()=>({sets:2,rest:90}), workSec:()=>40, muscleRoles:()=>({}), Diag:{log(){}},
  });
  vm.runInContext(read('adaptive-planner')+'\n'+read('adaptive-start')+'\n'+
    'adaptiveWorkout=()=>{throw new Error("fixture selector error")}; adaptiveStart={sore:new Set()}; refreshAdaptivePreview(true); assertEmpty = adaptiveStart.plan === null;',sandbox);
  assert.equal(button.disabled,true);
  assert.equal(sandbox.assertEmpty,true);
  assert.match(preview.innerHTML,/role="status"/);
});

test('exercise thumbnails choose the final bundled frame and keep unknown variants distinct',()=>{
  const media = JSON.parse(readFileSync(new URL('../src/server/guide-media.json',import.meta.url),'utf8'));
  for (const frames of Object.values(domain.REPDB_FRAMES)) {
    assert.ok(frames.length);
    for (const path of frames) {
      const bytes = Buffer.from(media[path],'base64');
      assert.equal(bytes.toString('ascii',8,12),'WEBP');
    }
  }
  for (const id of Object.keys(catalogue)) {
    const frames = domain.exerciseFrames(id);
    assert.ok(frames.length && domain.exerciseGuideKey(id), id);
    for (const path of frames) assert.equal(Buffer.from(media[path],'base64').toString('ascii',8,12),'WEBP',path);
    assert.ok(domain.exerciseThumbnail(id).includes(frames.at(-1)), id);
  }
  for (const [label, id] of [['Lat Pulldown (Cable)','lat_pd'],['Bench Press (Dumbbell)','flat_db'],['Straight Arm Pulldown (Cable)','straight_arm_pd']]) {
    assert.equal(domain.exerciseGuideKey(label),id);
    assert.deepEqual(domain.exerciseFrames(label),domain.exerciseFrames(id));
  }
  assert.match(domain.exerciseThumbnail('Barbell Bent-Over Row'),/bent_barbell_row-1\.webp/);
  assert.match(domain.exerciseThumbnail('dumbbell floor press'),/db_floor_press-1\.webp/);
  assert.match(domain.exerciseThumbnail('plank'),/plank-0\.webp/);
  assert.doesNotMatch(domain.exerciseThumbnail('unmatched custom variant'),/<img/);
  assert.match(domain.exerciseIdentity('bench','<custom>'),/&lt;custom&gt;/);
});

test('full gym plans choose ready equipment exercises ahead of lighter fallbacks',()=>{
  const empty = domain.muscleCoverage({},null,now);
  const pairs = [
    ['chair_squat','leg_press','knee','lower'],
    ['prone_w','rev_pec','row','upper'],
    ['heel_dig_bridge','leg_curl','hamstrings','lower'],
    ['prone_back_extension','back_ext','lowerBack','lower'],
  ];
  for (const [bodyweight,equipment,pattern,area] of pairs) {
    const lighter = item(bodyweight,pattern,area,1,140);
    const choice = item(equipment,pattern,area,2,270);
    const plan = (candidates,checkIn={}) => domain.adaptiveWorkout({now,coverage:empty,checkIn,catalog:candidates,preferGym:true});
    assert.equal(plan([lighter,choice]).items[0].id,equipment);
    assert.equal(plan([lighter]).items[0].id,bodyweight);
    assert.equal(plan([lighter,choice],{minutes:11}).items[0].id,bodyweight);
  }
  const lighter = item('chair_squat','knee','lower',1,140);
  const choice = item('leg_press','knee','lower',2,270);
  const recent = session('recent',4,{leg_press:[set(stamp(4),{rir:0}),set(stamp(4),{rir:0}),set(stamp(4),{rir:0})]});
  const coverage = domain.muscleCoverage({recent},null,now);
  const cautious = domain.adaptiveWorkout({now,coverage,catalog:[lighter,choice],preferGym:true});
  assert.ok(cautious.items.every(item=>item.id !== 'leg_press'));
  const sore = domain.adaptiveWorkout({now,coverage:empty,catalog:[lighter,choice],checkIn:{sore:['quads']},preferGym:true});
  assert.ok(sore.items.every(item=>item.id !== 'leg_press'));
});

test('all four equipment variants show their own bundled end pose',()=>{
  const media = JSON.parse(readFileSync(new URL('../src/server/guide-media.json',import.meta.url),'utf8'));
  for (const id of ['lp_calf','incline_machine','plate_tbar','pendulum_squat']) {
    const match = domain.exerciseThumbnail(id).match(/src="([^"]+)"/);
    assert.ok(match,id);
    assert.ok(match[1].endsWith(id+'-end.webp'));
    assert.equal(Buffer.from(media[match[1]],'base64').toString('ascii',8,12),'WEBP');
  }
});


test('every built-in exercise card has English instructions in the translation table',()=>{
  const english = JSON.parse(readFileSync(new URL('../locale.en.json',import.meta.url),'utf8'));
  for (const [id,guide] of Object.entries(domain.EXERCISE_GUIDES)) {
    for (const field of ['form','mistakes']) {
      if (!guide[field]) continue;
      assert.ok(english[guide[field]],id+' '+field);
      assert.doesNotMatch(english[guide[field]],/[Ա-Ֆա-և]/,id+' '+field);
    }
  }
});

test('hold countdown can finish early, switch sides, and log the shorter side',()=>{
  const controls = read('workout-controls');
  const transition = vm.runInNewContext(controls.slice(controls.indexOf('function holdTransition'),controls.indexOf('function advanceHold'))+'\nholdTransition');
  const start = {mode:'work',end:21000,hold:{sides:2,side:1,duration:20,started:1000}};
  assert.equal(transition(start,3000),null);
  assert.equal(transition(start,1200,true),null);
  const switching = transition(start,13000,true);
  assert.equal(switching.mode,'switch');
  assert.equal(switching.end,18000);
  assert.equal(transition(switching,17999),null);
  const second = transition(switching,18000);
  assert.equal(second.hold.side,2);
  assert.equal(transition(second,38000).seconds,12);
  assert.equal(transition(second,23000,true).seconds,5);
  const single = {...start,hold:{...start.hold,sides:1}};
  assert.equal(transition(single,21000).seconds,20);
});

test('template technique cards have English setup and cues for every imported entry',()=>{
  const pairs = vm.runInNewContext(read('exercise-technique')+'\n[EXERCISE_TECHNIQUE,ENGLISH_TECHNIQUE]');
  assert.equal(Object.keys(pairs[0]).length,50);
  for (const [id,card] of Object.entries(pairs[0])) {
    assert.ok(card.set.length && card.cue.length && card.q,id);
    assert.ok(pairs[1][id]?.every(Boolean),id);
  }
});

test('exercise picker renders one selected language and searches names in either language',()=>{
  const sheets = read('sheets');
  const fixture = vm.createContext({...context,document:{documentElement:{lang:'en'},body:{nodeType:0}},window:{}});
  loadLocale(fixture);
  const runPicker = vm.runInContext([
    read('training-domain'),
    library.slice(0,library.indexOf('function recordedExerciseGroups')),
    read('muscle-coverage'),
    sheets.slice(sheets.indexOf('const EXERCISE_SEARCH_ALIASES'),sheets.indexOf('function createCustomExercise')),
    "const draft = {exercises:[]}; const S = {sessions:{},exercises:{},draft};",
    "const result = {}; const $ = () => ({querySelector: selector => selector === '.exercise-picker-list' ? result : null});",
    "exercisePicker = {draft,muscle:'core'};",
    "(language,query) => { window.trainingLocale.setLanguage(language); renderExerciseChoices(query); return result.innerHTML; }",
  ].join('\n'),fixture);

  const englishRows = runPicker('en','պլանկ');
  assert.match(englishRows,/data-id="plank".*?>Plank</);
  assert.match(englishRows,/How to do it/);
  assert.doesNotMatch(englishRows,/[\u0531-\u0586]/u);
  const armenianRows = runPicker('hy','plank');
  assert.match(armenianRows,/data-id="plank".*?>Պլանկ</);
  assert.match(armenianRows,/Ինչպես կատարել/);
  assert.doesNotMatch(armenianRows,/>Plank<|>Side Plank<|How to do it/);
  assert.match(runPicker('en','Original custom movement'),/Create exercise.*Original custom movement/);
  const runSwap = vm.runInContext(`(query) => {
    exercisePicker = {draft,exercise:{ex:'bench',slot:'bench'},muscle:null};
    renderExerciseChoices(query);
    return result.innerHTML;
  }`,fixture);
  assert.match(runSwap(''),/data-id="incline_db"/);
  assert.doesNotMatch(runSwap(''),/data-id="(?:lat_pd|bench)"/);
  assert.match(runSwap('lat pulldown'),/data-id="lat_pd"/);

});

test('workout timer and history use selected-language labels before rendering',()=>{
  const fixture = vm.createContext({
    ...context,document:{documentElement:{lang:'en'},body:{nodeType:0}},window:{},setInterval(){},
  });
  loadLocale(fixture);
  const render = vm.runInContext([
    read('training-domain'),read('workout-session'),read('workout'),read('workout-controls'),read('workout-icons'),completedDetailsSource,
    exerciseSearchSource,
    "const record = {id:'csv-20261126-1910',day:'Imported',layout:'full',status:'done',date:'2026-11-26',week:1,deload:true,exercises:[]};",
    "const S = {form:{},sessions:{[record.id]:record},timer:{end:Date.now()+60000,mode:'rest'}};",
    "(language) => { window.trainingLocale.setLanguage(language); return { history:viewWorkoutHistory(), dock:dockHtml(record), side:timerLab({hold:{sides:2,side:2},mode:'work'},0), next:timerLab({end:0},0) }; }",
  ].join('\n'),fixture);
  const englishUI = render('en');
  assert.match(englishUI.history,/November 2026.*Shoulders, Chest &amp; Legs.*Sets logged: 0.*Deload/);
  assert.match(englishUI.dock,/aria-label="Add 30 seconds".*aria-label="Stop timer".*>Rest<.*Finish workout/);
  assert.equal(englishUI.side,'Side 2');
  assert.equal(englishUI.next,'Next set');
  assert.doesNotMatch(englishUI.history + englishUI.dock,/[\u0531-\u0586]/u);
  const armenianUI = render('hy');
  assert.match(armenianUI.history,/Ուսեր, կուրծք և ոտքեր.*Թեթևացման շաբաթ/);
  assert.match(armenianUI.dock,/aria-label="Ավելացնել 30 վայրկյան".*>Հանգիստ<.*Ավարտել մարզումը/);
  assert.equal(armenianUI.side,'Կողմ 2');
  assert.equal(armenianUI.next,'Հաջորդ սեթը');
});

test('history search reaches older workouts and searches only logged exercises',()=>{
  const fixture = vm.createContext({...context,S:{exercises:{}}});
  const search = vm.runInContext([
    read('training-domain'),library.slice(0,library.indexOf('function recordedExerciseGroups')),
    read('workout'),exerciseSearchSource,
    '(records, query) => matchWorkoutHistory(doneSessions(records).reverse(),query).map(session => session.id)',
  ].join('\n'),fixture);
  const past = workout('old','2026-09-01',{bench:[{done:true}]});
  const skipped = workout('skipped','2026-12-05',{bench:[{done:false}]});
  const draft = workout('draft','2026-12-07',{bench:[{done:true}]},'active');
  const recent = Array.from({length:45},(_,i)=>workout('new-'+i,'2026-12-06',{calf:[{done:true}]}));
  const sessions = Object.fromEntries([past,skipped,draft,...recent].map(record=>[record.id,record]));
  assert.deepEqual(plain(search(sessions,'bench')),['old']);
  assert.deepEqual(plain(search(sessions,'2026-09-01')),['old']);
});

test('history calendar supports leap days and shows each completed workout on the chosen date',()=>{
  const fixture = vm.createContext({...context});
  const render = vm.runInContext([
    read('training-domain'),read('workout-session'),read('workout'),read('workout-icons'),completedDetailsSource,
    "function workoutExerciseName(exercise){return exercise.ex;} function exerciseNameButton(id){return esc(id);}",
    '(records,day) => { workoutHistoryDay = day; return {html:workoutHistoryCalendar(doneSessions(records).reverse()),cells:historyCalendarDays(day)}; }',
  ].join('\n'),fixture);
  const sessions = Object.fromEntries([
    {...workout('first','2024-02-29',{bench:[{done:true,w:30,r:8}],squat:[{done:false}]}),day:'A'},
    {...workout('second','2024-02-29',{calf:[{done:true,w:10,r:15}]}),day:'B'},
    {...workout('active','2024-02-29',{rdl:[{done:true,w:40,r:8}]},'active'),day:'C'},
  ].map(record=>[record.id,record]));
  const chosen = render(sessions,'2024-02-29');
  assert.equal(chosen.cells[0],'');
  assert.equal(chosen.cells[3],'2024-02-01');
  assert.equal(chosen.cells.filter(Boolean).length,29);
  assert.match(chosen.html,/data-day="2024-02-29"[^>]+(?:2)[^>]+aria-pressed="true"[^>]*><span>29<\/span><span class="history-day-dots"[^>]*><i><\/i><i><\/i>/);
  assert.match(chosen.html,/<dt>bench<\/dt>/);
  assert.match(chosen.html,/<dt>calf<\/dt>/);
  assert.doesNotMatch(chosen.html,/<dt>(?:squat|rdl)<\/dt>/);
  assert.equal((chosen.html.match(/class="session-muscle-map"/g) || []).length,1);
  assert.match(chosen.html,/class="muscle-region n2" data-muscle-shape="chest"/);
  assert.match(chosen.html,/class="muscle-region n2" data-muscle-shape="calves"/);
  assert.match(chosen.html,/class="muscle-region n1" data-muscle-shape="triceps"/);
  assert.match(chosen.html,/class="muscle-region n0" data-muscle-shape="quads"/);
  assert.match(render(sessions,'2024-02-28').html,/No workouts logged on this day/);
});

test('the session body map uses the strongest completed work role across its workouts',()=>{
  const {workoutMuscleRoles,workoutMuscleMap} = vm.runInContext('({workoutMuscleRoles,workoutMuscleMap})',context);
  const first = workout('one','2025-02-01',{bench:[{done:true}],calf:[{done:true,type:'warm-up'}],squat:[{done:false}]});
  const second = workout('two','2025-02-01',{pushdown:[{done:true}]});
  assert.deepEqual(plain(workoutMuscleRoles([first,second])),{triceps:1,shoulders:0.5,chest:1});
  assert.equal(workoutMuscleMap([workout('empty','2025-02-01',{bench:[{done:false}]})]),'');
});

test('planner and coverage show selected-language explanations and labels before DOM translation',()=>{
  const coverage = domain.muscleCoverage({},null,now);
  const bench = {...catalog[0],original:'bench',sets:1,bonus:true};
  const plan = {items:[bench],minutes:15,starter:true,unknownEffort:true,covered:['chest'],
    deferred:[{id:'triceps',reason:'sore'}]};
  const panel = vm.runInContext('muscleCoveragePanel',context);
  const render = language => {
    context.window.trainingLocale.setLanguage(language);
    return domain.adaptivePreviewMarkup(plan,[],{minutes:30},true,coverage) + panel(coverage,false);
  };
  try {
    const en = render('en');
    assert.match(en,/1 set · Optional/);
    assert.match(en,/You marked this muscle sore<\/b><span>Triceps/);
    assert.match(en,/Lower back/);
    assert.doesNotMatch(en,/[\u0531-\u0586]/u);
    const hy = render('hy');
    assert.match(hy,/Նշված մկանային ցավոտություն<\/b><span>Տրիցեպս/);
    assert.match(hy,/Մեջքի ստորին մաս/);
    assert.doesNotMatch(hy,/Why this workout|Triceps|Lower back|Optional/);
  } finally {
    context.window.trainingLocale.setLanguage('en');
  }
});

test('Progress renders in the selected language before DOM translation',()=>{
  const fixture = vm.createContext({...context,window:{},document:{documentElement:{lang:'en'},body:{nodeType:0}},
    S:{weights:{},body:{},inbody:{},sessions:{}},fv:()=>'',dateField:()=>'<input type="date">',personalPlan:null});
  loadLocale(fixture);
  const render = vm.runInContext([read('training-domain'),read('progress'),read('navigation'),
    '(language,date)=>{window.trainingLocale.setLanguage(language);const c={s:{},t:date};' +
    'return [sectionNav("progress"),weightChart(c.s),progressMeasurements(c),progressStrength(c)].join("");}'].join('\n'),fixture);
  const en=render('en',day);
  assert.doesNotMatch(en,/[\u0531-\u0586]|Apple Health/u);
  assert.match(en,/Skeletal muscle mass/);
  const hy=render('hy',day);
  assert.doesNotMatch(hy,/Apple Health|Skeletal muscle mass|Save measurement/);
});

test('Settings remain localized without nutrition forms; legacy settings stay intact',()=>{
  const fixture=vm.createContext({...context,window:{},document:{documentElement:{lang:'en'},body:{nodeType:0}},
    completions:new Map(),fv:()=>'',dateField:()=>'<input type="date">',exerciseMediaCredit:()=>'',VER:'test',
    S:{settings:{nutritionTargets:{kcal:2200},nutritionChanges:[{date:day,targets:{kcal:2200}}],events:[{date:day,type:'travel'}]}},
    personalPlan:{answers:{}}});
  loadLocale(fixture);
  const sheets=read('sheets');
  const render=vm.runInContext([read('training-domain'),read('workout-icons'),
    sheets.slice(sheets.indexOf('function languageSettings'),sheets.indexOf('function syncSheet')),
    '(language)=>{window.trainingLocale.setLanguage(language);return [undefined,"program","timer","data","advanced"].map(settingsSheet).join("");}'].join('\n'),fixture);
  const before=JSON.stringify(fixture.S.settings);
  const en=render('en').replaceAll('Հայերեն','');
  assert.doesNotMatch(en,/[\u0531-\u0586]|Save targets|Maintenance estimate|nutrition-\w+/u);
  assert.match(en,/Settings/);
  assert.match(render('hy'),/Կարգավորումներ/);
  assert.equal(JSON.stringify(fixture.S.settings),before);
});

test('the four-tab navigation migrates retired nutrition and program links',()=>{
  const fixture=vm.createContext({S:{tab:'today'}, location:{hash:'#food/checkin'},
    window:{history:{replaceState(_state,_title,hash){fixture.location.hash=hash;}}}});
  const nav=vm.runInContext(read('navigation')+'\n({SECTIONS,readRoute,migrateLegacyRoute})',fixture);
  assert.deepEqual(Object.keys(nav.SECTIONS),['today','workout','progress','library']);
  for (const hash of ['#food','#food/meals','#food/targets','#food/checkin']) {
    assert.deepEqual({...nav.readRoute(hash)},{tab:'progress',pane:'weight'});
    fixture.location.hash=hash;
    nav.migrateLegacyRoute();
    assert.equal(fixture.location.hash,'#progress/weight');
  }
  for (const [hash,pane] of [['#program','exercises'],['#program/overview','exercises'],['#program/review','exercises'],['#program/library','exercises'],['#program/routines','routines']]) {
    assert.deepEqual({...nav.readRoute(hash)},{tab:'library',pane});
    fixture.location.hash=hash;
    nav.migrateLegacyRoute();
    assert.equal(fixture.location.hash,'#library/'+pane);
  }
  assert.deepEqual({...nav.readRoute('#library')},{tab:'library',pane:'exercises'});
  assert.equal(nav.readRoute('#food/unknown'),null);
  assert.equal(nav.readRoute('#program/unknown'),null);
  assert.equal(nav.readRoute('#library/review'),null);
});

test('routine start and confirmation both protect local and remote unfinished workouts',()=>{
  const routes=[], previews=[], started=[];
  const fixture=vm.createContext({S:{sessions:{}},showRoute:(...args)=>routes.push(args),
    $:()=>({value:'2026-12-01'}),fv:()=>'',today:()=>day,ctx:()=>({s:{}}),
    layoutOf:()=>({A:{}}),openSheet:value=>previews.push(value),
    startSheet:(routine,date)=>({routine,date}),newDraft:(routine,date)=>({routine,date}),
    activateWorkout:draft=>started.push(draft),closeSheet:()=>{}});
  const start=vm.runInContext('({' + actionsSource.slice(actionsSource.indexOf('  startDay(b){'),actionsSource.indexOf('  adaptiveOpen(button)')) + '})',fixture);
  const button={dataset:{day:'A',date:day}};
  for(const state of [{draft:{id:'local'},sessions:{}},{remoteDraft:'remote',sessions:{remote:{id:'remote'}}}]){
    fixture.S=state;
    start.startDay(button); start.startDayOk(button);
  }
  assert.deepEqual(routes,[['workout','train'],['workout','train'],['workout','train'],['workout','train']]);
  assert.equal(previews.length,0);
  assert.equal(started.length,0);
  fixture.S={sessions:{}};
  start.startDay(button); start.startDayOk(button);
  assert.deepEqual(plain(previews),[{routine:'A',date:day}]);
  assert.deepEqual(plain(started),[{routine:'A',date:day}]);
});

test('save status distinguishes synced, queued, offline and conflicting changes',()=>{
  const fixture=vm.createContext({...context,window:{},document:{documentElement:{lang:'en'},body:{nodeType:0}},
    navigator:{onLine:true},S:{mode:'cloud',loaded:{sessions:true}},esc:String});
  loadLocale(fixture);
  const store=read('store'),sheets=read('sheets');
  const render=vm.runInContext([read('workout-icons'),
    'const Store={pend:{},busy:{},failedReads:new Set(),',
    store.slice(store.indexOf('  state(){'),store.indexOf('function updateSync()')),
    sheets.slice(sheets.indexOf('const SYNC_PRESENTATION'),sheets.indexOf('function syncSheet')),
    '(lang,{mode="cloud",online=true,pending={},busy={}}={})=>{window.trainingLocale.setLanguage(lang);' +
    'S.mode=mode;navigator.onLine=online;Store.pend=pending;Store.busy=busy;return syncCurrent(Store.state());}'
  ].join('\n'),fixture);
  const saved=render('en');
  assert.match(saved,/Saved to the cloud/);
  assert.doesNotMatch(saved,/awaiting confirmation|Retry now/);
  assert.match(render('en',{pending:{a:{}}}),/1 change awaiting confirmation/);
  assert.match(render('en',{pending:{a:{},b:{}}}),/2 changes awaiting confirmation/);
  assert.match(render('en',{pending:{a:{}},busy:{a:1}}),/Syncing changes/);
  const offline=render('en',{online:false,pending:{a:{}}});
  assert.match(offline,/Cloud connection interrupted/);
  assert.doesNotMatch(offline,/Retry now|Saved to the cloud/);
  assert.match(render('en',{pending:{a:{conflict:true}}}),/Two versions of a workout/);
  assert.match(render('hy',{mode:'local'}),/Այս սարքում/);
  assert.doesNotMatch(render('hy',{mode:'local'}),/On this device|Retry now/);
});

test('Bulgarian hack squat has its own per-side log, muscle credits, machine option and reel image',()=>{
  const id='bulgarian_hack_squat';
  assert.equal(catalogue[id].unit,'side');
  const roles=domain.muscleRoles(id);
  assert.equal(roles.quads,1);
  assert.equal(roles.glutes,0.5);
  assert.equal(domain.availableAdaptiveExercises({answers:{equipment:'hack squat only'}},new Set())(id),true);
  assert.equal(domain.availableAdaptiveExercises({answers:{equipment:'dumbbells only'}},new Set())(id),false);
  const guide=domain.EXERCISE_GUIDES[id];
  assert.equal(guide.reel,'https://www.instagram.com/reel/Dffqg6ZyUoY/');
  assert.ok(domain.exerciseThumbnail(id).includes(guide.photo));
  const media=JSON.parse(readFileSync(new URL('../src/server/guide-media.json',import.meta.url),'utf8'));
  assert.equal(Buffer.from(media[guide.photo],'base64').toString('ascii',8,12),'WEBP');
});

test('Today maps and rows open primary matches with separate direct and assisting totals',()=>{
  const {todayMuscleDashboard,muscleLibrarySheet} = vm.runInContext('({todayMuscleDashboard,muscleLibrarySheet})',context);
  const done = session('recent',24,{bench:[set(stamp(24)),set(stamp(24))],'Lat Pulldown (Cable)':[set(stamp(24))]});
  const active = session('active',1,{pushdown:[set(stamp(1)),{done:false}]},'active');
  const coverage = domain.muscleCoverage({done},active,now);
  assert.equal(coverage.credits.triceps,1.5);
  assert.equal(coverage.credits.lats,1);
  for (const language of ['en','hy']) {
    context.window.trainingLocale.setLanguage(language);
    try {
      const html = todayMuscleDashboard(coverage,false,'');
      assert.match(html,/1.5\/2/);
      for(const id of Object.keys(domain.MUSCLE_LABELS)){
        assert.ok(html.split('data-act="muscleLibrary" data-muscle="'+id+'"').length >= 3);
        const sheet = muscleLibrarySheet(id,coverage);
        const matches = [...sheet.matchAll(/data-act="exerciseHistory" data-id="([^"]+)"/g)].map(match=>match[1]);
        assert.ok(matches.length,id);
        assert.deepEqual(matches.sort(),Object.keys(catalogue).filter(key=>domain.muscleRoles(key)[id]===1).sort());
      }
      const triceps = muscleLibrarySheet('triceps',coverage);
      assert.match(triceps,/class="v">1<.*class="v">2</);
      if(language==='en') assert.doesNotMatch(html+triceps,/[\u0531-\u0586]/u);
      else assert.match(triceps,/Տրիցեպս/);
    } finally {
      context.window.trainingLocale.setLanguage('en');
    }
  }
});

test('muscle bars retain dates, same-day sessions and the partial first day of a rolling week',()=>{
  const {coverageDays,todayMuscleDashboard} = vm.runInContext('({coverageDays,todayMuscleDashboard})',context);
  const first = session('early',167,{bench:[set(stamp(167))]});
  const second = session('late',2,{bench:[set(stamp(2)),set(stamp(2))],pushdown:[set(stamp(2))]});
  const third = session('third',1,{bench:[set(stamp(1))]});
  const coverage = domain.muscleCoverage({first,second,third},null,now);
  const days = coverageDays(coverage);
  assert.equal(days.length,8);
  assert.equal(days.at(-1).values.chest,2);
  assert.equal(days.at(-1).values.triceps,1.5);
  assert.equal(days[0].initial,days.at(-1).initial);
  assert.equal(days.at(-1).initial,'T');
  for(const id of Object.keys(domain.MUSCLE_LABELS)){
    assert.equal(days.reduce((sum,d)=>sum+(d.values[id] || 0),0),coverage.credits[id]);
  }
  assert.equal(coverageDays(domain.muscleCoverage({first,second,third},null,now+hour)).length,7);
  assert.match(todayMuscleDashboard(coverage,false,''),/Thursday|Tuesday/);
});

test('muscle detail lists the actual exercises and completed sets by date, separately from library matches',()=>{
  const print = vm.runInContext('muscleLibrarySheet',context);
  const earlier = session('earlier',25,{bench:[set(stamp(25)),set(stamp(25)),set(stamp(25),{warmup:true})]});
  earlier.exercises[0].displayName = 'Bench · paused <variation>';
  const expired = session('expired',169,{oh_ext:[set(stamp(169))]});
  const draft = session('active',1,{pushdown:[set(stamp(1))],db_oh_ext:[{done:false}]},'active');
  const data = domain.muscleCoverage({earlier,expired},draft,now);
  const sheet = print('triceps',data);
  const log = sheet.slice(sheet.indexOf('Exercises logged'),sheet.indexOf('Each workout'));
  assert.match(log,/Primary sets · 1/);
  assert.match(log,/Assisting sets · 2/);
  assert.match(log,/Bench · paused &lt;variation&gt;/);
  assert.ok(log.indexOf('Primary sets · 1') < log.indexOf('Bench · paused'));
  assert.equal((log.match(/<li /g) || []).length,2);
  assert.doesNotMatch(log,/Overhead/);
  assert.match(print('calves',data),/No completed work sets for this muscle/);
});

test('upper-trap coverage gives shrugs their own credit and preserves upper-back work',()=>{
  const logged = session('upper-body',24,{
    'Dumbbell Shrug':[set(stamp(24)),set(stamp(24))],
    barbell_shrug:[{done:false}],
    cs_row:[set(stamp(24))],
    face_pull:[set(stamp(24))],
  });
  const coverage = domain.muscleCoverage({logged},null,now);
  assert.equal(coverage.credits.upperTraps,1);
  assert.equal(coverage.workSets.upperTraps,2);
  assert.equal(coverage.credits.upperBack,1);
  assert.equal(coverage.workSets.upperBack,2);
  const sheet = vm.runInContext('muscleLibrarySheet',context)('upperTraps',coverage);
  assert.match(sheet,/Dumbbell Shrug.*Primary sets · 2/);
  assert.match(sheet,/data-id="barbell_shrug"/);
  assert.doesNotMatch(sheet,/Face Pull|Chest-Supported/);
  const dumbbellGym = domain.availableAdaptiveExercises({answers:{equipment:'dumbbells only'}},new Set());
  assert.equal(dumbbellGym('db_shrug'),true);
  assert.equal(dumbbellGym('barbell_shrug'),false);
  for (const id of ['db_shrug','barbell_shrug']) {
    assert.equal(domain.muscleRoles(id).upperTraps,1);
    assert.equal(domain.exerciseFrames(id).length,2);
  }
});

test('week two with 11 of 15 groups at target reserves one direct shrug even outside routine slots',()=>{
  const snapshot = domain.muscleCoverage({row:session('row',100,{machine_row:[set(stamp(100))]})},null,now);
  for (const id of Object.keys(snapshot.credits)) {
    snapshot.credits[id] = id==='upperTraps' ? 0 : ['lowerBack','adductors','shoulders'].includes(id) ? 1 : 2;
    snapshot.gaps[id] = 2 - snapshot.credits[id];
  }
  try {
    for (const [equipment,expected] of [['','db_shrug'],['Dumbbells only','db_shrug'],['Barbells only','barbell_shrug'],['Machines only','machine_shrug'],['Cable only',null],['Full gym, no dumbbells','barbell_shrug']]) {
      context.testGear = equipment;
      vm.runInContext('personalPlan = {answers:{equipment:testGear},gym:!!testGear,workoutLayout:FOCUS_ROUTINES,isExcluded:()=>false}',context);
      const options = domain.adaptiveCatalogue({s:{},wk:2},snapshot);
      const plan = compute(snapshot,{minutes:60},options);
      assert.deepEqual(plain(plan.items.filter(i=>i.pattern==='shrug').map(i=>i.id)),expected?[expected]:[],equipment);
      assert.ok(plan.minutes<=60);
      if (expected) {
        assert.equal(plan.projected.upperTraps,1);
        assert.ok(!compute(snapshot,{minutes:60,energy:'high',sore:['upperTraps']},options).items.some(i=>i.pattern==='shrug'));
      }
    }
  } finally {
    vm.runInContext('personalPlan = null',context);
    delete context.testGear;
  }
});

test('a ready 0× primary beats partially covered work when only one exercise fits',()=>{
  const coverage = domain.muscleCoverage({done:session('chest',110,{bench:[set(stamp(110))]})},null,now);
  for (const id of ['db_shrug','calf']) {
    const direct = item(id,id,'upper',1,200);
    const press = item('bench','push','upper',2,200);
    assert.equal(compute(coverage,{minutes:12},[press,direct]).items[0].id,id);
  }
});

test('saved free-text equipment reaches the preview and the actual week-two draft',()=>{
  const actions = read('actions');
  const start = domain.addDays(day,-7);
  const fixture = vm.createContext({...context,crypto:{randomUUID:()=> 'fixture'},
    S:{settings:{startDate:start},sessions:{}}, ctx:()=>({s:{startDate:start},wk:2}),
    personalPlan:null, start,day,now});
  const run = vm.runInContext([
    read('training-domain'), library.slice(0,library.indexOf('function recordedExerciseGroups')),
    read('muscle-coverage'),read('adaptive-planner'),read('adaptive-start'),
    actions.slice(actions.indexOf('function makePlan'),actions.indexOf('function applyProfile')),
    read('workout').split('function hhmm')[0],
    `(equipment,disliked='',sore=[],confirmed=false)=>{
      personalPlan = makePlan({equipment,disliked,start,days:'3',duration:'13'},start);
      personalPlan.workoutLayout = {...personalPlan.layout,...FOCUS_ROUTINES};
      const coverage = muscleCoverage({},null,now);
      coverage.usable = 1;
      for (const id in coverage.gaps){
        coverage.credits[id] = id==='upperTraps' ? 0 : ['lowerBack','adductors','shoulders'].includes(id) ? 1 : 2;
        coverage.gaps[id] = 2-coverage.credits[id];
      }
      const catalog = adaptiveCatalogue(ctx(),coverage,confirmed);
      const plan = adaptiveWorkout({coverage,catalog,now,checkIn:{sore}});
      const preview = adaptivePreviewMarkup(plan,[],{minutes:60},false,coverage);
      const draft = newDraft('adaptive',day,plan);
      return {preview,shrugs:draft.exercises.filter(e=>e.ex.endsWith('_shrug')).map(e=>e.ex)};
    }`
  ].join('\n'),fixture);
  for (const gear of ['Yes','All','Ամեն ինչ կա','Fully equipped','2–40 kg','DBs and cables']) {
    const result=run(gear);
    assert.equal(result.shrugs.length,1,gear);
    assert.match(result.preview,/Shrug/);
  }
  for (const gear of ['Cable only','No equipment','Bodyweight only','No free weights or machines']) {
    assert.equal(run(gear).shrugs.length,0,gear);
  }
  assert.equal(run('Cable only','',[],true).shrugs[0],'db_shrug');
  assert.equal(run('Cable only','Dumbbell Shrug',[],true).shrugs.length,0);
  assert.equal(run('Yes','Dumbbell Shrug').shrugs.length,0);
  assert.equal(run('Yes','',['upperTraps']).shrugs.length,0);
});

test('a listed exercise is left out alone, and other words still match by name',()=>{
  const actions = read('actions'), start = domain.addDays(day,-7);
  const fixture = vm.createContext({...context,S:{exercises:{goblet:{name:'My goblet'}}}});
  const excluded = vm.runInContext([read('training-domain'),actions.slice(actions.indexOf('function makePlan'),actions.indexOf('function applyProfile')),
    `(answers,id)=>makePlan({equipment:'gym',days:'3',start:'${start}',...answers},'${start}').isExcluded(id)`].join('\n'),fixture);
  assert.equal(excluded({disliked:'Single-Leg Press'},'leg_press'),false);
  assert.equal(excluded({disliked:'Romanian Deadlift, leg press'},'leg_press'),true);
  assert.equal(excluded({disliked:'please no leg press'},'leg_press'),true);
  assert.equal(excluded({limits:'Leg Press hurts'},'leg_press'),true);
  assert.equal(excluded({disliked:'My goblet'},'goblet'),true);
  assert.equal(excluded({disliked:''},'leg_press'),false);
});

test('exercise JSON exports identify library entries and omit unlogged workout exercises',()=>{
  const fixture = vm.createContext({...context,S:{exercises:{'custom-fixture':{name:'Custom fixture'},'custom-pushdown':{name:'Triceps Pushdown (single arm)'}}}});
  const rows = vm.runInContext([
    read('training-domain'),
    library.slice(0,library.indexOf('function recordedExerciseGroups')),
    read('muscle-coverage'),
    'exerciseExportRows',
  ].join('\n'),fixture);
  const list = rows({exercises:[
    {ex:'bench',sets:[{done:true,w:'80'}]},
    {ex:'bench',sets:[{done:true}]},
    {ex:'machine_row',sets:[{done:false}]},
    {ex:'custom-pushdown',sets:[{done:true}]},
    {ex:'Imported Unknown',displayName:'Imported exercise',sets:[{done:true}]},
  ]});
  assert.equal(list.length,3);
  assert.equal(list[0].libraryId,'bench');
  assert.ok(list[0].primaryMuscles.includes('chest'));
  assert.equal(list[1].libraryId,'single_arm_pushdown');
  assert.deepEqual(plain(list[1].primaryMuscles),['triceps']);
  assert.equal(list[2].libraryId,null);
  assert.equal(list[2].name,'Imported exercise');
  assert.ok(!Object.hasOwn(list[0],'sets'));
  assert.ok(rows().some(item=>item.libraryId==='custom-fixture'));
});

test('automatic suggestions exclude recently logged exercises and their aliases for 72 hours',()=>{
  const recentExerciseHistory = vm.runInContext('recentExerciseHistory',context);
  const recent = session('recent',71,{'Lat Pulldown (Cable)':[set(stamp(71))],bench:[{done:false}]});
  const expired = session('expired',72,{calf:[set(stamp(72))]});
  const active = session('active',1,{pushdown:[set(stamp(1))]},'active');
  const history = recentExerciseHistory({recent,expired},active,now);
  assert.ok(history.ids.has('lat pd'));
  assert.ok(history.ids.has('pushdown'));
  assert.ok(!history.ids.has('bench'));
  assert.ok(!history.ids.has('calf'));
  assert.equal(history.nextChange,now+hour);
  const coverage = domain.muscleCoverage({recent},null,now);
  const repeated = {...item('lat_pd','pull','upper',1,180),recentlyTrained:true};
  assert.equal(compute(coverage,{},[repeated]).items.length,0);
  assert.ok(compute(coverage,{},[repeated]).deferred.some(entry=>entry.id==='lats' && entry.reason==='recent'));
});

test('recent routine exercises rotate to fresh options on equipment seen in earlier workouts',()=>{
  const old = session('old',240,{db_curl:[set(stamp(240))],leg_extension:[set(stamp(240))],bench:[{done:false}]});
  const ids = ['wall_push','chair_squat','prone_w','glute_bridge','bw_calf','dead_bug','side_plank','prone_back_extension'];
  const recent = session('recent',54,Object.fromEntries(ids.map(id=>[id,[set(stamp(54))]])));
  const sessions = {old,recent};
  const coverage = domain.muscleCoverage(sessions,null,now);
  const recentIds = vm.runInContext('recentExerciseHistory',context)(sessions,null,now).ids;
  const key = vm.runInContext('exerciseNameKey',context);
  try {
    vm.runInContext("personalPlan={answers:{equipment:'Yes'},layout:{A:{slots:[]}},isExcluded:()=>false}",context);
    const pool = domain.adaptiveCatalogue({s:{},wk:2},coverage,false,sessions);
    const plan = compute(coverage,{minutes:60},pool.map(i=>({...i,recentlyTrained:recentIds.has(key(i.id))})));
    assert.ok(pool.some(i=>i.id==='leg_extension'));
    assert.ok(pool.some(i=>i.id==='db_rdl'));
    assert.ok(!pool.some(i=>i.id==='bench' || i.id==='flat_db'));
    assert.ok(plan.items.length>=6 && plan.minutes>=45 && plan.minutes<=60);
    assert.ok(plan.items.every(i=>!recentIds.has(key(i.id))));
  } finally {vm.runInContext('personalPlan=null',context);}
});

test('a fresh primary can get light work when an assisting muscle trained recently',()=>{
  const prior=session('prior',2,{db_wrist_curl:Array.from({length:3},()=>set(stamp(2),{rir:0}))});
  const coverage=domain.muscleCoverage({prior},null,now);
  for (const group of Object.keys(coverage.gaps)) coverage.gaps[group]=0;
  const curl={...item('db_curl','biceps','upper',1,180),roles:{biceps:1,forearms:0.5}};
  assert.equal(compute(coverage,{},[curl]).items.length,1);
  assert.equal(compute(coverage,{sore:['forearms']},[curl]).items.length,0);
  assert.equal(compute(coverage,{},[{...curl,recentlyTrained:true}]).items.length,0);
});

test('upper body and calf routines are selectable and start with individual workout prescriptions',()=>{
  const actions = read('actions');
  const fixture = vm.createContext({
    ...context,crypto:{randomUUID:()=> 'routine-fixture'},window:{},
    document:{documentElement:{lang:'en'},body:{nodeType:0}},scheduleRender(){},
  });
  loadLocale(fixture);
  const run = vm.runInContext([
    read('training-domain'),library.slice(0,library.indexOf('function recordedExerciseGroups')),read('muscle-coverage'),
    actions.slice(actions.indexOf('let personalPlan'),actions.indexOf('function profileGate')),
    read('workout').split('function hhmm')[0],
    read('workout').slice(read('workout').indexOf('const HISTORY_TITLES'),read('workout').indexOf('function workoutHistoryDate')),
    "const S = {settings:{...DEFAULTS,startDate:'2026-12-04'},sessions:{}}; const ctx = () => ({s:S.settings});",
    `(language) => {
      window.trainingLocale.setLanguage(language);
      applyProfile({complete:true,updatedAt:'2026-12-12T00:00:00Z',answers:{start:'2026-12-04',days:'3',minutes:'80',equipment:'Gym'}});
      const layout = layoutOf(S.settings);
      const ids = workoutRoutineIds(layout);
      const drafts = ['U1','U2','U3'].map(day => ({
        draft:newDraft(day,'2026-12-27'),
        minutes:Math.ceil(estMinutes(day,S.settings,4)*1.4),
        title:workoutHistoryTitle({day}),
      }));
      return {ids,drafts,next:nextDay({f:{day:'F5',status:'done',date:'2026-12-12'}},S.settings)};
    }`
  ].join('\n'),fixture);

  const englishPlan = run('en');
  assert.deepEqual(plain(englishPlan.ids),['A','B','C','U1','U2','U3','F1','F2','F3','F4','F5']);
  assert.equal(englishPlan.next,'A');
  assert.deepEqual(plain(englishPlan.drafts.map(entry=>entry.title)),[
    'Chest & Calves','Back, Arms & Calves','Chest, Shoulders & Calves',
  ]);
  for (const {draft,minutes} of englishPlan.drafts) {
    assert.ok(minutes >= 45 && minutes <= 80, String(minutes));
    assert.equal(draft.exercises.length,7);
    assert.ok(draft.exercises.some(e=>domain.muscleRoles(e.ex).calves===1));
    assert.ok(draft.exercises.every(e=>catalogue[e.ex] && !e.g && !/^(rdl|db_rdl|conv_dl|trap_dl)$/.test(e.ex)
      && e.sets.length===e.prescription.sets && e.sets.every(s=>!s.done && !s.w)));
  }
  assert.equal(run('hy').drafts[0].title,'Կուրծք և սրունքներ');
});

test('Add Exercise shows home coverage bars with completed active sets and keeps muscle filtering',()=>{
  const {muscleCoveragePanel,todayMuscleDashboard} = vm.runInContext('({muscleCoveragePanel,todayMuscleDashboard})',context);
  const past = session('past',24,{bench:[set(stamp(24))]});
  const draft = session('active',1,{
    bench:[set(stamp(1)),set(stamp(1)),set(stamp(1),{warmup:true}),{done:false}],
    lat_pd:[{done:false}],
  },'active');
  const coverage = domain.muscleCoverage({past,stale:draft},draft,now);
  const picker = muscleCoveragePanel(coverage,false,draft.id);
  const home = todayMuscleDashboard(coverage,false,'');
  const row = (html,id) => html.match(new RegExp('<button[^>]*data-k="coverage-'+id+'".*?</button>'))[0];
  const bars = (html,id) => row(html,id).match(/<span class="coverage-bars".*?<\/button>/)[0].split('<small')[0].replace('</button>','');
  assert.equal(bars(picker,'chest'),bars(home,'chest'));
  assert.match(row(picker,'chest'),/data-act="filterExerciseMuscle".*aria-pressed="false".*>2\/2<.*Sets this workout · 2/);
  assert.match(row(picker,'lats'),/>0\/2</);
  assert.doesNotMatch(row(picker,'lats'),/Sets this workout/);
  assert.doesNotMatch(home,/Sets this workout/);
});

test('Dumbbell Pullover is illustrated and appears once in the picker when already saved as a custom exercise',()=>{
  const sheets = read('sheets');
  const fixture = vm.createContext({...context,S:{exercises:{},sessions:{}}});
  const getChoices = vm.runInContext([
    read('training-domain'),
    library.slice(0,library.indexOf('function recordedExerciseGroups')),
    read('muscle-coverage'),
    sheets.slice(sheets.indexOf('const EXERCISE_SEARCH_ALIASES'),sheets.indexOf('let exercisePicker')),
    "workoutExerciseCatalogue",
  ].join('\n'),fixture);
  const draft = {exercises:[{ex:'Pullover (Dumbbell)',sets:[]}]};
  assert.equal(getChoices(draft).filter(x=>x.id==='db_pullover').length,1);
  assert.deepEqual(plain(domain.muscleRoles('db_pullover')),{chest:1,lats:1,triceps:0.5});
  const media = JSON.parse(readFileSync(new URL('../src/server/guide-media.json',import.meta.url),'utf8'));
  const frames = domain.exerciseFrames('db_pullover');
  assert.equal(frames.length,2);
  assert.ok(frames.every(path=>Buffer.from(media[path],'base64').toString('ascii',8,12)==='WEBP'));
  fixture.S.exercises['custom-pullover'] = {name:'Pullover (Dumbbell)'};
  assert.deepEqual(plain(getChoices(draft).filter(x=>x.id.includes('pullover')).map(x=>x.id)),['custom-pullover']);
});

test('the RepDB catalog is searchable without crowding the default picker or duplicating linked history',()=>{
  const repDb = JSON.parse(readFileSync(new URL('../src/client/repdb-catalog.json',import.meta.url),'utf8'));
  const sheets = read('sheets');
  const fixture = vm.createContext({...context,REPDB_CATALOG:repDb,S:{exercises:{},sessions:{}}});
  const app = vm.runInContext([
    read('training-domain'), read('muscle-coverage'), library.slice(0,library.indexOf('function recordedExerciseGroups')),
    sheets.slice(sheets.indexOf('const EXERCISE_SEARCH_ALIASES'),sheets.indexOf('let exercisePicker')),
    '({workoutExerciseCatalogue,exerciseFrames,exerciseGuideKey,exerciseWorkoutHistory,muscleRoles,exInfo})',
  ].join('\n'),fixture);
  const draft = {exercises:[]};
  const all = app.workoutExerciseCatalogue(draft,null,true);
  const standard = app.workoutExerciseCatalogue(draft,null);
  const added = all.find(entry=>entry.name==='Barbell Pullover');
  assert.equal(Object.keys(repDb.exercises).length,708);
  assert.equal(all.length-standard.length,619);
  assert.ok(added?.search.includes('barbell pullover'));
  assert.ok(!standard.some(entry=>entry.id===added.id));
  assert.ok(!all.some(entry=>entry.id==='repdb-db-pullover'));
  assert.equal(app.exerciseGuideKey(added.id),added.id);
  assert.ok(app.exerciseFrames(added.id).every(url=>url.includes(repDb.revision)));
  assert.ok(app.exerciseFrames('db_pullover').every(url=>url.startsWith('/guide-media/')));
  assert.equal(app.exInfo('repdb-treadmill-running').unit,'s');
  assert.deepEqual(plain(app.muscleRoles('repdb-treadmill-running')),{});

  fixture.S.sessions = {old:workout('old','2026-11-15',{'Barbell Pullover':[{done:true,w:'15',r:'10'}]})};
  assert.equal(app.exerciseWorkoutHistory(added.id,fixture.S.sessions)[0].sets[0].r,10);
  assert.equal(app.workoutExerciseCatalogue(draft,null).filter(entry=>entry.id===added.id).length,1);
  fixture.S.exercises['custom-barbell-pullover'] = {name:'Barbell Pullover'};
  assert.deepEqual(plain(app.workoutExerciseCatalogue(draft,null,true)
    .filter(entry=>entry.name==='Barbell Pullover').map(entry=>entry.id)),['custom-barbell-pullover']);
});

test('single-arm pushdown shares one picker option and both kinds of set history while two-arm pushdown stays separate',()=>{
  const fixture = vm.createContext({...context,S:{exercises:{'custom-pushdown':{name:'Triceps Pushdown (single arm)'}},sessions:{}}});
  const libraryCode = library.slice(0,library.indexOf('function exerciseHistoryIndex'));
  const app = vm.runInContext([
    read('training-domain'), read('muscle-coverage'), libraryCode,
    sheetsSource.slice(sheetsSource.indexOf('const EXERCISE_SEARCH_ALIASES'),sheetsSource.indexOf('let exercisePicker')),
    '({workoutExerciseCatalogue,exerciseWorkoutHistory,recordedExerciseGroups,exerciseExportRows})',
  ].join('\n'),fixture);
  const record = workout('logged','2026-11-15',{
    'custom-pushdown':[{done:true,w:'10',r:'8'}],
    'single_arm_pushdown':[{done:true,w:'12',r:'9'}],
    'Triceps Pushdown (single arm)':[ {done:true,w:'11',r:'10'} ],
    pushdown:[{done:true,w:'25',r:'10'}],
  });
  fixture.S.sessions = {logged:record};
  const choices = app.workoutExerciseCatalogue({exercises:[]},null,true);
  assert.deepEqual(plain(choices.filter(entry => entry.search.includes('single arm') && entry.search.includes('pushdown'))
    .map(entry=>entry.id)),['single_arm_pushdown']);
  assert.ok(choices.some(entry=>entry.id==='pushdown'));
  const grouped = app.recordedExerciseGroups().get('single_arm_pushdown');
  assert.deepEqual(plain(grouped.entries.get(record.id).sets.map(set=>set.w)),['10','12','11']);
  for (const id of ['single_arm_pushdown','Triceps Pushdown (single arm)','custom-pushdown']) {
    assert.deepEqual(plain(app.exerciseWorkoutHistory(id,fixture.S.sessions)[0].sets.map(set=>set.w)),[10,12,11]);
  }
  assert.deepEqual(plain(app.exerciseWorkoutHistory('pushdown',fixture.S.sessions)[0].sets.map(set=>set.w)),[25]);
  assert.equal(app.exerciseExportRows(record).filter(entry=>entry.libraryId==='single_arm_pushdown').length,1);
});

test('single-leg extensions share a card and history while bilateral extensions stay separate',()=>{
  const id = 'repdb-single-leg-extension';
  const repDb = JSON.parse(readFileSync(new URL('../src/client/repdb-catalog.json',import.meta.url),'utf8'));
  const fixture = vm.createContext({...context,REPDB_CATALOG:repDb,
    S:{exercises:{'custom-extension':{name:'Leg Extension (Single Leg)'}},sessions:{}}});
  const app = vm.runInContext([
    read('training-domain'),read('muscle-coverage'),library.slice(0,library.indexOf('function exerciseHistoryIndex')),
    sheetsSource.slice(sheetsSource.indexOf('const EXERCISE_SEARCH_ALIASES'),sheetsSource.indexOf('let exercisePicker')),
    '({workoutExerciseCatalogue,exerciseWorkoutHistory,recordedExerciseGroups,exerciseExportRows,exerciseFrames,muscleRoles})',
  ].join('\n'),fixture);
  const record = workout('logged','2026-12-06',{
    'Single Leg Extensions':[{done:true,w:'20',r:'12'}],
    'custom-extension':[{done:true,w:'22.5',r:'10'},{done:false,w:'22.5',r:'9'}],
    [id]:[{done:true,w:'25',r:'8'}],
    leg_extension:[{done:true,w:'50',r:'10'}],
  });
  fixture.S.sessions = {logged:record};
  const original = JSON.stringify(record);
  const choices = app.workoutExerciseCatalogue({exercises:[]},null,true);
  assert.deepEqual(plain(choices.filter(entry => entry.name === 'Single-Leg Extension').map(entry=>entry.id)),[id]);
  assert.ok(!choices.some(entry=>entry.id==='custom-extension' || entry.id==='Single Leg Extensions'));
  assert.ok(choices.find(entry=>entry.id===id).search.includes('unilateral leg extension'));
  assert.ok(choices.some(entry=>entry.id==='leg_extension'));
  assert.ok(app.exerciseFrames('Single Leg Extensions').every(url=>url.includes('/single-leg-extension-')));
  assert.equal(app.exerciseFrames('custom-extension').length,2);
  assert.deepEqual(plain(app.muscleRoles('custom-extension')),{quads:1});
  assert.deepEqual(plain(app.exerciseWorkoutHistory(id,fixture.S.sessions)[0].sets.map(({w,r})=>[w,r])),
    [[20,12],[22.5,10],[25,8]]);
  assert.deepEqual(plain(app.recordedExerciseGroups().get(id).entries.get(record.id).sets.map(set=>set.w)),
    ['20','22.5','25']);
  assert.deepEqual(plain(app.exerciseWorkoutHistory('leg_extension',fixture.S.sessions)[0].sets.map(set=>set.w)),[50]);
  assert.equal(app.exerciseExportRows(record).filter(entry=>entry.libraryId===id).length,1);
  assert.equal(JSON.stringify(record),original);
});

test('suggest less lowers recommendation rank while allowing a useful remaining option',()=>{
  const coverage = domain.muscleCoverage({},null,now);
  const first = item('db_curl','biceps','upper',1,170);
  const second = {...first,id:'hammer_curl'};
  const muted = {...first,suggestLess:true};
  assert.equal(compute(coverage,{},[first,second]).items[0].id,first.id);
  assert.equal(compute(coverage,{},[muted,second]).items[0].id,second.id);
  assert.equal(compute(coverage,{},[muted]).items[0].id,first.id);
  const prefersLess = vm.runInContext('suggestsLess',context);
  assert.equal(prefersLess({suggestLess:['lat_pd']},'Lat Pulldown (Cable)'),true);
  assert.equal(prefersLess({suggestLess:['lat_pd']},'neutral_pd'),false);
});

test('targets and the chosen time are kept after a busy week',()=>{
  const busy = {};
  for (let ago = 1; ago <= 6; ago++) busy['w'+ago] = session('w'+ago,ago*24,{bench:[set(stamp(ago*24))],cs_row:[set(stamp(ago*24))],squat:[set(stamp(ago*24))],
    db_ohp:[set(stamp(ago*24))],leg_curl:[set(stamp(ago*24))],calf:[set(stamp(ago*24))],db_curl:[set(stamp(ago*24))],pushdown:[set(stamp(ago*24))]});
  const coverage = domain.muscleCoverage(busy,null,now);
  const options = domain.adaptiveCatalogue({s:{inc:{}},wk:1,t:day},coverage,false,busy);
  const run = extra => domain.adaptiveWorkout({now,coverage,catalog:options,checkIn:{minutes:60},...extra});
  const filled = run({fill:true}), chest = run({fill:true,targets:['chest']}), short = run({fill:true,targets:['chest'],checkIn:{minutes:30}});
  assert.ok(filled.minutes >= 48 && filled.minutes <= 60, 'uses the hour: '+filled.minutes);
  assert.ok(chest.items.filter(item => item.roles.chest === 1).length >= 3, 'chest comes first');
  assert.ok(short.minutes <= 30 && short.items.some(item => item.roles.chest === 1));
  const sore = run({fill:true,targets:['chest'],checkIn:{minutes:60,sore:['chest']}});
  assert.ok(sore.items.every(item => item.roles.chest !== 1), 'soreness still wins');
});
