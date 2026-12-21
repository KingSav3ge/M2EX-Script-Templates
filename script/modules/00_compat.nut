// ============================================================================
// 00_compat.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// One place for the members that only Medieval II has, so the same modules run on M2EX and on REX.
// On M2EX every call goes straight to the engine member. On REX each call uses the closest member
// Rome has, keeps the value in script, or returns a neutral answer (no castles, no crusades, no
// recruitment pools, no faiths).
//
// SETTINGS
//   ENGINE: "auto" (default), "m2ex" or "rex". Set it by hand if auto picks the wrong game.
//   UNREST_MODE: "governor" (default) or "building" - how REX shows script unrest (see below).
//   UNREST_POINTS: the governor's unrest modifier while a settlement has unrest turns left.
//   UNREST_CHAIN / UNREST_LEVEL: the hidden EDB chain and level for building mode.
//
// NEEDS
//   ::dlvaCompat, ::persistent.dlvaCompat
//
// What REX gets in place of each Medieval II member (checked against REX's generated api.d.nut,
// engine source of 2026-12-17; every member used here is also in the 2026-12-04 build):
//   Settlement.turmoil        a script counter of unrest turns per settlement. While turns are left,
//                             governor mode adds UNREST_POINTS to the governor's CharacterRecord.unrest
//                             (and takes it off again); building mode keeps UNREST_LEVEL standing
//                             (give its EDB level a negative order_bonus_fine). No governor and no
//                             building mode: the turns count down with no effect.
//   Faction.status            used on both games (REX's API marks only 4, dead until emerged, as Medieval
//                             II only). If it reads null, alive means holding a settlement or a character.
//                             Writes are read back; reviving a faction on REX is untested in game.
//   standingTowards / standing a script regard table per faction pair, -1.0 .. 1.0, seeded from the
//                             diplomatic state (allied 0.6, suspicious 0.2, neutral 0, hostile -0.4,
//                             war -0.8). Writing it never changes a stance.
//   Campaign.timescale        turns per year measured from Campaign.year between turns; 2 until known.
//   authority                 influence.        piety, chivalry: 0.
//   kingsPurse                a per-faction stipend added to Faction.money at that faction's turn
//                             start (not booked as income, so netIncome does not show it).
//   turnsAsProtectorate       turns counted by this file while FactionDiplomacy.isProtectorate holds.
//   isCastle, isOffMap, isExcommunicated, crusades, jihads, the college, recruitment pools,
//   religion ids and conversion: false, 0 or null.
//
// Console: sq ::dlva_compat_probe()      Log lines: "[COMPAT]".  State: ::persistent.dlvaCompat
// ============================================================================

local P = "[COMPAT] "
local ENGINE = "auto"
local UNREST_MODE = "governor"
local UNREST_POINTS = 3
local UNREST_CHAIN = "dlva_unrest"
local UNREST_LEVEL = "dlva_unrest_1"
local SEED = { [0] = 0.6, [100] = 0.2, [200] = 0.0, [400] = -0.4, [600] = -0.8 }
local function log(m) { try { println(P + m) } catch (e) {} }

local function root() {
    local s = null
    try {
        if (!("dlvaCompat" in ::persistent)) ::persistent.dlvaCompat <- {}
        s = ::persistent.dlvaCompat
    } catch (e) {
        if (!("dlvaCompatVolatile" in getroottable())) ::dlvaCompatVolatile <- {}
        s = ::dlvaCompatVolatile
    }
    local def = { unrest = {}, regard = {}, purse = {}, prot = {}, protTurn = -1, yearAt = null, tpy = 0 }
    foreach (k, v in def) if (!(k in s)) s[k] <- v
    return s
}

local function campaign() { try { return ::Campaign.current() } catch (e) { return null } }
local function turnNo() { try { return campaign().turnNumber.tointeger() } catch (e) { return -1 } }
local function factions() {
    local out = []
    try { local n = ::game.factionCount(); for (local i = 0; i < n; i++) { local f = ::game.faction(i); if (f != null) out.append(f) } } catch (e) {}
    return out
}
local function factionById(id) { try { return campaign().factionById(id) } catch (e) {} foreach (f in factions()) try { if (f.id == id) return f } catch (e) {} return null }
local function pairKey(a, b) { return a.id + ":" + b.id }

