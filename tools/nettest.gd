extends SceneTree
# Two-process network test. Run with TEST_ROLE=host (with --host) and TEST_ROLE=client (with --join 127.0.0.1).
func _initialize() -> void:
	preload("res://save_game.gd").disabled = true
	var role: String = OS.get_environment("TEST_ROLE")
	var scene = load("res://preview.tscn").instantiate()
	root.add_child(scene)
	var look: String = OS.get_environment("NET_LOOK")
	if look != "":
		scene.preset = look
		scene.rig.set_look(look)
	await create_timer(0.3).timeout
	var ok := false
	if role == "host":
		ok = await run_host(scene)
	else:
		ok = await run_client(scene)
	var shot: String = OS.get_environment("NET_SHOT")
	if shot != "":
		for i in 6:
			await process_frame
		root.get_texture().get_image().save_png(shot)
	print("NETTEST ", role, " ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)

func wait_for(cond: Callable, seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		if cond.call():
			return true
		await create_timer(0.1).timeout
		t += 0.1
	return cond.call()

func run_host(scene) -> bool:
	if not await wait_for(func(): return scene.remote_actors.size() >= 1, 20.0):
		print("HOST: no client actor appeared")
		return false
	var pid: int = scene.remote_actors.keys()[0]
	var r: Dictionary = scene.remote_actors[pid]
	print("HOST: client actor id=", pid, " pos=", r["pos"], " anim=", r["anim"], " dir=", r["dir"])
	# Host walks north 12 m through the south gate into the plaza.
	scene.facing = 4
	scene.motion = "walk"
	for i in 240:
		scene.walk(Vector2(0, -0.05))
	print("HOST: own point=", scene.point)
	var moved := await wait_for(func(): return Vector2(r["pos"].x, r["pos"].z).distance_to(Vector2(0, 22)) > 2.0, 15.0)
	print("HOST: client remote pos=", r["pos"], " anim=", r["anim"], " moved=", moved)
	await create_timer(2.5).timeout
	return moved

func run_client(scene) -> bool:
	if not await wait_for(func(): return scene.remote_actors.has(1), 20.0):
		print("CLIENT: host actor not found")
		return false
	var r: Dictionary = scene.remote_actors[1]
	print("CLIENT: host actor pos=", r["pos"], " anim=", r["anim"], " dir=", r["dir"], " label=", r["label"].text)
	var moved := await wait_for(func(): return Vector2(r["pos"].x, r["pos"].z).distance_to(Vector2(0, 22)) > 5.0, 15.0)
	print("CLIENT: host remote pos=", r["pos"], " anim=", r["anim"], " moved=", moved)
	# Client walks west 3 m; the host should see the new position.
	scene.facing = 6
	scene.motion = "walk"
	for i in 60:
		scene.walk(Vector2(-0.05, 0))
	print("CLIENT: own point=", scene.point)
	await create_timer(0.6).timeout
	return moved
