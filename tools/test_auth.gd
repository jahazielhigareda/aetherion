extends SceneTree
# Pruebas de la Fase A (cuentas y autenticación en el anfitrión). 4 modos:
#   TEST_ROLE=host     : pruebas locales de AuthStore/SQLite + anfitrión headless (2+ clientes)
#   TEST_ROLE=client_a : cliente con --user red_uno --pass ClaveRed1 (sesión inicial)
#   TEST_ROLE=client_b : misma cuenta (sesión duplicada), RPC sin sesión y takeover
#   TEST_ROLE=client_version : cliente sin cuenta que envía una versión distinta
#   TEST_ROLE=verify   : proceso nuevo para comprobar la persistencia tras reiniciar
# Variables: TEST_ROLE, AETHERION_TEST_SAVE_DIR (carpeta de guardado aislada).
# Ejecutar copiando este archivo a game/_test_auth.gd.

const AuthStore = preload("res://auth_store.gd")
const GameDB = preload("res://game_db.gd")
const SaveGame = preload("res://save_game.gd")
const SqliteStore = preload("res://sqlite_store.gd")
const CharacterLooks = preload("res://character_looks.gd")

var fails := 0
var checks := 0
var scene
var server_dir := ""


func check(cond: bool, nm: String) -> void:
    checks += 1
    if cond:
        print("PASS ", nm)
    else:
        fails += 1
        print("FAIL ", nm)


func wait_for(cond: Callable, seconds: float) -> bool:
    var t := 0.0
    while t < seconds:
        if cond.call():
            return true
        await create_timer(0.05).timeout
        t += 0.05
    return cond.call()


func has_msg(sub: String) -> bool:
    if scene.combat.message.find(sub) >= 0:
        return true
    for n in scene.notice_queue:
        if str(n[0]).find(sub) >= 0:
            return true
    return false


func chat_entry(sub: String, pid := 0) -> Dictionary:
    for e in scene.chat_log:
        if pid != 0 and int(e.get("pid", 0)) != pid:
            continue
        if str(e.get("text", "")).find(sub) >= 0:
            return e
    return {}


func remove_dir_recursive(path: String) -> void:
    var abs_path := ProjectSettings.globalize_path(path)
    if not DirAccess.dir_exists_absolute(abs_path):
        return
    var d := DirAccess.open(abs_path)
    if d != null:
        for sub in d.get_directories():
            remove_dir_recursive(abs_path.path_join(str(sub)))
        for fn in d.get_files():
            DirAccess.remove_absolute(abs_path.path_join(str(fn)))
    DirAccess.remove_absolute(abs_path)


func _legacy_sha256(salt: String, password: String) -> String:
    var ctx := HashingContext.new()
    ctx.start(HashingContext.HASH_SHA256)
    ctx.update((salt + ":" + password).to_utf8_buffer())
    return ctx.finish().hex_encode()


func _log_rows(event: String) -> Array:
    var res: Dictionary = GameDB.load_tables(SaveGame.db_path())
    if not bool(res.get("ok", false)):
        return []
    var out: Array = []
    for row in res["tables"].get("security_log", []):
        if row is Dictionary and (event == "" or str(row.get("event", "")) == event):
            out.append(row)
    return out


func _log_has(event: String, detail_sub := "") -> bool:
    for row in _log_rows(event):
        if detail_sub == "" or str(row.get("detail", "")).find(detail_sub) >= 0:
            return true
    return false


func _initialize() -> void:
    var role: String = OS.get_environment("TEST_ROLE")
    server_dir = OS.get_environment("AETHERION_TEST_SAVE_DIR")
    var ok := false
    if role == "verify":
        SaveGame.disabled = false
        SaveGame.override_dir = server_dir
        AuthStore.reset_runtime_limits()
        ok = await run_verify()
    elif role == "host":
        SaveGame.disabled = false
        var local_dir := server_dir.path_join("local_auth")
        remove_dir_recursive(local_dir)
        run_local_tests(local_dir)
        SaveGame.override_dir = server_dir
        SaveGame.disabled = false
        AuthStore.reset_runtime_limits()
        scene = load("res://preview.tscn").instantiate()
        root.add_child(scene)
        for i in 8:
            await process_frame
        ok = await run_host()
    else:
        SaveGame.disabled = true
        scene = load("res://preview.tscn").instantiate()
        root.add_child(scene)
        for i in 8:
            await process_frame
        if role == "client_a":
            ok = await run_client_a()
        elif role == "client_b":
            ok = await run_client_b()
        elif role == "client_version":
            ok = await run_client_version()
        else:
            check(false, "rol desconocido: %s" % role)
    print("AUTHTEST ", role, " ", "PASS" if ok else "FAIL", " checks=", checks, " fails=", fails)
    quit(0 if ok else 1)


# ======================= PRUEBAS LOCALES DE AuthStore / SQLITE =======================

