# 040 Záchranná síť

Stav: **postavené** (2026-12-30). Hráč nic nepozná. Testy hlídají, že se hra při úpravách kódu nezačala chovat jinak.

| Když | Pak |
|---|---|
| někdo změní kód | hra se sama projde od vajíčka po „Pokračování příště“ za obě kuřátka a obě náročnosti, tedy čtyřikrát |
| hra se prochází | den má svou skutečnou délku, kuřátko všude dojde samo a hráč smí jen směr a tlačítka |
| hra se prochází | kuřátko se nají hrabáním v trávě a za lekníny si vezme bílé pírko |
| hra se prochází | v každém průchodu je aspoň jedna noc, jedna ztráta všech srdíček a jedno vypnutí a načtení |
| kuřátko spí | pokaždé jinde: v domečku, v hnízdě, ve vlčím a v medvědím lese |
| kuřátko přijde o všechna srdíčka | u pavouka, u vlka v pasti a dvakrát u medvěda; co má level od začátku, musí udělat podruhé |
| hra se zavře a načte | po klíči, po srpu, po otevření pasti a po pírku; nic nechybí |
| načte se hra z verze 0.1.2, 0.2.0 nebo 0.3.0 | nic se v ní neztratilo, jde dohrát a potom projít všechny čtyři mapy tam a zpátky |
| hry z 0.1.2 | první ráno, uprostřed levelu 2, po otevření pasti, po útěku medvěda, těsně před závěrem a ráno po závěru |
| hry z 0.2.0 | před prvním krokem, večer na louce se snědenou duhovou žížalkou a vyjedenými záhony, skoro bez energie uprostřed písničky, usnulé únavou u vlka s jedním srdíčkem, po porážce od medvěda a dohraná; čtyři mají natrénovaný skok i let |
| hry z 0.3.0 | louka s prvním pírkem po probdělé noci, travnatý domeček dřív, než myška dala klíč, obě pírka a klíč ráno v domečku, u vlka v pasti bez energie s posledním srdíčkem, po porážce od medvěda s oběma pírky a dohraná bez pírka; z pírek zbude jedno a mávne se jednou za let |
| starou hru dohrává hráč, který nejí, bílé pírko mine a sám spát nechodí | dojde do konce taky |
| hra se chová jinak než v záznamu | test řekne první odlišný krok, co mělo být a co je teď |
| změní se drobnost, kterou záznam nevidí | pozná to malý test v `small_moments_test.gd` nebo `wolf_moments_test.gd`: pavouk, medvěd, vlk, druhé kuřátko, pořadí v kroku hry a noci venku |
| náhoda i hráč jsou stejní | záznam vyjde pokaždé stejně |
| chování se změní schválně | záznam se vyrobí znovu jedním příkazem a změna je vidět v gitu |
| počítač je vytížený | kontrola doběhne, i když trvá několikrát déle; ukončí se až to, co 4 minuty nic nevypíše nebo běží přes půl hodiny |

## Záznam chování

Záznamy jsou v `tests/records/`, jeden řádek je jedna událost nebo jedna postava, která se změnila. Polohy jsou na centimetry
a píšou se po 5 krocích hry (šestkrát za vteřinu), události ve svém kroku.

| Záznam | Co v něm je |
|---|---|
| `story_red_hard` | celá těžší hra za Juli, porážka od pavouka |
| `story_rainbow_easy` | celá lehčí hra za Maju, porážka od vlka |
| `spider` | pavouk v lehčí hře uhýbá, v těžší kousne, honí a spí |
| `bear` | útěk do křoví, zásah, vlk na zavolání drží medvěda, noc, porážka a návrat, načtení |
| `friend` | druhé kuřátko a vlk přes tři mapy, skoky a lety, píp, kameny s žížalkou, noc doma, načtení |
| `lake` | nepřesný hráč na leknínech v těžší hře, obě kuřátka, před písničkou, v ní i po ní, noc na jezeře |

- Porovnat: `tools/record.sh`. Totéž dělá `./verify.sh`.
- Vyrobit znovu: `tools/record.sh --save`. Potom projdi `git diff tests/records`, jestli se změnilo jen to, co mělo.
  Když se automat zasekne, neuloží se nic.

Záznam závisí i na pořadí, ve kterém se hází kostkou. Přesun kódu ho nezmění, jeden hod navíc ano.
