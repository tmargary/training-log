import assert from 'node:assert/strict';
import {test} from 'node:test';
import {Script} from 'node:vm';
import app from '../dist/server/index.js';
import {createMemoryBucket} from '../scripts/memory-bucket.mjs';

const base = 'data/users/test-user/';
const workoutPath = base + 'log/sessions/session-a';
const original = {
  id:'session-a',date:'2026-12-05',status:'active',exercises:[
    {ex:'incline_machine',sets:[{w:'35',r:'8',done:true}]},
  ],
};
const finished = {...original,status:'done',saveToken:'saved-1'};

function setup() {
  const bucket = createMemoryBucket();
  function request(method,path, data, headers = {}, uid = 'test-user') {
    return app.fetch(new Request('https://log.invalid' + path,{
      method,headers:{...(uid ? {'oai-authenticated-user-id':uid} : {}),...headers},
      body:data === undefined ? undefined : JSON.stringify(data),
    }),{BUCKET:bucket});
  }
  const store = (method, path, data, headers) => request(method,'/api/store?path=' + encodeURIComponent(path),data,headers);
  const exported = async () => (await (await request('GET','/api/recovery-export')).json()).records;
  return {bucket,request,store,exported};
}

test('legacy workouts remain readable and conditional reads refresh when an item changes',async () => {
  const {bucket,store} = setup();
  await bucket.put(workoutPath,JSON.stringify(original));
  const listPath = base + 'log/sessions/';
  const first = await store('GET',listPath);
  const etag = first.headers.get('ETag');
  assert.deepEqual((await first.json())[0].data,original);
  assert.equal((await store('GET',listPath,undefined,{'If-None-Match':etag})).status,304);
  assert.equal((await store('PUT',workoutPath,finished,{'X-Workout-Base-Token':''})).status,200);
  const updated = await store('GET',listPath,undefined,{'If-None-Match':etag});
  assert.equal(updated.status,200);
  assert.notEqual(updated.headers.get('ETag'),etag);
  assert.deepEqual((await updated.json())[0].data,finished);
});

test('concurrent draft and finish keep the completed workout and retrying a finish is idempotent',async () => {
  const {store,exported,bucket} = setup();
  await store('PUT',workoutPath,original);
  const staleDraft = {...original,exercises:[]};
  await Promise.all([
    store('PUT',workoutPath,finished,{'X-Workout-Base-Token':''}),
    store('PUT',workoutPath,staleDraft),
  ]);
  assert.deepEqual(await (await store('GET',workoutPath)).json(),finished);
  const before = (await exported())[0];
  const stored = await (await bucket.get(workoutPath)).json();
  assert.equal(stored.status,'done');
  assert.deepEqual(stored.exercises,finished.exercises);
  assert.ok(stored._workoutJournal.history.length);
  const duplicate = await (await store('PUT',workoutPath,finished,{'X-Workout-Base-Token':''})).json();
  assert.equal(duplicate.saveToken,'saved-1');
  assert.equal((await exported())[0].revision,before.revision);
});

test('a competing finish is retained without changing the completed workout',async () => {
  const {store,exported} = setup();
  await store('PUT',workoutPath,finished,{'X-Workout-Base-Token':''});
  const competing = {...finished,saveToken:'saved-2',note:'edited on another device'};
  const reject = await store('PUT',workoutPath,competing,{'X-Workout-Base-Token':''});
  assert.equal(reject.status,409);
  assert.equal((await reject.json()).code,'workout_conflict');
  const [record] = await exported();
  assert.deepEqual(record.data,finished);
  assert.equal(record.history[0].reason,'completed-workout-conflict');
  assert.deepEqual(record.history[0].workout,competing);
  await store('PUT',workoutPath,competing,{'X-Workout-Base-Token':''});
  assert.equal((await exported())[0].history.length,1);
});

test('completed edits require the current revision and issue a different token',async () => {
  const {store,exported,bucket} = setup();
  const legacy = {...original,status:'done'};
  await bucket.put(workoutPath,JSON.stringify(legacy));
  const rejectedLegacyEdit = await store('PUT',workoutPath,finished);
  assert.equal(rejectedLegacyEdit.status,409);
  assert.deepEqual(await (await store('GET',workoutPath)).json(),legacy);

  assert.equal((await store('PUT',workoutPath,finished,{'X-Workout-Base-Token':''})).status,200);
  const stale = {...finished,saveToken:'stale',exercises:[]};
  assert.equal((await store('PUT',workoutPath,stale)).status,409);
  const sameTokenEdit = {...finished,note:'Changed without advancing token'};
  assert.equal((await store('PUT',workoutPath,sameTokenEdit,{'X-Workout-Base-Token':finished.saveToken})).status,409);
  assert.deepEqual(await (await store('GET',workoutPath)).json(),finished);
  assert.ok((await exported())[0].history.some(entry =>
    entry.reason === 'completed-workout-conflict' && entry.workout.saveToken === stale.saveToken));

  const edit = {...finished,saveToken:'edited',note:'Intentional edit'};
  assert.equal((await store('PUT',workoutPath,edit,{'X-Workout-Base-Token':finished.saveToken})).status,200);
  assert.equal((await store('PUT',workoutPath,edit)).status,200);
  assert.deepEqual(await (await store('GET',workoutPath)).json(),edit);
});

