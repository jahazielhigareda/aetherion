extends RefCounted
# Opciones locales del cliente (Fase B): se guardan en user://client_options.json,
# nunca en la base SQLite de cuentas y nunca con contraseñas. Incluye volúmenes de
# música, ambiente y efectos (buses "Music", "Ambience", "SFX" y "UI"), pantalla,
# calidad HD-2D, escala de interfaz, última cuenta recordada y servidores recientes.

const PATH_DEFAULT := "user://client_options.json"
const RESOLUTIONS := ["1280x720", "1600x900", "1920x1080"]
const UI_SCALES := [1.0, 1.15, 1.3]
const MAX_RECENT := 5
const DEFAULTS := {
    "sfx_volume": 80,
    "music_volume": 60,
    "ambience_volume": 70,
    "fullscreen": false,
    "resolution": "1280x720",
    "hd2d_quality": 2,
    "ui_scale": 1.0,
    "remember_account": false,
    "last_user": "",
    "last_server": "127.0.0.1",
    "last_port": 7777,
    "recent_servers": [],
    "seen_intro": false,
}

static var override_path := ""
static var data: Dictionary = {}
static var loaded := false


static func file_path() -> String:
    if override_path != "":
        return override_path
    return PATH_DEFAULT


static func defaults() -> Dictionary:
    return DEFAULTS.duplicate(true)


static func _sanitize_int(v, lo: int, hi: int, fallback: int) -> int:
    if typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT:
        return fallback
    return clampi(int(v), lo, hi)


static func _sanitize_server(item) -> Dictionary:
    if not (item is Dictionary):
        return {}
    var host := str(item.get("host", "")).strip_edges().substr(0, 128)
    if host == "":
        return {}
    var port := _sanitize_int(item.get("port", 7777), 1, 65535, 7777)
    return {"host": host, "port": port}


static func _sanitize(raw: Dictionary) -> Dictionary:
    var out := defaults()
    out["sfx_volume"] = _sanitize_int(raw.get("sfx_volume", out["sfx_volume"]), 0, 100, int(out["sfx_volume"]))
    out["music_volume"] = _sanitize_int(raw.get("music_volume", out["music_volume"]), 0, 100, int(out["music_volume"]))
    out["ambience_volume"] = _sanitize_int(raw.get("ambience_volume", out["ambience_volume"]), 0, 100, int(out["ambience_volume"]))
    out["fullscreen"] = bool(raw.get("fullscreen", out["fullscreen"])) if typeof(raw.get("fullscreen", out["fullscreen"])) == TYPE_BOOL else bool(out["fullscreen"])
    var res := str(raw.get("resolution", out["resolution"]))
    out["resolution"] = res if RESOLUTIONS.has(res) else str(out["resolution"])
    out["hd2d_quality"] = _sanitize_int(raw.get("hd2d_quality", out["hd2d_quality"]), 0, 2, int(out["hd2d_quality"]))
    var scale_raw = raw.get("ui_scale", out["ui_scale"])
    var chosen_scale: float = float(out["ui_scale"])
    if typeof(scale_raw) == TYPE_FLOAT or typeof(scale_raw) == TYPE_INT:
        for s in UI_SCALES:
            if absf(float(scale_raw) - float(s)) < 0.001:
                chosen_scale = float(s)
    out["ui_scale"] = chosen_scale
    var rem_raw = raw.get("remember_account", out["remember_account"])
    out["remember_account"] = bool(rem_raw) if typeof(rem_raw) == TYPE_BOOL else bool(out["remember_account"])
    # La única información de cuenta que se guarda es el nombre, nunca la contraseña.
    var last_user := str(raw.get("last_user", "")).strip_edges().substr(0, 16)
    out["last_user"] = last_user
    out["remember_account"] = bool(out["remember_account"]) and last_user != ""
    out["last_server"] = str(raw.get("last_server", out["last_server"])).strip_edges().substr(0, 128)
    if str(out["last_server"]) == "":
        out["last_server"] = "127.0.0.1"
    out["last_port"] = _sanitize_int(raw.get("last_port", out["last_port"]), 1, 65535, int(out["last_port"]))
    var recent: Array = []
    var raw_recent = raw.get("recent_servers", [])
    if raw_recent is Array:
        for item in raw_recent:
            var srv := _sanitize_server(item)
            if srv.is_empty():
                continue
            var dup := false
            for e in recent:
                if str(e["host"]) == str(srv["host"]) and int(e["port"]) == int(srv["port"]):
                    dup = true
                    break
            if not dup:
                recent.append(srv)
            if recent.size() >= MAX_RECENT:
                break
    out["recent_servers"] = recent
    out["seen_intro"] = bool(raw.get("seen_intro", false)) if typeof(raw.get("seen_intro", false)) == TYPE_BOOL else false
    return out


static func reset(use_defaults: bool = true) -> void:
    data = defaults() if use_defaults else {}
    loaded = true


static func load_options() -> Dictionary:
    reset(false)
    var path := file_path()
    if FileAccess.file_exists(path):
        var txt := FileAccess.get_file_as_string(path)
        var parsed = JSON.parse_string(txt)
        if parsed is Dictionary:
            data = _sanitize(parsed)
        else:
            data = defaults()
    else:
        data = defaults()
    loaded = true
    return data.duplicate(true)


static func ensure_loaded() -> void:
    if not loaded:
        load_options()


static func save_options() -> bool:
    ensure_loaded()
    data = _sanitize(data)
    var path := file_path()
    var dir := path.get_base_dir()
    if dir != "" and not DirAccess.dir_exists_absolute(dir):
        DirAccess.make_dir_recursive_absolute(dir)
    var f := FileAccess.open(path, FileAccess.WRITE)
    if f == null:
        return false
    f.store_string(JSON.stringify(data, "  "))
    f.close()
    return true


