# 012 Úvodní obrazovka

Stav: **zadáno zadavatelem** (2026-12-29, H95 až H97), vyzkoušeno a schváleno.
Radost při výběru a přejmenování přibyly 2026-12-30 (H145, H147, H149), na schválení čekají.

## Jak se to má chovat

| Když | Pak |
|---|---|
| hra se spustí | písmena nadpisu Kuki po jednom naskočí, každé má jinou barvu, a pak se jemně pohupují |
| hráč se chvíli dívá | vajíčko místo tečky nad i se občas zavrtí |
| hráč chvíli čeká | poprvé asi po 3 vteřinách a pak vždy po 7 až 15 vteřinách proletí motýlek z jedné strany na druhou a zmizí |
| motýlek letí přes kuřátko | kuřátko jde dál normálně vybrat |
| hráč vybírá kuřátko | pod kuřátky jsou jen jména, bez tlačítek se srdíčkem |
| hráč vybírá šipkami | jméno kuřátka, které vybere mezerník, je větší a tepe |
| hráč kuřátko vybere | kuřátko se otřepe, poskočí a pípne, druhé na něj mávne, do vteřiny se setmí a ze tmy začne hra |
| hráč mačká dál | nic se nezmění, platí první výběr a hra se spustí jednou |
| hráč klepne na jméno s tužkou | nahoře se otevře políčko s dosavadním jménem, celé je označené a dá se hned přepsat |
| hráč klepne na kraj tužky nebo těsně vedle ní | otevře se také políčko, hra nezačne (H256) |
| hráč píše | písmena, mezerník ani šipky nevybírají kuřátko, jméno má nejvýš 12 znaků i s háčky a čárkami |
| hráč zmáčkne Enter, fajfku nebo klepne vedle | jméno platí, mezery na krajích se zahodí, prázdné vrátí původní (Juli, Maja) |
| hráč při psaní zmáčkne Esc, křížek nebo na telefonu zpět | zůstane staré jméno, hra se nezavře |
| jméno je dlouhé | zmenší se, aby se obě vešla vedle sebe i na úzké obrazovce |
| hráč zmáčkne Esc | hra se zavře (H102). Esc držené ještě z louky ji nezavře |

Políčko je v horní třetině obrazovky, aby ho na telefonu nezakryla klávesnice. Na telefonu to zatím nikdo nezkoušel.

## Hotovo je, když

- všechny řádky tabulky mají test nebo snímek ze hry a `./verify.sh` je zelený
- zadavatel obrazovku uvidí a schválí
