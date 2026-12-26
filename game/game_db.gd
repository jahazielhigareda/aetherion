extends RefCounted
# Capa de base de datos compartida por el guardado local (save_game.gd) y la
# autenticación del anfitrión (auth_store.gd). Usa sqlite_store.gd (SQLite 3 propio,
# sin dependencias). El esquema se versiona en la tabla schema_version y se migra con
# migraciones numeradas (MIGRATIONS). Todas las consultas se hacen con filtros y valores
# enlazados como datos (Dictionary), nunca concatenando texto del jugador en SQL.
# Cada guardado reemplaza el archivo completo de forma atómica (temporal + rename) tras
# hacer la copia diaria (7 copias con rotación). sqlite_store.gd no es un motor SQL:
# la unicidad y las claves foráneas se validan en la capa de aplicación.

const SqliteStore = preload("res://sqlite_store.gd")

const DB_VERSION := 4
const BACKUP_KEEP := 7
const DB_FILE := "aetherion.db"

# Migraciones numeradas. La versión 1 corresponde a las tablas locales de Fase 5
# (meta, profiles, inventory, equipped, quests y, opcionalmente, la vieja accounts).
const MIGRATIONS := [
	{"version": 1, "name": "base_local", "applied_at": ""},
	{"version": 2, "name": "auth_characters_security", "applied_at": ""},
	{"version": 3, "name": "character_creation", "applied_at": ""},
	{"version": 4, "name": "profile_unlocks", "applied_at": ""},
]

const LEGACY_V1_SCHEMA := [
	{"name": "meta", "columns": ["key", "value"], "sql": 'CREATE TABLE meta("key" TEXT, "value" TEXT)'},
	{"name": "profiles", "columns": ["profile", "version", "name", "saved_at", "level", "xp", "kills", "aureus", "aureus_earned", "aureus_spent", "outfit", "clothes", "hair", "hair_color", "mask", "mount"], "sql": 'CREATE TABLE profiles(profile TEXT, version INTEGER, name TEXT, saved_at TEXT, level INTEGER, xp INTEGER, kills INTEGER, aureus INTEGER, aureus_earned INTEGER, aureus_spent INTEGER, outfit TEXT, clothes TEXT, hair TEXT, hair_color TEXT, mask TEXT, mount TEXT)'},
	{"name": "inventory", "columns": ["profile", "slot", "id", "qty"], "sql": 'CREATE TABLE inventory(profile TEXT, slot INTEGER, id TEXT, qty INTEGER)'},
	{"name": "equipped", "columns": ["profile", "slot", "id"], "sql": 'CREATE TABLE equipped(profile TEXT, slot TEXT, id TEXT)'},
	{"name": "quests", "columns": ["profile", "id", "status", "kills"], "sql": 'CREATE TABLE quests(profile TEXT, id TEXT, status TEXT, kills INTEGER)'},
]

const LEGACY_V2_SCHEMA := [
	{"name": "meta", "columns": ["key", "value"], "sql": 'CREATE TABLE meta("key" TEXT, "value" TEXT)'},
	{"name": "profiles", "columns": ["profile", "version", "name", "saved_at", "level", "xp", "kills", "aureus", "aureus_earned", "aureus_spent", "outfit", "clothes", "hair", "hair_color", "mask", "mount"], "sql": 'CREATE TABLE profiles(profile TEXT, version INTEGER, name TEXT, saved_at TEXT, level INTEGER, xp INTEGER, kills INTEGER, aureus INTEGER, aureus_earned INTEGER, aureus_spent INTEGER, outfit TEXT, clothes TEXT, hair TEXT, hair_color TEXT, mask TEXT, mount TEXT)'},
	{"name": "inventory", "columns": ["profile", "slot", "id", "qty"], "sql": 'CREATE TABLE inventory(profile TEXT, slot INTEGER, id TEXT, qty INTEGER)'},
	{"name": "equipped", "columns": ["profile", "slot", "id"], "sql": 'CREATE TABLE equipped(profile TEXT, slot TEXT, id TEXT)'},
	{"name": "quests", "columns": ["profile", "id", "status", "kills"], "sql": 'CREATE TABLE quests(profile TEXT, id TEXT, status TEXT, kills INTEGER)'},
	{"name": "accounts", "columns": ["account", "pass_salt", "pass_hash", "name", "created_at"], "sql": 'CREATE TABLE accounts(account TEXT, pass_salt TEXT, pass_hash TEXT, name TEXT, created_at TEXT)'},
]

