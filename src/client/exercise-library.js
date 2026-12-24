const EXERCISE_GUIDES = {
  machine_shrug:{formKey:'exercise.shrugForm',mistakesKey:'exercise.shrugMistakes'},
  db_shrug:{formKey:'exercise.shrugForm',mistakesKey:'exercise.shrugMistakes'},
  barbell_shrug:{formKey:'exercise.shrugForm',mistakesKey:'exercise.shrugMistakes'},
  kettlebell_upright_row:{formKey:'exercise.kettlebellUprightRowForm',mistakesKey:'exercise.kettlebellUprightRowMistakes'},
  bulgarian_hack_squat:{
    formKey:'exercise.bulgarianHackForm', mistakesKey:'exercise.bulgarianHackMistakes',
    reel:'https://www.instagram.com/reel/Dffqg6ZyUoY/', photo:'/guide-media/bulgarian-hack-squat-reel.webp'
  },
  "squat": {
    "form": "Ձողը դիր մեջքի վերին մասում և ոտքերն ամուր դիր հատակին։ Նստիր կոնքով ու ծնկներով, ապա կանգնիր՝ ամբողջ թաթով հրելով հատակը։",
    "mistakes": "Կրունկները բարձրացնելը, ծնկները դեպի ներս թողնելը, վերահսկելի խորությունից ներքև իջնելը։"
  },
  "rdl": {
    "form": "Կանգնիր՝ ձողը ազդրերի մոտ, ծնկները թեթև ծալած։ Կոնքը տար հետ՝ ձողը պահելով ոտքերին մոտ։ Վերադարձիր կանգնած դիրքի, երբ ազդրերի հետևում ձգում զգաս։",
    "mistakes": "Շարժումը նստվածքի վերածելը, ձողը մարմնից հեռացնելը, մեջքը կլորացնելը։"
  },
  "leg_press": {
    "form": "Ամբողջ թաթերով հենվիր հարթակին։ Իջեցրու այնքան, որ կոնքը մնա նստատեղին։ Հրիր հարթակը՝ ծնկները պահելով թաթերի ուղղությամբ։",
    "mistakes": "Գոտկատեղը հենակից պոկելը, ծնկները ներս թողնելը կամ ավարտին կտրուկ ուղղելը։"
  },
  "leg_curl": {
    "form": "Ծունկը հավասարեցրու մեքենայի առանցքին, գլանը դիր կոճից վեր, ամրացրու ազդրերը։ Կրունկները տար նստատեղի տակ և դանդաղ վերադարձրու։",
    "mistakes": "Մեքենայի առանցքը սխալ կարգավորելը, կոնքը բարձրացնելը, գլանը բաց թողնելը։"
  },
  "calf": {
    "form": "Հենվիր թաթերի առջևի մասով։ Ծնկների դիրքը պահիր կայուն, բարձրացրու կրունկները և վերահսկված իջեցրու։",
    "mistakes": "Ցատկերով բարձրանալը, ծնկներով շարժվելը, կոճերը կողք թեքելը։"
  },
  "pallof": {
    "form": "Կանգնիր բլոկին կողքով և բռնակը պահիր կրծքի մոտ։ Հրիր ուղիղ առաջ՝ թույլ չտալով, որ բլոկը պտտի իրանդ։ Վերադարձրու կրծքին։",
    "mistakes": "Մարմինը դեպի բլոկ պտտելը, կողք թեքվելը, չափից ծանր բեռ ընտրելը։"
  },
  "carry": {
    "form": "Մեկ ձեռքով բռնիր ծանրությունը և քայլիր հանգիստ, կարճ քայլերով։ Ուսերն ու կոնքը պահիր նույն մակարդակին։ Կրկնիր մյուս կողմով։",
    "mistakes": "Դեպի ծանրությունը կամ հակառակ կողմը թեքվելը, ուսը բարձրացնելը, ծանրությունը ճոճելը։"
  },
  "incline_db": {
    "form": "Թեք նստարանին ոտքերդ հենիր հատակին։ Հանտելներն իջեցրու կրծքի վերին մասի երկու կողմում, հետո հրիր վեր՝ դաստակները պահելով արմունկների վերևում։",
    "mistakes": "Նստարանը չափից ուղղաձիգ դնելը, արմունկները լայն բացելը, չափից խոր իջնելը։"
  },
  "cs_row": {
    "form": "Կուրծքը հենիր թեք նստարանին։ Արմունկները տար հետ, ապա ձեռքերը վերահսկված բաց թող ներքև։",
    "mistakes": "Կուրծքը նստարանից բարձրացնելը, ուսերը դեպի ականջները քաշելը, թափով ձգելը։"
  },
  "db_ohp": {
    "form": "Նստիր՝ ոտքերդ հատակին։ Հանտելները պահիր ուսերի կողքին, մամլիր վեր և դանդաղ վերադարձիր նույն կետին։",
    "mistakes": "Գոտկատեղը չափազանց կորացնելը, դաստակները հետ ծալելը, անկառավարելի իջեցնելը։"
  },
  "lat_pd": {
    "form": "Ազդրերը ամրացրու հենակով։ Ձողը բռնիր ուսերից փոքր-ինչ լայն և քաշիր դեպի կրծքի վերին մասը՝ արմունկներն իջեցնելով։",
    "mistakes": "Ձողը գլխի հետև տանելը, ծայրահեղ լայն բռնումը, մարմնով հետ ճոճվելը։"
  },
  "lat_raise": {
    "form": "Բռնիր ստորին բլոկի բռնակը կողքից։ Թեթև ծալած արմունկով ձեռքը բարձրացրու կողք և փոքր-ինչ առաջ՝ մոտ ուսի բարձրության։",
    "mistakes": "Ուսը դեպի ականջ բարձրացնելը, իրանով թափ տալը, բռնակը արագ բաց թողնելը։"
  },
  "cable_fly": {
    "form": "Մի ոտքը դիր առաջ և թեթև ծալիր արմունկները։ Ձեռքերը աղեղով մոտեցրու կրծքի դիմաց, ապա բացիր մինչև հարմար ձգում։",
    "mistakes": "Արմունկի անկյունը անընդհատ փոխելը, մալուխները շատ հետ թողնելը, մարմնով հրելը։"
  },
  "face_pull": {
    "form": "Պարանը դիր մոտ աչքերի բարձրությանը։ Քաշիր դեպի դեմքը, պարանի ծայրերը տար քունքերի երկու կողմ և դանդաղ վերադարձրու։",
    "mistakes": "Իրանով հետ ընկնելը, ուսերը բարձրացնելը, պարանն ուղղակի դեպի կուրծք քաշելը։"
  },
  db_pullover:{formKey:'exercise.dumbbellPulloverForm',mistakesKey:'exercise.dumbbellPulloverMistakes'},
  single_arm_pushdown:{formKey:'exercise.singleArmPushdownForm',mistakesKey:'exercise.singleArmPushdownMistakes'},
  "pushdown": {
    "form": "Արմունկները պահիր կողքերիդ մոտ։ Ուղղիր նախաբազուկները դեպի ներքև, ապա դանդաղ ծալիր արմունկները։",
    "mistakes": "Իրանով սեղմելը, արմունկներն առաջ ու հետ տանելն ու դաստակները կոտրելը։"
  },
  "trap_dl": {
    "form": "Կանգնիր շրջանակի մեջտեղում և բռնիր երկու բռնակները։ Ոտքերով հրիր հատակը, ուղղիր կոնքն ու ծնկները և իջեցրու նույն ուղով։",
    "mistakes": "Մեկ կողմով շուտ բարձրանալը, մեջքը կլորացնելը, ավարտին հետ թեքվելը։"
  },
  "flat_db": {
    "form": "Պառկիր հարթ նստարանին, ոտքերը՝ հատակին։ Հանտելներն իջեցրու կրծքի երկու կողմում և սեղմիր վեր՝ դաստակները պահելով արմունկների վերևում։",
    "mistakes": "Արմունկները շատ լայն բացելը, հանտելներն իրար խփելը, կոնքը նստարանից բարձրացնելը։"
  },
  "sa_row": {
    "form": "Մի ձեռքով հենվիր նստարանին և իրանդ պահիր կայուն։ Հանտելը քաշիր դեպի կոնքը, հետո իջեցրու՝ առանց իրանը պտտելու։",
    "mistakes": "Բարձրացնելիս իրանը բացելն ու ուսը վեր քաշելը, հանտելը թափով սկսելն ու գցելը։"
  },
  "lunge": {
    "form": "Արա վերահսկվող քայլ առաջ և ծալիր երկու ծնկները։ Հրիր հատակը առջևի ոտքով և անցիր հաջորդ քայլին։",
    "mistakes": "Ոտքերը մեկ գծի վրա դնելը, առջևի ծնկի ներս ընկնելը, հատակից հետին ոտքով թափ վերցնելը։"
  },
  "back_ext": {
    "form": "Հենակը դիր կոնքածալից ներքև։ Կոնքից ծալվելով իջեցրու իրանը, հետո բարձրացրու մինչև ոտքերի հետ մոտ մեկ գիծ կազմելը։",
    "mistakes": "Գոտկատեղը վերևում հետ ծռելը, շարժումը մեջքից սկսելը, թափ օգտագործելը։"
  },
  "ez_curl": {
    "form": "Բռնիր ձողի թեք հատվածները։ Արմունկները պահիր կողքերիդ մոտ, բարձրացրու ձողն ու դանդաղ իջեցրու։",
    "mistakes": "Կոնքով թափ տալը, դաստակները ծալելը, արմունկները զգալիորեն առաջ տանելն ու արագ իջեցնելը։"
  },
  "knee_raise": {
    "form": "Կախվիր ձողից և նախ հանդարտեցրու ճոճումը։ Ծնկները բարձրացրու դեպի իրան՝ կոնքը թեթև ներս ծալելով, հետո դանդաղ իջեցրու։",
    "mistakes": "Ոտքերով թափ վերցնելը, գոտկատեղը չափից կորացնելը, իջնելիս շարժումը բաց թողնելը։"
  },
  "hack_squat": {
    "form": "Մեջքն ու ուսերը հենիր բարձիկներին։ Ամբողջ թաթով հրիր հարթակը և իջեցրու այնքան, որ հենումն ու ծնկների ուղղությունը պահպանվեն։",
    "mistakes": "Կրունկները պոկելը, ծնկները ներս թողնելը, սահնակը կտրուկ կանգնեցնելը։"
  },
  "goblet": {
    "form": "Հանտելը պահիր կրծքի մոտ։ Ծալիր կոնքն ու ծնկները մինչև վերահսկելի խորություն և կանգնիր ամբողջ թաթով հրելով։",
    "mistakes": "Հանտելը մարմնից հեռացնելը, կրունկները բարձրացնելը, ծնկների ներս ընկնելը։"
  },
  "bss": {
    "form": "Հետևի թաթը դիր կայուն հենակի վրա։ Առջևի ոտքի վրա իջիր ուղիղ ներքև և նույն ոտքով հրիր ու վեր կաց։",
    "mistakes": "Հետևի ոտքով հրելը, առջևի թաթի կրունկը բարձրացնելը, շատ նեղ դիրք ընդունելը։"
  },
  "reverse_lunge": {
    "form": "Քայլ արա հետ։ Ծալիր երկու ծնկներն ու իրանդ պահիր կայուն։ Հիմնականում առջևի ոտքով հրիր և վերադարձիր կանգնած դիրքի։",
    "mistakes": "Ոտքերը խաչելը, առջևի կրունկը բարձրացնելը, հետ գնալիս ընկնելը։"
  },
  "conv_dl": {
    "form": "Ձողը դիր թաթի միջնամասի վերևում։ Կոնքից ծալվիր, բռնիր ձողը և հրիր հատակը՝ ձողը մոտ պահելով ոտքերին։ Կանգնիր ուղիղ։",
    "mistakes": "Ձողը մարմնից հեռացնելը, հատակից կտրուկ պոկելը, վերջում մեջքով հետ թեքվելը։"
  },
  "db_rdl": {
    "form": "Հանտելները պահիր ազդրերին մոտ և թեթև ծալիր ծնկները։ Կոնքը տար հետ մինչև ազդրի հետևում ձգում և վերադարձիր կանգնած դիրքի։",
    "mistakes": "Ծնկները շարունակ ծալելը, հանտելներն առաջ տանելը, մեջքը կլորացնելը։"
  },
  "lying_curl": {
    "form": "Փորի վրա պառկիր այնպես, որ ծնկները համընկնեն մեքենայի առանցքին։ Կրունկները քաշիր դեպի հետույքը, կոնքը պահիր բարձիկին։",
    "mistakes": "Կոնքը բարձրացնելը, գոտկատեղը կորացնելը, քաշն արագ գցելը։"
  },
  "seated_calf": {
    "form": "Թաթերի առջևի մասը դիր հարթակին, բարձիկը՝ ազդրերին։ Շարժիր կրունկները վեր ու վար՝ առանց ծնկներով հրելու։",
    "mistakes": "Ներքևում զսպանակվելը, կիսատ շարժումները և կոճերի կողք թեքվելը։"
  },
  "lp_calf": {
    "form": "Օգտագործիր միայն սրունքների աշխատանքի համար հարմար մեքենա։ Թաթերի առջևի մասը վստահ հենիր հարթակին և շարժիր միայն կոճերը։",
    "mistakes": "Սայթաքուն կամ փոքր հենում, ծնկներից հրելն ու ծայրամասում կրունկները թափով իջեցնելը։"
  },
  "dead_bug": {
    "form": "Մեջքի վրա պառկիր, ձեռքերը՝ վեր, ծնկները՝ ծալած։ Դանդաղ հեռացրու հակառակ ձեռքն ու ոտքը։ Վերադարձիր և փոխիր կողմը։",
    "mistakes": "Գոտկատեղը հատակից բարձրացնելը, չափից երկար պարզվելը, արագ կողմ փոխելը։"
  },
  "farmer": {
    "form": "Երկու ձեռքերում պահիր համաչափ ծանրություններ։ Քայլիր ուղիղ ու վերահսկված՝ քաշերը մարմնի կողքերին։",
    "mistakes": "Ուսերը վեր քաշելը, ծանրությունները ճոճելը, շտապ կամ չափազանց երկար քայլերը։"
  },
  "incline_machine": {
    "form": "Բռնակները դիր կրծքի վերին մասի բարձրությանը և մեջքը պահիր հենակին։ Հրիր թեք վեր, ապա սահուն վերադարձիր։ Միևնույն սարքի սեթերը համեմատելու համար գրանցիր երկու կողմերի սկավառակների ընդհանուր քաշը։",
    "mistakes": "Նստատեղի սխալ բարձրությունը, կոնքը բարձրացնելը, բռնակները կտրուկ հետ թողնելը։"
  },
  "machine_press": {
    "form": "Բռնակները կարգավորիր կրծքի միջնամասի բարձրությանը։ Նստիր մեջքով հենված, հրիր առաջ, հետո դանդաղ վերադարձրու։",
    "mistakes": "Ուսերն առաջ գցելը, արմունկները կտրուկ ուղղելը, բռնակները բաց թողնելը։"
  },
  "iso_lateral_press": {
    "form": "Պառկիր նստարանին՝ բռնակները կրծքի միջնամասի բարձրությանը։ Երկու բռնակը միասին հրիր վեր, ապա սահուն իջեցրու։ Լայն կամ նեղ բռնվածքը և քաշի գրանցման ձևը պահիր նույնը, որ սեթերը համեմատելի լինեն։",
    "mistakes": "Մի կողմն ավելի արագ հրելը, ուսերն առաջ գցելը, բռնակները կտրուկ իջեցնելը։"
  },
  "bench": {
    "form": "Ոտքերը դիր հատակին ու թիակները հենիր նստարանին։ Ձողը վերահսկված իջեցրու կրծքին և մամլիր վեր։ Օգտագործիր անվտանգության հենակներ կամ օգնող մարդ։",
    "mistakes": "Ձողը կրծքից հետ ցատկեցնելը, դաստակները չափից հետ ծալելը, նստարանից կոնքը պոկելը։"
  },
  "seated_row": {
    "form": "Թաթերը հենիր հարթակին, ծնկները թող թեթև ծալած։ Բռնակը քաշիր դեպի ստորին կողերը՝ արմունկները հետ տանելով, ապա դանդաղ բացիր ձեռքերը։",
    "mistakes": "Իրանով ճոճվելը, ուսերը վեր քաշելը, մալուխը կտրուկ բաց թողնելը։"
  },
  "machine_row": {
    "form": "Կարգավորիր նստատեղը, որ բռնակներին հասնես առանց ուսերը վեր քաշելու։ Քաշիր՝ արմունկները հետ տանելով։ Եթե կա կրծքի հենակ, պահիր շփումը։",
    "mistakes": "Իրանով թափ տալը, ուսերը բարձրացնելը, ծանրությանը թույլ տալը՝ արագ քեզ առաջ քաշի։"
  },
  "machine_ohp": {
    "form": "Նստատեղը կարգավորիր, որ բռնակները սկսեն ուսերի մոտ։ Մեջքը հենիր, մամլիր վեր և իջեցրու առանց կտրուկ կանգի։",
    "mistakes": "Նստատեղը շատ ցածր դնելը, գոտկատեղը կորացնելը, քաշը արագ իջեցնելը։"
  },
  "neutral_pd": {
    "form": "Բռնիր զուգահեռ բռնակները, ազդրերը ամրացրու։ Արմունկները տար ներքև՝ բռնակը հասցնելով վերին կրծքին, հետո ձգվիր վեր վերահսկված։",
    "mistakes": "Իրանով հետ ճոճվելը, բռնակը որովայնին քաշելը, ձեռքերը վեր բաց թողնելը։"
  },
  "db_lat_raise": {
    "form": "Հանտելները պահիր կողքերիդ մոտ։ Թեթև ծալած արմունկներով բարձրացրու կողք և փոքր-ինչ առաջ, մինչև մոտ ուսերի բարձրությունը։",
    "mistakes": "Ծնկներով կամ իրանով թափ տալը, ուսերը դեպի ականջները քաշելը, քաշը գցելը։"
  },
  "pec_deck": {
    "form": "Նստատեղը կարգավորիր, որ արմունկներն ու բռնակները հարմար դիրքում լինեն կրծքի մոտ։ Ձեռքերն աղեղով մոտեցրու և դանդաղ բացիր։",
    "mistakes": "Ուսերն առաջ գցելը, չափից հետ բացվելը, ծանրության սալերը իրար խփելը։"
  },
  "rev_pec": {
    "form": "Նստիր դեմքով դեպի հենակը։ Թեթև ծալած արմունկներով ձեռքերը բացիր կողքեր՝ կուրծքը հենակին պահելով։",
    "mistakes": "Ուսերը բարձրացնելը, կուրծքը հենակից պոկելը, ձեռքերով շատ հետ գնալը։"
  },
  "oh_ext": {
    "form": "Կանգնիր մեջքով դեպի բլոկը՝ պարանը գլխի հետևում։ Իրանդ կայուն պահելով ուղղիր արմունկները առաջ ու վեր, ապա դանդաղ ծալիր։",
    "mistakes": "Գոտկատեղը կորացնելը, արմունկները շատ լայն բացելը, ամբողջ ձեռքով ճոճվելը։"
  },
  "db_oh_ext": {
    "form": "Հանտելը երկու ձեռքով պահիր գլխավերևում։ Ծալիր արմունկները՝ իջեցնելով հանտելը գլխի հետև, ապա ուղղիր՝ բազուկները կայուն պահելով։",
    "mistakes": "Արմունկները շատ բացելը, գոտկատեղը կորացնելը, հանտելն ավելի խոր իջեցնելը, քան կարող ես վերահսկել։"
  },
  "db_curl": {
    "form": "Հանտելները պահիր կողքերիդ մոտ։ Ծալիր արմունկները՝ դաստակները կայուն պահելով, հետո վերահսկված իջեցրու։",
    "mistakes": "Կոնքով թափ տալը, դաստակները ծալելը, իջնելու հատվածը շտապելը։"
  },
  "captain": {
    "form": "Նախաբազուկները հենիր բարձիկներին ու մեջքը պահիր հենակին։ Ծնկները բարձրացրու՝ կոնքը փոքր-ինչ ներս ծալելով, ապա դանդաղ իջեցրու։",
    "mistakes": "Ուսերի մեջ կախվելը, ոտքերը ճոճելը ու գոտկատեղը կորացնելը։"
  },
  "hyper_bw": {
    "form": "Ծնկներն ու ափերը հենիր հատակին։ Պարզիր հակառակ ձեռքն ու ոտքը՝ իրանը կայուն պահելով, հետո փոխիր կողմը։",
    "mistakes": "Կոնքը պտտելը, ոտքը չափից բարձր տանելը, գոտկատեղը կորացնելը։"
  },
  "wall_push": {
    "form": "Ափերը դիր պատին՝ մոտ կրծքի բարձրությանը։ Պահիր մարմինը մեկ գծով, մոտեցիր պատին արմունկները ծալելով և հրիր հետ։",
    "mistakes": "Կոնքն առաջ թողնելը, ուսերը վեր քաշելը, արմունկները ուղիղ կողք բացելը։"
  },
  "prone_w": {
    "form": "Փորի վրա պառկիր և ծալիր արմունկները՝ ձեռքերով W կազմելով։ Թեթև բարձրացրու ձեռքերը և դանդաղ իջեցրու՝ վիզը հանգիստ պահելով։",
    "mistakes": "Գլուխը կամ գոտկատեղը հետ ծռելը, ուսերը վեր քաշելը, ձեռքերով թափ տալը։"
  },
  "chair_squat": {
    "form": "Նստիր կայուն աթոռի եզրին, թաթերը՝ հատակին։ Թեթև առաջ թեքվիր ու կանգնիր, հետո դանդաղ նստիր։",
    "mistakes": "Աթոռին ընկնելը, ծնկները ներս թողնելը, ոտքերը շատ առաջ դնելը։"
  },
  "glute_bridge": {
    "form": "Մեջքի վրա պառկիր՝ ծնկները ծալած։ Թաթերով հրիր հատակը և բարձրացրու կոնքը մինչև ազդրերն ու իրանը մոտ մեկ գիծ կազմեն։",
    "mistakes": "Գոտկատեղը բարձրագույն կետում ծռելը, ծնկները ներս թողնելը, թաթերը շատ հեռու դնելը։"
  },
  "bw_calf": {
    "form": "Թեթև բռնվիր կայուն հենակից։ Բարձրացրու կրունկները՝ մարմնի քաշը պահելով թաթերի վրա, հետո վերահսկված իջեցրու։",
    "mistakes": "Ձեռքերով քեզ վեր քաշելը, ծնկներով թափ տալը, կոճերը դրսի եզրին գլորելը։"
  },
  "plank": {
    "form": "Նախաբազուկները դիր հատակին՝ արմունկներն ուսերի տակ։ Գլուխը, կոնքն ու ոտքերը պահիր մեկ գծի վրա և շարունակիր շնչել։",
    "mistakes": "Կոնքը կախելը կամ չափից բարձրացնելը, շունչը պահելը։"
  },
  "side_plank": {
    "form": "Կողքով հենվիր նախաբազկին՝ արմունկն ուսի տակ։ Բարձրացրու կոնքը, պահիր իրանը ուղիղ և կրկնիր մյուս կողմով։",
    "mistakes": "Կոնքը հատակին մոտ թողնելը, կուրծքը ներքև պտտելը, ուսը դեպի ականջը բարձրացնելը։"
  }
};

