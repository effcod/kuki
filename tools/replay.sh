#!/usr/bin/env bash
# Přehraje hru sama a řekne, co je špatně (docs/specs/084-replay.md): čtyři průchody skutečným
# ovládáním, zlobivého hráče a srovnání vzhledu s jinou verzí.
#   tools/replay.sh [--only MAPA] [--against VERZE] [--no-pictures]
# --only MAPA      jen po konec té mapy (meadow, web_meadow, wolf_forest, bear_forest)
# --against VERZE  co vypadá jinak než v téhle značce nebo commitu
# --no-pictures    bez snímků, stačí počítač bez obrazovky
# SCREEN=příkaz, který pustí zbytek řádku na obrazovce o velikosti z prvního argumentu. Bez něj se
# použije xvfb-run. JOBS=kolik her zároveň (2), SEEDS=kolik her zlobivého hráče (12, s --only 6), LIMIT=vteřiny.
# Kódy: 0 v pořádku, 1 něco našel, 2 nešlo to pustit. Jiný vzhled sám o sobě chyba není.
set -u
cd "$(dirname "$0")/.." || exit 2
GODOT="${GODOT:-/home/ubuntu/godot/Godot_v4.8-stable_linux.x86_64}"
JOBS="${JOBS:-2}"; LIMIT="${LIMIT:-400}"
OUT="$PWD/build/replay"; OLD="$PWD/build/replay-old"
ONLY=""; AGAINST=""; PICTURES=yes
usage() { sed -n '4,7p' "$0" >&2; exit 2; }
while [ $# -gt 0 ]; do
	case "$1" in
		--only) ONLY="${2:-}"; [ -n "$ONLY" ] || usage; shift ;;
		--against) AGAINST="${2:-}"; [ -n "$AGAINST" ] || usage; shift ;;
		--no-pictures) PICTURES="" ;;
		*) usage ;;
	esac
	shift
done
# S jednou mapou se zkouší úprava, celou hru přehraje až závěr.
if [ -n "$ONLY" ]; then SEEDS="${SEEDS:-6}"; else SEEDS="${SEEDS:-12}"; fi
case "$ONLY" in "" | meadow | web_meadow | wolf_forest | bear_forest) ;; *) usage ;; esac
if [ -n "$PICTURES" ] && [ -z "${SCREEN:-}" ]; then
	command -v xvfb-run > /dev/null || { echo "Není na čem fotit: nastav SCREEN, nebo přidej --no-pictures." >&2; exit 2; }
fi
[ -z "$AGAINST" ] || [ -n "$PICTURES" ] || { echo "--against bez snímků nejde." >&2; exit 2; }

if [ -n "$AGAINST" ]; then
	commit=$(git rev-parse --verify --short=12 "$AGAINST^{commit}" 2> /dev/null) || { echo "Verze $AGAINST tu není." >&2; exit 2; }
fi

mkdir -p build
exec 9> build/replay.lock
flock -n 9 || { echo "Přehrání v téhle složce už běží." >&2; exit 2; }
TMP=$(mktemp -d)
# Ukončí i hry a obrazovky, které úloha pustila. Samy by běžely dál a psaly do výsledků.
end() { local child; for child in $(pgrep -P "$1"); do end "$child"; done; kill "$1" 2> /dev/null; }
trap 'for job in $(jobs -rp); do end "$job"; done; rm -rf "$TMP"' EXIT
trap 'exit 2' INT TERM
rm -rf "$OUT"; mkdir -p "$OUT"
started=$SECONDS
FAILURE='SCRIPT ERROR|^ *ERROR:|Parse Error|Compile Error|Failed to load'

on_screen() { # VELIKOST příkaz…
	local size=$1; shift
	if [ -n "${SCREEN:-}" ]; then
		"$SCREEN" "$size" "$@"
	else
		xvfb-run -a -s "-screen 0 ${size}x24" "$@"
	fi
}

if [ -n "$PICTURES" ]; then
	on_screen 320x200 true > /dev/null 2>&1 9>&- || { echo "Virtuální obrazovka se nespustila." >&2; exit 2; }
	python3 -c "import PIL" 2> /dev/null || { echo "Chybí knihovna Pillow na skládání snímků." >&2; exit 2; }
fi

# Co se pustilo. Úloha bez JMÉNO.code nedoběhla.
NAMES=()
# play JMÉNO SLOŽKA_HRY VELIKOST|- SKRIPT argumenty…   Pustí se na pozadí, kód je v JMÉNO.code.
play() {
	local name=$1 game=$2 size=$3 script=$4; shift 4
	NAMES+=("$name")
	while [ "$(jobs -rp | wc -l)" -ge "$JOBS" ]; do wait -n; done
	mkdir -p "$OUT/$name" "$TMP/$name"
	(
		export XDG_DATA_HOME="$TMP/$name"
		run=(timeout "$LIMIT" "$GODOT" --path "$game" --fixed-fps 30 --audio-driver Dummy)
		if [ "$size" = - ]; then
			"${run[@]}" --headless -s "$script" -- "$OUT/$name" "$@"
		else
			on_screen "$size" "${run[@]}" --windowed --resolution "$size" --disable-vsync -s "$script" -- "$OUT/$name" "$@"
		fi > "$OUT/$name.log" 2>&1 < /dev/null
		echo $? > "$OUT/$name.code"
	) 9>&- &
}

