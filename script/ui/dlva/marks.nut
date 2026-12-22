// ############################################################################
// ui/dlva/marks.nut - draws the marks of script/m2ex/01_screen_marks.nut over the campaign screen.
// By KingSav3ge (T!DEMARCH Studios). MIT licence.
//
// Loaded by the UI framework through ::dlvaUIReg.window("marks", ...). All decisions are in
// 01_screen_marks.nut; this file only looks up the cursor and draws.
// ############################################################################

let { sw, sh, get_mouse_cursor_pos, gui_scene } = require("daRg")
let { Watched } = require("frp")
let { Behaviors } = require("ui.lib")
let theme = require("ui.dlva.theme")
let w = require("ui.dlva.widgets")
let game = require("ui.dlva.game")
let input = require("ui.dlva.input")

let px = theme.px
let least = @(a, b) a < b ? a : b
const EVERY = 6 // frames between two looks at the cards and the map

// Where the HD screen draws its unit cards: [{ unit, r = [x, y, w, h] }]. Null when it has none, so the caller can ask
// the game for its own cards. The list is empty while another tab covers them.
function shownCards() {
  local hd = null
  try {
    hd = require("ui.rack").rack.get().entries
  }
  catch (_e) {}
  if (hd == null || hd.len() == 0)
    return null
  let box = gui_scene.getCompAABBbyKey("unitRack")
  let out = []
  if (box == null)
    return out
  foreach (e in hd) {
    let b = gui_scene.getCompAABBbyKey(e.id)
    if (b != null && b.r > b.l && b.l >= box.l - 1 && b.r <= box.r + 1 && b.t >= box.t - 1 && b.b <= box.b + 1)
      out.append({ unit = e.unit, r = [b.l, b.t, b.r - b.l, b.b - b.t] })
  }
  return out
}

return function(M) {
  M._shown = shownCards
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
  // Over a card the box stands clear of the game's own tip, which opens at the top of the cards.
  function aboveCards(p, y) {
    foreach (c in M._rack)
      if (p.x >= c.r[0] && p.x < c.r[0] + c.r[2] && p.y >= c.r[1] && p.y < c.r[1] + c.r[3])
        return c.r[1] - px(40)
    return y
  }
  function point() {
    let p = get_mouse_cursor_pos()
    local lines = mapLines, top = p.y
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
        if (more.len() > 0) {
          lines = more
          top = aboveCards(p, top)
        }
      }
    }
    else if (M._aim != null)
      M.aim(null)
    let tips = [] // a card can carry several marks: the box shows what each of them says
    foreach (m in marks.get())
      if (m.tip.len() > 0 && p.x >= m.x && p.x < m.x + m.w && p.y >= m.y && p.y < m.y + m.h)
        tips.extend(m.tip)
    if (tips.len() > 0) {
      lines = tips
      top = aboveCards(p, top)
    }
    let sig = lines.len() == 0 ? "" : $"{p.x},{p.y},{"/".join(lines)}"
    if (sig == boxSig)
      return
    boxSig = sig
    box.set(lines.len() == 0 ? null : { x = p.x, y = top, lines })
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
