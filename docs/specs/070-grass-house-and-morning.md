# 070 Travnatý domeček a ráno

Stav: **zadáno zadavatelem** pro 0.3.1 (H717, H718), podrobnosti navrhla AI a čekají na kontrolu (H715, H716, H719).

**Účel:** když myška kuřátko k domečku přivede, jde se v něm rovnou vyspat. Domeček má stěny a noc v posteli nikomu nic nevezme.

| Když | Pak |
|---|---|
| myška dá kuřátku klíč a kuřátko u místa na spaní chvíli klidně stojí | na velkém tlačítku je měsíc, ve dne i v noci; odcházet nikam nemusí |
| kuřátko se u myšky prochází, poskakuje nebo hrabe | měsíc nepřijde, dokud se nezastaví |
| myška hnízdo ukázala, ale klíč ještě nedala | ve dne se spánek nenabízí, od šera ano |
| hra se načte v domečku před klíčem | po klíči přijde měsíc taky hned |
| kuřátko v domečku přespalo | ráno kouká ven a spánek se nabídne, až když vyjde a vrátí se (H262) |
| kuřátko jde nebo letí na domeček zboku nebo zezadu | stěna ho nepustí, sveze se podél ní |
| jde nebo letí zepředu otvorem | dojde až k místu na spaní |
| druhé kuřátko, vlk nebo myška jdou kolem | stěny obejdou |
| kuřátko spí v posteli (domeček, travnatý domeček, úkryt v lese) a ten den jedlo | ráno má plnou energii |
| spí v posteli a nejedlo | ráno má tolik, s kolika usnulo, nejméně 30 % |
| spí venku | jako dřív: 50 %, bez jídla nebo další noc za sebou 30 % |

## Čísla

| Co | Kolik |
|---|---|
| jak blízko místa na spaní se měsíc nabídne | 1,3 m |
| jak dlouho stát | 0,5 vteřiny, po skoku, hrabání a stisku E naprázdno 1,5 vteřiny |
| otvor vepředu | 2,1 m mezi kraji stěn, kuřátko má na šířku 0,8 m |

Stěny jsou kruhy `WebLevel.NEST_WALLS`, nabídka spánku je v `core/night.gd` a energie po noci v `Energy.rest()`.

## Co se nedělá

- Obraz domečku se nemění.
- Kdo u křoví v lese usne sám únavou, spí dál venku před ním (H538).
