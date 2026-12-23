extends Control
# Pantallas de la Fase B (AETHERION): arranque, menú, servidor, inicio de sesión,
# registro, recuperación, clave de recuperación, opciones, créditos, ayuda y errores.
# Todos los textos salen de es.json (texts.gd). Las opciones locales viven en
# client_options.gd; las cuentas y contraseñas las valida el anfitrión (Fase A).

const Texts = preload("res://texts.gd")
const ClientOptions = preload("res://client_options.gd")
const AuthStore = preload("res://auth_store.gd")
const CharacterLooks = preload("res://character_looks.gd")
const CharTex = preload("res://char_tex.gd")

const TEX_FRAME = preload("res://assets/ui/frame.png")
const TEX_RIBBON = preload("res://assets/ui/ribbon.png")

const C_CREAM := Color("f2e6c8")
const C_MUTED := Color("b8ae94")
const C_GOLD := Color("ca9c52")
const C_GOLD_L := Color("f4d696")
const C_GOLD_XL := Color("fff2ce")
const C_TEAL := Color("9ce8ec")
const C_WARN := Color("ffb35c")
const C_RED := Color("ff8a72")
const C_GREEN := Color("8fe08a")
const C_AMBER := Color("ffcf6a")
const C_OUTLINE := Color("0a0d14")
const C_PANEL_BG := Color(0.07, 0.10, 0.15, 0.95)
const C_PANEL_HOVER := Color(0.13, 0.19, 0.28, 0.96)

const W := 1280.0
const H := 720.0
const BOOT_TIME := 2.0
const TRANS_OUT := 0.22
const TRANS_IN := 0.28
const BUSY_TIMEOUT := 30.0
const PROBE_TIMEOUT := 3.0
const CHAR_SEL_ROWS := ["body", "hair", "beard"]
const INTRO_SLIDE_COUNT := 6
const INTRO_BOND_COLORS := [Color("f4d696"), Color("8fe08a"), Color("ff8a5c"), Color("7cc4ff"), Color("c9a2ff"), Color("9ce8ec"), Color("8a7a9c")]
# Fase D (pixelfx): círculos rúnicos teñidos con la paleta de cada Primordial, en el orden de los Vínculos.
const INTRO_FX_IDS := ["rune_solkar", "rune_sylvara", "rune_ignath", "rune_thalassa", "rune_chronar", "rune_aeralis", "rune_umbros"]
const INTRO_FX_Y := 532.0
const INTRO_FX_STEP := 80.0

var game = null
var font: Font
var sb_frame: StyleBoxTexture
var sb_ribbon: StyleBoxTexture
var sb_input: StyleBoxFlat
var sb_input_focus: StyleBoxFlat
var vignette: GradientTexture2D

var screen := "boot"
var pending_screen := ""
var trans_mode := ""
var trans_t := 0.0
var fade_alpha := 0.0
var boot_t := 0.0

var busy := false
var busy_t := 0.0
var busy_text_key := "login.busy"
var inline_error: Dictionary = {}
var lock_remaining := 0.0
var field_errors: Dictionary = {}
var terms_error_shown := false

var server_host := "127.0.0.1"
var server_port := 7777
var probe_state := "idle"
var probe_peer: ENetMultiplayerPeer = null
var probe_t := 0.0
var server_field_error := ""

var remember_account := false
var terms_accepted := false
var show_pass: Dictionary = {}
var fields: Dictionary = {}
var active_fields: Array = []
var setting_fields := false
var hover_pos := Vector2(-1, -1)
var drag_slider := ""
var hover_option := ""

var last_submit: Dictionary = {}
var last_action := ""
var next_login_user := ""
var next_login_notice := ""

var error_code := ""
var error_data: Dictionary = {}
var error_actions: Array = []
var modal_takeover := false
var help_open := false

var key_user := ""
var key_value := ""
var key_flow := "register"
var key_saved_check := false
var key_feedback := ""
var key_feedback_kind := "info"
var last_saved_path := ""
var file_dialog: FileDialog

# Fase C: selección y creación de personaje.
var characters: Array = []
var characters_max := 3
var char_app: Dictionary = {}
var char_dir := 0
var char_tab := "appearance"
var char_notice := ""
var char_delete_index := -1
var char_pending_delete := 0
var intro_slide := 0
var intro_mode := "options"
var intro_char_id := 0
var intro_fx: Array = []
var modal_delete := false
var sheet_cache := {}


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_STOP
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    size = Vector2(W, H)
    font = ThemeDB.fallback_font
    sb_frame = make_box(TEX_FRAME, 24, 24, 24, 24)
    sb_ribbon = make_box(TEX_RIBBON, 14, 10, 14, 10)
    sb_input = make_input_box(false)
    sb_input_focus = make_input_box(true)
    vignette = make_vignette()
    build_fields()
    build_file_dialog()
    apply_screen("boot")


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


func make_input_box(focused: bool) -> StyleBoxFlat:
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color(0.04, 0.06, 0.10, 0.94) if not focused else Color(0.07, 0.10, 0.16, 0.98)
    sb.border_color = C_GOLD if not focused else C_GOLD_L
    sb.border_width_left = 1 if not focused else 2
    sb.border_width_right = 1 if not focused else 2
    sb.border_width_top = 1 if not focused else 2
    sb.border_width_bottom = 1 if not focused else 2
    sb.corner_radius_top_left = 2
    sb.corner_radius_top_right = 2
    sb.corner_radius_bottom_left = 2
    sb.corner_radius_bottom_right = 2
    sb.content_margin_left = 10.0
    sb.content_margin_right = 10.0
    sb.content_margin_top = 6.0
    sb.content_margin_bottom = 6.0
    return sb


func make_vignette() -> GradientTexture2D:
    var grad := Gradient.new()
    grad.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
    grad.colors = PackedColorArray([
        Color(0.02, 0.03, 0.06, 0.0),
        Color(0.02, 0.03, 0.06, 0.0),
        Color(0.02, 0.03, 0.06, 0.72),
    ])
    var tex := GradientTexture2D.new()
    tex.gradient = grad
    tex.fill = GradientTexture2D.FILL_RADIAL
    tex.fill_from = Vector2(0.5, 0.5)
    tex.fill_to = Vector2(1.0, 0.5)
    tex.width = 256
    tex.height = 256
    return tex


# ---------- campos LineEdit ----------

func build_fields() -> void:
    _new_field("server_host", "placeholder.host", "server.address_hint", false, 128)
    _new_field("server_port", "placeholder.port", "server.port_hint", false, 5)
    _new_field("login_user", "placeholder.user", "login.user_hint", false, 24)
    _new_field("login_pass", "placeholder.password", "login.password_hint", true, 64)
    _new_field("register_user", "placeholder.user", "register.user_hint", false, 24)
    _new_field("register_pass", "placeholder.password", "register.password_hint", true, 64)
    _new_field("register_repeat", "placeholder.repeat", "register.repeat_hint", true, 64)
    _new_field("recover_user", "placeholder.user", "recover.user_hint", false, 24)
    _new_field("recover_key", "placeholder.key", "recover.key_hint", false, 24)
    _new_field("recover_new_pass", "placeholder.password_new", "recover.new_password_hint", true, 64)
    _new_field("recover_repeat", "placeholder.repeat", "recover.repeat_hint", true, 64)
    _new_field("char_name", "placeholder.char_name", "character_create.name_hint", false, 16)


func _new_field(id: String, placeholder_key: String, hint_key: String, secret_field: bool, max_len: int) -> void:
    var le := LineEdit.new()
    le.name = "Field_" + id
    le.placeholder_text = _t(placeholder_key)
    le.tooltip_text = _t(hint_key)
    le.secret = secret_field
    le.secret_character = "•"
    le.max_length = max_len
    le.visible = false
    le.add_theme_font_size_override("font_size", 14)
    le.add_theme_color_override("font_color", C_CREAM)
    le.add_theme_color_override("font_placeholder_color", Color(C_MUTED.r, C_MUTED.g, C_MUTED.b, 0.72))
    le.add_theme_color_override("font_uneditable_color", Color(C_MUTED.r, C_MUTED.g, C_MUTED.b, 0.75))
    le.add_theme_color_override("caret_color", C_GOLD_L)
    le.add_theme_color_override("selection_color", Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.35))
    le.add_theme_stylebox_override("normal", sb_input)
    le.add_theme_stylebox_override("focus", sb_input_focus)
    le.add_theme_stylebox_override("read_only", sb_input)
    le.text_changed.connect(_on_field_text_changed.bind(id))
    le.text_submitted.connect(_on_field_submitted.bind(id))
    add_child(le)
    fields[id] = le


func field(id: String) -> LineEdit:
    return fields.get(id, null)


func set_field(id: String, value: String) -> void:
    if not fields.has(id):
        return
    setting_fields = true
    (fields[id] as LineEdit).text = value
    setting_fields = false
    _on_field_text_changed(value, id)


func field_text(id: String) -> String:
    if not fields.has(id):
        return ""
    return (fields[id] as LineEdit).text


func build_file_dialog() -> void:
    file_dialog = FileDialog.new()
    file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
    file_dialog.access = FileDialog.ACCESS_FILESYSTEM
    file_dialog.title = _t("recovery_key.save_dialog_title")
    file_dialog.filters = PackedStringArray(["*.txt ; Archivo de texto"])
    file_dialog.file_selected.connect(_on_save_dialog_selected)
    add_child(file_dialog)


func _t(key: String, vars: Dictionary = {}) -> String:
    return Texts.t(key, vars)


# ---------- transiciones y pantallas ----------

func open_screen(screen_name: String, immediate: bool = false) -> void:
    if immediate:
        trans_mode = ""
        pending_screen = ""
        fade_alpha = 0.0
        apply_screen(screen_name)
        return
    if screen_name == screen and trans_mode == "":
        apply_screen(screen_name)
        return
    pending_screen = screen_name
    trans_mode = "out"
    trans_t = 0.0
    if fade_alpha < 0.0:
        fade_alpha = 0.0


func apply_screen(screen_name: String) -> void:
    screen = screen_name
    help_open = false
    modal_takeover = false
    modal_delete = false
    drag_slider = ""
    hover_option = ""
    field_errors.clear()
    terms_error_shown = false
    server_field_error = ""
    inline_error = {}
    lock_remaining = 0.0
    stop_busy()
    if screen_name != "server":
        stop_probe()
        probe_state = "idle"
    if screen_name == "boot":
        boot_t = 0.0
        notice_clear()
    elif screen_name == "menu":
        set_fields_for([])
        notice_clear()
    elif screen_name == "pause":
        set_fields_for([])
        notice_clear()
    elif screen_name == "server":
        notice_clear()
        set_fields_for(["server_host", "server_port"])
        setting_fields = true
        field("server_host").text = server_host
        field("server_port").text = str(server_port)
        setting_fields = false
        probe_state = "idle"
        call_deferred("_focus_field", "server_host")
    elif screen_name == "login":
        set_fields_for(["login_user", "login_pass"])
        remember_account = bool(ClientOptions.get_value("remember_account"))
        show_pass.erase("login_pass")
        setting_fields = true
        if next_login_user != "":
            field("login_user").text = next_login_user
            field("login_pass").text = ""
            remember_account = bool(ClientOptions.get_value("remember_account"))
            notice_text = next_login_notice
        else:
            var lu := str(ClientOptions.get_value("last_user"))
            field("login_user").text = lu if remember_account else ""
            field("login_pass").text = ""
            notice_clear()
        next_login_user = ""
        next_login_notice = ""
        setting_fields = false
        call_deferred("_focus_login_start")
    elif screen_name == "register":
        notice_clear()
        set_fields_for(["register_user", "register_pass", "register_repeat"])
        show_pass.clear()
        terms_accepted = false
        setting_fields = true
        for fid in ["register_user", "register_pass", "register_repeat"]:
            field(fid).text = ""
        setting_fields = false
        call_deferred("_focus_field", "register_user")
    elif screen_name == "recover":
        notice_clear()
        set_fields_for(["recover_user", "recover_key", "recover_new_pass", "recover_repeat"])
        show_pass.clear()
        setting_fields = true
        for fid in ["recover_user", "recover_key", "recover_new_pass", "recover_repeat"]:
            field(fid).text = ""
        setting_fields = false
        call_deferred("_focus_field", "recover_user")
    elif screen_name == "recovery_key":
        set_fields_for([])
        key_feedback = ""
        key_feedback_kind = "info"
        key_saved_check = false
        last_saved_path = ""
        notice_clear()
    elif screen_name == "characters":
        notice_clear()
        set_fields_for([])
        characters = []
        modal_delete = false
        char_delete_index = -1
        start_busy("characters.loading")
        call_deferred("_request_characters")
    elif screen_name == "intro":
        notice_clear()
        set_fields_for([])
        intro_slide = 0
    elif screen_name == "character_create":
        notice_clear()
        set_fields_for(["char_name"])
        setting_fields = true
        field("char_name").text = ""
        setting_fields = false
        char_app = CharacterLooks.default_appearance()
        char_dir = 0
        char_tab = "appearance"
        char_notice = ""
        call_deferred("_focus_field", "char_name")
    elif screen_name == "options":
        set_fields_for([])
        ClientOptions.ensure_loaded()
        notice_clear()
    elif screen_name == "credits":
        set_fields_for([])
        notice_clear()
    elif screen_name == "error":
        set_fields_for([])
        notice_clear()
    layout_fields()
    queue_redraw()


func notice_clear() -> void:
    notice_text = ""
    notice_text_for_draw = ""


var notice_text := ""
var notice_text_for_draw := ""


func set_fields_for(ids: Array) -> void:
    active_fields = ids.duplicate()
    for id in fields.keys():
        var le: LineEdit = fields[id]
        if active_fields.has(id):
            continue
        le.visible = false
        le.release_focus()


func layout_fields() -> void:
    for id in fields.keys():
        var le: LineEdit = fields[id]
        if not active_fields.has(id):
            continue
        var r := field_geometry(id)
        le.position = r.position
        le.size = r.size
        le.visible = true
        le.editable = not busy
        le.focus_mode = Control.FOCUS_NONE if busy else Control.FOCUS_ALL


func field_geometry(id: String) -> Rect2:
    var r := panel_rect()
    var px := r.position.x + 28.0
    var cw := r.size.x - 56.0
    match screen:
        "server":
            if id == "server_host":
                return Rect2(px, r.position.y + 62.0, cw, 34.0)
            if id == "server_port":
                return Rect2(px, r.position.y + 148.0, 130.0, 34.0)
        "login":
            if id == "login_user":
                return Rect2(px, r.position.y + 60.0, cw, 34.0)
            if id == "login_pass":
                return Rect2(px, r.position.y + 144.0, cw - 76.0, 34.0)
        "register":
            if id == "register_user":
                return Rect2(px, r.position.y + 54.0, cw, 34.0)
            if id == "register_pass":
                return Rect2(px, r.position.y + 136.0, cw - 76.0, 34.0)
            if id == "register_repeat":
                return Rect2(px, r.position.y + 232.0, cw - 76.0, 34.0)
        "recover":
            if id == "recover_user":
                return Rect2(px, r.position.y + 52.0, cw, 34.0)
            if id == "recover_key":
                return Rect2(px, r.position.y + 132.0, cw, 34.0)
            if id == "recover_new_pass":
                return Rect2(px, r.position.y + 212.0, cw - 76.0, 34.0)
            if id == "recover_repeat":
                return Rect2(px, r.position.y + 306.0, cw - 76.0, 34.0)
        "character_create":
            if id == "char_name":
                return Rect2(px, r.position.y + 54.0, cw, 34.0)
    return Rect2(px, r.position.y, cw, 34.0)


func _focus_field(id: String) -> void:
    if not fields.has(id):
        return
    var le: LineEdit = fields[id]
    if le.visible and not busy:
        le.grab_focus()


func _focus_login_start() -> void:
    if screen != "login":
        return
    if field_text("login_user").strip_edges() != "":
        _focus_field("login_pass")
    else:
        _focus_field("login_user")


func set_fields_enabled(enabled: bool) -> void:
    for id in active_fields:
        if not fields.has(id):
            continue
        var le: LineEdit = fields[id]
        le.editable = enabled
        le.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
        if not enabled:
            le.release_focus()


# ---------- disposición general ----------

func panel_rect() -> Rect2:
    match screen:
        "menu":
            return Rect2(836, 160, 408, 440)
        "server":
            return Rect2(836, 88, 408, 560)
        "login":
            return Rect2(836, 116, 408, 532)
        "register":
            return Rect2(836, 44, 408, 604)
        "recover":
            return Rect2(836, 56, 408, 592)
        "recovery_key":
            return Rect2(800, 96, 472, 548)
        "options":
            return Rect2(812, 30, 444, 616)
        "credits":
            return Rect2(836, 190, 408, 360)
        "characters":
            return Rect2(836, 88, 408, 560)
        "character_create":
            return Rect2(700, 24, 560, 676)
        "pause":
            return Rect2((W - 440.0) * 0.5, (H - 300.0) * 0.5, 440.0, 300.0)
        "error":
            return Rect2(836, 150, 408, 420)
    return Rect2(836, 150, 408, 420)


func pause_button_rect(i: int) -> Rect2:
    var r := panel_rect()
    return Rect2(r.position.x + 64.0, r.position.y + 72.0 + float(i) * 54.0, r.size.x - 128.0, 44.0)


