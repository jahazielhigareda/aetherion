extends Control
# Ventana de botín temporal: retrato y nombre del monstruo, caducidad, rejilla de objetos
# con cantidad, información al pasar el cursor, clic para recoger, arrastrar a la mochila,
# botón TOMAR TODO y botón Cerrar. Usa el inventario único de combat.gd (bag_entries()).

const Combat = preload("res://combat.gd")
const TEX_FRAME = preload("res://assets/ui/frame.png")
const TEX_RIBBON = preload("res://assets/ui/ribbon.png")

const C_CREAM := Color("f2e6c8")
const C_MUTED := Color("b8ae94")
const C_GOLD := Color("ca9c52")
const C_GOLD_L := Color("f4d696")
const C_GOLD_XL := Color("fff2ce")
const C_TEAL := Color("9ce8ec")
const C_OUTLINE := Color("0a0d14")
const C_WARN := Color("ffb35c")

const WIN_W := 660.0
const WIN_H := 452.0
const SCREEN_W := 1280.0
const SCREEN_H := 720.0
const SLOT_SIZE := 44.0
const SLOT_STEP := 48.0
const LOOT_COLS := 5
const LOOT_ROWS := 3
const BAG_CELL := 42.0
const BAG_STEP := 46.0
const BAG_COLS := 7
const BAG_ROWS := 5
const LOOT_X := 30.0
const LOOT_Y := 150.0
const BAG_X := 292.0
const BAG_Y := 150.0
const KIND_NAMES := {
    "arma": "Arma", "escudo": "Escudo", "cabeza": "Cabeza", "amuleto": "Amuleto",
    "armadura": "Armadura", "anillo": "Anillo", "botas": "Botas",
    "material": "Material", "tesoro": "Tesoro",
}

var game = null
var loot_id := ""
var font: Font
var sb_frame: StyleBoxTexture
var sb_ribbon: StyleBoxTexture
var hover_pos := Vector2(-1, -1)
var press_pos := Vector2.ZERO
var drag_pos := Vector2.ZERO
var drag_idx := -1
var dragging := false
var anim_t := 0.0
var icon_cache := {}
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


func open(id: String) -> void:
    loot_id = id
    visible = true
    mouse_filter = Control.MOUSE_FILTER_STOP
    size = Vector2(WIN_W, WIN_H)
    position = Vector2((SCREEN_W - WIN_W) * 0.5, (SCREEN_H - WIN_H) * 0.5 + 8.0)
    drag_idx = -1
    dragging = false
    hover_pos = Vector2(-1, -1)
    queue_redraw()


func close() -> void:
    visible = false
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    drag_idx = -1
    dragging = false
    loot_id = ""


func is_open() -> bool:
    return visible and loot_id != ""


func _process(delta: float) -> void:
    if visible:
        anim_t += delta
        queue_redraw()


# ---------- geometría (coordenadas locales a la ventana) ----------

func portrait_rect() -> Rect2:
    return Rect2(30, 34, 76, 76)


func loot_slot_rect(i: int) -> Rect2:
    return Rect2(LOOT_X + (i % LOOT_COLS) * SLOT_STEP, LOOT_Y + (i / LOOT_COLS) * SLOT_STEP, SLOT_SIZE, SLOT_SIZE)


func bag_cell_rect(i: int) -> Rect2:
    return Rect2(BAG_X + (i % BAG_COLS) * BAG_STEP, BAG_Y + (i / BAG_COLS) * BAG_STEP, BAG_CELL, BAG_CELL)


func bag_area_rect() -> Rect2:
    return Rect2(BAG_X - 4.0, BAG_Y - 4.0, BAG_COLS * BAG_STEP + 2.0, BAG_ROWS * BAG_STEP + 2.0)


func take_all_rect() -> Rect2:
    return Rect2(30, 302, 176, 40)


func close_rect() -> Rect2:
    return Rect2(30, 392, 110, 32)


func loot_index_at(pos: Vector2) -> int:
    var bag := get_bag()
    if bag.is_empty():
        return -1
    var items: Array = bag["items"]
    for i in LOOT_COLS * LOOT_ROWS:
        if i >= items.size():
            break
        if loot_slot_rect(i).has_point(pos):
            return i
    return -1


func bag_index_at(pos: Vector2) -> int:
    for i in BAG_COLS * BAG_ROWS:
        if bag_cell_rect(i).has_point(pos):
            return i
    return -1


