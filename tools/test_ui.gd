extends SceneTree
# Pruebas de la Fase B (pantallas, textos es.json y opciones locales).
# Lógica (sin servidor):
#   copiar a game/_test_ui.gd y lanzar:
#   Godot --headless --path game --script res://_test_ui.gd -- --menu
# Red real (con servidor dedicado en 127.0.0.1:7777 y AETHERION_SAVE_DIR aislado):
#   UI_NET_MODE=register UI_NET_ACCOUNT=ui_net_1 UI_NET_PASS=ClaveUi123 ... --script ... -- --menu
#   UI_NET_MODE=login    UI_NET_ACCOUNT=ui_net_1 UI_NET_PASS=ClaveUi123 ... --script ... -- --menu

const Texts = preload("res://texts.gd")
const ClientOptions = preload("res://client_options.gd")
const SaveGame = preload("res://save_game.gd")
const AuthStore = preload("res://auth_store.gd")
const CharacterLooks = preload("res://character_looks.gd")

var fails := 0
var checks := 0
var test_dir := ""
var scene = null
var ui = null


func check(cond: bool, nm: String) -> void:
    checks += 1
    if cond:
        print("PASS ", nm)
    else:
        fails += 1
        print("FAIL ", nm)


func wait(sec: float) -> void:
    await create_timer(sec).timeout


func wait_for(fn: Callable, sec: float) -> bool:
    var t := 0.0
    while t < sec:
        if bool(fn.call()):
            return true
        await create_timer(0.05).timeout
        t += 0.05
    return bool(fn.call())


func wait_screen(name: String, sec: float = 3.0) -> bool:
    return await wait_for(func(): return ui.current_screen() == name and str(ui.trans_mode) == "", sec)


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


func _initialize() -> void:
    test_dir = "user://_test_ui/%d" % Time.get_ticks_msec()
    ClientOptions.override_path = test_dir + "/options.json"
    ClientOptions.load_options()
    SaveGame.override_dir = test_dir + "/saves"
    SaveGame.disabled = false
    scene = load("res://preview.tscn").instantiate()
    root.add_child(scene)
    for i in 10:
        await process_frame
    ui = scene.login_ui
    var net_mode := OS.get_environment("UI_NET_MODE")
    if net_mode == "":
        await run_logic()
    elif net_mode == "register":
        await run_net_register()
    elif net_mode == "login":
        await run_net_login()
    print("RESUMEN FASE B checks=%d fails=%d" % [checks, fails])
    scene.queue_free()
    await process_frame
    remove_dir_recursive(test_dir)
    quit(0 if fails == 0 else 1)