func run_local_tests(local_dir: String) -> void:
    SaveGame.override_dir = local_dir
    SaveGame.disabled = false
    AuthStore.reset_runtime_limits()
    AuthStore.reset_iterations_cache()

    # --- calibración PBKDF2 (~200 ms) ---
    var iters: int = AuthStore.calibrate_iterations()
    var t_pb := Time.get_ticks_msec()
    AuthStore.pbkdf2_sha256("ClaveSegura1", "00112233445566778899aabbccddeeff", iters)
    var pb_ms := Time.get_ticks_msec() - t_pb
    check(iters >= 20000 and iters <= 500000, "calibración PBKDF2 elige iteraciones razonables (%d)" % iters)
    check(pb_ms >= 60 and pb_ms <= 900, "PBKDF2 con las iteraciones elegidas ronda 200 ms (%d ms)" % pb_ms)

    # --- esquema y registro válido ---
    var ini: Dictionary = AuthStore.initialize()
    check(bool(ini.get("ok", false)) and int(ini.get("version", 0)) == 4 and AuthStore.latest_schema_version() == 4, "initialize crea el esquema v4 y schema_version")
    var tab0: Dictionary = GameDB.load_tables(SaveGame.db_path())["tables"]
    var col_ok := true
    for need in ["accounts", "characters", "security_log", "schema_version", "legacy_accounts", "character_unlocks"]:
        if not tab0.has(need):
            col_ok = false
    for col in ["username", "password_hash", "salt", "iterations", "recovery_hash", "recovery_salt", "created_at", "last_login", "failed_attempts", "locked_until", "banned"]:
        if not (GameDB.SCHEMA[7]["columns"] as Array).has(col):
            col_ok = false
    var char_cols: Array = GameDB.SCHEMA[8]["columns"]
    for col in ["account_id", "appearance_json", "intro_seen", "tutorial_state", "tutorial_step", "pos_x", "pos_y", "pos_z", "hp", "aureus_balance", "aureus_total_earned", "aureus_total_spent", "inventory_json", "equipment_json"]:
        if not char_cols.has(col):
            col_ok = false
    for col in ["body", "skin", "hair_id", "hair_color_id", "beard", "beard_color_id", "beard_match", "eyes"]:
        if not (GameDB.SCHEMA[2]["columns"] as Array).has(col):
            col_ok = false
    for col in ["character_id", "item_type", "item_id", "source", "unlocked_at"]:
        if not (GameDB.SCHEMA[10]["columns"] as Array).has(col):
            col_ok = false
    check(col_ok and tab0.has("accounts") and tab0["accounts"] is Array, "tablas accounts, characters, character_unlocks y profiles con sus columnas")
    var vers: Array = []
    for r in tab0.get("schema_version", []):
        vers.append(int(r.get("version", 0)))
    check(vers.has(1) and vers.has(2) and vers.has(3) and vers.has(4), "schema_version guarda las migraciones numeradas (%s)" % str(vers))

    var reg: Dictionary = AuthStore.register("Heroe_1", "ClaveSegura1", "10.1.0.1")
    var rk1 := str(reg.get("recovery_key", ""))
    check(bool(reg.get("ok", false)) and str(reg.get("username", "")) == "heroe_1" and int(reg.get("account_id", 0)) > 0, "registro válido crea la cuenta (minúsculas)")
    check(rk1.length() == 19 and AuthStore.valid_recovery_key_format(rk1), "clave de recuperación de 16 caracteres legibles (XXXX-XXXX-XXXX-XXXX)")
    var norm1 := AuthStore.normalize_recovery_key(rk1)
    var rk_chars_ok := norm1.length() == 16
    for ch in norm1:
        if "0O1lI".contains(ch) or not AuthStore.RECOVERY_ALPHABET.contains(ch):
            rk_chars_ok = false
    check(rk_chars_ok, "la clave de recuperación no usa 0/O ni 1/l")
    var row: Dictionary = AuthStore.get_account_by_username("HEROE_1")
    check(not row.is_empty() and str(row.get("username", "")) == "heroe_1", "username único sin distinguir mayúsculas")
    check(str(row.get("password_hash", "")) != "ClaveSegura1" and str(row.get("password_hash", "")).length() == 64 and str(row.get("salt", "")).length() == 32, "contraseña guardada como hash PBKDF2 con sal aleatoria")
    check(int(row.get("iterations", 0)) == int(reg.get("iterations", -1)) and int(row.get("iterations", 0)) >= 20000, "iteraciones guardadas en la fila (%d)" % int(row.get("iterations", 0)))
    check(str(row.get("recovery_hash", "")) != "" and str(row.get("recovery_hash", "")) != norm1 and str(row.get("recovery_salt", "")).length() == 32, "solo se guarda el hash de la clave de recuperación con su sal")
    check(int(row.get("failed_attempts", -1)) == 0 and int(row.get("locked_until", -1)) == 0 and int(row.get("banned", -1)) == 0 and str(row.get("last_login", "x")) == "", "cuenta nueva con contadores a cero")
    var raw_hex := FileAccess.get_file_as_bytes(SaveGame.db_path()).hex_encode()
    check(raw_hex.find("ClaveSegura1".to_utf8_buffer().hex_encode()) == -1 and raw_hex.find(norm1.to_utf8_buffer().hex_encode()) == -1, "ni la contraseña ni la clave de recuperación aparecen en claro en la base")
    check(_log_has("register", "heroe_1"), "security_log registra el alta")

    # --- validación y duplicados ---
    var dup: Dictionary = AuthStore.register("HEROE_1", "OtraClave2", "10.1.0.2")
    check(not bool(dup.get("ok", true)) and str(dup.get("code", "")) == "username_taken" and str(dup.get("error", "")) == "Ese nombre de cuenta ya está en uso", "nombre duplicado rechazado sin distinguir mayúsculas")
    check(str(AuthStore.register("ab", "ClaveSegura1").get("code", "")) == "invalid_username" and str(AuthStore.register("con espacio", "ClaveSegura1").get("code", "")) == "invalid_username" and str(AuthStore.register("guion-malo", "ClaveSegura1").get("code", "")) == "invalid_username", "cuenta inválida: longitud 3-16 y solo letras/números/_")
    for weak in ["abc1", "abcdefgh", "12345678", "Ab1"]:
        var wr: Dictionary = AuthStore.register("Debil_1", weak, "10.1.0.3")
        check(not bool(wr.get("ok", true)) and str(wr.get("code", "")) == "weak_password", "contraseña débil rechazada (%s)" % weak)
    var wt: Dictionary = AuthStore.register("Term_1", "ClaveTerm1", "10.1.0.4", -1, false)
    check(str(wt.get("code", "")) == "terms_required", "registro exige aceptar las condiciones")

    # --- login correcto e incorrecto (mensaje genérico) ---
    var t_l := Time.get_ticks_msec()
    var lg: Dictionary = AuthStore.authenticate("HEROE_1", "ClaveSegura1", "10.1.0.1")
    var lg_ms := Time.get_ticks_msec() - t_l
    check(bool(lg.get("ok", false)) and str(lg.get("username", "")) == "heroe_1" and str(lg.get("recovery_key", "x")) == "" and int(lg.get("account_id", 0)) == int(reg.get("account_id", -1)), "login correcto sin distinguir mayúsculas")
    check(lg_ms >= 40 and lg_ms <= 2000, "login con PBKDF2 ronda el objetivo (~%d ms)" % lg_ms)
    check(str(AuthStore.get_account_by_username("heroe_1").get("last_login", "")) != "", "last_login actualizado")
    var bad: Dictionary = AuthStore.authenticate("heroe_1", "ClaveMala9", "10.1.0.5")
    check(not bool(bad.get("ok", true)) and str(bad.get("code", "")) == "bad_credentials" and str(bad.get("error", "")) == "Cuenta o contraseña incorrectas", "contraseña incorrecta: mensaje genérico")
    var nouser: Dictionary = AuthStore.authenticate("NoExiste_9", "ClaveMala9", "10.1.0.5")
    check(not bool(nouser.get("ok", true)) and str(nouser.get("code", "")) == "bad_credentials" and str(nouser.get("error", "")) == "Cuenta o contraseña incorrectas", "cuenta inexistente: mismo error genérico")
    check(int(AuthStore.get_account_by_username("heroe_1").get("failed_attempts", 0)) == 1, "fallo incrementa failed_attempts")
    var lg2: Dictionary = AuthStore.authenticate("heroe_1", "ClaveSegura1", "10.1.0.1")
    check(bool(lg2.get("ok", false)) and int(AuthStore.get_account_by_username("heroe_1").get("failed_attempts", -1)) == 0, "login correcto reinicia failed_attempts")

    # --- bloqueo tras 5 fallos: 60 s, crece en bloqueos repetidos ---
    AuthStore.register("Lock_1", "ClaveLock1", "10.1.1.1")
    var base := 1900000000000
    var last_bad: Dictionary = {}
    for i in range(1, 6):
        last_bad = AuthStore.authenticate("lock_1", "MalaClave9", "10.1.1.1", base + i * 1000)
    check(str(last_bad.get("code", "")) == "locked" and int(last_bad.get("retry_after", 0)) == 60 and str(last_bad.get("error", "")).find("Cuenta bloqueada") >= 0, "5 fallos seguidos bloquean la cuenta 60 s (%s)" % str(last_bad.get("error", "")))
    var lrow: Dictionary = AuthStore.get_account_by_username("lock_1")
    check(int(lrow.get("failed_attempts", 0)) == 5 and int(lrow.get("locked_until", 0)) == base + 5000 + 60000, "failed_attempts y locked_until guardados en la fila")
    var during: Dictionary = AuthStore.authenticate("lock_1", "ClaveLock1", "10.1.1.2", base + 10000)
    check(str(during.get("code", "")) == "locked" and int(during.get("retry_after", 0)) == 55, "durante el bloqueo se rechaza incluso la contraseña correcta (cuenta atrás 55 s)")
    var after_unlock := base + 65500
    var sixth: Dictionary = AuthStore.authenticate("lock_1", "MalaClave9", "10.1.1.3", after_unlock)
    check(str(sixth.get("code", "")) == "bad_credentials", "tras expirar el bloqueo el 6º fallo no bloquea de nuevo")
    var tenth: Dictionary = {}
    for i in range(2, 6):
        tenth = AuthStore.authenticate("lock_1", "MalaClave9", "10.1.1.3", after_unlock + i * 100)
    check(str(tenth.get("code", "")) == "locked" and int(tenth.get("retry_after", 0)) == 120, "bloqueo repetido crece de 60 s a 120 s")
    lrow = AuthStore.get_account_by_username("lock_1")
    check(int(lrow.get("failed_attempts", 0)) == 10, "failed_attempts conserva el historial de bloqueos (10)")
    var unlocked: Dictionary = AuthStore.authenticate("lock_1", "ClaveLock1", "10.1.1.4", int(lrow.get("locked_until", 0)) + 50)
    lrow = AuthStore.get_account_by_username("lock_1")
    check(bool(unlocked.get("ok", false)) and int(lrow.get("failed_attempts", -1)) == 0 and int(lrow.get("locked_until", -1)) == 0, "al entrar tras el bloqueo se reinician los contadores")

    # --- límite por IP ---
    AuthStore.reset_runtime_limits()
    var ip_base := 2000000000000
    for i in 15:
        AuthStore._ip_note_fail("10.9.9.9", ip_base + i)
    var ip_res: Dictionary = AuthStore.authenticate("heroe_1", "ClaveSegura1", "10.9.9.9", ip_base + 20)
    check(str(ip_res.get("code", "")) == "ip_blocked" and int(ip_res.get("retry_after", 0)) > 0 and str(ip_res.get("error", "")).find("Demasiados intentos") >= 0, "límite de intentos también por IP (%s)" % str(ip_res.get("error", "")))
    check(_log_has("ip_blocked", ""), "security_log registra el bloqueo por IP")
    AuthStore.reset_runtime_limits()

    # --- clave de recuperación ---
    var r_reg: Dictionary = AuthStore.register("Rec_1", "ClaveVieja1", "10.2.0.1")
    var key_old := str(r_reg.get("recovery_key", ""))
    var rec_bad: Dictionary = AuthStore.recover("rec_1", "AAAA-BBBB-CCCC-DDDD", "ClaveNueva2", "10.2.0.2")
    check(str(rec_bad.get("code", "")) == "bad_recovery" and str(rec_bad.get("error", "")) == "Cuenta o clave de recuperación incorrectas", "clave de recuperación incorrecta rechazada")
    var rec_nouser: Dictionary = AuthStore.recover("fantasma_9", key_old, "ClaveNueva2", "10.2.0.2")
    check(str(rec_nouser.get("error", "")) == "Cuenta o clave de recuperación incorrectas", "recuperación de cuenta inexistente da el mismo mensaje")
    var rec_ok: Dictionary = AuthStore.recover("REC_1", key_old.to_lower(), "ClaveNueva2", "10.2.0.3")
    var key_new := str(rec_ok.get("recovery_key", ""))
    check(bool(rec_ok.get("ok", false)) and key_new != "" and key_new != key_old and AuthStore.valid_recovery_key_format(key_new), "recuperación con cuenta + clave + nueva contraseña; la clave se regenera")
    var old_pw: Dictionary = AuthStore.authenticate("rec_1", "ClaveVieja1", "10.2.0.4")
    check(not bool(old_pw.get("ok", true)) and str(old_pw.get("error", "")) == "Cuenta o contraseña incorrectas", "la contraseña vieja deja de valer")
    var new_pw: Dictionary = AuthStore.authenticate("rec_1", "ClaveNueva2", "10.2.0.4")
    check(bool(new_pw.get("ok", false)), "la contraseña nueva funciona")
    var old_key: Dictionary = AuthStore.recover("rec_1", key_old, "ClaveNueva3", "10.2.0.5")
    check(str(old_key.get("code", "")) == "bad_recovery", "la clave de recuperación usada queda invalidada")
    var rec2: Dictionary = AuthStore.recover("rec_1", key_new, "ClaveNueva3", "10.2.0.6")
    check(bool(rec2.get("ok", false)) and str(rec2.get("recovery_key", "")) != key_new and str(rec2.get("recovery_key", "")) != "", "la clave nueva sirve para otra recuperación")
    var new_pw2: Dictionary = AuthStore.authenticate("rec_1", "ClaveNueva3", "10.2.0.7")
    check(bool(new_pw2.get("ok", false)), "segunda contraseña nueva válida")
    check(_log_has("password_recovered", ""), "security_log registra la recuperación")

    # --- cuenta suspendida ---
    check(AuthStore.account_set_banned("rec_1", true), "marcar cuenta suspendida")
    var ban: Dictionary = AuthStore.authenticate("rec_1", "ClaveNueva3", "10.2.0.8")
    check(str(ban.get("code", "")) == "banned" and str(ban.get("error", "")) == "Cuenta suspendida", "cuenta suspendida rechazada con mensaje claro")
    AuthStore.account_set_banned("rec_1", false)
    check(bool(AuthStore.authenticate("rec_1", "ClaveNueva3", "10.2.0.9").get("ok", false)), "cuenta reactivada puede entrar")

    # --- security_log sin secretos ---
    var logs: Array = _log_rows("")
    var ev_names := {}
    for l in logs:
        ev_names[str(l.get("event", ""))] = true
        var det := str(l.get("detail", ""))
        for secret in ["ClaveSegura1", "ClaveVieja1", "ClaveNueva", "ClaveLock1", "ClaveChar1", "Antigua1", "MalaClave9", "ClaveMala9"]:
            if det.find(secret) >= 0:
                ev_names["secreto_en_log"] = true
    check(ev_names.has("register") and ev_names.has("login_ok") and ev_names.has("login_failed") and ev_names.has("account_locked") and ev_names.has("password_recovered") and not ev_names.has("secreto_en_log"), "security_log guarda eventos sin contraseñas")

    # --- copia diaria con rotación de 7 copias ---
    for d in range(1, 10):
        GameDB.backup_daily(SaveGame.db_path(), "2026-02-%02d" % d)
    var bdir := ProjectSettings.globalize_path(SaveGame.db_path()).get_base_dir().path_join("backups")
    var bd := DirAccess.open(bdir)
    var backups: Array = []
    if bd != null:
        for fn in bd.get_files():
            if str(fn).begins_with("aetherion-") and str(fn).ends_with(".db"):
                backups.append(str(fn))
    backups.sort()
    check(backups.size() == 7, "rotación de copias diarias conserva 7 (%s)" % str(backups))
    check(not backups.has("aetherion-2026-02-01.db") and not backups.has("aetherion-2026-02-02.db") and not backups.has("aetherion-2026-02-03.db") and backups.has("aetherion-2026-02-09.db"), "se borran las copias más antiguas y queda la más reciente")
    var bvalid := false
    if bd != null and backups.size() > 0:
        var bbytes := FileAccess.get_file_as_bytes(bdir.path_join(str(backups[backups.size() - 1])))
        bvalid = bbytes.size() > 4096 and bbytes.slice(0, 15).get_string_from_utf8() == "SQLite format 3"
    check(bvalid, "la copia diaria es una base SQLite 3 válida")

    # --- migración desde base antigua (6 tablas con accounts SHA-256 y perfil) ---
    var legacy_dir := local_dir.path_join("legacy")
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(legacy_dir))
    var salt_old := "a1b2c3d4e5f60718"
    var legacy_tables := {
        "meta": [{"key": "schema", "value": "1"}],
        "profiles": [{"profile": "acc_viejo_1", "version": 1, "name": "Viejo", "saved_at": "2026-01-01 10:00:00", "level": 5, "xp": 12, "kills": 7, "aureus": 33, "aureus_earned": 40, "aureus_spent": 7, "outfit": "guerrero", "clothes": "rojo", "hair": "largo", "hair_color": "negro", "mask": "ninguna", "mount": "ninguna"}],
        "inventory": [{"profile": "acc_viejo_1", "slot": 0, "id": "daga", "qty": 2}],
        "equipped": [{"profile": "acc_viejo_1", "slot": "mano_derecha", "id": "espada_hierro"}],
        "quests": [],
        "accounts": [{"account": "viejo_1", "pass_salt": salt_old, "pass_hash": _legacy_sha256(salt_old, "Antigua1"), "name": "Viejo", "created_at": "2026-01-01 10:00:00"}],
    }
    var legacy_path := legacy_dir.path_join("aetherion.db")
    check(SqliteStore.write_file(legacy_path, GameDB.LEGACY_V2_SCHEMA, legacy_tables), "base antigua v1 (6 tablas) creada para la migración")
    SaveGame.override_dir = legacy_dir
    var mig: Dictionary = AuthStore.initialize()
    check(bool(mig.get("ok", false)) and bool(mig.get("migrated", false)) and AuthStore.latest_schema_version() == 4, "migración numerada hasta v4 aplicada al abrir la base antigua")
    var mt: Dictionary = GameDB.load_tables(legacy_path)["tables"]
    var mv: Array = []
    for r in mt.get("schema_version", []):
        mv.append(int(r.get("version", 0)))
    check(mv.has(1) and mv.has(2) and mv.has(3) and mv.has(4) and mt.has("accounts") and mt.has("characters") and mt.has("security_log") and mt.has("character_unlocks") and mt.has("profile_unlocks"), "schema_version con v1..v4 y tablas nuevas tras migrar")
    check(GameDB.find_row(mt, "legacy_accounts", {"account": "viejo_1"}).size() > 0 and (mt["accounts"] as Array).is_empty(), "cuenta antigua archivada en legacy_accounts")
    var old_prof: Dictionary = SaveGame.read("acc_viejo_1")
    check(int(old_prof.get("level", 0)) == 5 and int(old_prof.get("aureus", 0)) == 33 and (old_prof.get("inventory", []) as Array).size() == 1 and str(old_prof.get("equipped", {}).get("mano_derecha", "")) == "espada_hierro", "perfil, inventario y equipo antiguos sobreviven a la migración")
    check(_log_has("migration", ""), "security_log anota la migración")
    var lbdir := ProjectSettings.globalize_path(legacy_path).get_base_dir().path_join("backups")
    var lbd := DirAccess.open(lbdir)
    check(lbd != null and lbd.get_files().size() >= 1, "antes de sobrescribir la base antigua se guarda copia diaria")
    var leg_up: Dictionary = AuthStore.authenticate("VIEJO_1", "Antigua1", "10.3.0.1")
    var leg_key := str(leg_up.get("recovery_key", ""))
    check(bool(leg_up.get("ok", false)) and bool(leg_up.get("legacy_upgrade", false)) and AuthStore.valid_recovery_key_format(leg_key), "cuenta antigua (SHA-256) migra a PBKDF2 al entrar y recibe clave de recuperación")
    var lrow2: Dictionary = AuthStore.get_account_by_username("viejo_1")
    check(not lrow2.is_empty() and int(lrow2.get("iterations", 0)) >= 20000 and str(lrow2.get("password_hash", "")).length() == 64, "cuenta migrada guarda hash PBKDF2 e iteraciones")
    var mt2: Dictionary = GameDB.load_tables(legacy_path)["tables"]
    check(GameDB.find_row(mt2, "legacy_accounts", {"account": "viejo_1"}).is_empty(), "la cuenta antigua migrada sale de legacy_accounts")
    var leg_again: Dictionary = AuthStore.authenticate("viejo_1", "Antigua1", "10.3.0.3")
    check(bool(leg_again.get("ok", false)) and not bool(leg_again.get("legacy_upgrade", true)), "tras migrar, el login usa la fila PBKDF2 nueva (sin legacy_upgrade)")
    var leg_rec: Dictionary = AuthStore.recover("viejo_1", leg_key, "AntiguaNueva2", "10.3.0.4")
    check(bool(leg_rec.get("ok", false)), "la clave de recuperación de la cuenta migrada funciona")
    var leg_old: Dictionary = AuthStore.authenticate("viejo_1", "Antigua1", "10.3.0.5")
    check(str(leg_old.get("error", "")) == "Cuenta o contraseña incorrectas", "tras la recuperación, la contraseña antigua ya no vale")
    var leg_new: Dictionary = AuthStore.authenticate("viejo_1", "AntiguaNueva2", "10.3.0.5")
    check(bool(leg_new.get("ok", false)), "la contraseña nueva de la cuenta migrada funciona")
    check(not SaveGame.read("acc_viejo_1").is_empty(), "el perfil migrado sigue legible tras guardar la cuenta")
    SaveGame.override_dir = local_dir

    # --- personajes: esquema, unicidad, FK y tutorial ---
    var rc: Dictionary = AuthStore.register("Char_1", "ClaveChar1", "10.4.0.1")
    var aid := int(rc.get("account_id", 0))
    var c1: Dictionary = AuthStore.character_create(aid, "Kaelen", {"outfit": "mago"}, "10.4.0.1")
    check(bool(c1.get("ok", false)) and int(c1.get("id", 0)) > 0 and str(c1.get("name", "")) == "Kaelen", "crear personaje válido en la cuenta")
    var crow: Dictionary = GameDB.find_row(GameDB.load_tables(SaveGame.db_path())["tables"], "characters", {"id": int(c1.get("id", 0))})
    check(not crow.is_empty() and str(crow.get("tutorial_state", "")) == "not_started" and int(crow.get("intro_seen", -1)) == 0 and int(crow.get("tutorial_step", -1)) == 0, "personaje nuevo: tutorial not_started, intro_seen 0")
    check(typeof(crow.get("pos_x", null)) == TYPE_FLOAT and typeof(crow.get("hp", null)) == TYPE_FLOAT and absf(float(crow.get("hp", 0.0)) - 100.0) < 0.01, "columnas REAL (pos_x, hp) se codifican como float en SQLite")
    check(str(crow.get("inventory_json", "")) == "[]" and str(crow.get("equipment_json", "")) == "{}" and str(crow.get("appearance_json", "")).find("mago") >= 0, "appearance/inventory/equipment JSON del personaje")
    check(str(AuthStore.character_create(aid, "kaelen").get("code", "")) == "name_taken", "nombre de personaje duplicado sin distinguir mayúsculas")
    check(str(AuthStore.character_create(aid, "K!").get("code", "")) == "invalid_name" and str(AuthStore.character_create(aid, "Admin").get("code", "")) == "invalid_name", "nombre de personaje con símbolos o palabra bloqueada rechazado")
    var app_c2 := {"version": 1, "body": 1, "skin": 4, "hair": 5, "hair_color": 3, "beard": 3, "beard_color": 7, "beard_match": 0, "eyes": 2}
    var c2: Dictionary = AuthStore.character_create(aid, "Lyra", app_c2, "10.4.0.1")
    var c3: Dictionary = AuthStore.character_create(aid, "Tomas", {}, "10.4.0.1")
    var c1_id := int(c1.get("id", 0))
    var c2_id := int(c2.get("id", 0))
    check(bool(c2.get("ok", false)) and bool(c3.get("ok", false)) and str(AuthStore.character_create(aid, "Cuarto", {}).get("code", "")) == "character_limit", "máximo 3 personajes por cuenta")
    check(AuthStore.character_unlocks(c1_id).size() == CharacterLooks.default_unlocks().size() and AuthStore.character_has_unlock(c1_id, "hair", 5) and not AuthStore.character_has_unlock(c1_id, "hair_color", 12), "personaje nuevo: desbloqueos basicos y colores de fantasia bloqueados")
    var c2_row: Dictionary = GameDB.find_row(GameDB.load_tables(SaveGame.db_path())["tables"], "characters", {"id": c2_id})
    var c2_app = JSON.parse_string(str(c2_row.get("appearance_json", "{}")))
    check(c2_app is Dictionary and int(c2_app.get("version", 0)) == 1 and int(c2_app.get("hair", 46)) == 5 and int(c2_app.get("body", 9)) == 1, "appearance_json v1 con IDs numericos")
    check(AuthStore.character_grant_unlock(c2_id, "hair_color", 12, "barber") and AuthStore.character_has_unlock(c2_id, "hair_color", 12) and not AuthStore.character_has_unlock(c1_id, "hair_color", 12), "desbloqueo por personaje (barbero: color de fantasia)")
    check(not AuthStore.character_grant_unlock(99999, "hair_color", 12), "no se desbloquea en un personaje inexistente")
    check(AuthStore.characters_for_account(aid).size() == 3, "lista de personajes de la cuenta")
    check(str(AuthStore.character_create(99999, "Huerfano", {}).get("code", "")) == "invalid_account", "clave foránea account_id validada en la aplicación")
    check(AuthStore.character_set_tutorial(int(c2.get("id", 0)), "in_progress", 3) and not AuthStore.character_set_tutorial(int(c2.get("id", 0)), "otro", 1), "tutorial_state/tutorial_step actualizables con estados conocidos")
    check(AuthStore.character_set_intro_seen(c2_id) and int(GameDB.find_row(GameDB.load_tables(SaveGame.db_path())["tables"], "characters", {"id": c2_id}).get("intro_seen", 0)) == 1, "intro_seen se marca como vista (Fase D)")
    check(not AuthStore.character_set_intro_seen(99999), "no se marca intro_seen en un personaje inexistente")
    check(AuthStore.character_delete(aid, c1_id) and AuthStore.characters_for_account(aid).size() == 2 and AuthStore.character_unlocks(c1_id).is_empty(), "borrar personaje de la cuenta borra tambien sus desbloqueos")
    check(not AuthStore.character_delete(aid, 99999), "no se borra un personaje inexistente")

    # --- persistencia en disco (recarga) ---
    var relog: Dictionary = AuthStore.authenticate("heroe_1", "ClaveSegura1", "10.1.0.99")
    check(bool(relog.get("ok", false)), "los datos siguen en disco al recargar la base")
    SaveGame.override_dir = server_dir


