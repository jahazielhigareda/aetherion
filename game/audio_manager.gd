extends Node
# Gestor de audio central de AETHERION (autoload `AudioManager`).
# Lee la tabla `audio` de data.json: elige el tema base por prioridad
# (jefe > Bruma > estados > zona/hora), añade capas (clima, percusión de combate,
# fases de jefe), aplica fundidos, ducking, silencios de exploración, stingers,
# motivos de los Primordiales, ambiente por zona y fuentes 3D.
# La música es local: solo lee zona, hora, clima y combate ya sincronizados.

const ClientOptions = preload("res://client_options.gd")
const GameData = preload("res://game_data.gd")
const COMBAT_ALIVE := 0
const SILENT_DB := -60.0
const SLOT_COUNT := 2
const LAYER_SLOTS := 6
const MOTIF_RATE := 22050

const DEFAULTS := {
    "crossfade_sec": 2.0,
    "combat_return_fade_sec": 4.0,
    "layer_fade_sec": 2.0,
    "duck_db": 7.0,
    "duck_fade_sec": 0.25,
    "silence_min_sec": 30.0,
    "silence_max_sec": 90.0,
    "state_hold_sec": 3.0,
    "boss_phase_ratios": [0.66, 0.33],
    "default_bus": "Music",
    "test_cue_db": -4.0,
    "test_cues": {},
    "themes": [],
    "stingers": {},
    "ambience": {},
    "motifs": [],
}

signal theme_changed(id: String)
signal layer_changed(group: String, id: String)
signal missing_theme(id: String, path: String)

var config: Dictionary = DEFAULTS.duplicate(true)
var themes: Array = []
var preview = null
var context: Dictionary = {"zone": "", "time": "", "weather": "", "state": ""}
var missing_themes: Array = []
var last_fade_sec := 0.0
var last_layer_fade_sec := 0.0
var last_audition := ""
var last_stinger := ""
var stinger_count := 0
var last_motif := ""
var motif_count := 0
var thunder_count := 0

var _slots: Array = []
var _layer_slots: Array = []
var _layer_state: Dictionary = {}
var _cur_slot := -1
var _current_id := ""
var _current_theme: Dictionary = {}
var _current_exploration := false
var _current_combat := false
var _pending_id := ""
var _pending_t := 0.0
var _silence_left := 0.0
var _ever_played := false
var _duck_manual: Dictionary = {}
var _duck_auto: Dictionary = {}
var _duck_value := 0.0
var _rng := RandomNumberGenerator.new()
var _stream_cache: Dictionary = {}
var _path_cache: Dictionary = {}
var _missing_warned: Dictionary = {}
var _audition_player: AudioStreamPlayer = null
var _stinger_player: AudioStreamPlayer = null
var _motif_player: AudioStreamPlayer = null
var _thunder_player: AudioStreamPlayer = null
var _amb_loops: Array = []
var _amb_sources: Array = []
var _amb_fade_sec := 1.5
var _thunder_def: Dictionary = {}
var _thunder_stream: AudioStream = null
var _thunder_pending := false
var _thunder_delay_left := 0.0
var _motif_cache: Dictionary = {}


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _rng.randomize()
    ClientOptions.ensure_buses()
    ClientOptions.apply_audio()
    _build_players()
    reload_config()


func _exit_tree() -> void:
    stop_all_immediate()
    _clear_ambience_nodes()
    if _audition_player != null:
        _audition_player.stop()
        _audition_player.stream = null
    _stream_cache.clear()
    _motif_cache.clear()


func _build_players() -> void:
    if not _slots.is_empty():
        return
    for i in SLOT_COUNT:
        var p := AudioStreamPlayer.new()
        p.name = "MusicSlot%d" % i
        p.bus = "Music"
        add_child(p)
        p.finished.connect(_on_player_finished.bind(i))
        _slots.append({
            "player": p, "id": "", "theme": {}, "active": false, "stopping": false,
            "from_db": SILENT_DB, "to_db": SILENT_DB, "fade_t": 0.0, "fade_dur": 0.0,
            "exploration": false, "combat": false, "played": 0.0, "length": 0.0,
        })
    for i in LAYER_SLOTS:
        var lp := AudioStreamPlayer.new()
        lp.name = "LayerSlot%d" % i
        lp.bus = "Music"
        add_child(lp)
        _layer_slots.append({
            "player": lp, "id": "", "theme": {}, "group": "", "active": false, "stopping": false,
            "from_db": SILENT_DB, "to_db": SILENT_DB, "fade_t": 0.0, "fade_dur": 0.0,
        })
    _audition_player = AudioStreamPlayer.new()
    _audition_player.name = "Audition"
    _audition_player.bus = "Music"
    add_child(_audition_player)
    _stinger_player = AudioStreamPlayer.new()
    _stinger_player.name = "Stinger"
    _stinger_player.bus = "Music"
    add_child(_stinger_player)
    _motif_player = AudioStreamPlayer.new()
    _motif_player.name = "Motif"
    _motif_player.bus = "Music"
    add_child(_motif_player)
    _thunder_player = AudioStreamPlayer.new()
    _thunder_player.name = "Thunder"
    _thunder_player.bus = "Ambience"
    add_child(_thunder_player)


