extends SceneTree
# Verificación en vivo con 2 procesos de los efectos pixelfx en red (Fase E).
#   TEST_ROLE=host Godot --path game --script res://_live_fx_check.gd -- --host --name Monitor
#   TEST_ROLE=client Godot --path game --script res://_live_fx_check.gd -- --join 127.0.0.1 --name Golpeador --user efectos_red --pass clave_fx1
# El anfitrión usa una base temporal, congela a lobo_1 con 500 PV junto al cliente (sin velocidad,
# sin rango de ataque ni aggro) y espera: el cliente golpea dos veces (el segundo golpe es letal
# porque el anfitrión baja la vida de lobo_1 a 1). Después el anfitrión derriba al cliente.
# Cada proceso comprueba los efectos que le tocan (doble tajo, destello, crítico, humo, moneda,
# desintegración y rayo de reaparición) y, con ventana real, guarda capturas en LIVE_OUT.
# Copiar a game/_live_fx_check.gd y borrar tras la prueba.

const SaveGame = preload("res://save_game.gd")

var role := "client"
var fails := 0
var checks := 0
var scene = null
var fm = null
var out_dir := ""
var headless := false
var seen := {}
var tgt_c: Dictionary = {}


func check(cond: bool, nm: String) -> void:
	checks += 1
	if cond:
		print("PASS ", nm)
	else:
		fails += 1
		print("FAIL ", nm)


func wait(sec: float) -> void:
	await create_timer(sec).timeout


func scan_fx() -> Array:
	var ids: Array = fm.active_ids() if fm != null else []
	for id in ids:
		seen[str(id)] = true
	return ids


func active_now(id: String) -> bool:
	return fm != null and fm.active_ids().has(id)


func poll(cond: Callable, timeout: float) -> bool:
	var t := 0.0
	while t < timeout:
		scan_fx()
		if cond.call():
			return true
		await create_timer(0.02).timeout
		t += 0.02
	scan_fx()
	return cond.call()


func watch(ids: Array, timeout: float) -> bool:
	var t := 0.0
	while t < timeout:
		scan_fx()
		var ok := true
		for id in ids:
			if not seen.has(str(id)):
				ok = false
		if ok:
			return true
		await create_timer(0.02).timeout
		t += 0.02
	scan_fx()
	for id in ids:
		if not seen.has(str(id)):
			return false
	return true


func wait_active(id: String, timeout: float) -> bool:
	return await poll(func(): return active_now(id), timeout)


func shot(nm: String) -> void:
	if headless or out_dir == "":
		return
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null:
		print("INFO captura ", nm, " sin imagen")
		return
	var err := img.save_png(out_dir.path_join(nm))
	print("INFO captura %s err=%d" % [nm, err])


func _initialize() -> void:
	role = OS.get_environment("TEST_ROLE")
	if role == "":
		role = "client"
	headless = DisplayServer.get_name() == "headless"
	out_dir = OS.get_environment("LIVE_OUT")
	if role == "host":
		SaveGame.disabled = false
		SaveGame.override_dir = OS.get_environment("AETHERION_TEST_SAVE_DIR")
		if SaveGame.override_dir == "":
			SaveGame.override_dir = "user://_test_fx_saves/srv_%d" % Time.get_ticks_msec()
	else:
		SaveGame.disabled = true
	scene = load("res://preview.tscn").instantiate()
	root.add_child(scene)
	for i in 10:
		await process_frame
	fm = root.get_node_or_null("FxManager")
	var ok := false
	if role == "host":
		ok = await run_host()
	else:
		ok = await run_client()
	print("LIVEFX %s %s checks=%d fails=%d seen=%s" % [role, "PASS" if ok else "FAIL", checks, fails, str(seen.keys())])
	quit(0 if ok else 1)


# ---------- anfitrión ----------

func c_hp() -> float:
	return float(tgt_c.get("hp", 0.0)) if not tgt_c.is_empty() else 0.0


func c_state() -> String:
	return str(tgt_c.get("state", "")) if not tgt_c.is_empty() else ""


func c_node_pos() -> Vector3:
	if tgt_c.is_empty() or not tgt_c.has("node"):
		return Vector3.INF
	return (tgt_c["node"] as Node3D).position


