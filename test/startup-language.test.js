import test from 'node:test';
import assert from 'node:assert/strict';
import vm from 'node:vm';
import worker from '../dist/server/index.js';

const html = await (await worker.fetch(new Request('https://test.local/'), {})).text();
const initial = html.split('<script id="locale-runtime">')[0];
const scripts = [...initial.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(match => match[1]);

test('startup markup has no visible Armenian fallback', () => {
  assert.match(initial, /<title>Training Log<\/title>/);
  assert.doesNotMatch(initial.split('<body>')[1].split('<dialog')[0].replace(/<script>[\s\S]*?<\/script>/g,''), /[Ա-Ֆա-և]/);
});

for (const saved of [null, 'en', 'hy', 'invalid', 'blocked']) {
  test('first paint before locale download with preference ' + saved, () => {
    const nodes = [...initial.matchAll(/data-label="(\w+)"/g)].map(([,key]) => ({
      key, getAttribute:()=>key, removeAttribute(){},
    }));
    const shell = {querySelectorAll:selector=>selector==='[data-label]' ? nodes : []};
    const document = {documentElement:{},querySelector:()=>shell};
    const localStorage = {getItem(){
      if (saved === 'blocked') throw new Error('Storage unavailable');
      return saved;
    }};
    const context = vm.createContext({document,window:{},localStorage});
    for (const script of scripts) vm.runInContext(script,context);
    const hy = saved === 'hy';
    assert.equal(document.documentElement.lang,hy?'hy':'en');
    assert.equal(document.title,hy?'Մարզման օրագիր':'Training Log');
    assert.deepEqual(nodes.map(node=>node.textContent),hy
      ? [document.title,'Բեռնվում է…','կապ…','Բեռնվում է…','Այսօր','Մարզում','Առաջընթաց','Սնունդ','Ծրագիր']
      : [document.title,'Loading…','Connecting…','Loading…','Today','Workout','Progress','Nutrition','Program']);
  });
}