const SCHEMA_V2 := [
	{"name": "schema_version", "columns": ["version", "applied_at"], "sql": 'CREATE TABLE schema_version(version INTEGER, applied_at TEXT)'},
	{"name": "meta", "columns": ["key", "value"], "sql": 'CREATE TABLE meta("key" TEXT, "value" TEXT)'},
	{"name": "profiles", "columns": ["profile", "version", "name", "saved_at", "level", "xp", "kills", "aureus", "aureus_earned", "aureus_spent", "outfit", "clothes", "hair", "hair_color", "mask", "mount"], "sql": 'CREATE TABLE profiles(profile TEXT, version INTEGER, name TEXT, saved_at TEXT, level INTEGER, xp INTEGER, kills INTEGER, aureus INTEGER, aureus_earned INTEGER, aureus_spent INTEGER, outfit TEXT, clothes TEXT, hair TEXT, hair_color TEXT, mask TEXT, mount TEXT)'},
	{"name": "inventory", "columns": ["profile", "slot", "id", "qty"], "sql": 'CREATE TABLE inventory(profile TEXT, slot INTEGER, id TEXT, qty INTEGER)'},
	{"name": "equipped", "columns": ["profile", "slot", "id"], "sql": 'CREATE TABLE equipped(profile TEXT, slot TEXT, id TEXT)'},
	{"name": "quests", "columns": ["profile", "id", "status", "kills"], "sql": 'CREATE TABLE quests(profile TEXT, id TEXT, status TEXT, kills INTEGER)'},
	{"name": "legacy_accounts", "columns": ["account", "pass_salt", "pass_hash", "name", "created_at"], "sql": 'CREATE TABLE legacy_accounts(account TEXT, pass_salt TEXT, pass_hash TEXT, name TEXT, created_at TEXT)'},
	{"name": "accounts", "columns": ["id", "username", "password_hash", "salt", "iterations", "recovery_hash", "recovery_salt", "created_at", "last_login", "failed_attempts", "locked_until", "banned"], "sql": 'CREATE TABLE accounts(id INTEGER, username TEXT, password_hash TEXT, salt TEXT, iterations INTEGER, recovery_hash TEXT, recovery_salt TEXT, created_at TEXT, last_login TEXT, failed_attempts INTEGER, locked_until INTEGER, banned INTEGER)'},
	{"name": "characters", "columns": ["id", "account_id", "name", "appearance_json", "created_at", "last_played", "play_time_seconds", "intro_seen", "tutorial_state", "tutorial_step", "pos_x", "pos_y", "pos_z", "hp", "aureus_balance", "aureus_total_earned", "aureus_total_spent", "inventory_json", "equipment_json"], "sql": 'CREATE TABLE characters(id INTEGER, account_id INTEGER, name TEXT, appearance_json TEXT, created_at TEXT, last_played TEXT, play_time_seconds INTEGER, intro_seen INTEGER, tutorial_state TEXT, tutorial_step INTEGER, pos_x REAL, pos_y REAL, pos_z REAL, hp REAL, aureus_balance INTEGER, aureus_total_earned INTEGER, aureus_total_spent INTEGER, inventory_json TEXT, equipment_json TEXT)'},
	{"name": "security_log", "columns": ["id", "time", "event", "account_id", "peer_ip", "detail"], "sql": 'CREATE TABLE security_log(id INTEGER, time TEXT, event TEXT, account_id INTEGER, peer_ip TEXT, detail TEXT)'},
]

