extends SceneTree
# Pruebas del sistema de sonido completo (Fases A-F): buses, opciones, tabla y
# archivos de audio/marcadores, prioridad base y capas (combate, clima, fases de jefe),
# hold de 3 s, fundidos 2/4 s, ducking, archivos ausentes, silencios de exploración,
# ambiente por zona y fuentes 3D, truenos, motivos, stingers y contexto de preview.
# Ejecutar: copiar a game/_test_audio.gd y lanzar:
#   Godot --headless --path game --script res://_test_audio.gd

const ClientOptions = preload("res://client_options.gd")
const GameData = preload("res://game_data.gd")
const SaveGame = preload("res://save_game.gd")

const WAV_CONFIRM := "res://assets/sfx/confirm.wav"
const WAV_CLICK := "res://assets/sfx/click.wav"
const WAV_TEST_MUSIC := "res://assets/sfx/audio_test_music.wav"
const WAV_TEST_AMB := "res://assets/sfx/audio_test_ambience.wav"

class StubPreview extends Node:
    var ctx: Dictionary = {}
    var duck: Dictionary = {"dialogue": false, "window": false}
    func audio_context() -> Dictionary:
        return ctx
    func audio_duck_sources() -> Dictionary:
        return duck


var fails := 0
var checks := 0
var test_dir := ""
var am = null


func check(cond: bool, nm: String) -> void:
    checks += 1
    if cond:
        print("PASS ", nm)
    else:
        fails += 1
        print("FAIL ", nm)


func near(a: float, b: float, eps: float = 0.02) -> bool:
    return absf(a - b) <= eps


func step_until(cond: Callable, max_sec: float, dt: float = 0.05) -> bool:
    var t := 0.0
    while t < max_sec and not bool(cond.call()):
        am.advance(dt)
        t += dt
    return bool(cond.call())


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


func make_test_config(zone_exploration: bool = false, silence_min: float = 1.0, silence_max: float = 2.0) -> Dictionary:
    var in_game := ["explore", "combat", "boss", "tutorial"]
    return {
        "crossfade_sec": 2.0,
        "combat_return_fade_sec": 4.0,
        "layer_fade_sec": 2.0,
        "duck_db": 7.0,
        "duck_fade_sec": 0.25,
        "silence_min_sec": silence_min,
        "silence_max_sec": silence_max,
        "state_hold_sec": 3.0,
        "boss_phase_ratios": [0.66, 0.33],
        "default_bus": "Music",
        "test_cue_db": -4.0,
        "test_cues": {
            "Music": WAV_TEST_MUSIC,
            "Ambience": WAV_TEST_AMB,
            "SFX": WAV_CONFIRM,
        },
        "themes": [
            {"id": "boss", "file": WAV_CONFIRM, "loop": true, "volume_db": 0.0, "bus": "Music", "category": "boss", "priority": 100, "conditions": {"state": "boss"}},
            {"id": "jefe_fase_1", "layer": true, "layer_group": "boss_phase", "allow_base_categories": ["boss"], "category": "boss_phase", "priority": 110, "file": WAV_CONFIRM, "loop": true, "volume_db": -5.0, "bus": "Music", "conditions": {"state": "boss", "boss_phase": "1"}},
            {"id": "jefe_fase_2", "layer": true, "layer_group": "boss_phase", "allow_base_categories": ["boss"], "category": "boss_phase", "priority": 120, "file": WAV_CLICK, "loop": true, "volume_db": -4.0, "bus": "Music", "conditions": {"state": "boss", "boss_phase": "2"}},
            {"id": "jefe_fase_3", "layer": true, "layer_group": "boss_phase", "allow_base_categories": ["boss"], "category": "boss_phase", "priority": 130, "file": WAV_TEST_MUSIC, "loop": true, "volume_db": -3.0, "bus": "Music", "conditions": {"state": "boss", "boss_phase": "3"}},
            {"id": "combate", "layer": true, "layer_group": "combat", "allow_base_categories": ["zone", "bruma"], "category": "combat", "priority": 90, "file": WAV_CLICK, "loop": true, "volume_db": -2.0, "bus": "Music", "conditions": {"state": "combat"}},
            {"id": "clima_tormenta", "layer": true, "layer_group": "weather", "allow_base_categories": ["zone"], "category": "weather", "priority": 74, "file": WAV_TEST_AMB, "loop": true, "volume_db": -4.0, "bus": "Music", "conditions": {"weather": "tormenta"}},
            {"id": "clima_lluvia", "layer": true, "layer_group": "weather", "allow_base_categories": ["zone"], "category": "weather", "priority": 72, "file": WAV_TEST_AMB, "loop": true, "volume_db": -4.0, "bus": "Music", "conditions": {"weather": "lluvia"}},
            {"id": "bruma", "file": WAV_TEST_AMB, "loop": true, "volume_db": -3.0, "bus": "Music", "category": "bruma", "priority": 80, "conditions": {"zone": "bruma"}},
            {"id": "menu", "file": WAV_TEST_MUSIC, "loop": true, "volume_db": -4.0, "bus": "Music", "category": "state", "priority": 60, "conditions": {"state": "menu"}},
            {"id": "explore_day", "file": WAV_CONFIRM, "loop": true, "volume_db": -5.0, "bus": "Music", "category": "zone", "priority": 50, "exploration": zone_exploration, "conditions": {"zone": "valdoria", "time": "day"}},
            {"id": "explore_night", "file": WAV_TEST_MUSIC, "loop": true, "volume_db": -5.0, "bus": "Music", "category": "zone", "priority": 50, "exploration": zone_exploration, "conditions": {"zone": "valdoria", "time": "night"}},
        ],
        "stingers": {
            "victory": {"id": "victory", "file": WAV_TEST_MUSIC, "loop": false, "volume_db": -1.0, "bus": "Music"},
            "defeat": {"id": "defeat", "file": WAV_CONFIRM, "loop": false, "volume_db": -2.0, "bus": "Music"},
        },
        "ambience": {
            "fade_sec": 0.5,
            "thunder": {"id": "trueno", "file": WAV_TEST_AMB, "loop": false, "volume_db": -3.0, "bus": "Ambience", "delay_sec": 0.3},
            "sources": [
                {"id": "fuente", "file": WAV_TEST_AMB, "volume_db": -2.0, "bus": "Ambience", "pos": [0.0, 1.5, 1.0], "max_distance": 24.0, "unit_size": 4.0, "conditions": {"state": in_game}},
                {"id": "molino", "file": WAV_TEST_AMB, "volume_db": -4.0, "bus": "Ambience", "pos": [14.5, 4.0, 42.5], "max_distance": 34.0, "unit_size": 5.0, "conditions": {"state": in_game}},
            ],
            "loops": [
                {"id": "valdoria_voces", "file": WAV_TEST_AMB, "volume_db": -10.0, "bus": "Ambience", "conditions": {"zone": "valdoria", "state": in_game}},
                {"id": "valdoria_campana", "file": WAV_TEST_AMB, "volume_db": -6.0, "bus": "Ambience", "conditions": {"zone": "valdoria", "dawn": "1", "state": in_game}},
                {"id": "campos_viento", "file": WAV_TEST_AMB, "volume_db": -9.0, "bus": "Ambience", "conditions": {"zone": "verdan", "state": in_game}},
                {"id": "campos_aves", "file": WAV_TEST_AMB, "volume_db": -8.0, "bus": "Ambience", "conditions": {"zone": "verdan", "time": "day", "weather": ["soleado", "nublado", "neblina", "nieve"], "state": in_game}},
                {"id": "campos_grillos", "file": WAV_TEST_AMB, "volume_db": -8.0, "bus": "Ambience", "conditions": {"zone": "verdan", "time": "night", "weather": ["soleado", "nublado", "neblina", "nieve"], "state": in_game}},
                {"id": "pinar_hojas", "file": WAV_TEST_AMB, "volume_db": -8.0, "bus": "Ambience", "conditions": {"zone": "pinar", "state": in_game}},
                {"id": "pinar_buhos", "file": WAV_TEST_AMB, "volume_db": -6.0, "bus": "Ambience", "conditions": {"zone": "pinar", "time": "night", "weather": ["soleado", "nublado", "neblina", "nieve"], "state": in_game}},
                {"id": "lluvia_gotas", "file": WAV_TEST_AMB, "volume_db": -4.0, "bus": "Ambience", "conditions": {"zone": ["valdoria", "verdan", "pinar"], "weather": ["lluvia", "tormenta"], "state": in_game}},
                {"id": "bruma_silencio", "file": WAV_TEST_AMB, "volume_db": -5.0, "bus": "Ambience", "conditions": {"zone": "bruma", "state": in_game}},
                {"id": "bruma_susurros", "file": WAV_TEST_AMB, "volume_db": -7.0, "bus": "Ambience", "conditions": {"zone": "bruma", "state": in_game}},
            ],
        },
        "motifs": [
            {"id": "test_luz", "name": "Prueba", "element": "Luz", "note_names": ["A4", "B4", "C#5", "E5"], "notes": [440.0, 493.88, 554.37, 659.25], "note_sec": 0.1, "volume_db": -4.0, "bus": "Music"},
        ],
    }


