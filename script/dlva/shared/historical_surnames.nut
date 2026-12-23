// ============================================================================
// dlva/shared/historical_surnames.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// When descr_strat links a child to a father, the engine renames the child to "first name + father's surname",
// and a child of a father with no surname has none. Once, at the start of a new campaign, this script writes the
// surname history remembers through CharacterRecord.lastName. The engine re-spells the whole name and saves it.
//
// SETTINGS
//   On or off: "historical_surnames" in dlva/scripts.nut.
//   NAMES: [faction, first name, age at the start, surname]. The surname must be in that faction's list in
//   descr_names.txt, spelled as it is there with "_" for a space.
//
// NEEDS
//   dlva/lib.nut (the shared helpers)
//   Nothing. State: ::persistent.dlvaSurnames, so a loaded game is left alone.
//
// CONSOLE
//   sq ::dlva_family_names_run(true) runs it again
//   Log: "[FAMNAMES]".
// ============================================================================
let { logger } = require("dlva.lib")
local log = logger("[FAMNAMES] ")
local NAMES = [
    ["england", "Robert", 24, "Curthose"],
    ["hre", "Henry", 22, "Salier"],
    ["denmark", "Charles", 19, "Svendsen"],
    // Add your own rows in the same shape.
]

local function plain(s) { return s == null ? "" : " ".join(s.tostring().split("_")).strip().tolower() }

local function find(f, first, age) {
    for (local i = 0; i < f.characterRecordCount; i++) {
        local r = f.characterRecord(i)
        if (r != null && plain(r.shortName) == plain(first) && r.age.tointeger() == age) return r
    }
    return null
}
::dlva_family_names_run <- function(force = false) {
    local c = ::Campaign.current()
    if (c == null || !c.isOpen) return 0
    if (!force && (("dlvaSurnames" in ::persistent) || c.turnNumber > 1)) return 0
    ::persistent.dlvaSurnames <- true
    local done = 0
    foreach (row in NAMES) {
        local f = c.factionByName(row[0])
        if (f == null) continue
        try {
            local r = find(f, row[1], row[2])
            if (r == null) { log("not found: " + row[0] + " " + row[1] + ", age " + row[2]); continue }
            r.lastName = row[3]
            if (plain(r.lastName) == plain(row[3])) done++
            else log(row[0] + " " + row[1] + ": the engine did not take " + row[3] + " (is it in descr_names?)")
        } catch (e) { log(row[0] + " " + row[1] + ": " + e) }
    }
    log("surnames written: " + done + " of " + NAMES.len())
    return done
}
try { ::dlva_family_names_run() } catch (e) { log("start: " + e) }
::events.on("campaignMapLoaded", function(...) { try { ::dlva_family_names_run() } catch (e) { log("map: " + e) } })
