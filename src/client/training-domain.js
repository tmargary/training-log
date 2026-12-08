/* ============================================================================================
   ԿԱՂԱՊԱՐ (template v6). Կարդա ուղեկցող հրամանը (hraman.md), մինչև որևէ բան փոխելը։
   ՓՈԽՎՈՒՄ Է (ստացողի տվյալներով).
     CONFIG-1  PLAN        փուլերը, deload-ները, չափումների շաբաթները
     CONFIG-2  DEFAULTS    մեկնարկի օր, պահպանման կկալ (M), հղման քաշ, հասակ
     EX / ALTS / LAYOUTS / MAIN_LIFTS   վարժություններ, փոխարինողներ, օրերի կառուցվածք (sl(...) + groups)
     PH, CONFIG-ALERTS, CONFIG-TEXT,    բոլոր բացատրական տեքստերը
     targetFor / portions / rxFor   կալորիայի, սպիտակուցի և վերաադապտացիայի կանոնները, եթե նպատակն այլ է
   ՉԻ ՓՈԽՎՈՒՄ (շարժիչ, անցել է 29 ավտոմատ թեստ).
     Store, Diag, morph/morphChildren/morphNode, render, scheduleRender, pointer/keyboard guards,
     dock (dockHtml, renderDock, renderTimer), tickSet/afterTick/markSet, orderOf/nextSet/nextAfter,
     trendWindow/trendCheck/regress/evaluate, saveDraft, finishSession
   ============================================================================================ */

/*LOGIC-START*/
'use strict';
const DAY_MS = 864e5;
/*CONFIG-1*/ const PLAN = { weeks: 26, deloads: [8, 12, 18, 24], inbody: [1, 4, 7, 10, 16, 20, 23, 26], decision: 17, cutStarts: [4, 13],
  // phases by week (inclusive). p is one of: base | cutA | brk | cutB | ret | gain. Weeks after the last row use `after`.
  phases: [ {from:1,to:3,p:'base'}, {from:4,to:10,p:'cutA'}, {from:11,to:12,p:'brk'}, {from:13,to:23,p:'cutB'}, {from:24,to:26,p:'ret'} ], after: 'gain' };
// Precision Nutrition hand-portion coefficients for men (per portion, incl. cross-macros)
const PN = { palm:{k:145,p:24,c:2,f:4.5}, cup:{k:120,p:3,c:25,f:1}, thumb:{k:100,p:2,c:2,f:9}, fist:{k:25,p:1.5,c:4,f:0} };
const KCAL_PER_KGWK = 1100; // 7700 kcal/kg ÷ 7 days
/*CONFIG-2*/ const DEFAULTS = { startDate:'2027-01-04', M:2400, Wref:75, heightCm:175, bedtime:'23:00', decision:null, adjustments:[], swaps:{}, inc:{}, manualDeloads:[], nextDay:'A', beep:true, calibrated:false, layout:'full', bar:{}, grouping:true, events:[] };
const VER = '7.0';

