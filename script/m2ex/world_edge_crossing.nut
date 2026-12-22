// ============================================================================
// world_edge_crossing.nut  (worked in play, December 2026)
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Lets the player's fleets sail off the east or west edge of a world map and arrive on the other side, on the same
// row. Troops and agents aboard come along, and the camera follows the fleet.
//
// HOW IT WORKS: the first and last DATA.strip columns are the crossing. When a player fleet has stood still there for
// DATA.wait ticks (10 a second) in the player's own turn, it is put DATA.land columns in from the opposite edge, or on the nearest
// free sea tile. It keeps its movement points, less one short step: that step replaces any longer route the fleet
// still had, which would otherwise send it back the long way round next turn.
// The map must be one whole world: both edges have to show the same meridian, row for row.
// AI fleets are left alone. The engine's route finder doesn't know about the crossing, so AI fleets never aim for it.
//
// SETTINGS (DATA)
//   on         false switches the crossing off
//   strip      width in tiles of the crossing at each edge
//   land       arrival column, counted from the opposite edge. Keep it above strip + reach, or a fleet could bounce back
//   reach      how far from the arrival tile to look for free sea when that tile is taken or is land
//   open       how many joined sea tiles the arrival water needs, so that lakes and closed bays are refused
//   from_year  first year the crossing is open; null = always
//   wait       campaign ticks a fleet must stand still first. Moving a fleet that is still sailing would break its
//              route, so don't lower this much
//   every      campaign ticks between checks
//   dry        true logs what would happen and moves nothing
// Console: sq ::world_edge_on(true|false), sq ::world_edge_dry(true|false), sq ::world_edge_info()
//          sq ::world_edge_test() puts the player's first free fleet in the west crossing, to try it on any map
// Log: "[EDGE]"
// ============================================================================

local PREFIX = "[EDGE] "
local function say(m) { println(PREFIX + m) }

local DATA = {
    on = true
    strip = 8
    land = 16
    reach = 3
    open = 1000
    from_year = null
    wait = 30
    every = 5
    dry = false
}

local p = { on = DATA.on, dry = DATA.dry, tick = 0, seen = {}, refused = {}, crossed = 0, warned = {} }

local function warn_once(k, m) {
    if (k in p.warned) return
    p.warned[k] <- true
    say(m)
}
local function reset() {
    p.tick = 0
    p.seen = {}
    p.refused = {}
    p.crossed = 0
}

local function map_width() {
    try { return ::stratMap.width() } catch (e) { warn_once("width", "map width not readable: " + e) }
    return 0
}
local function is_open() {
    if (!p.on) return false
    if (DATA.from_year == null) return true
    try { return ::Campaign.current().year >= DATA.from_year } catch (e) { warn_once("year", "year not readable: " + e) }
    return false
}
// the local player's faction, only while it is that faction's turn
local function player_on_turn() {
    local id = ::game.localFactionId()
    if (id < 0) return null
    local now = ::Campaign.current().currentFaction
    if (now == null || now.id != id) return null
    return now
}
local function in_crossing(x, w) { return x < DATA.strip || x >= w - DATA.strip }
// the arrival column for a fleet in column x
local function arrival(x, w) { return x < DATA.strip ? w - 1 - DATA.land : DATA.land }
local function key_of(c) { return "" + c.index + ":" + c.generation }

// Free open sea at a tile or at most `reach` tiles away, as {x, y}, or null. The engine's findValidTileNear isn't used,
// because it never offers the tile asked for and can offer land.
local function is_free_sea(x, y) {
    local t = ::stratMap.tile(x, y)
    return t != null && !t.isLand && !t.isImpassable && !t.hasDock && t.characterCount == 0
}
local function sea_near(x, y, reach) {
    for (local r = 0; r <= reach; r++) {
        for (local dy = -r; dy <= r; dy++) {
            for (local dx = -r; dx <= r; dx++) {
                if (dx != r && dx != -r && dy != r && dy != -r) continue
                if (is_free_sea(x + dx, y + dy)) return { x = x + dx, y = y + dy }
            }
        }
    }
    return null
}

