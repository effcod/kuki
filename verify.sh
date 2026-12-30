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
# Sady běží v tolika skupinách zároveň. Samo spuštění testů trvá přes 4 s, víc skupin proto nic nezrychlí.
GROUPS_AT_ONCE="${GROUPS_AT_ONCE:-4}"
# Limit jedné skupiny ve vteřinách, chrání jen před zaseknutím. Na vytíženém počítači ho zvyš.
SUITES_LIMIT="${SUITES_LIMIT:-240}"
# Nejdelší sady jdou první a rozdávají se do skupin postupně, každý řádek je jedno kolo.
# Pořadí mění jen rychlost. Sady, které tu nejsou, se přidají za ně.
LONGEST=(
	animal_body bear_chase spec_015_touch mother_body
	play spec_009 free_wolf_view spec_019
	walk_web_meadow walk_bear_forest bear_story spec_020
	start spec_017_whistle spec_013 spec_007
	spec_018 nothing_hidden spec_016_whistle spec_002
	burrow_view
)

if [ ! -x .venv/bin/gdlint ]; then
	python3 -m venv .venv && .venv/bin/pip install -q -r requirements-dev.txt || exit 1
fi

# Spustí příkaz s časovým limitem a jeho vypršení řekne srozumitelně.
limited() {
	local limit="$1" code
	shift
	timeout -k 10 "$limit" "$@"
	code=$?
	[ $code -ne 124 ] && [ $code -ne 137 ] || echo "Vypršel časový limit $limit s, příkaz jsem ukončil."
	return $code
}

plain() {
	sed 's/\x1b\[[0-9;]*m//g' "$1"
}

# Skupina sad v jednom Godotu. Každý test ze souborů musí být ve výpisu jako splněný,
# jinak by prošla i sada, která se nenačetla nebo žádný test nemá.
suites() {
	local name="$1" file args=() missing skipped
	shift
	for file in "$@"; do
		grep -q '^func test_' "$file" || { echo "$file nemá žádný test."; return 1; }
		args+=(-a "res://$file")
	done
	XDG_DATA_HOME="$DATA/$name" limited "$SUITES_LIMIT" "$GODOT" --headless --path . -s -d --remote-debug tcp://127.0.0.1:0 \
		res://addons/gdUnit4/bin/GdUnitCmdTool.gd -c "${args[@]}" -rd "res://build/reports/$name" || return 1
	missing=$(comm -23 \
		<(grep -HoE '^func test_\w+' "$@" | sed 's/:func / > /' | sort -u) \
		<(plain "$LOGS/$name.log" | grep PASSED | grep -oE 'tests/\S+ > test_\w+' | sort -u))
	[ -z "$missing" ] || { echo "Tyhle testy neproběhly:"; echo "$missing"; return 1; }
	# Přeskočený test gdUnit vypíše jako splněný.
	skipped=$(plain "$LOGS/$name.log" | grep -B 2 "This test is skipped!" | grep -oE 'tests/\S+ > test_\w+')
	[ -z "$skipped" ] || { echo "Tyhle testy se přeskočily:"; echo "$skipped"; return 1; }
}

exported() {
	mkdir -p build/linux && rm -f build/linux/* build/kuki-*.tar.gz
	limited 240 "$GODOT" --headless --path . --export-release Linux build/linux/kuki.x86_64 &&
		(cd build/linux && XDG_DATA_HOME="$DATA/hra" limited 60 ./kuki.x86_64 --headless -- --smoke-test) > "$LOGS/smoke.out" 2>&1
	local code=$?
	cat "$LOGS/smoke.out"
	[ $code -eq 0 ] && grep -q "SMOKE OK" "$LOGS/smoke.out" && ! grep -qE "$ERRORS" "$LOGS/smoke.out" && packed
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
files=()
for name in "${LONGEST[@]}"; do
	[ ! -f "tests/${name}_test.gd" ] || files+=("tests/${name}_test.gd")
done
for file in tests/*_test.gd; do
	[[ " ${files[*]} " == *" $file "* ]] || files+=("$file")
done
for ((i = 0; i < GROUPS_AT_ONCE; i++)); do
	group=()
	for ((j = i; j < ${#files[@]}; j += GROUPS_AT_ONCE)); do
		group+=("${files[j]}")
	done
	[ ${#group[@]} -eq 0 ] || start "testy-$((i + 1))" suites "testy-$((i + 1))" "${group[@]}"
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
