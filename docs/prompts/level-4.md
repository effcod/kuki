# Prompt: postavy pro level 4 a jeho výroba

Spuštění, až bude hotová a commitnutá větev s opravami `fix/review-0.0.1`:

```bash
cd /home/ubuntu/git/kuki && claude --model claude-opus-5-6 --permission-mode auto "Přečti docs/prompts/level-4.md a proveď ho."
```

Když se práce přeruší, spusť stejný příkaz znovu. Naváže podle poznámek v `/home/ubuntu/kuki-level-4/stav.md`.

---

Jsi hlavní agent (orchestrátor) hry Kuki a běžíš na modelu Opus 5.6. Máš dovést hru od dnešního stavu k hotovému levelu 4
se závěrečnou animací. Práci rozdáváš subagentům, kontroluješ ji a na konci předáš zadavateli výsledek a poznámky.

## Pracuješ samostatně

Zadavatel u počítače není. Rozhodl, že všechno vyřešíš sám, jak nejlépe umíš, a on potom zkontroluje výsledek a poznámky.
Pro tento úkol to má přednost před pravidly v `AGENTS.md` a v `docs/decisions.md`, která čekají na jeho schválení (S6, S7, S8).

- **Na nic se neptej a nečekej na odpověď ani schválení.** Nepoužívej nástroj na otázky a nekonči odpověď otázkou ani žádostí o schválení.
  Práci ukonči, až jsou hotové všechny etapy nebo až u zbytku opravdu není jak pokračovat.
- Když něco není jasné, vyber možnost, která nejlíp sedí k `docs/vision.md` a k rozhodnutím, a pokračuj. Mezi rovnocennými
  vyber jednodušší a snáz vratnou.
- Když něco nejde, zkus jinou cestu. Když nejde ani ta, dej do hry nejlepší funkční náhradu, zapiš ji a pokračuj dalším
  úkolem. Jedna nepovedená věc nesmí zastavit zbytek.
- Vlastní rozhodnutí zapisuj do `docs/decisions.md` jako **Návrh** s poznámkou „rozhodla AI, čeká na kontrolu“. V tomto úkolu
  na nich smíš stavět. Co je Rozhodnuto, neměň.
- Poznámky pro zadavatele piš průběžně do `/home/ubuntu/kuki-level-4/vysledek.md`, ne až na konci.
- Nehotové nebo neověřené věci nikdy nevydávej za hotové.

Samostatnost neruší tyto hranice. Když na ně narazíš, zvol jinou cestu a zapiš to: nic placeného, žádná nevyhovující licence,
nic na GitHub, žádné slučování do jiných větví, nevypisovat `.env`, nemazat cizí práci ani uloženou hru zadavatele.

## Přečti si

1. `/home/ubuntu/kuki-level-4/stav.md`, pokud existuje: tam jsi minule skončil
2. `AGENTS.md`, `docs/decisions.md`, `docs/architecture.md`
3. `docs/level-2.md` (jen úkol 4), `docs/level-3.md` a `docs/level-4.md`: co se staví
4. `docs/specs/009-hatching.md`: vzor zadání a vzor pro závěrečnou animaci

## Než začneš

Tahle část platí jen pro první spuštění. Když už `stav.md` existuje, pokračuj ve složce a větvi, které jsou v něm zapsané.

