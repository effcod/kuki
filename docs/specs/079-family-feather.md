# 079 Pírko po mamince

Stav: **zadáno zadavatelem** pro 0.3.3 (H763, H764), podrobnosti navrhla AI a čekají na kontrolu (H765). Mění začátek zadání [020](020-feather-and-bear.md): na trní v levelu 4 už pírko není.

Účel: kuřátko má od první mapy něco po mamince a pírko mu řekne, že je někdo z rodiny blízko.

| Když | Pak |
|---|---|
| kuřátko podruhé sekne do trávy na konci louky | z trávy vyletí rezavohnědé pírko ke kuřátku, to ho má vlevo mezi věcmi, hra se uloží |
| hned potom | nad hlavou má obrázek maminky, potom poskočí a zazpívá; třetí seknutí jde hned po tom |
| hráč při té radosti dál mačká | nic se nepokazí, další seknutí přijde hned po ní |
| na mapě je do 12 m někdo z rodiny, koho kuřátko ještě nenašlo | pírko se vznáší vedle kuřátka, chvěje se a svítí, čím blíž, tím víc; stejně se kývá i ikona vlevo |
| druhé kuřátko nebo jeho roští je tam, kde se pírko vznáší | pírko přeletí na druhou stranu |
| nikdo takový na mapě není, nebo je daleko | pírko je jen mezi věcmi, v klidu |
| druhé kuřátko je venku, máma je venku | na ně už nereaguje |
| kuřátko je schované v křoví, nebo postavy vede příběh | pírko se nevznáší |
| máma kuřátko obejme | kuřátko jí pírko vrátí (H285) |

Koho hledá: ve vlčím lese druhé kuřátko, dokud není volné (`Friend.FREE`), v medvědím mámu. Platí to i dřív, než je otevřená past. Směr pírko neukazuje.

## Čísla

| Co | Kolik |
|---|---|
| po kolikátém seknutí se najde | 2 (`Tuning.FAMILY_FEATHER_AT_CUT`), nejpozději se třetím |
| z jaké dálky rodinu cítí | 12 m (`Tuning.FAMILY_FEATHER_FROM`) |
| obrázek maminky a písnička | 2,2 a 1,8 vteřiny, v `content/chicks/` |

## Co se nedělá

- Šipka k rodině, další bílé pírko, sbírání barevných pírek.
