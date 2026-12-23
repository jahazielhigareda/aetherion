extends Node
# Pasos por superficie (Fases B y C): reproduce las muestras configuradas en data.json -> footsteps.
# - Local: pool 2D de Sfx (bus SFX) con volumen por superficie, refuerzo al correr y tono +-5 %.
# - Remotos: AudioStreamPlayer3D en bus SFX, atenuacion por distancia con max_distance = 15 m.
# - Fase C: capa mojada con lluvia/tormenta, chapoteo en charcos, cascos de montura (varios golpes
#   por apoyo, con beat_gap) y tintineo metalico suave del equipo pesado al correr.
# Las reglas (muestras, volumen, tono, distancia) estan en data.json -> footsteps.
# Sin repetir la ultima muestra de lo mismo: el local lo recuerda por banco; el remoto usa last_map.

const VOICES_3D := 8
const UNIT_SIZE := 4.0

var fs
var sfx
var players_3d: Array = []
var next_3d := 0
var local_last: Dictionary = {}
var local_last_surface := ""
var local_last_index := -1
var local_played := 0
var remote_played := 0
var wet_played := 0
var puddle_played := 0
var hoof_played := 0
var jingle_played := 0
var pending_local: Array = []
var pending_remote: Array = []
var jingle_cd := 0.0
var last_local_sample := ""
var last_local_surface := ""
var last_local_volume_db := 0.0
var last_local_running := false
var last_local_wet := false
var last_local_puddle := false
var last_local_mounted := false
var last_local_heavy := false
var last_wet_sample := ""
var last_puddle_sample := ""
var last_hoof_sample := ""
var last_jingle_sample := ""
var last_remote_sample := ""
var last_remote_surface := ""
var last_remote_volume_db := 0.0
var last_remote_running := false
var last_remote_wet := false
var last_remote_puddle := false
var last_remote_mounted := false
var last_remote_pos := Vector3.ZERO
var last_remote_heavy := false
var remote_jingle_played := 0
var last_remote_jingle_sample := ""


func setup(sfx_node, footsteps_manager) -> void:
    sfx = sfx_node
    fs = footsteps_manager
    _build_pool()


func _build_pool() -> void:
    if not players_3d.is_empty():
        return
    var bus_idx := AudioServer.get_bus_index("SFX")
    var bus_name: String = str(fs.step_bus) if fs != null else "SFX"
    var dist: float = float(fs.max_distance) if fs != null else 15.0
    for i in VOICES_3D:
        var p := AudioStreamPlayer3D.new()
        if bus_idx >= 0:
            p.bus = bus_name
        p.max_distance = dist
        p.unit_size = UNIT_SIZE
        p.max_db = 0.0
        p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
        add_child(p)
        players_3d.append(p)


func reset_local() -> void:
    local_last.clear()
    pending_local.clear()
    jingle_cd = 0.0
    local_last_surface = ""
    local_last_index = -1


func _exit_tree() -> void:
    for p in players_3d:
        p.stop()
        p.stream = null
    players_3d.clear()
    pending_local.clear()
    pending_remote.clear()


func _process(delta: float) -> void:
    if jingle_cd > 0.0:
        jingle_cd = maxf(0.0, jingle_cd - delta)
    if not pending_local.is_empty():
        for e in pending_local:
            e["t"] = float(e["t"]) - delta
        while not pending_local.is_empty() and float(pending_local[0]["t"]) <= 0.0:
            _play_pending_local(pending_local.pop_front())
    if not pending_remote.is_empty():
        for e in pending_remote:
            e["t"] = float(e["t"]) - delta
        while not pending_remote.is_empty() and float(pending_remote[0]["t"]) <= 0.0:
            var e: Dictionary = pending_remote.pop_front()
            _play_3d(str(e["sample"]), float(e["volume_db"]), e["pos"])


func _emit_local_sel(sel: Dictionary, gap: float) -> bool:
    var sample := str(sel.get("sample", ""))
    if sample == "" or fs == null or sfx == null or not sfx.has(sample):
        return false
    sfx.play(sample, float(sel["volume_db"]), float(fs.pitch_variation), gap)
    return true


func _play_pending_local(e: Dictionary) -> void:
    if fs == null or sfx == null or bool(sfx.muted):
        return
    var sample := str(e.get("sample", ""))
    if sample == "" or not sfx.has(sample):
        return
    sfx.play(sample, float(e["volume_db"]), float(fs.pitch_variation), float(fs.min_gap))
    hoof_played += 1
    last_hoof_sample = sample


func _pick_surface_local(surface_id: String, running: bool) -> Dictionary:
    if fs == null:
        return {}
    var sound_sid: String = str(fs.step_surface_id(surface_id))
    var avoid := int(local_last.get(sound_sid, -1))
    var pick: Dictionary = fs.pick_step_sample(surface_id, avoid)
    var sample := str(pick.get("sample", ""))
    if sample == "":
        return {}
    var use_surface := str(pick.get("surface", surface_id))
    var idx := int(pick.get("index", -1))
    local_last[use_surface] = idx
    local_last_surface = use_surface
    local_last_index = idx
    return {
        "sample": sample,
        "surface": use_surface,
        "index": idx,
        "volume_db": float(fs.step_volume_db(use_surface, running)),
    }


