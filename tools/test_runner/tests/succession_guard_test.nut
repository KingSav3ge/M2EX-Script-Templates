// script/dlva/shared/succession_guard.nut: a realm with a grown lord gets a leader and an heir.
let W = require("world.world")
let { check, same } = require("world.testing")
let { factionByName } = require("dlva.lib")
let france = factionByName("france"), papacy = factionByName("papal_states")
require("dlva.shared.succession_guard")

let chosen = france.heir?.fullName
W.play(1)
same("an heir who is already there stays", france.heir?.fullName, chosen)

france.d.heir = null          // .d holds the stand-in's own values, past the read-only checks a script meets
if ("heir" in papacy.d) papacy.d.heir = null
W.play(1)
let named = getroottable().TRACE.filter(@(l) l.indexof("setAsHeir") != null || l.indexof("setLeader") != null)
check("a realm without an heir has one named", named.len() > 0)
check("the Papacy is left alone", named.filter(@(l) l.indexof("papal_states") != null).len() == 0)
