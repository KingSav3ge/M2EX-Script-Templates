# Test runner: try scripts without starting the game

It compiles your scripts with the real Quirrel compiler, the version current M2EX and REX builds use, and plays them for
many turns in a small stand-in campaign. A run of the whole library takes a few seconds.

**It catches** compile errors with their line, reserved words, names used before they are defined, members the game does
not have (`f.settlementCuont`), writes to read-only members, null values, and logic that goes wrong over many turns.

**It cannot tell you** whether a member behaves in the game as it does here, how the interface looks, how battles go, how
fast a script is, or what a saved game keeps. Numbers in the stand-in are made up. Always finish with a test in the game.

## Set up, once

1. You need Python 3.8 or newer and a C++ compiler: Visual Studio or its Build Tools with the C++ workload on Windows, g++
   or clang++ elsewhere.
2. `python tools/test_runner/setup.py` fetches Quirrel's own public source (2.4 MB, one pinned commit, checked) from
   https://github.com/GaijinEntertainment/quirrel and builds a small program from it. Nothing is installed.
3. Let your engine write its list of script members, so the stand-in knows exactly what your build has:

   ```
   M2EX.exe --generate-script-docs <path to this folder>/api
   REX.exe -generate-script-docs:<path to this folder>/api
   ```

   That gives `api/m2/api.d.nut` and `api/rtw/api.d.nut`. Do it again after an engine update. One game is enough; the other
   is skipped. `--api-m2` and `--api-rex` take a copy from elsewhere.

`.build/` and `api/` stay on your PC; git ignores both.

## Run

```
python tools/test_runner/run_tests.py                              both games, every script on, 60 turns, 2 seeds
python tools/test_runner/run_tests.py --as-shipped                 keep the on/off list in script/dlva/scripts.nut
python tools/test_runner/run_tests.py --game medieval2 --seeds 5   one game, more luck
python tools/test_runner/run_tests.py --script D:/my_mod/script    your own copy of the scripts
```

Each line is one run: `ok`, or `FAILED` with what went wrong under it. When a script
fails to run, the reason and the place follow it. `.build/logs` has the full log of each run: first
what the scripts said, then every change they made, with its turn. Compare two logs to see what an edit changed.

`--script` expects this library's loader (`modules/00_compat.nut`) and set folders in that script folder.

## Write a test

Add a file to `tests/`. It is a script like any other: start the stand-in, require your script, change the game, check.
`tests/lib_test.nut` and `tests/succession_guard_test.nut` are examples.

```
let W = require("world.world")
let { check, same } = require("world.testing")
let france = require("dlva.lib").factionByName("france")
require("dlva.shared.succession_guard")

france.d.heir = null        // .d holds the stand-in's own values, past the read-only checks a script meets
W.play(1)
check("an heir is named", getroottable().TRACE.filter(@(l) l.indexof("setAsHeir") != null).len() > 0)
```

A file named `m2_...` runs only for Medieval II, `rex_...` only for Rome.

## What is here

| File | What it is |
| --- | --- |
| `setup.py`, `host.cpp` | Fetch Quirrel, and the small program that runs scripts |
| `run_tests.py` | Reads `api.d.nut`, prepares a copy of the scripts with seeded dice, runs and reports |
| `world/world.nut` | The stand-in game: factions, towns, characters, diplomacy, turns, events |
| `world/vanilla.nut`, `world/units.nut` | The base Medieval II campaign and unit types it is filled with. Put your own lists there for your own map. Rome's scripts are played on the same map |
| `world/play.nut`, `world/commands.nut` | Plays the turns, then tries console commands for rare events |
| `world/engine.nut` | Loads the event engine and the panel kit, for a test of a script that uses them |
| `stubs/` | Empty stand-ins for the interface library |
| `tests/` | One file for each thing worth checking |

Enum values are numbered in order, because `api.d.nut` does not say the real numbers. Use the names, never numbers.
