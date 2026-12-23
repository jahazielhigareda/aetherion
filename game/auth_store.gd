extends RefCounted
# Autenticación del anfitrión/servidor (Fase A): cuentas con PBKDF2-HMAC-SHA256 y sal
# aleatoria única (Crypto.hmac_digest + generate_random_bytes), clave de recuperación de
# 16 caracteres legibles (solo se guarda su hash), bloqueo por intentos fallidos (5 → 60 s
# y crece en bloqueos repetidos), límite por IP, registro de seguridad y CRUD básico de
# personajes. No usa dependencias externas ni escribe contraseñas en claro.
# Cada operación lee la base, aplica los cambios en memoria y la guarda una sola vez
# (transacción de archivo completo con temporal + rename).

const GameDB = preload("res://game_db.gd")
const SaveGame = preload("res://save_game.gd")
const CharacterLooks = preload("res://character_looks.gd")

const USERNAME_MIN := 3
const USERNAME_MAX := 16
const PASSWORD_MIN := 8
const PASSWORD_MAX := 64
const MAX_FAILED_ATTEMPTS := 5
const LOCK_BASE_SECONDS := 60
const LOCK_MAX_SECONDS := 3600
const IP_MAX_FAILS := 15
const IP_WINDOW_MS := 300000
const IP_BLOCK_MS := 60000
const TARGET_HASH_MS := 200.0
const PBKDF2_MIN_ITERATIONS := 20000
const PBKDF2_MAX_ITERATIONS := 500000
const SALT_BYTES := 16
const RECOVERY_LEN := 16
# Sin 0/O ni 1/l (tampoco I ni L para evitar confusiones al leer en voz alta).
const RECOVERY_ALPHABET := "23456789ABCDEFGHJKMNPQRSTUVWXYZ"
const DEFAULT_HASH_ITERATIONS := 54000
const MAX_CHARACTERS_PER_ACCOUNT := 3
const TUTORIAL_STATES := ["not_started", "in_progress", "done"]
const BLOCKED_NAME_WORDS := ["admin", "administrador", "moderador", "gm", "dios", "diosa", "nihkar", "sistema", "servidor", "staff", "soporte", "aetherion", "valdoria", "sylvaran"]

const MSG_BAD_CREDENTIALS := "Cuenta o contraseña incorrectas"
const MSG_USERNAME_TAKEN := "Ese nombre de cuenta ya está en uso"
const MSG_BAD_USERNAME := "La cuenta debe tener de 3 a 16 caracteres: letras, números o _"
const MSG_WEAK_PASSWORD := "La contraseña debe tener al menos 8 caracteres e incluir una letra y un número"
const MSG_BAD_RECOVERY := "Cuenta o clave de recuperación incorrectas"
const MSG_BANNED := "Cuenta suspendida"
const MSG_DB_ERROR := "Error de base de datos"
const MSG_TERMS := "Debes aceptar las condiciones"

static var _crypto: Crypto = null
static var _iterations_cache := 0
static var _ip_events := {}
static var _ip_block_until := {}


static func _c() -> Crypto:
	if _crypto == null:
		_crypto = Crypto.new()
	return _crypto


# ---------- PBKDF2-HMAC-SHA256 con Crypto (sin dependencias) ----------

static func _salt_bytes(salt_hex: String) -> PackedByteArray:
	if salt_hex == "":
		return PackedByteArray()
	return salt_hex.hex_decode()


static func pbkdf2_sha256(password: String, salt_hex: String, iterations: int) -> String:
	var crypto := _c()
	var key := password.to_utf8_buffer()
	var salt := _salt_bytes(salt_hex)
	var block := salt.duplicate()
	block.append_array(PackedByteArray([0, 0, 0, 1]))
	var iters: int = maxi(1, iterations)
	var u: PackedByteArray = crypto.hmac_digest(HashingContext.HASH_SHA256, key, block)
	var t: PackedByteArray = u.duplicate()
	for i in range(1, iters):
		u = crypto.hmac_digest(HashingContext.HASH_SHA256, key, u)
		for j in 32:
			t[j] = t[j] ^ u[j]
	return t.hex_encode()


