# Pokyny pro AI agenty

Kuki je hra o kuřátku, které hledá svou rodinu. Zadává ji a testuje člověk, vše ostatní dělá AI.

Než začneš pracovat, přečti si:

1. [docs/decisions.md](docs/decisions.md): co je rozhodnuto, navrženo a otevřeno
2. [docs/vision.md](docs/vision.md): jaká má hra být
3. [docs/roadmap.md](docs/roadmap.md): plán verzí a co která ověřuje
4. [docs/architecture.md](docs/architecture.md): jak je hra postavená
5. zadání funkce, na které pracuješ, v [docs/specs/](docs/specs/)

## Pravidla

- Na nic se stavem **Rozhodnuto** se znovu neptej. Změnit to může jen zadavatel.
- **Návrh** není rozhodnutí. Dokud ho zadavatel nepotvrdí, nic na něm nestav.
- Nové rozhodnutí zapiš hned, ve stejném kroku, ve kterém padlo.
- Se zadavatelem mluv česky, srozumitelně a bez technických detailů, o které si neřekl.
- Otázky dávej po malých sadách a ke každé navrhni odpověď.
- S větvemi a commity pracuj podle potřeby, ale ne přímo v `master`. Do `master` se slučuje jen přes squash merge a dělá to vždy jen orchestrátor (hlavní relace), nikdy subagent.
- Po dokončení změny spusť kontroly a potom hru, aby ji zadavatel mohl vyzkoušet.
- Dokud je verze 0.x, staré uložené hry se nepřevádějí a nezkoušejí. Když je nová verze neumí přečíst správně, zvyš `SaveData.VERSION` a stará hra se smaže. Od 1.0.0 se zachovávají (H781).
- Pokusy patří do `temp/`. Do hry se z něj nic nekopíruje, zjištěná fakta zapiš do rozhodnutí.
- Než do hry přidáš cizí soubor nebo nástroj, ověř licenci. Musí dovolit vydání na Google Play.
- Tajné údaje jsou v `.env`. Nikdy je nevypisuj, neposílej do chatu ani nedávej do příkazů, logů a gitu.