func _initialize() -> void:
    test_dir = "user://_test_audio/%d" % Time.get_ticks_msec()
    ClientOptions.override_path = test_dir + "/options.json"
    ClientOptions.load_options()
    SaveGame.override_dir = test_dir + "/saves"
    SaveGame.disabled = false
    await process_frame
    am = root.get_node_or_null("AudioManager")
    check(am != null and am.has_method("configure"), "autoload AudioManager presente")
    if am == null:
        print("RESUMEN AUDIO checks=%d fails=%d" % [checks, fails])
        quit(1)
        return
    am.set_process(false)
    await run_buses_and_options()
    await run_tables()
    await run_priority_and_layers()
    await run_silence_and_combat()
    await run_ducking()
    await run_stingers_and_motifs()
    await run_ambience()
    await run_missing_files()
    await run_preview_context()
    am.attach_preview(null)
    am.configure({})
    am.stop_all_immediate()
    await process_frame
    remove_dir_recursive(test_dir)
    print("RESUMEN AUDIO checks=%d fails=%d" % [checks, fails])
    quit(0 if fails == 0 else 1)


func run_buses_and_options() -> void:
    print("== AUDIO: BUSES Y OPCIONES ==")
    ClientOptions.load_options()
    check(int(ClientOptions.get_value("sfx_volume")) == 80 and int(ClientOptions.get_value("music_volume")) == 60, "volumenes por defecto de efectos y musica")
    check(int(ClientOptions.get_value("ambience_volume")) == 70, "volumen por defecto de ambiente (70)")
    ClientOptions.ensure_buses()
    check(AudioServer.get_bus_index("Master") == 0, "bus Master existe")
    var idx_music := AudioServer.get_bus_index("Music")
    var idx_amb := AudioServer.get_bus_index("Ambience")
    var idx_sfx := AudioServer.get_bus_index("SFX")
    var idx_ui := AudioServer.get_bus_index("UI")
    check(idx_music > 0 and idx_amb > 0 and idx_sfx > 0 and idx_ui > 0, "buses Music, Ambience, SFX y UI existen")
    check(AudioServer.get_bus_send(idx_music) == "Master" and AudioServer.get_bus_send(idx_amb) == "Master" and AudioServer.get_bus_send(idx_sfx) == "Master", "Music, Ambience y SFX envian a Master")
    check(AudioServer.get_bus_send(idx_ui) == "SFX", "bus UI es hijo de SFX (suena igual y sigue Efectos)")
    check(ClientOptions.set_value("sfx_volume", 36) and ClientOptions.set_value("music_volume", 24) and ClientOptions.set_value("ambience_volume", 48), "volumenes se guardan en opciones locales")
    ClientOptions.apply_audio()
    check(near(AudioServer.get_bus_volume_db(idx_sfx), linear_to_db(0.36), 0.01), "volumen de efectos aplicado al bus SFX")
    check(near(AudioServer.get_bus_volume_db(idx_music), linear_to_db(0.24), 0.01), "volumen de musica aplicado al bus Music")
    check(near(AudioServer.get_bus_volume_db(idx_amb), linear_to_db(0.48), 0.01), "volumen de ambiente aplicado al bus Ambience")
    check(not AudioServer.is_bus_mute(idx_amb) and near(AudioServer.get_bus_volume_db(idx_ui), 0.0, 0.001), "UI conserva su volumen y no se toca directamente")
    ClientOptions.set_value("sfx_volume", 0)
    ClientOptions.apply_audio()
    check(AudioServer.is_bus_mute(idx_sfx), "efectos a 0 silencia el bus SFX")
    var txt := FileAccess.get_file_as_string(ClientOptions.override_path)
    check(txt.find("ambience_volume") >= 0 and txt.find("password") < 0, "archivo local guarda ambience_volume sin contraseñas")
    ClientOptions.set_value("sfx_volume", 80)
    ClientOptions.set_value("music_volume", 60)
    ClientOptions.set_value("ambience_volume", 70)
    ClientOptions.apply_audio()
    check(not AudioServer.is_bus_mute(idx_sfx) and near(AudioServer.get_bus_volume_db(idx_amb), linear_to_db(0.70), 0.01), "volumenes restaurados")
    check(am.audition_bus("Music") and am.last_audition == "Music", "sonido de prueba del bus Music")
    check(am.audition_bus("Ambience") and am.last_audition == "Ambience", "sonido de prueba del bus Ambience")
    check(am.audition_bus("SFX") and am.last_audition == "SFX", "sonido de prueba del bus SFX")
    check(not am.audition_bus("Inexistente"), "bus inexistente rechazado sin fallar")


