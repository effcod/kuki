# Rozhodnutí

Stavy: **Rozhodnuto** (řekl zadavatel) · **Návrh** (navrhla AI, čeká na potvrzení) · **Otevřené** (chybí odpověď nebo fakta).
Číslo se nikdy nemění. Zrušené rozhodnutí se nemaže, jen se označí a odkáže na nové.

## Kde jsme

| Fáze | Stav |
|---|---|
| 1. Otázky | hotovo, zbývají otevřené body a návrhy ke kontrole níž |
| 2. Pokusy na zahození v `temp/` | hotovo, 3D postavy jsou z TripoSG (T5, T15) |
| 3. Proof of concept úrovně 1 na čisté architektuře | hotovo |
| 4. Verze 1 (levely 1 až 4, H105 a H106) | všechny čtyři levely jsou ve hře celé i se závěrem, levely 3 a 4 čekají na vyzkoušení ([level-3.md](level-3.md), [level-4.md](level-4.md)). Pokrok se ukládá (T29). Na GitHubu vychází zkušební vydání pro Linux a Android (T22), první dojmy z telefonu opravila 0.1.1 (T26), připomínky zadavatele z 30. 12. 2026 řeší 0.1.2 |

## Hra

| # | Stav | Rozhodnutí |
|---|---|---|
| H1 | Rozhodnuto | Hráči mají 8–14 let. **Upřesnilo H98:** spíš do 12. |
| H2 | Rozhodnuto | Hraje se bez čtení: ikony, zvuky, krátké hlasy. |
| H3 | Rozhodnuto | Prohrát se dá, pokračuje se od posledního uloženého místa. |
| H4 | Rozhodnuto | Několik menších oblastí, které se otevírají úkolem nebo zlepšením kuřátka. |
| H5 | Rozhodnuto | Celá hra má několik hodin, verze 1 se dá projít za 15 minut. |
| H6 | Rozhodnuto | Na začátku se vybírá jedno ze dvou kuřátek: červené (chytré), nebo duhové (kouzlí). |
| H7 | Rozhodnuto | Cílem je najít celou rodinu z fotografie v domečku. |
| H8 | Rozhodnuto | Hezká grafika je zásadní, z kuratka nemusí zůstat nic. |
| H9 | Rozhodnuto | Verze 1: líhnutí, domeček, louka, strom s veverkou, žížalky, voda, záchod. Bez medvěda a bez druhého kuřátka. |
| H10 | Rozhodnuto | Druhé kuřátko je to nevybrané. Připojí se ve verzi 2 nebo 3 a hráč mezi nimi přepíná. |
| H11 | Rozhodnuto | Energie má ukazatel. Kdo nedojde na noc domů, usne venku a ráno má polovinu energie. Další noci venku upřesňuje H41. |
| H12 | Rozhodnuto | Medvěd je až ve verzi 4. Bez spojence vlka kuřátka sežere: trochu drsně, bez zbytečné krve. |
| H13 | Rozhodnuto | Sleduje se energie, zdraví, odvaha a síla (rychlost). Červené má navíc chytrost, duhové kouzlení. |
| H14 | Rozhodnuto | Zanedbaný záchod: kuřátko se rozzlobí, dojde si samo a neposlechne pokaždé. Pomáhá jídlo, pití, odpočinek a pohlazení. |
| H15 | Rozhodnuto | Bez odvahy se daleko od domečku bojí, zpomalí a pak uteče domů. Pohlazení schovávání zkrátí. |
| H16 | Rozhodnuto | Veverka radí celou hru: ukáže cestu nebo hodí oříšek k něčemu zajímavému. |
| H17 | Rozhodnuto | Vlk s nohou v pasti je ve verzi 3. |
| H18 | Otevřené | Mají se vlastnosti zhoršit, když se týden nehraje? Zadavatel odložil. |
| H19 | Rozhodnuto | Zdraví ve verzi 1 není, stačí energie. Pravidla se určí až s vlkem a medvědem. **Určilo H73.** |
| H20 | Rozhodnuto | Hra se ukládá sama po spánku a při dosažení milníku v příběhu. Milník není místo na mapě. **Doplnilo H342 a H343.** |
| H22 | Rozhodnuto | Neukládá se každá drobnost. Milníky jsou od sebe zhruba 15 minut herního postupu, aby smrt něco stála. **Upřesnilo H342 a H343:** hra se ukládá častěji, na začátku každého levelu a s každou důležitou věcí. |
| H23 | Rozhodnuto | Ukládá jen spánek v domečku, ne usnutí venku. Jinak by šlo uložit kdekoli a H22 by neplatilo. **Doplnilo H342:** ukládá i příchod do levelu. |
| H21 | Rozhodnuto | Verze 1 končí tím, že šťastná veverka poradí cestu ven. Kuřátko si pak vyšlape cestičku vysokou trávou. Dřív ho to nenapadne a projít nejde. |
| H24 | Rozhodnuto | Kuřátko je na začátku bez brýlí a bez batohu. Brýle a batoh budou samostatné věci, které půjdou nasadit později. |
| H25 | Rozhodnuto | Vzhled červeného kuřátka: bez brýlí a batohu, světle hnědý šátek, dvě pírka na hlavě přecházejí z červené přes oranžovou do žluté (varianta 1, předloha `kuratka/uploaded/red_clean.png`). |
| H26 | Rozhodnuto | Kuřátka mají být na louce menší a domeček větší. Kuřátko je o 30 % menší (1,5 m místo 2,15), domeček o 48 % větší (8 m místo 5,4). Velikosti čekají na schválení ve hře. |
| H27 | Rozhodnuto | Do domečku se dá vejít po rampě. Uvnitř se zmáčkne spaní, kuřátko usne a probudí se další den. Spát jde kdykoli, nejen za šera. |
| H28 | Rozhodnuto | První úkol: veverka má žízeň. Kuřátko nosí vodu v zobáčku z rybníka do korýtka, po třetí je plné. Teprve potom přijdou oříšky. |
| H29 | Rozhodnuto | Kuřátko umí skákat a z rozběhu popoletět už ve verzi 1. Obojí se tréninkem zlepšuje: vyšší skok, kratší rozběh, delší let. |
| H30 | Rozhodnuto | Tlačítko dole se mění podle místa: hrabání na hlíně, voda u rybníka, spaní v domečku. |
| H31 | Rozhodnuto | Hra začíná výběrem kuřátka přes celou obrazovku. Co není hotové, je vidět, ale nejde zvolit. |
| H32 | Rozhodnuto | Na pozadí hraje jemná melodická hudba, při ohrožení se změní. |
| H33 | Rozhodnuto | Lektvary na sílu, rychlost a podobně přijdou později. Musí být poznat na pohybu, každá postava proto má vlastní tempo. |
| H34 | Rozhodnuto | Chůze a námaha ubírají energii. Pod 50 % se nad kuřátkem na 5 s ukáže žížalka, pod 30 % na 5 s bliká po vteřině, pod 10 % kuřátko píská a žížalka zmizí, až když se nají nebo usne. Při 0 % usne. **Upřesnilo H224:** Juli hlad připomene až pod 30 %. |
| H35 | Rozhodnuto | Plné korýtko: veverka se z něj každý den napije, voda už nemizí. |
| H36 | Rozhodnuto | Oříšky padají rozházeně kolem stromu, ne na hromádku. |
| H37 | Rozhodnuto | Červené kuřátko se jmenuje Juli, duhové Maja. Úvodní obrazovka má název Kuki a jména pod kuřátky. **Doplnilo H147:** hráč je může přejmenovat. |
| H38 | Rozhodnuto | Esc (na telefonu tlačítko zpět) vrátí na úvodní obrazovku. Rozehraný den počká, dokud se hra nezavře. **Doplnilo H102:** na úvodní obrazovce Esc zavře aplikaci. |
| H39 | Rozhodnuto | Pod středním kamenem je ukrytý nástroj na posekání trávy, tím se kuřátko dostane do dalšího levelu. AI vybrala srp. Nahrazuje kompas a hůlku pod kamenem a upřesňuje H21. **Místo změnilo H45:** srp je v pařezu, pod kamenem je dřívko. |
| H40 | Rozhodnuto | Žížalka přidá nejvýš 33 % energie. V jednom záhonu jsou za den jedna nebo dvě. |
| H41 | Rozhodnuto | Kdo celý den nejedl, probudí se s 30 % energie. První noc venku znamená ráno 50 %, každá další za sebou 30 %. |
| H42 | Rozhodnuto | Do vody se nedá vejít, ale dá se do ní spadnout z letu nebo skoku. U břehu je po kotníky, uprostřed do půlky těla. |
| H43 | Rozhodnuto | Do domečku i ven dojde kuřátko samo, stačí být blízko a zamířit tam. |
| H44 | Rozhodnuto | Veverka s plným korýtkem už nikdy nemá nad hlavou ikonu vody. |
| H45 | Rozhodnuto | Oříšky zastaví dřívko, viz zadání [005](specs/005-squirrel-stick.md). Dřívko je pod středním kamenem a kousek vykukuje. Kuřátko ho v zobáčku donese ke stromu, veverka si ho vezme a dá před dutinu. Pařez je napevno blíž u stromu a je to veverčina tajná skrýš: vděčná veverka na něj zaťuká, víko odskočí a kuřátko si vytáhne srp. |
| H46 | Rozhodnuto | Při cestě do domečku se kuřátko zastaví před hnízdem, i když hráč směr pořád drží. Upřesňuje H43. |
| H47 | Rozhodnuto | Když má kuřátko srp, veverka ukáže na konec cesty k vysoké trávě, tam se do levelu 2 proseká. Nahrazuje záhon s pokladem, na který ukazovala dřív. |
| H49 | Rozhodnuto | Level 2 má mapu asi 1,5× širší než louka. Kuřátko je v něm pořád samo, duhové najde až v levelu 3. Upřesňuje H10. |
| H50 | Rozhodnuto | V levelu 2 je myška chycená v pavučině. Kuřátko ji vysvobodí srpem a srp pak zmizí. **Změnilo H72:** srp nezmizí hned. |
| H51 | Rozhodnuto | Pavouk není zlý, je středně velký. Když nemá co dělat, spí u pavučiny. Do vysvobození myšky je schovaný. 20 až 60 vteřin po vysvobození myšky přijde a pavučinu si opraví. Nahrazuje navrženého jestřába. |
| H52 | Rozhodnuto | Hnízdo na noc je jen jedno, schované v levelu 2. Ukáže ho vděčná myška. |
| H53 | Rozhodnuto | V levelu 2 zpočátku není jídlo, objeví se až později za úkol. |
| H54 | Rozhodnuto | Žabí písnička a stezka po leknínech je přechod mezi levelem 2 a 3. Kdo hodně trénoval let, může vodu přeletět. |
| H55 | Rozhodnuto | V rodině je 5 kuřátek, slepice a kohout. Na dnešní fotografii v domečku je kuřátek 7, obrázek se musí opravit. |
| H56 | Rozhodnuto | Ve hnízdě se dá spát a ukládat, ale jen kdo se ten den najedl, vstane s plnou energií (H41). Kuřátko tak jí doma a spí tady. Upřesňuje H23. |
| H57 | Rozhodnuto | Trávu na konci louky kuřátko poseká třemi seknutími. Zůstane posekaná, i když později přijde o srp. |
| H48 | Návrh | Nový ocásek Juli: krátký vějíř osmi zakulacených červených pírek uprostřed zadečku, při chůzi jen lehce pruží. Pírka jsou výjimka z T2, tvar z TripoSG byl křivý a roztřepený. Čeká na schválení ve hře. |
| H49 | Návrh | Juli má na cípu šátku znak: žlutou hlavičku kuřátka s chocholkou. Potisk chtěl zadavatel, podobu vybrala AI. Čeká na schválení ve hře. |
| H58 | Rozhodnuto | Maja (duhové kuřátko) na začátku nemá žádné vybavení, jen šátek se stejným znakem jako Juli, ale v jiné barvě. |
| H59 | Rozhodnuto | Vzhled 3D Maji: stejné tělo jako Juli, duhové peří podle `kure.png`, řasy, červené obočí a chocholka, kudrnatý fialový ocásek, modrý šátek. |
| H63 | Rozhodnuto | Od začátku si hráč vybere Juli nebo Maju. Maja zatím umí totéž co Juli, kouzlení přijde později. |
| H64 | Rozhodnuto | Každé kuřátko má vlastní uloženou hru, výběr druhého nic nepřepíše. Až se kuřátka potkají (H10), bude potřeba určit, jak se hry spojí. |
| H60 | Rozhodnuto | Myška chce jen pomoc. Za vysvobození dá kuřátku kus železa, kterým v levelu 3 pomůže vlkovi z pasti. **Změnilo H65:** místo železa dá klíč. |
| H61 | Rozhodnuto | Železo jako ulomená čepel srpu ve hře nebude, nahrazuje ho klíč (H65). |
| H62 | Rozhodnuto | Kdo jezero v levelu 2 přeletí, jde rovnou do dalšího levelu. Kdo do něj spadne, toho proud vrátí na břeh, ze kterého přišel. Upřesňuje H54. |
| H65 | Rozhodnuto | Myška dá kuřátku místo železa klíč. Klíčem se v levelu 3 otevře vlkova past. Nahrazuje železo z H60. |
| H66 | Rozhodnuto | V levelu 3 jsou dvě nové postavy: nevybrané kuřátko (H10) a vlk chycený v pasti. |
| H67 | Rozhodnuto | Vlk se uklidní, až dostane rybu. Kdo se k němu přiblíží bez jídla, toho kousne a ubude život. Potom jde past otevřít klíčem. |
| H68 | Rozhodnuto | Rybu kuřátko chytí ve vodě na prut, který si předtím vyrobí ze dřívka uříznutého srpem z keře. Dřívko z levelu 1 dostane veverka, proto je potřeba nové. |
| H69 | Rozhodnuto | Vysvobozený vlk se přestěhuje k domečku v levelu 1, má tam pelíšek a spí v něm. |
| H70 | Rozhodnuto | Od vlka dostane kuřátko píšťalku, je to ikona. Po klepnutí se ozve pískot a vlk do 5 vteřin přiběhne z okraje obrazovky, ať je kuřátko kdekoli. |
| H71 | Rozhodnuto | V levelu 4 je medvěd, který chce kuřátko sežrat. Pomůže přivolaný vlk. Upřesňuje H12. |
| H72 | Rozhodnuto | Srp se zlomí, až je myška volná a dřívko z keře uříznuté, v jakémkoli pořadí. Kdo jezero přeletí bez vysvobození myšky, se tak nezasekne. Mění H50. |
| H73 | Rozhodnuto | Kuřátko má 3 srdíčka, kousnutí ubere jedno. Když přijde o všechna, probudí se v domečku v levelu 1 a ztratí jen postup s vlkem v levelu 3, ostatní mu zůstane. Trocha krve být může, má to být trochu drastické, ale ne moc. Určuje H19, pro vlka mění H3. **Upřesnilo H245:** po ztrátě všech srdíček začíná level, ve kterém k tomu došlo, od začátku, ne ráno v domečku. |
| H74 | Rozhodnuto | Za co kuřátko získá srdíčko navíc? Zadavatel tuší, že za nějaký úkol nebo pomoc. **Určilo H107:** za záchranu mámy v levelu 4. |
| H75 | Rozhodnuto | Druhé kuřátko se v levelu 3 schovává poblízku, protože se vlka bojí. Po vysvobození vlka vyběhne a chodí s námi. Přepínání mezi kuřátky (H10) je samostatný další krok. |
| H76 | Rozhodnuto | Nejdřív se udělá žabí písnička s lekníny (H54), potom level 3. Lekníny pak zůstanou a jde po nich chodit tam i zpět. |
| H77 | Rozhodnuto | Ryba se brání: kuřátko nahodí prut a hráč třikrát za sebou klepne ve chvíli, kdy se splávek potopí. Když to nevyjde, zkusí to hned znovu bez trestu. **Změnilo H132:** stačí třikrát celkem. |
| H78 | Rozhodnuto | Spánek srdíčka nedoplní. Vrátí se jen tomu, kdo přijde o všechna (H73), nebo později za úkol či pomoc (H74). |
| H79 | Rozhodnuto | Příběh a mapa levelu 3 podle [level-3.md](level-3.md) jsou schválené. |
| H80 | Rozhodnuto | Po ztrátě všech srdíček kuřátko přijde o prut, nové dřívko leží u keře. Upřesňuje H73. **Nahradilo H246:** keř je zase celý a prut si kuřátko uřízne znovu. |
| H81 | Rozhodnuto | Po vysvobození vlka se hra hned uloží, je to milník. Upřesňuje H20 a H23. |
| H82 | Rozhodnuto | Druhé kuřátko se přidá jen do hry, ve které ho hráč našel. Jeho vlastní uložená hra se nezmění. Upřesňuje H64. |
| H83 | Rozhodnuto | Přivolaný vlk zůstane asi 20 vteřin a odběhne domů. Přivolat ho jde znovu. |
| H84 | Rozhodnuto | V levelu 3 je u příchodu jeden záhon se žížalkami. Na konci je tmavý les s medvědími stopami, zatím neprůchozí. |
| H85 | Rozhodnuto | Myška měla klíč schovaný ve hnízdě, které kuřátku ukáže. |
| H86 | Rozhodnuto | Úvodní animace při prvním spuštění: velké vajíčko v domečku postupně praská, vykoukne hlavička s kouskem skořápky a pak kuřátko vyleze celé. Rozhlíží se, chodí po pokoji, nikdo tam není a ven si netroufne. Je smutné (stačí ikona nad hlavou), hodně smutně píská, usne a po probuzení začíná hra. Podrobnosti a návrhy jsou v zadání [009](specs/009-hatching.md). |
| H87 | Rozhodnuto | Kuřátko se líhne za soumraku, venku fouká vítr a houká sova. Proto se večer bojí ven a ráno si troufne. |
| H88 | Rozhodnuto | Hráč v úvodu pomáhá: ťukáním rozbíjí skořápku a pohlazením utěší plačící kuřátko. Když nedělá nic, úvod se dohraje sám. |
| H89 | Rozhodnuto | Večer jsou na fotografii v domečku slepice, kohout, 4 kuřátka a jedno vajíčko. Ráno jsou tam všechna kuřátka a vajíčko nikde. Kdo obraz překreslil, je záhada, kterou příběh zatím nevysvětluje. Upřesňuje H55. |
| H90 | Rozhodnuto | Tři malá vajíčka v hnízdě zmizí, v úvodu je tam jen jedno velké. |
| H91 | Rozhodnuto | Posekaný průchod mezi levelem 1 a 2 zůstane z obou stran volný a cestička jím vede dál, nekončí v trávě. Upřesňuje H57. |
| H92 | Návrh | Pět kuřátek na fotografii: červené (Juli), duhové (Maja), modré, bílé a žluté. Hnědé a černé zmizelo. Vybrala AI, čeká na schválení ve hře. |
| H93 | Rozhodnuto | Animace líhnutí se líbí, ale vajíčko je na domeček moc velké. Zadavatel nechal na výběr menší vajíčko, nebo větší domeček. AI vybrala menší vajíčko, domeček zůstane. Mění velikost v zadání [009](specs/009-hatching.md). |
| H94 | Návrh | Vajíčko v úvodu je vysoké 1,05 m místo 1,62 m. Kuřátko se vylíhne malé (asi 60 % běžné velikosti) a první noc ve spánku plynule doroste. Navrhla AI, čeká na schválení ve hře. **Upřesnilo H140:** velikost je od vykouknutí po usnutí stejná. |
| H95 | Rozhodnuto | Nadpis na úvodní obrazovce má být zajímavější než obyčejný nápis. Podobu (barevná baculatá písmena, vajíčko místo tečky nad i) navrhla AI a zadavatel ji schválil, viz [012](specs/012-title-screen.md). |
| H96 | Rozhodnuto | Úvodní obrazovkou občas proletí motýlek a zmizí. |
| H97 | Rozhodnuto | Srdíčka pod kuřátky na úvodní obrazovce jsou pryč, nic neznamenala. Kuřátko, které vybere mezerník, pozná hráč podle většího jména, které tepe. |
| H98 | Rozhodnuto | Je to malá hra pro děti do 14 let, spíš do 12. Upřesňuje H1. |
| H99 | Rozhodnuto | Hlavní příběh zůstává a kolem něj má být spousta zábavy a větší svoboda. Zábava ani zlobení nesmí hlavní děj úplně překazit. Náměty pro verzi 2 a 3 jsou v [ideas.md](ideas.md) a teprve se proberou. |
| H100 | Rozhodnuto | Teď se nic nevydává. 0.0.1 je jen konec vývojářského dne, na Google Play nic nejde. **Nahradilo T22:** 0.1.0 vychází na GitHubu, na Google Play dál nic nejde. |
| H101 | Rozhodnuto | Myšku je slyšet už od vchodu do levelu 2, jak chce zadání [007](specs/007-mouse-in-the-web.md): kuřátko přijde, myška píská, má „!“ a kuřátko se otočí. |
| H102 | Rozhodnuto | Esc na úvodní obrazovce zavře aplikaci. Doplňuje H38. **Upřesnilo H374.** |
| H103 | Rozhodnuto | Za šera chodí kuřátko o 20 % pomaleji, je to tak správně. |
| H104 | Rozhodnuto | Pohlazení dostane jinou ikonu než srdíčko, protože srdíčka budou životy (H73). Podobu vybere zadavatel z připravených variant. **Vybral:** ruka na hlavičce spokojeného kuřátka. |
| H105 | Rozhodnuto | Verze 1.0 bude mít nejvýš ještě jeden další level. Po něm se ladí hratelnost a hra oficiálně vyjde na Google Play. Pokračování příběhu bude ve verzi 2.0. |
| H106 | Rozhodnuto | Poslední level verze 1.0 je level 4 s medvědem podle [level-4.md](level-4.md): kuřátka v něm najdou mámu. Na verzi 2.0 zbude táta a tři kuřátka. Level 3 se dodělá před ním. |
| H107 | Rozhodnuto | Medvěd je jediný opravdový protivník. Když kuřátko přijde o všechna srdíčka, setmí se a zůstane pár pírek, sežrání se neukáže a pokračuje se na kraji lesa. Za záchranu mámy je čtvrté srdíčko. Upřesňuje H12 a H73, odpovídá na H74. **Upřesnilo H245:** začíná se od začátku levelu, takže i bez pírka. |
| H108 | Rozhodnuto | Level 4 končí hezkou animací, která verzi 1.0 uzavře: nalezená rodina se vyfotí a fotka se pověsí v domečku vedle fotografie celé rodiny. Průběh v [level-4.md](level-4.md) navrhla AI, schválí se podle ukázky. |
| H109 | Rozhodnuto | První cíl na Google Play je interní test. Zkoušení na telefonu začne až po dokončení levelu 4. Postup, fakta a seznam úkolů jsou v [release-google-play.md](release-google-play.md). |
| H110 | Rozhodnuto | Záchod a strach z dálky (H14, H15) nebudou ve verzi 1.0, přesunou se do 2.0. Mění H9. |
| H111 | Rozhodnuto | Jídlo v levelu 2 bude v dutém kmeni dole uprostřed: kuřátko z něj vyžene ucpané listí a pod ním budou žížalky. Udělá se jako malá část před levelem 4. Upřesňuje H53. |
| H112 | Návrh | Srdíčka jsou vidět až od prvního příchodu do lesa v levelu 3. Dřív by nic neznamenala, jako u H97. (rozhodla AI, čeká na kontrolu) **Upřesnilo H247:** Juli je vidí už od levelu 2. |
| H113 | Návrh | Radost v bublinách neukazuje srdíčko, ale usměvavá tvář kuřátka. Srdíčko znamená jen život (H73, H104). (rozhodla AI, čeká na kontrolu) |
| H114 | Návrh | Vlk vrčí do 3,4 m a kouše do 1,8 m, po cestě se kolem něj dá projít bezpečně. Po ztrátě všech srdíček začíná další ráno a kuřátko je odpočaté. (rozhodla AI, čeká na kontrolu) **Upřesnilo H225:** platí pro Maju, na Juli vlk vrčí a kouše z větší dálky. **Upřesnilo H245:** další ráno platí dál, kuřátko ale stojí u vchodu do levelu 3. |
| H115 | Návrh | Při chytání ryby má hráč na klepnutí 0,9 vteřiny, po dvou zmeškaných záběrech 1,3 a po čtyřech 1,8 vteřiny. (rozhodla AI, čeká na kontrolu) **Upřesnilo H226:** platí pro Maju, Juli má času méně. |
| H116 | Návrh | Druhé kuřátko, které s námi chodí, nejí, neunaví se a nejde mu ublížit. Medvěd i vlk si všímají jen toho, za které se hraje. (rozhodla AI, čeká na kontrolu) |
| H117 | Návrh | Píšťalka je tlačítko vedle pohlazení, na klávesnici P. Dvacet vteřin (H83) se počítá od chvíle, kdy vlk doběhne. (rozhodla AI, čeká na kontrolu) |
| H118 | Návrh | Listí v dutém kmeni jde vyhnat, až když je volná myška, ať platí tabulka jídla v [level-2.md](level-2.md). Upřesňuje H111. (rozhodla AI, čeká na kontrolu) |
| H119 | Návrh | U spícího medvěda se kuřátko plíží samo, hráč jen musí včas zastavit. Rozběhnutý medvěd je o něco pomalejší než kuřátko a křoví nebo kraj lesa ho setřese. Čísla obtížnosti jsou v datech. (rozhodla AI, čeká na kontrolu) **Upřesnilo H227:** co se liší podle kuřátka, je v datech kuřátka. |
| H120 | Návrh | Výskoky pod úlem se počítají, jen když je medvěd vzhůru. Dokud spí, úl se jen zahoupe. (rozhodla AI, čeká na kontrolu) |
| H121 | Návrh | Závěrečná animace začne hned po přivítání s mámou, rodinu domů přenese zatmění. Kdo hru vypne uprostřed, uvidí ji příště znovu. (rozhodla AI, čeká na kontrolu) |
| H122 | Návrh | Po závěru máma zůstane u domečku, druhé kuřátko chodí dál s hráčem a vlk spí v pelíšku. (rozhodla AI, čeká na kontrolu) |
| H123 | Návrh | Mámu ve hře tvoří postava složená z rodinné fotografie, je vysoká asi 1,9 m. Na fotografii je vyšší, ale do stromu a domečku by se nevešla. (rozhodla AI, čeká na kontrolu) |
| H124 | Návrh | Prut zmizí ve chvíli, kdy kuřátko hodí vlkovi rybu. Víc ho ve hře nepotřebuje. (rozhodla AI, čeká na kontrolu) |
| H125 | Návrh | Druhé kuřátko se přidá hned po otevření pasti, i když si hráč přivítání neprohlédne. (rozhodla AI, čeká na kontrolu) |
| H126 | Návrh | Nezdar při chytání ryby je jen zmeškaný záběr, klepnutí moc brzy se nepočítá (H132). Prvních pár pokusů je těžších, potom je na klepnutí víc času. (rozhodla AI, čeká na kontrolu) |
| H127 | Návrh | Listí zahrabané v kmeni jen zčásti se neukládá, po načtení hry se rozhrabuje od začátku. (rozhodla AI, čeká na kontrolu) |
| H128 | Návrh | V medvědím lese je šest křovin na schování. (rozhodla AI, čeká na kontrolu) |
| H129 | Návrh | Vlk leží 0,3 m od původně navrženého místa, aby nevrčel na toho, kdo jde po cestě. Kousnutí odhodí kuřátko 2,8 m od vlka, aby byl let vidět. (rozhodla AI, čeká na kontrolu) |
| H130 | Návrh | 3D model mámy je postavený znovu podle rodinné fotografie a měr vypočítaného tvaru. Samotný vypočítaný tvar měl stočenou hlavu a přirostlá křídla. (rozhodla AI, čeká na kontrolu) |
| H131 | Návrh | Vlk má pro vrčení a medvěd pro řev zvláštní kreslenou tvář se zuby. Krev ani sliny na nich nejsou. (rozhodla AI, čeká na kontrolu) |
| H132 | Rozhodnuto | Ryba je chycená po třech klepnutích při záběru celkem, ne za sebou. Klepnutí jindy ani zmeškaný záběr nic neubere, takže ji chytí i ten, kdo jen mačká dokola. Při čekání není tlačítko vidět, objeví se se záběrem. Postup ukazují tři rybky nad kuřátkem, za každý zásah se jedna vybarví. (2026-12-30) Mění H77. **Upřesnilo H310:** nic jiného nad kuřátkem při chytání není. |
| H133 | Rozhodnuto | Záběr na líhnoucí se vajíčko je o něco dál, aby vajíčko nevypadalo obří. (zadavatel 30. 12. 2026) |
| H134 | Rozhodnuto | Na první leknín stačí dojít, skákat se na něj nemusí. (zadavatel 30. 12. 2026) **Upřesnilo H221:** platí pro Maju, Juli musí skočit. |
| H135 | Rozhodnuto | Žabí nápověda se vždy dohraje celá, i když kuřátko skáče dřív. (zadavatel 30. 12. 2026) |
| H136 | Rozhodnuto | Po probuzení v domečku se spánek nabídne, až když kuřátko jednou vyjde ven, aby dítě omylem nepřeskočilo celý den. (zadavatel 30. 12. 2026) |
| H137 | Rozhodnuto | Hráč pomáhá kuřátku z vajíčka, musí ťuknout aspoň třikrát. (zadavatel 30. 12. 2026) |
| H138 | Návrh | Každé ťuknutí přidá prasklinu, zakývá vajíčkem a křupne. Ťuknout jde kamkoli, i klávesou činnosti nebo skoku. Že se má ťukat, ukazuje ťukající ukazováček u vajíčka. Když nikdo neťuká, praskne vajíčko po 12 vteřinách samo, aby hra nezůstala stát. **Doplnilo H250:** kuřátko má pak ráno hlad. (rozhodla AI, čeká na kontrolu) |
| H139 | Rozhodnuto | Při líhnutí nesmí být kuřátko jednou velké a jednou malé. (zadavatel 30. 12. 2026) |
| H140 | Návrh | Od vykouknutí do usnutí má kuřátko pořád 60 % běžné velikosti a kamera jen přejíždí po pokoji. V noci plynule doroste a kamera o stejný díl couvne, takže je na obrazovce pořád stejně velké a ráno necukne. Mění H94. (rozhodla AI, čeká na kontrolu) |
| H141 | Rozhodnuto | Dřívko nesmí kuřátku procházet tváří. (zadavatel 30. 12. 2026) Leží napříč v zobáčku před tváří, stejně tak ryba; kapka visí pod zobáčkem. |
| H145 | Rozhodnuto | Kuřátko se na úvodní obrazovce při vybrání zatřepe nebo zaraduje. (zadavatel 30. 12. 2026) |
| H146 | Rozhodnuto | Zvířátka mají jména. Vlk se jmenuje Tara, je to tedy vlčice. (zadavatel 30. 12. 2026) |
| H147 | Rozhodnuto | Kuřátko jde na úvodní obrazovce přejmenovat, jméno má 1 až 12 znaků. Doplňuje H37, Juli a Maja jsou jména na začátku. (zadavatel 30. 12. 2026) **Doplnilo H347:** jméno se uloží hned. |
| H148 | Návrh | Ostatní zvířátka: veverka Zrzka, myška Tinka, pavouk Vilda, žába Kuňka, medvěd Bručoun, máma a táta zůstávají máma a táta. Jméno se ukáže jen jednou, na 3,5 vteřiny, když kuřátko ke zvířeti poprvé přijde na 4 metry. Hra se dál hraje bez čtení (H2), jmenovka je jen navíc. Upřesňuje H146. (rozhodla AI, čeká na kontrolu) |
| H149 | Návrh | Vybrané kuřátko se otřepe, poskočí a pípne, druhé na něj mávne, do vteřiny se setmí a začne hra. Platí první výběr. Přejmenuje se klepnutím na jméno s malou tužkou, prázdné jméno vrátí původní. Dokud je vypnuté ukládání (T19), jméno vydrží do zavření hry, potom se bude ukládat s hrou kuřátka. Nikam se neposílá. Upřesňuje H145 a H147. (rozhodla AI, čeká na kontrolu) **Jméno upřesnilo H347,** výběr H341: kdo ještě nemá rozehranou hru, vybere si nejdřív náročnost. |
| H150 | Návrh | Hra se uloží hned po otevření pasti i po předání píšťalky. Kdo ji vypne mezi tím, má po načtení píšťalku rovnou. Upřesňuje H81. (rozhodla AI, čeká na kontrolu) |
| H151 | Návrh | Nové tlačítko s píšťalkou pulzuje, dokud ho hráč poprvé nezmáčkne. Po zapískání má kuřátko nad hlavou notu, aby bylo i bez zvuku vidět, že to platí. (rozhodla AI, čeká na kontrolu) |
| H152 | Návrh | Přivolaný vlk kuřátku nepřekáží v cestě, chodí s ním a přejde s ním i na jinou mapu. Do domečku nevleze, počká přede dveřmi, a ke kuřátku na leknínu se dobrodí. (rozhodla AI, čeká na kontrolu) |
| H153 | Návrh | Máma je vysoká asi 2,4 m, ne 1,9 m jako v H123. Jinak by pod křídla dnešní kuřátka (1,4 m) nepřikryla. (rozhodla AI, čeká na kontrolu) |
| H154 | Návrh | Pelíšek stojí před domečkem vlevo od cesty, od dveří je vidět celý. Projít skrz něj nejde, obejít ano. Kdo jde po cestě, vlka nebudí. (rozhodla AI, čeká na kontrolu) |
| H155 | Návrh | Vlk se na kuřátko podívá jednou, asi na 3 vteřiny, a spí dál, i když u něj kuřátko zůstane. Znovu se podívá, až když kuřátko odejde dál než 3,5 m a vrátí se. Spící kuřátko ho nebudí. (rozhodla AI, čeká na kontrolu) |
| H156 | Návrh | Na louce vlk vyběhne z pelíšku i z větší dálky než 12 m, když je pelíšek vidět. Jinak by hráči zmizel před očima. Z pelíšku i do něj přeskočí jeho okraj. (rozhodla AI, čeká na kontrolu) |
| H157 | Návrh | Kdo dostane píšťalku až na louce, tomu se pelíšek objeví, až když se tam nedívá. (rozhodla AI, čeká na kontrolu) |
| H160 | Návrh | Cesta za medvědem se otevře, až když vlk kuřátku předá píšťalku, ne hned po otevření pasti. Tmavé smrky v průchodu zmizí najednou. (rozhodla AI, čeká na kontrolu) |
| H161 | Návrh | Spící medvěd má nad hlavou měsíček a chrápání je slyšet do 14 m, takže o něm hráč ví dřív, než k němu dojde. (rozhodla AI, čeká na kontrolu) |
| H162 | Návrh | Medvědí les je ve dne trochu ztlumený do modrozelena. Noc je stejně tmavá jako na ostatních mapách. (rozhodla AI, čeká na kontrolu) |
| H163 | Návrh | Otevřené oko ukazuje i bublina s okem nad medvědovou hlavou. Dítě tak pozná, že má stát, i na malé obrazovce a bez zvuku. (rozhodla AI, čeká na kontrolu) |
| H164 | Návrh | Při otevřeném oku se počítá jen pohyb do 7 m od medvěda, dohromady 0,35 vteřiny na jedno otevření. Kdo stojí dál, může chodit. Skok na místě oko jen otevře, medvěd vstane, až když se kuřátko potom dál hýbe. (rozhodla AI, čeká na kontrolu) **Upřesnilo H227:** Maja má 0,5 a Juli 0,3 vteřiny. |
| H165 | Návrh | Při plížení se kuřátko nerozběhne k letu, skočit může. (rozhodla AI, čeká na kontrolu) |
| H166 | Návrh | V křoví je kuřátko schované, když se ho z kterékoli strany skoro dotkne (do půl metru). Kraj lesa je 2,5 m kolem příchodu. (rozhodla AI, čeká na kontrolu) |
| H167 | Návrh | Když medvěd kuřátko ztratí nebo honičku vzdá, má nad hlavou měsíček, kuřátka si nevšímá a jde spát. Kuřátko má radost a z křoví spadne pár lístků. Znovu se probudí, až když bude zase spát. (rozhodla AI, čeká na kontrolu) |
| H168 | Návrh | Medvěd běží 85 % rychlosti, jakou kuřátko zrovna zvládne, takže rovný útěk vyjde i unavenému kuřátku a za šera. (rozhodla AI, čeká na kontrolu) **Upřesnilo H227:** za Majou běží 80 % a za Juli 90 % její rychlosti. |
| H169 | Návrh | Medvědí tlapa míří tam, kde kuřátko stálo při napřáhnutí. Kdo uhne do strany nebo je za křovím či kládou, tomu se nic nestane. (rozhodla AI, čeká na kontrolu) |
| H170 | Návrh | Poslední srdíčko medvěd nevezme ve stejné honičce, ve které už kuřátko zasáhl. Honičku vzdá, aby kuřátko nikdy neprohrálo zahnané v koutě. (rozhodla AI, čeká na kontrolu) |
| H171 | Návrh | Při řvaní a honičce se kamera posune trochu k medvědovi, aby byl celý vidět. (rozhodla AI, čeká na kontrolu) |
| H172 | Návrh | Druhé kuřátko a vlk medvědovi, který je vzhůru, uhýbají. Píšťalka ho v této části nebudí. (rozhodla AI, čeká na kontrolu) |
| H173 | Návrh | Mámino pírko se hned samo neukládá, uloží se s další uloženou hrou, třeba po spaní doma. (rozhodla AI, čeká na kontrolu) **Nahradilo H276:** pírko hru uloží hned. |
| H180 | Návrh | Závěrečná animace začne po skutku `mother_free`, který příběh mámy (023) nastaví až po přivítání. Na mapě, kde se rodina našla, se jen zatmí a obraz pokračuje večer u domečku. Konec se zapíše jako `finale_seen`. (rozhodla AI, čeká na kontrolu) |
| H181 | Návrh | Nová rodinná fotka je vyfocená předem přímo ve hře z jejích vlastních modelů, pro každé hrané kuřátko jedna. Na telefonu i po načtení proto vypadá vždy stejně. (rozhodla AI, čeká na kontrolu) |
| H182 | Návrh | Nová fotka visí na volném místě mezi rohem a starou fotografií, pod lucernou. Je menší než ta stará, větší se tam celá nevejde. (rozhodla AI, čeká na kontrolu) |
| H183 | Návrh | Na staré fotografii se rozzáří nejdřív hrané kuřátko, potom druhé a nakonec máma. Za Maju je tedy první Maja. Po animaci vypadá stará fotografie zase jako dřív. **Změnilo H307:** kuřátka už svítí předem a světlo po animaci zůstane. (rozhodla AI, čeká na kontrolu) |
| H184 | Návrh | Když zahouká sova, hrané kuřátko jen otevře oči a hned zase usne. Je to protějšek líhnutí, kde se při stejném houkání bálo samo. (rozhodla AI, čeká na kontrolu) |
| H185 | Návrh | Při titulcích spí vlevo rodina v domečku a venku vlk v pelíšku. Z cizích autorů jsou tam jména podle CREDITS.md, bez adres a licencí. (rozhodla AI, čeká na kontrolu) |
| H186 | Návrh | Ráno po závěru je další den, kuřátko má plnou energii a stojí s druhým kuřátkem přede dveřmi. Co neslo v zobáčku, má zase, jen voda se jako každé ráno vylije. (rozhodla AI, čeká na kontrolu) |
| H187 | Návrh | Máma po závěru bydlí u domečku napravo od schránky, mimo cestu. Přes den se dívá na kuřátko a kvokne na ně, když přijde, v noci spí. Projít skrz ni nejde. (rozhodla AI, čeká na kontrolu) |
| H188 | Návrh | Zelené pírko ze schránky zůstane kuřátku mezi věcmi. Fotografie s tátou se ukáže jen v bublině nad hlavou, nic dalšího hra neslibuje. (rozhodla AI, čeká na kontrolu) |
| H189 | Návrh | Během závěru jde jen přeskočit nebo se vrátit na úvodní obrazovku. Kdo se vrátí a hru nezavřel, pokračuje tam, kde byl. (rozhodla AI, čeká na kontrolu) |
| H190 | Návrh | Kdo přijde o srdíčko, letí a dopadne se zavřenýma očima a chvíli pláče. Po tu dobu nad ním není žádná bublina, ani hlad a měsíček, aby byl vidět vlk. (rozhodla AI, čeká na kontrolu) |
| H191 | Návrh | Na dolním kraji medvědího lesa nerostou tmavé smrky, kuřátko za nimi celé zmizelo. Před zavřeným průchodem do něj se zastaví už před větvemi. (rozhodla AI, čeká na kontrolu) |
| H193 | Návrh | Když medvěd honí a kuřátko je u křoví (H166), samo vklouzne do tmavé díry a je z ní vidět jen hlavička. Křoví se zachvěje, spadnou lístky a bublina s radostí je nad křovím. Vyleze, když ho hráč pošle pryč, něco začne dělat nebo když medvěd odejde aspoň na 5 m. Zapískat jde i z díry, a jakmile vlk medvěda drží, kuřátka vylezou. (rozhodla AI, čeká na kontrolu) |
| H194 | Návrh | Druhé kuřátko do 5 m od hráčova se schová s ním do stejné díry. Venku by medvědovi zjevně nezmizelo. (rozhodla AI, čeká na kontrolu) |
| H195 | Návrh | Kdo do křoví vleze zezadu, kouká z díry i potom, co medvěd odejde, dokud ho hráč nepošle dál. Za křovím by ho totiž nebylo vidět. (rozhodla AI, čeká na kontrolu) |
| H200 | Návrh | Medvěda probudí zapískání kdekoli v medvědím lese, i z kraje a z křoví. Tím přestává platit poslední věta H172. Zavolaný medvěd to kvůli dálce ani křoví nevzdá, dokud ho vlk nechytí, ke křoví ale jen dojde a počká. (rozhodla AI, čeká na kontrolu) |
| H201 | Návrh | Vlk běží nejdřív ke kuřátku. Když je medvěd blíž než 10 m od něj, běží rovnou na medvěda. (rozhodla AI, čeká na kontrolu) |
| H202 | Návrh | Vlk medvěda drží 20 vteřin od chvíle, kdy ho zastaví. Potom medvěd znovu zařve a kuřátko má stejný náskok jako při probuzení. Kolem drženého medvěda se kuřátko protáhne i v úzké uličce, jinak by ho u křoví uvěznil. (rozhodla AI, čeká na kontrolu) |
| H203 | Návrh | Druhé kuřátko při tlačení klády přiběhne vedle hráče a tlačí s ním. (rozhodla AI, čeká na kontrolu) |
| H204 | Návrh | Kvoknutí ze stromu se ozve při příchodu na 8 m a potom každých 9 vteřin. Ve tmě stromu jsou zatím vidět jen oči, ne celá máma. (rozhodla AI, čeká na kontrolu) |
| H205 | Návrh | Píšťalka nad kuřátkem a pulzující tlačítko zůstanou, dokud vlk není na mapě. Platí to od prvního zatlačení do klády nebo od prvního držení medvěda. (rozhodla AI, čeká na kontrolu) |
| H206 | Návrh | Když vlk medvěda chytí, kamera se na ně na 2,5 vteřiny podívá. Potom vede k úlu bublina s ikonou úlu na té straně obrazovky, kde úl je. (rozhodla AI, čeká na kontrolu) |
| H207 | Návrh | Výskok pod úlem je vždy obyčejný skok a kuřátko dopadne přesně pod úl. Vzlétnout se odtud nedá, dokud úl visí. Nad úlem je ikona skoku a tlačítko skoku pulzuje. (rozhodla AI, čeká na kontrolu) |
| H208 | Návrh | Povedené výskoky zůstanou i po noci a po ztrátě srdíček. Do uložené hry se nezapisují. (rozhodla AI, čeká na kontrolu) **Upřesnilo H246:** noc přežijí, ztrátu všech srdíček ne. |
| H209 | Návrh | Úl spadne vždycky, když je medvěd vzhůru, i bez vlka. Držení jen dává na výskoky čas. (rozhodla AI, čeká na kontrolu) |
| H210 | Návrh | Vlk po zásahu včel u kuřátka ještě 20 vteřin zůstane, aby mohl rovnou odtáhnout kládu (023). (rozhodla AI, čeká na kontrolu) |
| H211 | Návrh | Když je medvěd zahnaný a vlk tu není, je píšťalka nad kládou. Z dálky k ní vede stejná bublina jako k úlu. (rozhodla AI, čeká na kontrolu) |
| H212 | Návrh | Zachráněnou mámu pozná medvědí les podle skutku `mother_free`. Kdo s ním hru načte, najde les bez medvěda, klády a visícího úlu. (rozhodla AI, čeká na kontrolu) |
| H213 | Návrh | Druhé kuřátko přeskočí stopu hráče, ve které mezitím zůstal někdo stát. Dřív se za stojícím vlkem zaseklo. (rozhodla AI, čeká na kontrolu) |
| H220 | Rozhodnuto | Srdíčka mají barvu kuřátka, za které se hraje: Juli červená, Maja duhová. (zadavatel 30. 12. 2026) |
| H221 | Rozhodnuto | Náročnost je pevně podle vybraného kuřátka, v menu se nenastavuje. Maja je lehčí (7 až 10 let), Juli těžší (9 až 12 let): má méně upozornění, na lekníny od začátku skáče a vlk ji kousne z větší dálky. Další rozdíly má domyslet AI. Podrobnosti v [zadání 030](specs/030-difficulty.md). (zadavatel 30. 12. 2026) **Nahradilo H340:** náročnost si hráč vybírá sám pro kterékoli kuřátko. Čísla z téhle a dalších řádek, kde stojí Juli, platí pro těžší hru a čísla u Maji pro lehčí. |
| H222 | Rozhodnuto | Když kuřátko přijde blízko k pavoukovi, u Maji pavouk kousek odejde, Juli může kousnout. (zadavatel 30. 12. 2026) **Upřesnilo H244.** |
| H223 | Rozhodnuto | Pohlazení přidá 5 % energie, nejvýš třikrát za den. (zadavatel 30. 12. 2026) |
| H224 | Návrh | Juli méně napovídáme: žába prozradí leknín až po 4 chybách v jedné sloce, hlad se připomene až pod 30 % energie a nakrmený vlk ukazuje jen klíč, ne myšku. Chůzí se Juli unaví o pětinu víc. (rozhodla AI, čeká na kontrolu) |
| H225 | Návrh | Vlk v pasti má na Juli všechny vzdálenosti 1,4krát delší: vrčí do 4,8 m a kouše do 2,5 m. Na cestu nedosáhne, ale zavrčí i na ní. (rozhodla AI, čeká na kontrolu) |
| H226 | Návrh | Juli má u ryby na klepnutí 0,7 vteřiny, po dvou zmeškaných záběrech 1,0 a po čtyřech 1,4. (rozhodla AI, čeká na kontrolu) |
| H227 | Návrh | U medvěda má na zastavení Maja 0,5 a Juli 0,3 vteřiny. Medvěd běží za Majou 80 % a za Juli 90 % její rychlosti, rovný útěk tak vyjde oběma. (rozhodla AI, čeká na kontrolu) |
| H228 | Návrh | Pavouka v pelíšku vzbudí kuřátko do 2,6 m. Maje ustoupí jen tam, kde ho jde obejít, a vrátí se, až je pryč. Juli 2 vteřiny varuje, pak kousne a 6 vteřin má pauzu. (rozhodla AI, čeká na kontrolu) **Pro Juli nahradilo H244 a H248,** pro Maju platí dál. |
| H229 | Návrh | Kousnutí pavouka nebere srdíčko, ale 10 % energie. Pod 10 % ji nikdy nesníží, aby kuřátko neusnulo únavou. (rozhodla AI, čeká na kontrolu) **Nahradilo H244 a H245:** kousnutí bere srdíčko. |
| H230 | Návrh | Když je medvěd pryč, vlk běží ke kládě sám, i když už z lesa odcházel. Kdo ho musí přivolat, ke kládě ho posílat nemusí. (rozhodla AI, čeká na kontrolu) |
| H231 | Návrh | Je-li kuřátko do 11,5 m od klády, třeba u úlu, přivítání začne hned a kuřátka doběhnou sama. Z větší dálky vlk u klády čeká, štěká a vede k němu bublina s vlkem. Kdo 4 vteřiny stojí nebo 25 vteřin chodí jinde, rozběhne se za ním sám. (rozhodla AI, čeká na kontrolu) |
| H232 | Návrh | Přivítání trvá asi 25 vteřin, nejde přeskočit ani pokazit. Tlačítka zmizí a hráč se jen dívá. Kdo mačká všechno dokola, o něj proto nepřijde. (rozhodla AI, čeká na kontrolu) |
| H233 | Návrh | Při přivítání stojí čas, noc ani únava ho nepřeruší. Spící kuřátko vlk nebudí, přivítání začne, až se vyspí. (rozhodla AI, čeká na kontrolu) |
| H234 | Návrh | Kláda po odtažení zůstane ležet vedle vchodu a dál se přes ni nechodí, i po načtení hry. Upřesňuje H212. (rozhodla AI, čeká na kontrolu) |
| H235 | Návrh | Než máma vykoukne, je u stromu chvilku úplné ticho, i bez hudby. Hudba závěru začne, až když vyběhne. (rozhodla AI, čeká na kontrolu) |
| H236 | Návrh | Čtvrté srdíčko vyroste nad mámou a doletí na prázdné místo, které se pro něj v řadě srdíček objeví. Naplní i ta ostatní. (rozhodla AI, čeká na kontrolu) |
| H237 | Návrh | Po přivítání zůstane rodina v lese ještě 1,3 vteřiny, než se pro závěr zatmí. Máma by jinak zmizela dítěti před očima. (rozhodla AI, čeká na kontrolu) |
| H238 | Návrh | Medvědí les se rozjasní k teplému světlu, jakmile máma vyběhne ze stromu, a už takový zůstane i při dalších návštěvách. Medvěd v něm není, přítmí proto ztratilo smysl. Kdo přijde až za šera, má jen při objetí světlo teplého západu slunce. (rozhodla AI, čeká na kontrolu) |
| H240 | Rozhodnuto | V závěrečných titulcích jsou testeři Juli, Maja a Sima, jen křestními jmény (Simu přidalo H254). Jsou i v CREDITS.md. Přejmenování kuřátek na nich nic nemění. (zadavatel 30. 12. 2026) |
| H241 | Rozhodnuto | Závěrečné titulky jsou česky a anglicky zároveň, česky větší, anglicky menší pod tím. Jazyk se v menu zatím nepřepíná. (zadavatel 30. 12. 2026) |
| H242 | Návrh | Dvojjazyčné titulky se nevejdou na jednu obrazovku. Mají dvě po 9 vteřinách, závěr proto trvá 68 vteřin místo 62. Jména testerů jsou největší a mezi dvěma srdíčky. (rozhodla AI, čeká na kontrolu) |
| H243 | Návrh | Pohlazení sytého kuřátka se do tří za den nepočítá. Ukazatel energie poskočí pokaždé, když energie přibude, tedy i po žížalce. (rozhodla AI, čeká na kontrolu) |
| H244 | Rozhodnuto | Pavouk na Juli nevaruje a rovnou kousne. Když neuteče, kousne znovu. Má to být těžká obtížnost, pavouk je drsný a rychlý. (zadavatel 30. 12. 2026) Mění H222 a H228, Maje dál jen ustoupí. |
| H245 | Rozhodnuto | Kousnutí pavouka bere srdíčko. Kdo přijde o všechna, začíná level od začátku. (zadavatel 30. 12. 2026) Platí ve všech levelech, mění H73, H107 a H229. |
| H246 | Návrh | Od začátku znamená u vchodu, s plnými srdíčky a bez toho, co kuřátko v levelu udělalo a našlo. V levelu 2 je myška zase v pavučině, v levelu 3 je keř celý a vlk hladový, v levelu 4 je pírko na trní. Věci z jiných levelů zůstanou a zlomený srp se vrátí, když je znovu potřeba. Kdo má level za sebou (v levelu 2 a 3 otevřenou past, ve 4 vyhnaného medvěda), ten se jen vrátí ke vchodu. V levelech 2 a 3 začíná další ráno s plnou energií, v levelu 4 běží den dál. (rozhodla AI, čeká na kontrolu) |
| H247 | Návrh | Srdíčka jsou vidět od prvního levelu, kde o ně jde přijít: Juli od levelu 2, Maja od levelu 3. (rozhodla AI, čeká na kontrolu) |
| H248 | Návrh | Pavouk vyrazí na Juli, když je do 2,6 m od pelíšku, a běží 5,5 m/s, skoro dvakrát rychleji než ona. Dál než 2,6 m od pelíšku přitom nedojde a za 3,7 m už nekousne. Juli dopadne 3,4 m od pelíšku a než kousne znovu, má 1,2 vteřiny na nohou. Uteče i unavená. Kdo u něj spal, má ráno 3 vteřiny na odchod. (rozhodla AI, čeká na kontrolu) **Upřesnilo H402 a H403:** kousnutou Juli potom kus cesty honí. |
| H249 | Návrh | Pavouk v pelíšku nemá bublinu s měsíčkem, vypadala jako výzva ke spaní. Že spí, je vidět na něm: krčí se a oddechuje. Měsíček nad medvědem (H161) zůstává. (rozhodla AI, čeká na kontrolu) |
| H250 | Rozhodnuto | Když vajíčko praskne samo, probudí se kuřátko první ráno s málem energie, asi 30 %. Doplňuje H138. (zadavatel 30. 12. 2026) |
| H251 | Návrh | Samo znamená, že hráč neudělal ťuknutím všechny tři praskliny. Kdo úvod přeskočí, má plnou energii. Hlad ukáže žížalka nad hlavou jako po každé špatné noci a k prvnímu jídlu to kuřátko bez potíží dojde. (rozhodla AI, čeká na kontrolu) |
| H252 | Rozhodnuto | Zvířátka mají na jmenovce i anglický název. Doplňuje H146. (zadavatel 30. 12. 2026) |
| H253 | Návrh | Na jmenovce je velké jméno a pod ním menším písmem druh česky a anglicky, třeba „Tara“ a „vlk · wolf“. (rozhodla AI, čeká na kontrolu) |
| H254 | Rozhodnuto | Třetí tester je Sima, autor hry zůstává effcod. Doplňuje H240. (zadavatel 30. 12. 2026) |
| H255 | Návrh | V titulcích je „Hru zkoušeli“ a „Tested by“ místo „Hru zkoušely děti“, o Simě nevíme, jestli je dítě. (rozhodla AI, čeká na kontrolu) |
| H256 | Rozhodnuto | Klepnutí na tužku u jména vždycky otevře přejmenování a nikdy nespustí hru, ani když je jméno právě zvětšené nebo když se prst kousek splete. Upřesňuje H149. (zadavatel 30. 12. 2026) |
| H257 | Rozhodnuto | Když kuřátko po vylíhnutí hledá rodiče, má nad hlavou bublinu se smutným smajlíkem. Ukáže se pokaždé, když se po zavolání rozhlíží a když vyhlédne ze dveří, protože se nikdo neozval. Ikona smutku je proto nově smajlík se slzou, dřív to byla jen kapka jako u vody. Platí i pro pláč a pro smutnou veverku. (zadavatel 30. 12. 2026, kdy přesně se ukáže a nový obrázek rozhodla AI, čeká na kontrolu) |
| H260 | Rozhodnuto | V levelu 2 si kuřátko po klepnutí na spaní lehne dovnitř do travnatého domečku. (zadavatel 30. 12. 2026) |
| H261 | Návrh | Travnatý domeček je o polovinu větší a kreslí se ze dvou obrázků: celý pod kuřátkem a okraj otvoru se slámou před ním. Kuřátko do něj skočí, i když ho usnutí zastihne hned vedle, a ráno kouká ven. Když spolu chodí obě, leží vedle sebe. (rozhodla AI, čeká na kontrolu) Jak obrázky stojí, upřesňuje H336. |
| H262 | Návrh | Ráno se spánek v travnatém domečku nabídne, až když z něj kuřátko odejde, stejně jako doma (H136). (rozhodla AI, čeká na kontrolu) |
| H263 | Rozhodnuto | Vysoká tráva v levelu 1 sahá vlevo i vpravo až do dolních rohů obrazovky. (zadavatel 30. 12. 2026) |
| H264 | Návrh | Tráva za předním okrajem mapy se sází tak daleko, kam kamera dohlédne i na telefonu 20 : 9. Platí to pro všechny mapy. (rozhodla AI, čeká na kontrolu) |
| H265 | Rozhodnuto | Maja má při strkání do kamene nad hlavou řadu, kolik strčení zbývá, stejnou jako u ryby. Juli ji nemá a jedno strčení ji stojí dvakrát víc energie. (zadavatel 30. 12. 2026) V číslech 4 % a 8 %. |
| H266 | Rozhodnuto | Kámen jde odvalit několika strčeními a pod ním je duhová žížalka. Kdo ji sní, má celý den dost energie. (zadavatel 30. 12. 2026) Jak často tam žížalka je, viz H288. |
| H267 | Návrh | Platí to pro čtyři kameny na louce v levelu 1, zatím ne pro kameny v levelech 2 až 4. Maja strčí pětkrát, Juli osmkrát, za stejnou energii jako u kamene s dřívkem. (rozhodla AI, čeká na kontrolu) **Nahradilo H375:** jdou odvalit i v levelech 2 až 4. **Změnilo H397:** v těžší hře stačí šest strčení. |
| H268 | Návrh | Duhová žížalka počká, dokud ji kuřátko nesní, klidně do dalšího dne. Energii hned doplní a ta do spánku neubývá, kolem ukazatele proto běží duha. Po ztrátě všech srdíček i po načtení hry začíná nový den bez ní. (rozhodla AI, čeká na kontrolu) **Změnilo H387:** po načtení hry duha i plná energie zůstanou až do spánku. |
| H269 | Návrh | Kámen se skutálí jen na jedno z míst vybraných předem v mapě, nejraději tam, kam ho kuřátko strčilo. Nemůže tak zavřít cestu ani spadnout do vody. (rozhodla AI, čeká na kontrolu) |
| H270 | Návrh | Když se myška raduje nebo dává klíč za kuřátkem, poodejde stranou, aby byla vidět. Bubliny zvířat uhnou i té nad kuřátkem. (rozhodla AI, čeká na kontrolu) |
| H271 | Návrh | Stisk skoku nebo nabídnuté činnosti platí i tehdy, když kuřátko ještě něco dodělává. Provede se hned potom, nejvýš 1,2 vteřiny po stisku. Neplatí pro spánek ani pro opakování téže činnosti. (rozhodla AI, čeká na kontrolu) |
| H272 | Návrh | Když je kuřátko za velkým dubem s veverkou, dub zprůsvitní na 60 %. V domečku se nedá stát v korýtku se zrním. (rozhodla AI, čeká na kontrolu) |
| H273 | Návrh | Keř s pruty v levelu 3 zašustí a spadne z něj pár lístků, když je kuřátko blíž než 5,5 metru, a pak každých 5 vteřin, dokud ho neuřízne. Bublinu nad ním nemá. Řezat se nabídne o 20 cm dřív. (rozhodla AI, čeká na kontrolu) |
| H274 | Návrh | Holá místa v medvědím lese oživují nízké trsy: zvonky, jetel, listí, houby a malé kapradiny. Dá se přes ně chodit, stopy ani medvěda nezakrývají a překážky, únikové cesty i obtížnost zůstaly stejné. (rozhodla AI, čeká na kontrolu) |
| H276 | Návrh | Nalezení mámina pírka hru hned uloží, je to milník. Kdo hru vypne po něm, pokračuje v levelu 4 s pírkem. Mění H173, upřesňuje H20 a H22. (rozhodla AI, čeká na kontrolu) **Doplnilo H343.** **Doplnilo H388:** po ztrátě všech srdíček se uloží i nový začátek bez pírka. |
| H277 | Návrh | Kdo se rozběhne na první leknín sloky a skok zmáčkne až na jeho kraji, dopadne doprostřed něj, ne za něj do vody. Platí i pro toho, kdo ze břehu míří na první leknín trochu vedle. Juli na první leknín dál musí skočit a žába zpívá stejně. Upřesňuje H134 a H221. (rozhodla AI, čeká na kontrolu) |
| H278 | Návrh | Zásah kuřátko neodhodí za strom, křoví ani za zvíře, které ho zasáhlo. Když rovně od zvířete není vidět, odletí víc do strany, a když ani to nejde, zpátky přes zvíře. Schované zůstane, jen když jiné místo není. Platí pro vlka, medvěda i pavouka ve všech levelech. (rozhodla AI, čeká na kontrolu) |
| H279 | Návrh | Tři maličkosti z kontroly. Komu poslední srdíčko zmizí ve chvíli, kdy spadne úl, tomu medvěd zůstane vyhnaný. Zavolaný vlk se ohlásí a zůstane u kuřátka, i když medvěd honičku vzdá dřív, než k němu vlk doběhne. Kdo usne u hladového vlka v pasti, má ráno 3 vteřiny na odchod jako u pavouka (H248). (rozhodla AI, čeká na kontrolu) |
| H280 | Rozhodnuto | Když je kuřátko na správné cestě před myškou, myška nečeká a běží dál. Čeká jen na toho, kdo zůstal vzadu nebo odbočil. (zadavatel 30. 12. 2026) |
| H281 | Rozhodnuto | Myška kuřátky neprochází. (zadavatel 30. 12. 2026) Obejde je, a když do ní někdo vejde, uhne. |
| H282 | Návrh | Kdo je před myškou, se měří po trase, a kdo je od ní dál než 2,5 m, ten odbočil. Když kuřátko stojí v nejužším místě a obejít nejde, myška se po chvíli protáhne těsně kolem, aby se nezasekla. (rozhodla AI, čeká na kontrolu) |
| H283 | Rozhodnuto | Klacík, rybu, kapku ani klíč v zobáčku nepřekryje tráva, která roste za kuřátkem. (zadavatel 30. 12. 2026) V trávě, která je před ním, stojí kuřátko i s věcí jako dřív. |
| H284 | Rozhodnuto | Strom, ze kterého vyjde máma, nemá na hraně otvoru mech ani trávu. (zadavatel 30. 12. 2026) Tma uvnitř sahá za hranu dál, louka proto po stranách neprosvítá. |
| H285 | Rozhodnuto | Mámino pírko dá kuřátko při přivítání mámě a v řadě věcí zmizí s malým zábleskem. (zadavatel 30. 12. 2026) Kdo má uloženou hru až po závěru, pírko po načtení taky nemá. Že ho našlo, zůstává zapamatované, na trní už proto znovu není. |
| H286 | Rozhodnuto | Když kuřátko vyzvedne zelené pírko a zmizí bublina s fotografií, příběh se uzavře obrazovkou „Pokračování příště“ s menším „To be continued“ a dvěma stejně velkými tlačítky: hrát dál a konec. (zadavatel 30. 12. 2026) Ukáže se jednou a hra se uloží před ní. **Upřesnilo H389:** co když se hra mezitím vypne. |
| H287 | Návrh | Obrazovka po konci příběhu: ztlumená louka, velké zelené pírko a pod tlačítky popisky „Hrát dál“ a „Konec“. Čas zatím stojí. Vybírá se dotykem, nebo šipkami a Enterem či mezerníkem; Esc i zpět na telefonu znamená hrát dál. První necelou vteřinu tlačítka nereagují, ať ji nezavře stisk určený hře. (rozhodla AI, čeká na kontrolu) |
| H288 | Rozhodnuto | Duhová žížalka není pod každým kamenem: Maja ji najde se 75% pravděpodobností, Juli s 50%, u každého kamene zvlášť. (zadavatel 30. 12. 2026) Rozhodne se jednou, když se kámen odvalí, a výsledek zůstane i po načtení. Že bude aspoň jedna, hra nezaručuje. |
| H289 | Návrh | Po každém odvaleném kameni zůstane důlek. Když je prázdný, je to vidět hned a kuřátko zavrtí hlavou stejně jako po marném hrabání. (rozhodla AI, čeká na kontrolu) |
| H290 | Rozhodnuto | Lucerna na louce ve dne nesvítí, za šera se rozsvítí a v noci svítí. Strčením se nerozsvěcí. (zadavatel 30. 12. 2026) |
| H291 | Rozhodnuto | Do verze 1.0 přijdou tři drobnosti z námětů: kuřátko se baví samo, píp s odpověďmi zvířátek a motýl s lucernou na louce. (zadavatel 30. 12. 2026) |
| H292 | Návrh | Stojící kuřátko se po 4 až 5,5 vteřiny rozhlédne, protáhne nebo načechrá, po vodě se oklepe. Jen když mu nic nechybí, nic nenese, není šero a poblízku není medvěd ani hladový vlk. Obě kuřátka se nikdy nebaví najednou. (rozhodla AI, čeká na kontrolu) |
| H293 | Návrh | Píp má klávesu C a malé tlačítko nad pohlazením. Pohlazení zůstává. (rozhodla AI, čeká na kontrolu) |
| H294 | Návrh | Píp je jen pro radost: nestojí energii, nic nepřeruší a nikoho nevzbudí. U písničky, při chytání ryby, honičce a ději, který vede hra, tlačítko není. (rozhodla AI, čeká na kontrolu) |
| H295 | Návrh | Na píp odpoví jen zvířata do 8 metrů, která mají svůj úkol za sebou nebo jsou v klidu, jeden po druhém. Pak mají 3 vteřiny pokoj. (rozhodla AI, čeká na kontrolu) |
| H296 | Návrh | Kuřátko nemá pohyblivý zobáček. Píp je vidět podle zvednuté hlavy a světlé noty. (rozhodla AI, čeká na kontrolu) |
| H297 | Návrh | Motýl vyletí z květin v levelu 1, jen když přes ně kuřátko jde, a nejvýš jednou za 12 až 22 vteřin. (rozhodla AI, čeká na kontrolu) |
| H298 | Návrh | V noci je kolem lucerny na zemi teplý kruh světla. Při líhnutí a v závěru svítí slaběji jako dosud a kruh kolem ní není. (rozhodla AI, čeká na kontrolu) |
| H300 | Rozhodnuto | Na těžké obtížnosti (Juli) leknín, na který kuřátko špatně skočí a do cesty nepatří, zmizí a utopí se. (zadavatel 30. 12. 2026) Platí pro lekníny, které nejsou v žádné sloce, a to do konce levelu nebo do jeho nového začátku, neukládá se to. Leknín z písničky se vrátí, jinak by cesta nešla dojít. Pro Maju se nic nemění. |
| H301 | Rozhodnuto | Po dozpívané písničce zůstane z leknínů jen jedna řada, ne tři, a to na všech obtížnostech. Cesta má být aspoň malinko složitá. (zadavatel 30. 12. 2026) Platí i po přeletu jezera a po načtení. Mění konec písničky v [zadání 010](specs/010-frog-song.md). |
| H302 | Rozhodnuto | Když kuřátko spadne do vody, doplave na bližší břeh. (zadavatel 30. 12. 2026) Platí až po dozpívané písničce, předtím ho proud vrací jako dřív (H62), jinak by šla písnička obejít spadnutím. |
| H303 | Návrh | Řada, která zůstane, se klikatí: z každého sloupce jeden leknín, uprostřed, nahoře, uprostřed, dole a dva uprostřed. Čtyřikrát se na ní musí skočit šikmo, jen poslední dva lekníny jdou přejít. (rozhodla AI, čeká na kontrolu) |
| H304 | Návrh | Když se hráč protáhne těsně kolem medvěda, kterého drží vlk, druhé kuřátko za ním nejde. Počká opodál, a jakmile hráč odejde, zase ho dojde. Dřív na chvilku přeskočilo přímo na hráče a hned zpátky. (rozhodla AI, čeká na kontrolu) |
| H305 | Rozhodnuto | Na staré rodinné fotografii v domečku jsou hned první ráno po vylíhnutí všichni ve stínu, jen hrané kuřátko svítí. Kdo se najde, ten se rozsvítí. (zadavatel 30. 12. 2026) |
| H306 | Návrh | Druhé kuřátko se rozsvítí po levelu 3, máma v závěru, táta a tři kuřátka zatím zůstanou ve stínu. Rozsvítí se až před hráčem, když je vteřinu doma nebo u dveří, a pípne to. Potom svítí napořád. Nic se kvůli tomu neukládá: kdo hru načte dřív, než přišel domů, uvidí nalezeného rovnou svítit. (rozhodla AI, čeká na kontrolu) |
| H307 | Návrh | V závěru se hrané a potom druhé kuřátko na staré fotografii rozzáří a dvakrát z ní radostně povyskočí, máma nakonec vystoupí ze stínu a vyskočí také. Světlo potom všem třem zůstane. Vlk na staré fotografii není, je na té nové. Kdo se od vysvobození druhého kuřátka domů nevrátil, tomu se rozsvítí až tady. Povyskočí i ten, kdo se rozsvítí při návratu domů. Mění H183. (navrhla AI na otázku zadavatele, čeká na kontrolu) |
| H308 | Rozhodnuto | Při přivítání pošle máma srdíčko oběma kuřátkům, postupně podle toho, na které se zrovna dívá: Juli červené, Maje duhové. (zadavatel 30. 12. 2026) |
| H309 | Návrh | První srdíčko dostane druhé kuřátko, doletí mu na hruď a ono se zaraduje. Potom dostane hrané kuřátko svoje čtvrté jako dřív (H236). Druhému kuřátku se srdíčka nepočítají, je to jen obrázek. Přivítání se tím prodloužilo o 1,9 vteřiny. (rozhodla AI, čeká na kontrolu) |
| H310 | Rozhodnuto | Při chytání ryb je nad kuřátkem jen řada tří rybek, žádná další bublina ani ikona. (zadavatel 30. 12. 2026) Upřesňuje H132. |
| H311 | Návrh | Záběr je poznat i bez ikony: splávek zmizí pod hladinou, žbluňkne to, rozběhnou se velké kruhy, prut se ohne a objeví se tlačítko se splávkem. Hlad a měsíček počkají, až kuřátko dochytá. (rozhodla AI, čeká na kontrolu) |
| H313 | Rozhodnuto | Myška po osvobození a předání klíče nečeká na místě, žije v levelu 2 svým životem: chodí a spí. (zadavatel 30. 12. 2026) **Upřesnilo H401.** |
| H314 | Návrh | Žije tak až po předání klíče. Přechází mezi pěti místy u travnatého domečku, na každém 3 až 8 vteřin čmuchá, a když je kuřátko blíž než 2,6 m, ohlédne se po něm. Úkoly ani pravidla to nemění. (rozhodla AI, čeká na kontrolu) |
| H315 | Návrh | Od stmívání jde spát vedle domečku, ne do něj, a vstane chvíli po kuřátku. Lehne si i tehdy, když jde kuřátko spát dřív. Měsíček nad hlavou nemá, stejně jako pavouk (H249), má zavřené oči. Kde je, plyne z denní doby a neukládá se. (rozhodla AI, čeká na kontrolu) |
| H316 | Návrh | Spící myška kuřátku uhne, chvíli kouká a jde si zase lehnout. (rozhodla AI, čeká na kontrolu) |
| H317 | Rozhodnuto | Do spadlých oříšků v levelu 1 jde nohou kopnout. (zadavatel 30. 12. 2026) |
| H318 | Návrh | Kdo do oříšku za chůze vejde, odkutálí ho až o 1,4 m před sebe. Oříšek uhne vodě, kamenům i stromům, a když nemá kam, zůstane ležet. Je to jen pro radost: nesbírá se, veverčin úkol to nemění a po odchodu z louky oříšky zmizí jako dřív. (rozhodla AI, čeká na kontrolu) |
| H319 | Návrh | Pod obrazovkou „Pokračování příště“ nikdo nešlape na místě. Kdo zrovna šel, zůstane stát, a když se hraje dál, pokračuje, kam měl namířeno. Doplňuje H287. (rozhodla AI, čeká na kontrolu) |
| H320 | Návrh | Nalezený se na staré fotografii rozsvítí, jen když je kuřátko v domečku, na rampě nebo u dveří. Kdo stojí víc než 30 cm pod nimi, tomu fotografii nahoře na obrazovce zakrývají srdíčka, počká se proto, až přijde blíž. Upřesňuje H306. (rozhodla AI, čeká na kontrolu) |
| H321 | Návrh | Myška po předání klíče odpoví na píp, i když zrovna přechází. Dřív za chůze mlčela a vypadalo to, že píp nefunguje. Když spí nebo když kuřátko zrovna vede k domečku, mlčí dál. Upřesňuje H295. (rozhodla AI, čeká na kontrolu) |
| H322 | Návrh | Vlk po otevření pasti kuřátku uhne: když ho zakrývá nebo stojí těsně u něj, hned poběží vedle něj, tam se raduje a předá píšťalku. Vybírá stranu, ze které nepřibíhá druhé kuřátko, a když může, proběhne za hraným kuřátkem, ne před ním. Uhne znovu, když si za něj kuřátko při radosti stoupne. Z místa nad vlkem zakrývá kuřátko ještě asi třetinu vteřiny, než odběhne. (rozhodla AI, čeká na kontrolu) |
| H323 | Návrh | Že hráč píšťalku už zkusil, se hned připíše k naposledy uložené hře, tlačítko proto po načtení znovu nepulzuje. Nic dalšího se tím neuloží, H23 platí dál. Doplňuje H151. (rozhodla AI, čeká na kontrolu) **Doplnilo H342 a H343.** |
| H324 | Rozhodnuto | Na těžké obtížnosti (Juli) je těžké dostat se po pádu uprostřed leknínů zase doprostřed, protože kuřátko doplave na začátek. (zadavatel 30. 12. 2026) Má to být snazší. |
| H325 | Návrh | Jak na H324: během písničky proud nese kuřátko na nejbližší hotový leknín, na břeh jen když je blíž nebo ještě žádný hotový není. Kdo je od další sloky daleko, tomu skok míří na hotové lekníny a špatný ho nepotopí. Platí i pro Maju, jinak by to měla těžší než Juli. Sloky, nápovědy i mizení leknínů (H300) zůstávají a po dozpívané písničce platí dál bližší břeh (H302). Upřesňuje H62. (rozhodla AI, čeká na kontrolu) |
| H330 | Rozhodnuto | Tlačítko u schránky ukazuje schránku, ne zelené pírko, které je v ní. (zadavatel 30. 12. 2026) |
| H331 | Rozhodnuto | Slepička na staré rodinné fotografii nesmí mít vyříznutý spodek. Buď se jen naklání, nebo dostane bříško. (zadavatel 30. 12. 2026) |
| H332 | Návrh | Jak na H331: slepička má bříško a nohy, stojí na dolním okraji rámu za bílým a žlutým kuřátkem a v závěru zpoza nich vyskočí celá. Doplněk je z její vlastní předlohy `mother_clean.png`, ze které je i 3D máma. Stejná je na fotografii ve dne, ve stínu i večer s vajíčkem. Doplňuje H307. (rozhodla AI, čeká na kontrolu) |
| H333 | Návrh | Prázdná schránka žádné tlačítko nemá, ani před závěrem, ani po vyzvednutí pírka. Nad plnou je „!“. Zelené pírko má ikonu, až když ho kuřátko má mezi věcmi. Upřesňuje H330. (rozhodla AI, čeká na kontrolu) |
| H335 | Rozhodnuto | Travnatý domeček, který ukáže myška, má vypadat jako celý domeček i ze strany. (zadavatel 30. 12. 2026) Dřív se jeho dva obrázky při pohledu ze strany rozešly. |
| H336 | Návrh | Domeček vypadá ze všech stran stejně, jako ostatní malované věci. Oba jeho obrázky stojí na stejném místě, vnitřek má jen hloubku země, takže nikoho nezakryje. Upřesňuje H261. (rozhodla AI, čeká na kontrolu) |
| H337 | Návrh | Stejně je opravený vlčí pelíšek (zprava měl roh bedýnky dvakrát) a dutina máminého stromu (ze strany v ní prosvítala louka a tma čouhala vedle kmene). Kolem pelíšku zůstane o 60 cm víc místa bez trávy, aby trs nerostl do slámy. Domečku v levelu 1 se vada netýká, je to jeden obrázek. (rozhodla AI, čeká na kontrolu) |
| H340 | Rozhodnuto | Těžká hra už není spojená s červeným kuřátkem. Každé kuřátko si na startu může vybrat, jak těžká hra bude. (zadavatel 30. 12. 2026) Nahrazuje H221. Barva srdíček zůstává podle kuřátka (H220). |
| H341 | Návrh | Náročnosti jsou dvě: lehčí má za obrázek nízký zelený kopeček, těžší vysokou skalnatou horu, na obojím je vlajka. Hra se na ni zeptá po klepnutí na kuřátko, které nemá rozehranou hru, předem je zvolená lehčí. Uloží se s hrou a změnit jde jen novým začátkem. Rozehraná hra pokračuje hned, na nic se neptá. (rozhodla AI, čeká na kontrolu) |
| H342 | Rozhodnuto | Pokrok se ukládá: na začátku každého levelu a když se najde pírko a podobně. (zadavatel 30. 12. 2026) Mění T19, H22 a H23. Uloží se při každém příchodu do levelu, i při návratu zpátky, a po načtení kuřátko stojí ráno u jeho vchodu. |
| H343 | Návrh | „A podobně“ jsou věci a kroky, které by hráč nerad dělal znovu: hotový stupínek pro veverku, srp, klíč od myšky, dozpívaná písnička, prut, otevřená past, píšťalka, mámino pírko, medvěd vyhnaný včelami, přivítání s mámou a zelené pírko. Spánek doma a ve hnízdě ukládá dál. (rozhodla AI, čeká na kontrolu) **Doplnilo H385 a H386:** také plné korýtko a odvalený kámen v levelu 1, chycená ryba a nakrmený vlk. **Doplnilo H382:** také odvalené kameny a snědená duhová žížalka ve všech levelech. |
| H344 | Návrh | Kdo hru vypne po vyhnání medvěda a dřív, než vlk odtáhne kládu, medvěda už po načtení nepotká. Zbývá zapískat na vlka. (rozhodla AI, čeká na kontrolu) |
| H345 | Rozhodnuto | Na úvodní stránce jde stav vybraného kuřátka vrátit úplně na začátek. (zadavatel 30. 12. 2026) Druhého kuřátka se to nedotkne. **Doplnilo H372:** smazaná hra se odloží vedle. |
| H346 | Návrh | Rozehraná hra je vidět pod jménem: tlačítko hrát a obrázek její náročnosti, stranou menší tlačítko s vajíčkem a šipkou zpátky. To se ještě zeptá, předem je zvolené „ne“, a první půlvteřinu žádná otázka na úvodní obrazovce neodpovídá, aby ji nepotvrdilo dvojí klepnutí. Na klávesnici se na vajíčko dostane šipkou dolů. (rozhodla AI, čeká na kontrolu) **Doplnilo H371, změnilo H373.** |
| H347 | Návrh | Při vymazání postupu jméno kuřátku zůstane. Vybralo ho dítě, k postupu nepatří a změnit nebo vrátit na původní ho jde tužkou. Jméno se ukládá hned po přejmenování, i když se za kuřátko ještě nehrálo. Upřesňuje H147 a H149. (rozhodla AI, čeká na kontrolu) |
| H348 | Návrh | Kdo má uloženou hru z doby, kdy se náročnost nevybírala, pokračuje jako dřív: Juli těžší, Maja lehčí. (rozhodla AI, čeká na kontrolu) |
| H349 | Návrh | Poškozená uložená hra se nahradí tou předchozí, hráč se vrátí nejvýš o jedno uložení. Když nejde přečíst ani ta, hra to napíše pod otázku na náročnost, začne novou a poškozenou odloží vedle. (rozhodla AI, čeká na kontrolu) |
| H355 | Rozhodnuto | Pavoučí síť nesmí vypadat, že je překrytá červenými kytkami. (zadavatel 30. 12. 2026) |
| H356 | Návrh | Jak na H355: kde by květy byly vidět skrz pavučinu nebo těsně před ní, roste místo nich nízká tráva. Platí to pro všechny květy, ne jen vlčí máky, a pro každé rozmístění. O kus dál kvetou záhonky dál, kapradí a houby u smrku zůstaly. (rozhodla AI, čeká na kontrolu) |
| H360 | Rozhodnuto | Krajina má nový vzhled podle zkoušky v `temp/vzhled`: živá voda, odstíny trávy, stíny mraků, měkký okraj cesty, vržené stíny, kytky a trsy po louce, vítr, motýli, pyl a ostřejší obrázky. Kuřátka a veverka zůstávají, jak jsou. (zadavatel 30. 12. 2026) |
| H361 | Návrh | Nový vzhled platí na všech čtyřech mapách. V medvědím lese místo lučních kytek rostou navíc kapradí, zvonky, jetel a listí. Co kde roste, je v mapě (`strays`). (rozhodla AI, čeká na kontrolu) |
| H362 | Návrh | Nové kytky a trsy nikdy nerostou před tím, co hráč hledá: volno je kolem pavučiny, pelíšku, listí, houští, úkrytů, dutého stromu, kamenů, schránky, stop i ozdob. Jen podél cesty rostou nízké trsy všude kromě stop. (rozhodla AI, čeká na kontrolu) |
| H363 | Návrh | Tráva se před kuřátkem rozhrne. Stromy a kytky se hýbou ve větru jen trochu, úkoly to nijak nemění. (rozhodla AI, čeká na kontrolu) |
| H364 | Návrh | Malí motýlci kuřátku uhýbají na 2,4 m a ve tmě i v přítmí lesa nejsou. Motýl, který vyletí z květin a sedne si ke kuřátku, zůstává jediný svého druhu. Když hra stojí, stojí i motýlci a pyl. (rozhodla AI, čeká na kontrolu) |
| H365 | Návrh | Vržený stín mají všechny 3D postavy, když jsou na louce. Ve skoku a v letu zůstává na zemi a od postavy se vzdaluje. Ve vodě a v domečku ho nemají. Malovaná žába má dál jen kulatý stín, její obrázek by vrhal stín, který na zem nesedí. (rozhodla AI, čeká na kontrolu) **Upřesnilo H400:** myška a pavouk už jsou ve 3D, vržený stín proto mají taky. Myška chycená v pavučině ho nemá, pavouk při opravě ho vrhá na zem pod ní. |
| H366 | Návrh | Stín vrhají i věci z příběhu: kameny k odvalení, pařez, křoví, houští, kláda a dutý strom. Kytky a tráva ne, je jich moc a jsou nízké. (rozhodla AI, čeká na kontrolu) |
| H367 | Rozhodnuto | Úvodní obrazovka stojí na skutečné louce ze hry, na cestičce před domečkem, jako ve zkoušce v `temp/vzhled`. Tužky, jména i řádek s rozehranou hrou zůstávají. (zadavatel 30. 12. 2026) |
| H368 | Návrh | Proti zkoušce stojí kuřátka o 30 cm dál od sebe a kamera se dívá o kousek níž. Jinak by dlouhá jména lezla přes sebe a tlačítka pod nimi přes spodní okraj obrazovky. Jméno se drží nohou kuřátka na každé obrazovce, velmi dlouhé se zmenší. (rozhodla AI, čeká na kontrolu) |
| H369 | Návrh | Tlačítko hrát a obrázek náročnosti mají společný světlý podklad, zelený kopeček by se v trávě ztratil. Motýlek, který proletí obrazovkou (H96), letí za jmény, nadpisem a tlačítky. Malí motýlci před kuřátka nevletí. (rozhodla AI, čeká na kontrolu) |
| H370 | Návrh | Na úvodní louce není veverka, pařez ani kameny k odvalení. Patří k úkolům a kreslí je až hra. (rozhodla AI, čeká na kontrolu) |
| H371 | Návrh | Otázka na úvodní obrazovce ještě půl vteřiny po zavření nic nepustí dál. Druhé klepnutí na „Ano“ nebo „Ne“ dřív spustilo hru kuřátka, které stálo pod tlačítkem. Doplňuje H346. (rozhodla AI, čeká na kontrolu) |
| H372 | Návrh | Smazaná hra se odloží vedle jako `.erased`, vždy jen ta poslední. Ve hře pro to nic není, vrátit ji může dospělý přejmenováním souboru, viz [architecture.md](architecture.md). Doplňuje H345. (rozhodla AI, čeká na kontrolu) |
| H373 | Návrh | Tlačítko „Ano“ u začátku znovu nemá vajíčko, ale koš, do kterého padají pírko a hvězda. Vajíčko lákalo a neříkalo, že se něco ztratí. „Ano“ je jinde než vajíčko pod jménem, opakované klepání na jedno místo proto hru nesmaže. Mění H346. (rozhodla AI, čeká na kontrolu) |
| H374 | Návrh | Esc nebo zpět na telefonu zavře aplikaci až půl vteřiny po tom, co je úvodní obrazovka vidět. Kdo je při odchodu ze hry zmáčkl dvakrát, tomu se dřív zavřela celá a přišel o neuložený postup. Upřesňuje H102. (rozhodla AI, čeká na kontrolu) |
| H375 | Rozhodnuto | Kameny, které jdou odvalit, jsou náhodně i v levelech 2, 3 a 4, ne jen v levelu 1. V těžší hře odvalení ubírá víc energie. (zadavatel 30. 12. 2026) |
| H376 | Návrh | Jsou to stejné kameny jako na louce, i s duhovou žížalkou: v levelu 2 a 3 čtyři, v levelu 4 tři, kvůli honičce s medvědem. Odvalit jeden stojí v lehčí hře 20 % energie (pět strčení po 4 %), v těžší 48 % (šest po 8 %, H397). Komu energie dojde, ten u kamene usne a ráno pokračuje, zaseknout se nejde. (rozhodla AI, čeká na kontrolu) |
| H377 | Návrh | Každý kámen, který hráč v levelech 2 až 4 vidí, jde odvalit. Obyčejné kameny, se kterými nešlo nic dělat, proto z těch map zmizely. (rozhodla AI, čeká na kontrolu) |
| H378 | Návrh | V každé nové hře leží kameny jinde, v jedné hře pořád stejně: po načtení, po návratu do levelu i po ztrátě všech srdíček. Vybírají se z míst, která jsou předem ověřená (29, 30 a 18): kámen ani odvalený nezavře cestu a neleží ve vodě, v křoví, na stopách, u úkolů ani na útěku před medvědem. (rozhodla AI, čeká na kontrolu) |
| H379 | Návrh | Hra uložená dřív, než kameny v dalších levelech šly odvalit, je po načtení dostane taky. (rozhodla AI, čeká na kontrolu) |
| H380 | Návrh | Kousek energie, který strčení ubralo, na ukazateli chvíli svítí. V těžší hře je dvakrát delší, takže je rozdíl vidět hned při prvním strčení. Platí to i pro ostatní činnosti, které naráz stojí 4 až 15 % energie. (rozhodla AI, čeká na kontrolu) |
| H381 | Návrh | Když druhé kuřátko stojí tam, kam se má kámen skutálet, samo uhne. Dřív by se kámen neodvalil a strčení by stála energii zbytečně. (rozhodla AI, čeká na kontrolu) **Doplnilo H384.** |
| H382 | Návrh | Odvalený kámen a snědená duhová žížalka hru hned uloží, v každém levelu. Jednotlivá strčení se dál neukládají (H22). Doplňuje H343 a H385. (rozhodla AI, čeká na kontrolu) |
| H383 | Návrh | Strčení, které se nepočítá, energii nebere. Stane se to, když kameni stojí v cestě třeba přivolaný vlk: kámen se jen zakýve a dál čeká na poslední strčení. (rozhodla AI, čeká na kontrolu) |
| H384 | Návrh | Dokud hráč stojí u kamene, druhé kuřátko, které uhnulo, zůstane stát. Vyjde za ním, až když je dál než 2,6 metru, jinde stačí 1,9. Dřív se vracelo do cesty a pobíhalo pořád sem a tam. Doplňuje H381. (rozhodla AI, čeká na kontrolu) |
| H385 | Návrh | V levelu 1 se hra uloží i hned, jak má veverka plné korýtko, a po odvalení kamene s dřívkem. První sezení malého dítěte bylo jinak nejdelší neuložený úsek. Jednotlivé kapky vody ani strčení do kamene se zvlášť neukládají (H22). Doplňuje H343. (rozhodla AI, čeká na kontrolu) |
| H386 | Návrh | V levelu 3 hru uloží i chycená ryba a nakrmený vlk. Kdo hru potom vypne, nechytá znovu. Doplňuje H343. (rozhodla AI, čeká na kontrolu) |
| H387 | Návrh | S hrou se ukládá, že kuřátko ten den už jedlo, kolikátou noc po sobě spalo venku a že na něj do rána působí duhová žížalka. Po načtení je sice zase ráno, ale tenhle den tím nezačíná znovu: co kuřátko snědlo, platí do příštího spánku. (rozhodla AI, čeká na kontrolu) |
| H388 | Návrh | Hra se uloží po ztrátě všech srdíček v každém levelu, tedy i v medvědím lese. Kdo ji hned potom vypne, začíná stejně jako ten, kdo hraje dál: se všemi srdíčky, bez mámina pírka a na kraji lesa. Doplňuje H245 a H276. (rozhodla AI, čeká na kontrolu) |
| H389 | Návrh | Kdo hru vypne po vyzvednutí zeleného pírka a dřív, než přijde „Pokračování příště“, tomu kuřátko asi 2 vteřiny po načtení ukáže fotografii s tátou znovu a obrazovka přijde až po ní. Pírko podruhé nepřiletí, kuřátko ho už má. Upřesňuje H286. (rozhodla AI, čeká na kontrolu) |
| H393 | Návrh | Kolem travnatého domečku nerostou kytky ani trsy ještě metr do stran a půl metru dozadu. Jinak by se při pohledu zešikma kreslily přes jeho stěny. Vysoká tráva je překážka, ta zůstává. Upřesňuje H362. (rozhodla AI, čeká na kontrolu) |
| H394 | Návrh | Jetel je znovu vyříznutý z původního listu zadavatele, i s celým horním lístkem, který mu dřív chyběl. (rozhodla AI, čeká na kontrolu) |
| H395 | Návrh | Pod dubem u travnatého domečku kousek před kmenem nic neroste, aby kytky z nové krajiny nezakryly spadlé žaludy. Kopnutý žalud se zastaví nejdál 2,9 m od dubu, dál by na něj mohl dopadnout odvalený kámen. Upřesňuje H404. (rozhodla AI, čeká na kontrolu) |
| H396 | Návrh | Pavouk se z honičky vrací, kudy přiběhl. Kámen, který mu tam mezitím někdo odvalil, obejde. Dřív u něj zůstal stát. Upřesňuje H403. (rozhodla AI, čeká na kontrolu) |
| H397 | Rozhodnuto | Odvalit kámen s duhovou žížalkou stojí v těžší hře 48 % energie, tedy šest strčení místo osmi. (zadavatel 30. 12. 2026) Mění H267 a H376, 8 % za strčení z H265 platí dál. Kamene s dřívkem v levelu 1 se to netýká. |
| H400 | Rozhodnuto | Myška a pavouk jsou ve 3D a vypadají pohádkově, ne skutečně: myška je šedá s červeným šátkem a cupitá po čtyřech, pavouk je ospalý kulatý spáč s noční čepičkou a pruhovanými ponožkami. Je klidný, při útoku drsný. (zadavatel 30. 12. 2026) Mění malované obrázky, H51 platí dál. |
| H401 | Rozhodnuto | Myška žije po svém: různě pobíhá, sbírá a jí žaludy, občas spí nebo si hraje. (zadavatel 30. 12. 2026) Upřesňuje H313. |
| H402 | Rozhodnuto | Pavouk polehává, nebo honí kuřátko, aby ho kousl. (zadavatel 30. 12. 2026) V lehčí hře platí dál H222, tam jen ustoupí. |
| H403 | Návrh | Pavouk honí jen toho, koho už u pelíšku kousl a kdo utíká: 85 % jeho rychlosti, nejvýš 3,5 vteřiny a 6 m od pelíšku. Kdo běží pryč, uteče. Kdo se zastaví, toho kousne ještě jednou a jde domů. Kdo si pavouka nevšímá, tomu na cestě ani u leknínů nic nehrozí. (rozhodla AI, čeká na kontrolu) Mění H248. **Upřesnilo H396.** |
| H404 | Návrh | Žaludy padají z dubu u travnatého domečku, leží jich nejvýš tři a neukládají se. Kuřátko do nich může jen kopnout, vzít je zatím nejde (N61). Na louku myška nechodí. (rozhodla AI, čeká na kontrolu) **Upřesnilo H395.** |
| H405 | Návrh | Pavouk má připravený pohyb, kterým jednou zamotá kuřátko do pavučiny (N59). Příběh ho zatím nespouští. (rozhodla AI, čeká na kontrolu) |

