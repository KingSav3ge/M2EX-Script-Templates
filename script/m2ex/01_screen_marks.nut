// ============================================================================
// m2ex/01_screen_marks.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Marks, hints and keys on the campaign screen, for any script:
//   ::dlvaMarks.card(id, function(unit) { return { text = "+", tip = ["30 men next turn"] } })
//       a mark in the corner of a unit's card, and lines shown while the mouse is on that card. null: no mark.
//       colour = 0xAARRGGBB is optional. onClick = function() makes the mark a small button.
//   ::dlvaMarks.tile(id, function(tile, army) { return ["line", "line"] })
//       a box by the cursor while the player has an army selected and points at a map tile. null: no box.
//   ::dlvaMarks.key(id, "shift+g", function() { ... })
//       runs when the player presses the keys, not while typing. ctrl, shift and alt go in front of the key's name.
//   ::dlvaMarks.hint(id, function(ctx) { return ["line"] })
//       a box by the cursor that depends on what is held or pointed at: ctx = { alt, unit, cm, copy }, where unit
//       is the
//       one whose card is under the cursor (or null) cm the game's card manager and copy(text) fills the
//       clipboard. null: no box.
//   ::dlvaMarks.button(id, { text = "Sort", tip = "...", show = function(cm) { return true }, onClick = function()
//   {} })
//       a small button above the first unit card.
//   ::dlvaMarks.aim({ lines = function(tile) { return [...] }, click = function(tile) { return true }, stop =
//   function() {} })
//       the player picks a map tile: lines beside the cursor, click on a left click (true ends it). Escape ends it
//       too.
//       ::dlvaMarks.aim(null) ends it from script. tile is null while the cursor is off the map.
//   ::dlvaMarks.tick(id, function() { return true })
//       runs about ten times a second until it answers false.
// The functions are called often, so keep them quick, and they must only read.
//
// NEEDS
//   dlva/lib.nut (the shared helpers)
//   script/dlva/ui_registry.nut and script/ui/dlva (the UI framework), script/ui/dlva/marks.nut (the drawing).
//   The framework version must be the one from pull request 10 or later.
//   An engine with cardManager().unitCardRectFor and stratMap.hoveredTile. Without them nothing is drawn.
//
// CONSOLE
//   Log: "[MARKS]".
// ============================================================================
let { logger } = require("dlva.lib")
local log = logger("[MARKS] ")
local said = {}
local function once(k, m) { if (!(k in said)) { said[k] <- true; log(m) } }
local M = { _cards = {}, _tiles = {}, _keys = {}, _hints = {}, _buttons = {}, _ticks = {}, _aim = null }

local function wake() {
    try {
        if (!("dlvaUIReg" in getroottable())) require("dlva.ui_registry")
        ::dlvaUIReg.window("marks", function(ctl) { return require("ui.dlva.marks")(ctl) }, M)
    } catch (e) { once("wake", "the UI framework is not there, no marks: " + e) }
}
M.card <- function(id, fn) { M._cards[id] <- fn; wake() }
M.tile <- function(id, fn) { M._tiles[id] <- fn; wake() }
M.key <- function(id, keys, fn) { M._keys[id] <- { keys = keys, fn = fn }; wake() }
M.hint <- function(id, fn) { M._hints[id] <- fn; wake() }
M.button <- function(id, b) { M._buttons[id] <- b; wake() }
M.tick <- function(id, fn) { M._ticks[id] <- fn; wake() }
M.aim <- function(a) {
    local old = M._aim
    M._aim = a
    if (old != null && old?.stop != null) try { old.stop() } catch (e) { once("stop", "aim: " + e) }
    if (a != null) wake()
}

// The cards on show: [{ unit, r }]. The HD screen draws its own cards, somewhere else than the game's, so the drawing
// side says where those are (M._shown; null when the HD screen is not up). Older engines only have the pool of all cards.
M._shown <- null
local function rack(cm) {
    if (M._shown != null) {
        local got = null
        try { got = M._shown() } catch (e) { once("shown", "HD cards: " + e) }
        if (got != null) return got
    }
    local out = [], own = cm?.rackCount != null && cm?.rackUnit != null, n = own ? cm.rackCount : cm.unitCardCount
    for (local i = 0; i < n; i++) {
        local u = own ? cm.rackUnit(i) : cm.unitAt(i), r = u == null ? null : cm.unitCardRectFor(u)
        if (r != null) out.append({ unit = u, r = r })
    }
    return out
}
// What to draw on the cards: [{ x, y, w, h, shift, text, colour, tip, onClick, unit }], and the buttons above them.
M.cards <- function(cm) {
    local out = []
    M._rack <- []
    if (cm == null || (M._cards.len() == 0 && M._hints.len() == 0 && M._buttons.len() == 0)) return out
    try {
        if (cm.cardDragging) return out
        M._rack = rack(cm)
        foreach (c in M._rack) {
            local shift = 0, r = c.r
            foreach (id, fn in M._cards) {
                local m = null
                try { m = fn(c.unit) } catch (e) { once("card" + id, "card mark " + id + ": " + e) }
                if (m == null) continue
                out.append({ x = r[0], y = r[1], w = r[2], h = r[3], shift = shift, text = m.text, colour = m?.colour ?? 0xFFFFE680, tip = m?.tip ?? [], onClick = m?.onClick, id = c.unit.index })
                shift++
            }
        }
    } catch (e) { once("cards", "unit cards: " + e) }
    return out
}
M._rack <- []
M.buttons <- function(cm) {
    local out = []
    if (cm == null || M._rack.len() == 0) return out
    local r = M._rack[0].r
    foreach (id, b in M._buttons) {
        try { if (b.show(cm)) out.append({ id = id, x = r[0], y = r[1], text = b.text, tip = b?.tip ?? "", onClick = b.onClick }) }
        catch (e) { once("button" + id, "button " + id + ": " + e) }
    }
    return out
}
M.unitAt <- function(x, y) {
    foreach (c in M._rack) if (x >= c.r[0] && x < c.r[0] + c.r[2] && y >= c.r[1] && y < c.r[1] + c.r[3]) return c.unit
    return null
}
M.hints <- function(ctx) {
    local out = []
    foreach (id, fn in M._hints) {
        try { local got = fn(ctx); if (got != null) out.extend(got) }
        catch (e) { once("hint" + id, "hint " + id + ": " + e) }
    }
    return out
}
M.ticks <- function() {
    local done = []
    foreach (id, fn in M._ticks) {
        local more = false
        try { more = fn() } catch (e) { once("tick" + id, "tick " + id + ": " + e) }
        if (more != true) done.append(id)
    }
    foreach (id in done) M._ticks.$rawdelete(id)
}
M.press <- function(id) { try { M._keys[id].fn() } catch (e) { once("key" + id, "key " + id + ": " + e) } }
M.aimAt <- function(tile, clicked) {
    local a = M._aim, out = []
    if (a == null) return out
    try {
        if (clicked && tile != null && a.click(tile) == true) { if (M._aim == a) M.aim(null); return out }
        out = a.lines(tile)
    } catch (e) { once("aim", "aim: " + e); M.aim(null) }
    return out
}
// The lines for the tile under the cursor, or [].
M.lines <- function(tile, army) {
    local out = []
    if (tile == null || army == null) return out
    foreach (id, fn in M._tiles) {
        try { local got = fn(tile, army); if (got != null) out.extend(got) }
        catch (e) { once("tile" + id, "tile box " + id + ": " + e) }
    }
    return out
}
::dlvaMarks <- M
log("loaded")