Object.assign(EXERCISE_GUIDES, {
  "db_floor_press": {"form":"Պառկիր մեջքի վրա՝ ծնկները ծալած։ Հանտելներն իջեցրու մինչև բազուկները թեթև դիպչեն հատակին, ապա հրիր վեր։","mistakes":"Արմունկները հատակին հարվածելը և դաստակները հետ ծալելը։"},
  "db_reverse_curl": {"form":"Հանտելները բռնիր ափերը դեպի ներքև։ Արմունկները կողքերիդ մոտ պահելով՝ բարձրացրու և վերահսկված իջեցրու։","mistakes":"Իրանով թափ տալը և դաստակները ծալելը։"},
  "db_wrist_curl": {"form":"Նախաբազուկները հենիր ազդրերիդ՝ ափերը վեր։ Միայն դաստակներով բարձրացրու և դանդաղ իջեցրու հանտելները։","mistakes":"Նախաբազուկները հենարանից բարձրացնելը և թափով շարժվելը։"},
  "heel_dig_bridge": {"form":"Պառկիր մեջքի վրա, կրունկները դիր ծնկներից մի փոքր առաջ։ Սեղմիր կրունկները հատակին և բարձրացրու կոնքը։","mistakes":"Գոտկատեղը չափից կորացնելը և կրունկները հատակից կտրելը։"},
  "side_lying_adduction": {"form":"Պառկիր կողքի վրա, վերևի ոտքը դիր ներքևինի դիմաց։ Ներքևի ուղիղ ոտքը բարձրացրու և դանդաղ իջեցրու։","mistakes":"Կոնքը հետ շրջելը և ոտքը թափով բարձրացնելը։"},
  "prone_back_extension": {"form":"Պառկիր փորի վրա։ Ոտքերը թող հատակին, հայացքը՝ ներքև։ Կուրծքը մի փոքր բարձրացրու և դանդաղ իջեցրու։","mistakes":"Պարանոցը հետ գցելը և կուրծքը չափազանց բարձր բարձրացնելը։"},
  "incline_barbell": {"form":"Հենվիր թեք նստարանին։ Ձողն իջեցրու դեպի կրծքի վերին մասը, ապա վերահսկված հրիր վեր։","mistakes":"Մեջքը չափազանց կորացնելը և ձողը կրծքից հետ ցատկեցնելը։"},
  "smith_incline": {"form":"Նստարանը դիր այնպես, որ ձողն իջնի դեպի կրծքի վերին մասը։ Մինչև սեթը կարգավորիր ապահովիչները։","mistakes":"Նստարանը շատ առաջ կամ հետ դնելը և ապահովիչները չկարգավորելը։"},
  "smith_flat": {"form":"Նստարանը կենտրոնացրու ձողի տակ և կարգավորիր ապահովիչները։ Ձողը վերահսկված իջեցրու դեպի կուրծքը։","mistakes":"Ձողի հետագծին անհարմար դիրքով հարմարվելը և ձողը կրծքից հետ ցատկեցնելը։"},
  "decline_bench": {"form":"Ոտքերն ամրացրու նստարանի հենակներին։ Ձողը վերահսկված իջեցրու դեպի կրծքի ստորին մասը։","mistakes":"Ոտքերն առանց հենակի թողնելը և ձողն արագ իջեցնելը։"},
  "push_up": {"form":"Ձեռքերը դիր ուսերից մի փոքր լայն։ Մարմինը պահիր մեկ գծով և կուրծքն իջեցրու ձեռքերի միջև։","mistakes":"Կոնքը կախելը և արմունկները չափազանց կողք բացելը։"},
  "dip": {"form":"Բռնիր զուգափայտերը, սահուն ծալիր արմունկները և հրիր վեր՝ ուսերը վերահսկելով։","mistakes":"Ուսերը վեր քաշելը և հարմար շարժման սահմանը ուժով անցնելը։"},
  "pull_up": {"form":"Բռնիր ձողը ափերով առաջ։ Արմունկները ձգիր ներքև և իջիր վերահսկված։","mistakes":"Ոտքերով թափ վերցնելը և իջնելիս կախ ընկնելը։"},
  "chin_up": {"form":"Բռնիր ձողը ափերով դեպի քեզ։ Ձգվիր վեր՝ առանց մարմինը ճոճելու, ապա սահուն իջիր։","mistakes":"Գլուխը առաջ ձգելը և թափով բարձրանալը։"},
  "straight_arm_pd": {"form":"Արմունկները թող թեթև ծալված և գրեթե անշարժ։ Բռնակը աղեղով տար մինչև ազդրերը։","mistakes":"Արմունկների ծալումն ու բացումը և իրանով թափ տալը։"},
  "plate_tbar": {"form":"Կուրծքը պահիր հենակին և բռնակները ձգիր դեպի մարմին։ Քաշը սահուն վերադարձրու։","mistakes":"Հենակից կտրվելը և քաշը հետ գցելը։"},
  "bent_barbell_row": {"form":"Կոնքից թեքվիր առաջ և պահիր իրանի դիրքը։ Ձողը ձգիր դեպի որովայնի վերին մասը։","mistakes":"Իրանով թափ տալը և մեջքի դիրքը ամեն կրկնության ժամանակ փոխելը։"},
  "leg_extension": {"form":"Ծնկները համընկեցրու մեքենայի առանցքին և հենակը դիր սրունքների ստորին հատվածում։ Ոտքերը ուղղիր սահուն։","mistakes":"Կոնքը նստատեղից բարձրացնելը և քաշը կտրուկ իջեցնելը։"},
  "single_leg_press": {"form":"Ոտքը դիր հարթակին և ծնկի ուղղությունը պահիր թաթի ուղղությամբ։ Կոնքը պահիր հենակին։","mistakes":"Կոնքը պտտելը և ծունկը ներս թողնելը։"},
  "pendulum_squat": {"form":"Ոտքերը դիր հարթակին և ուսերը հենիր բարձիկներին։ Ծնկները պահիր թաթերի ուղղությամբ։","mistakes":"Կրունկները բարձրացնելը և շարժման ստորին կետում զսպանակի պես հետ հրելը։"},
  "smith_squat": {"form":"Կարգավորիր ապահովիչները և ընտրիր ոտքերի դիրք, որը թույլ է տալիս ամբողջ թաթով հենվել։","mistakes":"Ապահովիչները չկարգավորելը և ծնկները ներս թողնելը։"},
  "hip_thrust": {"form":"Թիակների ստորին հատվածը հենիր նստարանին։ Կոնքը բարձրացրու՝ շարժումը կատարելով կոնքազդրային հոդերից։","mistakes":"Վերին կետում գոտկատեղը չափից ավելի կորացնելը և գլխով հետ ընկնելը։"},
  "hip_thrust_machine": {"form":"Կարգավորիր կոնքի բարձիկը և ոտքերը հենիր հարթակին։ Կոնքը բարձրացրու ու սահուն իջեցրու։","mistakes":"Քաշը գոտկատեղով բարձրացնելը և հարթակից կրունկները կտրելը։"},
  "hip_abduction": {"form":"Թաթերը պահիր հենակներին և ազդրերով բացիր բարձիկները։ Վերադարձիր վերահսկված։","mistakes":"Իրանով թափ տալը և քաշը հետ գցելը։"},
  "hip_adduction": {"form":"Բարձիկների սկզբնական դիրքը հարմարեցրու քեզ։ Ազդրերը սահուն մոտեցրու և նույն կերպ բացիր։","mistakes":"Չափազանց լայն սկզբնական դիրքը և թափով փակելը։"},
  "cable_kickback": {"form":"Կոճի կապը ամրացրու և բռնվիր հենակից։ Ոտքը տար հետ՝ կոնքը ուղիղ պահելով։","mistakes":"Գոտկատեղը չափից կորացնելը և կոնքը կողք պտտելը։"},
  "cable_crunch": {"form":"Պարանը պահիր գլխի մոտ և կողերը մոտեցրու կոնքին։ Ձեռքերի դիրքը գրեթե անշարժ պահիր։","mistakes":"Պարանը ձեռքերով ներքև ձգելը և կոնքով հետ նստելը։"},
  "ab_crunch_machine": {"form":"Հարմարեցրու նստատեղը և կողերը մոտեցրու կոնքին։ Վերադարձիր դանդաղ։","mistakes":"Բռնակներից ձեռքերով թափ վերցնելը և քաշը հետ գցելը։"},
  "hollow_hold": {"form":"Գոտկատեղը պահիր հատակին։ Ձեռքերն ու ոտքերը դիր այնպիսի բարձրության վրա, որ կարողանաս պահել դիրքը։","mistakes":"Գոտկատեղը հատակից կտրելը և շունչը պահելը։"},
  "incline_db_curl": {"form":"Մեջքը հենիր նստարանին և հանտելները բարձրացրու արմունկները ծալելով։ Բազուկները պահիր գրեթե անշարժ։","mistakes":"Ուսերը առաջ բերելը և հանտելները թափով բարձրացնելը։"},
  "hammer_curl": {"form":"Ափերը պահիր իրար դիմաց։ Ծալիր արմունկները՝ բազուկները մարմնի կողքերին պահելով։","mistakes":"Իրանով թափ տալը և դաստակները ծալելը։"},
  "preacher_curl": {"form":"Բազուկները հենիր բարձիկին։ Բռնակը սահուն բարձրացրու ու իջեցրու՝ արմունկների դիրքը պահելով։","mistakes":"Բազուկները հենակից պոկելը և քաշը կտրուկ իջեցնելը։"},
  "cable_curl": {"form":"Բռնակը բարձրացրու արմունկները ծալելով։ Բազուկները պահիր մարմնի կողքերին։","mistakes":"Իրանով հետ թեքվելը և արմունկներն առաջ բերելը։"},
  "lateral_raise_machine": {"form":"Նստատեղն այնպես կարգավորիր, որ բարձիկները հարմար հենվեն բազուկներին։ Բարձրացրու բազուկները կողք։","mistakes":"Ուսերը դեպի ականջները քաշելը և քաշը թափով բարձրացնելը։"},
  "incline_db_fly": {"form":"Արմունկները թեթև ծալած պահիր և հանտելները աղեղով մոտեցրու իրար։","mistakes":"Շարժումը մամլման վերածելը և ձեռքերը չափազանց խորը իջեցնելը։"},
  "ez_skullcrusher": {"form":"Պառկիր նստարանին։ Բազուկների դիրքը պահելով՝ ծալիր արմունկները և վերահսկված ուղղիր։","mistakes":"Արմունկները շատ լայն բացելը և ձողը թափով իջեցնելը։"},
  "kettlebell_swing": {"form":"Կոնքից թեքվիր և գիրան առաջ տար կոնքի արագ ուղղումով։ Ձեռքերը միայն ուղղորդում են գիրան։","mistakes":"Շարժումը նստվածքի վերածելը և գիրան ձեռքերով բարձրացնելը։"}
});

