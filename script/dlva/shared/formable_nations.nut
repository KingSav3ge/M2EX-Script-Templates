// ============================================================================
// formable_nations.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Formable nations as scripted unions (M2EX cannot create factions): when a faction holds every
// required region group, it is renamed in place (re-applied every load), juniors hand over their last
// towns, treasury grant, event counter formed_<id>.
//
// SETTINGS
//   FORMABLES rows (id, name, formers, after, groups of regions, absorb list, absorbMax, money).
//   tools/build_from_table.py can build the table for you.
//
// NEEDS
//   ::dlvaGame (dlva/game_core.nut)
//   ::dlvaFormVolatile, ::persistent.dlvaForm
//
// Formable nations - scripted unions, since Medieval II cannot create a
// new faction mid-campaign
// The tables below were generated from a hand-edited table; here you edit them directly.
//
// At the start of each faction's turn, every formable it may form is checked:
// when it holds every region of every required group, it forms the nation:
//   - it keeps its faction id (family, traits, victory goals, vassals all stay)
//     and is renamed on the map; the rename is re-applied on every load;
//   - the listed junior crowns hand over their last settlements (only when
//     they are down to "absorbMax" or fewer; their royal family stays theirs);
//   - the treasury gets the formation grant;
//   - event counter formed_<id> is set to 1 (world-wide) for campaign scripts;
//   - the player gets a popup; everyone gets a news line in the log.
// Each formable forms once per campaign.
//
// Console: sq ::dlva_form_status()            progress of the player's faction
//          sq ::dlva_form_force("spain_united", "spain")
//          sq ::dlva_form_probe()             API check, logged
// Other modules show formed names through ::dlva_form_name(factionId).
// Log lines start with "[FORM]". Save state: ::persistent.dlvaForm.
// ============================================================================
require("dlva.game_core")

// Turn counts in this file are written for 4 turns a year; T4(n) gives the same span of years at
// your campaign's own rate (from the descr_strat timescale; 2 when it cannot be read).
let { alive, asText, catcher, factionByName, fname, give, isPlayer, logger, playerFaction, quartersInTurns, rename, setCounter, turnNow } = require("dlva.lib")
local P = "[FORM] "
local log = logger(P)
local missed = catcher(P)
local CFG = { eventPicture = "points", minTurn = quartersInTurns(4) }   // nothing forms in the first year (start-map ownership never counts)

// ---------------------------------------------------------------- data
// Row: id, name (the realm's new name), short, formers (factions that may form it; "@id" = whoever formed that row; "*" = anyone),
// after (a row that must be formed first, or ""), groups (every region in every group must be held), absorb (factions whose
// last towns join, if they hold absorbMax or fewer), money (grant), desc (the notice).
local FORMABLES = [
    { id = "spain_united", name = "Kingdom of Spain", short = "Spain", formers = ["spain"], after = "",
      groups = [{ label = "Leon and Castile", regions = ["Leon_Province", "Toledo_Province"] },
                { label = "Aragon", regions = ["Zaragoza_Province", "Valencia_Province"] },
                { label = "Andalusia", regions = ["Cordoba_Province", "Granada_Province"] }],
      absorb = [], absorbMax = 0, money = 5000,
      desc = "From the Ebro to Granada the Christian crowns answer to one monarch: the Kingdom of Spain is born." },
    { id = "iberian_union", name = "Iberian Union", short = "Iberia", formers = ["spain", "portugal", "@spain_united"], after = "",
      groups = [{ label = "Spain", regions = ["Leon_Province", "Toledo_Province"] },
                { label = "Portugal", regions = ["Lisbon_Province", "Pamplona_Province"] }],
      absorb = ["spain", "portugal"], absorbMax = 4, money = 8000,
      desc = "The crowns of Spain and Portugal rest on one head, and the whole peninsula has one king." },
    { id = "great_britain", name = "Kingdom of Great Britain", short = "Britain", formers = ["england", "scotland"], after = "",
      groups = [{ label = "England", regions = ["London_Province", "Nottingham_Province", "York_Province"] },
                { label = "Wales", regions = ["Caernarvon_Province"] },
                { label = "Scotland", regions = ["Edinburgh_Province", "Inverness_Province"] }],
      absorb = ["england", "scotland"], absorbMax = 3, money = 8000,
      desc = "England, Wales and Scotland are joined under one crown, centuries before anyone thought it possible." },
    // Add your own rows in the same shape.
]

