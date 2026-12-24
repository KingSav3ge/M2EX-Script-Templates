// ============================================================================
// dlva/panels/ranks_of_nobility.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Every lord of every realm climbs a ladder: knight, baron, count, margrave, duke. He rises by years of service, by
// favour at court and by the seat he governs. Has a page under Realm.
//
// NOT YET TESTED IN A FULL CAMPAIGN. It compiles and runs in tools/test_runner; try it on a save you can lose.
//
// SETTINGS
//   On or off: "ranks_of_nobility" in dlva/scripts.nut.
//   LADDER, lowest rank first: name, years of service, favour at court, and the seat it needs: "" none, "town" any,
//   "castle", or "city" (a settlement of CFG.cityLevel or more). CFG holds the other numbers.
//
// NEEDS
//   dlva/lib.nut (the shared helpers), ::dlvaInc (01_event_engine), ::dlvaUI.kit (00_panel_kit) for the page
//   ::dlvaFavour (court_favour), if you use it. Without it the favour in LADDER is not asked for.
//
// ON ROME
//   Rome has no castles, so a rank that needs one takes any town. The rank names are medieval: change them in LADDER.
//
// NOTES
//   Who: every grown man of the ruling family and every general. The ruler stands above the ranks.
//   Once a year a lord may rise one step. Rising gives a point of loyalty. The top rank is limited to one lord for
//   every CFG.topPer towns of the realm.
//   A lord of rank CFG.landed or higher who governs nothing for more than CFG.patience years loses a point of loyalty
//   each year, down to CFG.loyalFloor. Ranks are never taken away.
//   Other scripts: ::dlvaRanks.of(faction, record) gives the step, 0 for the lowest; ::dlvaRanks.LADDER names it.
//
// CONSOLE
//   sq ::dlva_ranks_status()
//   Log: "[RANKS]". State: ::persistent.dlvaInc.ns.ranks.
// ============================================================================
require("dlva.game_core")
let { alive, catcher, displayName, factions, isPlayer, isRebel, logger, playerFaction, records, switchedOn, towns, townName } = require("dlva.lib")
local log = logger("[RANKS] ")
local missed = catcher("[RANKS] ")
local ROME = ::dlvaGame.port == "romans"

// ======================================================================== MODDER DATA
local LADDER = [
    { name = "Knight",   years = 0,  favour = 0,  needs = "" },
    { name = "Baron",    years = 3,  favour = 40, needs = "" },
    { name = "Count",    years = 6,  favour = 55, needs = "town" },
    { name = "Margrave", years = 8,  favour = 60, needs = "castle" },
    { name = "Duke",     years = 12, favour = 70, needs = "city" }
]
local CFG = {
    cityLevel = 3        // settlement level a "city" needs: 0 village, 1 town, 2 large town, 3 city, 4 large city, 5 huge city
    topPer = 8           // towns of the realm for each lord of the top rank; one is always allowed
    landed = 2           // from this step up a lord expects a seat to govern
    patience = 2         // years he waits for one
    loyalFloor = 3       // waiting does not take his loyalty below this
    frames = 60, rowH = 52
}
// ==================================================================== end of MODDER DATA

let TOP = LADDER.len() - 1
local function I() { return ::dlvaInc }
local function K() { return ::dlvaUI.kit }
local function store() { return I().store("ranks", { lords = {}, year = -1 }) }
local function keyOf(f, r) { return f.name + "|" + r.shortName + "|" + r.birthYear + "|" + r.birthSeason }
local function nameOf(r) { return r.lastName == null || r.lastName == "" ? r.shortName : r.shortName + " " + r.lastName }
local function favourOf(r) { return "dlvaFavour" in getroottable() ? ::dlvaFavour.of(r) : null }     // null: no such script

::dlvaRanks <- {
    LADDER = LADDER
    function of(f, r) { local lords = store().lords, k = keyOf(f, r); return k in lords ? lords[k].rank : 0 }
}

