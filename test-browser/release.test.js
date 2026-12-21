import assert from 'node:assert/strict';
import {createRequire} from 'node:module';
import test from 'node:test';
import app from '../dist/server/index.js';
import {createMemoryBucket} from '../scripts/memory-bucket.mjs';

const require = createRequire(import.meta.url);
const {chromium} = require(process.env.PLAYWRIGHT_MODULE_PATH || 'playwright');
const origin = 'https://training-log.test';
const user = 'release-test';
const root = 'data/users/' + user + '/';
const date = new Date().toISOString().slice(0,10);
const profile = {version:1,complete:true,step:6,updatedAt:date+'T00:00:00Z',
  answers:{start:date,days:'3',minutes:'60',equipment:'gym',goal:'Muscle mass',weight:'68'}};
const past = {id:'saved-session',date,status:'done',saveToken:'existing-save',
  exercises:[{ex:'machine_press',sets:[{w:'20',r:'8',done:true}]}]};

async function withApp(savedLanguage, callback) {
  const browser = await chromium.launch({
    ...(process.env.CHROMIUM_EXECUTABLE ? {executablePath:process.env.CHROMIUM_EXECUTABLE} : {}),
  });
  try {
    const bucket = createMemoryBucket();
    await bucket.put(root+'profile',JSON.stringify(profile));
    await bucket.put(root+'log/sessions/'+past.id,JSON.stringify(past));
    const context = await browser.newContext({viewport:{width:390,height:844},isMobile:true,hasTouch:true});
    if (savedLanguage) await context.addInitScript(lang=>{
      if (!localStorage.getItem('training.ui.language')) localStorage.setItem('training.ui.language',lang);
    },savedLanguage);
    await context.route('**/*',async route=>{
      const incoming=route.request();
      if (!incoming.url().startsWith(origin+'/')) return route.abort();
      const headers={...incoming.headers(),'oai-authenticated-user-id':user};
      const response=await app.fetch(new Request(incoming.url(),{method:incoming.method(),headers,
        ...(incoming.postDataBuffer() ? {body:incoming.postDataBuffer()} : {})}),{BUCKET:bucket});
      await route.fulfill({status:response.status,headers:Object.fromEntries(response.headers),
        body:Buffer.from(await response.arrayBuffer())});
    });
    const page=await context.newPage();
    page.setDefaultTimeout(8000);
    const errors=[];
    page.on('pageerror',e=>errors.push(e.message));
    page.on('console',message=>{if(message.type()==='error' && !message.text().includes('net::ERR_FAILED')) errors.push(message.text());});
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
  } finally { await browser.close(); }
}

for (const initial of ['en','hy']) {
  test('built worker: returning user can navigate, switch language, reload and start a workout ('+initial+')', {timeout:60000}, async()=>{
    await withApp(initial,async({page,ready,errors})=>{
      const assertLanguage=async lang=>{
        assert.equal(await page.locator('html').getAttribute('lang'),lang);
        assert.equal(await page.title(),lang==='en'?'Training Log':'Մարզման օրագիր');
        assert.equal(await page.locator('.brand .t').innerText(),lang==='en'?'Training Log':'Մարզման օրագիր');
      };
      await assertLanguage(initial);
      for (const tab of ['workout','progress','food','program','today']) {
        await page.locator('.tab[data-tab="'+tab+'"]').click();
        await page.locator('.tab[data-tab="'+tab+'"][aria-current="page"]').waitFor();
        await page.locator('#main [data-k^="view-'+tab+'/"]').waitFor();
        if(tab==='program'){
          await page.locator('#main [data-act="pane"][data-pane="library"]').click();
          await page.locator('#libraryResults [data-act="exerciseHistory"]').first().waitFor();
          await page.locator('#librarySearch').fill('machine press');
          await page.locator('#libraryResults [data-act="exerciseHistory"]').first().waitFor();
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
      await card.locator('input[data-f="w"]').first().fill('5');
      await card.locator('input[data-f="r"]').first().fill('8');
      await card.locator('[data-act="setDone"]').first().click();
      await card.locator('[data-act="setDone"][aria-pressed="true"]').first().waitFor();
      assert.deepEqual(errors,[]);
    });
  });
}
