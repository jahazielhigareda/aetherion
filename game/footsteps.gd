extends RefCounted
# Pasos por superficie (Fase A): zonas de suelo configurables en data.json -> "footsteps".
# El mundo son bloques sin texturas, asi que el tipo de suelo se define con zonas
# (rectangulos o poligonos con prioridad) sin tocar world.json.
#
# Consulta unica: surface_at(x, z) (y su envoltura surface_at_pos(pos)).
# Cache: cada celda de cache_cell_size se guarda solo si esta entera dentro/fuera de
# todas las zonas; las celdas que cruzan un borde (mixtas) se calculan siempre para no
# devolver una superficie incorrecta cerca de un borde.

const GameData = preload("res://game_data.gd")

const FALLBACK_SURFACE := "hierba"
const FALLBACK_CELL := 0.5
const DEFAULT_DEFS := {
    "hierba": {"name": "Hierba", "color": "#4f8a4a"},
    "tierra": {"name": "Tierra", "color": "#9a7348"},
    "piedra": {"name": "Piedra", "color": "#9aa0a8"},
    "madera": {"name": "Madera", "color": "#c08a4e"},
    "barro": {"name": "Barro", "color": "#5d4630"},
    "agua_poco_profunda": {"name": "Agua poco profunda", "color": "#3f93b5"},
}

const DEFAULT_STEP_VOLUME_DB := -4.0
const DEFAULT_STEP_BUS := "SFX"
const DEFAULT_MAX_DISTANCE := 15.0
const DEFAULT_PITCH_VARIATION := 0.05
const DEFAULT_VOLUME_VARIATION_DB := 1.0
const DEFAULT_RUN_BOOST_DB := 2.0
const DEFAULT_MIN_GAP := 0.06
const DEFAULT_SUPPORT_FRAMES := [1, 3]
const DEFAULT_WET_THRESHOLD := 0.30
const DEFAULT_STORM_WET_FACTOR := 0.35
const DEFAULT_PUDDLE_THRESHOLD := 0.35
const DEFAULT_WET_VOLUME_DB := -7.0
const DEFAULT_PUDDLE_VOLUME_DB := -3.5
const DEFAULT_MOUNT_VOLUME_DB := -4.0
const DEFAULT_HOOF_BEATS := 2
const DEFAULT_HOOF_GAP := 0.085
const DEFAULT_HEAVY_VOLUME_DB := -12.0
const DEFAULT_HEAVY_MIN_GAP := 0.14
const DEFAULT_HEAVY_MIN_PIECES := 1
const BANK_KEYS := ["wet", "puddle", "mount", "heavy"]
const SAMPLE_DIR := "res://assets/sfx/"

var default_surface := FALLBACK_SURFACE
var cache_cell := FALLBACK_CELL
var surface_defs: Dictionary = {}
var zones: Array = []       # ordenadas: mayor prioridad primero; a igual prioridad, la definida despues
var zones_raw: Array = []   # orden de data.json (visor de depuracion)
var warnings: Array = []
var cache: Dictionary = {}
var mixed: Dictionary = {}
var cache_hits := 0
var cache_misses := 0
var queries := 0
# Fase B: ajustes de sonido de pasos (data.json -> footsteps).
var step_bus := DEFAULT_STEP_BUS
var max_distance := DEFAULT_MAX_DISTANCE
var pitch_variation := DEFAULT_PITCH_VARIATION
var volume_variation_db := DEFAULT_VOLUME_VARIATION_DB
var run_boost_db := DEFAULT_RUN_BOOST_DB
var min_gap := DEFAULT_MIN_GAP
var step_frames: Dictionary = {"walk": DEFAULT_SUPPORT_FRAMES.duplicate(), "run": DEFAULT_SUPPORT_FRAMES.duplicate()}
var rng := RandomNumberGenerator.new()
# Fase C: clima, charcos, montura y equipo pesado.
var wet_threshold := DEFAULT_WET_THRESHOLD
var storm_wet_factor := DEFAULT_STORM_WET_FACTOR
var puddle_threshold := DEFAULT_PUDDLE_THRESHOLD
var banks: Dictionary = {}
var heavy_items: Dictionary = {}
var heavy_min_pieces := DEFAULT_HEAVY_MIN_PIECES