test('workout write dates must be real calendar dates without altering existing history',async () => {
  const {store,exported} = setup();
  const leapDay = {...finished,date:'2024-02-29'};
  assert.equal((await store('PUT',workoutPath,leapDay)).status,200);
  const before = await exported();
  for (const date of ['2026-02-29','2026-02-31','2026-04-31','2026-00-10','0000-01-01','2026-12-09T00:00:00Z']) {
    const invalid = {...leapDay,date,saveToken:'invalid-date'};
    const response = await store('PUT',workoutPath,invalid,{'X-Workout-Base-Token':leapDay.saveToken});
    assert.equal(response.status,400,date);
    assert.equal((await response.json()).code,'invalid_argument');
  }
  assert.deepEqual(await exported(),before);
});

test('legacy deletes cannot remove a finish and an explicit removal remains in the recovery export',async () => {
  const {store,exported} = setup();
  await store('PUT',workoutPath,finished);
  assert.equal((await store('DELETE',workoutPath)).status,409);
  assert.equal((await store('DELETE',workoutPath,original,{'X-Workout-Delete-Status':'active'})).status,409);
  const removed = await store('DELETE',workoutPath,finished,{
    'X-Workout-Delete-Status':'done','X-Workout-Base-Token':'saved-1',
  });
  assert.equal(removed.status,200);
  assert.equal(await (await store('GET',workoutPath)).json(),null);
  assert.deepEqual(await (await store('GET',base + 'log/sessions/')).json(),[]);
  assert.equal((await store('PUT',workoutPath,original)).status,409);
  const [record] = await exported();
  assert.ok(record.deletedAt);
  assert.deepEqual(record.history[0].workout,finished);
});

test('recovery exports device-only sets uploaded with a removal',async () => {
  const {store,exported} = setup();
  await store('PUT',workoutPath,{...original,exercises:[]});
  await store('DELETE',workoutPath,original,{'X-Workout-Delete-Status':'active'});
  assert.deepEqual((await exported())[0].history[0].workout,original);
});

test('retired health sync keeps past measurements recoverable and imported weigh-ins usable',async () => {
  const {bucket,request,store,exported} = setup();
  const date = '2026-12-05';
  const healthPath = base + 'log/health/' + date;
  const weightPath = base + 'log/weights/' + date;
  const legacy = {date,steps:3200,sleep:440};
  const weight = {date,kg:69,src:'apple_health_shortcut'};
  await bucket.put(healthPath,JSON.stringify(legacy));
  await bucket.put(weightPath,JSON.stringify(weight));
  assert.equal((await store('GET',base + 'log/health/')).status,400);
  assert.equal((await store('PUT',healthPath,{date,steps:9000})).status,400);
  assert.deepEqual(await (await store('GET',weightPath)).json(),weight);
  assert.deepEqual((await exported()).find(record => record.path === 'log/health/' + date).data,legacy);
  const html = await (await request('GET','/')).text();
  assert.doesNotMatch(html,/Apple Health|healthSetup|health-sync/);
});

test('validates writes, isolates accounts, and emits syntactically valid frontend scripts',async () => {
  const {request,store,exported,bucket} = setup();
  assert.equal((await request('GET','/api/recovery-export',undefined,{},null)).status,401);
  await bucket.put('data/users/other/log/sessions/session-a',JSON.stringify(finished));
  assert.deepEqual(await exported(),[]);
  assert.equal((await store('GET','data/users/other/log/sessions/session-a')).status,403);
  assert.equal((await store('PUT',workoutPath,{...finished,exercises:[{ex:'row',sets:[null]}]})).status,400);
  const html = await (await request('GET','/')).text();
  const scripts = [...html.matchAll(/<script>\n([\s\S]*?)<\/script>/g)];
  assert.ok(scripts.length >= 10);
  for (const [,source] of scripts) new Script(source);
  assert.ok(!html.includes('<!-- inline:'));
});

test('custom exercise cards sync independently and retain their key through later edits',async () => {
  const {store,request,exported} = setup();
  const id = 'custom-12345678-1234-4abc-a123-123456789abc';
  const path = base + 'log/exercises/' + id;
  const blank = {id,name:'Cable Y Raise',form:'',mistakes:''};
  assert.equal((await store('PUT',path,blank)).status,200);
  const workout = {...original,exercises:[{ex:id,displayName:blank.name,sets:[{w:'5',r:'10',done:true}]}]};
  assert.equal((await store('PUT',workoutPath,workout)).status,200);
  const card = {...blank,form:'A form cue.'};
  assert.equal((await store('PUT',path,card)).status,200);
  assert.deepEqual((await (await store('GET',base+'log/exercises/')).json())[0].data,card);
  assert.equal((await (await store('GET',workoutPath)).json()).exercises[0].ex,id);
  assert.equal((await exported()).find(record=>record.path==='log/exercises/'+id).data.form,card.form);
  assert.equal((await store('PUT',path,{...card,name:''})).status,400);
  assert.equal((await request('GET','/api/store?path='+encodeURIComponent(path),undefined,{},'other')).status,403);
});