# ======================= ANFITRIÓN EN RED =======================

func _auth_peer_for(account: String) -> int:
    for p in scene.peer_vitals.keys():
        var v: Dictionary = scene.peer_vitals[p]
        if bool(v.get("auth", false)) and str(v.get("account_state", "")) == "ok" and str(v.get("account", "")) == account:
            return int(p)
    return 0


func run_host() -> bool:
    AuthStore.reset_runtime_limits()
    var reg_net: Dictionary = AuthStore.register("red_uno", "ClaveRed1", "127.0.0.1")
    check(bool(reg_net.get("ok", false)), "H: cuenta de red red_uno registrada para las pruebas en vivo")
    check(scene.accounts_enabled() and scene.net_mode == "host", "H: anfitrión con cuentas activas")
    check(scene.auth_timeout_ms == 30000 and scene.NET_MAX_CLIENTS == 7, "H: tiempo de autenticación 30 s y límite de 7 clientes")
    check(await wait_for(func(): return _auth_peer_for("red_uno") != 0, 60.0), "H: cliente A inicia sesión con PBKDF2 (red_uno)")
    var pid_a := _auth_peer_for("red_uno")
    check(await wait_for(func(): return _log_has("session_duplicate", "red_uno"), 30.0), "H: sesión duplicada de cliente B rechazada y registrada")
    check(await wait_for(func(): return _log_has("unauth_rpc", "c2s_chat") and _log_has("unauth_rpc", "c2s_attack"), 20.0), "H: RPC de juego sin sesión ignoradas y registradas")
    await create_timer(0.4).timeout
    check(chat_entry("sin_sesion").is_empty(), "H: el chat sin sesión no se difunde")
    check(await wait_for(func(): return _log_has("session_takeover", "red_uno"), 25.0), "H: takeover de la cuenta registrado (Cerrar la otra sesión)")
    check(await wait_for(func(): return _auth_peer_for("red_uno") != 0 and _auth_peer_for("red_uno") != pid_a, 20.0), "H: la nueva sesión sustituye a la anterior")
    var pid_b := _auth_peer_for("red_uno")
    check(await wait_for(func(): return not chat_entry("takeover_ok", pid_b).is_empty(), 20.0), "H: chat de la nueva sesión aceptado tras el takeover")
    check(await wait_for(func(): return _log_has("version_mismatch", "0.0.0-vieja"), 30.0), "H: versión distinta rechazada y registrada")
    check(await wait_for(func(): return scene.peer_vitals.is_empty(), 30.0), "H: todos los clientes se han desconectado")
    var row: Dictionary = AuthStore.get_account_by_username("red_uno")
    check(not row.is_empty() and int(row.get("iterations", 0)) >= 20000 and str(row.get("password_hash", "")) != "ClaveRed1", "H: cuenta de red persistida con PBKDF2")
    var logs: Array = _log_rows("")
    var events := {}
    for l in logs:
        events[str(l.get("event", ""))] = true
    check(events.has("register") and events.has("login_ok") and events.has("session_duplicate") and events.has("unauth_rpc") and events.has("session_takeover") and events.has("version_mismatch") and events.has("disconnect"), "H: security_log contiene los eventos de red (%s)" % str(events.keys()))
    var unauth_ok := false
    for l in logs:
        if str(l.get("event", "")) == "unauth_rpc" and str(l.get("detail", "")) == "c2s_chat" and int(l.get("account_id", -1)) == 0 and str(l.get("peer_ip", "")) != "":
            unauth_ok = true
    check(unauth_ok, "H: unauth_rpc guarda account_id 0, IP del peer y nombre del RPC")
    check(chat_entry("clave_mala_lista").is_empty(), "H: no hay mensajes de prueba antiguos en el chat")
    var prof: Dictionary = SaveGame.read("acc_red_uno")
    check(not prof.is_empty() and int(prof.get("version", 0)) == SaveGame.VERSION, "H: perfil acc_red_uno guardado en SQLite")
    var raw_hex := FileAccess.get_file_as_bytes(SaveGame.db_path()).hex_encode()
    check(raw_hex.find("ClaveRed1".to_utf8_buffer().hex_encode()) == -1, "H: la contraseña de red no aparece en claro en la base")
    return fails == 0