func setup(cfg) -> void:
    clear_cache()
    warnings.clear()
    surface_defs.clear()
    zones.clear()
    zones_raw.clear()
    default_surface = FALLBACK_SURFACE
    cache_cell = FALLBACK_CELL
    step_bus = DEFAULT_STEP_BUS
    max_distance = DEFAULT_MAX_DISTANCE
    pitch_variation = DEFAULT_PITCH_VARIATION
    volume_variation_db = DEFAULT_VOLUME_VARIATION_DB
    run_boost_db = DEFAULT_RUN_BOOST_DB
    min_gap = DEFAULT_MIN_GAP
    step_frames = {"walk": DEFAULT_SUPPORT_FRAMES.duplicate(), "run": DEFAULT_SUPPORT_FRAMES.duplicate()}
    rng.randomize()
    wet_threshold = DEFAULT_WET_THRESHOLD
    storm_wet_factor = DEFAULT_STORM_WET_FACTOR
    puddle_threshold = DEFAULT_PUDDLE_THRESHOLD
    banks.clear()
    heavy_items.clear()
    heavy_min_pieces = DEFAULT_HEAVY_MIN_PIECES
    for sid in DEFAULT_DEFS:
        surface_defs[sid] = {
            "name": str(DEFAULT_DEFS[sid]["name"]),
            "color": Color.from_string(str(DEFAULT_DEFS[sid]["color"]), Color.WHITE),
            "volume_db": DEFAULT_STEP_VOLUME_DB,
            "sound_declared": false,
            "samples_raw": [],
            "samples": [],
            "missing": [],
            "fallback_from": "",
        }
    if not (cfg is Dictionary):
        warnings.append("footsteps: configuracion ausente; se usa %s por defecto" % FALLBACK_SURFACE)
        return
    var c: Dictionary = cfg
    var surfs = c.get("surfaces", {})
    if surfs is Dictionary:
        for key in surfs:
            var raw = surfs[key]
            if not (raw is Dictionary):
                continue
            var sid := str(key)
            var nm := str(raw.get("name", sid.capitalize()))
            var hex := str(raw.get("color", raw.get("debug_color", "")))
            var base_def: Dictionary = surface_defs.get(sid, {})
            var fallback_col: Color = base_def.get("color", Color.WHITE)
            var entry := {
                "name": nm,
                "color": Color.from_string(hex, fallback_col),
                "volume_db": float(raw.get("volume_db", DEFAULT_STEP_VOLUME_DB)),
                "sound_declared": false,
                "samples_raw": [],
                "samples": [],
                "missing": [],
                "fallback_from": "",
            }
            if raw.has("samples"):
                entry["sound_declared"] = true
                var rs = raw.get("samples")
                if rs is Array:
                    for s in rs:
                        entry["samples_raw"].append(str(s))
                else:
                    warnings.append("footsteps: samples de %s no es una lista; se omiten" % sid)
            surface_defs[sid] = entry
    var def := str(c.get("default_surface", FALLBACK_SURFACE))
    if surface_defs.has(def):
        default_surface = def
    else:
        warnings.append("footsteps: default_surface desconocida '%s'; se usa %s" % [def, FALLBACK_SURFACE])
    var cell := float(c.get("cache_cell_size", FALLBACK_CELL))
    if cell > 0.05 and cell <= 10.0:
        cache_cell = cell
    else:
        warnings.append("footsteps: cache_cell_size invalida (%.3f); se usa %.2f" % [cell, FALLBACK_CELL])
    step_bus = str(c.get("bus", DEFAULT_STEP_BUS))
    if step_bus == "":
        step_bus = DEFAULT_STEP_BUS
    var md := float(c.get("max_distance", DEFAULT_MAX_DISTANCE))
    if md >= 1.0 and md <= 100.0:
        max_distance = md
    else:
        warnings.append("footsteps: max_distance invalida (%.2f); se usa %.2f" % [md, DEFAULT_MAX_DISTANCE])
    var pv := float(c.get("pitch_variation", DEFAULT_PITCH_VARIATION))
    if pv >= 0.0 and pv <= 0.5:
        pitch_variation = pv
    else:
        warnings.append("footsteps: pitch_variation invalida (%.3f); se usa %.3f" % [pv, DEFAULT_PITCH_VARIATION])
    var vv := float(c.get("volume_variation_db", DEFAULT_VOLUME_VARIATION_DB))
    if vv >= 0.0 and vv <= 6.0:
        volume_variation_db = vv
    else:
        warnings.append("footsteps: volume_variation_db invalida (%.2f); se usa %.2f" % [vv, DEFAULT_VOLUME_VARIATION_DB])
    var rb := float(c.get("run_boost_db", DEFAULT_RUN_BOOST_DB))
    if rb >= 0.0 and rb <= 18.0:
        run_boost_db = rb
    else:
        warnings.append("footsteps: run_boost_db invalido (%.2f); se usa %.2f" % [rb, DEFAULT_RUN_BOOST_DB])
    var mg := float(c.get("min_gap", DEFAULT_MIN_GAP))
    if mg >= 0.0 and mg <= 2.0:
        min_gap = mg
    else:
        warnings.append("footsteps: min_gap invalido (%.3f); se usa %.3f" % [mg, DEFAULT_MIN_GAP])
    var raw_frames = c.get("support_frames", null)
    if raw_frames is Dictionary:
        for anim_key in ["walk", "run"]:
            if not raw_frames.has(anim_key):
                continue
            var arr = raw_frames[anim_key]
            var ok: bool = arr is Array and not arr.is_empty()
            if ok:
                for f in arr:
                    if typeof(f) != TYPE_INT and typeof(f) != TYPE_FLOAT:
                        ok = false
                    elif float(f) < 0.0 or float(f) > 3.0:
                        ok = false
            if ok:
                var clean: Array = []
                for f in arr:
                    var fi := int(f)
                    if not clean.has(fi):
                        clean.append(fi)
                step_frames[anim_key] = clean
            else:
                warnings.append("footsteps: support_frames.%s invalido; se usa %s" % [anim_key, str(DEFAULT_SUPPORT_FRAMES)])
    var raw_weather = c.get("weather", null)
    if raw_weather is Dictionary:
        var wt := float(raw_weather.get("wet_threshold", DEFAULT_WET_THRESHOLD))
        if wt >= 0.0 and wt <= 1.0:
            wet_threshold = wt
        else:
            warnings.append("footsteps: weather.wet_threshold invalido (%.3f); se usa %.3f" % [wt, DEFAULT_WET_THRESHOLD])
        var swf := float(raw_weather.get("storm_wet_factor", DEFAULT_STORM_WET_FACTOR))
        if swf >= 0.0 and swf <= 2.0:
            storm_wet_factor = swf
        else:
            warnings.append("footsteps: weather.storm_wet_factor invalido (%.3f); se usa %.3f" % [swf, DEFAULT_STORM_WET_FACTOR])
        var pt := float(raw_weather.get("puddle_threshold", DEFAULT_PUDDLE_THRESHOLD))
        if pt >= 0.0 and pt <= 1.0:
            puddle_threshold = pt
        else:
            warnings.append("footsteps: weather.puddle_threshold invalido (%.3f); se usa %.3f" % [pt, DEFAULT_PUDDLE_THRESHOLD])
    banks = {
        "wet": _parse_bank(c.get("wet_layer", null), "wet_layer", DEFAULT_WET_VOLUME_DB),
        "puddle": _parse_bank(c.get("puddle", null), "puddle", DEFAULT_PUDDLE_VOLUME_DB),
        "mount": _parse_bank(c.get("mount", null), "mount", DEFAULT_MOUNT_VOLUME_DB),
        "heavy": _parse_bank(c.get("heavy_gear", null), "heavy_gear", DEFAULT_HEAVY_VOLUME_DB),
    }
    banks["mount"]["beats"] = DEFAULT_HOOF_BEATS
    banks["mount"]["beat_gap"] = DEFAULT_HOOF_GAP
    var raw_mount = c.get("mount", null)
    if raw_mount is Dictionary:
        var beats := int(raw_mount.get("beats", DEFAULT_HOOF_BEATS))
        if beats >= 1 and beats <= 4:
            banks["mount"]["beats"] = beats
        else:
            warnings.append("footsteps: mount.beats invalido (%d); se usa %d" % [beats, DEFAULT_HOOF_BEATS])
        var hgap := float(raw_mount.get("beat_gap", DEFAULT_HOOF_GAP))
        if hgap >= 0.02 and hgap <= 0.5:
            banks["mount"]["beat_gap"] = hgap
        else:
            warnings.append("footsteps: mount.beat_gap invalido (%.3f); se usa %.3f" % [hgap, DEFAULT_HOOF_GAP])
    banks["heavy"]["min_gap"] = DEFAULT_HEAVY_MIN_GAP
    var raw_heavy = c.get("heavy_gear", null)
    if raw_heavy is Dictionary:
        var jgap := float(raw_heavy.get("min_gap", DEFAULT_HEAVY_MIN_GAP))
        if jgap >= 0.0 and jgap <= 2.0:
            banks["heavy"]["min_gap"] = jgap
        else:
            warnings.append("footsteps: heavy_gear.min_gap invalido (%.3f); se usa %.3f" % [jgap, DEFAULT_HEAVY_MIN_GAP])
        var mp := int(raw_heavy.get("min_pieces", DEFAULT_HEAVY_MIN_PIECES))
        if mp >= 1 and mp <= 8:
            heavy_min_pieces = mp
        else:
            warnings.append("footsteps: heavy_gear.min_pieces invalido (%d); se usa %d" % [mp, DEFAULT_HEAVY_MIN_PIECES])
        var raw_items = raw_heavy.get("items", [])
        if raw_items is Array:
            for it in raw_items:
                heavy_items[str(it)] = true
    _resolve_samples()
    var raw_zones = c.get("zones", [])
    if raw_zones is Array:
        var order := 0
        for rz in raw_zones:
            var zone := _parse_zone(rz, order)
            order += 1
            if zone.is_empty():
                continue
            zones_raw.append(zone)
            zones.append(zone)
    zones.sort_custom(_zone_before)


