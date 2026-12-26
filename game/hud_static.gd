extends Control
# Capa estatica del HUD: tarjeta de estado, panel de ambiente, tarjeta de Ambar y panel
# del minimapa de la ciudad nueva. Se dibuja en un SubViewport (UPDATE_ONCE)
# que hud.gd solo renueva cuando cambia el contenido; el HUD compone esa textura en una
# llamada de dibujo y añade encima solo lo animado (flecha del jugador, puntero de Ambar,
# avisos, tutorial y tour). Antes se redibujaban ~109 llamadas de dibujo cada fotograma.

const Texts = preload("res://texts.gd")

const C_CREAM := Color("f2e6c8")
const C_MUTED := Color("b8ae94")
const C_GOLD := Color("ca9c52")
const C_GOLD_L := Color("f4d696")
const C_GOLD_XL := Color("fff2ce")
const C_TEAL := Color("9ce8ec")
const C_OUTLINE := Color("0a0d14")
const AMBER_CARD := Rect2(18.0, 486.0, 356.0, 108.0)

var host: Control = null
var data: Dictionary = {}


func setup(d: Dictionary) -> void:
    data = d
    queue_redraw()


func _icon(n: String, pos: Vector2, sz: float, mod: Color = Color(1, 1, 1, 1)) -> void:
    if host == null:
        return
    var tex: Texture2D = host.icon_tex(n)
    if tex != null:
        draw_texture_rect(tex, Rect2(pos, Vector2(sz, sz)), false, mod)


