# 031 Duhová žížalka pod kamenem

Stav: **zadáno zadavatelem** (2026-12-30, H265 a H266), podrobnosti navrhla AI a čekají na kontrolu (H267 až H269 a H289). Šance na žížalku je podle H288.

Na louce v levelu 1 jsou kromě kamene s dřívkem čtyři další kameny. Každý jde odvalit.

| Když | Pak |
|---|---|
| kuřátko stojí u kamene | tlačítko nabídne strčení |
| kuřátko strká | kámen se pokaždé víc zakýve; Maja vidí nad hlavou řadu, kolik strčení zbývá, Juli ne |
| strčí popáté (Maja) nebo poosmé (Juli) | kámen se odvalí, zůstane po něm důlek a rozhodne se, jestli v něm žížalka je: Maje se 75% pravděpodobností, Juli s 50%, u každého kamene zvlášť |
| žížalka tam je | vykukuje z důlku |
| žížalka tam není | důlek je prázdný, kuřátko nad ním zavrtí hlavou jako po marném hrabání a tlačítko hrabání nenabídne |
| kuřátko odejde jinam, přijde o srdíčka nebo se hra načte | co pod kamenem bylo, se už nemění; stát se může, že není pod žádným ze čtyř |
| jedno strčení | stojí Maju 4 % a Juli 8 % energie, stejně jako u kamene s dřívkem |
| kámen se valí | skončí tam, kde nezavře cestu, neleží ve vodě, na hlíně ani na jiné věci; kuřátko nepřejede ani nezavře |
| kuřátko stojí u duhové žížalky | tlačítko nabídne hrabání a kuřátko ji sní stejně jako obyčejnou |
| kuřátko ji nesní hned | počká, i do dalšího dne |
| kuřátko ji sní | energie je hned plná a do dalšího spánku neubývá, ani po odchodu na jinou mapu; kolem ukazatele energie běží duha |
| kuřátko pak spí | duha zmizí a počítá se, že se ten den najedlo |
| hra se načte | odvalené kameny zůstanou odvalené a snědené žížalky snědené; strčení do neodvaleného kamene se počítají znovu |
| kuřátko přijde v jiném levelu o všechna srdíčka | kameny i žížalky zůstanou, jak byly |

Kam se který kámen smí skutálet, je v `content/maps/meadow/map.tres` (`RockData.rolls_to`).
Kameny v levelech 2 až 4 zatím odvalit nejdou.
