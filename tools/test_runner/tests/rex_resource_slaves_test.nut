// Rome's unseen slaves resource: it takes none of a region's places for finds, and nothing is put on top of it.
let W = require("world.world")
let { check, same } = require("world.testing")
let R = getroottable(), map = R.stratMap
let slaves = {}
for (local i = 0; i < map.regionCount(); i++) {
    let r = map.region(i)
    for (local j = 0; j < r.tileCount; j++) {
        let t = r.tileAt(j)
        if (t == null || (t.x == r.settlementX && t.y == r.settlementY)) continue
        R.game.runConsoleCommand("create_resource", t.x + " " + t.y + " slaves")
        if (r.resourceCount > 0) { slaves[t.x + "," + t.y] <- r; break }
    }
}
same("every region has slaves", slaves.len(), map.regionCount())
require("rex.resource_placement")
require("rex.resource_generation")
let [x, y] = slaves.keys()[0].split(",").map(@(v) v.tointeger())
check("the game shows nothing on their tile", map.tile(x, y).resource == null)
let no = R.dlva_resource_place("iron", x, y)
check("nothing is placed on them: " + no, no.indexof("slaves") != null)
for (local i = 0; i < 12; i++) {       // past the limit for one campaign, to fill the regions
    R.dlva_resource_generate(40); R.persistent.dlvaResourceFinds.made.clear() }
local most = 0, onTop = 0, beside = 0
for (local i = 0; i < map.regionCount(); i++) {
    let r = map.region(i), goods = []
    for (local j = 0; j < r.resourceCount; j++) if (r.resource(j).displayName != "slaves") goods.append(r.resource(j))
    if (goods.len() > most) most = goods.len()
    foreach (m in goods) foreach (k, _ in slaves) {
        let s = k.split(",").map(@(v) v.tointeger()), dx = m.x - s[0], dy = m.y - s[1]
        if (dx == 0 && dy == 0) onTop++
        else if (dx > -3 && dx < 3 && dy > -3 && dy < 3) beside++
    }
}
same("a region gets MAX_PER_REGION goods besides its slaves", most, 4)
same("none lies on slaves", onTop, 0)
check("finds may lie near them (" + beside + ")", beside > 0)