// ---- which game ------------------------------------------------------------
local ENG = { name = null }
local function engine() {
    if (ENGINE == "m2ex" || ENGINE == "rex") return ENGINE
    if (ENG.name != null) return ENG.name
    local n = null
    // Rome has no religion database: religionCount is 0 there and at least 1 in any Medieval II campaign.
    try { local c = ::game.religionCount(); if (c != null) n = c.tointeger() > 0 ? "m2ex" : "rex" } catch (e) {}
    if (n == null) try { local t = campaign().timescale; if (t != null && t > 0) n = "m2ex" } catch (e) {}
    if (n == null) return "m2ex"            // not known yet (no campaign open): do not cache
    ENG.name = n; log("engine: " + n)
    return n
}
local function rex() { return engine() == "rex" }

// ---- calendar --------------------------------------------------------------
local function turnsPerYear() {
    if (!rex()) {
        try { local t = campaign().timescale; if (t > 0) { local n = (1.0 / t + 0.5).tointeger(); if (n >= 1 && n <= 12) return n } } catch (e) {}
        return 2
    }
    local s = root()
    return s.tpy >= 1 && s.tpy <= 12 ? s.tpy : 2
}
local function measureYear() {
    local s = root(), c = campaign(), t = turnNo()
    if (c == null || t < 0) return
    local y = null; try { y = c.year.tofloat() } catch (e) { return }
    local a = s.yearAt
    if (a != null && t > a.t) {
        local dy = y - a.y
        if (dy > 0.0) { local n = ((t - a.t) / dy + 0.5).tointeger(); if (n >= 1 && n <= 12) s.tpy = n }
    }
    if (a == null || t != a.t) s.yearAt = { t = t, y = y }
}

// ---- faction status ----------------------------------------------------------
local function statusOf(f) {
    if (f == null) return 2
    local v = null; try { v = f.status } catch (e) {}
    if (v != null) return v.tointeger()
    if (!rex()) return 0
    try { if (!f.valid) return 2 } catch (e) {}
    try { return (f.settlementCount > 0 || f.characterCount > 0) ? 0 : 2 } catch (e) { return 2 }
}
// Faction.status is writable on both games, but 4 (dead until emerged) is Medieval II only.
// The write is read back, so a refused write answers false.
local function setStatus(f, v) {
    if (f == null || v == null) return false
    if (rex() && v == 4) return false
    try { f.status = v; return f.status == v } catch (e) { log("status: " + e) }
    return false
}

// ---- standing ----------------------------------------------------------------
local function seed(a, b) {
    try { local d = campaign().diplomacyWith(a.id, b.id); if (d != null && (d.state in SEED)) return SEED[d.state] } catch (e) {}
    return 0.0
}
local function clamp(v) { return v > 1.0 ? 1.0 : (v < -1.0 ? -1.0 : v) }
local function regard(a, b) {
    if (a == null || b == null) return null
    if (!rex()) { try { return a.standingTowards(b) } catch (e) { return null } }
    local s = root(), k = pairKey(a, b)
    if (!(k in s.regard)) s.regard[k] <- seed(a, b)
    return s.regard[k]
}
local function setRegard(a, b, v) {
    if (a == null || b == null || v == null) return false
    if (!rex()) { try { return a.setStandingTowards(b, clamp(v.tofloat())) != false } catch (e) { return false } }
    local s = root(), k = pairKey(a, b)
    s.regard[k] <- clamp(v.tofloat())
    return true
}
local function nudgeRegard(a, b, by) { local v = regard(a, b); return v == null ? false : setRegard(a, b, v + by) }