# ---------- datos ----------

func get_bag() -> Dictionary:
    if game == null or game.life == null or loot_id == "":
        return {}
    return game.life.bag_by_id(loot_id)


# Valor aproximado de venta de todo el botín (Aureus al valor nominal; objetos a precio de venta).
func loot_value(items: Array) -> int:
    var total := 0
    for e in items:
        var id: String = str(e.get("id", ""))
        var qty: int = int(e.get("qty", 0))
        if id == "aureus":
            total += qty
        elif game != null and game.combat != null:
            total += int(game.combat.sell_price(id)) * qty
    return total


# Cuántas entradas del botín entrarían ahora mismo en la mochila (el Aureus siempre cabe).
func takeable_count(items: Array) -> int:
    var n := 0
    if game == null or game.combat == null:
        return 0
    for e in items:
        var id: String = str(e.get("id", ""))
        var qty: int = int(e.get("qty", 0))
        if id == "aureus" or game.combat.can_receive_amount(id, qty) > 0:
            n += 1
    return n


func sheet_tex(path: String) -> Texture2D:
    if path == "":
        return null
    if not sheet_cache.has(path):
        sheet_cache[path] = load(path) if ResourceLoader.exists(path) else null
    return sheet_cache[path]


func icon_tex(nm: String) -> Texture2D:
    if not icon_cache.has(nm):
        var path := "res://assets/ui/%s.png" % nm
        icon_cache[nm] = load(path) if ResourceLoader.exists(path) else null
    return icon_cache[nm]


func item_icon(id: String) -> String:
    if id == "aureus":
        return "icon_aureus"
    var n := "icon_" + id
    if icon_tex(n) != null:
        return n
    # icono provisional consistente para objetos sin recurso propio
    return "icon_loot"


func draw_icon(nm: String, pos: Vector2, sz: float, mod: Color = Color(1, 1, 1, 1)) -> void:
    var tex := icon_tex(nm)
    if tex != null:
        draw_texture_rect(tex, Rect2(pos, Vector2(sz, sz)), false, mod)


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


