extends Node3D
const LightRig = preload("res://hd2d_light.gd")
const HERO_SHEET := "res://assets/hero_sheet.png"
const Life = preload("res://life.gd")
const Town = preload("res://town.gd")
const Combat = preload("res://combat.gd")
const Hud = preload("res://hud.gd")
const CharWindow = preload("res://char_window.gd")
const LootWindow = preload("res://loot_window.gd")
const NpcWindow = preload("res://npc_window.gd")
const ShopWindow = preload("res://shop_window.gd")
const Quests = preload("res://quests.gd")
const LevelUpWindow = preload("res://levelup_window.gd")
const SaveGame = preload("res://save_game.gd")
const AuthStore = preload("res://auth_store.gd")
const CharacterLooks = preload("res://character_looks.gd")
const CHAR_PALETTE_SHADER = preload("res://shaders/char_palette.gdshader")
const ClientOptions = preload("res://client_options.gd")
const Texts = preload("res://texts.gd")
const LoginUi = preload("res://login_ui.gd")
const ChatWindow = preload("res://chat_window.gd")
const GroupWindow = preload("res://group_window.gd")
const QuestLogWindow = preload("res://quest_log_window.gd")
const HouseInterior = preload("res://house_interior.gd")
const TradeWindow = preload("res://trade_window.gd")
const Neighbors = preload("res://neighbors.gd")
const VisitableServices = preload("res://valdoria_services.gd")
const TALK_REACH := 3.0
const DOOR_REACH := 3.0
const PALACE_TALK_REACH := 2.2
const LEVELUP_SHOW_TIME := 5.0
const AUTOSAVE_INTERVAL := 10.0
const CHAT_MAX_LEN := 140
const CHAT_HISTORY := 40
const CHAT_MIN_INTERVAL_MS := 350
const GROUP_MAX := 4
const GROUP_INVITE_MS := 15000
const TRADE_REACH := 3.5
const TRADE_INVITE_MS := 20000
const TRADE_OFFER_TYPES := 6
# Fase E: tutorial guiado (mismos pasos en cliente y anfitrión).
const TUTORIAL_STEP_COUNT := 6
const TUTORIAL_STEPS := ["move", "camera", "equip", "talk_torvald", "quest", "attack"]
const TUTORIAL_MOVE_DIST := 2.5
const TUTORIAL_CAMERA_PX := 40.0
const TUTORIAL_TOUR_COUNT := 5
# Ámbar: compañero guía local (consejos y objetivo; sin RPC ni estado de red).
const AMBER_TIP_SECONDS := 12.0
const AMBER_FOLLOW_DIST := 9.0
const AMBER_TROT_SPEED := 4.9
const AMBER_WANDER_SPEED := 2.3
const AMBER_RUN_SPEED := 8.8
const AMBER_SCOUT_EVERY := 5.5
const AMBER_SCOUT_TIME := 1.6
const AMBER_SCOUT_DIST := 3.4
const AMBER_WANDER_EVERY := 3.4
const AMBER_HOP_TIME := 0.42
const AMBER_HOP_EVERY := 4.5
const AMBER_TRICK_EVERY := 7.0
const AMBER_TRICK_SPIN := 0.9
const AMBER_TRICK_JUMP := 0.9
const AMBER_TRICK_BOW := 1.1
const AMBER_TRICK_SIT := 3.2
const AMBER_TRICKS := ["spin", "jump", "bow", "sit"]
const AMBER_SCARE_DIST := 6.0
const AMBER_SCARE_TIME := 2.6
const AMBER_SCARE_COOLDOWN := 1.6
const AMBER_GENERAL_TIPS := ["amber.tip.loot", "amber.tip.attack", "amber.tip.shop", "amber.tip.fields"]
# Luces de área: luz cálida tenue y halo circular suave en el suelo para ver al personaje y a Ámbar.
const LIGHT_AREA_COLOR := Color(1.0, 0.89, 0.72)
const LIGHT_AREA_SHADOW := 0.20
const PLAYER_LIGHT_ENERGY := 0.85
const PLAYER_LIGHT_RANGE := 3.6
const PLAYER_AURA_SIZE := 5.6
const AMBER_LIGHT_ENERGY := 0.75
const AMBER_LIGHT_RANGE := 2.9
const AMBER_AURA_SIZE := 4.6
const MENU_AMBER_AURA_SIZE := 5.4
const MENU_AMBER_LIGHT_ENERGY := 0.34
const MENU_AMBER_LIGHT_RANGE := 3.2
# Navegación del clic: rejilla de 0,5 m sobre los suelos y A* con la validez de walk().
const NAV_CELL := 0.5
const NAV_MAX_EXPAND := 30000
const PHYS_CELL := 8.0
const SOLID_CELL := 4.0
# Holgura minima del centro respecto a solidos (radio 0.32 + margen) y coste extra en
# pasos estrechos para que el clic prefiera calles anchas en vez de huecos entre casas.
const NAV_CLEAR_MIN := 0.44
const NAV_CLEAR_WIDE := 0.85
const NAV_NARROW_COST := 30.0
const NAV_PATH_MIN := 0.44
# Pasos estrechos (huecos de 1,0 m entre casas): el tramo inicial o final se traza en
# rejilla fina de 0,25 m con esta holgura minima (radio 0.32 + margen pequeno).
const NAV_FINE_DIV := 2
const NAV_FINE_HALF := 14.0
const NAV_NARROW_MIN := 0.34
const NAV_DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const NET_MAX_SPEED := 12.5
const NET_MOVE_MARGIN := 0.75
const NET_LAG_CREDIT := 0.35
const NET_WARP_GRACE_MS := 600
const GameData = preload("res://game_data.gd")
const Sfx = preload("res://sfx.gd")
const Footsteps = preload("res://footsteps.gd")
const FootstepAudio = preload("res://footstep_audio.gd")
const CityE = preload("res://city_e.gd")
const SfxCues = preload("res://sfx_cues.gd")
const HERO_CELL := 32
const HERO_PIXEL_SIZE := 0.062
const HERO_ROWS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
const HERO_ANIMS := {"idle": [0, 2, 3.0], "walk": [2, 4, 10.0], "run": [6, 4, 14.0]}
const NET_PORT := 7777
const NET_MAX_CLIENTS := 7
const AUTH_TIMEOUT_MS := 30000
const ENCRYPTION_WARNING := "Conexión sin cifrar: solo para pruebas"
const NET_TICK := 0.1
const LOOK_OUTFITS := ["aventurero", "guerrero", "orco", "mago"]
const LOOK_OUTFIT_NAMES := {"aventurero": "Aventurero", "guerrero": "Guerrero", "orco": "Orco", "mago": "Mago"}
const LOOK_CLOTHES := ["verde", "azul", "rojo", "cuero", "paladin", "negro"]
const LOOK_CLOTHES_NAMES := {"verde": "Verde", "azul": "Azul", "rojo": "Rojo", "cuero": "Cuero", "paladin": "Paladín", "negro": "Negro"}
const LOOK_HAIRS := ["corto", "largo", "mono", "cresta", "calvo"]
const LOOK_HAIR_NAMES := {"corto": "Corto", "largo": "Largo", "mono": "Mono", "cresta": "Cresta", "calvo": "Calvo"}
const LOOK_HAIR_COLORS := ["castano", "negro", "rubio", "blanco"]
const LOOK_HAIR_COLOR_NAMES := {"castano": "Castaño", "negro": "Negro", "rubio": "Rubio", "blanco": "Blanco"}
const LOOK_MASKS := ["ninguna", "antifaz", "calavera", "gato", "banda"]
const LOOK_MASK_NAMES := {"ninguna": "Ninguna", "antifaz": "Antifaz", "calavera": "Calavera", "gato": "Gato", "banda": "Banda"}
const LOOK_MOUNTS := ["ninguna", "caballo", "caballo_blanco", "caballo_negro", "lobo", "jabali", "vaca"]
const LOOK_MOUNT_NAMES := {"ninguna": "Ninguna", "caballo": "Caballo", "caballo_blanco": "Caballo blanco", "caballo_negro": "Caballo negro", "lobo": "Lobo", "jabali": "Jabalí", "vaca": "Vaca"}
const MOUNT_SPEEDS := {"caballo": [6.4, 10.0], "caballo_blanco": [6.4, 10.0], "caballo_negro": [6.6, 10.2], "lobo": [7.2, 11.0], "jabali": [5.8, 9.0], "vaca": [5.2, 8.2]}
const ATK_ANIM_TIME := 0.32
# Barbero NPC: cambia el aspecto a cambio de Aureus y desbloquea colores de fantasía.
# En cuentas se guarda con AuthStore.character_grant_unlock(..., "barber"); en local/sin
# cuenta se guarda en el perfil (profile_unlocks).
const BARBER_NPC_ID := "barbero"
const BARBER_COST_AUREUS := 50
const BARBER_NAME := "Tilda"
const BARBER_TITLE := "Barbera de Aldea Alba"
const BARBER_SHEET := "purple"
const BARBER_POS := Vector2(-3.4, 6.4)
# Aspecto numérico de creación (claves nuevas de look; las de texto siguen para el resto).
const LOOK_NEW_DEFAULT := {"body": 0, "skin": 0, "hair_id": 1, "hair_color_id": 2, "beard": 0, "beard_color_id": 0, "beard_match": 1, "eyes": 0}

var rig = LightRig.new()
var world: Dictionary
var actor: Node3D
var look_root: Node3D
var shadow: MeshInstance3D
var sheet_frames := {}
var palette_mats := {}
var look := {"outfit": "aventurero", "clothes": "verde", "hair": "corto", "hair_color": "castano", "mask": "ninguna", "mount": "ninguna"}
var cam: Camera3D
var sun: DirectionalLight3D
var point: Vector3
var center: Vector3
var extent := 12.
var overview := false
var yaw := 0.
var orbiting := false
var location := 0
var body_height := 1.8
var radius := .32
var max_step := .35
var preset := "neutral"
var rim: Array[Vector2] = []
var geometry: Node3D
var hidden_parts: Array[MeshInstance3D] = []
var facing := 0
var motion := "idle"
var click_move_active := false
var click_target := Vector3.ZERO
var click_stuck_t := 0.0
var click_path: Array = []
var click_path_index := 0
var click_repaths := 0
var nav_cache: PackedFloat32Array = PackedFloat32Array()
var nav_block_bounds := Rect2()
var nav_min_x := 0.0
var nav_min_z := 0.0
var nav_cols := 0
var nav_rows := 0
var nav_ready := false
var _phys_floor_count := -1
var _phys_solid_count := -1
var _phys_floor_grid: Dictionary = {}
var _phys_solid_grid: Dictionary = {}
var nav_clear: PackedFloat32Array = PackedFloat32Array()
# Cache de la navegacion: suelos por celda de 8 m (bloques de 8 numeros, ordenados por
# indice de world.floors), anillo del personaje y bloqueadores en arrays planos.
var nav_cell_blocks: Dictionary = {}
var nav_solid_blocks: Dictionary = {}
var nav_rim_x: PackedFloat64Array = PackedFloat64Array()
var nav_rim_z: PackedFloat64Array = PackedFloat64Array()
var nav_rim_n := 0
var nav_rim_max := 0.0
var nav_dock_y := 0.0
var nav_blk_count := -1
var nav_blk_data: PackedFloat64Array = PackedFloat64Array()
var nav_blk_grid: Dictionary = {}
var _geo_mesh_cache: Array = []
var _trans_vols: Array = []
var net_mode := ""
var net_port := NET_PORT
var net_peer: ENetMultiplayerPeer
var net_status := "un jugador"
var net_send := 0.
var net_world_tick := 0
var net_host := "127.0.0.1"
var net_name := ""
var net_states := {}
var remote_actors := {}
var remotes_root: Node3D
var life
var town
var combat
var equip_open := false
var hud
var win
var loot_win
var npc_win
var shop_win
var levelup_win
var levelup_t := 0.0
var chat_win
var group_win
var trade_win
var quest_log_win
var interior_view
var interior_active := false
var interior_house := ""
var auto_door_watch := ""
var quests
var talk_npc_id := ""
var barber_pending := false
var local_unlocks: Array = []
var character_hair_unlocks: Array = []
var shop_npc_id := ""
var quests_remote := {}
var pending_buys := {}
var remote_bags := {}
var progress_remote := {}
var save_profile_name := ""
var save_env_off := false
var autosave_t := 0.0
var buy_seq := 0
var attack_t := 0.0
var attack_dir := 0
var swing_on := false
var swing := 0.0
var fx_list: Array = []
# Fase C: efectos pixelfx locales (aviso breve del clic y braseros de faroles).
var lamp_fx: Array = []
var cam_shake := 0.0
var hit_frames: SpriteFrames
var poof_frames: SpriteFrames
var sfx
# Fase A: superficies del suelo y visor de zonas (F3).
var footsteps
var surface_debug_on := false
var surface_debug_root: Node3D = null
# Fase B: sonido de pasos (2D local en Sfx y 3D para jugadores remotos).
var footstep_audio
var local_step_state := {"anim": "", "frame": -1}
# Fase E: oyente 3D en el jugador; los pasos remotos y las fuentes 3D se oyen por distancia real desde el.
var audio_listener: AudioListener3D = null
# Fase D: catalogo de efectos, arma del ultimo ataque local, campanario y Ambar.
var sfx_cues
var local_attack_weapon := ""
var last_bell_day := -1
var amber_growl_t := 0.0
# Ámbar: compañero guía local. Solo lo ve el jugador de este proceso.
var amber_helper: Node3D = null
var amber_helper_light: OmniLight3D = null
var amber_helper_aura: MeshInstance3D = null
var amber_helper_aura_mat: StandardMaterial3D = null
var amber_tip_index := 0
var amber_tip_t := 0.0
var amber_helper_anim_t := 0.0
var amber_helper_sprite: AnimatedSprite3D = null
var amber_helper_anim := ""
var amber_helper_state := "follow"
var amber_helper_state_t := 0.0
var amber_helper_goal := Vector3.ZERO
var amber_helper_pause_t := 0.0
var amber_helper_scout_t := 0.0
var amber_helper_wander_t := 0.0
var amber_helper_hop_t := 0.0
var amber_helper_hop_cd := 0.0
var amber_helper_last_tip := ""
var amber_helper_ground_y := 0.0
var amber_helper_scared_t := 0.0
var amber_helper_scare_cd := 0.0
var amber_helper_trick := ""
var amber_helper_trick_t := 0.0
var amber_helper_trick_cd := 0.0
var amber_helper_heart_t := 0.0
var amber_helper_emote_t := 0.0
var amber_helper_sfx_cd := 0.0
var amber_helper_last_hp := 0.0
var amber_helper_heart: Sprite3D = null
var amber_helper_mark: Sprite3D = null
var amber_helper_cower := false

# configuración, muerte y reaparición
var timings: Dictionary = {}
var respawn_spot := 0
var respawn_transition := 0.7
var loot_reach := 3.2
var respawn_pos := Vector3.ZERO
var respawn_protect := 6.0
var respawn_mid_done := false
var respawn_hp := 0.0
var fade_rect: ColorRect
var loot_open_id := ""
var notice_queue: Array = []

# multijugador: estado validado por el anfitrión
var peer_vitals := {}
var pending_pickups := {}
var pickup_seq := 0
var loot_batch := {"active": false, "total": 0, "got": 0, "aureus": 0, "left": 0, "pending": 0, "t": 0.0}

# Fase 5: chat, grupos y validación de movimiento en el anfitrión
var chat_log: Array = []
var chat_last_ms := {}
var groups := {}
var peer_group := {}
var group_invites := {}
var group_seq := 0
var group_view := {}
var peer_move := {}
var peer_grace := {}
var move_rejects := {}

# Fase 5: cuentas de cliente en el anfitrión y comercio seguro entre jugadores
var dedicated := false
var net_user := ""
var net_pass := ""
var account_state := "none"
var account_name := ""
var account_id := 0
var character_id := 0
var account_error_code := ""
var account_error_message := ""
var auth_auto_register := false
var auth_register_tried := false
var login_retry_t := 0.0
var auth_check_t := 0.0
var auth_timeout_ms := AUTH_TIMEOUT_MS
var peer_auth_deadline := {}
var pending_disconnects := {}
var unauth_logged := {}
var net_encrypted := false
var net_warning := ""
var trades := {}
var trade_of := {}
var trade_invites := {}
var trade_seq := 0
var trade_view := {}
var trade_check_t := 0.0
var pending_trade_results := {}
var trade_result_seq := 0

# Fase B: pantallas de arranque/menú, fondo al anochecer y flujo de autenticación con UI
var login_ui = null
var ui_layer: CanvasLayer = null
var menu_mode := false
var pause_open := false
var menu_t := 0.0
var amber_fox: Node3D = null
var menu_fireflies: GPUParticles3D = null
var amber_aura: MeshInstance3D = null
var amber_aura_mat: StandardMaterial3D = null
var player_light: OmniLight3D = null
var base_lamps: Array = []
var _city_light_acc := 0.0
var _city_minimap_data: Dictionary = {}
var _city_minimap_bounds: Rect2 = Rect2()
var _hud_redraw_acc := 0.0
var player_aura: MeshInstance3D = null
var player_aura_mat: StandardMaterial3D = null
var pending_auth_action := "login"
var pending_recovery_key := ""
var pending_recover_password := ""
var account_error_data := {}
var auth_ui_flow := false
var pending_server_world: Array = []
# Valdoria (Fase B): estado autoritativo recibido del anfitrión y sincronización.
var valdoria_state: Dictionary = {}
var pending_valdoria_state: Dictionary = {}
var _valdoria_sig := ""
var _valdoria_tick_t := 0.0
var minimap_on := true
var _city_vis_prev: Array = []
var city_zone_name := ""
var city_zone_id := ""

# Fase E: tutorial guiado de personajes nuevos
var tutorial_state := "none"
var tutorial_step := 0
var tutorial_flags := {}
var tutorial_move_origin := Vector3.ZERO
var tutorial_cam_px := 0.0
var tutorial_flash_t := 0.0
var tutorial_tour := -1
var tutorial_tour_t := 0.0
var tutorial_fx_t := 0.0
var tutorial_fx_root: Node3D = null
var tutorial_player_ring: MeshInstance3D = null
var tutorial_player_ring_mat: StandardMaterial3D = null
var tutorial_target_root: Node3D = null
var tutorial_target_rings: Array = []
var tutorial_target_ring_mat: StandardMaterial3D = null
var tutorial_target_beam: MeshInstance3D = null
var tutorial_target_beam_mat: StandardMaterial3D = null
var tutorial_target_marker: Sprite3D = null
var tutorial_target_particles: CPUParticles3D = null
var tutorial_burst_ring: MeshInstance3D = null
var tutorial_burst_mat: StandardMaterial3D = null
var tutorial_burst_particles: CPUParticles3D = null
var tutorial_burst_t := 0.0
var tutorial_burst_pos := Vector3.ZERO

func _setup_cursor() -> void:
    if DisplayServer.get_name() == "headless":
        return
    var tex = load("res://assets/ui/cursor_arrow.png")
    if tex is Texture2D:
        Input.set_custom_mouse_cursor(tex, Input.CURSOR_ARROW, Vector2(2, 2))


func _ready():
    parse_args()
    _setup_cursor()
    ClientOptions.ensure_buses()
    ClientOptions.apply_audio()
    timings = GameData.timings()
    respawn_spot = int(timings.get("player_respawn_spot", 0))
    respawn_transition = maxf(0.05, float(timings.get("player_respawn_transition", 0.7)))
    loot_reach = float(timings.get("loot_reach", 3.2))
    footsteps = Footsteps.new()
    footsteps.setup(GameData.footsteps())
    world = JSON.parse_string(FileAccess.get_file_as_string("res://walk-data.json"))
    body_height = world.player.height
    radius = world.player.radius
    max_step = world.player.step
    for i in 8: rim.append(Vector2.RIGHT.rotated(i*PI/4.) * radius)
    geometry = load("res://blockout.glb").instantiate()
    add_child(geometry)
    var low := Vector3(INF,INF,INF)
    var high := -low
    for f in world.floors:
        low = low.min(Vector3(f.x,minf(f.y,f.end),f.z))
        high = high.max(Vector3(f.X,maxf(f.y,f.end),f.Z))
    for b in world.solids: high.y = maxf(high.y,b.top)
    center = (low+high)*.5
    var size := high-low
    extent = maxf(maxf(size.x,size.z),maxf(size.y,8.))
    cam = Camera3D.new()
    add_child(cam)
    cam.current = true
    audio_listener = AudioListener3D.new()
    audio_listener.name = "AudioListener"
    add_child(audio_listener)
    audio_listener.make_current()
    cam.fov = 24.5
    cam.far = maxf(465.,extent*24.)
    sun = DirectionalLight3D.new()
    add_child(sun)
    sun.rotation_degrees = Vector3(-43.,-38.,0.)
    sun.directional_shadow_max_distance = 14.0
    var lamps := []
    for item in world.lights:
        var light := OmniLight3D.new()
        light.position = Vector3(item.x,item.y,item.z)
        light.light_energy = .95
        light.omni_range = 5.3
        light.omni_attenuation = 1.15
        lamps.append(light)
        add_child(light)
    base_lamps = lamps
    rig.attach(cam,sun,lamps)
    rig.blur = .06
    remotes_root = Node3D.new()
    add_child(remotes_root)
    actor = Node3D.new()
    add_child(actor)
    shadow = make_shadow()
    actor.add_child(shadow)
    quests = Quests.new()
    combat = Combat.new()
    combat.leveled_up.connect(_on_leveled_up)
    combat.recalc()
    apply_shoot_look()
    rebuild_look()
    _ensure_player_light()
    life = Life.new()
    life.name = "Vida"
    add_child(life)
    life.setup(world, rig)
    life.player_names = {1: net_name}
    life.local_pid = 1
    life.loot_created.connect(_on_loot_created)
    life.loot_removed.connect(_on_loot_removed)
    life.loot_expired.connect(_on_loot_expired)
    life.loot_changed.connect(_on_loot_changed)
    life.creature_attacked_peer.connect(_on_creature_attacked_peer)
    life.creature_dust.connect(_on_creature_dust)
    life.lightning_struck.connect(_on_lightning_struck)
    sfx = Sfx.new()
    sfx.name = "Sfx"
    add_child(sfx)
    sfx_cues = SfxCues.new()
    sfx_cues.setup(GameData.sfx())
    life.sfx = sfx
    life.sfx_cues = sfx_cues
    footstep_audio = FootstepAudio.new()
    footstep_audio.name = "FootstepAudio"
    footstep_audio.setup(sfx, footsteps)
    add_child(footstep_audio)
    town = Town.new()
    town.name = "Pueblo"
    add_child(town)
    town.setup(world, geometry, life)
    var layer := CanvasLayer.new()
    add_child(layer)
    interior_view = HouseInterior.new()
    interior_view.name = "Interior"
    interior_view.size = Vector2(1280, 720)
    layer.add_child(interior_view)
    hud = Hud.new()
    hud.size = Vector2(1280, 720)
    layer.add_child(hud)
    win = CharWindow.new()
    win.game = self
    win.size = Vector2(1280, 720)
    layer.add_child(win)
    loot_win = LootWindow.new()
    loot_win.game = self
    layer.add_child(loot_win)
    npc_win = NpcWindow.new()
    npc_win.game = self
    layer.add_child(npc_win)
    shop_win = ShopWindow.new()
    shop_win.game = self
    layer.add_child(shop_win)
    levelup_win = LevelUpWindow.new()
    levelup_win.game = self
    layer.add_child(levelup_win)
    chat_win = ChatWindow.new()
    chat_win.game = self
    chat_win.size = Vector2(1280, 720)
    layer.add_child(chat_win)
    group_win = GroupWindow.new()
    group_win.game = self
    group_win.size = Vector2(1280, 720)
    layer.add_child(group_win)
    trade_win = TradeWindow.new()
    trade_win.game = self
    trade_win.size = Vector2(1280, 720)
    layer.add_child(trade_win)
    quest_log_win = QuestLogWindow.new()
    quest_log_win.game = self
    quest_log_win.size = Vector2(1280, 720)
    layer.add_child(quest_log_win)
    fade_rect = ColorRect.new()
    fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    fade_rect.size = Vector2(1280, 720)
    fade_rect.color = Color(0.02, 0.03, 0.05, 0.0)
    layer.add_child(fade_rect)
    warp(0)
    save_env_off = SaveGame.disabled or OS.get_environment("AETHERION_NO_SAVE") == "1"
    if should_show_menu():
        _enter_menu_mode(true, true)
    else:
        begin_standard_game()
    if not dedicated and DisplayServer.get_name() != "headless":
        var audio_mgr = get_node_or_null("/root/AudioManager")
        if audio_mgr != null and audio_mgr.has_method("attach_preview"):
            audio_mgr.attach_preview(self)


func should_show_menu() -> bool:
    if dedicated or net_mode != "":
        return false
    var uargs := OS.get_cmdline_user_args()
    if uargs.has("--skip-menu"):
        return false
    if uargs.has("--menu"):
        return true
    if OS.get_environment("AETHERION_MENU") == "1":
        return true
    # Las pruebas y herramientas cargan preview.tscn con --script o argumentos propios:
    # no deben pasar por el menú salvo que lo pidan con --menu.
    if OS.get_cmdline_args().has("--script"):
        return false
    if uargs.has("--name") or OS.get_environment("SAVE_PHASE") != "" or OS.get_environment("SHOT_TIME") != "" or OS.get_environment("SHOT_WEATHER") != "":
        return false
    return true


func begin_standard_game() -> void:
    # Flujo de siempre (un jugador, --host, --server, --join por consola) sin pasar por el menú.
    save_env_off = SaveGame.disabled or OS.get_environment("AETHERION_NO_SAVE") == "1"
    start_network()
    # Guardado persistente (Fase 5): un jugador y anfitrión cargan su perfil; los clientes no.
    save_profile_name = SaveGame.profile_slug(net_name)
    if saves_enabled():
        load_profile()
    if net_mode == "join" and net_user != "":
        account_state = "pending"
    life.player_active = true
    if net_mode == "join":
        life.remote = true
        life.server_driven = true
        life.local_pid = local_actor_id()
    _setup_lantern_fx()
    if net_mode != "join":
        _valdoria_host_tick(0.0, true)


# ---------- Fase B: fondo del menú y flujo de pantallas ----------

func _close_menu_windows() -> void:
    for w in [win, loot_win, npc_win, shop_win, levelup_win, chat_win, group_win, trade_win, quest_log_win]:
        if w != null:
            w.visible = false
    equip_open = false
    loot_open_id = ""
    talk_npc_id = ""
    shop_npc_id = ""
    _interior_reset()


func _enter_menu_mode(first_time: bool = true, boot_screen: bool = true) -> void:
    _reset_local_step_state()
    surface_debug_on = false
    if surface_debug_root != null:
        surface_debug_root.visible = false
    menu_mode = true
    pause_open = false
    click_move_active = false
    _stop_lamp_fx()
    _valdoria_reset()
    amber_tip_index = 0
    amber_tip_t = 0.0
    if amber_helper != null:
        amber_helper.visible = false
    menu_t = 0.0
    tutorial_reset()
    if first_time:
        net_mode = ""
        account_state = "none"
        character_id = 0
        character_hair_unlocks.clear()
        local_unlocks.clear()
        barber_pending = false
        pending_auth_action = "login"
        auth_ui_flow = false
        save_profile_name = ""
    save_env_off = SaveGame.disabled or OS.get_environment("AETHERION_NO_SAVE") == "1"
    if first_time and DisplayServer.get_name() != "headless":
        ClientOptions.apply_display(get_window())
    if fade_rect != null:
        fade_rect.color = Color(0.02, 0.03, 0.05, 0.0)
    if hud != null:
        hud.visible = false
        hud.amber_card_visible = false
        hud.amber_tip = ""
        hud.amber_pointer = {}
    _close_menu_windows()
    if actor != null:
        actor.visible = false
    if look_root != null:
        look_root.visible = false
    clear_remotes()
    if combat != null:
        combat.message = ""
        combat.message_time = 0.0
    notice_queue.clear()
    if life != null:
        life.player_active = false
        life.remote = true
        life.server_driven = false
        life.player_targets = []
        life.set_time(17.82)
        life.set_weather("neblina")
        life.fog_amount = 0.35
        life.cloud_amount = 0.40
        life.apply_lighting(0.0)
        life.apply_particles()
        if life.fireflies != null:
            life.fireflies.emitting = false
            life.fireflies.visible = false
    if town != null:
        if town.leaves != null:
            town.leaves.visible = false
        if town.pollen != null:
            town.pollen.visible = false
    if cam != null:
        cam.fov = 34.0
    if rig != null:
        rig.set_look("neutral")
        ClientOptions.apply_quality(rig)
    _ensure_amber_fox()
    amber_growl_t = 4.0
    if amber_fox != null:
        amber_fox.visible = true
    _ensure_menu_fireflies()
    if menu_fireflies != null:
        menu_fireflies.visible = true
        menu_fireflies.emitting = true
    _menu_background_tick(0.016)
    if login_ui == null:
        ui_layer = CanvasLayer.new()
        ui_layer.name = "MenuUI"
        ui_layer.layer = 5
        add_child(ui_layer)
        login_ui = LoginUi.new()
        login_ui.game = self
        login_ui.size = Vector2(1280, 720)
        ui_layer.add_child(login_ui)
        if not boot_screen:
            login_ui.open_screen("main", true)
    else:
        login_ui.visible = true


func _leave_menu_background() -> void:
    menu_mode = false
    if amber_fox != null:
        amber_fox.visible = false
    if menu_fireflies != null:
        menu_fireflies.visible = false
        menu_fireflies.emitting = false
    if life != null and life.fireflies != null:
        life.fireflies.visible = true
    if town != null:
        if town.leaves != null:
            town.leaves.visible = true
        if town.pollen != null:
            town.pollen.visible = true
    if actor != null:
        actor.visible = true
    if look_root != null:
        look_root.visible = true
    if hud != null:
        hud.visible = true
    if fade_rect != null:
        fade_rect.color = Color(0.02, 0.03, 0.05, 0.0)
    if cam != null:
        cam.fov = 24.5
    if rig != null:
        rig.set_look("neutral")
        ClientOptions.apply_quality(rig)
    if life != null:
        life.set_time(8.0)
        life.set_weather("auto")
        life.weather_now = "soleado"
        life.weather_mode = "auto"
        life.fog_amount = 0.0
        life.cloud_amount = 0.0
        life.rain_amount = 0.0
        life.snow_amount = 0.0
        life.storm_amount = 0.0
        life.apply_lighting(0.0)
        life.apply_particles()
    _amber_helper_tick(0.0)
    _flush_notices()
    _setup_lantern_fx()
    if net_mode != "join":
        _valdoria_host_tick(0.0, true)


func _ensure_amber_fox() -> void:
    if amber_fox != null:
        return
    amber_fox = Node3D.new()
    amber_fox.name = "AmbarZorro"
    amber_fox.position = Vector3(1.95, 1.43, 0.45)
    add_child(amber_fox)
    var sprite := AnimatedSprite3D.new()
    if life != null:
        sprite.sprite_frames = life.build_creature_frames("res://assets/ambar_sheet.png")
    sprite.pixel_size = 0.048
    sprite.offset = Vector2(0, 15)
    sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
    sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
    sprite.shaded = true
    sprite.play("idle_0")
    amber_fox.add_child(sprite)
    # Halo suave en el suelo y luz de área cálida elevada: el pelaje se ve bien
    # sin el foco naranja pegado de antes, que lo quemaba.
    var menu_aura := _make_ground_aura(MENU_AMBER_AURA_SIZE, LIGHT_AREA_SHADOW * 0.85, Color(1.0, 0.86, 0.68))
    amber_aura = menu_aura["node"]
    amber_aura_mat = menu_aura["mat"]
    amber_aura.name = "AuraMenu"
    var fox_floor_y := _surface_floor_y(amber_fox.position.x, amber_fox.position.z)
    amber_aura.position = Vector3(0.0, fox_floor_y + 0.02 - amber_fox.position.y, 0.0)
    amber_fox.add_child(amber_aura)
    var menu_light := OmniLight3D.new()
    menu_light.name = "LuzAreaMenu"
    menu_light.position = Vector3(0.35, 1.35, 0.85)
    menu_light.light_color = LIGHT_AREA_COLOR
    menu_light.light_energy = MENU_AMBER_LIGHT_ENERGY
    menu_light.omni_range = MENU_AMBER_LIGHT_RANGE
    menu_light.omni_attenuation = 1.0
    menu_light.light_specular = 0.1
    menu_light.shadow_enabled = false
    amber_fox.add_child(menu_light)


func _ensure_menu_fireflies() -> void:
    if menu_fireflies != null:
        return
    menu_fireflies = GPUParticles3D.new()
    menu_fireflies.name = "MenuFireflies"
    menu_fireflies.amount = 46
    menu_fireflies.lifetime = 6.0
    menu_fireflies.preprocess = 6.0
    menu_fireflies.local_coords = false
    menu_fireflies.visibility_aabb = AABB(Vector3(-16, -4, -16), Vector3(32, 12, 32))
    menu_fireflies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var fp := ParticleProcessMaterial.new()
    fp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    fp.emission_box_extents = Vector3(5.6, 1.2, 5.0)
    fp.direction = Vector3(0, 1, 0)
    fp.spread = 180.0
    fp.initial_velocity_min = 0.04
    fp.initial_velocity_max = 0.18
    fp.gravity = Vector3(0.02, 0.05, 0.02)
    fp.scale_min = 0.5
    fp.scale_max = 0.9
    menu_fireflies.process_material = fp
    var dot := SphereMesh.new()
    dot.radius = 0.028
    dot.height = 0.056
    dot.radial_segments = 6
    dot.rings = 3
    var fm := StandardMaterial3D.new()
    fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    fm.albedo_color = Color(1.0, 0.78, 0.38)
    fm.emission_enabled = true
    fm.emission = Color(1.0, 0.74, 0.32)
    fm.emission_energy_multiplier = 1.35
    dot.material = fm
    menu_fireflies.draw_pass_1 = dot
    menu_fireflies.position = Vector3(0.0, 2.0, 0.0)
    menu_fireflies.emitting = true
    add_child(menu_fireflies)


func _menu_background_tick(delta: float) -> void:
    menu_t += delta
    if life != null:
        life.set_time(17.82)
        life.fog_amount = 0.35
        life.cloud_amount = 0.40
        life.focus_point = Vector3(0.0, 0.0, 1.0)
    if cam == null:
        return
    var target := Vector3(0.0, 2.4, -4.2)
    var radius := 14.5
    var ang := 0.42 + menu_t * 0.028
    cam.position = target + Vector3(sin(ang) * radius, 5.4, cos(ang) * radius)
    cam.look_at(target, Vector3.UP)
    cam.fov = 34.0
    if rig != null:
        rig.focus([Vector3(0.0, 0.0, 1.0)], 2.2, false, delta)
    if amber_aura_mat != null:
        amber_aura_mat.albedo_color = Color(1.0, 1.0, 1.0, LIGHT_AREA_SHADOW * 0.85 * (0.45 + 0.55 * _light_area_night()))
    amber_growl_t -= delta
    if amber_growl_t <= 0.0:
        amber_growl_t = randf_range(7.0, 12.0)
        cue_play("grunido_ambar")


func _close_client_peer() -> void:
    if net_peer != null:
        net_peer.close()
        net_peer = null
    if multiplayer != null and multiplayer.multiplayer_peer != null:
        multiplayer.multiplayer_peer = null


func _ui_begin_auth(action: String, host: String, port: int, user: String, password: String) -> void:
    net_mode = ""
    auth_ui_flow = false
    tutorial_reset()
    _close_client_peer()
    net_mode = "join"
    net_host = host
    net_port = port
    net_user = user
    net_pass = password
    net_name = user
    auth_auto_register = false
    auth_register_tried = false
    auth_ui_flow = true
    pending_auth_action = action
    account_state = "pending"
    account_error_code = ""
    account_error_message = ""
    account_error_data = {}
    pending_recovery_key = ""
    pending_recover_password = ""
    pending_server_world = []
    pending_valdoria_state = {}
    start_network()


func ui_submit_login(host: String, port: int, user: String, password: String) -> void:
    _ui_begin_auth("login", host, port, user, password)


func ui_submit_register(host: String, port: int, user: String, password: String) -> void:
    _ui_begin_auth("register", host, port, user, password)


func ui_submit_recover(host: String, port: int, user: String, recovery_key: String, new_password: String) -> void:
    _ui_begin_auth("recover", host, port, user, "")
    pending_recovery_key = recovery_key
    pending_recover_password = new_password


func ui_takeover() -> void:
    if net_peer == null or net_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
        if login_ui != null:
            login_ui.on_connect_failed()
        return
    pending_auth_action = "takeover"
    auth_auto_register = false
    account_state = "pending"
    account_error_code = ""
    account_error_message = ""
    account_error_data = {}
    rpc_id(1, "c2s_auth_takeover", net_user, net_pass, game_version(), net_name)


func ui_cancel_auth() -> void:
    net_mode = ""
    account_state = "none"
    character_id = 0
    character_hair_unlocks.clear()
    local_unlocks.clear()
    barber_pending = false
    tutorial_reset()
    auth_ui_flow = false
    pending_auth_action = "login"
    _close_client_peer()
    net_user = ""
    net_pass = ""
    pending_recovery_key = ""
    pending_recover_password = ""
    pending_server_world = []
    pending_valdoria_state = {}


# Fase C: personajes de la cuenta (listar, crear, borrar y elegir) por RPC.
func _ui_char_online() -> bool:
    return net_mode == "join" and net_peer != null and net_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func ui_char_list() -> void:
    if not _ui_char_online():
        if login_ui != null:
            login_ui.on_char_result(true, "list", "", {"characters": [], "max": AuthStore.MAX_CHARACTERS_PER_ACCOUNT})
        return
    rpc_id(1, "c2s_char_list")


func ui_char_create(cname: String, appearance: Dictionary) -> void:
    if not _ui_char_online():
        if login_ui != null:
            login_ui.on_char_result(false, "connection_lost", "", {})
        return
    rpc_id(1, "c2s_char_create", cname, appearance)


func ui_char_delete(cid: int) -> void:
    if not _ui_char_online():
        if login_ui != null:
            login_ui.on_char_result(false, "connection_lost", "", {})
        return
    rpc_id(1, "c2s_char_delete", cid)


func ui_char_select(cid: int) -> void:
    if not _ui_char_online():
        if login_ui != null:
            login_ui.on_char_result(false, "connection_lost", "", {})
        return
    rpc_id(1, "c2s_char_select", cid)


func ui_char_intro_seen(cid: int) -> void:
    if cid <= 0 or not _ui_char_online():
        return
    rpc_id(1, "c2s_char_intro_seen", cid)


func ui_enter_game_after_login() -> void:
    if login_ui != null:
        login_ui.visible = false
    _leave_menu_background()
    net_pass = ""
    pending_recovery_key = ""
    pending_recover_password = ""
    auth_ui_flow = false
    pending_auth_action = "login"
    if life != null:
        life.player_active = true
        life.remote = net_mode == "join"
        life.server_driven = net_mode == "join"
        life.local_pid = local_actor_id() if net_mode == "join" else 1
        if net_mode == "join" and not pending_server_world.is_empty():
            life.apply_server_state(pending_server_world)
            pending_server_world = []
    if net_mode == "join" and not pending_valdoria_state.is_empty():
        _apply_valdoria_state(pending_valdoria_state)
        pending_valdoria_state = {}
    notice_queue.clear()
    refresh(0.0)


func ui_host_local() -> Dictionary:
    if net_mode == "host" and net_peer != null:
        return {"ok": true, "port": net_port}
    net_mode = "host"
    dedicated = false
    net_port = NET_PORT
    net_name = "Anfitrion"
    save_env_off = SaveGame.disabled or OS.get_environment("AETHERION_NO_SAVE") == "1"
    start_network()
    if net_mode != "host" or net_peer == null:
        net_mode = ""
        return {"ok": false, "port": NET_PORT}
    if login_ui != null:
        login_ui.visible = false
    _leave_menu_background()
    save_profile_name = SaveGame.profile_slug(net_name)
    if saves_enabled():
        load_profile()
    life.player_active = true
    life.remote = false
    life.server_driven = false
    life.local_pid = 1
    notice_queue.clear()
    refresh(0.0)
    return {"ok": true, "port": net_port}


func ui_quit_game() -> void:
    if saves_enabled() and combat != null and quests != null:
        save_now()
    if net_mode == "host":
        _host_save_accounts()
    get_tree().quit()


# ---------- menú de pausa y cerrar sesión ----------

func open_pause_menu() -> void:
    if pause_open or menu_mode or dedicated or login_ui == null:
        return
    if quest_log_win != null and quest_log_win.visible:
        quest_log_win.close()
    pause_open = true
    click_move_active = false
    orbiting = false
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    login_ui.open_screen("pause", true)
    login_ui.visible = true
    refresh(0.0)


func close_pause_menu() -> void:
    if not pause_open:
        return
    pause_open = false
    if login_ui != null:
        login_ui.visible = false
    refresh(0.0)


func _reset_net_tables() -> void:
    peer_vitals.clear()
    net_states.clear()
    peer_auth_deadline.clear()
    pending_disconnects.clear()
    unauth_logged.clear()
    chat_last_ms.clear()
    groups.clear()
    peer_group.clear()
    group_invites.clear()
    group_view = {}
    peer_move.clear()
    peer_grace.clear()
    move_rejects.clear()
    trades.clear()
    trade_of.clear()
    trade_invites.clear()
    trade_view = {}
    pending_trade_results.clear()
    pending_buys.clear()
    pending_pickups.clear()
    quests_remote.clear()
    remote_bags.clear()
    progress_remote.clear()
    clear_remotes()
    _valdoria_sig = ""
    _valdoria_tick_t = 0.0


func ui_logout() -> void:
    if not dedicated and saves_enabled():
        cue_play("guardar")
    # Guarda el personaje, cierra la conexión y vuelve al menú de inicio.
    if dedicated:
        return
    pause_open = false
    orbiting = false
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    if saves_enabled():
        save_now()
    var was_host := net_mode == "host"
    var was_join := net_mode == "join"
    if was_host:
        _host_save_accounts()
    if was_join:
        _close_client_peer()
    net_mode = ""
    net_status = "un jugador"
    net_user = ""
    net_pass = ""
    account_state = "none"
    account_name = ""
    account_id = 0
    character_id = 0
    character_hair_unlocks.clear()
    local_unlocks.clear()
    barber_pending = false
    account_error_code = ""
    account_error_message = ""
    auth_ui_flow = false
    auth_auto_register = false
    pending_auth_action = "login"
    pending_recovery_key = ""
    pending_recover_password = ""
    pending_server_world = []
    pending_valdoria_state = {}
    if was_host:
        if net_peer != null:
            net_peer.close()
            net_peer = null
        if multiplayer.multiplayer_peer != null:
            multiplayer.multiplayer_peer = null
    _reset_net_tables()
    if life != null:
        life.clear_loot()
    _enter_menu_mode(false, false)
    if login_ui != null:
        login_ui.visible = true
        login_ui.open_screen("menu", true)


# ---------- héroe pixel-art ----------

func frames_for(sheet_name: String, cell: int) -> SpriteFrames:
    var key := "%s|%d" % [sheet_name, cell]
    if sheet_frames.has(key):
        return sheet_frames[key]
    var tex: Texture2D = load("res://assets/wardrobe/%s.png" % sheet_name)
    var frames := SpriteFrames.new()
    frames.remove_animation("default")
    for anim_name in HERO_ANIMS:
        var start: int = HERO_ANIMS[anim_name][0]
        var count: int = HERO_ANIMS[anim_name][1]
        var speed: float = HERO_ANIMS[anim_name][2]
        for row in HERO_ROWS.size():
            var anim := "%s_%d" % [anim_name, row]
            frames.add_animation(anim)
            frames.set_animation_speed(anim, speed)
            frames.set_animation_loop(anim, true)
            for i in count:
                var atlas := AtlasTexture.new()
                atlas.atlas = tex
                atlas.region = Rect2((start + i) * cell, row * cell, cell, cell)
                frames.add_frame(anim, atlas)
    # animación de muerte: columnas 10-13 de cada hoja (8 direcciones)
    var cols := int(round(float(tex.get_width()) / float(cell)))
    if cols >= 14:
        for row in HERO_ROWS.size():
            var danim := "death_%d" % row
            frames.add_animation(danim)
            frames.set_animation_speed(danim, 9.0)
            frames.set_animation_loop(danim, false)
            for i in 4:
                var datlas := AtlasTexture.new()
                datlas.atlas = tex
                datlas.region = Rect2((10 + i) * cell, row * cell, cell, cell)
                frames.add_frame(danim, datlas)
    sheet_frames[key] = frames
    return frames

func attack_frames_for(sheet_name: String, cell: int) -> SpriteFrames:
    var key := "%s|atk|%d" % [sheet_name, cell]
    if sheet_frames.has(key):
        return sheet_frames[key]
    var tex: Texture2D = load("res://assets/wardrobe/%s.png" % sheet_name)
    var frames := SpriteFrames.new()
    frames.remove_animation("default")
    for row in HERO_ROWS.size():
        var anim := "attack_%d" % row
        frames.add_animation(anim)
        frames.set_animation_speed(anim, 20.0)
        frames.set_animation_loop(anim, false)
        for i in 4:
            var atlas := AtlasTexture.new()
            atlas.atlas = tex
            atlas.region = Rect2(i * cell, row * cell, cell, cell)
            frames.add_frame(anim, atlas)
    sheet_frames[key] = frames
    return frames

func make_sprite(sprite_frames: SpriteFrames, cell: int, priority: int) -> AnimatedSprite3D:
    var s := AnimatedSprite3D.new()
    s.sprite_frames = sprite_frames
    s.pixel_size = HERO_PIXEL_SIZE
    s.offset = Vector2(0, 15) if cell == 32 else Vector2(0, 23)
    s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
    s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
    s.shaded = true
    s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    s.render_priority = priority
    return s

func layer_sprite(sheet_name: String, cell: int, priority: int) -> AnimatedSprite3D:
    return make_sprite(frames_for(sheet_name, cell), cell, priority)

func weapon_sprite(sheet_name: String, cell: int, priority: int) -> AnimatedSprite3D:
    var s := layer_sprite(sheet_name, cell, priority)
    s.set_meta("weapon", true)
    return s

func swing_sprite(sheet_name: String, cell: int, priority: int) -> AnimatedSprite3D:
    var s := make_sprite(attack_frames_for(sheet_name, cell), cell, priority)
    s.set_meta("swing", true)
    s.visible = false
    return s

# Material de paleta de 3 tonos (mismo criterio que char_tex.gd para la interfaz).
# El shader espacial recibe la hoja en gris (tex) y el rectángulo UV de la celda (uv_rect).
func palette_material(kind_key: String, pal: Array, sheet_tex: Texture2D, mode: int = 0, bias: float = 0.0) -> ShaderMaterial:
    var key := "%s|%s|%s|%s|%d|%s|%.4f" % [kind_key, pal[0].to_html(), pal[1].to_html(), pal[2].to_html(), mode, str(sheet_tex.resource_path), bias]
    if palette_mats.has(key):
        return palette_mats[key]
    var m := ShaderMaterial.new()
    m.shader = CHAR_PALETTE_SHADER
    m.set_shader_parameter("col_light", pal[0])
    m.set_shader_parameter("col_mid", pal[1])
    m.set_shader_parameter("col_dark", pal[2])
    m.set_shader_parameter("color_mode", mode)
    m.set_shader_parameter("layer_bias", bias)
    m.set_shader_parameter("tex", sheet_tex)
    palette_mats[key] = m
    return m


# Separación hacia la cámara por capa (prioridad -1..11 -> 0.006..0.078): el shader es
# transparente y las capas son coplanares; más cerca = se dibuja encima.
func layer_bias_for(priority: int) -> float:
    return (float(priority) + 2.0) * 0.006


func palette_sprite(sheet_name: String, cell: int, priority: int, kind_key: String, pal: Array, passthrough: bool = false) -> AnimatedSprite3D:
    var s := layer_sprite(sheet_name, cell, priority)
    var sheet_tex: Texture2D = load("res://assets/wardrobe/%s.png" % sheet_name)
    s.material_override = palette_material(kind_key, pal, sheet_tex, 1 if passthrough else 0, layer_bias_for(priority))
    return s


# Capa normal (ropa, equipo, armas) con el mismo material espacial para que todas las
# capas del aspecto nuevo compartan pipeline y orden de dibujo.
func sheet_sprite(sheet_name: String, cell: int, priority: int) -> AnimatedSprite3D:
    var s := layer_sprite(sheet_name, cell, priority)
    var sheet_tex: Texture2D = load("res://assets/wardrobe/%s.png" % sheet_name)
    s.material_override = palette_material("raw", [Color.WHITE, Color.WHITE, Color.WHITE], sheet_tex, 2, layer_bias_for(priority))
    return s


func weapon_sheet_sprite(sheet_name: String, cell: int, priority: int) -> AnimatedSprite3D:
    var s := sheet_sprite(sheet_name, cell, priority)
    s.set_meta("weapon", true)
    return s


func swing_sheet_sprite(sheet_name: String, cell: int, priority: int) -> AnimatedSprite3D:
    var s := make_sprite(attack_frames_for(sheet_name, cell), cell, priority)
    var sheet_tex: Texture2D = load("res://assets/wardrobe/%s.png" % sheet_name)
    s.material_override = palette_material("raw", [Color.WHITE, Color.WHITE, Color.WHITE], sheet_tex, 2, layer_bias_for(priority))
    s.set_meta("swing", true)
    s.visible = false
    return s


func barber_cost() -> int:
    return BARBER_COST_AUREUS

func _barber_fantasy_ids() -> Array:
    var out: Array = []
    for i in range(CharacterLooks.NATURAL_HAIR_COLORS, CharacterLooks.HAIR_COLORS.size()):
        out.append(i)
    return out

func _barber_color_name(item_id: int) -> String:
    return Texts.t("clooks.hair_color.%d" % item_id)

# true si el personaje puede lucir ese color de pelo/barba (naturales o desbloqueados).
func hair_color_unlocked(item_id: int) -> bool:
    if CharacterLooks.is_natural_color(item_id):
        return true
    if item_id < CharacterLooks.NATURAL_HAIR_COLORS or item_id >= CharacterLooks.HAIR_COLORS.size():
        return false
    if character_id > 0:
        return character_hair_unlocks.has(item_id)
    return local_unlocks.has(item_id)

func _local_unlock_rows() -> Array:
    var out: Array = []
    var stamp := Time.get_datetime_string_from_system(false, true)
    for id in local_unlocks:
        out.append({"item_type": "hair_color", "item_id": int(id), "source": "barber", "unlocked_at": stamp})
    return out

# Recorre solo los colores permitidos (naturales + desbloqueados) al pulsar las flechas.
func cycle_unlocked_color(cur: int, step: int) -> int:
    var allowed: Array = []
    for ci in CharacterLooks.HAIR_COLORS.size():
        if hair_color_unlocked(ci):
            allowed.append(ci)
    if allowed.is_empty():
        return cur
    var idx: int = maxi(0, allowed.find(cur))
    return int(allowed[posmod(idx + step, allowed.size())])

func mount_key(lk: Dictionary) -> String:
    if lk["outfit"] != "aventurero":
        return lk["outfit"]
    return lk["clothes"]

func empty_gear() -> Dictionary:
    return {"cabeza": "", "amuleto": "", "armadura": "", "mano_derecha": "", "mano_izquierda": "", "botas": ""}

func equip_ids() -> Dictionary:
    # Objetos con gráfico sobre el personaje (ropa_viaje, botas_viaje y "Ninguno" no dibujan capa).
    var out := empty_gear()
    if combat == null:
        return out
    var head: String = combat.equipped.get("cabeza", "")
    if head in ["casco_cuero", "yelmo_hierro", "yelmo_alba"]:
        out["cabeza"] = head
    var amulet: String = combat.equipped.get("amuleto", "")
    if amulet in ["amuleto_fuerza", "amuleto_bosque", "talisman_hierro"]:
        out["amuleto"] = amulet
    var armor: String = combat.equipped.get("armadura", "")
    if armor in ["armadura_cuero", "coraza_placas"]:
        out["armadura"] = armor
    var shield: String = combat.equipped.get("mano_izquierda", "")
    if shield in ["escudo_madera", "escudo_acero", "escudo_torre"]:
        out["mano_izquierda"] = shield
    var boots: String = combat.equipped.get("botas", "")
    if boots in ["botas_cuero", "grebas_placas"]:
        out["botas"] = boots
    var weapon: String = combat.equipped.get("mano_derecha", "")
    if weapon in ["espada_hierro", "espada_acero", "hacha_guerra", "daga", "lanza", "mazo", "baston_arcano"]:
        out["mano_derecha"] = weapon
    return out

func build_visual(lk: Dictionary, with_gear: bool = true) -> Node3D:
    var root := Node3D.new()
    var gear := equip_ids() if with_gear else empty_gear()
    if lk["mount"] != "ninguna":
        var mk := mount_key(lk)
        root.add_child(layer_sprite("mount_%s_%s" % [lk["mount"], mk], 48, 0))
        root.add_child(layer_sprite("ride_%s" % mk, 48, 1))
        if gear["armadura"] != "":
            root.add_child(layer_sprite("ride%s" % gear["armadura"], 48, 2))
        if gear["botas"] != "":
            root.add_child(layer_sprite("ride%s" % gear["botas"], 48, 3))
        root.add_child(layer_sprite("mounthead_%s" % lk["mount"], 48, 4))
        if lk["outfit"] == "aventurero" and lk["hair"] != "calvo":
            root.add_child(layer_sprite("ridehair_%s_%s" % [lk["hair"], lk["hair_color"]], 48, 5))
        if lk["mask"] != "ninguna":
            root.add_child(layer_sprite("ridemask_%s" % lk["mask"], 48, 6))
        if gear["mano_izquierda"] != "":
            root.add_child(layer_sprite("ride%s" % gear["mano_izquierda"], 48, 7))
        if gear["cabeza"] != "":
            root.add_child(layer_sprite("ride%s" % gear["cabeza"], 48, 8))
        if gear["amuleto"] != "":
            root.add_child(layer_sprite("ride%s" % gear["amuleto"], 48, 9))
        if gear["mano_derecha"] != "":
            root.add_child(weapon_sprite("ride%s" % gear["mano_derecha"], 48, 10))
            root.add_child(swing_sprite("rideswing_%s" % gear["mano_derecha"], 48, 10))
    elif lk["outfit"] == "aventurero" and CharacterLooks.look_has_new(lk):
        # Aspecto de creación: cuerpo A/B, piel, ojos, pelo atrás + pelo, barba.
        var hi := clampi(int(lk["hair_id"]), 0, CharacterLooks.HAIR_STYLES.size() - 1)
        var hc := clampi(int(lk["hair_color_id"]), 0, CharacterLooks.HAIR_COLORS.size() - 1)
        var bd := clampi(int(lk["beard"]), 0, CharacterLooks.BEARD_COUNT - 1)
        var bm := int(lk.get("beard_match", 1))
        var bc := hc if bm == 1 else clampi(int(lk.get("beard_color_id", 0)), 0, CharacterLooks.HAIR_COLORS.size() - 1)
        var body := clampi(int(lk["body"]), 0, CharacterLooks.BODY_COUNT - 1)
        var sk := clampi(int(lk["skin"]), 0, CharacterLooks.SKINS.size() - 1)
        var ey := clampi(int(lk["eyes"]), 0, CharacterLooks.EYES.size() - 1)
        var hair_pal: Array = CharacterLooks.palette("hair_color", hc)
        # Capas de atrás a delante; layer_bias_for(priority) las separa hacia la cámara.
        if CharacterLooks.HAIR_BACK.has(hi):
            root.add_child(palette_sprite("char_hairback_%d" % hi, 32, -1, "hairback_%d_%d" % [hi, hc], hair_pal))
        root.add_child(palette_sprite("char_body_%s" % ("b" if body == 1 else "a"), 32, 0, "skin_%d" % sk, CharacterLooks.palette("skin", sk), true))
        root.add_child(palette_sprite("char_eyes", 32, 1, "eyes_%d" % ey, CharacterLooks.palette("eyes", ey)))
        var ck := str(lk["clothes"])
        var csheet := "clothes_%s" % ck
        if body == 1 and ResourceLoader.exists("res://assets/wardrobe/clothes_%s_b.png" % ck):
            csheet = "clothes_%s_b" % ck
        root.add_child(sheet_sprite(csheet, 32, 2))
        if gear["armadura"] != "":
            root.add_child(sheet_sprite("equip_%s" % gear["armadura"], 32, 3))
        if gear["botas"] != "":
            root.add_child(sheet_sprite("equip_%s" % gear["botas"], 32, 4))
        if hi != 0:
            root.add_child(palette_sprite("char_hair_%d" % hi, 32, 5, "hair_%d_%d" % [hi, hc], hair_pal))
        if bd != 0:
            root.add_child(palette_sprite("char_beard_%d" % bd, 32, 6, "beard_%d_%d" % [bd, bc], CharacterLooks.palette("hair_color", bc)))
        if lk["mask"] != "ninguna":
            root.add_child(sheet_sprite("mask_%s" % lk["mask"], 32, 7))
        if gear["mano_izquierda"] != "":
            root.add_child(sheet_sprite("equip_%s" % gear["mano_izquierda"], 32, 8))
        if gear["cabeza"] != "":
            root.add_child(sheet_sprite("equip_%s" % gear["cabeza"], 32, 9))
        if gear["amuleto"] != "":
            root.add_child(sheet_sprite("equip_%s" % gear["amuleto"], 32, 10))
        if gear["mano_derecha"] != "":
            root.add_child(weapon_sheet_sprite("equip_%s" % gear["mano_derecha"], 32, 11))
            root.add_child(swing_sheet_sprite("swing_%s" % gear["mano_derecha"], 32, 11))
    elif lk["outfit"] == "aventurero":
        root.add_child(layer_sprite("body", 32, 0))
        root.add_child(layer_sprite("clothes_%s" % lk["clothes"], 32, 1))
        if gear["armadura"] != "":
            root.add_child(layer_sprite("equip_%s" % gear["armadura"], 32, 2))
        if gear["botas"] != "":
            root.add_child(layer_sprite("equip_%s" % gear["botas"], 32, 3))
        root.add_child(layer_sprite("hair_%s_%s" % [lk["hair"], lk["hair_color"]], 32, 4))
        if lk["mask"] != "ninguna":
            root.add_child(layer_sprite("mask_%s" % lk["mask"], 32, 5))
        if gear["mano_izquierda"] != "":
            root.add_child(layer_sprite("equip_%s" % gear["mano_izquierda"], 32, 6))
        if gear["cabeza"] != "":
            root.add_child(layer_sprite("equip_%s" % gear["cabeza"], 32, 7))
        if gear["amuleto"] != "":
            root.add_child(layer_sprite("equip_%s" % gear["amuleto"], 32, 8))
        if gear["mano_derecha"] != "":
            root.add_child(weapon_sprite("equip_%s" % gear["mano_derecha"], 32, 9))
            root.add_child(swing_sprite("swing_%s" % gear["mano_derecha"], 32, 9))
    else:
        root.add_child(layer_sprite("outfit_%s" % lk["outfit"], 32, 0))
        if gear["armadura"] != "":
            root.add_child(layer_sprite("equip_%s" % gear["armadura"], 32, 2))
        if gear["botas"] != "":
            root.add_child(layer_sprite("equip_%s" % gear["botas"], 32, 3))
        if gear["mano_izquierda"] != "":
            root.add_child(layer_sprite("equip_%s" % gear["mano_izquierda"], 32, 6))
        if gear["cabeza"] != "":
            root.add_child(layer_sprite("equip_%s" % gear["cabeza"], 32, 7))
        if gear["amuleto"] != "":
            root.add_child(layer_sprite("equip_%s" % gear["amuleto"], 32, 8))
        if gear["mano_derecha"] != "":
            root.add_child(weapon_sprite("equip_%s" % gear["mano_derecha"], 32, 9))
            root.add_child(swing_sprite("swing_%s" % gear["mano_derecha"], 32, 9))
    return root

func apply_look_anim(root: Node3D, anim_name: String, dir: int) -> void:
    if root == null:
        return
    for ch in root.get_children():
        if ch is AnimatedSprite3D and not ch.has_meta("swing"):
            apply_hero_anim(ch, anim_name, dir)

func look_code() -> String:
    var base := "%s|%s|%s|%s|%s|%s" % [look["outfit"], look["clothes"], look["hair"], look["hair_color"], look["mask"], look["mount"]]
    if CharacterLooks.look_has_new(look):
        return base + "|%d|%d|%d|%d|%d|%d|%d|%d" % [int(look["body"]), int(look["skin"]), int(look["hair_id"]), int(look["hair_color_id"]), int(look["beard"]), int(look["beard_color_id"]), int(look["beard_match"]), int(look["eyes"])]
    return base

# Código de aspecto de un look dado (pruebas y utilidades sin cambiar el look actual).
func look_code_of(lk: Dictionary) -> String:
    var saved: Dictionary = look
    look = lk
    var code := look_code()
    look = saved
    return code


func look_from_code(code: String) -> Dictionary:
    var p := code.split("|")
    if p.size() != 6 and p.size() != 14:
        return {"outfit": "aventurero", "clothes": "verde", "hair": "corto", "hair_color": "castano", "mask": "ninguna", "mount": "ninguna"}
    var mount_code: String = p[5] if LOOK_MOUNTS.has(p[5]) else "ninguna"
    if p[0] == "vaca" and mount_code == "ninguna":
        mount_code = "vaca"
    var out := {
        "outfit": p[0] if LOOK_OUTFITS.has(p[0]) else "aventurero",
        "clothes": p[1] if LOOK_CLOTHES.has(p[1]) else "verde",
        "hair": p[2] if LOOK_HAIRS.has(p[2]) else "corto",
        "hair_color": p[3] if LOOK_HAIR_COLORS.has(p[3]) else "castano",
        "mask": p[4] if LOOK_MASKS.has(p[4]) else "ninguna",
        "mount": mount_code,
    }
    if p.size() == 14:
        # Aspecto de creación (8 campos extra): se sanea con la misma regla que el resto.
        var app := {
            "version": CharacterLooks.VERSION,
            "body": str(p[6]).to_int(), "skin": str(p[7]).to_int(), "hair": str(p[8]).to_int(),
            "hair_color": str(p[9]).to_int(), "beard": str(p[10]).to_int(), "beard_color": str(p[11]).to_int(),
            "beard_match": 1 if str(p[12]).to_int() != 0 else 0, "eyes": str(p[13]).to_int(),
        }
        var clean: Dictionary = CharacterLooks.sanitize(app)
        out["body"] = int(clean["body"])
        out["skin"] = int(clean["skin"])
        out["hair_id"] = int(clean["hair"])
        out["hair_color_id"] = int(clean["hair_color"])
        out["beard"] = int(clean["beard"])
        out["beard_color_id"] = int(clean["beard_color"])
        out["beard_match"] = int(clean["beard_match"])
        out["eyes"] = int(clean["eyes"])
    return out

func look_options() -> Dictionary:
    return {
        "outfit": LOOK_OUTFITS, "clothes": LOOK_CLOTHES, "hair": LOOK_HAIRS,
        "hair_color": LOOK_HAIR_COLORS, "mask": LOOK_MASKS, "mount": LOOK_MOUNTS,
    }

func rebuild_look() -> void:
    if look_root != null:
        actor.remove_child(look_root)
        look_root.queue_free()
    swing_on = false
    attack_t = 0.0
    look_root = build_visual(look)
    actor.add_child(look_root)
    if shadow != null:
        var big: bool = look["mount"] != "ninguna"
        shadow.scale = Vector3(1.5, 1.5, 1.0) if big else Vector3.ONE
    if combat != null and combat.state != Combat.State.ALIVE:
        apply_look_anim(look_root, "death", facing)
    else:
        apply_look_anim(look_root, motion, facing)
    if net_mode != "":
        net_send = NET_TICK

# Pasa un aspecto antiguo (sin claves numéricas) al aspecto v1 conservando peinado y color.
func ensure_new_look() -> void:
    if CharacterLooks.look_has_new(look):
        return
    var app: Dictionary = CharacterLooks.from_look(look)
    look["body"] = int(app["body"])
    look["skin"] = int(app["skin"])
    look["hair_id"] = int(app["hair"])
    look["hair_color_id"] = int(app["hair_color"])
    look["beard"] = int(app["beard"])
    look["beard_color_id"] = int(app["beard_color"])
    look["beard_match"] = int(app["beard_match"])
    look["eyes"] = int(app["eyes"])
    look["hair"] = str(CharacterLooks.LEGACY_HAIR[int(app["hair"])])
    look["hair_color"] = str(CharacterLooks.LEGACY_HAIR_COLOR[int(app["hair_color"])])

func cycle_look(field: String, keys: Array) -> void:
    cycle_look_dir(field, keys, 1)

# Copia un aspecto v1 al look del juego manteniendo las claves antiguas y rehace el visual.
func _apply_aspect_look(app: Dictionary) -> void:
    look["body"] = int(app["body"])
    look["skin"] = int(app["skin"])
    look["hair_id"] = int(app["hair"])
    look["hair_color_id"] = int(app["hair_color"])
    look["beard"] = int(app["beard"])
    look["beard_color_id"] = int(app["beard_color"])
    look["beard_match"] = int(app["beard_match"])
    look["eyes"] = int(app["eyes"])
    look["hair"] = str(CharacterLooks.LEGACY_HAIR[int(app["hair"])])
    look["hair_color"] = str(CharacterLooks.LEGACY_HAIR_COLOR[int(app["hair_color"])])
    rebuild_look()
    if net_mode != "":
        net_send = NET_TICK


# Fija un valor del aspecto v1 (botones y paletas de la ventana de personaje).
# Devuelve true si aplicó el cambio. Los colores de fantasía (12..15) no se pueden
# elegir en partida (se consiguen jugando) y el sexo se elige al crear el personaje.
func pick_look_value(field: String, value: int) -> bool:
    if not player_can_act():
        return false
    if not field in ["body", "skin", "hair", "hair_color", "beard", "beard_color", "beard_match", "eyes"]:
        return false
    if field == "body":
        return false
    if field in ["hair_color", "beard_color"] and not hair_color_unlocked(value):
        return false
    if not CharacterLooks.in_range(field, value):
        return false
    ensure_new_look()
    var app: Dictionary = CharacterLooks.from_look(look)
    if field == "beard_color" and int(app["beard_match"]) == 1:
        return false
    app[field] = value
    _apply_aspect_look(app)
    return true


# fields nuevos: body, skin, hair, hair_color, beard, beard_color, beard_match, eyes.
# Los colores de fantasía (12..15) no se ofrecen aquí: se consiguen jugando.
func cycle_look_dir(field: String, keys: Array, step: int) -> void:
    if not player_can_act():
        return
    if field in ["body", "skin", "hair", "hair_color", "beard", "beard_color", "beard_match", "eyes"]:
        if field == "body":
            # El sexo se elige al crear el personaje: no se cambia en partida.
            return
        ensure_new_look()
        var app: Dictionary = CharacterLooks.from_look(look)
        match field:
            "skin":
                app["skin"] = posmod(int(app["skin"]) + step, CharacterLooks.SKINS.size())
            "hair":
                app["hair"] = posmod(int(app["hair"]) + step, CharacterLooks.HAIR_STYLES.size())
            "hair_color":
                app["hair_color"] = cycle_unlocked_color(int(app["hair_color"]), step)
            "beard":
                app["beard"] = posmod(int(app["beard"]) + step, CharacterLooks.BEARD_COUNT)
            "beard_color":
                if int(app["beard_match"]) == 1:
                    return
                app["beard_color"] = cycle_unlocked_color(int(app["beard_color"]), step)
            "beard_match":
                app["beard_match"] = 1 - int(app["beard_match"])
            "eyes":
                app["eyes"] = posmod(int(app["eyes"]) + step, CharacterLooks.EYES.size())
        _apply_aspect_look(app)
        return
    var i: int = keys.find(look[field])
    look[field] = keys[posmod(i + step, keys.size())]
    rebuild_look()
    if net_mode != "":
        net_send = NET_TICK

func apply_shoot_look() -> void:
    var env := OS.get_environment("SHOT_LOOKS")
    if env == "":
        return
    for pair in env.split(","):
        var kv := pair.split("=")
        if kv.size() == 2 and look.has(kv[0]):
            look[kv[0]] = kv[1]

func make_shadow() -> MeshInstance3D:
    var quad := QuadMesh.new()
    quad.size = Vector2(0.95, 0.95)
    var m := MeshInstance3D.new()
    m.mesh = quad
    m.rotation_degrees.x = -90.0
    m.position.y = 0.03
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
    var mat := StandardMaterial3D.new()
    mat.albedo_texture = tex
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.disable_receive_shadows = true
    m.material_override = mat
    m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return m

# ---------- luces de área (jugador y Ámbar) ----------
# Luz cálida tenue que ilumina al personaje y un halo circular suave en el suelo:
# deja ver al personaje y a Ámbar en un área concreta sin puntos naranjas chillones.

func _light_area_night() -> float:
    if life == null:
        return 0.6
    var ph: Dictionary = life.day_phase()
    return clampf(float(ph.get("night", 0.0)), 0.0, 1.0)


func _make_ground_aura(size: float, alpha: float, color: Color = LIGHT_AREA_COLOR) -> Dictionary:
    var grad := Gradient.new()
    grad.offsets = PackedFloat32Array([0.0, 0.42, 0.78, 1.0])
    grad.colors = PackedColorArray([
        Color(color.r, color.g, color.b, alpha),
        Color(color.r, color.g, color.b, alpha * 0.62),
        Color(color.r, color.g, color.b, alpha * 0.16),
        Color(color.r, color.g, color.b, 0.0),
    ])
    var tex := GradientTexture2D.new()
    tex.gradient = grad
    tex.fill = GradientTexture2D.FILL_RADIAL
    tex.fill_from = Vector2(0.5, 0.5)
    tex.fill_to = Vector2(1.0, 0.5)
    tex.width = 128
    tex.height = 128
    var mat := StandardMaterial3D.new()
    mat.albedo_texture = tex
    mat.albedo_color = Color.WHITE
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
    mat.disable_receive_shadows = true
    var quad := QuadMesh.new()
    quad.size = Vector2(size, size)
    var mi := MeshInstance3D.new()
    mi.mesh = quad
    mi.rotation_degrees.x = -90.0
    mi.material_override = mat
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return {"node": mi, "mat": mat}


func _ensure_player_light() -> void:
    if actor == null or player_light != null:
        return
    player_light = OmniLight3D.new()
    player_light.name = "LuzJugador"
    player_light.position = Vector3(0.0, 1.15, 0.0)
    player_light.light_color = LIGHT_AREA_COLOR
    player_light.light_energy = PLAYER_LIGHT_ENERGY
    player_light.omni_range = PLAYER_LIGHT_RANGE
    player_light.omni_attenuation = 1.1
    player_light.light_specular = 0.15
    player_light.shadow_enabled = false
    actor.add_child(player_light)
    var aura := _make_ground_aura(PLAYER_AURA_SIZE, LIGHT_AREA_SHADOW)
    player_aura = aura["node"]
    player_aura_mat = aura["mat"]
    player_aura.name = "AuraJugador"
    player_aura.position = Vector3(0.0, 0.02, 0.0)
    actor.add_child(player_aura)


func _update_player_light() -> void:
    if player_light == null:
        return
    var nk := _light_area_night()
    # El sprite mira a la cámara: la luz se acerca al lado de la cámara para
    # iluminar la cara visible del personaje y no solo la parte de arriba.
    var cb := Vector3(sin(yaw), 0.0, cos(yaw))
    player_light.position = Vector3(cb.x * 0.55, 1.15, cb.z * 0.55)
    player_light.light_energy = PLAYER_LIGHT_ENERGY * (0.45 + 0.55 * nk)
    if player_aura_mat != null:
        player_aura_mat.albedo_color = Color(1.0, 1.0, 1.0, LIGHT_AREA_SHADOW * (0.4 + 0.6 * nk))

func apply_hero_anim(sprite: AnimatedSprite3D, anim_name: String, dir: int) -> void:
    var want := "%s_%d" % [anim_name, dir]
    if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(want):
        return
    # La animación de muerte no se repite al terminar: se queda en el último fotograma.
    if sprite.animation != want or (not sprite.is_playing() and not anim_name.begins_with("death")):
        sprite.play(want)

# Índice de fila: 0=S, 1=SE, 2=E, 3=NE, 4=N, 5=NW, 6=W, 7=SW (d es el vector de entrada en pantalla: x derecha, y hacia abajo).
func facing_from(d: Vector2) -> int:
    var bearing := atan2(d.x, d.y)
    return posmod(int(round(bearing / (PI / 4.0))), 8)

# ---------- terreno y movimiento ----------

func inside(f: Dictionary,x: float,z: float) -> bool:
    return x>=f.x-.00001 and x<=f.X+.00001 and z>=f.z-.00001 and z<=f.Z+.00001

func level(f: Dictionary,x: float,z: float) -> float:
    if f.axis=="x": return lerpf(f.y,f.end,(x-f.x)/(f.X-f.x))
    if f.axis=="z": return lerpf(f.y,f.end,(z-f.z)/(f.Z-f.z))
    return f.y

# Indice espacial de suelos y solidos por celdas de 8 m: ground() y la navegacion solo
# recorren los candidatos de la celda en vez de las 308+495 entradas completas.
func _phys_key(x: float, z: float) -> Vector2i:
    return Vector2i(int(floor(x / PHYS_CELL)), int(floor(z / PHYS_CELL)))

func _phys_ensure_index() -> void:
    var nf: int = world.floors.size()
    var ns: int = world.solids.size()
    if nf == _phys_floor_count and ns == _phys_solid_count:
        return
    _phys_floor_count = nf
    _phys_solid_count = ns
    _phys_floor_grid.clear()
    _phys_solid_grid.clear()
    nav_cell_blocks.clear()
    nav_solid_blocks.clear()
    for i in nf:
        var f: Dictionary = world.floors[i]
        var i0 := int(floor(float(f.x) / PHYS_CELL))
        var i1 := int(floor(float(f.X) / PHYS_CELL))
        var j0 := int(floor(float(f.z) / PHYS_CELL))
        var j1 := int(floor(float(f.Z) / PHYS_CELL))
        for j in range(j0, j1 + 1):
            for ii in range(i0, i1 + 1):
                var key := Vector2i(ii, j)
                if _phys_floor_grid.has(key):
                    _phys_floor_grid[key].append(i)
                else:
                    _phys_floor_grid[key] = [i]
    for i in ns:
        var s: Dictionary = world.solids[i]
        var i0 := int(floor(float(s.x) / SOLID_CELL))
        var i1 := int(floor(float(s.X) / SOLID_CELL))
        var j0 := int(floor(float(s.z) / SOLID_CELL))
        var j1 := int(floor(float(s.Z) / SOLID_CELL))
        for j in range(j0, j1 + 1):
            for ii in range(i0, i1 + 1):
                var key := Vector2i(ii, j)
                if _phys_solid_grid.has(key):
                    _phys_solid_grid[key].append(i)
                else:
                    _phys_solid_grid[key] = [i]

func _solid_key(x: float, z: float) -> Vector2i:
    return Vector2i(int(floor(x / SOLID_CELL)), int(floor(z / SOLID_CELL)))

# Solidos de una celda de 4 m en bloque plano: 8 numeros por solido (tipo 0 caja /
# 1 pendiente, x, X, z, Z, y, top, indice en world.solids). Los desactivados se omiten.
func _nav_solid_cell(cx: int, cz: int) -> PackedFloat64Array:
    var key := Vector2i(cx, cz)
    var blk = nav_solid_blocks.get(key)
    if blk != null:
        return blk
    _phys_ensure_index()
    var lst = _phys_solid_grid.get(key)
    var out := PackedFloat64Array()
    if lst != null:
        for si in lst:
            var s_i := int(si)
            var s: Dictionary = world.solids[s_i]
            if bool(s.get("disabled", false)):
                continue
            var has_slope: bool = s.get("slope") != null
            out.append(1.0 if has_slope else 0.0)
            out.append(float(s.x))
            out.append(float(s.X))
            out.append(float(s.z))
            out.append(float(s.Z))
            out.append(float(s.get("y", 0.0)))
            out.append(float(s.get("top", s.get("y", 0.0))))
            out.append(float(s_i))
    nav_solid_blocks[key] = out
    return out


# Distancia del centro (x,z) a los solidos que bloquean a la altura h, limitada a limit.
# Solo consulta las celdas de 4 m que pueden contener un solido a menos de limit; usa
# los bloques planos por celda con la misma condicion que antes.
func _nav_solid_clearance(x: float, z: float, h: float, limit: float) -> float:
    var i0 := int(floor((x - limit) / SOLID_CELL))
    var i1 := int(floor((x + limit) / SOLID_CELL))
    var j0 := int(floor((z - limit) / SOLID_CELL))
    var j1 := int(floor((z + limit) / SOLID_CELL))
    var best := limit
    var early := minf(NAV_CLEAR_MIN, limit)
    for jj in range(j0, j1 + 1):
        for ii in range(i0, i1 + 1):
            var rec: PackedFloat64Array = _nav_solid_cell(ii, jj)
            var n := rec.size()
            var m := 0
            while m < n:
                var top := rec[m + 6]
                if rec[m] > 0.5:
                    var sd: Dictionary = world.solids[int(rec[m + 7])]
                    top = level(sd.slope, x, z) - 0.29
                if h < top - 0.00001 and h + body_height > rec[m + 5] + 0.00001:
                    var dx := maxf(maxf(rec[m + 1] - x, 0.0), x - rec[m + 2])
                    var dz := maxf(maxf(rec[m + 3] - z, 0.0), z - rec[m + 4])
                    var d2 := dx * dx + dz * dz
                    if d2 < best * best:
                        best = sqrt(d2)
                        if best < early:
                            return best
                m += 8
    return best

func ground(x: float,z: float,h: float) -> float:
    _phys_ensure_index()
    var key := _phys_key(x, z)
    var fl: Array = _phys_floor_grid.get(key, [])
    var best := max_step+.00001
    var y := INF
    for fi in fl:
        var f: Dictionary = world.floors[int(fi)]
        if not inside(f,x,z): continue
        var value := level(f,x,z)
        var diff := absf(value-h)
        if diff<best or (f.axis!="" and diff<=max_step):
            best = diff
            y = value
    if is_inf(y): return INF
    var sl: Array = _phys_solid_grid.get(_solid_key(x, z), [])
    for si in sl:
        var b: Dictionary = world.solids[int(si)]
        if bool(b.get("disabled", false)): continue
        if not inside(b,x,z): continue
        var top: float = level(b.slope,x,z)-.29 if b.get("slope") else b.top
        if y<top-.00001 and y+body_height>b.y+.00001: return INF
    for fi in fl:
        var f: Dictionary = world.floors[int(fi)]
        if inside(f,x,z):
            var cap := level(f,x,z)
            if cap>y+max_step and cap-f.thickness<y+body_height-.00001: return INF
    return y

# ---------- Fase A: superficies del suelo y visor de zonas (F3) ----------

func surface_at(x: float, z: float) -> String:
    if CityE.in_city(x, z):
        var cs: Dictionary = CityE.surface_at(x, z)
        if not cs.is_empty():
            return str(cs.get("surface", "piedra"))
    if footsteps == null:
        return "hierba"
    return footsteps.surface_at(x, z)

func toggle_surface_debug(force = null) -> bool:
    var want := not surface_debug_on
    if force != null:
        want = bool(force)
    surface_debug_on = want
    if want:
        if surface_debug_root == null:
            _build_surface_debug()
        if surface_debug_root != null:
            surface_debug_root.visible = true
    elif surface_debug_root != null:
        surface_debug_root.visible = false
    refresh(0.0)
    return surface_debug_on

func _surface_floor_y(x: float, z: float) -> float:
    for f in world.floors:
        if inside(f, x, z):
            return level(f, x, z)
    return 0.0

func _build_surface_debug() -> void:
    surface_debug_root = Node3D.new()
    surface_debug_root.name = "SuperficiesDebug"
    add_child(surface_debug_root)
    if footsteps == null:
        return
    var idx := 0
    for zone in footsteps.zones_for_debug():
        var pts: PackedVector2Array = zone["points"]
        if pts.size() < 3:
            continue
        var centroid := Vector2.ZERO
        for p in pts:
            centroid += p
        centroid /= float(pts.size())
        var base_y := _surface_floor_y(centroid.x, centroid.y)
        var lift := 0.045 + float(int(zone["priority"])) * 0.0012 + float(idx) * 0.0002
        var surf := str(zone["surface"])
        var col: Color = footsteps.surface_color(surf)
        var y := base_y + lift
        var fill := MeshInstance3D.new()
        fill.name = "Zona_" + str(zone["id"])
        fill.mesh = _surface_fill_mesh(pts, y)
        var mat := StandardMaterial3D.new()
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.cull_mode = BaseMaterial3D.CULL_DISABLED
        mat.albedo_color = Color(col.r, col.g, col.b, 0.46)
        mat.disable_receive_shadows = true
        fill.material_override = mat
        fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        surface_debug_root.add_child(fill)
        var border := MeshInstance3D.new()
        border.name = "Borde_" + str(zone["id"])
        border.mesh = _surface_outline_mesh(pts, y + 0.004)
        var lmat := StandardMaterial3D.new()
        lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        lmat.albedo_color = Color(1.0, 0.96, 0.84, 0.95)
        lmat.disable_receive_shadows = true
        border.material_override = lmat
        border.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        surface_debug_root.add_child(border)
        var label := Label3D.new()
        label.name = "Etiqueta_" + str(zone["id"])
        label.text = "%s · %s" % [str(zone["id"]), footsteps.surface_name(surf)]
        label.font_size = 22
        label.pixel_size = 0.009
        label.outline_size = 8
        label.modulate = Color(1.0, 0.98, 0.9)
        label.outline_modulate = Color(0.03, 0.04, 0.06, 0.95)
        label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        label.no_depth_test = true
        label.position = Vector3(centroid.x, y + 0.32, centroid.y)
        surface_debug_root.add_child(label)
        idx += 1
    surface_debug_root.visible = surface_debug_on

func _surface_fill_mesh(pts: PackedVector2Array, y: float) -> ArrayMesh:
    var mesh := ArrayMesh.new()
    var tris := Geometry2D.triangulate_polygon(pts)
    if tris.is_empty():
        return mesh
    var verts := PackedVector3Array()
    for p in pts:
        verts.append(Vector3(p.x, y, p.y))
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = verts
    arrays[Mesh.ARRAY_INDEX] = tris
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    return mesh

func _surface_outline_mesh(pts: PackedVector2Array, y: float) -> ArrayMesh:
    var mesh := ArrayMesh.new()
    var verts := PackedVector3Array()
    var n := pts.size()
    for i in n:
        var a := pts[i]
        var b := pts[(i + 1) % n]
        verts.append(Vector3(a.x, y, a.y))
        verts.append(Vector3(b.x, y, b.y))
    if verts.is_empty():
        return mesh
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = verts
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
    return mesh

# ---------- Fase B: pasos (sonido) ----------

# Capa base de la animacion del heroe (sin el arco de ataque).
func _hero_step_sprite(root: Node3D) -> AnimatedSprite3D:
    if root == null:
        return null
    for ch in root.get_children():
        if ch is AnimatedSprite3D and not ch.has_meta("swing"):
            return ch
    return null

# Fotograma de apoyo: 1 y 3 de cada ciclo de 4 (columnas 3 y 5 al caminar, 7 y 9 al correr).
func _is_support_frame(anim: String, frame: int) -> bool:
    if footsteps == null:
        return false
    return footsteps.support_frames(anim).has(frame)

func _reset_local_step_state() -> void:
    local_step_state["anim"] = ""
    local_step_state["frame"] = -1
    if footstep_audio != null:
        footstep_audio.reset_local()

# Fase C: estado ya sincronizado del clima, los charcos, la montura y el equipo.
func _weather_wet() -> bool:
    if life == null or footsteps == null:
        return false
    return footsteps.is_wet(float(life.rain_amount), float(life.storm_amount))

func _in_puddle_at(pos: Vector3) -> bool:
    if town == null or footsteps == null:
        return false
    if float(town.puddle) < float(footsteps.puddle_threshold):
        return false
    return town.puddle_at(pos.x, pos.z, pos.y)

func _local_mounted() -> bool:
    return look != null and str(look.get("mount", "ninguna")) != "ninguna"

func _local_heavy_gear() -> bool:
    if combat == null or footsteps == null:
        return false
    return footsteps.is_heavy_gear(combat.equipped)

func _remote_heavy_gear(pid: int) -> bool:
    if footsteps == null:
        return false
    var v: Dictionary = peer_vitals.get(pid, {})
    return footsteps.is_heavy_gear(v.get("equipped", {}))

func _footstep_emit_local(running: bool) -> Dictionary:
    if footsteps == null or footstep_audio == null:
        return {}
    var wet: bool = _weather_wet()
    var step_surface: String = footsteps.weather_surface(surface_at(point.x, point.z), wet)
    return footstep_audio.play_local(step_surface, running, wet, _in_puddle_at(point), _local_mounted(), _local_heavy_gear())

func _footsteps_observe_local(delta: float) -> void:
    if delta <= 0.0 or footsteps == null or footstep_audio == null:
        return
    var can_step: bool = not menu_mode and not dedicated and not pause_open \
        and combat != null and combat.state == Combat.State.ALIVE \
        and (motion == "walk" or motion == "run") and (chat_win == null or not chat_win.is_open())
    var sp := _hero_step_sprite(look_root)
    if not can_step or sp == null:
        local_step_state["anim"] = ""
        local_step_state["frame"] = -1
        return
    var anim_key: String = sp.animation
    var frame: int = sp.frame
    if anim_key != str(local_step_state["anim"]):
        local_step_state["anim"] = anim_key
        local_step_state["frame"] = -1
    if frame == int(local_step_state["frame"]):
        return
    local_step_state["frame"] = frame
    var base_anim := anim_key.get_slice("_", 0)
    if base_anim != "walk" and base_anim != "run":
        return
    if not _is_support_frame(base_anim, frame):
        return
    _footstep_emit_local(base_anim == "run")

func _footsteps_observe_remote(r: Dictionary, delta: float) -> void:
    if delta <= 0.0 or footsteps == null or footstep_audio == null:
        return
    if r.get("step_last") is Dictionary and (r["step_last"] as Dictionary).has("jingle_cd"):
        var sl: Dictionary = r["step_last"]
        sl["jingle_cd"] = maxf(0.0, float(sl["jingle_cd"]) - delta)
    var state_code := str(r.get("state", "ALIVE"))
    var anim_name := str(r.get("anim", "idle"))
    if state_code != "ALIVE" or (anim_name != "walk" and anim_name != "run"):
        r["step_anim"] = ""
        r["step_frame"] = -1
        return
    var root: Node3D = r["sprite"]
    var sp := _hero_step_sprite(root)
    if sp == null:
        return
    var anim_key: String = sp.animation
    var frame: int = sp.frame
    if anim_key != str(r.get("step_anim", "")):
        r["step_anim"] = anim_key
        r["step_frame"] = -1
    if frame == int(r.get("step_frame", -1)):
        return
    r["step_frame"] = frame
    var base_anim := anim_key.get_slice("_", 0)
    if base_anim != "walk" and base_anim != "run":
        return
    if not _is_support_frame(base_anim, frame):
        return
    var pos: Vector3 = root.position
    var wet: bool = _weather_wet()
    var step_surface: String = footsteps.weather_surface(surface_at(pos.x, pos.z), wet)
    var mounted: bool = str(look_from_code(str(r.get("look", ""))).get("mount", "ninguna")) != "ninguna"
    if not r.has("step_last") or not (r["step_last"] is Dictionary):
        r["step_last"] = {}
    var heavy_remote: bool = bool(r.get("heavy", false))
    var res: Dictionary = footstep_audio.play_remote(step_surface, base_anim == "run", pos, -1, wet, _in_puddle_at(pos), mounted, r["step_last"], heavy_remote)
    if not res.is_empty() and str(res.get("sample", "")) != "":
        r["step_surface"] = str(res["surface"])
        r["step_index"] = int(res["index"])

func walk(d: Vector2):
    for v in [Vector2(d.x,0),Vector2(0,d.y)]:
        if v==Vector2.ZERO: continue
        var q: Vector2 = Vector2(point.x,point.z)+v
        var y := ground(q.x,q.y,point.y)
        if is_inf(y): continue
        if town and town.blocked(q.x,q.y): continue
        if town and town.on_dock(q.x, q.y):
            if absf(town.DOCK_Y - point.y) > max_step + 0.0001: continue
            y = town.DOCK_Y
        var valid := true
        for r in rim:
            if is_inf(ground(q.x+r.x,q.y+r.y,y)) or (town and town.blocked(q.x+r.x,q.y+r.y)):
                valid = false
                break
        if valid: point = Vector3(q.x,y,q.y)

func warp(i: int):
    _reset_local_step_state()
    _interior_reset()
    click_move_active = false
    location = i%world.spots.size()
    var s: Array = world.spots[location]
    point = Vector3(s[1],s[3],s[2])
    overview = false
    refresh(0.)

func warp_point(pos: Vector3) -> void:
    _reset_local_step_state()
    _interior_reset()
    click_move_active = false
    point = pos
    overview = false
    refresh(0.)

func respawn_spot_pos() -> Vector3:
    var s: Array = world.spots[clampi(respawn_spot, 0, world.spots.size() - 1)]
    return Vector3(float(s[1]), float(s[3]), float(s[2]))

func safe_spot_name() -> String:
    var s: Array = world.spots[clampi(respawn_spot, 0, world.spots.size() - 1)]
    return str(s[0])

func _unhandled_input(event):
    if tutorial_tour >= 0:
        if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and hud != null:
            if hud.tutorial_tour_skip_rect().has_point(event.position):
                tutorial_tour_skip()
            elif hud.tutorial_tour_next_rect().has_point(event.position):
                tutorial_tour_next()
        return
    if pause_open:
        return
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        if levelup_win != null and levelup_win.visible:
            levelup_win.on_press(event.position)
            return
        if not any_modal_open():
            if tutorial_active() and hud != null and hud.visible and hud.tutorial_skip_rect().has_point(event.position):
                skip_tutorial()
                return
            if interior_active:
                if interior_click(event.position):
                    cue_play("cursor_click")
                return
            if not try_click_loot(event.position):
                if not try_click_npc(event.position):
                    if not try_click_door(event.position):
                        if try_click_move(event.position):
                            cue_play("cursor_click")
        return
    if interior_active:
        return
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
        orbiting = event.pressed
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if orbiting else Input.MOUSE_MODE_VISIBLE
    elif event is InputEventMouseMotion and orbiting:
        yaw -= event.relative.x*0.006
        if tutorial_active() and tutorial_step_id() == "camera":
            tutorial_cam_px += absf(event.relative.x) + absf(event.relative.y)
            if tutorial_cam_px >= TUTORIAL_CAMERA_PX:
                tutorial_event("camera")
        refresh(0.)

func show_swing(active: bool) -> void:
    swing_on = active
    if look_root == null:
        return
    for ch in look_root.get_children():
        if not (ch is AnimatedSprite3D):
            continue
        if ch.has_meta("weapon"):
            ch.visible = not active
        elif ch.has_meta("swing"):
            ch.visible = active
            if active:
                ch.play("attack_%d" % attack_dir)
                ch.frame = 0

# ---------- notificaciones ----------

# Fase D: reproduce una cue del catalogo (game/sfx_cues.gd) en el bus de efectos o interfaz.
func cue_play(cue_id: String, volume_add: float = 0.0) -> Dictionary:
    if sfx == null or sfx_cues == null:
        return {}
    return sfx_cues.play(sfx, cue_id, volume_add)


# Cue de impacto segun el arma del atacante local (el equipo remoto no se sincroniza).
func _impact_cue_for(attacker_pid: int) -> String:
    if sfx_cues == null:
        return "impacto_arma"
    if attacker_pid == local_actor_id() and local_attack_weapon != "":
        return sfx_cues.weapon_impact_cue(local_attack_weapon)
    return sfx_cues.weapon_impact_cue("")


# Campanario: una campanada al empezar el amanecer (06:00) si el jugador esta cerca.
# Lee la hora ya sincronizada; no usa RPC nuevas.
func _bell_tick() -> void:
    if life == null or dedicated or menu_mode or sfx_cues == null:
        return
    if int(life.day) == last_bell_day:
        return
    var dp: Dictionary = life.day_phase()
    if not bool(dp.get("dawn", false)):
        return
    last_bell_day = int(life.day)
    var dist: float = Vector2(point.x, point.z + 21.5).length()
    if dist > 60.0:
        return
    var add := 0.0
    if dist > 12.0:
        add = -lerpf(0.0, 12.0, clampf((dist - 12.0) / 48.0, 0.0, 1.0))
    cue_play("campanario", add)


func _sfx_play(sfx_name: String, volume_db: float = 0.0, pitch_var: float = 0.06, min_gap: float = 0.035) -> void:
    if sfx != null:
        sfx.play(sfx_name, volume_db, pitch_var, min_gap)

func notify(text: String, color: Color = Color("f2e6c8"), seconds: float = 2.8) -> void:
    if combat == null or text == "":
        return
    if combat.message_time <= 0.15 or combat.message == "":
        combat.message = text
        combat.message_color = color
        combat.message_time = seconds
    else:
        if notice_queue.size() >= 8:
            notice_queue.pop_front()
        notice_queue.append([text, color, seconds])

func _flush_notices() -> void:
    if combat == null or notice_queue.is_empty():
        return
    if combat.message_time <= 0.15:
        var n: Array = notice_queue.pop_front()
        combat.message = str(n[0])
        combat.message_color = n[1]
        combat.message_time = float(n[2])

# ---------- combate ----------

# Valdoria es zona segura: sin ataque, sin aggro y sin daño de criaturas.
func is_safe_zone(pos: Vector3) -> bool:
    if CityE.has_data():
        # La ciudad rehecha es zona segura hasta el muro sur (z=14); el Camino Sur y la
        # Puerta Sur (z=22, punto de reaparicion) quedan fuera, como antes.
        return CityE.in_city(pos.x, pos.z) and pos.z <= 14.0
    return Neighbors.in_city(pos.x, pos.z)


func _apply_valdoria_state(state: Dictionary) -> void:
    valdoria_state = state.duplicate(true) if state is Dictionary else {}
    if town != null:
        town.set_valdoria_state(valdoria_state)


func _valdoria_reset() -> void:
    valdoria_state = {}
    pending_valdoria_state = {}
    _valdoria_sig = ""
    _valdoria_tick_t = 0.0
    if town != null:
        town.set_valdoria_state({})


# Fase C: disponibilidad de misión por casa según el estado de misiones (export_state o
# copia remota). Una casa con misión conserva el farolillo rojo solo mientras su misión
# sigue en "none"; al aceptarla o completarla pasa a blanco si hay alguien fuera.
func _valdoria_quest_availability(qstate) -> Dictionary:
    var out := {}
    var qs: Dictionary = qstate if qstate is Dictionary else {}
    for hid in Neighbors.houses().keys():
        var sh := str(hid)
        var qid := Neighbors.quest_id_for_house(sh)
        if qid == "":
            continue
        var raw = qs.get(qid, {})
        var st := str(raw.get("status", "none")) if raw is Dictionary else "none"
        out[sh] = st == "none"
    return out


func _valdoria_state_for(qstate) -> Dictionary:
    if life == null:
        return {}
    return Neighbors.state_at(life.hour, {"quest_available_by_house": _valdoria_quest_availability(qstate)})


func _valdoria_send_state_to(pid: int, qstate) -> void:
    if net_mode != "host" or life == null or not peer_vitals.has(pid):
        return
    rpc_id(pid, "s2c_valdoria", _valdoria_state_for(qstate))


# El anfitrión (o el jugador en un jugador) calcula el estado desde life.hour y el estado
# de misiones, y lo reenvía por s2c_valdoria solo cuando cambia la firma; el cliente no
# decide horarios. En red cada cliente recibe el estado de farolillos según sus misiones.
func _valdoria_host_tick(delta: float = 0.0, force: bool = false) -> void:
    if net_mode == "join" or life == null:
        return
    # Fase F: con la ciudad rehecha activa, la Valdoria antigua (casas y NPC) no existe;
    # no se recalcula su horario de 201 NPC cada 0,2 s (causaba picos de 20-30 ms).
    if town != null and town.city_root != null:
        _valdoria_tick_t = 0.0
        return
    _valdoria_tick_t += delta
    if not force and _valdoria_tick_t < 0.2:
        return
    _valdoria_tick_t = 0.0
    var local_state: Dictionary = quests.export_state() if quests != null else {}
    var st: Dictionary = _valdoria_state_for(local_state)
    var sig: String = Neighbors.state_signature(st)
    if sig == _valdoria_sig and not valdoria_state.is_empty():
        return
    _valdoria_sig = sig
    _apply_valdoria_state(st)
    if net_mode == "host" and net_peer != null:
        for pid in peer_vitals.keys():
            var ipid := int(pid)
            if ipid == 1:
                continue
            var pv: Dictionary = peer_vitals[pid]
            if bool(pv.get("auth", false)) and str(pv.get("account_state", "")) == "ok":
                rpc_id(ipid, "s2c_valdoria", _valdoria_state_for(quests_remote.get(ipid, {})))


func do_attack() -> void:
    if combat == null or combat.atk_cd > 0.0 or combat.state != Combat.State.ALIVE or interior_active:
        return
    if is_safe_zone(point):
        _sfx_play("error", -5.0)
        notify(Texts.t("valdoria.safe_zone"), Color("b8ae94"), 2.2)
        # El paso de ataque del tutorial ocurre junto a Torvald, dentro de la zona segura:
        # pulsar atacar completa la guia aunque no se lance el golpe.
        if tutorial_active() and tutorial_step_id() == "attack":
            tutorial_event("attack")
        return
    tutorial_event("attack")
    combat.atk_cd = combat.atk_cd_max
    swing = 0.18
    attack_t = ATK_ANIM_TIME
    attack_dir = facing
    show_swing(true)
    local_attack_weapon = str(combat.equipped.get("mano_derecha", ""))
    if sfx_cues != null:
        cue_play(sfx_cues.weapon_attack_cue(local_attack_weapon))
    else:
        _sfx_play("swing", -3.0)
    if net_mode == "join":
        # El anfitrión valida alcance, daño y enfriamiento.
        rpc_id(1, "c2s_attack", facing)
        return
    var res: Dictionary = life.hit_creature(point, combat.reach, combat.atk, 1)
    _after_hit(1, res)

func _after_hit(attacker_pid: int, res: Dictionary) -> void:
    if not bool(res.get("hit", false)):
        return
    spawn_hit_fx(res["pos"], float(res.get("sprite_h", 1.6)), bool(res.get("killed", false)))
    if sfx_cues != null:
        cue_play(_impact_cue_for(attacker_pid))
    else:
        _sfx_play("hit", -1.0)
    _sfx_play("creature_death" if bool(res.get("killed", false)) else "creature_hurt", -3.0, 0.08, 0.02)
    var nm: String = str(res["name"])
    var dmg: int = int(round(float(res["damage"])))
    if net_mode == "host":
        rpc("s2c_hit", attacker_pid, res)
    var mine: bool = attacker_pid == local_actor_id()
    if bool(res.get("killed", false)):
        if str(res.get("rank", "")) == "boss":
            _audio_stinger("victory")
        if mine:
            combat.kills += 1
            var xp_gain: int = _kill_xp(res)
            if xp_gain > 0:
                notify("Derrotas a %s (+%d XP). Su botín queda en el suelo" % [nm, xp_gain], Color("ffd27a"), 3.2)
            else:
                notify("Derrotas a %s. Su botín queda en el suelo" % nm, Color("ffd27a"), 3.2)
        else:
            notify("%s ha sido derrotado" % nm, Color("ffd27a"), 3.0)
        _quest_kill(attacker_pid, res)
        _award_xp(attacker_pid, res)
    elif mine:
        notify("Golpeas a %s (-%d)" % [nm, dmg], Color("f2e6c8"), 2.2)

func hit_fx_frames() -> SpriteFrames:
    if hit_frames != null:
        return hit_frames
    hit_frames = SpriteFrames.new()
    hit_frames.remove_animation("default")
    hit_frames.add_animation("fx")
    hit_frames.set_animation_speed("fx", 24.0)
    hit_frames.set_animation_loop("fx", false)
    var tex: Texture2D = load("res://assets/fx/hit.png")
    for i in 4:
        var at := AtlasTexture.new()
        at.atlas = tex
        at.region = Rect2(i * 32, 0, 32, 32)
        hit_frames.add_frame("fx", at)
    return hit_frames

func spawn_hit_fx(pos: Vector3, target_h: float, killed: bool) -> void:
    # destello de impacto sobre la criatura golpeada
    cam_shake = maxf(cam_shake, 0.34 if killed else 0.18)
    # Fase C: doble tajo, destello de golpe y crítico pixelfx (locales; el golpe ya viaja por red).
    var fm = get_node_or_null("/root/FxManager")
    var pix := false
    if fm != null:
        fm.play_at("double_slash", pos + Vector3(0, target_h * 0.05, 0))
        if fm.play_at("hit_spark", pos + Vector3(0, target_h * 0.58, 0)) != null:
            pix = true
        if killed:
            fm.play_at("crit_hit", pos + Vector3(0, target_h * 0.2, 0))
    if pix:
        return
    # Respaldo: hoja antigua hit.png si falta la hoja pixelfx.
    var fx := AnimatedSprite3D.new()
    fx.sprite_frames = hit_fx_frames()
    fx.animation = "fx"
    fx.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    fx.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    fx.pixel_size = 0.052 * (1.35 if killed else 1.0)
    fx.shaded = false
    fx.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
    fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    fx.render_priority = 12
    fx.position = pos + Vector3(0, target_h * 0.62, 0)
    add_child(fx)
    fx.play("fx")
    fx_list.append({"node": fx, "t": 0.2})

func poof_fx_frames() -> SpriteFrames:
    if poof_frames != null:
        return poof_frames
    poof_frames = SpriteFrames.new()
    poof_frames.remove_animation("default")
    poof_frames.add_animation("poof")
    poof_frames.set_animation_speed("poof", 13.0)
    poof_frames.set_animation_loop("poof", false)
    var tex: Texture2D = load("res://assets/fx/poof.png")
    for i in 4:
        var at := AtlasTexture.new()
        at.atlas = tex
        at.region = Rect2(i * 32, 0, 32, 32)
        poof_frames.add_frame("poof", at)
    return poof_frames

func spawn_poof_fx(pos: Vector3, target_h: float) -> void:
    # nube de polvo cuando la criatura cae al suelo (pasa a DEAD)
    # Fase C: humo pixelfx (local, desde el evento ya sincronizado).
    var fm = get_node_or_null("/root/FxManager")
    if fm != null and fm.play_at("poof", pos + Vector3(0, target_h * 0.1, 0)) != null:
        return
    # Respaldo: hoja antigua poof.png.
    var fx := AnimatedSprite3D.new()
    fx.sprite_frames = poof_fx_frames()
    fx.animation = "poof"
    fx.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    fx.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    fx.pixel_size = 0.058
    fx.shaded = false
    fx.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
    fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    fx.render_priority = 11
    fx.position = pos + Vector3(0, target_h * 0.28, 0)
    add_child(fx)
    fx.play("poof")
    fx_list.append({"node": fx, "t": 0.31})

func _on_creature_dust(pos: Vector3, target_h: float) -> void:
    spawn_poof_fx(pos, target_h)

# ---------- efectos pixelfx locales (Fase C) ----------

# Aviso simple del clic: una sola onda pequeña y breve en el destino, sin círculo rúnico.
func _start_click_fx(dest: Vector3) -> void:
    var fm = get_node_or_null("/root/FxManager")
    if fm == null:
        return
    fm.play_at("click_wave", dest, {"loop": false})


func _stop_lamp_fx() -> void:
    if lamp_fx.is_empty():
        return
    var fm = get_node_or_null("/root/FxManager")
    for f in lamp_fx:
        if fm != null and f != null:
            fm.stop(f)
    lamp_fx.clear()


func _setup_lantern_fx() -> void:
    if dedicated or town == null or not lamp_fx.is_empty():
        return
    var fm = get_node_or_null("/root/FxManager")
    if fm == null:
        return
    # Braseros en bucle junto a los faroles del Camino Sur (locales y decorativos).
    for p in [[-3.1, 15.0], [3.15, 19.9], [-3.1, 22.9]]:
        var gx2 := float(p[0])
        var gz2 := float(p[1])
        var gy2 := float(ground(gx2, gz2, 0.0))
        if is_inf(gy2):
            gy2 = 0.0
        var fx = fm.play_at("brazier", Vector3(gx2, gy2, gz2), {"loop": true})
        if fx != null:
            lamp_fx.append(fx)


func _fx_cleanup() -> void:
    _stop_lamp_fx()

# ---------- muerte y reaparición del jugador ----------

func player_can_act() -> bool:
    return combat != null and combat.state == Combat.State.ALIVE

func start_player_death() -> void:
    if combat == null:
        return
    # Evita ejecutar más de una secuencia de muerte a la vez.
    if not combat.begin_death(float(timings.get("player_dying_time", 0.75))):
        return
    attack_t = 0.0
    swing = 0.0
    click_move_active = false
    show_swing(false)
    close_loot()
    if win != null and win.visible:
        win.close()
        equip_open = false
    if life != null:
        life.reset_aggro()
    close_talk()
    abort_local_trade()
    _reset_local_step_state()
    var wait_s := float(timings.get("player_dead_time", 2.5))
    combat.message = "Has caído. Reaparecerás en %d s" % int(ceil(wait_s))
    combat.message_color = Color("ff8a72")
    combat.message_time = 3.4
    _sfx_play("player_death", -2.0)
    var fm = get_node_or_null("/root/FxManager")
    if fm != null:
        fm.play_at("disintegrate", point)
    _audio_stinger("defeat")
    if net_mode == "host":
        broadcast_own_state("DYING")
    refresh(0.0)

# Vida al reaparecer: player_respawn_hp_ratio de data.json (0.05-1.0 del maximo).
func respawn_hp_for(hp_max: float) -> float:
    var top := maxf(hp_max, 1.0)
    var ratio := clampf(float(timings.get("player_respawn_hp_ratio", 1.0)), 0.05, 1.0)
    return clampf(top * ratio, 1.0, top)

func _begin_respawn(pos: Vector3, protection: float) -> void:
    respawn_pos = pos
    respawn_protect = protection
    respawn_hp = respawn_hp_for(combat.hp_max)
    respawn_mid_done = false
    combat.set_state(Combat.State.RESPAWNING, respawn_transition)

func _update_player_death(delta: float) -> void:
    if combat == null:
        return
    var dead_t := float(timings.get("player_dead_time", 2.5))
    var trans_t := maxf(respawn_transition, 0.01)
    match combat.state:
        Combat.State.DYING:
            if net_mode == "join":
                combat.state_t = maxf(0.0, combat.state_t - delta)
                return
            combat.state_t -= delta
            if combat.state_t <= 0.0:
                combat.set_state(Combat.State.DEAD, dead_t)
                if net_mode == "host":
                    broadcast_own_state("DEAD")
        Combat.State.DEAD:
            if net_mode == "join":
                combat.state_t = maxf(0.0, combat.state_t - delta)
                return
            combat.state_t -= delta
            if combat.state_t <= 0.0:
                _begin_respawn(respawn_spot_pos(), float(timings.get("player_spawn_protection", 6.0)))
                if net_mode == "host":
                    broadcast_own_state("RESPAWNING")
        Combat.State.RESPAWNING:
            combat.state_t -= delta
            var p := 1.0 - clampf(combat.state_t / trans_t, 0.0, 1.0)
            var hp_new := respawn_hp if respawn_hp > 0.0 else respawn_hp_for(combat.hp_max)
            if p >= 0.5 and not respawn_mid_done:
                respawn_mid_done = true
                warp_point(respawn_pos)
                var fm = get_node_or_null("/root/FxManager")
                if fm != null:
                    fm.play_at("respawn_beam", point)
                combat.hp = hp_new
                combat.hurt_cd = 0.0
                if life != null:
                    life.reset_aggro()
            if combat.state_t <= 0.0:
                respawn_mid_done = false
                combat.set_state(Combat.State.ALIVE, 0.0)
                combat.hp = hp_new
                combat.hurt_cd = 0.0
                combat.start_protection(respawn_protect)
                combat.message = "Has reaparecido en %s. Protección: %d s" % [safe_spot_name(), int(round(respawn_protect))]
                combat.message_color = Color("9ce8ec")
                combat.message_time = 3.4
                _sfx_play("respawn", -2.0)
                if net_mode == "host":
                    broadcast_own_state("ALIVE")

func broadcast_own_state(state_code: String) -> void:
    if net_mode != "host" or dedicated:
        return
    var pos := point if state_code == "ALIVE" else Vector3.ZERO
    rpc("s2c_player_state", 1, state_code, net_name, pos, combat.hp, combat.hp_max, combat.protect_t, combat.state_t)

# ---------- botín temporal y economía ----------

func local_actor_id() -> int:
    if net_mode == "join" and multiplayer.multiplayer_peer != null:
        return multiplayer.get_unique_id()
    return 1

func _on_loot_created(bag: Dictionary) -> void:
    if not dedicated:
        var fm = get_node_or_null("/root/FxManager")
        if fm != null:
            var bp: Vector3 = bag.get("pos", Vector3.ZERO)
            fm.play_at("coin_spin", bp + Vector3(0, 1.55, 0), {"loop": false, "duration": 1.6})
    if net_mode == "host" and life != null:
        rpc("s2c_loot_sync", life.loot_snapshot())
        rpc("s2c_notify", "%s ha soltado botín" % str(bag.get("name", "")), Color("ffd27a"), 2.6)

func _on_loot_changed() -> void:
    if net_mode == "host" and life != null:
        rpc("s2c_loot_sync", life.loot_snapshot())

func _on_loot_removed(bag_id: String, reason: String) -> void:
    if loot_open_id == bag_id:
        loot_open_id = ""
        if loot_win != null and loot_win.visible:
            loot_win.close()
    if net_mode == "host":
        rpc("s2c_loot_removed", bag_id, reason)
    if reason == "empty":
        notify("Botín recogido", Color("ffd27a"), 1.8)

func _on_loot_expired(bag: Dictionary) -> void:
    if net_mode == "join":
        return
    var msg := "El botín de %s ha caducado" % str(bag.get("name", ""))
    notify(msg, Color("ffb35c"), 3.0)
    if net_mode == "host":
        rpc("s2c_notify", msg, Color("ffb35c"), 3.0)

func _on_creature_attacked_peer(pid: int, raw_atk: float, _creature_name: String) -> void:
    if net_mode != "host" or life == null:
        return
    if int(pid) == 1:
        if is_safe_zone(point):
            return
        life.attacks.append(raw_atk)
        return
    _host_damage_peer(int(pid), raw_atk)

func interact_loot() -> void:
    if not player_can_act() or life == null:
        return
    var bag: Dictionary = life.nearest_bag(point, loot_reach)
    if bag.is_empty():
        _sfx_play("error", -5.0)
        notify("No hay botín cerca", Color("b8ae94"), 1.8)
        return
    open_loot(str(bag["id"]))

func try_click_loot(screen_pos: Vector2) -> bool:
    if not player_can_act() or life == null or cam == null:
        return false
    var best_id := ""
    var best_px := 54.0
    for bag_id in life.loot_order:
        var bag: Dictionary = life.loot_bags.get(bag_id, {})
        if not life.bag_has_items(bag):
            continue
        var bp: Vector3 = bag["pos"]
        var sp := cam.unproject_position(bp + Vector3(0, 0.75, 0))
        var d := sp.distance_to(screen_pos)
        if d < best_px:
            best_px = d
            best_id = str(bag_id)
    if best_id != "":
        open_loot(best_id)
        return true
    return false

func open_loot(bag_id: String) -> void:
    if not player_can_act() or life == null or loot_win == null:
        return
    close_talk()
    if quest_log_win != null and quest_log_win.visible:
        quest_log_win.close()
    var bag: Dictionary = life.bag_by_id(bag_id)
    if bag.is_empty():
        return
    var bp: Vector3 = bag["pos"]
    if Vector2(bp.x - point.x, bp.z - point.z).length() > loot_reach + 0.75:
        _sfx_play("error", -5.0)
        notify("Estás demasiado lejos del botín", Color("b8ae94"), 2.2)
        return
    if win != null and win.visible:
        win.close()
        equip_open = false
    loot_open_id = bag_id
    loot_win.open(bag_id)
    _sfx_play("loot_open", -4.0)
    var fm = get_node_or_null("/root/FxManager")
    if fm != null:
        fm.play_at("chest_open", bp)
    refresh(0.0)

func close_loot() -> void:
    if loot_win != null and loot_win.visible:
        cue_play("ventana_cerrar")
    loot_open_id = ""
    if loot_win != null and loot_win.visible:
        loot_win.close()

func request_loot_take(bag_id: String, index: int) -> void:
    if life == null or combat == null or not player_can_act():
        return
    var bag: Dictionary = life.bag_by_id(bag_id)
    if bag.is_empty():
        return
    var items: Array = bag["items"]
    if index < 0 or index >= items.size():
        return
    var access: String = life.can_take(bag_id, local_actor_id())
    if access == "protected":
        _sfx_play("error", -5.0)
        notify("Botín protegido para %s (%d s)" % [str(bag["owner_name"]), int(ceil(float(bag["ownership_left"])))], Color("ffb35c"), 2.6)
        return
    var bp: Vector3 = bag["pos"]
    if Vector2(bp.x - point.x, bp.z - point.z).length() > loot_reach + 0.75:
        _sfx_play("error", -5.0)
        notify("Estás demasiado lejos del botín", Color("b8ae94"), 2.2)
        return
    var item_id: String = str(items[index]["id"])
    if net_mode == "join":
        rpc_id(1, "c2s_loot_take", bag_id, item_id)
    else:
        _local_take(bag_id, index)

func _bag_index(bag_id: String, item_id: String) -> int:
    var bag: Dictionary = life.bag_by_id(bag_id)
    if bag.is_empty():
        return -1
    var items: Array = bag["items"]
    for i in items.size():
        if str(items[i]["id"]) == item_id:
            return i
    return -1

func _local_take(bag_id: String, index: int) -> bool:
    if life == null or combat == null:
        return false
    var bag: Dictionary = life.bag_by_id(bag_id)
    if bag.is_empty():
        return false
    var items: Array = bag["items"]
    if index < 0 or index >= items.size():
        return false
    var id: String = str(items[index]["id"])
    var qty: int = int(items[index]["qty"])
    var moved := 0
    if id == "aureus":
        moved = qty
        life.bag_take(bag_id, index, qty)
        combat.add_aureus(qty, "botin")
        cue_play("monedas_recibir")
        notify("Obtienes %d Aureus (Total: %d)" % [qty, combat.aureus], Color("ffd27a"), 2.8)
    else:
        moved = combat.receive_item(id, qty)
        if moved > 0:
            life.bag_take(bag_id, index, moved)
            _sfx_play("pickup", -2.0)
            if moved >= qty:
                notify("Obtienes %s%s" % [combat.item_name(id), (" x%d" % qty) if qty > 1 else ""], Color("ffd27a"), 2.6)
            else:
                notify("Inventario lleno: recoges %d de %d" % [moved, qty], Color("ffb35c"), 3.0)
        else:
            _sfx_play("error", -4.0)
            notify("Inventario lleno: el objeto sigue en el botín", Color("ff8a72"), 3.0)
    if moved > 0:
        var fm = get_node_or_null("/root/FxManager")
        if fm != null:
            var bp: Vector3 = bag.get("pos", Vector3.ZERO)
            fm.play_at("collect_burst", bp + Vector3(0, 0.45, 0))
        life.remove_bag_if_empty(bag_id, "empty")
    return moved > 0

func _notify_take_all_result(got: int, aureus_got: int, left: int) -> void:
    if got == 0 and left == 0:
        return
    if got == 0:
        _sfx_play("error", -4.0)
        notify("Inventario lleno: no cabe nada más en la mochila", Color("ff8a72"), 3.2)
        return
    _sfx_play("take_all", -2.0)
    # `got` cuenta también la entrada de Aureus; se separa para el resumen.
    var items_got: int = maxi(0, got - (1 if aureus_got > 0 else 0))
    var msg := ""
    if items_got > 0:
        msg = "Recoges %d objeto%s" % [items_got, "" if items_got == 1 else "s"]
        if aureus_got > 0:
            msg += " y %d Aureus" % aureus_got
    else:
        msg = "Recoges %d Aureus" % aureus_got
    if left > 0:
        msg += ". Inventario lleno: %s en el botín" % ("queda 1 objeto" if left == 1 else "quedan %d objetos" % left)
    else:
        msg += "."
    notify(msg, Color("ffd27a") if left == 0 else Color("ffb35c"), 3.4)

func _notify_take_all_client_result() -> void:
    var got: int = int(loot_batch["got"])
    var aureus_got: int = int(loot_batch["aureus"])
    var left: int = int(loot_batch["left"])
    loot_batch["active"] = false
    loot_batch["t"] = 0.0
    if got > 0:
        var fm = get_node_or_null("/root/FxManager")
        if fm != null:
            fm.play_at("collect_burst", point + Vector3(0, 0.45, 0))
    _notify_take_all_result(got, aureus_got, left)

func _finish_batch_if_done() -> void:
    if not bool(loot_batch["active"]):
        return
    if int(loot_batch["pending"]) > 0:
        return
    _notify_take_all_client_result()

func request_loot_take_all(bag_id: String) -> void:
    if life == null or combat == null or not player_can_act():
        return
    var bag: Dictionary = life.bag_by_id(bag_id)
    if bag.is_empty():
        return
    var items: Array = bag["items"]
    if items.is_empty():
        return
    var access: String = life.can_take(bag_id, local_actor_id())
    if access == "protected":
        _sfx_play("error", -5.0)
        notify("Botín protegido para %s (%d s)" % [str(bag["owner_name"]), int(ceil(float(bag["ownership_left"])))], Color("ffb35c"), 2.6)
        return
    var bp: Vector3 = bag["pos"]
    if Vector2(bp.x - point.x, bp.z - point.z).length() > loot_reach + 0.75:
        _sfx_play("error", -5.0)
        notify("Estás demasiado lejos del botín", Color("b8ae94"), 2.2)
        return
    if net_mode == "join":
        # Una petición por objeto; el anfitrión valida y concede (o devuelve) cada uno.
        loot_batch = {"active": true, "total": items.size(), "got": 0, "aureus": 0, "left": 0, "pending": items.size(), "t": 4.0}
        for e in items:
            rpc_id(1, "c2s_loot_take", bag_id, str(e["id"]))
        return
    var snapshot: Array = items.duplicate(true)
    var got := 0
    var aureus_got := 0
    var left := 0
    for it in snapshot:
        var id0: String = str(it["id"])
        var qty0: int = int(it["qty"])
        if id0 == "aureus":
            var idx_a := _bag_index(bag_id, id0)
            if idx_a >= 0:
                life.bag_take(bag_id, idx_a, qty0)
                combat.add_aureus(qty0, "botin")
                aureus_got += qty0
                got += 1
            continue
        var moved: int = combat.receive_item(id0, qty0)
        if moved > 0:
            var idx_i := _bag_index(bag_id, id0)
            if idx_i >= 0:
                life.bag_take(bag_id, idx_i, moved)
            got += 1
        if moved < qty0:
            left += 1
    if got > 0:
        var fm = get_node_or_null("/root/FxManager")
        if fm != null:
            fm.play_at("collect_burst", bp + Vector3(0, 0.45, 0))
    _notify_take_all_result(got, aureus_got, left)
    life.remove_bag_if_empty(bag_id, "empty")

# ---------- NPC, diálogos, misiones y tiendas (Fase 3) ----------

func npc_def_for(npc_id: String) -> Dictionary:
    if npc_id == BARBER_NPC_ID:
        return {"name": BARBER_NAME, "title": BARBER_TITLE, "sheet": BARBER_SHEET, "pos": [BARBER_POS.x, BARBER_POS.y], "facing": 2}
    var gd: Dictionary = GameData.npc(npc_id)
    if not gd.is_empty():
        return gd
    return Neighbors.npc(npc_id)


func _npc_display_name(npc_id: String) -> String:
    if interior_view != null and not interior_view.palace_npc_def(npc_id).is_empty():
        return Texts.t(str(interior_view.palace_npc_def(npc_id).get("name_key", npc_id)))
    var vld := _visitable_npc_def(npc_id)
    if not vld.is_empty():
        return str(vld.get("name", npc_id))
    var d := npc_def_for(npc_id)
    if not d.is_empty():
        return str(d.get("name", npc_id))
    return npc_id


func npc_pos(npc_id: String) -> Vector3:
    if town != null:
        var info: Dictionary = town.interactive_npc(npc_id)
        if not info.is_empty():
            return info["pos"]
    return Vector3.ZERO


func nearest_npc(reach: float = TALK_REACH) -> String:
    if town == null:
        return ""
    var ids: Array = town.interactive_npc_ids()
    if ids.is_empty():
        return ""
    var best := ""
    var best_d := reach
    for id in ids:
        var info: Dictionary = town.interactive_npc(str(id))
        if info.is_empty():
            continue
        var p: Vector3 = info["pos"]
        var d := Vector2(p.x - point.x, p.z - point.z).length()
        if d <= best_d:
            best_d = d
            best = str(id)
    return best


func house_door_pos(house_id: String) -> Vector3:
    if town != null and town.valdoria_houses.has(house_id):
        return town.valdoria_door_pos(house_id)
    if CityE.is_visitable(house_id):
        var fr = CityE.visitable(house_id).get("front", [0.0, 0.0, 0.0])
        return Vector3(float(fr[0]), float(fr[1]), float(fr[2]))
    if town != null and house_id == "palacio":
        return town.VALDORIA_PALACE_DOOR_POS
    return Vector3.ZERO


# Casa cuya puerta se está cruzando caminando (zona estrecha pegada al quicio, centrada en la puerta).
func _valdoria_walk_in_door() -> String:
    if town == null:
        return ""
    for hid in town.valdoria_houses.keys():
        var h: Dictionary = town.valdoria_houses[hid]
        if not (h.has("door_out") and h.has("door_right")):
            continue
        var dw: Vector3 = h.get("door_world", Vector3.ZERO)
        var rel := Vector2(point.x - dw.x, point.z - dw.z)
        var outv: Vector2 = h["door_out"]
        var rightv: Vector2 = h["door_right"]
        var lx: float = rel.dot(rightv)
        var lz: float = rel.dot(outv) + 0.24
        if absf(lx) <= 0.46 and lz >= -0.05 and lz <= 0.46:
            return str(hid)
    return ""


func nearest_door(reach: float = DOOR_REACH) -> String:
    if town == null:
        return ""
    var best := ""
    var best_d := reach
    if town.valdoria_root != null and town.valdoria_root.has_node("PalacioValdoria"):
        var pp: Vector3 = town.VALDORIA_PALACE_DOOR_POS
        var pd := Vector2(pp.x - point.x, pp.z - point.z).length()
        if pd <= reach:
            # La puerta del palacio tiene prioridad en su zona de entrada (la puerta de Wen queda cerca).
            return str(town.VALDORIA_PALACE_ID)
    for hid in town.valdoria_houses.keys():
        var p: Vector3 = town.valdoria_houses[hid].get("door_world", Vector3.ZERO)
        var d := Vector2(p.x - point.x, p.z - point.z).length()
        if d <= best_d:
            best_d = d
            best = str(hid)
    if best == "":
        var nv: String = CityE.nearest_visitable(point.x, point.z, reach)
        if nv != "":
            return nv
    return best


func _valdoria_place_name(place_id: String) -> String:
    if place_id == "":
        return ""
    var ps: Dictionary = Neighbors.places()
    if ps.has(place_id):
        return str(ps[place_id].get("name", place_id))
    var ss: Dictionary = Neighbors.stalls()
    if ss.has(place_id):
        return str(ss[place_id].get("name", place_id))
    var hs: Dictionary = Neighbors.houses()
    if hs.has(place_id):
        return str(hs[place_id].get("name", place_id))
    if CityE.is_visitable(place_id):
        return CityE.visitable_name(place_id)
    return place_id


# Llamar a una puerta de Valdoria: el mensaje depende del estado autoritativo
# (alguien fuera, luz en la ventana o puerta sellada).
func knock_door(house_id: String) -> void:
    if not player_can_act() or town == null:
        return
    if CityE.is_visitable(house_id) and not town.valdoria_houses.has(house_id):
        enter_house(house_id)
        return
    if not town.valdoria_houses.has(house_id):
        return
    if net_mode != "join" and valdoria_state.is_empty():
        _valdoria_host_tick(0.0, true)
    var hdef: Dictionary = Neighbors.house(house_id)
    var hname := str(hdef.get("name", house_id))
    var hs: Dictionary = {}
    var houses_st = valdoria_state.get("houses", {})
    if houses_st is Dictionary:
        var raw = houses_st.get(house_id, {})
        if raw is Dictionary:
            hs = raw
    cue_play("cursor_click")
    if str(hs.get("lantern", "off")) == "sealed":
        notify(Texts.t("valdoria.door.sealed", {"house": hname}), Color("b9a4ff"), 2.8)
        return
    if hs.get("present", false) == true:
        var who := ""
        var where := ""
        var npcs_st = valdoria_state.get("npcs", {})
        if npcs_st is Dictionary:
            for rid in Neighbors.residents_of(house_id):
                var ns = npcs_st.get(str(rid), {})
                if ns is Dictionary and not ns.is_empty() and ns.get("inside", true) == false:
                    who = str(Neighbors.npc(str(rid)).get("name", str(rid)))
                    where = _valdoria_place_name(str(ns.get("place", "")))
                    # Vecino de barrio: su lugar exterior es su casa (está en la calle, junto a ella).
                    if Neighbors.houses().has(str(ns.get("place", ""))):
                        where = "la calle"
                    break
        if who != "":
            notify(Texts.t("valdoria.door.present", {"house": hname, "npc": who, "place": where}), Color("f4d696"), 3.0)
        else:
            notify(Texts.t("valdoria.door.empty", {"house": hname}), Color("b8ae94"), 2.6)
        return
    if hs.get("window_lit", false) == true:
        notify(Texts.t("valdoria.door.inside", {"house": hname}), Color("f4d696"), 2.8)
        return
    notify(Texts.t("valdoria.door.empty", {"house": hname}), Color("b8ae94"), 2.6)


func interact_door(force_id: String = "") -> void:
    if not player_can_act() or town == null or any_npc_window_open():
        return
    var id: String = force_id if force_id != "" else nearest_door()
    var is_palace: bool = id == "palacio"
    if id == "" or (not is_palace and not town.valdoria_houses.has(id) and not CityE.is_visitable(id)):
        _sfx_play("error", -5.0)
        notify(Texts.t("valdoria.door.none"), Color("b8ae94"), 1.8)
        return
    var p: Vector3 = house_door_pos(id)
    if Vector2(p.x - point.x, p.z - point.z).length() > DOOR_REACH + 0.75:
        _sfx_play("error", -5.0)
        notify(Texts.t("valdoria.door.far"), Color("b8ae94"), 2.2)
        return
    if is_palace:
        enter_house(id)
        return
    if _valdoria_house_sealed(id):
        knock_door(id)
        return
    enter_house(id)


# ---------- Fase E: interiores de las casas de Valdoria ----------
# La casa se muestra en un SubViewport propio (house_interior.gd); `point` sigue en la
# puerta de Valdoria, así que el minimapa, la zona segura, el guardado y la red no
# cambian. El estado de quién está en casa sale de valdoria_state (horario autoritativo).

func _valdoria_house_sealed(house_id: String) -> bool:
    if valdoria_state.is_empty():
        return false
    var houses_st = valdoria_state.get("houses", {})
    if houses_st is Dictionary:
        var hs = houses_st.get(house_id, {})
        if hs is Dictionary and str(hs.get("lantern", "off")) == "sealed":
            return true
    return false


func _interior_reset() -> void:
    if interior_view != null:
        interior_view.close()
    interior_active = false
    interior_house = ""
    auto_door_watch = ""


const VISITABLE_SERVICE_NPCS := {
    "tienda_general": {"name": "Lía", "title": "Tendera", "sheet": "blue", "greet": "¡Bienvenido a la Tienda general! Tengo cuerdas, velas y provisiones para tu viaje."},
    "herreria": {"name": "Dorn", "title": "Herrero", "sheet": "red", "greet": "El fuego de la Herrería nunca duerme. ¿Buscas una espada o solo un buen consejo?"},
    "botica": {"name": "Mirna", "title": "Boticaria", "sheet": "cream", "greet": "Pasa, pasa. En la Botica huelen el romero y la menta; dime qué te duele."},
    "posada": {"name": "Rosa", "title": "Posadera", "sheet": "purple", "greet": "La Posada tiene cama caliente y caldo espeso. ¿Te quedas a descansar?"},
    "banco": {"name": "Silas", "title": "Banquero", "sheet": "gray", "greet": "En el Banco guardamos el oro de media Valdoria. ¿Vienes a ahorrar o a pedir prestado?"},
    "gremio": {"name": "Herta", "title": "Maestra del Gremio", "sheet": "blue", "greet": "El Gremio reúne a los oficios de la ciudad. ¿Buscas trabajo o compañeros?"},
    "santuario": {"name": "Elara", "title": "Sacerdotisa", "sheet": "cream", "greet": "El Santuario abre sus puertas a quien busque calma. Deja aquí tus prisas."},
    "panaderia": {"name": "Tobías", "title": "Panadero", "sheet": "cream", "greet": "¡Huele ese pan recién hecho! La Panadería empieza a amasar antes del amanecer."},
    "taberna": {"name": "Bruno", "title": "Tabernero", "sheet": "red", "greet": "En la Taberna hay sidra fría y noticias frescas. ¿Qué te pongo?"},
    "casa_te": {"name": "Yun", "title": "Camarera de la Casa de té", "sheet": "purple", "greet": "El té de esta casa calma el alma. Siéntate y te sirvo una taza."},
    "casa_kaelen": {"name": "Kaelen", "title": "Dueño de la casa", "sheet": "gray", "greet": "Mi casa es tu casa. Pasa y mira con calma; aquí se guardan recuerdos de muchos viajes."},
}
const VISITABLE_NEIGHBOR_NAMES := ["Alba", "Beto", "Celia", "Darío", "Elena", "Faro", "Greta", "Hugo", "Irene", "Jorge", "Kira", "Lope", "Mara", "Néstor"]
const VISITABLE_NEIGHBOR_SHEETS := ["blue", "red", "purple", "cream", "gray"]


# Datos locales de las 25 casas visitables de Valdoria: un NPC dentro por casa (tendero o
# residente), sin tocar neighbors.json ni city_meta.json.
func _visitable_local_defs(house_id: String) -> Dictionary:
    if not CityE.is_visitable(house_id):
        return {}
    var v: Dictionary = CityE.visitable(house_id)
    var hname := str(v.get("name", house_id))
    var barrio := CityE.district_name(str(v.get("district", "")))
    if barrio == "":
        barrio = "Valdoria"
    var nid := "vis_" + house_id
    var es_servicio: bool = str(v.get("kind", "")) == "servicio"
    var nd: Dictionary = {}
    if es_servicio:
        var sd: Dictionary = VISITABLE_SERVICE_NPCS.get(house_id, {})
        nd = {
            "name": str(sd.get("name", "Encargado")),
            "title": str(sd.get("title", "Encargado de " + hname)),
            "sheet": str(sd.get("sheet", "blue")),
            "greet": str(sd.get("greet", "Bienvenido a %s." % hname)),
        }
    else:
        var ni := 1
        if house_id.begins_with("vecino_casa_"):
            ni = int(house_id.substr(12))
        ni = maxi(ni, 1)
        var nname: String = VISITABLE_NEIGHBOR_NAMES[(ni - 1) % VISITABLE_NEIGHBOR_NAMES.size()]
        nd = {
            "name": nname,
            "title": "Residente de la %s" % hname,
            "sheet": VISITABLE_NEIGHBOR_SHEETS[(ni - 1) % VISITABLE_NEIGHBOR_SHEETS.size()],
            "greet": "Soy %s, de la %s. ¡Bienvenido! Hace un buen día en %s." % [nname, hname, barrio],
        }
    nd["id"] = nid
    nd["house"] = house_id
    nd["topics"] = [
        {"id": "casa", "label": "Su casa", "text": ("Aquí trabajo desde hace años. La casa se mantiene en pie gracias al cariño de los vecinos." if es_servicio else "Es una casa humilde, pero está llena de historias. Pasa y ponte cómodo.")},
        {"id": "barrio", "label": "El barrio", "text": "El barrio %s es tranquilo. Siempre hay algo que hacer y gente amable con la que charlar." % barrio},
    ]
    return {nid: nd}


func _visitable_npc_def(npc_id: String) -> Dictionary:
    if not interior_active or interior_view == null or npc_id == "" or not npc_id.begins_with("vis_"):
        return {}
    if not CityE.is_visitable(interior_house):
        return {}
    return interior_view.local_npc_def(npc_id)


func _show_visitable_dialogue(node: String) -> void:
    if talk_npc_id == "" or npc_win == null:
        return
    var vd: Dictionary = _visitable_npc_def(talk_npc_id)
    if vd.is_empty():
        return
    var vname := str(vd.get("name", talk_npc_id))
    var vtitle := str(vd.get("title", ""))
    var sheet := "res://assets/villager_%s.png" % str(vd.get("sheet", "blue"))
    var bye_lbl := Texts.t("valdoria.bye")
    var qid: String = VisitableServices.quest_id_for_npc(talk_npc_id)
    var qdef: Dictionary = VisitableServices.quest(qid) if qid != "" else {}
    var has_shop: bool = VisitableServices.has_shop(interior_house)
    var body := str(vd.get("greet", ""))
    var opts: Array = []
    var handled := false
    if qid != "" and node == "quest_offer":
        body = str(qdef.get("offer", body))
        opts = [
            {"id": "quest_accept", "label": "Aceptar la misión"},
            {"id": "back", "label": "Todavía no"},
            {"id": "bye", "label": bye_lbl},
        ]
        handled = true
    elif qid != "" and node == "quest_accepted":
        body = "Misión aceptada: %s. %s" % [str(qdef.get("title", qid)), str(qdef.get("active", ""))]
        opts = [{"id": "back", "label": "Volver"}, {"id": "bye", "label": bye_lbl}]
        handled = true
    elif qid != "" and node == "quest_info":
        body = str(qdef.get("active", body))
        if quests != null and quests.status(qid) == "done":
            body = str(qdef.get("claimed", body))
        elif quests != null:
            body += " (%d/%d)" % [quests.kills(qid), quests.need(qid)]
        opts = [{"id": "back", "label": "Volver"}, {"id": "bye", "label": bye_lbl}]
        handled = true
    elif qid != "" and node == "quest_claimed":
        body = str(qdef.get("claimed", body))
        opts = [{"id": "back", "label": "Volver"}, {"id": "bye", "label": bye_lbl}]
        handled = true
    if not handled and node.begins_with("topic:"):
        var tid := node.substr(6)
        for tp in vd.get("topics", []):
            if tp is Dictionary and str(tp.get("id", "")) == tid:
                body = str(tp.get("text", body))
                opts = [{"id": "back", "label": "Volver"}, {"id": "bye", "label": bye_lbl}]
                handled = true
                break
    if not handled:
        body = str(vd.get("greet", ""))
        for tp in vd.get("topics", []):
            if tp is Dictionary and str(tp.get("id", "")) != "" and str(tp.get("label", "")) != "":
                opts.append({"id": "topic:" + str(tp["id"]), "label": str(tp["label"])})
        if qid != "" and quests != null:
            var st: String = quests.status(qid)
            var qtitle: String = str(qdef.get("title", qid))
            if st == "none":
                opts.append({"id": "quest_offer", "label": "Misión: %s" % qtitle})
            elif st == "active" and quests.is_ready(qid):
                opts.append({"id": "quest_claim", "label": "Entregar misión: %s (+%d Aureus)" % [qtitle, int(qdef.get("reward_aureus", 0))]})
            elif st == "active":
                opts.append({"id": "quest_info", "label": "Misión en curso: %s (%d/%d)" % [qtitle, quests.kills(qid), quests.need(qid)]})
        if has_shop:
            opts.append({"id": "shop", "label": "Comprar y vender"})
        opts.append({"id": "bye", "label": bye_lbl})
    npc_win.show_node(talk_npc_id, vname, vtitle, sheet, body, opts)


func _interior_house_name() -> String:
    if interior_house == "":
        return ""
    if interior_house == "palacio":
        return Texts.t("valdoria.palace.name")
    if CityE.is_visitable(interior_house):
        return CityE.visitable_name(interior_house)
    return str(Neighbors.house(interior_house).get("name", interior_house))


func interior_resident_home(npc_id: String) -> bool:
    if interior_house == "":
        return false
    var st: Dictionary = {}
    var npcs_st = valdoria_state.get("npcs", {})
    if npcs_st is Dictionary:
        var raw = npcs_st.get(npc_id, {})
        if raw is Dictionary:
            st = raw
    if not st.is_empty():
        return bool(st.get("inside", false))
    var s: Dictionary = Neighbors.schedule_for(npc_id, life.hour if life != null else 12.0)
    return bool(s.get("inside", false)) if not s.is_empty() else false


func interior_home_residents() -> Array:
    var out: Array = []
    if interior_house == "" or interior_house == "palacio":
        return out
    if CityE.is_visitable(interior_house) and (town == null or not town.valdoria_houses.has(interior_house)):
        return ["vis_" + interior_house]
    for rid in Neighbors.residents_of(interior_house):
        if interior_resident_home(str(rid)):
            out.append(str(rid))
    return out


func interior_status_text() -> String:
    if interior_house == "palacio":
        return Texts.t("valdoria.palace.status")
    var home: Array = interior_home_residents()
    if home.is_empty():
        return Texts.t("valdoria.interior.empty")
    var names: Array = []
    for rid in home:
        names.append(_npc_display_name(str(rid)))
    return Texts.t("valdoria.interior.resident", {"names": ", ".join(PackedStringArray(names))})


func interior_nearest_resident(max_dist: float = 99.0) -> String:
    if not interior_active or interior_view == null:
        return ""
    return str(interior_view.nearest_resident(max_dist))


func enter_house(house_id: String) -> bool:
    var is_palace: bool = house_id == "palacio"
    if not player_can_act() or town == null or interior_view == null:
        return false
    if not is_palace and not town.valdoria_houses.has(house_id) and not CityE.is_visitable(house_id):
        return false
    var hname := Texts.t("valdoria.palace.name") if is_palace else (CityE.visitable_name(house_id) if CityE.is_visitable(house_id) else str(Neighbors.house(house_id).get("name", house_id)))
    if not is_palace and _valdoria_house_sealed(house_id):
        cue_play("cursor_click")
        notify(Texts.t("valdoria.door.sealed", {"house": hname}), Color("b9a4ff"), 2.8)
        return false
    if net_mode != "join":
        _valdoria_host_tick(0.0, true)
    if npc_win != null and npc_win.visible:
        close_talk()
    if win != null and win.visible:
        win.close()
        equip_open = false
    close_loot()
    if group_win != null and group_win.visible:
        group_win.close()
    if trade_win != null and trade_win.visible:
        close_trade_window()
    if quest_log_win != null and quest_log_win.visible:
        quest_log_win.close()
    click_move_active = false
    orbiting = false
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    interior_active = true
    interior_house = house_id
    auto_door_watch = house_id
    interior_view.open(house_id, interior_home_residents(), Texts.t("valdoria.interior.exit_tag"), _visitable_local_defs(house_id))
    cue_play("ventana_abrir")
    if is_palace:
        notify(Texts.t("valdoria.palace.enter"), Color("f4d696"), 2.4)
    else:
        notify(Texts.t("valdoria.interior.enter", {"house": hname}), Color("f4d696"), 2.4)
    refresh(0.0)
    return true


func exit_house(announce: bool = true) -> void:
    if not interior_active:
        return
    if any_npc_window_open():
        close_talk()
    var hname := _interior_house_name()
    var was_palace := interior_house == "palacio"
    interior_active = false
    interior_house = ""
    if interior_view != null:
        interior_view.close()
    cue_play("ventana_cerrar")
    if announce:
        if was_palace:
            notify(Texts.t("valdoria.palace.exit"), Color("f2e6c8"), 2.2)
        else:
            notify(Texts.t("valdoria.interior.exit", {"house": hname}), Color("f2e6c8"), 2.2)
    refresh(0.0)


func interior_interact() -> void:
    if not interior_active or interior_view == null:
        return
    var near_exit: bool = interior_view.near_exit()
    if interior_house == "palacio":
        # Palacio: primero el palaciego u objeto más cercano; junto a la salida solo un palaciego muy próximo.
        if near_exit:
            var close_npc: String = str(interior_view.nearest_resident(1.6))
            if close_npc != "":
                interact_npc(close_npc)
            else:
                exit_house()
            return
        var target: String = interior_palace_focus()
        if target.begins_with("npc:"):
            interact_npc(target.substr(4))
            return
        if target.begins_with("obj:"):
            examine_palace_object(target.substr(4))
            return
        exit_house()
        return
    var rid: String = str(interior_view.nearest_resident(99.0))
    if rid != "" and (not near_exit or interior_view.resident_distance(rid) <= 1.6):
        interact_npc(rid)
        return
    if near_exit:
        exit_house()
        return
    if rid != "":
        interact_npc(rid)
        return
    exit_house()


# Palaciego u objeto examinable más cercano del palacio dentro de su alcance ("npc:id" / "obj:id").
func interior_palace_focus() -> String:
    if not interior_active or interior_view == null or interior_house != "palacio":
        return ""
    var rid: String = str(interior_view.nearest_resident(PALACE_TALK_REACH))
    var rid_d: float = interior_view.resident_distance(rid) if rid != "" else INF
    var oid: String = str(interior_view.nearest_palace_object())
    var oid_d: float = interior_view.palace_object_distance(oid) if oid != "" else INF
    if rid != "" and (oid == "" or rid_d <= oid_d):
        return "npc:" + rid
    if oid != "":
        return "obj:" + oid
    return ""


func interior_near_hint() -> String:
    if not interior_active or interior_view == null:
        return ""
    if interior_view.near_exit():
        return Texts.t("valdoria.interior.exit_hint")
    if interior_house == "palacio":
        var target: String = interior_palace_focus()
        if target.begins_with("npc:"):
            return Texts.t("valdoria.interior.talk_hint", {"npc": _npc_display_name(target.substr(4))})
        if target.begins_with("obj:"):
            var odef: Dictionary = interior_view.palace_object_def(target.substr(4))
            return Texts.t("valdoria.palace.examine_hint", {"obj": Texts.t(str(odef.get("name_key", "")))})
        return Texts.t("valdoria.interior.exit_hint")
    var rid: String = str(interior_view.nearest_resident(99.0))
    if rid != "":
        return Texts.t("valdoria.interior.talk_hint", {"npc": _npc_display_name(rid)})
    return Texts.t("valdoria.interior.exit_hint")


func interior_click(screen_pos: Vector2) -> bool:
    if not interior_active or interior_view == null:
        return false
    var act: String = str(interior_view.click_action(screen_pos))
    if act == "exit":
        exit_house()
        return true
    if act.begins_with("npc:"):
        interact_npc(act.substr(4))
        return true
    if act.begins_with("obj:"):
        return examine_palace_object(act.substr(4))
    return false


# Examina un objeto del salón del trono: muestra su descripción en el aviso.
func examine_palace_object(obj_id: String) -> bool:
    if not interior_active or interior_view == null or interior_house != "palacio":
        return false
    var odef: Dictionary = interior_view.palace_object_def(obj_id)
    if odef.is_empty():
        return false
    var tkey := str(odef.get("text_key", ""))
    var txt := Texts.t(tkey)
    if txt == "" or txt == tkey:
        return false
    notify(txt, Color("f4d696"), 3.2)
    return true


func interact_npc(force_id: String = "") -> void:
    if not player_can_act() or town == null or any_npc_window_open():
        return
    var id: String = force_id
    if interior_active:
        if id == "":
            id = interior_nearest_resident(99.0)
        var ok_res: bool = interior_home_residents().has(id) or (interior_house == "palacio" and interior_view != null and not interior_view.palace_npc_def(id).is_empty()) or not _visitable_npc_def(id).is_empty()
        if id == "" or not ok_res:
            _sfx_play("error", -5.0)
            notify(Texts.t("valdoria.interior.no_one"), Color("b8ae94"), 1.8)
            return
    else:
        if id == "":
            id = nearest_npc()
        if id == "" or not town.has_interactive_npc(id):
            _sfx_play("error", -5.0)
            notify("No hay nadie cerca para hablar", Color("b8ae94"), 1.8)
            return
        var p: Vector3 = npc_pos(id)
        if Vector2(p.x - point.x, p.z - point.z).length() > TALK_REACH + 0.75:
            _sfx_play("error", -5.0)
            notify("Estás demasiado lejos para hablar con %s" % _npc_display_name(id), Color("b8ae94"), 2.2)
            return
    if win != null and win.visible:
        win.close()
        equip_open = false
    close_loot()
    if group_win != null and group_win.visible:
        group_win.close()
    if quest_log_win != null and quest_log_win.visible:
        quest_log_win.close()
    talk_npc_id = id
    _sfx_play("loot_open", -5.0)
    show_dialogue_node("greet")
    if id == "torvald":
        tutorial_event("talk_torvald")
    refresh(0.0)


func try_click_npc(screen_pos: Vector2) -> bool:
    if not player_can_act() or town == null or cam == null:
        return false
    var ids: Array = town.interactive_npc_ids()
    if ids.is_empty():
        return false
    var best_id := ""
    var best_px := 52.0
    for id in ids:
        var info: Dictionary = town.interactive_npc(str(id))
        if info.is_empty():
            continue
        var p: Vector3 = info["pos"]
        var head := p + Vector3(0, 1.0, 0)
        if cam.is_position_behind(head):
            continue
        var sp := cam.unproject_position(head)
        var d := sp.distance_to(screen_pos)
        if d < best_px:
            best_px = d
            best_id = str(id)
    if best_id == "":
        return false
    var p2 := npc_pos(best_id)
    if Vector2(p2.x - point.x, p2.z - point.z).length() > TALK_REACH + 0.75:
        _sfx_play("error", -5.0)
        notify("Estás demasiado lejos para hablar con %s" % _npc_display_name(best_id), Color("b8ae94"), 2.2)
        return true
    interact_npc(best_id)
    return true


func try_click_door(screen_pos: Vector2) -> bool:
    if not player_can_act() or town == null or cam == null:
        return false
    if town.valdoria_houses.is_empty() and CityE.visitable_list().is_empty():
        return false
    var best_id := ""
    var best_px := 50.0
    if town.valdoria_houses.has("palacio") or (town.valdoria_root != null and town.valdoria_root.has_node("PalacioValdoria")):
        var pal_aim: Vector3 = town.VALDORIA_PALACE_CLICK_POS
        if not cam.is_position_behind(pal_aim):
            var pal_sp := cam.unproject_position(pal_aim)
            var pal_d := pal_sp.distance_to(screen_pos)
            if pal_d < best_px:
                best_px = pal_d
                best_id = str(town.VALDORIA_PALACE_ID)
    for v in CityE.visitable_list():
        var fr = v.get("front", [0.0, 0.0, 0.0])
        var aim := Vector3(float(fr[0]), float(fr[1]) + 1.0, float(fr[2]))
        if cam.is_position_behind(aim):
            continue
        var sp := cam.unproject_position(aim)
        var d := sp.distance_to(screen_pos)
        if d < best_px:
            best_px = d
            best_id = str(v.get("id", ""))
    for hid in town.valdoria_houses.keys():
        var info: Dictionary = town.valdoria_houses[hid]
        var p: Vector3 = info.get("door_world", Vector3.ZERO)
        var aim := p + Vector3(0, 0.4, 0)
        if cam.is_position_behind(aim):
            continue
        var sp := cam.unproject_position(aim)
        var d := sp.distance_to(screen_pos)
        if d < best_px:
            best_px = d
            best_id = str(hid)
    if best_id == "":
        return false
    interact_door(best_id)
    return true


# ---------- Audio local (solo lee estado ya sincronizado) ----------

# Zonas de audio del mapa actual: Valdoria (pueblo y Camino Sur), Llanuras de Verdan,
# Pinar (linde norte de pinos) y Bruma de Nihkar (rincón noroeste con niebla).
func audio_zone() -> String:
    if point.x <= -22.0 and point.z >= 56.0:
        return "bruma"
    if point.z >= 63.0:
        return "pinar"
    if point.z >= 26.0:
        return "verdan"
    return "valdoria"


func audio_combat_info() -> Dictionary:
    var info := {"kind": "", "boss_ratio": 1.0}
    if life == null or combat == null or dedicated or combat.state != Combat.State.ALIVE:
        return info
    var me: int = local_actor_id()
    var any_combat := false
    var boss_aggro := false
    var best_ratio := 1.0
    for c in life.creatures:
        if not (c is Dictionary) or not bool(c.get("alive", true)) or not bool(c.get("aggro", false)):
            continue
        var tp := int(c.get("target_pid", 0))
        if net_mode != "join" and tp != 0 and tp != me:
            continue
        if net_mode == "join":
            var node = c.get("node", null)
            if node != null:
                var dx := float(node.position.x) - point.x
                var dz := float(node.position.z) - point.z
                if dx * dx + dz * dz > 256.0:
                    continue
        if str(c.get("rank", "normal")) == "boss":
            var hm := maxf(1.0, float(c.get("hp_max", 1.0)))
            best_ratio = minf(best_ratio, clampf(float(c.get("hp", hm)) / hm, 0.0, 1.0))
            boss_aggro = true
        any_combat = true
    if boss_aggro:
        info["kind"] = "boss"
        info["boss_ratio"] = best_ratio
    elif any_combat:
        info["kind"] = "combat"
    return info


func audio_combat_kind() -> String:
    return str(audio_combat_info().get("kind", ""))


func audio_context() -> Dictionary:
    if dedicated:
        return {"zone": "", "time": "", "weather": "", "state": "none", "dawn": "0"}
    if menu_mode:
        var st := "menu"
        if login_ui != null:
            var scr := str(login_ui.screen)
            if scr == "intro":
                st = "intro"
            elif scr == "characters" or scr == "character_create":
                st = "characters"
        return {"zone": "", "time": "", "weather": "", "state": st, "dawn": "0"}
    var zone := audio_zone()
    var tod := "day"
    var weather := ""
    var dawn := "0"
    if life != null:
        var ph: Dictionary = life.day_phase()
        if not bool(ph.get("is_day", true)):
            tod = "night"
        if bool(ph.get("dawn", false)):
            dawn = "1"
        weather = str(life.weather_now)
    var ctx := {"zone": zone, "time": tod, "weather": weather, "state": "explore", "dawn": dawn}
    if zone == "valdoria" and CityE.in_city(point.x, point.z):
        var zn: Dictionary = CityE.zone_at(point.x, point.z)
        if not zn.is_empty():
            ctx["barrio"] = str(zn.get("barrio", ""))
            ctx["barrio_nombre"] = str(zn.get("name", ""))
    if tutorial_active() or tutorial_tour >= 0:
        ctx["state"] = "tutorial"
    else:
        var info := audio_combat_info()
        var kind := str(info.get("kind", ""))
        if kind != "":
            ctx["state"] = kind
            if kind == "boss":
                var ratio := float(info.get("boss_ratio", 1.0))
                ctx["boss_hp_ratio"] = "%.4f" % ratio
                ctx["boss_phase"] = str(GameData.audio_boss_phase(ratio))
    return ctx


func _on_lightning_struck() -> void:
    if dedicated:
        return
    var am = get_node_or_null("/root/AudioManager")
    if am != null and am.has_method("on_lightning"):
        am.on_lightning()


func _audio_stinger(id: String) -> void:
    if dedicated:
        return
    var am = get_node_or_null("/root/AudioManager")
    if am != null and am.has_method("play_stinger"):
        am.play_stinger(id)


func audio_duck_sources() -> Dictionary:
    if menu_mode or dedicated:
        return {"dialogue": false, "window": false}
    var dialogue: bool = any_npc_window_open()
    var window: bool = any_modal_open() or pause_open or (chat_win != null and chat_win.is_open()) or (levelup_win != null and levelup_win.visible)
    return {"dialogue": dialogue, "window": window}


func any_npc_window_open() -> bool:
    return (npc_win != null and npc_win.visible) or (shop_win != null and shop_win.visible)


func any_modal_open() -> bool:
    return equip_open or (win != null and win.visible) or (loot_win != null and loot_win.visible) or any_npc_window_open() or (group_win != null and group_win.visible) or (trade_win != null and trade_win.visible) or (quest_log_win != null and quest_log_win.visible)


func close_talk() -> void:
    if (npc_win != null and npc_win.visible) or (shop_win != null and shop_win.visible):
        cue_play("ventana_cerrar")
    talk_npc_id = ""
    shop_npc_id = ""
    if npc_win != null and npc_win.visible:
        npc_win.close()
    if shop_win != null and shop_win.visible:
        shop_win.close()


# Punto del suelo bajo el cursor (intersección del rayo con un suelo pisable cercano).
func click_ground_point(screen_pos: Vector2) -> Vector3:
    if cam == null:
        return Vector3.INF
    var o: Vector3 = cam.project_ray_origin(screen_pos)
    var dir: Vector3 = cam.project_ray_normal(screen_pos)
    var best_t := INF
    var best_pos := Vector3.INF
    for f in world.floors:
        var axis := str(f.get("axis", ""))
        var denom := dir.y
        var numer: float = float(f.y) - o.y
        if axis == "x":
            var kx: float = (float(f.get("end", f.y)) - float(f.y)) / maxf(float(f.X) - float(f.x), 0.0001)
            denom = dir.y - kx * dir.x
            numer = float(f.y) - o.y + kx * (o.x - float(f.x))
        elif axis == "z":
            var kz: float = (float(f.get("end", f.y)) - float(f.y)) / maxf(float(f.Z) - float(f.z), 0.0001)
            denom = dir.y - kz * dir.z
            numer = float(f.y) - o.y + kz * (o.z - float(f.z))
        if absf(denom) < 0.00001:
            continue
        var t: float = numer / denom
        if t <= 0.0 or t >= best_t:
            continue
        var hp: Vector3 = o + dir * t
        if not inside(f, hp.x, hp.z):
            continue
        # La altura de referencia es la del propio suelo clicado: antes se usaba point.y y
        # el clic no valia en escaleras, rampas ni terrazas a mas de max_step de altura.
        var gy: float = ground(hp.x, hp.z, hp.y)
        if is_inf(gy) or absf(gy - hp.y) > 0.6:
            continue
        if town != null and town.blocked(hp.x, hp.z):
            continue
        best_t = t
        best_pos = Vector3(hp.x, gy, hp.z)
    return best_pos


# --- Navegación del clic: rejilla de 0,5 m sobre los suelos y A* con la validez de walk() ---

func _nav_ensure_grid() -> void:
    if nav_ready or world.is_empty():
        return
    var min_x := INF
    var min_z := INF
    var max_x := -INF
    var max_z := -INF
    for f in world.floors:
        min_x = minf(min_x, float(f.x))
        min_z = minf(min_z, float(f.z))
        max_x = maxf(max_x, float(f.X))
        max_z = maxf(max_z, float(f.Z))
    if is_inf(min_x) or is_inf(max_x):
        return
    nav_min_x = min_x
    nav_min_z = min_z
    nav_cols = maxi(1, int(ceil((max_x - min_x) / NAV_CELL)))
    nav_rows = maxi(1, int(ceil((max_z - min_z) / NAV_CELL)))
    nav_cache.resize(nav_cols * nav_rows)
    nav_cache.fill(NAN)
    nav_clear.resize(nav_cols * nav_rows)
    nav_clear.fill(0.0)
    # Caja de los bloqueadores de town: fuera de ella no hace falta consultarlos.
    nav_block_bounds = Rect2()
    if town != null and not town.blockers.is_empty():
        var bx0 := INF
        var bz0 := INF
        var bx1 := -INF
        var bz1 := -INF
        for b in town.blockers:
            if b.has("c"):
                var bc: Vector2 = b["c"]
                var br := float(b["r"]) + radius + 0.02
                bx0 = minf(bx0, bc.x - br)
                bx1 = maxf(bx1, bc.x + br)
                bz0 = minf(bz0, bc.y - br)
                bz1 = maxf(bz1, bc.y + br)
            else:
                var hc: Vector2 = b["h"]
                var rc: Vector2 = b["r2"]
                bx0 = minf(bx0, rc.x - hc.x - radius - 0.02)
                bx1 = maxf(bx1, rc.x + hc.x + radius + 0.02)
                bz0 = minf(bz0, rc.y - hc.y - radius - 0.02)
                bz1 = maxf(bz1, rc.y + hc.y + radius + 0.02)
        if is_finite(bx0):
            nav_block_bounds = Rect2(bx0, bz0, bx1 - bx0, bz1 - bz0)
    nav_cell_blocks.clear()
    nav_rim_x = PackedFloat64Array()
    nav_rim_z = PackedFloat64Array()
    nav_rim_x.append(0.0)
    nav_rim_z.append(0.0)
    nav_rim_max = 0.0
    for r in rim:
        nav_rim_x.append(float(r.x))
        nav_rim_z.append(float(r.y))
        nav_rim_max = maxf(nav_rim_max, maxf(absf(float(r.x)), absf(float(r.y))))
    nav_rim_n = nav_rim_x.size()
    nav_dock_y = float(town.DOCK_Y) if town != null else 0.0
    nav_blk_count = -1
    _nav_blockers_index()
    nav_ready = true


func _nav_index(i: int, j: int) -> int:
    return j * nav_cols + i


func _nav_cell_of(x: float, z: float) -> Vector2i:
    var i := clampi(int(floor((x - nav_min_x) / NAV_CELL)), 0, nav_cols - 1)
    var j := clampi(int(floor((z - nav_min_z) / NAV_CELL)), 0, nav_rows - 1)
    return Vector2i(i, j)


func _nav_center(i: int, j: int) -> Vector2:
    return Vector2(nav_min_x + (float(i) + 0.5) * NAV_CELL, nav_min_z + (float(j) + 0.5) * NAV_CELL)


# Indice plano de bloqueadores: 5 numeros por bloqueador (tipo 0 rect / 1 circulo y su
# caja o centro+radio al cuadrado) y rejilla de 4 m con la caja ampliada por el anillo.
func _nav_blockers_index() -> void:
    var n: int = town.blockers.size() if town != null else 0
    if nav_blk_count == n:
        return
    nav_blk_count = n
    nav_blk_data = PackedFloat64Array()
    nav_blk_grid.clear()
    if n == 0:
        return
    var rmax := nav_rim_max
    for i in n:
        var b: Dictionary = town.blockers[i]
        var x0 := 0.0
        var x1 := 0.0
        var z0 := 0.0
        var z1 := 0.0
        if b.has("c"):
            var c: Vector2 = b["c"]
            var r := float(b["r"])
            nav_blk_data.append(1.0)
            nav_blk_data.append(c.x)
            nav_blk_data.append(c.y)
            nav_blk_data.append(r * r)
            nav_blk_data.append(0.0)
            x0 = c.x - r
            x1 = c.x + r
            z0 = c.y - r
            z1 = c.y + r
        else:
            var c2: Vector2 = b["r2"]
            var h2: Vector2 = b["h"]
            nav_blk_data.append(0.0)
            nav_blk_data.append(c2.x - h2.x)
            nav_blk_data.append(c2.x + h2.x)
            nav_blk_data.append(c2.y - h2.y)
            nav_blk_data.append(c2.y + h2.y)
            x0 = c2.x - h2.x
            x1 = c2.x + h2.x
            z0 = c2.y - h2.y
            z1 = c2.y + h2.y
        var i0 := int(floor((x0 - rmax) / 4.0))
        var i1 := int(floor((x1 + rmax) / 4.0))
        var j0 := int(floor((z0 - rmax) / 4.0))
        var j1 := int(floor((z1 + rmax) / 4.0))
        for j in range(j0, j1 + 1):
            for ii in range(i0, i1 + 1):
                var key := Vector2i(ii, j)
                if nav_blk_grid.has(key):
                    nav_blk_grid[key].append(i)
                else:
                    nav_blk_grid[key] = [i]


# Bloques de suelos de una celda de 8 m (8 numeros por suelo: indice, x, X, z, Z, y,
# final, tipo 0 llano / 1 pendiente en x / 2 pendiente en z). _phys_floor_grid guarda
# los indices en orden ascendente de world.floors, asi que el primero que contiene un
# punto es el mismo que devolvia _nav_center_height.
func _nav_cell_floors(cx: int, cz: int) -> PackedFloat64Array:
    var key := Vector2i(cx, cz)
    var blk = nav_cell_blocks.get(key)
    if blk != null:
        return blk
    _phys_ensure_index()
    var lst = _phys_floor_grid.get(key)
    var out := PackedFloat64Array()
    if lst != null:
        for fi in lst:
            var f_i := int(fi)
            var f: Dictionary = world.floors[f_i]
            var ax := str(f.get("axis", ""))
            var kind := 0.0
            if ax == "x":
                kind = 1.0
            elif ax == "z":
                kind = 2.0
            out.append(float(f_i))
            out.append(float(f.x))
            out.append(float(f.X))
            out.append(float(f.z))
            out.append(float(f.Z))
            out.append(float(f.y))
            out.append(float(f.get("end", f.y)))
            out.append(kind)
    nav_cell_blocks[key] = out
    return out


# Bloqueadores de town (props, macetas, arboles) y charco: misma validez que walk() en
# el centro y en los 8 puntos del borde, con arrays planos en vez de diccionarios.
func _nav_blockers_free(x: float, z: float) -> bool:
    if town == null:
        return true
    if nav_blk_count != town.blockers.size():
        _nav_blockers_index()
    if nav_blk_count == 0:
        return true
    var bb := nav_block_bounds
    if bb.size.x <= 0.0 or x < bb.position.x or x >= bb.end.x or z < bb.position.y or z >= bb.end.y:
        return true
    var rx := nav_rim_x
    var rz := nav_rim_z
    var rn := nav_rim_n
    # Charco (0,62..48,28 es el muelle, donde no hay charco).
    var rmax := nav_rim_max
    if z + rmax > 43.92 and z - rmax < 51.08 and x + rmax > 1.16 and x - rmax < 10.84:
        for k in rn:
            var px := x + rx[k]
            var pz := z + rz[k]
            if px > 1.16 and px < 10.84 and pz > 43.92 and pz < 51.08:
                if not (px >= 0.62 and px < 3.12 and pz >= 47.12 and pz < 48.28):
                    var ddx := (px - 6.0) / 4.6
                    var ddz := (pz - 47.5) / 3.4
                    if ddx * ddx + ddz * ddz < 1.1:
                        return false
    var lst = nav_blk_grid.get(Vector2i(int(floor(x / 4.0)), int(floor(z / 4.0))))
    if lst == null:
        return true
    var data := nav_blk_data
    for bi in lst:
        var o := int(bi) * 5
        if data[o] < 0.5:
            var x0 := data[o + 1]
            var x1 := data[o + 2]
            var z0 := data[o + 3]
            var z1 := data[o + 4]
            for k in rn:
                var px2 := x + rx[k]
                var pz2 := z + rz[k]
                if px2 > x0 and px2 < x1 and pz2 > z0 and pz2 < z1:
                    return false
        else:
            var cx := data[o + 1]
            var cz := data[o + 2]
            var r2 := data[o + 3]
            for k in rn:
                var dx := x + rx[k] - cx
                var dz := z + rz[k] - cz
                if dx * dx + dz * dz < r2:
                    return false
    return true


# Altura del suelo pisable en un punto (el muelle tiene su propia altura).
func _nav_center_height(x: float, z: float) -> float:
    if town != null and town.on_dock(x, z):
        return town.DOCK_Y
    _phys_ensure_index()
    var fl: Array = _phys_floor_grid.get(_phys_key(x, z), [])
    for fi in fl:
        var f: Dictionary = world.floors[int(fi)]
        if inside(f, x, z):
            return level(f, x, z)
    return INF


func _nav_pond_at(x: float, z: float) -> bool:
    if town == null or town.on_dock(x, z):
        return false
    var pond_c: Vector2 = town.POND_CENTER
    var px: float = (x - pond_c.x) / float(town.POND_RX)
    var pz: float = (z - pond_c.y) / float(town.POND_RZ)
    return px * px + pz * pz < 1.1


# Altura pisable del centro de una celda (INF si no se puede pisar); se guarda en caché.
# Usa el bloque de suelos de la celda (centro y anillo con el mismo bloque) y el indice
# plano de bloqueadores; el resultado es identico al de _nav_center_height + rim.
func _nav_cell_height(i: int, j: int) -> float:
    var idx := j * nav_cols + i
    var cached: float = nav_cache[idx]
    if not is_nan(cached):
        return cached
    var h := INF
    var cx := nav_min_x + (float(i) + 0.5) * NAV_CELL
    var cz := nav_min_z + (float(j) + 0.5) * NAV_CELL
    var ci8 := int(floor(cx / PHYS_CELL))
    var cj8 := int(floor(cz / PHYS_CELL))
    var rec: PackedFloat64Array = _nav_cell_floors(ci8, cj8)
    var n := rec.size()
    var bx0 := float(ci8) * PHYS_CELL
    var bx1 := bx0 + PHYS_CELL
    var bz0 := float(cj8) * PHYS_CELL
    var bz1 := bz0 + PHYS_CELL
    var rx := nav_rim_x
    var rz := nav_rim_z
    var rn := nav_rim_n
    var ch := INF
    var ok := true
    for k in rn:
        var px := cx + rx[k]
        var pz := cz + rz[k]
        if px > 1.16 and px < 10.84 and pz > 43.92 and pz < 51.08 and not (px >= 0.62 and px < 3.12 and pz >= 47.12 and pz < 48.28):
            var ddx := (px - 6.0) / 4.6
            var ddz := (pz - 47.5) / 3.4
            if ddx * ddx + ddz * ddz < 1.1:
                ok = false
                break
        var v := INF
        if pz >= 47.12 and pz < 48.28 and px >= 0.62 and px < 3.12:
            v = nav_dock_y
        else:
            var rp := rec
            var nn := n
            if px < bx0 or px >= bx1 or pz < bz0 or pz >= bz1:
                rp = _nav_cell_floors(int(floor(px / PHYS_CELL)), int(floor(pz / PHYS_CELL)))
                nn = rp.size()
            var m := 0
            while m < nn:
                if px >= rp[m + 1] - 0.00001 and px <= rp[m + 2] + 0.00001 and pz >= rp[m + 3] - 0.00001 and pz <= rp[m + 4] + 0.00001:
                    var kd := int(rp[m + 7])
                    if kd == 0:
                        v = rp[m + 5]
                    elif kd == 1:
                        v = lerpf(rp[m + 5], rp[m + 6], (px - rp[m + 1]) / (rp[m + 2] - rp[m + 1]))
                    else:
                        v = lerpf(rp[m + 5], rp[m + 6], (pz - rp[m + 3]) / (rp[m + 4] - rp[m + 3]))
                    break
                m += 8
        if k == 0:
            ch = v
            if is_inf(ch):
                ok = false
                break
        elif is_inf(v) or absf(v - ch) > max_step + 0.0001:
            ok = false
            break
    if ok:
        # Holgura real respecto a solidos y bloqueadores (como walk()): celdas validas
        # con el centro a >= 0,44 m; los pasos mas estrechos usan _nav_fine_escape.
        var clr := _nav_solid_clearance(cx, cz, ch, NAV_CLEAR_WIDE)
        if clr >= NAV_CLEAR_MIN and _nav_blockers_free(cx, cz):
            h = ch
            nav_clear[idx] = clr
    nav_cache[idx] = h
    return h


# Comprobación exacta (la misma que walk()) para el destino final del clic.
func _nav_point_height(x: float, z: float, h: float) -> float:
    var gy := ground(x, z, h)
    if is_inf(gy) or is_nan(gy):
        return INF
    if town != null and town.blocked(x, z):
        return INF
    for r in rim:
        if is_inf(ground(x + r.x, z + r.y, gy)) or (town != null and town.blocked(x + r.x, z + r.y)):
            return INF
    return gy


# Altura libre para muestrear un segmento del camino: suelos como walk() (centro y borde),
# holgura exacta a solidos >= min_clear y bloqueadores como walk(). Mismas condiciones
# que antes, con el bloque de suelos de la celda y el indice plano de bloqueadores.
func _nav_fast_height(x: float, z: float, h: float, min_clear: float = NAV_PATH_MIN) -> float:
    var ci8 := int(floor(x / PHYS_CELL))
    var cj8 := int(floor(z / PHYS_CELL))
    var rec: PackedFloat64Array = _nav_cell_floors(ci8, cj8)
    var n := rec.size()
    var bx0 := float(ci8) * PHYS_CELL
    var bx1 := bx0 + PHYS_CELL
    var bz0 := float(cj8) * PHYS_CELL
    var bz1 := bz0 + PHYS_CELL
    var rx := nav_rim_x
    var rz := nav_rim_z
    var rn := nav_rim_n
    var gy := INF
    for k in rn:
        var px := x + rx[k]
        var pz := z + rz[k]
        if px > 1.16 and px < 10.84 and pz > 43.92 and pz < 51.08 and not (px >= 0.62 and px < 3.12 and pz >= 47.12 and pz < 48.28):
            var ddx := (px - 6.0) / 4.6
            var ddz := (pz - 47.5) / 3.4
            if ddx * ddx + ddz * ddz < 1.1:
                return INF
        var v := INF
        if pz >= 47.12 and pz < 48.28 and px >= 0.62 and px < 3.12:
            v = nav_dock_y
        else:
            var rp := rec
            var nn := n
            if px < bx0 or px >= bx1 or pz < bz0 or pz >= bz1:
                rp = _nav_cell_floors(int(floor(px / PHYS_CELL)), int(floor(pz / PHYS_CELL)))
                nn = rp.size()
            var m := 0
            while m < nn:
                if px >= rp[m + 1] - 0.00001 and px <= rp[m + 2] + 0.00001 and pz >= rp[m + 3] - 0.00001 and pz <= rp[m + 4] + 0.00001:
                    var kd := int(rp[m + 7])
                    if kd == 0:
                        v = rp[m + 5]
                    elif kd == 1:
                        v = lerpf(rp[m + 5], rp[m + 6], (px - rp[m + 1]) / (rp[m + 2] - rp[m + 1]))
                    else:
                        v = lerpf(rp[m + 5], rp[m + 6], (pz - rp[m + 3]) / (rp[m + 4] - rp[m + 3]))
                    break
                m += 8
        if k == 0:
            if is_inf(v) or absf(v - h) > max_step + 0.0001:
                return INF
            gy = v
        elif is_inf(v) or absf(v - gy) > max_step + 0.0001:
            return INF
    if _nav_solid_clearance(x, z, gy, min_clear) < min_clear:
        return INF
    if not _nav_blockers_free(x, z):
        return INF
    return gy


func _nav_segment_clear(a: Vector3, b: Vector3, min_clear: float = NAV_PATH_MIN) -> bool:
    var d := Vector2(b.x - a.x, b.z - a.z)
    var dist := d.length()
    if dist <= 0.001:
        return true
    var count := maxi(1, ceili(dist / 0.2))
    var prev_y := a.y
    for k in range(1, count + 1):
        var t := float(k) / float(count)
        var gy := _nav_fast_height(a.x + d.x * t, a.z + d.y * t, prev_y, min_clear)
        if is_inf(gy):
            return false
        prev_y = gy
    return absf(prev_y - b.y) <= max_step + 0.0001


func _nav_nearest_valid(cell: Vector2i, max_r: int) -> Vector2i:
    if not is_inf(_nav_cell_height(cell.x, cell.y)):
        return cell
    for r in range(1, max_r + 1):
        for dj in range(-r, r + 1):
            for di in range(-r, r + 1):
                if maxi(absi(di), absi(dj)) != r:
                    continue
                var ni := cell.x + di
                var nj := cell.y + dj
                if ni < 0 or nj < 0 or ni >= nav_cols or nj >= nav_rows:
                    continue
                if not is_inf(_nav_cell_height(ni, nj)):
                    return Vector2i(ni, nj)
    return Vector2i(-1, -1)


func _nav_heap_push(ids: PackedInt32Array, fs: PackedFloat64Array, id: int, fval: float) -> void:
    ids.append(id)
    fs.append(fval)
    var k := ids.size() - 1
    while k > 0:
        var parent := (k - 1) >> 1
        if fs[parent] <= fs[k]:
            break
        var ti := ids[parent]
        ids[parent] = ids[k]
        ids[k] = ti
        var tf := fs[parent]
        fs[parent] = fs[k]
        fs[k] = tf
        k = parent


func _nav_heap_pop(ids: PackedInt32Array, fs: PackedFloat64Array) -> int:
    var top: int = ids[0]
    var last_id: int = ids[ids.size() - 1]
    var last_f: float = fs[fs.size() - 1]
    ids.resize(ids.size() - 1)
    fs.resize(fs.size() - 1)
    if not ids.is_empty():
        ids[0] = last_id
        fs[0] = last_f
        var k := 0
        var n := ids.size()
        while true:
            var l := k * 2 + 1
            var r := l + 1
            var sm := k
            if l < n and fs[l] < fs[sm]:
                sm = l
            if r < n and fs[r] < fs[sm]:
                sm = r
            if sm == k:
                break
            var ti := ids[k]
            ids[k] = ids[sm]
            ids[sm] = ti
            var tf := fs[k]
            fs[k] = fs[sm]
            fs[sm] = tf
            k = sm
    return top


# A* sobre la rejilla. Si el destino no es pisable, termina en el punto alcanzable más cercano.
# Bucle interno con indices y centros en linea y monticulo en arrays empaquetados: mismas
# formulas, mismos costes y mismo resultado que la version anterior.
func _nav_astar(from: Vector3, to: Vector3) -> Array:
    _nav_ensure_grid()
    if not nav_ready:
        return []
    var cols := nav_cols
    var rows := nav_rows
    var total := cols * rows
    var min_x := nav_min_x
    var min_z := nav_min_z
    var goal_x := to.x
    var goal_z := to.z
    var start_c := _nav_cell_of(from.x, from.z)
    var sh := _nav_cell_height(start_c.x, start_c.y)
    if is_inf(sh):
        start_c = _nav_nearest_valid(start_c, 3)
        if start_c.x < 0:
            return []
        sh = _nav_cell_height(start_c.x, start_c.y)
    var start_i := start_c.y * cols + start_c.x
    var goal_c := _nav_cell_of(goal_x, goal_z)
    if is_inf(_nav_cell_height(goal_c.x, goal_c.y)):
        goal_c = _nav_nearest_valid(goal_c, 2)
    var goal_i := -1
    if goal_c.x >= 0:
        goal_i = goal_c.y * cols + goal_c.x
    var g := PackedFloat32Array()
    g.resize(total)
    g.fill(INF)
    var came := PackedInt32Array()
    came.resize(total)
    came.fill(-1)
    var closed := PackedByteArray()
    closed.resize(total)
    closed.fill(0)
    var heap_ids := PackedInt32Array()
    var heap_f := PackedFloat64Array()
    var sdx := min_x + (float(start_c.x) + 0.5) * NAV_CELL - goal_x
    var sdz := min_z + (float(start_c.y) + 0.5) * NAV_CELL - goal_z
    var sdist := sqrt(sdx * sdx + sdz * sdz)
    g[start_i] = 0.0
    _nav_heap_push(heap_ids, heap_f, start_i, sdist * 2.4)
    var goal_idx := -1
    var best_idx := start_i
    var best_score := sdist + absf(sh - to.y) * 1.5
    var expanded := 0
    var step_lim := max_step + 0.0001
    while not heap_ids.is_empty() and expanded < NAV_MAX_EXPAND:
        var cur: int = _nav_heap_pop(heap_ids, heap_f)
        if closed[cur] == 1:
            continue
        closed[cur] = 1
        expanded += 1
        var ci: int = cur % cols
        var cj: int = int(cur / cols)
        var ch: float = nav_cache[cur]
        if is_nan(ch):
            ch = _nav_cell_height(ci, cj)
        var cx := min_x + (float(ci) + 0.5) * NAV_CELL
        var cz := min_z + (float(cj) + 0.5) * NAV_CELL
        var scx := cx - goal_x
        var scz := cz - goal_z
        var score := sqrt(scx * scx + scz * scz) + absf(ch - to.y) * 1.5
        if score < best_score:
            best_score = score
            best_idx = cur
        if cur == goal_i:
            goal_idx = cur
            break
        var g_cur: float = g[cur]
        for di in NAV_DIRS:
            var ni: int = ci + di.x
            var nj: int = cj + di.y
            if ni < 0 or nj < 0 or ni >= cols or nj >= rows:
                continue
            var nidx := nj * cols + ni
            if closed[nidx] == 1:
                continue
            var nh: float = nav_cache[nidx]
            if is_nan(nh):
                nh = _nav_cell_height(ni, nj)
            if is_inf(nh) or absf(nh - ch) > step_lim:
                continue
            var diag: bool = di.x != 0 and di.y != 0
            if diag:
                var h1: float = nav_cache[cj * cols + ni]
                if is_nan(h1):
                    h1 = _nav_cell_height(ni, cj)
                if is_inf(h1) or absf(h1 - ch) > step_lim:
                    continue
                var h2: float = nav_cache[nj * cols + ci]
                if is_nan(h2):
                    h2 = _nav_cell_height(ci, nj)
                if is_inf(h2) or absf(h2 - ch) > step_lim:
                    continue
            var hdx := min_x + (float(ni) + 0.5) * NAV_CELL - goal_x
            var hdz := min_z + (float(nj) + 0.5) * NAV_CELL - goal_z
            var step_cost := (NAV_CELL * (1.41421356 if diag else 1.0)) + absf(nh - ch) * 0.15
            var clr_n: float = nav_clear[nidx]
            if clr_n < NAV_CLEAR_WIDE:
                step_cost += (NAV_CLEAR_WIDE - clr_n) * NAV_NARROW_COST
            var tentative := g_cur + step_cost
            if tentative < g[nidx]:
                g[nidx] = tentative
                came[nidx] = cur
                _nav_heap_push(heap_ids, heap_f, nidx, tentative + sqrt(hdx * hdx + hdz * hdz) * 2.4)
    if goal_idx < 0:
        goal_idx = best_idx
    var cells: Array = []
    var walk_i := goal_idx
    var guard := 0
    while walk_i >= 0 and guard <= total:
        cells.append(walk_i)
        if walk_i == start_i:
            break
        walk_i = came[walk_i]
        guard += 1
    cells.reverse()
    if cells.is_empty() or int(cells[0]) != start_i:
        return []
    var pts: Array = []
    for cidx in cells:
        var ii: int = int(cidx) % nav_cols
        var jj: int = int(int(cidx) / nav_cols)
        var c2 := _nav_center(ii, jj)
        pts.append(Vector3(c2.x, _nav_cell_height(ii, jj), c2.y))
    return pts


# Tramo fino (rejilla de 0,25 m) desde un punto fisicamente pisable fuera de la rejilla
# principal (p. ej. dentro de un hueco de 1,0 m entre casas) hasta el centro de la celda
# principal valida mas cercana. Devuelve [punto, ..., centro_celda] o [] si no hay enlace
# dentro de NAV_FINE_HALF. Solo se usa en los extremos del trazado, no en rutas normales.
func _nav_fine_escape(anchor: Vector3) -> Array:
    _nav_ensure_grid()
    if not nav_ready:
        return []
    var step := NAV_CELL / float(NAV_FINE_DIV)
    var max_fx := nav_cols * NAV_FINE_DIV - 1
    var max_fz := nav_rows * NAV_FINE_DIV - 1
    var fx0 := maxi(0, int(floor((anchor.x - NAV_FINE_HALF - nav_min_x) / step)))
    var fx1 := mini(max_fx, int(ceil((anchor.x + NAV_FINE_HALF - nav_min_x) / step)))
    var fz0 := maxi(0, int(floor((anchor.z - NAV_FINE_HALF - nav_min_z) / step)))
    var fz1 := mini(max_fz, int(ceil((anchor.z + NAV_FINE_HALF - nav_min_z) / step)))
    if fx1 < fx0 or fz1 < fz0:
        return []
    var w := fx1 - fx0 + 1
    var h := fz1 - fz0 + 1
    var total := w * h
    var g := PackedFloat32Array()
    g.resize(total)
    g.fill(INF)
    var came := PackedInt32Array()
    came.resize(total)
    came.fill(-1)
    var closed := PackedByteArray()
    closed.resize(total)
    closed.fill(0)
    var heap_ids := PackedInt32Array()
    var heap_f := PackedFloat64Array()
    var cfx := int(round((anchor.x - nav_min_x) / step))
    var cfz := int(round((anchor.z - nav_min_z) / step))
    var seeds := 0
    for dz in range(-1, 2):
        for dx in range(-1, 2):
            var sfx := cfx + dx
            var sfz := cfz + dz
            if sfx < fx0 or sfx > fx1 or sfz < fz0 or sfz > fz1:
                continue
            var sx := nav_min_x + float(sfx) * step
            var sz := nav_min_z + float(sfz) * step
            var sy := _nav_center_height(sx, sz)
            if is_inf(sy):
                continue
            if not _nav_segment_clear(anchor, Vector3(sx, sy, sz), NAV_NARROW_MIN):
                continue
            var sid := (sfz - fz0) * w + (sfx - fx0)
            g[sid] = 0.0
            _nav_heap_push(heap_ids, heap_f, sid, 0.0)
            seeds += 1
    if seeds == 0:
        return []
    var link_id := -1
    var expanded := 0
    while not heap_ids.is_empty() and expanded < total:
        var cur: int = _nav_heap_pop(heap_ids, heap_f)
        if closed[cur] == 1:
            continue
        closed[cur] = 1
        expanded += 1
        var ci: int = cur % w
        var cj: int = int(cur / w)
        var fx: int = ci + fx0
        var fz: int = cj + fz0
        var cx := nav_min_x + float(fx) * step
        var cz := nav_min_z + float(fz) * step
        var ch := _nav_center_height(cx, cz)
        if is_inf(ch):
            continue
        if (fx & 1) == 1 and (fz & 1) == 1:
            var mi: int = (fx - 1) >> 1
            var mj: int = (fz - 1) >> 1
            if mi >= 0 and mj >= 0 and mi < nav_cols and mj < nav_rows:
                var mh := _nav_cell_height(mi, mj)
                if not is_inf(mh) and absf(mh - ch) <= max_step + 0.0001:
                    link_id = cur
                    break
        var cg: float = g[cur]
        for di in NAV_DIRS:
            var nfx: int = fx + di.x
            var nfz: int = fz + di.y
            if nfx < fx0 or nfx > fx1 or nfz < fz0 or nfz > fz1:
                continue
            var nid := (nfz - fz0) * w + (nfx - fx0)
            if closed[nid] == 1:
                continue
            var nx := nav_min_x + float(nfx) * step
            var nz := nav_min_z + float(nfz) * step
            var nh := _nav_fast_height(nx, nz, ch, NAV_NARROW_MIN)
            if is_inf(nh):
                continue
            var diag: bool = di.x != 0 and di.y != 0
            if diag:
                var ox := _nav_fast_height(nav_min_x + float(fx + di.x) * step, cz, ch, NAV_NARROW_MIN)
                var oz := _nav_fast_height(cx, nav_min_z + float(fz + di.y) * step, ch, NAV_NARROW_MIN)
                if is_inf(ox) or is_inf(oz):
                    continue
            var step_cost := step * (1.41421356 if diag else 1.0)
            var ng: float = cg + step_cost
            if ng < g[nid]:
                g[nid] = ng
                came[nid] = cur
                _nav_heap_push(heap_ids, heap_f, nid, ng)
    if link_id < 0:
        return []
    var ids: Array = []
    var walk_id := link_id
    var guard := 0
    while walk_id >= 0 and guard <= total:
        ids.append(walk_id)
        if came[walk_id] < 0:
            break
        walk_id = came[walk_id]
        guard += 1
    ids.reverse()
    var pts: Array = []
    for wid in ids:
        var wi: int = int(wid) % w
        var wj: int = int(int(wid) / w)
        var wx := nav_min_x + float(wi + fx0) * step
        var wz := nav_min_z + float(wj + fz0) * step
        var wy := _nav_center_height(wx, wz)
        if is_inf(wy):
            wy = anchor.y
        pts.append(Vector3(wx, wy, wz))
    if pts.is_empty():
        return []
    var out: Array = []
    if Vector2(pts[0].x - anchor.x, pts[0].z - anchor.z).length() > 0.03 or absf(pts[0].y - anchor.y) > 0.03:
        out.append(anchor)
    out.append_array(pts)
    return out


# Punto mas lejano del camino base visible desde el ancla (bits binarios: ~log n pruebas
# en vez de recorrer el resto del camino entero en cada tramo).
func _nav_farthest_clear(anchor: Vector3, raw: Array, idx: int) -> int:
    var last := raw.size() - 1
    if idx >= last:
        return last
    if _nav_segment_clear(anchor, raw[last]):
        return last
    var lo := idx
    var span := 1
    while lo + span * 2 <= last:
        span *= 2
    while span >= 1:
        var probe := lo + span
        if probe <= last and _nav_segment_clear(anchor, raw[probe]):
            lo = probe
        span = int(span / 2)
    return lo

# Allana el camino con línea de visión y añade el destino exacto si se puede pisar.
# Si el jugador o el destino están en un paso estrecho fuera de la rejilla principal
# (p. ej. un hueco de 1,0 m entre casas), une el trazado principal con un tramo fino.
func _click_build_path() -> bool:
    click_path = []
    click_path_index = 0
    _nav_ensure_grid()
    if not nav_ready:
        click_path = [click_target]
        return not is_inf(_nav_point_height(click_target.x, click_target.z, click_target.y))
    var dest_ok := not is_inf(_nav_point_height(click_target.x, click_target.z, click_target.y))
    # Atajo directo con holgura comoda (calles y escaleras despejadas).
    if dest_ok and _nav_segment_clear(point, click_target):
        click_path = [click_target]
        return true
    var s_c := _nav_cell_of(point.x, point.z)
    var start_valid := not is_inf(_nav_cell_height(s_c.x, s_c.y))
    var g_c := _nav_cell_of(click_target.x, click_target.z)
    var goal_valid := not is_inf(_nav_cell_height(g_c.x, g_c.y))
    # Dentro de un paso estrecho, línea recta con la holgura minima (radio + margen).
    if dest_ok and (not start_valid or not goal_valid) and _nav_segment_clear(point, click_target, NAV_NARROW_MIN):
        click_path = [click_target]
        return true
    var pre: Array = []
    var start_pt: Vector3 = point
    if not start_valid:
        pre = _nav_fine_escape(point)
        if pre.size() >= 2:
            start_pt = pre[pre.size() - 1]
        else:
            var nvs := _nav_nearest_valid(s_c, 4)
            if nvs.x >= 0:
                var ncs := _nav_center(nvs.x, nvs.y)
                var nys := _nav_cell_height(nvs.x, nvs.y)
                var npt := Vector3(ncs.x, nys, ncs.y)
                if _nav_segment_clear(point, npt, NAV_NARROW_MIN):
                    pre = [point, npt]
                    start_pt = npt
    var post: Array = []
    var goal_pt: Vector3 = click_target
    var goal_link := false
    if dest_ok and not goal_valid:
        var esc := _nav_fine_escape(click_target)
        if esc.size() >= 2:
            goal_pt = esc[esc.size() - 1]
            esc.reverse()
            post = esc
            goal_link = true
        else:
            var nvg := _nav_nearest_valid(g_c, 8)
            if nvg.x >= 0:
                var ngc := _nav_center(nvg.x, nvg.y)
                goal_pt = Vector3(ngc.x, _nav_cell_height(nvg.x, nvg.y), ngc.y)
    var raw := _nav_astar(start_pt, goal_pt)
    if raw.is_empty():
        click_path = []
        return false
    var main_pts: Array = []
    var anchor: Vector3 = start_pt
    var idx := 0
    while idx < raw.size():
        var far := _nav_farthest_clear(anchor, raw, idx)
        main_pts.append(raw[far])
        anchor = raw[far]
        idx = far + 1
    var last_pt: Vector3 = main_pts[main_pts.size() - 1]
    if goal_link:
        if Vector2(last_pt.x - goal_pt.x, last_pt.z - goal_pt.z).length() > 0.26 or absf(last_pt.y - goal_pt.y) > max_step + 0.0001:
            post = []
            goal_pt = click_target
            goal_link = false
    if not goal_link and Vector2(last_pt.x - click_target.x, last_pt.z - click_target.z).length() > 0.05:
        if dest_ok and (_nav_segment_clear(anchor, click_target) or _nav_segment_clear(anchor, click_target, NAV_NARROW_MIN)):
            main_pts.append(click_target)
    var full: Array = []
    for i in range(0, maxi(0, pre.size() - 1)):
        full.append(pre[i])
    for p in main_pts:
        full.append(p)
    if goal_link:
        var from_i := 0
        var tail: Vector3 = full[full.size() - 1]
        if Vector2(tail.x - post[0].x, tail.z - post[0].z).length() < 0.05 and absf(tail.y - post[0].y) < 0.05:
            from_i = 1
        for i in range(from_i, post.size()):
            full.append(post[i])
    while not full.is_empty() and Vector2(full[0].x - point.x, full[0].z - point.z).length() < 0.05:
        full.remove_at(0)
    click_path = full
    click_path_index = 0
    return not click_path.is_empty()


# Desplazamiento con clic: sigue el camino trazado a velocidad de caminar (sin correr).
func try_click_move(screen_pos: Vector2) -> bool:
    if menu_mode or pause_open or tutorial_tour >= 0 or not player_can_act() or cam == null:
        return false
    if chat_win != null and chat_win.is_open():
        return false
    if any_modal_open():
        return false
    var dest := click_ground_point(screen_pos)
    if is_inf(dest.x):
        return false
    click_target = dest
    click_stuck_t = 0.0
    click_repaths = 0
    if not _click_build_path():
        click_move_active = false
        click_path = []
        _sfx_play("error", -5.0)
        notify(Texts.t("valdoria.click.no_path"), Color("b8ae94"), 2.2)
        return false
    click_move_active = true
    overview = false
    _start_click_fx(dest)
    return true


func _click_move_step(delta: float) -> bool:
    if pause_open or tutorial_tour >= 0 or not player_can_act() or (chat_win != null and chat_win.is_open()) or any_modal_open():
        return false
    if click_path.is_empty() or click_path_index >= click_path.size():
        return false
    var target: Vector3 = click_path[click_path_index]
    var rem := Vector2(target.x - point.x, target.z - point.z)
    var dist := rem.length()
    if dist <= 0.05:
        click_path_index += 1
        return click_path_index < click_path.size()
    var world_dir := rem / dist
    var cam_right := Vector2(cos(yaw), -sin(yaw))
    var cam_back := Vector2(sin(yaw), cos(yaw))
    facing = facing_from(Vector2(world_dir.dot(cam_right), world_dir.dot(cam_back)))
    var walk_speed := 4.5
    if look["mount"] != "ninguna":
        var sp: Array = MOUNT_SPEEDS.get(look["mount"], [6.4, 10.0])
        walk_speed = sp[0]
    motion = "walk"
    var step: float = minf(delta * walk_speed, dist)
    var before := point
    var n := ceili(step / minf(.055, radius * .5))
    for i in n:
        walk(world_dir * step / n)
    var moved := Vector2(point.x - before.x, point.z - before.z).length()
    if moved < step * 0.35:
        click_stuck_t += delta
        if click_stuck_t >= 0.25:
            click_stuck_t = 0.0
            click_repaths += 1
            if click_repaths > 3:
                return false
            _click_build_path()
    else:
        click_stuck_t = 0.0
        if dist - moved <= 0.06 or step >= dist - 0.0001:
            click_path_index += 1
    return click_path_index < click_path.size()


func _valdoria_topic(npc_id: String, topic_id: String) -> Dictionary:
    var vdef: Dictionary = Neighbors.npc(npc_id)
    var topics = vdef.get("topics", [])
    if topics is Array:
        for tp in topics:
            if tp is Dictionary and str(tp.get("id", "")) == topic_id:
                return tp
    return {}


# Palaciegos del Palacio de Valdoria: datos locales de house_interior.gd (sin neighbors.json).
func _palace_npc_def(npc_id: String) -> Dictionary:
    if not interior_active or interior_house != "palacio" or interior_view == null or npc_id == "":
        return {}
    return interior_view.palace_npc_def(npc_id)


func _palace_npc_name(npc_id: String) -> String:
    var d: Dictionary = _palace_npc_def(npc_id)
    if d.is_empty():
        return npc_id
    return Texts.t(str(d.get("name_key", npc_id)))


func _show_palace_dialogue(node: String) -> void:
    if talk_npc_id == "" or npc_win == null:
        return
    var pdef: Dictionary = _palace_npc_def(talk_npc_id)
    if pdef.is_empty():
        return
    var pname := Texts.t(str(pdef.get("name_key", talk_npc_id)))
    var ptitle := Texts.t(str(pdef.get("title_key", "")))
    var sheet := "res://assets/villager_%s.png" % str(pdef.get("sheet", "blue"))
    var bye_lbl := Texts.t("valdoria.bye")
    var body := Texts.t(str(pdef.get("greet_key", "valdoria.npc_greet")))
    var opts: Array = []
    var handled := false
    var topics = pdef.get("topics", [])
    if node.begins_with("topic:") and topics is Array:
        var tid := node.substr(6)
        for tp in topics:
            if tp is Dictionary and str(tp.get("id", "")) == tid:
                body = Texts.t(str(tp.get("text_key", body)))
                opts = [{"id": "back", "label": "Volver"}, {"id": "bye", "label": bye_lbl}]
                handled = true
                break
    if not handled:
        body = Texts.t(str(pdef.get("greet_key", "valdoria.npc_greet")))
        if topics is Array:
            for tp in topics:
                if tp is Dictionary and str(tp.get("id", "")) != "" and str(tp.get("label_key", "")) != "":
                    opts.append({"id": "topic:" + str(tp["id"]), "label": Texts.t(str(tp["label_key"]))})
        opts.append({"id": "bye", "label": bye_lbl})
    npc_win.show_node(talk_npc_id, pname, ptitle, sheet, body, opts)


# Diálogos de Valdoria (Fase C): saludo propio, misión de la casa (si la tiene) y temas
# de conversación. Los textos vienen de neighbors.json; los botones de sistema reutilizan
# los mismos ids que Torvald y Maren.
func _show_valdoria_dialogue(node: String) -> void:
    if talk_npc_id == "" or npc_win == null:
        return
    var vdef: Dictionary = Neighbors.npc(talk_npc_id)
    if vdef.is_empty():
        return
    var vname := str(vdef.get("name", talk_npc_id))
    var vtitle := str(vdef.get("title", ""))
    var sheet := "res://assets/villager_%s.png" % str(vdef.get("sheet", "blue"))
    var bye_lbl := Texts.t("valdoria.bye")
    var qid := Neighbors.quest_id_for_npc(talk_npc_id)
    var qdef: Dictionary = Neighbors.quest(qid) if qid != "" else {}
    var body := str(vdef.get("greet", Texts.t("valdoria.npc_greet", {"name": vname})))
    var opts: Array = []
    var handled := false
    if qid != "" and node == "quest_offer":
        body = str(qdef.get("offer", body))
        opts = [
            {"id": "quest_accept", "label": "Aceptar la misión"},
            {"id": "back", "label": "Todavía no"},
            {"id": "bye", "label": bye_lbl},
        ]
        handled = true
    elif qid != "" and node == "quest_accepted":
        body = "Misión aceptada: %s. %s" % [str(qdef.get("title", qid)), str(qdef.get("active", ""))]
        opts = [{"id": "back", "label": "Volver"}, {"id": "bye", "label": bye_lbl}]
        handled = true
    elif qid != "" and node == "quest_info":
        body = str(qdef.get("active", body))
        if quests != null and quests.status(qid) == "done":
            body = str(qdef.get("claimed", body))
        elif quests != null:
            body += " (%d/%d)" % [quests.kills(qid), quests.need(qid)]
        opts = [{"id": "back", "label": "Volver"}, {"id": "bye", "label": bye_lbl}]
        handled = true
    elif qid != "" and node == "quest_claimed":
        body = str(qdef.get("claimed", body))
        opts = [{"id": "back", "label": "Volver"}, {"id": "bye", "label": bye_lbl}]
        handled = true
    elif node.begins_with("topic:"):
        var topic: Dictionary = _valdoria_topic(talk_npc_id, node.substr(6))
        if not topic.is_empty():
            body = str(topic.get("text", body))
            opts = [{"id": "back", "label": "Volver"}, {"id": "bye", "label": bye_lbl}]
            handled = true
    if not handled:
        body = str(vdef.get("greet", Texts.t("valdoria.npc_greet", {"name": vname})))
        if qid != "" and quests != null:
            var st: String = quests.status(qid)
            var qtitle := str(qdef.get("title", qid))
            if st == "none":
                opts.append({"id": "quest_offer", "label": "Misión: %s" % qtitle})
            elif st == "active" and quests.is_ready(qid):
                body = str(qdef.get("ready", body))
                opts.append({"id": "quest_claim", "label": "Entregar misión: %s (+%d Aureus)" % [qtitle, int(qdef.get("reward_aureus", 0))]})
            elif st == "active":
                opts.append({"id": "quest_info", "label": "Misión en curso: %s (%d/%d)" % [qtitle, quests.kills(qid), quests.need(qid)]})
        var topics = vdef.get("topics", [])
        if topics is Array:
            for tp in topics:
                if tp is Dictionary and str(tp.get("id", "")) != "" and str(tp.get("label", "")) != "":
                    opts.append({"id": "topic:" + str(tp["id"]), "label": str(tp["label"])})
        opts.append({"id": "bye", "label": bye_lbl})
    npc_win.show_node(talk_npc_id, vname, vtitle, sheet, body, opts)


func _show_barber_dialogue(node: String) -> void:
    if npc_win == null:
        return
    var cost := barber_cost()
    var body := ""
    var opts: Array = []
    if node.begins_with("barber_bought:"):
        var bid := int(node.substr("barber_bought:".length()))
        body = Texts.t("barber.bought", {"color": _barber_color_name(bid)})
    elif node.begins_with("barber_worn:"):
        var wid := int(node.substr("barber_worn:".length()))
        body = Texts.t("barber.worn", {"color": _barber_color_name(wid)})
    elif node == "barber_wait":
        body = Texts.t("barber.wait")
    else:
        var have := int(combat.aureus) if combat != null else 0
        body = Texts.t("barber.greet", {"cost": cost, "have": have})
    if node != "barber_wait":
        for id in _barber_fantasy_ids():
            if hair_color_unlocked(id):
                opts.append({"id": "barber_wear:%d" % id, "label": Texts.t("barber.option_wear", {"color": _barber_color_name(id)})})
            else:
                opts.append({"id": "barber_buy:%d" % id, "label": Texts.t("barber.option_buy", {"color": _barber_color_name(id), "cost": cost})})
        opts.append({"id": "bye", "label": "Adiós"})
    npc_win.show_node(talk_npc_id, BARBER_NAME, BARBER_TITLE, "res://assets/villager_%s.png" % BARBER_SHEET, body, opts)


func _barber_request_unlock(item_id: int) -> void:
    if _barber_fantasy_ids().find(item_id) < 0:
        _show_barber_dialogue("greet")
        return
    if hair_color_unlocked(item_id):
        if pick_look_value("hair_color", item_id):
            _sfx_play("confirm", -5.0)
        _show_barber_dialogue("barber_worn:%d" % item_id)
        return
    if net_mode == "join" and character_id > 0:
        if barber_pending:
            return
        barber_pending = true
        _show_barber_dialogue("barber_wait")
        rpc_id(1, "c2s_barber_unlock", item_id)
        return
    var cost := barber_cost()
    var have := int(combat.aureus) if combat != null else 0
    if combat == null or have < cost:
        _sfx_play("error", -5.0)
        notify(Texts.t("barber.no_aureus", {"color": _barber_color_name(item_id), "cost": cost, "have": have}), Color("ff8a72"), 2.8)
        _show_barber_dialogue("greet")
        return
    if not combat.spend_aureus(cost, "barbero"):
        _show_barber_dialogue("greet")
        return
    if not local_unlocks.has(item_id):
        local_unlocks.append(item_id)
    pick_look_value("hair_color", item_id)
    save_now()
    cue_play("monedas_pagar")
    notify(Texts.t("barber.unlocked", {"color": _barber_color_name(item_id), "cost": cost}), Color("ffd27a"), 3.2)
    _show_barber_dialogue("barber_bought:%d" % item_id)


func show_dialogue_node(node: String) -> void:
    if talk_npc_id == "" or npc_win == null:
        return
    if talk_npc_id == BARBER_NPC_ID:
        _show_barber_dialogue(node)
        refresh(0.0)
        return
    var vdef: Dictionary = Neighbors.npc(talk_npc_id)
    if not vdef.is_empty():
        _show_valdoria_dialogue(node)
        refresh(0.0)
        return
    if not _palace_npc_def(talk_npc_id).is_empty():
        _show_palace_dialogue(node)
        refresh(0.0)
        return
    if not _visitable_npc_def(talk_npc_id).is_empty():
        _show_visitable_dialogue(node)
        refresh(0.0)
        return
    var ndef: Dictionary = GameData.npc(talk_npc_id)
    var qid: String = str(ndef.get("quest", ""))
    var qdef: Dictionary = Quests.def_of(qid) if qid != "" else {}
    var text := str(ndef.get("greet", "..."))
    var opts: Array = []
    match node:
        "quest_offer":
            text = str(qdef.get("offer", ""))
            opts = [{"id": "quest_accept", "label": "Aceptar la misión"}, {"id": "back", "label": "Todavía no"}]
        "quest_accepted":
            text = "Misión aceptada: %s. %s" % [str(qdef.get("title", "")), str(qdef.get("active", ""))]
            opts = [{"id": "back", "label": "Volver"}, {"id": "bye", "label": "Adiós"}]
        "quest_info":
            text = str(qdef.get("active", ""))
            if qid != "":
                text += " (%d/%d)" % [quests.kills(qid), quests.need(qid)]
            opts = [{"id": "back", "label": "Volver"}, {"id": "bye", "label": "Adiós"}]
        "quest_claimed":
            text = str(qdef.get("claimed", ""))
            opts = [{"id": "back", "label": "Volver"}, {"id": "bye", "label": "Adiós"}]
        "lore":
            text = str(ndef.get("lore", ""))
            opts = [{"id": "back", "label": "Volver"}, {"id": "bye", "label": "Adiós"}]
        "story_grendar":
            text = str(ndef.get("grendar", ""))
            opts = [{"id": "back", "label": "Volver"}, {"id": "bye", "label": "Adiós"}]
        "story_brokhar":
            text = str(ndef.get("brokhar", ""))
            opts = [{"id": "back", "label": "Volver"}, {"id": "bye", "label": "Adiós"}]
        _:
            text = str(ndef.get("greet", "..."))
            if qid != "":
                var st: String = quests.status(qid)
                var qtitle: String = str(qdef.get("title", qid))
                if st == "none":
                    opts.append({"id": "quest_offer", "label": "Misión: %s" % qtitle})
                elif st == "active" and quests.is_ready(qid):
                    opts.append({"id": "quest_claim", "label": "Entregar misión: %s (+%d Aureus)" % [qtitle, int(qdef.get("reward_aureus", 0))]})
                elif st == "active":
                    opts.append({"id": "quest_info", "label": "Misión en curso: %s (%d/%d)" % [qtitle, quests.kills(qid), quests.need(qid)]})
            if str(ndef.get("lore", "")) != "":
                opts.append({"id": "lore", "label": "¿Qué sabes de Grendar y Brokhar?"})
            if str(ndef.get("grendar", "")) != "":
                opts.append({"id": "story_grendar", "label": "Historia de Grendar"})
            if str(ndef.get("brokhar", "")) != "":
                opts.append({"id": "story_brokhar", "label": "Historia de Brokhar"})
            if str(ndef.get("shop", "")) != "":
                opts.append({"id": "shop", "label": "Comprar y vender"})
            opts.append({"id": "bye", "label": "Adiós"})
    npc_win.show_node(talk_npc_id, str(ndef.get("name", "")), str(ndef.get("title", "")), "res://assets/villager_%s.png" % str(ndef.get("sheet", "blue")), text, opts)
    refresh(0.0)


func dialogue_choose(option_id: String) -> void:
    if talk_npc_id == "" or not player_can_act():
        close_talk()
        refresh(0.0)
        return
    if talk_npc_id == BARBER_NPC_ID:
        match option_id:
            "bye":
                close_talk()
            "back":
                _show_barber_dialogue("greet")
            _:
                if option_id.begins_with("barber_wear:"):
                    var wid := int(option_id.substr("barber_wear:".length()))
                    if hair_color_unlocked(wid) and pick_look_value("hair_color", wid):
                        _sfx_play("confirm", -5.0)
                        _show_barber_dialogue("barber_worn:%d" % wid)
                    else:
                        _show_barber_dialogue("greet")
                elif option_id.begins_with("barber_buy:"):
                    _barber_request_unlock(int(option_id.substr("barber_buy:".length())))
                else:
                    _show_barber_dialogue("greet")
        refresh(0.0)
        return
    if not _palace_npc_def(talk_npc_id).is_empty():
        match option_id:
            "bye":
                close_talk()
            "back":
                show_dialogue_node("greet")
            _:
                if option_id.begins_with("topic:"):
                    show_dialogue_node(option_id)
                else:
                    show_dialogue_node("greet")
        refresh(0.0)
        return
    if not _visitable_npc_def(talk_npc_id).is_empty():
        var sqid := VisitableServices.quest_id_for_npc(talk_npc_id)
        match option_id:
            "bye":
                close_talk()
            "shop":
                open_shop_for(talk_npc_id)
            "quest_offer":
                show_dialogue_node("quest_offer")
            "quest_accept":
                if sqid != "" and accept_quest(sqid):
                    show_dialogue_node("quest_accepted")
                else:
                    show_dialogue_node("greet")
            "quest_claim":
                if sqid != "" and claim_quest(sqid):
                    if net_mode == "join":
                        close_talk()
                    else:
                        show_dialogue_node("quest_claimed")
                else:
                    show_dialogue_node("greet")
            "quest_info":
                show_dialogue_node("quest_info")
            "back":
                show_dialogue_node("greet")
            _:
                if option_id.begins_with("topic:"):
                    show_dialogue_node(option_id)
                else:
                    show_dialogue_node("greet")
        refresh(0.0)
        return
    if not Neighbors.npc(talk_npc_id).is_empty():
        var vqid := Neighbors.quest_id_for_npc(talk_npc_id)
        match option_id:
            "bye":
                close_talk()
            "quest_offer":
                show_dialogue_node("quest_offer")
            "quest_accept":
                if vqid != "" and accept_quest(vqid):
                    show_dialogue_node("quest_accepted")
                else:
                    show_dialogue_node("greet")
            "quest_claim":
                if vqid != "" and claim_quest(vqid):
                    if net_mode == "join":
                        close_talk()
                    else:
                        show_dialogue_node("quest_claimed")
                else:
                    show_dialogue_node("greet")
            "quest_info":
                show_dialogue_node("quest_info")
            "back":
                show_dialogue_node("greet")
            _:
                if option_id.begins_with("topic:"):
                    show_dialogue_node(option_id)
                else:
                    show_dialogue_node("greet")
        refresh(0.0)
        return
    var ndef: Dictionary = GameData.npc(talk_npc_id)
    var qid: String = str(ndef.get("quest", ""))
    match option_id:
        "bye":
            close_talk()
        "shop":
            open_shop_for(talk_npc_id)
        "quest_offer":
            show_dialogue_node("quest_offer")
        "quest_accept":
            if accept_quest(qid):
                show_dialogue_node("quest_accepted")
            else:
                show_dialogue_node("greet")
        "quest_claim":
            if claim_quest(qid):
                if net_mode == "join":
                    close_talk()
                else:
                    show_dialogue_node("quest_claimed")
            else:
                show_dialogue_node("greet")
        "quest_info":
            show_dialogue_node("quest_info")
        "lore":
            show_dialogue_node("lore")
        "story_grendar":
            show_dialogue_node("story_grendar")
        "story_brokhar":
            show_dialogue_node("story_brokhar")
        "back":
            show_dialogue_node("greet")
        _:
            show_dialogue_node("greet")
    refresh(0.0)


func npc_name_for(qid: String) -> String:
    var def: Dictionary = Quests.def_of(qid)
    var nid := str(def.get("npc", ""))
    var ndef: Dictionary = Neighbors.npc(nid)
    if ndef.is_empty():
        ndef = GameData.npc(nid)
    if ndef.is_empty() and def.has("npc_name"):
        return str(def.get("npc_name", "el mercader"))
    return str(ndef.get("name", "el mercader"))


func accept_quest(qid: String) -> bool:
    if not player_can_act() or quests == null or Quests.def_of(qid).is_empty():
        return false
    if not quests.accept(qid):
        return false
    var def: Dictionary = Quests.def_of(qid)
    _sfx_play("pickup", -3.0)
    notify("Misión aceptada: %s" % str(def.get("title", qid)), Color("ffd27a"), 3.0)
    tutorial_event("quest")
    if net_mode == "join":
        rpc_id(1, "c2s_quest", "accept", qid)
    else:
        _valdoria_host_tick(0.0, true)
    return true


func claim_quest(qid: String) -> bool:
    if not player_can_act() or quests == null or Quests.def_of(qid).is_empty():
        return false
    if not quests.is_ready(qid):
        var def0: Dictionary = Quests.def_of(qid)
        _sfx_play("error", -5.0)
        notify("Aún no completas: %s (%d/%d)" % [str(def0.get("title", qid)), quests.kills(qid), quests.need(qid)], Color("ffb35c"), 2.8)
        return false
    if net_mode == "join":
        rpc_id(1, "c2s_quest", "claim", qid)
        return true
    var reward: int = quests.turn_in(qid)
    if reward <= 0:
        return false
    var def: Dictionary = Quests.def_of(qid)
    combat.add_aureus(reward, "mision:" + qid)
    _sfx_play("take_all", -3.0)
    cue_play("monedas_recibir", -1.0)
    notify("Misión completada: %s (+%d Aureus)" % [str(def.get("title", qid)), reward], Color("ffd27a"), 3.4)
    _valdoria_host_tick(0.0, true)
    return true


func _quest_kill(attacker_pid: int, res: Dictionary) -> void:
    if life == null or quests == null or not bool(res.get("killed", false)):
        return
    var uid := str(res.get("id", ""))
    if not life.creature_by_id.has(uid):
        return
    var kind := str(life.creature_by_id[uid].get("kind", ""))
    if kind == "":
        return
    if attacker_pid == 1 or net_mode == "":
        var adv: Array = quests.add_kill(kind)
        for qid in adv:
            var def: Dictionary = Quests.def_of(qid)
            var title := str(def.get("title", qid))
            if quests.is_ready(qid):
                notify("Misión: %s (%d/%d). Vuelve con %s" % [title, quests.kills(qid), quests.need(qid), npc_name_for(qid)], Color("ffd27a"), 3.6)
            else:
                notify("Misión: %s (%d/%d)" % [title, quests.kills(qid), quests.need(qid)], Color("ffd27a"), 2.8)
        return
    if net_mode != "host" or not peer_vitals.has(attacker_pid):
        return
    var q: Dictionary = quests_remote.get(attacker_pid, {})
    var advanced := false
    for qid2 in Quests.all_defs().keys():
        var def2: Dictionary = Quests.def_of(str(qid2))
        if str(def2.get("kind", "")) != kind:
            continue
        var cur: Dictionary = q.get(qid2, {"status": "none", "kills": 0})
        if str(cur.get("status", "none")) != "active":
            continue
        var before := int(cur.get("kills", 0))
        var need_v := maxi(1, int(def2.get("need", 1)))
        cur["kills"] = mini(need_v, before + 1)
        q[qid2] = cur
        if int(cur["kills"]) > before:
            advanced = true
            var title2 := str(def2.get("title", qid2))
            var extra := ". Vuelve con %s" % npc_name_for(qid2) if int(cur["kills"]) >= need_v else ""
            rpc_id(attacker_pid, "s2c_notify", "Misión: %s (%d/%d)%s" % [title2, int(cur["kills"]), need_v, extra], Color("ffd27a"), 3.2)
    if advanced:
        quests_remote[attacker_pid] = q
        rpc_id(attacker_pid, "s2c_quest", q)


# ---------- experiencia y niveles (Fase 4) ----------

# XP que da la criatura derrotada en `res` (0 si no corresponde a ninguna).
func _kill_xp(res: Dictionary) -> int:
    if life == null or not bool(res.get("killed", false)):
        return 0
    var uid := str(res.get("id", ""))
    if not life.creature_by_id.has(uid):
        return 0
    return GameData.creature_xp(str(life.creature_by_id[uid].get("kind", "")))


# El anfitrión (o el jugador solo) es la autoridad de la experiencia. En red guarda el
# nivel y la XP de cada cliente en progress_remote y los envía con s2c_progress;
# el cliente solo aplica lo que llega del anfitrión.
func _award_xp(attacker_pid: int, res: Dictionary) -> void:
    var amount: int = _kill_xp(res)
    if amount <= 0 or combat == null:
        return
    if attacker_pid == 1 or net_mode == "":
        # La señal leveled_up de combat.gd abre la ventana y avisa (_on_leveled_up).
        combat.add_xp(amount)
        return
    if net_mode != "host" or not peer_vitals.has(attacker_pid):
        return
    var prog: Dictionary = progress_remote.get(attacker_pid, {"level": 1, "xp": 0, "kills": 0})
    var lv: int = clampi(int(prog.get("level", 1)), 1, GameData.max_level())
    var cur_xp: int = maxi(0, int(prog.get("xp", 0)))
    var kills0: int = maxi(0, int(prog.get("kills", 0))) + 1
    if lv >= GameData.max_level():
        progress_remote[attacker_pid] = {"level": lv, "xp": 0, "kills": kills0}
        return
    cur_xp += amount
    while lv < GameData.max_level() and cur_xp >= GameData.xp_to_next(lv):
        cur_xp -= GameData.xp_to_next(lv)
        lv += 1
    if lv >= GameData.max_level():
        cur_xp = 0
    progress_remote[attacker_pid] = {"level": lv, "xp": cur_xp, "kills": kills0}
    rpc_id(attacker_pid, "s2c_progress", lv, cur_xp)


func _on_leveled_up(old_level: int, new_level: int) -> void:
    _show_level_up(old_level, new_level)


func _show_level_up(old_level: int, new_level: int) -> void:
    if combat == null or new_level <= old_level:
        return
    var levels: int = new_level - old_level
    if levelup_win != null:
        levelup_win.show_level(new_level, levels)
    levelup_t = LEVELUP_SHOW_TIME
    _sfx_play("take_all", -3.0)
    _sfx_play("pickup", -2.0)
    notify("¡Subes a nivel %d! %s" % [new_level, combat.level_gain_text(levels)], Color("ffd27a"), 3.8)


func _close_level_up() -> void:
    if levelup_win != null and levelup_win.visible:
        cue_play("ventana_cerrar")
    levelup_t = 0.0
    if levelup_win != null and levelup_win.visible:
        levelup_win.close()


# ---------- tienda ----------

func shop_def(shop_id: String) -> Dictionary:
    var sd: Dictionary = VisitableServices.shop_def(shop_id)
    if not sd.is_empty():
        return sd
    return GameData.shop(shop_id)


func _npc_shop_id(npc_id: String) -> String:
    if npc_id.begins_with("vis_"):
        return VisitableServices.npc_shop_id(npc_id)
    return str(GameData.npc(npc_id).get("shop", ""))


func open_shop_for(npc_id: String) -> void:
    var shop_id: String = _npc_shop_id(npc_id)
    if shop_id == "" or shop_def(shop_id).is_empty() or shop_win == null:
        return
    close_talk()
    talk_npc_id = npc_id
    shop_npc_id = npc_id
    shop_win.open(npc_id, shop_id)
    _sfx_play("loot_open", -4.0)
    refresh(0.0)


func _refresh_shop() -> void:
    if shop_win != null and shop_win.visible:
        shop_win.queue_redraw()


func _shop_has(shop_id: String, item_id: String) -> bool:
    if not Combat.ITEMS.has(item_id):
        return false
    return (shop_def(shop_id).get("items", []) as Array).has(item_id)


func _shop_id_near(pos: Vector3) -> String:
    for id in GameData.npcs().keys():
        var def: Dictionary = GameData.npc(str(id))
        if str(def.get("shop", "")) == "":
            continue
        var p: Array = def.get("pos", [0, 0])
        if Vector2(float(p[0]) - pos.x, float(p[1]) - pos.z).length() <= TALK_REACH + 0.75:
            return str(def["shop"])
    for v in CityE.visitable_list():
        if str(v.get("kind", "")) != "servicio":
            continue
        var sid: String = VisitableServices.shop_id_for_house(str(v.get("id", "")))
        if sid == "":
            continue
        var fr: Array = v.get("front", [])
        if fr.size() < 3:
            continue
        if Vector2(float(fr[0]) - pos.x, float(fr[2]) - pos.z).length() <= TALK_REACH + 0.75:
            return sid
    return ""


func _shop_too_far() -> bool:
    if shop_npc_id.begins_with("vis_"):
        var vhid := shop_npc_id.substr(4)
        if interior_active and interior_house == vhid and VisitableServices.has_shop(vhid):
            return false
        close_talk()
        _sfx_play("error", -5.0)
        notify("Estás demasiado lejos del mercader", Color("b8ae94"), 2.2)
        return true
    var sp := npc_pos(shop_npc_id)
    if shop_npc_id == "" or Vector2(sp.x - point.x, sp.z - point.z).length() > TALK_REACH + 0.75:
        close_talk()
        _sfx_play("error", -5.0)
        notify("Estás demasiado lejos del mercader", Color("b8ae94"), 2.2)
        return true
    return false


func request_shop_buy(item_id: String) -> bool:
    if not player_can_act() or combat == null or shop_npc_id == "":
        return false
    if not _shop_has(_npc_shop_id(shop_npc_id), item_id):
        return false
    if _shop_too_far():
        return false
    var price: int = combat.price_of(item_id)
    if price <= 0:
        return false
    if not combat.can_afford(price):
        _sfx_play("error", -5.0)
        notify("No tienes Aureus suficientes (precio %d)" % price, Color("ff8a72"), 2.4)
        return false
    if combat.can_receive_amount(item_id, 1) < 1:
        _sfx_play("error", -5.0)
        notify("Mochila llena: no cabe %s" % combat.item_name(item_id), Color("ff8a72"), 2.6)
        return false
    if net_mode == "join":
        rpc_id(1, "c2s_shop_buy", item_id)
        return true
    if not combat.buy_item(item_id, 1):
        _sfx_play("error", -5.0)
        notify("No se pudo comprar %s" % combat.item_name(item_id), Color("ff8a72"), 2.4)
        return false
    cue_play("monedas_pagar")
    notify("Compras %s por %d Aureus (Total: %d)" % [combat.item_name(item_id), price, combat.aureus], Color("ffd27a"), 2.8)
    _refresh_shop()
    return true


func request_shop_sell(item_id: String) -> bool:
    if not player_can_act() or combat == null or shop_npc_id == "":
        return false
    if not Combat.ITEMS.has(item_id):
        return false
    if _shop_too_far():
        return false
    var gain: int = combat.sell_price(item_id)
    if gain <= 0 or not combat.bag_items().has(item_id):
        return false
    if net_mode == "join":
        rpc_id(1, "c2s_shop_sell", item_id)
        return true
    if not combat.sell_item(item_id, 1):
        _sfx_play("error", -5.0)
        notify("No se pudo vender %s" % combat.item_name(item_id), Color("ff8a72"), 2.4)
        return false
    cue_play("monedas_recibir", -2.0)
    notify("Vendes %s por %d Aureus (Total: %d)" % [combat.item_name(item_id), gain, combat.aureus], Color("ffd27a"), 2.8)
    _refresh_shop()
    return true


# ---------- ventanas e input ----------

func toggle_group_window() -> void:
    if group_win == null:
        return
    if group_win.visible:
        close_group_window()
        return
    if not player_can_act():
        return
    close_loot()
    close_talk()
    if win != null and win.visible:
        win.close()
        equip_open = false
    if trade_win != null and trade_win.visible:
        trade_win.close()
    if quest_log_win != null and quest_log_win.visible:
        quest_log_win.close()
    group_win.open()
    cue_play("ventana_abrir")
    refresh(0.0)


func close_group_window() -> void:
    if group_win != null and group_win.visible:
        cue_play("ventana_cerrar")
    if group_win != null and group_win.visible:
        group_win.close()
        refresh(0.0)


# Fase D: diario de misiones. Reúne las misiones de data.json y neighbors.json con el
# estado del jugador local (o de su cuenta en red) para la ventana quest_log_window.gd.
func quest_log_entries() -> Dictionary:
    var out := {"active": [], "ready": [], "done": []}
    if quests == null:
        return out
    var defs: Dictionary = Quests.all_defs()
    for qid in defs.keys():
        var sid := str(qid)
        var def = defs[qid]
        if not (def is Dictionary):
            continue
        var st: String = quests.status(sid)
        if st == "none" or st == "":
            continue
        var need_n: int = maxi(1, int(def.get("need", 1)))
        var kills_n: int = mini(need_n, quests.kills(sid))
        var nid := str(def.get("npc", ""))
        var giver := nid
        var giver_title := ""
        if nid != "":
            var nd: Dictionary = Neighbors.npc(nid)
            if nd.is_empty():
                nd = GameData.npc(nid)
            if not nd.is_empty():
                giver = str(nd.get("name", nid))
                giver_title = str(nd.get("title", ""))
            elif def.has("npc_name"):
                giver = str(def.get("npc_name", nid))
                giver_title = str(def.get("npc_title", ""))
        var hname := ""
        var hid := str(def.get("house", ""))
        if hid != "":
            hname = str(Neighbors.house(hid).get("name", hid))
            if CityE.is_visitable(hid):
                hname = CityE.visitable_name(hid)
        var ready: bool = st == "active" and kills_n >= need_n
        var text_key := "claimed" if st == "done" else ("ready" if ready else "active")
        var entry := {
            "id": sid,
            "title": str(def.get("title", sid)),
            "status": st,
            "kind": str(def.get("kind", "")),
            "kills": kills_n,
            "need": need_n,
            "reward": int(def.get("reward_aureus", 0)),
            "giver": giver,
            "giver_title": giver_title,
            "house": hname,
            "house_id": hid,
            "ready": ready,
            "text": str(def.get(text_key, def.get("offer", ""))),
        }
        if st == "done":
            out["done"].append(entry)
        elif ready:
            out["ready"].append(entry)
        else:
            out["active"].append(entry)
    for key in ["active", "ready", "done"]:
        (out[key] as Array).sort_custom(func(a, b): return str(a.get("title", "")) < str(b.get("title", "")))
    return out


func toggle_quest_log() -> void:
    if quest_log_win == null:
        return
    if quest_log_win.visible:
        close_quest_log()
        return
    if not player_can_act() or pause_open or menu_mode or tutorial_tour >= 0:
        return
    close_loot()
    close_talk()
    if win != null and win.visible:
        win.close()
        equip_open = false
    if group_win != null and group_win.visible:
        group_win.close()
    if trade_win != null and trade_win.visible:
        trade_win.close()
    quest_log_win.open()
    cue_play("ventana_abrir")
    refresh(0.0)


func close_quest_log() -> void:
    if quest_log_win != null and quest_log_win.visible:
        cue_play("ventana_cerrar")
        quest_log_win.close()
        refresh(0.0)


func toggle_minimap() -> void:
    minimap_on = not minimap_on
    refresh(0.0)


func toggle_window(tab_name: String) -> void:
    if win == null or not player_can_act():
        return
    close_loot()
    close_talk()
    if group_win != null and group_win.visible:
        group_win.close()
    if trade_win != null and trade_win.visible:
        trade_win.close()
    if quest_log_win != null and quest_log_win.visible:
        quest_log_win.close()
    if win.visible and win.tab == tab_name:
        cue_play("ventana_cerrar")
        win.close()
    else:
        win.open(tab_name)
        cue_play("ventana_abrir")
    equip_open = win.visible
    if equip_open:
        tutorial_event("equip")
    refresh(0.)

func _unhandled_key_input(event):
    if menu_mode:
        return
    if not event.pressed or event.echo: return
    if pause_open:
        return
    if tutorial_tour >= 0:
        if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_RIGHT]:
            tutorial_tour_next()
        elif event.keycode == KEY_ESCAPE:
            tutorial_tour_skip()
        refresh(0.)
        return
    if chat_win != null and chat_win.is_open():
        return
    if levelup_win != null and levelup_win.visible and event.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
        _close_level_up()
        refresh(0.)
        return
    if quest_log_win != null and quest_log_win.visible:
        if event.keycode == KEY_TAB or event.keycode == KEY_ESCAPE:
            close_quest_log()
        refresh(0.)
        return
    if event.keycode == KEY_TAB:
        toggle_quest_log()
        refresh(0.)
        return
    if event.keycode == KEY_ESCAPE:
        if trade_win != null and trade_win.visible:
            close_trade_window()
            refresh(0.)
            return
        if group_win != null and group_win.visible:
            close_group_window()
            refresh(0.)
            return
        if any_npc_window_open():
            close_talk()
            refresh(0.)
            return
        if loot_win != null and loot_win.visible:
            close_loot()
            refresh(0.)
            return
        if equip_open and win != null:
            cue_play("ventana_cerrar")
            win.close()
            equip_open = false
            refresh(0.)
            return
        if interior_active:
            exit_house()
            refresh(0.)
            return
        if not dedicated:
            open_pause_menu()
            refresh(0.)
            return
    if event.keycode == KEY_Y:
        open_chat()
        return
    if event.keycode == KEY_P:
        toggle_group_window()
        return
    if event.keycode == KEY_I:
        toggle_trade_window()
        return
    if event.keycode == KEY_X:
        if any_npc_window_open():
            close_talk()
        elif loot_win != null and loot_win.visible:
            close_loot()
        else:
            interact_loot()
        refresh(0.)
        return
    if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
        if not any_npc_window_open():
            if interior_active:
                interior_interact()
            elif nearest_npc() != "":
                interact_npc()
            elif nearest_door() != "":
                interact_door()
            else:
                interact_npc()
        refresh(0.)
        return
    if event.keycode == KEY_E:
        toggle_window("equipo")
        return
    if event.keycode == KEY_O and (win == null or not win.visible):
        toggle_window("aspecto")
        return
    if event.keycode == KEY_F3:
        toggle_surface_debug()
        return
    if event.keycode == KEY_H:
        hud.visible = not hud.visible
        refresh(0.)
        return
    if event.keycode == KEY_K:
        toggle_minimap()
        return
    if not player_can_act():
        refresh(0.)
        return
    if equip_open and event.keycode >= KEY_1 and event.keycode <= KEY_8:
        var si: int = event.keycode - KEY_1
        if si < Combat.SLOTS.size():
            var old_eq: String = str(combat.equipped.get(Combat.SLOTS[si], ""))
            combat.cycle_slot(Combat.SLOTS[si])
            if str(combat.equipped.get(Combat.SLOTS[si], "")) != old_eq:
                cue_play("equipar")
            rebuild_look()
            refresh(0.)
        return
    if event.keycode == KEY_J or event.keycode == KEY_SPACE:
        if not interior_active:
            do_attack()
        refresh(0.)
        return
    if not equip_open and event.keycode>=KEY_1 and event.keycode<=KEY_7:
        preset = ["neutral","snow","forest","coast","overcast","lantern","cavern"][event.keycode-KEY_1]
        rig.set_look(preset)
    match event.keycode:
        KEY_F: rig.depth_enabled = not rig.depth_enabled
        KEY_B: overview = not overview
        KEY_R:
            if net_mode == "join":
                rpc_id(1, "c2s_warp", 0)
            else:
                warp(0)
        KEY_N:
            if net_mode == "join":
                rpc_id(1, "c2s_warp", (location + 1) % world.spots.size())
            else:
                warp(location+1)
        KEY_C: cycle_look("clothes", LOOK_CLOTHES)
        KEY_V: cycle_look("hair", LOOK_HAIRS)
        KEY_Q: cycle_look("hair_color", LOOK_HAIR_COLORS)
        KEY_M: cycle_look("mask", LOOK_MASKS)
        KEY_O: cycle_look("outfit", LOOK_OUTFITS)
        KEY_G: cycle_look("mount", LOOK_MOUNTS)
        KEY_T:
            if net_mode == "join":
                rpc_id(1, "c2s_world_ctl", "time")
            else:
                life.cycle_time_speed()
                if net_mode == "host": rpc("s2c_world", life.server_state())
        KEY_L:
            if net_mode == "join":
                rpc_id(1, "c2s_world_ctl", "weather")
            else:
                life.cycle_weather()
                if net_mode == "host": rpc("s2c_world", life.server_state())
    refresh(0.)

func _physics_process(delta):
    if menu_mode:
        _menu_background_tick(delta)
        return
    if net_mode != "join":
        _valdoria_host_tick(delta)
    var d := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
    d += Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
    if not player_can_act() or tutorial_tour >= 0 or pause_open:
        d = Vector2.ZERO
        click_move_active = false
    if chat_win != null and chat_win.is_open():
        d = Vector2.ZERO
        click_move_active = false
    if any_modal_open():
        click_move_active = false
    var interior_dir := Vector2.ZERO
    if interior_active:
        interior_dir = d
        d = Vector2.ZERO
        click_move_active = false
    motion = "idle"
    if d.length_squared()>.001:
        click_move_active = false
        overview = false
        facing = facing_from(d.normalized())
        # El movimiento sigue a la cámara: "arriba" aleja de la cámara y "derecha" es la derecha en pantalla.
        var cam_right := Vector2(cos(yaw),-sin(yaw))
        var cam_back := Vector2(sin(yaw),cos(yaw))
        var world_dir := (cam_right*d.x+cam_back*d.y).normalized()
        var running := Input.is_key_pressed(KEY_SHIFT)
        motion = "run" if running else "walk"
        var walk_speed := 4.5
        var run_speed := 7.4
        if look["mount"] != "ninguna":
            var sp: Array = MOUNT_SPEEDS.get(look["mount"], [6.4, 10.0])
            walk_speed = sp[0]
            run_speed = sp[1]
        var distance: float = delta*(run_speed if running else walk_speed)
        var n := ceili(distance/minf(.055,radius*.5))
        for i in n: walk(world_dir*distance/n)
    elif click_move_active:
        if not _click_move_step(delta):
            click_move_active = false
    if any_npc_window_open() and not interior_active:
        var tp := npc_pos(talk_npc_id)
        if talk_npc_id == "" or Vector2(tp.x - point.x, tp.z - point.z).length() > TALK_REACH + 1.0:
            close_talk()
    swing = maxf(0.0, swing - delta)
    if levelup_t > 0.0:
        levelup_t = maxf(0.0, levelup_t - delta)
        if levelup_t <= 0.0:
            _close_level_up()
    if cam_shake > 0.0:
        cam_shake = maxf(0.0, cam_shake - delta * 0.9)
    if not fx_list.is_empty():
        for fxi in fx_list:
            fxi["t"] = float(fxi["t"]) - delta
        while not fx_list.is_empty() and float(fx_list[0]["t"]) <= 0.0:
            var fx_node: Node = fx_list[0]["node"]
            if is_instance_valid(fx_node):
                fx_node.queue_free()
            fx_list.remove_at(0)
    if attack_t > 0.0:
        attack_t = maxf(0.0, attack_t - delta)
        if attack_t <= 0.0 and swing_on:
            show_swing(false)
    if combat != null:
        combat.tick(delta)
        if life != null and not life.attacks.is_empty():
            if player_can_act() and not combat.is_protected() and not dedicated and not is_safe_zone(point):
                for amount in life.attacks:
                    var hp_before: float = combat.hp
                    if combat.take_damage(float(amount)):
                        start_player_death()
                        break
                    if combat.hp < hp_before:
                        _sfx_play("player_hurt", -2.0)
            life.attacks.clear()
        _update_player_death(delta)
        _flush_notices()
        if bool(loot_batch["active"]):
            loot_batch["t"] = float(loot_batch["t"]) - delta
            if float(loot_batch["t"]) <= 0.0:
                _notify_take_all_client_result()
    if life != null:
        # objetivos de las criaturas (anfitrión, servidor dedicado y un jugador): jugadores vivos y sin protección
        var targets: Array = []
        if net_mode != "join" and combat != null:
            if not dedicated and not is_safe_zone(point):
                targets.append({"pid": 1, "pos": point, "alive": combat.state == Combat.State.ALIVE, "protected": combat.is_protected()})
            if net_mode == "host":
                for pid in peer_vitals:
                    var v: Dictionary = peer_vitals[pid]
                    var st_dict: Dictionary = net_states.get(pid, {})
                    var ppos: Vector3 = st_dict.get("pos", point)
                    if is_safe_zone(ppos):
                        continue
                    targets.append({"pid": int(pid), "pos": ppos, "alive": str(v["state"]) == "ALIVE", "protected": float(v["protect_t"]) > 0.0})
        life.player_targets = targets
    if net_mode == "host":
        _update_peer_vitals(delta)
        trade_check_t += delta
        if trade_check_t >= 0.5:
            trade_check_t = 0.0
            _host_trade_tick()
        auth_check_t += delta
        if auth_check_t >= 0.25:
            auth_check_t = 0.0
            _host_auth_tick()
    if loot_open_id != "" and life != null:
        if life.bag_by_id(loot_open_id).is_empty():
            close_loot()
    net_send += delta
    if net_mode != "" and net_send >= NET_TICK:
        net_send = 0.
        net_tick()
    autosave_t += delta
    if autosave_t >= AUTOSAVE_INTERVAL:
        autosave_t = 0.0
        if saves_enabled():
            save_now()
        if net_mode == "host":
            _host_save_accounts()
    _bell_tick()
    _tutorial_tick(delta)
    _amber_helper_tick(delta)
    if not interior_active:
        var zone: String = _valdoria_walk_in_door()
        if zone == "":
            auto_door_watch = ""
        elif zone != auto_door_watch and (d.length_squared() > 0.001 or click_move_active) and player_can_act() and not pause_open and tutorial_tour < 0 and not dedicated and not (chat_win != null and chat_win.is_open()) and not any_modal_open():
            auto_door_watch = zone
            interact_door(zone)
    if interior_active and interior_view != null:
        var block_move: bool = pause_open or tutorial_tour >= 0 or (chat_win != null and chat_win.is_open()) or any_modal_open() or not player_can_act()
        interior_view.tick(delta, Vector2.ZERO if block_move else interior_dir, Input.is_key_pressed(KEY_SHIFT) and not block_move)
    refresh(delta)

# Fase F: mantiene como maximo 16 luces Omni/Spot visibles en la ciudad (2 fijas del
# jugador/Ambar + 14 mas cercanas), con hasta 6 lamparas del casco preservado.
func _city_e_light_cull() -> void:
    if town == null or town.city_root == null:
        return
    var near_city := point.z <= 45.0 and absf(point.x) < 190.0
    var city_l: Node = town.city_root.get_node_or_null("Luces")
    var city_lights: Array = []
    if city_l != null:
        for ch in city_l.get_children():
            if ch is OmniLight3D:
                city_lights.append(ch)
    var fires: Array = []
    for fd in town.fires:
        var fl = fd.get("light", null)
        if fl is OmniLight3D:
            fires.append(fl)
    if not near_city:
        for l in base_lamps:
            if is_instance_valid(l):
                l.visible = true
        for l2 in city_lights:
            if is_instance_valid(l2):
                l2.visible = true
        for l3 in fires:
            if is_instance_valid(l3):
                l3.visible = true
        return
    if player_light != null and is_instance_valid(player_light):
        player_light.visible = true
    if amber_helper_light != null and is_instance_valid(amber_helper_light):
        amber_helper_light.visible = true
    var focus2 := Vector2(point.x, point.z)
    var base_sorted: Array = []
    for bl in base_lamps:
        if not is_instance_valid(bl):
            continue
        var bp: Vector3 = (bl as Node3D).global_position
        base_sorted.append([Vector2(bp.x - focus2.x, bp.z - focus2.y).length(), bl])
    base_sorted.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
    var candidates: Array = []
    for bi in base_sorted.size():
        var bl2 = base_sorted[bi][1]
        if bi < 6:
            candidates.append([float(base_sorted[bi][0]), bl2])
        else:
            (bl2 as OmniLight3D).visible = false
    for cl in city_lights:
        if not is_instance_valid(cl):
            continue
        var cp: Vector3 = (cl as Node3D).global_position
        candidates.append([Vector2(cp.x - focus2.x, cp.z - focus2.y).length(), cl])
    for fl2 in fires:
        if not is_instance_valid(fl2):
            continue
        var fp: Vector3 = (fl2 as Node3D).global_position
        candidates.append([Vector2(fp.x - focus2.x, fp.z - focus2.y).length() + 25.0, fl2])
    candidates.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
    for ci in candidates.size():
        var lc = candidates[ci][1]
        var want: bool = ci < 14
        if is_instance_valid(lc):
            (lc as OmniLight3D).visible = want


# Transparencia de la ciudad nueva (Fase E): si la camara mira al jugador a traves de un
# volumen de arboles, tejados, muros altos o pisos superiores, se difumina la malla del
# bloque correspondiente (tramado suave) mientras siga tapando.
func _city_e_transparency() -> void:
    for n in _city_vis_prev:
        if is_instance_valid(n):
            n.transparency = 0.0
    _city_vis_prev.clear()
    if town == null or town.city_root == null or cam == null or overview:
        return
    if not CityE.in_city(point.x, point.z) or point.z > 26.0:
        return
    var cfrom: Vector3 = cam.position
    var target: Vector3 = point + Vector3.UP * body_height * 0.65
    if cfrom.distance_to(target) > 46.0:
        return
    var cr: Node3D = town.city_root
    var dirv: Vector3 = target - cfrom
    var seg_len: float = dirv.length()
    if seg_len < 0.01:
        return
    var dirn: Vector3 = dirv / seg_len
    # Recoge el primer bloque no-arbol que tapa (el mas cercano al jugador) y hasta dos
    # zonas de copas de arbol entre la camara y el jugador.
    var block_best := ""
    var block_dist := 999.0
    var block_cat := ""
    var tree_blocks: Array = []
    if _trans_vols.is_empty():
        _trans_vols = CityE.transparency_volumes()
    for v in _trans_vols:
        if not (v is Dictionary):
            continue
        var vx := float(v.get("x", 0.0))
        var vz := float(v.get("z", 0.0))
        if absf(vx - point.x) > 25.0 or absf(vz - point.z) > 25.0:
            continue
        var vy := float(v.get("y", 0.0))
        var hx := float(v.get("hx", 1.0))
        var hy := float(v.get("hy", 0.5))
        var hz := float(v.get("hz", 1.0))
        var cat := str(v.get("cat", ""))
        var block := str(v.get("block", ""))
        if block == "":
            continue
        # Reglas por nivel: muros altos solo si la camara queda por debajo; tejados y
        # pisos superiores solo si la camara esta por encima del jugador.
        if cat == "muros_altos" and cfrom.y >= vy + hy:
            continue
        if (cat == "tejados" or cat == "pisos_superiores") and cfrom.y <= point.y + 1.0:
            continue
        var box := AABB(Vector3(vx - hx, vy - hy, vz - hz), Vector3(hx * 2.0, hy * 2.0, hz * 2.0))
        var hit = box.intersects_segment(cfrom, target)
        if hit == null:
            continue
        var hit_p: Vector3 = hit
        var t_hit: float = clampf((hit_p - cfrom).dot(dirn) / seg_len, 0.0, 1.0)
        var from_target: float = (1.0 - t_hit) * seg_len
        if from_target > 14.0:
            continue
        if cat == "arboles":
            if not tree_blocks.has(block):
                tree_blocks.append(block)
        elif from_target < block_dist:
            block_dist = from_target
            block_best = block
            block_cat = cat
    var faded := {}
    # Copas de arboles: solo MultiMesh Arboles_* (no el tronco).
    var tree_count := 0
    for tb in tree_blocks:
        if tree_count >= 2:
            break
        var bn: Node = cr.get_node_or_null("Terreno/%s" % tb)
        if bn == null:
            bn = cr.get_node_or_null(tb)
        if bn == null:
            continue
        for ch in bn.get_children():
            if ch is MultiMeshInstance3D and str(ch.name).begins_with("Arboles_"):
                var key := str(ch.get_path())
                if not faded.has(key):
                    faded[key] = true
                    (ch as GeometryInstance3D).transparency = 0.35
                    _city_vis_prev.append(ch)
                    tree_count += 1
                    break
    # Un solo bloque (el mas cercano al jugador) con tramado suave.
    if block_best != "":
        var node: Node = cr.get_node_or_null("Terreno/%s/Malla" % block_best)
        if node == null:
            node = cr.get_node_or_null("%s/Malla" % block_best)
        if node is GeometryInstance3D:
            var key2 := str(node.get_path())
            if not faded.has(key2):
                faded[key2] = true
                (node as GeometryInstance3D).transparency = 0.22
                _city_vis_prev.append(node)


var _cam_solids: Array = []
# Distancia (m) al objetivo por debajo de la cual se oculta el personaje local: con la camara
# pegada por el choque en calles estrechas su espalda tapaba toda la pantalla.
const CAM_CLOSE_HIDE := 5.0

# Evita que la camara en tercera persona quede dentro de un edificio en calles estrechas:
# si el tramo del jugador a la camara cruza un solido, la camara se acerca hasta el roce.
# Entrada normalizada (0..1) del rayo o -> o + dv en la caja [mn, mx]; -1 si no toca.
func _cam_aabb_entry(o: Vector3, dv: Vector3, mn: Vector3, mx: Vector3) -> float:
    var tmin := 0.0
    var tmax := 1.0
    if absf(dv.x) < 0.000001:
        if o.x < mn.x or o.x > mx.x:
            return -1.0
    else:
        var ax := (mn.x - o.x) / dv.x
        var bx := (mx.x - o.x) / dv.x
        if ax > bx:
            var tx := ax
            ax = bx
            bx = tx
        tmin = maxf(tmin, ax)
        tmax = minf(tmax, bx)
        if tmin > tmax:
            return -1.0
    if absf(dv.y) < 0.000001:
        if o.y < mn.y or o.y > mx.y:
            return -1.0
    else:
        var ay := (mn.y - o.y) / dv.y
        var by := (mx.y - o.y) / dv.y
        if ay > by:
            var ty := ay
            ay = by
            by = ty
        tmin = maxf(tmin, ay)
        tmax = minf(tmax, by)
        if tmin > tmax:
            return -1.0
    if absf(dv.z) < 0.000001:
        if o.z < mn.z or o.z > mx.z:
            return -1.0
    else:
        var az := (mn.z - o.z) / dv.z
        var bz := (mx.z - o.z) / dv.z
        if az > bz:
            var tz := az
            az = bz
            bz = tz
        tmin = maxf(tmin, az)
        tmax = minf(tmax, bz)
        if tmin > tmax:
            return -1.0
    return tmin


func _camera_pull_in(target: Vector3, desired: Vector3) -> Vector3:
    var dirv := desired - target
    var seg_len := dirv.length()
    if seg_len < 0.05:
        return desired
    var dirn := dirv / seg_len
    var margin := 0.35
    var max_h := seg_len + 2.0
    var best := 1.0
    for sd in _cam_solids:
        var sx0 := float(sd.x) - margin
        var sx1 := float(sd.X) + margin
        var sz0 := float(sd.z) - margin
        var sz1 := float(sd.Z) + margin
        if sx1 < target.x - max_h or sx0 > target.x + max_h or sz1 < target.z - max_h or sz0 > target.z + max_h:
            continue
        var sy0 := float(sd.get("y", 0.0)) - margin
        var sy1 := float(sd.get("top", sd.get("y", 0.0))) + margin
        if target.x > float(sd.x) and target.x < float(sd.X) and target.y > float(sd.get("y", 0.0)) and target.y < float(sd.get("top", sd.get("y", 0.0))) and target.z > float(sd.z) and target.z < float(sd.Z):
            continue
        var t_entry := _cam_aabb_entry(target, dirv, Vector3(sx0, sy0, sz0), Vector3(sx1, sy1, sz1))
        if t_entry > 0.0 and t_entry < best:
            best = t_entry
    if best >= 1.0:
        return desired
    var use_t := best - margin / seg_len
    if use_t * seg_len < 0.55:
        use_t = minf(best - 0.05 / seg_len, 0.55 / seg_len)
        if use_t < 0.02:
            use_t = 0.02
    use_t = clampf(use_t, 0.0, 1.0)
    return target + dirn * (seg_len * use_t)


func refresh(delta: float):
    if menu_mode:
        return
    actor.position = point
    _update_player_light()
    var alive_state: bool = combat == null or combat.state == Combat.State.ALIVE
    if look_root != null:
        var st: int = combat.state if combat != null else Combat.State.ALIVE
        look_root.visible = st != Combat.State.RESPAWNING
        look_root.scale = Vector3(1.08, 0.94, 1.08) if (swing > 0.0 and alive_state) else Vector3.ONE
        var lunge := Vector3.ZERO
        if attack_t > 0.0 and alive_state:
            var prog := 1.0 - attack_t / ATK_ANIM_TIME
            var fd := Vector2(sin(attack_dir * PI / 4.0), cos(attack_dir * PI / 4.0))
            var cam_right2 := Vector2(cos(yaw), -sin(yaw))
            var cam_back2 := Vector2(sin(yaw), cos(yaw))
            var wf2 := cam_right2 * fd.x + cam_back2 * fd.y
            lunge = Vector3(wf2.x, 0.0, wf2.y) * (0.26 * sin(prog * PI))
        look_root.position = lunge
        if combat != null and (st == Combat.State.DYING or st == Combat.State.DEAD):
            apply_look_anim(look_root, "death", facing)
        else:
            apply_look_anim(look_root, motion, facing)
    _footsteps_observe_local(delta)
    # fundido de reaparición
    if fade_rect != null and combat != null:
        var fa := 0.0
        var trans_t := maxf(respawn_transition, 0.01)
        match combat.state:
            Combat.State.DEAD:
                # Entrada suave del atenuado durante el tiempo en el suelo.
                var dead_total := maxf(float(timings.get("player_dead_time", 2.5)), 0.01)
                var dead_elapsed := clampf(dead_total - combat.state_t, 0.0, dead_total)
                fa = lerpf(0.0, 0.16, clampf(dead_elapsed / 0.25, 0.0, 1.0))
            Combat.State.RESPAWNING:
                var pr := 1.0 - clampf(combat.state_t / trans_t, 0.0, 1.0)
                if pr < 0.5:
                    fa = lerpf(0.16, 1.0, pr / 0.5)
                else:
                    fa = lerpf(1.0, 0.0, (pr - 0.5) / 0.5)
        fade_rect.color = Color(0.02, 0.03, 0.05, clampf(fa, 0.0, 1.0))
    for pid in remote_actors:
        var r: Dictionary = remote_actors[pid]
        var root: Node3D = r["sprite"]
        var w := 1.0 - exp(-12.0*delta) if delta>0. else 1.0
        root.position = root.position.lerp(r["pos"], w)
        # Durante RESPAWNING el jugador remoto se oculta (su fundido es local).
        root.visible = str(r.get("state", "ALIVE")) != "RESPAWNING"
        apply_look_anim(root, r["anim"], r["dir"])
        _footsteps_observe_remote(r, delta)
    var aspect := get_viewport().get_visible_rect().size.aspect()
    var dist := extent*3.05/minf(aspect,1.) if overview else 26.5*body_height/1.8
    var pitch := deg_to_rad(46. if overview else 29.)
    var target := center if overview else point+Vector3.UP*body_height*.77
    var cam_off := Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*dist
    if overview:
        cam.position = target + cam_off
    else:
        if _cam_solids.is_empty():
            for sd_cam in world.solids:
                if not bool(sd_cam.get("disabled", false)):
                    _cam_solids.append(sd_cam)
        cam.position = _camera_pull_in(target, target + cam_off)
    cam.look_at(target)
    if not overview and look_root != null and cam.position.distance_to(target) < CAM_CLOSE_HIDE:
        look_root.visible = false
    if audio_listener != null:
        audio_listener.global_position = point + Vector3(0.0, 1.5, 0.0)
        audio_listener.rotation.y = yaw
    if cam_shake > 0.0:
        var stt := Time.get_ticks_msec() * 0.06
        cam.position += Vector3(sin(stt * 1.7), sin(stt * 2.3), cos(stt * 1.3)) * cam_shake * 0.09
    if life: life.focus_point = point
    rig.focus([point],body_height,overview,delta)
    # Temporary occlusion treatment is confined to this whitebox.
    for part in hidden_parts: part.transparency = 0.
    hidden_parts.clear()
    if not overview:
        var ray := point+Vector3.UP*body_height*.7
        if _geo_mesh_cache.is_empty() and geometry != null:
            _geo_mesh_cache = geometry.find_children("*","MeshInstance3D",true,false)
        for m in _geo_mesh_cache:
            if not is_instance_valid(m):
                continue
            var bounds: AABB = m.global_transform*m.get_aabb()
            if bounds.end.y>point.y+.1 and bounds.intersects_segment(ray,cam.position)!=null:
                m.transparency = .86
                hidden_parts.append(m)
    _city_e_transparency()
    _city_light_acc += delta
    if _city_light_acc >= 0.2 or delta <= 0.0:
        _city_light_acc = 0.0
        _city_e_light_cull()
    if hud != null and combat != null:
        hud.combat = combat
        hud.title = LOOK_OUTFIT_NAMES[look["outfit"]]
        hud.env_title = "%s  ·  %s" % [world.name, preset]
        if interior_active:
            hud.env_title = Texts.t("valdoria.interior.title", {"house": _interior_house_name()})
        hud.env_lines = [life.status_text(), "Red: %s" % net_status]
        var in_new_city: bool = CityE.in_city(point.x, point.z) and point.z <= 26.0
        var new_zone: Dictionary = CityE.zone_at(point.x, point.z) if in_new_city else {}
        city_zone_id = str(new_zone.get("barrio", ""))
        city_zone_name = str(new_zone.get("name", ""))
        if city_zone_name == "":
            city_zone_id = CityE.district_at(point.x, point.z)
            city_zone_name = CityE.district_name(city_zone_id)
        if not new_zone.is_empty():
            hud.env_lines.append("Barrio: %s · %s" % [city_zone_name, "día" if bool(life.day_phase().get("is_day", true)) else "noche"])
        if surface_debug_on and footsteps != null:
            var ds: String = footsteps.surface_at_weather(point.x, point.z, _weather_wet())
            var dz: String = footsteps.zone_at(point.x, point.z)
            var csf: Dictionary = CityE.surface_at(point.x, point.z)
            if not csf.is_empty():
                ds = str(csf.get("surface", ds))
                dz = str(csf.get("zone", dz))
            hud.env_lines.append("Superficie: %s · %s" % [footsteps.surface_name(ds), dz if dz != "" else "por defecto"])
        if net_mode == "join" and net_user != "":
            hud.env_lines.append("Cuenta: %s" % (account_name if account_state == "ok" else "conectando..."))
        if net_warning != "":
            hud.env_lines.append("AVISO: %s" % net_warning)
        var group_now := my_group_members()
        if group_now.size() >= 2:
            hud.env_lines.append("Grupo: %d jugadores" % group_now.size())
        if is_safe_zone(point):
            hud.env_lines.append("Zona segura: Valdoria")
        if interior_active:
            hud.env_lines.append(interior_status_text())
        var map_bounds := Neighbors.minimap_bounds_rect().grow(8.0)
        hud.minimap_icons = Neighbors.minimap_icons(valdoria_state) if not valdoria_state.is_empty() else []
        hud.minimap_player = Vector2(point.x, point.z)
        hud.minimap_dir = Vector2(sin(float(facing) * PI / 4.0), cos(float(facing) * PI / 4.0))
        if in_new_city:
            hud.minimap_new = true
            if _city_minimap_bounds.size.x <= 0.0:
                var mb: Rect2 = CityE.bounds()
                _city_minimap_bounds = Rect2(mb.position, Vector2(mb.size.x, 26.0 - mb.position.y))
                _city_minimap_data = CityE.minimap_data()
            hud.minimap_bounds_override = _city_minimap_bounds
            hud.minimap_city = _city_minimap_data
            hud.minimap_district_name = city_zone_name
            hud.minimap_player = Vector2(point.x, point.z)
            hud.minimap_visible = minimap_on and tutorial_tour < 0 and not pause_open and not any_modal_open() and not interior_active
        else:
            hud.minimap_new = false
            hud.minimap_bounds_override = Rect2()
            hud.minimap_city = {}
            hud.minimap_district_name = ""
            hud.minimap_visible = minimap_on and not valdoria_state.is_empty() and map_bounds.has_point(Vector2(point.x, point.z)) and tutorial_tour < 0 and not pause_open and not any_modal_open() and not interior_active
        var hc_label: String = LOOK_HAIR_COLOR_NAMES[look["hair_color"]]
        if look.has("hair_color_id"):
            var hc_key := "clooks.hair_color.%d" % int(look["hair_color_id"])
            var hc_txt := Texts.t(hc_key)
            if hc_txt != "" and hc_txt != hc_key:
                hc_label = hc_txt
        hud.look_lines = [
            "Aspecto: %s  ·  Ropa: %s" % [LOOK_OUTFIT_NAMES[look["outfit"]], LOOK_CLOTHES_NAMES[look["clothes"]]],
            "Peinado: %s (%s)  ·  Máscara: %s" % [LOOK_HAIR_NAMES[look["hair"]], hc_label, LOOK_MASK_NAMES[look["mask"]]],
            "Montura: %s  ·  Aureus: %d" % [LOOK_MOUNT_NAMES[look["mount"]], combat.aureus],
        ]
        var save_label := save_profile_name if saves_enabled() else "no"
        hud.debug_line = "Altura %.1f m  ·  Enfoque %s  ·  Guardado: %s" % [point.y, "activado" if rig.lens.dof_blur_far_enabled else "apagado", save_label]
        if interior_active:
            if interior_house == "palacio":
                hud.controls = [Texts.t("valdoria.palace.controls")]
            else:
                hud.controls = [Texts.t("valdoria.interior.controls")]
        else:
            hud.controls = [
                "WASD/flechas o clic en el suelo: mover   ·   Shift: correr   ·   Botón derecho: girar cámara   ·   T: tiempo   ·   L: clima   ·   H: ocultar",
                "Espacio/J: atacar   ·   X: abrir botín   ·   E: equipo   ·   O: aspecto   ·   Y: chat   ·   P: grupo   ·   I: comercio   ·   K: mapa   ·   Tab: diario   ·   Esc: cerrar",
                "C/V/Q/M/G: aspecto rápido   ·   1-7: ambiente   ·   Enter: hablar o entrar en una casa   ·   Clic en cadáver, bolsa, NPC o puerta: interactuar",
            ]
        hud.near_hint = ""
        if player_can_act() and not any_modal_open():
            if interior_active:
                hud.near_hint = interior_near_hint()
            else:
                var hint_npc := nearest_npc()
                if hint_npc != "":
                    var hint_title := str(npc_def_for(hint_npc).get("title", ""))
                    if hint_title != "":
                        hud.near_hint = "Enter o clic: hablar con %s, %s" % [_npc_display_name(hint_npc), hint_title]
                    else:
                        hud.near_hint = "Enter o clic: hablar con %s" % _npc_display_name(hint_npc)
                else:
                    var hint_door := nearest_door()
                    if hint_door != "":
                        if hint_door == "palacio":
                            hud.near_hint = Texts.t("valdoria.palace.door_hint")
                        else:
                            var hint_name := str(Neighbors.house(hint_door).get("name", hint_door))
                            if CityE.is_visitable(hint_door) and not town.valdoria_houses.has(hint_door):
                                hint_name = CityE.visitable_name(hint_door)
                                hud.near_hint = Texts.t("valdoria.door_hint", {"house": hint_name})
                            else:
                                hud.near_hint = Texts.t("valdoria.door_hint", {"house": hint_name})
        var tutorial_card_on := tutorial_active() and tutorial_tour < 0
        hud.tutorial_step = tutorial_step if tutorial_card_on else -1
        hud.tutorial_count = TUTORIAL_STEP_COUNT
        hud.tutorial_flash = tutorial_flash_t
        hud.tutorial_skip_hover = tutorial_card_on and not any_modal_open() and hud.visible and hud.tutorial_skip_rect().has_point(hud.get_local_mouse_position())
        hud.tutorial_tour = tutorial_tour
        hud.tutorial_tour_count = TUTORIAL_TOUR_COUNT
        hud.tutorial_tour_t = tutorial_tour_t
        hud.tutorial_tour_hover = ""
        if tutorial_tour >= 0:
            var mpos: Vector2 = hud.get_local_mouse_position()
            if hud.tutorial_tour_next_rect().has_point(mpos):
                hud.tutorial_tour_hover = "next"
            elif hud.tutorial_tour_skip_rect().has_point(mpos):
                hud.tutorial_tour_hover = "skip"
        hud.tutorial_pointer = _tutorial_pointer_data()
        var amber_on := amber_helper_card_on() and not interior_active
        hud.amber_card_visible = amber_on
        hud.amber_tip = ""
        if amber_on:
            var amber_info := amber_tip_info()
            if not amber_info.is_empty():
                hud.amber_tip = Texts.t(str(amber_info.get("key", "")))
        hud.amber_pointer = amber_pointer_data() if amber_on and not any_modal_open() else {}
        if npc_win != null:
            var hl := ""
            if tutorial_active() and tutorial_tour < 0 and tutorial_step_id() == "quest" and npc_win.visible and npc_win.is_open():
                for opt in npc_win.options:
                    if opt is Dictionary and str(opt.get("id", "")) in ["quest_offer", "quest_accept"]:
                        hl = str(opt.get("id", ""))
                        break
            npc_win.tutorial_highlight = hl
        _hud_redraw_acc += delta
        if _hud_redraw_acc >= 0.033 or delta <= 0.0:
            _hud_redraw_acc = 0.0
            hud.queue_redraw()

# ---------- Fase E: tutorial guiado de personajes nuevos ----------

func tutorial_active() -> bool:
    return tutorial_state == "in_progress" and tutorial_step >= 0 and tutorial_step < TUTORIAL_STEP_COUNT


func tutorial_step_id() -> String:
    if not tutorial_active():
        return ""
    return str(TUTORIAL_STEPS[tutorial_step])


func tutorial_reset() -> void:
    tutorial_state = "none"
    tutorial_step = 0
    tutorial_flags.clear()
    tutorial_cam_px = 0.0
    tutorial_flash_t = 0.0
    tutorial_tour = -1
    tutorial_tour_t = 0.0
    _hide_tutorial_fx()
    if npc_win != null:
        npc_win.tutorial_highlight = ""


func tutorial_begin(state: String, step: int) -> void:
    tutorial_flags.clear()
    tutorial_cam_px = 0.0
    tutorial_flash_t = 0.0
    tutorial_tour = -1
    tutorial_tour_t = 0.0
    tutorial_step = clampi(step, 0, TUTORIAL_STEP_COUNT)
    if state == "done":
        tutorial_state = "done"
    elif state == "in_progress" or state == "not_started":
        tutorial_state = "in_progress"
    else:
        tutorial_state = "none"
    if tutorial_state == "in_progress" and tutorial_step >= TUTORIAL_STEP_COUNT:
        tutorial_state = "done"
    tutorial_move_origin = point
    if tutorial_state != "in_progress":
        _hide_tutorial_fx()


# Fase E: tour inicial con demostraciones animadas de las mecánicas.
func tutorial_tour_open() -> void:
    if not tutorial_active():
        return
    tutorial_tour = 0
    tutorial_tour_t = 0.0
    refresh(0.0)


func tutorial_tour_next() -> void:
    if tutorial_tour < 0:
        return
    if tutorial_tour >= TUTORIAL_TOUR_COUNT - 1:
        _tutorial_tour_close(true)
        return
    tutorial_tour += 1
    tutorial_tour_t = 0.0
    _sfx_play("click", -5.0)
    refresh(0.0)


func tutorial_tour_skip() -> void:
    if tutorial_tour < 0:
        return
    _tutorial_tour_close(false)


func _tutorial_tour_close(completed: bool) -> void:
    tutorial_tour = -1
    tutorial_tour_t = 0.0
    tutorial_flash_t = 0.9
    _sfx_play("confirm" if completed else "back", -5.0)
    notify("Tutorial: ¡a jugar!" if completed else "Tour omitido. La guía te espera en la tarjeta.", Color("ffd27a") if completed else Color("b8ae94"), 2.6)
    refresh(0.0)


# Los pasos se marcan al hacer la acción; si el jugador se adelanta a la guía,
# el paso queda apuntado y se completa en cuanto le toca.
func tutorial_event(kind: String) -> bool:
    if not tutorial_active() or not TUTORIAL_STEPS.has(kind):
        return false
    tutorial_flags[kind] = true
    return _tutorial_advance()


func _tutorial_advance() -> bool:
    if not tutorial_active():
        return false
    var start_step := tutorial_step
    var guard := 0
    while tutorial_active() and tutorial_flags.has(str(TUTORIAL_STEPS[tutorial_step])) and guard <= TUTORIAL_STEP_COUNT:
        tutorial_step += 1
        guard += 1
    if tutorial_step >= TUTORIAL_STEP_COUNT:
        _tutorial_finish(false)
        return true
    if tutorial_step == start_step:
        return false
    tutorial_flash_t = 0.9
    var burst_pos := point
    if start_step >= 0 and start_step < TUTORIAL_STEPS.size() and str(TUTORIAL_STEPS[start_step]) in ["talk_torvald", "quest"]:
        if town != null and town.npcs_named.has("torvald"):
            burst_pos = npc_pos("torvald")
    _tutorial_burst(burst_pos)
    _tutorial_save()
    _sfx_play("confirm", -6.0, 0.04, 0.02)
    notify("Tutorial: paso %d de %d completado" % [start_step + 1, TUTORIAL_STEP_COUNT], Color("ffd27a"), 1.8)
    return true


func _tutorial_save() -> void:
    if character_id <= 0 or net_mode != "join":
        return
    if _ui_char_online():
        rpc_id(1, "c2s_char_tutorial", character_id, tutorial_state, tutorial_step)


func skip_tutorial() -> void:
    if not tutorial_active():
        return
    _tutorial_finish(true)


func _tutorial_finish(skipped: bool) -> void:
    if tutorial_state != "in_progress":
        return
    tutorial_state = "done"
    tutorial_flags.clear()
    tutorial_tour = -1
    tutorial_tour_t = 0.0
    if skipped:
        _hide_tutorial_fx()
        notify("Tutorial omitido.", Color("b8ae94"), 2.6)
        _sfx_play("back", -5.0)
    else:
        tutorial_step = TUTORIAL_STEP_COUNT
        tutorial_flash_t = 1.2
        _tutorial_burst(point)
        notify("¡Tutorial completado! Explora Valdoria y sigue tu misión.", Color("ffd27a"), 3.2)
        _sfx_play("confirm", -4.0)
    _tutorial_save()


func _tutorial_tick(delta: float) -> void:
    tutorial_flash_t = maxf(0.0, tutorial_flash_t - delta)
    tutorial_fx_t += delta
    if tutorial_active() or tutorial_burst_t > 0.0:
        _ensure_tutorial_fx()
    if tutorial_tour >= 0:
        tutorial_tour_t += delta
        _update_tutorial_fx(delta)
        return
    if tutorial_active():
        match tutorial_step_id():
            "move":
                if player_can_act() and not any_modal_open():
                    var moved := Vector2(point.x - tutorial_move_origin.x, point.z - tutorial_move_origin.z).length()
                    if moved >= TUTORIAL_MOVE_DIST:
                        tutorial_event("move")
            "equip":
                if equip_open or (win != null and win.visible):
                    tutorial_event("equip")
            "talk_torvald", "quest":
                if quests != null and quests.status("caza_grendar") != "none":
                    tutorial_event("talk_torvald")
                    tutorial_event("quest")
    _update_tutorial_fx(delta)


# Señalamiento en pantalla hacia Torvald cuando toca hablarle o volver con él.
func _tutorial_pointer_data() -> Dictionary:
    if not tutorial_active() or tutorial_tour >= 0:
        return {}
    var sid := tutorial_step_id()
    if sid != "talk_torvald" and sid != "quest":
        return {}
    if sid == "quest" and npc_win != null and npc_win.visible and npc_win.is_open():
        return {}
    if town == null or not town.npcs_named.has("torvald") or cam == null:
        return {}
    var tp := npc_pos("torvald")
    var wp := tp + Vector3(0, 2.05, 0)
    var sp := cam.unproject_position(wp)
    var dist := Vector2(tp.x - point.x, tp.z - point.z).length()
    return {"kind": "talk", "pos": sp, "behind": cam.is_position_behind(wp), "dist": dist}


# Efectos 3D del tutorial: anillo bajo el jugador, baliza dorada sobre Torvald
# y estallido de chispas al completar un paso.
func _tutorial_fx_mat(col: Color, alpha: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.albedo_color = Color(col.r, col.g, col.b, alpha)
    m.emission_enabled = true
    m.emission = col
    m.emission_energy_multiplier = 2.2
    return m


func _make_fx_ring(inner_r: float, outer_r: float, mat: StandardMaterial3D) -> MeshInstance3D:
    var tm := TorusMesh.new()
    tm.inner_radius = inner_r
    tm.outer_radius = outer_r
    tm.rings = 36
    tm.ring_segments = 10
    var mi := MeshInstance3D.new()
    mi.mesh = tm
    mi.material_override = mat
    mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return mi


func _make_diamond_texture(tex_size: int, col: Color) -> ImageTexture:
    var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)
    var c := float(tex_size - 1) * 0.5
    for y in tex_size:
        for x in tex_size:
            var d := absf(float(x) - c) + absf(float(y) - c)
            var glow := clampf(1.0 - d / (c * 0.92), 0.0, 1.0)
            var core := clampf(1.0 - d / (c * 0.50), 0.0, 1.0)
            var rgb := col.lerp(Color(1, 1, 1), core * 0.65)
            img.set_pixel(x, y, Color(rgb.r, rgb.g, rgb.b, clampf(maxf(glow * 0.55, core), 0.0, 1.0)))
    return ImageTexture.create_from_image(img)


func _make_fx_particles(one_shot: bool) -> CPUParticles3D:
    var p := CPUParticles3D.new()
    p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    p.one_shot = one_shot
    p.emitting = false
    p.amount = 30
    p.lifetime = 0.7
    p.explosiveness = 0.95 if one_shot else 0.25
    p.randomness = 0.4
    p.direction = Vector3.UP
    p.spread = 180.0
    p.gravity = Vector3(0, -3.0, 0)
    p.initial_velocity_min = 2.0
    p.initial_velocity_max = 4.2
    p.scale_amount_min = 0.7
    p.scale_amount_max = 1.4
    p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
    p.emission_sphere_radius = 0.35
    var mesh := SphereMesh.new()
    mesh.radius = 0.055
    mesh.height = 0.11
    mesh.radial_segments = 6
    mesh.rings = 3
    mesh.material = _tutorial_fx_mat(Color("ffe08a"), 0.95)
    p.mesh = mesh
    return p


func _ensure_tutorial_fx() -> void:
    if tutorial_fx_root != null:
        return
    tutorial_fx_root = Node3D.new()
    tutorial_fx_root.name = "TutorialFx"
    tutorial_fx_root.visible = false
    add_child(tutorial_fx_root)
    tutorial_player_ring_mat = _tutorial_fx_mat(Color("ffd27a"), 0.7)
    tutorial_player_ring = _make_fx_ring(0.52, 0.62, tutorial_player_ring_mat)
    tutorial_player_ring.name = "PlayerRing"
    tutorial_player_ring.visible = false
    tutorial_fx_root.add_child(tutorial_player_ring)
    tutorial_target_root = Node3D.new()
    tutorial_target_root.name = "TargetBeacon"
    tutorial_target_root.visible = false
    tutorial_fx_root.add_child(tutorial_target_root)
    tutorial_target_ring_mat = _tutorial_fx_mat(Color("ffd27a"), 0.75)
    tutorial_target_rings.clear()
    for i in 2:
        var rg := _make_fx_ring(0.60 + 0.24 * float(i), 0.68 + 0.24 * float(i), tutorial_target_ring_mat)
        rg.position = Vector3(0, 0.02, 0)
        tutorial_target_root.add_child(rg)
        tutorial_target_rings.append(rg)
    tutorial_target_beam_mat = _tutorial_fx_mat(Color("ffe4a8"), 0.22)
    tutorial_target_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    tutorial_target_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
    var cyl := CylinderMesh.new()
    cyl.top_radius = 0.12
    cyl.bottom_radius = 0.48
    cyl.height = 4.6
    cyl.radial_segments = 14
    cyl.rings = 2
    tutorial_target_beam = MeshInstance3D.new()
    tutorial_target_beam.mesh = cyl
    tutorial_target_beam.material_override = tutorial_target_beam_mat
    tutorial_target_beam.position = Vector3(0, 2.3, 0)
    tutorial_target_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    tutorial_target_root.add_child(tutorial_target_beam)
    tutorial_target_marker = Sprite3D.new()
    tutorial_target_marker.texture = _make_diamond_texture(64, Color("ffb938"))
    tutorial_target_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    tutorial_target_marker.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    tutorial_target_marker.pixel_size = 0.017
    tutorial_target_marker.shaded = false
    tutorial_target_marker.no_depth_test = true
    tutorial_target_marker.render_priority = 10
    tutorial_target_marker.position = Vector3(0, 2.75, 0)
    tutorial_target_root.add_child(tutorial_target_marker)
    tutorial_target_particles = _make_fx_particles(false)
    tutorial_target_particles.amount = 16
    tutorial_target_particles.lifetime = 1.8
    tutorial_target_particles.explosiveness = 0.2
    tutorial_target_particles.gravity = Vector3(0, 0.35, 0)
    tutorial_target_particles.initial_velocity_min = 0.35
    tutorial_target_particles.initial_velocity_max = 0.85
    tutorial_target_particles.spread = 22.0
    tutorial_target_particles.emission_sphere_radius = 0.9
    tutorial_target_particles.position = Vector3(0, 0.2, 0)
    tutorial_target_root.add_child(tutorial_target_particles)
    tutorial_burst_mat = _tutorial_fx_mat(Color("fff0c0"), 0.9)
    tutorial_burst_ring = _make_fx_ring(0.52, 0.60, tutorial_burst_mat)
    tutorial_burst_ring.visible = false
    tutorial_fx_root.add_child(tutorial_burst_ring)
    tutorial_burst_particles = _make_fx_particles(true)
    tutorial_fx_root.add_child(tutorial_burst_particles)


func _tutorial_burst(pos: Vector3) -> void:
    _ensure_tutorial_fx()
    tutorial_burst_pos = pos
    tutorial_burst_t = 0.65
    if tutorial_burst_ring != null:
        tutorial_burst_ring.visible = true
        tutorial_burst_ring.position = pos + Vector3(0, 0.10, 0)
        tutorial_burst_ring.scale = Vector3.ONE * 0.55
    if tutorial_burst_particles != null:
        tutorial_burst_particles.position = pos + Vector3(0, 0.9, 0)
        tutorial_burst_particles.restart()
        tutorial_burst_particles.emitting = true
    if tutorial_fx_root != null:
        tutorial_fx_root.visible = true


func _hide_tutorial_fx(stop_burst: bool = true) -> void:
    if tutorial_player_ring != null:
        tutorial_player_ring.visible = false
    if tutorial_target_root != null:
        tutorial_target_root.visible = false
    if tutorial_target_particles != null:
        tutorial_target_particles.emitting = false
    if stop_burst:
        tutorial_burst_t = 0.0
        if tutorial_burst_ring != null:
            tutorial_burst_ring.visible = false
        if tutorial_burst_particles != null:
            tutorial_burst_particles.emitting = false
        if tutorial_fx_root != null:
            tutorial_fx_root.visible = false


func _update_tutorial_fx(delta: float) -> void:
    if tutorial_fx_root == null:
        return
    if tutorial_burst_t > 0.0:
        tutorial_burst_t = maxf(0.0, tutorial_burst_t - delta)
        var prog := clampf(1.0 - tutorial_burst_t / 0.65, 0.0, 1.0)
        if tutorial_burst_ring != null:
            tutorial_burst_ring.visible = tutorial_burst_t > 0.0
            tutorial_burst_ring.position = tutorial_burst_pos + Vector3(0, 0.10, 0)
            tutorial_burst_ring.scale = Vector3.ONE * (0.55 + 4.2 * prog)
            if tutorial_burst_mat != null:
                tutorial_burst_mat.albedo_color = Color(1.0, 0.86, 0.50, (1.0 - prog))
        if tutorial_burst_t <= 0.0 and tutorial_burst_ring != null:
            tutorial_burst_ring.visible = false
    var active_vis := tutorial_active() and tutorial_tour < 0
    var sid := tutorial_step_id() if active_vis else ""
    tutorial_fx_root.visible = active_vis or tutorial_burst_t > 0.0
    var now := tutorial_fx_t
    if tutorial_player_ring != null:
        var show_ring := active_vis and sid in ["move", "camera", "equip", "attack"] and not any_modal_open()
        tutorial_player_ring.visible = show_ring
        if show_ring:
            tutorial_player_ring.position = point + Vector3(0, 0.07, 0)
            var ps := 1.0 + 0.10 * sin(now * 3.0)
            tutorial_player_ring.scale = Vector3(ps, 1.0, ps)
            if tutorial_player_ring_mat != null:
                tutorial_player_ring_mat.albedo_color = Color(1.0, 0.82, 0.48, 0.55 + 0.25 * sin(now * 3.0))
    if tutorial_target_root != null:
        var show_beacon: bool = active_vis and sid in ["move", "talk_torvald", "quest"] and not (npc_win != null and npc_win.visible)
        tutorial_target_root.visible = show_beacon
        if tutorial_target_particles != null:
            tutorial_target_particles.emitting = show_beacon
        if show_beacon and town != null and town.npcs_named.has("torvald"):
            tutorial_target_root.position = npc_pos("torvald") + Vector3(0, 0.06, 0)
            for i in tutorial_target_rings.size():
                var rg2: MeshInstance3D = tutorial_target_rings[i]
                var ph := now * 2.2 + float(i) * 1.7
                var sc := 1.05 + float(i) * 0.28 + 0.16 * sin(ph)
                rg2.scale = Vector3(sc, 1.0, sc)
            if tutorial_target_ring_mat != null:
                tutorial_target_ring_mat.albedo_color = Color(1.0, 0.82, 0.48, 0.68 + 0.25 * sin(now * 2.6))
            if tutorial_target_beam_mat != null:
                tutorial_target_beam_mat.albedo_color = Color(1.0, 0.90, 0.66, 0.24 + 0.12 * sin(now * 3.0))
                tutorial_target_beam_mat.emission_energy_multiplier = 2.3 + 0.8 * sin(now * 3.0)
            if tutorial_target_marker != null:
                tutorial_target_marker.position = Vector3(0, 2.72 + 0.16 * sin(now * 2.4), 0)
                tutorial_target_marker.rotation.z = 0.12 * sin(now * 2.0)
                tutorial_target_marker.modulate = Color(1, 1, 1, 0.85 + 0.15 * sin(now * 4.0))


# ---------- Ámbar: compañero guía local ----------
# Solo existe en este proceso y sigue al jugador local. No se envía por red ni se
# dibuja sobre jugadores remotos: cada jugador ve únicamente su propio zorro.

func amber_helper_active() -> bool:
    return not menu_mode and not dedicated and combat != null and life != null


func amber_helper_card_on() -> bool:
    return amber_helper_active() and not tutorial_active() and tutorial_tour < 0 and not pause_open


func _ensure_amber_helper() -> void:
    if amber_helper != null:
        return
    amber_helper = Node3D.new()
    amber_helper.name = "AmbarCompanero"
    amber_helper.visible = false
    add_child(amber_helper)
    var sprite := AnimatedSprite3D.new()
    if life != null:
        sprite.sprite_frames = life.build_creature_frames("res://assets/ambar_sheet.png")
    sprite.pixel_size = 0.044
    sprite.offset = Vector2(0, 15)
    sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
    sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
    sprite.shaded = true
    sprite.play("idle_0")
    amber_helper_sprite = sprite
    amber_helper_anim = "idle_0"
    amber_helper.add_child(sprite)
    amber_helper_light = OmniLight3D.new()
    amber_helper_light.position = Vector3(0.0, 1.15, 0.0)
    amber_helper_light.light_color = LIGHT_AREA_COLOR
    amber_helper_light.light_energy = AMBER_LIGHT_ENERGY
    amber_helper_light.omni_range = AMBER_LIGHT_RANGE
    amber_helper_light.omni_attenuation = 1.1
    amber_helper_light.light_specular = 0.15
    amber_helper_light.shadow_enabled = false
    amber_helper.add_child(amber_helper_light)
    var helper_aura := _make_ground_aura(AMBER_AURA_SIZE, LIGHT_AREA_SHADOW * 0.85, Color(1.0, 0.86, 0.68))
    amber_helper_aura = helper_aura["node"]
    amber_helper_aura_mat = helper_aura["mat"]
    amber_helper_aura.name = "AuraAmbar"
    amber_helper_aura.position = Vector3(0.0, -0.02, 0.0)
    amber_helper.add_child(amber_helper_aura)
    amber_helper_heart = Sprite3D.new()
    amber_helper_heart.texture = _amber_heart_texture()
    amber_helper_heart.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    amber_helper_heart.pixel_size = 0.024
    amber_helper_heart.position = Vector3(0.0, 1.45, 0.0)
    amber_helper_heart.shaded = false
    amber_helper_heart.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    amber_helper_heart.visible = false
    amber_helper.add_child(amber_helper_heart)
    amber_helper_mark = Sprite3D.new()
    amber_helper_mark.texture = _amber_mark_texture()
    amber_helper_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    amber_helper_mark.pixel_size = 0.022
    amber_helper_mark.position = Vector3(0.0, 1.52, 0.0)
    amber_helper_mark.shaded = false
    amber_helper_mark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
    amber_helper_mark.visible = false
    amber_helper.add_child(amber_helper_mark)


func amber_tip_info() -> Dictionary:
    if combat == null or quests == null:
        return {}
    if combat.state != Combat.State.ALIVE:
        return {"id": "respawn", "key": "amber.tip.respawn", "target": {}}
    var qstatus: String = str(quests.status("caza_grendar"))
    if qstatus == "none":
        return {"id": "quest_offer", "key": "amber.tip.quest_offer", "target": {"kind": "npc", "id": "torvald"}}
    if quests.is_ready("caza_grendar"):
        return {"id": "quest_turnin", "key": "amber.tip.quest_turnin", "target": {"kind": "npc", "id": "torvald"}}
    if float(combat.hp) <= maxf(1.0, float(combat.hp_max) * 0.25):
        return {"id": "low_hp", "key": "amber.tip.low_hp", "target": {}}
    if qstatus == "active":
        return {"id": "quest_hunt", "key": "amber.tip.quest_hunt", "target": {"kind": "creature", "id": "orco_1"}}
    var gkey := str(AMBER_GENERAL_TIPS[posmod(amber_tip_index, AMBER_GENERAL_TIPS.size())])
    return {"id": "general", "key": gkey, "target": {}}


func amber_pointer_data() -> Dictionary:
    if cam == null or not amber_helper_card_on():
        return {}
    var info := amber_tip_info()
    if info.is_empty():
        return {}
    var target: Dictionary = info.get("target", {})
    if target.is_empty():
        return {}
    var kind := str(target.get("kind", ""))
    if kind == "npc":
        var nid := str(target.get("id", ""))
        if nid != "torvald" or town == null or not town.npcs_named.has(nid):
            return {}
        var tp := npc_pos(nid)
        var dist := Vector2(tp.x - point.x, tp.z - point.z).length()
        var wp := tp + Vector3(0.0, 2.05, 0.0)
        var nlabel := Texts.t("amber.torvald_label", {"dist": int(round(dist))})
        return {"kind": "npc", "id": nid, "label": nlabel, "pos": cam.unproject_position(wp), "behind": cam.is_position_behind(wp), "dist": dist}
    if kind == "creature":
        var cid := str(target.get("id", ""))
        if life == null or not life.creature_by_id.has(cid):
            return {}
        var c: Dictionary = life.creature_by_id[cid]
        var node: Node3D = c["node"]
        var cp: Vector3 = node.position
        var dist2 := Vector2(cp.x - point.x, cp.z - point.z).length()
        var wp2 := cp + Vector3(0.0, float(c.get("sprite_h", 2.0)) + 0.35, 0.0)
        var clabel := Texts.t("amber.orc_label", {"dist": int(round(dist2))})
        return {"kind": "creature", "id": cid, "label": clabel, "pos": cam.unproject_position(wp2), "behind": cam.is_position_behind(wp2), "dist": dist2}
    return {}


func amber_objective_point() -> Vector3:
    if not amber_helper_active():
        return Vector3.INF
    var info := amber_tip_info()
    var target: Dictionary = info.get("target", {})
    if target.is_empty():
        return Vector3.INF
    var kind := str(target.get("kind", ""))
    if kind == "npc":
        var nid := str(target.get("id", ""))
        if nid == "torvald" and town != null and town.npcs_named.has(nid):
            return npc_pos(nid)
        return Vector3.INF
    if kind == "creature":
        var cid := str(target.get("id", ""))
        if life != null and life.creature_by_id.has(cid):
            var c: Dictionary = life.creature_by_id[cid]
            var node: Node3D = c["node"]
            return node.position
        return Vector3.INF
    return Vector3.INF


func _amber_row_for_dir(dir: Vector3) -> int:
    if dir.length_squared() < 0.000001:
        return 0
    var cam_right := Vector3(cos(yaw), 0.0, -sin(yaw))
    var cam_back := Vector3(sin(yaw), 0.0, cos(yaw))
    var ang := atan2(dir.dot(cam_right), dir.dot(cam_back))
    return posmod(int(round(ang / (PI / 4.0))), 8)


func _amber_play(anim: String) -> void:
    if amber_helper_sprite == null:
        return
    if anim != amber_helper_anim:
        amber_helper_anim = anim
        amber_helper_sprite.play(anim)


func _amber_apply_anim(moving: bool, dir: Vector3, running: bool = false) -> void:
    var row := _amber_row_for_dir(dir)
    var anim := "idle_%d" % row
    if moving:
        anim = ("run_%d" if running else "walk_%d") % row
    _amber_play(anim)


func _amber_heart_texture() -> ImageTexture:
    var img := Image.create(7, 6, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    var pat := [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]
    for y in pat.size():
        var line: String = pat[y]
        for x in line.length():
            if line[x] == "#":
                img.set_pixel(x, y, Color(1.0, 0.78, 0.84) if (y == 1 and x == 1) else Color(1.0, 0.40, 0.52))
    return ImageTexture.create_from_image(img)


func _amber_mark_texture() -> ImageTexture:
    var img := Image.create(5, 10, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    var pat := [".###.", ".###.", ".###.", ".###.", ".###.", ".###.", ".....", ".###.", ".###.", ".###."]
    for y in pat.size():
        var line: String = pat[y]
        for x in line.length():
            if line[x] == "#":
                img.set_pixel(x, y, Color(1.0, 0.90, 0.45))
    return ImageTexture.create_from_image(img)


func _amber_trick_time(trick: String) -> float:
    match trick:
        "spin":
            return AMBER_TRICK_SPIN
        "jump":
            return AMBER_TRICK_JUMP
        "bow":
            return AMBER_TRICK_BOW
        "sit":
            return AMBER_TRICK_SIT
    return 0.0


func _amber_scare_threat() -> Vector3:
    if life == null:
        return Vector3.INF
    var best := Vector3.INF
    var best_d := AMBER_SCARE_DIST
    for cid in life.creature_by_id.keys():
        var c: Dictionary = life.creature_by_id[cid]
        if not bool(c.get("alive", false)):
            continue
        var node: Node3D = c.get("node")
        if node == null or not is_instance_valid(node):
            continue
        var d := Vector2(node.position.x - point.x, node.position.z - point.z).length()
        if d < best_d:
            best_d = d
            best = node.position
    return best


func _amber_start_wander(anchor: Vector3, cam_right: Vector3, cam_back: Vector3) -> bool:
    for i in 8:
        var off := cam_right * randf_range(-1.6, 1.2) + cam_back * randf_range(-0.3, 2.2)
        var gx := anchor.x + off.x
        var gz := anchor.z + off.z
        var from_player := Vector2(gx - point.x, gz - point.z).length()
        if from_player < 1.05 or from_player > 3.2:
            continue
        var g: float = ground(gx, gz, point.y)
        if is_inf(g) or is_nan(g):
            continue
        amber_helper_goal = Vector3(gx, g, gz)
        amber_helper_state = "wander"
        amber_helper_state_t = 2.4
        return true
    return false


func _amber_start_scout(obj: Vector3) -> bool:
    var dv := Vector3(obj.x - point.x, 0.0, obj.z - point.z)
    var dist := dv.length()
    if dist < 2.2:
        return false
    var dir := dv / dist
    for reach in [AMBER_SCOUT_DIST, 2.5, 1.7, 1.0]:
        var gx := point.x + dir.x * float(reach)
        var gz := point.z + dir.z * float(reach)
        var g: float = ground(gx, gz, point.y)
        if is_inf(g) or is_nan(g):
            continue
        amber_helper_goal = Vector3(gx, g, gz)
        amber_helper_state = "scout"
        amber_helper_state_t = AMBER_SCOUT_TIME
        return true
    return false


func _amber_helper_tick(delta: float) -> void:
    if not amber_helper_active():
        if amber_helper != null:
            amber_helper.visible = false
        amber_helper_state = "follow"
        amber_helper_state_t = 0.0
        amber_helper_pause_t = 0.0
        amber_helper_hop_t = 0.0
        amber_helper_scared_t = 0.0
        amber_helper_scare_cd = 0.0
        amber_helper_trick = ""
        amber_helper_trick_t = 0.0
        amber_helper_cower = false
        amber_helper_heart_t = 0.0
        amber_helper_emote_t = 0.0
        amber_helper_sfx_cd = 0.0
        if amber_helper_heart != null:
            amber_helper_heart.visible = false
        if amber_helper_mark != null:
            amber_helper_mark.visible = false
        amber_helper_anim = ""
        amber_helper_last_tip = ""
        return
    _ensure_amber_helper()
    if amber_helper == null:
        return
    var was_visible := amber_helper.visible
    amber_helper.visible = true
    amber_tip_t += delta
    if amber_tip_t >= AMBER_TIP_SECONDS:
        amber_tip_t = fmod(amber_tip_t, AMBER_TIP_SECONDS)
        amber_tip_index = (amber_tip_index + 1) % AMBER_GENERAL_TIPS.size()
    amber_helper_anim_t += delta
    var info := amber_tip_info()
    var tip_id := str(info.get("id", ""))
    if tip_id != amber_helper_last_tip:
        amber_helper_last_tip = tip_id
        if was_visible:
            amber_helper_hop_t = AMBER_HOP_TIME
            if tip_id == "quest_turnin":
                amber_helper_heart_t = 1.4
    var hp_now := float(combat.hp) if combat != null else 0.0
    var took_hit := false
    if was_visible and delta > 0.0 and amber_helper_last_hp > 0.0 and hp_now < amber_helper_last_hp - 0.5 and combat != null and combat.state == Combat.State.ALIVE:
        took_hit = true
    if not was_visible or delta > 0.0:
        amber_helper_last_hp = hp_now
    var cam_right := Vector3(cos(yaw), 0.0, -sin(yaw))
    var cam_back := Vector3(sin(yaw), 0.0, cos(yaw))
    var want := point - cam_right * 1.05 + cam_back * 0.12
    var agy := point.y
    var found: float = ground(want.x, want.z, point.y)
    if is_inf(found):
        want = point - cam_right * 0.55 + cam_back * 0.05
        found = ground(want.x, want.z, point.y)
    if not is_inf(found) and not is_nan(found):
        agy = found
    var anchor := Vector3(want.x, agy + 0.04, want.z)
    var fx := amber_helper.position.x
    var fz := amber_helper.position.z
    var gap_anchor := Vector2(anchor.x - fx, anchor.z - fz).length()
    var obj := amber_objective_point()
    var has_obj := not is_inf(obj.x)
    var player_moving := motion == "walk" or motion == "run"
    var snapped := false
    if delta <= 0.0 or not was_visible or amber_helper.position == Vector3.ZERO or gap_anchor > AMBER_FOLLOW_DIST:
        amber_helper.position = anchor
        amber_helper_ground_y = agy
        amber_helper_state = "follow"
        amber_helper_state_t = 0.0
        amber_helper_pause_t = 0.0
        amber_helper_scout_t = 1.4
        amber_helper_wander_t = 1.6
        amber_helper_hop_cd = 1.5
        amber_helper_trick_cd = 2.5
        amber_helper_trick = ""
        amber_helper_trick_t = 0.0
        amber_helper_scared_t = 0.0
        amber_helper_cower = false
        amber_helper_heart_t = 0.0
        amber_helper_emote_t = 0.0
        amber_helper_anim = ""
        if amber_helper_sprite != null:
            amber_helper_sprite.position = Vector3.ZERO
        snapped = true
    amber_helper_scout_t -= delta
    amber_helper_wander_t -= delta
    amber_helper_hop_cd -= delta
    amber_helper_trick_cd -= delta
    if amber_helper_scare_cd > 0.0:
        amber_helper_scare_cd -= delta
    if amber_helper_sfx_cd > 0.0:
        amber_helper_sfx_cd -= delta
    if amber_helper_heart_t > 0.0:
        amber_helper_heart_t = maxf(0.0, amber_helper_heart_t - delta)
    if amber_helper_emote_t > 0.0:
        amber_helper_emote_t = maxf(0.0, amber_helper_emote_t - delta)
    if not snapped and amber_helper_scared_t <= 0.0 and amber_helper_scare_cd <= 0.0:
        var threat0 := _amber_scare_threat()
        if not is_inf(threat0.x) or took_hit:
            amber_helper_scared_t = AMBER_SCARE_TIME if not is_inf(threat0.x) else 1.4
            amber_helper_scare_cd = AMBER_SCARE_COOLDOWN
            amber_helper_trick = ""
            amber_helper_trick_t = 0.0
            amber_helper_state = "follow"
            amber_helper_emote_t = 1.0
            amber_helper_hop_t = AMBER_HOP_TIME
            if amber_helper_sfx_cd <= 0.0:
                cue_play("grunido_ambar")
                amber_helper_sfx_cd = 3.0
    var scared := amber_helper_scared_t > 0.0
    if scared and not snapped:
        amber_helper_scared_t = maxf(0.0, amber_helper_scared_t - delta)
    var goal := anchor
    var speed := 0.0
    var running := false
    if not snapped:
        var dplayer := Vector2(point.x - fx, point.z - fz).length()
        if scared:
            amber_helper_trick = ""
            amber_helper_trick_t = 0.0
            var threat_now := _amber_scare_threat()
            var hide := anchor
            if not is_inf(threat_now.x):
                var away := Vector3(point.x - threat_now.x, 0.0, point.z - threat_now.z)
                if away.length() > 0.05:
                    away = away.normalized()
                else:
                    away = -cam_back
                var hx := point.x + away.x * 0.95
                var hz := point.z + away.z * 0.95
                var hg: float = ground(hx, hz, point.y)
                if not is_inf(hg) and not is_nan(hg):
                    hide = Vector3(hx, hg, hz)
            amber_helper_goal = hide
            var to_hide := Vector2(hide.x - fx, hide.z - fz).length()
            if to_hide > 0.3:
                goal = hide
                speed = AMBER_RUN_SPEED + 1.0
                running = true
                amber_helper_cower = false
            else:
                amber_helper_cower = true
        elif amber_helper_trick != "":
            amber_helper_trick_t -= delta
            if player_moving or amber_helper_trick_t <= 0.0:
                amber_helper_trick = ""
                amber_helper_trick_t = 0.0
                amber_helper_trick_cd = AMBER_TRICK_EVERY + randf_range(0.0, 2.5)
        else:
            if (amber_helper_state == "wander" or amber_helper_state == "rest") and dplayer > 4.2:
                amber_helper_state = "follow"
            match amber_helper_state:
                "scout":
                    amber_helper_state_t -= delta
                    var to_goal := Vector2(amber_helper_goal.x - fx, amber_helper_goal.z - fz).length()
                    if amber_helper_state_t <= 0.0 or to_goal < 0.32 or dplayer > 4.6:
                        amber_helper_state = "rest"
                        amber_helper_pause_t = 0.65
                        amber_helper_scout_t = AMBER_SCOUT_EVERY + randf_range(0.0, 2.0)
                    else:
                        goal = amber_helper_goal
                        speed = AMBER_RUN_SPEED + 0.8
                        running = true
                "rest":
                    amber_helper_pause_t -= delta
                    if amber_helper_pause_t <= 0.0:
                        amber_helper_state = "follow"
                        amber_helper_wander_t = 1.2
                "wander":
                    amber_helper_state_t -= delta
                    var to_goal2 := Vector2(amber_helper_goal.x - fx, amber_helper_goal.z - fz).length()
                    if amber_helper_state_t <= 0.0 or to_goal2 < 0.22:
                        amber_helper_state = "rest"
                        amber_helper_pause_t = randf_range(1.0, 2.2)
                        amber_helper_wander_t = AMBER_WANDER_EVERY + randf_range(0.0, 2.0)
                    else:
                        goal = amber_helper_goal
                        speed = AMBER_WANDER_SPEED
                _:
                    if gap_anchor > 0.2:
                        goal = anchor
                        if gap_anchor > 2.3 or (player_moving and motion == "run" and gap_anchor > 0.8):
                            speed = clampf(AMBER_RUN_SPEED + (gap_anchor - 2.3) * 2.2, AMBER_RUN_SPEED, 14.5)
                            running = true
                        else:
                            speed = AMBER_TROT_SPEED
                    if has_obj and amber_helper_scout_t <= 0.0:
                        if _amber_start_scout(obj):
                            goal = amber_helper_goal
                            speed = AMBER_RUN_SPEED + 0.8
                            running = true
                        else:
                            amber_helper_scout_t = 2.0
                    elif not player_moving and amber_helper_state == "follow" and gap_anchor <= 0.35 and amber_helper_trick_cd <= 0.0 and (not has_obj or amber_helper_scout_t > 1.4):
                        amber_helper_trick = str(AMBER_TRICKS[randi() % AMBER_TRICKS.size()])
                        amber_helper_trick_t = _amber_trick_time(amber_helper_trick)
                        if amber_helper_trick != "spin":
                            amber_helper_heart_t = 1.3
                    elif not player_moving and amber_helper_state == "follow" and (not has_obj or amber_helper_scout_t > 0.8) and gap_anchor <= 0.3 and amber_helper_wander_t <= 0.0:
                        if _amber_start_wander(anchor, cam_right, cam_back):
                            goal = amber_helper_goal
                            speed = AMBER_WANDER_SPEED
                        else:
                            amber_helper_wander_t = 1.0
    var moving := false
    var move_dir := Vector3.ZERO
    if speed > 0.0 and delta > 0.0:
        var dv := Vector3(goal.x - fx, 0.0, goal.z - fz)
        var dist := dv.length()
        if dist > 0.02:
            var dir := dv / dist
            var step := minf(dist, speed * delta)
            var nx := fx + dir.x * step
            var nz := fz + dir.z * step
            var ngy: float = ground(nx, nz, point.y)
            if is_inf(ngy) or is_nan(ngy):
                ngy = amber_helper_ground_y
            amber_helper_ground_y = ngy
            amber_helper.position.x = nx
            amber_helper.position.z = nz
            move_dir = dir
            moving = step > 0.004
    var trick := amber_helper_trick
    if amber_helper_sprite != null:
        amber_helper_sprite.position = Vector3.ZERO
    if trick != "":
        var tt := maxf(0.0, amber_helper_trick_t)
        var tmax := maxf(0.001, _amber_trick_time(trick))
        var prog := clampf(1.0 - tt / tmax, 0.0, 1.0)
        match trick:
            "spin":
                var row := posmod(int(round(prog * TAU * 2.0 / (PI / 4.0))), 8)
                _amber_play("run_%d" % row)
            "jump":
                _amber_play("run_0")
            "bow":
                _amber_play("idle_0")
            "sit":
                _amber_play("idle_0")
    elif moving:
        _amber_apply_anim(true, move_dir, running)
    elif scared:
        if amber_helper_sprite != null:
            amber_helper_sprite.position = Vector3(0.035 * sin(amber_helper_anim_t * 55.0), 0.0, 0.0)
        var face_dir := Vector3.ZERO
        var thr_face := _amber_scare_threat()
        if not is_inf(thr_face.x):
            face_dir = Vector3(thr_face.x - amber_helper.position.x, 0.0, thr_face.z - amber_helper.position.z)
        _amber_play("hurt_%d" % _amber_row_for_dir(face_dir))
    else:
        var look_dir := Vector3.ZERO
        if has_obj and amber_helper_state == "rest":
            look_dir = Vector3(obj.x - amber_helper.position.x, 0.0, obj.z - amber_helper.position.z)
        _amber_apply_anim(false, look_dir)
    if not snapped:
        if amber_helper_hop_t > 0.0:
            amber_helper_hop_t = maxf(0.0, amber_helper_hop_t - delta)
        elif amber_helper_hop_cd <= 0.0 and not moving and not scared and trick == "":
            amber_helper_hop_t = AMBER_HOP_TIME
            amber_helper_hop_cd = AMBER_HOP_EVERY + randf_range(0.0, 2.0)
    var hop := 0.0
    if amber_helper_hop_t > 0.0:
        hop = 0.17 * sin((1.0 - amber_helper_hop_t / AMBER_HOP_TIME) * PI)
    var bob := 0.0
    if moving:
        bob = 0.05 * absf(sin(amber_helper_anim_t * (11.0 if running else 8.0)))
    else:
        bob = 0.016 * sin(amber_helper_anim_t * 2.4)
    if trick != "":
        var tt2 := maxf(0.0, amber_helper_trick_t)
        var tmax2 := maxf(0.001, _amber_trick_time(trick))
        var prog2 := clampf(1.0 - tt2 / tmax2, 0.0, 1.0)
        match trick:
            "spin":
                hop += 0.07 * absf(sin(prog2 * TAU * 2.0))
            "jump":
                hop += 0.30 * absf(sin(prog2 * TAU))
            "bow":
                hop -= 0.075 * absf(sin(prog2 * TAU))
            "sit":
                bob = 0.012 * sin(amber_helper_anim_t * 5.0)
    amber_helper.position.y = amber_helper_ground_y + 0.04 + bob + hop
    if amber_helper_aura != null:
        amber_helper_aura.position.y = amber_helper_ground_y + 0.02 - amber_helper.position.y
    if amber_helper_light != null:
        amber_helper_light.light_energy = AMBER_LIGHT_ENERGY * (0.45 + 0.55 * _light_area_night()) + 0.04 * sin(amber_helper_anim_t * 5.0)
        # Igual que el jugador: la luz va hacia la cámara para que el zorro
        # (billboard) reciba luz de frente y se vea naranja y claro de noche.
        amber_helper_light.position = Vector3(cam_back.x * 0.5, 1.15, cam_back.z * 0.5)
    if amber_helper_aura_mat != null:
        amber_helper_aura_mat.albedo_color = Color(1.0, 1.0, 1.0, LIGHT_AREA_SHADOW * 0.85 * (0.4 + 0.6 * _light_area_night()))
    if amber_helper_heart != null:
        amber_helper_heart.visible = amber_helper_heart_t > 0.0 and not scared
        if amber_helper_heart.visible:
            var hp_t := amber_helper_heart_t
            amber_helper_heart.position = Vector3(0.08 * sin(amber_helper_anim_t * 3.0), 1.45 + 0.22 * (1.2 - minf(hp_t, 1.2)), 0.0)
            amber_helper_heart.modulate = Color(1.0, 1.0, 1.0, clampf(hp_t * 2.4, 0.0, 1.0))
            amber_helper_heart.scale = Vector3.ONE * (0.9 + 0.18 * sin(amber_helper_anim_t * 10.0))
    if amber_helper_mark != null:
        amber_helper_mark.visible = (amber_helper_scared_t > 0.0 or amber_helper_emote_t > 0.0) and not snapped
        if amber_helper_mark.visible:
            amber_helper_mark.position = Vector3(0.04 * sin(amber_helper_anim_t * 42.0), 1.55 + 0.04 * absf(sin(amber_helper_anim_t * 22.0)), 0.0)
            amber_helper_mark.modulate = Color(1.0, 1.0, 1.0, 1.0)


# ---------- guardado persistente (Fase 5) ----------

func saves_enabled() -> bool:
    return not dedicated and not save_env_off and not SaveGame.disabled and net_mode != "join" and save_profile_name != "" and combat != null and quests != null


# Las cuentas de cliente se guardan en el anfitrión/servidor (SQLite, tabla accounts).
func accounts_enabled() -> bool:
    return net_mode == "host" and not save_env_off and not SaveGame.disabled


func save_now(announce: bool = false) -> bool:
    if not saves_enabled():
        return false
    var data: Dictionary = SaveGame.collect(combat, quests, look, net_name, _local_unlock_rows())
    var ok: bool = SaveGame.write(save_profile_name, data)
    if ok and announce:
        cue_play("guardar")
    return ok


func load_profile() -> bool:
    if not saves_enabled():
        return false
    var data: Dictionary = SaveGame.read(save_profile_name)
    local_unlocks.clear()
    if data.is_empty():
        return false
    var raw_u = data.get("unlocks", [])
    if raw_u is Array:
        for u in raw_u:
            if u is Dictionary and str(u.get("item_type", "")) == "hair_color":
                var uid := int(u.get("item_id", -1))
                if uid >= CharacterLooks.NATURAL_HAIR_COLORS and uid < CharacterLooks.HAIR_COLORS.size() and not local_unlocks.has(uid):
                    local_unlocks.append(uid)
    if not SaveGame.apply(data, combat, quests):
        return false
    _apply_save_look(data.get("look", {}))
    rebuild_look()
    combat.hp = combat.hp_max
    combat.state = Combat.State.ALIVE
    notify("Partida cargada: %s · Nivel %d · %d Aureus" % [str(data.get("name", net_name)), combat.level, combat.aureus], Color("9ce8ec"), 3.2)
    return true


func _apply_save_look(saved) -> void:
    if not (saved is Dictionary):
        return
    var allowed := {
        "outfit": LOOK_OUTFIT_NAMES, "clothes": LOOK_CLOTHES_NAMES, "hair": LOOK_HAIR_NAMES,
        "hair_color": LOOK_HAIR_COLOR_NAMES, "mask": LOOK_MASK_NAMES, "mount": LOOK_MOUNT_NAMES,
    }
    for key in allowed.keys():
        var v := str(saved.get(key, ""))
        if allowed[key].has(v):
            look[key] = v
    # Aspecto de creación (claves numéricas nuevas). Si vienen, se sanean y se aplican.
    var has_new := false
    for key in ["body", "skin", "hair_id", "hair_color_id", "beard", "beard_color_id", "beard_match", "eyes"]:
        if saved.has(key):
            has_new = true
            break
    if has_new:
        var app: Dictionary = CharacterLooks.from_look(saved)
        look["body"] = int(app["body"])
        look["skin"] = int(app["skin"])
        look["hair_id"] = int(app["hair"])
        look["hair_color_id"] = int(app["hair_color"])
        look["beard"] = int(app["beard"])
        look["beard_color_id"] = int(app["beard_color"])
        look["beard_match"] = int(app["beard_match"])
        look["eyes"] = int(app["eyes"])
        look["hair"] = str(CharacterLooks.LEGACY_HAIR[int(app["hair"])])
        look["hair_color"] = str(CharacterLooks.LEGACY_HAIR_COLOR[int(app["hair_color"])])


func _exit_tree() -> void:
    _fx_cleanup()
    if saves_enabled() and combat != null and quests != null:
        save_now()
    if net_mode == "host":
        _host_save_accounts()


func _notification(what) -> void:
    if what == NOTIFICATION_WM_CLOSE_REQUEST:
        if saves_enabled() and combat != null and quests != null:
            save_now()
        if net_mode == "host":
            _host_save_accounts()


# ---------- red multijugador ----------
# El anfitrión valida muertes, reapariciones, criaturas, botín, propiedad y monedero.
# Los clientes envían posición/estado y peticiones; el anfitrión decide y reparte.

func parse_args() -> void:
    var env_port := OS.get_environment("AETHERION_NET_PORT")
    if env_port.is_valid_int():
        var p := int(env_port)
        if p > 0 and p < 65536:
            net_port = p
    var args := OS.get_cmdline_user_args()
    var i := 0
    while i < args.size():
        if args[i] == "--host":
            net_mode = "host"
        elif args[i] == "--join":
            net_mode = "join"
            if i+1 < args.size() and not args[i+1].begins_with("--"):
                net_host = args[i+1]
                i += 1
        elif args[i] == "--server" or args[i] == "--dedicated":
            net_mode = "host"
            dedicated = true
        elif args[i] == "--user" and i+1 < args.size():
            net_user = args[i+1]
            i += 1
        elif args[i] == "--pass" and i+1 < args.size():
            net_pass = args[i+1]
            i += 1
        elif args[i] == "--name" and i+1 < args.size():
            net_name = args[i+1]
            i += 1
        i += 1
    if net_name == "":
        if dedicated:
            net_name = "Servidor"
        elif net_mode == "host":
            net_name = "Anfitrion"
        elif net_mode == "join":
            net_name = "Invitado"
        else:
            net_name = "Viajero"
    auth_auto_register = net_mode == "join" and net_user != ""

func start_network() -> void:
    if net_mode == "":
        net_status = "un jugador"
        return
    var peer := ENetMultiplayerPeer.new()
    net_peer = peer
    if net_mode == "host":
        # Fase A: esquema SQLite versionado, migraciones y copia diaria al arrancar.
        net_encrypted = false
        net_warning = ENCRYPTION_WARNING
        if accounts_enabled():
            var init_res: Dictionary = AuthStore.initialize()
            if not bool(init_res.get("ok", false)):
                print("AUTH ERROR: ", str(init_res.get("error", "base de datos")))
            else:
                print("AUTH esquema SQLite v%d listo%s" % [int(init_res.get("version", 0)), " (migrado)" if bool(init_res.get("migrated", false)) else ""])
                AuthStore.log_event("server_start", 0, "", "dedicado" if dedicated else "anfitrion")
        # 7 clientes máximo; se abre un slot extra para rechazar al 8º con mensaje claro.
        if peer.create_server(net_port, NET_MAX_CLIENTS + 1) != OK:
            net_mode = ""
            net_peer = null
            net_status = "error: no se pudo abrir el puerto %d" % net_port
            return
        multiplayer.multiplayer_peer = net_peer
        if not multiplayer.peer_connected.is_connected(on_peer_joined):
            multiplayer.peer_connected.connect(on_peer_joined)
        if not multiplayer.peer_disconnected.is_connected(on_peer_left):
            multiplayer.peer_disconnected.connect(on_peer_left)
        net_status = host_status_text()
        if dedicated:
            print("AETHERION servidor dedicado en el puerto %d" % net_port)
            print("AVISO: transporte ENet sin DTLS (sin cifrar), solo para pruebas locales")
    else:
        if peer.create_client(net_host, net_port) != OK:
            net_mode = ""
            net_peer = null
            net_status = "error: no se pudo conectar a %s" % net_host
            if login_ui != null:
                login_ui.on_connect_failed()
            return
        multiplayer.multiplayer_peer = net_peer
        if not multiplayer.connected_to_server.is_connected(_on_net_connected_to_server):
            multiplayer.connected_to_server.connect(_on_net_connected_to_server)
        if not multiplayer.connection_failed.is_connected(_on_net_connection_failed):
            multiplayer.connection_failed.connect(_on_net_connection_failed)
        if not multiplayer.server_disconnected.is_connected(_on_server_disconnected):
            multiplayer.server_disconnected.connect(_on_server_disconnected)
        net_status = "conectando a %s..." % net_host

func _on_net_connected_to_server() -> void:
    net_status = "conectado a %s como %s" % [net_host, net_name]
    _client_begin_auth()

func _on_net_connection_failed() -> void:
    net_status = "sin conexion con %s" % net_host
    net_mode = ""
    account_state = "none"
    if login_ui != null:
        login_ui.on_connect_failed()

func _on_server_disconnected() -> void:
    var was_closed := account_error_code == "session_closed"
    var was_client := net_mode == "join" or auth_ui_flow
    net_status = "el anfitrion cerro la partida"
    net_mode = ""
    tutorial_reset()
    if not was_closed:
        account_state = "none"
    trade_view = {}
    _close_trade_window()
    clear_remotes()
    if life != null:
        life.clear_loot()
    if login_ui != null and was_client:
        auth_ui_flow = false
        pending_auth_action = "login"
        net_pass = ""
        if net_peer != null:
            net_peer.close()
            net_peer = null
        if multiplayer.multiplayer_peer != null:
            multiplayer.multiplayer_peer = null
        if not menu_mode:
            _enter_menu_mode(false, false)
        login_ui.visible = true
        login_ui.on_connection_lost(was_closed)

func host_status_text() -> String:
    var n: int = multiplayer.get_peers().size() if multiplayer.multiplayer_peer != null else 0
    if dedicated:
        return "servidor dedicado, puerto %d (%d conectados)" % [net_port, n]
    return "anfitrion, puerto %d (%d conectados)" % [net_port, n]

func game_version() -> String:
    return str(ProjectSettings.get_setting("application/config/version", "0.7.0"))

func _peer_ip(id: int) -> String:
    if net_peer != null:
        var p = net_peer.get_peer(id)
        if p != null:
            return str(p.get_remote_address())
    return "local"

func _client_begin_auth() -> void:
    if net_mode != "join":
        return
    net_encrypted = false
    net_warning = ENCRYPTION_WARNING
    print(net_warning)
    account_error_code = ""
    account_error_message = ""
    account_error_data = {}
    auth_register_tried = false
    if net_user == "":
        # Invitado (pruebas): se autentica sin cuenta por el mismo RPC de login.
        account_state = "pending"
        notify(net_warning, Color("ffd27a"), 5.0)
        rpc_id(1, "c2s_auth_login", "", "", game_version(), net_name)
        return
    account_state = "pending"
    if auth_ui_flow:
        match pending_auth_action:
            "register":
                rpc_id(1, "c2s_auth_register", net_user, net_pass, game_version(), net_name, true)
            "recover":
                rpc_id(1, "c2s_auth_recover", net_user, pending_recovery_key, pending_recover_password, game_version())
            "takeover":
                rpc_id(1, "c2s_auth_takeover", net_user, net_pass, game_version(), net_name)
            _:
                rpc_id(1, "c2s_auth_login", net_user, net_pass, game_version(), net_name)
        return
    rpc_id(1, "c2s_auth_login", net_user, net_pass, game_version(), net_name)

# Un peer sin sesión autenticada no puede ejecutar RPC de juego: se ignora y se registra
# una vez por peer y RPC (evita inundar security_log si insiste).
func _log_unauth(sender: int, rpc_name: String) -> void:
    if net_mode != "host" or rpc_name == "":
        return
    var seen = unauth_logged.get(sender, null)
    if not (seen is Dictionary):
        seen = {}
        unauth_logged[sender] = seen
    if seen.has(rpc_name):
        return
    seen[rpc_name] = true
    AuthStore.log_event("unauth_rpc", 0, _peer_ip(sender), rpc_name)

func _auth_ok(sender: int, rpc_name := "") -> bool:
    if sender == 0 or not peer_vitals.has(sender):
        _log_unauth(sender, rpc_name)
        return false
    var v: Dictionary = peer_vitals[sender]
    if bool(v.get("auth", false)) and str(v.get("account_state", "")) == "ok":
        return true
    _log_unauth(sender, rpc_name)
    return false

func _schedule_kick(pid: int, delay_ms: int = 400) -> void:
    pending_disconnects[pid] = Time.get_ticks_msec() + delay_ms

func _host_auth_tick() -> void:
    var now := Time.get_ticks_msec()
    for pid in pending_disconnects.keys():
        if now >= int(pending_disconnects[pid]):
            pending_disconnects.erase(pid)
            if net_peer != null:
                net_peer.disconnect_peer(int(pid))
    for key in peer_auth_deadline.keys():
        var id := int(key)
        if not peer_vitals.has(id):
            peer_auth_deadline.erase(key)
            continue
        var v: Dictionary = peer_vitals[id]
        if bool(v.get("auth", false)) and str(v.get("account_state", "")) == "ok":
            peer_auth_deadline.erase(key)
            continue
        if now >= int(peer_auth_deadline[key]):
            peer_auth_deadline.erase(key)
            AuthStore.log_event("auth_timeout", 0, _peer_ip(id), "Sin autenticarse en %d s" % int(auth_timeout_ms / 1000))
            _auth_reject(id, "timeout", "Tiempo de autenticación agotado", true)

func _local_stats() -> Dictionary:
    if combat == null:
        return {}
    return {"hp_max": combat.hp_max, "atk": combat.atk, "def": combat.def, "reach": combat.reach, "atk_cd_max": combat.atk_cd_max, "equipped": combat.equipped.duplicate()}

func on_peer_joined(id: int) -> void:
    net_status = host_status_text()
    if not peer_vitals.has(id):
        peer_vitals[id] = {
            "hp": Combat.BASE_HP, "hp_max": Combat.BASE_HP, "atk": Combat.BASE_ATK, "def": Combat.BASE_DEF,
            "reach": Combat.BASE_REACH, "atk_cd_max": Combat.ATK_COOLDOWN, "attack_cd": 0.0,
            "state": "ALIVE", "state_t": 0.0, "protect_t": 0.0, "name": "Invitado",
            "wallet": {"balance": 0, "earned": 0, "spent": 0}, "stats_ready": false,
        }
    if not remote_bags.has(id):
        remote_bags[id] = {}
    if not progress_remote.has(id):
        progress_remote[id] = {"level": 1, "xp": 0, "kills": 0}
    peer_vitals[id]["auth"] = false
    peer_vitals[id]["account_state"] = "none"
    peer_vitals[id]["account"] = ""
    peer_auth_deadline[id] = Time.get_ticks_msec() + auth_timeout_ms
    if multiplayer.get_peers().size() > NET_MAX_CLIENTS:
        rpc_id(id, "s2c_auth_result", false, "server_full", "Servidor lleno (máximo 7 jugadores)", {})
        AuthStore.log_event("server_full", 0, _peer_ip(id), "Conexión rechazada: servidor lleno")
        _schedule_kick(id, 500)

# Tras autenticar se envían mundo, criaturas, botín, estado y billetera (no antes).
func _host_begin_session(pid: int) -> void:
    if net_mode != "host" or not peer_vitals.has(pid):
        return
    var v: Dictionary = peer_vitals[pid]
    var w: Dictionary = v.get("wallet", {})
    rpc_id(pid, "s2c_wallet", int(w.get("balance", 0)), int(w.get("earned", 0)), int(w.get("spent", 0)))
    rpc_id(pid, "s2c_world", life.server_state())
    rpc_id(pid, "s2c_valdoria", _valdoria_state_for(quests_remote.get(pid, {})))
    rpc_id(pid, "s2c_creatures", life.creature_snapshot())
    rpc_id(pid, "s2c_loot_sync", life.loot_snapshot())
    if not dedicated:
        rpc_id(pid, "s2c_state", 1, point, facing, motion, net_name, look_code(), combat.state_code(), _local_heavy_gear())
    for other in net_states:
        if int(other) == pid:
            continue
        var s: Dictionary = net_states[other]
        rpc_id(pid, "s2c_state", int(other), s["pos"], s["dir"], s["anim"], s["name"], s.get("look", ""), str(s.get("state", "ALIVE")), bool(s.get("heavy", false)))
    _host_group_sync()

func on_peer_left(id: int) -> void:
    if peer_vitals.has(id) and bool(peer_vitals[id].get("auth", false)):
        _host_save_account(id)
        AuthStore.log_event("disconnect", int(peer_vitals[id].get("account_id", 0)), _peer_ip(id), "Desconexión de %s" % str(peer_vitals[id].get("account", "")))
    peer_auth_deadline.erase(id)
    pending_disconnects.erase(id)
    unauth_logged.erase(id)
    _host_trade_forget(id)
    _host_group_forget(id)
    chat_last_ms.erase(id)
    peer_move.erase(id)
    peer_grace.erase(id)
    move_rejects.erase(id)
    net_states.erase(id)
    peer_vitals.erase(id)
    quests_remote.erase(id)
    remote_bags.erase(id)
    progress_remote.erase(id)
    for pb_id in pending_buys.keys():
        if int(pending_buys[pb_id]["pid"]) == id:
            pending_buys.erase(pb_id)
    # devolver al botín lo que el cliente tenía reservado
    var changed := false
    for pickup_id in pending_pickups.keys():
        var pk: Dictionary = pending_pickups[pickup_id]
        if int(pk["pid"]) != id:
            continue
        var bag_id: String = str(pk["bag_id"])
        if life.loot_bags.has(bag_id):
            var bag: Dictionary = life.loot_bags[bag_id]
            bag["pending"] = maxi(0, int(bag["pending"]) - 1)
            life.bag_put(bag_id, int(pk["index"]), str(pk["item_id"]), int(pk["qty"]))
            life.remove_bag_if_empty(bag_id, "empty")
        pending_pickups.erase(pickup_id)
        changed = true
    if changed:
        _on_loot_changed()
    remove_remote(id)
    rpc("s2c_gone", id)
    _host_group_sync()
    net_status = host_status_text()

func net_tick() -> void:
    if net_peer == null or net_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
        return
    if net_mode == "host":
        if not dedicated:
            rpc("s2c_state", 1, point, facing, motion, net_name, look_code(), combat.state_code(), _local_heavy_gear())
        rpc("s2c_creatures", life.creature_snapshot())
        net_world_tick += 1
        if net_world_tick >= 5:
            net_world_tick = 0
            rpc("s2c_world", life.server_state())
            rpc("s2c_loot_sync", life.loot_snapshot())
        net_status = host_status_text()
    elif net_mode == "join":
        # Antes de autenticarse no se envían RPC de juego (el anfitrión las ignoraría).
        if account_state == "ok":
            rpc_id(1, "c2s_state", point, facing, motion, net_name, look_code(), _local_stats())

@rpc("any_peer", "call_remote", "reliable")
func c2s_state(pos: Vector3, dir: int, anim: String, tag: String, code := "", stats := {}) -> void:
    if net_mode != "host":
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_state"):
        return
    if not peer_vitals.has(sender):
        peer_vitals[sender] = {
            "hp": Combat.BASE_HP, "hp_max": Combat.BASE_HP, "atk": Combat.BASE_ATK, "def": Combat.BASE_DEF,
            "reach": Combat.BASE_REACH, "atk_cd_max": Combat.ATK_COOLDOWN, "attack_cd": 0.0,
            "state": "ALIVE", "state_t": 0.0, "protect_t": 0.0, "name": tag,
            "wallet": {"balance": 0, "earned": 0, "spent": 0}, "stats_ready": false,
        }
    if not remote_bags.has(sender):
        remote_bags[sender] = {}
    if not progress_remote.has(sender):
        progress_remote[sender] = {"level": 1, "xp": 0, "kills": 0}
    var v: Dictionary = peer_vitals[sender]
    if stats is Dictionary and not stats.is_empty():
        var eq_raw = stats.get("equipped", null)
        if eq_raw is Dictionary:
            var eq_clean := {}
            for s in Combat.SLOTS:
                var eid := str(eq_raw.get(s, ""))
                if eid != "" and Combat.ITEMS.has(eid):
                    eq_clean[s] = eid
            v["equipped"] = eq_clean
        var new_max := clampf(float(stats.get("hp_max", v["hp_max"])), 1.0, 100000.0)
        if not bool(v["stats_ready"]):
            v["stats_ready"] = true
            v["hp"] = new_max
        elif new_max > float(v["hp_max"]):
            v["hp"] = float(v["hp"]) + (new_max - float(v["hp_max"]))
        v["hp"] = minf(float(v["hp"]), new_max)
        v["hp_max"] = new_max
        v["atk"] = clampf(float(stats.get("atk", v["atk"])), 0.0, 1000.0)
        v["def"] = clampf(float(stats.get("def", v["def"])), 0.0, 1000.0)
        v["reach"] = clampf(float(stats.get("reach", v["reach"])), 1.0, 3.6)
        v["atk_cd_max"] = clampf(float(stats.get("atk_cd_max", v["atk_cd_max"])), 0.15, 3.0)
    if tag != "":
        v["name"] = tag.strip_edges().substr(0, 16)
    if life != null:
        life.player_names[sender] = str(v["name"])
    var state_code: String = str(v["state"])
    var safe_anim: String = anim if HERO_ANIMS.has(anim) else "idle"
    var safe_dir: int = posmod(dir, 8)
    var safe_name: String = str(v["name"])
    var old_name: String = str(net_states.get(sender, {}).get("name", ""))
    var accepted: Vector3 = _host_accept_position(sender, pos, state_code)
    if old_name != "" and old_name != safe_name:
        _host_group_sync()
    var heavy_now: bool = footsteps != null and footsteps.is_heavy_gear(v.get("equipped", {}))
    net_states[sender] = {"pos": accepted, "dir": safe_dir, "anim": safe_anim, "name": safe_name, "look": code, "state": state_code, "stats": stats, "heavy": heavy_now}
    upsert_remote(sender, accepted, safe_dir, safe_anim, safe_name, code, state_code, heavy_now)
    for pid in multiplayer.get_peers():
        if pid != sender:
            rpc_id(pid, "s2c_state", sender, accepted, safe_dir, safe_anim, safe_name, code, state_code, heavy_now)

@rpc("authority", "call_remote", "reliable")
func s2c_state(pid: int, pos: Vector3, dir: int, anim: String, tag: String, code := "", state_code := "ALIVE", heavy := false) -> void:
    if net_mode != "join" or pid == local_actor_id():
        return
    upsert_remote(pid, pos, dir, anim, tag, code, state_code, heavy)

@rpc("authority", "call_remote", "reliable")
func s2c_gone(pid: int) -> void:
    remove_remote(pid)


# ---------- chat y grupos (Fase 5) ----------

func sanitize_chat_text(raw: String) -> String:
    var out := ""
    for i in raw.length():
        var c := raw.unicode_at(i)
        if c < 32 or c == 127:
            out += " "
        else:
            out += raw[i]
    var cut: String = out.strip_edges().substr(0, CHAT_MAX_LEN)
    return cut.strip_edges()


func chat_name_for(pid: int) -> String:
    if pid == 1:
        return "Servidor" if dedicated else net_name
    if peer_vitals.has(pid):
        return str(peer_vitals[pid].get("name", "Jugador"))
    return "Jugador"


func _push_chat(channel: String, pid: int, from_name: String, text: String) -> void:
    chat_log.append({"channel": channel, "pid": pid, "name": from_name, "text": text})
    while chat_log.size() > CHAT_HISTORY:
        chat_log.pop_front()


# Envía un mensaje del jugador local. "/g texto" escribe en el canal del grupo.
func send_chat(raw: String) -> bool:
    var text: String = raw.strip_edges()
    var channel := "all"
    if text.to_lower().begins_with("/g "):
        channel = "group"
        text = text.substr(3)
    text = sanitize_chat_text(text)
    if text == "":
        return false
    if channel == "group" and my_group_id() == 0:
        notify("No estás en un grupo", Color("b8ae94"), 2.2)
        return false
    if net_mode == "join":
        rpc_id(1, "c2s_chat", channel, text)
    elif net_mode == "host":
        _host_chat(1, channel, text)
    else:
        _push_chat("all", 1, net_name, text)
    return true


func _host_chat(pid: int, channel: String, raw: String) -> void:
    if net_mode != "host":
        return
    var now := Time.get_ticks_msec()
    if pid != 1 and now - int(chat_last_ms.get(pid, -1000000)) < CHAT_MIN_INTERVAL_MS:
        return
    var text: String = sanitize_chat_text(raw)
    if text == "":
        return
    var nm: String = chat_name_for(pid)
    if channel == "group":
        var gid: int = _peer_group_id(pid)
        if gid == 0:
            return
        chat_last_ms[pid] = now
        _push_chat("group", pid, nm, text)
        for m in _group_member_pids(gid):
            if int(m) != 1:
                rpc_id(int(m), "s2c_chat", "group", pid, nm, text)
        return
    chat_last_ms[pid] = now
    _push_chat("all", pid, nm, text)
    for p in multiplayer.get_peers():
        rpc_id(int(p), "s2c_chat", "all", pid, nm, text)


@rpc("any_peer", "call_remote", "reliable")
func c2s_chat(channel: String, text: String) -> void:
    if net_mode != "host":
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_chat"):
        return
    if channel != "all" and channel != "group":
        return
    _host_chat(sender, channel, text)


@rpc("authority", "call_remote", "reliable")
func s2c_chat(channel: String, pid: int, from_name: String, text: String) -> void:
    if net_mode != "join":
        return
    if channel != "all" and channel != "group":
        return
    _push_chat(channel, pid, from_name, sanitize_chat_text(text))


func open_chat() -> void:
    if chat_win == null or chat_win.is_open():
        return
    if group_win != null and group_win.visible:
        group_win.close()
    if trade_win != null and trade_win.visible:
        trade_win.close()
    if quest_log_win != null and quest_log_win.visible:
        quest_log_win.close()
    chat_win.open_input()
    cue_play("ventana_abrir")


func group_max() -> int:
    return GROUP_MAX


# ---------- grupos: autoridad en el anfitrión y espejo en el cliente ----------

func _host_pid_exists(pid: int) -> bool:
    if pid == 1:
        return not dedicated
    return pid > 1 and peer_vitals.has(pid) and multiplayer.get_peers().has(pid)


func _notify_pid(pid: int, text: String, color: Color = Color("f2e6c8"), secs: float = 2.8) -> void:
    if pid == 1:
        notify(text, color, secs)
    elif net_mode == "host" and _host_pid_exists(pid):
        rpc_id(pid, "s2c_notify", text, color, secs)


func _peer_group_id(pid: int) -> int:
    if net_mode == "host":
        return int(peer_group.get(pid, 0))
    if net_mode == "join":
        var pg: Dictionary = group_view.get("peer_group", {})
        return int(pg.get(pid, 0))
    return 0


func my_group_id() -> int:
    return _peer_group_id(local_actor_id())


func _group_leader(gid: int) -> int:
    var gs: Dictionary = groups if net_mode == "host" else group_view.get("groups", {})
    var g: Dictionary = gs.get(gid, {})
    return int(g.get("leader", 0))


func _group_member_pids(gid: int) -> Array:
    var gs: Dictionary = groups if net_mode == "host" else group_view.get("groups", {})
    var g: Dictionary = gs.get(gid, {})
    var ms: Array = g.get("members", [])
    return ms


func _group_name(pid: int) -> String:
    if net_mode == "join":
        var names: Dictionary = group_view.get("names", {})
        if names.has(pid):
            return str(names[pid])
        if remote_actors.has(pid):
            return str(remote_actors[pid].get("name", "Jugador"))
        return "Anfitrión" if pid == 1 else "Jugador"
    if pid == 1:
        return "Servidor" if dedicated else net_name
    if peer_vitals.has(pid):
        return str(peer_vitals[pid].get("name", "Jugador"))
    return "Jugador"


func my_group_members() -> Array:
    var out: Array = []
    if net_mode == "":
        return out
    var gid: int = my_group_id()
    if gid == 0:
        return out
    var leader: int = _group_leader(gid)
    for pid in _group_member_pids(gid):
        out.append({"pid": int(pid), "name": _group_name(int(pid)), "leader": int(pid) == leader})
    return out


# Otros jugadores conectados: pid, nombre y estado respecto a tu grupo (free/same/other).
func group_players() -> Array:
    var out: Array = []
    if net_mode == "":
        return out
    var me: int = local_actor_id()
    var pids: Array = []
    if net_mode == "host":
        if not dedicated:
            pids.append(1)
        for p in multiplayer.get_peers():
            var pid_p := int(p)
            if peer_vitals.has(pid_p) and bool(peer_vitals[pid_p].get("auth", false)):
                pids.append(pid_p)
    else:
        for p in remote_actors.keys():
            pids.append(int(p))
    var my_gid: int = my_group_id()
    for pid in pids:
        if int(pid) == me or out.any(func(e): return int(e["pid"]) == int(pid)):
            continue
        var gid: int = _peer_group_id(int(pid))
        var status := "free"
        if gid != 0:
            status = "same" if gid == my_gid else "other"
        out.append({"pid": int(pid), "name": _group_name(int(pid)), "status": status})
    out.sort_custom(func(a, b): return int(a["pid"]) < int(b["pid"]))
    return out


func group_pending_invite() -> Dictionary:
    if net_mode == "host":
        if not group_invites.has(1):
            return {}
        var inv: Dictionary = group_invites[1]
        if int(inv.get("expires", 0)) <= Time.get_ticks_msec():
            return {}
        var fr := int(inv.get("from", 0))
        if not _host_pid_exists(fr):
            return {}
        return {"from": fr, "name": _group_name(fr)}
    if net_mode == "join":
        var inv2: Dictionary = group_view.get("invite", {})
        if inv2.is_empty():
            return {}
        return {"from": int(inv2.get("from", 0)), "name": str(inv2.get("name", "Jugador"))}
    return {}


# Acción del jugador local: invite (target = pid), accept, decline o leave.
func group_do(action: String, target: int = 0) -> void:
    if net_mode == "":
        notify("Los grupos solo funcionan en red", Color("b8ae94"), 2.2)
        return
    if net_mode == "join":
        rpc_id(1, "c2s_group", action, target)
    else:
        _host_group_action(1, action, target)


@rpc("any_peer", "call_remote", "reliable")
func c2s_group(action: String, target: int) -> void:
    if net_mode != "host":
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_group"):
        return
    _host_group_action(sender, action, target)


func _host_group_state_for(pid: int) -> Dictionary:
    var names := {}
    if not dedicated:
        names[1] = net_name
    for p in multiplayer.get_peers():
        names[int(p)] = chat_name_for(int(p))
    var invite := {}
    var now := Time.get_ticks_msec()
    if group_invites.has(pid):
        var inv: Dictionary = group_invites[pid]
        var fr := int(inv.get("from", 0))
        if int(inv.get("expires", 0)) > now and _host_pid_exists(fr):
            invite = {"from": fr, "name": str(names.get(fr, "Jugador"))}
        else:
            group_invites.erase(pid)
    return {"groups": groups.duplicate(true), "peer_group": peer_group.duplicate(true), "names": names, "invite": invite}


func _host_group_sync() -> void:
    if net_mode != "host":
        return
    var now := Time.get_ticks_msec()
    for t in group_invites.keys():
        var inv: Dictionary = group_invites[t]
        if int(inv.get("expires", 0)) <= now or not _host_pid_exists(int(t)) or not _host_pid_exists(int(inv.get("from", 0))):
            group_invites.erase(t)
    for p in multiplayer.get_peers():
        rpc_id(int(p), "s2c_group", _host_group_state_for(int(p)))


@rpc("authority", "call_remote", "reliable")
func s2c_group(state: Dictionary) -> void:
    if net_mode != "join":
        return
    var prev_inv: Dictionary = group_pending_invite()
    group_view = state
    var inv: Dictionary = group_pending_invite()
    if not inv.is_empty() and (prev_inv.is_empty() or int(prev_inv.get("from", 0)) != int(inv.get("from", 0))):
        notify("Invitación de grupo de %s · pulsa P para responder" % str(inv.get("name", "Jugador")), Color("9ce8ec"), 3.6)


func _host_group_action(pid: int, action: String, target: int) -> void:
    if net_mode != "host" or not _host_pid_exists(pid):
        return
    if action == "invite":
        var t := int(target)
        if t == pid or not _host_pid_exists(t):
            return
        var g_inv: int = _peer_group_id(pid)
        if g_inv != 0 and (groups.get(g_inv, {}).get("members", []) as Array).size() >= GROUP_MAX:
            _notify_pid(pid, "El grupo está lleno", Color("ffb35c"), 2.4)
            return
        if _peer_group_id(t) != 0:
            _notify_pid(pid, "%s ya está en un grupo" % _group_name(t), Color("ffb35c"), 2.4)
            return
        group_invites[t] = {"from": pid, "expires": Time.get_ticks_msec() + GROUP_INVITE_MS}
        _notify_pid(pid, "Invitación de grupo enviada a %s" % _group_name(t), Color("ffd27a"), 2.6)
        if t == 1:
            notify("Invitación de grupo de %s · pulsa P para responder" % _group_name(pid), Color("9ce8ec"), 3.6)
        _host_group_sync()
    elif action == "accept":
        if not group_invites.has(pid):
            _notify_pid(pid, "No tienes invitaciones pendientes", Color("b8ae94"), 2.2)
            return
        var inv: Dictionary = group_invites[pid]
        var inviter := int(inv.get("from", 0))
        group_invites.erase(pid)
        if not _host_pid_exists(inviter):
            _notify_pid(pid, "La invitación ya no es válida", Color("ffb35c"), 2.4)
            _host_group_sync()
            return
        if _peer_group_id(pid) != 0:
            _notify_pid(pid, "Ya estás en un grupo", Color("ffb35c"), 2.4)
            _host_group_sync()
            return
        var gid: int = _peer_group_id(inviter)
        if gid == 0:
            group_seq += 1
            gid = group_seq
            groups[gid] = {"leader": inviter, "members": [inviter]}
            peer_group[inviter] = gid
        var members: Array = groups[gid]["members"]
        if members.size() >= GROUP_MAX:
            _notify_pid(pid, "El grupo está lleno", Color("ffb35c"), 2.4)
            _notify_pid(inviter, "El grupo está lleno", Color("ffb35c"), 2.4)
            _host_group_sync()
            return
        members.append(pid)
        peer_group[pid] = gid
        _notify_pid(pid, "Te has unido al grupo", Color("9ce8ec"), 2.8)
        for m in members:
            if int(m) != pid:
                _notify_pid(int(m), "%s se ha unido al grupo" % _group_name(pid), Color("9ce8ec"), 2.8)
        _host_group_sync()
    elif action == "decline":
        if group_invites.has(pid):
            var inviter2 := int(group_invites[pid].get("from", 0))
            group_invites.erase(pid)
            if _host_pid_exists(inviter2):
                _notify_pid(inviter2, "%s ha rechazado la invitación" % _group_name(pid), Color("b8ae94"), 2.4)
            _notify_pid(pid, "Invitación rechazada", Color("b8ae94"), 2.2)
            _host_group_sync()
    elif action == "leave":
        if _peer_group_id(pid) != 0:
            _host_group_remove(pid)
            _host_group_sync()


# Saca a pid de su grupo: si queda uno solo se disuelve; si se va el líder, pasa al siguiente.
func _host_group_remove(pid: int, notify_self: bool = true, leaver_name: String = "") -> void:
    var gid: int = _peer_group_id(pid)
    if gid == 0:
        return
    peer_group.erase(pid)
    if not groups.has(gid):
        return
    var g: Dictionary = groups[gid]
    var members: Array = g["members"]
    members.erase(pid)
    var lname: String = leaver_name if leaver_name != "" else _group_name(pid)
    if members.size() <= 1:
        for m in members:
            peer_group.erase(int(m))
            _notify_pid(int(m), "El grupo se ha disuelto", Color("b8ae94"), 2.6)
        groups.erase(gid)
        if notify_self:
            _notify_pid(pid, "Has salido del grupo", Color("b8ae94"), 2.4)
    else:
        if int(g["leader"]) == pid:
            g["leader"] = int(members[0])
            _notify_pid(int(g["leader"]), "Ahora lideras el grupo", Color("ffd27a"), 2.6)
        for m in members:
            _notify_pid(int(m), "%s ha salido del grupo" % lname, Color("b8ae94"), 2.6)
        if notify_self:
            _notify_pid(pid, "Has salido del grupo", Color("b8ae94"), 2.4)


func _host_group_forget(pid: int) -> void:
    var lname := _group_name(pid)
    group_invites.erase(pid)
    for t in group_invites.keys():
        if int(group_invites[t].get("from", 0)) == pid:
            group_invites.erase(t)
    if peer_group.has(pid):
        _host_group_remove(pid, false, lname)


# ---------- autenticación en el anfitrión (Fase A) ----------
# El cliente con --user/--pass envía c2s_auth_login con la versión del cliente. El anfitrión
# valida versión, cuenta y contraseña (PBKDF2-HMAC-SHA256 en SQLite vía auth_store.gd),
# aplica bloqueo por intentos, una sesión por cuenta y entrega el perfil acc_<cuenta>.
# RPC permitidos sin sesión: c2s_auth_login, c2s_auth_register, c2s_auth_recover y
# c2s_auth_takeover. El resto exige _auth_ok() o se ignora y se anota en security_log.

func _auth_precheck(sender: int, client_version: String, guest := false) -> bool:
    if net_mode != "host" or sender == 0 or not peer_vitals.has(sender):
        return false
    if client_version != game_version():
        AuthStore.log_event("version_mismatch", 0, _peer_ip(sender), "cliente %s != servidor %s" % [client_version, game_version()])
        _auth_reject(sender, "version_mismatch", "Versión distinta: cliente %s, servidor %s. Actualiza el juego." % [client_version, game_version()], true, {"required_version": game_version()})
        return false
    if not guest and not accounts_enabled():
        _auth_reject(sender, "auth_disabled", "Las cuentas no están activas en este servidor", true)
        return false
    return true

func _auth_reject(sender: int, code: String, message: String, kick := false, data: Dictionary = {}) -> void:
    if not peer_vitals.has(sender):
        return
    rpc_id(sender, "s2c_auth_result", false, code, message, data)
    if kick:
        _schedule_kick(sender, 400)

func _auth_error_data(res: Dictionary) -> Dictionary:
    var out := {}
    if res.has("retry_after"):
        out["retry_after"] = int(res.get("retry_after", 0))
    if str(res.get("username", "")) != "":
        out["username"] = str(res.get("username", ""))
    return out

func _host_clear_session(pid: int) -> void:
    if not peer_vitals.has(pid):
        return
    var v: Dictionary = peer_vitals[pid]
    v["auth"] = false
    v["account_state"] = "closed"
    v["account"] = ""
    v["account_profile"] = ""
    v["account_id"] = 0
    v["character_id"] = 0
    _host_trade_forget(pid)
    _host_group_forget(pid)
    remove_remote(pid)
    rpc("s2c_gone", pid)
    _host_group_sync()

func _auth_complete_guest(sender: int, display_name: String) -> void:
    if net_mode != "host" or not peer_vitals.has(sender):
        return
    var v: Dictionary = peer_vitals[sender]
    var pname := display_name.strip_edges().substr(0, 16)
    if pname == "":
        pname = "Invitado"
    v["name"] = pname
    v["account"] = ""
    v["account_profile"] = ""
    v["account_id"] = 0
    v["character_id"] = 0
    v["auth"] = true
    v["account_state"] = "ok"
    v["stats_ready"] = false
    v["state"] = "ALIVE"
    v["state_t"] = 0.0
    v["protect_t"] = 0.0
    if life != null:
        life.player_names[sender] = pname
    if net_states.has(sender):
        net_states[sender]["name"] = pname
    peer_auth_deadline.erase(sender)
    rpc_id(sender, "s2c_auth_result", true, "guest", "", {"guest": true, "username": "", "display_name": pname, "profile_data": {}})
    _host_begin_session(sender)
    print("INVITADO ", pname, " pid=", sender)


func _auth_complete_login(sender: int, auth_res: Dictionary, display_name: String, takeover := false) -> void:
    var username := str(auth_res.get("username", ""))
    var account_id := int(auth_res.get("account_id", 0))
    if username == "":
        _auth_reject(sender, "bad_credentials", AuthStore.MSG_BAD_CREDENTIALS)
        return
    # Una sola sesión por cuenta.
    var old_pids: Array = []
    for p in peer_vitals.keys():
        var pid := int(p)
        if pid == sender:
            continue
        var pv: Dictionary = peer_vitals[pid]
        if bool(pv.get("auth", false)) and str(pv.get("account_state", "")) == "ok" and str(pv.get("account", "")) == username:
            old_pids.append(pid)
    if not old_pids.is_empty():
        if not takeover:
            AuthStore.log_event("session_duplicate", account_id, _peer_ip(sender), "Cuenta ya conectada: %s" % username)
            _auth_reject(sender, "session_open", "La cuenta ya está conectada en otra sesión.")
            return
        for old_pid in old_pids:
            _host_save_account(int(old_pid))
            AuthStore.log_event("session_takeover", account_id, _peer_ip(int(old_pid)), "Sesión cerrada por nueva conexión de %s" % username)
            rpc_id(int(old_pid), "s2c_auth_result", false, "session_closed", "Tu sesión se cerró porque la cuenta entró desde otra conexión.", {"username": username})
            _host_clear_session(int(old_pid))
            _schedule_kick(int(old_pid), 500)
    var profile_key := "acc_" + username
    var data: Dictionary = SaveGame.read(profile_key)
    var created := bool(auth_res.get("new_account", false)) or data.is_empty()
    if created:
        var pname := display_name.strip_edges().substr(0, 16)
        if pname == "":
            pname = username.substr(0, 16)
        data = _host_account_new_profile(pname)
        SaveGame.write(profile_key, data)
    _host_account_apply(sender, username, profile_key, data, account_id)
    var out_data := {
        "username": username,
        "account_id": account_id,
        "display_name": str(data.get("name", username)),
        "created": created,
        "profile_data": data,
        "recovery_key": str(auth_res.get("recovery_key", "")),
        "legacy_upgrade": bool(auth_res.get("legacy_upgrade", false)),
        "encrypted": net_encrypted,
    }
    peer_auth_deadline.erase(sender)
    rpc_id(sender, "s2c_auth_result", true, "", "", out_data)
    _host_begin_session(sender)
    print("CUENTA ", username, " pid=", sender, " nueva=", created, " takeover=", takeover)

@rpc("any_peer", "call_remote", "reliable")
func c2s_auth_login(username: String, password: String, client_version: String, display_name: String) -> void:
    if net_mode != "host":
        return
    var sender := multiplayer.get_remote_sender_id()
    if username == "" and password == "":
        if not _auth_precheck(sender, client_version, true):
            return
        _auth_complete_guest(sender, display_name)
        return
    if not _auth_precheck(sender, client_version):
        return
    var res: Dictionary = AuthStore.authenticate(username, password, _peer_ip(sender))
    if not bool(res.get("ok", false)):
        _auth_reject(sender, str(res.get("code", "bad_credentials")), str(res.get("error", AuthStore.MSG_BAD_CREDENTIALS)), false, _auth_error_data(res))
        return
    _auth_complete_login(sender, res, display_name, false)

@rpc("any_peer", "call_remote", "reliable")
func c2s_auth_register(username: String, password: String, client_version: String, display_name: String, accept_terms: bool) -> void:
    if net_mode != "host":
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_precheck(sender, client_version):
        return
    var res: Dictionary = AuthStore.register(username, password, _peer_ip(sender), -1, accept_terms)
    if not bool(res.get("ok", false)):
        _auth_reject(sender, str(res.get("code", "bad_credentials")), str(res.get("error", AuthStore.MSG_BAD_CREDENTIALS)), false, _auth_error_data(res))
        return
    res["new_account"] = true
    _auth_complete_login(sender, res, display_name, false)

@rpc("any_peer", "call_remote", "reliable")
func c2s_auth_recover(username: String, recovery_key: String, new_password: String, client_version: String) -> void:
    if net_mode != "host":
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_precheck(sender, client_version):
        return
    var res: Dictionary = AuthStore.recover(username, recovery_key, new_password, _peer_ip(sender))
    if not bool(res.get("ok", false)):
        _auth_reject(sender, str(res.get("code", "bad_recovery")), str(res.get("error", AuthStore.MSG_BAD_RECOVERY)), false, _auth_error_data(res))
        return
    rpc_id(sender, "s2c_auth_result", true, "recovered", "Contraseña actualizada", {"username": str(res.get("username", "")), "recovery_key": str(res.get("recovery_key", ""))})

@rpc("any_peer", "call_remote", "reliable")
func c2s_auth_takeover(username: String, password: String, client_version: String, display_name: String) -> void:
    if net_mode != "host":
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_precheck(sender, client_version):
        return
    var res: Dictionary = AuthStore.authenticate(username, password, _peer_ip(sender))
    if not bool(res.get("ok", false)):
        _auth_reject(sender, str(res.get("code", "bad_credentials")), str(res.get("error", AuthStore.MSG_BAD_CREDENTIALS)), false, _auth_error_data(res))
        return
    _auth_complete_login(sender, res, display_name, true)

@rpc("authority", "call_remote", "reliable")
func s2c_auth_result(ok: bool, code: String, message: String, data: Dictionary) -> void:
    if net_mode != "join":
        return
    if ok:
        if data.has("recovery_key") and not data.has("profile_data"):
            notify("Contraseña actualizada. Nueva clave de recuperación: %s" % str(data.get("recovery_key", "")), Color("9ce8ec"), 6.0)
            print("RECUPERACION ", str(data.get("username", "")), " clave=", str(data.get("recovery_key", "")))
            _sfx_play("take_all", -4.0)
            if login_ui != null:
                login_ui.on_recovered(data)
                net_mode = ""
                account_state = "none"
                auth_ui_flow = false
                pending_auth_action = "login"
                _close_client_peer()
                net_user = ""
                net_pass = ""
                pending_recovery_key = ""
                pending_recover_password = ""
            return
        if bool(data.get("guest", false)):
            auth_register_tried = true
            account_state = "ok"
            account_error_code = ""
            account_error_message = ""
            account_name = ""
            account_id = 0
            var gname := str(data.get("display_name", ""))
            if gname != "":
                net_name = gname.strip_edges().substr(0, 16)
            notify("Sesión invitada: %s" % net_name, Color("9ce8ec"), 3.2)
            refresh(0.0)
            if login_ui != null and login_ui.visible:
                login_ui.on_login_ok(data)
            return
        auth_register_tried = true
        account_state = "ok"
        account_error_code = ""
        account_error_message = ""
        account_name = str(data.get("username", ""))
        account_id = int(data.get("account_id", 0))
        var dname := str(data.get("display_name", ""))
        if dname != "":
            net_name = dname.strip_edges().substr(0, 16)
        var profile = data.get("profile_data", {})
        var applied := false
        if profile is Dictionary and not profile.is_empty():
            applied = SaveGame.apply(profile, combat, quests)
        if applied:
            _apply_save_look(profile.get("look", {}))
            rebuild_look()
            combat.hp = combat.hp_max
            combat.state = Combat.State.ALIVE
        var created := bool(data.get("created", false))
        _sfx_play("take_all", -4.0)
        if created:
            notify("Cuenta creada: %s · %s" % [account_name, net_name], Color("9ce8ec"), 3.4)
        elif applied:
            notify("Sesión iniciada: %s · Nivel %d · %d Aureus" % [account_name, combat.level, combat.aureus], Color("9ce8ec"), 3.4)
        else:
            notify("Sesión iniciada: %s" % account_name, Color("9ce8ec"), 3.2)
        var rk := str(data.get("recovery_key", ""))
        if rk != "":
            print("CLAVE_RECUPERACION cuenta=", account_name, " clave=", rk)
            notify("Clave de recuperación (guárdala): %s" % rk, Color("ffd27a"), 8.0)
        refresh(0.0)
        if login_ui != null:
            login_ui.on_login_ok(data)
        net_pass = ""
        return
    if code == "bad_credentials" and auth_auto_register and not auth_register_tried and net_user != "":
        auth_register_tried = true
        account_state = "pending"
        rpc_id(1, "c2s_auth_register", net_user, net_pass, game_version(), net_name, true)
        return
    if code == "username_taken" and auth_register_tried and account_state == "pending":
        code = "bad_credentials"
        message = AuthStore.MSG_BAD_CREDENTIALS
    account_state = "denied"
    account_error_code = code
    account_error_message = message
    account_error_data = data.duplicate(true)
    _sfx_play("error", -5.0)
    if code == "session_closed":
        notify("Sesión cerrada: %s" % message, Color("ff8a72"), 5.0)
    else:
        notify("Cuenta rechazada: %s" % message, Color("ff8a72"), 5.0)
    print("AUTH_RECHAZADA ", code, " ", message)
    if login_ui != null:
        login_ui.on_auth_denied(code, message, account_error_data)


# ---------- personajes de la cuenta (Fase C) ----------
# RPC protegidos por _auth_ok: listar, crear (máx. 3), borrar y elegir personaje.
# El perfil de juego de cada personaje se guarda en la tabla profiles con la clave char_<id>.

# Sanea una apariencia guardada al formato numérico v1 (acepta el formato antiguo de texto).
func _sanitize_appearance(raw) -> Dictionary:
    return CharacterLooks.sanitize(raw)


func _char_public(row: Dictionary) -> Dictionary:
    var app = {}
    var parsed = JSON.parse_string(str(row.get("appearance_json", "{}")))
    if parsed is Dictionary:
        app = parsed
    var cid := int(row.get("id", 0))
    var unlocks: Array = []
    for u in AuthStore.character_unlocks(cid):
        if u is Dictionary and str(u.get("item_type", "")) == "hair_color":
            unlocks.append({"item_type": "hair_color", "item_id": int(u.get("item_id", -1)), "source": str(u.get("source", ""))})
    var lvl := 1
    var prof: Dictionary = SaveGame.read("char_%d" % cid)
    if not prof.is_empty():
        lvl = clampi(int(prof.get("level", 1)), 1, GameData.max_level())
    return {
        "id": cid,
        "name": str(row.get("name", "")),
        "appearance": _sanitize_appearance(app),
        "level": lvl,
        "intro_seen": int(row.get("intro_seen", 0)),
        "tutorial_state": str(row.get("tutorial_state", "not_started")),
        "tutorial_step": int(row.get("tutorial_step", 0)),
        "last_played": str(row.get("last_played", "")),
        "unlocks": unlocks,
    }


func _char_list_data(account_id: int) -> Dictionary:
    var rows: Array = AuthStore.characters_for_account(account_id)
    var out: Array = []
    for r in rows:
        if r is Dictionary:
            out.append(_char_public(r))
    return {"characters": out, "max": AuthStore.MAX_CHARACTERS_PER_ACCOUNT}


func _char_reply(pid: int, ok: bool, code: String, message := "", data: Dictionary = {}) -> void:
    rpc_id(pid, "s2c_char_result", ok, code, message, data)


@rpc("any_peer", "call_remote", "reliable")
func c2s_char_list() -> void:
    if net_mode != "host":
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_char_list"):
        return
    var v: Dictionary = peer_vitals.get(sender, {})
    _char_reply(sender, true, "list", "", _char_list_data(int(v.get("account_id", 0))))


@rpc("any_peer", "call_remote", "reliable")
func c2s_char_create(cname: String, appearance: Dictionary) -> void:
    if net_mode != "host":
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_char_create"):
        return
    var v: Dictionary = peer_vitals.get(sender, {})
    var aid := int(v.get("account_id", 0))
    # Validación estricta en el anfitrión: rangos y objetos desbloqueados.
    var vals: Dictionary = CharacterLooks.validate_new(appearance)
    if not bool(vals.get("ok", false)):
        var vcode := str(vals.get("code", "invalid_appearance"))
        var vmsg := "Aspecto no válido"
        if vcode == "locked_item":
            vmsg = "Ese objeto aún está bloqueado: se consigue jugando"
        _char_reply(sender, false, vcode, vmsg, {})
        return
    var res: Dictionary = AuthStore.character_create(aid, cname, vals.get("appearance", {}), _peer_ip(sender))
    if not bool(res.get("ok", false)):
        _char_reply(sender, false, str(res.get("code", "db_error")), str(res.get("error", "")), {})
        return
    var data := _char_list_data(aid)
    data["created_id"] = int(res.get("id", 0))
    _char_reply(sender, true, "created", "", data)
    print("PERSONAJE_CREADO ", str(res.get("name", "")), " cuenta=", str(v.get("account", "")))


@rpc("any_peer", "call_remote", "reliable")
func c2s_char_delete(char_id: int) -> void:
    if net_mode != "host":
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_char_delete"):
        return
    var v: Dictionary = peer_vitals.get(sender, {})
    var aid := int(v.get("account_id", 0))
    if not AuthStore.character_delete(aid, char_id):
        _char_reply(sender, false, "not_found", "", {})
        return
    _char_reply(sender, true, "deleted", "", _char_list_data(aid))


@rpc("any_peer", "call_remote", "reliable")
func c2s_char_select(char_id: int) -> void:
    if net_mode != "host":
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_char_select"):
        return
    var v: Dictionary = peer_vitals.get(sender, {})
    var aid := int(v.get("account_id", 0))
    var row: Dictionary = AuthStore.character_find(aid, char_id)
    if row.is_empty():
        _char_reply(sender, false, "not_found", "", {})
        return
    var cname := str(row.get("name", ""))
    var parsed = JSON.parse_string(str(row.get("appearance_json", "{}")))
    var app := _sanitize_appearance(parsed)
    var profile_key := "char_%d" % char_id
    var data: Dictionary = SaveGame.read(profile_key)
    if data.is_empty():
        data = _host_account_new_profile(cname)
    data["name"] = cname
    data["look"] = CharacterLooks.to_look(app)
    _host_account_apply(sender, str(v.get("account", "")), profile_key, data, aid, char_id)
    AuthStore.character_touch(aid, char_id)
    # Fase E: un personaje que aún no empezó el tutorial lo empieza al elegirse.
    if str(row.get("tutorial_state", "not_started")) == "not_started":
        if AuthStore.character_set_tutorial(char_id, "in_progress", 0):
            row["tutorial_state"] = "in_progress"
            row["tutorial_step"] = 0
    v["tutorial_state"] = str(row.get("tutorial_state", "not_started"))
    v["tutorial_step"] = maxi(0, int(row.get("tutorial_step", 0)))
    AuthStore.log_event("character_selected", aid, _peer_ip(sender), "Personaje: %s" % cname)
    _char_reply(sender, true, "selected", "", {"character": _char_public(row), "profile_data": data})
    _host_begin_session(sender)
    print("PERSONAJE ", cname, " cuenta=", str(v.get("account", "")), " pid=", sender)


@rpc("any_peer", "call_remote", "reliable")
func c2s_char_intro_seen(char_id: int) -> void:
    if net_mode != "host":
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_char_intro_seen"):
        return
    var v: Dictionary = peer_vitals.get(sender, {})
    # Cada cliente solo puede marcar la introducción de su propio personaje.
    if int(v.get("account_id", 0)) <= 0 or int(v.get("character_id", 0)) != char_id:
        return
    if AuthStore.character_set_intro_seen(char_id):
        AuthStore.log_event("intro_seen", int(v.get("account_id", 0)), _peer_ip(sender), "Personaje: %s" % str(v.get("name", "")))
        print("INTRO_VISTA ", str(v.get("name", "")), " cuenta=", str(v.get("account", "")), " pid=", sender)


@rpc("any_peer", "call_remote", "reliable")
func c2s_char_tutorial(char_id: int, state: String, step: int) -> void:
    if net_mode != "host":
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_char_tutorial"):
        return
    var v: Dictionary = peer_vitals.get(sender, {})
    # Cada cliente solo puede guardar el tutorial de su personaje activo, sin retroceder.
    if int(v.get("account_id", 0)) <= 0 or int(v.get("character_id", 0)) != char_id:
        return
    if state != "in_progress" and state != "done":
        return
    if str(v.get("tutorial_state", "")) == "done":
        return
    var cur_step := clampi(int(v.get("tutorial_step", 0)), 0, TUTORIAL_STEP_COUNT)
    var new_step := clampi(step, 0, TUTORIAL_STEP_COUNT)
    if new_step < cur_step:
        return
    if state == "in_progress" and new_step >= TUTORIAL_STEP_COUNT:
        state = "done"
    if not AuthStore.character_set_tutorial(char_id, state, new_step):
        return
    v["tutorial_state"] = state
    v["tutorial_step"] = new_step
    AuthStore.log_event("tutorial", int(v.get("account_id", 0)), _peer_ip(sender), "Personaje: %s · %s (paso %d)" % [str(v.get("name", "")), state, new_step])
    print("TUTORIAL ", str(v.get("name", "")), " estado=", state, " paso=", new_step, " cuenta=", str(v.get("account", "")), " pid=", sender)


@rpc("authority", "call_remote", "reliable")
func s2c_char_result(ok: bool, code: String, message: String, data: Dictionary) -> void:
    if net_mode != "join":
        return
    if ok and code == "selected":
        var c: Dictionary = data.get("character", {})
        var profile = data.get("profile_data", {})
        if profile is Dictionary and not profile.is_empty():
            if SaveGame.apply(profile, combat, quests):
                _apply_save_look(profile.get("look", {}))
                rebuild_look()
                combat.hp = combat.hp_max
                combat.state = Combat.State.ALIVE
        character_id = int(c.get("id", 0))
        character_hair_unlocks.clear()
        barber_pending = false
        var raw_ul = c.get("unlocks", [])
        if raw_ul is Array:
            for u in raw_ul:
                if u is Dictionary and str(u.get("item_type", "")) == "hair_color":
                    var uid := int(u.get("item_id", -1))
                    if uid >= CharacterLooks.NATURAL_HAIR_COLORS and uid < CharacterLooks.HAIR_COLORS.size() and not character_hair_unlocks.has(uid):
                        character_hair_unlocks.append(uid)
        tutorial_begin(str(c.get("tutorial_state", "done")), int(c.get("tutorial_step", 0)))
        if tutorial_active() and tutorial_step == 0:
            tutorial_tour_open()
        var cname := str(c.get("name", "")).strip_edges().substr(0, 16)
        if cname != "":
            net_name = cname
        refresh(0.0)
        if login_ui != null:
            login_ui.on_char_result(true, "selected", "", {"character": c})
        net_pass = ""
        return
    if login_ui != null:
        login_ui.on_char_result(ok, code, message, data)


# ---------- barbero (Tilda): desbloqueo de colores de fantasía ----------
# En cuentas el anfitrión valida cercanía y saldo, cobra 50 Aureus y guarda el desbloqueo
# con AuthStore.character_grant_unlock(..., "barber"). En local/sin cuenta se cobra y se
# guarda en profile_unlocks del perfil.

@rpc("any_peer", "call_remote", "reliable")
func c2s_barber_unlock(item_id: int) -> void:
    if net_mode != "host":
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_barber_unlock"):
        return
    var res: Dictionary = _host_barber_unlock(sender, item_id)
    rpc_id(sender, "s2c_barber_result", bool(res.get("ok", false)), str(res.get("code", "")), item_id)


# Devuelve {ok, code}: unlocked / already / no_aureus / too_far / no_character /
# invalid_item / not_ready / db_error.
func _host_barber_unlock(sender: int, item_id: int) -> Dictionary:
    if not peer_vitals.has(sender):
        return {"ok": false, "code": "not_ready"}
    var v: Dictionary = peer_vitals[sender]
    var cid := int(v.get("character_id", 0))
    var aid := int(v.get("account_id", 0))
    if cid <= 0 or aid <= 0:
        return {"ok": false, "code": "no_character"}
    if item_id < CharacterLooks.NATURAL_HAIR_COLORS or item_id >= CharacterLooks.HAIR_COLORS.size():
        return {"ok": false, "code": "invalid_item"}
    if AuthStore.character_find(aid, cid).is_empty():
        return {"ok": false, "code": "no_character"}
    var st: Dictionary = net_states.get(sender, {})
    if st.is_empty():
        return {"ok": false, "code": "not_ready"}
    var pos: Vector3 = st.get("pos", Vector3.ZERO)
    if Vector2(pos.x - BARBER_POS.x, pos.z - BARBER_POS.y).length() > 5.0:
        return {"ok": false, "code": "too_far"}
    if AuthStore.character_has_unlock(cid, "hair_color", item_id):
        return {"ok": true, "code": "already"}
    var cost := barber_cost()
    var w: Dictionary = v.get("wallet", {})
    if int(w.get("balance", 0)) < cost:
        return {"ok": false, "code": "no_aureus"}
    if not AuthStore.character_grant_unlock(cid, "hair_color", item_id, "barber"):
        return {"ok": false, "code": "db_error"}
    w["balance"] = int(w.get("balance", 0)) - cost
    w["spent"] = int(w.get("spent", 0)) + cost
    v["wallet"] = w
    AuthStore.log_event("barber_unlock", aid, _peer_ip(sender), "Personaje: %s · color %d (-%d Aureus)" % [str(v.get("name", "")), item_id, cost])
    rpc_id(sender, "s2c_wallet", int(w["balance"]), int(w.get("earned", 0)), int(w.get("spent", 0)))
    return {"ok": true, "code": "unlocked"}


@rpc("authority", "call_remote", "reliable")
func s2c_barber_result(ok: bool, code: String, item_id: int) -> void:
    if net_mode != "join":
        return
    barber_pending = false
    if ok:
        if not character_hair_unlocks.has(item_id):
            character_hair_unlocks.append(item_id)
        var cname := _barber_color_name(item_id)
        if pick_look_value("hair_color", item_id):
            if code == "unlocked":
                cue_play("monedas_pagar")
                notify(Texts.t("barber.unlocked", {"color": cname, "cost": barber_cost()}), Color("ffd27a"), 3.2)
            else:
                notify(Texts.t("barber.already"), Color("f4d696"), 2.4)
        if talk_npc_id == BARBER_NPC_ID and npc_win != null and npc_win.visible:
            _show_barber_dialogue("barber_bought:%d" % item_id if code == "unlocked" else "barber_worn:%d" % item_id)
        refresh(0.0)
        return
    var msg := Texts.t("barber.fail")
    match code:
        "no_aureus":
            var have := int(combat.aureus) if combat != null else 0
            msg = Texts.t("barber.no_aureus", {"color": _barber_color_name(item_id), "cost": barber_cost(), "have": have})
        "too_far":
            msg = Texts.t("barber.too_far")
        "no_character":
            msg = Texts.t("barber.no_character")
    _sfx_play("error", -5.0)
    notify(msg, Color("ff8a72"), 2.8)
    if talk_npc_id == BARBER_NPC_ID and npc_win != null and npc_win.visible:
        _show_barber_dialogue("greet")
    refresh(0.0)


func _host_account_new_profile(pname: String) -> Dictionary:
    var inv: Array = []
    for e in Combat.START_ITEMS:
        inv.append({"id": str(e[0]), "qty": int(e[1])})
    return {
        "version": SaveGame.VERSION,
        "name": pname.strip_edges().substr(0, 16),
        "saved_at": Time.get_datetime_string_from_system(false, true),
        "level": 1, "xp": 0, "kills": 0,
        "aureus": maxi(0, int(GameData.economy().get("starting_aureus", 0))), "aureus_earned": 0, "aureus_spent": 0,
        "inventory": inv,
        "equipped": {"armadura": "ropa_viaje", "mano_derecha": "espada_hierro", "botas": "botas_viaje"},
        "look": {},
        "quests": {},
    }


# Aplica un perfil guardado al estado autoritativo del cliente en el anfitrión.
func _host_account_apply(pid: int, slug: String, profile_key: String, data: Dictionary, account_id: int = 0, character_id: int = 0) -> void:
    if not peer_vitals.has(pid):
        return
    var v: Dictionary = peer_vitals[pid]
    var pname := str(data.get("name", ""))
    if pname.strip_edges() == "":
        pname = str(v.get("name", "Invitado"))
    v["name"] = pname.strip_edges().substr(0, 16)
    v["account"] = slug
    v["account_profile"] = profile_key
    v["account_id"] = account_id
    v["character_id"] = character_id
    v["tutorial_state"] = "none"
    v["tutorial_step"] = 0
    v["auth"] = true
    v["account_state"] = "ok"
    v["stats_ready"] = false
    v["state"] = "ALIVE"
    v["state_t"] = 0.0
    v["protect_t"] = 0.0
    v["hp"] = Combat.BASE_HP
    v["hp_max"] = Combat.BASE_HP
    var bal := maxi(0, int(data.get("aureus", 0)))
    v["wallet"] = {"balance": bal, "earned": maxi(0, int(data.get("aureus_earned", bal))), "spent": maxi(0, int(data.get("aureus_spent", 0)))}
    progress_remote[pid] = {
        "level": clampi(int(data.get("level", 1)), 1, GameData.max_level()),
        "xp": maxi(0, int(data.get("xp", 0))),
        "kills": maxi(0, int(data.get("kills", 0))),
    }
    var bag := {}
    var raw_inv = data.get("inventory", [])
    if raw_inv is Array:
        for e in raw_inv:
            if not (e is Dictionary):
                continue
            var iid := str(e.get("id", ""))
            if not Combat.ITEMS.has(iid):
                continue
            var q := int(e.get("qty", 0))
            if q <= 0:
                continue
            bag[iid] = mini(99 * Combat.INVENTORY_CAPACITY, int(bag.get(iid, 0)) + q)
    remote_bags[pid] = bag
    var eq_raw = data.get("equipped", {})
    var eq := {}
    if eq_raw is Dictionary:
        for s in Combat.SLOTS:
            var eid := str(eq_raw.get(s, ""))
            if eid != "" and Combat.ITEMS.has(eid):
                eq[s] = eid
    v["equipped"] = eq
    quests_remote[pid] = SaveGame._sanitize_quests(data.get("quests", {}))
    if life != null:
        life.player_names[pid] = str(v["name"])
    if net_states.has(pid):
        net_states[pid]["name"] = str(v["name"])
    if remote_actors.has(pid):
        remote_actors[pid]["name"] = str(v["name"])
        _refresh_remote_label(remote_actors[pid])
    if trade_of.has(pid):
        _host_trade_cancel(int(trade_of[pid]), 0, false, "la cuenta se volvió a identificar")


func _host_account_profile_data(pid: int) -> Dictionary:
    var v: Dictionary = peer_vitals.get(pid, {})
    if v.is_empty():
        return {}
    var prog: Dictionary = progress_remote.get(pid, {"level": 1, "xp": 0, "kills": 0})
    var bag: Dictionary = remote_bags.get(pid, {})
    var inv: Array = []
    var ids: Array = bag.keys()
    ids.sort()
    for iid in ids:
        var q := int(bag[iid])
        if q <= 0 or not Combat.ITEMS.has(str(iid)):
            continue
        # El saneado de perfiles limita cada entrada a una pila: dividir en entradas.
        var smax := maxi(1, int(Combat.ITEMS[str(iid)].get("stack", 1)))
        while q > 0:
            var take := mini(smax, q)
            inv.append({"id": str(iid), "qty": take})
            q -= take
    var w: Dictionary = v.get("wallet", {})
    var eq_in = v.get("equipped", {})
    var eq := {}
    if eq_in is Dictionary:
        for s in Combat.SLOTS:
            var eid := str(eq_in.get(s, ""))
            if eid != "" and Combat.ITEMS.has(eid):
                eq[s] = eid
    return {
        "version": SaveGame.VERSION,
        "name": str(v.get("name", "")),
        "saved_at": Time.get_datetime_string_from_system(false, true),
        "level": int(prog.get("level", 1)),
        "xp": int(prog.get("xp", 0)),
        "kills": int(prog.get("kills", 0)),
        "aureus": int(w.get("balance", 0)),
        "aureus_earned": int(w.get("earned", 0)),
        "aureus_spent": int(w.get("spent", 0)),
        "inventory": inv,
        "equipped": eq,
        "look": look_from_code(str(net_states.get(pid, {}).get("look", ""))),
        "quests": (quests_remote.get(pid, {}) as Dictionary).duplicate(true),
    }


func _host_save_account(pid: int) -> bool:
    if net_mode != "host" or pid == 1 or not accounts_enabled():
        return false
    var v: Dictionary = peer_vitals.get(pid, {})
    if v.is_empty() or str(v.get("account", "")) == "" or str(v.get("account_state", "")) != "ok":
        return false
    var profile_key := str(v.get("account_profile", ""))
    if profile_key == "":
        return false
    var data := _host_account_profile_data(pid)
    if data.is_empty():
        return false
    return SaveGame.write(profile_key, data)


func _host_save_accounts() -> void:
    if net_mode != "host":
        return
    for p in peer_vitals.keys():
        if int(p) != 1:
            _host_save_account(int(p))


# ---------- comercio seguro entre jugadores (Fase 5) ----------
# Autoridad en el anfitrión: invitación con caducidad, oferta de objetos y Aureus por lado,
# confirmación de ambos y ejecución atómica con revalidación final (sin duplicar objetos).

func bag_slots_needed(counts: Dictionary) -> int:
    var slots := 0
    for id in counts.keys():
        var q := int(counts[id])
        if q <= 0 or not Combat.ITEMS.has(str(id)):
            continue
        var smax := maxi(1, int(Combat.ITEMS[str(id)].get("stack", 1)))
        slots += int(ceil(float(q) / float(smax)))
    return slots


func trade_bag_entries() -> Array:
    var counts := {}
    if combat != null:
        for e in combat.bag_entries():
            var id := str(e["id"])
            counts[id] = int(counts.get(id, 0)) + int(e["qty"])
    var ids: Array = counts.keys()
    ids.sort()
    var out: Array = []
    for id in ids:
        out.append({"id": str(id), "qty": int(counts[id])})
    return out


# Otros jugadores conectados con su distancia al jugador local (para abrir comercio con I).
func trade_players_near() -> Array:
    var out: Array = []
    if net_mode == "":
        return out
    var me := local_actor_id()
    for pl in group_players():
        var pid := int(pl["pid"])
        if pid == me:
            continue
        var pos := Vector3.INF
        if net_mode == "host":
            if pid == 1:
                pos = point
            else:
                pos = net_states.get(pid, {}).get("pos", Vector3.INF)
        elif remote_actors.has(pid):
            pos = remote_actors[pid]["pos"]
        if not is_finite(pos.x):
            continue
        var d := Vector2(pos.x - point.x, pos.z - point.z).length()
        out.append({"pid": pid, "name": str(pl["name"]), "dist": d, "near": d <= TRADE_REACH})
    out.sort_custom(func(a, b): return float(a["dist"]) < float(b["dist"]))
    return out


func nearest_trade_player() -> int:
    var pls := trade_players_near()
    if pls.is_empty() or float(pls[0]["dist"]) > TRADE_REACH:
        return 0
    return int(pls[0]["pid"])


func open_trade_window() -> void:
    if trade_win == null:
        return
    if quest_log_win != null and quest_log_win.visible:
        quest_log_win.close()
    if net_mode == "":
        notify("El comercio solo funciona en red", Color("b8ae94"), 2.2)
        return
    if not player_can_act():
        return
    var st := trade_state()
    if str(st.get("state", "none")) == "none":
        var target := nearest_trade_player()
        if target == 0:
            _sfx_play("error", -5.0)
            notify("No hay ningún jugador cerca para comerciar", Color("b8ae94"), 2.4)
            return
        close_loot()
        close_talk()
        if win != null and win.visible:
            win.close()
            equip_open = false
        if group_win != null and group_win.visible:
            group_win.close()
        trade_do("request", {"target": target})
        return
    close_loot()
    close_talk()
    if win != null and win.visible:
        win.close()
        equip_open = false
    if group_win != null and group_win.visible:
        group_win.close()
    trade_win.open()
    cue_play("ventana_abrir")
    refresh(0.0)


func close_trade_window() -> void:
    if trade_win != null and trade_win.visible:
        cue_play("ventana_cerrar")
    if trade_win != null and trade_win.visible:
        trade_win.close()
        refresh(0.0)


func _close_trade_window() -> void:
    if trade_win != null and trade_win.visible:
        cue_play("ventana_cerrar")
    if trade_win != null and trade_win.visible:
        trade_win.close()


func toggle_trade_window() -> void:
    if trade_win == null:
        return
    if trade_win.visible:
        close_trade_window()
        return
    open_trade_window()


func abort_local_trade() -> void:
    var st := trade_state()
    if str(st.get("state", "none")) == "open":
        trade_do("cancel")
    _close_trade_window()


func trade_state() -> Dictionary:
    if net_mode == "host":
        return _host_trade_view_for(1)
    if net_mode == "join":
        if trade_view.is_empty():
            return {"state": "none"}
        return trade_view
    return {"state": "none"}


func trade_do(action: String, payload: Dictionary = {}) -> void:
    if net_mode == "":
        notify("El comercio solo funciona en red", Color("b8ae94"), 2.2)
        return
    if net_mode == "join":
        rpc_id(1, "c2s_trade", action, payload)
    else:
        _host_trade_action(1, action, payload)


@rpc("any_peer", "call_remote", "reliable")
func c2s_trade(action: String, payload: Dictionary) -> void:
    if net_mode != "host":
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_trade"):
        return
    _host_trade_action(sender, action, payload)


@rpc("authority", "call_remote", "reliable")
func s2c_trade(view: Dictionary) -> void:
    if net_mode != "join":
        return
    var prev_state := str(trade_view.get("state", "none"))
    var prev_from := int(trade_view.get("from", 0))
    trade_view = view
    var st := str(view.get("state", "none"))
    if st == "invite" and (prev_state != "invite" or prev_from != int(view.get("from", 0))):
        notify("Oferta de intercambio de %s · pulsa I para responder" % str(view.get("name", "Jugador")), Color("9ce8ec"), 3.4)
        _sfx_play("loot_open", -4.0)
    if st == "open" and prev_state != "open":
        if trade_win != null and not trade_win.visible and player_can_act():
            close_loot()
            close_talk()
            trade_win.open()
            cue_play("ventana_abrir")
    if st == "none" and prev_state != "none":
        _close_trade_window()


func _host_pos_of(pid: int) -> Vector3:
    if pid == 1:
        return point
    var st: Dictionary = net_states.get(pid, {})
    return st.get("pos", Vector3.INF)


func _host_trade_dist(a: int, b: int) -> float:
    var pa := _host_pos_of(a)
    var pb := _host_pos_of(b)
    if not (is_finite(pa.x) and is_finite(pb.x)):
        return INF
    return Vector2(pa.x - pb.x, pa.z - pb.z).length()


func _host_peer_alive(pid: int) -> bool:
    if pid == 1:
        return combat != null and combat.state == Combat.State.ALIVE
    if not peer_vitals.has(pid):
        return false
    return str(peer_vitals[pid].get("state", "DEAD")) == "ALIVE"


# Objetos comerciables = mochila autoritativa sin los objetos equipados.
func _host_equipped_count(pid: int, item_id: String) -> int:
    var eq = peer_vitals.get(pid, {}).get("equipped", {})
    if not (eq is Dictionary):
        return 0
    var n := 0
    for s in Combat.SLOTS:
        if str(eq.get(s, "")) == item_id:
            n += 1
    return n


func _host_item_count(pid: int, item_id: String) -> int:
    if pid == 1:
        if combat == null:
            return 0
        var n := 0
        for e in combat.bag_entries():
            if str(e["id"]) == item_id:
                n += int(e["qty"])
        return n
    var have := int(remote_bags.get(pid, {}).get(item_id, 0))
    return maxi(0, have - _host_equipped_count(pid, item_id))


func _host_bag_counts(pid: int) -> Dictionary:
    var counts := {}
    if pid == 1:
        if combat != null:
            for e in combat.bag_entries():
                var id := str(e["id"])
                counts[id] = int(counts.get(id, 0)) + int(e["qty"])
        return counts
    var bag: Dictionary = remote_bags.get(pid, {})
    for k in bag.keys():
        var q := int(bag[k])
        if q > 0:
            counts[str(k)] = q
    var eq = peer_vitals.get(pid, {}).get("equipped", {})
    if eq is Dictionary:
        for s in Combat.SLOTS:
            var eid := str(eq.get(s, ""))
            if eid != "" and counts.has(eid):
                counts[eid] = maxi(0, int(counts[eid]) - 1)
                if int(counts[eid]) <= 0:
                    counts.erase(eid)
    return counts


func _host_gold(pid: int) -> int:
    if pid == 1:
        return int(combat.aureus) if combat != null else 0
    return int(peer_vitals.get(pid, {}).get("wallet", {}).get("balance", 0))


func _remote_bag_remove(pid: int, item_id: String, qty: int) -> void:
    if qty <= 0 or not remote_bags.has(pid):
        return
    var bag: Dictionary = remote_bags[pid]
    var left := int(bag.get(item_id, 0)) - qty
    if left > 0:
        bag[item_id] = left
    else:
        bag.erase(item_id)


func _trade_side(t: Dictionary, pid: int) -> String:
    return "a" if int(t["a"]) == pid else "b"


func _trade_offer_valid(pid: int, offer: Dictionary) -> String:
    var items: Dictionary = offer.get("items", {})
    if items.size() > TRADE_OFFER_TYPES:
        return "demasiados objetos distintos en la oferta"
    for iid in items.keys():
        var key := str(iid)
        var q := int(items[iid])
        if q <= 0 or key == "aureus" or not Combat.ITEMS.has(key):
            return "la oferta tiene un objeto no válido"
        if _host_item_count(pid, key) < q:
            return "no tienes %s suficientes" % str(Combat.ITEMS[key].get("name", key)) if pid == 1 else "no tienes ese objeto en la mochila"
    var gold := int(offer.get("gold", 0))
    if gold < 0:
        return "Aureus no válidos"
    if _host_gold(pid) < gold:
        return "no tienes Aureus suficientes"
    return ""


func _host_trade_view_for(pid: int) -> Dictionary:
    var now := Time.get_ticks_msec()
    if trade_invites.has(pid):
        var inv: Dictionary = trade_invites[pid]
        var fr := int(inv.get("from", 0))
        if int(inv.get("expires", 0)) <= now or not _host_pid_exists(fr):
            trade_invites.erase(pid)
        else:
            return {"state": "invite", "from": fr, "name": _group_name(fr)}
    if trade_of.has(pid):
        var tid := int(trade_of[pid])
        var t: Dictionary = trades.get(tid, {})
        if t.is_empty():
            trade_of.erase(pid)
        else:
            var side := _trade_side(t, pid)
            var os := "b" if side == "a" else "a"
            var other := int(t["b"]) if side == "a" else int(t["a"])
            return {
                "state": "open", "tid": tid, "me": pid, "other_pid": other, "other_name": _group_name(other),
                "my_offer": (t["offer_" + side] as Dictionary).duplicate(true),
                "their_offer": (t["offer_" + os] as Dictionary).duplicate(true),
                "my_confirm": bool(t["confirm_" + side]),
                "their_confirm": bool(t["confirm_" + os]),
            }
    return {"state": "none"}


func _host_trade_sync_pid(pid: int) -> void:
    if pid == 1 or net_mode != "host":
        return
    if _host_pid_exists(pid):
        rpc_id(pid, "s2c_trade", _host_trade_view_for(pid))


func _host_trade_sync_pair(t: Dictionary) -> void:
    _host_trade_sync_pid(int(t["a"]))
    _host_trade_sync_pid(int(t["b"]))


func _host_trade_action(pid: int, action: String, payload: Dictionary) -> void:
    if net_mode != "host" or not _host_pid_exists(pid):
        return
    if action == "request":
        _host_trade_request(pid, int(payload.get("target", 0)))
    elif action == "accept":
        _host_trade_accept(pid, int(payload.get("from", 0)))
    elif action == "decline":
        _host_trade_decline(pid, int(payload.get("from", 0)))
    elif action == "offer_item":
        _host_trade_offer_item(pid, str(payload.get("item_id", "")), int(payload.get("delta", 0)))
    elif action == "offer_gold":
        _host_trade_offer_gold(pid, int(payload.get("delta", 0)))
    elif action == "confirm":
        _host_trade_set_confirm(pid, bool(payload.get("value", true)))
    elif action == "cancel":
        if trade_of.has(pid):
            _host_trade_cancel(int(trade_of[pid]), pid, true)


func _host_trade_request(pid: int, target: int) -> void:
    if target == 0 or target == pid or not _host_pid_exists(target):
        _notify_pid(pid, "Ese jugador no está disponible", Color("ffb35c"), 2.4)
        return
    if trade_of.has(pid):
        _notify_pid(pid, "Ya estás en un intercambio", Color("ffb35c"), 2.4)
        return
    if trade_of.has(target):
        _notify_pid(pid, "%s ya está en un intercambio" % _group_name(target), Color("ffb35c"), 2.4)
        return
    if not _host_peer_alive(pid) or not _host_peer_alive(target):
        _notify_pid(pid, "No se puede comerciar ahora", Color("ffb35c"), 2.4)
        return
    if _host_trade_dist(pid, target) > TRADE_REACH:
        _notify_pid(pid, "Estás demasiado lejos para comerciar", Color("b8ae94"), 2.4)
        return
    trade_invites[target] = {"from": pid, "expires": Time.get_ticks_msec() + TRADE_INVITE_MS}
    _notify_pid(pid, "Oferta de intercambio enviada a %s" % _group_name(target), Color("ffd27a"), 2.6)
    _notify_pid(target, "Oferta de intercambio de %s · pulsa I para responder" % _group_name(pid), Color("9ce8ec"), 3.4)
    _host_trade_sync_pid(target)


func _host_trade_accept(pid: int, from_pid: int) -> void:
    if not trade_invites.has(pid):
        _notify_pid(pid, "No tienes ofertas de intercambio", Color("b8ae94"), 2.2)
        return
    var inv: Dictionary = trade_invites[pid]
    var fr := int(inv.get("from", 0))
    if from_pid != 0 and from_pid != fr:
        return
    trade_invites.erase(pid)
    if not _host_pid_exists(fr) or int(inv.get("expires", 0)) <= Time.get_ticks_msec():
        _notify_pid(pid, "La oferta ya no es válida", Color("ffb35c"), 2.4)
        _host_trade_sync_pid(pid)
        return
    if trade_of.has(pid) or trade_of.has(fr):
        _notify_pid(pid, "Ya hay un intercambio en curso", Color("ffb35c"), 2.4)
        _host_trade_sync_pid(pid)
        return
    if not _host_peer_alive(pid) or not _host_peer_alive(fr):
        _notify_pid(pid, "No se puede comerciar ahora", Color("ffb35c"), 2.4)
        _host_trade_sync_pid(pid)
        return
    if _host_trade_dist(pid, fr) > TRADE_REACH + 0.5:
        _notify_pid(pid, "Estás demasiado lejos para comerciar", Color("b8ae94"), 2.4)
        _notify_pid(fr, "%s ya no está cerca para comerciar" % _group_name(pid), Color("b8ae94"), 2.4)
        _host_trade_sync_pid(pid)
        _host_trade_sync_pid(fr)
        return
    trade_seq += 1
    var tid := trade_seq
    var t := {
        "id": tid, "a": fr, "b": pid,
        "offer_a": {"items": {}, "gold": 0}, "offer_b": {"items": {}, "gold": 0},
        "confirm_a": false, "confirm_b": false, "opened": Time.get_ticks_msec(),
    }
    trades[tid] = t
    trade_of[fr] = tid
    trade_of[pid] = tid
    _notify_pid(fr, "Intercambio iniciado con %s" % _group_name(pid), Color("9ce8ec"), 2.8)
    _notify_pid(pid, "Intercambio iniciado con %s" % _group_name(fr), Color("9ce8ec"), 2.8)
    if (fr == 1 or pid == 1) and trade_win != null and not trade_win.visible and player_can_act():
        trade_win.open()
        cue_play("ventana_abrir")
    _host_trade_sync_pair(t)


func _host_trade_decline(pid: int, from_pid: int) -> void:
    if not trade_invites.has(pid):
        return
    var fr := int(trade_invites[pid].get("from", 0))
    if from_pid != 0 and from_pid != fr:
        return
    trade_invites.erase(pid)
    _notify_pid(pid, "Oferta de intercambio rechazada", Color("b8ae94"), 2.2)
    if _host_pid_exists(fr):
        _notify_pid(fr, "%s ha rechazado el intercambio" % _group_name(pid), Color("b8ae94"), 2.6)
    _host_trade_sync_pid(pid)


func _trade_for_pid(pid: int) -> Dictionary:
    if not trade_of.has(pid):
        return {}
    var t: Dictionary = trades.get(int(trade_of[pid]), {})
    return t


func _host_trade_offer_item(pid: int, item_id: String, delta: int) -> void:
    var t := _trade_for_pid(pid)
    if t.is_empty() or delta == 0 or item_id == "aureus" or not Combat.ITEMS.has(item_id):
        return
    var side := _trade_side(t, pid)
    var offer: Dictionary = t["offer_" + side]
    var items: Dictionary = offer["items"]
    var cur := int(items.get(item_id, 0))
    var new_q := cur + delta
    if new_q < 0:
        return
    if new_q == 0:
        items.erase(item_id)
    else:
        if cur == 0 and items.size() >= TRADE_OFFER_TYPES:
            _notify_pid(pid, "La oferta admite hasta %d objetos distintos" % TRADE_OFFER_TYPES, Color("ffb35c"), 2.6)
            return
        if new_q > _host_item_count(pid, item_id):
            _notify_pid(pid, "No tienes ese objeto en la mochila", Color("ffb35c"), 2.4)
            return
        items[item_id] = new_q
    offer["items"] = items
    t["confirm_a"] = false
    t["confirm_b"] = false
    _host_trade_sync_pair(t)


func _host_trade_offer_gold(pid: int, delta: int) -> void:
    var t := _trade_for_pid(pid)
    if t.is_empty() or delta == 0:
        return
    var side := _trade_side(t, pid)
    var offer: Dictionary = t["offer_" + side]
    var cur := int(offer.get("gold", 0))
    var new_g := cur + delta
    if new_g < 0:
        new_g = 0
    if new_g > _host_gold(pid):
        _notify_pid(pid, "No tienes Aureus suficientes", Color("ffb35c"), 2.4)
        return
    if new_g == cur:
        return
    offer["gold"] = new_g
    t["confirm_a"] = false
    t["confirm_b"] = false
    _host_trade_sync_pair(t)


func _host_trade_set_confirm(pid: int, value: bool) -> void:
    var t := _trade_for_pid(pid)
    if t.is_empty():
        return
    var side := _trade_side(t, pid)
    if not value:
        t["confirm_" + side] = false
        _host_trade_sync_pair(t)
        return
    var a := int(t["a"])
    var b := int(t["b"])
    if not _host_peer_alive(a) or not _host_peer_alive(b):
        _host_trade_cancel(int(t["id"]), 0, false, "un participante ya no está disponible")
        return
    if _host_trade_dist(a, b) > TRADE_REACH + 1.0:
        _host_trade_cancel(int(t["id"]), 0, false, "os alejasteis demasiado")
        return
    var err := _trade_offer_valid(pid, t["offer_" + side])
    if err != "":
        _notify_pid(pid, "No puedes confirmar: %s" % err, Color("ffb35c"), 2.8)
        _host_trade_sync_pair(t)
        return
    t["confirm_" + side] = true
    if bool(t["confirm_a"]) and bool(t["confirm_b"]):
        _host_trade_execute(int(t["id"]))
        return
    _host_trade_sync_pair(t)


func _trade_can_fit(pid: int, give: Dictionary, receive: Dictionary) -> bool:
    var counts := _host_bag_counts(pid)
    var gi: Dictionary = give.get("items", {})
    var ri: Dictionary = receive.get("items", {})
    for iid in gi.keys():
        counts[str(iid)] = int(counts.get(str(iid), 0)) - int(gi[iid])
    for iid in ri.keys():
        counts[str(iid)] = int(counts.get(str(iid), 0)) + int(ri[iid])
    for k in counts.keys():
        if int(counts[k]) <= 0:
            counts.erase(k)
    return bag_slots_needed(counts) <= Combat.INVENTORY_CAPACITY


# Aplica la transferencia al estado autoritativo de un participante (pid 1 = anfitrión).
func _trade_apply_side(pid: int, give: Dictionary, receive: Dictionary) -> void:
    var give_items: Dictionary = give.get("items", {})
    var recv_items: Dictionary = receive.get("items", {})
    var give_gold := int(give.get("gold", 0))
    var recv_gold := int(receive.get("gold", 0))
    if pid == 1:
        for iid in give_items.keys():
            combat.remove_item(str(iid), int(give_items[iid]))
        for iid in recv_items.keys():
            combat.receive_item(str(iid), int(recv_items[iid]))
        combat.set_wallet(int(combat.aureus) - give_gold + recv_gold, combat.aureus_earned, combat.aureus_spent)
        refresh(0.0)
    else:
        for iid in give_items.keys():
            _remote_bag_remove(pid, str(iid), int(give_items[iid]))
        for iid in recv_items.keys():
            _remote_bag_add(pid, str(iid), int(recv_items[iid]))
        var w: Dictionary = peer_vitals[pid]["wallet"]
        w["balance"] = maxi(0, int(w["balance"]) - give_gold + recv_gold)


func _host_trade_execute(tid: int) -> void:
    var t: Dictionary = trades.get(tid, {})
    if t.is_empty():
        return
    var a := int(t["a"])
    var b := int(t["b"])
    # Revalidación final: ambos siguen vivos, cerca y con lo ofrecido.
    if not _host_peer_alive(a) or not _host_peer_alive(b):
        _host_trade_cancel(tid, 0, false, "un participante ya no está disponible")
        return
    if _host_trade_dist(a, b) > TRADE_REACH + 1.0:
        _host_trade_cancel(tid, 0, false, "os alejasteis demasiado")
        return
    for p in [a, b]:
        var err := _trade_offer_valid(p, t["offer_" + _trade_side(t, p)])
        if err != "":
            _host_trade_cancel(tid, 0, false, "la oferta de %s ya no es válida" % _group_name(p))
            return
    var oa: Dictionary = t["offer_a"]
    var ob: Dictionary = t["offer_b"]
    if not _trade_can_fit(a, oa, ob):
        _notify_pid(a, "Mochila llena: no cabe lo que recibes", Color("ff8a72"), 3.0)
        _host_trade_cancel(tid, 0, false, "%s no tiene espacio en la mochila" % _group_name(a))
        return
    if not _trade_can_fit(b, ob, oa):
        _notify_pid(b, "Mochila llena: no cabe lo que recibes", Color("ff8a72"), 3.0)
        _host_trade_cancel(tid, 0, false, "%s no tiene espacio en la mochila" % _group_name(b))
        return
    # Ejecución atómica sobre el estado autoritativo.
    _trade_apply_side(a, oa, ob)
    _trade_apply_side(b, ob, oa)
    trades.erase(tid)
    trade_of.erase(a)
    trade_of.erase(b)
    for p in [a, b]:
        if p == 1 or not _host_pid_exists(p):
            continue
        var side := _trade_side(t, p)
        var give: Dictionary = t["offer_" + side]
        var receive: Dictionary = t["offer_" + ("b" if side == "a" else "a")]
        trade_result_seq += 1
        var seq := trade_result_seq
        pending_trade_results[seq] = {
            "receiver": p, "giver": b if p == a else a,
            "items": (receive.get("items", {}) as Dictionary).duplicate(true),
        }
        var w: Dictionary = peer_vitals[p]["wallet"]
        rpc_id(p, "s2c_trade_result", seq, (give.get("items", {}) as Dictionary).duplicate(true), int(give.get("gold", 0)), (receive.get("items", {}) as Dictionary).duplicate(true), int(receive.get("gold", 0)), int(w["balance"]), int(w["earned"]), int(w["spent"]))
    _notify_pid(a, "Intercambio completado", Color("9ce8ec"), 3.0)
    _notify_pid(b, "Intercambio completado", Color("9ce8ec"), 3.0)
    cue_play("monedas_recibir", -1.0)
    if a == 1 or b == 1:
        refresh(0.0)
    _host_trade_sync_pid(a)
    _host_trade_sync_pid(b)


@rpc("authority", "call_remote", "reliable")
func s2c_trade_result(seq: int, removed: Dictionary, rem_gold: int, added: Dictionary, add_gold: int, balance: int, earned: int, spent: int) -> void:
    if net_mode != "join" or combat == null:
        return
    for iid in removed.keys():
        var q := int(removed[iid])
        if q > 0:
            combat.remove_item(str(iid), q)
    combat.set_wallet(balance, earned, spent)
    var leftover := {}
    for iid in added.keys():
        var q2 := int(added[iid])
        if q2 <= 0:
            continue
        var moved: int = combat.receive_item(str(iid), q2)
        if moved < q2:
            leftover[str(iid)] = q2 - moved
    rpc_id(1, "c2s_trade_result", seq, leftover)
    _sfx_play("take_all", -4.0)
    _sfx_play("pickup", -3.0)
    refresh(0.0)


@rpc("any_peer", "call_remote", "reliable")
func c2s_trade_result(seq: int, leftover: Dictionary) -> void:
    if net_mode != "host":
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_trade_result"):
        return
    if not pending_trade_results.has(seq):
        return
    var pr: Dictionary = pending_trade_results[seq]
    if int(pr.get("receiver", 0)) != sender:
        return
    pending_trade_results.erase(seq)
    if not (leftover is Dictionary) or leftover.is_empty():
        return
    var giver := int(pr.get("giver", 0))
    var items: Dictionary = pr.get("items", {})
    for iid in leftover.keys():
        var key := str(iid)
        var q := clampi(int(leftover[iid]), 0, int(items.get(key, 0)))
        if q <= 0 or not Combat.ITEMS.has(key):
            continue
        _remote_bag_remove(sender, key, q)
        if giver == 1:
            combat.receive_item(key, q)
            refresh(0.0)
        elif _host_pid_exists(giver):
            _remote_bag_add(giver, key, q)
            _notify_pid(giver, "%s no pudo recibir todo: %s x%d devuelto" % [_group_name(sender), str(Combat.ITEMS[key].get("name", key)), q], Color("ffb35c"), 3.0)


func _host_trade_cancel(tid: int, by_pid: int, by_self: bool = false, reason: String = "") -> void:
    var t: Dictionary = trades.get(tid, {})
    if t.is_empty():
        return
    var a := int(t["a"])
    var b := int(t["b"])
    trades.erase(tid)
    trade_of.erase(a)
    trade_of.erase(b)
    var msg := "Intercambio cancelado"
    if reason != "":
        msg += ": " + reason
    for p in [a, b]:
        if p == by_pid and by_self:
            _notify_pid(p, "Has cancelado el intercambio", Color("b8ae94"), 2.4)
        else:
            _notify_pid(p, msg, Color("ffb35c") if reason != "" else Color("b8ae94"), 2.8)
    _host_trade_sync_pid(a)
    _host_trade_sync_pid(b)


func _host_trade_forget(pid: int) -> void:
    trade_invites.erase(pid)
    for target in trade_invites.keys():
        if int(trade_invites[target].get("from", 0)) == pid:
            trade_invites.erase(target)
            _host_trade_sync_pid(int(target))
    if trade_of.has(pid):
        _host_trade_cancel(int(trade_of[pid]), 0, false, "%s se desconectó" % _group_name(pid))
    for seq in pending_trade_results.keys():
        var pr: Dictionary = pending_trade_results[seq]
        if int(pr.get("receiver", 0)) == pid or int(pr.get("giver", 0)) == pid:
            pending_trade_results.erase(seq)


func _host_trade_tick() -> void:
    if net_mode != "host":
        return
    var now := Time.get_ticks_msec()
    for target in trade_invites.keys():
        var inv: Dictionary = trade_invites[target]
        if int(inv.get("expires", 0)) <= now or not _host_pid_exists(int(target)) or not _host_pid_exists(int(inv.get("from", 0))):
            trade_invites.erase(target)
            _host_trade_sync_pid(int(target))
    var tids: Array = trades.keys()
    for tid in tids:
        var t: Dictionary = trades.get(tid, {})
        if t.is_empty():
            continue
        var a := int(t["a"])
        var b := int(t["b"])
        if not _host_pid_exists(a) or not _host_pid_exists(b):
            _host_trade_cancel(int(tid), 0, false, "un participante se desconectó")
        elif not _host_peer_alive(a) or not _host_peer_alive(b):
            _host_trade_cancel(int(tid), 0, false, "un participante no está disponible")
        elif _host_trade_dist(a, b) > TRADE_REACH + 2.0:
            _host_trade_cancel(int(tid), 0, false, "os alejasteis demasiado")


# ---------- validación de movimiento en el anfitrión (Fase 5) ----------

func _valid_peer_pos(pos: Vector3) -> bool:
    if not (is_finite(pos.x) and is_finite(pos.y) and is_finite(pos.z)):
        return false
    if world == null:
        return true
    if absf(pos.y) > 200.0:
        return false
    if is_inf(ground(pos.x, pos.z, pos.y)):
        return false
    if town != null and town.blocked(pos.x, pos.z):
        return false
    return true


# Devuelve la posición aceptada: limita la velocidad (con margen y crédito de retraso) y exige
# suelo pisable. Si el cliente salta o sale del mundo, conserva la última posición válida y lo corrige.
func _host_accept_position(pid: int, pos: Vector3, state_code: String) -> Vector3:
    var prev: Dictionary = net_states.get(pid, {})
    if prev.is_empty():
        if _valid_peer_pos(pos):
            peer_move[pid] = {"pos": pos, "ms": Time.get_ticks_msec()}
            return pos
        var home: Vector3 = respawn_spot_pos()
        peer_move[pid] = {"pos": home, "ms": Time.get_ticks_msec()}
        rpc_id(pid, "s2c_pos_correct", home, false)
        return home
    var prev_pos: Vector3 = prev.get("pos", pos)
    if state_code != "ALIVE":
        return prev_pos
    var now_ms: int = Time.get_ticks_msec()
    if peer_grace.has(pid):
        if now_ms < int(peer_grace[pid]):
            if _valid_peer_pos(pos) and Vector2(pos.x - prev_pos.x, pos.z - prev_pos.z).length() <= NET_MOVE_MARGIN:
                peer_move[pid] = {"pos": pos, "ms": now_ms}
                peer_grace.erase(pid)
                return pos
            return prev_pos
        peer_grace.erase(pid)
    var tr: Dictionary = peer_move.get(pid, {"ms": now_ms})
    var elapsed: float = clampf(float(now_ms - int(tr.get("ms", now_ms))) / 1000.0, 0.0, NET_LAG_CREDIT)
    var allowed: float = NET_MAX_SPEED * elapsed + NET_MOVE_MARGIN
    var dist: float = Vector2(pos.x - prev_pos.x, pos.z - prev_pos.z).length()
    if is_finite(dist) and dist <= allowed and _valid_peer_pos(pos):
        peer_move[pid] = {"pos": pos, "ms": now_ms}
        return pos
    move_rejects[pid] = int(move_rejects.get(pid, 0)) + 1
    rpc_id(pid, "s2c_pos_correct", prev_pos, true)
    return prev_pos


# Teletransporte ordenado por el anfitrión (R/N de un cliente, reaparición o pruebas): fija la
# posición aceptada, actualiza el actor remoto y manda la corrección sin aviso.
func host_teleport_peer(pid: int, pos: Vector3) -> void:
    if net_mode != "host" or pid == 1 or not peer_vitals.has(pid):
        return
    var ok_pos: Vector3 = pos
    if not _valid_peer_pos(ok_pos):
        ok_pos = respawn_spot_pos()
    var now_ms := Time.get_ticks_msec()
    peer_move[pid] = {"pos": ok_pos, "ms": now_ms}
    peer_grace[pid] = now_ms + NET_WARP_GRACE_MS
    if net_states.has(pid):
        net_states[pid]["pos"] = ok_pos
    if remote_actors.has(pid):
        var r: Dictionary = remote_actors[pid]
        r["pos"] = ok_pos
        r["sprite"].position = ok_pos
    rpc_id(pid, "s2c_pos_correct", ok_pos, false)


@rpc("authority", "call_remote", "reliable")
func s2c_pos_correct(pos: Vector3, notice := true) -> void:
    if net_mode != "join":
        return
    if not (is_finite(pos.x) and is_finite(pos.y) and is_finite(pos.z)):
        return
    _interior_reset()
    point = pos
    if notice:
        notify("Posición corregida por el anfitrión", Color("ffb35c"), 1.8)
    refresh(0.0)


# R y N en un cliente piden al anfitrión el teletransporte a un punto de aparición.
@rpc("any_peer", "call_remote", "reliable")
func c2s_warp(index: int) -> void:
    if net_mode != "host" or world == null:
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_warp"):
        return
    if str(peer_vitals[sender]["state"]) != "ALIVE":
        return
    if index < 0 or index >= world.spots.size():
        return
    var s: Array = world.spots[index]
    host_teleport_peer(sender, Vector3(float(s[1]), float(s[3]), float(s[2])))

# El anfitrion manda la hora, el dia, el clima y la velocidad del tiempo.
@rpc("authority", "call_remote", "reliable")
func s2c_world(state: Array) -> void:
    if net_mode == "join" and life:
        if menu_mode:
            pending_server_world = state.duplicate()
            return
        life.apply_server_state(state)

# Estado de Valdoria (farolillos, ventanas, puertas y vecinos) decidido por el anfitrión.
@rpc("authority", "call_remote", "reliable")
func s2c_valdoria(state: Dictionary) -> void:
    if net_mode != "join" or not (state is Dictionary):
        return
    if menu_mode:
        pending_valdoria_state = state.duplicate(true)
        return
    _apply_valdoria_state(state)

# Un cliente pide al anfitrion cambiar la velocidad del tiempo o el clima.
@rpc("any_peer", "call_remote", "reliable")
func c2s_world_ctl(what: String) -> void:
    if net_mode != "host" or life == null:
        return
    if not _auth_ok(multiplayer.get_remote_sender_id(), "c2s_world_ctl"):
        return
    if what == "time":
        life.cycle_time_speed()
    elif what == "weather":
        life.cycle_weather()
    rpc("s2c_world", life.server_state())

# ---------- RPC de combate, criaturas, botín y economía ----------

@rpc("authority", "call_remote", "reliable")
func s2c_creatures(list: Array) -> void:
    if net_mode == "join" and life != null:
        life.apply_creature_snapshot(list)

@rpc("any_peer", "call_remote", "reliable")
func c2s_attack(_face: int) -> void:
    if net_mode != "host" or life == null:
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_attack"):
        return
    var v: Dictionary = peer_vitals[sender]
    if str(v["state"]) != "ALIVE" or float(v["attack_cd"]) > 0.0:
        return
    var st: Dictionary = net_states.get(sender, {})
    if st.is_empty():
        return
    if is_safe_zone(st.get("pos", Vector3.ZERO)):
        rpc_id(sender, "s2c_notify", Texts.t("valdoria.safe_zone"), Color("b8ae94"), 2.2)
        return
    var reach: float = clampf(float(v.get("reach", 2.2)) + 0.45, 1.0, 4.0)
    var atk: float = clampf(float(v.get("atk", 10.0)), 1.0, 500.0)
    v["attack_cd"] = float(v.get("atk_cd_max", 0.55))
    var res: Dictionary = life.hit_creature(st["pos"], reach, atk, sender)
    if bool(res.get("hit", false)):
        _after_hit(sender, res)

@rpc("authority", "call_remote", "reliable")
func s2c_hit(attacker_pid: int, res: Dictionary) -> void:
    if net_mode != "join" or life == null:
        return
    if not bool(res.get("hit", false)):
        return
    spawn_hit_fx(res["pos"], float(res.get("sprite_h", 1.6)), bool(res.get("killed", false)))
    if sfx_cues != null:
        cue_play(_impact_cue_for(attacker_pid))
    else:
        _sfx_play("hit", -1.0)
    _sfx_play("creature_death" if bool(res.get("killed", false)) else "creature_hurt", -3.0, 0.08, 0.02)
    var dmg: int = int(round(float(res.get("damage", 0.0))))
    life.spawn_floater(res["pos"] + Vector3(0, float(res.get("sprite_h", 1.6)) + 0.35, 0), "-%d" % dmg, Color("ffd27a"))
    var nm: String = str(res.get("name", "criatura"))
    if bool(res.get("killed", false)):
        if str(res.get("rank", "")) == "boss":
            _audio_stinger("victory")
        if attacker_pid == local_actor_id():
            combat.kills += 1
            var xp_gain: int = _kill_xp(res)
            if xp_gain > 0:
                notify("Derrotas a %s (+%d XP). Su botín queda en el suelo" % [nm, xp_gain], Color("ffd27a"), 3.2)
            else:
                notify("Derrotas a %s. Su botín queda en el suelo" % nm, Color("ffd27a"), 3.2)
        else:
            notify("%s ha sido derrotado" % nm, Color("ffd27a"), 3.0)
    elif attacker_pid == local_actor_id():
        notify("Golpeas a %s (-%d)" % [nm, dmg], Color("f2e6c8"), 2.2)

@rpc("authority", "call_remote", "reliable")
func s2c_loot_sync(list: Array) -> void:
    if net_mode == "join" and life != null:
        var known := {}
        for bid in life.loot_bags.keys():
            known[str(bid)] = true
        life.apply_loot_snapshot(list)
        if not dedicated:
            var fm = get_node_or_null("/root/FxManager")
            if fm != null:
                for entry in list:
                    if entry is Dictionary:
                        var bid_new := str(entry.get("id", ""))
                        if bid_new != "" and not known.has(bid_new):
                            var ep: Vector3 = entry.get("pos", Vector3.ZERO)
                            fm.play_at("coin_spin", ep + Vector3(0, 1.55, 0), {"loop": false, "duration": 1.6})

@rpc("authority", "call_remote", "reliable")
func s2c_loot_removed(bag_id: String, reason: String) -> void:
    if net_mode == "join" and life != null:
        life.apply_bag_removed(bag_id, reason)

@rpc("authority", "call_remote", "reliable")
func s2c_notify(text: String, color: Color = Color("f2e6c8"), seconds: float = 2.8) -> void:
    notify(text, color, seconds)

@rpc("authority", "call_remote", "reliable")
func s2c_wallet(balance: int, earned: int, spent: int) -> void:
    if net_mode != "join" or combat == null:
        return
    var prev: int = combat.aureus
    combat.set_wallet(balance, earned, spent)
    var diff: int = balance - prev
    if diff > 0:
        if bool(loot_batch["active"]):
            loot_batch["aureus"] = int(loot_batch["aureus"]) + diff
            loot_batch["pending"] = maxi(0, int(loot_batch["pending"]) - 1)
            loot_batch["got"] = int(loot_batch["got"]) + 1
            _finish_batch_if_done()
        else:
            cue_play("monedas_recibir")
            notify("Obtienes %d Aureus (Total: %d)" % [diff, balance], Color("ffd27a"), 2.8)

@rpc("authority", "call_remote", "reliable")
func s2c_loot_grant(pickup_id: int, item_id: String, qty: int) -> void:
    if net_mode != "join" or combat == null:
        return
    var moved: int = combat.receive_item(item_id, qty)
    if moved > 0:
        _sfx_play("pickup", -2.0)
    else:
        _sfx_play("error", -4.0)
    if moved > 0 and not bool(loot_batch["active"]):
        var fm = get_node_or_null("/root/FxManager")
        if fm != null:
            var gp: Vector3 = point + Vector3(0, 0.45, 0)
            if loot_open_id != "" and life != null:
                var gbag: Dictionary = life.bag_by_id(loot_open_id)
                if not gbag.is_empty() and gbag.get("pos") is Vector3:
                    gp = (gbag["pos"] as Vector3) + Vector3(0, 0.45, 0)
            fm.play_at("collect_burst", gp)
    if bool(loot_batch["active"]):
        if moved > 0:
            loot_batch["got"] = int(loot_batch["got"]) + 1
        else:
            loot_batch["left"] = int(loot_batch["left"]) + 1
        if moved > 0 and moved < qty:
            loot_batch["left"] = int(loot_batch["left"]) + 1
        loot_batch["pending"] = maxi(0, int(loot_batch["pending"]) - 1)
        _finish_batch_if_done()
    else:
        if moved >= qty:
            notify("Obtienes %s%s" % [combat.item_name(item_id), (" x%d" % qty) if qty > 1 else ""], Color("ffd27a"), 2.6)
        elif moved > 0:
            notify("Inventario lleno: recoges %d de %d" % [moved, qty], Color("ffb35c"), 3.0)
        else:
            notify("Inventario lleno: el objeto sigue en el botín", Color("ff8a72"), 3.0)
    rpc_id(1, "c2s_loot_result", pickup_id, moved)

@rpc("authority", "call_remote", "reliable")
func s2c_loot_denied() -> void:
    if net_mode != "join" or not bool(loot_batch["active"]):
        return
    _sfx_play("error", -5.0, 0.03, 0.15)
    loot_batch["pending"] = maxi(0, int(loot_batch["pending"]) - 1)
    loot_batch["left"] = int(loot_batch["left"]) + 1
    _finish_batch_if_done()

@rpc("any_peer", "call_remote", "reliable")
func c2s_loot_take(bag_id: String, item_id: String) -> void:
    if net_mode != "host" or life == null:
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_loot_take"):
        return
    _host_validate_and_take(sender, bag_id, item_id)

func _host_validate_and_take(pid: int, bag_id: String, item_id: String) -> void:
    if not peer_vitals.has(pid):
        rpc_id(pid, "s2c_loot_denied")
        return
    var v: Dictionary = peer_vitals[pid]
    if str(v["state"]) != "ALIVE":
        rpc_id(pid, "s2c_loot_denied")
        return
    var access: String = life.can_take(bag_id, pid)
    if access == "protected":
        var bag0: Dictionary = life.bag_by_id(bag_id)
        rpc_id(pid, "s2c_notify", "Botín protegido para %s (%d s)" % [str(bag0.get("owner_name", "Jugador")), int(ceil(float(bag0.get("ownership_left", 0.0))))], Color("ffb35c"), 2.6)
        rpc_id(pid, "s2c_loot_denied")
        return
    if access != "":
        rpc_id(pid, "s2c_loot_denied")
        return
    var bag: Dictionary = life.bag_by_id(bag_id)
    var st: Dictionary = net_states.get(pid, {})
    if st.is_empty():
        rpc_id(pid, "s2c_loot_denied")
        return
    var bp: Vector3 = bag["pos"]
    var ppos: Vector3 = st["pos"]
    if Vector2(bp.x - ppos.x, bp.z - ppos.z).length() > loot_reach + 1.0:
        rpc_id(pid, "s2c_notify", "Estás demasiado lejos del botín", Color("b8ae94"), 2.2)
        rpc_id(pid, "s2c_loot_denied")
        return
    var idx: int = -1
    var items: Array = bag["items"]
    for i in items.size():
        if str(items[i]["id"]) == item_id:
            idx = i
            break
    if idx < 0:
        rpc_id(pid, "s2c_loot_denied")
        return
    var qty: int = int(items[idx]["qty"])
    if item_id == "aureus":
        life.bag_take(bag_id, idx, qty)
        var w: Dictionary = v["wallet"]
        w["balance"] = int(w["balance"]) + qty
        w["earned"] = int(w["earned"]) + qty
        rpc_id(pid, "s2c_wallet", int(w["balance"]), int(w["earned"]), int(w["spent"]))
        life.remove_bag_if_empty(bag_id, "empty")
        return
    # reservar el objeto: desaparece del botín hasta que el cliente confirme
    life.bag_take(bag_id, idx, qty)
    bag["pending"] = int(bag.get("pending", 0)) + 1
    pickup_seq += 1
    pending_pickups[pickup_seq] = {"pid": pid, "bag_id": bag_id, "item_id": item_id, "qty": qty, "index": idx}
    rpc_id(pid, "s2c_loot_grant", pickup_seq, item_id, qty)
    _on_loot_changed()

@rpc("any_peer", "call_remote", "reliable")
func c2s_loot_result(pickup_id: int, moved: int) -> void:
    if net_mode != "host" or life == null:
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_loot_result"):
        return
    if not pending_pickups.has(pickup_id):
        return
    var pk: Dictionary = pending_pickups[pickup_id]
    if int(pk["pid"]) != sender:
        return
    pending_pickups.erase(pickup_id)
    var bag_id: String = str(pk["bag_id"])
    var qty: int = int(pk["qty"])
    var m: int = clampi(moved, 0, qty)
    if m > 0:
        _remote_bag_add(sender, str(pk["item_id"]), m)
    if life.loot_bags.has(bag_id):
        var bag: Dictionary = life.loot_bags[bag_id]
        bag["pending"] = maxi(0, int(bag.get("pending", 0)) - 1)
        if m < qty:
            life.bag_put(bag_id, int(pk["index"]), str(pk["item_id"]), qty - m)
        life.remove_bag_if_empty(bag_id, "empty")
    _on_loot_changed()

@rpc("authority", "call_remote", "reliable")
func s2c_respawn(pos: Vector3, hp_restore: float, protect: float) -> void:
    if net_mode != "join" or combat == null:
        return
    combat.hp_max = maxf(combat.hp_max, 1.0)
    respawn_pos = pos
    respawn_protect = protect
    respawn_hp = clampf(hp_restore, 1.0, combat.hp_max)
    respawn_mid_done = false
    combat.hp = 0.0
    combat.set_state(Combat.State.RESPAWNING, respawn_transition)
    combat.state_t = respawn_transition

@rpc("authority", "call_remote", "reliable")
func s2c_player_state(pid: int, state_code: String, pname: String, pos: Vector3, hp: float, hp_max: float, protect: float, state_t: float, dmg: int = 0) -> void:
    if net_mode != "join":
        return
    if pid == local_actor_id():
        if combat == null:
            return
        if state_code == "ALIVE":
            if combat.state == Combat.State.ALIVE:
                combat.hp = clampf(hp, 0.0, combat.hp_max)
                combat.protect_t = protect
                if dmg > 0:
                    combat.hurt_cd = Combat.HURT_COOLDOWN
                    combat.regen_wait = Combat.REGEN_DELAY
                    combat.message = "Recibes %d de daño" % dmg
                    combat.message_color = Color("ff9a7a")
                    combat.message_time = 2.0
            return
        if state_code == "DYING":
            if combat.begin_death(float(timings.get("player_dying_time", 0.75))):
                attack_t = 0.0
                swing = 0.0
                show_swing(false)
                close_loot()
                if win != null and win.visible:
                    win.close()
                    equip_open = false
                if life != null:
                    life.reset_aggro()
                combat.message = "Has caído. Reaparecerás en %d s" % int(ceil(float(timings.get("player_dead_time", 2.5))))
                combat.message_color = Color("ff8a72")
                combat.message_time = 3.4
                close_talk()
                abort_local_trade()
                _sfx_play("player_death", -2.0)
                var fm = get_node_or_null("/root/FxManager")
                if fm != null:
                    fm.play_at("disintegrate", point)
            combat.state = Combat.State.DYING
            combat.state_t = state_t
        elif state_code == "DEAD":
            combat.state = Combat.State.DEAD
            combat.state_t = state_t
            combat.hp = 0.0
        return
    apply_remote_state(pid, state_code, pname, pos)

# ---------- RPC de NPC, misiones y tienda (Fase 3) ----------

func _near_npc_pos(pos: Vector3, npc_id: String) -> bool:
    if npc_id.begins_with("vis_"):
        var vhid := npc_id.substr(4)
        var vv: Dictionary = CityE.visitable(vhid)
        if vv.is_empty():
            return false
        var vfr: Array = vv.get("front", [])
        if vfr.size() < 3:
            return false
        return Vector2(float(vfr[0]) - pos.x, float(vfr[2]) - pos.z).length() <= TALK_REACH + 1.0
    var vdef: Dictionary = Neighbors.npc(npc_id)
    if not vdef.is_empty():
        var s: Dictionary = Neighbors.schedule_for(npc_id, life.hour if life != null else 12.0)
        if s.is_empty():
            return false
        if bool(s.get("inside", false)):
            # Fase E: el cliente queda en la puerta mientras está en el interior; se le
            # permite aceptar/entregar la misión del vecino que está en casa.
            var hid := str(vdef.get("house", ""))
            if hid == "" or town == null or not town.valdoria_houses.has(hid):
                return false
            var hp: Vector3 = town.valdoria_door_pos(hid)
            return Vector2(hp.x - pos.x, hp.z - pos.z).length() <= TALK_REACH + 1.0
        var vp: Vector2 = s.get("pos", Vector2.INF)
        if is_nan(vp.x) or is_inf(vp.x) or is_nan(vp.y) or is_inf(vp.y):
            return false
        return Vector2(vp.x - pos.x, vp.y - pos.z).length() <= TALK_REACH + 0.75
    var def: Dictionary = GameData.npc(npc_id)
    if def.is_empty():
        return false
    var p: Array = def.get("pos", [0, 0])
    return Vector2(float(p[0]) - pos.x, float(p[1]) - pos.z).length() <= TALK_REACH + 0.75


@rpc("authority", "call_remote", "reliable")
func s2c_quest(state: Dictionary) -> void:
    if net_mode != "join" or quests == null:
        return
    quests.apply_state(state)
    if npc_win != null and npc_win.visible and talk_npc_id != "":
        show_dialogue_node("greet")


# Nivel y XP validados por el anfitrión (Fase 4). El cliente solo aplica el estado.
@rpc("authority", "call_remote", "reliable")
func s2c_progress(p_level: int, p_xp: int) -> void:
    if net_mode != "join" or combat == null:
        return
    var old_level: int = combat.level
    combat.set_progress(p_level, p_xp)
    if combat.level > old_level:
        _show_level_up(old_level, combat.level)


# El anfitrión valida aceptar/entregar misiones, el progreso por derrotas y la recompensa.
@rpc("any_peer", "call_remote", "reliable")
func c2s_quest(action: String, qid: String) -> void:
    var qdef: Dictionary = Quests.def_of(qid)
    if net_mode != "host" or life == null or qdef.is_empty():
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_quest"):
        return
    var v: Dictionary = peer_vitals[sender]
    if str(v["state"]) != "ALIVE":
        return
    var def: Dictionary = qdef
    var npc_id: String = str(def.get("npc", ""))
    var st: Dictionary = net_states.get(sender, {})
    var q: Dictionary = quests_remote.get(sender, {})
    if st.is_empty() or not _near_npc_pos(st["pos"], npc_id):
        rpc_id(sender, "s2c_notify", "Estás demasiado lejos de %s" % npc_name_for(qid), Color("b8ae94"), 2.4)
        rpc_id(sender, "s2c_quest", q)
        return
    var cur: Dictionary = q.get(qid, {"status": "none", "kills": 0})
    var changed := false
    if action == "accept":
        if str(cur.get("status", "none")) == "none":
            q[qid] = {"status": "active", "kills": 0}
            changed = true
            rpc_id(sender, "s2c_notify", "Misión aceptada: %s" % str(def.get("title", qid)), Color("ffd27a"), 3.0)
    elif action == "claim":
        var need_v := maxi(1, int(def.get("need", 1)))
        if str(cur.get("status", "none")) == "active" and int(cur.get("kills", 0)) >= need_v:
            cur["status"] = "done"
            q[qid] = cur
            changed = true
            var reward := maxi(0, int(def.get("reward_aureus", 0)))
            var w: Dictionary = v["wallet"]
            w["balance"] = int(w["balance"]) + reward
            w["earned"] = int(w["earned"]) + reward
            rpc_id(sender, "s2c_wallet", int(w["balance"]), int(w["earned"]), int(w["spent"]))
            rpc_id(sender, "s2c_notify", "Misión completada: %s (+%d Aureus)" % [str(def.get("title", qid)), reward], Color("ffd27a"), 3.4)
    quests_remote[sender] = q
    rpc_id(sender, "s2c_quest", q)
    # Fase C: el farolillo de la casa refleja el estado de la misión de cada cliente.
    if changed and not Neighbors.quest(qid).is_empty():
        _valdoria_send_state_to(sender, q)


# Compra: el anfitrión cobra del monedero validado, reserva la compra y el cliente confirma
# cuántos objetos cupieron; si no cupo ninguno, se reembolsa.
@rpc("any_peer", "call_remote", "reliable")
func c2s_shop_buy(item_id: String) -> void:
    if net_mode != "host" or not Combat.ITEMS.has(item_id):
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_shop_buy"):
        return
    var v: Dictionary = peer_vitals[sender]
    if str(v["state"]) != "ALIVE":
        return
    var st: Dictionary = net_states.get(sender, {})
    var shop_key: String = _shop_id_near(st.get("pos", Vector3.ZERO)) if not st.is_empty() else ""
    if shop_key == "":
        rpc_id(sender, "s2c_notify", "Estás demasiado lejos del mercader", Color("b8ae94"), 2.2)
        return
    if not _shop_has(shop_key, item_id):
        rpc_id(sender, "s2c_notify", "Ese objeto no está en venta", Color("b8ae94"), 2.2)
        return
    var price: int = GameData.price(item_id)
    var w: Dictionary = v["wallet"]
    if price <= 0 or int(w["balance"]) < price:
        rpc_id(sender, "s2c_notify", "No tienes Aureus suficientes", Color("ff8a72"), 2.4)
        return
    w["balance"] = int(w["balance"]) - price
    w["spent"] = int(w["spent"]) + price
    buy_seq += 1
    pending_buys[buy_seq] = {"pid": sender, "item_id": item_id, "price": price}
    rpc_id(sender, "s2c_shop_buy", buy_seq, item_id, int(w["balance"]), int(w["earned"]), int(w["spent"]))


@rpc("authority", "call_remote", "reliable")
func s2c_shop_buy(seq: int, item_id: String, balance: int, earned: int, spent: int) -> void:
    if net_mode != "join" or combat == null:
        return
    var prev: int = combat.aureus
    combat.set_wallet(balance, earned, spent)
    var moved: int = combat.receive_item(item_id, 1)
    if moved >= 1:
        cue_play("monedas_pagar")
        notify("Compras %s por %d Aureus (Total: %d)" % [combat.item_name(item_id), maxi(0, prev - balance), balance], Color("ffd27a"), 2.8)
    rpc_id(1, "c2s_shop_buy_result", seq, moved)
    _refresh_shop()


@rpc("any_peer", "call_remote", "reliable")
func c2s_shop_buy_result(seq: int, moved: int) -> void:
    if net_mode != "host":
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_shop_buy_result"):
        return
    if not pending_buys.has(seq):
        return
    var pb: Dictionary = pending_buys[seq]
    if int(pb["pid"]) != sender:
        return
    pending_buys.erase(seq)
    if moved >= 1:
        _remote_bag_add(sender, str(pb["item_id"]), 1)
        return
    if not peer_vitals.has(sender):
        return
    var w: Dictionary = peer_vitals[sender]["wallet"]
    w["balance"] = int(w["balance"]) + int(pb["price"])
    w["spent"] = maxi(0, int(w["spent"]) - int(pb["price"]))
    rpc_id(sender, "s2c_notify", "Mochila llena: compra reembolsada", Color("ff8a72"), 2.8)
    rpc_id(sender, "s2c_wallet", int(w["balance"]), int(w["earned"]), int(w["spent"]))


# Espejo en el anfitrión de la mochila vendible de cada cliente: suma lo que el anfitrión
# entrega (botín confirmado en c2s_loot_result y compras confirmadas en c2s_shop_buy_result)
# y resta lo vendido. No conoce los objetos equipados por el cliente.
func _remote_bag_add(pid: int, item_id: String, qty: int) -> void:
    if qty <= 0 or item_id == "":
        return
    if not remote_bags.has(pid):
        remote_bags[pid] = {}
    var bag: Dictionary = remote_bags[pid]
    bag[item_id] = int(bag.get(item_id, 0)) + qty


func _remote_bag_take(pid: int, item_id: String) -> bool:
    var bag: Dictionary = remote_bags.get(pid, {})
    var have: int = int(bag.get(item_id, 0))
    if have <= 0:
        return false
    if have == 1:
        bag.erase(item_id)
    else:
        bag[item_id] = have - 1
    return true


# Venta: el anfitrión valida la cercanía, que el cliente tenga el objeto en su mochila
# (según el espejo) y el precio de venta (40 % de data.json), y abona el Aureus; el cliente
# quita el objeto de su mochila al recibir s2c_shop_sell.
@rpc("any_peer", "call_remote", "reliable")
func c2s_shop_sell(item_id: String) -> void:
    if net_mode != "host" or not Combat.ITEMS.has(item_id):
        return
    var sender := multiplayer.get_remote_sender_id()
    if not _auth_ok(sender, "c2s_shop_sell"):
        return
    var v: Dictionary = peer_vitals[sender]
    if str(v["state"]) != "ALIVE":
        return
    var st: Dictionary = net_states.get(sender, {})
    if st.is_empty() or _shop_id_near(st.get("pos", Vector3.ZERO)) == "":
        return
    var price: int = GameData.price(item_id)
    var gain: int = int(floor(float(price) * float(GameData.economy().get("sell_ratio", 0.4))))
    if price <= 0 or gain <= 0:
        return
    if not _remote_bag_take(sender, item_id):
        rpc_id(sender, "s2c_notify", "No tienes ese objeto en la mochila", Color("ff8a72"), 2.4)
        return
    var w: Dictionary = v["wallet"]
    w["balance"] = int(w["balance"]) + gain
    w["earned"] = int(w["earned"]) + gain
    rpc_id(sender, "s2c_shop_sell", item_id, gain, int(w["balance"]), int(w["earned"]), int(w["spent"]))


@rpc("authority", "call_remote", "reliable")
func s2c_shop_sell(item_id: String, gain: int, balance: int, earned: int, spent: int) -> void:
    if net_mode != "join" or combat == null:
        return
    var removed: bool = combat.remove_item(item_id, 1)
    combat.set_wallet(balance, earned, spent)
    if removed:
        cue_play("monedas_recibir", -2.0)
        notify("Vendes %s por %d Aureus (Total: %d)" % [combat.item_name(item_id), gain, balance], Color("ffd27a"), 2.8)
    _refresh_shop()


# ---------- estado autoritativo de los clientes en el anfitrión ----------

func _update_peer_vitals(delta: float) -> void:
    var dead_t := float(timings.get("player_dead_time", 2.5))
    var protect_max := float(timings.get("player_spawn_protection", 6.0))
    for pid in peer_vitals.keys():
        var v: Dictionary = peer_vitals[pid]
        v["protect_t"] = maxf(0.0, float(v["protect_t"]) - delta)
        v["attack_cd"] = maxf(0.0, float(v["attack_cd"]) - delta)
        var st: String = str(v["state"])
        if st == "DYING":
            v["state_t"] = float(v["state_t"]) - delta
            if float(v["state_t"]) <= 0.0:
                v["state"] = "DEAD"
                v["state_t"] = dead_t
                rpc("s2c_player_state", int(pid), "DEAD", str(v["name"]), Vector3.ZERO, 0.0, float(v["hp_max"]), 0.0, dead_t)
                _sync_net_state_dead(int(pid), "DEAD")
        elif st == "DEAD":
            v["state_t"] = float(v["state_t"]) - delta
            if float(v["state_t"]) <= 0.0:
                # Misma secuencia que el jugador local: DEAD -> RESPAWNING -> ALIVE.
                var pos := respawn_spot_pos()
                var hmax: float = maxf(float(v["hp_max"]), 1.0)
                var hp_new: float = respawn_hp_for(hmax)
                v["state"] = "RESPAWNING"
                v["state_t"] = respawn_transition
                v["protect_t"] = protect_max + respawn_transition
                peer_move[int(pid)] = {"pos": pos, "ms": Time.get_ticks_msec()}
                peer_grace[int(pid)] = Time.get_ticks_msec() + NET_WARP_GRACE_MS
                rpc_id(int(pid), "s2c_respawn", pos, hp_new, protect_max)
                rpc("s2c_player_state", int(pid), "RESPAWNING", str(v["name"]), Vector3.ZERO, 0.0, hmax, 0.0, respawn_transition)
                if net_states.has(pid):
                    net_states[pid]["state"] = "RESPAWNING"
                apply_remote_state(int(pid), "RESPAWNING", "", Vector3.ZERO)
        elif st == "RESPAWNING":
            v["state_t"] = float(v["state_t"]) - delta
            if float(v["state_t"]) <= 0.0:
                var rpos := respawn_spot_pos()
                var rhmax: float = maxf(float(v["hp_max"]), 1.0)
                var rhp: float = respawn_hp_for(rhmax)
                v["state"] = "ALIVE"
                v["hp"] = rhp
                v["state_t"] = 0.0
                peer_move[int(pid)] = {"pos": rpos, "ms": Time.get_ticks_msec()}
                peer_grace[int(pid)] = Time.get_ticks_msec() + NET_WARP_GRACE_MS
                rpc("s2c_player_state", int(pid), "ALIVE", str(v["name"]), rpos, rhp, rhmax, protect_max, 0.0)
                if net_states.has(pid):
                    net_states[pid]["pos"] = rpos
                    net_states[pid]["state"] = "ALIVE"
                if remote_actors.has(pid):
                    var r: Dictionary = remote_actors[pid]
                    r["state"] = "ALIVE"
                    r["dead"] = false
                    r["pos"] = rpos
                    r["sprite"].position = rpos
                    r["anim"] = "idle"
                    _refresh_remote_label(r)

func _sync_net_state_dead(pid: int, state_code: String) -> void:
    if net_states.has(pid):
        net_states[pid]["state"] = state_code
    if remote_actors.has(pid):
        apply_remote_state(pid, state_code, "", Vector3.ZERO)

func _host_damage_peer(pid: int, raw_atk: float) -> void:
    if not peer_vitals.has(pid):
        return
    var nst: Dictionary = net_states.get(pid, {})
    if not nst.is_empty() and is_safe_zone(nst.get("pos", Vector3.ZERO)):
        return
    var v: Dictionary = peer_vitals[pid]
    if str(v["state"]) != "ALIVE" or float(v["protect_t"]) > 0.0:
        return
    var dmg := maxf(1.0, raw_atk - float(v["def"]))
    v["hp"] = maxf(0.0, float(v["hp"]) - dmg)
    if float(v["hp"]) <= 0.0:
        v["hp"] = 0.0
        v["state"] = "DYING"
        v["state_t"] = float(timings.get("player_dying_time", 0.75))
        rpc("s2c_player_state", pid, "DYING", str(v["name"]), Vector3.ZERO, 0.0, float(v["hp_max"]), 0.0, float(v["state_t"]), 0)
        _sync_net_state_dead(pid, "DYING")
    else:
        rpc("s2c_player_state", pid, "ALIVE", str(v["name"]), Vector3.ZERO, float(v["hp"]), float(v["hp_max"]), float(v["protect_t"]), 0.0, int(round(dmg)))

func _refresh_remote_label(r: Dictionary) -> void:
    var lbl: Label3D = r["label"]
    var nm: String = str(r.get("name", ""))
    var st: String = str(r.get("state", "ALIVE"))
    if st == "DYING" or st == "DEAD":
        lbl.text = "%s  (muerto)" % nm
    elif st == "RESPAWNING":
        lbl.text = "%s  (reapareciendo)" % nm
    else:
        lbl.text = nm

func apply_remote_state(pid: int, state_code: String, pname: String, pos: Vector3) -> void:
    if not remote_actors.has(pid):
        return
    var r: Dictionary = remote_actors[pid]
    var was_dead: bool = bool(r.get("dead", false))
    r["state"] = state_code
    if pname != "":
        r["name"] = pname
    if state_code == "DYING" and not was_dead:
        var rp: Vector3 = r.get("pos", Vector3.ZERO)
        var fm = get_node_or_null("/root/FxManager")
        if fm != null:
            fm.play_at("disintegrate", rp)
    if state_code == "DYING" or state_code == "DEAD":
        r["dead"] = true
        r["anim"] = "death"
    elif state_code == "ALIVE" or state_code == "RESPAWNING":
        r["dead"] = false
        if state_code == "ALIVE":
            r["anim"] = "idle"
        if pos != Vector3.ZERO:
            r["pos"] = pos
            r["sprite"].position = pos
    _refresh_remote_label(r)

func upsert_remote(pid: int, pos: Vector3, dir: int, anim: String, tag: String, code := "", state_code := "ALIVE", heavy := false) -> void:
    var dead_like: bool = state_code == "DYING" or state_code == "DEAD"
    var safe_anim: String = "death" if dead_like else (anim if HERO_ANIMS.has(anim) else "idle")
    var safe_dir: int = posmod(dir, 8)
    var lk := look_from_code(code)
    var tall: bool = lk["mount"] != "ninguna"
    if not remote_actors.has(pid):
        var root := build_visual(lk, false)
        remotes_root.add_child(root)
        root.position = pos
        var shadow_node := make_shadow()
        if tall:
            shadow_node.scale = Vector3(1.5, 1.5, 1.0)
        root.add_child(shadow_node)
        var tag_label := Label3D.new()
        tag_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        tag_label.font_size = 30
        tag_label.pixel_size = 0.0055
        tag_label.outline_size = 10
        tag_label.modulate = Color("fff1c9")
        tag_label.outline_modulate = Color("182030")
        tag_label.position = Vector3(0, 2.5 if tall else 1.9, 0)
        tag_label.text = tag
        root.add_child(tag_label)
        remote_actors[pid] = {"sprite": root, "pos": pos, "dir": safe_dir, "anim": safe_anim, "label": tag_label, "look": code, "state": state_code, "name": tag, "dead": dead_like, "heavy": heavy}
    var r: Dictionary = remote_actors[pid]
    r["label"].position.y = 2.5 if tall else 1.9
    if r["look"] != code:
        var root2: Node3D = r["sprite"]
        for ch in root2.get_children():
            if ch is AnimatedSprite3D:
                root2.remove_child(ch)
                ch.queue_free()
        var tmp := build_visual(lk, false)
        for ch2 in tmp.get_children():
            tmp.remove_child(ch2)
            root2.add_child(ch2)
        tmp.queue_free()
        r["look"] = code
        r["step_anim"] = ""
        r["step_frame"] = -1
        r["step_last"] = {}
    r["pos"] = pos
    r["dir"] = safe_dir
    r["anim"] = safe_anim
    r["state"] = state_code
    r["name"] = tag
    r["dead"] = dead_like
    r["heavy"] = heavy
    _refresh_remote_label(r)

func remove_remote(pid: int) -> void:
    if remote_actors.has(pid):
        remote_actors[pid]["sprite"].queue_free()
        remote_actors.erase(pid)

func clear_remotes() -> void:
    for pid in remote_actors:
        remote_actors[pid]["sprite"].queue_free()
    remote_actors.clear()