func load_config() -> void:
    setup(GameData.footsteps())


func reload() -> void:
    load_config()


func clear_cache() -> void:
    cache.clear()
    mixed.clear()
    cache_hits = 0
    cache_misses = 0
    queries = 0


# ---------- consulta ----------

# Superficie bajo (x, z). Unica funcion de consulta; usa cache por celdas uniformes.
func surface_at(x: float, z: float) -> String:
    return str(_lookup(x, z)["surface"])


func surface_at_pos(pos: Vector3) -> String:
    return surface_at(pos.x, pos.z)


# Zona que gana en (x, z), o "" si manda la superficie por defecto.
func zone_at(x: float, z: float) -> String:
    return str(_lookup(x, z)["zone"])


func surface_info(x: float, z: float) -> Dictionary:
    return _lookup(x, z)


func has_surface(id: String) -> bool:
    return surface_defs.has(id)


func surface_name(id: String) -> String:
    if surface_defs.has(id):
        return str(surface_defs[id]["name"])
    return id


func surface_color(id: String) -> Color:
    if surface_defs.has(id):
        return surface_defs[id]["color"]
    return Color.WHITE


func surface_ids() -> Array:
    return surface_defs.keys()


func zones_for_debug() -> Array:
    return zones_raw


func stats() -> Dictionary:
    return {
        "queries": queries,
        "hits": cache_hits,
        "misses": cache_misses,
        "cached_cells": cache.size(),
        "mixed_cells": mixed.size(),
    }


