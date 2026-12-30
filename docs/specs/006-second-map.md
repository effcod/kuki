# 006 Druhá mapa a přechod mezi levely

Stav: **zadáno zadavatelem** (2026-12-29), čeká na vyzkoušení. Příběh a úkoly levelu jsou v [level-2.md](../level-2.md).

## Jak se to má chovat

| Když | Pak |
|---|---|
| kuřátko bez srpu dojde na konec cesty | vysoká tráva ho nepustí a tlačítko sekání se neukáže |
| kuřátko má srp a stojí u vysoké trávy | tlačítko se změní na sekání; po třech seknutích je cesta volná |
| kuřátko projde vysekanou trávou | obrazovka se krátce zatmí a je na nové mapě |
| kuřátko se vrátí na začátek nové mapy | je zase na louce u domečku |
| kuřátko odejde z louky a vrátí se | snědené žížalky se neobnoví, to až ráno |
| kuřátko hrabe v levelu 2 | nic nenajde, jídlo tam zatím není |
| kuřátko v levelu 2 usne mimo hnízdo | je to noc venku, hra se neuloží |
| kuřátko jde ke hnízdu, pavučině, pavoukovi nebo kmeni | dojde k nim; na druhý břeh jezera pěšky nedojde |
| hráč hru uloží a spustí znovu | posekaná tráva zůstane posekaná |

## Co tu ještě není

Myšku, pavouka a hnízdo přidává [007](007-mouse-in-the-web.md). Žába, písnička a level 3 chybí,
na druhém břehu jezera proto zatím nic není.

## Hotovo je, když

- všechny řádky tabulky mají test a `./verify.sh` je zelený
- zadavatel hru vyzkouší a schválí
