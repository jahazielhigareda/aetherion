extends Control
# Ventana de tienda (Fase 3): comprar objetos del stock del NPC y vender objetos de la
# mochila (bag_entries del inventario único). Precios de data.json; compra y venta
# pasan por preview.gd (request_shop_buy / request_shop_sell), validadas por el
# anfitrión en red. Clic en una fila = 1 unidad; rueda del ratón o flechas = página
# de la lista de venta.

const Combat = preload("res://combat.gd")
const GameData = preload("res://game_data.gd")
const TEX_FRAME = preload("res://assets/ui/frame.png")
const TEX_RIBBON = preload("res://assets/ui/ribbon.png")

const C_CREAM := Color("f2e6c8")
const C_MUTED := Color("b8ae94")
const C_GOLD := Color("ca9c52")
const C_GOLD_L := Color("f4d696")
const C_GOLD_XL := Color("fff2ce")
const C_OUTLINE := Color("0a0d14")
const C_RED := Color("ff8a72")

const WIN_W := 800.0
const WIN_H := 524.0
const SCREEN_W := 1280.0
const SCREEN_H := 720.0
const BUY_X := 30.0
const SELL_X := 414.0
const ROW_W := 356.0
const ROW_H := 40.0
const ROW_STEP := 42.0
const ROWS_Y := 112.0
const ROWS_N := 8
const CONTENT_W := 638.0

var game = null
var npc_id := ""
var shop_id := ""
var sell_page := 0
var hover_pos := Vector2(-1, -1)
var font: Font
var sb_frame: StyleBoxTexture
var sb_ribbon: StyleBoxTexture
var icon_cache := {}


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


func open(p_npc_id: String, p_shop_id: String) -> void:
    npc_id = p_npc_id
    shop_id = p_shop_id
    sell_page = 0
    hover_pos = Vector2(-1, -1)
    size = Vector2(WIN_W, WIN_H)
    position = Vector2((SCREEN_W - WIN_W) * 0.5, (SCREEN_H - WIN_H) * 0.5 - 2.0)
    visible = true
    mouse_filter = Control.MOUSE_FILTER_STOP
    queue_redraw()


func close() -> void:
    visible = false
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    npc_id = ""
    shop_id = ""
    hover_pos = Vector2(-1, -1)


func is_open() -> bool:
    return visible and shop_id != ""


func _process(delta: float) -> void:
    if visible:
        var pc := sell_page_count()
        if sell_page >= pc:
            sell_page = maxi(0, pc - 1)
        queue_redraw()


# ---------- datos ----------

func shop_def() -> Dictionary:
    if game != null and game.has_method("shop_def"):
        return game.shop_def(shop_id)
    return GameData.shop(shop_id)


func stock_items() -> Array:
    var out: Array = []
    for id in shop_def().get("items", []):
        if Combat.ITEMS.has(str(id)):
            out.append(str(id))
    return out


func sell_items() -> Array:
    var out: Array = []
    if game == null or game.combat == null:
        return out
    for e in game.combat.bag_entries():
        var id: String = str(e["id"])
        if int(game.combat.sell_price(id)) > 0:
            out.append({"id": id, "qty": int(e["qty"])})
    return out


func sell_page_count() -> int:
    return maxi(1, int(ceil(float(sell_items().size()) / float(ROWS_N))))


# ---------- geometría (coordenadas locales a la ventana) ----------

func buy_row_rect(i: int) -> Rect2:
    return Rect2(BUY_X, ROWS_Y + i * ROW_STEP, ROW_W, ROW_H)


func sell_row_rect(i: int) -> Rect2:
    return Rect2(SELL_X, ROWS_Y + i * ROW_STEP, ROW_W, ROW_H)


func close_rect() -> Rect2:
    return Rect2(WIN_W - 126.0, 486.0, 100.0, 28.0)


func sell_prev_rect() -> Rect2:
    return Rect2(SELL_X, 452.0, 34.0, 24.0)


func sell_next_rect() -> Rect2:
    return Rect2(SELL_X + ROW_W - 34.0, 452.0, 34.0, 24.0)


func buy_index_at(pos: Vector2) -> int:
    var stock := stock_items()
    for i in ROWS_N:
        if buy_row_rect(i).has_point(pos) and i < stock.size():
            return i
    return -1


func sell_index_at(pos: Vector2) -> int:
    var entries := sell_items()
    for i in ROWS_N:
        if sell_row_rect(i).has_point(pos) and sell_page * ROWS_N + i < entries.size():
            return i
    return -1


func hovered_item_id() -> String:
    if game == null or game.combat == null:
        return ""
    var bi := buy_index_at(hover_pos)
    if bi >= 0:
        return str(stock_items()[bi])
    var si := sell_index_at(hover_pos)
    if si >= 0:
        var entries := sell_items()
        return str(entries[sell_page * ROWS_N + si]["id"])
    return ""


# ---------- interacción ----------

