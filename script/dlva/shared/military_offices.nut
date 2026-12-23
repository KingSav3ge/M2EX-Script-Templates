// ============================================================================
// dlva/shared/military_offices.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Three military offices per faction (commander, marshal, admiral) as ancillaries named by culture
// group; vacancies go to the best general by command/career.
//
// SETTINGS
//   On or off: "military_offices" in dlva/scripts.nut.
//   FACTION_GROUP map, GROUPS, ancillary record names dlva_office_<office>_<group> in EDAN. Raises
//   ancillary limit (setAncillaryLimit, max 127).
//
// NEEDS
//   dlva/lib.nut (the shared helpers)
//
// NOTES
//   Three offices in every faction, one holder each:
//     commander  supreme command of the host (Constable, Megas Domestikos,
//                Amir al-Jaysh, Atabeg al-Asakir, Orlok, Tlacochcalcatl ...)
//     marshal    second in the host (Marshal, Protostrator, Isfahsalar, Subashi,
//                Noyan, Tlacatecatl ...)
//     admiral    master of the fleet (Admiral, Megas Doux, Amir al-Bahr ...)
//   Records are dlva_office_<office>_<group> in export_descr_ancillaries; the name
//   comes from the faction's culture group (table below, built from descr_sm_factions).
//   A holder keeps his office while he lives; a vacancy goes on the faction's turn to
//   the best general by Command and career (commander, then marshal; generals on the
//   military path first, governors last; the ruler and heir are not appointed) and to the best admiral by Naval
//   Command. Offices given in descr_strat
//   are respected. Uses the ancillary limit set by settlement_lordships.nut.
//
// CONSOLE
//   sq ::dlva_offices_probe("england")
//   Log: "[OFFICES]".
// ============================================================================
let { ancillary, campaign, catcher, fname, living, logger, sameRecord, traitLevel } = require("dlva.lib")
local P = "[OFFICES] "
local log = logger(P)
local missed = catcher(P)
local LIMIT = 20
local OFFICES = ["commander", "marshal", "admiral"]
local GROUPS = ["latin", "nordic", "central", "rus", "greek", "muslim", "maghreb", "turkic", "steppe", "mexica"]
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
local function key(o, g) { return "dlva_office_" + o + "_" + g }

local function candidates(f) {
    local gens = [], adms = []
    local n = 0
    try { n = f.characterCount } catch (e) { missed(e) }
    for (local i = 0; i < n; i++) {
        local c = null
        try { c = f.character(i) } catch (e) { missed(e) }
        if (c == null) continue
        local r = null
        try { r = c.record } catch (e) { missed(e) }
        if (!living(r)) continue
        local child = false
        try { child = r.isChild } catch (e) { missed(e) }
        if (child) continue
        local t = ""
        try { t = c.typeName } catch (e) { missed(e) }
        if (t == "admiral") { adms.append(r); continue }
        local g = false
        try { g = c.isGeneral() } catch (e) { missed(e) }
        if (!g) continue
        local top = false
        try { top = r.isLeader() || r.isHeir() } catch (e) { missed(e) }
        if (!top) gens.append(r)
    }
    return [gens, adms]
}
// Proven commanders are preferred (+1, and +1 per level of GoodCommander). A lord known better as an administrator
// is passed over (-3) unless nobody else is fit.
local function score(r, naval) {
    local s = 0
    try { s = naval ? r.navalCommand : r.command } catch (e) { missed(e) }
    if (naval) return s
    local general = traitLevel(r, "GoodCommander"), governor = traitLevel(r, "GoodAdministrator")
    if (general > 0) s += 1 + general
    if (governor > general) s -= 3
    return s
}
local function best(list, naval, taken) {
    local b = null, bs = -999
    foreach (r in list) {
        local skip = false
        foreach (t in taken) if (sameRecord(r, t)) skip = true
        if (skip) continue
        local cnt = 0
        try { cnt = r.ancillaryCount } catch (e) { missed(e) }
        if (cnt >= LIMIT) continue
        local s = score(r, naval)
        if (s > bs) { b = r; bs = s }
    }
    return b
}

local function factionTurn(f) {
    local n = fname(f)
    if (!(n in FACTION_GROUP)) return
    local g = FACTION_GROUP[n], cand = null, holders = {}
    foreach (o in OFFICES) {
        // swap offices of another group (a change of faith or culture, or an old
        // descr_strat name) for this group's office, on the same holder
        local k = key(o, g)
        foreach (og in GROUPS) {
            if (og == g || ancillary(key(o, og)) == null) continue
            local h = null
            try { h = f.findAncillaryHolder(key(o, og)) } catch (e) { missed(e) }
            if (h == null) continue
            try { h.removeAncillary(ancillary(key(o, og))) } catch (e) { missed(e) }
            local cur = null
            if (ancillary(k) != null) try { cur = f.findAncillaryHolder(k) } catch (e) { missed(e) }
            if (living(h) && cur == null && ancillary(k) != null) try { h.addAncillary(k) } catch (e) { missed(e) }
        }
        if (ancillary(k) == null) continue
        local h = null
        try { h = f.findAncillaryHolder(k) } catch (e) { missed(e) }
        if (living(h)) { holders[o] <- h; continue }
        if (h != null) try { h.removeAncillary(ancillary(k)) } catch (e) { missed(e) }
        if (cand == null) cand = candidates(f)
        local taken = []
        foreach (x, v in holders) taken.append(v)
        local pick = best(o == "admiral" ? cand[1] : cand[0], o == "admiral", taken)
        if (pick != null) { local ok = false; try { ok = pick.addAncillary(k) } catch (e) { missed(e) } if (ok) holders[o] <- pick }
    }
}

::events.on("FactionTurnStart", function(e) {
    local f = null
    try { f = e.faction } catch (x) { missed(x) }
    if (f != null) try { factionTurn(f) } catch (x) { log("turn: " + x) }
})
::dlva_offices_probe <- function(name) {
    local c = campaign(); if (c == null) return
    local f = c.factionByName(name); if (f == null || !(name in FACTION_GROUP)) { log("no faction " + name); return }
    foreach (o in OFFICES) {
        local k = key(o, FACTION_GROUP[name]), h = null
        try { h = f.findAncillaryHolder(k) } catch (e) { missed(e) }
        local a = ancillary(k)
        try { log(o + ": " + (a == null ? k : a.displayName) + " -> " + (h == null ? "vacant" : h.fullName)) } catch (e) { missed(e) }
    }
}
log("loaded")
