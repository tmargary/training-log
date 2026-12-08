// A private, deployment-provisioned import is applied once to the matching signed-in owner.
async function applyOwnerWorkoutImport(request, env, base) {
  if (!env.OWNER_WORKOUT_IMPORT) return;
  const email = request.headers.get('oai-authenticated-user-email')?.toLowerCase();
  if (!email) return;
  const pending = JSON.parse(env.OWNER_WORKOUT_IMPORT);
  if (email !== pending.owner || !/^[a-z0-9-]{1,80}$/.test(pending.batch)) return;

  const marker = base + '/imports/' + pending.batch;
  if (await env.BUCKET.head(marker)) return;
  const compressed = Uint8Array.from(atob(pending.data), char => char.charCodeAt(0));
  const stream = new Blob([compressed]).stream().pipeThrough(new DecompressionStream('gzip'));
  const backup = await new Response(stream).json();
  if (backup.app !== 'w26') throw new Error('Invalid workout backup');
  const entries = Object.entries(backup.sessions);
  for (const [id, session] of entries) {
    if (!/^csv-[0-9]{8}-[0-9]{4}$/.test(id) || !validWorkout(session,id) || session.status !== 'done'
      || session.source !== 'csv') throw new Error('Invalid workout entry');
  }
  const onlyIf = new Headers({'If-None-Match':'*'});
  for (const [id, session] of entries) {
    await env.BUCKET.put(base + '/log/sessions/' + id, JSON.stringify(session), {onlyIf});
  }
  await env.BUCKET.put(marker, JSON.stringify({workouts:entries.length}), {onlyIf});
}

// Load the staged batch once, using the owner's signed-in storage namespace.
async function applyOwnerWeightImport(request, env, base) {
  const email = request.headers.get('oai-authenticated-user-email')?.toLowerCase();
  if (!email || !env.OWNER_WEIGHT_IMPORT) return;
  const pending = JSON.parse(env.OWNER_WEIGHT_IMPORT);
  if (email !== pending.owner || !/^[a-z0-9-]{1,80}$/.test(pending.batch)) return;
  const marker = base + '/imports/' + pending.batch;
  if (await env.BUCKET.head(marker)) return;

  const compressed = Uint8Array.from(atob(pending.data), char => char.charCodeAt(0));
  const stream = new Blob([compressed]).stream().pipeThrough(new DecompressionStream('gzip'));
  const backup = await new Response(stream).json();
  if (backup.app !== 'w26' || !backup.weights || typeof backup.weights !== 'object'
    || Array.isArray(backup.weights)) throw new Error('Invalid weight backup');
  const entries = Object.entries(backup.weights);
  if (!entries.length || entries.length > 250 || entries.some(([date, entry]) =>
    !validCalendarDate(date) || !entry || entry.date !== date
      || !Number.isFinite(entry.kg) || entry.kg <= 0 || !Number.isFinite(entry.at)
      || !/^([01]\d|2[0-3]):[0-5]\d$/.test(entry.localTime))) {
    throw new Error('Invalid weight entry');
  }

  const onlyIf = new Headers({'If-None-Match':'*'});
  let added = 0;
  for (let offset = 0; offset < entries.length; offset += 5) {
    const saved = await Promise.all(entries.slice(offset, offset + 5).map(([date, entry]) =>
      env.BUCKET.put(base + '/log/weights/' + date, JSON.stringify(entry), {onlyIf})));
    added += saved.filter(Boolean).length;
  }
  const completed = await env.BUCKET.put(marker, JSON.stringify({weights:entries.length}), {onlyIf});
  if (completed) console.info('Owner weight import complete', pending.batch, entries.length, added);
}

const RECOVERY_PATH = /^(settings|profile|diag|log\/(weights|sessions|body|inbody|health|exercises)\/[^/]+|imports\/[^/]+)$/;

