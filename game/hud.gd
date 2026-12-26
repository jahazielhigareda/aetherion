extends Control
# HUD temático: marcos de pixel-art con bordes detallados, tarjeta de estado,
# panel de ambiente y aviso emergente.

const TEX_FRAME = preload("res://assets/ui/frame.png")
const TEX_RIBBON = preload("res://assets/ui/ribbon.png")
const TEX_BAR_BG = preload("res://assets/ui/bar_bg.png")
const TEX_BAR_FILL = preload("res://assets/ui/bar_fill.png")
const Texts = preload("res://texts.gd")
const Neighbors = preload("res://neighbors.gd")

const TUTORIAL_CARD := Rect2(18.0, 186.0, 356.0, 176.0)
const TUTORIAL_DEMO := Rect2(18.0, 374.0, 356.0, 232.0)
const AMBER_CARD := Rect2(18.0, 486.0, 356.0, 108.0)
const TOUR_PANEL := Rect2(170.0, 54.0, 940.0, 612.0)
const MINIMAP_W := 276.0
const MINIMAP_H := 244.0
const TOUR_STAGE := Rect2(214.0, 150.0, 852.0, 296.0)
const BOND_COLORS := [Color("f4d696"), Color("8fe08a"), Color("ff8a5c"), Color("7cc4ff"), Color("c9a2ff"), Color("9ce8ec"), Color("8a7a9c")]
const C_CREAM := Color("f2e6c8")
const C_MUTED := Color("b8ae94")
const C_GOLD := Color("ca9c52")
const C_GOLD_L := Color("f4d696")
const C_GOLD_XL := Color("fff2ce")
const C_TEAL := Color("9ce8ec")
const C_OUTLINE := Color("0a0d14")
const C_DIM := Color("b8ae94")

var combat = null
var title := "Aventurero"
var env_title := ""
var env_lines: Array = []
var debug_line := ""
var look_lines: Array = []
var controls: Array = []
var near_hint := ""
var tutorial_step := -1
var tutorial_count := 0
var tutorial_flash := 0.0
var tutorial_skip_hover := false
var tutorial_pointer: Dictionary = {}
var tutorial_tour := -1
var tutorial_tour_count := 0
var tutorial_tour_t := 0.0
var tutorial_tour_hover := ""
var amber_card_visible := false
var amber_tip := ""
var amber_pointer: Dictionary = {}
# Fase D: minimapa de Valdoria (estado ya sincronizado del anfitrión).
var minimap_visible := false
var minimap_icons: Array = []
var minimap_player := Vector2.ZERO
var minimap_dir := Vector2(0.0, 1.0)
# Fase E: minimapa de la ciudad rehecha (8 barrios, canal, puentes, portales y 25 casas visitables).
var minimap_new := false
var minimap_bounds_override := Rect2()
var minimap_city: Dictionary = {}
var minimap_district_name := ""
var _static_vp: SubViewport = null
var _static_layer: Control = null
var _static_key := ""

var font: Font
var sb_frame: StyleBoxTexture
var sb_ribbon: StyleBoxTexture
var sb_bar_bg: StyleBoxTexture
var sb_bar_fill: StyleBoxTexture
var icon_cache := {}


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    font = ThemeDB.fallback_font
    sb_frame = make_box(TEX_FRAME, 24, 24, 24, 24, 1, 1)
    sb_ribbon = make_box(TEX_RIBBON, 14, 10, 14, 10, 1, 0)
    sb_bar_bg = make_box(TEX_BAR_BG, 7, 6, 7, 6, 0, 0)
    sb_bar_fill = make_box(TEX_BAR_FILL, 4, 0, 4, 0, 0, 0)


func make_box(tex: Texture2D, l: int, t: int, r: int, b: int, tile_h: int, tile_v: int) -> StyleBoxTexture:
    var sb := StyleBoxTexture.new()
    sb.texture = tex
    sb.texture_margin_left = l
    sb.texture_margin_right = r
    sb.texture_margin_top = t
    sb.texture_margin_bottom = b
    if tile_h == 1:
        sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
    if tile_v == 1:
        sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
    return sb


func icon_tex(n: String) -> Texture2D:
    if not icon_cache.has(n):
        var path := "res://assets/ui/%s.png" % n
        icon_cache[n] = load(path) if ResourceLoader.exists(path) else null
    return icon_cache[n]


func draw_icon(n: String, pos: Vector2, size: float, mod: Color = Color(1, 1, 1, 1)) -> void:
    var tex := icon_tex(n)
    if tex != null:
        draw_texture_rect(tex, Rect2(pos, Vector2(size, size)), false, mod)


func text_left(s: String, x: float, top: float, size: int, col: Color, outline: int = 0) -> float:
    var base := top + font.get_ascent(size)
    if outline > 0:
        draw_string_outline(font, Vector2(x, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(C_OUTLINE.r, C_OUTLINE.g, C_OUTLINE.b, col.a))
    draw_string(font, Vector2(x, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
    return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


func text_right(s: String, right_x: float, top: float, size: int, col: Color, outline: int = 0) -> float:
    var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
    text_left(s, right_x - w, top, size, col, outline)
    return w


func text_center(s: String, center_x: float, top: float, size: int, col: Color, outline: int = 0) -> void:
    var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
    text_left(s, center_x - w * 0.5, top, size, col, outline)


func wrap_lines(lines: Array, width: float, size: int) -> Array:
    var out: Array = []
    for line in lines:
        var words := String(line).split(" ", false)
        var cur := ""
        for w in words:
            var trial := w if cur == "" else cur + " " + w
            if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
                out.append(cur)
                cur = w
            else:
                cur = trial
        out.append(cur)
    return out


func _draw() -> void:
    if combat == null:
        return
    var W := size.x
    var H := size.y
    _draw_static(W, H)
    if minimap_visible:
        if minimap_new:
            _draw_map_player(minimap_player_screen(W, H), minimap_dir)
            draw_rect(minimap_map_rect(W, H), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.6), false, 1.2)
        else:
            draw_minimap(W, H)
    draw_toast(W, H)
    draw_hint(W, H)
    draw_tutorial()
    draw_tutorial_demo()
    draw_tutorial_pointer()
    draw_amber_pointer()
    draw_footer(W, H)
    draw_tutorial_tour()


# ---------- capa estatica cacheada (hud_static.gd en un SubViewport UPDATE_ONCE) ----------
# Tarjeta de estado, panel de ambiente, tarjeta de Ambar, ayuda y minimapa se dibujan una
# sola vez en una textura que solo se renueva cuando cambia su contenido; _draw() pinta esa
# textura (1 llamada) y encima lo animado.

func _static_data(W: float, H: float) -> Dictionary:
    var hp_max := maxf(float(combat.hp_max), 1.0)
    var state := int(combat.state)
    var st_txt := ""
    if state != 0:
        st_txt = "DERRIBADO"
        if state == 2:
            st_txt = "MUERTO · %.1f s" % maxf(0.0, float(combat.state_t))
        elif state == 3:
            st_txt = "REAPARECIENDO"
    var prot := 0.0
    if state == 0 and float(combat.protect_t) > 0.0:
        prot = snappedf(float(combat.protect_t), 0.1)
    var xp_next: int = int(combat.xp_to_next())
    var mm_on := minimap_visible and minimap_new
    var d := {
        "W": W, "H": H,
        "title": title.to_upper(),
        "state": state, "st_txt": st_txt, "prot": prot,
        "hp_txt": "%d / %d" % [int(ceil(combat.hp)), int(combat.hp_max)],
        "ratio_hp": snappedf(clampf(float(combat.hp) / hp_max, 0.0, 1.0), 0.002),
        "atk": int(combat.atk), "def": int(combat.def), "aureus": int(combat.aureus),
        "level": int(combat.level), "xp": float(int(combat.xp)), "xp_next": xp_next,
        "xp_ratio": snappedf(clampf(float(combat.xp) / float(maxi(xp_next, 1)), 0.0, 1.0), 0.002) if xp_next > 0 else 0.0,
        "env_title": env_title, "env_lines": env_lines.duplicate(), "look_lines": look_lines.duplicate(),
        "debug_line": debug_line, "controls": controls.duplicate(),
        "amber_on": amber_card_visible and amber_tip != "", "amber_tip": amber_tip if amber_card_visible else "",
        "mm_on": mm_on,
    }
    if mm_on:
        d["mm_panel"] = minimap_panel_rect(W, H)
        d["mm_rect"] = minimap_map_rect(W, H)
        d["mm_bounds"] = _minimap_bounds()
        d["mm_city_hash"] = hash(minimap_city)
        d["mm_district"] = minimap_district_name
    return d


func _draw_static(W: float, H: float) -> void:
    var d := _static_data(W, H)
    var px := Vector2i(maxi(1, int(round(W))), maxi(1, int(round(H))))
    var key := "%d,%d|%s" % [px.x, px.y, str(d)]
    if key != _static_key or _static_vp == null or _static_vp.size != px:
        if bool(d.get("mm_on", false)):
            d["mm_city"] = minimap_city
        _static_update(d, key, px)
    if _static_vp != null:
        draw_texture_rect(_static_vp.get_texture(), Rect2(Vector2.ZERO, Vector2(px)), false)


func _static_update(d: Dictionary, key: String, px: Vector2i) -> void:
    if _static_vp == null:
        var layer_script = load("res://hud_static.gd")
        _static_vp = SubViewport.new()
        _static_vp.transparent_bg = true
        _static_vp.disable_3d = true
        _static_vp.gui_disable_input = true
        _static_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
        _static_layer = layer_script.new()
        _static_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _static_layer.set("host", self)
        _static_vp.add_child(_static_layer)
        add_child(_static_vp)
    if _static_vp.size != px:
        _static_vp.size = px
    _static_layer.size = Vector2(px)
    _static_layer.call("setup", d)
    _static_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
    _static_key = key





# ---------- minimapa de Valdoria (Fase D) ----------

func minimap_panel_rect(W: float, H: float) -> Rect2:
    return Rect2(W - 18.0 - MINIMAP_W, H - 122.0 - MINIMAP_H, MINIMAP_W, MINIMAP_H)


func _minimap_bounds() -> Rect2:
    if minimap_bounds_override.size.x > 0.0 and minimap_bounds_override.size.y > 0.0:
        return minimap_bounds_override
    return Neighbors.minimap_bounds_rect()


func _map_hex(hex: String, fallback: Color) -> Color:
    var t := hex.strip_edges()
    if t.begins_with("#"):
        t = t.substr(1)
    if t.length() == 6:
        return Color(t)
    return fallback


func minimap_map_rect(W: float, H: float) -> Rect2:
    var pr := minimap_panel_rect(W, H)
    var inner := Rect2(pr.position.x + 14.0, pr.position.y + 34.0, MINIMAP_W - 28.0, 178.0)
    # Ajusta el mapa a la proporción de la ciudad (sin deformarla) y lo centra.
    var b: Rect2 = _minimap_bounds()
    if b.size.x > 0.0 and b.size.y > 0.0:
        var sc: float = minf(inner.size.x / b.size.x, inner.size.y / b.size.y)
        var sz := Vector2(b.size.x * sc, b.size.y * sc)
        return Rect2(inner.position + (inner.size - sz) * 0.5, sz)
    return inner


# Convierte coordenadas del mundo (x, z) a píxeles del mapa, con recorte a los límites.
func minimap_world_to_screen(world_pos: Vector2, W: float, H: float) -> Vector2:
    var b: Rect2 = _minimap_bounds()
    var mr := minimap_map_rect(W, H)
    if b.size.x <= 0.0 or b.size.y <= 0.0:
        return mr.position
    var u := clampf((world_pos.x - b.position.x) / b.size.x, 0.0, 1.0)
    var v := clampf((world_pos.y - b.position.y) / b.size.y, 0.0, 1.0)
    return Vector2(mr.position.x + u * mr.size.x, mr.position.y + v * mr.size.y)


func minimap_world_rect_to_screen(wr: Rect2, W: float, H: float) -> Rect2:
    var a := minimap_world_to_screen(wr.position, W, H)
    var b := minimap_world_to_screen(wr.end, W, H)
    return Rect2(a, b - a)


func minimap_player_screen(W: float, H: float) -> Vector2:
    var b: Rect2 = _minimap_bounds()
    var p := Vector2(clampf(minimap_player.x, b.position.x, b.end.x), clampf(minimap_player.y, b.position.y, b.end.y))
    return minimap_world_to_screen(p, W, H)


func _world_rect2(v) -> Rect2:
    if not (v is Array) or v.size() < 4:
        return Rect2()
    return Rect2(float(v[0]), float(v[1]), float(v[2]) - float(v[0]), float(v[3]) - float(v[1]))


func _draw_map_diamond(c: Vector2, rad: float, col: Color) -> void:
    var d := rad + 2.0
    draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -d), c + Vector2(d, 0.0), c + Vector2(0.0, d), c + Vector2(-d, 0.0)]), C_OUTLINE)
    draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -rad), c + Vector2(rad, 0.0), c + Vector2(0.0, rad), c + Vector2(-rad, 0.0)]), col)
    var q := rad * 0.42
    draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -q), c + Vector2(q, 0.0), c + Vector2(0.0, q), c + Vector2(-q, 0.0)]), Color(C_OUTLINE.r, C_OUTLINE.g, C_OUTLINE.b, 0.45))


