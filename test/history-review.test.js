import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const actions = readFileSync(new URL('../src/client/actions.js', import.meta.url), 'utf8');
test('opening a finished workout reviews completed sets and preserves any active session', () => {
  const session = {id:'finished', status:'done', exercises:[
    {ex:'bench',sets:[{done:true,w:20,r:8},{done:false,w:90,r:10}]},
    {ex:'skipped',sets:[{done:false}]},
  ]};
  const context = vm.createContext({
    S:{sessions:{finished:session},draft:null}, window:{trainingLocale:{message:(key,args)=>args ? Object.values(args).join(' ') : key}},
    esc:String, workoutHistoryTitle:()=> 'Workout', workoutHistoryDate:()=> 'Date', perfIndex:()=>null,
    exerciseNameButton:id=>id, workoutExerciseName:e=>e.ex, holdSeconds:()=>'',
    exInfo:()=>({}), workoutMuscleMap:()=>'<div class="session-muscle-map"></div>', openSheet:html=>{context.html=html;},
  });
  vm.runInContext(actions.slice(actions.indexOf('const ACT ='),actions.indexOf('  delSession(b)'))+'};',context);
  vm.runInContext(actions.slice(actions.indexOf('function workoutHistoryPreview'),actions.indexOf('async function importBackup')),context);
  for (const draft of [null,{id:'active'}]) {
    context.S.draft=draft;
    vm.runInContext("ACT.openSession({dataset:{id:'finished'}})",context);
    assert.equal(context.S.draft,draft);
    assert.match(context.html,/bench.*20 × 8/s);
    assert.match(context.html,/session-muscle-map/);
    assert.doesNotMatch(context.html,/skipped|90|<input/);
    assert.equal(context.html.includes('editFinishedWorkout'),!draft);
  }
  assert.equal(session.exercises[0].sets.length,2);
});