func run_tables() -> void:
    print("== AUDIO: TABLA data.json Y ARCHIVOS ==")
    GameData.reload()
    var cfg = GameData.all().get("audio", {})
    check(cfg is Dictionary and not cfg.is_empty(), "data.json contiene la tabla audio")
    check(near(float(cfg.get("crossfade_sec", 0.0)), 2.0, 0.001), "fundido cruzado configurado a 2 s")
    check(near(float(cfg.get("combat_return_fade_sec", 0.0)), 4.0, 0.001), "retorno tras capa de combate configurado a 4 s")
    check(near(float(cfg.get("layer_fade_sec", 0.0)), 2.0, 0.001), "fundido de capas configurado a 2 s")
    var duck := float(cfg.get("duck_db", 0.0))
    check(duck >= 6.0 and duck <= 9.0, "ducking configurado entre 6 y 9 dB (%.1f)" % duck)
    check(near(float(cfg.get("silence_min_sec", 0.0)), 30.0, 0.001) and near(float(cfg.get("silence_max_sec", 0.0)), 90.0, 0.001), "silencios de 30 a 90 s configurados")
    check(near(float(cfg.get("state_hold_sec", 0.0)), 3.0, 0.001), "espera de estado configurada a 3 s")
    var ratios = cfg.get("boss_phase_ratios", [])
    check(ratios is Array and ratios.size() == 2 and near(float(ratios[0]), 0.66, 0.001) and near(float(ratios[1]), 0.33, 0.001), "umbrales de fase de jefe 66% y 33%")
    var cues = cfg.get("test_cues", {})
    check(cues is Dictionary and ResourceLoader.exists(str(cues.get("Music", ""))) and ResourceLoader.exists(str(cues.get("Ambience", ""))) and ResourceLoader.exists(str(cues.get("SFX", ""))), "sonidos de prueba de los tres buses existen")
    var themes: Array = cfg.get("themes", [])
    check(themes.size() >= 18, "tabla con temas base y capas para todas las situaciones (%d)" % themes.size())
    var bad: Array = []
    var ids := {}
    var prios := {}
    var base_count := 0
    var layer_count := 0
    for t in themes:
        if not (t is Dictionary):
            bad.append("no_dict")
            continue
        for req in ["id", "file", "marker", "loop", "volume_db", "bus", "conditions", "priority"]:
            if not t.has(req):
                bad.append("%s:%s" % [str(t.get("id", "?")), req])
        var id := str(t.get("id", ""))
        if id == "" or ids.has(id):
            bad.append("id:" + id)
        ids[id] = true
        prios[id] = float(t.get("priority", 0))
        if str(t.get("file", "")).substr(0, 18) != "res://audio/music/":
            bad.append("ruta:" + id)
        if str(t.get("marker", "")).substr(0, 18) != "res://audio/music/":
            bad.append("marcador_ruta:" + id)
        if str(t.get("bus", "")) != "Music":
            bad.append("bus:" + id)
        var cond = t.get("conditions", {})
        if not (cond is Dictionary) or cond.is_empty():
            bad.append("cond:" + id)
        else:
            for ck in cond.keys():
                if not ["zone", "time", "weather", "state", "dawn", "boss_phase"].has(str(ck)):
                    bad.append("clave_cond:" + id + ":" + str(ck))
        if typeof(t.get("loop", null)) != TYPE_BOOL:
            bad.append("loop:" + id)
        if bool(t.get("layer", false)):
            layer_count += 1
            if str(t.get("layer_group", "")) == "" or not (t.get("allow_base_categories", null) is Array):
                bad.append("capa:" + id)
        else:
            base_count += 1
    check(bad.is_empty(), "temas con id, archivo, marcador, bucle, volumen, bus, condiciones y prioridad (%s)" % str(bad))
    check(base_count >= 12 and layer_count >= 6, "hay temas base (%d) y capas (%d) separadas" % [base_count, layer_count])
    check(not str(cfg.get("themes", [])).contains("\"state\": \"explore\""), "los temas base de zona no dependen del estado explore (la capa de combate se superpone)")
    # Prioridades base: jefe > Bruma > intro > menu > zona.
    check(prios.get("jefe_korrath", 0.0) > prios.get("bruma_nihkar", 0.0) and prios.get("bruma_nihkar", 0.0) > prios.get("intro_historia", 0.0) and prios.get("intro_historia", 0.0) > prios.get("menu_principal", 0.0) and prios.get("menu_principal", 0.0) > prios.get("valdoria_dia", 0.0), "prioridad base jefe > Bruma > intro > menu > zona")
    check(prios.get("jefe_fase_3", 0.0) > prios.get("jefe_fase_2", 0.0) and prios.get("jefe_fase_2", 0.0) > prios.get("jefe_fase_1", 0.0) and prios.get("jefe_fase_1", 0.0) > prios.get("jefe_korrath", 0.0), "prioridad de capas de fase de jefe creciente y sobre la base de jefe")
    check(prios.get("combate", 0.0) > prios.get("clima_tormenta", 0.0) and prios.get("clima_tormenta", 0.0) > prios.get("clima_lluvia", 0.0) and prios.get("clima_lluvia", 0.0) > 0.0, "prioridad combate > tormenta > lluvia")
    var by_id := {}
    for t in themes:
        if t is Dictionary:
            by_id[str(t.get("id", ""))] = t
    check(bool(by_id.get("combate", {}).get("layer", false)) and str(by_id.get("combate", {}).get("layer_group", "")) == "combat", "combate es capa del grupo combat (no corta la melodia)")
    var combat_allow = by_id.get("combate", {}).get("allow_base_categories", [])
    check(combat_allow is Array and combat_allow.has("zone") and combat_allow.has("bruma") and not combat_allow.has("boss"), "capa de combate permitida sobre zona y Bruma, no sobre jefe")
    for lid in ["clima_lluvia", "clima_tormenta"]:
        var la = by_id.get(lid, {}).get("allow_base_categories", [])
        check(bool(by_id.get(lid, {}).get("layer", false)) and str(by_id.get(lid, {}).get("layer_group", "")) == "weather" and la is Array and la == ["zone"], "%s es capa de clima solo sobre zona" % lid)
    var bruma_cond = by_id.get("bruma_nihkar", {}).get("conditions", {})
    check(not bool(by_id.get("bruma_nihkar", {}).get("layer", false)) and str(bruma_cond.get("zone", "")) == "bruma", "Bruma de Nihkar es tema base de su zona (sustituye zona y suprime clima)")
    check(bool(by_id.get("valdoria_dia", {}).get("exploration", false)) and bool(by_id.get("verdan_noche", {}).get("exploration", false)) and bool(by_id.get("pinar_dia", {}).get("exploration", false)), "temas de zona marcados como exploracion")
    check(not bool(by_id.get("bruma_nihkar", {}).get("exploration", false)), "Bruma no es tema de exploracion con silencios")
    # Marcadores reales de musica: 20-30 s y existen.
    var marker_bad: Array = []
    var marker_short := 999.0
    var marker_long := 0.0
    for t in themes:
        var id := str(t.get("id", ""))
        var mp := str(t.get("marker", ""))
        if mp == "" or not ResourceLoader.exists(mp):
            marker_bad.append("falta:" + id)
            continue
        var st = load(mp)
        if not (st is AudioStream):
            marker_bad.append("carga:" + id)
            continue
        var ln: float = float(st.get_length())
        marker_short = minf(marker_short, ln)
        marker_long = maxf(marker_long, ln)
        if ln < 20.0 or ln > 30.0:
            marker_bad.append("dur:%s:%.2f" % [id, ln])
    check(marker_bad.is_empty(), "marcadores de musica existen y duran 20-30 s (min %.2f, max %.2f) (%s)" % [marker_short, marker_long, str(marker_bad)])
    # Stingers.
    var stingers: Dictionary = cfg.get("stingers", {})
    var victoria: Dictionary = stingers.get("victory", {})
    var derrota: Dictionary = stingers.get("defeat", {})
    var vm := str(victoria.get("marker", ""))
    var dm := str(derrota.get("marker", ""))
    check(ResourceLoader.exists(vm) and near(float((load(vm) as AudioStream).get_length()), 5.0, 0.05), "marcador de victoria existe y dura 5 s")
    check(ResourceLoader.exists(dm) and near(float((load(dm) as AudioStream).get_length()), 3.0, 0.05), "marcador de derrota existe y dura 3 s")
    check(str(victoria.get("bus", "")) == "Music" and str(derrota.get("bus", "")) == "Music" and not bool(victoria.get("loop", true)) and not bool(derrota.get("loop", true)), "stingers sin bucle en el bus Music")
    # Ambiente.
    var amb: Dictionary = cfg.get("ambience", {})
    check(near(float(amb.get("fade_sec", 0.0)), 1.5, 0.001), "ambiente con fundido de 1,5 s")
    var sources: Array = amb.get("sources", [])
    var loops: Array = amb.get("loops", [])
    check(sources.size() == 3, "tres fuentes fijas 3D (fuente, herreria, molino)")
    var src_ids: Array = []
    for s in sources:
        if s is Dictionary:
            src_ids.append(str(s.get("id", "")))
            var mp := str(s.get("marker", ""))
            if not ResourceLoader.exists(mp):
                marker_bad.append("fuente:" + str(s.get("id", "")))
            else:
                var ln := float((load(mp) as AudioStream).get_length())
                if ln < 8.0 or ln > 10.0:
                    marker_bad.append("dur_fuente:%s:%.2f" % [str(s.get("id", "")), ln])
            var pos = s.get("pos", [])
            if not (pos is Array) or pos.size() != 3:
                marker_bad.append("pos:" + str(s.get("id", "")))
    check(src_ids.has("fuente") and src_ids.has("herreria") and src_ids.has("molino"), "fuentes de fuente, herreria y molino definidas")
    check(loops.size() >= 12, "loops de ambiente para Valdoria, Campos, Pinar, Lluvia y Bruma (%d)" % loops.size())
    var loop_ids: Array = []
    for l in loops:
        if l is Dictionary:
            loop_ids.append(str(l.get("id", "")))
            var mp := str(l.get("marker", ""))
            if not ResourceLoader.exists(mp):
                marker_bad.append("loop:" + str(l.get("id", "")))
            else:
                var ln := float((load(mp) as AudioStream).get_length())
                if ln < 8.0 or ln > 10.0:
                    marker_bad.append("dur_loop:%s:%.2f" % [str(l.get("id", "")), ln])
    check(marker_bad.is_empty(), "marcadores de fuentes y loops de ambiente existen y duran 8-10 s (%s)" % str(marker_bad))
    for lid in ["valdoria_voces", "valdoria_campana", "campos_viento", "campos_aves", "campos_grillos", "pinar_hojas", "pinar_crujidos", "pinar_buhos", "lluvia_gotas", "lluvia_charcos", "bruma_silencio", "bruma_susurros"]:
        if not loop_ids.has(lid):
            marker_bad.append("falta_loop:" + lid)
    check(marker_bad.is_empty(), "todos los ambientes pedidos estan definidos (%s)" % str(marker_bad))
    var camp_cond = {}
    for l in loops:
        if l is Dictionary and str(l.get("id", "")) == "valdoria_campana":
            camp_cond = l.get("conditions", {})
    check(str(camp_cond.get("zone", "")) == "valdoria" and str(camp_cond.get("dawn", "")) == "1", "campana de Valdoria condicionada al amanecer")
    var thunder: Dictionary = amb.get("thunder", {})
    var tm := str(thunder.get("marker", ""))
    check(str(thunder.get("id", "")) == "trueno" and ResourceLoader.exists(tm) and float((load(tm) as AudioStream).get_length()) >= 4.0 and float((load(tm) as AudioStream).get_length()) <= 5.0, "trueno de ambiente existe (4-5 s)")
    check(str(thunder.get("bus", "")) == "Ambience" and float(thunder.get("delay_sec", -1.0)) >= 0.0, "trueno en bus Ambience con retardo")
    # Motivos.
    var motifs: Array = cfg.get("motifs", [])
    check(motifs.size() == 7, "data.json define los 7 motivos de Primordiales (%d)" % motifs.size())
    var motif_bad: Array = []
    var motif_ids_seen: Array = []
    for m in motifs:
        if not (m is Dictionary):
            motif_bad.append("no_dict")
            continue
        var mid := str(m.get("id", ""))
        motif_ids_seen.append(mid)
        var notes = m.get("notes", [])
        var names = m.get("note_names", [])
        if not (notes is Array) or notes.size() != 4 or not (names is Array) or names.size() != 4:
            motif_bad.append("notas:" + mid)
        if not ResourceLoader.exists("res://audio/motifs/%s.wav" % mid):
            motif_bad.append("wav:" + mid)
        if str(m.get("bus", "")) != "Music":
            motif_bad.append("bus:" + mid)
    check(motif_bad.is_empty(), "motivos con 4 notas, nombres, WAV de referencia y bus Music (%s)" % str(motif_bad))
    for mid in ["solkar", "sylvara", "ignath", "thalassa", "chronar", "aeralis", "umbros"]:
        if not motif_ids_seen.has(mid):
            motif_bad.append("falta:" + mid)
    check(motif_bad.is_empty(), "ids de motivos Solkar, Sylvara, Ignath, Thalassa, Chronar, Aeralis y Umbros (%s)" % str(motif_bad))
    # Archivos de documentación de audio.
    check(FileAccess.file_exists("res://audio/LEEME.md"), "audio/LEEME.md existe")
    var leeme := FileAccess.get_file_as_string("res://audio/LEEME.md")
    check(leeme.find("44,1 kHz") >= 0 and leeme.find("2 a 4 minutos") >= 0 and leeme.find("OGG") >= 0, "LEEME documenta formato final OGG 44,1 kHz y 2-4 min")
    check(FileAccess.file_exists("res://audio/fichas_compositor.md"), "fichas de compositor existen")
    var fichas := FileAccess.get_file_as_string("res://audio/fichas_compositor.md")
    check(fichas.find("Tema principal") >= 0 and fichas.find("Valdoria de día") >= 0 and fichas.find("Valdoria de noche") >= 0 and fichas.find("Combate") >= 0 and fichas.find("Bruma de Nihkar") >= 0, "fichas de las 5 piezas pedidas")
    # Datos reales: seleccion segura (marcadores disponibles).
    am.configure(cfg)
    check(str(am.select_theme({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "explore"}).get("id", "")) == "valdoria_dia", "datos reales eligen valdoria_dia")
    check(str(am.select_theme({"zone": "vacio", "state": "menu"}).get("id", "")) == "menu_principal", "datos reales eligen menu_principal")
    check(str(am.select_theme({"zone": "bruma", "time": "day", "weather": "tormenta", "state": "explore"}).get("id", "")) == "bruma_nihkar", "datos reales eligen bruma_nihkar sobre clima y zona")
    check(GameData.audio_boss_phase(1.0) == 1 and GameData.audio_boss_phase(0.7) == 1 and GameData.audio_boss_phase(0.66) == 2 and GameData.audio_boss_phase(0.4) == 2 and GameData.audio_boss_phase(0.33) == 3 and GameData.audio_boss_phase(0.05) == 3, "GameData.audio_boss_phase calcula fases 1/2/3")
    check(GameData.audio_boss_phase(0.6, [0.5, 0.25]) == 1 and GameData.audio_boss_phase(0.5, [0.5, 0.25]) == 2 and GameData.audio_boss_phase(0.2, [0.5, 0.25]) == 3, "GameData.audio_boss_phase acepta umbrales personalizados")