func options_row_rect(kind: String) -> Rect2:
    var r := panel_rect()
    var px := r.position.x + 26.0
    var cw := r.size.x - 52.0
    match kind:
        "sfx":
            return Rect2(px, r.position.y + 44.0, cw, 50.0)
        "music":
            return Rect2(px, r.position.y + 94.0, cw, 50.0)
        "ambience":
            return Rect2(px, r.position.y + 144.0, cw, 50.0)
        "fullscreen":
            return Rect2(px, r.position.y + 194.0, cw, 24.0)
        "resolution":
            return Rect2(px, r.position.y + 228.0, cw, 28.0)
        "quality":
            return Rect2(px, r.position.y + 266.0, cw, 28.0)
        "scale":
            return Rect2(px, r.position.y + 304.0, cw, 28.0)
    return Rect2()


func slider_track_rect(opt: String) -> Rect2:
    var row := options_row_rect(opt)
    return Rect2(row.position.x, row.position.y + 25.0, row.size.x, 14.0)


func options_selector_rects(row_kind: String) -> Dictionary:
    var row := options_row_rect(row_kind)
    return {
        "prev": Rect2(row.position.x + row.size.x - 148.0, row.position.y - 3.0, 30.0, 24.0),
        "next": Rect2(row.position.x + row.size.x - 34.0, row.position.y - 3.0, 30.0, 24.0),
        "value_right": row.position.x + row.size.x - 40.0,
    }


func help_panel_rect() -> Rect2:
    return Rect2(220, 76, 840, 568)


func help_close_rect() -> Rect2:
    var r := help_panel_rect()
    return Rect2(r.position.x + (r.size.x - 160.0) * 0.5, r.position.y + r.size.y - 58.0, 160.0, 36.0)


func modal_rect() -> Rect2:
    return Rect2(330, 210, 620, 300)


func error_button_rects(count: int) -> Array:
    var r := panel_rect()
    var out: Array = []
    var px := r.position.x + 54.0
    var w := r.size.x - 108.0
    var start_y := r.position.y + 196.0 if count > 1 else r.position.y + 224.0
    for i in count:
        out.append(Rect2(px, start_y + i * 52.0, w, 38.0))
    return out


func inline_box_top() -> float:
    var r := panel_rect()
    match screen:
        "login":
            return r.position.y + 326.0
        "register":
            return r.position.y + 380.0
        "recover":
            return r.position.y + 408.0
    return r.position.y + 360.0


func char_slot_rect(i: int) -> Rect2:
    var r := panel_rect()
    var px := r.position.x + 28.0
    var cw := r.size.x - 56.0
    return Rect2(px, r.position.y + 68.0 + float(i) * 76.0, cw, 68.0)


func char_select_rect(i: int) -> Rect2:
    var row := char_slot_rect(i)
    return Rect2(row.position.x, row.position.y, row.size.x - 78.0, row.size.y)


func char_delete_rect(i: int) -> Rect2:
    var row := char_slot_rect(i)
    return Rect2(row.position.x + row.size.x - 70.0, row.position.y + 19.0, 70.0, 30.0)


func char_create_rect() -> Rect2:
    var r := panel_rect()
    var px := r.position.x + 28.0
    var cw := r.size.x - 56.0
    return Rect2(px, r.position.y + 314.0, cw, 40.0)


func characters_back_rect() -> Rect2:
    var r := panel_rect()
    var px := r.position.x + 28.0
    var cw := r.size.x - 56.0
    return Rect2(px, r.position.y + 484.0, cw, 34.0)


func intro_skip_rect() -> Rect2:
    return Rect2(W - 268.0, 62.0, 220.0, 32.0)


func intro_prev_rect() -> Rect2:
    return Rect2(72.0, H - 86.0, 170.0, 40.0)


func intro_next_rect() -> Rect2:
    return Rect2(W - 72.0 - 190.0, H - 86.0, 190.0, 40.0)


func char_col_x() -> float:
    return panel_rect().position.x + 246.0


func char_col_w() -> float:
    return panel_rect().size.x - 246.0 - 28.0


func char_sel_rects(attr: String) -> Dictionary:
    var r := panel_rect()
    var idx := CHAR_SEL_ROWS.find(attr)
    var x := char_col_x()
    var w := char_col_w()
    var y := r.position.y + 142.0 + float(maxi(0, idx)) * 34.0
    return {
        "prev": Rect2(x + w - 108.0, y, 26.0, 24.0),
        "next": Rect2(x + w - 28.0, y, 26.0, 24.0),
        "value_right": x + w - 112.0,
        "y": y, "x": x, "w": w,
    }


func char_swatch_rects(kind: String, i: int) -> Rect2:
    var r := panel_rect()
    var x := char_col_x()
    var ct := r.position.y + 142.0
    match kind:
        "skin":
            return Rect2(x + float(i) * 23.5, ct + 120.0, 21.0, 18.0)
        "hair_color":
            return Rect2(x + float(i) * 17.4, ct + 164.0, 15.5, 15.0)
        "beard_color":
            return Rect2(x + float(i) * 17.4, ct + 236.0, 15.5, 15.0)
        "eyes":
            return Rect2(x + float(i) * 28.0, ct + 278.0, 24.0, 18.0)
    return Rect2(x, ct, 10.0, 10.0)


func char_tab_rects() -> Dictionary:
    var r := panel_rect()
    var px := r.position.x + 28.0
    var y := r.position.y + 106.0
    return {
        "appearance": Rect2(px, y, 106.0, 26.0),
        "outfits": Rect2(px + 112.0, y, 124.0, 26.0),
        "masks": Rect2(px + 242.0, y, 112.0, 26.0),
        "mounts": Rect2(px + 360.0, y, 124.0, 26.0),
    }


func char_preview_rect() -> Rect2:
    var r := panel_rect()
    return Rect2(r.position.x + 28.0, r.position.y + 142.0, 200.0, 232.0)


func char_rotate_rect() -> Rect2:
    var r := panel_rect()
    return Rect2(r.position.x + 28.0, r.position.y + 398.0, 96.0, 30.0)


func char_random_rect() -> Rect2:
    var r := panel_rect()
    return Rect2(r.position.x + 132.0, r.position.y + 398.0, 96.0, 30.0)


func char_beard_match_rect() -> Rect2:
    return Rect2(char_col_x(), panel_rect().position.y + 142.0 + 190.0, char_col_w(), 24.0)


func char_submit_rect() -> Rect2:
    var r := panel_rect()
    var px := r.position.x + 28.0
    return Rect2(px, r.position.y + 606.0, 200.0, 38.0)


func char_back_rect() -> Rect2:
    var r := panel_rect()
    var cw := r.size.x - 56.0
    return Rect2(r.position.x + 28.0 + cw - 190.0, r.position.y + 606.0, 190.0, 38.0)


func inline_action_label() -> String:
    var action := str(inline_error.get("action", ""))
    if action == "takeover":
        return _t("errors.action_takeover")
    if action == "menu":
        return _t("errors.action_menu")
    if action == "retry_submit":
        if lock_remaining > 0.0:
            return _t("errors.action_wait", {"seconds": int(ceil(lock_remaining))})
        return _t("errors.action_retry")
    return ""


func build_actions() -> Array:
    var act: Array = []
    if screen == "boot" or trans_mode != "":
        return act
    if screen == "intro":
        act.append({"id": "intro_skip", "rect": intro_skip_rect(), "label": _t("intro.skip"), "kind": "button", "size": 12})
        if intro_slide > 0:
            act.append({"id": "intro_prev", "rect": intro_prev_rect(), "label": _t("intro.prev"), "kind": "button", "size": 13})
        act.append({"id": "intro_next", "rect": intro_next_rect(), "label": _t("intro.begin") if intro_slide >= INTRO_SLIDE_COUNT - 1 else _t("intro.next"), "kind": "primary", "size": 14})
        return act
    if help_open:
        act.append({"id": "help_close", "rect": help_close_rect(), "label": _t("help.close"), "kind": "button", "size": 13})
        return act
    if modal_takeover:
        var m := modal_rect()
        act.append({"id": "modal_confirm", "rect": Rect2(m.position.x + 36.0, m.position.y + m.size.y - 68.0, 280.0, 38.0), "label": _t("modal.takeover_confirm"), "kind": "primary", "size": 13})
        act.append({"id": "modal_cancel", "rect": Rect2(m.position.x + m.size.x - 206.0, m.position.y + m.size.y - 68.0, 170.0, 38.0), "label": _t("modal.takeover_cancel"), "kind": "button", "size": 13})
        return act
    if modal_delete:
        var mdel := modal_rect()
        act.append({"id": "modal_delete_confirm", "rect": Rect2(mdel.position.x + 36.0, mdel.position.y + mdel.size.y - 68.0, 280.0, 38.0), "label": _t("modal.delete_confirm"), "kind": "primary", "size": 13})
        act.append({"id": "modal_delete_cancel", "rect": Rect2(mdel.position.x + mdel.size.x - 206.0, mdel.position.y + mdel.size.y - 68.0, 170.0, 38.0), "label": _t("modal.delete_cancel"), "kind": "button", "size": 13})
        return act
    var r := panel_rect()
    var px := r.position.x + 28.0
    var cw := r.size.x - 56.0
    match screen:
        "menu":
            var bw := 292.0
            var bx := r.position.x + (r.size.x - bw) * 0.5
            var by := r.position.y + 118.0
            act.append({"id": "menu_play", "rect": Rect2(bx, by, bw, 44.0), "label": _t("menu.play"), "kind": "primary", "size": 16})
            act.append({"id": "menu_options", "rect": Rect2(bx, by + 58.0, bw, 44.0), "label": _t("menu.options"), "kind": "button", "size": 15})
            act.append({"id": "menu_credits", "rect": Rect2(bx, by + 116.0, bw, 44.0), "label": _t("menu.credits"), "kind": "button", "size": 15})
            act.append({"id": "menu_quit", "rect": Rect2(bx, by + 174.0, bw, 44.0), "label": _t("menu.quit"), "kind": "button", "size": 15})
        "server":
            if busy:
                pass
            act.append({"id": "server_probe", "rect": Rect2(px, r.position.y + 208.0, 168.0, 36.0), "label": _t("server.probe"), "kind": "button", "size": 13})
            act.append({"id": "server_continue", "rect": Rect2(px + 184.0, r.position.y + 208.0, 168.0, 36.0), "label": _t("server.continue"), "kind": "primary", "size": 13})
            var recent: Array = ClientOptions.get_value("recent_servers")
            if recent is Array:
                var shown := 0
                for i in recent.size():
                    if shown >= 5:
                        break
                    var item = recent[i]
                    if not (item is Dictionary):
                        continue
                    var rect := Rect2(px, r.position.y + 284.0 + shown * 29.0, cw, 26.0)
                    act.append({"id": "server_recent_%d" % shown, "rect": rect, "label": _t("server.recent_item", {"host": str(item.get("host", "")), "port": int(item.get("port", 7777))}), "kind": "row", "size": 12})
                    shown += 1
            act.append({"id": "server_host_local", "rect": Rect2(px, r.position.y + 442.0, cw, 36.0), "label": _t("server.host_local"), "kind": "button", "size": 13})
            act.append({"id": "server_back", "rect": Rect2(px, r.position.y + 486.0, cw, 34.0), "label": _t("common.back"), "kind": "button", "size": 13})
        "login":
            if busy:
                act.append({"id": "auth_cancel", "rect": Rect2(px + (cw - 170.0) * 0.5, r.position.y + 304.0, 170.0, 36.0), "label": _t("login.cancel"), "kind": "button", "size": 13})
            else:
                act.append({"id": "login_toggle_pass", "rect": Rect2(px + cw - 72.0, r.position.y + 144.0, 72.0, 34.0), "label": _t("common.hide") if bool(show_pass.get("login_pass", false)) else _t("common.show"), "kind": "toggle", "size": 11})
                act.append({"id": "login_toggle_remember", "rect": Rect2(px, r.position.y + 196.0, cw, 24.0), "label": _t("login.remember"), "kind": "checkbox", "checked": remember_account, "size": 12})
                act.append({"id": "login_recover", "rect": Rect2(px, r.position.y + 246.0, 250.0, 22.0), "label": _t("login.forgot"), "kind": "link", "size": 12})
                act.append({"id": "login_back", "rect": Rect2(px + cw - 80.0, r.position.y + 246.0, 80.0, 22.0), "label": _t("common.back"), "kind": "link", "size": 12})
                act.append({"id": "login_submit", "rect": Rect2(px, r.position.y + 278.0, 168.0, 38.0), "label": _t("login.enter"), "kind": "primary", "size": 14})
                act.append({"id": "login_register", "rect": Rect2(px + 184.0, r.position.y + 278.0, 168.0, 38.0), "label": _t("login.create"), "kind": "button", "size": 13})
                _append_inline_action(act, r, px, cw)
        "register":
            if busy:
                act.append({"id": "auth_cancel", "rect": Rect2(px + (cw - 170.0) * 0.5, r.position.y + 364.0, 170.0, 36.0), "label": _t("login.cancel"), "kind": "button", "size": 13})
            else:
                act.append({"id": "register_toggle_pass", "rect": Rect2(px + cw - 72.0, r.position.y + 136.0, 72.0, 34.0), "label": _t("common.hide") if bool(show_pass.get("register_pass", false)) else _t("common.show"), "kind": "toggle", "size": 11})
                act.append({"id": "register_toggle_repeat", "rect": Rect2(px + cw - 72.0, r.position.y + 232.0, 72.0, 34.0), "label": _t("common.hide") if bool(show_pass.get("register_repeat", false)) else _t("common.show"), "kind": "toggle", "size": 11})
                act.append({"id": "register_toggle_terms", "rect": Rect2(px, r.position.y + 290.0, cw, 24.0), "label": _t("register.terms"), "kind": "checkbox", "checked": terms_accepted, "size": 12})
                act.append({"id": "register_submit", "rect": Rect2(px, r.position.y + 338.0, 168.0, 38.0), "label": _t("register.submit"), "kind": "primary", "size": 13})
                act.append({"id": "register_back", "rect": Rect2(px + 184.0, r.position.y + 338.0, 168.0, 38.0), "label": _t("common.back"), "kind": "button", "size": 13})
                _append_inline_action(act, r, px, cw)
        "recover":
            if busy:
                act.append({"id": "auth_cancel", "rect": Rect2(px + (cw - 170.0) * 0.5, r.position.y + 390.0, 170.0, 36.0), "label": _t("login.cancel"), "kind": "button", "size": 13})
            else:
                act.append({"id": "recover_toggle_new", "rect": Rect2(px + cw - 72.0, r.position.y + 212.0, 72.0, 34.0), "label": _t("common.hide") if bool(show_pass.get("recover_new_pass", false)) else _t("common.show"), "kind": "toggle", "size": 11})
                act.append({"id": "recover_toggle_repeat", "rect": Rect2(px + cw - 72.0, r.position.y + 306.0, 72.0, 34.0), "label": _t("common.hide") if bool(show_pass.get("recover_repeat", false)) else _t("common.show"), "kind": "toggle", "size": 11})
                act.append({"id": "recover_submit", "rect": Rect2(px, r.position.y + 364.0, 196.0, 38.0), "label": _t("recover.submit"), "kind": "primary", "size": 13})
                act.append({"id": "recover_back", "rect": Rect2(px + 204.0, r.position.y + 364.0, cw - 204.0, 38.0), "label": _t("common.back"), "kind": "button", "size": 13})
                _append_inline_action(act, r, px, cw)
        "recovery_key":
            var cw2 := r.size.x - 56.0
            act.append({"id": "key_copy", "rect": Rect2(px, r.position.y + 274.0, 168.0, 36.0), "label": _t("recovery_key.copy"), "kind": "button", "size": 13})
            act.append({"id": "key_save_txt", "rect": Rect2(px + cw2 - 184.0, r.position.y + 274.0, 184.0, 36.0), "label": _t("recovery_key.save_txt"), "kind": "button", "size": 13})
            act.append({"id": "key_saved_toggle", "rect": Rect2(px, r.position.y + 334.0, cw2, 24.0), "label": _t("recovery_key.saved_check"), "kind": "checkbox", "checked": key_saved_check, "size": 13})
            act.append({"id": "key_continue", "rect": Rect2(px + (cw2 - 200.0) * 0.5, r.position.y + 392.0, 200.0, 38.0), "label": _t("recovery_key.continue"), "kind": "primary", "size": 14, "disabled": not key_saved_check})
        "characters":
            for i in characters.size():
                if not (characters[i] is Dictionary):
                    continue
                act.append({"id": "char_play_%d" % i, "rect": char_select_rect(i), "label": str((characters[i] as Dictionary).get("name", "")), "kind": "char_row", "size": 14, "disabled": busy})
                act.append({"id": "char_delete_%d" % i, "rect": char_delete_rect(i), "label": _t("characters.delete"), "kind": "small", "size": 11, "disabled": busy})
            var full := characters.size() >= characters_max
            act.append({"id": "char_create", "rect": char_create_rect(), "label": _t("characters.limit") if full else _t("characters.create"), "kind": "primary", "size": 14, "disabled": full or busy})
            act.append({"id": "characters_back", "rect": characters_back_rect(), "label": _t("common.back"), "kind": "button", "size": 13, "disabled": busy})
        "character_create":
            for tab_id in ["outfits", "masks", "mounts"]:
                act.append({"id": "char_tab_%s" % str(tab_id), "rect": char_tab_rects()[str(tab_id)], "label": _t("clooks.tab.%s" % str(tab_id)), "kind": "tab_locked", "size": 11, "disabled": busy})
            for attr in CHAR_SEL_ROWS:
                var csels := char_sel_rects(str(attr))
                act.append({"id": "char_%s_prev" % str(attr), "rect": csels["prev"], "label": "<", "kind": "small", "size": 13, "disabled": busy})
                act.append({"id": "char_%s_next" % str(attr), "rect": csels["next"], "label": ">", "kind": "small", "size": 13, "disabled": busy})
            for i in CharacterLooks.SKINS.size():
                act.append({"id": "char_skin_%d" % i, "rect": char_swatch_rects("skin", i), "kind": "swatch", "swatch": "skin", "index": i, "size": 10, "disabled": busy})
            for i in CharacterLooks.HAIR_COLORS.size():
                act.append({"id": "char_hair_color_%d" % i, "rect": char_swatch_rects("hair_color", i), "kind": "swatch", "swatch": "hair_color", "index": i, "size": 10, "disabled": busy})
                act.append({"id": "char_beard_color_%d" % i, "rect": char_swatch_rects("beard_color", i), "kind": "swatch", "swatch": "beard_color", "index": i, "size": 10, "disabled": busy})
            act.append({"id": "char_beard_match", "rect": char_beard_match_rect(), "label": _t("clooks.match_beard"), "kind": "checkbox", "checked": int(char_app.get("beard_match", 1)) == 1, "size": 11, "disabled": busy})
            for i in CharacterLooks.EYES.size():
                act.append({"id": "char_eyes_%d" % i, "rect": char_swatch_rects("eyes", i), "kind": "swatch", "swatch": "eyes", "index": i, "size": 10, "disabled": busy})
            act.append({"id": "char_rotate", "rect": char_rotate_rect(), "label": _t("character_create.rotate"), "kind": "button", "size": 12, "disabled": busy})
            act.append({"id": "char_random", "rect": char_random_rect(), "label": _t("character_create.random"), "kind": "button", "size": 12, "disabled": busy})
            act.append({"id": "character_create_submit", "rect": char_submit_rect(), "label": _t("character_create.submit"), "kind": "primary", "size": 14, "disabled": busy})
            act.append({"id": "character_create_back", "rect": char_back_rect(), "label": _t("common.back"), "kind": "button", "size": 13, "disabled": busy})
        "pause":
            act.append({"id": "pause_resume", "rect": pause_button_rect(0), "label": _t("pause.resume"), "kind": "primary", "size": 16})
            act.append({"id": "pause_logout", "rect": pause_button_rect(1), "label": _t("pause.logout"), "kind": "button", "size": 14})
            act.append({"id": "pause_quit", "rect": pause_button_rect(2), "label": _t("pause.quit"), "kind": "button", "size": 14})
        "options":
            act.append({"id": "opt_sfx", "rect": slider_track_rect("sfx"), "kind": "slider", "opt": "sfx_volume", "size": 12})
            act.append({"id": "opt_music", "rect": slider_track_rect("music"), "kind": "slider", "opt": "music_volume", "size": 12})
            act.append({"id": "opt_ambience", "rect": slider_track_rect("ambience"), "kind": "slider", "opt": "ambience_volume", "size": 12})
            var fs_rect := options_row_rect("fullscreen")
            act.append({"id": "opt_fullscreen", "rect": fs_rect, "label": _t("options.fullscreen"), "kind": "checkbox", "checked": bool(ClientOptions.get_value("fullscreen")), "size": 13})
            for selector in ["resolution", "quality", "scale"]:
                var sels := options_selector_rects(selector)
                act.append({"id": "opt_%s_prev" % ("res" if selector == "resolution" else ("quality" if selector == "quality" else "scale")), "rect": sels["prev"], "label": "<", "kind": "small", "size": 13})
                act.append({"id": "opt_%s_next" % ("res" if selector == "resolution" else ("quality" if selector == "quality" else "scale")), "rect": sels["next"], "label": ">", "kind": "small", "size": 13})
            var intro_r := Rect2(px, r.position.y + 468.0, 200.0, 28.0)
            act.append({"id": "opt_intro", "rect": intro_r, "label": _t("options.intro"), "kind": "button", "size": 12})
            act.append({"id": "opt_reset", "rect": Rect2(px, r.position.y + r.size.y - 48.0, 160.0, 34.0), "label": _t("options.reset"), "kind": "button", "size": 12})
            act.append({"id": "opt_back", "rect": Rect2(px + cw2_opt(r), r.position.y + r.size.y - 48.0, 180.0, 34.0), "label": _t("options.back"), "kind": "primary", "size": 12})
        "credits":
            act.append({"id": "credits_back", "rect": Rect2(px + (cw - 180.0) * 0.5, r.position.y + r.size.y - 58.0, 180.0, 36.0), "label": _t("common.back"), "kind": "button", "size": 13})
        "error":
            var rects := error_button_rects(error_actions.size())
            for i in error_actions.size():
                var aid := str(error_actions[i])
                act.append({"id": "error_action_%d" % i, "rect": rects[i], "label": _error_action_label(aid), "kind": "primary" if i == 0 else "button", "size": 13, "aid": aid})
    act.append({"id": "help", "rect": Rect2(W - 68.0, H - 52.0, 34.0, 34.0), "label": "?", "kind": "icon", "size": 16})
    return act


