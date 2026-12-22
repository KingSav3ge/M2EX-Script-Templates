// ============================================================================
// world_edge_crossing.nut  (version 2; version 1 worked in play, December 2026)
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Lets the player's fleets sail off the east or west edge of a world map and arrive on the other side, on the same
// row. Troops and agents aboard come along, and the camera follows the fleet.
//
// HOW IT WORKS: a player fleet that sails towards an edge and stops within DATA.within tiles of it crosses about half a
// second later, in the same turn, and is put DATA.land columns in from the opposite edge, or on the nearest free sea
// tile. It keeps its movement points, less one short step: that step replaces any longer route the fleet still had,
// which would otherwise send it back the long way round next turn.
// It has to stop first, because the engine breaks a fleet's route when the fleet is moved while it sails.
// Fleets that sail mostly along the edge or away from it stay, and so do fleets close to a coast, unless they stop in the last
// DATA.strip columns. There every fleet crosses.
// The map must be one whole world: both edges have to show the same meridian, row for row.
// AI fleets are left alone. The engine's route finder doesn't know about the crossing, so AI fleets never aim for it.
//
// SETTINGS (DATA)
//   on         false switches the crossing off
//   within     how many tiles from the edge a fleet that sails towards it may stop and still cross
//   strip      the last columns at each edge, where any fleet that stops crosses
//   coast      a fleet with land this close stays, unless it is in the last columns
//   land       arrival column, counted from the opposite edge. Must be above within + reach, or a fleet could bounce back
//   reach      how far from the arrival tile to look for free sea when that tile is taken or is land
//   open       how many joined sea tiles the arrival water needs, so that lakes and closed bays are refused
//   from_year  first year the crossing is open; null = always
//   every      campaign ticks between checks (10 a second)
//   checks     checks in a row that must find the fleet on the same tile, with nobody moving on the map
//   dry        true logs what would happen and moves nothing
// Console: sq ::world_edge_on(true|false), sq ::world_edge_dry(true|false), sq ::world_edge_info()
//          sq ::world_edge_test() puts the player's first free fleet in the west crossing, to try it on any map
// Log: "[EDGE]"
// ============================================================================

local PREFIX = "[EDGE] "
local function say(m) { println(PREFIX + m) }

local DATA = {
    on = true
    within = 12
    strip = 4
    coast = 3
    land = 20
    reach = 3
    open = 1000
    from_year = null
    every = 3
    checks = 2
    dry = false
}

local p = { on = DATA.on, dry = DATA.dry, tick = 0, seen = {}, rest = {}, refused = {}, crossed = 0, warned = {} }

