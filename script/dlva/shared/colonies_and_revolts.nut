// ============================================================================
// colonies_and_revolts.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Colony / breakaway chain using dormant faction slots (dead_until_resurrected): when a crown holds
// enough of a zone, hand the slot those settlements, make it a client (vassal), raise an army, rename
// it; later revolts turn the slot against its crown and defect local generals.
//
// SETTINGS
//   EVENTS table (zone regions, year, minHeld, chance, slot faction, display name). Slots must exist in
//   descr_sm_factions and descr_strat as dormant factions.
//
// NEEDS
//   ::dlvaGame (dlva/game_core.nut)
//   ::dlvaBreakVolatile, ::persistent.dlvaBreak
//
// Colonial chain - conquest, colony vassals, then post-colonial revolts
//  The engine cannot create factions, so each new realm is a
// dormant faction slot (descr_strat dead_until_resurrected) that this module
// brings in by handing it the colony's settlements and raising it an army.
// The tables below were generated from a hand-edited table; here you edit them directly.
//
// Once per round (on the player's turn start), for each event not yet fired:
//   when the year has come and one Old World crown (or one of its colonies) holds at
//   least minHeld regions of the zone, roll chance% (100 = certain):
//   colony:      the crown's zone settlements go to the slot, which becomes its
//                client (vassal), named for the crown (British America, New
//                France...); the crown's generals in the zone stay its own.
//   revolt:      every zone settlement held by an Old World crown or colony
//                goes to the slot, which is at war with each former holder; their
//                generals standing in the zone (not leaders or heirs) defect.
//   Either way the new realm gets a general with an army beside its first city,
//   its display name, and a popup for the player if the player is involved.
// Console: sq ::dlva_break_status()   sq ::dlva_break_force("new_spain")
// Log lines start with "[BREAK]". Save state: ::persistent.dlvaBreak.
// ============================================================================
require("dlva.game_core")

// Turn counts in this file are written for 4 turns a year; T4(n) gives the same span of years at
// your campaign's own rate (from the descr_strat timescale; 2 when it cannot be read).
let { catcher, characters, factionByName, factions, fname, give, isPlayer, logger, random, relate, rename, turnNow, turnsPerYear, vassalize, yearNow } = require("dlva.lib")
local P = "[BREAK] "
local log = logger(P)
local missed = catcher(P)
local DLVA_TPY = turnsPerYear()
// random numbers: Quirrel keeps rand in the "math" module; fall back to ::rand, then a small LCG
local CFG = { turnsPerYear = DLVA_TPY, eventPicture = "points", generalAge = 35 }

// ---------------------------------------------------------------- data
// Factions native to the zones: their towns never count as colonies.
local NATIVE = { aztecs = true }
// Row: id, faction (a dormant slot: list it in descr_strat as dead_until_resurrected), name, kind ("colony" = the largest holder
// makes it a vassal state; "revolt" = every holder loses the zone and is at war), minYear, minHeld (regions of the zone one
// crown must hold), chance (percent a turn), aiOnly (true: never from the player), units (the first is the general's
// bodyguard), general, desc, tiles ([x from, x to, y from, y to] of the zone, for the lords who go over), regions, and names
// (what the new realm is called, by the crown it came from; "*" = any other).
// The examples use the stock map's New World and two stock factions that the grand campaign leaves out.
local BREAKAWAYS = [
    { id = "new_spain", faction = "normans", name = "Viceroyalty of New Spain", kind = "colony", minYear = 1500, minHeld = 2, chance = 100, aiOnly = false,
      units = ["NE Bodyguard", "Sergeant Spearmen", "Sergeant Spearmen", "Archer Militia", "Town Militia"], general = "Robert",
      desc = "The conquered lands of Mexico are organised as a colony, ruled in the crown's name.",
      tiles = [[0, 12, 105, 155]], regions = ["Tenochtitlan_Province", "Tlaxcala_Province", "Cholula_Province"],
      names = { spain = "Viceroyalty of New Spain", portugal = "Portuguese Mexico", england = "British Mexico", france = "New France in Mexico", ["*"] = "Colony of Mexico" } },
    { id = "free_america", faction = "saxons", name = "Free Colonies of America", kind = "revolt", minYear = 1515, minHeld = 1, chance = 5, aiOnly = false,
      units = ["Saxon Bodyguard", "Theigns", "Peasant Spearmen", "Peasant Archers", "Peasant Archers"], general = "Edmund",
      desc = "The settlers across the ocean will pay no more taxes to a king they have never seen.",
      tiles = [[13, 30, 150, 190]], regions = ["North_America", "Caribbean_Isles"], names = {} },
    // Add your own rows in the same shape.
]

