# 001 Proof of concept: louka s veverkou

Stav: **schváleno** (2026-12-29), hratelné s malovanou loukou, prvními zvuky a dočasným 2D kuřátkem, čeká na vyzkoušení zadavatelem. Změny po prvním vyzkoušení jsou v [002](002-first-impressions.md).

## Proč

Ověřit vzhled, hratelnost, architekturu a naši spolupráci na malém, ale poctivém kousku úrovně 1.

## Co v něm je

Červené kuřátko, domeček, louka s cestou, kameny, kyprou půdou, vodou a stromem, jedna veverka, den a noc.

## Jak se to má chovat

| Když | Pak |
|---|---|
| hráč táhne prstem nebo drží šipku | kuřátko tam jde a otočí se správným směrem |
| kuřátko narazí na strom, kámen nebo vodu | zastaví se nebo se sveze podél, neprojde ani se nezasekne |
| dojde na okraj louky | zastaví ho přirozená překážka (keře, voda), ne neviditelná zeď |
| veverce spadne oříšek a kuřátko je v doslechu | kuřátko se otočí, ukáže tam a nad hlavou má „!“ |
| kuřátko je mimo doslech | nic se nestane |
| hrabe v kypré půdě, kde je žížalka | sní ji a energie stoupne |
| hrabe na cestě | nic nenajde a dá to najevo (kameny jdou od zadání [031](031-rainbow-worm.md) odvalit) |
| přistrčí pod dutinu stupínek (nahradilo zadání 005) | veverka oříšek uloží, raduje se a ukáže další místo |
| setmí se a kuřátko spí v domečku | ráno má plnou energii a hra je uložená |
| setmí se a kuřátko je venku | usne na místě, jen když má málo energie, a ráno jí má polovinu (od zadání [061](061-night-without-sleep.md)) |
| hráč kuřátko pohladí | kuřátko se potěší |

## Co v něm není

Líhnutí, výběr kuřátka, duhové kuřátko, záchod, strach, trénink, hlasy a druhá mapa. Přijdou hned potom ve verzi 1.

## Hotovo je, když

- všechny řádky tabulky mají test a `./verify.sh` je zelený
- hra běží plynule na Pixelu 10 a na nejstarším rodinném telefonu
- zadavatel řekne, že se mu líbí vzhled a že ho to baví hrát
