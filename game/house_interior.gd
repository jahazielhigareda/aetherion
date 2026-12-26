extends SubViewportContainer
# Interiores de las casas y del palacio de Valdoria (Fase E + palacio).
# Cada casa tiene una habitación 3D propia en un SubViewport con mundo aparte: no mueve
# `point` en Valdoria, no usa RPC y no altera el mundo principal. Se entra por la puerta,
# se ve al vecino si está en casa según el estado autoritativo (valdoria_state) y se
# puede hablar con él; se sale por la puerta (Enter/clic) o con Esc. El Palacio de Valdoria
# usa el mismo armazón pero abre un salón del trono de lujo (`hid == "palacio"`) con
# palaciegos propios (emperador, mayordomo y dos guardias) y objetos examinables, sin
# residentes de casa.

const Texts = preload("res://texts.gd")
const Neighbors = preload("res://neighbors.gd")
const CityE = preload("res://city_e.gd")

const VIEW_W := 1280
const VIEW_H := 720
const ROOM_W := 9.0
const ROOM_D := 6.5
const HALF_X := 4.1
const MIN_Z := -2.75
const MAX_Z := 2.88
const WALK_SPEED := 3.6
const RUN_SPEED := 5.7
const PLAYER_RADIUS := 0.24
const EXIT_POS := Vector2(0.0, 2.78)
const EXIT_RADIUS := 0.95
const START_POS := Vector2(0.0, 1.35)
const CLICK_RESIDENT_R := 72.0
const CLICK_EXIT_R := 96.0
const PALACE_ID := "palacio"
const PALACE_NPC_REACH := 2.2
const CLICK_OBJECT_R := 60.0
# Palaciegos fijos del salón del trono (datos locales; no salen de neighbors.json).
const PALACE_NPCS := [
    {
        "id": "palacio_emperador",
        "name_key": "valdoria.palace.npc.emperador.name",
        "title_key": "valdoria.palace.npc.emperador.title",
        "greet_key": "valdoria.palace.npc.emperador.greet",
        "sheet": "purple", "pos": Vector2(1.34, -1.58), "y": 0.39, "row": 0, "label_y": 1.92,
        "topics": [
            {"id": "valdoria", "label_key": "valdoria.palace.npc.emperador.topic.valdoria.label", "text_key": "valdoria.palace.npc.emperador.topic.valdoria.text"},
            {"id": "trono", "label_key": "valdoria.palace.npc.emperador.topic.trono.label", "text_key": "valdoria.palace.npc.emperador.topic.trono.text"},
            {"id": "favores", "label_key": "valdoria.palace.npc.emperador.topic.favores.label", "text_key": "valdoria.palace.npc.emperador.topic.favores.text"},
        ],
    },
    {
        "id": "palacio_mayordomo",
        "name_key": "valdoria.palace.npc.mayordomo.name",
        "title_key": "valdoria.palace.npc.mayordomo.title",
        "greet_key": "valdoria.palace.npc.mayordomo.greet",
        "sheet": "blue", "pos": Vector2(-3.55, 1.75), "y": 0.0, "row": 6, "label_y": 2.15, "label_font": 28,
        "topics": [
            {"id": "tesoros", "label_key": "valdoria.palace.npc.mayordomo.topic.tesoros.label", "text_key": "valdoria.palace.npc.mayordomo.topic.tesoros.text"},
            {"id": "incienso", "label_key": "valdoria.palace.npc.mayordomo.topic.incienso.label", "text_key": "valdoria.palace.npc.mayordomo.topic.incienso.text"},
        ],
    },
    {
        "id": "palacio_guardia_oeste",
        "name_key": "valdoria.palace.npc.guardia.name",
        "title_key": "valdoria.palace.npc.guardia.title",
        "greet_key": "valdoria.palace.npc.guardia.greet",
        "sheet": "red", "pos": Vector2(-2.30, 2.35), "y": 0.0, "row": 0, "label_y": 2.15,
        "topics": [
            {"id": "orden", "label_key": "valdoria.palace.npc.guardia.topic.orden.label", "text_key": "valdoria.palace.npc.guardia.topic.orden.text"},
        ],
    },
    {
        "id": "palacio_guardia_este",
        "name_key": "valdoria.palace.npc.guardia.name",
        "title_key": "valdoria.palace.npc.guardia.title",
        "greet_key": "valdoria.palace.npc.guardia.greet",
        "sheet": "red", "pos": Vector2(2.30, 2.35), "y": 0.0, "row": 0, "label_y": 2.15,
        "topics": [
            {"id": "orden", "label_key": "valdoria.palace.npc.guardia.topic.orden.label", "text_key": "valdoria.palace.npc.guardia.topic.orden.text"},
        ],
    },
]
# Objetos examinables del salón: foco en planta para Enter y puntos 3D para el clic.
const PALACE_OBJECTS := [
    {"id": "trono", "name_key": "valdoria.palace.obj.trono.name", "text_key": "valdoria.palace.obj.trono.text", "focus": Vector2(0.0, -1.45), "reach": 1.9, "aims": [Vector3(0.0, 1.15, -1.95)]},
    {"id": "pantalla", "name_key": "valdoria.palace.obj.pantalla.name", "text_key": "valdoria.palace.obj.pantalla.text", "focus": Vector2(0.0, -2.30), "reach": 2.6, "aims": [Vector3(0.0, 1.45, -3.05)]},
    {"id": "incensario_oeste", "name_key": "valdoria.palace.obj.incensario.name", "text_key": "valdoria.palace.obj.incensario.text", "focus": Vector2(-2.55, -0.70), "reach": 1.6, "aims": [Vector3(-2.55, 0.82, -0.70)]},
    {"id": "incensario_este", "name_key": "valdoria.palace.obj.incensario.name", "text_key": "valdoria.palace.obj.incensario.text", "focus": Vector2(2.55, -0.70), "reach": 1.6, "aims": [Vector3(2.55, 0.82, -0.70)]},
    {"id": "alfombra", "name_key": "valdoria.palace.obj.alfombra.name", "text_key": "valdoria.palace.obj.alfombra.text", "focus": Vector2(0.0, 0.60), "reach": 1.35, "aims": [Vector3(0.0, 0.10, 0.60)]},
    {"id": "tesoros_oeste", "name_key": "valdoria.palace.obj.tesoros.name", "text_key": "valdoria.palace.obj.tesoros.text", "focus": Vector2(-3.55, 0.65), "reach": 1.45, "aims": [Vector3(-4.02, 1.12, 0.65)]},
    {"id": "tesoros_este", "name_key": "valdoria.palace.obj.tesoros.name", "text_key": "valdoria.palace.obj.tesoros.text", "focus": Vector2(3.55, 0.65), "reach": 1.45, "aims": [Vector3(4.02, 1.12, 0.65)]},
]

const HOUSE_ACCENT := {
    "elyra": Color("4f8f8a"), "theron": Color("9a4b3a"), "nyssara": Color("6d4a9a"),
    "lyria": Color("3f6f9a"), "hao": Color("7a8a3f"), "mei_tejedora": Color("b5566a"),
    "mei_abuela": Color("8a5a8a"), "lin": Color("56778f"), "wen": Color("8a6a3f"),
    "bao": Color("4f8a4f"), "chen": Color("8f3f3f"), "pareja_puente": Color("4a6f8f"),
    # Casas de servicio visitables (punto 7): acentos propios.
    "tienda_general": Color("b58a4a"), "herreria": Color("9a4b3a"), "botica": Color("4f8f6a"),
    "posada": Color("8a5a8a"), "banco": Color("c9a25a"), "gremio": Color("3f6f9a"),
    "santuario": Color("6a5acd"), "panaderia": Color("d9a25a"), "taberna": Color("8a3f3f"),
    "casa_te": Color("4f8f8a"), "casa_kaelen": Color("8a6a3f"),
}

var viewport: SubViewport
var room_root: Node3D
var cam: Camera3D
var world_env: WorldEnvironment
var env: Environment
var sun: DirectionalLight3D
var fill_light: OmniLight3D
var fire_light: OmniLight3D
var fire_mat: StandardMaterial3D
var player_node: Node3D
var player_sprite: AnimatedSprite3D
var exit_marker: Node3D
var exit_label: Label3D
var resident_nodes := {}
var house_id := ""
var player_pos := START_POS
var facing := 4
var motion := "idle"
var blockers: Array = []
var _t := 0.0
var _frames_cache := {}
var _mat_cache := {}
var _views_built := false
var local_npcs: Dictionary = {}


func _ready() -> void:
    stretch = true
    stretch_shrink = 1
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    visible = false
    size = Vector2(VIEW_W, VIEW_H)
    _ensure_built()


func _ensure_built() -> void:
    if _views_built:
        return
    _views_built = true
    viewport = SubViewport.new()
    viewport.name = "VistaInterior"
    viewport.size = Vector2i(VIEW_W, VIEW_H)
    viewport.own_world_3d = true
    viewport.transparent_bg = false
    viewport.handle_input_locally = false
    viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
    add_child(viewport)
    env = Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("130f19")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("efd9b8")
    env.ambient_light_energy = 0.62
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = 0.95
    env.glow_enabled = true
    env.glow_intensity = 0.34
    env.glow_bloom = 0.03
    env.glow_hdr_threshold = 1.05
    env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
    env.fog_enabled = false
    world_env = WorldEnvironment.new()
    world_env.environment = env
    viewport.add_child(world_env)
    cam = Camera3D.new()
    cam.name = "CamaraInterior"
    cam.fov = 28.0
    cam.near = 0.1
    cam.far = 80.0
    viewport.add_child(cam)
    cam.current = true
    cam.position = Vector3(0.0, 10.8, 12.4)
    cam.look_at(Vector3(0.0, 0.2, -0.1), Vector3.UP)
    sun = DirectionalLight3D.new()
    sun.name = "SolInterior"
    sun.rotation_degrees = Vector3(-54.0, -32.0, 0.0)
    sun.light_color = Color("ffe6c2")
    sun.light_energy = 0.62
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 28.0
    viewport.add_child(sun)
    fill_light = OmniLight3D.new()
    fill_light.name = "LuzInterior"
    fill_light.position = Vector3(0.2, 2.55, 0.9)
    fill_light.light_color = Color("ffe1b6")
    fill_light.light_energy = 0.66
    fill_light.omni_range = 11.0
    fill_light.omni_attenuation = 1.15
    viewport.add_child(fill_light)


func is_open() -> bool:
    return visible


func open(hid: String, home_ids: Array, exit_text: String = "", npc_defs: Dictionary = {}) -> void:
    _ensure_built()
    local_npcs = npc_defs.duplicate(true)
    house_id = hid
    player_pos = START_POS
    facing = 4
    motion = "idle"
    _t = 0.0
    _build_room(hid, home_ids, exit_text if exit_text != "" else Texts.t("valdoria.interior.exit_tag"))
    player_pos = START_POS
    _sync_player(0.0)
    visible = true
    if viewport != null:
        viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    queue_redraw()


func close() -> void:
    visible = false
    if viewport != null:
        viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


# ---------- construcción ----------

func _build_room(hid: String, home_ids: Array, exit_text: String) -> void:
    if room_root != null:
        viewport.remove_child(room_root)
        room_root.queue_free()
        room_root = null
    blockers.clear()
    resident_nodes.clear()
    fire_light = null
    fire_mat = null
    exit_marker = null
    exit_label = null
    _apply_env_defaults()
    room_root = Node3D.new()
    room_root.name = "Habitacion_" + hid
    viewport.add_child(room_root)
    if hid == PALACE_ID:
        _apply_palace_env()
        _build_palace_room(exit_text)
        _build_palace_npcs()
        _ensure_player()
        return
    var hv: Dictionary = Neighbors.house(hid)
    if hv.is_empty() and CityE.is_visitable(hid):
        hv = {"name": CityE.visitable_name(hid), "district": str(CityE.visitable(hid).get("district", ""))}
    var accent: Color = HOUSE_ACCENT.get(hid, Color("6f6a8a"))
    _build_shell(hid, hv, accent, exit_text)
    _build_common(hv, accent)
    _build_house_specific(hid, hv, accent)
    _build_residents(hid, home_ids)
    _ensure_player()