func _text_left(s: String, x: float, top: float, sz: int, col: Color, outline: int = 0) -> float:
    var font: Font = host.font
    var base := top + font.get_ascent(sz)
    if outline > 0:
        draw_string_outline(font, Vector2(x, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, outline, Color(C_OUTLINE.r, C_OUTLINE.g, C_OUTLINE.b, col.a))
    draw_string(font, Vector2(x, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
    return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x


func _text_right(s: String, right_x: float, top: float, sz: int, col: Color, outline: int = 0) -> float:
    var w: float = host.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
    _text_left(s, right_x - w, top, sz, col, outline)
    return w


func _text_center(s: String, center_x: float, top: float, sz: int, col: Color, outline: int = 0) -> void:
    var w: float = host.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
    _text_left(s, center_x - w * 0.5, top, sz, col, outline)


func _wrap_lines(lines: Array, width: float, sz: int) -> Array:
    var out: Array = []
    var font: Font = host.font
    for line in lines:
        var words := String(line).split(" ", false)
        var cur := ""
        for w in words:
            var trial := w if cur == "" else cur + " " + w
            if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > width:
                out.append(cur)
                cur = w
            else:
                cur = trial
        out.append(cur)
    return out


func _divider(x: float, y: float, w: float) -> void:
    var mid := x + w * 0.5
    draw_line(Vector2(x, y), Vector2(mid - 10, y), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.8), 1.0)
    draw_line(Vector2(mid + 10, y), Vector2(x + w, y), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.8), 1.0)
    draw_rect(Rect2(mid - 3, y - 3, 6, 6), C_GOLD)
    draw_rect(Rect2(mid - 1, y - 1, 2, 2), C_GOLD_XL)


func _draw() -> void:
    if host == null or host.get("combat") == null:
        return
    draw_status_card()
    draw_env_panel()
    draw_amber_card()
    if bool(data.get("mm_on", false)):
        draw_minimap_panel()


func draw_status_card() -> void:
    var card := Rect2(18, 14, 356, 160)
    draw_style_box(host.sb_frame, card)
    var cx := card.position.x + 22
    var cy := card.position.y + 16
    _icon("icon_sword", Vector2(card.position.x + 26, cy + 2), 16)
    _text_left(str(data.get("title", "")), cx + 22, cy, 19, C_GOLD_L, 4)
    var state := int(data.get("state", 0))
    if state != 0:
        _text_right(str(data.get("st_txt", "DERRIBADO")), card.position.x + card.size.x - 22, cy + 4, 12, Color("ff8a72"), 4)
    elif float(data.get("prot", 0.0)) > 0.0:
        _text_right("PROTEGIDO %.1f s" % float(data.get("prot", 0.0)), card.position.x + card.size.x - 22, cy + 4, 11, C_TEAL, 4)
    cy += 28

    # barra de PV
    _icon("icon_heart", Vector2(cx - 2, cy), 32)
    var bar_rect := Rect2(cx + 38, cy + 8, 194, 22)
    draw_style_box(host.sb_bar_bg, bar_rect)
    var ratio := clampf(float(data.get("ratio_hp", 0.0)), 0.0, 1.0)
    if ratio > 0.0:
        var fw := maxf(10.0, (bar_rect.size.x - 10.0) * ratio)
        draw_style_box(host.sb_bar_fill, Rect2(bar_rect.position.x + 5, bar_rect.position.y + 5, fw, 12))
    _text_right(str(data.get("hp_txt", "")), card.position.x + card.size.x - 22, cy + 12, 15, C_CREAM, 4)
    cy += 38

    # ataque, defensa y monedero Aureus
    _icon("icon_sword", Vector2(cx, cy), 16)
    _text_left("Ataque %d" % int(data.get("atk", 0)), cx + 20, cy, 14, C_CREAM, 4)
    _icon("icon_shield", Vector2(cx + 128, cy), 16)
    _text_left("Defensa %d" % int(data.get("def", 0)), cx + 148, cy, 14, C_CREAM, 4)
    _icon("icon_aureus", Vector2(cx + 262, cy + 1), 16)
    _text_right(str(int(data.get("aureus", 0))), card.position.x + card.size.x - 22, cy + 1, 14, C_GOLD_L, 4)

    # nivel y experiencia (Fase 4)
    cy += 24
    _text_left("Nivel %d" % int(data.get("level", 0)), cx, cy, 13, C_GOLD_L, 4)
    var xp_next := int(data.get("xp_next", 0))
    var xp_label := "NIVEL MÁXIMO" if xp_next <= 0 else "XP %d / %d" % [int(data.get("xp", 0.0)), xp_next]
    _text_right(xp_label, card.position.x + card.size.x - 22, cy, 12, C_CREAM, 4)
    var xbar := Rect2(cx, cy + 20.0, card.size.x - 44.0, 18.0)
    draw_style_box(host.sb_bar_bg, xbar)
    if xp_next > 0:
        var xr := clampf(float(data.get("xp_ratio", 0.0)), 0.0, 1.0)
        if xr > 0.0:
            draw_style_box(host.sb_bar_fill, Rect2(xbar.position.x + 5.0, xbar.position.y + 5.0, maxf(8.0, (xbar.size.x - 10.0) * xr), 8.0))


func draw_env_panel() -> void:
    var W := float(data.get("W", size.x))
    var pw := 372.0
    var content_w := pw - 44.0
    var env_wrap := _wrap_lines(data.get("env_lines", []), content_w, 13)
    var look_wrap := _wrap_lines(data.get("look_lines", []), content_w, 13)
    var ph := 14.0 + 26.0 + env_wrap.size() * 18.0 + 22.0 + look_wrap.size() * 18.0
    var debug_line := str(data.get("debug_line", ""))
    if debug_line != "":
        ph += 26.0
    ph += 14.0
    var rect := Rect2(W - 18.0 - pw, 14, pw, ph)
    draw_style_box(host.sb_frame, rect)
    var cx := rect.position.x + 22
    var cy := rect.position.y + 14
    _icon("icon_clock", Vector2(cx, cy + 2), 16)
    _text_left(str(data.get("env_title", "")), cx + 22, cy, 17, C_GOLD_L, 4)
    cy += 26
    for line in env_wrap:
        _text_left(line, cx, cy, 13, C_CREAM, 3)
        cy += 18.0
    cy += 6.0
    _divider(cx, cy + 4, content_w)
    cy += 16.0
    for line in look_wrap:
        _text_left(line, cx, cy, 13, C_MUTED, 3)
        cy += 18.0
    if debug_line != "":
        cy += 4.0
        _text_left(debug_line, cx, cy, 12, Color(C_MUTED.r, C_MUTED.g, C_MUTED.b, 0.7), 3)


func draw_amber_card() -> void:
    if not bool(data.get("amber_on", false)):
        return
    var card := AMBER_CARD
    draw_style_box(host.sb_frame, card)
    draw_amber_badge(Vector2(card.position.x + 44.0, card.position.y + 58.0), 25.0)
    var cx := card.position.x + 82.0
    var cw := card.position.x + card.size.x - 18.0 - cx
    _text_left(Texts.t("amber.title").to_upper(), cx, card.position.y + 12.0, 11, C_GOLD_L, 3)
    var cy := card.position.y + 31.0
    for line in _wrap_lines([str(data.get("amber_tip", ""))], cw, 13):
        _text_left(str(line), cx, cy, 13, C_CREAM, 3)
        cy += 18.0


func draw_amber_badge(c: Vector2, r: float = 25.0) -> void:
    var now := Time.get_ticks_msec() * 0.001
    var orange := Color("f08a2e")
    var orange_d := Color("c96a1e")
    var cream := Color("ffe9c4")
    var ear_in := Color("3a1c10")
    draw_circle(c, r + 5.0, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.14 + 0.05 * sin(now * 2.5)))
    draw_circle(c, r + 2.0, C_OUTLINE)
    draw_circle(c, r, Color(0.11, 0.075, 0.05, 0.98))
    draw_arc(c, r, 0.0, TAU, 32, C_GOLD, 2.0, true)
    # Orejas
    draw_colored_polygon(PackedVector2Array([c + Vector2(-16.0, -13.0), c + Vector2(-13.0, -22.0), c + Vector2(-5.0, -15.0)]), orange)
    draw_colored_polygon(PackedVector2Array([c + Vector2(16.0, -13.0), c + Vector2(13.0, -22.0), c + Vector2(5.0, -15.0)]), orange)
    draw_colored_polygon(PackedVector2Array([c + Vector2(-12.5, -15.0), c + Vector2(-11.5, -19.5), c + Vector2(-8.0, -15.5)]), ear_in)
    draw_colored_polygon(PackedVector2Array([c + Vector2(12.5, -15.0), c + Vector2(11.5, -19.5), c + Vector2(8.0, -15.5)]), ear_in)
    # Cara
    draw_colored_polygon(PackedVector2Array([c + Vector2(-18.0, -12.0), c + Vector2(18.0, -12.0), c + Vector2(15.0, 3.0), c + Vector2(8.0, 11.0), c + Vector2(0.0, 16.0), c + Vector2(-8.0, 11.0), c + Vector2(-15.0, 3.0)]), orange)
    draw_colored_polygon(PackedVector2Array([c + Vector2(-15.0, 2.0), c + Vector2(-8.0, 5.0), c + Vector2(-8.0, 11.0), c + Vector2(-15.0, 3.0)]), orange_d)
    draw_colored_polygon(PackedVector2Array([c + Vector2(15.0, 2.0), c + Vector2(8.0, 5.0), c + Vector2(8.0, 11.0), c + Vector2(15.0, 3.0)]), orange_d)
    # Hocico y mejillas
    draw_colored_polygon(PackedVector2Array([c + Vector2(-10.0, 5.0), c + Vector2(10.0, 5.0), c + Vector2(0.0, 16.0)]), cream)
    # Ojos y nariz
    draw_circle(c + Vector2(-7.0, -3.0), 2.2, C_OUTLINE)
    draw_circle(c + Vector2(7.0, -3.0), 2.2, C_OUTLINE)
    draw_circle(c + Vector2(-6.2, -3.8), 0.7, C_GOLD_XL)
    draw_circle(c + Vector2(7.8, -3.8), 0.7, C_GOLD_XL)
    draw_circle(c + Vector2(0.0, 10.5), 2.7, C_OUTLINE)


