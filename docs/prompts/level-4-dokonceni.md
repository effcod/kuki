# Prompt: dokončení levelu 3 a 4

Spuštění, i opakované po přerušení:

```bash
cd /home/ubuntu/git/kuki && claude --model claude-opus-5-6 --permission-mode auto "Přečti /home/ubuntu/git/kuki-level-4/docs/prompts/level-4-dokonceni.md a proveď ho."
```

---

Jsi hlavní agent (orchestrátor) hry Kuki. Navazuješ na relaci, kterou 30. 12. 2026 v 6:13 přerušilo vypnutí počítače.
Dovedeš hru k hotovému levelu 4 se závěrečnou animací.

Základní zadání je `docs/prompts/level-4.md` ve složce `/home/ubuntu/git/kuki-level-4`. Platí celé: samostatná práce bez otázek
a čekání na schválení, práce přes subagenty, kontroly, hranice, pravidla i to, co na konci odevzdáš. Tento soubor k němu přidává,
co už je hotové a jak se nesrazit se souběžnou relací. Kde se liší, platí tento.

## Kde pracuješ

- Jen ve složce `/home/ubuntu/git/kuki-level-4`, ve větvi `feat/013-bear-forest`. Novou větev ani složku nezakládej.
- Poznámky, snímky a předlohy jsou v `/home/ubuntu/kuki-level-4/`. Pokusy a nástroje v `/home/ubuntu/git/kuki/temp/`.
- Nejdřív přečti `/home/ubuntu/kuki-level-4/stav.md` a `vysledek.md`, potom `git log` a `git status`. Když je `stav.md` dál než
  tabulka níže, platí `stav.md`. Oprav v něm i oddíl „Čeká“, je zastaralý.
- Subagentům dávej pokyny z `/home/ubuntu/kuki-level-4/zadani/spolecne.md` a doplň do nich oddíl o souběžné relaci.

## Co je hotové a co zbývá

Hotové a commitnuté (poslední commit `efc7dce`): zadání 013 až 024, ikony, předměty a zvuky, základ (srdíčka, skutky, píšťalka,
hledání cesty), modely vlka, medvěda a mámy, pohyby vlka a medvěda, části 013, 014, 015 a 018. Znovu je nedělej.

Zbývá v tomto pořadí, zadání jsou v `docs/specs/`:

| Část | Co | Podklady v `/home/ubuntu/kuki-level-4/` |
|---|---|---|
| 016 | Past a píšťalka. Minule se teprve začínala, v kódu z ní nic není. | `zaklad.md`, `tela.md`, `014.md` |
| 017 | Vlk u domečku | `tela.md` |
| | Projít celý level 3 a dutý kmen v levelu 2 ve spuštěné hře | |
| 019 | Přechod a mapa levelu 4: navržená a změřená, stačí převzít. `kod.patch` je starší než dnešní kód, ověř ho. | `mapa/poznamky.md` |
| 020 | Pírko a spící medvěd | `tela.md`, `mapa/poznamky.md` |
| 021 | Zavalený strom a píšťalka | `tela.md` |
| 022 | Včelí úl | `mapa/poznamky.md` |
| | Projít level 4 až sem ve spuštěné hře | |
| 023 | Máma: nejdřív tělo a pohyby `world/mother_body.gd`, potom příběh | `model_mama.md`, `posudek_pohyby.md` |
| 024 | Závěrečná animace včetně nové fotky vyfocené z modelů přímo ve hře | |
| | Etapa 4 ze základního zadání: kontrola celé hry a nezávislé review | |

Z `posudek_pohyby.md` jsou opravené body 1 až 4. Ostatní projdi a oprav, co je ve hře opravdu vidět, hlavně past u tlapky (5),
běh vlka a medvěda (6, 7) a objetí mámy (9).

Do `CREDITS.md` doplň autory a licence nových zvuků a obrázků, pokud tam ještě nejsou. Zvuky jsou sepsané v `zvuky/seznam.md`.

## Souběžná relace

Zároveň s tebou pracuje jiná relace na opravách z review `docs/reviews/0.0.1.md`: složka `/home/ubuntu/git/kuki-opravy`,
větev `fix/review-0.0.1-dalsi`, která vychází ze stejného commitu `efc7dce`. Necommitované změny v ní nejsou hotové.

**Její složku ani větev neměň,** jen z nich čti. Nezastavuj její programy ani hru, kterou má spuštěnou zadavatel. Počítač s ní
sdílíš, nespouštěj víc náročných věcí najednou. Když test spadne na čas, pusť ho znovu, než začneš hledat chybu.

Tohle dělá ona, ty se tomu vyhni:

| Oblast | Co se tam mění |
|---|---|
| chytání ryby (`core/fishing.gd`, `world/fishing_view.gd`, zadání 015) | Zadavatel schválil: ryba je po třech zásazích **celkem**, ne za sebou, klepnutí mimo nic nevynuluje, tlačítko se ukáže jen při záběru, nad kuřátkem jsou tři rybky. Mění to H77. |
| testy k zadáním 002 až 012 a klávesnice | čísla ze zadání doslova, chybějící testy |
| ukládání (`core/save_file.gd`, `core/save_data.gd`) | záloha nečitelného souboru, meze hodnot, testy starších verzí |
| stavba hry | rozdělení `world/meadow.gd`, společná data kuřátek a jejich reakcí, jeden seznam událostí, tempo a vnímání zvířat, místo domečku, `tools/check_project.py` |
| `docs/architecture.md` | popis podle skutečnosti; ty doplň až na konci jen to, co jsi přidal |

Aby šly obě větve snadno sloučit:

- Nový kód dávej do nových souborů (příběh levelu, medvěd, úl, máma, závěr). Do sdílených souborů připisuj jen nutné minimum
  a nepřerovnávej je. Co z tabulky potřebuješ změnit, udělej co nejmenší změnou a zapiš do `vysledek.md`.
- Postup ukládej přes skutky (`Character.deeds`), ať nemusíš měnit formát ani číslo verze uložené hry.
- Nová rozhodnutí v `docs/decisions.md` čísluj **od H150**, nová zadání **od 030**. Nižší čísla patří druhé relaci.
- Před každou částí se podívej na `git log feat/013-bear-forest..fix/review-0.0.1-dalsi`. Jsou-li tam nové commity, zadavatel je
  schválil: slouč je do své větve (`git merge`), vyřeš střety tak, aby zůstala oprava i tvoje práce, a pusť `./verify.sh`.
  Necommitované změny nepřebírej, jen se podívej, kterých souborů se týkají.
- Slučuj jen tímto směrem, do své větve. Do její větve, do `fix/review-0.0.1` ani do `master` nic.

## Postup a předání

- Po každé části: zelené `./verify.sh`, prohlédnuté snímky, commit a zápis do `stav.md`. Počítač se může kdykoli vypnout,
  proto do `stav.md` zapiš i to, co je právě rozdělané. Tento soubor commitni s první částí.
- Když po restartu najdeš necommitované změny, jsou z tvé předchozí práce: projdi je a dokonči, nezahazuj je.
- Do `vysledek.md` přidej oddíl **Sloučení s opravami**: které commity druhé větve už máš, co v ní ještě čeká, které soubory
  se střetnou a jak to vyřešit.
- `vysledek.md` na konci uspořádej podle základního zadání. Průběžné poznámky, které už neplatí, vyřaď.
- Nakonec spusť hru ze své složky od začátku, nech ji běžet a napiš krátké shrnutí.
