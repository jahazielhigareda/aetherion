extends SceneTree
# Verificación real de pasos por superficie con 2 procesos (Fase E):
#   - anfitrión = oyente: queda quieto en un punto cercano (2-5 m) y oye los pasos del cliente
#     por el pool de AudioStreamPlayer3D (bus SFX, max_distance 15 m, unit_size 4, atenuación inversa);
#   - cliente = caminante: recibe del anfitrión el teletransporte de apoyo al inicio de cada tramo
#     (host_teleport_peer, la misma vía que R/N y la prueba de red) y camina/corre con W y Shift
#     inyectados de verdad en el juego (física, animación y envío c2s_state normales).
# Tramos: plaza (piedra), campo (hierba), terraza del campanario (madera), tarima del
# embarcadero (madera, pisable sobre el estanque), charco en la plaza con lluvia
# (step_charco_*) y campo mojado (capa step_mojado_*). Cada uno caminando y corriendo.
# Uso (copiar antes a game/_live_footsteps_check.gd):
#   TEST_ROLE=host   AETHERION_NET_PORT=7789 Godot --path game --script res://_live_footsteps_check.gd -- --host --name Monitor
#   TEST_ROLE=client AETHERION_NET_PORT=7789 Godot --path game --script res://_live_footsteps_check.gd -- --join 127.0.0.1 --name Caminante --user pasos_red --pass clave_pasos1
# El anfitrión usa una base temporal (TEST_SAVE_DIR o user://_test_footsteps_saves/srv_<ms>).
# En --headless el driver de audio es Dummy: los contadores y propiedades se comprueban igual,
# pero el pico real del bus SFX y el estado "playing" solo tienen sentido con ventana/audio real.

const SaveGame = preload("res://save_game.gd")
const Combat = preload("res://combat.gd")

var role := "client"
var fails := 0
var checks := 0
var scene = null
var headless := false
var routes: Array = []
var global_peak_db := -999.0
var audio_driver := ""


func check(cond: bool, nm: String) -> void:
	checks += 1
	if cond:
		print("PASS ", nm)
	else:
		fails += 1
		print("FAIL ", nm)


func wait_ms(cond: Callable, ms: int) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ms:
		if cond.call():
			return true
		await create_timer(0.02).timeout
	return cond.call()


