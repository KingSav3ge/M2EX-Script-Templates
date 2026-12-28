// ============================================================================
// rex/resource_placement.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Places, moves and removes trade resources on the campaign map while a campaign runs. Each line of the lists
// below is carried out once in a campaign, on its turn or later, and is kept in the save. It works in a campaign
// that is already under way.
//
// SETTINGS
//   On or off: "resource_placement" in dlva/scripts.nut.
//   MOD, PLACE, MOVE and REMOVE below. Coordinates are the ones in descr_strat.txt.
//   resource: a type from descr_sm_resources.txt. The base game has gold, silver, pottery, furs, grain, timber,
//   iron, olive_oil, wine, slaves, glass, marble, textiles, purple_dye, incense, silk, wild_animals, hides, tin,
//   copper, lead, amber, elephants, camels, pigs, dogs.
//
// NEEDS
//   Nothing else. It also works alone, copied into script/modules.
//   ::persistent.dlvaResources, ::dlvaResources
//
// CONSOLE
//   sq ::dlva_resource_place("iron", 120, 85)     place one now
//   sq ::dlva_resource_here("iron")               place one on the tile under the cursor
//   sq ::dlva_resource_move(120, 85, 122, 86)
//   sq ::dlva_resource_remove(120, 85)
//   sq ::dlva_resource_info(120, 85)              what is on a tile, or why nothing can be
//   sq ::dlva_resource_status()                   how far the lists are
//   Each answers "ok" or the reason it was refused. Log: "[RESOURCES]".
//
// NOTES
//   A resource can't stand on water, a river or ford, a mountain, a cliff, impassable ground, an inland region
//   border, or a tile with a town, fort, port, watchtower or another resource,
//   the region's unseen slaves included.
//   A line that is refused is tried again every turn; the log says why, once.
//   slaves are refused: Rome shows them only for some turns after a town is enslaved.
// ============================================================================
// ======================================================================== MODDER DATA
local MOD = null                // your mod folder name; null runs under any mod

// { resource = "iron", x = 120, y = 85 }                  on the first turn the script runs
// { resource = "incense", x = 201, y = 90, turn = 40 }       from turn 40 on
local PLACE = [
]
// { x = 120, y = 85, toX = 122, toY = 86, turn = 10 }
local MOVE = [
]
// { x = 120, y = 85, turn = 60 }
local REMOVE = [
]
// ==================================================================== END MODDER DATA

local function log(m) { println("[RESOURCES] " + m) }

// Why no resource can stand on this tile, or null. The December 2026 builds don't look for another resource
// themselves, so this has to.
local function why(x, y) {
    local t = ::stratMap.tile(x, y)
    if (t == null || (x == 0 && y == 0)) return "that is off the map"
    if (t.resource != null) return "there is already a resource (" + t.resource.displayName + ")"
    if (!t.isLand) return "that is water"
    if (t.hasRiver || t.hasCrossing) return "that is a river or ford"
    if (t.isImpassable || t.hasVolcano || t.hasCliff) return "that ground is impassable"
    if (t.isBorder && !t.isLandCoast) return "that is a region border"
    if (t.hasSettlement || t.hasFort || t.hasPort || t.hasWatchtower) return "a town, fort, port or watchtower stands there"
    local r = ::stratMap.region(t.regionId)
    if (r == null || r.settlement == null) return "that region has no town"
    // Slaves that are out of sight are not in t.resource, and the game would put a second resource on top of them.
    for (local i = 0; i < r.resourceCount; i++) { local m = r.resource(i); if (m.x == x && m.y == y) return "the region's slaves resource lies there, out of sight" }
    return null
}

