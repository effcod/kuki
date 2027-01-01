# 012 Úvodní obrazovka

Stav: **zadáno zadavatelem** (2026-12-29, H95 až H97), vyzkoušeno a schváleno.
Radost při výběru a přejmenování přibyly 2026-12-30 (H145, H147, H149), stejně tak výběr náročnosti,
rozehraná hra pod jménem a začátek znovu od vajíčka (H340, H341, H345 až H349). Na schválení čekají.

## Jak se to má chovat

| Když | Pak |
|---|---|
| hra se spustí | kuřátka stojí na skutečné louce před domečkem, tráva se vlní a poletují malí motýlci (H367) |
| hra se spustí | písmena nadpisu Kuki po jednom naskočí, každé má jinou barvu, a pak se jemně pohupují |
| hráč se chvíli dívá | vajíčko místo tečky nad i se občas zavrtí |
| hráč chvíli čeká | poprvé asi po 3 vteřinách a pak vždy po 7 až 15 vteřinách proletí motýlek z jedné strany na druhou a zmizí |
| motýlek letí přes kuřátko | kuřátko jde dál normálně vybrat; jména, nadpis a tlačítka nezakryje |
| hráč vybírá kuřátko | pod kuřátky jsou jména, bez tlačítek se srdíčkem |
| kuřátko má rozehranou hru | pod jménem je tlačítko hrát, obrázek náročnosti a stranou menší tlačítko s vajíčkem a šipkou zpátky |
| hráč vybere kuřátko bez rozehrané hry | zeptá se ho, jak těžká hra má být: nízký kopeček, nebo vysoká hora ([030](030-difficulty.md)) |
| hráč na otázku neodpoví a klepne vedle, dá Esc nebo zpět | otázka zmizí a nic se nestane |
| hráč klepne dvakrát rychle za sebou | druhé klepnutí na otázku neodpoví, a když otázku zavřelo už první, nic nevybere (H371) |
| je vidět úvodní obrazovka | vpravo nahoře jsou vlaječky, kterými se přepíná jazyk ([047](047-two-languages.md)) |
| hráč vybírá šipkami | jméno kuřátka, které vybere mezerník, je větší a tepe |
| hráč klepne na vajíčko se šipkou | zeptá se ho, jestli opravdu začít znovu, předem je zvolené ne; „ano“ má na sobě koš a je jinde než vajíčko (H373) |
| hráč začátek znovu potvrdí | uložená hra toho kuřátka zmizí a příště začne líhnutím, poslední smazaná zůstane odložená vedle (H372); jméno mu zůstane a druhého kuřátka se to netýká |
| uloženou hru nejde přečíst ani v předchozí podobě | napíše to dole pod otázkou na náročnost; nová hra ji nesmaže |
| kuřátko je vybrané a ví se, jak těžká hra bude | kuřátko se otřepe, poskočí a pípne, druhé na něj mávne, do vteřiny se setmí a ze tmy začne hra |
| hráč mačká dál | nic se nezmění, platí první výběr a hra se spustí jednou |
| hráč klepne na jméno s tužkou | nahoře se otevře políčko s dosavadním jménem, celé je označené a dá se hned přepsat |
| hráč klepne na kraj tužky nebo těsně vedle ní | otevře se také políčko, hra nezačne (H256) |
| hráč píše | písmena, mezerník ani šipky nevybírají kuřátko, jméno má nejvýš 12 znaků i s háčky a čárkami |
| hráč zmáčkne Enter, fajfku nebo klepne vedle | jméno platí, mezery na krajích se zahodí, prázdné vrátí původní (Juli, Maja) |
| hráč jméno potvrdí | hned se uloží, i když se za kuřátko ještě nehrálo |
| hráč při psaní zmáčkne Esc, křížek nebo na telefonu zpět | zůstane staré jméno, hra se nezavře |
| jméno je dlouhé | zmenší se, aby se obě vešla vedle sebe i na úzké obrazovce |
| hráč zmáčkne Esc | hra se zavře (H102). Esc držené ještě z louky ji nezavře, ani druhé Esc nebo zpět do půl vteřiny po otevření obrazovky (H374) |

Políčko je v horní třetině obrazovky, aby ho na telefonu nezakryla klávesnice. Na telefonu to zatím nikdo nezkoušel.

## Hotovo je, když

- všechny řádky tabulky mají test nebo snímek ze hry a `./verify.sh` je zelený
- zadavatel obrazovku uvidí a schválí
