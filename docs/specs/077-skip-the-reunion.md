# 077 Přeskočení přivítání

Stav: **zadáno zadavatelem** pro 0.3.2 (H759), podrobnosti navrhla AI (H760 až H762, T128). Mění H232 a zadání [023](023-mother.md), ostatní v něm platí dál.

Účel: kdo přivítání s mámou už viděl, nemusí na něj znovu čekat. Přeskočením o nic nepřijde.

| Když | Pak |
|---|---|
| přivítání začne | ostatní tlačítka a denní doba zmizí a vpravo nahoře se vynoří », stejné jako v závěru |
| hráč zmáčkne » nebo klávesu N | obraz se krátce zatmí a závěr začne večer u domečku |
| stiskne v kterémkoli kroku | výsledek je stejný jako po dohrání: čtyři plná srdíčka, srdíčko druhého kuřátka, pírko u mámy, kláda pryč, hra uložená |
| stiskne dvakrát rychle za sebou | přeskočí se jen přivítání, závěr se hraje |
| stiskne znovu o chvíli později | přeskočí se i závěr (024) |
| mačká mezerník, Enter nebo E, drží je nebo ťuká jinam | nic se nepřeskočí |
| hra se zavře ve tmě po stisku | po načtení začne závěr, nic z přivítání nechybí |

## Čísla

| Co | Kolik |
|---|---|
| první chvíle přivítání i závěru po něm, kdy přeskočit nejde | 1 s (`Tuning.SKIPS_AFTER`) |

## Co se nedělá

- Zrychlené přehrávání a přeskakování po krocích.
- Otázka, jestli opravdu přeskočit.
