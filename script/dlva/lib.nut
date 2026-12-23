// ============================================================================
// dlva/lib.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// The helpers every script here shares: the campaign, its factions, towns, wars and characters, and logging.
// Works on Medieval II and Rome. Take what you need by name:
//
//     let { factions, isPlayer, atWar, logger, catcher } = require("dlva.lib")
//     local log = logger("[MY SCRIPT] ")        // log("text") prints one line with your prefix
//     local missed = catcher("[MY SCRIPT] ")    // catch (e) { missed(e) } instead of catch (e) {}
//
// SETTINGS
//   VERBOSE: false (default) prints an error that was caught only when it names a member the engine does not have,
//   which
//   means a typing mistake or a changed engine. true prints every kind of caught error, once each.
//
// NEEDS
//   ::dlvaGame (dlva/game_core.nut)
//
// NOTES
//   Caught errors are never thrown away: sq ::dlva_missed() lists them all, with a count, whatever VERBOSE says.
// ============================================================================
require("dlva.game_core")
let math = require("math")

local VERBOSE = false

// ------------------------------------------------------------------ logging
local function logger(prefix) { return function(m) { println(prefix + m) } }

local MISSED = {}                 // prefix + error -> how often
// The function to call in a catch block. Each different error is printed once, then only counted.
local function catcher(prefix) {
    return function(e) {
        local text = e == null ? "null" : e.tostring(), key = prefix + text
        if (key in MISSED) { MISSED[key]++; return }
        MISSED[key] <- 1
        if (VERBOSE || text.indexof("does not exist") != null) println(prefix + "error: " + text)
    }
}
::dlva_missed <- function() {
    local keys = MISSED.keys()
    keys.sort()
    foreach (k in keys) println(k + "  x" + MISSED[k])
    return keys.len() + " different errors caught"
}
// A log line that is printed once per key.
local function warner(prefix) {
    local seen = {}
    return function(key, m) { if (key in seen) return; seen[key] <- true; println(prefix + m) }
}
local missed = catcher("[LIB] "), libLog = logger("[LIB] ")

// ------------------------------------------------------------------ values
local function truthy(v) { return v == true || v == 1 }
local function num(v, other) { if (v == null) return other; try { return v.tofloat() } catch (e) { return other } }
local function whole(v) { return num(v, 0.0).tointeger() }
// A member of an engine object, or null when it has none. Functions are called.
local function get(o, k) {
    if (o == null) return null
    try { local v = o[k]; return typeof v == "function" ? v.call(o) : v } catch (e) { missed(e); return null }
}
local function has(list, v) { return list != null && v != null && list.indexof(v) != null }
local function asText(v) { return v == null ? "" : v.tostring() }
local function clamp(v, low, high) { return v < low ? low : v > high ? high : v }
// Tiles between two places (a diagonal step counts as one).
local function far(x1, y1, x2, y2) { return math.max(math.abs(x1 - x2), math.abs(y1 - y2)) }
// The same text always gives the same number.
local function hash(s) {
    local h = 2166136261
    foreach (ch in s) h = ((h ^ ch) * 16777619) & 0x7fffffff
    return h
}
local function roll100() { return math.rand() % 100 }        // 0 to 99
local function random() { return math.rand() }

// ------------------------------------------------------------------ the campaign
local function campaign() { try { return ::Campaign.current() } catch (e) { missed(e); return null } }
local function openCampaign() { local c = campaign(); return c != null && c.isOpen ? c : null }
local function turnNow() { local c = campaign(); return c == null ? -1 : c.turnNumber }       // -1 outside a campaign
local function yearNow() { local c = campaign(); return c == null ? 0 : c.year.tointeger() }
local function turnsPerYear() { return ::dlvaGame.turnsPerYear() }
// A number of quarter years in turns, at least one.
local function quartersInTurns(n) { return math.max(1, (n * turnsPerYear() + 2) / 4) }
local function counter(name) { local v = ::game.eventCounter(name); return v == null ? 0 : v }
local function setCounter(name, v) {
    if (counter(name) == v) return true
    try { if (::game.setEventCounter(name, v) != false) return true } catch (e) { missed(e) }
    libLog("the engine refused event counter " + name + " = " + v)
    return false
}

