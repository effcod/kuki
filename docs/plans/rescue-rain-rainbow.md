# Déšť a duha po záchraně druhého kuřátka

Stav: **odsouhlaseno zadavatelem 30. 12. 2026**, odloženo na později. Nepiš ho znovu, vycházej z něj. Až se bude stavět, dostane každý úkol vlastní zadání ve [specs/](../specs/)
a tenhle soubor se smaže.
Podklady: H413, H420, [K N58](../ideas.md#k-n58-déšť-duha-a-nachlazení), část B. Jestli se déšť vůbec postaví, čeká na H612.

Hledání a vysvobození je od 0.3.3 ve hře, [080](../specs/080-rescue.md). Hra bez druhého kuřátka se nedělá, zrušilo ji H768.

**Cíl:** cesta domů v dešti je malé dobrodružství.

## Úkoly, po sobě

| # | Úkol | Upřesnění |
|---|---|---|
| 1 | **Základ počasí, déšť a duha** | Jedno místo v `core/` ví, jaké je počasí a jak je silné (0 až 1), umí plynulý přechod a ukládá se. Obraz a zvuk ho jen ukazují. První druh je déšť: tmavší obloha, kapky na vodě, loužičky a silnější vítr v trávě, k tomu ranní duha nad loukou. Bez hromů. Musí být levný na kreslení, telefon je slabší. **Zadavatel chce později i sníh, velký vítr a podobně** ([K N4](../ideas.md#k-n4-počasí)). Udělej to tak, aby se další druh přidal jako jeho data a obraz bez zásahu do hry, ale žádný další teď nedělej. |
| 2 | **Cesta domů v dešti** | Po vysvobození se zhorší počasí a obě ukazují, že chtějí domů. Chůze stojí 1,5× víc energie, v lehčí hře 1,25×. Čas běží až od začátku deště. Změř průchodem, kolik cesta z houští domů opravdu trvá, a dej na ni v lehčí hře dvojnásobek, v těžší jeden a půl násobek. Prší jen jednou. **Kdo to stihne, vyspí se a ráno je duha: kuřátka z ní mají radost a hlavní má celý den neomezenou energii, stejně jako po duhové žížalce** (H266, H268, stejná duha kolem ukazatele). Kdo to nestihne, dojde domů nebo usne venku jako dnes, bez duhy. Nachlazení se připojí sem, nech pro ni jasné místo. |

## Pozor na

- Úkol 2 se na počasí jen ptá a spouští ho, vlastní déšť si nepočítá. Obě rozhraní domluv, než autoři začnou.
- Po vysvobození dnes druhé kuřátko ukáže cestu k medvědovi (H768). Rozhodni, jestli má přednost déšť, nebo medvěd.
- Cesta domů vede přes lekníny a levely 2 a 1. Druhé kuřátko nesmí v dešti nikde uvíznout, vlk na zapískání dál přijde.
- Déšť a noc: rozhodni, co má přednost, když se setmí uprostřed cesty. Hráč nesmí být potrestaný za to, že kuřátko vysvobodil večer.

## Hotovo, když

- souvislý průchod projde ve dvou podobách: stihnuté a nestihnuté
- hra uložená uprostřed deště pokračuje v dešti se zbývajícím časem

## Co se od napsání změnilo

- Hra se od 0.2.0 ovládá i ťuknutím. Každá nová věc, se kterou se dá něco dělat, na ně musí reagovat stejně jako na hlavní tlačítko.
- V medvědím lese se dá spát v úkrytech.
