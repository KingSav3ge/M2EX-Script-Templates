// ============================================================================
// m2ex/unit_sort.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence. Idea: Tato (M2EX Discord).
//
// A Sort button above the unit cards, and a key, put the selected army or garrison in order: general, cavalry,
// infantry, missile troops, siege engines. Units of one type stand together, the most experienced first.
// Generals keep the places the game gives them.
//
// SETTINGS
//   On or off: "unit_sort" in dlva/scripts.nut.
//   CONFIG below: the key, the order of the groups, and where missile cavalry goes.
//
// NEEDS
//   dlva/lib.nut (the shared helpers)
//   01_screen_marks.nut and the UI framework; an engine with Army.moveUnit.
//
// CONSOLE
//   sq ::dlva_sort()
//   Log: "[SORT]".
// ============================================================================
// ======================================================================== MODDER DATA
let { logger } = require("dlva.lib")
local log = logger("[SORT] ")
local CONFIG = {
    KEY = "shift+o",
    BUTTON = true,
    ORDER = ["cavalry", "infantry", "missile", "siege", "other"],
    HORSE_ARCHERS = "cavalry",      // or "missile"
}
// ==================================================================== END MODDER DATA

local function group(t) {
    local C = ::Enum.UnitCategory, shoots = t.unitClass == ::Enum.UnitClass.missile
    if (t.category == C.cavalry) return shoots ? CONFIG.HORSE_ARCHERS : "cavalry"
    if (t.category == C.infantry) return shoots ? "missile" : "infantry"
    if (t.category == C.siege) return "siege"
    return "other"
}
local function rank(u) { local i = CONFIG.ORDER.indexof(group(u.type)); return i == null ? CONFIG.ORDER.len() : i }

// The army behind the cards on show, if it is the player's.
local function shownArmy(cm) {
    local a = null, s = cm.selectedSettlement, t = cm?.selectedFort, me = ::game.localFaction()
    if (s != null) a = s.army
    else if (t != null) a = t.army
    else a = cm.selectedArmy
    if (a == null || me == null || a.isNavy || a.faction == null || a.faction.id != me.id) return null
    return a
}
// The cards keep their old places when units move, so the row is redrawn at the end. Sorting by no key at all moves
// nothing and redraws the row.
local function finish(a) { try { a.sortUnits(0, 0, 0) } catch (e) { log("cards not redrawn: " + e) } return false }
// One step towards the order: moves the first run of units that is out of place. The game carries the move out a
// moment later, so the next step waits until the stack has changed. true while there is more to do.
local JOB = { army = null, sig = "", waited = 0, steps = 0 }
local function step() {
    local a = JOB.army
    if (a == null || !a.valid) return false
    local now = [], sig = ""
    for (local i = 0; i < a.unitCount; i++) {
        local u = a.unit(i)
        if (u == null) return false
        now.append({ u = u, at = i, id = u.index, fixed = u.general != null, rank = rank(u), kind = u.type.index, xp = u.experience })
        sig += u.index + ","
    }
    if (sig == JOB.sig) { JOB.waited++; return JOB.waited < 20 || finish(a) }
    JOB.sig = sig
    JOB.waited = 0
    local free = now.filter(@(x) !x.fixed), want = clone free
    want.sort(@(p, q) p.rank <=> q.rank || p.kind <=> q.kind || q.xp <=> p.xp || p.at <=> q.at)
    foreach (i, x in want) {
        if (x.id == free[i].id) continue
        if (++JOB.steps > 40) { log("gave up after 40 moves"); return finish(a) }
        local block = [x.u], last = x.at
        for (local j = i + 1; j < want.len() && want[j].at > last; j++) { block.append(want[j].u); last = want[j].at }
        return a.moveUnit(block, free[i].at) != false || finish(a)
    }
    return finish(a)
}
local function start() {
    local a = shownArmy(::ui.cardManager())
    if (a == null) return "select one of your armies or towns first"
    JOB.army = a; JOB.sig = ""; JOB.waited = 0; JOB.steps = 0
    ::dlvaMarks.tick("sort", step)
    return "sorting " + a.unitCount + " units"
}
if ("dlvaMarks" in getroottable()) {
    ::dlvaMarks.key("sort", CONFIG.KEY, @() start())
    if (CONFIG.BUTTON) ::dlvaMarks.button("sort", { text = "Sort", tip = "Put these units in order (" + CONFIG.KEY + ")",
        show = function(cm) { local a = shownArmy(cm); return a != null && a.unitCount > 2 }, onClick = @() start() })
} else log("01_screen_marks.nut is missing")
::dlva_sort <- start
log("loaded")
