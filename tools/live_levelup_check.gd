extends SceneTree
# Verificación en vivo de la Fase 4 (experiencia y niveles) con ventana real:
# HUD con nivel y barra de XP, ventana de personaje con nivel, subida de nivel con la
# ventana "SUBIDA DE NIVEL", clic real en Continuar, cierre con Esc y tope de nivel máximo.
# Uso (copiar a game/_live_levelup_check.gd y borrar después):
#   LIVE_OUT=<carpeta> tools/Godot_v4.8-stable_win64_console.exe --path game --script res://_live_levelup_check.gd
# Se ejecuta SIN --headless y guarda capturas 40_..44_ en LIVE_OUT.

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


func _initialize() -> void:
    out_dir = OS.get_environment("LIVE_OUT")
    if out_dir == "":
        out_dir = ProjectSettings.globalize_path("res://_live_out")
    DirAccess.make_dir_recursive_absolute(out_dir)
    print("== LIVE CHECK FASE 4 ==")
    preload("res://save_game.gd").disabled = true
    scene = load("res://preview.tscn").instantiate()
    root.add_child(scene)
    for i in 8:
        await process_frame
    var combat = scene.combat
    var life = scene.life
    check(not OS.has_feature("headless"), "ejecución con ventana real (no headless)")
    check(combat.level == 1 and combat.xp == 0, "nivel inicial 1 con 0 XP")

    var tor: Vector3 = scene.npc_pos("torvald")
    scene.warp_point(Vector3(tor.x + 1.7, 0.0, tor.z + 0.4))
    scene.facing = 6
    scene.overview = false
    for i in 4:
        await process_frame

    # 1) derrotar un goblin: +18 XP en HUD
    var goblin = life.creature_by_id["goblin_1"]
    var rg: Dictionary = life.hit_creature(goblin["node"].position, 4.0, 9999.0, 1)
    scene._after_hit(1, rg)
    check(combat.xp == 18 and combat.level == 1, "derrotar un goblin da 18 XP (%d)" % combat.xp)
    check(has_msg("18 XP"), "el aviso muestra la XP ganada")
    await create_timer(0.35).timeout
    await shot("40_hud_xp.png")

    # 2) ventana de personaje con nivel y XP
    await tap_key(KEY_E)
    for i in 3:
        await process_frame
    check(scene.win.visible, "ventana de personaje abierta con E")
    await shot("41_personaje_nivel.png")
    await tap_key(KEY_ESCAPE)
    for i in 3:
        await process_frame
    check(not scene.win.visible, "Esc cierra la ventana de personaje")

    # 3) subir a nivel 2 con add_xp
    var r1: Dictionary = combat.add_xp(combat.xp_to_next() - combat.xp)
    check(combat.level == 2 and combat.xp == 0 and int(r1.get("levels", 0)) == 1, "sube a nivel 2 (%d, %d XP)" % [combat.level, combat.xp])
    check(scene.levelup_win.visible and scene.levelup_win.level == 2, "ventana de subida de nivel abierta")
    check(has_msg("Subes a nivel 2"), "aviso de subida de nivel")
    await create_timer(0.25).timeout
    await shot("42_subida_nivel.png")

    # 4) clic real en Continuar
    await click(scene.levelup_win.continue_rect().get_center())
    for i in 3:
        await process_frame
    check(not scene.levelup_win.visible and scene.levelup_t <= 0.0, "clic en Continuar cierra la ventana de nivel")

    # 5) HUD a mitad de nivel 2
    combat.add_xp(75)
    await create_timer(0.35).timeout
    check(combat.level == 2 and combat.xp == 75 and not scene.levelup_win.visible, "nivel 2 con 75/150 XP sin subir")
    await shot("43_hud_nivel2.png")

    # 6) nivel 3 y cierre con Esc
    combat.add_xp(75)
    await create_timer(0.2).timeout
    check(combat.level == 3 and scene.levelup_win.visible and scene.levelup_win.level == 3, "sube a nivel 3 y abre la ventana")
    await tap_key(KEY_ESCAPE)
    for i in 3:
        await process_frame
    check(not scene.levelup_win.visible, "Esc cierra la ventana de nivel")

    # 7) nivel máximo
    combat.add_xp(999999)
    await create_timer(0.25).timeout
    check(combat.level == combat.max_level() and combat.xp == 0, "tope de nivel máximo (%d)" % combat.level)
    check(scene.levelup_win.visible and scene.levelup_win.level == combat.max_level(), "la ventana muestra el nivel máximo")
    await shot("44_nivel_maximo.png")
    await click(scene.levelup_win.continue_rect().get_center())
    for i in 3:
        await process_frame
    check(not scene.levelup_win.visible, "Continuar cierra la ventana de nivel máximo")

    print("== RESULTADO LIVE FASE 4: %d/%d PASS, %d FAIL ==" % [checks - fails, checks, fails])
    quit(0 if fails == 0 else 1)
