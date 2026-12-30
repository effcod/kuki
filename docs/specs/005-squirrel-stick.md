# 005 Dřívko pro veverku a tajný pařez

Stav: **schváleno zadavatelem** (2026-12-29, varianta B), čeká na vyzkoušení. Navazuje na [004](004-second-tuning.md).
Nahrazuje přistrkování pařezu pod dutinu ze zadání [001](001-proof-of-concept.md) a srp pod kamenem ze [004](004-second-tuning.md).

## Jak se to má chovat

| Když | Pak |
|---|---|
| veverce s plným korýtkem spadne první oříšek | má nad hlavou ikonu dřívka, dokud ho nedostane |
| kuřátko zaťuká na zavřený pařez | ozve se duté „duc duc“ a kuřátko zpozorní, nic jiného se nestane |
| kuřátko odvalí střední kámen | leží pod ním dřívko, jeho konec byl vidět už předtím |
| kuřátko je u dřívka | vezme ho do zobáčku; s dřívkem může chodit, skákat i spát |
| kuřátko s dřívkem nabere vodu | dřívko odloží na břeh a může se pro něj vrátit |
| kuřátko donese dřívko ke stromu a veverka ho chce | položí ho; veverka seskočí, vezme ho a vyskočí zpátky |
| veverka je zpátky na stromě | před dutinou je prkénko a další oříšek zůstane uvnitř |
| první oříšek zůstal uvnitř a kuřátko je nablízku | veverka doběhne k pařezu a zaťuká, víko odskočí a vysypou se oříšky |
| pařez je otevřený | kuřátko si z něj vytáhne srp |
| kuřátko má srp | veverka jednou za den ukáže na konec cesty k vysoké trávě, tam se to třpytí |
| kuřátko za chůze vejde do spadlého oříšku | oříšek se odkutálí kousek dál a zůstane ležet, jinak se nic nestane (H317, H318) |
| den skončí uprostřed veverčiny cesty | ráno je na stromě a cestu si zopakuje, nic se neztratí |
| korýtko je plné nebo se kámen s dřívkem odvalil | hra se hned uloží (H385) |
| hráč má uloženou starší hru | pokračuje; kdo už měl srp, ten mu zůstane |

## Co tu ještě není

Sekání vysoké trávy a přechod do dalšího levelu, viz [backlog.md](../backlog.md).

## Hotovo je, když

- všechny řádky první tabulky mají test a `./verify.sh` je zelený
- zadavatel hru vyzkouší a schválí
