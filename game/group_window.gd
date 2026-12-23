extends Control
# Ventana de grupo (Fase 5): tu grupo, invitaciones pendientes y jugadores conectados.
# La autoridad y el estado viven en preview.gd (group_do, my_group_members, group_players,
# group_pending_invite). Se abre con P; P o Esc la cierran; clic en Invitar/Aceptar/Rechazar/Salir.

const TEX_FRAME = preload("res://assets/ui/frame.png")
const TEX_RIBBON = preload("res://assets/ui/ribbon.png")

const C_CREAM := Color("f2e6c8")
const C_MUTED := Color("b8ae94")
const C_GOLD := Color("ca9c52")
const C_GOLD_L := Color("f4d696")
const C_GOLD_XL := Color("fff2ce")
const C_TEAL := Color("9ce8ec")
const C_OUTLINE := Color("0a0d14")

const SCREEN_W := 1280.0
const SCREEN_H := 720.0
const WIN_W := 600.0
const WIN_H := 590.0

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


# ---------- estado ----------

func win_origin() -> Vector2:
    return Vector2((SCREEN_W - WIN_W) * 0.5, (SCREEN_H - WIN_H) * 0.5)


func panel_rect() -> Rect2:
    return Rect2(win_origin(), Vector2(WIN_W, WIN_H))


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


# ---------- disposición y acciones ----------

# Devuelve las filas, textos y botones clicables según el estado actual del juego.
func build_layout() -> Dictionary:
    var texts: Array = []
    var rows: Array = []
    var actions: Array = []
    var o := win_origin()
    var left := o.x + 30.0
    var right := o.x + WIN_W - 30.0
    var cy := o.y + 56.0
    var members: Array = []
    if game != null:
        members = game.my_group_members()
    var gmax: int = 4
    if game != null:
        gmax = game.group_max()
    texts.append({"text": "TU GRUPO (%d/%d)" % [members.size(), gmax], "x": left, "y": cy, "size": 14, "col": C_GOLD_L, "align": "left"})
    cy += 26.0
    if members.is_empty():
        texts.append({"text": "Sin grupo. Invita a otro jugador para formar uno.", "x": left, "y": cy, "size": 13, "col": C_MUTED, "align": "left"})
        cy += 34.0
    else:
        for m in members:
            rows.append(Rect2(left, cy, WIN_W - 60.0, 28.0))
            var mark := "★ " if bool(m["leader"]) else "   "
            texts.append({"text": mark + str(m["name"]), "x": left + 10.0, "y": cy + 5.0, "size": 14, "col": C_CREAM, "align": "left"})
            if bool(m["leader"]):
                texts.append({"text": "Líder", "x": right - 10.0, "y": cy + 7.0, "size": 11, "col": C_GOLD_L, "align": "right"})
            cy += 32.0
        actions.append({"id": "leave", "pid": 0, "label": "Salir del grupo", "rect": Rect2(right - 170.0, cy + 2.0, 170.0, 30.0)})
        cy += 42.0
    var inv: Dictionary = {}
    if game != null:
        inv = game.group_pending_invite()
    if not inv.is_empty():
        rows.append(Rect2(left, cy, WIN_W - 60.0, 34.0))
        texts.append({"text": "Invitación de %s" % str(inv.get("name", "Jugador")), "x": left + 10.0, "y": cy + 8.0, "size": 13, "col": C_TEAL, "align": "left"})
        actions.append({"id": "accept", "pid": 0, "label": "Aceptar", "rect": Rect2(right - 192.0, cy + 3.0, 90.0, 28.0)})
        actions.append({"id": "decline", "pid": 0, "label": "Rechazar", "rect": Rect2(right - 98.0, cy + 3.0, 90.0, 28.0)})
        cy += 44.0
    cy += 8.0
    texts.append({"text": "JUGADORES", "x": left, "y": cy, "size": 14, "col": C_GOLD_L, "align": "left"})
    cy += 26.0
    var players: Array = []
    if game != null:
        players = game.group_players()
    if game != null and game.net_mode == "":
        texts.append({"text": "Juega en red (--host / --join) para formar grupos.", "x": left, "y": cy, "size": 13, "col": C_MUTED, "align": "left"})
    elif players.is_empty():
        texts.append({"text": "No hay otros jugadores conectados.", "x": left, "y": cy, "size": 13, "col": C_MUTED, "align": "left"})
    else:
        for pl in players:
            rows.append(Rect2(left, cy, WIN_W - 60.0, 28.0))
            texts.append({"text": str(pl["name"]), "x": left + 10.0, "y": cy + 5.0, "size": 14, "col": C_CREAM, "align": "left"})
            var st := str(pl["status"])
            if st == "free":
                actions.append({"id": "invite", "pid": int(pl["pid"]), "label": "Invitar", "rect": Rect2(right - 94.0, cy + 1.0, 88.0, 26.0)})
            else:
                texts.append({"text": "En tu grupo" if st == "same" else "En otro grupo", "x": right - 10.0, "y": cy + 7.0, "size": 11, "col": C_MUTED, "align": "right"})
            cy += 32.0
    actions.append({"id": "close", "pid": 0, "label": "Cerrar", "rect": Rect2(o.x + (WIN_W - 160.0) * 0.5, o.y + WIN_H - 62.0, 160.0, 34.0)})
    return {"texts": texts, "rows": rows, "actions": actions}


