# Hry a sbírání

Stav: **odsouhlaseno zadavatelem 30. 12. 2026**, 31. 12. 2026 přesunuto z verze 0.2.0 do dalších. Nepiš ho znovu, vycházej z něj. Až se bude stavět, dostane každý úkol vlastní zadání ve [specs/](../specs/)
a tenhle soubor se smaže.
Podklady: H406, H416, [K N60](../ideas.md#k-n60-hra-na-schovávanou), náměty N18, N30, N33, N53 a N54.

**Cíl:** důvody vracet se na místa, která už hráč zná.

## Úkoly, všechny zároveň

| # | Úkol | Upřesnění |
|---|---|---|
| 1 | **Schovávaná** (N60) | V levelu 4, když je medvěd pryč a druhé kuřátko chodí s námi. Začíná se u pikoly, což je spadlý kmen u máminy dutiny, a role se střídají. Po nalezení se závodí k pikole. **Nemá pevný počet kol:** když jedna hra skončí, nic se neděje a kdo zase přijde k pikole, může začít znovu. **Přerušit jde kdykoli**, i několikerým zapískáním za sebou (navrhni třikrát do 4 vteřin): přiběhne vlk i schované nebo hledající kuřátko. Přeruší ji i odchod z lesa. Čas a energie při ní stojí, výhra vrátí jedno ztracené srdíčko, nejvýš jednou za den. V lehčí hře se křoví se schovaným občas zatřese, v těžší jen zašustí. |
| 2 | **Žabí kapela** (9) | Po dokončené písničce je každý leknín tón. Kuřátko hraje skákáním, žába poslední melodii zopakuje a lekníny svítí. Přechod po leknínech tam i zpět funguje dál a do vody se kvůli kapele nepadá. |
| 3 | **Pírka sourozenců** (5) | Louka modré, level 2 bílé, level 3 žluté. Vidět jsou zdálky, dosáhne na ně jen druhý stupeň skoku nebo letu z [Hudby a radosti](music-and-joy.md). Doma je kuřátko připne k rodinné fotografii a sourozenec zapípá svým hlasem. V příběhu nic nezavírají a srdíčko za ně není. Mámino a tátovo pírko se nemění. |
| 4 | **Poklad v hlíně** (N54, N30) | Hrabání občas najde poklad místo žížalky navíc, nikdy místo té jediné. Je jich šest, každý jiný a jen jednou, žádný není potřeba. Doma jsou vidět na poličce, prázdná místa ukazují obrys. Hráč, který hrabe běžně, najde první do druhého dne a všechny zhruba za deset. |
| 5 | **Maja čaruje** (10) | Kámen Maja nadnese kouzlem: méně pokusů, víc energie za pokus, duhové jiskry a vlastní zvuk. Juli tlačí jako dosud. Celkem stojí kámen obě stejně. Platí na kameny ve všech levelech a v obou náročnostech, je to schopnost Maji, ne lehčí hra. Kde se to liší od číslic v `content/difficulties/`, ulož to k datům kuřátka. |

## Pozor na

- Úkoly 3 a 4 mění domeček. Kde bude fotografie s pírky a kde polička, navrhne autor úkolu 3 jako první věc, pošli to autorovi úkolu 4. V záběru závěru musí domeček vypadat dobře.
- Schovávaná potřebuje, aby druhé kuřátko umělo hledat férově: nesmí vědět, kde hráč je, jen co vidí a slyší.
- Kdo má druhé kuřátko doma nachlazené nebo ho nevysvobodil, u pikoly žádnou nabídku nevidí.

## Hotovo, když

- schovávaná jde přerušit v každé fázi a po přerušení jsou obě kuřátka i vlk na dosah a nic nezůstane zatmavené nebo zamčené
- hráč v review si schovávanou zahraje aspoň pětkrát za sebou a řekne, jestli je to pořád zábava a jestli jde vyhrát i prohrát
- uložená hra si pamatuje pírka, poklady i to, že dnešní srdíčko už padlo

## Podrobnosti z přípravy

Návrhy AI, kterých se drž, dokud zadavatel neřekne jinak.

- **Pírka sourozenců:** stačí, když se pírko sebere ve vzduchu při dost vysokém skoku, vylézt nikam není potřeba. Nedávej je ke kameni, který jde odtlačit. Srdíčko za ně není (H107). Ukládej přes `Character.deeds`. Fotku mění i závěr (024).
- **Žabí kapela:** přechod po leknínech tam i zpět musí fungovat dál (H54, H76, H91).
- **Maja čaruje:** jen kámen, další kouzla až po vyzkoušení. Naplňuje „později“ z H63. Schopnost patří do dat kuřátka v `content/chicks/`.

## Co se od napsání změnilo

- Hra se od 0.2.0 ovládá i ťuknutím. Každá nová věc, se kterou se dá něco dělat, na ně musí reagovat stejně jako na hlavní tlačítko.
- V medvědím lese se dá spát v úkrytech.
- Druhé kuřátko po otevření pasti zatím vyběhne samo, jen pomaleji.
