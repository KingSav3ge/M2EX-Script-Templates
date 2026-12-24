// ============================================================================
// dlva/shared/event_chains.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Branching events. A choice can open a follow-up some seasons later, and which one comes depends on the choice and
// on chance. Each realm runs a chain once. The player gets accept / decline cards; other realms answer by themselves.
//
// NOT YET TESTED IN A FULL CAMPAIGN. It compiles and runs in tools/test_runner; try it on a save you can lose.
//
// SETTINGS
//   On or off: "event_chains" in dlva/scripts.nut.
//   CHAINS, one entry for each chain:
//     start    { from, to (years; leave out for any time), chance (in 100, each year), factions (leave out for every
//              realm), minTowns, player = true (only the player gets it) }
//     first    the name of the first stage
//     stages   { <name> = { title, text, yes = <answer>, no = <answer>, ai (in 100: another realm says yes; 50) } }
//   An answer, every part optional:
//     gold     florins, or less than 0 to pay. A realm that cannot pay for a yes gives its no.
//     loyal    loyalty of every lord       piety   piety of the ruler (Medieval II)
//     calm     unrest in the capital: more than 0 calms it, less than 0 stirs it
//     news     a line for the chronicle
//     next     [[chance in 100, "stage"], ...]: one roll picks at most one of them; none, and the chain ends
//     wait     quarter years before the next stage (4)
//   Titles, texts and news may use {realm}, {ruler} and {capital}.
//   A script of your own can add chains: require("dlva.shared.event_chains"), then ::dlvaChains.add("name", { ... }).
//
// NEEDS
//   dlva/lib.nut (the shared helpers), ::dlvaInc (01_event_engine) for the cards, the chronicle and the clock
//
// ON ROME
//   Piety is left out. The example chains are Medieval II ones: replace them with your Rome campaign's.
//
// CONSOLE
//   sq ::dlva_chains_status()   sq ::dlva_chains_force("comet")   (test saves only)
//   Log: "[CHAINS]". State: ::persistent.dlvaInc.ns.chains.
// ============================================================================
require("dlva.game_core")
let { addMoney, alive, capitalOf, catcher, clamp, displayName, factionById, factions, isPlayer, isRebel, logger, money } = require("dlva.lib")
let { playerFaction, records, roll100, switchedOn, townName } = require("dlva.lib")
local log = logger("[CHAINS] ")
local missed = catcher("[CHAINS] ")
local ROME = ::dlvaGame.port == "romans"

local CFG = {
    perYear = 1          // chains a realm may start in one year
    wait = 4             // quarter years to the next stage, when an answer does not say
    askAgain = 8         // a card the game lost is raised again after this many quarter years
}