local function store() {
    try {
        if (!("dlvaBreak" in ::persistent)) ::persistent.dlvaBreak <- {}
        local s = ::persistent.dlvaBreak
        if (!("fired" in s)) s.fired <- {}       // event id -> { master, turn }
        if (!("names" in s)) s.names <- {}       // faction id -> display name
        if (!("lastTurn" in s)) s.lastTurn <- -1
        return s
    } catch (e) { log("persistent unavailable: " + e) }
    if (!("dlvaBreakVolatile" in getroottable())) ::dlvaBreakVolatile <- { fired = {}, names = {}, lastTurn = -1 }
    return ::dlvaBreakVolatile
}
local BYID = {}
foreach (b in BREAKAWAYS) BYID[b.id] <- b
local SLOT = {}
foreach (b in BREAKAWAYS) SLOT[b.faction] <- true

// ---------------------------------------------------------------- game access
local function baseName(fn) {
    try { if ("dlva_form_name" in getroottable()) { local x = ::dlva_form_name(fn); if (x != null) return x } } catch (e) { missed(e) }
    try { local t = ::game.stratText(fn.toupper()); if (t != null && t != "") return t } catch (e) { missed(e) }
    return fn
}
local function console(verb, rest) {
    // The console answers with text, never true or false: log it. Callers confirm the result in the game state.
    try { local m = ::game.runConsoleCommand(verb, rest); if (m != null && m != "") log(verb + " " + rest + ": " + m); return true } catch (e) { missed(e) }
    try { return ::game.runScriptCommand("console_command", verb + " " + rest) != false } catch (e) { missed(e) }
    return false
}
local function oldWorld(fn) { return fn != null && fn != "slave" && !(fn in NATIVE) }

// region -> owner, settlement handle
local MAP = { owner = {}, sett = {} }
local function scanMap() {
    local owner = {}, sett = {}
    try {
        local n = ::stratMap.regionCount()
        for (local i = 0; i < n; i++) {
            local r = ::stratMap.region(i); if (r == null) continue
            local nm = null; try { nm = r.name } catch (e) { missed(e) }
            if (nm == null) continue
            local s = null; try { s = r.settlement } catch (e) { missed(e) }
            if (s == null) try { s = r.settlementAt(0) } catch (e) { missed(e) }
            local o = null; if (s != null) try { o = fname(s.owner) } catch (e) { missed(e) }
            owner[nm] <- o; if (s != null) sett[nm] <- s
        }
    } catch (e) { log("region scan failed: " + e) }
    MAP.owner = owner; MAP.sett = sett
}

// ---------------------------------------------------------------- engine actions (each probes its paths, logs the one that works)
local API = { rename = null, give = null, dip = null, spawn = null, chars = null }
local function tryWays(slot, ways, what) {
    foreach (w in ways) {
        if (API[slot] != null && API[slot] != w[0]) continue
        try { w[1](); if (API[slot] == null) { API[slot] = w[0]; log(what + " via " + w[0]) } return true } catch (e) { missed(e) }
    }
    log(what + " failed on every path")
    return false
}
local function inZone(b, x, y) {
    foreach (z in b.tiles) if (x >= z[0] && x <= z[1] && y >= z[2] && y <= z[3]) return true
    return false
}
local function spawnArmy(f, b, x, y) {
    local fn = fname(f)
    local units = ""
    for (local i = 1; i < b.units.len(); i++) units += "unit\t\t" + b.units[i] + "\t\texp 1 armour 0 weapon_lvl 0\n"
    local block = "faction " + fn + "\ncharacter\t" + b.general + ", named character, age " + CFG.generalAge + ", x " + x + ", y " + y + ", family\n" +
                  "unit\t\t" + b.units[0] + "\t\texp 2 armour 0 weapon_lvl 0\n" + units + "end"
    return tryWays("spawn", [
        ["script spawn_army", function() { if (::game.runScriptCommand("spawn_army", "\n" + block) == false) throw "refused" }],
        ["spawnArmy(type,x,y,bodyguard)", function() { if (f.spawnArmy("named character", x, y, b.units[0]) == null) throw "null" }],
        ["spawnArmy(x,y,bodyguard)", function() { if (f.spawnArmy(x, y, b.units[0]) == null) throw "null" }]], "army for " + fn)
}

