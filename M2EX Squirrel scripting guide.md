# M2EX and REX Squirrel scripting guide

By KingSav3ge (T!DEMARCH Studios). First written 18 December 2026, rewritten 25 December 2026, when the examples were run in
both games. This guide covers Quirrel (Squirrel) scripting for M2EX (Medieval II) and REX (Rome): how scripts load, what each
game offers, the traps found so far, UI scripts and worked examples. It is universal: anything specific to one mod is only an example.

Each fact carries how sure we are:

| Tag | Meaning |
| --- | --- |
| Proven | Seen working (or failing) in a real launch, in a log line or a playtest. |
| Documented | Stated by the generated reference. Very likely, not yet exercised by a mod. |
| Limit | A ceiling or failure seen in testing or stated by the engine. |
| Open | Unknown. A console test is suggested. |

A row without a tag was checked against the engine or its generated reference on 25 December 2026, but not necessarily
seen in a game. "Proven" facts dated 25 December come from test runs of the 24 December release in both games.

## 1. Overview

- Each engine runs two VMs: **Quirrel 4.41** (a stricter Squirrel dialect) and **LuaJIT 2.1** with an EOP-compatible
  skin. This guide is about Quirrel. The Lua skin keeps EOP's spelling; the Squirrel API is designed in house and is
  not a rename of it.
- M2EX and REX share one scripting system, but they do not offer the same calls. M2 has 221 trigger events and Rome has 263,
  plus 37 engine hooks each. A few modules exist in one game only (section 12).
- Branch on `::scripting.port()` (`"medieval2"` or `"romans"`), never on whether some accessor happens to exist.
- The full list of calls is `api.d.nut`, which the engine writes itself. Get the one that fits your version by running
  `M2EX.exe --generate-script-docs <folder>` (or `REX.exe -generate-script-docs:<folder>`) from a full game install. The clean
  M2EX download has no base data and stops at the banner database.
- That folder holds, for each game, `api.d.nut` (Quirrel declarations with empty bodies, so editors can index it; the game never
  loads it), `eop.lua` (the same for Lua), and one page per type under `squirrel/` and `lua/`. Look a call up there, or try it with
  `sq` in the console, before you rely on it.

## 2. Setup and load order

### Plugins and the overlay

A Squirrel plugin declares itself with `script/manifest.nut`:

```squirrel
return { name = "my_mod", entry = "main", apiVersion = 1 }
```

The engine looks for a manifest in **every** overlay scope. The base game ships one (`name = "base"`), and a mod may
ship its own in its `script/` folder. They load **base first, then the mod** (Proven, both games).

- **A plugin entry is pinned to its own scope.** Your `entry` is read from your mod folder only and is a separate
  module from any other plugin's entry of the same name. `entry = "main"` is safe even though the base game uses it.
- **Every other file resolves through the overlay, highest scope first.** A mod that ships `script/ui/ledger.nut`
  replaces the base copy for everyone, including the base game's own `require`. To replace one part of the base UI,
  ship just that file at the same path. No manifest is needed.
- **The root table is shared and last-writer-wins.** Two plugins that both publish `::myTools` do not merge. Prefix
  every root name you publish.

### Files that start the base script world

The base `main.nut` does one thing: it loads the loose modules. No script console window ships today, so
`::scripting.scriptConsole` only reads the player's preference.

| File | Role |
| --- | --- |
| `script/manifest.nut` | The base plugin (`name = "base"`, `entry = "main"`). |
| `script/main.nut` | The base entry. Requires every module under `script/modules/`. |
| `script/modules/*.nut` | Loose modules. Required once, in name order, on the first `campaignMapLoaded` or `battleTick`. A module that fails to compile logs `script: MOD FAILED [modules.<name>]` and the rest still load. |
| `script/ui/main.nut` | The daRg HD UI entry. Its return value is the layer under the native UI; `gui_scene.setOverlayRoot(...)` sets the layer over it. |
| `script/ui/tools.nut` | Draws script tools' windows, registered in `::uiTools` (section 7). |
| `script/ui/lib.nut` | Helpers for UI scripts: `px`, `text`, `image`, `button`, `panelBox`, `scrollBox`. |

An engine update can replace the shipped `main.nut` and `ui/*.nut`. Re-check any change you made to them after each
update, or better, ship your changes as overlay files or from your own plugin.

### Engine phases

1. **ProcessInit.** `pluginLoad` fires once each entry script has loaded. No game yet.
2. **DataBuild.** Databases are read. `unitDbParsed` (old alias `gameDbsRead`) fires after export_descr_unit. This
   is the right place to add unit types (`::units["clone"]`, `::units.createFromFile`).
3. **Main menu.** `gameInit`.
4. **New campaign.** `newGameStart` (button pressed, nothing loaded), then `newGameLoaded` (world built). Loading a
   save skips both; the `GameReloaded` trigger is that path's signal.
5. **Running.** `campaignMapLoaded`, `turnChanged`, triggers and ticks.

**What works before a campaign starts.** In your plugin's entry file, and in `pluginLoad`, `unitDbParsed`, `gameInit` and
`newGameStart`:

| Ready | Not there yet |
| --- | --- |
| `::events`, `::scripting`, `::units`, `require` | `::persistent` |
| `::game.modName()`, `modPath()`, `pluginPath()`, `expansion()` | Every other `::game` call |

Using a missing one throws "script table is not available in this phase" (Proven, both games). One exception hides itself:
`"myKey" in ::persistent` answers `false` at that point instead of throwing, so it does not tell you whether data was saved.
`::units` is there from the start but empty (`count()` is 0) until `unitDbParsed`. The same goes for a custom battle with no
campaign, where loose modules load on the first battle tick. They appear just before `newGameLoaded` in a new
campaign, or while a save loads. Nothing can be written while the game is being saved.

Your script's own variables outlive a campaign: loading another save empties `::persistent` but not your caches. Clear
them on `unloadCampaign`.

### Plugin or loose module?

| | Your own plugin (manifest + entry) | A file in `script/modules/` |
| --- | --- | --- |
| Lives in | Your mod's `script/` folder | `script/modules/` in your mod, or in the game folder, where every mod shares it |
| Runs under other mods | No | Only from the game folder. There it **does**, unless gated |
| Sees build-phase hooks | Yes: `pluginLoad`, `unitDbParsed`, `gameInit`, `newGameStart`, `newGameLoaded` | No: modules load on the first campaign map |
| Can add unit types | Yes | Too late: it works with a warning, but the buildings file has been read, so no recruitment line can name the new type |
| Status | Proven in both games, 25 December | Proven |

Prefer a plugin for new work. A loose module must **self-start at require time**: read state at once, then register
handlers. A module that waits for an early hook loads and never runs. `campaignMapLoaded` fires again after every
battle, so guard one-time work. A loose module also misses the first `GameReloaded` after the game starts, because that
fires before the map opens (Proven on Medieval II; a plugin does see it); self-starting covers it.

