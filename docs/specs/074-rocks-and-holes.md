# 074 Kameny podle velikosti a důlky, které zarostou

Stav: **zadáno zadavatelem** pro 0.3.2, podrobnosti navrhla AI a čekají na kontrolu (H748 až H750). Mění počet strčení a důlky ze zadání [031](031-rainbow-worm.md) a [063](063-logs-and-rainbow-worms.md), ostatní tam platí dál.

Účel: malý kámen nedá tolik práce jako velký, louka po čase zase zaroste a odvalený kámen neproblikává jinou věcí.

| Když | Pak |
|---|---|
| kuřátko strčí do malého kamene | hned se odvalí, řada nad hlavou se neukáže |
| strčí do středního nebo velkého | zakýve se a řada ukazuje, kolik strčení zbývá (v těžší hře ne, jako dřív); čím blíž konci, tím víc se kýve |
| kameni stojí někdo v cestě | jen se zakýve a energii to nebere, i když stačí jedno strčení (H383) |
| kámen se odvalí kamkoli | neleží ve stejné rovině jako strom, houba, kámen ani jiná neprůhledná věc, rozdíl je aspoň 0,05 m |
| po odvalení přijde první ráno a důlek je prázdný | je menší a od kraje do něj roste tráva; druhé ráno je pryč a není tam co hrabat |
| v důlku čeká žížalka | důlek zůstane, dokud ji kuřátko nesní, rána se počítají až potom |
| snědená žížalka se první ráno vrátí | důlek se zase otevře a rána začnou znovu |
| kuřátko je na jiné mapě nebo noc probdí | zarůstá to stejně |
| načte se hra z dřívější verze | důlky jsou celé a zarůstají od prvního rána po načtení |

## Čísla

| Co | Kolik |
|---|---|
| strčení | do poloměru 0,6 m jedno, do 0,75 m dvě, větší tři; kámen s dřívkem dvě |
| důlek zmizí | druhé ráno (`Tuning.HOLE_GONE_AFTER_DAYS`) |

Všechna čísla strčení a rán jsou v `core/tuning.gd` a jdou změnit na 1 až 10. Stav důlku je ve skutcích kuřátka, v uložené hře nic nového není.

## Co se nedělá

- Jiná cena jednoho strčení, jiný vzhled kamenů, zarůstání vyhrabaných důlků v trávě.
