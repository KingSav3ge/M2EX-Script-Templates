// ============================================================================
// dlva/shared/local_unit_names.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Shows units under the player faction's own name, e.g. 'Local Name (Common Name)', by writing
// UnitType.displayName during the human turn and restoring on unload.
//
// SETTINGS
//   On or off: "local_unit_names" in dlva/scripts.nut.
//   LN table faction -> {unit dictionary name: local name}, SHOW_COMMON. Never write UnitType.name (that is the
//   EDU key the
//   save stores; renaming it broke save loading).
//
// NOTES
//   Shows every unit under the PLAYER faction's own name,
//   with the common name in brackets, e.g. "Gueteurs de la Ville (Town Militia)".
//
//   M2EX keeps one displayed name per unit type, so during the human faction's
//   turn this module writes UnitType.displayName for every type the player owns, from
//   the table below. Never write UnitType.name: it is the EDU type key the save
//   stores, and changing it stops saves from loading.
//   Nothing is written to the mod's files or the save; remove
//   the file and the old names come back on the next load. Signature units have
//   their own records and text entries and are not touched here.
//
//   Pattern copied from the engine's shipped modules/recruit_order.nut.
//
// CONSOLE
//   Log: "[UNIT-NAMES]".
// ============================================================================
let { catcher, isPlayer, listen, logger, openCampaign, playerFaction } = require("dlva.lib")
local PREFIX = "[UNIT-NAMES] "
local log = logger(PREFIX)
local missed = catcher(PREFIX)

// faction -> { unit dictionary name (export_descr_unit "dictionary" line) = name in that realm's own tongue }.
// The common name follows in brackets by itself; set SHOW_COMMON = false for the local name alone.
local SHOW_COMMON = true
local LN = {
    england = {
        Town_Militia = "Fyrd",
        Peasant_Archers = "Bowmen of the Shire",
        Longbowmen = "Longbowmen",
        Billmen = "Bylmen"
    },
    france = {
        Town_Militia = "Gueteurs de la Ville",
        Peasant_Archers = "Archers des Communes",
        Crossbowmen = "Arbaletriers",
        Mailed_Knights = "Chevaliers",
        Sergeant_Spearmen = "Sergents a Pied"
    },
    hre = {
        Town_Militia = "Stadtwache",
        Peasant_Crossbowmen = "Bauernarmbruster",
        Mailed_Knights = "Ritter",
        Sergeant_Spearmen = "Spiessknechte"
    },
    spain = {
        Town_Militia = "Milicia Concejil",
        Peasant_Crossbowmen = "Ballesteros",
        Javelinmen = "Dardejeros",
        Mailed_Knights = "Caballeros"
    },
    byzantium = {
        Byzantine_Spearmen = "Kontaratoi",
        Trebizond_Archers = "Toxotai",
        Varangian_Guard = "Varangoi",
        Byzantine_Cavalry = "Hippotoxotai"
    },
    turks = {
        ME_Spear_Militia = "Mizrakli",
        Turkish_Archers = "Okcular",
        Turkomans = "Turkmen Akincilar"
    },
    // Add your own rows in the same shape.
}

local ln_real = {}      // type index -> original displayed name
local ln_faction = null // faction the names are applied for

local function ln_restore() {
    foreach (i, v in ln_real) {
        local t = ::units.at(i)
        if (t != null) t.displayName = v
    }
    ln_real = {}
    ln_faction = null
}

local function ln_apply(fname) {
    if (fname == null || !(fname in LN)) return
    if (ln_faction == fname) return
    ln_restore()
    local map = LN[fname]
    local done = 0
    for (local i = 0; i < ::units.count(); i++) {
        local t = ::units.at(i), d = t == null ? null : t.dictionary
        if (d == null || !(d in map)) continue
        try {
            if (!(i in ln_real)) ln_real[i] <- t.displayName
            t.displayName = map[d] + (SHOW_COMMON ? " (" + ln_real[i] + ")" : "")
            done++
        } catch (e) { log("type " + i + ": " + e) }
    }
    ln_faction = fname
    log("local names for " + fname + ": " + done + " unit types")
}

local function ln_apply_player() {
    if (openCampaign() == null) return
    local f = playerFaction()
    if (f == null) { log("player faction not found; local names off"); return }
    ln_apply(f.name)
}

listen("campaignMapLoaded", @(...) ln_apply_player())
listen("FactionTurnStart", function(e) {
    try { if (isPlayer(e.faction)) ln_apply(e.faction.name) } catch (err) { missed(err) }
})
listen("unloadCampaign", @(...) ln_restore())
::dlva_names_off <- ln_restore
::dlva_names_for <- @(f) ln_apply(f)
log("module loaded")
ln_apply_player()