func _pick_bank_local(bank_key: String, running: bool) -> Dictionary:
    if fs == null:
        return {}
    var avoid := int(local_last.get(bank_key, -1))
    var pick: Dictionary = fs.pick_bank_sample(bank_key, avoid)
    var sample := str(pick.get("sample", ""))
    if sample == "":
        return {}
    var idx := int(pick.get("index", -1))
    local_last[bank_key] = idx
    return {
        "sample": sample,
        "surface": bank_key,
        "index": idx,
        "volume_db": float(fs.bank_volume_db(bank_key, running)),
    }


func play_local(surface_id: String, running: bool = false, wet: bool = false, in_puddle: bool = false, mounted: bool = false, heavy: bool = false) -> Dictionary:
    if fs == null or sfx == null or bool(sfx.muted):
        return {}
    var out := {"sample": "", "surface": "", "index": -1, "volume_db": 0.0, "layers": []}
    var main_sel := {}
    var main_bank := "surface"
    if in_puddle:
        main_sel = _pick_bank_local("puddle", running)
        main_bank = "puddle"
    elif mounted:
        main_sel = _pick_bank_local("mount", running)
        main_bank = "mount"
    else:
        main_sel = _pick_surface_local(surface_id, running)
        main_bank = "surface"
    if main_sel.is_empty():
        return {}
    if not _emit_local_sel(main_sel, float(fs.min_gap)):
        return {}
    out["sample"] = str(main_sel["sample"])
    out["surface"] = str(main_sel.get("surface", surface_id))
    out["index"] = int(main_sel.get("index", -1))
    out["volume_db"] = float(main_sel.get("volume_db", 0.0))
    out["main_bank"] = main_bank
    local_played += 1
    last_local_sample = str(out["sample"])
    last_local_surface = str(out["surface"])
    last_local_volume_db = float(out["volume_db"])
    last_local_running = running
    last_local_wet = wet
    last_local_puddle = in_puddle
    last_local_mounted = mounted
    last_local_heavy = heavy
    if main_bank == "puddle":
        puddle_played += 1
        last_puddle_sample = str(out["sample"])
        (out["layers"] as Array).append("puddle")
    elif main_bank == "mount":
        hoof_played += 1
        last_hoof_sample = str(out["sample"])
        (out["layers"] as Array).append("mount")
        # Cadencia de cascos: primer golpe inmediato y los demas con beat_gap.
        var beats := int(fs.mount_beats())
        var gap := float(fs.mount_beat_gap())
        for k in range(1, beats):
            var extra := _pick_bank_local("mount", running)
            if extra.is_empty():
                break
            pending_local.append({"t": gap * float(k), "sample": str(extra["sample"]), "volume_db": float(extra["volume_db"])})
    if wet and not in_puddle:
        var wet_sel := _pick_bank_local("wet", running)
        if not wet_sel.is_empty() and _emit_local_sel(wet_sel, float(fs.min_gap)):
            wet_played += 1
            last_wet_sample = str(wet_sel["sample"])
            out["wet_sample"] = last_wet_sample
            out["wet_index"] = int(wet_sel.get("index", -1))
            out["wet_volume_db"] = float(wet_sel.get("volume_db", 0.0))
            (out["layers"] as Array).append("wet")
    if heavy and running and jingle_cd <= 0.0:
        var j_sel := _pick_bank_local("heavy", false)
        if not j_sel.is_empty() and _emit_local_sel(j_sel, 0.02):
            jingle_played += 1
            last_jingle_sample = str(j_sel["sample"])
            jingle_cd = float(fs.heavy_min_gap())
            out["jingle_sample"] = last_jingle_sample
            out["jingle_index"] = int(j_sel.get("index", -1))
            out["jingle_volume_db"] = float(j_sel.get("volume_db", 0.0))
            (out["layers"] as Array).append("jingle")
    return out


func _pick_surface_remote(surface_id: String, running: bool, avoid_index: int, last_map) -> Dictionary:
    if fs == null:
        return {}
    var sound_sid: String = str(fs.step_surface_id(surface_id))
    var avoid := avoid_index
    if last_map is Dictionary:
        avoid = int(last_map.get(sound_sid, -1))
    var pick: Dictionary = fs.pick_step_sample(surface_id, avoid)
    var sample := str(pick.get("sample", ""))
    if sample == "":
        return {}
    var use_surface := str(pick.get("surface", surface_id))
    var idx := int(pick.get("index", -1))
    if last_map is Dictionary:
        last_map[use_surface] = idx
    return {
        "sample": sample,
        "surface": use_surface,
        "index": idx,
        "volume_db": float(fs.step_volume_db(use_surface, running)),
    }