// Whether the water at a sea tile holds at least DATA.open tiles, so that a fleet never lands in a lake or a closed bay
local function is_open_water(x, y) {
    local found = { [x + "," + y] = true }, queue = [[x, y]]
    for (local i = 0; i < queue.len(); i++) {
        foreach (d in [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
            local nx = queue[i][0] + d[0], ny = queue[i][1] + d[1], k = nx + "," + ny
            if (k in found) continue
            local t = ::stratMap.tile(nx, ny)
            if (t == null || t.isLand || t.isImpassable) continue
            found[k] <- true
            queue.append([nx, ny])
            if (queue.len() >= DATA.open) return true
        }
    }
    return false
}
// where a fleet that leaves from column x on row y arrives, or null
local function landing(x, y, w) {
    local s = sea_near(arrival(x, w), y, DATA.reach)
    return s != null && is_open_water(s.x, s.y) ? s : null
}

// a fleet's admiral when the fleet is free to be moved, else null
local function free_admiral(a) {
    if (a == null || !a.isNavy || a.isBlockadingPort || a.inBattle) return null
    local c = a.leader
    if (c == null || c.markedForDeath || c.dockedPort != null) return null
    return c
}

local function cross(c, w) {
    local fromX = c.x, y = c.y, toX = arrival(fromX, w)
    local at = "" + fromX + "," + y
    if (at in p.refused) return false
    local spot = landing(fromX, y, w)
    if (spot == null || in_crossing(spot.x, w)) {
        p.refused[at] <- true
        say("no open sea opposite " + at + " (looked near " + toX + "," + y + ")")
        return false
    }
    if (p.dry) {
        p.refused[at] <- true
        say("dry run: the fleet at " + at + " would cross to " + spot.x + "," + spot.y)
        return false
    }
    if (c.relocate(spot.x, spot.y) != true || in_crossing(c.x, w)) {
        p.refused[at] <- true
        say("the engine refused to move the fleet from " + at + " to " + spot.x + "," + spot.y)
        return false
    }
    p.crossed++
    say("fleet crossed from " + at + " to " + c.x + "," + c.y + ", movement left " + c.movementPoints)
    // One step away from the edge replaces any route left over from before the crossing. With no movement left the
    // engine answers false but still takes the step as next turn's order, so the answer isn't checked.
    local step = sea_near(c.x + (fromX < DATA.strip ? -1 : 1), c.y, 1)
    if (step != null && !in_crossing(step.x, w)) c.moveTo(step.x, step.y)
    try { ::game.camera.jumpTo(c.x, c.y) } catch (e) { warn_once("camera", "camera: " + e) }
    return true
}

local function check() {
    local w = map_width()
    if (w < 4 * DATA.land || !is_open()) return
    local f = player_on_turn()
    if (f == null) { p.seen = {}; return }
    local now = {}, ready = []
    for (local i = 0; i < f.armyCount; i++) {
        local c = free_admiral(f.army(i))
        if (c == null || !in_crossing(c.x, w)) continue
        local key = key_of(c), at = "" + c.x + "," + c.y, stood = 0
        if (key in p.seen && p.seen[key].at == at) stood = p.seen[key].stood + DATA.every
        now[key] <- { at = at, stood = stood }
        if (stood >= DATA.wait) ready.append(c)
    }
    p.seen = now
    foreach (c in ready) cross(c, w)
}

local function on_tick(...) {
    if (++p.tick < DATA.every) return
    p.tick = 0
    try { check() } catch (e) { warn_once("check", "check failed: " + e) }
}
// start counting again after a click, since the player may be giving the fleet an order
local function on_click(...) { p.seen = {} }
// a tile that was blocked may be free next turn
local function on_turn(...) {
    p.refused = {}
    p.seen = {}
}

::events.on("campaignTick", on_tick)
::events.on("clickAtTile", on_click)
::events.on("turnChanged", on_turn)
::events.on("unloadCampaign", function(...) { reset() })

getroottable().world_edge_on <- function(on) {
    p.on = on != false
    say("crossing " + (p.on ? "on" : "off"))
}
getroottable().world_edge_dry <- function(dry) {
    p.dry = dry != false
    p.refused = {}
    say("dry run " + (p.dry ? "on" : "off"))
}
getroottable().world_edge_info <- function() {
    say("crossing " + (is_open() ? "open" : "closed") + (p.dry ? " (dry run)" : "") + ", map width " + map_width()
        + ", " + p.crossed + " fleets crossed since loading")
}
getroottable().world_edge_test <- function() {
    local f = player_on_turn(), h = ::stratMap.height()
    if (f == null) { say("test: only in your own turn"); return false }
    for (local i = 0; i < f.armyCount; i++) {
        local c = free_admiral(f.army(i))
        if (c == null) continue
        local w = map_width()
        for (local d = 0; d < h; d++) {
            foreach (y in [c.y + d, c.y - d]) {
                if (!is_free_sea(2, y) || landing(2, y, w) == null) continue
                local from = "" + c.x + "," + c.y, ok = c.relocate(2, y)
                say("test: fleet moved from " + from + " to " + c.x + "," + c.y + ", now wait for it to cross")
                ::game.camera.jumpTo(c.x, c.y)
                return ok
            }
        }
        say("test: no row has open sea at both edges")
        return false
    }
    say("test: you have no fleet at sea")
    return false
}
say("module loaded: crossing " + (p.on ? "on" : "off"))
