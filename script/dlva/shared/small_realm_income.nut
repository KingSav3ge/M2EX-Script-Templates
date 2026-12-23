// ============================================================================
// dlva/shared/small_realm_income.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Income floor for tiny realms via Faction.kingsPurse (own purse + stipend), re-applied each quarter
// and on load.
//
// SETTINGS
//   On or off: "small_realm_income" in dlva/scripts.nut.
//   STIPEND by settlement count. Rebel faction name (slave).
//
// NEEDS
//   dlva/lib.nut (the shared helpers)
//   ::dlvaGame (dlva/game_core.nut)
//   ::dlvaInc
//
// ON ROME
//   Rome has no king's purse: game_core.nut adds the stipend to the treasury at the faction's turn start,
//   so it is not shown as income.
//
// NOTES
//   A royal income floor for realms of one to three
//   settlements, so a one-town kingdom can keep its lord's household in the field.
//     1 settlement: +600 a turn   2: +400   3: +200   4 or more: nothing.
//   Applied as Faction.kingsPurse = the realm's own purse + the stipend, re-applied
//   every quarter and on load (the realm's own purse is remembered the first time).
//   Rebels are excluded.
//
// CONSOLE
//   sq ::dlva_purse_probe()
//   Log: "[PURSE]".
// ============================================================================
require("dlva.game_core")

let { catcher, logger } = require("dlva.lib")
local P = "[PURSE] "
local log = logger(P)
local missed = catcher(P)
local function I() { return ::dlvaInc }
local function st() { return I().store("purse", { own = {}, given = {} }) }
local STIPEND = [0, 600, 400, 200]

// what 01_purse.nut pays through the same purse for other scripts
local function others(f) { return "dlvaPurse" in getroottable() ? ::dlvaPurse.total(f) : 0 }

local function apply() {
    local S = st(), n = 0
    foreach (f in I().factions()) {
        local name = "", towns = 0, cur = 0
        try { name = f.name; towns = f.settlementCount; cur = ::dlvaGame.purseOf(f) - others(f) } catch (e) { missed(e); continue }
        if (name == "slave" || name == "") continue
        local k = "f" + f.id
        local given = k in S.given ? S.given[k] : 0
        if (!(k in S.own)) S.own[k] <- cur - given
        local want = towns >= 1 && towns < STIPEND.len() ? STIPEND[towns] : 0
        if (want == given && cur == S.own[k] + given) continue
        try { if (!::dlvaGame.setKingsPurse(f, S.own[k] + want + others(f))) throw "refused"; S.given[k] <- want; n++ } catch (e) { log("set failed for " + name + ": " + e) }
    }
    if (n > 0) log("purse set for " + n + " realms")
}

local BOOT = { done = false }
local function boot() {
    if (BOOT.done || !("dlvaInc" in getroottable())) return
    BOOT.done = true
    I().onQuarter(function(q) { apply() })
    try { apply() } catch (e) { log("first apply: " + e) }
    log("registered")
}
boot()
::events.on("campaignTick", function(...) { if (!BOOT.done) try { boot() } catch (e) { log("boot failed: " + e) } })
::dlva_purse_probe <- function() {
    local S = st()
    foreach (f in I().factions()) {
        local k = "f" + f.id
        if (k in S.given && S.given[k] > 0) try { log(f.name + ": towns " + f.settlementCount + ", purse " + ::dlvaGame.purseOf(f) + " (+" + S.given[k] + ")") } catch (e) { missed(e) }
    }
}
log("loaded")