func cw2_opt(r: Rect2) -> float:
    # ancho interior de opciones menos el botón Restablecer y el hueco
    return r.size.x - 52.0 - 160.0 - 12.0


func _append_inline_action(act: Array, r: Rect2, px: float, cw: float) -> void:
    var action := str(inline_error.get("action", ""))
    if inline_error.is_empty() or action == "":
        return
    var top := inline_box_top()
    var lines := wrap_text_local(str(inline_error.get("text", "")), cw - 20.0, 12)
    var box_h := maxf(34.0, lines.size() * 17.0 + 20.0)
    var disabled := action == "retry_submit" and lock_remaining > 0.0
    act.append({
        "id": "inline_action",
        "rect": Rect2(px, top + box_h + 8.0, minf(cw, 220.0), 32.0),
        "label": inline_action_label(),
        "kind": "button",
        "size": 12,
        "disabled": disabled,
    })


func wrap_text_local(s: String, width: float, size: int) -> Array:
    var out: Array = []
    if font == null:
        out.append(s)
        return out
    for para in s.split("\n", true):
        if para.strip_edges() == "":
            out.append("")
            continue
        var cur := ""
        for word in para.split(" ", false):
            var trial := word if cur == "" else cur + " " + word
            if cur != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
                out.append(cur)
                cur = word
            else:
                cur = trial
        if cur != "":
            out.append(cur)
    return out


func action_dict(id: String) -> Dictionary:
    for a in build_actions():
        if str(a.get("id", "")) == id:
            return a
    return {}


func action_rect(id: String) -> Rect2:
    var a := action_dict(id)
    if a.is_empty():
        return Rect2()
    return a.get("rect", Rect2())


func click_action(id: String) -> void:
    var a := action_dict(id)
    if a.is_empty() or bool(a.get("disabled", false)):
        return
    handle_action(id)


func action_at(pos: Vector2) -> Dictionary:
    for a in build_actions():
        if (a.get("rect", Rect2()) as Rect2).has_point(pos):
            return a
    return {}


func skip_boot() -> void:
    if screen != "boot":
        return
    apply_screen("menu")
    trans_mode = ""
    pending_screen = ""
    fade_alpha = 0.0
    queue_redraw()


func toggle_help(force = null) -> void:
    if screen == "boot" or trans_mode != "":
        return
    if force is bool:
        help_open = bool(force)
    else:
        help_open = not help_open
    if help_open:
        _sfx("loot_open", -8.0)
    else:
        _sfx("back", -6.0)
    queue_redraw()


# ---------- proceso ----------

func _process(delta: float) -> void:
    if not visible:
        _stop_intro_fx()
        return
    if screen == "intro" and trans_mode == "" and not help_open:
        _start_intro_fx()
    else:
        _stop_intro_fx()
    hover_pos = get_local_mouse_position()
    if screen == "boot":
        if trans_mode == "":
            boot_t += delta
            if boot_t >= BOOT_TIME:
                apply_screen("menu")
                trans_mode = "in"
                trans_t = 0.0
                fade_alpha = 1.0
        queue_redraw()
        return
    if trans_mode == "out":
        trans_t += delta
        fade_alpha = clampf(trans_t / TRANS_OUT, 0.0, 1.0)
        if trans_t >= TRANS_OUT:
            apply_screen(pending_screen)
            pending_screen = ""
            trans_mode = "in"
            trans_t = 0.0
            fade_alpha = 1.0
    elif trans_mode == "in":
        trans_t += delta
        fade_alpha = 1.0 - clampf(trans_t / TRANS_IN, 0.0, 1.0)
        if trans_t >= TRANS_IN:
            trans_mode = ""
            fade_alpha = 0.0
    if trans_mode == "":
        if busy:
            busy_t += delta
            if busy_t >= BUSY_TIMEOUT:
                if game != null:
                    game.ui_cancel_auth()
                stop_busy()
                show_error("timeout", {})
        if lock_remaining > 0.0:
            lock_remaining = maxf(0.0, lock_remaining - delta)
            if lock_remaining <= 0.0:
                inline_error = {}
        if probe_state == "probing":
            probe_tick(delta)
        if screen == "options":
            hover_option = ""
            for k in ["sfx", "music", "ambience", "fullscreen", "resolution", "quality", "scale"]:
                var rr: Rect2 = slider_track_rect(k) if (k == "sfx" or k == "music" or k == "ambience") else options_row_rect(k)
                if rr.has_point(hover_pos):
                    hover_option = k
        if drag_slider != "":
            if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
                finish_slider_drag()
            else:
                drag_update(drag_slider, hover_pos.x)
    queue_redraw()


# ---------- entrada ----------

func _input(event: InputEvent) -> void:
    if not visible:
        return
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and screen == "boot":
        skip_boot()
        get_viewport().set_input_as_handled()
        return
    if event is InputEventKey:
        if not event.pressed or event.echo:
            return
        if screen == "boot":
            skip_boot()
            get_viewport().set_input_as_handled()
            return
        if screen == "intro":
            if event.keycode == KEY_ESCAPE:
                intro_skip()
            elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_RIGHT]:
                intro_next()
            elif event.keycode == KEY_LEFT:
                intro_prev()
            else:
                return
            get_viewport().set_input_as_handled()
            return
        if event.keycode == KEY_F1:
            toggle_help()
            get_viewport().set_input_as_handled()
            return
        if help_open:
            if event.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
                toggle_help(false)
                get_viewport().set_input_as_handled()
            return
        if modal_takeover:
            if event.keycode == KEY_ESCAPE:
                cancel_takeover()
                get_viewport().set_input_as_handled()
            elif event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
                confirm_takeover()
                get_viewport().set_input_as_handled()
            return
        if modal_delete:
            if event.keycode == KEY_ESCAPE:
                cancel_delete()
                get_viewport().set_input_as_handled()
            elif event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
                confirm_delete()
                get_viewport().set_input_as_handled()
            return
        if trans_mode != "":
            return
        var focus := get_viewport().gui_get_focus_owner()
        var typing := focus is LineEdit
        if event.keycode == KEY_ESCAPE:
            if screen == "recovery_key":
                return
            go_back()
            get_viewport().set_input_as_handled()
            return
        if event.unicode == 63 and not typing:
            toggle_help()
            get_viewport().set_input_as_handled()
            return
        if event.keycode == KEY_SLASH and event.shift_pressed and not typing:
            toggle_help()
            get_viewport().set_input_as_handled()
            return
        if event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
            if typing:
                return
            if screen == "error" and not error_actions.is_empty():
                _press_error_action(str(error_actions[0]))
                get_viewport().set_input_as_handled()
            elif screen == "menu":
                click_action("menu_play")
                get_viewport().set_input_as_handled()
            elif screen == "server":
                click_action("server_probe")
                get_viewport().set_input_as_handled()
            elif screen == "recovery_key":
                click_action("key_continue")
                get_viewport().set_input_as_handled()
            elif screen == "options":
                click_action("opt_back")
                get_viewport().set_input_as_handled()
            elif screen == "credits":
                click_action("credits_back")
                get_viewport().set_input_as_handled()
            elif screen == "pause":
                click_action("pause_resume")
                get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
    if not visible:
        return
    if event is InputEventMouseMotion:
        hover_pos = event.position
        queue_redraw()
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if not event.pressed:
            if drag_slider != "":
                drag_update(drag_slider, event.position.x)
                finish_slider_drag()
            return
        hover_pos = event.position
        if screen == "boot":
            skip_boot()
            accept_event()
            return
        if trans_mode != "":
            return
        var a := action_at(event.position)
        if a.is_empty():
            return
        if bool(a.get("disabled", false)):
            _sfx("error", -8.0)
            return
        var id := str(a["id"])
        if str(a.get("kind", "")) == "slider":
            drag_slider = id
            drag_update(id, event.position.x)
        else:
            handle_action(id)
        accept_event()


func go_back() -> void:
    if screen == "boot" or trans_mode != "":
        return
    if screen == "recovery_key":
        return
    match screen:
        "intro":
            intro_skip()
        "server":
            _sfx("back", -3.0)
            open_screen("menu")
        "login":
            _sfx("back", -3.0)
            open_screen("server")
        "register", "recover":
            _sfx("back", -3.0)
            open_screen("login")
        "characters":
            _sfx("back", -3.0)
            if game != null:
                game.ui_cancel_auth()
            open_screen("server")
        "character_create":
            _sfx("back", -3.0)
            open_screen("characters")
        "pause":
            _sfx("back", -3.0)
            if game != null and game.has_method("close_pause_menu"):
                game.close_pause_menu()
        "options":
            options_back()
        "credits":
            _sfx("back", -3.0)
            open_screen("menu")
        "error":
            pass
        _:
            _sfx("back", -3.0)
            open_screen("menu")


func handle_action(id: String) -> void:
    if trans_mode != "":
        return
    match id:
        "help", "help_close":
            toggle_help()
        "menu_play":
            _sfx("click", -4.0)
            open_screen("server")
        "menu_options":
            _sfx("loot_open", -7.0)
            open_screen("options")
        "menu_credits":
            _sfx("loot_open", -7.0)
            open_screen("credits")
        "menu_quit":
            if game != null and game.has_method("ui_quit_game"):
                game.ui_quit_game()
            else:
                get_tree().quit()
        "pause_resume":
            _sfx("back", -3.0)
            if game != null and game.has_method("close_pause_menu"):
                game.close_pause_menu()
        "pause_logout":
            _sfx("confirm", -4.0)
            if game != null and game.has_method("ui_logout"):
                game.ui_logout()
        "pause_quit":
            if game != null and game.has_method("ui_quit_game"):
                game.ui_quit_game()
            else:
                get_tree().quit()
        "server_probe":
            start_probe()
        "server_continue":
            server_continue()
        "server_host_local":
            host_local()
        "server_back":
            _sfx("back", -3.0)
            open_screen("menu")
        "login_toggle_pass":
            toggle_pass("login_pass")
        "login_toggle_remember":
            remember_account = not remember_account
            ClientOptions.set_remember_account(remember_account, field_text("login_user") if remember_account else "")
            _sfx("click", -8.0)
        "login_recover":
            _sfx("click", -4.0)
            open_screen("recover")
        "login_back":
            _sfx("back", -3.0)
            open_screen("server")
        "login_submit":
            submit_login()
        "login_register":
            _sfx("click", -4.0)
            open_screen("register")
        "auth_cancel":
            cancel_busy()
        "inline_action":
            inline_action_pressed()
        "register_toggle_pass":
            toggle_pass("register_pass")
        "register_toggle_repeat":
            toggle_pass("register_repeat")
        "register_toggle_terms":
            terms_accepted = not terms_accepted
            if terms_accepted:
                terms_error_shown = false
            _sfx("click", -8.0)
        "register_submit":
            submit_register()
        "register_back":
            _sfx("back", -3.0)
            open_screen("login")
        "recover_toggle_new":
            toggle_pass("recover_new_pass")
        "recover_toggle_repeat":
            toggle_pass("recover_repeat")
        "recover_submit":
            submit_recover()
        "recover_back":
            _sfx("back", -3.0)
            open_screen("login")
        "key_copy":
            copy_key()
        "key_save_txt":
            request_save_txt()
        "key_saved_toggle":
            key_saved_check = not key_saved_check
            if key_saved_check and key_feedback == _t("recovery_key.locked_hint"):
                key_feedback = ""
            _sfx("click", -8.0)
        "key_continue":
            key_continue()
        "char_create":
            if characters.size() < characters_max:
                _sfx("click", -4.0)
                open_screen("character_create")
        "characters_back":
            _sfx("back", -3.0)
            if game != null:
                game.ui_cancel_auth()
            open_screen("server")
        "char_rotate":
            rotate_char_preview(1)
        "char_random":
            randomize_character()
        "char_beard_match":
            toggle_beard_match()
        "character_create_submit":
            submit_character()
        "character_create_back":
            _sfx("back", -3.0)
            open_screen("characters")
        "modal_delete_confirm":
            confirm_delete()
        "modal_delete_cancel":
            cancel_delete()
        "opt_sfx":
            pass
        "opt_music":
            pass
        "opt_ambience":
            pass
        "opt_fullscreen":
            set_option("fullscreen", not bool(ClientOptions.get_value("fullscreen")))
        "opt_res_prev":
            cycle_option("resolution", -1)
        "opt_res_next":
            cycle_option("resolution", 1)
        "opt_quality_prev":
            cycle_option("hd2d_quality", -1)
        "opt_quality_next":
            cycle_option("hd2d_quality", 1)
        "opt_scale_prev":
            cycle_option("ui_scale", -1)
        "opt_scale_next":
            cycle_option("ui_scale", 1)
        "opt_intro":
            open_intro("options")
        "intro_next":
            intro_next()
        "intro_prev":
            intro_prev()
        "intro_skip":
            intro_skip()
        "opt_reset":
            reset_options()
        "opt_back":
            options_back()
        "credits_back":
            _sfx("back", -3.0)
            open_screen("menu")
        "modal_confirm":
            confirm_takeover()
        "modal_cancel":
            cancel_takeover()
    if id.begins_with("char_play_"):
        play_character(int(id.substr("char_play_".length())))
    elif id.begins_with("char_delete_"):
        ask_delete_character(int(id.substr("char_delete_".length())))
    elif id.begins_with("char_tab_"):
        # Pestañas Conjuntos, Máscaras y Monturas: visibles pero bloqueadas.
        char_notice = _t("clooks.locked")
        _sfx("click", -6.0)
    elif id.begins_with("char_skin_"):
        pick_char_swatch("skin", int(id.substr("char_skin_".length())))
    elif id.begins_with("char_hair_color_"):
        pick_char_swatch("hair_color", int(id.substr("char_hair_color_".length())))
    elif id.begins_with("char_beard_color_"):
        pick_char_swatch("beard_color", int(id.substr("char_beard_color_".length())))
    elif id.begins_with("char_eyes_"):
        pick_char_swatch("eyes", int(id.substr("char_eyes_".length())))
    elif id.begins_with("char_") and (id.ends_with("_prev") or id.ends_with("_next")):
        var cbody := id.substr(5)
        var cstep := -1 if cbody.ends_with("_prev") else 1
        cycle_char_value(cbody.substr(0, cbody.length() - 5), cstep)
    elif id.begins_with("server_recent_"):
        var idx := int(id.substr("server_recent_".length()))
        var recent: Array = ClientOptions.get_value("recent_servers")
        if idx >= 0 and idx < recent.size() and recent[idx] is Dictionary:
            server_host = str(recent[idx].get("host", "127.0.0.1"))
            server_port = int(recent[idx].get("port", 7777))
            setting_fields = true
            field("server_host").text = server_host
            field("server_port").text = str(server_port)
            setting_fields = false
            probe_state = "idle"
            server_field_error = ""
            _sfx("click", -6.0)
    elif id.begins_with("error_action_"):
        var i := int(id.substr("error_action_".length()))
        if i >= 0 and i < error_actions.size():
            _press_error_action(str(error_actions[i]))
    queue_redraw()


