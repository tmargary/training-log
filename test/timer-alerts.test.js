import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = readFileSync(new URL('../src/client/workout-controls.js', import.meta.url), 'utf8');

function fixture({interrupted = false, muted = false, failVibration = false, exercise} = {}) {
  const messages = [], tones = [], vibrations = [];
  let resume;
  class Audio {
    state = interrupted ? 'interrupted' : 'running';
    currentTime = 0;
    destination = {};
    resume() {
      return new Promise(resolve => { resume = () => { this.state = 'running'; resolve(); }; });
    }
    createOscillator() {
      return {frequency:{}, connect(){}, start(){ tones.push(this.frequency.value); }, stop(){}};
    }
    createGain() {
      return {gain:{setValueAtTime(){}, linearRampToValueAtTime(){}}, connect(){}};
    }
  }
  const S = {settings:muted ? {beep:false} : {}, timer:null,draft:{status:'active'}};
  const document = {hidden:false,querySelector:() => null};
  S.draft.exercises = exercise ? [exercise] : [];
  const context = vm.createContext({
    S, Date:{now:() => 10000}, setInterval(){},
    toast:message => messages.push(message), document,
    WorkoutSequence:class { next(){ return exercise ? {ei:0,si:0} : null; } },
    workoutExerciseName:exercise => exercise.name,
    window:{AudioContext:Audio, trainingLocale:{message:(key,values) => values ? values.heading + ' · Next: ' + values.exercise : key}, navigator:{
      vibrate(pattern) { if (failVibration) throw new Error('Unavailable'); vibrations.push(pattern); },
    }},
  });
  vm.runInContext(source, context);
  return {S, document, messages, tones, vibrations, run:code => vm.runInContext(code, context), resume:() => resume()};
}

test('an expired rest alerts once and a muted setting still shows the finish message', () => {
  for (const muted of [false, true]) {
    const f = fixture({muted});
    f.S.timer = {mode:'rest', end:10000};
    f.run('renderTimer(); renderTimer()');
    assert.deepEqual(f.messages, ['timer.restComplete']);
    assert.deepEqual(f.tones, muted ? [] : [740, 990]);
    assert.equal(f.vibrations.length, muted ? 0 : 1);
  }
});

test('foreground timer prompts name the current next exercise and stay quiet in the background',() => {
  const next = {ex:'lat_pd',name:'Lat Pulldown',sets:[{}]};
  const f = fixture({exercise:next});
  f.S.timer = {mode:'rest',end:10000};
  f.document.hidden = true;
  f.run('renderTimer()');
  assert.deepEqual(f.messages,[]);
  assert.deepEqual(f.tones,[]);
  assert.deepEqual(f.vibrations,[]);
  f.document.hidden = false;
  f.run('renderTimer(); renderTimer()');
  assert.deepEqual(f.messages,['timer.restComplete · Next: Lat Pulldown']);
  assert.deepEqual(f.tones,[740,990]);
  f.S.timer = {mode:'go',end:10000};
  f.run('renderTimer()');
  assert.deepEqual(f.messages,['timer.restComplete · Next: Lat Pulldown','timer.transitionComplete · Next: Lat Pulldown']);
});

test('an expired timer is quiet after the workout closes',() => {
  const f = fixture();
  f.S.draft = null;
  f.S.timer = {mode:'rest',end:10000};
  f.run('renderTimer()');
  assert.deepEqual(f.messages,[]);
  assert.deepEqual(f.tones,[]);
});

test('interrupted audio resumes and a vibration failure does not silence it', async () => {
  const f = fixture({interrupted:true, failVibration:true});
  f.S.timer = {mode:'go', end:10000};
  f.run('renderTimer()');
  f.resume();
  await new Promise(setImmediate);
  assert.deepEqual(f.tones, [1040]);
});

test('canceling or extending a timer prevents delayed audio from playing', async () => {
  for (const cancel of [false, true]) {
    const f = fixture({interrupted:true});
    f.S.timer = {mode:'rest', end:10000};
    f.run('renderTimer()');
    if (cancel) f.S.timer = null;
    else f.S.timer.end += 30000;
    f.resume();
    await new Promise(setImmediate);
    assert.deepEqual(f.tones, []);
  }
});

test('set weight recalculates gray suggestions without changing completed sets or manual entries',()=>{
  const f = fixture();
  const sets = f.run(`
    const parseNum = Number;
    const slotOf = () => ({hi:12});
    const exInfo = () => ({});
    const clamp = (n,lo,hi) => Math.max(lo,Math.min(hi,n));
    S.draft = {status:'active'};
    const exercise = {ex:'bench',sets:[
      {w:'50',r:'10'}, {w:'50',r:'10'}, {w:'50',r:'10',done:true},
      {w:'50',r:'9',entered:{r:true}}, {w:'45',r:'12',entered:{w:true}},
    ]};
    setWeight(exercise,0,'5');
    setWeight(exercise,0,'55');
    const heavier = exercise.sets.map(set=>[set.w,set.r]);
    setWeight(exercise,0,'50');
    [heavier,exercise.sets.map(set=>[set.w,set.r])];
  `);
  assert.deepEqual(JSON.parse(JSON.stringify(sets)),[
    [['55','10'],['55','6'],['50','10'],['55','9'],['45','12']],
    [['50','10'],['50','10'],['50','10'],['50','9'],['45','12']],
  ]);
});

test('editing earlier reps updates only later gray rep suggestions and refreshes the weight reference',()=>{
  const f = fixture();
  const values = f.run(`
    const parseNum = Number, exInfo = id => ({unit:id==='carry' ? 'm' : undefined});
    const slotOf = () => ({hi:12});
    const clamp = (n,lo,hi) => Math.max(lo,Math.min(hi,n));
    S.draft = {status:'active'};
    const exercise = {ex:'bench',sets:[
      {w:'50',r:'10',done:true}, {w:'50',r:'10',loadSuggestionBase:{weight:45,reps:6}},
      {w:'50',r:'7',done:true}, {w:'50',r:'9',entered:{r:true}},
      {w:'45',r:'12',entered:{w:true}}, {w:'35',r:'5',drop:true,entered:{w:true}},
    ]};
    setReps(exercise,0,'');
    const empty = exercise.sets[1].r;
    setReps(exercise,0,'11');
    const edited = exercise.sets.map(set=>set.r);
    const stillGray = !exercise.sets[1].entered?.r;
    setWeight(exercise,1,'50');
    setWeight(exercise,0,'50');
    const carry = {ex:'carry',sets:[{r:'20'},{r:'25'}]};
    setReps(carry,0,'30');
    [empty,edited,stillGray,exercise.sets[1].r,carry.sets[1].r];
  `);
  assert.deepEqual(JSON.parse(JSON.stringify(values)),[
    '10',['11','11','7','9','11','5'],true,'11','25',
  ]);
});