local function lordsOf(f) {
    return records(f).filter(function(r) {
        try { return r.isAlive && r.isMale && !r.isChild && !r.isLeader() && (r.isFamilyMember || r.character != null) } catch (e) { missed(e); return false }
    })
}
// The best settlement each lord governs, by his key.
local function seats(f) {
    local out = {}
    foreach (t in towns(f)) {
        local g = t.governor
        if (g == null || g.record == null) continue
        local k = keyOf(f, g.record)
        if (!(k in out) || t.level > out[k].level) out[k] <- t
    }
    return out
}
local function suits(needs, seat) {
    if (needs == "") return true
    if (seat == null) return false
    if (needs == "castle") return ROME || seat.isCastle == true
    return needs == "city" ? seat.level >= CFG.cityLevel : true
}
local function mayRise(r, entry, seat, year) {
    local next = LADDER[entry.rank + 1], favour = favourOf(r)
    return year - entry.since >= next.years && (favour == null || favour >= next.favour) && suits(next.needs, seat)
}
local function yearly(f, year) {
    local lords = store().lords, list = lordsOf(f), held = seats(f), top = 0
    foreach (r in list) if (::dlvaRanks.of(f, r) == TOP) top++
    local room = f.settlementCount / CFG.topPer
    if (room < 1) room = 1
    foreach (r in list) {
        local k = keyOf(f, r), seat = k in held ? held[k] : null
        if (!(k in lords)) lords[k] <- { rank = 0, since = year, landless = 0 }
        local entry = lords[k]
        if (entry.rank < TOP && (entry.rank + 1 < TOP || top < room) && mayRise(r, entry, seat, year)) {
            entry.rank++
            if (entry.rank == TOP) top++
            if (r.loyalty < 10) r.loyalty = r.loyalty + 1
            local text = nameOf(r) + " is raised to " + LADDER[entry.rank].name.tolower() + (seat == null ? "" : ", seated at " + townName(seat)) + "."
            if (isPlayer(f) && entry.rank >= CFG.landed) I().news("A lord rises", text, [f.id], seat == null ? -1 : seat.regionId)
            else if (entry.rank >= CFG.landed) I().chronicle(displayName(f) + ": " + text)
        }
        if (entry.rank < CFG.landed || seat != null) entry.landless = 0
        else if (++entry.landless > CFG.patience && r.loyalty > CFG.loyalFloor) r.loyalty = r.loyalty - 1
    }
}
local function forgetTheDead() {
    local lords = store().lords, living = {}
    foreach (f in factions()) foreach (r in lordsOf(f)) living[keyOf(f, r)] <- true
    foreach (k in lords.keys()) if (!(k in living)) lords.$rawdelete(k)
}
I().onQuarter(function(q) {
    local S = store(), year = q / 4
    if (year == S.year || !switchedOn("ranks")) return
    S.year = year
    foreach (f in factions()) if (alive(f) && !isRebel(f)) try { yearly(f, year) } catch (e) { log(f.name + ": " + e) }
    if (year % 10 == 0) try { forgetTheDead() } catch (e) { missed(e) }
})

// ---------------------------------------------------------------- the page
local function rows(f) {
    local S = store(), held = seats(f), out = []
    foreach (r in lordsOf(f)) {
        local k = keyOf(f, r), e = k in S.lords ? S.lords[k] : { rank = 0, since = S.year, landless = 0 }
        out.append({ name = nameOf(r), rank = e.rank, years = S.year - e.since, landless = e.landless, favour = favourOf(r), seat = k in held ? townName(held[k]) : "" })
    }
    out.sort(@(a, b) b.rank <=> a.rank)
    return out
}
local function about(x) {
    local text = x.years + " years" + (x.favour == null ? "" : ", favour " + x.favour)
    if (x.seat != "") text += ", governs " + x.seat
    else if (x.rank >= CFG.landed) text += ", without a seat"
    if (x.rank == TOP) return text + ". Highest rank"
    local n = LADDER[x.rank + 1]
    return text + ". Next: " + n.name.tolower() + " (" + n.years + " years" + (x.favour == null ? "" : ", favour " + n.favour) + (n.needs == "" ? "" : ", a " + (ROME && n.needs == "castle" ? "town" : n.needs)) + ")"
}
local cache = { age = 0, owner = -1, rows = [] }
local function draw(a) {
    local k = K(), f = playerFaction()
    if (f == null) return
    if (cache.owner != f.id || cache.age-- <= 0) { cache.owner = f.id; cache.age = CFG.frames; cache.rows = rows(f) }
    local list = cache.rows, top = a.y + 40, h = a.h - 40, rowH = CFG.rowH
    k.label("Lords rise once a year by service, favour at court and the seat they govern. A " + LADDER[CFG.landed].name.tolower() + " or higher left without a seat for long grows disloyal.", a.x, a.y, a.w, 26, 15, k.C.muted, -1)
    if (list.len() == 0) { k.label("Your realm has no lords.", a.x, top, a.w, 28, 15, k.C.muted, -1); return }
    local first = k.scrolled("ranks", a.x, top, a.w, h, list.len(), rowH)
    for (local n = first; n < list.len() && (n - first + 1) * rowH <= h; n++) {
        local x = list[n], y = top + (n - first) * rowH
        k.card(a.x, y, a.w - 36, rowH - 6)
        k.text(LADDER[x.rank].name + " " + x.name, a.x + 16, y + 6, 17, x.rank >= CFG.landed ? k.C.gold : k.C.body)
        k.label(about(x), a.x + 16, y + 27, a.w - 70, 20, 13, x.landless > CFG.patience ? k.C.warn : k.C.muted, -1)
    }
}
try {
    K().register({ id = "ranks", parent = "realm", page = "Ranks", name = "Ranks", title = "Ranks of the Nobility", subtitle = "How your lords rise", order = 19, icon = "tab_realm",
        tip = "Ranks: how your lords rise by service, favour and the seats they govern", draw = draw })
} catch (e) { log("panel kit unavailable: " + e) }

::dlva_ranks_status <- function() {
    local f = playerFaction()
    if (f == null) return "no player"
    local count = LADDER.map(@(_) 0)
    foreach (x in rows(f)) count[x.rank]++
    local text = f.name + ": " + ", ".join(LADDER.map(@(l, i) l.name.tolower() + " " + count[i]))
    log(text)
    return text
}
log("loaded")
