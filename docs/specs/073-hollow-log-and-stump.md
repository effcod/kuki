# 073 Žížalka v dutém kmeni a ve štěrbině pařezu

Stav: **zadáno zadavatelem** pro 0.3.2, podrobnosti navrhla AI a čekají na kontrolu (H744 až H747). Mění vzhled ze zadání [063](063-logs-and-rainbow-worms.md), pravidla hledání platí dál.

Účel: kmen a pařez vypadají jako dřevo, ne jako hlína, a je jasné, odkud žížalka kouká.

| Když | Pak |
|---|---|
| žížalka na kmeni vykoukne | kouká z jeho dutého levého konce, spodek jí zakrývá okraj kůry |
| žížalka na pařezu vykoukne | kouká z malé tmavé štěrbiny ve dřevě |
| kuřátko hrábne a nic nenajde | odlétne kůra, díra se nezvětší a hlína nikde není |
| kuřátko žížalku najde | vytáhne ji z díry a sní, obyčejnou i duhovou |
| stojí přitom před dírou a zakrývá ji | vytáhne žížalku vedle sebe |
| žížalka je snědená | kmen je prázdný, na pařezu zůstane jen štěrbina |
| doroste nová | zase vykoukne |
| kuřátko jde loukou | kopretiny mají tři celé květy |

## Čísla

| Co | Kolik |
|---|---|
| velikost žížalky | v kmeni 0,8, ve štěrbině 0,46 |
| šířka štěrbiny | 0,35 m |
| kdy kuřátko díru zakrývá | je od ní do stran méně než 0,75 m |

Obrázky vyrábí `tools/make_logs.py`, polohy děr jsou ve `world/log_view.gd`.

## Co se nedělá

- Změna šancí, míst a energie, žížalky pod kameny (tam hlína zůstává) a listí u myšky.
- Bříza: zbytky bílého papíru u kmene má dál, chce vlastní výřez.