// ---------------------------------------------------------------- state
local function store() {
    try {
        if (!("dlvaForm" in ::persistent)) ::persistent.dlvaForm <- {}
        local s = ::persistent.dlvaForm
        if (!("formed" in s)) s.formed <- {}     // formable id -> faction id
        if (!("names" in s)) s.names <- {}       // faction id -> display name
        return s
    } catch (e) { log("persistent unavailable: " + e) }
    if (!("dlvaFormVolatile" in getroottable())) ::dlvaFormVolatile <- { formed = {}, names = {} }
    return ::dlvaFormVolatile
}
local BYID = {}
foreach (f in FORMABLES) BYID[f.id] <- f

// ---------------------------------------------------------------- game access
local function baseName(fn) {
    try { local t = ::game.stratText(fn.toupper()); if (t != null && t != "") return t } catch (e) { missed(e) }
    return fn
}
function dlva_form_name(fn) { local n = store().names; return (fn in n) ? n[fn] : null }
local function shownName(fn) { local x = dlva_form_name(fn); return x != null ? x : baseName(fn) }
local function console(verb, rest) {
    // The console answers with text, never true or false: log it. Callers confirm the result in the game state.
    try { local m = ::game.runConsoleCommand(verb, rest); if (m != null && m != "") log(verb + " " + rest + ": " + m); return true } catch (e) { missed(e) }
    try { return ::game.runScriptCommand("console_command", verb + " " + rest) != false } catch (e) { missed(e) }
    return false
}

// region name -> owner id, and settlements per faction
local MAP = { owner = {}, setts = {} }
local function scanMap() {
    local owner = {}, setts = {}
    try {
        local n = ::stratMap.regionCount()
        for (local i = 0; i < n; i++) {
            local r = ::stratMap.region(i)
            if (r == null) continue
            local nm = null; try { nm = r.name } catch (e) { missed(e) }
            if (nm == null) continue
            local s = null; try { s = r.settlement } catch (e) { missed(e) }
            if (s == null) try { s = r.settlementAt(0) } catch (e) { missed(e) }
            local o = null; if (s != null) try { o = fname(s.owner) } catch (e) { missed(e) }
            owner[nm] <- o
            if (o != null && s != null) { if (!(o in setts)) setts[o] <- []; setts[o].append(s) }
        }
    } catch (e) { log("region scan failed: " + e) }
    MAP.owner = owner; MAP.setts = setts
}

// rename: M2EX factionStruct name setter, else the rename_faction script/console command ("quoted" = literal text)
local API = { probed = false }

