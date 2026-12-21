/* ---------- state & storage ---------- */
const COLLS = ['weights','sessions','body','inbody','exercises'];
const LS_KEY = 'w26.cache.v1', Q_KEY = 'w26.queue.v1', PEND_KEY = 'w26.pend.v2', DRAFT_KEY = 'w26.draft.v1', TAB_KEY = 'w26.tab', CLOSED_KEY = 'w26.closed.v1', DIAG_KEY = 'w26.diag.v1';
const S = { mode:'loading', settings: Object.assign({}, DEFAULTS), weights:{}, sessions:{}, body:{}, inbody:{}, exercises:{}, draft:null, tab:'today', loaded:{}, timer:null, renderPending:false, readonly:false, form:{}, remoteDraft:null, view:'' };
let profileStatus = 'loading';
const TS = (typeof window !== 'undefined' && window.__qaScale) || 1;   // QA only: compresses timeouts
function lsGet(k, d){ try { const v = localStorage.getItem(k); return v ? JSON.parse(v) : d; } catch(e){ return d; } }
function lsSet(k, v){
  try {
    if (v === null) localStorage.removeItem(k);
    else localStorage.setItem(k, JSON.stringify(v));
    return true;
  } catch {
    return false;
  }
}
// Keep old steps and sleep in the device recovery export after retiring the integration.
let archivedHealth;
function saveCache(){ lsSet(LS_KEY, { settings:S.settings, weights:S.weights, sessions:S.sessions, body:S.body, inbody:S.inbody, health:archivedHealth, exercises:S.exercises }); }
let pendingDraftSave;
function cancelPendingDraftSave(){
  clearTimeout(pendingDraftSave);
  pendingDraftSave = undefined;
}
function saveDraft(immediate){
  const draft = S.draft;
  if (!draft) return;
  const active = draft.status === 'active';
  const saved = lsSet(DRAFT_KEY,active ? draft : null);
  if (!saved && active) {
    toast('Այս սարքում պահելը չհաջողվեց։ Մարզումն ավարտելուց հետո ստուգիր ամպային պահպանումը։');
  }
  cancelPendingDraftSave();
  if (!active) return;
  const sync = () => {
    pendingDraftSave = undefined;
    if (S.draft === draft && draft.status === 'active') Store.put('sessions',draft.id,clone(draft));
  };
  if (immediate) sync();
  else pendingDraftSave = setTimeout(sync,1500);
}
function today(){ return iso(new Date()); }
function clone(o){ return JSON.parse(JSON.stringify(o)); }
function withTimeout(p, ms){ return new Promise((res, rej) => { const t = setTimeout(() => rej({ code:'timeout', message:'no answer in ' + Math.round(ms/1000) + ' s' }), ms); Promise.resolve(p).then(v => { clearTimeout(t); res(v); }, e => { clearTimeout(t); rej(e); }); }); }
function closedSet(){ const m = lsGet(CLOSED_KEY, {}) || {}, now = Date.now(); let ch = false; for (const k in m) if (now - m[k] > 21*DAY_MS) { delete m[k]; ch = true; } if (ch) lsSet(CLOSED_KEY, m); return m; }
function markClosed(id){ const m = closedSet(); m[id] = Date.now(); lsSet(CLOSED_KEY, m); }

let browserAtStartup;
const COMPLETION_PREFIX = 'w26.completion.v1.';
const WORKOUT_OUTBOX_PREFIX = 'w26.workout-outbox.v1.';
const WORKOUT_BACKUP_PREFIX = 'w26.workout-backup.v1.';
const completions = new Map();

function loadCompletions(){
  try {
    for (const key of Object.keys(localStorage)) {
      if (!key.startsWith(COMPLETION_PREFIX)) continue;
      const id = key.slice(COMPLETION_PREFIX.length), receipt = lsGet(key,null);
      if (!receipt?.workout || receipt.workout.id !== id || receipt.workout.status !== 'done' || !receipt.workout.saveToken) continue;
      if (receipt.confirmed && Date.now() - receipt.savedAt > 30 * DAY_MS) {
        localStorage.removeItem(key);
        continue;
      }
      completions.set(id,{...receipt,local:true});
    }
  } catch {}
}

