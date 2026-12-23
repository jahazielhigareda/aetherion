extends RefCounted
# Textos de la interfaz en español (es.json). Todas las pantallas nuevas usan estas claves
# para poder traducir el juego más adelante sin tocar el código.

const PATH := "res://es.json"

static var _data: Dictionary = {}
static var _loaded := false


static func _ensure() -> void:
    if _loaded:
        return
    _loaded = true
    _data = {}
    if not FileAccess.file_exists(PATH):
        return
    var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
    if parsed is Dictionary:
        _data = parsed


static func reload() -> void:
    _loaded = false
    _data = {}
    _ensure()


static func t(key: String, vars: Dictionary = {}) -> String:
    _ensure()
    var s := str(_data.get(key, key))
    for k in vars.keys():
        s = s.replace("{" + str(k) + "}", str(vars[k]))
    return s


static func has(key: String) -> bool:
    _ensure()
    return _data.has(key)


static func keys() -> Array:
    _ensure()
    return _data.keys()


static func is_empty_text(key: String) -> bool:
    _ensure()
    return str(_data.get(key, "")).strip_edges() == ""
