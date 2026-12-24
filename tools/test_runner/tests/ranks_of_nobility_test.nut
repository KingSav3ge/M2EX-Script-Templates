// script/dlva/panels/ranks_of_nobility.nut: a lord climbs with years and a seat, and grows restless without one.
let W = require("world.world")
let { check, same } = require("world.testing")
let engine = require("world.engine")
let { factionByName, records, towns } = require("dlva.lib")
W.play(1)
local page = null
let register = ::dlvaUI.kit.register
::dlvaUI.kit.register = function(tab) { page = tab; register(tab) }
require("dlva.panels.ranks_of_nobility")      // after the turn, so that this test keeps the calendar

let france = factionByName("france"), lords = records(france).filter(@(r) !r.isLeader() && r.isMale), list = towns(france)
local year = 1200
let years = function(n) { for (local i = 0; i < n; i++) { year++; foreach (f in engine.quarterFns) f(year * 4) } }
let rank = @(r) ::dlvaRanks.of(france, r)
foreach (t in list) t.d.governor <- null
foreach (r in lords) r.loyalty = 6

years(3)
same("a new lord is a knight", rank(lords[0]), 0)
years(1)
same("three years make him a baron", rank(lords[0]), 1)
years(20)
same("and without a seat he stays one", rank(lords[0]), 1)

let seat = list[0]
seat.d.isCastle = true
seat.d.level = 4
seat.d.governor = lords[0].character
years(1)
same("a town makes him a count", rank(lords[0]), 2)
years(2)
same("a castle a margrave, and a city a duke", rank(lords[0]), 4)
if (list.len() > 1) {
    list[1].d.isCastle = true; list[1].d.level = 4
    list[1].d.governor = lords[1].character
    years(4)
    same("a small realm has one duke", rank(lords[1]), 3)
}
seat.d.governor = null
lords[0].loyalty = 6
years(2)
same("he waits two years for a new seat", lords[0].loyalty, 6)
years(10)
same("then his loyalty falls, but only so far", lords[0].loyalty, 3)

local drawn = "yes"
try { page.draw({ x = 0, y = 0, w = 1100, h = 640 }) } catch (e) { drawn = e }
same("the page can be drawn", drawn, "yes")