func change_sell_page(step: int) -> void:
    var pc := sell_page_count()
    if pc <= 1:
        return
    sell_page = clampi(sell_page + step, 0, pc - 1)


func on_press(pos: Vector2) -> void:
    if game == null or not visible:
        return
    if close_rect().has_point(pos):
        game.close_talk()
        return
    if sell_page_count() > 1:
        if sell_prev_rect().has_point(pos):
            change_sell_page(-1)
            return
        if sell_next_rect().has_point(pos):
            change_sell_page(1)
            return
    var bi := buy_index_at(pos)
    if bi >= 0:
        game.request_shop_buy(str(stock_items()[bi]))
        return
    var si := sell_index_at(pos)
    if si >= 0:
        var entries := sell_items()
        var idx := sell_page * ROWS_N + si
        if idx < entries.size():
            game.request_shop_sell(str(entries[idx]["id"]))


func _gui_input(event: InputEvent) -> void:
    if not visible:
        return
    accept_event()
    if event is InputEventMouseMotion:
        hover_pos = event.position
        queue_redraw()
    elif event is InputEventMouseButton:
        hover_pos = event.position
        if event.pressed:
            if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
                change_sell_page(1)
            elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
                change_sell_page(-1)
            elif event.button_index == MOUSE_BUTTON_LEFT:
                on_press(event.position)
        queue_redraw()


# ---------- iconos y texto ----------

func icon_tex(nm: String) -> Texture2D:
    if not icon_cache.has(nm):
        var path := "res://assets/ui/%s.png" % nm
        icon_cache[nm] = load(path) if ResourceLoader.exists(path) else null
    return icon_cache[nm]


func item_icon(id: String) -> String:
    var n := "icon_" + id
    if icon_tex(n) != null:
        return n
    return "icon_loot"


func draw_icon(nm: String, pos: Vector2, sz: float, mod: Color = Color(1, 1, 1, 1)) -> void:
    var tex := icon_tex(nm)
    if tex != null:
        draw_texture_rect(tex, Rect2(pos, Vector2(sz, sz)), false, mod)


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


# ---------- dibujo ----------

func draw_price(right_x: float, top: float, amount: int, col: Color) -> void:
    var txt := str(amount)
    var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
    draw_icon("icon_aureus", Vector2(right_x - tw - 21.0, top + 1.0), 15)
    text_right(txt, right_x, top, 13, col, 3)


func draw_row_frame(r: Rect2, hov: bool, filled: bool) -> void:
    draw_rect(Rect2(r.position - Vector2(2, 2), r.size + Vector2(4, 4)), C_OUTLINE)
    draw_rect(r, Color(0.13, 0.19, 0.28, 0.95) if hov else Color(0.05, 0.08, 0.13, 0.9))
    draw_rect(r, C_GOLD_L if hov else (C_GOLD if filled else Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.25)), false, 2.0 if hov else 1.0)


