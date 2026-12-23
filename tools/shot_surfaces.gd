extends SceneTree
# Captura del visor de superficies (F3) para revisar las zonas de suelo.
# Uso: copiar a game/_shot_surfaces.gd y lanzar con ventana:
#   SURF_OVER=1 SURF_OUT=C:/ruta/shot.png tools/Godot_v4.8-stable_win64.exe --path game --script res://_shot_surfaces.gd
# Variables: SURF_OVER=1 (vista general), SURF_AT="x,z" y SURF_Y (posicion), SURF_YAW,
# SURF_HUD=0 (oculta HUD), SURF_DEBUG=0 (sin visor), SURF_OUT (archivo PNG).

func _initialize() -> void:
    preload("res://save_game.gd").disabled = true
    var scene = load("res://preview.tscn").instantiate()
    root.add_child(scene)
    for i in 5:
        await process_frame
    var at: String = OS.get_environment("SURF_AT")
    if at != "":
        var parts := at.split(",")
        var px := float(parts[0])
        var pz := float(parts[1]) if parts.size() > 1 else 0.0
        var py := float(OS.get_environment("SURF_Y")) if OS.get_environment("SURF_Y") != "" else 0.0
        scene.warp_point(Vector3(px, py, pz))
        scene.overview = false
    if OS.get_environment("SURF_OVER") == "1":
        scene.overview = true
    var yaw_s: String = OS.get_environment("SURF_YAW")
    if yaw_s != "":
        scene.yaw = float(yaw_s)
    if OS.get_environment("SURF_HUD") == "0":
        scene.hud.visible = false
    if OS.get_environment("SURF_DEBUG") != "0":
        scene.toggle_surface_debug(true)
    for i in 30:
        await process_frame
    var out: String = OS.get_environment("SURF_OUT")
    if out == "":
        out = "res://shot_superficies.png"
    root.get_texture().get_image().save_png(out)
    print("SURF_SHOT ", out, " zonas=", scene.footsteps.zones_for_debug().size(), " superficie=", scene.surface_at(scene.point.x, scene.point.z))
    quit()
