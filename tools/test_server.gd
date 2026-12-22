extends SceneTree
# Prueba del servidor dedicado sin ventana (Fase 5): 2 procesos.
#   Servidor: TEST_ROLE=server Godot --headless --path game --script res://_test_server.gd -- --server
#   Cliente : TEST_ROLE=client Godot --headless --path game --script res://_test_server.gd -- --join 127.0.0.1 --user dedicado --pass clave1234 --name Dedicado
# La carpeta de guardado del servidor se aísla con AETHERION_TEST_SAVE_DIR.
# Comprueba: modo dedicado sin jugador local ni perfil local, cuentas activas, cliente
# conectado sin actor del servidor, teletransporte validado, chat retransmitido y guardado
# de la cuenta del cliente en SQLite al desconectarse.

const SaveGame = preload("res://save_game.gd")
const Combat = preload("res://combat.gd")
var fails := 0
var checks := 0
var scene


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


func chat_entry(sub: String, channel := "") -> Dictionary:
    for e in scene.chat_log:
        if channel != "" and str(e.get("channel", "all")) != channel:
            continue
        if str(e.get("text", "")).find(sub) >= 0:
            return e
    return {}


func _initialize() -> void:
    var role: String = OS.get_environment("TEST_ROLE")
    if role == "server":
        SaveGame.disabled = false
        SaveGame.override_dir = OS.get_environment("AETHERION_TEST_SAVE_DIR")
        if SaveGame.override_dir == "":
            SaveGame.override_dir = "user://_test_server_saves/srv_%d" % Time.get_ticks_msec()
    else:
        SaveGame.disabled = true
    scene = load("res://preview.tscn").instantiate()
    root.add_child(scene)
    for i in 8:
        await process_frame
    var ok := false
    if role == "server":
        ok = await run_server()
    else:
        ok = await run_client()
    print("SERVERTEST ", role, " ", "PASS" if ok else "FAIL", " checks=", checks, " fails=", fails)
    quit(0 if ok else 1)


# ======================= SERVIDOR DEDICADO =======================

func run_server() -> bool:
    check(scene.dedicated and scene.net_mode == "host", "S: modo servidor dedicado (net_mode host, dedicated)")
    check(not scene.saves_enabled() and scene.accounts_enabled(), "S: sin perfil local y con cuentas de cliente activas")
    check(scene.net_status.find("servidor dedicado") >= 0, "S: estado de red como servidor dedicado (%s)" % scene.net_status)
    check(await wait_for(func(): return not scene.net_states.is_empty() and not scene.peer_vitals.is_empty(), 30.0), "S: cliente conectado")
    var cp: int = int(scene.net_states.keys()[0]) if not scene.net_states.is_empty() else 0
    check(cp > 1 and not scene.net_states.has(1), "S: el servidor no tiene jugador local ni lo difunde (pid cliente %d)" % cp)
    check(await wait_for(func(): return str(scene.peer_vitals.get(cp, {}).get("account", "")) == "dedicado" and str(scene.peer_vitals.get(cp, {}).get("account_state", "")) == "ok", 12.0), "S: cuenta de cliente registrada (dedicado)")
    check(int(scene.remote_bags.get(cp, {}).get("espada_hierro", 0)) == 1 and int(scene.progress_remote.get(cp, {}).get("level", 0)) == 1, "S: perfil nuevo del cliente con objetos iniciales")
    check(await wait_for(func(): return scene.net_states.has(cp) and Vector2(scene.net_states[cp]["pos"].x, scene.net_states[cp]["pos"].z).distance_to(Vector2(0, 8)) < 0.7, 15.0), "S: acepta el teletransporte del cliente al punto 1 (%s)" % str(scene.net_states.get(cp, {}).get("pos", Vector3.ZERO)))
    check(await wait_for(func(): return not chat_entry("hola servidor dedicado").is_empty(), 15.0), "S: recibe el chat global del cliente")
    var ce: Dictionary = chat_entry("hola servidor dedicado")
    check(str(ce.get("name", "")) == "Dedicado" and int(ce.get("pid", -1)) == cp, "S: chat con autor validado por el servidor (%s, %d)" % [str(ce.get("name", "")), int(ce.get("pid", -1))])
    check(await wait_for(func(): return scene.net_states.is_empty() and scene.peer_vitals.is_empty(), 25.0), "S: cliente desconectado")
    await create_timer(0.6).timeout
    var saved: Dictionary = SaveGame.read("acc_dedicado")
    check(not saved.is_empty() and str(saved.get("name", "")) == "Dedicado" and int(saved.get("level", 0)) == 1 and int(saved.get("version", 0)) == SaveGame.VERSION, "S: cuenta del cliente guardada al desconectarse en SQLite (%s)" % str(saved.get("name", "")))
    var inv_names := {}
    for e in saved.get("inventory", []):
        inv_names[str(e["id"])] = int(inv_names.get(str(e["id"]), 0)) + int(e["qty"])
    check(int(inv_names.get("espada_hierro", 0)) == 1 and int(inv_names.get("ropa_viaje", 0)) == 1 and int(inv_names.get("botas_viaje", 0)) == 1, "S: perfil guardado con los objetos iniciales (%s)" % str(inv_names))
    return fails == 0


# ======================= CLIENTE =======================

func run_client() -> bool:
    var combat = scene.combat
    var me: int = scene.local_actor_id()
    check(scene.net_mode == "join" and me > 1, "C: cliente conectado al servidor dedicado (pid %d)" % me)
    check(await wait_for(func(): return scene.account_state == "ok", 15.0), "C: sesión de cuenta aceptada por el servidor (%s)" % scene.account_state)
    check(scene.account_name == "dedicado" and has_msg("Cuenta creada"), "C: cuenta nueva creada en el servidor (%s)" % combat.message)
    await create_timer(1.5).timeout
    check(scene.remote_actors.is_empty(), "C: el servidor dedicado no aparece como jugador en el mundo (%s)" % str(scene.remote_actors.keys()))
    check(scene.group_players().is_empty(), "C: el servidor no aparece en la lista de jugadores (%s)" % str(scene.group_players()))
    check(await wait_for(func(): return scene.hud.env_lines.size() > 2 and str(scene.hud.env_lines[2]) == "Cuenta: dedicado" and str(scene.hud.env_lines[1]).find("conectado") >= 0, 4.0), "C: HUD de red muestra la conexión y la cuenta (%s)" % str(scene.hud.env_lines))
    scene.rpc_id(1, "c2s_warp", 1)
    check(await wait_for(func(): return Vector2(scene.point.x, scene.point.z).distance_to(Vector2(0, 8)) < 0.7, 8.0), "C: teletransporte validado por el servidor dedicado (%s)" % str(scene.point))
    check(scene.send_chat("hola servidor dedicado"), "C: envía chat global al servidor")
    check(await wait_for(func(): return not chat_entry("hola servidor dedicado").is_empty(), 8.0), "C: el servidor dedicado retransmite el chat")
    var ce: Dictionary = chat_entry("hola servidor dedicado")
    check(str(ce.get("name", "")) == "Dedicado" and int(ce.get("pid", 0)) == me, "C: chat propio con nombre y pid (%s, %d)" % [str(ce.get("name", "")), int(ce.get("pid", 0))])
    await create_timer(1.0).timeout
    return fails == 0