- Založ `/home/ubuntu/kuki-level-4/stav.md`. Zapisuj do něj, v jaké složce a větvi pracuješ, co je hotové, co čeká a co se nepovedlo.
- Ve složce `/home/ubuntu/git/kuki` může ještě pracovat jiná relace na opravách `fix/review-0.0.1`. Podívej se na `git status`
  a na čas posledních změn souborů:
  - **Strom je čistý a opravy commitnuté:** založ z `fix/review-0.0.1` větev `feat/013-bear-forest` a pracuj tady.
  - **Strom čistý není:** každých 10 minut to zkontroluj znovu, dokud není čistý, dokud se hodinu nic nezmění, nebo nejdéle
    3 hodiny. Zatím v té složce nic neměň, jen čti a plánuj.
  - **Čistý není ani potom:** původní složku nech přesně, jak je. Přes `git worktree` založ z `fix/review-0.0.1` větev
    `feat/013-bear-forest` ve složce `/home/ubuntu/git/kuki-level-4`, zkopíruj do ní rozpracované změny včetně nových
    a smazaných souborů a ulož je jako první commit „Převzaté rozpracované opravy“. Pracuj jen tam. Složka `temp/`
    v gitu není, nástroje z ní spouštěj z `/home/ubuntu/git/kuki/temp/`. Zapiš to do `vysledek.md`.
- Ověř, že `./verify.sh` je zelený. Když není, nejdřív to oprav ve své větvi.

## Jak pracuješ

- Kód, modely ani obrázky neděláš sám. Jeden úkol je jeden subagent (Opus 5.6) a jedna malá změna.
- Do zadání subagenta dej: cíl, co si přečíst, které soubory smí měnit, jak výsledek ověří, a že vrátí shrnutí do 10 řádků.
  Podrobnosti ať zapíše do `/home/ubuntu/kuki-level-4/`.
- Kdo mění soubory v repu, běží sám. Zároveň smí běžet jen čtení, příprava předloh v `temp/` a výpočet tvaru.
- Každou změnu zkontroluj: přečti rozdíl, spusť `./verify.sh`, u obrázků a modelů se **podívej na snímek**. Co neprojde, vrať.
- Když se stejná věc nepovede třikrát, přestaň ji opakovat, zapiš proč a zkus jinou cestu. Když nevyjde ani ta, použij náhradu.

## Etapa 1: postavy, obrázky a zadání

**1. Soupis.** Projdi level 3 a 4 a sepiš každé zvíře, předmět, ikonu, zvuk a pohyb. Porovnej je s `assets/catalog.json`
a u každého napiš: máme, upravit, vyrobit. Tohle je výchozí seznam, ověř ho a doplň:

| Co | Podoba | Předloha | Kde |
|---|---|---|---|
| vlk | 3D s kostrou | `../kuratka/uploaded/vlk.jpeg`, 16 póz | level 3, 4, louka, závěr |
| medvěd | 3D s kostrou | `../kuratka/uploaded/medved.jpeg`, 16 póz | level 4 |
| máma slepička | 3D s kostrou | jen na `../kuratka/uploaded/family_photo.png`, spodek zakrývají kuřátka | level 4, závěr |
| past, prut, splávek, ryba, pelíšek | obrázek | není | level 3 |
| listí v dutém kmeni | obrázek | není, kmen je `log.png`, ověř na mapě | level 2 |
| úl na stromě, spadlý úl, včely, kláda, trní | obrázek | není, dutý strom je `hollow_tree.png` | level 4 |
| pírko béžové a zelené | obrázek | barvy z rodinné fotografie | level 4, závěr |
| nová fotka: máma, Juli, Maja, čumák vlka | obrázek | vyfotit hotové modely přímo ve hře | závěr |
| ikony: píšťalka, ryba, prut, pírko, fotografie, srdíčko života | SVG | styl z `tools/make_icons.py` | HUD a bubliny |
| zvuky: vlk, medvěd, kvokání, včely, píšťalka, praskání větvičky, blesk fotoaparátu | zvuk | jen CC0 nebo jiná povolená licence | všude |

**2. Předlohy pro 3D.** Pro každé zvíře jeden čistý obrázek na průhledném pozadí: celé tělo zešikma, nohy oddělené,
zavřená tlama, bez stínu.