## Spolupráce

| # | Stav | Rozhodnutí |
|---|---|---|
| S1 | Rozhodnuto | Zadavatel dodává příběh, zápletku a postavy, testuje a připomínkuje. Vše ostatní dělá AI. |
| S2 | Rozhodnuto | Rozhodnutí se zapisují sem, aby se AI neptala dokola. |
| S3 | Rozhodnuto | Otázky chodí po sadách a s navrženou odpovědí. |
| S4 | Rozhodnuto | Řídíme se pyramidou z `research.md` a automatizujeme postupně. |
| S5 | Rozhodnuto | Nástroje mohou být jakékoli, zdarma nebo levné. Hra bude zdarma, zbytečně se neutrácí. |
| S6 | Rozhodnuto | Zadavatel schvaluje krátké zadání funkce, vzhled postav a vydání. Ostatní rozhoduje AI a zapisuje to. |
| S7 | Rozhodnuto | Po každé odsouhlasené změně AI spustí hru a zadavatel ji otestuje. Video není třeba. |
| S8 | Rozhodnuto | Každá změna má vlastní větev. Commit a sloučení do hlavní větve až po schválení zadavatelem. **Změnilo S15.** |
| S9 | Rozhodnuto | AI smí sama instalovat nástroje zdarma, pokud vyhovuje licence. Na placené věci se ptá. |
| S10 | Rozhodnuto | AI smí nahrávat obrázky hry do veřejných generátorů, pokud to neporušuje licenci. |
| S11 | Rozhodnuto | Nic ve hře nesmí mít licenci, která by bránila vydání na Google Play. |
| S12 | Rozhodnuto | Fakta, ne domněnky. Nové přístupy se zkoušejí v `temp/`, který není v gitu. |
| S13 | Rozhodnuto | Obrázky mají katalog, aby se v nich AI vyznala. |
| S14 | Rozhodnuto | Struktura se přizpůsobuje AI: snadno přidat zvíře, mapu i kuřátko. |
| S15 | Rozhodnuto | S větvemi a commity pracuje AI podle potřeby. Do `master` se slučuje jen přes squash merge a dělá to vždy jen orchestrátor, tedy hlavní relace, nikdy subagent. (zadavatel 30. 12. 2026) Mění S8. |