const EX = {
  plank:{en:'Plank',hy:'Պլանկ',ru:'',inc:0,unit:'s',range:[30,45],noE1:true},
  side_plank:{en:'Side Plank',hy:'Կողային պլանկ',ru:'',inc:0,unit:'s',range:[20,40],ps:true,noE1:true},
  squat:{en:'Back Squat',ru:'Приседания со штангой',hy:'Ձողով նստվածք',inc:2.5,note:'Կրունկի տակ 2–3 սմ սալիկ, եթե կոճը սահմանափակում է իրանի ուղղաձիգությունը։ Սա լծակի հարմարեցում է, ոչ հարթաթաթության «շտկում»։'},
  rdl:{en:'Romanian Deadlift',ru:'Румынская тяга',hy:'Ռումինական մեռյալ քաշ',inc:2.5,note:'Ազդրի հետևը պիտի ձգվի, ոչ թե մեջքը։ Ձողը սահում է ազդրերի երկայնքով։'},
  leg_press:{en:'Leg Press',ru:'Жим ногами',hy:'Ոտքերով մամլում',inc:5,note:'Եթե մեքենան զբաղված է՝ Bulgarian Split Squat (փոխարինողների ցանկում)։'},
  leg_curl:{en:'Seated Leg Curl',ru:'Сгибание ног сидя',hy:'Ոտքերի ծալում նստած',inc:2.5},
  calf:{en:'Standing Calf Raise',ru:'Подъём на носки стоя',hy:'Կանգնած՝ թաթերի վրա բարձրացում',inc:5,note:'Վերին կետում 1 վրկ պահում։'},
  pallof:{en:'Pallof Press (cable)',ru:'Жим Паллофа на блоке',hy:'Պալոֆի մամլում բլոկով',inc:2.5,unit:'side',note:'Հակապտտական կորիզ. իրանը չպիտի պտտվի դեպի բլոկը։ Կրկնությունները՝ մեկ կողմի։'},
  carry:{en:'Suitcase Carry',ru:'Прогулка фермера одной рукой',hy:'Մեկ ձեռքով ծանրության տեղափոխում',inc:2,unit:'m',noE1:true,note:'Մեկ ձեռքով, 30–40 մ, ապա մյուս ձեռքը։ Քաշը՝ մեկ ձեռքի, «կրկն.» սյունակում՝ մետր։'},
  incline_db:{en:'Incline Dumbbell Press',ru:'Жим гантелей на наклонной скамье',hy:'Թեք նստարանին հանտելներով մամլում',inc:2,note:'Թեքություն՝ 30°։ Քաշը՝ մեկ հանտելի։'},
  cs_row:{en:'Chest-Supported Row',ru:'Тяга с упором в грудь',hy:'Կրծքով հենված թիավարում',inc:2.5,note:'Կրծքի հենարանը հանում է գոտկային բեռը. քո դեպքում գերադասելի է կռացած թիավարումից։'},
  db_ohp:{en:'Seated Dumbbell Shoulder Press',ru:'Жим гантелей сидя',hy:'Նստած՝ հանտելներով մամլում վերև',inc:2},
  lat_pd:{en:'Wide-Grip Lat Pulldown',ru:'Тяга верхнего блока широким хватом',hy:'Վերին բլոկի ձգում լայն բռնվածքով',inc:2.5},
  lat_raise:{en:'Cable Lateral Raise',ru:'Махи в стороны на блоке',hy:'Կողային բարձրացում բլոկով',inc:2.5,note:'Եթե բլոկի քայլը մեծ է, նախ հասիր 15+ կրկնության, հետո ավելացրու։'},
  cable_fly:{en:'Cable Fly',ru:'Сведение рук в кроссовере',hy:'Ձեռքերի մոտեցում կրոսովերում',inc:2.5},
  face_pull:{en:'Face Pull',ru:'Тяга к лицу',hy:'Ձգում դեպի դեմք',inc:2.5,note:'Հետին դելտա և թիակի կայունացուցիչներ։ Չի «ուղղում» կեցվածքը, պարզապես ուժեղացնում է թերմարզված հատվածը։'},
  pushdown:{en:'Triceps Pushdown',ru:'Разгибание рук на блоке',hy:'Ձեռքերի ուղղում բլոկով',inc:2.5},
  trap_dl:{en:'Trap-Bar Deadlift',ru:'Становая тяга с трэп-грифом',hy:'Մեռյալ քաշ վեցանկյուն ձողով',inc:2.5,note:'Առաջին 6 շաբաթը՝ տեխնիկա, RIR 3+։ Trap-bar չլինելու դեպքում՝ դասական մեռյալ քաշ, չափավոր քաշով (փոխարինողների ցանկում)։'},
  flat_db:{en:'Flat Dumbbell Press',ru:'Жим гантелей лёжа',hy:'Հորիզոնական նստարանին հանտելներով մամլում',inc:2},
  sa_row:{en:'Single-Arm Dumbbell Row',ru:'Тяга гантели одной рукой',hy:'Մեկ ձեռքով հանտելի թիավարում',inc:2,unit:'side',note:'Կողմերի ուժային տարբերությունն այստեղ կերևա։ Գրանցիր թույլ կողմի արդյունքը։'},
  lunge:{en:'Walking Lunge',ru:'Выпады в ходьбе',hy:'Քայլող թրիչք',inc:2,unit:'side',note:'Քաշը՝ մեկ հանտելի, կրկնությունները՝ մեկ ոտքի։'},
  back_ext:{en:'45° Back Extension',ru:'Гиперэкстензия 45°',hy:'Մեջքի ուղղում 45° նստարանին',inc:2.5,note:'Ողնաշարի ուղղիչների ուղիղ մարզում։ Քաշ չկա՝ գրիր 0։'},
  ez_curl:{en:'EZ-Bar Biceps Curl',ru:'Подъём на бицепс с EZ-грифом',hy:'Բիցեպսի ծալում EZ ձողով',inc:2.5},
  knee_raise:{en:'Hanging Knee Raise',ru:'Подъём коленей в висе',hy:'Կախված՝ ծնկների բարձրացում',inc:0,noE1:true,note:'Սեփական քաշ. երբ 15-ը հեշտ է, դանդաղեցրու իջեցումը կամ ծնկների մեջ հանտել պահիր։'},
  // փոխարինողներ
  hack_squat:{en:'Hack Squat (machine)',ru:'Гакк-приседания',hy:'Հակ-նստվածք մեքենայում',inc:5},
  goblet:{en:'Goblet Squat',ru:'Гоблет-присед',hy:'Հանտելով նստվածք կրծքի մոտ',inc:2},
  bss:{en:'Bulgarian Split Squat',ru:'Болгарский присед',hy:'Բուլղարական նստվածք',inc:2,unit:'side'},
  reverse_lunge:{en:'Reverse Lunge',ru:'Обратные выпады',hy:'Հետ թրիչք',inc:2,unit:'side'},
  conv_dl:{en:'Conventional Deadlift',ru:'Становая тяга классическая',hy:'Դասական մեռյալ քաշ',inc:2.5},
  db_rdl:{en:'Dumbbell Romanian Deadlift',ru:'Румынская тяга с гантелями',hy:'Ռումինական մեռյալ քաշ հանտելներով',inc:2},
  lying_curl:{en:'Lying Leg Curl',ru:'Сгибание ног лёжа',hy:'Ոտքերի ծալում պառկած',inc:2.5},
  seated_calf:{en:'Seated Calf Raise',ru:'Подъём на носки сидя',hy:'Նստած՝ թաթերի վրա բարձրացում',inc:5},
  lp_calf:{en:'Calf Press on Leg Press',ru:'Подъём на носки в жиме ногами',hy:'Թաթերով մամլում մեքենայում',inc:5},
  dead_bug:{en:'Dead Bug',ru:'Мёртвый жук',hy:'«Մեռած բզեզ»',inc:0,noE1:true,unit:'side'},
  farmer:{en:"Farmer's Carry",ru:'Прогулка фермера',hy:'Երկու ձեռքով տեղափոխում',inc:2,unit:'m',noE1:true},
  incline_machine:{en:'Plate-Loaded Incline Bench Press',ru:'Жим в рычажном тренажёре на наклоне',hy:'Թեք մամլում սկավառակներով մեքենայով',inc:5},
  machine_press:{en:'Machine Chest Press',ru:'Жим в тренажёре сидя',hy:'Կրծքի մամլում մեքենայում',inc:5},
  bench:{en:'Barbell Bench Press',ru:'Жим штанги лёжа',hy:'Ձողով մամլում պառկած',inc:2.5},
  seated_row:{en:'Seated Cable Row',ru:'Тяга горизонтального блока',hy:'Նստած՝ հորիզոնական բլոկի ձգում',inc:2.5},
  machine_row:{en:'Machine Row',ru:'Тяга в рычажном тренажёре',hy:'Թիավարում մեքենայում',inc:5},
  machine_ohp:{en:'Machine Shoulder Press',ru:'Жим в тренажёре на плечи',hy:'Ուսերի մամլում մեքենայում',inc:5},
  neutral_pd:{en:'Close Neutral-Grip Pulldown',ru:'Тяга верхнего блока узким хватом',hy:'Վերին բլոկ՝ նեղ զուգահեռ բռնվածք',inc:2.5},
  db_lat_raise:{en:'Dumbbell Lateral Raise',ru:'Махи гантелями в стороны',hy:'Կողային բարձրացում հանտելներով',inc:1},
  pec_deck:{en:'Pec Deck',ru:'Бабочка (пек-дек)',hy:'«Թիթեռ» մեքենա',inc:5},
  rev_pec:{en:'Reverse Pec Deck',ru:'Обратная бабочка',hy:'Հակադարձ «թիթեռ»',inc:5},
  oh_ext:{en:'Overhead Cable Triceps Extension',ru:'Разгибание из-за головы на блоке',hy:'Ձեռքերի ուղղում գլխավերևից բլոկով',inc:2.5,note:'Մեջքով դեպի բլոկը, արմունկները՝ գլխի մոտ։ Տրիցեպսի երկար գլուխը աշխատում է ձգված դիրքում։'},
  db_oh_ext:{en:'Overhead Dumbbell Triceps Extension',ru:'Разгибание гантели из-за головы',hy:'Գլխավերևից հանտելով ուղղում',inc:2},
  db_curl:{en:'Dumbbell Curl',ru:'Подъём гантелей на бицепс',hy:'Բիցեպսի ծալում հանտելներով',inc:2},
  captain:{en:"Captain's Chair Knee Raise",ru:'Подъём коленей на брусьях',hy:'Ծնկների բարձրացում հենակների վրա',inc:0,noE1:true},
  hyper_bw:{en:'Bird Dog',ru:'Птица-собака',hy:'«Թռչուն-շուն»',inc:0,noE1:true,unit:'side'}
};
const ALTS = {
  squat:['hack_squat','goblet'], rdl:['db_rdl'], leg_press:['bss','hack_squat'], leg_curl:['lying_curl'], calf:['seated_calf','lp_calf'],
  pallof:['dead_bug'], carry:['farmer'], incline_db:['incline_machine'], cs_row:['machine_row','seated_row'], db_ohp:['machine_ohp'],
  lat_pd:['neutral_pd'], lat_raise:['db_lat_raise'], cable_fly:['pec_deck'], face_pull:['rev_pec'], pushdown:['oh_ext'],
  trap_dl:['conv_dl'], flat_db:['machine_press','bench'], sa_row:['seated_row','machine_row'], lunge:['bss','reverse_lunge'],
  back_ext:['hyper_bw'], ez_curl:['db_curl'], knee_raise:['captain','dead_bug'], oh_ext:['db_oh_ext']
};
// where each exercise lived in the PDF
const PDF_DAY = {};
const sl = (id,sets,lo,hi,rir,rest,why,g,drop,ser) => ({id,sets,lo,hi,rir,rest,why,g,drop:!!drop,ser:!!ser});
// v5: grouped blocks. slot.rest = straight-set rest (used when grouping is off or the block is single);
// groups[g].rest = rest after a full round of the block, groups[g].go = transition between members.
const LAYOUTS = {
  full: {
    A:{name:'Նստվածքի օր',sub:'Նստվածք · թեք մամլում ↔ թիավարում · 4 բլոկ',
      groups:{ B:{t:'superset',rest:90,go:20,hy:'նույն թեք նստարանին'}, C:{t:'superset',rest:60,go:20}, D:{t:'triset',rest:60,go:15,hy:'բլոկի մոտ'} },
      slots:[
      sl('squat',3,6,8,[2,3],150,'Ամենածանր ծնկային շարժումը՝ թարմ վիճակում և առանձին սեթերով։ Առանցքային բեռով շարժումը չենք զուգակցում. հոգնածությունը կխախտեր տեխնիկան, իսկ ուժի այս ցուցիչը դեֆիցիտում պետք է մնա մաքուր։','A'),
      sl('incline_db',3,8,10,[2,2],120,'Սուպերսեթ թիավարման հետ նույն թեք նստարանին։ Մամլողներն ու ձգողները հակառակորդներ են, ուստի զույգը ծավալը չի կորցնում, իսկ հանգստի ժամանակը կիսվում է։','B'),
      sl('cs_row',3,8,12,[1,2],90,'Թեք նստարանին՝ կրծքով հենված, հանտելներով (կամ մեքենայում)։ Գոտկային բեռ չկա, ուստի նստվածքից հետո անվտանգ է։','B'),
      sl('leg_curl',3,10,12,[1,2],90,'Ազդրի հետևը՝ առանց ողնաշարի բեռի։ Վերջին սեթին՝ drop. մեքենայում քաշը փոխվում է մեկ շարժումով։','C',true),
      sl('calf',3,12,15,[1,1],60,'Սրունքը չի մրցում ազդրի հետևի հետ. զույգը ժամանակ է խնայում առանց կատարողականը կորցնելու։','C'),
      sl('lat_raise',3,12,15,[0,1],60,'Տրի-սեթ բլոկի մոտ։ Կողային դելտան մեկուսացում է. վերջին սեթի drop-ը լրացուցիչ աշխատանք է տալիս մի քանի վայրկյանում։','D',true),
      sl('pallof',2,10,12,null,60,'Նույն բլոկով, միայն բարձրությունն ես փոխում։ Հակապտտական կորիզ։','D'),
      sl('knee_raise',2,10,15,[1,1],60,'Կորիզի ճկում։','D')]},
    B:{name:'RDL-ի օր',sub:'RDL · մամլում վերև ↔ վերին բլոկ · 4 բլոկ',
      groups:{ B:{t:'superset',rest:90,go:20}, C:{t:'superset',rest:75,go:20}, D:{t:'triset',rest:60,go:15,hy:'կրոսովերի մոտ'} },
      slots:[
      sl('rdl',3,8,10,[2,2],120,'Կոնքային շարժումը՝ առաջինը և առանձին սեթերով. ողնաշարը բեռնված է, ուստի զուգակցում չկա։','A'),
      sl('db_ohp',3,8,12,[2,2],90,'Սուպերսեթ վերին բլոկի հետ. ուղղահայաց մամլում ↔ ուղղահայաց ձգում (հակառակորդներ)։','B'),
      sl('lat_pd',3,10,12,[1,2],90,'Ձգումը մամլման զույգն է. մեջքի ծավալը մնում է կրծքինից շատ։','B'),
      sl('leg_press',3,10,12,[1,2],90,'Քառագլուխ առանց առանցքային բեռի։ Զույգը՝ ծնկների բարձրացում. մինչ ոտքերը հանգստանում են, կորիզն աշխատում է։','C'),
      sl('knee_raise',2,10,15,[1,1],60,'Կորիզ՝ ոտքերով մամլման հանգստի ընթացքում։','C'),
      sl('cable_fly',2,12,15,[1,1],60,'Տրի-սեթ կրոսովերի մոտ։ Վերջին սեթին՝ drop։','D',true),
      sl('face_pull',3,15,20,[1,2],60,'Հետին դելտա և թիակներ՝ նույն կրոսովերում։','D'),
      sl('ez_curl',2,10,12,[0,1],60,'Բիցեպսի ուղիղ աշխատանքը։ Վերջին սեթին՝ drop (ավելի արագ է հանտելներով կամ ֆիքսված EZ ձողերով)։','D',true)]},
    C:{name:'Մեռյալ քաշի օր',sub:'Մեռյալ քաշ · հորիզոնական մամլում ↔ թիավարում · 5 բլոկ',
      groups:{ B:{t:'superset',rest:90,go:20,hy:'նույն նստարանին'}, C:{t:'superset',rest:75,go:20}, D:{t:'giant',rest:60,go:15,hy:'բլոկի մոտ'}, E:{t:'superset',rest:60,go:20} },
      slots:[
      sl('trap_dl',3,5,6,[2,3],180,'Ծանր կոնքային-ծնկային շարժում՝ առանձին սեթերով, հանգիստը՝ 3 րոպե։ Ոչ սուպերսեթ, ոչ drop. սա դեֆիցիտում ուժի հիմնական ցուցիչն է։','A'),
      sl('flat_db',3,8,12,[1,2],90,'Սուպերսեթ մեկ ձեռքով թիավարման հետ նույն նստարանին։','B'),
      sl('sa_row',3,10,12,[1,2],90,'Մեկ ձեռքով թիավարում՝ նստարանին հենված։ Ուժային անհամաչափությունը երևում է հենց այստեղ։','B'),
      sl('lunge',2,10,12,[2,2],90,'Սուպերսեթ սրունքի հետ։ Եթե մեքենան հեռու է, սրունքն արա նույն հանտելներով՝ աստիճանի վրա։','C'),
      sl('calf',2,12,15,[1,1],60,'Սրունքի 2-րդ օրը։','C'),
      sl('lat_raise',2,12,15,[0,1],60,'Ջայանթ-սեթ բլոկի մոտ։ Կողային դելտայի 2-րդ օրը, վերջին սեթին՝ drop։','D',true),
      sl('pushdown',2,12,15,[0,1],60,'Տրիցեպս։ Pushdown → գլխավերևից ուղղում = սուպերսերիա (նույն մկանը, տարբեր դիրքեր)։','D',false,true),
      sl('oh_ext',2,12,15,[0,1],60,'Տրիցեպսի երկար գլուխը՝ ձգված դիրքում։ Սուպերսերիայում կրկնությունները կլինեն ավելի քիչ, քան առանձին կատարելիս. դա սպասելի է։','D',false,true),
      sl('knee_raise',2,10,15,[1,1],60,'Կորիզ՝ ջայանթ-սեթի վերջում։','D'),
      sl('back_ext',2,12,15,[1,2],60,'Ողնաշարի ուղղիչներ՝ ցածր բեռով, տեղափոխման հետ զույգ։ Մեռյալ քաշն արդեն բեռնում է դրանք, ուստի 2 սեթ է։','E'),
      sl('carry',2,30,40,null,60,'Մեկ ձեռքով տեղափոխում. կողային կորիզ և բռնվածք՝ օրվա վերջում։','E')]}
  }
};
const MAIN_LIFTS = ['squat','trap_dl','rdl','incline_db','flat_db','cs_row','lat_pd','db_ohp','leg_press'];
const ORDER = ['A','B','C'];
const FOCUS_ROUTINES = {
  F1: {name:'Կուրծք · թեք մամլում', slots:[
    ['incline_machine',3,8,12,120], ['cable_fly',2,12,15,75], ['seated_row',2,8,12,90],
    ['leg_press',2,10,12,120], ['leg_curl',2,10,15,90], ['dead_bug',2,8,12,60]
  ]},
  F2: {name:'Մեջք', slots:[
    ['neutral_pd',3,8,12,120], ['machine_row',2,8,12,90], ['machine_press',2,8,12,90],
    ['leg_press',2,10,12,120], ['leg_curl',2,10,15,90], ['face_pull',2,12,15,75]
  ]},
  F3: {name:'Ստորին մարմին', slots:[
    ['hack_squat',3,8,12,150], ['leg_curl',2,10,15,90], ['seated_calf',2,12,15,75],
    ['machine_press',2,8,12,90], ['seated_row',2,8,12,90]
  ]},
  F4: {name:'Կուրծք · հորիզոնական մամլում', slots:[
    ['machine_press',3,8,12,120], ['pec_deck',2,12,15,75], ['neutral_pd',2,8,12,90],
    ['leg_press',2,10,12,120], ['leg_curl',2,10,15,90], ['dead_bug',2,8,12,60]
  ]},
  F5: {name:'Մեջք և սրունքներ', slots:[
    ['seated_row',3,8,12,120], ['neutral_pd',2,8,12,90], ['calf',2,12,15,75],
    ['seated_calf',2,12,15,75], ['incline_machine',2,8,12,90], ['leg_press',2,10,12,120]
  ]}
};
for (const routine of Object.values(FOCUS_ROUTINES)) {
  routine.slots = routine.slots.map(([id,sets,low,high,rest]) => sl(id,sets,low,high,[3,4],rest,''));
}
const FOCUS_ORDER = Object.keys(FOCUS_ROUTINES);