function persistCompletion(receipt){
  const {local,...data} = receipt;
  const recoveryKey = WORKOUT_BACKUP_PREFIX + data.workout.id + '.' + data.workout.saveToken;
  const mainKey = COMPLETION_PREFIX + data.workout.id;
  if (receipt.confirmed) {
    if (lsGet(mainKey,null)?.workout?.saveToken === data.workout.saveToken) lsSet(mainKey,data);
    lsSet(recoveryKey,null);
    return;
  }
  // Copy each pending finish separately so concurrent tabs cannot overwrite its recovery data.
  const backedUp = lsSet(recoveryKey,data);
  receipt.local = lsSet(mainKey,data) || backedUp;
}

function saveCompletedWorkout(workout){
  const baseToken = workout.saveToken || '';
  workout.saveToken = crypto.randomUUID();
  const receipt = {workout:clone(workout),baseToken,savedAt:Date.now(),confirmed:false,seen:false,local:false};
  completions.set(workout.id,receipt);
  persistCompletion(receipt);
  markClosed(workout.id);
  Store.put('sessions',workout.id,workout,{baseToken});
}

function completionStatus(id){
  const {message} = window.trainingLocale;
  const receipt = completions.get(id);
  if (receipt?.conflict) return message('settings.backupConflict');
  if (receipt?.confirmed) return message('settings.backupConfirmed');
  if (receipt?.local) return message('settings.backupLocal');
  return message('settings.backupUnconfirmed');
}

function updateCompletionStatus(){
  for (const el of document.querySelectorAll('[data-completion-status]')) {
    const next = completionStatus(el.dataset.completionStatus);
    if (el.textContent !== next) el.textContent = next;
  }
}

function captureBrowserData(){
  const keys = new Set([LS_KEY,Q_KEY,PEND_KEY,DRAFT_KEY,TAB_KEY,CLOSED_KEY,DIAG_KEY,'training.ui.language']);
  if (Store.base) keys.add('training.intake.v1.' + Store.base.slice('data/users/'.length));
  const snapshot = {capturedAt:new Date().toISOString(),entries:{}};
  try {
    for (const key of Object.keys(localStorage)) {
      if (!keys.has(key) && !key.startsWith(COMPLETION_PREFIX) && !key.startsWith(WORKOUT_OUTBOX_PREFIX) && !key.startsWith(WORKOUT_BACKUP_PREFIX)) continue;
      const raw = localStorage.getItem(key);
      try { snapshot.entries[key] = JSON.parse(raw); }
      catch { snapshot.entries[key] = raw; }
    }
  } catch (error) {
    snapshot.error = error.name;
  }
  return snapshot;
}

async function captureCloudData(){
  const cloud = {startedAt:new Date().toISOString(),status:'complete',records:[]};
  let cursor = '';
  try {
    do {
      const query = new URLSearchParams(cursor ? {cursor} : {});
      const response = await fetch('/api/recovery-export?' + query,{cache:'no-store',signal:AbortSignal.timeout(20000)});
      if (!response.ok) throw new Error('HTTP ' + response.status);
      const page = await response.json();
      cloud.records.push(...page.records);
      if (page.cursor && page.cursor === cursor) throw new Error('Cloud export cursor did not advance');
      cursor = page.cursor;
    } while (cursor);
    if (cloud.records.some(record => record.error)) cloud.status = 'incomplete';
  } catch (error) {
    cloud.status = 'incomplete';
    cloud.error = error.message;
  }
  cloud.finishedAt = new Date().toISOString();
  return cloud;
}