# Nové soubory a třídy Godot bez importu nezná.
import() { "$GODOT" --headless --path "$1" --import -d < /dev/null > "$OUT/import.log" 2>&1; }

import .
# Skript, který nejde přeložit, by se jinak nikdy neukončil.
for script in tests/replay_walk.gd tests/replay_mischief.gd tests/replay_places.gd; do
	"$GODOT" --headless --path . --check-only -s "$script" > "$TMP/check" 2>&1 < /dev/null
	if grep -qE 'Parse Error|Compile Error' "$TMP/check"; then
		echo "$script nejde přeložit:"; grep -E 'Parse Error|Compile Error' -A1 "$TMP/check" | head -6
		exit 2
	fi
done

# Fotí se jedno kuřátko na počítači a druhé na širokém telefonu, zbylé dva průchody jen hrají.
with() { if [ -n "$PICTURES" ]; then echo "$1"; else echo -; fi; }
play walk-red-easy . "$(with 1280x720)" tests/replay_walk.gd red easy keys $ONLY
play walk-rainbow-hard . "$(with 1600x720)" tests/replay_walk.gd rainbow hard touch $ONLY
half=$(((SEEDS + 1) / 2))
[ "$SEEDS" -lt 1 ] || play mischief-1 . - tests/replay_mischief.gd 1 $half $ONLY
[ "$SEEDS" -lt 2 ] || play mischief-2 . - tests/replay_mischief.gd $((half + 1)) "$SEEDS" $ONLY
play walk-red-hard . - tests/replay_walk.gd red hard touch $ONLY
play walk-rainbow-easy . - tests/replay_walk.gd rainbow easy keys $ONLY

old=""
if [ -n "$AGAINST" ]; then
	play places . 1280x720 tests/replay_places.gd $ONLY
	# Minulá verze se nemění, vyfotí se jednou. Jiný skript nebo mapa jsou jiné snímky.
	old="$OLD/$commit-$(sha1sum < tests/replay_places.gd | cut -c1-8)${ONLY:+-$ONLY}"
	if [ ! -d "$old" ]; then
		mkdir -p "$TMP/old"
		git archive "$commit" | tar -x -C "$TMP/old"
		cp tests/replay_places.gd "$TMP/old/tests/"
		import "$TMP/old"
		play places-old "$TMP/old" 1280x720 tests/replay_places.gd $ONLY
	fi
fi
wait
if [ -n "$old" ] && [ ! -d "$old" ] && [ "$(cat "$OUT/places-old.code" 2> /dev/null)" = 0 ]; then
	mkdir -p "$OLD"; cp -r "$OUT/places-old" "$old"
fi

result=0
walks=0
for name in "${NAMES[@]}"; do
	code=$(cat "$OUT/$name.code" 2> /dev/null || echo "žádný, nedoběhlo to"); log="$OUT/$name.log"
	# Hlášku o nevrácených zdrojích píše Godot při konci skriptu vždycky.
	errors=$(grep -aE "$FAILURE" "$log" | grep -v 'resources still in use' | sort | uniq -c | sort -rn | head -3)
	if [ "$name" = places-old ]; then
		[ "$code" = 0 ] || { echo "MINULÁ VERZE se nedala vyfotit, srovnání není. Výpis: $log"; [ $result = 1 ] || result=2; }
		continue
	fi
	if [ "$code" = 0 ] && [ -z "$errors" ]; then
		[[ "$name" != walk-* ]] || walks=$((walks + 1))
		# Fotka chybějícího místa není pád, ale srovnání ho tiše vynechá.
		[ "$name" = places ] && grep -q 'NÁLEZ' "$log" || continue
	fi
	result=1
	echo "CHYBA $name (kód $code$([ "$code" != 124 ] || echo ", nestihlo se za $LIMIT s")), výpis $log"
	{ grep -a 'NÁLEZ' "$log"; grep -a 'SEMÍNKO' "$log" | grep -v 'v pořádku' ; sed -n 's/.*"trouble":"\([^"]\+\)".*/  \1/p' "$OUT/$name/result.json" 2> /dev/null; [ -z "$errors" ] || echo "$errors"; } | head -8 | cut -c1-220
done
games=$(cat "$OUT"/mischief-*.log 2> /dev/null | grep -a SEMÍNKO | grep -c 'v pořádku')
echo "Průchody: $walks ze 4 v pořádku${ONLY:+ (po konec mapy $ONLY)}. Zlobivý hráč: $games z $SEEDS her v pořádku."
# Pojistka: v pořádku je to, jen když se opravdu všechno dohrálo.
[ "$walks" = 4 ] && [ "$games" = "$SEEDS" ] || result=1
if [ -n "$PICTURES" ]; then
	for name in walk-red-easy walk-rainbow-hard; do python3 tools/replay_sheets.py sheets "$OUT/$name" || [ $result = 1 ] || result=2; done
	if [ -n "$old" ] && [ -d "$old" ]; then python3 tools/replay_sheets.py compare "$old" "$OUT/places" "$OUT/changes.png" || [ $result = 1 ] || result=2; fi
fi
echo "Trvalo to $((SECONDS - started)) s, všechno je v $OUT"
exit $result
