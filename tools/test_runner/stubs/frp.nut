// Watched values that hold a value and tell nobody.
class Value {
    v = null
    constructor(x = null) { this.v = x }
    function get() { return this.v }
    function set(x) { this.v = x }
    function modify(f) { this.v = f(this.v) }
    function subscribe(_) {}
}
return { Watched = @(x = null) Value(x), Computed = @(f) Value(f()) }