// ------------------------------------------------------------------ factions
local function fname(f) { return f == null ? null : f.name }
local function factions() {
    local out = []
    for (local i = 0, n = ::game.factionCount(); i < n; i++) { local f = ::game.faction(i); if (f != null) out.append(f) }
    return out
}
local function factionById(id) {
    if (id == null || id < 0) return null
    local c = campaign()
    return c == null ? null : c.factionById(id)
}
local IDS = {}                    // faction name -> id, so a name is only searched for once
local function factionByName(name) {
    if (name in IDS) { local f = factionById(IDS[name]); if (f != null && f.name == name) return f }
    local found = null
    foreach (f in factions()) { IDS[f.name] <- f.id; if (f.name == name) found = f }
    return found
}
local function isPlayer(f) { return f != null && truthy(f.isPlayerControlled) }
local function isRebel(f) { return f != null && f.name == "slave" }
local function playerFaction() {
    local f = ::game.localFaction()
    if (f != null) return f
    foreach (x in factions()) if (isPlayer(x)) return x
    return null
}
// Alive in the engine's eyes and holding a town.
local function alive(f) { return f != null && f.valid && ::dlvaGame.isAlive(f) && f.settlementCount > 0 }
local function displayName(f) { return f == null ? "?" : f.displayName != null && f.displayName != "" ? f.displayName : f.name }
local function rename(f, title) {
    try { f.displayName = title; if (f.displayName == title) return true } catch (e) { missed(e) }
    libLog(fname(f) + " could not be renamed to " + title)
    return false
}
local function money(f) { return f == null ? 0 : f.money }
local function addMoney(f, n) { if (f != null && n != 0) f.money = f.money + n }
local function cultureOf(f) { local n = f == null ? null : ::game.cultureName(f.cultureId); return n == null ? "" : n.tolower() }
// The realm's faith in lower case; on Rome its strongest belief, or else its culture.
local function faithOf(f) { return f == null ? "" : ::dlvaGame.faithOf(f) }

// ------------------------------------------------------------------ between factions
// The record two realms keep of each other (factions or faction ids), or null.
local function diplomacy(a, b) {
    local c = campaign()
    if (a == null || b == null || c == null) return null
    return c.diplomacyWith(typeof a == "integer" ? a : a.id, typeof b == "integer" ? b : b.id)
}
// word: "war", "alliance", "peace", "trade" or "suzerain" (Enum.DiplomaticRelation)
local function related(a, b, word) { local c = campaign(); return a != null && b != null && c != null && c.checkStance(::Enum.DiplomaticRelation[word], a, b) == true }
let WAR = 600         // FactionDiplomacy.state: 0 allied, 100 suspicious, 200 neutral, 400 hostile, 600 at war
local function atWar(a, b) { local d = diplomacy(a, b); return d != null && d.state == WAR }
local function allied(a, b) { return related(a, b, "alliance") }
local function relate(a, b, word) {
    try { if (campaign().setStance(::Enum.DiplomaticRelation[word], a, b) != false) return true } catch (e) { missed(e) }
    libLog("the engine refused " + word + " between " + fname(a) + " and " + fname(b))
    return false
}
local function isVassalOf(vassal, lord) { local d = vassal == null || lord == null || vassal.id == lord.id ? null : diplomacy(vassal, lord); return d != null && d.isProtectorate == true }
// Makes one realm the vassal of another. Which side of the call is the lord differs between builds, so the result is read back.
local function vassalize(vassal, lord) {
    local c = campaign(), R = ::Enum.DiplomaticRelation
    c.setStance(R.suzerain, lord, vassal)
    if (isVassalOf(vassal, lord)) return true
    if (isVassalOf(lord, vassal)) c.setStance(R.peace, lord, vassal)
    c.setStance(R.suzerain, vassal, lord)
    if (isVassalOf(vassal, lord)) return true
    libLog(fname(vassal) + " could not be made a vassal of " + fname(lord))
    return false
}
local function lordOf(vassal) { foreach (f in factions()) if (isVassalOf(vassal, f)) return f; return null }

// ------------------------------------------------------------------ the map
local REGIONS = { count = -1, byName = {} }
local function regions() {
    local out = []
    for (local i = 0, n = ::stratMap.regionCount(); i < n; i++) { local r = ::stratMap.region(i); if (r != null) out.append(r) }
    return out
}
local function regionByName(name) {
    if (REGIONS.count != ::stratMap.regionCount()) {
        REGIONS.count = ::stratMap.regionCount()
        REGIONS.byName = {}
        foreach (i, r in regions()) REGIONS.byName[r.name] <- r.id
    }
    return name in REGIONS.byName ? ::stratMap.region(REGIONS.byName[name]) : null
}
local function townOf(region) { return region == null ? null : region.settlement }
local function townName(town) { return town == null ? "?" : town.displayName }
local function towns(f) {
    local out = []
    for (local i = 0; i < f.settlementCount; i++) { local s = f.settlement(i); if (s != null) out.append(s) }
    return out
}
local function capitalOf(f) { return f == null ? null : f.capital != null ? f.capital : f.settlement(0) }
// Hands a town with its garrison and lord to another faction. Answers whether it changed hands.
local function give(town, f) {
    try { town.changeOwner(f, false); if (town.owner.id == f.id) return true } catch (e) { missed(e) }
    libLog(townName(town) + " could not be handed to " + fname(f))
    return false
}
// A free tile of the town's own region beside it, as [x, y], or null. taken: a tile to leave out.
let RING = [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [-1, -1], [1, -1], [-1, 1], [2, 0], [-2, 0], [0, 2], [0, -2],
              [2, 2], [-2, -2], [2, -2], [-2, 2], [3, 0], [-3, 0], [0, 3], [0, -3], [3, 3], [-3, -3]]
