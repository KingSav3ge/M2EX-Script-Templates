// ============================================================================
// starting_access.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Open borders at the start of a campaign. descr_strat can make two realms allies, or vassal and lord, but
// has no line for military access. On the first turn(s) this script grants it, both ways, between
//   - every vassal and its lord, read from the campaign itself (CONFIG.VASSALS), and
//   - the pairs listed in PACTS,
// and, optionally, between every pair of allies (CONFIG.ALLIES). Realms at war are skipped, access that
// already exists is left alone and nothing is ever revoked, so diplomacy takes over afterwards.
// CONFIG.TRADE gives the same pairs trade rights as well. Campaign.setStance(trade) toggles, so the script reads
// FactionDiplomacy.hasTradeRights first and leaves alone any pair that trades already, or whose answer it can't read.
//
// HOW TO USE IT
//   All the data is in CONFIG and PACTS. The engine code below names no faction. The examples are two pacts
//   of 1080 between stock Medieval II factions.
// ============================================================================

// ======================================================================== MODDER DATA
let { campaign, catcher, factionByName, logger } = require("dlva.lib")
local P = "[ACCESS] "
local log = logger(P)
local missed = catcher(P)
local CONFIG = {
    LAST_TURN = 1,       // highest turn number that still counts as the start
    VASSALS = true,      // open borders between every vassal and its lord
    ALLIES = false,      // open borders between every pair of allies too
    TRADE = false,       // trade rights for all of these pairs as well
    MOD = null,          // your mod folder name to run only under it, e.g. "YOUR_MOD_FOLDER"; null runs under any
}
// [faction, faction]: open borders both ways at the start
local PACTS = [
    ["sicily", "papal_states"],     // 1080: at Ceprano Robert Guiscard swore fealty to Pope Gregory
    ["venice", "byzantium"],        // 1082: Venice's fleet against the Normans, for trading rights in the Empire
]
// ==================================================================== END MODDER DATA

local WAR = 600         // FactionDiplomacy.state while at war
local ALLIED = 0        // FactionDiplomacy.state while allied
local function inPlay(f) { try { return f != null && f.settlementCount > 0 && f.name != "slave" } catch (e) { missed(e); return false } }
local function look(a, b) { try { return campaign().diplomacyWith(a.id, b.id) } catch (e) { missed(e); return null } }
local function atWar(a, b) { local d = look(a, b); try { return d != null && d.state == WAR } catch (e) { missed(e); return false } }
local function flag(d, k) { try { return d != null && d[k] == true } catch (e) { missed(e); return false } }
local function allied(d) { try { return d != null && d.state == ALLIED } catch (e) { missed(e); return false } }

local function grant(a, b) {
    try {
        if (a.hasMilitaryAccess(b)) return 0
        a.setMilitaryAccess(b, true)
        if (a.hasMilitaryAccess(b)) return 1        // counted only when it can be read back
        log(a.name + " into " + b.name + ": the engine refused")
    } catch (e) { log("grant failed: " + e) }
    return 0
}
// true, false, or null when this build can't say
local function trading(a, b) {
    try { local v = look(a, b).hasTradeRights; return v == true || v == false ? v : null } catch (e) { missed(e); return null }
}
local function trade(a, b) {
    if (!CONFIG.TRADE || trading(a, b) != false || trading(b, a) != false) return 0
    try {
        campaign().setStance(::Enum.DiplomaticRelation.trade, a, b)
        if (trading(a, b) == true) return 1
        log(a.name + " and " + b.name + ": trade rights refused")
    } catch (e) { log("trade failed: " + e) }
    return 0
}
local function pact(a, b) {
    if (!inPlay(a) || !inPlay(b) || atWar(a, b)) return 0
    return grant(a, b) + grant(b, a) + trade(a, b)
}
local function realms() {
    local out = [], n = 0
    try { n = ::game.factionCount() } catch (e) { missed(e) }
    for (local i = 0; i < n; i++) { try { local f = ::game.faction(i); if (inPlay(f)) out.append(f) } catch (e) { missed(e) } }
    return out
}
local function applyAll() {
    local all = realms(), ties = 0, made = 0
    foreach (a in all) foreach (b in all) {
        if (a.id >= b.id) continue
        local d = look(a, b), e = look(b, a)
        local tie = (CONFIG.VASSALS && (flag(d, "isProtectorate") || flag(e, "isProtectorate"))) || (CONFIG.ALLIES && (allied(d) || allied(e)))
        if (!tie) continue
        ties++
        made += pact(a, b)
    }
    foreach (p in PACTS) made += pact(factionByName(p[0]), factionByName(p[1]))
    log(ties + " ties and " + PACTS.len() + " pacts read, " + made + " grants made")
}

local RUN = { turn = -1 }
::events.on("FactionTurnStart", function(e) {
    if (CONFIG.MOD != null) { try { if (::game.modName() != CONFIG.MOD) return } catch (x) { missed(x); return } }
    local t = -1
    try { t = campaign().turnNumber } catch (x) { missed(x); return }
    if (t == RUN.turn) return
    RUN.turn = t
    if (t <= CONFIG.LAST_TURN) try { applyAll() } catch (x) { log("failed: " + x) }
})
// Console: sq ::dlva_access_probe()
::dlva_access_probe <- function() {
    foreach (p in PACTS) {
        local a = factionByName(p[0]), b = factionByName(p[1])
        try { log(p[0] + " / " + p[1] + ": " + a.hasMilitaryAccess(b) + " / " + b.hasMilitaryAccess(a) + ", trade " + trading(a, b)) } catch (e) { log(p[0] + " / " + p[1] + ": not in play") }
    }
    return "see system.log.txt"
}
log("loaded")
