# 084 Přehrání hry

Stav: **postavené** (2027-01-02), zadavatel schválil (T130). Hráč nic nepozná. Před vydáním verze hru přehraje počítač
a člověk nebo agent prohlíží jen to, na co ukáže.

`tools/replay.sh [--only MAPA] [--against VERZE] [--no-pictures]`, celé trvá asi 3,5 minuty při dvou hrách zároveň.

| Když | Pak |
|---|---|
| pustí se přehrání | hra se čtyřikrát projde od vajíčka do konce skutečnými klávesami a dotyky, za obě kuřátka a obě náročnosti |
| kuřátko přijde na novou mapu nebo se stane krok příběhu | dva ze čtyř průchodů to vyfotí, jeden na 1280 × 720 a druhý na 1600 × 720 |
| průchod skončí | snímky jsou po dvanácti na listech s popisky |
| hraje zlobivý hráč | dvanáctkrát dojde do konce, a přitom mačká všechno, bloudí, ťuká na věci, leze k nebezpečí, hladoví a vypíná hru |
| zlobivý hráč udělá, co rada ukazuje | na místě musí být tlačítko, o kterém rada mluví, i když je hladový u jiné činnosti |
| zlobivý hráč hru vypne a zapne | je na stejné mapě, nechybí mu věci ani skutky a na mapách nic z toho, co už bylo uložené (voda, kámen, klíč, sloky písničky…) |
| kuřátko stojí | musí se moct aspoň někam pohnout |
| zadá se jiná verze | vyfotí se 14 stejných míst v obou a ukáže se, kde se liší víc než 1 % obrázku |
| zadá se mapa | všechno skončí, když z ní kuřátko odejde |
| něco se najde, nebo se některá hra nedohraje | je to ve zprávě i s číslem semínka a příkaz skončí chybou |
| vzhled se změnil | není to chyba, jen se ukáže, kde |

Každý průchod má stejnou náhodu, nález se proto dá přehrát znovu: `tests/replay_mischief.gd` se stejným číslem semínka.

Co se po vypnutí smí ztratit, je v `MischiefBot.SAVED_LATER`: přestřižená pavučina, rozhrabané listí, první strčení do kmene,
první mávnutí, nakouknutí druhého kuřátka. Hra je uloží až s dalším důležitým krokem a hráč je udělá znovu. Stejně
se vrátí důlky po kamenech, když se vrátí den. Co už jednou uložené bylo, se ztratit nesmí nikdy.

Radu bot neověřuje u kroků bez tlačítka (písnička, myška, úl, přechod na další mapu), během honičky, a když žádná nepřijde.

Nedělá se: vzorové snímky v gitu, posuzování, jestli je obrázek hezký, zvuk, plynulost, opravdový telefon.
