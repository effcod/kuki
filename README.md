# Kuki

Hra o kuřátku, které hledá svou rodinu. Má čtyři levely, od líhnutí z vajíčka po shledání s mámou.
Pro každé kuřátko si vybereš, jestli má být hra lehčí, nebo těžší. Hraje se bez čtení a hra umí česky i anglicky.

## Chci si zahrát

Hra je ke stažení na stránce [Releases](https://github.com/effcod/kuki/releases), zatím jako zkušební verze.
Tenhle popis platí pro verzi 0.3.4.

**Telefon nebo tablet s Androidem** (7 nebo novější):

1. V telefonu na té stránce klepni na soubor, který končí `-android.apk`, a stáhni ho.
2. Otevři ho. Telefon se poprvé zeptá, jestli smí prohlížeč instalovat aplikace. Povol to a vrať se zpátky.
3. Klepni na Instalovat. Když se ozve Play Protect, že aplikaci nezná, zvol, že ji chceš přesto nainstalovat.

Máš už starší verzi? Novou nainstaluj přes ni, nic nemaž. Rozehraná hra z verze 0.3.2 a starších ale nepokračuje,
kuřátko se znovu vylíhne. Jména a vybraný jazyk zůstanou.

Hra nechce žádná oprávnění a nepřipojuje se k internetu.

**Počítač s Linuxem** (64bitový, s glibc 2.34 nebo novější, třeba Ubuntu 22.04, a grafikou s OpenGL 3.3):

1. Stáhni soubor, který končí `-linux-x86_64.tar.gz`, a rozbal ho.
2. Ve složce, která vznikne, spusť `kuki.x86_64`. Nic dalšího se neinstaluje.

Potom si vyber kuřátko: ťukni na něj, nebo ho zvol šipkami (či A a D) a potvrď mezerníkem, Enterem nebo E.

Kuřátko, za které ještě nehraješ, se zeptá, jak těžká hra to má být: nízký kopeček je lehčí, vysoká hora těžší.

Hra se ukládá sama, každému kuřátku zvlášť: na začátku každého levelu, s každou důležitou věcí a po spánku
v domečku, v hnízdě, v roští nebo v úkrytu. Po načtení je ráno a kuřátko stojí u vchodu do levelu,
ve kterém bylo, ve druhém levelu v hnízdě, když už má klíč od myšky.
Kdo má rozehranou hru, má pod jménem tlačítko hrát. Vajíčko se šipkou vedle něj začne po potvrzení úplně znovu.

## Jak se hraje

- **Ťukni, kam má kuřátko jít.** Dojde tam samo a překážky obejde. Ťukni na věc nebo na zvířátko a kuřátko k nim dojde a udělá,
  co se tam dá dělat. Na počítači je ťuknutí klik myší. Komu se to líbí víc, může táhnout prstem jako joystickem.
- **Velké tlačítko udělá, co je na něm nakreslené:** hrabe, strká, seká, chytá, spí. Kde není co dělat, kuřátko skočí. Ťukání nestačí
  jen u stromu s úlem ve čtvrtém levelu: tam je potřeba skákat.
- **Skok a let se zlepšují tím, jak je kuřátko zkouší.** Kdo skočí v běhu, letí. Kdo najde bílé pírko, může za letu ještě jednou zmáčknout
  skok: kuřátko mávne a doletí dál nebo výš. Bílé pírko je zatím jedno, ve druhém levelu na břehu za lekníny.
- **Rezavohnědé pírko je po mamince.** Kuřátko ho najde v trávě na konci louky. Když je blízko někdo z rodiny, koho ještě nenašlo,
  pírko se chvěje a svítí, čím blíž, tím víc.
- **Myška** dá klíč hned, jak ji kuřátko vysvobodí z pavučiny. Jít s ní k hnízdu je dobrovolné, kdo nejde, tomu ho odhrne sama.
- **Druhé kuřátko** vězí ve třetím levelu v roští a pípá. Když je vlk venku z pasti, odtáhni tři větve a kuřátko vyskočí.
  Samo pak ukáže cestu k medvědovi.
- **Medvěda vyženou včely.** Třikrát vyskoč pod úlem, jde to, i když medvěd spí. Kolem spícího choď bez skákání a pípání, a když otevře oko, zastav se.
  Píšťalka ho vzbudí jen zblízka, asi do 12 metrů.
- **Kládu u máminy dutiny** odstrčí kuřátka samy, chce to šest strčení. Když je u ní přivolaný vlk, stačí jedno. Od třetího strčení
  ale kláda praská a medvěda vzbudí, s vlkem hned. Dokud je medvěd v lese, úplně nepovolí.
- **Jídlo** je kdekoli v trávě: kuřátko hrabe malým tlačítkem nebo klávesou E, napoprvé nenajde nic, potom žížalka vyleze zhruba na každé třetí
  hrábnutí. Žije i v pařezech a ve spadlých kmenech, tam je za minutu a půl nová. Po duhové žížalce se do rána neunaví. Ve dne běhá po cestě brouček, toho musí chytit.
  Vzácnější broučci líp uhýbají a dva nejvzácnější po delší honičce zalezou do trávy, potom vyběhne jiný.
- **Ryby** jde chytat i hlavou: na břehu se na malém tlačítku ukáže rybka a kuřátko potopí hlavu. Nevyjde to pokaždé.
  Hladovému vlkovi v pasti rybu donese, i bez prutu, jinak ji sní.
- **Energie** vydrží kolem deseti minut chůze. Když dochází, ukáže se nad kuřátkem žížalka. Bez energie chodí pomaleji, ale ve dne neusne.
- **Věci, které kuřátko má,** jsou vlevo pod sebou. Ťuknutím si je vezme do křídla, píšťalka přitom zapíská.
- **Nevíš, co dál?** Chvíli počkej, asi půl minuty. Kuřátko nebo veverka poradí a na zemi se rozzáří stopy, které ukazují směr.
  Kdo od kuřátka něco chce a není vidět, má u okraje obrazu bublinu se šipkou.
- **Spát** jde v domečku, v hnízdě ve druhém levelu, ve třetím levelu v roští, až je druhé kuřátko venku, a ve čtvrtém levelu
  v křoví s dírou, když medvěd leží daleko nebo už v lese není.
  První ťuknutí tam kuřátko dovede, druhé po chvilce ho uspí.
- **V noci se spát nemusí.** Den i s nocí trvá deset minut, před setměním kuřátko zívne. Ráno přijde i bez spaní.
  Samo usne jen v noci, když je hodně unavené a zůstane stát.

## Ovládání

| Co | Dotyk nebo myš | Klávesnice |
|---|---|---|
| výběr kuřátka | ťukni na kuřátko | šipky nebo A a D, potom mezerník, Enter nebo E |
| jak těžká hra bude | ťukni na kopeček, nebo na horu | šipky nebo A a D, potom mezerník, Enter nebo E; Esc se vrátí |
| čeština, nebo angličtina | ťukni na vlaječku vpravo nahoře | šipka nahoru nebo W, potom šipky nebo mezerník |
| začít znovu od vajíčka | malé tlačítko s vajíčkem pod jménem, potom Ano | šipka dolů nebo S, potom mezerník a totéž u otázky |
| přejmenování kuřátka | ťukni na jméno s tužkou, napiš nové a potvrď fajfkou | klikni na jméno, Enter potvrdí, Esc nechá staré |
| praskání vajíčka v úvodu, záběr při chytání ryby | ťukni kamkoli | mezerník, E nebo Enter |
| přeskočení úvodu, přivítání s mámou a závěru | dvojitá šipka vpravo nahoře | N |
| chůze | ťukni, kam má dojít, nebo táhni prstem kdekoli | šipky nebo WASD |
| co se hodí k místu: hrabání u kmene, voda, kámen, dřívko, pařez, sekání, brouček, prut, ryba, past, větve v roští, kláda, spaní | ťukni přímo na tu věc, nebo velké tlačítko, ikona ukazuje, co udělá | mezerník, E nebo Enter |
| hrabání v trávě | malé tlačítko nad velkým; do hnědé půdy i ťuknutím na ni | E nebo Enter |
| potopit hlavu pro rybu (na břehu) | malé tlačítko s rybkou nad velkým | E nebo Enter |
| skok, v běhu let | velké tlačítko, když na něm je šipka nebo křídla, jinak malé nad ním | Shift, a kde není co dělat, i mezerník |
| mávnutí za letu, když má kuřátko bílé pírko | ještě jednou totéž tlačítko | Shift nebo mezerník |
| pohlazení | ruka na hlavičce kuřátka, nebo ťukni na kuřátko | H nebo Q |
| pípnutí, kdo je blízko, odpoví | malé tlačítko se zobáčkem | C |
| vzít věc do křídla a zase ji schovat | ťukni na ni vlevo na obrazovce | číslice 1 až 9, shora dolů |
| přivolání vlka, když už má kuřátko píšťalku | ťukni vlevo na píšťalku | P, nebo její číslice |
| posunutí stupínku | jdi do něj | jdi do něj |
| do domečku a ven | zamiř tam, dojde samo | zamiř tam, dojde samo |
| „Pokračování příště“ na konci příběhu | ťukni na hrát dál, nebo na konec | šipky nebo A a D, potom mezerník, Enter nebo E; Esc hraje dál |
| návrat na úvodní obrazovku | tlačítko zpět na telefonu | Esc |
| zavření hry na úvodní obrazovce | tlačítko zpět na telefonu | Esc |

## Chci hru sestavit

Hra se sestavuje pro Linux a pro Android.

### Co potřebuješ

- [Godot 4.8](https://godotengine.org/download/archive/4.8-stable/), v příkazech níže jako `godot`
- oficiální šablony pro export ze stejné stránky; v Godotu je přidáš v nabídce Editor → Manage Export Templates
- bash a Python 3 s modulem venv (na Ubuntu balíček `python3-venv`)
- internet při prvním běhu `./verify.sh`, stáhne si nástroje do složky `.venv/`

### Spuštění

Po stažení zdrojového kódu jednou připrav projekt, bez toho se hra neotevře:

```bash
godot --headless --path . --import
```

Potom hru spouštěj takhle:

```bash
godot --path .
```

Rovnou do levelu 2 se dostaneš s `godot --path . res://world/main.tscn -- --map=web_meadow`,
do levelu 3 s `--map=wolf_forest` a do levelu 4 s `--map=bear_forest`. Těžší hru přidá `--difficulty=hard`.
Tvoje uložená hra se tím nezmění.

### Kontroly

```bash
GODOT=godot ./verify.sh
```

Spustí styl, hranice mezi složkami, katalog, testy i vyexportovanou hru a do `build/` uloží balíček k předání.
Místo `godot` může být i celá cesta: `GODOT=/cesta/k/godotu ./verify.sh`. Podrobné výpisy jsou v `build/logs/`.

### Export

```bash
mkdir -p build/linux
godot --headless --path . --export-release Linux build/linux/kuki.x86_64
```

Pro Android potřebuješ navíc Javu 17 nebo novější, Android SDK (balíčky `platform-tools`, `build-tools;36.1.0` a `platforms;android-36`)
a vlastní podpisový klíč, ten vyrobí třeba `keytool -genkeypair -keystore muj.keystore -alias kuki -keyalg RSA -validity 10000`.

```bash
export ANDROID_HOME=/cesta/k/android-sdk JAVA_HOME=/cesta/k/jave
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/cesta/muj.keystore GODOT_ANDROID_KEYSTORE_RELEASE_USER=kuki
read -rs GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD && export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
GODOT=godot tools/export_android.sh
```

Hotové APK bude v `build/android/`. Jak se dělá vydání na GitHubu, popisuje [architektura](docs/architecture.md#vydání).

### Obrázky a zvuky

Hotové soubory jsou v `assets/`, ke hraní ani k sestavení je vyrábět nemusíš. Vlastní obrázky, modely
a zvuky vyrobí znovu jeden příkaz, trvá několik minut:

```bash
tools/build_assets.sh ../kuratka
```

Potřebuje složku `.venv/` (založí ji `./verify.sh`), [Blender 5.3](https://www.blender.org/download/) jako `blender`
a vedle hry repo kuratka s předlohami. To zatím není veřejné a tři předlohy v jeho gitu chybí: `home_big.png`,
`family_photo.png` a `zaba.png`. Předlohy z nástrojů umělé inteligence se berou jako hotové.

Novou rodinnou fotku pro závěr vyfotí přímo ve hře `tools/make_family_photo.sh`, potřebuje k tomu obrazovku.

Dokumenty: [rozhodnutí](docs/decisions.md), [vize](docs/vision.md), [architektura](docs/architecture.md).

## License

Copyright (C) 2026 effcod

Kuki, including its graphics, sounds and story, is free software: you can redistribute it and/or modify it under the terms of
the [GNU General Public License](LICENSE) as published by the Free Software Foundation, either version 3 of the License,
or (at your option) any later version. It comes WITHOUT ANY WARRANTY; see the license for details.

Authors and licenses of third-party parts are in [CREDITS.md](CREDITS.md), the origin of every file is in the
[catalog](assets/catalog.json). “Vlastní” (our own) in the catalog means GPL.