function pd(s){ const a = String(s).split('-').map(Number); return new Date(a[0], a[1]-1, a[2]); }
function iso(d){ return d.getFullYear()+'-'+String(d.getMonth()+1).padStart(2,'0')+'-'+String(d.getDate()).padStart(2,'0'); }
function addDays(s,n){ const d = pd(s); d.setDate(d.getDate()+n); return iso(d); }
function daysBetween(a,b){ return Math.round((pd(b)-pd(a))/DAY_MS); }
function weekOf(date,start){ const d = daysBetween(start,date); return d < 0 ? 0 : Math.floor(d/7)+1; }
function weekStart(n,start){ return addDays(start, 7*(n-1)); }
function r50(x){ return Math.round(x/50)*50; }
function rHalf(x){ return Math.round(x*2)/2; }
function mean(a){ return a.length ? a.reduce((x,y)=>x+y,0)/a.length : null; }
function median(a){ if(!a.length) return null; const s=[...a].sort((x,y)=>x-y), m=s.length>>1; return s.length%2 ? s[m] : (s[m-1]+s[m])/2; }
function clamp(x,a,b){ return Math.max(a, Math.min(b, x)); }

function phaseOf(w, decision){
  if (w <= 0) return 'pre';
  if (decision === 'B' && w >= 18) return w === 18 ? 'brk' : 'gain';
  const f = PLAN.phases.find(x => w >= x.from && w <= x.to); return f ? f.p : PLAN.after;
}
const isCut = p => p === 'cutA' || p === 'cutB';
function isDeload(w, s){ return PLAN.deloads.includes(w) || (s.manualDeloads||[]).includes(w) || (s.decision === 'B' && w === 18); }
function layoutOf(s){ return personalPlan?.workoutLayout || personalPlan?.layout || LAYOUTS[s.layout] || LAYOUTS.full; }

