# 048 Snazší lekníny v lehčí hře

Stav: **zadáno zadavatelem** (2026-12-30, H423), podrobnosti navrhla AI a čekají na kontrolu (H495 až H501, T84 a T85).
Mění [010](010-frog-song.md), ale jen pro lehčí hru. V těžší se nemění nic.

Má to zvládnout předškolní dítě, které teprve zkouší, kdy skočit. Špatný skok proto nic nebere, jen stojí dvě vteřiny.

## Jak se to má chovat v lehčí hře

| Když | Pak |
|---|---|
| kuřátko dozpívá poslední sloku nebo jezero přeletí | nad vodou zůstane 6 leknínů v rovné řadě od cesty k cestě; sousední se překrývají |
| hráč drží směr přes jezero | kuřátko po řadě přejde, tam i zpátky, do 9 vteřin; unavené a za šera do 14 |
| hráč přitom kdykoli skáče | každý skok po řadě doskočí na další leknín nebo na břeh |
| kuřátko skočí z leknínu na špatný leknín nebo do vody | šplouchne to a za půl vteřiny se vyhoupne zpátky doprostřed leknínu, ze kterého skočilo, nikdy na břeh; od skoku to trvá asi 2 vteřiny |
| pod kuřátkem se potopil leknín | vynoří se, právě když kuřátko vyskočí z vody |
| kuřátko je zpátky | dívá se tam, kam chtělo, a může hned skočit znovu |
| stane se to uprostřed sloky | správné lekníny pořád drží; žába po vteřině zazpívá, co ze sloky zbývá |
| kuřátko chybuje v jedné sloce dvakrát | další správný leknín svítí jako dřív |
| kuřátko skočí do vody ze břehu | dokud nedrží žádný leknín, vyleze na břeh, odkud skočilo; potom na nejbližší pevný leknín do 3 metrů, a teprve když tam žádný není, na břeh |
| let ze břehu nestačí na druhou stranu | totéž; po písničce proto většinou skončí na řadě |
| kuřátko se tlačí do kraje leknínu | sveze se po něm tam, kde navazuje další leknín nebo břeh; do vody pěšky nespadne |
| kuřátko stojí na kraji posledního leknínu (18,8; 0,6) a hráč drží doprava nebo dolů | jde to, dřív tam uvázlo |
| kuřátko jde ze břehu vedle kraje řady, nejvýš 1,2 metru od jeho středu | dojde na něj, stejně jako na první leknín sloky |
| kuřátko chce zpátky na břeh | dojde nebo doskáče tam z každého leknínu, i uprostřed písničky, jen osmi směry šipek |
| ve skoku, ve vodě nebo cestou zpátky přijde noc | ráno je na leknínu, ze kterého skočilo |
| kuřátko skočí až z kraje leknínu, kde už je sousední blíž | vrátí se na ten, na kterém stálo, stejně jako ze středu |
| na kraji leknínu jen poskočí na místě | nic se nepotopí a chyba to není |
| kuřátko přeskočí cíp druhého břehu a spadne za ním do vody | je zpátky na svém leknínu a písnička trvá; dokončí ji, až když na druhý břeh dopadne |
| kuřátko vzlétne z kraje leknínu, který leží i na břehu, a spadne do vody | je zpátky na tom leknínu |
| hra je uložená ve starší verzi, před písničkou, uprostřed nebo po ní | platí totéž; hotové sloky zůstanou a po písničce je řada rovná |

## Co zůstalo stejné

- Těžší hra celá: klikatá řada, proud, sloka po chybě od začátku i mizení leknínů (H300). Hlídá to záznam `lake`: osm nepřesných hráčů na leknínech
  před písničkou, v ní i po ní, nahraný ještě před touhle změnou.
- Přelet jezera (H54, H62): kdo přeletí a dopadne na druhém břehu, má písničku hotovou.
- V těžší hře zůstává i uváznutí na (18,8; 0,6). Jít odtamtud doleva a nahoru jde, takže to nikoho nezavře, a oprava by změnila chování leknínů.

## Hotovo je, když

- každý řádek tabulky má test v `tests/spec_048_test.gd` nebo `tests/spec_048_player_test.gd` a `./verify.sh` je zelený
- nepřesný hráč, který skáče, kdy ho napadne, neskončí po skoku z leknínu na břehu ani neztratí kus sloky
- zadavatel hru vyzkouší a schválí