func _draw_map_dot(c: Vector2, rad: float, col: Color) -> void:
    draw_circle(c, rad + 1.8, C_OUTLINE)
    draw_circle(c, rad, col)
    draw_circle(c + Vector2(-rad * 0.3, -rad * 0.3), maxf(0.8, rad * 0.28), Color(1.0, 1.0, 1.0, 0.55))


func _draw_map_house(c: Vector2, col: Color, mission: bool) -> void:
    if mission:
        _draw_map_diamond(c, 4.8, col)
    else:
        _draw_map_dot(c, 3.7, col)


func _draw_map_player(c: Vector2, dir: Vector2) -> void:
    var d := dir.normalized() if dir.length() > 0.01 else Vector2(0.0, 1.0)
    var perp := Vector2(-d.y, d.x)
    var tip := c + d * 8.5
    var back := c - d * 4.5
    draw_colored_polygon(PackedVector2Array([tip + d * 2.5, back + perp * 6.0 - d * 2.0, back - perp * 6.0 - d * 2.0]), C_OUTLINE)
    draw_colored_polygon(PackedVector2Array([tip, back + perp * 4.2, back - perp * 4.2]), C_TEAL)
    draw_circle(c, 1.8, C_GOLD_XL)


func draw_minimap(W: float, H: float) -> void:
    if not minimap_visible:
        return
    var panel := minimap_panel_rect(W, H)
    draw_style_box(sb_frame, panel)
    text_left(Texts.t("minimap.title"), panel.position.x + 18.0, panel.position.y + 8.0, 13, C_GOLD_L, 3)
    text_right(Texts.t("minimap.hint"), panel.end.x - 18.0, panel.position.y + 10.0, 10, C_MUTED, 2)
    var mr := minimap_map_rect(W, H)
    draw_rect(mr.grow(2.0), C_OUTLINE)
    draw_rect(mr, Color("18241f"))
    var city: Dictionary = Neighbors.city()
    var streets = city.get("streets", [])
    if streets is Array:
        for s in streets:
            if s is Dictionary:
                var sr := _world_rect2(s.get("rect", []))
                if sr.size.x > 0.0 and sr.size.y > 0.0:
                    draw_rect(minimap_world_rect_to_screen(sr, W, H), Color("6a604f"))
    var plazas = city.get("plazas", [])
    if plazas is Array:
        for pz in plazas:
            if pz is Dictionary:
                var pzr := _world_rect2(pz.get("rect", []))
                if pzr.size.x > 0.0 and pzr.size.y > 0.0:
                    draw_rect(minimap_world_rect_to_screen(pzr, W, H), Color("8a7d64"))
    # Huellas de las casas
    for hid in Neighbors.houses().keys():
        var hv: Dictionary = Neighbors.house(str(hid))
        var center = hv.get("center", [])
        var sz = hv.get("size", [])
        if center is Array and center.size() >= 2 and sz is Array and sz.size() >= 2:
            var c := Vector2(float(center[0]), float(center[1]))
            var half := Vector2(float(sz[0]) * 0.5, float(sz[1]) * 0.5)
            var fr := minimap_world_rect_to_screen(Rect2(c - half, half * 2.0), W, H)
            draw_rect(fr, Color("222c39"))
            draw_rect(fr, Color(0.42, 0.50, 0.60, 0.35), false, 1.0)
    # Palacio de Valdoria: huella destacada en el bloque noroeste (según los datos).
    var pal_world := Neighbors.palace_rect()
    if pal_world.size.x > 0.0 and pal_world.size.y > 0.0:
        var pal_rect := minimap_world_rect_to_screen(pal_world, W, H)
        draw_rect(pal_rect, Color("3a2b22"))
        draw_rect(pal_rect, Color("d9b56a"), false, 1.0)
    var river := Neighbors.river_rect()
    if river.size.x > 0.0 and river.size.y > 0.0:
        draw_rect(minimap_world_rect_to_screen(river, W, H), Color("2b5f80"))
    var bridge := Neighbors.bridge_rect()
    if bridge.size.x > 0.0 and bridge.size.y > 0.0:
        draw_rect(minimap_world_rect_to_screen(bridge, W, H), Color("b98b4e"))
    # Iconos del estado autoritativo: casas (diamante misión, círculo charla), NPC fuera y puerta.
    for entry in minimap_icons:
        if not (entry is Dictionary):
            continue
        var pos = entry.get("pos", [])
        if not (pos is Array) or pos.size() < 2:
            continue
        var p := minimap_world_to_screen(Vector2(float(pos[0]), float(pos[1])), W, H)
        var etype := str(entry.get("type", ""))
        var col: Color = entry.get("color", C_MUTED) if entry.get("color") is Color else C_MUTED
        if etype == "house":
            _draw_map_house(p, col, str(entry.get("kind", "")) == "quest")
        elif etype == "npc":
            _draw_map_dot(p, 2.5, col)
        elif etype == "gate":
            _draw_map_diamond(p, 4.2, col)
    _draw_map_player(minimap_player_screen(W, H), minimap_dir)
    draw_rect(mr, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.6), false, 1.2)
    text_left(Texts.t("minimap.north"), mr.position.x + 5.0, mr.position.y + 3.0, 10, C_GOLD_XL, 2)
    # Leyenda
    var ly := panel.position.y + 216.0
    var lx := panel.position.x + 18.0
    _draw_map_diamond(Vector2(lx + 5.0, ly + 6.0), 3.6, C_GOLD_L)
    lx += 14.0
    lx += text_left(Texts.t("minimap.legend_quest"), lx, ly, 10, C_MUTED, 0) + 9.0
    _draw_map_dot(Vector2(lx + 4.0, ly + 6.0), 3.0, C_CREAM)
    lx += 12.0
    lx += text_left(Texts.t("minimap.legend_talk"), lx, ly, 10, C_MUTED, 0) + 9.0
    _draw_map_dot(Vector2(lx + 4.0, ly + 6.0), 2.5, Color("ffd27a"))
    lx += 10.0
    lx += text_left(Texts.t("minimap.legend_npc"), lx, ly, 10, C_MUTED, 0) + 9.0
    draw_colored_polygon(PackedVector2Array([Vector2(lx + 5.0, ly + 1.0), Vector2(lx + 9.0, ly + 10.0), Vector2(lx + 1.0, ly + 10.0)]), C_TEAL)
    lx += 13.0
    text_left(Texts.t("minimap.legend_you"), lx, ly, 10, C_MUTED, 0)