local function freeTile(town, taken = null) {
    foreach (d in RING) {
        local x = town.tileX + d[0], y = town.tileY + d[1]
        if (taken != null && taken[0] == x && taken[1] == y) continue
        if (::game.isTileFree(x, y) && ::game.tileRegionId(x, y) == town.regionId) return [x, y]
    }
    return null
}

// ------------------------------------------------------------------ characters
local function characters(f) {
    local out = []
    for (local i = 0; i < f.characterCount; i++) { local c = f.character(i); if (c != null) out.append(c) }
    return out
}
local function records(f) {
    local out = []
    for (local i = 0; i < f.characterRecordCount; i++) { local r = f.characterRecord(i); if (r != null) out.append(r) }
    return out
}
local function living(r) { return r != null && r.isAlive == true }
local function sameRecord(a, b) { return a != null && b != null && a.index == b.index && a.fullName == b.fullName }
local function traitLevel(r, trait) { local v = r == null ? null : r.traitLevel(trait); return v == null ? 0 : v }
local function setTrait(r, trait, level) {
    if (r == null || traitLevel(r, trait) == level) return
    if (level <= 0) r.removeTrait(trait); else r.addTrait(trait, level)
}
// The engine logs an error for an ancillary name it does not know, so ask here first.
local ANCILLARIES = { names = null }
local function ancillary(name) {
    if (ANCILLARIES.names == null) {
        ANCILLARIES.names = {}
        for (local i = 0; i < ::vnv.ancillaryCount(); i++) ANCILLARIES.names[::vnv.ancillaryAt(i).name] <- true
    }
    return name in ANCILLARIES.names ? ::vnv.ancillary(name) : null
}
// Adds units (a list of export_descr_unit types) to an army. Answers how many came.
local function addUnits(army, units, experience = 0) {
    local n = 0
    foreach (u in units) if (army.createUnit(u, experience, 0, 0, -1) != null) n++; else libLog("could not raise " + u)
    return n
}
// The army standing in a town; an empty town gets a garrison first. May still be null.
local function garrisonOf(town) { local a = town.army; return a != null ? a : town.createGarrisonArmy() }
// Raises an army for f under a new general, with his bodyguard. units: a list of export_descr_unit types.
// guardType: his bodyguard's type; the realm's own general_unit when left out. Answers the army, or null.
local function raiseArmy(f, first, last, age, x, y, units, guardType = null) {
    local guard = guardType == null ? ::units.generalUnit(f.id, false) : ::units.get(guardType)
    if (guard == null) { libLog(fname(f) + " has no bodyguard unit (a general_unit its faction owns)"); return null }
    local army = f.spawnArmy(first, last, ::Enum.CharacterType.namedCharacter, "", "", x, y, age, true, 0, guard.index, 2, 0, 0, -1)
    if (army == null) { libLog("no army for " + fname(f) + " at " + x + "," + y); return null }
    addUnits(army, units, 1)
    return army
}

// ------------------------------------------------------------------ the scripts themselves
// Whether the player has this script switched on (Options in the panel; on when there is no Options page).
local function switchedOn(id) { return !("dlvaOptionOn" in getroottable()) || ::dlvaOptionOn(id) }
// How a script is set in dlva/scripts.nut: "on", "off" or "log" (change nothing, only write what would happen).
local SCRIPTS = require("dlva.scripts").RUN
local function mode(id) { return id in SCRIPTS ? SCRIPTS[id] : "on" }
local function listen(event, fn) { ::events.on(event, fn) }

return {
    logger, catcher, warner, truthy, num, whole, get, has, asText, clamp, far, hash, roll100, random,
    campaign, openCampaign, turnNow, yearNow, turnsPerYear, quartersInTurns, counter, setCounter,
    fname, factions, factionById, factionByName, isPlayer, isRebel, playerFaction, alive, displayName, rename, money, addMoney, cultureOf, faithOf,
    diplomacy, related, atWar, allied, relate, isVassalOf, vassalize, lordOf,
    regions, regionByName, townOf, townName, towns, capitalOf, give, freeTile,
    characters, records, living, sameRecord, traitLevel, setTrait, ancillary, addUnits, garrisonOf, raiseArmy,
    switchedOn, mode, listen
}