A loose module can also be a folder: `script/modules/my_mod/main.nut` loads, and it can `require` the other files beside
it. A file at `script/modules/my_mod/ui/ledger.nut` replaces the base `script/ui/ledger.nut`; the log says `module override`,
or `module override IGNORED` if another file wins.

### Gating loose modules to one mod

This matters for modules in the game folder. The public script templates ship `script/modules/00_compat.nut` as their only loose module. It checks
`::game.modName()` against a `MOD` setting, asks `::scripting.port()` which game is running, and requires every module
of that game's set (`script/m2ex/` or `script/rex/`) with `::scripting.listModules(prefix)`. Failures log as
`[COMPAT] MOD FAILED [m2ex.<name>]`. Set `MOD` in `script/dlva/scripts.nut` and it loads nothing under any other mod. Copy that pattern if you must ship loose
modules; `docs/load_modules_for_one_mod.md` has a smaller check for modules of your own. A module shipped on its own
should also check `::game.modName()` at the start of each handler.

## 3. Quirrel language and pitfalls

Most failures below stop the **whole module** from compiling, so one slip silences every feature in the file.

### Basics you will use

- `local x = 1` is a mutable local; `let x = 1` cannot be reassigned (the shipped UI uses `let`).
- Root names are reached with `::`. Create one with `<-`: `::myMod <- {}`. Add a new table slot with `<-` too:
  `t.key <- value`. Plain `=` only assigns to a slot that exists.
- Null-safe access: `o?.field` and `o?.field ?? fallback`.
- Short lambdas: `@(x) x + 1`. Variadic handlers: `function(...) {}` or `@(...) work()`.
- Libraries come from `require`: `local format = require("string").format`, `require("math").rand`. In the UI:
  `require("daRg")`, `require("frp")`, `require("game.ui")`, `require("ui.lib")`.

### Pitfalls

| Pitfall | What happens | Do this |
| --- | --- | --- |
| `base` is reserved | As a name, parameter **or table key** (`{ base = 1 }`) the module fails to compile. Simple checkers miss the key case. | Never use `base`. Use `baseValue`, `core`, `floor`. |
| `type` is the built-in `type()` | `local type` does not compile. A parameter named `type` compiles but hides `type(x)` inside that function. As a table key it is fine. | Use `kind`, `typeName`, `cat` for variables. |
| `clone` and `class` are keywords | `::units.clone(...)` and `::Enum.StackSortKey.class` do not compile. | `::units["clone"](...)`, `::Enum.StackSortKey["class"]`. |
| No `array.push`, no `#` comments | `push` throws; a line starting with `#` does not compile. | `append`, `//`. |
| No hoisting | Calling a local function above its definition fails. | Define helpers first, callers after. |
| No `.find` | Strings and arrays have `.indexof()`. `.find()` throws, and inside a `try` it fails silently. | `s.indexof(x) != null`. |
| `delete` is refused | `delete t[k]` stops the module compiling. | `t.$rawdelete(k)`. |
| Unknown names are compile errors | A bare `format(...)`, `rand()`, `min()` or `max()` is refused at compile time. A test harness that supplies its own `format` hides the fault. | Import each with `require`. Run `freevars.py --strict`. |
| No root `::campaign` | `::campaign.x` throws. Inside a `try` that hides errors, it just seems to do nothing. | `::Campaign.current()` or `::game.campaign()`, then check `.isOpen`. |
| Methods read as fields | `f.aiStats` is the function itself, so maths on it or comparing it throws. | `f.aiStats()`. Check the reference for `function` vs field. |
| Errors inside `try` vanish | A wrong member name inside `try {} catch (e) {}` never shows. | Log in every `catch`. |
| Comparison stored and tested on one line | In builds from before 2026-12-24, `local a = x > 3, b = a ? 1 : 0` leaves `a` wrong with no error. Fixed in the 24 December release. | Use one `local` per line if your script must run on older builds. |
| Root names collide | `::name <- value` is last-writer-wins across all plugins. | Prefix every root name. |

### Calls whose shape surprises people

- `::game.runScriptCommand(cmd, args)` takes **two** strings: `runScriptCommand("set_religion", "x catholic")`. One
  string always throws. A refused command returns `false` rather than throwing, so compare with `false`.
- `::game.runConsoleCommand(verb, args)` returns the console's **text** (or `""`), never true or false. Confirm the
  effect in game state (example 4).
- `rename_faction` wants a comma: `rename_faction <faction>, "Name"`. Writing `Faction.displayName` is simpler.
- `change_population_religion` takes the **faction**, the faith to give **to**, percent, then the faith to take **from**:
  `runScriptCommand("change_population_religion", "england pagan 50 catholic")` turns half of England's Catholics pagan. Leave the last one out to use the
  faction's own faith.
- `UnitType.setOwnership(factionId, owned)` wants the faction **id**. A Faction object raises no error and does
  nothing. Read it back with `hasOwnership`.
- `Faction.hasSeaAccess` read false for every faction in older builds. In the 24 December release it works: true for 18 of
  20 factions on Medieval II's map and 20 of 21 on Rome's, the same numbers as factions with a port (Proven). For older
  builds, test the faction's settlements for `hasPort`, or their regions' `seaConnectedCount`.
- `Settlement.recruitmentOptions()` logs "unit ownership does not allow this" for every banked unit the owner cannot
  field. Walk `recruitPool(i)` and test `UnitType.hasOwnership` first.
- A `Settlement` has `tileX`/`tileY`; `x`/`y` belong to characters, forts and ports.
- `::game.faction(i)` is **slot**-indexed. For the player's Faction object use `::game.localFaction()`; for an id use
  `Campaign.factionById(id)`.

## 4. Reaching the game

Objects are **generation-counted handles**. A reference to something that has died reads `valid = false` and every
other member reads null, never an error. Holding one is safe; check `.valid` before you act on it. After
`unloadCampaign` every reference you hold is dead.

### Entry points

| Root | What it gives you |
| --- | --- |
| `::Campaign.current()`, `::game.campaign()` | The campaign singleton, valid for the whole process. Check `.isOpen`. |
| `::Battle.current()` | The running battle, or null. |
| `::game` | Factions by slot, `localFaction()`, religions, cultures, climates, text, event counters, the campaign-script bridge, log, mod path and name, save and load, and the engine rule setters. |
| `::stratMap` | Regions, settlements, tiles, pathfinding, camera, `hoveredTile`, `secondarySettlements` tuning. |
| `::units`, `::buildings`, `::vnv`, `::mounts`, `::rebels`, `::campaignDb`, `::difficulty` | Databases. Edits are live and **not saved**. |
| `::battle`, `::battle.selection` | Battle helpers: recent battles, side strength, the player's selection and orders. |
| `::events` | `on(name, handler)`. An unknown name throws, so a typo is caught at load. |
| `::persistent` | Tables saved inside the campaign save (section 6). |
| `::options` | HD UI features (`hdFeature`, `failHdFeature`), army max size, HUD switches. |
| `::mapText`, `::mapImages`, `::fbx`, `::sound` | Text and pictures on the campaign map, models loaded while the game runs, sound. |
| `::ui`, `::ui.hud`, `::ui.events` | Reading and driving the native UI; the HUD hooks; the event message stack. |
| `::scripting` | `port()`, `apiVersion()`, `engineVersion()`, `devBuild`, `scriptConsole`, `listModules(prefix)`, `setTextTable(key, value, table)`. |
| `::syslog` | Capture `system.log.txt` lines into script: `start()`, `poll()`, `pending()`, `stop()`. |