# Esquema v3 (creación de personaje): profiles añade el aspecto numérico y se crea
# character_unlocks(character_id, item_type, item_id, source, unlocked_at).
const SCHEMA := [
	{"name": "schema_version", "columns": ["version", "applied_at"], "sql": 'CREATE TABLE schema_version(version INTEGER, applied_at TEXT)'},
	{"name": "meta", "columns": ["key", "value"], "sql": 'CREATE TABLE meta("key" TEXT, "value" TEXT)'},
	{"name": "profiles", "columns": ["profile", "version", "name", "saved_at", "level", "xp", "kills", "aureus", "aureus_earned", "aureus_spent", "outfit", "clothes", "hair", "hair_color", "mask", "mount", "body", "skin", "hair_id", "hair_color_id", "beard", "beard_color_id", "beard_match", "eyes"], "sql": 'CREATE TABLE profiles(profile TEXT, version INTEGER, name TEXT, saved_at TEXT, level INTEGER, xp INTEGER, kills INTEGER, aureus INTEGER, aureus_earned INTEGER, aureus_spent INTEGER, outfit TEXT, clothes TEXT, hair TEXT, hair_color TEXT, mask TEXT, mount TEXT, body INTEGER, skin INTEGER, hair_id INTEGER, hair_color_id INTEGER, beard INTEGER, beard_color_id INTEGER, beard_match INTEGER, eyes INTEGER)'},
	{"name": "inventory", "columns": ["profile", "slot", "id", "qty"], "sql": 'CREATE TABLE inventory(profile TEXT, slot INTEGER, id TEXT, qty INTEGER)'},
	{"name": "equipped", "columns": ["profile", "slot", "id"], "sql": 'CREATE TABLE equipped(profile TEXT, slot TEXT, id TEXT)'},
	{"name": "quests", "columns": ["profile", "id", "status", "kills"], "sql": 'CREATE TABLE quests(profile TEXT, id TEXT, status TEXT, kills INTEGER)'},
	{"name": "legacy_accounts", "columns": ["account", "pass_salt", "pass_hash", "name", "created_at"], "sql": 'CREATE TABLE legacy_accounts(account TEXT, pass_salt TEXT, pass_hash TEXT, name TEXT, created_at TEXT)'},
	{"name": "accounts", "columns": ["id", "username", "password_hash", "salt", "iterations", "recovery_hash", "recovery_salt", "created_at", "last_login", "failed_attempts", "locked_until", "banned"], "sql": 'CREATE TABLE accounts(id INTEGER, username TEXT, password_hash TEXT, salt TEXT, iterations INTEGER, recovery_hash TEXT, recovery_salt TEXT, created_at TEXT, last_login TEXT, failed_attempts INTEGER, locked_until INTEGER, banned INTEGER)'},
	{"name": "characters", "columns": ["id", "account_id", "name", "appearance_json", "created_at", "last_played", "play_time_seconds", "intro_seen", "tutorial_state", "tutorial_step", "pos_x", "pos_y", "pos_z", "hp", "aureus_balance", "aureus_total_earned", "aureus_total_spent", "inventory_json", "equipment_json"], "sql": 'CREATE TABLE characters(id INTEGER, account_id INTEGER, name TEXT, appearance_json TEXT, created_at TEXT, last_played TEXT, play_time_seconds INTEGER, intro_seen INTEGER, tutorial_state TEXT, tutorial_step INTEGER, pos_x REAL, pos_y REAL, pos_z REAL, hp REAL, aureus_balance INTEGER, aureus_total_earned INTEGER, aureus_total_spent INTEGER, inventory_json TEXT, equipment_json TEXT)'},
	{"name": "security_log", "columns": ["id", "time", "event", "account_id", "peer_ip", "detail"], "sql": 'CREATE TABLE security_log(id INTEGER, time TEXT, event TEXT, account_id INTEGER, peer_ip TEXT, detail TEXT)'},
	{"name": "character_unlocks", "columns": ["character_id", "item_type", "item_id", "source", "unlocked_at"], "sql": 'CREATE TABLE character_unlocks(character_id INTEGER, item_type TEXT, item_id INTEGER, source TEXT, unlocked_at TEXT)'},
	{"name": "profile_unlocks", "columns": ["profile", "item_type", "item_id", "source", "unlocked_at"], "sql": 'CREATE TABLE profile_unlocks(profile TEXT, item_type TEXT, item_id INTEGER, source TEXT, unlocked_at TEXT)'},
]