func toggle_pass(field_id: String) -> void:
    var le := field(field_id)
    if le == null:
        return
    var now_shown := not bool(show_pass.get(field_id, false))
    show_pass[field_id] = now_shown
    le.secret = not now_shown
    _sfx("click", -8.0)


# ---------- campos ----------

func _on_field_text_changed(new_text: String, id: String) -> void:
    if setting_fields:
        return
    if id in ["server_host", "server_port"]:
        if probe_state != "idle":
            stop_probe()
            probe_state = "idle"
        server_field_error = ""
    elif id in ["login_user", "login_pass"]:
        var c := str(inline_error.get("code", ""))
        if c in ["bad_credentials", "session_open", "banned", "form", "cancelled"]:
            inline_error = {}
        if id == "login_user" and notice_text != "":
            notice_clear()
    elif id.begins_with("register_"):
        var c2 := str(inline_error.get("code", ""))
        if c2 in ["username_taken", "terms_required", "invalid_username", "weak_password"]:
            inline_error = {}
        update_live_errors()
    elif id.begins_with("recover_"):
        var c3 := str(inline_error.get("code", ""))
        if c3 in ["bad_recovery", "weak_password", "invalid_username"]:
            inline_error = {}
        update_live_errors()
    elif id == "char_name":
        if inline_error.get("code", "") == "connection_lost":
            inline_error = {}
        var nm := field_text("char_name")
        var nerr := AuthStore.character_name_error(nm) if nm != "" else ""
        if nerr == "":
            field_errors.erase("char_name")
        else:
            field_errors["char_name"] = nerr
    queue_redraw()


func _on_field_submitted(_text: String, id: String) -> void:
    if busy or trans_mode != "":
        return
    match id:
        "server_host":
            _focus_field("server_port")
        "server_port":
            start_probe()
        "login_user":
            _focus_field("login_pass")
        "login_pass":
            submit_login()
        "register_user":
            _focus_field("register_pass")
        "register_pass":
            _focus_field("register_repeat")
        "register_repeat":
            submit_register()
        "recover_user":
            _focus_field("recover_key")
        "recover_key":
            _focus_field("recover_new_pass")
        "recover_new_pass":
            _focus_field("recover_repeat")
        "recover_repeat":
            submit_recover()
        "char_name":
            submit_character()


func update_live_errors() -> void:
    field_errors = {}
    if screen == "register":
        var ru := field_text("register_user")
        var p := field_text("register_pass")
        var r := field_text("register_repeat")
        if ru.strip_edges() != "" and not AuthStore.valid_username(ru):
            field_errors["register_user"] = _t("register.user_error")
        if p != "" and not AuthStore.valid_password(p):
            field_errors["register_pass"] = _t("register.password_error")
        if r != "" and r != p:
            field_errors["register_repeat"] = _t("register.repeat_error")
    elif screen == "recover":
        var key := field_text("recover_key")
        var np := field_text("recover_new_pass")
        var rr := field_text("recover_repeat")
        if key.strip_edges() != "" and not AuthStore.valid_recovery_key_format(key):
            field_errors["recover_key"] = _t("recover.key_error")
        if np != "" and not AuthStore.valid_password(np):
            field_errors["recover_new_pass"] = _t("register.password_error")
        if rr != "" and rr != np:
            field_errors["recover_repeat"] = _t("register.repeat_error")


func password_strength(pw: String) -> int:
    if not AuthStore.valid_password(pw):
        return 0
    var has_upper := false
    var has_lower := false
    var has_symbol := false
    for ch in pw:
        if ch >= "A" and ch <= "Z":
            has_upper = true
        elif ch >= "a" and ch <= "z":
            has_lower = true
        elif not (ch >= "0" and ch <= "9"):
            has_symbol = true
    if pw.length() >= 12 or (has_upper and has_lower) or has_symbol:
        return 2
    return 1


func validate_register() -> Dictionary:
    var raw_u := field_text("register_user")
    var u := raw_u.strip_edges()
    var p := field_text("register_pass")
    var r := field_text("register_repeat")
    var errs := {}
    if u == "" or not AuthStore.valid_username(raw_u):
        errs["user"] = _t("register.user_error")
        field_errors["register_user"] = str(errs["user"])
    else:
        field_errors.erase("register_user")
    if p == "" or not AuthStore.valid_password(p):
        errs["pass"] = _t("register.password_error")
        field_errors["register_pass"] = str(errs["pass"])
    else:
        field_errors.erase("register_pass")
    if r == "" or r != p:
        errs["repeat"] = _t("register.repeat_error")
        field_errors["register_repeat"] = str(errs["repeat"])
    else:
        field_errors.erase("register_repeat")
    if not terms_accepted:
        errs["terms"] = _t("register.terms_error")
    var first_code := ""
    var first_text := ""
    for k in ["user", "pass", "repeat", "terms"]:
        if errs.has(k):
            first_text = str(errs[k])
            first_code = {"user": "invalid_username", "pass": "weak_password", "repeat": "bad_credentials", "terms": "terms_required"}[k]
            break
    return {"ok": errs.is_empty(), "errors": errs, "first_code": first_code, "first_text": first_text}


func validate_recover() -> Dictionary:
    var u := field_text("recover_user").strip_edges()
    var key := field_text("recover_key").strip_edges()
    var np := field_text("recover_new_pass")
    var rr := field_text("recover_repeat")
    var errs := {}
    if u == "" or not AuthStore.valid_username(u):
        errs["user"] = _t("register.user_error")
        field_errors["recover_user"] = str(errs["user"])
    else:
        field_errors.erase("recover_user")
    if key == "" or not AuthStore.valid_recovery_key_format(key):
        errs["key"] = _t("recover.key_error")
        field_errors["recover_key"] = str(errs["key"])
    else:
        field_errors.erase("recover_key")
    if np == "" or not AuthStore.valid_password(np):
        errs["pass"] = _t("register.password_error")
        field_errors["recover_new_pass"] = str(errs["pass"])
    else:
        field_errors.erase("recover_new_pass")
    if rr == "" or rr != np:
        errs["repeat"] = _t("register.repeat_error")
        field_errors["recover_repeat"] = str(errs["repeat"])
    else:
        field_errors.erase("recover_repeat")
    var first_code := ""
    var first_text := ""
    for k in ["user", "key", "pass", "repeat"]:
        if errs.has(k):
            first_text = str(errs[k])
            first_code = {"user": "invalid_username", "key": "bad_recovery", "pass": "weak_password", "repeat": "bad_credentials"}[k]
            break
    return {"ok": errs.is_empty(), "errors": errs, "first_code": first_code, "first_text": first_text}


# ---------- envío de formularios ----------

func server_values() -> Dictionary:
    var h := field_text("server_host").strip_edges()
    var ptxt := field_text("server_port").strip_edges()
    if h == "":
        return {"ok": false, "error": "server.invalid_address", "host": h, "port": 0}
    if not ptxt.is_valid_int():
        return {"ok": false, "error": "server.invalid_port", "host": h, "port": 0}
    var p := int(ptxt)
    if p < 1 or p > 65535:
        return {"ok": false, "error": "server.invalid_port", "host": h, "port": p}
    return {"ok": true, "error": "", "host": h, "port": p}


func server_continue() -> void:
    if busy or trans_mode != "":
        return
    var sv := server_values()
    if not bool(sv["ok"]):
        server_field_error = _t(str(sv["error"]))
        _sfx("error", -4.0)
        queue_redraw()
        return
    server_host = str(sv["host"])
    server_port = int(sv["port"])
    server_field_error = ""
    ClientOptions.remember_server(server_host, server_port)
    _sfx("click", -4.0)
    open_screen("login")


func host_local() -> void:
    if busy or trans_mode != "" or game == null:
        return
    var res: Dictionary = game.ui_host_local()
    if not bool(res.get("ok", false)):
        server_field_error = _t("server.host_error", {"port": int(res.get("port", 7777))})
        _sfx("error", -4.0)
        queue_redraw()
    else:
        _sfx("confirm", -4.0)


func start_probe() -> void:
    if busy or trans_mode != "":
        return
    var sv := server_values()
    if not bool(sv["ok"]):
        server_field_error = _t(str(sv["error"]))
        probe_state = "fail"
        _sfx("error", -4.0)
        queue_redraw()
        return
    stop_probe()
    server_field_error = ""
    server_host = str(sv["host"])
    server_port = int(sv["port"])
    probe_peer = ENetMultiplayerPeer.new()
    var err := probe_peer.create_client(server_host, server_port)
    if err != OK:
        probe_peer = null
        probe_state = "fail"
        _sfx("error", -4.0)
        queue_redraw()
        return
    probe_state = "probing"
    probe_t = 0.0
    _sfx("click", -4.0)
    queue_redraw()


func stop_probe() -> void:
    if probe_peer != null:
        probe_peer.close()
        probe_peer = null
    probe_t = 0.0


func probe_tick(delta: float) -> void:
    if probe_state != "probing":
        return
    probe_t += delta
    if probe_peer != null:
        if probe_peer.has_method("poll"):
            probe_peer.poll()
        var st := probe_peer.get_connection_status()
        if st == MultiplayerPeer.CONNECTION_CONNECTED:
            stop_probe()
            probe_state = "ok"
            ClientOptions.remember_server(server_host, server_port)
            _sfx("confirm", -5.0)
            return
        if st == MultiplayerPeer.CONNECTION_DISCONNECTED and probe_t > 0.25:
            stop_probe()
            probe_state = "fail"
            _sfx("error", -5.0)
            return
    if probe_t >= PROBE_TIMEOUT:
        stop_probe()
        probe_state = "fail"
        _sfx("error", -5.0)


func start_busy(text_key: String) -> void:
    busy = true
    busy_t = 0.0
    busy_text_key = text_key
    inline_error = {}
    lock_remaining = 0.0
    field_errors.clear()
    terms_error_shown = false
    set_fields_enabled(false)
    queue_redraw()


func stop_busy() -> void:
    if not busy:
        return
    busy = false
    busy_t = 0.0
    set_fields_enabled(true)
    queue_redraw()


func cancel_busy() -> void:
    if not busy:
        return
    if game != null:
        game.ui_cancel_auth()
    stop_busy()
    inline_error = {"code": "cancelled", "text": _t("login.cancelled"), "action": ""}
    last_submit = {}
    _sfx("back", -4.0)
    queue_redraw()


func submit_login() -> void:
    if busy or screen != "login":
        return
    var u := field_text("login_user").strip_edges()
    var p := field_text("login_pass")
    if u == "" or p == "":
        inline_error = {"code": "form", "text": _t("login.empty_user") if u == "" else _t("login.empty_password"), "action": ""}
        _sfx("error", -4.0)
        queue_redraw()
        return
    if server_host.strip_edges() == "" or server_port < 1 or server_port > 65535:
        show_error("server_not_found", {"host": server_host, "port": server_port})
        return
    ClientOptions.set_remember_account(remember_account, u if remember_account else "")
    ClientOptions.remember_server(server_host, server_port)
    last_action = "login"
    last_submit = {"action": "login", "host": server_host, "port": server_port, "user": u, "pass": p}
    start_busy("login.busy")
    _sfx("click", -4.0)
    if game != null:
        game.ui_submit_login(server_host, server_port, u, p)


func submit_register() -> void:
    if busy or screen != "register":
        return
    var v := validate_register()
    if not bool(v.get("ok", false)):
        terms_error_shown = (v.get("errors", {}) as Dictionary).has("terms")
        inline_error = {"code": str(v.get("first_code", "")), "text": str(v.get("first_text", "")), "action": ""}
        _sfx("error", -4.0)
        queue_redraw()
        return
    var u := field_text("register_user").strip_edges()
    var p := field_text("register_pass")
    if server_host.strip_edges() == "" or server_port < 1 or server_port > 65535:
        show_error("server_not_found", {"host": server_host, "port": server_port})
        return
    ClientOptions.remember_server(server_host, server_port)
    last_action = "register"
    last_submit = {"action": "register", "host": server_host, "port": server_port, "user": u, "pass": p}
    start_busy("register.busy")
    _sfx("click", -4.0)
    if game != null:
        game.ui_submit_register(server_host, server_port, u, p)


func submit_recover() -> void:
    if busy or screen != "recover":
        return
    var v := validate_recover()
    if not bool(v.get("ok", false)):
        inline_error = {"code": str(v.get("first_code", "")), "text": str(v.get("first_text", "")), "action": ""}
        _sfx("error", -4.0)
        queue_redraw()
        return
    var u := field_text("recover_user").strip_edges()
    var key := field_text("recover_key").strip_edges()
    var np := field_text("recover_new_pass")
    var rep := field_text("recover_repeat")
    if server_host.strip_edges() == "" or server_port < 1 or server_port > 65535:
        show_error("server_not_found", {"host": server_host, "port": server_port})
        return
    ClientOptions.remember_server(server_host, server_port)
    last_action = "recover"
    last_submit = {"action": "recover", "host": server_host, "port": server_port, "user": u, "key": key, "pass": np, "repeat": rep}
    start_busy("recover.busy")
    _sfx("click", -4.0)
    if game != null:
        game.ui_submit_recover(server_host, server_port, u, key, np)


func clear_password_fields() -> void:
    setting_fields = true
    for id in ["login_pass", "register_pass", "register_repeat", "recover_new_pass", "recover_repeat"]:
        if fields.has(id):
            (fields[id] as LineEdit).text = ""
            (fields[id] as LineEdit).secret = true
    setting_fields = false
    show_pass.clear()


# ---------- respuestas del anfitrión ----------

func enter_game() -> void:
    clear_password_fields()
    stop_busy()
    inline_error = {}
    field_errors.clear()
    last_submit = {}
    last_action = ""
    _sfx("confirm", -5.0)
    _stop_intro_fx()
    visible = false
    if game != null:
        game.ui_enter_game_after_login()
    queue_redraw()


# ---------- Fase D: introducción ----------

func open_intro(mode: String = "options", char_id: int = 0) -> void:
    intro_mode = mode
    intro_char_id = char_id
    intro_slide = 0
    _sfx("click", -5.0)
    open_screen("intro")


func intro_next() -> void:
    if screen != "intro" or trans_mode != "":
        return
    if intro_slide >= INTRO_SLIDE_COUNT - 1:
        intro_finish()
        return
    intro_slide += 1
    _sfx("click", -6.0)
    queue_redraw()


func intro_prev() -> void:
    if screen != "intro" or trans_mode != "" or intro_slide <= 0:
        return
    intro_slide -= 1
    _sfx("click", -6.0)
    queue_redraw()


func intro_skip() -> void:
    if screen != "intro" or trans_mode != "":
        return
    intro_finish()


func intro_finish() -> void:
    if intro_mode == "character":
        var cid := intro_char_id
        intro_char_id = 0
        if game != null and cid > 0:
            game.ui_char_intro_seen(cid)
        enter_game()
    else:
        _sfx("confirm", -4.0)
        open_screen("options")


# Posición en pantalla del círculo rúnico de cada Vínculo (bajo la fila de rombos).
func intro_fx_pos(i: int) -> Vector2:
    return Vector2(W * 0.5 + (float(i) - 3.0) * INTRO_FX_STEP, INTRO_FX_Y)


