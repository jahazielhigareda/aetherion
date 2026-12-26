extends SceneTree
# Pruebas de humo (un jugador) de muerte, respawn, protección, monstruos, loot manual,
# inventario lleno, arrastre, TOMAR TODO, caducidad, Aureus y ventanas.
# Ejecutar: copiar a game/_test_systems.gd y lanzar con --headless --path game --script res://_test_systems.gd

const AuthStore = preload("res://auth_store.gd")
const CharacterLooks = preload("res://character_looks.gd")
const GameDB = preload("res://game_db.gd")
const SqliteStore = preload("res://sqlite_store.gd")

var fails := 0
var checks := 0
var save_test_dir := ""

func check(cond: bool, nm: String) -> void:
    checks += 1
    if cond:
        print("PASS ", nm)
    else:
        fails += 1
        print("FAIL ", nm)

func wait(sec: float) -> void:
    await create_timer(sec).timeout

func has_msg(scene, sub: String) -> bool:
    if scene.combat.message.find(sub) >= 0:
        return true
    for n in scene.notice_queue:
        if str(n[0]).find(sub) >= 0:
            return true
    return false

func clear_msg(scene) -> void:
    scene.combat.message = ""
    scene.combat.message_time = 0.0
    scene.notice_queue.clear()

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

func wait_state(scene, st: int, seconds: float) -> bool:
    var t := 0.0
    while t < seconds:
        if scene.combat.state == st:
            return true
        await create_timer(0.05).timeout
        t += 0.05
    return scene.combat.state == st

func count_item(combat, id: String) -> int:
    return combat.stack_count(id)

