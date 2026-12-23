// ============================================================================
// dlva/errors.nut
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Log lines and caught errors, for every script. Scripts get these from dlva/lib.nut; only the core files that
// lib.nut itself builds on (game_core, the panel kit) ask for this file directly.
//
// SETTINGS
//   VERBOSE: true prints every caught error once. false prints only the ones that name something the engine does
//   not have, and counts the rest.
//
// CONSOLE
//   sq ::dlva_missed()   every error a script caught, and how often
// ============================================================================
local VERBOSE = false

local function logger(prefix) { return function(m) { println(prefix + m) } }

local MISSED = {}                 // prefix + error -> how often
// The function to call in a catch block. Each different error is printed once, then only counted.
local function catcher(prefix) {
    return function(e) {
        local text = e == null ? "null" : e.tostring(), key = prefix + text
        if (key in MISSED) { MISSED[key]++; return }
        MISSED[key] <- 1
        if (VERBOSE || text.indexof("does not exist") != null) println(prefix + "error: " + text)
    }
}
::dlva_missed <- function() {
    local keys = MISSED.keys()
    keys.sort()
    foreach (k in keys) println(k + "  x" + MISSED[k])
    return keys.len() + " different errors caught"
}
// A log line that is printed once per key.
local function warner(prefix) {
    local seen = {}
    return function(key, m) { if (key in seen) return; seen[key] <- true; println(prefix + m) }
}

return { logger, catcher, warner }