func _lookup(x: float, z: float) -> Dictionary:
    if is_nan(x) or is_nan(z) or is_inf(x) or is_inf(z):
        return {"surface": default_surface, "zone": ""}
    queries += 1
    var key := _cell_key(x, z)
    if cache.has(key):
        cache_hits += 1
        return cache[key]
    cache_misses += 1
    if not mixed.has(key):
        var uni := _uniform_cell(key)
        if bool(uni["uniform"]):
            var entry := {"surface": str(uni["surface"]), "zone": str(uni["zone"])}
            cache[key] = entry
            return entry
        mixed[key] = true
    return _compute(x, z)


func _cell_key(x: float, z: float) -> Vector2i:
    return Vector2i(int(floor(x / cache_cell)), int(floor(z / cache_cell)))


# Devuelve la superficie de toda la celda si es uniforme; si alguna zona la cruza, uniform=false.
func _uniform_cell(key: Vector2i) -> Dictionary:
    var cx0 := float(key.x) * cache_cell
    var cz0 := float(key.y) * cache_cell
    var cx1 := cx0 + cache_cell
    var cz1 := cz0 + cache_cell
    for zone in zones:
        var rel := _cell_relation(zone, cx0, cz0, cx1, cz1)
        if rel == 1:
            return {"uniform": true, "surface": str(zone["surface"]), "zone": str(zone["id"])}
        if rel == 2:
            return {"uniform": false, "surface": "", "zone": ""}
    return {"uniform": true, "surface": default_surface, "zone": ""}


