# Vydání na Google Play

Stav: 2026-12-30. **Cíl je interní test (H109)**, tedy hra v telefonech rodiny a známých přes Google Play.
Začne se, až bude hotový level 4. Fakta jsou ověřená na stránkách Googlu a Godotu, znovu je hledat není potřeba.
Před veřejným vydáním ale zkontroluj, jestli se pravidla mezitím nezměnila.

## Tři stupně vydání

| Stupeň | Kdo hru uvidí | Co je potřeba |
|---|---|---|
| **Interní test** ← sem míříme | nejvýš 100 lidí, které pozveš e-mailem | účet a soubor s hrou; popis hry, dotazníky ani 12 lidí potřeba nejsou |
| Uzavřený test | pozvaní lidé, seznam až 2 000 | vyplněný obchod a dotazníky; **aspoň 12 lidí přihlášených 14 dní v kuse** |
| Veřejné vydání | všichni | žádost po uzavřeném testu, posouzení obvykle do 7 dní |

- Lidé z interního testu se do těch 12 nepočítají, podmínka mluví jen o uzavřeném testu.
- Otevřený test je u nového osobního účtu až po povolení veřejného vydání.
- Hodnocení na Google Play testeři psát nemůžou, nehotová hra si tak nepokazí pověst.
- Interní test nemusí projít běžnou kontrolou pravidel.

## Seznam úkolů: interní test

### 1. Účet (dělá zadavatel, jde začít kdykoli)