func _build_shell(hid: String, hv: Dictionary, accent: Color, exit_text: String) -> void:
    var plaster := _mat_tex("plaster", Color("efe4cc"), 0.46, 0.92)
    var plaster_warm := _mat_tex("plaster", Color("e2d2b4"), 0.46, 0.92)
    var wood_dark := _mat_tex("wood", Color("3f261c"), 1.05, 0.88)
    var wood_mid := _mat_tex("wood", Color("7a3f2a"), 0.95, 0.86)
    var wood_red := _mat_col(Color("8a2e20"), 0.6)
    var red_lac := _mat_col(Color("a62a1d"), 0.5)
    var gold := _mat_col(Color("d9b56a"), 0.42)
    var stone := _mat_tex("stone", Color("8f8b84"), 0.58, 0.92)
    var stone_light := _mat_tex("stone", Color("a39e95"), 0.6, 0.9)
    # Suelo de baldosas de piedra gris con cenefa de madera oscura.
    _box(room_root, Vector3(ROOM_W + 0.5, 0.22, ROOM_D + 0.5), Vector3(0.0, -0.13, 0.0), _mat_col(Color("3a2b22"), 0.92))
    for ix in 8:
        for iz in 6:
            var tx: float = -3.92 + float(ix) * 1.12
            var tz: float = -2.70 + float(iz) * 1.08
            _box(room_root, Vector3(1.08, 0.04, 1.04), Vector3(tx, -0.02, tz), stone if (ix + iz) % 2 == 0 else stone_light)
    # Paredes encaladas (fondo y laterales; el frente queda bajo como corte transversal).
    _box(room_root, Vector3(ROOM_W + 0.5, 2.75, 0.24), Vector3(0.0, 1.375, -ROOM_D * 0.5 - 0.12), plaster)
    _box(room_root, Vector3(0.24, 2.75, ROOM_D + 0.5), Vector3(-ROOM_W * 0.5 - 0.12, 1.375, 0.0), plaster_warm)
    _box(room_root, Vector3(0.24, 2.75, ROOM_D + 0.5), Vector3(ROOM_W * 0.5 + 0.12, 1.375, 0.0), plaster_warm)
    # Zócalo de madera, viga roja superior y moldura dorada.
    _box(room_root, Vector3(ROOM_W + 0.42, 0.72, 0.07), Vector3(0.0, 0.36, -ROOM_D * 0.5 + 0.035), wood_mid)
    _box(room_root, Vector3(0.07, 0.72, ROOM_D + 0.42), Vector3(-ROOM_W * 0.5 + 0.035, 0.36, 0.0), wood_mid)
    _box(room_root, Vector3(0.07, 0.72, ROOM_D + 0.42), Vector3(ROOM_W * 0.5 - 0.035, 0.36, 0.0), wood_mid)
    _box(room_root, Vector3(ROOM_W + 0.38, 0.18, 0.16), Vector3(0.0, 2.62, -ROOM_D * 0.5 + 0.09), red_lac)
    _box(room_root, Vector3(ROOM_W + 0.38, 0.09, 0.20), Vector3(0.0, 2.45, -ROOM_D * 0.5 + 0.10), gold)
    # Columnas rojas lacadas con basa de piedra en el fondo y los laterales.
    for cx in [-4.32, -1.45, 1.45, 4.32]:
        _cyl(room_root, 0.10, 2.68, Vector3(cx, 1.32, -ROOM_D * 0.5 + 0.14), Color("a62a1d"))
        _cyl(room_root, 0.16, 0.14, Vector3(cx, 0.07, -ROOM_D * 0.5 + 0.14), Color("c9c4b8"))
        _cyl(room_root, 0.14, 0.10, Vector3(cx, 2.60, -ROOM_D * 0.5 + 0.14), Color("d9b56a"))
    for sz2 in [-2.25, 0.0, 2.25]:
        for sx in [-1.0, 1.0]:
            _cyl(room_root, 0.09, 2.42, Vector3(sx * (ROOM_W * 0.5 - 0.10), 1.21, sz2), Color("a62a1d"))
            _cyl(room_root, 0.14, 0.12, Vector3(sx * (ROOM_W * 0.5 - 0.10), 0.06, sz2), Color("c9c4b8"))
    # Ventana de celosía grande con papel cálido en la pared del fondo.
    _box(room_root, Vector3(2.50, 1.72, 0.10), Vector3(2.35, 1.66, -ROOM_D * 0.5 + 0.05), wood_red)
    _box(room_root, Vector3(2.26, 1.48, 0.07), Vector3(2.35, 1.66, -ROOM_D * 0.5 + 0.09), _mat_glow(Color("ffd489"), 0.95))
    for i in 5:
        _box(room_root, Vector3(0.055, 1.50, 0.06), Vector3(2.35 - 0.90 + i * 0.45, 1.66, -ROOM_D * 0.5 + 0.13), wood_dark)
    for j in 4:
        _box(room_root, Vector3(2.28, 0.055, 0.06), Vector3(2.35, 1.66 - 0.54 + j * 0.36, -ROOM_D * 0.5 + 0.13), wood_dark)
    _box(room_root, Vector3(2.62, 0.12, 0.24), Vector3(2.35, 0.80, -ROOM_D * 0.5 + 0.12), wood_mid)
    # Pareja de jarrones de porcelana sobre el alféizar.
    for k in 2:
        var vx: float = 2.35 - 0.55 + k * 1.10
        _sphere(room_root, 0.10, 0.24, Vector3(vx, 1.00, -ROOM_D * 0.5 + 0.16), Color("e8ecec") if k == 0 else Color("3a5a8a"))
        _cyl(room_root, 0.045, 0.10, Vector3(vx, 1.15, -ROOM_D * 0.5 + 0.16), Color("e8ecec") if k == 0 else Color("3a5a8a"))
    # Placa con el nombre de la casa y tablillas rojas (对联) a los lados.
    _box(room_root, Vector3(2.80, 0.58, 0.08), Vector3(-0.45, 2.05, -ROOM_D * 0.5 + 0.045), wood_dark)
    _box(room_root, Vector3(2.86, 0.06, 0.10), Vector3(-0.45, 2.36, -ROOM_D * 0.5 + 0.06), gold)
    _box(room_root, Vector3(2.86, 0.06, 0.10), Vector3(-0.45, 1.74, -ROOM_D * 0.5 + 0.06), gold)
    _label(room_root, str(hv.get("name", hid)), Vector3(-0.45, 2.05, -ROOM_D * 0.5 + 0.11), 32, 0.0045, Color("ffe6b8"))
    for bx in [-2.05, 1.15]:
        _box(room_root, Vector3(0.24, 1.38, 0.06), Vector3(bx, 1.35, -ROOM_D * 0.5 + 0.07), _mat_col(Color("b3261c"), 0.72))
        for k in 5:
            _box(room_root, Vector3(0.13, 0.045, 0.04), Vector3(bx, 0.82 + k * 0.26, -ROOM_D * 0.5 + 0.105), gold)
    # Pared frontal baja con hueco para la puerta y faroles de umbral.
    for sx in [-1.0, 1.0]:
        _box(room_root, Vector3(3.6, 0.38, 0.22), Vector3(sx * 2.65, 0.19, ROOM_D * 0.5 + 0.14), plaster_warm)
        _box(room_root, Vector3(3.66, 0.08, 0.27), Vector3(sx * 2.65, 0.42, ROOM_D * 0.5 + 0.14), wood_dark)
        _box(room_root, Vector3(0.16, 0.62, 0.16), Vector3(sx * 0.9, 0.31, ROOM_D * 0.5 + 0.14), wood_dark)
        _sphere(room_root, 0.09, 0.16, Vector3(sx * 0.9, 0.69, ROOM_D * 0.5 + 0.14), Color("ffd27a"), true)
    # Alfombra de salida con cenefa roja y rótulo.
    exit_marker = Node3D.new()
    exit_marker.name = "Salida"
    exit_marker.position = Vector3(0.0, 0.025, 2.72)
    room_root.add_child(exit_marker)
    _box(exit_marker, Vector3(1.74, 0.035, 1.10), Vector3.ZERO, _mat_glow(Color("ca9c52"), 0.15))
    _box(exit_marker, Vector3(1.54, 0.040, 0.90), Vector3(0.0, 0.006, 0.0), _mat_col(Color("8a2a20"), 0.85))
    _box(exit_marker, Vector3(1.34, 0.045, 0.70), Vector3(0.0, 0.012, 0.0), _mat_col(accent.darkened(0.18), 0.82))
    exit_label = _label(exit_marker, exit_text, Vector3(0.0, 0.82, 0.12), 30, 0.0066, Color("fff0c8"))


func _build_common(hv: Dictionary, accent: Color) -> void:
    _rug(Vector2(0.35, 0.45), 3.5, 2.25, accent)
    _fireplace(-3.05, -ROOM_D * 0.5)
    _wall_shelf()
    _bed(3.2, -2.12, accent)
    _table(1.25, -0.55, 2.1, 1.15)
    _stool(0.35, 0.42)
    _stool(2.15, 0.42)
    _sideboard(-3.25, 1.45)
    _plant(3.95, 2.45)
    # Farolillos rojos chinos colgantes (luz cálida).
    _hanging_lantern(Vector3(0.25, 2.14, 0.8), 0.92, Color("c23a2c"))
    _hanging_lantern(Vector3(-2.2, 2.28, 0.2), 0.68, Color("c23a2c"))
    _hanging_lantern(Vector3(2.7, 2.28, -0.6), 0.68, Color("c23a2c"))


func _build_residents(hid: String, home_ids: Array) -> void:
    var home_set := {}
    for r in home_ids:
        home_set[str(r)] = true
    var defs: Array = Neighbors.residents_of(hid)
    if defs.is_empty() and not local_npcs.is_empty():
        defs = local_npcs.keys()
    var slots: Array = [Vector2(-1.45, -1.25), Vector2(-0.22, -1.72)]
    var vis_i := 0
    for ri in defs.size():
        var rid := str(defs[ri])
        var nd: Dictionary = local_npcs.get(rid, {})
        if nd.is_empty():
            nd = Neighbors.npc(rid)
        var is_home: bool = bool(home_set.get(rid, false))
        var slot: Vector2 = slots[ri % slots.size()]
        if is_home and defs.size() > 1:
            slot = slots[vis_i % slots.size()]
        if is_home:
            vis_i += 1
        var node := Node3D.new()
        node.name = "Vecino_" + rid
        node.position = Vector3(slot.x, 0.0, slot.y)
        node.rotation.y = 0.0
        room_root.add_child(node)
        var frames: SpriteFrames = _walker_frames("res://assets/villager_%s.png" % str(nd.get("sheet", "blue")))
        var sprite := AnimatedSprite3D.new()
        sprite.sprite_frames = frames
        sprite.pixel_size = 0.062
        sprite.offset = Vector2(0, 15)
        sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
        sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
        sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
        sprite.shaded = true
        sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var row := 0 if ri == 0 else 6
        sprite.play("idle_%d" % row)
        node.add_child(sprite)
        node.add_child(_make_shadow(0.95))
        var label := _label(node, str(nd.get("name", rid)), Vector3(0.0, 2.15, 0.0), 32, 0.0056, Color("fff0c4"))
        label.outline_size = 10
        node.visible = is_home
        resident_nodes[rid] = {"node": node, "sprite": sprite, "label": label, "pos": slot, "row": row}


func _build_palace_npcs() -> void:
    # Palaciegos del salón del trono: emperador en el estrado, mayordomo y dos guardias en la entrada.
    var parent := Node3D.new()
    parent.name = "Palaciegos"
    room_root.add_child(parent)
    for def in PALACE_NPCS:
        var nd: Dictionary = def
        var rid := str(nd["id"])
        var pos: Vector2 = nd["pos"]
        var base_y: float = float(nd.get("y", 0.0))
        var row := int(nd.get("row", 0))
        var node := Node3D.new()
        node.name = "Palaciego_" + rid
        node.position = Vector3(pos.x, base_y, pos.y)
        parent.add_child(node)
        var frames: SpriteFrames = _walker_frames("res://assets/villager_%s.png" % str(nd.get("sheet", "blue")))
        var sprite := AnimatedSprite3D.new()
        sprite.sprite_frames = frames
        sprite.pixel_size = 0.062
        sprite.offset = Vector2(0, 15)
        sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
        sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
        sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
        sprite.shaded = true
        sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        sprite.play("idle_%d" % row)
        node.add_child(sprite)
        var shadow := _make_shadow(0.95)
        if base_y > 0.01:
            shadow.position.y = 0.01
        node.add_child(shadow)
        var label := _label(node, Texts.t(str(nd["name_key"])), Vector3(float(nd.get("label_dx", 0.0)), float(nd.get("label_y", 2.15)), 0.0), int(nd.get("label_font", 32)), 0.0056, Color("fff0c4"))
        label.outline_size = 10
        label.no_depth_test = true
        resident_nodes[rid] = {"node": node, "sprite": sprite, "label": label, "pos": pos, "row": row, "palace": true}


func _ensure_player() -> void:
    if player_node != null and is_instance_valid(player_node):
        return
    player_node = Node3D.new()
    player_node.name = "JugadorInterior"
    viewport.add_child(player_node)
    player_sprite = AnimatedSprite3D.new()
    player_sprite.sprite_frames = _walker_frames("res://assets/hero_sheet.png")
    player_sprite.pixel_size = 0.062
    player_sprite.offset = Vector2(0, 15)
    player_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
    player_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    player_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
    player_sprite.shaded = true
    player_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    player_sprite.play("idle_4")
    player_node.add_child(player_sprite)
    player_node.add_child(_make_shadow(0.95))


# ---------- muebles ----------

func _rug(c: Vector2, w: float, d: float, accent: Color) -> void:
    # Alfombra china con cenefa oscura, marco rojo y felpudo interior.
    _box(room_root, Vector3(w + 0.22, 0.025, d + 0.22), Vector3(c.x, 0.012, c.y), _mat_col(Color("3a2b22"), 0.92))
    _box(room_root, Vector3(w, 0.032, d), Vector3(c.x, 0.022, c.y), _mat_col(Color("8a2a20"), 0.95))
    _box(room_root, Vector3(w - 0.30, 0.035, d - 0.30), Vector3(c.x, 0.025, c.y), _mat_col(Color("d9b56a"), 0.9))
    _box(room_root, Vector3(w - 0.52, 0.038, d - 0.52), Vector3(c.x, 0.027, c.y), _mat_col(accent.darkened(0.12), 0.95))
    _box(room_root, Vector3(w - 1.0, 0.041, d - 1.0), Vector3(c.x, 0.030, c.y), _mat_col(accent.lightened(0.14), 0.95))
    for sx in [-1.0, 1.0]:
        for sz in [-1.0, 1.0]:
            _box(room_root, Vector3(0.42, 0.044, 0.42), Vector3(c.x + sx * (w * 0.5 - 0.55), 0.031, c.y + sz * (d * 0.5 - 0.55)), _mat_col(Color("f2e6c8"), 0.9))


func _hanging_lantern(pos: Vector3, s: float, body_col: Color) -> void:
    # Farolillo redondo chino colgado del techo abierto (sin colisión).
    var top_y: float = 2.74
    var ly: float = pos.y
    var cord_h: float = maxf(0.06, top_y - (ly + 0.19 * s))
    _box(room_root, Vector3(0.025, cord_h, 0.025), Vector3(pos.x, ly + 0.19 * s + cord_h * 0.5, pos.z), _mat_col(Color("3a2a24"), 0.8))
    _sphere(room_root, 0.19 * s, 0.36 * s, Vector3(pos.x, ly, pos.z), body_col, true)
    _cyl(room_root, 0.10 * s, 0.055 * s, Vector3(pos.x, ly + 0.19 * s, pos.z), Color("d9b56a"))
    _cyl(room_root, 0.09 * s, 0.055 * s, Vector3(pos.x, ly - 0.18 * s, pos.z), Color("d9b56a"))
    _cyl(room_root, 0.022 * s, 0.20 * s, Vector3(pos.x, ly - 0.31 * s, pos.z), Color("b9342a"))


