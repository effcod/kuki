# Kuki: credits and licenses

## The game

Kuki, version 0.2.0
Copyright (C) 2026 effcod

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program.  If not, see <https://www.gnu.org/licenses/>.

The full text of the license is in the file `LICENSE`. The notice above covers the whole game, including
its graphics, sounds and story. The third-party parts listed below have their own licenses.

Source code of this version: https://github.com/effcod/kuki (tag `v0.2.0`).

The pictures and 3D models were made to the author's brief with artificial intelligence tools
(Nano Banana by Google, FLUX.2 klein 4B, TripoSG, Real-ESRGAN) and custom scripts.
The code was written by AI (Claude Code) to the author's brief. All pictures, models and sounds are listed
in the file `assets/catalog.json` in the source code.

## Testers

The game was tested by Juli, Maja and Sima. Thank you!

## Godot Engine

This game uses Godot Engine 4.8, available under the following license:

    Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md).
    Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.

    Permission is hereby granted, free of charge, to any person obtaining a copy
    of this software and associated documentation files (the "Software"), to deal
    in the Software without restriction, including without limitation the rights
    to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
    copies of the Software, and to permit persons to whom the Software is
    furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in all
    copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
    IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
    FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
    AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
    LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
    OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
    SOFTWARE.

Godot includes third-party components (for example FreeType, HarfBuzz, ICU, Mbed TLS, ENet, zlib and libpng).
Their authors and the full license texts are in the file `GODOT_COPYRIGHT.txt`.

Portions of this software are copyright © 1996-2026 The FreeType Project (https://freetype.org).
All rights reserved.

## Font

Baloo 2 (the game title and the names of the chicks)
Copyright 2019 The Baloo 2 Project Authors (https://github.com/EkType/Baloo2)
License: SIL Open Font License, Version 1.1. The full text is in the file `OFL-Baloo2.txt`
(`assets/fonts/baloo2-license.txt` in the source code and in the Android package).
The font stays under the OFL, the GPL does not apply to it.

## Sounds and music

The third-party sounds were released by their authors under CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/).
Attribution is not required, but we thank them:

- Kenney (https://www.kenney.nl), packs “50 RPG sound effects”, “Interface Sounds” and “85 Short music jingles”:
  footsteps, digging, the acorn, the step stone, finding a worm and the jingles, parts of the sounds of the wolf's bite,
  the bear's stomp, the twig, the trap, the beehive, the log and the camera.
- lindseysewell, “COTTAGECORE” (https://freesound.org/people/lindseysewell/sounds/512929/):
  music in the meadow, with the silence at the end cut off.
- Spring Spring, “Birds and Wind - Ambient”
  (https://opengameart.org/content/birds-and-wind-ambient-birds-wind-and-synth): birds and wind in the meadow.
  The CC0 license of this recording has so far been verified only indirectly.
- schots, “angry tiger” (https://commons.wikimedia.org/wiki/File:439280_schots_angry-tiger.wav):
  the wolf's growl, the bear's grumble and roar, modified.
- Joseph Sardin, “Ronflements” (https://commons.wikimedia.org/wiki/File:Joseph_Sardin_-_Ronflements.oga)
  and “Pas dans les feuilles” (https://commons.wikimedia.org/wiki/File:Joseph_Sardin_-_Pas_dans_les_feuilles.ogg):
  the bear's snoring and the rustling of leaves, modified.
- SpaceJoe, “lock 1 close” (https://commons.wikimedia.org/wiki/File:342618_spacejoe_lock-1-close-lock-3.wav)
  and “lock 3 open” (https://commons.wikimedia.org/wiki/File:342706_spacejoe_lock-3-open-lock-3.wav):
  the click of the lock and the camera shutter, modified.
- Komiku, album “Animal Summer Music Camp” (https://archive.org/details/komiku-animal-summer-music-camp),
  tracks “Run ! Because !” and “Sleepy time, good night !”: music of the chase and of the ending, modified excerpts.

All other sounds (the chicks' peeping, the squirrel, the mouse, the frog, hatching, the sounds in the house, tapping, the wolf's whining,
barking and howling, the mother's clucking, the bees, the whistle, the fishing rod and the fish, losing and gaining a heart)
are our own, made by scripts.

## Development tools (not part of the released game)

- gdUnit4, Copyright (c) 2023 Mike Schulze, MIT license: tests.
- Blender, Python, NumPy, SciPy and Pillow: making the models, pictures and sounds.
