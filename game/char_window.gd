extends Control
# Ventana de personaje (estilo Tibia/Ragnarok/Elden Ring): pestaña Equipo con el muñeco
# en el centro y 8 ranuras cuadradas alrededor (cabeza, amuleto, armadura, mano derecha,
# mano izquierda, anillo 1, anillo 2, botas); a la derecha estadísticas, mochila 7x5 y
# detalle del objeto (arrastrar y soltar, clic para equipar/desequipar); Aspecto con preview.

const Combat = preload("res://combat.gd")
const CharacterLooks = preload("res://character_looks.gd")
const CharTex = preload("res://char_tex.gd")
const Texts = preload("res://texts.gd")
const TEX_FRAME = preload("res://assets/ui/frame.png")
const TEX_RIBBON = preload("res://assets/ui/ribbon.png")

const C_CREAM := Color("f2e6c8")
const C_MUTED := Color("b8ae94")
const C_GOLD := Color("ca9c52")
const C_GOLD_L := Color("f4d696")
const C_GOLD_XL := Color("fff2ce")
const C_TEAL := Color("9ce8ec")
const C_OUTLINE := Color("0a0d14")

const WIN_W := 780.0
const WIN_H := 500.0
const SLOT_ICONS := {
    "cabeza": "icon_casco_cuero", "amuleto": "icon_amulet", "armadura": "icon_armor",
    "mano_derecha": "icon_sword", "mano_izquierda": "icon_shield",
    "anillo_1": "icon_ring", "anillo_2": "icon_ring", "botas": "icon_botas_viaje",
}
const KIND_NAMES := {
    "arma": "Mano derecha", "escudo": "Mano izquierda", "cabeza": "Cabeza", "amuleto": "Amuleto",
    "armadura": "Armadura", "anillo": "Anillo 1 / Anillo 2", "botas": "Botas",
    "material": "Material", "tesoro": "Tesoro",
}
const SIDE_X := 408.0
const SIDE_W := 348.0
const SLOT_SIZE := 48.0
const BAG_COLS := 7
const BAG_ROWS := 5
const BAG_STEP := 47.0
const BAG_CELL := 44.0
# posición de cada ranura en el muñeco: [columna (0 izquierda, 1 derecha), fila]
const DOLL_LAYOUT := {
    "cabeza": [0, 0], "amuleto": [1, 0],
    "armadura": [0, 1], "mano_izquierda": [1, 1],
    "mano_derecha": [0, 2], "botas": [1, 2],
    "anillo_1": [0, 3], "anillo_2": [1, 3],
}
const SLOT_LABELS := {
    "cabeza": "CABEZA", "amuleto": "AMULETO", "armadura": "ARMADURA",
    "mano_derecha": "MANO DER.", "mano_izquierda": "MANO IZQ.",
    "anillo_1": "ANILLO 1", "anillo_2": "ANILLO 2", "botas": "BOTAS",
}

var game = null
var tab := "equipo"
var preview_dir := 0
var anim_t := 0.0
var drag_from := ""
var drag_id := ""
var press_pos := Vector2.ZERO
var drag_pos := Vector2.ZERO
var hover_pos := Vector2.ZERO
var dragging := false
var font: Font
var sb_frame: StyleBoxTexture
var sb_ribbon: StyleBoxTexture
var sheet_cache := {}
var icon_cache := {}
var aspect_notice := ""
var aspect_notice_t := 0.0

const DIR_NAMES := ["Sur", "Sureste", "Este", "Noreste", "Norte", "Noroeste", "Oeste", "Suroeste"]
# Pestaña Aspecto: tres tarjetas (Cuerpo, Cabeza y Estilo) a la derecha del preview.
const ASPECT_X := 288.0
const ASPECT_W := 464.0
const ASPECT_CARD_BODY_Y := 62.0
const ASPECT_CARD_BODY_H := 94.0
const ASPECT_CARD_HEAD_Y := 166.0
const ASPECT_CARD_HEAD_H := 206.0
const ASPECT_CARD_STYLE_Y := 382.0
const ASPECT_CARD_STYLE_H := 98.0
const ASPECT_SWATCH_SIZE := Vector2(18.0, 16.0)
const ASPECT_SWATCH_GAP := 3.0
const ASPECT_SELECTOR_FIELDS := ["outfit", "clothes", "hair", "beard", "mask", "mount"]
const ASPECT_PALETTE_FIELDS := ["skin", "hair_color", "beard_color", "eyes"]
# Filas de la pestaña Aspecto: conjunto, ropa y los campos del aspecto v1 (sexo fijo,
# piel, peinado, color de pelo, barba, color de barba con interruptor y ojos), más
# máscara y montura. Los colores de fantasía se ven con candado: se consiguen jugando.
# El sexo se elige al crear el personaje: en partida solo se muestra, no se cambia.
const ASPECT_ROWS := [
    {"field": "outfit", "label": "Conjunto", "keys": ["aventurero", "guerrero", "orco", "mago"]},
    {"field": "clothes", "label": "Ropa", "keys": ["verde", "azul", "rojo", "cuero", "paladin", "negro"]},
    {"field": "body", "label": "Sexo"},
    {"field": "skin", "label": "Tono de piel"},
    {"field": "hair", "label": "Peinado"},
    {"field": "hair_color", "label": "Color de pelo"},
    {"field": "beard", "label": "Barba"},
    {"field": "beard_color", "label": "Color de barba"},
    {"field": "beard_match", "label": "Mismo color que el pelo", "toggle": true},
    {"field": "eyes", "label": "Color de ojos"},
    {"field": "mask", "label": "Máscara", "keys": ["ninguna", "antifaz", "calavera", "gato", "banda"]},
    {"field": "mount", "label": "Montura", "keys": ["ninguna", "caballo", "caballo_blanco", "caballo_negro", "lobo", "jabali", "vaca"]},
]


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


func open(tab_name: String) -> void:
    tab = tab_name
    visible = true
    mouse_filter = Control.MOUSE_FILTER_STOP
    drag_from = ""
    dragging = false
    queue_redraw()


func close() -> void:
    visible = false
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    drag_from = ""
    dragging = false


func _process(delta: float) -> void:
    if visible:
        anim_t += delta
        if aspect_notice_t > 0.0:
            aspect_notice_t = maxf(0.0, aspect_notice_t - delta)
        queue_redraw()


# ---------- geometría ----------

func win_rect() -> Rect2:
    return Rect2((size.x - WIN_W) * 0.5, (size.y - WIN_H) * 0.5 + 6.0, WIN_W, WIN_H)


func tab_rect(i: int) -> Rect2:
    var wr := win_rect()
    return Rect2(wr.position.x + 28.0 + i * 130.0, wr.position.y + 22.0, 120.0, 32.0)