# ---------- configuración y contexto ----------

func reload_config() -> void:
    GameData.reload()
    configure(GameData.all().get("audio", {}))


func configure(cfg: Dictionary) -> void:
    stop_all_immediate()
    _clear_ambience_nodes()
    config = _sanitize_config(cfg if cfg is Dictionary else {})
    themes = []
    for t in (config.get("themes", []) as Array):
        if t is Dictionary and str(t.get("id", "")) != "":
            themes.append(t)
    _path_cache.clear()
    _missing_warned.clear()
    missing_themes.clear()
    _current_id = ""
    _current_theme = {}
    _pending_id = ""
    _pending_t = 0.0
    _silence_left = 0.0
    _ever_played = false
    _current_exploration = false
    _current_combat = false
    _layer_state.clear()
    _duck_manual.clear()
    _duck_auto.clear()
    _duck_value = 0.0
    last_fade_sec = 0.0
    last_layer_fade_sec = 0.0
    last_audition = ""
    last_stinger = ""
    stinger_count = 0
    last_motif = ""
    motif_count = 0
    thunder_count = 0
    _thunder_pending = false
    _thunder_delay_left = 0.0
    _motif_cache.clear()
    _build_ambience()


func _sanitize_config(cfg: Dictionary) -> Dictionary:
    var out := DEFAULTS.duplicate(true)
    if cfg is Dictionary:
        for k in DEFAULTS.keys():
            if cfg.has(k):
                out[k] = cfg[k]
    out["crossfade_sec"] = maxf(0.0, _num(out, "crossfade_sec", 2.0))
    out["combat_return_fade_sec"] = maxf(0.0, _num(out, "combat_return_fade_sec", 4.0))
    out["layer_fade_sec"] = maxf(0.0, _num(out, "layer_fade_sec", 2.0))
    out["duck_db"] = clampf(_num(out, "duck_db", 7.0), 0.0, 24.0)
    out["duck_fade_sec"] = maxf(0.001, _num(out, "duck_fade_sec", 0.25))
    var sil_lo := maxf(0.0, _num(out, "silence_min_sec", 30.0))
    out["silence_min_sec"] = sil_lo
    out["silence_max_sec"] = maxf(sil_lo, _num(out, "silence_max_sec", 90.0))
    out["state_hold_sec"] = maxf(0.0, _num(out, "state_hold_sec", 3.0))
    out["default_bus"] = str(out.get("default_bus", "Music"))
    out["test_cue_db"] = _num(out, "test_cue_db", -4.0)
    var ratios = out.get("boss_phase_ratios", [0.66, 0.33])
    var clean_ratios: Array = []
    if ratios is Array:
        for r in ratios:
            if typeof(r) == TYPE_INT or typeof(r) == TYPE_FLOAT:
                clean_ratios.append(clampf(float(r), 0.0, 1.0))
    if clean_ratios.is_empty():
        clean_ratios = [0.66, 0.33]
    out["boss_phase_ratios"] = clean_ratios
    if not (out.get("themes", null) is Array):
        out["themes"] = []
    if not (out.get("test_cues", null) is Dictionary):
        out["test_cues"] = {}
    if not (out.get("stingers", null) is Dictionary):
        out["stingers"] = {}
    if not (out.get("ambience", null) is Dictionary):
        out["ambience"] = {}
    if not (out.get("motifs", null) is Array):
        out["motifs"] = []
    return out


func _num(d: Dictionary, key: String, fallback: float) -> float:
    var v = d.get(key, fallback)
    if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
        return float(v)
    return fallback


func attach_preview(p) -> void:
    preview = p
    if p == null:
        _duck_auto = {}
        set_context({"zone": "", "time": "", "weather": "", "state": "menu"})


func set_context(ctx: Dictionary) -> void:
    if ctx == null:
        return
    var next := {"zone": "", "time": "", "weather": "", "state": ""}
    for k in ctx.keys():
        next[str(k)] = str(ctx[k])
    context = next


func _augment_context() -> void:
    if str(context.get("state", "")) == "boss" and context.has("boss_hp_ratio"):
        var ratios = config.get("boss_phase_ratios", [0.66, 0.33])
        var phase := 1
        if ratios is Array:
            for r in ratios:
                if float(context.get("boss_hp_ratio", "1")) <= float(r):
                    phase += 1
        context["boss_phase"] = str(clampi(phase, 1, 3))


func _process(delta: float) -> void:
    if preview != null and not is_instance_valid(preview):
        preview = null
        _duck_auto = {}
    if preview != null:
        if preview.has_method("audio_context"):
            set_context(preview.audio_context())
        if preview.has_method("audio_duck_sources"):
            var src = preview.audio_duck_sources()
            _duck_auto = src if src is Dictionary else {}
    advance(delta)


# ---------- selección por datos ----------

func _conditions_match(cond, ctx: Dictionary) -> bool:
    if not (cond is Dictionary):
        return true
    for k in cond.keys():
        var want = cond[k]
        var have := str(ctx.get(str(k), ""))
        if want is Array:
            var ok := false
            for w in want:
                if str(w) == have:
                    ok = true
                    break
            if not ok:
                return false
        elif str(want) != have:
            return false
    return true


