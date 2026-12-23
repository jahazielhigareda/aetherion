extends SceneTree
# Prueba de guardado persistente (Fase 5) con 2 procesos y la misma carpeta de guardado:
#   SAVE_PHASE=write: crea personaje (equipo, objetos, Aureus, nivel/XP, misión y aspecto) y
#                     sale sin llamar a save_now() para probar el autoguardado al cerrar.
#   SAVE_PHASE=read : arranca de cero y comprueba que el perfil se cargó del disco.
# Uso (copiar a game/_test_save.gd):
#   AETHERION_SAVE_DIR=<carpeta> SAVE_PHASE=write Godot --headless --path game --script res://_test_save.gd -- --name Prueba
#   AETHERION_SAVE_DIR=<carpeta> SAVE_PHASE=read  Godot --headless --path game --script res://_test_save.gd -- --name Prueba

const Combat = preload("res://combat.gd")
var fails := 0
var checks := 0
var scene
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


func _initialize() -> void:
    phase = OS.get_environment("SAVE_PHASE")
    if phase == "":
        phase = "write"
    scene = load("res://preview.tscn").instantiate()
    root.add_child(scene)
    for i in 10:
        await process_frame
    var ok := false
    if phase == "write":
        ok = run_write()
    else:
        ok = run_read()
    print("SAVETEST ", phase, " ", "PASS" if ok else "FAIL", " checks=", checks, " fails=", fails)
    quit(0 if ok else 1)


func run_write() -> bool:
    var combat = scene.combat
    var SaveGame = load("res://save_game.gd")
    check(scene.net_mode == "" and scene.saves_enabled(), "modo un jugador con guardado activo")
    check(scene.save_profile_name == "prueba", "perfil 'prueba' (%s)" % scene.save_profile_name)
    check(not SaveGame.exists("prueba"), "sin guardado previo en la carpeta de prueba")
    check(combat.level == 1 and combat.xp == 0 and combat.aureus == 0, "estado inicial limpio")
    check(combat.receive_item("daga", 1) == 1 and combat.receive_item("hierba_silvestre", 3) == 3, "objetos nuevos en el inventario")
    check(combat.equip("daga", "mano_derecha"), "daga equipada en mano derecha")
    combat.add_aureus(150, "test")
    var info: Dictionary = combat.add_xp(118)
    check(combat.level == 2 and combat.xp == 18 and int(info.get("levels", 0)) == 1, "sube a nivel 2 con 18/150 XP")
    scene.quests.accept("caza_grendar")
    scene.quests.add_kill("orco")
    scene.look["outfit"] = "guerrero"
    scene.look["clothes"] = "rojo"
    scene.look["hair"] = "largo"
    scene.look["hair_color"] = "negro"
    scene.look["mask"] = "antifaz"
    scene.look["mount"] = "caballo"
    scene.look["body"] = 1
    scene.look["skin"] = 5
    scene.look["hair_id"] = 2
    scene.look["hair_color_id"] = 0
    scene.look["beard"] = 1
    scene.look["beard_color_id"] = 3
    scene.look["beard_match"] = 0
    scene.look["eyes"] = 6
    scene.rebuild_look()
    combat.kills = 3
    check(is_equal_approx(combat.atk, 17.0) and is_equal_approx(combat.def, 1.0) and is_equal_approx(combat.hp_max, 110.0), "estadísticas antes de salir (atk %.0f, def %.0f, PV %.0f)" % [combat.atk, combat.def, combat.hp_max])
    print("SAVETEST write: salir sin save_now() (autoguardado al cerrar)")
    return fails == 0


func run_read() -> bool:
    var combat = scene.combat
    var SaveGame = load("res://save_game.gd")
    check(scene.saves_enabled() and SaveGame.exists("prueba"), "archivo de perfil presente tras el cierre")
    check(combat.level == 2 and combat.xp == 18, "nivel y XP cargados del disco (%d, %d XP)" % [combat.level, combat.xp])
    check(combat.aureus == 150 and combat.aureus_earned == 150, "monedero cargado (%d Aureus)" % combat.aureus)
    check(combat.stack_count("daga") == 1 and combat.stack_count("hierba_silvestre") == 3, "inventario cargado (daga x1, hierba x3)")
    check(str(combat.equipped["mano_derecha"]) == "daga" and str(combat.equipped["armadura"]) == "ropa_viaje" and str(combat.equipped["botas"]) == "botas_viaje", "equipo cargado (daga en mano derecha)")
    check(is_equal_approx(combat.atk, 17.0) and is_equal_approx(combat.def, 1.0) and is_equal_approx(combat.hp_max, 110.0), "estadísticas recalculadas (atk %.0f, def %.0f, PV %.0f)" % [combat.atk, combat.def, combat.hp_max])
    check(combat.hp == combat.hp_max and combat.state == Combat.State.ALIVE, "vida llena y ALIVE al cargar")
    check(combat.kills == 3, "derrotas cargadas (%d)" % combat.kills)
    check(scene.quests.status("caza_grendar") == "active" and scene.quests.kills("caza_grendar") == 1 and scene.quests.is_ready("caza_grendar"), "misión cargada (activa, 1/1, lista para entregar)")
    check(scene.look["outfit"] == "guerrero" and scene.look["clothes"] == "rojo" and scene.look["hair"] == "largo" and scene.look["hair_color"] == "negro" and scene.look["mask"] == "antifaz" and scene.look["mount"] == "caballo", "aspecto cargado (%s)" % str(scene.look))
    check(int(scene.look.get("body", -1)) == 1 and int(scene.look.get("skin", -1)) == 5 and int(scene.look.get("hair_id", -1)) == 2 and int(scene.look.get("hair_color_id", -1)) == 0 and int(scene.look.get("beard", -1)) == 1 and int(scene.look.get("beard_color_id", -1)) == 3 and int(scene.look.get("beard_match", -1)) == 0 and int(scene.look.get("eyes", -1)) == 6, "aspecto numerico cargado del perfil")
    check(has_msg("Partida cargada"), "aviso de partida cargada")
    var inv_before := str(combat.inventory)
    check(scene.save_now() and str(combat.inventory) == inv_before, "guardar otra vez conserva el inventario")
    return fails == 0
