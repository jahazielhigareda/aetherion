extends RefCounted
# Guardado persistente del personaje (Fase 5): aspecto, inventario, equipo, monedero,
# misiones, nivel, XP y derrotas. Un archivo JSON por perfil en user://saves/<perfil>.json
# (o en la carpeta de AETHERION_SAVE_DIR si está definida; las pruebas la usan para aislarse).
# AETHERION_NO_SAVE=1 desactiva la carga y el guardado (herramientas de captura y pruebas viejas).
# El guardado aplica a un jugador y al anfitrión; los clientes de red reciben su estado del
# anfitrión y no leen ni escriben el archivo local (las cuentas de cliente son otra parte de la Fase 5).

const Combat = preload("res://combat.gd")
const GameData = preload("res://game_data.gd")

const VERSION := 1
const DEFAULT_PROFILE := "viajero"
const PROFILE_MAX := 32

# Las pruebas y las herramientas de captura pueden aislarse sin variables de entorno:
#   SaveGame.disabled = true      (no lee ni escribe)
#   SaveGame.override_dir = "..." (carpeta de guardado propia)
static var disabled := false
static var override_dir := ""


static func save_dir() -> String:
    if override_dir != "":
        return override_dir
    var env := OS.get_environment("AETHERION_SAVE_DIR")
    if env != "":
        return env
    return "user://saves"


# Nombre de perfil seguro para archivo: minúsculas, [a-z0-9_-], máximo 32 caracteres.
static func profile_slug(pname: String) -> String:
    var out := ""
    for ch in pname.strip_edges().to_lower():
        if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-":
            out += ch
    if out == "":
        out = DEFAULT_PROFILE
    return out.substr(0, PROFILE_MAX)


static func path_for(profile: String) -> String:
    return save_dir().path_join(profile_slug(profile) + ".json")


static func exists(profile: String) -> bool:
    return FileAccess.file_exists(path_for(profile))


# Lee el perfil. Devuelve {} si no existe, no es JSON válido o la versión no coincide.
static func read(profile: String) -> Dictionary:
    var path := path_for(profile)
    if not FileAccess.file_exists(path):
        return {}
    var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
    if not (parsed is Dictionary):
        return {}
    if int(parsed.get("version", 0)) != VERSION:
        return {}
    return parsed


static func write(profile: String, data: Dictionary) -> bool:
    var path := path_for(profile)
    var dir := path.get_base_dir()
    if not DirAccess.dir_exists_absolute(dir):
        DirAccess.make_dir_recursive_absolute(dir)
        if not DirAccess.dir_exists_absolute(dir):
            return false
    var f := FileAccess.open(path, FileAccess.WRITE)
    if f == null:
        return false
    f.store_string(JSON.stringify(data, "\t"))
    f.close()
    return true


static func delete(profile: String) -> bool:
    var path := path_for(profile)
    if not FileAccess.file_exists(path):
        return false
    return DirAccess.remove_absolute(path) == OK


# Instantánea serializable del estado del jugador local (personaje, inventario, misiones,
# nivel y XP, monedero). No guarda la posición en el mundo.
static func collect(combat, quests, look: Dictionary, pname: String) -> Dictionary:
    return {
        "version": VERSION,
        "name": pname,
        "saved_at": Time.get_datetime_string_from_system(false, true),
        "level": int(combat.level),
        "xp": int(combat.xp),
        "kills": int(combat.kills),
        "aureus": int(combat.aureus),
        "aureus_earned": int(combat.aureus_earned),
        "aureus_spent": int(combat.aureus_spent),
        "inventory": combat.inventory.duplicate(true),
        "equipped": combat.equipped.duplicate(true),
        "look": look.duplicate(true),
        "quests": quests.export_state() if quests != null else {},
    }


# Aplica un perfil guardado sobre combat y quests. Sanea todos los valores: nivel dentro
# de 1..max_level, XP dentro del tramo, monedero >= 0, inventario solo con objetos de
# ITEMS (apilados y con tope de 35 espacios) y equipo solo en ranuras válidas con el
# objeto en el inventario. El aspecto lo valida preview.gd (_apply_save_look).
static func apply(data: Dictionary, combat, quests) -> bool:
    if data.is_empty() or combat == null:
        return false
    if int(data.get("version", 0)) != VERSION:
        return false
    combat.set_progress(int(data.get("level", 1)), int(data.get("xp", 0)))
    combat.kills = maxi(0, int(data.get("kills", 0)))

    # inventario saneado
    combat.inventory.clear()
    var raw_inv = data.get("inventory", [])
    if raw_inv is Array:
        for e in raw_inv:
            if combat.inventory.size() >= Combat.INVENTORY_CAPACITY:
                break
            if not (e is Dictionary):
                continue
            var id := str(e.get("id", ""))
            if not Combat.ITEMS.has(id):
                continue
            var qty := int(e.get("qty", 0))
            if qty <= 0:
                continue
            var smax := maxi(1, int(Combat.ITEMS[id].get("stack", 1)))
            _add_stack(combat.inventory, id, mini(qty, smax))

    # equipo: solo ranuras válidas, objeto del inventario y sin repetir objeto
    var raw_eq = data.get("equipped", {})
    var used := {}
    for slot in Combat.SLOTS:
        var id2 := str(raw_eq.get(slot, "")) if raw_eq is Dictionary else ""
        if id2 != "" and not used.has(id2) and combat.can_equip(id2, slot):
            combat.equipped[slot] = id2
            used[id2] = true
        else:
            combat.equipped[slot] = ""

    combat.recalc()
    combat.hp = combat.hp_max

    # monedero
    var au := maxi(0, int(data.get("aureus", 0)))
    combat.set_wallet(au, maxi(0, int(data.get("aureus_earned", au))), maxi(0, int(data.get("aureus_spent", 0))))

    # misiones: solo ids válidos, estados conocidos y progreso dentro de 0..need
    if quests != null:
        quests.apply_state(_sanitize_quests(data.get("quests", {})))
    return true


static func _sanitize_quests(raw) -> Dictionary:
    var out := {}
    if not (raw is Dictionary):
        return out
    for id in raw.keys():
        var def: Dictionary = GameData.quest(str(id))
        if def.is_empty() or not (raw[id] is Dictionary):
            continue
        var e: Dictionary = raw[id]
        var st := str(e.get("status", "none"))
        if not st in ["none", "active", "done"]:
            st = "none"
        var need_v := maxi(1, int(def.get("need", 1)))
        out[str(id)] = {"status": st, "kills": clampi(int(e.get("kills", 0)), 0, need_v)}
    return out


static func _add_stack(inv: Array, id: String, qty: int) -> void:
    var smax := maxi(1, int(Combat.ITEMS[id].get("stack", 1)))
    var left := qty
    if smax > 1:
        for e in inv:
            if left <= 0:
                break
            if e["id"] == id and int(e["qty"]) < smax:
                var add := mini(smax - int(e["qty"]), left)
                e["qty"] = int(e["qty"]) + add
                left -= add
    while left > 0 and inv.size() < Combat.INVENTORY_CAPACITY:
        var add2 := mini(smax, left)
        inv.append({"id": id, "qty": add2})
        left -= add2
