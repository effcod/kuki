#!/usr/bin/env bash
# Postaví podepsané APK a zkontroluje, že v něm je, co má být. Projekt už musí být naimportovaný (./verify.sh).
# Potřebuje ANDROID_HOME, JAVA_HOME a klíč v proměnných GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER a _PASSWORD.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/home/ubuntu/godot/Godot_v4.8-stable_linux.x86_64}"
PACKAGE="io.github.effcod.kuki"
TEXTS=(LICENSE CREDITS.md licenses/GODOT_COPYRIGHT.txt assets/fonts/baloo2-license.txt)
for name in ANDROID_HOME JAVA_HOME GODOT_ANDROID_KEYSTORE_RELEASE_{PATH,USER,PASSWORD}; do
	[ -n "${!name:-}" ] || { echo "Chybí proměnná $name."; exit 1; }
done

fail() {
	echo "✗ $1"
	exit 1
}

version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
apk="build/android/kuki-$version-android.apk"
mkdir -p build/android && touch build/.gdignore && rm -f build/android/*
# S prázdným nastavením si Godot vezme cesty k Javě a SDK z proměnných a nastavení editoru nechá být.
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
XDG_CONFIG_HOME="$work" timeout -k 10 600 "$GODOT" --headless --path . --export-release Android "$apk" 2>&1 | tee "$work/log"
if grep -qE 'SCRIPT ERROR|^ *ERROR:' "$work/log"; then
	fail "Export vypsal chybu."
fi

tools=$(find "$ANDROID_HOME/build-tools" -mindepth 1 -maxdepth 1 | grep -vE 'rc[0-9]*$' | sort -V | tail -n 1)
"$tools/aapt2" dump badging "$apk" > "$work/badging"
"$tools/apksigner" verify --print-certs "$apk" > "$work/certs" || fail "Podpis nesedí."
unzip -Z1 "$apk" > "$work/files"
grep -E "^(package|minSdk|targetSdk|native-code)" "$work/badging"
grep "certificate SHA-256" "$work/certs"
grep -q "^package: name='$PACKAGE' versionCode='[0-9]*' versionName='$version'" "$work/badging" || fail "Nesedí název balíčku nebo verze."
grep -q "^application-label:'Kuki'" "$work/badging" || fail "Nesedí jméno hry."
if grep "uses-permission" "$work/badging"; then
	fail "Hra nemá chtít žádné oprávnění."
fi
if grep -q "application-debuggable" "$work/badging"; then
	fail "Hra je sestavená pro ladění."
fi
for text in "${TEXTS[@]}"; do
	unzip -p "$apk" "assets/$text" | cmp -s - "$text" || fail "V balíčku chybí nebo nesedí $text"
done
if grep -E "^assets/(addons|tests|tools|build|temp)/" "$work/files"; then
	fail "V balíčku jsou soubory, které do hry nepatří."
fi
echo "✓ $apk, $(du -m "$apk" | cut -f 1) MB"
