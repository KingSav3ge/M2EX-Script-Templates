// ============================================================================
// dlva/shared/civil_wars_and_pretenders.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Civil Wars and Pretenders - a disloyal great lord with a large army may rise
// against his ruler and claim the crown. Needs the event engine (01_event_engine).
//
// The engine cannot create factions, so a rising borrows a dormant faction slot of
// the same faith (descr_strat dead_until_resurrected, see SLOTS) for as long as it lasts.
//
//   Rising:   once a quarter, a general (not the ruler or heir) of a realm with at least
//             CFG.minTowns towns may rise when his loyalty is at most CFG.maxLoyalty, he
//             commands at least CFG.minUnits units in the field, and his realm has had no
//             civil war for CFG.coolQuarters. Chance CFG.pct% (more when loyalty is 0).
//             He takes his army, the nearest town of his realm (never the capital) and the
//             towns of governors as disloyal as he is (at most a third of the realm). He is
//             proclaimed lord of the rising, at war with his old ruler.
//   Your own realm: you get a card first. Pay him off (CFG.bribePerUnit gold a unit; his
//             loyalty rises) or refuse and face the rising. AI rulers pay when they can, half the time.
//   Outcome:  the pretender WINS when he holds the old capital, or more towns than the
//             ruler: every town and lord of the rising returns to the old realm and he
//             becomes its ruler (as Andronikos Komnenos in 1182-83). He is CRUSHED when
//             the rising has no town left. After CFG.splitQuarters with neither, the realm
//             is split for good and the rising rules its towns as a realm of its own.
//   Limits:   at most CFG.maxActive risings in the world and one new one a quarter.
//             Switch: Options page, "Civil wars" (::dlvaOptionOn("civil_wars")).
//
// SETTINGS
//   On or off: "civil_wars_and_pretenders" in dlva/scripts.nut.
//
// NEEDS
//   dlva/lib.nut (the shared helpers)
//   ::dlvaGame (dlva/game_core.nut)
//
// ON ROME
//   Untested in game: a rising wakes a dormant slot through Faction.status. REX's API allows the write,
//   but Rome campaigns may have no dead_until_resurrected slots to borrow. A refused write ends the rising.
//   Faith checks use the realm's belief, else its culture.
//
// CONSOLE
//   sq ::dlva_pretender_status()
//   sq ::dlva_pretender_force("byzantium")
//   Log: "[PRETENDER]". State: ::persistent via ::dlvaInc.store("pretenders").
// ============================================================================
require("dlva.game_core")

let { asText, catcher, characters, factionByName, faithOf, give, logger, relate, rename, towns } = require("dlva.lib")
local log = logger("[PRETENDER] ")
local missed = catcher("[PRETENDER] ")
local CFG = {
    startQuarter = 4,      // no rising in the first year
    minTowns = 5,          // realm size before it can split
    maxLoyalty = 2,        // CharacterRecord.loyalty at or below this
    minUnits = 12,         // units under the general, in the field
    pct = 3,               // chance a quarter for each such general
    pctAtZero = 6,         // chance when his loyalty is 0
    coolQuarters = 48,     // twelve years between civil wars in one realm
    splitQuarters = 40,    // ten years until a stalemate becomes a lasting split
    maxActive = 2,
    nearTiles = 12,        // his own town must lie this close
    shareMax = 3,          // the rising takes at most 1/shareMax of the realm's towns
    bribePerUnit = 150,
    loyaltyBought = 3,
    purse = 4000
}
// Dormant factions a rising may borrow, by the faith of the realm that splits: [faction, last year it may be borrowed].
// Each is used only while it is dead (no towns, no characters), by one rising at a time. "normans" and "saxons" are in the
// stock descr_sm_factions but not in the grand campaign: add them to your descr_strat as dead_until_resurrected. The
// Timurids and Mongols come by themselves later, so their slots close before they arrive. Rome: key by belief or culture.
local SLOTS = {
    catholic = [["normans", 9999], ["saxons", 9999]],
    orthodox = [["saxons", 9999]],
    islam = [["mongols", 1180], ["timurids", 1330]],
}
local SLOTSET = {}
foreach (k, l in SLOTS) foreach (s in l) SLOTSET[s[0]] <- true

local function I() { return ::dlvaInc }
local function wanted() { try { return ::dlvaOptionOn("civil_wars") } catch (e) { missed(e); return true } }
// active: slot -> { parent, who, capRegion, q, towns }; cool: realm -> quarter; slotNames: slot -> display name
local function st() { return I().store("pretenders", { active = {}, cool = {}, slotNames = {}, last = -1, offered = {} }) }

