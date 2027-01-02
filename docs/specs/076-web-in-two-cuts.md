# 076 Pavučina na dvě říznutí

Stav: **zadáno zadavatelem** pro 0.3.2 (H756), podrobnosti navrhla AI (H757). Mění počet říznutí ze zadání [007](007-mouse-in-the-web.md), ostatní tam platí dál.

Účel: řezání je kratší a po každém říznutí je vidět, že ubylo.

| Když | Pak |
|---|---|
| kuřátko řízne poprvé | jedna polovina pavučiny se sveze k zemi a zmizí, druhá drží celá, po řezu visí volná vlákna |
| zbyla jen půlka | myška se zhoupne k ní a visí dál, řezat jde z kterékoli strany |
| kuřátko řízne podruhé | myška je volná a srp kuřátku zůstane |
| začne se jiná hra | první může padnout druhá strana |
| hra se uloží a načte, nebo level začne znovu | první padá pořád stejná strana |
| pavouk pavučinu opraví | je zase celá, jako dřív |

## Čísla

| Co | Kolik |
|---|---|
| říznutí | 2 (`Tuning.WEB_CUTS`, 1 až 10) |
| půlka je vidět | od prostředního říznutí: ze 2 po prvním, ze 3 po druhém, ze 4 po druhém; při jednom nikdy |

## Co se nedělá

- Jiná síla řezu, řezání z určité strany, nové pole v uložené hře.
