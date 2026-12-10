import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = readFileSync(new URL('../src/client/workout-controls.js', import.meta.url), 'utf8');

function fixture({interrupted = false, muted = false, failVibration = false} = {}) {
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
  const S = {settings:muted ? {beep:false} : {}, timer:null};
  const context = vm.createContext({
    S, Date:{now:() => 10000}, setInterval(){},
    toast:message => messages.push(message), document:{querySelector:() => null},
    window:{AudioContext:Audio, trainingLocale:{message:key => key}, navigator:{
      vibrate(pattern) { if (failVibration) throw new Error('Unavailable'); vibrations.push(pattern); },
    }},
  });
  vm.runInContext(source, context);
  return {S, messages, tones, vibrations, run:code => vm.runInContext(code, context), resume:() => resume()};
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
