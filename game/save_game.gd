extends RefCounted
# Guardado persistente del personaje (Fase 5): aspecto, inventario, equipo, monedero,
# misiones, nivel, XP y derrotas en una base SQLite 3 por carpeta de guardado
# (user://saves/aetherion.db, o la carpeta de AETHERION_SAVE_DIR si está definida).
# Las tablas de perfiles viven junto a las de cuentas/personajes/seguridad del esquema
# versionado de game_db.gd (schema_version + migraciones numeradas). Las cuentas se
# gestionan en auth_store.gd (PBKDF2); aquí solo se leen y escriben perfiles.
# AETHERION_NO_SAVE=1 desactiva la carga y el guardado (herramientas de captura y pruebas viejas).
# El guardado local aplica a un jugador y al anfitrión; los clientes de red con cuenta
# (--user/--pass) tienen su perfil en el anfitrión/servidor bajo la clave acc_<cuenta>.

const Combat = preload("res://combat.gd")
const GameData = preload("res://game_data.gd")
const Neighbors = preload("res://neighbors.gd")
const VisitableServices = preload("res://valdoria_services.gd")
const GameDB = preload("res://game_db.gd")

const VERSION := 1
const DEFAULT_PROFILE := "viajero"
const PROFILE_MAX := 32
const DB_FILE := "aetherion.db"
const LOOK_KEYS := ["outfit", "clothes", "hair", "hair_color", "mask", "mount"]
# Aspecto numérico de creación de personaje (columnas nuevas de profiles desde el esquema v3).
const LOOK_EXTRA_KEYS := ["body", "skin", "hair_id", "hair_color_id", "beard", "beard_color_id", "beard_match", "eyes"]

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


# Nombre de perfil seguro: minúsculas, [a-z0-9_-], máximo 32 caracteres.
static func profile_slug(pname: String) -> String:
    var out := ""
    for ch in pname.strip_edges().to_lower():
        if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-":
            out += ch
    if out == "":
        out = DEFAULT_PROFILE
    return out.substr(0, PROFILE_MAX)


# Archivo de la base SQLite compartida por todos los perfiles de la carpeta de guardado.
static func db_path() -> String:
    return save_dir().path_join(DB_FILE)


static func exists(profile: String) -> bool:
    if disabled:
        return false
    var tables := _load_tables()
    if tables.is_empty():
        return false
    return not _find_profile(tables, profile_slug(profile)).is_empty()


# Lee el perfil desde la base SQLite. Devuelve {} si no existe, la base no es válida o la
# versión del perfil no coincide.
static func read(profile: String) -> Dictionary:
    if disabled:
        return {}
    var tables := _load_tables()
    if tables.is_empty():
        return {}
    return _profile_from_tables(tables, profile_slug(profile))


# Guarda (crea o reemplaza) el perfil en la base SQLite sin tocar los demás perfiles.
static func write(profile: String, data: Dictionary) -> bool:
    if disabled:
        return false
    var slug := profile_slug(profile)
    var tables := _load_tables()
    if tables.is_empty():
        tables = GameDB.empty_tables()
    GameDB._ensure_tables(tables)
    for k in ["profiles", "inventory", "equipped", "quests", "profile_unlocks"]:
        var kept: Array = []
        for r in tables[k]:
            if r is Dictionary and str(r.get("profile", "")) != slug:
                kept.append(r)
        tables[k] = kept
    tables["meta"] = [{"key": "schema", "value": str(VERSION)}]
    var look = data.get("look", {})
    if not (look is Dictionary):
        look = {}
    var prow := {
        "profile": slug,
        "version": int(data.get("version", 0)),
        "name": str(data.get("name", "")),
        "saved_at": str(data.get("saved_at", "")),
        "level": int(data.get("level", 1)),
        "xp": int(data.get("xp", 0)),
        "kills": int(data.get("kills", 0)),
        "aureus": int(data.get("aureus", 0)),
        "aureus_earned": int(data.get("aureus_earned", 0)),
        "aureus_spent": int(data.get("aureus_spent", 0)),
    }
    for key in LOOK_KEYS:
        prow[key] = str(look.get(key, ""))
    for key in LOOK_EXTRA_KEYS:
        prow[key] = int(look[key]) if look.has(key) else null
    tables["profiles"].append(prow)
    var raw_inv = data.get("inventory", [])
    if raw_inv is Array:
        var slot := 0
        for e in raw_inv:
            if not (e is Dictionary):
                continue
            tables["inventory"].append({"profile": slug, "slot": slot, "id": str(e.get("id", "")), "qty": int(e.get("qty", 0))})
            slot += 1
    var raw_eq = data.get("equipped", {})
    if raw_eq is Dictionary:
        var eq_slots: Array = raw_eq.keys()
        eq_slots.sort()
        for slot_name in eq_slots:
            var eid := str(raw_eq[slot_name])
            if eid != "":
                tables["equipped"].append({"profile": slug, "slot": str(slot_name), "id": eid})
    var raw_q = data.get("quests", {})
    if raw_q is Dictionary:
        var qids: Array = raw_q.keys()
        qids.sort()
        for qid in qids:
            var qe = raw_q[qid]
            if not (qe is Dictionary):
                continue
            tables["quests"].append({"profile": slug, "id": str(qid), "status": str(qe.get("status", "none")), "kills": int(qe.get("kills", 0))})
    var raw_u = data.get("unlocks", [])
    if raw_u is Array:
        for u in raw_u:
            if not (u is Dictionary):
                continue
            var utype := str(u.get("item_type", ""))
            var uid := int(u.get("item_id", -1))
            if utype == "" or uid < 0:
                continue
            tables["profile_unlocks"].append({"profile": slug, "item_type": utype, "item_id": uid, "source": str(u.get("source", "")), "unlocked_at": str(u.get("unlocked_at", ""))})
    return GameDB.write(db_path(), tables)