### Factions

- Visit every faction with `Campaign.factionByOrder(i)` (turn order) or `::game.faction(i)` with
  `::game.factionCount()` (slots). Ids are a fixed space and the count shrinks as factions die. `factionById(id)` and
  `isExistingFaction(id)` address by id.
- `Campaign.factionByName(name)` is documented (null for an unknown name). An early report called it unreliable, but
  that test used the non-existent `::campaign`. **Open**: prove it with one `sq` line before you depend on it.
- The player: `::game.localFaction()`, `::game.localFactionId()`, or `Faction.isPlayerControlled` (1 or 0).
- Readable and writable: `money` (writes are not booked to any category), `kingsPurse` (M2 only), `displayName`,
  `religionId`, `capital`, `leader`, `heir`, `aiLabel`, `aiTroopPersona`, `aiBuildingPersona`, `aiFrozen`, colours.
- Actions: `spawnArmy`, `createCharacter`, `createFort`, `createWatchtower`, `foundSettlement(x, y, name, level,
  castle, secondary)`, `splitArmy`, `setStandingTowards`, `setMilitaryAccess`, tile visibility, `setBannerFrom`
  (saved), `economyAt(turnsAgo)`, `rankingAt(turn)`, `projectedIncome`.
- Masks such as `neighbourFactionMask` hold 32 bits. Past id 31 use the per-id calls (`isNeighbourFaction(other)`).

### Diplomacy and war

- `Campaign.diplomacyWith(idA, idB)` takes faction **ids**. `checkStance(relation, a, b)` and `setStance(relation, a, b)`
  take Faction **objects** and an `::Enum.DiplomaticRelation` value (`war`, `peace`, `alliance`, `suzerain`, `trade`), not a stance number. The numbers
  you read back are: 0 allied,
  100 suspicious, 200 neutral, 400 hostile, 600 war. `setStance` with `trade` **toggles**. Prefer `setStance` over
  writing the stance number, which skips the message, the ally cascade and the AI reaction.
- `Campaign.setForeverWar(a, b, on)` locks a pair at war; enabling declares war at once. `isForeverWar` reads it. Both
  take Faction objects; `marriageCount(idA, idB)` takes ids.
- `Army.attackPrevented` (saved) forbids a stack from starting a battle, siege or blockade. It still fights when
  attacked, and a stack split off it inherits the ban.

### Regions, settlements, tiles

- `::stratMap.region(id)`, `regionCount()`, `findRegion(name)`, `findSettlement(name)`, `tile(x, y)`,
  `::game.tileRegionId(x, y)`.
- Region: `faction` (writing it runs the real capture), `displayName` (saved), `settlement`, `settlementX/Y`,
  `isSea`, `roadLevel`, `farmingLevel`, `harvestSuccess`, `famineThreat`, `mercenaryPool`,
  `setHiddenResource(name, on)` (not saved), `hasHiddenResource`, `religionHistory`.
- Settlement: `changeOwner(faction, convertGarrison)`, `createBuilding(levelName)` (instant and complete),
  `destroyBuilding`, `hasBuildingLevel`, `religion` / `setReligion`, population and its thresholds, `governor`,
  queues (`removeQueuedConstruction`, `removeQueuedRecruitment`), `setRecruitPool`, `upgrade()`, `rioting`,
  `siegeTurnsRemaining`.
- Tile: `regionId`, `settlement`, `groundType`, `hasRoad`, `battleSite`, `landmarkName`, `setGroundType`,
  `setClimate`, `setDevastationLevel`.

### Characters

- `Character` is the figure on the map: `x`, `y`, `army`, `movementPoints`, `moveTo`, `relocate`,
  `movementDigest(...)` (what it can reach and at what cost), agent `order*` calls, `switchFaction`, `select`, `kill`.
- `CharacterRecord` is the lasting record, including the dead, wives, children and characters off the map: names,
  `age`, attributes, traits, ancillaries, `children()`, `birthChild`, `marryWife`, `setAsHeir`, labels.
- `Campaign.findCharacterByLabel(label)` finds dead and off-map characters too.

### Units, buildings, traits

- `UnitType`: stats per slot with setters, `displayName`, costs, `soldierCount`, projectile and attack-flag setters,
  `setOwnership(factionId, owned)` for per-faction grants (Proven in both games) and `setEraOwnership` (M2). Grants survive recalculation,
  but existing recruit pools are not rebuilt. `::game.setIgnoreRecruitmentOwnership(true)` relaxes the check.
- Bonus vs cavalry is `spear_bonus_N`, N from 0 to 63 (`light_spear` gives half); bonus vs armour is the `ap` flag, which
  halves armour. Both are readable and settable.
- `::buildings`: capabilities, recruit pools, costs, build times, names, faction masks, `createChain`,
  `setNoDestroy`, `addRecruitPool(level, unitIndex, initial, gainPerTurn, max, experience, retrainOnly, condition)`. Edits apply to every settlement at once.
- `::vnv`: trait and ancillary records, shared by every holder. `::game.setAncillaryLimit(n)` (default 8, max 127).

### Calendar, counters, messages, bridge

- `Campaign.year` (writable; moves the date, not the turn), `season` (0 winter to 3 autumn), `timescale` (years per
  turn), `startYear`, `turnNumber` (starts at 0; can be moved forward only, and the date does not follow). There is no turn number on `::game`. Never hard-code turns per year.
- Two counter namespaces: event counters (`Campaign.getEventCounter` / `setEventCounter`, or `::game.eventCounter` /
  `setEventCounter`) and campaign-script counters (`Campaign.getCounter` / `setCounter`, the `declare_counter`
  family; `counters()` lists them). Both return null for a counter that does not exist, which differs from 0. Writes
  fire campaign-script monitors.
- Messages: `::game.showHistoricEvent(picture, title, body)`; `Campaign.raiseEvent(picture, title, body, isChoice,
  x, y, factionIds)`. With `isChoice` (M2 only) the answer bumps `<picture>_accepted` or `<picture>_declined`. The yes and
  no buttons need a layout that plain Medieval II does not have: see example 2.
  If every id in `factionIds` is invalid, the message goes to all factions, so check the ids first.
  The two answer counters are shared by picture, so keep **one** open player choice per picture. `::ui.events` reads and
  drives the message stack.
- Campaign-script bridge: `::game.runScriptCommand(cmd, args)` (one command, no if, while or monitor),
  `::game.runConsoleCommand(verb, args)`, `::game.evaluateCondition(line)`.
