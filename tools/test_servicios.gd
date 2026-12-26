extends SceneTree
# Pruebas del punto 7 (26/12/2026): tiendas, misiones e interiores a medida en las casas
# de servicio visitables de Valdoria.
# Uso (copiar a game/_test_servicios.gd):
#   Godot --headless --path game --script res://_test_servicios.gd -- --name Prueba

const Combat = preload("res://combat.gd")
const GameData = preload("res://game_data.gd")
const CityE = preload("res://city_e.gd")
const Quests = preload("res://quests.gd")
const SaveGame = preload("res://save_game.gd")
const AuthStore = preload("res://auth_store.gd")
const VS = preload("res://valdoria_services.gd")

const SERVICE_IDS := ["tienda_general", "herreria", "botica", "posada", "banco", "gremio", "santuario", "panaderia", "taberna", "casa_te", "casa_kaelen"]
const SHOP_IDS := ["tienda_general", "herreria", "botica"]
const QUEST_IDS := ["tienda_general", "herreria", "botica", "gremio"]

var fails := 0
var checks := 0
var scene
var test_dir := ""


func check(cond: bool, nm: String) -> void:
    checks += 1
    if cond:
        print("PASS ", nm)
    else:
        fails += 1
        print("FAIL ", nm)


func remove_dir_recursive(path: String) -> void:
    var abs_path := ProjectSettings.globalize_path(path)
    if not DirAccess.dir_exists_absolute(abs_path):
        return
    var d := DirAccess.open(abs_path)
    if d != null:
        for sub in d.get_directories():
            remove_dir_recursive(abs_path.path_join(str(sub)))
        for fn in d.get_files():
            DirAccess.remove_absolute(abs_path.path_join(str(fn)))
    DirAccess.remove_absolute(abs_path)


func front_of(hid: String) -> Vector3:
    var fr: Array = CityE.visitable(hid).get("front", [0, 0, 0])
    return Vector3(float(fr[0]), float(fr[1]), float(fr[2]))


func opt_ids() -> Array:
    var out: Array = []
    for o in scene.npc_win.options:
        out.append(str(o.get("id", "")))
    return out


func enter_service(hid: String) -> bool:
    scene.exit_house(false) if scene.interior_active else null
    scene.point = front_of(hid)
    var ok: bool = scene.enter_house(hid)
    scene.refresh(0.0)
    return ok


func _initialize() -> void:
    test_dir = "user://_test_saves/servicios_%d" % Time.get_ticks_msec()
    SaveGame.override_dir = test_dir
    SaveGame.disabled = false
    AuthStore.reset_runtime_limits()
    var ok: bool = await run_local()
    remove_dir_recursive(test_dir)
    print("SERVICIOSTEST local ", "PASS" if ok else "FAIL", " checks=", checks, " fails=", fails)
    quit(0 if ok else 1)