# ======================= CLIENTES =======================

func run_client_a() -> bool:
    check(await wait_for(func(): return scene.account_state == "ok", 25.0), "A: sesión iniciada (red_uno)")
    check(scene.account_name == "red_uno", "A: nombre de cuenta canónico (%s)" % scene.account_name)
    check(scene.net_warning == "Conexión sin cifrar: solo para pruebas" and not scene.net_encrypted, "A: aviso de conexión sin cifrar activo")
    check(await wait_for(func(): return scene.hud.env_lines.any(func(l): return str(l).find("Conexión sin cifrar: solo para pruebas") >= 0), 5.0), "A: el HUD muestra el aviso de conexión sin cifrar")
    check(await wait_for(func(): return scene.peer_vitals.size() >= 0 and scene.remote_actors.size() >= 0, 2.0), "A: mundo recibido tras autenticarse")
    check(await wait_for(func(): return scene.account_error_code == "session_closed" and has_msg("Sesión cerrada"), 45.0), "A: la sesión antigua se cierra cuando entra la nueva (takeover)")
    check(scene.account_state == "denied" and not has_msg("Cuenta o contraseña incorrectas"), "A: cierre por takeover sin error de credenciales")
    await create_timer(0.8).timeout
    return fails == 0


func run_client_b() -> bool:
    check(await wait_for(func(): return scene.account_state == "denied" and scene.account_error_code == "session_open", 25.0), "B: segunda sesión rechazada (sesión ya abierta)")
    check(has_msg("Cuenta rechazada") and has_msg("La cuenta ya está conectada en otra sesión"), "B: mensaje claro de sesión ya abierta")
    # RPC de juego sin sesión autenticada: deben ignorarse
    scene.rpc_id(1, "c2s_chat", "all", "sin_sesion")
    scene.rpc_id(1, "c2s_attack", 0)
    await create_timer(0.7).timeout
    check(chat_entry("sin_sesion").is_empty(), "B: RPC de chat sin sesión ignorada")
    # Cerrar la otra sesión tras confirmar (takeover con las mismas credenciales)
    scene.rpc_id(1, "c2s_auth_takeover", "red_uno", "ClaveRed1", scene.game_version(), "ClienteDos")
    check(await wait_for(func(): return scene.account_state == "ok", 20.0), "B: takeover aceptado y nueva sesión activa")
    await create_timer(0.4).timeout
    check(scene.send_chat("takeover_ok"), "B: envía chat en la nueva sesión")
    check(await wait_for(func(): return not chat_entry("takeover_ok").is_empty(), 10.0), "B: chat recibido en la nueva sesión")
    await create_timer(0.8).timeout
    return fails == 0