# Calibra las iteraciones para ~200 ms en el anfitrión (se mide una muestra y se guarda
# el resultado por fila para poder subir las iteraciones más adelante).
static func calibrate_iterations(target_ms: float = TARGET_HASH_MS) -> int:
	if _iterations_cache > 0:
		return _iterations_cache
	var probe := 2000
	var t0 := Time.get_ticks_usec()
	pbkdf2_sha256("calibracion", "00112233445566778899aabbccddeeff", probe)
	var dt_ms: float = maxf(0.05, float(Time.get_ticks_usec() - t0) / 1000.0)
	var est: int = int(round((target_ms / dt_ms) * float(probe) / 1000.0)) * 1000
	est = clampi(est, PBKDF2_MIN_ITERATIONS, PBKDF2_MAX_ITERATIONS)
	_iterations_cache = est
	return est


static func reset_runtime_limits() -> void:
	_ip_events.clear()
	_ip_block_until.clear()


static func reset_iterations_cache() -> void:
	_iterations_cache = 0


static func _new_salt() -> String:
	return _c().generate_random_bytes(SALT_BYTES).hex_encode()


static func hash_secret(secret: String, iterations: int = 0) -> Dictionary:
	var iters := iterations if iterations > 0 else calibrate_iterations()
	var salt := _new_salt()
	return {"hash": pbkdf2_sha256(secret, salt, iters), "salt": salt, "iterations": iters}


static func verify_secret(secret: String, hash_hex: String, salt_hex: String, iterations: int) -> bool:
	if hash_hex == "" or salt_hex == "" or iterations <= 0:
		return false
	var got := pbkdf2_sha256(secret, salt_hex, iterations)
	return _c().constant_time_compare(hash_hex.to_utf8_buffer(), got.to_utf8_buffer())


static func safe_eq(a: String, b: String) -> bool:
	if a == "" or b == "" or a.length() != b.length():
		return false
	return _c().constant_time_compare(a.to_utf8_buffer(), b.to_utf8_buffer())


# ---------- claves de recuperación ----------

static func _generate_recovery_chars() -> String:
	var bytes := _c().generate_random_bytes(RECOVERY_LEN)
	var out := ""
	var n := RECOVERY_ALPHABET.length()
	for i in RECOVERY_LEN:
		out += RECOVERY_ALPHABET.substr(int(bytes[i]) % n, 1)
	return out


static func format_recovery_key(raw: String) -> String:
	var clean := normalize_recovery_key(raw)
	if clean.length() != RECOVERY_LEN:
		return clean
	return "%s-%s-%s-%s" % [clean.substr(0, 4), clean.substr(4, 4), clean.substr(8, 4), clean.substr(12, 4)]


static func normalize_recovery_key(raw: String) -> String:
	var out := ""
	for ch in raw.strip_edges().to_upper():
		if ch == "-" or ch == " " or ch == "_":
			continue
		if RECOVERY_ALPHABET.contains(ch):
			out += ch
	return out


static func valid_recovery_key_format(raw: String) -> bool:
	var clean := normalize_recovery_key(raw)
	if clean.length() != RECOVERY_LEN:
		return false
	for ch in clean:
		if not RECOVERY_ALPHABET.contains(ch):
			return false
	return true


# ---------- validación de cuenta y contraseña ----------

static func normalize_username(raw: String) -> String:
	return raw.strip_edges().to_lower()


