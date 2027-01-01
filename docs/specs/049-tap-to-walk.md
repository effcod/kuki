# 049 Ťuknu a kuřátko tam dojde

Stav: **zadáno zadavatelem** po hraní 0.1.2 s dětmi na telefonu (H543), podrobnosti navrhla AI a čekají na kontrolu (H510 až H515, T90 a T91).
Ťuknutí na věc je zvlášť v zadání [050](050-tap-things.md).

Joystick zůstává. Krátké ťuknutí znamená „jdi tam“, tažení je joystick. Na počítači je ťuknutí klik myší.

| Když | Pak |
|---|---|
| hráč ťukne na trávu, cestu nebo jiné volné místo | kuřátko tam dojde, obejde překážky a zastaví se; na místě se na 0,9 vteřiny rozběhne světlý kruh s tečkou, vidět je i přes strom a vodu |
| ťukne tam, kam se dojít nedá: za vodu, do stromu, za roští, za okraj louky | kuřátko dojde na místo, odkud je to tam nejblíž, a zastaví se |
| prst na obrazovce neujede ani o 14 bodů a zvedne se do 1,5 vteřiny | je to ťuknutí; menší děti prst přitisknou a čekají |
| prst ujede méně než o 30 bodů a zvedne se do 0,45 vteřiny, nebo méně než o 45 bodů a zvedne se do 0,3 vteřiny | je to ťuknutí; platí místo, kam se prst položil |
| kuřátko při ťuknutí zrovna jde a kamera jede s ním | platí to, co bylo pod prstem, když se položil, ne když se zvedl |
| palec leží na obrazovce a netáhne | druhým prstem jde ťukat; dokud palec táhne joystick, druhý prst nic neudělá |
| telefon dotek zruší, třeba při gestu zpět | není to ťuknutí |
| prst ujede dál, i když se potom vrátí, nebo je na obrazovce déle | je to joystick, po zvednutí kuřátko zůstane stát |
| prst ujede o 14 bodů | joystick vede kuřátko hned, stejně jako dřív |
| kuřátko jde za ťuknutím a hráč pohne joystickem, zmáčkne klávesu pohybu nebo kterékoli tlačítko | cesta hned skončí |
| hráč při cestě ťukne jinam | kuřátko jde na nové místo |
| kuřátko někdo zraní, pláče, usne, vede ho příběh nebo přejde na jinou mapu | cesta skončí; dokud to trvá, nová nezačne |
| hráč při cestě odejde na úvodní obrazovku a vrátí se | kuřátko stojí a čeká na něj |
| hráč ťukne na kuřátko, i na hlavu, nejdál 65 bodů od jeho středu (dřív 90) | pohlazení jako dřív, stojí přitom na místě; hned vedle něj už ukazuje, kam jít |
| hráč ťukne na tlačítko, ukazatel nebo věc u kuřátka vlevo | kuřátko se nerozejde |
| běží líhnutí, chytání ryby, závěr, přivítání, zpráva na konci nebo je tma při přechodu | ťuknutí dělá to, co dřív (H432) |
| kuřátko jde za ťuknutím | je stejně rychlé a stojí to stejně energie jako s joystickem, i za šera a po špičkách kolem medvěda |
| v cestě spí medvěd nebo pavouk, nebo je tam hladový vlk | kuřátko je obejde, když se k cíli jinudy dostane |
| hráč ťukne přímo k nim | kuřátko k nim dojde |
| medvěd do 7 metrů od kuřátka otevře oko | kuřátko samo počká s vykřičníkem nad hlavou a vyrazí, až medvěd oko zavře |
| hráč ťukne, dokud medvěd kouká | kruh se ukáže, ale kuřátko taky vyrazí, až medvěd oko zavře; platí poslední ťuknutí |
| dokud medvěd kouká, hráč pohne joystickem, zmáčkne klávesu pohybu nebo skočí | platí to hned jako dřív a medvěd se může vzbudit |
| medvěd se při čekání vzbudí, třeba píšťalkou | cesta končí, kam utíkat, ukáže hráč |
| něco se cestou pohne nebo postaví do cesty | do čtvrt vteřiny se najde nová cesta |
| cesta zmizí a kuřátko se 0,8 vteřiny nehne z místa | přestane to zkoušet a stojí, nepřešlapuje |
| kuřátko se joystickem protáhlo úzkou škvírou do kouta, třeba za křoví v medvědím lese, a hráč ťukne jinam | stejnou nebo jinou škvírou zase vyjde ven a dojde tam (H558, T97) |
| hráč ťukne na podlahu domečku, nebo z něj ven | kuřátko jde po rampě; samo si přitom nelehne |
| po písničce hráč ťukne za jezero | v lehčí hře přejde po rovné řadě leknínů (H495); v těžší jsou mezi nimi mezery, dojde proto na kraj prvního a dál se skáče |
| cesta by vedla přes přechod na jinou mapu | obejde ho; přejde, jen když hráč ťukl na přechod |
| hráč po líhnutí poprvé vykročí ťuknutím | nápověda k chůzi zmizí jako po prvním tažení ([046](046-long-day-and-finger.md)) |

Náhodný ťukač (`tests/spec_049_random_test.gd`) hlídá na všech čtyřech mapách, ve dne i za šera s unaveným kuřátkem, že se kuřátko dostane tam, kam se dostat dá, nejde oklikou,
neotáčí se tam a zpátky, neprojde překážkou a nikoho cestou nevzbudí.

## Zbývá vyzkoušet

- Na telefonu a s dítětem to nikdo nezkoušel, hlavně meze prstu (1,5, 0,45 a 0,3 vteřiny, 14, 30 a 45 bodů) a pohlazení do 65 bodů.
