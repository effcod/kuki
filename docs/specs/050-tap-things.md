# 050 Ťuknu na věc a kuřátko ji použije

Stav: **zadáno zadavatelem** po hraní 0.1.2 s dětmi na telefonu (H544), podrobnosti navrhla AI a čekají na kontrolu (H520 až H529, T92 a T93).
Navazuje na [049](049-tap-to-walk.md). Co se s věcí dá dělat, říká dál jen nabídka hlavního tlačítka ([042](042-main-button.md)), druhá pravidla nejsou.

| Když hráč ťukne na | Pak |
|---|---|
| dřívko, větev, keř, pařez, listí, vysokou trávu, pavučinu, vlka v pasti, misku, strom s veverkou, schránku | kuřátko k ní dojde a udělá to, co se tam nabízí |
| houští nebo jinou věc, u které se nic nenabízí | dojde k ní a zůstane stát |
| kypré místo | dojde na jeho kraj a zahrabe pod prstem |
| vodu | dojde na břeh, který je nejblíž kuřátku, a napije se nebo nahodí prut; když se nic nenabízí, jen tam zůstane stát. Jezero s proudem je jako zem |
| kámen nebo kládu | každé ťuknutí jednou strčí; ťuknutí během strkání znamená ještě jedno |
| kládu, kterou už kuřátko samo neodvalí | zapíská na vlka |
| zvíře | dojde k němu na 0,4 m a udělá, co se nabízí; za tím, kdo mezitím odchází, jde dál |
| hladového vlka v pasti a nemá pro něj rybu | zastaví o 0,4 m dál, než kam vlk dosáhne |
| leknín, na který se odtud doskočí | skočí na něj; ze břehu si k němu nejdřív dojde na 1 až 2,4 m |
| leknín, na který se nedoskočí | jde k němu jako po zemi |
| domeček, když je kuřátko venku: kamkoli na obrázek od střechy po podlahu | dojde dovnitř k posteli a zůstane stát |
| domeček, když je kuřátko uvnitř | dojde po podlaze nebo rampě tam, kde je to prstu nejblíž; ťuknutí na střechu nebo na stěnu ho k posteli jen přivede |
| domeček ráno, dokud kuřátko nevyšlo ven, kamkoli kromě rampy a kraje podlahy | vyjde ven před dveře, spát se ráno nedá |
| hnízdo v levelu 2 nebo úkryt | dojde dovnitř a zůstane stát |
| postel, u které kuřátko stojí (do 0,4 m) | jde spát, když se spánek nabízí a ťuknutí je samostatné, viz níž |
| strom, houští, kládu, mámu, medvěda a jinou věc nebo postavu, která sahá aspoň do 1,6 m | dojde před ni nebo vedle ní, nikdy za ni, nebylo by ho vidět. Když je i to místo za jinou takovou věcí (smrk vpravo od houští), vybere si volné vedle |
| přechod na jinou mapu | dojde tam a přejde |
| úl | dojde pod něj; vyskočit musí hráč tlačítkem |
| bublinu zvířete u okraje obrazovky ([044](044-who-needs-me.md)) nebo nad jeho hlavou | vydá se k tomu zvířeti |

| Co prst trefí | |
|---|---|
| jak blízko stačí | do 50 bodů ze 720 od středu věci (kruh o průměru 100), u větší do 16 bodů od jejího kraje |
| víc věcí pod prstem | nejdřív ta, se kterou jde něco dělat, potom ta bližší prstu |
| věc a zem | vyhrává věc |
| věc a kuřátko, které stojí u ní | věc, se kterou jde něco dělat a je prstu blíž; jinak pohlazení. Hnízdo a úkryt viz níž |
| tlačítko nebo ukazatel nad věcí | vyhrává tlačítko, věc nic |

Spí se jen **samostatným ťuknutím na postel**, stejně v domečku, v hnízdě i v úkrytu:

- Kuřátko u postele stojí aspoň 1,5 vteřiny a stejně dlouho hráč na nic neťukl. Počítá se i pohlazení. Kdo ťuká netrpělivě za sebou, den tak neprospí.
- V domečku míří prst na hnízdo, stěna ani střecha nestačí. Hnízdo v levelu 2 a úkryt berou celý svůj obrázek, i trávu a křoví kolem.
- Kuřátko v hnízdě a v úkrytu postel zakrývá. Dokud se spánek nabízí, patří pohlazení jen jeho tělu (ovál 90 × 116 bodů), jindy platí 65 bodů jako všude.
  Ťuknutí doprostřed kuřátka vždycky hladí.

Dítě ťuká na totéž místo obrazovky několikrát, kamera ale mezitím ujede. **Další ťuknutí do vteřiny a do 50 bodů od předchozího proto patří pořád prvnímu cíli:**

- Kuřátko jde dál za stejnou věcí nebo na stejné místo na zemi. Kámen a kláda se za každé takové ťuknutí strčí ještě jednou, na postel to pořád není samostatné ťuknutí.
- Věc, kterou kuřátko mezitím vzalo, už tu není. Ťuknutí pak neudělá nic, místo aby kuřátko odešlo na zem za ní.
- Nový cíl platí hned, když je prst dál než 50 bodů, nebo když je na jiné použitelné věci a byl by na ní i bez pohybu kamery. Na zemi platí i tehdy, když kuřátko už došlo.

Ťuknutá věc na 0,7 vteřiny zazáří. Na vodě, hlíně a leknínu, které leží na zemi, se místo toho pod prstem rozběhne kruh jako na zemi.

Celou hru od vajíčka do konce jde projít jen ťukáním (`tests/spec_050_play_test.gd`). Tlačítko je potřeba jediné: **skok pod úlem**.
Ryba, která zabrala, se jako dřív vytáhne ťuknutím kamkoli.

## Zbývá vyzkoušet

- Na telefonu a s dětmi to nikdo nezkoušel: jestli prst trefí, co chtěl, a jestli je záře vidět na slunci.
