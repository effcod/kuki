# 046 Delší den a prst po líhnutí

Stav: **zadáno zadavatelem** v obsahu 0.2.0 (H406), podrobnosti navrhla AI a čekají na kontrolu (H475 až H478, T79 a T80).
**Od 0.3.0 platí o únavě, hladu a cenách činností [060](060-energy-and-hunger.md)**, čísla o nich níž jsou historie.
**O délce dne a o noci platí [061](061-night-without-sleep.md)**: den má 600 vteřin, šero začne po 420, noc po 480 a kuřátko v noci spát nemusí.

## Delší den

| Když | Pak |
|---|---|
| začne den | trvá 360 vteřin, dřív 240 |
| uplyne 252 vteřin (dřív 168) | je šero: kuřátko jde pomaleji a nad hlavou má spánek; na cestu domů zbývá 58 vteřin, dřív 38 |
| uplyne 310 vteřin (dřív 206) | je noc a kuřátko usne, kde je |
| kuřátko chodí | unaví se o třetinu míň než dřív: plná energie vydrží v lehčí hře 214 vteřin chůze (dřív 143), v těžší 178 (dřív 119) |
| začne nový den | v záhonu jsou 1 nebo 2 žížalky a každá přidá 33 % energie, stejně jako dřív (H40) |
| je korýtko plné a kuřátko daleko | veverka se jde napít v poledne, tedy po 162 vteřinách (dřív 108) |

### Co se s dnem natáhlo a co ne

Délka dne je na jediném místě, `DayClock.DAY_SECONDS`. Kdo potřebuje denní dobu, ptá se na část dne (`DayClock.time`, `DUSK`, `NIGHT`,
`darkness()`), kdo potřebuje trvání, počítá vteřiny. Vlastní délku dne nikde nepiš.

| Natáhlo se, protože je to část dne | Zůstalo ve vteřinách nebo na den |
|---|---|
| šero, usnutí, barva světla, lucerna | spánek 3,5 vteřiny |
| veverčino poledne, večer myšky a mámy | všechny pohyby, skoky, honičky a úkoly |
| sluníčko na ukazateli dne | pavouk přijde opravit pavučinu za 20 až 60 vteřin; kdy spí a válí se |
| duhová žížalka, působí do rána | žížalky, tři hlazení a veverčina rada: počítají se na den |
| | skok 1 %, let 3 %, hrabání 2 % a strkání do kamene: ceny se nezměnily |

Dorůstání louky, které se přesunulo do dalších verzí: tráva do minuty se neřídí dnem, kytka třetí den ano, vyroste tedy po víc vteřinách.

### Vystačí energie?

Den je o polovinu delší a chůze o třetinu levnější, celodenní chůze proto stojí přesně tolik co dřív (168 % energie, v těžší hře 202 %).
Nepřetržitá chůze bez jídla skončí ve stejné části dne jako dřív, jen je na ni o polovinu víc času:

| Bez jídla a bez zastavení | dřív | teď |
|---|---|---|
| lehčí: zpomalí, usne | 93 s, 143 s | 139 s, 214 s |
| těžší: zpomalí, usne | 77 s, 119 s | 116 s, 178 s |
| druhý den po noci bez jídla (30 %): lehčí, těžší | 43 s, 36 s | 64 s, 54 s |

Automat, který nejí vůbec, celou hru dohraje v obou náročnostech: v lehčí ani jednou neusne vyčerpáním, v těžší jednou (dřív dvakrát).
Nejíst se tedy pořád nevyplatí, ale nikoho to nezastaví.

## Prst po líhnutí

| Když | Pak |
|---|---|
| skončí líhnutí, i přeskočené, a začne první ráno | vlevo dole se ukáže, čím se chodí: na telefonu prst, který táhne doprava, na počítači čtyři šipky, které se po jedné mačkají |
| kuřátko se líhne | nápověda k chůzi vidět není, tam ťuká prst na vajíčko |
| hráč poprvé vykročí, i ťuknutím na zem ([049](049-tap-to-walk.md)) | nápověda do třetiny vteřiny zmizí a v téhle hře už se neukáže, ani po načtení |
| hráč jen skáče, pípá nebo hladí | nápověda zůstane |
| hráč hru vypne dřív, než vykročí | po načtení se nápověda ukáže znovu |
| načte se hra ze starší verze | nápověda se neukáže |
| začne nová hra, třeba za druhé kuřátko nebo od začátku | nápověda se ukáže, hrát může jiné dítě |
| hráč položí prst přímo na nápovědu a potáhne | kuřátko jde, nápověda dotyk nechytá |
| hráč se dotkne obrazovky prstem | nápověda ukazuje prst |
| hráč zmáčkne klávesu | nápověda ukazuje šipky; hlasitost a zpět na telefonu se nepočítají |
| hráč odejde na úvodní obrazovku a vrátí se | nápověda ukazuje to, čím hrál předtím |
| hráč klikne myší | na počítači zůstanou šipky; zmizí, až když kuřátko po kliknutí na zem vykročí |
| je tma přechodu nebo kuřátko spí | nápověda vidět není, potom se vrátí |

Jeden pohyb prstu trvá 2,4 vteřiny a kreslí se u něj stejný kruh a páčka, jaké hráč uvidí, až potáhne sám. Každá šipka se mačká 0,7 vteřiny.
Šipky na klávesách jsou hnědé, zelená šipka nahoru patří skoku.
Nápověda má místo x 190 až 470, y 430 až 690 na 16 : 9 i 20 : 9. Bubliny a jmenovky zvířat se jí vyhnou.

**Jak se pozná prst a klávesnice:** platí to, čeho se hráč dotkl naposledy, a po líhnutí to hra už většinou ví, protože se v něm ťuká.
Než se hráč dotkne čehokoli, platí na telefonu prst a na počítači šipky. Jestli má notebook dotykovou obrazovku, se neptáme: Godot kvůli
napodobování dotyku myší odpoví pokaždé ano a dítě stejně může hrát na klávesnici.
