// ============================================================================
// m2ex/titles_menu.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence. Idea: Tato (M2EX Discord).
//
// Select a general and press the key: a menu lists the towns whose title nobody holds, then the titles other
// generals hold. One click gives a title to the selected general, wherever both men are. A general has one
// title: taking a second hands his old one to the other man, or leaves it vacant.
//
// SETTINGS
//   On or off: "titles_menu" in dlva/scripts.nut.
//   CONFIG below. TYPES are the ancillary types that count as titles. The example uses the base game's relics,
//   as it has no titles. TOWN is the start of the ancillary names that belong to a town, followed by the town's
//   internal name, as in settlement_lordships.nut. Those are the ones that can be vacant.
//
// NEEDS
//   dlva/lib.nut (the shared helpers)
//   ::dlvaUI.kit (00_panel_kit). The key needs 01_screen_marks.nut; without it, open the menu from the bar.
//
// CONSOLE
//   sq ::dlva_titles_menu()
//   Log: "[TITLEMENU]".
// ============================================================================
// ======================================================================== MODDER DATA
let { catcher, logger } = require("dlva.lib")
local log = logger("[TITLEMENU] ")
local missed = catcher("[TITLEMENU] ")
local CONFIG = {
    KEY = "shift+g",
    TYPES = ["relic"],              // lower case
    TOWN = "dlva_title_",           // null: no town titles
    ONE_EACH = true,
}
// ==================================================================== END MODDER DATA

local function K() { return ::dlvaUI.kit }
local function isTown(name) { return CONFIG.TOWN != null && name.indexof(CONFIG.TOWN) == 0 }
local function isTitle(a) { return isTown(a.name) || CONFIG.TYPES.indexof(a.type.tolower()) != null }
local function titlesOf(r) {
    local out = []
    for (local i = 0; i < r.ancillaryCount; i++) { local a = r.getAncillary(i); if (a != null && isTitle(a)) out.append(a) }
    return out
}
local function me() { return ::game.localFaction() }
// A captain also leads an army, but only a named character can hold a title.
local function isLord(c) { return c != null && c.typeName == "named character" && c.record != null }
// Living generals of the realm on the map: [CharacterRecord]
local function generals(f) {
    local out = []
    for (local i = 0; i < f.characterCount; i++) {
        local c = f.character(i)
        if (isLord(c) && c.record.isAlive) out.append(c.record)
    }
    return out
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
// { vacant = [{ a, town }], held = [{ a, by }] }, without what `who` holds himself
local function list(f, who) {
    local vacant = [], held = []
    if (CONFIG.TOWN != null) for (local i = 0; i < f.settlementCount; i++) {
        local s = f.settlement(i), a = known(CONFIG.TOWN + s.name) ? ::vnv.ancillary(CONFIG.TOWN + s.name) : null
        if (a == null) continue
        local by = f.findAncillaryHolder(a.name)
        if (by == null || !by.isAlive) vacant.append({ a = a, town = s.displayName })
    }
    foreach (r in generals(f)) if (r.index != who.index) foreach (a in titlesOf(r)) held.append({ a = a, by = r })
    return { vacant = vacant, held = held }
}
// The game's transfer flag only covers men who meet, so it is not asked here.
local function move(a, from, to) {
    if (from != null && !from.removeAncillary(a)) return false
    if (to == null || to.addAncillary(a.name)) return true
    if (from != null) from.addAncillary(a.name)         // he could not take it: put it back
    return false
}
local function give(a, by, who) {
    local old = CONFIG.ONE_EACH ? titlesOf(who) : []
    foreach (o in old) if (!move(o, who, null)) return "His present title cannot be taken from him."
    if (!move(a, by, who)) {
        foreach (o in old) who.addAncillary(o.name)
        return who.displayName + " cannot hold this title."
    }
    // his old title goes to the man he took this one from; a town's title may also stay vacant
    foreach (o in old) if ((by == null || !by.addAncillary(o.name)) && !isTown(o.name)) {
        move(a, who, by)
        foreach (p in old) if (!who.hasAncillary(p.name)) { if (by != null && by.hasAncillary(p.name)) by.removeAncillary(p); who.addAncillary(p.name) }
        return "Nobody could take over " + o.displayName + "."
    }
    log(a.name + " -> " + who.displayName)
    return a.displayName + " now belongs to " + who.displayName + "."
}

local view = { who = null, note = "" }
local function look(f) {
    local c = null
    try { c = ::ui.cardManager().selectedCharacter } catch (e) { missed(e) }
    if (!isLord(c) || c.faction.id != f.id) return
    if (view.who == null || !view.who.valid || view.who.index != c.record.index) view.note = ""
    view.who = c.record
}
local function draw(a) {
    local k = K(), f = me()
    if (f == null) return
    look(f)
    local who = view.who
    if (who == null || !who.valid || !who.isAlive || who.faction.id != f.id) {
        k.label("Select one of your generals on the map, then open this screen.", a.x, a.y, a.w, 30, 16, k.C.muted, -1)
        return
    }
    local mine = titlesOf(who), all = list(f, who), rows = []
    foreach (v in all.vacant) rows.append({ a = v.a, by = null, text = "Nobody holds it" })
    foreach (h in all.held) rows.append({ a = h.a, by = h.by, text = "Held by " + h.by.displayName })
    k.label(who.displayName, a.x, a.y, a.w, 30, 20, k.C.gold, -1, true)
    k.label(mine.len() == 0 ? "He holds no title." : "He holds " + ", ".join(mine.map(@(m) m.displayName)) + ".", a.x, a.y + 32, a.w, 24, 15, k.C.muted, -1)
    if (view.note != "") k.label(view.note, a.x, a.y + 56, a.w, 24, 15, k.C.good, -1)
    local top = a.y + 88, h = a.h - 88, rowH = 60
    if (rows.len() == 0) { k.label("There are no other titles in your realm.", a.x, top, a.w, 26, 15, k.C.muted, -1); return }
    local first = k.scrolled("titles_menu", a.x, top, a.w, h, rows.len(), rowH)
    for (local i = first; i < rows.len() && (i - first + 1) * rowH <= h; i++) {
        local r = rows[i], y = top + (i - first) * rowH
        k.card(a.x, y, a.w - 34, rowH - 5)
        k.hover(a.x, y, a.w - 200, rowH - 5, r.a.effectsDescription)
        local img = r.a.imagePath, at = img == null ? null : img.indexof("data/ui")      // it may start with the mod's folder
        if (at != null) ::dlvaUI.image(img.slice(at), a.x + 6, y + 4, 46, 46)
        k.text(r.a.displayName, a.x + 62, y + 8, 16)
        k.text(r.text, a.x + 62, y + 30, 14, r.by == null ? k.C.good : k.C.muted)
        if (k.button("Give to him", a.x + a.w - 176, y + 10, 132, 34, true, null, false, "title" + i))
            k.pending.append(function() { if (who.valid && r.a.valid && (r.by == null || r.by.valid)) view.note = give(r.a, r.by, who) })
    }
}
local function open() { K().toggle("titles_menu"); return "ok" }
try {
    K().register({ id = "titles_menu", name = "Titles", title = "Titles", subtitle = "Give your generals their titles", order = 9, icon = "tab_realm",
        tip = "Titles: move titles between your generals", draw = draw })
    if ("dlvaMarks" in getroottable()) ::dlvaMarks.key("titles_menu", CONFIG.KEY, @() open())
} catch (e) { log("panel kit unavailable: " + e) }
::dlva_titles_menu <- open
log("loaded")
