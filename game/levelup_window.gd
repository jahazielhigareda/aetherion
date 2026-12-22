extends Control
# Ventana de subida de nivel (Fase 4): muestra el nuevo nivel y lo que gana el personaje.
# No bloquea el juego: se cierra sola a los pocos segundos o con Enter/Esc/E o el botón
# Continuar. La abre preview.gd (_show_level_up) y los datos salen de combat.gd y data.json.

const GameData = preload("res://game_data.gd")
const TEX_FRAME = preload("res://assets/ui/frame.png")
const TEX_RIBBON = preload("res://assets/ui/ribbon.png")

const C_CREAM := Color("f2e6c8")
const C_MUTED := Color("b8ae94")
const C_GOLD := Color("ca9c52")
const C_GOLD_L := Color("f4d696")
const C_GOLD_XL := Color("fff2ce")
const C_OUTLINE := Color("0a0d14")

const SCREEN_W := 1280.0
const SCREEN_H := 720.0
const WIN_W := 520.0
const WIN_H := 300.0

var game = null
var level := 1
var levels := 1
var hover_pos := Vector2(-1, -1)
var font: Font
var sb_frame: StyleBoxTexture
var sb_ribbon: StyleBoxTexture


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    visible = false
    size = Vector2(SCREEN_W, SCREEN_H)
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


# ---------- geometría ----------

func win_origin() -> Vector2:
    return Vector2((SCREEN_W - WIN_W) * 0.5, (SCREEN_H - WIN_H) * 0.5 - 24.0)


func panel_rect() -> Rect2:
    return Rect2(win_origin(), Vector2(WIN_W, WIN_H))


func continue_rect() -> Rect2:
    var o := win_origin()
    return Rect2(o.x + (WIN_W - 180.0) * 0.5, o.y + WIN_H - 68.0, 180.0, 40.0)


# ---------- estado ----------

func show_level(p_level: int, p_levels: int) -> void:
    level = maxi(1, p_level)
    levels = maxi(1, p_levels)
    hover_pos = Vector2(-1, -1)
    visible = true
    queue_redraw()


func close() -> void:
    visible = false
    hover_pos = Vector2(-1, -1)


func _process(_delta: float) -> void:
    if visible:
        hover_pos = get_local_mouse_position()
        queue_redraw()


# Devuelve true si el clic cae dentro de la ventana (se consume aunque no sea el botón).
func on_press(pos: Vector2) -> bool:
    if not visible or not panel_rect().has_point(pos):
        return false
    if continue_rect().has_point(pos) and game != null:
        game._close_level_up()
    return true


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


func text_right(s: String, right_x: float, top: float, sz: int, col: Color, outline: int = 0) -> void:
    var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
    text_left(s, right_x - w, top, sz, col, outline)


# ---------- dibujo ----------

func _draw() -> void:
    if font == null or not visible:
        return
    var o := win_origin()
    draw_style_box(sb_frame, panel_rect())
    draw_style_box(sb_ribbon, Rect2(o.x + (WIN_W - 260.0) * 0.5, o.y - 18.0, 260.0, 34.0))
    text_center("SUBIDA DE NIVEL", o.x + WIN_W * 0.5, o.y - 11.0, 16, C_GOLD_XL, 5)
    text_center("¡Nivel %d!" % level, o.x + WIN_W * 0.5, o.y + 36.0, 34, C_GOLD_L, 6)

    var hp_g: int = int(round(GameData.progression_value("hp_per_level", 10.0))) * levels
    var atk_g: int = int(round(GameData.progression_value("atk_per_level", 1.0))) * levels
    var def_g: int = int(round(GameData.progression_value("def_per_level", 1.0))) * levels
    var rows := [["PV máximos", "+%d" % hp_g], ["Ataque", "+%d" % atk_g], ["Defensa", "+%d" % def_g]]
    var y := o.y + 104.0
    for row in rows:
        var r := Rect2(o.x + 70.0, y, WIN_W - 140.0, 30.0)
        draw_rect(r, Color(0.07, 0.10, 0.15, 0.9))
        draw_rect(r, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.45), false, 1.0)
        text_left(String(row[0]), r.position.x + 18.0, r.position.y + 6.0, 15, C_CREAM, 3)
        text_right(String(row[1]), r.end.x - 18.0, r.position.y + 6.0, 15, C_GOLD_L, 3)
        y += 36.0

    var xp_next: int = int(GameData.xp_to_next(level))
    var xp_line := "Nivel máximo alcanzado"
    if xp_next > 0:
        var cur_xp := 0
        if game != null and game.combat != null:
            cur_xp = int(game.combat.xp)
        xp_line = "XP para el nivel %d: %d / %d" % [level + 1, cur_xp, xp_next]
    text_center(xp_line, o.x + WIN_W * 0.5, y + 4.0, 12, C_MUTED, 3)

    var br := continue_rect()
    var hov := br.has_point(hover_pos)
    draw_rect(Rect2(br.position - Vector2(2, 2), br.size + Vector2(4, 4)), C_OUTLINE)
    draw_rect(br, Color(0.13, 0.19, 0.28, 0.95) if hov else Color(0.07, 0.10, 0.15, 0.95))
    draw_rect(br, C_GOLD_L if hov else C_GOLD, false, 2.0 if hov else 1.0)
    text_center("Continuar", br.position.x + br.size.x * 0.5, br.position.y + 10.0, 15, C_GOLD_XL, 3)
    text_center("Enter / Esc / clic para cerrar · se cierra solo en unos segundos", o.x + WIN_W * 0.5, o.y + WIN_H - 22.0, 11, C_MUTED)
