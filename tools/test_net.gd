extends SceneTree
# Prueba multijugador de 2 procesos (anfitrion + cliente):
# propiedad del botin, rechazo de peticiones protegidas, recogida validada por el servidor,
# sin duplicados, Aureus por ledger, rollback con mochila llena, TOMAR TODO, muerte y
# reaparicion validadas por el servidor, muerte del anfitrion visible, sincronizacion final
# y Fase 3 (misiones, recompensa y tienda de NPC validadas por el anfitrion).
# Ejecutar (copiar antes a game/_test_net.gd; el cliente necesita cuenta porque la fase O la prueba;
# si el 7777 esta ocupado usar AETHERION_NET_PORT, p. ej. 7788):
#   TEST_ROLE=host   Godot --headless --path game --script res://_test_net.gd -- --host --name Host
#   TEST_ROLE=client Godot --headless --path game --script res://_test_net.gd -- --join 127.0.0.1 --name Cliente --user cliente_red --pass secreto_123

const Combat = preload("res://combat.gd")
const SaveGame = preload("res://save_game.gd")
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

func bag_by_uid(uid: String) -> String:
    for bid in scene.life.loot_order:
        if str(scene.life.loot_bags[bid].get("uid", "")) == uid:
            return str(bid)
    return ""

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

func chat_entry(sub: String, channel := "") -> Dictionary:
    for e in scene.chat_log:
        if channel != "" and str(e.get("channel", "all")) != channel:
            continue
        if str(e.get("text", "")).find(sub) >= 0:
            return e
    return {}

func has_chat(sub: String, channel := "") -> bool:
    return not chat_entry(sub, channel).is_empty()

# Caminata legal del cliente en las pruebas: ruta BFS sobre una rejilla de 1 m construida con
# el propio mapa (suelo pisable y bloqueos del pueblo) y avance en pasos pequeños a velocidad
# permitida (como mucho la de la montura más rápida) para que el anfitrión la acepte.
var grid_cache := {}

func _free_point(x: float, z: float) -> bool:
    if is_inf(scene.ground(x, z, 0.0)):
        return false
    if scene.town != null and scene.town.blocked(x, z):
        return false
    return true

func walkable_cell(ix: int, iz: int) -> bool:
    var key := (iz + 200) * 1000 + (ix + 200)
    if grid_cache.has(key):
        return bool(grid_cache[key])
    var x := float(ix)
    var z := float(iz)
    var ok := _free_point(x, z) and _free_point(x + 0.45, z) and _free_point(x - 0.45, z) and _free_point(x, z + 0.45) and _free_point(x, z - 0.45)
    grid_cache[key] = ok
    return ok

func nearest_walkable(ix: int, iz: int) -> Vector2i:
    if walkable_cell(ix, iz):
        return Vector2i(ix, iz)
    for r in range(1, 4):
        for dz in range(-r, r + 1):
            for dx in range(-r, r + 1):
                if walkable_cell(ix + dx, iz + dz):
                    return Vector2i(ix + dx, iz + dz)
    return Vector2i(ix, iz)

func find_path(from: Vector2, to: Vector2) -> Array:
    var start_k: Vector2i = nearest_walkable(int(round(from.x)), int(round(from.y)))
    var goal_k: Vector2i = nearest_walkable(int(round(to.x)), int(round(to.y)))
    if start_k == goal_k:
        return [to]
    var queue: Array = [start_k]
    var parent := {start_k: start_k}
    var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
    var head := 0
    var reached := false
    while head < queue.size():
        var cur: Vector2i = queue[head]
        head += 1
        if cur == goal_k:
            reached = true
            break
        for d in dirs:
            var nk := Vector2i(cur.x + d.x, cur.y + d.y)
            if parent.has(nk) or not walkable_cell(nk.x, nk.y):
                continue
            if d.x != 0 and d.y != 0:
                if not walkable_cell(cur.x + d.x, cur.y) or not walkable_cell(cur.x, cur.y + d.y):
                    continue
            parent[nk] = cur
            queue.append(nk)
    if not reached:
        return []
    var rev: Array = []
    var c := goal_k
    while c != start_k:
        rev.push_front(Vector2(float(c.x), float(c.y)))
        c = parent[c]
    rev.append(to)
    return rev

func travel_to(target: Vector3, max_speed: float = 11.0, limit: float = 12.0, stop_dist: float = 0.45) -> bool:
    var goal := Vector2(target.x, target.z)
    if Vector2(scene.point.x, scene.point.z).distance_to(goal) <= stop_dist:
        return true
    var path: Array = find_path(Vector2(scene.point.x, scene.point.z), goal)
    if path.is_empty():
        print("TRAVEL sin ruta hacia ", goal, " desde ", scene.point)
        return false
    var t := 0.0
    var wi := 0
    while wi < path.size() and t < limit:
        var is_last: bool = wi == path.size() - 1
        var wp: Vector2 = path[wi]
        var cur := Vector2(scene.point.x, scene.point.z)
        if cur.distance_to(wp) <= (stop_dist if is_last else 0.4):
            wi += 1
            continue
        var d := wp - cur
        var dir := d.normalized()
        var step := minf(d.length(), max_speed * 0.05)
        var before: Vector3 = scene.point
        var left := step
        while left > 0.0001:
            var s := minf(left, 0.2)
            scene.walk(dir * s)
            left -= s
        if scene.point.distance_to(before) < 0.0005:
            print("TRAVEL bloqueado en ", scene.point, " hacia ", wp)
            break
        await create_timer(0.05).timeout
        t += 0.05
    await create_timer(0.3).timeout
    var ok := Vector2(scene.point.x, scene.point.z).distance_to(goal) <= stop_dist + 0.7
    if not ok:
        print("TRAVEL sin llegar a ", goal, " desde ", scene.point)
    return ok

func travel_path(points: Array, max_speed: float = 11.0) -> bool:
    var ok := true
    for p in points:
        ok = await travel_to(p, max_speed) and ok
    return ok

# Teletransporte de apoyo del anfitrion de pruebas: acerca al cliente a un punto pisable
# (usa host_teleport_peer, la misma via autoritativa que R/N y la reaparicion).
func host_tp_near(cp: int, target: Vector3) -> bool:
    for off in [Vector2(1.1, 0.6), Vector2(-1.1, 0.6), Vector2(1.1, -0.6), Vector2(-1.1, -0.6), Vector2(1.4, 0.0), Vector2(-1.4, 0.0), Vector2(0.0, 1.4), Vector2(0.0, -1.4), Vector2(0.6, 0.2)]:
        var x: float = target.x + off.x
        var z: float = target.z + off.y
        var y: float = scene.ground(x, z, target.y)
        if not is_inf(y) and not scene.town.blocked(x, z):
            scene.host_teleport_peer(cp, Vector3(x, y, z))
            return true
    scene.host_teleport_peer(cp, target)
    return false

func wait_rejects_quiet(cp: int, min_rej: int, quiet: float, limit: float) -> int:
    var t := 0.0
    var last := -1
    var stable := 0.0
    while t < limit:
        var cur: int = int(scene.move_rejects.get(cp, 0))
        if cur >= min_rej and cur == last:
            stable += 0.05
            if stable >= quiet:
                return cur
        else:
            stable = 0.0
        last = cur
        await create_timer(0.05).timeout
        t += 0.05
    return int(scene.move_rejects.get(cp, 0))

func hwal(cp: int) -> Dictionary:
    return scene.peer_vitals.get(cp, {}).get("wallet", {})

func _initialize() -> void:
    var role: String = OS.get_environment("TEST_ROLE")
    # El anfitrión usa una carpeta de guardado temporal propia para las cuentas de cliente
    # (SQLite); el cliente no lee ni escribe guardado local.
    if role == "host":
        SaveGame.disabled = false
        SaveGame.override_dir = OS.get_environment("TEST_SAVE_DIR")
        if SaveGame.override_dir == "":
            SaveGame.override_dir = "user://_test_net_saves/acc_%d" % Time.get_ticks_msec()
    else:
        SaveGame.disabled = true
    scene = load("res://preview.tscn").instantiate()
    root.add_child(scene)
    for i in 8:
        await process_frame
    var ok := false
    if role == "host":
        ok = await run_host()
    else:
        ok = await run_client()
    print("NETTEST ", role, " ", "PASS" if ok else "FAIL", " checks=", checks, " fails=", fails)
    quit(0 if ok else 1)

# ======================= ANFITRION =======================

