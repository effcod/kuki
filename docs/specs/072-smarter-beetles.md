# 072 Chytřejší broučci

Stav: **zadáno zadavatelem** pro 0.3.1 (H741 a H742), čísla a provedení navrhla AI a čekají na kontrolu (H727 až H729, H743).
Účel: čím vzácnější brouček, tím víc práce dá ho chytit. Doplňuje [067](067-beetle.md), platí i jeho pravidla, kam brouček nesmí.

| Když | Pak |
|---|---|
| se kuřátko přiblíží na 2 / 2,3 / 2,8 / 3,2 m (chroust / zlatohlávek / tmavý / roháček) | brouček začne utíkat |
| utíká | vzácnější běží rychleji, kličkuje ostřeji a hledá, kde má volno, aby neskončil v koutě |
| je kuřátko do 1,7 m | zlatohlávek, tmavý a roháček uskočí stranou, ve skoku je dotyk nechytí, tlačítko ano |
| roháček uskočil | 1,3 s běží rychleji než kuřátko, potom se unaví a zpomalí; čím delší honička, tím déle |
| honička s tmavým trvá 18 s, s roháčkem 20 s | zamíří do trávy a zaleze: zmizí mezi světlejšími trsy, které se vlní, odletí kousky trávy a zašustí to |
| ho má kuřátko na dosah tlačítka, nebo ho tam mělo před méně než 0,6 s | zalézt nesmí, tlačítko ho chytí |
| zalezl | za 30 s vyběhne jiný, druh určí náhoda jako vždycky |
| ho kuřátko přestane honit | délka honičky zase ubývá |

Chroust se nemění, je pro nejmenší. Chroust a zlatohlávek se do trávy neschovají nikdy. Broučci jsou o trochu menší (0,52).

Naměřeno s botem, který běží pořád za broučkem (40 honiček na druh a mapu), průměr ze čtyř map:

| | chroust | zlatohlávek | tmavý | roháček |
|---|---|---|---|---|
| chycen v průměru za | 3,7 s | 6,5 s | 11,6 s | 12,7 s |
| chycen | vždy | vždy | asi 7 z 10 | asi polovina až 6 z 10 |

V medvědím lese je málo místa a chytá se tam snáz, ve vlčím lese nejhůř. Čísla jsou v `core/tuning.gd`.

Nedělá se: stopování zalezlého broučka, hledání v trávě, víc broučků najednou, jiné chování podle náročnosti.
