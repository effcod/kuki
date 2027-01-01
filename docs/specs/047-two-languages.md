# 047 Anglicky i česky

Stav: **zadáno zadavatelem** (2026-12-30, N57, H425), podrobnosti navrhla AI a čekají na kontrolu (H485 až H490).

Hra se hraje bez čtení a textů má málo. Kdo česky neumí, má je anglicky.

| Když | Pak |
|---|---|
| hra se spustí poprvé na zařízení v češtině nebo slovenštině | je česky |
| hra se spustí poprvé na zařízení v jakémkoli jiném jazyce | je anglicky |
| je vidět úvodní obrazovka | vpravo nahoře jsou dvě vlaječky bez textu, česká a britská; pod otázkou a při psaní jména zmizí |
| hra je v některém z jazyků | jeho vlaječka je větší, má zlatý rámeček a fajfku, druhá je menší a vybledlá |
| hráč na vlaječku klepne | jazyk se hned přepne, vlaječka povyskočí a hra nezačne; prstu patří aspoň 100 bodů ze 720 na výšku |
| hráč dá na klávesnici nahoru | na řadě jsou vlaječky: vybraná tepe a svítí, jméno kuřátka tepat přestane |
| hráč je na tlačítku „začít znovu“ a dá nahoru | je zpátky u jména, k vlaječkám vede až další stisk, podržená klávesa nestačí |
| kuřátko je vybrané a raduje se | jazyk už se nepřepne, prstem ani klávesnicí |
| na řadě jsou vlaječky a hráč dá doleva, doprava nebo mezerník | jazyk se přepne; dolů se vrátí ke kuřátku |
| hráč hru zavře a znovu pustí | platí jazyk, který si vybral, i když je zařízení v jiném |
| hráč vymaže postup a začne od vajíčka | jazyk zůstane |
| soubor s volbou chybí nebo nejde přečíst | rozhodne zase zařízení |
| hra se spustí na zkoušku (`Main.TRIALS`) | volba se z disku nečte a nic se nezapíše |
| hra je anglicky | anglicky je otázka na náročnost, začátek znovu, hlášení o hře, kterou nejde přečíst, konec příběhu i jména a druhy zvířat |
| hra je anglicky | česky v ní nic není, jen jména kuřátek a závěrečné titulky |
| hra je česky | otázky jsou už jen česky; na jmenovce zůstává „vlk · wolf“ (H252) a na konci příběhu menší „To be continued“ (H286) |
| jede závěr | titulky jsou v obou jazycích stejné a dvojjazyčné (H241) |
| hráč kuřátko pojmenuje stejně jako nějaký text, třeba Konec | jméno se nepřeloží |
| někdo přidá text a zapomene na překlad | hráč ho uvidí česky, nikdy jako klíč nebo prázdné místo, a `./verify.sh` zčervená |

## Texty

| Česky | Anglicky |
|---|---|
| Jak těžká hra to má být? Lehčí, Těžší | How hard should the game be? Easy, Hard |
| Uloženou hru nejde přečíst. Nová ji nesmaže, odloží ji vedle. | Your saved game can't be opened. Starting a new one won't erase it. |
| Začít znovu od vajíčka? Uložená hra se smaže. Ne, Ano | Start over from the egg? Your saved game will be erased. No, Yes |
| Pokračování příště. Hrát dál, Konec | To be continued. Keep playing, Quit |
| veverka Zrzka, myška Tinka, pavouk Vilda | squirrel Rusty, mouse Tinka, spider Webster |
| žába Kuňka, vlk Tara, medvěd Bručoun | frog Ribbit, wolf Tara, bear Grumbles |

Text na obrázcích je jediný, nadpis Kuki na úvodní obrazovce. Je to jméno hry a je stejný v obou jazycích.

## Hotovo je, když

- každý řádek tabulky má test nebo snímek ze hry a `./verify.sh` je zelený
- anglické texty si přečte někdo, kdo umí dobře anglicky