- Movement: `::game.setGroundMoveCost(groundType, cost)` counts for the whole map, not per region.
- Text: `::game.text`, `stratText`, `setText`, `setStratText`, `::scripting.setTextTable(key, value, table)`. These
  replace existing keys only and are not saved. New keys go in the text files.

### AI

- `aiTurn` hands over a writable `FactionAi` for the turn. `calculateLtgd` exposes the long-term goal director:
  `policy` (0 intense war to 4 survive), naval invasion targets, and `attitudeTowards(id)` with `invadePriority`, `wantsPeace` and `defendType`.
- `setProductionControllers` exposes `setBuildBias(capability)` and `setRecruitBias(unitCategory)`.
- `calculateUnitValue` rescores unit strength for AI recruiting and odds, not autoresolve.
- The campaign command `set_ai_personality` is retired and does nothing. Set `Faction.aiLabel` (M2) to switch a faction's
  descr_campaign_ai_db entry.

## 5. Events and hooks

Register with `::events.on(name, handler)`. Handlers run in protected calls: an error is logged with a traceback and
the game goes on. The full list per game is in the generated `squirrel/events.md`.

**Trigger events** are the vanilla campaign and battle triggers, spelled without "on" (`FactionTurnStart`,
`CharacterTurnStart`, `SettlementTurnStart`, `GeneralCaptureSettlement`, `BuildingCompleted`, `GameReloaded`,
`EventCounter` and the rest). The handler gets one payload; read fields by name (`e.faction`, `e.character`,
`e.settlement`). A field the event does not carry reads null.

**Engine hooks** pass their own arguments:

| Hook | When | Notes |
| --- | --- | --- |
| `pluginLoad` | Entry script loaded, no game yet | Plugins only. Most of `::game` is not there yet (section 2). |
| `unitDbParsed` (`gameDbsRead`) | EDU read, nothing derived yet | Plugins only. The right place to add unit types: the buildings file is read next. |
| `gameInit` | Main menu reached | Plugins only. |
| `newGameStart`, `newGameLoaded` | New campaign started, world built | Not fired for a loaded save. |
| `campaignMapLoaded` | Every time the strat map opens, including after each battle | Re-stamp models; guard one-time work. |
| `turnChanged(turn)` | A new campaign turn | Proven. |
| `campaignTick`, `battleTick` | Many times a second | `campaignTick` runs about 10 times a second while you play, and much faster while the AI factions move (Proven). Keep the work tiny or count ticks. |
| `aiTurn`, `calculateLtgd`, `setProductionControllers` | AI decision points | Borrowed writable views that die when the handler returns. |
| `calculateUnitValue` | AI scores a unit type | Return a value or null. |
| `fortificationLevel`, `selectWorldpkgdesc` | Siege equipment; battle settlement package (M2) | Return an override or null. `fortificationLevel` returns `(level, isCastle)`, and only the level is used. |
| `characterDied`, `characterSwitchFaction`, `factionDied` | Before the change lands | The reference is live inside the handler only. |
| `clickAtTile`, `characterClicked` | Player clicks on the map | `characterClicked` fires first. |
| `createSaveFile`, `loadSaveFile` | Save written or loaded | Embed whole files in the save (section 6). |
| `exitToMenu`, `unloadCampaign` | Leaving the campaign | Drop caches after `unloadCampaign`. |
| `startSiege`, `endSiege`, `spawnArmy`, `factionSymbolSelect`, `removeFromBuildingQueue`, `removeFromUnitQueue`, `religionUnrestBonus`, `religionUnrestDistribution`, `loadingFonts`, `deviceLost`, `deviceReset` | See the events page | Arguments are listed there. |
| `draw` | Each frame, inside ImGui | The only place ImGui calls are legal. |

The load signal for a saved game is the **`GameReloaded` trigger**, not `newGameLoaded`. Re-apply anything not saved
on `GameReloaded` and on `campaignMapLoaded`.

## 6. State, saving and reload safety

### `::persistent`

- Saved inside the campaign save. A namespace is just a key you choose: two plugins that choose the same one share it, so
  put your mod's name in it.
- Holds numbers, text, true/false, null, tables, arrays and object references. A reference reads null after loading if its
  object is gone. Functions and classes are dropped, and so are references, tables or null used as table **keys**.
- Limits: the outer key must be text; 100,000 entries and 16 MiB per namespace; 64 levels deep; 1 MiB per string. A
  namespace over the entry or size limit is saved **empty**, with a line in the log.
- Key by id (`"f" + faction.id`, region id, building index), never by object. Record indexes of database types are
  stable across save and load on the same data files.
- `game.reloadScripts()` and `script_reload` carry `persistent` across: a candidate pair of VMs is built and only
  swapped in on a clean load. Read "After `script_reload`" in section 11 first: event handlers do not all come back.
- Pattern: a `root()` that returns `::persistent.<ns>`, falls back to a volatile table if persistent is unavailable,
  and fills missing default keys on every call, so old saves upgrade themselves.
- For state too large for persistent, `createSaveFile` returns paths to files you wrote; they are embedded in the
  save and handed back to `loadSaveFile`, which must read them at once (they are deleted afterwards).

### Not saved: re-apply on load

Unit ownership grants, unit display names and stats, trait and ancillary edits, `Region.setHiddenResource`, colours,
ground move costs, replaced text, building database edits.

Saved: `Region.displayName`, `Faction.setBannerFrom`, `Army.attackPrevented`, money, counters, character and
settlement state.

### Reload safety

- **Randomness is saved.** `require("math").rand` continues from the save, so a reload alone gives the same roll. Do not call
  `srand`: it breaks that.
- **Roll once, store the roll.** Any other draw in between still changes the result. Anything random that matters is rolled once and saved, so a reload cannot re-roll it.
- **Step per turn, not per event.** Remember the last `turnNumber` handled and skip it if you see it again. For work done
  every year or season, count turns with `timescale` (years per turn; Rome reads 0 and is always half a year).
- **Detect change by comparison.** Store last turn's values and compare, instead of trusting that an event fired exactly
  once.
- **Pay once.** Write `f.money = f.money + n` once. Never retry a payment through a second route.

There are no per-region counters. Keep per-region state in persistent keyed by region id. To gate EDB buildings per
region, toggle a hidden resource and re-apply it on load (Documented).

## 7. UI

| System | Use it for | Notes |
| --- | --- | --- |
| daRg (`require("daRg")`, `script/ui/`) | New UI | The shipped HD HUD runs on it. Retained components, rebuilt only on change. |
| `::UI` (SqUI) | Scripts already written for it | Removed on 2026-11-04 and restored alongside daRg on 2026-12-04. Nothing shipped uses it. |
| ImGui (`draw` event) | Debug panels | Only legal inside a `draw` handler. |

Native UI can be read (`::ui.element(name)`, `cardManager()`, scrolls) and repositioned, not created.

Change the game from a click or key handler only. A change made while the interface is being built or updated each frame is
refused, with a line in the log.

### Drawing a window with daRg

