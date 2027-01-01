# 065 Bílá pírka

Stav: **zadáno zadavatelem** pro 0.3.0 (H605), podrobnosti navrhla AI a čekají na kontrolu (H685 až H689, T115).

Na mapách jsou schovaná dvě bílá pírka. Každé přidá kuřátku jedno mávnutí za letu ([064](064-wing-flap.md)).

| Když | Pak |
|---|---|
| kuřátko vyjde z domečku | vidí u cesty první pírko: velké jako jeho hlava, pomalu se točí a leskne |
| dojde nebo doskočí k prvnímu | sebere ho |
| přijde do levelu 2 | vidí nad cestou druhé, pod ním je na zemi světlý kruh |
| vyletí k druhému bez mávnutí | nedosáhne na něj ani s nejlepším tréninkem |
| pod druhým na vrcholu letu jednou mávne | dosáhne na něj, má-li natrénovaný let aspoň asi na 75 % (15 letů) |
| zkusí to v noci | nedosáhne, v noci se létá nízko; nic zlého se tam nestane |
| pírko sebere | zaraduje se, zacinká to, pírko přiletí do řádky nahoře, hra se uloží a mávnout jde hned |
| má aspoň jedno pírko | vedle energie (nebo srdíček) je řádka: co pírko, to mávnutí |
| mávne | jedno pírko v řádce zešedne, po přistání se zase rozsvítí |
| s pírkem letí a ještě nikdy nemávlo | tlačítko s křídly pulzuje, dokud hráč poprvé nemávne |
| letí a všechna mávnutí už má za sebou | tlačítko do přistání zešedne a marný stisk ho nerozsvítí |
| nemá žádné | tlačítko je za letu jako dřív, řádka není vidět |
| hráč na pírko ťukne | kuřátko dojde k němu nebo pod něj, skočit musí samo |
| přijde o všechna srdíčka, hra se vypne, začne nový den | pírka mu zůstanou a na mapě už nejsou |
| hráč začne znovu nebo vede druhé kuřátko | má svoje vlastní, na začátku žádná |
| načte se hra z 0.2.0 | kuřátko nemá žádné, skok a let má natrénované jako dřív |

## Čísla

| Co | Kolik |
|---|---|
| první pírko | level 1, kousek za schránkou, vezme se ze země |
| druhé pírko | level 2, nad cestou hned za vchodem; kuřátko musí být aspoň 1,55 m vysoko (nejvyšší let má 1,5 m, s mávnutím 1,85 m) |
| jak blízko musí být | 0,9 m |

Místa jsou v `map.tres` (`white_feather`), pravidla v `core/white_feather.gd`, obraz ve `world/white_feather_view.gd` a řádka v `ui/feather_row.gd`.

## Co se nedělá

- Mámino pírko na trní ani zelené pírko ve schránce se nemění a do řádky nepatří.
- Příběh žádné bílé pírko nepotřebuje a rada k nim neposílá.
- V závěru hry se nesebrané pírko neukazuje.