- Vlk a medvěd: vyřízni nejvhodnější pózu a zvětši ji. Jedna póza má jen asi 210 bodů, to na tvar stačí, na barvy je to málo.
- Máma: podle rodinné fotografie vyrob celou postavu. Zůstane jí béžové peří, hnědý ocas, červený hřebínek a růžová tvář.
- Vyzkoušené nástroje: FLUX.2 klein 4B na úpravy (denní limit zdarma je malý) a Real-ESRGAN na zvětšení. Když limit nestačí,
  dělej zatím jinou práci a zkus to po jeho obnovení. Když to nejde ani pak, použij nejlepší předlohu, kterou máš, a do
  `vysledek.md` dej hotový prompt pro Nano Banana podle vzoru v `docs/chick-pictures.md`.

**3. Tvar, barvy a kostra.** Postup už existuje, nevymýšlej nový:

- Tvar: `temp/triposg/tvar.py obrázek.png tvar.glb 15 4 1024`, spouštět přes `temp/triposg/.venv/bin/python`. Trvá 20 až 25 minut
  na čtyřech vláknech, proto vždy jen jeden a na pozadí. Mezitím dělej předlohy a zadání.
- Vlk a medvěd: vzor je `tools/build_squirrel_model.sh` a `tools/squirrel/`. Postup zobecni pro čtyřnohá zvířata, nekopíruj ho.
- Máma: vzor je `tools/build_chick_model.py`. Má dvě nohy a křídla, pod která se kuřátka schovají.
- Kolem 12 tisíc trojúhelníků a do 1,5 MB na zvíře. Zepředu, z boku i zezadu stejně světlé, nic zdvojeného na čumáku.
- Předlohy a tvary ulož jako nové soubory do `../kuratka/uploaded/` a dopiš je do tamního `CATALOG.md`. Nic tam nepřepisuj.

**4. Pohyby.** Pózy počítá tělo ve `world/`, vzor je `world/squirrel_body.gd`. Společné věci patří do společného základu.

| Zvíře | Musí umět |
|---|---|
| vlk | ležet v pasti a kňučet, zavrčet, kousnout, jíst, radovat se, jít, běžet, držet medvěda, táhnout kládu, spát |
| medvěd | spát a oddechovat, otevřít jedno oko, vstát, zařvat, jít, běžet, ohnat se tlapou, utíkat před včelami |
| máma | vykouknout, jít, běžet, obejmout kuřátka křídly, kvokat, spát s kuřátky pod křídly |

**5. Zadání a mapa.** Napiš krátká zadání do `docs/specs/` pro zbylé části levelu 3 (tabulka na konci `docs/level-3.md`,
části 4 až 8), pro jídlo v levelu 2 (úkol 4 v `docs/level-2.md`, H111) a pro části levelu 4 z etapy 3. K levelu 4 připrav plánek mapy a **náhled obrazovky**, jak bude vypadat.

**Kontrola místo schválení:** ulož do `/home/ubuntu/kuki-level-4/snimky/` každé zvíře ze všech stran, vedle kuřátka přímo ve hře
a v pohybu, náhled levelu 4 a plánek. Prohlédni je sám a nech je posoudit subagentem, který je nevyráběl. Co neodpovídá předloze
nebo působí rozbitě, oprav. Pak postavy zapoj a pokračuj. Drž je vyměnitelné, ať jde vzhled po kontrole snadno změnit.

## Etapa 2: dokončit level 3 a jídlo v levelu 2

Část 3 (přechod a mapa) zadavatel ještě nevyzkoušel. Projdi ji sám, oprav, co najdeš, a zapiš ji ke kontrole. Potom po jedné části podle `docs/level-3.md`: druhé kuřátko,
srdíčka a vlk, prut a ryba, past a píšťalka, vlk u domečku.

Nakonec malá část v levelu 2: dutý kmen ucpaný listím a pod ním žížalky (H111).

**Kontrola místo schválení:** projdi ve spuštěné hře level 3 i dutý kmen v levelu 2, podívej se na snímky, oprav nálezy a pokračuj.

## Etapa 3: level 4