# ---------- panel del minimapa (Valdoria nueva) ----------

func _mm_hex(hex: String, fallback: Color) -> Color:
    var t := hex.strip_edges()
    if t.begins_with("#"):
        t = t.substr(1)
    if t.length() == 6:
        return Color(t)
    return fallback


func _mm_s(p: Vector2) -> Vector2:
    var mr: Rect2 = data.get("mm_rect", Rect2())
    var b: Rect2 = data.get("mm_bounds", Rect2())
    if b.size.x <= 0.0 or b.size.y <= 0.0:
        return mr.position
    var u := clampf((p.x - b.position.x) / b.size.x, 0.0, 1.0)
    var v := clampf((p.y - b.position.y) / b.size.y, 0.0, 1.0)
    return mr.position + Vector2(u * mr.size.x, v * mr.size.y)


func _mm_rs(r: Rect2) -> Rect2:
    var a := _mm_s(r.position)
    var b := _mm_s(r.end)
    return Rect2(a, b - a)


func _mm_wr(v) -> Rect2:
    if not (v is Array) or v.size() < 4:
        return Rect2()
    return Rect2(float(v[0]), float(v[1]), float(v[2]) - float(v[0]), float(v[3]) - float(v[1]))


func _mm_diamond(c: Vector2, rad: float, col: Color) -> void:
    var d := rad + 2.0
    draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -d), c + Vector2(d, 0.0), c + Vector2(0.0, d), c + Vector2(-d, 0.0)]), C_OUTLINE)
    var r := rad
    draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -r), c + Vector2(r, 0.0), c + Vector2(0.0, r), c + Vector2(-r, 0.0)]), col)
    var q := rad * 0.42
    draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -q), c + Vector2(q, 0.0), c + Vector2(0.0, q), c + Vector2(-q, 0.0)]), Color(C_OUTLINE.r, C_OUTLINE.g, C_OUTLINE.b, 0.45))


func _mm_dot(c: Vector2, rad: float, col: Color) -> void:
    draw_circle(c, rad + 1.8, C_OUTLINE)
    draw_circle(c, rad, col)
    draw_circle(c + Vector2(-rad * 0.3, -rad * 0.3), maxf(0.8, rad * 0.28), Color(1.0, 1.0, 1.0, 0.55))