Object.assign(ALTS, {
  incline_machine:['incline_db','incline_barbell','smith_incline'],
  incline_db:[...ALTS.incline_db,'incline_barbell','smith_incline'],
  incline_barbell:['incline_db','incline_machine','smith_incline'],
  smith_incline:['incline_db','incline_machine','incline_barbell'],
  bench:['flat_db','machine_press','smith_flat'],
  iso_lateral_press:['machine_press','flat_db','smith_flat'],
  leg_press:[...ALTS.leg_press,'pendulum_squat'],
  lat_pd:[...ALTS.lat_pd,'pull_up'],
  cs_row:[...ALTS.cs_row,'plate_tbar'],
});

const REPDB_FRAMES = {
  db_floor_press:["/guide-media/repdb-240f8021-db_floor_press-0.webp","/guide-media/repdb-240f8021-db_floor_press-1.webp"],
  db_reverse_curl:["/guide-media/repdb-240f8021-db_reverse_curl-0.webp","/guide-media/repdb-240f8021-db_reverse_curl-1.webp"],
  machine_shrug:["/guide-media/repdb-240f8021-machine_shrug-0.webp", "/guide-media/repdb-240f8021-machine_shrug-1.webp"],
  db_shrug:["/guide-media/repdb-240f8021-db_shrug-0.webp","/guide-media/repdb-240f8021-db_shrug-1.webp"],
  barbell_shrug:["/guide-media/repdb-240f8021-barbell_shrug-0.webp","/guide-media/repdb-240f8021-barbell_shrug-1.webp"],
  db_wrist_curl:["/guide-media/repdb-240f8021-db_wrist_curl-0.webp","/guide-media/repdb-240f8021-db_wrist_curl-1.webp"],
  side_lying_adduction:["/guide-media/repdb-240f8021-side_lying_adduction-0.webp","/guide-media/repdb-240f8021-side_lying_adduction-1.webp"],
  decline_bench:["/guide-media/repdb-240f8021-decline_bench-0.webp","/guide-media/repdb-240f8021-decline_bench-1.webp"],
  lateral_raise_machine:["/guide-media/repdb-240f8021-lateral_raise_machine-0.webp","/guide-media/repdb-240f8021-lateral_raise_machine-1.webp"],
  calf:["/guide-media/repdb-240f8021-calf-0.webp","/guide-media/repdb-240f8021-calf-1.webp"],
  hack_squat:["/guide-media/repdb-240f8021-hack_squat-0.webp","/guide-media/repdb-240f8021-hack_squat-1.webp"],
  bw_calf:["/guide-media/repdb-240f8021-bw_calf-0.webp","/guide-media/repdb-240f8021-bw_calf-1.webp"],
  side_plank:["/guide-media/repdb-240f8021-side_plank-0.webp"],
  plank:["/guide-media/repdb-240f8021-plank-0.webp"],
  squat:["/guide-media/repdb-240f8021-squat-0.webp","/guide-media/repdb-240f8021-squat-1.webp"],
  rdl:["/guide-media/repdb-240f8021-rdl-0.webp","/guide-media/repdb-240f8021-rdl-1.webp"],
  leg_press:["/guide-media/repdb-240f8021-leg_press-0.webp","/guide-media/repdb-240f8021-leg_press-1.webp"],
  leg_curl:["/guide-media/repdb-240f8021-leg_curl-0.webp","/guide-media/repdb-240f8021-leg_curl-1.webp"],
  pallof:["/guide-media/repdb-240f8021-pallof-0.webp","/guide-media/repdb-240f8021-pallof-1.webp"],
  carry:["/guide-media/repdb-240f8021-carry-0.webp"],
  incline_db:["/guide-media/repdb-240f8021-incline_db-0.webp","/guide-media/repdb-240f8021-incline_db-1.webp"],
  cs_row:["/guide-media/repdb-240f8021-cs_row-0.webp","/guide-media/repdb-240f8021-cs_row-1.webp"],
  db_ohp:["/guide-media/repdb-240f8021-db_ohp-0.webp","/guide-media/repdb-240f8021-db_ohp-1.webp"],
  lat_raise:["/guide-media/repdb-240f8021-lat_raise-0.webp","/guide-media/repdb-240f8021-lat_raise-1.webp"],
  cable_fly:["/guide-media/repdb-240f8021-cable_fly-0.webp","/guide-media/repdb-240f8021-cable_fly-1.webp"],
  face_pull:["/guide-media/repdb-240f8021-face_pull-0.webp","/guide-media/repdb-240f8021-face_pull-1.webp"],
  single_arm_pushdown:["/guide-media/repdb-240f8021-single_arm_pushdown-0.webp", "/guide-media/repdb-240f8021-single_arm_pushdown-1.webp"],
  pushdown:["/guide-media/repdb-240f8021-pushdown-0.webp","/guide-media/repdb-240f8021-pushdown-1.webp"],
  trap_dl:["/guide-media/repdb-240f8021-trap_dl-0.webp","/guide-media/repdb-240f8021-trap_dl-1.webp"],
  flat_db:["/guide-media/repdb-240f8021-flat_db-0.webp","/guide-media/repdb-240f8021-flat_db-1.webp"],
  sa_row:["/guide-media/repdb-240f8021-sa_row-0.webp","/guide-media/repdb-240f8021-sa_row-1.webp"],
  lunge:["/guide-media/repdb-240f8021-lunge-0.webp","/guide-media/repdb-240f8021-lunge-1.webp"],
  back_ext:["/guide-media/repdb-240f8021-back_ext-0.webp","/guide-media/repdb-240f8021-back_ext-1.webp"],
  ez_curl:["/guide-media/repdb-240f8021-ez_curl-0.webp","/guide-media/repdb-240f8021-ez_curl-1.webp"],
  knee_raise:["/guide-media/repdb-240f8021-knee_raise-0.webp","/guide-media/repdb-240f8021-knee_raise-1.webp"],
  goblet:["/guide-media/repdb-240f8021-goblet-0.webp","/guide-media/repdb-240f8021-goblet-1.webp"],
  bss:["/guide-media/repdb-240f8021-bss-0.webp","/guide-media/repdb-240f8021-bss-1.webp"],
  reverse_lunge:["/guide-media/repdb-240f8021-reverse_lunge-0.webp","/guide-media/repdb-240f8021-reverse_lunge-1.webp"],
  conv_dl:["/guide-media/repdb-240f8021-conv_dl-0.webp","/guide-media/repdb-240f8021-conv_dl-1.webp"],
  db_rdl:["/guide-media/repdb-240f8021-db_rdl-0.webp","/guide-media/repdb-240f8021-db_rdl-1.webp"],
  lying_curl:["/guide-media/repdb-240f8021-lying_curl-0.webp","/guide-media/repdb-240f8021-lying_curl-1.webp"],
  seated_calf:["/guide-media/repdb-240f8021-seated_calf-0.webp","/guide-media/repdb-240f8021-seated_calf-1.webp"],
  dead_bug:["/guide-media/repdb-240f8021-dead_bug-0.webp","/guide-media/repdb-240f8021-dead_bug-1.webp"],
  machine_press:["/guide-media/repdb-240f8021-machine_press-0.webp","/guide-media/repdb-240f8021-machine_press-1.webp"],
  bench:["/guide-media/repdb-240f8021-bench-0.webp","/guide-media/repdb-240f8021-bench-1.webp"],
  seated_row:["/guide-media/repdb-240f8021-seated_row-0.webp","/guide-media/repdb-240f8021-seated_row-1.webp"],
  machine_row:["/guide-media/repdb-240f8021-machine_row-0.webp","/guide-media/repdb-240f8021-machine_row-1.webp"],
  machine_ohp:["/guide-media/repdb-240f8021-machine_ohp-0.webp","/guide-media/repdb-240f8021-machine_ohp-1.webp"],
  neutral_pd:["/guide-media/repdb-240f8021-neutral_pd-0.webp","/guide-media/repdb-240f8021-neutral_pd-1.webp"],
  db_lat_raise:["/guide-media/repdb-240f8021-db_lat_raise-0.webp","/guide-media/repdb-240f8021-db_lat_raise-1.webp"],
  pec_deck:["/guide-media/repdb-240f8021-pec_deck-0.webp","/guide-media/repdb-240f8021-pec_deck-1.webp"],
  rev_pec:["/guide-media/repdb-240f8021-rev_pec-0.webp","/guide-media/repdb-240f8021-rev_pec-1.webp"],
  oh_ext:["/guide-media/repdb-240f8021-oh_ext-0.webp","/guide-media/repdb-240f8021-oh_ext-1.webp"],
  db_oh_ext:["/guide-media/repdb-240f8021-db_oh_ext-0.webp","/guide-media/repdb-240f8021-db_oh_ext-1.webp"],
  db_curl:["/guide-media/repdb-240f8021-db_curl-0.webp","/guide-media/repdb-240f8021-db_curl-1.webp"],
  hyper_bw:["/guide-media/repdb-240f8021-hyper_bw-0.webp","/guide-media/repdb-240f8021-hyper_bw-1.webp"],
  farmer:["/guide-media/repdb-240f8021-farmer-0.webp"],
  captain:["/guide-media/repdb-240f8021-captain-0.webp","/guide-media/repdb-240f8021-captain-1.webp"],
  wall_push:["/guide-media/repdb-240f8021-wall_push-0.webp","/guide-media/repdb-240f8021-wall_push-1.webp"],
  glute_bridge:["/guide-media/repdb-240f8021-glute_bridge-0.webp","/guide-media/repdb-240f8021-glute_bridge-1.webp"],
  incline_barbell:["/guide-media/repdb-240f8021-incline_barbell-0.webp","/guide-media/repdb-240f8021-incline_barbell-1.webp"],
  smith_incline:["/guide-media/repdb-240f8021-smith_incline-0.webp","/guide-media/repdb-240f8021-smith_incline-1.webp"],
  smith_flat:["/guide-media/repdb-240f8021-smith_flat-0.webp","/guide-media/repdb-240f8021-smith_flat-1.webp"],
  iso_lateral_press:["/guide-media/repdb-240f8021-smith_flat-0.webp","/guide-media/repdb-240f8021-smith_flat-1.webp"],
  push_up:["/guide-media/repdb-240f8021-push_up-0.webp","/guide-media/repdb-240f8021-push_up-1.webp"],
  dip:["/guide-media/repdb-240f8021-dip-0.webp","/guide-media/repdb-240f8021-dip-1.webp"],
  pull_up:["/guide-media/repdb-240f8021-pull_up-0.webp","/guide-media/repdb-240f8021-pull_up-1.webp"],
  chin_up:["/guide-media/repdb-240f8021-chin_up-0.webp","/guide-media/repdb-240f8021-chin_up-1.webp"],
  db_pullover:["/guide-media/repdb-db_pullover-0.webp","/guide-media/repdb-db_pullover-1.webp"],
  straight_arm_pd:["/guide-media/repdb-240f8021-straight_arm_pd-0.webp","/guide-media/repdb-240f8021-straight_arm_pd-1.webp"],
  bent_barbell_row:["/guide-media/repdb-240f8021-bent_barbell_row-0.webp","/guide-media/repdb-240f8021-bent_barbell_row-1.webp"],
  leg_extension:["/guide-media/repdb-240f8021-leg_extension-0.webp","/guide-media/repdb-240f8021-leg_extension-1.webp"],
  single_leg_press:["/guide-media/repdb-240f8021-single_leg_press-0.webp","/guide-media/repdb-240f8021-single_leg_press-1.webp"],
  smith_squat:["/guide-media/repdb-240f8021-smith_squat-0.webp","/guide-media/repdb-240f8021-smith_squat-1.webp"],
  hip_thrust:["/guide-media/repdb-240f8021-hip_thrust-0.webp","/guide-media/repdb-240f8021-hip_thrust-1.webp"],
  hip_thrust_machine:["/guide-media/repdb-240f8021-hip_thrust_machine-0.webp","/guide-media/repdb-240f8021-hip_thrust_machine-1.webp"],
  hip_abduction:["/guide-media/repdb-240f8021-hip_abduction-0.webp","/guide-media/repdb-240f8021-hip_abduction-1.webp"],
  hip_adduction:["/guide-media/repdb-240f8021-hip_adduction-0.webp","/guide-media/repdb-240f8021-hip_adduction-1.webp"],
  cable_kickback:["/guide-media/repdb-240f8021-cable_kickback-0.webp","/guide-media/repdb-240f8021-cable_kickback-1.webp"],
  cable_crunch:["/guide-media/repdb-240f8021-cable_crunch-0.webp","/guide-media/repdb-240f8021-cable_crunch-1.webp"],
  ab_crunch_machine:["/guide-media/repdb-240f8021-ab_crunch_machine-0.webp","/guide-media/repdb-240f8021-ab_crunch_machine-1.webp"],
  hollow_hold:["/guide-media/repdb-240f8021-hollow_hold-0.webp"],
  incline_db_curl:["/guide-media/repdb-240f8021-incline_db_curl-0.webp","/guide-media/repdb-240f8021-incline_db_curl-1.webp"],
  hammer_curl:["/guide-media/repdb-240f8021-hammer_curl-0.webp","/guide-media/repdb-240f8021-hammer_curl-1.webp"],
  preacher_curl:["/guide-media/repdb-240f8021-preacher_curl-0.webp","/guide-media/repdb-240f8021-preacher_curl-1.webp"],
  cable_curl:["/guide-media/repdb-240f8021-cable_curl-0.webp","/guide-media/repdb-240f8021-cable_curl-1.webp"],
  incline_db_fly:["/guide-media/repdb-240f8021-incline_db_fly-0.webp","/guide-media/repdb-240f8021-incline_db_fly-1.webp"],
  ez_skullcrusher:["/guide-media/repdb-240f8021-ez_skullcrusher-0.webp","/guide-media/repdb-240f8021-ez_skullcrusher-1.webp"],
  kettlebell_swing:["/guide-media/repdb-240f8021-kettlebell_swing-0.webp","/guide-media/repdb-240f8021-kettlebell_swing-1.webp"],
  // RepDB has no kettlebell version, so its dumbbell upright row shows the same movement.
  kettlebell_upright_row:["/guide-media/repdb-240f8021-kettlebell_upright_row-0.webp","/guide-media/repdb-240f8021-kettlebell_upright_row-1.webp"],
  lat_pd:["/guide-media/repdb-240f8021-lat_pd-0.webp","/guide-media/repdb-240f8021-lat_pd-1.webp"]
};

