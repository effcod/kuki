# Náměty: víc svobody a zábavy

Stav: **náměty k probrání**, nic z toho není rozhodnuté ani zadané (2026-12-29). Týká se verze 2 a 3.
Co se schválí, dostane číslo v [decisions.md](decisions.md) a krátké zadání ve [specs/](specs/).

- **♥** líbí se zadavateli už teď
- **★** doporučuje AI, hodně zábavy za málo práce
- Náročnost: **snadné** (desítky minut práce AI), **střední** (hodiny), **náročné** (půl dne a víc). Je to hrubý odhad bez zkoušení a schvalování vzhledu.

## Hlavní myšlenka

Příběh o hledání rodiny zůstává. Kolem něj je živá louka, kde si dítě může hrát, zlobit, kamarádit se a objevovat.
Nic z toho nemusí. Svoboda tu neznamená velký svět, ale to, že **na malém místě jde skoro na všechno sáhnout a ono to odpoví**.

## Co ve hře teď brání svobodě

| Jak je to teď | Co s tím |
|---|---|
| Zvíře po splnění úkolu skoro nic nedělá: veverka dokola nosí oříšky, myška stojí u hnízda, žába a lekníny zmlknou. | Dát každému život i po úkolu, viz denní režim. |
| Den do setmění trvá asi 3,5 minuty a plná energie vystačí zhruba na 2,5 minuty chůze. Na hraní nezbývá čas. | Při minihře stojí čas i energie. Možná i delší den. |
| Všechno, co jde vzít, je kvůli úkolu. | Přidat pár věcí jen tak na hraní. |
| Pohladit jde jen kuřátko. | Jít za zvířetem a pohladit i je. |
| Schránka ožije až po závěru hry. | Dát jí smysl dřív, obrázek už máme. |
| Juli a Maja se liší jen náročností, umějí totéž. | Rozdílné schopnosti jsou důvod hrát podruhé. |

## Je základ dost pevný?

Ano. Pravidla jsou oddělená od obrazu a mají testy, nová mapa i zvíře se přidávají bez přepisování a louka vypadá hezky.
Než se na něj začne stavět, chybí tohle:

