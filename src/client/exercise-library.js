const EXERCISE_GUIDES = {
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

const EXTRA_GYM_EXERCISES = {
  db_floor_press: {
    en:'Dumbbell Floor Press', hy:'Հանտելներով հրում՝ հատակին պառկած', ru:'', inc:2.5,
    search:'chest press dumbbells floor no bench',
    form:'Պառկիր մեջքի վրա՝ ծնկները ծալած։ Հանտելներն իջեցրու մինչև բազուկները թեթև դիպչեն հատակին, ապա հրիր վեր։',
    mistakes:'Արմունկները հատակին հարվածելը և դաստակները հետ ծալելը։',
  },
  db_reverse_curl: {
    en:'Dumbbell Reverse Curl', hy:'Հանտելներով ծալում՝ վերևից բռնած', ru:'', inc:1,
    search:'forearms brachioradialis reverse grip curl dumbbells',
    form:'Հանտելները բռնիր ափերը դեպի ներքև։ Արմունկները կողքերիդ մոտ պահելով՝ բարձրացրու և վերահսկված իջեցրու։',
    mistakes:'Իրանով թափ տալը և դաստակները ծալելը։',
  },
  db_wrist_curl: {
    en:'Dumbbell Wrist Curl', hy:'Դաստակների ծալում հանտելներով', ru:'', inc:1,
    search:'forearms wrist flexion curl dumbbells',
    form:'Նախաբազուկները հենիր ազդրերիդ՝ ափերը վեր։ Միայն դաստակներով բարձրացրու և դանդաղ իջեցրու հանտելները։',
    mistakes:'Նախաբազուկները հենարանից բարձրացնելը և թափով շարժվելը։',
  },
  heel_dig_bridge: {
    en:'Heel-Dig Bridge', hy:'Կոնքի բարձրացում՝ կրունկների հենումով', ru:'', inc:0, noE1:true,
    search:'bodyweight hamstring long lever heel dig bridge posterior thigh',
    form:'Պառկիր մեջքի վրա, կրունկները դիր ծնկներից մի փոքր առաջ։ Սեղմիր կրունկները հատակին և բարձրացրու կոնքը։',
    mistakes:'Գոտկատեղը չափից կորացնելը և կրունկները հատակից կտրելը։',
  },
  side_lying_adduction: {
    en:'Side-Lying Hip Adduction', hy:'Ազդրի մոտեցում՝ կողքի պառկած', ru:'', inc:0, noE1:true, unit:'side',
    search:'bodyweight side lying hip adduction inner thigh adductors',
    form:'Պառկիր կողքի վրա, վերևի ոտքը դիր ներքևինի դիմաց։ Ներքևի ուղիղ ոտքը բարձրացրու և դանդաղ իջեցրու։',
    mistakes:'Կոնքը հետ շրջելը և ոտքը թափով բարձրացնելը։',
  },
  prone_back_extension: {
    en:'Prone Floor Back Extension', hy:'Մեջքի ուղղում՝ հատակին պառկած', ru:'', inc:0, noE1:true,
    search:'bodyweight floor back extension lower back spinal erectors',
    form:'Պառկիր փորի վրա։ Ոտքերը թող հատակին, հայացքը՝ ներքև։ Կուրծքը մի փոքր բարձրացրու և դանդաղ իջեցրու։',
    mistakes:'Պարանոցը հետ գցելը և կուրծքը չափազանց բարձր բարձրացնելը։',
  },
  "incline_barbell": {
    "en": "Incline Barbell Bench Press",
    "hy": "Թեք նստարանին ձողով մամլում",
    "ru": "",
    "inc": 2.5,
    "search": "barbell incline bench chest press olympic",
    "form": "Հենվիր թեք նստարանին։ Ձողն իջեցրու դեպի կրծքի վերին մասը, ապա վերահսկված հրիր վեր։",
    "mistakes": "Մեջքը չափազանց կորացնելը և ձողը կրծքից հետ ցատկեցնելը։"
  },
  "smith_incline": {
    "en": "Smith Machine Incline Bench Press",
    "hy": "Թեք մամլում Սմիթի մեքենայով",
    "ru": "",
    "inc": 2.5,
    "search": "smith incline chest press guided bar",
    "form": "Նստարանը դիր այնպես, որ ձողն իջնի դեպի կրծքի վերին մասը։ Մինչև սեթը կարգավորիր ապահովիչները։",
    "mistakes": "Նստարանը շատ առաջ կամ հետ դնելը և ապահովիչները չկարգավորելը։"
  },
  "smith_flat": {
    "en": "Smith Machine Flat Bench Press",
    "hy": "Հորիզոնական մամլում Սմիթի մեքենայով",
    "ru": "",
    "inc": 2.5,
    "search": "smith flat chest press guided bar",
    "form": "Նստարանը կենտրոնացրու ձողի տակ և կարգավորիր ապահովիչները։ Ձողը վերահսկված իջեցրու դեպի կուրծքը։",
    "mistakes": "Ձողի հետագծին անհարմար դիրքով հարմարվելը և ձողը կրծքից հետ ցատկեցնելը։"
  },
  "decline_bench": {
    "en": "Decline Barbell Bench Press",
    "hy": "Գլխով ցած նստարանին ձողով մամլում",
    "ru": "",
    "inc": 2.5,
    "search": "barbell decline lower chest press",
    "form": "Ոտքերն ամրացրու նստարանի հենակներին։ Ձողը վերահսկված իջեցրու դեպի կրծքի ստորին մասը։",
    "mistakes": "Ոտքերն առանց հենակի թողնելը և ձողն արագ իջեցնելը։"
  },
  "push_up": {
    "en": "Push-Up",
    "hy": "Հրում հատակից",
    "ru": "",
    "inc": 0,
    "search": "pushup push ups floor bodyweight chest",
    "noE1": true,
    "form": "Ձեռքերը դիր ուսերից մի փոքր լայն։ Մարմինը պահիր մեկ գծով և կուրծքն իջեցրու ձեռքերի միջև։",
    "mistakes": "Կոնքը կախելը և արմունկները չափազանց կողք բացելը։"
  },
  "dip": {
    "en": "Parallel Bar Dip",
    "hy": "Իջեցում և հրում զուգափայտերի վրա",
    "ru": "",
    "inc": 0,
    "search": "dips bodyweight parallel bars chest triceps",
    "noE1": true,
    "form": "Բռնիր զուգափայտերը, սահուն ծալիր արմունկները և հրիր վեր՝ ուսերը վերահսկելով։",
    "mistakes": "Ուսերը վեր քաշելը և հարմար շարժման սահմանը ուժով անցնելը։"
  },
  "pull_up": {
    "en": "Pull-Up",
    "hy": "Ձգում պտտաձողի վրա",
    "ru": "",
    "inc": 0,
    "search": "pullup pull ups overhand bodyweight vertical pull back",
    "noE1": true,
    "form": "Բռնիր ձողը ափերով առաջ։ Արմունկները ձգիր ներքև և իջիր վերահսկված։",
    "mistakes": "Ոտքերով թափ վերցնելը և իջնելիս կախ ընկնելը։"
  },
  "chin_up": {
    "en": "Chin-Up",
    "hy": "Ձգում պտտաձողի վրա՝ ափերը դեպի քեզ",
    "ru": "",
    "inc": 0,
    "search": "chinup chin ups underhand supinated vertical pull back biceps",
    "noE1": true,
    "form": "Բռնիր ձողը ափերով դեպի քեզ։ Ձգվիր վեր՝ առանց մարմինը ճոճելու, ապա սահուն իջիր։",
    "mistakes": "Գլուխը առաջ ձգելը և թափով բարձրանալը։"
  },
  "straight_arm_pd": {
    "en": "Straight-Arm Cable Pulldown",
    "hy": "Բլոկի ձգում ուղիղ ձեռքերով",
    "ru": "",
    "inc": 2.5,
    "search": "cable pullover lat rope straight arm back",
    "form": "Արմունկները թող թեթև ծալված և գրեթե անշարժ։ Բռնակը աղեղով տար մինչև ազդրերը։",
    "mistakes": "Արմունկների ծալումն ու բացումը և իրանով թափ տալը։"
  },
  "plate_tbar": {
    "en": "Chest-Supported T-Bar Row",
    "hy": "Կրծքի հենակով T-աձողի թիավարում",
    "ru": "",
    "inc": 5,
    "search": "plate loaded t bar machine row back",
    "form": "Կուրծքը պահիր հենակին և բռնակները ձգիր դեպի մարմին։ Քաշը սահուն վերադարձրու։",
    "mistakes": "Հենակից կտրվելը և քաշը հետ գցելը։"
  },
  "bent_barbell_row": {
    "en": "Barbell Bent-Over Row",
    "hy": "Կռացած դիրքով ձողով թիավարում",
    "ru": "",
    "inc": 2.5,
    "search": "barbell row bent over back",
    "form": "Կոնքից թեքվիր առաջ և պահիր իրանի դիրքը։ Ձողը ձգիր դեպի որովայնի վերին մասը։",
    "mistakes": "Իրանով թափ տալը և մեջքի դիրքը ամեն կրկնության ժամանակ փոխելը։"
  },
  "leg_extension": {
    "en": "Leg Extension (Machine)",
    "hy": "Ոտքերի ուղղում մեքենայով",
    "ru": "",
    "inc": 5,
    "search": "machine seated knee extension quadriceps quads",
    "form": "Ծնկները համընկեցրու մեքենայի առանցքին և հենակը դիր սրունքների ստորին հատվածում։ Ոտքերը ուղղիր սահուն։",
    "mistakes": "Կոնքը նստատեղից բարձրացնելը և քաշը կտրուկ իջեցնելը։"
  },
  "single_leg_press": {
    "en": "Single-Leg Press",
    "hy": "Մեկ ոտքով մամլում մեքենայով",
    "ru": "",
    "inc": 5,
    "search": "unilateral single leg press sled machine quads",
    "unit": "side",
    "form": "Ոտքը դիր հարթակին և ծնկի ուղղությունը պահիր թաթի ուղղությամբ։ Կոնքը պահիր հենակին։",
    "mistakes": "Կոնքը պտտելը և ծունկը ներս թողնելը։"
  },
  "pendulum_squat": {
    "en": "Pendulum Squat",
    "hy": "Ճոճանակային նստվածք մեքենայով",
    "ru": "",
    "inc": 5,
    "search": "pendulum squat machine plate loaded quads",
    "form": "Ոտքերը դիր հարթակին և ուսերը հենիր բարձիկներին։ Ծնկները պահիր թաթերի ուղղությամբ։",
    "mistakes": "Կրունկները բարձրացնելը և շարժման ստորին կետում զսպանակի պես հետ հրելը։"
  },
  "smith_squat": {
    "en": "Smith Machine Squat",
    "hy": "Նստվածք Սմիթի մեքենայով",
    "ru": "",
    "inc": 2.5,
    "search": "smith squat guided bar quads legs",
    "form": "Կարգավորիր ապահովիչները և ընտրիր ոտքերի դիրք, որը թույլ է տալիս ամբողջ թաթով հենվել։",
    "mistakes": "Ապահովիչները չկարգավորելը և ծնկները ներս թողնելը։"
  },
  "hip_thrust": {
    "en": "Barbell Hip Thrust",
    "hy": "Կոնքի բարձրացում ձողով",
    "ru": "",
    "inc": 2.5,
    "search": "barbell glute bridge hip thrust glutes",
    "form": "Թիակների ստորին հատվածը հենիր նստարանին։ Կոնքը բարձրացրու՝ շարժումը կատարելով կոնքազդրային հոդերից։",
    "mistakes": "Վերին կետում գոտկատեղը չափից ավելի կորացնելը և գլխով հետ ընկնելը։"
  },
  "hip_thrust_machine": {
    "en": "Hip Thrust Machine",
    "hy": "Կոնքի բարձրացում մեքենայով",
    "ru": "",
    "inc": 5,
    "search": "machine hip thrust glute drive plate loaded glutes",
    "form": "Կարգավորիր կոնքի բարձիկը և ոտքերը հենիր հարթակին։ Կոնքը բարձրացրու ու սահուն իջեցրու։",
    "mistakes": "Քաշը գոտկատեղով բարձրացնելը և հարթակից կրունկները կտրելը։"
  },
  "hip_abduction": {
    "en": "Seated Hip Abduction",
    "hy": "Ազդրերի զատում նստած",
    "ru": "",
    "inc": 5,
    "search": "abductor outer thigh glute machine seated",
    "form": "Թաթերը պահիր հենակներին և ազդրերով բացիր բարձիկները։ Վերադարձիր վերահսկված։",
    "mistakes": "Իրանով թափ տալը և քաշը հետ գցելը։"
  },
  "hip_adduction": {
    "en": "Seated Hip Adduction",
    "hy": "Ազդրերի մոտեցում նստած",
    "ru": "",
    "inc": 5,
    "search": "adductor inner thigh machine seated",
    "form": "Բարձիկների սկզբնական դիրքը հարմարեցրու քեզ։ Ազդրերը սահուն մոտեցրու և նույն կերպ բացիր։",
    "mistakes": "Չափազանց լայն սկզբնական դիրքը և թափով փակելը։"
  },
  "cable_kickback": {
    "en": "Cable Glute Kickback",
    "hy": "Ոտքի հետ մղում բլոկով",
    "ru": "",
    "inc": 2.5,
    "search": "cable ankle strap glute hip extension kickback",
    "unit": "side",
    "form": "Կոճի կապը ամրացրու և բռնվիր հենակից։ Ոտքը տար հետ՝ կոնքը ուղիղ պահելով։",
    "mistakes": "Գոտկատեղը չափից կորացնելը և կոնքը կողք պտտելը։"
  },
  "cable_crunch": {
    "en": "Kneeling Cable Crunch",
    "hy": "Մարմնի ծալում բլոկով՝ ծնկած",
    "ru": "",
    "inc": 2.5,
    "search": "cable abs abdominal crunch rope kneeling core",
    "form": "Պարանը պահիր գլխի մոտ և կողերը մոտեցրու կոնքին։ Ձեռքերի դիրքը գրեթե անշարժ պահիր։",
    "mistakes": "Պարանը ձեռքերով ներքև ձգելը և կոնքով հետ նստելը։"
  },
  "ab_crunch_machine": {
    "en": "Ab Crunch Machine",
    "hy": "Մարմնի ծալում որովայնի մեքենայով",
    "ru": "",
    "inc": 5,
    "search": "abdominal machine crunch abs core seated",
    "form": "Հարմարեցրու նստատեղը և կողերը մոտեցրու կոնքին։ Վերադարձիր դանդաղ։",
    "mistakes": "Բռնակներից ձեռքերով թափ վերցնելը և քաշը հետ գցելը։"
  },
  "hollow_hold": {
    "en": "Hollow Body Hold",
    "hy": "Որովայնի ստատիկ պահում մեջքի վրա",
    "ru": "",
    "inc": 0,
    "search": "hollow body hold abs core static timed bodyweight",
    "unit": "s",
    "noE1": true,
    "form": "Գոտկատեղը պահիր հատակին։ Ձեռքերն ու ոտքերը դիր այնպիսի բարձրության վրա, որ կարողանաս պահել դիրքը։",
    "mistakes": "Գոտկատեղը հատակից կտրելը և շունչը պահելը։"
  },
  "incline_db_curl": {
    "en": "Incline Dumbbell Curl",
    "hy": "Թեք նստարանին բիցեպսի ծալում հանտելներով",
    "ru": "",
    "inc": 2,
    "search": "incline bench db bicep curl",
    "form": "Մեջքը հենիր նստարանին և հանտելները բարձրացրու արմունկները ծալելով։ Բազուկները պահիր գրեթե անշարժ։",
    "mistakes": "Ուսերը առաջ բերելը և հանտելները թափով բարձրացնելը։"
  },
  "hammer_curl": {
    "en": "Dumbbell Hammer Curl",
    "hy": "Չեզոք բռնումով բիցեպսի ծալում հանտելներով",
    "ru": "",
    "inc": 2,
    "search": "hammer curl neutral dumbbell db biceps",
    "form": "Ափերը պահիր իրար դիմաց։ Ծալիր արմունկները՝ բազուկները մարմնի կողքերին պահելով։",
    "mistakes": "Իրանով թափ տալը և դաստակները ծալելը։"
  },
  "preacher_curl": {
    "en": "Preacher Curl (Machine)",
    "hy": "Բիցեպսի ծալում Սքոթի մեքենայով",
    "ru": "",
    "inc": 5,
    "search": "preacher scott bicep curl machine seated",
    "form": "Բազուկները հենիր բարձիկին։ Բռնակը սահուն բարձրացրու ու իջեցրու՝ արմունկների դիրքը պահելով։",
    "mistakes": "Բազուկները հենակից պոկելը և քաշը կտրուկ իջեցնելը։"
  },
  "cable_curl": {
    "en": "Standing Cable Curl",
    "hy": "Կանգնած՝ բիցեպսի ծալում բլոկով",
    "ru": "",
    "inc": 2.5,
    "search": "low pulley cable bicep curl",
    "form": "Բռնակը բարձրացրու արմունկները ծալելով։ Բազուկները պահիր մարմնի կողքերին։",
    "mistakes": "Իրանով հետ թեքվելը և արմունկներն առաջ բերելը։"
  },
  "lateral_raise_machine": {
    "en": "Lateral Raise Machine",
    "hy": "Ձեռքերի կողային բարձրացում մեքենայով",
    "ru": "",
    "inc": 5,
    "search": "machine lateral raise side delts shoulders",
    "form": "Նստատեղն այնպես կարգավորիր, որ բարձիկները հարմար հենվեն բազուկներին։ Բարձրացրու բազուկները կողք։",
    "mistakes": "Ուսերը դեպի ականջները քաշելը և քաշը թափով բարձրացնելը։"
  },
  "incline_db_fly": {
    "en": "Incline Dumbbell Fly",
    "hy": "Թեք նստարանին ձեռքերի մոտեցում հանտելներով",
    "ru": "",
    "inc": 2,
    "search": "incline bench dumbbell db chest fly",
    "form": "Արմունկները թեթև ծալած պահիր և հանտելները աղեղով մոտեցրու իրար։",
    "mistakes": "Շարժումը մամլման վերածելը և ձեռքերը չափազանց խորը իջեցնելը։"
  },
  "ez_skullcrusher": {
    "en": "EZ-Bar Lying Triceps Extension",
    "hy": "Պառկած՝ տրիցեպսի ուղղում EZ ձողով",
    "ru": "",
    "inc": 2.5,
    "search": "skull crusher skullcrusher lying ez french press triceps",
    "form": "Պառկիր նստարանին։ Բազուկների դիրքը պահելով՝ ծալիր արմունկները և վերահսկված ուղղիր։",
    "mistakes": "Արմունկները շատ լայն բացելը և ձողը թափով իջեցնելը։"
  },
  "kettlebell_swing": {
    "en": "Kettlebell Swing",
    "hy": "Գիրայի ճոճում",
    "ru": "",
    "inc": 4,
    "search": "kettlebell hip hinge swing glutes kettlebell swings",
    "form": "Կոնքից թեքվիր և գիրան առաջ տար կոնքի արագ ուղղումով։ Ձեռքերը միայն ուղղորդում են գիրան։",
    "mistakes": "Շարժումը նստվածքի վերածելը և գիրան ձեռքերով բարձրացնելը։"
  }
};

for (const [id, {form,mistakes,...info}] of Object.entries(EXTRA_GYM_EXERCISES)) {
  EX[id] = info;
  EXERCISE_GUIDES[id] = {form,mistakes};
}
Object.assign(ALTS, {
  incline_machine:['incline_db','incline_barbell','smith_incline'],
  incline_db:[...ALTS.incline_db,'incline_barbell','smith_incline'],
  incline_barbell:['incline_db','incline_machine','smith_incline'],
  smith_incline:['incline_db','incline_machine','incline_barbell'],
  bench:['flat_db','machine_press','smith_flat'],
  leg_press:[...ALTS.leg_press,'pendulum_squat'],
  lat_pd:[...ALTS.lat_pd,'pull_up'],
  cs_row:[...ALTS.cs_row,'plate_tbar'],
});

const REPDB_FRAMES = {
  db_floor_press:["/guide-media/repdb-240f8021-db_floor_press-0.webp","/guide-media/repdb-240f8021-db_floor_press-1.webp"],
  db_reverse_curl:["/guide-media/repdb-240f8021-db_reverse_curl-0.webp","/guide-media/repdb-240f8021-db_reverse_curl-1.webp"],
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
  push_up:["/guide-media/repdb-240f8021-push_up-0.webp","/guide-media/repdb-240f8021-push_up-1.webp"],
  dip:["/guide-media/repdb-240f8021-dip-0.webp","/guide-media/repdb-240f8021-dip-1.webp"],
  pull_up:["/guide-media/repdb-240f8021-pull_up-0.webp","/guide-media/repdb-240f8021-pull_up-1.webp"],
  chin_up:["/guide-media/repdb-240f8021-chin_up-0.webp","/guide-media/repdb-240f8021-chin_up-1.webp"],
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
  lat_pd:["/guide-media/repdb-240f8021-lat_pd-0.webp","/guide-media/repdb-240f8021-lat_pd-1.webp"]
};

const GYM_THUMBNAILS = {
  "lp_calf": "/guide-media/oei-2786aefa-lp_calf-end.webp",
  "incline_machine": "/guide-media/oei-2786aefa-incline_machine-end.webp",
  "plate_tbar": "/guide-media/oei-2786aefa-plate_tbar-end.webp",
  "pendulum_squat": "/guide-media/oei-2786aefa-pendulum_squat-end.webp"
};

const EXERCISE_CATALOGUE = new Map(Object.entries(EX).flatMap(([id, info]) =>
  [[exerciseNameKey(id), id], [exerciseNameKey(info.en), id]]));
for (const [name, id] of [
  ['forearm plank','plank'], ['incline chest press machine','incline_machine'],
  ['incline machine press','incline_machine'], ['chest supported t bar row','plate_tbar'],
  ['barbell bent over row','bent_barbell_row'],
  ['leg press machine','leg_press'], ['standing calf raise machine','calf'],
  ['chest press machine','machine_press'], ['chest fly machine','pec_deck'],
  ['rear delt reverse fly machine','rev_pec'], ['seated shoulder press machine','machine_ohp'],
  ['cable fly crossovers','cable_fly']
]) EXERCISE_CATALOGUE.set(name, id);

function exerciseGuideKey(id){
  const catalogueId = EXERCISE_CATALOGUE.get(exerciseNameKey(id));
  return Object.hasOwn(EXERCISE_GUIDES, catalogueId) ? catalogueId : null;
}
function exerciseDetailName(id){
  const catalogueId = EXERCISE_CATALOGUE.get(exerciseNameKey(id));
  return exInfo(catalogueId ?? id).en;
}
function exerciseMediaCredit(){
  return '<p class="small muted guide-credit"><a href="https://repdb.co/" rel="noopener">Exercise data by RepDB (repdb.co)</a></p>';
}

function exerciseThumbnail(id){
  const key = EXERCISE_CATALOGUE.get(exerciseNameKey(id)) || MUSCLE_IMPORT_ALIASES.get(exerciseNameKey(id));
  const alternative = Object.hasOwn(GYM_THUMBNAILS,key) ? GYM_THUMBNAILS[key] : '';
  const frame = Object.hasOwn(REPDB_FRAMES,key) ? REPDB_FRAMES[key].at(-1) : alternative;
  return '<span class="exercise-thumb' + (frame ? ' has-frame' : '') + (alternative ? ' gym-frame' : '') + '" aria-hidden="true">'
    + (frame ? '<img src="' + esc(frame) + '" alt="" width="48" height="48" loading="lazy" decoding="async" draggable="false">' : '')
    + '</span>';
}

function exerciseIdentity(id, name = exerciseDetailName(id)){
  return '<span class="exercise-identity">' + exerciseThumbnail(id)
    + '<span class="exercise-name" translate="no">' + esc(name) + '</span></span>';
}

function exerciseThumbButton(id){
  return '<button type="button" class="exercise-thumb-button" data-act="exerciseGuide" data-id="' + esc(id)
    + '" aria-label="' + esc(exerciseDetailName(id)) + ' · Մանրամասներ">' + exerciseThumbnail(id) + '</button>';
}

function exerciseLibraryRows(query){
  const words = exerciseSearchKey(query).split(' ').filter(Boolean);
  const ids = [...Object.keys(EX),...Object.keys(S.exercises)];
  return ids.map(id => ({id,name:exerciseDetailName(id),info:exInfo(id),muscles:exerciseMuscles(id)}))
    .filter(({id,name,info,muscles}) => {
      const key = exerciseSearchKey([id,name,info.hy,info.search,...muscles.map(group => MUSCLE_LABELS[group])].join(' '));
      return words.every(word => key.includes(word) || exerciseSearchKey(window.trainingLocale.text(key)).includes(word));
    })
    .sort((a,b) => a.name.localeCompare(b.name))
    .map(({id,muscles}) => '<div class="li"><div class="main">' + exerciseNameButton(id)
      + (muscles.length ? '<p class="small muted">' + muscles.map(group => MUSCLE_LABELS[group]).join(' · ') + '</p>' : '')
      + '</div></div>').join('') || '<p class="empty">Վարժություն չի գտնվել։</p>';
}

function exerciseLibraryPage(){
  const query = S.form.librarySearch || '';
  return '<div class="page"><section class="sec"><header><h2>Վարժությունների գրադարան</h2></header>'
    + '<label class="f">Որոնել վարժություն<input type="search" name="librarySearch" value="' + esc(query) + '" autocomplete="off"></label>'
    + '<div class="list" id="libraryResults">' + exerciseLibraryRows(query) + '</div>' + exerciseMediaCredit() + '</section></div>';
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
  return '<button type="button" class="exercise-link '+extraClass+'" data-act="exerciseGuide" data-id="'+esc(id)+'">'+exerciseIdentity(id,name)+'</button>';
}
function exercisePreviewRow(id, label, detail = '', methods = []){
  return '<li><button type="button" class="exercise-preview-row" data-act="exerciseGuide" data-id="' + esc(id) + '">'
    + '<span class="exercise-preview-block num">' + esc(label) + '</span>' + exerciseThumbnail(id)
    + '<span class="exercise-preview-text"><b translate="no">' + esc(exerciseDetailName(id)) + '</b>'
    + (detail ? '<small>' + esc(detail) + '</small>' : '')
    + (methods.length ? '<small>' + esc(methods.join(' · ')) + '</small>' : '')
    + '</span><svg class="exercise-preview-chevron" viewBox="0 0 16 16" aria-hidden="true"><path d="m6 3 5 5-5 5"/></svg>'
    + '</button></li>';
}

function formButton(id){
  const guide = exerciseGuideKey(id);
  const label = Object.hasOwn(S.exercises,id) ? 'Վարժության քարտ' : guide ? 'Ինչպես կատարել' : 'Մանրամասներ';
  const action = guide ? 'Կատարման ձև' : 'Մանրամասներ';
  return '<button type="button" class="btn sm ghost form-link" data-act="exerciseGuide" data-id="'+esc(id)+'" aria-label="'+esc(exerciseDetailName(id))+' · '+action+'">'+label+'</button>';
}
function recordedExerciseGroups(){
  const groups = new Map();
  for (const session of doneSessions(S.sessions).reverse()) {
    for (const exercise of session.exercises || []) {
      const sets = (exercise.sets || []).filter(set => set?.done);
      if (!sets.length) continue;
      const nameKey = exerciseNameKey(exercise.ex);
      const key = EXERCISE_CATALOGUE.get(nameKey) ?? nameKey;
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
function exerciseHistoryButton(id){
  return '<button type="button" class="btn sm ghost form-link" data-act="exerciseHistory" data-id="'+esc(id)
    +'" aria-label="'+esc(exerciseDetailName(id))+' · Սեթերի պատմություն">Սեթերի պատմություն</button>';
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
  return '<div class="history-chart" tabindex="0" role="region" aria-label="'+title+'"><svg role="img" aria-label="'+title
    +'՝ ըստ սեթերի և մարզումների" viewBox="0 0 '+width+' 192" style="min-width:'+Math.max(245,width-48)+'px">'+marks+'</svg></div>'
    + '<p class="small muted">Յուրաքանչյուր կետ մեկ սեթ է։ Կետերը խմբավորված են ըստ մարզման և դասավորված ըստ սեթերի հերթի։</p>';
}

function historySetTable({session,sets}, type, expanded){
  const timed = type === 'duration';
  const columns = timed ? '<th scope="col">Վրկ</th>'
    : '<th scope="col">Կգ</th><th scope="col">'+(type==='distance'?'Մ':'Կրկն.')+'</th>';
  return '<details'+(expanded?' open':'')+'><summary><b>'+esc(session.date)+'</b> · '+esc(workoutHistoryTitle(session))+' · '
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
  const modes = type === 'duration' ? '' : '<div class="row" role="group" aria-label="Գծապատկերի չափում">'
    + ['weight',type].map(key => '<button type="button" class="btn ghost" data-act="historyMetric" data-metric="'+key
      +'" aria-pressed="'+(metric===key)+'">'+HISTORY_METRICS[key].button+'</button>').join('')+'</div>';
  const pages = entries.length <= EXERCISE_HISTORY_PAGE_SIZE ? '' : '<div class="history-pages">'
    + '<button type="button" class="btn quiet" data-act="historyPage" data-step="1"'+(start+visible.length>=entries.length?' disabled':'')+'>Ավելի հին</button>'
    + '<span class="small muted">'+(start+1)+'–'+(start+visible.length)+' / '+entries.length+'</span>'
    + '<button type="button" class="btn quiet" data-act="historyPage" data-step="-1"'+(!page?' disabled':'')+'>Ավելի նոր</button></div>';
  content.innerHTML = '<div class="set-history">'+modes+historyChart([...visible].reverse(),metric,type)+pages
    +visible.map((entry,i)=>historySetTable(entry,type,i===0)).join('')+'</div>';
  if (trigger) {
    const candidates = [...content.querySelectorAll('[data-act="'+trigger.dataset.act+'"]:enabled')];
    const next = candidates.find(button => button.dataset.metric===trigger.dataset.metric && button.dataset.step===trigger.dataset.step);
    (next || candidates[0])?.focus({preventScroll:true});
  }
}

function openExerciseHistory(id){
  const nameKey = exerciseNameKey(id);
  const catalogueId = EXERCISE_CATALOGUE.get(nameKey);
  const group = recordedExerciseGroups().get(catalogueId ?? nameKey);
  const entries = group ? [...group.entries.values()] : [];
  const unit = exInfo(catalogueId ?? id).unit;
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
  const guide = custom || (key ? EXERCISE_GUIDES[key] : null);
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

  if (custom) {
    content.innerHTML = (!custom.form && !custom.mistakes ? '<p class="small muted">Վարժության քարտը դեռ դատարկ է։</p>' : '')
      + '<div class="exercise-options"><label class="f">Ճիշտ կատարում<textarea name="exerciseCardForm" maxlength="2000" rows="3" translate="no">'
      + esc(custom.form) + '</textarea></label><label class="f">Տարածված սխալներ<textarea name="exerciseCardMistakes" maxlength="2000" rows="3" translate="no">'
      + esc(custom.mistakes) + '</textarea></label>'
      + '<button type="button" class="btn" data-act="saveExerciseCard" data-id="' + esc(id) + '">Պահել վարժության քարտը</button></div>';
    if (!wasOpen) dialog.showModal();
    else modes.querySelector('[aria-pressed="true"]')?.focus({preventScroll:true});
    content.scrollTop = 0;
    return;
  }

  const imageFallback='<p class="small muted" data-image-status hidden>Լուսանկարը չբեռնվեց։ Փորձիր փակել և կրկին բացել։</p>';
  const repDbFrames = Object.hasOwn(REPDB_FRAMES, key) ? REPDB_FRAMES[key] : [];
  const frames=repDbFrames.length
    ? '<div class="guide-frames">'
      + (repDbFrames.length>1?'<div class="guide-tabs" role="group" aria-label="Վարժության դիրքեր">'
        +repDbFrames.map((_,i)=>'<button type="button" class="btn ghost" data-act="guideFrame" data-frame="'+i+'" aria-pressed="'+String(i===0)+'">Դիրք '+(i+1)+'</button>').join('')
        +'<button type="button" class="btn ghost" data-act="guidePlay" disabled>Նվագարկել</button></div>':'')
      + '<div class="guide-stage"' + (repDbFrames.length > 1 ? ' data-gesture="frames"' : '') + '>'+repDbFrames.map((url,i)=>'<figure data-guide-frame="'+i+'"'+(i?' hidden':'')+'>'
        +'<img draggable="false" src="'+esc(url)+'" alt="'+esc(name+' · դիրք '+(i+1))+'" decoding="async"></figure>').join('')
      + imageFallback + '</div>' + exerciseMediaCredit() + '</div>'
    : '<p class="small muted">Այս տարբերակի համար հասանելի է գրավոր ուղեցույցը։</p>';
  const detail = techniqueDetails(key);
  content.innerHTML = frames + (detail.setup || '') + '<section><h3>Ճիշտ կատարում</h3><p>'+esc(guide.form)+'</p></section>'
    + (detail.cues || '') + '<section><h3>Տարածված սխալներ</h3><p>'+esc(guide.mistakes)+'</p></section>' + (detail.video || '');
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