## Technika

| # | Stav | Rozhodnutí |
|---|---|---|
| T1 | Rozhodnuto | Verze 1 vyjde pro Android na Google Play. |
| T2 | Rozhodnuto | AI nebude postavy modelovat v Blenderu kódem, výsledek byl ošklivý. |
| T3 | Rozhodnuto | Začít načisto, kód z kuratka nepřebírat. |
| T4 | Rozhodnuto | Engine Godot 4.8 a jazyk GDScript se striktními typy. |
| T5 | Rozhodnuto | Kuřátka budou 3D, pokud se najde nástroj, jehož licence dovolí vydání na Google Play (S11). Modely z TRELLIS do hry nesmí. Když se nástroj nenajde, záloha je 2D. |
| T6 | Rozhodnuto | Verze 1 bez reklam, nákupů, účtů a internetu. |
| T7 | Rozhodnuto | Testuje se na Google Pixel 10, starších telefonech a tabletu v rodině. |
| T8 | Rozhodnuto | Herní logika je jasně oddělená od grafiky. |
| T9 | Rozhodnuto | Postavy reagují na události přes smysly a mozek, viz [architecture.md](architecture.md). |
| T10 | Otevřené | Účet Google Play zatím není, založí se později. U nového osobního účtu počítat s testem 12 lidí po 14 dní. |
| T12 | Rozhodnuto | Počítač je přihlášený k Hugging Face tokenem jen pro čtení (`HUGG_TOKEN` v `.env`). Při odhlášení spusť `temp/hf_login.py`. |
| T13 | Rozhodnuto | Zvuky: efekty od Kenney, příroda a hudba jen s ověřenou licencí, hlasy kuřátek se nahrají doma. Do té doby dočasné pípání. První výběr zvuků se zadavateli na zkoušku velmi líbil. |
| T14 | Rozhodnuto | Ve 3D budou kromě kuřátek i všechna zvířátka, stromy a domeček. Když se bude platit nástroj na modely, tak nejvýš jeden měsíc. Jestli se platit bude, zatím není rozhodnuto. |
| T15 | Rozhodnuto | Ve hře bude nová 3D veverka z TripoSG místo malované. |
| T16 | Zrušeno | **Nahradilo T17.** Repo je veřejné, ale komerční použití je zakázané a nekomerční zdarma povolené. AI vybrala PolyForm Noncommercial 1.0.0 na kód a CC BY-NC 4.0 na grafiku, zvuky a texty. Zadavatele jako autora to neomezuje, hru smí vydat na Google Play (S11). |
| T17 | Zrušeno | **Nahradilo T18.** Kód je pod GNU GPL 3.0 nebo novější: kdo hru šíří, musí dát příjemcům i svůj zdrojový kód. Grafika, zvuky a příběh zůstávají nekomerční (CC BY-NC 4.0). Zadavatele jako autora to neomezuje, hru smí vydat na Google Play (S11). Nahrazuje T16. |
| T18 | Rozhodnuto | Jediná licence pro všechno vlastní v repu, kód, grafiku, zvuky i příběh, je GNU GPL 3.0 nebo novější ([LICENSE](../LICENSE)). Vydělávat se smí, ale kdo hru šíří, musí dát příjemcům zdrojový kód. Cizí soubory mají své licence. Zadavatele jako autora to neomezuje. Před vydáním se licence znovu projde, viz [backlog.md](backlog.md). Nahrazuje T17. |
| T19 | Rozhodnuto | Dokud se hra ladí, stav se neukládá. Každé zapnutí hry začíná od začátku, nebo tam, kde ji AI spustí (`--map`, `--at`). Návrat z úvodní obrazovky (H38) funguje dál, dokud se hra nezavře. Ukládání podle H20 až H23 zůstává hotové, jen vypnuté přepínačem `Main.SAVES_TO_DISK`, a řešit se bude, až bude vše odladěné. **Nahradilo T29:** ukládání je zapnuté. |
| T11 | Otevřené | Obrázky vytvořil zadavatel v Nano Banana, nejspíš přes aplikaci Gemini („myslím“). Podmínky Google pro ni jsou v ověřených faktech. |
| T20 | Rozhodnuto | Název balíčku na Google Play je `io.github.effcod.kuki`. Po prvním nahrání už nejde změnit. |
| T21 | Návrh | Cílový věk na Google Play jen 9–12 let. Skupina 8–14 tam není. |
| T22 | Rozhodnuto | Vydává se značkou v gitu, první je `v0.1.0`. GitHub sám pustí všechny kontroly, sestaví hru pro Linux a Android a dá ji mezi vydání. Když kontroly neprojdou, nevyjde nic. Postup je v [architecture.md](architecture.md#vydání). Nahrazuje H100. (zadavatel 30. 12. 2026) |
| T23 | Návrh | Vydání na GitHubu je označené jako zkušební, dokud hru nikdo neprojde na telefonu. APK má obě architektury telefonů, i 32bitovou kvůli starším v rodině (T7), stojí to asi 25 MB. (rozhodla AI, čeká na kontrolu) |
| T24 | Rozhodnuto | Ani ve vydání 0.1.0 se hra neukládá (T19 platí dál) a popis vydání to říká. Až se ukládání zapne, musí jít na úvodní obrazovce vymazat uložený postup zvoleného kuřátka. (zadavatel 30. 12. 2026) **Nahradilo T29,** vymazání postupu je hotové (H345). |
| T25 | Rozhodnuto | Hra pro Android se podepisuje vlastním klíčem. Je mimo repo a v tajných údajích projektu na GitHubu. Bez něj nepůjde vydat aktualizace, kterou telefon přijme přes starší verzi. (zadavatel 30. 12. 2026) |
| T26 | Návrh | Předběžné kreslení hloubky je zapnuté i na telefonech: v `project.godot` je `driver/depth_prepass/disable_for_vendors=""` a hlídá to `tools/check_project.py`. Bez něj tráva a kytky překryjí domeček, stromy i zvířata. Telefon kreslí průhledné věci dvakrát; jestli ho to zpomalí, ukáže až zkouška na něm. (rozhodla AI, čeká na kontrolu na telefonu) |
| T28 | Návrh | Vnitřek věcí ze dvou obrázků (travnatý domeček, vlčí pelíšek, dutina) kreslí `world/inside.gdshader`: na obrazovce je přesně pod předním dílem, hloubku má jako rovina za ním. Vyzkoušeno i s OpenGL ES jako na telefonu, v poměru 20 : 9 a s vypnutým předběžným kreslením hloubky (T26), ne na skutečném telefonu. (rozhodla AI, čeká na kontrolu na telefonu) |
| T29 | Rozhodnuto | Ukládání na disk je zapnuté. (zadavatel 30. 12. 2026) Nahrazuje T19 a T24, přepínač `Main.SAVES_TO_DISK` zmizel. |
| T30 | Návrh | Hra spuštěná na zkoušku, tedy s `--map`, `--at`, `--finale`, `--difficulty`, `--new-game` nebo `--smoke-test`, hráčovu uloženou hru ani jména nečte a na disk nic nezapíše, ani když se z ní vyjde na úvodní obrazovku. (rozhodla AI, čeká na kontrolu) |
| T31 | Návrh | Telefon může aplikaci kdykoli zabít. Hra se proto zapíše vedle, přečte se zpátky a teprve celá naráz nahradí starší. Ta předchozí zůstává jako `.old`. (rozhodla AI, čeká na kontrolu) |
| T32 | Návrh | Čísla náročnosti jsou v `content/difficulties/` a ptá se na ně přes `Character.rules`. Data kuřátek o náročnosti nic neví. (rozhodla AI, čeká na kontrolu) |
| T33 | Návrh | Pavučina se kreslí až po všech rostlinách (`Meadow.AFTER_PLANTS`). Její tenká vlákna nepíšou do hloubky, rostliny za ní je proto přemalovaly, na počítači i s T26. Myška a pavouk se kreslí až po ní, dokud v ní visí. Tak se má kreslit každá další tenká nebo průsvitná věc, která na louce stojí. (rozhodla AI, čeká na kontrolu) |
| T34 | Návrh | Rostliny a věci z louky jsou 2,5 až 3× větší obrázky, zvětšené přes Real-ESRGAN (BSD-3) z těch dosavadních. Zvětšené předlohy jsou v `tools/pictures/sharp/`, do hry je připraví `tools/sharpen_pictures.py`. Mají zmenšené verze (mipmaps), jinak by se zdálky třpytily. Zhasnutá lucerna se vyrábí z rozsvícené, aby byly stejně velké. (rozhodla AI, čeká na kontrolu) |
| T35 | Návrh | Kde je kuřátko, ví tráva z jedné společné hodnoty `walker` v `project.godot`. Žádná rostlina kvůli tomu nemá vlastní skript a po přechodu na jinou mapu není co uklízet. (rozhodla AI, čeká na kontrolu) |
| T36 | Návrh | Vržený stín je tentýž obrázek nebo model položený shaderem na zem (`world/cast.gdshader`, `world/cast_body.gdshader`). Světla ani stíny Godotu hra dál nepoužívá. (rozhodla AI, čeká na kontrolu) |
| T37 | Návrh | Rychlost nového vzhledu, myšky a pavouka je krátce změřená na notebooku (Intel Iris Xe, 1920 × 1080, 30. 12. 2026): snímek trvá 7 až 8 ms, karta má o 14 až 32 % víc práce než ve verzi 0.1.1, nejvíc u jezera, a 60 snímků za vteřinu drží s rezervou. Z novinek stojí nejvíc kytky a trsy. Telefon ani úsporný režim notebooku nikdo neměřil. Co se dá případně vypnout, je v [backlog.md](backlog.md). (rozhodla AI, čeká na kontrolu) |
| T38 | Návrh | Uložená hra si pamatuje jen číslo `rocks_seed` (verze 12), kameny se z něj pokaždé vyberou stejně z `MapData.rocks`. Do seznamu se proto smí přidávat jen na konec, jinak se kameny v uložených hrách přestěhují. Rostliny se sázejí, jako by tam kameny nebyly, a pak se kolem nich uvolní místo. (rozhodla AI, čeká na kontrolu) |
| T39 | Návrh | Úvodní obrazovka staví celou louku stejným kódem jako hra (`Meadow`), žádnou vlastní kopii nemá. Při vstupu do hry zmizí a postaví se nová. Kolik času a práce grafiky to stojí, zatím nikdo nezměřil. (rozhodla AI, čeká na kontrolu) |
| T40 | Návrh | Nová pole uložené hry z H387 verzi 11 nezvyšují. Ta ještě nikde nevyšla a hra bez nich se načte s výchozí hodnotou. Verzi zvyš, až když starší hru nejde přečíst bez úpravy, nebo když už verze vyšla. (rozhodla AI, čeká na kontrolu) **Doplnilo T38:** verze je teď 12, starší hra totiž nemá `rocks_seed` a musí ho dostat při načtení. |

## Ověřená fakta

| Datum | Fakt |
|---|---|
| 2026-12-29 | Dvě mapy: v paměti je obraz jen té, kde kuřátko je. Level 2 potřebuje asi 50 kreslení na snímek, louka 50 až 63 (dřív 70). Paměť zůstala 71 MB. Přechod trvá na notebooku 0,2 až 0,3 s a zakryje ho krátké zatmění. Na telefonu neměřeno. |
| 2026-12-29 | FLUX.2 klein 4B (Apache 2.0) vyrobil myšku a pavouka stylem podle veverky napoprvé, za 8 s a zdarma. |
| 2026-12-29 | Kuratka: smoke test prochází, ale ve vyexportované hře se animace kuřátka nenačtou. Testovat se musí export. |
| 2026-12-29 | Kuratka: červené kuřátko má v klidu 132 px a při chůzi 107 px, zmenší se tedy o 19 %. |
| 2026-12-29 | gdUnit4 (vývojová verze `264f025`) na Godotu 4.8 běží bez okna. Dobrý test vrátí 0, špatný 100. |
| 2026-12-29 | Godot 4.8 umí odmítnout kód bez typů jako chybu. |
| 2026-12-29 | gdtoolkit 4.8.0 (kontrola stylu) funguje, v kuratka našel 53 problémů. |
| 2026-12-29 | Demo TRELLIS.2 na Hugging Face nejde zdarma použít, chce delší výpočet, než dovolí bez předplatného. |
| 2026-12-29 | Dema TRELLIS a TripoSG bez přihlášení model nevytvořila: jedno skončilo na denním limitu, druhé spadlo. O kvalitě 3D z obrázku zatím nic nevíme. |
| 2026-12-29 | S přihlášením demo TRELLIS vytvořilo z jednoho obrázku model kuřátka za 103 s (27 tisíc trojúhelníků). Zepředu se originálu podobá. Chyby: tmavší barvy, na jedné straně dvě křídla, batoh přes celá záda. Kostru pro animace nemá. |
| 2026-12-29 | Demo TripoSG padá na svém serveru i s přihlášením, TRELLIS.2 dál chce placené předplatné. |
| 2026-12-29 | Licence TRELLIS: vlastní kód a model MIT, ale používá nvdiffrast a mip-splatting, které dovolují jen výzkum a vyzkoušení. O vytvořených modelech licence nic neříkají. Podle S11 proto model z TRELLIS do hry nepatří. |
| 2026-12-29 | Licence TripoSG: kód i model MIT. Nekomerční je jen doplněk na odstranění pozadí, který průhledný obrázek nepotřebuje. Licence nástroje na obarvení modelu zatím není ověřená. |
| 2026-12-29 | Oficiální šablony Godotu 4.8 pro export jsou nainstalované, otisk stažení souhlasí. Export pro Linux funguje a kontroluje ho `./verify.sh`. |
| 2026-12-30 | Export pro Android funguje bez Gradlu, i s Javou 21 (Godot doporučuje 17), a potřebuje z Android SDK `platform-tools`, `build-tools` a `platforms;android-36`. APK má 75 MB s oběma architekturami a 51 MB jen s arm64, žádné oprávnění, nejstarší Android 7 (API 24) a cíl API 36. V emulátoru s Androidem 15 hra běží. Na skutečném telefonu neověřeno. |
| 2026-12-29 | Louka s dočasnými tvary běží na vývojovém notebooku asi 250 snímků za sekundu. Na telefonu neměřeno. |
| 2026-12-29 | Zadavatel viděl louku s dočasnými tvary: je primitivní a ošklivá, původní 2D kuřátka jsou hezčí. Dočasné tvary mu proto už neukazovat jako vzhled hry. |
| 2026-12-29 | Zkouška `temp/2d-louka`: původní obrázky obou kuřátek jdou rozpohybovat ohýbáním jednoho obrázku (chůze, hrabání, mrkání, spánek) a zůstanou stejné jako předloha. Domeček, strom, veverka a kytky z kuratka k nim ladí. Logika hry se nemusela změnit. Chybí pohled zezadu. |
| 2026-12-29 | Zkouška `temp/3d-louka`: stejná louka s 3D modely obou kuřátek z TRELLIS. Kuřátko se otáčí do všech stran, barvy jsou ale tmavší než u předlohy a neumí mrkat. Do vydané hry ho pustit nejde kvůli licenci, slouží jen k rozhodnutí o T5. |
| 2026-12-29 | Zvuky: balíčky Kenney mají licenci CC0, smí se vydat i bez uvedení autora. Na Freesound má každý zvuk vlastní licenci (CC0, s uvedením autora, nebo nekomerční), musí se kontrolovat po jednom. |
| 2026-12-29 | Zadní část 3D kuřátka je tmavá ze dvou důvodů: samotný obrázek na modelu je vzadu tmavý a zkušební louka k tomu zadní stranu ještě přistiňuje. Demo TRELLIS umí vzít i víc obrázků najednou, třeba zepředu a zezadu. S více obrázky to zatím nikdo nezkoušel. |
| 2026-12-29 | Licence nástrojů na 3D: Hunyuan3D 2 od Tencentu v EU vůbec neplatí. Step1X-3D a MV-Adapter jsou Apache 2.0, ale instalují nvdiffrast, jehož licence komerční použití nedovoluje. |
| 2026-12-29 | Licence Stable Fast 3D (Stability AI): zdarma do příjmu 1 milion dolarů ročně, výsledky patří tomu, kdo je vytvořil. Ke stažení je potřeba souhlas s podmínkami na Hugging Face. Nezkoušeno. |
| 2026-12-29 | TripoSG podrobně: model i kód MIT, rozpoznání obrázku (DINOv2) Apache 2.0. Omezené jsou jen dva volitelné doplňky, odstranění pozadí a zrychlené dopočítání tvaru, a ty nepoužíváme. nvdiffrast nepoužívá. Umí jen tvar bez barev. |
| 2026-12-29 | Meshy (placené): 420 Kč za měsíc při měsíční platbě, 1000 kreditů, jeden model z obrázku stojí 20 až 25 kreditů. V placeném tarifu smí být model v komerční hře a patří autorovi, umí víc pohledů najednou. Modely z tarifu zdarma mají jinou licenci a s barvami se stáhnout nedají. |
| 2026-12-29 | Podmínky Google pro obrázky z aplikace Gemini i AI Studia: Google si vytvořený obsah nepřivlastňuje. Komerční použití výslovně nepovolují ani nezakazují. Platí zákaz používat výsledky k vývoji modelů AI, výroba 3D modelu pro hru to podle nás není. |
| 2026-12-29 | Web Kenney odmítá automatické stahování. Tytéž balíčky má Kenney pod svým účtem i na OpenGameArt, licence CC0 je potvrzená na stránce i v balíčku. Zpěv ptáků „Birds and Wind“ od Spring Spring má také CC0. |
| 2026-12-29 | TripoSG běží na vývojovém počítači bez grafické karty. Se 4 vlákny trvá jeden krok asi 50 s při 1024 bodech a asi 108 s při 2048. Žádný tvar zatím nedokončil, zkouška se přerušila na 5. kroku z 15, o kvalitě proto nic nevíme. |
| 2026-12-29 | Obarvení modelu promítnutím obrázku zepředu, z boku a zezadu (`temp/triposg/obarvi.py`) funguje. Na zkušebním modelu z TRELLIS vyšla záda stejně světlá jako předek. |
| 2026-12-29 | Úprava obrázků: volný editor FLUX.2 klein 4B (Apache 2.0) na Hugging Face odstranil červenému kuřátku brýle a batoh za 7 s a podoba zůstala (`temp/bez-batohu/red_ciste.png`). Limit zdarma vystačil na jeden obrázek za den. Oficiální stránka Qwen-Image-Edit-2511 zdarma nejde, chce delší výpočet, než je dovoleno. |
| 2026-12-29 | Meshy podle vlastního ceníku: Pro 420 Kč za měsíc, 1000 kreditů, stahování bez omezení. Podle ceníku pro programy stojí model s barvami 30 kreditů, kostra 5 a jeden pohyb 3. Automatická kostra je jen pro dvounohé postavy podobné člověku a čtyřnohá zvířata, ptáci uvedení nejsou. Modely z placeného tarifu patří zákazníkovi a mají jít stáhnout i po skončení předplatného. Modely vyrobené přes program se ale mažou po 3 dnech, stahovat hned. Peníze se nevracejí. |
| 2026-12-29 | Tripo (druhá placená možnost): oficiální ceník a podmínky se nepodařilo otevřít, cena ani licence proto nejsou ověřené. |
| 2026-12-29 | TripoSG dokončil tvar červeného kuřátka z jednoho obrázku (15 kroků, 1024 bodů, asi 20 minut, 4 vlákna). Kvalita je dobrá: čistý obličej, šátek, křídla, nohy i ocásek. Kvůli kuřátku není potřeba platit Meshy. |
| 2026-12-29 | Stačí jeden obrázek zešikma: najde se úhel, ze kterého tvar sedí na obrázek (shoda obrysu 94 %), a barvy se promítnou. Druhý bok se zrcadlí a záda se domalují, jsou stejně světlá jako předek. Dělá to `tools/build_chick_model.py` za půl minuty. |
| 2026-12-29 | Hra s 3D kuřátkem a novou loukou běží na vývojovém notebooku asi 120 snímků za sekundu v okně 1280 × 720. Na telefonu neměřeno. |
| 2026-12-29 | Hudba „COTTAGECORE“ (lindseysewell, Freesound 512929) má na své stránce licenci CC0. Ve hře je zmenšená verze volně dostupná na stránce, plná kvalita chce účet. |
| 2026-12-29 | Červené kuřátko: „divné peří“ vpravo od zobáku byly zbytky barev na straně, kterou předloha neukazuje. Pravá půlka zobáku i šátku se teď zrcadlí z levé a tvář se domaluje. Ocásek se při chůzi kroutil, protože jeho horní část držela na kosti hlavy, teď drží celý jen na své. |
| 2026-12-29 | Zkouška `temp/veverka-3d`: z běžící veverky v `kuratka/uploaded/veverka.jpeg` (jen asi 170 bodů na šířku) vyrobil TripoSG čistý tvar se čtyřmi oddělenými nohami a volným ocasem za 25 minut na 4 vláknech. Malá předloha tvaru nevadí, TripoSG si obrázek stejně zmenší na 224 bodů. Barvy jsou ale zblízka měkké. |
| 2026-12-29 | 3D veverka: tvar sedí na obrázek na 94 % při pohledu asi 31° od boku. Druhý bok je zrcadlově, zbytek domalovaný, světlost boků, zad a zadku se liší nejvýš o 8 %. Čumák a pusa se musely posunout na osu, jinak byly zepředu dvakrát. |
| 2026-12-29 | 3D veverka má 12 tisíc trojúhelníků, 13 kostí (ocas ze čtyř) a soubor má 1,1 MB. Hlava nemá na ocas žádný vliv. Model se načte v Godotu 4.8 a zkušební pózy v něm fungují. Ve hře běží na vývojovém notebooku 110 až 138 snímků za sekundu na celé obrazovce, na telefonu neměřeno. O použití ve hře rozhoduje T15. |
| 2026-12-29 | Domeček zblízka: Real-ESRGAN (kód i model BSD-3) zvětšil obrázek domečku na dvojnásobek na vývojovém počítači bez grafické karty asi za 2 minuty, obrysy zůstaly ostré. FLUX.2 klein upravil fotografii, na druhý obrázek už denní limit zdarma nestačil. |
| 2026-12-29 | Úvod s líhnutím trvá bez zásahu hráče asi 70 vteřin (od H138 asi 95, s ťukáním asi 60). Na vývojovém notebooku běží v okně 1920 × 1003 asi 70 snímků za sekundu, na telefonu neměřeno. |
| 2026-12-30 | Pravidla Google Play a co z nich plyne pro Kuki jsou ověřená a sepsaná v [release-google-play.md](release-google-play.md). |
| 2026-12-30 | Bezplatný limit FLUX.2 klein na Hugging Face byl vyčerpaný hned při prvním pokusu. Předlohy vlka, medvěda a mámy proto vznikly výřezem a skládáním z obrázků zadavatele a zvětšením přes Real-ESRGAN. |
| 2026-12-30 | Freesound a OpenGameArt v `robots.txt` zakazují automatické agenty a BigSoundBank strojové stahování. Zvuky pro levely 3 a 4 proto stojí na nahrávkách CC0 z Wikimedia Commons a archive.org, na balíčku Kenney a na vlastních skriptech. |
| 2026-12-30 | V úsporném režimu (procesor na 600 MHz) trvá výpočet jednoho 3D tvaru asi hodinu, v běžném 20 až 25 minut. |
| 2026-12-30 | První zkouška na telefonu (nejspíš Pixel 10): tráva a kytky překrývaly domeček, strom u veverky, kameny, schránku i myšku v pavučině. Godot 4.8 totiž ve výchozím nastavení vypíná předběžné kreslení hloubky pro karty PowerVR, Mali, Adreno a Apple. Když se na počítači vypne stejně, vypadá hra jako na telefonu, na všech čtyřech mapách, při líhnutí i v závěru. S prázdným seznamem je obraz na počítači do bodu stejný jako dřív (29 snímků). Na skutečném telefonu oprava zatím ověřená není. |
| 2026-12-30 | Co dalšího má Godot 4.8 pro mobily jinak: stíny a světlo počítá hruběji, to se nás netýká, hra nic osvětleného ani vržené stíny nemá. 51 větších obrázků je na telefonu v jiném úsporném formátu (ETC2 místo S3TC), drobné rozdíly v barvách jsou možné. |
| 2026-12-30 | Nový vzhled krajiny se na počítači kreslí správně i přes OpenGL ES 3.2, které používají telefony (7 míst na čtyřech mapách). Předběžné kreslení hloubky (T26) potřebuje dál: bez něj tráva zase překryje domeček a schránku. Na telefonu neověřeno. |
