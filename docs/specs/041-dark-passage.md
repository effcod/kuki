# 041 Přechod mezi mapami

Stav: **zadáno zadavatelem** v obsahu 0.2.0 (H406), podrobnosti navrhla AI a čekají na kontrolu (H430 až H434).

Dřív při přechodu zamrzl starý obraz a zatmělo se až po načtení. Teď hráč nejdřív vidí zatmění a mapa se staví až ve tmě.

| Když | Pak |
|---|---|
| kuřátko odejde z mapy | starý obraz se během 0,15 vteřiny zatmí a nová mapa se začne stavět nejdřív v dalším snímku |
| mapa je hotová | hned se rozední; zatmění a rozednění trvají dohromady 0,7 vteřiny jako dřív |
| stavba trvá nejvýš půl vteřiny | ve tmě není nic navíc a na nic se nečeká |
| stavba trvá déle než půl vteřiny skutečného času, bez toho, který hráč strávil v jiné aplikaci | tmou jdou stopy kuřátka tím směrem, kterým šlo; jakmile se začne rozednívat, jsou pryč, i když je hráč zahlédl jen na chvilku |
| mapa se staví | mezi kusy stavby se kreslí, stopy se proto hýbou |
| hráč vybere kuřátko, vrátí se z úvodní obrazovky, načte hru, přijde o všechna srdíčka nebo začne závěr u domečku | obrazovka už je tmavá, mapa se staví hned a rozednění trvá 0,7 vteřiny |
| je tma | den, kuřátko i zvířata stojí; ukazatele se nemění, hudba a smyčky hrají dál a nic nového nezazní |
| hráč ve tmě něco zmáčkne nebo na něco klepne | neprovede se to, ani potom; směr, který drží i po rozednění, platí |
| hráč ve tmě zmáčkne Esc nebo zpět | vrátí se na úvodní obrazovku; když se vrátí do hry, je na nové mapě |
| hráč ve tmě přepne do jiné aplikace a vrátí se | stavba pokračuje a rozední se |
| přechod začne, když předchozí ještě neskončil | staví se jen mapa, na které kuřátko je, a jen jednou |
| kuřátko přijde do levelu | hra se uloží hned, ještě před stavbou mapy, stejně jako dřív |