function weightList(W){ return Object.keys(W||{}).filter(d => W[d] && typeof W[d].kg === 'number' && isFinite(W[d].kg)).sort().map(d => ({date:d, kg:W[d].kg})); }
function weeklyMeans(W, start){
  const m = {};
  for (const e of weightList(W)) { const w = weekOf(e.date, start); if (w < 1) continue; (m[w] = m[w] || []).push(e.kg); }
  const out = {}; for (const k in m) out[k] = { mean: mean(m[k]), n: m[k].length }; return out;
}
// Gym-only weighing: 2–3 weigh-ins a week, at a varying time of day. The level is the mean of the last 14 days.
function trendWeight(W, asOf){
  const L = weightList(W).filter(e => e.date <= asOf); if (!L.length) return null;
  const a = L.filter(e => daysBetween(e.date, asOf) < 14);
  if (a.length >= 2) return mean(a.map(e => e.kg));
  const last = L[L.length-1]; return daysBetween(last.date, asOf) <= 28 ? last.kg : null;
}
function rollingSeries(W){
  const L = weightList(W);
  return L.map(e => { const win = L.filter(x => x.date <= e.date && daysBetween(x.date, e.date) < 14); return { date:e.date, kg:e.kg, avg: mean(win.map(x=>x.kg)), n: win.length }; });
}
// entries that sit > 1.8 kg away from the median of their ±10-day neighbours (typo or an unusual weigh-in)
function weightFlags(W){
  const L = weightList(W), out = {};
  for (const e of L) { const nb = L.filter(x => x !== e && Math.abs(daysBetween(x.date, e.date)) <= 10).map(x => x.kg); if (nb.length >= 2) { const m = median(nb); if (Math.abs(e.kg - m) > 1.8) out[e.date] = e.kg - m; } }
  return out;
}
/* events that make weigh-ins unreliable. shift:true = the body-water level moves (creatine), so the
   trend window starts only after the exclusion; shift:false = just drop the points of those days. */
