extends SceneTree
# Pruebas del barbero (Tilda):
#   local : NPC, diálogo, compra de colores de fantasía con Aureus, desbloqueo y aplicación
#           al aspecto, paletas de la ventana de personaje y persistencia en profile_unlocks.
#   host  : anfitrión con cuenta y personaje; espera al cliente, lo teletransporta junto a
#           Tilda y comprueba desbloqueos, monedero, security_log y validaciones del anfitrión.
#   client: login real por UI, elección de personaje, compra de 12 y 14, rechazo por saldo de
#           15, teñido gratuito de 12 y comprobaciones de aspecto.
# Uso (copiar a game/_test_barbero.gd):
#   TEST_ROLE=local Godot --headless --path game --script res://_test_barbero.gd -- --name Prueba
#   TEST_ROLE=host AETHERION_TEST_SAVE_DIR=<dir> AETHERION_NET_PORT=7817 Godot --headless --path game --script res://_test_barbero.gd -- --host --name BarberHost
#   TEST_ROLE=client BARBER_NET_PORT=7817 Godot --headless --path game --script res://_test_barbero.gd -- --menu

const AuthStore = preload("res://auth_store.gd")
const GameDB = preload("res://game_db.gd")
const SaveGame = preload("res://save_game.gd")
const CharacterLooks = preload("res://character_looks.gd")
const Texts = preload("res://texts.gd")
const ClientOptions = preload("res://client_options.gd")

var fails := 0
var checks := 0
var scene
var mode := "local"
var test_dir := ""
var server_dir := ""
var account := "barbero_1"
var password := "ClaveBarber1"


func check(cond: bool, nm: String) -> void:
    checks += 1
    if cond:
        print("PASS ", nm)
    else:
        fails += 1
        print("FAIL ", nm)


func has_msg(sub: String) -> bool:
    if scene.combat.message.find(sub) >= 0:
        return true
    for n in scene.notice_queue:
        if str(n[0]).find(sub) >= 0:
            return true
    return false


func clear_msg() -> void:
    scene.combat.message = ""
    scene.combat.message_time = 0.0
    scene.notice_queue.clear()


func wait_for(cond: Callable, seconds: float) -> bool:
    var t := 0.0
    while t < seconds:
        if cond.call():
            return true
        await create_timer(0.05).timeout
        t += 0.05
    return cond.call()


func wait_screen(name: String, sec: float = 5.0) -> bool:
    var ui = scene.login_ui
    return await wait_for(func(): return ui != null and ui.current_screen() == name and str(ui.trans_mode) == "", sec)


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


func _initialize() -> void:
    mode = OS.get_environment("TEST_ROLE")
    if mode == "":
        mode = "local"
    server_dir = OS.get_environment("AETHERION_TEST_SAVE_DIR")
    var ok := false
    if mode == "local":
        ok = await run_local()
    elif mode == "host":
        ok = await run_host()
    elif mode == "client":
        ok = await run_client()
    else:
        check(false, "rol desconocido: %s" % mode)
    print("BARBERTEST ", mode, " ", "PASS" if ok else "FAIL", " checks=", checks, " fails=", fails)
    quit(0 if ok else 1)


# ======================= LOCAL =======================

