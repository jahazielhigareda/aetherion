extends SceneTree
# Verificación en vivo con 2 clientes (Fase 5): 3 procesos.
#   TEST_ROLE=host Godot --headless --path game --script res://_live_two_clients_check.gd -- --host --name Anfitrion
#   TEST_ROLE=a    Godot --path game --script res://_live_two_clients_check.gd -- --join 127.0.0.1 --name ClienteA --user cliente_a --pass clave_a1
#   TEST_ROLE=b    Godot --path game --script res://_live_two_clients_check.gd -- --join 127.0.0.1 --name ClienteB --user cliente_b --pass clave_b2
# El anfitrión usa una base temporal (AETHERION_TEST_SAVE_DIR o user://_test_two_clients_saves),
# activa las cuentas, da 100 y 50 Aureus de prueba a los clientes, los coloca junto a Torvald
# (separados) y valida el comercio entre los dos clientes y el guardado de ambas cuentas.
# Los clientes (ventana real, Vulkan): A compra una daga, escribe en el chat, pulsa I para
# ofrecer comercio, ofrece la daga con clic y confirma; B responde en el chat, pulsa I, pulsa
# Aceptar con clic, ofrece 10 Aureus con +10 y confirma. Capturas 60-63 en LIVE_OUT.
# Si se ejecutan en headless, las acciones de ventana se hacen con llamadas directas al juego.

const SaveGame = preload("res://save_game.gd")

var role := "b"
var fails := 0
var checks := 0
var scene = null
var out_dir := ""
var headless := false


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


func chat_entry(sub: String, channel := "") -> Dictionary:
	for e in scene.chat_log:
		if channel != "" and str(e.get("channel", "all")) != channel:
			continue
		if str(e.get("text", "")).find(sub) >= 0:
			return e
	return {}


func shot(nm: String) -> void:
	if headless:
		return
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


# Pulsar un botón de la ventana de comercio: con ventana real por clic inyectado; en headless, directo.
func press_action(id: String, arg := "") -> void:
	if scene.trade_win == null or not scene.trade_win.visible:
		return
	var r: Rect2 = scene.trade_win.action_rect(id, arg)
	if headless:
		scene.trade_win.on_press(scene.trade_win.position + r.get_center())
		for i in 2:
			await process_frame
	elif r.size.x > 1.0:
		await click(scene.trade_win.position + r.get_center())


# Pulsar I: con ventana real por teclado inyectado; en headless, con la función del juego.
func press_i() -> void:
	if headless:
		scene.toggle_trade_window()
		for i in 2:
			await process_frame
	else:
		await tap_key(KEY_I)


func _initialize() -> void:
	role = OS.get_environment("TEST_ROLE")
	if role == "":
		role = "b"
	headless = DisplayServer.get_name() == "headless"
	if role == "host":
		SaveGame.disabled = false
		SaveGame.override_dir = OS.get_environment("AETHERION_TEST_SAVE_DIR")
		if SaveGame.override_dir == "":
			SaveGame.override_dir = "user://_test_two_clients_saves/srv_%d" % Time.get_ticks_msec()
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
		ok = await run_client(role)
	print("TWOCLIENT ", role, " ", "PASS" if ok else "FAIL", " checks=", checks, " fails=", fails)
	quit(0 if ok else 1)


func hwal(pid: int) -> Dictionary:
	return scene.peer_vitals.get(pid, {}).get("wallet", {})


func free_spot(tor: Vector3, offsets: Array) -> Vector3:
	for off in offsets:
		var x: float = tor.x + off.x
		var z: float = tor.z + off.y
		if not scene.town.blocked(x, z) and not is_inf(scene.ground(x, z, 0.0)):
			return Vector3(x, 0.0, z)
	return Vector3(tor.x, 0.0, tor.z)


# ======================= ANFITRIÓN HEADLESS =======================

