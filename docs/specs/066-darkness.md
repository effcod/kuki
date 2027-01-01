# 066 Tma a upozornění na noc

Stav: **zadáno zadavatelem** v plánu 0.3.0 (H644, H646), podrobnosti navrhla AI a čekají na kontrolu (H647, H690 až H694).

**Účel:** noc je opravdu noc, ale šestileté dítě se jí nebojí a vidí včas všechno, co potřebuje. Že se blíží, kuřátko řekne předem.

| Když | Pak |
|---|---|
| se stmívá | obraz plynule tmavne přes celé šero, ráno se stejně plynule rozední |
| je noc | krajina je vidět matně, kolem kuřátka je světlejší kruh s měkkým okrajem, který jde s ním |
| je noc v medvědím lese | tma je slabší, spící i běžící medvěd je vidět přes celou obrazovku |
| je vidět zvíře za tmy | je tmavší, ale celé; svítící oči nemá nikdo |
| je noc u lucerny | teplý kruh kolem ní svítí dál, je světlejší než kruh kuřátka |
| je vidět ukazatel, bublina, tlačítko nebo záře stop rady | neztmaví se |
| běží líhnutí nebo závěr | noc je světlá jako dřív a bez kruhu, záběr na ni a z ní přejde plynule |
| začne šero | kuřátko zívne, otevře zobáček, zvedne křídla a nad hlavou má na 3,5 vteřiny měsíc; jde to i za chůze |
| zbývá 20 vteřin do tmy | zívne podruhé |
| má zívnout, ale skáče, letí nebo něco dělá | počká, až bude chvilku volné |
| už zívá a vyskočí, hrabe nebo na něco ukáže | měsíc zůstane celých 3,5 vteřiny, tělo dělá to druhé |
| běží scéna, honička, pláč, ťukání (ryby, oříšek) nebo je u medvěda či hladového vlka | nezívá a začaté zívnutí se utne; když trvalo méně než 2 vteřiny, zívne potom znovu |
| nestihne to | první zívnutí odpadne, když do druhého zbývá méně než 10 vteřin, druhé s příchodem tmy |
| je v domečku, u postele nebo spí | nezívá |

## Čísla

Jsou v `core/tuning.gd`, 0 je jako ve dne a 1 úplně černá.

| Co | Kolik |
|---|---|
| tma v noci, v medvědím lese, v kruhu | 0,6, 0,45, 0,3 |
| kruh kolem kuřátka | 4 metry, do poloviny plný |
| druhé zívnutí | 20 vteřin před tmou |

## Co se nedělá

Černá tma, svítící oči, světla Godotu. Kdy kuřátko usne, je v zadání 061.
