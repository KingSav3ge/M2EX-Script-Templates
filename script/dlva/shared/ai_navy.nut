// ============================================================================
// dlva/shared/ai_navy.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Gives idle AI fleets one order per faction per turn: blockade an enemy port it can hold, else attack a weaker
// enemy fleet nearby, else sail back to its nearest own dock. At most DATA.max_orders a round; never the player's.
//
// SETTINGS
//   On or off, or log only: "ai_navy" in dlva/scripts.nut.
//   DATA: rebels (the rebel faction name), idle_turns, home_turns, blockade_tiles, blockade_ratio, guard_tiles,
//   attack_tiles, attack_ratio, max_orders.
//
// NEEDS
//   dlva/lib.nut (the shared helpers)
//
// NOTES
//   Gives idle AI fleets something to do. Once per faction turn, the strongest fleet that has sat still
//   for DATA.idle_turns turns, carries no troops and is not already blockading, gets one order, in this order of
//   choice:
//     1. blockade an enemy port within DATA.blockade_tiles that no one blockades or was sent to this round, if the
//        fleet is at least
//        DATA.blockade_ratio times as strong as the enemy fleets lying within DATA.guard_tiles of that port;
//     2. otherwise attack the weakest enemy fleet within DATA.attack_tiles that it outweighs DATA.attack_ratio times;
//     3. otherwise, if it is not in a dock and has idled DATA.home_turns turns, sail to the nearest own port's dock.
//   "Enemy" is at war (Army.isEnemyToFaction / isEnemyTo). Distances are tiles in a straight line; the engine
//   finds the
//   sea route and refuses orders it cannot carry out (logged as REFUSED). Calls: Army.blockadePort, Army.attackArmy,
//   Character.moveTo, Port.dockX - all issue-and-return.
//   Limits: one order per faction per turn, DATA.max_orders a round; the player's factions are never touched.
//
// CONSOLE
//   sq ::dlva_navy_dry(true|false)
//   sq ::dlva_navy_list()
//   Log: "[NAVY]".
// ============================================================================
let { catcher, far, fname, get, listen, logger, mode, openCampaign, truthy, warner, whole } = require("dlva.lib")
local PREFIX = "[NAVY] "
local say = logger(PREFIX)
local missed = catcher(PREFIX)
local DATA = {
    rebels = "slave"
    idle_turns = 1
    home_turns = 3
    blockade_tiles = 20
    blockade_ratio = 1.2
    guard_tiles = 4
    attack_tiles = 12
    attack_ratio = 1.5
    max_orders = 15
}

local p = { dry = mode("ai_navy") == "log", warned = {}, round = null, orders = 0, ports = null, fleets = null, last = {}, claimed = {} }

local warn_once = warner(PREFIX)
local function enemy_of(a, f) {
    if (f == null) return false
    try { return a.isEnemyToFaction(f) == true } catch (e) { warn_once("ene", "isEnemyToFaction failed: " + e) }
    return false
}