const GYM_THUMBNAILS = {
  "lp_calf": "/guide-media/oei-2786aefa-lp_calf-end.webp",
  "incline_machine": "/guide-media/oei-2786aefa-incline_machine-end.webp",
  "plate_tbar": "/guide-media/oei-2786aefa-plate_tbar-end.webp",
  "pendulum_squat": "/guide-media/oei-2786aefa-pendulum_squat-end.webp"
};

const EXERCISE_CATALOGUE = new Map(Object.entries(EXERCISE_NAMES).flatMap(([id, names]) =>
  [[exerciseNameKey(id), id], [exerciseNameKey(names.en), id]]));
for (const [name, id] of [
  ['forearm plank','plank'], ['incline chest press machine','incline_machine'],
  ['incline machine press','incline_machine'], ['chest supported t bar row','plate_tbar'],
  ['barbell bent over row','bent_barbell_row'],
  ['leg press machine','leg_press'], ['standing calf raise machine','calf'],
  ['chest press machine','machine_press'], ['horizontal bench press','iso_lateral_press'],
  ['iso lateral chest press machine','iso_lateral_press'], ['chest fly machine','pec_deck'],
  ['rear delt reverse fly machine','rev_pec'], ['seated shoulder press machine','machine_ohp'],
  ['cable fly crossovers','cable_fly']
]) EXERCISE_CATALOGUE.set(name, id);

