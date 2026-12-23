extends RefCounted
# Catálogo de efectos de sonido de Fase D (game/data.json -> sfx).
# - Reutiliza recursos existentes cuando el catálogo da "sound" (p. ej. swing, hit, aureus, click).
# - Para lo que no tiene recurso propio usa el archivo final (res://assets/sfx/<cue>.wav).
#   Como respaldo (compatibilidad) admite <cue>_marcador.wav: queda identificado en el
#   resultado con "marker": true y un aviso único en warnings.
# - Sin configuracion no falla: las cue desconocidas devuelven {} y no se reproduce nada.
# La reproduccion usa el bus de efectos (SFX) o el de interfaz (UI) segun la cue.

const SFX_DIR := "res://assets/sfx/"
const DEFAULT_BUS := "SFX"
const DEFAULT_UI_BUS := "UI"
const DEFAULT_MARKER_SUFFIX := "_marcador"
const DEFAULT_PITCH_VAR := 0.05

var cues := {}
var weapons := {}
var impacts := {}
var creature_kinds := {}
var warnings: Array = []
var bus := DEFAULT_BUS
var ui_bus := DEFAULT_UI_BUS
var marker_suffix := DEFAULT_MARKER_SUFFIX
var default_weapon := ""
var missing_final := {}


func setup(raw = null) -> void:
    cues.clear()
    weapons.clear()
    impacts.clear()
    creature_kinds.clear()
    warnings.clear()
    missing_final.clear()
    bus = DEFAULT_BUS
    ui_bus = DEFAULT_UI_BUS
    marker_suffix = DEFAULT_MARKER_SUFFIX
    default_weapon = ""
    if not (raw is Dictionary):
        if raw != null:
            warnings.append("sfx: configuracion no valida (se esperaba un diccionario)")
        return
    var cfg: Dictionary = raw
    bus = str(cfg.get("bus", DEFAULT_BUS))
    ui_bus = str(cfg.get("ui_bus", DEFAULT_UI_BUS))
    marker_suffix = str(cfg.get("marker_suffix", DEFAULT_MARKER_SUFFIX))
    if marker_suffix == "":
        marker_suffix = DEFAULT_MARKER_SUFFIX
    default_weapon = str(cfg.get("default_weapon", ""))
    var raw_cues = cfg.get("cues", {})
    if raw_cues is Dictionary:
        for cid in (raw_cues as Dictionary).keys():
            _resolve_cue(str(cid), (raw_cues as Dictionary)[cid])
    weapons = _str_map(cfg.get("weapons", {}))
    impacts = _str_map(cfg.get("impacts", {}))
    creature_kinds = _str_map(cfg.get("creature_kinds", {}))


func _str_map(raw) -> Dictionary:
    var out := {}
    if raw is Dictionary:
        for k in (raw as Dictionary).keys():
            out[str(k)] = str((raw as Dictionary)[k])
    return out


func _num(v, fallback: float) -> float:
    if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
        return float(v)
    return fallback


func _exists(sound_name: String) -> bool:
    if sound_name == "":
        return false
    return ResourceLoader.exists(SFX_DIR + sound_name + ".wav")


func _is_marker(sound_name: String) -> bool:
    return marker_suffix != "" and sound_name.ends_with(marker_suffix)


func _resolve_cue(cue_id: String, raw = null) -> Dictionary:
    var out := {
        "id": cue_id, "sound": "", "volume_db": 0.0, "pitch": 1.0,
        "pitch_var": DEFAULT_PITCH_VAR, "bus": bus, "marker": false, "missing": false,
    }
    if not (raw is Dictionary):
        out["missing"] = true
        missing_final[cue_id] = true
        warnings.append("sfx: la cue '%s' no tiene definicion valida" % cue_id)
        cues[cue_id] = out
        return out
    var def: Dictionary = raw
    out["volume_db"] = _num(def.get("volume_db", 0.0), 0.0)
    out["pitch"] = maxf(0.25, _num(def.get("pitch", 1.0), 1.0))
    out["pitch_var"] = maxf(0.0, _num(def.get("pitch_var", DEFAULT_PITCH_VAR), DEFAULT_PITCH_VAR))
    out["bus"] = str(def.get("bus", bus))
    var snd := str(def.get("sound", ""))
    if snd != "" and _exists(snd):
        # Recurso actual reutilizado.
        out["sound"] = snd
        out["marker"] = _is_marker(snd)
    elif _exists(cue_id):
        # Archivo final con el nombre de la cue.
        out["sound"] = cue_id
    elif _exists(cue_id + marker_suffix):
        # Marcador claramente identificado por sufijo.
        out["sound"] = cue_id + marker_suffix
        out["marker"] = true
    else:
        out["missing"] = true
        missing_final[cue_id] = true
        warnings.append("sfx: falta el sonido de '%s' (se esperaba %s.wav o %s%s.wav)" % [cue_id, cue_id, cue_id, marker_suffix])
    cues[cue_id] = out
    return out


func resolve(cue_id: String) -> Dictionary:
    if cues.has(cue_id):
        return cues[cue_id]
    return {}


func has_cue(cue_id: String) -> bool:
    return cues.has(cue_id)


func cue_ids() -> Array:
    return cues.keys()


func marker_cues() -> Array:
    var out: Array = []
    for cid in cues.keys():
        if bool(cues[cid].get("marker", false)):
            out.append(str(cid))
    return out


func missing_cues() -> Array:
    return missing_final.keys()


# Armas (mano_derecha de Combat.ITEMS) -> cue de ataque.
func weapon_attack_cue(weapon_id: String) -> String:
    if weapons.has(weapon_id):
        return str(weapons[weapon_id])
    if default_weapon != "":
        return default_weapon
    return "ataque_arma"


# Arma del atacante -> cue de impacto. Sin arma conocida usa el impacto por defecto.
func weapon_impact_cue(weapon_id: String) -> String:
    if weapon_id != "" and impacts.has(weapon_id):
        return str(impacts[weapon_id])
    return str(impacts.get("default", "impacto_arma"))


# Tipo de criatura (data.json -> creatures) -> cue de gruñido.
func creature_growl_cue(kind: String) -> String:
    if creature_kinds.has(kind):
        return str(creature_kinds[kind])
    return str(creature_kinds.get("default", "grunido_criatura"))


# Reproduce una cue con el pool 2D de Sfx (bus SFX) o el pool de interfaz (bus UI).
# Devuelve la cue resuelta (con "marker" y "missing") para pruebas y diagnostico.
func play(sfx, cue_id: String, volume_add: float = 0.0, pitch_add: float = 1.0) -> Dictionary:
    var c: Dictionary = resolve(cue_id)
    if c.is_empty() or sfx == null:
        return c
    if bool(c.get("missing", false)) or str(c.get("sound", "")) == "":
        return c
    var vol: float = float(c.get("volume_db", 0.0)) + volume_add
    var pitch_var: float = float(c.get("pitch_var", DEFAULT_PITCH_VAR))
    var pitch_scale: float = maxf(0.25, float(c.get("pitch", 1.0)) * pitch_add)
    if str(c.get("bus", bus)) == ui_bus:
        if sfx.has_method("play_ui"):
            sfx.play_ui(str(c["sound"]), vol, pitch_var, 0.035, pitch_scale)
    else:
        sfx.play(str(c["sound"]), vol, pitch_var, 0.035, pitch_scale)
    return c
