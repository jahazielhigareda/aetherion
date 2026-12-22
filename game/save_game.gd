extends RefCounted
# Guardado persistente del personaje (Fase 5): aspecto, inventario, equipo, monedero,
# misiones, nivel, XP y derrotas en una base SQLite 3 por carpeta de guardado
# (user://saves/aetherion.db, o la carpeta de AETHERION_SAVE_DIR si está definida).
# Sin JSON: los datos viven en tablas relacionales (meta, profiles, inventory, equipped,
# quests y accounts) mediante sqlite_store.gd, legibles por cualquier herramienta SQLite estándar.
# AETHERION_NO_SAVE=1 desactiva la carga y el guardado (herramientas de captura y pruebas viejas).
# El guardado local aplica a un jugador y al anfitrión; los clientes de red con cuenta
# (--user/--pass) tienen su perfil en el anfitrión/servidor bajo la tabla accounts y la clave
# de perfil acc_<cuenta>; los invitados no se guardan.

const Combat = preload("res://combat.gd")
const GameData = preload("res://game_data.gd")
const SqliteStore = preload("res://sqlite_store.gd")

const VERSION := 1
const DEFAULT_PROFILE := "viajero"
const PROFILE_MAX := 32
const DB_FILE := "aetherion.db"
const LOOK_KEYS := ["outfit", "clothes", "hair", "hair_color", "mask", "mount"]

const ACCOUNT_MIN_NAME := 3
const ACCOUNT_MAX_NAME := 24
const ACCOUNT_MIN_PASS := 4
const ACCOUNT_MAX_PASS := 64
const SCHEMA_V1 := [
    {"name": "meta", "columns": ["key", "value"], "sql": 'CREATE TABLE meta("key" TEXT, "value" TEXT)'},
    {"name": "profiles", "columns": ["profile", "version", "name", "saved_at", "level", "xp", "kills", "aureus", "aureus_earned", "aureus_spent", "outfit", "clothes", "hair", "hair_color", "mask", "mount"], "sql": 'CREATE TABLE profiles(profile TEXT, version INTEGER, name TEXT, saved_at TEXT, level INTEGER, xp INTEGER, kills INTEGER, aureus INTEGER, aureus_earned INTEGER, aureus_spent INTEGER, outfit TEXT, clothes TEXT, hair TEXT, hair_color TEXT, mask TEXT, mount TEXT)'},
    {"name": "inventory", "columns": ["profile", "slot", "id", "qty"], "sql": 'CREATE TABLE inventory(profile TEXT, slot INTEGER, id TEXT, qty INTEGER)'},
    {"name": "equipped", "columns": ["profile", "slot", "id"], "sql": 'CREATE TABLE equipped(profile TEXT, slot TEXT, id TEXT)'},
    {"name": "quests", "columns": ["profile", "id", "status", "kills"], "sql": 'CREATE TABLE quests(profile TEXT, id TEXT, status TEXT, kills INTEGER)'},
]
const SCHEMA := [
    {"name": "meta", "columns": ["key", "value"], "sql": 'CREATE TABLE meta("key" TEXT, "value" TEXT)'},
    {"name": "profiles", "columns": ["profile", "version", "name", "saved_at", "level", "xp", "kills", "aureus", "aureus_earned", "aureus_spent", "outfit", "clothes", "hair", "hair_color", "mask", "mount"], "sql": 'CREATE TABLE profiles(profile TEXT, version INTEGER, name TEXT, saved_at TEXT, level INTEGER, xp INTEGER, kills INTEGER, aureus INTEGER, aureus_earned INTEGER, aureus_spent INTEGER, outfit TEXT, clothes TEXT, hair TEXT, hair_color TEXT, mask TEXT, mount TEXT)'},
    {"name": "inventory", "columns": ["profile", "slot", "id", "qty"], "sql": 'CREATE TABLE inventory(profile TEXT, slot INTEGER, id TEXT, qty INTEGER)'},
    {"name": "equipped", "columns": ["profile", "slot", "id"], "sql": 'CREATE TABLE equipped(profile TEXT, slot TEXT, id TEXT)'},
    {"name": "quests", "columns": ["profile", "id", "status", "kills"], "sql": 'CREATE TABLE quests(profile TEXT, id TEXT, status TEXT, kills INTEGER)'},
    {"name": "accounts", "columns": ["account", "pass_salt", "pass_hash", "name", "created_at"], "sql": 'CREATE TABLE accounts(account TEXT, pass_salt TEXT, pass_hash TEXT, name TEXT, created_at TEXT)'},
]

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
        tables = _empty_tables()
    for k in ["meta", "profiles", "inventory", "equipped", "quests", "accounts"]:
        if not (tables.get(k, null) is Array):
            tables[k] = []
    for k in ["profiles", "inventory", "equipped", "quests"]:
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
    return SqliteStore.write_file(db_path(), SCHEMA, tables)