const TABLE_NAMES := ["schema_version", "meta", "profiles", "inventory", "equipped", "quests", "legacy_accounts", "accounts", "characters", "security_log", "character_unlocks", "profile_unlocks"]


static func now_text() -> String:
	return Time.get_datetime_string_from_system(false, true)


static func _version_rows() -> Array:
	var now := now_text()
	var rows: Array = []
	for m in MIGRATIONS:
		if int(m["version"]) <= DB_VERSION:
			rows.append({"version": int(m["version"]), "applied_at": now})
	return rows


static func _ensure_tables(tables: Dictionary) -> void:
	for name in TABLE_NAMES:
		if not (tables.get(name, null) is Array):
			tables[name] = []
	if (tables["schema_version"] as Array).is_empty():
		tables["schema_version"] = _version_rows()


static func empty_tables() -> Dictionary:
	var t := {}
	for name in TABLE_NAMES:
		t[name] = []
	t["schema_version"] = _version_rows()
	return t


static func latest_version(tables: Dictionary) -> int:
	var v := 0
	for row in tables.get("schema_version", []):
		if row is Dictionary:
			v = maxi(v, int(row.get("version", 0)))
	return v


# Aplica las migraciones numeradas que falten sobre una copia de las tablas.
static func apply_migrations(tables: Dictionary) -> Dictionary:
	_ensure_tables(tables)
	var have := {}
	for row in tables["schema_version"]:
		if row is Dictionary:
			have[int(row.get("version", 0))] = true
	for m in MIGRATIONS:
		var v := int(m["version"])
		if v > DB_VERSION or have.has(v):
			continue
		# Migración 1 -> 2: conserva las tablas locales, archiva las cuentas viejas
		# (SHA-256) en legacy_accounts y añade accounts, characters y security_log.
		if v == 2:
			if not (tables.get("legacy_accounts", null) is Array):
				tables["legacy_accounts"] = []
			for old in tables.get("accounts", []):
				if old is Dictionary and str(old.get("account", "")) != "" and find_row(tables, "legacy_accounts", {"account": str(old.get("account", ""))}).is_empty():
					tables["legacy_accounts"].append(old)
			tables["accounts"] = []
			tables["characters"] = []
			tables["security_log"] = []
		# Migración 2 -> 3: añade character_unlocks y las columnas de aspecto en profiles
		# (las filas antiguas quedan con NULL en las columnas nuevas).
		if v == 3:
			_ensure_tables(tables)
		# Migración 3 -> 4: desbloqueos de perfil local (barbero fuera de cuenta).
		if v == 4:
			_ensure_tables(tables)
		append_log(tables, "migration", 0, "", "Migración %d→%d (%s)" % [v - 1, v, str(m["name"])])
		tables["schema_version"].append({"version": v, "applied_at": now_text()})
	return tables


# Migra una base antigua (v1: 5 tablas locales o 6 con la vieja accounts) al esquema v2.
static func migrate_legacy(legacy_tables: Dictionary) -> Dictionary:
	var out := empty_tables()
	for name in ["meta", "profiles", "inventory", "equipped", "quests"]:
		var src = legacy_tables.get(name, [])
		out[name] = src.duplicate(true) if src is Array else []
	out["legacy_accounts"] = []
	for old in legacy_tables.get("accounts", []):
		if old is Dictionary:
			out["legacy_accounts"].append(old.duplicate(true))
	out["schema_version"] = [{"version": 1, "applied_at": now_text()}]
	out["accounts"] = []
	out["characters"] = []
	out["security_log"] = []
	append_log(out, "migration", 0, "", "Migración 1→2 desde base anterior")
	out["schema_version"].append({"version": 2, "applied_at": now_text()})
	_ensure_tables(out)
	apply_migrations(out)
	return out