func _resolve_for(ctx: Dictionary) -> Dictionary:
    am.set_context(ctx)
    am._augment_context()
    var base: Dictionary = am.select_theme(am.context)
    var layers: Array = am.resolve_layers(am.context, base)
    var lids: Array = []
    for l in layers:
        lids.append(str(l.get("id", "")))
    lids.sort()
    return {"base": str(base.get("id", "")), "layers": lids}


func run_priority_and_layers() -> void:
    print("== AUDIO: PRIORIDAD BASE, CAPAS Y FUNDIDOS ==")
    am.configure(make_test_config(false))
    check(am.themes.size() == 11, "configuracion de prueba cargada")
    check(str(am.select_theme({"state": "menu"}).get("id", "")) == "menu", "estado menu elige tema de menu")
    check(str(am.select_theme({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "explore"}).get("id", "")) == "explore_day", "zona y hora de dia")
    check(str(am.select_theme({"zone": "valdoria", "time": "night", "weather": "soleado", "state": "explore"}).get("id", "")) == "explore_night", "zona y hora de noche")
    check(str(am.select_theme({"zone": "bruma", "time": "day", "weather": "tormenta", "state": "explore"}).get("id", "")) == "bruma", "Bruma gana a zona y clima")
    check(str(am.select_theme({"zone": "bruma", "time": "day", "weather": "soleado", "state": "combat"}).get("id", "")) == "bruma", "combate no cambia la base (Bruma sigue de fondo)")
    check(str(am.select_theme({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "boss"}).get("id", "")) == "boss", "jefe gana a todo como base")
    check(str(am.select_theme({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "combat"}).get("id", "")) == "explore_day", "combate no corta la melodia base de zona")
    check(am.select_theme({"state": "desconocido"}).is_empty(), "estado sin tema devuelve vacio")
    # Resolucion de capas.
    var r := _resolve_for({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "explore"})
    check(r["base"] == "explore_day" and (r["layers"] as Array).is_empty(), "exploracion soleada: solo tema base")
    r = _resolve_for({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "combat"})
    check(r["base"] == "explore_day" and r["layers"] == ["combate"], "combate: base de zona + capa de percusion")
    r = _resolve_for({"zone": "valdoria", "time": "day", "weather": "lluvia", "state": "explore"})
    check(r["base"] == "explore_day" and r["layers"] == ["clima_lluvia"], "lluvia: base de zona + capa de clima")
    r = _resolve_for({"zone": "valdoria", "time": "day", "weather": "tormenta", "state": "explore"})
    check(r["base"] == "explore_day" and r["layers"] == ["clima_tormenta"], "tormenta: base de zona + capa de clima")
    r = _resolve_for({"zone": "valdoria", "time": "day", "weather": "lluvia", "state": "combat"})
    check(r["base"] == "explore_day" and r["layers"] == ["clima_lluvia", "combate"], "combate y lluvia: dos capas independientes sobre la base")
    r = _resolve_for({"zone": "bruma", "time": "night", "weather": "tormenta", "state": "combat"})
    check(r["base"] == "bruma" and r["layers"] == ["combate"], "Bruma suprime clima pero permite capa de combate")
    r = _resolve_for({"zone": "valdoria", "time": "day", "weather": "tormenta", "state": "boss", "boss_hp_ratio": "0.8"})
    check(r["base"] == "boss" and r["layers"] == ["jefe_fase_1"], "jefe con vida 80%: base de jefe + fase 1")
    r = _resolve_for({"zone": "valdoria", "time": "day", "weather": "tormenta", "state": "boss", "boss_hp_ratio": "0.5"})
    check(r["base"] == "boss" and r["layers"] == ["jefe_fase_2"], "jefe con vida 50%: capa fase 2")
    r = _resolve_for({"zone": "valdoria", "time": "day", "weather": "tormenta", "state": "boss", "boss_hp_ratio": "0.2"})
    check(r["base"] == "boss" and r["layers"] == ["jefe_fase_3"], "jefe con vida 20%: capa fase 3")
    # Primer tema inmediato y fundido de entrada de 2 s.
    am.configure(make_test_config(false))
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "explore"})
    am.advance(0.0)
    check(am.current_id() == "explore_day", "primer tema entra al instante")
    check(near(am.last_fade_sec, 2.0, 0.001), "primer fundido usa crossfade_sec (2 s)")
    check(near(am.current_db(), -60.0, 0.01), "el tema nuevo empieza en silencio para fundir")
    am.advance(1.0)
    check(near(am.current_db(), -32.5, 0.05), "fundido a mitad: volumen intermedio sin salto")
    am.advance(1.0)
    check(near(am.current_db(), -5.0, 0.01), "fundido completa el volumen del tema (-5 dB)")
    # Capa de combate encima sin cortar la melodia base: hold 3 s y fundido 2 s.
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "combat"})
    am.advance(0.05)
    am.advance(2.9)
    check(am.current_id() == "explore_day" and am.active_layer_ids().is_empty(), "capa de combate no entra antes de 3 s")
    am.advance(0.10)
    check(am.current_id() == "explore_day", "la melodia base no se corta al entrar el combate")
    check(am.active_layer_ids() == ["combate"], "capa de combate activa tras el hold")
    check(near(am.last_layer_fade_sec, 2.0, 0.001), "capa de combate usa fundido de 2 s")
    check(near(am.layer_db("combate"), -60.0, 0.02), "la capa empieza en silencio para fundir")
    am.advance(1.0)
    check(near(am.layer_db("combate"), -31.0, 0.05), "capa de combate a mitad de fundido (-31 dB)")
    check(near(am.current_db(), -5.0, 0.02), "la melodia base sigue a su volumen durante el fundido de la capa")
    am.advance(1.0)
    check(near(am.layer_db("combate"), -2.0, 0.02), "capa de combate a su volumen final (-2 dB)")
    # Oscilacion de estado: hold 3 s en la capa y retorno con fundido de 4 s.
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "explore"})
    am.advance(2.5)
    check(am.active_layer_ids() == ["combate"], "oscilacion: capa de combate sigue durante 2,5 s de exploracion")
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "combat"})
    am.advance(0.1)
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "explore"})
    am.advance(2.9)
    check(am.active_layer_ids() == ["combate"], "oscilacion: el contador de la capa se reinicia al volver a combate")
    am.advance(0.2)
    check(am.active_layer_ids().is_empty(), "oscilacion: a los 3 s seguidos la capa de combate inicia su salida")
    check(near(am.last_layer_fade_sec, 4.0, 0.001), "salida de la capa de combate con fundido de 4 s")
    var stop_slot: Dictionary = {}
    for s in am._layer_slots:
        if str(s["id"]) == "combate" and bool(s["active"]):
            stop_slot = s
    check(not stop_slot.is_empty() and bool(stop_slot["stopping"]), "la capa de combate se desvanece en vez de cortarse")
    am.advance(2.0)
    if not stop_slot.is_empty():
        check(near(float(stop_slot["player"].volume_db), -31.0, 0.1), "capa de combate a mitad de salida (-31 dB)")
    am.advance(2.1)
    if not stop_slot.is_empty():
        check(not bool(stop_slot["active"]), "capa de combate se detiene al terminar el fundido de 4 s")
    check(am.current_id() == "explore_day", "la melodia base sigue sonando tras retirarse el combate")
    # Clima: sustitucion en el mismo grupo sin tocar la base.
    am.set_context({"zone": "valdoria", "time": "day", "weather": "lluvia", "state": "explore"})
    am.advance(3.1)
    check(am.active_layer_ids() == ["clima_lluvia"], "capa de lluvia activa tras el hold")
    am.advance(2.1)
    am.set_context({"zone": "valdoria", "time": "day", "weather": "tormenta", "state": "explore"})
    am.advance(2.9)
    check(am.active_layer_ids() == ["clima_lluvia"], "tormenta respeta el hold de 3 s antes de sustituir a lluvia")
    am.advance(0.3)
    check(am.active_layer_ids() == ["clima_tormenta"], "tormenta sustituye a lluvia en el grupo weather")
    check(am.current_id() == "explore_day", "el cambio de clima no corta la base")
    # Fases de jefe: base jefe + capa por fase; cambio de base jefe->zona con 4 s.
    am.configure(make_test_config(false))
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "boss", "boss_hp_ratio": "0.8"})
    am.advance(0.0)
    check(am.current_id() == "boss" and str(am.context.get("boss_phase", "")) == "1", "jefe: base boss y fase 1 con vida 80%")
    am.advance(3.1)
    check(am.active_layer_ids() == ["jefe_fase_1"], "jefe: capa de fase 1 activa tras el hold")
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "boss", "boss_hp_ratio": "0.5"})
    am.advance(2.9)
    check(am.active_layer_ids() == ["jefe_fase_1"], "jefe: cambio de fase respeta el hold")
    am.advance(0.3)
    check(am.active_layer_ids() == ["jefe_fase_2"], "jefe: vida 50% cambia a capa de fase 2 sin cortar la base")
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "boss", "boss_hp_ratio": "0.2"})
    am.advance(3.1)
    check(am.active_layer_ids() == ["jefe_fase_3"], "jefe: vida 20% cambia a capa de fase 3")
    check(am.current_id() == "boss", "jefe: la base sigue siendo el tema de jefe en todas las fases")
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "explore"})
    am.advance(2.9)
    check(am.current_id() == "boss", "jefe: al cesar el estado se respeta el hold")
    am.advance(0.3)
    check(am.current_id() == "explore_day", "jefe: al volver a exploracion entra el tema de zona")
    check(near(am.last_fade_sec, 4.0, 0.001), "jefe->zona usa fundido largo de 4 s")
    # Transicion normal de base: jefe a otro base no combate no aplica el fundido de 4 s.
    am.configure(make_test_config(false))
    am.set_context({"state": "menu"})
    am.advance(0.0)
    check(am.current_id() == "menu" and near(am.last_fade_sec, 2.0, 0.001), "menu usa fundido normal de 2 s")


