extends SceneTree
# Prueba multijugador de 2 procesos (anfitrion + cliente):
# propiedad del botin, rechazo de peticiones protegidas, recogida validada por el servidor,
# sin duplicados, Aureus por ledger, rollback con mochila llena, TOMAR TODO, muerte y
# reaparicion validadas por el servidor, muerte del anfitrion visible, sincronizacion final
# y Fase 3 (misiones, recompensa y tienda de NPC validadas por el anfitrion).
# Ejecutar (copiar antes a game/_test_net.gd):
#   TEST_ROLE=host   Godot --headless --path game --script res://_test_net.gd -- --host --name Host
#   TEST_ROLE=client Godot --headless --path game --script res://_test_net.gd -- --join 127.0.0.1 --name Cliente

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

func hwal(cp: int) -> Dictionary:
    return scene.peer_vitals.get(cp, {}).get("wallet", {})

func _initialize() -> void:
    preload("res://save_game.gd").disabled = true
    scene = load("res://preview.tscn").instantiate()
    root.add_child(scene)
    for i in 8:
        await process_frame
    var role: String = OS.get_environment("TEST_ROLE")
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
    check(await wait_for(func(): return scene.peer_vitals.has(cp) and bool(scene.peer_vitals[cp]["stats_ready"]), 10.0), "H: estadisticas del cliente recibidas")
    check(await wait_for(func(): return scene.net_states.has(cp) and not scene.net_states[cp].is_empty(), 5.0), "H: posicion del cliente recibida")
    print("HOST: stats cliente hp_max=", scene.peer_vitals[cp]["hp_max"], " atk=", scene.peer_vitals[cp]["atk"])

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
    await create_timer(1.8).timeout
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
    await create_timer(0.4).timeout
    var r2: Dictionary = life.hit_creature(c2["node"].position, 3.0, 6.0, 1)
    check(bool(r2.get("hit", false)), "H: anfitrion golpea a lobo_2")
    check(await wait_for(func(): return str(c2["state"]) == "DEAD", 14.0), "H: lobo_2 derrotado por el cliente")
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
    while tc < 12.0 and bag_by_uid("goblin_2") != "":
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
    check(await wait_for(func(): return scene.net_states.has(cp) and Vector2(scene.net_states[cp]["pos"].x - tor.x, scene.net_states[cp]["pos"].z - tor.z).length() < 4.0, 9.0), "H: cliente junto a Torvald")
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
    check(await wait_for(func(): return int(hwal(cp).get("balance", -1)) == w0 + 49 and int(hwal(cp).get("earned", -1)) == e0 + 67 and int(scene.remote_bags.get(cp, {}).get("daga", 0)) == 0, 6.0), "H: venta del cliente abonada (+7 Aureus, saldo %d, espejo de mochila sin daga)" % int(hwal(cp).get("balance", -1)))
    check(await wait_for(func(): return scene.net_states.has(cp) and Vector2(scene.net_states[cp]["pos"].x - tor.x, scene.net_states[cp]["pos"].z - tor.z).length() > 6.0, 9.0), "H: el cliente termina sus comprobaciones y se aleja")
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
    return fails == 0

# ======================= CLIENTE =======================

func run_client() -> bool:
    var life = scene.life
    var combat = scene.combat
    var me: int = scene.local_actor_id()
    check(scene.net_mode == "join" and life.server_driven, "C: modo cliente con estado autoritativo del servidor")
    check(me > 1, "C: id de cliente (%d)" % me)
    check(await wait_for(func(): return scene.remote_actors.has(1), 25.0), "C: anfitrion visible")
    check(await wait_for(func(): return life.creatures.size() == 7, 5.0), "C: criaturas recibidas")

    # --- FASE A ---
    check(await wait_for(func(): return bag_by_uid("goblin_1") != "", 14.0), "C: bolsa de goblin_1 sincronizada")
    var bagA: String = bag_by_uid("goblin_1")
    var bag: Dictionary = life.bag_by_id(bagA)
    check(int(bag["owner"]) == 1 and life.can_take(bagA, me) == "protected", "C: botin protegido para el cliente")
    scene.point = Vector3(bag["pos"].x + 0.6, bag["pos"].y, bag["pos"].z + 0.4)
    scene.refresh(0.0)
    await create_timer(0.35).timeout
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
    var c2pos: Vector3 = c2["node"].position
    scene.point = Vector3(c2pos.x + 0.7, c2pos.y, c2pos.z + 0.4)
    scene.refresh(0.0)
    await create_timer(0.35).timeout
    var tries := 0
    while bool(c2["alive"]) and tries < 30:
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
    scene.point = Vector3(bagBd["pos"].x + 0.6, bagBd["pos"].y, bagBd["pos"].z + 0.4)
    scene.refresh(0.0)
    await create_timer(0.35).timeout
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
    scene.point = Vector3(bagCd["pos"].x + 0.6, bagCd["pos"].y, bagCd["pos"].z + 0.4)
    scene.refresh(0.0)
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
    scene.point = stand
    scene.overview = false
    scene.refresh(0.0)
    await create_timer(0.6).timeout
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
    scene.point = Vector3(0.0, 0.0, 22.0)
    scene.overview = false
    scene.refresh(0.0)
    check(await wait_for(func(): return combat.level == 2 and combat.xp == 17, 12.0), "C: sube a nivel 2 con 17 XP segun el anfitrion (%d, %d XP)" % [combat.level, combat.xp])
    check(is_equal_approx(combat.hp_max, hmax_c + 10.0) and is_equal_approx(combat.atk, atk_c + 1.0) and is_equal_approx(combat.def, def_c + 1.0), "C: nivel 2 aplicado en local (+10 PV, +1 ataque, +1 defensa)")
    check(scene.levelup_win.visible and scene.levelup_win.level == 2, "C: ventana de subida de nivel abierta")
    check(has_msg("Subes a nivel 2"), "C: aviso de subida de nivel")
    scene._close_level_up()
    await create_timer(2.0).timeout
    return fails == 0
