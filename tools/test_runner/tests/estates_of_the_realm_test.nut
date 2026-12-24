// script/dlva/panels/estates_of_the_realm.nut: estates follow the crown, and a bad year does not feed itself for ever.
let W = require("world.world")
let { check, same } = require("world.testing")
let engine = require("world.engine")
let { factionByName, records, towns } = require("dlva.lib")
local page = null
let register = ::dlvaUI.kit.register
::dlvaUI.kit.register = function(tab) { page = tab; register(tab) }
require("dlva.panels.estates_of_the_realm")
W.play(1)

let france = factionByName("france"), lords = records(france).filter(@(r) !r.isLeader())
local year = 1200
let years = function(n) { for (local i = 0; i < n; i++) { year++; foreach (f in engine.quarterFns) f(year * 4) } }

foreach (r in lords) r.loyalty = 2
foreach (t in towns(france)) { t.taxLevel = 1; ::dlvaGame.setUnrest(t, 0) }
france.money = 0                     // too poor to meet a demand
years(12)
check("disloyal lords make angry nobles", ::dlvaEstates.get(france, "nobles") <= 30)
same("but the estate drags nobody below its limit", lords.filter(@(r) r.loyalty < 2).len(), 0)
let content = ::dlvaEstates.get(france, "towns")
check("normal taxes leave the towns neither angry nor delighted", content > 30 && content < 70)

foreach (t in towns(france)) t.taxLevel = 0
france.money = 0
years(12)
check("low taxes please them", ::dlvaEstates.get(france, "towns") >= 70)
check("and pay a little", france.money > 0)

let demand = engine.handlers.estate
france.money = 1000
demand.accept({ fid = france.id, estate = "clergy" })
same("a gift is paid for", france.money, 500)
foreach (t in towns(france)) t.taxLevel = 3
demand.accept({ fid = france.id, estate = "towns" })
same("a promise to the towns lowers high taxes", towns(france).filter(@(t) t.taxLevel > 1).len(), 0)
let before = ::dlvaEstates.get(france, "nobles")
france.money = 10
demand.accept({ fid = france.id, estate = "nobles" })
check("an empty treasury costs goodwill, not gold", france.money == 10 && ::dlvaEstates.get(france, "nobles") <= before)

local drawn = "yes"
try { page.draw({ x = 0, y = 0, w = 1100, h = 640 }) } catch (e) { drawn = e }
same("the page can be drawn", drawn, "yes")