# Borra todas las filas de un perfil. Devuelve false si el perfil no existe.
static func delete(profile: String) -> bool:
    if disabled:
        return false
    var slug := profile_slug(profile)
    var tables := _load_tables()
    if tables.is_empty() or _find_profile(tables, slug).is_empty():
        return false
    for k in ["profiles", "inventory", "equipped", "quests", "profile_unlocks"]:
        var kept: Array = []
        for r in tables.get(k, []):
            if r is Dictionary and str(r.get("profile", "")) != slug:
                kept.append(r)
        tables[k] = kept
    tables["meta"] = [{"key": "schema", "value": str(VERSION)}]
    return GameDB.write(db_path(), tables)


# Instantánea serializable del estado del jugador local (personaje, inventario, misiones,
# nivel y XP, monedero). No guarda la posición en el mundo.
static func collect(combat, quests, look: Dictionary, pname: String, unlocks: Array = []) -> Dictionary:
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
        "unlocks": unlocks.duplicate(true),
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
        if def.is_empty():
            def = Neighbors.quest(str(id))
        if def.is_empty():
            def = VisitableServices.quest(str(id))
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


# ---------- SQLite: perfiles y filas (esquema versionado en game_db.gd) ----------

# Lee la base actual y migra automáticamente las bases antiguas (5 o 6 tablas) al
# esquema v2; devuelve {} si la base está corrupta o no se puede migrar.
static func _load_tables() -> Dictionary:
    var res: Dictionary = GameDB.load_tables(db_path())
    if not bool(res.get("ok", false)):
        return {}
    var tables = res.get("tables", {})
    if not (tables is Dictionary):
        return {}
    if bool(res.get("migrated", false)):
        if not GameDB.write(db_path(), tables):
            return {}
    return tables


static func _find_profile(tables: Dictionary, slug: String) -> Dictionary:
    for row in tables.get("profiles", []):
        if row is Dictionary and str(row.get("profile", "")) == slug:
            return row
    return {}


static func _profile_from_tables(tables: Dictionary, slug: String) -> Dictionary:
    var row := _find_profile(tables, slug)
    if row.is_empty():
        return {}
    if int(row.get("version", 0)) != VERSION:
        return {}
    var data := {
        "version": int(row.get("version", 0)),
        "name": str(row.get("name", "")),
        "saved_at": str(row.get("saved_at", "")),
        "level": int(row.get("level", 1)),
        "xp": int(row.get("xp", 0)),
        "kills": int(row.get("kills", 0)),
        "aureus": int(row.get("aureus", 0)),
        "aureus_earned": int(row.get("aureus_earned", 0)),
        "aureus_spent": int(row.get("aureus_spent", 0)),
        "inventory": [],
        "equipped": {},
        "look": {},
        "quests": {},
        "unlocks": [],
    }
    for key in LOOK_KEYS:
        data["look"][key] = str(row.get(key, ""))
    for key in LOOK_EXTRA_KEYS:
        if row.has(key) and row[key] != null and str(row[key]) != "":
            data["look"][key] = int(row[key])
    var inv: Array = []
    for r in tables.get("inventory", []):
        if r is Dictionary and str(r.get("profile", "")) == slug:
            inv.append({"slot": int(r.get("slot", 0)), "id": str(r.get("id", "")), "qty": int(r.get("qty", 0))})
    inv.sort_custom(func(a, b): return int(a["slot"]) < int(b["slot"]))
    for e in inv:
        data["inventory"].append({"id": e["id"], "qty": e["qty"]})
    for r in tables.get("equipped", []):
        if r is Dictionary and str(r.get("profile", "")) == slug:
            var eid := str(r.get("id", ""))
            if eid != "":
                data["equipped"][str(r.get("slot", ""))] = eid
    for r in tables.get("quests", []):
        if r is Dictionary and str(r.get("profile", "")) == slug:
            data["quests"][str(r.get("id", ""))] = {"status": str(r.get("status", "none")), "kills": int(r.get("kills", 0))}
    for r in tables.get("profile_unlocks", []):
        if r is Dictionary and str(r.get("profile", "")) == slug:
            data["unlocks"].append({"item_type": str(r.get("item_type", "")), "item_id": int(r.get("item_id", 0)), "source": str(r.get("source", "")), "unlocked_at": str(r.get("unlocked_at", ""))})
    return data