async function recoveryPage(bucket, userId, cursor) {
  const prefix = 'data/users/' + userId + '/';
  const page = await bucket.list({prefix, cursor, limit:20});
  const records = [];
  for (const item of page.objects) {
    const path = item.key.slice(prefix.length);
    if (!item.key.startsWith(prefix) || !RECOVERY_PATH.test(path)) continue;
    try {
      const object = await bucket.get(item.key);
      if (!object) {
        records.push({path,error:'Record disappeared during export'});
        continue;
      }
      const uploadedAt = object.uploaded?.toISOString() ?? null;
      const raw = await object.text();
      try {
        const data = JSON.parse(raw);
        const record = path.startsWith('log/sessions/') ? readWorkoutRecord(data,uploadedAt) : null;
        records.push(record?.revision || record?.history.length
          ? {path,uploadedAt,data:record.current,revision:record.revision,deletedAt:record.deletedAt ?? null,history:record.history}
          : {path,uploadedAt,data});
      } catch {
        records.push({path,uploadedAt,raw,error:'Record is not valid JSON'});
      }
    } catch {
      records.push({path,error:'Record could not be read'});
    }
  }
  return {records,cursor:page.truncated ? page.cursor : null};
}

async function listCollectionKeys(bucket,path) {
  const keys = [];
  let cursor;
  do {
    const page = await bucket.list({prefix:path, cursor, limit:100});
    keys.push(...page.objects);
    cursor = page.truncated ? page.cursor : undefined;
  } while (cursor);
  return keys;
}

async function readCollection(bucket, path, workouts, request) {
  const keys = await listCollectionKeys(bucket,path);
  const digest = await crypto.subtle.digest('SHA-256',new TextEncoder().encode(
    JSON.stringify(keys.map(item => [item.key,item.etag]))));
  const etag = '"' + Array.from(new Uint8Array(digest),byte => byte.toString(16).padStart(2,'0')).join('') + '"';
  const headers = {'ETag':etag,'Cache-Control':'private, no-cache'};
  if (request.headers.get('If-None-Match') === etag) return new Response(null,{status:304,headers});
  const rows = [];
  for (let offset = 0; offset < keys.length; offset += 6) {
    const values = await Promise.all(keys.slice(offset,offset+6).map(async item => {
      const object = await bucket.get(item.key);
      if (!object) return null;
      const value = await object.json();
      const data = workouts ? readWorkoutRecord(value).current : value;
      return data === null ? null : {id:item.key.slice(path.length),data};
    }));
    rows.push(...values.filter(Boolean));
  }
  return Response.json(rows,{headers});
}

async function parseDocument(request) {
  const maxBytes = 2_000_000;
  if (Number(request.headers.get('Content-Length')) > maxBytes) return {error:'Too large',status:413};
  const raw = await request.arrayBuffer();
  if (raw.byteLength > maxBytes) return {error:'Too large',status:413};
  try {
    const data = JSON.parse(new TextDecoder().decode(raw));
    if (!data || typeof data !== 'object' || Array.isArray(data)) throw new Error();
    return {data};
  } catch {
    return {error:'Expected a JSON object',status:400};
  }
}

function validCalendarDate(value) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value) || value.startsWith('0000-')) return false;
  const date = new Date(value + 'T00:00:00Z');
  return Number.isFinite(date.getTime()) && date.toISOString().slice(0,10) === value;
}

function validWorkout(workout,id) {
  return workout?.id === id && ['active','done'].includes(workout.status)
    && validCalendarDate(workout.date)
    && Array.isArray(workout.exercises) && workout.exercises.every(exercise =>
      exercise && typeof exercise.ex === 'string' && Array.isArray(exercise.sets)
        && exercise.sets.every(set => set && typeof set === 'object' && !Array.isArray(set)));
}

function workoutResult(result, json) {
  if (result.status === 'retry') return json({error:'Workout changed during sync. Retry.',code:'retry'},409);
  if (result.status === 'conflict') return json({
    error:'Another version of this workout exists. Review the recovery bundle.',code:'workout_conflict',
  },409);
  return json({ok:true,superseded:result.status === 'superseded',saveToken:result.record.current?.saveToken ?? null});
}

