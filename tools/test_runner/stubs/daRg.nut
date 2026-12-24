// The interface library, as far as a script needs it to load. Nothing is drawn.
return {
    Color = @(r, g, b, a = 255) (a << 24) | (r << 16) | (g << 8) | b, Picture = @(p) p, Fonts = {},
    sw = @(v) v * 19.2, sh = @(v) v * 10.8, hdpx = @(v) v, flex = @(v = 1) v, vflex = @() 1,
    calc_comp_size = @(_) [1, 1], calc_str_box = @(...) {}, ScrollHandler = @() {}, anim = null, AnimProp = {},
    get_mouse_cursor_pos = @() { x = 0, y = 0 }, set_kb_focus = @(_) null, gui_scene = { getCompAABBbyKey = @(_) null }
}
