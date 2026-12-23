extends Control
# Ventana de comercio seguro entre jugadores (Fase 5). La autoridad y el estado viven en
# preview.gd (trade_state, trade_do, trade_bag_entries): el anfitrión valida ofertas,
# saldos y espacio, y solo ejecuta el intercambio cuando ambos confirman.
# Se abre con I; I, Esc o Cerrar cierran la ventana; clic para ofrecer/quitar objetos y
# ajustar Aureus, Confirmar (bloquea la oferta) y Cancelar intercambio.

const TEX_FRAME = preload("res://assets/ui/frame.png")
const TEX_RIBBON = preload("res://assets/ui/ribbon.png")

const C_CREAM := Color("f2e6c8")
const C_MUTED := Color("b8ae94")
const C_GOLD := Color("ca9c52")
const C_GOLD_L := Color("f4d696")
const C_GOLD_XL := Color("fff2ce")
const C_TEAL := Color("9ce8ec")
const C_WARN := Color("ffb35c")
const C_OUTLINE := Color("0a0d14")

const SCREEN_W := 1280.0
const SCREEN_H := 720.0
const WIN_W := 720.0
const WIN_H := 590.0
const BAG_ROWS := 6
const OFFER_ROWS := 6
const STEP := 100.0

var game = null
var hover_pos := Vector2(-1, -1)
var font: Font
var sb_frame: StyleBoxTexture
var sb_ribbon: StyleBoxTexture
var bag_page := 0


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
	bag_page = 0
	queue_redraw()


func close() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover_pos = Vector2(-1, -1)


func is_open() -> bool:
	return visible


func current_state() -> Dictionary:
	if game == null:
		return {"state": "none"}
	return game.trade_state()


func _process(_delta: float) -> void:
	if not visible:
		return
	if str(current_state().get("state", "none")) == "none":
		close()
		return
	hover_pos = get_local_mouse_position()
	queue_redraw()


# ---------- disposición y acciones ----------

func offer_lines(offer: Dictionary) -> Array:
	var out: Array = []
	var items: Dictionary = offer.get("items", {})
	var ids: Array = items.keys()
	ids.sort()
	for iid in ids:
		var id := str(iid)
		var nm: String = str(game.combat.item_name(id)) if game != null and game.combat != null else id
		out.append({"id": id, "name": nm, "qty": int(items[iid])})
	out.append({"id": "aureus", "name": "Aureus", "qty": int(offer.get("gold", 0))})
	return out


func bag_rows() -> Array:
	var out: Array = []
	if game == null or game.combat == null:
		return out
	var entries: Array = game.trade_bag_entries()
	var my_items: Dictionary = {}
	var st := current_state()
	if str(st.get("state", "")) == "open":
		my_items = (st.get("my_offer", {}) as Dictionary).get("items", {})
	for e in entries:
		var id := str(e["id"])
		out.append({"id": id, "name": str(game.combat.item_name(id)), "qty": int(e["qty"]), "offered": int(my_items.get(id, 0))})
	return out


func bag_page_count() -> int:
	var rows: Array = bag_rows()
	return maxi(1, int(ceil(float(rows.size()) / float(BAG_ROWS))))