func _fireplace(x: float, back_z: float) -> void:
    # Fogón de ladrillo chino (灶台) con olla de hierro, brasas y luz parpadeante.
    var brick := _mat_tex("stone", Color("8a8078"), 0.72, 0.92)
    var brick_dark := _mat_tex("stone", Color("625a54"), 0.72, 0.92)
    var z := back_z + 0.40
    _box(room_root, Vector3(1.66, 0.86, 0.72), Vector3(x, 0.43, z), brick)
    _box(room_root, Vector3(1.78, 0.12, 0.82), Vector3(x, 0.90, z), brick_dark)
    _box(room_root, Vector3(1.74, 0.10, 0.76), Vector3(x, 0.12, z), _mat_col(Color("4a423c"), 0.95))
    _box(room_root, Vector3(0.80, 0.54, 0.08), Vector3(x, 0.42, z + 0.37), _mat_col(Color("16110f"), 1.0))
    fire_mat = _mat_glow(Color("ff9a45"), 1.65)
    _box(room_root, Vector3(0.56, 0.18, 0.06), Vector3(x, 0.28, z + 0.42), fire_mat)
    _box(room_root, Vector3(0.28, 0.28, 0.05), Vector3(x, 0.42, z + 0.43), _mat_glow(Color("ffd36b"), 1.2))
    _cyl(room_root, 0.07, 0.58, Vector3(x - 0.10, 0.20, z + 0.44), Color("4a3020"), Vector3(0, 0, PI * 0.5))
    # Olla de hierro sobre la hornilla y mango.
    _cyl(room_root, 0.30, 0.20, Vector3(x + 0.18, 1.00, z), Color("2b2622"))
    _sphere(room_root, 0.30, 0.16, Vector3(x + 0.18, 1.06, z), Color("3a332e"))
    _cyl(room_root, 0.34, 0.05, Vector3(x + 0.18, 1.15, z), Color("1b1817"))
    _cyl(room_root, 0.035, 0.26, Vector3(x - 0.42, 1.08, z), Color("2b2622"), Vector3(0, 0, PI * 0.5))
    # Repisa de madera con tarros de porcelana.
    _box(room_root, Vector3(1.9, 0.10, 0.34), Vector3(x, 1.52, back_z + 0.22), _mat_tex("wood", Color("4a2c22"), 1.0, 0.88))
    for i in 3:
        _cyl(room_root, 0.075, 0.19 + 0.03 * i, Vector3(x - 0.6 + i * 0.6, 1.67, back_z + 0.22), Color("e8ecec") if i != 1 else Color("3a5a8a"))
        _sphere(room_root, 0.085, 0.07, Vector3(x - 0.6 + i * 0.6, 1.78 + 0.015 * i, back_z + 0.22), Color("f2e6c8") if i != 1 else Color("d9b56a"))
    fire_light = OmniLight3D.new()
    fire_light.position = Vector3(x, 0.8, z + 0.9)
    fire_light.light_color = Color("ffb066")
    fire_light.light_energy = 1.25
    fire_light.omni_range = 6.2
    fire_light.omni_attenuation = 1.25
    room_root.add_child(fire_light)
    _block(x, z + 0.02, 0.82, 0.46)


func _wall_shelf() -> void:
    # Estantería de curiosidades (博古架) con porcelana, jarrones y libros encuadernados.
    var wood_dark := _mat_tex("wood", Color("4a2c22"), 1.05, 0.88)
    var wood_mid := _mat_tex("wood", Color("6a4630"), 0.95, 0.88)
    _box(room_root, Vector3(0.10, 2.10, 1.95), Vector3(-4.34, 1.25, -0.6), wood_dark)
    for sy in [0.42, 0.86, 1.30, 1.74, 2.18]:
        _box(room_root, Vector3(0.36, 0.07, 1.90), Vector3(-4.18, sy, -0.6), wood_mid)
    for dz in [-1.50, -1.05, -0.30, 0.15, 0.70]:
        _box(room_root, Vector3(0.34, 1.66, 0.06), Vector3(-4.18, 1.30, -0.6 + dz), wood_dark)
    var cols: Array = [Color("e8ecec"), Color("3a5a8a"), Color("b8584f"), Color("6f8a5a"), Color("c9a25a"), Color("8a6a9a")]
    for i in 6:
        var z := -1.32 + float(i) * 0.30
        if i % 2 == 0:
            _sphere(room_root, 0.095, 0.22, Vector3(-4.16, 0.88 + (i % 3) * 0.44, z), cols[i % cols.size()])
            _cyl(room_root, 0.045, 0.08, Vector3(-4.16, 1.02 + (i % 3) * 0.44, z), cols[(i + 1) % cols.size()])
        else:
            for k in 3:
                _box(room_root, Vector3(0.24, 0.06, 0.16), Vector3(-4.17, 0.98 + k * 0.06 + (i % 2) * 0.44, z), _mat_col(cols[(i + k) % cols.size()], 0.9))
    _block(-4.18, -0.6, 0.24, 0.98)


func _bed(x: float, z: float, accent: Color) -> void:
    # Cama con dosel y cortinas (架子床): plataforma, cabecero rojo y celosía.
    var wood_dark := _mat_tex("wood", Color("4a2c22"), 1.05, 0.88)
    var red_wood := _mat_col(Color("7a2a20"), 0.62)
    _box(room_root, Vector3(1.76, 0.40, 2.20), Vector3(x, 0.20, z), wood_dark)
    _box(room_root, Vector3(1.60, 0.22, 2.02), Vector3(x, 0.48, z), _mat_col(Color("eee2c8"), 0.95))
    _box(room_root, Vector3(1.60, 0.07, 1.28), Vector3(x, 0.60, z + 0.32), _mat_col(accent.darkened(0.08), 0.95))
    _box(room_root, Vector3(1.62, 0.10, 0.22), Vector3(x, 0.60, z - 0.30), _mat_col(Color("f2e6c8"), 0.95))
    _box(room_root, Vector3(1.08, 0.18, 0.48), Vector3(x, 0.64, z - 0.72), _mat_col(Color("f7efd9"), 0.95))
    _box(room_root, Vector3(1.84, 1.16, 0.12), Vector3(x, 0.98, z - 1.10), red_wood)
    _box(room_root, Vector3(1.70, 0.10, 0.14), Vector3(x, 1.62, z - 1.10), wood_dark)
    for sx in [-1.0, 1.0]:
        _box(room_root, Vector3(0.10, 1.90, 0.10), Vector3(x + sx * 0.86, 1.33, z - 1.10), red_wood)
        _box(room_root, Vector3(0.10, 1.90, 0.10), Vector3(x + sx * 0.86, 1.33, z + 1.02), red_wood)
        _box(room_root, Vector3(0.10, 0.10, 2.12), Vector3(x + sx * 0.86, 2.26, z - 0.04), red_wood)
        _box(room_root, Vector3(0.14, 1.22, 0.42), Vector3(x + sx * 0.80, 1.52, z + 0.82), _mat_col(accent.lightened(0.05), 0.95))
    _box(room_root, Vector3(1.62, 0.10, 1.98), Vector3(x, 2.30, z - 0.04), red_wood)
    for i in 4:
        _box(room_root, Vector3(0.05, 0.92, 0.05), Vector3(x - 0.54 + i * 0.36, 1.18, z - 1.02), _mat_col(Color("d9b56a"), 0.6))
    _block(x, z, 0.85, 1.1)


func _table(x: float, z: float, w: float, d: float) -> void:
    # Mesa lacada china: tablero rojo oscuro con cantoneras doradas y patas curvas.
    var lacquer := _mat_col(Color("7a2a20"), 0.58)
    var wood_dark := _mat_tex("wood", Color("3f261c"), 1.05, 0.88)
    _box(room_root, Vector3(w, 0.11, d), Vector3(x, 0.76, z), lacquer)
    _box(room_root, Vector3(w + 0.06, 0.07, d + 0.06), Vector3(x, 0.68, z), wood_dark)
    _box(room_root, Vector3(w + 0.02, 0.035, d + 0.02), Vector3(x, 0.81, z), _mat_col(Color("d9b56a"), 0.42))
    for sx in [-1.0, 1.0]:
        for sz in [-1.0, 1.0]:
            var lx: float = x + sx * (w * 0.5 - 0.14)
            var lz: float = z + sz * (d * 0.5 - 0.14)
            _box(room_root, Vector3(0.12, 0.72, 0.12), Vector3(lx, 0.36, lz), wood_dark)
            _box(room_root, Vector3(0.20, 0.06, 0.20), Vector3(lx, 0.70, lz), _mat_col(Color("d9b56a"), 0.42))
    # Calado decorativo bajo el tablero.
    for i in 5:
        var fx: float = x - w * 0.36 + float(i) * (w * 0.72 / 4.0)
        _box(room_root, Vector3(0.12, 0.10, 0.04), Vector3(fx, 0.66, z + d * 0.5 - 0.03), _mat_col(Color("c9a25a"), 0.55))
    _block(x, z, w * 0.5 + 0.07, d * 0.5 + 0.07)


func _stool(x: float, z: float) -> void:
    # Taburete de tambor (鼓凳) lacado con aros dorados.
    _cyl(room_root, 0.20, 0.40, Vector3(x, 0.22, z), Color("8a2f22"))
    _cyl(room_root, 0.23, 0.08, Vector3(x, 0.44, z), Color("c9a25a"))
    _cyl(room_root, 0.23, 0.08, Vector3(x, 0.06, z), Color("4a2c22"))
    for ang in [0.0, PI * 0.5, PI, PI * 1.5]:
        _sphere(room_root, 0.035, 0.07, Vector3(x + cos(ang) * 0.20, 0.25, z + sin(ang) * 0.20), Color("d9b56a"))
    _block(x, z, 0.2, 0.2)


func _sideboard(x: float, z: float) -> void:
    # Consola baja lacada con cajones y jarrón de porcelana.
    var lacquer := _mat_col(Color("7a2a20"), 0.58)
    var wood_dark := _mat_tex("wood", Color("3f261c"), 1.0, 0.88)
    var gold := _mat_col(Color("d9b56a"), 0.42)
    _box(room_root, Vector3(1.5, 0.82, 0.62), Vector3(x, 0.41, z), lacquer)
    _box(room_root, Vector3(1.62, 0.09, 0.70), Vector3(x, 0.86, z), wood_dark)
    _box(room_root, Vector3(1.64, 0.035, 0.72), Vector3(x, 0.905, z), gold)
    _box(room_root, Vector3(0.68, 0.52, 0.05), Vector3(x - 0.36, 0.42, z + 0.32), wood_dark)
    _box(room_root, Vector3(0.68, 0.52, 0.05), Vector3(x + 0.36, 0.42, z + 0.32), wood_dark)
    for sx in [-0.36, 0.36]:
        _sphere(room_root, 0.045, 0.08, Vector3(x + sx, 0.42, z + 0.36), Color("d9b56a"))
    _box(room_root, Vector3(1.24, 0.08, 0.04), Vector3(x, 0.74, z + 0.33), gold)
    # Jarrón azul y blanco y bandeja con tetera.
    _sphere(room_root, 0.13, 0.34, Vector3(x - 0.42, 1.10, z), Color("e8ecec"))
    _cyl(room_root, 0.05, 0.12, Vector3(x - 0.42, 1.31, z), Color("3a5a8a"))
    _cyl(room_root, 0.20, 0.035, Vector3(x + 0.28, 0.94, z), Color("2f4a6a"))
    _sphere(room_root, 0.11, 0.20, Vector3(x + 0.28, 1.04, z), Color("8a3f2e"))
    _cyl(room_root, 0.03, 0.14, Vector3(x + 0.42, 1.06, z), Color("8a3f2e"), Vector3(0, 0, -0.9))
    _block(x, z, 0.78, 0.36)


func _plant(x: float, z: float, pot_col: Color = Color("a05f3c")) -> void:
    # Bambú en maceta de porcelana azul y blanca.
    _cyl(room_root, 0.25, 0.34, Vector3(x, 0.17, z), Color("e8ecec"))
    _cyl(room_root, 0.29, 0.07, Vector3(x, 0.36, z), Color("3a4a78"))
    _cyl(room_root, 0.21, 0.08, Vector3(x, 0.395, z), Color("5a4a32"))
    for i in 3:
        var bx: float = x - 0.12 + float(i) * 0.12
        var bh: float = 1.15 + 0.18 * (i % 2)
        _cyl(room_root, 0.032, bh, Vector3(bx, 0.40 + bh * 0.5, z + (0.04 if i == 1 else -0.03)), Color("6f9a55"))
        for k in 3:
            _box(room_root, Vector3(0.38, 0.035, 0.10), Vector3(bx + (0.14 if k % 2 == 0 else -0.14), 0.74 + k * 0.30 + (bh - 1.15) * 0.5, z), _mat_col(Color("4f8a4f").lightened(0.05 * k), 0.95), 0.35 if k % 2 == 0 else -0.35)
        _sphere(room_root, 0.16, 0.22, Vector3(bx, 0.42 + bh + 0.04, z), Color("5f9a55"))


func _crate(x: float, z: float, s: float = 0.6) -> void:
    _box(room_root, Vector3(s, s, s), Vector3(x, s * 0.5, z), _mat_tex("wood", Color("a9793f"), 1.2, 0.9))
    _box(room_root, Vector3(s + 0.04, 0.07, s + 0.04), Vector3(x, s * 0.24, z), _mat_col(Color("6b4a26"), 0.9))
    _box(room_root, Vector3(s + 0.04, 0.07, s + 0.04), Vector3(x, s * 0.76, z), _mat_col(Color("6b4a26"), 0.9))


func _barrel(x: float, z: float) -> void:
    _cyl(room_root, 0.27, 0.72, Vector3(x, 0.36, z), Color("8a5a32"))
    _cyl(room_root, 0.30, 0.07, Vector3(x, 0.14, z), Color("4a3a2e"))
    _cyl(room_root, 0.30, 0.07, Vector3(x, 0.58, z), Color("4a3a2e"))


func _sack(x: float, z: float, col: Color = Color("b59a6a")) -> void:
    _sphere(room_root, 0.3, 0.58, Vector3(x, 0.29, z), col)
    _cyl(room_root, 0.12, 0.14, Vector3(x, 0.62, z), col.darkened(0.12))
    _cyl(room_root, 0.15, 0.05, Vector3(x, 0.69, z), Color("6a5236"))


# ---------- detalles por casa ----------

func _table_top() -> Vector3:
    return Vector3(1.25, 0.82, -0.55)