func build_routes() -> Array:
	# Tramos rectos hacia +x (el cliente pone yaw = -PI/2 para que W avance hacia +x).
	return [
		{"id": "plaza_piedra_caminar", "surface": "piedra", "bank": "step_piedra_", "start": Vector2(-8.0, 4.0), "end": Vector2(-3.0, 4.0), "y": 0.0, "run": false, "rain": false, "puddle": false, "wet_layer": false, "observer": Vector2(-5.5, 8.0)},
		{"id": "plaza_piedra_correr", "surface": "piedra", "bank": "step_piedra_", "start": Vector2(-8.0, 4.0), "end": Vector2(-3.0, 4.0), "y": 0.0, "run": true, "rain": false, "puddle": false, "wet_layer": false, "observer": Vector2(-5.5, 8.0)},
		{"id": "campo_hierba_caminar", "surface": "hierba", "bank": "step_hierba_", "start": Vector2(-22.0, 28.0), "end": Vector2(-17.0, 28.0), "y": 0.0, "run": false, "rain": false, "puddle": false, "wet_layer": false, "observer": Vector2(-19.5, 31.5)},
		{"id": "campo_hierba_correr", "surface": "hierba", "bank": "step_hierba_", "start": Vector2(-22.0, 28.0), "end": Vector2(-17.0, 28.0), "y": 0.0, "run": true, "rain": false, "puddle": false, "wet_layer": false, "observer": Vector2(-19.5, 31.5)},
		{"id": "campo_pesado_correr", "surface": "hierba", "bank": "step_hierba_", "start": Vector2(-22.0, 28.0), "end": Vector2(-17.0, 28.0), "y": 0.0, "run": true, "rain": false, "puddle": false, "wet_layer": false, "observer": Vector2(-19.5, 31.5), "heavy": true},
		{"id": "terraza_madera_caminar", "surface": "madera", "bank": "step_madera_", "start": Vector2(-10.0, -24.6), "end": Vector2(-6.0, -24.6), "y": 1.8, "run": false, "rain": false, "puddle": false, "wet_layer": false, "observer": Vector2(-5.0, -22.6)},
		{"id": "terraza_madera_correr", "surface": "madera", "bank": "step_madera_", "start": Vector2(-10.0, -24.6), "end": Vector2(-6.0, -24.6), "y": 1.8, "run": true, "rain": false, "puddle": false, "wet_layer": false, "observer": Vector2(-5.0, -22.6)},
		{"id": "tarima_madera_caminar", "surface": "madera", "bank": "step_madera_", "start": Vector2(0.65, 47.7), "end": Vector2(2.75, 47.7), "y": 0.0, "run": false, "rain": false, "puddle": false, "wet_layer": false, "observer": Vector2(-1.2, 45.0)},
		{"id": "tarima_madera_correr", "surface": "madera", "bank": "step_madera_", "start": Vector2(0.65, 47.7), "end": Vector2(2.75, 47.7), "y": 0.0, "run": true, "rain": false, "puddle": false, "wet_layer": false, "observer": Vector2(-1.2, 45.0)},
		{"id": "charco_plaza_caminar", "surface": "puddle", "bank": "step_charco_", "start": Vector2(-10.35, -0.6546), "end": Vector2(-7.72, -0.6546), "y": 0.0, "run": false, "rain": true, "puddle": true, "wet_layer": false, "observer": Vector2(-9.0, 2.6)},
		{"id": "charco_plaza_correr", "surface": "puddle", "bank": "step_charco_", "start": Vector2(-10.35, -0.6546), "end": Vector2(-7.72, -0.6546), "y": 0.0, "run": true, "rain": true, "puddle": true, "wet_layer": false, "observer": Vector2(-9.0, 2.6)},
		{"id": "campo_mojado_caminar", "surface": "hierba", "bank": "step_hierba_", "start": Vector2(-22.0, 28.0), "end": Vector2(-17.0, 28.0), "y": 0.0, "run": false, "rain": true, "puddle": false, "wet_layer": true, "observer": Vector2(-19.5, 31.5)},
		{"id": "campo_mojado_correr", "surface": "hierba", "bank": "step_hierba_", "start": Vector2(-22.0, 28.0), "end": Vector2(-17.0, 28.0), "y": 0.0, "run": true, "rain": true, "puddle": false, "wet_layer": true, "observer": Vector2(-19.5, 31.5)},
	]


func _initialize() -> void:
	role = OS.get_environment("TEST_ROLE")
	if role == "":
		role = "client"
	headless = DisplayServer.get_name() == "headless"
	audio_driver = AudioServer.get_driver_name()
	if role == "host":
		SaveGame.disabled = false
		SaveGame.override_dir = OS.get_environment("TEST_SAVE_DIR")
		if SaveGame.override_dir == "":
			SaveGame.override_dir = "user://_test_footsteps_saves/srv_%d" % Time.get_ticks_msec()
	else:
		SaveGame.disabled = true
	scene = load("res://preview.tscn").instantiate()
	root.add_child(scene)
	for i in 8:
		await process_frame
	routes = build_routes()
	var ok := false
	if role == "host":
		ok = await run_host()
	else:
		ok = await run_client()
	print("LIVE_FOOTSTEPS ", role, " ", "PASS" if ok else "FAIL", " checks=", checks, " fails=", fails, " headless=", headless, " audio_driver=", audio_driver)
	quit(0 if ok else 1)


# ======================= ANFITRIÓN (OYENTE) =======================