func preview_rect() -> Rect2:
    var wr := win_rect()
    return Rect2(wr.position.x + 28.0, wr.position.y + 62.0, 246.0, 352.0)


func preview_arrow_rect(side: int) -> Rect2:
    var pr := preview_rect()
    if side < 0:
        return Rect2(pr.position.x + 18.0, pr.end.y - 50.0, 34.0, 28.0)
    return Rect2(pr.end.x - 52.0, pr.end.y - 50.0, 34.0, 28.0)


func doll_rect() -> Rect2:
    var wr := win_rect()
    return Rect2(wr.position.x + 24.0, wr.position.y + 64.0, 368.0, 384.0)


func doll_center() -> Vector2:
    var dr := doll_rect()
    return Vector2(dr.position.x + dr.size.x * 0.5, dr.position.y + 178.0)


func doll_arrow_rect(side: int) -> Rect2:
    var dr := doll_rect()
    var cx := dr.position.x + dr.size.x * 0.5
    var x := cx - 78.0 if side < 0 else cx + 48.0
    return Rect2(x, dr.end.y - 38.0, 30.0, 24.0)


func slot_rect(i: int) -> Rect2:
    var slot: String = Combat.SLOTS[i]
    var l: Array = DOLL_LAYOUT[slot]
    var dr := doll_rect()
    var x := dr.position.x + 18.0 if int(l[0]) == 0 else dr.end.x - 18.0 - SLOT_SIZE
    return Rect2(x, dr.position.y + 30.0 + int(l[1]) * 82.0, SLOT_SIZE, SLOT_SIZE)


func bag_origin() -> Vector2:
    var wr := win_rect()
    return Vector2(wr.position.x + SIDE_X + (SIDE_W - (BAG_COLS * BAG_STEP - 3.0)) * 0.5, wr.position.y + 124.0)


func bag_cell_rect(i: int) -> Rect2:
    var o := bag_origin()
    return Rect2(o.x + (i % BAG_COLS) * BAG_STEP, o.y + (i / BAG_COLS) * BAG_STEP, BAG_CELL, BAG_CELL)


func aspect_fields() -> Array:
    var out: Array = []
    for row in ASPECT_ROWS:
        out.append(str(row["field"]))
    return out


func aspect_row(field: String) -> Dictionary:
    for row in ASPECT_ROWS:
        if str(row["field"]) == field:
            return row
    return {}


func aspect_label(field: String) -> String:
    return str(aspect_row(field).get("label", field))


func aspect_keys(field: String) -> Array:
    return aspect_row(field).get("keys", [])


func aspect_card(card: String) -> Rect2:
    var wr := win_rect()
    match card:
        "body":
            return Rect2(wr.position.x + ASPECT_X, wr.position.y + ASPECT_CARD_BODY_Y, ASPECT_W, ASPECT_CARD_BODY_H)
        "head":
            return Rect2(wr.position.x + ASPECT_X, wr.position.y + ASPECT_CARD_HEAD_Y, ASPECT_W, ASPECT_CARD_HEAD_H)
    return Rect2(wr.position.x + ASPECT_X, wr.position.y + ASPECT_CARD_STYLE_Y, ASPECT_W, ASPECT_CARD_STYLE_H)


func aspect_selector_rect(field: String) -> Rect2:
    var wr := win_rect()
    var x := wr.position.x + ASPECT_X + 8.0
    if field == "hair":
        return Rect2(x, wr.position.y + ASPECT_CARD_HEAD_Y + 32.0, 448.0, 26.0)
    if field == "beard":
        return Rect2(x, wr.position.y + ASPECT_CARD_HEAD_Y + 90.0, 448.0, 26.0)
    var y := wr.position.y + ASPECT_CARD_STYLE_Y + 32.0
    if field == "outfit":
        return Rect2(x, y, 220.0, 26.0)
    if field == "clothes":
        return Rect2(x + 228.0, y, 220.0, 26.0)
    if field == "mask":
        return Rect2(x, y + 30.0, 220.0, 26.0)
    if field == "mount":
        return Rect2(x + 228.0, y + 30.0, 220.0, 26.0)
    return Rect2()


func aspect_arrow_rect(field: String, side: int) -> Rect2:
    var r := aspect_selector_rect(field)
    if side < 0:
        return Rect2(r.end.x - 50.0, r.position.y + 2.0, 22.0, 22.0)
    return Rect2(r.end.x - 25.0, r.position.y + 2.0, 22.0, 22.0)


func aspect_body_option_rect(body_id: int) -> Rect2:
    var c := aspect_card("body")
    var x := c.position.x + 230.0 + float(clampi(body_id, 0, 1)) * 112.0
    return Rect2(x, c.position.y + 32.0, 108.0, 26.0)


func aspect_palette_shown(field: String) -> int:
    match field:
        "skin":
            return CharacterLooks.SKINS.size()
        "eyes":
            return CharacterLooks.EYES.size()
    return CharacterLooks.HAIR_COLORS.size()


func aspect_locked_from(field: String) -> int:
    if field == "hair_color" or field == "beard_color":
        return CharacterLooks.NATURAL_HAIR_COLORS
    return -1


func aspect_swatch_rect(field: String, id: int) -> Rect2:
    var body := aspect_card("body")
    var head := aspect_card("head")
    var row_y := 0.0
    match field:
        "skin":
            row_y = body.position.y + 62.0
        "hair_color":
            row_y = head.position.y + 62.0
        "beard_color":
            row_y = head.position.y + 120.0
        "eyes":
            row_y = head.position.y + 171.0
    var sx := body.position.x + 116.0 + float(id) * (ASPECT_SWATCH_SIZE.x + ASPECT_SWATCH_GAP)
    return Rect2(sx, row_y + 4.0, ASPECT_SWATCH_SIZE.x, ASPECT_SWATCH_SIZE.y)


func aspect_toggle_rect() -> Rect2:
    var c := aspect_card("head")
    return Rect2(c.position.x + 8.0, c.position.y + 146.0, 448.0, 22.0)


func slot_at(pos: Vector2) -> String:
    if tab != "equipo":
        return ""
    for i in Combat.SLOTS.size():
        if slot_rect(i).has_point(pos):
            return Combat.SLOTS[i]
    return ""


func bag_index_at(pos: Vector2) -> int:
    if tab != "equipo":
        return -1
    for i in BAG_COLS * BAG_ROWS:
        if bag_cell_rect(i).has_point(pos):
            return i
    return -1


# ---------- datos ----------

