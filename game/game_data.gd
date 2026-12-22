extends RefCounted
# Configuración del juego (res://data.json): tiempos de muerte y reaparición, criaturas,
# tablas de botín, recompensas de Aureus y precios. Editar el JSON, no el código de cada monstruo.

const PATH := "res://data.json"
static var _cache: Dictionary = {}

static func all() -> Dictionary:
    if _cache.is_empty():
        var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
        _cache = parsed if parsed is Dictionary else {}
    return _cache

static func reload() -> void:
    _cache = {}

static func timings() -> Dictionary:
    return all().get("timings", {})

static func timing(key: String, fallback: float) -> float:
    var t: Dictionary = timings()
    return float(t.get(key, fallback))

static func economy() -> Dictionary:
    return all().get("economy", {})

static func creatures() -> Dictionary:
    return all().get("creatures", {})

static func spawns() -> Array:
    return all().get("spawns", [])

static func share_participants() -> bool:
    return bool(all().get("loot_share_participants", true))

static func price(id: String) -> int:
    var p: Dictionary = economy().get("prices", {})
    return int(p.get(id, 0))

# Fase 3: NPC, misiones y tiendas configurados en data.json.
static func npcs() -> Dictionary:
    return all().get("npcs", {})

static func npc(id: String) -> Dictionary:
    return npcs().get(id, {})

static func quests() -> Dictionary:
    return all().get("quests", {})

static func quest(id: String) -> Dictionary:
    return quests().get(id, {})

static func shops() -> Dictionary:
    return all().get("shops", {})

static func shop(id: String) -> Dictionary:
    return shops().get(id, {})