func _theme_path(theme: Dictionary) -> String:
    var f := str(theme.get("file", ""))
    if f != "" and _path_exists(f):
        return f
    var m := str(theme.get("marker", ""))
    if m != "" and _path_exists(m):
        return m
    return ""


func _path_exists(path: String) -> bool:
    if not _path_cache.has(path):
        _path_cache[path] = ResourceLoader.exists(path)
    return bool(_path_cache[path])


func _warn_missing(def: Dictionary) -> void:
    var id := str(def.get("id", "?"))
    var path := str(def.get("file", ""))
    if path == "":
        path = str(def.get("marker", ""))
    if _missing_warned.has(id):
        return
    _missing_warned[id] = true
    missing_themes.append(id)
    push_warning("AudioManager: falta el archivo de audio de '%s' (%s); se omite." % [id, path])
    missing_theme.emit(id, path)


func select_theme(ctx: Dictionary) -> Dictionary:
    var best: Dictionary = {}
    var best_pri := 0.0
    var best_found := false
    for th in themes:
        if bool(th.get("layer", false)):
            continue
        if not _conditions_match(th.get("conditions", {}), ctx):
            continue
        if _theme_path(th) == "":
            _warn_missing(th)
            continue
        var pri := float(th.get("priority", 0))
        if not best_found or pri > best_pri:
            best = th
            best_pri = pri
            best_found = true
    return best


func resolve_layers(ctx: Dictionary, base_theme: Dictionary) -> Array:
    var out: Array = []
    if base_theme.is_empty():
        return out
    var base_cat := str(base_theme.get("category", ""))
    var groups: Dictionary = {}
    for th in themes:
        if not bool(th.get("layer", false)):
            continue
        if not _conditions_match(th.get("conditions", {}), ctx):
            continue
        var allow = th.get("allow_base_categories", null)
        if allow is Array and not (allow as Array).has(base_cat):
            continue
        if _theme_path(th) == "":
            _warn_missing(th)
            continue
        var grp := str(th.get("layer_group", "default"))
        var pri := float(th.get("priority", 0))
        if not groups.has(grp) or pri > float(groups[grp]["priority"]):
            groups[grp] = {"theme": th, "priority": pri}
    for grp in groups.keys():
        out.append(groups[grp]["theme"])
    return out


func _layer_theme_by_id(id: String) -> Dictionary:
    for th in themes:
        if bool(th.get("layer", false)) and str(th.get("id", "")) == id:
            return th
    return {}


# ---------- reloj y estados ----------

func advance(delta: float) -> void:
    delta = maxf(0.0, delta)
    _augment_context()
    _update_duck(delta)
    _advance_slots(delta)
    _advance_layers(delta)
    if _silence_left > 0.0:
        _silence_left = maxf(0.0, _silence_left - delta)
    var cand := select_theme(context)
    var cand_id := str(cand.get("id", ""))
    if cand_id != _pending_id:
        _pending_id = cand_id
        _pending_t = 0.0
    if _pending_id != "":
        _pending_t += delta
    var hold := float(config.get("state_hold_sec", 3.0))
    if not (_ever_played and cand_id != _current_id and _pending_t < hold):
        if cand_id != _current_id:
            if cand_id == "":
                if _current_id != "":
                    _fade_out_current(float(config.get("crossfade_sec", 2.0)))
            else:
                var cand_exploration := bool(cand.get("exploration", false))
                if not (cand_exploration and _silence_left > 0.0):
                    var fade := float(config.get("crossfade_sec", 2.0))
                    var cand_zone := cand_exploration or str(cand.get("category", "")) == "zone"
                    if cand_zone and _current_combat:
                        fade = float(config.get("combat_return_fade_sec", 4.0))
                    if not cand_exploration:
                        _silence_left = 0.0
                    _apply_theme(cand, fade)
    _update_layer_targets(delta)
    _update_ambience(delta)
    _update_amb_sources()
    _update_thunder(delta)


func _apply_theme(theme: Dictionary, fade: float) -> void:
    if _slots.is_empty():
        return
    var base := _get_stream(theme)
    if base == null:
        return
    var new_slot := 0
    if _cur_slot >= 0:
        new_slot = 1 - _cur_slot
    else:
        for i in _slots.size():
            if not bool(_slots[i]["active"]):
                new_slot = i
                break
    var ns: Dictionary = _slots[new_slot]
    var p: AudioStreamPlayer = ns["player"]
    if p == null:
        return
    p.stop()
    var bus := str(theme.get("bus", config.get("default_bus", "Music")))
    if AudioServer.get_bus_index(bus) < 0:
        bus = str(config.get("default_bus", "Music"))
    var prepared := _prepare_stream(base, bool(theme.get("loop", true)))
    var target_db := float(theme.get("volume_db", 0.0))
    p.bus = bus
    p.stream = prepared
    p.volume_db = (target_db if fade <= 0.0 else SILENT_DB) - _duck_value
    p.play()
    ns["id"] = str(theme.get("id", ""))
    ns["theme"] = theme
    ns["active"] = true
    ns["stopping"] = false
    ns["from_db"] = SILENT_DB
    ns["to_db"] = target_db
    ns["fade_t"] = 0.0
    ns["fade_dur"] = maxf(0.0, fade)
    ns["exploration"] = bool(theme.get("exploration", false))
    ns["combat"] = str(theme.get("category", "")) in ["combat", "boss"]
    ns["played"] = 0.0
    ns["length"] = maxf(0.001, prepared.get_length())
    for i in _slots.size():
        if i == new_slot:
            continue
        if bool(_slots[i]["active"]):
            _begin_fade_out(i, fade)
    _cur_slot = new_slot
    _current_id = str(theme.get("id", ""))
    _current_theme = theme
    _current_exploration = bool(theme.get("exploration", false))
    _current_combat = str(theme.get("category", "")) in ["combat", "boss"]
    _ever_played = true
    _pending_t = 0.0
    last_fade_sec = maxf(0.0, fade)
    theme_changed.emit(_current_id)