func run_silence_and_combat() -> void:
    print("== AUDIO: SILENCIOS DE EXPLORACION ==")
    var cfg := make_test_config(true, 1.0, 2.0)
    am.configure(cfg)
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "explore"})
    am.advance(0.0)
    check(am.current_id() == "explore_day", "tema de exploracion empieza")
    var length: float = am.current_length()
    check(length > 0.05, "el gestor conoce la duracion del tema (%.2f s)" % length)
    var ended := step_until(func(): return am.current_id() == "", length + 0.5, 0.02)
    check(ended, "al terminar una pasada del tema de exploracion se detiene")
    var sl: float = am.silence_left()
    check(sl >= 1.0 - 0.01 and sl <= 2.0 + 0.01, "silencio aleatorio dentro del rango configurado (%.2f s)" % sl)
    check(am.current_db() <= -59.0, "durante el silencio no hay musica sonando")
    var guard := 0.0
    var interrupted := false
    while am.silence_left() > 0.02 and guard < 5.0:
        am.advance(0.02)
        guard += 0.02
        if am.current_id() != "":
            interrupted = true
            break
    check(not interrupted and am.current_id() == "", "no suena nada durante todo el silencio")
    var restarted := step_until(func(): return am.current_id() == "explore_day", 4.0, 0.02)
    check(restarted, "al acabar el silencio vuelve a sonar el tema de exploracion")
    check(near(am.last_fade_sec, 2.0, 0.001), "la reanudacion usa fundido de 2 s")
    check(am.silence_left() <= 0.0, "el contador de silencio queda a cero")
    # Combate durante silencio: la capa de percusion suena tras el hold sin melody base.
    am.configure(make_test_config(true, 8.0, 8.0))
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "explore"})
    am.advance(0.0)
    step_until(func(): return am.current_id() == "", am.current_length() + 0.5, 0.02)
    check(am.silence_left() > 0.0, "silencio activo antes del combate")
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "combat"})
    am.advance(0.5)
    check(am.current_id() == "" and am.active_layer_ids().is_empty() and am.silence_left() > 0.0, "el silencio sigue y el combate espera el hold")
    check(step_until(func(): return am.active_layer_ids().has("combate"), 3.5, 0.05), "el combate entra como capa tras el hold aunque la base este en silencio")
    check(am.current_id() == "" and am.silence_left() > 0.0, "la melodia base sigue en silencio mientras suena la capa de combate")
    check(step_until(func(): return am.current_id() == "explore_day", 9.5, 0.1), "al acabar el silencio vuelve la melodia base")
    check(am.active_layer_ids().has("combate"), "la capa de combate sigue activa cuando vuelve la base")
    check(near(am.last_fade_sec, 2.0, 0.001), "la reanudacion tras silencio usa 2 s")


