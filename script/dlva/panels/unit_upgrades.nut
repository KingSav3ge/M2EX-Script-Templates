// ============================================================================
// dlva/panels/unit_upgrades.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Veterans standing in a town that can recruit the better unit are re-equipped for gold and chevrons.
// Regiments can be named. AI realms use the same rules. A gold mark on the unit card shows who can be upgraded
// now, and opens the screen that compares the two units (idea: Tato, M2EX Discord).
//
// SETTINGS
//   PATHS (tools/build_upgrade_paths.py drafts it from your unit and building files), CFG and the mod folder
//   name.
//
// NEEDS
//   ::dlvaInc (01_event_engine), ::dlvaUI.kit (00_panel_kit). The mark on the cards needs 01_screen_marks and the UI framework.
//
// Unit Upgrades - veterans can be re-equipped as better troops, and regiments can
// be named.
// Needs the event engine (::dlvaInc) and the panel kit (::dlvaUI.kit).
//   A unit qualifies when it stands in one of your towns, the town has at least one
//   of the better unit ready to recruit, the realm may field it, the men have enough
//   chevrons, and you can pay: the difference in recruitment cost plus a fee.
//   It keeps its losses, spends the chevrons, and uses up one unit from the town's pool.
//   AI realms follow the same rules at a low rate.
// PATHS: unit = [[better unit, chevrons needed], ...], nearest step first. The examples use
// stock Medieval II units; add your own rows.
// Console: sq ::dlva_upgrades_status()   Log: "[UPGRADE]".
// ============================================================================
let { catcher, logger, switchedOn } = require("dlva.lib")
local log = logger("[UPGRADE] ")
local missed = catcher("[UPGRADE] ")
local MOD = null                  // AI upgrades run under this mod only (null: under any mod)
// RULES: false or 0 keeps the rules above. For Tato's version, make every line here true, with least = 0.25.
local RULES = {
    ownLand = false,              // anywhere in your own land, as long as one of your towns has the better unit ready
    nextTurn = false,             // ordered now and paid now, done when your next turn starts
    halfChevrons = false,         // the unit keeps half its chevrons, instead of spending the number in PATHS
    keepGear = false,             // weapon and armour upgrades are carried over, as far as the better unit can have them
    least = 0.0,                  // never cheaper than this part of the better unit's price; the fee in CFG is then left out
    people = 0                    // people the unit's town must have for each man in the unit; 0 doesn't ask
}
local CFG = { fee = 0.2, least = 150, shown = 3, aiFrom = 1184, aiPct = 25, aiMax = 2, aiReserve = 4 }
// ======================================================================== MODDER DATA
// The base game's units, drafted by tools/build_upgrade_paths.py from its unit and building files (it compares
// statistics, so read the list before you trust it). A step is only offered where the town can recruit the better
// unit and the realm may field it, so a row that reaches across factions does no harm.
local PATHS = {
    ["Mailed Knights"] = [["Imperial Knights", 2], ["Portuguese Knights", 2], ["English Knights", 2], ["Gendarmes", 2], ["Demi Lancers", 2], ["Conquistadores", 2], ["Norman Knights", 2], ["Famiglia Ducale", 4], ["Gothic Knights", 4], ["Chivalric Knights", 4], ["Noble Knights", 4]],
    ["Feudal Knights"] = [["Demi Lancers", 2], ["Conquistadores", 2], ["Famiglia Ducale", 2], ["E Chivalric Knights", 2], ["Royal Banderium", 2], ["Gothic Knights", 2], ["Chivalric Knights", 2], ["Noble Knights", 2], ["Lancers", 4]],
    ["Portuguese Knights"] = [["Conquistadores", 2]],
    ["Imperial Knights"] = [["Gothic Knights", 2]],
    ["Gendarmes"] = [["Chivalric Knights", 2], ["Noble Knights", 2], ["Lancers", 2]],
    ["Italian MAA"] = [["Feudal Knights", 2], ["Broken Lances", 2], ["Famiglia Ducale", 4]],
    ["Broken Lances"] = [["Famiglia Ducale", 2]],
    ["Italian Cavalry Militia"] = [["Mailed Knights", 2], ["Feudal Knights", 2], ["Broken Lances", 2], ["Norman Knights", 4], ["Chivalric Knights", 6]],
    ["Druzhina"] = [["Tsars Guard", 4]],
    ["EE Cavalry Militia"] = [["Druzhina", 6]],
    ["Byzantine Lancers"] = [["Latinkon", 4], ["Kataphractoi", 4]],
    ["Polish Retainers"] = [["Hussars", 2], ["Polish Guard", 2], ["Polish Knights", 2]],
    ["Huscarls"] = [["Chivalric Knights", 4]],
    ["Armored Clergy"] = [["Chivalric Knights", 2]],
    ["Merchant Cavalry Militia"] = [["Mailed Knights", 4], ["Huscarls", 4], ["Polish Retainers", 4], ["Feudal Knights", 4], ["Armored Clergy", 6], ["Imperial Knights", 6], ["Portuguese Knights", 6], ["English Knights", 6], ["Gendarmes", 6], ["Hussars", 6]],
    ["Greek Militia Cavalry"] = [["Byzantine Lancers", 2], ["Latinkon", 6], ["Kataphractoi", 6]],
    ["Mounted Sergeants"] = [["Italian MAA", 2], ["Stradiots", 2], ["Mailed Knights", 2], ["Feudal Knights", 4], ["Imperial Knights", 4], ["Gendarmes", 4], ["Norman Knights", 6], ["Chivalric Knights", 6]],
    ["Border Horse"] = [["Mailed Knights", 4], ["Feudal Knights", 4]],
    ["Hobilars"] = [["Mailed Knights", 6], ["Feudal Knights", 6]],
    ["Stradiots"] = [["Feudal Knights", 2], ["Broken Lances", 2]],
    ["Hussars"] = [["Polish Guard", 2], ["Polish Knights", 2]],
    ["Scouts"] = [["Huscarls", 6], ["Feudal Knights", 6], ["Armored Clergy", 6]],
    ["Jinetes"] = [["Conquistadores", 2], ["Chivalric Knights", 2]],
    ["Kazaks"] = [["Cossack Cavalry", 4]],
    ["Boyar Sons"] = [["Tsars Guard", 2]],
    ["Cossack Cavalry"] = [["Dvor Cavalry", 4]],
    ["Byzantine Cavalry"] = [["Vardariotai", 6]],
    ["Skythikon"] = [["Byzantine Cavalry", 2]],
    ["Magyar Cavalry"] = [["Hungarian Nobles", 4]],
    ["Peasant Archers"] = [["Longbowmen", 4], ["Crossbow Militia", 4], ["Peasant Crossbowmen", 4], ["Norse Archers", 6], ["Yeoman Archers", 6], ["Noble Highland Archers", 6], ["Crossbowmen", 6]],
    ["S Peasant Archers"] = [["Bosnian Archers", 2], ["Crossbowmen", 6]],
    ["S Archer Militia"] = [["Trebizond Archers", 6]],
    ["Longbowmen"] = [["Yeoman Archers", 2], ["Dismounted Longbowmen", 4]],
    ["Yeoman Archers"] = [["Dismounted Longbowmen", 2]],
    ["Highland Archers"] = [["Noble Highland Archers", 6]],
    ["Peasant Crossbowmen"] = [["Crossbowmen", 2]],
    ["Crossbowmen"] = [["Pavise Crossbow Militia", 4]],
    ["Genoese Crossbow Militia"] = [["Genoese Crossbowmen", 2]],
    ["Archer Militia"] = [["Longbowmen", 4], ["Yeoman Archers", 6]],
    ["Crossbow Militia"] = [["Crossbowmen", 2]],
    ["EE Peasant Archers"] = [["Lithuanian Archers", 2], ["EE Crossbow Militia", 6]],
    ["EE Archer Militia"] = [["EE Crossbow Militia", 6]],
    ["Arquebusiers"] = [["Musketeers", 2]],
    ["Musketeers"] = [["Portuguese Arquebusiers", 4]],
    ["Trebizond Archers"] = [["Byzantine Guard Archers", 4]],
    ["Bosnian Archers"] = [["Crossbowmen", 4]],
    ["Hand Gunners"] = [["Portuguese Arquebusiers", 6]],
    ["Dismounted French Archers"] = [["Scots Guard", 2], ["Aventurier", 6]],
    ["Peasants"] = [["Town Militia", 2], ["Bill Militia", 6]],
    ["Southern Peasants"] = [["SE Town Militia", 2]],
    ["Highland Rabble"] = [["Town Militia", 2]],
    ["Highlanders"] = [["Highland Nobles", 6]],
    ["Lusitanian Javelinmen"] = [["Almughavars", 6]],
    ["Sword and Buckler Men"] = [["Dismounted Chivalric Knights", 2], ["Dismounted Conquistadores", 2]],
    ["Swordsmen Militia"] = [["Sword and Buckler Men", 2], ["Dismounted Feudal Knights", 4], ["Dismounted Chivalric Knights", 4], ["Dismounted Conquistadores", 6]],
    ["EE Peasants"] = [["EE Town Militia", 2], ["EE Spear Militia", 2], ["Slav Levies", 2], ["Woodsmen", 6]],
    ["SE Town Militia"] = [["Byzantine Infantry", 6], ["Dismounted Byzantine Lancers", 6]],
    ["Slav Levies"] = [["Croat Axemen", 6]],
    ["Croat Axemen"] = [["Dismounted E Chivalric Knights", 4], ["Dismounted Feudal Knights", 4], ["Battlefield Assassins", 4]],
    ["EE Town Militia"] = [["Woodsmen", 4]],
    ["Viking Raiders"] = [["Obudshaer", 4], ["Dismounted Huscarls", 4]],
    ["Highland Pikemen"] = [["Heavy Pike Militia", 4], ["Noble Pikemen", 6]],
    ["Sergeant Spearmen"] = [["Italian Spear Militia", 2], ["Armored Sergeants", 2], ["Dismounted Imperial Knights", 4], ["Dismounted Italian MAA", 6], ["Dismounted Broken Lances", 6]],
    ["Armored Sergeants"] = [["Dismounted Imperial Knights", 2], ["Papal Guard", 4], ["Dismounted Broken Lances", 4], ["Swiss Guard", 4], ["Zweihander", 4], ["Sword and Buckler Men", 4], ["Venetian Heavy Infantry", 6], ["Dismounted Feudal Knights", 6], ["Dismounted Norman Knights", 6], ["Armored Swordsmen", 6]],
    ["Town Militia"] = [["Viking Raiders", 2], ["Highlanders", 2], ["Voulgier", 2], ["Swordstaff Militia", 4], ["Norse Swordsmen", 6], ["Swordsmen Militia", 6], ["Dismounted Imperial Knights", 6]],
    ["Spear Militia"] = [["Sergeant Spearmen", 2], ["Viking Raiders", 2], ["Highlanders", 2], ["Voulgier", 2], ["Armored Sergeants", 4], ["Swordstaff Militia", 4], ["Norse Swordsmen", 6], ["Swordsmen Militia", 6], ["Dismounted Imperial Knights", 6]],
    ["Scots Pike Militia"] = [["Highland Pikemen", 2], ["Heavy Pike Militia", 6]],
    ["Heavy Pike Militia"] = [["Noble Pikemen", 2]],
    ["Pike Militia"] = [["Pikemen", 2], ["Tercio Pikemen", 4]],
    ["Aventuros"] = [["Dismounted Feudal Knights", 2], ["Dismounted Conquistadores", 4]],
    ["Byzantine Spearmen"] = [["Byzantine Infantry", 6], ["Dismounted Byzantine Lancers", 6]],
    ["SE Spear Militia"] = [["Byzantine Infantry", 6], ["Dismounted Byzantine Lancers", 6]],
    ["Pavise Spearmen"] = [["Dismounted E Chivalric Knights", 6], ["Dismounted Feudal Knights", 6], ["Battlefield Assassins", 6]],
    ["EE Spearmen"] = [["Dismounted Boyar Sons", 4], ["Dismounted Druchima", 4], ["Dismounted Polish Knights", 6]],
    ["Italian Militia"] = [["Dismounted Italian MAA", 6], ["Dismounted Broken Lances", 6], ["Swiss Guard", 6]],
    ["Italian Spear Militia"] = [["Papal Guard", 6], ["Dismounted Italian MAA", 4], ["Dismounted Broken Lances", 4], ["Swiss Guard", 4], ["Sword and Buckler Men", 6], ["Venetian Heavy Infantry", 6], ["Dismounted Feudal Knights", 6], ["Dismounted Norman Knights", 6]],
    ["Billmen"] = [["Heavy Bill Militia", 4], ["Heavy Billmen", 4], ["Dismounted Feudal Knights", 6]],
    ["Heavy Billmen"] = [["Dismounted Feudal Knights", 2], ["Armored Swordsmen", 2], ["Dismounted English Knights", 6]],
    ["Highland Nobles"] = [["Dismounted Feudal Knights", 2], ["Noble Swordsmen", 2]],
    ["Zweihander"] = [["Forlorn Hope", 2]],
    ["Bill Militia"] = [["Billmen", 2], ["Heavy Bill Militia", 6], ["Heavy Billmen", 6]],
    ["Heavy Bill Militia"] = [["Dismounted Feudal Knights", 2], ["Armored Swordsmen", 2], ["Dismounted English Knights", 6]],
    ["Swordstaff Militia"] = [["Obudshaer", 2], ["Dismounted Huscarls", 4], ["Dismounted Feudal Knights", 6]],
    ["Partisan Militia"] = [["Voulgier", 2]],
    ["Halberd Militia"] = [["Italian Militia", 4]],
    ["Byzantine Infantry"] = [["Dismounted Latinkon", 4], ["Varangian Guard", 6]],
    ["Norse Swordsmen"] = [["Dismounted Feudal Knights", 4], ["Norse Axemen", 4]],
    ["Obudshaer"] = [["Norse Axemen", 4]],
    ["Dismounted Feudal Knights"] = [["Dismounted Conquistadores", 2], ["Dismounted Portuguese Knights", 4], ["Dismounted English Knights", 4], ["Dismounted Noble Knights", 4]],
    ["Dismounted Chivalric Knights"] = [["Dismounted Conquistadores", 2]],
    ["Dismounted Imperial Knights"] = [["Zweihander", 2], ["Dismounted Feudal Knights", 4], ["Forlorn Hope", 4]],
    ["Dismounted Huscarls"] = [["Norse Axemen", 2]],
    ["Dismounted Italian MAA"] = [["Venetian Heavy Infantry", 2], ["Dismounted Feudal Knights", 2], ["Dismounted Norman Knights", 2]],
    ["Dismounted Broken Lances"] = [["Dismounted Feudal Knights", 2], ["Dismounted Norman Knights", 2]],
    ["Dismounted Polish Nobles"] = [["Dismounted Polish Knights", 6]],
    ["Dismounted Byzantine Lancers"] = [["Dismounted Latinkon", 4], ["Varangian Guard", 6]],
    ["Turkish Horse Archers"] = [["Sipahis", 4], ["Mongol Heavy Archers", 6]],
    ["Turkomans"] = [["Sipahis", 4], ["Mongol Heavy Archers", 6]],
    ["Sipahi Lancers"] = [["Quapukulu", 2]],
    ["Desert Cavalry"] = [["Granadine Jinetes", 2], ["Royal Mamluks", 4], ["Christian Guard", 4]],
    ["Arab Cavalry"] = [["Granadine Lancers", 2], ["Mamluks", 4], ["Royal Mamluks", 6], ["Christian Guard", 6]],
    ["Mamluks"] = [["Royal Mamluks", 2]],
    ["Granadine Jinetes"] = [["Christian Guard", 2]],
    ["Granadine Lancers"] = [["Christian Guard", 4]],
    ["Tuareg Camel Spearmens"] = [["Granadine Lancers", 2], ["Christian Guard", 6]],
    ["ME Peasant Archers"] = [["Mongol Foot Archers", 2], ["Nubian Archers", 4], ["Desert Archers", 4], ["Turkish Archers", 6]],
    ["Turkish Archers"] = [["Ottoman Infantry", 4], ["Dismounted Heavy Archers", 4], ["Sabadar Militia", 4], ["Janissary Archers", 6]],
    ["Ottoman Infantry"] = [["Janissary Archers", 2]],
    ["Desert Archers"] = [["ME Peasant Crossbowmen", 4]],
    ["ME Archer Militia"] = [["Nubian Archers", 4], ["Desert Archers", 4]],
    ["ME Crossbow Militia"] = [["ME Peasant Crossbowmen", 2]],
    ["ME Peasants"] = [["Azabs", 4]],
    ["Azabs"] = [["ME Halberd Militia", 4]],
    ["Nubian Spearmen"] = [["Dismounted Arab Cavalry", 2], ["Saracen Militia", 2], ["Lamtuna Spearmen", 2], ["Urban Militia", 4]],
    ["ME Town Militia"] = [["Berber Spearmen", 2], ["Nubian Spearmen", 2], ["Dismounted Arab Cavalry", 4], ["ME Halberd Militia", 2], ["Saracen Militia", 4]],
    ["ME Spear Militia"] = [["Nubian Spearmen", 2], ["Berber Spearmen", 2], ["Dismounted Arab Cavalry", 4], ["ME Halberd Militia", 2], ["Saracen Militia", 4]],
    ["Berber Spearmen"] = [["Dismounted Arab Cavalry", 2], ["Lamtuna Spearmen", 2], ["Urban Militia", 4]],
    ["Dismounted Arab Cavalry"] = [["Urban Militia", 2]],
    ["Janissary Heavy Inf"] = [["Hashishim", 4]],
    ["Saracen Militia"] = [["Dismounted Sipahi Lancers", 2], ["Janissary Heavy Inf", 4]],
    ["ME Halberd Militia"] = [["Janissary Heavy Inf", 4]],
    ["Urban Militia"] = [["Hashishim", 6], ["Dismounted Christian Guard", 6]],
    ["Dismounted Sipahi Lancers"] = [["Hashishim", 4]],
    ["Mongol Horse Archers"] = [["Mongol Heavy Archers", 2]],
    ["Mongol Light Lancers"] = [["Mongol Heavy Lancers", 2], ["Khan's Guard", 4]],
    ["Mongol Heavy Lancers"] = [["Khan's Guard", 2]],
    ["Mongol Foot Archers"] = [["Mongol Infantry", 6], ["Dismounted Heavy Archers", 6]],
    ["Dismounted Archers"] = [["Dismounted Heavy Archers", 2]],
    ["Aztec Peasants"] = [["Aztec Warriors", 4]],
    ["Aztec Spearmen"] = [["Aztec Warriors", 2]],
    ["Aztec Spear Throwers"] = [["Arrow Warriors", 4]],
    ["Aztec Warriors"] = [["Coyote Priests", 4], ["Cuahchiqueh", 4], ["Jaguar Warriors", 4]]
    // Add your own rows in the same shape.
}
// ==================================================================== END MODDER DATA
local function I() { return ::dlvaInc }
local function K() { return ::dlvaUI.kit }
local function st() { 
    local s = I().store("upgrades", { done = 0, ai = 0 })
    if (!("orders" in s)) s.orders <- []              // RULES.nextTurn: [{ unit, faction, to, need, cost }]
    return s
}
local function typeName(u) { try { return u.type.name } catch (e) { missed(e); return "" } }
local function shown(t) { try { return t.displayName } catch (e) { missed(e); return "?" } }
local warned = false
local function ready(s, t) {          // how many of a unit type the town could recruit now
    try {
        for (local i = 0; i < s.recruitPoolCount; i++) {
            local p = s.recruitPool(i)
            if (p != null && p.unitTypeIndex == t.index) return p.available
        }
    } catch (e) { if (!warned) { warned = true; log("pool: " + e) } }
    return 0
}
local function price(from, to) {
    local n = to.recruitCost - from.recruitCost
    if (n < 0) n = 0
    if (RULES.least > 0) {
        local floor = to.recruitCost * RULES.least
        return (n < floor ? floor : n).tointeger()
    }
    n = (n + to.recruitCost * CFG.fee).tointeger()
    return n < CFG.least ? CFG.least : n
}
// The town that would supply the better unit: the one the unit stands in, or any of the realm's if RULES.ownLand.
local function supplier(f, u, t) {
    local a = u.army, here = a == null ? null : a.inSettlement()
    if (here != null && ready(here, t) >= 1) return here
    if (!RULES.ownLand || a == null || a.isNavy) return here
    local r = ::stratMap.region(a.regionId)
    if (r == null || r.faction == null || r.faction.id != f.id) return here
    for (local i = 0; i < f.settlementCount; i++) {
        local s = f.settlement(i)
        if (s != null && s.siegeCount == 0 && ready(s, t) >= 1) return s
    }
    return here
}
local function waiting(u) {
    foreach (o in st().orders) if (o.unit == u.id) return o
    return null
}
// Every step open to this unit in principle: [{ t, need, cost, why }], why = "" when it can be done now.
local function choices(f, s, u) {
    local out = [], from = u.type, n = typeName(u)
    if (!(n in PATHS)) return out
    local own = RULES.ownLand || RULES.nextTurn || RULES.people > 0, order = RULES.nextTurn ? waiting(u) : null
    foreach (p in PATHS[n]) {
        if (out.len() >= CFG.shown) break
        local t = ::units.get(p[0])
        if (t == null || !t.hasOwnership(f.id)) continue
        local c = price(from, t), why = ""
        if (own) s = supplier(f, u, t)
        if (order != null) why = order.to == p[0] ? "Ordered: ready next turn" : "Another upgrade is ordered"
        else if (s == null) why = RULES.ownLand ? "Needs your own land and a town with one ready" : "Must stand in one of your towns"
        else if (s.siegeCount > 0) why = "The town is besieged"
        else if (ready(s, t) < 1) why = "This town has none ready to recruit"
        else if (u.experience < p[1]) why = "Needs " + p[1] + " chevrons"
        else if (f.money < c) why = "Not enough gold"
        else if (RULES.people > 0 && s.population < u.soldiers * RULES.people) why = "Too few people in the town"
        out.append({ t = t, need = p[1], cost = c, why = why, town = s })
    }
    return out
}
local function retype(u, t, need) {
    local old = u.type, men = u.soldiers, xp = u.experience, gear = RULES.keepGear ? [u.armourLevel, u.weaponLevel] : null
    try { u.type = t } catch (e) { log("retype: " + e); return false }
    if (typeName(u) != t.name) { log(old.name + " could not become " + t.name); return false }
    try { if (men > u.soldiersMax) men = u.soldiersMax; if (u.soldiers != men) u.soldiers = men } catch (e) { log("men: " + e) }
    try { u.experience = RULES.halfChevrons ? xp / 2 : xp - need } catch (e) { log("chevrons: " + e) }
    if (gear != null) {
        try { if (u.armourLevel < gear[0]) u.armourLevel = gear[0] } catch (e) { log("armour: " + e) }
        try { if (u.weaponLevel < gear[1]) u.weaponLevel = gear[1] } catch (e) { log("weapons: " + e) }
    }
    return true
}
local function upgrade(f, s, u, c) {
    if (c.town != null) s = c.town
    if (RULES.nextTurn) st().orders.append({ unit = u.id, faction = f.id, to = c.t.name, need = c.need, cost = c.cost })
    else if (!retype(u, c.t, c.need)) return false
    f.money = f.money - c.cost
    try { s.setRecruitPool(c.t.index, ready(s, c.t) - 1.0) } catch (e) { log("pool: " + e) }
    return true
}
local function eligible(u) {
    try { return u.general == null && !u.isMercenary && !u.isDead && u.soldiers > 0 } catch (e) { missed(e); return false }
}

