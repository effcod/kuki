# 060 Energie a hlad

Stav: **zadáno zadavatelem** v plánu 0.3.0, podrobnosti navrhla AI a čekají na kontrolu (H660 až H663).

**Účel:** energie přestane překážet. Dítě může deset minut běhat a hlad ho jen připomene, nic mu nevezme.

| Když | Pak |
|---|---|
| kuřátko chodí | plná energie vydrží v lehčí hře asi 11 minut chůze, v těžší asi 9 |
| energie klesne pod 25 % | nad hlavou se na 5 vteřin ukáže žížalka, v obou náročnostech stejně |
| klesne pod 10 % | žížalka 5 vteřin bliká; rada, kam dál, vede k nejbližšímu jídlu, ať je jakkoli daleko |
| dojde úplně | žížalka zůstane, dokud kuřátko nedostane energii, po 10 vteřinách píská a chodí na polovinu rychlosti |
| energie dojde, ale hráč jde dál | skákat, létat, hrabat i strkat smí, let je stejně rychlý a dlouhý |
| je den | kuřátko samo neusne, ani bez energie |
| sní žížalku, nebo rybu, kterou chytilo hlavou | přibude 66 % |
| sní duhovou žížalku | energie je plná a do rána neubývá, jako dřív |
| strčí do kamene | ukazatel zvýrazní kousek, který ubyl; u skoku, hrabání a letu ne |
| načte se hra ze starší verze | pokračuje s energií, jakou měla |

## Čísla

Jsou v `core/tuning.gd`, co se liší v těžší hře, v `content/difficulties/hard/`.

| Co | Lehčí | Těžší |
|---|---|---|
| vteřina chůze | 0,00156 | ×1,2 (`walking_cost`) |
| strčení do kamene | 0,0133 | 0,0267 (`push_energy`), dvakrát víc jako dřív |
| skok, hrabání nebo potopení hlavy, let | 0,0033, 0,0067, 0,01 | stejně |

## Co se nedělá

Energie po noci (100, 50 a 30 %; v posteli od 0.3.1 nikdy míň než večer, [070](070-grass-house-and-morning.md)) a tři pohlazení po 5 % zůstávají. Kdy kuřátko usne v noci, je v zadání 061.