func run_ducking() -> void:
    print("== AUDIO: DUCKING ==")
    am.configure(make_test_config(false))
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "explore"})
    am.advance(0.0)
    am.advance(2.2)
    check(am.current_id() == "explore_day" and near(am.current_db(), -5.0, 0.05), "tema de zona estable antes del ducking")
    check(near(float(am.config.get("duck_db", 0.0)), 7.0, 0.001), "ducking de 7 dB configurado")
    am.duck("dialogue", true)
    check(am.is_ducked(), "fuente de dialogo activa ducking")
    am.advance(0.1)
    check(am.current_db() < -5.0 and am.current_db() > -12.0, "ducking baja la musica de forma gradual")
    am.advance(0.25)
    check(near(am.current_db(), -12.0, 0.02), "ducking reduce la musica 7 dB (de -5 a -12)")
    am.duck("dialogue", false)
    check(not am.is_ducked(), "al cerrar el dialogo se quita el ducking")
    am.advance(0.3)
    check(near(am.current_db(), -5.0, 0.02), "al cerrar el dialogo la musica vuelve a su volumen")
    # Capas: el ducking tambien las reduce.
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "combat"})
    am.advance(3.1)
    am.advance(2.1)
    check(am.active_layer_ids() == ["combate"] and near(am.layer_db("combate"), -2.0, 0.02), "capa de combate estable antes del ducking")
    am.duck("dialogue", true)
    am.advance(0.3)
    check(near(am.layer_db("combate"), -9.0, 0.03), "ducking tambien baja la capa de combate 7 dB")
    check(near(am.current_db(), -12.0, 0.03), "ducking baja base y capa a la vez")
    am.duck("dialogue", false)
    am.advance(0.3)
    check(near(am.layer_db("combate"), -2.0, 0.03) and near(am.current_db(), -5.0, 0.03), "base y capa recuperan su volumen al quitar ducking")
    # Fuentes automaticas desde preview (dialogo/ventana).
    am.configure(make_test_config(false))
    var stub := StubPreview.new()
    root.add_child(stub)
    stub.ctx = {"zone": "valdoria", "time": "day", "weather": "soleado", "state": "explore"}
    stub.duck = {"dialogue": true, "window": false}
    am.attach_preview(stub)
    am._process(0.0)
    am._process(3.0)
    check(am.is_ducked() and near(am.current_db(), -12.0, 0.05), "dialogo abierto en preview activa ducking automatico")
    stub.duck = {"dialogue": false, "window": true}
    am._process(3.0)
    check(am.is_ducked() and near(am.current_db(), -12.0, 0.05), "ventana importante abierta mantiene ducking automatico")
    stub.duck = {"dialogue": false, "window": false}
    am._process(0.3)
    check(not am.is_ducked() and near(am.current_db(), -5.0, 0.05), "al cerrar ventanas sube de nuevo la musica")
    am.attach_preview(null)
    stub.queue_free()
    await process_frame


func run_stingers_and_motifs() -> void:
    print("== AUDIO: STINGERS Y MOTIVOS ==")
    am.configure(make_test_config(false))
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "explore"})
    am.advance(0.0)
    am.advance(2.1)
    check(am.current_id() == "explore_day" and near(am.current_db(), -5.0, 0.02), "tema de zona sonando antes de stinger y motivo")
    check(am.play_stinger("victory") and am.last_stinger == "victory" and am.stinger_count == 1, "stinger de victoria se reproduce")
    check(am.current_id() == "explore_day" and near(am.current_db(), -5.0, 0.02), "el stinger no corta el tema actual")
    check(am.play_stinger("defeat") and am.last_stinger == "defeat" and am.stinger_count == 2, "stinger de derrota se reproduce")
    check(not am.play_stinger("no_existe") and am.stinger_count == 2, "stinger inexistente se rechaza sin fallar")
    check(am.current_id() == "explore_day", "el tema sigue tras los stingers")
    var ids: Array = am.motif_ids()
    check(ids == ["test_luz"], "lista de motivos de prueba")
    var st = am.motif_stream("test_luz")
    check(st != null and st is AudioStreamWAV, "motivo sintetizado en runtime como AudioStreamWAV")
    if st != null:
        check(near(float(st.get_length()), 0.4, 0.02), "motivo de 4 notas de 0,1 s dura 0,4 s (%.3f s)" % float(st.get_length()))
        check(st.loop_mode == AudioStreamWAV.LOOP_DISABLED and st.stereo == false, "motivo sin bucle y mono")
    check(am.motif_stream("no_existe") == null, "motivo inexistente devuelve null")
    check(am.play_motif("test_luz") and am.last_motif == "test_luz" and am.motif_count == 1, "motivo se reproduce en el bus Music")
    check(am.current_id() == "explore_day", "el motivo no corta el tema actual")
    check(not am.play_motif("no_existe") and am.motif_count == 1, "motivo inexistente se rechaza sin fallar")
    # Datos reales: 7 motivos y stingers reales.
    var cfg: Dictionary = GameData.all().get("audio", {})
    am.configure(cfg)
    var rids: Array = am.motif_ids()
    check(rids.size() == 7, "AudioManager carga los 7 motivos reales")
    var motif_bad: Array = []
    for mid in ["solkar", "sylvara", "ignath", "thalassa", "chronar", "aeralis", "umbros"]:
        var m: Dictionary = am.motif_def(mid)
        var notes = m.get("notes", [])
        if m.is_empty() or not (notes is Array) or notes.size() != 4:
            motif_bad.append("def:" + mid)
            continue
        var ms = am.motif_stream(mid)
        if ms == null:
            motif_bad.append("stream:" + mid)
            continue
        var ln: float = float(ms.get_length())
        if ln < 1.5 or ln > 1.9:
            motif_bad.append("dur:%s:%.2f" % [mid, ln])
    check(motif_bad.is_empty(), "los 7 motivos reales se sintetizan con 4 notas y ~1,68 s (%s)" % str(motif_bad))
    check(am.play_motif("solkar") and am.last_motif == "solkar" and am.motif_count == 1, "motivo real Solkar se reproduce")
    am.set_context({"state": "menu"})
    am.advance(0.0)
    check(am.current_id() == "menu_principal", "tema real de menu empieza")
    check(am.play_stinger("victory") and am.last_stinger == "victory", "stinger real de victoria se reproduce")
    check(am.current_id() == "menu_principal", "stinger real no corta el tema de menu")
    check(am.play_stinger("defeat") and am.last_stinger == "defeat", "stinger real de derrota se reproduce")