/* diagnostics: last 40 problems, kept on this device and mirrored to data/users/<you>/diag only when something new happened */
const Diag = {
  ring: lsGet(DIAG_KEY, []) || [], t: 0, dirty: false,
  log(kind, err){
    const e = { at: Date.now(), kind: String(kind).slice(0, 60), code: (err && err.code) || '', msg: String((err && (err.message || err.reason)) || err || '').slice(0, 240) };
    this.ring.push(e); if (this.ring.length > 40) this.ring = this.ring.slice(-40); lsSet(DIAG_KEY, this.ring);
    this.dirty = true; clearTimeout(this.t); this.t = setTimeout(() => this.flush(), 15000*TS);
  },
  flush(){
    if (!this.dirty || !Store.db || S.mode !== 'cloud') return; this.dirty = false;
    const data = { ver: VER, ua: String(navigator.userAgent).slice(0, 220), at: Date.now(), pend: Object.keys(Store.pend).length, errs: this.ring.slice(-40) };
    withTimeout(Store.db.doc(Store.base + '/diag').set(data), 10000*TS).catch(() => { this.dirty = true; });
  }
};
window.addEventListener('error', e => Diag.log('js', { message: (e.message || '') + ' @' + (e.lineno || '') }));
window.addEventListener('unhandledrejection', e => Diag.log('promise', e.reason));

/* storage: local-first. Every change goes to S + localStorage at once, then into a pending map keyed per
   document (coalesced, persisted). One write per document at a time, 10 s timeout, back-off 5/15/30/60 s,
   retried on focus/online. Snapshots are overlaid with whatever is still pending, so nothing local is dropped. */
