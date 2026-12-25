# Contributing

Thanks for your interest! Bug reports and ideas are welcome.

## Pull requests and patches

NDooM does not accept contributions of code: pull requests are closed without being merged, and patches
or diffs pasted into an issue are not applied, copied or used as a starting point. Every change is made
from scratch by the maintainer. This keeps the copyright in one hand.

So the most useful report is a description, not a fix: what happened, what you expected, and the steps to
make it happen. A fix that comes from your report is credited to you in the [changelog](CHANGELOG.md).

You are free to change the program in a copy of your own, under the GPL and with a different name: see
[LICENSING.md](LICENSING.md) and [TRADEMARKS.md](TRADEMARKS.md).

## Reporting a bug

Open an [issue](https://github.com/InfinityFactory/ndoom/issues/new/choose) with:

- the version of NDooM, and which WAD you used (`DOOM.WAD` or `DOOM1.WAD`, and its version);
- whether you play the web page or the ROM;
- the browser, or the emulator and its version, or the console and cartridge;
- where in the level, what happened, and what you expected.

**Never attach the ROM, the web page, a WAD or anything else that contains parts of DOOM.** Issues with
such files are edited or deleted.

Reports from real consoles are especially useful: so far the game has been tested only in emulators.

## Working on the code (maintainer notes)

- Run `make` and `make -j4 test` before every change is committed.
- Nothing may be written to video memory while the screen is on: the tests check it.
- No data of DOOM in the repository, not even in pictures.
- Update `README.md` when behaviour changes, and add a line to `CHANGELOG.md`. The version is also in
  `web/page.json`.

## Style

- English for code, comments, messages and docs.
- Keep user-facing messages short and say what to do next.

The code is released under the [GNU General Public License, version 3](LICENSE).