func _wall_deco(x: float, y: float, col: Color, w: float = 0.36, h: float = 0.46) -> void:
    # Rollo colgante chino (轴画): papel claro, varillas oscuras y motivo de color.
    var z := -ROOM_D * 0.5 + 0.08
    _box(room_root, Vector3(w + 0.08, h + 0.34, 0.06), Vector3(x, y, z), _mat_col(Color("eadfc4"), 0.92))
    _box(room_root, Vector3(w - 0.08, h - 0.02, 0.05), Vector3(x, y + 0.04, z + 0.035), _mat_col(col, 0.9))
    for sy in [-1.0, 1.0]:
        _box(room_root, Vector3(w + 0.16, 0.07, 0.10), Vector3(x, y + sy * (h * 0.5 + 0.16), z + 0.02), _mat_tex("wood", Color("3f261c"), 1.1, 0.88))
    _sphere(room_root, 0.07, 0.13, Vector3(x - w * 0.18, y + h * 0.18, z + 0.07), col.darkened(0.22))
    _box(room_root, Vector3(w * 0.46, 0.035, 0.03), Vector3(x + w * 0.10, y - h * 0.16, z + 0.065), _mat_col(col.darkened(0.3), 0.9))


func _build_house_specific(hid: String, hv: Dictionary, accent: Color) -> void:
    var top := _table_top()
    var wood_dark := _mat_col(Color("4a3222"), 0.88)
    match hid:
        "elyra":
            # Mapas enrollados, brújula y baúl de viaje.
            _cyl(room_root, 0.065, 0.66, Vector3(top.x - 0.48, top.y + 0.06, top.z - 0.15), Color("d8c08a"), Vector3(0, 0, PI * 0.5))
            _cyl(room_root, 0.06, 0.6, Vector3(top.x - 0.4, top.y + 0.06, top.z + 0.08), Color("c9a871"), Vector3(0, 0.35, PI * 0.5))
            _box(room_root, Vector3(0.58, 0.03, 0.42), Vector3(top.x + 0.36, top.y + 0.025, top.z + 0.05), _mat_col(Color("ecd7a2"), 0.92))
            _cyl(room_root, 0.08, 0.06, Vector3(top.x + 0.02, top.y + 0.06, top.z + 0.18), Color("d9b56a"))
            _crate(3.05, 0.95, 0.72)
            _box(room_root, Vector3(0.78, 0.08, 0.46), Vector3(3.05, 0.77, 0.95), _mat_col(Color("6b4a26"), 0.9))
            _wall_deco(-1.25, 1.22, Color("c9a871"), 1.0, 0.72)
            _block(3.05, 0.95, 0.42, 0.42)
        "theron":
            # Banco, lanzas, escudo y yelmo.
            _box(room_root, Vector3(1.8, 0.12, 0.52), Vector3(3.05, 0.48, 1.45), _mat_tex("wood", Color("7a5236"), 1.0, 0.88))
            for sx in [-0.72, 0.72]:
                _box(room_root, Vector3(0.14, 0.46, 0.46), Vector3(3.05 + sx, 0.23, 1.45), wood_dark)
            for i in 2:
                _cyl(room_root, 0.025, 1.55, Vector3(3.55 + i * 0.16, 1.08, 1.62), Color("8a8f96"), Vector3(0.22, 0, 0.16 - i * 0.3))
                _cyl(room_root, 0.05, 0.16, Vector3(3.55 + i * 0.16, 1.86, 1.46), Color("c9ccd2"))
            _cyl(room_root, 0.34, 0.09, Vector3(1.27, 1.62, -ROOM_D * 0.5 + 0.15), accent.darkened(0.1), Vector3(PI * 0.5, 0, 0))
            _cyl(room_root, 0.11, 0.1, Vector3(1.27, 1.62, -ROOM_D * 0.5 + 0.21), Color("c9ccd2"), Vector3(PI * 0.5, 0, 0))
            _sphere(room_root, 0.12, 0.22, Vector3(top.x + 0.28, top.y + 0.11, top.z), Color("9aa0a8"))
            _cyl(room_root, 0.06, 0.14, Vector3(top.x - 0.25, top.y + 0.07, top.z + 0.1), Color("6a6f78"))
            _block(3.05, 1.45, 0.92, 0.3)
        "nyssara":
            # Caldero, viales brillantes y cristales.
            _cyl(room_root, 0.34, 0.42, Vector3(3.05, 0.21, 0.6), Color("2b2630"))
            _sphere(room_root, 0.35, 0.26, Vector3(3.05, 0.45, 0.6), Color("3a3342"))
            _cyl(room_root, 0.4, 0.07, Vector3(3.05, 0.66, 0.6), Color("1b181f"))
            _box(room_root, Vector3(0.18, 0.05, 0.07), Vector3(3.42, 0.28, 0.52), _mat_col(Color("1b181f"), 0.9))
            for i in 3:
                _cyl(room_root, 0.055, 0.18, Vector3(top.x - 0.42 + i * 0.16, top.y + 0.09, top.z - 0.18), Color("9a7cff"), Vector3.ZERO, 0.3)
                _sphere(room_root, 0.042, 0.08, Vector3(top.x - 0.42 + i * 0.16, top.y + 0.22, top.z - 0.18), Color("c9b3ff"), true)
            _box(room_root, Vector3(0.26, 0.34, 0.12), Vector3(top.x + 0.38, top.y + 0.17, top.z + 0.04), _mat_glow(Color("9a7cff"), 0.55))
            _wall_deco(-1.3, 1.22, Color("6d4a9a"), 0.46, 0.92)
            _block(3.05, 0.6, 0.42, 0.42)
        "lyria":
            # Cartas, sacas de correo y tintero.
            for i in 3:
                _box(room_root, Vector3(0.28, 0.022, 0.2), Vector3(top.x - 0.45 + i * 0.3, top.y + 0.02, top.z - 0.05 + (i % 2) * 0.16), _mat_col(Color("f2e6c8"), 0.95), 0.15 * (i - 1))
            # Pincel de tinta y tintero de piedra.
            _cyl(room_root, 0.055, 0.16, Vector3(top.x + 0.48, top.y + 0.08, top.z - 0.2), Color("253040"))
            _cyl(room_root, 0.022, 0.36, Vector3(top.x + 0.48, top.y + 0.20, top.z - 0.2), Color("8a5c38"), Vector3(0.22, 0, 0.15))
            _sphere(room_root, 0.035, 0.10, Vector3(top.x + 0.44, top.y + 0.10, top.z - 0.08), Color("16110f"))
            _sack(-1.95, 2.15, Color("9a8a6a"))
            _crate(-2.45, 2.22, 0.46)
            _box(room_root, Vector3(0.5, 0.42, 0.32), Vector3(-1.5, 0.21, 2.18), _mat_tex("wood", Color("8a5a3a"), 1.2, 0.88))
            _wall_deco(-1.3, 1.22, Color("e6d8b8"), 0.62, 0.44)
            _block(-1.95, 2.15, 0.72, 0.36)
        "hao":
            # Sacos, cestas y herramientas de labranza.
            _sack(3.05, 1.15, Color("b59a6a"))
            _sack(3.42, 1.38, Color("a88a5a"))
            _sack(2.82, 1.45, Color("c2a878"))
            _cyl(room_root, 0.28, 0.26, Vector3(top.x + 0.05, top.y + 0.13, top.z), Color("9a7a45"))
            _sphere(room_root, 0.1, 0.18, Vector3(top.x + 0.0, top.y + 0.29, top.z), Color("6f9a45"))
            _sphere(room_root, 0.09, 0.16, Vector3(top.x + 0.15, top.y + 0.27, top.z + 0.04), Color("d8a03a"))
            _cyl(room_root, 0.025, 1.45, Vector3(-1.1, 0.75, -2.95), Color("7a5a36"), Vector3(0.25, 0, 0.12))
            _box(room_root, Vector3(0.3, 0.08, 0.1), Vector3(-0.91, 1.46, -3.1), _mat_col(Color("8a8f96"), 0.6))
            _block(3.1, 1.3, 0.72, 0.42)
        "mei_tejedora":
            # Telar, madejas y rollos de tela.
            _box(room_root, Vector3(1.18, 1.72, 0.14), Vector3(3.25, 0.9, 1.4), wood_dark)
            for sx in [-0.52, 0.52]:
                _box(room_root, Vector3(0.12, 1.95, 0.12), Vector3(3.25 + sx, 0.98, 1.4), wood_dark)
            _box(room_root, Vector3(1.18, 0.12, 0.12), Vector3(3.25, 1.94, 1.4), wood_dark)
            for i in 5:
                _box(room_root, Vector3(0.045, 1.1, 0.045), Vector3(2.86 + i * 0.195, 1.28, 1.31), _mat_col([Color("d86a7a"), Color("e6c06a"), Color("6fae9a"), Color("8a7ad0"), Color("f2e6c8")][i], 0.85))
            _box(room_root, Vector3(1.04, 0.5, 0.08), Vector3(3.25, 1.05, 1.32), _mat_col(accent.lightened(0.12), 0.92))
            _cyl(room_root, 0.09, 0.62, Vector3(top.x - 0.35, top.y + 0.08, top.z + 0.04), Color("d86a7a"), Vector3(0, 0, PI * 0.5))
            _cyl(room_root, 0.08, 0.52, Vector3(top.x - 0.18, top.y + 0.08, top.z - 0.16), Color("6fae9a"), Vector3(0.25, 0.3, PI * 0.5))
            _sphere(room_root, 0.1, 0.18, Vector3(top.x + 0.4, top.y + 0.09, top.z + 0.08), Color("e6c06a"))
            _wall_deco(-1.3, 1.22, Color("b5566a"), 0.86, 0.62)
            _block(3.25, 1.4, 0.62, 0.3)
        "mei_abuela":
            # Silla china de herradura (圈椅), ovillos y tetera.
            _box(room_root, Vector3(0.62, 0.1, 0.58), Vector3(2.85, 0.48, 1.25), _mat_col(Color("7a2a20"), 0.58))
            _box(room_root, Vector3(0.62, 0.72, 0.1), Vector3(2.85, 0.86, 1.5), _mat_col(Color("8a2e20"), 0.58), 0.0)
            _box(room_root, Vector3(0.66, 0.06, 0.12), Vector3(2.85, 1.24, 1.5), _mat_col(Color("c9a25a"), 0.45), 0.0)
            for sx in [-0.30, 0.30]:
                _box(room_root, Vector3(0.08, 0.46, 0.08), Vector3(2.85 + sx, 0.24, 0.98), wood_dark)
                _box(room_root, Vector3(0.08, 0.7, 0.08), Vector3(2.85 + sx, 0.7, 1.46), wood_dark)
                _box(room_root, Vector3(0.07, 0.08, 0.72), Vector3(2.85 + sx, 0.04, 1.25), wood_dark)
                _box(room_root, Vector3(0.07, 0.06, 0.58), Vector3(2.85 + sx, 0.92, 0.94), _mat_col(Color("8a2e20"), 0.58))
            for i in 3:
                _sphere(room_root, 0.1, 0.18, Vector3(top.x - 0.32 + i * 0.24, top.y + 0.09, top.z), [Color("b5566a"), Color("8a6ac0"), Color("e6c06a")][i])
            _sphere(room_root, 0.18, 0.3, Vector3(top.x + 0.42, top.y + 0.15, top.z + 0.05), Color("d8c9a8"))
            _cyl(room_root, 0.04, 0.18, Vector3(top.x + 0.58, top.y + 0.2, top.z + 0.05), Color("d8c9a8"), Vector3(0, 0, -0.9))
            _cyl(room_root, 0.07, 0.1, Vector3(top.x + 0.26, top.y + 0.05, top.z - 0.16), Color("f2e6c8"))
            _wall_deco(-1.3, 1.22, Color("8a5a8a"), 0.9, 0.58)
            _block(2.85, 1.25, 0.42, 0.46)
        "lin":
            # Mesa familiar con cuencos y taburete extra.
            _stool(1.25, 0.42)
            for i in 3:
                _cyl(room_root, 0.14, 0.06, Vector3(top.x - 0.45 + i * 0.44, top.y + 0.03, top.z + 0.02), [Color("d8c9a8"), Color("8aa36f"), Color("c98a6a")][i])
            _sphere(room_root, 0.12, 0.2, Vector3(top.x + 0.02, top.y + 0.1, top.z - 0.22), Color("b58a5a"))
            _sack(-1.85, -2.7, Color("b59a6a"))
            _wall_deco(-1.3, 1.22, Color("56778f"), 1.0, 0.52)
        "wen":
            # Estantería de libros y pergaminos.
            _box(room_root, Vector3(0.08, 2.05, 1.85), Vector3(4.34, 1.25, 1.3), wood_dark)
            for sy in [0.42, 0.92, 1.42, 1.92]:
                _box(room_root, Vector3(0.36, 0.07, 1.8), Vector3(4.18, sy, 1.3), wood_dark)
            var bcols: Array = [Color("8a3f3f"), Color("3f5f8a"), Color("c9a25a"), Color("4f7a5a"), Color("6a4a8a"), Color("d8c9a8")]
            for row in 3:
                for i in 5:
                    _box(room_root, Vector3(0.24, 0.34, 0.12), Vector3(4.18, 0.62 + row * 0.5, 0.62 + i * 0.28), _mat_col(bcols[(i + row) % bcols.size()], 0.9))
            for i in 3:
                _cyl(room_root, 0.04, 0.34, Vector3(top.x - 0.42 + i * 0.22, top.y + 0.05, top.z + 0.12), Color("ecd7a2"), Vector3(0, 0, PI * 0.5))
            _box(room_root, Vector3(0.26, 0.04, 0.34), Vector3(top.x + 0.4, top.y + 0.02, top.z - 0.05), _mat_col(Color("ecd7a2"), 0.92))
            _block(4.18, 1.3, 0.24, 0.95)
        "bao":
            # Plantas, flores y regadera.
            _plant(3.65, 2.3, Color("8a5a3a"))
            _plant(-1.85, 2.35, Color("a05f3c"))
            for i in 3:
                _cyl(room_root, 0.09, 0.16, Vector3(top.x - 0.42 + i * 0.24, top.y + 0.08, top.z - 0.05), [Color("b5566a"), Color("c98a4a"), Color("d8c9a8")][i])
                _sphere(room_root, 0.08, 0.14, Vector3(top.x - 0.42 + i * 0.24, top.y + 0.23, top.z - 0.05), [Color("e8607a"), Color("f2c14e"), Color("f5f1e6")][i])
            _cyl(room_root, 0.14, 0.26, Vector3(top.x + 0.45, top.y + 0.13, top.z + 0.08), Color("6f9a9a"))
            _cyl(room_root, 0.025, 0.4, Vector3(top.x + 0.64, top.y + 0.22, top.z + 0.08), Color("6f9a9a"), Vector3(0, 0, -0.9))
            _sphere(room_root, 0.16, 0.28, Vector3(-1.75, 0.14, 1.85), Color("b59a6a"))
            _block(-1.85, 2.35, 0.3, 0.3)
        "chen":
            # Armadura, lanza y escudo.
            _box(room_root, Vector3(0.12, 1.75, 0.12), Vector3(2.95, 0.88, 1.45), wood_dark)
            _box(room_root, Vector3(0.7, 0.16, 0.08), Vector3(2.95, 1.6, 1.45), wood_dark)
            _box(room_root, Vector3(0.5, 0.56, 0.34), Vector3(2.95, 1.16, 1.45), _mat_col(Color("7a8088"), 0.55))
            _sphere(room_root, 0.17, 0.28, Vector3(2.95, 1.77, 1.45), Color("9aa0a8"))
            _cyl(room_root, 0.025, 1.7, Vector3(3.42, 0.9, 1.55), Color("7a5a36"), Vector3(0.18, 0, -0.28))
            _cyl(room_root, 0.34, 0.09, Vector3(1.27, 1.62, -ROOM_D * 0.5 + 0.15), accent.darkened(0.1), Vector3(PI * 0.5, 0, 0))
            _cyl(room_root, 0.1, 0.1, Vector3(1.27, 1.62, -ROOM_D * 0.5 + 0.21), Color("c9ccd2"), Vector3(PI * 0.5, 0, 0))
            _cyl(room_root, 0.06, 0.14, Vector3(top.x - 0.3, top.y + 0.07, top.z + 0.05), Color("6a6f78"))
            _block(2.95, 1.45, 0.42, 0.36)
        "pareja_puente":
            # Mesa de dos, banco y farolillo de mesa.
            _box(room_root, Vector3(1.75, 0.12, 0.5), Vector3(3.05, 0.47, 1.5), _mat_tex("wood", Color("7a5236"), 1.0, 0.88))
            for sx in [-0.7, 0.7]:
                _box(room_root, Vector3(0.14, 0.45, 0.44), Vector3(3.05 + sx, 0.225, 1.5), wood_dark)
            _cyl(room_root, 0.075, 0.11, Vector3(top.x - 0.34, top.y + 0.06, top.z), Color("f2e6c8"))
            _cyl(room_root, 0.075, 0.11, Vector3(top.x + 0.3, top.y + 0.06, top.z), Color("f2e6c8"))
            _sphere(room_root, 0.15, 0.24, Vector3(top.x, top.y + 0.12, top.z - 0.06), Color("d8c9a8"))
            _sphere(room_root, 0.11, 0.22, Vector3(top.x, top.y + 0.30, top.z + 0.24), Color("c23a2c"), true)
            _cyl(room_root, 0.06, 0.045, Vector3(top.x, top.y + 0.42, top.z + 0.24), Color("d9b56a"))
            _cyl(room_root, 0.02, 0.12, Vector3(top.x, top.y + 0.12, top.z + 0.24), Color("d9b56a"))
            _wall_deco(-1.3, 1.22, Color("4a6f8f"), 0.9, 0.6)
            _block(3.05, 1.5, 0.9, 0.3)
        "tienda_general":
            # Cajas, sacos, barril y género a granel.
            _crate(-1.85, -2.55, 0.62)
            _crate(-1.2, -2.68, 0.5)
            _sack(-2.35, 1.92, Color("b59a6a"))
            _sack(-1.78, 1.98, Color("a88a5a"))
            _barrel(2.95, 1.55)
            _cyl(room_root, 0.13, 0.26, Vector3(top.x - 0.42, top.y + 0.13, top.z + 0.1), Color("d8c9a8"))
            _cyl(room_root, 0.11, 0.22, Vector3(top.x + 0.02, top.y + 0.11, top.z + 0.16), Color("b5566a"))
            _sphere(room_root, 0.1, 0.14, Vector3(top.x + 0.4, top.y + 0.07, top.z - 0.02), Color("e8c46a"))
            _wall_deco(-1.3, 1.22, Color("b58a4a"), 1.0, 0.6)
            _block(-1.85, -2.55, 0.34, 0.34)
            _block(-1.2, -2.68, 0.28, 0.28)
            _block(2.95, 1.55, 0.3, 0.3)
        "herreria":
            # Yunque, barriles de temple y herramientas.
            _box(room_root, Vector3(0.28, 0.5, 0.26), Vector3(2.95, 0.26, 1.35), wood_dark)
            _box(room_root, Vector3(0.72, 0.2, 0.34), Vector3(2.95, 0.62, 1.35), _mat_col(Color("4a4f56"), 0.55))
            _box(room_root, Vector3(0.3, 0.16, 0.2), Vector3(3.05, 0.62, 1.35), _mat_col(Color("3f444a"), 0.55))
            _barrel(2.92, 2.3)
            _barrel(2.3, 2.48)
            _cyl(room_root, 0.03, 1.35, Vector3(top.x - 0.55, top.y + 0.06, top.z + 0.2), Color("7a8088"), Vector3(0, 0, PI * 0.5))
            _cyl(room_root, 0.05, 0.16, Vector3(top.x + 0.05, top.y + 0.08, top.z - 0.05), Color("6a6f78"))
            _box(room_root, Vector3(0.3, 0.05, 0.12), Vector3(top.x + 0.35, top.y + 0.03, top.z + 0.1), _mat_col(Color("9aa0a8"), 0.5))
            _wall_deco(-1.3, 1.22, Color("9a4b3a"), 1.0, 0.62)
            _block(2.95, 1.35, 0.42, 0.3)
            _block(2.92, 2.3, 0.3, 0.3)
            _block(2.3, 2.48, 0.3, 0.3)
        "botica":
            # Estantería de tarros, mortero y hierbas.
            _box(room_root, Vector3(1.15, 1.9, 0.1), Vector3(-1.65, 1.15, -ROOM_D * 0.5 + 0.2), wood_dark)
            for sy in [0.5, 0.95, 1.4, 1.85]:
                _box(room_root, Vector3(1.1, 0.06, 0.24), Vector3(-1.65, sy, -ROOM_D * 0.5 + 0.27), wood_dark)
            for i in 4:
                _cyl(room_root, 0.09, 0.22, Vector3(-2.05 + i * 0.24, 1.1, -ROOM_D * 0.5 + 0.3), [Color("7aa36f"), Color("b5566a"), Color("6f9a9a"), Color("d9a25a")][i])
                _sphere(room_root, 0.075, 0.12, Vector3(-2.05 + i * 0.24, 1.26, -ROOM_D * 0.5 + 0.3), Color("a88a5a"))
            _cyl(room_root, 0.16, 0.14, Vector3(top.x - 0.4, top.y + 0.07, top.z + 0.05), Color("d8c9a8"))
            _cyl(room_root, 0.04, 0.28, Vector3(top.x - 0.4, top.y + 0.2, top.z + 0.05), Color("8a6a4a"))
            for i in 2:
                _sphere(room_root, 0.06, 0.18, Vector3(top.x + 0.15 + i * 0.18, top.y + 0.16, top.z), [Color("7aa36f"), Color("c9a25a")][i], true)
            _sack(-2.3, 2.1, Color("8aa36f"))
            _block(-1.65, -ROOM_D * 0.5 + 0.28, 0.58, 0.16)
        "posada":
            # Cama extra, baúl y farolillo de cortesía.
            _box(room_root, Vector3(1.75, 0.4, 0.8), Vector3(-1.85, 0.22, -2.55), wood_dark)
            _box(room_root, Vector3(1.65, 0.14, 0.72), Vector3(-1.85, 0.47, -2.55), _mat_col(Color("8a5a8a"), 0.9))
            _box(room_root, Vector3(0.5, 0.16, 0.32), Vector3(-2.35, 0.6, -2.55), _mat_col(Color("f2e6c8"), 0.92))
            _crate(2.95, 1.4, 0.7)
            _sphere(room_root, 0.11, 0.2, Vector3(top.x, top.y + 0.12, top.z + 0.12), Color("f2c14e"), true)
            _cyl(room_root, 0.05, 0.05, Vector3(top.x, top.y + 0.25, top.z + 0.12), Color("8a6a4a"))
            _block(-1.85, -2.55, 0.88, 0.42)
            _block(2.95, 1.4, 0.38, 0.38)
        "banco":
            # Caja fuerte, monedas y libros de cuentas.
            _box(room_root, Vector3(0.85, 0.8, 0.62), Vector3(2.95, 0.42, 1.3), _mat_col(Color("4a4f56"), 0.5))
            _box(room_root, Vector3(0.72, 0.12, 0.5), Vector3(2.95, 0.86, 1.3), _mat_col(Color("5f666e"), 0.5))
            _cyl(room_root, 0.09, 0.12, Vector3(2.72, 0.62, 1.62), Color("d9b56a"), Vector3(PI * 0.5, 0, 0))
            _cyl(room_root, 0.03, 0.08, Vector3(2.95, 0.62, 1.64), Color("6a6f78"), Vector3(PI * 0.5, 0, 0))
            _cyl(room_root, 0.1, 0.05, Vector3(3.0, 0.95, 1.3), Color("e8c46a"), Vector3(0.2, 0, 0.2))
            _cyl(room_root, 0.1, 0.05, Vector3(3.16, 0.95, 1.38), Color("e8c46a"), Vector3(0.2, 0, 0.4))
            _box(room_root, Vector3(0.32, 0.05, 0.24), Vector3(top.x - 0.35, top.y + 0.025, top.z + 0.05), _mat_col(Color("8a3f3f"), 0.88))
            _box(room_root, Vector3(0.3, 0.04, 0.22), Vector3(top.x + 0.05, top.y + 0.02, top.z - 0.08), _mat_col(Color("3f5f8a"), 0.88))
            _wall_deco(-1.3, 1.22, Color("c9a25a"), 1.0, 0.62)
            _block(2.95, 1.3, 0.45, 0.34)
        "gremio":
            # Tablón de encargos, banco de espera y lanza de trofeo.
            _box(room_root, Vector3(1.5, 1.05, 0.08), Vector3(-1.55, 1.45, -ROOM_D * 0.5 + 0.18), wood_dark)
            _box(room_root, Vector3(1.3, 0.85, 0.03), Vector3(-1.55, 1.45, -ROOM_D * 0.5 + 0.23), _mat_col(Color("d8c9a8"), 0.92))
            var ncols: Array = [Color("ecd7a2"), Color("c98a6a"), Color("dfe4ea"), Color("b8d0b0")]
            var npos: Array = [Vector3(-1.86, 1.64, -ROOM_D * 0.5 + 0.26), Vector3(-1.54, 1.64, -ROOM_D * 0.5 + 0.26), Vector3(-1.86, 1.28, -ROOM_D * 0.5 + 0.26), Vector3(-1.54, 1.28, -ROOM_D * 0.5 + 0.26)]
            for i in 4:
                _box(room_root, Vector3(0.24, 0.28, 0.02), npos[i], _mat_col(ncols[i], 0.9))
            _box(room_root, Vector3(1.65, 0.12, 0.48), Vector3(2.95, 0.46, 1.45), wood_dark)
            for sx in [-0.68, 0.68]:
                _box(room_root, Vector3(0.14, 0.44, 0.42), Vector3(2.95 + sx, 0.22, 1.45), wood_dark)
            _cyl(room_root, 0.025, 1.45, Vector3(3.45, 0.76, 1.72), Color("8a8f96"), Vector3(0.18, 0, 0.2))
            _cyl(room_root, 0.05, 0.15, Vector3(3.45, 1.5, 1.59), Color("c9ccd2"))
            _block(-1.55, -ROOM_D * 0.5 + 0.2, 0.76, 0.14)
            _block(2.95, 1.45, 0.84, 0.28)
        "santuario":
            # Altar con velas, florero y planta ceremonial.
            _box(room_root, Vector3(1.3, 0.72, 0.6), Vector3(-1.6, 0.36, -2.86), _mat_col(Color("8a7a5a"), 0.82))
            _box(room_root, Vector3(1.45, 0.1, 0.72), Vector3(-1.6, 0.77, -2.86), _mat_col(Color("d8c9a8"), 0.72))
            for i in 3:
                _cyl(room_root, 0.05, 0.2, Vector3(-2.0 + i * 0.4, 0.92, -2.86), Color("f2e6c8"))
                _sphere(room_root, 0.045, 0.14, Vector3(-2.0 + i * 0.4, 1.08, -2.86), Color("ffd27a"), true)
            _cyl(room_root, 0.1, 0.2, Vector3(-1.6, 0.92, -2.86), Color("d9b56a"))
            _sphere(room_root, 0.09, 0.2, Vector3(-1.6, 1.1, -2.86), Color("9fd8e8"), true)
            _plant(-3.95, 2.3, Color("6a5acd"))
            _cyl(room_root, 0.09, 0.15, Vector3(top.x, top.y + 0.08, top.z), Color("f2e6c8"))
            _block(-1.6, -2.86, 0.72, 0.36)
        "panaderia":
            # Horno de ladrillo, pala y panes recién hechos.
            _box(room_root, Vector3(1.25, 1.15, 0.95), Vector3(2.85, 0.57, 1.55), _mat_col(Color("9a6a4a"), 0.88))
            _box(room_root, Vector3(0.8, 0.5, 0.08), Vector3(2.85, 0.52, 1.05), _mat_col(Color("3f2a20"), 0.95))
            _box(room_root, Vector3(1.2, 0.1, 0.9), Vector3(2.85, 1.18, 1.55), _mat_col(Color("7a5a46"), 0.88))
            _cyl(room_root, 0.28, 0.08, Vector3(2.85, 0.8, 1.2), Color("ffb35c"), Vector3(PI * 0.5, 0, 0), 0.4)
            _box(room_root, Vector3(0.9, 0.07, 0.7), Vector3(top.x, top.y + 0.035, top.z), _mat_col(Color("b58a5a"), 0.9))
            for i in 3:
                _sphere(room_root, 0.13, 0.22, Vector3(top.x - 0.28 + i * 0.28, top.y + 0.15, top.z + 0.04), Color("d9a25a"))
            _sack(-1.95, 2.1, Color("e2d2b4"))
            _sack(-2.45, 2.2, Color("d8c9a8"))
            _block(2.85, 1.55, 0.66, 0.5)
        "taberna":
            # Barriles de sidra, taburete extra y jarras.
            _barrel(-1.8, -2.45)
            _barrel(-1.15, -2.55)
            _box(room_root, Vector3(0.9, 0.5, 0.1), Vector3(-1.45, 0.75, -2.75), wood_dark)
            _stool(1.25, 0.46)
            _cyl(room_root, 0.09, 0.24, Vector3(top.x - 0.35, top.y + 0.12, top.z), Color("8a8f96"))
            _cyl(room_root, 0.09, 0.24, Vector3(top.x + 0.05, top.y + 0.12, top.z + 0.1), Color("8a8f96"))
            _cyl(room_root, 0.07, 0.2, Vector3(top.x + 0.4, top.y + 0.1, top.z - 0.06), Color("c9a25a"))
            _block(-1.8, -2.45, 0.32, 0.3)
            _block(-1.15, -2.55, 0.32, 0.3)
        "casa_te":
            # Mesa baja de té, tetera y cojines.
            _box(room_root, Vector3(0.95, 0.3, 0.72), Vector3(-1.85, 0.16, -1.95), wood_dark)
            _box(room_root, Vector3(1.05, 0.07, 0.82), Vector3(-1.85, 0.33, -1.95), _mat_col(Color("7a3f2a"), 0.82))
            _sphere(room_root, 0.16, 0.26, Vector3(-1.85, 0.5, -1.95), Color("d8c9a8"))
            _cyl(room_root, 0.04, 0.18, Vector3(-1.64, 0.56, -1.95), Color("d9b56a"), Vector3(0, 0, -0.9))
            for i in 3:
                _cyl(room_root, 0.055, 0.07, Vector3(-2.12 + i * 0.24, 0.4, -1.78), Color("f2e6c8"))
            _box(room_root, Vector3(0.42, 0.14, 0.42), Vector3(-2.75, 0.1, -1.55), _mat_col(Color("b5566a"), 0.9))
            _box(room_root, Vector3(0.42, 0.14, 0.42), Vector3(-2.55, 0.1, -1.15), _mat_col(Color("4f8f8a"), 0.9))
            _block(-1.85, -1.95, 0.55, 0.44)
        "casa_kaelen":
            # Baúl de viaje, mapas enrollados y recuerdo luminoso.
            _crate(2.95, 1.25, 0.78)
            _box(room_root, Vector3(0.84, 0.1, 0.5), Vector3(2.95, 0.82, 1.25), _mat_col(Color("6b4a26"), 0.9))
            _box(room_root, Vector3(0.6, 0.06, 0.42), Vector3(2.95, 0.9, 1.25), _mat_col(Color("4a6f8f"), 0.88))
            _cyl(room_root, 0.065, 0.64, Vector3(top.x - 0.45, top.y + 0.06, top.z - 0.12), Color("d8c08a"), Vector3(0, 0, PI * 0.5))
            _cyl(room_root, 0.06, 0.58, Vector3(top.x - 0.38, top.y + 0.06, top.z + 0.1), Color("c9a871"), Vector3(0, 0.35, PI * 0.5))
            _sphere(room_root, 0.1, 0.2, Vector3(top.x + 0.35, top.y + 0.1, top.z + 0.04), Color("6f9a9a"), true)
            _plant(-3.95, 2.35, Color("8a6a3f"))
            _wall_deco(-1.3, 1.22, Color("8a6a3f"), 1.0, 0.66)
            _block(2.95, 1.25, 0.42, 0.42)
        _:
            pass