# Lee una base (nueva o antigua). Devuelve {ok, tables, version, exists, migrated, corrupt}.
# No escribe en disco: el llamador decide si persiste la migración con write().
static func load_tables(path: String) -> Dictionary:
	if path == "" or not FileAccess.file_exists(path):
		return {"ok": true, "tables": empty_tables(), "version": 0, "exists": false, "migrated": false, "corrupt": false}
	var res: Dictionary = SqliteStore.read_file(path, SCHEMA)
	if bool(res.get("ok", false)):
		var t = res.get("tables", {})
		if not (t is Dictionary):
			return {"ok": false, "tables": empty_tables(), "version": 0, "exists": true, "migrated": false, "corrupt": true}
		_ensure_tables(t)
		var ver := latest_version(t)
		if ver < DB_VERSION:
			apply_migrations(t)
			ver = latest_version(t)
			return {"ok": true, "tables": t, "version": ver, "exists": true, "migrated": true, "corrupt": false}
		return {"ok": true, "tables": t, "version": ver, "exists": true, "migrated": false, "corrupt": false}
	# Base v2 (esquema anterior a v3): se lee con SCHEMA_V2 y se migra añadiendo
	# character_unlocks y las columnas nuevas de profiles sin perder datos.
	var v2: Dictionary = SqliteStore.read_file(path, SCHEMA_V2)
	if bool(v2.get("ok", false)):
		var t2 = v2.get("tables", {})
		if t2 is Dictionary:
			_ensure_tables(t2)
			apply_migrations(t2)
			return {"ok": true, "tables": t2, "version": latest_version(t2), "exists": true, "migrated": true, "corrupt": false, "from_version": 2}
	for legacy_schema in [LEGACY_V2_SCHEMA, LEGACY_V1_SCHEMA]:
		var legacy: Dictionary = SqliteStore.read_file(path, legacy_schema)
		if bool(legacy.get("ok", false)):
			var lt = legacy.get("tables", {})
			if not (lt is Dictionary):
				continue
			var nt := migrate_legacy(lt)
			return {"ok": true, "tables": nt, "version": DB_VERSION, "exists": true, "migrated": true, "corrupt": false, "from_version": 1}
	return {"ok": false, "tables": empty_tables(), "version": 0, "exists": true, "migrated": false, "corrupt": true}


static func write(path: String, tables: Dictionary, do_backup := true) -> bool:
	if path == "":
		return false
	_ensure_tables(tables)
	if do_backup:
		backup_daily(path)
	return SqliteStore.write_file(path, SCHEMA, tables)


static func db_file() -> String:
	var env := OS.get_environment("AETHERION_SAVE_DIR")
	return ""


# ---------- copia diaria con rotación de 7 copias ----------

static func global_path(path: String) -> String:
	if path.begins_with("user://") or path.begins_with("res://"):
		return ProjectSettings.globalize_path(path)
	return path


