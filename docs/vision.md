# Vize hry

Jen to, co řekl zadavatel (naposledy 2026-12-29). Návrhy a otevřené otázky jsou v [decisions.md](decisions.md).

## Hra v jedné větě

Osamělé kuřátko se vydá do světa najít svou rodinu, kterou zná jen z fotografie v domečku.

## Pro koho

Děti 8–14 let, spíš do 12. Hra se dá hrát bez čtení: používá ikony (otazník, vykřičník), zvuky a krátké hlasy.
Vykřičník upozorní, že máme něco sledovat. Zvuk může zaznít, když kolem něčeho projdeme.

## Příběh

1. Hráč si vybere kuřátko a to se vylíhne z vajíčka (animace).
2. Rozhlíží se. Je v domečku samo, neví, kde je, pláče a usne.
3. Druhý den se probudí a jde prozkoumávat okolí. Tady začíná hrát hráč.
4. Cestou potkává hodná i zlá zvířátka a pomáhá jim.
5. Najde druhé kuřátko.
6. Cíl celé hry: najít všechny členy rodiny z fotografie.

## Verze

Od 2026-12-30 platí nové rozdělení (H105 až H111): verze 1.0 obsahuje levely 1 až 4 včetně vlka, medvěda a nalezení mámy.
Záchod a strach z dálky přijdou až ve verzi 2.0. Tabulka je původní představa.

| Verze | Obsah |
|---|---|
| 1 | líhnutí, domeček a louka kolem něj, veverka, žížalky, voda, záchod, střídání dne a noci |
| 2 nebo 3 | nalezení druhého kuřátka, přepínání mezi nimi podle úkolu |
| 3 | vlk s nohou v pasti; když mu kuřátko pomůže, stane se spojencem |
| 4 | medvěd; kuřátka bojují spolu a zachráněný vlk je ochrání |
| někdy později | batůžek na svačinku a pár nalezených věcí |

## Verze 1 podrobně

- **Veverka** na stromě nosí oříšky do dutiny, ale padají jí dolů. Červené kuřátko vymyslí stupínek
  nebo zábranu, duhové ji vykouzlí. Veverka je šťastná a hledá další oříšky.
- **Veverka radí celou hru:** když si hráč neví rady, ukáže cestu nebo hodí oříšek tam, kde je něco zajímavého.
- **Žížalky** kuřátko vyhrabe jen v kypré půdě. Na kamenech ani na cestě nejsou.
  Výjimkou je duhová žížalka, ta bývá pod kamenem, který jde odvalit ([031](specs/031-rainbow-worm.md)).
- **Voda:** kuřátko si ji musí najít.
- **Začátek:** kuřátko je slabé, chodí pomalu, nelétá a skáče jen trochu. To vše se postupně zlepšuje.
- **Konec:** šťastná veverka poradí cestu ven. Teprve potom kuřátko napadne vyšlapat si cestičku vysokou trávou.

## Kuřátka

Červené je chytré a přemýšlivé, duhové umí kouzlit. Obě se vyvíjejí a postupně zlepšují.

| Vlastnost | Kdo | Co dělá |
|---|---|---|
| Energie | obě | je vidět na ukazateli; trochu ji dobije jídlo, hlavně spánek |
| Zdraví | obě | ve verzi 1 není; dostane smysl až s vlkem a medvědem |
| Odvaha | obě | když chybí, kuřátko se daleko od domečku bojí a jde pomalu; ještě dál uteče domů a schová se |
| Síla a rychlost | obě | trénuje se kvůli delšímu létání, přeletu do jiné části mapy a útěku před medvědem |
| Chytrost | červené | vymýšlí řešení |
| Kouzlení | duhové | vykouzlí řešení |

## Potřeby a nálada

- **Noc:** po setmění je kuřátko unavené. Když nedojde domů, usne, kde je, a ráno má jen polovinu energie.
- **Záchod:** když ho hráč zanedbá, kuřátko se rozzlobí a dojde si samo. Je mrzuté a neposlechne pokaždé.
- **Zlepšení nálady:** správné jídlo, pití, odpočinek a hlavně pohlazení.
- **Pohlazení** také zkrátí dobu, po kterou se vyděšené kuřátko schovává.

## Ukládání

Hra se ukládá sama: na začátku každého levelu, s každou důležitou věcí nebo krokem příběhu a po spánku.
Když kuřátko zemře, musí hráč vynaložit úsilí, aby se dostal zpátky.

## Zvířata

Každé má vlastní „mozek“, dost animací a správně reaguje. Postavy vnímají události kolem sebe:
kuřátko uvidí medvěda, začne se bát a nad hlavou se mu objeví ikona. Uslyší spadnout oříšek a ukáže tím směrem.

Když kuřátka nemají vlka jako spojence, medvěd je sežere. Trochu drsně, ale bez zbytečné krve.
Pokračuje se od posledního uloženého místa.

## Co se nesmí opakovat z kuratka

Ošklivá podlaha, divně ohraničený svět, málo animací, zvířata bez vlastní logiky, nedořešené překážky,
pozadí, hudba a efekty.

## Rozsah

Celá hra má několik hodin. Verze 1 se dá projít za 15 minut, když hráč ví, co má dělat.
Hra bude zdarma, pro Android na Google Play.