// every fleet on the map, read once a round: { army, owner, name, x, y, strength }
local function all_fleets() {
    local out = [], n = 0
    try { n = ::game.factionCount() } catch (e) { warn_once("fc", "factions not readable: " + e); return out }
    for (local i = 0; i < n; i++) {
        local f = null
        try { f = ::game.faction(i) } catch (e) { missed(e); continue }
        local k = whole(get(f, "armyCount"))
        for (local j = 0; j < k; j++) {
            local a = null
            try { a = f.army(j) } catch (e) { missed(e); break }
            if (a == null || !truthy(get(a, "isNavy"))) continue
            local x = get(a, "tileX"), y = get(a, "tileY")
            if (x == null || y == null) continue
            out.append({ army = a, owner = f, name = fname(f), x = whole(x), y = whole(y), strength = whole(get(a, "strength")) })
        }
    }
    return out
}
// A coastal town without a port building is a fishing village: it has no dock, no fleet can lie there, and ordering
// a blockade of it crashes the game.
local function has_dock(pt) {
    local level = get(pt, "level")
    return level != null && level != ::Enum.PortLevel.fishingVillage
}
// every port with a dock, read once a round: { port, x, y }
local function all_ports() {
    local out = [], c = openCampaign(), n = whole(get(c, "portCount"))
    for (local i = 0; i < n; i++) {
        local pt = null
        try { pt = c.port(i) } catch (e) { warn_once("port", "ports not readable: " + e); break }
        if (pt == null || !has_dock(pt)) continue
        out.append({ port = pt, x = whole(get(pt, "x")), y = whole(get(pt, "y")) })
    }
    return out
}
local function fresh(turn) {
    if (p.round == turn) return
    p.round = turn; p.orders = 0; p.ports = all_ports(); p.fleets = all_fleets(); p.claimed = {}
}
// the fleet this faction may order: the strongest one that is idle, unled fleets and troop ships excluded
local function idle_fleet(f) {
    local top = null, n = whole(get(f, "armyCount"))
    for (local i = 0; i < n; i++) {
        local a = null
        try { a = f.army(i) } catch (e) { missed(e); break }
        if (a == null || !truthy(get(a, "isNavy")) || truthy(get(a, "isBlockadingPort")) || get(a, "transportedArmy") != null) continue
        local c = get(a, "leader")
        if (c == null) continue
        local still = whole(get(c, "sedentaryTurns"))
        if (still < DATA.idle_turns) continue
        local st = whole(get(a, "strength"))
        if (top == null || st > top.strength)
            top = { army = a, leader = c, name = get(get(c, "record"), "fullName"), strength = st, x = whole(get(c, "x")), y = whole(get(c, "y")),
                    still = still, docked = get(c, "dockedPort") != null }
    }
    return top
}
local function guard_near(fl, x, y, own) {
    local s = 0
    foreach (o in p.fleets) if (o.name != own && far(o.x, o.y, x, y) <= DATA.guard_tiles && enemy_of(fl.army, o.owner)) s += o.strength
    return s
}
local function pick_port(nm, fl) {
    local top = null
    foreach (pt in p.ports) {
        local owner = get(pt.port, "owner")
        if (owner == null || fname(owner) == nm || !enemy_of(fl.army, owner) || get(pt.port, "blockadingArmy") != null || pt.x + "," + pt.y in p.claimed) continue
        local d = far(fl.x, fl.y, pt.x, pt.y)
        if (d > DATA.blockade_tiles) continue
        local g = guard_near(fl, pt.x, pt.y, nm)
        if (fl.strength < g * DATA.blockade_ratio) continue
        if (top == null || d < top.d) top = { pt = pt, d = d, guard = g, owner = fname(owner), town = get(get(pt.port, "settlement"), "name") }
    }
    return top
}
local function pick_prey(nm, fl) {
    local top = null
    foreach (o in p.fleets) {
        if (o.name == nm || o.name == null || !enemy_of(fl.army, o.owner)) continue
        local d = far(fl.x, fl.y, o.x, o.y)
        if (d > DATA.attack_tiles || fl.strength < o.strength * DATA.attack_ratio) continue
        if (top == null || o.strength < top.o.strength || (o.strength == top.o.strength && d < top.d)) top = { o = o, d = d }
    }
    return top
}
// Port.dockX gives { xCoord, yCoord }; the documentation calls them x and y, so both are read
local function dock_of(pt) {
    local d = null
    try { d = pt.dockX() } catch (e) { missed(e) }
    if (d == null) return null
    local x = d?.xCoord ?? d?.x, y = d?.yCoord ?? d?.y
    return x == null || y == null ? null : { x = whole(x), y = whole(y) }
}
local function pick_home(f, fl) {
    local top = null, n = whole(get(f, "portCount"))
    for (local i = 0; i < n; i++) {
        local pt = null
        try { pt = f.port(i) } catch (e) { warn_once("fport", "own ports not readable: " + e); break }
        if (pt == null || !has_dock(pt)) continue
        local dk = dock_of(pt)
        if (dk == null) continue
        local d = far(fl.x, fl.y, dk.x, dk.y)
        if (top == null || d < top.d) top = { x = dk.x, y = dk.y, d = d, town = get(get(pt, "settlement"), "name") }
    }
    return top
}

local function act(nm, kind, text, order) {
    if (p.dry) { say("DRY " + kind + " " + text); return true }
    if (p.orders >= DATA.max_orders) return false
    local ok = false
    try { ok = order() } catch (e) { warn_once("o" + kind, kind + " order failed: " + e); return false }
    p.orders++
    say((ok ? kind + " " : "REFUSED " + kind + " ") + text)
    return true
}
local function on_turn(f) {
    local c = openCampaign(), nm = fname(f)
    if (c == null || nm == null || truthy(get(f, "isPlayerControlled")) || nm == DATA.rebels) return
    local turn = whole(get(c, "turnNumber"))
    fresh(turn)
    if (!p.dry && p.orders >= DATA.max_orders) return
    local fl = idle_fleet(f)
    if (fl == null) return
    local who = nm + " " + (fl.name == null ? "fleet" : fl.name) + " (strength " + fl.strength + ", idle " + fl.still + ")"
    local t = pick_port(nm, fl)
    if (t != null) {
        if (act(nm, "BLOCKADE", who + " -> port of " + t.town + " (" + t.owner + "), " + t.d + " tiles, guard strength " + t.guard,
                function() { return fl.army.blockadePort(t.pt.port) == true })) { p.last[nm] <- "blockade T" + turn; p.claimed[t.pt.x + "," + t.pt.y] <- nm }
        return
    }
    local v = pick_prey(nm, fl)
    if (v != null) {
        if (act(nm, "ATTACK", who + " -> " + v.o.name + " fleet (strength " + v.o.strength + "), " + v.d + " tiles",
                function() { return fl.army.attackArmy(v.o.army) != 0 })) p.last[nm] <- "attack T" + turn
        return
    }
    if (fl.docked || fl.still < DATA.home_turns) return
    local h = pick_home(f, fl)
    if (h == null || h.d == 0) return
    if (act(nm, "HOME", who + " -> dock of " + h.town + ", " + h.d + " tiles",
            function() { return fl.leader.moveTo(h.x, h.y) == true })) p.last[nm] <- "home T" + turn
}

listen("unloadCampaign", function(...) { p.round = null; p.orders = 0; p.ports = null; p.fleets = null; p.last = {} })
listen("FactionTurnStart", function(e) {
    try { on_turn(get(e, "faction")) } catch (err) { warn_once("turn", "turn: " + err) }
})

getroottable().dlva_navy_dry <- function(on) { p.dry = on != false; say("dry run " + (p.dry ? "on" : "off")) }
getroottable().dlva_navy_list <- function() {
    foreach (nm, w in p.last) say(nm + ": last order " + w)
    say(p.orders + " orders this round, dry run " + (p.dry ? "on" : "off"))
}
say("module loaded (v1): dry run " + (p.dry ? "on" : "off") + ", " + DATA.max_orders + " orders a round")