func run_ambience() -> void:
    print("== AUDIO: AMBIENTE, FUENTES 3D, TRUENOS Y CAMPANA ==")
    am.configure(make_test_config(false))
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "explore", "dawn": "0"})
    am.advance(0.0)
    check(am.active_ambience_ids() == ["valdoria_voces"], "Valdoria de dia: voces lejanas activas")
    check(am.active_source_ids() == ["fuente", "molino"], "Valdoria: fuentes 3D activas en partida")
    check(near(am.ambience_db("valdoria_voces"), -60.0, 0.02), "loop de ambiente empieza en silencio para fundir")
    am.advance(0.25)
    check(near(am.ambience_db("valdoria_voces"), -35.0, 0.05), "fundo de ambiente a mitad (-35 dB)")
    am.advance(0.3)
    check(near(am.ambience_db("valdoria_voces"), -10.0, 0.02), "loop de ambiente a su volumen final (-10 dB)")
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "explore", "dawn": "1"})
    am.advance(0.0)
    var ids: Array = am.active_ambience_ids()
    check(ids.has("valdoria_voces") and ids.has("valdoria_campana"), "amanecer en Valdoria: campana junto a voces")
    am.advance(0.55)
    check(near(am.ambience_db("valdoria_campana"), -6.0, 0.02), "campana de Valdoria a su volumen (-6 dB)")
    # Campos de Verdan.
    am.set_context({"zone": "verdan", "time": "day", "weather": "soleado", "state": "explore", "dawn": "0"})
    am.advance(0.0)
    am.advance(0.55)
    ids = am.active_ambience_ids()
    check(ids.size() == 2 and ids.has("campos_viento") and ids.has("campos_aves"), "Campos de dia: viento y aves")
    check(near(am.ambience_db("valdoria_voces"), -60.0, 0.02), "el loop de Valdoria se funde y se detiene al cambiar de zona")
    am.set_context({"zone": "verdan", "time": "night", "weather": "soleado", "state": "explore", "dawn": "0"})
    am.advance(0.0)
    am.advance(0.55)
    ids = am.active_ambience_ids()
    check(ids.size() == 2 and ids.has("campos_viento") and ids.has("campos_grillos") and not ids.has("campos_aves"), "Campos de noche: viento y grillos, sin aves")
    am.set_context({"zone": "verdan", "time": "day", "weather": "lluvia", "state": "explore", "dawn": "0"})
    am.advance(0.0)
    am.advance(0.55)
    ids = am.active_ambience_ids()
    check(ids.has("lluvia_gotas") and ids.has("campos_viento") and not ids.has("campos_aves"), "Lluvia en Campos: gotas y viento, sin aves")
    # Pinar.
    am.set_context({"zone": "pinar", "time": "night", "weather": "soleado", "state": "explore", "dawn": "0"})
    am.advance(0.0)
    am.advance(0.55)
    ids = am.active_ambience_ids()
    check(ids.size() == 2 and ids.has("pinar_hojas") and ids.has("pinar_buhos"), "Pinar de noche: hojas y buhos")
    am.set_context({"zone": "pinar", "time": "day", "weather": "soleado", "state": "explore", "dawn": "0"})
    am.advance(0.0)
    am.advance(0.55)
    ids = am.active_ambience_ids()
    check(ids == ["pinar_hojas"], "Pinar de dia: hojas sin buhos")
    # Bruma.
    am.set_context({"zone": "bruma", "time": "day", "weather": "tormenta", "state": "explore", "dawn": "0"})
    am.advance(0.0)
    am.advance(0.55)
    ids = am.active_ambience_ids()
    check(ids.size() == 2 and ids.has("bruma_silencio") and ids.has("bruma_susurros"), "Bruma: silencio extrano y susurros")
    check(not ids.has("lluvia_gotas") and not ids.has("campos_viento"), "Bruma sustituye los ambientes de zona y clima")
    check(am.active_source_ids().has("fuente"), "las fuentes 3D siguen disponibles (atenuadas por distancia)")
    # Menu: sin ambiente de juego.
    am.set_context({"state": "menu"})
    am.advance(0.0)
    am.advance(0.55)
    check(am.active_ambience_ids().is_empty() and am.active_source_ids().is_empty(), "en menu no suenan loops ni fuentes 3D")
    # Trueno por evento con retardo.
    am.set_context({"zone": "valdoria", "time": "night", "weather": "tormenta", "state": "explore", "dawn": "0"})
    am.advance(0.0)
    check(am.thunder_count == 0, "tormenta sin rayo no dispara truenos")
    am.on_lightning()
    am.advance(0.2)
    check(am.thunder_count == 0, "el trueno respeta el retardo configurado")
    am.advance(0.2)
    check(am.thunder_count == 1, "el trueno suena tras el retardo del rayo")
    am.on_lightning()
    am.advance(0.4)
    check(am.thunder_count == 2, "cada rayo dispara su trueno")


func run_missing_files() -> void:
    print("== AUDIO: ARCHIVOS AUSENTES ==")
    var cfg := make_test_config(false)
    var themes: Array = cfg["themes"]
    themes.push_front({"id": "missing_boss", "file": "res://audio/music/no_existe.ogg", "marker": "res://audio/music/no_existe_marcador.wav", "loop": true, "volume_db": 0.0, "bus": "Music", "category": "boss", "priority": 100, "conditions": {"state": "test_estado"}})
    themes.append({"id": "fallback_boss", "file": WAV_CONFIRM, "loop": true, "volume_db": -1.0, "bus": "Music", "category": "boss", "priority": 90, "conditions": {"state": "test_estado"}})
    am.configure(cfg)
    var chosen: Dictionary = am.select_theme({"state": "test_estado"})
    check(str(chosen.get("id", "")) == "fallback_boss", "tema ausente se omite y entra el siguiente candidato")
    check(am.missing_ids().has("missing_boss"), "tema ausente queda registrado en avisos")
    var before: int = am.missing_ids().size()
    am.select_theme({"state": "test_estado"})
    am.select_theme({"state": "test_estado"})
    check(am.missing_ids().size() == before, "el aviso de archivo ausente no se repite")
    am.set_context({"state": "test_estado"})
    am.advance(0.0)
    check(am.current_id() == "fallback_boss", "con archivo ausente el gestor sigue con el tema disponible")
    # Capa ausente: se omite sin romper la base.
    var cfg2 := make_test_config(false)
    var themes2: Array = cfg2["themes"]
    themes2.append({"id": "missing_layer", "layer": true, "layer_group": "combat", "allow_base_categories": ["zone"], "category": "combat", "file": "res://audio/music/no_existe.ogg", "marker": "res://audio/music/no_existe_marcador.wav", "loop": true, "volume_db": -2.0, "bus": "Music", "priority": 999, "conditions": {"state": "combat"}})
    am.configure(cfg2)
    var r2 := _resolve_for({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "combat"})
    check(r2["base"] == "explore_day" and r2["layers"] == ["combate"], "capa ausente se omite y sigue la capa disponible")
    check(am.missing_ids().has("missing_layer"), "capa ausente queda registrada en avisos")
    # Marker como respaldo cuando falta el OGG final.
    am.configure({"themes": [{"id": "solo_marker", "file": "res://audio/music/no_existe.ogg", "marker": WAV_CONFIRM, "loop": true, "volume_db": -3.0, "bus": "Music", "priority": 10, "conditions": {"state": "menu"}}]})
    am.set_context({"state": "menu"})
    am.advance(0.0)
    check(am.current_id() == "solo_marker", "si falta el OGG final se usa el marcador como respaldo")
    # Stingers, motivos y archivos de ambiente ausentes.
    var cfg3 := make_test_config(false)
    cfg3["stingers"] = {"roto": {"id": "roto", "file": "res://audio/music/no_existe.ogg", "marker": "res://audio/music/no_existe_marcador.wav", "loop": false, "bus": "Music"}}
    cfg3["motifs"] = [{"id": "roto", "notes": [], "note_sec": 0.1, "bus": "Music"}]
    cfg3["ambience"]["loops"].append({"id": "loop_roto", "file": "res://audio/ambience/no_existe.ogg", "marker": "res://audio/ambience/no_existe_marcador.wav", "volume_db": -8.0, "bus": "Ambience", "conditions": {"zone": "valdoria", "state": ["explore", "combat", "boss", "tutorial"]}})
    cfg3["ambience"]["sources"].append({"id": "source_roto", "file": "res://audio/ambience/no_existe.ogg", "marker": "res://audio/ambience/no_existe_marcador.wav", "volume_db": -8.0, "bus": "Ambience", "pos": [0, 0, 0], "conditions": {"state": ["explore", "combat", "boss", "tutorial"]}})
    cfg3["ambience"]["thunder"] = {"id": "trueno_roto", "file": "res://audio/ambience/no_existe.ogg", "marker": "res://audio/ambience/no_existe_marcador.wav", "loop": false, "bus": "Ambience", "delay_sec": 0.1}
    am.configure(cfg3)
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "explore"})
    am.advance(0.0)
    var ids: Array = am.active_ambience_ids()
    check(ids == ["valdoria_voces"] and not ids.has("loop_roto"), "loop de ambiente ausente se omite al cargar")
    check(not am.active_source_ids().has("source_roto"), "fuente 3D ausente se omite al cargar")
    check(not am.play_stinger("roto") and not am.play_stinger("no_existe"), "stinger ausente devuelve false sin fallar")
    check(not am.play_motif("roto") and am.motif_stream("roto") == null, "motivo sin notas se rechaza sin fallar")
    am.on_lightning()
    am.advance(0.5)
    check(am.thunder_count == 0, "trueno ausente no falla ni suena")
    check(am.missing_ids().has("roto") or am.missing_ids().has("trueno_roto"), "archivos ausentes de ambiente/stinger quedan registrados")
    am.configure({"themes": [{"id": "fantasma", "file": "res://audio/music/fantasma.ogg", "marker": "res://audio/music/fantasma_marcador.wav", "loop": true, "volume_db": -3.0, "bus": "Music", "priority": 10, "conditions": {"state": "menu"}}]})
    am.set_context({"state": "menu"})
    am.advance(0.0)
    am.advance(4.0)
    check(am.current_id() == "" and am.missing_ids().has("fantasma"), "si no existe ningun archivo queda en silencio sin fallar")