func run_host() -> bool:
	check(not SaveGame.disabled and scene.accounts_enabled(), "H: cuentas de cliente activas en el anfitrión")
	var pa := 0
	var pb := 0
	var t := 0.0
	while t < 45.0:
		for p in scene.peer_vitals.keys():
			var pv: Dictionary = scene.peer_vitals[p]
			if str(pv.get("account_state", "")) == "ok":
				if str(pv.get("account", "")) == "cliente_a":
					pa = int(p)
				elif str(pv.get("account", "")) == "cliente_b":
					pb = int(p)
		if pa > 0 and pb > 0 and pa != pb and scene.net_states.has(pa) and scene.net_states.has(pb):
			break
		await create_timer(0.1).timeout
		t += 0.1
	check(pa > 0 and pb > 0 and pa != pb, "H: dos clientes conectados con cuentas cliente_a y cliente_b (pids %d, %d)" % [pa, pb])
	if pa == 0 or pb == 0 or pa == pb:
		return false
	check(scene.net_states.size() == 2, "H: el anfitrión tiene exactamente 2 clientes (%d)" % scene.net_states.size())
	check(SaveGame.exists("acc_cliente_a") and SaveGame.exists("acc_cliente_b"), "H: cuentas nuevas creadas en SQLite (acc_cliente_a, acc_cliente_b)")
	check(str(scene.peer_vitals[pa].get("account_profile", "")) == "acc_cliente_a" and str(scene.peer_vitals[pb].get("account_profile", "")) == "acc_cliente_b", "H: perfiles de cuenta asociados (acc_<cuenta>)")
	check(int(scene.remote_bags.get(pa, {}).get("espada_hierro", 0)) >= 1 and int(scene.progress_remote.get(pa, {}).get("level", 0)) == 1 and int(scene.remote_bags.get(pb, {}).get("espada_hierro", 0)) >= 1 and int(scene.progress_remote.get(pb, {}).get("level", 0)) == 1, "H: ambos perfiles nuevos con objetos iniciales y nivel 1")

	# Aureus de prueba (arnés): 100 para A, 50 para B.
	for pair in [[pa, 100], [pb, 50]]:
		var pid: int = int(pair[0])
		var w: Dictionary = scene.peer_vitals[pid]["wallet"]
		w["balance"] = int(pair[1])
		w["earned"] = int(pair[1])
		w["spent"] = 0
		scene.rpc_id(pid, "s2c_wallet", int(w["balance"]), int(w["earned"]), int(w["spent"]))
	print("HOST: saldo de prueba 100 a %d y 50 a %d" % [pa, pb])

	# Colocar a los clientes junto a Torvald, separados entre sí (a distancia de comercio).
	var tor: Vector3 = scene.npc_pos("torvald")
	var spot_a := free_spot(tor, [Vector2(1.7, 0.4), Vector2(1.5, 1.2), Vector2(2.0, -0.6), Vector2(1.2, -1.4), Vector2(1.8, 2.0)])
	var spot_b := spot_a
	for off in [Vector2(0.5, 1.8), Vector2(0.8, 2.4), Vector2(1.0, 1.6), Vector2(2.4, 1.8), Vector2(0.4, -1.8), Vector2(2.6, -1.0), Vector2(0.9, 2.0), Vector2(1.9, -1.7), Vector2(-0.4, 1.2)]:
		var x: float = tor.x + off.x
		var z: float = tor.z + off.y
		if scene.town.blocked(x, z) or is_inf(scene.ground(x, z, 0.0)):
			continue
		var cand := Vector3(x, 0.0, z)
		var d: float = Vector2(cand.x - spot_a.x, cand.z - spot_a.z).length()
		var dt: float = Vector2(cand.x - tor.x, cand.z - tor.z).length()
		if d >= 1.0 and d <= 2.8 and dt <= 3.0:
			spot_b = cand
			break
	scene.host_teleport_peer(pa, spot_a)
	scene.host_teleport_peer(pb, spot_b)
	print("HOST: clientes teletransportados a ", spot_a, " y ", spot_b)
	check(await wait_until(func(): return scene.net_states.has(pa) and scene.net_states.has(pb) and Vector2(scene.net_states[pa]["pos"].x - spot_a.x, scene.net_states[pa]["pos"].z - spot_a.z).length() < 0.7 and Vector2(scene.net_states[pb]["pos"].x - spot_b.x, scene.net_states[pb]["pos"].z - spot_b.z).length() < 0.7, 15.0), "H: ambos clientes aceptan el teletransporte junto a Torvald")

	# Chat entre los dos clientes validado y retransmitido por el anfitrión.
	check(await wait_until(func(): return str(chat_entry("Hola ClienteB").get("name", "")) == "ClienteA" and str(chat_entry("Hola ClienteA").get("name", "")) == "ClienteB", 30.0), "H: recibe y retransmite el chat de ambos clientes")
	var ce_a: Dictionary = chat_entry("Hola ClienteB")
	var ce_b: Dictionary = chat_entry("Hola ClienteA")
	check(int(ce_a.get("pid", 0)) == pa and int(ce_b.get("pid", 0)) == pb, "H: el chat lleva el pid autoritativo de cada cliente (%d, %d)" % [int(ce_a.get("pid", 0)), int(ce_b.get("pid", 0))])

	# A compra una daga en la tienda de Torvald (18 Aureus).
	check(await wait_until(func(): return int(scene.remote_bags.get(pa, {}).get("daga", 0)) == 1 and int(hwal(pa).get("balance", -1)) == 82, 30.0), "H: ClienteA compra una daga (saldo autoritativo 82, espejo con 1 daga)")

	# Comercio entre los dos clientes: A da la daga, B da 10 Aureus.
	check(await wait_until(func(): return scene.trades.is_empty() and scene.trade_of.is_empty() and int(hwal(pa).get("balance", -1)) == 92 and int(hwal(pb).get("balance", -1)) == 40, 60.0), "H: el comercio entre clientes termina (A=92 Aureus, B=40 Aureus)")
	check(int(scene.remote_bags.get(pa, {}).get("daga", 0)) == 0 and int(scene.remote_bags.get(pb, {}).get("daga", 0)) == 1, "H: el espejo autoritativo mueve la daga de ClienteA a ClienteB")

	# Los clientes se desconectan y el anfitrión guarda sus cuentas.
	check(await wait_until(func(): return scene.net_states.is_empty(), 40.0), "H: ambos clientes se desconectan")
	await create_timer(0.8).timeout
	var sa: Dictionary = SaveGame.read("acc_cliente_a")
	var sb: Dictionary = SaveGame.read("acc_cliente_b")
	check(not sa.is_empty() and str(sa.get("name", "")) == "ClienteA" and int(sa.get("aureus", -1)) == 92, "H: cuenta de ClienteA guardada en SQLite con 92 Aureus")
	check(not sb.is_empty() and str(sb.get("name", "")) == "ClienteB" and int(sb.get("aureus", -1)) == 40, "H: cuenta de ClienteB guardada en SQLite con 40 Aureus")
	var ia := {}
	for e in sa.get("inventory", []):
		ia[str(e["id"])] = int(ia.get(str(e["id"]), 0)) + int(e["qty"])
	var ib := {}
	for e in sb.get("inventory", []):
		ib[str(e["id"])] = int(ib.get(str(e["id"]), 0)) + int(e["qty"])
	check(int(ia.get("daga", 0)) == 0 and int(ib.get("daga", 0)) == 1, "H: inventario guardado: A sin daga, B con 1 daga (%s / %s)" % [str(ia), str(ib)])
	return fails == 0


