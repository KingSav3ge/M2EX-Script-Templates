// The shared helpers in script/dlva/lib.nut. Copy this file to test a script of your own: start the stand-in game,
// require the script, change the game, and check what the script did.
require("world.world")
let { check, same } = require("world.testing")
let lib = require("dlva.lib")
let england = lib.factionByName("england"), france = lib.factionByName("france")

same("a faction is found by its name", england.name, "england")
same("an unknown faction is null", lib.factionByName("atlantis"), null)
check("the player's faction", lib.isPlayer(england) && !lib.isPlayer(france))
same("a number is kept within its limits", [lib.clamp(-3, 0, 10), lib.clamp(4, 0, 10), lib.clamp(12, 0, 10)], [0, 4, 10])

lib.relate(england, france, "war")
check("war is declared both ways", lib.atWar(england, france) && lib.atWar(france, england))
lib.relate(england, france, "peace")
check("and ends in peace", !lib.atWar(england, france))

let gold = france.money
lib.addMoney(france, 250)
same("money arrives", france.money - gold, 250)

let town = lib.towns(france)[0], held = england.settlementCount
check("a town changes hands", lib.give(town, england))
same("and is counted", [town.owner.name, england.settlementCount], ["england", held + 1])

local refused = false
try { england.noSuchMember = 1 } catch (e) { refused = true }
check("a member the game does not have is refused", refused)
getroottable().MISS.clear()       // that last one was on purpose