func run_local() -> bool:
    test_dir = "user://_test_saves/barbero_%d" % Time.get_ticks_msec()
    SaveGame.override_dir = test_dir
    SaveGame.disabled = false
    AuthStore.reset_runtime_limits()
    scene = load("res://preview.tscn").instantiate()
    root.add_child(scene)
    for i in 10:
        await process_frame
    check(scene.net_mode == "" and scene.saves_enabled(), "un jugador con guardado activo")
    check(scene.save_profile_name == "prueba", "perfil de prueba (%s)" % scene.save_profile_name)
    var ini: Dictionary = AuthStore.initialize()
    check(GameDB.DB_VERSION == 4 and bool(ini.get("ok", false)) and AuthStore.latest_schema_version() == 4, "esquema SQLite v4 con profile_unlocks")
    var tables: Dictionary = GameDB.load_tables(SaveGame.db_path())["tables"]
    check(tables.has("profile_unlocks"), "tabla profile_unlocks creada")
    check(scene.town.has_interactive_npc("barbero") and scene.town.interactive_npc_ids().has("barbero"), "NPC barbero interactivo en Aldea Alba")
    var binfo: Dictionary = scene.town.interactive_npc("barbero")
    var bp: Vector3 = binfo.get("pos", Vector3.ZERO)
    check(absf(bp.x - (-3.4)) < 0.05 and absf(bp.z - 6.4) < 0.05 and absf(bp.y) < 0.05, "barbero en (-3.4, 6.4) sobre el suelo (%s)" % str(bp))
    check(str(scene.npc_def_for("barbero").get("name", "")) == "Tilda" and scene._npc_display_name("barbero") == "Tilda", "nombre Tilda para el barbero")
    check(scene.barber_cost() == 50, "cuesta 50 Aureus")
    scene.point = Vector3(-2.2, 0.0, 6.4)
    clear_msg()
    scene.interact_npc("barbero")
    check(scene.talk_npc_id == "barbero" and scene.npc_win.visible, "interact_npc abre el diálogo del barbero")
    check(scene.npc_win.npc_name == "Tilda" and scene.npc_win.npc_title == "Barbera de Aldea Alba", "diálogo muestra nombre y título")
    var opt_ids: Array = []
    for o in scene.npc_win.options:
        opt_ids.append(str(o.get("id", "")))
    check(opt_ids == ["barber_buy:12", "barber_buy:13", "barber_buy:14", "barber_buy:15", "bye"], "opciones: 4 colores de fantasía y Adiós (%s)" % str(opt_ids))
    check(scene.npc_win.body.find("50 Aureus") >= 0, "saludo indica el precio")
    scene.combat.set_wallet(30, 30, 0)
    clear_msg()
    var hc0 := int(scene.look.get("hair_color_id", 2))
    scene.dialogue_choose("barber_buy:12")
    check(not scene.hair_color_unlocked(12) and int(scene.look.get("hair_color_id", 2)) == hc0 and scene.combat.aureus == 30, "sin Aureus no desbloquea ni cobra")
    check(has_msg("No tienes Aureus suficientes"), "aviso de Aureus insuficientes")
    check(scene.npc_win.visible and scene.talk_npc_id == "barbero", "el diálogo sigue abierto tras el aviso")
    scene.combat.set_wallet(120, 120, 0)
    clear_msg()
    scene.dialogue_choose("barber_buy:12")
    check(scene.hair_color_unlocked(12) and int(scene.look.get("hair_color_id", -1)) == 12, "compra 12: desbloquea y aplica Azul")
    check(scene.combat.aureus == 70 and scene.combat.aureus_spent == 50, "cobra 50 Aureus (quedan 70)")
    check(scene.npc_win.body.find("Azul") >= 0, "diálogo confirma el color aplicado")
    opt_ids.clear()
    for o in scene.npc_win.options:
        opt_ids.append(str(o.get("id", "")))
    check(opt_ids[0] == "barber_wear:12" and opt_ids[1] == "barber_buy:13", "opción 12 pasa a Teñir (desbloqueado) (%s)" % str(opt_ids))
    clear_msg()
    scene.dialogue_choose("barber_wear:13")
    check(not scene.hair_color_unlocked(13) and int(scene.look.get("hair_color_id", -1)) == 12, "barber_wear de color bloqueado no cambia el color")
    scene.dialogue_choose("barber_wear:12")
    check(int(scene.look.get("hair_color_id", -1)) == 12 and scene.combat.aureus == 70 and scene.npc_win.body.find("Azul") >= 0, "barber_wear de color desbloqueado es gratis")
    scene.dialogue_choose("barber_buy:13")
    check(scene.hair_color_unlocked(13) and int(scene.look.get("hair_color_id", -1)) == 13 and scene.combat.aureus == 20, "compra 13: Verde y quedan 20 Aureus")
    check(scene.pick_look_value("hair_color", 12) and int(scene.look.get("hair_color_id", -1)) == 12, "pick_look_value acepta color desbloqueado")
    check(not scene.pick_look_value("hair_color", 14) and int(scene.look.get("hair_color_id", -1)) == 12, "pick_look_value rechaza color bloqueado (14)")
    check(scene.pick_look_value("beard_match", 0) and scene.pick_look_value("beard_color", 12) and int(scene.look.get("beard_color_id", -1)) == 12, "color desbloqueado también vale para la barba")
    scene.look["hair_color_id"] = 12
    scene.cycle_look_dir("hair_color", [], 1)
    check(int(scene.look.get("hair_color_id", -1)) == 13, "cycle_look_dir tras 12 va a 13 desbloqueado (%d)" % int(scene.look.get("hair_color_id", -1)))
    scene.cycle_look_dir("hair_color", [], 1)
    check(int(scene.look.get("hair_color_id", -1)) == 0, "cycle_look_dir tras 13 vuelve a 0 (sin colores bloqueados)")
    scene.pick_look_value("hair_color", 11)
    scene.win.tab = "aspecto"
    scene.win.on_press(scene.win.aspect_swatch_rect("hair_color", 12).get_center())
    check(int(scene.look.get("hair_color_id", -1)) == 12, "paleta de pelo permite pulsar el color desbloqueado 12")
    scene.win.aspect_notice = ""
    scene.win.on_press(scene.win.aspect_swatch_rect("hair_color", 14).get_center())
    check(int(scene.look.get("hair_color_id", -1)) == 12 and scene.win.aspect_notice == Texts.t("clooks.locked") + ".", "color 14 sigue con candado y aviso")
    check(not scene.win.aspect_is_locked("hair_color", 12) and scene.win.aspect_is_locked("hair_color", 14) and not scene.win.aspect_is_locked("skin", 11), "candados por desbloqueo real")
    check(scene.save_now(), "save_now guarda el perfil con desbloqueos")
    var sdata: Dictionary = SaveGame.read("prueba")
    var saved_ids: Array = []
    for u in sdata.get("unlocks", []):
        if u is Dictionary and str(u.get("item_type", "")) == "hair_color":
            saved_ids.append(int(u.get("item_id", -1)))
    saved_ids.sort()
    check(saved_ids == [12, 13], "perfil guarda desbloqueos 12 y 13 (%s)" % str(saved_ids))
    var tabs: Dictionary = GameDB.load_tables(SaveGame.db_path())["tables"]
    var rows: Array = []
    for r in tabs.get("profile_unlocks", []):
        if r is Dictionary and str(r.get("profile", "")) == "prueba":
            rows.append(int(r.get("item_id", -1)))
    rows.sort()
    check(rows == [12, 13], "filas en profile_unlocks del perfil (%s)" % str(rows))
    scene.local_unlocks.clear()
    scene.look["hair_color_id"] = 2
    scene.combat.aureus = 999
    check(scene.load_profile(), "load_profile recarga el perfil")
    check(scene.hair_color_unlocked(12) and scene.hair_color_unlocked(13) and not scene.hair_color_unlocked(14), "desbloqueos restaurados tras cargar (12, 13 sí; 14 no)")
    check(int(scene.look.get("hair_color_id", -1)) == 12, "aspecto con color desbloqueado restaurado")
    check(scene.combat.aureus == 20, "monedero restaurado (20)")
    scene.queue_free()
    await process_frame
    SaveGame.override_dir = ""
    remove_dir_recursive(test_dir)
    return fails == 0