# 0 = fuera de la zona, 1 = toda la celda dentro, 2 = la celda cruza el borde.
func _cell_relation(zone: Dictionary, cx0: float, cz0: float, cx1: float, cz1: float) -> int:
    if str(zone["kind"]) == "rect":
        var x0: float = zone["x0"]
        var x1: float = zone["x1"]
        var z0: float = zone["z0"]
        var z1: float = zone["z1"]
        if x1 < cx0 or x0 > cx1 or z1 < cz0 or z0 > cz1:
            return 0
        if x0 <= cx0 and x1 >= cx1 and z0 <= cz0 and z1 >= cz1:
            return 1
        return 2
    var bb: Rect2 = zone["bbox"]
    if bb.end.x < cx0 or bb.position.x > cx1 or bb.end.y < cz0 or bb.position.y > cz1:
        return 0
    if bool(zone.get("convex", false)):
        var pts: PackedVector2Array = zone["points"]
        if _point_in_polygon(Vector2(cx0, cz0), pts) and _point_in_polygon(Vector2(cx1, cz0), pts) \
                and _point_in_polygon(Vector2(cx1, cz1), pts) and _point_in_polygon(Vector2(cx0, cz1), pts):
            return 1
    return 2


func _compute(x: float, z: float) -> Dictionary:
    var p := Vector2(x, z)
    for zone in zones:
        if _zone_contains(zone, p):
            return {"surface": str(zone["surface"]), "zone": str(zone["id"])}
    return {"surface": default_surface, "zone": ""}


func _zone_contains(zone: Dictionary, p: Vector2) -> bool:
    if str(zone["kind"]) == "rect":
        return p.x >= float(zone["x0"]) and p.x <= float(zone["x1"]) and p.y >= float(zone["z0"]) and p.y <= float(zone["z1"])
    var bb: Rect2 = zone["bbox"]
    if p.x < bb.position.x - 0.00001 or p.x > bb.end.x + 0.00001 or p.y < bb.position.y - 0.00001 or p.y > bb.end.y + 0.00001:
        return false
    return _point_in_polygon(p, zone["points"])


# ---------- Fase B: configuracion de sonido y seleccion de muestras ----------

# Superficie cuyo sonido se usa de verdad (la por defecto si la pedida no tiene muestras).
func step_surface_id(sid: String) -> String:
    var use_sid := sid
    if not surface_defs.has(use_sid):
        use_sid = default_surface
    elif str(surface_defs[use_sid].get("fallback_from", "")) != "":
        use_sid = default_surface
    if not surface_defs.has(use_sid):
        return ""
    if (surface_defs[use_sid].get("samples", []) as Array).is_empty() and use_sid != default_surface:
        use_sid = default_surface
    return use_sid if surface_defs.has(use_sid) else ""


func surface_samples(sid: String) -> Array:
    var use_sid := step_surface_id(sid)
    if use_sid == "":
        return []
    return (surface_defs[use_sid].get("samples", []) as Array).duplicate()


func missing_samples(sid: String) -> Array:
    if not surface_defs.has(sid):
        return []
    return (surface_defs[sid].get("missing", []) as Array).duplicate()


func surface_volume_db(sid: String) -> float:
    var use_sid := sid if surface_defs.has(sid) else default_surface
    if surface_defs.has(use_sid):
        return float(surface_defs[use_sid].get("volume_db", DEFAULT_STEP_VOLUME_DB))
    return DEFAULT_STEP_VOLUME_DB


func support_frames(anim: String) -> Array:
    return step_frames.get(anim, [])


# Volumen del paso: base de la superficie + refuerzo al correr + variacion de +-volume_variation_db (1 dB).
func step_volume_db(sid: String, running: bool = false, rng_override = null) -> float:
    var use_sid := step_surface_id(sid)
    if use_sid == "":
        use_sid = sid if surface_defs.has(sid) else default_surface
    var base := surface_volume_db(use_sid)
    var r: RandomNumberGenerator = rng_override if rng_override is RandomNumberGenerator else rng
    var var_db := r.randf_range(-volume_variation_db, volume_variation_db)
    return base + (run_boost_db if running else 0.0) + var_db


