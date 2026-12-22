extends Control
# HUD temático: marcos de pixel-art con bordes detallados, tarjeta de estado,
# panel de ambiente y aviso emergente.

const TEX_FRAME = preload("res://assets/ui/frame.png")
const TEX_RIBBON = preload("res://assets/ui/ribbon.png")
const TEX_BAR_BG = preload("res://assets/ui/bar_bg.png")
const TEX_BAR_FILL = preload("res://assets/ui/bar_fill.png")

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


func draw_divider(x: float, y: float, w: float) -> void:
    var mid := x + w * 0.5
    draw_line(Vector2(x, y), Vector2(mid - 10, y), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.8), 1.0)
    draw_line(Vector2(mid + 10, y), Vector2(x + w, y), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.8), 1.0)
    draw_rect(Rect2(mid - 3, y - 3, 6, 6), C_GOLD)
    draw_rect(Rect2(mid - 1, y - 1, 2, 2), C_GOLD_XL)


func _draw() -> void:
    if combat == null:
        return
    var W := size.x
    var H := size.y
    draw_status_card()
    draw_env_panel(W)
    draw_toast(W, H)
    draw_hint(W, H)
    draw_footer(W, H)


# ---------- tarjeta de estado (arriba izquierda) ----------

func draw_status_card() -> void:
    var card := Rect2(18, 14, 356, 160)
    draw_style_box(sb_frame, card)
    var cx := card.position.x + 22
    var cy := card.position.y + 16

    draw_icon("icon_sword", Vector2(card.position.x + 26, cy + 2), 16)
    text_left(title.to_upper(), cx + 22, cy, 19, C_GOLD_L, 4)
    if combat.state != 0:
        var st_txt := "DERRIBADO"
        if combat.state == 2:
            st_txt = "MUERTO · %.1f s" % maxf(0.0, float(combat.state_t))
        elif combat.state == 3:
            st_txt = "REAPARECIENDO"
        text_right(st_txt, card.position.x + card.size.x - 22, cy + 4, 12, Color("ff8a72"), 4)
    elif combat.protect_t > 0.0:
        text_right("PROTEGIDO %.1f s" % float(combat.protect_t), card.position.x + card.size.x - 22, cy + 4, 11, C_TEAL, 4)
    cy += 28

    # barra de PV
    draw_icon("icon_heart", Vector2(cx - 2, cy), 32)
    var bar_rect := Rect2(cx + 38, cy + 8, 194, 22)
    draw_style_box(sb_bar_bg, bar_rect)
    var ratio := clampf(float(combat.hp) / maxf(float(combat.hp_max), 1.0), 0.0, 1.0)
    if ratio > 0.0:
        var fw := maxf(10.0, (bar_rect.size.x - 10.0) * ratio)
        draw_style_box(sb_bar_fill, Rect2(bar_rect.position.x + 5, bar_rect.position.y + 5, fw, 12))
    var hp_txt := "%d / %d" % [int(ceil(combat.hp)), int(combat.hp_max)]
    text_right(hp_txt, card.position.x + card.size.x - 22, cy + 12, 15, C_CREAM, 4)
    cy += 38

    # ataque, defensa y monedero Aureus
    draw_icon("icon_sword", Vector2(cx, cy), 16)
    text_left("Ataque %d" % int(combat.atk), cx + 20, cy, 14, C_CREAM, 4)
    draw_icon("icon_shield", Vector2(cx + 128, cy), 16)
    text_left("Defensa %d" % int(combat.def), cx + 148, cy, 14, C_CREAM, 4)
    draw_icon("icon_aureus", Vector2(cx + 262, cy + 1), 16)
    text_right(str(int(combat.aureus)), card.position.x + card.size.x - 22, cy + 1, 14, C_GOLD_L, 4)

    # nivel y experiencia (Fase 4)
    cy += 24
    text_left("Nivel %d" % int(combat.level), cx, cy, 13, C_GOLD_L, 4)
    var xp_next: int = int(combat.xp_to_next())
    var xp_label := "NIVEL MÁXIMO" if xp_next <= 0 else "XP %d / %d" % [int(combat.xp), xp_next]
    text_right(xp_label, card.position.x + card.size.x - 22, cy, 12, C_CREAM, 4)
    var xbar := Rect2(cx, cy + 20.0, card.size.x - 44.0, 18.0)
    draw_style_box(sb_bar_bg, xbar)
    if xp_next > 0:
        var xr := clampf(float(combat.xp) / float(xp_next), 0.0, 1.0)
        if xr > 0.0:
            draw_style_box(sb_bar_fill, Rect2(xbar.position.x + 5.0, xbar.position.y + 5.0, maxf(8.0, (xbar.size.x - 10.0) * xr), 8.0))


# ---------- panel de ambiente (arriba derecha) ----------

func draw_env_panel(W: float) -> void:
    var pw := 372.0
    var content_w := pw - 44.0
    var env_wrap := wrap_lines(env_lines, content_w, 13)
    var look_wrap := wrap_lines(look_lines, content_w, 13)
    var ph := 14.0 + 26.0 + env_wrap.size() * 18.0 + 22.0 + look_wrap.size() * 18.0
    if debug_line != "":
        ph += 26.0
    ph += 14.0
    var rect := Rect2(W - 18.0 - pw, 14, pw, ph)
    draw_style_box(sb_frame, rect)
    var cx := rect.position.x + 22
    var cy := rect.position.y + 14
    draw_icon("icon_clock", Vector2(cx, cy + 2), 16)
    text_left(env_title, cx + 22, cy, 17, C_GOLD_L, 4)
    cy += 26
    for line in env_wrap:
        text_left(line, cx, cy, 13, C_CREAM, 3)
        cy += 18.0
    cy += 6.0
    draw_divider(cx, cy + 4, content_w)
    cy += 16.0
    for line in look_wrap:
        text_left(line, cx, cy, 13, C_MUTED, 3)
        cy += 18.0
    if debug_line != "":
        cy += 4.0
        text_left(debug_line, cx, cy, 12, Color(C_MUTED.r, C_MUTED.g, C_MUTED.b, 0.7), 3)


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


# ---------- panel de equipo (centro) ----------