func aspect_value(field: String) -> String:
    var v: String = str(game.look.get(field, ""))
    match field:
        "outfit": return str(game.LOOK_OUTFIT_NAMES.get(v, v))
        "clothes": return str(game.LOOK_CLOTHES_NAMES.get(v, v))
        "mask": return str(game.LOOK_MASK_NAMES.get(v, v))
        "mount": return str(game.LOOK_MOUNT_NAMES.get(v, v))
    var app: Dictionary = CharacterLooks.from_look(game.look)
    match field:
        "body": return Texts.t("clooks.body.%d" % int(app["body"]))
        "skin": return Texts.t("clooks.skin.%d" % int(app["skin"]))
        "hair": return Texts.t("clooks.hair.%d" % int(app["hair"]))
        "hair_color": return Texts.t("clooks.hair_color.%d" % int(app["hair_color"]))
        "beard": return Texts.t("clooks.beard.%d" % int(app["beard"]))
        "beard_color":
            if int(app["beard_match"]) == 1:
                return Texts.t("clooks.match_note")
            return Texts.t("clooks.beard_color.%d" % int(app["beard_color"]))
        "beard_match": return "Sí" if int(app["beard_match"]) == 1 else "No"
        "eyes": return Texts.t("clooks.eyes.%d" % int(app["eyes"]))
    return v


func preview_layers() -> Array:
    var out: Array = []
    if game == null or game.combat == null:
        return out
    var look: Dictionary = game.look
    var gear: Dictionary = game.equip_ids()
    if look["mount"] != "ninguna":
        var mk: String = game.mount_key(look)
        out.append("mount_%s_%s" % [look["mount"], mk])
        out.append("ride_%s" % mk)
        if gear["armadura"] != "":
            out.append("ride" + gear["armadura"])
        if gear["botas"] != "":
            out.append("ride" + gear["botas"])
        out.append("mounthead_%s" % look["mount"])
        if look["outfit"] == "aventurero" and look["hair"] != "calvo":
            out.append("ridehair_%s_%s" % [look["hair"], look["hair_color"]])
        if look["mask"] != "ninguna":
            out.append("ridemask_%s" % look["mask"])
        if gear["mano_izquierda"] != "":
            out.append("ride" + gear["mano_izquierda"])
        if gear["cabeza"] != "":
            out.append("ride" + gear["cabeza"])
        if gear["amuleto"] != "":
            out.append("ride" + gear["amuleto"])
        if gear["mano_derecha"] != "":
            out.append("ride" + gear["mano_derecha"])
    elif look["outfit"] == "aventurero" and CharacterLooks.look_has_new(look):
        var hi: int = clampi(int(look["hair_id"]), 0, CharacterLooks.HAIR_STYLES.size() - 1)
        var bd: int = clampi(int(look["beard"]), 0, CharacterLooks.BEARD_COUNT - 1)
        var body: int = clampi(int(look["body"]), 0, CharacterLooks.BODY_COUNT - 1)
        if CharacterLooks.HAIR_BACK.has(hi):
            out.append("char_hairback_%d" % hi)
        out.append("char_body_%s" % ("b" if body == 1 else "a"))
        out.append("char_eyes")
        var ck: String = str(look["clothes"])
        if body == 1 and ResourceLoader.exists("res://assets/wardrobe/clothes_%s_b.png" % ck):
            out.append("clothes_%s_b" % ck)
        else:
            out.append("clothes_%s" % ck)
        if gear["armadura"] != "":
            out.append("equip_" + gear["armadura"])
        if gear["botas"] != "":
            out.append("equip_" + gear["botas"])
        if hi != 0:
            out.append("char_hair_%d" % hi)
        if bd != 0:
            out.append("char_beard_%d" % bd)
        if look["mask"] != "ninguna":
            out.append("mask_%s" % look["mask"])
        if gear["mano_izquierda"] != "":
            out.append("equip_" + gear["mano_izquierda"])
        if gear["cabeza"] != "":
            out.append("equip_" + gear["cabeza"])
        if gear["amuleto"] != "":
            out.append("equip_" + gear["amuleto"])
        if gear["mano_derecha"] != "":
            out.append("equip_" + gear["mano_derecha"])
    elif look["outfit"] == "aventurero":
        out.append("body")
        out.append("clothes_%s" % look["clothes"])
        if gear["armadura"] != "":
            out.append("equip_" + gear["armadura"])
        if gear["botas"] != "":
            out.append("equip_" + gear["botas"])
        out.append("hair_%s_%s" % [look["hair"], look["hair_color"]])
        if look["mask"] != "ninguna":
            out.append("mask_%s" % look["mask"])
        if gear["mano_izquierda"] != "":
            out.append("equip_" + gear["mano_izquierda"])
        if gear["cabeza"] != "":
            out.append("equip_" + gear["cabeza"])
        if gear["amuleto"] != "":
            out.append("equip_" + gear["amuleto"])
        if gear["mano_derecha"] != "":
            out.append("equip_" + gear["mano_derecha"])
    else:
        out.append("outfit_%s" % look["outfit"])
        if gear["armadura"] != "":
            out.append("equip_" + gear["armadura"])
        if gear["botas"] != "":
            out.append("equip_" + gear["botas"])
        if gear["mano_izquierda"] != "":
            out.append("equip_" + gear["mano_izquierda"])
        if gear["cabeza"] != "":
            out.append("equip_" + gear["cabeza"])
        if gear["amuleto"] != "":
            out.append("equip_" + gear["amuleto"])
        if gear["mano_derecha"] != "":
            out.append("equip_" + gear["mano_derecha"])
    return out


func sheet_tex(nm: String) -> Texture2D:
    if not sheet_cache.has(nm):
        var path := "res://assets/wardrobe/%s.png" % nm
        sheet_cache[nm] = load(path) if ResourceLoader.exists(path) else null
    return sheet_cache[nm]


func icon_tex(nm: String) -> Texture2D:
    if not icon_cache.has(nm):
        var path := "res://assets/ui/%s.png" % nm
        icon_cache[nm] = load(path) if ResourceLoader.exists(path) else null
    return icon_cache[nm]


func item_icon(id: String) -> String:
    return "icon_none" if id == "" else "icon_" + id


# ---------- texto e iconos ----------

