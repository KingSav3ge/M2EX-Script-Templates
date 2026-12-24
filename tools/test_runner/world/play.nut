// Loads the running game's whole script set through the real loader (modules/00_compat.nut) and plays some turns.
let R = getroottable(), W = require("world.world")
require("modules.00_compat")
W.play(R.TURNS)

let run = @(fn, args) fn.acall([R].extend(typeof args == "array" ? args : [args]))
foreach (name, list in require("world.commands")) {
    if (!(name in R)) continue
    if (name == "dlva_annex_force" && W.by.scotland.settlementCount == 0)      // a vassal must hold land to be annexed
        foreach (t in W.towns) if (t.owner != null && t.owner.settlementCount > 2) { t.changeOwner(W.by.scotland, true); break }
    foreach (a in list) {
        let what = name + "(" + (typeof a == "array" ? ", ".join(a) : a) + ")"
        try println("COMMAND " + what + " = " + run(R[name], a)) catch (e) println("PROBLEM " + what + ": " + e)
    }
}
W.play(6)
foreach (k, f in R) {       // every status command once
    if (typeof k != "string" || typeof f != "function" || !k.startswith("dlva_")) continue
    if (k.indexof("_status") == null && k.indexof("_probe") == null && k.indexof("_list") == null) continue
    let info = f.getfuncinfos()
    try run(f, info.parameters.len() - 1 - info.defparams.len() > 0 ? ["england"] : []) catch (e) println("PROBLEM " + k + ": " + e)
}