func fit_text(s: String, max_w: float, sz: int) -> String:
    if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x <= max_w:
        return s
    var out := s
    while out.length() > 1 and font.get_string_size(out + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > max_w:
        out = out.substr(0, out.length() - 1)
    return out + "…"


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


# ---------- interacción ----------

func _gui_input(event: InputEvent) -> void:
    if not visible:
        return
    accept_event()
    if event is InputEventMouseMotion:
        hover_pos = event.position
        if drag_idx >= 0:
            drag_pos = event.position
            if press_pos.distance_to(event.position) > 5.0:
                dragging = true
        queue_redraw()
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        hover_pos = event.position
        if event.pressed:
            press_pos = event.position
            drag_pos = event.position
            on_press(event.position)
        else:
            drag_pos = event.position
            on_release(event.position)
        queue_redraw()


func on_press(pos: Vector2) -> void:
    drag_idx = -1
    dragging = false
    if take_all_rect().has_point(pos):
        if game != null:
            game.request_loot_take_all(loot_id)
        return
    if close_rect().has_point(pos):
        if game != null:
            game.close_loot()
        return
    var si := loot_index_at(pos)
    if si >= 0:
        drag_idx = si
        press_pos = pos
        drag_pos = pos


func on_release(pos: Vector2) -> void:
    if drag_idx < 0:
        return
    var idx := drag_idx
    var was_drag := dragging
    drag_idx = -1
    dragging = false
    if not was_drag:
        # clic simple: recoger el objeto
        if game != null:
            game.request_loot_take(loot_id, idx)
        return
    # arrastrar y soltar sobre la mochila
    if bag_area_rect().has_point(pos):
        if game != null:
            game.request_loot_take(loot_id, idx)


# ---------- dibujo ----------

func draw_qty(qty: int, r: Rect2) -> void:
    var s := "x%d" % qty
    text_right(s, r.end.x - 3.0, r.end.y - 15.0, 10, C_GOLD_XL, 3)


func draw_lock_icon(center: Vector2, sz: float = 16.0) -> void:
    var s := sz / 16.0
    var x := center.x - 8.0 * s
    var y := center.y - 8.0 * s
    # arco
    draw_rect(Rect2(x + 4.0 * s, y + 1.0 * s, 8.0 * s, 2.0 * s), C_GOLD_L)
    draw_rect(Rect2(x + 3.0 * s, y + 2.0 * s, 2.0 * s, 5.0 * s), C_GOLD_L)
    draw_rect(Rect2(x + 11.0 * s, y + 2.0 * s, 2.0 * s, 5.0 * s), C_GOLD_L)
    # cuerpo
    draw_rect(Rect2(x + 2.0 * s, y + 7.0 * s, 12.0 * s, 8.0 * s), C_OUTLINE)
    draw_rect(Rect2(x + 3.0 * s, y + 8.0 * s, 10.0 * s, 6.0 * s), C_GOLD)
    draw_rect(Rect2(x + 7.0 * s, y + 10.0 * s, 2.0 * s, 3.0 * s), C_OUTLINE)


func _draw() -> void:
    if game == null or game.life == null:
        return
    var bag: Dictionary = get_bag()
    draw_style_box(sb_frame, Rect2(0, 0, WIN_W, WIN_H))
    draw_style_box(sb_ribbon, Rect2((WIN_W - 260.0) * 0.5, -20.0, 260.0, 34.0))
    text_center("BOTÍN", WIN_W * 0.5, -12.0, 17, C_GOLD_XL, 5)
    if bag.is_empty():
        return
    var items: Array = bag["items"]
    var bag_id: String = str(bag["id"])
    var access: String = game.life.can_take(bag_id, game.local_actor_id())
    var locked: bool = access == "protected"
    var t_left: float = float(bag["time_left"])
    var warn: float = float(bag["warn"])
    var owner_left: float = float(bag["ownership_left"])

    # cabecera: retrato, nombre, caducidad y propiedad
    var pr := portrait_rect()
    draw_rect(pr, Color(0.05, 0.08, 0.13, 0.9))
    draw_rect(pr, C_OUTLINE, false, 2.0)
    draw_rect(Rect2(pr.position + Vector2(2, 2), pr.size - Vector2(4, 4)), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.4), false, 1.0)
    var tex := sheet_tex(str(bag.get("sheet", "")))
    if tex != null:
        draw_texture_rect_region(tex, Rect2(pr.position.x + 6, pr.position.y + 5, 64, 64), Rect2(0, 0, 32, 32))
    var nm: String = String(bag.get("name", ""))
    if str(bag.get("rank", "")) == "boss":
        nm = "JEFE · " + nm
    text_left(fit_text(nm, WIN_W - 160.0, 20), 118, 34, 20, C_GOLD_L, 4)
    var tcol := C_TEAL
    var ttxt := "Caduca en %d:%02d" % [int(t_left) / 60, int(t_left) % 60]
    if t_left <= warn:
        tcol = C_WARN
        ttxt = "¡Caduca en %d:%02d!" % [int(t_left) / 60, int(t_left) % 60]
        if t_left <= 10.0:
            tcol = Color("ff7a6a")
            tcol.a = 0.65 + 0.35 * absf(sin(anim_t * 6.0))
    text_left(ttxt, 118, 62, 13, tcol, 3)
    if owner_left > 0.0 and locked:
        text_left("Protegido para %s · %d s" % [str(bag.get("owner_name", "Jugador")), int(ceil(owner_left))], 118, 84, 12, C_WARN, 3)
    elif owner_left > 0.0:
        text_left("Prioridad de %s · %d s" % [str(bag.get("owner_name", "Jugador")), int(ceil(owner_left))], 118, 84, 12, C_TEAL, 3)
    else:
        text_left("Libre para todos", 118, 84, 12, C_MUTED, 3)
    text_left("Valor de venta: %d Aureus" % loot_value(items), 118, 101, 11, C_GOLD, 3)
    if locked:
        draw_lock_icon(Vector2(WIN_W - 48, 48), 18.0)
        text_center("PROTEGIDO", WIN_W - 48, 62, 9, C_WARN, 3)
    draw_line(Vector2(30, 122), Vector2(WIN_W - 30, 122), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.45), 1.0)

    # etiquetas
    text_left("OBJETOS", 30, 128, 11, C_GOLD)
    text_right("%d / %d" % [items.size(), LOOT_COLS * LOOT_ROWS], 30 + LOOT_COLS * SLOT_STEP - 4.0, 129, 10, C_MUTED)
    text_left("MOCHILA", BAG_X, 128, 11, C_GOLD)
    text_right("%d / %d" % [game.combat.inventory.size(), Combat.INVENTORY_CAPACITY], BAG_X + BAG_COLS * BAG_STEP - 4.0, 129, 10, C_MUTED)

    # rejilla de botín
    var hover_l := loot_index_at(hover_pos)
    for i in LOOT_COLS * LOOT_ROWS:
        var r := loot_slot_rect(i)
        var filled := i < items.size()
        var hov := hover_l == i
        draw_rect(Rect2(r.position - Vector2(2, 2), r.size + Vector2(4, 4)), C_OUTLINE)
        draw_rect(r, Color(0.13, 0.19, 0.28, 0.95) if hov else Color(0.05, 0.08, 0.13, 0.9))
        draw_rect(r, C_GOLD_L if hov else (C_GOLD if filled else Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.35)), false, 2.0 if hov else 1.0)
        if filled:
            var e: Dictionary = items[i]
            var id: String = str(e["id"])
            var qty: int = int(e["qty"])
            var dim: bool = dragging and drag_idx == i
            draw_icon(item_icon(id), r.position + Vector2(4, 4), 36, Color(1, 1, 1, 0.3 if dim else 1.0))
            draw_qty(qty, r)
            if locked:
                draw_rect(r, Color(0.03, 0.05, 0.09, 0.55))
                draw_lock_icon(r.position + Vector2(22, 22), 16.0)
        var badge := Rect2(r.position.x + 2, r.position.y + 2, 13, 13)
        draw_rect(badge, Color(0.03, 0.05, 0.09, 0.9))
        draw_rect(badge, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.6), false, 1.0)
        text_center(str(i + 1), badge.position.x + 6.5, badge.position.y - 1.0, 9, C_GOLD_L)
    if items.is_empty():
        text_center("Botín vacío", LOOT_X + (LOOT_COLS * SLOT_STEP - 4.0) * 0.5, LOOT_Y + 56.0, 13, C_MUTED)

    # botón TOMAR TODO: indica cuántas entradas del botín caben ahora en la mochila
    var tr := take_all_rect()
    var can_all := not items.is_empty() and not locked
    var take_n := takeable_count(items) if can_all else 0
    var usable := can_all and take_n > 0
    var hov_all := tr.has_point(hover_pos) and usable
    draw_rect(Rect2(tr.position - Vector2(2, 2), tr.size + Vector2(4, 4)), C_OUTLINE)
    if usable:
        draw_rect(tr, C_GOLD_L if hov_all else C_GOLD)
        draw_rect(Rect2(tr.position + Vector2(3, 3), tr.size - Vector2(6, 6)), C_GOLD_XL if hov_all else C_GOLD_L, false, 1.0)
        var pad := int(3.0 * absf(sin(anim_t * 4.0)))
        if hov_all and pad > 0:
            draw_rect(Rect2(tr.position + Vector2(pad, pad), tr.size - Vector2(pad, pad) * 2.0), C_GOLD_XL, false, 1.0)
        text_center("TOMAR TODO (%d)" % take_n, tr.position.x + tr.size.x * 0.5, tr.position.y + 10.0, 15, Color("1a1408"))
    else:
        draw_rect(tr, Color(0.12, 0.16, 0.23))
        draw_rect(tr, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.4), false, 1.0)
        text_center("MOCHILA LLENA" if can_all else "TOMAR TODO", tr.position.x + tr.size.x * 0.5, tr.position.y + 11.0, 13, Color(C_MUTED.r, C_MUTED.g, C_MUTED.b, 0.7))

    text_left("Clic: recoger objeto", 30, 352, 11, C_MUTED)
    text_left("Arrastra un objeto a la mochila", 30, 367, 11, C_MUTED)

    # botón CERRAR
    var cr := close_rect()
    draw_rect(Rect2(cr.position - Vector2(2, 2), cr.size + Vector2(4, 4)), C_OUTLINE)
    draw_rect(cr, Color(0.11, 0.16, 0.24))
    draw_rect(cr, C_GOLD_L if cr.has_point(hover_pos) else C_GOLD, false, 1.0)
    text_center("CERRAR", cr.position.x + cr.size.x * 0.5, cr.position.y + 8.0, 12, C_GOLD_L)

    # mochila (inventario existente)
    var entries: Array = game.combat.bag_entries()
    var over_bag := bag_area_rect().has_point(hover_pos)
    if dragging and over_bag:
        draw_rect(bag_area_rect(), C_GOLD_L, false, 2.0)
    for i in BAG_COLS * BAG_ROWS:
        var cr2 := bag_cell_rect(i)
        draw_rect(cr2, Color(0.05, 0.08, 0.13, 0.8))
        draw_rect(cr2, C_GOLD_L if (i < entries.size() and over_bag) else Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.35), false, 1.0)
        if i < entries.size():
            var ent: Dictionary = entries[i]
            draw_icon(item_icon(str(ent["id"])), cr2.position + Vector2(4, 4), 34)
            draw_qty(int(ent["qty"]), cr2)
    if entries.is_empty():
        text_center("Mochila vacía", BAG_X + (BAG_COLS * BAG_STEP - 4.0) * 0.5, BAG_Y + 100.0, 12, C_MUTED)

    # monedero Aureus
    draw_icon("icon_aureus", Vector2(BAG_X, 390), 18)
    var bal := str(game.combat.aureus)
    var bw := text_left(bal, BAG_X + 24, 392, 14, C_GOLD_L, 3)
    text_left("Aureus", BAG_X + 24 + bw + 7.0, 394, 11, C_MUTED)

    # objeto arrastrado / información al pasar el cursor
    if dragging and drag_idx >= 0 and drag_idx < items.size():
        var e3: Dictionary = items[drag_idx]
        draw_icon(item_icon(str(e3["id"])), drag_pos - Vector2(18, 18), 36, Color(1, 1, 1, 0.95))
        draw_tooltip(str(e3["id"]), int(e3["qty"]), drag_pos)
    elif hover_l >= 0 and hover_l < items.size():
        var e4: Dictionary = items[hover_l]
        draw_tooltip(str(e4["id"]), int(e4["qty"]), hover_pos)