func run_host() -> bool:
    var life = scene.life
    var combat = scene.combat
    if not await wait_for(func(): return scene.remote_actors.size() >= 1, 25.0):
        check(false, "H: cliente conectado")
        return false
    var cp: int = int(scene.remote_actors.keys()[0])
    print("HOST: cliente pid=", cp, " modo=", scene.net_mode)
    check(scene.accounts_enabled(), "H: cuentas de cliente activas en el anfitrion (SQLite)")
    check(await wait_for(func(): return str(scene.peer_vitals.get(cp, {}).get("account", "")) == "cliente_red" and str(scene.peer_vitals.get(cp, {}).get("account_state", "")) == "ok" and SaveGame.exists("acc_cliente_red"), 12.0), "H: cuenta del cliente registrada en el anfitrion (cliente_red)")
    check(str(scene.peer_vitals[cp].get("account_profile", "")) == "acc_cliente_red" and int(scene.remote_bags.get(cp, {}).get("espada_hierro", 0)) >= 1 and int(scene.progress_remote.get(cp, {}).get("level", 0)) == 1, "H: perfil de cuenta nuevo con mochila inicial y nivel 1 autoritativos")
    check(await wait_for(func(): return scene.peer_vitals.has(cp) and bool(scene.peer_vitals[cp]["stats_ready"]), 10.0), "H: estadisticas del cliente recibidas")
    check(await wait_for(func(): return scene.net_states.has(cp) and not scene.net_states[cp].is_empty(), 5.0), "H: posicion del cliente recibida")
    print("HOST: stats cliente hp_max=", scene.peer_vitals[cp]["hp_max"], " atk=", scene.peer_vitals[cp]["atk"])

    # --- FASE M: validacion de movimiento en el servidor (Fase 5) ---
    check(await wait_for(func(): return int(scene.move_rejects.get(cp, 0)) >= 1, 8.0), "H: rechaza un salto de posicion del cliente (intento de teleport)")
    check(scene.net_states.has(cp) and Vector2(scene.net_states[cp]["pos"].x, scene.net_states[cp]["pos"].z).distance_to(Vector2(0, 22)) < 1.0, "H: posicion del cliente sigue en Puerta Sur tras el salto rechazado (%s)" % str(scene.net_states.get(cp, {}).get("pos", Vector3.ZERO)))
    var rej2: int = await wait_rejects_quiet(cp, 2, 0.5, 10.0)
    check(rej2 >= 2, "H: rechaza una posicion fuera del mundo (0, 500) (%d rechazos)" % rej2)
    check(await wait_for(func(): return scene.net_states.has(cp) and Vector2(scene.net_states[cp]["pos"].x, scene.net_states[cp]["pos"].z).distance_to(Vector2(0, 8)) < 0.6, 8.0), "H: acepta el teletransporte pedido al punto 1 (Plaza Mayor)")
    await create_timer(0.5).timeout
    check(scene.net_states.has(cp) and Vector2(scene.net_states[cp]["pos"].x, scene.net_states[cp]["pos"].z).distance_to(Vector2(0, 8)) < 1.5, "H: ignora un indice de teletransporte invalido (99) (%s)" % str(scene.net_states.get(cp, {}).get("pos", Vector3.ZERO)))
    check(int(scene.move_rejects.get(cp, 0)) == rej2, "H: el teletransporte valido no cuenta como rechazo (%d)" % int(scene.move_rejects.get(cp, 0)))
    check(await wait_for(func(): return scene.net_states.has(cp) and Vector2(scene.net_states[cp]["pos"].x, scene.net_states[cp]["pos"].z).distance_to(Vector2(0, 22)) < 0.6, 8.0), "H: acepta el regreso a Puerta Sur (punto 0)")
    check(await wait_for(func(): return scene.net_states.has(cp) and Vector2(scene.net_states[cp]["pos"].x, scene.net_states[cp]["pos"].z).distance_to(Vector2(0, 22)) > 1.5, 8.0), "H: acepta el movimiento caminando del cliente (%s)" % str(scene.net_states.get(cp, {}).get("pos", Vector3.ZERO)))
    check(int(scene.move_rejects.get(cp, 0)) == rej2, "H: el movimiento legal no genera rechazos (%d rechazos)" % int(scene.move_rejects.get(cp, 0)))

    # --- FASE A: goblin_1 lo mata el anfitrion -> botin protegido para el cliente ---
    var c1 = life.creature_by_id["goblin_1"]
    var r1: Dictionary = life.hit_creature(c1["node"].position, 3.0, 9999.0, 1)
    scene._after_hit(1, r1)
    check(bool(r1.get("killed", false)), "H: goblin_1 derrotado por el anfitrion")
    check(combat.xp == 18, "H: XP del anfitrion por goblin_1 (18, xp %d)" % combat.xp)
    check(await wait_for(func(): return bag_by_uid("goblin_1") != "", 3.0), "H: bolsa de goblin_1 creada")
    var bagA: String = bag_by_uid("goblin_1")
    var bagAd: Dictionary = life.bag_by_id(bagA)
    check(int(bagAd["owner"]) == 1 and (bagAd["participants"] as Array) == [1], "H: propiedad y participantes del anfitrion")
    var ids_a: Array = []
    for e in bagAd["items"]:
        ids_a.append(str(e["id"]))
    await create_timer(2.8).timeout
    var bagA_now: Dictionary = life.bag_by_id(bagA)
    check(not bagA_now.is_empty() and int(bagA_now["pending"]) == 0 and (bagA_now["items"] as Array).size() == ids_a.size(), "H: peticion protegida del cliente rechazada (botin intacto)")
    if not life.bag_by_id(bagA).is_empty():
        life.bag_by_id(bagA)["ownership_left"] = 0.05
        scene._on_loot_changed()
    var got_a := false
    var ta := 0.0
    while ta < 8.0:
        if life.bag_by_id(bagA).is_empty() or (life.bag_by_id(bagA)["items"] as Array).size() < ids_a.size():
            if scene.pending_pickups.is_empty() and ta > 0.2:
                got_a = true
                break
        await create_timer(0.05).timeout
        ta += 0.05
    check(got_a, "H: cliente recoge tras liberar la propiedad")
    await create_timer(0.6).timeout
    var missing_id := ""
    if not life.bag_by_id(bagA).is_empty():
        var now_ids: Array = []
        for e in life.bag_by_id(bagA)["items"]:
            now_ids.append(str(e["id"]))
        for id0 in ids_a:
            if not now_ids.has(id0):
                missing_id = str(id0)
                break
    else:
        missing_id = str(ids_a[0]) if ids_a.size() > 0 else "piel_lobo"
    var pend0: int = scene.pending_pickups.size()
    var items_before_dup: int = (life.bag_by_id(bagA)["items"] as Array).size() if not life.bag_by_id(bagA).is_empty() else 0
    if missing_id != "":
        scene._host_validate_and_take(cp, bagA, missing_id)
    await create_timer(0.5).timeout
    var items_after_dup: int = (life.bag_by_id(bagA)["items"] as Array).size() if not life.bag_by_id(bagA).is_empty() else 0
    check(scene.pending_pickups.size() == pend0 and items_after_dup == items_before_dup, "H: segundo intento del mismo objeto rechazado (sin duplicados)")

    # --- FASE B: lobo_2 lo remata el cliente (anfitrion participa) ---
    var c2 = life.creature_by_id["lobo_2"]
    host_tp_near(cp, c2["node"].position)
    await create_timer(0.4).timeout
    var r2: Dictionary = life.hit_creature(c2["node"].position, 3.0, 6.0, 1)
    check(bool(r2.get("hit", false)), "H: anfitrion golpea a lobo_2")
    check(await wait_for(func(): return str(c2["state"]) == "DEAD", 22.0), "H: lobo_2 derrotado por el cliente")
    check(await wait_for(func(): return bag_by_uid("lobo_2") != "", 3.0), "H: bolsa de lobo_2 creada")
    var bagB: String = bag_by_uid("lobo_2")
    var bagBd: Dictionary = life.bag_by_id(bagB)
    check(int(bagBd["owner"]) == cp, "H: propiedad del botin para el ultimo atacante (cliente)")
    check((bagBd["participants"] as Array).has(1) and (bagBd["participants"] as Array).has(cp), "H: participantes anfitrion + cliente")
    check(await wait_for(func(): return int(scene.peer_vitals[cp]["wallet"]["balance"]) > 0, 8.0), "H: Aureus del cliente registrado en el servidor")
    check(int(scene.peer_vitals[cp]["wallet"]["earned"]) == int(scene.peer_vitals[cp]["wallet"]["balance"]), "H: ganancias del cliente registradas")
    print("HOST: monedero cliente=", scene.peer_vitals[cp]["wallet"])
    await create_timer(1.1).timeout
    var took_host := ""
    if not life.bag_by_id(bagB).is_empty():
        var itemsB: Array = life.bag_by_id(bagB)["items"]
        for i in itemsB.size():
            if str(itemsB[i]["id"]) != "aureus":
                took_host = str(itemsB[i]["id"])
                scene._local_take(bagB, i)
                break
    check(took_host != "", "H: anfitrion participante recoge objeto del botin compartido")
    await create_timer(0.4).timeout

    # --- FASE C: goblin_2 lo mata el anfitrion; cliente con mochila llena ---
    var c3 = life.creature_by_id["goblin_2"]
    var r3: Dictionary = life.hit_creature(c3["node"].position, 3.0, 9999.0, 1)
    scene._after_hit(1, r3)
    check(bool(r3.get("killed", false)), "H: goblin_2 derrotado")
    check(await wait_for(func(): return bag_by_uid("goblin_2") != "", 3.0), "H: bolsa de goblin_2 creada")
    var bagC: String = bag_by_uid("goblin_2")
    var bagCd: Dictionary = life.bag_by_id(bagC)
    bagCd["ownership_left"] = 0.0
    scene._on_loot_changed()
    host_tp_near(cp, bagCd["pos"])
    var qtyC_before := 0
    for it in bagCd["items"]:
        if str(it["id"]) != "aureus":
            qtyC_before += int(it["qty"])
    # trazar cada cambio del botin: reserva (menos entradas) -> devolucion (entradas restauradas)
    var entries_before: int = (bagCd["items"] as Array).size()
    var trace := {"shrink": false, "restore": false}
    var watch := func() -> void:
        var b: Dictionary = life.bag_by_id(bagC)
        if b.is_empty():
            return
        var n: int = (b["items"] as Array).size()
        if n < entries_before:
            trace["shrink"] = true
        elif trace["shrink"] and n >= entries_before:
            trace["restore"] = true
    life.loot_changed.connect(watch)
    var tc := 0.0
    while tc < 25.0 and bag_by_uid("goblin_2") != "":
        await create_timer(0.02).timeout
        tc += 0.02
    life.loot_changed.disconnect(watch)
    check(bool(trace["shrink"]) and bool(trace["restore"]), "H: reserva cancelada y objeto devuelto (mochila llena del cliente)")
    check(bag_by_uid("goblin_2") == "", "H: cliente recoge todo tras liberar espacio (botin sincronizado)")

    # --- FASE D: muerte del cliente validada por el anfitrion ---
    await create_timer(0.3).timeout
    scene._host_damage_peer(cp, 9999.0)
    check(await wait_for(func(): return str(scene.peer_vitals[cp]["state"]) == "DYING", 2.0), "H: cliente pasa a DYING")
    check(await wait_for(func(): return str(scene.peer_vitals[cp]["state"]) == "DEAD", 2.5), "H: cliente pasa a DEAD")
    check(await wait_for(func(): return str(scene.peer_vitals[cp]["state"]) == "ALIVE", 4.5), "H: cliente reaparece (validado por el servidor)")
    await create_timer(0.25).timeout
    check(float(scene.peer_vitals[cp]["hp"]) == float(scene.peer_vitals[cp]["hp_max"]), "H: vida restaurada en el servidor")
    check(float(scene.peer_vitals[cp]["protect_t"]) > 3.5, "H: proteccion activa en el servidor (%.1f s)" % float(scene.peer_vitals[cp]["protect_t"]))
    check(await wait_for(func(): return scene.net_states.has(cp) and Vector2(scene.net_states[cp]["pos"].x, scene.net_states[cp]["pos"].z).distance_to(Vector2(0, 22)) < 2.0, 4.0), "H: posicion en el punto seguro recibida")
    check(await wait_for(func(): return str(scene.remote_actors[cp]["state"]) == "ALIVE" and not bool(scene.remote_actors[cp]["dead"]), 3.0), "H: actor remoto del cliente vuelve a estar vivo")

    # --- FASE E: muerte del anfitrion ---
    combat.protect_t = 0.0
    life.attacks.append(9999.0)
    check(await wait_for(func(): return combat.state == Combat.State.DYING, 2.0), "H: anfitrion en DYING")
    check(await wait_for(func(): return combat.state == Combat.State.ALIVE, 6.5), "H: anfitrion reaparece")
    await create_timer(0.3).timeout
    check(await wait_for(func(): return scene.net_states.has(cp) and Vector2(scene.net_states[cp]["pos"].x, scene.net_states[cp]["pos"].z).distance_to(Vector2(0, 22)) > 0.45, 7.0), "H: movimiento final del cliente sincronizado (%s)" % str(scene.net_states.get(cp, {}).get("pos", Vector3.ZERO)))

    # --- FASE G: NPC, mision y tienda (Fase 3) ---
    var tor: Vector3 = scene.npc_pos("torvald")
    var w0: int = int(scene.peer_vitals[cp]["wallet"]["balance"])
    var e0: int = int(scene.peer_vitals[cp]["wallet"]["earned"])
    var s0: int = int(scene.peer_vitals[cp]["wallet"]["spent"])
    var mirror_daga0: int = int(scene.remote_bags.get(cp, {}).get("daga", 0))
    check(await wait_for(func(): return scene.net_states.has(cp) and Vector2(scene.net_states[cp]["pos"].x - tor.x, scene.net_states[cp]["pos"].z - tor.z).length() < 4.0, 12.0), "H: cliente junto a Torvald")
    check(await wait_for(func(): return scene.quests_remote.has(cp) and str(scene.quests_remote[cp].get("caza_grendar", {}).get("status", "")) == "active", 5.0), "H: mision aceptada registrada para el cliente")
    check(int(scene.peer_vitals[cp]["wallet"]["balance"]) == w0, "H: aceptar la mision no cambia el monedero")
    var oc = life.creature_by_id["orco_1"]
    if not bool(oc["alive"]) or str(oc["state"]) == "DEAD":
        life._respawn_creature(oc)
    await create_timer(0.25).timeout
    var og: Dictionary = life.hit_creature(oc["node"].position, 4.0, 9999.0, cp)
    scene._after_hit(cp, og)
    check(bool(og.get("killed", false)), "H: Grendar derrotado con credito del cliente")
    check(await wait_for(func(): return int(scene.progress_remote.get(cp, {}).get("level", 1)) == 1 and int(scene.progress_remote.get(cp, {}).get("xp", 0)) == 47, 2.0), "H: XP del cliente registrada por el anfitrion (12 + 35 = 47, %s)" % str(scene.progress_remote.get(cp, {})))
    check(await wait_for(func(): return int(scene.quests_remote.get(cp, {}).get("caza_grendar", {}).get("kills", 0)) == 1, 2.0), "H: progreso de mision del cliente registrado (1/1)")
    check(await wait_for(func(): return str(scene.quests_remote.get(cp, {}).get("caza_grendar", {}).get("status", "")) == "done", 6.0), "H: mision entregada por el cliente")
    check(await wait_for(func(): return int(hwal(cp).get("balance", -1)) == w0 + 60 and int(hwal(cp).get("earned", -1)) == e0 + 60, 3.0), "H: recompensa de 60 Aureus abonada al cliente (%d -> %d)" % [w0, int(hwal(cp).get("balance", -1))])
    check(await wait_for(func(): return int(hwal(cp).get("spent", -1)) == s0 + 18 and int(hwal(cp).get("balance", -1)) in [w0 + 42, w0 + 49] and scene.pending_buys.is_empty(), 6.0), "H: compra del cliente cobrada (18 Aureus, saldo %d)" % int(hwal(cp).get("balance", -1)))
    check(await wait_for(func(): return int(hwal(cp).get("balance", -1)) == w0 + 49 and int(hwal(cp).get("earned", -1)) == e0 + 67 and int(scene.remote_bags.get(cp, {}).get("daga", 0)) == mirror_daga0, 6.0), "H: venta del cliente abonada (+7 Aureus, saldo %d, espejo de mochila con %d dagas)" % [int(hwal(cp).get("balance", -1)), int(scene.remote_bags.get(cp, {}).get("daga", 0))])
    check(await wait_for(func(): return scene.net_states.has(cp) and Vector2(scene.net_states[cp]["pos"].x - tor.x, scene.net_states[cp]["pos"].z - tor.z).length() > 6.0, 16.0), "H: el cliente termina sus comprobaciones y se aleja")
    check(int(hwal(cp).get("balance", -1)) == w0 + 49 and int(hwal(cp).get("spent", -1)) == s0 + 18 and scene.pending_buys.is_empty() and str(scene.quests_remote.get(cp, {}).get("caza_grendar", {}).get("status", "")) == "done", "H: rechaza compra sin saldo y no duplica la recompensa (saldo %d)" % int(hwal(cp).get("balance", -1)))

    # --- FASE H: progresion (Fase 4) ---
    var hmax_before: float = float(scene.peer_vitals[cp]["hp_max"])
    var atk_before: float = float(scene.peer_vitals[cp]["atk"])
    var tr = life.creature_by_id["trol_1"]
    if not bool(tr["alive"]) or str(tr["state"]) == "DEAD":
        life._respawn_creature(tr)
    await create_timer(0.25).timeout
    var rt: Dictionary = life.hit_creature(tr["node"].position, 4.0, 9999.0, cp)
    scene._after_hit(cp, rt)
    check(bool(rt.get("killed", false)), "H: Brokhar derrotado con credito del cliente")
    check(await wait_for(func(): return int(scene.progress_remote.get(cp, {}).get("level", 1)) == 2 and int(scene.progress_remote.get(cp, {}).get("xp", 0)) == 17, 3.0), "H: cliente sube a nivel 2 con 17 XP (117 = 12 + 35 + 70, %s)" % str(scene.progress_remote.get(cp, {})))
    check(await wait_for(func(): return scene.peer_vitals.has(cp) and absf(float(scene.peer_vitals[cp]["hp_max"]) - (hmax_before + 10.0)) < 0.01 and absf(float(scene.peer_vitals[cp]["atk"]) - (atk_before + 1.0)) < 0.01, 4.0), "H: estadisticas del cliente con la bonificacion de nivel (+10 PV, +1 ataque; hp_max %.0f, atk %.0f)" % [float(scene.peer_vitals.get(cp, {}).get("hp_max", 0)), float(scene.peer_vitals.get(cp, {}).get("atk", 0))])

    # --- FASE I: chat y grupos (Fase 5) ---
    check(await wait_for(func(): return has_chat("Hola desde el cliente", "all"), 12.0), "H: recibe el chat global del cliente")
    var ce: Dictionary = chat_entry("Hola desde el cliente", "all")
    check(str(ce.get("name", "")) == "Cliente" and int(ce.get("pid", -1)) == cp, "H: chat con autor y nombre validados por el anfitrion (%s, %d)" % [str(ce.get("name", "")), int(ce.get("pid", -1))])
    scene.send_chat("Saludos del anfitrión")
    check(has_chat("Saludos del anfitrión", "all") and str(chat_entry("Saludos del anfitrión", "all").get("name", "")) == "Host", "H: chat global propio en el registro con nombre de anfitrion")
    check(await wait_for(func(): return not chat_entry("hola mundo").is_empty(), 8.0), "H: recibe el texto largo del cliente")
    var le: Dictionary = chat_entry("hola mundo")
    var lt: String = str(le.get("text", ""))
    check(lt.length() == 140 and lt.find("\n") < 0 and lt.find("\t") < 0 and lt.begins_with("hola mundo x"), "H: chat saneado a 140 caracteres sin controles (%d)" % lt.length())
    await create_timer(0.8).timeout
    check(not scene.chat_log.any(func(e): return str(e.get("text", "")) == ""), "H: ignora mensajes vacios")
    check(await wait_for(func(): return not chat_entry("spam_uno").is_empty(), 6.0), "H: recibe el primer mensaje rapido")
    await create_timer(0.5).timeout
    check(chat_entry("spam_dos").is_empty(), "H: limita la frecuencia del chat (spam_dos ignorado)")
    await create_timer(0.4).timeout
    check(chat_entry("intruso").is_empty() and not has_chat("hola grupo"), "H: ignora mensajes de grupo de un cliente sin grupo")
    scene.group_do("invite", cp)
    check(await wait_for(func(): return scene.peer_group.has(cp), 10.0), "H: el cliente acepta la invitacion y entra en el grupo")
    check(scene.my_group_id() != 0 and scene.my_group_id() == int(scene.peer_group.get(cp, 0)) and (scene.groups[scene.my_group_id()]["members"] as Array).size() == 2, "H: grupo de 2 con el anfitrion dentro")
    check(int(scene.groups[scene.my_group_id()]["leader"]) == 1, "H: el anfitrion es el lider del grupo")
    var gplayers: Array = scene.group_players()
    var gp_ok := false
    for pl in gplayers:
        if int(pl["pid"]) == cp:
            gp_ok = str(pl["name"]) == "Cliente" and str(pl["status"]) == "same"
    check(gp_ok, "H: lista de jugadores con el cliente en tu grupo (%s)" % str(gplayers))
    clear_msg()
    scene.group_do("invite", cp)
    check(has_msg("ya está en un grupo"), "H: rechaza invitar a alguien que ya esta en un grupo")
    check(await wait_for(func(): return has_chat("secreto de grupo", "group"), 8.0), "H: recibe el chat de grupo del cliente")
    check(not has_chat("secreto de grupo", "all"), "H: el chat de grupo no se difunde a todos")
    scene.send_chat("/g respuesta de grupo")
    check(has_chat("respuesta de grupo", "group") and not has_chat("respuesta de grupo", "all"), "H: chat de grupo propio solo en el canal de grupo")
    check(await wait_for(func(): return not scene.peer_group.has(cp) and scene.peer_group.is_empty(), 8.0), "H: el cliente sale y el grupo se disuelve")
    check(scene.groups.is_empty() and has_msg("El grupo se ha disuelto"), "H: grupo disuelto al quedarse solo el anfitrion (%s)" % str(scene.groups))
    clear_msg()
    scene.group_do("invite", cp)
    check(await wait_for(func(): return scene.peer_group.has(cp), 8.0), "H: segunda invitacion aceptada por el cliente")
    await create_timer(0.9).timeout
    scene.group_do("leave")
    check(scene.peer_group.is_empty() and scene.groups.is_empty() and has_msg("Has salido del grupo"), "H: el anfitrion sale y el grupo se disuelve")

    # --- FASE N: comercio seguro entre jugadores (Fase 5) ---
    if not scene.net_states.has(cp) or Vector2(scene.net_states[cp]["pos"].x - scene.point.x, scene.net_states[cp]["pos"].z - scene.point.z).length() > 2.0:
        host_tp_near(cp, scene.point)
    await create_timer(0.6).timeout
    if combat.stack_count("daga") < 2:
        combat.receive_item("daga", 2 - combat.stack_count("daga"))
        combat.recalc()
    var host_gold_n0: int = combat.aureus
    var host_daga_n0: int = combat.stack_count("daga")
    var mirror_daga_n0: int = int(scene.remote_bags.get(cp, {}).get("daga", 0))
    var peer_gold_n0: int = int(hwal(cp).get("balance", 0))
    check(await wait_for(func(): return scene.trade_invites.has(1), 10.0), "H: recibe la peticion de comercio del cliente")
    scene.trade_do("accept", {"from": cp})
    check(await wait_for(func(): return str(scene.trade_state().get("state", "")) == "open" and int(scene.trade_state().get("other_pid", 0)) == cp, 5.0), "H: intercambio abierto con el cliente")
    check(scene.trade_win.visible, "H: ventana de comercio abierta en el anfitrion")
    scene.trade_do("offer_item", {"item_id": "daga", "delta": 1})
    var st_h: Dictionary = scene.trade_state()
    check(int((st_h.get("my_offer", {}) as Dictionary).get("gold", 0)) == 0 and int(((st_h.get("my_offer", {}) as Dictionary).get("items", {}) as Dictionary).get("daga", 0)) == 1, "H: oferta propia de 1 daga")
    scene.trade_do("offer_item", {"item_id": "daga", "delta": 1})
    check(int(((scene.trade_state().get("my_offer", {}) as Dictionary).get("items", {}) as Dictionary).get("daga", 0)) == 2, "H: suma una segunda daga a su oferta")
    scene.trade_do("offer_item", {"item_id": "daga", "delta": -1})
    check(int(((scene.trade_state().get("my_offer", {}) as Dictionary).get("items", {}) as Dictionary).get("daga", 0)) == 1, "H: quita una daga de su oferta")
    check(await wait_for(func(): return int(((scene.trade_state().get("their_offer", {}) as Dictionary).get("items", {}) as Dictionary).get("espada_acero", 0)) == 0 and int((scene.trade_state().get("their_offer", {}) as Dictionary).get("gold", 0)) == 10, 8.0), "H: recibe la oferta de 10 Aureus del cliente (sin objetos invalidos)")
    # ronda 1: el anfitrion confirma, pierde la daga y el cliente confirma -> se cancela sin mover nada
    scene.trade_do("confirm", {"value": true})
    check(bool(scene.trade_state().get("my_confirm", false)), "H: confirmacion propia registrada")
    var removed_dagas := 0
    while combat.stack_count("daga") > 0 and combat.remove_item("daga", 1):
        removed_dagas += 1
    combat.recalc()
    check(removed_dagas >= 1 and combat.stack_count("daga") == 0, "H: retira sus dagas tras confirmar (prueba anti-duplicacion)")
    clear_msg()
    check(await wait_for(func(): return str(scene.trade_state().get("state", "")) == "none" and has_msg("Intercambio cancelado"), 10.0), "H: la validacion final cancela el intercambio si falta lo ofrecido")
    check(combat.aureus == host_gold_n0 and combat.stack_count("daga") == 0 and not scene.trade_win.visible, "H: sin transferencias tras la cancelacion (saldo %d)" % combat.aureus)
    # ronda 2: intercambio real (1 daga por 10 Aureus)
    combat.receive_item("daga", 1)
    combat.recalc()
    check(await wait_for(func(): return scene.trade_invites.has(1), 12.0), "H: segunda peticion de comercio del cliente")
    scene.trade_do("accept", {"from": cp})
    check(await wait_for(func(): return str(scene.trade_state().get("state", "")) == "open", 5.0), "H: segundo intercambio abierto")
    scene.trade_do("offer_item", {"item_id": "daga", "delta": 1})
    check(await wait_for(func(): return int((scene.trade_state().get("their_offer", {}) as Dictionary).get("gold", 0)) == 10, 8.0), "H: recibe de nuevo la oferta de 10 Aureus")
    scene.trade_do("confirm", {"value": true})
    clear_msg()
    check(await wait_for(func(): return str(scene.trade_state().get("state", "")) == "none" and has_msg("Intercambio completado"), 10.0), "H: ambos confirmados ejecutan el intercambio")
    await create_timer(0.5).timeout
    check(combat.aureus == host_gold_n0 + 10 and combat.stack_count("daga") == host_daga_n0 - removed_dagas + 1 - 1, "H: anfitrion recibe 10 Aureus y entrega 1 daga (saldo %d, dagas %d)" % [combat.aureus, combat.stack_count("daga")])
    check(int(scene.remote_bags.get(cp, {}).get("daga", 0)) == mirror_daga_n0 + 1 and int(hwal(cp).get("balance", 0)) == peer_gold_n0 - 10, "H: cliente recibe la daga y paga 10 Aureus en el espejo autoritativo")
    check(not scene.trade_win.visible and scene.trades.is_empty() and scene.trade_of.is_empty(), "H: comercio cerrado sin estado pendiente")

    # --- FASE O: guardado de la cuenta del cliente en el anfitrion (Fase 5) ---
    check(scene._host_save_account(cp), "H: guarda la cuenta del cliente bajo demanda")
    var saved_acc: Dictionary = SaveGame.read("acc_cliente_red")
    check(not saved_acc.is_empty() and int(saved_acc.get("level", 0)) == 2 and int(saved_acc.get("xp", -1)) == 17, "H: perfil de cuenta en SQLite con nivel 2 y 17 XP")
    check(int(saved_acc.get("kills", 0)) >= 3 and str((saved_acc.get("quests", {}) as Dictionary).get("caza_grendar", {}).get("status", "")) == "done", "H: derrotas y mision del cliente guardadas (%d derrotas)" % int(saved_acc.get("kills", 0)))
    var saved_inv := {}
    for e in saved_acc.get("inventory", []):
        saved_inv[str(e["id"])] = int(saved_inv.get(str(e["id"]), 0)) + int(e["qty"])
    var hpw: Dictionary = scene.peer_vitals[cp]["wallet"]
    check(int(saved_acc.get("aureus", -1)) == int(hpw["balance"]) and int(saved_acc.get("aureus_spent", -1)) == int(hpw["spent"]), "H: monedero guardado coincide con el autoritativo (%d Aureus)" % int(hpw["balance"]))
    check(int(saved_inv.get("daga", 0)) == int(scene.remote_bags.get(cp, {}).get("daga", 0)) and int(saved_inv.get("daga", 0)) >= 1, "H: mochila guardada coincide con el espejo del anfitrion (daga x%d)" % int(saved_inv.get("daga", 0)))
    var saved_look: Dictionary = saved_acc.get("look", {})
    check(str(saved_look.get("outfit", "")) != "" and str(saved_look.get("hair", "")) != "", "H: aspecto del cliente guardado (%s)" % str(saved_look))
    var wallet_before_bad: Dictionary = scene.peer_vitals[cp]["wallet"].duplicate()
    check(await wait_for(func(): return not chat_entry("clave_mala_lista").is_empty(), 15.0), "H: recibe el aviso del cliente tras la contrasena incorrecta")
    check(str(scene.peer_vitals[cp].get("account_state", "")) == "ok" and int(scene.peer_vitals[cp]["wallet"]["balance"]) == int(wallet_before_bad["balance"]) and int(scene.peer_vitals[cp]["wallet"]["spent"]) == int(wallet_before_bad["spent"]), "H: el rechazo de contrasena no toca la cuenta ni el monedero")
    await create_timer(0.3).timeout
    check(await wait_for(func(): return not chat_entry("relogin_listo").is_empty(), 15.0), "H: el cliente reingresa y avisa")
    check(str(scene.peer_vitals[cp].get("account_state", "")) == "ok" and int(scene.progress_remote[cp].get("level", 0)) == 2 and int(scene.progress_remote[cp].get("xp", -1)) == 17 and int(scene.peer_vitals[cp]["wallet"]["balance"]) == int(wallet_before_bad["balance"]) and int(scene.peer_vitals[cp]["wallet"]["spent"]) == int(wallet_before_bad["spent"]), "H: reingreso restaura nivel, XP y monedero desde SQLite")
    check(int(scene.remote_bags.get(cp, {}).get("daga", 0)) == int(saved_inv.get("daga", 0)) and str(scene.quests_remote[cp].get("caza_grendar", {}).get("status", "")) == "done", "H: reingreso restaura mochila y mision desde SQLite")
    await create_timer(2.0).timeout
    return fails == 0

