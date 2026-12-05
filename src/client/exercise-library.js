const EXERCISE_GUIDES = {
  "squat": {
    "frames": [],
    "form": "Ձողը դիր մեջքի վերին մասում և ոտքերն ամուր դիր հատակին։ Նստիր կոնքով ու ծնկներով, ապա կանգնիր՝ ամբողջ թաթով հրելով հատակը։",
    "mistakes": "Կրունկները բարձրացնելը, ծնկները դեպի ներս թողնելը, վերահսկելի խորությունից ներքև իջնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "rdl": {
    "frames": [],
    "form": "Կանգնիր՝ ձողը ազդրերի մոտ, ծնկները թեթև ծալած։ Կոնքը տար հետ՝ ձողը պահելով ոտքերին մոտ։ Վերադարձիր կանգնած դիրքի, երբ ազդրերի հետևում ձգում զգաս։",
    "mistakes": "Շարժումը նստվածքի վերածելը, ձողը մարմնից հեռացնելը, մեջքը կլորացնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "leg_press": {
    "frames": [],
    "form": "Ամբողջ թաթերով հենվիր հարթակին։ Իջեցրու այնքան, որ կոնքը մնա նստատեղին։ Հրիր հարթակը՝ ծնկները պահելով թաթերի ուղղությամբ։",
    "mistakes": "Գոտկատեղը հենակից պոկելը, ծնկները ներս թողնելը կամ ավարտին կտրուկ ուղղելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "leg_curl": {
    "frames": [],
    "form": "Ծունկը հավասարեցրու մեքենայի առանցքին, գլանը դիր կոճից վեր, ամրացրու ազդրերը։ Կրունկները տար նստատեղի տակ և դանդաղ վերադարձրու։",
    "mistakes": "Մեքենայի առանցքը սխալ կարգավորելը, կոնքը բարձրացնելը, գլանը բաց թողնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "calf": {
    "frames": [
      "/guide-media/calf-0.webp",
      "/guide-media/calf-1.webp"
    ],
    "form": "Հենվիր թաթերի առջևի մասով։ Ծնկների դիրքը պահիր կայուն, բարձրացրու կրունկները և վերահսկված իջեցրու։",
    "mistakes": "Ցատկերով բարձրանալը, ծնկներով շարժվելը, կոճերը կողք թեքելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "pallof": {
    "frames": [],
    "form": "Կանգնիր բլոկին կողքով և բռնակը պահիր կրծքի մոտ։ Հրիր ուղիղ առաջ՝ թույլ չտալով, որ բլոկը պտտի իրանդ։ Վերադարձրու կրծքին։",
    "mistakes": "Մարմինը դեպի բլոկ պտտելը, կողք թեքվելը, չափից ծանր բեռ ընտրելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "carry": {
    "frames": [],
    "form": "Մեկ ձեռքով բռնիր ծանրությունը և քայլիր հանգիստ, կարճ քայլերով։ Ուսերն ու կոնքը պահիր նույն մակարդակին։ Կրկնիր մյուս կողմով։",
    "mistakes": "Դեպի ծանրությունը կամ հակառակ կողմը թեքվելը, ուսը բարձրացնելը, ծանրությունը ճոճելը։"
  },
  "incline_db": {
    "frames": [],
    "form": "Թեք նստարանին ոտքերդ հենիր հատակին։ Հանտելներն իջեցրու կրծքի վերին մասի երկու կողմում, հետո հրիր վեր՝ դաստակները պահելով արմունկների վերևում։",
    "mistakes": "Նստարանը չափից ուղղաձիգ դնելը, արմունկները լայն բացելը, չափից խոր իջնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "cs_row": {
    "frames": [],
    "form": "Կուրծքը հենիր թեք նստարանին։ Արմունկները տար հետ, ապա ձեռքերը վերահսկված բաց թող ներքև։",
    "mistakes": "Կուրծքը նստարանից բարձրացնելը, ուսերը դեպի ականջները քաշելը, թափով ձգելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "db_ohp": {
    "frames": [],
    "form": "Նստիր՝ ոտքերդ հատակին։ Հանտելները պահիր ուսերի կողքին, մամլիր վեր և դանդաղ վերադարձիր նույն կետին։",
    "mistakes": "Գոտկատեղը չափազանց կորացնելը, դաստակները հետ ծալելը, անկառավարելի իջեցնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "lat_pd": {
    "frames": [],
    "form": "Ազդրերը ամրացրու հենակով։ Ձողը բռնիր ուսերից փոքր-ինչ լայն և քաշիր դեպի կրծքի վերին մասը՝ արմունկներն իջեցնելով։",
    "mistakes": "Ձողը գլխի հետև տանելը, ծայրահեղ լայն բռնումը, մարմնով հետ ճոճվելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "lat_raise": {
    "frames": [],
    "form": "Բռնիր ստորին բլոկի բռնակը կողքից։ Թեթև ծալած արմունկով ձեռքը բարձրացրու կողք և փոքր-ինչ առաջ՝ մոտ ուսի բարձրության։",
    "mistakes": "Ուսը դեպի ականջ բարձրացնելը, իրանով թափ տալը, բռնակը արագ բաց թողնելը։"
  },
  "cable_fly": {
    "frames": [],
    "form": "Մի ոտքը դիր առաջ և թեթև ծալիր արմունկները։ Ձեռքերը աղեղով մոտեցրու կրծքի դիմաց, ապա բացիր մինչև հարմար ձգում։",
    "mistakes": "Արմունկի անկյունը անընդհատ փոխելը, մալուխները շատ հետ թողնելը, մարմնով հրելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "face_pull": {
    "frames": [],
    "form": "Պարանը դիր մոտ աչքերի բարձրությանը։ Քաշիր դեպի դեմքը, պարանի ծայրերը տար քունքերի երկու կողմ և դանդաղ վերադարձրու։",
    "mistakes": "Իրանով հետ ընկնելը, ուսերը բարձրացնելը, պարանն ուղղակի դեպի կուրծք քաշելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "pushdown": {
    "frames": [],
    "form": "Արմունկները պահիր կողքերիդ մոտ։ Ուղղիր նախաբազուկները դեպի ներքև, ապա դանդաղ ծալիր արմունկները։",
    "mistakes": "Իրանով սեղմելը, արմունկներն առաջ ու հետ տանելն ու դաստակները կոտրելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "trap_dl": {
    "frames": [],
    "form": "Կանգնիր շրջանակի մեջտեղում և բռնիր երկու բռնակները։ Ոտքերով հրիր հատակը, ուղղիր կոնքն ու ծնկները և իջեցրու նույն ուղով։",
    "mistakes": "Մեկ կողմով շուտ բարձրանալը, մեջքը կլորացնելը, ավարտին հետ թեքվելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "flat_db": {
    "frames": [],
    "form": "Պառկիր հարթ նստարանին, ոտքերը՝ հատակին։ Հանտելներն իջեցրու կրծքի երկու կողմում և սեղմիր վեր՝ դաստակները պահելով արմունկների վերևում։",
    "mistakes": "Արմունկները շատ լայն բացելը, հանտելներն իրար խփելը, կոնքը նստարանից բարձրացնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "sa_row": {
    "frames": [],
    "form": "Մի ձեռքով հենվիր նստարանին և իրանդ պահիր կայուն։ Հանտելը քաշիր դեպի կոնքը, հետո իջեցրու՝ առանց իրանը պտտելու։",
    "mistakes": "Բարձրացնելիս իրանը բացելն ու ուսը վեր քաշելը, հանտելը թափով սկսելն ու գցելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "lunge": {
    "frames": [],
    "form": "Արա վերահսկվող քայլ առաջ և ծալիր երկու ծնկները։ Հրիր հատակը առջևի ոտքով և անցիր հաջորդ քայլին։",
    "mistakes": "Ոտքերը մեկ գծի վրա դնելը, առջևի ծնկի ներս ընկնելը, հատակից հետին ոտքով թափ վերցնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "back_ext": {
    "frames": [],
    "form": "Հենակը դիր կոնքածալից ներքև։ Կոնքից ծալվելով իջեցրու իրանը, հետո բարձրացրու մինչև ոտքերի հետ մոտ մեկ գիծ կազմելը։",
    "mistakes": "Գոտկատեղը վերևում հետ ծռելը, շարժումը մեջքից սկսելը, թափ օգտագործելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "ez_curl": {
    "frames": [],
    "form": "Բռնիր ձողի թեք հատվածները։ Արմունկները պահիր կողքերիդ մոտ, բարձրացրու ձողն ու դանդաղ իջեցրու։",
    "mistakes": "Կոնքով թափ տալը, դաստակները ծալելը, արմունկները զգալիորեն առաջ տանելն ու արագ իջեցնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "knee_raise": {
    "frames": [],
    "form": "Կախվիր ձողից և նախ հանդարտեցրու ճոճումը։ Ծնկները բարձրացրու դեպի իրան՝ կոնքը թեթև ներս ծալելով, հետո դանդաղ իջեցրու։",
    "mistakes": "Ոտքերով թափ վերցնելը, գոտկատեղը չափից կորացնելը, իջնելիս շարժումը բաց թողնելը։"
  },
  "hack_squat": {
    "frames": [
      "/guide-media/hack_squat-0.webp",
      "/guide-media/hack_squat-1.webp"
    ],
    "form": "Մեջքն ու ուսերը հենիր բարձիկներին։ Ամբողջ թաթով հրիր հարթակը և իջեցրու այնքան, որ հենումն ու ծնկների ուղղությունը պահպանվեն։",
    "mistakes": "Կրունկները պոկելը, ծնկները ներս թողնելը, սահնակը կտրուկ կանգնեցնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "goblet": {
    "frames": [],
    "form": "Հանտելը պահիր կրծքի մոտ։ Ծալիր կոնքն ու ծնկները մինչև վերահսկելի խորություն և կանգնիր ամբողջ թաթով հրելով։",
    "mistakes": "Հանտելը մարմնից հեռացնելը, կրունկները բարձրացնելը, ծնկների ներս ընկնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "bss": {
    "frames": [],
    "form": "Հետևի թաթը դիր կայուն հենակի վրա։ Առջևի ոտքի վրա իջիր ուղիղ ներքև և նույն ոտքով հրիր ու վեր կաց։",
    "mistakes": "Հետևի ոտքով հրելը, առջևի թաթի կրունկը բարձրացնելը, շատ նեղ դիրք ընդունելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "reverse_lunge": {
    "frames": [],
    "form": "Քայլ արա հետ։ Ծալիր երկու ծնկներն ու իրանդ պահիր կայուն։ Հիմնականում առջևի ոտքով հրիր և վերադարձիր կանգնած դիրքի։",
    "mistakes": "Ոտքերը խաչելը, առջևի կրունկը բարձրացնելը, հետ գնալիս ընկնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "conv_dl": {
    "frames": [],
    "form": "Ձողը դիր թաթի միջնամասի վերևում։ Կոնքից ծալվիր, բռնիր ձողը և հրիր հատակը՝ ձողը մոտ պահելով ոտքերին։ Կանգնիր ուղիղ։",
    "mistakes": "Ձողը մարմնից հեռացնելը, հատակից կտրուկ պոկելը, վերջում մեջքով հետ թեքվելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "db_rdl": {
    "frames": [],
    "form": "Հանտելները պահիր ազդրերին մոտ և թեթև ծալիր ծնկները։ Կոնքը տար հետ մինչև ազդրի հետևում ձգում և վերադարձիր կանգնած դիրքի։",
    "mistakes": "Ծնկները շարունակ ծալելը, հանտելներն առաջ տանելը, մեջքը կլորացնելը։"
  },
  "lying_curl": {
    "frames": [],
    "form": "Փորի վրա պառկիր այնպես, որ ծնկները համընկնեն մեքենայի առանցքին։ Կրունկները քաշիր դեպի հետույքը, կոնքը պահիր բարձիկին։",
    "mistakes": "Կոնքը բարձրացնելը, գոտկատեղը կորացնելը, քաշն արագ գցելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "seated_calf": {
    "frames": [],
    "form": "Թաթերի առջևի մասը դիր հարթակին, բարձիկը՝ ազդրերին։ Շարժիր կրունկները վեր ու վար՝ առանց ծնկներով հրելու։",
    "mistakes": "Ներքևում զսպանակվելը, կիսատ շարժումները և կոճերի կողք թեքվելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "lp_calf": {
    "frames": [
      "/guide-media/lp_calf-0.webp",
      "/guide-media/lp_calf-1.webp"
    ],
    "form": "Օգտագործիր միայն սրունքների աշխատանքի համար հարմար մեքենա։ Թաթերի առջևի մասը վստահ հենիր հարթակին և շարժիր միայն կոճերը։",
    "mistakes": "Սայթաքուն կամ փոքր հենում, ծնկներից հրելն ու ծայրամասում կրունկները թափով իջեցնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "dead_bug": {
    "frames": [],
    "form": "Մեջքի վրա պառկիր, ձեռքերը՝ վեր, ծնկները՝ ծալած։ Դանդաղ հեռացրու հակառակ ձեռքն ու ոտքը։ Վերադարձիր և փոխիր կողմը։",
    "mistakes": "Գոտկատեղը հատակից բարձրացնելը, չափից երկար պարզվելը, արագ կողմ փոխելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "farmer": {
    "frames": [],
    "form": "Երկու ձեռքերում պահիր համաչափ ծանրություններ։ Քայլիր ուղիղ ու վերահսկված՝ քաշերը մարմնի կողքերին։",
    "mistakes": "Ուսերը վեր քաշելը, ծանրությունները ճոճելը, շտապ կամ չափազանց երկար քայլերը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "incline_machine": {
    "frames": [
      "/guide-media/brolift-incline-machine-0.webp",
      "/guide-media/brolift-incline-machine-1.webp"
    ],
    "form": "Բռնակները դիր կրծքի վերին մասի բարձրությանը և մեջքը պահիր հենակին։ Հրիր թեք վեր, ապա սահուն վերադարձիր։ Միևնույն սարքի սեթերը համեմատելու համար գրանցիր երկու կողմերի սկավառակների ընդհանուր քաշը։",
    "mistakes": "Նստատեղի սխալ բարձրությունը, կոնքը բարձրացնելը, բռնակները կտրուկ հետ թողնելը։",
    "credit": [
      { "label": "Everkinetic", "url": "https://github.com/everkinetic/data" },
      { "label": "Line art by Brolift", "url": "https://brolift.app/exercises/incline-chest-press" },
      { "label": "CC BY-SA 4.0", "url": "https://creativecommons.org/licenses/by-sa/4.0/" }
    ]
  },
  "machine_press": {
    "frames": [],
    "form": "Բռնակները կարգավորիր կրծքի միջնամասի բարձրությանը։ Նստիր մեջքով հենված, հրիր առաջ, հետո դանդաղ վերադարձրու։",
    "mistakes": "Ուսերն առաջ գցելը, արմունկները կտրուկ ուղղելը, բռնակները բաց թողնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "bench": {
    "frames": [],
    "form": "Ոտքերը դիր հատակին ու թիակները հենիր նստարանին։ Ձողը վերահսկված իջեցրու կրծքին և մամլիր վեր։ Օգտագործիր անվտանգության հենակներ կամ օգնող մարդ։",
    "mistakes": "Ձողը կրծքից հետ ցատկեցնելը, դաստակները չափից հետ ծալելը, նստարանից կոնքը պոկելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "seated_row": {
    "frames": [],
    "form": "Թաթերը հենիր հարթակին, ծնկները թող թեթև ծալած։ Բռնակը քաշիր դեպի ստորին կողերը՝ արմունկները հետ տանելով, ապա դանդաղ բացիր ձեռքերը։",
    "mistakes": "Իրանով ճոճվելը, ուսերը վեր քաշելը, մալուխը կտրուկ բաց թողնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "machine_row": {
    "frames": [],
    "form": "Կարգավորիր նստատեղը, որ բռնակներին հասնես առանց ուսերը վեր քաշելու։ Քաշիր՝ արմունկները հետ տանելով։ Եթե կա կրծքի հենակ, պահիր շփումը։",
    "mistakes": "Իրանով թափ տալը, ուսերը բարձրացնելը, ծանրությանը թույլ տալը՝ արագ քեզ առաջ քաշի։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "machine_ohp": {
    "frames": [],
    "form": "Նստատեղը կարգավորիր, որ բռնակները սկսեն ուսերի մոտ։ Մեջքը հենիր, մամլիր վեր և իջեցրու առանց կտրուկ կանգի։",
    "mistakes": "Նստատեղը շատ ցածր դնելը, գոտկատեղը կորացնելը, քաշը արագ իջեցնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "neutral_pd": {
    "frames": [],
    "form": "Բռնիր զուգահեռ բռնակները, ազդրերը ամրացրու։ Արմունկները տար ներքև՝ բռնակը հասցնելով վերին կրծքին, հետո ձգվիր վեր վերահսկված։",
    "mistakes": "Իրանով հետ ճոճվելը, բռնակը որովայնին քաշելը, ձեռքերը վեր բաց թողնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "db_lat_raise": {
    "frames": [],
    "form": "Հանտելները պահիր կողքերիդ մոտ։ Թեթև ծալած արմունկներով բարձրացրու կողք և փոքր-ինչ առաջ, մինչև մոտ ուսերի բարձրությունը։",
    "mistakes": "Ծնկներով կամ իրանով թափ տալը, ուսերը դեպի ականջները քաշելը, քաշը գցելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "pec_deck": {
    "frames": [],
    "form": "Նստատեղը կարգավորիր, որ արմունկներն ու բռնակները հարմար դիրքում լինեն կրծքի մոտ։ Ձեռքերն աղեղով մոտեցրու և դանդաղ բացիր։",
    "mistakes": "Ուսերն առաջ գցելը, չափից հետ բացվելը, ծանրության սալերը իրար խփելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "rev_pec": {
    "frames": [],
    "form": "Նստիր դեմքով դեպի հենակը։ Թեթև ծալած արմունկներով ձեռքերը բացիր կողքեր՝ կուրծքը հենակին պահելով։",
    "mistakes": "Ուսերը բարձրացնելը, կուրծքը հենակից պոկելը, ձեռքերով շատ հետ գնալը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "oh_ext": {
    "frames": [],
    "form": "Կանգնիր մեջքով դեպի բլոկը՝ պարանը գլխի հետևում։ Իրանդ կայուն պահելով ուղղիր արմունկները առաջ ու վեր, ապա դանդաղ ծալիր։",
    "mistakes": "Գոտկատեղը կորացնելը, արմունկները շատ լայն բացելը, ամբողջ ձեռքով ճոճվելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "db_oh_ext": {
    "frames": [],
    "form": "Հանտելը երկու ձեռքով պահիր գլխավերևում։ Ծալիր արմունկները՝ իջեցնելով հանտելը գլխի հետև, ապա ուղղիր՝ բազուկները կայուն պահելով։",
    "mistakes": "Արմունկները շատ բացելը, գոտկատեղը կորացնելը, հանտելն ավելի խոր իջեցնելը, քան կարող ես վերահսկել։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "db_curl": {
    "frames": [],
    "form": "Հանտելները պահիր կողքերիդ մոտ։ Ծալիր արմունկները՝ դաստակները կայուն պահելով, հետո վերահսկված իջեցրու։",
    "mistakes": "Կոնքով թափ տալը, դաստակները ծալելը, իջնելու հատվածը շտապելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "captain": {
    "frames": [],
    "form": "Նախաբազուկները հենիր բարձիկներին ու մեջքը պահիր հենակին։ Ծնկները բարձրացրու՝ կոնքը փոքր-ինչ ներս ծալելով, ապա դանդաղ իջեցրու։",
    "mistakes": "Ուսերի մեջ կախվելը, ոտքերը ճոճելը ու գոտկատեղը կորացնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "hyper_bw": {
    "frames": [],
    "form": "Ծնկներն ու ափերը հենիր հատակին։ Պարզիր հակառակ ձեռքն ու ոտքը՝ իրանը կայուն պահելով, հետո փոխիր կողմը։",
    "mistakes": "Կոնքը պտտելը, ոտքը չափից բարձր տանելը, գոտկատեղը կորացնելը։",
    "credit": "Birddog exercise · Pk0001 / Wikimedia Commons · CC BY-SA 4.0"
  },
  "wall_push": {
    "frames": [],
    "form": "Ափերը դիր պատին՝ մոտ կրծքի բարձրությանը։ Պահիր մարմինը մեկ գծով, մոտեցիր պատին արմունկները ծալելով և հրիր հետ։",
    "mistakes": "Կոնքն առաջ թողնելը, ուսերը վեր քաշելը, արմունկները ուղիղ կողք բացելը։",
    "credit": "Wall push-up · CDC Growing Stronger · հանրային սեփականություն"
  },
  "prone_w": {
    "frames": [],
    "form": "Փորի վրա պառկիր և ծալիր արմունկները՝ ձեռքերով W կազմելով։ Թեթև բարձրացրու ձեռքերը և դանդաղ իջեցրու՝ վիզը հանգիստ պահելով։",
    "mistakes": "Գլուխը կամ գոտկատեղը հետ ծռելը, ուսերը վեր քաշելը, ձեռքերով թափ տալը։"
  },
  "chair_squat": {
    "frames": [
      "/guide-media/chair_squat-0.webp"
    ],
    "form": "Նստիր կայուն աթոռի եզրին, թաթերը՝ հատակին։ Թեթև առաջ թեքվիր ու կանգնիր, հետո դանդաղ նստիր։",
    "mistakes": "Աթոռին ընկնելը, ծնկները ներս թողնելը, ոտքերը շատ առաջ դնելը։",
    "credit": "Chair-rise exercise · CDC STEADI · հանրային սեփականություն"
  },
  "glute_bridge": {
    "frames": [],
    "form": "Մեջքի վրա պառկիր՝ ծնկները ծալած։ Թաթերով հրիր հատակը և բարձրացրու կոնքը մինչև ազդրերն ու իրանը մոտ մեկ գիծ կազմեն։",
    "mistakes": "Գոտկատեղը բարձրագույն կետում ծռելը, ծնկները ներս թողնելը, թաթերը շատ հեռու դնելը։",
    "credit": "Free Exercise DB · Unlicense"
  },
  "bw_calf": {
    "frames": [
      "/guide-media/bw_calf-0.webp",
      "/guide-media/bw_calf-1.webp"
    ],
    "form": "Թեթև բռնվիր կայուն հենակից։ Բարձրացրու կրունկները՝ մարմնի քաշը պահելով թաթերի վրա, հետո վերահսկված իջեցրու։",
    "mistakes": "Ձեռքերով քեզ վեր քաշելը, ծնկներով թափ տալը, կոճերը դրսի եզրին գլորելը։",
    "credit": "Toe stand · CDC Growing Stronger · հանրային սեփականություն"
  },
  "plank": {
    "form": "Նախաբազուկները դիր հատակին՝ արմունկներն ուսերի տակ։ Գլուխը, կոնքն ու ոտքերը պահիր մեկ գծի վրա և շարունակիր շնչել։",
    "mistakes": "Կոնքը կախելը կամ չափից բարձրացնելը, շունչը պահելը։",
    "frames": [
      "/guide-media/plank-0.webp",
      "/guide-media/plank-1.webp"
    ],
    "credit": "Free Exercise DB · Unlicense"
  },
  "side_plank": {
    "form": "Կողքով հենվիր նախաբազկին՝ արմունկն ուսի տակ։ Բարձրացրու կոնքը, պահիր իրանը ուղիղ և կրկնիր մյուս կողմով։",
    "mistakes": "Կոնքը հատակին մոտ թողնելը, կուրծքը ներքև պտտելը, ուսը դեպի ականջը բարձրացնելը։",
    "frames": [
      "/guide-media/side_plank-0.webp",
      "/guide-media/side_plank-1.webp"
    ],
    "credit": "Free Exercise DB · Unlicense"
  }
};

