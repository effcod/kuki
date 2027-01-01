# 010 Žabí písnička a průchod mezi levely

Stav: **zadáno zadavatelem** (2026-12-29, H54, H76, H91; 2026-12-30, H134, H135, H300 až H302, H324), čeká na vyzkoušení. Druhá část [levelu 3](../level-3.md).
Řádky s hvězdičkou platí jen v těžší hře, v lehčí je nahrazuje [048](048-easier-pads.md) (H423).

## Jak se to má chovat

| Když | Pak |
|---|---|
| kuřátko poseká trávu na konci louky | tráva zůstane posekaná a cestička vede dál za okraj mapy |
| kuřátko je v levelu 2 u vchodu | cestička navazuje i tady, nekončí v trávě |
| kuřátko přijde k jezeru | žába zakváká 3 tóny a u každého se rozsvítí jeden leknín |
| kuřátko dojde k prvnímu leknínu sloky | šlápne na něj i bez skoku, zazní jeho tón, leknín drží a sloka pokračuje; platí i pro další sloky, na jejichž první leknín se jde z těch, které už drží |
| žába začne zpívat | dozpívá a rozsvítí celou sloku, i když kuřátko mezitím skáče, spadne nebo odejde |
| kuřátko vyrazí dřív, než žába začne | žába sloku přesto zazpívá celou od prvního leknínu |
| kuřátko dokončí sloku dřív, než ji žába dozpívá | žába starou sloku dozpívá, chvíli počká a zazpívá novou |
| kuřátko usne nebo odejde na jinou mapu | žába zmlkne, potom sloku zazpívá celou znovu |
| kuřátko u leknínu skočí | doskočí přesně na leknín, ke kterému míří, i bez tréninku, unavené a z kraje leknínu, na který došlo |
| skočí na správný leknín | zazní jeho tón a leknín drží |
| zvládne celou sloku | žába má radost a zazpívá další, sloky mají 3, 4 a 5 tónů |
| skočí na špatný leknín \* | leknín se potopí a zase vynoří, proud vrátí kuřátko na nejbližší leknín z hotové sloky, nebo na břeh, když je blíž nebo ještě žádná hotová není, a sloka začne znovu; žába dozpívá, po pauze ji zazpívá celou od začátku a na první leknín jde zase dojít; hotové sloky zůstanou |
| spadne vedle, mimo lekníny \* | proud ho donese stejně, na nejbližší pevný leknín nebo na břeh; na druhý břeh ho během písničky nepustí |
| vrací se po hotových leknínech ke sloce, na kterou ještě nedoskočí | skok míří na hotový leknín, i když vedle něj leží špatný |
| chybuje v jedné sloce dvakrát | další správný leknín svítí, dokud na něj kuřátko neskočí |
| chvíli nic nedělá | žába zazpívá zbytek sloky znovu |
| skočí v těžší hře na leknín, který do žádné sloky nepatří | leknín se potopí a do konce levelu už se nevynoří; po načtení hry nebo když level začne znovu, je zpátky |
| zvládne poslední sloku \* | nad vodou zůstane jen jedna řada, v každém sloupci jeden leknín; tam i zpět se po ní musí skákat, ostatní se potopí; platí to i po načtení |
| po dozpívané písničce spadne do vody \* | doplave na bližší břeh, i když vyšlo z toho druhého |
| jde po leknínech pěšky | nespadne z nich, spadnout jde jen skokem; na jiný leknín sloky než první se pěšky nedostane |
| má natrénovaný let a rozběhne se | jezero přeletí jako dřív a písnička je hotová, na cestu zpět mu zůstane stejná řada |
| hráč uloží a spustí hru znovu | hotové sloky zůstanou |
| hraje se těžší hra | na první leknín musí skočit a žába napovídá méně, viz [030](030-difficulty.md) |

## Co tu ještě není

- Přechod z druhého břehu do levelu 3 přidává [011](011-wolf-forest.md).

## Hotovo je, když

- všechny řádky tabulky mají test nebo snímek ze hry a `./verify.sh` je zelený
- zadavatel hru vyzkouší a schválí
