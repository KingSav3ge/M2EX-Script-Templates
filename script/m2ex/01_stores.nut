// ============================================================================
// 01_stores.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence. Idea: Tato (M2EX Discord).
//
// Stores of materials, such as iron, timber and wool, that other scripts can ask for beside gold. Each turn a
// realm lays in some from the resources on its own land. field_replenishment.nut then takes a share of a unit's
// materials for its new men, and foraging.nut brings in some of the enemy's.
//
//   ::dlvaStores.of(faction, "iron")            how much the realm has
//   ::dlvaStores.has(faction, cost)             cost is a table: { iron = 2.5, wool = 1.0 }
//   ::dlvaStores.take(faction, cost)            ::dlvaStores.add(faction, cost)
//   ::dlvaStores.forMen(unitType, share)        what that share of a full unit costs
//
// SETTINGS
//   ON = false (the default): the other scripts then ask for gold only.
//   A mod that keeps its own stores can put them in OWN; nothing is laid in here then.
//
// NEEDS
//   ::persistent.dlvaStores
// Console: sq ::dlva_stores("england")   Log: "[STORES]".
// ============================================================================
// ======================================================================== MODDER DATA
local CONFIG = {
    ON = false,
    MOD = null,                 // your mod folder name; null runs under any mod
    MATERIALS = ["iron", "timber", "wool"],     // names from Enum.ResourceType
    YIELD = 10,                 // laid in each turn for each such resource on the realm's land; a mine must be built
    START = 100,                // what a realm has of each to begin with
    MOST = 1000,                // and the most it can keep of each
    // What a full unit needs, by its category in export_descr_unit.txt. UNITS goes before it, by unit name.
    CATEGORY = { infantry = { iron = 10, wool = 10 }, cavalry = { iron = 20, wool = 10 }, siege = { iron = 5, timber = 40 } },
    UNITS = { ["Peasants"] = { wool = 5 }, ["Peasant Archers"] = { timber = 10, wool = 5 }, ["Longbowmen"] = { timber = 20, wool = 10 } },
    OWN = null,                 // your own stores: { get = @(faction, name) amount, put = function(faction, name, amount) {} }
}
// ==================================================================== END MODDER DATA

local function log(m) { try { println("[STORES] " + m) } catch (e) {} }
local function active() {
    if (!CONFIG.ON) return false
    if (CONFIG.MOD == null) return true
    try { return ::game.modName() == CONFIG.MOD } catch (e) { return false }
}
local function store() {
    if (!("dlvaStores" in ::persistent)) ::persistent.dlvaStores <- {}
    return ::persistent.dlvaStores
}
local function of(f, name) {
    if (CONFIG.OWN != null) return CONFIG.OWN.get(f, name)
    local S = store(), k = "f" + f.id
    return k in S && name in S[k] ? S[k][name] : CONFIG.START
}
local function put(f, name, n) {
    if (n < 0) n = 0
    if (CONFIG.OWN != null) { CONFIG.OWN.put(f, name, n); return }
    local S = store(), k = "f" + f.id
    if (!(k in S)) S[k] <- {}
    S[k][name] <- n > CONFIG.MOST ? CONFIG.MOST : n
}
local function tenth(x) { return (x * 10 + 0.5).tointeger() / 10.0 }
local function has(f, cost) { foreach (name, n in cost) if (of(f, name) < n) return false; return true }
local function take(f, cost) { foreach (name, n in cost) put(f, name, tenth(of(f, name) - n)) }
local function add(f, cost) { foreach (name, n in cost) put(f, name, tenth(of(f, name) + n)) }
local function forMen(t, share) {
    local full = {}, out = {}
    if (t.name in CONFIG.UNITS) full = CONFIG.UNITS[t.name]
    else foreach (c, m in CONFIG.CATEGORY) if (::Enum.UnitCategory?[c] == t.category) full = m
    foreach (name, n in full) { local x = tenth(n * share); if (x > 0) out[name] <- x }
    return out
}
// What the region's own resources give in a turn.
local function fromRegion(r, share = 1.0) {
    local out = {}
    for (local i = 0; i < r.resourceCount; i++) {
        local m = r.resource(i)
        if (m == null || (m.hasMine && !m.mineBuilt)) continue
        foreach (name in CONFIG.MATERIALS) if (::Enum.ResourceType?[name] == m.id) out[name] <- (name in out ? out[name] : 0.0) + CONFIG.YIELD * share
    }
    foreach (name in CONFIG.MATERIALS) if (name in out) out[name] = tenth(out[name])
    return out
}
// "10 iron, 2.5 wool"
local function text(cost) {
    local out = []
    foreach (name in CONFIG.MATERIALS) if (name in cost && cost[name] > 0) {
        local n = cost[name], w = n.tointeger()
        out.append((w == n ? w : n) + " " + name)
    }
    return ", ".join(out)
}
::dlvaStores <- { active = active, of = of, has = has, take = take, add = add, forMen = forMen, fromRegion = fromRegion, text = text }

::events.on("FactionTurnStart", function(e) {
    if (!active() || CONFIG.OWN != null) return
    try {
        local f = e.faction
        if (f == null || f.name == "slave") return
        for (local i = 0; i < f.settlementCount; i++) {
            local s = f.settlement(i), r = s == null || s.siegeCount > 0 ? null : ::stratMap.region(s.regionId)
            if (r != null && r.faction != null && r.faction.id == f.id) add(f, fromRegion(r))
        }
    } catch (x) { log("turn: " + x) }
})
::dlva_stores <- function(name) {
    for (local i = 0; i < ::game.factionCount(); i++) {
        local f = ::game.faction(i)
        if (f == null || f.name != name) continue
        local all = {}
        foreach (m in CONFIG.MATERIALS) all[m] <- of(f, m)
        return name + ": " + text(all) + (active() ? "" : " (switched off)")
    }
    return "no faction called " + name
}
log("loaded" + (CONFIG.ON ? "" : " (off)"))