# Tono (escala) para los reproductores 3D: 1.0 +- pitch_variation (5 %). Sfx.play aplica la misma variacion en 2D.
func rand_pitch(rng_override = null) -> float:
    var r: RandomNumberGenerator = rng_override if rng_override is RandomNumberGenerator else rng
    return 1.0 + r.randf_range(-pitch_variation, pitch_variation)


# Elige una muestra de la superficie sin repetir la anterior (indice avoid_index de la misma lista).
func pick_step_sample(sid: String, avoid_index: int = -1, rng_override = null) -> Dictionary:
    var use_sid := step_surface_id(sid)
    if use_sid == "":
        return {"sample": "", "index": -1, "surface": ""}
    var list: Array = surface_defs[use_sid].get("samples", [])
    if list.is_empty():
        return {"sample": "", "index": -1, "surface": ""}
    var n := list.size()
    var r: RandomNumberGenerator = rng_override if rng_override is RandomNumberGenerator else rng
    var idx := 0
    if n > 1:
        if avoid_index >= 0 and avoid_index < n:
            idx = r.randi_range(0, n - 2)
            if idx >= avoid_index:
                idx += 1
        else:
            idx = r.randi_range(0, n - 1)
    return {"sample": str(list[idx]), "index": idx, "surface": use_sid}


func _resolve_samples() -> void:
    var default_valid: Array = []
    if surface_defs.has(default_surface):
        var dd: Dictionary = surface_defs[default_surface]
        for sample_name in dd.get("samples_raw", []):
            if _sample_exists(str(sample_name)):
                default_valid.append(str(sample_name))
            else:
                dd["missing"].append(str(sample_name))
                _warn_missing(str(sample_name), default_surface)
        dd["samples"] = default_valid.duplicate()
    for sid in surface_defs:
        if sid == default_surface:
            continue
        var d: Dictionary = surface_defs[sid]
        if not bool(d.get("sound_declared", false)):
            d["samples"] = []
            continue
        var valid: Array = []
        for sample_name in d.get("samples_raw", []):
            if _sample_exists(str(sample_name)):
                valid.append(str(sample_name))
            else:
                d["missing"].append(str(sample_name))
                _warn_missing(str(sample_name), sid)
        if not valid.is_empty():
            d["samples"] = valid
            continue
        if not default_valid.is_empty():
            d["samples"] = default_valid.duplicate()
            d["fallback_from"] = default_surface
            warnings.append("footsteps: superficie %s sin muestras validas; se usan las de %s" % [sid, default_surface])
        else:
            d["samples"] = []
            warnings.append("footsteps: superficie %s sin muestras validas y %s tampoco tiene; se queda sin sonido" % [sid, default_surface])
    for bank_key in BANK_KEYS:
        if not banks.has(bank_key):
            continue
        var b: Dictionary = banks[bank_key]
        if not bool(b.get("declared", false)):
            continue
        var label := str(b.get("label", bank_key))
        var bvalid: Array = []
        for sample_name in b.get("samples_raw", []):
            if _sample_exists(str(sample_name)):
                bvalid.append(str(sample_name))
            else:
                b["missing"].append(str(sample_name))
                _warn_missing(str(sample_name), label)
        if not bvalid.is_empty():
            b["samples"] = bvalid
        elif not default_valid.is_empty():
            b["samples"] = default_valid.duplicate()
            b["fallback_from"] = default_surface
            warnings.append("footsteps: %s sin muestras validas; se usan las de %s" % [label, default_surface])
        else:
            b["samples"] = []
            warnings.append("footsteps: %s sin muestras validas y %s tampoco tiene; se queda sin sonido" % [label, default_surface])


func _sample_exists(sample_name: String) -> bool:
    if sample_name == "":
        return false
    return ResourceLoader.exists(SAMPLE_DIR + sample_name + ".wav")


func _warn_missing(sample_name: String, sid: String) -> void:
    var msg := "footsteps: archivo ausente %s%s.wav para %s; se omite" % [SAMPLE_DIR, sample_name, sid]
    warnings.append(msg)
    push_warning(msg)


