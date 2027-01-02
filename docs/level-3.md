# Level 3: Vlk v pasti

Stav: příběh **zadán zadavatelem** (2026-12-29, H65 až H78), mapa a podrobnosti **schválené** (H79 až H85).
Level je ve hře celý, stav částí je v tabulce na konci.

## O čem je

Za jezerem začíná les. Kuřátko v něm najde vlka chyceného v pasti. Vlk je hladový a rozrušený, kouše každého,
kdo přijde s prázdnou. Kuřátko mu chytí rybu, vlk se uklidní a nechá si otevřít past. Z vlka je
kamarád na celý život. V houští celou dobu vězí druhé kuřátko, to hlavní vysvobodí a ono mu ukáže cestu dál.

V textu je druhé kuřátko **Maja**. Kdo hraje za Maju, najde Juli.

## Cesta přes jezero (konec levelu 2)

Žába u jezera zakváká melodii a u každého tónu se rozsvítí jeden leknín. Kuřátko po nich přeskáče ve stejném
pořadí: nejdřív 3 tóny, potom 4 a nakonec 5. Po poslední písničce zůstane
jedna řada leknínů a jde po ní skákat tam i zpět. V lehčí hře je rovná a jde i přejít ([048](specs/048-easier-pads.md)).
Kdo má natrénovaný let, může jezero přeletět i bez písničky.

## Mapa

Měří asi 40 × 26 m, je tedy o něco menší než level 2, protože se po ní chodí tam a zpátky.

```
 ┌──────────────────────────────────────────────────────────┐
 │  smrky      KEŘ                        HOUŠTÍ      smrky │
 │             (dřívko)                   (schovaná         │
 │                                         Maja)            │
 │                                                    tmavý │
 │ ← JEZERO ═════ cesta ═══════ VLK ═════════════════ LES   │
 │   (level 2)                (v pasti)          (otevře se │
 │                                                po obou) │
 │     HLÍNA                                                │
 │     (žížalky)      TŮŇ                                   │
 │                    (ryby)                          smrky │
 └──────────────────────────────────────────────────────────┘
```

Vlk je uprostřed, od příchodu je vidět i slyšet dřív, než může kousnout. Kolem něj je dost místa, dá se bezpečně
obejít. V těžší hře ale zavrčí i na cestě ([030](specs/030-difficulty.md)). Keř, tůň i dost trávy na hrabání leží na bližší straně, takže se k nim kolem vlka nemusí.

Čtyři kameny k odvalení leží v každé hře jinde ([031](specs/031-rainbow-worm.md)).

## Úkoly

| # | Úkol | Co se stane |
|---|---|---|
| 1 | Hladový vlk | Vlk kňučí a nad hlavou má rybu. Kdo jde blíž bez ryby, na toho zavrčí. Kdo přijde až k němu, toho kousne: ubude srdíčko a kuřátko odskočí. |
| 2 | Dřívko z keře | Kuřátko u keře použije srp a uřízne dřívko. Když už je i myška volná, srp se přitom zlomí. |
| 3 | Prut | Kuřátko si ze dřívka hned vyrobí prut, přibude jako ikona. |
| 4 | Ryba | U tůně kuřátko nahodí prut. Hráč klepne, když se splávek potopí, celkem třikrát. Postup ukazují tři rybky nad kuřátkem. Klepnutí jindy nic nepokazí. Od 0.3.4 jde ryba chytit i hlavou bez prutu (H790). |
| 5 | Krmení | Kousek od vlka tlačítko nabídne hodit rybu. Vlk ji sní, uklidní se a už nekouše. |
| 6 | Past | Kuřátko otevře past klíčem od myšky. Vlk vyskočí a má radost. |
| 7 | Maja | Pípá v houští, drží ji tři větve. Kuřátko je odtáhne, Maja vyskočí, přivítají se a ona od té chvíle chodí s námi. Při příštím návratu domů se rozsvítí na rodinné fotografii (H305). |
| 8 | Píšťalka | Vlk dá kuřátku píšťalku a odběhne k domečku. Tam má pelíšek a spí v něm. |
| 9 | Cesta dál | Až jsou volní oba, Maja ukáže křídlem na tmavé smrky a ty se rozestoupí ([080](specs/080-rescue.md)). |

## Píšťalka

Je to ikona, která kuřátku zůstane. Po klepnutí se ozve pískot a vlk do 5 vteřin přiběhne z okraje obrazovky,
v kterémkoli levelu. Když zrovna spí v pelíšku a kuřátko ho vidí, vstane a přiběhne odtamtud.

## Srdíčka

- Kuřátko má 3, barvu mají podle něj: Juli červená, Maja duhová. Ubývají kousnutím, spánek je nedoplní.
- Kdo přijde o všechna, začne level od začátku u jeho vchodu a má zase 3 (H245).
- Kousnutí může být trochu drastické, s trochou krve, ale ne moc.

## Aby se hra nikde nezasekla

| Kdo přijde | Co se stane |
|---|---|
| bez klíče | Nakrmený vlk má nad hlavou klíč a myšku. Kuřátko se vrátí do levelu 2, vysvobodí ji a klíč dostane. |
| bez vysvobozené myšky | Srp se u keře nezlomí, zlomí se až u pavučiny. |
| po ztrátě srdíček | Level začíná od začátku: keř je zase celý, vlk hladový a zlomený srp se vrátí. Klíč, lekníny a všechno z levelů 1 a 2 zůstane. |
| s malou energií | V trávě hned u příchodu se dají vyhrabat žížalky. Kdo usne v lese, ráno je unavený, ale pokračuje dál. |
| bez vysvobozené Maji | Smrky zůstanou zavřené. Maja pípá a rada vede k houští, nejde ji minout. |
| letem přes jezero | Žába mu lekníny pro cestu zpět vynoří sama. |

## Stav částí

Každá část jde vyzkoušet samostatně a má krátké zadání v [specs/](specs/).

| # | Část | Co půjde vyzkoušet | Stav |
|---|---|---|---|
| 1 | Klíč místo železa | Myška dá klíč, srp kuřátku zůstane. | ve hře, vyzkoušeno ([008](specs/008-key-instead-of-iron.md)) |
| 2 | Žabí písnička | Přechod jezera po leknínech tam i zpět. | ve hře, vyzkoušeno, změny H134 a H135 na vyzkoušení čekají ([010](specs/010-frog-song.md)) |
| 3 | Přechod a mapa | Příchod do lesa a návrat do levelů 2 a 1. | ve hře, čeká na vyzkoušení ([011](specs/011-wolf-forest.md)) |
| 4 | Druhé kuřátko | Schované v houští, hráč ho vysvobodí a potom chodí s námi. | ve hře, čeká na vyzkoušení ([013](specs/013-second-chick.md), [080](specs/080-rescue.md)) |
| 5 | Srdíčka a vlk | Vrčení, kousnutí, ztráta všech srdíček. | ve hře, čeká na vyzkoušení ([014](specs/014-hearts-and-wolf.md)) |
| 6 | Prut a ryba | Dřívko, chytání a nakrmení vlka. | ve hře, čeká na vyzkoušení ([015](specs/015-rod-and-fish.md)) |
| 7 | Past a píšťalka | Vysvobození a přivolání vlka. | ve hře, čeká na vyzkoušení ([016](specs/016-trap-and-whistle.md)) |
| 8 | Vlk u domečku | Pelíšek a spící vlk na louce. | ve hře, čeká na vyzkoušení ([017](specs/017-wolf-at-home.md)) |