func build_layout() -> Dictionary:
	var texts: Array = []
	var rows: Array = []
	var actions: Array = []
	var o := win_origin()
	var left := o.x + 30.0
	var right := o.x + WIN_W - 30.0
	var col_w := (WIN_W - 90.0) * 0.5
	var col2 := left + col_w + 30.0
	var st := current_state()
	var state := str(st.get("state", "none"))
	if state == "invite":
		texts.append({"text": "Oferta de intercambio de %s" % str(st.get("name", "Jugador")), "x": o.x + WIN_W * 0.5, "y": o.y + 96.0, "size": 17, "col": C_TEAL, "align": "center"})
		texts.append({"text": "Acepta para abrir el intercambio o recházala.", "x": o.x + WIN_W * 0.5, "y": o.y + 132.0, "size": 13, "col": C_MUTED, "align": "center"})
		actions.append({"id": "accept", "arg": "", "label": "Aceptar", "rect": Rect2(o.x + WIN_W * 0.5 - 190.0, o.y + 190.0, 170.0, 36.0)})
		actions.append({"id": "decline", "arg": "", "label": "Rechazar", "rect": Rect2(o.x + WIN_W * 0.5 + 20.0, o.y + 190.0, 170.0, 36.0)})
		return {"texts": texts, "rows": rows, "actions": actions, "state": state, "boxes": []}
	texts.append({"text": "Comerciando con %s" % str(st.get("other_name", "Jugador")), "x": o.x + WIN_W * 0.5, "y": o.y + 48.0, "size": 15, "col": C_TEAL, "align": "center"})
	# columnas de oferta
	var box_y := o.y + 108.0
	var box_h := 172.0
	var boxes: Array = [Rect2(left, box_y, col_w, box_h), Rect2(col2, box_y, col_w, box_h)]
	texts.append({"text": "TU OFERTA", "x": left, "y": o.y + 82.0, "size": 14, "col": C_GOLD_L, "align": "left"})
	texts.append({"text": "OFERTA DE %s" % str(st.get("other_name", "Jugador")).to_upper(), "x": col2, "y": o.y + 82.0, "size": 14, "col": C_GOLD_L, "align": "left"})
	var my_offer: Dictionary = st.get("my_offer", {"items": {}, "gold": 0})
	var their_offer: Dictionary = st.get("their_offer", {"items": {}, "gold": 0})
	var mine_rows: Array = offer_lines(my_offer)
	var ty := box_y + 10.0
	var shown := 0
	for e in mine_rows:
		if str(e["id"]) == "aureus":
			continue
		if shown >= OFFER_ROWS:
			break
		var rr := Rect2(left + 6.0, ty, col_w - 12.0, 21.0)
		rows.append(rr)
		texts.append({"text": "%s x%d" % [str(e["name"]), int(e["qty"])], "x": left + 14.0, "y": ty + 3.0, "size": 12, "col": C_CREAM, "align": "left"})
		texts.append({"text": "quitar", "x": left + col_w - 14.0, "y": ty + 4.0, "size": 10, "col": C_MUTED, "align": "right"})
		actions.append({"id": "remove_item", "arg": str(e["id"]), "label": "", "rect": rr})
		ty += 21.0
		shown += 1
	if shown == 0:
		texts.append({"text": "Sin objetos ofrecidos", "x": left + 14.0, "y": ty + 3.0, "size": 12, "col": C_MUTED, "align": "left"})
	# fila de Aureus propios
	var gy := box_y + box_h - 32.0
	texts.append({"text": "Aureus: %d" % int(my_offer.get("gold", 0)), "x": left + 12.0, "y": gy + 7.0, "size": 13, "col": C_GOLD_XL, "align": "left"})
	var gx := left + col_w - 166.0
	for gd in [["-10", -10], ["-1", -1], ["+1", 1], ["+10", 10]]:
		actions.append({"id": "gold", "arg": str(gd[0]), "label": str(gd[0]), "rect": Rect2(gx, gy, 38.0, 24.0)})
		gx += 41.0
	# oferta del otro (solo lectura)
	var ty2 := box_y + 10.0
	var shown2 := 0
	for e in offer_lines(their_offer):
		if str(e["id"]) == "aureus":
			continue
		if shown2 >= OFFER_ROWS:
			break
		rows.append(Rect2(col2 + 6.0, ty2, col_w - 12.0, 21.0))
		texts.append({"text": "%s x%d" % [str(e["name"]), int(e["qty"])], "x": col2 + 14.0, "y": ty2 + 3.0, "size": 12, "col": C_CREAM, "align": "left"})
		ty2 += 21.0
		shown2 += 1
	if shown2 == 0:
		texts.append({"text": "Sin objetos ofrecidos", "x": col2 + 14.0, "y": ty2 + 3.0, "size": 12, "col": C_MUTED, "align": "left"})
	texts.append({"text": "Aureus: %d" % int(their_offer.get("gold", 0)), "x": col2 + 12.0, "y": gy + 7.0, "size": 13, "col": C_GOLD_XL, "align": "left"})
	# mochila propia paginada
	var by := o.y + 292.0
	texts.append({"text": "TU MOCHILA (clic para ofrecer)", "x": left, "y": by, "size": 13, "col": C_GOLD_L, "align": "left"})
	var pages := bag_page_count()
	bag_page = clampi(bag_page, 0, pages - 1)
	if pages > 1:
		texts.append({"text": "%d/%d" % [bag_page + 1, pages], "x": left + col_w - 70.0, "y": by + 1.0, "size": 11, "col": C_MUTED, "align": "right"})
		actions.append({"id": "bag_prev", "arg": "", "label": "<", "rect": Rect2(left + col_w - 62.0, by - 3.0, 26.0, 22.0)})
		actions.append({"id": "bag_next", "arg": "", "label": ">", "rect": Rect2(left + col_w - 32.0, by - 3.0, 26.0, 22.0)})
	var brows: Array = bag_rows()
	var ry := by + 26.0
	var start := bag_page * BAG_ROWS
	for bi in BAG_ROWS:
		var idx := start + bi
		if idx >= brows.size():
			break
		var b: Dictionary = brows[idx]
		var br := Rect2(left, ry, col_w, 22.0)
		rows.append(br)
		var extra := ""
		if int(b["offered"]) > 0:
			extra = "  ·  en oferta %d" % int(b["offered"])
		texts.append({"text": "%s x%d%s" % [str(b["name"]), int(b["qty"]), extra], "x": left + 10.0, "y": ry + 4.0, "size": 12, "col": C_CREAM, "align": "left"})
		actions.append({"id": "add_item", "arg": str(b["id"]), "label": "", "rect": br})
		ry += 25.0
	if brows.is_empty():
		texts.append({"text": "Mochila vacía", "x": left + 10.0, "y": ry + 4.0, "size": 12, "col": C_MUTED, "align": "left"})
	# botones de confirmar y cancelar
	var btn_y := o.y + 486.0
	var my_conf := bool(st.get("my_confirm", false))
	var their_conf := bool(st.get("their_confirm", false))
	actions.append({"id": "confirm", "arg": "", "label": "Cancelar confirmación" if my_conf else "Confirmar", "rect": Rect2(left, btn_y, 210.0, 34.0)})
	actions.append({"id": "cancel", "arg": "", "label": "Cancelar intercambio", "rect": Rect2(right - 210.0, btn_y, 210.0, 34.0)})
	var status := "Sin confirmar"
	if my_conf and their_conf:
		status = "¡Ambos confirmados! Procesando intercambio..."
	elif my_conf:
		status = "Confirmado por ti · falta %s" % str(st.get("other_name", "Jugador"))
	elif their_conf:
		status = "%s ha confirmado · falta tu confirmación" % str(st.get("other_name", "Jugador"))
	texts.append({"text": status, "x": o.x + WIN_W * 0.5, "y": o.y + 532.0, "size": 13, "col": C_TEAL if (my_conf or their_conf) else C_MUTED, "align": "center"})
	return {"texts": texts, "rows": rows, "actions": actions, "state": state, "boxes": boxes}