func _draw() -> void:
    if font == null or game == null or game.combat == null:
        return
    var combat = game.combat
    var def := shop_def()
    draw_style_box(sb_frame, Rect2(0, 0, WIN_W, WIN_H))
    draw_style_box(sb_ribbon, Rect2((WIN_W - 240.0) * 0.5, -18.0, 240.0, 34.0))
    text_center("TIENDA", WIN_W * 0.5, -11.0, 16, C_GOLD_XL, 5)

    # cabecera
    text_left(str(def.get("name", "Tienda")), 30, 24, 20, C_GOLD_L, 4)
    var ndef: Dictionary = GameData.npc(npc_id)
    text_left("Atiende: %s · %s" % [str(ndef.get("name", "")), str(ndef.get("title", ""))], 30, 54, 12, C_MUTED, 3)
    var bal := str(int(combat.aureus))
    var bw := text_right(bal, WIN_W - 82.0, 26, 17, C_GOLD_L, 4)
    text_left("Aureus", WIN_W - 76.0, 31, 11, C_MUTED, 3)
    draw_icon("icon_aureus", Vector2(WIN_W - 82.0 - bw - 24.0, 27), 18)
    text_right("Mochila: %d / %d" % [combat.inventory.size(), Combat.INVENTORY_CAPACITY], WIN_W - 30.0, 54, 11, C_MUTED, 3)
    draw_line(Vector2(30, 80), Vector2(WIN_W - 30, 80), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.45), 1.0)

    # títulos de columna
    text_left("COMPRAR", BUY_X, 88, 11, C_GOLD, 3)
    text_left("VENDER · MOCHILA", SELL_X, 88, 11, C_GOLD, 3)
    draw_line(Vector2(SELL_X - 14.0, 88), Vector2(SELL_X - 14.0, 460), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.3), 1.0)

    # ----- columna COMPRAR -----
    var stock := stock_items()
    for i in ROWS_N:
        var r := buy_row_rect(i)
        var filled := i < stock.size()
        var hov := filled and r.has_point(hover_pos)
        draw_row_frame(r, hov, filled)
        if not filled:
            continue
        var id: String = str(stock[i])
        var price: int = int(combat.price_of(id))
        var afford: bool = combat.can_afford(price)
        draw_icon(item_icon(id), r.position + Vector2(5, 5), 30)
        var pw := font.get_string_size(str(price), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
        var name_w := ROW_W - 44.0 - pw - 44.0
        text_left(fit_text(combat.item_name(id), name_w, 14), r.position.x + 42.0, r.position.y + 11.0, 14, C_GOLD_XL if hov else C_CREAM, 3)
        draw_price(r.end.x - 10.0, r.position.y + 12.0, price, C_GOLD_L if afford else C_RED)
    if stock.is_empty():
        text_center("Sin objetos en venta", BUY_X + ROW_W * 0.5, ROWS_Y + 60.0, 13, C_MUTED)
    text_left("Clic: comprar 1 objeto", BUY_X, 454, 11, C_MUTED, 3)

    # ----- columna VENDER -----
    var entries := sell_items()
    var pc := maxi(1, int(ceil(float(entries.size()) / float(ROWS_N))))
    sell_page = clampi(sell_page, 0, pc - 1)
    for i in ROWS_N:
        var r2 := sell_row_rect(i)
        var idx := sell_page * ROWS_N + i
        var filled2 := idx < entries.size()
        var hov2 := filled2 and r2.has_point(hover_pos)
        draw_row_frame(r2, hov2, filled2)
        if not filled2:
            continue
        var e: Dictionary = entries[idx]
        var id2: String = str(e["id"])
        var qty: int = int(e["qty"])
        var title: String = combat.item_name(id2) + (("  x%d" % qty) if qty > 1 else "")
        var sell_p: int = int(combat.sell_price(id2))
        var sw := font.get_string_size(str(sell_p), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
        draw_icon(item_icon(id2), r2.position + Vector2(5, 5), 30)
        text_left(fit_text(title, ROW_W - 44.0 - sw - 44.0, 14), r2.position.x + 42.0, r2.position.y + 11.0, 14, C_GOLD_XL if hov2 else C_CREAM, 3)
        draw_price(r2.end.x - 10.0, r2.position.y + 12.0, sell_p, C_GOLD_L)
    if entries.is_empty():
        text_center("Mochila vacía", SELL_X + ROW_W * 0.5, ROWS_Y + 60.0, 13, C_MUTED)
    if pc > 1:
        var pr := sell_prev_rect()
        var nr := sell_next_rect()
        var can_prev := sell_page > 0
        var can_next := sell_page < pc - 1
        draw_rect(Rect2(pr.position - Vector2(1, 1), pr.size + Vector2(2, 2)), C_OUTLINE)
        draw_rect(pr, Color(0.11, 0.16, 0.24))
        draw_rect(pr, C_GOLD_L if (can_prev and pr.has_point(hover_pos)) else (C_GOLD if can_prev else Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.3)), false, 1.0)
        text_center("<", pr.position.x + pr.size.x * 0.5, pr.position.y + 4.0, 13, C_GOLD_L if can_prev else C_MUTED)
        draw_rect(Rect2(nr.position - Vector2(1, 1), nr.size + Vector2(2, 2)), C_OUTLINE)
        draw_rect(nr, Color(0.11, 0.16, 0.24))
        draw_rect(nr, C_GOLD_L if (can_next and nr.has_point(hover_pos)) else (C_GOLD if can_next else Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.3)), false, 1.0)
        text_center(">", nr.position.x + nr.size.x * 0.5, nr.position.y + 4.0, 13, C_GOLD_L if can_next else C_MUTED)
        text_center("%d / %d" % [sell_page + 1, pc], (pr.end.x + nr.position.x) * 0.5, 456, 11, C_MUTED, 3)

    # pie: detalle del objeto bajo el cursor o ayuda
    draw_line(Vector2(30, 482), Vector2(WIN_W - 30, 482), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.45), 1.0)
    var hid := hovered_item_id()
    var hint := "Clic: comprar o vender 1 objeto · Rueda: cambiar página · Esc: cerrar"
    if hid != "":
        var parts: Array = [combat.item_name(hid)]
        var bonus := str(combat.item_bonus(hid))
        if bonus != "":
            parts.append(bonus)
        var desc := str(combat.item_desc(hid))
        if desc != "":
            parts.append(desc)
        hint = "  ·  ".join(parts)
    text_left(fit_text(hint, CONTENT_W - 6.0, 11), 30, 492, 11, C_CREAM if hid != "" else C_MUTED, 3)

    # botón CERRAR
    var cr := close_rect()
    draw_rect(Rect2(cr.position - Vector2(2, 2), cr.size + Vector2(4, 4)), C_OUTLINE)
    draw_rect(cr, Color(0.11, 0.16, 0.24))
    draw_rect(cr, C_GOLD_L if cr.has_point(hover_pos) else C_GOLD, false, 1.0)
    text_center("CERRAR", cr.position.x + cr.size.x * 0.5, cr.position.y + 6.0, 12, C_GOLD_L)
