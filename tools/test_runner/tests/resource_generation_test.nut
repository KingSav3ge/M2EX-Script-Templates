// resource_generation.nut: finds follow their ground, spacing and limits, and go on over the turns.
let W = require("world.world")
let { check, same } = require("world.testing")
let R = getroottable(), set = R.PORT == "medieval2" ? "m2ex" : "rex", G = R.Enum.StrategyGroundType
require(set + ".resource_generation")
same("without the placement script nothing is made", R.dlva_resource_generate(1), "0 found")
require(set + ".resource_placement")
same("twelve finds", R.dlva_resource_generate(12), "12 found")

let all = [], twice = []
for (local i = 0; i < R.stratMap.regionCount(); i++) {
    let r = R.stratMap.region(i), kinds = {}
    for (local j = 0; j < r.resourceCount; j++) {
        let m = r.resource(j)
        if (m.id in kinds) twice.append(r.name)
        kinds[m.id] <- true
        all.append(m)
    }
}
same("all are on the map", all.len(), 12)
check("no region has the same one twice", twice.len() == 0)
check("each has a town", all.filter(@(m) m.settlement == null).len() == 0)
let ground = @(m) R.stratMap.tile(m.x, m.y).groundType
check("gold and marble lie in hills", all.filter(@(m) (m.displayName == "gold" || m.displayName == "marble") && ground(m) != G.hills).len() == 0)
check("timber and furs lie in woods", all.filter(@(m) (m.displayName == "timber" || m.displayName == "furs") && ground(m) != G.woodland).len() == 0)
check("fish and purple dye lie by the sea", all.filter(@(m) (m.displayName == "fish" || m.displayName == "purple_dye") && !R.stratMap.tile(m.x, m.y).isLandCoast).len() == 0)
local close = 0
foreach (i, a in all) foreach (j, b in all) if (i < j && a.x - b.x < 3 && b.x - a.x < 3 && a.y - b.y < 3 && b.y - a.y < 3) close++
same("none are too close", close, 0)
W.play(80)
let n = R.persistent.dlvaResourceFinds.made.len()
check("more are found over the turns (" + n + ")", n > 12 && n <= 40)
R.dlva_resource_generate(100)
same("the limit holds", R.persistent.dlvaResourceFinds.made.len(), 40)
