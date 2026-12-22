extends SceneTree
# Capture helper: loads the main scene, optionally changes look/spot/overview/animation, saves a screenshot.
func _initialize() -> void:
	preload("res://save_game.gd").disabled = true
	var scene = load("res://preview.tscn").instantiate()
	root.add_child(scene)
	for i in 5:
		await process_frame
	var look: String = OS.get_environment("SHOT_LOOK")
	if look != "":
		scene.rig.set_look(look)
	var spot: String = OS.get_environment("SHOT_SPOT")
	if spot != "":
		scene.warp(int(spot))
	var at: String = OS.get_environment("SHOT_AT")
	if at != "":
		var parts := at.split(",")
		scene.point = Vector3(float(parts[0]), 0.0, float(parts[1]))
		scene.overview = false
	var steps: int = int(OS.get_environment("SHOT_STEPS"))
	var anim: String = OS.get_environment("SHOT_ANIM")
	var facing: String = OS.get_environment("SHOT_FACING")
	if steps > 0:
		var d := Vector2(0, -1)
		if facing == "E": d = Vector2(1, 0)
		elif facing == "W": d = Vector2(-1, 0)
		elif facing == "S": d = Vector2(0, 1)
		for i in steps:
			scene.walk(d * 0.05)
	if anim != "":
		scene.motion = anim
	var f: String = OS.get_environment("SHOT_FACE")
	if f != "":
		scene.facing = int(f)
	if OS.get_environment("SHOT_OVER") == "1":
		scene.overview = true
	var yaw_s: String = OS.get_environment("SHOT_YAW")
	if yaw_s != "":
		scene.yaw = float(yaw_s)
	var atk_n: int = int(OS.get_environment("SHOT_ATTACK"))
	for i in atk_n:
		scene.combat.atk_cd = 0.0
		scene.do_attack()
	for lk_key in ["outfit", "clothes", "hair", "hair_color", "mask", "mount"]:
		var lv: String = OS.get_environment("SHOT_" + lk_key.to_upper())
		if lv != "":
			scene.look[lk_key] = lv
			scene.rebuild_look()
	var give: String = OS.get_environment("SHOT_GIVE")
	if give == "all":
		for id in scene.combat.ITEMS.keys():
			scene.combat.add_item(id)
	var eq: String = OS.get_environment("SHOT_EQUIP")
	if eq != "":
		for pair in eq.split(","):
			var kv := pair.split("=")
			if kv.size() == 2:
				scene.combat.add_item(kv[1])
				scene.combat.equip(kv[1], kv[0])
		scene.rebuild_look()
	var cycle_s: String = OS.get_environment("SHOT_CYCLE")
	if cycle_s != "":
		for slot in cycle_s.split(","):
			scene.combat.cycle_slot(slot)
		scene.rebuild_look()
	var panel_s: String = OS.get_environment("SHOT_PANEL")
	if panel_s != "":
		scene.win.open("aspecto" if panel_s == "2" else "equipo")
		scene.equip_open = true
	for i in 40:
		await process_frame
	var swing_s: String = OS.get_environment("SHOT_SWING")
	if swing_s != "":
		scene.attack_dir = int(swing_s) if int(swing_s) >= 0 else scene.facing
		scene.attack_t = 0.32
		scene.show_swing(true)
		for i in 5:
			await process_frame
	if OS.get_environment("SHOT_FX") == "1":
		scene.combat.atk_cd = 0.0
		scene.do_attack()
		for i in 2:
			await process_frame
	var out: String = OS.get_environment("SHOT_OUT")
	if out == "":
		out = "res://shot.png"
	root.get_texture().get_image().save_png(out)
	quit()