func text_left(s: String, x: float, top: float, sz: int, col: Color, outline: int = 0) -> float:
    var base := top + font.get_ascent(sz)
    if outline > 0:
        draw_string_outline(font, Vector2(x, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, outline, Color(C_OUTLINE.r, C_OUTLINE.g, C_OUTLINE.b, col.a))
    draw_string(font, Vector2(x, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
    return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x


func text_right(s: String, right_x: float, top: float, sz: int, col: Color, outline: int = 0) -> void:
    var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
    text_left(s, right_x - w, top, sz, col, outline)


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


func draw_icon(nm: String, pos: Vector2, sz: float, mod: Color = Color(1, 1, 1, 1)) -> void:
    var tex := icon_tex(nm)
    if tex != null:
        draw_texture_rect(tex, Rect2(pos, Vector2(sz, sz)), false, mod)


# ---------- interacción ----------

func _gui_input(event: InputEvent) -> void:
    if not visible:
        return
    accept_event()
    if event is InputEventMouseMotion:
        drag_pos = event.position
        hover_pos = event.position
        if drag_from != "" and press_pos.distance_to(event.position) > 5.0:
            dragging = true
        queue_redraw()
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        drag_pos = event.position
        hover_pos = event.position
        if event.pressed:
            press_pos = event.position
            on_press(event.position)
        else:
            on_release(event.position)
        queue_redraw()


func on_press(pos: Vector2) -> void:
    drag_from = ""
    drag_id = ""
    dragging = false
    # pestañas
    for i in 2:
        if tab_rect(i).has_point(pos):
            tab = "equipo" if i == 0 else "aspecto"
            return
    # flechas de dirección (muñeco en Equipo, preview en Aspecto)
    if tab == "equipo":
        if doll_arrow_rect(-1).has_point(pos):
            preview_dir = posmod(preview_dir - 1, 8)
            return
        if doll_arrow_rect(1).has_point(pos):
            preview_dir = posmod(preview_dir + 1, 8)
            return
    else:
        if preview_arrow_rect(-1).has_point(pos):
            preview_dir = posmod(preview_dir - 1, 8)
            return
        if preview_arrow_rect(1).has_point(pos):
            preview_dir = posmod(preview_dir + 1, 8)
            return
    if tab == "equipo":
        var slot := slot_at(pos)
        if slot != "":
            var cur: String = game.combat.equipped.get(slot, "")
            if cur != "":
                drag_from = "slot"
                drag_id = cur
            return
        var bi := bag_index_at(pos)
        if bi >= 0:
            var bag: Array = game.combat.bag_entries()
            if bi < bag.size():
                drag_from = "bag"
                drag_id = bag[bi]["id"]
        return
    # aspecto: sexo (fijo, solo avisa), paletas de color, interruptor y flechas de selección
    var app_now: Dictionary = CharacterLooks.from_look(game.look)
    for bid in CharacterLooks.BODY_COUNT:
        if aspect_body_option_rect(bid).has_point(pos):
            aspect_notice = Texts.t("clooks.sex_locked")
            aspect_notice_t = 2.5
            return
    for field in ASPECT_PALETTE_FIELDS:
        var f := str(field)
        for sid in aspect_palette_shown(f):
            if not aspect_swatch_rect(f, sid).has_point(pos):
                continue
            var locked_from := aspect_locked_from(f)
            if locked_from >= 0 and sid >= locked_from:
                aspect_notice = Texts.t("clooks.locked") + "."
                aspect_notice_t = 2.5
                return
            if f == "beard_color" and int(app_now["beard_match"]) == 1:
                return
            game.pick_look_value(f, sid)
            return
    if aspect_toggle_rect().has_point(pos):
        game.pick_look_value("beard_match", 1 - int(app_now["beard_match"]))
        return
    for field in ASPECT_SELECTOR_FIELDS:
        var sf := str(field)
        if aspect_arrow_rect(sf, -1).has_point(pos):
            game.cycle_look_dir(sf, aspect_keys(sf), -1)
            return
        if aspect_arrow_rect(sf, 1).has_point(pos):
            game.cycle_look_dir(sf, aspect_keys(sf), 1)
            return


func on_release(pos: Vector2) -> void:
    if drag_from == "":
        return
    var id := drag_id
    var from := drag_from
    var was_drag := dragging
    drag_from = ""
    drag_id = ""
    dragging = false
    if not was_drag:
        # clic simple: equipar en su ranura o desequipar de la ranura pulsada
        if from == "bag":
            var slot: String = game.combat.default_slot(id)
            if slot != "" and game.combat.equip(id, slot):
                game.rebuild_look()
                game.cue_play("equipar")
        elif from == "slot":
            var s: String = game.combat.equipped_slot(id)
            if s != "" and game.combat.unequip(s) != "":
                game.rebuild_look()
                game.cue_play("equipar")
        return
    # arrastrar y soltar sobre una ranura
    var target := slot_at(pos)
    if target != "":
        if from == "slot" and game.combat.equipped_slot(id) == target:
            return
        if game.combat.can_equip(id, target) and game.combat.equipped.get(target, "") != id:
            if game.combat.equip(id, target):
                game.rebuild_look()
                game.cue_play("equipar")
        return
    # soltado fuera de las ranuras: si venia de una ranura, se desequipa
    if from == "slot":
        var s2: String = game.combat.equipped_slot(id)
        if s2 != "" and game.combat.unequip(s2) != "":
            game.rebuild_look()
            game.cue_play("equipar")


# ---------- dibujo ----------

func _draw() -> void:
    if game == null or game.combat == null:
        return
    var W := size.x
    var H := size.y
    var wr := win_rect()
    draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.035, 0.06, 0.56))
    draw_style_box(sb_frame, wr)
    # cinta con el título
    draw_style_box(sb_ribbon, Rect2(wr.position.x + (WIN_W - 300.0) * 0.5, wr.position.y - 20.0, 300.0, 34.0))
    text_center("PERSONAJE", wr.position.x + WIN_W * 0.5, wr.position.y - 12.0, 17, C_GOLD_XL, 5)
    # pestañas
    var labels := ["Equipo", "Aspecto"]
    for i in 2:
        var tr := tab_rect(i)
        var active: bool = (tab == "equipo" and i == 0) or (tab == "aspecto" and i == 1)
        draw_rect(tr, C_OUTLINE)
        draw_rect(Rect2(tr.position + Vector2(2, 2), tr.size - Vector2(4, 4)), C_GOLD if active else Color(0.09, 0.13, 0.2))
        if active:
            draw_rect(Rect2(tr.position + Vector2(4, 4), tr.size - Vector2(8, 8)), C_GOLD_L)
            text_center(labels[i], tr.position.x + tr.size.x * 0.5, tr.position.y + 6.0, 16, Color("1a1408"))
        else:
            text_center(labels[i], tr.position.x + tr.size.x * 0.5, tr.position.y + 6.0, 16, C_GOLD_L)
    # nivel y experiencia (Fase 4)
    var xp_next: int = int(game.combat.xp_to_next())
    var lv_txt := "Nivel %d" % int(game.combat.level)
    if xp_next > 0:
        lv_txt += "  ·  XP %d/%d" % [int(game.combat.xp), xp_next]
    else:
        lv_txt += "  ·  nivel máximo"
    text_right(lv_txt, wr.end.x - 30.0, wr.position.y + 30.0, 13, C_GOLD_L)
    # información del objeto bajo el cursor o agarrado
    var tip_id := ""
    if dragging and drag_from != "":
        tip_id = drag_id
    elif tab == "equipo":
        var hs := slot_at(hover_pos)
        if hs != "":
            tip_id = game.combat.equipped.get(hs, "")
        else:
            var bi := bag_index_at(hover_pos)
            if bi >= 0:
                var bag: Array = game.combat.bag_entries()
                if bi < bag.size():
                    tip_id = bag[bi]["id"]
    if tab == "equipo":
        draw_doll_panel()
        draw_slots()
        draw_side_panel(tip_id)
        draw_footer_equipo()
    else:
        draw_preview()
        draw_aspect_tab()
    # objeto arrastrado
    if dragging and drag_from != "":
        draw_icon(item_icon(drag_id), drag_pos - Vector2(16, 16), 32)
        draw_tooltip(drag_id, drag_pos)


# Celda de una capa char_* con la paleta del aspecto actual (misma regla que el shader).
func char_cell_tex(nm: String, col: int, row: int) -> Texture2D:
    var src := sheet_tex(nm)
    if src == null:
        return null
    var lk: Dictionary = game.look
    var hc: int = int(lk.get("hair_color_id", 0))
    var pal: Array = []
    var passthrough := false
    if nm.begins_with("char_body"):
        pal = CharacterLooks.palette("skin", int(lk.get("skin", 0)))
        passthrough = true
    elif nm == "char_eyes":
        pal = CharacterLooks.palette("eyes", int(lk.get("eyes", 0)))
    elif nm.begins_with("char_beard"):
        var bc: int = hc if int(lk.get("beard_match", 1)) == 1 else int(lk.get("beard_color_id", 0))
        pal = CharacterLooks.palette("hair_color", bc)
    else:
        pal = CharacterLooks.palette("hair_color", hc)
    return CharTex.cell(src, col, row, pal, passthrough)


func draw_character(center: Vector2) -> void:
    var look: Dictionary = game.look
    var mounted: bool = look["mount"] != "ninguna"
    var cell := 48.0 if mounted else 32.0
    var sc := 4.0 if mounted else 5.0
    var origin := center - Vector2(cell * sc * 0.5, cell * sc * 0.5)
    var col := int(anim_t * 3.0) % 2
    for nm in preview_layers():
        var tex: Texture2D = null
        if str(nm).begins_with("char_"):
            tex = char_cell_tex(str(nm), col, preview_dir)
            if tex != null:
                draw_texture_rect(tex, Rect2(origin, Vector2(cell * sc, cell * sc)), false)
            continue
        tex = sheet_tex(nm)
        if tex == null:
            continue
        draw_texture_rect_region(tex, Rect2(origin, Vector2(cell * sc, cell * sc)), Rect2(col * cell, preview_dir * cell, cell, cell))


func draw_preview() -> void:
    var pr := preview_rect()
    draw_rect(pr, Color(0.045, 0.065, 0.105, 0.94))
    draw_rect(pr, C_OUTLINE, false, 2.0)
    draw_rect(Rect2(pr.position + Vector2(3, 3), pr.size - Vector2(6, 6)), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.42), false, 1.0)
    for corner in [pr.position, Vector2(pr.end.x, pr.position.y), Vector2(pr.position.x, pr.end.y), pr.end]:
        draw_rect(Rect2(corner - Vector2(3, 3), Vector2(6, 6)), C_GOLD)
    text_center("VISTA PREVIA", pr.position.x + pr.size.x * 0.5, pr.position.y + 10.0, 10, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.85))
    var center := Vector2(pr.position.x + pr.size.x * 0.5, pr.position.y + 148.0)
    var stage := Rect2(center.x - 74.0, center.y - 106.0, 148.0, 212.0)
    draw_rect(stage, Color(0.08, 0.115, 0.18, 0.45))
    draw_rect(stage, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.18), false, 1.0)
    draw_character(center)
    draw_line(Vector2(center.x - 64.0, center.y + 90.0), Vector2(center.x + 64.0, center.y + 90.0), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.32), 1.0)
    text_center("Mirando al %s" % DIR_NAMES[preview_dir].to_lower(), pr.position.x + pr.size.x * 0.5, pr.end.y - 78.0, 12, C_MUTED)
    for side in [-1, 1]:
        var ar := preview_arrow_rect(side)
        var hov := ar.has_point(hover_pos)
        draw_rect(ar, C_OUTLINE)
        draw_rect(Rect2(ar.position + Vector2(1, 1), ar.size - Vector2(2, 2)), Color(0.14, 0.20, 0.31) if hov else Color(0.09, 0.13, 0.2))
        draw_rect(Rect2(ar.position + Vector2(1, 1), ar.size - Vector2(2, 2)), C_GOLD_L if hov else C_GOLD, false, 1.0)
        text_center("‹" if side < 0 else "›", ar.position.x + ar.size.x * 0.5, ar.position.y + 2.0, 20, C_GOLD_XL if hov else C_GOLD_L)


