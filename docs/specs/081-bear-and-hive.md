# 081 Medvěd a úl

Stav: **zadáno zadavatelem** pro 0.3.3, podrobnosti navrhla AI (H773 až H777). Mění zadání [020](020-feather-and-bear.md), [021](021-blocked-tree.md) a [022](022-bee-hive.md), ostatní v nich platí dál.

Účel: medvěda jde vyhnat i potichu, bez vlka. Kdo se k úlu dostane, toho třetí výskok nikdy nezklame.

| Když | Pak |
|---|---|
| kuřátko třikrát vyskočí pod úlem, medvěd kdekoli v lese a v jakémkoli stavu | úl spadne a včely medvěda vyženou; spící se lekne, vyskočí a uteče, po kuřátku nejde |
| kuřátko je pod úlem | ikona skoku je vždy, dokud úl visí |
| zapíská do 12 m od ležícího medvěda | vzbudí ho a vlk ho potom drží (021) |
| zapíská dál | medvěd spí dál, vlk přiběhne a má nad sebou úl, dokud je medvěd v lese |
| medvěd už honí | hvizd platí na každou vzdálenost, vlk ho stihne chytit |
| pípne do 7 m od spícího | medvěd otevře oko, stejně jako po skoku; kdo se potom nehne, tomu nic neudělá |
| kuřátku dojdou srdíčka | medvěd spí, kláda je na začátku, úl je celý a mámino pírko kuřátku zůstane |
| hráč neví, kudy kam | rada vede ke kládě; kdo ji už zkusil, toho k úlu |

## Čísla

| Co | Kolik |
|---|---|
| odkud hvizd vzbudí spícího | 12 m (`Tuning.BEAR_HEARS_WHISTLE_FROM`), k přední straně a pravému konci klády je to od něj 12,2 až 15,5 m a k úlu 14,2 m; levý konec klády je blíž (11,4 m) a hvizd odtud ho vzbudí |
| odkud pípnutí otevře oko | 7 m (`Tuning.BEAR_HEARS_PEEP_FROM`) |
| kolik výskoků shodí úl | 3 (`Tuning.HIVE_JUMPS`) |

## Co se nedělá

- Zastavení při otevřeném oku a plížení do 7 m se nemění.
- Rozhoupaný úl medvěda nebudí, vzbudí ho až pád.