func _get_stream(theme: Dictionary) -> AudioStream:
    var path := _theme_path(theme)
    if path == "":
        _warn_missing(theme)
        return null
    if not _stream_cache.has(path):
        _stream_cache[path] = load(path) if ResourceLoader.exists(path) else null
    var base = _stream_cache[path]
    if base == null or not (base is AudioStream):
        _warn_missing(theme)
        return null
    return base


func _prepare_stream(base: AudioStream, loop_flag: bool) -> AudioStream:
    var s: AudioStream = base.duplicate()
    if s is AudioStreamOggVorbis:
        s.loop = loop_flag
    elif s is AudioStreamMP3:
        s.loop = loop_flag
    elif s is AudioStreamWAV:
        s.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop_flag else AudioStreamWAV.LOOP_DISABLED
        if loop_flag:
            s.loop_begin = 0
            var frames := int(round(s.get_length() * float(s.mix_rate)))
            s.loop_end = maxi(1, frames)
    return s


# ---------- capas (clima, combate, fases de jefe) ----------

func _active_layer_id(group: String) -> String:
    for s in _layer_slots:
        if bool(s["active"]) and not bool(s["stopping"]) and str(s["group"]) == group:
            return str(s["id"])
    return ""


func _layer_base_db(i: int) -> float:
    var s: Dictionary = _layer_slots[i]
    var dur := float(s["fade_dur"])
    var k := 1.0 if dur <= 0.0 else clampf(float(s["fade_t"]) / dur, 0.0, 1.0)
    return lerpf(float(s["from_db"]), float(s["to_db"]), k)


func _reset_layer_slot(i: int) -> void:
    var s: Dictionary = _layer_slots[i]
    var p = s.get("player", null)
    if p != null:
        p.stop()
        p.stream = null
    s["id"] = ""
    s["theme"] = {}
    s["group"] = ""
    s["active"] = false
    s["stopping"] = false
    s["from_db"] = SILENT_DB
    s["to_db"] = SILENT_DB
    s["fade_t"] = 0.0
    s["fade_dur"] = 0.0


func _begin_layer_fade_out(i: int, fade: float) -> void:
    if i < 0 or i >= _layer_slots.size():
        return
    var s: Dictionary = _layer_slots[i]
    if not bool(s["active"]):
        return
    s["from_db"] = _layer_base_db(i)
    s["to_db"] = SILENT_DB
    s["fade_t"] = 0.0
    s["fade_dur"] = maxf(0.0, fade)
    s["stopping"] = true
    if float(s["fade_dur"]) <= 0.0:
        _reset_layer_slot(i)


func _fade_out_layer_group(group: String, fade: float) -> void:
    for i in _layer_slots.size():
        var s: Dictionary = _layer_slots[i]
        if bool(s["active"]) and not bool(s["stopping"]) and str(s["group"]) == group:
            _begin_layer_fade_out(i, fade)


func _stop_all_layers(fade: float) -> void:
    for i in _layer_slots.size():
        var s: Dictionary = _layer_slots[i]
        if bool(s["active"]) and not bool(s["stopping"]):
            _begin_layer_fade_out(i, fade)


func _apply_layer(theme: Dictionary) -> void:
    if _layer_slots.is_empty():
        return
    var base := _get_stream(theme)
    if base == null:
        return
    var new_i := -1
    for i in _layer_slots.size():
        if not bool(_layer_slots[i]["active"]):
            new_i = i
            break
    if new_i < 0:
        return
    var group := str(theme.get("layer_group", "default"))
    var fade := maxf(0.0, float(theme.get("fade_sec", config.get("layer_fade_sec", config.get("crossfade_sec", 2.0)))))
    var ns: Dictionary = _layer_slots[new_i]
    var p: AudioStreamPlayer = ns["player"]
    if p == null:
        return
    p.stop()
    var bus := str(theme.get("bus", config.get("default_bus", "Music")))
    if AudioServer.get_bus_index(bus) < 0:
        bus = str(config.get("default_bus", "Music"))
    var prepared := _prepare_stream(base, bool(theme.get("loop", true)))
    var target_db := float(theme.get("volume_db", 0.0))
    p.bus = bus
    p.stream = prepared
    p.volume_db = (target_db if fade <= 0.0 else SILENT_DB) - _duck_value
    p.play()
    ns["id"] = str(theme.get("id", ""))
    ns["theme"] = theme
    ns["group"] = group
    ns["active"] = true
    ns["stopping"] = false
    ns["from_db"] = SILENT_DB
    ns["to_db"] = target_db
    ns["fade_t"] = 0.0
    ns["fade_dur"] = fade
    for i in _layer_slots.size():
        if i == new_i:
            continue
        var os: Dictionary = _layer_slots[i]
        if bool(os["active"]) and not bool(os["stopping"]) and str(os["group"]) == group:
            _begin_layer_fade_out(i, fade)
    last_layer_fade_sec = fade
    layer_changed.emit(group, str(theme.get("id", "")))