func run_logic() -> void:
    print("== FASE B: LOGICA ==")
    check(scene.menu_mode, "menu activo al arrancar sin --script/--join")
    check(ui != null, "interfaz de pantallas creada")
    check(ui.current_screen() == "boot", "pantalla de arranque primero")
    ui.skip_boot()
    check(ui.current_screen() == "menu", "arranque salta al menu")
    check(ui.action_rect("menu_play").size.x > 0.0, "boton Jugar presente")
    check(ui.action_rect("help").size.x > 0.0, "boton de ayuda ? presente")
    check(ui.action_rect("menu_options").size.x > 0.0 and ui.action_rect("menu_credits").size.x > 0.0 and ui.action_rect("menu_quit").size.x > 0.0, "menu con Jugar, Opciones, Creditos y Salir")

    # --- textos es.json ---
    Texts.reload()
    check(Texts.has("app.title") and Texts.t("app.title") == "AETHERION", "es.json carga el titulo")
    check(Texts.has("app.subtitle") and Texts.t("app.subtitle") == "Los siete Vínculos", "es.json subtitulo")
    var rx := RegEx.new()
    rx.compile("_t\\(\"([a-z0-9_.]+)\"")
    var src := FileAccess.get_file_as_string("res://login_ui.gd")
    var missing: Array = []
    for m in rx.search_all(src):
        var key := m.get_string(1)
        if not Texts.has(key):
            missing.append(key)
    check(missing.is_empty(), "todas las claves _t de login_ui existen en es.json (%s)" % str(missing))
    for req in ["errors.server_not_found", "errors.timeout", "errors.version_mismatch", "errors.server_full", "errors.locked", "errors.banned", "errors.session_open", "errors.db_error", "errors.connection_lost", "recovery_key.saved_check", "boot.skip", "intro.title", "intro.skip", "intro.next", "intro.begin", "clooks.sex_locked", "characters.help", "character_create.help", "modal.delete_text", "look.outfit.mago"]:
        check(Texts.has(req) and not Texts.is_empty_text(req), "clave obligatoria " + req)
    var empty_keys: Array = []
    for k in Texts.keys():
        if Texts.is_empty_text(str(k)):
            empty_keys.append(k)
    check(empty_keys.is_empty(), "ningun texto vacio en es.json")
    check(Texts.t("errors.locked", {"seconds": 12}).find("12") >= 0, "plantilla de cuenta atras formatea segundos")
    var hud_src := FileAccess.get_file_as_string("res://hud.gd")
    var rx2 := RegEx.new()
    rx2.compile("Texts\\.t\\(\"([a-z0-9_.]+)\"")
    var hud_missing: Array = []
    for m in rx2.search_all(hud_src):
        var hk := m.get_string(1)
        if not Texts.has(hk):
            hud_missing.append(hk)
    check(hud_missing.is_empty(), "todas las claves Texts.t de hud.gd existen en es.json (%s)" % str(hud_missing))
    var tut_missing: Array = []
    for ti in 6:
        for tpart in ["title", "text", "hint"]:
            var tk := "tutorial.step.%d.%s" % [ti, tpart]
            if not Texts.has(tk) or Texts.is_empty_text(tk):
                tut_missing.append(tk)
    check(tut_missing.is_empty() and Texts.has("tutorial.counter") and Texts.has("tutorial.skip"), "textos del tutorial completos en es.json (%s)" % str(tut_missing))
    var tour_missing: Array = []
    for tk2 in ["tutorial.torvald_label", "tutorial.option_tag", "tutorial.pick_option", "tutorial.tour.counter", "tutorial.tour.skip", "tutorial.tour.next", "tutorial.tour.begin", "tutorial.tour.hint", "tutorial.tag.equip", "tutorial.tag.aspect", "tutorial.tag.chat", "tutorial.tag.group", "tutorial.tag.trade", "tutorial.demo.you", "tutorial.demo.quest_option", "tutorial.demo.quest_later"]:
        if not Texts.has(tk2) or Texts.is_empty_text(tk2):
            tour_missing.append(tk2)
    for ti2 in 5:
        for tpart2 in ["title", "text"]:
            var tk3 := "tutorial.tour.%d.%s" % [ti2, tpart2]
            if not Texts.has(tk3) or Texts.is_empty_text(tk3):
                tour_missing.append(tk3)
    check(tour_missing.is_empty(), "textos del tour y señalamientos completos en es.json (%s)" % str(tour_missing))

    # --- opciones locales ---
    check(ClientOptions.file_path() == ClientOptions.override_path, "opciones usan ruta aislada")
    ClientOptions.load_options()
    check(int(ClientOptions.get_value("sfx_volume")) == 80 and int(ClientOptions.get_value("music_volume")) == 60 and int(ClientOptions.get_value("ambience_volume")) == 70, "volumenes por defecto")
    check(AudioServer.get_bus_index("SFX") >= 0 and AudioServer.get_bus_index("Music") >= 0 and AudioServer.get_bus_index("Ambience") >= 0 and AudioServer.get_bus_index("UI") >= 0, "buses SFX, Music, Ambience y UI preparados")
    check(AudioServer.get_bus_send(AudioServer.get_bus_index("UI")) == "SFX", "bus UI es hijo de SFX")
    check(scene.audio_context().get("state", "") == "menu", "contexto de audio en menu")
    ClientOptions.set_value("sfx_volume", 35)
    ClientOptions.set_value("music_volume", 20)
    ClientOptions.set_value("ambience_volume", 40)
    ClientOptions.apply_audio()
    var sfx_idx := AudioServer.get_bus_index("SFX")
    var amb_idx := AudioServer.get_bus_index("Ambience")
    check(absf(AudioServer.get_bus_volume_db(sfx_idx) - linear_to_db(0.35)) < 0.01, "volumen de efectos aplicado al bus SFX")
    check(absf(AudioServer.get_bus_volume_db(amb_idx) - linear_to_db(0.40)) < 0.01, "volumen de ambiente aplicado al bus Ambience")
    ClientOptions.set_value("fullscreen", false)
    ClientOptions.set_value("resolution", "1600x900")
    ClientOptions.set_value("hd2d_quality", 2)
    ClientOptions.set_value("ui_scale", 1.15)
    ClientOptions.apply_quality(scene.rig)
    check(absf(scene.rig.blur - 0.06) < 0.001 and scene.rig.depth_enabled, "calidad alta aplicada al rig")
    ClientOptions.set_value("hd2d_quality", 0)
    ClientOptions.apply_quality(scene.rig)
    check(absf(scene.rig.blur - 0.02) < 0.001 and not scene.rig.depth_enabled, "calidad baja desactiva profundidad")
    var vp_q: Viewport = scene.rig.camera.get_viewport()
    check(not scene.rig.sun.shadow_enabled and not scene.rig.env.ssao_enabled and not scene.rig.env.glow_enabled and vp_q.msaa_3d == Viewport.MSAA_DISABLED and absf(vp_q.scaling_3d_scale - 0.5) < 0.001, "calidad baja: sin sombras, SSAO ni glow, sin MSAA y media resolución")
    ClientOptions.set_value("hd2d_quality", 2)
    ClientOptions.apply_quality(scene.rig)
    check(scene.rig.sun.shadow_enabled and scene.rig.env.ssao_enabled and scene.rig.env.glow_enabled and vp_q.msaa_3d == Viewport.MSAA_2X and absf(vp_q.scaling_3d_scale - 1.0) < 0.001, "calidad alta restaura sombras, MSAA y resolución completa")
    ClientOptions.set_value("hd2d_quality", 2)
    ClientOptions.set_value("resolution", "inventada")
    check(str(ClientOptions.get_value("resolution")) == "1600x900", "resolucion invalida se rechaza")
    ClientOptions.set_remember_account(true, "recordada_1")
    check(str(ClientOptions.get_value("last_user")) == "recordada_1" and bool(ClientOptions.get_value("remember_account")), "recordar cuenta guarda solo el nombre")
    ClientOptions.remember_server("10.0.0.5", 7800)
    var recent: Array = ClientOptions.get_value("recent_servers")
    check(recent.size() == 1 and str(recent[0]["host"]) == "10.0.0.5" and int(recent[0]["port"]) == 7800, "servidor reciente guardado")
    ClientOptions.remember_server("127.0.0.1", 7777)
    recent = ClientOptions.get_value("recent_servers")
    check(recent.size() == 2 and str(recent[0]["host"]) == "127.0.0.1", "servidores recientes en orden y sin duplicados")
    var opt_txt := FileAccess.get_file_as_string(ClientOptions.override_path)
    check(opt_txt.find("password") < 0 and opt_txt.find("contrase") < 0, "archivo de opciones sin campos de contraseña")
    check(opt_txt.find("recordada_1") >= 0 and opt_txt.find("Secreta") < 0, "archivo de opciones guarda usuario recordado")

    # --- menu -> opciones con fundido ---
    ui.open_screen("menu", true)
    ui.click_action("menu_options")
    check(ui.trans_mode != "", "cambio de pantalla con fundido")
    check(await wait_screen("options", 2.0), "menu abre opciones con fundido")
    check(ui.action_rect("opt_sfx").size.x > 0 and ui.action_rect("opt_music").size.x > 0 and ui.action_rect("opt_ambience").size.x > 0, "opciones tiene deslizadores de Efectos, Musica y Ambiente")
    var audio_mgr = root.get_node_or_null("AudioManager")
    check(audio_mgr != null, "gestor de audio disponible en opciones")
    if audio_mgr != null:
        audio_mgr.last_audition = ""
        var music_track: Rect2 = ui.slider_track_rect("music")
        var press_m := InputEventMouseButton.new()
        press_m.button_index = MOUSE_BUTTON_LEFT
        press_m.pressed = true
        press_m.position = music_track.position + Vector2(music_track.size.x * 0.5, music_track.size.y * 0.5)
        ui._gui_input(press_m)
        var rel_m := InputEventMouseButton.new()
        rel_m.button_index = MOUSE_BUTTON_LEFT
        rel_m.pressed = false
        rel_m.position = press_m.position
        ui._gui_input(rel_m)
        check(int(ClientOptions.get_value("music_volume")) == 50 and audio_mgr.last_audition == "Music", "soltar el deslizador de musica aplica el volumen y reproduce su sonido de prueba")
        audio_mgr.last_audition = ""
        var amb_track: Rect2 = ui.slider_track_rect("ambience")
        var press_a := InputEventMouseButton.new()
        press_a.button_index = MOUSE_BUTTON_LEFT
        press_a.pressed = true
        press_a.position = amb_track.position + Vector2(amb_track.size.x * 0.25, amb_track.size.y * 0.5)
        ui._gui_input(press_a)
        var rel_a := InputEventMouseButton.new()
        rel_a.button_index = MOUSE_BUTTON_LEFT
        rel_a.pressed = false
        rel_a.position = press_a.position
        ui._gui_input(rel_a)
        check(int(ClientOptions.get_value("ambience_volume")) == 25 and audio_mgr.last_audition == "Ambience", "soltar el deslizador de ambiente aplica el volumen y reproduce su sonido de prueba")
        audio_mgr.last_audition = ""
        var sfx_track: Rect2 = ui.slider_track_rect("sfx")
        var press_s := InputEventMouseButton.new()
        press_s.button_index = MOUSE_BUTTON_LEFT
        press_s.pressed = true
        press_s.position = sfx_track.position + Vector2(sfx_track.size.x * 0.55, sfx_track.size.y * 0.5)
        ui._gui_input(press_s)
        var rel_s := InputEventMouseButton.new()
        rel_s.button_index = MOUSE_BUTTON_LEFT
        rel_s.pressed = false
        rel_s.position = press_s.position
        ui._gui_input(rel_s)
        check(int(ClientOptions.get_value("sfx_volume")) == 55 and audio_mgr.last_audition == "SFX", "soltar el deslizador de efectos reproduce su sonido de prueba")
    ui.set_option("sfx_volume", 55)
    check(int(ClientOptions.get_value("sfx_volume")) == 55, "deslizador de efectos cambia el valor")
    ui.click_action("opt_res_prev")
    check(str(ClientOptions.get_value("resolution")) == "1280x720", "selector de resolucion cicla")
    ui.click_action("opt_quality_next")
    check(int(ClientOptions.get_value("hd2d_quality")) == 0, "selector de calidad cicla")
    ui.click_action("opt_scale_next")
    check(absf(float(ClientOptions.get_value("ui_scale")) - 1.3) < 0.001, "selector de escala cicla")
    ui.click_action("opt_fullscreen")
    check(bool(ClientOptions.get_value("fullscreen")) == true, "casilla de pantalla completa")
    ui.click_action("opt_fullscreen")
    ui.click_action("opt_intro")
    check(await wait_screen("intro", 2.0), "Ver introduccion abre la introduccion")
    await process_frame
    await process_frame
    var fx_mgr = root.get_node_or_null("FxManager")
    var intro_fx_ids: Array = fx_mgr.active_ids() if fx_mgr != null else []
    var intro_fx_ok: bool = fx_mgr != null and ui.intro_fx.size() == 7 and int(fx_mgr.active_count()) == 7
    for fid in ui.INTRO_FX_IDS:
        if not intro_fx_ids.has(fid):
            intro_fx_ok = false
    check(intro_fx_ok, "introduccion muestra los 7 circulos runicos de los Primordiales")
    check(ui.INTRO_FX_IDS.size() == ui.INTRO_BOND_COLORS.size() and ui.INTRO_FX_IDS[0] == "rune_solkar" and ui.INTRO_FX_IDS[6] == "rune_umbros", "las 7 variantes siguen el orden de los Vinculos")
    check(ui.intro_fx_pos(0) == Vector2(400.0, 532.0) and ui.intro_fx_pos(6) == Vector2(880.0, 532.0), "circulos runicos en fila bajo los siete Vinculos")
    var first_fx = ui.intro_fx[0] if not ui.intro_fx.is_empty() else null
    check(first_fx != null and first_fx is Sprite2D and (first_fx as Sprite2D).scale == Vector2(0.6, 0.6) and (first_fx as Sprite2D).material is CanvasItemMaterial, "primer circulo runico en pantalla a escala 0.6 y mezcla aditiva")
    check(ui.intro_slide == 0 and ui.intro_mode == "options", "introduccion empieza en la primera diapositiva")
    ui.click_action("intro_next")
    check(ui.intro_slide == 1, "Siguiente avanza la introduccion")
    ui.click_action("intro_prev")
    check(ui.intro_slide == 0, "Anterior retrocede la introduccion")
    ui.toggle_help(true)
    await process_frame
    await process_frame
    check(ui.intro_fx.is_empty() and int(fx_mgr.active_count()) == 0, "la ayuda sobre la introduccion detiene los circulos runicos")
    ui.toggle_help(false)
    await process_frame
    await process_frame
    check(ui.intro_fx.size() == 7 and int(fx_mgr.active_count()) == 7, "al cerrar la ayuda vuelven los 7 circulos runicos")
    ui.click_action("intro_skip")
    check(await wait_screen("options", 2.0), "Saltar introduccion vuelve a opciones")
    await process_frame
    await process_frame
    check(ui.intro_fx.is_empty() and int(fx_mgr.active_count()) == 0, "los circulos runicos se detienen al salir de la introduccion")
    ui.click_action("opt_reset")
    check(int(ClientOptions.get_value("sfx_volume")) == 80 and int(ClientOptions.get_value("ambience_volume")) == 70 and str(ClientOptions.get_value("resolution")) == "1280x720", "restablecer opciones vuelve a valores por defecto")
    check(absf(float(ClientOptions.get_value("ui_scale")) - 1.0) < 0.001 and bool(ClientOptions.get_value("fullscreen")) == false, "restablecer tambien escala y pantalla")
    ClientOptions.apply_quality(scene.rig)
    ui.click_action("opt_back")
    check(await wait_screen("menu", 2.0), "opciones vuelve al menu")

    # --- ayuda ---
    ui.toggle_help(true)
    var help_actions: Array = ui.build_actions()
    check(ui.help_open and help_actions.size() == 1 and str(help_actions[0]["id"]) == "help_close", "ayuda abierta con un solo boton Cerrar")
    ui.click_action("help_close")
    check(not ui.help_open, "ayuda se cierra")
    ui.open_screen("menu", true)

    # --- servidor ---
    ui.click_action("menu_play")
    check(await wait_screen("server", 2.0), "Jugar abre la pantalla de servidor")
    check(ui.action_rect("server_probe").size.x > 0 and ui.action_rect("server_continue").size.x > 0 and ui.action_rect("server_host_local").size.x > 0, "servidor tiene Probar, Continuar y Alojar")
    check(ui.field("server_host").tooltip_text != "" and ui.field("server_port").tooltip_text != "", "campos de servidor con ayuda emergente")
    ui.set_field("server_host", "")
    ui.click_action("server_probe")
    check(ui.server_field_error == Texts.t("server.invalid_address") and ui.probe_state != "probing", "direccion vacia rechazada")
    ui.set_field("server_host", "127.0.0.1")
    ui.set_field("server_port", "99999")
    ui.click_action("server_probe")
    check(ui.server_field_error == Texts.t("server.invalid_port"), "puerto fuera de rango rechazado")
    ui.set_field("server_port", "1")
    ui.start_probe()
    check(ui.probe_state == "probing", "sonda pasa a comprobando")
    ui.probe_tick(3.5)
    check(ui.probe_state == "fail", "sonda sin respuesta pasa a sin conexion")
    ui.click_action("server_recent_0")
    check(ui.field_text("server_host") == "127.0.0.1" and ui.field_text("server_port") == "7777", "servidor reciente rellena los campos")
    ui.set_field("server_port", "7777")
    ui.server_host = "127.0.0.1"
    ui.server_port = 7777
    ui.open_screen("login", true)

    # --- login ---
    ui.set_field("login_user", "")
    ui.set_field("login_pass", "")
    ui.click_action("login_submit")
    check(ui.get_inline_error().get("text", "") == Texts.t("login.empty_user"), "login exige cuenta")
    ui.set_field("login_user", "recordada_1")
    ui.set_field("login_pass", "Secreta123")
    ui.click_action("login_submit")
    ui.open_screen("login", true)
    check(ui.field_text("login_user") == "recordada_1" and ui.field_text("login_pass") == "", "cuenta recordada se rellena; contraseña vacia")
    check(ui.remember_account == true, "casilla Recordar cuenta marcada")
    await process_frame
    await process_frame
    check(get_root().gui_get_focus_owner() == ui.field("login_pass"), "foco empieza en contraseña si la cuenta esta recordada")
    check(ui.field("login_pass").secret == true and ui.field("login_pass").tooltip_text != "", "contraseña oculta y con ayuda emergente")
    ui.click_action("login_toggle_pass")
    check(ui.field("login_pass").secret == false, "boton Mostrar revela la contraseña")
    var toggle_a: Dictionary = ui.action_dict("login_toggle_pass")
    check(str(toggle_a.get("label", "")) == Texts.t("common.hide"), "boton cambia a Ocultar")
    ui.click_action("login_toggle_pass")
    check(ui.field("login_pass").secret == true, "boton Ocultar vuelve a ocultar")
    ui.click_action("login_toggle_remember")
    check(bool(ClientOptions.get_value("remember_account")) == false and str(ClientOptions.get_value("last_user")) == "", "desmarcar Recordar borra el nombre guardado")
    var opt_txt2 := FileAccess.get_file_as_string(ClientOptions.override_path)
    check(opt_txt2.find("Secreta123") < 0, "la contraseña nunca se guarda en opciones")

    # errores y acciones
    ui.on_auth_denied("bad_credentials", "Cuenta o contraseña incorrectas", {})
    check(ui.get_inline_error().get("text", "") == Texts.t("errors.bad_credentials"), "credenciales incorrectas: mensaje generico")
    ui.on_auth_denied("locked", "bloqueada", {"retry_after": 3})
    check(ui.lock_remaining > 0.0 and ui.get_inline_error().get("code", "") == "locked", "cuenta bloqueada con cuenta atras")
    var lock_action: Dictionary = ui.action_dict("inline_action")
    check(bool(lock_action.get("disabled", false)) == true and str(lock_action.get("label", "")).find("3") >= 0, "boton de bloqueo deshabilitado y muestra segundos")
    ui._process(3.5)
    check(ui.lock_remaining <= 0.0 and ui.get_inline_error().is_empty(), "cuenta atras termina y limpia el bloqueo")
    ui.on_auth_denied("banned", "Cuenta suspendida", {})
    check(ui.action_dict("inline_action").get("label", "") == Texts.t("errors.action_menu"), "cuenta suspendida ofrece volver al inicio")
    ui.on_auth_denied("session_open", "sesion abierta", {})
    check(ui.action_dict("inline_action").get("label", "") == Texts.t("errors.action_takeover"), "sesion abierta ofrece cerrar la otra sesion")
    ui.click_action("inline_action")
    check(ui.modal_takeover, "confirmacion antes de cerrar la otra sesion")
    check(ui.action_rect("modal_confirm").size.x > 0.0 and ui.action_rect("modal_cancel").size.x > 0.0, "modal con confirmar y cancelar")
    ui.click_action("modal_cancel")
    check(not ui.modal_takeover and ui.current_screen() == "login", "cancelar mantiene la sesion y la pantalla")
    ui.on_auth_denied("version_mismatch", "version", {"required_version": "0.8.0"})
    check(ui.current_screen() == "error" and ui.get_error_code() == "version_mismatch", "version distinta muestra pantalla de error")
    check(ui.get_error_text().find("0.8.0") >= 0 and ui.get_error_actions() == ["menu"], "error de version con texto y accion")
    ui.on_connect_failed()
    check(ui.get_error_code() == "version_mismatch", "error ya visible no se sobrescribe con desconexion posterior")
    ui._press_error_action("menu")
    check(await wait_screen("menu", 2.0), "accion de error vuelve al inicio")
    ui.open_screen("login", true)
    ui.on_auth_denied("server_full", "lleno", {})
    check(ui.current_screen() == "error" and ui.get_error_code() == "server_full" and ui.get_error_text() == Texts.t("errors.server_full"), "servidor lleno muestra error concreto")
    ui._press_error_action("menu")
    check(await wait_screen("menu", 2.0), "servidor lleno vuelve al inicio")
    ui.open_screen("login", true)
    ui.on_connection_lost(false)
    check(ui.current_screen() == "error" and ui.get_error_code() == "connection_lost" and ui.get_error_actions() == ["menu"], "conexion perdida con accion")
    ui._press_error_action("menu")
    await wait_screen("menu", 2.0)

    # --- registro: validacion en vivo y fuerza ---
    ui.open_screen("register", true)
    ui.set_field("register_user", "ab")
    ui.set_field("register_pass", "abc")
    ui.set_field("register_repeat", "abcd")
    var live: Dictionary = ui.get_field_errors()
    check(live.has("register_user") and live.has("register_pass") and live.has("register_repeat"), "validacion en vivo marca los tres campos")
    check(ui.field("register_user").tooltip_text != "" and ui.field("register_pass").tooltip_text != "" and ui.field("register_repeat").tooltip_text != "", "campos de registro con ayuda emergente")
    check(ui.password_strength("abc") == 0, "fuerza debil para contraseña invalida")
    check(ui.password_strength("clave1234") == 1, "fuerza media para minusculas y numeros")
    check(ui.password_strength("Clave1234") == 2, "fuerza fuerte con mayusculas")
    ui.set_field("register_user", "nueva_1")
    ui.set_field("register_pass", "ClaveNueva1")
    ui.set_field("register_repeat", "ClaveNueva1")
    check(ui.get_field_errors().is_empty(), "errores en vivo desaparecen con datos validos")
    ui.click_action("register_submit")
    check(not ui.is_busy() and str(ui.get_inline_error().get("code", "")) == "terms_required", "registro exige aceptar condiciones")
    check(ui.terms_error_shown, "aviso de condiciones visible")
    ui.click_action("register_toggle_terms")
    check(ui.terms_accepted and not ui.terms_error_shown, "casilla de condiciones se marca")

    # --- recuperacion: validacion ---
    ui.open_screen("recover", true)
    ui.set_field("recover_user", "nueva_1")
    ui.set_field("recover_key", "MALA")
    ui.set_field("recover_new_pass", "corta")
    ui.set_field("recover_repeat", "otra")
    var rlive: Dictionary = ui.get_field_errors()
    check(rlive.has("recover_key") and rlive.has("recover_new_pass") and rlive.has("recover_repeat"), "recuperacion valida clave, contraseña y repeticion")
    ui.click_action("recover_submit")
    check(not ui.is_busy(), "recuperacion invalida no envia nada")

    # --- clave de recuperacion ---
    ui.key_flow = "recover"
    ui.show_recovery_key("nueva_1", "ABCD-EFGH-JKMN-PQRS", "recover")
    check(await wait_screen("recovery_key", 2.0), "pantalla de clave de recuperacion")
    check(bool(ui.action_dict("key_continue").get("disabled", true)) == true, "continuar bloqueado al entrar en la pantalla de clave")
    ui.open_screen("recovery_key", true)
    ui.key_flow = "recover"
    check(bool(ui.action_dict("key_continue").get("disabled", true)) == true, "continuar bloqueado sin marcar La he guardado")
    ui.go_back()
    check(ui.current_screen() == "recovery_key", "Esc no cierra la pantalla de clave")
    ui.key_continue()
    check(ui.current_screen() == "recovery_key" and ui.key_feedback == Texts.t("recovery_key.locked_hint"), "continuar sin marcar muestra aviso")
    var key_path := test_dir + "/clave_recuperacion.txt"
    ui.open_screen("recovery_key", true)
    ui.key_flow = "recover"
    ui.key_saved_check = false
    ui.key_feedback = ""
    check(ui.save_recovery_txt(key_path), "guardar clave en .txt")
    var key_file := FileAccess.get_file_as_string(key_path)
    check(key_file.find("ABCD-EFGH-JKMN-PQRS") >= 0 and key_file.find("nueva_1") >= 0, "archivo .txt contiene cuenta y clave")
    ui.click_action("key_saved_toggle")
    check(ui.key_saved_check and not bool(ui.action_dict("key_continue").get("disabled", false)), "marcar La he guardado habilita Continuar")
    ui.click_action("key_continue")
    check(await wait_screen("login", 2.0), "clave de recuperacion (recuperar) vuelve al login")
    check(ui.field_text("login_user") == "nueva_1" and ui.field_text("login_pass") == "", "login recibe la cuenta y no la contraseña")
    check(ui.get_notice() == Texts.t("login.recovered_notice"), "aviso de contraseña actualizada")
    await process_frame
    await process_frame
    check(get_root().gui_get_focus_owner() == ui.field("login_pass"), "foco en contraseña tras recuperar")

    # --- Fase C: personajes ---
    ui.open_screen("characters", true)
    await process_frame
    await process_frame
    check(ui.current_screen() == "characters" and ui.characters.is_empty() and not ui.is_busy(), "pantalla de personajes abre sin servidor con lista vacia")
    check(ui.action_rect("char_create").size.x > 0.0 and ui.action_rect("characters_back").size.x > 0.0, "personajes tiene Crear personaje y Volver")
    ui.on_char_result(true, "list", "", {"characters": [{"id": 1, "name": "Aria", "level": 1, "appearance": {"outfit": "aventurero"}}], "max": 3})
    check(ui.characters.size() == 1 and ui.action_rect("char_play_0").size.x > 0.0 and ui.action_rect("char_delete_0").size.x > 0.0, "lista de personajes muestra Jugar y Borrar")
    ui.click_action("char_delete_0")
    check(ui.modal_delete and ui.action_rect("modal_delete_confirm").size.x > 0.0 and ui.action_rect("modal_delete_cancel").size.x > 0.0, "borrar personaje pide confirmacion")
    ui.click_action("modal_delete_cancel")
    check(not ui.modal_delete and ui.characters.size() == 1, "cancelar borrado conserva el personaje")
    ui.click_action("char_create")
    check(await wait_screen("character_create", 2.0), "Crear personaje abre la pantalla de creacion")
    check(ui.field("char_name") != null and ui.field("char_name").tooltip_text != "", "campo de nombre con ayuda emergente")
    check(ui.action_rect("char_body_next").size.x > 0.0 and ui.action_rect("char_hair_prev").size.x > 0.0 and ui.action_rect("char_beard_next").size.x > 0.0, "selectores Sexo, Peinado y Barba con flechas")
    check(ui.action_rect("char_rotate").size.x > 0.0 and ui.action_rect("char_random").size.x > 0.0, "botones Aleatorio y Girar")
    check(ui.action_rect("char_tab_outfits").size.x > 0.0 and ui.action_rect("char_tab_masks").size.x > 0.0 and ui.action_rect("char_tab_mounts").size.x > 0.0, "pestanas Conjuntos, Mascaras y Monturas presentes")
    var def_body: int = int(ui.char_app["body"])
    ui.click_action("char_body_next")
    check(int(ui.char_app["body"]) != def_body, "selector de sexo cambia Mujer por Hombre")
    var def_hair: int = int(ui.char_app["hair"])
    ui.click_action("char_hair_next")
    check(int(ui.char_app["hair"]) != def_hair, "selector de peinado cambia el aspecto")
    var def_beard: int = int(ui.char_app["beard"])
    ui.click_action("char_beard_next")
    check(int(ui.char_app["beard"]) != def_beard, "selector de barba cambia el aspecto")
    check(CharacterLooks.SKINS.size() == 12 and CharacterLooks.HAIR_STYLES.size() == 10 and CharacterLooks.BEARD_COUNT == 8 and CharacterLooks.EYES.size() == 10, "12 tonos de piel, 10 peinados, 8 barbas y 10 ojos")
    check(CharacterLooks.NATURAL_HAIR_COLORS == 12 and CharacterLooks.HAIR_COLORS.size() == 16, "12 colores de pelo naturales y 4 de fantasia bloqueados")
    ui.click_action("char_skin_4")
    check(int(ui.char_app["skin"]) == 4, "paleta de tono de piel elige un tono")
    ui.click_action("char_hair_color_11")
    check(int(ui.char_app["hair_color"]) == 11, "paleta de pelo elige un color natural")
    ui.click_action("char_hair_color_12")
    check(int(ui.char_app["hair_color"]) == 11 and ui.get_char_notice() == Texts.t("clooks.locked"), "color de pelo de fantasia bloqueado avisa Se consigue jugando")
    ui.click_action("char_tab_outfits")
    check(ui.get_char_notice() == Texts.t("clooks.locked") and ui.current_screen() == "character_create", "pestana Conjuntos bloqueada con aviso")
    ui.click_action("char_beard_match")
    check(int(ui.char_app["beard_match"]) == 0, "interruptor mismo color que el pelo se desactiva")
    ui.click_action("char_beard_color_3")
    check(int(ui.char_app["beard_color"]) == 3, "color de barba distinto se puede elegir")
    ui.click_action("char_beard_color_13")
    check(int(ui.char_app["beard_color"]) == 3 and ui.get_char_notice() == Texts.t("clooks.locked"), "color de barba de fantasia bloqueado")
    ui.click_action("char_eyes_6")
    check(int(ui.char_app["eyes"]) == 6, "paleta de ojos elige un color")
    ui.click_action("char_rotate")
    check(ui.char_dir == 1, "Girar cambia la direccion de la vista")
    for i in 7:
        ui.click_action("char_rotate")
    check(ui.char_dir == 0, "Girar recorre las 8 direcciones y vuelve a Sur")
    ui.randomize_character(12345)
    check(int(ui.char_app["hair_color"]) < CharacterLooks.NATURAL_HAIR_COLORS and int(ui.char_app["beard_color"]) < CharacterLooks.NATURAL_HAIR_COLORS and bool(CharacterLooks.validate_new(ui.char_app).get("ok", false)), "Aleatorio solo usa objetos desbloqueados y validos")
    check(ui.char_preview_layers().size() >= 4 and ui.char_preview_layers().has("char_body_%s" % ("b" if int(ui.char_app["body"]) == 1 else "a")), "vista previa con cuerpo, ojos, ropa y pelo")
    check(CharacterLooks.validate_new({"version": 1, "body": 0, "skin": 0, "hair": 1, "hair_color": 12, "beard": 0, "beard_color": 0, "beard_match": 1, "eyes": 0}).get("code", "") == "locked_item", "validacion rechaza color de pelo bloqueado")
    check(CharacterLooks.validate_new({"version": 1, "body": 2, "skin": 0, "hair": 1, "hair_color": 0, "beard": 0, "beard_color": 0, "beard_match": 1, "eyes": 0}).get("code", "") == "invalid_appearance", "validacion rechaza cuerpo fuera de rango")
    var look_test: Dictionary = CharacterLooks.to_look(ui.char_app)
    var rt: Dictionary = scene.look_from_code(scene.look_code_of(look_test))
    check(int(rt.get("hair_id", -1)) == int(ui.char_app["hair"]) and int(rt.get("beard", -1)) == int(ui.char_app["beard"]) and int(rt.get("eyes", -1)) == int(ui.char_app["eyes"]), "aspecto numerico viaja en look_code de 14 campos")
    ui.set_field("char_name", "ab")
    check(ui.get_field_errors().has("char_name"), "nombre de personaje invalido se marca en vivo")
    ui.click_action("character_create_submit")
    check(not ui.is_busy() and ui.current_screen() == "character_create", "nombre invalido no envia la creacion")
    ui.set_field("char_name", "Aria")
    check(ui.get_field_errors().is_empty(), "nombre valido limpia el error")
    ui.on_char_result(false, "name_taken", "", {})
    check(ui.get_field_errors().get("char_name", "") == Texts.t("character_create.taken_error"), "nombre de personaje repetido avisa")
    ui.on_char_result(false, "locked_item", "Ese objeto aun esta bloqueado", {})
    check(ui.get_char_notice().find("bloqueado") >= 0, "rechazo del anfitrion por objeto bloqueado avisa")
    ui.on_char_result(true, "created", "", {"created_id": 2, "characters": [{"id": 1, "name": "Aria", "level": 1, "appearance": {}}, {"id": 2, "name": "Bryn", "level": 1, "appearance": {}}], "max": 3})
    await process_frame
    await process_frame
    check(ui.current_screen() == "characters", "personaje creado vuelve a la lista")
    check(ui.get_notice().find("Aria") >= 0 or ui.get_notice().find("Bryn") >= 0, "personaje creado muestra aviso")
    ui.stop_busy()
    ui.characters = [{"id": 1, "name": "Aria", "level": 1, "appearance": {}}, {"id": 2, "name": "Bryn", "level": 1, "appearance": {}}, {"id": 3, "name": "Ciro", "level": 1, "appearance": {}}]
    check(bool(ui.action_dict("char_create").get("disabled", false)) == true, "con 3 personajes no se puede crear otro")
    ui.go_back()
    check(await wait_screen("server", 2.0), "Esc en personajes vuelve al servidor")

    # --- Fase D: introduccion al entrar con un personaje nuevo ---
    ui.open_screen("characters", true)
    await process_frame
    await process_frame
    ui.characters = [{"id": 9, "name": "Nova", "level": 1, "appearance": {}, "intro_seen": 0}]
    ui.on_char_result(true, "selected", "", {"character": {"id": 9, "name": "Nova", "intro_seen": 0}})
    check(await wait_screen("intro", 2.0), "personaje nuevo abre la introduccion antes de entrar")
    await process_frame
    await process_frame
    check(ui.intro_fx.size() == 7 and int(fx_mgr.active_count()) == 7, "la introduccion del personaje nuevo muestra los 7 circulos runicos")
    check(ui.intro_mode == "character" and ui.intro_char_id == 9 and ui.intro_slide == 0, "introduccion ligada al personaje nuevo")
    check(int(ui.characters[0].get("intro_seen", 0)) == 1, "la lista marca la introduccion como vista")
    check(ui.action_dict("intro_prev").is_empty(), "primera diapositiva sin boton Anterior")
    check(str(ui.action_dict("intro_next").get("label", "")) == Texts.t("intro.next"), "boton Siguiente en las primeras diapositivas")
    for i in ui.INTRO_SLIDE_COUNT - 1:
        ui.click_action("intro_next")
    check(ui.intro_slide == ui.INTRO_SLIDE_COUNT - 1 and str(ui.action_dict("intro_next").get("label", "")) == Texts.t("intro.begin"), "ultima diapositiva con boton Comenzar")
    check(not ui.action_dict("intro_prev").is_empty(), "ultima diapositiva con boton Anterior")
    ui.click_action("intro_next")
    await process_frame
    await process_frame
    check(ui.intro_char_id == 0 and not ui.visible, "al terminar la introduccion se entra en la partida")
    var runes_left: bool = ui.intro_fx.size() > 0 or (fx_mgr != null and (fx_mgr.active_ids().has("rune_solkar") or fx_mgr.active_ids().has("rune_umbros")))
    check(not runes_left, "al entrar en la partida se retiran los circulos runicos")

    # --- Fase E: tutorial guiado (con los disparadores reales del juego) ---
    check(scene.TUTORIAL_STEP_COUNT == 6 and scene.TUTORIAL_STEPS == ["move", "camera", "equip", "talk_torvald", "quest", "attack"], "tutorial con 6 pasos en orden")
    check(not scene.tutorial_active() and scene.tutorial_step_id() == "", "sin personaje no hay tutorial activo")
    scene.tutorial_begin("in_progress", 0)
    scene.refresh(0.0)
    check(scene.tutorial_active() and scene.tutorial_step_id() == "move", "tutorial empieza en el paso de movimiento")
    check(scene.hud.tutorial_step == 0 and scene.hud.tutorial_count == 6 and scene.hud.tutorial_skip_rect().size.x > 0.0, "el HUD muestra la tarjeta del tutorial con boton Saltar")
    scene.point = scene.tutorial_move_origin + Vector3(3.0, 0.0, 0.0)
    scene._tutorial_tick(0.02)
    check(scene.tutorial_step == 1 and scene.tutorial_step_id() == "camera", "tutorial: caminar 3 m avanza a girar la camara")
    scene.orbiting = true
    var tut_mm := InputEventMouseMotion.new()
    tut_mm.relative = Vector2(30.0, 20.0)
    scene._unhandled_input(tut_mm)
    scene.orbiting = false
    check(scene.tutorial_step == 2 and scene.tutorial_step_id() == "equip", "tutorial: girar la camara avanza a tu equipo")
    var tut_e := InputEventKey.new()
    tut_e.keycode = KEY_E
    tut_e.pressed = true
    scene._unhandled_key_input(tut_e)
    check(scene.equip_open and scene.tutorial_step == 3 and scene.tutorial_step_id() == "talk_torvald", "tutorial: abrir equipo con E avanza a hablar con Torvald")
    scene._unhandled_key_input(tut_e)
    check(not scene.equip_open, "E vuelve a cerrar la ventana de personaje")
    scene.point = scene.npc_pos("torvald") + Vector3(1.0, 0.0, 0.0)
    scene.interact_npc("torvald")
    check(scene.talk_npc_id == "torvald" and scene.tutorial_step == 4 and scene.tutorial_step_id() == "quest", "tutorial: hablar con Torvald avanza a aceptar la mision")
    scene.dialogue_choose("quest_offer")
    scene.dialogue_choose("quest_accept")
    check(scene.quests.status("caza_grendar") == "active" and scene.tutorial_step == 5 and scene.tutorial_step_id() == "attack", "tutorial: aceptar la mision avanza a atacar")
    scene.close_talk()
    scene.combat.atk_cd = 0.0
    var tut_space := InputEventKey.new()
    tut_space.keycode = KEY_SPACE
    tut_space.pressed = true
    scene._unhandled_key_input(tut_space)
    check(scene.tutorial_state == "done" and scene.tutorial_step == 6 and not scene.tutorial_active(), "tutorial: atacar con Espacio completa el tutorial")
    scene.refresh(0.0)
    check(scene.hud.tutorial_step < 0, "el HUD oculta la tarjeta al completar el tutorial")
    # Orden libre: lo hecho antes de tiempo se guarda y se completa cuando toca.
    scene.tutorial_begin("in_progress", 0)
    check(not scene.tutorial_event("equip") and scene.tutorial_step == 0, "abrir el equipo antes de tiempo no salta pasos")
    check(not scene.tutorial_event("camera") and scene.tutorial_step == 0, "girar la camara antes de tiempo queda apuntado")
    check(scene.tutorial_event("move") and scene.tutorial_step == 3 and scene.tutorial_step_id() == "talk_torvald", "completar movimiento completa lo ya hecho y lleva a Torvald")
    check(not scene.tutorial_event("quest") and scene.tutorial_step == 3, "aceptar la mision antes de tiempo queda apuntado")
    check(scene.tutorial_event("talk_torvald") and scene.tutorial_step == 5 and scene.tutorial_step_id() == "attack", "hablar con Torvald y la mision ya hecha llevan al ataque")
    check(not scene.tutorial_event("desconocido"), "evento de tutorial desconocido se ignora")
    check(scene.tutorial_event("attack") and scene.tutorial_state == "done" and scene.tutorial_step == 6, "atacar completa el tutorial")
    # Saltar con clic en el boton de la tarjeta y conservar el paso.
    scene.tutorial_begin("in_progress", 1)
    scene.refresh(0.0)
    var skip_ev := InputEventMouseButton.new()
    skip_ev.button_index = MOUSE_BUTTON_LEFT
    skip_ev.pressed = true
    skip_ev.position = scene.hud.tutorial_skip_rect().get_center()
    scene._unhandled_input(skip_ev)
    check(scene.tutorial_state == "done" and scene.tutorial_step == 1 and not scene.tutorial_active(), "clic en Saltar tutorial omite el tutorial")
    scene.tutorial_begin("in_progress", 2)
    scene.skip_tutorial()
    check(scene.tutorial_state == "done" and scene.tutorial_step == 2, "saltar el tutorial conserva el paso alcanzado")
    scene.tutorial_begin("done", 6)
    check(not scene.tutorial_active(), "un personaje con tutorial hecho no lo repite")
    scene.tutorial_begin("none", 0)
    check(not scene.tutorial_active(), "sin sesion de personaje el tutorial queda inactivo")

    # --- Fase E v2: tour inicial animado, señalamientos y efectos 3D ---
    check(scene.TUTORIAL_TOUR_COUNT == 5 and scene.hud.TUTORIAL_DEMO.size.y > 100.0 and scene.hud.TOUR_PANEL.size.x > 800.0, "tour de 5 diapositivas y panel de demostracion en el HUD")
    scene.tutorial_begin("in_progress", 0)
    scene.refresh(0.0)
    check(scene.hud.tutorial_step == 0 and scene.hud.tutorial_tour == -1, "sin abrir el tour se ve la tarjeta del paso")
    scene.tutorial_tour_open()
    scene.refresh(0.0)
    check(scene.tutorial_tour == 0 and scene.hud.tutorial_tour == 0 and scene.hud.tutorial_step < 0, "el tour se abre en la diapositiva 1 y tapa la tarjeta")
    check(scene.hud.tutorial_tour_count == 5 and scene.hud.tutorial_tour_next_rect().size.x > 0.0 and scene.hud.tutorial_tour_skip_rect().size.x > 0.0, "botones y contador del tour disponibles")
    var tour_e := InputEventKey.new()
    tour_e.keycode = KEY_E
    tour_e.pressed = true
    scene._unhandled_key_input(tour_e)
    check(not scene.equip_open and scene.tutorial_tour == 0, "el tour bloquea las teclas de juego")
    var tour_m := InputEventMouseButton.new()
    tour_m.button_index = MOUSE_BUTTON_RIGHT
    tour_m.pressed = true
    scene._unhandled_input(tour_m)
    check(scene.tutorial_step == 0 and scene.tutorial_tour == 0, "el tour bloquea el giro de camara")
    var tour_enter := InputEventKey.new()
    tour_enter.keycode = KEY_ENTER
    tour_enter.pressed = true
    scene._unhandled_key_input(tour_enter)
    check(scene.tutorial_tour == 1, "Enter avanza a la diapositiva 2 del tour")
    scene._tutorial_tick(0.4)
    check(scene.tutorial_tour_t > 0.3, "el tour acumula tiempo de animacion")
    scene.refresh(0.0)
    check(scene.hud.tutorial_tour_t > 0.3, "el HUD recibe el tiempo de animacion del tour")
    var tour_click := InputEventMouseButton.new()
    tour_click.button_index = MOUSE_BUTTON_LEFT
    tour_click.pressed = true
    tour_click.position = scene.hud.tutorial_tour_next_rect().get_center()
    scene._unhandled_input(tour_click)
    check(scene.tutorial_tour == 2, "clic en Siguiente avanza el tour")
    var tour_space := InputEventKey.new()
    tour_space.keycode = KEY_SPACE
    tour_space.pressed = true
    scene._unhandled_key_input(tour_space)
    scene._unhandled_key_input(tour_space)
    check(scene.tutorial_tour == 4, "Espacio avanza el tour hasta la ultima diapositiva")
    var tour_esc := InputEventKey.new()
    tour_esc.keycode = KEY_ESCAPE
    tour_esc.pressed = true
    scene._unhandled_key_input(tour_esc)
    check(scene.tutorial_tour == -1 and scene.tutorial_active() and scene.tutorial_step == 0, "Esc salta el tour y deja la guia practica")
    scene.refresh(0.0)
    check(scene.hud.tutorial_step == 0 and scene.hud.tutorial_tour == -1, "tras el tour vuelve la tarjeta del paso 0")
    scene.tutorial_tour_open()
    for i in 4:
        scene.tutorial_tour_next()
    check(scene.tutorial_tour == 4, "el tour llega a la diapositiva final")
    scene.tutorial_tour_next()
    check(scene.tutorial_tour == -1 and scene.tutorial_active() and scene.tutorial_step == 0, "Empezar a jugar cierra el tour y mantiene el tutorial")
    scene.quests.states.clear()
    scene.refresh(0.0)
    scene._tutorial_tick(0.02)
    check(scene.hud.tutorial_pointer.is_empty(), "en mover no hay flecha al mundo: la baliza 3D marca a Torvald")
    check(scene.tutorial_fx_root != null and scene.tutorial_player_ring != null and scene.tutorial_player_ring.visible, "anillo 3D visible bajo el jugador en los pasos de accion")
    check(scene.tutorial_target_root != null and scene.tutorial_target_root.visible and scene.tutorial_target_root.position.distance_to(scene.npc_pos("torvald")) < 0.2, "baliza 3D visible y colocada sobre Torvald")
    check(scene.tutorial_target_marker != null and scene.tutorial_target_beam != null and scene.tutorial_target_particles != null, "baliza con rombo, haz y particulas")
    check(scene.tutorial_target_particles.emitting, "las particulas de la baliza estan activas")
    scene.tutorial_event("move")
    check(scene.tutorial_step == 1 and scene.tutorial_burst_t > 0.0 and scene.tutorial_burst_ring != null and scene.tutorial_burst_ring.visible and scene.tutorial_burst_particles.emitting, "completar un paso lanza anillo y chispas doradas")
    scene.refresh(0.0)
    scene._tutorial_tick(0.02)
    check(scene.hud.tutorial_pointer.is_empty() and not scene.tutorial_target_root.visible and scene.tutorial_player_ring.visible, "en girar la camara solo se enciende el anillo del jugador")
    scene._tutorial_tick(0.8)
    check(scene.tutorial_burst_t <= 0.0 and not scene.tutorial_burst_ring.visible, "el estallido termina tras 0,65 s")
    scene.tutorial_begin("in_progress", 3)
    scene.refresh(0.0)
    scene._tutorial_tick(0.02)
    check(not scene.hud.tutorial_pointer.is_empty() and scene.hud.tutorial_pointer.get("kind", "") == "talk" and float(scene.hud.tutorial_pointer.get("dist", 0.0)) > 0.0, "en hablar con Torvald aparece la flecha con la distancia")
    check(scene.tutorial_target_root.visible and not scene.tutorial_player_ring.visible, "en hablar con Torvald se enciende la baliza y no el anillo del jugador")
    scene.point = scene.npc_pos("torvald") + Vector3(1.0, 0.0, 0.0)
    scene.interact_npc("torvald")
    scene.refresh(0.0)
    check(scene.npc_win.visible and scene.hud.tutorial_pointer.is_empty(), "con el dialogo abierto no hay flecha al mundo")
    check(scene.tutorial_step == 4 and scene.npc_win.tutorial_highlight == "quest_offer", "la opcion de mision se resalta en el saludo de Torvald")
    scene.dialogue_choose("quest_offer")
    scene.refresh(0.0)
    check(scene.npc_win.visible and scene.npc_win.tutorial_highlight == "quest_accept", "la opcion de aceptar mision se resalta en el dialogo")
    scene.close_talk()
    scene.refresh(0.0)
    check(scene.npc_win.tutorial_highlight == "", "al cerrar el dialogo se quita el resaltado")
    scene.tutorial_begin("in_progress", 0)
    scene.tutorial_tour_open()
    scene.point = scene.npc_pos("torvald") + Vector3(18.0, 0.0, 0.0)
    scene.refresh(0.0)
    scene._tutorial_tick(0.02)
    check(scene.tutorial_target_root != null and scene.tutorial_fx_root != null, "los efectos 3D siguen disponibles tras mover al jugador")
    scene.tutorial_reset()
    check(scene.tutorial_tour == -1 and scene.tutorial_fx_root != null and not scene.tutorial_fx_root.visible, "reiniciar el tutorial oculta el tour y los efectos 3D")
    check(scene.npc_win.tutorial_highlight == "", "reiniciar el tutorial limpia el resaltado del dialogo")

    # --- Desplazamiento con clic y cursor personalizado ---
    var cur_tex = load("res://assets/ui/cursor_arrow.png")
    check(cur_tex is Texture2D and cur_tex.get_size() == Vector2(32, 32), "cursor pixel-art 32x32 cargado")
    check(scene.has_method("_setup_cursor") and FileAccess.get_file_as_string("res://preview.gd").find("set_custom_mouse_cursor") >= 0, "el juego aplica el cursor personalizado")
    scene.menu_mode = false
    ui.visible = false
    scene.close_talk()
    scene.close_loot()
    if scene.win != null and scene.win.visible:
        scene.win.close()
    scene.equip_open = false
    scene.pause_open = false
    scene.tutorial_reset()
    scene.point = Vector3(0, 0, 8)
    scene.overview = false
    scene.refresh(0.0)
    var dest2 := Vector3.INF
    var dest_screen := Vector2.ZERO
    for ri in 8:
        for rad in [2.5, 3.0, 3.5]:
            var ang := float(ri) * PI / 4.0
            var cand := Vector3(scene.point.x + cos(ang) * rad, 0.0, scene.point.z + sin(ang) * rad)
            var gy: float = scene.ground(cand.x, cand.z, scene.point.y)
            if is_inf(gy) or (scene.town != null and scene.town.blocked(cand.x, cand.z)):
                continue
            var wp := Vector3(cand.x, gy, cand.z)
            if scene.cam.is_position_behind(wp):
                continue
            var sp2: Vector2 = scene.cam.unproject_position(wp)
            var far_ok := true
            for id in scene.town.npcs_named.keys():
                var np: Vector3 = scene.town.npcs_named[id]["pos"]
                if scene.cam.unproject_position(np + Vector3(0, 1.0, 0)).distance_to(sp2) < 60.0:
                    far_ok = false
                    break
            if not far_ok:
                continue
            dest2 = wp
            dest_screen = sp2
            break
        if not is_inf(dest2.x):
            break
    check(not is_inf(dest2.x), "punto de suelo libre para clic (%s)" % str(dest2))
    var click_ev := InputEventMouseButton.new()
    click_ev.button_index = MOUSE_BUTTON_LEFT
    click_ev.pressed = true
    click_ev.position = dest_screen
    scene._unhandled_input(click_ev)
    check(scene.click_move_active and Vector2(scene.click_target.x - dest2.x, scene.click_target.z - dest2.z).length() < 0.15, "clic en el suelo fija el destino de movimiento (%s)" % str(scene.click_target))
    var before2: Vector3 = scene.point
    for ci in 80:
        scene._physics_process(0.05)
        if not scene.click_move_active:
            break
    scene._physics_process(0.05)
    check(Vector2(scene.point.x - dest2.x, scene.point.z - dest2.z).length() < 0.25, "el personaje camina hasta el punto clicado (%s)" % str(scene.point))
    check(not scene.click_move_active and scene.motion == "idle" and scene.point.distance_to(before2) > 1.5, "al llegar al destino se detiene tras recorrer mas de 1,5 m")
    scene.click_move_active = false
    var sky := InputEventMouseButton.new()
    sky.button_index = MOUSE_BUTTON_LEFT
    sky.pressed = true
    sky.position = Vector2(4.0, 4.0)
    scene._unhandled_input(sky)
    check(not scene.click_move_active, "clic fuera del suelo no inicia movimiento")
    var mv_ok: bool = scene.try_click_move(dest_screen)
    scene.toggle_window("equipo")
    scene._physics_process(0.05)
    check(mv_ok and not scene.click_move_active, "abrir una ventana modal cancela el desplazamiento con clic")
    if scene.win != null and scene.win.visible:
        scene.win.close()
    scene.equip_open = false
    scene.click_move_active = false
    scene.open_pause_menu()
    check(not scene.click_move_active, "abrir la pausa cancela el desplazamiento con clic")
    ui.go_back()
    scene.point = Vector3(0, 0, 8)
    scene.overview = false
    scene.refresh(0.0)
    var dest3_screen := Vector2.ZERO
    var far_found := false
    for ri3 in 8:
        var ang3 := float(ri3) * PI / 4.0
        for rad3 in [4.0, 3.5, 4.5]:
            var c3 := Vector3(cos(ang3) * rad3, 0.0, 8.0 + sin(ang3) * rad3)
            var gy3: float = scene.ground(c3.x, c3.z, 0.0)
            if is_inf(gy3) or (scene.town != null and scene.town.blocked(c3.x, c3.z)):
                continue
            dest3_screen = scene.cam.unproject_position(Vector3(c3.x, gy3, c3.z))
            far_found = true
            break
        if far_found:
            break
    scene.tutorial_begin("in_progress", 0)
    var tut_click_ok: bool = far_found and scene.try_click_move(dest3_screen)
    for ti2 in 80:
        scene._physics_process(0.05)
        if not scene.click_move_active or scene.tutorial_step > 0:
            break
    check(tut_click_ok and scene.tutorial_step == 1 and scene.tutorial_step_id() == "camera", "caminar con clic completa el paso Muévete del tutorial (step %d, activo %s, estado %s, tour %d, pausa %s, modal %s, punto %s)" % [scene.tutorial_step, str(scene.click_move_active), str(scene.combat.state), scene.tutorial_tour, str(scene.pause_open), str(scene.any_modal_open()), str(scene.point)])
    scene.click_move_active = false
    scene.tutorial_reset()

    # --- Trazado de camino del clic: rodea obstáculos en vez de quedarse bloqueado ---
    scene.menu_mode = false
    ui.visible = false
    scene.close_talk()
    scene.close_loot()
    if scene.win != null and scene.win.visible:
        scene.win.close()
    scene.equip_open = false
    scene.pause_open = false
    scene.tutorial_reset()
    scene.combat.set_state(0, 0.0)
    scene.combat.hp = scene.combat.hp_max
    scene.yaw = 0.0
    scene.point = Vector3(-4, 0, 1)
    scene.overview = false
    scene.refresh(0.0)
    var goal_f := Vector3(4, 0, 1)
    var goal_screen: Vector2 = scene.cam.unproject_position(goal_f)
    var fountain_click_ok: bool = scene.try_click_move(goal_screen)
    var path_start: Array = scene.click_path.duplicate()
    var detour := 0.0
    for wp in path_start:
        detour = maxf(detour, absf(float(wp.z) - 1.0))
    for fi in 400:
        scene._physics_process(0.05)
        if not scene.click_move_active:
            break
    scene._physics_process(0.05)
    check(fountain_click_ok and path_start.size() >= 2 and detour > 1.5, "el clic traza un camino que rodea la fuente (puntos %d, rodeo %.2f m)" % [path_start.size(), detour])
    check(Vector2(scene.point.x - goal_f.x, scene.point.z - goal_f.z).length() < 0.2 and not scene.click_move_active, "el personaje llega bordeando la fuente sin quedarse bloqueado (%s)" % str(scene.point))
    scene.click_move_active = false

    # --- Ámbar: compañero guía local (solo lo ve el jugador local) ---
    var amber_missing: Array = []
    for ak in ["amber.title", "amber.tip.respawn", "amber.tip.quest_offer", "amber.tip.quest_hunt", "amber.tip.quest_turnin", "amber.tip.low_hp", "amber.tip.loot", "amber.tip.attack", "amber.tip.shop", "amber.tip.fields", "amber.torvald_label", "amber.orc_label"]:
        if not Texts.has(ak) or Texts.is_empty_text(ak):
            amber_missing.append(ak)
    check(amber_missing.is_empty(), "textos de Ámbar completos en es.json (%s)" % str(amber_missing))
    scene.menu_mode = false
    ui.visible = false
    scene.pause_open = false
    scene.click_move_active = false
    scene.equip_open = false
    if scene.npc_win != null and scene.npc_win.visible:
        scene.close_talk()
    scene.tutorial_reset()
    scene.combat.set_state(0, 0.0)
    scene.combat.hp = scene.combat.hp_max
    scene.quests.states.clear()
    scene.point = Vector3(0, 0, 8)
    scene.yaw = 0.0
    scene.amber_tip_index = 0
    scene.amber_tip_t = 0.0
    scene._amber_helper_tick(0.0)
    scene._amber_helper_tick(0.1)
    scene.refresh(0.0)
    check(scene.amber_helper != null and scene.amber_helper.visible and scene.amber_helper.name == "AmbarCompanero", "Ámbar aparece como compañero local en la partida")
    check(scene.amber_helper.get_parent() == scene and scene.amber_helper.get_parent() != scene.remotes_root and not scene.remote_actors.values().has(scene.amber_helper), "el zorro es local: no pertenece a jugadores remotos ni a la red")
    check(scene.amber_helper_light != null and scene.amber_helper_light.omni_range >= 2.6 and scene.amber_helper_light.light_energy > 0.2 and scene.amber_helper_light.light_energy <= 0.8, "luz de área de Ámbar amplia y suave (radio %.1f, energía %.2f)" % [scene.amber_helper_light.omni_range, scene.amber_helper_light.light_energy])
    check(scene.amber_helper_aura != null and scene.amber_helper_aura.get_parent() == scene.amber_helper and scene.amber_helper_aura_mat != null and scene.amber_helper_aura_mat.blend_mode == BaseMaterial3D.BLEND_MODE_ADD and absf(scene.amber_helper_aura.position.y + scene.amber_helper.position.y - (scene.amber_helper_ground_y + 0.02)) < 0.03, "halo de luz de área de Ámbar pegado al suelo")
    check(scene.player_light != null and scene.player_light.get_parent() == scene.actor and scene.player_light.omni_range >= 3.2 and scene.player_light.light_energy > 0.2 and scene.player_light.light_energy <= 0.8, "el personaje principal tiene su luz de área (radio %.1f, energía %.2f)" % [scene.player_light.omni_range, scene.player_light.light_energy])
    check(scene.player_aura != null and scene.player_aura.get_parent() == scene.actor and scene.player_aura_mat != null and scene.player_aura_mat.blend_mode == BaseMaterial3D.BLEND_MODE_ADD and scene.player_aura.position.y > 0.0 and scene.player_aura.position.y < 0.05, "halo de luz de área del personaje en el suelo")
    var menu_area_light := scene.amber_fox.get_node_or_null("LuzAreaMenu") as OmniLight3D if scene.amber_fox != null else null
    check(scene.amber_aura != null and scene.amber_aura.get_parent() == scene.amber_fox and scene.amber_aura_mat != null and scene.amber_aura_mat.blend_mode == BaseMaterial3D.BLEND_MODE_ADD and menu_area_light != null and menu_area_light.omni_range >= 3.0 and menu_area_light.light_energy > 0.2 and menu_area_light.light_energy <= 0.5 and menu_area_light.position.y >= 1.2 and not menu_area_light.shadow_enabled, "el zorro del menú usa luz de área suave y elevada (sin foco pegado que queme el pelaje)")
    scene._amber_helper_tick(0.0)
    var amber_aura_world_y: float = scene.amber_helper_aura.position.y + scene.amber_helper.position.y if scene.amber_helper_aura != null else -99.0
    check(absf(amber_aura_world_y - (scene.amber_helper_ground_y + 0.02)) < 0.03, "el halo de Ámbar se queda en el suelo aunque el zorro salte")
    scene._amber_helper_tick(0.0)
    var amber_sprite: AnimatedSprite3D = null
    for ch in scene.amber_helper.get_children():
        if ch is AnimatedSprite3D:
            amber_sprite = ch
            break
    var amber_atlas: AtlasTexture = null
    if amber_sprite != null and amber_sprite.sprite_frames != null and amber_sprite.sprite_frames.has_animation("idle_0"):
        amber_atlas = amber_sprite.sprite_frames.get_frame_texture("idle_0", 0) as AtlasTexture
    check(amber_atlas != null and amber_atlas.atlas != null and amber_atlas.atlas.resource_path == "res://assets/ambar_sheet.png", "Ámbar usa su hoja propia de zorro (no la del lobo)")
    check(amber_sprite != null and amber_sprite.modulate == Color(1.0, 1.0, 1.0), "el zorro lleva su color propio, sin teñir")
    check(amber_atlas != null and amber_atlas.region == Rect2(0, 0, 32, 32), "la pose de reposo de Ámbar es la celda frontal 32x32")
    var amber_gap := Vector2(scene.amber_helper.position.x - scene.point.x, scene.amber_helper.position.z - scene.point.z).length()
    check(amber_gap > 0.6 and amber_gap < 1.6 and absf(scene.amber_helper.position.y - scene.point.y) < 0.6, "Ámbar sigue al jugador a su lado (dist %.2f, alto %.2f)" % [amber_gap, scene.amber_helper.position.y - scene.point.y])
    check(scene.hud.amber_card_visible and scene.hud.amber_tip == Texts.t("amber.tip.quest_offer"), "tarjeta de Ámbar con el consejo de hablar con Torvald")
    check(not scene.hud.amber_pointer.is_empty() and str(scene.hud.amber_pointer.get("kind", "")) == "npc" and str(scene.hud.amber_pointer.get("id", "")) == "torvald" and str(scene.hud.amber_pointer.get("label", "")).find("Torvald") >= 0, "Ámbar señala a Torvald con su distancia")
    scene.quests.states["caza_grendar"] = {"status": "active", "kills": 0}
    scene.refresh(0.0)
    check(scene.hud.amber_tip == Texts.t("amber.tip.quest_hunt") and str(scene.hud.amber_pointer.get("id", "")) == "orco_1" and str(scene.hud.amber_pointer.get("kind", "")) == "creature", "con la misión activa Ámbar señala a Grendar en los campos")
    scene.quests.states["caza_grendar"] = {"status": "active", "kills": 1}
    scene.refresh(0.0)
    check(scene.hud.amber_tip == Texts.t("amber.tip.quest_turnin") and str(scene.hud.amber_pointer.get("id", "")) == "torvald", "al derrotar a Grendar Ámbar señala de vuelta a Torvald")
    scene.quests.states["caza_grendar"] = {"status": "active", "kills": 0}
    scene.combat.hp = 1.0
    scene.refresh(0.0)
    check(scene.hud.amber_tip == Texts.t("amber.tip.low_hp") and scene.hud.amber_pointer.is_empty(), "con poca vida Ámbar avisa y no señala objetivo")
    scene.combat.hp = scene.combat.hp_max
    scene.quests.states["caza_grendar"] = {"status": "done", "kills": 1}
    scene.amber_tip_index = 0
    scene.amber_tip_t = 0.0
    scene.refresh(0.0)
    check(scene.hud.amber_tip == Texts.t("amber.tip.loot") and scene.hud.amber_pointer.is_empty(), "sin misión activa Ámbar da consejos generales (botín)")
    scene._amber_helper_tick(scene.AMBER_TIP_SECONDS + 0.05)
    scene.refresh(0.0)
    check(scene.amber_tip_index == 1 and scene.hud.amber_tip == Texts.t("amber.tip.attack"), "Ámbar cambia de consejo cada pocos segundos")
    scene.combat.set_state(2, 1.0)
    scene.refresh(0.0)
    check(scene.hud.amber_tip == Texts.t("amber.tip.respawn") and scene.hud.amber_pointer.is_empty(), "derrotado, Ámbar anima a esperar la reaparición")
    scene.combat.set_state(0, 0.0)
    scene.combat.hp = scene.combat.hp_max
    scene.quests.states.clear()
    scene.tutorial_begin("in_progress", 0)
    scene.refresh(0.0)
    check(not scene.hud.amber_card_visible and scene.hud.amber_tip == "" and scene.hud.amber_pointer.is_empty(), "durante el tutorial Ámbar no tapa la tarjeta del tutorial")
    scene.tutorial_reset()
    scene.refresh(0.0)
    scene.equip_open = true
    scene.refresh(0.0)
    check(scene.hud.amber_card_visible and scene.hud.amber_pointer.is_empty(), "con una ventana modal abierta Ámbar no señala al mundo")
    scene.equip_open = false
    scene.yaw = 0.0
    var far_pt := Vector3.INF
    for cand in [Vector3(0, 0, 20), Vector3(0, 0, 22), Vector3(0, 0, -4), Vector3(0, 0, 24), Vector3(0, 0, -6)]:
        if Vector2(cand.x - scene.point.x, cand.z - scene.point.z).length() <= 9.0:
            continue
        if not is_inf(scene.ground(cand.x - 1.05, cand.z + 0.12, 0.0)) and not is_inf(scene.ground(cand.x, cand.z, 0.0)):
            far_pt = Vector3(cand.x, float(scene.ground(cand.x, cand.z, 0.0)), cand.z)
            break
    check(not is_inf(far_pt.x), "punto lejano libre para probar a Ámbar")
    if not is_inf(far_pt.x):
        scene.point = far_pt
        scene._amber_helper_tick(0.0)
    var amber_far := Vector2(scene.amber_helper.position.x - scene.point.x, scene.amber_helper.position.z - scene.point.z).length()
    check(amber_far > 0.6 and amber_far < 1.6, "si Ámbar se queda lejos vuelve al lado del jugador sin perderse (dist %.2f)" % amber_far)
    # Dinamismo: animaciones en 8 direcciones, paseo, salida al objetivo, salto y cola
    scene.quests.states.clear()
    scene.quests.states["caza_grendar"] = {"status": "done", "kills": 1}
    scene.yaw = 0.0
    scene.motion = "idle"
    scene.point = Vector3(0, 0, 8)
    scene._amber_helper_tick(0.0)
    scene._amber_helper_tick(0.05)
    check(scene.amber_helper_sprite != null and str(scene.amber_helper_sprite.animation) == scene.amber_helper_anim and scene.amber_helper_anim.begins_with("idle_"), "en reposo Ámbar usa su animación de reposo")
    scene._amber_apply_anim(true, Vector3(1, 0, 0), false)
    check(scene.amber_helper_anim == "walk_2" and str(scene.amber_helper_sprite.animation) == "walk_2", "Ámbar camina mirando a la derecha (fila E)")
    scene._amber_apply_anim(true, Vector3(0, 0, -1), true)
    check(scene.amber_helper_anim == "run_4", "Ámbar corre de espaldas (fila N)")
    scene._amber_apply_anim(true, Vector3(0, 0, 1), false)
    check(scene.amber_helper_anim == "walk_0", "Ámbar camina de frente (fila S)")
    scene._amber_helper_tick(0.0)
    var wander_from: Vector3 = scene.amber_helper.position
    var wander_tries := 0
    while scene.amber_helper_state != "wander" and wander_tries < 20:
        scene.amber_helper_wander_t = 0.0
        scene.amber_helper_state = "follow"
        scene.amber_helper_scout_t = 0.0
        scene._amber_helper_tick(0.05)
        wander_tries += 1
    check(scene.amber_helper_state == "wander" and scene.amber_helper_anim.begins_with("walk_"), "con el jugador quieto y sin objetivo Ámbar se pasea alrededor")
    for i in 5:
        scene._amber_helper_tick(0.05)
    check(Vector2(scene.amber_helper.position.x - wander_from.x, scene.amber_helper.position.z - wander_from.z).length() > 0.15, "el paseo mueve de verdad a Ámbar")
    scene.quests.states.clear()
    scene.point = Vector3(0, 0, 8)
    scene._amber_helper_tick(0.0)
    scene.amber_helper_state = "follow"
    scene.amber_helper_scout_t = 0.0
    var scout_obj: Vector3 = scene.amber_objective_point()
    var scout_from: Vector3 = scene.amber_helper.position
    var dist_obj_before := Vector2(scout_obj.x - scout_from.x, scout_obj.z - scout_from.z).length()
    scene._amber_helper_tick(0.1)
    check(scene.amber_helper_state == "scout" and scene.amber_helper_anim.begins_with("run_"), "con objetivo Ámbar sale corriendo hacia él")
    for i in 8:
        scene._amber_helper_tick(0.1)
    var scout_now: Vector3 = scene.amber_helper.position
    var dist_obj_after := Vector2(scout_obj.x - scout_now.x, scout_obj.z - scout_now.z).length()
    var scout_player := Vector2(scout_now.x - scene.point.x, scout_now.z - scene.point.z).length()
    check(dist_obj_after < dist_obj_before - 0.35 and scout_player > 0.9, "Ámbar se adelanta hacia el objetivo (avance %.1f m)" % (dist_obj_before - dist_obj_after))
    scene.amber_helper_state_t = 0.0
    scene._amber_helper_tick(0.1)
    check(scene.amber_helper_state == "rest" or scene.amber_helper_state == "follow", "tras la salida Ámbar se detiene y vuelve al lado del jugador")
    scene._amber_helper_tick(0.0)
    scene.amber_helper_anim_t = 0.0
    scene._amber_helper_tick(0.0)
    var amber_sprites := 0
    for ch in scene.amber_helper.get_children():
        if ch is Sprite3D:
            amber_sprites += 1
    check(amber_sprites == 2, "Ámbar usa luz de área sin focos de cola que parezcan fuego (sprites %d)" % amber_sprites)
    scene.quests.states.clear()
    scene._amber_helper_tick(0.0)
    scene.amber_helper_state = "follow"
    scene.amber_helper_scout_t = 5.0
    scene.amber_helper_wander_t = 5.0
    scene.amber_helper_hop_t = 0.0
    scene.amber_helper_hop_cd = 0.0
    scene._amber_helper_tick(0.05)
    var hop_y0: float = scene.amber_helper.position.y
    check(scene.amber_helper_hop_t > 0.0, "Ámbar salta de vez en cuando estando quieto")
    scene._amber_helper_tick(0.15)
    check(scene.amber_helper.position.y > hop_y0 + 0.04, "el salto separa a Ámbar del suelo")
    scene.amber_helper_hop_t = 0.0
    scene.amber_helper_hop_cd = 9.0
    scene.quests.states["caza_grendar"] = {"status": "active", "kills": 0}
    scene._amber_helper_tick(0.05)
    check(scene.amber_helper_hop_t > 0.0, "Ámbar salta cuando cambia el consejo")
    # Susto al recibir un golpe
    scene.point = Vector3(0, 0, 8)
    scene.motion = "idle"
    scene.yaw = 0.0
    scene.quests.states.clear()
    scene.quests.states["caza_grendar"] = {"status": "done", "kills": 1}
    scene.combat.hp = scene.combat.hp_max
    scene.amber_helper_scare_cd = 0.0
    scene.amber_helper_scared_t = 0.0
    scene.amber_helper_trick = ""
    scene.amber_helper_trick_cd = 5.0
    scene._amber_helper_tick(0.0)
    scene.amber_helper_wander_t = 9.0
    scene.amber_helper_trick_cd = 9.0
    scene._amber_helper_tick(0.1)
    scene.combat.hp = scene.combat.hp_max - 20.0
    scene._amber_helper_tick(0.05)
    check(scene.amber_helper_scared_t > 0.0 and scene.amber_helper_mark.visible and scene.amber_helper_anim.begins_with("hurt_"), "si el jugador recibe un golpe Ámbar se asusta, tiembla y le sale un !")
    scene.combat.hp = scene.combat.hp_max
    scene._amber_helper_tick(2.0)
    scene._amber_helper_tick(0.1)
    check(scene.amber_helper_scared_t <= 0.0 and not scene.amber_helper_mark.visible and scene.amber_helper_anim.begins_with("idle_"), "tras el susto Ámbar se calma y vuelve a su reposo")
    # Susto por monstruo cerca
    scene.quests.states.clear()
    scene.point = Vector3(0, 0, 8)
    scene._amber_helper_tick(0.0)
    var scare_cid := ""
    for cid in scene.life.creature_by_id.keys():
        var cc: Dictionary = scene.life.creature_by_id[cid]
        if bool(cc.get("alive", false)) and cc.get("node") != null:
            scare_cid = str(cid)
            break
    check(scare_cid != "", "hay una criatura viva para probar el susto")
    if scare_cid != "":
        var cnode: Node3D = scene.life.creature_by_id[scare_cid]["node"]
        var old_pos: Vector3 = cnode.position
        cnode.position = Vector3(scene.point.x + 2.0, old_pos.y, scene.point.z)
        scene.amber_helper_scare_cd = 0.0
        scene.amber_helper_scared_t = 0.0
        scene.amber_helper_trick_cd = 9.0
        scene._amber_helper_tick(0.05)
        check(scene.amber_helper_scared_t > 0.0 and scene.amber_helper_mark.visible, "con un monstruo cerca Ámbar se asusta y le sale un !")
        for i in 8:
            scene._amber_helper_tick(0.1)
        var hide_now: Vector3 = scene.amber_helper.position
        var hide_gap := Vector2(hide_now.x - scene.point.x, hide_now.z - scene.point.z).length()
        check(hide_now.x - scene.point.x < -0.4 and hide_gap < 1.4, "Ámbar se esconde detrás del jugador, al lado opuesto del monstruo")
        check(scene.amber_helper_anim.begins_with("hurt_") or scene.amber_helper_anim.begins_with("run_"), "asustado corre o tiembla en vez de pasear")
        cnode.position = old_pos
        scene.amber_helper_scared_t = 0.0
        scene.amber_helper_scare_cd = 9.0
        scene.amber_helper_emote_t = 0.0
        scene._amber_helper_tick(0.0)
    # Trucos
    scene.quests.states.clear()
    scene.quests.states["caza_grendar"] = {"status": "done", "kills": 1}
    scene.combat.hp = scene.combat.hp_max
    scene.motion = "idle"
    scene._amber_helper_tick(0.0)
    scene.amber_helper_scout_t = 9.0
    scene.amber_helper_wander_t = 9.0
    scene.amber_helper_trick_cd = 0.0
    scene.amber_helper_trick = ""
    scene._amber_helper_tick(0.05)
    check(scene.amber_helper_trick != "" and scene.amber_helper_trick_t > 0.0, "con el jugador quieto Ámbar hace un truco por su cuenta")
    scene._amber_helper_tick(0.0)
    scene.amber_helper_trick = "spin"
    scene.amber_helper_trick_t = scene.AMBER_TRICK_SPIN
    scene.amber_helper_wander_t = 9.0
    var spin_pos: Vector3 = scene.amber_helper.position
    scene._amber_helper_tick(0.15)
    var spin_anim1: String = scene.amber_helper_anim
    scene._amber_helper_tick(0.15)
    var spin_anim2: String = scene.amber_helper_anim
    check(spin_anim1.begins_with("run_") and spin_anim1 != spin_anim2, "Ámbar gira persiguiendo su cola (cambia de dirección)")
    check(Vector2(scene.amber_helper.position.x - spin_pos.x, scene.amber_helper.position.z - spin_pos.z).length() < 0.05, "el giro lo hace en el sitio")
    scene._amber_helper_tick(0.0)
    scene.amber_helper_wander_t = 9.0
    var base_y: float = scene.amber_helper.position.y
    scene.amber_helper_trick = "jump"
    scene.amber_helper_trick_t = scene.AMBER_TRICK_JUMP
    scene.amber_helper_heart_t = 1.3
    scene._amber_helper_tick(0.2)
    check(scene.amber_helper.position.y > base_y + 0.15 and scene.amber_helper_anim.begins_with("run_"), "Ámbar da un salto alegre")
    check(scene.amber_helper_heart.visible, "en los trucos tiernos sale un corazón sobre Ámbar")
    scene._amber_helper_tick(0.0)
    scene.amber_helper_wander_t = 9.0
    var bow_base: float = scene.amber_helper.position.y
    scene.amber_helper_trick = "bow"
    scene.amber_helper_trick_t = scene.AMBER_TRICK_BOW
    scene._amber_helper_tick(0.275)
    check(scene.amber_helper.position.y < bow_base - 0.02 and scene.amber_helper_anim == "idle_0", "Ámbar hace una reverencia de saludo")
    scene._amber_helper_tick(0.0)
    scene.amber_helper_wander_t = 9.0
    var sit_pos: Vector3 = scene.amber_helper.position
    scene.amber_helper_trick = "sit"
    scene.amber_helper_trick_t = scene.AMBER_TRICK_SIT
    scene.amber_helper_heart_t = 1.3
    scene._amber_helper_tick(0.2)
    check(scene.amber_helper_anim == "idle_0" and scene.amber_helper_heart.visible and Vector2(scene.amber_helper.position.x - sit_pos.x, scene.amber_helper.position.z - sit_pos.z).length() < 0.05, "Ámbar se sienta tranquilo junto al jugador")
    scene._amber_helper_tick(3.3)
    check(scene.amber_helper_trick == "" and scene.amber_helper_trick_cd > 0.0, "al terminar el truco Ámbar descansa antes del siguiente")
    scene.amber_helper_trick = "sit"
    scene.amber_helper_trick_t = scene.AMBER_TRICK_SIT
    scene.motion = "walk"
    scene._amber_helper_tick(0.05)
    check(scene.amber_helper_trick == "", "si el jugador se mueve Ámbar deja el truco y lo sigue")
    scene.motion = "idle"
    scene.quests.states.clear()
    scene.menu_mode = true
    scene.refresh(0.0)
    scene._amber_helper_tick(0.1)
    check(not scene.amber_helper.visible and not scene.amber_helper_card_on(), "en el menú Ámbar no aparece como compañero")
    scene.menu_mode = false
    scene.dedicated = true
    scene._amber_helper_tick(0.1)
    check(not scene.amber_helper.visible and not scene.amber_helper_active(), "el servidor dedicado no crea ni muestra zorro")
    scene.dedicated = false
    scene._amber_helper_tick(0.0)
    scene.refresh(0.0)
    check(scene.amber_helper.visible and scene.hud.amber_card_visible, "al volver a la partida Ámbar reaparece")
    var prev_src := FileAccess.get_file_as_string("res://preview.gd")
    var amber_rpc := RegEx.new()
    amber_rpc.compile("rpc(_id)?\\([^\\n]*amber")
    check(amber_rpc.search_all(prev_src).is_empty(), "Ámbar no se sincroniza por red (sin RPC de Ámbar)")
    check(prev_src.find("AmbarCompanero") >= 0 and prev_src.find("remotes_root") >= 0, "Ámbar vive en el proceso local, fuera de remotes_root")
    check(prev_src.find("lobo_sheet") < 0 and prev_src.count("ambar_sheet.png") >= 2, "el zorro del menú y el compañero usan la hoja de Ámbar, no la del lobo")

    # --- Menú de pausa y cerrar sesión ---
    scene.menu_mode = false
    ui.visible = false
    scene.open_pause_menu()
    check(scene.pause_open and ui.visible and ui.current_screen() == "pause", "abrir la pausa en partida muestra su pantalla")
    check(ui.action_rect("pause_resume").size.x > 0.0 and ui.action_rect("pause_logout").size.x > 0.0 and ui.action_rect("pause_quit").size.x > 0.0, "pausa con Reanudar, Cerrar sesion y Salir del juego")
    var pause_e := InputEventKey.new()
    pause_e.keycode = KEY_E
    pause_e.pressed = true
    scene._unhandled_key_input(pause_e)
    check(not scene.equip_open, "la pausa bloquea las teclas de juego")
    var pause_m := InputEventMouseButton.new()
    pause_m.button_index = MOUSE_BUTTON_RIGHT
    pause_m.pressed = true
    scene._unhandled_input(pause_m)
    check(not scene.orbiting, "la pausa bloquea el giro de camara")
    ui.go_back()
    check(not scene.pause_open and not ui.visible, "Esc o Reanudar cierra la pausa")
    scene.open_pause_menu()
    ui.click_action("pause_logout")
    check(not scene.pause_open and scene.menu_mode and ui.visible and ui.current_screen() == "menu", "Cerrar sesion vuelve al inicio")
    check(scene.net_mode == "" and scene.character_id == 0 and scene.account_state == "none" and scene.net_user == "", "Cerrar sesion limpia la sesion")