local function warn_once(k, m) {
    if (k in p.warned) return
    p.warned[k] <- true
    say(m)
}
local function reset() {
    p.tick = 0
    p.seen = {}
    p.rest = {}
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
local function to_edge(x, w) { return x < w - 1 - x ? x : w - 1 - x }
local function in_crossing(x, w) { return to_edge(x, w) < DATA.within }
local function west(x, w) { return x < w - 1 - x }
// the arrival column for a fleet in column x
local function arrival(x, w) { return west(x, w) ? w - 1 - DATA.land : DATA.land }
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

// a fleet's admiral, or null
local function admiral(a) {
    if (a == null || !a.isNavy) return null
    local c = a.leader
    return c == null || c.markedForDeath ? null : c
}
// a fleet's admiral when the fleet is free to be moved, else null
local function free_admiral(a) {
    local c = admiral(a)
    return c == null || a.isBlockadingPort || a.inBattle || c.dockedPort != null ? null : c
}

// how many units a fleet carries, for the log
local function passengers(c) {
    try {
        local a = c.army != null ? c.army.transportedArmy : null
        return a == null ? ", no army aboard" : ", army aboard: " + a.unitCount + " units"
    } catch (e) { warn_once("aboard", "army aboard not readable: " + e) }
    return ""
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
    say("fleet crossed from " + at + " to " + c.x + "," + c.y + ", movement left " + c.movementPoints + passengers(c))
    // One step away from the edge replaces any route left over from before the crossing. With no movement left the
    // engine answers false but still takes the step as next turn's order, so the answer isn't checked.
    local step = sea_near(c.x + (west(fromX, w) ? -1 : 1), c.y, 1)
    if (step != null && !in_crossing(step.x, w)) c.moveTo(step.x, step.y)
    try { ::game.camera.jumpTo(c.x, c.y) } catch (e) { warn_once("camera", "camera: " + e) }
    return true
}

// whether any character is moving on the map; false when the game doesn't say
local gameUi = null
try { gameUi = require("game.ui") } catch (e) { say("game.ui not found: " + e) }
local function somebody_moves() {
    if (gameUi == null) return false
    try { return gameUi.characterActing() == true } catch (e) { warn_once("acting", "characterActing: " + e) }
    return false
}
local function near_coast(x, y) {
    for (local dy = -DATA.coast; dy <= DATA.coast; dy++) {
        for (local dx = -DATA.coast; dx <= DATA.coast; dx++) {
            local t = ::stratMap.tile(x + dx, y + dy)
            if (t != null && t.isLand) return true
        }
    }
    return false
}
// whether a fleet that has stopped at c, and rested at `last` = [x, y] before (null = not known), means to cross: it came
// nearer the edge, by at least one column for every two rows it went north or south
local function wants_to_cross(c, last, w) {
    local d = to_edge(c.x, w)
    if (d < DATA.strip) return true
    if (d >= DATA.within || last == null) return false
    local nearer = to_edge(last[0], w) - d, rows = c.y > last[1] ? c.y - last[1] : last[1] - c.y
    return nearer > 0 && nearer * 2 >= rows && !near_coast(c.x, c.y)
}

// A fleet counts as stopped when nobody moves and it has kept its tile for DATA.checks checks. p.rest holds where each
// fleet last stopped, as { x, y, last }, with `last` the tile it came from.
// Fleets in port are followed too, so that the first trip out of a port counts, but they never cross.
local function check() {
    local w = map_width()
    if (w < 4 * DATA.land || !is_open()) return
    local f = player_on_turn()
    if (f == null) { p.seen = {}; return }
    if (somebody_moves()) { p.seen = {}; return }
    local now = {}, ready = [], rest = {}
    for (local i = 0; i < f.armyCount; i++) {
        local a = f.army(i), c = admiral(a)
        if (c == null) continue
        local key = key_of(c), at = "" + c.x + "," + c.y
        local stood = key in p.seen && p.seen[key].at == at ? p.seen[key].stood + 1 : 1
        now[key] <- { at = at, stood = stood }
        local old = key in p.rest ? p.rest[key] : null
        if (stood < DATA.checks) {
            if (old != null) rest[key] <- old
            continue
        }
        if (old == null) old = { x = c.x, y = c.y, last = null }
        else if (old.x != c.x || old.y != c.y) old = { x = c.x, y = c.y, last = [old.x, old.y] }
        rest[key] <- old
        if (in_crossing(c.x, w) && free_admiral(a) != null && wants_to_cross(c, old.last, w)) ready.append(c)
    }
    p.seen = now
    p.rest = rest
    foreach (c in ready) {
        if (cross(c, w)) p.rest[key_of(c)] <- { x = c.x, y = c.y, last = null }
    }
}

local function on_tick(...) {
    if (++p.tick < DATA.every) return
    p.tick = 0
    try { check() } catch (e) { warn_once("check", "check failed: " + e) }
}
// a tile that was blocked may be free next turn
local function on_turn(...) {
    p.refused = {}
    p.seen = {}
}

::events.on("campaignTick", on_tick)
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
        + ", " + p.crossed + " fleets crossed since loading, within " + DATA.within + " tiles")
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