func draw_tooltip(id: String, qty: int, pos: Vector2) -> void:
    var nm: String = "Aureus" if id == "aureus" else str(game.combat.item_name(id))
    var kind: String = "Moneda" if id == "aureus" else str(KIND_NAMES.get(game.combat.item_slot(id), "Objeto"))
    var bonus: String = "" if id == "aureus" else str(game.combat.item_bonus(id))
    var desc: String = "Moneda oficial de Aetherion. Se guarda en el monedero." if id == "aureus" else str(game.combat.item_desc(id))
    var price: int = 0 if id == "aureus" else int(game.combat.price_of(id))
    var tw := 264.0
    var inner := tw - 24.0
    var lines: Array = []
    if bonus != "":
        lines.append_array(wrap_lines(bonus, inner, 11))
    if desc != "":
        lines.append_array(wrap_lines(desc, inner, 11))
    var h := 40.0 + lines.size() * 14.0 + 18.0
    var p := pos + Vector2(20, 16)
    if p.x + tw > WIN_W - 8.0:
        p.x = pos.x - tw - 12.0
    if p.y + h > WIN_H - 8.0:
        p.y = WIN_H - 8.0 - h
    p.x = clampf(p.x, 8.0, WIN_W - 8.0 - tw)
    p.y = clampf(p.y, 8.0, WIN_H - 8.0 - h)
    draw_rect(Rect2(p, Vector2(tw, h)), Color(0.05, 0.07, 0.12, 0.97))
    draw_rect(Rect2(p, Vector2(tw, h)), C_GOLD, false, 2.0)
    var title: String = nm if qty <= 1 or id == "aureus" else "%s  x%d" % [nm, qty]
    text_left(fit_text(title, inner, 14), p.x + 12.0, p.y + 7.0, 14, C_GOLD_L)
    var meta: String = "%s  ·  x%d" % [kind, qty] if id != "aureus" else "%s  ·  %d" % [kind, qty]
    if price > 0:
        meta += "  ·  %d Aureus" % price
        var sell: int = int(game.combat.sell_price(id))
        if sell > 0:
            meta += " (venta %d)" % sell
    text_left(meta, p.x + 12.0, p.y + 24.0, 10, C_MUTED)
    for i in lines.size():
        text_left(String(lines[i]), p.x + 12.0, p.y + 39.0 + i * 14.0, 11, C_TEAL if bonus != "" and i < wrap_lines(bonus, inner, 11).size() else C_CREAM)
