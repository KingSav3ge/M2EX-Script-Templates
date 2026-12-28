// ============================================================================
// world/world.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// A small stand-in for the game: the base Medieval II campaign's factions, towns and first characters, with the members
// your api.d.nut lists. Reading, calling or writing a member the game does not have throws, as in the game, and is
// counted. Every change a script makes is written to the trace.
//
// It is not the game. Numbers are made up, battles and the interface are not there, and a member that this file does not
// give a value answers 0, "", false or null. A clean run says the script loads, uses real names and survives many turns.
// ============================================================================
let R = getroottable(), PORT = R.PORT, M2 = PORT == "medieval2"
let API = require("tables.api"), V = require("world.vanilla")
let { srand, rand } = require("math")
srand(7)
let miss = {}, trace = [], H = {}, st = { turn = 0, on = false, ev = {} , log = {}}
R.MISS <- miss; R.TRACE <- trace
// Members that came with a later engine than some builds still in use. Without one, m?.name answers null, as in the game.
let NEWER = { ["MapResource.typeName"] = 1, ["MapResource.isShown"] = 1 }
let note = function(k) { miss[k] <- (miss?[k] ?? 0) + 1 }
let show = function(v) {
    let t = typeof v
    if (t == "instance") return (v?.d.tag ?? "obj")
    if (t == "float") return (v * 1000).tointeger().tostring() + "m"
    if (t == "array") return "[" + ",".join(v.map(@(x) typeof x == "instance" ? "obj" : x.tostring())) + "]"
    return t == "function" || t == "table" ? t : (v == null ? "null" : v.tostring())
}
let tr = function(s) { if (st.on) trace.append(st.turn + " " + s) }
let def = function(t) {
    if (t == "integer") return 0
    if (t == "float") return 0.0
    if (t == "bool") return false
    if (t == "string") return ""
    if (t == "array") return []
    if (t == "table") return {}
    return null
}
let READS = @(n) n.slice(0, 2) == "is" || n.slice(0, 3) == "has" || n.slice(0, 3) == "can" || n.slice(0, 3) == "get" || n.slice(0, 4) == "find"
class Obj {
    c = null; d = null; who = -1          // who: whose side of a relation between two realms this is
    constructor(c, d, who = -1) { this.c = c; this.d = d; this.who = who; if (!("tag" in d)) d.tag <- c }
    function _get(k) {
        let a = API?[this.c]
        if (k == "isProtectorate") return this.d.vassal == this.who       // two realms share a record, and one can be the vassal
        if (a != null && !(k in a.p) && (this.c + "." + k) in NEWER) throw null
        if (k in this.d) {
            if (a != null && !(k in a.p) && !(k in a.f)) { note("NOT IN API " + this.c + "." + k); throw "the index '" + k + "' does not exist" }
            if (a != null && k in a.p && a.p[k][2] && !M2) return def(a.p[k][0])
            return this.d[k]
        }
        if (a != null && k in a.p) return k == "valid" ? true : def(a.p[k][0])
        if (a != null && k in a.f) {
            let c = this.c, tag = this.d.tag, r = a.f[k][0]
            return function(...) { if (!READS(k)) tr(tag + "." + k + "(" + ", ".join(vargv.map(show)) + ")"); return def(r) }
        }
        note("NOT IN API " + this.c + "." + k)
        throw "the index '" + k + "' does not exist"
    }
    function _set(k, v) {
        let a = API?[this.c]
        if (a == null || !(k in a.p)) { note("WRITE NOT IN API " + this.c + "." + k); throw "the index '" + k + "' does not exist" }
        if (!a.p[k][1]) { note("WRITE READ-ONLY " + this.c + "." + k); throw k + " is read only" }
        if (a.p[k][2] && !M2) { note("WRITE M2 ONLY " + this.c + "." + k); throw k + " is Medieval II only" }
        if (v == null && a.p[k][0] in { integer = 1, float = 1, bool = 1, string = 1 }) { note("WRITE NULL " + this.c + "." + k); throw "null" }
        this.d[k] <- v
        tr(this.d.tag + "." + k + " = " + show(v))
    }
}
// ------------------------------------------------------------ the world
let FN = V.F, facs = [], towns = [], regs = [], by = {}, byTown = {}, rel = {}, stance = {}
let CATS = { infantry = "infantry", cavalry = "cavalry", siege = "siege", ship = "ship", handler = "handler", non_combatant = "nonCombatant" }, CLS = { heavy = 0, light = 1, missile = 2, spearmen = 3, skirmish = 4, gunpowder = 5 }
foreach (x in ["normans", "saxons"]) if (FN.indexof(x) == null) FN.insert(FN.len() - 1, x)
let UD = require("world.units")
let OWNED = {}
let UT = UD.map(@(u, i) Obj("UnitType", { tag = "ut:" + u.n, name = u.n, index = i, displayName = u.n, dictionary = u.n.replace(" ", "_"), recruitCost = 100 + (i * 37) % 700, recruitTurns = 1, upkeepCost = 80, unitClass = CLS?[u.k] ?? 0,
    hasAttribute = function(a) { return a == "general_unit" && u.g }, attackLevel = 5 + i % 9, category = R.Enum.UnitCategory?[CATS?[u.c] ?? "infantry"] ?? 0, soldierCount = 60,
    hasOwnership = function(id) { let k = i + ":" + id; return k in OWNED ? OWNED[k] : u.o.indexof("all") != null || u.o.indexof(FN?[id] ?? "") != null },
    setOwnership = function(id, on) { if (typeof id != "integer") throw "integer expected"; tr("ut:" + u.n + ".setOwnership(" + id + ", " + on + ")"); OWNED[i + ":" + id] <- on } }))
