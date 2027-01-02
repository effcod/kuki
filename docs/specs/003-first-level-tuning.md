# 003 Ladění první úrovně

Stav: **zadáno zadavatelem** (připomínky 2026-12-29), čeká na vyzkoušení. Další připomínky jsou v [004](004-second-tuning.md).
Navazuje na [002](002-first-impressions.md).

## Jak se to má chovat

| Když | Pak |
|---|---|
| kuřátko chodí, skáče, létá, hrabe nebo strká stupínek | ubývá mu energie, při větší námaze rychleji; když stojí, neubývá |
| energie klesne pod 50 % | nad hlavou se na 5 vteřin ukáže bublina s žížalkou |
| energie klesne pod 30 % | bublina s žížalkou 5 vteřin bliká, každou vteřinu se ukáže a zmizí |
| energie klesne pod 10 % | kuřátko píská a žížalka zůstane, dokud se nenají nebo neusne |
| energie dojde na 0 % | kuřátko chodí pomaleji ([060](060-energy-and-hunger.md)) a usne, jen když je noc ([061](061-night-without-sleep.md)) |
| korýtko je plné | veverka seskočí, napije se ([078](078-squirrel-drinks.md)) a vrátí se na strom; za pár dní je korýtko prázdné ([075](075-squirrel-water.md)) |
| začne nový den | veverka se přijde napít znovu, jakmile je kuřátko poblízku, nejpozději kolem poledne |
| veverce padají oříšky | každý se zakutálí jinam před strom, ne do korýtka ani na místo pro stupínek |

## Hodnoty k doladění

| Co | Teď |
|---|---|
| plná energie vydrží | asi 214 vteřin nepřetržité chůze, v těžší hře 178 (den má 360 vteřin), viz [046](046-long-day-and-finger.md); od 0.3.0 platí [060](060-energy-and-hunger.md) a [061](061-night-without-sleep.md) |
| skok / let / hrabání | 1 % / 3 % / 2 % |
| strkání stupínku | 2,5× víc než chůze |
| žížalka | +33 %, viz [004](004-second-tuning.md) |

## Hotovo je, když

- všechny řádky první tabulky mají test a `./verify.sh` je zelený
- zadavatel hru vyzkouší a schválí