func action_rect(id: String, pid: int = 0) -> Rect2:
    for a in build_layout()["actions"]:
        if str(a["id"]) == id and (id != "invite" or int(a["pid"]) == int(pid)):
            return a["rect"]
    return Rect2()


func on_press(pos: Vector2) -> bool:
    if not visible or game == null:
        return false
    for a in build_layout()["actions"]:
        if (a["rect"] as Rect2).has_point(pos):
            if str(a["id"]) == "close":
                game.close_group_window()
            else:
                game.group_do(str(a["id"]), int(a["pid"]))
            queue_redraw()
            return true
    return false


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


# ---------- dibujo ----------

func _draw() -> void:
    if font == null or not visible or game == null:
        return
    var lay: Dictionary = build_layout()
    var o := win_origin()
    draw_style_box(sb_frame, panel_rect())
    draw_style_box(sb_ribbon, Rect2(o.x + (WIN_W - 220.0) * 0.5, o.y - 18.0, 220.0, 34.0))
    text_center("GRUPO", o.x + WIN_W * 0.5, o.y - 11.0, 16, C_GOLD_XL, 5)
    for r in lay["rows"]:
        var rr: Rect2 = r
        draw_rect(rr, Color(0.07, 0.10, 0.15, 0.9))
        draw_rect(rr, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.4), false, 1.0)
    for t in lay["texts"]:
        var col: Color = t["col"]
        if str(t["align"]) == "right":
            text_right(str(t["text"]), float(t["x"]), float(t["y"]), int(t["size"]), col, 3)
        else:
            text_left(str(t["text"]), float(t["x"]), float(t["y"]), int(t["size"]), col, 3)
    for a in lay["actions"]:
        var r2: Rect2 = a["rect"]
        var hov: bool = r2.has_point(hover_pos)
        draw_rect(Rect2(r2.position - Vector2(2, 2), r2.size + Vector2(4, 4)), C_OUTLINE)
        draw_rect(r2, Color(0.13, 0.19, 0.28, 0.95) if hov else Color(0.07, 0.10, 0.15, 0.95))
        draw_rect(r2, C_GOLD_L if hov else C_GOLD, false, 2.0 if hov else 1.0)
        text_center(str(a["label"]), r2.position.x + r2.size.x * 0.5, r2.position.y + (r2.size.y - 15.0) * 0.5, 13, C_GOLD_XL if hov else C_CREAM, 3)
    text_center("P / Esc para cerrar · clic en Invitar, Aceptar o Rechazar", o.x + WIN_W * 0.5, o.y + WIN_H - 22.0, 11, C_MUTED)