let RECRUIT = {}
let pickFor = function(owner, castle, k) {
    let key = owner + (castle ? ":c" : ":t")
    if (!(key in RECRUIT)) { RECRUIT[key] <- []; foreach (i, u in UD) if (u.rec && u.castle == castle && u.o.indexof(owner) != null) RECRUIT[key].append(i) }
    let l = RECRUIT[key]; return l.len() > 0 ? l[k % l.len()] : 0
}
let REL = ["catholic", "orthodox", "islam", "pagan", "heretic"], CUL = ["northern_european", "southern_european", "eastern_european", "middle_eastern", "greek", "mesoamerican"]
let FAITH = { byzantium = 1, russia = 1, moors = 2, turks = 2, egypt = 2, aztecs = 3, mongols = 3, timurids = 2, slave = 0 }
let mkUnit = @(i, army) Obj("Unit", { tag = "unit", type = UT[pickFor(army.d.faction.d.name, false, i)], army, experience = i % 4, soldierCount = 50, soldierCountMax = 60 })
let mkArmy = function(f, x, y, n, leader, town) {
    let us = [], a = Obj("Army", { tag = "army:" + f.d.name + ":" + x + "," + y, faction = f, leader, x, y, tileX = x, tileY = y, settlement = town, isNavy = false })
    a.d.unitCount <- n
    for (local i = 0; i < n; i++) us.append(mkUnit(i, a))
    a.d.unit <- @(i) i >= 0 && i < us.len() ? us[i] : null
    let add = function(t, ...) { tr(a.d.tag + ".add " + show(t)); if (us.len() >= 20) return null; let u = mkUnit(0, a); us.append(u); a.d.unitCount = us.len(); return u }
    a.d.createUnitOfType <- add; a.d.createUnit <- add
    a.d.totalStrength <- n * 100
    f.d.armies.append(a); f.d.armyCount = f.d.armies.len()
    return a
}
let mkChar = function(f, e, i) {
    let full = e.n.indexof(" ") == null ? e.n + " " + f.d.name : e.n, gen = e.t == "named character" || e.t == "general"
    let traits = {}, anc = {}
    let r = Obj("CharacterRecord", { tag = "rec:" + full, faction = f, fullName = full, shortName = e.n.split(" ")[0], lastName = e.n.split(" ").len() > 1 ? e.n.split(" ")[1] : "", displayName = full, name = e.n, label = "", age = 25 + (i * 7) % 40, isAlive = true,
        isMale = e.t != "princess", isFamilyMember = e.t == "named character", command = i % 6, authority = i % 5, chivalry = i % 4, dread = 0, piety = i % 7, management = i % 5, influence = i % 6, loyalty = 3 + i % 5,
        status = i == 0 ? 1 : (i == 1 ? 2 : 0), isLeader = @() i == 0, isHeir = @() i == 1, isOffMap = @() false,
        traitLevel = @(t) traits?[t] ?? 0, addTrait = function(t, n = 1) { tr("rec:" + full + ".addTrait " + t + " " + n); traits[t] <- n; return true },
        hasAncillary = @(t) t in anc, addAncillary = function(t) { tr("rec:" + full + ".addAncillary " + t); anc[t] <- 1; return true } })
    let c = Obj("Character", { tag = "chr:" + full, record = r, faction = f, x = e.x, y = e.y, typeName = e.t, type = gen ? R.Enum.CharacterType?.namedCharacter ?? 7 : 1, movePoints = 100.0 , isGeneral = @() gen, isDead = false })
    r.d.character <- c
    if (e.a) { let a = mkArmy(f, e.x, e.y, 6 + i, c, null); c.d.army <- a }
    f.d.chars.append(c); f.d.recs.append(r)
    f.d.characterCount = f.d.chars.len(); f.d.characterRecordCount = f.d.recs.len()
    if (i == 0) f.d.leader <- r
    if (i == 1) f.d.heir <- r
    return c
}
foreach (i, n in FN) {
    let id = i, name = n, f = Obj("Faction", { tag = "fac:" + n, id, index = i, name, displayName = n.slice(0, 1).toupper() + n.slice(1), status = 0, money = 5000 + 700 * i, religionId = FAITH?[n] ?? 0,
        cultureId = i % 6, isPlayerControlled = i == 0 ? 1 : 0, kingsPurse = 1500, aiLabel = "default", armies = [], chars = [], recs = [], towns = [],
        armyCount = 0, characterCount = 0, characterRecordCount = 0, settlementCount = 0, regionsCaptured = 0, regionsLost = 0, isHorde = false, isExcommunicated = i == 4 })
    let d = f.d
    d.army <- @(k) d.armies?[k]; d.character <- @(k) d.chars?[k]; d.characterRecord <- @(k) d.recs?[k]; d.settlement <- @(k) d.towns?[k]
    d.standingTowards <- @(o) rel?[id + ":" + o.d.id] ?? ((id * 3 + o.d.id * 5) % 9 - 4) / 10.0
    d.setStandingTowards <- function(o, v) { tr("fac:" + n + ".standing " + o.d.name + " " + show(v)); rel[id + ":" + o.d.id] <- v; return true }
    d.isNeighbourFaction <- function(o) { foreach (t in d.towns) foreach (k in t.d.nb) if (towns?[k].d.owner == o) return true; return false }
    d.findCharacterByLabel <- function(l) { foreach (r in d.recs) if (r.d.label == l) return r; return null }
    d.spawnArmy <- function(nm, last, ct, lab, por, x, y, ...) { tr("fac:" + n + ".spawnArmy " + nm + " " + x + "," + y); f.d.status = 0; let c = mkChar(f, { n = nm == "" || nm == null ? "Captain " + d.recs.len() : nm, t = "general", x, y, a = true }, d.recs.len() + 2); return c.d.army }
    d.createCharacter <- function(ty, age, nm, last, ...) { tr("fac:" + n + ".createCharacter " + ty + " " + nm); return mkChar(f, { n = nm + "", t = "general", x = 1, y = 1, a = false }, d.recs.len() + 2) }
    d.record <- Obj("FactionRecord", { tag = "frec:" + n, canHorde = n == "mongols", name = n, religionId = f.d.religionId })
    facs.append(f); by[n] <- f
}
let give = function(t, f) {
    let o = t.d.owner
    if (o != null) { o.d.towns.remove(o.d.towns.indexof(t)); o.d.settlementCount = o.d.towns.len(); o.d.regionsLost++; f.d.regionsCaptured++ }
    t.d.owner = f; t.d.region.d.faction <- f; f.d.towns.append(t); f.d.settlementCount = f.d.towns.len()
    if (f.d.towns.len() == 1) f.d.capital <- t
    if (o != null && o.d.capital == t) o.d.capital = o.d.towns?[0]
}
foreach (i, w in V.R) {
    let share = REL.map(@(_, k) 0.05), blds = {}, idx = i, r = Obj("Region", { tag = "reg:" + w.name, id = i, index = i, name = w.name, displayName = w.name, settlementName = w.town, settlementX = w.x, settlementY = w.y,
        neighbourCount = w.nb.len(), settlementCount = 1, tradeValue = 10 + i % 7, hasHiddenResource = @(_) false })
    share[FAITH?[w.o] ?? (i % 4)] = 0.8
    let t = Obj("Settlement", { tag = "town:" + w.town, name = w.town, displayName = w.town, regionId = i, region = r, tileX = w.x, tileY = w.y, x = w.x, y = w.y, owner = null, nb = w.nb, isCastle = i % 4 == 1,
        population = 2000 + 300 * (i % 20), level = i % 5, planFactionId = i % 21, turmoil = i % 3, taxLevel = 2, publicOrderLastTurn = 40 + (i * 13) % 100, ownerConversionRate = 1.0, hasPort = w.port,
        religion = @(k) share?[k], setReligion = function(k, v) { tr("town:" + w.town + ".religion " + k + " " + show(v)); share[k] = v; return true },
        hasBuildingLevel = @(n, ...) n in blds, createBuilding = function(n) { tr("town:" + w.town + ".createBuilding " + n); blds[n] <- 1; return true },
        destroyBuilding = function(n, ...) { tr("town:" + w.town + ".destroyBuilding " + n); return true },
        recruitPoolCount = 8, recruitCapabilityCount = 8, recruitPool = @(k) { unitTypeIndex = pickFor(towns[idx].d.owner.d.name, idx % 4 == 1, idx + k), available = 1.5, max = 3.0 }, recruitCapability = @(k) { unitTypeIndex = pickFor(towns[idx].d.owner.d.name, idx % 4 == 1, idx + k), experience = 0 },
        recruitmentOption = @(k) k < 8 ? { unitType = UT[pickFor(towns[idx].d.owner.d.name, idx % 4 == 1, idx + k)], agentType = -1, cost = 200, index = k } : null, stats = @(...) { majorityReligionId = 0, population = 2000, populationGrowth = 1.5, totalIncome = 700, netIncome = 500, publicOrder = 90 } })
    t.d.recruitmentOptions <- @() { count = 8 }
    r.d.settlement <- t; regs.append(r); towns.append(t); byTown[w.town] <- t
    r.d.neighbour <- @(k) k < w.nb.len() ? Obj("NeighbourRegion", { tag = "nb", region = regs[w.nb[k]], regionId = w.nb[k] }) : null
    r.d.settlementAt <- @(_) t
    t.d.changeOwner <- function(f, ...) { tr("town:" + w.town + ".changeOwner " + f.d.name); give(t, f); return true }
    give(t, by?[w.o] ?? by.slave)
    t.d.createGarrisonArmy <- function() { tr("town:" + w.town + ".createGarrisonArmy"); if (t.d?.army == null) t.d.army <- mkArmy(t.d.owner, w.x, w.y, 0, null, t); return t.d.army }
    if (i % 3 != 0) { t.d.army <- mkArmy(t.d.owner, w.x, w.y, 4 + i % 5, null, t); t.d.garrison <- t.d.army }
}
foreach (n, l in V.C) if (n in by) foreach (i, e in l) { let c = mkChar(by[n], e, i); foreach (t in towns) if (t.d.x == e.x && t.d.y == e.y) { c.d.settlement <- t; if (e.t == "named character") t.d.governor <- c } }
foreach (f in facs) f.d.religionId = FAITH?[f.d.name] ?? 0
by.portugal.d.status = 3; foreach (x in ["normans", "saxons", "mongols", "timurids"]) if (by[x].d.towns.len() == 0) by[x].d.status = 3
foreach (t in clone by.portugal.d.towns) give(t, by.slave)
by.portugal.d.chars.clear(); by.portugal.d.characterCount = 0; by.portugal.d.armies.clear(); by.portugal.d.armyCount = 0
let key = @(a, b) a < b ? a + ":" + b : b + ":" + a
let dip = {}
let busy = function(x, y) { foreach (f in facs) foreach (a in f.d.armies) if (a.d.x == x && a.d.y == y) return true; foreach (t in towns) if (t.d.x == x && t.d.y == y) return true; return false }
let camp = Obj("Campaign", { tag = "campaign", isOpen = true, turnNumber = 0, timescale = 0.5, startYear = 1080.0, year = 1080.0, season = 0, playerCount = 1 })
let C = camp.d
C.factionById <- @(id) facs?[id]
C.factionByOrder <- @(i) facs?[i]
C.playerFaction <- @(i) i == 0 ? facs[0] : null
C.factionCount <- facs.len()
C.factionByName <- @(n) by?[n]
C.settlementByName <- @(n) byTown?[n]
C.diplomacyWith <- function(a, b) { let k = key(a, b); if (!(k in dip)) dip[k] <- { tag = "dip:" + k, state = (a + b) % 7 == 0 ? 600 : ((a + b) % 5 == 0 ? 0 : 200), vassal = k == "0:7" ? 7 : -1, turnsAsProtectorate = st.turn }; return Obj("FactionDiplomacy", dip[k], a) }
C.setStance <- function(s, a, b) { tr("setStance " + s + " " + a.d.name + " " + b.d.name); let Q = R.Enum.DiplomaticRelation, d = C.diplomacyWith(a.d.id, b.d.id).d; if (s == Q.war) d.state = 600; else if (s == Q.alliance) d.state = 0; else if (s == Q.peace) { d.state = 200; d.vassal = -1 } else if (s == Q?.suzerain) d.vassal = b.d.id; return true }
C.checkStance <- function(s, a, b) { let Q = R.Enum.DiplomaticRelation, d = C.diplomacyWith(a.d.id, b.d.id).d; return s == Q.war ? d.state == 600 : s == Q.alliance ? d.state == 0 : s == Q?.suzerain ? d.vassal == b.d.id : s == Q.peace ? d.state != 600 : false }
C.setEventCounter <- function(n, v) { if ((st.ev?[n] ?? 0) == v) return true; st.ev[n] <- v; tr("counter " + n + " " + v); return true }
C.raiseEvent <- function(n, title, text, choice, ...) { tr("EVENT " + n + " | " + title + " | " + text.len() + (choice ? " CHOICE" : "")); if (choice) { let k = n + (st.turn % 2 == 0 ? "_accepted" : "_declined"); st.ev[k] <- (st.ev?[k] ?? 0) + 1 } return true }
// the engine's root tables are plain tables: a missing name throws and is counted
let ns = function(n, d) {
    let t = {}, a = API[n]
    foreach (k, v in a.f) { let k1 = k, r = v[0]; t[k] <- d?[k] ?? function(...) { if (!READS(k1)) tr(n.slice(2) + "." + k1 + "(" + ", ".join(vargv.map(show)) + ")"); return def(r) } }
    foreach (k, v in a.p) t[k] <- d?[k] ?? def(v[0])
    foreach (k, v in d) if (k != "tag" && !(k in t)) note("MOCK EXTRA " + n + "." + k)
    return t
}
let G = ns("::game", { tag = "game", faction = @(i) facs?[i], factionCount = @() facs.len(), localFaction = @() facs[0], turnNumber = @() st.turn, eventCounter = @(n) st.ev?[n] ?? 0, modName = @() "YOUR_MOD_FOLDER",
    tileRegionId = @(x, y) R.stratMap.tileRegionId(x, y), isTileFree = @(x, y) x > 0 && y > 0 && x < 294 && y < 188 && !busy(x, y), setEventCounter = @(n, v) C.setEventCounter(n, v), religionName = @(i) REL?[i] ?? "", religionId = @(n) REL.indexof(n) ?? -1, religionCount = @() M2 ? 5 : 0, cultureName = @(i) CUL?[i] ?? "", modPath = @() "" })
