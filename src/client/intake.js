const Intake = (()=>{
const groups=[["Նպատակ և մեկնարկ", [["goal", "Հիմնական նպատակը", ["Մկանային զանգված", "Մարմնի վերակազմում", "Ճարպի նվազեցում", "Ուժ", "Վերադարձ ընդմիջումից հետո"]], ["priorities", "Ո՞ր մկաններն ու արդյունքներն են առաջնային", "text"], ["duration", "Քանի՞ շաբաթ կամ մինչև ո՞ր օրը", "text"], ["breaks", "Արձակուրդներ և այլ ընդհատումներ", "text"], ["start", "Մեկնարկի օրը", "date"]]], ["Մարմնի տվյալներ", [["sex", "Սեռ", ["Տղամարդ", "Կին", "Չեմ ցանկանում նշել"]], ["age", "Տարիք", "text"], ["height", "Հասակ՝ սմ", "text"], ["weight", "Վերջին քաշը՝ կգ", "text"], ["weightWhen", "Ե՞րբ և ինչ պայմաններում է չափվել", "text"], ["waist", "Գոտկատեղ՝ սմ", "text"], ["fat", "Ճարպի տոկոս և չափման մեթոդ, եթե հայտնի է", "text"]]], ["Առողջություն", [["health", "Ախտորոշումներ, ցավեր և վնասվածքներ", "textarea"], ["limits", "Բժշկի սահմանափակումները՝ մարզում, սպիտակուց, սնունդ", "textarea"], ["meds", "Մարզման վրա ազդող դեղեր", "text"], ["kidney", "Եթե առնչվում է՝ երիկամների վերջին ցուցանիշներ և արյան ճնշում", "text"], ["eating", "Կալորիաների կամ քաշի հետևելը քեզ համար դժվարություններ առաջացնո՞ւմ է", ["Ոչ", "Այո", "Չեմ ցանկանում նշել"]]]], ["Փորձ և ժամանակացույց", [["experience", "Մարզման փորձ և վերջին կանոնավոր շրջանը", "text"], ["pause", "Ընդմիջման տևողությունը, եթե եղել է", "text"], ["loads", "Հիշվող աշխատանքային քաշեր՝ վարժություն, կգ, կրկնություններ", "textarea"], ["technique", "Ո՞ր շարժումների տեխնիկային չես վստահում", "text"], ["days", "Շաբաթական իրատեսական մարզումների քանակ", ["2", "3", "4", "5"]], ["minutes", "Մեկ մարզման ժամանակը՝ տաքացմամբ, րոպե", "text"], ["time", "Օրվա ո՞ր ժամին", "text"]]], ["Սարքավորում և նախընտրություններ", [["equipment", "Դահլիճում հասանելի սարքավորումներ և հանտելների միջակայք", "textarea"], ["crowded", "Դահլիճը քո ժամին", ["Հանգիստ է", "Միջին մարդաշատ է", "Շատ մարդաշատ է"]], ["liked", "Սիրած վարժություններ", "text"], ["disliked", "Չսիրած կամ անհարմար վարժություններ", "text"], ["sets", "Սեթերի նախընտրությունը", ["Դասական սեթեր", "Սուպերսեթներ", "Սուպերսեթներ և drop-սեթեր", "Առաջարկիր ըստ պայմանների"]]]], ["Սնունդ և չափումներ", [["tracking", "Սննդին հետևելու եղանակ", ["Ձեռքի չափաբաժիններ", "Գրամներ և կալորիաներ", "Միայն քաշի միտում", "Առանց թվային թիրախների"]], ["diet", "Սննդային սահմանափակումներ, ալերգիաներ, չսիրած մթերքներ", "textarea"], ["cooking", "Ո՞վ է պատրաստում սնունդը", "text"], ["weighing", "Որտե՞ղ, երբ և շաբաթը քանի՞ անգամ կարող ես կշռվել", "text"], ["measures", "Ունե՞ս չափերիզ, InBody կամ DEXA-ի հասանելիություն", "text"], ["supplements", "Հիմա ընդունվող հավելումները", "text"]]]];
const dialog=document.getElementById('intake'),content=document.getElementById('intakeContent'),status=document.getElementById('intakeStatus'),form=document.getElementById('intakeForm');
const blankProfile = () => ({version:1,answers:{},step:0,complete:false});
let profile = blankProfile(), path, key, pendingProfile, busy = false;
const escape=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
function cache(){
  profile.updatedAt = new Date().toISOString();
  try {
    localStorage.setItem(key,JSON.stringify(profile));
    return true;
  } catch {
    status.textContent = 'Այս սարքում պահելը հասանելի չէ։ Պահպանիր ամպում մինչև փակելը։';
    return false;
  }
}
function capture(){
  for (const el of form.querySelectorAll('[data-answer]')) profile.answers[el.dataset.answer] = el.value;
  return cache();
}
function applyIntake(value){
  profile = {
    ...value, answers:value.answers || {},
    step:Math.min(groups.length,Math.max(0,Math.trunc(Number(value.step)) || 0)),
  };
  profileStatus = 'ready';
  applyProfile(profile);
}
function isProfile(value){
  return !!value && typeof value.complete === 'boolean'
    && (!value.answers || (typeof value.answers === 'object' && !Array.isArray(value.answers)));
}
function paint(){const step=profile.step;const review=step>=groups.length;document.getElementById('intakeBack').hidden=step===0;document.getElementById('intakeNext').textContent=review?'Ավարտել և պահել':'Պահել և շարունակել';status.textContent='';
if(review){content.innerHTML='<h2 id="intakeTitle">Ստուգիր պատասխաններդ</h2><p class="lede">Պատասխանները պահվում են քո անձնական հավելվածում։ Պահելուց հետո հավելվածը կթարմացնի ծրագիրը։</p>'+groups.map(([title,fields],i)=>'<details><summary>'+escape(title)+'</summary><dl>'+fields.map(([id,label,type])=>'<dt>'+escape(label)+'</dt><dd>'+(Array.isArray(type) || !profile.answers[id] ? escape(profile.answers[id]||'Չի նշվել') : '<span translate="no">'+escape(profile.answers[id])+'</span>')+'</dd>').join('')+'</dl><button type="button" class="btn quiet" data-step="'+i+'">Խմբագրել</button></details>').join('');}
else{const [title,fields]=groups[step];content.innerHTML='<p class="eyebrow">Քայլ '+(step+1)+' / '+groups.length+'</p><progress value="'+(step+1)+'" max="'+groups.length+'"></progress><h2 id="intakeTitle">'+escape(title)+'</h2><p class="lede">Անհայտի դեպքում գրիր «չգիտեմ» կամ թող դատարկ։ Թվեր մի՛ գուշակիր։</p>'+fields.map(([id,label,type])=>{const value=profile.answers[id]||'';let field;if(Array.isArray(type))field='<select data-answer="'+id+'"><option value="">Ընտրիր</option>'+[...type,'Չգիտեմ'].map(v=>'<option value="'+escape(v)+'"'+(v===value?' selected':'')+'>'+escape(v)+'</option>').join('')+'</select>';else if(type==='textarea')field='<textarea data-answer="'+id+'" maxlength="4000">'+escape(value)+'</textarea>';else if(type==='date')field=dateField('intake-'+id,value,{answer:id});else field='<input data-answer="'+id+'" type="'+type+'" maxlength="1000" value="'+escape(value)+'">';return '<label>'+escape(label)+field+'</label>';}).join('');}content.scrollTop=0;if(dialog.open)focusStep();}
function focusStep(){
  const heading = content.querySelector('h2');
  heading.tabIndex = -1;
  heading.focus({preventScroll:true});
}
function openIntake(){
  paint();
  if (dialog.open) return;
  const heading = content.querySelector('h2');
  heading.tabIndex = -1;
  heading.autofocus = true;
  dialog.showModal();
}
async function save(complete = profile.complete){
  capture();
  status.textContent = 'Պահվում է…';
  try {
    await storageRequest(path,'PUT',{...profile,complete});
    profile.complete = complete;
    lsSet(key,profile);
    status.textContent = 'Ամպում պահպանված է ✓';
    return true;
  } catch {
    status.textContent = 'Ամպում չի պահպանվել։ Պատասխաններն այս սարքում են. փորձիր կրկին։';
    return false;
  }
}
function lock(value){busy=value;form.querySelectorAll('.intake-actions button').forEach(b=>b.disabled=value);}
form.addEventListener('input',()=>{
  if (profileStatus !== 'ready' || !capture()) return;
  const notice = 'Սևագիրը պահված է այս սարքում';
  if (status.textContent !== notice) status.textContent = notice;
});
form.addEventListener('submit',async event => {
  event.preventDefault();
  if (busy || profileStatus !== 'ready') return;
  lock(true);
  const finishing = profile.step >= groups.length;
  if (await save(finishing || profile.complete)) {
    if (finishing) { applyIntake(profile); dialog.close(); }
    else { profile.step++; cache(); paint(); }
  }
  lock(false);
});
document.getElementById('intakeBack').onclick=()=>{capture();profile.step=Math.max(0,profile.step-1);cache();paint();};
document.getElementById('intakeLater').onclick=async()=>{if(busy)return;lock(true);if(await save()){applyIntake(profile);dialog.close();}lock(false);};
content.addEventListener('click',e=>{const b=e.target.closest('[data-step]');if(b){profile.step=Number(b.dataset.step);cache();paint();}});
dialog.addEventListener('cancel',e=>{e.preventDefault();if(!busy)document.getElementById('intakeLater').click();});
async function readProfile(){
  try {
    const user = await window.trainingPlatform.use('user');
    const uid = await user.id();
    path = 'data/users/' + uid + '/profile';
    key = 'training.intake.v1.' + uid;
    const cached = lsGet(key,null);
    if (isProfile(cached) && cached.complete && profileStatus !== 'ready') applyIntake(cached);
    const remote = await storageRequest(path);
    if (remote !== null && !isProfile(remote)) throw new Error('Invalid profile response');
    if (dialog.open) return;
    const local = lsGet(key,null);
    const selected = isProfile(local) && (!remote || (local.updatedAt || '') > (remote.updatedAt || ''))
      ? local : remote;
    if (selected) lsSet(key,selected);
    if (profileStatus !== 'ready' || JSON.stringify(selected) !== JSON.stringify(profile)) {
      applyIntake(selected || blankProfile());
    }
  } catch (error) {
    Diag.log('profile load',error);
    if (profileStatus !== 'ready') {
      profileStatus = 'unavailable';
      scheduleRender();
    }
  }
}
function load(){
  pendingProfile ??= readProfile().finally(() => { pendingProfile = null; });
  return pendingProfile;
}
async function open(){
  if (profileStatus !== 'ready') await load();
  if (profileStatus === 'ready') openIntake();
  else toast(window.trainingLocale.message('profile.unavailable'));
}
window.addEventListener('online',() => { if (profileStatus === 'unavailable') load(); });
load();
return {open,load};
})();