# ---------- aviso emergente (abajo al centro) ----------

func draw_toast(W: float, H: float) -> void:
    if combat.message_time <= 0.0 or combat.message == "":
        return
    var alpha := clampf(float(combat.message_time) / 0.6, 0.0, 1.0)
    var tsize := 17
    var tw := font.get_string_size(combat.message, HORIZONTAL_ALIGNMENT_LEFT, -1, tsize).x
    var w := maxf(280.0, tw + 92.0)
    var r := Rect2((W - w) * 0.5, H - 118.0, w, 54.0)
    draw_style_box(sb_frame, r)
    var mcol: Color = combat.message_color if combat.get("message_color") != null else C_CREAM
    text_center(combat.message, W * 0.5, r.position.y + 15.0, tsize, Color(mcol.r, mcol.g, mcol.b, clampf(alpha * 1.6, 0.0, 1.0)), 4)


# ---------- aviso de interacción con NPC (abajo al centro) ----------

func draw_hint(W: float, H: float) -> void:
    if near_hint == "":
        return
    var tsize := 14
    var tw := font.get_string_size(near_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, tsize).x
    var r := Rect2((W - tw - 56.0) * 0.5, H - 176.0, tw + 56.0, 48.0)
    draw_style_box(sb_frame, r)
    text_center(near_hint, W * 0.5, r.position.y + 15.0, tsize, C_GOLD_XL, 3)


# ---------- ayuda de teclas (abajo izquierda) ----------

func draw_footer(W: float, H: float) -> void:
    var y := H - 30.0 - 18.0 * float(controls.size())
    for line in controls:
        text_left(line, 22, y, 12, Color(C_CREAM.r, C_CREAM.g, C_CREAM.b, 0.86), 4)
        y += 18.0


# ---------- tutorial guiado (Fase E) ----------

func tutorial_skip_rect() -> Rect2:
    return Rect2(TUTORIAL_CARD.position.x + TUTORIAL_CARD.size.x - 20.0 - 104.0, TUTORIAL_CARD.position.y + TUTORIAL_CARD.size.y - 34.0, 104.0, 24.0)


func draw_tutorial() -> void:
    if tutorial_step < 0 or tutorial_count <= 0:
        return
    var step := clampi(tutorial_step, 0, tutorial_count - 1)
    var card := TUTORIAL_CARD
    draw_style_box(sb_frame, card)
    if tutorial_flash > 0.0:
        var fa := clampf(tutorial_flash / 0.9, 0.0, 1.0)
        draw_rect(card.grow(2.0), Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, fa * 0.7), false, 2.0)
    var cx := card.position.x + 20.0
    var cy := card.position.y + 12.0
    var cw := card.size.x - 40.0
    text_left(Texts.t("tutorial.counter", {"n": step + 1, "total": tutorial_count}).to_upper(), cx, cy, 11, C_GOLD_L, 3)
    cy += 18.0
    text_left(Texts.t("tutorial.step.%d.title" % step), cx, cy, 17, C_GOLD_XL, 4)
    cy += 28.0
    var body_lines := wrap_lines([Texts.t("tutorial.step.%d.text" % step)], cw, 13)
    for line in body_lines:
        text_left(str(line), cx, cy, 13, C_CREAM, 3)
        cy += 18.0
    cy += 4.0
    text_left(Texts.t("tutorial.step.%d.hint" % step), cx, cy, 11, C_TEAL, 2)
    # Rombos de progreso y botón para omitir.
    var pips_y := card.position.y + card.size.y - 22.0
    for i in tutorial_count:
        var pc := Vector2(cx + 6.0 + float(i) * 18.0, pips_y)
        var col := Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.42)
        if i < step:
            col = C_GOLD
        elif i == step:
            col = C_GOLD_XL
        var rad := 4.5 if i == step else 3.5
        draw_colored_polygon(PackedVector2Array([pc + Vector2(0.0, -rad), pc + Vector2(rad, 0.0), pc + Vector2(0.0, rad), pc + Vector2(-rad, 0.0)]), col)
    var sr := tutorial_skip_rect()
    draw_rect(sr, Color(0.13, 0.19, 0.28, 0.92) if tutorial_skip_hover else Color(0.09, 0.13, 0.20, 0.82))
    draw_rect(sr, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.95) if tutorial_skip_hover else Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.55), false, 1.0)
    text_center(Texts.t("tutorial.skip"), sr.position.x + sr.size.x * 0.5, sr.position.y + 5.0, 11, C_GOLD_XL if tutorial_skip_hover else C_MUTED, 2)


# ---------- Fase E: ayudas visuales del tutorial ----------

func draw_diamond_shape(c: Vector2, rad: float, col: Color) -> void:
    draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -rad), c + Vector2(rad, 0.0), c + Vector2(0.0, rad), c + Vector2(-rad, 0.0)]), col)


func draw_tour_diamond(c: Vector2, rad: float, col: Color) -> void:
    draw_diamond_shape(c, rad + 2.5, C_OUTLINE)
    draw_diamond_shape(c, rad, col)


func draw_chip(rect: Rect2, label: String, sz: int = 12, text_col: Color = C_GOLD_XL) -> void:
    draw_rect(rect.grow(2.0), Color(0.02, 0.03, 0.06, 0.88))
    draw_rect(rect, Color(0.07, 0.10, 0.15, 0.94))
    draw_rect(rect, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.85), false, 1.0)
    text_center(label, rect.position.x + rect.size.x * 0.5, rect.position.y + (rect.size.y - float(sz) * 1.28) * 0.5, sz, text_col, 2)


func keycap_width(label: String, sz: int = 16) -> float:
    return maxf(42.0, font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 24.0)


func draw_keycap(center: Vector2, w: float, h: float, label: String, active: float, sz: int = 16, shift_y: float = 0.0) -> void:
    var glow := clampf(active, 0.0, 1.0)
    var press := 2.0 if glow > 0.6 else 0.0
    var r := Rect2(center.x - w * 0.5, center.y - h * 0.5 + press + shift_y, w, h)
    if glow > 0.03:
        draw_rect(r.grow(7.0 + 4.0 * glow), Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.08 + 0.22 * glow))
    draw_rect(r.grow(2.5), C_OUTLINE)
    draw_rect(r, Color(0.17, 0.14, 0.10, 0.98).lerp(Color(0.58, 0.42, 0.18, 1.0), glow))
    draw_rect(r, C_GOLD_XL if glow > 0.5 else Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.75), false, 2.0 if glow > 0.5 else 1.5)
    draw_line(Vector2(r.position.x + 5.0, r.end.y - 3.5), Vector2(r.end.x - 5.0, r.end.y - 3.5), Color(0, 0, 0, 0.35), 2.0)
    text_center(label, center.x, r.position.y + (h - float(sz) * 1.32) * 0.5, sz, C_GOLD_XL if glow > 0.5 else C_CREAM, 3)


func draw_mouse_illustration(center: Vector2, right_active: float, now: float) -> void:
    var body := Rect2(center.x - 27.0, center.y - 42.0, 54.0, 84.0)
    draw_rect(body.grow(3.0), C_OUTLINE)
    draw_rect(body, Color(0.08, 0.11, 0.17, 0.98))
    draw_rect(body, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.55), false, 1.5)
    draw_line(Vector2(center.x, center.y - 42.0), Vector2(center.x, center.y - 8.0), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.55), 1.5)
    draw_line(Vector2(center.x - 27.0, center.y - 8.0), Vector2(center.x + 27.0, center.y - 8.0), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.55), 1.5)
    var rb := Rect2(center.x + 3.0, center.y - 39.0, 22.0, 29.0)
    draw_rect(rb, Color(0.58, 0.42, 0.18, 0.40 + 0.60 * clampf(right_active, 0.0, 1.0)))
    if right_active > 0.05:
        draw_rect(rb.grow(4.0 + 3.0 * clampf(right_active, 0.0, 1.0)), Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.12 + 0.30 * clampf(right_active, 0.0, 1.0)), false, 2.0)
    draw_rect(Rect2(center.x - 4.0, center.y - 28.0, 8.0, 16.0), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.6))
    # arcos de giro alrededor del ratón
    draw_arc(center, 74.0, -0.85 + 0.20 * sin(now * 1.8), 0.85 + 0.20 * sin(now * 1.8), 20, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.7), 2.5, true)
    draw_arc(center, 74.0, PI - 0.85 - 0.20 * sin(now * 1.8), PI + 0.85 - 0.20 * sin(now * 1.8), 20, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.45), 2.0, true)
    var ang := now * 1.5
    var dot := center + Vector2(cos(ang), sin(ang)) * 74.0
    draw_circle(dot, 4.5, C_GOLD_XL)


func draw_villager_face(rect: Rect2) -> void:
    draw_rect(rect.grow(3.0), C_OUTLINE)
    draw_rect(rect, Color(0.05, 0.08, 0.13, 0.95))
    draw_rect(rect, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.5), false, 1.5)
    if not icon_cache.has("_villager_red"):
        var path := "res://assets/villager_red.png"
        icon_cache["_villager_red"] = load(path) if ResourceLoader.exists(path) else null
    var tex: Texture2D = icon_cache["_villager_red"]
    if tex != null:
        draw_texture_rect_region(tex, rect.grow(-4.0), Rect2(0, 0, 32, 32))


func draw_dotted_line(a: Vector2, b: Vector2, col: Color, spacing: float = 14.0, rad: float = 2.2) -> void:
    var dist := a.distance_to(b)
    var n := int(floor(dist / spacing))
    for i in n + 1:
        var p := a.lerp(b, float(i) / maxf(float(n), 1.0))
        draw_circle(p, rad, col)