# Borra todas las filas de un perfil. Devuelve false si el perfil no existe.
static func delete(profile: String) -> bool:
    if disabled:
        return false
    var slug := profile_slug(profile)
    var tables := _load_tables()
    if tables.is_empty() or _find_profile(tables, slug).is_empty():
        return false
    for k in ["profiles", "inventory", "equipped", "quests"]:
        var kept: Array = []
        for r in tables.get(k, []):
            if r is Dictionary and str(r.get("profile", "")) != slug:
                kept.append(r)
        tables[k] = kept
    tables["meta"] = [{"key": "schema", "value": str(VERSION)}]
    return SqliteStore.write_file(db_path(), SCHEMA, tables)


# ---------- cuentas de cliente (Fase 5, persistidas por el anfitrión/servidor) ----------

# Cuenta segura: minúsculas, [a-z0-9_-], de 3 a 24 caracteres; "" si no es válida.
static func account_slug(pname: String) -> String:
    var out := ""
    for ch in pname.strip_edges().to_lower():
        if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-":
            out += ch
    if out.length() < ACCOUNT_MIN_NAME or out.length() > ACCOUNT_MAX_NAME:
        return ""
    return out


# Clave de perfil de una cuenta (acc_<cuenta>); no choca con el perfil local del anfitrión.
static func account_profile(account: String) -> String:
    var slug := account_slug(account)
    if slug == "":
        return ""
    return "acc_" + slug


# Hash SHA-256 con sal de la contraseña (sin JSON ni texto plano en la base).
static func account_hash(salt: String, password: String) -> String:
    var ctx := HashingContext.new()
    ctx.start(HashingContext.HASH_SHA256)
    ctx.update((salt + ":" + password).to_utf8_buffer())
    return ctx.finish().hex_encode()


static func _hash_eq(a: String, b: String) -> bool:
    if a.length() != b.length() or a == "":
        return false
    var diff := 0
    for i in a.length():
        diff |= a.unicode_at(i) ^ b.unicode_at(i)
    return diff == 0


static func _find_account(tables: Dictionary, slug: String) -> Dictionary:
    for row in tables.get("accounts", []):
        if row is Dictionary and str(row.get("account", "")) == slug:
            return row
    return {}


static func account_exists(account: String) -> bool:
    if disabled:
        return false
    var slug := account_slug(account)
    if slug == "":
        return false
    return not _find_account(_load_tables(), slug).is_empty()


# Crea una cuenta nueva con contraseña con sal. Devuelve {ok, error, account, name, created}.
static func account_create(account: String, password: String, display_name: String = "") -> Dictionary:
    if disabled:
        return {"ok": false, "error": "El guardado está desactivado", "account": "", "name": "", "created": false}
    var slug := account_slug(account)
    if slug == "":
        return {"ok": false, "error": "La cuenta debe tener de 3 a 24 letras, números, - o _", "account": "", "name": "", "created": false}
    if password.length() < ACCOUNT_MIN_PASS or password.length() > ACCOUNT_MAX_PASS:
        return {"ok": false, "error": "La contraseña debe tener de 4 a 64 caracteres", "account": slug, "name": "", "created": false}
    var tables := _load_tables()
    if tables.is_empty():
        tables = _empty_tables()
    _ensure_tables(tables)
    if not _find_account(tables, slug).is_empty():
        return {"ok": false, "error": "Esa cuenta ya existe", "account": slug, "name": "", "created": false}
    var salt := Crypto.new().generate_random_bytes(8).hex_encode()
    var shown := display_name.strip_edges().substr(0, 16)
    if shown == "":
        shown = slug
    tables["accounts"].append({
        "account": slug, "pass_salt": salt, "pass_hash": account_hash(salt, password),
        "name": shown, "created_at": Time.get_datetime_string_from_system(false, true),
    })
    if not _write_tables(tables):
        return {"ok": false, "error": "No se pudo guardar la cuenta", "account": slug, "name": "", "created": false}
    return {"ok": true, "error": "", "account": slug, "name": shown, "created": true}