func action_rect(id: String, arg: String = "") -> Rect2:
	for a in build_layout()["actions"]:
		if str(a["id"]) == id and (arg == "" or str(a.get("arg", "")) == arg):
			return a["rect"]
	return Rect2()


func on_press(pos: Vector2) -> bool:
	if not visible or game == null:
		return false
	var lay := build_layout()
	for a in lay["actions"]:
		if (a["rect"] as Rect2).has_point(pos):
			var id := str(a["id"])
			var arg := str(a.get("arg", ""))
			match id:
				"close":
					game.close_trade_window()
				"accept":
					var st := current_state()
					if not st.is_empty():
						game.trade_do("accept", {"from": int(st.get("from", 0))})
				"decline":
					var st2 := current_state()
					if not st2.is_empty():
						game.trade_do("decline", {"from": int(st2.get("from", 0))})
				"add_item":
					game.trade_do("offer_item", {"item_id": arg, "delta": 1})
				"remove_item":
					game.trade_do("offer_item", {"item_id": arg, "delta": -1})
				"gold":
					game.trade_do("offer_gold", {"delta": int(arg)})
				"confirm":
					game.trade_do("confirm", {"value": not bool(current_state().get("my_confirm", false))})
				"cancel":
					game.trade_do("cancel")
				"bag_prev":
					bag_page = maxi(0, bag_page - 1)
				"bag_next":
					bag_page = mini(bag_page_count() - 1, bag_page + 1)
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


