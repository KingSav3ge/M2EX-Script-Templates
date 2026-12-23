// ============================================================================
// settlement_lordships.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// A lordship ancillary per settlement given to its governor, renamed by culture/faith/size (Count of
// Paris, Emir of Aleppo); ruler and heir titles follow succession; raises ancillary limit.
//
// SETTINGS
//   Title words per culture/faith/size, EDAN records dlva_title_<settlement>, dlva_ruler_<faction>,
//   dlva_heir_<faction>. PICTURES (by group) and ARMS (by place) are optional; no pictures
//   come with this pack.
//
// NEEDS
//   ::dlvaGame (dlva/game_core.nut)
//   ::dlvaTitlesVolatile, ::persistent.dlvaTitles
//
// settlement titles - every settlement has a lordship, dlva_title_<settlement>
// in export_descr_ancillaries (Type dlva_title, +1 Loyalty, +1 Law).
//  - Granted to the settlement's governor when no living lord of the owning
//    faction holds it. A lord keeps his title while his faction holds the
//    settlement, even when he rides out; he loses it when the settlement falls.
//  - The title's name follows the culture and faith of the faction in charge and
//    the size of the settlement: Lord / Count / Duke of Paris, Castellan of a
//    castle, Emir of Cairo, Doux of Nicaea, Knyaz of Novgorod, Tlatoani of
//    Tenochtitlan ... The record is shared, but a
//    settlement's title has one holder at a time, so renaming it is safe. Names
//    are in-memory only and re-applied every load (nothing is written to files).
//  - Ruler and heir titles (dlva_ruler_<faction>, dlva_heir_<faction>, fixed
//    names such as King of England / Infante of Castile) follow the faction
//    leader and heir through every succession.
//  - Raises the ancillaries-per-character limit from 8 to 20 so titles do not
//    crowd out a lord's retinue.
// Console: sq ::dlva_titles_probe()   Log: "[TITLES]".   Save state: ::persistent.dlvaTitles
//
// ON ROME
//   No castles and no faiths: every settlement is a town.
// ============================================================================
require("dlva.game_core")
local ROME = ::dlvaGame.port == "romans"

local P = "[TITLES] "
local function log(m) { try { println(P + m) } catch (e) {} }
local LIMIT = 20
local RELIGIONS = ["catholic", "orthodox", "islam", "pagan", "heretic"]     // in descr_religions order; used when a build gives no names

// [village/town, large town/city, large city/huge city]
local T = {
    latin      = ["Lord", "Count", "Duke"],
    nordic     = ["Lord", "Jarl", "Jarl"],
    central    = ["Lord", "Castellan", "Voivode"],
    rus        = ["Boyar", "Voivode", "Knyaz"],
    greek      = ["Archon", "Kephale", "Doux"],
    muslim     = ["Shaykh", "Wali", "Emir"],
    maghreb    = ["Qaid", "Wali", "Emir"],
    turkic     = ["Bek", "Bek", "Emir"],
    steppe     = ["Noyan", "Bek", "Khan"],
    mexica     = ["Calpixqui", "Tlatoani", "Tlatoani"],
}
// Arms of a place, shown while a realm of one of these groups holds it.
local ARMS = {
    // ["London"] = "arms_london.tga",
}
// Pictures by group and size, in data/ui/ancillaries, in the same order as the words. A group with no row keeps the
// picture its ancillary records name.
local PICTURES = {
    // latin = ["lord_1.tga", "lord_2.tga", "lord_3.tga"],
}
local ARMS_GROUPS = ["latin", "nordic", "central", "rus", "greek"]
// Realms whose group the culture and faith rule in groupOf() would get wrong.
local BY_FACTION = {
    denmark = "nordic", moors = "maghreb", turks = "turkic", mongols = "steppe", timurids = "steppe",
    // Add your own rows in the same shape.
}