func poly_point(pts: Array, p: float) -> Vector2:
    if pts.is_empty():
        return Vector2.ZERO
    if pts.size() == 1:
        return pts[0]
    var total := 0.0
    for i in pts.size() - 1:
        total += (pts[i] as Vector2).distance_to(pts[i + 1] as Vector2)
    var want := clampf(p, 0.0, 1.0) * total
    for i in pts.size() - 1:
        var a: Vector2 = pts[i]
        var b: Vector2 = pts[i + 1]
        var seg := a.distance_to(b)
        if want <= seg or i == pts.size() - 2:
            return a.lerp(b, clampf(want / maxf(seg, 0.001), 0.0, 1.0))
        want -= seg
    return pts[pts.size() - 1]


func draw_hero_marker(c: Vector2, rad: float, now: float, glow: bool = true) -> void:
    if glow:
        draw_circle(c, rad * 1.9, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.14 + 0.08 * sin(now * 3.0)))
        draw_circle(c, rad * 1.35, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.18))
    draw_tour_diamond(c, rad, C_GOLD)
    draw_tour_diamond(c, rad * 0.55, C_GOLD_XL)
    draw_diamond_shape(c + Vector2(0.0, -rad * 0.8), rad * 0.28, Color("0a0d14"))


func draw_tutorial_demo() -> void:
    if tutorial_step < 0 or tutorial_step >= tutorial_count:
        return
    var now := Time.get_ticks_msec() * 0.001
    var panel := TUTORIAL_DEMO
    if tutorial_step == 2:
        # La ficha de estado se ilumina cuando toca abrir el equipo.
        var pulse := 0.5 + 0.5 * sin(now * 4.0)
        draw_rect(Rect2(18.0, 14.0, 356.0, 160.0).grow(5.0), Color(C_GOLD_XL.r, C_GOLD_XL.g, C_GOLD_XL.b, 0.45 + 0.40 * pulse), false, 2.0 + pulse)
    draw_style_box(sb_frame, panel)
    draw_rect(Rect2(panel.position.x + 12.0, panel.position.y + 12.0, panel.size.x - 24.0, panel.size.y - 24.0), Color(0.04, 0.07, 0.11, 0.45))
    match clampi(tutorial_step, 0, tutorial_count - 1):
        0:
            draw_demo_move(panel, now)
        1:
            draw_demo_camera(panel, now)
        2:
            draw_demo_equip(panel, now)
        3:
            draw_demo_talk(panel, now)
        4:
            draw_demo_quest(panel, now)
        _:
            draw_demo_attack(panel, now)


func draw_demo_move(panel: Rect2, now: float) -> void:
    var kx := panel.position.x + 96.0
    var ky := panel.position.y + 116.0
    var phase := fposmod(now * 2.2, 4.0)
    var labels := ["W", "A", "S", "D"]
    var centers := [Vector2(kx, ky - 44.0), Vector2(kx - 44.0, ky + 8.0), Vector2(kx, ky + 8.0), Vector2(kx + 44.0, ky + 8.0)]
    for i in 4:
        var act := clampf(1.0 - absf(phase - float(i)) * 1.5, 0.0, 1.0)
        draw_keycap(centers[i], 44.0, 40.0, labels[i], act, 16)
    draw_keycap(Vector2(kx, ky + 72.0), 96.0, 28.0, "Shift", 0.35 + 0.35 * sin(now * 2.2), 12)
    # Camino punteado con el héroe avanzando.
    var pts := [Vector2(panel.position.x + 200.0, panel.position.y + 168.0), Vector2(panel.position.x + 234.0, panel.position.y + 112.0), Vector2(panel.position.x + 268.0, panel.position.y + 164.0), Vector2(panel.position.x + 302.0, panel.position.y + 108.0), Vector2(panel.position.x + 328.0, panel.position.y + 142.0)]
    for i in pts.size() - 1:
        draw_dotted_line(pts[i], pts[i + 1], Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.50), 13.0, 2.0)
    var prog := 0.5 - 0.5 * cos(now * 1.7)
    for k in 3:
        var tp := poly_point(pts, prog - float(k + 1) * 0.05)
        draw_diamond_shape(tp, 4.5 - float(k) * 0.8, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.35 - float(k) * 0.08))
    draw_hero_marker(poly_point(pts, prog), 11.0, now)


func draw_demo_camera(panel: Rect2, now: float) -> void:
    var mc := Vector2(panel.position.x + 104.0, panel.position.y + 108.0)
    draw_mouse_illustration(mc, 0.5 + 0.5 * sin(now * 3.0), now)
    var oc := Vector2(panel.position.x + 246.0, panel.position.y + 108.0)
    draw_arc(oc, 62.0, 0.0, TAU, 32, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.28), 1.5, true)
    for k in 6:
        var aa := now * 1.1 + float(k) * TAU / 6.0
        draw_circle(oc + Vector2(cos(aa), sin(aa)) * 62.0, 3.0, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.65))
    draw_arc(oc, 40.0, -2.4 + 0.25 * sin(now * 2.0), -0.6 + 0.25 * sin(now * 4.0), 16, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.75), 3.0, true)
    draw_arc(oc, 40.0, 0.75 - 0.25 * sin(now * 2.0), 2.55 - 0.25 * sin(now * 4.0), 16, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.45), 2.5, true)
    draw_hero_marker(oc, 13.0, now)


func draw_demo_equip(panel: Rect2, now: float) -> void:
    var x0 := panel.position.x + 32.0
    var y0 := panel.position.y + 58.0
    var icons := ["icon_espada_hierro", "icon_escudo_madera", "icon_armor", "icon_casco_cuero", "icon_botas_viaje", "icon_bag"]
    for i in 6:
        var gx := i % 3
        var gy := i / 3
        var r := Rect2(x0 + float(gx) * 54.0, y0 + float(gy) * 54.0, 46.0, 46.0)
        var focus := i == 0 and fposmod(now * 0.7, 1.0) > 0.45
        draw_rect(r.grow(2.0), C_OUTLINE)
        draw_rect(r, Color(0.13, 0.19, 0.28, 0.9) if focus else Color(0.07, 0.10, 0.15, 0.95))
        draw_rect(r, C_GOLD_L if focus else Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.6), false, 2.5 if focus else 1.0)
        if not (i == 0 and not focus):
            draw_icon(icons[i], r.position + Vector2(10.0, 10.0), 26.0)
    # Una espada viaja de la mochila a la mano derecha.
    var cp := fposmod(now * 0.7, 1.0)
    if cp < 0.45:
        var p := clampf(cp / 0.45, 0.0, 1.0)
        var a := Vector2(x0 + 108.0 + 23.0, y0 + 54.0 + 23.0)
        var b := Vector2(x0 + 23.0, y0 + 23.0)
        var mid := (a + b) * 0.5 + Vector2(0.0, -30.0)
        var q := a.lerp(mid, p).lerp(mid.lerp(b, p), p)
        draw_circle(q, 24.0, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.18 + 0.15 * sin(now * 8.0)))
        draw_icon("icon_espada_hierro", q - Vector2(14.0, 14.0), 28.0)
    var ex := panel.position.x + 282.0
    var ey := panel.position.y + 76.0
    draw_keycap(Vector2(ex, ey), 48.0, 42.0, "E", 0.5 + 0.5 * sin(now * 3.0), 18)
    text_center(Texts.t("tutorial.tag.equip"), ex, ey + 28.0, 11, C_GOLD_L, 2)
    draw_keycap(Vector2(ex, ey + 68.0), 48.0, 42.0, "O", 0.5 - 0.5 * sin(now * 3.0), 18)
    text_center(Texts.t("tutorial.tag.aspect"), ex, ey + 96.0, 11, C_GOLD_L, 2)


func draw_demo_talk(panel: Rect2, now: float) -> void:
    var pr := Rect2(panel.position.x + 48.0, panel.position.y + 62.0, 96.0, 96.0)
    draw_villager_face(pr)
    var pulse := 0.5 + 0.5 * sin(now * 4.0)
    draw_rect(pr.grow(7.0 + 3.0 * pulse), Color(C_GOLD_XL.r, C_GOLD_XL.g, C_GOLD_XL.b, 0.55 + 0.35 * pulse), false, 2.0 + pulse)
    # Flecha parpadeante sobre el retrato.
    var ac := Vector2(pr.position.x + pr.size.x * 0.5, pr.position.y - 20.0 - 6.0 * pulse)
    draw_colored_polygon(PackedVector2Array([ac + Vector2(-13.0, -9.0), ac + Vector2(13.0, -9.0), ac + Vector2(0.0, 7.0)]), C_GOLD_XL)
    # Bocadillo de diálogo con líneas animadas.
    var br := Rect2(panel.position.x + 172.0, panel.position.y + 56.0, 152.0, 74.0)
    draw_rect(br.grow(3.0), C_OUTLINE)
    draw_rect(br, Color(0.07, 0.10, 0.15, 0.96))
    draw_rect(br, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.75), false, 1.5)
    draw_colored_polygon(PackedVector2Array([Vector2(br.position.x, br.position.y + 28.0), Vector2(br.position.x - 16.0, br.position.y + 38.0), Vector2(br.position.x, br.position.y + 44.0)]), C_OUTLINE)
    draw_colored_polygon(PackedVector2Array([Vector2(br.position.x + 2.0, br.position.y + 30.0), Vector2(br.position.x - 10.0, br.position.y + 37.0), Vector2(br.position.x + 2.0, br.position.y + 41.0)]), Color(0.07, 0.10, 0.15, 0.96))
    for k in 3:
        var lw := (104.0 - float(k) * 18.0) * (0.86 + 0.14 * sin(now * 2.0 + float(k) * 0.7))
        draw_rect(Rect2(br.position.x + 16.0, br.position.y + 18.0 + float(k) * 15.0, lw, 6.0), Color(C_CREAM.r, C_CREAM.g, C_CREAM.b, 0.72))
    var ec := Vector2(panel.position.x + 264.0, panel.position.y + 172.0)
    draw_keycap(ec, 92.0, 36.0, "Enter", pulse, 15)
    text_center(Texts.t("tutorial.pick_option"), ec.x, ec.y + 25.0, 11, C_MUTED, 2)