func _drain_remote(st: Dictionary, sfx_bus: int) -> void:
	var fa = scene.footstep_audio
	if sfx_bus >= 0:
		var pk: float = AudioServer.get_bus_peak_volume_left_db(sfx_bus, 0)
		if pk > float(st["max_peak"]):
			st["max_peak"] = pk
		if pk > global_peak_db:
			global_peak_db = pk
	var seen: int = int(st["seen"])
	while seen < int(fa.remote_played):
		seen += 1
		st["seen"] = seen
		var rec := {
			"sample": str(fa.last_remote_sample),
			"surface": str(fa.last_remote_surface),
			"running": bool(fa.last_remote_running),
			"wet": bool(fa.last_remote_wet),
			"puddle": bool(fa.last_remote_puddle),
			"volume_db": float(fa.last_remote_volume_db),
			"pos": fa.last_remote_pos,
			"wet_sample": str(fa.last_wet_sample),
		}
		(st["steps"] as Array).append(rec)
		for p in fa.players_3d:
			if p == null or p.stream == null:
				continue
			if not p.playing:
				continue
			var ppos: Vector3 = p.global_position
			var d: float = Vector2(ppos.x - scene.point.x, ppos.z - scene.point.z).length()
			var vrec := {
				"bus": str(p.bus),
				"max_distance": float(p.max_distance),
				"unit_size": float(p.unit_size),
				"pos": ppos,
				"dist": d,
				"db": float(p.volume_db),
				"pitch": float(p.pitch_scale),
				"playing": true,
				"near_step": ppos.distance_to(fa.last_remote_pos) < 0.05,
				"step_pos": fa.last_remote_pos,
			}
			(st["voices"] as Array).append(vrec)
			if d < float(st["min_dist"]):
				st["min_dist"] = d
			if d > float(st["max_dist"]):
				st["max_dist"] = d


func _nominal_volume(ph: Dictionary) -> float:
	var fs = scene.footsteps
	if bool(ph["puddle"]):
		return float(fs.banks["puddle"]["volume_db"]) + (float(fs.run_boost_db) if bool(ph["run"]) else 0.0)
	return float(fs.surface_volume_db(str(ph["surface"]))) + (float(fs.run_boost_db) if bool(ph["run"]) else 0.0)


