# 075 Veverka a voda

Stav: **zadáno zadavatelem** pro 0.3.2 (H751, H752), podrobnosti navrhla AI (H753 až H755, T127). Mění počet vod ze zadání [002](002-first-impressions.md), jak veverka pije, je v [078](078-squirrel-drinks.md).

Účel: první úkol je krátký a veverka zůstane kamarádka, za kterou má smysl se vracet.

| Když | Pak |
|---|---|
| kuřátko poprvé nalije vodu | korýtko je plné, žízeň zmizí a příběh pokračuje |
| po každém nalití | veverka se zaraduje a hodí vlašský ořech (H784), který dopadne metr od kuřátka a dá se kutálet; z plného korýtka se napije |
| přijde každé další ráno | hladina je nižší |
| přijde 2. nebo 3. ráno od nalití | korýtko je prázdné, veverka má nad sebou žízeň a volá jako na začátku |
| veverka ještě chce dřívko nebo otevřít pařez | příběh má přednost, trocha vody v korýtku zůstane; o další si řekne ráno potom, co má kuřátko srp |
| kuřátko je na jiné mapě | dny běží dál a veverka počká, klidně dlouho |
| kuřátko s vodou v zobáčku odejde z louky | voda se vylije |
| hráč tápe | rada vede dál příběhem, další voda jeho krok není |
| příběh skončil | žádosti o vodu pokračují |

## Čísla

| Co | Kolik |
|---|---|
| zobáčků na plné korýtko | 1 (`Tuning.WATER_CUPS`, 1 až 10) |
| které ráno po nalití má zase žízeň | 2. nebo 3., náhodně (`Tuning.THIRSTY_AFTER_DAYS`) |
| ořech letí za | 0,9 s po nalití |

## Uložené hry

Ze starší hry, kde byla nanesená aspoň jedna voda, je první voda hotová a korýtko plné, o další si veverka řekne za 2 až 3 dny. Den další žádosti se uloží hned s nalitím. Ořech se neukládá.

## Co se nedělá

- Počítadlo ořechů, jídlo nebo odměna z ořechu, nic zlého, když kuřátko vodu nepřinese.