// Explicit equivalents share history, including entries created as custom cards.
const EXERCISE_EQUIVALENTS = {
  kettlebell_upright_row:['Upright Row (Kettlebell)','KB Upright Row','Kettlebell Upright Rows','Kettlebell Upright Roll'],
  single_arm_pushdown:['Triceps Pushdown (single arm)','Tricep Pushdown (single arm)','Single Arm Tricep Pushdown','Single Arm Cable Pushdown','Single Arm Triceps Pressdown'],
  'repdb-single-leg-extension':[
    'Single-Leg Extensions','Single-Leg Extension (Machine)','Machine Single-Leg Extension',
    'Leg Extension (Single Leg)','Leg Extension (Machine, Single Leg)',
    'One-Leg Extension','One-Legged Extension','Unilateral Leg Extension',
  ],
};

// Equipment labels in imported logs often use the reverse order of catalog names.
const EQUIPMENT_EXERCISE_ALIASES = new Map();
for (const [id, labels] of Object.entries({
  lat_pd:['Lat Pulldown', 'Lat Pull Down', 'Lat Pulldown (Cable)', 'Cable Lat Pulldown', 'Lat Pull Down (Cable)', 'Wide Grip Lat Pulldown (Cable)'],
  neutral_pd:['Close Neutral Grip Lat Pulldown (Cable)', 'V Bar Lat Pulldown'],
  db_pullover:['Pullover (Dumbbell)','Dumbbell Pullover (Bench)','Dumbbell Pull-Over','DB Pullover'],
  straight_arm_pd:['Straight Arm Pulldown (Cable)'],
  seated_row:['Seated Row (Cable)', 'Seated Cable Row (Cable)'],
  bench:['Bench Press (Barbell)'], flat_db:['Bench Press (Dumbbell)'],
  incline_db:['Incline Bench Press (Dumbbell)'], incline_barbell:['Incline Bench Press (Barbell)'],
  rdl:['Romanian Deadlift (Barbell)'], db_rdl:['Romanian Deadlift (Dumbbell)'],
  conv_dl:['Deadlift (Barbell)'], squat:['Squat (Barbell)'],
  db_lat_raise:['Lateral Raise (Dumbbell)'], lat_raise:['Lateral Raise (Cable)'],
  cable_fly:['Chest Fly (Cable)'], face_pull:['Face Pull (Cable)'],
  db_curl:['Bicep Curl (Dumbbell)', 'Biceps Curl (Dumbbell)'], hammer_curl:['Hammer Curl (Dumbbell)'],
  cable_curl:['Bicep Curl (Cable)', 'Biceps Curl (Cable)'],
  leg_curl:['Seated Leg Curl (Machine)', 'Seated Hamstring Curl'],
  lying_curl:['Lying Leg Curl (Machine)', 'Lying Hamstring Curl'],
  machine_shrug:['Machine Shrug','Shrug (Machine)','Plate-Loaded Shrug'],
  db_shrug:['Shrug (Dumbbell)','Dumbbell Shrugs'], barbell_shrug:['Shrug (Barbell)','Barbell Shrugs'],
  seated_calf:['Seated Calf Raise (Machine)'], hip_adduction:['Hip Adductor (Machine)'],
  hip_abduction:['Hip Abductor (Machine)'], db_wrist_curl:['Dumbbell Wrist Curls'],
  ...EXERCISE_EQUIVALENTS,
  back_ext:['45 Degree Back Extension'], pushdown:['Triceps Pushdown (Cable)'],
})) {
  for (const label of labels) EQUIPMENT_EXERCISE_ALIASES.set(exerciseNameKey(label), id);
}

