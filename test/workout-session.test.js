import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const read = file => readFileSync(new URL('../src/client/' + file + '.js',import.meta.url),'utf8');
const sequenceSource = read('workout-session');

function modelFixture(){
  const context = vm.createContext({
    LAYOUTS:{full:{A:{slots:[],groups:{B:{t:'superset',go:20,rest:120}}}}},
    ORDER:[], layoutOf:()=>({}), rxFor:slot=>({rest:slot.rest}), weekOf:()=>5, isDeload:()=>true,
  });
  return vm.runInContext(sequenceSource+'\n({WorkoutSequence,finishSession,workoutProgress,removeWorkoutSet,removeWorkoutExercise})',context);
}

const positions = items => Array.from(items,({ei,si,round,drop})=>[ei,si,round,drop]);

test('the workout sequence preserves superset round order, drop placement and the next pending set',()=>{
  const {WorkoutSequence} = modelFixture();
  const workout = {day:'A',layout:'full',exercises:[
    {g:'B',sets:[{done:true,at:1},{done:true,at:2},{drop:true,done:false}]},
    {g:'B',sets:[{done:true,at:3},{done:true,at:4}]},
    {sets:[{done:false}]},
  ]};
  const order = new WorkoutSequence(workout,{});
  assert.deepEqual(positions(order.positions),[
    [0,0,0,false],[1,0,0,false],[0,1,1,false],[0,2,1,true],[1,1,1,false],[2,0,0,false],
  ]);
  assert.equal(order.blocks[0].meta.rest,120);
  assert.equal(order.labelFor(1),'A2');
  assert.deepEqual(positions(order.openRound({bi:0,round:1})),[[0,2,1,true]]);
  assert.deepEqual(positions([order.next()]),[[2,0,0,false]]);
  workout.ptr = {ei:0,si:2};
  assert.deepEqual(positions([order.next()]),[[0,2,1,true]]);
  delete workout.ptr;
  workout.exercises[2].sets[0] = {done:true,at:5};
  assert.deepEqual(positions([order.next()]),[[0,2,1,true]]);
});

test('finishing a workout preserves set order, timestamps, saved prescriptions and records',()=>{
  const {finishSession} = modelFixture();
  const sets = [
    {w:'25',r:'8',done:true,at:200,entered:{w:true},loadSuggestionBase:{weight:20,reps:10}},
    {w:'22.5',r:'10',done:true,at:100,drop:true,auto:true},
    {w:'25',r:'8',done:false},
  ];
  const workout = {day:'adaptive',layout:'personal',status:'active',week:2,deload:false,exercises:[{sets,prToast:true}]};
  assert.equal(finishSession(workout,{},220),workout);
  assert.equal(workout.exercises[0].sets,sets);
  assert.deepEqual(sets,[
    {w:'25',r:'8',done:true,at:200},
    {w:'22.5',r:'10',done:true,at:100,drop:true},
    {w:'25',r:'8',done:false},
  ]);
  assert.deepEqual([workout.status,workout.firstAt,workout.lastAt,workout.finishedAt,workout.week,workout.deload],['done',100,200,220,2,false]);
  finishSession(workout,{}); // A completed edit retains its original finish time.
  assert.equal(workout.finishedAt,220);
});

test('debounced draft sync only writes the active workout that scheduled it',()=>{
  const source = read('store');
  const draftSaver = source.slice(source.indexOf('let pendingDraftSave;'),source.indexOf('function today()'));
  let pending;
  const local = [], writes = [];
  const original = {id:'original',status:'active',exercises:[]};
  const replacement = {id:'replacement',status:'active',exercises:[]};
  const S = {draft:original};
  const context = vm.createContext({
    S,DRAFT_KEY:'draft',lsSet(key,value){ local.push([key,structuredClone(value)]); return true; },
    Store:{put:(...args)=>writes.push(args)},clone:structuredClone,
    setTimeout(callback){ pending = callback; return 1; },clearTimeout(){ pending = null; },
  });
  const {saveDraft} = vm.runInContext(draftSaver+'\n({saveDraft})',context);
  saveDraft(false);
  assert.deepEqual(local,[['draft',original]]);
  S.draft = replacement;
  pending();
  assert.equal(writes.length,0);
  saveDraft(true);
  assert.deepEqual(writes,[['sessions','replacement',replacement]]);
});