# ---------- Fase C: lluvia, charcos, montura y equipo pesado ----------

# Lluvia/tormenta: el suelo se moja con el mismo criterio que town.gd (rain + storm * factor).
func is_wet(rain: float, storm: float) -> bool:
    return clampf(rain + storm * storm_wet_factor, 0.0, 1.0) >= wet_threshold


# La tierra pisada con lluvia suena (y se muestra) como barro.
func weather_surface(sid: String, wet: bool) -> String:
    if wet and sid == "tierra":
        return "barro"
    return sid


func surface_at_weather(x: float, z: float, wet: bool) -> String:
    return weather_surface(surface_at(x, z), wet)


func bank_samples(bank_key: String) -> Array:
    if not banks.has(bank_key):
        return []
    return (banks[bank_key].get("samples", []) as Array).duplicate()


func pick_bank_sample(bank_key: String, avoid_index: int = -1, rng_override = null) -> Dictionary:
    if not banks.has(bank_key):
        return {"sample": "", "index": -1, "bank": bank_key, "surface": bank_key}
    var list: Array = banks[bank_key].get("samples", [])
    if list.is_empty():
        return {"sample": "", "index": -1, "bank": bank_key, "surface": bank_key}
    var n := list.size()
    var r: RandomNumberGenerator = rng_override if rng_override is RandomNumberGenerator else rng
    var idx := 0
    if n > 1:
        if avoid_index >= 0 and avoid_index < n:
            idx = r.randi_range(0, n - 2)
            if idx >= avoid_index:
                idx += 1
        else:
            idx = r.randi_range(0, n - 1)
    return {"sample": str(list[idx]), "index": idx, "bank": bank_key, "surface": bank_key}


func bank_volume_db(bank_key: String, running: bool = false, rng_override = null) -> float:
    if not banks.has(bank_key):
        return DEFAULT_STEP_VOLUME_DB
    var b: Dictionary = banks[bank_key]
    var base := float(b.get("volume_db", DEFAULT_STEP_VOLUME_DB))
    var r: RandomNumberGenerator = rng_override if rng_override is RandomNumberGenerator else rng
    var extra := run_boost_db if (running and bank_key != "heavy") else 0.0
    return base + extra + r.randf_range(-volume_variation_db, volume_variation_db)


func mount_beats() -> int:
    if banks.has("mount"):
        return int(banks["mount"].get("beats", DEFAULT_HOOF_BEATS))
    return DEFAULT_HOOF_BEATS


func mount_beat_gap() -> float:
    if banks.has("mount"):
        return float(banks["mount"].get("beat_gap", DEFAULT_HOOF_GAP))
    return DEFAULT_HOOF_GAP


func heavy_min_gap() -> float:
    if banks.has("heavy"):
        return float(banks["heavy"].get("min_gap", DEFAULT_HEAVY_MIN_GAP))
    return DEFAULT_HEAVY_MIN_GAP


# Equipo pesado: al menos min_pieces objetos de la lista heavy_gear.items.
func is_heavy_gear(equipped: Dictionary) -> bool:
    var count := 0
    for slot in equipped:
        var id := str(equipped[slot])
        if id != "" and heavy_items.has(id):
            count += 1
    return count >= heavy_min_pieces


func _parse_bank(raw, label: String, default_volume: float) -> Dictionary:
    var out := {
        "label": label, "declared": false, "samples_raw": [], "samples": [], "missing": [],
        "fallback_from": "", "volume_db": default_volume,
    }
    if raw is Dictionary:
        var d: Dictionary = raw
        out["volume_db"] = float(d.get("volume_db", default_volume))
        if d.has("samples"):
            out["declared"] = true
            var rs = d.get("samples")
            if rs is Array:
                for s in rs:
                    out["samples_raw"].append(str(s))
            else:
                warnings.append("footsteps: samples de %s no es una lista; se omiten" % label)
    return out


# ---------- parsing de zonas ----------

func _zone_before(a: Dictionary, b: Dictionary) -> bool:
    if int(a["priority"]) != int(b["priority"]):
        return int(a["priority"]) > int(b["priority"])
    return int(a["order"]) > int(b["order"])


