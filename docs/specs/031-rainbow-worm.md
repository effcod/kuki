# 031 Duhová žížalka pod kamenem

Stav: **zadáno zadavatelem** (2026-12-30, H265 a H266), podrobnosti navrhla AI a čekají na kontrolu (H267 až H269 a H289). Šance na žížalku je podle H288.
Kameny v dalších levelech **zadal zadavatel** (2026-12-30, H375), podrobnosti jsou H376 až H384 a taky čekají na kontrolu.
Kolik strčení je potřeba a jak důlek zaroste, **mění** [074](074-rocks-and-holes.md).

Na louce v levelu 1 jsou kromě kamene s dřívkem čtyři další kameny. Každý jde odvalit.
V levelech 2 a 3 jsou taky čtyři a v levelu 4 tři, v každé nové hře jinde.

| Když | Pak |
|---|---|
| kuřátko stojí u kamene | tlačítko nabídne strčení |
| kuřátko strká | kámen se pokaždé víc zakýve; v lehčí hře je u větších kamenů nad hlavou řada, kolik strčení zbývá, v těžší ne |
| strčí naposledy, podle velikosti kamene poprvé až potřetí | kámen se odvalí, zůstane po něm důlek a rozhodne se, jestli v něm žížalka je: v lehčí hře se 75% pravděpodobností, v těžší s 50%, u každého kamene zvlášť |
| žížalka tam je | vykukuje z důlku |
| žížalka tam není | důlek je prázdný, kuřátko nad ním zavrtí hlavou jako po marném hrabání a tlačítko hrabání nenabídne |
| kuřátko odejde jinam, přijde o srdíčka nebo se hra načte | co pod kamenem bylo, se už nemění; stát se může, že není pod žádným |
| jedno strčení | stojí v lehčí hře 1,3 % a v těžší 2,7 % energie, stejně jako u kamene s dřívkem; ubraný kousek na ukazateli chvíli svítí |
| druhé kuřátko stojí tam, kam se má kámen skutálet | uhne a počká, dokud hráč od kamene neodejde (H384) |
| v cestě stojí někdo, kdo neuhne, třeba přivolaný vlk | kámen se jen zakýve a strčení energii nebere (H383) |
| kámen se odvalil nebo kuřátko snědlo duhovou žížalku | hra se hned uloží (H382) |
| kámen se valí | skončí tam, kde nezavře cestu, neleží ve vodě, na hlíně ani na jiné věci; kuřátko nepřejede ani nezavře |
| kuřátko stojí u duhové žížalky | tlačítko nabídne hrabání a kuřátko ji sní stejně jako obyčejnou |
| kuřátko ji nesní hned | počká, i do dalšího dne |
| kuřátko ji sní | energie je hned plná a do dalšího spánku nebo svítání ([061](061-night-without-sleep.md)) neubývá, ani po odchodu na jinou mapu; kolem ukazatele energie běží duha |
| hráč hru vypne a zase spustí, než kuřátko usne | duha i plná energie zůstanou až do spánku (H387) |
| kuřátko pak spí | duha zmizí a počítá se, že se ten den najedlo |
| hra se načte | odvalené kameny zůstanou odvalené a snědené žížalky snědené; strčení do neodvaleného kamene se počítají znovu |
| začne nový den | snědená žížalka se může pod kámen vrátit, viz [063](063-logs-and-rainbow-worms.md), jinak důlek zarůstá a druhé ráno zmizí |
| kuřátko přijde v jiném levelu o všechna srdíčka | kameny i žížalky zůstanou, jak byly |
| začne nová hra | na louce leží kameny stejně, v levelech 2 až 4 jinde |
| hráč se vrátí do levelu nebo hru načte | leží tam, kde předtím |
| uložená hra je z doby, kdy kameny v dalších levelech odvalit nešly | po načtení tam jsou |

Kam se který kámen smí skutálet, je v `map.tres` každé mapy (`RockData.rolls_to`).
V levelech 2 až 4 je v `MapData.rocks` 29, 30 a 18 míst, ze kterých si hra kameny vybírá. Žádné nezavře cestu ani úkol,
ať leží kámen na něm, nebo se z něj odvalí: hlídá to `tests/scattered_rocks_test.gd`.