func draw_demo_quest(panel: Rect2, now: float) -> void:
    var pr := Rect2(panel.position.x + 26.0, panel.position.y + 22.0, 304.0, 176.0)
    draw_rect(pr.grow(3.0), C_OUTLINE)
    draw_rect(pr, Color(0.05, 0.075, 0.115, 0.97))
    draw_rect(pr, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.6), false, 1.5)
    text_left("DIÁLOGO", pr.position.x + 18.0, pr.position.y + 12.0, 11, C_GOLD_L, 3)
    draw_line(Vector2(pr.position.x + 16.0, pr.position.y + 32.0), Vector2(pr.end.x - 16.0, pr.position.y + 32.0), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.45), 1.0)
    draw_villager_face(Rect2(pr.position.x + 16.0, pr.position.y + 44.0, 46.0, 46.0))
    for k in 2:
        draw_rect(Rect2(pr.position.x + 76.0, pr.position.y + 46.0 + float(k) * 14.0, 190.0 - float(k) * 40.0, 6.0), Color(C_CREAM.r, C_CREAM.g, C_CREAM.b, 0.55))
    var pulse := 0.5 + 0.5 * sin(now * 5.0)
    var opt := Rect2(pr.position.x + 54.0, pr.position.y + 102.0, 238.0, 34.0)
    draw_rect(opt.grow(4.0 + 2.0 * pulse), Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.12 + 0.16 * pulse))
    draw_rect(opt, Color(0.17, 0.22, 0.30, 0.96))
    draw_rect(opt, Color(C_GOLD_XL.r, C_GOLD_XL.g, C_GOLD_XL.b, 0.65 + 0.35 * pulse), false, 2.0 + pulse)
    draw_diamond_shape(Vector2(opt.position.x + 14.0, opt.position.y + 17.0), 4.5, C_GOLD_XL)
    text_left(Texts.t("tutorial.demo.quest_option"), opt.position.x + 26.0, opt.position.y + 9.0, 12, C_GOLD_XL, 3)
    # Flecha a la izquierda de la opción.
    var ax := opt.position.x - 12.0 - 5.0 * pulse
    var ay := opt.position.y + opt.size.y * 0.5
    draw_colored_polygon(PackedVector2Array([Vector2(ax - 13.0, ay), Vector2(ax + 1.0, ay - 9.0), Vector2(ax + 1.0, ay + 9.0)]), C_GOLD_XL)
    var opt2 := Rect2(pr.position.x + 54.0, pr.position.y + 144.0, 238.0, 24.0)
    draw_rect(opt2, Color(0.07, 0.10, 0.15, 0.9))
    draw_rect(opt2, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.35), false, 1.0)
    text_left(Texts.t("tutorial.demo.quest_later"), opt2.position.x + 14.0, opt2.position.y + 5.0, 11, C_MUTED, 2)


func draw_demo_attack(panel: Rect2, now: float) -> void:
    var sw := fposmod(now, 1.6)
    var flash := clampf(1.0 - absf(sw - 0.55) / 0.18, 0.0, 1.0)
    # Héroe con espada y arcos de tajo.
    var hc := Vector2(panel.position.x + 84.0, panel.position.y + 92.0)
    draw_hero_marker(hc, 16.0, now)
    draw_icon("icon_espada_hierro", Vector2(panel.position.x + 108.0, panel.position.y + 42.0), 44.0)
    var cc := Vector2(panel.position.x + 208.0, panel.position.y + 88.0)
    draw_arc(cc, 50.0, -1.25 + 0.6 * sin(now * 3.5), 0.55 + 0.6 * sin(now * 3.5), 18, Color(C_GOLD_XL.r, C_GOLD_XL.g, C_GOLD_XL.b, 0.75), 5.0, true)
    draw_arc(cc, 64.0, -0.95 + 0.6 * sin(now * 3.5), 0.25 + 0.6 * sin(now * 3.5), 18, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.38), 3.0, true)
    # Criatura golpeada.
    var cr := Rect2(panel.position.x + 238.0, panel.position.y + 54.0, 72.0, 70.0)
    draw_rect(cr.grow(3.0), C_OUTLINE)
    draw_rect(cr, Color("5c6b3a").lerp(Color(1, 1, 1), flash * 0.75))
    draw_rect(cr, C_OUTLINE, false, 2.0)
    draw_rect(Rect2(cr.position.x + 16.0, cr.position.y + 22.0, 12.0, 10.0), Color(1, 1, 1).lerp(Color(1, 1, 1), flash))
    draw_rect(Rect2(cr.position.x + 44.0, cr.position.y + 22.0, 12.0, 10.0), Color(1, 1, 1))
    draw_rect(Rect2(cr.position.x + 21.0, cr.position.y + 26.0, 5.0, 5.0), C_OUTLINE)
    draw_rect(Rect2(cr.position.x + 49.0, cr.position.y + 26.0, 5.0, 5.0), C_OUTLINE)
    draw_colored_polygon(PackedVector2Array([Vector2(cr.position.x + 14.0, cr.position.y + 48.0), Vector2(cr.position.x + 24.0, cr.position.y + 48.0), Vector2(cr.position.x + 19.0, cr.position.y + 62.0)]), C_GOLD_XL)
    draw_colored_polygon(PackedVector2Array([Vector2(cr.position.x + 48.0, cr.position.y + 48.0), Vector2(cr.position.x + 58.0, cr.position.y + 48.0), Vector2(cr.position.x + 53.0, cr.position.y + 62.0)]), C_GOLD_XL)
    if flash > 0.05:
        var fc := cr.get_center()
        for k in 6:
            var aa := float(k) * TAU / 6.0 + 0.3
            draw_line(fc + Vector2(cos(aa), sin(aa)) * 20.0, fc + Vector2(cos(aa), sin(aa)) * (44.0 + 10.0 * flash), Color(C_GOLD_XL.r, C_GOLD_XL.g, C_GOLD_XL.b, flash), 3.0, true)
    # Teclas iluminadas al ritmo del ataque.
    var ky := panel.position.y + 184.0
    var esp_w := keycap_width("Espacio", 15)
    draw_keycap(Vector2(panel.position.x + 74.0, ky), esp_w, 36.0, "Espacio", 0.5 + 0.5 * sin(now * 5.0), 15)
    draw_keycap(Vector2(panel.position.x + 74.0 + esp_w * 0.5 + 30.0, ky), 40.0, 36.0, "J", 0.5 - 0.5 * sin(now * 5.0), 15)
    draw_keycap(Vector2(panel.position.x + 74.0 + esp_w * 0.5 + 80.0, ky), 40.0, 36.0, "X", 0.2 + 0.5 * clampf(sin(now * 1.8), 0.0, 1.0), 14)


func draw_tutorial_pointer() -> void:
    if tutorial_pointer.is_empty() or tutorial_tour >= 0:
        return
    var now := Time.get_ticks_msec() * 0.001
    var pulse := 0.5 + 0.5 * sin(now * 5.0)
    var pos: Vector2 = tutorial_pointer.get("pos", Vector2.ZERO)
    var behind := bool(tutorial_pointer.get("behind", false))
    var onscreen := not behind and Rect2(80.0, 96.0, 1120.0, 520.0).has_point(pos)
    var label := Texts.t("tutorial.torvald_label", {"dist": int(round(float(tutorial_pointer.get("dist", 0.0))))})
    var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
    var chip_w := tw + 30.0
    var chip_h := 30.0
    if onscreen:
        draw_arc(pos, 30.0 + 7.0 * pulse, 0.0, TAU, 32, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.25 + 0.35 * pulse), 2.0, true)
        draw_arc(pos, 46.0 + 10.0 * pulse, 0.0, TAU, 32, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.10 + 0.14 * pulse), 1.5, true)
        for k in 3:
            var ph := fposmod(now * 1.6 + float(k) * 0.33, 1.0)
            var cyv := pos.y - 96.0 + ph * 34.0
            var alpha := clampf(0.30 + 0.70 * (1.0 - absf(ph - 0.5) * 1.3), 0.0, 1.0)
            var col := Color(C_GOLD_XL.r, C_GOLD_XL.g, C_GOLD_XL.b, alpha)
            draw_polyline(PackedVector2Array([Vector2(pos.x - 13.0, cyv - 8.0), Vector2(pos.x, cyv + 3.0), Vector2(pos.x + 13.0, cyv - 8.0)]), C_OUTLINE, 6.0, true)
            draw_polyline(PackedVector2Array([Vector2(pos.x - 13.0, cyv - 8.0), Vector2(pos.x, cyv + 3.0), Vector2(pos.x + 13.0, cyv - 8.0)]), col, 3.5, true)
        draw_chip(Rect2(clampf(pos.x - chip_w * 0.5, 12.0, 1268.0 - chip_w), clampf(pos.y - 138.0, 86.0, 636.0), chip_w, chip_h), label, 13)
        return
    var dirv := pos - Vector2(640.0, 360.0)
    if behind:
        dirv = -dirv
    if dirv.length() < 0.01:
        dirv = Vector2.DOWN
    dirv = dirv.normalized()
    var edge := Vector2(clampf(640.0 + dirv.x * 575.0, 60.0, 1220.0), clampf(360.0 + dirv.y * 285.0, 80.0, 640.0))
    var tip := edge + dirv * (6.0 + 8.0 * pulse)
    var left := dirv.rotated(2.45) * 24.0
    var right := dirv.rotated(-2.45) * 24.0
    draw_colored_polygon(PackedVector2Array([tip + dirv * 10.0, tip + left * 1.28, tip + right * 1.28]), C_OUTLINE)
    draw_colored_polygon(PackedVector2Array([tip, tip + left, tip + right]), C_GOLD_XL)
    draw_circle(edge - dirv * 28.0, 6.0 + 2.0 * pulse, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.6))
    var cx := clampf(edge.x - dirv.x * 130.0 - chip_w * 0.5, 12.0, 1268.0 - chip_w)
    var cy := clampf(edge.y - dirv.y * 74.0 - chip_h * 0.5, 86.0, 636.0)
    draw_chip(Rect2(cx, cy, chip_w, chip_h), label, 13)


