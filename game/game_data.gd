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

static func audio() -> Dictionary:
    return all().get("audio", {})


# Fase D: catalogo de efectos (ataque por arma, impacto, equipar/guardar, monedas,
# ventanas, cursor, campanario, gruñidos de criaturas y de Ámbar).
static func sfx() -> Dictionary:
    var s = all().get("sfx", {})
    return s if s is Dictionary else {}


# Efectos pixelfx (Fase B): catálogo en data.json -> fx.
static func fx() -> Dictionary:
    var f = all().get("fx", {})
    return f if f is Dictionary else {}


# Pasos por superficie (Fase A): superficies, zonas y superficie por defecto.
static func footsteps() -> Dictionary:
    var f = all().get("footsteps", {})
    return f if f is Dictionary else {}


# Fase de jefe (1..3) segun el porcentaje de vida y los umbrales de data.json -> audio.boss_phase_ratios.
static func audio_boss_phase(ratio: float, ratios = null) -> int:
    var arr = ratios if ratios is Array else audio().get("boss_phase_ratios", [0.66, 0.33])
    var phase := 1
    if arr is Array:
        for r in arr:
            if typeof(r) == TYPE_INT or typeof(r) == TYPE_FLOAT:
                if ratio <= float(r):
                    phase += 1
    return clampi(phase, 1, 3)


static func quests() -> Dictionary:
    return all().get("quests", {})

static func quest(id: String) -> Dictionary:
    return quests().get(id, {})

static func shops() -> Dictionary:
    return all().get("shops", {})

static func shop(id: String) -> Dictionary:
    return shops().get(id, {})

# Fase 4: progresión (experiencia y niveles) configurada en data.json.
static func progression() -> Dictionary:
    return all().get("progression", {})

static func progression_value(key: String, fallback: float) -> float:
    var p: Dictionary = progression()
    return float(p.get(key, fallback))

static func max_level() -> int:
    return maxi(1, int(progression().get("max_level", 10)))

# XP necesaria para pasar de `level` al siguiente nivel. 0 si ya es el nivel máximo.
static func xp_to_next(level: int) -> int:
    if level >= max_level():
        return 0
    var base: float = maxf(1.0, float(progression().get("xp_base", 100.0)))
    var growth: float = maxf(1.0, float(progression().get("xp_growth", 1.5)))
    return maxi(1, int(round(base * pow(growth, float(level - 1)))))

# XP que da derrotar una criatura de tipo `kind` (clave interna de data.json).
static func creature_xp(kind: String) -> int:
    return maxi(0, int(creatures().get(kind, {}).get("xp", 0)))