# Crea los siete círculos rúnicos en la capa de efectos de pantalla de FxManager.
func _start_intro_fx() -> void:
    if intro_fx.size() == INTRO_FX_IDS.size() and is_instance_valid(intro_fx[0]) and (intro_fx[0] as CanvasItem).visible:
        return
    _stop_intro_fx()
    var fm = get_node_or_null("/root/FxManager")
    if fm == null:
        return
    for i in INTRO_FX_IDS.size():
        var fx = fm.play_screen(str(INTRO_FX_IDS[i]), intro_fx_pos(i), {"loop": true})
        if fx != null:
            intro_fx.append(fx)


func _stop_intro_fx() -> void:
    if intro_fx.is_empty():
        return
    var fm = get_node_or_null("/root/FxManager")
    if fm != null:
        for h in intro_fx:
            if h != null:
                fm.stop(h)
    intro_fx.clear()


func _exit_tree() -> void:
    _stop_intro_fx()


func show_recovery_key(user: String, key: String, flow: String) -> void:
    key_user = user
    key_value = key
    key_flow = flow
    open_screen("recovery_key")


func on_login_ok(data: Dictionary) -> void:
    stop_busy()
    var rk := str(data.get("recovery_key", ""))
    var legacy := bool(data.get("legacy_upgrade", false))
    var flow := ""
    if last_action == "register":
        flow = "register"
    elif legacy and rk != "":
        flow = "legacy"
    if flow != "":
        clear_password_fields()
        last_submit = {}
        last_action = ""
        show_recovery_key(str(data.get("username", field_text("register_user"))), rk, flow)
    else:
        clear_password_fields()
        last_submit = {}
        last_action = ""
        if uses_character_select():
            open_characters()
        else:
            enter_game()


func on_recovered(data: Dictionary) -> void:
    stop_busy()
    clear_password_fields()
    last_submit = {}
    last_action = ""
    show_recovery_key(str(data.get("username", "")), str(data.get("recovery_key", "")), "recover")


func on_auth_denied(code: String, message: String, data: Dictionary) -> void:
    stop_busy()
    if code == "session_closed":
        return
    if screen == "error":
        return
    if code in ["version_mismatch", "server_full", "db_error", "timeout"]:
        show_error(code, data)
        _sfx("error", -4.0)
        return
    if code in ["locked", "ip_blocked"]:
        var secs := int(data.get("retry_after", 0))
        if secs <= 0:
            secs = 60
        lock_remaining = float(secs)
        inline_error = {
            "code": code,
            "text": _t("errors.locked" if code == "locked" else "errors.ip_blocked", {"seconds": secs}),
            "action": "retry_submit",
        }
    elif code == "banned":
        inline_error = {"code": "banned", "text": _t("errors.banned"), "action": "menu"}
    elif code == "session_open":
        inline_error = {"code": "session_open", "text": _t("errors.session_open"), "action": "takeover"}
    else:
        inline_error = {"code": code, "text": inline_text_for_code(code), "action": ""}
        if code == "username_taken" and screen == "register":
            field_errors["register_user"] = _t("register.taken_error")
        elif code == "weak_password":
            if screen == "register":
                field_errors["register_pass"] = _t("register.password_error")
            elif screen == "recover":
                field_errors["recover_new_pass"] = _t("register.password_error")
        elif code == "terms_required" and screen == "register":
            terms_error_shown = true
    _sfx("error", -4.0)
    queue_redraw()


func inline_text_for_code(code: String) -> String:
    match code:
        "bad_credentials":
            return _t("errors.bad_credentials")
        "bad_recovery":
            return _t("errors.bad_recovery")
        "weak_password":
            return _t("errors.weak_password")
        "invalid_username":
            return _t("errors.invalid_username")
        "username_taken":
            return _t("errors.username_taken")
        "terms_required":
            return _t("errors.terms_required")
    return _t("errors.unknown")


func on_connect_failed() -> void:
    stop_busy()
    if screen == "error":
        return
    var h := str(last_submit.get("host", server_host))
    var p := int(last_submit.get("port", server_port))
    show_error("server_not_found", {"host": h, "port": p})
    _sfx("error", -4.0)


func on_connection_lost(was_closed: bool) -> void:
    stop_busy()
    if screen == "error":
        return
    if not visible:
        visible = true
    show_error("session_closed" if was_closed else "connection_lost", {})
    _sfx("error", -4.0)


func show_error(code: String, data: Dictionary = {}) -> void:
    stop_busy()
    lock_remaining = 0.0
    inline_error = {}
    field_errors.clear()
    error_code = code
    error_data = data.duplicate(true)
    error_actions = actions_for_error(code)
    open_screen("error", true)


func actions_for_error(code: String) -> Array:
    match code:
        "server_not_found", "connection_failed", "timeout", "db_error":
            if not last_submit.is_empty():
                return ["retry_submit", "back_server"]
            return ["back_server"]
        "version_mismatch", "server_full", "connection_lost", "session_closed", "banned", "session_open":
            return ["menu"]
    return ["menu"]


func error_action_label(aid: String) -> String:
    match aid:
        "retry_submit":
            return _t("errors.action_retry")
        "back_server":
            return _t("errors.action_back_server")
        "takeover":
            return _t("errors.action_takeover")
    return _t("errors.action_menu")


func _error_action_label(aid: String) -> String:
    return error_action_label(aid)


func error_text(code: String, data: Dictionary) -> String:
    match code:
        "server_not_found", "connection_failed":
            return _t("errors.server_not_found", {"host": str(data.get("host", server_host)), "port": int(data.get("port", server_port))})
        "version_mismatch":
            var server_v := str(data.get("required_version", "?"))
            var client_v := "?"
            if game != null:
                client_v = game.game_version()
            else:
                client_v = str(ProjectSettings.get_setting("application/config/version", "0.7.0"))
            return _t("errors.version_mismatch", {"server": server_v, "client": client_v})
        "locked":
            return _t("errors.locked", {"seconds": int(data.get("retry_after", 0))})
        "ip_blocked":
            return _t("errors.ip_blocked", {"seconds": int(data.get("retry_after", 0))})
        "db_error":
            return _t("errors.db_error")
        "timeout":
            return _t("errors.timeout")
        "server_full":
            return _t("errors.server_full")
        "connection_lost":
            return _t("errors.connection_lost")
        "session_closed":
            return _t("errors.session_closed")
        "session_open":
            return _t("errors.session_open")
        "banned":
            return _t("errors.banned")
        "bad_credentials":
            return _t("errors.bad_credentials")
        "bad_recovery":
            return _t("errors.bad_recovery")
        "weak_password":
            return _t("errors.weak_password")
        "invalid_username":
            return _t("errors.invalid_username")
        "username_taken":
            return _t("errors.username_taken")
        "terms_required":
            return _t("errors.terms_required")
    return _t("errors.unknown")


func _press_error_action(aid: String) -> void:
    _sfx("click", -4.0)
    match aid:
        "retry_submit":
            retry_last_submit()
        "back_server":
            if not last_submit.is_empty():
                server_host = str(last_submit.get("host", server_host))
                server_port = int(last_submit.get("port", server_port))
            if game != null:
                game.ui_cancel_auth()
            open_screen("server")
        _:
            if game != null:
                game.ui_cancel_auth()
            last_submit = {}
            open_screen("menu")


func retry_last_submit() -> void:
    if last_submit.is_empty():
        open_screen("server")
        return
    var s := last_submit.duplicate(true)
    server_host = str(s.get("host", server_host))
    server_port = int(s.get("port", server_port))
    match str(s.get("action", "login")):
        "register":
            open_screen("register", true)
            set_field("register_user", str(s.get("user", "")))
            set_field("register_pass", str(s.get("pass", "")))
            set_field("register_repeat", str(s.get("pass", "")))
            terms_accepted = true
            update_live_errors()
            submit_register()
        "recover":
            open_screen("recover", true)
            set_field("recover_user", str(s.get("user", "")))
            set_field("recover_key", str(s.get("key", "")))
            set_field("recover_new_pass", str(s.get("pass", "")))
            set_field("recover_repeat", str(s.get("repeat", "")))
            update_live_errors()
            submit_recover()
        _:
            open_screen("login", true)
            set_field("login_user", str(s.get("user", "")))
            set_field("login_pass", str(s.get("pass", "")))
            submit_login()


func inline_action_pressed() -> void:
    var action := str(inline_error.get("action", ""))
    if action == "takeover":
        _sfx("click", -4.0)
        modal_takeover = true
    elif action == "menu":
        _sfx("back", -3.0)
        if game != null:
            game.ui_cancel_auth()
        last_submit = {}
        open_screen("menu")
    elif action == "retry_submit":
        if lock_remaining > 0.0:
            _sfx("error", -8.0)
            return
        inline_error = {}
        lock_remaining = 0.0
        if screen == "login":
            submit_login()
        elif screen == "register":
            submit_register()
        elif screen == "recover":
            submit_recover()


func cancel_takeover() -> void:
    modal_takeover = false
    _sfx("back", -5.0)
    queue_redraw()


func confirm_takeover() -> void:
    modal_takeover = false
    if game == null:
        return
    last_action = "takeover"
    start_busy("login.takeover_busy")
    _sfx("click", -4.0)
    game.ui_takeover()


# ---------- clave de recuperación ----------

func copy_key() -> void:
    if key_value == "":
        return
    DisplayServer.clipboard_set(key_value)
    key_feedback = _t("recovery_key.copied")
    key_feedback_kind = "info"
    _sfx("pickup", -3.0)
    queue_redraw()


func request_save_txt() -> void:
    if key_value == "":
        return
    if DisplayServer.get_name() == "headless":
        var fallback := "user://clave_recuperacion_%s.txt" % key_user
        save_recovery_txt(fallback)
        return
    file_dialog.title = _t("recovery_key.save_dialog_title")
    file_dialog.current_file = "clave_recuperacion_%s.txt" % key_user
    file_dialog.popup_centered(Vector2i(760, 520))


func _on_save_dialog_selected(path: String) -> void:
    save_recovery_txt(path)


func save_recovery_txt(path: String) -> bool:
    if path.strip_edges() == "" or key_value == "":
        key_feedback = _t("recovery_key.save_error")
        key_feedback_kind = "error"
        _sfx("error", -4.0)
        queue_redraw()
        return false
    var lines := [
        _t("recovery_key.file_header"),
        "",
        _t("recovery_key.file_user", {"user": key_user}),
        _t("recovery_key.file_key", {"key": key_value}),
        "",
        _t("recovery_key.file_note"),
    ]
    var f := FileAccess.open(path, FileAccess.WRITE)
    if f == null:
        key_feedback = _t("recovery_key.save_error")
        key_feedback_kind = "error"
        _sfx("error", -4.0)
        queue_redraw()
        return false
    f.store_string("\n".join(lines) + "\n")
    f.close()
    last_saved_path = path
    key_feedback = _t("recovery_key.saved_txt", {"path": path})
    key_feedback_kind = "info"
    _sfx("pickup", -3.0)
    queue_redraw()
    return true


func key_continue() -> void:
    if screen != "recovery_key" or busy or trans_mode != "":
        return
    if not key_saved_check:
        key_feedback = _t("recovery_key.locked_hint")
        key_feedback_kind = "error"
        _sfx("error", -4.0)
        queue_redraw()
        return
    _sfx("confirm", -3.0)
    if key_flow == "recover":
        next_login_user = key_user
        next_login_notice = _t("login.recovered_notice")
        key_value = ""
        key_saved_check = false
        open_screen("login")
    else:
        key_value = ""
        key_saved_check = false
        if uses_character_select():
            open_characters()
        else:
            enter_game()


# ---------- Fase C: personajes ----------

func uses_character_select() -> bool:
    return game != null and bool(game.auth_ui_flow)


func open_characters() -> void:
    open_screen("characters")


func _request_characters() -> void:
    if screen != "characters":
        return
    if game != null and game.has_method("ui_char_list"):
        game.ui_char_list()
    else:
        on_char_result(true, "list", "", {"characters": [], "max": 3})


func play_character(idx: int) -> void:
    if busy or idx < 0 or idx >= characters.size() or not (characters[idx] is Dictionary):
        return
    var cid := int((characters[idx] as Dictionary).get("id", 0))
    if cid <= 0:
        return
    last_action = "char_select"
    start_busy("characters.entering")
    _sfx("confirm", -5.0)
    if game != null:
        game.ui_char_select(cid)
    else:
        on_char_result(false, "connection_lost", "", {})


func ask_delete_character(idx: int) -> void:
    if busy or idx < 0 or idx >= characters.size() or not (characters[idx] is Dictionary):
        return
    char_delete_index = idx
    char_pending_delete = int((characters[idx] as Dictionary).get("id", 0))
    modal_delete = true
    _sfx("click", -5.0)
    queue_redraw()


func cancel_delete() -> void:
    modal_delete = false
    char_delete_index = -1
    char_pending_delete = 0
    _sfx("back", -5.0)
    queue_redraw()


func confirm_delete() -> void:
    modal_delete = false
    if busy or char_pending_delete <= 0:
        return
    start_busy("characters.deleting")
    _sfx("click", -4.0)
    if game != null:
        game.ui_char_delete(char_pending_delete)
    else:
        on_char_result(false, "connection_lost", "", {})


# Cambia Sexo, Peinado o Barba con las flechas < >.
func cycle_char_value(attr: String, step: int) -> void:
    if busy or char_app.is_empty():
        return
    var count := 1
    match attr:
        "body":
            count = CharacterLooks.BODY_COUNT
        "hair":
            count = CharacterLooks.HAIR_STYLES.size()
        "beard":
            count = CharacterLooks.BEARD_COUNT
        _:
            return
    char_app[attr] = posmod(int(char_app.get(attr, 0)) + step, count)
    char_notice = ""
    _sfx("click", -8.0)
    queue_redraw()


# Elige un tono o color de una paleta; los colores de fantasía están bloqueados.
func pick_char_swatch(kind: String, value: int) -> void:
    if busy or char_app.is_empty():
        return
    var locked := false
    if kind == "hair_color":
        locked = not CharacterLooks.is_default_unlocked("hair_color", value)
    elif kind == "beard_color":
        locked = not CharacterLooks.is_default_unlocked("hair_color", value)
    if locked:
        char_notice = _t("clooks.locked")
        _sfx("error", -8.0)
        queue_redraw()
        return
    char_app[kind] = value
    if kind == "beard_color":
        char_app["beard_match"] = 0
    char_notice = ""
    _sfx("click", -8.0)
    queue_redraw()


func toggle_beard_match() -> void:
    if busy or char_app.is_empty():
        return
    char_app["beard_match"] = 0 if int(char_app.get("beard_match", 1)) == 1 else 1
    char_notice = ""
    _sfx("click", -8.0)
    queue_redraw()


func rotate_char_preview(step: int = 1) -> void:
    if busy:
        return
    char_dir = posmod(char_dir + step, 8)
    _sfx("click", -8.0)
    queue_redraw()


# Aleatorio: elige un aspecto válido con objetos desbloqueados. seed_value >= 0 fija la semilla.
func randomize_character(seed_value: int = -1) -> void:
    if busy or char_app.is_empty():
        return
    var rng := RandomNumberGenerator.new()
    if seed_value >= 0:
        rng.seed = seed_value
    else:
        rng.randomize()
    char_app["body"] = rng.randi_range(0, CharacterLooks.BODY_COUNT - 1)
    char_app["skin"] = rng.randi_range(0, CharacterLooks.SKINS.size() - 1)
    char_app["hair"] = rng.randi_range(0, CharacterLooks.HAIR_STYLES.size() - 1)
    char_app["hair_color"] = rng.randi_range(0, CharacterLooks.NATURAL_HAIR_COLORS - 1)
    char_app["beard"] = rng.randi_range(0, CharacterLooks.BEARD_COUNT - 1)
    char_app["beard_match"] = rng.randi_range(0, 1)
    char_app["beard_color"] = rng.randi_range(0, CharacterLooks.NATURAL_HAIR_COLORS - 1)
    char_app["eyes"] = rng.randi_range(0, CharacterLooks.EYES.size() - 1)
    char_notice = ""
    _sfx("click", -8.0)
    queue_redraw()


func submit_character() -> void:
    if busy or screen != "character_create":
        return
    var raw := field_text("char_name")
    var err := AuthStore.character_name_error(raw)
    if err != "":
        field_errors["char_name"] = err
        _sfx("error", -4.0)
        queue_redraw()
        return
    field_errors.erase("char_name")
    last_action = "char_create"
    start_busy("character_create.busy")
    _sfx("click", -4.0)
    if game != null:
        game.ui_char_create(raw.strip_edges(), char_app.duplicate())
    else:
        on_char_result(false, "connection_lost", "", {})


