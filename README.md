# DooN

DooN (short for DooNES) is a port of DOOM to the NES. It has the first level (E1M1): its real map, with
slanted walls, floors and ceilings at their own heights, doors and lifts, the light of each room, monsters
that wake up, chase and shoot, barrels, objects, six weapons, the status panel, music and sounds. It is a
6502 program in a 1 MB ROM, for the MMC5 mapper.

DooN was formerly called NDooM.

The engine draws the view point by point. It is slow: with the processor of a real NES an image takes
one to three seconds. An emulator can speed the processor up, and from 16 times on the game is playable.

**No part of DOOM is in this repository or in its releases: you need your own copy.** The build reads
your `DOOM.WAD` and makes a ROM and a web page for you alone. Please never share them. This is also why
there are no ready-made ROMs and no pictures of the game here.

## Build

You need [cc65](https://cc65.github.io) and Python 3 with NumPy and Pillow. On a Mac with
[Homebrew](https://brew.sh):

```sh
brew install cc65
python3 -m venv .venv && .venv/bin/pip install numpy pillow
```

Put your `DOOM.WAD` (the whole game, version 1.9) in a folder named `data`, then:

```sh
make PY=.venv/bin/python
```

It takes less than a minute and writes two files:

- `dist/doon.html`: a single page with the ROM and the [jsnes](https://github.com/bfirsh/jsnes)
  emulator inside. Open it in a browser.
- `dist/doon.nes`: the ROM, for other emulators: see [In FCEUX](#in-fceux).

The shareware `DOOM1.WAD` works too, but it has no plasma gun and no BFG: the game then has four
weapons.

## Play

| | Web page | Controller |
|---|---|---|
| Walk and turn | Arrow keys | D-pad |
| Sidestep | Shift + left/right | B + left/right |
| Fire | F or Enter | A |
| Open doors, press switches, start over when dead | Space | Start |
| Next weapon | C | Select |
| Choose a weapon | 2 to 7 | |
| All the weapons | K | Select + Start |
| Speed of the processor | Q | |

On the page, press Q until the speed is x16 or x32.

The chain gun and the rocket launcher lie where the level has them for games with more players. The
plasma gun and the BFG are not in this level: only the trick that gives all the weapons has them.

### In FCEUX

The web page is the easy way. To play the ROM in an emulator of your own, use
[FCEUX](https://fceux.com): it can add enough speed. It needs two settings, and without both the game is slow:

- 16000 more scanlines for each frame, which make the processor about 60 times faster. The window of the
  options stops at 999, so the number goes in the settings file;
- a cheat, which tells the ROM to use that time to send more tiles to the screen.

These commands put both in a folder of their own, away from the settings you may already have, and start
the game. Run them in the folder of the project, after the build:

```sh
mkdir -p dist/fceux/cheats
printf 'SDL.OverClockEnable = 1\nSDL.PostRenderScanlines = 16000\nSDL.NewPPU = 0\n' > dist/fceux/fceux.cfg
printf '04f5:18:Speed\n' > dist/fceux/cheats/doon.cht
fceux --config-dir dist/fceux dist/doon.nes
```

On a Mac, `brew install fceux` gives the `fceux` command. If the screen stays black, close FCEUX and start
it again: at times version 2.8.1 stops while it starts. The buttons are those of the controller, in the
table above; FCEUX shows and changes their keys in its options.

Images per second while turning, measured in FCEUX 2.8.1 for Mac:

| Added scanlines | Without the cheat | With the cheat |
|---|---|---|
| 0 (a real NES) | 0.9 | do not use it |
| 1000 | 2.7 | 4 |
| 8000 | 5.3 | 18 |
| 16000 | 5.9 | 26 |

If your computer cannot keep up, try 8000. Never use the cheat without added scanlines: it breaks the
picture. The settings file is the one of FCEUX for Mac and Linux; the version for Windows was not tried.

### In other emulators

The game also runs in other emulators, but only one that can be overclocked makes it playable. Look for the
option that adds scanlines **before** the NMI, and leave at 0 those after it, which break the picture.
Mesen 2.1.1 runs it correctly, but its options stop at 1000 more scanlines: about 3 images per second.

An emulator needs the MMC5 with 32 KB of writable memory for tiles and 64 KB of RAM on the cartridge, which
the NES 2.0 header of the ROM declares. The game was not tested on a real console.

## How it works

- The converters in `tools/` read map, pictures, music and sounds from the WAD and turn them into tables
  for the 6502. Nothing is drawn or composed again by hand.
- The view follows the tree of the map from near to far. Each wall is clipped and projected, and for each
  of the 104 columns the engine keeps the strips to draw.
- The view is 208 x 128 points. Each image is made twice, first the even points and then the odd ones, in
  tiles in writable memory, and sent to the screen a few at a time while the previous image stays there.
- The NES has four palettes of four colours for the background. Every other colour is a mixture of dots, chosen in
  a colour space close to the eye. The MMC5 gives each square of 8 x 8 points a palette of its own.
- The weapon in the hand is made of sprites, and does not wait for the images: it moves, like music and
  sounds, 60 times a second.
- Monsters, weapons, doors and lifts follow the rules and the times of DOOM.
- The page corrects what jsnes lacks for this cartridge, and can run the processor faster while screen and
  sound keep their time: see `engine/emulator.mjs`.

| Path | Contents |
|---|---|
| `engine/` | The program, in 6502 assembly. `main.s` puts everything together; `view.s` draws the walls, `mind.s` moves the monsters |
| `engine/emulator.mjs` | Corrections and speeds for the emulator of the page |
| `tools/pixels.py` | Map, pictures, palettes, panel, and what can be seen from where |
| `tools/things.py`, `tools/tints.py` | Monsters and objects, and how their colours become NES palettes |
| `tools/guns.py`, `tools/sound.py` | Weapons in the hand; music and sounds |
| `tools/wad.py` | Reads the WAD |
| `tools/page.py`, `web/` | The web page and the emulator |
| `test/` | Plays the ROM without a screen (Node) |

`make -j4 test` (needs Node) has a bot walk from the start of the level to the exit, and checks that the
program never writes to video memory while the screen is on.

## Known limits

- One level and one skill, medium. The sergeants belong to the hard one, so they are missing.
- No title screen, no menu and no screen at the end: the game starts in the level, and the exit switch starts
  it over.
- No fist and no chainsaw.
- The player walks through monsters and barrels. Monsters do not hurt each other, their shots do not touch
  the barrels, and doors close on them without stopping.
- At the speed of a real NES monsters move at about half speed: an image lasts longer than they can think ahead.
- A square of 8 x 8 points has one palette: around monsters and objects some points of the wall or of the
  floor have the wrong colour.

## Contact

- Bugs, questions and ideas: [open an issue](https://github.com/InfinityFactory/doon/issues/new/choose).
- Security problems: see [SECURITY.md](SECURITY.md).
- This and the other projects of Infinity Factory: [infinityfactory.dev](https://infinityfactory.dev).

## License

Copyright (c) 2026 Infinity Factory.

- **The code of DooN** is free software under the [GNU General Public License, version 3 only](LICENSE).
- **jsnes**, the bundled emulator: [Apache License 2.0](web/vendor/jsnes-LICENSE).
- **DOOM** is not covered by these licences and is not included. The files you build contain parts of it.

[LICENSING.md](LICENSING.md) has the details. Bug reports and ideas are welcome; pull requests and patches
are not accepted: see [CONTRIBUTING.md](CONTRIBUTING.md). What changed in each version is in
[CHANGELOG.md](CHANGELOG.md).

DOOM is a trademark of id Software LLC. NES is a trademark of Nintendo. This project is not affiliated
with or endorsed by either of them.