# ---------- Palacio de Valdoria: salón del trono de lujo ----------

func _apply_env_defaults() -> void:
    env.background_color = Color("130f19")
    env.ambient_light_color = Color("efd9b8")
    env.ambient_light_energy = 0.62
    env.glow_intensity = 0.34
    sun.light_color = Color("ffe6c2")
    sun.light_energy = 0.62
    fill_light.light_color = Color("ffe1b6")
    fill_light.light_energy = 0.66


func _apply_palace_env() -> void:
    env.background_color = Color("1a100c")
    env.ambient_light_color = Color("f0cf98")
    env.ambient_light_energy = 0.58
    env.glow_intensity = 0.40
    sun.light_color = Color("ffdca0")
    sun.light_energy = 0.60
    fill_light.light_color = Color("ffcf85")
    fill_light.light_energy = 0.70


func _palace_column(parent: Node3D, base: Vector3, red_col: Color, gold_col: Color, base_col: Color, height: float = 2.20) -> void:
    # Columna imperial: basa de mármol, fuste rojo lacado con aros y dragón en espiral dorado,
    # capitel dorado y bloque de ménsulas (斗拱) escalonado.
    _cyl(parent, 0.27, 0.16, base + Vector3(0.0, 0.08, 0.0), base_col)
    _cyl(parent, 0.21, 0.12, base + Vector3(0.0, 0.22, 0.0), gold_col)
    _cyl(parent, 0.15, height, base + Vector3(0.0, 0.26 + height * 0.5, 0.0), red_col)
    for gy in [0.62, 1.36, 2.10]:
        _cyl(parent, 0.17, 0.09, base + Vector3(0.0, float(gy), 0.0), gold_col)
    for k in 10:
        var ang: float = float(k) * 0.85
        var sy: float = 0.50 + float(k) * 0.20
        _sphere(parent, 0.05, 0.10, base + Vector3(cos(ang) * 0.17, sy, sin(ang) * 0.17), Color("f0cf7a"))
    var top: float = 0.26 + height
    _cyl(parent, 0.21, 0.14, base + Vector3(0.0, top + 0.05, 0.0), gold_col)
    _box(parent, Vector3(0.62, 0.12, 0.62), base + Vector3(0.0, top + 0.17, 0.0), _mat_col(red_col, 0.5))
    _box(parent, Vector3(0.92, 0.10, 0.92), base + Vector3(0.0, top + 0.28, 0.0), _mat_col(gold_col, 0.4))
    _box(parent, Vector3(0.54, 0.12, 0.54), base + Vector3(0.0, top + 0.38, 0.0), _mat_col(Color("2f5a66"), 0.5))
    _box(parent, Vector3(0.94, 0.04, 0.94), base + Vector3(0.0, top + 0.45, 0.0), _mat_col(Color("7a1f16"), 0.55))