func free_spot_near(center: Vector3, offsets: Array) -> Vector3:
	for off in offsets:
		var x: float = center.x + float(off.x)
		var z: float = center.z + float(off.y)
		if scene.town.blocked(x, z):
			continue
		var gy: float = scene.ground(x, z, 0.0)
		if is_inf(gy) or is_nan(gy):
			continue
		return Vector3(x, gy, z)
	return center


func run_host() -> bool:
	check(not SaveGame.disabled and scene.accounts_enabled(), "H: cuentas de cliente activas en el anfitrión")
	check(fm != null and scene.life != null and scene.town != null, "H: FxManager, criaturas y pueblo presentes")
	if fm == null or scene.life == null:
		return false
	var pid := 0
	var t := 0.0
	while t < 45.0:
		for p in scene.peer_vitals.keys():
			var pv: Dictionary = scene.peer_vitals[p]
			if str(pv.get("account_state", "")) == "ok" and str(pv.get("account", "")) == "efectos_red" and scene.net_states.has(p):
				pid = int(p)
		if pid > 0:
			break
		await create_timer(0.1).timeout
		t += 0.1
	check(pid > 0, "H: cliente efectos_red conectado y autenticado (pid %d)" % pid)
	if pid == 0:
		return false

	# Congelar a lobo_1: quieto, sin aggro y con 500 PV para que el primer golpe no lo mate.
	tgt_c = scene.life.creature_by_id.get("lobo_1", {})
	check(not tgt_c.is_empty() and c_state() != "DEAD", "H: lobo_1 vivo al inicio de la prueba")
	if tgt_c.is_empty():
		return false
	tgt_c["state"] = "IDLE"
	tgt_c["aggro"] = false
	tgt_c["target_pid"] = 0
	tgt_c["wait"] = 9999.0
	tgt_c["aggro_range"] = 0.0
	tgt_c["speed"] = 0.0
	tgt_c["attack_range"] = 0.0
	tgt_c["hp"] = 500.0
	await create_timer(0.1).timeout
	var cp := c_node_pos()
	check(is_finite(cp.x) and c_hp() == 500.0, "H: lobo_1 congelado a 500 PV en (%.1f, %.1f, %.1f)" % [cp.x, cp.y, cp.z])

	# Colocar al cliente a ~1,3 m de la criatura y al anfitrión mirando desde el sur.
	var spot := free_spot_near(cp, [Vector2(0.0, 1.3), Vector2(1.2, 0.8), Vector2(-1.2, 0.8), Vector2(0.9, -1.1), Vector2(-0.9, -1.1), Vector2(0.0, 1.7), Vector2(1.6, 0.0), Vector2(-1.6, 0.0)])
	var host_spot := free_spot_near(cp, [Vector2(0.7, 3.8), Vector2(-0.7, 3.8), Vector2(0.0, 4.0), Vector2(1.2, 4.4), Vector2(-1.2, 4.4), Vector2(0.0, 4.6)])
	scene.warp_point(host_spot)
	scene.yaw = 0.0
	scene.refresh(0.0)
	await wait(0.2 if headless else 0.9)
	scene.host_teleport_peer(pid, spot)
	var tp_ok: bool = await poll(func(): return scene.net_states.has(pid) and Vector2(scene.net_states[pid]["pos"].x - spot.x, scene.net_states[pid]["pos"].z - spot.z).length() < 0.6, 15.0)
	check(tp_ok, "H: cliente teletransportado junto a lobo_1 (%.2f m)" % Vector2(spot.x - cp.x, spot.z - cp.z).length())
	check(c_dist_host() <= 5.0, "H: distancia de vista anfitrión–lobo_1 de %.2f m" % c_dist_host())
	if not tp_ok:
		return false

	# Primer golpe del cliente (no letal).
	var first_ok: bool = await poll(func(): return c_hp() < 499.0 and c_hp() >= 1.0 and c_state() != "DEAD", 25.0)
	check(first_ok, "H: recibe el primer golpe del cliente (lobo_1 con %.0f PV)" % c_hp())
	if not first_ok:
		return false
	var hit_active: bool = await wait_active("hit_spark", 0.6)
	await wait(0.08)
	await shot("host_01_golpe.png")
	check(await watch(["double_slash", "hit_spark"], 1.0), "H: ve el golpe (doble tajo y destello)")
	check(hit_active or seen.has("hit_spark"), "H: el destello está activo para la captura")

	# Segundo golpe: el anfitrión deja a lobo_1 con 1 PV y sin aggro para que el golpe sea letal.
	tgt_c["hp"] = 1.0
	tgt_c["aggro"] = false
	tgt_c["target_pid"] = 0
	tgt_c["speed"] = 0.0
	tgt_c["attack_range"] = 0.0
	var kill_ok: bool = await poll(func(): return c_state() == "DYING" or c_state() == "DEAD", 25.0)
	check(kill_ok, "H: recibe el segundo golpe y lobo_1 cae (%s)" % c_state())
	if not kill_ok:
		return false
	var crit_active: bool = await wait_active("crit_hit", 0.8)
	await wait(0.10)
	await shot("host_02_golpe_mortal.png")
	check(await watch(["double_slash", "hit_spark", "crit_hit"], 1.0), "H: ve el golpe mortal (crítico e impacto)")
	check(crit_active or seen.has("crit_hit"), "H: el crítico está activo para la captura")

	# Muerte de lobo_1: humo y moneda del botín nuevo.
	var dead_ok: bool = await poll(func(): return c_state() == "DEAD", 3.0)
	check(dead_ok, "H: lobo_1 pasa a cadáver (DEAD)")
	var poof_active: bool = await wait_active("poof", 1.2)
	await wait(0.18)
	await shot("host_03_humo_muerte.png")
	check(poof_active and await watch(["poof"], 1.0), "H: ve la nube de humo de la muerte")
	check(await watch(["coin_spin"], 2.5), "H: ve la moneda del botín nuevo")
	check(not scene.life.loot_bags.is_empty(), "H: el botín de lobo_1 quedó en el suelo (%d bolsas)" % scene.life.loot_bags.size())

	# Muerte del cliente: desintegración local en el anfitrión.
	await wait(0.5)
	var v: Dictionary = scene.peer_vitals[pid]
	check(str(v.get("state", "")) == "ALIVE", "H: el cliente sigue vivo antes del golpe letal del anfitrión")
	v["protect_t"] = 0.0
	v["hp"] = 1.0
	scene._host_damage_peer(pid, 999.0)
	var dying_ok: bool = await poll(func(): return str(v.get("state", "")) == "DYING", 3.0)
	check(dying_ok, "H: el cliente pasa a DYING tras el golpe del anfitrión")
	var dis_active: bool = await wait_active("disintegrate", 1.0)
	await wait(0.3)
	await shot("host_04_desintegracion_cliente.png")
	check(dis_active and await watch(["disintegrate"], 1.0), "H: ve la desintegración del cliente al morir")

	# El cliente termina sus comprobaciones y se desconecta.
	check(await poll(func(): return scene.net_states.is_empty(), 30.0), "H: el cliente termina y se desconecta")
	check(fm.missing.is_empty(), "H: ninguna hoja de efecto en missing")
	return fails == 0


