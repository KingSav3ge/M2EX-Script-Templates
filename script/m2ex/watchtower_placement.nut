// ============================================================================
// watchtower_placement.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence. Idea: Tato (M2EX Discord).
//
// The player presses a key and clicks a tile to build a watchtower there, with no general on the spot. The
// region's town must have a chosen building. A box by the cursor says whether the tile will do, and why not.
// The key or Escape ends it.
//
// SETTINGS
//   CONFIG below. The example asks for the base game's town watch or better.
//
// NEEDS
//   01_screen_marks.nut and the UI framework.
// Console: sq ::dlva_tower_mode()   Log: "[TOWERS]".
// ============================================================================
// ======================================================================== MODDER DATA
local CONFIG = {
    MOD = null,                     // your mod folder name; null runs under any mod
    KEY = "shift+t",
    BUILDING = "town_watch",        // building level the region's town needs, or better; null for none
    BUILDING_NAME = "a Town Watch", // how the box calls it
    COST = 200,
    PER_REGION = 6,                 // towers a region may have in all; 0 for no limit
    KEEP_GOING = true,              // stay in placing mode after a tower is built
}
// ==================================================================== END MODDER DATA

local function log(m) { try { println("[TOWERS] " + m) } catch (e) {} }
local function active() {
    if (CONFIG.MOD == null) return true
    try { return ::game.modName() == CONFIG.MOD } catch (e) { return false }
}
// Why no tower can stand here, or null.
local function why(t, f) {
    local r = ::stratMap.region(t.regionId), s = r == null ? null : r.settlement
    if (!t.isLand || s == null) return "Towers stand on land."
    if (s.owner == null || s.owner.id != f.id) return "This region is not yours."
    if (CONFIG.BUILDING != null && !s.hasBuildingLevel(CONFIG.BUILDING, false)) return s.displayName + " needs " + CONFIG.BUILDING_NAME + "."
    if (s.siegeCount > 0) return s.displayName + " is besieged."
    if (CONFIG.PER_REGION > 0 && r.watchtowerCount >= CONFIG.PER_REGION) return "This region has all the towers it may have."
    if (t.isImpassable || t.hasVolcano) return "Nothing can be built on this ground."
    if (t.hasRiver || t.hasCrossing) return "Nothing can be built on a river or ford."
    for (local x = -1; x <= 1; x++) for (local y = -1; y <= 1; y++) {
        local n = ::stratMap.tile(t.x + x, t.y + y)
        if (n != null && (n.hasSettlement || n.hasFort || n.hasPort || n.hasDock || n.hasWatchtower)) return "Too close to a town, fort, port or tower."
    }
    if (f.money < CONFIG.COST) return "It costs " + CONFIG.COST + " florins."
    return null
}
local MODE = { on = false, note = null }
local function lines(t) {
    local f = ::game.localFaction(), out = ["Place a watchtower"]
    if (t == null || f == null) out.append("Point at a tile on the map.")
    else {
        local no = why(t, f)
        if (no == null) MODE.note = null == MODE.note || MODE.note.x != t.x || MODE.note.y != t.y ? null : MODE.note
        out.append(no != null ? no : (MODE.note != null ? MODE.note.text : "Click to build for " + CONFIG.COST + " florins."))
    }
    out.append("Escape ends this.")
    return out
}
local function click(t) {
    local f = ::game.localFaction()
    if (f == null || !f.isPlayerControlled || why(t, f) != null) return false
    // the game has the last word: it also refuses a tile next to another realm's men
    if (f.createWatchtower(t.x, t.y) != true) { MODE.note = { x = t.x, y = t.y, text = "The game does not allow a tower here." }; return false }
    f.money = f.money - CONFIG.COST
    log("built at " + t.x + "," + t.y)
    return !CONFIG.KEEP_GOING
}
local function toggle() {
    if (MODE.on) { ::dlvaMarks.aim(null); return "off" }
    if (!active()) return "not this mod"
    MODE.note = null
    ::dlvaMarks.aim({ lines = lines, click = click, stop = function() { MODE.on = false } })
    MODE.on = true
    return "on"
}
if ("dlvaMarks" in getroottable()) ::dlvaMarks.key("towers", CONFIG.KEY, @() toggle())
else log("01_screen_marks.nut is missing")
::dlva_tower_mode <- toggle
log("loaded")