const EVT = { creatine_start:{days:21, shift:true}, creatine_stop:{days:28, shift:true}, sick:{days:7, shift:false}, travel:{days:7, shift:false} };
function eventsOf(s){ return (s.events||[]).filter(e => e && EVT[e.type] && /^\d{4}-\d{2}-\d{2}$/.test(e.date)).slice().sort((a,b) => a.date < b.date ? -1 : 1); }
function evExcl(date, evs){ return evs.find(e => !EVT[e.type].shift && date >= e.date && daysBetween(e.date, date) < EVT[e.type].days) || null; }
function regress(pts){
  const n = pts.length; if (n < 3) return null;
  const mx = mean(pts.map(p => p.x)), my = mean(pts.map(p => p.y)); let sxx = 0, sxy = 0;
  for (const p of pts) { sxx += (p.x-mx)*(p.x-mx); sxy += (p.x-mx)*(p.y-my); }
  if (!(sxx > 0)) return null;
  const b = sxy/sxx, a = my - b*mx; let sse = 0; for (const p of pts) sse += Math.pow(p.y - a - b*p.x, 2);
  const sd = Math.sqrt(sse/(n-2)); return { a, b, sd, se: sd/Math.sqrt(sxx), n };
}
// window ≤ 28 days, ≥ 6 weigh-ins spanning ≥ 14 days; the slope's standard error must be ≤ 0.30 %/week
const TREND = { win:28, minN:6, minSpan:14, maxSe:0.30 };
function phaseStartWeek(w, dec){ const p = phaseOf(w, dec); let k = w; while (k > 1 && phaseOf(k-1, dec) === p) k--; return k; }
function trendWindow(W, s, asOf, floor){
  const st = s.startDate, evs = eventsOf(s); let from = addDays(asOf, -(TREND.win-1)); if (floor > from) from = floor;
  for (const e of evs) if (EVT[e.type].shift) { const end = addDays(e.date, EVT[e.type].days); if (e.date <= asOf && end > from) from = end; }
  for (const a of (s.adjustments||[])) if ((a.kind === 'adjust' || a.kind === 'calibrate') && a.date && a.date <= asOf && a.date > from) from = a.date;
  const all = weightList(W).filter(e => e.date >= from && e.date <= asOf);
  const pts = all.filter(e => !evExcl(e.date, evs)).map(e => ({ x: daysBetween(st, e.date), y: e.kg }));
  const span = pts.length ? pts[pts.length-1].x - pts[0].x : 0, r = regress(pts);
  const out = { from, asOf, n: pts.length, span, excl: all.length - pts.length, pct:null, se:null, kgWk:null, level:null };
  if (r) { out.level = r.a + r.b*daysBetween(st, asOf); out.kgWk = r.b*7; out.pct = out.kgWk/out.level*100; out.se = r.se*7/out.level*100; }
  out.enough = !!r && out.n >= TREND.minN && span >= TREND.minSpan;
  return out;
}
function trendCheck(W, s, w){
  const st = s.startDate, asOf = addDays(weekStart(w, st), 6), p = phaseOf(w, s.decision), ps = phaseStartWeek(w, s.decision);
  const moving = isCut(p) || p === 'gain';
  const out = Object.assign({ w, phase:p }, trendWindow(W, s, asOf, moving ? addDays(weekStart(ps, st), 7) : weekStart(ps, st)));
  if (!moving) out.status = p === 'base' ? 'base' : 'maint';
  else if (w === ps) out.status = 'water';
  else if (!out.enough) out.status = 'few';
  else if (out.se > TREND.maxSe) out.status = 'noisy';
  else if (isCut(p)) { const loss = -out.pct; out.status = loss < 0.25 ? 'slow' : loss > 0.6 ? 'fast' : 'ok'; }
  else out.status = out.pct < 0.15 ? 'slow' : out.pct > 0.5 ? 'fast' : 'ok';
  return out;
}
function adjSum(s){ return (s.adjustments||[]).filter(a => a.kind === 'adjust').reduce((t,a) => t + (a.delta||0), 0); }
function maintenance(s, Wt){
  const adj = adjSum(s); const scale = Wt ? Math.round(-20 * (s.Wref - Wt)) : 0;
  return { base: s.M, adj, scale, M: Math.round(s.M + adj + scale) };
}
function portions(kcal, W, perKg){
  const palms = Math.max(4, rHalf(perKg*W/PN.palm.p)), fists = 5;
  const fatG = 0.28*kcal/9;
  const thumbs = Math.max(2, rHalf((fatG - palms*PN.palm.f - 6)/PN.thumb.f));
  const cups = Math.max(2, rHalf((kcal - palms*PN.palm.k - fists*PN.fist.k - thumbs*PN.thumb.k)/PN.cup.k));
  const tot = k => palms*PN.palm[k] + cups*PN.cup[k] + thumbs*PN.thumb[k] + fists*PN.fist[k];
  return { palms, cups, thumbs, fists, pk: Math.round(tot('k')), pp: Math.round(tot('p')), pc: Math.round(tot('c')), pf: Math.round(tot('f')), proteinFood: Math.round(palms*PN.palm.p) };
}
function targetFor(week, s, Wt){
  const phase = phaseOf(week, s.decision), W = Wt || s.Wref, m = maintenance(s, Wt);
  let kcal, deficit = 0, perKg = 1.8;
  if (phase === 'pre' || phase === 'base') kcal = r50(s.M + adjSum(s));
  else if (isCut(phase)) { deficit = r50(0.0045*W*KCAL_PER_KGWK); kcal = r50(m.M - deficit); perKg = 2.0; }
  else if (phase === 'brk') kcal = r50(m.M);
  else if (phase === 'ret') kcal = r50(m.M - [250,125,0][clamp(week-24,0,2)]);
  else kcal = r50(m.M + 250);
  return Object.assign({ phase, kcal, deficit, maint: m, W, perKg }, portions(kcal, W, perKg));
}

