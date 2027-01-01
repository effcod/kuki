# 065 Bílá pírka

Stav: **zadáno zadavatelem** pro 0.3.0 (H605), podrobnosti navrhla AI a čekají na kontrolu (H688, H689, T115). Od 0.3.1 je pírko jen jedno:
kde leží, jak se sbírá a co je s uloženými hrami, říká [071](071-one-white-feather.md). Tady zůstává, co s ním kuřátko umí.

| Když | Pak |
|---|---|
| kuřátko pírko sebere | zaraduje se, zacinká to, pírko přiletí do řádky nahoře, hra se uloží a mávnout jde hned ([064](064-wing-flap.md)) |
| má pírko | vedle energie (nebo srdíček) je řádka: co pírko, to mávnutí |
| mávne | pírko v řádce zešedne, po přistání se zase rozsvítí |
| s pírkem letí a ještě nikdy nemávlo | tlačítko s křídly pulzuje, dokud hráč poprvé nemávne |
| letí a všechna mávnutí už má za sebou | tlačítko do přistání zešedne a marný stisk ho nerozsvítí |
| nemá žádné | tlačítko je za letu jako dřív, řádka není vidět |
| přijde o všechna srdíčka, hra se vypne, začne nový den | pírko mu zůstane a na mapě už není |
| hráč začne znovu nebo vede druhé kuřátko | má svoje vlastní, na začátku žádné |

Pravidla jsou v `core/white_feather.gd`, obraz ve `world/white_feather_view.gd` a řádka v `ui/feather_row.gd`.

## Co se nedělá

- Mámino pírko na trní ani zelené pírko ve schránce se nemění a do řádky nepatří.
- Příběh žádné bílé pírko nepotřebuje a rada k němu neposílá.
