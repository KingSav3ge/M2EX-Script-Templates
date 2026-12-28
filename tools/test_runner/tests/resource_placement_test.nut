// resource_placement.nut: placing, moving and removing trade resources, and what is refused.
let W = require("world.world")
let { check, same } = require("world.testing")
let R = getroottable(), set = R.PORT == "medieval2" ? "m2ex" : "rex"
require(set + ".resource_placement")
let map = R.stratMap, london = map.findSettlement("London"), x = london.tileX + 2, y = london.tileY + 2
let region = map.region(map.tile(x, y).regionId)

same("a resource is placed", R.dlva_resource_place("iron", x, y), "ok")
let iron = map.tile(x, y).resource
same("its region's town trades it", iron.settlement?.displayName, region.settlement.displayName)
check("the region is marked with the type", region.hasResourceType(iron.id))
check("a second one on the tile is refused", R.dlva_resource_place("wine", x, y) != "ok")
check("a town's tile is refused", R.dlva_resource_place("iron", london.tileX, london.tileY) != "ok")
check("an unknown type is refused", R.dlva_resource_place("unobtainium", x + 1, y) != "ok")
check("off the map is refused", R.dlva_resource_place("iron", -1, 5) != "ok")
map.tile(x + 3, y).d.isLand = false
check("water is refused", R.dlva_resource_place("iron", x + 3, y) != "ok")
check("slaves are refused on Rome only", (R.dlva_resource_place("slaves", x, y + 2) == "ok") == (set == "m2ex"))
same("it moves", R.dlva_resource_move(x, y, x + 1, y), "ok")
check("the old tile is free, the new one is not", map.tile(x, y).resource == null && map.tile(x + 1, y).resource != null)
same("it is removed", R.dlva_resource_remove(x + 1, y), "ok")
check("the region is no longer marked", !region.hasResourceType(iron.id))
check("nothing is left to remove", R.dlva_resource_remove(x + 1, y) != "ok")