static func valid_username(raw: String) -> bool:
	var u := raw.strip_edges()
	if u.length() < USERNAME_MIN or u.length() > USERNAME_MAX:
		return false
	for ch in u:
		var is_alpha := (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z")
		var is_digit := ch >= "0" and ch <= "9"
		if not is_alpha and not is_digit and ch != "_":
			return false
	return true


static func valid_password(pw: String) -> bool:
	if pw.length() < PASSWORD_MIN or pw.length() > PASSWORD_MAX:
		return false
	var has_letter := false
	var has_digit := false
	for ch in pw:
		if (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z"):
			has_letter = true
		elif ch >= "0" and ch <= "9":
			has_digit = true
	return has_letter and has_digit


# ---------- acceso a la base ----------

static func _now_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


static func _load() -> Dictionary:
	if SaveGame.disabled:
		return {"ok": false, "error": MSG_DB_ERROR, "code": "db_error"}
	var path := SaveGame.db_path()
	var res: Dictionary = GameDB.load_tables(path)
	if bool(res.get("corrupt", false)) or not bool(res.get("ok", false)):
		return {"ok": false, "error": MSG_DB_ERROR, "code": "db_error"}
	if bool(res.get("migrated", false)):
		if not GameDB.write(path, res["tables"]):
			return {"ok": false, "error": MSG_DB_ERROR, "code": "db_error"}
	return {"ok": true, "tables": res["tables"], "path": path}


static func _save(path: String, tables: Dictionary) -> bool:
	return GameDB.write(path, tables)


static func _fail(code: String, message: String, extra: Dictionary = {}) -> Dictionary:
	var out := {"ok": false, "code": code, "error": message}
	for k in extra.keys():
		out[k] = extra[k]
	return out


static func _ok(extra: Dictionary = {}) -> Dictionary:
	var out := {"ok": true, "code": "", "error": ""}
	for k in extra.keys():
		out[k] = extra[k]
	return out


# Crea la base si no existe, migra bases antiguas y hace la copia diaria.
static func initialize() -> Dictionary:
	if SaveGame.disabled:
		return _fail("db_error", MSG_DB_ERROR)
	var path := SaveGame.db_path()
	var res: Dictionary = GameDB.load_tables(path)
	if bool(res.get("corrupt", false)) or not bool(res.get("ok", false)):
		return _fail("db_error", MSG_DB_ERROR)
	var tables: Dictionary = res["tables"]
	if not bool(res.get("exists", false)) or bool(res.get("migrated", false)):
		if not GameDB.write(path, tables):
			return _fail("db_error", MSG_DB_ERROR)
	else:
		GameDB.backup_daily(path)
	var out := _ok({"version": GameDB.latest_version(tables), "migrated": bool(res.get("migrated", false)), "path": path})
	return out


static func log_event(event: String, account_id: int, peer_ip: String, detail: String) -> bool:
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return false
	GameDB.append_log(lr["tables"], event, account_id, peer_ip, detail)
	return _save(lr["path"], lr["tables"])


static func latest_schema_version() -> int:
	if SaveGame.disabled:
		return 0
	var res: Dictionary = GameDB.load_tables(SaveGame.db_path())
	if not bool(res.get("ok", false)):
		return 0
	return int(res.get("version", GameDB.latest_version(res["tables"])))


# ---------- límite por IP ----------

static func _ip_prune(peer_ip: String, now_ms: int) -> void:
	if peer_ip == "":
		return
	var arr = _ip_events.get(peer_ip, null)
	if not (arr is Array):
		_ip_events[peer_ip] = []
		return
	var kept: Array = []
	for t in arr:
		if now_ms - int(t) < IP_WINDOW_MS:
			kept.append(int(t))
	_ip_events[peer_ip] = kept


static func _ip_check(peer_ip: String, now_ms: int) -> Dictionary:
	if peer_ip == "":
		return {"blocked": false, "retry_after": 0}
	_ip_prune(peer_ip, now_ms)
	var until := int(_ip_block_until.get(peer_ip, 0))
	if until > now_ms:
		return {"blocked": true, "retry_after": int(ceil(float(until - now_ms) / 1000.0))}
	_ip_block_until.erase(peer_ip)
	var arr: Array = _ip_events.get(peer_ip, [])
	if arr.size() >= IP_MAX_FAILS:
		_ip_block_until[peer_ip] = now_ms + IP_BLOCK_MS
		return {"blocked": true, "retry_after": int(IP_BLOCK_MS / 1000)}
	return {"blocked": false, "retry_after": 0}


static func _ip_note_fail(peer_ip: String, now_ms: int) -> void:
	if peer_ip == "":
		return
	_ip_prune(peer_ip, now_ms)
	var arr: Array = _ip_events.get(peer_ip, [])
	arr.append(now_ms)
	_ip_events[peer_ip] = arr


# ---------- cuentas ----------

static func _find_account(tables: Dictionary, username: String) -> Dictionary:
	return GameDB.find_row(tables, "accounts", {"username": normalize_username(username)}, ["username"])


static func account_count() -> int:
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return 0
	return (lr["tables"]["accounts"] as Array).size()


static func get_account_by_username(username: String) -> Dictionary:
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return {}
	return _find_account(lr["tables"], username).duplicate(true)


static func list_accounts() -> Array:
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return []
	return (lr["tables"]["accounts"] as Array).duplicate(true)


static func account_set_banned(username: String, banned: bool) -> bool:
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return false
	var row := _find_account(lr["tables"], username)
	if row.is_empty():
		return false
	row["banned"] = 1 if banned else 0
	return _save(lr["path"], lr["tables"])


static func account_unlock(username: String) -> bool:
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return false
	var row := _find_account(lr["tables"], username)
	if row.is_empty():
		return false
	row["failed_attempts"] = 0
	row["locked_until"] = 0
	return _save(lr["path"], lr["tables"])


# Registro: cuenta 3–16 [A-Za-z0-9_], contraseña >= 8 con letra y número, sin correo.
# Genera la clave de recuperación y devuelve su texto en claro UNA sola vez; en la base
# solo queda el hash PBKDF2 de la clave con su propia sal.
static func register(username: String, password: String, peer_ip: String = "", now_ms: int = -1, accepted_terms: bool = true) -> Dictionary:
	if not accepted_terms:
		return _fail("terms_required", MSG_TERMS)
	var clean_user := username.strip_edges()
	if not valid_username(clean_user):
		return _fail("invalid_username", MSG_BAD_USERNAME)
	if not valid_password(password):
		return _fail("weak_password", MSG_WEAK_PASSWORD)
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return _fail("db_error", MSG_DB_ERROR)
	if lr.get("error", "") == MSG_DB_ERROR:
		return _fail("db_error", MSG_DB_ERROR)
	var tables: Dictionary = lr["tables"]
	var canonical := normalize_username(clean_user)
	if not _find_account(tables, canonical).is_empty():
		return _fail("username_taken", MSG_USERNAME_TAKEN)
	var now := now_ms if now_ms >= 0 else _now_ms()
	var pw_hash := hash_secret(password)
	var raw_recovery := _generate_recovery_chars()
	var rec_hash := hash_secret(raw_recovery)
	var row := {
		"id": GameDB.next_id(tables, "accounts"),
		"username": canonical,
		"password_hash": str(pw_hash["hash"]),
		"salt": str(pw_hash["salt"]),
		"iterations": int(pw_hash["iterations"]),
		"recovery_hash": str(rec_hash["hash"]),
		"recovery_salt": str(rec_hash["salt"]),
		"created_at": GameDB.now_text(),
		"last_login": "",
		"failed_attempts": 0,
		"locked_until": 0,
		"banned": 0,
	}
	tables["accounts"].append(row)
	GameDB.append_log(tables, "register", int(row["id"]), peer_ip, "Cuenta registrada: %s" % canonical)
	if not _save(lr["path"], tables):
		return _fail("db_error", MSG_DB_ERROR)
	return _ok({
		"account_id": int(row["id"]),
		"username": canonical,
		"recovery_key": format_recovery_key(raw_recovery),
		"iterations": int(row["iterations"]),
		"created_ms": now,
	})


static func _legacy_hash_matches(row: Dictionary, password: String) -> bool:
	var salt := str(row.get("pass_salt", ""))
	var expected := str(row.get("pass_hash", ""))
	if salt == "" or expected == "":
		return false
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update((salt + ":" + password).to_utf8_buffer())
	var got := ctx.finish().hex_encode()
	return safe_eq(expected, got)


static func _upgrade_legacy(tables: Dictionary, legacy: Dictionary, password: String, now_ms: int) -> Dictionary:
	var canonical := normalize_username(str(legacy.get("account", "")))
	if canonical == "":
		canonical = normalize_username(str(legacy.get("name", "")))
	if canonical == "":
		return {}
	var pw_hash := hash_secret(password)
	var raw_recovery := _generate_recovery_chars()
	var rec_hash := hash_secret(raw_recovery)
	var created_at := str(legacy.get("created_at", ""))
	if created_at == "":
		created_at = GameDB.now_text()
	var row := {
		"id": GameDB.next_id(tables, "accounts"),
		"username": canonical,
		"password_hash": str(pw_hash["hash"]),
		"salt": str(pw_hash["salt"]),
		"iterations": int(pw_hash["iterations"]),
		"recovery_hash": str(rec_hash["hash"]),
		"recovery_salt": str(rec_hash["salt"]),
		"created_at": created_at,
		"last_login": Time.get_datetime_string_from_system(false, true),
		"failed_attempts": 0,
		"locked_until": 0,
		"banned": 0,
	}
	tables["accounts"].append(row)
	GameDB.delete_rows(tables, "legacy_accounts", {"account": str(legacy.get("account", ""))})
	GameDB.append_log(tables, "legacy_upgrade", int(row["id"]), "", "Cuenta antigua migrada a PBKDF2: %s" % canonical)
	return {
		"row": row,
		"recovery_key": format_recovery_key(raw_recovery),
		"iterations": int(row["iterations"]),
		"created_ms": now_ms,
	}


# Autentica con mensaje genérico. Aplica bloqueo 5 fallos → 60 s (crece de 120, 240...
# hasta 3600 s en bloqueos repetidos), límite por IP y migración transparente de cuentas
# antiguas (SHA-256 + sal) a PBKDF2. Si la cuenta está bloqueada no calcula PBKDF2.
static func authenticate(username: String, password: String, peer_ip: String = "", now_ms: int = -1) -> Dictionary:
	var now := now_ms if now_ms >= 0 else _now_ms()
	var clean_user := username.strip_edges()
	if clean_user == "" or password == "":
		return _fail("bad_credentials", MSG_BAD_CREDENTIALS)
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return _fail("db_error", MSG_DB_ERROR)
	var tables: Dictionary = lr["tables"]
	var ip_state := _ip_check(peer_ip, now)
	if bool(ip_state["blocked"]):
		GameDB.append_log(tables, "ip_blocked", 0, peer_ip, "Demasiados intentos fallidos desde la IP")
		_save(lr["path"], tables)
		return _fail("ip_blocked", "Demasiados intentos desde esta conexión. Espera %d s" % int(ip_state["retry_after"]), {"retry_after": int(ip_state["retry_after"])})
	var canonical := normalize_username(clean_user)
	var row := _find_account(tables, canonical)
	if row.is_empty():
		# ¿cuenta antigua (SHA-256) pendiente de migrar?
		var legacy := GameDB.find_row(tables, "legacy_accounts", {"account": canonical}, ["account"])
		if legacy.is_empty():
			# misma carga de trabajo para usuarios inexistentes (evita distinguir por tiempo)
			pbkdf2_sha256(password, _new_salt(), calibrate_iterations())
			_ip_note_fail(peer_ip, now)
			GameDB.append_log(tables, "login_failed", 0, peer_ip, "Cuenta inexistente: %s" % canonical.substr(0, USERNAME_MAX))
			_save(lr["path"], tables)
			return _fail("bad_credentials", MSG_BAD_CREDENTIALS)
		if not _legacy_hash_matches(legacy, password):
			_ip_note_fail(peer_ip, now)
			GameDB.append_log(tables, "login_failed", 0, peer_ip, "Contraseña incorrecta (cuenta antigua): %s" % canonical.substr(0, USERNAME_MAX))
			_save(lr["path"], tables)
			return _fail("bad_credentials", MSG_BAD_CREDENTIALS)
		var up := _upgrade_legacy(tables, legacy, password, now)
		if up.is_empty():
			return _fail("bad_credentials", MSG_BAD_CREDENTIALS)
		_save(lr["path"], tables)
		return _ok({
			"account_id": int(up["row"]["id"]),
			"username": canonical,
			"recovery_key": str(up["recovery_key"]),
			"iterations": int(up["iterations"]),
			"legacy_upgrade": true,
		})
	var account_id := int(row.get("id", 0))
	var locked_until := int(row.get("locked_until", 0))
	if locked_until > now:
		var wait_s := int(ceil(float(locked_until - now) / 1000.0))
		GameDB.append_log(tables, "login_locked", account_id, peer_ip, "Intento durante bloqueo (%d s restantes)" % wait_s)
		_save(lr["path"], tables)
		return _fail("locked", "Cuenta bloqueada por intentos fallidos. Inténtalo de nuevo en %d s" % wait_s, {"retry_after": wait_s, "account_id": account_id, "username": canonical})
	var iterations := int(row.get("iterations", 0))
	var ok_pw := verify_secret(password, str(row.get("password_hash", "")), str(row.get("salt", "")), iterations)
	if not ok_pw:
		var failed := int(row.get("failed_attempts", 0)) + 1
		row["failed_attempts"] = failed
		var lock_s := 0
		if failed >= MAX_FAILED_ATTEMPTS and failed % MAX_FAILED_ATTEMPTS == 0:
			var round_i := int(failed / MAX_FAILED_ATTEMPTS)
			lock_s = mini(LOCK_MAX_SECONDS, LOCK_BASE_SECONDS * int(pow(2.0, float(round_i - 1))))
			row["locked_until"] = now + lock_s * 1000
			GameDB.append_log(tables, "account_locked", account_id, peer_ip, "Bloqueo %d s tras %d fallos" % [lock_s, failed])
		_ip_note_fail(peer_ip, now)
		GameDB.append_log(tables, "login_failed", account_id, peer_ip, "Contraseña incorrecta (%d fallos)" % failed)
		_save(lr["path"], tables)
		if lock_s > 0:
			return _fail("locked", "Cuenta bloqueada por intentos fallidos. Inténtalo de nuevo en %d s" % lock_s, {"retry_after": lock_s, "account_id": account_id, "username": canonical})
		return _fail("bad_credentials", MSG_BAD_CREDENTIALS)
	if int(row.get("banned", 0)) != 0:
		GameDB.append_log(tables, "login_banned", account_id, peer_ip, "Cuenta suspendida")
		_save(lr["path"], tables)
		return _fail("banned", MSG_BANNED, {"account_id": account_id, "username": canonical})
	row["failed_attempts"] = 0
	row["locked_until"] = 0
	row["last_login"] = GameDB.now_text()
	GameDB.append_log(tables, "login_ok", account_id, peer_ip, "Inicio de sesión correcto")
	if not _save(lr["path"], tables):
		return _fail("db_error", MSG_DB_ERROR)
	return _ok({"account_id": account_id, "username": canonical, "recovery_key": "", "iterations": iterations, "legacy_upgrade": false})


# Recuperación: cuenta + clave de recuperación + nueva contraseña. La clave se regenera
# tras usarla (la anterior deja de valer) y se devuelve la nueva una sola vez.
static func recover(username: String, recovery_key: String, new_password: String, peer_ip: String = "", now_ms: int = -1) -> Dictionary:
	var now := now_ms if now_ms >= 0 else _now_ms()
	if not valid_password(new_password):
		return _fail("weak_password", MSG_WEAK_PASSWORD)
	var clean_user := username.strip_edges()
	if clean_user == "" or recovery_key.strip_edges() == "":
		return _fail("bad_recovery", MSG_BAD_RECOVERY)
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return _fail("db_error", MSG_DB_ERROR)
	var tables: Dictionary = lr["tables"]
	var ip_state := _ip_check(peer_ip, now)
	if bool(ip_state["blocked"]):
		GameDB.append_log(tables, "ip_blocked", 0, peer_ip, "Demasiados intentos fallidos desde la IP")
		_save(lr["path"], tables)
		return _fail("ip_blocked", "Demasiados intentos desde esta conexión. Espera %d s" % int(ip_state["retry_after"]), {"retry_after": int(ip_state["retry_after"])})
	var canonical := normalize_username(clean_user)
	var row := _find_account(tables, canonical)
	if row.is_empty() or str(row.get("recovery_hash", "")) == "":
		# misma carga para no revelar si la cuenta existe
		pbkdf2_sha256(normalize_recovery_key(recovery_key), _new_salt(), calibrate_iterations())
		_ip_note_fail(peer_ip, now)
		GameDB.append_log(tables, "recovery_failed", 0, peer_ip, "Cuenta inexistente: %s" % canonical.substr(0, USERNAME_MAX))
		_save(lr["path"], tables)
		return _fail("bad_recovery", MSG_BAD_RECOVERY)
	var account_id := int(row.get("id", 0))
	if int(row.get("banned", 0)) != 0:
		GameDB.append_log(tables, "recovery_banned", account_id, peer_ip, "Recuperación en cuenta suspendida")
		_save(lr["path"], tables)
		return _fail("banned", MSG_BANNED, {"account_id": account_id, "username": canonical})
	var norm_key := normalize_recovery_key(recovery_key)
	var ok_key := verify_secret(norm_key, str(row.get("recovery_hash", "")), str(row.get("recovery_salt", "")), int(row.get("iterations", 0)))
	if not ok_key:
		_ip_note_fail(peer_ip, now)
		GameDB.append_log(tables, "recovery_failed", account_id, peer_ip, "Clave de recuperación incorrecta")
		_save(lr["path"], tables)
		return _fail("bad_recovery", MSG_BAD_RECOVERY)
	var pw_hash := hash_secret(new_password)
	var raw_new := _generate_recovery_chars()
	var rec_hash := hash_secret(raw_new)
	row["password_hash"] = str(pw_hash["hash"])
	row["salt"] = str(pw_hash["salt"])
	row["iterations"] = int(pw_hash["iterations"])
	row["recovery_hash"] = str(rec_hash["hash"])
	row["recovery_salt"] = str(rec_hash["salt"])
	row["failed_attempts"] = 0
	row["locked_until"] = 0
	GameDB.append_log(tables, "password_recovered", account_id, peer_ip, "Contraseña recuperada y clave regenerada")
	if not _save(lr["path"], tables):
		return _fail("db_error", MSG_DB_ERROR)
	return _ok({"account_id": account_id, "username": canonical, "recovery_key": format_recovery_key(raw_new), "iterations": int(row["iterations"])})


# ---------- personajes (esquema y CRUD mínimo para Fases C/E) ----------

static func _strip_accents(s: String) -> String:
	var map := {
		"á": "a", "à": "a", "ä": "a", "â": "a", "é": "e", "è": "e", "ë": "e", "ê": "e",
		"í": "i", "ì": "i", "ï": "i", "î": "i", "ó": "o", "ò": "o", "ö": "o", "ô": "o",
		"ú": "u", "ù": "u", "ü": "u", "û": "u", "ñ": "n", "ç": "c",
	}
	var out := ""
	for ch in s.to_lower():
		out += str(map.get(ch, ch))
	return out


static func character_name_error(raw_name: String) -> String:
	var nm := raw_name.strip_edges()
	if nm.length() < 3 or nm.length() > 16:
		return "El nombre debe tener de 3 a 16 caracteres"
	if nm != raw_name.strip_edges() or raw_name.find("  ") >= 0:
		return "El nombre no puede tener espacios dobles"
	var first_is_letter := false
	var letters := "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
	var accented := "áéíóúüñÁÉÍÓÚÜÑ"
	for i in nm.length():
		var ch := nm.substr(i, 1)
		if letters.contains(ch) or accented.contains(ch):
			if i == 0:
				first_is_letter = true
		elif ch >= "0" and ch <= "9":
			pass
		elif ch == " ":
			if i == 0 or i == nm.length() - 1:
				return "El nombre no puede empezar ni terminar con espacio"
		else:
			return "El nombre solo puede tener letras, números y espacios"
	if not first_is_letter:
		return "El nombre debe empezar con una letra"
	var low := _strip_accents(nm)
	for w in low.split(" ", false):
		if BLOCKED_NAME_WORDS.has(w):
			return "Ese nombre no está permitido"
		for bw in BLOCKED_NAME_WORDS:
			if w == bw:
				return "Ese nombre no está permitido"
	return ""


static func character_create(account_id: int, name: String, appearance: Dictionary = {}, peer_ip: String = "") -> Dictionary:
	var nm := name.strip_edges()
	var name_err := character_name_error(nm)
	if name_err != "":
		return _fail("invalid_name", name_err)
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return _fail("db_error", MSG_DB_ERROR)
	var tables: Dictionary = lr["tables"]
	var acc := GameDB.find_row(tables, "accounts", {"id": account_id})
	if acc.is_empty():
		return _fail("invalid_account", "La cuenta no existe")
	var mine := GameDB.find_rows(tables, "characters", {"account_id": account_id})
	if mine.size() >= MAX_CHARACTERS_PER_ACCOUNT:
		return _fail("character_limit", "Máximo %d personajes por cuenta" % MAX_CHARACTERS_PER_ACCOUNT)
	if not GameDB.find_row(tables, "characters", {"name": nm}, ["name"]).is_empty():
		return _fail("name_taken", "Ese nombre de personaje ya está en uso")
	var row := {
		"id": GameDB.next_id(tables, "characters"),
		"account_id": account_id,
		"name": nm,
		"appearance_json": JSON.stringify(appearance),
		"created_at": GameDB.now_text(),
		"last_played": "",
		"play_time_seconds": 0,
		"intro_seen": 0,
		"tutorial_state": "not_started",
		"tutorial_step": 0,
		"pos_x": 0.0,
		"pos_y": 0.0,
		"pos_z": 0.0,
		"hp": 100.0,
		"aureus_balance": 0,
		"aureus_total_earned": 0,
		"aureus_total_spent": 0,
		"inventory_json": "[]",
		"equipment_json": "{}",
	}
	tables["characters"].append(row)
	# Desbloqueos iniciales del personaje (versión básica): cuerpos, tonos de piel,
	# peinados, barbas, ojos y colores naturales. Los de fantasía quedan bloqueados.
	if not (tables.get("character_unlocks", null) is Array):
		tables["character_unlocks"] = []
	var unlock_time := GameDB.now_text()
	for u in CharacterLooks.default_unlocks():
		tables["character_unlocks"].append({"character_id": int(row["id"]), "item_type": str(u[0]), "item_id": int(u[1]), "source": "default", "unlocked_at": unlock_time})
	GameDB.append_log(tables, "character_created", account_id, peer_ip, "Personaje creado: %s" % nm)
	if not _save(lr["path"], tables):
		return _fail("db_error", MSG_DB_ERROR)
	return _ok({"id": int(row["id"]), "name": nm, "account_id": account_id})


static func characters_for_account(account_id: int) -> Array:
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return []
	return GameDB.find_rows(lr["tables"], "characters", {"account_id": account_id}).duplicate(true)


static func character_delete(account_id: int, character_id: int) -> bool:
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return false
	var tables: Dictionary = lr["tables"]
	var row := GameDB.find_row(tables, "characters", {"id": character_id, "account_id": account_id})
	if row.is_empty():
		return false
	GameDB.delete_rows(tables, "characters", {"id": character_id, "account_id": account_id})
	GameDB.delete_rows(tables, "character_unlocks", {"character_id": character_id})
	GameDB.append_log(tables, "character_deleted", account_id, "", "Personaje borrado: %s" % str(row.get("name", "")))
	return _save(lr["path"], tables)


static func character_find(account_id: int, character_id: int) -> Dictionary:
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return {}
	return GameDB.find_row(lr["tables"], "characters", {"id": character_id, "account_id": account_id}).duplicate(true)


# Filas de character_unlocks de un personaje.
static func character_unlocks(character_id: int) -> Array:
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return []
	return GameDB.find_rows(lr["tables"], "character_unlocks", {"character_id": character_id}).duplicate(true)


static func character_has_unlock(character_id: int, item_type: String, item_id: int) -> bool:
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return false
	return not GameDB.find_row(lr["tables"], "character_unlocks", {"character_id": character_id, "item_type": item_type, "item_id": item_id}).is_empty()


# Desbloquea un objeto para un personaje (lo usarán el botín/logros y el barbero NPC).
static func character_grant_unlock(character_id: int, item_type: String, item_id: int, source: String = "gameplay") -> bool:
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return false
	var tables: Dictionary = lr["tables"]
	if GameDB.find_row(tables, "characters", {"id": character_id}).is_empty():
		return false
	if not GameDB.find_row(tables, "character_unlocks", {"character_id": character_id, "item_type": item_type, "item_id": item_id}).is_empty():
		return true
	if not (tables.get("character_unlocks", null) is Array):
		tables["character_unlocks"] = []
	tables["character_unlocks"].append({"character_id": character_id, "item_type": item_type, "item_id": item_id, "source": source.substr(0, 32), "unlocked_at": GameDB.now_text()})
	GameDB.append_log(tables, "unlock_granted", 0, "", "%s %d (%s)" % [item_type, item_id, source.substr(0, 32)])
	return _save(lr["path"], tables)


static func character_touch(account_id: int, character_id: int) -> bool:
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return false
	var tables: Dictionary = lr["tables"]
	var row := GameDB.find_row(tables, "characters", {"id": character_id, "account_id": account_id})
	if row.is_empty():
		return false
	row["last_played"] = GameDB.now_text()
	return _save(lr["path"], tables)


# Marca la introducción como vista para un personaje (Fase D).
static func character_set_intro_seen(character_id: int) -> bool:
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return false
	var tables: Dictionary = lr["tables"]
	var row := GameDB.find_row(tables, "characters", {"id": character_id})
	if row.is_empty():
		return false
	row["intro_seen"] = 1
	return _save(lr["path"], tables)


static func character_set_tutorial(character_id: int, state: String, step: int) -> bool:
	if not TUTORIAL_STATES.has(state):
		return false
	var lr := _load()
	if not bool(lr.get("ok", false)):
		return false
	var tables: Dictionary = lr["tables"]
	var row := GameDB.find_row(tables, "characters", {"id": character_id})
	if row.is_empty():
		return false
	row["tutorial_state"] = state
	row["tutorial_step"] = maxi(0, step)
	return _save(lr["path"], tables)
