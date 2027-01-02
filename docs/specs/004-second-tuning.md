# 004 Druhé ladění první úrovně

Stav: **zadáno zadavatelem** (připomínky 2026-12-29), čeká na vyzkoušení. Navazuje na [003](003-first-level-tuning.md).
Co se do této změny nevešlo, je v [backlog.md](../backlog.md).

## Jak se to má chovat

| Když | Pak |
|---|---|
| hráč zmáčkne Esc | vrátí se na úvodní obrazovku; po výběru kuřátka pokračuje tam, kde byl |
| hra se spustí | úvodní obrazovka má název Kuki a pod kuřátky jména Juli a Maja |
| kuřátko vyhrabe žížalku | energie stoupne o 33 %, nejvýš do plna; v záhonu jsou za den jedna nebo dvě |
| kuřátko celý den nejedlo a jde spát | venku se probudí s 30 % energie; v posteli od 0.3.1 o energii nepřijde ([070](070-grass-house-and-morning.md)) |
| kuřátko jedlo a spí venku | první noc ráno 50 %, každou další za sebou 30 %; noc doma počítání vynuluje |
| kuřátko je u domečku a hráč zamíří dovnitř | dojde po rampě samo a zastaví se před hnízdem, i když hráč směr pořád drží; do hnízda dojde, když směr pustí a zmáčkne znovu |
| kuřátko je v domečku a hráč zamíří ven | dojde před domeček samo; cestou si to hráč může rozmyslet |
| kuřátko doletí nebo doskočí do vody | šplouchne, stojí v ní po kotníky nebo do půlky těla a pomalu se vybrodí |
| kuřátko má usnout ve vodě | nejdřív vyleze na nejbližší břeh |
| kuřátko tlačí do středního kamene | kámen se pokaždé víc zakýve, při osmém pokusu se odvalí a pod ním je srp (dřívko, viz zadání 005) |
| korýtko je plné | veverka nemá nad hlavou ikonu vody, dokud se korýtko za pár dní nevyprázdní ([075](075-squirrel-water.md)) |

## Vzhled

Trsy trávy, rákos a lekníny jsou ve stejné zelené jako louka. Květiny rostou v záhoncích jednoho druhu a nemají
tmavé hrany. Tráva u domečku se už nepere s jeho nohou. Veverka při skoku běží a houpe ocáskem.

## Hotovo je, když

- všechny řádky tabulky mají test a `./verify.sh` je zelený
- zadavatel hru vyzkouší a schválí