func c_dist_host() -> float:
	var cp := c_node_pos()
	if not is_finite(cp.x):
		return 9999.0
	return Vector2(cp.x - scene.point.x, cp.z - scene.point.z).length()


# ---------- cliente ----------

func cl_creature() -> Dictionary:
	if scene == null or scene.life == null:
		return {}
	return scene.life.creature_by_id.get("lobo_1", {})


func cl_dist() -> float:
	var cc: Dictionary = cl_creature()
	if cc.is_empty() or not cc.has("node"):
		return 9999.0
	var np: Vector3 = (cc["node"] as Node3D).position
	return Vector2(np.x - scene.point.x, np.z - scene.point.z).length()


func cl_state_code() -> String:
	if scene == null or scene.combat == null:
		return ""
	return str(scene.combat.state_code())


func cl_cd() -> float:
	if scene == null or scene.combat == null:
		return 99.0
	return float(scene.combat.atk_cd)


func cl_creature_hp() -> float:
	var cc: Dictionary = cl_creature()
	return float(cc.get("hp", 0.0)) if not cc.is_empty() else 0.0


func cl_creature_state() -> String:
	var cc: Dictionary = cl_creature()
	return str(cc.get("state", "")) if not cc.is_empty() else ""


func run_client() -> bool:
	check(fm != null, "C: FxManager presente")
	if fm == null:
		return false
	check(await poll(func(): return str(scene.account_state) == "ok", 35.0), "C: sesión de cuenta aceptada por el anfitrión")
	check(await poll(func(): return not cl_creature().is_empty(), 15.0), "C: mundo y criaturas recibidos")
	check(await poll(func(): return cl_state_code() == "ALIVE" and cl_dist() <= 2.0, 25.0), "C: el anfitrión lo sitúa junto a lobo_1 (%.2f m)" % cl_dist())
	if cl_creature().is_empty() or cl_dist() > 2.0:
		return false
	# Esperar a que llegue el estado congelado (500 PV) y a que el arma esté lista.
	check(await poll(func(): return cl_creature_hp() >= 499.0 and cl_creature_state() != "DEAD" and cl_cd() <= 0.0, 8.0), "C: lobo_1 sincronizado con 500 PV (%.0f)" % cl_creature_hp())
	await wait(0.2 if headless else 0.7)
	if cl_cd() > 0.0:
		await poll(func(): return cl_cd() <= 0.0, 3.0)

	# Primer golpe (no letal).
	var hp_before := cl_creature_hp()
	scene.do_attack()
	var hit_active: bool = await wait_active("hit_spark", 3.0)
	await wait(0.08)
	await shot("client_01_golpe.png")
	check(hit_active and await watch(["double_slash", "hit_spark"], 1.0), "C: ve el golpe (doble tajo y destello)")
	check(await poll(func(): return cl_creature_hp() < hp_before and cl_creature_state() != "DEAD", 3.0), "C: el golpe resta vida a lobo_1 (%.0f → %.0f)" % [hp_before, cl_creature_hp()])

	# Segundo golpe (letal): el anfitrión ya dejó a lobo_1 con 1 PV y sin aggro.
	check(await poll(func(): return cl_cd() <= 0.0, 5.0), "C: enfriamiento listo para el segundo golpe")
	await wait(0.25)
	scene.do_attack()
	var crit_active: bool = await wait_active("crit_hit", 3.0)
	await wait(0.10)
	await shot("client_02_golpe_mortal.png")
	check(crit_active and await watch(["double_slash", "hit_spark", "crit_hit"], 1.0), "C: ve el golpe mortal (crítico e impacto)")
	check(await poll(func(): return cl_creature_state() == "DYING" or cl_creature_state() == "DEAD", 3.0), "C: lobo_1 cae (DYING)")
	var poof_active: bool = await wait_active("poof", 4.0)
	await wait(0.18)
	await shot("client_03_humo_muerte.png")
	check(poof_active and await watch(["poof"], 1.0), "C: ve la nube de humo al morir lobo_1")
	check(await watch(["coin_spin"], 3.0), "C: ve la moneda del botín nuevo")

	# Muerte propia ordenada por el anfitrión: desintegración y rayo de reaparición.
	var dis_active: bool = await wait_active("disintegrate", 30.0)
	check(dis_active and await watch(["disintegrate"], 1.0), "C: ve su propia muerte (desintegración)")
	await wait(0.3)
	await shot("client_04_desintegracion.png")
	check(cl_state_code() != "ALIVE", "C: pasa a estado derribado (%s)" % cl_state_code())
	var beam_active: bool = await wait_active("respawn_beam", 15.0)
	check(beam_active and await watch(["respawn_beam"], 1.0), "C: ve el rayo de reaparición")
	await wait(0.25)
	await shot("client_05_rayo_reaparicion.png")
	check(await poll(func(): return cl_state_code() == "ALIVE", 10.0), "C: reaparece tras morir (ALIVE)")
	check(fm.missing.is_empty(), "C: ninguna hoja de efecto en missing")
	await wait(1.5)
	return fails == 0