async function storeRequest(request, env, url, uid, json) {
  const path = url.searchParams.get('path') || '';
  const base = 'data/users/' + uid;
  if (!path.startsWith(base + '/') || path.includes('..') || path.length > 1024) return json({error:'Forbidden'},403);
  const tail = path.slice(base.length + 1);
  if (!/^(settings|profile|diag|log\/(weights|sessions|body|inbody|health|exercises)\/[^/]{0,200})$/.test(tail)) return json({error:'Invalid path'},400);

  const workouts = tail.startsWith('log/sessions/');
  const collection = path.endsWith('/');
  if (request.method === 'GET') {
    if (workouts && collection) {
      try { await applyOwnerWorkoutImport(request,env,base); }
      catch { console.error('Pending workout import could not be applied'); }
    }
    if (tail === 'log/weights/') {
      try { await applyOwnerWeightImport(request,env,base); }
      catch { console.error('Pending weight import could not be applied'); }
    }
    if (collection) return await readCollection(env.BUCKET,path,workouts,request);
    const object = await env.BUCKET.get(path);
    const value = object ? await object.json() : null;
    return json(workouts ? readWorkoutRecord(value).current : value);
  }
  if (collection) return json({error:'Document required'},400);
  const baseToken = request.headers.get('X-Workout-Base-Token');
  if (request.method === 'PUT') {
    const {data,error,status} = await parseDocument(request);
    if (error) return json({error},status);
    if (workouts) {
      if (!validWorkout(data,tail.slice('log/sessions/'.length))) return json({error:'Invalid workout record',code:'invalid_argument'},400);
      const {_workoutJournal:ignored,...workout} = data;
      return workoutResult(await changeStoredWorkout(env.BUCKET,path,{workout,baseToken}),json);
    }
    if (tail.startsWith('log/exercises/') && (data.id !== tail.slice('log/exercises/'.length)
      || !/^custom-[0-9a-f-]{36}$/.test(data.id) || typeof data.name !== 'string'
      || !data.name.trim() || data.name.length > 80
      || ['form','mistakes'].some(key => typeof data[key] !== 'string' || data[key].length > 2000))) {
      return json({error:'Invalid custom exercise',code:'invalid_argument'},400);
    }
    await env.BUCKET.put(path,JSON.stringify(data),{httpMetadata:{contentType:'application/json'}});
    return json({ok:true});
  }
  if (request.method === 'DELETE') {
    if (workouts) {
      let snapshot;
      if (request.body) {
        const {data,error,status} = await parseDocument(request);
        if (error) return json({error},status);
        if (!validWorkout(data,tail.slice('log/sessions/'.length))) return json({error:'Invalid workout record',code:'invalid_argument'},400);
        const {_workoutJournal:ignored,...workout} = data;
        snapshot = workout;
      }
      const deleteStatus = request.headers.get('X-Workout-Delete-Status');
      return workoutResult(await changeStoredWorkout(env.BUCKET,path,{deleting:true,deleteStatus,baseToken,snapshot}),json);
    }
    await env.BUCKET.delete(path);
    return json({ok:true});
  }
  return json({error:'Method not allowed'},405);
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const json = (data,status=200) => Response.json(data,{status,headers:{'Cache-Control':'no-store'}});
    if (url.pathname.startsWith('/guide-media/')) {
      if (request.method !== 'GET' && request.method !== 'HEAD') return new Response(null,{status:405,headers:{Allow:'GET, HEAD'}});
      if (!Object.hasOwn(GUIDE_MEDIA,url.pathname)) return new Response(null,{status:404});
      const bytes = Uint8Array.from(atob(GUIDE_MEDIA[url.pathname]),ch => ch.charCodeAt(0));
      return new Response(request.method === 'HEAD' ? null : bytes,{headers:{'Content-Type':'image/webp','Content-Length':String(bytes.length),'Cache-Control':'private, max-age=86400','X-Content-Type-Options':'nosniff'}});
    }
    if (url.pathname === '/locale.js') return new Response(LOCALE_SCRIPT,{headers:{'Content-Type':'text/javascript; charset=utf-8','Cache-Control':'no-cache'}});
    if (!url.pathname.startsWith('/api/')) return new Response(HTML,{headers:{'Content-Type':'text/html; charset=utf-8','Cache-Control':'no-cache'}});

    const uid = request.headers.get('oai-authenticated-user-id');
    if (!uid) return json({error:'Sign in required'},401);
    if (url.pathname === '/api/me') return json({id:uid});
    if (!['/api/store','/api/recovery-export'].includes(url.pathname)) return json({error:'Not found'},404);
    if (!env.BUCKET) return json({error:'Storage unavailable'},503);
    try {
      if (url.pathname === '/api/store') return await storeRequest(request,env,url,uid,json);
      if (request.method !== 'GET') return json({error:'Method not allowed'},405);
      return json(await recoveryPage(env.BUCKET,uid,url.searchParams.get('cursor') || undefined));
    } catch {
      return json({error:'Storage request failed'},500);
    }
  }
};