func text_right(s: String, right_x: float, top: float, sz: int, col: Color) -> float:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	text_left(s, right_x - w, top, sz, col)
	return w


func text_center(s: String, cx: float, top: float, sz: int, col: Color, outline: int = 0) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	text_left(s, cx - w * 0.5, top, sz, col, outline)


# ---------- dibujo ----------

func _draw() -> void:
	if font == null or not visible or game == null:
		return
	var lay := build_layout()
	var o := win_origin()
	draw_style_box(sb_frame, panel_rect())
	draw_style_box(sb_ribbon, Rect2(o.x + (WIN_W - 240.0) * 0.5, o.y - 18.0, 240.0, 34.0))
	text_center("INTERCAMBIO", o.x + WIN_W * 0.5, o.y - 11.0, 16, C_GOLD_XL, 5)
	for b in lay.get("boxes", []):
		var br: Rect2 = b
		draw_rect(br, Color(0.06, 0.08, 0.13, 0.85))
		draw_rect(br, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.45), false, 1.0)
	for r in lay["rows"]:
		var rr: Rect2 = r
		var hov: bool = rr.has_point(hover_pos)
		draw_rect(rr, Color(0.13, 0.19, 0.28, 0.9) if hov else Color(0.07, 0.10, 0.15, 0.75))
		if str(lay.get("state", "")) == "open":
			draw_rect(rr, Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.55 if hov else 0.22), false, 1.0)
	for t in lay["texts"]:
		var col: Color = t["col"]
		var al := str(t.get("align", "left"))
		if al == "right":
			text_right(str(t["text"]), float(t["x"]), float(t["y"]), int(t["size"]), col)
		elif al == "center":
			text_center(str(t["text"]), float(t["x"]), float(t["y"]), int(t["size"]), col, 3)
		else:
			text_left(str(t["text"]), float(t["x"]), float(t["y"]), int(t["size"]), col, 3)
	for a in lay["actions"]:
		if str(a.get("label", "")) == "":
			continue
		var r2: Rect2 = a["rect"]
		var hov2: bool = r2.has_point(hover_pos)
		draw_rect(Rect2(r2.position - Vector2(2, 2), r2.size + Vector2(4, 4)), C_OUTLINE)
		draw_rect(r2, Color(0.13, 0.19, 0.28, 0.95) if hov2 else Color(0.07, 0.10, 0.15, 0.95))
		draw_rect(r2, C_GOLD_L if hov2 else C_GOLD, false, 2.0 if hov2 else 1.0)
		text_center(str(a["label"]), r2.position.x + r2.size.x * 0.5, r2.position.y + (r2.size.y - 15.0) * 0.5, 13, C_GOLD_XL if hov2 else C_CREAM, 3)
	text_center("I / Esc para cerrar · clic en tu mochila para ofrecer · ambos deben confirmar", o.x + WIN_W * 0.5, o.y + WIN_H - 22.0, 11, C_MUTED)