# ---------- Ámbar: compañero guía local ----------

func draw_amber_pointer() -> void:
    if amber_pointer.is_empty() or not amber_card_visible:
        return
    var label := str(amber_pointer.get("label", ""))
    if label == "":
        return
    var now := Time.get_ticks_msec() * 0.001
    var pulse := 0.5 + 0.5 * sin(now * 4.5)
    var pos: Vector2 = amber_pointer.get("pos", Vector2.ZERO)
    var behind := bool(amber_pointer.get("behind", false))
    var is_foe := str(amber_pointer.get("kind", "")) == "creature"
    var accent := Color("ffb54a") if is_foe else C_GOLD_L
    var accent_xl := Color("ffe6b0") if is_foe else C_GOLD_XL
    var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
    var chip_w := tw + 34.0
    var chip_h := 30.0
    var onscreen := not behind and Rect2(80.0, 96.0, 1120.0, 520.0).has_point(pos)
    if onscreen:
        draw_arc(pos, 27.0 + 6.0 * pulse, 0.0, TAU, 32, Color(accent.r, accent.g, accent.b, 0.28 + 0.32 * pulse), 2.0, true)
        draw_arc(pos, 42.0 + 9.0 * pulse, 0.0, TAU, 32, Color(accent.r, accent.g, accent.b, 0.10 + 0.12 * pulse), 1.5, true)
        for k in 3:
            var ph := fposmod(now * 1.6 + float(k) * 0.33, 1.0)
            var cyv := pos.y - 92.0 + ph * 32.0
            var alpha := clampf(0.30 + 0.70 * (1.0 - absf(ph - 0.5) * 1.3), 0.0, 1.0)
            var col := Color(accent_xl.r, accent_xl.g, accent_xl.b, alpha)
            draw_polyline(PackedVector2Array([Vector2(pos.x - 12.0, cyv - 8.0), Vector2(pos.x, cyv + 3.0), Vector2(pos.x + 12.0, cyv - 8.0)]), C_OUTLINE, 6.0, true)
            draw_polyline(PackedVector2Array([Vector2(pos.x - 12.0, cyv - 8.0), Vector2(pos.x, cyv + 3.0), Vector2(pos.x + 12.0, cyv - 8.0)]), col, 3.5, true)
        var chip_x := clampf(pos.x - chip_w * 0.5, 12.0, size.x - 12.0 - chip_w)
        var chip_y := clampf(pos.y - 132.0, 86.0, 594.0)
        if chip_y < 250.0 and size.x > 1100.0:
            chip_x = minf(chip_x, size.x - 414.0 - chip_w)
        draw_chip(Rect2(chip_x, chip_y, chip_w, chip_h), label, 13, accent_xl)
        return
    var dirv := pos - Vector2(640.0, 360.0)
    if behind:
        dirv = -dirv
    if dirv.length() < 0.01:
        dirv = Vector2.DOWN
    dirv = dirv.normalized()
    var edge := Vector2(clampf(640.0 + dirv.x * 575.0, 60.0, 1220.0), clampf(360.0 + dirv.y * 285.0, 80.0, 640.0))
    var tip := edge + dirv * (6.0 + 8.0 * pulse)
    var left := dirv.rotated(2.45) * 24.0
    var right := dirv.rotated(-2.45) * 24.0
    draw_colored_polygon(PackedVector2Array([tip + dirv * 10.0, tip + left * 1.28, tip + right * 1.28]), C_OUTLINE)
    draw_colored_polygon(PackedVector2Array([tip, tip + left, tip + right]), accent_xl)
    draw_circle(edge - dirv * 28.0, 6.0 + 2.0 * pulse, Color(accent.r, accent.g, accent.b, 0.6))
    var cx := clampf(edge.x - dirv.x * 130.0 - chip_w * 0.5, 12.0, 1268.0 - chip_w)
    var cy := clampf(edge.y - dirv.y * 74.0 - chip_h * 0.5, 86.0, 594.0)
    draw_chip(Rect2(cx, cy, chip_w, chip_h), label, 13, accent_xl)


# ---------- Fase E: tour inicial animado ----------

func tutorial_tour_skip_rect() -> Rect2:
    return Rect2(TOUR_PANEL.position.x + 44.0, TOUR_PANEL.position.y + TOUR_PANEL.size.y - 58.0, 168.0, 34.0)


func tutorial_tour_next_rect() -> Rect2:
    return Rect2(TOUR_PANEL.end.x - 44.0 - 208.0, TOUR_PANEL.position.y + TOUR_PANEL.size.y - 58.0, 208.0, 34.0)


func draw_tour_button(r: Rect2, label: String, primary: bool, hover: bool, now: float) -> void:
    draw_rect(r.grow(2.5), C_OUTLINE)
    if primary:
        var col := Color(0.52, 0.38, 0.17, 0.98)
        if hover:
            col = Color(0.60, 0.44, 0.20, 1.0).lerp(Color(0.82, 0.62, 0.30, 1.0), 0.5 + 0.5 * sin(now * 4.0))
        draw_rect(r, col)
        draw_rect(r, C_GOLD_XL if hover else C_GOLD_L, false, 2.0)
        text_center(label, r.position.x + r.size.x * 0.5, r.position.y + 8.0, 15, C_GOLD_XL, 4)
    else:
        draw_rect(r, Color(0.13, 0.19, 0.28, 0.95) if hover else Color(0.08, 0.11, 0.17, 0.92))
        draw_rect(r, C_GOLD_XL if hover else Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.65), false, 1.5)
        text_center(label, r.position.x + r.size.x * 0.5, r.position.y + 9.0, 13, C_GOLD_XL if hover else C_CREAM, 3)


func draw_tutorial_tour() -> void:
    if tutorial_tour < 0 or tutorial_tour_count <= 0:
        return
    var slide := clampi(tutorial_tour, 0, tutorial_tour_count - 1)
    var now := Time.get_ticks_msec() * 0.001
    var appear := clampf(tutorial_tour_t / 0.28, 0.0, 1.0)
    draw_rect(Rect2(0.0, 0.0, size.x, size.y), Color(0.012, 0.02, 0.035, 0.82))
    var panel := TOUR_PANEL
    draw_style_box(sb_frame, panel)
    draw_line(Vector2(panel.position.x + 40.0, panel.position.y + 1.0), Vector2(panel.end.x - 40.0, panel.position.y + 1.0), Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.35 + 0.15 * sin(now * 2.0)), 2.0)
    text_left(Texts.t("tutorial.tour.counter", {"n": slide + 1, "total": tutorial_tour_count}).to_upper(), panel.position.x + 44.0, panel.position.y + 22.0, 12, C_GOLD_L, 3)
    text_left(Texts.t("tutorial.tour.%d.title" % slide), panel.position.x + 44.0, panel.position.y + 42.0, 28, C_GOLD_XL, 6)
    for i in 7:
        var bx := panel.end.x - 46.0 - float(6 - i) * 26.0
        var bc: Color = BOND_COLORS[i]
        draw_diamond_shape(Vector2(bx, panel.position.y + 60.0), 5.5, Color(bc.r, bc.g, bc.b, 0.55 + 0.25 * sin(now * 2.0 + float(i) * 0.5)))
    var stage := TOUR_STAGE
    draw_rect(Rect2(stage.position, stage.size), Color(0.035, 0.055, 0.09, 0.85 * appear))
    draw_rect(Rect2(stage.position, stage.size), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.35), false, 1.0)
    draw_tutorial_tour_stage(stage, slide, tutorial_tour_t, now)
    var cap_y := panel.position.y + 404.0
    for line in wrap_lines([Texts.t("tutorial.tour.%d.text" % slide)], 820.0, 15):
        text_center(str(line), panel.position.x + panel.size.x * 0.5, cap_y, 15, Color(C_CREAM.r, C_CREAM.g, C_CREAM.b, appear), 3)
        cap_y += 23.0
    text_center(Texts.t("tutorial.tour.hint"), panel.position.x + panel.size.x * 0.5, panel.position.y + 478.0, 11, Color(C_MUTED.r, C_MUTED.g, C_MUTED.b, 0.92), 2)
    var pcx := panel.position.x + panel.size.x * 0.5
    var pcy := panel.position.y + 540.0
    for i in tutorial_tour_count:
        var pd := Vector2(pcx + (float(i) - float(tutorial_tour_count - 1) * 0.5) * 24.0, pcy)
        if i == slide:
            draw_circle(pd, 9.0, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.20))
            draw_tour_diamond(pd, 6.0, C_GOLD_XL)
        elif i < slide:
            draw_diamond_shape(pd, 4.5, C_GOLD_L)
        else:
            draw_diamond_shape(pd, 4.5, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.35))
    draw_tour_button(tutorial_tour_skip_rect(), Texts.t("tutorial.tour.skip"), false, tutorial_tour_hover == "skip", now)
    var next_label := Texts.t("tutorial.tour.begin" if slide >= tutorial_tour_count - 1 else "tutorial.tour.next")
    draw_tour_button(tutorial_tour_next_rect(), next_label, true, tutorial_tour_hover == "next", now)


