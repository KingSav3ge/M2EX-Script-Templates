// ============================================================================
// dlva/shared/generals_and_climate.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Hidden clime labels on campaigning lords from the climate/ground of their tile; EDCT triggers turn
// them into acclimatisation traits and Hard Country / Familiar Ground modifiers. Idea from EB II.
//
// SETTINGS
//   On or off: "generals_and_climate" in dlva/scripts.nut.
//   CLIME map (climate name -> clime), LABEL/ACCLIM trait names, NATIVE (culture -> climes), FACTION_NATIVE.
//   The traits and triggers it needs are ready to paste: data/script_traits (README there).
//
// NEEDS
//   dlva/lib.nut (the shared helpers)
//
// NOTES
//   Campaigning lords feel the land they fight in (idea from Europa
//   Barbarorum II's region-label traits).
//   Each faction turn, every family lord on the map gets a hidden clime label from
//   the climate (and mountain ground) of the tile he stands on - DLVA_Clime_Arid,
//   _Steppe, _Cold, _Mountain, _Tropical - and loses the others. Lords inside a
//   settlement are sheltered and carry no label. EDCT triggers on the labels make a
//   lord who campaigns there acclimatised over time (Desert/Steppe/Winter/Mountain/
//   Jungle Campaigner, then Veteran). A general commanding a stack in a clime he is
//   not used to suffers Hard Country (-1 morale); a veteran of that clime fights on
//   Familiar Ground (+1 command, +1 morale). Lords whose culture belongs to a clime
//   are born to it and count as acclimatised there.
//
// CONSOLE
//   sq ::dlva_climes_probe("england")
//   Log: "[CLIMES]".
// ============================================================================
let { catcher, logger, traitLevel } = require("dlva.lib")
local P = "[CLIMES] "
local log = logger(P)
local missed = catcher(P)
local CLIME = { sandy_desert = "arid", rocky_desert = "arid", semi_arid = "arid", steppe = "steppe",
                temperate_coniferous_forest = "cold", highland = "mountain", alpine = "mountain", tropical = "tropical" }
local LABEL = { arid = "DLVA_Clime_Arid", steppe = "DLVA_Clime_Steppe", cold = "DLVA_Clime_Cold", mountain = "DLVA_Clime_Mountain", tropical = "DLVA_Clime_Tropical" }
local ACCLIM = { arid = "DLVA_Acclim_Desert", steppe = "DLVA_Acclim_Steppe", cold = "DLVA_Acclim_Cold", mountain = "DLVA_Acclim_Mountain", tropical = "DLVA_Acclim_Tropical" }
// Which climes a culture is born to (descr_cultures names; Rome's cultures are listed after Medieval II's).
local NATIVE = { middle_eastern = ["arid"], northern_european = ["cold"], eastern_european = ["cold", "steppe"], greek = ["arid"], mesoamerican = ["tropical", "mountain"],
                 egyptian = ["arid"], carthaginian = ["arid"], parthian = ["steppe", "arid"], barbarian = ["cold"], nomad = ["steppe", "cold"] }
// Factions whose culture says the wrong thing, for example a steppe people that uses the middle_eastern culture.
local FACTION_NATIVE = { mongols = ["steppe", "cold"], timurids = ["steppe", "arid"], russia = ["cold", "steppe"] }
local NAMES = {}

local function climateName(i) {
    if (i in NAMES) return NAMES[i]
    local n = ""
    try { n = ::game.climateName(i) } catch (e) { missed(e) }
    NAMES[i] <- n
    return n
}
local function mountainGround(g) {
    try { return g == ::Enum.StrategyGroundType.lowMountains || g == ::Enum.StrategyGroundType.highMountains } catch (e) { missed(e); return false }
}
local function climeAt(x, y) {
    local t = null
    try { t = ::stratMap.tile(x, y) } catch (e) { missed(e) }
    if (t == null) return null
    local g = -1
    try { g = t.groundType } catch (e) { missed(e) }
    if (mountainGround(g)) return "mountain"
    local ci = -1
    try { ci = t.climate } catch (e) { missed(e) }
    local n = climateName(ci)
    return (n in CLIME) ? CLIME[n] : null
}
local function setTrait(r, t, want) {
    local have = traitLevel(r, t) > 0
    if (want && !have) try { r.addTrait(t, 1) } catch (e) { missed(e) }
    else if (!want && have) try { r.removeTrait(t) } catch (e) { missed(e) }
}

local function factionTurn(f) {
    local fn = ""
    try { fn = f.name } catch (e) { missed(e) }
    local native = []
    try {
        local cu = ::game.cultureName(f.cultureId).tolower()
        native = fn in FACTION_NATIVE ? FACTION_NATIVE[fn] : (cu in NATIVE ? NATIVE[cu] : [])
    } catch (e) { log("culture of " + fn + ": " + e) }
    local n = 0
    try { n = f.characterCount } catch (e) { missed(e) }
    for (local i = 0; i < n; i++) {
        local c = null
        try { c = f.character(i) } catch (e) { missed(e) }
        if (c == null) continue
        local tn = ""
        try { tn = c.typeName } catch (e) { missed(e) }
        if (tn != "named character") continue
        local r = null
        try { r = c.record } catch (e) { missed(e) }
        if (r == null) continue
        local child = false
        try { child = r.isChild } catch (e) { missed(e) }
        if (child) continue
        local inTown = false
        try { inTown = c.settlement != null } catch (e) { missed(e) }
        local cl = null
        if (!inTown) try { cl = climeAt(c.x, c.y) } catch (e) { missed(e) }
        foreach (k, lab in LABEL) setTrait(r, lab, cl == k)
        foreach (k in native) if (traitLevel(r, ACCLIM[k]) < 1) try { r.addTrait(ACCLIM[k], 1) } catch (e) { missed(e) }
        local cmd = false
        try { cmd = c.army != null } catch (e) { missed(e) }
        local a = (cl == null) ? -1 : traitLevel(r, ACCLIM[cl])
        setTrait(r, "DLVA_Clime_Familiar", cmd && a >= 2)
        setTrait(r, "DLVA_Clime_Hardship", cmd && a == 0)
    }
}

::events.on("FactionTurnStart", function(e) {
    local f = null
    try { f = e.faction } catch (x) { missed(x) }
    if (f != null) try { factionTurn(f) } catch (x) { log("turn: " + x) }
})
::dlva_climes_probe <- function(name) {
    local c = null
    try { c = ::Campaign.current() } catch (e) { missed(e) }
    if (c == null) return
    local f = c.factionByName(name); if (f == null) { log("no faction " + name); return }
    for (local i = 0; i < f.characterCount; i++) {
        local ch = f.character(i)
        try { log(ch.record.fullName + " @" + ch.x + "," + ch.y + " clime " + climeAt(ch.x, ch.y) + " climate " + climateName(::stratMap.tile(ch.x, ch.y).climate)) } catch (e) { missed(e) }
    }
}
log("loaded")