func run_preview_context() -> void:
    print("== AUDIO: CONTEXTO DESDE PREVIEW ==")
    var scene = load("res://preview.tscn").instantiate()
    root.add_child(scene)
    for i in 8:
        await process_frame
    check(scene.menu_mode == false, "preview de prueba arranca en partida (sin --menu)")
    var life = scene.life
    scene.tutorial_state = "none"
    scene.tutorial_tour = -1
    scene.point = Vector3(0.0, 0.0, 8.0)
    life.set_time(10.0)
    life.weather_now = "soleado"
    var ctx: Dictionary = scene.audio_context()
    check(str(ctx.get("zone", "")) == "valdoria" and str(ctx.get("time", "")) == "day" and str(ctx.get("weather", "")) == "soleado" and str(ctx.get("state", "")) == "explore", "Valdoria de dia: contexto correcto")
    check(str(ctx.get("dawn", "")) == "0", "a las 10:00 dawn es 0")
    life.set_time(22.0)
    ctx = scene.audio_context()
    check(str(ctx.get("time", "")) == "night", "hora 22:00 se lee como noche con life.day_phase")
    life.set_time(6.5)
    ctx = scene.audio_context()
    check(str(ctx.get("time", "")) == "day" and str(ctx.get("dawn", "")) == "1", "hora 06:30: dia y dawn 1 (campana)")
    life.set_time(7.9)
    ctx = scene.audio_context()
    check(str(ctx.get("dawn", "")) == "1", "hora 07:54 sigue en amanecer")
    life.set_time(8.0)
    ctx = scene.audio_context()
    check(str(ctx.get("dawn", "")) == "0", "hora 08:00 termina el amanecer")
    life.set_time(10.0)
    life.weather_now = "tormenta"
    ctx = scene.audio_context()
    check(str(ctx.get("weather", "")) == "tormenta", "clima tormenta se lee de life.weather_now")
    scene.point = Vector3(0.0, 0.0, 32.0)
    ctx = scene.audio_context()
    check(str(ctx.get("zone", "")) == "verdan" and str(ctx.get("weather", "")) == "tormenta", "Campos de Verdan con tormenta")
    scene.point = Vector3(0.0, 0.0, 64.0)
    ctx = scene.audio_context()
    check(str(ctx.get("zone", "")) == "pinar", "linde norte se lee como Pinar")
    scene.point = Vector3(-25.0, 0.0, 60.0)
    ctx = scene.audio_context()
    check(str(ctx.get("zone", "")) == "bruma", "rincon noroeste se lee como Bruma de Nihkar")
    scene.point = Vector3(-22.0, 0.0, 56.0)
    check(str(scene.audio_context().get("zone", "")) == "bruma", "borde de Bruma inclusivo")
    scene.point = Vector3(0.0, 0.0, 63.0)
    check(str(scene.audio_context().get("zone", "")) == "pinar", "borde de Pinar a z=63")
    scene.point = Vector3(0.0, 0.0, 12.0)
    life.set_time(0.5)
    life.weather_now = "lluvia"
    scene.pause_open = false
    var duck: Dictionary = scene.audio_duck_sources()
    check(not bool(duck.get("dialogue", true)) and not bool(duck.get("window", true)), "sin ventanas no hay ducking")
    scene.pause_open = true
    duck = scene.audio_duck_sources()
    check(bool(duck.get("window", false)), "pausa abierta activa ducking de ventana")
    scene.pause_open = false
    if scene.npc_win != null:
        scene.npc_win.visible = true
        duck = scene.audio_duck_sources()
        check(bool(duck.get("dialogue", false)) and bool(duck.get("window", false)), "ventana de dialogo NPC activa ducking")
        scene.npc_win.visible = false
    # Combate, jefe por fases y ratio de vida leyendo criaturas con aggro.
    var normal = null
    var boss = null
    for c in life.creatures:
        if not bool(c.get("alive", true)):
            continue
        if str(c.get("rank", "normal")) == "boss":
            if boss == null:
                boss = c
        elif normal == null:
            normal = c
    scene.combat.set_state(0, 0.0)
    if normal != null:
        normal["aggro"] = true
        normal["target_pid"] = scene.local_actor_id()
        ctx = scene.audio_context()
        check(str(ctx.get("state", "")) == "combat", "criatura con aggro activa estado combate")
        normal["aggro"] = false
        normal["target_pid"] = 0
    check(str(scene.audio_context().get("state", "")) == "explore", "sin aggro vuelve a exploracion")
    if boss != null:
        var old_hp = boss.get("hp", 1.0)
        var old_max = boss.get("hp_max", 1.0)
        boss["hp_max"] = 100.0
        boss["aggro"] = true
        boss["target_pid"] = scene.local_actor_id()
        boss["hp"] = 80.0
        ctx = scene.audio_context()
        check(str(ctx.get("state", "")) == "boss" and str(ctx.get("boss_phase", "")) == "1" and str(ctx.get("boss_hp_ratio", "")) != "", "jefe con aggro: estado boss y fase 1 al 80%")
        check(near(float(ctx.get("boss_hp_ratio", "0")), 0.8, 0.001), "ratio de vida del jefe se lee de la criatura")
        boss["hp"] = 50.0
        ctx = scene.audio_context()
        check(str(ctx.get("boss_phase", "")) == "2", "jefe al 50%: fase 2")
        boss["hp"] = 20.0
        ctx = scene.audio_context()
        check(str(ctx.get("boss_phase", "")) == "3", "jefe al 20%: fase 3")
        boss["hp"] = old_hp
        boss["hp_max"] = old_max
        boss["aggro"] = false
        boss["target_pid"] = 0
    # AudioManager con contexto del preview (si se adjunta) y stingers/rayos desde preview.
    var cfg: Dictionary = GameData.all().get("audio", {})
    am.configure(cfg)
    am.set_context({"zone": "valdoria", "time": "day", "weather": "soleado", "state": "explore", "dawn": "0"})
    am.advance(0.0)
    am.advance(2.1)
    check(am.current_id() == "valdoria_dia", "datos reales: Valdoria de dia suena valdoria_dia")
    scene._audio_stinger("defeat")
    check(am.last_stinger == "defeat", "preview dispara stinger de derrota")
    scene._audio_stinger("victory")
    check(am.last_stinger == "victory", "preview dispara stinger de victoria")
    am.thunder_count = 0
    life.lightning_struck.emit()
    check(bool(am._thunder_pending), "senal lightning_struck de life conectada al trueno de AudioManager")
    am.advance(0.6)
    check(am.thunder_count == 1, "rayo de life produce trueno en AudioManager")
    scene.queue_free()
    await process_frame
