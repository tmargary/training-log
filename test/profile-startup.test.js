import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const read = file => readFileSync(new URL('../' + file,import.meta.url),'utf8');
const intakeSource = read('src/client/intake.js');
const cacheKey = 'training.intake.v1.owner';
const savedProfile = {complete:true,answers:{start:'2026-12-04'},step:6,updatedAt:'2026-12-12T12:00:00Z'};

function fixture(cacheEntries = {}){
  const applied = [];
  const requests = [];
  const stored = new Map(Object.entries(cacheEntries));
  const elements = new Map();
  const context = vm.createContext({
    profileStatus:'loading',
    document:{getElementById(id){
      if (!elements.has(id)) elements.set(id,{open:false,addEventListener(){},showModal(){ this.open = true; }});
      return elements.get(id);
    }},
    window:{addEventListener(){},trainingPlatform:{async use(){ return {id:async () => 'owner'}; }}},
    storageRequest:path => new Promise((resolve,reject) => requests.push({path,resolve,reject})),
    lsGet:(key,fallback) => stored.has(key) ? structuredClone(stored.get(key)) : fallback,
    lsSet:(key,value) => stored.set(key,structuredClone(value)),
    applyProfile:profile => applied.push(structuredClone(profile)),
    Diag:{log(){}},scheduleRender(){},
  });
  vm.runInContext(intakeSource,context);
  return {context,applied,requests,elements,stored,
    load:() => vm.runInContext('Intake.load()',context)};
}
const tick = () => new Promise(resolve => setImmediate(resolve));

test('startup paint keeps the loading screen until the profile is known',()=>{
  const html = read('app.html');
  assert.match(html,/<main[^>]+><p class="startup-status" role="status">/);
  assert.doesNotMatch(html,/profileBanner|id="openIntake"/);
  const render = read('src/client/render.js');
  const context = vm.createContext({
    S:{renderPending:true},profileStatus:'loading',
    document:{querySelectorAll:()=>[]},updateSync(){},
    ctx(){ assert.fail('Do not render a sample plan while awaiting a profile'); },
  });
  vm.runInContext(render.slice(render.indexOf('function render(){'),render.indexOf('function timeline('))+'\nrender();',context);
});

test('a completed cache for the signed-in account renders before a slow profile response',async ()=>{
  const f = fixture({[cacheKey]:savedProfile,'training.intake.v1.other':{...savedProfile,step:2}});
  assert.equal(f.context.profileStatus,'loading');
  await tick();
  assert.equal(f.requests[0].path,'data/users/owner/profile');
  assert.equal(f.context.profileStatus,'ready');
  assert.deepEqual(f.applied,[savedProfile]);
  assert.equal(f.elements.get('intake').open,false);
  const startup = f.load();
  f.requests[0].resolve(savedProfile);
  await startup;
  assert.equal(f.applied.length,1);
});

test('an incomplete local draft does not interrupt the returning user while cloud loads',async ()=>{
  const f = fixture({[cacheKey]:{complete:false,answers:{},step:0}});
  await tick();
  assert.equal(f.context.profileStatus,'loading');
  assert.equal(f.applied.length,0);
  const startup = f.load();
  f.requests[0].resolve(savedProfile);
  await startup;
  assert.deepEqual(f.applied,[savedProfile]);
  assert.equal(f.elements.get('intake').open,false);
});

test('a failed account profile request stays distinct from confirmed setup and can recover',async ()=>{
  const f = fixture({'training.intake.v1.other':savedProfile});
  await tick();
  const startup = f.load();
  f.requests[0].reject(new Error('Offline'));
  await startup;
  assert.equal(f.context.profileStatus,'unavailable');
  assert.equal(f.applied.length,0);
  const retry = f.load();
  await tick();
  f.requests[1].resolve(null);
  await retry;
  assert.equal(f.context.profileStatus,'ready');
  assert.equal(f.applied[0].complete,false);
  assert.equal(f.elements.get('intake').open,false);
});
