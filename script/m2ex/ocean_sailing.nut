// ============================================================================
// m2ex/ocean_sailing.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Makes open ocean quicker to cross than coastal water, so that ocean voyages on a large map don't take many turns.
//
// HOW IT WORKS: a ship pays movement points for each sea tile, and the engine keeps one price per kind of water. This
// sets those prices when the campaign map opens. A fleet with troops aboard may only use as many points as the troops
// have, so a higher admiral allowance does nothing for it. A lower price helps every fleet, the AI's too.
// The map has to paint its open ocean as deep sea (128,0,0 in map_ground_types.tga) and its coasts as shallow sea
// (196,0,0).
//
// SETTINGS (DATA): the price of one tile. The engine's own are deep 8 and shallow 4.5. Half the price is twice as
// fast.
//   deep, shallow   a number, or null to leave the engine's price
//
// SETTINGS
//   On or off: "ocean_sailing" in dlva/scripts.nut.
//
// NEEDS
//   dlva/lib.nut (the shared helpers)
//
// CONSOLE
//   sq ::ocean_sailing_info()
//   Log: "[SAIL]".
// ============================================================================
let { logger } = require("dlva.lib")
local PREFIX = "[SAIL] "
local say = logger(PREFIX)
local DATA = {
    deep = 2.25
    shallow = null
}

local function set_price(name, ground, price) {
    if (price == null) return
    if (price <= 0) { say(name + ": the price must be above 0"); return }
    local old = ::game.groundMoveCost(ground)
    if (old == price) return
    if (::game.setGroundMoveCost(ground, price) == true) say(name + ": " + old + " -> " + price)
    else say(name + ": the engine refused the price " + price)
}
local function apply(...) {
    try {
        set_price("deep sea", ::Enum.StrategyGroundType.deepSea, DATA.deep)
        set_price("shallow sea", ::Enum.StrategyGroundType.shallowSea, DATA.shallow)
    } catch (e) { say("sea prices not set: " + e) }
}

::events.on("campaignMapLoaded", apply)
// a script loaded while the map is opening is too late for that first event
apply()

getroottable().ocean_sailing_info <- function() {
    say("deep sea " + ::game.groundMoveCost(::Enum.StrategyGroundType.deepSea)
        + ", shallow sea " + ::game.groundMoveCost(::Enum.StrategyGroundType.shallowSea))
}
say("module loaded")
