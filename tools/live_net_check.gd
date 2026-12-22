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


# ---------- caminata legal del cliente (rejilla 1 m + BFS + pasos pequeños) ----------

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

func travel_to(target: Vector3, max_speed: float = 11.0, limit: float = 10.0, stop_dist: float = 0.45) -> bool:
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
	scene.combat.receive_item("daga", 1)
	var granted := false
	var invited := false
	var trade_started := false
	var trade_offered := false
	var trade_confirmed := false
	var trade_done := false
	var t := 0.0
	while t < 45.0:
		await create_timer(0.25).timeout
		t += 0.25
		if scene.net_mode != "host":
			continue
		if trade_done and scene.net_states.is_empty():
			break
		var cps: Array = scene.net_states.keys()
		if cps.is_empty():
			continue
		var cp: int = int(cps[0])
		if not trade_started and scene.trade_invites.has(1):
			trade_started = true
			scene.trade_do("accept", {"from": cp})
			print("HOSTNET intercambio aceptado con el cliente ", cp)
		if trade_started and not trade_offered and str(scene.trade_state().get("state", "")) == "open":
			scene.trade_do("offer_item", {"item_id": "daga", "delta": 1})
			trade_offered = true
		if trade_offered and not trade_confirmed and int((scene.trade_state().get("their_offer", {}) as Dictionary).get("gold", 0)) == 10:
			scene.trade_do("confirm", {"value": true})
			trade_confirmed = true
		if trade_confirmed and not trade_done and scene.trades.is_empty() and str(scene.trade_state().get("state", "")) == "none":
			trade_done = true
			print("HOSTNET intercambio completado: saldo anfitrion=", scene.combat.aureus, " dagas=", scene.combat.stack_count("daga"))
		if not granted and scene.peer_vitals.has(cp):
			var w: Dictionary = scene.peer_vitals[cp]["wallet"]
			w["balance"] = 100
			w["earned"] = 100
			scene.rpc_id(cp, "s2c_wallet", 100, 100, 0)
			granted = true
			print("HOSTNET saldo de prueba 100 Aureus asignado al cliente ", cp)
		if granted and not invited:
			var wv: Dictionary = scene.peer_vitals.get(cp, {}).get("wallet", {})
			if int(wv.get("spent", 0)) >= 18:
				invited = true
				scene.group_do("invite", cp)
				scene.send_chat("Hola desde el anfitrión")
				print("HOSTNET invitacion de grupo y chat enviados al cliente ", cp)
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
	scene.rpc_id(1, "c2s_warp", 1)
	check(await wait_until(func(): return Vector2(scene.point.x, scene.point.z).distance_to(Vector2(0, 8)) < 0.7, 6.0), "teletransporte al punto 1 (Plaza Mayor) aceptado por el anfitrión (%s)" % str(scene.point))
	check(await travel_to(stand), "camina hasta Torvald (%s)" % str(scene.point))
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
	# --- chat y grupo en la ventana real (Fase 5) ---
	check(await wait_until(func(): return not scene.chat_log.is_empty(), 8.0), "recibe el chat del anfitrión")
	await tap_key(KEY_Y)
	for i in 3:
		await process_frame
	check(scene.chat_win.is_open(), "Y abre el campo de chat")
	scene.chat_win.set_text("Hola desde el cliente")
	await process_frame
	await shot("34_cliente_red_chat.png")
	check(scene.chat_win.submit() and not scene.chat_win.is_open(), "Enter envia el mensaje de chat")
	check(await wait_until(func(): return scene.chat_log.any(func(e): return str(e.get("text", "")).find("Hola desde el cliente") >= 0), 6.0), "el mensaje de chat vuelve del anfitrión")
	await wait(0.3)
	await shot("35_cliente_red_chat_enviado.png")
	check(await wait_until(func(): return not scene.group_pending_invite().is_empty(), 8.0), "recibe la invitación de grupo (%s)" % str(scene.group_pending_invite()))
	await tap_key(KEY_P)
	for i in 3:
		await process_frame
	check(scene.group_win.visible, "P abre la ventana de grupo")
	await wait(0.3)
	await shot("36_cliente_red_grupo_invitacion.png")
	var ar: Rect2 = scene.group_win.action_rect("accept")
	check(ar.size.x > 10.0, "botón Aceptar visible en la ventana de grupo")
	if ar.size.x > 10.0:
		await click(ar.get_center())
	check(await wait_until(func(): return scene.my_group_members().size() == 2, 6.0), "aceptar el clic crea el grupo de 2 (%s)" % str(scene.my_group_members()))
	await wait(0.3)
	await shot("37_cliente_red_grupo.png")
	check(scene.send_chat("/g Hola grupo"), "envía un mensaje al canal de grupo")
	check(await wait_until(func(): return scene.chat_log.any(func(e): return str(e.get("channel", "")) == "group" and str(e.get("text", "")).find("Hola grupo") >= 0), 6.0), "el chat de grupo vuelve del anfitrión")
	await wait(0.3)
	await shot("38_cliente_red_grupo_chat.png")
	await tap_key(KEY_ESCAPE)
	for i in 2:
		await process_frame
	check(not scene.group_win.visible, "Esc cierra la ventana de grupo")
	# --- comercio seguro en la ventana real (Fase 5) ---
	await tap_key(KEY_I)
	for i in 3:
		await process_frame
	check(await wait_until(func(): return str(scene.trade_state().get("state", "")) == "open" and scene.trade_win.visible, 10.0), "I abre el comercio con el anfitrión cercano (%s)" % str(scene.trade_state().get("state", "")))
	await wait(0.3)
	await shot("39_cliente_red_comercio.png")
	var od: int = scene.combat.stack_count("daga")
	var og: int = scene.combat.aureus
	var gr: Rect2 = scene.trade_win.action_rect("gold", "+10")
	check(gr.size.x > 5.0, "botón +10 Aureus visible en la ventana de comercio")
	if gr.size.x > 5.0:
		await click(scene.trade_win.position + gr.get_center())
	check(await wait_until(func(): return int((scene.trade_state().get("my_offer", {}) as Dictionary).get("gold", 0)) == 10, 6.0), "clic en +10 ofrece 10 Aureus (%s)" % str(scene.trade_state().get("my_offer", {})))
	check(await wait_until(func(): return int(((scene.trade_state().get("their_offer", {}) as Dictionary).get("items", {}) as Dictionary).get("daga", 0)) == 1, 10.0), "ve la daga ofrecida por el anfitrión (%s)" % str(scene.trade_state().get("their_offer", {})))
	await wait(0.3)
	await shot("40_cliente_red_comercio_oferta.png")
	var conf_r: Rect2 = scene.trade_win.action_rect("confirm")
	check(conf_r.size.x > 5.0, "botón Confirmar visible en la ventana de comercio")
	if conf_r.size.x > 5.0:
		await click(scene.trade_win.position + conf_r.get_center())
	check(await wait_until(func(): return scene.combat.stack_count("daga") == od + 1 and scene.combat.aureus == og - 10, 12.0), "intercambio completado con clic: +1 daga, -10 Aureus (%d -> %d)" % [og, scene.combat.aureus])
	check(await wait_until(func(): return has_msg("Intercambio completado"), 4.0), "aviso de intercambio completado")
	await wait(0.3)
	check(not scene.trade_win.visible, "la ventana de comercio se cierra al completar")
	await tap_key(KEY_ESCAPE)
	for i in 2:
		await process_frame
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