// ---------------------------------------------------------------- rules
local function formerOk(fo, fn) {
    foreach (x in fo.formers) {
        if (x.len() > 0 && x[0] == '@') { local id = x.slice(1); if ((id in store().formed) && store().formed[id] == fn) return true }
        else if (x == "*" || x == fn) return true
    }
    return false
}
local function missing(fo, fn) {
    local out = []
    foreach (g in fo.groups) {
        local miss = []
        foreach (r in g.regions) if (!(r in MAP.owner) || MAP.owner[r] != fn) miss.append(r)
        if (miss.len() > 0) out.append([g.label, miss, g.regions.len()])
    }
    return out
}
local function eligible(fo, fn) {
    if (fo.id in store().formed) return false
    if (!formerOk(fo, fn)) return false
    if (fo.after != "" && (!(fo.after in store().formed) || store().formed[fo.after] != fn)) return false
    return true
}
local function form(f, fo, why) {
    local fn = fname(f)
    local before = shownName(fn)
    store().formed[fo.id] <- fn
    store().names[fn] <- fo.name
    rename(f, fo.name)
    local taken = 0
    foreach (jn in fo.absorb) {
        if (jn == fn) continue
        local ss = (jn in MAP.setts) ? MAP.setts[jn] : []
        if (ss.len() == 0 || ss.len() > fo.absorbMax) continue
        foreach (s in ss) if (give(s, f)) taken++
    }
    if (fo.money > 0) try { f.money = f.money + fo.money } catch (e) { log("grant: " + e); console("add_money", fn + " " + fo.money) }
    setCounter("formed_" + fo.id, 1)
    local line = before + " forms the " + fo.name + (taken > 0 ? (" and takes in " + taken + " settlements") : "") + " (" + why + ")."
    log(line)
    try { if ("dlva_news" in getroottable()) ::dlva_news(line) } catch (e) { missed(e) }
    if (isPlayer(f)) {
        local body = fo.desc + (taken > 0 ? ("\n\n" + taken + " settlements of the old crowns now answer to you.") : "") +
                     (fo.money > 0 ? ("\n\nThe treasury receives " + fo.money + " florins.") : "")
        try { if ("showHistoricEvent" in ::game) ::game.showHistoricEvent(CFG.eventPicture, fo.name, body) } catch (e) { log("popup failed: " + e) }
    }
    scanMap()
}
local function check(f) {
    if (f == null || !alive(f) || turnNow() < CFG.minTurn) return
    local fn = fname(f)
    if (fn == null || fn == "slave") return
    foreach (fo in FORMABLES) {
        if (!eligible(fo, fn)) continue
        if (missing(fo, fn).len() == 0) form(f, fo, "conquest")
    }
}
local function reapply() {
    foreach (fn, nm in store().names) { local f = factionByName(fn); if (f != null) rename(f, nm) }
}
local function onLoad() {
    try { scanMap(); reapply(); API.probed = true; log("loaded: " + FORMABLES.len() + " formables, " + store().formed.len() + " formed") } catch (e) { log("load: " + e) }
}
::events.on("campaignMapLoaded", @(...) onLoad())
::events.on("FactionTurnStart", function(e) {
    local f = null; try { f = e.faction } catch (x) { missed(x) }
    if (!API.probed) onLoad()
    try { scanMap(); check(f) } catch (x) { log("check: " + x) }
})

// ---------------------------------------------------------------- console
function dlva_form_status() {
    scanMap()
    local me = playerFaction(); local fn = fname(me)
    local lines = []
    foreach (fo in FORMABLES) {
        if (fo.id in store().formed) { lines.append(fo.name + ": formed by " + shownName(store().formed[fo.id])); continue }
        if (fn == null || !formerOk(fo, fn)) { lines.append(fo.name + ": not for you"); continue }
        if (fo.after != "" && !((fo.after in store().formed) && store().formed[fo.after] == fn)) { lines.append(fo.name + ": first form " + BYID[fo.after].name); continue }
        local m = missing(fo, fn)
        local parts = []
        foreach (g in m) parts.append(g[0] + " " + (g[2] - g[1].len()) + "/" + g[2])
        local j = ""; foreach (i, x in parts) j += (i > 0 ? ", " : "") + x
        lines.append(fo.name + ": " + (m.len() == 0 ? "ready" : ("still need " + j)))
    }
    local out = ""; foreach (l in lines) { log(l); out += l + "\n" }
    return out
}
function dlva_form_force(id, fn) {
    scanMap()
    if (!(id in BYID)) return "no such formable"
    local f = factionByName(fn); if (f == null) return "no such faction"
    form(f, BYID[id], "console"); return "formed"
}
function dlva_form_probe() { local me = playerFaction(); log("player " + asText(fname(me)) + "; formed " + store().formed.len()); return "see [FORM] lines" }

// A plain function is local to this file: put these on the root table for the console and other scripts.
::dlva_form_name <- dlva_form_name
::dlva_form_status <- dlva_form_status
::dlva_form_force <- dlva_form_force
::dlva_form_probe <- dlva_form_probe