func host_run_phase(cp: int, ph: Dictionary, idx: int) -> void:
	var fa = scene.footstep_audio
	var ph_id: String = str(ph["id"])
	var obs: Vector2 = ph["observer"]
	var oy: float = scene.ground(obs.x, obs.y, float(ph["y"]))
	if is_inf(oy):
		oy = float(ph["y"])
	scene.warp_point(Vector3(obs.x, oy, obs.y))
	var start: Vector2 = ph["start"]
	var end: Vector2 = ph["end"]
	var sy: float = scene.ground(start.x, start.y, float(ph["y"]))
	if is_inf(sy):
		sy = float(ph["y"])
	scene.host_teleport_peer(cp, Vector3(start.x, sy, start.y))
	var st := {"seen": int(fa.remote_played), "steps": [], "voices": [], "max_peak": -999.0, "min_dist": 999.0, "max_dist": 0.0}
	var wet0: int = int(fa.wet_played)
	var pud0: int = int(fa.puddle_played)
	var rj0: int = int(fa.remote_jingle_played)
	var sfx_bus := AudioServer.get_bus_index("SFX")
	var t0 := Time.get_ticks_msec()
	var end_t := -1
	while Time.get_ticks_msec() - t0 < 15000:
		await process_frame
		_drain_remote(st, sfx_bus)
		var cur := Vector3.ZERO
		if scene.net_states.has(cp):
			cur = scene.net_states[cp].get("pos", Vector3.ZERO)
		var anim := ""
		if scene.remote_actors.has(cp):
			anim = str(scene.remote_actors[cp].get("anim", ""))
		var at_end: bool = Vector2(cur.x - end.x, cur.z - end.y).length() < 0.6 and absf(cur.y - float(ph["y"])) < 0.9
		if at_end and anim == "idle":
			if end_t < 0:
				end_t = Time.get_ticks_msec()
			if Time.get_ticks_msec() - end_t >= 300:
				break
		else:
			end_t = -1
	_drain_remote(st, sfx_bus)
	var wet_delta: int = int(fa.wet_played) - wet0
	var pud_delta: int = int(fa.puddle_played) - pud0
	var rj_delta: int = int(fa.remote_jingle_played) - rj0
	var steps: Array = st["steps"]
	var n: int = steps.size()
	var bad_bank := 0
	var bad_surface := 0
	var bad_run := 0
	var bad_vol := 0
	var bad_wet := 0
	var bad_pud := 0
	var nominal: float = _nominal_volume(ph)
	var want_bank: String = str(ph["bank"])
	var want_surface: String = str(ph["surface"])
	var want_run: bool = bool(ph["run"])
	var want_wet: bool = bool(ph["rain"])
	var want_pud: bool = bool(ph["puddle"])
	for s in steps:
		var sd: Dictionary = s
		if not str(sd["sample"]).begins_with(want_bank):
			bad_bank += 1
		if str(sd["surface"]) != want_surface:
			bad_surface += 1
		if bool(sd["running"]) != want_run:
			bad_run += 1
		if absf(float(sd["volume_db"]) - nominal) > float(scene.footsteps.volume_variation_db) + 0.05:
			bad_vol += 1
		if bool(sd["wet"]) != want_wet:
			bad_wet += 1
		if bool(sd["puddle"]) != want_pud:
			bad_pud += 1
	check(n >= 2, "H[%s]: pasos remotos oídos (%d)" % [ph_id, n])
	check(n > 0 and bad_bank == 0, "H[%s]: muestras %s* (%d malas)" % [ph_id, want_bank, bad_bank])
	check(n > 0 and bad_surface == 0, "H[%s]: superficie remota '%s' (%d malas)" % [ph_id, want_surface, bad_surface])
	check(n > 0 and bad_run == 0, "H[%s]: %s en todos los pasos (%d malos)" % [ph_id, "corriendo" if want_run else "caminando", bad_run])
	check(n > 0 and bad_vol == 0, "H[%s]: volumen nominal %.1f dB ±%.0f dB (%d malos)" % [ph_id, nominal, float(scene.footsteps.volume_variation_db), bad_vol])
	check(n > 0 and bad_wet == 0, "H[%s]: marca de mojado=%s (%d malas)" % [ph_id, str(want_wet), bad_wet])
	check(n > 0 and bad_pud == 0, "H[%s]: marca de charco=%s (%d malas)" % [ph_id, str(want_pud), bad_pud])
	if bool(ph["wet_layer"]):
		check(wet_delta >= 1 and str(fa.last_wet_sample).begins_with("step_mojado_"), "H[%s]: capa mojada del clima (%d, última %s)" % [ph_id, wet_delta, str(fa.last_wet_sample)])
	else:
		check(wet_delta == 0, "H[%s]: sin capa mojada (%d)" % [ph_id, wet_delta])
	if want_pud:
		check(pud_delta >= 1 and str(fa.last_puddle_sample).begins_with("step_charco_"), "H[%s]: chapoteo de charco (%d, última %s)" % [ph_id, pud_delta, str(fa.last_puddle_sample)])
	else:
		check(pud_delta == 0, "H[%s]: sin chapoteo de charco (%d)" % [ph_id, pud_delta])
	var want_heavy: bool = bool(ph.get("heavy", false))
	if want_heavy:
		check(rj_delta >= 1 and str(fa.last_remote_jingle_sample).begins_with("step_tintineo_"), "H[%s]: tintineo remoto de equipo pesado (%d, última %s)" % [ph_id, rj_delta, str(fa.last_remote_jingle_sample)])
	else:
		check(rj_delta == 0, "H[%s]: sin tintineo remoto (%d)" % [ph_id, rj_delta])
	var voices: Array = st["voices"]
	var v_props := not voices.is_empty()
	var v_near := false
	var v_playing := false
	for v in voices:
		var vd: Dictionary = v
		if str(vd["bus"]) != str(scene.footsteps.step_bus) or absf(float(vd["max_distance"]) - float(scene.footsteps.max_distance)) > 0.01 or absf(float(vd["unit_size"]) - 4.0) > 0.01:
			v_props = false
		if bool(vd.get("playing", false)):
			v_playing = true
		if bool(vd.get("near_step", false)):
			v_near = true
	check(v_props, "H[%s]: voces 3D en bus %s, max_distance %.0f m, unit_size 4" % [ph_id, str(scene.footsteps.step_bus), float(scene.footsteps.max_distance)])
	check(v_near, "H[%s]: voz 3D colocada en la posición del paso remoto" % ph_id)
	if audio_driver.to_lower().find("dummy") < 0:
		check(v_playing, "H[%s]: reproductor 3D reproduciendo de verdad (driver %s)" % [ph_id, audio_driver])
	else:
		check(v_playing or not voices.is_empty(), "H[%s]: voces 3D registradas (driver Dummy sin salida real)" % ph_id)
	check(n > 0 and float(st["max_dist"]) <= float(scene.footsteps.max_distance) + 0.01 and float(st["max_dist"]) >= 2.0 and float(st["min_dist"]) >= 0.5, "H[%s]: distancia al oyente entre %.2f y %.2f m (máx. %.0f m)" % [ph_id, float(st["min_dist"]), float(st["max_dist"]), float(scene.footsteps.max_distance)])
	var sample_names: Array = []
	var vols: Array = []
	for s in steps.slice(0, 3):
		var sd2: Dictionary = s
		sample_names.append(str(sd2["sample"]))
		vols.append(snappedf(float(sd2["volume_db"]), 0.1))
	print("HOST_PHASE %s idx=%d pasos=%d muestras=%s vol_db=%s dist=[%.2f,%.2f] pico_sfx=%.1f" % [ph_id, idx, n, str(sample_names), str(vols), float(st["min_dist"]), float(st["max_dist"]), float(st["max_peak"])])