// ======================================================================== MODDER DATA
// Three chains any realm can meet, then five dated ones from the base campaign.
local CHAINS = {
    disputed_will = {
        start = { chance = 4, minTowns = 2 }, first = "will",
        stages = {
            will = { title = "A disputed will", ai = 50,
                text = "A great lord of {realm} has died and left his lands to the Church, passing over his nephews. The bishops ask {ruler} to uphold the will; the kin ask the crown to set it aside.\n\nAccept: uphold the will. The Church is pleased; the lords think the crown takes their lands lightly.\nDecline: give the lands to the kin.",
                yes = { piety = 1, loyal = -1, news = "The crown of {realm} upheld a lord's will in favour of the Church.", next = [[40, "kin_rise"]] },
                no = { piety = -1, loyal = 1, news = "The crown of {realm} gave a dead lord's lands to his kin, against his will.", next = [[50, "bishop_appeal"]] } },
            kin_rise = { title = "The nephews take up arms", ai = 60,
                text = "The passed-over nephews have gathered men near {capital} and demand their inheritance.\n\nAccept: buy them off with 600 florins.\nDecline: refuse them, and let the unrest run its course.",
                yes = { gold = -600, calm = 1, news = "The crown of {realm} paid off the disinherited nephews." },
                no = { calm = -3, loyal = -1, news = "The disinherited nephews raised unrest near {capital}." } },
            bishop_appeal = { title = "The bishop appeals", ai = 40,
                text = "The bishop whose church lost the bequest has appealed over the crown's head, and preaches against {ruler}.\n\nAccept: make amends with a gift of 400 florins.\nDecline: let him preach.",
                yes = { gold = -400, piety = 1, news = "The crown of {realm} made amends to the Church over a disputed will." },
                no = { calm = -2, piety = -1, news = "A bishop preaches against the crown of {realm} over a disputed will." } }
        }
    },
    merchant_charter = {
        start = { chance = 4, minTowns = 3 }, first = "charter",
        stages = {
            charter = { title = "The merchants ask for a charter", ai = 60,
                text = "The merchants of {capital} offer 300 florins for a charter: their own court, and freedom from some tolls.\n\nAccept: grant the charter.\nDecline: keep the tolls.",
                yes = { gold = 300, calm = 1, news = "The crown granted the merchants of {capital} a charter.", next = [[60, "guild_grows"], [40, "guild_bold"]], wait = 6 },
                no = { calm = -1, news = "The crown refused the merchants of {capital} a charter." } },
            guild_grows = { title = "The chartered town thrives", ai = 80,
                text = "Trade in {capital} has grown under the charter. The merchants offer the crown 800 florins. The lords dislike a crown in debt to shopkeepers.\n\nAccept: take the money.\nDecline: thank them and refuse.",
                yes = { gold = 800, loyal = -1, news = "The merchants of {capital} gave the crown 800 florins." },
                no = { calm = 1 } },
            guild_bold = { title = "The guild oversteps", ai = 50,
                text = "The chartered merchants of {capital} now refuse a levy, saying their charter frees them of it.\n\nAccept: let it pass, and lose 200 florins.\nDecline: enforce the levy and take 500 florins, at the cost of unrest.",
                yes = { gold = -200, calm = 1, news = "The crown let the merchants of {capital} refuse a levy." },
                no = { gold = 500, calm = -2, news = "The crown enforced a levy on the merchants of {capital}." } }
        }
    },
    comet = {
        start = { chance = 2 }, first = "seen",
        stages = {
            seen = { title = "A star with a tail", ai = 70,
                text = "A comet hangs over {realm}. Preachers call it a warning, and the people are afraid.\n\nAccept: order processions and alms, for 200 florins.\nDecline: let it pass.",
                yes = { gold = -200, calm = 2, piety = 1, news = "Processions were held in {realm} when the comet was seen." },
                no = { news = "A comet was seen over {realm}.", next = [[35, "panic"]], wait = 2 } },
            panic = { title = "Fear spreads", ai = 70,
                text = "The comet's warning has run through the towns. Some say the crown has brought it on them.\n\nAccept: give alms now, for 400 florins.\nDecline: wait for it to pass.",
                yes = { gold = -400, calm = 2, news = "The crown of {realm} calmed the fear that followed the comet." },
                no = { calm = -2, piety = -1, news = "Fear followed the comet in {realm}." } }
        }
    },
    great_survey = {
        start = { from = 1085, to = 1090, chance = 50, factions = ["england"] }, first = "survey",
        stages = {
            survey = { title = "A survey of the realm", ai = 80,
                text = "{ruler} could send clerks to every shire to write down who holds what land, how many ploughs it has, and what it is worth. It would cost 500 florins, and no lord likes to be counted.\n\nAccept: send the clerks.\nDecline: leave the lords their secrets.",
                yes = { gold = -500, loyal = -1, news = "Clerks were sent to every shire of {realm} to write down its wealth.", next = [[75, "survey_done"], [25, "survey_riot"]], wait = 4 },
                no = { loyal = 1 } },
            survey_done = { title = "The great book is finished", ai = 60,
                text = "The survey is bound in a great book. It shows many lands that pay less than they owe.\n\nAccept: claim what is owed, 1500 florins.\nDecline: claim only the largest debts, 700 florins, and keep the lords content.",
                yes = { gold = 1500, loyal = -1, news = "The crown of {realm} claimed what its great survey showed was owed." },
                no = { gold = 700, loyal = 1, news = "The crown of {realm} used its great survey with a light hand." } },
            survey_riot = { title = "The clerks are driven out", ai = 50,
                text = "Villagers have beaten the crown's clerks and burned their rolls.\n\nAccept: punish the villages.\nDecline: let the survey drop.",
                yes = { gold = 300, calm = -2, news = "The crown of {realm} punished the villages that drove out its clerks." },
                no = { calm = 1, news = "The great survey of {realm} was left unfinished." } }
        }
    },
    investiture = {
        start = { from = 1080, to = 1105, chance = 30, factions = ["hre"], minTowns = 2 }, first = "quarrel",
        stages = {
            quarrel = { title = "Who makes a bishop?", ai = 60,
                text = "The Pope forbids any layman to give a bishop his ring and staff. The bishops of {realm} hold cities and castles from the crown, and {ruler} has always chosen them.\n\nAccept: go on choosing your own bishops.\nDecline: give way to the Pope.",
                yes = { piety = -1, calm = 1, news = "{ruler} went on naming the bishops of {realm} against the Pope's word.", next = [[60, "lords_waver"], [40, "settlement"]], wait = 8 },
                no = { piety = 1, loyal = -1, news = "{ruler} gave up the naming of bishops in {realm}." } },
            lords_waver = { title = "The princes waver", ai = 50,
                text = "The quarrel with the Pope gives the great princes a reason to disobey. They will be quiet if they are paid, or if the crown makes its peace.\n\nAccept: pay the princes 800 florins.\nDecline: do penance and make peace with the Pope.",
                yes = { gold = -800, loyal = 1, news = "The crown of {realm} bought the peace of its princes.", next = [[60, "settlement"]], wait = 8 },
                no = { piety = 2, loyal = -1, news = "{ruler} did penance to end the quarrel over the bishops." } },
            settlement = { title = "A settlement on the bishops", ai = 80,
                text = "Both sides are tired. The Church would choose the bishop and give him ring and staff, and the crown would give him his lands.\n\nAccept: agree to share.\nDecline: hold out.",
                yes = { piety = 1, calm = 2, loyal = 1, news = "Crown and Church in {realm} agreed how a bishop is made." },
                no = { piety = -1, calm = -1 } }
        }
    },
    exiled_champion = {
        start = { from = 1081, to = 1095, chance = 30, factions = ["spain"] }, first = "raid",
        stages = {
            raid = { title = "A champion out of favour", ai = 60,
                text = "A famous knight of {realm} has raided a neighbour who pays the crown tribute, without leave. His rivals at court ask for his exile.\n\nAccept: exile him.\nDecline: fine him and keep him.",
                yes = { loyal = 1, news = "{ruler} sent the best knight of {realm} into exile.", next = [[70, "sword_for_hire"]], wait = 8 },
                no = { gold = 200, loyal = -1, news = "{ruler} kept a knight whom the court of {realm} wanted gone." } },
            sword_for_hire = { title = "The exile makes his name", ai = 70,
                text = "The exiled knight has won battle after battle for a Moorish prince. He offers to come home if his lands are given back.\n\nAccept: give back his lands and 600 florins, and have him at your side.\nDecline: leave him in exile.",
                yes = { gold = -600, loyal = 1, calm = 1, news = "{realm} called its exiled champion home." },
                no = { news = "The exiled champion of {realm} stayed abroad and took a city for himself." } }
        }
    },
    the_commune = {
        start = { from = 1085, to = 1160, chance = 6, factions = ["milan", "venice", "sicily"], minTowns = 2 }, first = "oath",
        stages = {
            oath = { title = "The citizens swear an oath", ai = 50,
                text = "The citizens of {capital} have sworn to stand by one another and to choose their own consuls. They ask the ruler to accept it.\n\nAccept: accept the commune.\nDecline: forbid it.",
                yes = { calm = 2, loyal = -1, news = "{capital} was allowed to choose its own consuls.", next = [[60, "commune_militia"]], wait = 8 },
                no = { calm = -2, loyal = 1, news = "The commune of {capital} was forbidden.", next = [[50, "commune_returns"]], wait = 6 } },
            commune_militia = { title = "The commune offers money for its walls", ai = 70,
                text = "The commune of {capital} will pay 600 florins if it may keep its own walls and gates.\n\nAccept: take the money.\nDecline: the walls are yours alone.",
                yes = { gold = 600, news = "The commune of {capital} keeps its own walls." },
                no = { calm = -1, loyal = 1 } },
            commune_returns = { title = "The oath is sworn again", ai = 60,
                text = "The forbidden commune of {capital} has met again by night, and this time the craftsmen are with it.\n\nAccept: give way.\nDecline: arrest its leaders.",
                yes = { calm = 2, news = "{capital} won its commune at the second try." },
                no = { calm = -3, loyal = 1, news = "The leaders of the commune of {capital} were arrested." } }
        }
    },
    hired_axes = {
        start = { from = 1081, to = 1120, chance = 25, factions = ["byzantium"] }, first = "exiles",
        stages = {
            exiles = { title = "Exiles from the north", ai = 70,
                text = "Warriors who lost their lands in the north have come to {capital} by ship. They offer their axes to {ruler} for pay.\n\nAccept: take them into the guard for 500 florins.\nDecline: send them on their way.",
                yes = { gold = -500, loyal = 1, news = "Exiles from the north joined the guard at {capital}.", next = [[50, "guard_pay"]], wait = 8 },
                no = { calm = -1 } },
            guard_pay = { title = "The guard asks for its gift", ai = 70,
                text = "The guard says a ruler who values it gives it gold at every feast. The treasurer says it is paid enough.\n\nAccept: give the guard 400 florins.\nDecline: refuse.",
                yes = { gold = -400, calm = 1, news = "{ruler} was generous to the guard." },
                no = { loyal = -1, calm = -1, news = "The guard at {capital} grumbles over its pay." } }
        }
    }
}
// ==================================================================== end of MODDER DATA

