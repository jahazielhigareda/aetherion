extends SceneTree
# Runtime walk check: drives the game's own walk() along the village and field routes.
func _initialize() -> void:
	preload("res://save_game.gd").disabled = true
	var scene = load("res://preview.tscn").instantiate()
	root.add_child(scene)
	for i in 5:
		await process_frame
	var ok := true
	var village := [
		Vector3(0, 0, 14), Vector3(0, 0, 8), Vector3(6, 0, 8), Vector3(6, 0, 2),
		Vector3(6, 0, -4), Vector3(0, 0, -4), Vector3(0, 0, -8), Vector3(0, 0, -10),
		Vector3(0, 1.8, -13), Vector3(0, 1.8, -15.5), Vector3(0, 1.8, -17.5)
	]
	var field := [
		Vector3(0, 0, 26), Vector3(0, 0, 30), Vector3(0, 0, 32), Vector3(8, 0, 32),
		Vector3(8, 0, 40), Vector3(9, 0, 42), Vector3(4, 0, 46), Vector3(0, 0, 46),
		Vector3(-6, 0, 46), Vector3(-12, 0, 46), Vector3(-14.5, 0, 46.5)
	]
	ok = walk_route(scene, village, "village", 1.8, Vector3(0, 1.8, -17.5)) and ok
	scene.warp(0)
	ok = walk_route(scene, field, "field", 0.0, Vector3(-14.5, 0, 46.5)) and ok
	print("WALK ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)

func walk_route(scene, route: Array, tag: String, want_y: float, want_end: Vector3) -> bool:
	var ok := true
	print(tag, " start ", scene.point)
	for target in route:
		var guard := 0
		while Vector2(target.x - scene.point.x, target.z - scene.point.z).length() > 0.05 and guard < 4000:
			var d := Vector2(target.x - scene.point.x, target.z - scene.point.z)
			scene.walk(d.normalized() * 0.05)
			guard += 1
		if Vector2(target.x - scene.point.x, target.z - scene.point.z).length() > 0.15:
			print("STUCK at ", scene.point, " heading to ", target)
			ok = false
			break
	print(tag, " end ", scene.point, " y_expected=", want_y)
	if absf(scene.point.y - want_y) > 0.05 or Vector2(scene.point.x - want_end.x, scene.point.z - want_end.z).length() > 0.2:
		ok = false
	return ok
