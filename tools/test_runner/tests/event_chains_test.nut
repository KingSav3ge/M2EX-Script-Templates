// script/dlva/shared/event_chains.nut: answers have their effects, follow-ups come when due, and a chain runs once.
let W = require("world.world")
let { check, same } = require("world.testing")
let engine = require("world.engine")
let { factionByName } = require("dlva.lib")
require("dlva.shared.event_chains")

let england = factionByName("england")
let { run, done } = engine.store("chains", { run = {}, done = {}, year = {} })
let ends = @(gold) { title = "T", text = "{ruler} of {realm} at {capital}, {ruler}", yes = { gold }, no = {}, ai = 100 }
::dlvaChains.add("test", { start = { factions = ["nobody"] }, first = "one", stages = {
    one = { title = "One in {realm}", text = "?", yes = { gold = -300, loyal = 1, next = [[100, "two"]], wait = 2 }, no = {} }
    two = ends(100)
} })
W.play(1)
let answer = @(stage, yes) engine.handlers.chain[yes ? "accept" : "decline"]({ chain = "test", stage, fid = england.id })

england.money = 1000
let lord = england.characterRecord(2)
lord.loyalty = 10
::dlva_chains_force("test")
answer("one", true)
same("a yes is paid for", england.money, 700)
same("loyalty stops at ten", lord.loyalty, 10)
same("the follow-up is waiting", run["england:test"].stage, "two")

let asked = []
let ask = engine.ask
engine.ask = function(kind, fid, title, body, data) { if (kind == "chain" && data.chain == "test") asked.append(body); else ask(kind, fid, title, body, data) }
let due = run["england:test"].due
foreach (f in engine.quarterFns) f(due - 1)
same("it does not come early", asked.len(), 0)
foreach (f in engine.quarterFns) f(due)
same("it comes when due", asked.len(), 1)
check("every name is filled in", asked[0].indexof("{") == null && asked[0].indexof("null") == null)
foreach (f in engine.quarterFns) f(due + 1)
same("and is asked once", asked.len(), 1)
foreach (f in engine.quarterFns) f(due + 8)
same("a card the game lost is asked again", asked.len(), 2)
answer("two", true)
check("the chain is over", "england:test" in done && !("england:test" in run))

done.$rawdelete("england:test")
england.money = 100
::dlva_chains_force("test")
answer("one", true)
same("a realm that cannot pay gives its no", england.money, 100)
check("and its chain ends there", "england:test" in done)
