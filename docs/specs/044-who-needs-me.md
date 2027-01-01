# 044 Kdo mě potřebuje a kde je

Stav: **zadáno zadavatelem** v obsahu 0.2.0 (H406), podrobnosti navrhla AI a čekají na kontrolu (H455 až H464).

Dítě vždycky vidí a slyší, kde je zvíře, které od něj něco chce. Vzdálenosti na obrazovce jsou v bodech herní plochy, ta je vysoká 720 bodů a široká 1280 (16:9) až 1600 (20:9).

## Bublina a šipka

| Když | Pak |
|---|---|
| zvíře něco chce a je na obrazovce vidět | bublinu má nad hlavou, celou na obrazovce, a žádnou šipku |
| zvíře něco chce a jeho střed je za ukazatelem energie, srdíček, věcí nebo dne, nebo v horních 45 bodech obrazovky, kam se nad něj bublina nevejde | je to stejné, jako by bylo mimo obrazovku: šipka i špička bubliny míří k němu nahoru |
| zvíře něco chce a jeho střed je mimo obrazovku | bublina zůstane u okraje na jeho straně, na kterémkoli ze čtyř okrajů, a šipka na jejím kraji ukazuje k němu |
| zvíře je těsně za okrajem | šipka roste podle toho, jak daleko je od nejbližšího viditelného místa: na okraji není, ve 20 bodech je poloviční, od 40 bodů celá. Střed bubliny je přitom od okraje nejdřív 45 bodů, s celou šipkou 76 |
| zvíře se od okraje vzdaluje | bublina se posouvá z místa naproti němu tam, kudy k němu ze středu obrazovky vede přímá čára, od 300 bodů je přesně na ní |
| kuřátko od zvířete odchází nebo se k němu vrací | bublina po celou cestu plynule klouže, nezmizí, neposkočí a nebliká |
| v místě bubliny je ukazatel, tlačítko, nápověda po líhnutí, kuřátko nebo jiná bublina | uhne vedle, nic z toho nepřekryje, se šipkou sahá 72 bodů od svého středu. Špičku má natočenou ke zvířeti. Nové místo si drží, dokud jiné není blíž aspoň o 60 bodů |
| zvíře je až za kamerou | šipka ukazuje dolů k němu |
| zvířat, která něco chtějí, je víc | bublinu i šipku má každé. Bližší ke kuřátku zůstane na svém místě, vzdálenější uhne |
| zvíře, které něco chce, má zrovna radost nebo je smutné | na obrazovce ukazuje tu radost, mimo ni dál to, co chce |
| zvíře nic nechce (spí, hledá, honí, zlobí se, má hotovo) | šipka k němu nevede |
| přání skončí, když je zvíře mimo obrazovku | bublina i šipka se na místě zmenší a zmizí, i když má zvíře zrovna radost |
| žába u jezera zve k písničce | šipka vede k ní, k myšce ne. Zve od 9,5 metru a pustí až za 11, na hranici se proto nestřídají |
| volný vlk jde za kuřátkem pro píšťalku | šipka vede k němu |
| volný vlk drží medvěda | šipka vede k úlu, ne k vlkovi |
| medvěd je pryč a píšťalka leží nad kládou, nebo vlk u klády čeká na přivítání | šipka vede ke kládě |
| ve schránce čeká dopis od mámy | šipka vede ke schránce |
| po zemi vedou zářící stopy rady ([045](045-advice.md)), nejvýš 6,5 vteřiny | nikdo mimo obrazovku bublinu ani šipku nemá a veverka nevolá, potom se vrátí (H474) |
| vede hra (líhnutí, přivítání, závěr, záběr na příběh), je tma při přechodu, kuřátko přišlo o všechna srdíčka (hned od začátku pláče), kuřátko spí nebo chytá rybu | nikdo mimo obrazovku bublinu ani šipku nemá |

## Hlasy

| Když | Pak |
|---|---|
| zvíře nebo druhé kuřátko volá nebo odpoví | je slyšet z té strany, kde je. Rovně před kuřátkem a za ním zní uprostřed, 8 metrů do strany a dál nejvíc z jedné strany, na 80 % |
| volající je do 2 metrů | zní stejně silně jako dřív |
| je dál | za každý metr je o 0,6 decibelu slabší, nejvýš o 12 decibelů (od 22 metrů) |
| zní cokoli jiného: nebezpečí, tóny žabí písničky, kroky, znělky, ptáci, hudba | zní uprostřed a stejně silně jako dřív |
| veverka něco chce a je do 16 metrů | sama se ozve za 3 vteřiny, potom po 10, po 20 a dál vždycky po 40 |
| veverka chce něco nového, nebo kuřátko znovu přijde do 16 metrů | začne znovu: ozve se za 3 vteřiny |
| veverka nic nechce, nebo se zrovna neukazuje (vede hra, tma, spánek, chytání) | neozve se |

## Co v zadání není

- Klidný vlk, který chce klíč, a vlk, který jde pro píšťalku, hlas nemají. Vede k nim jen šipka.
- Hlas veverky je vyrobený skriptem a nikdo ho zatím neposlouchal, stejně jako nové rozdělení na strany. Změřené to je.