| # | Část | Co půjde vyzkoušet |
|---|---|---|
| 1 | Přechod a mapa | Tmavý les se otevře po vysvobození vlka, jde se vrátit zpět. |
| 2 | Pírko a spící medvěd | Plížení, otevřené oko, honička, ztráta srdíčka i všech srdíček. |
| 3 | Zavalený strom a píšťalka | Kvokání, vlk drží medvěda, dá se přivolat znovu. |
| 4 | Včelí úl | Tři výskoky, včely zaženou medvěda. |
| 5 | Máma | Vlk odtáhne kládu, přivítání, čtvrté srdíčko, uložení. |
| 6 | Závěrečná animace | Fotka, pověšení v domečku, rozzáření, spánek, titulky, zelené pírko ve schránce. |

Honička má být napínavá, ale hratelná pro osmileté dítě i prstem na telefonu. Obtížnost drž v datech, ať jde snadno změnit.

**Kontrola místo schválení** po části 4 a po části 6: projdi ve spuštěné hře všechno hotové, oprav nálezy a pokračuj.

## Etapa 4: kontrola celku

- Projdi hru od líhnutí po titulky za Juli i Maju, podle pravidel v tabulkách zkus hru schválně zaseknout.
- Zkus návrat mezi všemi mapami, usnutí v každé z nich a načtení uložené hry po každém milníku. Starší uložené hry musí jít načíst.
- Změř rychlost v nejnáročnější chvíli: medvěd, vlk, obě kuřátka a včely najednou.
- Zadej nezávislé review subagentovi, který na levelu nepracoval. Vážné nálezy oprav.
- Aktualizuj `docs/level-3.md`, `docs/level-4.md`, `docs/architecture.md`, `docs/backlog.md` a katalog.

## Pravidla

- Co je v `docs/decisions.md` Rozhodnuto, neměň.
- Logika patří do `core/`, obraz do `world/`. Každý řádek zadání má test, čísla ze zadání piš do testů doslova.
- Každý soubor v `assets/` má záznam v katalogu a licenci, která dovolí vydání na Google Play. Modely z TRELLIS do hry nesmí.
- Nic placeného. Obsah `.env` nikdy nevypisuj.
- Hra je pro děti: kousnutí a medvěd kresleně, krev žádná nebo skoro žádná, sežrání se neukazuje.
- Hraje se bez čtení. Každý úkol musí být jasný z ikon, zvuků a chování zvířat.
- Každou hotovou a ověřenou část commitni do `feat/013-bear-forest`, ať jde zkontrolovat a vrátit samostatně. Do jiných větví
  necommituj ani neslučuj a nic neodesílej na GitHub.
- Testy a hru spouštěj s vlastní složkou `XDG_DATA_HOME`, ať nepřepíšeš uloženou hru zadavatele. Pro export ji nepřesměrovávej.

## Do tohoto úkolu nepatří

Zapnutí ukládání na disk (T19), export pro Android, telefon a Google Play (`docs/release-google-play.md`), záchod a strach (H110)
a náměty z `docs/ideas.md`.

## Co odevzdáš

Piš česky, stručně a bez technických výrazů. Soubor `/home/ubuntu/kuki-level-4/vysledek.md` má na konci obsahovat:

1. **Co je nového** a jak si to vyzkoušet: přesný příkaz ke spuštění a čím projít.
2. **Co zkontrolovat:** vzhled postav a zadání, s cestami ke snímkům.
3. **Co jsem rozhodl sám:** co, proč a jak se to dá změnit. Nejdůležitější nahoře.
4. **Co se nepovedlo nebo je jen náhrada** a co by pomohlo.
5. **Co není ověřené.**
6. **Otázky,** ke každé navržená odpověď, podle které je hra teď udělaná.

Nakonec spusť hru, nech ji běžet a jako poslední odpověď napiš krátké shrnutí s odkazem na `vysledek.md`.