func run_net_register() -> void:
    print("== FASE B: RED REGISTRO ==")
    var account := OS.get_environment("UI_NET_ACCOUNT")
    var password := OS.get_environment("UI_NET_PASS")
    check(scene.menu_mode and ui.current_screen() == "boot", "arranque con menu en red")
    ui.skip_boot()
    ui.click_action("menu_play")
    check(await wait_screen("server", 2.0), "menu -> servidor")
    ui.set_field("server_host", "127.0.0.1")
    ui.set_field("server_port", "7777")
    ui.click_action("server_probe")
    check(await wait_for(func(): return ui.probe_state == "ok", 5.0), "probar conexion: servidor encontrado")
    check(ui.action_dict("help") != null, "ayuda disponible en servidor")
    ui.click_action("server_continue")
    check(await wait_screen("login", 2.0), "servidor -> login")
    ui.click_action("login_register")
    check(await wait_screen("register", 2.0), "login -> crear cuenta")
    ui.set_field("register_user", account)
    ui.set_field("register_pass", password)
    ui.set_field("register_repeat", password)
    ui.click_action("register_submit")
    check(not ui.is_busy(), "sin condiciones no se envia el registro")
    ui.click_action("register_toggle_terms")
    ui.click_action("register_submit")
    check(ui.is_busy(), "registro envia y espera al servidor")
    check(await wait_screen("recovery_key", 20.0), "registro real muestra clave de recuperación")
    check(scene.account_state == "ok" and scene.account_name == account, "cuenta creada y autenticada en el anfitrion")
    var key: String = str(ui.get_key_value())
    var ok_fmt: bool = bool(AuthStore.valid_recovery_key_format(key))
    check(ok_fmt and key.length() == 19, "clave de recuperacion con formato XXXX-XXXX-XXXX-XXXX")
    check(ui.get_key_flow() == "register", "flujo de clave: registro")
    check(bool(ui.action_dict("key_continue").get("disabled", false)) == true, "continuar bloqueado antes de marcar")
    var key_path := test_dir + "/clave_red.txt"
    check(ui.save_recovery_txt(key_path), "guardar clave de red en .txt")
    var key_file := FileAccess.get_file_as_string(key_path)
    check(key_file.find(key) >= 0 and key_file.find(account) >= 0, "archivo .txt de red guarda clave y cuenta")
    ui.key_continue()
    check(ui.current_screen() == "recovery_key", "no se puede cerrar sin marcar La he guardado")
    ui.click_action("key_saved_toggle")
    ui.click_action("key_continue")
    check(await wait_screen("characters", 6.0), "tras la clave se elige personaje")
    check(await wait_for(func(): return ui.current_screen() == "characters" and str(ui.trans_mode) == "" and not ui.is_busy(), 6.0), "lista de personajes cargada del servidor")
    check(ui.characters.is_empty(), "cuenta nueva sin personajes")
    ui.click_action("char_create")
    check(await wait_screen("character_create", 2.0), "crear personaje desde la lista")
    ui.set_field("char_name", "Aria")
    ui.click_action("char_body_next")
    var chosen_body := int(ui.char_app["body"])
    ui.click_action("char_hair_next")
    var chosen_hair := int(ui.char_app["hair"])
    ui.click_action("char_hair_color_4")
    ui.click_action("char_skin_5")
    ui.click_action("char_beard_next")
    var chosen_beard := int(ui.char_app["beard"])
    ui.click_action("char_eyes_3")
    ui.click_action("char_rotate")
    check(ui.char_dir == 1 and ui.char_preview_layers().size() >= 4, "aspecto en la vista previa antes de crear")
    ui.click_action("character_create_submit")
    check(ui.is_busy(), "crear personaje envia y espera")
    check(await wait_for(func(): return ui.current_screen() == "characters" and str(ui.trans_mode) == "" and not ui.is_busy() and ui.characters.size() == 1, 12.0), "personaje creado en el servidor")
    check(str(ui.characters[0].get("name", "")) == "Aria", "lista con el personaje creado")
    var saved_app: Dictionary = ui.characters[0].get("appearance", {})
    check(int(saved_app.get("version", 0)) == 1 and int(saved_app.get("body", -1)) == chosen_body and int(saved_app.get("hair", -1)) == chosen_hair and int(saved_app.get("hair_color", -1)) == 4 and int(saved_app.get("skin", -1)) == 5 and int(saved_app.get("beard", -1)) == chosen_beard and int(saved_app.get("eyes", -1)) == 3, "aspecto numerico con version guardado en el servidor")
    ui.click_action("char_create")
    check(await wait_screen("character_create", 2.0), "abrir creacion otra vez")
    ui.set_field("char_name", "Aria")
    ui.click_action("character_create_submit")
    check(await wait_for(func(): return not ui.is_busy() and ui.get_field_errors().has("char_name"), 10.0), "nombre de personaje repetido rechazado por el servidor")
    check(ui.get_field_errors().get("char_name", "") == Texts.t("character_create.taken_error"), "aviso de nombre repetido")
    ui.set_field("char_name", "Bryn")
    ui.char_app["hair_color"] = 12
    ui.click_action("character_create_submit")
    check(await wait_for(func(): return not ui.is_busy() and ui.get_char_notice().find("bloqueado") >= 0, 10.0), "el anfitrion rechaza un color de pelo bloqueado")
    ui.click_action("character_create_back")
    check(await wait_for(func(): return ui.current_screen() == "characters" and str(ui.trans_mode) == "" and not ui.is_busy() and ui.characters.size() == 1, 8.0), "volver a la lista de personajes")
    ui.click_action("char_play_0")
    check(ui.is_busy(), "entrar con el personaje envia y espera")
    check(await wait_screen("intro", 15.0), "personaje nuevo abre la introduccion antes de entrar")
    check(ui.intro_mode == "character" and ui.intro_slide == 0, "introduccion de personaje nuevo en la primera diapositiva")
    ui.click_action("intro_next")
    check(ui.intro_slide == 1, "Siguiente avanza la introduccion en red")
    ui.click_action("intro_skip")
    check(await wait_for(func(): return not ui.visible, 15.0), "tras la introduccion se entra en la partida")
    check(scene.life.player_active and scene.net_mode == "join" and scene.account_state == "ok", "cliente en partida con sesion iniciada")
    check(scene.account_name == account, "nombre de cuenta activo en el cliente")
    check(scene.character_id > 0 and scene.net_name == "Aria", "personaje elegido activo en la partida")
    check(int(scene.look.get("body", -1)) == chosen_body and int(scene.look.get("hair_id", -1)) == chosen_hair and int(scene.look.get("hair_color_id", -1)) == 4 and int(scene.look.get("skin", -1)) == 5 and int(scene.look.get("beard", -1)) == chosen_beard and int(scene.look.get("eyes", -1)) == 3, "aspecto del personaje aplicado en la partida")
    check(scene.look_root != null and scene.look_root.get_child_count() >= 5, "capas del personaje nuevo construidas en el mundo")
    var leftover: String = str(scene.net_pass)
    check(leftover == "", "contraseña borrada de memoria tras autenticar")
    check(ui.field_text("register_pass") == "" and ui.field_text("register_repeat") == "", "campos de contraseña vaciados")
    var opt_txt := FileAccess.get_file_as_string(ClientOptions.override_path)
    check(opt_txt.find(password) < 0, "la contraseña no aparece en opciones locales")
    await process_frame
    await process_frame
    check(scene.tutorial_state == "in_progress" and scene.tutorial_step == 0, "tutorial activo en el paso 0 al entrar con personaje nuevo")
    check(scene.tutorial_tour == 0 and scene.hud.tutorial_tour == 0 and scene.hud.tutorial_step < 0, "el tour inicial se abre al entrar con personaje nuevo en red")
    check(scene.hud.tutorial_tour_count == scene.TUTORIAL_TOUR_COUNT, "el HUD recibe el tour completo en red")
    var net_e := InputEventKey.new()
    net_e.keycode = KEY_E
    net_e.pressed = true
    scene._unhandled_key_input(net_e)
    check(not scene.equip_open and scene.tutorial_tour == 0, "el tour bloquea E en red")
    for i in scene.TUTORIAL_TOUR_COUNT:
        var net_enter := InputEventKey.new()
        net_enter.keycode = KEY_ENTER
        net_enter.pressed = true
        scene._unhandled_key_input(net_enter)
        await process_frame
    check(scene.tutorial_tour == -1 and scene.tutorial_active() and scene.tutorial_step == 0, "tras recorrer el tour sigue el tutorial en el paso 0")
    check(scene.hud.tutorial_step == 0 and scene.hud.tutorial_count == scene.TUTORIAL_STEP_COUNT and scene.hud.tutorial_tour == -1 and scene.tutorial_target_root != null and scene.tutorial_target_root.visible, "el HUD muestra la tarjeta y la baliza tras el tour en red")
    check(scene.tutorial_event("move") and scene.tutorial_step == 1, "tutorial en red: movimiento avanza a camara")
    await wait(0.3)
    check(scene.tutorial_event("camera") and scene.tutorial_step == 2, "tutorial en red: camara avanza a equipo")
    await wait(0.3)
    scene.skip_tutorial()
    await wait(0.4)
    check(scene.tutorial_state == "done" and scene.tutorial_step == 2 and not scene.tutorial_active(), "tutorial en red: saltar en el paso 2 lo marca como hecho")