func draw_minimap_panel() -> void:
    var panel: Rect2 = data.get("mm_panel", Rect2())
    var mr: Rect2 = data.get("mm_rect", Rect2())
    draw_style_box(host.sb_frame, panel)
    _text_left(Texts.t("minimap.title"), panel.position.x + 18.0, panel.position.y + 8.0, 13, C_GOLD_L, 3)
    _text_right(Texts.t("minimap.hint"), panel.end.x - 18.0, panel.position.y + 10.0, 10, C_MUTED, 2)
    var district := str(data.get("mm_district", ""))
    if not district.is_empty():
        _text_right(district, panel.end.x - 18.0, panel.position.y + 10.0, 10, C_GOLD_XL, 2)
    draw_rect(mr.grow(2.0), C_OUTLINE)
    draw_rect(mr, Color("18241f"))
    # Contenido del mapa (mismo dibujo que minimap_static.gd a escala 1x).
    var city: Dictionary = data.get("mm_city", {})
    for d in city.get("districts", []):
        if not (d is Dictionary):
            continue
        var col := _mm_hex(str(d.get("color", "#8a7d64")), Color("8a7d64"))
        col.a = 0.42
        for r in d.get("rects", []):
            var rr := _mm_wr(r)
            if rr.size.x > 0.0 and rr.size.y > 0.0:
                draw_rect(_mm_rs(rr), col)
    var pres := Rect2(-14.0, -25.0, 28.0, 39.0)
    draw_rect(_mm_rs(pres), Color(0.86, 0.78, 0.62, 0.35))
    for st in city.get("streets", []):
        if st is Dictionary:
            var sr := Rect2(float(st.get("x0", 0.0)), float(st.get("z0", 0.0)), float(st.get("x1", 0.0)) - float(st.get("x0", 0.0)), float(st.get("z1", 0.0)) - float(st.get("z0", 0.0)))
            if sr.size.x > 0.0 and sr.size.y > 0.0:
                draw_rect(_mm_rs(sr), Color("6a604f"))
    for pz in city.get("plazas", []):
        if pz is Dictionary:
            var pr2 := Rect2(float(pz.get("x0", 0.0)), float(pz.get("z0", 0.0)), float(pz.get("x1", 0.0)) - float(pz.get("x0", 0.0)), float(pz.get("z1", 0.0)) - float(pz.get("z0", 0.0)))
            if pr2.size.x > 0.0 and pr2.size.y > 0.0:
                draw_rect(_mm_rs(pr2), Color("c9b27a"))
    var canal = city.get("canal", {})
    if canal is Dictionary and canal.has("x0"):
        var cr := Rect2(float(canal["x0"]), float(canal["z0"]), float(canal["x1"]) - float(canal["x0"]), float(canal["z1"]) - float(canal["z0"]))
        draw_rect(_mm_rs(cr), Color("2b5f80"))
    for br in city.get("bridges", []):
        if br is Dictionary:
            var bh := float(br.get("width", 4.0)) * 0.5
            var brr := Rect2(float(br.get("x", 0.0)) - bh, float(br.get("z0", 0.0)), bh * 2.0, float(br.get("z1", 0.0)) - float(br.get("z0", 0.0)))
            draw_rect(_mm_rs(brr), Color("b98b4e"))
    for gt in city.get("gates", []):
        if gt is Dictionary:
            _mm_diamond(_mm_s(Vector2(float(gt.get("x", 0.0)), float(gt.get("z", 0.0)))), 2.8, C_GOLD_L)
    for v in city.get("visitable", []):
        if v is Dictionary:
            var pos = v.get("pos", [])
            if pos is Array and pos.size() >= 2:
                var col2: Color = C_GOLD_L if str(v.get("kind", "")) == "servicio" else C_CREAM
                _mm_dot(_mm_s(Vector2(float(pos[0]), float(pos[1]))), 2.1, col2)
    _text_left(Texts.t("minimap.north"), mr.position.x + 5.0, mr.position.y + 3.0, 10, C_GOLD_XL, 2)
    # Leyenda
    var ly := panel.position.y + 218.0
    var lx := panel.position.x + 18.0
    _mm_dot(Vector2(lx + 4.0, ly + 6.0), 2.8, C_GOLD_L)
    lx += 13.0
    lx += _text_left("Servicio", lx, ly, 10, C_MUTED, 0) + 9.0
    _mm_dot(Vector2(lx + 4.0, ly + 6.0), 2.8, C_CREAM)
    lx += 13.0
    lx += _text_left("Vecino", lx, ly, 10, C_MUTED, 0) + 9.0
    draw_colored_polygon(PackedVector2Array([Vector2(lx + 5.0, ly + 1.0), Vector2(lx + 9.0, ly + 10.0), Vector2(lx + 1.0, ly + 10.0)]), C_TEAL)
    lx += 13.0
    _text_left(Texts.t("minimap.legend_you"), lx, ly, 10, C_MUTED, 0)