local function campaign() { try { return ::Campaign.current() } catch (e) { return null } }
local function fname(f) { try { return f.name } catch (e) { return "" } }
local function cultureOf(f) {
    local id = null
    try { id = f.cultureId } catch (e) {}
    if (id == null) try { id = f.record.cultureId } catch (e) {}
    if (id == null) return ""
    try { return ::game.cultureName(id).tolower() } catch (e) { return "" }
}
local function faithOf(f) {
    if (ROME) return ""        // Rome has no faiths
    local n = ::dlvaGame.faithOf(f), id = f.religionId
    if (n != "") return n
    return (id >= 0 && id < RELIGIONS.len()) ? RELIGIONS[id] : ""
}
local function groupOf(f) {
    local n = fname(f)
    if (n in BY_FACTION) return BY_FACTION[n]
    local c = cultureOf(f), r = faithOf(f)
    if (r == "islam") return "muslim"
    if (c == "greek") return r == "orthodox" ? "greek" : "latin"
    if (c == "eastern_european") return r == "orthodox" ? "rus" : "central"
    if (c == "mesoamerican") return "mexica"
    return "latin"
}
local function tier(s) { local l = 0; try { l = s.level } catch (e) {} return l >= 4 ? 2 : (l >= 2 ? 1 : 0) }
local function sname(s) { try { local d = s.displayName; if (d != null && d != "") return d } catch (e) {} try { return s.name } catch (e) { return "?" } }
local function titleWord(f, s) {
    local g = groupOf(f), t = tier(s), w = T[g][t]
    local castle = false
    try { castle = s.isCastle } catch (e) {}
    if (!ROME && castle && g == "latin" && t < 2) w = "Castellan"
    local img = g in PICTURES ? PICTURES[g][t] : null, d = sname(s)
    if (d in ARMS && ARMS_GROUPS.indexof(g) != null) img = ARMS[d]
    return [w, img]
}

local function st() {
    local s = null
    try { if (!("dlvaTitles" in ::persistent)) ::persistent.dlvaTitles <- {}; s = ::persistent.dlvaTitles }
    catch (e) { if (!("dlvaTitlesVolatile" in getroottable())) ::dlvaTitlesVolatile <- {}; s = ::dlvaTitlesVolatile }
    if (!("holders" in s)) s.holders <- {}
    return s
}
// Asking the engine for an ancillary the mod doesn't have writes an error to the log each time, so list the names once.
local NAMES = null
local function known(name) {
    if (NAMES == null) {
        NAMES = {}
        try { for (local i = 0; i < ::vnv.ancillaryCount(); i++) NAMES[::vnv.ancillaryAt(i).name] <- true } catch (e) { NAMES = {} }
    }
    return NAMES.len() == 0 || name in NAMES       // no list on this build: ask the engine as before
}
local function rec(key) { try { return known(key) ? ::vnv.ancillary(key) : null } catch (e) { return null } }

// Rename one settlement's title for its present owner.
local function rename(s) {
    local f = null
    try { f = s.owner } catch (e) {}
    if (f == null) return
    local key = "dlva_title_" + s.name, a = rec(key)
    if (a == null) return
    local w = titleWord(f, s), n = sname(s)
    try { a.displayName = w[0] + " of " + n } catch (e) {}
    if (w[1] != null) try { a.imagePath = "data/ui/ancillaries/" + w[1] } catch (e) { log("picture " + w[1] + ": " + e) }
    try { a.description = "The " + w[0] + " of " + n + " holds the settlement and its lands in his liege's name, answering for its rents, its justice and its walls." } catch (e) {}
}
local function renameAll() {
    local c = campaign(); if (c == null) return
    local n = 0
    try { for (local i = 0; i < c.settlementCount; i++) { local s = c.settlement(i); if (s != null) { rename(s); n++ } } } catch (e) { log("renameAll: " + e) }
    log("named " + n + " titles")
}

local function isAliveRec(r) { try { return r != null && r.isAlive } catch (e) { return false } }