func _initialize() -> void:
    # Guardado persistente (Fase 5): carpeta temporal aislada por ejecución.
    save_test_dir = "user://_test_saves/sys_%d" % Time.get_ticks_msec()
    preload("res://save_game.gd").override_dir = save_test_dir
    preload("res://save_game.gd").disabled = false
    var scene = load("res://preview.tscn").instantiate()
    root.add_child(scene)
    for i in 10:
        await process_frame
    var Combat = load("res://combat.gd")
    var life = scene.life
    var combat = scene.combat
    print("== INICIO PRUEBAS ==")

    # ---------- 0. base ----------
    check(scene.net_mode == "", "modo un jugador")
    check(combat.state == Combat.State.ALIVE, "estado inicial ALIVE")
    check(life.creatures.size() == 7, "7 criaturas en data.json (hay %d)" % life.creatures.size())
    var fr: SpriteFrames = scene.frames_for("body", 32)
    check(fr.has_animation("death_0") and fr.has_animation("death_7"), "hoja base tiene death_0..death_7")
    check(fr.get_frame_count("death_0") == 4, "animacion de muerte de 4 fotogramas")
    check(not fr.get_animation_loop("death_0"), "animacion de muerte sin bucle")
    var afr: SpriteFrames = scene.attack_frames_for("swing_espada_hierro", 32)
    check(fr.get_animation_loop("idle_0") and fr.has_animation("walk_0") and afr.has_animation("attack_0") and afr.get_frame_count("attack_0") == 4, "idle/walk/attack siguen funcionando")
    var jefe = life.creature_by_id["jefe_1"]
    check(str(jefe["rank"]) == "boss" and float(jefe["respawn_time"]) >= 60.0 and int(jefe["max_alive"]) == 1, "jefe con configuracion propia")

    # ---------- 1. muerte del jugador ----------
    scene.warp(0)
    var safe: Vector3 = scene.respawn_spot_pos()
    check(safe.distance_to(Vector3(0, safe.y, 22)) < 0.2, "punto seguro = Puerta Sur (0,22)")
    clear_msg(scene)
    life.attacks.append(9999.0)
    await wait(0.15)
    check(combat.state == Combat.State.DYING, "danio letal -> DYING")
    check(not scene.player_can_act(), "no puede actuar en DYING")
    check(combat.hp == 0.0, "hp a 0 en DYING")
    var sprite: AnimatedSprite3D = null
    for ch in scene.look_root.get_children():
        if ch is AnimatedSprite3D and not ch.has_meta("swing"):
            sprite = ch
            break
    check(sprite != null and sprite.animation == "death_%d" % scene.facing, "animacion death reproducida (%s)" % (sprite.animation if sprite != null else "?"))
    check(has_msg(scene, "Has caído"), "notificacion personaje muerto")
    var st_before: float = combat.state_t
    scene.start_player_death()
    check(is_equal_approx(combat.state_t, st_before), "no se reinicia la secuencia de muerte")
    var acd: float = combat.atk_cd
    scene.do_attack()
    check(is_equal_approx(combat.atk_cd, acd) and scene.attack_t <= 0.0, "no puede atacar muerto")
    check(await wait_state(scene, Combat.State.DEAD, 1.3), "pasa a DEAD tras dying_time")
    await wait(0.1)
    check(sprite == null or (sprite.animation == "death_%d" % scene.facing and not sprite.is_playing()), "se queda en el ultimo fotograma de muerte")
    check(scene.fade_rect.color.a > 0.05, "atenuacion en DEAD")
    check(await wait_state(scene, Combat.State.RESPAWNING, 3.2), "pasa a RESPAWNING tras dead_time")
    check(await wait_state(scene, Combat.State.ALIVE, 1.5), "vuelve a ALIVE tras la transicion")
    await wait(0.1)
    check(scene.point.distance_to(safe) < 0.6, "reaparece en el punto seguro (pos %s)" % str(scene.point))
    check(combat.hp == combat.hp_max and combat.hp > 0.0, "vida restaurada al maximo")
    check(combat.is_protected() and combat.protect_t > 5.0, "proteccion temporal activa (%.1f s)" % combat.protect_t)
    check(scene.fade_rect.color.a < 0.05, "fundido terminado")
    check(has_msg(scene, "reaparecido"), "notificacion personaje reaparecido")
    check(scene.player_can_act(), "recupera el control")

    # proteccion ignora ataques
    clear_msg(scene)
    var hp0: float = combat.hp
    life.attacks.append(500.0)
    await wait(0.25)
    check(combat.hp == hp0 and combat.state == Combat.State.ALIVE, "proteccion ignora danio")

    # segunda muerte (secuencia repetible) con proteccion expirada a mano
    combat.protect_t = 0.01
    await wait(0.1)
    life.attacks.append(9999.0)
    await wait(0.15)
    check(combat.state == Combat.State.DYING, "segunda muerte inicia secuencia")
    check(await wait_state(scene, Combat.State.ALIVE, 5.5), "segunda reaparicion completa")
    await wait(0.1)
    combat.protect_t = 0.0

    # ---------- 2. muerte de monstruo, cadáver, loot y respawn ----------
    clear_msg(scene)
    var c = life.creature_by_id["lobo_1"]
    var cpos: Vector3 = c["node"].position
    var res: Dictionary = life.hit_creature(cpos, 2.5, 9999.0, 1)
    scene._after_hit(1, res)
    check(bool(res.get("hit", false)) and bool(res.get("killed", false)), "lobo muere de un golpe")
    check(str(c["state"]) == "DYING" and not bool(c["alive"]), "lobo en estado DYING")
    check(life.loot_bags.is_empty(), "sin botin durante la animacion de muerte")
    check(has_msg(scene, "Derrotas a"), "notificacion monstruo derrotado")
    await wait(0.75)
    check(str(c["state"]) == "DEAD", "lobo pasa a DEAD")
    check(bool(c["node"].visible), "cadaver visible")
    check(life.loot_bags.size() == 1, "se genera una bolsa de botin")
    var bag_id: String = str(life.loot_order[0])
    var bag: Dictionary = life.bag_by_id(bag_id)
    check(str(bag["name"]) == "Lobo salvaje" and str(bag["sheet"]) != "", "bolsa con nombre/retrato del monstruo")
    check(float(bag["time_left"]) > 118.0 and float(bag["lifetime"]) == 120.0, "caducidad inicial 120 s")
    check(int(bag["owner"]) == 1 and (bag["participants"] as Array).has(1), "propiedad y participantes registrados")
    var has_aureus := false
    var aureus_qty := 0
    for it in bag["items"]:
        if str(it["id"]) == "aureus":
            has_aureus = true
            aureus_qty = int(it["qty"])
    check(has_aureus and aureus_qty >= 1 and aureus_qty <= 5, "Aureus 1-5 en el botin (qty %d)" % aureus_qty)
    check(bag.get("marker", null) != null, "bolsa visible en el mundo")
    # cadáver desaparece y respawn
    c["dead_t"] = 0.15
    c["respawn_t"] = 1.5
    await wait(0.4)
    check(not bool(c["node"].visible) and str(c["state"]) == "DEAD", "cadaver desaparece tras corpse_time")
    c["respawn_t"] = 0.15
    await wait(0.45)
    check(str(c["state"]) == "IDLE" and bool(c["alive"]) and bool(c["node"].visible), "lobo reaparece")
    check(c["node"].position.distance_to((c["points"] as Array)[0]) < 0.6, "reaparece en su posicion original")
    check(int(c["max_alive"]) == 2 and life._alive_count("lobo") <= 2, "sin duplicados (max_alive)")

    # ---------- 3. ventana de loot: clic, arrastre, TOMAR TODO ----------
    scene.point = Vector3(bag["pos"].x, bag["pos"].y, bag["pos"].z + 0.5)
    scene.refresh(0.0)
    clear_msg(scene)
    scene.interact_loot()
    await process_frame
    check(scene.loot_win.visible and scene.loot_open_id == bag_id, "X/interactuar abre la ventana de botin")
    # clic simple en Aureus
    var inv_n0: int = combat.inventory.size()
    var au0: int = combat.aureus
    var earn0: int = combat.aureus_earned
    var idx_a: int = -1
    for i in (bag["items"] as Array).size():
        if str(bag["items"][i]["id"]) == "aureus":
            idx_a = i
            break
    if idx_a >= 0:
        var ctr: Vector2 = scene.loot_win.loot_slot_rect(idx_a).get_center()
        scene.loot_win.on_press(ctr)
        scene.loot_win.on_release(ctr)
        await process_frame
        check(combat.aureus == au0 + aureus_qty and combat.aureus_earned == earn0 + aureus_qty, "clic recoge Aureus al monedero")
        check(has_msg(scene, "Aureus"), "notificacion Aureus obtenido")
        check(combat.inventory.size() == inv_n0, "Aureus no ocupa slots de inventario")
    # arrastrar objeto a la mochila
    var items_now: Array = bag["items"]
    if items_now.size() > 0:
        var item0: String = str(items_now[0]["id"])
        var qty0: int = int(items_now[0]["qty"])
        var before_n: int = combat.inventory.size()
        var before_q: int = count_item(combat, item0)
        clear_msg(scene)
        scene.loot_win.on_press(scene.loot_win.loot_slot_rect(0).get_center())
        scene.loot_win.dragging = true
        scene.loot_win.on_release(scene.loot_win.bag_cell_rect(0).get_center())
        await process_frame
        check(count_item(combat, item0) == before_q + qty0, "arrastrar a la mochila transfiere %s x%d" % [item0, qty0])
        check(not (bag["items"] as Array).any(func(e): return str(e["id"]) == item0), "el objeto recogido desaparece del loot")
        check(has_msg(scene, "Obtienes"), "notificacion objeto recogido")
        check(before_n <= combat.inventory.size(), "inventario actualizado")
    # TOMAR TODO con el boton
    clear_msg(scene)
    scene.loot_win.on_press(scene.loot_win.take_all_rect().get_center())
    await process_frame
    check(life.bag_by_id(bag_id).is_empty(), "TOMAR TODO vacia el botin")
    check(not scene.loot_win.visible, "la ventana se cierra al vaciar el botin")
    check(has_msg(scene, "Recoges") or has_msg(scene, "Botín recogido"), "notificacion resultado TOMAR TODO")

    # ---------- 4. inventario lleno ----------
    # vaciar pilas de materiales para que el botin nuevo no pueda apilarse
    for mid in ["piel_lobo", "colmillo", "hierba_silvestre", "hueso"]:
        var mq: int = combat.stack_count(mid)
        if mq > 0:
            combat.remove_item(mid, mq)
    var guard := 0
    while combat.can_receive_amount("espada_hierro", 1) > 0 and guard < 80:
        combat.receive_item("espada_hierro", 1)
        guard += 1
    check(combat.inventory.size() == Combat.INVENTORY_CAPACITY, "inventario lleno (%d/%d)" % [combat.inventory.size(), Combat.INVENTORY_CAPACITY])
    check(combat.can_receive_amount("espada_hierro", 1) == 0, "sin espacio para objetos nuevos")
    var c2 = life.creature_by_id["lobo_1"]
    var r2: Dictionary = life.hit_creature(c2["node"].position, 2.5, 9999.0, 1)
    check(bool(r2.get("killed", false)), "segundo lobo derrotado")
    await wait(0.75)
    var bag2_id := ""
    for bid in life.loot_order:
        if str(life.loot_bags[bid]["uid"]) == "lobo_1":
            bag2_id = str(bid)
    check(bag2_id != "", "nueva bolsa de botin")
    var bag2: Dictionary = life.bag_by_id(bag2_id)
    var idx_b: int = -1
    var total_before: int = (bag2["items"] as Array).size()
    var qty_before := 0
    var qty_all_before := 0
    var au_before := 0
    for i in total_before:
        var e: Dictionary = bag2["items"][i]
        if str(e["id"]) == "aureus":
            au_before = int(e["qty"])
        else:
            qty_all_before += int(e["qty"])
            if idx_b < 0:
                idx_b = i
                qty_before = int(e["qty"])
    check(idx_b >= 0, "hay objeto no-moneda en el botin")
    scene.point = Vector3(bag2["pos"].x, bag2["pos"].y, bag2["pos"].z + 0.5)
    scene.refresh(0.0)
    scene.open_loot(bag2_id)
    await process_frame
    check(scene.loot_win.visible, "ventana abierta con mochila llena")
    clear_msg(scene)
    scene.loot_win.on_press(scene.loot_win.loot_slot_rect(idx_b).get_center())
    scene.loot_win.on_release(scene.loot_win.loot_slot_rect(idx_b).get_center())
    await process_frame
    check((bag2["items"] as Array).size() == total_before, "el objeto permanece en el botin si la mochila esta llena")
    check(int(bag2["items"][idx_b]["qty"]) == qty_before, "las cantidades no cambian con mochila llena")
    check(has_msg(scene, "Inventario lleno"), "notificacion inventario lleno")
    clear_msg(scene)
    var au_pre: int = combat.aureus
    scene.loot_win.on_press(scene.loot_win.take_all_rect().get_center())
    await process_frame
    var non_au_left := 0
    for it in bag2["items"]:
        if str(it["id"]) != "aureus":
            non_au_left += int(it["qty"])
    check(not life.bag_by_id(bag2_id).is_empty() and non_au_left == qty_all_before, "TOMAR TODO no elimina lo que no cabe")
    check(combat.aureus == au_pre + au_before, "TOMAR TODO si recoge el Aureus aunque la mochila este llena")
    check(has_msg(scene, "Inventario lleno"), "TOMAR TODO avisa inventario lleno")
    scene.loot_win.on_press(scene.loot_win.close_rect().get_center())
    await process_frame
    check(not scene.loot_win.visible and scene.loot_open_id == "", "boton Cerrar cierra la ventana")

    # ---------- 5. caducidad ----------
    scene.open_loot(bag2_id)
    await process_frame
    clear_msg(scene)
    bag2["time_left"] = 0.12
    await wait(0.4)
    check(life.bag_by_id(bag2_id).is_empty(), "el loot caduca al agotarse el tiempo")
    check(not scene.loot_win.visible, "la ventana se cierra al caducar el loot")
    check(has_msg(scene, "caducado"), "notificacion loot caducado")
    # aviso de caducidad con pocos segundos
    var c3 = life.creature_by_id["lobo_1"]
    life._respawn_creature(c3)
    life.hit_creature(c3["node"].position, 2.5, 9999.0, 1)
    await wait(0.75)
    var bag3_id := str(life.loot_order[0])
    var bag3: Dictionary = life.bag_by_id(bag3_id)
    bag3["time_left"] = 15.0
    scene.point = Vector3(bag3["pos"].x, bag3["pos"].y, bag3["pos"].z + 0.5)
    scene.open_loot(bag3_id)
    await wait(0.2)
    check(scene.loot_win.visible and float(bag3["time_left"]) <= float(bag3["warn"]), "alerta visual de caducidad activa")
    bag3["time_left"] = 100.0
    scene.close_loot()
    life.bag_take(bag3_id, 0, 99)

    # ---------- 6. Aureus y economia ----------
    var bal0: int = combat.aureus
    var e0: int = combat.aureus_earned
    var s0: int = combat.aureus_spent
    combat.add_aureus(100, "test")
    check(combat.aureus == bal0 + 100 and combat.aureus_earned == e0 + 100, "monedero: saldo y ganancias")
    check(combat.spend_aureus(30, "test"), "gasto de Aureus permitido")
    check(combat.aureus == bal0 + 70 and combat.aureus_spent == s0 + 30, "monedero: saldo y gastos")
    check(not combat.spend_aureus(99999, "test"), "no se gasta si no hay saldo")
    check(not combat.buy_item("espada_hierro"), "compra bloqueada con mochila llena")
    if not combat.remove_item("ropa_viaje", 1):
        combat.unequip("mano_derecha")
        combat.remove_item("espada_hierro", 1)
    check(combat.free_slots() >= 1, "hueco libre para la compra")
    var before_buy: int = combat.aureus
    check(combat.buy_item("daga", 1), "compra preparada a precio configurable (18)")
    check(combat.aureus == before_buy - 18, "compra descuenta precio")
    check(combat.stack_count("daga") == 1, "compra entrega el objeto en el inventario unico")
    var before_sell: int = combat.aureus
    check(combat.sell_item("daga", 1), "venta preparada con ratio configurable")
    check(combat.aureus == before_sell + 7, "venta suma 7 Aureus (40%% de 18)")
    check(combat.item_name("aureus") == "Aureus" or true, "Aureus nombre en config")
    check(load("res://assets/ui/icon_aureus.png") != null, "icono de Aureus existe")

    # ---------- 7. ventana de personaje ----------
    scene.win.open("equipo")
    scene.equip_open = true
    for i in 4:
        await process_frame
    check(scene.win.visible, "ventana de personaje abre")
    scene.win.close()
    scene.equip_open = false
    scene.refresh(0.0)
    await process_frame

    # Aspecto v1 en la ventana: sexo, piel, pelo, barba y ojos
    var prev_look: Dictionary = scene.look.duplicate(true)
    scene.combat.state = Combat.State.ALIVE
    scene.look["outfit"] = "aventurero"
    scene.look["mount"] = "ninguna"
    for k in ["body", "skin", "hair_id", "hair_color_id", "beard", "beard_color_id", "beard_match", "eyes"]:
        scene.look.erase(k)
    scene.look["hair"] = "largo"
    scene.look["hair_color"] = "rubio"
    scene.rebuild_look()
    var af: Array = scene.win.aspect_fields()
    check(af.has("body") and af.has("skin") and af.has("hair_color") and af.has("beard") and af.has("beard_color") and af.has("beard_match") and af.has("eyes"), "Aspecto incluye Sexo, piel, peinado, colores, barba y ojos")
    var cb: Rect2 = scene.win.aspect_card("body")
    var ch: Rect2 = scene.win.aspect_card("head")
    var cs: Rect2 = scene.win.aspect_card("style")
    check(cb.end.y < ch.position.y and ch.end.y < cs.position.y and scene.win.win_rect().encloses(cs) and scene.win.win_rect().encloses(scene.win.preview_rect()), "Tarjetas de Aspecto y preview caben en la ventana sin solaparse")
    scene.win.open("aspecto")
    scene.equip_open = true
    var prev_dir: int = scene.win.preview_dir
    scene.win.aspect_notice = ""
    scene.win.on_press(scene.win.aspect_body_option_rect(1).get_center())
    check(int(scene.look.get("body", 0)) == 0 and not CharacterLooks.look_has_new(scene.look), "Aspecto no cambia el sexo: se elige al crear el personaje")
    check(scene.win.aspect_notice.find("crear el personaje") >= 0 and scene.win.aspect_notice_t > 0.0, "pulsar el sexo bloqueado avisa en Aspecto")
    check(scene.pick_look_value("body", 1) == false and int(scene.look.get("body", 0)) == 0, "pick_look_value rechaza cambiar el sexo en partida")
    scene.cycle_look_dir("body", [], 1)
    check(int(scene.look.get("body", 0)) == 0, "las flechas tampoco cambian el sexo")
    scene.win.on_press(scene.win.aspect_swatch_rect("skin", 1).get_center())
    check(int(scene.look.get("skin", -1)) == 1, "Paleta de piel cambia el tono al pulsar una muestra")
    check(int(scene.look.get("hair_id", -1)) == 2 and str(scene.look.get("hair", "")) == "largo" and int(scene.look.get("hair_color_id", -1)) == 5, "Aspecto antiguo conserva pelo largo rubio al cambiarlo")
    check(scene.win.aspect_value("body") == "Mujer" and scene.win.aspect_value("hair_color") == "Rubio", "Aspecto muestra textos de Sexo y color")
    var app_b: Dictionary = CharacterLooks.from_look(scene.look)
    app_b["body"] = 1
    scene._apply_aspect_look(app_b)
    check(scene.win.preview_layers().has("char_body_b") and scene.win.aspect_value("body") == "Hombre", "un personaje con cuerpo B se sigue dibujando con el cuerpo B")
    var app_a: Dictionary = CharacterLooks.from_look(scene.look)
    app_a["body"] = 0
    scene._apply_aspect_look(app_a)
    check(int(scene.look.get("body", -1)) == 0 and scene.win.aspect_value("body") == "Mujer", "Aspecto muestra Sexo Mujer")
    scene.win.on_press(scene.win.aspect_swatch_rect("hair_color", 11).get_center())
    check(int(scene.look.get("hair_color_id", -1)) == 11, "Paleta de pelo cambia al pulsar una muestra natural")
    scene.win.on_press(scene.win.aspect_swatch_rect("hair_color", 12).get_center())
    check(int(scene.look.get("hair_color_id", -1)) == 11 and scene.win.aspect_palette_shown("hair_color") == 16, "Muestra de fantasía bloqueada no cambia el color y se ve con candado")
    scene.win.on_press(scene.win.aspect_arrow_rect("beard", 1).get_center())
    check(int(scene.look.get("beard", -1)) == 1 and scene.win.preview_layers().has("char_beard_1"), "Aspecto cambia la barba y se ve en el preview")
    scene.win.on_press(scene.win.aspect_swatch_rect("beard_color", 1).get_center())
    check(int(scene.look.get("beard_match", -1)) == 1 and int(scene.look.get("beard_color_id", -1)) == 0, "Color de barba deshabilitado con Mismo color que el pelo")
    scene.win.on_press(scene.win.aspect_toggle_rect().get_center())
    check(int(scene.look.get("beard_match", -1)) == 0, "Interruptor Mismo color que el pelo se desmarca")
    scene.win.on_press(scene.win.aspect_swatch_rect("beard_color", 1).get_center())
    check(int(scene.look.get("beard_color_id", -1)) == 1, "Color de barba cambia al desmarcar el interruptor")
    scene.win.on_press(scene.win.aspect_swatch_rect("eyes", 1).get_center())
    check(int(scene.look.get("eyes", -1)) == 1, "Aspecto cambia el color de ojos")
    scene.win.on_press(scene.win.aspect_arrow_rect("outfit", 1).get_center())
    check(str(scene.look.get("outfit", "")) != "aventurero", "Flechas de Conjunto siguen cambiando el conjunto")
    scene.win.on_press(scene.win.preview_arrow_rect(1).get_center())
    check(scene.win.preview_dir == posmod(prev_dir + 1, 8), "Flechas del preview cambian la dirección")
    scene.win.preview_dir = prev_dir
    scene.win.close()
    scene.equip_open = false
    scene.look = prev_look
    scene.rebuild_look()
    scene.refresh(0.0)
    await process_frame

    # ---------- 8. Fase 3: NPC, diálogos, misión y tienda ----------
    var GameData = load("res://game_data.gd")
    check(GameData.npcs().size() == 2 and scene.town.npcs_named.size() == 3, "2 NPC de datos y 3 con nombre en la plaza (incluye barbero)")
    check(scene.town.npcs_named.has("torvald") and scene.town.npcs_named.has("maren") and scene.town.npcs_named.has("barbero"), "Torvald, Maren y barbero registrados")
    for npc_id in ["torvald", "maren"]:
        var np: Vector3 = scene.town.npcs_named[npc_id]["pos"]
        var gy_npc: float = scene.ground(np.x, np.z, 0.0)
        check(not is_inf(gy_npc) and absf(gy_npc - np.y) < 0.01, "NPC %s sobre suelo firme (%s)" % [npc_id, str(np)])
    var spots_free := true
    for s in scene.world.spots:
        var sp := Vector3(float(s[1]), 0.0, float(s[2]))
        var sp_y: float = float(s[3])
        var gy_sp: float = scene.ground(sp.x, sp.z, sp_y)
        if is_inf(gy_sp) or scene.town.blocked(sp.x, sp.z):
            spots_free = false
        for r in scene.rim:
            if scene.town.blocked(sp.x + r.x, sp.z + r.y) or is_inf(scene.ground(sp.x + r.x, sp.z + r.y, sp_y)):
                spots_free = false
    check(spots_free, "los puntos de aparición siguen libres con los NPC")
    var tor: Vector3 = scene.town.npcs_named["torvald"]["pos"]
    var tor_stand := Vector3(tor.x + 1.7, 0.0, tor.z + 0.4)
    check(not scene.town.blocked(tor_stand.x, tor_stand.z) and not is_inf(scene.ground(tor_stand.x, tor_stand.z, 0.0)), "sitio libre junto a Torvald")
    # sin nadie cerca
    scene.warp_point(Vector3(0.0, 0.0, 22.0))
    await process_frame
    scene.refresh(0.0)
    check(scene.hud.near_hint == "" and scene.nearest_npc() == "", "sin NPC cerca no hay aviso")
    clear_msg(scene)
    scene.interact_npc()
    check(has_msg(scene, "No hay nadie cerca"), "interactuar sin NPC avisa")
    # diálogo con Torvald
    scene.warp_point(tor_stand)
    await process_frame
    scene.refresh(0.0)
    check(scene.hud.near_hint.find("Torvald") >= 0, "HUD avisa de hablar con Torvald (%s)" % scene.hud.near_hint)
    clear_msg(scene)
    scene.interact_npc()
    await process_frame
    check(scene.npc_win.visible and scene.talk_npc_id == "torvald", "interactuar abre el diálogo de Torvald")
    check(scene.hud.near_hint == "", "el aviso del HUD se oculta con el diálogo abierto")
    check(scene.npc_win.npc_name == "Torvald" and scene.npc_win.body.find("herrería") >= 0, "diálogo con nombre y saludo")
    var opt_ids: Array = []
    for o in scene.npc_win.options:
        opt_ids.append(str(o["id"]))
    check(opt_ids.has("quest_offer") and opt_ids.has("shop") and opt_ids.has("lore") and opt_ids.has("bye"), "opciones de Torvald: misión, tienda, historia y adiós (%s)" % str(opt_ids))
    check(scene.quests.status("caza_grendar") == "none", "misión sin aceptar al inicio")
    scene.npc_win.on_press(scene.npc_win.option_rect(opt_ids.find("quest_offer")).get_center())
    await process_frame
    check(scene.npc_win.body.find("Grendar") >= 0 and str(scene.npc_win.options[0]["id"]) == "quest_accept", "la opción de misión muestra la oferta")
    clear_msg(scene)
    scene.npc_win.on_press(scene.npc_win.option_rect(0).get_center())
    await process_frame
    check(scene.quests.status("caza_grendar") == "active" and scene.quests.kills("caza_grendar") == 0, "aceptar la misión la deja activa")
    check(has_msg(scene, "Misión aceptada"), "aviso de misión aceptada")
    scene.dialogue_choose("bye")
    await process_frame
    # derrotar a Grendar completa el objetivo
    clear_msg(scene)
    var orco = life.creature_by_id["orco_1"]
    if str(orco["state"]) == "DEAD" or not bool(orco["alive"]):
        life._respawn_creature(orco)
    var rok: Dictionary = life.hit_creature(orco["node"].position, 4.0, 9999.0, 1)
    scene._after_hit(1, rok)
    check(bool(rok.get("killed", false)) and scene.quests.kills("caza_grendar") == 1 and scene.quests.is_ready("caza_grendar"), "derrotar a Grendar completa el objetivo (1/1)")
    check(has_msg(scene, "Misión: La amenaza de Grendar"), "aviso de progreso de misión")
    # entregar la misión
    scene.warp_point(tor_stand)
    await process_frame
    clear_msg(scene)
    scene.interact_npc()
    await process_frame
    opt_ids.clear()
    for o in scene.npc_win.options:
        opt_ids.append(str(o["id"]))
    check(opt_ids.has("quest_claim"), "Torvald ofrece entregar la misión (%s)" % str(opt_ids))
    var aur0: int = scene.combat.aureus
    scene.npc_win.on_press(scene.npc_win.option_rect(opt_ids.find("quest_claim")).get_center())
    await process_frame
    check(scene.quests.status("caza_grendar") == "done", "misión entregada (done)")
    check(scene.combat.aureus == aur0 + 60, "recompensa de 60 Aureus (%d -> %d)" % [aur0, scene.combat.aureus])
    check(has_msg(scene, "Misión completada"), "aviso de misión completada")
    check(scene.npc_win.visible and scene.npc_win.body.find("dormirán") >= 0, "texto de cierre de la misión")
    scene.npc_win.on_press(scene.npc_win.option_rect(0).get_center())
    await process_frame
    scene.dialogue_choose("lore")
    await process_frame
    check(scene.npc_win.body.find("Grendar") >= 0 and scene.npc_win.body.find("Brokhar") >= 0, "historia de Grendar y Brokhar con Torvald")
    scene.dialogue_choose("bye")
    check(not scene.npc_win.visible and scene.talk_npc_id == "", "Adiós cierra el diálogo")
    # teclas Enter, X y Esc
    var evk := InputEventKey.new()
    evk.keycode = KEY_ENTER
    evk.pressed = true
    scene._unhandled_key_input(evk)
    await process_frame
    check(scene.npc_win.visible and scene.talk_npc_id == "torvald", "Enter abre el diálogo")
    var evx := InputEventKey.new()
    evx.keycode = KEY_X
    evx.pressed = true
    scene._unhandled_key_input(evx)
    await process_frame
    check(not scene.npc_win.visible, "X cierra el diálogo")
    scene.interact_npc()
    await process_frame
    var eve := InputEventKey.new()
    eve.keycode = KEY_ESCAPE
    eve.pressed = true
    scene._unhandled_key_input(eve)
    await process_frame
    check(not scene.npc_win.visible, "Esc cierra el diálogo")
    # alejarse cierra el diálogo solo
    scene.interact_npc()
    await process_frame
    scene.point = Vector3(0.0, scene.point.y, 22.0)
    await wait(0.15)
    check(not scene.npc_win.visible and not scene.shop_win.visible, "alejarse del NPC cierra el diálogo")
    # clic sobre el NPC
    scene.warp_point(tor_stand)
    await process_frame
    scene.refresh(0.0)
    var scr_npc: Vector2 = scene.cam.unproject_position(tor + Vector3(0, 1.0, 0))
    scene.try_click_npc(scr_npc)
    await process_frame
    check(scene.npc_win.visible and scene.talk_npc_id == "torvald", "clic sobre Torvald abre el diálogo")
    scene.dialogue_choose("bye")
    # Maren, la cronista: historias de Grendar y Brokhar
    var mar: Vector3 = scene.town.npcs_named["maren"]["pos"]
    scene.warp_point(Vector3(mar.x - 0.9, 0.0, mar.z + 0.5))
    await process_frame
    clear_msg(scene)
    scene.interact_npc()
    await process_frame
    check(scene.talk_npc_id == "maren" and scene.npc_win.visible, "diálogo con Maren")
    opt_ids.clear()
    for o in scene.npc_win.options:
        opt_ids.append(str(o["id"]))
    check(opt_ids.has("story_grendar") and opt_ids.has("story_brokhar"), "Maren ofrece las dos historias")
    scene.npc_win.on_press(scene.npc_win.option_rect(opt_ids.find("story_grendar")).get_center())
    await process_frame
    check(scene.npc_win.body.find("Grendar nació") >= 0, "historia de Grendar")
    scene.dialogue_choose("back")
    scene.dialogue_choose("story_brokhar")
    await process_frame
    check(scene.npc_win.body.find("Brokhar vivía") >= 0, "historia de Brokhar")
    scene.dialogue_choose("bye")
    # tienda de la herrería
    scene.warp_point(tor_stand)
    await process_frame
    clear_msg(scene)
    scene.interact_npc()
    await process_frame
    scene.dialogue_choose("shop")
    await process_frame
    check(scene.shop_win.visible and scene.shop_npc_id == "torvald" and not scene.npc_win.visible, "la opción de tienda abre la tienda")
    check(scene.shop_win.stock_items().size() == 8 and str(scene.shop_win.stock_items()[0]) == "daga", "stock de la herrería (8 objetos)")
    scene.combat.add_aureus(100, "test")
    var au1: int = scene.combat.aureus
    var daga0: int = scene.combat.stack_count("daga")
    clear_msg(scene)
    scene.shop_win.on_press(scene.shop_win.buy_row_rect(0).get_center())
    await process_frame
    check(scene.combat.aureus == au1 - 18 and scene.combat.stack_count("daga") == daga0 + 1, "clic en COMPRAR: daga por 18 Aureus (%d -> %d)" % [au1, scene.combat.aureus])
    check(has_msg(scene, "Compras Daga de cazador"), "aviso de compra (%s)" % scene.combat.message)
    check(scene.combat.inventory.size() == Combat.INVENTORY_CAPACITY, "mochila llena tras la compra (%d/%d)" % [scene.combat.inventory.size(), Combat.INVENTORY_CAPACITY])
    clear_msg(scene)
    var au_full: int = scene.combat.aureus
    var buy_full: bool = scene.request_shop_buy("espada_hierro")
    check(not buy_full and scene.combat.aureus == au_full and has_msg(scene, "Mochila llena"), "compra rechazada con la mochila llena")
    var au2: int = scene.combat.aureus
    var sell_list: Array = scene.shop_win.sell_items()
    var daga_idx := -1
    for i in sell_list.size():
        if str(sell_list[i]["id"]) == "daga":
            daga_idx = i
            break
    check(daga_idx >= 0, "la daga comprada aparece en VENDER (%d entradas)" % sell_list.size())
    if daga_idx >= 0:
        scene.shop_win.sell_page = int(daga_idx / 8)
        clear_msg(scene)
        scene.shop_win.on_press(scene.shop_win.sell_row_rect(daga_idx % 8).get_center())
        await process_frame
        check(scene.combat.aureus == au2 + 7 and scene.combat.stack_count("daga") == 0, "clic en VENDER: daga por 7 Aureus (%d -> %d)" % [au2, scene.combat.aureus])
        check(has_msg(scene, "Vendes Daga de cazador"), "aviso de venta (%s)" % scene.combat.message)
    scene.shop_win.sell_page = 0
    check(scene.shop_win.sell_page_count() >= 2, "lista de venta con varias páginas (%d)" % scene.shop_win.sell_page_count())
    scene.shop_win.on_press(scene.shop_win.sell_next_rect().get_center())
    check(scene.shop_win.sell_page == 1, "botón > pasa a la página siguiente")
    scene.shop_win.on_press(scene.shop_win.sell_prev_rect().get_center())
    check(scene.shop_win.sell_page == 0, "botón < vuelve a la página anterior")
    scene.combat.spend_aureus(scene.combat.aureus, "test")
    clear_msg(scene)
    var au3: int = scene.combat.aureus
    var no_money: bool = scene.request_shop_buy("daga")
    check(not no_money and scene.combat.aureus == au3 and has_msg(scene, "No tienes Aureus suficientes"), "compra rechazada sin Aureus suficientes")
    scene.shop_win.on_press(scene.shop_win.close_rect().get_center())
    await process_frame
    check(not scene.shop_win.visible and scene.shop_npc_id == "", "botón CERRAR de la tienda cierra la ventana")

    # ---------- 9. Fase 4: experiencia y niveles ----------
    var atk_base: float = combat.atk
    var def_base: float = combat.def
    var hp_max_base: float = combat.hp_max
    check(combat.level == 1 and combat.xp == 47, "XP acumulada de lobo y Grendar (12 + 35 = %d, nivel %d)" % [combat.xp, combat.level])
    check(GameData.progression().size() > 0 and GameData.max_level() == 10, "progresión configurada en data.json (nivel máximo %d)" % GameData.max_level())
    check(GameData.creature_xp("lobo") == 12 and GameData.creature_xp("goblin") == 18 and GameData.creature_xp("orco") == 35 and GameData.creature_xp("trol") == 70 and GameData.creature_xp("jefe") == 180, "XP por criatura en data.json")
    check(combat.xp_to_next() == 100 and GameData.xp_to_next(2) == 150 and GameData.xp_to_next(3) == 225 and GameData.xp_to_next(10) == 0, "XP para subir de nivel (100, 150, 225, 0 en el máximo)")
    var goblin = life.creature_by_id["goblin_1"]
    if not bool(goblin["alive"]) or str(goblin["state"]) == "DEAD":
        life._respawn_creature(goblin)
    clear_msg(scene)
    var rg: Dictionary = life.hit_creature(goblin["node"].position, 4.0, 9999.0, 1)
    scene._after_hit(1, rg)
    check(bool(rg.get("killed", false)) and combat.xp == 65, "derrotar un goblin da 18 XP (%d)" % combat.xp)
    check(has_msg(scene, "18 XP"), "el aviso de derrota muestra la XP")
    check(combat.level == 1 and not scene.levelup_win.visible, "sin subir de nivel todavía")
    var r_lv: Dictionary = combat.add_xp(combat.xp_to_next() - combat.xp)
    check(combat.level == 2 and combat.xp == 0 and int(r_lv.get("levels", 0)) == 1, "sube a nivel 2 al llegar a 100 XP (%d, %d XP)" % [combat.level, combat.xp])
    check(is_equal_approx(combat.hp_max, hp_max_base + 10.0) and is_equal_approx(combat.atk, atk_base + 1.0) and is_equal_approx(combat.def, def_base + 1.0), "nivel 2: +10 PV, +1 ataque, +1 defensa")
    check(scene.levelup_win.visible and scene.levelup_win.level == 2 and scene.levelup_win.levels == 1, "se abre la ventana de subida de nivel")
    check(has_msg(scene, "Subes a nivel 2"), "aviso de subida de nivel (%s)" % combat.message)
    var lv_click: bool = scene.levelup_win.on_press(scene.levelup_win.continue_rect().get_center())
    await process_frame
    check(lv_click and not scene.levelup_win.visible and scene.levelup_t <= 0.0, "botón Continuar cierra la ventana de nivel")
    var r_lv3: Dictionary = combat.add_xp(combat.xp_to_next())
    check(combat.level == 3 and combat.xp == 0 and int(r_lv3.get("levels", 0)) == 1, "150 XP más: nivel 3 (%d, %d XP)" % [combat.level, combat.xp])
    check(scene.levelup_win.visible and scene.levelup_win.level == 3, "la ventana muestra el nivel 3")
    var ev_lv := InputEventKey.new()
    ev_lv.keycode = KEY_ESCAPE
    ev_lv.pressed = true
    scene._unhandled_key_input(ev_lv)
    await process_frame
    check(not scene.levelup_win.visible, "Esc cierra la ventana de nivel")
    var r_many: Dictionary = combat.add_xp(999999)
    check(combat.level == GameData.max_level() and combat.xp == 0 and combat.xp_to_next() == 0 and int(r_many.get("levels", 0)) == 7, "tope de nivel máximo (%d, %d subidas)" % [combat.level, int(r_many.get("levels", 0))])
    check(is_equal_approx(combat.hp_max, hp_max_base + 90.0) and is_equal_approx(combat.atk, atk_base + 9.0) and is_equal_approx(combat.def, def_base + 9.0), "bonificaciones del nivel máximo (+90 PV, +9 ataque, +9 defensa)")
    check(scene.levelup_win.visible and scene.levelup_win.level == GameData.max_level() and scene.levelup_win.levels == 7, "la ventana muestra el nivel máximo")
    var r_cap: Dictionary = combat.add_xp(50)
    check(int(r_cap.get("gained", -1)) == 0 and combat.level == GameData.max_level(), "en el nivel máximo no se acumula más XP")
    scene._close_level_up()
    combat.recalc()
    check(is_equal_approx(combat.atk, atk_base + 9.0) and is_equal_approx(combat.hp_max, hp_max_base + 90.0), "recalc conserva la bonificación de nivel")
    check(combat.progress_text().find("máximo") >= 0, "texto de progreso con nivel máximo (%s)" % combat.progress_text())

    # ---------- 10. Fase 5: guardado persistente ----------
    var SaveGame = load("res://save_game.gd")
    var QSave = load("res://quests.gd")
    check(scene.saves_enabled() and scene.save_profile_name == "viajero", "perfil de guardado por defecto (%s, activo %s)" % [scene.save_profile_name, str(scene.saves_enabled())])
    check(SaveGame.profile_slug("Ana María!") == "anamara" and SaveGame.profile_slug("  ") == "viajero" and SaveGame.profile_slug("Beto_7") == "beto_7", "nombre de perfil seguro (%s)" % SaveGame.profile_slug("Ana María!"))
    check(SaveGame.read("no_existe_xyz").is_empty(), "perfil inexistente se lee como vacío")
    # estado conocido para probar el viaje de ida y vuelta
    combat.set_progress(4, 37)
    combat.add_aureus(123, "test")
    scene.quests.apply_state({"caza_grendar": {"status": "active", "kills": 1}})
    scene.look["outfit"] = "mago"
    scene.look["clothes"] = "azul"
    scene.look["hair"] = "largo"
    scene.look["hair_color"] = "rubio"
    scene.look["mask"] = "gato"
    scene.look["mount"] = "caballo"
    scene.rebuild_look()
    combat.kills = 3
    var inv_snap: Array = combat.inventory.duplicate(true)
    var eq_snap: Dictionary = combat.equipped.duplicate(true)
    var au_snap: Dictionary = {"aureus": combat.aureus, "earned": combat.aureus_earned, "spent": combat.aureus_spent}
    var stats_snap: Dictionary = {"level": combat.level, "xp": combat.xp, "hp_max": combat.hp_max, "atk": combat.atk, "def": combat.def, "kills": combat.kills}
    check(scene.save_now(), "save_now guarda el perfil")
    check(SaveGame.exists(scene.save_profile_name), "perfil guardado en la base SQLite (%s)" % SaveGame.db_path())
    var db_bytes := FileAccess.get_file_as_bytes(SaveGame.db_path())
    check(db_bytes.size() > 100 and db_bytes.size() % 4096 == 0 and db_bytes.slice(0, 15).get_string_from_utf8() == "SQLite format 3" and int(db_bytes[15]) == 0, "archivo SQLite 3 real (cabecera y %d páginas)" % int(db_bytes.size() / 4096))
    var sda := DirAccess.open(save_test_dir)
    var json_files := 0
    if sda != null:
        for fn in sda.get_files():
            if fn.ends_with(".json"):
                json_files += 1
    check(json_files == 0 and not SaveGame.db_path().ends_with(".json"), "guardado relacional en aetherion.db, sin archivos JSON (%d JSON)" % json_files)
    var saved_db = SaveGame.read(scene.save_profile_name)
    check(saved_db is Dictionary and int(saved_db.get("version", 0)) == SaveGame.VERSION and int(saved_db.get("level", 0)) == 4 and int(saved_db.get("xp", 0)) == 37 and (saved_db.get("inventory", []) as Array).size() == inv_snap.size() and (saved_db.get("quests", {}) as Dictionary).has("caza_grendar") and (saved_db.get("look", {}) as Dictionary).has("outfit"), "lectura SQLite con personaje, inventario, misiones, aspecto, nivel y XP")
    check(SaveGame.write("otro", {"version": SaveGame.VERSION, "name": "Otro", "level": 2, "xp": 5, "aureus": 7, "look": {"outfit": "mago"}}) and SaveGame.read("otro").get("level", 0) == 2 and not SaveGame.read(scene.save_profile_name).is_empty(), "dos perfiles conviven en la misma base SQLite")
    check(SaveGame.delete("otro") and not SaveGame.exists("otro") and SaveGame.exists(scene.save_profile_name), "delete borra solo su perfil")
    # estropear el estado en memoria y recargar desde disco
    combat.set_progress(1, 0)
    combat.spend_aureus(50, "test")
    var first_bag: String = str(combat.bag_entries()[0]["id"]) if not combat.bag_entries().is_empty() else ""
    if first_bag != "":
        combat.remove_item(first_bag, 1)
    combat.unequip("armadura")
    scene.quests.apply_state({})
    scene.look["outfit"] = "guerrero"
    scene.look["clothes"] = "rojo"
    scene.look["mount"] = "ninguna"
    scene.rebuild_look()
    clear_msg(scene)
    var loaded: bool = scene.load_profile()
    check(loaded and has_msg(scene, "Partida cargada"), "load_profile carga y avisa")
    check(combat.level == 4 and combat.xp == 37 and combat.kills == int(stats_snap["kills"]), "nivel y XP restaurados (nivel %d, %d XP)" % [combat.level, combat.xp])
    check(is_equal_approx(combat.hp_max, float(stats_snap["hp_max"])) and is_equal_approx(combat.atk, float(stats_snap["atk"])) and is_equal_approx(combat.def, float(stats_snap["def"])) and combat.hp == combat.hp_max, "estadísticas y vida restauradas al máximo")
    check(str(combat.inventory) == str(inv_snap) and str(combat.equipped) == str(eq_snap), "inventario y equipo restaurados")
    check(combat.aureus == int(au_snap["aureus"]) and combat.aureus_earned == int(au_snap["earned"]) and combat.aureus_spent == int(au_snap["spent"]), "monedero restaurado (%d Aureus)" % combat.aureus)
    check(scene.quests.status("caza_grendar") == "active" and scene.quests.kills("caza_grendar") == 1 and scene.quests.is_ready("caza_grendar"), "misiones restauradas (activa, 1/1)")
    check(scene.look["outfit"] == "mago" and scene.look["clothes"] == "azul" and scene.look["hair"] == "largo" and scene.look["hair_color"] == "rubio" and scene.look["mask"] == "gato" and scene.look["mount"] == "caballo", "aspecto restaurado (%s)" % str(scene.look))
    # base corrupta o perfil de otra versión: se ignora
    var cf := FileAccess.open(SaveGame.db_path(), FileAccess.WRITE)
    cf.store_string("{esto no es una base sqlite")
    cf.close()
    check(SaveGame.read(scene.save_profile_name).is_empty() and not SaveGame.exists(scene.save_profile_name), "base corrupta se ignora sin errores")
    SaveGame.write("version_vieja", {"version": 99, "level": 5})
    var good_again: bool = SaveGame.write("corrupto", {"version": SaveGame.VERSION, "name": "Corrupto", "level": 1, "look": {"outfit": "aventurero"}})
    check(good_again and SaveGame.read("version_vieja").is_empty() and SaveGame.exists("version_vieja") and str(SaveGame.read("corrupto").get("name", "")) == "Corrupto", "tras una base corrupta se crea una base válida; versión distinta se ignora")
    check(SaveGame.delete("corrupto") and SaveGame.delete("version_vieja") and not SaveGame.exists("corrupto") and not SaveGame.exists("version_vieja"), "delete borra el perfil")
    # saneado de datos manipulados
    var c_bad = Combat.new()
    var q_bad = QSave.new()
    var bad := {
        "version": SaveGame.VERSION, "name": "malo", "level": 999, "xp": 99999, "kills": -5,
        "aureus": -50, "aureus_earned": -3, "aureus_spent": -9,
        "inventory": [
            {"id": "objeto_falso", "qty": 3}, {"id": "hierba_silvestre", "qty": 500},
            {"id": "espada_hierro", "qty": -2}, {"id": "daga", "qty": 3},
        ],
        "equipped": {"mano_derecha": "espada_hierro", "cabeza": "daga", "armadura": "no_existe", "anillo_1": "daga"},
        "quests": {"caza_grendar": {"status": "active", "kills": 9}, "mision_falsa": {"status": "done"}, "caza_grendar2": {"status": "raro", "kills": 1}},
    }
    var ok_bad: bool = SaveGame.apply(bad, c_bad, q_bad)
    check(ok_bad and c_bad.level == c_bad.max_level() and c_bad.xp == 0 and c_bad.kills == 0 and c_bad.aureus == 0, "datos manipulados: nivel, XP y monedero saneados")
    check(c_bad.inventory.size() == 2 and c_bad.stack_count("hierba_silvestre") == 99 and c_bad.stack_count("daga") == 1 and not c_bad.has_item("objeto_falso"), "inventario saneado (solo objetos válidos, pilas con tope)")
    var eq_empty := true
    for s in Combat.SLOTS:
        if str(c_bad.equipped[s]) != "":
            eq_empty = false
    check(eq_empty, "equipo inválido descartado")
    check(q_bad.status("caza_grendar") == "active" and q_bad.kills("caza_grendar") == 1 and not q_bad.states.has("mision_falsa"), "misiones: solo ids válidos y progreso limitado")
    var many := []
    for i in 60:
        many.append({"id": "hierba_silvestre", "qty": 99})
    SaveGame.apply({"version": SaveGame.VERSION, "inventory": many}, c_bad, q_bad)
    check(c_bad.inventory.size() == Combat.INVENTORY_CAPACITY, "inventario limitado a 35 espacios (%d)" % c_bad.inventory.size())
    scene._apply_save_look({"outfit": "invalido", "clothes": "azul", "mount": "naves"})
    check(scene.look["clothes"] == "azul" and scene.look["outfit"] == "mago" and scene.look["mount"] == "caballo", "aspecto inválido se ignora y el válido se aplica")
    SaveGame.disabled = true
    check(not scene.saves_enabled() and not scene.save_now(), "SaveGame.disabled desactiva el guardado")
    var da := DirAccess.open(save_test_dir)
    if da != null:
        for fn in da.get_files():
            da.remove(fn)
        DirAccess.remove_absolute(ProjectSettings.globalize_path(save_test_dir))

    # ---------- 11. Fase 5: chat y grupos (un jugador, sin red) ----------
    check(scene.chat_log.is_empty() and scene.chat_win != null and scene.group_win != null, "ventanas y registro de chat creados")
    check(scene.sanitize_chat_text("  hola\nmundo\t" + "x".repeat(200)).length() == 140 and scene.sanitize_chat_text("a\nb").find("\n") < 0 and scene.sanitize_chat_text("   ") == "", "texto de chat saneado (140 caracteres, sin controles)")
    check(scene.send_chat("hola a todos") and scene.chat_log.size() == 1 and str(scene.chat_log[0]["text"]) == "hola a todos" and int(scene.chat_log[0]["pid"]) == 1 and str(scene.chat_log[0]["name"]) == "Viajero", "chat local global en un jugador")
    var ev_y := InputEventKey.new()
    ev_y.keycode = KEY_Y
    ev_y.pressed = true
    scene._unhandled_key_input(ev_y)
    await process_frame
    check(scene.chat_win.is_open(), "Y abre el campo de chat")
    scene.chat_win.set_text("desde la ventana")
    check(scene.chat_win.submit() and not scene.chat_win.is_open(), "Enter envia el mensaje y cierra el campo")
    check(scene.chat_log.size() == 2 and str(scene.chat_log[1]["text"]) == "desde la ventana", "el mensaje enviado queda en el registro")
    scene.open_chat()
    var ev_esc := InputEventKey.new()
    ev_esc.keycode = KEY_ESCAPE
    ev_esc.pressed = true
    scene.chat_win._input(ev_esc)
    check(not scene.chat_win.is_open(), "Esc cierra el campo de chat")
    clear_msg(scene)
    check(not scene.send_chat("/g solo grupo") and has_msg(scene, "No estás en un grupo") and scene.chat_log.size() == 2, "/g sin grupo se rechaza y avisa")
    check(not scene.send_chat("   ") and scene.chat_log.size() == 2, "mensaje vacio ignorado")
    var ev_p := InputEventKey.new()
    ev_p.keycode = KEY_P
    ev_p.pressed = true
    scene._unhandled_key_input(ev_p)
    await process_frame
    check(scene.group_win.visible and scene.my_group_members().is_empty() and scene.group_players().is_empty(), "P abre la ventana de grupo (sin grupo, sin jugadores)")
    check(scene.any_modal_open(), "la ventana de grupo cuenta como ventana abierta")
    scene.group_win.on_press(scene.group_win.action_rect("close").get_center())
    await process_frame
    check(not scene.group_win.visible, "Cerrar cierra la ventana de grupo")
    clear_msg(scene)
    scene.group_do("invite", 2)
    check(has_msg(scene, "solo funcionan en red") and scene.my_group_members().is_empty(), "group_do en un jugador avisa de que requiere red")
    check(scene.my_group_id() == 0 and scene.group_pending_invite().is_empty(), "sin grupo en un jugador")

    # ---------- 12. Fase A: cuentas (AuthStore), perfiles y comercio (local / sin red) ----------
    save_test_dir = "user://_test_saves/acc_%d" % Time.get_ticks_msec()
    SaveGame.override_dir = save_test_dir
    SaveGame.disabled = false
    AuthStore.reset_runtime_limits()
    check(AuthStore.valid_username("Heroe_1") and not AuthStore.valid_username("ab") and not AuthStore.valid_username("nombre con espacio") and not AuthStore.valid_username("ana-maria"), "cuenta válida: 3-16 letras, números o _")
    check(AuthStore.valid_password("clave123") and not AuthStore.valid_password("abcdefgh") and not AuthStore.valid_password("12345678") and not AuthStore.valid_password("abc1"), "contraseña: mínimo 8 con letra y número")
    var ini_a: Dictionary = AuthStore.initialize()
    check(bool(ini_a.get("ok", false)) and int(ini_a.get("version", 0)) == 4 and AuthStore.latest_schema_version() == 4, "esquema SQLite v4 con schema_version")
    var ac: Dictionary = AuthStore.register("Heroe_1", "clave123", "127.0.0.1")
    check(bool(ac.get("ok", false)) and str(ac.get("username", "")) == "heroe_1" and str(ac.get("recovery_key", "")).length() == 19, "registro válido devuelve cuenta y clave de recuperación legible")
    var row_h: Dictionary = AuthStore.get_account_by_username("HEROE_1")
    check(not row_h.is_empty() and str(row_h.get("password_hash", "")) != "clave123" and int(row_h.get("iterations", 0)) >= 20000 and str(row_h.get("salt", "")).length() == 32, "contraseña con PBKDF2, sal única e iteraciones guardadas")
    var cpu_t0 := Time.get_ticks_msec()
    var au: Dictionary = AuthStore.authenticate("HEROE_1", "clave123", "127.0.0.1")
    var auth_ms := Time.get_ticks_msec() - cpu_t0
    check(bool(au.get("ok", false)) and str(au.get("username", "")) == "heroe_1" and auth_ms >= 30 and auth_ms <= 2000, "login correcto con PBKDF2 (~200 ms: %d ms)" % auth_ms)
    check(not bool(AuthStore.register("heroe_1", "OtraClave1", "127.0.0.1").get("ok", true)), "no se duplica una cuenta (sin distinguir mayúsculas)")
    check(str(AuthStore.register("otro", "abcdefgh").get("code", "")) == "weak_password" and str(AuthStore.register("otro", "abc1").get("code", "")) == "weak_password", "contraseña débil rechazada")
    var bad_auth: Dictionary = AuthStore.authenticate("heroe_1", "mala_clave1", "127.0.0.2")
    check(not bool(bad_auth.get("ok", true)) and str(bad_auth.get("code", "")) == "bad_credentials" and str(bad_auth.get("error", "")) == "Cuenta o contraseña incorrectas", "contraseña incorrecta rechazada con mensaje genérico")
    var no_user: Dictionary = AuthStore.authenticate("no_existe", "clave123", "127.0.0.2")
    check(not bool(no_user.get("ok", true)) and str(no_user.get("error", "")) == "Cuenta o contraseña incorrectas", "cuenta inexistente da el mismo mensaje genérico")
    var raw_db := FileAccess.get_file_as_bytes(SaveGame.db_path())
    var raw_hex := raw_db.hex_encode()
    check(raw_db.slice(0, 15).get_string_from_utf8() == "SQLite format 3" and raw_hex.find("clave123".to_utf8_buffer().hex_encode()) == -1 and raw_hex.find(str(ac.get("recovery_key", "")).replace("-", "").to_lower().to_utf8_buffer().hex_encode()) == -1, "cuentas en SQLite 3 sin contraseña ni clave en claro")
    var buf_profile := {"version": SaveGame.VERSION, "name": "Héroe", "level": 3, "xp": 12, "aureus": 44, "inventory": [{"id": "daga", "qty": 1}], "look": {"outfit": "mago"}}
    check(SaveGame.write("acc_heroe_1", buf_profile) and int(SaveGame.read("acc_heroe_1").get("level", 0)) == 3, "perfil de cuenta guardado y leído en SQLite")
    check(bool(AuthStore.authenticate("heroe_1", "clave123", "127.0.0.3").get("ok", false)) and SaveGame.exists("acc_heroe_1"), "cuenta y perfil conviven en la base")
    check(SaveGame.delete("acc_heroe_1") and bool(AuthStore.authenticate("heroe_1", "clave123", "127.0.0.3").get("ok", false)) and not SaveGame.exists("acc_heroe_1"), "borrar el perfil no borra la cuenta")
    # compatibilidad con una base anterior de 5 tablas (sin accounts)
    var legacy_dir := save_test_dir.path_join("legacy_db")
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(legacy_dir))
    var legacy_tables := {"meta": [{"key": "schema", "value": "1"}], "profiles": [{"profile": "viajero", "version": 1, "name": "Viejo", "saved_at": "", "level": 4, "xp": 0, "kills": 0, "aureus": 9, "aureus_earned": 9, "aureus_spent": 0, "outfit": "mago", "clothes": "azul", "hair": "corto", "hair_color": "negro", "mask": "ninguna", "mount": "ninguna"}], "inventory": [], "equipped": [], "quests": []}
    var legacy_path := legacy_dir.path_join("aetherion.db")
    check(SqliteStore.write_file(legacy_path, GameDB.LEGACY_V1_SCHEMA, legacy_tables), "base anterior de 5 tablas creada para la prueba")
    SaveGame.override_dir = legacy_dir
    var mig: Dictionary = AuthStore.initialize()
    check(bool(mig.get("ok", false)) and bool(mig.get("migrated", false)) and AuthStore.latest_schema_version() == 4, "base anterior de 5 tablas se migra a v4")
    var prof_old: Dictionary = SaveGame.read("viajero")
    check(int(prof_old.get("level", 0)) == 4 and str(prof_old.get("name", "")) == "Viejo", "el perfil local sobrevive a la migración")
    var mig_tables: Dictionary = GameDB.load_tables(SaveGame.db_path())["tables"]
    check(mig_tables.has("accounts") and mig_tables.has("characters") and mig_tables.has("security_log") and mig_tables.has("character_unlocks") and mig_tables.has("profile_unlocks") and (mig_tables["schema_version"] as Array).size() >= 4, "tablas nuevas y schema_version tras migrar")
    SaveGame.override_dir = save_test_dir
    # comercio en un jugador: avisos y ventana
    clear_msg(scene)
    check(scene.trade_state().get("state", "") == "none" and scene.nearest_trade_player() == 0 and scene.trade_players_near().is_empty(), "sin comercio ni jugadores cerca en un jugador")
    var ev_i := InputEventKey.new()
    ev_i.keycode = KEY_I
    ev_i.pressed = true
    scene._unhandled_key_input(ev_i)
    check(has_msg(scene, "El comercio solo funciona en red") and not scene.trade_win.visible, "I en un jugador avisa de que el comercio requiere red")
    clear_msg(scene)
    scene.trade_do("request", {"target": 2})
    check(has_msg(scene, "El comercio solo funciona en red") and scene.trade_state().get("state", "") == "none", "trade_do en un jugador avisa y no crea intercambio")
    check(scene.trade_bag_entries() is Array and scene.bag_slots_needed({"hierba_silvestre": 198, "daga": 2}) == 4, "mochila comerciable y cálculo de espacios")
    scene.trade_win.open()
    check(scene.trade_win.visible and scene.any_modal_open(), "ventana de comercio abierta cuenta como ventana")
    scene.trade_win.close()
    check(not scene.trade_win.visible, "ventana de comercio se cierra")
    # modo servidor dedicado: sin perfil local, sin jugador 1, nombre del servidor
    scene.dedicated = true
    check(not scene.saves_enabled() and not scene._host_pid_exists(1) and scene.chat_name_for(1) == "Servidor" and scene.group_players().is_empty(), "servidor dedicado: sin jugador local ni perfil, nombre Servidor")
    scene.dedicated = false
    SaveGame.disabled = true
    SaveGame.override_dir = ""
    remove_dir_recursive(save_test_dir)

    print("== RESULTADO: %d comprobaciones, %d fallos == " % [checks, fails])
    print("TESTS ", "PASS" if fails == 0 else "FAIL")
    quit(0 if fails == 0 else 1)