foreach (k, v in API) if (k.slice(0, 2) == "::" && k.slice(2).indexof(".") == null && !(k.slice(2) in { Enum = 1, game = 1, events = 1, scripting = 1 })) R[k.slice(2)] <- ns(k, { tag = k.slice(2) })
foreach (k, v in API) if (k.slice(0, 2) == "::" && k.slice(2).indexof(".") != null && k.slice(0, 7) != "::Enum.") { let dot = k.slice(2).indexof("."), a = k.slice(2, 2 + dot), b = k.slice(3 + dot); if (a in R && API?["::" + a] != null) { if (a != "game") R[a][b] <- ns(k, {}) } }
R.game <- G
// Trade resources as the December 7 builds keep them: a new one has no town, a second one on a tile is not refused,
// and the region stays marked with a type after its last one is gone. Rome's slaves are out of sight: the tile answers null.
let RES = M2 ? ["gold", "silver", "fish", "furs", "grain", "timber", "iron", "ivory", "wine", "slaves", "chocolate", "marble", "textiles", "dyes", "tobacco", "silk", "sugar", "sulfur", "tin", "spices", "cotton", "amber", "coal", "wool", "elephants", "camels", "dogs"]
    : ["gold", "silver", "pottery", "furs", "grain", "timber", "iron", "olive_oil", "wine", "slaves", "glass", "marble", "textiles", "purple_dye", "incense", "silk", "wild_animals", "hides", "tin", "copper", "lead", "amber", "elephants", "camels", "pigs", "dogs"]
