// ############################################################################
// ui/dlva/marks.nut - draws the marks of script/m2ex/01_screen_marks.nut over the campaign screen.
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Loaded by the UI framework through ::dlvaUIReg.window("marks", ...). All decisions are in
// 01_screen_marks.nut; this file only looks up the cursor and draws.
// ############################################################################

let { sw, sh, get_mouse_cursor_pos } = require("daRg")
let { Watched } = require("frp")
let { Behaviors } = require("ui.lib")
let theme = require("ui.dlva.theme")
let w = require("ui.dlva.widgets")
let game = require("ui.dlva.game")
let input = require("ui.dlva.input")

let px = theme.px
let least = @(a, b) a < b ? a : b
const EVERY = 6 // frames between two looks at the cards and the map

return function(M) {
  let marks = Watched([])
  let buttons = Watched([])
  let box = Watched(null) // { x, y, lines }
  local frame = 0
  local markSig = ""
  local buttonSig = ""
  local boxSig = ""
  local mapLines = []
  local cards = null // the card manager, while the campaign map is up

  function manager() {
    try {
      return require("game.ui").cardManager()
    }
    catch (_e) {
      return null
    }
  }
  function look() {
    let on = game.campaignMap()
    let cm = on ? manager() : null
    cards = cm
    M.ticks()
    let found = M.cards(cm)
    local sig = ""
    foreach (m in found)
      sig += $"{m.id},{m.x},{m.y},{m.w},{m.h},{m.shift},{m.text},{m.colour},{"/".join(m.tip)};"
    if (sig != markSig) {
      markSig = sig
      marks.set(found)
    }
    let row = M.buttons(cm)
    sig = ""
    foreach (b in row)
      sig += $"{b.id},{b.x},{b.y},{b.text};"
    if (sig != buttonSig) {
      buttonSig = sig
      buttons.set(row)
    }
    mapLines = []
    if (cm == null || M._tiles.len() == 0 || M._aim != null)
      return
    try {
      let army = cm.selectedArmy
      if (army != null)
        mapLines = M.lines(::stratMap.hoveredTile(), army)
    }
    catch (_e) {}
  }
  function hovered() {
    try {
      return ::stratMap.hoveredTile()
    }
    catch (_e) {
      return null
    }
  }
  function point() {
    let p = get_mouse_cursor_pos()
    local lines = mapLines
    if (cards != null) {
      foreach (id, k in M._keys)
        if (input.chord(k.keys)) {
          M.press(id)
          break // the function may have changed the table
        }
      if (M._aim != null) {
        if (input.keyPressed("escape"))
          M.aim(null)
        else
          lines = M.aimAt(hovered(), input.mouseClicked("left"))
      }
      if (M._hints.len() > 0) {
        let more = M.hints({ alt = input.alt(), unit = M.unitAt(p.x, p.y), cm = cards, copy = input.copy })
        if (more.len() > 0)
          lines = more
      }
    }
    else if (M._aim != null)
      M.aim(null)
    foreach (m in marks.get())
      if (m.tip.len() > 0 && p.x >= m.x && p.x < m.x + m.w && p.y >= m.y && p.y < m.y + m.h) {
        lines = m.tip
        break
      }
    let sig = lines.len() == 0 ? "" : $"{p.x},{p.y},{"/".join(lines)}"
    if (sig == boxSig)
      return
    boxSig = sig
    box.set(lines.len() == 0 ? null : { x = p.x, y = p.y, lines })
  }

  let poller = {
    behavior = Behaviors.RtPropUpdate
    update = function() {
      if (frame++ % EVERY == 0)
        look()
      point()
      return {}
    }
  }
  let cardMarks = @() {
    watch = marks
    size = [sw(100), sh(100)]
    children = marks.get().map(@(m) {
      rendObj = ROBJ_TEXT
      pos = [m.x + px(3) + m.shift * px(14), m.y + px(1)]
      text = m.text
      color = m.colour
      fontSize = px(20)
      fontFx = FFT_SHADOW
      fontFxColor = 0xFF000000
    }.__update(m.onClick == null ? {} : { behavior = Behaviors.Button, onClick = @(...) m.onClick() }))
  }
  let cardButtons = @() {
    watch = buttons
    size = [sw(100), sh(100)]
    children = buttons.get().map(@(b, i) {
      pos = [b.x + i * px(70), b.y - px(24)]
      children = w.smallButton(b.text, b.onClick, { tip = b.tip, width = 64 })
    })
  }
  let tip = function() {
    let t = theme.get()
    let b = box.get()
    if (b == null)
      return { watch = box }
    let high = px(24) * b.lines.len() + px(20)
    return {
      watch = box
      size = [sw(100), sh(100)]
      children = {
        rendObj = ROBJ_BOX
        pos = [least(b.x + px(16), sw(100) - px(340)), b.y > high ? b.y - high : 0]
        zOrder = 97
        fillColor = t.colour.popup
        borderColor = t.colour.border
        borderWidth = px(1)
        borderRadius = px(t.metric.rounding)
        padding = px(t.metric.tooltipPad)
        flow = FLOW_VERTICAL
        gap = px(2)
        children = b.lines.map(@(l) w.paragraph(l, { width = 320 }))
      }
    }
  }
  return {
    size = [sw(100), sh(100)]
    children = [poller, cardMarks, cardButtons, tip]
  }
}
