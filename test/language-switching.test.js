import test from 'node:test';
import assert from 'node:assert/strict';
import vm from 'node:vm';
import {readFileSync} from 'node:fs';
import worker from '../dist/server/index.js';

const read = name => readFileSync(new URL('../src/client/' + name + '.js', import.meta.url), 'utf8');
const html = await (await worker.fetch(new Request('https://test.local/'), {})).text();
const bundled = html.match(/<script id="locale-runtime">([\s\S]*?)<\/script>/)[1];
const fallback = await (await worker.fetch(new Request('https://test.local/locale.js'), {})).text();
const startup = [...html.split('</head>')[0].matchAll(/<script>([\s\S]*?)<\/script>/g)].map(match => match[1]);
const key = 'training.ui.language';

class Text {
  nodeType = 3;
  isConnected = true;
  constructor(value, parent) { this.nodeValue = value; this.parentElement = parent; }
}
class Element {
  nodeType = 1;
  isConnected = true;
  constructor(tag, attrs = {}, text = '', children = []) {
    this.tag = tag;
    this.attrs = {...attrs};
    this.children = [...(text ? [new Text(text, this)] : []), ...children];
    for (const child of this.children) child.parentElement = this;
  }
  getAttribute(name) { return this.attrs[name] ?? null; }
  hasAttribute(name) { return Object.hasOwn(this.attrs, name); }
  setAttribute(name, value) { this.attrs[name] = String(value); }
  get textContent() { return this.children.map(c => c.nodeType === 3 ? c.nodeValue : c.textContent).join(''); }
  set textContent(value) { this.children = [new Text(value, this)]; }
  closest(selector) {
    const matches = selector.split(',').some(s => {
      if (s === 'option:not([value])') return this.tag === 'option' && !this.hasAttribute('value');
      if (s === '[translate="no"]') return this.getAttribute('translate') === 'no';
      if (s === '[data-label]') return this.hasAttribute('data-label');
      return this.tag === s;
    });
    return matches ? this : this.parentElement?.closest(selector);
  }
  *descendants() {
    for (const child of this.children) {
      yield child;
      if (child.nodeType === 1) yield* child.descendants();
    }
  }
  querySelectorAll(selector) {
    return [...this.descendants()].filter(node => node.nodeType === 1 && node.hasAttribute(selector.slice(1,-1)));
  }
}

function fixture({saved = null, blocked = false, old = false} = {}) {
  const storage = new Map(saved === null ? [] : [[key,saved]]);
  const title = new Element('span',old ? {} : {'data-label':'title'},old ? 'Մարզման օրագիր' : '');
  const loading = new Element('span',{'data-label':'loading'});
  const accessible = new Element('button',{'data-aria-label':'settings'});
  const legacy = new Element('button',{'title':'Մարզման օրագիր'},'Մարզման օրագիր');
  const protectedNode = new Element('span',{translate:'no'},'Հայերեն');
  const notes = new Element('textarea',{},'Մարզման օրագիր');
  const shell = new Element('div',{},'',[title,loading,accessible]);
  const body = new Element('body',{},'',[shell,legacy,protectedNode,notes]);
  let observer;
  const document = {
    documentElement:{lang:old?'hy':'en'},body,
    querySelector:()=>shell,
    createTreeWalker(root) {
      const iterator = root.descendants();
      return {nextNode(){ const result=iterator.next(); this.currentNode=result.value; return !result.done; }};
    },
  };
  const context = vm.createContext({
    window:{},document,Node:{TEXT_NODE:3,ELEMENT_NODE:1},NodeFilter:{SHOW_TEXT:4,SHOW_ELEMENT:1},
    localStorage:{
      getItem(name){ if(blocked) throw Error('unavailable'); return storage.get(name) ?? null; },
      setItem(name,value){ if(blocked) throw Error('unavailable'); storage.set(name,value); },
    },
    MutationObserver:class { constructor(callback){observer=callback;} observe(){} },
  });
  if (!old) {
    for (const script of startup) vm.runInContext(script,context);
    vm.runInContext(read('shell'),context);
  }
  vm.runInContext(old ? fallback : bundled, context);
  return {context,document,storage,title,loading,accessible,legacy,protectedNode,notes,body,mutate:records=>observer(records),
    locale:context.window.trainingLocale};
}

test('deployed runtime is bundled with the HTML and the legacy endpoint matches it',()=>{
  assert.equal(bundled.trim(),fallback.trim());
  assert.doesNotMatch(html,/<script src="\/locale.js"/);
});

