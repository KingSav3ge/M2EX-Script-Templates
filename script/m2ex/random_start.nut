// ============================================================================
// random_start.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence. Idea: emperorofthegreatunknown (M2EX Discord).
//
// Random starting positions, DRY RUN ONLY: at the start of a new campaign it draws a new home for every realm
// and writes the plan to the log. Nothing on the map changes, and there is no switch that makes it. Read some
// plans first; the step that carries one out will come once they look right.
//
// The plan: each realm gets a random capital, away from the others where it can be, and then spreads to
// neighbouring regions, one at a time in turn, until it has its towns. The towns left over go to the rebels.
// Armies with a general are dealt out over the realm's new towns, capital first; agents go to the capital and
// fleets to the first new town with a port.
//
// SETTINGS
//   CONFIG below: how many towns and armies a realm gets, who stays at home, and regions nobody may start in.
//
// NEEDS
//   nothing else.
// Console: sq ::dlva_random_start(123)   another draw; the same number always gives the same plan on the same
//          map, 0 picks one.   The plan is kept in ::dlvaRandomStart.   Log: "[RSTART]".
// ============================================================================
// ======================================================================== MODDER DATA
local CONFIG = {
    MOD = null,                     // your mod folder name; null runs under any mod
    SEED = 0,                       // a number for the same draw in every campaign; 0 for a new one each time
    TOWNS = null,                   // [least, most] towns for a realm, or null: as many as it has now
    ARMIES = null,                  // [least, most] armies with a general, or null: as many as it has now
    APART = 6,                      // capitals drawn for each realm; the one farthest from its rivals wins. 1: any
    STAY = ["papal_states", "aztecs", "mongols", "timurids"],      // realms that keep their own lands
    SKIP = ["North_America", "Caribbean_Isles", "Tlaxcala_Province", "Cholula_Province", "Tenochtitlan_Province", "Brazil"],
}
// ==================================================================== END MODDER DATA

local function log(m) { try { println("[RSTART] " + m) } catch (e) {} }
local rand = null
try { rand = require("math").rand } catch (e) {}
local DICE = { v = 1 }
local function roll(n) {            // 0 .. n-1, from the plan's own number
    DICE.v = (DICE.v * 1103515245 + 12345) & 0x7FFFFFFF
    return (DICE.v >> 8) % n
}
local function between(range, now) { return range == null ? now : range[0] + roll(range[1] - range[0] + 1) }
local function gap(a, b) { local x = a.x - b.x, y = a.y - b.y; return x * x + y * y }

// Every region with a town: { id, name, x, y, owner, port, next = [ids], to = the realm that gets it, or null }
local function readMap() {
    local out = {}
    for (local i = 0; i < ::stratMap.regionCount(); i++) {
        local r = ::stratMap.region(i), s = r == null || r.isSea ? null : r.settlement
        if (s == null) continue
        local next = []
        for (local j = 0; j < r.neighbourCount; j++) { local n = r.neighbour(j); if (n != null) next.append(n.regionId) }
        out[i] <- { id = i, name = r.name, town = s.displayName, x = s.tileX, y = s.tileY, owner = s.owner.id, port = s.port != null, next = next, to = null }
    }
    return out
}
// Every realm that holds a town, rebels left out.
local function readRealms(land, rebels) {
    local out = []
    for (local i = 0; i < ::game.factionCount(); i++) {
        local f = ::game.faction(i)
        if (f == null || f.id == rebels || f.settlementCount == 0) continue
        local r = { id = f.id, name = f.name, stay = CONFIG.STAY.indexof(f.name) != null, was = f.capital, armies = [], agents = 0, fleets = 0, loose = 0, towns = [], want = 0, moves = [] }
        r.was = r.was == null ? "?" : r.was.displayName
        foreach (t in land) if (t.owner == f.id) r.want++
        for (local j = 0; j < f.characterCount; j++) {
            local c = f.character(j)
            if (c == null) continue
            local a = c.army
            if (a != null && a.isNavy) r.fleets++
            else if (c.isGeneral()) r.armies.append(c.record.displayName)
            else r.agents++
        }
        for (local j = 0; j < f.armyCount; j++) { local a = f.army(j); if (a != null && !a.isNavy && a.leader == null) r.loose++ }
        out.append(r)
    }
    return out
}
local function take(r, t, free) { t.to = r.id; r.towns.append(t); free.$rawdelete(t.id) }
local function pick(list) { return list[roll(list.len())] }
local function listOf(land, free) {             // in id order, so that a number always gives the same plan
    local out = []
    foreach (id, _ in free) out.append(land[id])
    out.sort(@(a, b) a.id <=> b.id)
    return out
}

