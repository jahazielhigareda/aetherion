extends Control
# Diario de misiones (Fase D): ventana modal con las misiones en curso, las listas para
# entregar y el recuento de completadas. Los datos salen de preview.quest_log_entries()
# (Quests.all_defs() y el estado del jugador o de su cuenta en red). Se abre con Tab;
# Tab, Esc o el botón Cerrar la cierran.

const TEX_FRAME = preload("res://assets/ui/frame.png")
const TEX_RIBBON = preload("res://assets/ui/ribbon.png")
const Texts = preload("res://texts.gd")

const C_CREAM := Color("f2e6c8")
const C_MUTED := Color("b8ae94")
const C_GOLD := Color("ca9c52")
const C_GOLD_L := Color("f4d696")
const C_GOLD_XL := Color("fff2ce")
const C_TEAL := Color("9ce8ec")
const C_OUTLINE := Color("0a0d14")

const SCREEN_W := 1280.0
const SCREEN_H := 720.0
const WIN_W := 780.0
const WIN_H := 640.0
const ROW_H := 62.0
const ROW_GAP := 3.0
const DESC_SIZE := 11

var game = null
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
    return Vector2((SCREEN_W - WIN_W) * 0.5, (SCREEN_H - WIN_H) * 0.5)


func panel_rect() -> Rect2:
    return Rect2(win_origin(), Vector2(WIN_W, WIN_H))


func close_rect() -> Rect2:
    var o := win_origin()
    return Rect2(o.x + (WIN_W - 160.0) * 0.5, o.y + WIN_H - 62.0, 160.0, 34.0)


# ---------- estado ----------

func open() -> void:
    visible = true
    mouse_filter = Control.MOUSE_FILTER_STOP
    hover_pos = Vector2(-1, -1)
    queue_redraw()


func close() -> void:
    visible = false
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    hover_pos = Vector2(-1, -1)


func is_open() -> bool:
    return visible


func _process(_delta: float) -> void:
    if visible:
        hover_pos = get_local_mouse_position()
        queue_redraw()


func entries() -> Dictionary:
    if game != null and game.has_method("quest_log_entries"):
        return game.quest_log_entries()
    return {"active": [], "ready": [], "done": []}


# Contenido y disposición actual: secciones, filas, textos y botón Cerrar.
func build_layout() -> Dictionary:
    var data: Dictionary = entries()
    var active: Array = data.get("active", [])
    var ready: Array = data.get("ready", [])
    var done: Array = data.get("done", [])
    var o := win_origin()
    var left := o.x + 34.0
    var right := o.x + WIN_W - 34.0
    var cy := o.y + 54.0
    var sections: Array = []
    var rows: Array = []
    var header_texts: Array = []
    header_texts.append({"text": Texts.t("questlog.title"), "x": o.x + WIN_W * 0.5, "y": o.y - 11.0, "size": 16, "col": C_GOLD_XL, "align": "center"})
    if done.size() > 0:
        header_texts.append({"text": Texts.t("questlog.done", {"n": done.size()}), "x": right, "y": cy + 1.0, "size": 12, "col": C_MUTED, "align": "right"})
    for sec in [["active", "questlog.active", C_GOLD_L], ["ready", "questlog.ready", C_TEAL]]:
        var list: Array = data.get(str(sec[0]), [])
        if list.is_empty():
            continue
        sections.append({"label": Texts.t(str(sec[1]), {"n": list.size()}), "x": left, "y": cy, "size": 13, "col": sec[2]})
        cy += 22.0
        for item in list:
            if not (item is Dictionary):
                continue
            var r := Rect2(left, cy, right - left, ROW_H)
            var lines: Array = wrap_limited(str(item.get("text", "")), r.size.x - 32.0, DESC_SIZE, 2)
            rows.append({"rect": r, "item": item, "lines": lines, "ready": str(sec[0]) == "ready", "kind": str(sec[0])})
            cy += ROW_H + ROW_GAP
    var empty := active.is_empty() and ready.is_empty()
    var empty_texts: Array = []
    if empty:
        empty_texts.append({"text": Texts.t("questlog.empty"), "x": o.x + WIN_W * 0.5, "y": o.y + 236.0, "size": 18, "col": C_GOLD_L, "align": "center"})
        empty_texts.append({"text": Texts.t("questlog.empty_hint"), "x": o.x + WIN_W * 0.5, "y": o.y + 270.0, "size": 13, "col": C_MUTED, "align": "center"})
    return {
        "title": header_texts,
        "sections": sections,
        "rows": rows,
        "empty": empty_texts,
        "content_bottom": cy,
        "close": Texts.t("questlog.close"),
        "hint": Texts.t("questlog.hint"),
    }


func on_press(pos: Vector2) -> bool:
    if not visible:
        return false
    if close_rect().has_point(pos) and game != null:
        game.close_quest_log()
    return true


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


# ---------- texto ----------

