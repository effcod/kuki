# Na příště

Nápady a připomínky zadavatele, které ještě nejsou ve hře. Nic z toho se nesmí ztratit.
Hotovou věc odsud smaž a zapiš ji do [decisions.md](decisions.md) nebo do zadání funkce.

## Verze 1

| Co | Poznámka |
|---|---|
| Ostatní ve 3D | Ve 3D jsou kuřátka, veverka, vlk, medvěd a máma. Malované zůstávají myška, pavouk, žába, stromy a domeček (T14). |
| Veverka radí celou hru | Hotové je jen to, že jednou za den ukáže cestu k levelu 2: až má kuřátko srp a veverka stupínek, a jen do 8 m od stromu. Chybí rada pro toho, kdo neví, co dál, a rada v dalších levelech (H16). Kdy a co má radit, určí zadavatel. |
| Zvuk šplouchnutí | Pád do vody má zatím zvuk nalité vody. |
| Cíp křídla | Při mávání vyjede kuřátkům z pravého křídla tenký cíp, chyba je ve společném těle. |
| Kouzlení | Maja (duhové kuřátko) se dá zvolit, ale zatím umí jen totéž co Juli. |
| Myška v pohybu | Má jediný obrázek vsedě, při běhu i radosti s ním jen poskakuje. |
| Velikost pavouka | Je asi třikrát širší než kuřátko. Teď se nemění, příště posoudit. |
| Vyzkoušet levely 3 a 4 | Oba jsou ve hře celé a čekají na zadavatele, stav částí je v [level-3.md](level-3.md) a [level-4.md](level-4.md). |
| Hodiny v domečku | Ukazují čas ve hře: ráno 8:00, poledne 12:00, každou hodinu až do 20:00, kdy jde kuřátko spát. |
| Hlasy při líhnutí | Pípání a pláč v úvodu jsou dočasné, nahrají se doma (T13). |
| Hudba podle situace | U vrčícího vlka hraje zatím klidná hudba (H32). Honička s medvědem i závěr už svou mají. |

## Před vydáním na Google Play

Celý postup a seznam úkolů je v [release-google-play.md](release-google-play.md).

| Co | Poznámka |
|---|---|
| Zapnout ukládání | Při ladění je vypnuté (T19). Přepnout `Main.SAVES_TO_DISK` na `true` a vyzkoušet pokračování po novém spuštění u obou kuřátek. **Zároveň musí na úvodní obrazovce přibýt možnost vymazat uložený postup zvoleného kuřátka** (přání zadavatele z 30. 12., T24). |
| Projít licence | Rozhodnout, jestli grafika, zvuky a příběh zůstanou pod GPL jako kód (T18), nebo dostanou přísnější licenci. Změna platí jen pro nové verze, už zveřejněné zůstanou pod GPL. |
| Uvést cizí autory ve hře | Hra pro Linux má texty licencí a [autory](../CREDITS.md) v balíčku vedle sebe. V APK jsou uvnitř, hráč se k nim ale nedostane, zatím na ně odkazuje jen popis vydání. Závěrečné titulky autory jmenují, licence v nich nejsou. Zbývá obrazovka s autory a licencemi přímo ve hře. |
| Odchod z hry při načítání mapy | Kdo na Androidu přepne do jiné aplikace zrovna ve chvíli, kdy se staví mapa, a hned se vrátí, uvidí černou obrazovku. Spraví ji další odchod a návrat, hra běží dál. Zjištěno jen v emulátoru, kde stavba mapy trvá přes 10 s, na telefonu ověřit. |
| Plynulost na telefonu | Oprava trávy (T26) kreslí rostliny dvakrát. Na telefonu zkusit louku a jezero, hlavně na starším. Kdyby se hra cukala, změřit, a teprve potom zjednodušovat. |
| Zkouška na telefonu s dítětem | Všechno se zatím ladí na notebooku s klávesnicí. Ovládání prstem a velikost tlačítek jinak posoudit nejde. |

## Další verze

| Co | Poznámka |
|---|---|
| Záchod a strach | Pro verzi 2.0 (H14, H15, H110). |
| Domeček pro celou rodinu | Musí se do něj vejít slepička (máma), kohout (táta) a 5 kuřátek. Podle toho udělat velikost a vnitřek 3D domečku. |
| Lektvary | Na sílu, rychlost a podobně. Rychlé kuřátko se opravdu pohybuje rychleji. Každá postava proto má vlastní tempo času, viz [architecture.md](architecture.md). |
| Víc svobody a zábavy | Věci na hraní, zvířata s pamětí a denním režimem, minihry. Náměty k probrání jsou v [ideas.md](ideas.md). |
