import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = readFileSync(new URL('../src/client/exercise-order.js',import.meta.url),'utf8');
const iconSource = readFileSync(new URL('../src/client/workout-icons.js',import.meta.url),'utf8');
const sessionSource = readFileSync(new URL('../src/client/workout-session.js',import.meta.url),'utf8');

function editorFixture(exercises, holdExercise){
  const draft = {exercises,status:'active'};
  const S = {draft,timer:holdExercise ? {hold:{draft,exercise:holdExercise,set:holdExercise.sets[0]}} : null};
  const writes = [];
  const messages = [];
  const list = {scrollTop:0,querySelectorAll:()=>[]};
  const dialog = {setAttribute(){},removeAttribute(){},querySelector:()=>({focus(){}})};
  const handlers = {};
  let nextFrame;
  const panel = {parentElement:dialog,querySelector:()=>list,addEventListener(type,handler){ handlers[type] = handler; }};
  const context = vm.createContext({
    S,$:()=>panel,
    esc:String,workoutExerciseName:e=>e.ex,exerciseThumbnail:()=>'<span class="exercise-thumb"></span>',
    window:{trainingLocale:{message:key=>key}},openSheet(){},
    requestAnimationFrame(callback){ nextFrame = callback; return 1; },
    cancelAnimationFrame(){ nextFrame = null; },
    toast:message=>messages.push(message),saveDraft:()=>writes.push(draft.exercises.map(e=>e.ex)),render(){},
    LAYOUTS:{}, ORDER:[], layoutOf:()=>({}), rxFor:()=>({rest:90}),
  });
  const editor = vm.runInContext([
    sessionSource,iconSource,
    'function closeSheet(){ resetExerciseOrder(); }',
    source,
    '({openExerciseOrder,stepExerciseOrder,removeExerciseOrderRow,finishExerciseOrder})',
  ].join('\n'),context);
  editor.openExerciseOrder({isConnected:true,closest:()=>null,focus(){}});
  return {editor,draft,writes,messages,list,handlers,stepFrame:()=>nextFrame?.()};
}

test('exercise order stages edits until Done and moves across a group without splitting it',()=>{
  const press = {ex:'press',sets:[{w:'30',r:'8',done:true,at:200}]};
  const row = {ex:'row',g:'B',sets:[{w:'15',r:'9',done:false}]};
  const curl = {ex:'curl',g:'B',sets:[{w:'12',r:'11',done:false}]};
  const {editor,draft,writes} = editorFixture([press,row,curl]);
  editor.removeExerciseOrderRow(0);
  editor.stepExerciseOrder(0,1);
  assert.deepEqual(draft.exercises,[press,row,curl]);
  assert.equal(writes.length,0);
  editor.finishExerciseOrder(true);
  assert.deepEqual(writes,[['row','curl','press']]);
  assert.equal(draft.exercises[2],press);
  assert.deepEqual(press.sets,[{w:'30',r:'8',done:true,at:200}]);
  assert.equal(row.g,'B');
  assert.equal(curl.g,'B');
});

test('Cancel keeps the full workout and Done preserves a running hold after a move',()=>{
  const press = {ex:'press',sets:[{done:false}]};
  const hold = {ex:'plank',sets:[{done:false,seconds:30}]};
  const first = editorFixture([press,hold],hold);
  first.editor.removeExerciseOrderRow(0);
  first.editor.finishExerciseOrder(false);
  assert.deepEqual(first.draft.exercises,[press,hold]);
  assert.equal(first.writes.length,0);
  const next = editorFixture([press,hold],hold);
  next.editor.removeExerciseOrderRow(1);
  next.editor.stepExerciseOrder(0,1);
  next.editor.finishExerciseOrder(true);
  assert.deepEqual(next.writes,[['plank','press']]);
  assert.equal(next.draft.ptr.ei,0);
  assert.equal(next.draft.exercises[0],hold);
});

test('Done rejects a removal if a new set was logged during editing',()=>{
  const a = {ex:'row',sets:[{done:false}]};
  const b = {ex:'curl',sets:[{done:false}]};
  const {editor,draft,writes,messages} = editorFixture([a,b]);
  editor.removeExerciseOrderRow(0);
  a.sets[0].done = true;
  editor.finishExerciseOrder(true);
  assert.deepEqual(draft.exercises,[a,b]);
  assert.equal(writes.length,0);
  assert.deepEqual(messages,['workout.orderConflict']);
});

test('drag previews slide intervening rows using stable layout offsets and open the exact drop slot',()=>{
  const exercises = ['press','row','curl','calf'].map((ex,index) =>
    ({ex,sets:[{done:false}],g:[1,2].includes(index) ? 'B' : undefined}));
  const {editor,draft,writes,list,handlers,stepFrame} = editorFixture(exercises);
  list.getBoundingClientRect = () => ({top:0,bottom:600});
  list.children = [0,92,162,252].map((offsetTop,index) => ({
    offsetTop,offsetHeight:[90,68,88,68][index],style:{},parentElement:list,
    dataset:{orderIndex:String(index)},classList:{add(){}},
  }));
  const [dragged,row,curl,calf] = list.children;
  const handle = {setPointerCapture(){},closest:()=>dragged};
  const pointer = {pointerId:1,button:0,isPrimary:true,target:{closest:()=>handle}};
  const shifts = () => [row,curl,calf].map(element => element.style.transform || '');

  handlers.pointerdown({...pointer,clientY:50});
  handlers.pointermove({...pointer,clientY:156});
  assert.deepEqual(shifts(),['translateY(-92px)','translateY(-92px)','']);
  assert.deepEqual(draft.exercises.map(e=>e.ex),['press','row','curl','calf']);

  handlers.pointermove({...pointer,clientY:345});
  stepFrame();
  assert.deepEqual(shifts(),Array(3).fill('translateY(-92px)'));
  handlers.pointermove({...pointer,clientY:52});
  stepFrame();
  assert.deepEqual(shifts(),['','','']);

  handlers.pointerup({...pointer,clientY:156,type:'pointerup'});
  editor.finishExerciseOrder(true);
  assert.deepEqual(writes,[['row','curl','press','calf']]);
});