// Each of these answers null when it worked, or the reason it did not.
local function place(type, x, y) {
    if (type == "slaves") return "Rome places slaves itself, when a town is enslaved"
    local no = why(x, y)
    if (no != null) return no
    local said = ::game.runConsoleCommand("create_resource", x + " " + y + " " + type)
    local m = ::stratMap.tile(x, y).resource
    if (m == null) return "the game refused " + type + (said == null || said == "" ? "" : ": " + said)
    // Builds up to December 7 leave a new resource without a town, so nobody would trade it.
    if (m.settlement == null) m.settlement = ::stratMap.region(m.regionId).settlement
    log(type + " placed at " + x + "," + y + " in " + ::stratMap.region(m.regionId).name)
    return null
}
local function move(x, y, toX, toY) {
    local t = ::stratMap.tile(x, y), m = t == null ? null : t.resource
    if (m == null) return "there is no resource at " + x + "," + y
    local no = why(toX, toY)
    if (no != null) return no
    if (m.moveTo(toX, toY) != true) return "the game refused the move"
    log("resource moved from " + x + "," + y + " to " + toX + "," + toY)
    return null
}
local function remove(x, y) {
    local t = ::stratMap.tile(x, y), m = t == null ? null : t.resource
    if (m == null) return "there is no resource at " + x + "," + y
    if (m.mineBuilt) return "it is being mined"
    local id = m.id, r = ::stratMap.region(m.regionId)
    local said = ::game.runConsoleCommand("remove_resource", x + " " + y)
    if (::stratMap.tile(x, y).resource != null) return "the game refused" + (said == null || said == "" ? "" : ": " + said)
    // The same builds leave the region marked as having this type, which recruitment reads.
    local left = false
    for (local i = 0; i < r.resourceCount; i++) if (r.resource(i).id == id) left = true
    if (!left && id < 32 && r.hasResourceType(id)) r.resourceTypeMask = r.resourceTypeMask & ~(1 << id)
    log("resource removed at " + x + "," + y + " in " + r.name)
    return null
}
// For other scripts.
::dlvaResources <- { why, place, move, remove }

// ---------------------------------------------------------------- the lists
local function store() {
    if (!("dlvaResources" in ::persistent)) ::persistent.dlvaResources <- { done = {} }
    return ::persistent.dlvaResources
}
local TOLD = {}                 // refusals already in the log
local function each(rows, word, name, act, turn) {
    local done = store().done
    foreach (row in rows) {
        local key = word + " " + name(row)
        if (key in done || turn < (row?.turn ?? 0)) continue
        local no = null
        try no = act(row) catch (e) no = "error: " + e
        if (no == null) done[key] <- turn
        else if (!(key in TOLD)) { TOLD[key] <- true; log("could not " + key + ": " + no) }
    }
}
local function run(turn) {
    each(REMOVE, "remove", @(r) r.x + "," + r.y, @(r) remove(r.x, r.y), turn)
    each(MOVE, "move", @(r) r.x + "," + r.y + " to " + r.toX + "," + r.toY, @(r) move(r.x, r.y, r.toX, r.toY), turn)
    each(PLACE, "place", @(r) r.resource + " at " + r.x + "," + r.y, @(r) place(r.resource, r.x, r.y), turn)
}
// Scripts load after the first campaignMapLoaded, so a tick starts the work: a moment after the map opens, then
// once each turn.
local WAIT = { ticks = 0, turn = -1 }
::events.on("campaignTick", function(...) {
    if (WAIT.ticks < 30) { WAIT.ticks++; return }
    local c = ::Campaign.current()
    if (c == null || c.turnNumber == WAIT.turn) return
    WAIT.turn = c.turnNumber
    if (MOD == null || ::game.modName() == MOD) run(WAIT.turn)
})
::events.on("campaignMapLoaded", function(...) { WAIT.ticks = 0; WAIT.turn = -1 })

// ---------------------------------------------------------------- console
local function answer(no) { return no == null ? "ok" : no }
::dlva_resource_place <- @(type, x, y) answer(place(type, x, y))
::dlva_resource_move <- @(x, y, toX, toY) answer(move(x, y, toX, toY))
::dlva_resource_remove <- @(x, y) answer(remove(x, y))
::dlva_resource_here <- function(type) {
    local t = ::stratMap.hoveredTile()
    return t == null ? "point at a tile on the map" : t.x + "," + t.y + ": " + answer(place(type, t.x, t.y))
}
::dlva_resource_info <- function(x, y) {
    local t = ::stratMap.tile(x, y), m = t == null ? null : t.resource
    if (m == null) return why(x, y) ?? "free: a resource can stand here"
    return m.displayName + ", value " + m.value + ", " + (m.settlement == null ? "no town" : "traded by " + m.settlement.displayName)
}
::dlva_resource_status <- function() {
    return store().done.len() + " done of " + (PLACE.len() + MOVE.len() + REMOVE.len()) + " lines"
}
log("loaded: " + PLACE.len() + " to place, " + MOVE.len() + " to move, " + REMOVE.len() + " to remove")
