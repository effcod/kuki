#!/usr/bin/env python3
"""Stáhne CC0 nahrávky, ze kterých make_forest_sounds.py skládá zvuky, a ověří jejich otisky.

Použití: python3 tools/fetch_forest_sounds.py cílová-složka
Balíček Kenney „50 RPG sound effects“ (CC0) už je v temp/zvuky/rpg, jeho web automatické stahování odmítá.
"""
import hashlib
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

TARGET = Path(sys.argv[1])
COMMONS = "https://commons.wikimedia.org/wiki/Special:Redirect/file/"
CAMP = "https://archive.org/download/komiku-animal-summer-music-camp/Komiku - Animal Summer Music Camp - "
FILES = {
    "commons/439280_schots_angry-tiger.wav": (COMMONS + "439280 schots angry-tiger.wav", "497b4584308d85e2ba96c1e4281413bf2e6e72c831f73a6ce1646657bcee7f66"),
    "commons/Joseph_Sardin_-_Ronflements.oga": (COMMONS + "Joseph Sardin - Ronflements.oga", "ef79ee67aa3c16ea00e8f56c7305363e285d33512a92e757e3e4f9f79f5c1ddd"),
    "commons/Joseph_Sardin_-_Pas_dans_les_feuilles.ogg": (COMMONS + "Joseph Sardin - Pas dans les feuilles.ogg", "1b6c71c06a681a94be73caa542980dc46cc6e5060fffc5443ed5adf966811498"),
    "commons/342706_spacejoe_lock-3-open-lock-3.wav": (COMMONS + "342706 spacejoe lock-3-open-lock-3.wav", "d5dee36eeed4906245455c2c1457195074499523761959bd3c0f415c9b763860"),
    "commons/342618_spacejoe_lock-1-close-lock-3.wav": (COMMONS + "342618 spacejoe lock-1-close-lock-3.wav", "fa7a6382e7b534e356615153608bc51d3471f0c4c45c40aafd2f7e730c51bdf3"),
    "komiku-camp/03.flac": (CAMP + "03 Run ! Because !.flac", "3b4a907f5810e5c03a5d280ff1f7af5be6399543ddca76d9c37fc65f9befff7b"),
    "komiku-camp/34.flac": (CAMP + "34 Sleepy time, good night !.flac", "5de631b0efc6ac37ad16819799f693c92560ab7124e9bdf1fd5bed6632281919"),
}

for name, (url, digest) in FILES.items():
    file = TARGET / name
    if not file.exists():
        file.parent.mkdir(parents=True, exist_ok=True)
        address = urllib.parse.quote(url, safe=":/")
        request = urllib.request.Request(address, headers={"User-Agent": "game-sound-research/1.0 (generic script)"})
        file.write_bytes(urllib.request.urlopen(request, timeout=180).read())
        time.sleep(5)
    same = hashlib.sha256(file.read_bytes()).hexdigest() == digest
    print("v pořádku" if same else "JINÝ OBSAH", name)