# Autentica una cuenta. Con auto_create = true registra la cuenta si no existe (LAN).
# Devuelve {ok, error, account, profile, name, created}.
static func account_auth(account: String, password: String, auto_create: bool = false, display_name: String = "") -> Dictionary:
    var fail := {"ok": false, "error": "", "account": "", "profile": "", "name": "", "created": false}
    if disabled:
        fail["error"] = "El guardado está desactivado"
        return fail
    var slug := account_slug(account)
    if slug == "":
        fail["error"] = "La cuenta debe tener de 3 a 24 letras, números, - o _"
        return fail
    fail["account"] = slug
    if password.length() < ACCOUNT_MIN_PASS or password.length() > ACCOUNT_MAX_PASS:
        fail["error"] = "La contraseña debe tener de 4 a 64 caracteres"
        return fail
    var tables := _load_tables()
    if tables.is_empty():
        tables = _empty_tables()
    _ensure_tables(tables)
    var row := _find_account(tables, slug)
    if row.is_empty():
        if not auto_create:
            fail["error"] = "Esa cuenta no existe"
            return fail
        var created: Dictionary = account_create(account, password, display_name)
        if not bool(created.get("ok", false)):
            fail["error"] = str(created.get("error", "No se pudo crear la cuenta"))
            return fail
        return {"ok": true, "error": "", "account": slug, "profile": account_profile(slug), "name": str(created.get("name", slug)), "created": true}
    if not _hash_eq(account_hash(str(row.get("pass_salt", "")), password), str(row.get("pass_hash", ""))):
        fail["error"] = "Contraseña incorrecta"
        return fail
    return {"ok": true, "error": "", "account": slug, "profile": account_profile(slug), "name": str(row.get("name", slug)), "created": false}


# Borra una cuenta (no borra su perfil). Devuelve false si no existe.
static func account_remove(account: String) -> bool:
    if disabled:
        return false
    var slug := account_slug(account)
    if slug == "":
        return false
    var tables := _load_tables()
    if tables.is_empty() or _find_account(tables, slug).is_empty():
        return false
    var kept: Array = []
    for row in tables.get("accounts", []):
        if row is Dictionary and str(row.get("account", "")) != slug:
            kept.append(row)
    tables["accounts"] = kept
    return _write_tables(tables)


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


# ---------- SQLite: perfiles y filas ----------

static func _empty_tables() -> Dictionary:
    return {"meta": [], "profiles": [], "inventory": [], "equipped": [], "quests": [], "accounts": []}


static func _ensure_tables(tables: Dictionary) -> void:
    for k in ["meta", "profiles", "inventory", "equipped", "quests", "accounts"]:
        if not (tables.get(k, null) is Array):
            tables[k] = []


static func _write_tables(tables: Dictionary) -> bool:
    _ensure_tables(tables)
    tables["meta"] = [{"key": "schema", "value": str(VERSION)}]
    return SqliteStore.write_file(db_path(), SCHEMA, tables)


# Lee la base actual (6 tablas) o una base anterior sin la tabla accounts (5 tablas).
static func _load_tables() -> Dictionary:
    var res: Dictionary = SqliteStore.read_file(db_path(), SCHEMA)
    if not bool(res.get("ok", false)):
        var legacy: Dictionary = SqliteStore.read_file(db_path(), SCHEMA_V1)
        if not bool(legacy.get("ok", false)):
            return {}
        var lt = legacy.get("tables", {})
        if not (lt is Dictionary):
            return {}
        lt["accounts"] = []
        return lt
    var tables = res.get("tables", {})
    return tables if tables is Dictionary else {}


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
    }
    for key in LOOK_KEYS:
        data["look"][key] = str(row.get(key, ""))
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
    return data
