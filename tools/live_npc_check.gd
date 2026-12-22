extends SceneTree
# Verificación en vivo de la Fase 3 (NPC, diálogos, misión, tienda e historias) con
# ventana real: carga preview.tscn, inyecta teclado y ratón por Input.parse_input_event,
# muestrea los sonidos que suenan y guarda capturas en LIVE_OUT.
# Uso (sin --headless; copiar a game/_live_npc_check.gd):
#   LIVE_OUT=<carpeta> tools/Godot_v4.8-stable_win64_console.exe --path game --script res://_live_npc_check.gd

const NEEDED_SFX := ["loot_open", "pickup", "aureus", "take_all", "swing", "hit", "creature_hurt", "creature_death"]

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


func option_index(win, opt_id: String) -> int:
	for i in win.options.size():
		if str(win.options[i]["id"]) == opt_id:
			return i
	return -1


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


# ---------- entrada inyectada ----------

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


func hover_local(win, local: Vector2, label: String) -> bool:
	var pos: Vector2 = win.position
	await mouse_move(pos + local)
	await frames(2)
	if win.hover_pos.distance_to(local) > 2.0:
		info("hover %s directo dio %s (esperado %s); probando con la transformación final" % [label, str(win.hover_pos), str(local)])
		use_xf = true
		await mouse_move(pos + local)
		await frames(2)
	return win.hover_pos.distance_to(local) < 2.0