const BACKOFF = [5, 15, 30, 60];
const Store = {
  db:null, base:null, unsubs:[], pend:{}, busy:{}, failedReads:new Set(), connecting:false, seq:0, timer:0, timerAt:0, lastOk:0, lastErr:null,
  async init(){
    const c = lsGet(LS_KEY, null);
    if (c) { S.settings = Object.assign({}, DEFAULTS, c.settings||{}); for (const k of COLLS) S[k] = c[k] || {}; }
    this.pend = lsGet(PEND_KEY, {}) || {};
    const q = lsGet(Q_KEY, null);
    if (Array.isArray(q) && q.length) { for (const op of q) if (op && op.c) this.pend[op.c + '/' + (op.id||'')] = { c: op.c, id: op.id || null, data: op.data, v: ++this.seq, tries: 0, next: 0 }; lsSet(Q_KEY, null); }
    archivedHealth = c?.health;
    let retiredWrites = false;
    for (const [key, op] of Object.entries(this.pend)) {
      if (op.c !== 'health') continue;
      if (op.id && op.data) (archivedHealth ??= {})[op.id] = op.data;
      delete this.pend[key];
      retiredWrites = true;
    }
    if (retiredWrites) saveCache();
    this.loadWorkoutOutbox();
    for (const op of Object.values(this.pend)) {
      if (op.c !== 'sessions' || op.mutationId) continue;
      op.mutationId = crypto.randomUUID();
      if (!this.saveOperation(op)) delete op.mutationId;
    }
    this.savePend();
    for (const k in this.pend) this.seq = Math.max(this.seq, this.pend[k].v || 0);
    loadCompletions();
    for (const [id,receipt] of completions) {
      const pending = this.pend['sessions/' + id];
      if (receipt.confirmed || receipt.conflict || pending?.data === null) continue;
      S.sessions[id] = receipt.workout;
      if (pending?.data?.saveToken !== receipt.workout.saveToken) {
        this.enq('sessions',id,receipt.workout,{baseToken:receipt.baseToken ?? ''});
      }
    }
    const d = lsGet(DRAFT_KEY, null); if (d && d.status === 'active' && Array.isArray(d.exercises) && !closedSet()[d.id]) S.draft = d;
    // Old empty drafts can be hidden, but reloading must never delete a workout.
    if (this.emptyOld(S.draft)) S.draft = null;
    render();
    await this.connect();
  },
  async connect(){
    if (this.connecting || S.mode === 'cloud') return;
    this.connecting = true;
    let db = null, user = null, uid = null;
    try { if (window.trainingPlatform && typeof window.trainingPlatform.use === 'function') [db, user] = await Promise.all([window.trainingPlatform.use('db'), window.trainingPlatform.use('user')]); } catch(e){ Diag.log('use', e); }
    try { uid = user ? await withTimeout(user.id(), 10000*TS) : null; } catch(e){ Diag.log('uid', e); }
    if (db && uid) { this.db = db; this.base = 'data/users/' + uid; S.mode = 'cloud'; this.subscribe(); this.flushAll(true); }
    else S.mode = 'local';
    this.connecting = false;
    render();
  },
  emptyOld(x){ return !!x && x.status === 'active' && !(x.exercises||[]).some(e => (e.sets||[]).some(t => t && t.done)) && Date.now() - (x.startedAt || 0) > 3*3600e3; },
  sRef(){ return this.db.doc(this.base + '/settings'); },
  coll(c){ return this.db.doc(this.base + '/log').collection(c); },
  ref(c, id){ return c === 'settings' ? this.sRef() : this.coll(c).doc(id); },
  subscribe(){
    this.unsubs.forEach(unsubscribe => unsubscribe());
    this.unsubs = [];
    this.failedReads.clear();
    const listen = (name, ref, onData) => ref.onSnapshot(snapshot => {
      this.failedReads.delete(name);
      onData(snapshot);
    }, error => this.listenErr(name,error));
    this.unsubs.push(listen('settings',this.sRef(),snapshot => this.onSettings(snapshot)));
    for (const name of COLLS) {
      this.unsubs.push(listen(name,this.coll(name),snapshot => this.onColl(name,snapshot)));
    }
    updateSync();
  },
  listenErr(name, error){
    if (!this.failedReads.has(name)) Diag.log('listen ' + name,error);
    this.failedReads.add(name);
    if (['revoked','not_granted','capability_disabled','capability_removed'].includes(error?.code)) {
      this.unsubs.forEach(unsubscribe => unsubscribe());
      this.unsubs = [];
      S.mode = 'local';
    }
    updateSync();
  },
  onSettings(snap){
    const p = this.pend['settings/'];
    if (p && p.data) S.settings = Object.assign({}, DEFAULTS, p.data);
    else if (snap.exists) S.settings = Object.assign({}, DEFAULTS, snap.data());
    else if (!S.loaded.settings) this.enq('settings', null, clone(S.settings));
    S.loaded.settings = true; this.lastOk = Date.now(); saveCache(); updateSync(); scheduleRender();
  },
  onColl(c, snap){
    const m = {}; snap.docs.forEach(d => { if (d.exists) m[d.id] = d.data(); });
    if (c === 'sessions') {
      for (const [id,receipt] of completions) {
        const remote = m[id];
        if (remote?.status === 'done') {
          if (remote.saveToken === receipt.workout.saveToken && !receipt.seen) {
            receipt.confirmed = true;
            receipt.seen = true;
            persistCompletion(receipt);
          }
        } else if (!receipt.seen && !receipt.conflict && (!receipt.confirmed || Date.now() - receipt.savedAt < 60000)) {
          // An older read can arrive immediately after an acknowledged finish.
          m[id] = receipt.workout;
        }
      }
    }
    for (const k in this.pend) { const p = this.pend[k]; if (p.c !== c) continue; if (p.data === null && !p.conflict) delete m[p.id];
      else if (p.data && !p.conflict && !(c === 'sessions' && m[p.id]?.status === 'done' && p.data.status === 'active')) m[p.id] = p.data; }
    if (c === 'sessions') {
      if (S.draft?.status === 'active' && m[S.draft.id]?.status !== 'done') m[S.draft.id] = S.draft;
      const closed = closedSet();
      const act = Object.values(m).filter(x => x && x.status === 'active' && !this.emptyOld(x) && (!S.draft || x.id !== S.draft.id) && !closed[x.id]).sort((a,b) => (b.startedAt||0) - (a.startedAt||0))[0];
      S.remoteDraft = act ? act.id : null;
    }
    S[c] = m; S.loaded[c] = true; this.lastOk = Date.now(); saveCache(); updateSync(); scheduleRender();
  },
  put(c, id, data, options){
    if (c === 'settings') S.settings = Object.assign({}, S.settings, data); else S[c] = Object.assign({}, S[c], { [id]: data });
    saveCache(); this.enq(c, id, clone(c === 'settings' ? S.settings : data),options);
    return Promise.resolve();
  },
  del(c, id){
    let options;
    if (c === 'sessions') {
      const workout = S.draft?.id === id ? S.draft : S.sessions[id];
      options = {snapshot:workout ? clone(workout) : undefined,deleteStatus:workout?.status,baseToken:workout?.saveToken || ''};
      completions.delete(id);
      lsSet(COMPLETION_PREFIX + id,null);
    }
    const m = {...S[c]};
    delete m[id];
    S[c] = m;
    saveCache();
    this.enq(c,id,null,options);
    return Promise.resolve();
  },
  loadWorkoutOutbox(){
    try {
      for (const storageKey of Object.keys(localStorage)) {
        if (!storageKey.startsWith(WORKOUT_OUTBOX_PREFIX)) continue;
        const op = lsGet(storageKey,null);
        if (!op || op.c !== 'sessions' || storageKey !== WORKOUT_OUTBOX_PREFIX + op.id) continue;
        this.pend['sessions/' + op.id] = op;
      }
    } catch {}
  },
  enq(c, id, data, options = {}){
    const key = c + '/' + (id || '');
    const pending = this.pend[key];
    const op = {c,id:id || null,data,v:++this.seq,mutationId:crypto.randomUUID(),tries:0,next:0,...options};
    if (c === 'sessions' && pending && (options.baseToken === undefined || pending.data?.saveToken === options.baseToken)) {
      op.baseToken = pending.baseToken ?? options.baseToken;
    }
    this.pend[key] = op;
    if (!this.saveOperation(op)) {
      delete op.mutationId;
      this.savePend();
    } else if (pending && !pending.mutationId) {
      this.savePend();
    }
    this.kick(key);
    updateSync();
  },
  savePend(){
    // Retain the legacy map for non-workout writes and any unsplit workout writes.
    return lsSet(PEND_KEY,Object.fromEntries(Object.entries(this.pend).filter(([,op]) => op.c !== 'sessions' || !op.mutationId)));
  },
  saveOperation(op){
    if (op.c !== 'sessions' || !op.mutationId) return this.savePend();
    if (lsSet(WORKOUT_OUTBOX_PREFIX + op.id,op)) return true;
    this.lastErr = {code:'local_storage',msg:'Workout queue could not be written to the device',at:Date.now(),key:'sessions/' + op.id};
    return false;
  },
  removeOperation(key, op){
    delete this.pend[key];
    const storageKey = WORKOUT_OUTBOX_PREFIX + op.id;
    if (op.c === 'sessions' && op.mutationId && lsGet(storageKey,null)?.mutationId === op.mutationId) {
      lsSet(storageKey,null);
    } else if (op.c !== 'sessions' || !op.mutationId) {
      this.savePend();
    }
  },
  kick(k){
    if (S.mode !== 'cloud' || !this.db) return;
    const p = this.pend[k]; if (!p || p.conflict || this.busy[k]) return;
    if (p.next > Date.now()) { this.arm(p.next - Date.now()); return; }
    this.busy[k] = p.v; let ref;
    try { ref = this.ref(p.c, p.id); } catch(e){ this.busy[k] = 0; Diag.log('ref ' + k, e); return; }
    withTimeout(p.data === null ? ref.delete(p.snapshot,p) : ref.set(p.data,p), 10000*TS).then(result => {
      this.busy[k] = 0; this.lastOk = Date.now(); this.lastErr = null;
      const receipt = p.c === 'sessions' && completions.get(p.id);
      if (receipt && p.data?.saveToken === receipt.workout.saveToken && result?.saveToken === receipt.workout.saveToken && !receipt.confirmed) {
        receipt.confirmed = true;
        persistCompletion(receipt);
      }
      const current = this.pend[k];
      if (current === p) this.removeOperation(k,p);
      else if (current?.baseToken === p.baseToken && p.data?.saveToken && result?.saveToken === p.data.saveToken) {
        current.baseToken = result.saveToken;
        this.saveOperation(current);
      }
      updateSync(); if (this.pend[k]) this.kick(k);
    }, e => {
      this.busy[k] = 0; this.lastErr = { code: (e && e.code) || 'error', msg: String((e && e.message) || e || ''), at: Date.now(), key: k }; Diag.log('write ' + k, e);
      const cur = this.pend[k]; if (!cur) { updateSync(); return; }
      const code = e && e.code;
      if (code === 'workout_conflict' && cur === p) {
        cur.conflict = true;
        const receipt = completions.get(p.id);
        if (receipt?.workout.saveToken === p.data?.saveToken && receipt) {
          receipt.conflict = true;
          persistCompletion(receipt);
        }
        this.saveOperation(cur);
        updateSync();
        scheduleRender();
        return;
      }
      if (code === 'invalid_argument' || code === 'transform_error') { if (!S.readonly) { S.readonly = true; toast('Այս դիտումից ամպում գրել հնարավոր չէ. տվյալները պահվում են այս սարքում'); } cur.next = Date.now() + 300000*TS; }
      else if (code === 'quota_exceeded') { toast('Տվյալների պահոցը լցված է. ջնջիր հին գրառումներ կամ արտահանիր դրանք'); cur.next = Date.now() + 600000*TS; }
      else if (['revoked','not_granted','capability_disabled','capability_removed'].includes(code)) { S.mode = 'local'; }
      else { cur.tries = (cur.tries||0) + 1; cur.next = Date.now() + 1000*TS*BACKOFF[Math.min(cur.tries-1, BACKOFF.length-1)]*(0.8 + Math.random()*0.4); }
      this.saveOperation(cur); updateSync(); if (S.mode === 'cloud') this.arm(cur.next - Date.now());
    });
  },
  arm(ms){ const at = Date.now() + Math.max(300, ms); if (this.timerAt > Date.now() && this.timerAt <= at) return; clearTimeout(this.timer); this.timerAt = at; this.timer = setTimeout(() => { this.timerAt = 0; this.flushAll(); }, at - Date.now()); },
  flushAll(force){ if (S.mode !== 'cloud') return; for (const k in this.pend) { if (force) this.pend[k].next = 0; this.kick(k); } },
  retry(){
    if (S.mode === 'local') { this.connect(); updateSync(); return; }
    if (S.mode !== 'cloud') return;
    if (this.failedReads.size) this.subscribe();
    this.flushAll(true);
    updateSync();
  },
  state(){
    const {message} = window.trainingLocale;
    const count = Object.keys(this.pend).length;
    const status = (kind,cls,label,suffix = '') => ({kind,cls,txt:message(label) + suffix,count});
    if (S.mode === 'loading' || this.connecting) return status('connecting','','sync.connecting');
    if (S.mode === 'local') return count ? status('device','local','sync.localPending',count) : status('device','local','sync.local');
    if (Object.values(this.pend).some(op => op.conflict)) return status('conflict','bad','sync.conflict');
    if (this.failedReads.size || navigator.onLine === false) return status('offline','bad','sync.offline',count ? ' · ' + count : '');
    if (count && Object.values(this.busy).some(Boolean)) return status('saving','busy','sync.saving');
    if (count) return status('pending','wait','sync.pending',count);
    if (!S.loaded.sessions) return status('connecting','busy','sync.connecting');
    return status('saved','ok','sync.saved');
  }
};
function updateSync(){
  const el = document.getElementById('sync');
  if (!el) return;
  const state = Store.state();
  el.className = 'sync ' + state.cls;
  const label = el.querySelector('span');
  if (label && label.textContent !== state.txt) label.textContent = state.txt;
  const panel = $('syncCurrent');
  if (panel) {
    const hadFocus = panel.contains(document.activeElement);
    morph(panel,syncCurrent(state));
    if (hadFocus && !panel.contains(document.activeElement)) panel.querySelector('.sync-summary').focus({preventScroll:true});
  }
  updateCompletionStatus();
}

