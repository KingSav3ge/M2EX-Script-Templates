// ============================================================================
// dlva/panels/estates_of_the_realm.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// The clergy, the nobles and the towns each stand with the crown, from 0 to 100, in every realm. An estate that is
// content helps the realm; one that is not hurts it and makes demands. Has a page under Realm.
//
// NOT YET TESTED IN A FULL CAMPAIGN. It compiles and runs in tools/test_runner; try it on a save you can lose.
//
// SETTINGS
//   On or off: "estates_of_the_realm" in dlva/scripts.nut.
//   CFG (the numbers) and ESTATES (names, texts and what each asks for) below.
//
// NEEDS
//   dlva/lib.nut (the shared helpers), ::dlvaInc (01_event_engine), ::dlvaUI.kit (00_panel_kit) for the page
//
// ON ROME
//   Rome's rulers have no piety: the clergy follow the ruler's influence, and when they are angry the capital grows
//   restless instead of the ruler losing piety.
//
// NOTES
//   Once a year each estate moves a part of the way (CFG.pull) towards what the crown gives it:
//     clergy   the ruler's piety
//     nobles   the average loyalty of the lords
//     towns    low taxes, less the share of towns with unrest. Normal taxes and quiet streets give 67.
//   Then, once a year:
//     clergy   high: the capital grows calmer     low: the ruler loses a point of piety
//     nobles   high: lords under CFG.warmTo gain a point of loyalty    low: lords over CFG.coolTo lose one
//     towns    high: CFG.townGold florins a town  low: the largest town grows restless
//   The limits on piety and loyalty keep a bad year from feeding itself until every lord rebels.
//   Every CFG.askEvery years at most, the angriest estate under CFG.low asks something of the crown.
//   Other scripts: ::dlvaEstates.get(faction, "clergy") and ::dlvaEstates.add(faction, "clergy", 10).
//
// CONSOLE
//   sq ::dlva_estates_status()
//   Log: "[ESTATES]". State: ::persistent.dlvaInc.ns.estates.
// ============================================================================
require("dlva.game_core")
let { addMoney, alive, capitalOf, catcher, clamp, displayName, factionById, factions, isRebel, logger, money, playerFaction } = require("dlva.lib")
let { records, roll100, switchedOn, towns } = require("dlva.lib")
local log = logger("[ESTATES] ")
local missed = catcher("[ESTATES] ")
local ROME = ::dlvaGame.port == "romans"

// ======================================================================== MODDER DATA
local CFG = {
    start = 50, pull = 25, high = 70, low = 30       // where they begin, how far they move a year (in 100), the two marks
    townGold = 40                                    // florins a town, when the towns are content
    calm = 2, unrest = 2                             // unrest taken from the capital, or added to the largest town
    warmTo = 7, coolTo = 3, pietyFloor = 2           // loyalty and piety do not pass these through the estates
    askEvery = 6, gain = 20, loss = 10, aiYes = 50   // demands: years between them, what an answer changes, other realms' yes
    rowH = 150
}
local ORDER = ["clergy", "nobles", "towns"]
local ESTATES = {
    clergy = { name = "The clergy", ask = "The clergy ask for a gift", cost = 500,
        text = "The clergy of {realm} say the crown has forgotten them. They ask for 500 florins.\n\nAccept: give the gift.\nDecline: refuse them.",
        why = ROME ? "Follows the ruler's influence. Above: a calmer capital. Below: a restless one."
                   : "Follows the ruler's piety. Above: a calmer capital. Below: the ruler loses piety." },
    nobles = { name = "The nobles", ask = "The nobles ask for their due", cost = 600,
        text = "The great lords of {realm} complain that the crown rewards them poorly. They ask for a feast and gifts worth 600 florins.\n\nAccept: hold the feast.\nDecline: refuse them.",
        why = "Follows your lords' loyalty. Above: lords who doubt you gain loyalty. Below: loyal lords lose it." },
    towns = { name = "The towns", ask = "The towns ask for lower taxes", cost = 0,
        text = "The burghers of {realm} say they are taxed beyond bearing. They ask that no town pay more than the normal rate.\n\nAccept: lower every high tax to normal.\nDecline: keep the taxes.",
        why = "Follows low taxes and quiet streets. Above: " + CFG.townGold + " florins a town each year. Below: the largest town grows restless." }
}
// ==================================================================== end of MODDER DATA

local function I() { return ::dlvaInc }
local function K() { return ::dlvaUI.kit }
local function store() { return I().store("estates", { realms = {}, year = -1, asked = {} }) }
local function of(f) {
    local all = store().realms
    if (!(f.name in all)) all[f.name] <- { clergy = CFG.start, nobles = CFG.start, towns = CFG.start }
    return all[f.name]
}
::dlvaEstates <- {
    function get(f, estate) { return of(f)[estate] },
    function add(f, estate, n) { local s = of(f); s[estate] = clamp(s[estate] + n, 0, 100) }
}