// RULES.nextTurn: what the realm ordered last turn. A unit that left its land, or is gone, gets the gold back.
local function carryOut(f) {
    local all = st().orders, mine = all.filter(@(o) o.faction == f.id)
    if (mine.len() == 0) return
    local back = 0
    foreach (o in mine) back += o.cost
    st().orders = all.filter(@(o) o.faction != f.id)
    for (local i = 0; i < f.armyCount; i++) {
        local a = f.army(i), r = a == null || a.isNavy ? null : ::stratMap.region(a.regionId)
        if (r == null || r.faction == null || r.faction.id != f.id) continue
        for (local j = 0; j < a.unitCount; j++) {
            local u = a.unit(j)
            if (u == null) continue
            foreach (o in mine) {
                if (o.unit != u.id) continue
                local was = typeName(u), t = ::units.get(o.to)
                if (t != null && retype(u, t, o.need)) { back -= o.cost; log(f.name + ": " + was + " -> " + o.to) }
            }
        }
    }
    if (back > 0) f.money = f.money + back
}

// ---------------------------------------------------------------- AI realms
local function aiTurn(f) {
    local left = CFG.aiMax
    for (local i = 0; i < f.settlementCount && left > 0; i++) {
        local s = f.settlement(i), a = s.army
        if (a == null || s.siegeCount > 0) continue
        for (local j = 0; j < a.unitCount && left > 0; j++) {
            local u = a.unit(j)
            if (u == null || u.experience < 2 || !eligible(u) || I().roll100() >= CFG.aiPct) continue
            foreach (c in choices(f, s, u)) {
                if (c.why != "" || f.money < c.cost * CFG.aiReserve) continue
                local was = typeName(u)
                if (upgrade(f, s, u, c)) { left--; st().ai++; log(f.name + ": " + was + " -> " + c.t.name) }
                break
            }
        }
    }
}
::events.on("FactionTurnStart", function(e) {
    try {
        if (MOD != null && ::game.modName() != MOD) return
        local f = e.faction
        if (f != null && RULES.nextTurn) carryOut(f)
        if (f == null || I().isPlayer(f) || f.name == "slave" || !I().alive(f) || I().quarter() < CFG.aiFrom * 4) return
        if (switchedOn("ai_upgrades")) aiTurn(f)
    } catch (x) { log("ai: " + x) }
})