A gameplay script cannot draw daRg components itself. It registers a **tool** in the root table `::uiTools`, and the
shipped `script/ui/tools.nut` requires the tool's UI module and draws what it returns (example 5):

```squirrel
::uiTools.myTool <- { module = "ui.my_tool", ctl = myController }
```

- `ui/my_tool.nut` returns `function(ctl) -> component`. It is called again for every new scene, for example after a
  resolution change. Make `Watched` state inside it, and keep whatever must outlive the scene in `ctl`.
- Tools draw over the native UI. Add `layer = "under"` to draw beneath it.
- In the classic UI the scene runs only while a tool keeps it: `require("game.ui").hud.keepScene(true)`.
  `hud.screen()` reads `"none"` there, so do not gate a tool on it.
- `require("ui.lib")` has the shipped helpers. Sizes go through `px()`, which scales from a 1080p layout.
- `script/ui/art.nut` holds each game's art paths. Read them from there instead of hard-coding one game's files.
- A mod adds a font by shipping `data/descr_font_db_ex.txt` with a `face` and a `font` line.

`::UI` still has calls daRg scripts may want, such as `UI.tileToScreen(x, y)`.

### The shared framework in the public templates, `require("ui.dlva")`

`script/ui/dlva/` and `script/dlva/` in this repo hold one UI framework for both games, built on daRg alone, which does what `::UI`
did. It was run with an engine build that already contains it and has some extra UI calls. That build isn't released yet; on a
released engine a missing call returns a fallback and logs once, but we haven't run it there.

```squirrel
let { theme, draw, widgets, game, settings } = require("ui.dlva")
```

| Module | Gives |
| --- | --- |
| `ui.dlva.theme` | Colour tokens, fonts, sizes. Per-port values come from `ui/art.nut`; a mod can set `::dlvaUIArt`. `theme.with(overrides)` gives one window its own look. |
| `ui.dlva.draw` | Boxes, frames, lines, images, nine-slice, text, vector canvas, progress bars, the shipped shaders, render targets, masks, clipping, transforms. |
| `ui.dlva.widgets` | Layout, buttons, checkboxes, toggles, sliders, steppers, text input, scroll areas, popups, menus, tooltips, selects, tables, trees, tabs, windows, modals, drag and drop, shortcuts. |
| `ui.dlva.game` | The game's own UI behind one facade. A missing call returns a fallback and logs once. `game.has(cap)` says what this port has. |
| `ui.dlva.settings` | A settings page built from a table of items. |
| `ui.dlva.scrolls` | Settlement, army, mercenary and battle report panels. |
| `ui.dlva.input` | Held keys and mouse buttons, chords, the mouse wheel, the clipboard and a per-frame hook. |
| `ui.dlva.movie` | Video inside a window. It needs the engine's `game.ui.movie`; without it the fallback picture shows. |

The gameplay side (`script/dlva/`) gives you:

- `::dlvaUIReg`: map context menu entries (middle click), tooltip lines, settings pages, windows, panels, the dev
  overlay.
- `::dlvaMap`: map tints, map text, banners and models.
- `::dlvaModel`: plain data for settlements, armies, units and mercenary pools.
- `::dlvaBattle`: a post-battle report for both sides.

The classic UI starts the interface scene only once something is registered. Any framework file can be replaced by a
mod shipping one at the same path.

To dock a window into a scroll slot, use `widgets.gamePanel`. `theme.fontNamed(name)` finds a font your mod added in
`data/descr_font_db_ex.txt`.

**Example: a map menu entry and a settings page**

Run in both games on 25 December with that engine build: the settings page opened, and the menu entry appeared for a
town and ran without an error. It was called from a script, not with a real middle click.

```squirrel
if ("dlvaUIReg" in getroottable()) {
    ::dlvaUIReg.mapMenu(function(ctx) {        // middle click on the campaign map
        if (ctx.settlement == null) return null
        return [{ label = "Open settlement panel", onClick = @() ::dlvaUIReg.openPanel("settlement", ctx.settlement) }]
    })
    ::dlvaUIReg.settings({ id = "my_purse", title = "Purses", store = root(),   // see below
        items = [{ type = "bool", id = "warn", label = "Warn when a realm drops to one town" }] })
}
```

`root()` is from example 1 in section 10. `store` is read once, so register the page again on `campaignMapLoaded` or it
keeps writing to the last save's table.

### The panel bundle

`script/dlva/panels/` holds campaign panels that run on both games: ledger, realm, court, ambitions, vassals, goods and more. The
README says how to switch the whole set on. A mod can ship its own `script/dlva/panels_config.nut` (which panels) and
`script/dlva/panels/art.nut` (its art; the default draws plain frames).
`sq ::dlva_panels_status()` lists what loaded.

### The panel kit

The public script templates add a small immediate-mode layer, `::dlvaUI.kit`, drawn through daRg on the overlay. Its code is
the same for both ports; each port's `00_panel_kit.nut` only fills `::dlvaUIArt` with that game's art and caps.

```squirrel
::dlvaUI.kit.register({ id = "my_ledger", name = "Ledger", title = "Realm Ledger", icon = "tab_ledger", order = 9,
    draw = function(area) { local k = ::dlvaUI.kit; k.label("Towns", area.x, area.y, area.w, 28, 16) } })
```

`draw` uses immediate calls (`label`, `para`, `button`, `tabRow`, `bar`, `checkbox`, `stepper`, `scrolled`, `feed`,
`card`, `image`, `nine`). A screen can give `view = function(ctx)` instead, returning a daRg component; require daRg
inside `view`, not at the top of the module. Change state from a click through `k.pending.append(fn)`, not inside
`draw`. Ask `kit.has("finance")` where the two games differ. In the classic UI the scene runs only while something
holds it (`hud.keepScene(true)`), and `hud.screen()` reads `"none"` there, so gate map code on `hud.campaignMap()`.

## 8. Shared helpers in the public templates

The scripts in this repo build on four shared services. Copy what a script lists under NEEDS, and rename the `dlva` prefix, the
`::persistent` names and the console commands to your own.

| File (in `script/m2ex/` and `script/rex/`) | Root name | Gives you |
| --- | --- | --- |
| `00_panel_kit.nut`, with `script/dlva/panel_kit.nut` and `script/ui/panel_kit_renderer.nut` | `::dlvaUI`, `::dlvaUI.kit` | Panels on the daRg overlay (section 7). |
| `01_event_engine.nut` | `::dlvaInc` | A quarter clock, receipts, saved tables, choice cards, a chronicle, news, promises. |
| `02_options.nut` | `::dlvaOptionOn(id)` | Player switches for optional scripts, saved with the campaign, on one panel page. |
| `03_customs_engine.nut` | `::dlvaCustoms` | A data-driven rules engine for faith or culture customs. |

**Event engine (`::dlvaInc`)**

- **Clock.** `quarter()` counts quarter years from the turn counter and `timescale`. `label(q)` gives text such as "1180 summer",
  `tpy()` is turns per year, and `covers(s)` says whether this turn spans season `s`.