# ======================= CLIENTE =======================

func run_client() -> bool:
    var life = scene.life
    var combat = scene.combat
    var me: int = scene.local_actor_id()
    check(scene.net_mode == "join" and life.server_driven, "C: modo cliente con estado autoritativo del servidor")
    check(me > 1, "C: id de cliente (%d)" % me)
    check(scene.net_user == "cliente_red" and scene.net_pass == "secreto_123", "C: credenciales de cuenta por linea de comandos")
    check(await wait_for(func(): return scene.account_state == "ok", 12.0), "C: sesion iniciada con cuenta en el anfitrion (%s)" % scene.account_state)
    check(scene.account_name == "cliente_red" and has_msg("Cuenta creada"), "C: cuenta nueva creada y avisada por el anfitrion (%s)" % scene.combat.message)
    check(combat.stack_count("espada_hierro") >= 1 and combat.aureus == 0 and combat.level == 1 and scene.quests.status("caza_grendar") == "none", "C: perfil nuevo aplicado desde el servidor (objetos iniciales, nivel 1, 0 Aureus)")
    check(await wait_for(func(): return scene.remote_actors.has(1), 25.0), "C: anfitrion visible")
    check(await wait_for(func(): return life.creatures.size() == 7, 5.0), "C: criaturas recibidas")

    # --- FASE M: validacion de movimiento (Fase 5) ---
    await create_timer(0.6).timeout
    var home: Vector3 = scene.point
    check(Vector2(home.x, home.z).distance_to(Vector2(0, 22)) < 0.5, "C: empieza en Puerta Sur (%s)" % str(home))
    clear_msg()
    scene.point = Vector3(60.0, 0.0, 60.0)
    check(await wait_for(func(): return Vector2(scene.point.x, scene.point.z).distance_to(Vector2(home.x, home.z)) < 0.5, 5.0), "C: el anfitrion corrige un salto de posicion no valido (%s)" % str(scene.point))
    check(has_msg("Posición corregida"), "C: aviso de posicion corregida por el anfitrion")
    await create_timer(0.5).timeout
    scene.rpc_id(1, "c2s_state", Vector3(0.0, 0.0, 500.0), 0, "idle", "Cliente", scene.look_code(), scene._local_stats())
    await create_timer(0.5).timeout
    check(Vector2(scene.point.x, scene.point.z).distance_to(Vector2(home.x, home.z)) < 0.5, "C: una posicion fuera del mundo se rechaza y no mueve al cliente")
    scene.rpc_id(1, "c2s_warp", 1)
    check(await wait_for(func(): return Vector2(scene.point.x, scene.point.z).distance_to(Vector2(0, 8)) < 0.7, 5.0), "C: teletransporte al punto 1 aceptado por el anfitrion (%s)" % str(scene.point))
    scene.rpc_id(1, "c2s_warp", 99)
    await create_timer(1.0).timeout
    check(Vector2(scene.point.x, scene.point.z).distance_to(Vector2(0, 8)) < 0.7, "C: indice de teletransporte invalido (99) ignorado")
    scene.rpc_id(1, "c2s_warp", 0)
    check(await wait_for(func(): return Vector2(scene.point.x, scene.point.z).distance_to(Vector2(0, 22)) < 0.7, 5.0), "C: regreso a Puerta Sur validado (%s)" % str(scene.point))
    check(await travel_to(Vector3(0.0, 0.0, 26.0)), "C: movimiento caminando aceptado por el anfitrion (%s)" % str(scene.point))

    # --- FASE A ---
    check(await wait_for(func(): return bag_by_uid("goblin_1") != "", 14.0), "C: bolsa de goblin_1 sincronizada")
    var bagA: String = bag_by_uid("goblin_1")
    var bag: Dictionary = life.bag_by_id(bagA)
    check(int(bag["owner"]) == 1 and life.can_take(bagA, me) == "protected", "C: botin protegido para el cliente")
    check(await travel_to(Vector3(bag["pos"].x + 0.6, 0.0, bag["pos"].z + 0.4)), "C: camina hasta el botin de goblin_1 (%s)" % str(scene.point))
    scene.open_loot(bagA)
    await process_frame
    check(scene.loot_win.visible, "C: ventana de botin abierta en el cliente")
    clear_msg()
    var itemA0: String = str((bag["items"] as Array)[0]["id"])
    # peticion directa al servidor saltandose la comprobacion local: el servidor debe rechazarla
    scene.rpc_id(1, "c2s_loot_take", bagA, itemA0)
    await create_timer(0.5).timeout
    check(has_msg("protegido"), "C: el servidor rechaza una peticion protegida")
    check(not life.bag_by_id(bagA).is_empty() and (life.bag_by_id(bagA)["items"] as Array).size() > 0, "C: botin intacto tras el rechazo")
    check(await wait_for(func(): return not life.bag_by_id(bagA).is_empty() and life.can_take(bagA, me) == "", 9.0), "C: expira la propiedad temporal y se libera el botin")
    var itemsA: Array = (life.bag_by_id(bagA)["items"] as Array).duplicate(true)
    var pick_id: String = str(itemsA[0]["id"])
    var pick_qty: int = int(itemsA[0]["qty"])
    var before_q: int = combat.stack_count(pick_id) if pick_id != "aureus" else combat.aureus
    clear_msg()
    scene.request_loot_take(bagA, 0)
    if pick_id == "aureus":
        check(await wait_for(func(): return combat.aureus == before_q + pick_qty, 3.0), "C: recoge Aureus x%d del botin" % pick_qty)
    else:
        check(await wait_for(func(): return combat.stack_count(pick_id) == before_q + pick_qty, 3.0), "C: recibe %s x%d del botin" % [pick_id, pick_qty])
    check(life.bag_by_id(bagA).is_empty() or not (life.bag_by_id(bagA)["items"] as Array).any(func(e): return str(e["id"]) == pick_id), "C: el objeto recogido desaparece del botin sincronizado")
    check(has_msg("Obtienes"), "C: notificacion objeto recogido en cliente")
    var cnt_after_take: int = combat.stack_count(pick_id) if pick_id != "aureus" else combat.aureus
    await create_timer(1.5).timeout
    var cnt_later: int = combat.stack_count(pick_id) if pick_id != "aureus" else combat.aureus
    check(cnt_later == cnt_after_take, "C: sin duplicados tras el intento repetido del servidor")
    scene.close_loot()

    # --- FASE B: el cliente remata a lobo_2 ---
    var c2 = life.creature_by_id["lobo_2"]
    check(await wait_for(func(): return bool(c2["alive"]) and float(c2["hp"]) < float(c2["hp_max"]), 14.0), "C: el anfitrion golpea a lobo_2 (hp %d/%d)" % [int(c2["hp"]), int(c2["hp_max"])])
    check(await wait_for(func(): return Vector2(scene.point.x - c2["node"].position.x, scene.point.z - c2["node"].position.z).length() < 4.0, 6.0), "C: el anfitrion lo acerca a lobo_2 con un teleport valido (%s)" % str(scene.point))
    var tries := 0
    while bool(c2["alive"]) and tries < 80:
        var c2now: Vector3 = c2["node"].position
        if Vector2(scene.point.x - c2now.x, scene.point.z - c2now.z).length() > 1.9:
            await travel_to(Vector3(c2now.x + 0.6, 0.0, c2now.z + 0.4), 10.5, 1.2, 0.3)
        if combat.atk_cd <= 0.0:
            scene.do_attack()
        await create_timer(0.12).timeout
        tries += 1
    check(await wait_for(func(): return str(c2["state"]) == "DEAD" or not bool(c2["alive"]), 3.0), "C: lobo_2 derrotado por ataque del cliente")
    check(has_msg("Derrotas a"), "C: notificacion monstruo derrotado en cliente")
    check(await wait_for(func(): return combat.xp == 12 and combat.level == 1, 3.0), "C: XP del lobo sincronizada por el anfitrion (12, xp %d)" % combat.xp)
    check(await wait_for(func(): return bag_by_uid("lobo_2") != "", 3.0), "C: bolsa de lobo_2 sincronizada")
    var bagB: String = bag_by_uid("lobo_2")
    check(await wait_for(func(): return not life.bag_by_id(bagB).is_empty() and int(life.bag_by_id(bagB)["owner"]) == me, 3.0), "C: propiedad del cliente sobre el botin")
    var bagBd: Dictionary = life.bag_by_id(bagB)
    check((bagBd["participants"] as Array).has(me) and (bagBd["participants"] as Array).has(1), "C: participantes compartidos")
    check(life.can_take(bagB, me) == "", "C: el cliente puede recoger su botin")
    check(await travel_to(Vector3(bagBd["pos"].x + 0.6, 0.0, bagBd["pos"].z + 0.4)), "C: se acerca al botin de lobo_2 (%s)" % str(scene.point))
    scene.open_loot(bagB)
    await process_frame
    check(scene.loot_win.visible, "C: ventana de botin de lobo_2 abierta")
    var au_idx: int = -1
    var au_qty := 0
    for i in (life.bag_by_id(bagB)["items"] as Array).size():
        if str(life.bag_by_id(bagB)["items"][i]["id"]) == "aureus":
            au_idx = i
            au_qty = int(life.bag_by_id(bagB)["items"][i]["qty"])
            break
    check(au_idx >= 0 and au_qty >= 1, "C: lobo_2 suelta Aureus (%d)" % au_qty)
    var au0: int = combat.aureus
    var earn0: int = combat.aureus_earned
    clear_msg()
    if au_idx >= 0:
        scene.loot_win.on_press(scene.loot_win.loot_slot_rect(au_idx).get_center())
        scene.loot_win.on_release(scene.loot_win.loot_slot_rect(au_idx).get_center())
    check(await wait_for(func(): return combat.aureus == au0 + au_qty and combat.aureus_earned == earn0 + au_qty, 3.0), "C: Aureus abonado por el servidor al monedero local")
    check(has_msg("Aureus"), "C: notificacion Aureus obtenido en cliente")
    var other_id := ""
    if not life.bag_by_id(bagB).is_empty():
        for e in life.bag_by_id(bagB)["items"]:
            if str(e["id"]) != "aureus":
                other_id = str(e["id"])
                break
    var other_before: int = combat.stack_count(other_id) if other_id != "" else 0
    var host_took := false
    var tw := 0.0
    while tw < 7.0:
        if other_id != "" and (life.bag_by_id(bagB).is_empty() or not (life.bag_by_id(bagB)["items"] as Array).any(func(e): return str(e["id"]) == other_id)):
            host_took = true
            break
        await create_timer(0.05).timeout
        tw += 0.05
    check(host_took, "C: el objeto recogido por el anfitrion desaparece del botin sincronizado")
    check(other_id != "" and combat.stack_count(other_id) == other_before, "C: el cliente no recibe copia del objeto del anfitrion")
    scene.close_loot()

    # --- FASE C: mochila llena, rollback y TOMAR TODO ---
    check(await wait_for(func(): return bag_by_uid("goblin_2") != "", 14.0), "C: bolsa de goblin_2 sincronizada")
    var bagC: String = bag_by_uid("goblin_2")
    check(await wait_for(func(): return not life.bag_by_id(bagC).is_empty() and life.can_take(bagC, me) == "", 4.0), "C: goblin_2 accesible para el cliente")
    var bagCd: Dictionary = life.bag_by_id(bagC)
    check(await wait_for(func(): return Vector2(scene.point.x - bagCd["pos"].x, scene.point.z - bagCd["pos"].z).length() < 3.5, 6.0), "C: el anfitrion lo acerca al botin de goblin_2 (%s)" % str(scene.point))
    for mid in ["piel_lobo", "colmillo", "hierba_silvestre", "hueso"]:
        var mq: int = combat.stack_count(mid)
        if mq > 0:
            combat.remove_item(mid, mq)
    var g := 0
    while combat.can_receive_amount("espada_hierro", 1) > 0 and g < 80:
        combat.receive_item("espada_hierro", 1)
        g += 1
    check(combat.inventory.size() == Combat.INVENTORY_CAPACITY, "C: mochila llena (%d/%d)" % [combat.inventory.size(), Combat.INVENTORY_CAPACITY])
    await create_timer(0.35).timeout
    scene.open_loot(bagC)
    await process_frame
    check(scene.loot_win.visible, "C: ventana de goblin_2 abierta")
    var itemsC: Array = (life.bag_by_id(bagC)["items"] as Array).duplicate(true)
    var nonau_i: int = -1
    for i in itemsC.size():
        if str(itemsC[i]["id"]) != "aureus":
            nonau_i = i
            break
    check(nonau_i >= 0, "C: botin con objeto no-moneda")
    var nonau_id: String = str(itemsC[nonau_i]["id"])
    var nonau_qty: int = int(itemsC[nonau_i]["qty"])
    var total_nonau_before := 0
    var auC_before := 0
    for e in itemsC:
        if str(e["id"]) == "aureus":
            auC_before = int(e["qty"])
        else:
            total_nonau_before += int(e["qty"])
    var auC0: int = combat.aureus
    clear_msg()
    scene.loot_win.on_press(scene.loot_win.loot_slot_rect(nonau_i).get_center())
    scene.loot_win.on_release(scene.loot_win.loot_slot_rect(nonau_i).get_center())
    await create_timer(1.1).timeout
    check(combat.stack_count(nonau_id) == 0, "C: objeto devuelto si el inventario esta lleno")
    check(has_msg("Inventario lleno"), "C: notificacion inventario lleno en cliente")
    var still := 0
    if not life.bag_by_id(bagC).is_empty():
        for e in life.bag_by_id(bagC)["items"]:
            if str(e["id"]) != "aureus":
                still += int(e["qty"])
    check(still == total_nonau_before, "C: el botin conserva los objetos tras el rollback (%d/%d)" % [still, total_nonau_before])
    # liberar huecos suficientes para todos los objetos del botin
    var need_slots := 0
    if not life.bag_by_id(bagC).is_empty():
        for e in life.bag_by_id(bagC)["items"]:
            if str(e["id"]) != "aureus":
                need_slots += 1
    combat.unequip("mano_derecha")
    var freed := 0
    while freed < need_slots and combat.stack_count("espada_hierro") > 0:
        if combat.remove_item("espada_hierro", 1):
            freed += 1
        else:
            break
    check(combat.free_slots() >= need_slots and need_slots > 0, "C: huecos liberados (%d) para TOMAR TODO" % combat.free_slots())
    clear_msg()
    scene.loot_win.on_press(scene.loot_win.take_all_rect().get_center())
    check(await wait_for(func(): return bag_by_uid("goblin_2") == "", 7.0), "C: TOMAR TODO vacia el botin sincronizado")
    check(combat.stack_count(nonau_id) == nonau_qty, "C: TOMAR TODO entrega el objeto al inventario")
    check(await wait_for(func(): return combat.aureus == auC0 + auC_before, 3.0), "C: TOMAR TODO abona el Aureus restante")
    check(has_msg("Recoges") or has_msg("Botín recogido"), "C: notificacion resultado TOMAR TODO")
    check(not scene.loot_win.visible, "C: ventana cerrada al vaciar el botin")

    # --- FASE D: muerte del cliente ordenada por el servidor ---
    check(await wait_for(func(): return combat.state == Combat.State.DYING, 14.0), "C: el servidor ordena DYING al cliente")
    check(not scene.player_can_act(), "C: el cliente no puede actuar muerto")
    await create_timer(0.15).timeout
    var spr: AnimatedSprite3D = null
    for ch in scene.look_root.get_children():
        if ch is AnimatedSprite3D and not ch.has_meta("swing"):
            spr = ch
            break
    check(spr != null and spr.animation == "death_%d" % scene.facing, "C: animacion de muerte en cliente")
    check(has_msg("caído"), "C: notificacion personaje muerto en cliente")
    scene.do_attack()
    check(scene.attack_t <= 0.0, "C: ataque bloqueado muerto")
    check(await wait_for(func(): return combat.state == Combat.State.DEAD, 2.0), "C: cliente pasa a DEAD")
    clear_msg()
    scene.rpc_id(1, "c2s_attack", 0)
    await create_timer(0.3).timeout
    check(not has_msg("Golpeas") and not has_msg("Derrotas"), "C: el servidor ignora ataques de un cliente muerto")
    check(await wait_for(func(): return combat.state == Combat.State.RESPAWNING or combat.state == Combat.State.ALIVE, 4.0), "C: el cliente recibe la orden de reaparicion")
    check(await wait_for(func(): return combat.state == Combat.State.ALIVE, 2.5), "C: el cliente vuelve a ALIVE")
    await create_timer(0.15).timeout
    var safe: Vector3 = scene.respawn_spot_pos()
    check(scene.point.distance_to(safe) < 1.0, "C: reaparece en el punto seguro (%s)" % str(scene.point))
    check(combat.hp == combat.hp_max and combat.is_protected() and combat.protect_t > 4.0, "C: vida y proteccion restauradas en cliente")
    check(scene.player_can_act(), "C: recupera el control")
    check(has_msg("reaparecido"), "C: notificacion personaje reaparecido en cliente")
    check(not scene.loot_win.visible, "C: ventana de botin cerrada al morir")

    # --- FASE E: muerte del anfitrion visible en el cliente ---
    check(await wait_for(func(): return scene.remote_actors.has(1) and str(scene.remote_actors[1]["state"]) in ["DYING", "DEAD"], 14.0), "C: ve morir al anfitrion")
    check(str(scene.remote_actors[1]["anim"]) == "death" and str(scene.remote_actors[1]["label"].text).find("muerto") >= 0, "C: actor del anfitrion en animacion de muerte")
    check(await wait_for(func(): return str(scene.remote_actors[1]["state"]) == "ALIVE" and not bool(scene.remote_actors[1]["dead"]), 9.0), "C: ve reaparecer al anfitrion")

    # --- FASE F: movimiento final (hacia el norte, camino abierto desde la Puerta Sur) ---
    for i in 18:
        scene.walk(Vector2(0, -0.05))
    scene.facing = 4
    scene.motion = "walk"
    await create_timer(0.7).timeout
    check(Vector2(scene.point.x, scene.point.z).distance_to(Vector2(0, 22)) > 0.45, "C: movimiento final aplicado (%s)" % str(scene.point))

    # --- FASE G: NPC, mision y tienda (Fase 3) ---
    var cw0: int = combat.aureus
    var tor: Vector3 = scene.npc_pos("torvald")
    var stand := Vector3(tor.x + 1.7, 0.0, tor.z + 0.4)
    check(scene.quests.status("caza_grendar") == "none", "C: mision sin aceptar al inicio")
    clear_msg()
    scene.accept_quest("caza_grendar")
    check(scene.quests.status("caza_grendar") == "active", "C: aceptar es inmediato en local mientras responde el anfitrion")
    check(await wait_for(func(): return scene.quests.status("caza_grendar") == "none" and has_msg("demasiado lejos"), 4.0), "C: el anfitrion rechaza la mision si el cliente esta lejos")
    check(combat.aureus == cw0, "C: el rechazo no cambia el monedero")
    clear_msg()
    check(await travel_to(Vector3(stand.x, 0.0, stand.z), 11.0, 12.0), "C: camina hasta Torvald (%s)" % str(scene.point))
    scene.overview = false
    await create_timer(0.4).timeout
    scene.accept_quest("caza_grendar")
    check(has_msg("Misión aceptada"), "C: aviso de mision aceptada")
    check(await wait_for(func(): return scene.quests.is_ready("caza_grendar"), 14.0), "C: progreso de mision sincronizado por el anfitrion (1/1)")
    check(await wait_for(func(): return combat.xp == 47, 4.0), "C: XP de Grendar sincronizada (12 + 35 = 47, xp %d)" % combat.xp)
    clear_msg()
    scene.claim_quest("caza_grendar")
    check(await wait_for(func(): return scene.quests.status("caza_grendar") == "done" and combat.aureus == cw0 + 60, 4.0), "C: mision entregada y +60 Aureus abonados por el anfitrion (%d -> %d)" % [cw0, combat.aureus])
    check(has_msg("Misión completada") and has_msg("Aureus"), "C: avisos de mision completada y Aureus")
    # tienda desde el dialogo
    clear_msg()
    while combat.can_receive_amount("daga", 1) < 1 and combat.stack_count("espada_hierro") > 0:
        combat.remove_item("espada_hierro", 1)
    check(combat.can_receive_amount("daga", 1) >= 1, "C: hueco libre para comprar")
    scene.interact_npc()
    await process_frame
    check(scene.npc_win.visible and scene.talk_npc_id == "torvald", "C: dialogo con Torvald abierto")
    scene.dialogue_choose("shop")
    await process_frame
    check(scene.shop_win.visible, "C: tienda abierta desde el dialogo")
    var daga0: int = combat.stack_count("daga")
    scene.shop_win.on_press(scene.shop_win.buy_row_rect(0).get_center())
    check(await wait_for(func(): return combat.stack_count("daga") == daga0 + 1 and combat.aureus == cw0 + 42, 4.0), "C: compra validada: daga entregada y 18 Aureus cobrados por el anfitrion (saldo %d)" % combat.aureus)
    check(has_msg("Compras"), "C: aviso de compra")
    var sell_list: Array = scene.shop_win.sell_items()
    var daga_idx := -1
    for i in sell_list.size():
        if str(sell_list[i]["id"]) == "daga":
            daga_idx = i
            break
    check(daga_idx >= 0, "C: la daga aparece en VENDER")
    if daga_idx >= 0:
        scene.shop_win.sell_page = int(daga_idx / 8)
        clear_msg()
        scene.shop_win.on_press(scene.shop_win.sell_row_rect(daga_idx % 8).get_center())
        check(await wait_for(func(): return combat.stack_count("daga") == daga0 and combat.aureus == cw0 + 49, 4.0), "C: venta validada: daga vendida y +7 Aureus abonados por el anfitrion (saldo %d)" % combat.aureus)
        check(has_msg("Vendes"), "C: aviso de venta")
    # el anfitrion rechaza vender algo que el cliente no tiene en la mochila
    clear_msg()
    scene.rpc_id(1, "c2s_shop_sell", "espada_acero")
    check(await wait_for(func(): return has_msg("No tienes ese objeto"), 3.0), "C: el anfitrion rechaza una venta sin tener el objeto")
    check(combat.aureus == cw0 + 49 and combat.stack_count("espada_acero") == 0, "C: saldo y mochila intactos tras la venta rechazada")
    # el servidor rechaza una compra sin saldo aunque el cliente la pida directamente
    clear_msg()
    scene.rpc_id(1, "c2s_shop_buy", "espada_acero")
    check(await wait_for(func(): return has_msg("No tienes Aureus suficientes"), 3.0), "C: el anfitrion rechaza una compra sin saldo")
    check(combat.aureus == cw0 + 49 and combat.stack_count("espada_acero") == 0, "C: saldo y mochila intactos tras el rechazo")
    # el servidor ignora una segunda entrega de la misma mision
    clear_msg()
    scene.rpc_id(1, "c2s_quest", "claim", "caza_grendar")
    await create_timer(0.9).timeout
    check(combat.aureus == cw0 + 49 and scene.quests.status("caza_grendar") == "done", "C: no se duplica la recompensa de la mision")
    scene.close_talk()
    # --- FASE H: progresion (Fase 4) ---
    var atk_c: float = combat.atk
    var def_c: float = combat.def
    var hmax_c: float = combat.hp_max
    clear_msg()
    # alejarse de Torvald avisa al anfitrion de que el cliente ya termino sus comprobaciones
    check(await travel_to(Vector3(0.0, 0.0, 22.0), 11.0, 12.0), "C: camina de vuelta a Puerta Sur (%s)" % str(scene.point))
    scene.overview = false
    check(await wait_for(func(): return combat.level == 2 and combat.xp == 17, 12.0), "C: sube a nivel 2 con 17 XP segun el anfitrion (%d, %d XP)" % [combat.level, combat.xp])
    check(is_equal_approx(combat.hp_max, hmax_c + 10.0) and is_equal_approx(combat.atk, atk_c + 1.0) and is_equal_approx(combat.def, def_c + 1.0), "C: nivel 2 aplicado en local (+10 PV, +1 ataque, +1 defensa)")
    check(scene.levelup_win.visible and scene.levelup_win.level == 2, "C: ventana de subida de nivel abierta")
    check(has_msg("Subes a nivel 2"), "C: aviso de subida de nivel")
    scene._close_level_up()
    await create_timer(2.0).timeout

    # --- FASE I: chat y grupos (Fase 5) ---
    clear_msg()
    scene.chat_win.open_input()
    check(scene.chat_win.is_open(), "C: el campo de chat se abre")
    scene.chat_win.set_text("Hola desde el cliente")
    check(scene.chat_win.submit() and not scene.chat_win.is_open(), "C: Enter envia el mensaje y cierra el campo")
    check(await wait_for(func(): return has_chat("Hola desde el cliente", "all"), 8.0), "C: el anfitrion retransmite el chat global")
    var mine: Dictionary = chat_entry("Hola desde el cliente", "all")
    check(int(mine.get("pid", 0)) == me and str(mine.get("name", "")) == "Cliente", "C: mensaje propio con nombre y pid (%s, %d)" % [str(mine.get("name", "")), int(mine.get("pid", 0))])
    check(await wait_for(func(): return has_chat("Saludos del anfitrión", "all"), 8.0), "C: recibe el chat del anfitrion")
    var from_host: Dictionary = chat_entry("Saludos del anfitrión", "all")
    check(int(from_host.get("pid", 0)) == 1 and str(from_host.get("name", "")) == "Host", "C: chat del anfitrion identificado (%s, %d)" % [str(from_host.get("name", "")), int(from_host.get("pid", 0))])
    await create_timer(0.5).timeout
    check(scene.send_chat("hola mundo\n" + "x".repeat(200)), "C: envia un mensaje largo con salto de linea")
    check(await wait_for(func(): return not chat_entry("hola mundo").is_empty(), 6.0), "C: el anfitrion devuelve el mensaje saneado")
    var long_t: String = str(chat_entry("hola mundo").get("text", ""))
    check(long_t.length() == 140 and long_t.find("\n") < 0 and long_t.begins_with("hola mundo x"), "C: el mensaje llega limitado a 140 caracteres (%d)" % long_t.length())
    await create_timer(0.7).timeout
    scene.rpc_id(1, "c2s_chat", "all", "   ")
    await create_timer(1.0).timeout
    scene.rpc_id(1, "c2s_chat", "all", "spam_uno")
    scene.rpc_id(1, "c2s_chat", "all", "spam_dos")
    check(await wait_for(func(): return has_chat("spam_uno", "all"), 5.0), "C: recibe el primer mensaje rapido")
    await create_timer(0.5).timeout
    check(not has_chat("spam_dos", "all"), "C: el segundo mensaje rapido se descarta (limite de frecuencia)")
    clear_msg()
    check(not scene.send_chat("/g hola grupo"), "C: /g sin grupo se rechaza en local")
    check(has_msg("No estás en un grupo"), "C: aviso de que no hay grupo")
    scene.rpc_id(1, "c2s_chat", "group", "intruso")
    await create_timer(0.5).timeout
    check(not has_chat("intruso") and not has_chat("hola grupo"), "C: el anfitrion ignora mensajes de grupo sin grupo")
    check(await wait_for(func(): return not scene.group_pending_invite().is_empty(), 10.0), "C: recibe invitacion de grupo del anfitrion")
    var inv: Dictionary = scene.group_pending_invite()
    check(int(inv.get("from", 0)) == 1 and str(inv.get("name", "")) == "Host" and has_msg("Invitación de grupo"), "C: invitacion identificada y avisada (%s)" % str(inv))
    scene.toggle_group_window()
    await process_frame
    check(scene.group_win.visible, "C: P abre la ventana de grupo")
    var ar: Rect2 = scene.group_win.action_rect("accept")
    check(ar.size.x > 10.0, "C: boton Aceptar visible en la ventana de grupo")
    scene.group_win.on_press(ar.get_center())
    await process_frame
    check(await wait_for(func(): return scene.my_group_members().size() == 2, 8.0), "C: aceptar la invitacion crea el grupo de 2")
    var gm: Array = scene.my_group_members()
    var host_is_leader := false
    var self_in_group := false
    for m in gm:
        if int(m["pid"]) == 1 and bool(m["leader"]) and str(m["name"]) == "Host":
            host_is_leader = true
        if int(m["pid"]) == me and str(m["name"]) == "Cliente":
            self_in_group = true
    check(host_is_leader and self_in_group, "C: grupo con anfitrion lider y cliente (%s)" % str(gm))
    var gps: Array = scene.group_players()
    check(gps.size() == 1 and int(gps[0]["pid"]) == 1 and str(gps[0]["status"]) == "same", "C: lista de jugadores con el anfitrion en tu grupo (%s)" % str(gps))
    scene.group_win.on_press(scene.group_win.action_rect("close").get_center())
    await process_frame
    check(not scene.group_win.visible, "C: Cerrar cierra la ventana de grupo")
    clear_msg()
    check(scene.send_chat("/g secreto de grupo"), "C: envia un mensaje al chat de grupo")
    check(await wait_for(func(): return has_chat("secreto de grupo", "group"), 6.0), "C: el chat de grupo vuelve del anfitrion")
    check(not has_chat("secreto de grupo", "all"), "C: el chat de grupo no va al canal global")
    check(await wait_for(func(): return has_chat("respuesta de grupo", "group"), 8.0), "C: recibe la respuesta de grupo del anfitrion")
    clear_msg()
    scene.group_do("leave")
    check(await wait_for(func(): return scene.my_group_members().is_empty(), 8.0), "C: salir del grupo lo disuelve")
    check(has_msg("Has salido del grupo") or has_msg("disuelto"), "C: aviso al salir del grupo")
    check(await wait_for(func(): return not scene.group_pending_invite().is_empty(), 10.0), "C: recibe la segunda invitacion")
    scene.group_do("accept")
    check(await wait_for(func(): return scene.my_group_members().size() == 2, 8.0), "C: acepta la segunda invitacion")
    clear_msg()
    check(await wait_for(func(): return scene.my_group_members().is_empty() and has_msg("El grupo se ha disuelto"), 10.0), "C: el anfitrion sale y el grupo se disuelve")
    var gps2: Array = scene.group_players()
    check(gps2.size() == 1 and str(gps2[0]["status"]) == "free", "C: el anfitrion vuelve a estar sin grupo (%s)" % str(gps2))

    # --- FASE N: comercio seguro entre jugadores (Fase 5) ---
    await create_timer(0.5).timeout
    while combat.free_slots() < 3 and combat.stack_count("espada_hierro") > 0 and combat.remove_item("espada_hierro", 1):
        pass
    combat.recalc()
    clear_msg()
    var client_gold_n0: int = combat.aureus
    var client_daga_n0: int = combat.stack_count("daga")
    check(scene.nearest_trade_player() == 1, "C: el anfitrion es el jugador mas cercano para comerciar (%s)" % str(scene.trade_players_near()))
    scene.trade_do("request", {"target": 1})
    check(await wait_for(func(): return has_msg("Oferta de intercambio enviada"), 5.0), "C: aviso de oferta de intercambio enviada")
    check(await wait_for(func(): return str(scene.trade_state().get("state", "")) == "invite" or str(scene.trade_state().get("state", "")) == "open", 8.0), "C: el anfitrion recibe la peticion de comercio")
    check(await wait_for(func(): return str(scene.trade_state().get("state", "")) == "open" and int(scene.trade_state().get("other_pid", 0)) == 1, 8.0), "C: intercambio abierto con el anfitrion")
    check(scene.trade_win.visible, "C: la ventana de comercio se abre al iniciar el intercambio")
    scene.trade_do("offer_gold", {"delta": 10})
    check(await wait_for(func(): return int((scene.trade_state().get("my_offer", {}) as Dictionary).get("gold", 0)) == 10, 5.0), "C: ofrece 10 Aureus")
    clear_msg()
    scene.rpc_id(1, "c2s_trade", "offer_item", {"item_id": "espada_acero", "delta": 1})
    scene.rpc_id(1, "c2s_trade", "offer_gold", {"delta": 100000})
    check(await wait_for(func(): return has_msg("No tienes ese objeto") and has_msg("No tienes Aureus suficientes"), 5.0), "C: el anfitrion rechaza un objeto no poseido y un exceso de Aureus")
    var st_c: Dictionary = scene.trade_state()
    check(int((st_c.get("my_offer", {}) as Dictionary).get("gold", 0)) == 10 and not ((st_c.get("my_offer", {}) as Dictionary).get("items", {}) as Dictionary).has("espada_acero"), "C: la oferta local sigue siendo 10 Aureus sin objetos")
    check(await wait_for(func(): return int(((scene.trade_state().get("their_offer", {}) as Dictionary).get("items", {}) as Dictionary).get("daga", 0)) == 1, 10.0), "C: recibe la oferta de 1 daga del anfitrion")
    check(await wait_for(func(): return bool(scene.trade_state().get("their_confirm", false)), 10.0), "C: ve la confirmacion del anfitrion")
    await create_timer(0.4).timeout
    scene.trade_do("confirm", {"value": true})
    clear_msg()
    check(await wait_for(func(): return str(scene.trade_state().get("state", "")) == "none" and has_msg("Intercambio cancelado"), 8.0), "C: el intercambio se cancela al faltar lo ofrecido")
    await create_timer(0.3).timeout
    check(combat.aureus == client_gold_n0 and combat.stack_count("daga") == client_daga_n0 and not scene.trade_win.visible, "C: sin cambios de monedero ni mochila tras la cancelacion")
    scene.trade_do("request", {"target": 1})
    check(await wait_for(func(): return str(scene.trade_state().get("state", "")) == "open" and scene.trade_win.visible, 10.0), "C: segundo intercambio abierto")
    scene.trade_do("offer_gold", {"delta": 10})
    check(await wait_for(func(): return int(((scene.trade_state().get("their_offer", {}) as Dictionary).get("items", {}) as Dictionary).get("daga", 0)) == 1, 10.0), "C: recibe de nuevo la oferta de 1 daga")
    check(await wait_for(func(): return int((scene.trade_state().get("my_offer", {}) as Dictionary).get("gold", 0)) == 10 and bool(scene.trade_state().get("their_confirm", false)), 10.0), "C: el anfitrion confirma")
    scene.trade_do("confirm", {"value": true})
    clear_msg()
    check(await wait_for(func(): return has_msg("Intercambio completado") and combat.stack_count("daga") == client_daga_n0 + 1 and combat.aureus == client_gold_n0 - 10, 10.0), "C: intercambio completado: +1 daga, -10 Aureus (saldo %d)" % combat.aureus)
    await create_timer(0.4).timeout
    check(str(scene.trade_state().get("state", "")) == "none" and not scene.trade_win.visible, "C: ventana y comercio cerrados al completar")

    # --- FASE O: cuenta de cliente en el anfitrion (Fase A: PBKDF2 y mensaje generico) ---
    var cw_final: int = combat.aureus
    var cdaga_final: int = combat.stack_count("daga")
    clear_msg()
    scene.rpc_id(1, "c2s_auth_login", "cliente_red", "mala_clave", scene.game_version(), "Cliente")
    check(await wait_for(func(): return has_msg("Cuenta rechazada") and has_msg("Cuenta o contraseña incorrectas"), 8.0), "C: el anfitrion rechaza una contrasena incorrecta con mensaje generico")
    check(scene.account_state == "denied" and combat.level == 2 and combat.xp == 17 and combat.aureus == cw_final, "C: el rechazo no altera el personaje local")
    await create_timer(0.5).timeout
    scene.rpc_id(1, "c2s_chat", "all", "clave_mala_lista")
    await create_timer(0.5).timeout
    clear_msg()
    scene.rpc_id(1, "c2s_auth_login", "cliente_red", "secreto_123", scene.game_version(), "Cliente")
    check(await wait_for(func(): return scene.account_state == "ok" and has_msg("Sesión iniciada"), 8.0), "C: reingreso con la clave correcta carga el perfil guardado")
    check(combat.level == 2 and combat.xp == 17 and combat.aureus == cw_final and scene.quests.status("caza_grendar") == "done", "C: perfil recargado desde SQLite del anfitrion (nivel 2, 17 XP, %d Aureus, mision hecha)" % combat.aureus)
    check(combat.stack_count("daga") == cdaga_final and combat.stack_count("daga") >= 1 and combat.item_name("daga") != "Ninguno", "C: mochila recargada (daga x%d)" % combat.stack_count("daga"))
    await create_timer(0.5).timeout
    scene.rpc_id(1, "c2s_chat", "all", "relogin_listo")
    await create_timer(1.0).timeout
    return fails == 0