func _advance_layers(delta: float) -> void:
    for i in _layer_slots.size():
        var s: Dictionary = _layer_slots[i]
        if not bool(s["active"]):
            continue
        var p: AudioStreamPlayer = s["player"]
        if p == null:
            continue
        s["fade_t"] = float(s["fade_t"]) + delta
        var base_db := _layer_base_db(i)
        if bool(s["stopping"]):
            if float(s["fade_t"]) >= float(s["fade_dur"]):
                _reset_layer_slot(i)
                continue
        p.volume_db = base_db - _duck_value


func _update_layer_targets(delta: float) -> void:
    var targets: Array = []
    if _current_id != "" and _cur_slot >= 0 and _silence_left <= 0.0:
        targets = resolve_layers(context, _current_theme)
    elif _current_id == "" and _silence_left > 0.0 and str(context.get("state", "")) == "combat":
        # En silencio de exploracion, el combate si suena como capa sobre la zona.
        targets = resolve_layers(context, {"category": "zone"})
    var target_map: Dictionary = {}
    for th in targets:
        if th is Dictionary:
            target_map[str(th.get("layer_group", "default"))] = th
    var groups: Dictionary = {}
    for g in _layer_state.keys():
        groups[g] = true
    for g in target_map.keys():
        groups[g] = true
    for s in _layer_slots:
        if bool(s["active"]) and not bool(s["stopping"]) and str(s["group"]) != "":
            groups[str(s["group"])] = true
    var hold := float(config.get("state_hold_sec", 3.0))
    for g in groups.keys():
        var want_id := str(target_map[g].get("id", "")) if target_map.has(g) else ""
        if not _layer_state.has(g):
            _layer_state[g] = {"pending_id": want_id, "pending_t": 0.0}
        var entry: Dictionary = _layer_state[g]
        if want_id != str(entry.get("pending_id", "")):
            entry["pending_id"] = want_id
            entry["pending_t"] = 0.0
        entry["pending_t"] = float(entry["pending_t"]) + delta
        var cur_id := _active_layer_id(g)
        if want_id == cur_id:
            continue
        if float(entry["pending_t"]) < hold:
            continue
        if want_id == "":
            var fade := float(config.get("layer_fade_sec", 2.0))
            var old_theme := _layer_theme_by_id(cur_id)
            if str(old_theme.get("category", "")) == "combat":
                fade = float(config.get("combat_return_fade_sec", 4.0))
            _fade_out_layer_group(g, fade)
            last_layer_fade_sec = fade
        else:
            _apply_layer(target_map[g])


# ---------- fundidos, ducking y silencios ----------

func _update_duck(delta: float) -> void:
    var max_duck := float(config.get("duck_db", 7.0))
    var want := max_duck if is_ducked() else 0.0
    var rate := max_duck / maxf(0.001, float(config.get("duck_fade_sec", 0.25)))
    _duck_value = move_toward(_duck_value, want, rate * delta)


func duck(source: String, enabled: bool) -> void:
    if source == "":
        return
    if enabled:
        _duck_manual[source] = true
    else:
        _duck_manual.erase(source)


func is_ducked() -> bool:
    for k in _duck_manual.keys():
        if bool(_duck_manual[k]):
            return true
    for k in _duck_auto.keys():
        if bool(_duck_auto[k]):
            return true
    return false


func _slot_base_db(i: int) -> float:
    var s: Dictionary = _slots[i]
    var dur := float(s["fade_dur"])
    var k := 1.0 if dur <= 0.0 else clampf(float(s["fade_t"]) / dur, 0.0, 1.0)
    return lerpf(float(s["from_db"]), float(s["to_db"]), k)


func _begin_fade_out(i: int, fade: float) -> void:
    if i < 0 or i >= _slots.size():
        return
    var s: Dictionary = _slots[i]
    if not bool(s["active"]):
        return
    s["from_db"] = _slot_base_db(i)
    s["to_db"] = SILENT_DB
    s["fade_t"] = 0.0
    s["fade_dur"] = maxf(0.0, fade)
    s["stopping"] = true
    if float(s["fade_dur"]) <= 0.0:
        _reset_slot(i)


func _reset_slot(i: int) -> void:
    var s: Dictionary = _slots[i]
    var p = s.get("player", null)
    if p != null:
        p.stop()
        p.stream = null
    s["id"] = ""
    s["theme"] = {}
    s["active"] = false
    s["stopping"] = false
    s["from_db"] = SILENT_DB
    s["to_db"] = SILENT_DB
    s["fade_t"] = 0.0
    s["fade_dur"] = 0.0
    s["exploration"] = false
    s["combat"] = false
    s["played"] = 0.0
    s["length"] = 0.0