func _pick_bank_remote(bank_key: String, running: bool, last_map) -> Dictionary:
    if fs == null:
        return {}
    var avoid := -1
    if last_map is Dictionary:
        avoid = int(last_map.get(bank_key, -1))
    var pick: Dictionary = fs.pick_bank_sample(bank_key, avoid)
    var sample := str(pick.get("sample", ""))
    if sample == "":
        return {}
    var idx := int(pick.get("index", -1))
    if last_map is Dictionary:
        last_map[bank_key] = idx
    return {
        "sample": sample,
        "surface": bank_key,
        "index": idx,
        "volume_db": float(fs.bank_volume_db(bank_key, running)),
    }


func _play_3d(sample: String, volume_db: float, pos: Vector3) -> bool:
    if sfx == null or fs == null:
        return false
    var stream: AudioStream = sfx.stream(sample)
    if stream == null:
        return false
    if players_3d.is_empty():
        _build_pool()
    if players_3d.is_empty():
        return false
    var p: AudioStreamPlayer3D = players_3d[next_3d]
    next_3d = (next_3d + 1) % players_3d.size()
    p.stream = stream
    p.global_position = pos
    p.volume_db = volume_db
    p.pitch_scale = float(fs.rand_pitch())
    p.max_distance = float(fs.max_distance)
    var bus_idx := AudioServer.get_bus_index("SFX")
    if bus_idx >= 0:
        p.bus = str(fs.step_bus)
    p.play()
    return true


func play_remote(surface_id: String, running: bool, pos: Vector3, avoid_index: int = -1, wet: bool = false, in_puddle: bool = false, mounted: bool = false, last_map = null, heavy: bool = false) -> Dictionary:
    if fs == null or sfx == null or bool(sfx.muted):
        return {}
    var out := {"sample": "", "surface": "", "index": -1, "volume_db": 0.0, "layers": []}
    var main_sel := {}
    var main_bank := "surface"
    if in_puddle:
        main_sel = _pick_bank_remote("puddle", running, last_map)
        main_bank = "puddle"
    elif mounted:
        main_sel = _pick_bank_remote("mount", running, last_map)
        main_bank = "mount"
    else:
        main_sel = _pick_surface_remote(surface_id, running, avoid_index, last_map)
        main_bank = "surface"
    if main_sel.is_empty():
        return {}
    var sample := str(main_sel["sample"])
    if not _play_3d(sample, float(main_sel["volume_db"]), pos):
        return {}
    out["sample"] = sample
    out["surface"] = str(main_sel.get("surface", surface_id))
    out["index"] = int(main_sel.get("index", -1))
    out["volume_db"] = float(main_sel.get("volume_db", 0.0))
    out["main_bank"] = main_bank
    remote_played += 1
    last_remote_sample = sample
    last_remote_surface = str(out["surface"])
    last_remote_volume_db = float(out["volume_db"])
    last_remote_running = running
    last_remote_wet = wet
    last_remote_puddle = in_puddle
    last_remote_mounted = mounted
    last_remote_heavy = heavy
    last_remote_pos = pos
    if main_bank == "puddle":
        puddle_played += 1
        last_puddle_sample = sample
        (out["layers"] as Array).append("puddle")
    elif main_bank == "mount":
        hoof_played += 1
        last_hoof_sample = sample
        (out["layers"] as Array).append("mount")
        var beats := int(fs.mount_beats())
        var gap := float(fs.mount_beat_gap())
        for k in range(1, beats):
            var extra := _pick_bank_remote("mount", running, last_map)
            if extra.is_empty() or sfx.stream(str(extra["sample"])) == null:
                break
            pending_remote.append({"t": gap * float(k), "sample": str(extra["sample"]), "volume_db": float(extra["volume_db"]), "pos": pos})
    if wet and not in_puddle:
        var wet_sel := _pick_bank_remote("wet", running, last_map)
        if not wet_sel.is_empty() and sfx.stream(str(wet_sel["sample"])) != null:
            if _play_3d(str(wet_sel["sample"]), float(wet_sel["volume_db"]), pos):
                wet_played += 1
                last_wet_sample = str(wet_sel["sample"])
                out["wet_sample"] = last_wet_sample
                out["wet_index"] = int(wet_sel.get("index", -1))
                out["wet_volume_db"] = float(wet_sel.get("volume_db", 0.0))
                (out["layers"] as Array).append("wet")
    if heavy and running:
        var j_cd := 0.0
        if last_map is Dictionary:
            j_cd = float(last_map.get("jingle_cd", 0.0))
        if j_cd <= 0.0:
            var j_sel := _pick_bank_remote("heavy", false, last_map)
            if not j_sel.is_empty() and _play_3d(str(j_sel["sample"]), float(j_sel["volume_db"]), pos):
                remote_jingle_played += 1
                last_remote_jingle_sample = str(j_sel["sample"])
                if last_map is Dictionary:
                    last_map["jingle_cd"] = float(fs.heavy_min_gap())
                out["jingle_sample"] = last_remote_jingle_sample
                out["jingle_index"] = int(j_sel.get("index", -1))
                out["jingle_volume_db"] = float(j_sel.get("volume_db", 0.0))
                (out["layers"] as Array).append("jingle")
    return out
