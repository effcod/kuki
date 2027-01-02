# Náměty: víc svobody a zábavy

> **Od 31. 12. 2026 platí nový směr (H600).** Plán verzí od 0.3.0 je v [roadmap.md](roadmap.md) a má přednost před vším níž.
> Tabulka verzí, téma 0.3.0, otevřený svět a cesta k 1.0 v tomhle souboru už neplatí. Ostatní náměty zůstávají jako zásobník:
> které se nedělají a které se odkládají, říká [roadmap.md](roadmap.md#co-s-dosavadními-náměty).

Co se schválí, dostane číslo v [decisions.md](decisions.md) a krátké zadání ve [specs/](specs/). Hotový námět odsud zmizí.
Kam hra míří a v jakém pořadí, říká [roadmap.md](roadmap.md). Předchozí směr z 30. 12. 2026 je v oddílu [Otevřený svět a cesta k 1.0](#otevřený-svět-a-cesta-k-10).

| Verze | Co | Stav |
|---|---|---|
| **0.2.0** | ovládání, rada kam dál, dva jazyky a připomínky z telefonu ([zadání 040 až 053](specs/)) | hotovo, [přehled níž](#co-je-v-020) je to, co se do ní nevešlo |
| **0.3.0** | sytá louka a první mávnutí ([zadání 060 až 067](specs/)) | hotová ke hraní, [co se odložilo](#odloženo-z-plánu-030) |
| **0.3.1** | hrabání všude, jedno bílé pírko a opravy po hraní ([zadání 068 až 072](specs/)) | hotová ke hraní, [rozhodnutí](decisions.md#verze-031-hrabání-všude-a-opravy-po-hraní) |
| **0.3.2** | opravy po hraní: kmeny, kameny, voda pro veverku, pavučina a přeskočení přivítání ([zadání 073 až 078](specs/)) | hotová ke hraní, [rozhodnutí](decisions.md#verze-032-opravy-po-hraní) |
| bez verze | [zvířátka žijí vlastním životem](#hlavní-téma-030-zvířátka-žijí-vlastním-životem), k tomu N55, N56, [N59](#k-n59-pavouk-kuřátko-zamotá-a-myška-ho-vysvobodí) a N61; z [doplnění](#doplnění-po-srovnání-s-jinými-hrami) body 1, 2 a 6 | původní téma 0.3.0 (H421), nahradila ho sytá louka (H600) |
| **0.4.0, 0.5.0 a 1.0** | [mapa světa, nové schopnosti, zmrzlý kraj a první bratr](#pořadí) | směr rozhodnutý (H424), podoba z větší části návrh AI |
| bez verze | ostatní náměty v tomhle souboru | k probrání |

**Už ve hře je:** kuřátko se baví samo, píp s odpověďmi, motýl z květin a lucerna ([032](specs/032-lively-meadow.md)),
duhová žížalka ([031](specs/031-rainbow-worm.md)), kopání do oříšků (H317), tráva se před kuřátkem rozhrne (H363),
myška a pavouk ve 3D (H400), myška, která v levelu 2 žije po svém (H401), celá hra anglicky ([047](specs/047-two-languages.md)),
věci, které si kuřátko vezme do křídla ([043](specs/043-things-in-hand.md)), mávnutí za letu a bílé pírko ([064](specs/064-wing-flap.md),
[071](specs/071-one-white-feather.md)), žížalky kdekoli v trávě a v kmenech ([068](specs/068-dig-in-grass.md), [063](specs/063-logs-and-rainbow-worms.md)),
broučci ([067](specs/067-beetle.md)) a noc, ve které se nemusí spát ([061](specs/061-night-without-sleep.md)).

Značky v tabulkách:

- **♥** líbí se zadavateli už teď
- **★** doporučuje AI, hodně zábavy za málo práce
- Náročnost: **snadné** (desítky minut práce AI), **střední** (hodiny), **náročné** (půl dne a víc). Je to hrubý odhad bez zkoušení a schvalování vzhledu.
- Kdy: číslo verze, **0.3+** znamená „ne v 0.2.0, nejdřív v 0.3“, **–** zatím bez verze.

## Co je v 0.2.0

**Nic z téhle tabulky ve 0.2.0 není.** Úkoly schválil zadavatel (H406), 31. 12. 2026 se ale přesunuly do dalších verzí a jejich zadání jsou v [plans/](plans/README.md).
Které z nich se použijí, které čekají a které se nedělají, říká [roadmap.md](roadmap.md#co-s-dosavadními-náměty).
Hotové části z tabulky zmizely, popis je v zadáních 040 až 053. Kde je v tomhle souboru u námětu napsáno 0.2.0, znamená to jen, že do ní původně patřil.
Čísla a podoba, které nemají vlastní rozhodnutí, jsou návrh AI (H411).

| Část | Co | Podoba | Podklad |
|---|---|---|---|
| 3 | hudba v každém levelu | každá mapa má svou, plynule se prolnou, občas je půl minuty jen příroda | H32 |
| 3 | oslavy | veverka, myška, žába a vlk mají každý svou znělku. Při velkém úspěchu se kamera přiblíží a létají pírka, nejvýš 2 vteřiny. | |
| 3 | viditelný trénink | skok i let mají tři stupně, nový stupeň se oslaví | H29 |
| 3 | vlk odvalí kládu hlavou | tlačí z druhé strany, kuřátka mu pomáhají | H419 |
| 4 | věci na hraní | oříšek, šiška a kamínek jdou postrkovat, odrážejí se a padají do vody. Oříšek a šišku jde vzít a položit. | Z3, N2 |
| 4 | louka se mění | pošlapaná tráva a utržená kytka | N37, N38 |
| 4 | veverka si pamatuje | oříšek, na kterém záleží, a dárek ve schránce | N7, N28, H417 |
| 5 | záchrana druhého kuřátka, déšť a duha | části A, B a D, k tomu společný základ počasí | [N58](#k-n58-záchrana-druhého-kuřátka-déšť-a-nachlazení), H412, H413, H415, H420 |
| 6 | nachlazení a čaj | část C | [N58](#k-n58-záchrana-druhého-kuřátka-déšť-a-nachlazení), H414 |
| 7 | schovávaná | v levelu 4 po útěku medvěda | [N60](#k-n60-hra-na-schovávanou), H416 |
| 7 | žabí kapela | po dokončené písničce je každý leknín tón, žába poslední melodii zopakuje | N18 |
| 7 | pírka sourozenců | louka modré, level 2 bílé, level 3 žluté. Dosáhne na ně jen natrénovaný skok nebo let, doma se připnou k fotografii a sourozenec zapípá. Od 0.3.0 jsou bílá pírka něco jiného: přidávají mávnutí (H652), sourozenec v levelu 2 proto potřebuje jinou barvu. | N53 |
| 7 | poklad v hlíně | šest pokladů, doma jsou vidět na poličce | N54, N30 |
| 7 | Maja čaruje | kámen nadnese kouzlem: méně pokusů, víc energie za pokus, celkem stejně jako Juli | N33 |

## Odloženo z plánu 0.3.0

Při plánování 0.3.0 (1. 1. 2027) odloženo do dalších verzí. Co už číslo má, je jen odkaz.

- houba, která vyhodí (N5), pavučina jako trampolína (N24), praporek doletu (N22)
- druhé bílé pírko hlídá medvěd v 0.4.0 (H740), ostatní bílá pírka až potom (k H656)
- zdřímnutí, když se nic neděje (H611, N86)
- zrušení tréninku opakováním (H651 ho nechává), volné přechody mezi mapami (H606), konec návratu na začátek levelu (H604), viz [roadmap.md](roadmap.md)

| # | Námět |
|---|---|
| N88 | **Lucerna od domečku v křídle.** Zvětší světlý kruh v noci. |
| N89 | **Světluška kamarádka.** Kuřátko jí pomůže a ona mu svítí. Příbuzné je N26. |
| N90 | **Barevná pírka s jinou vlastností** než bílá (H652). Příbuzná jsou pírka rodiny (N53). |
| N91 | **Vlastnosti kuřátek.** Zadavatel si představuje, že každé kuřátko z fotografie něco umí (duhové kouzlí, červené je chytré), v domečku se dají střídat, jedno hráč vede a druhé ho následuje a pomáhá. Rozhodne se při plánování verze se sourozenci. **(AI)** Střídání násobí práci: každé místo musí fungovat pro každé kuřátko. Příbuzné je N67. |

## Hlavní myšlenka

Příběh o hledání rodiny zůstává. Kolem něj je živá louka, kde si dítě může hrát, zlobit, kamarádit se a objevovat.
Nic z toho nemusí. Svoboda tu neznamená velký svět, ale to, že **na malém místě jde skoro na všechno sáhnout a ono to odpoví**.

## Co ve hře teď brání svobodě

| Jak je to teď | Co s tím |
|---|---|
| Zvíře po splnění úkolu skoro nic nedělá: veverka dokola nosí oříšky, žába a lekníny zmlknou. Jen myška už žije po svém. | Dát každému život i po úkolu, viz [téma 0.3.0](#hlavní-téma-030-zvířátka-žijí-vlastním-životem). Žabí kapela je v 0.2.0. |
| Všechno, co jde vzít, je kvůli úkolu. | Přidat pár věcí jen tak na hraní, první jsou v 0.2.0. |
| Pohladit jde jen kuřátko. | Jít za zvířetem a pohladit i je. |
| Schránka ožije až po závěru hry. | Dát jí smysl dřív (N28), je to v 0.2.0. |
| Juli a Maja umějí totéž, náročnost si hráč vybírá zvlášť. | Rozdílné schopnosti jsou důvod hrát podruhé. První kouzlo Maji je v 0.2.0. |

## Je základ dost pevný?

Ano. Pravidla jsou oddělená od obrazu a mají testy, nová mapa i zvíře se přidávají bez přepisování a louka vypadá hezky.
Než se na něj začne stavět, chybí tohle:

| # | Co doplnit | Proč | Kdy |
|---|---|---|---|
| Z1 ★ | **Vyzkoušet hru na telefonu.** | Verze pro Android už je a první dojmy z telefonu opravila 0.1.1 (T26). Chybí pořádná zkouška s dítětem a plynulost na starším telefonu: teprve pak víme, kolik pohybu a zvířat si můžeme dovolit. | co nejdřív |
| Z3 ★ | **Věci, které jde vzít, položit a kutálet.** | Do spadlých oříšků jde dnes jen kopnout (H317). Stojí na tom N2, N7, N23, N38 i N45. | 0.2.0 |
| Z4 | **Společný denní plán a paměť zvířat.** | Udělat jednou a pořádně, další zvíře pak bude jen kus popisu. Paměť se musí i ukládat. Rozvádí to [hlavní téma 0.3.0](#hlavní-téma-030-zvířátka-žijí-vlastním-životem), nálada veverky (N7) přijde už v 0.2.0. | 0.3.0 |
| Z5 | **Společný základ miniher:** pozvání, ukázka, zastavený čas, oslava, odchod. | Druhá a třetí minihra pak bude rychlá. | 0.3+ |
| Z7 | **Žába v pohybu.** | Je poslední zvíře, které je jen nehybný obrázek. Potřebuje vlastní model. | 0.3.0 |
| Z8 | **Zaplnit prázdná místa.** | Uprostřed map už rostou trsy a kytky (H360), dělat se tam ale nedá nic. Je to ideální místo na hračky a minihry. | průběžně |
| Z9 | **Hlasy a hudba.** | Hudba pro každou mapu je v 0.2.0. Potom to chce večerní a veselou na minihry. Hlasy zvířátek můžou namluvit děti (T13). | průběžně |
| Z10 | **Snadné rozšiřování a aktualizace.** | Nové mapy a zvířata s co nejmenším množstvím nového kódu, možná i stahované do hotové hry. Možnosti jsou [níž](#k-z10-jak-hru-rozšiřovat-a-aktualizovat). | 0.3+, otevřené |

## 1. Snadné věci na hraní ♥

| # | Námět | Náročnost | Kdy |
|---|---|---|---|
| N1 ★ | **Všechno odpoví.** Skočíš do louže a cákne to, zaťukáš na strom a veverka vykoukne. | snadné | – |
| N2 ★ | **Kutálení.** Oříšek, šiška a kamínek jdou postrkovat, odrážejí se a padají do vody. | snadné | 0.2.0 |
| N3 | **Zvířata reagují na kuřátko.** Když skočí těsně vedle, leknou se. Když je pohladí, zatancují. | snadné | – |
| N4 ★ | **Každé ráno něco nového.** Déšť a louže, duha, mlha, vítr s listím, spadlé jablko. Po dešti je víc žížalek. Celý popis je [níž](#k-n4-počasí). | snadné, déšť střední | déšť a duha 0.2.0, zbytek po 0.5.0 |
| N5 | **Houba jako trampolína.** Velká houba kuřátko vyhodí výš, než samo doskočí. | snadné | – |
| N6 | **Stopy po noci.** Ráno jsou kolem domečku otisky. Kdo tu byl? Stopy někam vedou a na konci je drobnost. | snadné | – |
| N42 | **Ozvěna a sova.** Na píp odpoví ozvěna v dutém kmeni a v lese a večer sova. | snadné | – |
| N44 | **Blátivé nožičky.** Z hlíny a louží má kuřátko špinavé nohy a dělá stopy, i v domečku. V rybníku se umyje. | střední | – |
| N45 | **Lodičky.** Lístek nebo skořápka položená na vodu odpluje po proudu. | snadné, až bude Z3 | – |
| N46 | **Houpačka na vrbě.** Chytit se větve, rozhoupat se a skočit do jezera. | střední | – |
| N47 | **Padající hvězda.** Večer občas přeletí. Kdo stihne zapípat, najde ráno něco malého. | snadné | – |

## 2. Zvířata si pamatují

Každé zvíře má jen tři nálady: **kamarád**, **v pohodě**, **uražený**. Je to poznat bez čtení: srdíčko, nic, mráček.
Pamatuje si poslední dobrou a poslední špatnou věc. Víc dítě stejně nepozná a my to neuhlídáme.

**N7 ★♥ Oříšek, který spadl veverce** (střední, **0.2.0**, H417). První pokus, na kterém se ukáže, jestli to děti baví:

| Co kuřátko udělá | Co se stane |
|---|---|
| vrátí ho | veverka je kamarádka a ráno je ve schránce dárek |
| vezme si ho a uteče | veverka ho honí a nadává. Je uražená, neradí s drobnostmi a po kuřátku pod stromem hází skořápky |
| dá ho myšce | myška je nadšená, veverka žárlí |
| zahrabe ho do hlíny | za pár dní vyroste malý dub, a to potěší i uraženou veverku |
| jen ho kutálí kolem | veverka se přidá a je z toho honička |

**Usmíření:** vrátit oříšek, přinést kytku nebo pohladit. Do druhého rána to zvíře přejde samo.

| # | Další námět | Náročnost | Kdy |
|---|---|---|---|
| N8 | **Myška** kamarádka nosí kuřátku drobnosti, uražená mu schová, co si odložilo. | střední | 0.3.0 |
| N9 | **Pavouk** kamarád nechá kuřátko skákat na pavučině. Kdo mu ji schválně trhá, toho na chvíli přilepí. | střední | 0.3.0 |
| N10 | **Žába** kamarádka zpívá s kuřátkem, uražená ho postříká. | snadné | 0.3.0 |
| N11 | **Prosba navíc.** Zvíře občas něco chce (kytku, listí do pelíšku). Splnit to jde víc způsoby a nemusí se. | střední | – |

### Aby to nerozbilo příběh

1. **I uražené zvíře v příběhu pomůže**, jen to dá najevo. Veverka se otočí zády, ale pařez otevře.
2. **Věci do příběhu** (dřívko, srp, klíč, prut, píšťalka) nejde ukrást, darovat ani ztratit.
3. **Nic se nepokazí napořád.** Nejhorší trest je legrace a uražené zvíře do druhého rána.
4. **Příběh nikdy nečeká na zábavu.** Žádná minihra ani přátelství nejsou podmínka, abychom šli dál.
5. **Zlobit se smí a je to vtipné**, pomáhat se ale vyplatí víc.

## 3. Denní režim zvířat ♥

Patří do 0.3.0. Jak mají zvířata žít, reagovat a pamatovat si, rozvádí [hlavní téma 0.3.0](#hlavní-téma-030-zvířátka-žijí-vlastním-životem).

| # | Zvíře | Ráno | Přes den | Večer |
|---|---|---|---|---|
| N12 ★ | veverka | pije z korýtka (už umí) | sbírá oříšky, občas jeden zahrabe a zapomene kam | zaleze do dutiny |
| N13 | myška | uklízí hnízdo | hledá semínka, hraje si ve vysoké trávě | vrátí se do hnízda |
| N14 | žába | sluní se na leknínu | loví mouchy | zpívá |
| N15 | pavouk | opravuje síť | spí | uplete do sítě obrázek toho, co dnes kuřátko dělalo |
| N16 | vlk | obchází les | spí v pelíšku u domečku (už umí) | vyje a ostatní se přidají |

**Realisticky:** nemusíme počítat, co zvířata dělají na mapě, kde kuřátko není. Stačí je při příchodu postavit tam,
kam podle hodiny patří. Vypadá to stejně a telefon to unese.

Dražší je pohyb. Kostru a animace mají kuřátka, veverka, vlk, medvěd, máma, myška a pavouk. Žába je jeden obrázek.
Proto začít veverkou a myškou.

**N17 Zvířata mezi sebou** (náročné, **0.3.0**): myška si půjčí oříšek a veverka ji honí, žába vyleká pavouka, všichni se bojí vlka,
dokud jim kuřátko neukáže, že je hodný. Stačí 4 až 6 připravených scének, které se občas samy stanou.

## 4. Louka se mění a zase doroste ♥

Zvířata žijí svým režimem, louka taky. Je vidět, kudy kuřátko šlo a co udělalo, a po čase se vše samo vrátí.

| # | Námět | Jak se to obnoví | Náročnost | Kdy |
|---|---|---|---|---|
| N37 ★♥ | **Pošlapaná tráva.** Kudy kuřátko běží, tam se tráva sehne. Kdo chodí pořád stejně, vyšlape si pěšinku. | sehnutá se zvedne asi do minuty, pěšinka zaroste za den až dva | střední | 0.2.0 |
| N38 ★♥ | **Utržená kytka.** Kytka z louky zmizí a kuřátko ji má v zobáčku. Může ji dát zvířeti, donést domů nebo pustit. | druhý den poupě, třetí den kvete | střední | 0.2.0 |
| N39 | **Loužička v důlku.** Po hrabání zůstává hnědá půda ([068](specs/068-dig-in-grass.md)), po dešti by z ní byla loužička. | než půda zaroste | snadné | – |
| N40 | **Kdo louku mění s námi.** Veverka shazuje listí, myška si odnese kytku na hnízdo, vlk vyleží trávu. | stejně jako po kuřátku | střední | – |
| N41 | **Odkvetlé pampelišky.** Kuřátko foukne nebo proběhne, chmýří odletí a jinde vyrostou nové. | samo se to rozrůstá, ale jen do určitého počtu | střední | – |

**Realisticky:** zem je jeden velký namalovaný obrázek, jednotlivá stébla v ní nejsou. Sehnou se proto trsy a na zemi zůstane
stopa v jiném odstínu. Kytky rostou při každé návštěvě na stejných místech, takže si jde snadno pamatovat, která chybí.

**Pravidla:**

- Sehnout jde jen obyčejná tráva a kytky na ozdobu. Vysoká tráva, která zavírá cestu nebo tvoří uličky v levelu 2, dál potřebuje srp. Jinak by šlo projít, kam se ještě nemá.
- Průchod, který kuřátko poseká srpem kvůli příběhu, nezaroste nikdy (H57, H91).
- Vytrhat celou louku nejde, pár kytek vždycky zůstane.
- Dorůstá to, i když je kuřátko jinde. Stačí si pamatovat, kdy se co stalo, a při návratu dopočítat, kolik už narostlo.

## 5. Minihry

Zvíře nad hlavou ukáže míček. Kdo chce, přijde a hraje, kdo nechce, jde dál. Jedna hra trvá nejvýš minutu,
dá se kdykoli odejít, čas i energie stojí a prohra nic nestojí. Pravidla se poznají z první ukázky, bez čtení.

| # | Minihra | Jak se hraje | Na čem staví | Náročnost | Kdy |
|---|---|---|---|---|---|
| N18 ★ | **Žabí kapela** | Každý leknín je jeden tón. Skákáním si dítě hraje vlastní písničku a žába ji zopakuje. | lekníny a tóny už máme | snadné | 0.2.0 |
| N19 ★ | **Oříškový déšť** | Veverka třese stromem, kuřátko chytá oříšky a uhýbá šiškám. | veverka, oříšky | střední | 0.3+ |
| N20 ★ | **Schovávaná s myškou** | Myška se schová ve vysoké trávě, prozradí ji šustění a pískání. Pak se vymění role. Podobná je [N60](#k-n60-hra-na-schovávanou), může mít stejný základ. | tráva s uličkami v levelu 2 | střední | 0.3+ |
| N21 | **Závod s myškou** | Kdo bude dřív u hnízda. Myška běží jen o kousek rychleji než minule kuřátko. | myška už trasu umí | snadné | 0.3+ |
| N22 | **Let na dálku** | Rozběh, let a praporek, kam se doletělo. Zároveň trénink letu. | let a trénink už máme | snadné | 0.3+ |
| N23 | **Oříškový fotbal** | Dokutálet oříšek mezi dva kameny, veverka je v bráně. | potřebuje N2 | střední | 0.3+ |
| N24 | **Trampolína na pavučině** | Skákat výš a výš v rytmu, nahoře sbírat pírka. | pavučina, skok | střední | 0.3+ |
| N25 | **Rybaření jen tak** | Ryby, stará bota, lahev se vzkazem. | prut a chytání z levelu 3 | snadné | 0.3+ |
| N26 | **Světlušky** | Za šera je kuřátko sbírá do lucerny. Plná lucerna o chvíli prodlouží večer. | lucerna, šero | střední | 0.3+ |
| N27 | **Bludiště se srpem** | Vysekat si ve vysoké trávě vlastní chodbičky. Tráva do rána doroste. | srp, dokud je celý | střední | 0.3+ |
| N48 ★ | **Kde je oříšek?** | Veverka schová oříšek pod jednu ze tří skořápek a míchá je. | veverka, oříšek | snadné | 0.3+ |
| N49 ★ | **Cukr, káva, limonáda** | Doplížit se ke spícímu pavoukovi, později k vlkovi. Když otevře oko, musí se stát. | pavouk už spí | snadné | 0.3+ |
| N50 | **Za motýlem** | Běžet a skákat za motýlem a neztratit ho. Dovede kuřátko k něčemu zajímavému. | motýlek z úvodní obrazovky, let | snadné | 0.3+ |
| N51 | **Pírka z polštáře** | Kuřátko skočí na polštář, pírka létají a nesmí spadnout na zem. | domeček | střední | 0.3+ |

## 6. Domeček a sbírání

| # | Námět | Náročnost | Kdy |
|---|---|---|---|
| N28 ★ | **Schránka.** Po závěru hry je v ní pírko od táty, jinak je prázdná. Každé ráno by v ní mohl být dárek od kamaráda nebo prázdná skořápka od uražené veverky. Je to důvod těšit se na další den. | snadné | 0.2.0 |
| N52 ★ | **Domeček na hraní.** Je v něm namalovaná spousta věcí a žádná nic nedělá. Hodiny zakukají, sklenice cinkají, z polštáře létají pírka, v korýtku se dá zobat. Na fotografii každý člen rodiny zapípá svým hlasem. | střední, po jedné věci snadné | – |
| N53 ★ | **Pírka rodiny.** Na každé mapě je schované jedno barevné pírko. Doma se dá k fotografii a ten, komu patří, se na ní rozzáří. Zábava, která připomíná, koho kuřátko hledá. Příběh na ní nestojí. | střední | 0.2.0 |
| N29 ★ | **Zeď vzpomínek.** Hra sama vyfotí hezké chvíle (první let, myška na svobodě, honička s veverkou) a pověsí je vedle rodinné fotografie. Každé dítě má jinou zeď. | střední | – |
| N30 | **Polička na poklady.** Asi 12 drobností ukrytých po mapách, prázdná místa ukazují obrys toho, co chybí. | střední | 0.2.0 |
| N31 | **Zahrádka.** Zasadit, zalít vodou ze zobáčku, za pár dní kytka nebo jahoda k snědku. Celý popis zpívající zahrádky je [níž](#k-n31-zpívající-zahrádka). | střední | po 0.5.0 |
| N32 | **Oblékání.** Čepice z žaludu, věneček, později brýle a batoh (H24). | střední, sedět musí na obou kuřátkách | – |

## 7. S druhým kuřátkem a vlkem

| # | Námět | Náročnost | Kdy |
|---|---|---|---|
| N33 ★ | **Juli vymýšlí, Maja čaruje.** Juli spojí dvě věci v novou (list a dřívko je plachetnička). Maja obarví kytky, nadnese oříšek, nechá vyrůst houbu. Stejná louka se dá projít podruhé jinak. | náročné | kámen 0.2.0, zbytek – |
| N34 | **Hry ve dvou.** Honička, houpačka z klády, jedno kuřátko vysadí druhé nahoru. | střední | – |
| N35 | **Svezení na vlkovi.** Rychlá cesta mezi levely, které už známe. | náročné | do 1.0 |
| N36 | **Slavnost u domečku.** Kdo se skamarádí se všemi, tomu zvířata připraví večer s hudbou a světluškami. | střední | – |

## 8. Nápady zadavatele po zahrání ♥ (2026-12-30)

Zadavatel je chce, do které verze patří, říká sloupec Kdy. Podrobnosti se doladí, až na ně přijde řada.

| # | Námět | Náročnost | Kdy |
|---|---|---|---|
| N54 ♥ | **Poklad v hlíně.** Hrabání občas najde něco zajímavého, třeba poklad. Nález by se hodil na poličku (N30). | střední | 0.2.0 |
| N55 ♥ | **Mámino pírko.** Na začátku občas letí kolem domečku nebo stromu v levelu 1 pírko. Chytit ho jde, jen když kuřátko trénovalo, a vrací se, dokud ho nechytí. Připomene mu maminku: kuřátko je pak smutné, dokud ho hráč nepohladí nebo dokud neusne. | střední | 0.3.0 |
| N56 ♥ | **Druhá veverka a závod o oříšek.** Oříšek občas spadne ze stromu sám a běží pro něj obě veverky. Každé trvá stejně náhodně 20 až 45 vteřin, než si ho všimne. Druhá veverka s ním uteče do vysoké trávy a zmizí. Která přijde pozdě, vrátí se na strom, nebo do trávy. | střední | 0.3.0 |
| N58 ♥ | **Záchrana druhého kuřátka, déšť a nachlazení.** Druhé kuřátko v levelu 3 samo nevyběhne, hlavní ho vysvobodí z roští. Pak se rozprší a obě spěchají domů, jinak druhé onemocní a potřebuje čaj s medem. Vedlejší mise, celý popis je [níž](#k-n58-záchrana-druhého-kuřátka-déšť-a-nachlazení). | náročné, jde po třech krocích | 0.2.0 |
| N59 ♥ | **Pavouk kuřátko zamotá a myška ho vysvobodí.** Kdo u pavouka přijde o poslední srdíčko, zůstane v pavučině a pípá, dokud nepřiběhne myška. Celý popis je [níž](#k-n59-pavouk-kuřátko-zamotá-a-myška-ho-vysvobodí). | střední | 0.3.0 |
| N60 ♥ | **Hra na schovávanou.** V levelu 4 si po útěku medvěda kuřátka hrají na schovávanou v úkrytech z křoví a střídají se. Výhra vrátí jedno srdíčko. Celý popis je [níž](#k-n60-hra-na-schovávanou). | střední | 0.2.0 |
| N61 ♥ | **Myška žije svým životem i na louce.** V levelu 2 už žije po svém (H401). Do levelu 1 si chodí pro spadlé žaludy. Kuřátko jí je může vzít, schovat, nebo odhodit kousek dál. **(AI)** Myšky opravdu žaludy jedí a vysoká tráva mezi levely je už posekaná, takže má kudy chodit. Potřebuje to věci, které jdou vzít a položit (Z3), a denní plán (Z4). Pozor na spor s veverkou, může z něj být hezká honička (N17). Příbuzné jsou N2, N7 a N13. | střední | 0.3.0 |

**K N55:** mámino pírko už visí na trní na začátku levelu 4 ([020](specs/020-feather-and-bear.md)) a kuřátku se nad ním ukáže fotografie
s mámou. Obě chvíle musí ladit dohromady: stejné béžové pírko, stejná fotografie, a v levelu 4 je to pírko druhé, ne to samé.
Ladit musí i s pírky rodiny (N53).

## 9. Nové náměty na cestě k 1.0 (2026-12-30)

Podrobnosti jsou v [otevřeném světě](#otevřený-svět-a-cesta-k-10) a v [hlavním tématu 0.3.0](#hlavní-téma-030-zvířátka-žijí-vlastním-životem).
Tam je i vidět, co řekl zadavatel a co je návrh AI.

| # | Námět | Kdy |
|---|---|---|
| N62 | **Mapa světa.** Jeden malovaný obrázek, kde už kuřátka byla. Neznámá místa jsou pod mraky. | 0.4.0 |
| N63 | **Odbočky a dvě malá místa.** Krtčí chodby a skrytá mýtina, vidět jsou od začátku, projít jde až s novou schopností. | 0.4.0 |
| N64 | **Zmrazení** (Maja). Led na vodě, klouzavý kámen, ztuhlé zvířátko, křehká pavučina. | 0.4.0 |
| N65 | **Rychlé boty** (Juli). Přeběhne po leknínech, rozrazí hromádku, proběhne pastí. | 0.4.0 |
| N66 | **Zmrzlý kraj a první bratr.** Dvě až tři nové mapy, stopa z modrého pírka, protivník, kterému je jen zima, a druhá rodinná fotografie. | 0.5.0 |
| N67 | **Kdo jde na výpravu.** Doma si hráč vybere kuřátka, jedno vede a druhé na tlačítko udělá svou schopnost. | do 1.0 |
| N68 | **Typy zvířátek.** Prosí, hraje si, hlídá, zlobí, radí, jen žije. Další zvířátko je hlavně popis v datech. | první 0.3.0 |
| N69 | **Krtek.** Zlobí, přehrabává a dá kuřátkům mapu na první výpravu. | 0.3.0 |
| N70 | **Kuřátko zlobí hráče.** Hodí žalud do kamery, zaťuká na sklo a tváří se jako by nic. | 0.3.0 |
| N71 | **Vzácné chvilky.** Překvapení, které zvířátko udělá jen občas. | 0.3.0 |
| N72 | **[Hra ve dvou](#hra-ve-dvou-n72).** Zkouška na jedné malé minihře. | 0.3.0 |

## 10. Drobnosti, když se nic neděje (2026-12-31)

Zásobník, ze kterého se vybírá. Do každé verze patří nejvýš jedna až dvě jako výplň, která na ničem nestojí. Čísla jsou od N80, aby se nepletla s čísly verze 0.2.0.
Základ už ve hře je: stojící kuřátko se rozhlédne, protáhne nebo načechrá (H292).

- **(Z)** nápad zadavatele
- **(AI)** doplnila AI

| # | Námět | Náročnost |
|---|---|---|
| N80 | **(Z) Hrabe nožičkou.** Pohyb hrabání kuřátko už umí. | snadné |
| N81 | **(Z) Hodí kamínek po stromu.** **(AI)** Ze stromu spadne oříšek, to už hra umí. Chybí pohyb házení a letící kamínek, další házení je pak levnější. | asi hodina |
| N82 | **(Z) Hodí kamínek po houbě.** **(AI)** Houba se zakývá. Až bude houba ve hře (N5). | asi hodina |
| N83 | **(Z) Hodí kamínek po druhém kuřátku.** **(AI)** To uskočí a hodí zpátky, nikdy to nebolí. | asi hodina |
| N84 | **(Z) Hodí kamínek po ptáčkovi.** **(AI)** Ptáček uletí a sedne si jinam. Ptáčci jsou zatím jen slyšet, musel by vzniknout aspoň jeden, který je vidět. | střední |
| N85 | **(Z) Sněhová koule.** Až bude ve hře sníh ([K N4](#k-n4-počasí)). | čeká na sníh |
| N86 | **(Z) Zdřímne si.** Podoba je v H611: dotykem se hned probudí a rychlejší potom není. | snadné |
| N87 | **(AI) Házení jako činnost hráče.** Hráč sám hodí kamínek a věc odpoví: ze stromu spadne oříšek, houba se rozkývá, sestra ho hodí zpátky. Už to není ozdoba, ale hračka. Chce míření prstem a místo na tlačítku. Hodí se k hrám s rodinou, nebo jako náhrada, kdyby děti nebavil let. | střední až náročné |

**Pořadí při stání (AI):** nejdřív se kuřátko zavrtí, potom udělá lumpárnu, a když se pořád nic neděje, usne.

**Pravidla jsou stejná jako u zlobení (N70):** jen občas a pokaždé jinak, nikdy v napínavé nebo dojemné chvíli, nic se neničí a nikoho to nebolí.
Rada tomu, kdo neví kudy kam, má přednost. První dotyk nebo krok drobnost hned ukončí.

Další sem připisuj, i nápady dětí.

## Hlavní téma 0.3.0: zvířátka žijí vlastním životem

Zadavatel téma navrhl a 30. 12. 2026 schválil jako hlavní pro 0.3.0 (H421), **teď se nedělá**. Rozvádí Z4, N8 až N10 a N12 až N17.
Podobu níže navrhla AI a zadavatel ji odsouhlasil nahrubo, podrobnosti se doladí.

**Myšlenka:** chytře nahrané divadlo, ne simulace. Dítě má zvíře pokaždé zastihnout při něčem jiném a poznat, že si ho všimlo.

| Vrstva | Co dělá | Příklad |
|---|---|---|
| denní režim | kde zvíře je a co tam dělá | žába se ráno sluní, přes den loví mouchy, večer zpívá |
| reakce na okolí | počasí, hluk, kuřátko, ostatní zvířata | v dešti se myška schová pod list, veverka se lekne skoku těsně vedle |
| nálada a paměť | kamarád, v pohodě, uražený | kamarádka veverka přiběhne naproti |
| vzácné chvilky | překvapení, které se stane jen občas | viz níže |

Jakou má náladu kuřátko, napoví i [uprdnutí](#uprdnutí-k-náladám-a-ke-zlobení-n70-030) u N70.

### Vzácné chvilky (N71)

- Vlk se ve spánku rozběhne nožičkami a zakňučí.
- Veverka zapomene, kam zahrabala oříšek, a zmateně hrabe na třech místech.
- Pavouk uplete do sítě obrázek toho, co kuřátko ten den dělalo (N15).
- Myška si zkouší na hlavu čepičku z žaludu.
- Žába zívne a spadne z leknínu.

Další sem připisuj, i nápady dětí.

### Kuřátko zlobí hráče (N70)

Nápad zadavatele z 30. 12. 2026: když se kuřátku chvíli nevěnujeme, udělá něco nám, hráči, a potom se tváří jako by nic, nebo se hrozně směje.
Navazuje na to, že se stojící kuřátko už dnes baví samo (H292). Podrobnosti navrhla AI.

**Poznámka k lumpárně (zadavatel 1. 1. 2027):** v návrhu 0.4.0 chybí nějaká lumpárna nebo póza kuřátka, třeba že hodí kamenem nebo něco provede.
K rozhodnutí při plánování: která, kdo ji spouští a co na ni odpoví svět. **(AI)** Podle rozboru hry ať ji spouští hráč a něco na ni odpoví (kamínek se odrazí a cinkne,
veverka uskočí, žába žbluňkne, z jabloně spadne jablko, viz N87). Dítě ji pak zkouší na všem. Lumpárna, kterou kuřátko dělá samo, je jen na dívání a brzy se okouká.
Nesmí nikomu ublížit, nic pokazit natrvalo ani stát srdíčko. Stačí jedna, dobře udělaná.

| Lumpárna | Co se stane |
|---|---|
| **žalud do kamery** | rozhlédne se, hodí, na obrazovce to ťukne a žalud sjede dolů. Kuřátko si píská a kouká jinam. |
| **zmrazí hráče** (Maja, až bude umět zmrazení) | okraje obrazovky zamrznou, prstem jde led setřít. Kuřátko se směje, až spadne na zadek. |
| **zaťuká na sklo** | přijde úplně blízko, zvětší se, zaťuká zobáčkem a čeká, jestli tam někdo je |
| **mokrá nožka** | na obrazovce zůstane otisk, který pomalu zmizí |
| **dělá sochu** | samo ztuhne, po očku kouká a při prvním dotyku vyprskne smíchy |

- Po lumpárně jde kuřátko **pohladit nebo na něj ťuknout**: ulekne se, že jsme si všimli, a směje se znovu.
- Juli zlobí věcmi a chytře, Maja kouzly.
- Přijde až po delším stání, asi po 20 vteřinách, vždy jiná a nejvýš jednou za herní den. Jinak by brzy omrzela.
- Jen když kuřátku nic nechybí a nehrozí nebezpečí. Kdo stojí, protože neví, co dál, má dostat radu (0.2.0, po 30 vteřinách), a ta má přednost.
- Hra při tom běží dál a první dotyk nebo klávesa lumpárnu hned ukončí. Nesmí vypadat jako porucha: zbytek louky se vždycky hýbe.
- Nic nebere, nic neničí a nikoho nevyděsí, žádná rána ani náhlý křik.

Začít žaludem a ťukáním na sklo. Když se u nich děti zasmějí i potřetí, přidat další.

### Uprdnutí (k náladám a ke zlobení N70, 0.3.0)

**(Z)** Kuřátko si občas uprdne: za ocáskem se udělá zelený obláček a kuřátko se buď zasměje, nebo dělá, že nic, nebo se zastydí.

**(AI)** Reakce napoví, jakou má kuřátko náladu a kdo je poblízku:

| Kdy | Co udělá |
|---|---|
| veselé, nebo je samo | rozesměje se |
| druhé kuřátko nebo zvířátko je blízko | rozhlíží se a dělá, že nic, případně ukáže na druhého |
| u mámy, nebo když na něj zrovna ťukneme | zastydí se a zakryje si oči křídly |

- Obláček odletí s větrem a rozplyne se. Kdo stojí v něm, odskočí nebo si zacpe zobáček, motýl ho obletí.
- Nejspíš po větším jídle, jinak jen občas, nejvýš jednou až dvakrát za herní den. Vzácné je vtipnější.
- Nikdy ne v napínavé nebo dojemné chvíli: u pavouka, při honičce a při přivítání s mámou.
- Zvuk krátký a legrační, víc podob. Nejlepší budou nahrané doma.
- Maja může mít obláček duhový.

### Čeho se držet

- Příběh má přednost: zvíře s úkolem je vždy k nalezení a pomůže.
- Počítá se jen mapa, na které hráč je. Jinam se zvířata při příchodu postaví podle hodiny.
- Radši čtyři živá zvířata než deset, která jen stojí.
- Vzácné chvilky zůstanou vzácné, třeba jednou za dva až tři herní dny.
- Další zvíře má být hlavně popis (data), ne nový kód.

### Na čem to stojí a pořadí

1. Z 0.2.0: společný pohyb zvířat (část 1), nálady veverky (část 4), základ počasí (část 5). Nové modely pavouka a myšky už ve hře jsou (H400).
2. Začít veverkou a myškou na louce, tam se potkají (N61, N12, N13).
3. Potom vlk a pavouk. Žába je zatím jen obrázek a potřebuje nejdřív vlastní model.
4. Nakonec scénky zvířat mezi sebou (N17).

## Otevřený svět a cesta k 1.0

Směr, na kterém se zadavatel s AI domluvil 30. 12. 2026 (H424). **V 0.2.0 se nedělá**, nic s ním ale nesmí být v rozporu.
Až se bude stavět, změní H105, H106 a H108: verze 1.0 už nekončí nalezením mámy. Do té doby platí.

- **(Z)** řekl nebo odsouhlasil zadavatel
- **(AI)** navrhuje AI, doladí se, až na to přijde řada

**Proč:** hra se líbí, ale první hráči říkají, že je krátká a příliš přímočará. Čtyři mapy leží za sebou a v každé je jedna správná cesta.

### Příběh

1. **(Z)** Dnešní čtyři levely zůstanou jako **první kapitola**. Naučí hráče všechno a skončí nalezením mámy.
2. **(AI)** Máma je doma, na fotografii ale pořád někdo chybí. Dá kuřátkům kousek staré mapy a ráno v ní přibude první neznámé místo.
3. **(Z)** Svět se otevře a **cílem verze 1.0 je najít prvního bratra**. Obě kuřátka jsou holky.
4. **(Z)** Další sourozenci přijdou po jednom ve verzích 1.x. **(AI)** Celá rodina i s tátou se sejde ve 2.0.

**(AI)** Závěr s focením zůstane na konci první kapitoly. S bratrem přibude druhá fotografie a zeď se bude postupně plnit.

### Jak svět vypadá

```
                    ? zmrzlý kraj (bratr) ?
                              |
                        zamrzlé jezero
                              |
 domeček a louka ── pavoučí louka ── vlčí les ── medvědí les (máma)
        |                                |
  krtčí chodby                     skrytá mýtina
```

- **(AI)** Svět je složený z malých map a z každé staré vede aspoň jedna odbočka (N63). Do 1.0 přibudou dvě malá místa a jeden nový kraj ze dvou až tří map.
- **(AI)** Odbočky jsou vidět od začátku, jen se jimi ještě nedá projít: voda, hroutící se lávka, zasypaná díra. Dítě si je zapamatuje a s novou schopností se vrátí.
- **(Z) Mapa světa** (N62) ukazuje, kde už kuřátka byla. **(AI)** Je to jeden malovaný obrázek, neznámá místa jsou pod mraky a odkrývají se. Otevře se doma na stěně i cestou.
- **(AI)** Po nalezení mámy vozí vlk kuřátka mezi místy, která už znají (N35). Zpátky se nemusí chodit pěšky.

### Schopnosti, které platí všude

**(Z)** Žádné meče. Duhové kuřátko kouzlí, červené vládne hlavou a rychlostí (N64, N65). **(AI)** Schopností je málo, ale každá funguje na co nejvíc věcí:

| | voda | kámen, kláda | zvířátko | pavučina, past |
|---|---|---|---|---|
| **zmrazit** (Maja) | led, dá se přejít | klouže a snadno se odsune | na chvíli ztuhne a kýchne | zkřehne a rozbije se |
| **rozběhnout se** (Juli, boty) | přeběhne po leknínech, než klesnou | rozrazí hromádku | uteče mu, nebo ho předežene | proběhne, než sklapne |
| **tlačit** | udělá most | uvolní cestu | probudí spáče | zavře ji kamenem |
| **hrabat** | pustí vodu jinam | podhrabe ho | najde mu, co hledá | podleze ji |
| **pískat, pípat** | ozve se ryba nebo žába | spustí ozvěnu | přiběhne, nebo se lekne | přivolá pomoc |

- Každé důležité místo má aspoň dvě řešení, jedno pro Juli a jedno pro Maju (N33). Nikdy se nedá uváznout.
- Zmrazení a rychlé boty najdou kuřátka na první výpravě s mapou od krtka (N69). Každá schopnost má tři viditelné stupně a zlepšuje se používáním.
- Kouzlo stojí energii a samo vyprchá, led třeba po půl minutě.

### Zmrzlý kraj a bratr (AI, N66)

1. **Kraj:** po ledu se klouže, ve sněhu zůstávají stopy, rampouchy zvoní. Místní zvířátka jsou nová, třeba tučňák, sob a sněžná sova. Sníh patří ke společnému základu počasí ([N4](#k-n4-počasí)).
2. **Stopa:** kuřátka najdou modré pírko, potom malé stopy ve sněhu a slyší pípání za ledovou stěnou.
3. **Protivník:** něco velkého, co vypadá strašně, a nakonec je jen samo a je mu zima. Přelstít, zahřát, skamarádit, ne porazit.
4. **Bratr** umí něco, co holky ne, například klouzat po břiše a plavat. S ním jde poprvé pod vodu, a to otevře cestu dál pro verzi 1.1.
5. Jméno a povahu mu vymyslí děti.

### Kdo jde na výpravu

**N67. (Z)** Kuřátek je nakonec pět a ovládat jde nejvýš pár naráz. **(AI)** Doma si hráč vybere, kdo půjde. Jedno kuřátko vede, druhé jde s ním a na tlačítko udělá svou schopnost. Ostatní si doma hrají.

### Plný svět díky pár typům zvířátek

**N68. (Z)** Aby nebyla hluchá místa, stačí několik typů zvířátek a měnit jim vzhled. **(AI)** Typy podle toho, co hráči nabízejí:

| Typ | Co dělá | Příklady |
|---|---|---|
| **prosí** | něco chce a něco za to dá | myška, tučňák, který ztratil rybu |
| **hraje si** | zve k minihře | žába, veverka |
| **hlídá** | nepustí dál, dokud se nepřelstí nebo neuplatí | pavouk, sob na lávce |
| **zlobí** | něco vezme, přehrabe, schová | krtek, druhá veverka |
| **radí** | ukáže směr nebo tajemství | sova, máma |
| **jen žije** | loví, spí, uteče, dá se pohladit | ryby, motýli, ježek |

- Každé zvířátko má k typu jednu věc jen svou: hlas, pohyb nebo legrácku. Pouhé přebarvení děti poznají hned.
- **Pravidlo pro mapu:** kudy se dá jít, tam je na dohled vždycky aspoň jedna věc, která odpoví. Prázdná louka se zmenší, ne ozdobí.
- Typy vzniknou z hotových zvířat a ze společného pohybu z 0.2.0. Další zvířátko má být hlavně popis v datech.

### Volnost, ale vždycky vím, kam jít

- **(Z)** Jasné nápovědy a ukazatele, kam se vydat.
- **(AI)** Na mapě světa je vždy **jeden velký cíl** a nejvýš tři otazníky. Otazník znamená „tady něco je“, ne „tohle musíš“.
- **(AI)** Lehčí hra ukazuje cestu sama. Těžší až na požádání, zapískáním nebo pohledem do mapy.
- **(AI)** Pořadí odboček si volí hráč. Co nejde teď, to jasně ukáže, co chybí: obrázek boty nebo vločky.

### Pro koho

**Hlavní hráč má 8 až 12 let, lehčí hru zvládne dítě od 5 let.** Rozhodla AI z pověření zadavatele 30. 12. 2026 (H422), upřesňuje H1 a H98.

- Těžší hra je ta hlavní: volnější, s většími hádankami, napětím a méně nápovědami. Lehčí je tentýž svět s pomocí.
- Na 13 a 14 let se necílí. Hrát je můžou, ale nic se kvůli nim nemění.
- Na Google Play skupiny 6–8 a 9–12 let (T50, nahradilo T21).
- Hra je skoro bez textu, další jazyky jsou proto levné. Po angličtině jde hlavně o popis v obchodě.

### Pořadí

| Verze | Co | Jak poznáme, že to stojí za to |
|---|---|---|
| 0.2.0 | [beze změny](#co-je-v-020) | které hry si děti pustí podruhé |
| 0.3.0 | [zvířátka žijí vlastním životem](#hlavní-téma-030-zvířátka-žijí-vlastním-životem), první typy, krtek; z [doplnění](#doplnění-po-srovnání-s-jinými-hrami) body 1 (lehčí hra nevrací na začátek levelu), 2 (zkouška [hry ve dvou](#hra-ve-dvou-n72)) a 6 (Windows a ostřejší obrázky) | na louce si hrají i bez úkolu |
| 0.4.0 | mapa světa, krtčí chodby, skrytá mýtina, zmrazení a boty; z [doplnění](#doplnění-po-srovnání-s-jinými-hrami) bod 3 (mapa ukazuje, kde kuřátko je) | **zkouška celé myšlenky:** děti se samy vracejí na stará místa a zkoušejí, co kde jde |
| 0.5.0 | zmrzlý kraj a bratr | dojdou k němu bez rady dospělého |
| potom | minihry, ladění s dětmi, zkoušení na telefonech, 1.0.0 | |

Když 0.4.0 děti nezaujme, kraj se nestaví a hledá se proč. [Zahrádka](#k-n31-zpívající-zahrádka) (N31) a zbytek [počasí](#k-n4-počasí) se posouvají za bratra, sníh jde s ním.

### Co na to hra potřebuje

- **Přechody** dnes vedou jen vlevo a vpravo, odbočky potřebují i nahoru a dolů.
- **Postup** je psaný pro čtyři levely za sebou a pro dvojici Juli a Maja. Potřebuje úkoly, které jdou plnit v libovolném pořadí, a víc kuřátek.
- **Uložené hry:** kdo už našel mámu, pokračuje rovnou do otevřeného světa.
- **Průchod testem** musí ověřit, že v žádném pořadí nejde uváznout.

### Co se dělat nebude

- jeden obrovský svět bez přechodů, meče, čísla a úrovně postav, seznam úkolů k odškrtání
- víc než jeden nový kraj před 1.0

### Otevřené otázky

- Jak se jmenuje první bratr a co umí? Nejlepší je zeptat se dětí.
- Co na modré pírko ze zmrzlého kraje, když se modré najde už v 0.2.0 na louce? **(AI)** Pírko na louce ho má připomenout a tady se vysvětlí, komu patří.
- Smí se do zmrzlého kraje dřív než po nalezení mámy? **(AI)** Ne, první kapitola tak zůstane jednoduchá.

## Doplnění po srovnání s jinými hrami

Zadavatel 30. 12. 2026 odsouhlasil body 1 až 5, které vyšly ze srovnání Kuki s patnácti jinými hrami, a přidal bod 6. **V 0.2.0 se nic z toho nedělá** (H505).

| # | Co | Kdy | Proč |
|---|---|---|---|
| 1 | **Lehčí hra nevrací na začátek levelu.** Kdo přijde o všechna srdíčka, krátce se lekne a pokračuje poblízku s tím, co už udělal a našel. Těžší hra beze změny. Mění H245 a H246 jen pro lehčí hru. | 0.3.0 | u čtyř z pěti podobných her prohrát nejde |
| 2 | **Zkouška hry ve dvou** na jedné malé minihře, [víc níž](#hra-ve-dvou-n72) | 0.3.0 | žádná z pěti podobných her to neumí, z deseti nejhranějších aspoň pět |
| 6 | **Verze pro Windows a ostřejší obrázky** na velké obrazovce, víc níž: [Windows](#verze-pro-windows-030), [ostrost](#ostrost-na-velké-obrazovce-030) | 0.3.0 | na počítači je hra jen pro Linux, který doma skoro nikdo nemá |
| 3 | **Mapa světa ukazuje, kde kuřátko je** | 0.4.0 | jedné podobné hře to recenze přímo vytýkají, u další vadilo, že mapu nemá |
| 4 | **Verze 1.0 má vydržet 2 až 3 hodiny** včetně prvního bratra | 1.0.0 | podobné hry trvají většinou 2 až 5 hodin. Radši kratší a plná než dlouhá a prázdná. |
| 5 | **Krátké video ze hry**, klidně s lumpárnami kuřátka ([N70](#kuřátko-zlobí-hráče-n70)) | před 1.0.0 | jedné podobné hře nejvíc pomohla ukázka zdarma a první video |

### Hra ve dvou (N72)

Příbuzný námět je N34, hry s druhým kuřátkem.

- **(Z)** Zadavatele láká spojení dvou zařízení, stačí v jedné místnosti.
- **(AI)** Pravidla minihry budou jednou, ať druhý hráč sedí vedle nebo má vlastní telefon. Druhý hráč vede druhé kuřátko a může mít jinou náročnost.

| Krok | Jak | Co to stojí |
|---|---|---|
| 1. zkouška, 0.3.0 | jedno zařízení a minihra na jedné obrazovce: na počítači každý svou část klávesnice, na tabletu každý svou polovinu | nic nového, hra zůstane bez sítě |
| 2. když to děti baví | dva telefony nebo počítače na stejné domácí Wi-Fi nebo na hotspotu jednoho z nich, bez internetu a bez serveru | oprávnění k síti a zkoušení na dvou telefonech. **(Z)** Oprávnění nevadí, když hře prospěje. Mění to T6 a popis hry: internet dál není potřeba, síť jen pro hru ve dvou. |

- **Síť umí Godot sám**, na Androidu ale potřebuje [oprávnění INTERNET](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html), i když se hraje jen doma. Dnes hra nechce žádné.
- Od Androidu 17 se aplikace, které na něj cílí, musí [zeptat na přístup k místní síti](https://developer.android.com/privacy-and-security/local-network-permission).
- **Bluetooth ne:** Godot ho neumí bez cizího doplňku a Google Play má pro dětské aplikace [zvláštní pravidla](https://support.google.com/googleplay/android-developer/answer/9893335?hl=en).
- **Přes internet ne:** v praxi je potřeba server, který hráče propojí, a u dětí ochrana před cizími lidmi.
- Žádný chat ani jména přes síť. Druhé zařízení se připojí tím, že na obou děti vyberou stejný obrázek.

### Kde hru nabídnout

**(Z)** Nejdřív obsah a hratelnost, další systémy se dají přidat časem. Verze 1.0 i všechny další budou zdarma.

| Kam | Kdy |
|---|---|
| Android, telefon i tablet | hlavní už teď |
| Linux | už teď |
| Windows | od 0.3.0, ke stažení zdarma na GitHubu, případně na itch.io |
| prohlížeč | finální 1.0, dřív se nezkouší. Zvuk tam nikdo nezkoušel: hlasitost hudby, ptáků a smyček (`LoopPlayer`) je na prohlížeč připravená, volání zvířat ze strany ale asi bude uprostřed. |
| Steam **(AI)** | nejdřív kolem 1.0, podle zájmu. Za hru se platí [100 dolarů](https://partner.steamgames.com/doc/gettingstarted/appfee), které se u hry zdarma nevrátí. |
| iPhone a iPad | 2.0, když bude mít hra úspěch. Apple chce [99 dolarů ročně](https://developer.apple.com/support/compare-memberships/) a sestavit hru jde [jen na Macu](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_ios.html). |

### Verze pro Windows (0.3.0)

- Vydání na GitHubu sestaví i Windows, stejně jako Linux a Android. Chybí k tomu jen oficiální šablona Godotu.
- Vyzkoušet na skutečném počítači s Windows: spuštění, varování před neznámým programem, zvuk, ukládání, česká jména, klávesnici a víc velikostí obrazovky.
- **(AI)** Přepnutí okna a celé obrazovky, ovladač, když je připojený. Popis v README i ve vydání.

### Ostrost na velké obrazovce (0.3.0)

Hra už dnes kreslí v plném rozlišení obrazovky, 1280 × 720 v nastavení je jen základ pro velikost tlačítek. Neostré jsou na velké obrazovce některé **obrázky**, protože jsou malé.
Spočítáno z velikosti obrázků a vzdálenosti kamery, na snímcích to ještě nikdo neporovnal:

| Obrázek | Kolikrát se roztáhne na 1080p | na 4K |
|---|---|---|
| domeček | vejde se bez roztažení | asi 1,5× |
| dub, vrba, smrk, kláda | asi 1,5× až 1,7× | asi 3× |
| bříza | asi 2,2× | asi 4,5× |

Bříza má navíc mezi větvemi zbytky bílého papíru a díru v kmeni, chce nový výřez z původního listu ([073](specs/073-hollow-log-and-stump.md)).

- **(AI)** Udělat větší obrázky věcí, které jsou pod dvojnásobkem rozlišení 1080p, hlavně stromů. Vzhled se nemění, jen ostrost. Nejdřív zjistit, jestli jsou větší předlohy.
- Telefon dostane menší obrázky jako dnes, ať nepřibude paměť. Zmenšení má Godot umět při exportu, ověřit.
- Slabší počítač s velkou obrazovkou: změřit 1440p a 4K, a když nestíhá, kreslit krajinu v nižším rozlišení a tlačítka ostře.

## K N4: počasí

Námět zadavatele z 30. 12. 2026 pro některou z dalších verzí (každé ráno něco nového), **teď se nedělá**. Společný základ je rozhodnutý (H420), zbytek přijde podle [cesty k 1.0](#pořadí) až za prvním bratrem, sníh s ním. Déšť, cesta domů a duha vzniknou už v 0.2.0 ([N58](#k-n58-záchrana-druhého-kuřátka-déšť-a-nachlazení)).

- **(Z)** řekl zadavatel
- **(AI)** navrhuje AI, potvrdí se, až se to bude dělat

Co má přibýt:

- **(Z)** Sníh, velký vítr a podobně. Počasí se má řešit jako celek, ne každé zvlášť.
- **(AI)** 0.2.0 k tomu připraví základ: jedno místo, které ví, jaké je počasí a jak je silné. Další druh se k němu jen přidá.

| Počasí | Co by dělalo (AI) |
|---|---|
| sníh | louka zbělá, kuřátko za sebou nechává stopy, voda u břehu zamrzne jen na pohled, z peří se sníh oklepe, jde koulet sněhová koule |
| velký vítr | tráva a stromy se ohýbají, létá listí, let po větru je delší a proti němu kratší, ze stromu padá víc oříšků |
| mlha | je vidět jen kousek, zvířata jsou hlavně slyšet, píp a odpovědi pomáhají najít cestu |
| déšť | louže, do kterých jde skočit, víc žížalek |

Na co myslet (AI):

- Počasí nikdy nezavře cestu v příběhu ani nevezme srdíčko. Prudký déšť z [N58](#k-n58-záchrana-druhého-kuřátka-déšť-a-nachlazení) je výjimka jen tím, že kuřátka spěchají.
- Nejdřív, než se začne: kdy smí které počasí přijít. Sníh uprostřed zelené louky potřebuje důvod, třeba zimu jako období po konci příběhu.
- Sníh mění vzhled všech map, stromů, domečku i vody. Je to nejpracnější část a na telefonu nejdražší na kreslení.
- Zvířata by na něj měla reagovat: medvěd v zimě spí, veverka má zásoby, žába není.
- Zpívající kytky ([N31](#k-n31-zpívající-zahrádka)) ve sněhu nesmějí uschnout.

## K N31: zpívající zahrádka

Námět zadavatele z 30. 12. 2026 na hrubo, **teď se nedělá**. Podle [cesty k 1.0](#pořadí) přijde až za prvním bratrem. Než na něj přijde řada, probere se podrobněji.
Zadavatel ho napsal k N32 (oblékání), popisem patří k N31 (zahrádka).

- **(Z)** řekl zadavatel
- **(AI)** poznámka nebo návrh AI, zadavatel ho ještě neviděl jako rozhodnutí

### Semínko a sázení

- **(Z)** Semínko si kuřátko vyslouží v nějaké hře, třeba ve [schovávané](#k-n60-hra-na-schovávanou) (N60) nebo v dalších plánovaných.
- **(Z)** Zasadí se do záhonku, kde jsou žížalky, kdekoli ve hře. O žížalky z toho záhonku tím kuřátko přijde.
- **(AI)** Záhonky od 0.3.0 ve hře nejsou, žížalky jsou kdekoli v trávě ([068](specs/068-dig-in-grass.md)). Sázelo by se tedy do hnědé půdy.
- Náhrada, kterou k tomu zadavatel chtěl, už ve hře je: broučci běhají po cestě ([067](specs/067-beetle.md)) a v kmenech a pařezech
  jsou žížalky ([063](specs/063-logs-and-rainbow-worms.md)).

### Kytka

- **(Z)** Pokaždé má jinou barvu a je jich několik tvarů.
- **(Z)** Bude umět zpívat: když kuřátko zazpívá, odpoví. Nejdřív zpívá jen málo, později nějakou krásnou melodii.
- **(Z, jen nápad)** Některá by mohla ve tmě svítit.
- **(Z)** Kuřátko může kdykoli vykopat i živou kytku, třeba když najde nové semínko a chce změnu.

### Zalévání

- **(Z)** V těžší hře kytka po 5 dnech bez zalití uvadne a po dalších 3 dnech uschne. Suchou jde jen vyhrabat a hledat nové semínko.
- **(AI)** V lehčí hře bez zalití jen přestane růst a zpívat a počká, neuschne nikdy.

### Na co myslet (AI)

- Hrabat se dá všude v trávě, kdo kousek osází, o jídlo na mapě nepřijde. Kolik se toho smí osázet, se přesto musí omezit.
- Den má od 0.3.0 i s nocí deset minut, 5 dní je tedy asi 50 minut hraní, kdo chodí spát, má je kratší. Vadnutí musí být vidět předem.
- Barvy, tvary, stáří a poslední zalití se ukládají a dopočítají, i když je hráč na jiné mapě.

### Otázky, až na to přijde řada

| Otázka | Navržená odpověď |
|---|---|
| Která hra dává semínko? | Každá minihra občas, schovávaná jistě při první výhře dne. |
| Čím kuřátko „zazpívá“? | Pípnutím, tlačítko už na to je. |
| Kdy se kytka naučí krásnou melodii? | Zhruba po čtyřech dnech, kdy je zalitá. Každý tvar má svou. |
| Zpívají kytky spolu? | Ano, blízké se sladí do jedné písničky. Důvod mít jich víc. |
| Které svítí? | Jeden vzácný tvar. Večer by kolem něj mohli lézt broučci, dnes jsou venku jen ve dne. |
| Vrátí se po vykopání žížalky? | Ano, druhý den ráno. |

## K N58: záchrana druhého kuřátka, déšť a nachlazení

**Staví se v 0.2.0** (H412 až H415): části A, B a D společně, část C hned po nich. Mění H75, H125 a [zadání 013](specs/013-second-chick.md).
Zadavatel schválil celý popis i s návrhy AI, podrobnosti se doladí po zahrání. Kde je Maja, platí to pro lehčí hru, kde Juli, pro těžší (H340).

- **(Z)** řekl nebo odsouhlasil zadavatel
- **(AI)** navrhla AI, zadavatel schválil

### A. Schované kuřátko v levelu 3

- **(Z)** Druhé kuřátko je v roští. Hraje-li se za Maju, jednou vykoukne a potom už při průchodu jen pípne. Hraje-li se za Juli, neukáže se nikdy, jen pípá.
- **(Z)** Pípání je i vidět: kuřátko, které hledá, má nad sebou otazník, nebo se zatřese keř. Nad keřem žádná bublina není, bylo by to moc snadné.
- **(AI)** U Maji obojí, u Juli jen zatřesení keře.
- **(Z)** Samo už nevyběhne. Po osvobození vlka ho hlavní kuřátko vysvobodí zobáčkem: **(AI)** odtáhne tři větve. Srp v tu chvíli už nemá.

### B. Déšť a cesta domů

- **(Z)** Po vysvobození se postupně zhorší počasí a hodně prší. Obě pípají a ukazují, že chtějí domů spinkat. Pohyb stojí 1,5× víc energie (odhad), **(AI)** za Maju 1,25×.
- **(AI, odsouhlaseno)** Čas na cestu běží až od začátku deště, ne podle denní doby. Prší jen jednou a bez hromů.
- **(Z)** Stihnou domeček v levelu 1: vyspí se do rána. **(AI, odsouhlaseno)** Ráno je odměnou duha.
- **(Z)** Když kuřátka ráno uvidí duhu, mají radost a hlavní kuřátko má za to celý den neomezenou energii, stejně jako po duhové žížalce.

### C. Nachlazení

- **(Z)** Nestihnou to: onemocní vždy druhé kuřátko, hlavní nikdy. Chce domů, tam si lehne a poprosí o čaj s medem.
- **(Z)** Kýchá a má červený zobáček, srdíčko nebere. Bez čaje to trvá několik dní, potom přejde samo. **(AI)** Čtyři dny.
- **(Z)** Na čaj je potřeba med a voda z rybníčku.
- **(Z)** Med mají včelky v levelu 4. Hlavní kuřátko je poprosí a ony chtějí kytičky, které natrhá do zobáčku.
- **(AI)** Med se po výměně nosí mezi věcmi jako klíč, zobáček je volný na vodu. Kytičky rostou i v levelu 4.
- **(AI)** Prosba o med musí jít před shozením úlu na medvěda i po něm. Včelky na kuřátko nikdy neútočí.
- **(AI)** Než se kuřátko uzdraví, leží doma a s hlavním nechodí. Level 4 proto musí jít dohrát i bez něj.

### D. Když ho hráč nevysvobodí

- **(Z)** Nic se nestane, neprší a hra je stejná jako dnes, jen bez druhého kuřátka. Na závěr ho přivede vlk, kdy přesně, to nechal zadavatel na AI.
- **(AI)** Přivede ho po vysvobození mámy a před závěrečnou animací: máma vyjde, zavolá, z lesa se ozve pípnutí a vlk kuřátko přivede. Přivítají se všichni a teprve potom začne závěr, na fotce tak jsou obě.
- **(AI)** Je-li v tu chvíli druhé kuřátko doma nachlazené, závěr začne až doma u něj a máma mu čaj uvaří sama.

### Pořadí práce

1. Schovávání, vysvobození a vlk na závěr.
2. Déšť a cesta domů.
3. Nachlazení a čaj.

Každý krok jde vydat samostatně.

## K N59: pavouk kuřátko zamotá a myška ho vysvobodí

Námět zadavatele z 30. 12. 2026, **odložený do 0.3.0** (H418). U pavouka v levelu 2 nahradí začátek levelu od vchodu
(H244 až H249), u vlka a medvěda se nic nemění. Pavouk kouše jen v těžší hře (H340). Je pro větší děti a smí být náročnější.

- **(Z)** řekl nebo odsouhlasil zadavatel
- **(AI)** navrhuje AI, potvrdí se, až se to bude dělat

Co se má stát:

- **(Z)** Když pavouk vezme poslední srdíčko, kuřátko zůstane ležet na místě a pavouk ho zamotá do pavučiny, jako předtím myšku. Kouká z ní jen hlavička a kuřátko je smutné.
- **(Z)** Hráč může jen pípat. Když pípá dost dlouho, přiběhne myška a vysvobodí ho.
- **(Z)** Kdo nepípá, zůstane zamotaný. Asi po půl minutě jde myška kolem, ale nic neudělá, dokud kuřátko nezapípá. **(AI)** Potom chodí kolem zhruba každou půlminutu znovu.
- **(Z)** Kuřátko má potom jen jedno srdíčko a spánek ho nedoplní (platí H78). Další půjde získat ve vedlejších příbězích, které časem přibudou.
- **(AI)** Vydat až spolu s aspoň jedním takovým příběhem. Bez něj by srdíčka do konce hry nešlo doplnit jinak než ztrátou posledního. První takový může být [N60](#k-n60-hra-na-schovávanou).
- **(AI, zadavatel bez námitek)** Pavouk jde potom na chvíli spát a myška odvede kuřátko od pelíšku, jinak by ho s jedním srdíčkem hned zamotal znovu.
- **(AI, zadavatel bez námitek)** Stačí asi pět pípnutí. Po každém je myška slyšet a vidět o kus blíž, ať je znát, že to pomáhá.
- **(AI)** Myška je v tu chvíli vždycky volná: pavouk přijde až po jejím vysvobození.
- **(AI)** Místo tlačítek skoku a činnosti je jedno velké tlačítko s pípnutím. Pavouk u zamotaného kuřátka nestojí.
- **(AI)** Postup a věci zůstanou. Druhé kuřátko, pokud už s námi chodí, stojí opodál a pípá také.

Co je připravené a co chybí:

- Pavouk už umí pohyb motání (`wrap` ve `world/spider_body.gd`): čtyřma předníma nohama točí vlákno. Spustí se záměrem `wrap`, příběh ho zatím nepoužívá.
- Myška umí přiběhnout, čenichat a radovat se. Chybí jí pohyb, kterým vlákna překouše.
- Chybí obraz zámotku, ze kterého kouká jen hlavička, smutné ležící kuřátko a vlákno mezi pavoukem a kuřátkem.
- Chybí příběh v `core/`: zamotání místo nového začátku levelu, počítání pípnutí, příchod myšky a jedno srdíčko.

## K N60: hra na schovávanou

**Staví se v 0.2.0** (H416). Zadavatel schválil celý popis i s návrhy AI, podrobnosti se doladí po zahrání.
Kde je Maja, platí to pro lehčí hru, kde Juli, pro těžší (H340).

- **(Z)** řekl zadavatel
- **(AI, odsouhlaseno)** a **(AI)** navrhla AI, zadavatel schválil

Kde a jak se hraje:

- **(Z)** Kuřátka si hrají na schovávanou v úkrytech z křoví a střídají se: jednou se schovává druhé, jednou hráčovo. Hru jde kdykoli zrušit tlačítkem.
- **(AI, odsouhlaseno)** Hraje se v levelu 4, až medvěd uteče. Je tam šest úkrytů a bezpečno, v levelu 3 je jen jedno roští. Pikola je spadlý kmen u máminy dutiny.
- **(Z)** Hledající musí najít schovaného, schovaný vyhraje, když se dotkne pikoly.
- **(AI, odsouhlaseno)** Najít nestačí, po nalezení je závod k pikole. Kdyby stačil dotyk, hledající by vyhrál skoro vždycky.
- **(AI, odsouhlaseno)** Když druhé kuřátko utíká do úkrytu, obrazovka se zatmí a je slyšet jen šustění.
- **(AI, odsouhlaseno)** U Maji se křoví se schovaným občas zatřese, u Juli jen zašustí.
- **(Z)** Hra nemá pevný počet kol. Prostě začne, a když skončí, dá se u pikoly začít znovu.
- **(Z)** Přerušit ji jde kdykoli, třeba zapískáním několikrát za sebou: přiběhne vlk i schované nebo hledající kuřátko.

Co přinese a co k ní patří:

- **(AI, odsouhlaseno)** Při hře stojí čas i energie a nikdo o nic nepřijde.
- **(AI, odsouhlaseno)** Výhra vrátí jedno ztracené srdíčko, třeba jednou za den. Je to vedlejší příběh, kde se dá srdíčko získat, a proto by měla vyjít dřív než [N59](#k-n59-pavouk-kuřátko-zamotá-a-myška-ho-vysvobodí), nebo spolu s ním.
- **(AI)** Je potřeba druhé kuřátko. Kdo ho podle [N58](#k-n58-záchrana-druhého-kuřátka-déšť-a-nachlazení) ještě nevysvobodil nebo ho má doma nachlazené, hrát zatím nemůže.
- **(AI)** Příbuzný námět N20, schovávaná s myškou, může použít stejný základ.

## K Z10: jak hru rozšiřovat a aktualizovat

Námět zadavatele z 30. 12. 2026. **Vše je otevřené**, tady je jen to, co přichází v úvahu.

- **(Z)** řekl zadavatel
- **(AI)** doplnila AI

### Myšlenka

- **(Z)** Nová verze by nemusela být nová hra. Hra by si stáhla jen nové mapy, modely a konfiguraci.
- **(Z)** Konfigurace levelu řekne, co je na kterém místě a jaký to má model.
- **(Z)** Každý prvek má popis, co dělá a jak reaguje, například „když je hrdina blíž než 5 m, začni ho pronásledovat“. Popis jen volá obecné funkce, které jsou ve hře jednou pro všechny.
- **(Z)** Jiná možnost: hra vždy pošle událost a každý prvek si zachytí jen to, co ho zajímá.

### Co už hra umí (AI)

- Mapa je datový soubor: překážky, cesta, voda, přechody, pojmenovaná místa a trasy.
- Zvíře má v datech reakce „událost → co udělá, jak dlouho, jaká ikona“. Události dostávají zvířata, level, zvuky i obraz.
- V kódu zůstává, které zvíře na mapě je, jak se chová a celý příběh levelu.

### Jak popsat chování

| Možnost | Pro | Proti |
|---|---|---|
| Nechat to jako dnes, každé zvíře má vlastní kód | nic se nepřestavuje, jde udělat cokoli | podobné věci se píšou znovu, pavouk i medvěd mají každý své pronásledování |
| Jen události | jednoduché, na reakce to stačí | událost neřekne, kdy přestat, ani co už se v příběhu stalo |
| Obecná chování a stavy: spí → pronásleduje → útočí → vrací se. Konfigurace určí přechody, vzdálenosti a rychlosti | nové zvíře se známým chováním a pohyby je jen popis | chování se musí nejdřív vytáhnout z hotových zvířat a znovu odladit |
| Všechno v konfiguraci, i příběh | nový level úplně bez kódu | z konfigurace se stane vlastní programovací jazyk, hůř se ladí a testuje |

Možnosti jdou kombinovat, například obecná chování pro běžná zvířata a vlastní kód pro jedinečné scény.

### Jak dostat novinky k hráčům

| Možnost | Pro | Proti |
|---|---|---|
| Aktualizace přes Google Play | nic se nestaví, hra zůstane bez internetu (T6), jde změnit cokoli | každá novinka znamená novou verzi |
| Hra si stahuje balíčky s obsahem | nová mapa bez nové verze hry | internet, server, přerušená stahování a zkoušení každé verze hry s každým balíčkem. Bez obecných chování by balíčky musely nosit i kód |
| Nejdřív Google Play, balíčky případně později | nic se neuzavírá | balíčky se pak doplňují do hotové hry |

### Co by k tomu bylo potřeba

- Seznam postav přímo v mapě: kdo, kde, s jakým modelem a chováním.
- Společná chování. První zkouška by mohla být pronásledování u pavouka a medvěda.
- Společné úkoly, hlavně „chce věc a něco za ni dá“.
- Místo pro víc kuřátek. Hra dnes počítá s dvojicí Juli a Maja a s jedním vlkem, ve verzi 2.0 mají přibýt táta a tři kuřátka (H106).
- Uložené hry z každé další vydané verze jako test, že je novější hra umí načíst. Z 0.1.2 a 0.2.0 už jsou.
- Nové pohyby modelu budou potřebovat kód ve všech možnostech.

### Co ověřit

- Jestli pravidla Google Play dovolí stahovat balíčky, ve kterých jsou i skripty Godotu. Spustitelný kód se [mimo Google Play stahovat nesmí](https://support.google.com/googleplay/android-developer/answer/9888379?hl=en), výjimku mají interpretované jazyky.
- Jak velká je aktualizace přes Google Play. Obvykle se stahují jen změny, u Kuki to nikdo neměřil.
- Jak na telefonu funguje [načítání balíčků v Godotu](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_pcks.html).

### Otevřené otázky

- Jak často budou vycházet novinky a budou to spíš nové mapy, nebo i nová zvířata a příběh?
- Smí hra v některé z dalších verzí používat internet?
- Kdy se do obecných chování pustit: před verzí 1.0, na začátku 2.0, nebo až s dalším podobným zvířetem?

## Co raději ne

- Jeden obrovský svět bez přechodů. Menší mapy plné věcí jsou zábavnější a zvládneme je, i [otevřený svět](#otevřený-svět-a-cesta-k-10) se skládá z nich.
- Peníze, obchod, odměny za každodenní zapnutí hry. Dětem to neprospívá a k příběhu se to nehodí.
- Psané rozhovory. Hra se hraje bez čtení (H2).
- Bití kamarádů. Zlobení ano, ubližování ne.
- Hodně nových zvířat najednou. Lepší čtyři živá než deset, která jen stojí.
- Všechny minihry. Tři dobré stačí, další podle toho, co děti chtějí opakovat.

## Navržené pořadí

Určuje ho tabulka [Pořadí](#pořadí) v cestě k 1.0, původní návrh tím přestal platit. Uvnitř 0.2.0 platí [přehled částí](#co-je-v-020).
Z původního návrhu zůstává jedno: po každé verzi **dát hru dětem do ruky**, dívat se, co dělají samy od sebe, a teprve potom vybrat další.

## Otázky k probrání

| # | Otázka | Navržená odpověď |
|---|---|---|
| 2 | Jak dlouho smí být zvíře uražené? | **Rozhodnuto (H417):** do druhého rána, nebo do usmíření. |
| 4 | Které tři minihry jako první? | **V 0.2.0** jsou žabí kapela a schovávaná ve dvou (N60). Potom kde je oříšek a cukr-káva-limonáda, obě jsou snadné. |
| 5 | Smí kuřátko zlobit pořád dokola? | Ano. Zvířata jsou čím dál vtipnější, ne přísnější. |
| 6 | Jak rychle má louka dorůst? | **V 0.2.0** tráva do minuty, kytka třetí den (H411). Den je krátký, takže to dítě stihne vidět. |
| 8 | Hodí se pírka rodiny do příběhu (N53)? | **V 0.2.0** jsou pírka sourozenců jen navíc, příběh na nich nestojí. Hráči ale připomenou, koho hledá. |