// ---- unrest ------------------------------------------------------------------
local function sKey(st) { try { return st.name } catch (e) { return null } }
local function recKey(r) { try { return r.faction.id + "|" + r.fullName } catch (e) { return null } }
local function findRecord(key) {
    if (key == null) return null
    local bar = key.indexof("|"); if (bar == null) return null
    local f = factionById(key.slice(0, bar).tointeger()), name = key.slice(bar + 1)
    if (f == null) return null
    try { for (local i = 0; i < f.characterRecordCount; i++) { local r = f.characterRecord(i); if (r != null && r.fullName == name) return r } } catch (e) {}
    return null
}
// put the settlement's visible effect in line with its turns left
local function applyUnrest(st) {
    local k = sKey(st); if (k == null) return
    local s = root(), u = k in s.unrest ? s.unrest[k] : null
    local want = (u != null && u.turns > 0) ? UNREST_POINTS : 0
    if (UNREST_MODE == "building") {
        try {
            if (want > 0 && !st.hasBuildingLevel(UNREST_LEVEL)) st.createBuilding(UNREST_LEVEL)
            else if (want == 0 && st.hasBuildingLevel(UNREST_LEVEL)) st.destroyBuilding(UNREST_CHAIN, false)
        } catch (e) { log("unrest building: " + e) }
    } else {
        local gov = null; try { gov = st.governor.record } catch (e) {}     // governor is the on-map Character
        local gk = gov == null ? null : recKey(gov)
        if (u != null && u.applied != 0 && u.rec != gk) {     // the governor changed: take it off the old one
            local old = findRecord(u.rec)
            try { if (old != null) old.unrest = old.unrest - u.applied } catch (e) {}
            u.applied = 0; u.rec = null
        }
        local have = u == null ? 0 : u.applied
        if (gov != null && want != have) {
            try { gov.unrest = gov.unrest + (want - have); if (u != null) { u.applied = want; u.rec = gk } } catch (e) { log("unrest governor: " + e) }
        }
    }
    if (u != null && u.turns <= 0 && u.applied == 0) s.unrest.$rawdelete(k)
}
local function unrestOf(st) {
    if (st == null) return 0
    if (!rex()) { try { local v = st.turmoil; return v == null ? 0 : v } catch (e) { return 0 } }
    local k = sKey(st), s = root()
    return (k != null && (k in s.unrest)) ? s.unrest[k].turns : 0
}
local function setUnrest(st, v) {
    if (st == null) return false
    if (v < 0) v = 0
    if (!rex()) { try { st.turmoil = v; return true } catch (e) { return false } }
    local k = sKey(st); if (k == null) return false
    local s = root()
    if (!(k in s.unrest)) s.unrest[k] <- { turns = 0, applied = 0, rec = null }
    s.unrest[k].turns = v
    applyUnrest(st)
    return true
}
local function addUnrest(st, n) { return setUnrest(st, unrestOf(st) + n) }

// ---- king's purse --------------------------------------------------------------
local function kingsPurse(f) {
    if (f == null) return 0
    if (!rex()) { try { return f.kingsPurse } catch (e) { return 0 } }
    local s = root(); return f.name in s.purse ? s.purse[f.name] : 0
}
local function setKingsPurse(f, v) {
    if (f == null) return false
    if (!rex()) { try { f.kingsPurse = v; return true } catch (e) { return false } }
    root().purse[f.name] <- v < 0 ? 0 : v
    return true
}

// ---- protectorates -------------------------------------------------------------
local function countProtectorates() {
    local s = root(), t = turnNo()
    if (t < 0 || t == s.protTurn) return
    s.protTurn = t
    local fs = factions(), c = campaign(), next = {}
    foreach (a in fs) foreach (b in fs) {
        if (a.id == b.id) continue
        try {
            local d = c.diplomacyWith(a.id, b.id)
            if (d != null && d.isProtectorate) { local k = pairKey(a, b); next[k] <- (k in s.prot ? s.prot[k] : 0) + 1 }
        } catch (e) {}
    }
    s.prot = next
}
local function protectorateTurns(vassal, lord) {
    if (vassal == null || lord == null) return 0
    if (!rex()) { try { local t = campaign().diplomacyWith(vassal.id, lord.id).turnsAsProtectorate; return t == null ? 0 : t } catch (e) { return 0 } }
    local s = root(), k = pairKey(vassal, lord)
    return k in s.prot ? s.prot[k] : 0
}

// ---- what a town can raise -----------------------------------------------------------
// Unit types (::units records) the settlement can recruit: its recruitment pools on Medieval II,
// the live recruitment options (agents left out) on Rome, which has no pools.
local function recruitableTypes(st) {
    local out = []
    if (st == null) return out
    if (!rex()) {
        try {
            for (local i = 0; i < st.recruitPoolCount; i++) {
                local p = st.recruitPool(i), t = p == null ? null : ::units.at(p.unitTypeIndex)
                if (t != null) out.append(t)
            }
        } catch (e) {}
        return out
    }
    local n = 0
    try { n = st.recruitmentOptions().count.tointeger() } catch (e) { return out }
    for (local i = 0; i < n; i++) {
        try {
            local o = st.recruitmentOption(i)
            if (o == null || o.unitType == null) continue
            local agent = -1; try { agent = o.agentType == null ? -1 : o.agentType } catch (e) {}
            if (agent < 0) out.append(o.unitType)
        } catch (e) {}
    }
    return out
}