func run_host() -> bool:
	var fa = scene.footstep_audio
	var sfx = scene.sfx
	var life = scene.life
	check(fa != null and sfx != null, "H: footstep_audio y sfx creados")
	var sfx_i := AudioServer.get_bus_index("SFX")
	if sfx_i >= 0:
		print("INFO bus SFX idx=%d mute=%s vol=%.1f dB" % [sfx_i, str(AudioServer.is_bus_mute(sfx_i)), float(AudioServer.get_bus_volume_db(sfx_i))])
	check(fa != null and fa.players_3d.size() == 8, "H: pool de 8 voces 3D")
	check(not SaveGame.disabled and scene.accounts_enabled(), "H: cuentas activas en base temporal")
	var cp := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 45000:
		if scene.remote_actors.size() >= 1 and scene.net_states.size() >= 1:
			var c0: int = int(scene.remote_actors.keys()[0])
			if str(scene.peer_vitals.get(c0, {}).get("account_state", "")) == "ok":
				cp = c0
				break
		await create_timer(0.05).timeout
	check(cp > 1 and str(scene.peer_vitals.get(cp, {}).get("account", "")) == "pasos_red", "H: cliente conectado y autenticado (pid %d, cuenta %s)" % [cp, str(scene.peer_vitals.get(cp, {}).get("account", ""))])
	if cp <= 1:
		return false
	check(await wait_ms(func(): return scene.net_states.has(cp) and str(scene.net_states[cp].get("anim", "")) == "idle", 10000), "H: cliente en reposo antes de empezar")
	var rain_started := false
	for i in routes.size():
		var ph: Dictionary = routes[i]
		if bool(ph["rain"]) and not rain_started:
			life.set_weather("lluvia")
			rain_started = true
			var wet_ok: bool = await wait_ms(func(): return scene._weather_wet() and float(scene.town.puddle) >= 0.55 and float(life.rain_amount) >= 0.75, 25000)
			check(wet_ok, "H: lluvia activa y charcos con agua (rain=%.2f, puddle=%.2f)" % [float(life.rain_amount), float(scene.town.puddle)])
			await create_timer(1.5).timeout
		await host_run_phase(cp, ph, i)
	await create_timer(0.4).timeout
	var real_audio: bool = audio_driver.to_lower().find("dummy") < 0
	if real_audio:
		check(global_peak_db > -60.0, "H: el bus SFX registra señal real de los pasos (pico %.1f dB, driver %s)" % [global_peak_db, audio_driver])
	else:
		print("INFO peak SFX en driver Dummy: %.1f dB" % global_peak_db)
	print("INFO resumen anfitrión: pico SFX %.1f dB, driver %s, headless=%s" % [global_peak_db, audio_driver, str(headless)])
	return fails == 0


