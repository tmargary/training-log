import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const read = name => readFileSync(new URL('../src/client/' + name + '.js', import.meta.url),'utf8');
const library = read('exercise-library');
const actions = read('actions');
const context = vm.createContext({});
const domain = vm.runInContext([
  read('training-domain'),
  actions.slice(actions.indexOf('Object.assign(EX,{'),actions.indexOf('function applyProfile')),
  library.slice(0,library.indexOf('function exerciseGuideKey')),
  read('muscle-coverage'),read('adaptive-planner'),read('adaptive-start'),
  '({iso,addDays,muscleCoverage,muscleRoles,adaptiveWorkout,checkInValues,workoutRecovery,evaluatePlannerCandidate,adaptiveCatalogue,availableAdaptiveExercises,MUSCLE_LABELS})',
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

test('selection: balanced starter, compound ordering, time caps, deterministic, and no fillers when covered',()=>{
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
  assert.equal(compute(covered).items.some(item=>item.bonus),false);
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
});

test('selector exceptions expose the manual fallback and never enable starting a phantom plan',()=>{
  const preview = {innerHTML:''}, button = {disabled:false};
  const fields = {'adaptive-preview':preview,'adaptive-time-error':{},'adaptive-sore-summary':{},
    sheetIn:{querySelector:()=>button,querySelectorAll:()=>[]}};
  const sandbox = vm.createContext({
    $:id=>fields[id], S:{sessions:{},settings:{},loaded:{}}, navigator:{onLine:false},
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