func run_local() -> bool:
    # Datos: catálogos válidos y misiones integradas en Quests.
    check(VS.SHOPS.size() == 3 and VS.QUESTS.size() == 4, "3 tiendas y 4 misiones de servicio")
    var items_ok := true
    for hid in VS.SHOPS.keys():
        for iid in VS.SHOPS[hid].get("items", []):
            if not Combat.ITEMS.has(str(iid)) or GameData.price(str(iid)) <= 0:
                items_ok = false
    check(items_ok, "todos los objetos de venta existen en Combat.ITEMS con precio")
    var qok := true
    var defs: Dictionary = Quests.all_defs()
    for qid in VS.QUESTS.keys():
        var qd: Dictionary = Quests.def_of(str(qid))
        var need_v: int = int(qd.get("need", 0))
        if qd.is_empty() or not defs.has(qid) or need_v <= 0 or int(qd.get("reward_aureus", 0)) <= 0 or str(qd.get("offer", "")) == "" or str(qd.get("active", "")) == "" or str(qd.get("ready", "")) == "" or str(qd.get("claimed", "")) == "":
            qok = false
        if VS.quest_id_for_npc(str(qd.get("npc", ""))) != str(qid):
            qok = false
    check(qok, "4 misiones en Quests.all_defs/def_of con textos y recompensa")
    check(VS.shop_id_for_house("tienda_general") == "vis_tienda_general" and VS.shop_def("vis_herreria").get("name", "") == "Herrería de Dorn" and VS.shop_def("herreria").is_empty(), "ids de tienda vis_<casa> sin colisión con data.json")
    check(VS.shop_id_for_house("panaderia") == "" and not VS.has_shop("panaderia") and VS.has_shop("botica"), "solo las 3 casas con tienda tienen catálogo")

    scene = load("res://preview.tscn").instantiate()
    root.add_child(scene)
    for i in 10:
        await process_frame
    check(scene.net_mode == "" and scene.saves_enabled(), "un jugador con guardado activo")
    check(scene.save_profile_name == "prueba", "perfil de prueba (%s)" % scene.save_profile_name)

    # ---------- Tienda general: diálogo, tienda, compra, venta y misión ----------
    check(enter_service("tienda_general") and scene.interior_active and scene.interior_house == "tienda_general", "entra en la Tienda general")
    scene.interact_npc("vis_tienda_general")
    check(scene.npc_win.visible and scene.talk_npc_id == "vis_tienda_general", "habla con Lía dentro de la tienda")
    check(scene.npc_win.npc_name == "Lía" and scene.npc_win.npc_title == "Tendera", "diálogo muestra nombre y título")
    var ids1: Array = opt_ids()
    check(ids1.has("quest_offer") and ids1.has("shop") and ids1.has("topic:casa") and ids1.has("topic:barrio") and ids1.has("bye"), "opciones: misión, tienda, temas y Adiós (%s)" % str(ids1))
    scene.combat.set_wallet(100, 100, 0)
    scene.dialogue_choose("shop")
    check(scene.shop_win.visible and scene.shop_win.shop_id == "vis_tienda_general" and scene.shop_npc_id == "vis_tienda_general", "abre la tienda de la casa de servicio")
    check(scene.shop_win.shop_def().get("name", "") == "Tienda general de Lía" and scene.shop_win.stock_items().has("botas_cuero"), "ventana con nombre y stock de Lía")
    check(scene.request_shop_buy("botas_cuero"), "compra botas de cuero")
    check(scene.combat.aureus == 75 and scene.combat.bag_items().has("botas_cuero"), "cobra 25 Aureus y entrega el objeto (quedan 75)")
    check(not scene.request_shop_buy("espada_acero"), "rechaza objeto que la tienda no vende")
    scene.combat.add_item("piel_lobo", 1)
    var a0: int = scene.combat.aureus
    check(scene.request_shop_sell("piel_lobo") and scene.combat.aureus == a0 + 3, "vende piel de lobo por 3 Aureus")
    scene.close_talk()
    check(not scene.shop_win.visible and scene.talk_npc_id == "", "close_talk cierra la tienda")

    # Misión de la tienda: aceptar, progreso, guardado/carga y entrega.
    scene.interact_npc("vis_tienda_general")
    scene.dialogue_choose("quest_offer")
    var ids2: Array = opt_ids()
    check(ids2 == ["quest_accept", "back", "bye"] and scene.npc_win.body.find("lobos") >= 0, "oferta de misión de Lía con textos propios")
    scene.dialogue_choose("quest_accept")
    check(scene.quests.status("servicio_tienda") == "active" and scene.npc_win.body.find("Misión aceptada") >= 0, "acepta la misión (en curso)")
    scene.quests.add_kill("lobo")
    check(scene.save_now(), "save_now guarda la misión de servicio")
    scene.quests.states.clear()
    check(scene.load_profile(), "load_profile recarga el perfil")
    check(scene.quests.status("servicio_tienda") == "active" and scene.quests.kills("servicio_tienda") == 1, "misión de servicio persiste (activa, 1/2)")
    scene.close_talk()
    scene.interact_npc("vis_tienda_general")
    var info_lbl := ""
    for o in scene.npc_win.options:
        if str(o.get("id", "")) == "quest_info":
            info_lbl = str(o.get("label", ""))
    check(info_lbl.find("1/2") >= 0, "opción de misión en curso muestra 1/2 (%s)" % info_lbl)
    scene.dialogue_choose("quest_info")
    check(scene.npc_win.body.find("(1/2)") >= 0, "detalle de misión en curso muestra (1/2)")
    scene.close_talk()
    scene.quests.add_kill("lobo")
    scene.interact_npc("vis_tienda_general")
    var claim_lbl := ""
    for o in scene.npc_win.options:
        if str(o.get("id", "")) == "quest_claim":
            claim_lbl = str(o.get("label", ""))
    check(claim_lbl.find("Entregar misión") >= 0 and claim_lbl.find("35 Aureus") >= 0, "opción de entrega lista con recompensa (%s)" % claim_lbl)
    var a1: int = scene.combat.aureus
    scene.dialogue_choose("quest_claim")
    check(scene.quests.status("servicio_tienda") == "done" and scene.combat.aureus == a1 + 35, "entrega la misión y paga 35 Aureus")
    check(scene.npc_win.visible and scene.npc_win.body.find("gracias a ti") >= 0, "diálogo de misión entregada")
    scene.dialogue_choose("back")
    var ids5: Array = opt_ids()
    check(not ids5.has("quest_offer") and not ids5.has("quest_claim") and not ids5.has("quest_info"), "misión entregada ya no ofrece opciones de misión")
    var log_done: Array = scene.quest_log_entries().get("done", [])
    var found_log := false
    for e in log_done:
        if str(e.get("id", "")) == "servicio_tienda":
            found_log = str(e.get("giver", "")) == "Lía" and str(e.get("house", "")) == "Tienda general" and int(e.get("reward", 0)) == 35 and str(e.get("text", "")).find("gracias a ti") >= 0
    check(found_log, "el diario muestra la misión con Lía, Tienda general, 35 y texto entregado")
    scene.close_talk()
    scene.exit_house(false)
    check(not scene.interior_active, "sale de la tienda")

    # Validaciones de anfitrión para red (tienda y NPC visitables por su fachada).
    check(scene._shop_id_near(front_of("tienda_general")) == "vis_tienda_general", "_shop_id_near detecta la tienda de Lía")
    check(scene._shop_id_near(front_of("herreria")) == "vis_herreria", "_shop_id_near detecta la herrería de Dorn")
    check(scene._shop_id_near(front_of("panaderia")) == "" and scene._shop_id_near(Vector3(1000, 0, 1000)) == "", "_shop_id_near ignora casas sin tienda y lejanas")
    check(scene._near_npc_pos(front_of("botica"), "vis_botica") and not scene._near_npc_pos(Vector3(1000, 0, 1000), "vis_botica"), "_near_npc_pos acepta la fachada visitable")
    var san: Dictionary = SaveGame._sanitize_quests({"servicio_gremio": {"status": "active", "kills": 99}, "servicio_tienda": {"status": "done", "kills": 2}, "no_existe": {"status": "active"}})
    check(san.size() == 2 and int(san["servicio_gremio"]["kills"]) == 1 and str(san["servicio_tienda"]["status"]) == "done", "guardado sanea las misiones de servicio")

    # ---------- Recorrido por las 11 casas de servicio ----------
    for hid in SERVICE_IDS:
        check(enter_service(hid), "entra en %s" % hid)
        var v: Dictionary = CityE.visitable(hid)
        check(scene.interior_view != null and scene.interior_view.room_root != null and scene.interior_view.blockers.size() >= 1, "%s con interior a medida (bloqueadores=%d)" % [hid, (scene.interior_view.blockers.size() if scene.interior_view != null else 0)])
        var nid: String = "vis_" + str(hid)
        scene.interact_npc(nid)
        var oids: Array = opt_ids()
        var want_shop: bool = SHOP_IDS.has(hid)
        var want_quest: bool = QUEST_IDS.has(hid) and str(hid) != "tienda_general"
        check(oids.has("shop") == want_shop and oids.has("quest_offer") == want_quest, "%s: tienda=%s misión=%s según catálogo (%s)" % [hid, str(want_shop), str(want_quest), str(oids)])
        if hid == "herreria":
            check(scene.npc_win.npc_name == "Dorn", "Dorn atiende la herrería")
            scene.combat.set_wallet(200, 200, 0)
            scene.dialogue_choose("shop")
            check(scene.shop_win.visible and scene.shop_win.shop_id == "vis_herreria" and scene.shop_win.stock_items().has("espada_hierro"), "tienda de la herrería con stock de armas")
            var buy_ok: bool = scene.request_shop_buy("espada_hierro")
            check(buy_ok and scene.combat.aureus == 170 and scene.combat.stack_count("espada_hierro") >= 2, "compra espada de hierro por 30 Aureus (ok=%s aureus=%d stack=%d)" % [str(buy_ok), scene.combat.aureus, scene.combat.stack_count("espada_hierro")])
            scene.close_talk()
        elif hid == "botica":
            check(scene.npc_win.npc_name == "Mirna" and str(scene.npc_win.body).find("romero") >= 0, "Mirna atiende la botica")
            scene.dialogue_choose("shop")
            check(scene.shop_win.visible and scene.shop_win.shop_id == "vis_botica" and scene.shop_win.stock_items().has("hierba_silvestre"), "tienda de la botica con hierbas")
            scene.close_talk()
        elif hid == "gremio":
            check(scene.npc_win.npc_name == "Herta", "Herta atiende el Gremio")
            scene.dialogue_choose("quest_offer")
            check(scene.npc_win.body.find("trol") >= 0, "oferta de misión del Gremio")
            scene.dialogue_choose("quest_accept")
            check(scene.quests.status("servicio_gremio") == "active", "acepta la misión del Gremio")
            scene.quests.add_kill("trol")
            scene.close_talk()
            scene.interact_npc("vis_gremio")
            scene.dialogue_choose("quest_claim")
            check(scene.quests.status("servicio_gremio") == "done" and str(scene.npc_win.body).find("tendrá en cuenta") >= 0, "entrega la misión del Gremio (status=%s kills=%d body='%s')" % [scene.quests.status("servicio_gremio"), scene.quests.kills("servicio_gremio"), str(scene.npc_win.body)])
            scene.close_talk()
        elif hid == "panaderia":
            check(scene.npc_win.npc_name == "Tobías", "Tobías atiende la panadería")
            scene.dialogue_choose("shop")
            check(not scene.shop_win.visible and scene.npc_win.visible, "panadería sin tienda: 'shop' vuelve al saludo")
            scene.close_talk()
        else:
            scene.close_talk()
        scene.exit_house(false)
    check(not scene.interior_active, "sale de la última casa")
    scene.queue_free()
    for i in 4:
        await process_frame
    return fails == 0
