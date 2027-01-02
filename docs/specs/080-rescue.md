# 080 Vysvobození druhého kuřátka

Stav: **zadáno zadavatelem** pro 0.3.3 (H412, H768, H769), podrobnosti navrhla AI (H770 až H772).

Účel: druhé kuřátko si hráč najde a vysvobodí sám a ono mu za to ukáže cestu k medvědovi.

| Když | Pak |
|---|---|
| vlk je v pasti a kuřátko přijde k roští | roští se zatřese a druhé kuřátko pípne; v lehčí hře jednou vykoukne a má nad hlavou vlka, v těžší se neukáže |
| past je otevřená | druhé kuřátko zůstává v roští a občas pípne, zblízka hlasitěji; hlavní má po prvním pípnutí chvíli otazník, nad roštím bublina není |
| kuřátko stojí u roští a past je otevřená | hlavní tlačítko i ťuknutí na roští nabídnou odtáhnout větev |
| odtáhne větev | větev odlétne, díra je větší a ozve se pípnutí; po poslední druhé kuřátko vyskočí a přivítají se |
| přivítali se a vlk už dal píšťalku | druhé kuřátko ukáže křídlem k tmavým smrkům, kamera se tam podívá a smrky se rozestoupí |
| vlk ještě píšťalku nedal | smrky počkají na něj, na pořadí nezáleží |
| hráč tápe | rada vede k roští, potom k průchodu |
| hra se načte před vysvobozením | druhé kuřátko je v roští a drží ho zase všechny větve |
| hra se načte po vysvobození, nebo hráč mezitím odešel | druhé kuřátko je u něj a cesta je otevřená rovnou |

Čísla jsou v `core/tuning.gd`: počet větví 3, pípnutí po 6 s slyšitelné do 14 m, hlasitější od 5 m, otazník 2,5 s, pohled na smrky 2,6 s.

## Co se nedělá

- Déšť, duha a cesta domů ([plán](../plans/rescue-rain-rainbow.md)), nachlazení, hra bez druhého kuřátka.
- Šipka ani bublina, která by prozradila, kde druhé kuřátko je.