// ---- small reads -----------------------------------------------------------------
local function m2(fn, otherwise) { if (rex()) return otherwise; try { local v = fn(); return v == null ? otherwise : v } catch (e) { return otherwise } }

::dlvaCompat <- {
    engine = engine
    isRex = rex
    isM2 = @() !rex()
    turnsPerYear = turnsPerYear
    statusOf = statusOf
    isAlive = @(f) statusOf(f) == 0
    setStatus = setStatus
    regard = regard
    setRegard = setRegard
    nudgeRegard = nudgeRegard
    unrestOf = unrestOf
    setUnrest = setUnrest
    addUnrest = addUnrest
    purseOf = kingsPurse
    setKingsPurse = setKingsPurse
    protectorateTurns = protectorateTurns
    hasFaiths = @() !rex()
    faithId = @(f) m2(@() f.religionId, -1)
    faithName = function(f) { if (rex()) return ""; try { local n = ::game.religionName(f.religionId); return n == null ? "" : n.tostring().tolower() } catch (e) { return "" } }
    sameFaith = @(a, b) m2(@() a.religionId == b.religionId, false)
    castle = @(st) m2(@() st.isCastle, false)
    offMap = @(r) m2(@() r.isOffMap(), false)
    authorityOf = function(r) { if (!rex()) { try { return r.authority } catch (e) { return 0 } } try { return r.influence } catch (e) { return 0 } }
    pietyOf = @(r) m2(@() r.piety, 0)
    chivalryOf = @(r) m2(@() r.chivalry, 0)
    excommunicated = @(f) m2(@() f.isExcommunicated, false)
    onCrusade = function(x) {     // a function on Character, a property on Unit
        if (rex() || x == null) return false
        try { return x.isCrusading() == true } catch (e) {}
        try { return x.isCrusading == true } catch (e) {}
        return false
    }
    crusadeSlot = @() m2(@() campaign().crusade, null)
    jihadSlot = @() m2(@() campaign().jihad, null)
    cardinals = @() m2(@() campaign().college, null)
    crusadeTaker = @(st) m2(@() st.takenByCrusade, null)
    conversionRate = @(st) m2(@() st.ownerConversionRate, null)
    setConversionRate = function(st, v) { if (rex()) return false; try { st.ownerConversionRate = v; return true } catch (e) { return false } }
    setAiLabel = function(f, label) { if (rex()) return false; try { f.aiLabel = label; return true } catch (e) { return false } }
    poolCount = @(st) m2(@() st.recruitPoolCount, 0)
    pool = @(st, i) m2(@() st.recruitPool(i), null)
    setPool = function(st, unitIndex, v) { if (rex()) return false; try { return st.setRecruitPool(unitIndex, v) } catch (e) { return false } }
    freezePools = function(st, on) { if (rex()) return false; try { st.recruitPoolFrozen = on; return true } catch (e) { return false } }
    capabilityCount = @(st) m2(@() st.recruitCapabilityCount, 0)
    capability = @(st, i) m2(@() st.recruitCapability(i), null)
    recruitableTypes = recruitableTypes
}

::events.on("FactionTurnStart", function(e) {
    if (!rex()) return
    local f = null; try { f = e.faction } catch (x) {}
    try { measureYear(); countProtectorates() } catch (x) { log("round: " + x) }
    if (f == null) return
    local s = root()
    try { if ((f.name in s.purse) && s.purse[f.name] > 0) f.money = f.money + s.purse[f.name] } catch (x) { log("purse: " + x) }
    try {
        for (local i = 0; i < f.settlementCount; i++) {
            local st = f.settlement(i), k = sKey(st)
            if (k == null || !(k in s.unrest)) continue
            if (s.unrest[k].turns > 0) s.unrest[k].turns--
            applyUnrest(st)
        }
    } catch (x) { log("unrest: " + x) }
})

::dlva_compat_probe <- function() {
    local s = root()
    log("engine " + engine() + " (setting " + ENGINE + "), turns per year " + turnsPerYear() + ", unrest mode " + UNREST_MODE)
    log("unrest " + s.unrest.len() + ", regard pairs " + s.regard.len() + ", purses " + s.purse.len() + ", protectorates " + s.prot.len())
}