// ---------------------------------------------------------------- the event
local function holders(b) {
    local cnt = {}
    foreach (r in b.regions) {
        local o = (r in MAP.owner) ? MAP.owner[r] : null
        if (!oldWorld(o) || o == b.faction) continue
        cnt[o] <- ((o in cnt) ? cnt[o] : 0) + 1
    }
    return cnt
}
local function fire(b, why) {
    local cnt = holders(b)
    local master = null, best = 0
    foreach (o, n in cnt) if (n > best) { best = n; master = o }
    if (master == null) return "no colonial holder in the zone"
    local nf = factionByName(b.faction), mf = factionByName(master)
    if (nf == null) return "slot " + b.faction + " missing"
    local takeFrom = {}
    if (b.kind == "colony") takeFrom[master] <- true
    else foreach (o, n in cnt) takeFrom[o] <- true
    local first = null, taken = 0
    foreach (r in b.regions) {
        local o = (r in MAP.owner) ? MAP.owner[r] : null
        if (o == null || !(o in takeFrom) || !(r in MAP.sett)) continue
        if (give(MAP.sett[r], nf)) { taken++; if (first == null) first = MAP.sett[r] }
    }
    if (taken == 0) return "no settlement changed hands"
    store().fired[b.id] <- { master = master, turn = turnNow() }
    local title = b.name
    if (b.kind == "colony") title = (master in b.names) ? b.names[master] : (("*" in b.names) ? b.names["*"] : b.name)
    store().names[b.faction] <- title
    rename(nf, title)
    local defected = 0
    if (b.kind == "revolt") {
        foreach (o, _ in takeFrom) {
            local of = factionByName(o); if (of == null) continue
            relate(nf, of, "war")
            foreach (c in characters(of)) {
                try {
                    local rec = c.record
                    if (rec.isLeader() || rec.isHeir()) continue
                    if (!inZone(b, c.x, c.y)) continue
                    if (c.switchFaction(nf, true, true)) defected++
                } catch (e) { missed(e) }
            }
        }
    } else if (mf != null) vassalize(nf, mf)
    if (first != null) {
        local x = 0, y = 0; try { x = first.tileX; y = first.tileY } catch (e) { missed(e) }
        local placed = false
        foreach (d in [[1, 0], [0, 1], [-1, 0], [0, -1], [1, 1], [-1, -1], [2, 0], [0, 2]]) if (!placed) placed = spawnArmy(nf, b, x + d[0], y + d[1])
    }
    local line = title + " (" + why + "): " + taken + " settlements from " + baseName(master) + (defected > 0 ? (", " + defected + " generals defect") : "")
    log(line)
    try { if ("dlva_news" in getroottable()) ::dlva_news(line) } catch (e) { missed(e) }
    local me = null; foreach (f in factions()) if (isPlayer(f)) me = fname(f)
    if (me != null && (me in takeFrom)) {
        local body = b.desc + "\n\n" + taken + " of your settlements now answer to the " + title + "." +
                     (b.kind == "revolt" ? "\n\nThey are at war with you." : "\n\nIt rules them as your vassal.")
        try { if ("showHistoricEvent" in ::game) ::game.showHistoricEvent(CFG.eventPicture, title, body) } catch (e) { log("popup failed: " + e) }
    }
    scanMap()
    return "fired"
}
local function roundStep() {
    local s = store(); local t = turnNow()
    if (s.lastTurn == t) return
    s.lastTurn = t
    scanMap()
    local me = null; foreach (f in factions()) if (isPlayer(f)) me = fname(f)
    foreach (b in BREAKAWAYS) {
        if ((b.id in s.fired) || yearNow() < b.minYear) continue
        local cnt = holders(b), master = null, best = 0
        foreach (o, n in cnt) if (n > best) { best = n; master = o }
        if (master == null || best < b.minHeld) continue
        if (b.aiOnly && master == me) continue
        if ((random() % 100) < b.chance) try { fire(b, "year " + yearNow()) } catch (e) { log("fire " + b.id + ": " + e) }
    }
}
local function onLoad() {
    try { foreach (fn, nm in store().names) { local f = factionByName(fn); if (f != null) rename(f, nm) } log("loaded: " + BREAKAWAYS.len() + " breakaways, " + store().fired.len() + " fired") } catch (e) { log("load: " + e) }
}
::events.on("campaignMapLoaded", @(...) onLoad())
::events.on("FactionTurnStart", function(e) {
    local f = null; try { f = e.faction } catch (x) { missed(x) }
    try { if (f == null || isPlayer(f)) roundStep() } catch (x) { log("round: " + x) }
})

function dlva_break_status() {
    scanMap()
    local out = ""
    foreach (b in BREAKAWAYS) {
        local l = b.name + ": "
        if (b.id in store().fired) l += "happened (from " + baseName(store().fired[b.id].master) + ")"
        else {
            local cnt = holders(b), master = null, best = 0
            foreach (o, n in cnt) if (n > best) { best = n; master = o }
            l += "from " + b.minYear + "; " + (master == null ? "no colonial holder" : (baseName(master) + " holds " + best + "/" + b.minHeld))
        }
        log(l); out += l + "\n"
    }
    return out
}
function dlva_break_force(id) { scanMap(); if (!(id in BYID)) return "no such event"; return fire(BYID[id], "console") }

// A plain function is local to this file: put these on the root table for the console and other scripts.
::dlva_break_status <- dlva_break_status
::dlva_break_force <- dlva_break_force