func on_char_result(ok: bool, code: String, message: String, data: Dictionary) -> void:
    stop_busy()
    if ok and code == "selected":
        char_pending_delete = 0
        var csel = data.get("character", {})
        if csel is Dictionary:
            var cid := int((csel as Dictionary).get("id", 0))
            if int((csel as Dictionary).get("intro_seen", 1)) == 0 and cid > 0:
                # Fase D: primera vez con este personaje: introducción antes de entrar.
                for i in characters.size():
                    if characters[i] is Dictionary and int((characters[i] as Dictionary).get("id", 0)) == cid:
                        characters[i]["intro_seen"] = 1
                open_intro("character", cid)
                return
        enter_game()
        return
    if ok and code == "list":
        var lst = data.get("characters", [])
        characters = lst if lst is Array else []
        characters_max = maxi(1, int(data.get("max", 3)))
        queue_redraw()
        return
    if ok and code == "created":
        var new_id := int(data.get("created_id", 0))
        var new_name := ""
        var lstc = data.get("characters", [])
        if lstc is Array:
            for c in lstc:
                if c is Dictionary and int(c.get("id", 0)) == new_id:
                    new_name = str(c.get("name", ""))
        characters_max = maxi(1, int(data.get("max", characters_max)))
        last_action = ""
        apply_screen("characters")
        notice_text = _t("characters.created_notice", {"name": new_name}) if new_name != "" else _t("characters.created_notice_generic")
        _sfx("confirm", -4.0)
        queue_redraw()
        return
    if ok and code == "deleted":
        char_pending_delete = 0
        char_delete_index = -1
        var lstd = data.get("characters", [])
        characters = lstd if lstd is Array else []
        characters_max = maxi(1, int(data.get("max", characters_max)))
        notice_text = _t("characters.deleted_notice")
        _sfx("confirm", -4.0)
        queue_redraw()
        return
    last_action = ""
    if code == "connection_lost":
        if screen == "characters":
            notice_text = _t("errors.connection_lost")
        else:
            inline_error = {"code": "connection_lost", "text": _t("errors.connection_lost"), "action": ""}
        _sfx("error", -4.0)
        queue_redraw()
        return
    if code == "invalid_name":
        if screen == "character_create" and message != "":
            field_errors["char_name"] = message
        _sfx("error", -4.0)
        queue_redraw()
        return
    if code == "name_taken":
        if screen == "character_create":
            field_errors["char_name"] = _t("character_create.taken_error")
        _sfx("error", -4.0)
        queue_redraw()
        return
    if code == "character_limit":
        notice_text = _t("characters.limit_notice", {"max": characters_max})
        _sfx("error", -4.0)
        queue_redraw()
        return
    if code == "not_found":
        notice_text = _t("characters.not_found")
        _sfx("error", -4.0)
        queue_redraw()
        return
    if code == "locked_item":
        char_notice = message if message != "" else _t("clooks.locked")
        _sfx("error", -4.0)
        queue_redraw()
        return
    if code == "invalid_appearance":
        char_notice = _t("character_create.invalid")
        _sfx("error", -4.0)
        queue_redraw()
        return
    if code == "db_error":
        show_error("db_error", {})
        _sfx("error", -4.0)
        return
    inline_error = {"code": code, "text": _t("errors.unknown"), "action": ""}
    _sfx("error", -4.0)
    queue_redraw()


# ---------- opciones ----------

func set_option(key: String, value) -> void:
    match key:
        "sfx_volume", "music_volume", "ambience_volume":
            ClientOptions.set_value(key, clampi(int(value), 0, 100))
            if game != null:
                ClientOptions.apply_audio()
        "fullscreen":
            ClientOptions.set_value(key, bool(value))
            if game != null:
                ClientOptions.apply_display(get_window())
        "resolution":
            if not ClientOptions.RESOLUTIONS.has(str(value)):
                return
            ClientOptions.set_value(key, str(value))
            if game != null:
                ClientOptions.apply_display(get_window())
        "hd2d_quality":
            ClientOptions.set_value(key, clampi(int(value), 0, 2))
            if game != null:
                ClientOptions.apply_quality(game.rig)
        "ui_scale":
            var chosen := 1.0
            for s in ClientOptions.UI_SCALES:
                if absf(float(s) - float(value)) < 0.001:
                    chosen = float(s)
            ClientOptions.set_value(key, chosen)
            if game != null:
                ClientOptions.apply_display(get_window())
        _:
            return
    notice_text = _t("options.saved")
    queue_redraw()


func cycle_option(key: String, dir: int) -> void:
    _sfx("click", -6.0)
    match key:
        "resolution":
            var cur := str(ClientOptions.get_value("resolution"))
            var idx := ClientOptions.RESOLUTIONS.find(cur)
            if idx < 0:
                idx = 0
            idx = posmod(idx + dir, ClientOptions.RESOLUTIONS.size())
            set_option("resolution", ClientOptions.RESOLUTIONS[idx])
        "hd2d_quality":
            var q := int(ClientOptions.get_value("hd2d_quality"))
            set_option("hd2d_quality", posmod(q + dir, 3))
        "ui_scale":
            var cur_scale := float(ClientOptions.get_value("ui_scale"))
            var idx2 := 0
            for i in ClientOptions.UI_SCALES.size():
                if absf(float(ClientOptions.UI_SCALES[i]) - cur_scale) < 0.001:
                    idx2 = i
            idx2 = posmod(idx2 + dir, ClientOptions.UI_SCALES.size())
            set_option("ui_scale", float(ClientOptions.UI_SCALES[idx2]))


func drag_update(id: String, x: float) -> void:
    if screen != "options":
        return
    var which := ""
    match id:
        "opt_sfx":
            which = "sfx"
        "opt_music":
            which = "music"
        "opt_ambience":
            which = "ambience"
    if which == "":
        return
    var rect := slider_track_rect(which)
    var t := clampf((x - rect.position.x) / maxf(1.0, rect.size.x), 0.0, 1.0)
    var val := int(round(t * 100.0))
    var key := which + "_volume"
    if val != int(ClientOptions.get_value(key)):
        set_option(key, val)


func finish_slider_drag() -> void:
    if drag_slider == "":
        return
    var id := drag_slider
    drag_slider = ""
    match id:
        "opt_sfx":
            play_audio_test("SFX")
        "opt_music":
            play_audio_test("Music")
        "opt_ambience":
            play_audio_test("Ambience")


func play_audio_test(bus_name: String) -> bool:
    var am = get_node_or_null("/root/AudioManager")
    if am != null and am.has_method("audition_bus") and bool(am.audition_bus(bus_name)):
        return true
    if game != null and game.sfx != null and bus_name == "SFX":
        game.sfx.play_ui("confirm", -4.0)
        return true
    return false


func reset_options() -> void:
    ClientOptions.reset_defaults(true)
    if game != null:
        ClientOptions.apply_audio()
        ClientOptions.apply_quality(game.rig)
        ClientOptions.apply_display(get_window())
    notice_text = _t("options.reset_done")
    _sfx("click", -5.0)
    queue_redraw()


func options_back() -> void:
    _sfx("back", -3.0)
    open_screen("menu")


func _sfx(sfx_name: String, volume_db: float = 0.0) -> void:
    if game != null and game.sfx != null:
        game.sfx.play_ui(sfx_name, volume_db)


func current_screen() -> String:
    return screen


func is_busy() -> bool:
    return busy


func get_inline_error() -> Dictionary:
    return inline_error.duplicate(true)


func get_field_errors() -> Dictionary:
    return field_errors.duplicate(true)


func get_error_code() -> String:
    return error_code


func get_error_actions() -> Array:
    return error_actions.duplicate()


func get_error_text() -> String:
    return error_text(error_code, error_data)


func get_key_value() -> String:
    return key_value


func get_key_flow() -> String:
    return key_flow


func get_char_notice() -> String:
    return char_notice


func get_notice() -> String:
    return notice_text


# ---------- dibujo: utilidades ----------

func text_left(s: String, x: float, top: float, sz: int, col: Color, outline: int = 0) -> float:
    if font == null:
        return 0.0
    var base := top + font.get_ascent(sz)
    if outline > 0:
        draw_string_outline(font, Vector2(x, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, outline, Color(C_OUTLINE.r, C_OUTLINE.g, C_OUTLINE.b, col.a))
    draw_string(font, Vector2(x, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
    return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x


func text_right(s: String, right_x: float, top: float, sz: int, col: Color, outline: int = 0) -> float:
    var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
    text_left(s, right_x - w, top, sz, col, outline)
    return w


func text_center(s: String, cx: float, top: float, sz: int, col: Color, outline: int = 0) -> float:
    var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
    text_left(s, cx - w * 0.5, top, sz, col, outline)
    return w


func draw_wrapped(s: String, x: float, top: float, width: float, sz: int, col: Color, align: String = "left", line_h: float = 0.0, outline: int = 0) -> float:
    var lines := wrap_text_local(s, width, sz)
    var lh := line_h if line_h > 0.0 else float(sz) + 5.0
    var y := top
    for line in lines:
        if str(line) != "":
            if align == "center":
                text_center(str(line), x + width * 0.5, y, sz, col, outline)
            elif align == "right":
                text_right(str(line), x + width, y, sz, col, outline)
            else:
                text_left(str(line), x, y, sz, col, outline)
        y += lh
    return y


func draw_divider(x: float, y: float, w: float) -> void:
    var mid := x + w * 0.5
    draw_line(Vector2(x, y), Vector2(mid - 10.0, y), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.8), 1.0)
    draw_line(Vector2(mid + 10.0, y), Vector2(x + w, y), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.8), 1.0)
    draw_rect(Rect2(mid - 3.0, y - 3.0, 6.0, 6.0), C_GOLD)
    draw_rect(Rect2(mid - 1.0, y - 1.0, 2.0, 2.0), C_GOLD_XL)


func draw_logo(alpha: float = 1.0) -> void:
    if alpha <= 0.0:
        return
    text_center(_t("app.title"), W * 0.5, 10.0, 44, Color(C_GOLD_XL.r, C_GOLD_XL.g, C_GOLD_XL.b, alpha), 9)
    text_center(_t("app.subtitle"), W * 0.5, 64.0, 16, Color(C_CREAM.r, C_CREAM.g, C_CREAM.b, alpha), 4)
    var y := 92.0
    var col := Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, alpha * 0.85)
    draw_line(Vector2(520.0, y), Vector2(628.0, y), col, 1.0)
    draw_line(Vector2(652.0, y), Vector2(760.0, y), col, 1.0)
    draw_rect(Rect2(637.0, y - 3.0, 6.0, 6.0), Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, alpha))


func footer_network_state() -> Array:
    if probe_state == "probing" or busy:
        return ["probing", _t("footer.network_probing")]
    if probe_state == "ok":
        return ["ok", _t("footer.network_online")]
    if game != null and str(game.net_mode) == "join" and str(game.account_state) == "ok":
        return ["ok", _t("footer.network_online")]
    return ["offline", _t("footer.network_offline")]


func draw_footer() -> void:
    var ver := "0.7.0"
    if game != null and game.has_method("game_version"):
        ver = str(game.game_version())
    text_left(_t("footer.version", {"version": ver}), 22.0, H - 35.0, 11, C_MUTED, 2)
    var st := footer_network_state()
    var col := C_MUTED
    if st[0] == "probing":
        col = C_AMBER
    elif st[0] == "ok":
        col = C_GREEN
    elif st[0] == "offline":
        col = C_RED
    var label := str(st[1])
    var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
    var tx := W - 84.0 - w
    text_left(label, tx, H - 34.0, 11, col, 2)
    var dot_x := tx - 12.0
    draw_circle(Vector2(dot_x, H - 27.0), 4.0, C_OUTLINE)
    draw_circle(Vector2(dot_x, H - 27.0), 3.0, col)


func draw_warning(y: float) -> void:
    var r := panel_rect()
    var cw := r.size.x - 56.0
    draw_wrapped(_t("notices.unencrypted"), r.position.x + 28.0, y, cw, 10, C_WARN, "center", 13.0, 2)


func draw_panel(title_key: String, r: Rect2) -> void:
    draw_style_box(sb_frame, r)
    var rw := 250.0
    draw_style_box(sb_ribbon, Rect2(r.position.x + (r.size.x - rw) * 0.5, r.position.y - 18.0, rw, 34.0))
    text_center(_t(title_key), r.position.x + r.size.x * 0.5, r.position.y - 11.0, 15, C_GOLD_XL, 5)


func draw_inline_error() -> void:
    if inline_error.is_empty():
        return
    var r := panel_rect()
    var px := r.position.x + 28.0
    var cw := r.size.x - 56.0
    var top := inline_box_top()
    var lines := wrap_text_local(str(inline_error.get("text", "")), cw - 20.0, 12)
    var box_h := maxf(34.0, lines.size() * 17.0 + 20.0)
    var box := Rect2(px, top, cw, box_h)
    draw_rect(Rect2(box.position - Vector2(1, 1), box.size + Vector2(2, 2)), Color(0.05, 0.02, 0.03, 0.95))
    draw_rect(box, Color(0.20, 0.08, 0.08, 0.95))
    draw_rect(box, Color(C_RED.r, C_RED.g, C_RED.b, 0.75), false, 1.0)
    var y := top + 9.0
    for line in lines:
        text_left(str(line), px + 10.0, y, 12, C_CREAM, 2)
        y += 17.0


func draw_spinner(cx: float, cy: float) -> void:
    var t := float(Time.get_ticks_msec()) * 0.006
    draw_arc(Vector2(cx, cy), 9.0, t, t + 4.4, 18, C_GOLD_L, 2.0, true)


func draw_strength(x: float, top: float, width: float, pw: String) -> void:
    var score := password_strength(pw) if pw != "" else -1
    var colors := [C_RED, C_AMBER, C_GREEN]
    var seg_w := (width - 8.0) / 3.0
    for i in 3:
        var seg := Rect2(x + i * (seg_w + 4.0), top, seg_w, 7.0)
        draw_rect(seg, Color(0.10, 0.13, 0.19, 0.95))
        draw_rect(seg, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.35), false, 1.0)
        if score >= 0 and i <= score:
            var c: Color = colors[clampi(score, 0, 2)]
            draw_rect(Rect2(seg.position + Vector2(1, 1), seg.size - Vector2(2, 2)), c)
    var label := _t("register.strength_none")
    var col := C_MUTED
    if score >= 0:
        label = _t("register.strength_label", {"label": _t("register.strength_%d" % score)})
        col = colors[clampi(score, 0, 2)]
    text_left(label, x + width + 10.0, top - 5.0, 11, col, 2)


func draw_field_label(id: String, label_key: String) -> void:
    var r := field_geometry(id)
    text_left(_t(label_key), r.position.x, r.position.y - 20.0, 12, C_GOLD_L, 3)


func draw_field_error(field_id: String, top: float) -> void:
    if not field_errors.has(field_id):
        return
    var r := panel_rect()
    var cw := r.size.x - 56.0
    draw_wrapped(str(field_errors[field_id]), r.position.x + 28.0, top, cw, 11, C_RED, "left", 15.0, 2)


# ---------- dibujo: acciones ----------

func draw_actions(act: Array) -> void:
    for a in act:
        draw_action(a)