const REPDB_ALIASES = new Map(Object.entries(REPDB_EXERCISES).flatMap(([id,entry]) =>
  [id,entry.slug,entry.en].map(name => [exerciseNameKey(name),id])
));

function exerciseVisualId(id){
  const custom = typeof id === 'string' && id.startsWith('custom-') && typeof S !== 'undefined' ? S.exercises?.[id] : null;
  const key = exerciseNameKey(custom?.name ?? id);
  return EXERCISE_CATALOGUE.get(key) ?? EQUIPMENT_EXERCISE_ALIASES.get(key) ?? REPDB_ALIASES.get(key);
}

// Only explicit equivalents share history with a custom card.
function sharedExerciseId(id){
  const visual = exerciseVisualId(id);
  return Object.hasOwn(EXERCISE_EQUIVALENTS,visual) ? visual : null;
}

const DIAGRAM_FRAMES = Object.fromEntries(
  ['prone_w','chair_squat','heel_dig_bridge','prone_back_extension'].map(id =>
    [id,[0,1].map(frame => '/guide-media/diagram-' + id + '-' + frame + '.webp')])
);

function exerciseFrames(id){
  const key = exerciseVisualId(id);
  if (Object.hasOwn(REPDB_FRAMES,key)) return REPDB_FRAMES[key];
  if (Object.hasOwn(DIAGRAM_FRAMES,key)) return DIAGRAM_FRAMES[key];
  const photo = EXERCISE_GUIDES[key]?.photo || GYM_THUMBNAILS[key];
  if (typeof photo === 'string') return [photo];
  const entry = repDbExercise(key);
  return entry ? entry.frames.map(pose => 'https://raw.githubusercontent.com/RepDB/exercise-dataset/'
    + REPDB_CATALOG.revision + '/images/flat/' + entry.slug + '-' + pose + '.webp') : [];
}

function exerciseGuideKey(id){
  const catalogueId = exerciseVisualId(id);
  return Object.hasOwn(EXERCISE_GUIDES,catalogueId) || repDbExercise(catalogueId) ? catalogueId : null;
}
function exerciseDetailName(id){
  const catalogueId = sharedExerciseId(id) ?? EXERCISE_CATALOGUE.get(exerciseNameKey(id));
  return EXERCISE_NAMES[catalogueId]?.[document.documentElement.lang]
    ?? exInfo(id).en;
}

function exerciseSearchTerms(id){
  const catalogueId = EXERCISE_CATALOGUE.get(exerciseNameKey(id));
  const info = exInfo(catalogueId ?? id);
  const names = EXERCISE_NAMES[catalogueId];
  const visual = exerciseVisualId(id);
  const source = repDbExercise(visual);
  return [id,names?.en ?? info.en,names?.hy,info.ru,info.search,source?.en,source?.equipment,source?.category,
    ...(EXERCISE_EQUIVALENTS[visual] ?? [])];
}
function exerciseMediaCredit(){
  return '<p class="small muted guide-credit"><a href="https://repdb.co/" rel="noopener">Exercise data by RepDB (repdb.co)</a></p>';
}

function exerciseThumbnail(id){
  const alternative = Object.hasOwn(GYM_THUMBNAILS,exerciseVisualId(id));
  const frame = exerciseFrames(id).at(-1);
  return '<span class="exercise-thumb' + (frame ? ' has-frame' : '') + (alternative ? ' gym-frame' : '') + '" aria-hidden="true">'
    + (frame ? '<img src="' + esc(frame) + '" alt="" width="48" height="48" loading="lazy" decoding="async" draggable="false" referrerpolicy="no-referrer">' : '')
    + '</span>';
}

function exerciseIdentity(id, name = exerciseDetailName(id)){
  return '<span class="exercise-identity">' + exerciseThumbnail(id)
    + '<span class="exercise-name" translate="no">' + esc(name) + '</span></span>';
}

function exerciseListIds(includeRepDb = false, additional = []){
  const ids = new Set([...Object.keys(EX),...Object.keys(S.exercises),...additional]);
  if (includeRepDb) Object.keys(REPDB_EXERCISES).forEach(id => ids.add(id));
  // Keep other custom cards separate from their matching catalogue entries.
  for (const customId of Object.keys(S.exercises)) {
    if (sharedExerciseId(customId)) continue;
    const match = exerciseVisualId(customId);
    if (repDbExercise(match) || match === 'db_pullover') ids.delete(match);
  }
  return [...new Set([...ids].map(id => sharedExerciseId(id) ?? id))];
}

const EXERCISE_SEARCH_LIMIT = 60;

function exerciseLibraryRows(query, muscle = ''){
  const words = exerciseSearchKey(query).split(' ').filter(Boolean);
  const matches = exerciseListIds(words.length > 0 || !!muscle).map(id => ({id,name:exerciseDetailName(id),muscles:exerciseMuscles(id)}))
    .filter(({id,muscles}) => {
      if (muscle && !muscles.includes(muscle)) return false;
      if (!words.length) return true;
      const key = exerciseSearchKey([...exerciseSearchTerms(id),...muscles.flatMap(group => {
        return Object.values(UI_MESSAGES[MUSCLE_LABELS[group]]);
      })].join(' '));
      return words.every(word => key.includes(word));
    })
    .sort((a,b) => Number(!Object.hasOwn(EX,a.id) && !Object.hasOwn(S.exercises,a.id))
      - Number(!Object.hasOwn(EX,b.id) && !Object.hasOwn(S.exercises,b.id)) || a.name.localeCompare(b.name));
  const rows = words.length || muscle ? matches.slice(0,EXERCISE_SEARCH_LIMIT) : matches;
  return rows.map(({id,name,muscles}) => '<button type="button" class="list-entry" data-k="' + esc(id)
      + '" data-act="exerciseHistory" data-id="' + esc(id) + '">' + exerciseThumbnail(id)
      + '<span class="list-entry-text"><b translate="no">' + esc(name) + '</b>'
      + (muscles.length ? '<span class="small muted">' + muscles.map(muscleName).map(esc).join(' · ') + '</span>' : '')
      + '</span></button>').join('') + (rows.length < matches.length ? '<p class="small muted">'
        + esc(window.trainingLocale.message('picker.moreMatches',{shown:rows.length,total:matches.length})) + '</p>' : '')
    || '<p class="empty">' + esc(window.trainingLocale.message('picker.empty')) + '</p>';
}

function exerciseExportRows(session){
  const entries = session
    ? (session.exercises || []).filter(exercise => exercise.sets?.some(set => set?.done))
    : exerciseListIds().map(ex => ({ex}));
  const seen = new Set();
  return entries.flatMap(exercise => {
    const id = exercise.ex;
    if (typeof id !== 'string' || !id.trim()) return [];
    const canonicalId = canonicalMuscleExerciseId(id);
    const shared = sharedExerciseId(id);
    const name = shared ? exerciseDetailName(shared) : exercise.displayName || exerciseDetailName(id);
    const key = shared ?? JSON.stringify([canonicalId,exerciseNameKey(name)]);
    if (seen.has(key)) return [];
    seen.add(key);
    const muscleGroups = Object.entries(muscleRoles(id));
    return [{id,name,
      libraryId:Object.hasOwn(EX,canonicalId) || repDbExercise(canonicalId) ? canonicalId : Object.hasOwn(S.exercises,id) ? id : null,
      primaryMuscles:muscleGroups.filter(([,role]) => role === 1).map(([muscle]) => muscle),
      assistingMuscles:muscleGroups.filter(([,role]) => role === 0.5).map(([muscle]) => muscle),
    }];
  });
}

