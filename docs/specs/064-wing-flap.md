# 064 Mávnutí za letu

Stav: **zadáno zadavatelem** pro 0.3.0, podrobnosti navrhla AI a čekají na kontrolu (H680 až H684, T114). Pírka, která mávnutí dávají, se sbírají podle zadání 071.

Let se dá ovládat i ve vzduchu: kdo mávne ve správnou chvíli, doletí dál nebo vystoupá výš.

| Když | Pak |
|---|---|
| kuřátko letí a hráč zmáčkne skok (velké tlačítko, malé tlačítko, mezerník, Shift) | mávne křídly, ozve se švihnutí, vyletí pár bílých pírek, trochu vystoupá a doletí dál |
| mávne na konci letu | let je o 2 metry delší |
| mávne hned po vzletu | vyletí asi o 0,35 metru výš, než by vyletělo, a let je delší jen asi o 1,5 metru |
| už v tomhle letu mávlo tolikrát, kolik má bílých pírek, nebo žádné nemá | stisk nedělá nic, jako dřív |
| dopadne | mávnutí má zase všechna |
| hráč stiskne skok dvakrát rychle za sebou nebo klávesu drží | mávne jednou; po vzletu a po mávnutí se 0,2 vteřiny mávnout nedá |
| skočí z místa, někdo ho odhodí, vede ho příběh nebo za letu ťukne na zem | mávnutí to není |
| je noc | let je v poloviční výšce a stejně dlouhý; mávnutí ho prodlouží jako ve dne, ale nezvedne |

Mávnutí nestojí žádnou energii. Čísla jsou v `core/tuning.gd` a `core/leap.gd`. Trénink skoku a letu se nemění.

## Co by delší let přeskočil

Překážky platí i ve vzduchu, let proto přeskočí jen vodu, ať je jakkoli dlouhý. **Zakázané není mávnutí nikde.** Hlídá to `tests/spec_064_maps_test.gd`.

| Mapa | Let o 4 metry delší než dnešní natrénovaný |
|---|---|
| level 1 | nic: tůňka jde obejít, vysoká tráva v přechodu drží i ve vzduchu |
| level 2 | nic nového: jezero (a s ním písničku) přeletí natrénované kuřátko už dnes (H62). S pírky na to ale stačí kratší trénink: bez pírka 70 %, s jedním 40 %. Pírko ale leží až za jezerem ([071](071-one-white-feather.md)), pomůže tedy jen při návratu |
| level 3 | nic: tůň jde obejít, past, houští i smrky v přechodu drží |
| level 4 | nic: voda tu není, kládu odstrčí i kuřátko bez pírek; medvědovi uteče, kdo létá, i bez pírek |