func draw_action(a: Dictionary) -> void:
    var r: Rect2 = a.get("rect", Rect2())
    if r.size == Vector2.ZERO:
        return
    var kind := str(a.get("kind", "button"))
    var disabled := bool(a.get("disabled", false))
    var hov := r.has_point(hover_pos) and not disabled and not busy
    var label := str(a.get("label", ""))
    var sz := int(a.get("size", 13))
    match kind:
        "primary", "button", "small", "toggle", "icon":
            var bg := C_PANEL_HOVER if hov else C_PANEL_BG
            var border := C_GOLD_L if hov else C_GOLD
            var txtcol := C_GOLD_XL if hov else C_CREAM
            if kind == "primary":
                bg = Color(0.34, 0.24, 0.10, 0.98) if hov else Color(0.23, 0.16, 0.08, 0.96)
                border = C_GOLD_XL if hov else C_GOLD_L
            if disabled:
                bg = Color(0.05, 0.07, 0.10, 0.90)
                border = Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.35)
                txtcol = Color(C_MUTED.r, C_MUTED.g, C_MUTED.b, 0.60)
            draw_rect(Rect2(r.position - Vector2(2, 2), r.size + Vector2(4, 4)), C_OUTLINE)
            draw_rect(r, bg)
            draw_rect(r, border, false, 2.0 if hov else 1.0)
            var ty := r.position.y + (r.size.y - float(sz) - 2.0) * 0.5
            text_center(label, r.position.x + r.size.x * 0.5, ty, sz, txtcol, 3)
        "link":
            var col := C_GOLD_XL if hov else C_TEAL
            var ly := r.position.y + (r.size.y - float(sz) - 2.0) * 0.5
            var tw := text_left(label, r.position.x, ly, sz, col, 2)
            if hov:
                draw_line(Vector2(r.position.x, ly + float(sz) + 2.0), Vector2(r.position.x + tw, ly + float(sz) + 2.0), C_GOLD_XL, 1.0)
        "checkbox":
            var checked := bool(a.get("checked", false))
            var ly2 := r.position.y + (r.size.y - 18.0) * 0.5
            draw_rect(Rect2(r.position.x, ly2, 18.0, 18.0), Color(0.04, 0.06, 0.10, 0.96))
            draw_rect(Rect2(r.position.x, ly2, 18.0, 18.0), C_GOLD_L if hov else C_GOLD, false, 2.0 if hov else 1.5)
            if checked:
                draw_line(Vector2(r.position.x + 4.0, ly2 + 9.0), Vector2(r.position.x + 8.0, ly2 + 13.0), C_GOLD_XL, 2.0)
                draw_line(Vector2(r.position.x + 8.0, ly2 + 13.0), Vector2(r.position.x + 14.0, ly2 + 5.0), C_GOLD_XL, 2.0)
            text_left(label, r.position.x + 28.0, r.position.y + (r.size.y - float(sz) - 2.0) * 0.5, sz, C_GOLD_XL if hov else C_CREAM, 2)
        "row":
            draw_rect(r, Color(0.09, 0.14, 0.21, 0.95) if hov else Color(0.06, 0.09, 0.14, 0.92))
            draw_rect(r, C_GOLD_L if hov else Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.45), false, 1.5 if hov else 1.0)
            text_left(label, r.position.x + 10.0, r.position.y + (r.size.y - float(sz) - 2.0) * 0.5, sz, C_GOLD_XL if hov else C_CREAM, 2)
        "char_row":
            if hov:
                draw_rect(Rect2(r.position - Vector2(2, 2), r.size + Vector2(4, 4)), Color(C_GOLD_L.r, C_GOLD_L.g, C_GOLD_L.b, 0.85), false, 2.0)
        "tab_locked":
            draw_rect(Rect2(r.position - Vector2(1, 1), r.size + Vector2(2, 2)), C_OUTLINE)
            draw_rect(r, C_PANEL_BG)
            draw_rect(r, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.45), false, 1.0)
            draw_padlock(Vector2(r.position.x + 12.0, r.position.y + 13.0), 4.5, C_GOLD_L)
            text_left(label, r.position.x + 22.0, r.position.y + (r.size.y - float(sz) - 2.0) * 0.5, sz, C_MUTED, 2)
        "swatch":
            var skind := str(a.get("swatch", "skin"))
            var sidx := int(a.get("index", 0))
            var locked := (skind == "hair_color" or skind == "beard_color") and sidx >= CharacterLooks.NATURAL_HAIR_COLORS
            var dimmed := skind == "beard_color" and int(char_app.get("beard_match", 1)) == 1
            var selected := int(char_app.get(skind, -1)) == sidx and not dimmed and not locked
            var col := CharacterLooks.swatch("hair_color" if (skind == "hair_color" or skind == "beard_color") else skind, sidx)
            draw_rect(Rect2(r.position - Vector2(1, 1), r.size + Vector2(2, 2)), C_OUTLINE)
            draw_rect(r, Color(col.r, col.g, col.b, 0.42 if (locked or dimmed) else 1.0))
            if selected:
                draw_rect(Rect2(r.position - Vector2(2, 2), r.size + Vector2(4, 4)), C_GOLD_XL, false, 2.0)
            elif hov and not locked and not dimmed:
                draw_rect(Rect2(r.position - Vector2(2, 2), r.size + Vector2(4, 4)), C_GOLD_L, false, 1.0)
            if locked:
                draw_padlock(r.get_center(), 4.2, Color(0.96, 0.92, 0.82, 0.95))
        "slider":
            var opt := str(a.get("opt", "sfx_volume"))
            var val := int(ClientOptions.get_value(opt))
            draw_rect(Rect2(r.position - Vector2(1, 1), r.size + Vector2(2, 2)), C_OUTLINE)
            draw_rect(r, Color(0.05, 0.07, 0.12, 0.96))
            draw_rect(r, C_GOLD_L if hov else Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.65), false, 1.5 if hov else 1.0)
            var ratio := clampf(float(val) / 100.0, 0.0, 1.0)
            var fw := r.size.x * ratio
            if fw > 4.0:
                draw_rect(Rect2(r.position.x + 2.0, r.position.y + 2.0, fw - 4.0, r.size.y - 4.0), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.9))
            var kx := r.position.x + fw
            draw_rect(Rect2(kx - 5.0, r.position.y - 3.0, 10.0, r.size.y + 6.0), C_OUTLINE)
            draw_rect(Rect2(kx - 4.0, r.position.y - 2.0, 8.0, r.size.y + 4.0), C_GOLD_XL)


# ---------- dibujo: pantalla ----------

func _draw() -> void:
    if font == null:
        return
    if screen == "boot":
        draw_boot()
        return
    if screen == "intro":
        draw_intro()
        draw_actions(build_actions())
        if fade_alpha > 0.001:
            draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.03, 0.06, clampf(fade_alpha, 0.0, 1.0)))
        return
    if screen == "pause":
        draw_pause()
        draw_actions(build_actions())
        if fade_alpha > 0.001:
            draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.03, 0.06, clampf(fade_alpha, 0.0, 1.0)))
        return
    if vignette != null:
        draw_texture_rect(vignette, Rect2(0, 0, W, H), false)
    draw_rect(Rect2(760, 0, 520, H), Color(0.02, 0.03, 0.06, 0.24))
    draw_logo()
    match screen:
        "menu":
            draw_main()
        "server":
            draw_server()
        "login":
            draw_login()
        "register":
            draw_register()
        "recover":
            draw_recover()
        "recovery_key":
            draw_recovery_key()
        "characters":
            draw_characters()
        "character_create":
            draw_character_create()
        "options":
            draw_options()
        "credits":
            draw_credits()
        "error":
            draw_error()
    draw_footer()
    if help_open:
        draw_help_overlay()
    if modal_takeover:
        draw_modal_overlay()
    if modal_delete:
        draw_modal_delete_overlay()
    var act := build_actions()
    draw_actions(act)
    if fade_alpha > 0.001:
        draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.03, 0.06, clampf(fade_alpha, 0.0, 1.0)))


func intro_diamond(c: Vector2, rad: float, col: Color, filled: bool = true) -> void:
    var pts := PackedVector2Array([c + Vector2(0.0, -rad), c + Vector2(rad, 0.0), c + Vector2(0.0, rad), c + Vector2(-rad, 0.0)])
    if filled:
        draw_colored_polygon(pts, col)
    else:
        pts.append(pts[0])
        draw_polyline(pts, col, 1.5, true)


func draw_intro() -> void:
    # Fase D: introducción sobre el fondo real de Valdoria, con bandas de cine.
    draw_rect(Rect2(0, 0, W, H), Color(0.012, 0.02, 0.035, 0.74))
    draw_rect(Rect2(0, 0, W, 46.0), Color(0.008, 0.012, 0.022, 1.0))
    draw_rect(Rect2(0, H - 46.0, W, 46.0), Color(0.008, 0.012, 0.022, 1.0))
    var slide := clampi(intro_slide, 0, INTRO_SLIDE_COUNT - 1)
    # Los siete Vínculos como siete rombos de colores.
    var row_y := 132.0
    for i in INTRO_BOND_COLORS.size():
        var bx := W * 0.5 + (float(i) - 3.0) * 46.0
        draw_circle(Vector2(bx, row_y), 15.0, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.10))
        intro_diamond(Vector2(bx, row_y), 9.0, INTRO_BOND_COLORS[i])
        intro_diamond(Vector2(bx, row_y), 4.0, Color(1, 1, 1, 0.55))
    text_center(_t("intro.counter", {"n": slide + 1, "total": INTRO_SLIDE_COUNT}), W * 0.5, 166.0, 11, C_GOLD_L, 3)
    var title := _t("intro.slide.%d.title" % slide)
    var body := _t("intro.slide.%d.text" % slide)
    text_center(title, W * 0.5, 198.0, 32, C_GOLD_XL, 7)
    draw_divider(W * 0.5 - 260.0, 252.0, 520.0)
    draw_wrapped(body, W * 0.5 - 430.0, 292.0, 860.0, 16, C_CREAM, "center", 27.0, 3)
    var dots_y := 478.0
    var dot_step := 24.0
    for i in INTRO_SLIDE_COUNT:
        var dx := W * 0.5 + (float(i) - float(INTRO_SLIDE_COUNT - 1) * 0.5) * dot_step
        if i == slide:
            intro_diamond(Vector2(dx, dots_y), 6.0, C_GOLD_XL)
        else:
            intro_diamond(Vector2(dx, dots_y), 4.5, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.55))
    text_center(_t("intro.hint"), W * 0.5, H - 128.0, 11, C_MUTED, 2)


func draw_boot() -> void:
    draw_rect(Rect2(0, 0, W, H), Color(0.015, 0.02, 0.035, 1.0))
    var la := clampf(boot_t / 0.45, 0.0, 1.0)
    if boot_t > BOOT_TIME - 0.40:
        la = clampf((BOOT_TIME - boot_t) / 0.40, 0.0, 1.0)
    text_center(_t("app.title"), W * 0.5, H * 0.5 - 84.0, 64, Color(C_GOLD_XL.r, C_GOLD_XL.g, C_GOLD_XL.b, la), 12)
    text_center(_t("app.subtitle"), W * 0.5, H * 0.5 + 2.0, 22, Color(C_CREAM.r, C_CREAM.g, C_CREAM.b, la), 5)
    draw_divider(W * 0.5 - 150.0, H * 0.5 + 52.0, 300.0)
    if boot_t > 0.5:
        var la2 := clampf((boot_t - 0.5) / 0.4, 0.0, 1.0) * la
        text_center(_t("boot.loading"), W * 0.5, H * 0.5 + 82.0, 13, Color(C_MUTED.r, C_MUTED.g, C_MUTED.b, la2 * 0.9), 2)
    var skip_a := clampf((boot_t - 0.7) / 0.4, 0.0, 1.0) * 0.85
    text_center(_t("boot.skip"), W * 0.5, H - 44.0, 11, Color(C_MUTED.r, C_MUTED.g, C_MUTED.b, skip_a), 2)


func draw_pause() -> void:
    draw_rect(Rect2(0, 0, W, H), Color(0.01, 0.02, 0.04, 0.70))
    var r := panel_rect()
    draw_panel("pause.title", r)
    var px := r.position.x + 34.0
    var cw := r.size.x - 68.0
    var line := ""
    if game != null:
        if str(game.account_state) == "ok" and str(game.account_name) != "":
            line = _t("pause.session", {"user": str(game.account_name), "character": str(game.net_name)})
        elif str(game.net_mode) == "host":
            line = _t("pause.local_host")
        else:
            line = _t("pause.local")
    if line != "":
        draw_wrapped(line, px, r.position.y + 40.0, cw, 12, C_CREAM, "center", 18.0, 2)
    draw_wrapped(_t("pause.note"), px, r.position.y + r.size.y - 64.0, cw, 10, C_MUTED, "center", 14.0, 2)
    text_center(_t("pause.hint"), r.position.x + r.size.x * 0.5, r.position.y + r.size.y - 22.0, 10, C_MUTED, 2)


func draw_main() -> void:
    var r := panel_rect()
    draw_panel("menu.title", r)
    var px := r.position.x + 28.0
    var cw := r.size.x - 56.0
    draw_wrapped(_t("menu.tagline"), px, r.position.y + 44.0, cw, 13, C_CREAM, "center", 19.0, 2)
    draw_divider(px + 46.0, r.position.y + 92.0, cw - 92.0)
    draw_wrapped(_t("help.ui_controls"), px, r.position.y + r.size.y - 86.0, cw, 10, C_MUTED, "center", 15.0, 2)


func draw_credits() -> void:
    var r := panel_rect()
    draw_panel("credits.title", r)
    var px := r.position.x + 28.0
    var cw := r.size.x - 56.0
    draw_wrapped(_t("credits.body"), px, r.position.y + 44.0, cw, 13, C_CREAM, "center", 19.0, 2)


func draw_error() -> void:
    var r := panel_rect()
    draw_panel("errors.title", r)
    var px := r.position.x + 30.0
    var cw := r.size.x - 60.0
    draw_wrapped(error_text(error_code, error_data), px, r.position.y + 56.0, cw, 14, C_CREAM, "left", 21.0, 3)


func draw_busy_row(r: Rect2, y_center: float) -> void:
    var px := r.position.x + 28.0
    var cw := r.size.x - 56.0
    var label := _t(busy_text_key)
    var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
    var gw := 28.0 + tw
    var sx := px + (cw - gw) * 0.5
    draw_spinner(sx + 9.0, y_center)
    text_left(label, sx + 28.0, y_center - 10.0, 13, C_CREAM, 3)


func draw_help_overlay() -> void:
    draw_rect(Rect2(0, 0, W, H), Color(0.01, 0.02, 0.04, 0.76))
    var r := help_panel_rect()
    draw_style_box(sb_frame, r)
    draw_style_box(sb_ribbon, Rect2(r.position.x + (r.size.x - 240.0) * 0.5, r.position.y - 18.0, 240.0, 34.0))
    text_center(_t("help.title"), r.position.x + r.size.x * 0.5, r.position.y - 11.0, 16, C_GOLD_XL, 5)
    var px := r.position.x + 40.0
    var cw := r.size.x - 80.0
    var y := r.position.y + 44.0
    var help_key := "help." + screen
    if not Texts.has(help_key):
        help_key = "help.menu"
    y = draw_wrapped(_t(help_key), px, y, cw, 14, C_CREAM, "left", 20.0, 2) + 10.0
    draw_divider(px, y, cw)
    y += 16.0
    text_left(_t("help.controls_title"), px, y, 14, C_GOLD_L, 3)
    y += 24.0
    for ck in ["controls.move", "controls.combat", "controls.windows", "controls.world", "controls.look"]:
        y = draw_wrapped(_t(ck), px, y, cw, 12, C_CREAM, "left", 17.0, 2) + 2.0
    y += 8.0
    draw_divider(px, y, cw)
    y += 14.0
    text_left(_t("help.ui_title"), px, y, 14, C_GOLD_L, 3)
    y += 22.0
    y = draw_wrapped(_t("help.ui_controls"), px, y, cw, 12, C_TEAL, "left", 17.0, 2) + 8.0
    text_left(_t("help.controls_hint"), px, y, 10, C_MUTED, 2)


func draw_modal_overlay() -> void:
    draw_rect(Rect2(0, 0, W, H), Color(0.01, 0.02, 0.04, 0.74))
    var m := modal_rect()
    draw_style_box(sb_frame, m)
    draw_style_box(sb_ribbon, Rect2(m.position.x + (m.size.x - 260.0) * 0.5, m.position.y - 18.0, 260.0, 34.0))
    text_center(_t("modal.takeover_title"), m.position.x + m.size.x * 0.5, m.position.y - 11.0, 15, C_GOLD_XL, 5)
    draw_wrapped(_t("modal.takeover_text"), m.position.x + 40.0, m.position.y + 52.0, m.size.x - 80.0, 14, C_CREAM, "left", 21.0, 3)


func draw_server() -> void:
    var r := panel_rect()
    draw_panel("server.title", r)
    var px := r.position.x + 28.0
    var cw := r.size.x - 56.0
    draw_field_label("server_host", "server.address")
    draw_field_label("server_port", "server.port")
    if server_field_error != "":
        draw_wrapped(server_field_error, px, r.position.y + 100.0, cw, 11, C_RED, "left", 14.0, 2)
    var status_col := C_MUTED
    var status_txt := _t("server.status_idle")
    match probe_state:
        "probing":
            status_col = C_AMBER
            status_txt = _t("server.status_probing")
        "ok":
            status_col = C_GREEN
            status_txt = _t("server.status_ok")
        "fail":
            status_col = C_RED
            status_txt = _t("server.status_fail")
    var scx := px + 150.0
    var scy := r.position.y + 166.0
    draw_circle(Vector2(scx, scy), 5.5, C_OUTLINE)
    draw_circle(Vector2(scx, scy), 4.0, status_col)
    text_left(status_txt, scx + 12.0, scy - 8.0, 11, status_col, 2)
    text_left(_t("server.recent"), px, r.position.y + 258.0, 12, C_GOLD_L, 3)
    var recent = ClientOptions.get_value("recent_servers")
    if not (recent is Array) or (recent as Array).is_empty():
        draw_wrapped(_t("server.no_recent"), px, r.position.y + 284.0, cw, 11, C_MUTED, "left", 15.0, 2)
    draw_warning(r.position.y + r.size.y - 28.0)


func draw_login() -> void:
    var r := panel_rect()
    draw_panel("login.title", r)
    var px := r.position.x + 28.0
    var cw := r.size.x - 56.0
    draw_field_label("login_user", "login.user")
    draw_field_label("login_pass", "login.password")
    draw_wrapped(_t("login.remember_note"), px, r.position.y + 222.0, cw, 10, C_MUTED, "left", 13.0, 2)
    if notice_text != "":
        draw_wrapped(notice_text, px, r.position.y + r.size.y - 62.0, cw, 11, C_TEAL, "center", 15.0, 2)
    draw_inline_error()
    if busy:
        draw_rect(Rect2(px - 6.0, r.position.y + 36.0, cw + 12.0, r.size.y - 100.0), Color(0.03, 0.05, 0.08, 0.55))
        draw_busy_row(r, r.position.y + 290.0)
    draw_warning(r.position.y + r.size.y - 28.0)


func draw_register() -> void:
    var r := panel_rect()
    draw_panel("register.title", r)
    var px := r.position.x + 28.0
    var cw := r.size.x - 56.0
    draw_field_label("register_user", "register.user")
    draw_field_label("register_pass", "register.password")
    draw_field_label("register_repeat", "register.repeat")
    draw_field_error("register_user", r.position.y + 90.0)
    draw_strength(px, r.position.y + 176.0, 180.0, field_text("register_pass"))
    draw_field_error("register_pass", r.position.y + 188.0)
    draw_field_error("register_repeat", r.position.y + 268.0)
    if terms_error_shown:
        draw_wrapped(_t("register.terms_error"), px, r.position.y + 314.0, cw, 11, C_RED, "left", 14.0, 2)
    draw_inline_error()
    if busy:
        draw_rect(Rect2(px - 6.0, r.position.y + 24.0, cw + 12.0, r.size.y - 80.0), Color(0.03, 0.05, 0.08, 0.55))
        draw_busy_row(r, r.position.y + 348.0)
    draw_warning(r.position.y + r.size.y - 26.0)


