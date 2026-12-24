// script/dlva/shared/vassal_duties.nut: who may be called, against whom, and what an answer costs.
let W = require("world.world")
let { check, same } = require("world.testing")
let engine = require("world.engine")
let { atWar, factionByName, factions, isVassalOf, relate, vassalize } = require("dlva.lib")
require("dlva.shared.vassal_duties")
W.play(1)

let england = factionByName("england"), scotland = factionByName("scotland"), france = factionByName("france"), milan = factionByName("milan")
foreach (a in factions()) foreach (b in factions()) if (a.id < b.id) relate(a, b, "peace")
vassalize(scotland, england)
check("Scotland is England's vassal, not the other way round", isVassalOf(scotland, england) && !isVassalOf(england, scotland))

let cards = []
engine.ask = function(kind, fid, title, body, data) { cards.append({ kind, fid, data, body }) }
local q = 1200 * 4
let season = function() { q++; foreach (f in engine.quarterFns) f(q) }
season()
same("no call in peace", cards.len(), 0)
relate(england, france, "war")
season()
same("the lord is asked", [cards.len(), cards[0].kind, cards[0].fid], [1, "duty_call", england.id])
same("about the right war", [cards[0].data.v, cards[0].data.foe], [scotland.id, france.id])
season()
same("and not every season", cards.len(), 1)

let call = engine.handlers.duty_call, regard = @() ::dlvaGame.regard(scotland, england)
local joined = false, refused = false
for (local i = 0; i < 200 && !(joined && refused); i++) {
    ::dlvaGame.setRegard(scotland, england, 0.0)
    relate(scotland, france, "peace")
    call.accept(cards[0].data)
    if (atWar(scotland, france)) { if (!joined) check("a vassal who joins thinks better of its lord", regard() > 0); joined = true }
    else { if (!refused) check("one who refuses thinks worse of him", regard() < 0); refused = true }
}
check("both answers happen", joined && refused)

relate(scotland, france, "peace")
relate(england, france, "peace")
let mood = regard()
call.accept(cards[0].data)
check("a card about a war that is over does nothing", !atWar(scotland, france) && regard() == mood)

relate(england, france, "war")
vassalize(france, england)
relate(scotland, milan, "alliance")
relate(england, milan, "war")
q += 20; cards.clear()
season()
check("no vassal is called against its ally", cards.filter(@(c) c.data.v == scotland.id && c.data.foe == milan.id).len() == 0)