| # | Co doplnit | Proč | Kdy |
|---|---|---|---|
| Z1 ★ | **Vyzkoušet hru na telefonu.** | Zatím běžela jen na počítači a verze pro Android ještě nevznikla. Je to největší neznámá: teprve pak víme, kolik pohybu a zvířat si můžeme dovolit. | co nejdřív |
| Z3 ★ | **Věci, které jde vzít, položit a kutálet.** | Spadlé oříšky jsou dnes jen obrázek, kuřátko na ně nemůže sáhnout. Stojí na tom N2, N7, N23, N38 i N45. | krok 1 |
| Z4 | **Společný denní plán a paměť zvířat.** | Udělat jednou a pořádně, další zvíře pak bude jen kus popisu. Paměť se musí i ukládat. | krok 2 |
| Z5 | **Společný základ miniher:** pozvání, ukázka, zastavený čas, oslava, odchod. | Druhá a třetí minihra pak bude rychlá. | krok 3 |
| Z7 | **Zvířata v pohybu.** Myška běhá, žába skáče, pavouk leze. | Zatím jsou to nehybné obrázky, ve hře je to vidět nejvíc. | před N20 a N21 |
| Z8 | **Zaplnit prázdná místa.** | Uprostřed map jsou velké holé plochy trávy, jen medvědí les už je zarostlý. Je to ideální místo na hračky a minihry. | průběžně |
| Z9 | **Hlasy a hudba.** | Klidná hudba je jedna pro všechny mapy. Chce to večerní a veselou na minihry. Hlasy zvířátek můžou namluvit děti doma (T13). | průběžně |
| Z10 | **Snadné rozšiřování a aktualizace.** | Nové mapy a zvířata s co nejmenším množstvím nového kódu, možná i stahované do hotové hry. Možnosti jsou [níž](#k-z10-jak-hru-rozšiřovat-a-aktualizovat). | otevřené |

## 1. Snadné věci na hraní ♥

| # | Námět | Náročnost |
|---|---|---|
| N1 ★ | **Všechno odpoví.** Skočíš do louže a cákne to, zaťukáš na strom a veverka vykoukne. Motýl z květin a lucerna už ve hře jsou. | snadné |
| N2 ★ | **Kutálení.** Oříšek, šiška a kamínek jdou postrkovat, odrážejí se a padají do vody. | snadné |
| N3 | **Zvířata reagují na kuřátko.** Na pípnutí už odpovídají. Když skočí těsně vedle, leknou se. Když je pohladí, zatancují. | snadné |
| N4 ★ | **Každé ráno něco nového.** Déšť a louže, duha, mlha, vítr s listím, spadlé jablko. Po dešti je víc žížalek. | snadné, déšť střední |
| N5 | **Houba jako trampolína.** Velká houba kuřátko vyhodí výš, než samo doskočí. | snadné |
| N6 | **Stopy po noci.** Ráno jsou kolem domečku otisky. Kdo tu byl? Stopy někam vedou a na konci je drobnost. | snadné |
| N42 | **Ozvěna a sova.** Píp už ve hře je a zvířata na něj odpovídají. Zbývá ozvěna v dutém kmeni a v lese a večer sova. | snadné |
| N44 | **Blátivé nožičky.** Z hlíny a louží má kuřátko špinavé nohy a dělá stopy, i v domečku. V rybníku se umyje. | střední |
| N45 | **Lodičky.** Lístek nebo skořápka položená na vodu odpluje po proudu. | snadné, až bude Z3 |
| N46 | **Houpačka na vrbě.** Chytit se větve, rozhoupat se a skočit do jezera. | střední |
| N47 | **Padající hvězda.** Večer občas přeletí. Kdo stihne zapípat, najde ráno něco malého. | snadné |

## 2. Zvířata si pamatují

Každé zvíře má jen tři nálady: **kamarád**, **v pohodě**, **uražený**. Je to poznat bez čtení: srdíčko, nic, mráček.
Pamatuje si poslední dobrou a poslední špatnou věc. Víc dítě stejně nepozná a my to neuhlídáme.

**N7 ★♥ Oříšek, který spadl veverce** (střední). První pokus, na kterém se ukáže, jestli to děti baví:

| Co kuřátko udělá | Co se stane |
|---|---|
| vrátí ho | veverka je kamarádka a ráno je ve schránce dárek |
| vezme si ho a uteče | veverka ho honí a nadává. Je uražená, neradí s drobnostmi a po kuřátku pod stromem hází skořápky |
| dá ho myšce | myška je nadšená, veverka žárlí |
| zahrabe ho do hlíny | za pár dní vyroste malý dub, a to potěší i uraženou veverku |
| jen ho kutálí kolem | veverka se přidá a je z toho honička |

**Usmíření:** vrátit oříšek, přinést kytku nebo pohladit. Do druhého rána to zvíře přejde samo.

| # | Další námět | Náročnost |
|---|---|---|
| N8 | **Myška** kamarádka nosí kuřátku drobnosti, uražená mu schová, co si odložilo. | střední |
| N9 | **Pavouk** kamarád nechá kuřátko skákat na pavučině. Kdo mu ji schválně trhá, toho na chvíli přilepí. | střední |
| N10 | **Žába** kamarádka zpívá s kuřátkem, uražená ho postříká. | snadné |
| N11 | **Prosba navíc.** Zvíře občas něco chce (kytku, listí do pelíšku). Splnit to jde víc způsoby a nemusí se. | střední |

### Aby to nerozbilo příběh

1. **I uražené zvíře v příběhu pomůže**, jen to dá najevo. Veverka se otočí zády, ale pařez otevře.
2. **Věci do příběhu** (dřívko, srp, klíč, prut, píšťalka) nejde ukrást, darovat ani ztratit.
3. **Nic se nepokazí napořád.** Nejhorší trest je legrace a uražené zvíře do druhého rána.
4. **Příběh nikdy nečeká na zábavu.** Žádná minihra ani přátelství nejsou podmínka, abychom šli dál.
5. **Zlobit se smí a je to vtipné**, pomáhat se ale vyplatí víc.

## 3. Denní režim zvířat ♥

| # | Zvíře | Ráno | Přes den | Večer |
|---|---|---|---|---|
| N12 ★ | veverka | pije z korýtka (už umí) | sbírá oříšky, občas jeden zahrabe a zapomene kam | zaleze do dutiny |
| N13 | myška | uklízí hnízdo | hledá semínka, hraje si ve vysoké trávě | vrátí se do hnízda |
| N14 | žába | sluní se na leknínu | loví mouchy | zpívá |
| N15 | pavouk | opravuje síť | spí | uplete do sítě obrázek toho, co dnes kuřátko dělalo |
| N16 | vlk | obchází les | spí v pelíšku u domečku (už umí) | vyje a ostatní se přidají |

**Realisticky:** nemusíme počítat, co zvířata dělají na mapě, kde kuřátko není. Stačí je při příchodu postavit tam,
kam podle hodiny patří. Vypadá to stejně a telefon to unese.

Dražší je pohyb. Kostru a animace mají kuřátka, veverka, vlk, medvěd, máma, myška a pavouk. Žába je jeden obrázek.
Proto začít veverkou.

**N17 Zvířata mezi sebou** (náročné): myška si půjčí oříšek a veverka ji honí, žába vyleká pavouka, všichni se bojí vlka,
dokud jim kuřátko neukáže, že je hodný. Stačí 4 až 6 připravených scének, které se občas samy stanou.

## 4. Louka se mění a zase doroste ♥

Zvířata žijí svým režimem, louka taky. Je vidět, kudy kuřátko šlo a co udělalo, a po čase se vše samo vrátí.

| # | Námět | Jak se to obnoví | Náročnost |
|---|---|---|---|
| N37 ★♥ | **Pošlapaná tráva.** Kudy kuřátko běží, tam se tráva sehne. Kdo chodí pořád stejně, vyšlape si pěšinku. | sehnutá se zvedne asi do minuty, pěšinka zaroste za den až dva | střední |
| N38 ★♥ | **Utržená kytka.** Kytka z louky zmizí a kuřátko ji má v zobáčku. Může ji dát zvířeti, donést domů nebo pustit. | druhý den poupě, třetí den kvete | střední |
| N39 | **Vyhrabaná hlína.** Po hrabání zůstane důlek, po dešti je z něj loužička. | do rána | snadné |
| N40 | **Kdo louku mění s námi.** Veverka shazuje listí, myška si odnese kytku na hnízdo, vlk vyleží trávu. | stejně jako po kuřátku | střední |
| N41 | **Odkvetlé pampelišky.** Kuřátko foukne nebo proběhne, chmýří odletí a jinde vyrostou nové. | samo se to rozrůstá, ale jen do určitého počtu | střední |

**Realisticky:** zem je jeden velký namalovaný obrázek, jednotlivá stébla v ní nejsou. Sehnou se proto trsy a na zemi zůstane
stopa v jiném odstínu. Kytky rostou při každé návštěvě na stejných místech, takže si jde snadno pamatovat, která chybí.

**Pravidla:**

- Sehnout jde jen obyčejná tráva a kytky na ozdobu. Vysoká tráva, která zavírá cestu nebo tvoří uličky v levelu 2, dál potřebuje srp. Jinak by šlo projít, kam se ještě nemá.
- Průchod, který kuřátko poseká srpem kvůli příběhu, nezaroste nikdy (H57, H91).
- Vytrhat celou louku nejde, pár kytek vždycky zůstane.
- Dorůstá to, i když je kuřátko jinde. Stačí si pamatovat, kdy se co stalo, a při návratu dopočítat, kolik už narostlo.

## 5. Minihry

Zvíře nad hlavou ukáže míček. Kdo chce, přijde a hraje, kdo nechce, jde dál. Jedna hra trvá nejvýš minutu,
dá se kdykoli odejít, čas i energie stojí a prohra nic nestojí. Pravidla se poznají z první ukázky, bez čtení.

| # | Minihra | Jak se hraje | Na čem staví | Náročnost |
|---|---|---|---|---|
| N18 ★ | **Žabí kapela** | Každý leknín je jeden tón. Skákáním si dítě hraje vlastní písničku a žába ji zopakuje. | lekníny a tóny už máme | snadné |
| N19 ★ | **Oříškový déšť** | Veverka třese stromem, kuřátko chytá oříšky a uhýbá šiškám. | veverka, oříšky | střední |
| N20 ★ | **Schovávaná s myškou** | Myška se schová ve vysoké trávě, prozradí ji šustění a pískání. Pak se vymění role. Podobná je [N60](#k-n60-hra-na-schovávanou), může mít stejný základ. | tráva s uličkami v levelu 2 | střední |
| N21 | **Závod s myškou** | Kdo bude dřív u hnízda. Myška běží jen o kousek rychleji než minule kuřátko. | myška už trasu umí | snadné |
| N22 | **Let na dálku** | Rozběh, let a praporek, kam se doletělo. Zároveň trénink letu. | let a trénink už máme | snadné |
| N23 | **Oříškový fotbal** | Dokutálet oříšek mezi dva kameny, veverka je v bráně. | potřebuje N2 | střední |
| N24 | **Trampolína na pavučině** | Skákat výš a výš v rytmu, nahoře sbírat pírka. | pavučina, skok | střední |
| N25 | **Rybaření jen tak** | Ryby, stará bota, lahev se vzkazem. | prut a chytání z levelu 3 | snadné |
| N26 | **Světlušky** | Za šera je kuřátko sbírá do lucerny. Plná lucerna o chvíli prodlouží večer. | lucerna, šero | střední |
| N27 | **Bludiště se srpem** | Vysekat si ve vysoké trávě vlastní chodbičky. Tráva do rána doroste. | srp, dokud je celý | střední |
| N48 ★ | **Kde je oříšek?** | Veverka schová oříšek pod jednu ze tří skořápek a míchá je. | veverka, oříšek | snadné |
| N49 ★ | **Cukr, káva, limonáda** | Doplížit se ke spícímu pavoukovi, později k vlkovi. Když otevře oko, musí se stát. | pavouk už spí | snadné |
| N50 | **Za motýlem** | Běžet a skákat za motýlem a neztratit ho. Dovede kuřátko k něčemu zajímavému. | motýlek z úvodní obrazovky, let | snadné |
| N51 | **Pírka z polštáře** | Kuřátko skočí na polštář, pírka létají a nesmí spadnout na zem. | domeček | střední |

## 6. Domeček a sbírání

| # | Námět | Náročnost |
|---|---|---|
| N28 ★ | **Schránka.** Po závěru hry je v ní pírko od táty, jinak je prázdná. Každé ráno by v ní mohl být dárek od kamaráda nebo prázdná skořápka od uražené veverky. Je to důvod těšit se na další den. | snadné |
| N52 ★ | **Domeček na hraní.** Je v něm namalovaná spousta věcí a žádná nic nedělá. Hodiny zakukají, sklenice cinkají, z polštáře létají pírka, v korýtku se dá zobat. Na fotografii každý člen rodiny zapípá svým hlasem. | střední, po jedné věci snadné |
| N53 ★ | **Pírka rodiny.** Na každé mapě je schované jedno barevné pírko. Doma se dá k fotografii a ten, komu patří, se na ní rozzáří. Zábava, která zároveň posouvá příběh. | střední |
| N29 ★ | **Zeď vzpomínek.** Hra sama vyfotí hezké chvíle (první let, myška na svobodě, honička s veverkou) a pověsí je vedle rodinné fotografie. Každé dítě má jinou zeď. | střední |
| N30 | **Polička na poklady.** Asi 12 drobností ukrytých po mapách, prázdná místa ukazují obrys toho, co chybí. | střední |
| N31 | **Zahrádka.** Zasadit, zalít vodou ze zobáčku, za pár dní kytka nebo jahoda k snědku. | střední |
| N32 | **Oblékání.** Čepice z žaludu, věneček, později brýle a batoh (H24). | střední, sedět musí na obou kuřátkách |

## 7. S druhým kuřátkem a vlkem

| # | Námět | Náročnost |
|---|---|---|
| N33 ★ | **Juli vymýšlí, Maja čaruje.** Juli spojí dvě věci v novou (list a dřívko je plachetnička). Maja obarví kytky, nadnese oříšek, nechá vyrůst houbu. Stejná louka se dá projít podruhé jinak. | náročné |
| N34 | **Hry ve dvou.** Honička, houpačka z klády, jedno kuřátko vysadí druhé nahoru. | střední |
| N35 | **Svezení na vlkovi.** Rychlá cesta mezi levely, které už známe. | náročné |
| N36 | **Slavnost u domečku.** Kdo se skamarádí se všemi, tomu zvířata připraví večer s hudbou a světluškami. | střední |

## 8. Nápady zadavatele po zahrání ♥ (2026-12-30)

Zadavatel je chce ve verzi 2. Podrobnosti se doladí, až na ně přijde řada.

| # | Námět | Náročnost |
|---|---|---|
| N54 ♥ | **Poklad v hlíně.** Hrabání občas najde něco zajímavého, třeba poklad. Nález by se hodil na poličku (N30). | střední |
| N55 ♥ | **Mámino pírko.** Na začátku občas letí kolem domečku nebo stromu v levelu 1 pírko. Chytit ho jde, jen když kuřátko trénovalo, a vrací se, dokud ho nechytí. Připomene mu maminku: kuřátko je pak smutné, dokud ho hráč nepohladí nebo dokud neusne. | střední |
| N56 ♥ | **Druhá veverka a závod o oříšek.** Oříšek občas spadne ze stromu sám a běží pro něj obě veverky. Každé trvá stejně náhodně 20 až 45 vteřin, než si ho všimne. Druhá veverka s ním uteče do vysoké trávy a zmizí. Která přijde pozdě, vrátí se na strom, nebo do trávy. | střední |
| N57 ♥ | **Celá hra anglicky.** Jazyk se přepíná v menu. | snadné, hra je skoro bez textu |
| N58 ♥ | **Záchrana druhého kuřátka, déšť a nachlazení.** Druhé kuřátko v levelu 3 samo nevyběhne, hlavní ho vysvobodí z roští. Pak se rozprší a obě spěchají domů, jinak druhé onemocní a potřebuje čaj s medem. Vedlejší mise, celý popis je [níž](#k-n58-záchrana-druhého-kuřátka-déšť-a-nachlazení). | náročné, jde po třech krocích |
| N59 ♥ | **Pavouk kuřátko zamotá a myška ho vysvobodí.** Kdo u pavouka přijde o poslední srdíčko, zůstane v pavučině a pípá, dokud nepřiběhne myška. Celý popis je [níž](#k-n59-pavouk-kuřátko-zamotá-a-myška-ho-vysvobodí). | střední |
| N60 ♥ | **Hra na schovávanou.** V levelu 4 si po útěku medvěda kuřátka hrají na schovávanou v úkrytech z křoví a střídají se. Výhra vrátí jedno srdíčko. Celý popis je [níž](#k-n60-hra-na-schovávanou). | střední |
| N61 ♥ | **Myška žije svým životem i na louce.** Do levelu 1 si chodí pro spadlé žaludy. Kuřátko jí je může vzít, schovat, nebo odhodit kousek dál. V levelu 2 už si žije po svém a do žaludu jde kopnout. **(AI)** Myšky opravdu žaludy jedí a vysoká tráva mezi levely je už posekaná, takže má kudy chodit. Potřebuje to věci, které jdou vzít a položit (Z3), a denní plán (Z4). Pozor na spor s veverkou, může z něj být hezká honička (N17). Příbuzné jsou N2, N7 a N13. | střední |

**K N55:** mámino pírko už visí na trní na začátku levelu 4 ([020](specs/020-feather-and-bear.md)) a kuřátku se nad ním ukáže fotografie
s mámou. Obě chvíle musí ladit dohromady: stejné béžové pírko, stejná fotografie, a v levelu 4 je to pírko druhé, ne to samé.
Ladit musí i s pírky rodiny (N53).

## K N58: záchrana druhého kuřátka, déšť a nachlazení

Zadavatel námět 30. 12. 2026 odsouhlasil pro další verzi, **teď se nedělá**. Až se bude stavět, změní H75 (Rozhodnuto), H125
a [zadání 013](specs/013-second-chick.md). Do té doby platí, jak jsou.

- **(Z)** řekl nebo odsouhlasil zadavatel
- **(AI)** navrhuje AI, potvrdí se, až se to bude dělat

### A. Schované kuřátko v levelu 3

- **(Z)** Druhé kuřátko je v roští. Hraje-li se za Maju, jednou vykoukne a potom už při průchodu jen pípne. Hraje-li se za Juli, neukáže se nikdy, jen pípá.
- **(Z)** Pípání je i vidět: kuřátko, které hledá, má nad sebou otazník, nebo se zatřese keř. Nad keřem žádná bublina není, bylo by to moc snadné.
- **(AI)** U Maji obojí, u Juli jen zatřesení keře.
- **(Z)** Samo už nevyběhne. Po osvobození vlka ho hlavní kuřátko vysvobodí zobáčkem: **(AI)** odtáhne tři větve. Srp v tu chvíli už nemá.

### B. Déšť a cesta domů

- **(Z)** Po vysvobození se postupně zhorší počasí a hodně prší. Obě pípají a ukazují, že chtějí domů spinkat. Pohyb stojí 1,5× víc energie (odhad), **(AI)** za Maju 1,25×.
- **(AI, odsouhlaseno)** Čas na cestu běží až od začátku deště, ne podle denní doby. Prší jen jednou a bez hromů.
- **(Z)** Stihnou domeček v levelu 1: vyspí se do rána. **(AI, odsouhlaseno)** Ráno je odměnou duha.

### C. Nachlazení

- **(Z)** Nestihnou to: onemocní vždy druhé kuřátko, hlavní nikdy. Chce domů, tam si lehne a poprosí o čaj s medem.
- **(Z)** Kýchá a má červený zobáček, srdíčko nebere. Bez čaje to trvá několik dní, potom přejde samo. **(AI)** Čtyři dny.
- **(Z)** Na čaj je potřeba med a voda z rybníčku.
- **(Z)** Med mají včelky v levelu 4. Hlavní kuřátko je poprosí a ony chtějí kytičky, které natrhá do zobáčku.
- **(AI)** Med se po výměně nosí mezi věcmi jako klíč, zobáček je volný na vodu. Kytičky rostou i v levelu 4.
- **(AI)** Prosba o med musí jít před shozením úlu na medvěda i po něm. Včelky na kuřátko nikdy neútočí.
- **(AI)** Než se kuřátko uzdraví, leží doma a s hlavním nechodí. Level 4 proto musí jít dohrát i bez něj.

### D. Když ho hráč nevysvobodí

- **(Z)** Nic se nestane, neprší a hra je stejná jako dnes, jen bez druhého kuřátka. Na závěr ho přivede vlk, kdy přesně, to nechal zadavatel na AI.
- **(AI)** Přivede ho po vysvobození mámy a před závěrečnou animací: máma vyjde, zavolá, z lesa se ozve pípnutí a vlk kuřátko přivede. Přivítají se všichni a teprve potom začne závěr, na fotce tak jsou obě.
- **(AI)** Je-li v tu chvíli druhé kuřátko doma nachlazené, závěr začne až doma u něj a máma mu čaj uvaří sama.

### Pořadí práce

1. Schovávání, vysvobození a vlk na závěr.
2. Déšť a cesta domů.
3. Nachlazení a čaj.

Každý krok jde vydat samostatně.

## K N59: pavouk kuřátko zamotá a myška ho vysvobodí

Námět zadavatele z 30. 12. 2026 pro další verzi, **teď se nedělá**. U pavouka v levelu 2 nahradí začátek levelu od vchodu
(H244 až H249), u vlka a medvěda se nic nemění. Pavouk kouše jen za Juli, tedy v těžké verzi. Je pro větší děti a smí být náročnější.

- **(Z)** řekl nebo odsouhlasil zadavatel
- **(AI)** navrhuje AI, potvrdí se, až se to bude dělat

Co se má stát:

- **(Z)** Když pavouk vezme poslední srdíčko, kuřátko zůstane ležet na místě a pavouk ho zamotá do pavučiny, jako předtím myšku. Kouká z ní jen hlavička a kuřátko je smutné.
- **(Z)** Hráč může jen pípat. Když pípá dost dlouho, přiběhne myška a vysvobodí ho.
- **(Z)** Kdo nepípá, zůstane zamotaný. Asi po půl minutě jde myška kolem, ale nic neudělá, dokud kuřátko nezapípá. **(AI)** Potom chodí kolem zhruba každou půlminutu znovu.
- **(Z)** Kuřátko má potom jen jedno srdíčko a spánek ho nedoplní (platí H78). Další půjde získat ve vedlejších příbězích, které časem přibudou.
- **(AI)** Vydat až spolu s aspoň jedním takovým příběhem. Bez něj by srdíčka do konce hry nešlo doplnit jinak než ztrátou posledního. První takový může být [N60](#k-n60-hra-na-schovávanou).
- **(AI, zadavatel bez námitek)** Pavouk jde potom na chvíli spát a myška odvede kuřátko od pelíšku, jinak by ho s jedním srdíčkem hned zamotal znovu.
- **(AI, zadavatel bez námitek)** Stačí asi pět pípnutí. Po každém je myška slyšet a vidět o kus blíž, ať je znát, že to pomáhá.
- **(AI)** Myška je v tu chvíli vždycky volná: pavouk přijde až po jejím vysvobození.
- **(AI)** Místo tlačítek skoku a činnosti je jedno velké tlačítko s pípnutím. Pavouk u zamotaného kuřátka nestojí.
- **(AI)** Postup a věci zůstanou. Druhé kuřátko, pokud už s námi chodí, stojí opodál a pípá také.

Co je připravené a co chybí:

- Pavouk už umí pohyb motání (`wrap` ve `world/spider_body.gd`): čtyřma předníma nohama točí vlákno. Spustí se záměrem `wrap`, příběh ho zatím nepoužívá.
- Myška umí přiběhnout, čenichat a radovat se. Chybí jí pohyb, kterým vlákna překouše.
- Chybí obraz zámotku, ze kterého kouká jen hlavička, smutné ležící kuřátko a vlákno mezi pavoukem a kuřátkem.
- Chybí příběh v `core/`: zamotání místo nového začátku levelu, počítání pípnutí, příchod myšky a jedno srdíčko.

## K N60: hra na schovávanou

Námět zadavatele z 30. 12. 2026 pro další verzi, **teď se nedělá**. Připomínky AI zadavatel odsouhlasil týž den.

- **(Z)** řekl zadavatel
- **(AI, odsouhlaseno)** navrhla AI a zadavatel souhlasil
- **(AI)** navrhuje AI, potvrdí se, až se to bude dělat

Kde a jak se hraje:

- **(Z)** Kuřátka si hrají na schovávanou v úkrytech z křoví a střídají se: jednou se schovává druhé, jednou hráčovo. Hru jde kdykoli zrušit tlačítkem.
- **(AI, odsouhlaseno)** Hraje se v levelu 4, až medvěd uteče. Je tam šest úkrytů a bezpečno, v levelu 3 je jen jedno roští. Pikola je spadlý kmen u máminy dutiny.
- **(Z)** Hledající musí najít schovaného, schovaný vyhraje, když se dotkne pikoly.
- **(AI, odsouhlaseno)** Najít nestačí, po nalezení je závod k pikole. Kdyby stačil dotyk, hledající by vyhrál skoro vždycky.
- **(AI, odsouhlaseno)** Když druhé kuřátko utíká do úkrytu, obrazovka se zatmí a je slyšet jen šustění.
- **(AI, odsouhlaseno)** U Maji se křoví se schovaným občas zatřese, u Juli jen zašustí.
- **(AI)** Hra má tři kola, asi 3 minuty.

Co přinese a co k ní patří:

- **(AI, odsouhlaseno)** Při hře stojí čas i energie a nikdo o nic nepřijde.
- **(AI, odsouhlaseno)** Výhra vrátí jedno ztracené srdíčko, třeba jednou za den. Je to vedlejší příběh, kde se dá srdíčko získat, a proto by měla vyjít dřív než [N59](#k-n59-pavouk-kuřátko-zamotá-a-myška-ho-vysvobodí), nebo spolu s ním.
- **(AI)** Je potřeba druhé kuřátko. Kdo ho podle [N58](#k-n58-záchrana-druhého-kuřátka-déšť-a-nachlazení) ještě nevysvobodil nebo ho má doma nachlazené, hrát zatím nemůže.
- **(AI)** Příbuzný námět N20, schovávaná s myškou, může použít stejný základ.

## K Z10: jak hru rozšiřovat a aktualizovat

Námět zadavatele z 30. 12. 2026. **Vše je otevřené**, tady je jen to, co přichází v úvahu.

- **(Z)** řekl zadavatel
- **(AI)** doplnila AI

### Myšlenka

- **(Z)** Nová verze by nemusela být nová hra. Hra by si stáhla jen nové mapy, modely a konfiguraci.
- **(Z)** Konfigurace levelu řekne, co je na kterém místě a jaký to má model.
- **(Z)** Každý prvek má popis, co dělá a jak reaguje, například „když je hrdina blíž než 5 m, začni ho pronásledovat“. Popis jen volá obecné funkce, které jsou ve hře jednou pro všechny.
- **(Z)** Jiná možnost: hra vždy pošle událost a každý prvek si zachytí jen to, co ho zajímá.

### Co už hra umí (AI)

- Mapa je datový soubor: překážky, cesta, voda, přechody, pojmenovaná místa a trasy.
- Zvíře má v datech reakce „událost → co udělá, jak dlouho, jaká ikona“. Události dostávají zvířata, level, zvuky i obraz.
- V kódu zůstává, které zvíře na mapě je, jak se chová a celý příběh levelu.

### Jak popsat chování

| Možnost | Pro | Proti |
|---|---|---|
| Nechat to jako dnes, každé zvíře má vlastní kód | nic se nepřestavuje, jde udělat cokoli | podobné věci se píšou znovu, pavouk i medvěd mají každý své pronásledování |
| Jen události | jednoduché, na reakce to stačí | událost neřekne, kdy přestat, ani co už se v příběhu stalo |
| Obecná chování a stavy: spí → pronásleduje → útočí → vrací se. Konfigurace určí přechody, vzdálenosti a rychlosti | nové zvíře se známým chováním a pohyby je jen popis | chování se musí nejdřív vytáhnout z hotových zvířat a znovu odladit |
| Všechno v konfiguraci, i příběh | nový level úplně bez kódu | z konfigurace se stane vlastní programovací jazyk, hůř se ladí a testuje |

Možnosti jdou kombinovat, například obecná chování pro běžná zvířata a vlastní kód pro jedinečné scény.

### Jak dostat novinky k hráčům

| Možnost | Pro | Proti |
|---|---|---|
| Aktualizace přes Google Play | nic se nestaví, hra zůstane bez internetu (T6), jde změnit cokoli | každá novinka znamená novou verzi |
| Hra si stahuje balíčky s obsahem | nová mapa bez nové verze hry | internet, server, přerušená stahování a zkoušení každé verze hry s každým balíčkem. Bez obecných chování by balíčky musely nosit i kód |
| Nejdřív Google Play, balíčky případně později | nic se neuzavírá | balíčky se pak doplňují do hotové hry |

### Co by k tomu bylo potřeba

- Seznam postav přímo v mapě: kdo, kde, s jakým modelem a chováním.
- Společná chování. První zkouška by mohla být pronásledování u pavouka a medvěda.
- Společné úkoly, hlavně „chce věc a něco za ni dá“.
- Místo pro víc kuřátek. Hra dnes počítá s dvojicí Juli a Maja a s jedním vlkem, ve verzi 2.0 mají přibýt táta a tři kuřátka (H106).
- Uložené hry z každé vydané verze jako test, že je novější hra umí načíst.
- Nové pohyby modelu budou potřebovat kód ve všech možnostech.

### Co ověřit

- Jestli pravidla Google Play dovolí stahovat balíčky, ve kterých jsou i skripty Godotu. Spustitelný kód se [mimo Google Play stahovat nesmí](https://support.google.com/googleplay/android-developer/answer/9888379?hl=en), výjimku mají interpretované jazyky.
- Jak velká je aktualizace přes Google Play. Obvykle se stahují jen změny, u Kuki to nikdo neměřil.
- Jak na telefonu funguje [načítání balíčků v Godotu](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_pcks.html).

### Otevřené otázky

- Jak často budou vycházet novinky a budou to spíš nové mapy, nebo i nová zvířata a příběh?
- Smí hra v některé z dalších verzí používat internet?
- Kdy se do obecných chování pustit: před verzí 1.0, na začátku 2.0, nebo až s dalším podobným zvířetem?

## Co raději ne

- Velký otevřený svět. Menší mapy plné věcí jsou zábavnější a zvládneme je.
- Peníze, obchod, odměny za každodenní zapnutí hry. Dětem to neprospívá a k příběhu se to nehodí.
- Psané rozhovory. Hra se hraje bez čtení (H2).
- Bití kamarádů. Zlobení ano, ubližování ne.
- Hodně nových zvířat najednou. Lepší čtyři živá než deset, která jen stojí.
- Všechny minihry. Tři dobré stačí, další podle toho, co děti chtějí opakovat.

## Navržené pořadí

| Krok | Co | Proč |
|---|---|---|
| 0 | Z1: telefon | bez toho nevíme, na čem stavíme |
| 1 | Z3, N1, N2, N37 | hned je na louce co dělat |
| 2 | Z4, N7, N12, N38: veverka s pamětí a denním režimem, kytka na usmíření | zkouška celé myšlenky na jednom zvířeti, které už se umí hýbat |
| 3 | Z5, N18, N48, N28: žabí kapela, oříšek pod skořápkou a schránka | první dvě minihry a důvod těšit se na ráno |
| 4 | **dát to dětem do ruky** a dívat se, co dělají samy od sebe | teprve potom vybrat další |
| 5 | podle dětí: N19, N20 nebo N49 a k tomu N52, N53, N29 | domeček a pírka rodiny drží příběh při životě |
| verze 3 | Z7, N17, N33 až N36 | druhé kuřátko i vlk už ve hře jsou, chybí hlavně zvířata v pohybu |

## Otázky k probrání

| # | Otázka | Navržená odpověď |
|---|---|---|
| 2 | Jak dlouho smí být zvíře uražené? | Do druhého rána, nebo do usmíření. |
| 3 | Prodloužit den, aby byl čas na hraní? | Ano, z 3,5 na asi 5 minut a podle toho upravit energii. Při minihře čas stojí. |
| 4 | Které tři minihry jako první? | Žabí kapela, kde je oříšek, cukr-káva-limonáda. Všechny tři jsou snadné. Oříškový déšť a schovávaná až potom. |
| 5 | Smí kuřátko zlobit pořád dokola? | Ano. Zvířata jsou čím dál vtipnější, ne přísnější. |
| 6 | Jak rychle má louka dorůst? | Tráva do minuty, kytka třetí den. Den je krátký, takže to dítě stihne vidět. |
| 8 | Hodí se pírka rodiny do příběhu (N53)? | Ano. Hráč tak bude mít pořád před očima, koho hledá. |