func _build_palace_room(exit_text: String) -> void:
    # Salón del trono (金銮殿): mármol dorado, paredes rojas con ventanas de celosía,
    # columnas imperiales, alfombra con medallón, estrado con trono dorado y dosel de
    # pantalla con dragón, abanicos ceremoniales, incensarios, tesoros y farolillos rojos.
    var wall_red := _mat_col(Color("6e1c15"), 0.56)
    var red_lac := _mat_col(Color("a62a1d"), 0.5)
    var red_deep := _mat_col(Color("7a1f16"), 0.58)
    var gold := _mat_col(Color("d9b56a"), 0.38)
    var gold_bright := _mat_col(Color("f0cf7a"), 0.3)
    var gold_dark := _mat_col(Color("9a7434"), 0.5)
    var lacquer := _mat_col(Color("5a1a14"), 0.42)
    var cream := _mat_tex("plaster", Color("e9d3a2"), 0.44, 0.86)
    var marble := _mat_tex("stone", Color("e2d8be"), 0.62, 0.72)
    var marble_warm := _mat_tex("stone", Color("cdbb92"), 0.62, 0.74)
    var teal := _mat_col(Color("1f3a44"), 0.62)
    # Suelo de baldosas de mármol veteado con cenefa oscura.
    _box(room_root, Vector3(ROOM_W + 0.5, 0.22, ROOM_D + 0.5), Vector3(0.0, -0.13, 0.0), _mat_col(Color("2a1a12"), 0.86))
    for ix in 8:
        for iz in 6:
            var tx: float = -3.92 + float(ix) * 1.12
            var tz: float = -2.70 + float(iz) * 1.08
            _box(room_root, Vector3(1.08, 0.04, 1.04), Vector3(tx, -0.02, tz), marble if (ix + iz) % 2 == 0 else marble_warm)
    # Paredes: fondo rojo lacado, laterales dorados, zócalo rojo y cornisa con filete de oro.
    _box(room_root, Vector3(ROOM_W + 0.5, 3.05, 0.24), Vector3(0.0, 1.525, -ROOM_D * 0.5 - 0.12), wall_red)
    _box(room_root, Vector3(0.24, 3.05, ROOM_D + 0.5), Vector3(-ROOM_W * 0.5 - 0.12, 1.525, 0.0), cream)
    _box(room_root, Vector3(0.24, 3.05, ROOM_D + 0.5), Vector3(ROOM_W * 0.5 + 0.12, 1.525, 0.0), cream)
    for sx in [-1.0, 1.0]:
        _box(room_root, Vector3(0.07, 1.02, ROOM_D + 0.42), Vector3(float(sx) * (ROOM_W * 0.5 - 0.035), 0.51, 0.0), red_lac)
        _box(room_root, Vector3(0.09, 0.10, ROOM_D + 0.44), Vector3(float(sx) * (ROOM_W * 0.5 - 0.045), 1.05, 0.0), gold)
        _box(room_root, Vector3(0.09, 0.13, ROOM_D + 0.44), Vector3(float(sx) * (ROOM_W * 0.5 - 0.045), 2.86, 0.0), red_deep)
        _box(room_root, Vector3(0.10, 0.06, ROOM_D + 0.44), Vector3(float(sx) * (ROOM_W * 0.5 - 0.05), 2.77, 0.0), gold)
    _box(room_root, Vector3(ROOM_W + 0.42, 1.02, 0.07), Vector3(0.0, 0.51, -ROOM_D * 0.5 + 0.035), red_lac)
    _box(room_root, Vector3(ROOM_W + 0.44, 0.10, 0.09), Vector3(0.0, 1.05, -ROOM_D * 0.5 + 0.045), gold)
    _box(room_root, Vector3(ROOM_W + 0.42, 0.16, 0.16), Vector3(0.0, 2.92, -ROOM_D * 0.5 + 0.09), red_deep)
    _box(room_root, Vector3(ROOM_W + 0.46, 0.08, 0.18), Vector3(0.0, 2.82, -ROOM_D * 0.5 + 0.10), gold)
    # Ventanas de celosía cálida en las paredes laterales.
    for sx in [-1.0, 1.0]:
        for wz in [-0.45, 1.35]:
            var wzf: float = float(wz)
            _box(room_root, Vector3(0.10, 1.62, 1.32), Vector3(float(sx) * 4.40, 1.76, wzf), red_deep)
            _box(room_root, Vector3(0.05, 1.36, 1.08), Vector3(float(sx) * 4.34, 1.76, wzf), _mat_glow(Color("ffd489"), 0.95))
            for bz in [-0.36, 0.0, 0.36]:
                _box(room_root, Vector3(0.05, 1.38, 0.05), Vector3(float(sx) * 4.30, 1.76, wzf + float(bz)), _mat_col(Color("3f261c"), 0.86))
            for by in [-0.45, 0.0, 0.45]:
                _box(room_root, Vector3(0.05, 0.05, 1.10), Vector3(float(sx) * 4.30, 1.76 + float(by), wzf), _mat_col(Color("3f261c"), 0.86))
            _box(room_root, Vector3(0.16, 0.10, 1.48), Vector3(float(sx) * 4.34, 1.00, wzf), gold)
    # Columnas: cuatro adosadas al fondo y cuatro exentas flanqueando el pasillo central.
    var columnas := Node3D.new()
    columnas.name = "Columnas"
    room_root.add_child(columnas)
    for cx in [-4.15, -2.25, 2.25, 4.15]:
        _palace_column(columnas, Vector3(float(cx), 0.0, -ROOM_D * 0.5 + 0.20), Color("a62a1d"), Color("d9b56a"), Color("d8cdb2"))
    for cx in [-2.85, 2.85]:
        for cz in [0.55, 1.95]:
            _palace_column(columnas, Vector3(float(cx), 0.0, float(cz)), Color("a62a1d"), Color("d9b56a"), Color("d8cdb2"))
            _block(float(cx), float(cz), 0.18, 0.18)
    # Placa del salón sobre la pantalla del trono.
    _box(room_root, Vector3(2.10, 0.44, 0.10), Vector3(0.0, 2.68, -ROOM_D * 0.5 + 0.055), _mat_col(Color("17262b"), 0.72))
    _box(room_root, Vector3(2.20, 0.07, 0.12), Vector3(0.0, 2.90, -ROOM_D * 0.5 + 0.07), gold)
    _box(room_root, Vector3(2.20, 0.07, 0.12), Vector3(0.0, 2.46, -ROOM_D * 0.5 + 0.07), gold)
    _label(room_root, "Salón del Trono", Vector3(0.0, 2.68, -ROOM_D * 0.5 + 0.13), 30, 0.0042, Color("ffe6b8"))
    # Pantalla tríptica tras el trono: dragón dorado, sol naciente, grullas y nubes.
    var pantalla := Node3D.new()
    pantalla.name = "PantallaDragon"
    room_root.add_child(pantalla)
    var screen_z: float = -ROOM_D * 0.5 + 0.12
    _box(pantalla, Vector3(3.72, 1.96, 0.10), Vector3(0.0, 1.44, screen_z), gold)
    _box(pantalla, Vector3(3.54, 1.80, 0.08), Vector3(0.0, 1.44, screen_z + 0.05), _mat_col(Color("162c33"), 0.72))
    for px in [-1.17, 0.0, 1.17]:
        var pxv: float = float(px)
        _box(pantalla, Vector3(1.06, 1.62, 0.05), Vector3(pxv, 1.44, screen_z + 0.09), red_deep)
        _box(pantalla, Vector3(0.92, 1.48, 0.04), Vector3(pxv, 1.44, screen_z + 0.12), teal)
    _cyl(pantalla, 0.18, 0.05, Vector3(0.0, 2.00, screen_z + 0.15), Color("f0cf7a"), Vector3(PI * 0.5, 0.0, 0.0))
    var dragon_pts: Array = [
        Vector3(-0.34, 0.84, 0.0), Vector3(-0.20, 0.94, 0.0), Vector3(-0.04, 0.98, 0.0),
        Vector3(0.12, 1.06, 0.0), Vector3(0.24, 1.20, 0.0), Vector3(0.20, 1.34, 0.0),
        Vector3(0.06, 1.42, 0.0), Vector3(-0.10, 1.38, 0.0), Vector3(-0.20, 1.50, 0.0),
        Vector3(-0.08, 1.64, 0.0), Vector3(0.10, 1.68, 0.0), Vector3(0.24, 1.74, 0.0),
    ]
    for dp: Vector3 in dragon_pts:
        _sphere(pantalla, 0.055, 0.11, Vector3(dp.x, dp.y, screen_z + 0.17), Color("f0cf7a"))
    _sphere(pantalla, 0.085, 0.16, Vector3(0.27, 1.84, screen_z + 0.17), Color("f0cf7a"))
    _cyl(pantalla, 0.022, 0.18, Vector3(0.36, 1.97, screen_z + 0.17), Color("d9b56a"), Vector3(0.0, 0.0, -0.5))
    _cyl(pantalla, 0.022, 0.18, Vector3(0.20, 1.97, screen_z + 0.17), Color("d9b56a"), Vector3(0.0, 0.0, 0.5))
    _sphere(pantalla, 0.05, 0.09, Vector3(-0.40, 1.86, screen_z + 0.17), Color("f0cf7a"))
    for sx in [-1.0, 1.0]:
        var sxf: float = float(sx)
        var cx: float = sxf * 1.17
        _sphere(pantalla, 0.09, 0.18, Vector3(cx - 0.10 * sxf, 1.62, screen_z + 0.17), Color("f2e6c8"))
        _cyl(pantalla, 0.02, 0.30, Vector3(cx + 0.02 * sxf, 1.80, screen_z + 0.17), Color("f2e6c8"), Vector3(0.0, 0.0, -0.5 * sxf))
        _sphere(pantalla, 0.045, 0.09, Vector3(cx + 0.10 * sxf, 1.95, screen_z + 0.17), Color("b3261c"))
        for k in 3:
            _sphere(pantalla, 0.06, 0.11, Vector3(cx - 0.26 + float(k) * 0.26, 1.12 + 0.05 * float(k % 2), screen_z + 0.17), Color("d9b56a"))
        _cyl(pantalla, 0.07, 0.03, Vector3(cx, 1.06, screen_z + 0.16), Color("f0cf7a"), Vector3(PI * 0.5, 0.0, 0.0))
    # Estrado de mármol de dos alturas, trono dorado y abanicos ceremoniales.
    var trono := Node3D.new()
    trono.name = "Trono"
    room_root.add_child(trono)
    _box(trono, Vector3(4.40, 0.18, 1.86), Vector3(0.0, 0.09, -1.90), marble)
    _box(trono, Vector3(4.46, 0.05, 1.90), Vector3(0.0, 0.185, -1.90), gold)
    _box(trono, Vector3(3.60, 0.18, 1.50), Vector3(0.0, 0.27, -2.05), marble)
    _box(trono, Vector3(3.66, 0.05, 1.54), Vector3(0.0, 0.365, -2.05), gold)
    _box(trono, Vector3(1.50, 0.14, 0.30), Vector3(0.0, 0.08, -0.86), marble)
    _box(trono, Vector3(1.54, 0.04, 0.34), Vector3(0.0, 0.16, -0.86), gold)
    _block(0.0, -1.85, 2.22, 1.12)
    var ty: float = 0.36
    _box(trono, Vector3(1.36, 0.30, 0.88), Vector3(0.0, ty + 0.15, -2.04), gold_dark)
    _box(trono, Vector3(1.42, 0.06, 0.94), Vector3(0.0, ty + 0.32, -2.04), gold)
    _box(trono, Vector3(1.02, 0.10, 0.64), Vector3(0.0, ty + 0.40, -2.00), _mat_col(Color("b3261c"), 0.62))
    for sx in [-1.0, 1.0]:
        var sxf: float = float(sx)
        _box(trono, Vector3(0.13, 0.36, 0.76), Vector3(sxf * 0.57, ty + 0.52, -2.02), gold)
        _sphere(trono, 0.10, 0.18, Vector3(sxf * 0.57, ty + 0.74, -1.68), Color("f0cf7a"))
        _box(trono, Vector3(0.10, 0.72, 0.10), Vector3(sxf * 0.48, ty + 0.92, -2.44), gold_dark)
    _box(trono, Vector3(1.22, 1.38, 0.14), Vector3(0.0, ty + 1.03, -2.46), gold)
    _box(trono, Vector3(0.96, 1.10, 0.06), Vector3(0.0, ty + 1.02, -2.38), red_deep)
    _sphere(trono, 0.20, 0.40, Vector3(0.0, ty + 1.16, -2.33), Color("f0cf7a"))
    for sx in [-1.0, 1.0]:
        var sxf: float = float(sx)
        _sphere(trono, 0.10, 0.18, Vector3(sxf * 0.42, ty + 1.78, -2.46), Color("f0cf7a"))
        _cyl(trono, 0.032, 0.32, Vector3(sxf * 0.62, ty + 1.86, -2.46), Color("f0cf7a"), Vector3(0.0, 0.0, sxf * 0.5))
    _sphere(trono, 0.13, 0.24, Vector3(0.0, ty + 1.84, -2.46), Color("f0cf7a"))
    _box(trono, Vector3(0.86, 0.14, 0.30), Vector3(0.0, ty + 0.07, -1.50), gold_dark)
    _box(trono, Vector3(0.90, 0.04, 0.34), Vector3(0.0, ty + 0.16, -1.50), gold)
    for sx in [-1.0, 1.0]:
        var fx: float = float(sx) * 1.95
        _cyl(trono, 0.035, 2.50, Vector3(fx, 1.25, -2.55), Color("9a7434"))
        _cyl(trono, 0.40, 0.06, Vector3(fx, 2.22, -2.55), Color("7a1f16"), Vector3(PI * 0.5, 0.0, 0.0))
        _cyl(trono, 0.32, 0.05, Vector3(fx, 2.22, -2.50), Color("d9b56a"), Vector3(PI * 0.5, 0.0, 0.0))
        _cyl(trono, 0.24, 0.05, Vector3(fx, 2.22, -2.45), Color("b3261c"), Vector3(PI * 0.5, 0.0, 0.0))
    # Incensarios dorados de tres patas con brasas (luz parpadeante) a los lados del estrado.
    fire_mat = _mat_glow(Color("ff9a45"), 1.65)
    for sx in [-1.0, 1.0]:
        var cx2: float = float(sx) * 2.55
        for k in 3:
            var ang2: float = float(k) * TAU / 3.0 + 0.5
            _cyl(room_root, 0.05, 0.42, Vector3(cx2 + cos(ang2) * 0.17, 0.21, -0.70 + sin(ang2) * 0.17), Color("8a6a2e"))
        _sphere(room_root, 0.27, 0.36, Vector3(cx2, 0.55, -0.70), Color("b08a3e"))
        _cyl(room_root, 0.30, 0.07, Vector3(cx2, 0.72, -0.70), Color("d9b56a"))
        _box(room_root, Vector3(0.22, 0.05, 0.22), Vector3(cx2, 0.75, -0.70), fire_mat)
        _sphere(room_root, 0.22, 0.22, Vector3(cx2, 0.88, -0.70), Color("d9b56a"))
        _sphere(room_root, 0.06, 0.14, Vector3(cx2, 1.02, -0.70), Color("f0cf7a"))
        for hx in [-1.0, 1.0]:
            _cyl(room_root, 0.025, 0.20, Vector3(cx2 + float(hx) * 0.31, 0.82, -0.70), Color("d9b56a"), Vector3(0.0, 0.0, float(hx) * 0.5))
        _block(cx2, -0.70, 0.32, 0.32)
    fire_light = OmniLight3D.new()
    fire_light.position = Vector3(0.0, 1.15, -0.35)
    fire_light.light_color = Color("ffbf70")
    fire_light.light_energy = 1.05
    fire_light.omni_range = 7.5
    fire_light.omni_attenuation = 1.2
    room_root.add_child(fire_light)
    # Alfombra imperial desde la salida hasta el estrado, con medallón y nubes doradas.
    var alfombra := Node3D.new()
    alfombra.name = "AlfombraImperial"
    room_root.add_child(alfombra)
    _box(alfombra, Vector3(2.10, 0.022, 3.05), Vector3(0.0, 0.012, 0.60), gold_dark)
    _box(alfombra, Vector3(1.92, 0.026, 2.87), Vector3(0.0, 0.017, 0.60), _mat_col(Color("b3261c"), 0.92))
    _box(alfombra, Vector3(1.70, 0.030, 2.65), Vector3(0.0, 0.022, 0.60), gold)
    _box(alfombra, Vector3(1.50, 0.034, 2.45), Vector3(0.0, 0.027, 0.60), _mat_col(Color("7a1f16"), 0.95))
    _box(alfombra, Vector3(1.16, 0.038, 2.10), Vector3(0.0, 0.031, 0.60), _mat_col(Color("a62a1d"), 0.95))
    _cyl(alfombra, 0.44, 0.03, Vector3(0.0, 0.052, 0.55), Color("d9b56a"))
    _cyl(alfombra, 0.34, 0.03, Vector3(0.0, 0.056, 0.55), Color("7a1f16"))
    _cyl(alfombra, 0.18, 0.035, Vector3(0.0, 0.060, 0.55), Color("f0cf7a"))
    for sx in [-1.0, 1.0]:
        for cz in [0.14, 0.96]:
            _sphere(alfombra, 0.055, 0.10, Vector3(float(sx) * 0.42, 0.058, float(cz)), Color("f0cf7a"))
    # Consolas lacadas con tesoros, jarrones de porcelana y cofres.
    var tesoros := Node3D.new()
    tesoros.name = "Tesoros"
    room_root.add_child(tesoros)
    for sx in [-1.0, 1.0]:
        var sxf: float = float(sx)
        var tx: float = sxf * 4.04
        _box(tesoros, Vector3(0.56, 0.86, 1.55), Vector3(tx, 0.43, 0.65), lacquer)
        _box(tesoros, Vector3(0.62, 0.08, 1.63), Vector3(tx, 0.90, 0.65), gold)
        _box(tesoros, Vector3(0.05, 0.62, 0.72), Vector3(sxf * 3.74, 0.50, 0.65), _mat_col(Color("b3261c"), 0.8))
        for tz in [0.0, 1.30]:
            _box(tesoros, Vector3(0.58, 0.10, 0.07), Vector3(tx, 0.82, float(tz)), gold)
        _box(tesoros, Vector3(0.06, 0.14, 1.44), Vector3(sxf * 3.74, 0.20, 0.65), gold_dark)
        _box(tesoros, Vector3(0.06, 0.07, 1.44), Vector3(sxf * 3.735, 0.77, 0.65), gold)
        for dz2 in [0.30, 0.65, 1.00]:
            _box(tesoros, Vector3(0.05, 0.28, 0.26), Vector3(sxf * 3.70, 0.52, float(dz2)), _mat_col(Color("7a1f16"), 0.62))
            _sphere(tesoros, 0.035, 0.07, Vector3(sxf * 3.66, 0.52, float(dz2)), Color("f0cf7a"))
        _block(tx, 0.65, 0.36, 0.84)
    _sphere(tesoros, 0.14, 0.40, Vector3(-4.02, 1.14, 0.30), Color("e8ecec"))
    _cyl(tesoros, 0.055, 0.14, Vector3(-4.02, 1.38, 0.30), Color("3a5a8a"))
    _cyl(tesoros, 0.075, 0.05, Vector3(-4.02, 1.46, 0.30), Color("d9b56a"))
    _cyl(tesoros, 0.22, 0.04, Vector3(-4.02, 0.96, 0.98), Color("d9b56a"))
    _sphere(tesoros, 0.10, 0.16, Vector3(-4.02, 1.06, 0.90), Color("f0cf7a"))
    _sphere(tesoros, 0.09, 0.14, Vector3(-4.02, 1.05, 1.08), Color("f0cf7a"))
    _sphere(tesoros, 0.14, 0.40, Vector3(4.02, 1.14, 0.28), Color("a62a1d"))
    _cyl(tesoros, 0.055, 0.14, Vector3(4.02, 1.38, 0.28), Color("d9b56a"))
    _box(tesoros, Vector3(0.34, 0.22, 0.46), Vector3(4.02, 1.03, 0.86), _mat_col(Color("7a1f16"), 0.5))
    _box(tesoros, Vector3(0.36, 0.05, 0.48), Vector3(4.02, 1.15, 0.86), gold)
    _sphere(tesoros, 0.10, 0.15, Vector3(4.02, 1.01, 1.18), Color("f0cf7a"))
    _sphere(tesoros, 0.085, 0.13, Vector3(4.02, 1.08, 1.26), Color("f0cf7a"))
    # Grandes jarrones en las esquinas delanteras.
    for sx in [-1.0, 1.0]:
        var sxf: float = float(sx)
        var vx: float = sxf * 3.68
        _sphere(tesoros, 0.24, 0.62, Vector3(vx, 0.46, 2.42), Color("e8ecec"))
        _cyl(tesoros, 0.10, 0.26, Vector3(vx, 0.86, 2.42), Color("3a5a8a") if sxf < 0.0 else Color("a62a1d"))
        _cyl(tesoros, 0.13, 0.07, Vector3(vx, 1.01, 2.42), Color("d9b56a"))
        _block(vx, 2.42, 0.28, 0.28)
    # Farolillos rojos colgantes y luces cálidas de refuerzo.
    _hanging_lantern(Vector3(-2.05, 2.30, 1.30), 0.95, Color("c23a2c"))
    _hanging_lantern(Vector3(2.05, 2.30, 1.30), 0.95, Color("c23a2c"))
    _hanging_lantern(Vector3(-2.05, 2.34, -0.25), 0.95, Color("c23a2c"))
    _hanging_lantern(Vector3(2.05, 2.34, -0.25), 0.95, Color("c23a2c"))
    _hanging_lantern(Vector3(-1.20, 2.42, -1.35), 0.88, Color("c23a2c"))
    _hanging_lantern(Vector3(1.20, 2.42, -1.35), 0.88, Color("c23a2c"))
    for lx in [-2.05, 2.05]:
        var gl := OmniLight3D.new()
        gl.position = Vector3(float(lx), 2.10, 0.45)
        gl.light_color = Color("ffcf87")
        gl.light_energy = 0.42
        gl.omni_range = 5.5
        gl.omni_attenuation = 1.2
        room_root.add_child(gl)
    # Pared frontal baja en corte con hueco para la puerta y remates dorados.
    for sx in [-1.0, 1.0]:
        var sxf: float = float(sx)
        _box(room_root, Vector3(3.50, 0.44, 0.22), Vector3(sxf * 2.68, 0.22, ROOM_D * 0.5 + 0.14), wall_red)
        _box(room_root, Vector3(3.56, 0.09, 0.26), Vector3(sxf * 2.68, 0.47, ROOM_D * 0.5 + 0.14), gold)
        _box(room_root, Vector3(0.18, 0.86, 0.20), Vector3(sxf * 0.95, 0.43, ROOM_D * 0.5 + 0.14), red_lac)
        _sphere(room_root, 0.10, 0.18, Vector3(sxf * 0.95, 0.95, ROOM_D * 0.5 + 0.14), Color("ffd27a"), true)
    # Alfombra de salida roja y dorada con rótulo.
    exit_marker = Node3D.new()
    exit_marker.name = "Salida"
    exit_marker.position = Vector3(0.0, 0.075, 2.72)
    room_root.add_child(exit_marker)
    _box(exit_marker, Vector3(1.86, 0.035, 1.12), Vector3.ZERO, _mat_glow(Color("ca9c52"), 0.15))
    _box(exit_marker, Vector3(1.66, 0.040, 0.92), Vector3(0.0, 0.006, 0.0), _mat_col(Color("b3261c"), 0.85))
    _box(exit_marker, Vector3(1.44, 0.045, 0.70), Vector3(0.0, 0.012, 0.0), red_deep)
    exit_label = _label(exit_marker, exit_text, Vector3(0.0, 0.82, 0.12), 30, 0.0066, Color("fff0c8"))