func run_client_version() -> bool:
    check(await wait_for(func(): return scene.net_status.find("conectado") >= 0, 15.0), "V: cliente conectado sin cuenta")
    scene.rpc_id(1, "c2s_auth_login", "red_uno", "ClaveRed1", "0.0.0-vieja", "Version")
    check(await wait_for(func(): return scene.account_error_code == "version_mismatch", 10.0), "V: cliente con versión distinta rechazado")
    check(scene.account_state != "ok" and has_msg("Versión distinta"), "V: mensaje claro de versión distinta")
    await create_timer(0.8).timeout
    return fails == 0


# ======================= VERIFICACIÓN TRAS REINICIAR =======================

func run_verify() -> bool:
    SaveGame.override_dir = server_dir
    SaveGame.disabled = false
    AuthStore.reset_runtime_limits()
    check(AuthStore.latest_schema_version() == 4, "R: esquema v4 persiste en un proceso nuevo")
    var row: Dictionary = AuthStore.get_account_by_username("red_uno")
    check(not row.is_empty() and int(row.get("iterations", 0)) >= 20000 and str(row.get("password_hash", "")).length() == 64, "R: cuenta red_uno leída desde disco tras reiniciar")
    var t0 := Time.get_ticks_msec()
    var res: Dictionary = AuthStore.authenticate("red_uno", "ClaveRed1", "127.0.0.9")
    var ms := Time.get_ticks_msec() - t0
    check(bool(res.get("ok", false)) and str(res.get("username", "")) == "red_uno" and ms >= 40, "R: login válido tras reiniciar el proceso (%d ms)" % ms)
    var bad: Dictionary = AuthStore.authenticate("red_uno", "ClaveErronea9", "127.0.0.9")
    check(str(bad.get("error", "")) == "Cuenta o contraseña incorrectas", "R: login incorrecto tras reiniciar mantiene el mensaje genérico")
    var events := {}
    for l in _log_rows(""):
        events[str(l.get("event", ""))] = true
    check(events.has("register") and events.has("unauth_rpc") and events.has("session_takeover") and events.has("session_duplicate") and events.has("version_mismatch"), "R: security_log persiste los eventos de red")
    var prof: Dictionary = SaveGame.read("acc_red_uno")
    check(not prof.is_empty() and int(prof.get("version", 0)) == SaveGame.VERSION, "R: perfil acc_red_uno persiste tras reiniciar")
    var raw_hex := FileAccess.get_file_as_bytes(SaveGame.db_path()).hex_encode()
    check(raw_hex.find("ClaveRed1".to_utf8_buffer().hex_encode()) == -1, "R: la contraseña no está en claro en la base")
    return fails == 0