local function year() { return I().quarter() / 4 }          // the event engine counts quarters from year 0
local function isDormant(f) { try { return ::dlvaGame.statusOf(f) != 0 && f.settlementCount == 0 && f.characterCount == 0 } catch (e) { missed(e); return false } }
local function nameOf(rec) {
    local a = "", b = ""
    try { a = rec.shortName } catch (e) { missed(e) }
    try { b = rec.lastName == null ? "" : rec.lastName } catch (e) { missed(e) }
    local n = (a + (b != "" ? " " + b : ""))
    local out = ""
    foreach (ch in n) out += ch == '_' ? " " : ch.tochar()
    return out
}
local function dist2(ax, ay, bx, by) { local dx = ax - bx, dy = ay - by; return dx * dx + dy * dy }
local function freeSlot(parent) {
    local faith = faithOf(parent)
    if (!(faith in SLOTS)) return null
    local y = year()
    foreach (sl in SLOTS[faith]) {
        if (y > sl[1] || (sl[0] in st().active)) continue
        local f = factionByName(sl[0])
        if (f != null && isDormant(f)) return f
    }
    return null
}
local function busy(fname) {
    foreach (slot, a in st().active) if (a.parent == fname) return true
    return false
}
local function isCandidate(c) {
    try {
        if (!c.isGeneral() || c.settlement != null || c.army == null) return false
        local r = c.record
        if (r.isLeader() || r.isHeir() || !r.isMale) return false
        return c.army.unitCount >= CFG.minUnits && r.loyalty <= CFG.maxLoyalty
    } catch (e) { missed(e); return false }
}
local function realmOk(f, ignoreCool) {
    try {
        if (f.name == "slave" || ::dlvaGame.statusOf(f) != 0 || (f.name in SLOTSET) || busy(f.name)) return false
        if (f.settlementCount < CFG.minTowns || freeSlot(f) == null) return false
        if (!ignoreCool && (f.name in st().cool) && I().quarter() - st().cool[f.name] < CFG.coolQuarters) return false
        return true
    } catch (e) { missed(e); return false }
}
local function findGeneral(f, who) {
    foreach (c in characters(f)) { try { if (nameOf(c.record) == who && c.isGeneral()) return c } catch (e) { missed(e) } }
    return null
}

