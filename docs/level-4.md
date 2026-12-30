# Level 4: Medvědí les

Stav: příběh **schválen zadavatelem** (2026-12-30, H106 až H108). Level je ve hře celý od příchodu
až po závěrečnou animaci. Mapu, zadání částí a čísla navrhla AI. Podle čeho vznikl, je v [prompts/level-4.md](prompts/level-4.md).

## Stav částí

| Zadání | Stav |
|---|---|
| [019](specs/019-bear-forest.md) přechod a mapa | postavené, čeká na vyzkoušení zadavatelem |
| [020](specs/020-feather-and-bear.md) pírko a medvěd | postavené, čeká na vyzkoušení zadavatelem |
| [021](specs/021-blocked-tree.md) zavalený strom a píšťalka | postavené, čeká na vyzkoušení zadavatelem |
| [022](specs/022-bee-hive.md) včelí úl | postavené, čeká na vyzkoušení zadavatelem |
| [023](specs/023-mother.md) máma | postavené, čeká na vyzkoušení zadavatelem |
| [024](specs/024-finale.md) závěrečná animace | postavená, začne sama po přivítání s mámou, čeká na vyzkoušení zadavatelem |

## O čem je

Finále verze 1.0. Kuřátka jdou po medvědích stopách do tmavého lesa a najdou tam mámu. Schovává se v dutém stromě
a ven nemůže, protože vchod zavalila kláda a kolem chodí medvěd. Hra začala tím, že kuřátko usínalo samo a plakalo.
Končí tím, že usne u mámy pod křídlem.

## Děj

| # | Úkol | Co se stane |
|---|---|---|
| 1 | Pírko | Hned na kraji lesa visí na trní béžové pírko. Kuřátku se nad hlavou ukáže fotografie a na ní máma. |
| 2 | Spící medvěd | Medvěd spí u cesty. Kuřátka se plíží kolem. Když otevře oko, musí hráč zastavit, jinak medvěd vyrazí. |
| 3 | Zavalený strom | Z dutého stromu se ozve tiché kvoknutí. Kláda je na dvě kuřátka moc těžká, nad hlavou se objeví píšťalka. |
| 4 | Píšťalka | Vlk přiběhne, jenže pískot probudí medvěda. |
| 5 | Včelí úl | Vlk medvěda asi 20 vteřin drží (H83). Kuřátka mezitím doběhnou ke stromu s úlem a třemi výskoky ho shodí. Včely medvěda zaženou. |
| 6 | Máma | Vlk odtáhne kládu, máma vyběhne a přivítají se. Kuřátko jí dá její béžové pírko (H285). |
| 7 | Závěr | Animace s fotkou, viz níže. |

## Závěrečná animace

Zadavatel chce hezké uzavření: nalezená rodina se vyfotí a fotka se pověsí v domečku. Průběh navrhla AI,
podrobně je v [024](specs/024-finale.md) a zadavatel ho posoudí ve hře.

| # | Co je vidět |
|---|---|
| 1 | Podvečer před domečkem. Máma, Juli a Maja se k sobě přitulí, vlk leží v pelíšku a strčí do záběru čumák. |
| 2 | Blesk. Obraz na chvíli ztuhne a změní se ve fotku. |
| 3 | V domečku kuřátko fotku pověsí **vedle staré rodinné fotografie**. Na jedné zdi je tak celá rodina i ta, kterou už našlo. |
| 4 | Na staré fotografii se jeden po druhém rozzáří a povyskočí Juli, Maja a máma, která teprve teď vystoupí ze stínu. Táta a tři kuřátka ve stínu zůstanou. |
| 5 | Kuřátka se schoulí mámě pod křídla a usnou. Venku houká sova jako první noc, tentokrát se nikdo nebojí. |
| 6 | Titulek Kuki, autor, testeři Juli, Maja a Sima a autoři hudby a zvuků, česky a anglicky. |
| 7 | Ráno leží ve schránce zelené pírko z tátova ocasu, pozvánka do verze 2.0. Hráč může dál volně chodit po všech mapách. |
| 8 | Kdo si pírko vezme, tomu se ukáže fotografie s tátou a potom jednou „Pokračování příště“ se dvěma tlačítky: hrát dál a konec (H286). |

Animace trvá asi minutu, jde přeskočit tlačítkem » a bez zásahu se dohraje sama, stejně jako líhnutí.
Nová fotka zůstane v domečku viset i po načtení uložené hry.

## Pravidla

| Když | Pak |
|---|---|
| vlk ještě není volný | tmavý les je zavřený, píšťalku tak má každý, kdo do něj vejde |
| medvěd kuřátko chytí | ubude srdíčko a kuřátko odskočí |
| dojdou všechna srdíčka | setmí se, zůstane pár pírek, bez krve; začíná se znovu na kraji lesa: medvěd spí a pírko je zase na trní; kdo už medvěda vyhnal, jen se vrátí na kraj |
| vlk odběhne dřív, než spadne úl | přivolat ho jde hned znovu |
| máma je volná | každému kuřátku pošle jeho srdíčko, hrané tak má čtvrté, a hra se uloží |
| kuřátko odvalí kámen | jsou tu tři, v každé hře jinde a nikdy v cestě na útěku před medvědem ([031](specs/031-rainbow-worm.md)) |
| hraje se za Maju | děj je stejný, jen si kuřátka vymění role; medvěd je o něco mírnější ([030](specs/030-difficulty.md)) |

## Co je zatím dočasné nebo chybí

- Hlasy kuřátek jsou dočasné, nahrají se doma (T13).
