// For the files in tests/: check(what, truth) and same(what, got, wanted). Each prints one line that run_tests.py counts.
let show = @(v) v == null ? "null" : typeof v == "array" ? "[" + ", ".join(v.map(@(x) x == null ? "null" : x.tostring())) + "]" : v.tostring()
let check = function(what, truth) { println((truth ? "TEST ok      " : "TEST FAILED  ") + what); return truth }
let same = function(what, got, wanted) { return check(what + (show(got) == show(wanted) ? "" : ": got " + show(got) + ", wanted " + show(wanted)), show(got) == show(wanted)) }
return { check, same }
