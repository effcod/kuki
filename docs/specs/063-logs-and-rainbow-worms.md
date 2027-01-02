# 063 Jídlo u kmenů a duhové žížalky

Stav: **zadáno zadavatelem** (H632, H634, H635), podrobnosti navrhla AI a čekají na kontrolu (H633, H677 až H679, T113).

| Když | Pak |
|---|---|
| kuřátko stojí u kmene nebo pařezu s jídlem | hlavní tlačítko nabízí hrabání, ťuknout jde i přímo na kmen |
| kuřátko hrábne | odpadne kousek kůry a díra je větší; žížalku poprvé nenajde, podruhé ji najde s poloviční šancí a potřetí vždy |
| žížalka v kmeni je | náhodně za 25 až 50 vteřin z díry vykoukne (`Tuning.FOOD_WORM_PEEKS_EVERY`, H783), u každého kmene jindy; vyjedená díra zůstane 90 vteřin prázdná |
| v kmeni doroste žížalka | s šancí 0,1 je duhová a duhová i vykukuje |
| kuřátko sní duhovou z kmene nebo vyhrabanou z trávy ([068](068-dig-in-grass.md)) | má plnou energii až do rána, stejně jako po té zpod kamene |
| začne nový den, i beze spánku | každá snědená duhová žížalka pod kamenem se s šancí 0,4 vrátí, i na mapách, kde kuřátko zrovna není; jen dokud je po ní důlek, tedy jen první ráno ([074](074-rocks-and-holes.md)) |
| načte se hra, i z 0.2.0, nebo kuřátko přejde na jinou mapu | nehází se, snědená zůstane snědená do dalšího rána |
| pod kamenem žádná nebyla | ani ráno tam není |

Jídlo je na louce v novém kmeni pod cestou, v levelu 2 v novém pařezu u cesty, ve vlčím lese v kmeni za vlkem a
v medvědím lese v pařezu u vchodu. Místa jsou v `MapData.food_logs`, čísla v `core/tuning.gd`, pravidla
v `core/food_spot.gd` a `WormRocks.grow_back()`, obraz ve `world/log_view.gd`.

## Co se nedělá

- Veverčin pařez, kmen u myšky, kláda u medvědice a pařez vedle medvěda jídlo nemají.

## Zbývá vyzkoušet

- S dítětem a na telefonu to nikdo nezkoušel, zvuk odloupnuté kůry nikdo neposlouchal.