# ======================= CLIENTES CON VENTANA =======================

func other_client_pid(nm: String) -> int:
	for p in scene.remote_actors.keys():
		if int(p) == 1:
			continue
		if str(scene.remote_actors[p].get("name", "")) == nm:
			return int(p)
	return 0


func own_chat_entry(sub: String, from_name: String) -> Dictionary:
	for e in scene.chat_log:
		if str(e.get("name", "")) == from_name and str(e.get("text", "")).find(sub) >= 0:
			return e
	return {}


func run_client(me_role: String) -> bool:
	out_dir = OS.get_environment("LIVE_OUT")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://_live_out")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var tag := "A" if me_role == "a" else "B"
	var my_acc := "cliente_a" if me_role == "a" else "cliente_b"
	var other_name := "ClienteB" if me_role == "a" else "ClienteA"
	var my_gold0 := 100 if me_role == "a" else 50
	var combat = scene.combat
	var me: int = scene.local_actor_id()
	check(scene.net_mode == "join" and me > 1, "C%s: cliente conectado (pid %d)" % [tag, me])
	check(await wait_until(func(): return scene.account_state == "ok", 25.0), "C%s: sesión de cuenta aceptada (%s)" % [tag, str(scene.account_state)])
	check(scene.account_name == my_acc and has_msg("Cuenta creada"), "C%s: cuenta nueva creada y avisada (%s)" % [tag, my_acc])
	check(await wait_until(func(): return scene.remote_actors.size() >= 2 and other_client_pid(other_name) > 0, 35.0), "C%s: ve al anfitrión y a %s en el mundo" % [tag, other_name])
	var other_pid: int = other_client_pid(other_name)
	check(other_pid > 1 and other_pid != me, "C%s: %s es el otro cliente (pid %d)" % [tag, other_name, other_pid])
	check(await wait_until(func(): return combat.aureus == my_gold0, 30.0), "C%s: recibe %d Aureus de prueba del anfitrión (saldo %d)" % [tag, my_gold0, combat.aureus])
	var tor: Vector3 = scene.npc_pos("torvald")
	check(await wait_until(func(): return Vector2(scene.point.x - tor.x, scene.point.z - tor.z).length() < 3.2, 30.0), "C%s: el anfitrión lo sitúa junto a Torvald (%s)" % [tag, str(scene.point)])
	check(await wait_until(func(): return not scene.trade_players_near().is_empty() and int(scene.trade_players_near()[0].get("pid", 0)) == other_pid and float(scene.trade_players_near()[0].get("dist", 99.0)) <= 3.5, 20.0), "C%s: %s es el jugador más cercano para comerciar (%s)" % [tag, other_name, str(scene.trade_players_near())])

	if me_role == "a":
		# Compra una daga en la tienda de Torvald.
		scene.rpc_id(1, "c2s_shop_buy", "daga")
		check(await wait_until(func(): return combat.stack_count("daga") == 1 and combat.aureus == 82, 15.0), "A: compra una daga a Torvald (saldo 82, 1 daga)")
		await wait(0.3)
		await shot("60_cliente_a_ve_cliente_b.png")
		# Chat global.
		check(scene.send_chat("Hola ClienteB, desde ClienteA"), "A: envía un mensaje global")
		check(await wait_until(func(): return not own_chat_entry("Hola ClienteB", "ClienteA").is_empty(), 8.0), "A: ve su mensaje en el chat global")
		check(await wait_until(func(): return not chat_entry("Hola ClienteA").is_empty() and str(chat_entry("Hola ClienteA").get("name", "")) == "ClienteB", 15.0), "A: recibe la respuesta de ClienteB")
		# Iniciar comercio con I.
		await press_i()
		check(await wait_until(func(): return has_msg("Oferta de intercambio enviada"), 8.0), "A: I envía la oferta de intercambio al cliente cercano")
		check(await wait_until(func(): return str(scene.trade_state().get("state", "")) == "open" and scene.trade_win.visible, 25.0), "A: ClienteB acepta y se abre el intercambio con su ventana")
		check(int(scene.trade_state().get("other_pid", 0)) == other_pid, "A: intercambio abierto con ClienteB (pid %d)" % other_pid)
		await wait(0.3)
		# Ofrecer la daga con clic en la mochila de la ventana.
		var ar: Rect2 = scene.trade_win.action_rect("add_item", "daga")
		check(ar.size.x > 5.0, "A: la daga aparece en la mochila de la ventana de comercio")
		if ar.size.x > 5.0:
			await press_action("add_item", "daga")
		check(await wait_until(func(): return int(((scene.trade_state().get("my_offer", {}) as Dictionary).get("items", {}) as Dictionary).get("daga", 0)) == 1, 8.0), "A: clic en la daga la añade a su oferta")
		check(await wait_until(func(): return int((scene.trade_state().get("their_offer", {}) as Dictionary).get("gold", 0)) == 10, 20.0), "A: ve la oferta de 10 Aureus de ClienteB")
		await wait(0.3)
		await shot("63_cliente_a_comercio.png")
		check(scene.trade_win.action_rect("confirm").size.x > 5.0, "A: botón Confirmar visible en la ventana")
		await press_action("confirm")
		check(await wait_until(func(): return has_msg("Intercambio completado") and combat.stack_count("daga") == 0 and combat.aureus == 92 and str(scene.trade_state().get("state", "")) == "none" and not scene.trade_win.visible, 20.0), "A: intercambio completado con clic: entrega 1 daga y recibe 10 Aureus (saldo %d)" % combat.aureus)
		await wait(0.4)
	else:
		# Chat: espera el mensaje de A y responde.
		check(await wait_until(func(): return not chat_entry("Hola ClienteB").is_empty() and str(chat_entry("Hola ClienteB").get("name", "")) == "ClienteA", 35.0), "B: recibe el chat global de ClienteA")
		check(scene.send_chat("Hola ClienteA, te respondo"), "B: envía su respuesta global")
		check(await wait_until(func(): return not own_chat_entry("Hola ClienteA", "ClienteB").is_empty(), 8.0), "B: ve su respuesta en el chat global")
		# Oferta de intercambio de A.
		check(await wait_until(func(): return str(scene.trade_state().get("state", "")) == "invite" and has_msg("Oferta de intercambio de ClienteA"), 25.0), "B: recibe la oferta de intercambio de ClienteA")
		await press_i()
		check(scene.trade_win.visible and str(scene.trade_state().get("state", "")) == "invite", "B: I abre la ventana con la oferta pendiente")
		await wait(0.3)
		await shot("61_cliente_b_invitacion.png")
		check(scene.trade_win.action_rect("accept").size.x > 5.0, "B: botón Aceptar visible en la ventana")
		await press_action("accept")
		check(await wait_until(func(): return str(scene.trade_state().get("state", "")) == "open" and scene.trade_win.visible and int(scene.trade_state().get("other_pid", 0)) == other_pid, 15.0), "B: clic en Aceptar abre el intercambio con ClienteA")
		check(await wait_until(func(): return int(((scene.trade_state().get("their_offer", {}) as Dictionary).get("items", {}) as Dictionary).get("daga", 0)) == 1, 15.0), "B: ve la daga ofrecida por ClienteA")
		check(scene.trade_win.action_rect("gold", "+10").size.x > 5.0, "B: botón +10 Aureus visible en la ventana")
		await press_action("gold", "+10")
		check(await wait_until(func(): return int((scene.trade_state().get("my_offer", {}) as Dictionary).get("gold", 0)) == 10, 8.0), "B: clic en +10 ofrece 10 Aureus")
		check(await wait_until(func(): return bool(scene.trade_state().get("their_confirm", false)), 20.0), "B: ve que ClienteA ha confirmado")
		await wait(0.3)
		await shot("62_cliente_b_comercio.png")
		check(scene.trade_win.action_rect("confirm").size.x > 5.0, "B: botón Confirmar visible en la ventana")
		await press_action("confirm")
		check(await wait_until(func(): return has_msg("Intercambio completado") and combat.stack_count("daga") == 1 and combat.aureus == 40 and str(scene.trade_state().get("state", "")) == "none" and not scene.trade_win.visible, 20.0), "B: intercambio completado con clic: recibe 1 daga y paga 10 Aureus (saldo %d)" % combat.aureus)
		await wait(0.4)
	return fails == 0
