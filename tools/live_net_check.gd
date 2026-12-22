extends SceneTree
# Verificación en vivo de la Fase 3 en red con cliente de ventana real:
# un anfitrión headless junto a Torvald (asigna 100 Aureus de prueba al cliente) y un
# cliente con ventana real (Vulkan/Forward+) que ve al anfitrión, habla con Torvald,
# acepta la misión, abre la tienda, compra una daga y la vende (todo validado por el anfitrión).
# Uso (copiar a game/_live_net_check.gd):
#   TEST_ROLE=host   Godot --headless --path game --script res://_live_net_check.gd -- --host --name Anfitrion
#   LIVE_OUT=<carpeta> TEST_ROLE=client Godot --path game --script res://_live_net_check.gd -- --join 127.0.0.1 --name Cliente
# El cliente se ejecuta SIN --headless y guarda capturas 30_..33_ en LIVE_OUT.

var role := "client"
var fails := 0
var checks := 0
var scene = null
var out_dir := ""


func check(cond: bool, nm: String) -> void:
	checks += 1
	if cond:
		print("PASS ", nm)
	else:
		fails += 1
		print("FAIL ", nm)


func wait(sec: float) -> void:
	await create_timer(sec).timeout


func wait_until(cond: Callable, sec: float) -> bool:
	var t := 0.0
	while t < sec:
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


func shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null:
		print("INFO captura ", nm, " sin imagen")
		return
	var err := img.save_png(out_dir.path_join(nm))
	print("INFO captura %s err=%d" % [nm, err])


func click(canvas_pos: Vector2) -> void:
	var p: Vector2 = root.get_final_transform() * canvas_pos
	var mv := InputEventMouseMotion.new()
	mv.position = p
	mv.global_position = p
	Input.parse_input_event(mv)
	await process_frame
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = p
		ev.global_position = p
		Input.parse_input_event(ev)
		await process_frame
	for i in 2:
		await process_frame


