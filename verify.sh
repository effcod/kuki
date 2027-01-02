#!/usr/bin/env bash
# Všechny kontroly hry jedním příkazem. Kontroly běží zároveň, výpis ukáže jen to, co neprošlo.
# Jiné umístění Godotu: GODOT=/cesta/k/godotu ./verify.sh
set -u
cd "$(dirname "$0")"
GODOT="${GODOT:-/home/ubuntu/godot/Godot_v4.8-stable_linux.x86_64}"
if ! command -v "$GODOT" > /dev/null; then
	echo "Nenašel jsem Godot: $GODOT. Potřebuješ Godot 4.8, jeho umístění zadej takhle: GODOT=/cesta/k/godotu ./verify.sh"
	exit 1
fi
LOGS="build/logs"
mkdir -p "$LOGS" && touch build/.gdignore && rm -f "$LOGS"/*
# Pokusy z temp/ by jinak Godot naimportoval a přibalil do vydané hry.
[ ! -d temp ] || touch temp/.gdignore
# Chyby se hledají ve výpisu, Godot je umí vypsat a přesto skončit s nulou.
# GDScript::reload je varování v kódu hry, leaked neuvolněný uzel nebo obrázek.
ERRORS='SCRIPT ERROR|^ *ERROR:|Parse Error|Failed to load|GDScript::reload|leaked'
# Testy a zkušební spuštění hry mají vlastní dočasnou složku dat, hráčovy se nedotknou.
DATA=$(mktemp -d)
trap 'rm -rf "$DATA"' EXIT
# Sady běží v tolika skupinách zároveň, v každé jeden Godot. Vedle nich běží ještě export, na osmi
# jádrech tak zbývá místo. Na slabším počítači dej míň.
GROUPS_AT_ONCE="${GROUPS_AT_ONCE:-6}"
# Kolik vteřin smí skupina mlčet, než se to bere jako zaseknutí. Každý test o sobě dá vědět dvakrát.
SUITES_LIMIT="${SUITES_LIMIT:-240}"
# Kolik vteřin která delší sada trvá, stačí zhruba. Podle toho se sady rozdělí, aby skupiny skončily
# skoro zároveň. Zastaralé číslo kontrolu jen zdrží. Sada, která tu není, se počítá za 2 vteřiny.
# Nová čísla ukáže build/logs/testy-*.log, řádky Statistics.
SECONDS_OF="
spec_064_maps:35 spec_048:31 spec_042_sleep:31 spec_042_icon:25 playthrough:22 reunion_view_menu:21 reunion_view:20
spec_042:20 spec_042_play:22 spec_042_play_touch:24 spec_050_play:25 recording:20 advice_obey:15 advice_view:15 footprints:10 old_saves:20
old_saves_0_2_0_early:19 old_saves_0_2_0_late:10
old_saves_0_3_0_early:15 old_saves_0_3_0_house:15 old_saves_0_3_0_late:15
old_saves_0_3_1_early:15 old_saves_0_3_1_middle:15 old_saves_0_3_1_late:15 old_saves_0_3_1_water:9
reunion_finale:15 advice_story:14
spec_030_spider_rush:15 spec_042_jump:15 fishing_bubbles:14 freed_wolf_place:14 restart:14
finale_view:13 bear_chase:12 key_button_order:12 key_button:11 reunion_finale_off:11
scattered_rocks_push:11 spec_032_pastime:11 animal_body:10 scattered_rocks:10 spec_048_player:10 friend_over_water:10 end_screen:9
advice:10 hive_view:9 old_photo:9 spec_015_touch:9 spec_041:9 finale_apart:8 spec_019:8 burrow_view:7
mouse_acorns:7 spec_030_spider:7 spec_064:7 spec_065:7 bear_hold:6 bear_story:6 reunion:6 spec_009_view:6
spec_042_nest:6 spec_050:6 spec_050_view:5 spec_052_view:7 spec_052:3 spec_044_edge:6 hive:5 mother_body:5 play:5 rainbow_worm:5 spec_020:5 spec_021:5 spec_041_dark:5
spec_046_hint:5 spec_077:5 spec_077_view:5 spec_049_random:12 spec_049_touch:7 spec_047:5 thrown:5 free_wolf_view:4 held_bear_friend:4 names:4 nothing_hidden:4
spec_007:4 spec_043:4 spec_013:4 spec_016_whistle:4 spec_046_day:4 walk_friend:4 acorns:3 choose:3
finale_world:3 landscape:3 milestones:3 mouse_guide:3 spec_010:3 spec_015:3 spec_017:3
spec_017_whistle:3 spec_043_wing:3 spec_030:3 spec_044:3 spider_chase:3 start:3 wolf_bed_view:3
"

if [ ! -x .venv/bin/gdlint ]; then
	python3 -m venv .venv && .venv/bin/pip install -q -r requirements-dev.txt || exit 1
fi

# Spustí příkaz a ukončí ho, až když se zasekne, tedy tak dlouho nic nevypíše. Na vytíženém počítači
# trvá všechno i několikrát déle a chyba to není. Půl hodiny zastaví jen to, co pořád dokola vypisuje.
limited() {
	local limit="$1" me=$BASHPID pid since=$SECONDS quiet
	shift
	"$@" &
	pid=$!
	while sleep 0.5 && kill -0 $pid 2> /dev/null; do
		quiet=$(($(date +%s) - $(stat -L -c %Y "/proc/$me/fd/1")))
		if [ $quiet -gt "$limit" ] || [ $((SECONDS - since)) -gt 1800 ]; then
			echo "Příkaz jsem po $((SECONDS - since)) s ukončil, poslední řádek vypsal před $quiet s."
			kill -9 $pid
		fi
	done
	wait $pid
}

plain() {
	sed 's/\x1b\[[0-9;]*m//g' "$1"
}

# Jazyk testů je pevný, na GitHubu i na počítači zadavatele tak vyjdou stejně.
# Skupina sad v jednom Godotu. Každý test ze souborů musí být ve výpisu jako splněný,
# jinak by prošla i sada, která se nenačetla nebo žádný test nemá.
suites() {
	local name="$1" file args=() missing skipped
	shift
	for file in "$@"; do
		grep -q '^func test_' "$file" || { echo "$file nemá žádný test."; return 1; }
		args+=(-a "res://$file")
	done
	XDG_DATA_HOME="$DATA/$name" limited "$SUITES_LIMIT" "$GODOT" --headless --language cs --path . -s -d --remote-debug tcp://127.0.0.1:0 \
		res://addons/gdUnit4/bin/GdUnitCmdTool.gd -c "${args[@]}" -rd "res://build/reports/$name" || return 1
	missing=$(LC_ALL=C comm -23 \
		<(grep -HoE '^func test_\w+' "$@" | sed 's/:func / > /' | LC_ALL=C sort -u) \
		<(plain "$LOGS/$name.log" | grep PASSED | grep -oE 'tests/\S+ > test_\w+' | LC_ALL=C sort -u))
	[ -z "$missing" ] || { echo "Tyhle testy neproběhly:"; echo "$missing"; return 1; }
	# Přeskočený test gdUnit vypíše jako splněný.
	skipped=$(plain "$LOGS/$name.log" | grep -B 2 "This test is skipped!" | grep -oE 'tests/\S+ > test_\w+')
	[ -z "$skipped" ] || { echo "Tyhle testy se přeskočily:"; echo "$skipped"; return 1; }
}

exported() {
	mkdir -p build/linux && rm -f build/linux/* build/kuki-*.tar.gz
	limited 240 "$GODOT" --headless --path . --export-release Linux build/linux/kuki.x86_64 &&
		(cd build/linux && XDG_DATA_HOME="$DATA/hra" limited 240 ./kuki.x86_64 --headless --language en -- --smoke-test) > "$LOGS/smoke.out" 2>&1
	local code=$?
	cat "$LOGS/smoke.out"
	[ $code -eq 0 ] && grep -q "SMOKE OK" "$LOGS/smoke.out" && ! grep -qE "$ERRORS" "$LOGS/smoke.out" && translated && packed
}

# Každý text vyexportované hry v angličtině, viz tools/show_texts.gd. Skript umí pustit jen Godot sám,
# hru i s překlady si ale vezme z vyexportovaného souboru.
translated() {
	(cd build/linux && XDG_DATA_HOME="$DATA/texty" limited 240 "$GODOT" --headless --main-pack kuki.x86_64 \
		-s "$OLDPWD/tools/show_texts.gd" -- --new-game) > "$LOGS/texts.out" 2>&1
	cat "$LOGS/texts.out"
	grep -q "TEXTS SHOWN" "$LOGS/texts.out" && ! grep -qE "$ERRORS" "$LOGS/texts.out"
}

# Balíček k vydání: hra a vedle ní licence, které jmenuje CREDITS.md.
packed() {
	local version name file texts=(LICENSE CREDITS.md GODOT_COPYRIGHT.txt OFL-Baloo2.txt)
	version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
	name="kuki-$version-linux-x86_64"
	grep -qF "\`v$version\`" CREDITS.md || { echo "CREDITS.md nemá verzi „$version“ z project.godot"; return 1; }
	cp LICENSE CREDITS.md licenses/GODOT_COPYRIGHT.txt build/linux/
	cp assets/fonts/baloo2-license.txt build/linux/OFL-Baloo2.txt
	for file in "${texts[@]}"; do
		[ -s "build/linux/$file" ] || { echo "V balíčku chybí $file"; return 1; }
	done
	tar -I "gzip -1" -cf "build/$name.tar.gz" -C build/linux --owner=0 --group=0 --transform "s,^,$name/," kuki.x86_64 "${texts[@]}"
}

declare -A jobs
start() {
	local name="$1"
	shift
	"$@" > "$LOGS/$name.log" 2>&1 &
	jobs[$name]=$!
}
# Styl na připraveném projektu nezávisí, může začít hned.
start formatovani .venv/bin/gdformat --check --line-length 100 core world ui tests
start styl .venv/bin/gdlint core world ui tests

echo "Připravuji projekt…"
# Varování v kódu Godot vypíše jen s -d. Při chybě by pak čekal na příkaz, proto prázdný vstup.
XDG_DATA_HOME="$DATA/import" limited 240 "$GODOT" --headless --path . --import -d < /dev/null > "$LOGS/import.log" 2>&1
imported=$?
if grep -E -B1 "$ERRORS" "$LOGS/import.log" || [ $imported -ne 0 ]; then
	tail -n 3 "$LOGS/import.log"
	echo "✗ import"
	exit 1
fi

start hranice-a-katalog python3 tools/check_project.py
start vyexportovana-hra exported
# Od nejdelší sady, každá do skupiny, která má zatím nejmíň práce.
declare -A groups
for ((i = 1; i <= GROUPS_AT_ONCE; i++)); do load[i]=0; done
while read -r length file; do
	least=1
	for ((i = 2; i <= GROUPS_AT_ONCE; i++)); do
		[ "${load[i]}" -ge "${load[least]}" ] || least=$i
	done
	groups[$least]+=" $file"
	load[least]=$((load[least] + length))
done < <(
	for file in tests/*_test.gd; do
		name=$(basename "$file" _test.gd)
		length=$(grep -oE "\b$name:[0-9]+" <<< "$SECONDS_OF" | cut -d: -f2)
		echo "${length:-2} $file"
	done | LC_ALL=C sort -k1,1nr -k2
)
for i in "${!groups[@]}"; do
	start "testy-$i" suites "testy-$i" ${groups[$i]}
done

failed=0
for name in "${!jobs[@]}"; do
	if wait "${jobs[$name]}"; then
		echo "✓ $name"
	else
		failed=1
		echo "✗ $name"
		plain "$LOGS/$name.log" | grep -vE '^\s*$|STARTED|PASSED|res://addons/gdUnit4/src' | tail -n 60
	fi
done
[ $failed -eq 0 ] && echo "Vše v pořádku, testů prošlo $(cat "$LOGS"/testy-*.log | grep -cE "> .*PASSED")."
exit $failed