// ---------------------------------------------------------------- the rising
local function rise(parent, c, why) {
    local slot = freeSlot(parent)
    if (slot == null) return "no dormant slot of the same faith"
    local rec = c.record, who = nameOf(rec)
    local all = towns(parent), cap = null
    try { cap = parent.capital } catch (e) { missed(e) }
    local capRegion = -1; try { capRegion = cap.regionId } catch (e) { missed(e) }
    // A town that changes owner takes everyone inside with it. If the ruler or heir is visiting, he would
    // land in the rising's faction and both realms could die without a leader. So never take the capital
    // or a town where the ruler or heir stands, and refuse the rising if the capital is not known.
    if (capRegion < 0) return "no capital known, no rising"
    local royal = {}, crown = []
    foreach (k in characters(parent)) {
        try {
            if (!(k.record.isLeader() || k.record.isHeir())) continue
            crown.append(k.record)
            local ks = k.settlement
            if (ks != null) royal[ks.regionId] <- true
            foreach (s in all) { try { if (s.tileX == k.x && s.tileY == k.y) royal[s.regionId] <- true } catch (e) { missed(e) } }
        } catch (e) { missed(e) }
    }
    local function barred(s) {
        try { return s.isCapital || s.regionId == capRegion || (s.regionId in royal) || s.siegeCount > 0 } catch (e) { missed(e); return true }
    }
    // his town: the nearest that is not barred
    local mine = null, best = CFG.nearTiles * CFG.nearTiles + 1
    foreach (s in all) {
        try {
            if (barred(s)) continue
            local d = dist2(s.tileX, s.tileY, c.x, c.y)
            if (d < best) { best = d; mine = s }
        } catch (e) { missed(e) }
    }
    if (mine == null) return "no town of his realm near " + who
    local take = [mine], limit = all.len() / CFG.shareMax
    foreach (s in all) {
        if (take.len() >= limit) break
        try {
            if (barred(s) || s.regionId == mine.regionId || s.governor == null) continue
            local g = s.governor.record
            if (!g.isLeader() && !g.isHeir() && g.loyalty <= CFG.maxLoyalty) take.append(s)
        } catch (e) { missed(e) }
    }
    local was = ::dlvaGame.statusOf(slot)
    if (!::dlvaGame.setStatus(slot, 0)) { log("status: the write was refused"); return "slot refused" }
    local moved = false
    try { moved = c.switchFaction(slot, true, true) != false && c.faction.id == slot.id } catch (e) { log("switchFaction: " + e) }
    if (!moved) { ::dlvaGame.setStatus(slot, was); return who + " could not change sides, nothing happened" }
    local got = 0, govs = []
    foreach (s in take) {
        local g = null; try { g = s.governor } catch (e) { missed(e) }
        if (give(s, slot)) {
            got++
            if (g != null) govs.append(g)
        }
    }
    if (got == 0) {                   // undo: no landless ghost
        try { c.switchFaction(parent, true, true) } catch (e) { missed(e) }
        ::dlvaGame.setStatus(slot, was)
        return "no town changed hands, " + who + " stays loyal"
    }
    // If the old realm lost its ruler or heir in the move anyway, undo the whole rising.
    local lost = false
    foreach (r in crown) { try { if (r.faction.id != parent.id) lost = true } catch (e) { missed(e) } }
    try { if (parent.leader == null) lost = true } catch (e) { missed(e) }
    if (lost) {
        foreach (s in take) give(s, parent)
        foreach (k in characters(slot)) { try { k.switchFaction(parent, true, true) } catch (e) { missed(e) } }
        ::dlvaGame.setStatus(slot, was)
        log("rising of " + who + " undone: the realm's ruler or heir was caught in it")
        return "undone"
    }
    foreach (g in govs) { try { if (g.valid && g.faction.id == parent.id) g.switchFaction(slot, true, true) } catch (e) { missed(e) } }
    try { slot.setLeader(rec, true) } catch (e) { log("leader: " + e) }
    try { slot.money = CFG.purse } catch (e) { missed(e) }
    local title = "Rising of " + who
    rename(slot, title)
    relate(slot, parent, "war")
    st().slotNames[slot.name] <- title
    st().active[slot.name] <- { parent = parent.name, who = who, capRegion = capRegion, q = I().quarter() }
    st().cool[parent.name] <- I().quarter()
    local text = who + " has risen against " + I().fname(parent) + " (" + why + ") and claims the crown. " +
        got + (got == 1 ? " town" : " towns") + ", led by " + I().townName(mine) + ", declare for him."
    I().news("Civil war", text, [parent.id, slot.id], mine.regionId)
    log(text + " [slot " + slot.name + "]")
    return "risen"
}

// ---------------------------------------------------------------- your own realm: a card first
I().handle("pretender", {
    accept = function(d) {
        local f = factionByName(d.realm); if (f == null) return
        local c = findGeneral(f, d.who); if (c == null) return
        if (f.money < d.price) { I().news("The treasury is short", "There is not enough gold to buy off " + d.who + ".", [f.id]); log(rise(f, c, "unpaid")); return }
        try { f.money = f.money - d.price; c.record.loyalty = c.record.loyalty + CFG.loyaltyBought } catch (e) { log("bribe: " + e) }
        try { st().cool[f.name] <- I().quarter() } catch (e) { missed(e) }
        I().news("A lord bought off", d.who + " takes " + d.price + " gold and swears his oath again.", [f.id])
    },
    decline = function(d) {
        local f = factionByName(d.realm); if (f == null) return
        local c = findGeneral(f, d.who)
        if (c == null || !isCandidate(c) || !realmOk(f, true)) return
        log(rise(f, c, "refused terms"))
    },
    ai = function(d) { local f = factionByName(d.realm); try { return f.money >= d.price * 2 && I().roll100() < 50 } catch (e) { missed(e); return false } }
})