static func get_value(key: String):
    ensure_loaded()
    if data.has(key):
        return data[key]
    return DEFAULTS.get(key)


static func set_value(key: String, value) -> bool:
    ensure_loaded()
    if not DEFAULTS.has(key):
        return false
    if key == "resolution" and not RESOLUTIONS.has(str(value)):
        return false
    if key == "ui_scale":
        var ok_scale := false
        for s in UI_SCALES:
            if absf(float(s) - float(value)) < 0.001:
                ok_scale = true
                break
        if not ok_scale:
            return false
    var probe := data.duplicate(true)
    probe[key] = value
    data = _sanitize(probe)
    return save_options()


static func reset_defaults(preserve_account: bool = true) -> bool:
    ensure_loaded()
    var keep := {}
    if preserve_account:
        for k in ["remember_account", "last_user", "last_server", "last_port", "recent_servers"]:
            keep[k] = data.get(k)
    data = defaults()
    for k in keep:
        data[k] = keep[k]
    loaded = true
    return save_options()


static func set_remember_account(enabled: bool, username: String) -> void:
    ensure_loaded()
    data["remember_account"] = bool(enabled)
    data["last_user"] = str(username).strip_edges().substr(0, 16) if enabled else ""
    save_options()


static func remember_server(host: String, port: int) -> void:
    ensure_loaded()
    var h := host.strip_edges().substr(0, 128)
    if h == "":
        return
    var p: int = clampi(port, 1, 65535)
    data["last_server"] = h
    data["last_port"] = p
    var recent: Array = []
    recent.append({"host": h, "port": p})
    for item in (data.get("recent_servers", []) as Array):
        if not (item is Dictionary):
            continue
        if str(item.get("host", "")) == h and int(item.get("port", 0)) == p:
            continue
        recent.append({"host": str(item.get("host", "")), "port": int(item.get("port", 7777))})
        if recent.size() >= MAX_RECENT:
            break
    data["recent_servers"] = recent
    save_options()


# ---------- audio ----------

static func ensure_buses() -> void:
    # Master (0) siempre existe. UI es hija de SFX para que sus sonidos suenen igual
    # que antes y sigan el deslizador de Efectos; Música y Ambiente van a Master.
    for bus_name in ["Music", "Ambience", "SFX", "UI"]:
        if AudioServer.get_bus_index(bus_name) >= 0:
            continue
        var idx := AudioServer.bus_count
        AudioServer.add_bus(idx)
        AudioServer.set_bus_name(idx, bus_name)
        AudioServer.set_bus_send(idx, "SFX" if bus_name == "UI" else "Master")
    var ui_idx := AudioServer.get_bus_index("UI")
    if ui_idx >= 0 and AudioServer.get_bus_send(ui_idx) != "SFX":
        AudioServer.set_bus_send(ui_idx, "SFX")


static func apply_audio() -> void:
    ensure_loaded()
    ensure_buses()
    _apply_bus_volume("SFX", int(data.get("sfx_volume", 80)))
    _apply_bus_volume("Music", int(data.get("music_volume", 60)))
    _apply_bus_volume("Ambience", int(data.get("ambience_volume", 70)))


static func _apply_bus_volume(bus_name: String, volume: int) -> void:
    var idx := AudioServer.get_bus_index(bus_name)
    if idx < 0:
        return
    var v := clampi(volume, 0, 100)
    AudioServer.set_bus_mute(idx, v <= 0)
    AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.0001, float(v) / 100.0)))


# ---------- pantalla y calidad ----------

static func parse_resolution(res: String) -> Vector2i:
    var parts := res.split("x", false)
    if parts.size() != 2:
        return Vector2i(1280, 720)
    return Vector2i(maxi(320, int(parts[0])), maxi(240, int(parts[1])))


static func apply_display(win: Window = null) -> void:
    ensure_loaded()
    if DisplayServer.get_name() == "headless":
        return
    var w: Window = win if win != null else (Engine.get_main_loop() as SceneTree).root if Engine.get_main_loop() is SceneTree else null
    if w == null:
        return
    if bool(data.get("fullscreen", false)):
        w.mode = Window.MODE_FULLSCREEN
    else:
        if w.mode == Window.MODE_FULLSCREEN or w.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
            w.mode = Window.MODE_WINDOWED
        w.size = parse_resolution(str(data.get("resolution", "1280x720")))
    w.content_scale_factor = clampf(float(data.get("ui_scale", 1.0)), 0.8, 2.0)


static func apply_quality(rig) -> void:
    ensure_loaded()
    if rig == null:
        return
    var q := clampi(int(data.get("hd2d_quality", 2)), 0, 2)
    rig.blur = [0.02, 0.04, 0.06][q]
    rig.depth_enabled = q >= 1
    # Calidad Baja (0): sin sombras solares, sin SSAO/glow, sin MSAA y render 3D a media
    # resolución (el HUD se dibuja a resolución completa). Media (1): 0,75 y sin MSAA.
    if rig.sun != null:
        rig.sun.shadow_enabled = q >= 1
    if rig.env != null:
        rig.env.ssao_enabled = q >= 1
        rig.env.glow_enabled = q >= 1
    if rig.camera != null:
        var vp: Viewport = rig.camera.get_viewport()
        if vp != null:
            vp.msaa_3d = Viewport.MSAA_2X if q >= 2 else Viewport.MSAA_DISABLED
            vp.scaling_3d_scale = [0.5, 0.75, 1.0][q]