func draw_doll_panel() -> void:
    var dr := doll_rect()
    draw_rect(dr, Color(0.045, 0.065, 0.105, 0.92))
    draw_rect(dr, C_OUTLINE, false, 2.0)
    draw_rect(Rect2(dr.position + Vector2(3, 3), dr.size - Vector2(6, 6)), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.45), false, 1.0)
    for corner in [dr.position, Vector2(dr.end.x, dr.position.y), Vector2(dr.position.x, dr.end.y), dr.end]:
        draw_rect(Rect2(corner - Vector2(3, 3), Vector2(6, 6)), C_GOLD)
    var c := doll_center()
    var frame := Rect2(c.x - 100.0, c.y - 100.0, 200.0, 200.0)
    draw_rect(frame, Color(0.09, 0.13, 0.2, 0.35))
    draw_rect(frame, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.2), false, 1.0)
    draw_character(c)
    draw_line(Vector2(c.x - 72.0, c.y + 100.0), Vector2(c.x + 72.0, c.y + 100.0), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.3), 1.0)
    var cx := dr.position.x + dr.size.x * 0.5
    text_center(DIR_NAMES[preview_dir], cx, dr.end.y - 36.0, 12, C_MUTED)
    for side in [-1, 1]:
        var ar := doll_arrow_rect(side)
        draw_rect(ar, C_OUTLINE)
        draw_rect(Rect2(ar.position + Vector2(1, 1), ar.size - Vector2(2, 2)), Color(0.09, 0.13, 0.2))
        draw_rect(Rect2(ar.position + Vector2(1, 1), ar.size - Vector2(2, 2)), C_GOLD, false, 1.0)
        text_center("‹" if side < 0 else "›", ar.position.x + ar.size.x * 0.5, ar.position.y + 1.0, 20, C_GOLD_L)