// ---------------------------------------------------------------- outcomes
local function settle() {
    local A = st().active, ended = []
    foreach (slotName, a in A) {
        local slot = factionByName(slotName), parent = factionByName(a.parent)
        local sTowns = slot == null ? [] : towns(slot), pTowns = parent == null ? [] : towns(parent)
        if (slot == null || sTowns.len() == 0) {
            if (parent != null) I().news("A rising crushed", "The rising of " + a.who + " against " + I().fname(parent) + " is over.", [parent.id])
            log("crushed: " + a.who); ended.append(slotName); continue
        }
        local heldCap = false
        foreach (s in sTowns) { try { if (s.regionId == a.capRegion) heldCap = true } catch (e) { missed(e) } }
        if (parent != null && (heldCap || pTowns.len() < sTowns.len() || ::dlvaGame.statusOf(parent) != 0)) {
            // the pretender wins: the rising folds back into the old realm under him
            local lord = findGeneral(slot, a.who)
            if (::dlvaGame.statusOf(parent) != 0) ::dlvaGame.setStatus(parent, 0)
            foreach (s in sTowns) give(s, parent)
            foreach (c in characters(slot)) { try { c.switchFaction(parent, true, true) } catch (e) { missed(e) } }
            if (lord != null) try { parent.setLeader(lord.record, true) } catch (e) { log("crown: " + e) }
            local text = a.who + " has won the civil war and rules " + I().fname(parent) + "."
            I().news("A new ruler by the sword", text, [parent.id], -1)
            log(text); ended.append(slotName); continue
        }
        if (I().quarter() - a.q >= CFG.splitQuarters) {
            if (parent != null) relate(slot, parent, "peace")
            local text = "Neither side could win. " + a.who + " keeps his towns, and the realm of " + (parent == null ? a.parent : I().fname(parent)) + " is split."
            I().news("A realm divided", text, parent == null ? [slot.id] : [parent.id, slot.id], -1)
            log(text); ended.append(slotName)
        }
    }
    foreach (n in ended) A.$rawdelete(n)
}

local function step(q) {
    if (q < CFG.startQuarter || st().last == q) return
    st().last = q
    try { settle() } catch (e) { log("settle: " + e) }
    if (!wanted() || st().active.len() >= CFG.maxActive) return
    local p = I().player()
    foreach (f in I().factions()) {
        if (!realmOk(f, false)) continue
        foreach (c in characters(f)) {
            if (!isCandidate(c)) continue
            local pct = 0; try { pct = c.record.loyalty <= 0 ? CFG.pctAtZero : CFG.pct } catch (e) { missed(e) }
            if (I().roll100() >= pct) continue
            local who = nameOf(c.record), price = c.army.unitCount * CFG.bribePerUnit
            if (p != null && f.id == p.id) {
                I().ask("pretender", f.id, who + " threatens to rise",
                    who + " leads " + c.army.unitCount + " units and no longer trusts your rule. His friends say he can be kept loyal.\n\n" +
                    "Accept: pay " + price + " gold and he renews his oath.\nDecline: he rises and claims your crown, with any towns that side with him.",
                    { realm = f.name, who = who, price = price })
                return
            }
            local yes = false
            try { yes = f.money >= price * 2 && I().roll100() < 50 } catch (e) { missed(e) }
            if (yes) { try { f.money = f.money - price; c.record.loyalty = c.record.loyalty + CFG.loyaltyBought; st().cool[f.name] <- q } catch (e) { missed(e) } log(who + " bought off by " + f.name); return }
            log(rise(f, c, "disloyal"))
            return
        }
    }
}
I().onQuarter(function(q) { try { step(q) } catch (e) { log("step: " + e) } })
::events.on("campaignMapLoaded", function(...) {
    try { foreach (n, t in st().slotNames) { if (n in st().active) { local f = factionByName(n); if (f != null) rename(f, t) } } } catch (e) { missed(e) }
    log("loaded: " + st().active.len() + " risings under way")
})

function dlva_pretender_status() {
    local out = "", n = 0
    foreach (slotName, a in st().active) out += "rising of " + a.who + " vs " + a.parent + " in " + slotName + " since " + I().label(a.q) + "\n"
    foreach (f in I().factions()) {
        local ok = false; try { ok = ::dlvaGame.isAlive(f) && f.settlementCount >= CFG.minTowns } catch (e) { missed(e) }
        if (!ok) continue
        foreach (c in characters(f)) if (isCandidate(c)) { n++; if (n <= 20) out += f.name + ": " + nameOf(c.record) + " loyalty " + asText(c.record.loyalty) + ", " + asText(c.army.unitCount) + " units\n" }
    }
    out += n + " generals could rise now"
    log(out); return out
}
function dlva_pretender_force(realm) {
    local f = factionByName(realm); if (f == null) return "no such realm"
    if (!realmOk(f, true)) return "realm cannot split now (size, slot or a rising under way)"
    local pick = null, low = 99
    foreach (c in characters(f)) {
        try { if (!c.isGeneral() || c.settlement != null || c.army == null || c.record.isLeader() || c.record.isHeir()) continue
              if (c.record.loyalty < low) { low = c.record.loyalty; pick = c } } catch (e) { missed(e) }
    }
    if (pick == null) return "no general in the field"
    return rise(f, pick, "console")
}

// A plain function is local to this file: put these on the root table for the console and other scripts.
::dlva_pretender_status <- dlva_pretender_status
::dlva_pretender_force <- dlva_pretender_force