# ---------- movimiento e interacción ----------

func tick(delta: float, input_dir: Vector2, running: bool = false) -> void:
    _t += delta
    if fire_light != null:
        fire_light.light_energy = 1.25 + 0.22 * sin(_t * 8.0) + 0.12 * sin(_t * 17.0)
    if fire_mat != null:
        fire_mat.emission_energy_multiplier = 1.65 + 0.18 * sin(_t * 11.0)
    if input_dir.length_squared() > 0.0001:
        var d: Vector2 = input_dir.normalized()
        facing = _facing_from(d)
        motion = "run" if running else "walk"
        var speed: float = RUN_SPEED if running else WALK_SPEED
        var step: float = speed * delta
        _move_by(Vector2(d.x * step, 0.0))
        _move_by(Vector2(0.0, d.y * step))
    else:
        motion = "idle"
    _sync_player(delta)


func _move_by(v: Vector2) -> void:
    if v == Vector2.ZERO:
        return
    var nxt: Vector2 = player_pos + v
    if _blocked_at(nxt):
        return
    player_pos = nxt


func _blocked_at(p: Vector2) -> bool:
    if p.x < -HALF_X or p.x > HALF_X or p.y < MIN_Z or p.y > MAX_Z:
        return true
    for b in blockers:
        var c: Vector2 = b["c"]
        var h: Vector2 = b["h"]
        if absf(p.x - c.x) < h.x + PLAYER_RADIUS and absf(p.y - c.y) < h.y + PLAYER_RADIUS:
            return true
    return false


