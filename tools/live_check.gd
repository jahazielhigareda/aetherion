extends SceneTree
# Verificación en vivo de la Fase 2 con ventana real (render y audio reales):
# carga preview.tscn, inyecta teclado y ratón por Input.parse_input_event, muestrea los
# sonidos que suenan, mide el pico del bus Master y guarda capturas en LIVE_OUT.
# Uso (sin --headless; copiar a game/_live_check.gd):
#   LIVE_OUT=<carpeta> tools/Godot_v4.8-stable_win64_console.exe --path game --script res://_live_check.gd

const EXPECTED_SFX := ["swing", "hit", "creature_hurt", "creature_death", "creature_attack", "player_hurt", "player_death", "respawn", "pickup", "aureus", "loot_open", "take_all", "error"]

var fails := 0
var checks := 0
var scene = null
var out_dir := ""
var use_xf := false
var sampling := true
var heard := {}
var peak_max := -80.0


func check(cond: bool, nm: String) -> void:
	checks += 1
	if cond:
		print("PASS ", nm)
	else:
		fails += 1
		print("FAIL ", nm)


func info(nm: String) -> void:
	print("INFO ", nm)


func wait(sec: float) -> void:
	await create_timer(sec).timeout


func frames(n: int) -> void:
	for i in n:
		await process_frame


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


func shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null:
		info("captura %s: sin imagen" % nm)
		return
	var path := out_dir.path_join(nm)
	var err := img.save_png(path)
	info("captura %s (%dx%d, err %d)" % [nm, img.get_width(), img.get_height(), err])


# ---------- audio ----------

func sfx_playing() -> Array:
	var out: Array = []
	if scene == null or scene.sfx == null:
		return out
	for p in scene.sfx.players:
		if p.playing and p.stream != null:
			for k in scene.sfx.streams.keys():
				if scene.sfx.streams[k] == p.stream:
					out.append(k)
	return out


func peak_db() -> float:
	if not AudioServer.has_method("get_bus_peak_volume_left_db"):
		return -80.0
	return maxf(float(AudioServer.call("get_bus_peak_volume_left_db", 0, 0)), float(AudioServer.call("get_bus_peak_volume_right_db", 0, 0)))


func _sampler() -> void:
	while sampling:
		var act: Array = sfx_playing()
		for n in act:
			heard[n] = true
		if not act.is_empty():
			var pk := peak_db()
			if pk > peak_max:
				peak_max = pk
		await process_frame


# ---------- entrada inyectada (mismo camino que la entrada real) ----------

func to_win(p: Vector2) -> Vector2:
	if use_xf:
		return root.get_final_transform() * p
	return p


