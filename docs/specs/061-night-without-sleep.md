# 061 Noc bez povinného spánku

Stav: **zadáno zadavatelem** v plánu 0.3.0 (H603, H642), podrobnosti navrhla AI a čekají na kontrolu (H627, H643, H649, H650, H664 až H669).

**Účel:** noc nikoho nezastaví. Kdo chce spát, jde spát a za pár vteřin je ráno. Kdo nechce, hraje dál a ráno přijde samo.

| Když | Pak |
|---|---|
| začne den | 7 minut je světlo, 1 minutu se stmívá, 2 minuty je noc; posledních 20 vteřin noci se rozednívá |
| je šero nebo noc | kuřátko chodí stejně rychle jako ve dne |
| je noc a kuřátko má aspoň 20 % energie | neusne, ani když stojí |
| je noc, energie je pod 20 % a kuřátko 1,5 vteřiny stojí a nic nedělá | usne, kde je |
| je noc, energie je pod 20 %, ale kuřátko jde, letí, skáče, hrabe, strká nebo chytá ryby | neusne, dokud nedokončí, co dělá, a nezůstane stát |
| je den nebo šero | samo neusne, ani bez energie |
| hráč pošle kuřátko do postele | spí kdykoli, jako dřív; doma, v hnízdě i v úkrytu |
| spalo | energie, místo probuzení, uložení i zvířata na svých místech jsou jako dřív |
| svítá a kuřátko nespalo | je nový den: na všech mapách jsou nové žížalky, zase pomůžou tři pohlazení a veverka se přijde napít a ukáže cestu |
| svítá a kuřátko nespalo | energie se nezmění, hra se neuloží a zvířata zůstanou, kde zrovna jsou |
| svítá a působí duhová žížalka | duha skončí, energie zůstane plná a zase ubývá |
| je šero nebo noc a energie je pod 20 % | nad hlavou je měsíc a rada, kam dál, vede do postele, když na mapě je a dá se do ní jít |
| je šero nebo noc a energie je vyšší | rada vede příběhem; u postele se spánek nabízí dál |
| rada vede do postele a kuřátko se nají, nebo se rozední | rada do postele skončí |
| energie je pod 10 % | i v noci má přednost rada k jídlu ([060](060-energy-and-hunger.md)) |
| hráč nejde spát ani jednou | dohraje celý příběh |
| načte se hra, kterou hráč zavřel v noci, i ze starší verze | je ráno toho dne, který měla uložený, a kuřátko neusne |

## Jak je to udělané

- Jak dlouho co trvá, je v `core/tuning.gd`, kde v tom den zrovna je, ví `core/day_clock.gd`.
- Kdy kuřátko usne, rozhoduje `core/night.gd`. Jestli mu to hrozí, řekne `Game.is_sleepy`.
- Nový den bez spánku pozná `Night.tick()`, obnovu dělá `Game._prepare_morning()`. Level dostane v `start_day()`, jestli kuřátko
  spalo: jen pak smí zvířata přesunout.
- Pro obraz noci: `Game.darkness()` je tma od 0 do 1, `DayClock.seconds_to_night()` vteřiny do noci.

## Co se nedělá

Tmavší noc se světlým kruhem a zívnutí před nocí mají svoje zadání. Kolik kuřátko jedlo a kolikátou noc spalo venku, se počítá dál
od posledního spánku, bdělá noc na tom nic nemění.
