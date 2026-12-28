// ============================================================================
// rex/resource_generation.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// New trade resources turn up during a campaign. Every few turns there is a chance of a find: the script picks a
// kind from DEPOSITS, a region that has none of it, and a tile there with the right ground. The owner is told if
// it is the player. It can also scatter some at once when it first runs. Finds are kept in the save.
//
// SETTINGS
//   On or off: "resource_generation" in dlva/scripts.nut.
//   MOD, CONFIG and DEPOSITS below.
//
// NEEDS
//   resource_placement.nut, which puts the resource on the map
//   ::persistent.dlvaResourceFinds
//
// CONSOLE
//   sq ::dlva_resource_generate(3)     make three finds now
//   sq ::dlva_resource_finds()         how many so far, and when the next chance is; the list goes to the log
//   Log: "[FINDS]".
// ============================================================================
// ======================================================================== MODDER DATA
local MOD = null                // your mod folder name; null runs under any mod
local CONFIG = {
    START = 0,                  // finds made at once when the script first runs in a campaign
    EVERY = 8,                  // turns between chances
    CHANCE = 50,                // percent, each time
    COUNT = 1,                  // finds each time
    MAX_FINDS = 40,             // in one campaign, not counting START
    MAX_PER_REGION = 4,         // a region with this many resources, found or not, gets no more; slaves don't count
    SPACING = 3,                // tiles from any other resource but slaves
    TOWN_DISTANCE = 2,          // tiles from the region's town
    REGIONS = null,             // null for all, or ["Latium", ...]
    PLAYER = true,              // finds in the player's regions
    AI = true,                  // in the computer's
    REBELS = true,              // in rebel regions
    TELL = true,                // a message when the find is in the player's land; none for START
    PICTURE = "POINTS",         // its event picture
}
// resource: a type from descr_sm_resources.txt. weight: how often, against the others.
// Optional:
//   ground   where it may lie, from Enum.StrategyGroundType: lowFertility, mediumFertility, highFertility,
//            wilderness, hills, woodland, swamp. Any of them when left out. Mountains and dense forest never work.
//   coast    true: only on land beside the sea
//   regions  only in these regions
//   from, to the years it may be found in
//   icon     the end of its icon's name (resource_<icon>.tga) when that is not the type; only builds before
//            24 December 2026 need it
local DEPOSITS = [
    { resource = "gold", weight = 1, ground = ["hills"] },
    { resource = "silver", weight = 2, ground = ["hills"] },
    { resource = "iron", weight = 4, ground = ["hills", "wilderness"] },
    { resource = "copper", weight = 3, ground = ["hills", "wilderness"] },
    { resource = "lead", weight = 2, ground = ["hills", "wilderness"] },
    { resource = "tin", weight = 1, ground = ["hills", "wilderness"] },
    { resource = "marble", weight = 2, ground = ["hills"] },
    { resource = "timber", weight = 4, ground = ["woodland"] },
    { resource = "furs", weight = 1, ground = ["woodland"] },
    { resource = "wild_animals", weight = 1, ground = ["woodland", "wilderness"] },
    { resource = "hides", weight = 2, ground = ["lowFertility", "wilderness"] },
    { resource = "grain", weight = 4, ground = ["mediumFertility", "highFertility"] },
    { resource = "olive_oil", weight = 3, ground = ["lowFertility", "mediumFertility"] },
    { resource = "wine", weight = 3, ground = ["mediumFertility", "highFertility"] },
    { resource = "pottery", weight = 3, ground = ["lowFertility", "mediumFertility"] },
    { resource = "purple_dye", weight = 1, coast = true },
]
// ==================================================================== END MODDER DATA