func text_left(s: String, x: float, top: float, sz: int, col: Color, outline: int = 0) -> float:
    var base := top + font.get_ascent(sz)
    if outline > 0:
        draw_string_outline(font, Vector2(x, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, outline, Color(C_OUTLINE.r, C_OUTLINE.g, C_OUTLINE.b, col.a))
    draw_string(font, Vector2(x, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
    return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x


func text_right(s: String, right_x: float, top: float, sz: int, col: Color, outline: int = 0) -> float:
    var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
    text_left(s, right_x - w, top, sz, col, outline)
    return w


func text_center(s: String, cx: float, top: float, sz: int, col: Color, outline: int = 0) -> void:
    var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
    text_left(s, cx - w * 0.5, top, sz, col, outline)


# Parte el texto en líneas de hasta `width` píxeles; como máximo `max_lines`, con «…» al final.
func wrap_limited(text: String, width: float, sz: int, max_lines: int) -> Array:
    var lines: Array = []
    var cur := ""
    var truncated := false
    for w in text.split(" ", false):
        var trial := w if cur == "" else cur + " " + w
        if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > width:
            lines.append(cur)
            cur = w
            if lines.size() >= max_lines:
                truncated = true
                cur = ""
                break
        else:
            cur = trial
    if cur != "" and lines.size() < max_lines:
        lines.append(cur)
    elif cur != "":
        truncated = true
    if truncated and lines.size() >= max_lines:
        var last := str(lines[max_lines - 1])
        while last.length() > 1 and font.get_string_size(last + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > width:
            last = last.substr(0, last.length() - 1)
        lines[max_lines - 1] = last + "…"
    return lines


# ---------- dibujo ----------

func _draw() -> void:
    if font == null or not visible or game == null:
        return
    var lay: Dictionary = build_layout()
    var o := win_origin()
    draw_style_box(sb_frame, panel_rect())
    draw_style_box(sb_ribbon, Rect2(o.x + (WIN_W - 300.0) * 0.5, o.y - 18.0, 300.0, 34.0))
    for t in lay["title"]:
        if str(t["align"]) == "center":
            text_center(str(t["text"]), float(t["x"]), float(t["y"]), int(t["size"]), t["col"], 5 if int(t["size"]) >= 16 else 3)
        else:
            text_right(str(t["text"]), float(t["x"]), float(t["y"]), int(t["size"]), t["col"], 3)
    for s in lay["sections"]:
        text_left(str(s["label"]), float(s["x"]), float(s["y"]), int(s["size"]), s["col"], 3)
    for row in lay["rows"]:
        var r: Rect2 = row["rect"]
        var item: Dictionary = row["item"]
        var is_ready: bool = bool(row["ready"])
        var accent: Color = C_TEAL if is_ready else C_GOLD_L
        draw_rect(Rect2(r.position - Vector2(2.0, 2.0), r.size + Vector2(4.0, 4.0)), Color(0.02, 0.03, 0.06, 0.92))
        draw_rect(r, Color(0.07, 0.10, 0.15, 0.94))
        draw_rect(r, Color(accent.r, accent.g, accent.b, 0.50), false, 1.0)
        draw_rect(Rect2(r.position.x, r.position.y + 2.0, 4.0, r.size.y - 4.0), accent)
        text_left(str(item.get("title", "")), r.position.x + 16.0, r.position.y + 5.0, 15, C_GOLD_XL if is_ready else C_GOLD_L, 3)
        text_right(Texts.t("questlog.reward", {"n": int(item.get("reward", 0))}), r.end.x - 12.0, r.position.y + 7.0, 12, C_GOLD_L, 2)
        var meta := str(item.get("giver", ""))
        var gtitle := str(item.get("giver_title", ""))
        if gtitle != "":
            meta += (", " if meta != "" else "") + gtitle
        var hname := str(item.get("house", ""))
        if hname != "":
            meta += (" · " if meta != "" else "") + hname
        text_left(meta, r.position.x + 16.0, r.position.y + 23.0, 12, C_MUTED, 2)
        var prog := Texts.t("questlog.ready_tag") if is_ready else "%d/%d" % [int(item.get("kills", 0)), int(item.get("need", 1))]
        text_right(prog, r.end.x - 12.0, r.position.y + 23.0, 12, C_TEAL if is_ready else C_CREAM, 2)
        var ly := r.position.y + 39.0
        for line in row["lines"]:
            text_left(str(line), r.position.x + 16.0, ly, DESC_SIZE, Color(C_CREAM.r, C_CREAM.g, C_CREAM.b, 0.88), 2)
            ly += 13.0
    for e in lay["empty"]:
        if str(e["align"]) == "center":
            text_center(str(e["text"]), float(e["x"]), float(e["y"]), int(e["size"]), e["col"], 4 if int(e["size"]) >= 16 else 3)
    var br := close_rect()
    var hov := br.has_point(hover_pos)
    draw_rect(Rect2(br.position - Vector2(2.0, 2.0), br.size + Vector2(4.0, 4.0)), C_OUTLINE)
    draw_rect(br, Color(0.13, 0.19, 0.28, 0.95) if hov else Color(0.07, 0.10, 0.15, 0.95))
    draw_rect(br, C_GOLD_L if hov else C_GOLD, false, 2.0 if hov else 1.0)
    text_center(str(lay["close"]), br.position.x + br.size.x * 0.5, br.position.y + 8.0, 14, C_GOLD_XL if hov else C_CREAM, 3)
    text_center(str(lay["hint"]), o.x + WIN_W * 0.5, o.y + WIN_H - 21.0, 11, C_MUTED)