for (const saved of [null,'en','hy','invalid']) {
  test('repeated switches keep shell, translated text, attributes and persistence aligned: '+saved,()=>{
    const f=fixture({saved});
    assert.equal(f.document.documentElement.lang,saved==='hy'?'hy':'en');
    for (const language of ['hy','en','hy','en','en']) {
      assert.equal(f.locale.setLanguage(language),true);
      const hy=language==='hy', title=hy?'Մարզման օրագիր':'Training Log';
      assert.equal(f.document.documentElement.lang,language);
      assert.equal(f.document.title,title);
      assert.equal(f.title.textContent,title);
      assert.equal(f.loading.textContent,hy?'Բեռնվում է…':'Loading…');
      assert.equal(f.accessible.getAttribute('aria-label'),hy?'Կարգավորումներ':'Settings');
      assert.equal(f.legacy.textContent,title);
      assert.equal(f.legacy.getAttribute('title'),title);
      assert.equal(f.locale.message('settings.language'),hy?'Լեզու':'Language');
      assert.equal(f.storage.get(key),language);
      assert.equal(f.protectedNode.textContent,'Հայերեն');
      assert.equal(f.notes.textContent,'Մարզման օրագիր');
    }
    assert.equal(fixture({saved:f.storage.get(key)}).document.title,'Training Log');
    assert.equal(f.locale.setLanguage('invalid'),false);
    assert.equal(f.document.documentElement.lang,'en');
    assert.equal(f.storage.get(key),'en');
  });
}

test('older HTML without the startup controller or shell renderer can switch both ways',()=>{
  const f=fixture({saved:'hy',old:true});
  assert.equal(f.context.window.renderShell,undefined);
  assert.equal(f.document.title,'Մարզման օրագիր');
  assert.equal(f.locale.setLanguage('en'),true);
  assert.equal(f.title.textContent,'Training Log');
  assert.equal(f.locale.setLanguage('hy'),true);
  assert.equal(f.title.textContent,'Մարզման օրագիր');
});

test('blocked storage does not prevent switching in the current session',()=>{
  const f=fixture({blocked:true});
  assert.equal(f.document.title,'Training Log');
  assert.equal(f.locale.setLanguage('hy'),true);
  assert.equal(f.title.textContent,'Մարզման օրագիր');
  assert.equal(f.locale.setLanguage('en'),true);
  assert.equal(f.title.textContent,'Training Log');
  assert.equal(f.storage.size,0);
});

test('legacy content added or changed after startup translates and restores without touching user content',()=>{
  const f=fixture();
  const button=new Element('button',{placeholder:'Մարզման օրագիր'},'Մարզման օրագիր');
  button.parentElement=f.body;
  f.body.children.push(button);
  f.mutate([{type:'childList',target:f.body,addedNodes:[button]}]);
  assert.equal(button.textContent,'Training Log');
  assert.equal(button.getAttribute('placeholder'),'Training Log');
  button.children[0].nodeValue='Բեռնվում է';
  f.mutate([{type:'characterData',target:button.children[0]}]);
  assert.equal(button.textContent,'Loading');
  f.locale.setLanguage('hy');
  assert.equal(button.textContent,'Բեռնվում է');
  assert.equal(button.getAttribute('placeholder'),'Մարզման օրագիր');
  f.locale.setLanguage('en');
  assert.equal(button.textContent,'Loading');
});

test('settings action updates the selected radio-style button and retains focus',()=>{
  const f=fixture();
  const calls=[];
  Object.assign(f.context,{
    esc:String,workoutIcon:()=>'<svg></svg>',
    render:()=>calls.push('render'),
    settingsSheet:()=>vm.runInContext('languageSettings()',f.context),
    openSheet:markup=>calls.push(markup),
    $:()=>({querySelector:selector=>({focus:()=>calls.push(selector)})}),
  });
  const sheets=read('sheets'), actions=read('actions');
  vm.runInContext(sheets.slice(sheets.indexOf('function languageSettings'),sheets.indexOf('function translationTableSheet')),f.context);
  const action=vm.runInContext('({'+actions.slice(actions.indexOf('  setLanguage(button)'),actions.indexOf('  editIntake()'))+'}).setLanguage',f.context);
  for (const language of ['hy','en']) {
    action({dataset:{language}});
    assert.equal(calls.at(-3),'render');
    assert.match(calls.at(-2),new RegExp('data-language="'+language+'" aria-pressed="true"'));
    assert.equal(calls.at(-1),'[data-language="'+language+'"]');
  }
  const count=calls.length;
  action({dataset:{language:'invalid'}});
  assert.equal(calls.length,count);
});

