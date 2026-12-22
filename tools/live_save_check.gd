extends SceneTree
# Verificación en vivo del guardado persistente (Fase 5) con ventana real, en 2 procesos:
#   SAVE_PHASE=write: juega (equipa daga, gana objetos, Aureus, nivel 2, misión y aspecto),
#                     guarda una captura y cierra SIN llamar a save_now() (autoguardado al salir).
#   SAVE_PHASE=read : arranca de nuevo, comprueba que cargó el personaje del disco y guarda capturas.
# Uso (copiar a game/_live_save_check.gd):
#   LIVE_OUT=<carpeta> AETHERION_SAVE_DIR=<carpeta_saves> SAVE_PHASE=write Godot --path game --script res://_live_save_check.gd
#   LIVE_OUT=<carpeta> AETHERION_SAVE_DIR=<carpeta_saves> SAVE_PHASE=read  Godot --path game --script res://_live_save_check.gd
# Se ejecuta SIN --headless y guarda capturas 50_..52_ en LIVE_OUT.

var fails := 0
var checks := 0
var scene = null
var out_dir := ""
var phase := "write"


func check(cond: bool, nm: String) -> void:
    checks += 1
    if cond:
        print("PASS ", nm)
    else:
        fails += 1
        print("FAIL ", nm)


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


func _initialize() -> void:
    phase = OS.get_environment("SAVE_PHASE")
    if phase == "":
        phase = "write"
    out_dir = OS.get_environment("LIVE_OUT")
    if out_dir == "":
        out_dir = ProjectSettings.globalize_path("res://_live_out")
    DirAccess.make_dir_recursive_absolute(out_dir)
    print("== LIVE CHECK GUARDADO (Fase 5) ==")
    scene = load("res://preview.tscn").instantiate()
    root.add_child(scene)
    for i in 8:
        await process_frame
    check(not OS.has_feature("headless"), "ejecución con ventana real (no headless)")
    if phase == "write":
        await run_write()
    else:
        await run_read()
    print("== RESULTADO LIVE GUARDADO %s: %d/%d PASS, %d FAIL ==" % [phase, checks - fails, checks, fails])
    quit(0 if fails == 0 else 1)


func run_write() -> void:
    var combat = scene.combat
    var SaveGame = load("res://save_game.gd")
    var tor: Vector3 = scene.npc_pos("torvald")
    scene.warp_point(Vector3(tor.x + 1.7, 0.0, tor.z + 0.4))
    scene.facing = 6
    scene.overview = false
    for i in 4:
        await process_frame
    check(scene.saves_enabled() and scene.save_profile_name == "viajero", "perfil 'viajero' con guardado activo")
    check(not SaveGame.exists("viajero"), "sin guardado previo")
    combat.receive_item("daga", 1)
    combat.receive_item("hierba_silvestre", 3)
    combat.equip("daga", "mano_derecha")
    combat.add_aureus(150, "test")
    combat.add_xp(118)
    check(combat.level == 2 and combat.xp == 18, "nivel 2 con 18/150 XP (%d, %d)" % [combat.level, combat.xp])
    await create_timer(0.3).timeout
    check(scene.levelup_win.visible, "ventana de subida de nivel abierta")
    await tap_key(KEY_ESCAPE)
    for i in 3:
        await process_frame
    scene.quests.accept("caza_grendar")
    scene.quests.add_kill("orco")
    scene.look["outfit"] = "guerrero"
    scene.look["clothes"] = "rojo"
    scene.look["hair"] = "largo"
    scene.look["hair_color"] = "negro"
    scene.look["mask"] = "antifaz"
    scene.look["mount"] = "caballo"
    scene.rebuild_look()
    combat.kills = 3
    await create_timer(0.4).timeout
    check(scene.hud.debug_line.find("Guardado: viajero") >= 0, "HUD muestra el perfil de guardado (%s)" % scene.hud.debug_line)
    await shot("50_antes_de_cerrar.png")
    print("INFO cierre sin save_now() (autoguardado al salir)")


func run_read() -> void:
    var combat = scene.combat
    check(scene.saves_enabled() and combat.level == 2 and combat.xp == 18, "nivel y XP cargados (%d, %d XP)" % [combat.level, combat.xp])
    check(combat.aureus == 150, "monedero cargado (%d Aureus)" % combat.aureus)
    check(combat.stack_count("daga") == 1 and combat.stack_count("hierba_silvestre") == 3 and str(combat.equipped["mano_derecha"]) == "daga", "inventario y equipo cargados")
    check(is_equal_approx(combat.atk, 17.0) and is_equal_approx(combat.def, 1.0) and is_equal_approx(combat.hp_max, 110.0), "estadísticas con nivel y daga (atk %.0f, def %.0f, PV %.0f)" % [combat.atk, combat.def, combat.hp_max])
    check(scene.quests.status("caza_grendar") == "active" and scene.quests.is_ready("caza_grendar"), "misión cargada y lista para entregar")
    check(scene.look["outfit"] == "guerrero" and scene.look["clothes"] == "rojo" and scene.look["mount"] == "caballo", "aspecto cargado (%s)" % str(scene.look))
    check(has_msg("Partida cargada"), "aviso de partida cargada")
    await shot("51_cargado.png")
    await tap_key(KEY_E)
    for i in 3:
        await process_frame
    check(scene.win.visible, "ventana de personaje abierta con E")
    await shot("52_personaje_cargado.png")
    await tap_key(KEY_ESCAPE)
    for i in 3:
        await process_frame
    check(not scene.win.visible, "Esc cierra la ventana de personaje")