::dlvaChains <- { function add(id, chain) { CHAINS[id] <- chain } }

let WAITING = -1         // a stage whose card is out, instead of the quarter it is due
local function I() { return ::dlvaInc }
local function store() { return I().store("chains", { run = {}, done = {}, year = {} }) }
local function part(t, key, other) { return key in t ? t[key] : other }

local function fill(text, f) {
    local ruler = f.leader, seat = capitalOf(f)
    local words = { realm = displayName(f), ruler = ruler == null ? "the ruler" : ruler.shortName, capital = seat == null ? "the capital" : townName(seat) }
    foreach (word, value in words) text = value.join(text.split("{" + word + "}"))
    return text
}
local function apply(f, a) {
    addMoney(f, part(a, "gold", 0))
    local loyal = part(a, "loyal", 0), calm = part(a, "calm", 0), piety = part(a, "piety", 0)
    if (loyal != 0) foreach (r in records(f)) {
        try { if (r.isAlive && r.isMale && !r.isChild && !r.isLeader()) r.loyalty = clamp(r.loyalty + loyal, 0, 10) } catch (e) { missed(e) }
    }
    local seat = capitalOf(f)
    if (calm != 0 && seat != null) ::dlvaGame.addUnrest(seat, -calm)
    if (piety != 0 && !ROME && f.leader != null) f.leader.piety = clamp(f.leader.piety + piety, 0, 10)
    if ("news" in a) I().chronicle(fill(a.news, f))
}
local function pickNext(a) {
    if (!("next" in a)) return null
    local roll = roll100(), sum = 0
    foreach (n in a.next) { sum += n[0]; if (roll < sum) return n[1] }
    return null
}
// Puts one stage in front of a realm. Another realm answers at once, so the record is written first.
local function raise(f, id, stage, q) {
    local s = CHAINS[id].stages[stage]
    store().run[f.name + ":" + id] <- { fid = f.id, chain = id, stage = stage, due = WAITING, asked = q }
    I().ask("chain", f.id, fill(s.title, f), fill(s.text, f), { chain = id, stage = stage, fid = f.id })
}
local function answer(d, yes) {
    local f = factionById(d.fid)
    if (f == null || !alive(f) || !(d.chain in CHAINS) || !(d.stage in CHAINS[d.chain].stages)) return
    local stages = CHAINS[d.chain].stages, s = stages[d.stage], a = yes ? s.yes : s.no, price = -part(a, "gold", 0)
    if (yes && price > 0 && money(f) < price) {
        a = s.no
        if (isPlayer(f)) I().news("The treasury is short", "There were not " + price + " florins for it, so the answer was no.", [f.id])
    }
    apply(f, a)
    local S = store(), key = f.name + ":" + d.chain, next = pickNext(a)
    if (next != null && !(next in stages)) { log(d.chain + " has no stage " + next); next = null }
    if (next != null) S.run[key] <- { fid = f.id, chain = d.chain, stage = next, due = I().quarter() + part(a, "wait", CFG.wait), asked = -1 }
    else {
        if (key in S.run) S.run.$rawdelete(key)
        S.done[key] <- I().quarter()
    }
    log(key + "/" + d.stage + ": " + (yes ? "yes" : "no") + (next == null ? ", the end" : ", next " + next))
}
I().handle("chain", {
    function accept(d) { answer(d, true) },
    function decline(d) { answer(d, false) },
    function ai(d) { return roll100() < part(CHAINS[d.chain].stages[d.stage], "ai", 50) }
})