const EXTRA_GYM_EXERCISES = {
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
  EXERCISE_GUIDES[id] = {frames:[],form,mistakes};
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
for (const [id,frames] of Object.entries(REPDB_FRAMES)) {
  Object.assign(EXERCISE_GUIDES[id], {frames,credit:'RepDB'});
}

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
function exerciseNameButton(id, extraClass = '', name = exerciseDetailName(id)){
  return '<button type="button" class="exercise-link '+extraClass+'" data-act="exerciseGuide" data-id="'+esc(id)+'" translate="no">'+esc(name)+'</button>';
}
function formButton(id){
  const guide = exerciseGuideKey(id);
  const label = guide ? 'Ինչպես կատարել' : 'Մանրամասներ';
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

$('exerciseGuide').addEventListener('close', stopGuidePlayback);
document.addEventListener('visibilitychange', () => {
  if (document.hidden) stopGuidePlayback();
});
function showExerciseGuide(id, historyMode = false){
  const key=exerciseGuideKey(id);
  const guide = key ? EXERCISE_GUIDES[key] : null;
  const name = exerciseDetailName(id);
  const dialog=$('exerciseGuide'), content=$('exerciseGuideContent');
  stopGuidePlayback();
  const showHistory = historyMode || !guide;
  const wasOpen = dialog.open;
  $('exerciseGuideTitle').textContent = name;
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
  const frames=guide?.frames.length
    ? '<div class="guide-frames">'
      + (guide.frames.length>1?'<div class="guide-tabs" role="group" aria-label="Վարժության դիրքեր">'
        +guide.frames.map((_,i)=>'<button type="button" class="btn ghost" data-act="guideFrame" data-frame="'+i+'" aria-pressed="'+String(i===0)+'">Դիրք '+(i+1)+'</button>').join('')
        +'<button type="button" class="btn ghost" data-act="guidePlay" disabled>Նվագարկել</button></div>':'')
      + '<div class="guide-stage"' + (guide.frames.length > 1 ? ' data-gesture="frames"' : '') + '>'+guide.frames.map((url,i)=>'<figure data-guide-frame="'+i+'"'+(i?' hidden':'')+'>'
        +'<img draggable="false" src="'+esc(url)+'" alt="'+esc(name+' · դիրք '+(i+1))+'" decoding="async"></figure>').join('')
      + imageFallback + '</div><p class="guide-credit">'
      + (guide.credit === 'RepDB' ? '<a href="https://repdb.co/" rel="noopener">Exercise data by RepDB (repdb.co)</a>'
        : Array.isArray(guide.credit) ? guide.credit.map(({label, url}) =>
          '<a href="'+esc(url)+'" rel="noopener">'+esc(label)+'</a>').join(' · ')
        : esc(guide.credit))
      + '</p></div>'
    : '<p class="small muted">Այս տարբերակի համար հասանելի է գրավոր ուղեցույցը։</p>';
  content.innerHTML = frames + '<section><h3>Ճիշտ կատարում</h3><p>'+esc(guide.form)+'</p></section>'
    + '<section><h3>Տարածված սխալներ</h3><p>'+esc(guide.mistakes)+'</p></section>';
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

