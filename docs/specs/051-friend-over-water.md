# 051 Druhé kuřátko nad vodou a v ní

Stav: **zadáno zadavatelem** (2026-12-31), podrobnosti navrhla AI a čekají na kontrolu (H530 až H534, T94), chování určuje H545. Od 0.3.4 jde druhé kuřátko v rybníku do vody za hráčem (H792). Doplňuje [013](013-second-chick.md).

Když hráč z letu dopadl doprostřed tůně a brodil se dál, druhé kuřátko se nad vodou pořád obracelo ke břehu a zpátky, za jeden přechod 33 až 42krát.

| Když | Pak |
|---|---|
| hráč letí nad vodou | druhé kuřátko letí plynule za ním, za celý přelet se otočí nejvýš dvakrát a skončí do 3 m od něj; za rychlým letem se smí na chvilku opozdit |
| hráč se v rybníku brodí | brodí se za ním, ponořené stejně hluboko jako on; když ho dohání přes vodu z dálky, letí a dosedne u něj |
| hráč v rybníku stojí | stojí ve vodě vedle něj na jednom místě, nebo počká na břehu; je od něj 1 až 2,6 m a nepřebíhá |
| hráč ve vodě vyskočí | zůstane ve vodě |
| hráč vyleze na břeh | druhé kuřátko je do 2 vteřin vedle něj na suchu, nebo na nejbližším suchu, a zůstane tam; z rybníka vyjde po svých |
| hráč je v jezeře s proudem v levelu 2 | druhé kuřátko letí nad vodou a třepotá se vedle něj, proud by ho odnesl |
| hráč čeká na leknínu a po suchu se k němu nedá | přeletí na volný leknín do 2,6 m od něj |
| ve vodě přijde noc | dostane se na sucho a teprve tam usne |
| hráč jde po břehu nebo skáče mezi lekníny | platí [013](013-second-chick.md), na souši se nic nemění |

Platí na všech mapách s vodou: na louce, u jezera v levelu 2 i u rybníčku v levelu 3. Unavit se druhé kuřátko nemůže (H116).

## Hotovo, když

- každý řádek má test v `tests/friend_over_water_test.gd` a nová mapa s vodou v něm nesmí chybět