function exerciseLibraryPage(){
  const query = S.form.librarySearch || '';
  const muscle = S.form.libraryMuscle || '';
  const {message} = window.trainingLocale;
  const latest = doneSessions(S.sessions).at(-1);
  return '<div class="page"><section class="sec"><header><h2>Վարժությունների գրադարան</h2></header>'
    + '<div class="browse-toolbar"><label class="f">' + esc(message('picker.search')) + '<input type="search" id="librarySearch" value="' + esc(query)
    + '" placeholder="' + esc(message('picker.searchHint')) + '" autocomplete="off" enterkeyhint="search"></label>'
    + '<label class="f">' + esc(message('exerciseLibrary.muscleFilter')) + '<select id="libraryMuscle"><option value="">'
    + esc(message('exerciseLibrary.allMuscles')) + '</option>' + Object.keys(MUSCLE_LABELS).map(id =>
      '<option value="' + id + '"' + (id === muscle ? ' selected' : '') + '>' + esc(muscleName(id)) + '</option>').join('')
    + '</select></label></div>'
    + '<details class="browse-export"><summary>' + esc(message('exerciseLibrary.export')) + '</summary>'
    + '<div class="row"><button type="button" class="btn ghost" data-act="exportExerciseList">' + esc(message('exerciseExport.library')) + '</button>'
    + (latest ? '<button type="button" class="btn ghost" data-act="exportExerciseList" data-id="' + esc(latest.id) + '">' + esc(message('exerciseExport.latest')) + '</button>' : '')
    + '</div></details><div class="browse-list" id="libraryResults">' + exerciseLibraryRows(query,muscle) + '</div>'
    + exerciseMediaCredit() + '</section></div>';
}

function techniqueDetails(key){
  const info = EXERCISE_TECHNIQUE[key];
  if (!info) return {};
  const en = document.documentElement.lang === 'en';
  const english = ENGLISH_TECHNIQUE[key];
  const list = (title,values) => '<section><h3>' + title + '</h3><ul>' + values.map(value => '<li translate="no">' + esc(value) + '</li>').join('') + '</ul></section>';
  return {
    setup:list('Դիրքավորում', en ? [english[0]] : info.set),
    cues:list('Կարճ հուշումներ', en ? [english[1]] : info.cue),
    video:'<section><a href="https://www.youtube.com/results?search_query=' + encodeURIComponent(info.q)
      + '" target="_blank" rel="noopener noreferrer">Որոնել տեսադասեր YouTube-ում</a><p class="small muted">Սա որոնման հղում է։</p></section>',
  };
}

function exerciseNameButton(id, extraClass = '', name = exerciseDetailName(id)){
  return '<button type="button" class="exercise-link '+extraClass+'" data-act="exerciseHistory" data-id="'+esc(id)+'">'+exerciseIdentity(id,name)+'</button>';
}
function exercisePreviewRow(id, label, detail = '', methods = []){
  return '<li><button type="button" class="exercise-preview-row" data-act="exerciseHistory" data-id="' + esc(id) + '">'
    + '<span class="exercise-preview-block num">' + esc(label) + '</span>' + exerciseThumbnail(id)
    + '<span class="exercise-preview-text"><b translate="no">' + esc(exerciseDetailName(id)) + '</b>'
    + (detail ? '<small>' + esc(detail) + '</small>' : '')
    + (methods.length ? '<small>' + esc(methods.join(' · ')) + '</small>' : '')
    + '</span><svg class="exercise-preview-chevron" viewBox="0 0 16 16" aria-hidden="true"><path d="m6 3 5 5-5 5"/></svg>'
    + '</button></li>';
}

function formButton(id){
  const guide = exerciseGuideKey(id);
  const {message} = window.trainingLocale;
  const label = Object.hasOwn(S.exercises,id) ? message('exercise.card') : guide ? message('exercise.howTo') : message('exercise.details');
  return '<button type="button" class="btn sm ghost form-link" data-act="exerciseGuide" data-id="' + esc(id)
    + '" aria-label="' + esc(exerciseDetailName(id) + ' · ' + label) + '">' + esc(label) + '</button>';
}
function exerciseHistoryKey(id){
  const shared = sharedExerciseId(id);
  if (shared) return shared;
  const name = exerciseNameKey(id);
  if (Object.hasOwn(S.exercises || {},id)) return name;
  const visual = exerciseVisualId(id);
  return repDbExercise(visual) ? visual : EXERCISE_CATALOGUE.get(name) ?? name;
}

function recordedExerciseGroups(){
  const groups = new Map();
  for (const session of doneSessions(S.sessions).reverse()) {
    for (const exercise of session.exercises || []) {
      const sets = (exercise.sets || []).filter(set => set?.done);
      if (!sets.length) continue;
      const key = exerciseHistoryKey(exercise.ex);
      if (!key) continue;
      if (!groups.has(key)) groups.set(key, {id:exercise.ex, entries:new Map()});
      const entries = groups.get(key).entries;
      if (!entries.has(session.id)) entries.set(session.id, {session, sets:[]});
      entries.get(session.id).sets.push(...sets);
    }
  }
  return groups;
}
function exerciseHistoryIndex(){
  const rows = [...recordedExerciseGroups().values()].sort((a,b) =>
    exerciseDetailName(a.id).localeCompare(exerciseDetailName(b.id), 'en'));
  return '<h2>Վարժությունների պատմություն</h2><div class="list">'
    + rows.map(group => '<div class="li"><div class="main">'+exerciseNameButton(group.id)+'</div>'
      + '<span class="small muted">'+group.entries.size+' մարզում</span></div>').join('')
    + '</div><button type="button" class="btn quiet" data-act="closeSheet">Փակել</button>';
}
const EXERCISE_HISTORY_PAGE_SIZE = 5;
const HISTORY_METRICS = {
  weight:{title:'Քաշ, կգ',button:'Քաշ',value:set=>set.w},
  reps:{title:'Կրկնություններ',button:'Կրկնություններ',value:set=>set.r},
  distance:{title:'Հեռավորություն, մ',button:'Հեռավորություն',value:set=>set.r},
  duration:{title:'Տևողություն, վրկ',button:'Տևողություն',value:holdSeconds}
};
let exerciseHistoryView = null;

function historyChart(entries, metric, type){
  const {title, value} = HISTORY_METRICS[metric];
  const values = entries.flatMap(({sets}) => sets.map(set => parseNum(value(set)))).filter(Number.isFinite);
  if (!values.length) return '<p class="small muted">Այս չափման համար գրանցված թվեր չկան։</p>';

  const min = Math.min(...values), max = Math.max(...values);
  const padding = (max-min)/4 || Math.max(1,Math.abs(max)*.1);
  const low = min >= 0 ? Math.max(0,min-padding) : min-padding;
  const high = max+padding;
  const left = 42, top = 23, bottom = 145;
  const groupWidths = entries.map(({sets}) => Math.max(56,sets.length*15));
  const totalWidth = groupWidths.reduce((total, span) => total+span,0);
  const plotWidth = Math.max(250,totalWidth);
  const width = left+plotWidth+8;
  const y = n => bottom - (n-low)/(high-low)*(bottom-top);
  let marks = '<text x="4" y="13">'+title+'</text>';
  for (let i=0; i<=4; i++) {
    const tick = low+(high-low)*i/4, row = y(tick);
    marks += '<line class="chart-grid" x1="'+left+'" x2="'+(width-8)+'" y1="'+row+'" y2="'+row+'"/>'
      + '<text x="'+(left-5)+'" y="'+(row+4)+'" text-anchor="end">'+fmt(tick,2)+'</text>';
  }
  let x = left;
  entries.forEach(({session,sets}, index) => {
    const span = groupWidths[index]*plotWidth/totalWidth, center = x+span/2;
    if (index) marks += '<line class="chart-divider" x1="'+x+'" x2="'+x+'" y1="'+top+'" y2="'+bottom+'"/>';
    marks += '<text x="'+center+'" y="164" text-anchor="middle">'+esc(dShort(session.date))+'</text>'
      + '<text x="'+center+'" y="181" text-anchor="middle">'+sets.length+' սեթ</text>';
    sets.forEach((set,i) => {
      const reading = parseNum(value(set));
      if (!Number.isFinite(reading)) return;
      const cx = x+(i+.5)*span/sets.length;
      const label = type === 'duration' ? fmt(reading,2)+' վրկ'
        : fmt(parseNum(set.w),2)+' կգ · '+fmt(parseNum(set.r),2)+(type==='distance'?' մ':' կրկն.');
      marks += '<circle class="chart-dot'+(set.drop?' drop':'')+'" data-set-point cx="'+cx+'" cy="'+y(reading)+'" r="4">'
        + '<title>'+esc(session.date)+' · Սեթ '+(i+1)+' · '+esc(label)+'</title></circle>';
    });
    x += span;
  });
  return '<div class="history-chart" data-k="history-chart" tabindex="0" role="region" aria-label="'+title+'"><svg role="img" aria-label="'+title
    +'՝ ըստ սեթերի և մարզումների" viewBox="0 0 '+width+' 192" style="min-width:'+Math.max(245,width-48)+'px">'+marks+'</svg></div>'
    + '<p class="small muted">Յուրաքանչյուր կետ մեկ սեթ է։ Կետերը խմբավորված են ըստ մարզման և դասավորված ըստ սեթերի հերթի։</p>';
}

function historySetTable({session,sets}, type, expanded){
  const timed = type === 'duration';
  const columns = timed ? '<th scope="col">Վրկ</th>'
    : '<th scope="col">Կգ</th><th scope="col">'+(type==='distance'?'Մ':'Կրկն.')+'</th>';
  return '<details data-k="set-history-'+esc(session.id)+'"'+(expanded?' open':'')+'><summary><b>'+esc(session.date)+'</b> · '+esc(workoutHistoryTitle(session))+' · '
    +sets.length+' սեթ</summary><table aria-label="Մարզման սեթերը"><thead><tr><th scope="col">Սեթ</th>'+columns+'</tr></thead><tbody>'
    +sets.map((set,i) => '<tr><th scope="row">'+(i+1)+(set.drop?' · Drop':'')+'</th>'
      +(timed ? '<td>'+fmt(parseNum(holdSeconds(set)),2)+'</td>'
        : '<td>'+fmt(parseNum(set.w),2)+'</td><td>'+fmt(parseNum(set.r),2)+'</td>')+'</tr>').join('')
    +'</tbody></table></details>';
}