func draw_tutorial_tour_stage(stage: Rect2, slide: int, _t: float, now: float) -> void:
    match clampi(slide, 0, 4):
        0:
            _tour_stage_explore(stage, now)
        1:
            _tour_stage_character(stage, now)
        2:
            _tour_stage_dialogue(stage, now)
        3:
            _tour_stage_combat(stage, now)
        _:
            _tour_stage_party(stage, now)


func _tour_stage_explore(stage: Rect2, now: float) -> void:
    var sx := stage.position.x
    var sy := stage.position.y
    var kx := sx + 132.0
    var ky := sy + 142.0
    var phase := fposmod(now * 2.2, 4.0)
    var labels := ["W", "A", "S", "D"]
    var centers := [Vector2(kx, ky - 64.0), Vector2(kx - 62.0, ky + 4.0), Vector2(kx, ky + 4.0), Vector2(kx + 62.0, ky + 4.0)]
    for i in 4:
        var act := clampf(1.0 - absf(phase - float(i)) * 1.5, 0.0, 1.0)
        draw_keycap(centers[i], 58.0, 52.0, labels[i], act, 22)
    draw_keycap(Vector2(kx, ky + 78.0), 112.0, 32.0, "Shift", 0.4 + 0.35 * sin(now * 2.2), 14)
    var pts := [Vector2(sx + 320.0, sy + 224.0), Vector2(sx + 452.0, sy + 158.0), Vector2(sx + 588.0, sy + 226.0), Vector2(sx + 690.0, sy + 150.0)]
    for i in pts.size() - 1:
        draw_dotted_line(pts[i], pts[i + 1], Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.45), 16.0, 2.4)
    var prog := 0.5 - 0.5 * cos(now * 1.4)
    for k in 4:
        var tp := poly_point(pts, prog - float(k + 1) * 0.045)
        draw_diamond_shape(tp, 7.0 - float(k) * 1.2, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.40 - float(k) * 0.08))
    draw_hero_marker(poly_point(pts, prog), 18.0, now)
    draw_mouse_illustration(Vector2(sx + 734.0, sy + 150.0), 0.5 + 0.5 * sin(now * 3.0), now)


func _tour_stage_character(stage: Rect2, now: float) -> void:
    var sx := stage.position.x
    var sy := stage.position.y
    var icons := ["icon_espada_hierro", "icon_escudo_madera", "icon_armor", "icon_casco_cuero", "icon_botas_viaje", "icon_amuleto_bosque", "icon_anillo_fuerza", "icon_bag"]
    var x0 := sx + 86.0
    var y0 := sy + 68.0
    var cp := fposmod(now * 0.55, 1.0)
    var p := clampf(cp / 0.42, 0.0, 1.0)
    for i in 8:
        var gx := i % 4
        var gy := i / 4
        var r := Rect2(x0 + float(gx) * 86.0, y0 + float(gy) * 86.0, 72.0, 72.0)
        var focus := i == 0 and p >= 1.0
        draw_rect(r.grow(2.5), C_OUTLINE)
        draw_rect(r, Color(0.15, 0.21, 0.31, 0.94) if focus else Color(0.07, 0.10, 0.15, 0.95))
        draw_rect(r, C_GOLD_XL if focus else Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.55), false, 2.5 if focus else 1.0)
        if not (i == 0 and p < 1.0):
            draw_icon(icons[i], r.position + Vector2(17.0, 17.0), 38.0)
        if focus:
            var pul := 0.5 + 0.5 * sin(now * 5.0)
            draw_rect(r.grow(5.0 + 2.0 * pul), Color(C_GOLD_XL.r, C_GOLD_XL.g, C_GOLD_XL.b, 0.35 + 0.35 * pul), false, 2.0)
    if p < 1.0:
        var a := Vector2(x0 + 3.0 * 86.0 + 36.0, y0 + 86.0 + 36.0)
        var b := Vector2(x0 + 36.0, y0 + 36.0)
        var mid := (a + b) * 0.5 + Vector2(0.0, -80.0)
        var q := a.lerp(mid, p).lerp(mid.lerp(b, p), p)
        draw_circle(q, 38.0, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.16 + 0.12 * sin(now * 8.0)))
        draw_icon("icon_espada_hierro", q - Vector2(21.0, 21.0), 42.0)
    var hx := sx + 642.0
    var hy := sy + 88.0
    draw_circle(Vector2(hx, hy), 56.0, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.10 + 0.05 * sin(now * 2.4)))
    draw_hero_marker(Vector2(hx, hy), 24.0, now)
    var fill := 0.50 + 0.30 * (0.5 - 0.5 * cos(now * 1.5))
    var yb := sy + 156.0
    text_left("Ataque", sx + 510.0, yb, 13, C_MUTED, 3)
    draw_rect(Rect2(sx + 582.0, yb + 3.0, 184.0, 13.0).grow(2.0), C_OUTLINE)
    draw_rect(Rect2(sx + 582.0, yb + 3.0, 184.0, 13.0), Color(0.06, 0.09, 0.14, 0.95))
    draw_rect(Rect2(sx + 584.0, yb + 5.0, 180.0 * fill, 9.0), C_GOLD_L)
    text_left("Defensa", sx + 510.0, yb + 28.0, 13, C_MUTED, 3)
    draw_rect(Rect2(sx + 582.0, yb + 31.0, 184.0, 13.0).grow(2.0), C_OUTLINE)
    draw_rect(Rect2(sx + 582.0, yb + 31.0, 184.0, 13.0), Color(0.06, 0.09, 0.14, 0.95))
    draw_rect(Rect2(sx + 584.0, yb + 33.0, 180.0 * fill * 0.8, 9.0), Color("8fc8ff"))
    var ky := sy + 242.0
    draw_keycap(Vector2(sx + 568.0, ky), 58.0, 46.0, "E", 0.5 + 0.5 * sin(now * 3.0), 20)
    text_center(Texts.t("tutorial.tag.equip"), sx + 568.0, ky + 28.0, 12, C_GOLD_L, 2)
    draw_keycap(Vector2(sx + 716.0, ky), 58.0, 46.0, "O", 0.5 - 0.5 * sin(now * 3.0), 20)
    text_center(Texts.t("tutorial.tag.aspect"), sx + 716.0, ky + 28.0, 12, C_GOLD_L, 2)


func _tour_stage_dialogue(stage: Rect2, now: float) -> void:
    var sx := stage.position.x
    var sy := stage.position.y
    var pr := Rect2(sx + 96.0, sy + 68.0, 132.0, 132.0)
    draw_villager_face(pr)
    var pulse := 0.5 + 0.5 * sin(now * 4.0)
    draw_rect(pr.grow(8.0 + 3.0 * pulse), Color(C_GOLD_XL.r, C_GOLD_XL.g, C_GOLD_XL.b, 0.50 + 0.40 * pulse), false, 2.5 + pulse)
    var ac := Vector2(pr.position.x + pr.size.x * 0.5, pr.position.y - 24.0 - 7.0 * pulse)
    draw_colored_polygon(PackedVector2Array([ac + Vector2(-16.0, -11.0), ac + Vector2(16.0, -11.0), ac + Vector2(0.0, 9.0)]), C_OUTLINE)
    draw_colored_polygon(PackedVector2Array([ac + Vector2(-12.0, -8.0), ac + Vector2(12.0, -8.0), ac + Vector2(0.0, 6.0)]), C_GOLD_XL)
    text_center("Torvald", pr.position.x + pr.size.x * 0.5, pr.end.y + 16.0, 14, C_GOLD_L, 3)
    var br := Rect2(sx + 292.0, sy + 44.0, 420.0, 94.0)
    draw_rect(br.grow(3.0), C_OUTLINE)
    draw_rect(br, Color(0.07, 0.10, 0.15, 0.96))
    draw_rect(br, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.75), false, 1.5)
    draw_colored_polygon(PackedVector2Array([Vector2(br.position.x, br.position.y + 34.0), Vector2(br.position.x - 20.0, br.position.y + 48.0), Vector2(br.position.x, br.position.y + 56.0)]), C_OUTLINE)
    draw_colored_polygon(PackedVector2Array([Vector2(br.position.x + 2.0, br.position.y + 36.0), Vector2(br.position.x - 13.0, br.position.y + 47.0), Vector2(br.position.x + 2.0, br.position.y + 53.0)]), Color(0.07, 0.10, 0.15, 0.96))
    for k in 3:
        var lw := (300.0 - float(k) * 54.0) * (0.84 + 0.16 * sin(now * 2.2 + float(k) * 0.8))
        draw_rect(Rect2(br.position.x + 22.0, br.position.y + 24.0 + float(k) * 18.0, lw, 7.0), Color(C_CREAM.r, C_CREAM.g, C_CREAM.b, 0.72))
    var opt := Rect2(sx + 332.0, sy + 162.0, 380.0, 46.0)
    draw_rect(opt.grow(6.0 + 3.0 * pulse), Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.12 + 0.18 * pulse))
    draw_rect(opt.grow(2.5), C_OUTLINE)
    draw_rect(opt, Color(0.17, 0.22, 0.30, 0.97))
    draw_rect(opt, Color(C_GOLD_XL.r, C_GOLD_XL.g, C_GOLD_XL.b, 0.60 + 0.40 * pulse), false, 2.0 + pulse)
    draw_diamond_shape(Vector2(opt.position.x + 20.0, opt.position.y + 23.0), 6.0, C_GOLD_XL)
    text_left(Texts.t("tutorial.demo.quest_option"), opt.position.x + 36.0, opt.position.y + 12.0, 15, C_GOLD_XL, 3)
    var ax := opt.position.x - 18.0 - 7.0 * pulse
    var ay := opt.position.y + opt.size.y * 0.5
    draw_colored_polygon(PackedVector2Array([Vector2(ax - 20.0, ay), Vector2(ax + 4.0, ay - 13.0), Vector2(ax + 4.0, ay + 13.0)]), C_OUTLINE)
    draw_colored_polygon(PackedVector2Array([Vector2(ax - 15.0, ay), Vector2(ax + 1.0, ay - 9.0), Vector2(ax + 1.0, ay + 9.0)]), C_GOLD_XL)
    var opt2 := Rect2(sx + 332.0, sy + 222.0, 380.0, 34.0)
    draw_rect(opt2.grow(2.0), C_OUTLINE)
    draw_rect(opt2, Color(0.07, 0.10, 0.15, 0.92))
    draw_rect(opt2, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.35), false, 1.0)
    text_left(Texts.t("tutorial.demo.quest_later"), opt2.position.x + 22.0, opt2.position.y + 8.0, 13, C_MUTED, 2)
    var ec := Vector2(sx + 782.0, sy + 228.0)
    draw_keycap(ec, 100.0, 40.0, "Enter", pulse, 17)


