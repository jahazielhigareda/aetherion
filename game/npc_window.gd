extends Control
# Ventana de diálogo con NPC (Fase 3): retrato, nombre, título, texto envuelto y
# opciones clicables. Las opciones las construye preview.gd (show_dialogue_node) y
# cada clic llama a game.dialogue_choose(id). Esc/X los cierra desde preview.gd.

const TEX_FRAME = preload("res://assets/ui/frame.png")
const TEX_RIBBON = preload("res://assets/ui/ribbon.png")
const Texts = preload("res://texts.gd")

const C_CREAM := Color("f2e6c8")
const C_MUTED := Color("b8ae94")
const C_GOLD := Color("ca9c52")
const C_GOLD_L := Color("f4d696")
const C_GOLD_XL := Color("fff2ce")
const C_OUTLINE := Color("0a0d14")

const WIN_W := 720.0
const SCREEN_W := 1280.0
const SCREEN_H := 720.0
const TEXT_SIZE := 15
const TEXT_LH := 22.0
const BODY_X := 34.0
const BODY_Y := 124.0
const BODY_W := WIN_W - 68.0
const OPT_H := 40.0
const OPT_STEP := 46.0
const OPTS_Y0 := 132.0

var game = null
var npc_id := ""
var npc_name := ""
var npc_title := ""
var sheet_path := ""
var body := ""
var options: Array = []
var tutorial_highlight := ""
var body_lines: Array = []
var opts_y := OPTS_Y0
var win_h := 320.0
var hover_pos := Vector2(-1, -1)
var font: Font
var sb_frame: StyleBoxTexture
var sb_ribbon: StyleBoxTexture
var sheet_cache := {}


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    visible = false
    font = ThemeDB.fallback_font
    sb_frame = make_box(TEX_FRAME, 24, 24, 24, 24)
    sb_ribbon = make_box(TEX_RIBBON, 14, 10, 14, 10)


func make_box(tex: Texture2D, l: int, t: int, r: int, b: int) -> StyleBoxTexture:
    var sb := StyleBoxTexture.new()
    sb.texture = tex
    sb.texture_margin_left = l
    sb.texture_margin_right = r
    sb.texture_margin_top = t
    sb.texture_margin_bottom = b
    sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
    sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
    return sb


func show_node(p_npc_id: String, p_name: String, p_title: String, p_sheet: String, p_text: String, p_options: Array) -> void:
    npc_id = p_npc_id
    npc_name = p_name
    npc_title = p_title
    sheet_path = p_sheet
    body = p_text
    options = p_options.duplicate(true)
    body_lines = wrap_lines(body, BODY_W - 8.0, TEXT_SIZE)
    opts_y = OPTS_Y0 + body_lines.size() * TEXT_LH
    win_h = maxf(260.0, opts_y + options.size() * OPT_STEP + 34.0)
    size = Vector2(WIN_W, win_h)
    position = Vector2((SCREEN_W - WIN_W) * 0.5, (SCREEN_H - win_h) * 0.5 - 4.0)
    hover_pos = Vector2(-1, -1)
    visible = true
    mouse_filter = Control.MOUSE_FILTER_STOP
    queue_redraw()


func close() -> void:
    visible = false
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    tutorial_highlight = ""
    options.clear()
    npc_id = ""
    hover_pos = Vector2(-1, -1)


func is_open() -> bool:
    return visible and npc_id != ""


func option_rect(i: int) -> Rect2:
    return Rect2(32.0, opts_y + i * OPT_STEP, WIN_W - 64.0, OPT_H)


func option_index_at(pos: Vector2) -> int:
    for i in options.size():
        if option_rect(i).has_point(pos):
            return i
    return -1


func portrait_rect() -> Rect2:
    return Rect2(34, 34, 72, 72)


func _process(delta: float) -> void:
    if visible:
        queue_redraw()


# ---------- texto ----------