# ======================= CLIENTE (CAMINANTE) =======================

func _key(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)


func client_run_phase(ph: Dictionary, idx: int) -> void:
	var fa = scene.footstep_audio
	var sfx = scene.sfx
	var ph_id: String = str(ph["id"])
	var start: Vector2 = ph["start"]
	var end: Vector2 = ph["end"]
	var want_y: float = float(ph["y"])
	var reached: bool = await wait_ms(func(): return Vector2(scene.point.x - start.x, scene.point.z - start.y).length() < 0.45 and absf(scene.point.y - want_y) < 0.8, 30000)
	check(reached, "C[%s]: llevado al inicio del tramo por el anfitrión (%.2f, %.2f, %.2f)" % [ph_id, scene.point.x, scene.point.y, scene.point.z])
	if not reached:
		return
	if bool(ph["rain"]):
		var ready: bool = await wait_ms(func(): return scene._weather_wet() and float(scene.town.puddle) >= float(scene.footsteps.puddle_threshold) + 0.05, 30000)
		check(ready, "C[%s]: lluvia y charcos activos en el cliente (puddle=%.2f)" % [ph_id, float(scene.town.puddle)])
	scene.yaw = -PI / 2.0
	var heavy_want: bool = bool(ph.get("heavy", false))
	var prev_armor: String = str(scene.combat.equipped.get("armadura", ""))
	if heavy_want:
		scene.combat.equipped["armadura"] = "coraza_placas"
		await create_timer(0.15).timeout
	var loc0: int = int(fa.local_played)
	var wet0: int = int(fa.wet_played)
	var pud0: int = int(fa.puddle_played)
	var calls0: int = int(sfx.play_calls)
	_key(KEY_W, true)
	if bool(ph["run"]):
		_key(KEY_SHIFT, true)
	var t0 := Time.get_ticks_msec()
	var dist: float = absf(end.x - start.x)
	var speed: float = 7.4 if bool(ph["run"]) else 4.5
	var limit_ms: int = int((dist / speed) * 1000.0) + 2500
	while Time.get_ticks_msec() - t0 < limit_ms:
		await process_frame
		if scene.point.x >= end.x - 0.06:
			break
	var end_pt: Vector3 = scene.point
	_key(KEY_W, false)
	if bool(ph["run"]):
		_key(KEY_SHIFT, false)
	if heavy_want:
		scene.combat.equipped["armadura"] = prev_armor
	await create_timer(0.35).timeout
	var steps: int = int(fa.local_played) - loc0
	var wet_d: int = int(fa.wet_played) - wet0
	var pud_d: int = int(fa.puddle_played) - pud0
	var calls_d: int = int(sfx.play_calls) - calls0
	var at_end: bool = Vector2(end_pt.x - end.x, end_pt.z - end.y).length() < 0.4
	check(at_end, "C[%s]: recorrió el tramo hasta el final (%.2f, %.2f, %.2f)" % [ph_id, end_pt.x, end_pt.y, end_pt.z])
	check(steps >= 2, "C[%s]: pasos locales generados al %s (%d)" % [ph_id, "correr" if bool(ph["run"]) else "caminar", steps])
	check(steps > 0 and str(fa.last_local_sample).begins_with(str(ph["bank"])), "C[%s]: muestra local %s* (%s)" % [ph_id, str(ph["bank"]), str(fa.last_local_sample)])
	check(steps > 0 and str(fa.last_local_surface) == str(ph["surface"]), "C[%s]: superficie local '%s' (%s)" % [ph_id, str(ph["surface"]), str(fa.last_local_surface)])
	check(steps > 0 and bool(fa.last_local_running) == bool(ph["run"]), "C[%s]: modo local %s" % [ph_id, "corriendo" if bool(ph["run"]) else "caminando"])
	check(steps > 0 and bool(fa.last_local_wet) == bool(ph["rain"]), "C[%s]: mojado local=%s" % [ph_id, str(bool(ph["rain"]))])
	check(steps > 0 and bool(fa.last_local_puddle) == bool(ph["puddle"]), "C[%s]: charco local=%s" % [ph_id, str(bool(ph["puddle"]))])
	if bool(ph["wet_layer"]):
		check(wet_d >= 1 and str(fa.last_wet_sample).begins_with("step_mojado_"), "C[%s]: capa mojada local (%d, última %s)" % [ph_id, wet_d, str(fa.last_wet_sample)])
	else:
		check(wet_d == 0, "C[%s]: sin capa mojada local (%d)" % [ph_id, wet_d])
	if bool(ph["puddle"]):
		check(pud_d >= 1, "C[%s]: chapoteo local en charco (%d, última %s)" % [ph_id, pud_d, str(fa.last_puddle_sample)])
	else:
		check(pud_d == 0, "C[%s]: sin chapoteo local (%d)" % [ph_id, pud_d])
	check(steps > 0 and bool(fa.last_local_heavy) == heavy_want, "C[%s]: marca local de equipo pesado=%s" % [ph_id, str(heavy_want)])
	if heavy_want:
		check(int(fa.jingle_played) > 0 and str(fa.last_jingle_sample).begins_with("step_tintineo_"), "C[%s]: tintineo local de equipo pesado (%s)" % [ph_id, str(fa.last_jingle_sample)])
	check(calls_d >= steps and not bool(sfx.last_was_ui), "C[%s]: reproductores 2D del bus SFX usados (%d llamadas, sin UI)" % [ph_id, calls_d])
	print("CLIENT_PHASE %s idx=%d pasos=%d última=%s capa_mojada=%d charco=%d" % [ph_id, idx, steps, str(fa.last_local_sample), wet_d, pud_d])


func run_client() -> bool:
	var fa = scene.footstep_audio
	check(fa != null, "C: footstep_audio creado en el cliente")
	check(scene.net_mode == "join" and scene.life.server_driven, "C: modo cliente con estado autoritativo")
	check(await wait_ms(func(): return scene.account_state == "ok", 15000), "C: sesión iniciada (pasos_red)")
	check(await wait_ms(func(): return scene.remote_actors.has(1), 15000), "C: anfitrión visible")
	check(await wait_ms(func(): return scene.player_can_act() and scene.combat.state == Combat.State.ALIVE, 10000), "C: jugador local vivo y puede actuar")
	for i in routes.size():
		var ph: Dictionary = routes[i]
		await client_run_phase(ph, i)
	# Dar tiempo al anfitrión a cerrar sus comprobaciones antes de salir.
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 6000 and scene.net_mode == "join":
		await create_timer(0.1).timeout
	return fails == 0