func _fade_out_current(fade: float) -> void:
    if _cur_slot >= 0 and _cur_slot < _slots.size() and bool(_slots[_cur_slot]["active"]):
        _begin_fade_out(_cur_slot, fade)
    _cur_slot = -1
    _current_id = ""
    _current_theme = {}
    _current_exploration = false
    _current_combat = false
    _pending_t = 0.0


func _advance_slots(delta: float) -> void:
    for i in _slots.size():
        var s: Dictionary = _slots[i]
        if not bool(s["active"]):
            continue
        var p: AudioStreamPlayer = s["player"]
        if p == null:
            continue
        s["fade_t"] = float(s["fade_t"]) + delta
        var base_db := _slot_base_db(i)
        if bool(s["stopping"]):
            if float(s["fade_t"]) >= float(s["fade_dur"]):
                _reset_slot(i)
                continue
            p.volume_db = base_db - _duck_value
            continue
        p.volume_db = base_db - _duck_value
        s["played"] = float(s["played"]) + delta
        if bool(s["exploration"]) and i == _cur_slot and float(s["played"]) >= float(s["length"]):
            _on_exploration_finished(i)


func _on_player_finished(slot_i: int) -> void:
    if slot_i < 0 or slot_i >= _slots.size():
        return
    var s: Dictionary = _slots[slot_i]
    if not bool(s["active"]) or bool(s["stopping"]):
        return
    if slot_i == _cur_slot and bool(s["exploration"]):
        _on_exploration_finished(slot_i)


func _on_exploration_finished(slot_i: int) -> void:
    if slot_i != _cur_slot or slot_i < 0 or slot_i >= _slots.size():
        return
    var s: Dictionary = _slots[slot_i]
    if not bool(s["active"]) or bool(s["stopping"]):
        return
    _reset_slot(slot_i)
    _cur_slot = -1
    _current_id = ""
    _current_theme = {}
    _current_exploration = false
    _current_combat = false
    _pending_t = 0.0
    _stop_all_layers(1.0)
    _layer_state.clear()
    var lo := float(config.get("silence_min_sec", 30.0))
    var hi := maxf(lo, float(config.get("silence_max_sec", 90.0)))
    _silence_left = _rng.randf_range(lo, hi)


func stop_all_immediate() -> void:
    for i in _slots.size():
        _reset_slot(i)
    for i in _layer_slots.size():
        _reset_layer_slot(i)
    _cur_slot = -1
    _current_id = ""
    _current_theme = {}
    _current_exploration = false
    _current_combat = false
    _pending_id = ""
    _pending_t = 0.0
    _silence_left = 0.0
    _ever_played = false
    _layer_state.clear()
    _thunder_pending = false
    _thunder_delay_left = 0.0
    if _stinger_player != null:
        _stinger_player.stop()
        _stinger_player.stream = null
    if _motif_player != null:
        _motif_player.stop()
        _motif_player.stream = null
    if _thunder_player != null:
        _thunder_player.stop()
        _thunder_player.stream = null
    for e in _amb_loops:
        var p = e.get("player", null)
        if p != null:
            p.stop()
            p.volume_db = SILENT_DB
        e["active"] = false
        e["stopping"] = false
        e["fade_t"] = 0.0
        e["fade_dur"] = 0.0
        e["from_db"] = SILENT_DB
        e["to_db"] = SILENT_DB
    for src in _amb_sources:
        var p3 = src.get("player", null)
        if p3 != null:
            p3.stop()


# ---------- ambiente ----------

func _clear_ambience_nodes() -> void:
    for e in _amb_loops:
        var p = e.get("player", null)
        if p != null:
            p.stop()
            p.stream = null
            p.queue_free()
    _amb_loops.clear()
    for src in _amb_sources:
        var p3 = src.get("player", null)
        if p3 != null:
            p3.stop()
            p3.stream = null
            p3.queue_free()
    _amb_sources.clear()
    _thunder_stream = null
    _thunder_def = {}