// One faction's turn: strip titles to lost settlements, grant vacant titles to governors.
local function factionTurn(f) {
    local fid = -1
    try { fid = f.id } catch (e) { try { fid = f.index } catch (x) {} }
    try { local c = campaign(); if (c != null && fid == c.slaveFactionId) return } catch (e) {}
    local H = st().holders, c = campaign()
    foreach (key, hf in clone H) {
        if (hf != fid) continue
        local sn = key.slice(11), s = null
        try { s = c.settlementByName(sn) } catch (e) {}
        local lost = true
        try { lost = s == null || s.owner.id != fid } catch (e) {}
        local holder = null
        try { holder = f.findAncillaryHolder(key) } catch (e) {}
        if (lost) {
            if (holder != null) try { holder.removeAncillary(rec(key)) } catch (e) {}
            H.$rawdelete(key)
        } else if (!isAliveRec(holder)) H.$rawdelete(key)
    }
    local n = 0
    try { n = f.settlementCount } catch (e) {}
    for (local i = 0; i < n; i++) {
        local s = null
        try { s = f.settlement(i) } catch (e) {}
        if (s == null) continue
        rename(s)
        local key = "dlva_title_" + s.name
        if (rec(key) == null || key in H) continue
        local pre = null
        try { pre = f.findAncillaryHolder(key) } catch (e) {}
        if (isAliveRec(pre)) { H[key] <- fid; continue }   // a lord who started with it (descr_strat)
        local g = null
        try { g = s.governor } catch (e) {}
        if (g == null) continue
        local ok = false
        try { ok = g.isGeneral() } catch (e) {}
        if (!ok) continue
        local r = null
        try { r = g.record } catch (e) {}
        if (r == null) continue
        local cnt = 0
        try { cnt = r.ancillaryCount } catch (e) {}
        if (cnt >= LIMIT) continue
        local got = false
        try { got = r.addAncillary(key) } catch (e) {}
        if (got) H[key] <- fid
    }
}

// Ruler and heir titles: dlva_ruler_<faction> on the leader, dlva_heir_<faction> on the heir.
local function sameRec(a, b) { try { return a != null && b != null && a.index == b.index && a.fullName == b.fullName } catch (e) { return false } }
local function keepOn(f, key, who) {
    if (rec(key) == null) return
    local holder = null
    try { holder = f.findAncillaryHolder(key) } catch (e) {}
    if (holder != null && !sameRec(holder, who)) try { holder.removeAncillary(rec(key)) } catch (e) {}
    if (who == null || sameRec(holder, who)) return
    local cnt = 0
    try { cnt = who.ancillaryCount } catch (e) {}
    if (cnt < LIMIT) try { who.addAncillary(key) } catch (e) {}
}
local function courtTitles(f) {
    local n = fname(f), L = null, Hr = null
    if (n == "" || n == "slave") return   // rebels hold no court titles (no dlva_ruler_slave record)
    try { L = f.leader } catch (e) {}
    try { Hr = f.heir } catch (e) {}
    keepOn(f, "dlva_ruler_" + n, L)
    keepOn(f, "dlva_heir_" + n, sameRec(Hr, L) ? null : Hr)
}

local BOOT = { done = false }
local function boot() {
    if (BOOT.done || campaign() == null) return
    try { if (!campaign().isOpen) return } catch (e) {}
    BOOT.done = true
    try { ::game.setAncillaryLimit(LIMIT) } catch (e) { log("setAncillaryLimit: " + e) }
    renameAll()
    log("registered")
}
::events.on("campaignTick", function(...) { if (!BOOT.done) try { boot() } catch (e) { log("boot failed: " + e) } })
::events.on("campaignMapLoaded", function(...) { BOOT.done = false; try { boot() } catch (e) { log("boot failed: " + e) } })
::events.on("FactionTurnStart", function(e) {
    local f = null
    try { f = e.faction } catch (x) {}
    if (f != null) try { factionTurn(f) } catch (x) { log("turn: " + x) }
    if (f != null) try { courtTitles(f) } catch (x) { log("court: " + x) }
})
::dlva_titles_probe <- function() {
    local H = st().holders, n = 0
    foreach (k, v in H) n++
    log(n + " titles held")
    local c = campaign()
    if (c != null) for (local i = 0; i < c.settlementCount && i < 12; i++) {
        local s = c.settlement(i), a = rec("dlva_title_" + s.name)
        try { log(s.name + " -> " + (a == null ? "no record" : a.displayName) + (("dlva_title_" + s.name) in H ? " (held)" : "")) } catch (e) {}
    }
}
try { boot() } catch (e) {}
log("loaded")