# ======================= RED: ANFITRIÓN =======================

func _peer_for(account_name: String) -> int:
    for p in scene.peer_vitals.keys():
        var v: Dictionary = scene.peer_vitals[p]
        if bool(v.get("auth", false)) and str(v.get("account_state", "")) == "ok" and str(v.get("account", "")) == account_name:
            return int(p)
    return 0


func _chat_entry(sub: String) -> Dictionary:
    for e in scene.chat_log:
        if str(e.get("text", "")).find(sub) >= 0:
            return e
    return {}


func run_host() -> bool:
    remove_dir_recursive(server_dir)
    SaveGame.override_dir = server_dir
    SaveGame.disabled = false
    AuthStore.reset_runtime_limits()
    var ini: Dictionary = AuthStore.initialize()
    check(bool(ini.get("ok", false)) and AuthStore.latest_schema_version() == 4, "H: base v4 inicializada")
    var reg: Dictionary = AuthStore.register(account, password, "127.0.0.1")
    var aid := int(reg.get("account_id", 0))
    check(bool(reg.get("ok", false)) and aid > 0, "H: cuenta de prueba registrada")
    var c1: Dictionary = AuthStore.character_create(aid, "Aria", {"outfit": "aventurero"}, "127.0.0.1")
    var cid := int(c1.get("id", 0))
    check(bool(c1.get("ok", false)) and cid > 0, "H: personaje Aria creado")
    var prof := {"version": SaveGame.VERSION, "name": "Aria", "saved_at": "", "level": 1, "xp": 0, "kills": 0, "aureus": 120, "aureus_earned": 120, "aureus_spent": 0, "inventory": [], "equipped": {}, "look": {}, "quests": {}, "unlocks": []}
    check(SaveGame.write("char_%d" % cid, prof), "H: perfil del personaje con 120 Aureus")
    scene = load("res://preview.tscn").instantiate()
    root.add_child(scene)
    for i in 10:
        await process_frame
    check(scene.net_mode == "host" and scene.accounts_enabled(), "H: anfitrión con cuentas activas")
    var got_sel := await wait_for(func(): return _peer_for(account) != 0 and int(scene.peer_vitals.get(_peer_for(account), {}).get("character_id", 0)) == cid, 60.0)
    check(got_sel, "H: cliente autenticado con el personaje Aria")
    var pid := _peer_for(account)
    check(await wait_for(func(): return not _chat_entry("barber_ready").is_empty(), 40.0), "H: cliente en partida (chat de sincronización)")
    scene.host_teleport_peer(pid, Vector3(-2.2, 0.0, 6.4))
    await create_timer(0.8).timeout
    var st: Dictionary = scene.net_states.get(pid, {})
    var hp: Vector3 = st.get("pos", Vector3(99, 99, 99))
    check(Vector2(hp.x - (-3.4), hp.z - 6.4).length() < 2.0, "H: cliente teletransportado junto a Tilda (%s)" % str(hp))
    var bought := await wait_for(func(): return AuthStore.character_has_unlock(cid, "hair_color", 12) and AuthStore.character_has_unlock(cid, "hair_color", 14) and int(scene.peer_vitals.get(pid, {}).get("wallet", {}).get("balance", -1)) == 20, 30.0)
    check(bought, "H: compras 12 y 14 descontadas: quedan 20 Aureus")
    await create_timer(0.5).timeout
    var w: Dictionary = scene.peer_vitals.get(pid, {}).get("wallet", {})
    check(int(w.get("balance", -1)) == 20 and int(w.get("spent", -1)) == 100 and int(w.get("earned", -1)) == 120, "H: monedero del cliente 20 / gastado 100 / ganado 120 (%s)" % str(w))
    check(not AuthStore.character_has_unlock(cid, "hair_color", 13) and not AuthStore.character_has_unlock(cid, "hair_color", 15), "H: 13 y 15 siguen bloqueados")
    # Validaciones directas del anfitrión
    var saved_pos: Vector3 = scene.net_states[pid]["pos"]
    scene.net_states[pid]["pos"] = Vector3(30.0, 0.0, 30.0)
    var r_far: Dictionary = scene._host_barber_unlock(pid, 13)
    check(not bool(r_far.get("ok", true)) and str(r_far.get("code", "")) == "too_far", "H: rechaza compra lejos de la barbera (%s)" % str(r_far))
    scene.net_states[pid]["pos"] = saved_pos
    var r_bad: Dictionary = scene._host_barber_unlock(pid, 4)
    check(not bool(r_bad.get("ok", true)) and str(r_bad.get("code", "")) == "invalid_item", "H: rechaza un color no válido (%s)" % str(r_bad))
    var r_poor: Dictionary = scene._host_barber_unlock(pid, 13)
    check(not bool(r_poor.get("ok", true)) and str(r_poor.get("code", "")) == "no_aureus", "H: rechaza compra sin saldo (%s)" % str(r_poor))
    var r_again: Dictionary = scene._host_barber_unlock(pid, 12)
    check(bool(r_again.get("ok", false)) and str(r_again.get("code", "")) == "already" and int(scene.peer_vitals[pid]["wallet"]["balance"]) == 20, "H: color ya desbloqueado no vuelve a cobrar (%s)" % str(r_again))
    var r_none: Dictionary = scene._host_barber_unlock(9999, 13)
    check(not bool(r_none.get("ok", true)) and str(r_none.get("code", "")) == "not_ready", "H: peer desconocido rechazado (%s)" % str(r_none))
    # Persistencia y registro
    var ul_ids: Array = []
    for u in AuthStore.character_unlocks(cid):
        if u is Dictionary and str(u.get("item_type", "")) == "hair_color" and str(u.get("source", "")) == "barber":
            ul_ids.append(int(u.get("item_id", -1)))
    ul_ids.sort()
    check(ul_ids == [12, 14], "H: character_unlocks guarda 12 y 14 con origen barber (%s)" % str(ul_ids))
    var log_n := 0
    for row in GameDB.load_tables(SaveGame.db_path())["tables"].get("security_log", []):
        if row is Dictionary and str(row.get("event", "")) == "barber_unlock":
            log_n += 1
    check(log_n == 2, "H: security_log anota 2 desbloqueos de barbero (%d)" % log_n)
    check(await wait_for(func(): return scene.peer_vitals.is_empty(), 30.0), "H: cliente desconectado")
    scene.queue_free()
    await process_frame
    SaveGame.override_dir = ""
    remove_dir_recursive(server_dir)
    return fails == 0