- [ ] **Založit nový účet Google jen pro hru**, například `kuki.hra@gmail.com`, pokud bude volný. E-mail vývojáře je na Google Play veřejný, soukromý tam proto nedávej.
- [ ] Zapnout u něj dvoufázové ověření a jako záchranný e-mail dát svůj běžný. Kdo přijde o tenhle účet, přijde o přístup ke hře.
- [ ] Na [play.google.com/console](https://play.google.com/console) založit **osobní** účet vývojáře. Účet pro organizaci chce firemní číslo D-U-N-S.
- [ ] Zaplatit **25 dolarů**, jednou provždy. Předplacené karty Google nebere.
- [ ] Vyplnit skutečné jméno a adresu a ověřit totožnost občankou nebo pasem. Když údaje nesedí, poplatek se nevrací.
- [ ] Zvolit veřejné jméno vývojáře, třeba `effcod`. Jde kdykoli změnit.
- [ ] Ověřit e-mail pro veřejnost a kontaktní e-mail a telefon, které vidí jen Google.
- [ ] Nainstalovat do telefonu aplikaci **Play Console** a potvrdit v ní, že máš telefon s Androidem 10 nebo novějším. Trvá to asi minutu.
- [ ] Prohlédnout si, co o tobě Google Play veřejně ukazuje. **Skutečné jméno a země tam budou vždy.** Celá adresa má být vidět jen u toho, kdo na Google Play vydělává, jedna stránka nápovědy to ale popisuje méně jasně.

### 2. Hra (dělá AI)

- [ ] Hotový a schválený level 3 a level 4.
- [x] Zapnout ukládání (T29) a přidat na úvodní obrazovku vymazání uloženého postupu (H345). Na počítači je pokračování u obou kuřátek vyzkoušené.
- [ ] Vyzkoušet pokračování i na telefonu: zavřít hru ze seznamu aplikací a pustit ji znovu.
- [x] Přidat export pro Android jako APK k vyzkoušení mimo Google Play: cíl Android 16 (API 36), bez jediného oprávnění. Vychází na GitHubu (T22).
- [ ] Přidat export ve formátu **AAB**, ten Google Play vyžaduje. Potřebuje Gradle a úplné šablony Godotu 4.8, v počítači chybí `android_source.zip`.
- [ ] Vyzkoušet hru na telefonu ještě mimo Google Play: rychlost, ovládání prstem, velikost tlačítek, tlačítko zpět, zvuk.
- [ ] Vyrobit konečnou ikonu, zatím je provizorní. Podobu schválí zadavatel.
- [ ] Přidat do hry místo, kde jsou vidět autoři a licence (`CREDITS.md`).
- [ ] Zvednout číslo verze i pořadové číslo `version/code` v `export_presets.cfg`. Každý nahraný soubor musí mít vyšší pořadové číslo než ten předchozí.

### 3. Rozhodnutí, která nejdou vzít zpátky (schvaluje zadavatel)

- [ ] **Název balíčku** je schválený: `io.github.effcod.kuki` (T20). Před prvním nahráním zkontrolovat překlepy, je vidět v adrese hry a po nahrání už nejde nikdy změnit.
- [x] **Podpisový klíč** je vytvořený (T25). Je mimo repo a v tajných údajích projektu na GitHubu.
- [ ] Klíč i heslo ulož ještě na jedno místo mimo tenhle počítač. Z GitHubu se tajné údaje přečíst nedají. Na Google Play umí ztracený klíč vyměnit Google, ale zdrží to. U APK z GitHubu by se hra musela odinstalovat a nainstalovat znovu.

### 4. Spuštění testu (dělá zadavatel, AI radí krok za krokem)

- [ ] V Play Console založit aplikaci: jméno Kuki, hra, zdarma.
- [ ] Otevřít *Testování → Interní testování → Testeři* a vytvořit seznam e-mailů. Každý tester potřebuje **účet Google**.
- [ ] Zadat e-mail pro připomínky.
- [ ] Vytvořit vydání, nahrát soubor AAB a potvrdit ho. Podepisování nechat na Googlu, je to výchozí volba.
- [ ] Poslat testerům odkaz. Každý ho otevře, potvrdí účast a hru nainstaluje.
- [ ] Počítat s tím, že poprvé může trvat i několik hodin, než odkaz začne fungovat. Další verze dorazí během minut.

### 5. Co zjistit od testerů

- [ ] Jaký mají telefon a jestli hra běží plynule.
- [ ] Kde se zasekli a co nepochopili. Neradit jim, jen se dívat.
- [ ] Jak dlouho jim trval průchod a jestli dohráli.

## Až po interním testu: veřejné vydání

- [ ] Sehnat **aspoň 12 lidí**, raději 15 až 20, kdyby někdo odpadl. Musí hru opravdu hrát, Google se na to ptá.
- [ ] Stránka o ochraně soukromí s veřejným odkazem. Povinná je, i když hra nic nesbírá.
- [ ] Dotazník o datech: hra nic nesbírá ani neposílá.
- [ ] Dotazník k věkovému hodnocení. Znovu se vyplňuje, když se změní obsah, třeba přibude násilí.
- [ ] Cílový věk. Skupiny jsou do 5, 6–8, 9–12, 13–15, 16–17 a 18+. Vybrané jsou **6–8 a 9–12** (T50).
- [ ] Obrázky: ikona 512 × 512, úvodní obrázek 1024 × 500, aspoň 2 snímky ze hry. Pro doporučování ve výběrech 3 snímky na šířku 1920 × 1080.
- [ ] Název do 30 znaků, krátký popis do 80. Popisovat jen to, co ve hře je. Bez slov jako „nejlepší“, bez smajlíků a bez cen.
- [ ] Projít licence (T18) a zveřejnit zdrojový kód přesně té verze, která vychází.
- [ ] Po 14 dnech testu požádat o vydání. Google se ptá, kdo hru zkoušel, co říkal a co se podle toho změnilo.

Od začátku uzavřeného testu do vydání počítej aspoň tři týdny.

## Pravidla, která se týkají přímo Kuki

| Téma | Co platí | Co z toho plyne |
|---|---|---|
| Nedokončená hra | Hra nesmí padat ani mít velmi málo obsahu. O krátké hře s pozdějším pokračováním pravidla nic neříkají. | 1.0 vydat jako krátkou, ale uzavřenou hru. 2.0 bude její aktualizace pod stejným názvem balíčku. |
| Předběžný přístup | Google ho dává jen vybraným vývojářům. | Nepočítáme s ním. |
| Hra pro děti | Platí pravidla Families: vhodný obsah, žádné sledování, reklamy jen ze schválených zdrojů. | Splňujeme skoro samo: žádné reklamy, nákupy, účty ani internet (T6). |
| Násilí | U skupin 6–8 a 9–12 vadí realistické násilí a zranění. O kreslené krvi pravidla nic neříkají. | Kousnutí a medvěd ano, ale kresleně. Krev raději žádná nebo skoro žádná. |
| Obrázky v obchodě | Kreslená zvířátka lákají děti a Google podle nich posuzuje cílový věk. | Přiznat, že je hra pro děti. |
| Velikost | Základ hry smí mít 500 MB ke stažení. | Obrázky a zvuky mají 25 MB, velikost nás netrápí. |
| Paměť telefonů | Od 1. 2. 2027 musí i aktualizace umět 16KB stránky paměti. | Knihovny v šabloně Godotu 4.8 jsou na to zarovnané (změřeno). Hotový soubor ještě ověřit. |

## Co ověřené není

- Jestli jde interní test spustit dřív, než Google ověří totožnost. Proto ji ověřit hned na začátku.
- Kdy přesně se u úplně nové hry ukáže odkaz pro testery. Nápověda říká, že až když je „publikovaná“.
- Jestli se do testu přihlásí dětský účet spravovaný rodičem. Jistější je účet rodiče v tom telefonu.

## Zdroje

Google: [stupně testu](https://support.google.com/googleplay/android-developer/answer/9845334?hl=en) ·
[12 lidí a 14 dní](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en) ·
[založení účtu](https://support.google.com/googleplay/android-developer/answer/6112435?hl=en) ·
[osobní nebo firemní účet](https://support.google.com/googleplay/android-developer/answer/13634885?hl=en) ·
[ověření totožnosti](https://support.google.com/googleplay/android-developer/answer/10841920?hl=en) ·
[ověření telefonu](https://support.google.com/googleplay/android-developer/answer/14316361?hl=en) ·
[co je veřejné](https://support.google.com/googleplay/android-developer/answer/13628312?hl=en) ·
[založení aplikace](https://support.google.com/googleplay/android-developer/answer/9859152?hl=en) ·
[podpis](https://support.google.com/googleplay/android-developer/answer/9842756?hl=en) ·
[verze Androidu](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en) ·
[velikost](https://support.google.com/googleplay/android-developer/answer/9859372?hl=en) ·
[kvalita a obsah](https://support.google.com/googleplay/android-developer/answer/9898783?hl=en) ·
[popis hry](https://support.google.com/googleplay/android-developer/answer/9898842?hl=en) ·
[hry pro děti](https://support.google.com/googleplay/android-developer/answer/9893335?hl=en) ·
[cílový věk](https://support.google.com/googleplay/android-developer/answer/9867159?hl=en) ·
[věkové hodnocení](https://support.google.com/googleplay/android-developer/answer/9859655?hl=en) ·
[data](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en) ·
[obrázky](https://support.google.com/googleplay/android-developer/answer/9866151?hl=en) ·
[předběžný přístup](https://support.google.com/googleplay/answer/7003180?hl=en)

Technika: [16KB paměť](https://developer.android.com/guide/practices/page-sizes) ·
[Godot a Android](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html) ·
[Godot a Gradle](https://docs.godotengine.org/en/stable/tutorials/export/android_gradle_build.html)