function evaluate(s, W, today){
  const start = s.startDate, cur = weekOf(today, start), done = cur - 1, means = weeklyMeans(W, start), rows = [];
  for (let w = 1; w <= Math.min(Math.max(done, 0), 40); w++) { const c = trendCheck(W, s, w), m = means[w]; c.mean = m ? m.mean : null; c.nw = m ? m.n : 0; rows.push(c); }
  const adj = s.adjustments || [], handled = w => adj.some(a => a.week === w);
  let rec = null;
  if (!personalPlan && done >= 3 && !s.calibrated && !handled(3)) {
    const c = trendWindow(W, s, addDays(weekStart(3, start), 6), weekStart(1, start));
    if (c.enough && c.se <= TREND.maxSe) { const raw = -c.kgWk*KCAL_PER_KGWK, delta = clamp(r50(raw), -300, 300); rec = { kind:'calibrate', week:3, slope:c.kgWk, raw: Math.round(raw), delta, newM: s.M + delta, Wref: Math.round(c.level*10)/10, n:c.n, se:c.se }; }
    else rec = { kind:'need-data', week:3, n:c.n, span:c.span, se:c.se };
  }
  if (!personalPlan && !rec && done >= 2 && !handled(done)) {
    const a = rows[done-1], b = rows[done-2];
    const lastAdj = Math.max(0, ...adj.filter(x => x.kind === 'adjust' || x.kind === 'calibrate').map(x => x.week));
    const sameKind = a && b && ((isCut(a.phase) && isCut(b.phase)) || (a.phase === 'gain' && b.phase === 'gain'));
    if (sameKind && b.w > lastAdj && a.status === b.status && (a.status === 'slow' || a.status === 'fast')) {
      const cut = isCut(a.phase);
      const delta = cut ? (a.status === 'slow' ? -150 : 150) : (a.status === 'slow' ? 150 : -150);
      rec = { kind:'adjust', week: done, delta, status: a.status, cut, rates: [b.pct, a.pct], ses: [b.se, a.se] };
    }
  }
  return { rows, rec, cur, done, means };
}
/* blocks: consecutive slots with the same g form one superset / tri-set / giant set */
const GT = { single:'Առանձին սեթեր', superset:'Սուպերսեթ', triset:'Տրի-սեթ', giant:'Ջայանթ-սեթ' };
function planBlocks(D, s){
  const grp = s.grouping !== false && !!D.groups, out = [];
  D.slots.forEach((x, i) => { const g = grp && x.g ? x.g : '#' + i, last = out[out.length-1]; if (last && last.g === g) last.members.push(x); else out.push({ g, members:[x] }); });
  out.forEach((b, bi) => { b.letter = String.fromCharCode(65 + bi); const m = grp && D.groups[b.g];
    b.meta = b.members.length > 1 ? Object.assign({ t:'superset', rest:90, go:20 }, m || {}) : { t:'single', rest: b.members[0].rest, go:0 }; });
  return out;
}
function workSec(id){ const i = exInfo(id); return i.unit === 's' ? (i.range?.[1] || 40) * (i.ps ? 2 : 1) + (i.ps ? 5 : 0) : i.unit === 'side' ? 70 : i.unit === 'm' ? 60 : ['squat','trap_dl','conv_dl','rdl','hack_squat','bench'].includes(id) ? 50 : 40; }
// rough minutes: 8 min warm-up incl. ramp sets, ~75 s to set up each next block, timed rests respected
function estMinutes(day, s, week){
  const D = layoutOf(s)[day]; if (!D) return null; let t = 8*60;
  planBlocks(D, s).forEach((b, bi) => {
    if (bi) t += 75;
    const rx = b.members.map(x => rxFor(x, week, s)), R = Math.max(...rx.map(x => x.sets));
    for (let r = 0; r < R; r++) {
      const act = b.members.map((x, i) => ({ x, q: rx[i] })).filter(o => o.q.sets > r);
      t += act.reduce((a, o) => a + workSec(effId(o.x.id, s)) + (o.q.drop && r === o.q.sets - 1 ? 35 : 0), 0) + Math.max(0, act.length - 1) * b.meta.go;
      if (r < R - 1) t += b.members.length > 1 ? b.meta.rest : rx[0].rest;
    }
  });
  return Math.round(t/60);
}
function dropLoad(L, inc){ const st = inc > 0 ? inc : 1; return Math.max(0, Math.round(Math.round(L*0.75/st)*st*100)/100); }
function rxFor(slot, week, s){
  let sets = slot.sets, rlo = slot.rir ? slot.rir[0] : null, rhi = slot.rir ? slot.rir[1] : null; const flags = [];
  const w = Math.max(1, week);
  if (w <= 3) { if (w === 1) sets = Math.max(2, sets-1); if (rlo != null) { rlo++; rhi++; } flags.push('readapt'); }
  if (isDeload(w, s)) { sets = Math.ceil(slot.sets/2); if (slot.rir) { rlo = Math.min(4, slot.rir[0]+1); rhi = Math.min(4, slot.rir[1]+1); } flags.push('deload'); }
  if (slot.id === 'trap_dl' && w <= 6 && rlo != null) { rlo = Math.max(rlo,3); rhi = Math.max(rhi,3); flags.push('tech'); }
  const drop = !!slot.drop && s.grouping !== false && w >= 4 && !isDeload(w, s);
  return { sets, lo: slot.lo, hi: slot.hi, rlo, rhi, rest: slot.rest, flags, baseRlo: slot.rir ? slot.rir[0] : null, drop };
}
function effId(slotId, s){ return (s.swaps && s.swaps[slotId]) || slotId; }
function exInfo(id){
  if (typeof id === 'string' && id.startsWith('custom-') && Object.hasOwn(S.exercises,id))
    return {en:S.exercises[id].name,ru:'',hy:'',inc:2.5};
  const key = typeof id === 'string' ? id.trim().toLowerCase().replace(/[\s-]+/g,'_') : '';
  return EX[id] || (key === 'plank' || key === 'forearm_plank' ? EX.plank : key === 'side_plank' ? EX.side_plank : { en:formatImportedExerciseName(id), ru:'', hy:'', inc:2.5 });
}
const IMPORTED_EXERCISE_TITLES = new Map([
  ['barbell bent over row', 'Barbell Bent-Over Row'],
  ['chest supported t bar row', 'Chest-Supported T-Bar Row'],
  ['iso lateral chest press machine', 'Iso-Lateral Chest Press (Machine)'],
  ['lat pull down', 'Lat Pulldown'],
  ['pull up', 'Pull-Up'],
  ['single arm rope tricep extension', 'Single-Arm Rope Triceps Extension'],
  ['single leg extensions', 'Single-Leg Extension'],
  ['hack leg press dual', 'Dual Hack Leg Press']
]);
function exerciseNameKey(value){
  return String(value ?? '').trim().toLowerCase().replace(/[\s_()‐‑–—-]+/g, ' ').trim();
}
function formatImportedExerciseName(id){
  const name = String(id ?? '').trim();
  return IMPORTED_EXERCISE_TITLES.get(exerciseNameKey(name))
    || (/[A-Z]/.test(name) && !/[a-z]/.test(name)
      ? name.toLowerCase().replace(/(^|[\s(/-])([a-z]+)/g, (_, before, word) =>
          before + (['ez','rdl','t','db','bb'].includes(word) ? word.toUpperCase() : word[0].toUpperCase() + word.slice(1)))
      : name);
}
function holdSeconds(set){
  if (!set) return '';
  if (set.seconds != null) return set.seconds;
  const imported = set.source?.['Duration sec'];
  return Number.isFinite(imported) && imported > 0 ? imported : '';
}
function holdPrescription(slot, info){
  if (info.unit !== 's') return slot;
  const [lo,hi] = info.range || [20,40];
  return {...slot,lo,hi,rir:null,drop:false};
}
function suggestedHold(id,rx,sessions,draft){
  if (draft.deload) return rx.lo;
  const previous = Object.values(sessions).filter(session => session?.status === 'done' && session.id !== draft.id
    && sessKey(session) < sessKey(draft)).sort((a,b) => sessKey(b).localeCompare(sessKey(a)));
  for (const session of previous) {
    const holds = (session.exercises || []).filter(entry => entry.ex === id)
      .flatMap(entry => (entry.sets || []).filter(set => set.done).map(set => Number(holdSeconds(set))))
      .filter(value => Number.isInteger(value) && value > 0);
    if (holds.length) return Math.min(Math.min(...holds) + 5,rx.hi);
  }
  return rx.lo;
}
function setAmountUnit(info){ return info.unit === 's' ? 'վրկ' : info.unit === 'm' ? 'մետր' : 'կրկն.'; }
function incOf(id, s){ const v = s.inc && s.inc[id]; return typeof v === 'number' && isFinite(v) ? v : exInfo(id).inc; }
function sessKey(x){ return (x.date||'') + '|' + String(x.startedAt||0).padStart(15,'0'); }
function exerciseWorkoutHistory(exId, sessions, cur){
  const curKey = cur ? sessKey(cur) : '9999';
  return Object.values(sessions||{}).filter(x => x && x.status === 'done' && (!cur || x.id !== cur.id) && sessKey(x) < curKey && Array.isArray(x.exercises))
    .map(x => {
      const sets = x.exercises.filter(entry => entry.ex === exId).flatMap(setsOf);
      return sets.length ? { date:x.date, id:x.id, key:sessKey(x), week:x.week, deload:!!x.deload, sets } : null; })
    .filter(Boolean).sort((a,b) => a.key < b.key ? 1 : -1);
}
function modeLoad(sets){
  const c = new Map(); for (const t of sets) c.set(t.w, (c.get(t.w)||0)+1);
  let best = null, bc = -1; for (const [w,n] of c) if (n > bc || (n === bc && w > best)) { best = w; bc = n; } return best;
}
function suggest(exId, rx, hist, s){
  const inc = incOf(exId, s), n = rx.sets, fill = v => Array(n).fill(v);
  if (!hist.length) return { kind:'first', load:null, reps: fill(rx.lo) };
  const last = hist[0], L = modeLoad(last.sets);
  if (rx.flags.includes('deload')) return { kind:'deload', load:L, reps: fill(rx.lo), last };
  if (last.deload) return { kind:'resume', load:L, reps: fill(rx.lo), last };
  const atL = last.sets.filter(t => t.w === L), sets = atL.length ? atL : last.sets;
  const tooHard = rx.baseRlo != null && sets.some(t => t.rir != null && t.rir < rx.baseRlo - 1);
  const allTop = sets.every(t => t.r >= rx.hi), allIn = sets.every(t => t.r >= rx.lo);
  if (allTop && !tooHard) {
    if (inc > 0) return { kind:'up', load: Math.round((L+inc)*100)/100, reps: fill(rx.lo), last, inc };
    return { kind:'harder', load:L, reps: fill(rx.hi), last };
  }
  if (allIn && !tooHard) { const reps = []; for (let i = 0; i < n; i++) { const t = sets[Math.min(i, sets.length-1)]; reps.push(Math.min(rx.hi, t.r+1)); } return { kind:'reps', load:L, reps, last }; }
  if (allIn && tooHard) { const reps = []; for (let i = 0; i < n; i++) reps.push(sets[Math.min(i, sets.length-1)].r); return { kind:'hold', load:L, reps, last }; }
  const prev = hist[1];
  const prevMiss = prev && modeLoad(prev.sets) === L && prev.sets.some(t => t.w === L && t.r < rx.lo);
  if (prevMiss && L > 0) { let nl = inc > 0 ? Math.floor(L*0.925/inc)*inc : Math.round(L*0.925); if (nl >= L) nl = L - (inc || 1); return { kind:'reset', load: Math.max(0, Math.round(nl*100)/100), reps: fill(Math.min(rx.hi, rx.lo+1)), last }; }
  return { kind:'repeat', load:L, reps: fill(rx.lo), last };
}
function e1rm(t, rirDefault){ const rir = t.rir != null ? t.rir : rirDefault; if (!(t.w > 0) || !(t.r > 0)) return null; const tot = t.r + (rir || 0); if (tot > 15) return null; return t.w*(1 + tot/30); }
function bestE1(sets){ let b = null; for (const t of sets) { const v = e1rm(t, 2); if (v != null && (b == null || v > b)) b = v; } return b; }
function doneSessions(sessions){ return Object.values(sessions||{}).filter(x => x && x.status === 'done').sort((a,b) => sessKey(a) < sessKey(b) ? -1 : 1); }
function perfIndex(sess, sessions){
  const ch = [];
  for (const e of sess.exercises||[]) {
    if (exInfo(e.ex).noE1) continue;
    const now = bestE1(setsOf(e));
    if (now == null) continue;
    const h = exerciseWorkoutHistory(e.ex, sessions, sess); if (!h.length || h[0].deload) continue;
    const prev = bestE1(h[0].sets); if (prev) ch.push((now/prev - 1)*100);
  }
  return ch.length >= 2 ? median(ch) : null;
}
function deloadSignal(sessions){
  const d = doneSessions(sessions).filter(x => !x.deload); if (d.length < 3) return null;
  const a = perfIndex(d[d.length-1], sessions), b = perfIndex(d[d.length-2], sessions);
  return (a != null && b != null && a <= -3 && b <= -3) ? { a, b } : null;
}
function liftSeries(exId, sessions){
  return doneSessions(sessions).map(x => { const e = (x.exercises||[]).find(e => e.ex === exId); if (!e) return null;
    const v = exInfo(exId).noE1 ? null : bestE1(setsOf(e)); return v ? { date:x.date, v } : null; }).filter(Boolean);
}
function workoutRoutineIds(layout, includeFocus = !!personalPlan){
  return [...ORDER,...(includeFocus ? FOCUS_ORDER : [])].filter(id => Object.hasOwn(layout,id));
}

function workoutRoutineName(id, layout){
  return layout[id]?.displayName || layout[id]?.name || id;
}

function nextDay(sessions, s){
  const days = workoutRoutineIds(layoutOf(s));
  const last = doneSessions(sessions).findLast(session => days.includes(session.day));
  if (!last) return days.includes(s.nextDay) ? s.nextDay : days[0];
  return days[(days.indexOf(last.day) + 1) % days.length];
}
function decisionHelp(s, inbody, sessions){
  const start = s.startDate;
  const ib = Object.values(inbody||{}).filter(x => x && typeof x.pbf === 'number' && weekOf(x.date, start) >= 14).sort((a,b) => a.date < b.date ? -1 : 1).pop() || null;
  const drops = [];
  for (const id of MAIN_LIFTS) { const ser = liftSeries(id, sessions); if (ser.length < 3) continue; const peak = Math.max(...ser.map(p => p.v)), last = ser[ser.length-1].v; drops.push((peak-last)/peak*100); }
  const drop = drops.length ? median(drops) : null;
  let rec = 'need-inbody';
  if (ib) rec = (ib.pbf <= 15 || (drop != null && drop >= 5)) ? 'B' : (ib.pbf >= 16 ? 'A' : 'either');
  return { ib, drop, rec };
}
function caffeineCutoffs(bed){
  const [h,m] = String(bed||'23:30').split(':').map(Number); const t = h*60 + (m||0);
  const f = mins => { let x = ((Math.round(mins) % 1440) + 1440) % 1440; return String(Math.floor(x/60)).padStart(2,'0') + ':' + String(x%60).padStart(2,'0'); };
  return { small: f(t - 8.8*60), big: f(t - 13.2*60) };
}
const PLATES = [25,20,15,10,5,2.5,1.25];
const PLATE_COLOR = { 25:'#D7262E', 20:'#2563C9', 15:'#F2B705', 10:'#2E8B3E', 5:'#E9ECEE', 2.5:'#D7262E', 1.25:'#9AA1A8' };
const BAR = { squat:20, rdl:20, trap_dl:25, conv_dl:20, bench:20, ez_curl:10 };
function barOf(id, s){ const v = s.bar && s.bar[id]; return typeof v === 'number' && isFinite(v) ? v : BAR[id]; }
function platesFor(total, bar){
  if (!(total > 0) || total > 600 || bar == null) return null;
  let side = Math.round((total - bar)/2*1000)/1000; if (side < 0) return { side:[], rest:side, bar };
  const out = []; for (const p of PLATES) { while (side >= p - 1e-9) { out.push(p); side = Math.round((side - p)*1000)/1000; } }
  return { side: out, rest: side, bar };
}
function weekCount(sessions, start, w){ return doneSessions(sessions).filter(x => weekOf(x.date, start) === w).length; }
function weekNeed(w, s){ if(personalPlan)return Math.max(1,ORDER.length); return phaseOf(w, s.decision) === 'brk' ? 2 : 3; }
function streak(sessions, s, today){
  const cur = weekOf(today, s.startDate); let n = 0;
  if (cur >= 1 && weekCount(sessions, s.startDate, cur) >= weekNeed(cur, s)) n++;
  for (let w = cur - 1; w >= 1; w--) { if (weekCount(sessions, s.startDate, w) >= weekNeed(w, s)) n++; else break; }
  return n;
}
// working sets only: drop sets are logged and counted in tonnage, but excluded from progression, e1RM and records
function num(v){ const x = parseNum(v); return isFinite(x) ? x : 0; }
function setsOf(e){ if(exInfo(e.ex).unit==='s')return []; return (e.sets||[]).filter(t => t && t.done && !t.drop && num(t.r) > 0).map(t => ({ w: num(t.w), r: num(t.r), rir: t.rir==null||t.rir===''?null:+t.rir })); }
function bestBefore(exId, sessions, cur){ let b = null; for (const x of exerciseWorkoutHistory(exId, sessions, cur)) { const v = bestE1(x.sets); if (v != null && (b == null || v > b)) b = v; } return b; }
function tonnage(sess){ let t = 0; for (const e of sess.exercises||[]) { if (exInfo(e.ex).unit === 'm') continue; for (const z of e.sets||[]) if (z && z.done) t += num(z.w)*num(z.r); } return Math.round(t); }
function sessionPRs(sess, sessions){
  const out = [];
  for (const e of sess.exercises||[]) { if (exInfo(e.ex).noE1) continue; const now = bestE1(setsOf(e)); if (now == null) continue;
    const prev = bestBefore(e.ex, sessions, sess); if (prev != null && now > prev + 0.05) out.push({ ex:e.ex, now, prev, pct:(now/prev - 1)*100 }); }
  return out.sort((a,b) => b.pct - a.pct);
}
function milestones(s, today){
  const st = s.startDate, list = [], add = (date, label) => { const d = daysBetween(today, date); if (d >= 0) list.push({ date, label, days:d }); };
  PLAN.inbody.forEach(w => add(weekStart(w, st), 'InBody · շաբաթ ' + w));
  PLAN.deloads.forEach(w => add(weekStart(w, st), 'Deload · շաբաթ ' + w));
  add(weekStart(4, st), 'Դեֆիցիտ A-ի մեկնարկ');
  if (s.decision !== 'B') { add(weekStart(11, st), 'Դիետիկ դադար (տոներ)'); add(weekStart(13, st), 'Դեֆիցիտ B-ի մեկնարկ'); }
  add(weekStart(PLAN.decision, st), 'Որոշման շաբաթ');
  add(addDays(st, 26*7), 'Ծրագրի ավարտ, մկանային փուլ');
  return list.sort((a,b) => a.days - b.days);
}
function parseNum(v){ if (v === null || v === undefined) return NaN; const x = parseFloat(String(v).replace(',', '.').trim()); return x; }
/*LOGIC-END*/

/* ---------- formatting ---------- */
const WD = ['կիրակի','երկուշաբթի','երեքշաբթի','չորեքշաբթի','հինգշաբթի','ուրբաթ','շաբաթ'];
const WDS = ['Կիր','Երկ','Երք','Չրք','Հնգ','Ուրբ','Շբթ'];
const MON = ['հունվարի','փետրվարի','մարտի','ապրիլի','մայիսի','հունիսի','հուլիսի','օգոստոսի','սեպտեմբերի','հոկտեմբերի','նոյեմբերի','դեկտեմբերի'];
function fmt(x, d=1){ if (x == null || !isFinite(x)) return '—'; let v = Number(x).toFixed(d); if (d > 0) v = v.replace(/\.?0+$/, ''); return v.replace('.', ',').replace('-', '−'); }
function fmtF(x, d=1){ if (x == null || !isFinite(x)) return '—'; return Number(x).toFixed(d).replace('.', ',').replace('-', '−'); }
function sgn(x, d=1){ if (x == null || !isFinite(x)) return '—'; return (x > 0 ? '+' : '') + fmtF(x, d); }
function dShort(s){ const d = pd(s); return String(d.getDate()).padStart(2,'0') + '.' + String(d.getMonth()+1).padStart(2,'0'); }
function dLong(s){ const d = pd(s); return WD[d.getDay()] + ', ' + d.getDate() + ' ' + MON[d.getMonth()]; }
function dWd(s){ const d = pd(s); return WDS[d.getDay()] + ' ' + dShort(s); }
function esc(s){ return String(s == null ? '' : s).replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c])); }
function restTxt(sec){ return sec >= 180 ? '3 ր' : sec >= 150 ? '2½ ր' : sec >= 120 ? '2 ր' : sec + ' վ'; }
function unitOf(id){ const u = exInfo(id).unit; return u === 'm' ? 'մ' : u === 'side' ? 'կրկն./կողմ' : 'կրկն.'; }
const PH = {
  pre:{t:'Մինչև մեկնարկը',s:'Մինչև մեկնարկը'},
  base:{t:'Վերաադապտացիա (Բլոկ 0)',s:'Բլոկ 0',d:'Տեխնիկա, ջլեր, ելակետային չափումներ։ Ուտում ես գնահատված պահպանման մակարդակով, որ կշռի դինամիկայից չափենք քո իրական ծախսը։ Դեֆիցիտ չկա։'},
  cutA:{t:'Դեֆիցիտ A',s:'Դեֆիցիտ A',d:'Թիրախ՝ −0,3…−0,5% քաշ շաբաթական։ Ուժը պահում ենք. ուժի պահպանումը մկանի պահպանման լավագույն տնային ցուցիչն է։'},
  brk:{t:'Դիետիկ դադար',s:'Դադար',d:'Պլանային դադար՝ պահպանման կալորիայով։ Սա ծրագրի մաս է, ոչ թե խախտում։'},
  cutB:{t:'Դեֆիցիտ B',s:'Դեֆիցիտ B',d:'Երկրորդ դեֆիցիտ։ 16-րդ շաբաթի InBody-ն և 17-րդ շաբաթի որոշումը որոշում են, թե ինչպես է այն ավարտվում։'},
  ret:{t:'Վերադարձ պահպանման',s:'Վերադարձ',d:'Կալորիան աստիճանաբար բարձրանում է մինչև պահպանում։ Մկանային փուլը սկսվում է 27-րդ շաբաթից։'},
  gain:{t:'Մկանային փուլ',s:'Մկանային փուլ',d:'Ավելցուկ ≈ +250 կկալ, թիրախ՝ +0,15…0,5% քաշ շաբաթական։ Նույն վարժությունները, ավելացող ծավալ։'}
};
const KIND = {
  first:'Ընտրիր քաշ, որով կհասնես կրկնությունների նվազագույն թվին և դեռ մի քանի կրկնություն էլ կկարողանաս անել։',
  up:'Բոլոր սեթերում հասել ես կրկնությունների առավելագույն թվին։ Ավելացրու քաշը',
  reps:'Նույն քաշով յուրաքանչյուր սեթում մեկ կրկնություն ավելացրու։',
  hold:'Նախորդ անգամ պահուստային կրկնությունները նախատեսվածից քիչ էին։ Նույն քաշով արա նույնքան կրկնություն՝ հետևելով կատարման ձևին։',
  repeat:'Նախորդ անգամ նախատեսվածից քիչ կրկնություն ես արել։ Կրկին փորձիր նույն քաշով։',
  reset:'Երկու մարզում անընդմեջ չես հասել կրկնությունների նվազագույն թվին։ Քաշը նվազեցրու մոտ 7,5%-ով և կլորացրու ըստ հասանելի քաշերի։',
  deload:'Թեթևացման շաբաթ է։ Սեթերի թիվը կիսիր, քաշը պահիր և մեկ կրկնություն ավելի թող պահուստում։',
  resume:'Թեթևացումից հետո վերադարձիր նախկին քաշին և սկսիր կրկնությունների նվազագույն թվից։',
  harder:'Հասել ես կրկնությունների առավելագույն թվին։ Դանդաղեցրու իջեցումը մինչև 3 վայրկյան կամ ավելացրու քաշը։'
};