func draw_slots() -> void:
    for i in Combat.SLOTS.size():
        var slot: String = Combat.SLOTS[i]
        var id: String = game.combat.equipped.get(slot, "")
        var r := slot_rect(i)
        var target_ok: bool = dragging and drag_from != "" and game.combat.can_equip(drag_id, slot) and id != drag_id
        var hovered := slot_at(hover_pos) == slot
        # ranura cuadrada con bisel, al estilo de Tibia / Ragnarok
        draw_rect(Rect2(r.position - Vector2(3, 3), r.size + Vector2(6, 6)), C_OUTLINE)
        draw_rect(Rect2(r.position - Vector2(2, 2), r.size + Vector2(4, 4)), Color(0.13, 0.18, 0.27))
        draw_rect(r, Color(0.05, 0.08, 0.13))
        if target_ok:
            draw_rect(r, C_GOLD_L, false, 2.0)
        elif hovered:
            draw_rect(r, C_GOLD_L, false, 1.0)
        else:
            draw_rect(r, C_GOLD if id != "" else Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.45), false, 1.0)
        if id == "":
            draw_icon(SLOT_ICONS.get(slot, "icon_none"), r.position + Vector2(5, 5), 38, Color(1, 1, 1, 0.24))
        else:
            draw_icon(item_icon(id), r.position + Vector2(4, 4), 40)
        # nombre de la ranura debajo
        text_center(String(SLOT_LABELS.get(slot, slot)), r.position.x + 24.0, r.end.y + 1.0, 9, C_GOLD_L if id != "" else C_GOLD)
        # tecla 1-8
        var badge := Rect2(r.position.x + 2.0, r.position.y + 2.0, 14.0, 14.0)
        draw_rect(badge, Color(0.03, 0.05, 0.09, 0.92))
        draw_rect(badge, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.7), false, 1.0)
        text_center(str(i + 1), badge.position.x + 7.0, badge.position.y, 9, C_GOLD_L)


func bonus_lines(bonus: String, max_w: float, sz: int) -> Array:
    var out: Array = []
    var cur := ""
    for p in bonus.split("  ·  "):
        var trial := p if cur == "" else cur + "  ·  " + p
        if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > max_w:
            out.append(cur)
            cur = p
        else:
            cur = trial
    if cur != "":
        out.append(cur)
    return out


func detail_lines(text: String, max_w: float, sz: int) -> Array:
    if text.contains("  ·  "):
        return bonus_lines(text, max_w, sz)
    var out: Array = []
    var cur := ""
    for w in text.split(" ", false):
        var trial := w if cur == "" else cur + " " + w
        if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > max_w:
            out.append(cur)
            cur = w
        else:
            cur = trial
    if cur != "":
        out.append(cur)
    return out


func draw_side_panel(tip_id: String) -> void:
    var wr := win_rect()
    var x0 := wr.position.x + SIDE_X
    # franja de estadísticas
    var sr := Rect2(x0, wr.position.y + 64.0, SIDE_W, 34.0)
    draw_rect(sr, Color(0.05, 0.08, 0.13, 0.85))
    draw_rect(sr, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.4), false, 1.0)
    draw_icon("icon_sword", Vector2(x0 + 10.0, sr.position.y + 9.0), 16)
    text_left("Ataque %d" % int(game.combat.atk), x0 + 30.0, sr.position.y + 8.0, 13, C_CREAM)
    draw_icon("icon_shield", Vector2(x0 + 122.0, sr.position.y + 9.0), 16)
    text_left("Defensa %d" % int(game.combat.def), x0 + 142.0, sr.position.y + 8.0, 13, C_CREAM)
    draw_icon("icon_heart", Vector2(x0 + 248.0, sr.position.y + 9.0), 16)
    text_left("PV %d/%d" % [int(ceil(game.combat.hp)), int(game.combat.hp_max)], x0 + 268.0, sr.position.y + 8.0, 13, C_CREAM)
    # mochila y monedero Aureus
    var bag: Array = game.combat.bag_entries()
    var o := bag_origin()
    text_left("MOCHILA %d/%d" % [bag.size(), Combat.INVENTORY_CAPACITY], x0, wr.position.y + 105.0, 12, C_GOLD)
    draw_icon("icon_aureus", Vector2(x0 + 136.0, wr.position.y + 104.0), 16)
    text_left(str(game.combat.aureus), x0 + 156.0, wr.position.y + 104.0, 13, C_GOLD_L)
    text_right("Clic equipa · Arrastra", x0 + SIDE_W, wr.position.y + 106.0, 10, C_MUTED)
    var hover_bi := bag_index_at(hover_pos)
    for i in BAG_COLS * BAG_ROWS:
        var cr := bag_cell_rect(i)
        draw_rect(cr, Color(0.05, 0.08, 0.13, 0.78))
        if i < bag.size() and i == hover_bi:
            draw_rect(cr, C_GOLD_L, false, 1.0)
        else:
            draw_rect(cr, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.35), false, 1.0)
    for i in bag.size():
        if i >= BAG_COLS * BAG_ROWS:
            break
        var id2: String = bag[i]["id"]
        var qty2: int = int(bag[i]["qty"])
        var cr2 := bag_cell_rect(i)
        var dim: bool = dragging and drag_from == "bag" and drag_id == id2
        draw_icon(item_icon(id2), cr2.position + Vector2(3, 3), 36, Color(1, 1, 1, 0.3 if dim else 1.0))
        if qty2 > 1:
            draw_string_outline(font, Vector2(cr2.position.x + 21.0, cr2.end.y - 3.0), "x%d" % qty2, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, C_OUTLINE)
            draw_string(font, Vector2(cr2.position.x + 21.0, cr2.end.y - 3.0), "x%d" % qty2, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, C_GOLD_XL)
    if bag.is_empty():
        text_center("Vacía: derrota criaturas y recoge su botín", o.x + (BAG_COLS * BAG_STEP - 3.0) * 0.5, o.y + 98.0, 12, C_MUTED)
    # detalle del objeto (estilo Ragnarok / Elden Ring)
    var dr := Rect2(x0, wr.position.y + 366.0, SIDE_W, 82.0)
    draw_rect(dr, Color(0.05, 0.08, 0.13, 0.85))
    draw_rect(dr, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.45), false, 1.0)
    if tip_id == "":
        text_left("DETALLE DEL OBJETO", dr.position.x + 12.0, dr.position.y + 9.0, 10, C_GOLD)
        text_left("Pasa el cursor por un objeto para ver su nombre y sus bonus.", dr.position.x + 12.0, dr.position.y + 27.0, 11, C_MUTED)
        text_left("Clic: equipar o desequipar  ·  Arrastra para mover.", dr.position.x + 12.0, dr.position.y + 45.0, 11, C_MUTED)
        return
    var box := Rect2(dr.position.x + 10.0, dr.position.y + 12.0, 58.0, 58.0)
    draw_rect(box, C_OUTLINE)
    draw_rect(Rect2(box.position + Vector2(2, 2), box.size - Vector2(4, 4)), Color(0.11, 0.16, 0.24))
    draw_rect(Rect2(box.position + Vector2(2, 2), box.size - Vector2(4, 4)), C_GOLD, false, 1.0)
    draw_icon(item_icon(tip_id), box.position + Vector2(6, 6), 46)
    var tx := dr.position.x + 78.0
    text_left(fit_text(game.combat.item_name(tip_id), SIDE_W - 208.0, 15), tx, dr.position.y + 7.0, 15, C_GOLD_L)
    var price_txt := "  ·  %d Aureus" % game.combat.price_of(tip_id) if game.combat.price_of(tip_id) > 0 else ""
    text_left(String(KIND_NAMES.get(game.combat.item_slot(tip_id), "Ninguno")) + price_txt, tx, dr.position.y + 26.0, 11, C_MUTED)
    var eq_slot: String = game.combat.equipped_slot(tip_id)
    var state_txt := "En la mochila" if eq_slot == "" else "Equipado: %s" % String(Combat.SLOT_NAMES.get(eq_slot, eq_slot))
    if game.combat.stack_max(tip_id) > 1:
        state_txt = "x%d en la mochila" % game.combat.stack_count(tip_id)
    text_right(state_txt, dr.end.x - 12.0, dr.position.y + 9.0, 10, C_MUTED)
    var bonus: String = game.combat.item_bonus(tip_id)
    var is_bonus := bonus != ""
    if bonus == "":
        bonus = game.combat.item_desc(tip_id)
    if bonus != "":
        var lines := detail_lines(bonus, SIDE_W - 92.0, 11)
        for li in mini(lines.size(), 3):
            text_left(String(lines[li]), tx, dr.position.y + 41.0 + li * 13.0, 11, C_TEAL if is_bonus else C_MUTED)