func tap_key(keycode: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = true
	Input.parse_input_event(ev)
	for i in 2:
		await process_frame
	var up := InputEventKey.new()
	up.keycode = keycode
	up.physical_keycode = keycode
	up.pressed = false
	Input.parse_input_event(up)
	await process_frame


func option_index(win, opt_id: String) -> int:
	for i in win.options.size():
		if str(win.options[i]["id"]) == opt_id:
			return i
	return -1


# ---------- anfitrión headless ----------

func run_host() -> void:
	var tor: Vector3 = scene.npc_pos("torvald")
	var host_pos := Vector3(tor.x, 0.0, tor.z)
	for off in [Vector2(3.0, -0.4), Vector2(2.8, 0.6), Vector2(2.6, -0.4), Vector2(2.0, 1.6)]:
		var x: float = tor.x + off.x
		var z: float = tor.z + off.y
		if not scene.town.blocked(x, z) and not is_inf(scene.ground(x, z, 0.0)):
			host_pos = Vector3(x, 0.0, z)
			break
	scene.point = host_pos
	scene.facing = 6
	scene.refresh(0.0)
	print("HOSTNET anfitrion en ", host_pos, " torvald en ", tor)
	var granted := false
	var t := 0.0
	while t < 45.0:
		await create_timer(0.25).timeout
		t += 0.25
		if scene.net_mode != "host":
			continue
		var cps: Array = scene.net_states.keys()
		if cps.is_empty():
			continue
		var cp: int = int(cps[0])
		if not granted and scene.peer_vitals.has(cp):
			var w: Dictionary = scene.peer_vitals[cp]["wallet"]
			w["balance"] = 100
			w["earned"] = 100
			scene.rpc_id(cp, "s2c_wallet", 100, 100, 0)
			granted = true
			print("HOSTNET saldo de prueba 100 Aureus asignado al cliente ", cp)
		if granted and int(round(t * 4.0)) % 4 == 0:
			var v: Dictionary = scene.peer_vitals.get(cp, {})
			if not v.is_empty():
				var w2: Dictionary = v["wallet"]
				print("HOSTNET t=%.1f cliente=%d saldo=%d gastado=%d ganado=%d mision=%s mochila=%s" % [t, cp, int(w2["balance"]), int(w2["spent"]), int(w2["earned"]), str(scene.quests_remote.get(cp, {})), str(scene.remote_bags.get(cp, {}))])
	quit(0)


# ---------- cliente con ventana ----------

func run_client() -> void:
	out_dir = OS.get_environment("LIVE_OUT")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://_live_out")
	DirAccess.make_dir_recursive_absolute(out_dir)
	print("INFO render: headless=%s display=%s" % [str(OS.has_feature("headless")), DisplayServer.get_name()])
	check(not OS.has_feature("headless"), "ejecución con ventana real (no headless)")
	check(await wait_until(func(): return scene.net_mode == "join", 8.0), "cliente en modo join (%s)" % scene.net_status)
	check(await wait_until(func(): return scene.remote_actors.has(1), 20.0), "anfitrión remoto visible en el cliente")
	if scene.remote_actors.has(1):
		var lab = scene.remote_actors[1].get("label")
		print("INFO actor remoto: label=%s" % (str(lab.text) if lab != null else "sin etiqueta"))
	check(await wait_until(func(): return scene.combat.aureus >= 100, 8.0), "monedero sincronizado por el anfitrión (Aureus=%d)" % scene.combat.aureus)
	var tor: Vector3 = scene.npc_pos("torvald")
	var stand := Vector3(tor.x + 1.7, 0.0, tor.z + 0.4)
	scene.point = stand
	scene.facing = 6
	scene.overview = false
	scene.refresh(0.0)
	await wait(1.4)
	check(scene.hud.near_hint.find("Torvald") >= 0, "HUD avisa de hablar con Torvald (%s)" % scene.hud.near_hint)
	var rnode = scene.remote_actors.get(1, {}).get("sprite")
	check(rnode != null and rnode.is_visible_in_tree(), "actor del anfitrión dibujado en la ventana del cliente")
	await shot("30_cliente_red_cerca.png")
	await tap_key(KEY_ENTER)
	for i in 3:
		await process_frame
	var dw = scene.npc_win
	check(dw.visible and scene.talk_npc_id == "torvald", "Enter abre el diálogo con Torvald en el cliente")
	await shot("31_cliente_red_dialogo.png")
	var qi: int = option_index(dw, "quest_offer")
	check(qi >= 0, "Torvald ofrece la misión en el cliente")
	if qi >= 0:
		await click(dw.position + dw.option_rect(qi).get_center())
		for i in 3:
			await process_frame
		var ai: int = option_index(dw, "quest_accept")
		check(ai >= 0, "opción de aceptar misión visible en el cliente")
		if ai >= 0:
			await click(dw.position + dw.option_rect(ai).get_center())
			for i in 3:
				await process_frame
			check(await wait_until(func(): return scene.quests.status("caza_grendar") == "active", 4.0), "misión aceptada y confirmada por el anfitrión")
	var si: int = option_index(dw, "shop")
	check(si >= 0, "opción Comprar y vender presente")
	if si >= 0:
		await click(dw.position + dw.option_rect(si).get_center())
		for i in 3:
			await process_frame
	var sh = scene.shop_win
	check(sh.visible and scene.shop_npc_id == "torvald", "tienda abierta en el cliente")
	await shot("32_cliente_red_tienda.png")
	var aug: int = scene.combat.aureus
	var d0: int = scene.combat.stack_count("daga")
	if sh.visible:
		await click(sh.position + sh.buy_row_rect(0).get_center())
		check(await wait_until(func(): return scene.combat.stack_count("daga") == d0 + 1 and scene.combat.aureus == aug - 18, 5.0), "compra validada por el anfitrión: daga por 18 Aureus (%d -> %d)" % [aug, scene.combat.aureus])
		check(has_msg("Compras"), "aviso de compra en el cliente")
		var entries: Array = sh.sell_items()
		var di := -1
		for i in entries.size():
			if str(entries[i]["id"]) == "daga":
				di = i
				break
		check(di >= 0, "la daga aparece en VENDER en el cliente")
		if di >= 0:
			sh.sell_page = int(di / 8)
			for i in 2:
				await process_frame
			var aus: int = scene.combat.aureus
			await click(sh.position + sh.sell_row_rect(di % 8).get_center())
			check(await wait_until(func(): return scene.combat.aureus == aus + 7 and scene.combat.stack_count("daga") == d0, 5.0), "venta validada por el anfitrión: daga por 7 Aureus (%d -> %d)" % [aus, scene.combat.aureus])
		await shot("33_cliente_red_compra_venta.png")
	print("== RESULTADO LIVE RED: %d/%d PASS, %d FAIL ==" % [checks - fails, checks, fails])
	quit(0 if fails == 0 else 1)


func _initialize() -> void:
	role = OS.get_environment("TEST_ROLE")
	if role == "":
		role = "client"
	print("== LIVE CHECK RED CON VENTANA ==")
	preload("res://save_game.gd").disabled = true
	scene = load("res://preview.tscn").instantiate()
	root.add_child(scene)
	for i in 8:
		await process_frame
	if role == "host":
		await run_host()
	else:
		await run_client()