func _build_ambience() -> void:
    var amb = config.get("ambience", {})
    if not (amb is Dictionary):
        return
    _amb_fade_sec = maxf(0.0, _num(amb, "fade_sec", 1.5))
    var loops = amb.get("loops", [])
    if loops is Array:
        for def in loops:
            if not (def is Dictionary) or str(def.get("id", "")) == "":
                continue
            var st := _get_stream(def)
            if st == null:
                continue
            var p := AudioStreamPlayer.new()
            p.name = "AmbLoop_" + str(def.get("id", ""))
            var bus := str(def.get("bus", "Ambience"))
            p.bus = bus if AudioServer.get_bus_index(bus) >= 0 else "Ambience"
            p.stream = _prepare_stream(st, true)
            p.volume_db = SILENT_DB
            add_child(p)
            _amb_loops.append({
                "def": def, "id": str(def.get("id", "")), "player": p, "active": false,
                "stopping": false, "from_db": SILENT_DB, "to_db": SILENT_DB, "fade_t": 0.0, "fade_dur": 0.0,
            })
    var sources = amb.get("sources", [])
    if sources is Array:
        for def in sources:
            if not (def is Dictionary) or str(def.get("id", "")) == "":
                continue
            var st := _get_stream(def)
            if st == null:
                continue
            var p3 := AudioStreamPlayer3D.new()
            p3.name = "Amb3D_" + str(def.get("id", ""))
            var bus3 := str(def.get("bus", "Ambience"))
            p3.bus = bus3 if AudioServer.get_bus_index(bus3) >= 0 else "Ambience"
            p3.stream = _prepare_stream(st, true)
            var pos = def.get("pos", [0.0, 0.0, 0.0])
            if pos is Array and pos.size() >= 3:
                p3.position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
            p3.volume_db = float(def.get("volume_db", 0.0))
            p3.unit_size = maxf(0.1, float(def.get("unit_size", 4.0)))
            p3.max_distance = maxf(1.0, float(def.get("max_distance", 28.0)))
            p3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
            add_child(p3)
            _amb_sources.append({"def": def, "id": str(def.get("id", "")), "player": p3})
    var thunder = amb.get("thunder", {})
    if thunder is Dictionary and str(thunder.get("id", "")) != "":
        _thunder_def = thunder
        _thunder_stream = _get_stream(thunder)


func _amb_base_db(e: Dictionary) -> float:
    var dur := float(e["fade_dur"])
    var k := 1.0 if dur <= 0.0 else clampf(float(e["fade_t"]) / dur, 0.0, 1.0)
    return lerpf(float(e["from_db"]), float(e["to_db"]), k)


func _update_ambience(delta: float) -> void:
    for e in _amb_loops:
        var def: Dictionary = e["def"]
        var want := _conditions_match(def.get("conditions", {}), context)
        var fade := maxf(0.0, float(def.get("fade_sec", _amb_fade_sec)))
        var target := float(def.get("volume_db", -8.0))
        var p: AudioStreamPlayer = e["player"]
        if want:
            if not bool(e["active"]):
                e["active"] = true
                e["stopping"] = false
                e["from_db"] = SILENT_DB
                e["to_db"] = target
                e["fade_t"] = 0.0
                e["fade_dur"] = fade
                p.volume_db = SILENT_DB
                if not p.playing:
                    p.play()
            elif bool(e["stopping"]):
                e["from_db"] = _amb_base_db(e)
                e["to_db"] = target
                e["fade_t"] = 0.0
                e["fade_dur"] = fade
                e["stopping"] = false
        elif bool(e["active"]) and not bool(e["stopping"]):
            e["stopping"] = true
            e["from_db"] = _amb_base_db(e)
            e["to_db"] = SILENT_DB
            e["fade_t"] = 0.0
            e["fade_dur"] = fade
        if not bool(e["active"]):
            continue
        e["fade_t"] = float(e["fade_t"]) + delta
        var base_db := _amb_base_db(e)
        if bool(e["stopping"]):
            if float(e["fade_t"]) >= float(e["fade_dur"]):
                p.stop()
                e["active"] = false
                e["stopping"] = false
                e["fade_t"] = 0.0
                e["fade_dur"] = 0.0
                continue
        p.volume_db = base_db


func _update_amb_sources() -> void:
    for src in _amb_sources:
        var p: AudioStreamPlayer3D = src["player"]
        var want := _conditions_match(src["def"].get("conditions", {}), context)
        if want:
            if not p.playing:
                p.play()
        elif p.playing:
            p.stop()


func on_lightning() -> void:
    if _thunder_stream == null or _thunder_player == null:
        return
    _thunder_pending = true
    _thunder_delay_left = maxf(0.0, float(_thunder_def.get("delay_sec", 0.25)))


func _update_thunder(delta: float) -> void:
    if not _thunder_pending:
        return
    _thunder_delay_left -= delta
    if _thunder_delay_left > 0.0:
        return
    _thunder_pending = false
    if _thunder_stream == null or _thunder_player == null:
        return
    _thunder_player.stop()
    _thunder_player.stream = _prepare_stream(_thunder_stream, false)
    _thunder_player.bus = str(_thunder_def.get("bus", "Ambience"))
    _thunder_player.volume_db = float(_thunder_def.get("volume_db", -3.0))
    _thunder_player.play()
    thunder_count += 1


func active_ambience_ids() -> Array:
    var out: Array = []
    for e in _amb_loops:
        if bool(e["active"]) and not bool(e["stopping"]):
            out.append(str(e["id"]))
    return out


func active_source_ids() -> Array:
    var out: Array = []
    for src in _amb_sources:
        var p = src.get("player", null)
        if p != null and p.playing:
            out.append(str(src["id"]))
    return out


func ambience_db(id: String) -> float:
    for e in _amb_loops:
        if str(e["id"]) == id and bool(e["active"]):
            return (e["player"] as AudioStreamPlayer).volume_db
    return SILENT_DB


# ---------- stingers y motivos ----------