function renderExerciseHistory(trigger){
  const {entries,type,page,metric} = exerciseHistoryView;
  const content = $('exerciseGuideContent');
  if (!entries.length) {
    content.innerHTML = '<p class="muted">Այս վարժության համար ավարտված սեթեր դեռ չկան։</p>';
    return;
  }
  const start = page*EXERCISE_HISTORY_PAGE_SIZE;
  const visible = entries.slice(start,start+EXERCISE_HISTORY_PAGE_SIZE);
  const modes = type === 'duration' ? '' : '<div class="history-metrics" data-k="history-metrics" role="group" aria-label="Գծապատկերի չափում">'
    + ['weight',type].map(key => '<button type="button" class="btn ghost" data-act="historyMetric" data-metric="'+key
      +'" aria-pressed="'+(metric===key)+'">'+HISTORY_METRICS[key].button+'</button>').join('')+'</div>';
  const pages = entries.length <= EXERCISE_HISTORY_PAGE_SIZE ? '' : '<div class="history-pages" data-k="history-pages">'
    + '<button type="button" class="btn quiet" data-act="historyPage" data-step="1"'+(start+visible.length>=entries.length?' disabled':'')+'>Ավելի հին</button>'
    + '<span class="small muted">'+(start+1)+'–'+(start+visible.length)+' / '+entries.length+'</span>'
    + '<button type="button" class="btn quiet" data-act="historyPage" data-step="-1"'+(!page?' disabled':'')+'>Ավելի նոր</button></div>';
  const html = '<div class="set-history">'+modes+historyChart([...visible].reverse(),metric,type)+pages
    +visible.map((entry,i)=>historySetTable(entry,type,i===0)).join('')+'</div>';
  if (!trigger) content.innerHTML = html;
  if (trigger) {
    morph(content,html);
    const candidates = [...content.querySelectorAll('[data-act="'+trigger.dataset.act+'"]:enabled')];
    const next = candidates.find(button => button.dataset.metric===trigger.dataset.metric && button.dataset.step===trigger.dataset.step);
    (next || candidates[0])?.focus({preventScroll:true});
  }
}

function openExerciseHistory(id){
  const key = exerciseHistoryKey(id);
  const group = recordedExerciseGroups().get(key);
  const entries = group ? [...group.entries.values()] : [];
  const unit = exInfo(Object.hasOwn(EX,key) || repDbExercise(key) ? key : id).unit;
  const timed = unit === 's' || entries.some(entry => entry.sets.some(set => holdSeconds(set) !== ''));
  const type = timed ? 'duration' : unit === 'm' ? 'distance' : 'reps';
  const hasWeights = entries.some(entry => entry.sets.some(set => {
    const weight = parseNum(set.w);
    return Number.isFinite(weight) && weight !== 0;
  }));
  exerciseHistoryView = {entries,type,page:0,metric:!timed && hasWeights ? 'weight' : type};
  renderExerciseHistory();
}

let guidePlayback = null;

function selectGuideFrame(button){
  const viewer = button.closest('.guide-frames');
  viewer.querySelectorAll('[data-act="guideFrame"]').forEach(choice => {
    choice.setAttribute('aria-pressed', String(choice === button));
  });
  viewer.querySelectorAll('[data-guide-frame]').forEach(figure => {
    figure.hidden = figure.dataset.guideFrame !== button.dataset.frame;
  });
  updateGuideImages(viewer);
}

function updateGuideImages(viewer){
  const photos = [...viewer.querySelectorAll('[data-guide-frame] img')];
  const current = photos.find(photo => !photo.parentElement.hidden);
  const failed = current.complete && current.naturalWidth === 0;
  current.hidden = failed;
  viewer.querySelector('[data-image-status]').hidden = !failed;
  const play = viewer.querySelector('[data-act="guidePlay"]');
  if (play) play.disabled = !photos.every(photo => photo.complete && photo.naturalWidth > 0);
}

function stopGuidePlayback(){
  if (!guidePlayback) return;
  clearInterval(guidePlayback.timer);
  guidePlayback.button.textContent = 'Նվագարկել';
  guidePlayback = null;
}

function startGuidePlayback(button){
  const dialog = $('exerciseGuide');
  if (!dialog.open || document.hidden || button.disabled) return;
  const frames = [...button.closest('.guide-frames').querySelectorAll('[data-act="guideFrame"]')];
  let index = frames.findIndex(frame => frame.getAttribute('aria-pressed') === 'true');
  function advance(){
    index = (index + 1) % frames.length;
    selectGuideFrame(frames[index]);
  }
  button.textContent = 'Դադար';
  guidePlayback = {button, timer:setInterval(advance, 1100)};
  advance();
}

document.addEventListener('error', event => {
  const thumb = event.target.closest?.('.exercise-thumb');
  if (!thumb) return;
  thumb.classList.remove('has-frame');
  event.target.hidden = true;
},true);

$('exerciseGuide').addEventListener('close', stopGuidePlayback);
document.addEventListener('visibilitychange', () => {
  if (document.hidden) stopGuidePlayback();
});
function showExerciseGuide(id, historyMode = false){
  const key=exerciseGuideKey(id);
  const custom = Object.hasOwn(S.exercises,id) ? S.exercises[id] : null;
  const source = repDbExercise(key);
  const guide = custom || (key ? EXERCISE_GUIDES[key] || source : null);
  const name = exerciseDetailName(id);
  const dialog=$('exerciseGuide'), content=$('exerciseGuideContent');
  stopGuidePlayback();
  const showHistory = historyMode || !guide;
  const wasOpen = dialog.open;
  $('exerciseGuideTitle').innerHTML = exerciseIdentity(id,name);
  const modes = $('exerciseDetailModes');
  modes.innerHTML = guide ? '<div class="row exercise-modes" role="group" aria-label="Վարժության մանրամասներ">'
    + '<button type="button" class="btn ghost" data-act="exerciseGuide" data-id="'+esc(id)+'" aria-pressed="'+!showHistory+'">Ինչպես կատարել</button>'
    + '<button type="button" class="btn ghost" data-act="exerciseHistory" data-id="'+esc(id)+'" aria-pressed="'+showHistory+'">Սեթերի պատմություն</button></div>' : '';
  if (showHistory) {
    openExerciseHistory(id);
    if (!guide && !historyMode) content.insertAdjacentHTML('afterbegin',
      '<p class="small muted">Այս տարբերակի համար տեխնիկայի ուղեցույց դեռ չկա։</p>');
    if (!wasOpen) dialog.showModal();
    else modes.querySelector('[aria-pressed="true"]')?.focus({preventScroll:true});
    content.scrollTop=0;
    return;
  }

  const imageFallback='<p class="small muted" data-image-status hidden>Լուսանկարը չբեռնվեց։ Փորձիր փակել և կրկին բացել։</p>';
  const repDbFrames = exerciseFrames(id);
  const {message} = window.trainingLocale;
  const frames = repDbFrames.length
    ? '<div class="guide-frames">'
      + (repDbFrames.length>1?'<div class="guide-tabs" role="group" aria-label="Վարժության դիրքեր">'
        +repDbFrames.map((_,i)=>'<button type="button" class="btn ghost" data-act="guideFrame" data-frame="'+i+'" aria-pressed="'+String(i===0)+'">Դիրք '+(i+1)+'</button>').join('')
        +'<button type="button" class="btn ghost" data-act="guidePlay" disabled>Նվագարկել</button></div>':'')
      + '<div class="guide-stage"' + (repDbFrames.length > 1 ? ' data-gesture="frames"' : '') + '>'+repDbFrames.map((url,i)=>'<figure data-guide-frame="'+i+'"'+(i?' hidden':'')+'>'
        +'<img draggable="false" src="'+esc(url)+'" alt="'+esc(name+' · դիրք '+(i+1))+'" decoding="async" referrerpolicy="no-referrer"></figure>').join('')
      + imageFallback + '</div>' + ((Object.hasOwn(REPDB_FRAMES,key) || source) ? exerciseMediaCredit() : '') + '</div>'
    : '<p class="small muted">Այս տարբերակի համար հասանելի է գրավոր ուղեցույցը։</p>';
  if (custom) {
    content.innerHTML = (repDbFrames.length ? frames : '') + (!custom.form && !custom.mistakes ? '<p class="small muted">Վարժության քարտը դեռ դատարկ է։</p>' : '')
      + '<div class="exercise-options"><label class="f">Ճիշտ կատարում<textarea name="exerciseCardForm" maxlength="2000" rows="3" translate="no">'
      + esc(custom.form) + '</textarea></label><label class="f">Տարածված սխալներ<textarea name="exerciseCardMistakes" maxlength="2000" rows="3" translate="no">'
      + esc(custom.mistakes) + '</textarea></label>'
      + '<button type="button" class="btn" data-act="saveExerciseCard" data-id="' + esc(id) + '">Պահել վարժության քարտը</button></div>';
  } else if (guide === source) {
    content.innerHTML = frames + '<a href="https://exercise-dataset.com/exercise/' + esc(source.slug)
      + '/" target="_blank" rel="noopener noreferrer">' + esc(message('exercise.repDbGuide')) + '</a>';
  } else {
    const detail = techniqueDetails(key);
    content.innerHTML = frames + (detail.setup || '') + '<section><h3>Ճիշտ կատարում</h3><p>'+esc(guide.formKey ? message(guide.formKey) : guide.form)+'</p></section>'
    + (detail.cues || '') + '<section><h3>Տարածված սխալներ</h3><p>'+esc(guide.mistakesKey ? message(guide.mistakesKey) : guide.mistakes)+'</p></section>' + (detail.video || '')
    + (guide.reel ? '<a href="' + esc(guide.reel) + '" target="_blank" rel="noopener noreferrer">' + esc(message('exercise.watchReel')) + '</a>' : '');
  }
  const viewer = content.querySelector('.guide-frames');
  if (viewer) {
    const refresh = () => updateGuideImages(viewer);
    for (const photo of viewer.querySelectorAll('img')) {
      photo.addEventListener('load', refresh);
      photo.addEventListener('error', refresh);
    }
    refresh();
  }
  if (!wasOpen) dialog.showModal();
  else modes.querySelector('[aria-pressed="true"]')?.focus({preventScroll:true});
  content.scrollTop=0;
}