local function fits(f, s, year) {
    if (year < part(s, "from", year) || year > part(s, "to", year) || f.settlementCount < part(s, "minTowns", 1)) return false
    if (part(s, "player", false) && !isPlayer(f)) return false
    local names = part(s, "factions", [])
    return names.len() == 0 || names.indexof(f.name) != null
}
local function season(q) {
    if (!switchedOn("chains")) return
    local S = store(), year = q / 4, due = []
    foreach (key, r in S.run) if (r.due == WAITING ? q - r.asked >= CFG.askAgain : q >= r.due) due.append(key)
    foreach (key in due) {
        local r = S.run[key], f = factionById(r.fid)
        S.run.$rawdelete(key)
        if (alive(f) && r.chain in CHAINS && r.stage in CHAINS[r.chain].stages) raise(f, r.chain, r.stage, q)
    }
    local ids = CHAINS.keys()
    ids.sort()
    foreach (f in factions()) {
        if (!alive(f) || isRebel(f) || part(S.year, f.name, -1) == year) continue
        S.year[f.name] <- year
        local started = 0
        foreach (id in ids) {
            if (started >= CFG.perYear) break
            local key = f.name + ":" + id, start = CHAINS[id].start
            if (key in S.done || key in S.run || !fits(f, start, year) || roll100() >= part(start, "chance", 100)) continue
            raise(f, id, CHAINS[id].first, q)
            started++
        }
    }
}
I().onQuarter(function(q) { try { season(q) } catch (e) { log("season: " + e) } })

::dlva_chains_status <- function() {
    local S = store(), text = CHAINS.len() + " chains, " + S.run.len() + " running, " + S.done.len() + " finished"
    foreach (key, r in S.run) log("  " + key + "/" + r.stage + (r.due == WAITING ? ", waiting for an answer" : ", due " + I().label(r.due)))
    log(text)
    return text
}
::dlva_chains_force <- function(id) {
    local f = playerFaction()
    if (f == null || !(id in CHAINS)) return "no such chain"
    raise(f, id, CHAINS[id].first, I().quarter())
    return "queued: end the turn"
}
log("loaded")
