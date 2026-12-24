// The event engine and the panel kit, for a test of a script that uses ::dlvaInc: require("world.engine") before the script.
let set = getroottable().PORT == "medieval2" ? "m2ex" : "rex"
if (set == "rex") require("rex.00_core")
require(set + ".00_panel_kit")
require(set + ".01_event_engine")
require(set + ".02_options")
return ::dlvaInc
