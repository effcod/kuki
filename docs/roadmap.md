# Plán verzí od 0.3.0

Směr schválil zadavatel 31. 12. 2026 (H600). Podobu jednotlivých verzí navrhla AI a potvrzuje se vždy při plánování té verze.
Dokud verze není naplánovaná, je její obsah návrh: nic na něm nestav dřív.

## Proč se směr mění

Rozbor hry z 31. 12. 2026 ukázal, že dnešní hra je hezká pohádka na jedno projití:

- Kdo zná cestu, projde ji za 7 minut. Jen desetinu toho času hráč něco dělá, zbytek jsou scény, čekání a chůze.
- Vede jedna správná cesta. Kdo se zasekne, nemá kam jít, a šikovnější dítě nezažije nic jiného než méně šikovné.
- Skok a let se zlepšují počtem opakování, ne šikovností. Po závěru není co dělat.
- Hlad, energie a noc každých pár minut zkracují právě to volné běhání, které má bavit. Energie a noc v 0.3.0 zůstávají, ale mnohem mírnější.

Další kraje za sebou, zvířata s vlastním životem a počasí by přidaly věci na dívání a místa k projití. Hře chybí věci na dělání.
Kuřátko, cit, vzhled, hraní beze slov a hotové mapy zůstávají, na nich se staví.

## Hra v jedné větě

Jsi kuřátko, které po volné louce hledá svou rodinu. Každý, koho najdeš, tě něco naučí a nastěhuje se domů.

## Zásady

1. **Nejdřív hračka, potom volnost, potom obsah.** Volná louka s nudným pohybem by byla jen větší prázdno.
2. **Krajina se nepřestavuje, jen odemyká.** Čtyři mapy zůstanou vedle sebe a domeček na kraji. Žádná nová mapa, dokud tyhle nejsou plné.
3. **Sbírají se jen pírka.** Každé nalezené bílé pírko je jedno mávnutí navíc. Kam kuřátko doletí, tam smí. Barevná pírka dostanou časem jinou vlastnost.
4. **Nic netrestá a nic nečeká.** Energie zůstává, ale jídla je dost a ve dne kuřátko neusne. Noc přichází sama, spát se nemusí. Od 0.4.0 žádný návrat na začátek levelu.
5. **Těžké věci jsou vždy dobrovolné.** Šestileté dítě hru zvládne samo, jedenáctileté až dvanáctileté v ní má skutečnou výzvu (H601).
6. **Do verze smí jen to, co slouží její jedné větě.** Každá verze má i seznam toho, co ze hry zmizí.
7. **Co děti nehrají podruhé, jde pryč.** Hra ani odměna se nedrží jen proto, že už je hotová.
8. **Když dítě čtrnáct dní nehraje, o nic nepřijde** a hra mu nic nepřipomíná. Žádné denní odměny, série ani losování.

## Přehled

| Verze | Téma | Co ověří | Odhad |
|---|---|---|---|
| 0.3.0 | Sytá louka a první mávnutí | vydrží děti běhat, jíst a létat bez úkolu? | **hotová ke hraní**, ověřuje se na dětech |
| 0.3.1 | Hrabání všude a opravy po hraní | nají se dítě, kde se mu zachce? | 4 až 6 h |
| 0.3.2 | Opravy po hraní | jde strkání, nošení vody a řezání svižněji? | 3 až 4 h |
| 0.3.3 | Level 4 dává smysl a druhé kuřátko si hráč najde sám | najde dítě druhé kuřátko samo a pozná, proč se v medvědím lese co stalo? | 4 až 6 h |
| 0.3.4 | Drobné opravy po hraní | nezdržuje hra dítě a najde si u vody a v roští něco nového? | 2 až 4 h |
| 0.4.0 | Kam doletím, tam smím (předběžný návrh) | odstraní volnost zaseknutí a nudu? | určí plánování |
| 0.5.0 | Sourozenci | chtějí najít dalšího? | 16 až 22 h |
| 0.6.0 | Hry s rodinou | pustí si hru i po konci? | 12 až 18 h |
| 0.7.0 | Celá rodina | je to hotová hra pro mladší i starší dítě? | 14 až 20 h |
| potom | Ve dvou na jednom zařízení | až to bude dávat smysl (H613) | 12 až 20 h |

