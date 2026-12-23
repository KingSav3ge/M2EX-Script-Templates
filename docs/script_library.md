# Writing a script on the shared helpers

`script/dlva/lib.nut` holds the helpers all scripts in this repo use. They work on Medieval II and Rome, so a script
written on them runs in both games. Take only the ones you need, by name.

## A small complete script

This gives realms with one town 300 florins a turn. Save it as `script/dlva/shared/small_gift.nut`:

```squirrel
// ============================================================================
// dlva/shared/small_gift.nut
//
// Realms with one town get a little money each turn.
//
// SETTINGS
//   On or off, or log only: "small_gift" in dlva/scripts.nut.
//   GIFT: florins a turn.
// ============================================================================
let { addMoney, alive, catcher, fname, isRebel, listen, logger, mode, towns } = require("dlva.lib")
local log = logger("[GIFT] ")
local missed = catcher("[GIFT] ")
local LIVE = mode("small_gift") == "on"

// ======================================================================== MODDER DATA
local GIFT = 300
// ==================================================================== END MODDER DATA

listen("FactionTurnStart", function(e) {
    try {
        local f = e.faction
        if (f == null || isRebel(f) || !alive(f) || towns(f).len() != 1) return
        if (LIVE) addMoney(f, GIFT)
        log((LIVE ? "" : "would give ") + fname(f) + " " + GIFT)
    } catch (err) { missed(err) }
})
log("loaded")
```

Then:

1. Add `script/m2ex/small_gift.nut`, and `script/rex/small_gift.nut` for Rome, each with one line:
   `require("dlva.shared.small_gift")`
2. Add `small_gift = "log",` to `RUN` in `script/dlva/scripts.nut`. Set it to `"on"` when the log looks right.

## Errors

Call `missed(e)` in every `catch`. An empty `catch` hides a misspelt name for good. `missed` prints an error once when it
names something the engine doesn't have, and counts all the others. `sq ::dlva_missed()` lists them with a count.
`VERBOSE = true` in `script/dlva/errors.nut` prints every one.

## The helpers

`f` is a faction, `r` a character's record, `town` a settlement. Where it matters, "or null" means check for it.

**Logging and settings**

| Helper | What it does |
| --- | --- |
| `logger(prefix)` | A `log(text)` function with your prefix |
| `catcher(prefix)` | A `missed(error)` function for `catch` blocks |
| `warner(prefix)` | A `warn(key, text)` function that prints once per key |
| `mode(id)` | `"on"`, `"off"` or `"log"` from `dlva/scripts.nut` |
| `switchedOn(id)` | Whether the player left it on, on the Options page |
| `listen(event, fn)` | Calls `fn` at an engine event |

**The campaign**

| Helper | What it does |
| --- | --- |
| `campaign()`, `openCampaign()` | The campaign; the second is null unless one is running |
| `turnNow()`, `yearNow()` | The turn (-1 outside a campaign) and the year |
| `turnsPerYear()`, `quartersInTurns(n)` | Turns in a year; a number of quarter years in turns |
| `counter(name)`, `setCounter(name, v)` | Read and write an event counter |

**Realms**

| Helper | What it does |
| --- | --- |
| `factions()`, `factionById(id)`, `factionByName(name)` | All realms, or one, or null |
| `playerFaction()`, `isPlayer(f)`, `isRebel(f)`, `alive(f)` | Who plays; `alive` also asks for a town |
| `fname(f)`, `displayName(f)`, `rename(f, title)` | The internal name, the name players see, and changing that |
| `money(f)`, `addMoney(f, n)` | The treasury |
| `cultureOf(f)`, `faithOf(f)` | On Rome the faith is the strongest belief, or else the culture |
| `atWar(a, b)`, `allied(a, b)`, `related(a, b, word)` | How two realms stand |
| `relate(a, b, word)` | Sets it: `"war"`, `"alliance"`, `"peace"`, `"trade"` or `"suzerain"` |
| `isVassalOf(vassal, lord)`, `lordOf(vassal)`, `vassalize(vassal, lord)` | Vassals |
| `diplomacy(a, b)` | The engine's record of the two, or null |

**Land**

| Helper | What it does |
| --- | --- |
| `regions()`, `regionByName(name)`, `townOf(region)` | Regions, and the town of one |
| `towns(f)`, `capitalOf(f)`, `townName(town)` | A realm's towns; the capital can be null |
| `give(town, f)` | Hands over a town with its garrison and lord. Answers whether it worked |
| `freeTile(town, taken)` | A free land tile beside a town, or null |

**Characters and armies**

| Helper | What it does |
| --- | --- |
| `characters(f)`, `records(f)` | People on the map; the records of all, on the map or not |
| `living(r)`, `sameRecord(a, b)` | Alive; the same person |
| `traitLevel(r, trait)`, `setTrait(r, trait, level)` | Traits |
| `ancillary(name)` | The ancillary type, or null when the mod has none of that name |
| `garrisonOf(town)`, `addUnits(army, units, experience)` | The army in a town (raised if there is none); adds units |
| `raiseArmy(f, first, last, age, x, y, units, guardType)` | A new general with an army, or null |

**Small things:** `num(v, other)`, `whole(v)`, `truthy(v)`, `asText(v)`, `clamp(v, low, high)`, `has(list, v)`,
`get(object, name)`, `far(x1, y1, x2, y2)` in tiles, `hash(text)`, `roll100()` (0 to 99) and `random()`.

What differs between the two games beyond this is in `::dlvaGame` (`script/dlva/game_core.nut`).