local function lordsOf(f) {
    return records(f).filter(function(r) { try { return r.isAlive && r.isMale && !r.isChild && !r.isLeader() } catch (e) { missed(e); return false } })
}
// Where each estate would settle if nothing changed.
local function aims(f) {
    local lords = lordsOf(f), loyal = 0, list = towns(f), tax = 0, unrest = 0, mind = 0
    foreach (r in lords) loyal += r.loyalty
    foreach (t in list) { tax += t.taxLevel; if (::dlvaGame.unrestOf(t) > 0) unrest++ }
    if (f.leader != null) mind = ROME ? ::dlvaGame.weightOf(f.leader) : f.leader.piety
    return {
        clergy = clamp(mind * 10, 0, 100)
        nobles = lords.len() == 0 ? 50 : clamp(loyal * 10 / lords.len(), 0, 100)
        towns = list.len() == 0 ? 50 : clamp(100 - tax * 33 / list.len() - unrest * 50 / list.len(), 0, 100)
    }
}
local function effects(f, s) {
    local seat = capitalOf(f), list = towns(f)
    if (seat != null && s.clergy >= CFG.high) ::dlvaGame.addUnrest(seat, -CFG.calm)
    if (s.clergy <= CFG.low) {
        if (ROME) { if (seat != null) ::dlvaGame.addUnrest(seat, 1) }
        else if (f.leader != null && f.leader.piety > CFG.pietyFloor) f.leader.piety = f.leader.piety - 1
    }
    if (s.nobles >= CFG.high) foreach (r in lordsOf(f)) { if (r.loyalty < CFG.warmTo) r.loyalty = r.loyalty + 1 }
    if (s.nobles <= CFG.low) foreach (r in lordsOf(f)) { if (r.loyalty > CFG.coolTo) r.loyalty = r.loyalty - 1 }
    if (s.towns >= CFG.high) addMoney(f, CFG.townGold * list.len())
    if (s.towns <= CFG.low && list.len() > 0) {
        local largest = list[0]
        foreach (t in list) if (t.population > largest.population) largest = t
        ::dlvaGame.addUnrest(largest, CFG.unrest)
    }
}

// ---------------------------------------------------------------- demands
I().handle("estate", {
    function accept(d) {
        local f = factionById(d.fid), e = ESTATES[d.estate]
        if (!alive(f)) return
        if (money(f) < e.cost) {
            ::dlvaEstates.add(f, d.estate, -CFG.loss)
            I().news("The treasury is short", "There was not enough gold to meet the demand of " + e.name.tolower() + ".", [f.id])
            return
        }
        addMoney(f, -e.cost)
        if (d.estate == "towns") foreach (t in towns(f)) if (t.taxLevel > 1) t.taxLevel = 1
        ::dlvaEstates.add(f, d.estate, CFG.gain)
        I().chronicle(displayName(f) + ": the crown met a demand of " + e.name.tolower() + ".")
    },
    function decline(d) {
        local f = factionById(d.fid)
        if (!alive(f)) return
        ::dlvaEstates.add(f, d.estate, -CFG.loss)
        I().chronicle(displayName(f) + ": the crown refused a demand of " + ESTATES[d.estate].name.tolower() + ".")
    },
    function ai(d) { return roll100() < CFG.aiYes }
})

local function yearly(f, year) {
    local S = store(), s = of(f), aim = aims(f), angry = null
    foreach (e in ORDER) s[e] = clamp(s[e] + (aim[e] - s[e]) * CFG.pull / 100, 0, 100)
    effects(f, s)
    if (f.name in S.asked && year - S.asked[f.name] < CFG.askEvery) return
    foreach (e in ORDER) if (s[e] < CFG.low && (angry == null || s[e] < s[angry])) angry = e
    if (angry == null) return
    S.asked[f.name] <- year
    I().ask("estate", f.id, ESTATES[angry].ask, displayName(f).join(ESTATES[angry].text.split("{realm}")), { fid = f.id, estate = angry })
}
I().onQuarter(function(q) {
    local S = store(), year = q / 4
    if (year == S.year || !switchedOn("estates")) return
    S.year = year
    foreach (f in factions()) if (alive(f) && !isRebel(f)) try { yearly(f, year) } catch (e) { log(f.name + ": " + e) }
})

// ---------------------------------------------------------------- the page
local function draw(a) {
    local k = K(), f = playerFaction()
    if (f == null) return
    local s = of(f), aim = aims(f), y = a.y
    k.label("Each estate drifts each year towards what the crown gives it. From " + CFG.high + " up it helps the realm; from " + CFG.low + " down it hurts it and makes demands.", a.x, y, a.w, 26, 15, k.C.muted, -1)
    y += 40
    foreach (e in ORDER) {
        local v = s[e], colour = v >= CFG.high ? k.C.good : v <= CFG.low ? k.C.warn : k.C.body
        k.card(a.x, y, a.w, CFG.rowH - 14)
        k.text(ESTATES[e].name, a.x + 16, y + 12, 19, k.C.gold)
        k.label(v + " of 100, moving towards " + aim[e], a.x + a.w - 420, y + 14, 400, 24, 16, colour, 1)
        k.bar(a.x + 16, y + 50, a.w - 32, 18, v / 100.0, colour)
        k.label(ESTATES[e].why, a.x + 16, y + 82, a.w - 32, 24, 14, k.C.body, -1)
        y += CFG.rowH
    }
}
try {
    K().register({ id = "estates", parent = "realm", page = "Estates", name = "Estates", title = "The Estates", subtitle = "Clergy, nobles and towns", order = 18, icon = "tab_realm",
        tip = "Estates: how the clergy, the nobles and the towns stand with the crown", draw = draw })
} catch (e) { log("panel kit unavailable: " + e) }

::dlva_estates_status <- function() {
    local f = playerFaction()
    if (f == null) return "no player"
    local s = of(f), text = f.name + ": clergy " + s.clergy + ", nobles " + s.nobles + ", towns " + s.towns
    log(text)
    return text
}
log("loaded")
