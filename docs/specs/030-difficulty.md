# 030 Náročnost

Stav: **zadáno zadavatelem** (2026-12-30, H220 až H223, H244, H245, H265, H288, H300 a H340), **postavené, čeká na vyzkoušení zadavatelem**. Čísla navrhla AI.

Náročnost si hráč vybírá na začátku hry, pro kterékoli kuřátko (H340). Uloží se s hrou a druhé kuřátko ji nemění.
Hlavní hráč má 8 až 12 let a pro něj je těžší hra, lehčí zvládne dítě od 5 let (H422). Obě jdou dohrát. Dřív byla lehčí hra Maja a těžší Juli,
starší rozhodnutí proto mluví o nich.

| Když | Pak |
|---|---|
| hráč vybere kuřátko, které nemá rozehranou hru | hra se zeptá, jak má být těžká: nízký kopeček je lehčí, vysoká hora těžší |
| kuřátko má rozehranou hru | pokračuje hned a se svou náročností, její obrázek je pod jménem |
| hráč by chtěl jinou náročnost | začne znovu od vajíčka, viz [012](012-title-screen.md) |
| uložená hra je z doby, kdy se náročnost nevybírala | Juli pokračuje v těžší a Maja v lehčí |

Čísla jsou v `content/difficulties/`. Na kuřátku záleží jen barva srdíček v horní liště: Juli je má červená, Maja duhová.

| Co | Lehčí | Těžší |
|---|---|---|
| srdíčka jsou vidět | od levelu 3 | od levelu 2, může o ně přijít u pavouka |
| první leknín sloky | dojde na něj | musí na něj skočit |
| žába prozradí leknín | úplně první hned, další po 2 chybách v jedné sloce | žádný hned, až po 4 chybách v jedné sloce |
| špatný leknín, který do písničky nepatří | potopí se a zase vynoří | zmizí do konce levelu |
| špatný skok z leknínu | vyhoupne se zpátky na něj a sloka pokračuje, viz [048](048-easier-pads.md) | proud ho donese na nejbližší hotový leknín nebo na břeh a sloka začne znovu |
| lekníny po písničce | rovná řada, jde i přejít | klikatá řada, musí se skákat |
| připomínka hladu | pod 50, 30 a 10 % energie | pod 30 a 10 % |
| únava z chůze | 0,47 % energie za vteřinu, viz [046](046-long-day-and-finger.md) | 0,56 %, o pětinu víc |
| jedno strčení do kamene | 4 % energie | 8 % |
| odvalit celý kámen, ve všech levelech | 20 % energie (pět strčení) | 48 % (šest strčení) |
| duhová žížalka pod odvaleným kamenem | v 75 % | v 50 % |
| kolik strčení zbývá | řada nad hlavou | neukáže se |
| vlk v pasti zavrčí | do 3,4 m | do 4,8 m, slyší ho tedy i na cestě |
| vlk v pasti kousne | do 1,8 m | do 2,5 m, na cestu nedosáhne |
| nakrmený vlk si říká o klíč | střídá klíč a myšku, která ho má | ukazuje jen klíč |
| čas na klepnutí u ryby | 0,9 s, po dvou zmeškaných 1,3 s, po čtyřech 1,8 s | 0,7 s, 1,0 s a 1,4 s |
| čas na zastavení, když má medvěd otevřené oko | 0,5 s | 0,3 s |
| rychlost medvěda proti kuřátku | 80 % | 90 %, rovný útěk vyjde i unavené |
| pavouk v pelíšku, kuřátko je do 2,6 m | vstane a odejde kousek stranou | bez varování vyrazí a kousne |
| kuřátko od pavouka odejde | vrátí se do pelíšku a spí | kus cesty ji honí, pak se vrátí do pelíšku a spí |
| kuřátko u pavouka zůstane nebo jde blíž | stojí stranou a dívá se na něj | kousne znovu |

## Pavouk v těžší hře

| Když | Pak |
|---|---|
| pavouk vyrazí na kuřátko | běží 5,5 m/s, rychleji než ono; do vody, překážky ani druhého kuřátka nevleze |
| pavouk kuřátko kousne | ubude 1 srdíčko; kuřátko odletí na volné sucho 3,4 m od pelíšku a zapláče |
| kuřátko po kousnutí zůstane do 3,7 m od pelíšku | jakmile zase stojí na nohou, má 1,2 vteřiny, pak pavouk kousne znovu |
| kuřátko po kousnutí utíká dál než 3,7 m od pelíšku | pavouk ho honí 85 % jeho rychlosti, nejvýš 3,5 vteřiny a 6 m od pelíšku; kdo běží pryč, tomu nekousne, i unavený a za šera (H402, H403) |
| kuřátko se při honičce zastaví | pavouk ho kousne ještě jednou a jde domů |
| kuřátko přijde o všechna srdíčka | začne level 2 od začátku, viz [014](014-hearts-and-wolf.md) |
| pavouk ustupuje | nevleze do vody, překážky ani do kuřátek a nikoho nezavře; když nemá kam, zůstane stát |
| pavouk opravuje pavučinu | neuhýbá a nekouše |
| kuřátko u pavouka usne | nekousne ho a jde spát taky; ráno mu dá 3 vteřiny na odchod |
| pavouk je v pelíšku a nikdo ho neruší | střídavě spí se zavřenýma očima a válí se opřený, s nohama za hlavou; bublinu nemá žádnou (H402) |
| k pavoukovi přijde druhé kuřátko | spí dál |

Kdo jde kolem pelíšku dál než 2,6 m, toho si pavouk nevšimne. Nic, co hráč udělat musí, blíž než 3,7 m není. Dál se pavouk dostane jen za tím, koho už kousl.

## Pohlazení

| Když | Pak |
|---|---|
| hráč kuřátko pohladí | přibude 5 % energie, ikona energie povyroste a ukazatel zesvětlá |
| pohladí ho ten den počtvrté | energie nepřibude, radost má kuřátko pořád |
| kuřátko má plnou energii | má radost a pohlazení se do tří nepočítá |
| začne nový den, ať kuřátko spalo kdekoli | zase se počítají tři |
| hladí v úvodu při líhnutí | nepočítá se |

Počet pohlazení se do uložené hry nepíše.