Každá verze jsou jedna až dvě sessions a závěrečná kontrola. Po 0.3.0 se počítá s malou opravnou verzí na doladění letu.

## 0.3.0 Sytá louka a první mávnutí

**Stav: hotová ke hraní, ověřuje se na dětech.** Děti ani telefon ji zatím nezkoušely. Popis je v zadáních 060 až 067 ve [specs/](specs/),
známé drobnosti v [backlog.md](backlog.md#drobnosti-z-verze-030). Plán schválil zadavatel 1. 1. 2027, rozhodnutí jsou v [decisions.md](decisions.md#verze-030-sytá-louka-a-první-mávnutí).

- **Co ověřujeme:** vydrží děti běhat, hledat jídlo a létat deset minut bez úkolu a řeknou si o hru i druhý a třetí den? Pozná se to na chování, ne na tom, co řeknou.
- **Cíl pro hráče:** energie přestane překážet, jídlo je všude a různé, noc nenutí spát a kuřátko se naučí první mávnutí.
- **Rozsah:**
  - energie vydrží asi třikrát déle
  - jídlo v trávě a u kmenů, duhové žížalky, broučci na cestě
  - noc přijde sama a pomalu, spát se nemusí, je tmavší se světlem kolem kuřátka
  - první mávnutí a dvě bílá pírka. Trénink skoku a letu opakováním zůstává.
- **Pryč:** kypré záhony, povinná noc, zpomalení unaveného kuřátka dřív, než energie dojde.
- **Co sledovat:** Létají jen tak? Zkusí druhé pírko znovu? Jdou po duhové žížalce jako první (pak se energie ubere víc)? Přestanou kvůli hladu létat
  (pak zlevní let)? Zůstanou v noci vzhůru, nebo se mladší bojí tmy? Honí broučka a přijdou samy na hrabání?
- **Když ne:** jedna opravná verze. Když nepomůže, těžiště se přesune z letu na legrační činnosti a hry s rodinou jdou dřív.

## 0.3.1 Hrabání všude a opravy po hraní

Obsah zadal zadavatel 1. 1. 2027 po hraní 0.3.0, rozhodnutí jsou v [decisions.md](decisions.md#verze-031-hrabání-všude-a-opravy-po-hraní).

- **Cíl pro hráče:** hrabat jde kdekoli v zelené trávě a žížalky vypadají hezky, v travnatém domečku se dá spát a má stěny,
  bílé pírko je odměna za jezerem a vzácní broučci dají práci.
- **Rozsah:**
  - hrabání kdekoli v trávě a 3D žížalka
  - travnatý domeček se stěnami, spánek v posteli nebere energii
  - jedno bílé pírko za lekníny v levelu 2
  - vzácnější broučci lépe uhýbají, dva nejvzácnější můžou utéct
- **Pryč:** trsy jiné trávy, pírko na louce a pírko nad vchodem do levelu 2.
- **Co sledovat:** Hrabou jen tak? Najdou malé tlačítko samy? Vzdají to, když žížalka dlouho není? Honí roháčka znovu, když uteče?

## 0.3.2 Opravy po hraní

Obsah zadal zadavatel 1. 1. 2027 po hraní 0.3.1, rozhodnutí jsou v [decisions.md](decisions.md#verze-032-opravy-po-hraní).

- **Cíl pro hráče:** kmeny, kopretiny a kámen u veverky vypadají, jak mají, veverka pije přirozeně, strkání, nošení vody a řezání jsou kratší,
  důlky po kamenech zarostou a přivítání s mámou jde přeskočit.
- **Rozsah:**
  - kmeny a pařezy bez hlíny a bílých okrajů, celé kopretiny, kámen u veverčina stromu neprobleskuje
  - přivítání s mámou jde přeskočit
  - kameny na jedno až tři strčení podle velikosti, prázdné důlky zarostou
  - veverce stačí jedna voda, za 2 až 3 dny chce další a hodí žalud
  - pavučina na dvě říznutí, veverka pije čelem k hráči za korýtkem
- **Pryč:** dvě ze tří nádob vody, jedno ze tří říznutí a většina strčení do kamenů.

## 0.3.3 Level 4 dává smysl a druhé kuřátko si hráč najde sám

Obsah zadal zadavatel 2. 1. 2027 po hraní 0.3.2, rozhodnutí jsou v [decisions.md](decisions.md#verze-033-level-4-dává-smysl-a-druhé-kuřátko-si-hráč-najde-sám), zadání 079 až 082 ve [specs/](specs/).

- **Cíl pro hráče:** mámino pírko pomáhá hledat rodinu, druhé kuřátko si hráč sám vysvobodí a v medvědím lese má každá věc viditelnou příčinu.
- **Rozsah:**
  - mámino pírko se najde na louce a poblíž chybějící rodiny se chvěje a svítí
  - druhé kuřátko vězí v roští, vysvobodí ho tři odtažené větve a cestu k medvědovi ukáže ono
  - úl jde shodit vždycky, hvizd medvěda vzbudí jen zblízka
  - kládu odstrčí kuřátka samy, s vlkem naráz, a její praskání medvěda budí
  - medvědí les je ve dne světlý
- **Pryč:** pírko na trní, vlk, který sám odtáhne kládu, šero v medvědím lese a převádění her ze starších verzí, dokud je verze 0.x.
- **Co sledovat:** Jdou za pípáním a za pírkem? Projdou kolem medvěda potichu, nebo strkají hned? Zkusí píšťalku? Poznají, proč se medvěd vzbudil?

## 0.3.4 Drobné opravy po hraní

Obsah zadal zadavatel 2. 1. 2027 po hraní 0.3.3, rozhodnutí jsou v [decisions.md](decisions.md#verze-034).

- **Cíl pro hráče:** přechody a myška dítě nezdržují a u vody a v roští je co dělat.
- **Rozsah:**
  - přechody mezi mapami v celé šířce cesty
  - myška dá klíč hned po vysvobození, jít za ní je dobrovolné
  - ryby jde chytat hlavou, i pro hladového vlka
  - druhé kuřátko jde za hráčem do vody
  - v roští ve vlčím lese se dá spát
  - žížalky u kmenů vykouknou jen občas, za vodu je vlašský ořech
- **Pryč:** nutnost prutu k nakrmení vlka, čekání na klíč u hnízda a létání druhého kuřátka nad rybníkem.
- **Co sledovat:** Všimnou si rybky na malém tlačítku? Jdou za myškou, i když nemusí?

## 0.4.0 Kam doletím, tam smím

**Předběžný návrh, čeká na potvrzení zadavatele.** Nic na něm nestav. Zadavateli se 1. 1. 2027 líbil, potvrdí ho při plánování 0.4.0.
Plánovat se má, až děti 0.3.0 hrály aspoň dva dny.

| Věc | Co z ní má hráč | Poznámka |
|---|---|---|
| volné přechody mezi mapami | na další mapu se dostane pírky nebo pomalejší snadnou cestou, bez povinných úkolů | hlavní věc verze a největší (H606) |
| konec návratu na začátek levelu | po zranění se pokračuje poblíž | rozhodnuto v H604 |
| druhé bílé pírko, které hlídá medvěd | druhé mávnutí a výzvu | rozhodl zadavatel (H740), medvěd se kvůli tomu po závěru musí vrátit |
| další 3 až 4 bílá pírka, dvě těžká | delší let a výzva pro starší dítě | jen když děti v 0.3.0 létaly |
| houba, která vyhodí (N5) | skok do výšky bez pírek | malá věc |
| lucerna od domečku v křídle (N88) | větší a teplejší světlý kruh v noci | jen když děti v noci zůstávaly vzhůru |
| přeskakování scén | rychlejší nová hra | malá věc |
| lumpárna nebo póza kuřátka (N70) | kuřátko něco provede: hodí kamínkem, něco shodí, zatváří se jako by nic | doplnil zadavatel 1. 1. 2027 |

**Lumpárna.** Zadavateli v návrhu chybí nějaká lumpárna nebo póza. Ve hře zatím žádná není.

- K rozhodnutí při plánování: která, kdo ji spouští a co na ni odpoví svět.
- Doporučení AI: ať ji spouští **hráč** a něco na ni odpoví (kamínek se odrazí a cinkne, veverka uskočí, žába žbluňkne, z jabloně spadne jablko).
  Dítě ji pak zkouší na všem. Lumpárna, kterou kuřátko dělá samo, je jen na dívání a brzy se okouká.
- Nesmí nikomu ublížit, nic pokazit natrvalo ani stát srdíčko. Zvíře se nejvýš lekne nebo zamračí. Stačí jedna, dobře udělaná.

**Co do 0.4.0 nepatří (návrh AI):**

- světluška s vlastním příběhem, barevná pírka s jinou vlastností a střídání kuřátek podle toho, co které umí: patří k verzi se sourozenci
- spojení map do jedné krajiny: byla by to přestavba celé hry, volné přechody dají dětem skoro totéž

**Podle čeho se obsah upraví** (co děti v 0.3.0 dělaly druhý a třetí den):

| Co děti dělaly | Co to změní |
|---|---|
| létají a hledají pírka | návrh zůstane |
| nelétají | místo dalších pírek přijdou dřív legrační činnosti a hry s rodinou |
| jdou vždy nejdřív po duhové žížalce | energie se ubere ještě víc |
| v noci jdou hned spát | lucerna počká a noc se zkrátí |
| nehoní broučky nebo neumějí najít žížalku | jídlo se zjednoduší, než se přidá další |

## 0.5.0 Sourozenci

- **Hlavní cíl:** dát hledání smysl a odměnu.
- **Rozsah:**
  - tři sourozenci ve stávajících mapách, žádná nová mapa
  - každý se hledá jinak: po hlase, přeletem, proplížením kolem spícího zvířete, vysoko na stromě. Jeden je jen pro šikovné.
  - každý se nastěhuje domů a naučí jeden kousek, který otevře místo, kolem kterého už děti chodily
  - večer v hnízdě se ukáže, kdo dnes přibyl. Novinky se ukazují večer, ne ráno, aby nevzniklo „ještě jednu noc“.
  - sourozenci jsou kuřátka v jiné barvě s jedním vlastním hlasem nebo pohybem. Jména a hlasy dají děti.
- **Ověření:** děti pokračují v rozehrané hře. Jdou hledat bez pobídky? Vrátí se s novým kouskem na staré místo? Mluví o sourozencích jménem?
- **Hotovo, když:** obě děti najdou aspoň dva a aspoň jedno se samo vrátí na místo, kam předtím nedosáhlo.
- **Hlavní stopka plánu:** když po téhle verzi děti nechtějí hledat dál, nic se nepřidává a hra se uzavře jako malá.

## 0.6.0 Hry s rodinou

- **Hlavní cíl:** důvod pustit si hru i po konci.
- **Rozsah:**
  - tři hry u domečku na jednom společném základu, bez odměn
  - schovávaná se sourozenci (N60): pokaždé jinde, pro menší se křoví hýbe, pro větší jen šustí
  - závod se sourozencem, který je o kousek rychlejší než hráč minule (N21)
  - kapela na leknínech
  - pro legraci žalud do kamery a uprdnutí (N70) a pár věcí v domečku, které odpoví (N52)
- **Ověření:** týden nikdo nic nepřipomíná. Pustí si některé dítě hru jen kvůli hře? Kterou hraje víc než třikrát?
- **Hotovo, když:** aspoň jednu hru si aspoň jedno dítě pustí ve třech různých dnech.

## 0.7.0 Celá rodina

- **Hlavní cíl:** uzavřít hru jako celek a dát staršímu dítěti skutečnou výzvu.
- **Rozsah:**
  - táta jako poslední hledaný a krátký nový závěr s celou fotografií
  - dvě až tři těžké trasy a tři stupně medailí u letu a závodu
  - svezení na vlkovi jako rychlá cesta (N35)
  - hudba pro každou mapu, zadání je hotové z 0.2.0
- **Ověření:** vrací se starší k těžkým věcem víc večerů? Dohraje mladší celou hru?
- **Hotovo, když:** zadavatel hru ukáže cizímu rodiči bez omlouvání.

## Ve dvou na jednom zařízení

Druhý hráč vede druhé kuřátko v hrách z 0.6.0, na tabletu nebo u klávesnice. Staví se, až budou hry s rodinou bavit (H613).

## Jak se verze dělají

- Plán každé verze začíná jednou větou: co ověřujeme a co uvidíme u dětí, když to funguje.
- Další verze se plánuje, až děti tu minulou hrály aspoň dva dny. První den je baví cokoli nového, počítá se druhý a třetí.
- Závěrečná kontrola měří, jakou část času hráč hraje, a hru posuzuje očima šestiletého a jedenáctiletého dítěte.
- Hra se zkouší na telefonu, tabletu i notebooku (H614). Rychlost na telefonu zatím nikdo neměřil.
- Žádné sessions jen na úklid a žádná stavba do zásoby.

## Co s dosavadními náměty

**Nedělat:**

- nachlazení a čaj, déšť se spěchem domů, záchod a strach
- stahování obsahu a typy zvířátek v datech (Z10, N68)
- dvě řešení každého místa pro Juli a Maju (N33) a výběr, kdo jde na výpravu (N67)
- polička s obrysy chybějících pokladů (N30), vadnutí kytek
- srdíčko jako odměna za schovávanou, deset stupňů kouzel

**Odložit za 0.7.0:**

- denní režim, nálady a vzácné chvilky zvířat (N7 až N17, N56, N61, N71)
- počasí (N4)
- krtek s mapou, zmrazení, boty, mapa světa a zmrzlý kraj (N62 až N66, N69)
- zahrádka (N31) a oblékání (N32)
- pavouk, který kuřátko zamotá (N59)
- pošlapaná tráva a kytky (N37 až N41)
- verze pro Windows a ostrost obrázků

**Ze zadání odložených z 0.2.0** je záchrana druhého kuřátka od 0.3.3 ve hře. Použije se ještě hudba pro každou mapu, schovávaná a kapela na leknínech. Ostatní čeká, nebo se nedělá podle seznamů výš.

## Vyhodnocení po 0.7.0

Asi na konci ledna 2027 se rozhodne, jestli pokračovat, změnit směr, nebo skončit (S20).

- Každé dítě si o hru samo řekne aspoň ve třech různých dnech během dvou týdnů po poslední verzi.
- Mladší dohraje k mámě bez předání zařízení. Starší se vrací k těžkým věcem.
- Po dohrání si aspoň jedno dítě hru pustí znovu kvůli hrám nebo létání.
- Některé dítě ji samo ukáže kamarádovi nebo babičce.
- Zadavatel ji ukáže cizímu rodiči bez omlouvání a popíše jednou větou.
- Automatický průchod naměří, že se hraje aspoň polovinu času.

| Výsledek | Co dál |
|---|---|
| většina platí | pokračovat: další sourozenci a kouty, potom teprve cizí děti a vydání |
| děti dohrají rády, ale nevracejí se | dodělat jako malou hotovou hru a uzavřít |
| neříkají si o ni a zadavatel není spokojený | skončit. Hotové hodiny nejsou důvod pokračovat. |

## Největší rizika

1. Let na rovné louce z pohledu shora nebude bavit. Proto je první a má náhradní cestu přes legrační činnosti.
2. Verze 0.4.0 bude větší, než se čeká: celá hra i její kontroly počítají s jednou cestou.
3. Dvě děti jsou málo a nejsou nestranné.
4. Hra pro šest i dvanáct let bude průměrná pro oba. Hlídá to zásada 5.
5. Nové nápady. Hlídá to zásada 6.
6. Po pěti verzích bude hra asi na hodinu napoprvé, ne na dvě až tři. Na verdikt to stačí, na hotovou hru ne.