func draw_recover() -> void:
    var r := panel_rect()
    draw_panel("recover.title", r)
    var px := r.position.x + 28.0
    var cw := r.size.x - 56.0
    draw_field_label("recover_user", "recover.user")
    draw_field_label("recover_key", "recover.key")
    draw_field_label("recover_new_pass", "recover.new_password")
    draw_field_label("recover_repeat", "recover.repeat")
    draw_field_error("recover_user", r.position.y + 88.0)
    draw_field_error("recover_key", r.position.y + 168.0)
    draw_strength(px, r.position.y + 252.0, 180.0, field_text("recover_new_pass"))
    draw_field_error("recover_new_pass", r.position.y + 264.0)
    draw_field_error("recover_repeat", r.position.y + 342.0)
    draw_inline_error()
    if busy:
        draw_rect(Rect2(px - 6.0, r.position.y + 24.0, cw + 12.0, r.size.y - 76.0), Color(0.03, 0.05, 0.08, 0.55))
        draw_busy_row(r, r.position.y + 374.0)
    draw_warning(r.position.y + r.size.y - 26.0)


func draw_recovery_key() -> void:
    var r := panel_rect()
    draw_panel("recovery_key.title", r)
    var px := r.position.x + 28.0
    var cw := r.size.x - 56.0
    draw_wrapped(_t("recovery_key.intro"), px, r.position.y + 38.0, cw, 12, C_CREAM, "left", 17.0, 2)
    if key_flow == "recover":
        draw_wrapped(_t("recovery_key.updated_notice"), px, r.position.y + 76.0, cw, 11, C_TEAL, "left", 15.0, 2)
    elif key_flow == "legacy":
        draw_wrapped(_t("recovery_key.legacy_notice"), px, r.position.y + 76.0, cw, 11, C_TEAL, "left", 15.0, 2)
    text_left(_t("recovery_key.account", {"user": key_user}), px, r.position.y + 102.0, 13, C_GOLD_L, 2)
    text_left(_t("recovery_key.key_label"), px, r.position.y + 126.0, 12, C_GOLD_L, 3)
    var box := Rect2(px, r.position.y + 146.0, cw, 68.0)
    draw_rect(Rect2(box.position - Vector2(2, 2), box.size + Vector2(4, 4)), C_OUTLINE)
    draw_rect(box, Color(0.04, 0.06, 0.10, 0.96))
    draw_rect(box, C_GREEN if key_saved_check else C_GOLD, false, 2.0)
    text_center(key_value, box.position.x + box.size.x * 0.5, box.position.y + 17.0, 24, C_GOLD_XL, 5)
    if key_feedback != "":
        var fcol := C_RED if key_feedback_kind == "error" else C_TEAL
        draw_wrapped(key_feedback, px, r.position.y + 222.0, cw, 11, fcol, "left", 15.0, 2)
    if not key_saved_check:
        text_left(_t("recovery_key.locked_hint"), px, r.position.y + 362.0, 10, C_MUTED, 2)


func draw_options() -> void:
    var r := panel_rect()
    draw_panel("options.title", r)
    var px := r.position.x + 26.0
    var cw := r.size.x - 52.0
    for item in [["sfx", "sfx_volume", "options.sfx"], ["music", "music_volume", "options.music"], ["ambience", "ambience_volume", "options.ambience"]]:
        var row := options_row_rect(str(item[0]))
        var val := int(ClientOptions.get_value(str(item[1])))
        text_left(_t(str(item[2])), px, row.position.y, 13, C_GOLD_L, 2)
        text_right(_t("options.value_percent", {"value": val}), px + cw, row.position.y, 13, C_CREAM, 2)
    for item2 in [["resolution", "options.resolution"], ["quality", "options.quality"], ["scale", "options.ui_scale"]]:
        var row2 := options_row_rect(str(item2[0]))
        text_left(_t(str(item2[1])), px, row2.position.y + 3.0, 13, C_GOLD_L, 2)
        var sels := options_selector_rects(str(item2[0]))
        var valtxt := ""
        match str(item2[0]):
            "resolution":
                valtxt = str(ClientOptions.get_value("resolution"))
            "quality":
                valtxt = _t("options.quality_%d" % int(ClientOptions.get_value("hd2d_quality")))
            "scale":
                valtxt = _t("options.value_percent", {"value": int(round(float(ClientOptions.get_value("ui_scale")) * 100.0))})
        text_right(valtxt, float(sels["value_right"]), row2.position.y + 3.0, 13, C_CREAM, 2)
    var cy := r.position.y + 342.0
    text_left(_t("options.controls"), px, cy, 13, C_GOLD_L, 3)
    cy += 22.0
    for ck in ["controls.move", "controls.combat", "controls.windows", "controls.world", "controls.look"]:
        cy = draw_wrapped(_t(ck), px, cy, cw, 10, C_MUTED, "left", 13.0, 2) + 1.0
    var hint_key := "options.controls_hint"
    match hover_option:
        "sfx":
            hint_key = "options.sfx_hint"
        "music":
            hint_key = "options.music_hint"
        "ambience":
            hint_key = "options.ambience_hint"
        "fullscreen":
            hint_key = "options.fullscreen_hint"
        "resolution":
            hint_key = "options.resolution_hint"
        "quality":
            hint_key = "options.quality_hint"
        "scale":
            hint_key = "options.ui_scale_hint"
    draw_wrapped(_t(hint_key), px, r.position.y + 502.0, cw, 10, C_TEAL, "left", 13.0, 2)
    if notice_text != "":
        draw_wrapped(notice_text, px, r.position.y + 532.0, cw, 11, C_TEAL, "center", 15.0, 2)


# ---------- dibujo: personajes (Fase C) ----------

func sheet_tex(nm: String) -> Texture2D:
    if not sheet_cache.has(nm):
        var path := "res://assets/wardrobe/%s.png" % nm
        sheet_cache[nm] = load(path) if ResourceLoader.exists(path) else null
    return sheet_cache[nm]


func draw_padlock(c: Vector2, s: float, col: Color) -> void:
    draw_rect(Rect2(c.x - s * 0.62, c.y - s * 0.95, s * 0.28, s * 0.75), col)
    draw_rect(Rect2(c.x + s * 0.34, c.y - s * 0.95, s * 0.28, s * 0.75), col)
    draw_rect(Rect2(c.x - s * 0.62, c.y - s * 1.05, s * 1.24, s * 0.28), col)
    draw_rect(Rect2(c.x - s * 0.85, c.y - s * 0.35, s * 1.7, s * 1.25), col)
    draw_rect(Rect2(c.x - s * 0.16, c.y + s * 0.05, s * 0.32, s * 0.5), Color(0.05, 0.07, 0.10, 0.85))


func char_preview_layers() -> Array:
    var out: Array = []
    if char_app.is_empty():
        return out
    var hi := int(char_app.get("hair", 1))
    var body := int(char_app.get("body", 0))
    var bd := int(char_app.get("beard", 0))
    if CharacterLooks.HAIR_BACK.has(hi):
        out.append("char_hairback_%d" % hi)
    out.append("char_body_%s" % ("b" if body == 1 else "a"))
    out.append("char_eyes")
    out.append("clothes_verde_b" if body == 1 else "clothes_verde")
    if hi != 0:
        out.append("char_hair_%d" % hi)
    if bd != 0:
        out.append("char_beard_%d" % bd)
    return out


func char_preview_palette(nm: String) -> Array:
    var hc := int(char_app.get("hair_color", 2))
    if nm.begins_with("char_body"):
        return [CharacterLooks.palette("skin", int(char_app.get("skin", 0))), true]
    if nm == "char_eyes":
        return [CharacterLooks.palette("eyes", int(char_app.get("eyes", 0))), false]
    if nm.begins_with("char_beard"):
        var bc := hc if int(char_app.get("beard_match", 1)) == 1 else int(char_app.get("beard_color", 0))
        return [CharacterLooks.palette("hair_color", bc), false]
    return [CharacterLooks.palette("hair_color", hc), false]


func draw_char_preview(center: Vector2) -> void:
    var sc := 6.0
    var origin := center - Vector2(32.0 * sc * 0.5, 32.0 * sc * 0.5)
    var row := clampi(char_dir, 0, 7)
    for nm in char_preview_layers():
        var sheet := str(nm)
        if sheet.begins_with("char_"):
            var pp := char_preview_palette(sheet)
            var tex := CharTex.cell(sheet_tex(sheet), 0, row, pp[0], bool(pp[1]))
            if tex != null:
                draw_texture_rect(tex, Rect2(origin, Vector2(32.0 * sc, 32.0 * sc)), false)
        else:
            var tex2 := sheet_tex(sheet)
            if tex2 != null:
                draw_texture_rect_region(tex2, Rect2(origin, Vector2(32.0 * sc, 32.0 * sc)), Rect2(0, row * 32, 32, 32))


func draw_characters() -> void:
    var r := panel_rect()
    draw_panel("characters.title", r)
    var px := r.position.x + 28.0
    var cw := r.size.x - 56.0
    if game != null and str(game.account_name) != "":
        text_left(_t("characters.account", {"user": str(game.account_name)}), px, r.position.y + 38.0, 12, C_GOLD_L, 2)
    draw_wrapped(_t("characters.intro"), px, r.position.y + 56.0, cw, 10, C_MUTED, "left", 13.0, 2)
    var slots := maxi(characters_max, characters.size())
    for i in slots:
        var row := char_slot_rect(i)
        if i < characters.size() and characters[i] is Dictionary:
            var c: Dictionary = characters[i]
            draw_rect(row, Color(0.06, 0.09, 0.14, 0.92))
            draw_rect(row, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.45), false, 1.0)
            text_left(str(c.get("name", "")), row.position.x + 12.0, row.position.y + 10.0, 15, C_GOLD_XL, 2)
            var app = c.get("appearance", {})
            var hair_id := int((app as Dictionary).get("hair", 1)) if app is Dictionary else 1
            text_left(_t("characters.slot_info", {"level": int(c.get("level", 1)), "outfit": _t("clooks.hair.%d" % hair_id)}), row.position.x + 12.0, row.position.y + 36.0, 11, C_CREAM, 2)
        else:
            draw_rect(row, Color(0.04, 0.06, 0.10, 0.60))
            draw_rect(row, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.22), false, 1.0)
            text_left(_t("characters.empty_slot"), row.position.x + 12.0, row.position.y + 24.0, 12, C_MUTED, 2)
    text_left(_t("characters.limit_note", {"max": characters_max}), px, r.position.y + 366.0, 10, C_MUTED, 2)
    if notice_text != "":
        draw_wrapped(notice_text, px, r.position.y + 392.0, cw, 11, C_TEAL, "center", 15.0, 2)
    if busy:
        draw_rect(Rect2(px - 6.0, r.position.y + 30.0, cw + 12.0, r.size.y - 90.0), Color(0.03, 0.05, 0.08, 0.55))
        draw_busy_row(r, r.position.y + 250.0)
    draw_warning(r.position.y + r.size.y - 28.0)


func draw_swatch_row(kind: String, label_key: String, label_y: float, selected: int, locked_from: int = -1, dimmed: bool = false) -> void:
    var colx := char_col_x()
    var colw := char_col_w()
    text_left(_t(label_key), colx, label_y, 12, C_GOLD_L, 2)
    if selected >= 0 and not dimmed:
        text_right(_t("clooks.%s.%d" % [kind, selected]), colx + colw, label_y, 12, C_CREAM, 2)
    var total := CharacterLooks.SKINS.size() if kind == "skin" else (CharacterLooks.EYES.size() if kind == "eyes" else CharacterLooks.HAIR_COLORS.size())
    for i in total:
        var sr := char_swatch_rects(kind, i)
        var is_locked := locked_from >= 0 and i >= locked_from
        var is_sel := i == selected and not dimmed and not is_locked
        var hov := sr.has_point(hover_pos) and not busy and not dimmed and not is_locked
        var col := CharacterLooks.swatch("hair_color" if (kind == "hair_color" or kind == "beard_color") else kind, i)
        draw_rect(Rect2(sr.position - Vector2(1, 1), sr.size + Vector2(2, 2)), C_OUTLINE)
        draw_rect(sr, Color(col.r, col.g, col.b, 0.42 if (is_locked or dimmed) else 1.0))
        if is_sel or hov:
            draw_rect(Rect2(sr.position - Vector2(2, 2), sr.size + Vector2(4, 4)), C_GOLD_XL if is_sel else C_GOLD_L, false, 2.0 if is_sel else 1.0)
        if is_locked:
            draw_padlock(sr.get_center(), 4.2, Color(0.96, 0.92, 0.82, 0.95))


func draw_character_create() -> void:
    var r := panel_rect()
    var py := r.position.y
    draw_panel("character_create.title", r)
    var px := r.position.x + 28.0
    var cw := r.size.x - 56.0
    var colx := char_col_x()
    var colw := char_col_w()
    var ct := py + 142.0
    draw_field_label("char_name", "character_create.name")
    draw_field_error("char_name", py + 90.0)
    # pestañas: Apariencia activa; Conjuntos, Máscaras y Monturas bloqueadas con candado
    var tabs := char_tab_rects()
    for tid in ["appearance", "outfits", "masks", "mounts"]:
        var tr: Rect2 = tabs[tid]
        var active := str(tid) == "appearance"
        var hov := tr.has_point(hover_pos) and not busy and not active
        draw_rect(Rect2(tr.position - Vector2(1, 1), tr.size + Vector2(2, 2)), C_OUTLINE)
        draw_rect(tr, Color(0.23, 0.16, 0.08, 0.96) if active else (C_PANEL_HOVER if hov else C_PANEL_BG))
        draw_rect(tr, C_GOLD_L if (active or hov) else Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.5), false, 2.0 if active else 1.0)
        var tlabel := _t("clooks.tab.%s" % str(tid))
        if active:
            text_center(tlabel, tr.position.x + tr.size.x * 0.5, tr.position.y + 6.0, 11, C_GOLD_XL, 3)
        else:
            draw_padlock(Vector2(tr.position.x + 12.0, tr.position.y + 13.0), 4.5, C_GOLD_L)
            text_left(tlabel, tr.position.x + 22.0, tr.position.y + 6.0, 11, C_CREAM if hov else C_MUTED, 2)
    # vista previa con la dirección actual
    var box := char_preview_rect()
    draw_rect(box, Color(0.045, 0.065, 0.105, 0.92))
    draw_rect(box, C_OUTLINE, false, 2.0)
    draw_rect(Rect2(box.position + Vector2(3, 3), box.size - Vector2(6, 6)), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.45), false, 1.0)
    draw_char_preview(Vector2(box.position.x + box.size.x * 0.5, box.position.y + box.size.y * 0.5 - 2.0))
    text_center(_t("character_create.facing", {"dir": _t("clooks.dir.%d" % char_dir)}), box.position.x + box.size.x * 0.5, box.position.y + box.size.y + 8.0, 11, C_MUTED, 2)
    # selectores Cuerpo, Peinado y Barba
    for attr in CHAR_SEL_ROWS:
        var sels := char_sel_rects(str(attr))
        var sy := float(sels["y"])
        text_left(_t("clooks.label.%s" % str(attr)), colx, sy + 4.0, 12, C_GOLD_L, 2)
        var val_key := "clooks.%s.%d" % [str(attr), int(char_app.get(str(attr), 0))]
        text_right(_t(val_key), float(sels["value_right"]), sy + 4.0, 12, C_CREAM, 2)
    # paletas de color
    draw_swatch_row("skin", "clooks.label.skin", ct + 102.0, int(char_app.get("skin", 0)))
    draw_swatch_row("hair_color", "clooks.label.hair_color", ct + 146.0, int(char_app.get("hair_color", 2)), CharacterLooks.NATURAL_HAIR_COLORS)
    var bm := int(char_app.get("beard_match", 1)) == 1
    draw_swatch_row("beard_color", "clooks.label.beard_color", ct + 218.0, -1 if bm else int(char_app.get("beard_color", 0)), CharacterLooks.NATURAL_HAIR_COLORS, bm)
    if bm:
        text_right(_t("clooks.match_note"), colx + colw, ct + 218.0, 11, C_MUTED, 2)
    draw_swatch_row("eyes", "clooks.label.eyes", ct + 260.0, int(char_app.get("eyes", 0)))
    # avisos
    var ny := py + 496.0
    if not inline_error.is_empty():
        draw_wrapped(str(inline_error.get("text", "")), px, ny, cw, 11, C_RED, "center", 14.0, 2)
    elif char_notice != "":
        draw_wrapped(char_notice, px, ny, cw, 11, C_TEAL, "center", 14.0, 2)
    if busy:
        draw_rect(Rect2(px - 8.0, py + 34.0, cw + 16.0, r.size.y - 96.0), Color(0.03, 0.05, 0.08, 0.55))
        draw_busy_row(r, py + 330.0)
    draw_warning(py + r.size.y - 24.0)


func draw_modal_delete_overlay() -> void:
    draw_rect(Rect2(0, 0, W, H), Color(0.01, 0.02, 0.04, 0.74))
    var m := modal_rect()
    draw_style_box(sb_frame, m)
    draw_style_box(sb_ribbon, Rect2(m.position.x + (m.size.x - 260.0) * 0.5, m.position.y - 18.0, 260.0, 34.0))
    text_center(_t("modal.delete_title"), m.position.x + m.size.x * 0.5, m.position.y - 11.0, 15, C_GOLD_XL, 5)
    var nm := ""
    if char_delete_index >= 0 and char_delete_index < characters.size() and characters[char_delete_index] is Dictionary:
        nm = str((characters[char_delete_index] as Dictionary).get("name", ""))
    draw_wrapped(_t("modal.delete_text", {"name": nm}), m.position.x + 40.0, m.position.y + 52.0, m.size.x - 80.0, 14, C_CREAM, "left", 21.0, 3)

# === END ===