// Run the actual scripts emitted by the Worker in the same VM realm, without
// injecting dictionary globals. Per-script syntax checks cannot detect broken
// dependencies between classic scripts.
test('built app locale exposes the real exercise and planner dependencies in both loading modes',()=>{
  const scripts = [...html.matchAll(/<script(?:\s[^>]*)?>([\s\S]*?)<\/script>/g)].map(([,source])=>source);
  const byContent = marker => {
    const script=scripts.find(source=>source.includes(marker));
    assert.ok(script,'Missing production script: '+marker);
    return script;
  };
  for (const old of [false,true]) {
    const f=fixture({old});
    const {context,document}=f;
    document.addEventListener=()=>{};
    context.$=()=>({addEventListener(){}});
    context.S={exercises:{}};
    vm.runInContext(byContent('const EX = '),context);
    vm.runInContext(byContent('const VER ='),context);
    // Load the complete deployed exercise library, not a stub.
    vm.runInContext(byContent('const EXERCISE_CATALOGUE ='),context);
    const names = vm.runInContext('({en:EXERCISE_NAMES.machine_press.en,hy:EXERCISE_NAMES.machine_press.hy,language:UI_MESSAGES["settings.language"].en})',context);
    assert.equal(names.en,'Machine Chest Press');
    assert.equal(names.language,'Language');
    assert.ok(names.hy);
    f.locale.setLanguage('en');
    assert.equal(vm.runInContext('exerciseDetailName("machine_press")',context),names.en);
    f.locale.setLanguage('hy');
    assert.equal(vm.runInContext('exerciseDetailName("machine_press")',context),names.hy);
    assert.equal(vm.runInContext('exerciseVisualId("Machine Chest Press")',context),'machine_press');
  }
});

test('catalog messages reject unknown identifiers and incomplete parameters',()=>{
  const {locale}=fixture({saved:'en'});
  assert.throws(()=>locale.message('summary.missing'),/Unknown localization key/);
  assert.throws(()=>locale.message('summary.duration',{minutes:63}),/Missing localization parameter/);
});

test('number formatting follows selection immediately, independently of device locale',()=>{
  const {locale}=fixture({saved:'en'});
  assert.equal(locale.number(80.67),'80.7');
  assert.equal(locale.number(12.6,{signed:true}),'+12.6');
  assert.equal(locale.number(-17,{digits:0,signed:true}),'−17');
  assert.equal(locale.number(15,{digits:2,fixed:true}),'15.00');
  assert.equal(locale.number(null),'—');
  locale.setLanguage('hy');
  assert.equal(locale.number(80.67),'80,7');
  assert.equal(locale.number(12.6,{signed:true}),'+12,6');
  locale.setLanguage('en');
  assert.equal(locale.number(80.67),'80.7');
});

for (const lang of ['en','hy']) {
  test('completion renderer is localized before insertion into the DOM: '+lang,()=>{
    const f=fixture({saved:lang});
    const {context,locale}=f;
    context.esc = value=>String(value).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
    context.completionStatus=()=>locale.message('settings.backupConfirmed');
    context.exerciseIdentity=id=>context.esc(locale.message('history.title.suggested')+' '+id);
    const render=vm.runInContext(read('workout-summary')+'\nrenderWorkoutSummary',context);
    const base={id:'test',title:locale.message('history.title.suggested'),date:'22.12',volume:8490,sets:21,minutes:63,estimate:52,week:3,completed:3,target:3,streak:1,volumeChange:-17};
    const withRecords=render({...base,records:[{ex:'leg_curl',now:80.67,pct:12.6},{ex:'lat_raise',prev:14,now:14.7,pct:4.8}]});
    assert.match(withRecords,lang==='en'?/21 sets · 63 min/:/21 սեթ · 63 ր/);
    assert.match(withRecords,lang==='en'?/80\.7/:/80,7/);
    assert.match(withRecords,lang==='en'?/More records/:/Մնացած ռեկորդները/);
    assert.match(withRecords,lang==='en'?/−17% vs previous matching workout/:/Նախորդ նույն մարզման համեմատ՝ −17%/);
    assert.match(withRecords,lang==='en'?/Week complete/:/Շաբաթը փակված է/);
    const noRecord=render({...base,records:[],sets:1,completed:2,streak:2,volumeChange:null});
    assert.match(noRecord,lang==='en'?/Workout complete/:/Մարզումն ավարտված է/);
    assert.match(noRecord,lang==='en'?/1 set · 63 min/:/1 սեթ · 63 ր/);
    assert.match(noRecord,lang==='en'?/1 workout left/:/Մնացել է 1 մարզում/);
    assert.match(noRecord,lang==='en'?/First workout of this type/:/Այս տեսակի առաջին մարզումն է/);
    const missingDuration=render({...base,records:[],minutes:null,estimate:0,completed:1});
    assert.match(missingDuration,lang==='en'?/2 workouts left/:/Մնացել է 2 մարզում/);
    assert.doesNotMatch(missingDuration,/63 min|63 ր|undefined|NaN/);
    for (const html of [withRecords,noRecord,missingDuration]) {
      assert.doesNotMatch(html,/\{[a-zA-Z]+\}/);
      if (lang==='en') assert.doesNotMatch(html,/[\u0530-\u058F]/u);
    }
  });
}
