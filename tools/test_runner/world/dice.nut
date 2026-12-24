// Every script's dice. The same seed gives the same game, and half the rolls come out low so that rare events happen.
let o = {}
foreach (k, v in require("math")) o[k] <- v
local s = getroottable().SEED
o.rand <- function() {
    s = (s * 1103515245 + 12345) & 0x7FFFFFFF
    let v = (s >> 8) & 0x7FFF
    return (s >> 24) % 2 == 0 ? (v / 100) * 100 + v % 4 : v
}
o.srand <- @(_) null
return o