func _initialize() -> void:
	out_dir = OS.get_environment("LIVE_OUT")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://_live_out")
	DirAccess.make_dir_recursive_absolute(out_dir)
	print("== LIVE CHECK FASE 3 ==")
	info("render: headless=%s display=%s" % [str(OS.has_feature("headless")), DisplayServer.get_name()])
	check(not OS.has_feature("headless"), "ejecución con ventana real (no headless)")
	preload("res://save_game.gd").disabled = true
	scene = load("res://preview.tscn").instantiate()
	root.add_child(scene)
	_sampler()
	await frames(15)
	scene.life.set_time(10.5)
	scene.life.set_weather("soleado")
	await frames(3)

	# ---------- 0. junto a Torvald, el herrero ----------
	var tor: Vector3 = scene.npc_pos("torvald")
	var stand := Vector3(tor.x + 1.7, 0.0, tor.z + 0.4)
	scene.point = stand
	scene.overview = false
	scene.facing = 6
	scene.refresh(0.0)
	await wait(0.6)
	check(scene.hud.near_hint.find("Torvald") >= 0, "HUD avisa de hablar con Torvald (%s)" % scene.hud.near_hint)
	info("Torvald en %s; jugador en %s" % [str(tor), str(scene.point)])
	await shot("10_cerca_torvald.png")

	# ---------- 1. Enter real abre el diálogo ----------
	var dw = scene.npc_win
	await tap_key(KEY_ENTER)
	await frames(3)
	check(dw.visible and scene.talk_npc_id == "torvald", "Enter abre el diálogo con Torvald")
	check(dw.npc_name == "Torvald" and dw.body.find("herrería") >= 0, "diálogo con nombre, título y saludo")
	info("diálogo: %s · %s · %d opciones %s" % [dw.npc_name, dw.npc_title, dw.options.size(), str(dw.options)])
	await frames(3)
	await shot("11_dialogo_torvald.png")

	# ---------- 2. ratón: hover y clic en la opción de misión ----------
	var qi: int = option_index(dw, "quest_offer")
	check(qi >= 0, "opción de misión presente")
	var qloc: Vector2 = dw.option_rect(qi).get_center()
	check(await hover_local(dw, qloc, "opción de misión"), "hover del ratón sobre la opción (use_xf=%s)" % str(use_xf))
	await click(dw.position + dw.option_rect(qi).get_center())
	await frames(3)
	check(dw.body.find("Grendar") >= 0 and option_index(dw, "quest_accept") == 0, "la oferta de misión se muestra en pantalla")
	await shot("12_mision_oferta.png")
	var ac_loc: Vector2 = dw.option_rect(0).get_center()
	await click(dw.position + ac_loc)
	await frames(3)
	check(scene.quests.status("caza_grendar") == "active", "aceptar la misión la deja activa")
	check(has_msg("Misión aceptada"), "aviso de misión aceptada")
	await shot("13_mision_aceptada.png")
	await tap_key(KEY_ESCAPE)
	await frames(2)
	check(not dw.visible and scene.talk_npc_id == "", "Esc cierra el diálogo")

	# ---------- 3. derrotar a Grendar con Espacio real: progreso de misión ----------
	var c = scene.life.creature_by_id["orco_1"]
	if not bool(c["alive"]) or str(c["state"]) == "DEAD":
		scene.life._respawn_creature(c)
	var cpos: Vector3 = c["node"].position
	var gy: float = scene.life.floor_at(cpos.x, cpos.z + 1.0)
	if is_nan(gy):
		gy = cpos.y
	scene.point = Vector3(cpos.x, gy, cpos.z + 1.0)
	scene.facing = 4
	scene.overview = false
	scene.refresh(0.0)
	await wait(0.5)
	clear_msg()
	var hits := 0
	var guard := 0
	while bool(c["alive"]) and guard < 14:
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
	check(not bool(c["alive"]), "Grendar derrotado con Espacio real (%d golpes)" % hits)
	check(scene.quests.kills("caza_grendar") == 1 and scene.quests.is_ready("caza_grendar"), "la derrota cuenta para la misión (1/1)")
	check(has_msg("Misión: La amenaza de Grendar"), "aviso de progreso de misión (%s)" % scene.combat.message)
	info("pv del jugador tras el combate: %.0f / %.0f" % [scene.combat.hp, scene.combat.hp_max])
	await wait(0.8)

	# ---------- 4. volver con Torvald y entregar con el ratón ----------
	scene.point = stand
	scene.facing = 2
	scene.refresh(0.0)
	await wait(0.55)
	await tap_key(KEY_ENTER)
	await frames(3)
	check(scene.talk_npc_id == "torvald" and dw.visible, "Enter reabre el diálogo con Torvald")
	var ci: int = option_index(dw, "quest_claim")
	check(ci >= 0, "Torvald ofrece entregar la misión (%d opciones %s)" % [dw.options.size(), str(dw.options)])
	await shot("14_entregar_mision.png")
	var au0: int = scene.combat.aureus
	await click(dw.position + dw.option_rect(ci).get_center())
	await frames(3)
	check(scene.quests.status("caza_grendar") == "done", "misión entregada (done)")
	check(scene.combat.aureus == au0 + 60, "recompensa de 60 Aureus (%d -> %d)" % [au0, scene.combat.aureus])
	check(has_msg("Misión completada"), "aviso de misión completada")
	await shot("15_mision_completada.png")
	var bi: int = option_index(dw, "bye")
	check(bi >= 0, "opción Adiós presente")
	if bi >= 0:
		await click(dw.position + dw.option_rect(bi).get_center())
		await frames(3)
	check(not dw.visible, "clic en Adiós cierra el diálogo")

	# ---------- 5. tienda: abrir, comprar daga y venderla con el ratón ----------
	await tap_key(KEY_ENTER)
	await frames(3)
	var si: int = option_index(dw, "shop")
	check(si >= 0, "opción Comprar y vender presente")
	await click(dw.position + dw.option_rect(si).get_center())
	await frames(3)
	var sh = scene.shop_win
	check(sh.visible and not dw.visible and scene.shop_npc_id == "torvald", "la tienda se abre desde el diálogo")
	info("tienda: %s · stock %d · Aureus %d" % [str(sh.shop_def().get("name", "")), sh.stock_items().size(), scene.combat.aureus])
	await shot("16_tienda.png")
	var b0: Vector2 = sh.buy_row_rect(0).get_center()
	check(await hover_local(sh, b0, "COMPRAR fila 0"), "hover del ratón sobre COMPRAR (use_xf=%s)" % str(use_xf))
	check(sh.hovered_item_id() == "daga", "fila 0 de COMPRAR = daga (%s)" % sh.hovered_item_id())
	await shot("17_tienda_hover.png")
	clear_msg()
	var aug: int = scene.combat.aureus
	var daga0: int = scene.combat.stack_count("daga")
	await click(sh.position + sh.buy_row_rect(0).get_center())
	await frames(3)
	check(scene.combat.stack_count("daga") == daga0 + 1 and scene.combat.aureus == aug - 18, "clic en COMPRAR: daga por 18 Aureus (%d -> %d)" % [aug, scene.combat.aureus])
	check(has_msg("Compras Daga de cazador"), "aviso de compra (%s)" % scene.combat.message)
	await shot("18_tienda_compra.png")
	var entries: Array = sh.sell_items()
	var di := -1
	for i in entries.size():
		if str(entries[i]["id"]) == "daga":
			di = i
			break
	check(di >= 0, "la daga aparece en VENDER (%d entradas)" % entries.size())
	if di >= 0:
		sh.sell_page = int(di / 8)
		await frames(2)
		var srow: Vector2 = sh.sell_row_rect(di % 8).get_center()
		check(await hover_local(sh, srow, "VENDER"), "hover del ratón sobre VENDER (use_xf=%s)" % str(use_xf))
		check(sh.hovered_item_id() == "daga", "la fila bajo el cursor es la daga")
		await shot("19_tienda_vender_hover.png")
		clear_msg()
		var aus: int = scene.combat.aureus
		await click(sh.position + sh.sell_row_rect(di % 8).get_center())
		await frames(3)
		check(scene.combat.aureus == aus + 7 and scene.combat.stack_count("daga") == 0, "clic en VENDER: daga por 7 Aureus (%d -> %d)" % [aus, scene.combat.aureus])
		check(has_msg("Vendes Daga de cazador"), "aviso de venta (%s)" % scene.combat.message)
		await shot("20_tienda_venta.png")
	await tap_key(KEY_ESCAPE)
	await frames(2)
	check(not sh.visible and scene.shop_npc_id == "", "Esc cierra la tienda")

	# ---------- 6. Maren, la cronista: historias de Grendar y Brokhar ----------
	var mar: Vector3 = scene.npc_pos("maren")
	scene.point = Vector3(mar.x - 0.9, 0.0, mar.z + 0.5)
	scene.refresh(0.0)
	await wait(0.6)
	check(scene.hud.near_hint.find("Maren") >= 0, "HUD avisa de hablar con Maren (%s)" % scene.hud.near_hint)
	await tap_key(KEY_ENTER)
	await frames(3)
	check(scene.talk_npc_id == "maren" and dw.visible, "Enter abre el diálogo con Maren")
	var gi: int = option_index(dw, "story_grendar")
	var gbi: int = option_index(dw, "story_brokhar")
	check(gi >= 0 and gbi >= 0, "Maren ofrece las historias de Grendar y Brokhar")
	if gi >= 0:
		await click(dw.position + dw.option_rect(gi).get_center())
		await frames(3)
		check(dw.body.find("Grendar nació") >= 0, "historia de Grendar en pantalla")
		await shot("21_maren_grendar.png")
		var bi2: int = option_index(dw, "back")
		if bi2 >= 0:
			await click(dw.position + dw.option_rect(bi2).get_center())
			await frames(3)
		gbi = option_index(dw, "story_brokhar")
		if gbi >= 0:
			await click(dw.position + dw.option_rect(gbi).get_center())
			await frames(3)
			check(dw.body.find("Brokhar vivía") >= 0, "historia de Brokhar en pantalla")
			await shot("22_maren_brokhar.png")
	await tap_key(KEY_ESCAPE)
	await frames(2)
	check(not dw.visible, "Esc cierra el diálogo de Maren")

	# ---------- 7. sonidos ----------
	sampling = false
	await frames(2)
	info("sonidos reproducidos (%d): %s" % [heard.size(), str(heard.keys())])
	var missing: Array = []
	for n in NEEDED_SFX:
		if not heard.has(n):
			missing.append(n)
	check(missing.is_empty(), "sonidos de NPC, tienda y combate reproducidos%s" % ("" if missing.is_empty() else " (faltan: %s)" % str(missing)))
	info("pico máximo del bus Master: %.1f dB" % peak_max)
	if peak_max > -50.0:
		check(true, "señal de audio en el bus Master (pico %.1f dB)" % peak_max)
	else:
		info("el medidor del bus Master no subió de %.1f dB" % peak_max)
	print("== RESULTADO LIVE NPC: %d/%d PASS, %d FAIL ==" % [checks - fails, checks, fails])
	quit(0 if fails == 0 else 1)