test('workout progress tracks checked sets through edits, drops, and completion',()=>{
  const {workoutProgress} = modelFixture();
  const first = {sets:[{w:'20',r:'8'},{done:false}]};
  const second = {sets:[{seconds:30},{drop:true,done:false}]};
  const workout = {exercises:[first,second]};
  const readProgress = () => {
    const {completed,total,stage,fraction} = workoutProgress(workout);
    return [completed,total,stage,fraction];
  };
  assert.equal(workoutProgress({exercises:[{sets:[]}]}).stage,'empty');
  assert.deepEqual(readProgress(),[0,4,'start',0]);
  first.sets[0].done = true;
  assert.deepEqual(readProgress(),[1,4,'underway',0.25]);
  second.sets[0].done = true;
  assert.deepEqual(readProgress(),[2,4,'half',0.5]);
  first.sets[1].done = true;
  assert.deepEqual(readProgress(),[3,4,'last',0.75]);
  second.sets[1].done = true;
  assert.deepEqual(readProgress(),[4,4,'complete',1]);
  first.sets[1].done = false;
  assert.deepEqual(readProgress(),[3,4,'last',0.75]);
  first.sets.push({done:false});
  assert.deepEqual(readProgress(),[3,5,'half',0.6]);
  workout.exercises.splice(1,1);
  assert.deepEqual(readProgress(),[1,3,'underway',1/3]);
});


test('set deletion handles edited and checked rows while preserving other sets and the dock target',()=>{
  const {removeWorkoutSet} = modelFixture();
  const completed = {done:true,w:'15',r:'8',at:10};
  const edited = {done:false,w:'20',r:'10',entered:{w:true,r:true}};
  const held = {seconds:30}, drop = {drop:true,done:true}, remaining = {w:'25',r:'9'};
  const exercise = {sets:[completed,edited,held,drop,remaining]};
  const draft = {exercises:[exercise],ptr:{ei:0,si:2}};
  assert.equal(removeWorkoutSet(draft,0,2,{set:held}),false);
  assert.equal(removeWorkoutSet(draft,0,1),true);
  assert.deepEqual(exercise.sets,[completed,held,drop,remaining]);
  assert.equal(draft.ptr.si,1);
  assert.equal(removeWorkoutSet(draft,0,0),true);
  assert.equal(draft.ptr.si,0);
  assert.equal(removeWorkoutSet(draft,0,0),true);
  assert.equal(draft.ptr,undefined);
  assert.equal(removeWorkoutSet(draft,0,0),true);
  assert.deepEqual(exercise.sets,[remaining]);
  assert.equal(removeWorkoutSet(draft,0,0),true);
  assert.deepEqual(exercise.sets,[]);
  assert.equal(removeWorkoutSet(draft,0,0),false);
});

test('a checked final set can be removed while editing a saved workout',()=>{
  const {removeWorkoutSet,workoutProgress} = modelFixture();
  const saved = {status:'done',exercises:[{sets:[{done:true,w:'15'}]}]};
  const draft = structuredClone(saved);
  assert.equal(removeWorkoutSet(draft,0,0),true);
  assert.equal(workoutProgress(draft).completed,0);
  assert.equal(workoutProgress(draft).total,0);
  assert.equal(saved.exercises[0].sets.length,1);
});

test('removing an exercise keeps the selected set on the same exercise when possible',()=>{
  const {removeWorkoutExercise,WorkoutSequence} = modelFixture();
  const completed = {sets:[{done:true,w:'25',r:'8'}]};
  const middle = {sets:[{done:false}]}, selected = {sets:[{done:true},{done:false}]};
  const draft = {layout:'full',day:'A',exercises:[completed,middle,selected],ptr:{ei:2,si:1}};
  assert.equal(removeWorkoutExercise(draft,0),completed);
  assert.deepEqual(draft.exercises,[middle,selected]);
  assert.deepEqual(draft.ptr,{ei:1,si:1});
  assert.deepEqual(positions([new WorkoutSequence(draft,{}).next()]),[[1,1,1,false]]);
  assert.equal(removeWorkoutExercise(draft,1),selected);
  assert.equal(draft.ptr,undefined);
  assert.deepEqual(positions([new WorkoutSequence(draft,{}).next()]),[[0,0,0,false]]);
  assert.equal(removeWorkoutExercise(draft,0),middle);
  assert.equal(new WorkoutSequence(draft,{}).next(),null);
});
