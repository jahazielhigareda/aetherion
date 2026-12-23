extends Control
# Ventana de chat (Fase 5): registro de mensajes (Todos / Grupo) y campo de texto.
# El registro y la autoridad viven en preview.gd (chat_log, send_chat, _host_chat, c2s_chat, s2c_chat).
# Se abre con Y, se envía con Enter y se cierra con Esc. El prefijo "/g " elige el canal de grupo.

const TEX_FRAME = preload("res://assets/ui/frame.png")

const C_CREAM := Color("f2e6c8")
const C_MUTED := Color("b8ae94")
const C_GOLD := Color("ca9c52")
const C_GOLD_L := Color("f4d696")
const C_TEAL := Color("9ce8ec")
const C_OUTLINE := Color("0a0d14")

const LOG_X := 18.0
const LOG_W := 430.0
const SCREEN_H := 720.0
const BOTTOM_Y := 620.0
const INPUT_H := 36.0
const LINE_H := 18.0
const MAX_LINES := 8
const MAX_LEN := 140
const TEXT_SIZE := 13

var game = null
var font: Font
var sb_frame: StyleBoxTexture
var sb_input: StyleBoxFlat
var sb_input_focus: StyleBoxFlat
var input: LineEdit
var opened := false


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    size = Vector2(1280, SCREEN_H)
    font = ThemeDB.fallback_font
    sb_frame = make_box(TEX_FRAME, 24, 24, 24, 24)
    sb_input = StyleBoxFlat.new()
    sb_input.bg_color = Color(0.05, 0.07, 0.11, 0.95)
    sb_input.border_color = C_GOLD
    sb_input.set_border_width_all(1)
    sb_input.content_margin_left = 12.0
    sb_input.content_margin_right = 12.0
    sb_input.content_margin_top = 5.0
    sb_input.content_margin_bottom = 5.0
    sb_input_focus = sb_input.duplicate()
    sb_input_focus.border_color = C_GOLD_L
    sb_input_focus.set_border_width_all(2)
    input = LineEdit.new()
    input.max_length = MAX_LEN
    input.visible = false
    input.placeholder_text = "Mensaje…  (/g para grupo · Enter envía · Esc cierra)"
    input.add_theme_font_size_override("font_size", 14)
    input.add_theme_color_override("font_color", C_CREAM)
    input.add_theme_color_override("font_placeholder_color", Color("8f8672"))
    input.add_theme_color_override("caret_color", C_GOLD_L)
    input.add_theme_stylebox_override("normal", sb_input)
    input.add_theme_stylebox_override("focus", sb_input_focus)
    input.position = Vector2(LOG_X, BOTTOM_Y - INPUT_H)
    input.size = Vector2(LOG_W, INPUT_H)
    input.text_submitted.connect(_on_text_submitted)
    add_child(input)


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


# ---------- estado ----------

func open_input() -> void:
    opened = true
    input.text = ""
    input.position = Vector2(LOG_X, BOTTOM_Y - INPUT_H)
    input.size = Vector2(LOG_W, INPUT_H)
    input.visible = true
    input.grab_focus()
    queue_redraw()


func close_input() -> void:
    var was_open := opened
    opened = false
    input.visible = false
    input.release_focus()
    queue_redraw()
    if was_open and game != null and game.has_method("cue_play"):
        game.cue_play("ventana_cerrar")


func is_open() -> bool:
    return opened


func set_text(t: String) -> void:
    input.text = t


# Envía el texto escrito (lo usa el Enter del LineEdit y las pruebas). Cierra el campo.
func submit() -> bool:
    if not opened:
        return false
    return _on_text_submitted(input.text)


func _on_text_submitted(raw: String) -> bool:
    var ok := false
    if game != null:
        ok = game.send_chat(raw)
    close_input()
    return ok


func _input(event: InputEvent) -> void:
    if opened and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
        close_input()
        get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
    if opened or (game != null and not game.chat_log.is_empty()):
        queue_redraw()


# ---------- texto ----------

func wrap_lines(s: String, max_w: float, sz: int) -> Array:
    var out: Array = []
    var cur := ""
    for w in s.split(" ", false):
        var trial := w if cur == "" else cur + " " + w
        if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > max_w:
            out.append(cur)
            cur = w
        else:
            cur = trial
    if cur != "":
        out.append(cur)
    return out


# Últimas líneas visibles (de la más antigua a la más reciente), ya envueltas y con color.
func chat_lines() -> Array:
    var out: Array = []
    if game == null:
        return out
    var me: int = game.local_actor_id()
    var log: Array = game.chat_log
    var i: int = log.size() - 1
    while i >= 0 and out.size() < MAX_LINES:
        var e: Dictionary = log[i]
        var channel := str(e.get("channel", "all"))
        var pid := int(e.get("pid", 0))
        var col: Color = C_CREAM
        if channel == "group":
            col = C_TEAL
        if pid == me:
            col = C_GOLD_L
        var prefix := "[Grupo] " if channel == "group" else ""
        var full := "%s%s: %s" % [prefix, str(e.get("name", "")), str(e.get("text", ""))]
        var wrapped: Array = wrap_lines(full, LOG_W - 30.0, TEXT_SIZE)
        if out.size() + wrapped.size() > MAX_LINES:
            var take: int = MAX_LINES - out.size()
            if take > 0:
                var cut: Array = wrapped.slice(0, take)
                cut[take - 1] = str(cut[take - 1]) + "…"
                for k in range(take - 1, -1, -1):
                    out.push_front({"text": str(cut[k]), "col": col})
            break
        for k in range(wrapped.size() - 1, -1, -1):
            out.push_front({"text": str(wrapped[k]), "col": col})
        i -= 1
    return out


func _draw() -> void:
    if font == null:
        return
    var lines: Array = chat_lines()
    var bottom: float = BOTTOM_Y
    if opened:
        bottom -= INPUT_H + 4.0
    if not lines.is_empty():
        var box_h: float = lines.size() * LINE_H + 18.0
        var rect := Rect2(LOG_X, bottom - box_h, LOG_W, box_h)
        draw_style_box(sb_frame, rect)
        var y: float = rect.position.y + 8.0
        for l in lines:
            var col: Color = l["col"]
            var base := y + font.get_ascent(TEXT_SIZE)
            draw_string_outline(font, Vector2(rect.position.x + 15.0, base), str(l["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE, 3, Color(C_OUTLINE.r, C_OUTLINE.g, C_OUTLINE.b, col.a))
            draw_string(font, Vector2(rect.position.x + 15.0, base), str(l["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE, col)
            y += LINE_H