local function plan(seed) {
    DICE.v = seed & 0x7FFFFFFF
    for (local i = 0; i < 4; i++) roll(2)
    local c = ::Campaign.current(), land = readMap(), realms = readRealms(land, c.slaveFactionId), free = {}, fixed = {}
    foreach (r in realms) if (r.stay) fixed[r.id] <- r
    foreach (id, t in land) {
        if (t.owner in fixed) { t.to = t.owner; fixed[t.owner].towns.append(t) }
        else if (CONFIG.SKIP.indexof(t.name) != null) t.to = c.slaveFactionId
        else free[id] <- true
    }
    local movers = realms.filter(@(r) !r.stay), homes = []
    foreach (r in realms) if (r.stay && r.towns.len() > 0) homes.append(r.towns[0])
    for (local i = movers.len() - 1; i > 0; i--) { local j = roll(i + 1), x = movers[i]; movers[i] = movers[j]; movers[j] = x }
    // capitals first, so that nobody is crowded out
    foreach (r in movers) {
        r.want = between(CONFIG.TOWNS, r.want)
        local all = listOf(land, free), best = null, far = -1
        if (all.len() == 0) break
        for (local i = 0; i < CONFIG.APART || i == 0; i++) {
            local t = pick(all), d = 0x7FFFFFFF
            foreach (h in homes) { local g = gap(t, h); if (g < d) d = g }
            if (d > far) { far = d; best = t }
        }
        take(r, best, free)
        homes.append(best)
    }
    // then a town each in turn, next to what they have; across the water when there is nothing left next door
    for (local more = true; more;) {
        more = false
        foreach (r in movers) {
            if (r.towns.len() == 0 || r.towns.len() >= r.want || free.len() == 0) continue
            local near = {}
            foreach (t in r.towns) foreach (n in t.next) if (n in free) near[n] <- true
            local home = r.towns[0], next = null
            if (near.len() > 0) {
                // of two drawn, the one nearer the capital: realms stay in one piece
                local l = listOf(land, near), a = pick(l), b = pick(l)
                next = gap(b, home) < gap(a, home) ? b : a
            } else foreach (t in listOf(land, free)) if (next == null || gap(t, home) < gap(next, home)) next = t
            take(r, next, free)
            more = true
        }
    }
    foreach (id, _ in free) land[id].to = c.slaveFactionId
    foreach (r in movers) {
        if (r.towns.len() == 0) continue
        local n = between(CONFIG.ARMIES, r.armies.len())
        r.short <- n > r.armies.len() ? n - r.armies.len() : 0
        r.over <- n < r.armies.len() ? r.armies.len() - n : 0
        foreach (i, a in r.armies) if (i < n) r.moves.append({ who = a, to = r.towns[i % r.towns.len()] })
        r.dock <- r.towns.filter(@(t) t.port)?[0]
    }
    return { seed = seed, realms = realms, movers = movers, land = land, free = free.len() }
}
local function many(n, what) { return n + " " + what + (n == 1 ? "" : "s") }
local function names(l) { return l.len() == 0 ? "none" : ", ".join(l) }
local function show(p) {
    log("DRY RUN, nothing moves. Plan " + p.seed + ": " + p.movers.len() + " realms on " + p.land.len() + " towns, " + p.free + " left to the rebels")
    foreach (r in p.movers) {
        if (r.towns.len() == 0) { log(r.name + ": NO TOWN LEFT, stays where it is"); continue }
        log(r.name + ": " + r.was + " -> " + r.towns[0].town + ", " + many(r.towns.len(), "town") + ": " + names(r.towns.map(@(t) t.town)))
        if (r.towns.len() < r.want) log("  wanted " + many(r.want, "town") + ", but the map is full")
        log("  armies: " + names(r.moves.map(@(m) m.who + " to " + m.to.town)) + (r.short > 0 ? "; " + r.short + " more to raise" : "") + (r.over > 0 ? "; " + r.over + " to disband" : ""))
        local rest = []
        if (r.agents > 0) rest.append(many(r.agents, "agent") + " to the capital")
        if (r.fleets > 0) rest.append(many(r.fleets, "fleet") + (r.dock == null ? " left at sea: no port" : " to " + r.dock.town))
        if (r.loose > 0) rest.append(many(r.loose, "garrison") + " without a general to raise again")
        if (rest.len() > 0) log("  " + names(rest))
    }
    foreach (r in p.realms) if (r.stay) log(r.name + " stays at home")
}
local function draw(seed = 0) {
    if (::Campaign.current() == null) return "no campaign is open"
    if (seed == 0) seed = 1 + (rand == null ? 0 : rand() % 999999)
    local p = plan(seed)
    ::dlvaRandomStart <- p
    show(p)
    return "plan " + seed + " is in the log"
}
::dlva_random_start <- draw

// Once in a new campaign. Mod scripts load inside the first campaignMapLoaded, too late to hear it, so this also
// runs at the end of the file; the event serves a second campaign in the same session. The number is noted in the
// save, because the event comes again on every return to the map.
local function first() {
    try {
        local c = ::Campaign.current()
        if (c == null || c.turnNumber > 0 || "dlvaRandomSeed" in ::persistent) return
        if (CONFIG.MOD != null && ::game.modName() != CONFIG.MOD) return
        draw(CONFIG.SEED)
        ::persistent.dlvaRandomSeed <- ::dlvaRandomStart.seed
    } catch (e) { log("plan failed: " + e) }
}
::events.on("campaignMapLoaded", @(...) first())
log("loaded, dry run only")
first()
