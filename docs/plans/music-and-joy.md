# Hudba a radost

Stav: **odsouhlaseno zadavatelem 30. 12. 2026**, 31. 12. 2026 přesunuto z verze 0.2.0 do dalších. Nepiš ho znovu, vycházej z něj. Až se bude stavět, dostane každý úkol vlastní zadání ve [specs/](../specs/)
a tenhle soubor se smaže.
Podklady: H406, H419, H32, H29.

**Cíl:** hra zní pokaždé trochu jinak, je poznat, že se něco povedlo, a záchrana mámy je opravdová.

## Úkoly, všechny zároveň

| # | Úkol | Upřesnění |
|---|---|---|
| 1 | **Hudba v každém levelu** (11) | Louka si nechá dnešní skladbu a dostane druhou na střídání, levely 2 až 4 každý svou. Plynulé prolnutí při přechodu, občas půl minuty jen příroda. Hudba honičky a závěru má přednost. U vrčícího vlka v levelu 3 hudba ztichne nebo zvážní (H32). Večer hraje tišeji. |
| 2 | **Znělky a oslavy** (3) | Veverka, myška, žába a vlk mají každý svou znělku, drobné úspěchy kratší a tišší. Při velkém úspěchu se kamera na chvíli přiblíží a létají pírka nebo lístky, nejvýš 2 vteřiny a dá se během nich odejít. |
| 3 | **Viditelný trénink** (6) | Skok i let mají tři stupně, počítají se z dosavadního tréninku. Nový stupeň oslaví zvuk, pírka a hvězdičky u tlačítka. Kdo má uloženou hru natrénovanou, vidí stupně hned a bez oslavy. |
| 4 | **Chybějící zvuky** | Pád do vody dostane skutečné šplouchnutí. Projdi všechny události ve hře a najdi ty němé nebo se zvukem, který se k nim nehodí (kopnutí do oříšku je dnes potichu). Připrav i zvuky pro další části: kutálení, trhání kytky, déšť na trávě, kýchnutí, zalití čaje, kouzlo, kroky v listí, hlasy tří sourozenců. Kdo je bude potřebovat, je v ostatních souborech v `docs/plans/`. |
| 5 | **Vlk odvalí kmen hlavou** | Strkání do kmene v levelu 4, než vyběhne máma, zadání zadavatele z 30. 12. 2026. Podrobně níže. |

**Vlk a kmen podrobně.** Od 0.3.3 kmen odstrčí hráč s oběma kuřátky, vlk jen pomáhá a být u toho nemusí ([082](../specs/082-log.md), H778).
Kuřátka se opírají o pravý konec, vlk ale pořád táhne za levý a nemá ho za co držet. Zbývá: vlk jde na stranu kuřátek a **tlačí hlavou** s nimi,
má to působit opravdově. Dnes to řídí `core/fallen_log.gd` (`AWAY`, `HOLDS_TO`, `PUSHES_FROM`), `core/log_haul.gd`, `GRIPS` v `core/reunion.gd`
a póza `pull` ve `world/wolf_body.gd`. Přivítání začíná, až když kmen povolí.

- Vlk obejde kmen na opačnou stranu, než kam se odvalí, skloní hlavu, opře čelo **o kmen** a zapře se zadníma nohama. Čelo se kmene dotýká celou dobu, nesmí být v něm ani kus od něj.
- Vlk tlačí zároveň s kuřátky, při jejich strčení. Sám nezačne. Bez něj musí strkání vypadat stejně dobře jako dnes.
- Kmen se **odvalí**, neklouže: je vidět, že má váhu, otáčí se, drhne o zem, zvedne trochu prachu a listí a na konci dosedne. Vlk si oddechne a oklepe se.
- Kmen je dnes jeden plochý obrázek (`scenery/fallen_log`), na kterém by otáčení vypadalo falešně. Nejdřív zkus jednoduchý 3D kmen se stejnou kresbou kůry, letokruhy, větví a mechem.
  Na pohled musí ležet na místě stejně jako teď. Když to nevyjde hezky, použij několik nakreslených fází.
- Všichni musí být při tlačení vidět, vlk nesmí zmizet za kmenem ani ve stromu a nikdo neprojde druhým. Když strana, ze které se tlačí, není vidět, smí se kmen odvalit na jinou stranu.
  Kde nakonec leží, ať nepřekáží vchodu ani příchodu mámy.
- Poslední strčení zůstane nejvýš o 3 vteřiny delší než dnes a na ně navazuje ticho a máma beze změny. H234, H778 a zadání 082 uprav.
- Ověř to na sérii snímků po čtvrt vteřině z herní kamery, s vlkem i bez něj. Hráč v review odpoví hlavně na otázku, jestli je věřit, že tam ten kmen má váhu.

## Pozor na

- Úkoly 1, 2 a 4 sahají do `world/sounds.gd`. Místo pro hudbu podle mapy a pro znělky připraví autor úkolu 1 jako první malý commit, slouč ho a ostatní si ho vezmou.
- Licence: jen CC0, nebo jiná, která dovolí Google Play i GPL. Každý soubor do `CREDITS.md` a katalogu, i s odkazem na zdroj.
- Nikdo z vás neslyší. Ke každé skladbě připrav dvě až tři možnosti a stránku na poslech mimo repo, kde si zadavatel pustí všechno nové
  a uvidí, co je teď ve hře. Výměna má být otázka jednoho řádku. Do `vysledek.md` napiš, že to nikdo neposlouchal.

## Hotovo, když

- na každé mapě hraje jiná hudba, prolnutí ani návrat z honičky neudělá díru nebo skok hlasitosti (změřeno z nahrávky)
- hlasitost nových zvuků sedí k dnešním a nic nepřebuzuje
- žádná oslava nikdy nezablokuje ovládání ani neskryje důležitou bublinu
- vlk se kmene při tlačení opravdu dotýká a strkání projde s vlkem i bez něj
- velikost hry pro Android nenaroste o víc než 15 MB

## Podrobnosti z přípravy

Návrhy AI, kterých se drž, dokud zadavatel neřekne jinak.

- **Hudba:** louka si nechá dnešní `meadow.mp3` a dostane druhou skladbu. Level 2 zvědavá, level 3 lesní a tišší, level 4 tajemná, ale ne děsivá. Hudba honičky a závěru (`chase_loop`, `family_loop`) se jako hudba levelu nepoužije.
  Zdroj: Komiku na archive.org (CC0) nebo Wikimedia Commons. Freesound a OpenGameArt automatické stahování zakazují. Hlasitost jako dnešní hudba (asi −17 LUFS), formát Ogg.
- **Oslavy:** ještě ve verzi 0.1.2 hrála stejná znělka u 12 událostí. Přiblížení kamery už umí `FollowCamera.film`.
- **Trénink:** do maxima je to 34 skoků a 20 vzletů a hráč se to nedozví, `Game` ohlásí jen `jumped` a `took_off`. Trénink se ukládá, stupeň se z něj jen počítá.

## Co se od napsání změnilo

- Hra se od 0.2.0 ovládá i ťuknutím. Každá nová věc, se kterou se dá něco dělat, na ně musí reagovat stejně jako na hlavní tlačítko.
- V medvědím lese se dá spát v úkrytech.
- Druhé kuřátko po otevření pasti zůstane v roští a hráč ho vysvobodí ([080](../specs/080-rescue.md)).
