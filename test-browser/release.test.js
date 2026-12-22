import assert from 'node:assert/strict';
import {createRequire} from 'node:module';
import {createServer} from 'node:http';
import {once} from 'node:events';
import test from 'node:test';
import app from '../dist/server/index.js';
import {createMemoryBucket} from '../scripts/memory-bucket.mjs';

const require = createRequire(import.meta.url);
const playwright = require(process.env.PLAYWRIGHT_MODULE_PATH || 'playwright');
const browserName = process.env.PLAYWRIGHT_BROWSER || 'chromium';
assert.ok(['chromium','webkit'].includes(browserName),'Unsupported release-test browser: '+browserName);
const user = 'release-test';
const root = 'data/users/' + user + '/';
const date = new Date().toISOString().slice(0,10);
const profile = {version:1,complete:true,step:6,updatedAt:date+'T00:00:00Z',
  answers:{start:date,days:'3',minutes:'60',equipment:'gym',goal:'Muscle mass',weight:'68'}};
const archivedSettings = {nutritionTargets:{kcal:2200,proteinG:100},nutritionChanges:[{date,targets:{kcal:2200}}],nutritionDisplay:'grams',events:[{date,type:'travel'}],programReview:{start:date,date,choice:'continue',note:'preserve archived review'}};
const past = {id:'saved-session',date,status:'done',saveToken:'existing-save',
  exercises:[{ex:'machine_press',sets:[{w:'20',r:'8',done:true}]}]};

async function withApp(savedLanguage, callback) {
  const browser = await playwright[browserName].launch({
    ...(browserName === 'chromium' && process.env.CHROMIUM_EXECUTABLE ? {executablePath:process.env.CHROMIUM_EXECUTABLE} : {}),
  });
  const bucket = createMemoryBucket();
  const errors=[];
  const server=createServer(async(incoming,outgoing)=>{
    try {
      const chunks=[];
      for await(const chunk of incoming) chunks.push(chunk);
      const method=incoming.method;
      const response=await app.fetch(new Request('http://localhost'+incoming.url,{
        method,headers:{...incoming.headers,'oai-authenticated-user-id':user},
        ...(['GET','HEAD'].includes(method)?{}:{body:Buffer.concat(chunks)}),
      }),{BUCKET:bucket});
      outgoing.writeHead(response.status,Object.fromEntries(response.headers));
      outgoing.end(Buffer.from(await response.arrayBuffer()));
    } catch(error) {
      errors.push(String(error));
      outgoing.writeHead(500);
      outgoing.end('Test worker error');
    }
  });
  server.listen(0,'127.0.0.1');
  await once(server,'listening');
  const origin='http://127.0.0.1:'+server.address().port;
  try {
    await bucket.put(root+'profile',JSON.stringify(profile));
    await bucket.put(root+'settings',JSON.stringify(archivedSettings));
    await bucket.put(root+'log/weights/'+date,JSON.stringify({date,kg:68}));
    await bucket.put(root+'log/sessions/'+past.id,JSON.stringify(past));
    const context = await browser.newContext({viewport:{width:390,height:844},isMobile:true,hasTouch:true,timezoneId:'UTC'});
    if (savedLanguage) await context.addInitScript(lang=>{
      if (!localStorage.getItem('training.ui.language')) localStorage.setItem('training.ui.language',lang);
    },savedLanguage);
    await context.route('**/*',route=>route.request().url().startsWith(origin+'/')
      ? route.continue() : route.fulfill({status:204}));
    const page=await context.newPage();
    page.setDefaultTimeout(8000);
    page.on('pageerror',e=>errors.push(e.message));
    page.on('console',message=>{if(message.type()==='error' && message.location().url.startsWith(origin)) errors.push(message.text());});
    const ready=async()=>{
      await page.locator('#main .today-page').waitFor();
      await page.locator('#main [data-act="adaptiveOpen"]').waitFor();
      assert.equal(await page.locator('#main .crash').count(),0,errors.join('\n'));
      assert.deepEqual(errors,[]);
    };
    await page.goto(origin+'/');
    await ready();
    await callback({page,ready,bucket,errors});
    assert.deepEqual(errors,[]);
    assert.deepEqual(await (await bucket.get(root+'log/sessions/'+past.id)).json(),past);
    const settings=await (await bucket.get(root+'settings')).json();
    for (const [key,value] of Object.entries(archivedSettings)) assert.deepEqual(settings[key],value,'Preserve archived settings: '+key);
  } finally { await browser.close(); await new Promise(resolve=>server.close(resolve)); }
}