# Copia la base a <carpeta>/backups/aetherion-AAA-MM-DD.db si aún no existe la de hoy,
# y conserva solo las 7 copias más recientes. Devuelve la ruta de la copia de hoy ("" si
# no hay base que copiar). `date` permite fijar la fecha en pruebas.
static func backup_daily(path: String, date: String = "") -> String:
	if path == "" or not FileAccess.file_exists(path):
		return ""
	var today := date.strip_edges()
	if today == "":
		today = Time.get_date_string_from_system()
	var src_abs := global_path(path)
	var dir_abs := src_abs.get_base_dir().path_join("backups")
	if not DirAccess.dir_exists_absolute(dir_abs):
		var err := DirAccess.make_dir_recursive_absolute(dir_abs)
		if err != OK and not DirAccess.dir_exists_absolute(dir_abs):
			return ""
	var target_abs := dir_abs.path_join("aetherion-%s.db" % today)
	if not FileAccess.file_exists(target_abs):
		if DirAccess.copy_absolute(src_abs, target_abs) != OK:
			return ""
	# rotación: solo las 7 copias más recientes (nombres ISO ordenables)
	var d := DirAccess.open(dir_abs)
	if d == null:
		return target_abs
	var copies: Array = []
	for f in d.get_files():
		var fn := str(f)
		if fn.begins_with("aetherion-") and fn.ends_with(".db"):
			copies.append(fn)
	copies.sort()
	while copies.size() > BACKUP_KEEP:
		var oldest := str(copies.pop_front())
		DirAccess.remove_absolute(dir_abs.path_join(oldest))
	return target_abs


# ---------- consultas con parámetros enlazados (sin SQL dinámico) ----------

static func _cell_match(actual, expected, ci: bool) -> bool:
	if actual == null:
		actual = ""
	if ci:
		return str(actual).to_lower() == str(expected).to_lower()
	if expected is String:
		return str(actual) == str(expected)
	if expected is int or expected is float:
		return float(actual) == float(expected)
	if expected is bool:
		return int(actual) != 0 if expected else int(actual) == 0
	return actual == expected


static func _row_matches(row, where: Dictionary, ci_cols: Array) -> bool:
	if not (row is Dictionary):
		return false
	for key in where.keys():
		var k := str(key)
		if not row.has(k):
			return false
		if not _cell_match(row[k], where[key], ci_cols.has(k)):
			return false
	return true


static func find_row(tables: Dictionary, table: String, where: Dictionary, ci_cols: Array = []) -> Dictionary:
	for row in tables.get(table, []):
		if _row_matches(row, where, ci_cols):
			return row
	return {}


static func find_rows(tables: Dictionary, table: String, where: Dictionary = {}, ci_cols: Array = []) -> Array:
	var out: Array = []
	for row in tables.get(table, []):
		if _row_matches(row, where, ci_cols):
			out.append(row)
	return out


static func next_id(tables: Dictionary, table: String) -> int:
	var top := 0
	for row in tables.get(table, []):
		if row is Dictionary:
			top = maxi(top, int(row.get("id", 0)))
	return top + 1


# Inserta una fila. Si la tabla tiene "id" y la fila no lo trae, asigna el siguiente.
static func insert_row(tables: Dictionary, table: String, row: Dictionary) -> Dictionary:
	_ensure_tables(tables)
	var r: Dictionary = row.duplicate(true)
	if not r.has("id") and _table_has_id(table):
		r["id"] = next_id(tables, table)
	tables[table].append(r)
	return r


static func update_rows(tables: Dictionary, table: String, where: Dictionary, changes: Dictionary, ci_cols: Array = []) -> int:
	var n := 0
	for row in tables.get(table, []):
		if _row_matches(row, where, ci_cols):
			for k in changes.keys():
				row[k] = changes[k]
			n += 1
	return n


static func delete_rows(tables: Dictionary, table: String, where: Dictionary, ci_cols: Array = []) -> int:
	var kept: Array = []
	var removed := 0
	for row in tables.get(table, []):
		if _row_matches(row, where, ci_cols):
			removed += 1
		else:
			kept.append(row)
	tables[table] = kept
	return removed


static func _table_has_id(table: String) -> bool:
	for t in SCHEMA:
		if str(t["name"]) == table:
			return (t["columns"] as Array).has("id")
	return false


static func append_log(tables: Dictionary, event: String, account_id: int, peer_ip: String, detail: String) -> Dictionary:
	_ensure_tables(tables)
	var row := {
		"id": next_id(tables, "security_log"),
		"time": now_text(),
		"event": event,
		"account_id": maxi(0, account_id),
		"peer_ip": peer_ip.substr(0, 64),
		"detail": detail.substr(0, 300),
	}
	tables["security_log"].append(row)
	return row