// ---------------------------------------------------------------- the panel
local view = { army = null, town = null, pick = 0, styles = 0, note = "" }
local function look(me) {
    local cm = null
    try { cm = ::ui.cardManager() } catch (e) { missed(e); return }
    local s = null, a = null
    try { s = cm.selectedSettlement } catch (e) { missed(e) }
    if (s != null) a = s.army
    else {
        local c = null
        try { c = cm.selectedCharacter } catch (e) { missed(e) }
        if (c != null) { try { a = c.army } catch (e) { missed(e) } if (a != null) s = a.inSettlement() }
    }
    if (a == null) return             // nothing selected: keep the last one
    try { if (a.faction.id != me.id || a.isNavy) return } catch (e) { missed(e); return }
    if (view.army == null || !view.army.valid || view.army.index != a.index) { view.pick = 0; view.note = "" }
    view.army = a; view.town = s
}
// Regiment names to choose from; each press of the button moves to the next.
local function names(u) {
    local where = view.town != null ? I().townName(view.town) : "the Marches", t = shown(u.type)
    return ["The " + where + " Regiment", "Old Guard of " + where, "First " + t + " of " + where, "The Lord's Own " + t, ""]
}
// "Attack 7 > 13, charge 2 > 4, ...": the present unit's figures and the better one's.
local function compared(t, n) {
    local out = []
    foreach (w in ["attack", "charge", "defence", "armour", "shield"]) {
        local a = null, b = null
        try { a = t[w](0); b = n[w](0) } catch (e) { missed(e) }
        if (a != null && b != null && (a != 0 || b != 0)) out.append(w + " " + (a == b ? a : a + " > " + b))
    }
    return ", ".join(out)
}
local function draw(a) {
    local k = K(), me = I().player()
    if (me == null) return
    look(me)
    if (view.army == null || !view.army.valid) {
        k.label("Select one of your towns or armies on the map, then open this screen.", a.x, a.y, a.w, 30, 16, k.C.muted, -1)
        return
    }
    local list = []
    for (local i = 0; i < view.army.unitCount; i++) { local u = view.army.unit(i); if (u != null && eligible(u)) list.append(u) }
    k.label(view.town != null ? "The garrison of " + I().townName(view.town) : "An army in the field", a.x, a.y, a.w - 260, 30, 18, k.C.gold, -1)
    k.label("Treasury " + me.money, a.x + a.w - 250, a.y, 250, 30, 15, k.C.muted, 1)
    if (list.len() == 0) { k.label("No troops here can be upgraded.", a.x, a.y + 44, a.w, 30, 15, k.C.muted, -1); return }
    if (view.pick >= list.len()) view.pick = 0
    local lw = 430, top = a.y + 42, rowH = 46, h = a.h - 42
    local first = k.scrolled("regiments", a.x, top, lw, h, list.len(), rowH)
    for (local r = first; r < list.len() && (r - first + 1) * rowH <= h; r++) {
        local u = list[r], yy = top + (r - first) * rowH, hit = k.hover(a.x, yy, lw - 34, rowH - 5)
        k.card(a.x, yy, lw - 34, rowH - 5, hit.hovered || r == view.pick)
        k.text(u.name != "" ? u.name : shown(u.type), a.x + 10, yy + 4, 15, r == view.pick ? k.C.gold : null)
        k.text(u.soldiers + " of " + u.soldiersMax + " men, " + u.experience + " chevrons", a.x + 10, yy + 22, 13, k.C.muted)
        if (hit.clicked) { local n = r; k.pending.append(function() { view.pick = n; view.note = "" }) }
    }
    local u = list[view.pick], x = a.x + lw + 16, w = a.w - lw - 16, y = top
    k.label(shown(u.type), x, y, w, 30, 20, k.C.gold, -1, true); y += 36
    local opts = choices(me, view.town, u)
    if (opts.len() == 0) { k.label("This unit has no better form in your realm yet.", x, y, w, 26, 15, k.C.muted, -1); y += 34 }
    foreach (no, c in opts) {
        k.card(x, y, w, 104)
        k.text(shown(c.t), x + 12, y + 8, 17)
        k.text(c.cost + " florins and " + (RULES.halfChevrons ? "half its" : c.need) + " chevrons", x + 12, y + 32, 14, k.C.muted)
        k.text(compared(u.type, c.t), x + 12, y + 54, 13, k.C.muted)
        k.text(c.why == "" ? "Ready" : c.why, x + 12, y + 76, 14, c.why == "" ? k.C.good : k.C.warn)
        if (k.button("Upgrade", x + w - 142, y + 14, 128, 36, c.why == "", null, false, "up" + no)) {
            local pickU = u, pickC = c, town = view.town
            k.pending.append(function() {
                if (!pickU.valid || (town != null && !town.valid)) return
                local was = shown(pickU.type), good = false
                foreach (n in choices(me, town, pickU)) if (n.t.index == pickC.t.index && n.why == "") good = upgrade(me, town, pickU, n)
                if (good) st().done++
                view.note = good ? was + (RULES.nextTurn ? " will be " : " are now ") + shown(pickC.t) + (RULES.nextTurn ? " next turn." : ".") : "The upgrade could not be made. Nothing was spent."
            })
        }
        y += 112
    }
    y += 8
    k.label("Regiment name: " + (u.name == "" ? "none" : u.name), x, y, w - 150, 34, 15, k.C.body, -1)
    if (k.button("Change name", x + w - 142, y, 128, 34, true, "Each press offers another name. The last choice clears it.")) {
        local pickU = u
        k.pending.append(function() {
            if (!pickU.valid) return
            local all = names(pickU)
            pickU.name = all[view.styles % all.len()]
            view.styles++
        })
    }
    y += 46
    if (view.note != "") k.para(view.note, x, y, w, 44, 15, k.C.good)
}
try {
    K().register({ id = "regiments", name = "Regiments", title = "Regiments", subtitle = "Upgrade and name your veterans", order = 8, icon = "tab_realm",
        tip = "Regiments: turn veterans into better troops and give them a name", draw = draw })
} catch (e) { log("panel kit unavailable: " + e) }
// The gold mark on the cards. A unit is only looked at again when something that matters has changed.
local seen = {}
local function openOn(u) {
    local me = I().player()
    if (me == null || !u.valid || u.army == null) return
    look(me)
    local no = 0, a = u.army
    for (local i = 0; i < a.unitCount; i++) {
        local x = a.unit(i)
        if (x == null || !eligible(x)) continue
        if (x.index == u.index) break
        no++
    }
    view.army = a; view.town = a.inSettlement(); view.pick = no; view.note = ""
    if (!K().isOpen("regiments")) K().toggle("regiments")
}
local function cardMark(u) {
    local n = typeName(u)
    if (!(n in PATHS) || u.experience < 1) return null
    local a = u.army, me = I().player(), s = a == null ? null : a.inSettlement()
    if ((s == null && !RULES.ownLand) || me == null || a == null || a.faction == null || a.faction.id != me.id || !eligible(u)) return null
    local sig = n + "," + u.experience + "," + me.money + "," + (s == null ? "field" + a.regionId : s.index + "," + s.siegeCount) + "," + I().quarter() + (RULES.nextTurn && waiting(u) != null ? ",ordered" : "") + (RULES.people > 0 && s != null ? "," + s.population : "")
    if (!(u.index in seen) || seen[u.index].sig != sig) {
        local best = null
        foreach (c in choices(me, s, u)) if (c.why == "") { best = c; break }
        seen[u.index] <- { sig = sig, mark = best == null ? null : { text = "^", colour = 0xFFFFC83C,
            tip = ["Can become " + shown(best.t), compared(u.type, best.t), best.cost + " florins and " + (RULES.halfChevrons ? "half its" : best.need) + " chevrons. Click to compare."],
            onClick = @() openOn(u) } }
    }
    return seen[u.index].mark
}
// The panels can load before 01_screen_marks.nut, so the mark is put up as soon as that file is there.
local marked = false
local function putMark() {
    if (marked || !("dlvaMarks" in getroottable())) return
    marked = true
    ::dlvaMarks.card("upgrade", cardMark)
}
putMark()
if (!marked) ::events.on("campaignTick", function(...) { if (!marked) putMark() })
::dlva_upgrades_status <- function() { local r = PATHS.len() + " units with paths; " + st().done + " player and " + st().ai + " AI upgrades"; log(r); return r }
log("loaded: " + PATHS.len() + " units with paths")