func text_left(s: String, x: float, top: float, sz: int, col: Color, outline: int = 0) -> float:
    var base := top + font.get_ascent(sz)
    if outline > 0:
        draw_string_outline(font, Vector2(x, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, outline, Color(C_OUTLINE.r, C_OUTLINE.g, C_OUTLINE.b, col.a))
    draw_string(font, Vector2(x, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
    return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x


func text_center(s: String, cx: float, top: float, sz: int, col: Color, outline: int = 0) -> void:
    var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
    text_left(s, cx - w * 0.5, top, sz, col, outline)


func wrap_lines(s: String, max_w: float, sz: int) -> Array:
    var out: Array = []
    for para in s.split("\n", true):
        var cur := ""
        for w in para.split(" ", false):
            var trial := w if cur == "" else cur + " " + w
            if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > max_w:
                out.append(cur)
                cur = w
            else:
                cur = trial
        if cur != "":
            out.append(cur)
    return out


func sheet_tex(path: String) -> Texture2D:
    if path == "":
        return null
    if not sheet_cache.has(path):
        sheet_cache[path] = load(path) if ResourceLoader.exists(path) else null
    return sheet_cache[path]


# ---------- interacción ----------

func on_press(pos: Vector2) -> void:
    if not visible:
        return
    var i := option_index_at(pos)
    if i >= 0 and i < options.size() and game != null:
        game.dialogue_choose(str(options[i]["id"]))


func _gui_input(event: InputEvent) -> void:
    if not visible:
        return
    accept_event()
    if event is InputEventMouseMotion:
        hover_pos = event.position
        queue_redraw()
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        hover_pos = event.position
        on_press(event.position)
        queue_redraw()


# ---------- dibujo ----------

func _draw() -> void:
    if font == null:
        return
    draw_style_box(sb_frame, Rect2(0, 0, WIN_W, win_h))
    draw_style_box(sb_ribbon, Rect2((WIN_W - 240.0) * 0.5, -18.0, 240.0, 34.0))
    text_center("DIÁLOGO", WIN_W * 0.5, -11.0, 16, C_GOLD_XL, 5)

    # cabecera: retrato, nombre y título
    var pr := portrait_rect()
    draw_rect(pr, Color(0.05, 0.08, 0.13, 0.9))
    draw_rect(pr, C_OUTLINE, false, 2.0)
    draw_rect(Rect2(pr.position + Vector2(2, 2), pr.size - Vector2(4, 4)), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.4), false, 1.0)
    var tex := sheet_tex(sheet_path)
    if tex != null:
        draw_texture_rect_region(tex, Rect2(pr.position.x + 5, pr.position.y + 5, 62, 62), Rect2(0, 0, 32, 32))
    text_left(npc_name, 120, 30, 21, C_GOLD_L, 4)
    text_left(npc_title, 120, 58, 12, C_MUTED, 3)
    draw_line(Vector2(32, 114), Vector2(WIN_W - 32, 114), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.45), 1.0)

    # texto
    for i in body_lines.size():
        text_left(String(body_lines[i]), BODY_X, BODY_Y + i * TEXT_LH, TEXT_SIZE, C_CREAM, 3)

    # opciones
    for i in options.size():
        var r := option_rect(i)
        var hov := r.has_point(hover_pos)
        draw_rect(Rect2(r.position - Vector2(2, 2), r.size + Vector2(4, 4)), C_OUTLINE)
        draw_rect(r, Color(0.13, 0.19, 0.28, 0.95) if hov else Color(0.07, 0.10, 0.15, 0.95))
        draw_rect(r, C_GOLD_L if hov else C_GOLD, false, 2.0 if hov else 1.0)
        draw_rect(Rect2(r.position.x + 7.0, r.position.y + 17.0, 6.0, 6.0), C_GOLD_L if hov else C_GOLD)
        var label := str(options[i].get("label", ""))
        text_left(label, r.position.x + 22.0, r.position.y + 10.0, 14, C_GOLD_XL if hov else C_CREAM, 3)

    # Fase E: señalamiento de la opción que pide el tutorial (marco, flecha y etiqueta).
    if tutorial_highlight != "":
        for i in options.size():
            if str(options[i].get("id", "")) != tutorial_highlight:
                continue
            var hr := option_rect(i)
            var now := Time.get_ticks_msec() * 0.001
            var pulse := 0.5 + 0.5 * sin(now * 5.0)
            draw_rect(hr.grow(7.0 + 3.0 * pulse), Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.10 + 0.14 * pulse))
            draw_rect(hr.grow(4.0), Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.55 + 0.40 * pulse), false, 2.0 + pulse)
            var ay := hr.position.y + hr.size.y * 0.5
            var ax := hr.position.x - 20.0 - 6.0 * pulse
            draw_colored_polygon(PackedVector2Array([Vector2(ax - 20.0, ay), Vector2(ax + 4.0, ay - 15.0), Vector2(ax + 4.0, ay + 15.0)]), C_OUTLINE)
            draw_colored_polygon(PackedVector2Array([Vector2(ax - 16.0, ay), Vector2(ax, ay - 11.0), Vector2(ax, ay + 11.0)]), C_GOLD_XL)
            var tag := Texts.t("tutorial.option_tag")
            var tw := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
            var tr := Rect2(hr.end.x - tw - 40.0, hr.position.y + 11.0, tw + 24.0, 18.0)
            draw_rect(tr, Color(0.24, 0.17, 0.07, 0.92))
            draw_rect(tr, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.65 + 0.35 * pulse), false, 1.0)
            text_center(tag, tr.position.x + tr.size.x * 0.5, tr.position.y + 3.0, 10, C_GOLD_XL, 2)
            break

    text_center("Elige una opción · Esc para cerrar", WIN_W * 0.5, win_h - 28.0, 11, C_MUTED)
