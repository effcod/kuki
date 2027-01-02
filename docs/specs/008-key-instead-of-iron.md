# 008 Klíč místo železa

Stav: **schváleno zadavatelem** (2026-12-29, H65, H72, H85), čeká na vyzkoušení. První část [levelu 3](../level-3.md),
mění [007](007-mouse-in-the-web.md).

## Jak se to má chovat

| Když | Pak |
|---|---|
| kuřátko vysvobodí myšku | srp mu zůstane, nezlomí se |
| myška je volná | drží klíč a do 1,5 vteřiny ho kuřátku dá; vlevo nahoře je vidět srp i klíč (H785) |
| myška běží ke hnízdu | nic nenese |
| hráč uloží a spustí hru znovu | srp i klíč zůstanou |
| hráč načte starší hru, ve které má železo | místo železa má klíč a srp se mu vrátí |
| hráč načte starší hru, kde je myška volná, ale železo ještě nedala | srp se mu vrátí a klíč má hned |
| hraje se za Maju | všechno je stejné |

## Co tu ještě není

- Klíč zatím nejde použít, vlk a level 3 přijdou v dalších částech.
- Srp se zlomí až po uříznutí dřívka z keře (H72). To přidá část s prutem a rybou.

## Hotovo je, když

- všechny řádky tabulky mají test a `./verify.sh` je zelený
- zadavatel hru vyzkouší a schválí