- **Quarterly work.** `onQuarter(fn)` runs `fn(q)` once per new quarter, never twice after loading a save.
- **Receipts.** `once(key)` is true exactly once per save. `done(key)` checks without spending it.
- **Saved table.** `store(name, defaults)` returns a persistent table with missing defaults filled in.
- **Choice cards.** `handle(kind, { accept = fn, decline = fn, ai = fn })` registers a kind of card. `ask(kind, factionId, title,
  body, data)` queues one: an AI owner answers at once through `ai(data)`; a player sees one card at a time, at most one a quarter,
  and an unanswered card takes its default next quarter. The buttons need the layout in example 2.
- **Chronicle and news.** `chronicle(text, regionId)` records a dated line. `news(title, text, partyIds, regionId)` also shows a
  message when the player is a party.
- **Promises.** `promise(kind, debtor, creditor, dueQ, terms)` and `settlePromise(id, kept)`. Keeping or breaking one moves the
  creditor's standing.
- **Lookups.** `factions()`, `factionById(id)`, `player()`, `isPlayer(f)`, `alive(f)`, `regions()`, `region(nameOrId)`, `fname(f)`,
  `townName(s)`.
- Console: `sq ::dlva_inc_probe()`. Log prefix `[INC]`.

**Options.** Add a row `[id, title, description]` to `OPTIONS`, then ask `if (!::dlvaOptionOn("id")) return` before your script acts.
Everything is on until the player switches it off.

## 9. Engine facts, limits and save traps

### Save-breaking traps

These two have broken real saves. Check every script for them.

| Trap | What happens | Do this |
| --- | --- | --- |
| Renaming `UnitType.name` | The internal name is the key the save stores. Saves fail to load. | Change `displayName` only. The same goes for trait and ancillary internal names. |
| A fleet on an ocean tile outside any sea region | The save fails to load with "Why is this ship not in a sea region?", then loops on "sea route handle is still active". | Only move or spawn fleets onto tiles whose region `isSea`. Fix map gaps in map_regions. |

### Limits

| Item | Limit | Notes |
| --- | --- | --- |
| Character age | Set by the mod | `max_age` (default 120) and `max_age_before_death` (127) in `descr_campaign_db.xml`; `descr_ex.txt` on Rome. |
| Children per couple | 4, up to 255 | `max_number_of_children` in `descr_campaign_db.xml`; on Rome `max_num_children` in `descr_ex.txt`. |
| Soldiers per unit | 1-600 | The full range is on by default: a unit with 300 men in the EDU gets 300 (Proven on M2). A mod only needs to set it to make the range smaller. `::game.setUnitSizeRange` cannot do that today, an engine fault: the range is read while the EDU loads, and `::game` lacks the call then. EOP-Lua's `M2TWEOP.setEDUUnitsSize(min, max)` in `onPluginLoad` does it (Proven on M2: with a maximum of 200, the same unit got 200). |
| Watchtower range | 0-64 tiles | `::game.setWatchtowerRange(tiles)`. |
| Ancillaries per character | 127 | `setAncillaryLimit(n)`, default 8. |
| Unit types | Add them in `unitDbParsed` | `::units["clone"](baseIndex, key)` (new type `<base>_<key>`) and `createFromFile` in `unitDbParsed`. |
| Factions | `max_factions N` | In the mod's `data/descr_ex.txt`. Every faction still needs its descr_sm_factions, descr_strat, banner, text and win-condition entries. |
| Faction masks | 32 bits | Use the per-id calls. |
| Settlement garrison | One army per tile | Extra stacks sit on top and log a warning. |
| New text keys | Not creatable | Text setters replace existing keys only. |

Building chains past 128 and EDU records past 510 have loaded without error. M2TWEOP cap calls
(`setReligionsLimit`, `setBuildingChainLimit`, `unlockWeaponLimit`, `setTextureCacheSize`, `setMercsScroll*`) are
no-ops: there is no cap to lift.

### Hardcoded rules (M2)

- The Pope and crusades belong to `catholic`; jihads to `islam`.
- EDCT is parsed before EDAN, so traits must not name ancillaries; use `HasAncType`.
- A character with a trait named `immortality` does not die of old age.
- M2EX falls back to the vanilla packs for missing files, never to Kingdoms.

### Data-file switches

Engine settings live in `descr_caps_ex` (enhanced features a mod can turn on by default) and `descr_toggles_ex`
(player toggles such as HD terrain), not in the cfg. In `mods/<mod>/data/descr_caps_ex.txt` set only the keys you
need:

```
; Without this every .sd.xml sprite sheet is ignored (logos, HUD pages).
sprite_format  xml
; Without this Options > Extended Options stay locked, the HD interface included.
enable_file_toggles  true
```

In `mods/<mod>/data/descr_ex.txt`:

```
max_factions <N>
; lets descr_strat start factions as vassals (client_of <master>)
client_status_enable true
```

## 10. Worked examples

These use base-game names. Replace the mod folder, persistent namespace, log prefix and data with your own.

Examples 1 to 5 and 7 were run in a real campaign on 25 December 2026, with the 24 December release and a small test mod:

| Example | Medieval II | Rome |
| --- | --- | --- |
| 1. Stipend | Works: paid once per turn, and not again after loading a save | Works on a new campaign and at the next turn. Loading a save was not tried |
| 2. Player choice | Works for both answers, once the event layout has the buttons (see there) | Does not apply: no yes or no cards |
| 3. Unit grant | Works, also after loading a save | The grant works with a Roman faction and unit |
| 4. Start a war | Works. An unknown faction is refused | Works. Two allies (Julii and Brutii) stayed at peace, and the function said so |
| 5. Small window | Draws. Clicking Close was not tried | Draws, with the `keepScene` line |
| 7. New unit type | Works: named, priced, recruitable, and still there after loading a save | Works with `"roman peasant"`. Recruiting it was not tried |

### 1. A self-starting module with saved state, once per turn

```squirrel
// script/modules/my_purse.nut - a stipend for one-town realms, once per turn.
local P = "[PURSE] "
local MOD = "my_mod"          // your mod folder, in small letters
local NS = "myModPurse"       // your persistent namespace
local STIPEND = 500
local DEFAULTS = { lastTurn = -1 }

local function log(m) { println(P + m) }

local function root() {
    if (!(NS in ::persistent)) ::persistent[NS] <- {}
    local s = ::persistent[NS]
    foreach (k, v in DEFAULTS) if (!(k in s)) s[k] <- v     // older saves gain new keys
    return s
}

local function step() {
    if (::game.modName().tolower() != MOD) return
    local c = ::Campaign.current()
    if (!c.isOpen) return
    local s = root()
    if (c.turnNumber <= s.lastTurn) return     // already done this turn
    s.lastTurn = c.turnNumber
    for (local i = 0; i < c.factionCount; i++) {
        local f = c.factionByOrder(i)
        if (f == null || !f.valid || f.name == "slave") continue
        if (f.settlementCount == 1) {
            f.money = f.money + STIPEND      // pay once, one route only
            log(f.name + " +" + STIPEND)
        }
    }
}

try { step() } catch (e) { log("first step failed: " + e) }   // self-start
::events.on("turnChanged", function(...) { try { step() } catch (e) { log("step failed: " + e) } })
::myModPurseProbe <- function() { log("last turn " + root().lastTurn) }
log("loaded")
```

