# 063 Jídlo u kmenů a duhové žížalky

Stav: **zadáno zadavatelem** (H632, H634, H635), podrobnosti navrhla AI a čekají na kontrolu (H633, H677 až H679, T113).

| Když | Pak |
|---|---|
| kuřátko stojí u kmene nebo pařezu s jídlem | hlavní tlačítko nabízí hrabání, ťuknout jde i přímo na kmen |
| kuřátko hrábne | odpadne kousek kůry a díra je větší; žížalku najde se stejnou šancí jako v trsu ([062](062-worm-tufts.md)) |
| žížalka v kmeni je | každých 5 vteřin z díry vykoukne; vyjedená díra zůstane 90 vteřin prázdná |
| v trsu nebo v kmeni doroste žížalka | s šancí 0,1 je duhová a duhová i vykukuje |
| kuřátko duhovou z trsu sní | má plnou energii až do rána, stejně jako po té zpod kamene |
| začne nový den, i beze spánku | každá snědená duhová žížalka pod kamenem se s šancí 0,4 vrátí, i na mapách, kde kuřátko zrovna není |
| načte se hra, i z 0.2.0, nebo kuřátko přejde na jinou mapu | nehází se, snědená zůstane snědená do dalšího rána |
| pod kamenem žádná nebyla | ani ráno tam není |

Jídlo je na louce v novém kmeni pod cestou, v levelu 2 v novém pařezu u cesty, ve vlčím lese v kmeni za vlkem a
v medvědím lese v pařezu u vchodu. Místa jsou v `MapData.food_logs`, čísla v `core/tuning.gd`, pravidla
v `core/food_spot.gd` a `WormRocks.grow_back()`, obraz ve `world/log_view.gd`.

## Co se nedělá

- Veverčin pařez, kmen u myšky, kláda u medvědice a pařez vedle medvěda jídlo nemají.

## Zbývá vyzkoušet

- S dítětem a na telefonu to nikdo nezkoušel, zvuk odloupnuté kůry nikdo neposlouchal.
