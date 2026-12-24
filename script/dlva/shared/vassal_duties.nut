// ============================================================================
// dlva/shared/vassal_duties.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// A lord can call his vassals to his wars. The vassal answers by how well it thinks of him; a refusal costs it his
// goodwill, and service beside him earns it back.
//
// NOT YET TESTED IN A FULL CAMPAIGN. It compiles and runs in tools/test_runner; try it on a save you can lose.
//
// SETTINGS
//   On or off: "vassal_duties" in dlva/scripts.nut. CFG below holds the numbers.
//
// NEEDS
//   dlva/lib.nut (the shared helpers), ::dlvaInc (01_event_engine) for the cards, the chronicle and the clock
//
// ON ROME
//   Rome keeps no standing between realms, so dlva/game_core.nut's own regard table is used.
//
// NOTES
//   A call: the lord is at war with a realm his vassal is at peace with. A lord you play gets a card, at most once in
//   CFG.wait quarter years for each vassal. Other lords call at CFG.aiPct in 100 a year.
//   A vassal joins at CFG.start in 100, plus CFG.perStanding times its standing towards the lord (-1.0 to 1.0), and
//   never under CFG.least or over CFG.most.
//     Joins:     it declares war, and its standing towards the lord rises by CFG.joined.
//     Refuses:   its standing falls by CFG.refused, which also makes it harder to annex (vassal_annexation).
//     Service:   each year at war beside its lord adds CFG.service.
//   No vassal is called against its own ally, against another vassal of the same lord, or against you.
//   When you are the vassal you get a card and are never forced.
//
// CONSOLE
//   sq ::dlva_duties_status()
//   Log: "[DUTIES]". State: ::persistent.dlvaInc.ns.duties.
// ============================================================================
require("dlva.game_core")
let { alive, allied, atWar, catcher, clamp, displayName, factionById, factions, isPlayer, isRebel, isVassalOf, logger, playerFaction } = require("dlva.lib")
let { relate, roll100, switchedOn } = require("dlva.lib")
local log = logger("[DUTIES] ")
local missed = catcher("[DUTIES] ")

// ======================================================================== MODDER DATA
local CFG = {
    wait = 8, aiPct = 10
    start = 30, perStanding = 60, least = 5, most = 90
    joined = 0.10, refused = 0.15, service = 0.05
}
// ==================================================================== end of MODDER DATA

local function I() { return ::dlvaInc }
local function store() { return I().store("duties", { asked = {}, year = -1 }) }
local function realms() { return factions().filter(@(f) alive(f) && !isRebel(f)) }
local function vassalsOf(lord) { return realms().filter(@(f) isVassalOf(f, lord)) }
local function nudge(v, lord, n) { try { ::dlvaGame.nudgeRegard(v, lord, n) } catch (e) { missed(e) } }
// The first realm the lord fights that his vassal may be called against, or null.
local function foeFor(lord, v) {
    foreach (f in realms())
        if (f.id != lord.id && f.id != v.id && !isPlayer(f) && atWar(lord, f) && !atWar(v, f) && !allied(v, f) && !isVassalOf(f, lord)) return f
    return null
}
local function chance(v, lord) {
    local standing = ::dlvaGame.regard(v, lord)
    return clamp(CFG.start + ((standing == null ? 0 : standing) * CFG.perStanding).tointeger(), CFG.least, CFG.most)
}
local function join(v, lord, foe) {
    if (!relate(v, foe, "war")) return false
    nudge(v, lord, CFG.joined)
    I().news("A vassal answers the call", displayName(v) + " has gone to war with " + displayName(foe) + " at the call of " + displayName(lord) + ".", [lord.id, v.id, foe.id])
    return true
}
local function refuse(v, lord, foe) {
    nudge(v, lord, -CFG.refused)
    I().chronicle(displayName(v) + " refused the call of " + displayName(lord) + " to war with " + displayName(foe) + ".")
}
// The realms on a card, or null when things have changed since it was sent.
local function still(d) {
    local v = factionById(d.v), lord = factionById(d.lord), foe = factionById(d.foe)
    return alive(v) && alive(lord) && alive(foe) && isVassalOf(v, lord) && atWar(lord, foe) && !atWar(v, foe) ? { v, lord, foe } : null
}
I().handle("duty_call", {         // you are the lord
    function accept(d) {
        local s = still(d)
        if (s == null) return
        if (roll100() < chance(s.v, s.lord) && join(s.v, s.lord, s.foe)) return
        refuse(s.v, s.lord, s.foe)
        I().news("The call is refused", displayName(s.v) + " will not go to war with " + displayName(s.foe) + ".", [s.lord.id])
    },
    function decline(d) {},
    function ai(d) { return true }
})
I().handle("duty_answer", {       // you are the vassal
    function accept(d) { local s = still(d); if (s != null) join(s.v, s.lord, s.foe) },
    function decline(d) { local s = still(d); if (s != null) refuse(s.v, s.lord, s.foe) },
    function ai(d) { return false }
})

local function between(lord, v, q, newYear) {
    local S = store(), key = v.name + ">" + lord.name
    if (newYear) foreach (f in realms()) if (atWar(lord, f) && atWar(v, f)) { nudge(v, lord, CFG.service); break }
    if (key in S.asked && q - S.asked[key] < CFG.wait) return
    local foe = foeFor(lord, v)
    if (foe == null) return
    local ids = { v = v.id, lord = lord.id, foe = foe.id }
    if (isPlayer(lord)) I().ask("duty_call", lord.id, "Call " + displayName(v) + " to war?",
        "You are at war with " + displayName(foe) + ". Your vassal " + displayName(v) + " owes you service.\n\nAccept: call it to war. It joins at about " + chance(v, lord) + " in 100, and thinks less of you if it refuses.\nDecline: leave it at peace.", ids)
    else if (isPlayer(v)) I().ask("duty_answer", v.id, displayName(lord) + " calls you to war",
        "Your lord " + displayName(lord) + " is at war with " + displayName(foe) + " and calls on you to fight.\n\nAccept: declare war on " + displayName(foe) + ", and stand better with your lord.\nDecline: refuse, and stand worse.", ids)
    else if (!newYear || roll100() >= CFG.aiPct) return
    else if (roll100() >= chance(v, lord) || !join(v, lord, foe)) refuse(v, lord, foe)
    S.asked[key] <- q
}
I().onQuarter(function(q) {
    if (!switchedOn("duties")) return
    local S = store(), year = q / 4, newYear = year != S.year
    S.year = year
    foreach (lord in realms()) foreach (v in vassalsOf(lord)) try { between(lord, v, q, newYear) } catch (e) { log(v.name + " and " + lord.name + ": " + e) }
})

::dlva_duties_status <- function() {
    local p = playerFaction()
    if (p == null) return "no player"
    local list = vassalsOf(p).map(@(v) v.name + " " + chance(v, p) + " in 100")
    local text = list.len() == 0 ? p.name + " has no vassals" : p.name + "'s vassals answer a call at: " + ", ".join(list)
    log(text)
    return text
}
log("loaded")