func play_stinger(id: String) -> bool:
    var defs = config.get("stingers", {})
    if not (defs is Dictionary) or not defs.has(id):
        return false
    var def = defs[id]
    if def is String:
        def = {"id": id, "file": str(def)}
    if not (def is Dictionary):
        return false
    if not def.has("id"):
        def = def.duplicate()
        def["id"] = id
    var st := _get_stream(def)
    if st == null or _stinger_player == null:
        return false
    _stinger_player.stop()
    _stinger_player.stream = _prepare_stream(st, false)
    var bus := str(def.get("bus", "Music"))
    _stinger_player.bus = bus if AudioServer.get_bus_index(bus) >= 0 else "Music"
    _stinger_player.volume_db = float(def.get("volume_db", 0.0))
    _stinger_player.play()
    last_stinger = id
    stinger_count += 1
    return true


func motif_ids() -> Array:
    var out: Array = []
    var arr = config.get("motifs", [])
    if arr is Array:
        for m in arr:
            if m is Dictionary and str(m.get("id", "")) != "":
                out.append(str(m.get("id", "")))
    return out


func motif_def(id: String) -> Dictionary:
    var arr = config.get("motifs", [])
    if arr is Array:
        for m in arr:
            if m is Dictionary and str(m.get("id", "")) == id:
                return m
    return {}


func motif_stream(id: String) -> AudioStreamWAV:
    if _motif_cache.has(id):
        return _motif_cache[id]
    var m := motif_def(id)
    if m.is_empty():
        return null
    var notes_v = m.get("notes", [])
    if not (notes_v is Array) or notes_v.is_empty():
        return null
    var notes: Array = notes_v
    var note_sec := maxf(0.05, float(m.get("note_sec", 0.42)))
    var sr := maxi(8000, int(m.get("mix_rate", MOTIF_RATE)))
    var per := int(round(note_sec * float(sr)))
    var total: int = per * notes.size()
    var data := PackedByteArray()
    data.resize(total * 2)
    for ni in notes.size():
        var hz := float(notes[ni])
        if hz <= 0.0:
            continue
        for si in per:
            var t := float(si) / float(sr)
            var env := exp(-1.5 * t)
            if t < 0.015:
                env *= t / 0.015
            var rel := note_sec - t
            if rel < 0.07:
                env *= maxf(0.0, rel / 0.07)
            var v := (sin(TAU * hz * t) + 0.22 * sin(TAU * hz * 2.0 * t)) * env * 0.32
            data.encode_s16((ni * per + si) * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
    var w := AudioStreamWAV.new()
    w.format = AudioStreamWAV.FORMAT_16_BITS
    w.mix_rate = sr
    w.stereo = false
    w.data = data
    w.loop_mode = AudioStreamWAV.LOOP_DISABLED
    _motif_cache[id] = w
    return w


func play_motif(id: String) -> bool:
    var m := motif_def(id)
    if m.is_empty():
        return false
    var stream := motif_stream(id)
    if stream == null or _motif_player == null:
        return false
    _motif_player.stop()
    _motif_player.stream = stream
    var bus := str(m.get("bus", "Music"))
    _motif_player.bus = bus if AudioServer.get_bus_index(bus) >= 0 else "Music"
    _motif_player.volume_db = float(m.get("volume_db", -4.0))
    _motif_player.play()
    last_motif = id
    motif_count += 1
    return true


# ---------- sonidos de prueba y consultas ----------

func audition_bus(bus_name: String) -> bool:
    var cues = config.get("test_cues", {})
    var path := ""
    if cues is Dictionary:
        path = str(cues.get(bus_name, ""))
    if bus_name == "" or AudioServer.get_bus_index(bus_name) < 0:
        push_warning("AudioManager: el bus de audio '%s' no existe." % bus_name)
        return false
    if path == "" or not ResourceLoader.exists(path):
        push_warning("AudioManager: falta el sonido de prueba del bus %s (%s)." % [bus_name, path])
        return false
    var st = load(path)
    if not (st is AudioStream):
        push_warning("AudioManager: no se pudo cargar el sonido de prueba del bus %s (%s)." % [bus_name, path])
        return false
    if _audition_player == null:
        _build_players()
    if _audition_player == null:
        return false
    _audition_player.stop()
    _audition_player.bus = bus_name
    _audition_player.stream = st
    _audition_player.volume_db = float(config.get("test_cue_db", -4.0))
    _audition_player.play()
    last_audition = bus_name
    return true


func current_id() -> String:
    return _current_id


func current_theme() -> Dictionary:
    return _current_theme.duplicate(true)


func current_db() -> float:
    if _cur_slot < 0 or _cur_slot >= _slots.size():
        return SILENT_DB
    var p: AudioStreamPlayer = _slots[_cur_slot]["player"]
    return p.volume_db if p != null else SILENT_DB


func current_length() -> float:
    if _cur_slot < 0 or _cur_slot >= _slots.size():
        return 0.0
    return float(_slots[_cur_slot]["length"])


func active_layer_ids() -> Array:
    var out: Array = []
    for s in _layer_slots:
        if bool(s["active"]) and not bool(s["stopping"]):
            out.append(str(s["id"]))
    return out


func layer_db(id: String) -> float:
    for s in _layer_slots:
        if bool(s["active"]) and not bool(s["stopping"]) and str(s["id"]) == id:
            return (s["player"] as AudioStreamPlayer).volume_db
    return SILENT_DB


func silence_left() -> float:
    return _silence_left


func missing_ids() -> Array:
    return missing_themes.duplicate()