for (const initial of ['en','hy']) {
  test('built worker: returning user can navigate, switch language, reload and start a workout ('+initial+')', {timeout:90000}, async()=>{
    await withApp(initial,async({page,ready,bucket,errors})=>{
      const assertLanguage=async lang=>{
        assert.equal(await page.locator('html').getAttribute('lang'),lang);
        assert.equal(await page.title(),lang==='en'?'Training Log':'Մարզման օրագիր');
        assert.equal(await page.locator('.brand .t').innerText(),lang==='en'?'Training Log':'Մարզման օրագիր');
      };
      await assertLanguage(initial);
      assert.deepEqual(await page.locator('.tab').evaluateAll(tabs=>tabs.map(tab=>tab.dataset.tab)),['today','workout','progress','library']);
      assert.equal(await page.locator('#main [data-k="today-nutrition"], [data-tab="food"]').count(),0);
      await page.locator('#main [data-k="today-weight"]').waitFor();
      // Old deep links must not open a blank or obsolete page, even on cold reload.
      await page.evaluate(()=>{location.hash='#food/targets';});
      await page.waitForURL('**/#progress/weight');
      await page.reload();
      await page.locator('#main [data-k="view-progress/weight"]').waitFor();
      await page.locator('#weigh-in-history-entries').waitFor();
      for (const pane of ['strength','measurements','weight']) {
        await page.locator('#main [data-act="pane"][data-pane="'+pane+'"]').click();
        await page.locator('#main [data-k="view-progress/'+pane+'"]').waitFor();
      }
      for (const tab of ['workout','progress','library','today']) {
        await page.locator('.tab[data-tab="'+tab+'"]').click();
        await page.locator('.tab[data-tab="'+tab+'"][aria-current="page"]').waitFor();
        await page.locator('#main [data-k^="view-'+tab+'/"]').waitFor();
        if(tab==='workout'){
          await page.locator('#main [data-act="pane"][data-pane="history"]').click();
          await page.locator('#main [data-act="openSession"][data-id="'+past.id+'"]').waitFor();
        }
        if(tab==='library'){
          assert.deepEqual(await page.locator('#main .section-nav button').evaluateAll(items=>items.map(item=>item.dataset.pane)),['exercises','routines']);
          await page.locator('#libraryResults [data-act="exerciseHistory"]').first().waitFor();
          await page.locator('#librarySearch').fill('machine press');
          await page.locator('#libraryResults [data-act="exerciseHistory"]').first().waitFor();
          // The mobile app intentionally hides navigation while a text field is focused.
          await page.locator('#main h2').first().click();
          await page.locator('.tab[data-tab="today"]').waitFor();
        }
        assert.equal(await page.locator('#main .crash').count(),0,errors.join('\n'));
        assert.deepEqual(errors,[]);
      }
      await page.locator('[data-act="openSettings"]').click();
      await page.locator('[data-act="settingsPage"][data-page="language"]').click();
      for (const lang of [initial==='en'?'hy':'en',initial]) {
        await page.locator('[data-act="setLanguage"][data-language="'+lang+'"]').click();
        await page.locator('[data-language="'+lang+'"][aria-pressed="true"]').waitFor();
        await assertLanguage(lang);
        assert.equal(await page.evaluate(()=>localStorage.getItem('training.ui.language')),lang);
      }
      await page.locator('#sheetIn [data-act="closeSheet"]').click();
      await page.reload();
      await ready();
      await assertLanguage(initial);
      await page.locator('#main [data-act="adaptiveOpen"]').click();
      await page.locator('#adaptive-preview li').first().waitFor();
      await page.locator('#sheetIn [data-act="adaptiveBegin"]').click();
      await page.locator('#main .excard').first().waitFor();
      const card=page.locator('#main .excard').filter({has:page.locator('input[data-f="w"]')}).first();
      // iOS Safari zooms when focusing a field with a computed font below
      // 16px. Playwright does not emulate the native keyboard's automatic zoom,
      // so assert its trigger is absent on the actual rendered controls.
      const fields=card.locator('.set.with-previous :is(input,select):visible');
      assert.ok(await fields.count()>=3,'Expected weight, reps and RIR fields');
      for (const field of await fields.all()) {
        assert.ok(await field.evaluate(el=>parseFloat(getComputedStyle(el).fontSize))>=16,
          'Set inputs and selects must remain at least 16px to prevent iOS focus zoom');
      }
      const viewport=await page.locator('meta[name="viewport"]').getAttribute('content');
      assert.doesNotMatch(viewport, /user-scalable\s*=\s*no|maximum-scale\s*=\s*1(?:\.0+)?(?:,|$)/i,
        'Pinch zoom must remain available for accessibility');
      for (const [key,value] of [['w','5'],['r','8']]) {
        const field=card.locator('input[data-f="'+key+'"]').first();
        await field.click();
        assert.ok(await field.evaluate(el=>document.activeElement===el && parseFloat(getComputedStyle(el).fontSize)>=16),
          'Focused numeric field must retain its minimum font size');
        await field.fill(value);
      }
      await card.locator('[data-act="setDone"]').first().click();
      await card.locator('[data-act="setDone"][aria-pressed="true"]').first().waitFor();
      await page.reload();
      await page.locator('#main .excard [data-act="setDone"][aria-pressed="true"]').first().waitFor();
      await page.locator('#main [data-act="finish"]').first().click();
      await page.locator('#sheetIn [data-act="finishOk"]').click();
      const summary=page.locator('#sheetIn .workout-summary');
      await summary.locator('.poster').waitFor();
      const bar=await summary.locator('.bar').innerText();
      assert.match(bar,initial==='en'?/1 set(?: · \d+ min)?/:/1 սեթ/);
      const summaryText=await page.locator('#sheetIn').innerText();
      assert.doesNotMatch(summaryText,/\{[a-zA-Z]+\}/);
      if(initial==='en') assert.doesNotMatch(summaryText,/[\u0530-\u058F]/u,
        'English completion sheet must contain no Armenian UI text');
      else assert.match(await summary.locator('.pz').textContent(),/^(Մարզումն ավարտված է|Նոր ռեկորդ)$/);
      // Assert the finished workout reached the actual Worker storage, not merely the UI.
      let completed;
      const deadline = Date.now()+10000;
      while (!completed && Date.now()<deadline) {
        const result=await bucket.list({prefix:root+'log/sessions/'});
        for (const object of result.objects) {
          if (object.key.endsWith('/'+past.id)) continue;
          const record=await (await bucket.get(object.key)).json();
          if (record.status==='done') completed=record;
        }
        if (!completed) await new Promise(resolve=>setTimeout(resolve,100));
      }
      assert.ok(completed,'Completed workout was not persisted');
      assert.ok(completed.exercises.some(e=>e.sets.some(s=>s.done && Number(s.w)===5 && Number(s.r)===8)));
      await page.reload();
      await page.locator('#main [data-act="pane"][data-pane="history"]').click();
      await page.locator('#main [data-act="openSession"][data-id="'+completed.id+'"]').waitFor();
      await page.locator('#main [data-act="openSession"][data-id="'+past.id+'"]').waitFor();
      await page.evaluate(()=>{location.hash='#program/routines';});
      await page.waitForURL('**/#library/routines');
      await page.reload();
      const routine = page.locator('#main .routine-detail').first();
      await routine.locator(':scope > summary').click();
      await routine.locator('[data-act="startDay"]').click();
      await page.locator('#sheetIn [data-act="startDayOk"]').click();
      await page.locator('#main .excard').first().waitFor();
      const draftId = await page.evaluate(()=>JSON.parse(localStorage.getItem('w26.draft.v1')).id);
      await page.locator('.tab[data-tab="library"]').click();
      await page.locator('#main [data-pane="routines"]').click();
      await page.locator('#main .routine-detail').last().locator(':scope > summary').click();
      const resume = page.locator('#main .routine-detail').last().locator('[data-act="startDay"]');
      assert.match(await resume.innerText(),initial==='en'?/Resume current workout/:/Շարունակել ընթացիկ մարզումը/);
      await resume.click();
      await page.locator('#main .excard').first().waitFor();
      assert.equal(await page.locator('#sheetIn [data-act="startDayOk"]').count(),0);
      assert.equal(await page.evaluate(()=>JSON.parse(localStorage.getItem('w26.draft.v1')).id),draftId);
      assert.ok(await bucket.get(root+'log/sessions/'+completed.id));
      assert.ok(await bucket.get(root+'log/sessions/'+past.id));
      assert.deepEqual(errors,[]);
    });
  });
}