let { rand } = require("math")
local function log(m) { println("[FINDS] " + m) }
local function far(x1, y1, x2, y2) {
    local dx = x1 > x2 ? x1 - x2 : x2 - x1, dy = y1 > y2 ? y1 - y2 : y2 - y1
    return dx > dy ? dx : dy
}
// next: the turn of the next chance. made: one text for each find.
local function store() {
    if (!("dlvaResourceFinds" in ::persistent)) ::persistent.dlvaResourceFinds <- { next = -1, made = [] }
    return ::persistent.dlvaResourceFinds
}
local function isPlayer(f) { return f.isPlayerControlled == true || f.isPlayerControlled == 1 }
// Whether a resource is of a deposit's type. Builds before 24 December 2026 don't give the type's name, only the icon.
local function isKind(m, d) {
    local name = m?.typeName
    if (name != null) return name == d.resource
    local icon = m.image == null ? "" : m.image.tolower()
    return icon.indexof("resource_" + (d?.icon ?? d.resource) + ".") != null
}
// Every region of Rome has a slaves resource, out of sight until a town is enslaved there. It is not one of the goods.
local SLAVES = { resource = "slaves" }
local function goodsOf(r) {
    local out = []
    for (local i = 0; i < r.resourceCount; i++) {
        local m = r.resource(i)
        if (m?.isShown != false && !isKind(m, SLAVES)) out.append(m)
    }
    return out
}
local function welcome(r, goods) {
    local s = r.settlement, f = s == null ? null : s.owner
    if (f == null || goods.len() >= CONFIG.MAX_PER_REGION) return false
    if (CONFIG.REGIONS != null && CONFIG.REGIONS.indexof(r.name) == null) return false
    return f.name == "slave" ? CONFIG.REBELS : isPlayer(f) ? CONFIG.PLAYER : CONFIG.AI
}
local function hasKind(r, d) {
    for (local i = 0; i < r.resourceCount; i++) if (isKind(r.resource(i), d)) return true
    return false
}
// Takes one entry out of a list at random.
local function draw(list) { return list.remove(rand() % list.len()) }
local function drawDeposit(list) {
    local sum = 0
    foreach (d in list) sum += d.weight
    if (sum <= 0) return null
    local roll = rand() % sum
    foreach (i, d in list) { roll -= d.weight; if (roll < 0) return list.remove(i) }
    return null
}
// Ground types no resource can stand on in every build.
local NEVER = ["lowMountains", "highMountains", "denseForest", "impassableLand"].map(@(n) ::Enum.StrategyGroundType[n])
local function groundsOf(d) {
    if (d?.ground == null) return null
    local out = []
    foreach (n in d.ground) if (n in ::Enum.StrategyGroundType) out.append(::Enum.StrategyGroundType[n]); else log("no ground called " + n)
    return out
}
// A tile of the region that suits the deposit, as [x, y], or null. taken: the goods on the map, as [x, y].
// A tile with slaves on it is refused by resource_placement.nut.
local function site(r, d, grounds, taken) {
    local spots = []
    for (local i = 0, n = r.tileCount; i < n; i++) {
        local t = r.tileAt(i)
        if (t == null || !t.isLand || NEVER.indexof(t.groundType) != null) continue
        if (grounds != null && grounds.indexof(t.groundType) == null) continue
        if (d?.coast == true && !t.isLandCoast) continue
        if (far(t.x, t.y, r.settlementX, r.settlementY) < CONFIG.TOWN_DISTANCE) continue
        spots.append([t.x, t.y])
    }
    while (spots.len() > 0) {
        local p = draw(spots), near = false
        foreach (q in taken) if (far(p[0], p[1], q[0], q[1]) < CONFIG.SPACING) { near = true; break }
        if (!near && ::dlvaResources.why(p[0], p[1]) == null) return p
    }
    return null
}
local function tell(r, m) {
    local f = r.settlement.owner
    if (!CONFIG.TELL || !isPlayer(f)) return
    ::Campaign.current().raiseEvent(CONFIG.PICTURE, "A new resource: " + m.displayName,
        "Our people have found a new source of trade in the lands of " + r.settlement.displayName + ": " + m.displayName + ".",
        false, m.x, m.y, [f.id])
}
// One find. Answers whether there was one.
local function find(turn, atStart) {
    local open = [], taken = [], year = ::Campaign.current().year
    for (local i = 0, n = ::stratMap.regionCount(); i < n; i++) {
        local r = ::stratMap.region(i)
        if (r == null) continue
        local goods = goodsOf(r)
        foreach (m in goods) taken.append([m.x, m.y])
        if (welcome(r, goods)) open.append(r)
    }
    local kinds = DEPOSITS.filter(@(d) year >= (d?.from ?? year) && year <= (d?.to ?? year))
    while (kinds.len() > 0) {
        local d = drawDeposit(kinds)
        if (d == null) return false
        local grounds = groundsOf(d)
        local lands = open.filter(@(r) (d?.regions == null || d.regions.indexof(r.name) != null) && !hasKind(r, d))
        for (local tries = 0; tries < 10 && lands.len() > 0; tries++) {
            local r = draw(lands), p = site(r, d, grounds, taken)
            if (p == null) continue
            local no = ::dlvaResources.place(d.resource, p[0], p[1])
            if (no != null) { log(d.resource + " at " + p[0] + "," + p[1] + ": " + no); continue }
            store().made.append(d.resource + " at " + p[0] + "," + p[1] + " in " + r.name + ", turn " + turn)
            if (!atStart) tell(r, ::stratMap.tile(p[0], p[1]).resource)
            return true
        }
    }
    return false
}
local function full() { local s = store(); return s.made.len() - (s?.start ?? 0) >= CONFIG.MAX_FINDS }
local function generate(count, turn, atStart = false) {
    if (!("dlvaResources" in getroottable())) { log("resource_placement.nut is missing: nothing can be placed"); return 0 }
    local n = 0
    while (n < count && (atStart || !full()) && find(turn, atStart)) n++
    log("turn " + turn + ": " + n + " of " + count + " found")
    return n
}
local function run(turn) {
    local s = store()
    if (s.next < 0) {
        s.next = turn + CONFIG.EVERY
        if (CONFIG.START > 0) s.start <- generate(CONFIG.START, turn, true)
    }
    else if (turn >= s.next) {
        s.next = turn + CONFIG.EVERY
        if (rand() % 100 < CONFIG.CHANCE && !full()) generate(CONFIG.COUNT, turn)
    }
}
// A tick starts the work: a moment after the map opens, then once each turn. It waits a little longer than
// resource_placement.nut, so the placed ones are there first.
local WAIT = { ticks = 0, turn = -1 }
::events.on("campaignTick", function(...) {
    if (WAIT.ticks < 40) { WAIT.ticks++; return }
    local c = ::Campaign.current()
    if (c == null || c.turnNumber == WAIT.turn) return
    WAIT.turn = c.turnNumber
    if (MOD == null || ::game.modName() == MOD) run(WAIT.turn)
})
::events.on("campaignMapLoaded", function(...) { WAIT.ticks = 0; WAIT.turn = -1 })

::dlva_resource_generate <- @(count = 1) generate(count, ::Campaign.current().turnNumber) + " found"
::dlva_resource_finds <- function() {
    local s = store()
    foreach (m in s.made) log(m)
    return s.made.len() + " finds, next chance on turn " + s.next
}
log("loaded")
