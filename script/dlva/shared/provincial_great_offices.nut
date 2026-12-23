// ============================================================================
// dlva/shared/provincial_great_offices.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Great provincial offices (Duke of X, Strategos of Y) held for the faction that holds the key city,
// given to the lord governing it, named by culture group.
//
// SETTINGS
//   On or off: "provincial_great_offices" in dlva/scripts.nut.
//   PROV rows [key settlement, province name], title names per group, EDAN records
//   dlva_province_<settlement>.
//
// NEEDS
//   dlva/lib.nut (the shared helpers)
//
// NOTES
//   One great office per historic province, held
//   for the faction that holds the province's key city (idea from Europa Barbarorum
//   II's Strategeia and Rector Provinciae offices).
//   Records are dlva_province_<key settlement> (Type settlement_rule_types). Each faction
//   turn: an office whose key city the faction has lost is taken back; a vacant
//   office goes to the lord governing the key city (not the ruler or heir). Its
//   name follows the holder's culture group: Duke of Normandy, Strategos of
//   Macedonia, Wali of Lower Egypt, Atabeg of Jazira, Knyaz of Smolensk ...
//   EDCT: a Chancellor holding a great office may rise to Lord Palatine.
//
// CONSOLE
//   sq ::dlva_provinces_probe("england")
//   Log: "[PROVINCES]".
// ============================================================================
let { ancillary, campaign, catcher, living, logger } = require("dlva.lib")
local P = "[PROVINCES] "
local log = logger(P)
local missed = catcher(P)
local LIMIT = 20
// [settlement (descr_regions name), the name of the province in the title]. Each needs an ancillary record dlva_province_<settlement>.
local PROV = [
    ["York", "Northumbria"],
    ["Caen", "Normandy"],
    ["Bordeaux", "Aquitaine"],
    ["Rennes", "Brittany"],
    ["Innsbruck", "Tyrol"],
    ["Toledo", "New Castile"],
    ["Cordoba", "Andalusia"],
    ["Thessalonica", "Macedonia"],
    ["Antioch", "Syria"],
    ["Cairo", "Egypt"],
    // Add your own rows in the same shape.
]
local WORD = { latin = "Duke", nordic = "Jarl", central = "Voivode", rus = "Knyaz", greek = "Strategos", muslim = "Wali",
               maghreb = "Wali", turkic = "Atabeg", steppe = "Noyan", mexica = "Tlatoani" }
local FACTION_GROUP = {
    england = "latin", france = "latin", hre = "latin", spain = "latin", portugal = "latin", milan = "latin", venice = "latin", sicily = "latin", papal_states = "latin", scotland = "latin",
    denmark = "nordic",
    hungary = "central", poland = "central",
    russia = "rus",
    byzantium = "greek",
    egypt = "muslim",
    moors = "maghreb",
    turks = "turkic",
    mongols = "steppe", timurids = "steppe",
    aztecs = "mexica",
    // Add your own rows in the same shape.
}

// Asking the engine for an ancillary the mod doesn't have writes an error to the log each time, so list the names once.
local NAMES = null
local function known(name) {
    if (NAMES == null) {
        NAMES = {}
        try { for (local i = 0; i < ::vnv.ancillaryCount(); i++) NAMES[::vnv.ancillaryAt(i).name] <- true } catch (e) { missed(e); NAMES = {} }
    }
    return NAMES.len() == 0 || name in NAMES       // no list on this build: ask the engine as before
}
local function fidOf(f) { try { return f.id } catch (e) { missed(e); return -1 } }
local function title(fn, prov) {
    local g = (fn in FACTION_GROUP) ? FACTION_GROUP[fn] : "latin"
    return ((g in WORD) ? WORD[g] : "Duke") + " of " + prov
}
local function rename(anc, fn, prov) {
    local a = ancillary(anc)
    if (a == null) return
    local t = title(fn, prov)
    try { if (a.displayName != t) a.displayName = t } catch (e) { missed(e) }
}

local function factionTurn(f) {
    local c = campaign(); if (c == null) return
    local fid = fidOf(f), fn = ""
    try { fn = f.name } catch (e) { missed(e) }
    try { if (fid == c.slaveFactionId) return } catch (e) { missed(e) }
    foreach (p in PROV) {
        local key = p[0], prov = p[1], anc = "dlva_province_" + p[0]
        if (ancillary(anc) == null) continue
        local s = null
        try { s = c.settlementByName(key) } catch (e) { missed(e) }
        if (s == null) continue
        local owns = false
        try { owns = s.owner.id == fid } catch (e) { missed(e) }
        local holder = null
        try { holder = f.findAncillaryHolder(anc) } catch (e) { missed(e) }
        if (!owns) {
            if (holder != null) try { holder.removeAncillary(ancillary(anc)) } catch (e) { missed(e) }
            continue
        }
        if (living(holder)) { rename(anc, fn, prov); continue }
        local g = null
        try { g = s.governor } catch (e) { missed(e) }
        if (g == null) continue
        local r = null
        try { r = g.record } catch (e) { missed(e) }
        if (!living(r)) continue
        local top = false
        try { top = r.isLeader() || r.isHeir() } catch (e) { missed(e) }
        if (top) continue
        local cnt = 0
        try { cnt = r.ancillaryCount } catch (e) { missed(e) }
        if (cnt >= LIMIT) continue
        rename(anc, fn, prov)
        try { r.addAncillary(anc) } catch (e) { missed(e) }
    }
}

::events.on("FactionTurnStart", function(e) {
    local f = null
    try { f = e.faction } catch (x) { missed(x) }
    if (f != null) try { factionTurn(f) } catch (x) { log("turn: " + x) }
})
::dlva_provinces_probe <- function(name) {
    local c = campaign(); if (c == null) return
    local f = c.factionByName(name); if (f == null) { log("no faction " + name); return }
    foreach (p in PROV) {
        local s = null, h = null
        try { s = c.settlementByName(p[0]) } catch (e) { missed(e) }
        try { if (s == null || s.owner.id != fidOf(f)) continue } catch (e) { missed(e); continue }
        if (ancillary("dlva_province_" + p[0]) != null) try { h = f.findAncillaryHolder("dlva_province_" + p[0]) } catch (e) { missed(e) }
        try { log(title(name, p[1]) + " -> " + (h == null ? "vacant" : h.fullName)) } catch (e) { missed(e) }
    }
}
log("loaded")
