# 067 Brouček na cestě

Stav: **zadáno zadavatelem** pro 0.3.0 (H636 až H638), čísla a chování navrhla AI a čekají na kontrolu (H639 až H641, H695 až H699, T118 a T119).
Od 0.3.1 vzácnější broučci lépe uhýbají a dva nejvzácnější můžou utéct (H741 až H743): jak utíkají, jak rychle se dají chytit
a jak jsou velcí, říká [072](072-smarter-beetles.md).

Účel: po cestě občas běží něco, co jde honit a co zasytí. Honička je dobrovolná a nic se v ní neztrácí.

| Když | Pak |
|---|---|
| je den a nic se neděje | na cestě asi 7 m od kuřátka vyleze brouček, popobíhá a občas postojí |
| se kuřátko přiblíží | utíká, kličkuje a drží se u cesty |
| se ho kuřátko v běhu dotkne | sní ho |
| je u něj do 1,3 m a hráč zmáčkne hlavní tlačítko (ikona broučka) | sní ho; co nabízí místo samo, má přednost, jen kmen se žížalkou a hrabání v trávě ne |
| hráč na broučka ťukne | kuřátko běží za ním |
| kuřátko odejde na 16 m nebo na jinou mapu | objeví se jinde na cestě poblíž něj |
| se setmí, hra vede scénu nebo se vzbudil medvěd či pavouk | zmizí a aspoň 5 vteřin se nevrátí |
| ho kuřátko snědlo | další přijde za 75 vteřin, čas běží i v noci |

Druhy jsou čtyři: hnědý chroust (nejčastější a nejpomalejší, zasytí nejmíň), zelený zlatohlávek, tmavý brouk s modrým
leskem ve tvaru chrousta a modrý roháček (nejvzácnější a nejrychlejší, zasytí nejvíc). Čísla jsou v `core/tuning.gd`,
který druh vyleze, určí náhoda podle vah. Ikona na tlačítku i v bublině je pro všechny stejná. Rychlost broučka je díl
rychlosti kuřátka, i unaveného.

Kam nesmí: za okraj mapy, do vody, do překážek, do domečku, k přechodům na jinou mapu a tam, kde by kuřátko při honění
někdo zranil (7 m od ležícího medvěda, k hladovému vlkovi a ke spícímu pavoukovi). Objeví se jen tam, kam se k němu dá dojít.

Nedělá se: ukládání (po načtení hry vyleze nový), počítání snědených, honění druhým kuřátkem, beruška.

Nový druh = model `assets/animals/beetle_<druh>_model` z `tools/build_small_animals.sh`, jeho jméno v `Beetle.KINDS`
a soubory v `world/ahead.gd`.
