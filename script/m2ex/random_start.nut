// ============================================================================
// random_start.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence. Idea: emperorofthegreatunknown (M2EX Discord).
//
// Random starting positions: at the start of a new campaign it draws a new home for every realm and writes the
// plan to the log. With LIVE = true it then carries the plan out: towns change hands, generals take their armies to
// their new towns, agents and fleets follow, and towns left without troops get a garrison.
//
// The plan: each realm gets a random capital, away from the others where it can be, and then spreads to
// neighbouring regions, one at a time in turn, until it has its towns. The towns left over go to the rebels.
// Armies with a general are dealt out over the realm's new towns, capital first; agents go to the capital and
// fleets to the first new town with a port.
//
// SETTINGS
//   LIVE = false (the default) only writes the plan.
//   CONFIG below: how many towns and armies a realm gets, who stays at home, and regions nobody may start in.
//
// NEEDS
//   nothing else.
// Console: sq ::dlva_random_start(123)   another draw; the same number always gives the same plan on the same
//          map, 0 picks one.
//          sq ::dlva_random_start_go()   carries out the last plan drawn, on the first turn only.   The plan is kept in ::dlvaRandomStart.   Log: "[RSTART]".
// ============================================================================
// ======================================================================== MODDER DATA
local CONFIG = {
    LIVE = false,
    MOD = null,                     // your mod folder name; null runs under any mod
    SEED = 0,                       // a number for the same draw in every campaign; 0 for a new one each time
    TOWNS = null,                   // [least, most] towns for a realm, or null: as many as it has now
    ARMIES = null,                  // [least, most] armies with a general, or null: as many as it has now
    APART = 6,                      // capitals drawn for each realm; the one farthest from its rivals wins. 1: any
    STAY = ["papal_states", "aztecs", "mongols", "timurids"],      // realms that keep their own lands
    GARRISON = 3,                   // units raised in a new town that no general and no old garrison goes to
    CONVERT = 0.6,                  // least share of a new town's people that takes the realm's faith; 0 leaves them alone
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
        local r = { id = f.id, name = f.name, stay = CONFIG.STAY.indexof(f.name) != null, was = f.capital, armies = [], agents = 0, fleets = 0, loose = 0, lords = [], towns = [], want = 0, moves = [] }
        r.was = r.was == null ? "?" : r.was.displayName
        foreach (t in land) if (t.owner == f.id) r.want++
        for (local j = 0; j < f.characterCount; j++) {
            local c = f.character(j)
            if (c == null) continue
            local a = c.army
            if (a != null && a.isNavy) r.fleets++
            else if (c.isGeneral()) { r.armies.append(c.record.displayName); r.lords.append(c) }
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
        foreach (i, a in r.armies) if (i < n) r.moves.append({ who = a, lord = r.lords[i], to = r.towns[i % r.towns.len()] })
        r.dock <- r.towns.filter(@(t) t.port)?[0]
    }
    local order = land.keys()
    order.sort(@(a, b) a <=> b)
    return { seed = seed, order = order, realms = realms, movers = movers, land = land, free = free.len() }
}
local function many(n, what) { return n + " " + what + (n == 1 ? "" : "s") }
local function names(l) { return l.len() == 0 ? "none" : ", ".join(l) }
local function show(p) {
    log((CONFIG.LIVE ? "Plan " : "DRY RUN, nothing moves. Plan ") + p.seed + ": " + p.movers.len() + " realms on " + p.land.len() + " towns, " + p.free + " left to the rebels")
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

// ---------------------------------------------------------------- carrying a plan out
local function factionOf(id) {
    for (local i = 0; i < ::game.factionCount(); i++) { local f = ::game.faction(i); if (f != null && f.id == id) return f }
    return null
}
// A free tile near x, y: on land in that region, or at sea when rid is null.
local function openTile(x, y, rid) {
    for (local d = 1; d <= 5; d++) for (local i = -d; i <= d; i++) for (local j = -d; j <= d; j++) {
        if (i != d && i != -d && j != d && j != -d) continue
        local t = ::stratMap.tile(x + i, y + j)
        if (t == null || t.isImpassable || t.characterCount > 0) continue
        if (rid == null) { if (!t.isLand && !t.hasDock) return t; continue }
        if (t.isLand && t.regionId == rid && !t.hasSettlement && !t.hasFort && !t.hasPort && !t.hasWatchtower && !t.hasRiver && !t.hasCliff) return t
    }
    return null
}
local function called(c) {
    try { if (c.record != null) return c.record.displayName } catch (e) {}
    try { return "a " + c.typeName } catch (e) { return "somebody" }
}
// A governor walks out alone and leaves his bodyguard in the garrison; whoever loses his bodyguard dies.
local function guardOf(c) {
    local a = c.army
    if (a != null) for (local i = 0; i < a.unitCount; i++) {
        local u = a.unit(i), g = u == null ? null : u.general
        if (g != null && g.x == c.x && g.y == c.y && called(g) == called(c)) return u
    }
    return null
}
local function bring(c, t, rid) {
    local to = openTile(t.x, t.y, rid), guard = null
    try { if (c.typeName == "named character") guard = guardOf(c) } catch (e) { log("guard: " + e) }
    try {
        if (to != null && c.relocate(to.x, to.y)) {
            local home = guard == null || !guard.valid ? null : guard.army
            if (home != null && (home.inSettlement() != null || home.inFort() != null)) {
                local own = c.createArmy()
                if (own != null) guard.army = own
                if (guard.army == null || guard.army.inSettlement() != null) log(called(c) + " left his bodyguard behind")
            }
            return true
        }
    } catch (e) { log("move: " + e) }
    log(called(c) + " finds no room near " + t.town)
    return false
}
// Disbands a stack but never a bodyguard, which would take its general with it.
local function disband(a) {
    for (local i = a.unitCount - 1; i >= 0; i--) { local u = a.unit(i); if (u != null && u.general == null) u.kill() }
}
// The unit types a stack is made of, without generals, ships and hired men.
local function kit(a) {
    local out = []
    if (a == null || a.isNavy) return out
    for (local i = 0; i < a.unitCount; i++) {
        local u = a.unit(i)
        if (u != null && u.general == null && !u.isMercenary) out.append({ name = u.type.name, xp = u.experience })
    }
    return out
}
local function carryOut(p) {
    local rebels = ::Campaign.current().slaveFactionId, land = p.land, F = {}, kits = {}, spare = {}, held = {}, todo = [], stands = [], lost = 0
    foreach (r in p.movers) if (r.towns.len() == 0) return r.name + " got no town: nothing was moved. Ask for fewer towns in TOWNS."
    local townOf = @(t) ::stratMap.region(t.id).settlement
    for (local i = 0; i < ::game.factionCount(); i++) {
        local f = ::game.faction(i)
        if (f == null) continue
        F[f.id] <- f; kits[f.id] <- []; spare[f.id] <- []; held[f.id] <- 0
        for (local j = 0; j < f.armyCount; j++) kits[f.id].extend(kit(f.army(j)))
    }
    foreach (id in p.order) {
        local t = land[id]
        t.now <- townOf(t).owner.id
        held[t.now]++
        if (t.now != t.to) todo.append(t)
    }
    // 1. Everybody walks out, straight to where he is going, so that nobody is driven out when the towns change hands.
    foreach (r in p.movers) {
        local f = F[r.id], agents = [], fleets = []
        for (local j = 0; j < f.characterCount; j++) {
            local c = f.character(j)
            if (c == null || c.markedForDeath || c.isGeneral()) continue
            if (c.army != null && c.army.isNavy) fleets.append(c); else if (c.visitingArmy == null) agents.append(c)
        }
        local seat = land[r.towns[0].id]
        foreach (m in r.moves) {
            if (!m.lord.valid) continue
            local a = m.lord.army, home = a == null ? null : a.inSettlement()
            if (m.lord.visitingArmy != null) continue           // he rides with another general
            if (home != null && home.regionId == m.to.id && m.to.now == r.id) continue
            if (bring(m.lord, m.to, m.to.id)) stands.append([m.lord, m.to])
        }
        for (local i = r.moves.len(); i < r.lords.len(); i++) {
            // more generals than ARMIES allows: family members stay with the realm, captains go home
            local c = r.lords[i], t = r.towns[i % r.towns.len()]
            if (!c.valid) continue
            if (c.typeName != "named character") { if (c.army != null) disband(c.army); c.kill() }
            else if (c.visitingArmy == null && bring(c, t, t.id)) stands.append([c, t])
        }
        foreach (c in agents) if (c.valid) bring(c, seat, seat.id)
        foreach (c in fleets) {
            if (!c.valid) continue
            local at = null
            try {
                local port = r.dock == null ? null : townOf(r.dock).port, d = port == null ? null : port.dockX()
                if (d != null) at = "x" in d ? { x = d.x, y = d.y } : { x = port.x, y = port.y }
            } catch (e) { log("dock: " + e) }
            bring(c, at == null ? { x = c.x, y = c.y, town = "the sea" } : { x = at.x, y = at.y, town = r.dock.town }, null)
        }
    }
    // 2. The garrisons that stay behind are raised again elsewhere. A rebel captain takes his men to another rebel town.
    local dens = todo.filter(@(t) t.to == rebels), den = 0
    local empty = function(t) {
        local a = townOf(t).army
        if (a == null) return
        if (a.leader != null && dens.len() > 0) {
            local to = dens[den++ % dens.len()]
            if (bring(a.leader, to, to.id)) { stands.append([a.leader, to]); return }
        }
        if (a.leader != null) return                            // the engine sees him out
        spare[t.now].append(kit(a))
        disband(a)
    }
    foreach (t in todo) empty(t)
    // 3. The towns. No realm is ever left without one, or the engine might count it dead: a realm about to lose its last
    // town is lent another first, and hands that back once it has its own.
    local hand = function(t, id) {
        local s = townOf(t), ok = false
        try { ok = s.changeOwner(F[id], false) != false && s.owner.id == id } catch (e) { log("town: " + e) }
        if (!ok) { lost++; log(t.town + " could not be handed to " + F[id].name); return false }
        held[t.now]--; held[id]++
        t.now = id
        return true
    }
    for (local round = 0; todo.len() > 0 && round < 500; round++) {
        local left = []
        foreach (t in todo) {
            if (t.now != rebels && held[t.now] < 2) { left.append(t); continue }
            hand(t, t.to)
        }
        if (left.len() == todo.len()) {
            local loan = null
            foreach (id in p.order) {
                local t = land[id]
                if (t.now != rebels || t.to != rebels) continue
                if (loan == null || (townOf(loan).army != null && townOf(t).army == null)) loan = t
            }
            if (loan == null) { lost += left.len(); log(left.len() + " towns keep their owner: no rebel town to lend"); break }
            empty(loan)
            if (!hand(loan, left[0].now)) break
            left.append(loan)
        }
        todo = left
    }
    // 4. Seats, faith, and troops within the walls.
    foreach (r in p.movers) {
        local f = F[r.id], s = townOf(r.towns[0])
        try { if (s.owner.id == r.id) f.capital = s } catch (e) { log("capital: " + e) }
        if (CONFIG.CONVERT > 0 && f.religionId >= 0) foreach (t in r.towns) {
            local x = townOf(t)
            try { if (x.owner.id == r.id && x.religion(f.religionId) < CONFIG.CONVERT) x.setReligion(f.religionId, CONFIG.CONVERT) } catch (e) { log("faith: " + e) }
        }
    }
    foreach (l in stands) {
        local s = townOf(l[1]), a = l[0].army
        try { if (a != null && s.army == null && s.owner.id == a.faction.id) s.army = a } catch (e) { log("garrison: " + e) }
    }
    local raised = 0
    foreach (id in p.order) {
        local t = land[id], s = townOf(t), o = t.now
        if (s.army != null && s.army.unitCount > 0) continue
        local men = spare[o].len() > 0 ? spare[o].remove(0) : []
        for (local i = 0; men.len() < CONFIG.GARRISON && kits[o].len() > 0; i++) men.append({ name = pick(kits[o]).name, xp = 0 })
        if (men.len() == 0) continue
        try {
            local a = s.createGarrisonArmy()
            foreach (m in men) if (a.createUnit(m.name, m.xp, 0, 0, -1) != null) raised++
        } catch (e) { log("raise: " + e) }
    }
    foreach (r in p.movers) if (F[r.id].isPlayerControlled == 1) try { ::stratMap.moveCamera(r.towns[0].x, r.towns[0].y) } catch (e) { log("camera: " + e) }
    return "plan " + p.seed + " carried out: " + p.movers.len() + " realms moved, " + raised + " units raised, " + (lost == 0 ? "no faults" : lost + " towns not handed over")
}
local WAIT = { ticks = -1 }
local function go() {
    local c = ::Campaign.current()
    if (c == null || !("dlvaRandomStart" in getroottable())) return "no plan is drawn"
    if (c.turnNumber > 0) return "only on the first turn"
    if ("dlvaRandomDone" in ::persistent) return "already done in this campaign"
    // Drawn again from the same number: the game merges captains into garrisons just after the map opens.
    ::dlvaRandomStart = plan(::dlvaRandomStart.seed)
    ::persistent.dlvaRandomDone <- ::dlvaRandomStart.seed
    local said = carryOut(::dlvaRandomStart)
    log(said)
    return said
}
::dlva_random_start_go <- go
// The map must be up and drawn before anything moves: a second or so after it opens.
::events.on("campaignTick", function(...) {
    if (WAIT.ticks < 0 || ++WAIT.ticks < 60) return
    WAIT.ticks = -1
    try { go() } catch (e) { log("FAILED part of the way, start a new campaign: " + e) }
})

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
        if (CONFIG.LIVE) WAIT.ticks = 0
    } catch (e) { log("plan failed: " + e) }
}
::events.on("campaignMapLoaded", @(...) first())
log("loaded" + (CONFIG.LIVE ? "" : ", dry run only"))
first()