Examples 2, 3 and 4 go below example 1 in the same file: they use its `log()`, and example 2 uses its `root()`. A name
that is missing stops the whole file.

### 2. A player choice through event counters (M2)

```squirrel
local PIC = "my_mod_loan"     // event picture, also the counter prefix
local function counter(n) { local v = ::Campaign.current().getEventCounter(n); return v == null ? 0 : v }

// Add to DEFAULTS in example 1: open = false, yes = 0, no = 0
local function offerLoan(f) {
    local s = root()
    if (s.open) return                       // one open choice per picture
    s.open = true
    s.yes = counter(PIC + "_accepted")
    s.no = counter(PIC + "_declined")
    ::Campaign.current().raiseEvent(PIC, "A loan is offered",
        "Bankers offer 2000 florins now, to be repaid with 2500.", true, -1, -1, [f.id])
}

local ticks = { n = 0 }
local function poll() {
    local s = root()
    if (!s.open) return
    if (counter(PIC + "_accepted") > s.yes) {
        s.open = false
        local f = ::game.localFaction()
        if (f != null) f.money = f.money + 2000
    } else if (counter(PIC + "_declined") > s.no) {
        s.open = false
    }
}
::events.on("campaignTick", function(...) {
    if (++ticks.n % 5 != 0) return           // hot hook: check about twice a second
    try { poll() } catch (e) { log("poll failed: " + e) }
})
```

`offerLoan(f)` does nothing until you call it, for example from `step()` with `::game.localFaction()`.

**The buttons need a layout (Proven).** Medieval II's own `descr_event_images.txt` has no place for them: the message shows only
a tick, and pressing it counts as neither answer, so `open` stays true for good. The Kingdoms campaigns have the buttons
(`docs/accept_decline_cards.md` shows the whole entry). If your
mod's file came from plain Medieval II, or you have none, copy it into your mod's `data` folder and add this to the
`historic_event` entry, after its `multistring` line and inside `format`:

```
condition
{
	true
	{
		group center 8
		{
			accept	right
			decline	left
		}
	}
	false
	{
		group center 8
		{
			spacer 1
		}
	}
}
```

If there is no picture with the name in `PIC`, the game shows one of its own.

The event engine's `ask` and `handle` (section 8) do all of this for you, with AI answers and a queue.

Rome has no accept/decline cards. There, show a notice and take the answer on a panel page.

### 3. A unit grant that survives loading

```squirrel
local GRANTS = [["scotland", "Peasant Archers"]]   // faction name, EDU type

local function applyGrants() {
    local c = ::Campaign.current()
    if (c == null || !c.isOpen) return
    for (local i = 0; i < c.factionCount; i++) {
        local f = c.factionByOrder(i)
        if (f == null || !f.valid) continue
        foreach (g in GRANTS) {
            if (f.name != g[0]) continue
            local ut = ::units.get(g[1])
            if (ut == null) { log("no unit " + g[1]); continue }
            ut.setOwnership(f.id, true)          // the id, not the Faction
            if (!ut.hasOwnership(f.id)) log("grant refused: " + g[1])
        }
    }
}

try { applyGrants() } catch (e) { log("grants failed: " + e) }
::events.on("campaignMapLoaded", function(...) { try { applyGrants() } catch (e) { log("grants failed: " + e) } })
::events.on("GameReloaded", function(e) { try { applyGrants() } catch (x) { log("grants failed: " + x) } })
```

### 4. Start a war and check that it happened

```squirrel
local function byName(name) {
    local c = ::Campaign.current()
    for (local i = 0; i < c.factionCount; i++) {
        local f = c.factionByOrder(i)
        if (f != null && f.valid && f.name == name) return f
    }
    return null
}

local function startWar(nameA, nameB) {
    local c = ::Campaign.current()
    local war = ::Enum.DiplomaticRelation.war
    local a = byName(nameA)
    local b = byName(nameB)
    if (a == null || b == null) { log("no such faction: " + nameA + " or " + nameB); return false }
    if (!c.checkStance(war, a, b)) c.setStance(war, a, b)
    if (c.checkStance(war, a, b)) return true
    log(nameA + " and " + nameB + " are not at war")     // an alliance can block it
    return false
}
```

`Campaign.setForeverWar(a, b, true)` keeps the two at war. Where only a console command does the job, use
`::game.runConsoleCommand(verb, args)` once and check the game afterwards the same way. Do not try a second route if the first
seems to fail: for money or new units it could pay twice.

### 5. A small window through `::uiTools`

```squirrel
// script/modules/my_panel.nut - registers the tool.
if (!("uiTools" in getroottable())) ::uiTools <- {}
::uiTools.myPanel <- { module = "ui.my_panel", ctl = { title = "Purses" } }
require("game.ui").hud.keepScene(true)       // needed in the classic UI, and on Rome in our test
```

```squirrel
// script/ui/my_panel.nut - draws it.
let { px, text, button, panelBox, Watched } = require("ui.lib")
let style = { fill = 0xE0201810, border = 0xFFB09060, borderWidth = 1, radius = 4 }

return function(ctl) {
  let open = Watched(true)
  return @() {
    watch = open
    children = !open.get() ? null : panelBox(style, 40, 200, 320, 120, { children = [
      text(ctl.title, { pos = [px(12), px(10)] })
      button({ x = 236, y = 84, w = 72, h = 26, label = "Close", onClick = @() open.set(false) })
    ] })
  }
}
```

`ui.tools: myPanel loaded from ui.my_panel` in `system.log.txt` says it was found. The button draws as plain text without a box;
give it a style of your own if you want one.

### 6. A panel page on the panel kit

This one needs the templates' panel kit. It was only checked against the kit's code, not run on its own.

```squirrel
// below example 1, in the same file
local function drawPurses(a) {
    local k = ::dlvaUI.kit
    k.text("Purses", a.x + 16, a.y + 8, 17, k.C.gold)
    k.label("Realms with one town get a stipend each turn.", a.x + 16, a.y + 40, a.w - 32, 24, 14, k.C.body, -1)
    if (k.button("Show log", a.x + 16, a.y + 80, 140, 34, true, "Write the last turn paid to system.log.txt", false, "purseLog"))
        k.pending.append(function() { ::myModPurseProbe() })
}
if ("dlvaUI" in getroottable())
    ::dlvaUI.kit.register({ id = "my_purse", name = "Purses", title = "Purses", tip = "Stipends for small realms",
        icon = "tab_ledger", order = 50, draw = drawPurses })
```

### 7. A mod plugin that adds a unit type

```squirrel
// mods/<my_mod>/script/manifest.nut
return { name = "my_mod", entry = "main", apiVersion = 1 }
```