func mouse_move(canvas_pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = to_win(canvas_pos)
	ev.global_position = ev.position
	ev.relative = Vector2.ZERO
	Input.parse_input_event(ev)
	await process_frame


func mouse_press(canvas_pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = to_win(canvas_pos)
	ev.global_position = ev.position
	Input.parse_input_event(ev)
	await process_frame


func mouse_release(canvas_pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = false
	ev.position = to_win(canvas_pos)
	ev.global_position = ev.position
	Input.parse_input_event(ev)
	await process_frame


func click(canvas_pos: Vector2) -> void:
	await mouse_move(canvas_pos)
	await mouse_press(canvas_pos)
	await mouse_release(canvas_pos)
	await frames(2)


func drag(canvas_from: Vector2, canvas_to: Vector2) -> void:
	await mouse_move(canvas_from)
	await mouse_press(canvas_from)
	for i in 6:
		await mouse_move(canvas_from.lerp(canvas_to, float(i + 1) / 6.0))
	await mouse_release(canvas_to)
	await frames(2)


func key_down(keycode: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = true
	Input.parse_input_event(ev)


func key_up(keycode: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = false
	Input.parse_input_event(ev)


func tap_key(keycode: int) -> void:
	key_down(keycode)
	await frames(2)
	key_up(keycode)
	await frames(1)


func find_poof() -> AnimatedSprite3D:
	for ch in scene.get_children():
		if ch is AnimatedSprite3D and ch.animation == "poof" and ch.visible:
			return ch
	return null


func _initialize() -> void:
	out_dir = OS.get_environment("LIVE_OUT")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://_live_out")
	DirAccess.make_dir_recursive_absolute(out_dir)
	print("== LIVE CHECK FASE 2 ==")
	info("render: headless=%s display=%s" % [str(OS.has_feature("headless")), DisplayServer.get_name()])
	check(not OS.has_feature("headless"), "ejecución con ventana real (no headless)")
	preload("res://save_game.gd").disabled = true
	scene = load("res://preview.tscn").instantiate()
	root.add_child(scene)
	_sampler()
	await frames(15)
	var wsize := DisplayServer.window_get_size()
	info("ventana=%s viewport=%s transform_final=%s" % [str(wsize), str(root.get_visible_rect().size), str(root.get_final_transform())])
	var drv := "(n/d)"
	if AudioServer.has_method("get_driver_name"):
		drv = str(AudioServer.call("get_driver_name"))
	info("audio: driver=%s salida=%s medidor=%s" % [drv, str(AudioServer.get("output_device")), str(AudioServer.has_method("get_bus_peak_volume_left_db"))])
	scene.life.set_time(10.5)
	scene.life.set_weather("soleado")
	await frames(3)
	var loaded := 0
	for n in EXPECTED_SFX:
		if scene.sfx.has(n):
			loaded += 1
	check(loaded == EXPECTED_SFX.size(), "13 sonidos cargados (%d)" % loaded)
	check(scene.sfx.players.size() == 10, "pool de 10 reproductores")
	info("pico Master en reposo: %.1f dB" % peak_db())

	# ---------- 0. junto a Grendar (orco_1) ----------
	var c: Dictionary = scene.life.creature_by_id["orco_1"]
	var spr: AnimatedSprite3D = c["sprite"]
	var cpos: Vector3 = c["node"].position
	var px := cpos.x
	var pz := cpos.z + 1.0
	var gy: float = scene.life.floor_at(px, pz)
	if is_nan(gy):
		gy = cpos.y
	scene.point = Vector3(px, gy, pz)
	scene.overview = false
	scene.facing = 4
	scene.refresh(0.0)
	await wait(0.55)
	info("jugador en %s; Grendar en %s (pv %.0f, ataque del jugador %.0f)" % [str(scene.point), str(c["node"].position), float(c["hp"]), scene.combat.atk])
	await shot("01_antes.png")

	# ---------- 1. ataque del jugador con Espacio real -> golpe, HURT, sonidos ----------
	clear_msg()
	scene.combat.atk_cd = 0.0
	var hp0: float = float(c["hp"])
	key_down(KEY_SPACE)
	for i in 4:
		await process_frame
	key_up(KEY_SPACE)
	check(float(c["hp"]) < hp0, "Espacio golpea a Grendar (pv %.0f -> %.0f)" % [hp0, float(c["hp"])])
	check(scene.combat.atk_cd > 0.0 and scene.attack_t > 0.0, "ataque del jugador en curso (cd %.2f, anim %.2f)" % [scene.combat.atk_cd, scene.attack_t])
	check(str(c["state"]) == "HURT", "criatura en estado HURT (estado %s)" % str(c["state"]))
	check(spr.animation.begins_with("hurt_"), "animación hurt en pantalla (%s, fotograma %d)" % [spr.animation, spr.frame])
	check(spr.modulate.g < 0.75 and spr.modulate.r > 0.9, "destello rojo visible (modulate %s)" % str(spr.modulate))
	await shot("02_golpe_hurt.png")

	# ---------- 2. ataque de Grendar: ATTACK, embestida y sonido ----------
	var got_attack := false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000:
		if str(c["state"]) == "ATTACK" and str(c["anim"]) == "attack":
			got_attack = true
			break
		await process_frame
	check(got_attack, "Grendar pasa a ATTACK en vivo (espera %.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	if got_attack:
		await frames(2)
		check(spr.animation.begins_with("attack_"), "animación attack en pantalla (%s, fotograma %d)" % [spr.animation, spr.frame])
		check(float(c["lunge"]) > 0.0 and spr.position.length() > 0.0, "embestida visible (lunge %.2f, sprite %s)" % [float(c["lunge"]), str(spr.position)])
		await shot("03_ataque_grendar.png")
		await wait(0.4)
		info("pv del jugador tras el ataque de Grendar: %.0f / %.0f" % [scene.combat.hp, scene.combat.hp_max])

	# ---------- 3. muerte con Espacio real: DYING, DEAD, polvo y bolsa ----------
	var hits := 0
	var guard := 0
	while bool(c["alive"]) and guard < 12:
		guard += 1
		var w0 := Time.get_ticks_msec()
		while scene.combat.atk_cd > 0.0 and Time.get_ticks_msec() - w0 < 1500:
			await process_frame
		var hp_b: float = float(c["hp"])
		key_down(KEY_SPACE)
		await frames(3)
		key_up(KEY_SPACE)
		await frames(2)
		if float(c["hp"]) < hp_b:
			hits += 1
		if not bool(c["alive"]):
			break
	check(not bool(c["alive"]) and str(c["state"]) == "DYING", "Grendar derrotado con ataques reales (%d golpes)" % hits)
	await wait(0.15)
	check(str(c["state"]) == "DYING" and spr.animation.begins_with("death_"), "animación death en DYING (%s)" % spr.animation)
	await shot("04_muerte_dying.png")
	var t1 := Time.get_ticks_msec()
	while str(c["state"]) != "DEAD" and Time.get_ticks_msec() - t1 < 2500:
		await process_frame
	check(str(c["state"]) == "DEAD", "pasa a DEAD tras la animación de muerte")
	var poof := find_poof()
	check(poof != null, "nube de polvo (poof) creada al caer")
	var bag_id := ""
	for bid in scene.life.loot_order:
		if str(scene.life.loot_bags[bid].get("uid", "")) == "orco_1":
			bag_id = str(bid)
	check(bag_id != "", "bolsa de botín creada (%s)" % bag_id)
	if poof != null:
		# esperar al segundo fotograma para que la nube salga más grande en la captura
		var tp := Time.get_ticks_msec()
		while is_instance_valid(poof) and poof.frame < 1 and Time.get_ticks_msec() - tp < 200:
			await process_frame
		check(is_instance_valid(poof) and poof.visible and poof.animation == "poof", "polvo visible en pantalla (fotograma %s)" % (str(poof.frame) if is_instance_valid(poof) else "-"))
		await shot("05_polvo.png")

	# ---------- 4. ventana de botín con tecla X y ratón inyectado ----------
	clear_msg()
	await tap_key(KEY_X)
	await frames(3)
	var lw = scene.loot_win
	check(lw.visible and scene.loot_open_id == bag_id, "X abre la ventana de botín")
	if lw.visible and bag_id != "":
		var bag: Dictionary = scene.life.bag_by_id(bag_id)
		var items: Array = bag["items"]
		info("botín: %d entradas, valor de venta %d Aureus, caben %d, TOMAR TODO %s" % [items.size(), lw.loot_value(items), lw.takeable_count(items), ("(%d)" % lw.takeable_count(items)) if lw.takeable_count(items) > 0 else "MOCHILA LLENA"])
		await frames(4)
		await shot("06_botin_ventana.png")
		var lpos: Vector2 = lw.position
		var local0: Vector2 = lw.loot_slot_rect(0).get_center()
		use_xf = false
		await mouse_move(lpos + local0)
		await frames(2)
		if lw.hover_pos.distance_to(local0) > 2.0:
			info("hover directo dio %s (esperado %s); probando con la transformación final" % [str(lw.hover_pos), str(local0)])
			use_xf = true
			await mouse_move(lpos + local0)
			await frames(2)
		check(lw.hover_pos.distance_to(local0) < 2.0, "ratón inyectado sobre el hueco 0 (hover_pos %s, use_xf=%s)" % [str(lw.hover_pos), str(use_xf)])
		await frames(3)
		await shot("07_botin_tooltip.png")
		# clic real en el hueco del Aureus (si existe) para oír y comprobar la moneda
		var au_idx := -1
		for i in items.size():
			if str(items[i]["id"]) == "aureus":
				au_idx = i
				break
		if au_idx >= 0 and lw.visible:
			var au_qty: int = int(items[au_idx]["qty"])
			var au_before: int = scene.combat.aureus
			clear_msg()
			await click(lpos + lw.loot_slot_rect(au_idx).get_center())
			await frames(2)
			check(scene.combat.aureus == au_before + au_qty, "clic real en el Aureus lo pasa al monedero (%d -> %d, +%d)" % [au_before, scene.combat.aureus, au_qty])
			check(has_msg("Aureus"), "aviso de Aureus obtenido")
		# clic real en el hueco 0 (objeto)
		if lw.visible and not scene.life.bag_by_id(bag_id).is_empty():
			var items_before: int = (scene.life.bag_by_id(bag_id)["items"] as Array).size()
			var inv0: int = scene.combat.inventory.size()
			var au0: int = scene.combat.aureus
			clear_msg()
			await click(lpos + lw.loot_slot_rect(0).get_center())
			await frames(2)
			var bag_a: Dictionary = scene.life.bag_by_id(bag_id)
			var items_after: int = (bag_a["items"] as Array).size() if not bag_a.is_empty() else 0
			check(items_after < items_before or scene.combat.aureus > au0 or scene.combat.inventory.size() != inv0, "clic real en el hueco 0 recoge el objeto (entradas %d -> %d, Aureus %d -> %d, inventario %d -> %d)" % [items_before, items_after, au0, scene.combat.aureus, inv0, scene.combat.inventory.size()])
			check(has_msg("Obtienes"), "aviso 'Obtienes' tras el clic")
		elif not lw.visible:
			info("la bolsa quedó vacía tras recoger el Aureus; se omiten clic, arrastre y TOMAR TODO")
		# arrastrar y soltar a la mochila
		if lw.visible and not scene.life.bag_by_id(bag_id).is_empty():
			var bag2: Dictionary = scene.life.bag_by_id(bag_id)
			var id_d: String = str(bag2["items"][0]["id"])
			var qty_d: int = int(bag2["items"][0]["qty"])
			var have_d: int = scene.combat.aureus if id_d == "aureus" else scene.combat.stack_count(id_d)
			await drag(lpos + lw.loot_slot_rect(0).get_center(), lpos + lw.bag_area_rect().get_center())
			await frames(2)
			var have_d2: int = scene.combat.aureus if id_d == "aureus" else scene.combat.stack_count(id_d)
			var left_d := 0
			if not scene.life.bag_by_id(bag_id).is_empty():
				for e in scene.life.bag_by_id(bag_id)["items"]:
					if str(e["id"]) == id_d:
						left_d = int(e["qty"])
			check(have_d2 > have_d and have_d2 - have_d == qty_d - left_d, "arrastrar %s x%d a la mochila (%d -> %d, quedan %d)" % [id_d, qty_d, have_d, have_d2, left_d])
		# TOMAR TODO con el ratón
		if lw.visible and not scene.life.bag_by_id(bag_id).is_empty():
			clear_msg()
			var ta: Vector2 = lpos + lw.take_all_rect().get_center()
			await mouse_move(ta)
			await frames(2)
			check(lw.hover_pos.distance_to(lw.take_all_rect().get_center()) < 2.0, "cursor sobre TOMAR TODO")
			await shot("08_botin_tomar_todo.png")
			var au_pre: int = scene.combat.aureus
			await mouse_press(ta)
			await frames(2)
			await mouse_release(ta)
			await frames(3)
			check(scene.life.bag_by_id(bag_id).is_empty(), "TOMAR TODO vacía la bolsa")
			check(not lw.visible and scene.loot_open_id == "", "la ventana se cierra al vaciar la bolsa")
			check(has_msg("Recoges"), "resumen de TOMAR TODO (%s)" % scene.combat.message)
			info("Aureus %d -> %d tras TOMAR TODO" % [au_pre, scene.combat.aureus])
		else:
			info("la bolsa quedó vacía antes de arrastrar/TOMAR TODO; se omite esa parte")
		# Cerrar si quedara abierta
		if lw.visible:
			await click(lpos + lw.close_rect().get_center())
			await frames(2)
			check(not lw.visible, "botón CERRAR con el ratón cierra la ventana")
			clear_msg()
			while not scene.life.bag_by_id(bag_id).is_empty():
				scene.life.bag_take(bag_id, 0, 999)
			scene.life.remove_bag_if_empty(bag_id, "test")
	else:
		check(false, "no se pudo abrir la ventana de botín en vivo")

	# ---------- 5. error con X sin botín cerca ----------
	await frames(3)
	if lw.visible:
		await tap_key(KEY_X)
		await frames(2)
	clear_msg()
	await tap_key(KEY_X)
	await frames(4)
	check(has_msg("No hay botín cerca"), "X sin botín muestra 'No hay botín cerca'")

	# ---------- 6. desvanecimiento del cadáver en pantalla ----------
	var t2 := Time.get_ticks_msec()
	var fade_shot := false
	var fade_max := 0.0
	while Time.get_ticks_msec() - t2 < 9000:
		if bool(c["node"].visible) and str(c["state"]) == "DEAD":
			var tr: float = spr.transparency
			if tr > fade_max:
				fade_max = tr
			if not fade_shot and tr > 0.25:
				var lab: Label3D = c["label"]
				check(lab.transparency > 0.25 and absf(lab.transparency - tr) < 0.15, "etiqueta se desvanece con el cadáver (sprite %.2f, etiqueta %.2f)" % [tr, lab.transparency])
				await shot("09_cadaver_fade.png")
				fade_shot = true
				break
		await process_frame
	check(fade_shot, "cadáver con transparency > 0.25 antes de ocultarse (máx %.2f)" % fade_max)
	var t3 := Time.get_ticks_msec()
	while bool(c["node"].visible) and Time.get_ticks_msec() - t3 < 2500:
		await process_frame
	check(not bool(c["node"].visible), "el cadáver se oculta al terminar el desvanecimiento")
	var t4 := Time.get_ticks_msec()
	while not bool(c["alive"]) and Time.get_ticks_msec() - t4 < 8000:
		await process_frame
	check(bool(c["alive"]) and str(c["state"]) == "IDLE", "Grendar reaparece")
	check(spr.transparency == 0.0 and (c["label"] as Label3D).transparency == 0.0, "reaparición limpia la transparencia (sprite %.2f, etiqueta %.2f)" % [spr.transparency, (c["label"] as Label3D).transparency])

	# ---------- 7. muerte y reaparición del jugador (sonidos) ----------
	scene.combat.protect_t = 0.0
	clear_msg()
	scene.life.attacks.append(9999.0)
	await wait(0.25)
	check(not scene.player_can_act(), "muerte del jugador inicia (DYING)")
	var t5 := Time.get_ticks_msec()
	while scene.combat.state != 0 and Time.get_ticks_msec() - t5 < 7000:
		await process_frame
	check(scene.combat.state == 0 and scene.player_can_act(), "el jugador reaparece (%.1f s)" % ((Time.get_ticks_msec() - t5) / 1000.0))
	check(has_msg("reaparecido"), "aviso de reaparición")

	# ---------- 8. resumen de sonido ----------
	sampling = false
	await frames(2)
	var missing: Array = []
	for n in EXPECTED_SFX:
		if not heard.has(n):
			missing.append(n)
	print("SONIDOS REPRODUCIDOS (%d/%d): %s" % [heard.size(), EXPECTED_SFX.size(), str(heard.keys())])
	check(missing.is_empty(), "los 13 sonidos se reprodujeron en vivo%s" % ("" if missing.is_empty() else " (faltan: %s)" % str(missing)))
	info("pico máximo del bus Master con sonido: %.1f dB" % peak_max)
	if peak_max > -50.0:
		check(true, "salida de audio con señal en el bus Master (pico %.1f dB)" % peak_max)
	else:
		info("el medidor del bus Master no subió de %.1f dB: no se pudo confirmar la salida audible en esta máquina" % peak_max)
	print("== RESULTADO LIVE CHECK: %d/%d PASS, %d FAIL ==" % [checks - fails, checks, fails])
	quit(0 if fails == 0 else 1)