func draw_footer_equipo() -> void:
    var wr := win_rect()
    text_left("Arrastra y suelta entre mochila y ranuras  ·  Clic para equipar o desequipar  ·  Teclas 1-8 cambian la ranura", wr.position.x + 28.0, wr.end.y - 36.0, 10, C_MUTED)


func aspect_swatch_hover() -> Dictionary:
    var app: Dictionary = CharacterLooks.from_look(game.look)
    for field in ASPECT_PALETTE_FIELDS:
        var f := str(field)
        if f == "beard_color" and int(app["beard_match"]) == 1:
            continue
        var locked_from := aspect_locked_from(f)
        for i in aspect_palette_shown(f):
            if aspect_swatch_rect(f, i).has_point(hover_pos):
                return {"field": f, "id": i, "locked": locked_from >= 0 and i >= locked_from}
    return {}


func draw_aspect_lock(c: Vector2, col: Color) -> void:
    draw_arc(c + Vector2(0.0, -1.5), 2.6, PI, TAU, 8, col, 1.2)
    draw_rect(Rect2(c.x - 3.5, c.y - 1.5, 7.0, 5.5), col)
    draw_rect(Rect2(c.x - 1.0, c.y + 0.5, 2.0, 2.0), Color(0.05, 0.07, 0.11, 0.9))


func draw_aspect_card(r: Rect2, title: String) -> void:
    draw_rect(r, Color(0.045, 0.065, 0.105, 0.86))
    draw_rect(r, C_OUTLINE, false, 2.0)
    draw_rect(Rect2(r.position + Vector2(2, 2), r.size - Vector2(4, 4)), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.25), false, 1.0)
    var tw := text_left(title, r.position.x + 14.0, r.position.y + 7.0, 11, C_GOLD_L)
    var ly := r.position.y + 23.0
    var lx := r.position.x + 14.0 + tw + 9.0
    draw_rect(Rect2(lx - 5.0, ly - 2.0, 4.0, 4.0), C_GOLD)
    draw_line(Vector2(lx, ly), Vector2(r.end.x - 14.0, ly), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.3), 1.0)


func draw_aspect_body() -> void:
    var c := aspect_card("body")
    var lw := text_left("SEXO", c.position.x + 14.0, c.position.y + 38.0, 11, C_GOLD)
    # El sexo se elige al crear el personaje: aquí solo se muestra con candado.
    text_left(Texts.t("clooks.sex_locked"), c.position.x + 14.0 + lw + 8.0, c.position.y + 39.0, 10, C_MUTED)
    var cur: int = int(CharacterLooks.from_look(game.look)["body"])
    for bid in CharacterLooks.BODY_COUNT:
        var r := aspect_body_option_rect(bid)
        var active: bool = bid == cur
        draw_rect(r, C_OUTLINE)
        if active:
            draw_rect(Rect2(r.position + Vector2(1, 1), r.size - Vector2(2, 2)), C_GOLD)
            draw_rect(Rect2(r.position + Vector2(3, 3), r.size - Vector2(6, 6)), C_GOLD_L)
            text_center(Texts.t("clooks.body.%d" % bid), r.position.x + r.size.x * 0.5, r.position.y + 5.0, 12, Color("1a1408"))
            draw_aspect_lock(Vector2(r.position.x + 13.0, r.position.y + 13.5), Color(0.16, 0.12, 0.05, 0.85))
        else:
            draw_rect(Rect2(r.position + Vector2(1, 1), r.size - Vector2(2, 2)), Color(0.07, 0.10, 0.155))
            draw_rect(Rect2(r.position + Vector2(1, 1), r.size - Vector2(2, 2)), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.30), false, 1.0)
            draw_aspect_lock(Vector2(r.position.x + 13.0, r.position.y + 13.5), Color(0.70, 0.67, 0.60, 0.80))
            text_center(Texts.t("clooks.body.%d" % bid), r.position.x + r.size.x * 0.5 + 5.0, r.position.y + 5.0, 12, Color(C_MUTED.r, C_MUTED.g, C_MUTED.b, 0.80))


func draw_aspect_selector(field: String) -> void:
    var r := aspect_selector_rect(field)
    var half: bool = r.size.x < 300.0
    draw_rect(r, Color(0.05, 0.075, 0.12, 0.78))
    draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.22))
    var label := aspect_label(field).to_upper()
    var lx := r.position.x + 10.0
    text_left(label, lx, r.position.y + 7.0, 11, C_GOLD)
    var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
    var ar_l := aspect_arrow_rect(field, -1)
    var val_right := ar_l.position.x - 8.0
    var vsz := 11 if half else 12
    var max_w := val_right - (lx + lw + 8.0)
    text_right(fit_text(aspect_value(field), maxf(max_w, 20.0), vsz), val_right, r.position.y + (6.0 if half else 5.0), vsz, C_CREAM)
    for side in [-1, 1]:
        var ar := aspect_arrow_rect(field, side)
        var hov := ar.has_point(hover_pos)
        draw_rect(ar, C_OUTLINE)
        draw_rect(Rect2(ar.position + Vector2(1, 1), ar.size - Vector2(2, 2)), Color(0.14, 0.20, 0.31) if hov else Color(0.08, 0.115, 0.175))
        draw_rect(Rect2(ar.position + Vector2(1, 1), ar.size - Vector2(2, 2)), C_GOLD_L if hov else C_GOLD, false, 1.0)
        text_center("‹" if side < 0 else "›", ar.position.x + ar.size.x * 0.5, ar.position.y + 1.0, 18, C_GOLD_XL if hov else C_GOLD_L)