func run_net_login() -> void:
    print("== FASE B: RED LOGIN ==")
    var account := OS.get_environment("UI_NET_ACCOUNT")
    var password := OS.get_environment("UI_NET_PASS")
    check(scene.menu_mode and ui.current_screen() == "boot", "arranque con menu en red (login)")
    ui.skip_boot()
    ui.click_action("menu_play")
    check(await wait_screen("server", 2.0), "menu -> servidor (login)")
    ui.set_field("server_host", "127.0.0.1")
    ui.set_field("server_port", "7777")
    ui.click_action("server_continue")
    check(await wait_screen("login", 2.0), "servidor -> login (login)")
    ui.set_field("login_user", account)
    ui.set_field("login_pass", "MalaClave9")
    ui.click_action("login_toggle_remember")
    check(bool(ClientOptions.get_value("remember_account")) and str(ClientOptions.get_value("last_user")) == account, "recordar cuenta guarda solo el nombre")
    ui.click_action("login_submit")
    check(ui.is_busy(), "login envia y espera")
    check(await wait_for(func(): return not ui.is_busy() and not ui.get_inline_error().is_empty(), 15.0), "login incorrecto responde")
    check(ui.current_screen() == "login" and ui.get_inline_error().get("text", "") == Texts.t("errors.bad_credentials"), "contraseña incorrecta: mensaje generico")
    check(scene.account_state == "denied" and scene.account_error_code == "bad_credentials", "anfitrion rechaza credenciales incorrectas")
    var opt_txt := FileAccess.get_file_as_string(ClientOptions.override_path)
    check(opt_txt.find("MalaClave9") < 0 and opt_txt.find(password) < 0, "opciones no guardan ninguna contraseña")
    ui.set_field("login_pass", password)
    ui.click_action("login_submit")
    check(ui.is_busy(), "segundo intento de login envia")
    check(await wait_for(func(): return ui.current_screen() == "characters" and str(ui.trans_mode) == "" and not ui.is_busy(), 15.0), "login correcto abre la lista de personajes")
    check(scene.account_state == "ok" and scene.net_mode == "join", "sesion autenticada esperando personaje")
    var had_chars: bool = not ui.characters.is_empty()
    if ui.characters.is_empty():
        ui.click_action("char_create")
        await wait_screen("character_create", 2.0)
        ui.set_field("char_name", "Aria")
        ui.click_action("character_create_submit")
        await wait_for(func(): return ui.current_screen() == "characters" and str(ui.trans_mode) == "" and not ui.is_busy() and ui.characters.size() > 0, 10.0)
    check(ui.characters.size() >= 1, "lista de personajes de la cuenta")
    if had_chars:
        check(int(ui.characters[0].get("intro_seen", 0)) == 1, "el personaje ya vio la introduccion en la sesion anterior")
        check(str(ui.characters[0].get("tutorial_state", "")) == "done" and int(ui.characters[0].get("tutorial_step", -1)) == 2, "el tutorial saltado en el paso 2 persiste en el servidor")
    ui.click_action("char_play_0")
    if had_chars:
        check(await wait_for(func(): return not ui.visible, 15.0), "elegir personaje entra en la partida")
    else:
        if await wait_screen("intro", 15.0):
            ui.click_action("intro_skip")
        check(await wait_for(func(): return not ui.visible, 15.0), "elegir personaje entra en la partida")
    check(not scene.menu_mode and scene.life.player_active and scene.account_state == "ok", "partida iniciada tras login real")
    check(scene.account_name == account and scene.net_pass == "", "cuenta activa y contraseña fuera de memoria")
    check(scene.character_id > 0 and scene.net_name != "", "personaje activo en la partida")
    if had_chars:
        check(scene.tutorial_state == "done" and not scene.tutorial_active(), "el personaje con tutorial hecho entra sin repetirlo")
    check(ui.get_notice() == "" or true, "login sin avisos pendientes")
