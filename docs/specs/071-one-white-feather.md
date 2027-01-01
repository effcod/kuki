# 071 Jedno pírko za lekníny

Stav: **zadáno zadavatelem** pro 0.3.1, podrobnosti navrhla AI a čekají na kontrolu (H720 až H723, T126). Mění počet a místa ze zadání [065](065-white-feathers.md), řádka nahoře, mávnutí a tlačítko platí dál.

Účel: bílé pírko je odměna za cestu přes jezero. Ve hře je jen jedno, druhé přibude ve verzi 0.4.0 u medvěda.

| Když | Pak |
|---|---|
| kuřátko přejde lekníny v levelu 2 | vidí pírko v trávě na pravém břehu: je malé, bílé, točí se a září |
| dojde k němu nebo na něj hráč ťukne | sebere ho, mávnout jde hned a hra se uloží; trénink ani mávnutí k tomu nepotřebuje |
| jde rovnou po cestě do vlčího lesa | pírko mine asi o dva metry a zůstane ležet |
| vrátí se pro ně později, třeba i po konci příběhu | leží tam pořád |
| je na louce nebo u vchodu do levelu 2 | žádné pírko tam není |
| načte se hra z 0.3.0 s pírkem z louky, s tím druhým nebo s oběma | kuřátko má jedno mávnutí a na břehu už nic neleží |
| načte se hra z 0.3.0 bez pírka nebo starší | pírko čeká na břehu |
| příběh se dohraje bez pírka | nic se neděje, příběh ho nepotřebuje |

## Čísla

| Co | Kolik |
|---|---|
| místo | level 2, `white_feather` v `map.tres`, asi 3 m za posledním leknínem |
| jak blízko musí kuřátko být | 0,9 m |
| šířka obrázku | 0,3 m (dřív 0,54) |
| mávnutí celkem | 1 (`Tuning.WHITE_FEATHERS`) |

## Uložené hry

Skutek `white_feather_meadow` se při načtení změní na `white_feather_web_meadow` a zmizí. Druhé pírko tak dostane v 0.4.0 vlastní skutek podle své mapy a nikdo ho nebude mít předem.

## Co se nedělá

- Druhé pírko a cokoli kolem medvěda, nápověda, kde pírko leží.
- Pírko, které visí ve vzduchu: kód i jeho testy zmizely.
