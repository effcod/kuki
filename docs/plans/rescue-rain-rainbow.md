# Záchrana druhého kuřátka, déšť a duha

Stav: **odsouhlaseno zadavatelem 30. 12. 2026**, 31. 12. 2026 přesunuto z verze 0.2.0 do dalších. Nepiš ho znovu, vycházej z něj. Až se bude stavět, dostane každý úkol vlastní zadání ve [specs/](../specs/)
a tenhle soubor se smaže.
Podklady: H412, H413, H415, H420, [K N58](../ideas.md#k-n58-záchrana-druhého-kuřátka-déšť-a-nachlazení), části A, B a D. Mění H75, H125 a [013](../specs/013-second-chick.md).

**Cíl:** druhé kuřátko si hráč opravdu zaslouží a cesta domů v dešti je malé dobrodružství.

## Nejdřív, dva zároveň

| # | Úkol | Upřesnění |
|---|---|---|
| 1 | **Hledání a vysvobození** (A) | Druhé kuřátko po otevření pasti samo nevyběhne. V lehčí hře jednou vykoukne a pak při průchodu pípne, v těžší se neukáže nikdy, jen pípá. Hledající má nad sebou otazník, keř se zatřese, bublina nad keřem není. Po osvobození vlka ho hráč vysvobodí třemi odtaženými větvemi. |
| 2 | **Základ počasí, déšť a duha** | Jedno místo v `core/` ví, jaké je počasí a jak je silné (0 až 1), umí plynulý přechod a ukládá se. Obraz a zvuk ho jen ukazují. První druh je déšť: tmavší obloha, kapky na vodě, loužičky a silnější vítr v trávě, k tomu ranní duha nad loukou. Bez hromů. Musí být levný na kreslení, telefon je slabší. **Zadavatel chce později i sníh, velký vítr a podobně** ([K N4](../ideas.md#k-n4-počasí)). Udělej to tak, aby se další druh přidal jako jeho data a obraz bez zásahu do hry, ale žádný další teď nedělej. |

## Potom, dva zároveň

| # | Úkol | Upřesnění |
|---|---|---|
| 3 | **Cesta domů v dešti** (B) | Po vysvobození se zhorší počasí a obě ukazují, že chtějí domů. Chůze stojí 1,5× víc energie, v lehčí hře 1,25×. Čas běží až od začátku deště. Změř průchodem, kolik cesta z houští domů opravdu trvá, a dej na ni v lehčí hře dvojnásobek, v těžší jeden a půl násobek. Prší jen jednou. **Kdo to stihne, vyspí se a ráno je duha: kuřátka z ní mají radost a hlavní má celý den neomezenou energii, stejně jako po duhové žížalce** (H266, H268, stejná duha kolem ukazatele). Kdo to nestihne, dojde domů nebo usne venku jako dnes, bez duhy. Nachlazení se připojí sem, nech pro ni jasné místo. |
| 4 | **Hra bez druhého kuřátka** (D) | Kdo ho nevysvobodí, tomu neprší a hra pokračuje bez něj. Level 4 jde celý dohrát. Po vysvobození mámy a před závěrem ho přivede vlk, přivítají se všichni a na fotce jsou obě. Scénu, kde vlk odvaluje kmen hlavou, předělá [Hudba a radost](music-and-joy.md) a s jedním kuřátkem počítá, jen to ověř. |

## Pozor na

- Úkol 3 se na počasí jen ptá a spouští ho, vlastní déšť si nepočítá. Obě rozhraní domluv, než autoři začnou.
- Cesta domů vede přes lekníny a levely 2 a 1. Druhé kuřátko nesmí v dešti nikde uvíznout, vlk na zapískání dál přijde.
- Déšť a noc: rozhodni, co má přednost, když se setmí uprostřed cesty. Hráč nesmí být potrestaný za to, že kuřátko vysvobodil večer.
- Uložené hry z 0.1.2, kde už druhé kuřátko s hráčem chodí, pokračují beze změny. Kdo má otevřenou past a kuřátko ještě ne, může ho vysvobodit.
- Fotografie v domečku, schovávání před medvědem, píp a závěr dnes s druhým kuřátkem někde počítají. Projdi všechna místa, kde se hra ptá na druhé kuřátko.

## Hotovo, když

- souvislý průchod projde ve čtyřech podobách: vysvobozené a stihnuté, vysvobozené a nestihnuté, vysvobozené až po medvědovi, nevysvobozené vůbec
- hra uložená uprostřed deště pokračuje v dešti se zbývajícím časem
- hráč v review najde druhé kuřátko v lehčí i těžší hře bez znalosti, kde je

## Co se od napsání změnilo

- Hra se od 0.2.0 ovládá i ťuknutím. Každá nová věc, se kterou se dá něco dělat, na ně musí reagovat stejně jako na hlavní tlačítko.
- V medvědím lese se dá spát v úkrytech.
- Druhé kuřátko po otevření pasti zatím vyběhne samo, jen pomaleji.
