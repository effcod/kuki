# 062 Žížalky v trsech trávy

Stav: **zadáno zadavatelem** (H628, H629, H630), podrobnosti navrhla AI a čekají na kontrolu (H631, H670 až H676, T112).

Jídlo má být vidět z dálky a na mnoha místech, aby ho dítě našlo bez čtení. Kypré záhony z map zmizely.

| Když | Pak |
|---|---|
| v trsu je žížalka | trs se každých 5 vteřin zavrtí a žížalka z něj vykoukne; zblízka je slyšet šustění |
| kuřátko stojí u trsu | hlavní tlačítko nabízí hrabání, jinde v trávě se dál skáče a létá (H407) |
| hráč na trs ťukne | kuřátko k němu dojde a jednou hrábne |
| kuřátko hrábne poprvé | tráva se rozhrne, žížalka v ní ještě není |
| hrábne podruhé | žížalku najde s poloviční šancí, jinak znovu rozhrne trávu |
| hrábne potřetí | žížalku najde vždycky a hned ji sní |
| trs je vyjedený | nevrtí se a nic nenabízí; po 90 vteřinách je v něm nová žížalka a hned se zavrtí, ve dne i v noci a i když je kuřátko na jiné mapě |
| začne nový den, i beze spánku | žížalka je ve všech trsech |
| kuřátko je vyčerpané | rada vede k nejbližšímu trsu se žížalkou |
| načte se hra, i starší | trsy jsou jako v nové, neukládá se o nich nic |

Na každé mapě je 6 až 8 trsů, aspoň dva kousek od místa, kam kuřátko přichází. Žádný není u vlka, u medvěda, u vody ani za
stromem. Místa jsou v `MapData.tufts`, čísla v `core/tuning.gd`, pravidla v `core/food_spot.gd` a obraz ve `world/food_view.gd`.

## Co se nedělá

- Listí v dutém kmeni u myšky ([018](018-leaves-in-the-log.md)) a hlína pod ním zůstávají, jak jsou.
- Duhová žížalka v trsu a jídlo u kmenů jsou v zadání 063.

## Zbývá vyzkoušet

- S dítětem a na telefonu to nikdo nezkoušel, šustění trsu nikdo neposlouchal.