let placed = []
let listed = @(r) placed.filter(@(m) m.d.regionId == r.d.id)
let recount = function() { foreach (r in regs) r.d.resourceCount = listed(r).len() }
let resources = {
    create_resource = function(w) {
        let x = w[0].tointeger(), y = w[1].tointeger(), id = RES.indexof(w?[2] ?? ""), t = R.stratMap.tile(x, y)
        if (id == null) return "unknown resource name"
        if (t == null || !t.d.isLand || busy(x, y)) return "invalid strat tile position"
        tr("create_resource " + " ".join(w))
        let shown = M2 || w[2] != "slaves"
        let m = Obj("MapResource", { tag = "resource:" + w[2], id, displayName = w[2], typeName = w[2], isShown = shown, image = "data/ui/resources/resource_" + (M2 && w[2] == "furs" ? "fur" : w[2]) + ".tga", x, y, regionId = t.d.regionId, settlement = null, value = 5, hasMine = id < 2, mineBuilt = false })
        m.d.moveTo <- function(x1, y1) {
            let to = R.stratMap.tile(x1, y1)
            if (to == null || !to.d.isLand || busy(x1, y1) || to.d?.resource != null) return false
            tr("moveTo " + x1 + "," + y1)
            R.stratMap.tile(m.d.x, m.d.y).d.resource <- null
            m.d.x = x1; m.d.y = y1; m.d.regionId = to.d.regionId; m.d.settlement = regs[to.d.regionId].d.settlement; to.d.resource <- m; recount()
            return true
        }
        placed.append(m); if (shown) t.d.resource <- m; recount()
        regs[t.d.regionId].d.resourceTypeMask = regs[t.d.regionId].d.resourceTypeMask | (1 << id)
        return ""
    }
    remove_resource = function(w) {
        let x = w[0].tointeger(), y = w[1].tointeger(), i = placed.findindex(@(m) m.d.x == x && m.d.y == y)
        if (i == null) return "no resource found at those coordinates"
        tr("remove_resource " + " ".join(w))
        placed.remove(i); R.stratMap.tile(x, y).d.resource <- null; recount()
        return ""
    }
}
foreach (r in regs) {
    let r1 = r
    r.d.resourceTypeMask <- 0
    local spots = null        // the region's tiles: the ones around its town that are nearest to it
    let spotsOf = function() {
        if (spots != null) return spots
        spots = []
        for (local x = -5; x <= 5; x++) for (local y = -5; y <= 5; y++) { let t = R.stratMap.tile(r1.d.settlementX + x, r1.d.settlementY + y); if (t != null && t.d.regionId == r1.d.id) spots.append(t) }
        return spots
    }
    r.d.tileCount <- 121
    r.d.tileAt <- @(i) spotsOf()?[i]
    r.d.resourceCount <- 0
    r.d.resource <- @(i) listed(r1)?[i]
    r.d.hasResourceType <- @(id) (r1.d.resourceTypeMask & (1 << id)) != 0
}
G.runConsoleCommand <- function(verb, rest) {      // the console's text: "" when a stance was set
    let w = rest.split(" ")
    if (verb == "diplomatic_stance" && w.len() == 3 && w[0] in by && w[1] in by) { C.setStance(w[2] == "war" ? R.Enum.DiplomaticRelation.war : w[2] == "allied" ? R.Enum.DiplomaticRelation.alliance : R.Enum.DiplomaticRelation.peace, by[w[0]], by[w[1]]); return "" }
    if (verb == "create_resource" || verb == "remove_resource") return resources[verb](w)
    tr("game.runConsoleCommand(" + verb + ", " + rest + ")"); return ""
}
G.runScriptCommand <- function(verb, rest) {
    let w = rest.split(" ")
    if (verb == "set_event_counter" && w.len() == 2) return C.setEventCounter(w[0], w[1].tointeger())
    tr("game.runScriptCommand(" + verb + ", " + rest + ")"); return verb == "set_ai_personality"
}
let annexer = function(lord) {
    return function(v) {
        tr("fac:" + lord.d.name + ".annexVassal " + v.d.name)
        let list = []
        foreach (t in v.d.towns) list.append(t)
        foreach (t in list) give(t, lord)
        return true
    }
}
foreach (f in facs) {
    f.d.ai <- { ltgd = { planningNavalInvasion = false, navalTargetRegionId = -1 } }
    if (M2) f.d.annexVassal <- annexer(f)
}
foreach (b in ["camera", "displayDb", "models", "options"]) G[b] <- ns("::game." + b, {})
R.stratMap.regionCount <- @() regs.len(); R.stratMap.region <- @(i) regs?[i]; R.stratMap.width <- @() 295; R.stratMap.height <- @() 189
R.stratMap.findSettlement <- @(n) byTown?[n]
let tiles = {}
let GROUND = ["lowFertility", "mediumFertility", "highFertility", "wilderness", "hills", "woodland", "swamp", "lowMountains"].map(@(n) R.Enum.StrategyGroundType[n])
R.stratMap.tileRegionId <- function(x, y) { let t = R.stratMap.tile(x, y); return t == null ? null : t.d.regionId }
R.stratMap.tile <- function(x, y) { if (x < 0 || y < 0 || x > 294 || y > 188) return null; let k = x * 1000 + y; if (!(k in tiles)) { local best = null, bd = 1e9; foreach (r in regs) { let dx = r.d.settlementX - x, dy = r.d.settlementY - y, q = dx * dx + dy * dy; if (q < bd) { bd = q; best = r } } tiles[k] <- Obj("Tile", { tag = "tile", x, y, region = best, regionId = best.d.id, isLand = true, isLandCoast = x % 5 == 0, groundType = GROUND[(x * 7 + y * 3) % GROUND.len()] }) } return tiles[k] }
R.units.count <- @() UT.len(); R.units.at <- @(i) UT?[i]; R.units.get <- function(n) { foreach (u in UT) if (u.d.name == n) return u; note("UNKNOWN UNIT " + n); return null }; R.units.indexOf <- function(n) { foreach (i, u in UT) if (u.d.name == n) return i; return -1 }
R.units.generalUnit <- function(fid, up) { foreach (i, u in UD) if (u.g && u.o.indexof(FN?[fid] ?? "") != null) return UT[i]; return null }
R.Campaign <- { current = @() camp }; R.Battle <- { current = @() null }
R.persistent <- {}
R.events <- { on = function(n, f) { if (!(n in H)) H[n] <- []; H[n].append(f) }, clear = @() null }
R.MOUSE <- { x = 0, y = 0 }; R.CM <- null; R.BOX <- null
let fire = function(n, ...) { foreach (f in H?[n] ?? []) { try { f.acall([R].extend(vargv)) } catch (e) { let m = "HANDLER " + n + ": " + e; note(m) } } }
let play = function(turns) {
    st.on = true
    fire("campaignMapLoaded")
    for (local t = 0; t < turns; t++) {
        st.turn = t; C.turnNumber = t; C.year = 1080.0 + t / 2; C.season = t % 2
        fire("turnChanged", t)
        foreach (i, f in facs) {
            if (f.d.status != 0) continue
            fire("FactionTurnStart", { faction = f })
            if (i < 3) for (local k = 0; k < 31; k++) fire("campaignTick")
            if ((t + i) % 4 == 1 && f.d.name != "slave") { let w = towns[(t * 7 + i * 11) % towns.len()]; if (w.d.owner != f && w.d.owner.d.towns.len() > 1) give(w, f) }
            if (f.d.towns.len() > 0) { let w = f.d.towns[(t * 5 + i) % f.d.towns.len()]; w.d.turmoil = (t + i) % 9; w.d.publicOrderLastTurn = 20 + (t * 17 + i * 31) % 140; w.d.level = (t / 8 + i) % 6; w.d.taxLevel = (t + i) % 4 }
            f.d.money = ((t * 971 + i * 3571) % 30000) - 3000
            if (f.d.recs.len() > 2 && (t + i) % 6 == 0) { let q = f.d.recs[(t + i) % f.d.recs.len()]; q.d.loyalty = t % 10; q.d.authority = (t + 3) % 10; q.d.piety = t % 10; q.d.influence = (t + 5) % 10 }
            if ((t + i) % 9 == 3 && f.d.recs.len() > 3) { let r = f.d.recs[2 + t % (f.d.recs.len() - 2)]; fire("BecomesFactionLeader", { faction = f, characterRecord = r, character = r.d.character }) }
            if (i > 0) { fire("aiTurn", Obj("FactionAi", { tag = "ai:" + f.d.name, faction = f })); fire("calculateLtgd", Obj("FactionLtgd", { tag = "ltgd:" + f.d.name, faction = f })) }
            if ((t + i) % 7 == 2) { let w = towns[(t * 3 + i) % towns.len()]; fire("startSiege", w.d.x, w.d.y); fire("endSiege", w.d.x, w.d.y) }
            fire("FactionTurnEnd", { faction = f })
        }
        foreach (f in facs) foreach (r in f.d.recs) if (t % 2 == 1) r.d.age++
    }
}
R.WORLD <- { fire, tr, facs, by, towns, regs, st, C }
return { play, H, facs, towns, camp, by }