func _parse_zone(raw, order: int) -> Dictionary:
    if not (raw is Dictionary):
        warnings.append("footsteps: zona #%d no es un objeto; se omite" % order)
        return {}
    var d: Dictionary = raw
    var zid := str(d.get("id", "zona_%d" % order))
    var surf := str(d.get("surface", ""))
    if not surface_defs.has(surf):
        warnings.append("footsteps: zona %s usa superficie desconocida '%s'; se usa %s" % [zid, surf, default_surface])
        surf = default_surface
    var prio := int(d.get("priority", 0))
    var rect = d.get("rect", null)
    if rect is Array and rect.size() == 4:
        var x0 := minf(float(rect[0]), float(rect[2]))
        var x1 := maxf(float(rect[0]), float(rect[2]))
        var z0 := minf(float(rect[1]), float(rect[3]))
        var z1 := maxf(float(rect[1]), float(rect[3]))
        if x1 - x0 <= 0.0 or z1 - z0 <= 0.0:
            warnings.append("footsteps: zona %s con rect vacio; se omite" % zid)
            return {}
        return {
            "id": zid, "surface": surf, "priority": prio, "order": order, "kind": "rect",
            "x0": x0, "z0": z0, "x1": x1, "z1": z1,
            "bbox": Rect2(x0, z0, x1 - x0, z1 - z0),
            "points": PackedVector2Array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]),
        }
    var poly = d.get("polygon", null)
    if poly is Array and poly.size() >= 3:
        var pts := PackedVector2Array()
        var bad := false
        for p in poly:
            if (p is Array or p is PackedFloat32Array) and p.size() >= 2:
                pts.append(Vector2(float(p[0]), float(p[1])))
            else:
                bad = true
                break
        if not bad and pts.size() >= 3 and pts[0].is_equal_approx(pts[pts.size() - 1]):
            pts.remove_at(pts.size() - 1)
        if bad or pts.size() < 3:
            warnings.append("footsteps: zona %s con polygon invalido; se omite" % zid)
            return {}
        var bx0 := INF
        var bz0 := INF
        var bx1 := -INF
        var bz1 := -INF
        for p in pts:
            bx0 = minf(bx0, p.x)
            bz0 = minf(bz0, p.y)
            bx1 = maxf(bx1, p.x)
            bz1 = maxf(bz1, p.y)
        if bx1 - bx0 <= 0.0 or bz1 - bz0 <= 0.0:
            warnings.append("footsteps: zona %s con polygon sin area; se omite" % zid)
            return {}
        return {
            "id": zid, "surface": surf, "priority": prio, "order": order, "kind": "polygon",
            "points": pts, "bbox": Rect2(bx0, bz0, bx1 - bx0, bz1 - bz0), "convex": _is_convex(pts),
        }
    warnings.append("footsteps: zona %s sin rect ni polygon validos; se omite" % zid)
    return {}


# ---------- geometria ----------

func _point_in_polygon(p: Vector2, poly: PackedVector2Array) -> bool:
    var n := poly.size()
    if n < 3:
        return false
    for i in n:
        if _point_on_segment(p, poly[i], poly[(i + 1) % n]):
            return true
    var inside := false
    var j := n - 1
    for i in n:
        var a := poly[i]
        var b := poly[j]
        if ((a.y > p.y) != (b.y > p.y)) and p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x:
            inside = not inside
        j = i
    return inside


func _point_on_segment(p: Vector2, a: Vector2, b: Vector2) -> bool:
    var ab := b - a
    var ap := p - a
    var cross := ab.cross(ap)
    if absf(cross) > 0.0001 * maxf(1.0, ab.length()):
        return false
    var dot := ap.dot(ab)
    return dot >= -0.00001 and dot <= ab.length_squared() + 0.00001


func _is_convex(poly: PackedVector2Array) -> bool:
    var n := poly.size()
    if n < 3:
        return false
    var sign := 0
    for i in n:
        var a := poly[i]
        var b := poly[(i + 1) % n]
        var c := poly[(i + 2) % n]
        var cr := (b - a).cross(c - b)
        if absf(cr) < 0.000001:
            continue
        if sign == 0:
            sign = 1 if cr > 0.0 else -1
        elif (cr > 0.0 and sign < 0) or (cr < 0.0 and sign > 0):
            return false
    return sign != 0
