// ============================================================================
// foraging.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence. Idea: Tato (M2EX Discord).
//
// Armies standing in the open in a region of a faction they are at war with live off the land. At the start of
// their owner's turn they bring in a share of that region's settlement income: more where the land is already
// devastated, less for a small army, and less each turn the same region is foraged in a row. The gold comes out
// of nobody's treasury. The player, the AI and (for the wear on the region only) rebels all count.
//
// SETTINGS
//   CONFIG below. LIVE = false (the default) only writes to the log what would be paid.
//   The gold is added to the treasury directly, so it is not part of the income forecast.
//
// NEEDS
//   ::persistent.dlvaForaging
// Console: sq ::dlva_foraging_status()   Log: "[FORAGE]".
// ============================================================================
// ======================================================================== MODDER DATA
local CONFIG = {
    LIVE = false,
    MOD = null,                 // your mod folder name; null runs under any mod
    SHARE = 0.10,               // of the settlement's income, for a full army on untouched land
    DEVASTATED_BONUS = 0.5,     // up to half as much again where all the farmland is devastated
    FULL_ARMY = 12,             // units; a smaller army brings in proportionally less
    MIN_UNITS = 3,              // smaller bands find nothing
    WEAR = 0.25,                // each turn in a row takes this much off
    REST = 4,                   // turns without foraging until a region is fresh again
    AI = true,
    PLAYER = true,
}
// ==================================================================== END MODDER DATA

local function log(m) { try { println("[FORAGE] " + m) } catch (e) {} }
local function active() {
    if (CONFIG.MOD == null) return true
    try { return ::game.modName() == CONFIG.MOD } catch (e) { return false }
}
local function isPlayer(f) { try { return f.isPlayerControlled == 1 || f.isPlayerControlled == true } catch (e) { return false } }
local function store() {
    if (!("dlvaForaging" in ::persistent)) ::persistent.dlvaForaging <- { land = {} }
    return ::persistent.dlvaForaging
}
local function turnNow() { try { return ::Campaign.current().turnNumber } catch (e) { return -1 } }
local function outside(a) {
    try { return !a.isNavy && a.transportingNavy == null && a.inSettlement() == null && a.inFort() == null } catch (e) { return false }
}
local function income(s) {
    try {
        local t = s.stats()
        if (t != null && t.totalIncome > 0) return t.totalIncome
    } catch (e) {}
    return 0
}
// How many turns in a row this region has been foraged, before this one.
local function worn(key, now) {
    local L = store().land
    if (!(key in L)) return 0
    return now - L[key].turn > CONFIG.REST ? 0 : L[key].row
}
// What the armies of one faction in one region bring in.
local function yieldOf(r, units, now) {
    if (units < CONFIG.MIN_UNITS) return 0
    local size = units >= CONFIG.FULL_ARMY ? 1.0 : units.tofloat() / CONFIG.FULL_ARMY
    local waste = 0.0
    try { if (r.fertileTileCount > 0) waste = r.devastatedTileCount.tofloat() / r.fertileTileCount } catch (e) {}
    if (waste > 1.0) waste = 1.0
    local tired = 1.0 - CONFIG.WEAR * worn("r" + r.id, now)
    if (tired <= 0.0) return 0
    return (income(r.settlement) * CONFIG.SHARE * size * (1.0 + waste * CONFIG.DEVASTATED_BONUS) * tired).tointeger()
}

::events.on("FactionTurnStart", function(e) {
    if (!active()) return
    local f = null
    try { f = e.faction } catch (x) {}
    if (f == null) return
    local rebels = f.name == "slave"
    if (!rebels && (isPlayer(f) ? !CONFIG.PLAYER : !CONFIG.AI)) return
    local now = turnNow(), here = {}
    if (now < 0) return
    for (local i = 0; i < f.armyCount; i++) {
        try {
            local a = f.army(i)
            if (a == null || !outside(a)) continue
            local r = ::stratMap.region(a.regionId), o = r == null ? null : r.faction
            if (o == null || o.id == f.id || o.name == "slave" || !a.isEnemyToFaction(o)) continue
            if (!(r.id in here)) here[r.id] <- { region = r, units = 0 }
            here[r.id].units += a.unitCount
        } catch (x) { log("army: " + x) }
    }
    foreach (id, h in here) {
        local gold = yieldOf(h.region, h.units, now)
        if (h.units < CONFIG.MIN_UNITS) continue
        local key = "r" + id, row = worn(key, now)
        if (CONFIG.LIVE) {
            local L = store().land
            // several factions may forage one region in the same turn: that is still one turn of wear
            if (!(key in L) || L[key].turn != now) L[key] <- { turn = now, row = row + 1 }
            if (!rebels && gold > 0) try { f.money = f.money + gold } catch (x) { log("pay: " + x) }
        }
        if (!rebels) log((CONFIG.LIVE ? "" : "dry run: ") + f.name + " forages " + h.region.name + ": " + gold + " (" + h.units + " units, " + row + " turns running)")
    }
})
::dlva_foraging_status <- function() {
    local n = 0, now = turnNow()
    foreach (k, v in store().land) if (now - v.turn <= CONFIG.REST) { n++; log(k + ": " + v.row + " turns, last on turn " + v.turn) }
    return n + " regions worn by foraging"
}
log("loaded" + (CONFIG.LIVE ? "" : " (dry run)"))
