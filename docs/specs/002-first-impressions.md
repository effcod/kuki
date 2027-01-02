# 002 První dojmy: domeček, voda, skákání a hezčí louka

Stav: **zadáno zadavatelem** (připomínky 2026-12-29), čeká na vyzkoušení. Navazuje na [001](001-proof-of-concept.md).
Co se do této změny nevešlo, je v [backlog.md](../backlog.md).

## Jak se to má chovat

| Když | Pak |
|---|---|
| hra se spustí | okno je přes celou obrazovku a hráč si vybere kuřátko; co ještě není hotové, je vidět, ale nejde zvolit |
| kuřátko jde po rampě | vejde do domečku; jinudy se do něj ani pod něj nedostane |
| kuřátko je v domečku u hnízda a hráč zmáčkne spaní | usne a probudí se další den |
| kuřátko se probudí v domečku | spaní se nabídne, až když jednou vyjde ven a vrátí se; unavené v noci usne samo i tak (H136, [061](061-night-without-sleep.md)) |
| kuřátko stojí na kypré půdě, u vody, u korýtka nebo u hnízda v domečku | tlačítko se změní na to, co se tam dá dělat ([042](042-main-button.md)) |
| veverka má žízeň | nad hlavou má korýtko s kapkou; kuřátko nabere u rybníka vodu do zobáčku a nalije ji do korýtka |
| voda je v korýtku poprvé, do 0.3.1 potřetí ([075](075-squirrel-water.md)) | veverka se raduje, první úkol je splněný a teprve potom začne nosit oříšky |
| hráč zmáčkne skok | kuřátko vyskočí, nejdřív jen trochu, tréninkem výš |
| hráč zmáčkne skok v běhu | kuřátko kousek popoletí; tréninkem doletí dál a stačí mu kratší rozběh |
| kuřátko letí proti překážce | neproletí jí |
| postava má jiné tempo (lektvar) | zrychlí nebo zpomalí jen ona, svět běží dál stejně |
| kuřátko dojde ke schránce, lucerně nebo korýtku | neprojde |

## Vzhled

3D červené kuřátko, hustá tráva, květiny v trsech místo osamělých záhonů, hlína zasazená do trávy,
kameny ve skupinkách, malované ikony a průsvitnější bubliny, jemná hudba na pozadí.

## Hotovo je, když

- všechny řádky tabulky mají test a `./verify.sh` je zelený
- zadavatel hru vyzkouší a schválí