# ======================= RED: CLIENTE =======================

func run_client() -> bool:
    test_dir = "user://_test_saves/barbero_cli_%d" % Time.get_ticks_msec()
    ClientOptions.override_path = test_dir + "/options.json"
    ClientOptions.load_options()
    SaveGame.override_dir = test_dir + "/saves"
    SaveGame.disabled = false
    var port := OS.get_environment("BARBER_NET_PORT")
    if port == "":
        port = "7817"
    scene = load("res://preview.tscn").instantiate()
    root.add_child(scene)
    for i in 10:
        await process_frame
    var ui = scene.login_ui
    check(ui != null and scene.menu_mode and ui.current_screen() == "boot", "C: arranque con menú")
    ui.skip_boot()
    ui.click_action("menu_play")
    check(await wait_screen("server", 2.0), "C: menú -> servidor")
    ui.set_field("server_host", "127.0.0.1")
    ui.set_field("server_port", port)
    ui.click_action("server_continue")
    check(await wait_screen("login", 2.0), "C: servidor -> login")
    ui.set_field("login_user", account)
    ui.set_field("login_pass", password)
    ui.click_action("login_submit")
    check(await wait_for(func(): return ui.current_screen() == "characters" and str(ui.trans_mode) == "" and not ui.is_busy(), 20.0), "C: login real abre la lista de personajes")
    check(ui.characters.size() == 1 and str(ui.characters[0].get("name", "")) == "Aria", "C: personaje Aria en la lista")
    ui.click_action("char_play_0")
    if await wait_screen("intro", 8.0):
        check(ui.intro_mode == "character", "C: introducción del personaje nuevo")
        ui.click_action("intro_skip")
    check(await wait_for(func(): return not ui.visible, 15.0), "C: entra en la partida")
    check(not scene.menu_mode and scene.net_mode == "join" and scene.character_id > 0 and scene.account_name == account, "C: cliente en partida con personaje (%s, id %d)" % [scene.account_name, scene.character_id])
    await process_frame
    await process_frame
    if scene.tutorial_tour >= 0:
        scene.tutorial_tour_skip()
    await process_frame
    if scene.tutorial_active():
        scene.skip_tutorial()
    await create_timer(0.4).timeout
    check(scene.player_can_act(), "C: puede actuar tras cerrar tour y tutorial")
    clear_msg()
    scene.send_chat("barber_ready")
    var moved := await wait_for(func(): return Vector2(scene.point.x - (-3.4), scene.point.z - 6.4).length() < 2.0, 20.0)
    check(moved, "C: teletransportado junto a Tilda (%s)" % str(scene.point))
    scene.interact_npc("barbero")
    check(scene.talk_npc_id == "barbero" and scene.npc_win.visible, "C: diálogo del barbero abierto en red")
    var opt_ids: Array = []
    for o in scene.npc_win.options:
        opt_ids.append(str(o.get("id", "")))
    check(opt_ids == ["barber_buy:12", "barber_buy:13", "barber_buy:14", "barber_buy:15", "bye"], "C: opciones iniciales del barbero en red")
    clear_msg()
    scene.dialogue_choose("barber_buy:12")
    check(scene.barber_pending, "C: compra 12 enviada al anfitrión (pendiente)")
    check(await wait_for(func(): return scene.hair_color_unlocked(12) and int(scene.look.get("hair_color_id", -1)) == 12, 10.0), "C: anfitrión desbloquea y aplica Azul (12)")
    check(await wait_for(func(): return scene.combat.aureus == 70, 5.0), "C: monedero sincronizado con 70 Aureus")
    check(scene.npc_win.visible and scene.npc_win.body.find("Azul") >= 0, "C: diálogo confirma Azul tras la compra")
    clear_msg()
    scene.dialogue_choose("barber_buy:14")
    check(await wait_for(func(): return scene.hair_color_unlocked(14) and int(scene.look.get("hair_color_id", -1)) == 14, 10.0), "C: compra Rosa (14) desbloqueada y aplicada")
    check(await wait_for(func(): return scene.combat.aureus == 20, 5.0), "C: monedero sincronizado con 20 Aureus")
    clear_msg()
    scene.dialogue_choose("barber_buy:15")
    var denied := await wait_for(func(): return (not scene.barber_pending) and has_msg("No tienes Aureus suficientes"), 10.0)
    check(denied, "C: compra sin saldo rechazada con aviso")
    check(not scene.hair_color_unlocked(15) and int(scene.look.get("hair_color_id", -1)) == 14 and scene.combat.aureus == 20, "C: rechazo no desbloquea, no cambia el color ni cobra")
    clear_msg()
    scene.dialogue_choose("barber_wear:12")
    check(int(scene.look.get("hair_color_id", -1)) == 12 and scene.combat.aureus == 20 and scene.npc_win.body.find("Azul") >= 0, "C: teñir de 12 desbloqueado es gratis en red")
    check(scene.character_hair_unlocks.has(12) and scene.character_hair_unlocks.has(14) and not scene.character_hair_unlocks.has(15), "C: caché local de desbloqueos del personaje (12, 14)")
    await create_timer(2.0).timeout
    scene._close_client_peer()
    await create_timer(0.4).timeout
    scene.queue_free()
    await process_frame
    SaveGame.override_dir = ""
    remove_dir_recursive(test_dir)
    return fails == 0
