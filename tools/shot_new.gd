extends SceneTree
# Capturas de verificacion de la nueva UI: botin, ventana de personaje con Aureus y muerte.
func shot(path: String) -> void:
    await process_frame
    root.get_texture().get_image().save_png(path)
    print("SHOT ", path)

func _initialize() -> void:
    preload("res://save_game.gd").disabled = true
    var scene = load("res://preview.tscn").instantiate()
    root.add_child(scene)
    for i in 10:
        await process_frame
    scene.rig.set_look("neutral")
    var life = scene.life
    var combat = scene.combat
    var jefe = life.creature_by_id["jefe_1"]
    var jpos: Vector3 = jefe["node"].position
    var res: Dictionary = life.hit_creature(jpos, 3.0, 9999.0, 1)
    scene._after_hit(1, res)
    await create_timer(0.15).timeout
    var gy: float = scene.ground(jpos.x + 2.0, jpos.z + 1.3, jpos.y)
    if is_inf(gy):
        gy = jpos.y
    scene.point = Vector3(jpos.x + 2.0, gy, jpos.z + 1.3)
    scene.facing = scene.facing_from(Vector2(jpos.x - scene.point.x, jpos.z - scene.point.z))
    scene.refresh(0.0)
    await create_timer(0.95).timeout
    var bag_id := ""
    for bid in life.loot_order:
        if str(life.loot_bags[bid]["uid"]) == "jefe_1":
            bag_id = str(bid)
    print("BAG ", bag_id)
    for _i in 20:
        await process_frame
    await shot("C:/tmp/world_loot.png")
    var bag: Dictionary = life.bag_by_id(bag_id)
    life._loot_add(bag["items"], "piel_lobo", 3)
    life._loot_add(bag["items"], "colmillo", 2)
    life._loot_add(bag["items"], "hierba_silvestre", 1)
    life._loot_add(bag["items"], "hueso", 2)
    scene.open_loot(bag_id)
    await process_frame
    await create_timer(0.4).timeout
    scene.loot_win.hover_pos = scene.loot_win.loot_slot_rect(0).get_center()
    scene.loot_win.queue_redraw()
    await shot("C:/tmp/loot_window.png")
    scene.request_loot_take_all(bag_id)
    await create_timer(0.25).timeout
    print("AUREUS ", combat.aureus, " INV ", combat.inventory.size(), " MSG ", combat.message)
    scene.close_loot()
    scene.win.open("equipo")
    scene.equip_open = true
    for i in 4:
        await process_frame
    scene.win.queue_redraw()
    await shot("C:/tmp/char_window.png")
    scene.win.close()
    scene.equip_open = false
    # muerte del jugador
    combat.protect_t = 0.0
    life.attacks.append(9999.0)
    await create_timer(0.28).timeout
    await shot("C:/tmp/death_dying.png")
    await create_timer(0.75).timeout
    await shot("C:/tmp/death_dead.png")
    print("STATE ", combat.state_code())
    quit()
