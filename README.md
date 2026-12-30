# Kuki

Hra o kuřátku, které hledá svou rodinu. Má čtyři levely, od líhnutí z vajíčka po shledání s mámou.
Pro každé kuřátko si vybereš, jestli má být hra lehčí, nebo těžší.

## Chci si zahrát

Hra je ke stažení na stránce [Releases](https://github.com/effcod/kuki/releases), zatím jako zkušební verze 0.1.2.

**Telefon nebo tablet s Androidem** (7 nebo novější):

1. V telefonu na té stránce klepni na soubor `kuki-0.1.2-android.apk` a stáhni ho.
2. Otevři ho. Telefon se poprvé zeptá, jestli smí prohlížeč instalovat aplikace. Povol to a vrať se zpátky.
3. Klepni na Instalovat. Když se ozve Play Protect, že aplikaci nezná, zvol, že ji chceš přesto nainstalovat.

Máš už starší verzi? Novou nainstaluj přes ni, nic nemaž.

Hra nechce žádná oprávnění a nepřipojuje se k internetu.

**Počítač s Linuxem** (64bitový, s glibc 2.34 nebo novější, třeba Ubuntu 22.04, a grafikou s OpenGL 3.3):

1. Stáhni `kuki-0.1.2-linux-x86_64.tar.gz` a rozbal ho.
2. Ve složce, která vznikne, spusť `kuki.x86_64`. Nic dalšího se neinstaluje.

Potom si vyber kuřátko: ťukni na něj, nebo ho zvol šipkami (či A a D) a potvrď mezerníkem, Enterem nebo E.

Kuřátko, za které ještě nehraješ, se zeptá, jak těžká hra to má být: nízký kopeček je lehčí, vysoká hora těžší.

Hra se ukládá sama, každému kuřátku zvlášť: na začátku každého levelu, s každou důležitou věcí a po spánku doma.
Kdo má rozehranou hru, má pod jménem tlačítko hrát. Vajíčko se šipkou vedle něj začne po potvrzení úplně znovu.

## Ovládání

| Co | Dotyk nebo myš | Klávesnice |
|---|---|---|
| výběr kuřátka | ťukni na kuřátko | šipky nebo A a D, potom mezerník, Enter nebo E |
| jak těžká hra bude | ťukni na kopeček, nebo na horu | šipky nebo A a D, potom mezerník, Enter nebo E; Esc se vrátí |
| začít znovu od vajíčka | malé tlačítko s vajíčkem pod jménem, potom Ano | šipka dolů nebo S, potom mezerník a totéž u otázky |
| přejmenování kuřátka | ťukni na jméno s tužkou, napiš nové a potvrď fajfkou | klikni na jméno, Enter potvrdí, Esc nechá staré |
| praskání vajíčka v úvodu, záběr při chytání ryby | ťukni kamkoli | mezerník, E nebo Enter |
| přeskočení úvodu a závěru | dvojitá šipka vpravo nahoře | jen myší |
| chůze | táhni prstem kdekoli | šipky nebo WASD |
| skok, v běhu let | tlačítko se šipkou nebo křídly | mezerník |
| hrabání, voda, kámen, dřívko, pařez, sekání, prut, ryba, past, kláda, spaní (podle místa) | tlačítko nad skokem | E nebo Enter |
| pohlazení | ruka na hlavičce kuřátka, nebo ťukni na kuřátko | H nebo Q |
| pípnutí, kdo je blízko, odpoví | malé tlačítko se zobáčkem | C |
| přivolání vlka, když už má kuřátko píšťalku | tlačítko s píšťalkou | P |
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