func draw_aspect_palette(field: String, match_on: bool) -> void:
    var dim: bool = field == "beard_color" and match_on
    var locked_from := aspect_locked_from(field)
    var kind := "hair_color" if (field == "hair_color" or field == "beard_color") else field
    var cur: int = int(CharacterLooks.from_look(game.look)[field])
    var card := aspect_card("body") if field == "skin" else aspect_card("head")
    var y0 := aspect_swatch_rect(field, 0).position.y - 4.0
    text_left(aspect_label(field).to_upper(), card.position.x + 14.0, y0 + 5.0, 11, C_MUTED if dim else C_GOLD)
    for i in aspect_palette_shown(field):
        var sr := aspect_swatch_rect(field, i)
        var locked: bool = locked_from >= 0 and i >= locked_from
        var sel: bool = i == cur and not dim and not locked
        var hov: bool = sr.has_point(hover_pos) and not dim and not locked
        var col: Color = CharacterLooks.swatch(kind, i)
        draw_rect(Rect2(sr.position - Vector2(1, 1), sr.size + Vector2(2, 2)), C_OUTLINE)
        draw_rect(sr, Color(col.r, col.g, col.b, 0.28 if (dim or locked) else 1.0))
        if sel:
            draw_rect(sr.grow(1.0), C_GOLD_XL, false, 2.0)
        elif hov:
            draw_rect(sr.grow(1.0), C_GOLD_L, false, 1.0)
        if locked:
            draw_rect(Rect2(sr.position - Vector2(1, 1), sr.size + Vector2(2, 2)), Color(C_OUTLINE.r, C_OUTLINE.g, C_OUTLINE.b, 0.55), false, 1.0)
            draw_aspect_lock(sr.get_center(), Color(0.95, 0.90, 0.80, 0.85))


func draw_aspect_toggle(match_on: bool) -> void:
    var r := aspect_toggle_rect()
    var hov := r.has_point(hover_pos)
    draw_rect(r, Color(0.05, 0.075, 0.12, 0.78 if hov else 0.5))
    draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.16))
    text_left("Mismo color que el pelo", r.position.x + 10.0, r.position.y + 4.0, 12, C_CREAM)
    var sw := Rect2(r.end.x - 52.0, r.position.y + 2.0, 36.0, 18.0)
    draw_rect(Rect2(sw.position - Vector2(1, 1), sw.size + Vector2(2, 2)), C_OUTLINE)
    draw_rect(sw, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.85) if match_on else Color(0.10, 0.14, 0.21))
    draw_rect(sw, C_GOLD_L if (match_on or hov) else Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.55), false, 1.0)
    var kx := sw.end.x - 9.0 if match_on else sw.position.x + 9.0
    draw_circle(Vector2(kx, sw.position.y + sw.size.y * 0.5), 5.5, C_GOLD_XL if match_on else C_MUTED)


func draw_aspect_notes() -> void:
    var pr := preview_rect()
    var x := pr.position.x + 2.0
    var y := pr.end.y + 12.0
    text_left("Cambia cada opción con las flechas.", x, y, 10, C_MUTED)
    text_left("Teclas: V pelo · Q color · C ropa · M máscara", x, y + 13.0, 10, C_MUTED)
    text_left("G montura · O conjunto", x, y + 26.0, 10, C_MUTED)
    if aspect_notice_t > 0.0 and aspect_notice != "":
        text_left(aspect_notice, x, y + 39.0, 10, C_TEAL)
    else:
        text_left("Colores de fantasía: se consiguen jugando.", x, y + 39.0, 10, C_MUTED)


func draw_aspect_tab() -> void:
    var match_on: bool = int(CharacterLooks.from_look(game.look)["beard_match"]) == 1
    draw_aspect_card(aspect_card("body"), "CUERPO")
    draw_aspect_body()
    draw_aspect_palette("skin", match_on)
    draw_aspect_card(aspect_card("head"), "CABEZA")
    draw_aspect_selector("hair")
    draw_aspect_palette("hair_color", match_on)
    draw_aspect_selector("beard")
    draw_aspect_palette("beard_color", match_on)
    draw_aspect_toggle(match_on)
    draw_aspect_palette("eyes", match_on)
    draw_aspect_card(aspect_card("style"), "ESTILO")
    for field in ASPECT_SELECTOR_FIELDS:
        draw_aspect_selector(str(field))
    draw_aspect_notes()
    var hs := aspect_swatch_hover()
    if not hs.is_empty():
        var f := str(hs["field"])
        var i := int(hs["id"])
        var nm := Texts.t("clooks.%s.%d" % [f, i])
        if bool(hs["locked"]):
            nm += " · " + Texts.t("clooks.locked")
        var w := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 16.0
        var p := hover_pos + Vector2(14.0, 18.0)
        if p.x + w > size.x - 8.0:
            p.x = size.x - 8.0 - w
        if p.y + 24.0 > size.y - 8.0:
            p.y = size.y - 8.0 - 24.0
        draw_rect(Rect2(p, Vector2(w, 22.0)), Color(0.04, 0.06, 0.10, 0.97))
        draw_rect(Rect2(p, Vector2(w, 22.0)), C_GOLD, false, 1.0)
        text_left(nm, p.x + 8.0, p.y + 4.0, 11, C_GOLD_L)


func draw_tooltip(id: String, pos: Vector2) -> void:
    var nm: String = game.combat.item_name(id)
    var bonus: String = game.combat.item_bonus(id)
    if bonus == "":
        bonus = game.combat.item_desc(id)
    var slot_name: String = KIND_NAMES.get(game.combat.item_slot(id), "Ninguno")
    var w := maxf(font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, font.get_string_size(bonus, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x) + 28.0
    w = maxf(w, 150.0)
    var h := 62.0
    var p := pos + Vector2(20, 16)
    if p.x + w > size.x - 8.0:
        p.x = size.x - 8.0 - w
    if p.y + h > size.y - 8.0:
        p.y = size.y - 8.0 - h
    draw_rect(Rect2(p, Vector2(w, h)), Color(0.05, 0.07, 0.12, 0.97))
    draw_rect(Rect2(p, Vector2(w, h)), C_GOLD, false, 2.0)
    text_left(nm, p.x + 12.0, p.y + 7.0, 14, C_GOLD_L)
    text_left(slot_name, p.x + 12.0, p.y + 26.0, 11, C_MUTED)
    if bonus != "":
        text_left(bonus, p.x + 12.0, p.y + 42.0, 12, C_TEAL)
