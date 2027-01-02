#!/usr/bin/env bash
# Vyrobí znovu všechny vlastní obrázky, modely a zvuky hry. Trvá to několik minut.
# Použití: tools/build_assets.sh ../kuratka
set -eu
SOURCE="$(realpath "${1:-../kuratka}")"
cd "$(dirname "$0")/.."
# prepare_pictures musí být první, další skripty z jeho obrázků vycházejí. sharpen_pictures poslední.
for name in prepare_pictures make_logs make_house make_web_props make_nest \
	make_forest_props make_story_props make_wolf_props make_bear_props make_white_feather make_family_feather make_walnut \
	make_ground make_hollow make_plants make_egg make_icons make_flags make_footprint make_title make_chirps sharpen_pictures; do
	echo "$name"
	.venv/bin/python "tools/$name.py" "$SOURCE"
done
for name in build_chick_model build_rainbow_chick; do
	echo "$name"
	blender -b --python-exit-code 1 -P "tools/$name.py" -- "$SOURCE" > /dev/null
done
echo "build_squirrel_model"
tools/build_squirrel_model.sh "$SOURCE"
for name in bear wolf; do
	echo "build_four_legs_model $name"
	tools/build_four_legs_model.sh "$SOURCE" "$name"
done
echo "build_small_animals"
tools/build_small_animals.sh
echo "build_mother_model"
tools/build_mother_model.sh