func _facing_from(d: Vector2) -> int:
    return posmod(int(round(atan2(d.x, d.y) / (PI / 4.0))), 8)


func _sync_player(_delta: float = 0.0) -> void:
    if player_node != null and is_instance_valid(player_node):
        player_node.position = Vector3(player_pos.x, 0.0, player_pos.y)
    if player_sprite != null and is_instance_valid(player_sprite):
        var want := "%s_%d" % [motion, facing]
        if player_sprite.animation != want or not player_sprite.is_playing():
            player_sprite.play(want)


func near_exit() -> bool:
    return player_pos.distance_to(EXIT_POS) <= EXIT_RADIUS


func resident_distance(npc_id: String) -> float:
    if not resident_nodes.has(npc_id):
        return INF
    var e: Dictionary = resident_nodes[npc_id]
    if not bool(e["node"].visible):
        return INF
    return player_pos.distance_to(e["pos"])


func nearest_resident(max_dist: float = 99.0) -> String:
    var best := ""
    var best_d: float = max_dist
    for nid in resident_nodes.keys():
        var e: Dictionary = resident_nodes[nid]
        if not bool(e["node"].visible):
            continue
        var d: float = player_pos.distance_to(e["pos"])
        if d <= best_d:
            best_d = d
            best = str(nid)
    return best


func home_resident_ids() -> Array:
    var out: Array = []
    for nid in resident_nodes.keys():
        if bool(resident_nodes[nid]["node"].visible):
            out.append(str(nid))
    return out


# ---------- palaciegos y objetos examinables del palacio ----------

func local_npc_def(npc_id: String) -> Dictionary:
    return local_npcs.get(npc_id, {})


func palace_npc_def(npc_id: String) -> Dictionary:
    for d in PALACE_NPCS:
        if str(d.get("id", "")) == npc_id:
            return d
    return {}


func palace_object_def(obj_id: String) -> Dictionary:
    for d in PALACE_OBJECTS:
        if str(d.get("id", "")) == obj_id:
            return d
    return {}


func palace_npc_ids() -> Array:
    var out: Array = []
    for d in PALACE_NPCS:
        out.append(str(d["id"]))
    return out


func palace_object_ids() -> Array:
    var out: Array = []
    for d in PALACE_OBJECTS:
        out.append(str(d["id"]))
    return out


func palace_object_distance(obj_id: String) -> float:
    if house_id != PALACE_ID:
        return INF
    var d: Dictionary = palace_object_def(obj_id)
    if d.is_empty():
        return INF
    var p: Vector2 = d["focus"]
    return player_pos.distance_to(p)


func nearest_palace_object(max_dist: float = 99.0) -> String:
    # Objeto examinable del palacio al alcance del jugador (el más cercano a su foco en planta).
    if house_id != PALACE_ID:
        return ""
    var best := ""
    var best_d: float = max_dist
    for d in PALACE_OBJECTS:
        var reach: float = minf(float(d.get("reach", 1.5)), max_dist)
        var p: Vector2 = d["focus"]
        var dist: float = player_pos.distance_to(p)
        if dist <= reach and dist <= best_d:
            best_d = dist
            best = str(d["id"])
    return best


func palace_object_screen_pos(obj_id: String) -> Vector2:
    if cam == null:
        return Vector2(-1, -1)
    var d: Dictionary = palace_object_def(obj_id)
    if d.is_empty():
        return Vector2(-1, -1)
    var aims: Array = d.get("aims", [])
    if aims.is_empty():
        return Vector2(-1, -1)
    var wp: Vector3 = aims[0]
    if cam.is_position_behind(wp):
        return Vector2(-1, -1)
    return cam.unproject_position(wp)


func resident_screen_pos(npc_id: String) -> Vector2:
    if not resident_nodes.has(npc_id) or cam == null:
        return Vector2(-1, -1)
    var e: Dictionary = resident_nodes[npc_id]
    var p: Vector2 = e["pos"]
    var wp := Vector3(p.x, 1.0, p.y)
    if cam.is_position_behind(wp):
        return Vector2(-1, -1)
    return cam.unproject_position(wp)


func exit_screen_pos() -> Vector2:
    if cam == null:
        return Vector2(-1, -1)
    var wp := Vector3(EXIT_POS.x, 0.2, 2.68)
    if cam.is_position_behind(wp):
        return Vector2(-1, -1)
    return cam.unproject_position(wp)


func click_action(screen_pos: Vector2) -> String:
    if not visible or cam == null:
        return ""
    var best := ""
    var best_d: float = CLICK_RESIDENT_R
    for nid in resident_nodes.keys():
        var e: Dictionary = resident_nodes[nid]
        if not bool(e["node"].visible):
            continue
        var sp: Vector2 = resident_screen_pos(str(nid))
        if sp.x < 0.0:
            continue
        var d: float = sp.distance_to(screen_pos)
        if d <= best_d:
            best_d = d
            best = "npc:" + str(nid)
    if best != "":
        return best
    if house_id == PALACE_ID:
        var best_obj := ""
        var best_od: float = CLICK_OBJECT_R
        for d in PALACE_OBJECTS:
            var oid := str(d.get("id", ""))
            for aim in d.get("aims", []):
                var wp: Vector3 = aim
                if cam.is_position_behind(wp):
                    continue
                var osp: Vector2 = cam.unproject_position(wp)
                var od: float = osp.distance_to(screen_pos)
                if od <= best_od:
                    best_od = od
                    best_obj = oid
        if best_obj != "":
            return "obj:" + best_obj
    var esp: Vector2 = exit_screen_pos()
    if esp.x >= 0.0 and esp.distance_to(screen_pos) <= CLICK_EXIT_R:
        return "exit"
    return ""


func set_player_pos(p: Vector2) -> void:
    player_pos = Vector2(clampf(p.x, -HALF_X, HALF_X), clampf(p.y, MIN_Z, MAX_Z))
    _sync_player(0.0)


# ---------- recursos y piezas ----------

func _block(cx: float, cz: float, hw: float, hd: float) -> void:
    blockers.append({"c": Vector2(cx, cz), "h": Vector2(hw, hd)})


func _mat_col(col: Color, rough: float = 0.88) -> StandardMaterial3D:
    var key := "c|%s|%.2f" % [col.to_html(true), rough]
    if _mat_cache.has(key):
        return _mat_cache[key]
    var m := StandardMaterial3D.new()
    m.albedo_color = col
    m.roughness = rough
    _mat_cache[key] = m
    return m


func _mat_tex(tex_name: String, tint: Color, scale: float, rough: float = 0.88) -> StandardMaterial3D:
    var key := "t|%s|%s|%.2f|%.2f" % [tex_name, tint.to_html(false), scale, rough]
    if _mat_cache.has(key):
        return _mat_cache[key]
    var m := StandardMaterial3D.new()
    var path := "res://assets/tex/%s.png" % tex_name
    if ResourceLoader.exists(path):
        m.albedo_texture = load(path)
    m.albedo_color = tint
    m.roughness = rough
    m.uv1_triplanar = true
    m.uv1_scale = Vector3(scale, scale, scale)
    m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
    _mat_cache[key] = m
    return m


func _mat_glow(col: Color, energy: float = 1.0) -> StandardMaterial3D:
    var key := "g|%s|%.2f" % [col.to_html(true), energy]
    if _mat_cache.has(key):
        return _mat_cache[key]
    var m := StandardMaterial3D.new()
    m.albedo_color = col
    m.roughness = 0.4
    m.emission_enabled = true
    m.emission = col
    m.emission_energy_multiplier = energy
    _mat_cache[key] = m
    return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_y: float = 0.0) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = mat
    mi.position = pos
    mi.rotation.y = rot_y
    parent.add_child(mi)
    return mi


func _cyl(parent: Node3D, radius: float, height: float, pos: Vector3, col: Color, rot: Vector3 = Vector3.ZERO, rough: float = 0.88) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 10
    mesh.rings = 2
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = _mat_col(col, rough)
    mi.position = pos
    mi.rotation = rot
    parent.add_child(mi)
    return mi


func _sphere(parent: Node3D, radius: float, height: float, pos: Vector3, col: Color, glow: bool = false) -> MeshInstance3D:
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = height
    mesh.radial_segments = 10
    mesh.rings = 5
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = _mat_glow(col, 0.7) if glow else _mat_col(col, 0.85)
    mi.position = pos
    parent.add_child(mi)
    return mi


func _label(parent: Node3D, text: String, pos: Vector3, font_size: int = 30, pixel_size: float = 0.006, col: Color = Color("fff0c4")) -> Label3D:
    var lbl := Label3D.new()
    lbl.text = text
    lbl.font_size = font_size
    lbl.pixel_size = pixel_size
    lbl.outline_size = 8
    lbl.modulate = col
    lbl.outline_modulate = Color("221810")
    lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    lbl.position = pos
    parent.add_child(lbl)
    return lbl


func _make_shadow(size: float) -> MeshInstance3D:
    var quad := QuadMesh.new()
    quad.size = Vector2(size, size)
    var m := MeshInstance3D.new()
    m.mesh = quad
    m.rotation_degrees.x = -90.0
    m.position.y = 0.035
    var grad := Gradient.new()
    grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
    grad.colors = PackedColorArray([Color(0.05, 0.06, 0.1, 0.5), Color(0.05, 0.06, 0.1, 0.26), Color(0.05, 0.06, 0.1, 0.0)])
    var tex := GradientTexture2D.new()
    tex.gradient = grad
    tex.fill = GradientTexture2D.FILL_RADIAL
    tex.fill_from = Vector2(0.5, 0.5)
    tex.fill_to = Vector2(1.0, 0.5)
    tex.width = 64
    tex.height = 64
    var gm := StandardMaterial3D.new()
    gm.albedo_texture = tex
    gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    gm.disable_receive_shadows = true
    m.material_override = gm
    m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return m


func _walker_frames(sheet_path: String) -> SpriteFrames:
    if _frames_cache.has(sheet_path):
        return _frames_cache[sheet_path]
    var frames := SpriteFrames.new()
    frames.remove_animation("default")
    var sheet: Texture2D = load(sheet_path)
    var anims := {"idle": [0, 2, 3.0], "walk": [2, 4, 9.0]}
    for anim_name in anims:
        var start: int = anims[anim_name][0]
        var count: int = anims[anim_name][1]
        var speed: float = anims[anim_name][2]
        for row in 8:
            var anim := "%s_%d" % [anim_name, row]
            frames.add_animation(anim)
            frames.set_animation_speed(anim, speed)
            frames.set_animation_loop(anim, true)
            for i in count:
                var atlas := AtlasTexture.new()
                atlas.atlas = sheet
                atlas.region = Rect2((start + i) * 32, row * 32, 32, 32)
                frames.add_frame(anim, atlas)
    _frames_cache[sheet_path] = frames
    return frames
