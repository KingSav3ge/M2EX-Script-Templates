// ============================================================================
// m2ex/unit_type_names.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence. Idea: Tato (M2EX Discord).
//
// For modders: hold Alt while a unit's scroll is open, or with the mouse on a unit card, to see the unit's
// internal type name. Alt and C copies it, ready for create_unit in the console.
//
// SETTINGS
//   On or off: "unit_type_names" in dlva/scripts.nut.
//   CONFIG below: the copy key. The names always show with Alt.
//
// NEEDS
//   dlva/lib.nut (the shared helpers)
//   01_screen_marks.nut and the UI framework.
//
// CONSOLE
//   Log: "[TYPES]".
// ============================================================================
// ======================================================================== MODDER DATA
let { catcher, logger } = require("dlva.lib")
local log = logger("[TYPES] ")
local missed = catcher("[TYPES] ")
local CONFIG = { COPY = "alt+c" }
// ==================================================================== END MODDER DATA

local NOW = { name = null, copied = null, copy = null }
local function typeOf(ctx) {
    if (ctx.unit != null) return ctx.unit.type
    local s = null
    try { s = ::ui.unitScroll() } catch (e) { missed(e) }
    if (s == null) return null
    return s.unit != null ? s.unit.type : s.unitType
}
if ("dlvaMarks" in getroottable()) {
    ::dlvaMarks.hint("types", function(ctx) {
        NOW.name = null
        if (!ctx.alt) { NOW.copied = null; return null }
        local t = typeOf(ctx)
        if (t == null) return null
        NOW.name = t.name
        NOW.copy = ctx.copy
        return [t.name, NOW.copied == t.name ? "Copied" : CONFIG.COPY + " copies it"]
    })
    ::dlvaMarks.key("types", CONFIG.COPY, function() {
        if (NOW.name == null) return
        NOW.copy(NOW.name)
        NOW.copied = NOW.name
        log("copied " + NOW.name)
    })
} else log("01_screen_marks.nut is missing")
log("loaded")