func _tour_stage_combat(stage: Rect2, now: float) -> void:
    var sx := stage.position.x
    var sy := stage.position.y
    var sw := fposmod(now, 1.6)
    var flash := clampf(1.0 - absf(sw - 0.55) / 0.18, 0.0, 1.0)
    draw_hero_marker(Vector2(sx + 132.0, sy + 152.0), 22.0, now)
    draw_icon("icon_espada_hierro", Vector2(sx + 166.0, sy + 78.0), 64.0)
    var cc := Vector2(sx + 268.0, sy + 144.0)
    draw_arc(cc, 78.0, -1.25 + 0.6 * sin(now * 3.5), 0.55 + 0.6 * sin(now * 3.5), 22, Color(C_GOLD_XL.r, C_GOLD_XL.g, C_GOLD_XL.b, 0.75), 7.0, true)
    draw_arc(cc, 98.0, -0.95 + 0.6 * sin(now * 3.5), 0.25 + 0.6 * sin(now * 3.5), 22, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.38), 4.0, true)
    var cr := Rect2(sx + 410.0, sy + 82.0, 112.0, 108.0)
    draw_rect(cr.grow(4.0), C_OUTLINE)
    draw_rect(cr, Color("5c6b3a").lerp(Color(1, 1, 1), flash * 0.75))
    draw_rect(cr, C_OUTLINE, false, 2.5)
    draw_rect(Rect2(cr.position.x + 24.0, cr.position.y + 32.0, 20.0, 16.0), Color(1, 1, 1))
    draw_rect(Rect2(cr.position.x + 68.0, cr.position.y + 32.0, 20.0, 16.0), Color(1, 1, 1))
    draw_rect(Rect2(cr.position.x + 32.0, cr.position.y + 38.0, 8.0, 8.0), C_OUTLINE)
    draw_rect(Rect2(cr.position.x + 76.0, cr.position.y + 38.0, 8.0, 8.0), C_OUTLINE)
    draw_colored_polygon(PackedVector2Array([Vector2(cr.position.x + 20.0, cr.position.y + 74.0), Vector2(cr.position.x + 38.0, cr.position.y + 74.0), Vector2(cr.position.x + 29.0, cr.position.y + 98.0)]), C_GOLD_XL)
    draw_colored_polygon(PackedVector2Array([Vector2(cr.position.x + 74.0, cr.position.y + 74.0), Vector2(cr.position.x + 92.0, cr.position.y + 74.0), Vector2(cr.position.x + 83.0, cr.position.y + 98.0)]), C_GOLD_XL)
    if flash > 0.05:
        var fc := cr.get_center()
        for k in 8:
            var aa := float(k) * TAU / 8.0 + 0.2
            draw_line(fc + Vector2(cos(aa), sin(aa)) * 30.0, fc + Vector2(cos(aa), sin(aa)) * (68.0 + 16.0 * flash), Color(C_GOLD_XL.r, C_GOLD_XL.g, C_GOLD_XL.b, flash), 4.0, true)
    var bc := Vector2(sx + 650.0, sy + 128.0)
    var bp := 0.5 + 0.5 * sin(now * 3.0)
    draw_circle(bc, 58.0 + 5.0 * bp, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.10 + 0.08 * bp))
    draw_icon("icon_bag", bc - Vector2(42.0, 42.0), 84.0)
    draw_rect(Rect2(bc.x - 46.0, bc.y + 46.0, 92.0, 3.0), Color(0.0, 0.0, 0.0, 0.35))
    for k in 5:
        var ep := fposmod(now * 0.75 + float(k) * 0.2, 1.0)
        var ang := -PI * (0.25 + float(k) * 0.125)
        var dist := 60.0 + ep * 66.0
        var coin := bc + Vector2(cos(ang), sin(ang)) * dist + Vector2(0.0, ep * ep * 70.0)
        draw_icon("icon_aureus", coin - Vector2(13.0, 13.0), 26.0)
    var ky := sy + 246.0
    draw_keycap(Vector2(sx + 576.0, ky), keycap_width("Espacio", 18), 44.0, "Espacio", 0.5 + 0.5 * sin(now * 5.0), 18)
    draw_keycap(Vector2(sx + 676.0, ky), 46.0, 44.0, "J", 0.5 - 0.5 * sin(now * 5.0), 18)
    draw_keycap(Vector2(sx + 738.0, ky), 46.0, 44.0, "X", 0.25 + 0.6 * clampf(sin(now * 1.8), 0.0, 1.0), 17)


func _tour_stage_party(stage: Rect2, now: float) -> void:
    var sx := stage.position.x
    var sy := stage.position.y
    var cx := sx + 426.0
    for i in 7:
        var dx := cx + (float(i) - 3.0) * 24.0
        var col: Color = BOND_COLORS[i]
        draw_tour_diamond(Vector2(dx, sy + 18.0), 5.5, Color(col.r, col.g, col.b, 0.6 + 0.35 * sin(now * 2.0 + float(i) * 0.5)))
    var names := [Texts.t("tutorial.demo.you"), "Aria", "Bryn"]
    var xs := [sx + 196.0, sx + 426.0, sx + 656.0]
    var ay := sy + 112.0
    draw_dotted_line(Vector2(xs[0] + 40.0, ay), Vector2(xs[1] - 40.0, ay), Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.45), 12.0, 2.0)
    draw_dotted_line(Vector2(xs[1] + 40.0, ay), Vector2(xs[2] - 40.0, ay), Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.45), 12.0, 2.0)
    for i in 3:
        var c := Vector2(xs[i], ay)
        draw_circle(c, 40.0, Color(0.04, 0.07, 0.11, 0.95))
        draw_arc(c, 40.0, 0.0, TAU, 32, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.4 + 0.3 * sin(now * 2.5 + float(i) * 1.4)), 3.0, true)
        draw_hero_marker(c, 18.0, now, false)
        text_center(str(names[i]), c.x, ay + 48.0, 13, C_GOLD_L, 3)
        if i == 0:
            draw_diamond_shape(Vector2(c.x, ay - 54.0), 8.0, C_GOLD_XL)
    var b1 := Rect2(sx + 62.0, sy + 28.0, 178.0, 36.0)
    var b2 := Rect2(sx + 500.0, sy + 28.0, 190.0, 36.0)
    for bi in 2:
        var br: Rect2 = b1 if bi == 0 else b2
        draw_rect(br.grow(2.5), C_OUTLINE)
        draw_rect(br, Color(0.08, 0.12, 0.18, 0.95))
        draw_rect(br, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.5), false, 1.0)
        var lw := (br.size.x - 44.0) * (0.7 + 0.25 * sin(now * 2.4 + float(bi) * 1.3))
        draw_rect(Rect2(br.position.x + 16.0, br.position.y + 15.0, lw, 6.0), Color(C_CREAM.r, C_CREAM.g, C_CREAM.b, 0.75))
    var t1 := Vector2(sx + 360.0, sy + 200.0)
    var t2 := Vector2(sx + 520.0, sy + 200.0)
    draw_icon("icon_bag", t1 - Vector2(17.0, 17.0), 34.0)
    draw_icon("icon_aureus", t2 - Vector2(17.0, 17.0), 34.0)
    var off := 6.0 * sin(now * 4.0)
    draw_line(t1 + Vector2(24.0, -5.0), t2 + Vector2(-24.0, -5.0), C_GOLD_XL, 2.5, true)
    draw_colored_polygon(PackedVector2Array([t2 + Vector2(-18.0, -5.0), t2 + Vector2(-28.0, -11.0), t2 + Vector2(-28.0, 1.0)]), C_GOLD_XL)
    draw_line(t1 + Vector2(24.0, 8.0), t2 + Vector2(-24.0, 8.0), Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.55), 2.0, true)
    draw_colored_polygon(PackedVector2Array([t1 + Vector2(18.0, 8.0 + off * 0.4), t1 + Vector2(28.0, 2.0 + off * 0.4), t1 + Vector2(28.0, 14.0 + off * 0.4)]), Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.75))
    var ky := sy + 242.0
    var tags := [Texts.t("tutorial.tag.chat"), Texts.t("tutorial.tag.group"), Texts.t("tutorial.tag.trade")]
    var keys := ["Y", "P", "I"]
    for i in 3:
        var kx := cx + (float(i) - 1.0) * 190.0
        draw_keycap(Vector2(kx, ky), 52.0, 40.0, str(keys[i]), 0.5 + 0.5 * sin(now * 3.0 + float(i) * 1.1), 18)
        text_center(str(tags[i]), kx, ky + 25.0, 12, C_GOLD_L, 2)


# ---------- panel de equipo (centro) ----------