```squirrel
// mods/<my_mod>/script/main.nut - runs after the base plugin, from this mod's scope only.
::events.on("unitDbParsed", function(...) {
    local ut = ::units["clone"](::units.indexOf("Peasants"), 1)   // new type "Peasants_1"; on Rome use a Roman type
    if (ut == null) { println("[MYMOD] clone refused"); return }
    // The new type has no owner yet: see below.
    ut.displayName = "Town Militia"
    ut.recruitCost = 200
})
```

A cloned type belongs to nobody, and faction ids are out of reach in this hook. Grant it once the campaign is open, as in
example 3 with `["scotland", "Peasants_1"]`. `createFromFile` avoids this: it uses the file's own `ownership` line.

To be recruitable, the type also needs a recruit line in `export_descr_buildings.txt`. That file is read after this hook, so the
line can name `Peasants_1` (Proven on M2: the pool showed up in the towns that qualified).

`system.log.txt` says `loading Squirrel plugin 'my_mod'` when the plugin is found, and `script_status` writes the list of what
loaded to the same log.

## 11. Testing, debugging and lint tools

Check a script with the lint tools before every install, then prove it on a throwaway save with the console.

### Lint tools (`tools/` in this repo)

| Tool | Catches |
| --- | --- |
| `quirrel_pitfalls.py FILE.nut` | `base` as a name or key, `.find(`, `delete`, `::campaign.`, one-string `runScriptCommand`, `hasSeaAccess`, writes to a unit type's `.name`, local functions called above their definition. |
| `nut_lint.py FILE.nut` | Unbalanced brackets, unterminated strings, names called but never defined. |
| `freevars.py [--strict] FILE.nut` | Names never declared in the file, which Quirrel refuses at compile time. |

`tools/test_runner` goes further: it compiles scripts with the real Quirrel compiler and plays them in a stand-in campaign,
without the game. The three tools above are not real parsers and
miss `clone`, `push`, `local type` and early `::game` calls, so a clean result is not proof. The final word is the engine's: a
failed module shows in `system.log.txt`. `quirrel_pitfalls.py` still flags `hasSeaAccess`, which only matters for older builds.

### In game

- `println` and `::game.log` write to `system.log.txt`. Give each module its own prefix so you can grep it.
  `::syslog` lets a script read the log back.
- Console: `sq <line>` runs Squirrel in the live VM, `lua <line>` the same for Lua, `script_reload` rebuilds the VMs
  from disk. The old ones stay if a plugin entry fails, and the HD interface stays off until a reload works.
- **After `script_reload`, loose modules are not running** until the campaign map opens again (load a save or fight a battle),
  and a broken loose module does not stop the reload. `game.reloadScripts()` does the same. Proven on Medieval II: the saved
  data stayed, a plugin's handlers ran, and the stipend of example 1 was not paid at the next turn.
- **On Rome, do not reload scripts in a campaign you care about.** The log says "reload OK", but afterwards no event handler runs
  at all, a plugin's included (Proven, 25 December). This is an engine fault, not a mistake in your script. Restart the game
  instead.
- For quick edits use `script_run <file.nut>`, which runs one file in the
  live game. `script_status` answers "script runtime: up" and writes which plugins loaded to the log.
- Give each module a probe: `sq ::myModPurseProbe()` dumps its state to the log.
- Scripts that give AI orders should start in a log-only dry run until switched on.
- The game is closed only when `system.log.txt` ends with its shutdown lines.

### Checklist before you ship

- [ ] Shipped as a plugin in your mod, or gated to your mod if it is a loose module
- [ ] Branches on `::scripting.port()` where M2 and Rome differ
- [ ] Self-starts at require time if it is a loose module
- [ ] No `base` or `clone` as a name or key, no `local type`; no `.find`, `delete` or hoisting
- [ ] `format`, `rand`, `min`, `max` imported with `require`
- [ ] Every `catch` logs; every root name is prefixed
- [ ] State in its own `::persistent` namespace, keyed by ids, no null keys, no functions
- [ ] Unsaved edits re-applied on `campaignMapLoaded` and `GameReloaded`
- [ ] Periodic work keyed to `turnNumber`; random rolls stored; turns per year never hard-coded
- [ ] Unit renames through `displayName` only; fleets never placed outside sea regions
- [ ] One open player choice per event picture
- [ ] Hot hooks do almost nothing per call
- [ ] New UI built on daRg, not `::UI`
- [ ] Lint tools pass; tested on a throwaway save

## 12. M2EX and REX differences

| Area | M2EX (Medieval II) | REX (Rome) |
| --- | --- | --- |
| `::scripting.port()` | `"medieval2"` | `"romans"` |
| Trigger events | 221 | 263 |
| Port-only modules | `animations`, `campaignVoice`, `unitAudio` | none |
| Religion | Religions, crusades, jihads, papacy | Beliefs (`descr_beliefs.txt`) and `religionUnrest`; no crusades, jihads or papacy |
| Choice events | `raiseEvent(..., isChoice, ...)`, with the layout in example 2 | No accept/decline cards |
| `script_reload` | Plugins keep running, loose modules wait for the map | No event handler runs afterwards (engine fault) |
| King's purse | `Faction.kingsPurse` | Reads 0: add to the treasury instead |
| Castles, recruitment pools, AI labels | Yes | No |
| Read 0 or null, or refuse a write | None | `Faction.religionId`, `aiLabel`, `aiFrozen`, `setBannerFrom`, `setStandingTowards`; `Campaign.timescale`, `marriageCount`; `Region.religionHistory`; `Settlement.recruitPool`, `setRecruitPool`; `::game.setAncillaryLimit`; `findCharacterByLabel`; the `isChoice`, `x` and `y` arguments of `raiseEvent` |
| Wonder names | `Tile.landmarkName` is empty | `Tile.landmarkName` |

Rome's classic text script language (`campaign_script`) is separate from the VM.

## 13. Sources

- The API files the engine writes, and the scripts that ship with it.
- This repo (KingSav3ge/M2EX-Script-Templates): `README.md`, `M2EX-NOTES.md`, `docs/`, `tools/`. Credits are in `CREDITS.md`.
- Launch logs and playtest notes from Deus Lo Vult: Ascendance, November to December 2026, and the test runs of 25 December.

## 14. What changed since the 18 December version

- Rome is covered, and loose modules can also live in your mod's own `script/` folder.
- A plugin in your mod's folder is now the recommended way, proven in both games.
- `change_population_religion` had its two faiths the wrong way round. `set_ai_personality` is retired. Ages and children are set by the mod.
- `setUnitSizeRange` can't be used from Squirrel today. `clone` must be written `::units["clone"]`.
- The stipend example counts turns instead of quarters, and the loan example says which layout it needs. The console example gave
  way to a check on the game itself, because its second route could repeat a change.
- `hasSeaAccess` works in the 24 December release. After `script_reload`, handlers don't all come back.

Still to try in a game: loading a save on Rome, clicking the button of example 5 and the map menu example with the mouse, and
recruiting a cloned unit on Rome.
