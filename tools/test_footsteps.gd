extends SceneTree
# Pruebas de pasos por superficie (tools/test_footsteps.gd).
# Fase A: zonas de suelo en data.json, prioridad, superficie por defecto, cache y visor F3.
# Ejecutar: copiar a game/_test_footsteps.gd y lanzar:
#   tools/Godot_v4.8-stable_win64_console.exe --headless --path game --script res://_test_footsteps.gd

const Footsteps = preload("res://footsteps.gd")
const GameData = preload("res://game_data.gd")
const SaveGame = preload("res://save_game.gd")
const Sfx = preload("res://sfx.gd")
const FootstepAudio = preload("res://footstep_audio.gd")
const ClientOptions = preload("res://client_options.gd")
const Combat = preload("res://combat.gd")
const SfxCues = preload("res://sfx_cues.gd")

var fails := 0
var checks := 0


func check(cond: bool, nm: String) -> void:
    checks += 1
    if cond:
        print("PASS ", nm)
    else:
        fails += 1
        print("FAIL ", nm)


func _at(fs, x: float, z: float, want_surf: String, want_zone: String, label: String) -> void:
    var surf: String = fs.surface_at(x, z)
    var zone: String = fs.zone_at(x, z)
    var zshow: String = zone if zone != "" else "-"
    var wshow: String = want_zone if want_zone != "" else "-"
    check(surf == want_surf and zone == want_zone, "%s (obtenido %s/%s, esperado %s/%s)" % [label, surf, zshow, want_surf, wshow])


func _initialize() -> void:
    SaveGame.disabled = true
    print("== INICIO PRUEBAS DE PASOS Y EFECTOS (FASES A, B, C Y D) ==")
    run_zones()
    run_priority_and_fallback()
    run_cache()
    run_phase_b_config()
    run_phase_b_selection()
    run_phase_b_missing()
    await run_phase_b_audio()
    run_phase_c_config()
    run_phase_c_missing()
    run_phase_c_selection()
    await run_phase_c_audio()
    run_phase_d_config()
    await run_phase_d_playback()
    await run_scene()
    print("== RESULTADO FASES A+B+C+D+E: %d/%d comprobaciones, %d fallos ==" % [checks - fails, checks, fails])
    quit(1 if fails > 0 else 0)


func run_zones() -> void:
    print("== FASE A: ZONAS Y SUPERFICIES ==")
    var fs = Footsteps.new()
    fs.setup(GameData.footsteps())
    check(fs.warnings.is_empty(), "configuracion de superficies sin avisos (%s)" % str(fs.warnings))
    check(fs.default_surface == "hierba", "superficie por defecto: hierba")
    for sid in ["hierba", "tierra", "piedra", "madera", "barro", "agua_poco_profunda"]:
        check(fs.has_surface(sid), "superficie declarada: %s" % sid)
    check(fs.zones_for_debug().size() == 19, "19 zonas definidas en data.json (hay %d)" % fs.zones_for_debug().size())
    check(fs.surface_name("agua_poco_profunda") == "Agua poco profunda" and fs.surface_name("madera") == "Madera", "nombres legibles de superficies")
    _at(fs, -6.0, 0.0, "piedra", "plaza_mayor", "plaza -> piedra (plaza_mayor)")
    _at(fs, 0.0, 22.0, "piedra", "camino_sur", "Camino Sur -> piedra (camino_sur)")
    _at(fs, -10.0, 13.7, "piedra", "muralla_oeste", "muralla oeste -> piedra")
    _at(fs, 10.0, 13.7, "piedra", "muralla_este", "muralla este -> piedra")
    _at(fs, 0.0, -15.0, "madera", "terraza_campanario", "terraza -> madera")
    _at(fs, 0.0, -11.5, "piedra", "escalera_norte", "escalera -> piedra")
    _at(fs, 10.0, 20.0, "hierba", "pradera_camino_sur", "pradera junto al Camino Sur -> hierba")
    _at(fs, 10.0, 30.0, "hierba", "campos_sur", "campos -> hierba (campos_sur)")
    _at(fs, 0.0, 35.0, "tierra", "camino_sur_campos", "camino rural a campos -> tierra")
    _at(fs, 1.28, 46.42, "tierra", "camino_estanque", "camino rural al estanque -> tierra")
    _at(fs, 5.0, 42.55, "tierra", "camino_molino", "camino rural al molino -> tierra")
    _at(fs, -8.0, 45.0, "tierra", "camino_torre", "camino rural a la torre -> tierra")
    _at(fs, -0.3, 50.0, "tierra", "camino_norte", "camino rural del norte -> tierra")
    _at(fs, 14.6, 50.6, "tierra", "camino_huerto", "camino rural del huerto -> tierra")
    _at(fs, -25.0, 56.0, "tierra", "parcela_1", "parcela 1 -> tierra")
    _at(fs, 23.0, 57.5, "tierra", "parcela_2", "parcela 2 -> tierra")
    _at(fs, 3.0, 62.0, "tierra", "parcela_3", "parcela 3 -> tierra")
    _at(fs, 6.0, 47.5, "agua_poco_profunda", "estanque", "estanque -> agua poco profunda")
    _at(fs, 2.0, 47.7, "madera", "tarima_embarcadero", "tarima del embarcadero -> madera sobre el estanque")
    _at(fs, 40.0, 5.0, "hierba", "", "fuera de zonas -> superficie por defecto (hierba)")
    check(fs.surface_at_pos(Vector3(0.0, 1.8, -15.0)) == "madera", "surface_at_pos acepta Vector3")


func run_priority_and_fallback() -> void:
    print("== FASE A: PRIORIDAD, POLIGONOS Y FALLBACK == ")
    var fs = Footsteps.new()
    fs.setup({
        "default_surface": "hierba",
        "cache_cell_size": 0.5,
        "surfaces": {},
        "zones": [
            {"id": "baja", "surface": "tierra", "priority": 10, "rect": [0, 0, 2, 2]},
            {"id": "alta", "surface": "piedra", "priority": 20, "rect": [1, 0, 3, 2]},
            {"id": "empate_1", "surface": "barro", "priority": 5, "rect": [10, 10, 12, 12]},
            {"id": "empate_2", "surface": "madera", "priority": 5, "rect": [10, 10, 12, 12]},
            {"id": "triangulo", "surface": "agua_poco_profunda", "priority": 30, "polygon": [[20, 20], [24, 20], [20, 24]]},
            {"id": "desconocida", "surface": "lava", "priority": 1, "rect": [30, 30, 32, 32]},
            {"id": "sin_forma", "surface": "tierra", "priority": 1},
        ],
    })
    check(fs.surface_at(0.5, 1.0) == "tierra" and fs.zone_at(0.5, 1.0) == "baja", "zona de menor prioridad gana donde no llega la alta")
    check(fs.surface_at(1.5, 1.0) == "piedra" and fs.zone_at(1.5, 1.0) == "alta", "zona de mayor prioridad gana en el solape")
    check(fs.surface_at(11.0, 11.0) == "madera" and fs.zone_at(11.0, 11.0) == "empate_2", "empate de prioridad: gana la zona definida despues")
    check(fs.surface_at(21.0, 21.0) == "agua_poco_profunda" and fs.zone_at(21.0, 21.0) == "triangulo", "zona poligonal (triangulo) detectada")
    check(fs.surface_at(23.5, 23.5) == "hierba" and fs.zone_at(23.5, 23.5) == "", "fuera del poligono no aplica la zona")
    check(fs.surface_at(31.0, 31.0) == "hierba" and fs.zone_at(31.0, 31.0) == "desconocida", "superficie desconocida -> superficie por defecto en esa zona")
    check(fs.warnings.size() == 2, "dos avisos: superficie desconocida y zona sin forma (%d)" % fs.warnings.size())
    var empty = Footsteps.new()
    empty.setup({})
    check(empty.surface_at(0.0, 0.0) == "hierba" and empty.warnings.is_empty(), "configuracion vacia: hierba por defecto sin fallos")
    var bad = Footsteps.new()
    bad.setup("no es un diccionario")
    check(bad.surface_at(3.0, 4.0) == "hierba" and bad.warnings.size() == 1, "configuracion no valida no falla y devuelve hierba")
    check(bad.surface_name("barro") == "Barro" and bad.has_surface("agua_poco_profunda"), "superficies base disponibles aunque falte la configuracion")
    check(empty.surface_at(NAN, 2.0) == "hierba" and empty.surface_at(INF, 2.0) == "hierba", "posiciones no finitas devuelven la superficie por defecto")


func run_cache() -> void:
    print("== FASE A: CACHE ==")
    var fs = Footsteps.new()
    fs.setup({
        "default_surface": "hierba",
        "cache_cell_size": 0.5,
        "surfaces": {"piedra": {"name": "Piedra", "color": "#999999"}},
        "zones": [
            {"id": "borde", "surface": "piedra", "priority": 10, "rect": [1.2, 0.0, 3.0, 3.0]},
        ],
    })
    var s1: String = fs.surface_at(0.2, 0.2)
    var miss1: int = int(fs.stats()["misses"])
    var s2: String = fs.surface_at(0.3, 0.4)
    var s3: String = fs.surface_at(0.1, 0.45)
    var hits: int = int(fs.stats()["hits"])
    check(s1 == "hierba" and s2 == "hierba" and s3 == "hierba", "celda uniforme: misma superficie en toda la celda")
    check(miss1 == 1 and hits == 2, "cache: 1 fallo y 2 aciertos en la misma celda (%d/%d)" % [miss1, hits])
    var a: String = fs.surface_at(1.1, 0.7)
    var b: String = fs.surface_at(1.3, 0.7)
    var c: String = fs.surface_at(1.1, 0.7)
    check(a == "hierba" and b == "piedra" and c == "hierba", "celda mixta: resultados exactos a ambos lados del borde")
    check(int(fs.stats()["mixed_cells"]) >= 1, "la celda del borde se marca como mixta y no se cachea")
    var fp = Footsteps.new()
    fp.setup({
        "default_surface": "hierba",
        "cache_cell_size": 0.5,
        "zones": [{"id": "tri", "surface": "madera", "priority": 10, "polygon": [[1.1, 0.1], [2.9, 0.1], [1.1, 1.4]]}],
    })
    check(fp.surface_at(1.2, 0.2) == "madera" and fp.surface_at(1.1, 0.05) == "hierba" and fp.surface_at(2.8, 0.2) == "hierba", "poligono: interior y exterior exactos dentro de la misma celda")
    fp.clear_cache()
    var z: String = fp.surface_at(50.0, 50.0)
    var s = fp.stats()
    check(z == "hierba" and int(s["misses"]) == 1 and int(s["cached_cells"]) == 1, "celda lejana sin zonas se cachea como hierba")
    fs.clear_cache()
    check(int(fs.stats()["cached_cells"]) == 0 and int(fs.stats()["queries"]) == 0 and int(fs.stats()["hits"]) == 0, "clear_cache vacia la cache y los contadores")
    # Muchas consultas en el mismo punto interior: solo la primera calcula.
    fp.clear_cache()
    for i in 50:
        fp.surface_at(0.25, 0.25)
    check(int(fp.stats()["misses"]) == 1 and int(fp.stats()["hits"]) == 49, "50 consultas en la misma celda: 1 fallo y 49 aciertos (%d/%d)" % [int(fp.stats()["misses"]), int(fp.stats()["hits"])])


# ========== FASE B: SONIDO DE PASOS ==========

func run_phase_b_config() -> void:
    print("== FASE B: CONFIGURACION DE SONIDO ==")
    var fs = Footsteps.new()
    fs.setup(GameData.footsteps())
    check(fs.warnings.is_empty(), "configuracion de pasos sin avisos (%s)" % str(fs.warnings))
    check(fs.step_bus == "SFX", "bus de efectos: SFX")
    check(absf(fs.max_distance - 15.0) < 0.001, "distancia maxima de pasos remotos: 15 m")
    check(absf(fs.pitch_variation - 0.05) < 0.0001, "tono variable +-5 %% en data.json (%.3f)" % fs.pitch_variation)
    check(absf(fs.volume_variation_db - 1.0) < 0.0001, "volumen variable +-1 dB en data.json (%.2f)" % fs.volume_variation_db)
    check(fs.run_boost_db > 0.0, "correr sube el volumen (run_boost_db = %.1f dB)" % fs.run_boost_db)
    var wf: Array = fs.support_frames("walk")
    var rf: Array = fs.support_frames("run")
    check(wf == [1, 3], "fotogramas de apoyo de caminar: 1 y 3 (%s)" % str(wf))
    check(rf == [1, 3], "fotogramas de apoyo de correr: 1 y 3 (%s)" % str(rf))
    # Columnas de la hoja: caminar ocupa 2-5 (frames 1 y 3 -> columnas 3 y 5), correr 6-9 (columnas 7 y 9).
    var walk_cols := [2 + int(wf[0]), 2 + int(wf[1])]
    var run_cols := [6 + int(rf[0]), 6 + int(rf[1])]
    check(walk_cols == [3, 5], "columnas de apoyo al caminar dentro de 2-5: %s" % str(walk_cols))
    check(run_cols == [7, 9], "columnas de apoyo al correr dentro de 6-9: %s" % str(run_cols))
    var raw_frames: Dictionary = GameData.footsteps().get("support_frames", {})
    var rw = raw_frames.get("walk", [])
    var rr = raw_frames.get("run", [])
    check(rw is Array and rw.size() == 2 and int(rw[0]) == 1 and int(rw[1]) == 3, "data.json documenta support_frames.walk [1, 3]")
    check(rr is Array and rr.size() == 2 and int(rr[0]) == 1 and int(rr[1]) == 3, "data.json documenta support_frames.run [1, 3]")
    for sid in ["hierba", "tierra", "piedra", "madera", "barro", "agua_poco_profunda"]:
        var samples: Array = fs.surface_samples(sid)
        check(samples.size() >= 4 and samples.size() <= 6, "%s: 4-6 muestras (%d)" % [sid, samples.size()])
        var all_exist := true
        var unique := {}
        for s in samples:
            unique[s] = true
            if not ResourceLoader.exists("res://assets/sfx/%s.wav" % str(s)):
                all_exist = false
        check(all_exist, "%s: todas las muestras existen en assets/sfx" % sid)
        check(unique.size() == samples.size(), "%s: muestras sin duplicados" % sid)
        check(fs.surface_volume_db(sid) < 0.0, "%s: volumen base configurado (%.1f dB)" % [sid, fs.surface_volume_db(sid)])


func run_phase_b_selection() -> void:
    print("== FASE B: SELECCION, VOLUMEN Y TONO ==")
    var fs = Footsteps.new()
    fs.setup(GameData.footsteps())
    fs.rng.seed = 12345
    for sid in ["hierba", "tierra", "piedra", "madera", "barro", "agua_poco_profunda"]:
        var prev := -1
        var prev_sample := ""
        var ok := true
        var seen := {}
        for i in 120:
            var pick: Dictionary = fs.pick_step_sample(sid, prev)
            var idx := int(pick["index"])
            var s := str(pick["sample"])
            if prev >= 0 and (idx == prev or s == prev_sample):
                ok = false
            if not s.begins_with("step_" + sid + "_"):
                ok = false
            seen[s] = true
            prev = idx
            prev_sample = s
        check(ok, "%s: 120 elecciones sin repetir la muestra anterior y de su superficie" % sid)
        check(seen.size() >= 4, "%s: usa al menos 4 muestras distintas (%d)" % [sid, seen.size()])
    var base: float = fs.surface_volume_db("piedra")
    var walk_min := 999.0
    var walk_max := -999.0
    var run_min := 999.0
    var run_max := -999.0
    for i in 400:
        var vw: float = fs.step_volume_db("piedra", false)
        var vr: float = fs.step_volume_db("piedra", true)
        walk_min = minf(walk_min, vw)
        walk_max = maxf(walk_max, vw)
        run_min = minf(run_min, vr)
        run_max = maxf(run_max, vr)
    check(walk_min >= base - 1.001 and walk_max <= base + 1.001, "caminar: volumen dentro de base +-1 dB (%.2f..%.2f, base %.2f)" % [walk_min, walk_max, base])
    var run_base: float = base + fs.run_boost_db
    check(run_min >= run_base - 1.001 and run_max <= run_base + 1.001, "correr: volumen dentro de base + refuerzo +-1 dB (%.2f..%.2f)" % [run_min, run_max])
    check(walk_max - walk_min > 1.0, "la variacion de volumen se aplica de verdad (rango %.2f dB)" % (walk_max - walk_min))
    check(run_min - walk_max > 0.0, "correr suena mas fuerte que caminar (min correr %.2f > max caminar %.2f)" % [run_min, walk_max])
    var pmin := 9.0
    var pmax := -9.0
    for i in 500:
        var p: float = fs.rand_pitch()
        pmin = minf(pmin, p)
        pmax = maxf(pmax, p)
    check(pmin >= 0.9499 and pmax <= 1.0501, "tono dentro de +-5 %% (%.3f..%.3f)" % [pmin, pmax])
    check(pmax - pmin > 0.08, "la variacion de tono se aplica de verdad (rango %.3f)" % (pmax - pmin))
    var pick_unknown: Dictionary = fs.pick_step_sample("lava", -1)
    check(str(pick_unknown["surface"]) == "hierba" and str(pick_unknown["sample"]).begins_with("step_hierba"), "superficie desconocida: muestra de la superficie por defecto")
    var fs1 = Footsteps.new()
    fs1.setup({"default_surface": "hierba", "surfaces": {"hierba": {"samples": ["step_hierba_1"]}}})
    var p1a: Dictionary = fs1.pick_step_sample("hierba", 0)
    var p1b: Dictionary = fs1.pick_step_sample("hierba", 0)
    check(str(p1a["sample"]) == "step_hierba_1" and str(p1b["sample"]) == "step_hierba_1", "con una sola muestra se usa siempre esa sin fallar")


func run_phase_b_missing() -> void:
    print("== FASE B: ARCHIVOS AUSENTES Y FALLBACK ==")
    var fs = Footsteps.new()
    fs.setup({
        "default_surface": "hierba",
        "surfaces": {
            "hierba": {"samples": ["step_hierba_1", "step_hierba_2"], "volume_db": -6.0},
            "piedra": {"samples": ["step_inexistente_1", "step_inexistente_2"], "volume_db": -3.0},
            "madera": {"samples": ["step_madera_1", "step_falta_1"], "volume_db": -3.5},
        },
    })
    check(fs.surface_samples("hierba") == ["step_hierba_1", "step_hierba_2"], "muestras validas de hierba conservadas")
    check(fs.surface_samples("piedra") == ["step_hierba_1", "step_hierba_2"], "superficie sin archivos validos usa las muestras de la superficie por defecto")
    var pp: Dictionary = fs.pick_step_sample("piedra")
    check(str(pp["surface"]) == "hierba" and str(pp["sample"]).begins_with("step_hierba"), "pick de piedra sin archivos devuelve la superficie por defecto")
    check(fs.missing_samples("piedra").size() == 2, "registra las 2 muestras ausentes de piedra")
    check(fs.surface_samples("madera") == ["step_madera_1"], "muestra a muestra: se omite la ausente y se conserva la valida")
    check(fs.missing_samples("madera") == ["step_falta_1"], "registra la muestra ausente de madera")
    var warned := false
    for w in fs.warnings:
        if str(w).find("ausente") >= 0 and str(w).find("step_inexistente_1") >= 0:
            warned = true
    check(warned, "avisa de archivo ausente en warnings")
    check(fs.warnings.size() == 4, "avisos: 3 ausentes + 1 fallback (%d avisos)" % fs.warnings.size())
    check(absf(fs.step_volume_db("piedra", false, RandomNumberGenerator.new()) - (-6.0)) <= 1.001, "superficie caida a la por defecto usa tambien su volumen base")
    var empty = Footsteps.new()
    empty.setup({"default_surface": "hierba", "surfaces": {"hierba": {"samples": ["nada_1"]}}})
    check(str(empty.pick_step_sample("hierba")["sample"]) == "" and empty.warnings.size() >= 1, "sin ninguna muestra valida devuelve vacio y avisa")
    var no_samples = Footsteps.new()
    no_samples.setup({})
    check(str(no_samples.pick_step_sample("hierba")["sample"]) == "" and no_samples.surface_samples("hierba").is_empty() and no_samples.warnings.is_empty(), "sin samples declarados no avisa ni reproduce")


func run_phase_b_audio() -> void:
    print("== FASE B: REPRODUCTOR 2D/3D ==")
    ClientOptions.ensure_buses()
    var fs = Footsteps.new()
    fs.setup(GameData.footsteps())
    fs.rng.seed = 777
    var sfx = Sfx.new()
    sfx.name = "SfxTest"
    root.add_child(sfx)
    await process_frame
    check(AudioServer.get_bus_index("SFX") >= 0, "bus SFX disponible")
    var fa = FootstepAudio.new()
    root.add_child(fa)
    fa.setup(sfx, fs)
    check(fa.players_3d.size() == 8, "pool de 8 voces 3D para pasos remotos")
    var p3: AudioStreamPlayer3D = fa.players_3d[0]
    check(p3.bus == "SFX" and absf(p3.max_distance - 15.0) < 0.001, "voz 3D en bus SFX con distancia maxima 15 m")
    check(p3.attenuation_model == AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE, "voz 3D con atenuacion por distancia")
    var prev := -1
    var prev_s := ""
    var ok := true
    for i in 30:
        var r: Dictionary = fa.play_local("piedra", i % 2 == 1)
        var s := str(r.get("sample", ""))
        if s == "" or not s.begins_with("step_piedra_"):
            ok = false
        if i > 0 and (s == prev_s or int(r.get("index", -1)) == prev):
            ok = false
        prev_s = s
        prev = int(r.get("index", -1))
    check(ok, "local: 30 pasos en piedra sin repetir muestra anterior")
    check(fa.local_played == 30, "local: contador de pasos 30 (%d)" % fa.local_played)
    check(fa.last_local_sample.begins_with("step_piedra_") and fa.last_local_running, "local: recuerda ultima muestra y modo correr")
    var local_bus_ok := true
    var any_playing := false
    var pitch_ok := true
    for pl in sfx.players:
        if pl.stream != null:
            any_playing = true
            if pl.bus != "SFX":
                local_bus_ok = false
            if pl.pitch_scale < 0.949 or pl.pitch_scale > 1.051:
                pitch_ok = false
    check(any_playing and local_bus_ok, "local: usa el pool 2D de Sfx en bus SFX")
    check(pitch_ok, "local: tono de las voces dentro de +-5 %")
    var rr: Dictionary = fa.play_remote("madera", true, Vector3(2.0, 0.0, 2.0))
    check(str(rr.get("sample", "")).begins_with("step_madera_"), "remoto: muestra de madera al correr")
    var vp: AudioStreamPlayer3D = fa.players_3d[0]
    check(vp.stream != null, "remoto: voz 3D con recurso cargado")
    check(vp.global_position.distance_to(Vector3(2.0, 0.0, 2.0)) < 0.001, "remoto: voz 3D colocada en la posicion del jugador remoto")
    check(vp.bus == "SFX" and absf(vp.max_distance - 15.0) < 0.001, "remoto: bus SFX y 15 m")
    check(vp.pitch_scale >= 0.949 and vp.pitch_scale <= 1.051, "remoto: tono dentro de +-5 %% (%.3f)" % vp.pitch_scale)
    var run_base: float = fs.surface_volume_db("madera") + fs.run_boost_db
    check(vp.volume_db >= run_base - 1.001 and vp.volume_db <= run_base + 1.001, "remoto: correr sube el volumen (%.2f dB)" % vp.volume_db)
    var i1: int = int(rr["index"])
    var rr2: Dictionary = fa.play_remote("madera", false, Vector3(2.0, 0.0, 2.0), i1)
    check(int(rr2["index"]) != i1 and fa.remote_played == 2, "remoto: sin repetir muestra anterior con avoid_index")
    fa.queue_free()
    sfx.queue_free()
    await process_frame


# ========== FASE C: LLUVIA, CHARCO, MONTURA Y EQUIPO PESADO ==========

func run_phase_c_config() -> void:
    print("== FASE C: CONFIGURACION DE CLIMA, MONTURA Y EQUIPO ==")
    var fs = Footsteps.new()
    fs.setup(GameData.footsteps())
    check(fs.warnings.is_empty(), "configuracion Fase C sin avisos (%s)" % str(fs.warnings))
    check(absf(fs.wet_threshold - 0.30) < 0.001 and absf(fs.storm_wet_factor - 0.35) < 0.001 and absf(fs.puddle_threshold - 0.35) < 0.001, "umbrales de clima y charcos en data.json")
    check(not fs.is_wet(0.0, 0.0), "sin lluvia ni tormenta el suelo esta seco")
    check(fs.is_wet(1.0, 0.0), "lluvia moja el suelo")
    check(fs.is_wet(0.4, 0.0), "lluvia parcial por encima del umbral moja")
    check(not fs.is_wet(0.1, 0.0), "lluvia muy debil no moja")
    check(fs.is_wet(0.0, 1.0), "tormenta moja aunque no llueva (rain 0 + storm * 0.35)")
    check(fs.weather_surface("tierra", true) == "barro", "tierra con lluvia pasa a barro")
    check(fs.weather_surface("tierra", false) == "tierra", "tierra seca sigue siendo tierra")
    check(fs.weather_surface("piedra", true) == "piedra" and fs.weather_surface("madera", true) == "madera" and fs.weather_surface("hierba", true) == "hierba", "otras superficies no cambian con lluvia")
    check(fs.surface_at_weather(0.0, 35.0, true) == "barro" and fs.surface_at_weather(0.0, 35.0, false) == "tierra", "camino rural: barro mojado, tierra seco")
    check(fs.mount_beats() == 2, "cascos: 2 golpes por apoyo (data.json)")
    check(absf(fs.mount_beat_gap() - 0.085) < 0.001, "cascos: separacion entre golpes 0.085 s")
    check(absf(fs.heavy_min_gap() - 0.14) < 0.001, "tintineo: espera minima 0.14 s")
    var vw: float = fs.bank_volume_db("wet", false)
    var vp: float = fs.bank_volume_db("puddle", false)
    var vm: float = fs.bank_volume_db("mount", false)
    var vh: float = fs.bank_volume_db("heavy", false)
    var vwr: float = fs.bank_volume_db("wet", true)
    check(vw >= -8.001 and vw <= -6.0 + 0.001, "volumen capa mojada -7 dB +-1 (%.2f)" % vw)
    check(vp >= -4.501 and vp <= -2.5 + 0.001, "volumen charco -3.5 dB +-1 (%.2f)" % vp)
    check(vm >= -5.001 and vm <= -3.0 + 0.001, "volumen cascos -4 dB +-1 (%.2f)" % vm)
    check(vh >= -13.001 and vh <= -11.0 + 0.001, "volumen tintineo -12 dB +-1 (%.2f)" % vh)
    check(vwr > vw + fs.run_boost_db - 2.001, "la capa mojada tambien sube al correr (%.2f vs %.2f)" % [vwr, vw])
    var heavy_ok: bool = fs.is_heavy_gear({"armadura": "coraza_placas"}) and fs.is_heavy_gear({"mano_derecha": "hacha_guerra"}) and fs.is_heavy_gear({"botas": "grebas_placas"})
    var light_ok: bool = not fs.is_heavy_gear({"armadura": "armadura_cuero", "cabeza": "casco_cuero", "botas": "botas_cuero", "mano_izquierda": "escudo_madera", "mano_derecha": "espada_hierro"})
    check(heavy_ok and light_ok and not fs.is_heavy_gear({}), "equipo pesado: coraza/hacha/grebas si; cuero/madera/vacio no")
    var bank_expect := {"wet": ["step_mojado_", 4], "puddle": ["step_charco_", 4], "mount": ["step_casco_", 4], "heavy": ["step_tintineo_", 3]}
    for bk in bank_expect:
        var pref: String = str(bank_expect[bk][0])
        var count: int = int(bank_expect[bk][1])
        var list: Array = fs.bank_samples(bk)
        var all_ok := true
        var uniq := {}
        for s in list:
            uniq[s] = true
            if not str(s).begins_with(pref) or not ResourceLoader.exists("res://assets/sfx/%s.wav" % str(s)):
                all_ok = false
        check(list.size() == count and all_ok and uniq.size() == list.size(), "%s: %d muestras propias, existentes y sin duplicados (%d)" % [bk, count, list.size()])


func run_phase_c_missing() -> void:
    print("== FASE C: BANCOS AUSENTES Y FALLBACK ==")
    var fs = Footsteps.new()
    fs.setup({
        "default_surface": "hierba",
        "surfaces": {"hierba": {"samples": ["step_hierba_1", "step_hierba_2"], "volume_db": -6.0}},
        "wet_layer": {"samples": ["step_no_existe_wet"]},
        "mount": {"samples": ["step_hierba_1", "step_no_existe_casco"], "beats": 3},
    })
    check(fs.bank_samples("wet") == ["step_hierba_1", "step_hierba_2"], "capa mojada sin archivos usa las muestras de la superficie por defecto")
    check(fs.banks["wet"]["missing"].size() == 1, "registra la muestra ausente de la capa mojada")
    check(fs.bank_samples("mount") == ["step_hierba_1"] and fs.mount_beats() == 3, "montura: conserva la muestra valida y lee beats")
    var warned := false
    for w in fs.warnings:
        if str(w).find("step_no_existe_wet") >= 0 or str(w).find("wet_layer") >= 0:
            warned = true
    check(warned and fs.warnings.size() == 3, "avisa de archivos ausentes y fallback de bancos (%d avisos)" % fs.warnings.size())
    var none = Footsteps.new()
    none.setup({})
    check(none.bank_samples("wet").is_empty() and none.bank_samples("mount").is_empty() and none.warnings.is_empty(), "sin bancos configurados no avisa ni reproduce")


func run_phase_c_selection() -> void:
    print("== FASE C: SELECCION DE MUESTRAS POR BANCO ==")
    var fs = Footsteps.new()
    fs.setup(GameData.footsteps())
    fs.rng.seed = 4242
    for bk in ["wet", "puddle", "mount", "heavy"]:
        var prev := -1
        var prev_s := ""
        var ok := true
        var seen := {}
        for i in 80:
            var p: Dictionary = fs.pick_bank_sample(bk, prev)
            var idx := int(p["index"])
            var s := str(p["sample"])
            if prev >= 0 and (idx == prev or s == prev_s):
                ok = false
            if not s.begins_with("step_"):
                ok = false
            seen[s] = true
            prev = idx
            prev_s = s
        check(ok, "%s: 80 elecciones sin repetir la anterior" % bk)
        check(seen.size() >= 3, "%s: usa varias muestras (%d)" % [bk, seen.size()])


func run_phase_c_audio() -> void:
    print("== FASE C: REPRODUCTOR MOJADO, CHARCO, CASCOS Y TINTINEO ==")
    ClientOptions.ensure_buses()
    var fs = Footsteps.new()
    fs.setup(GameData.footsteps())
    fs.rng.seed = 991
    var sfx = Sfx.new()
    sfx.name = "SfxTestC"
    root.add_child(sfx)
    await process_frame
    var fa = FootstepAudio.new()
    root.add_child(fa)
    fa.setup(sfx, fs)
    sfx.muted = false
    var r1: Dictionary = fa.play_local("piedra", false, true, false, false, false)
    check(str(r1.get("sample", "")).begins_with("step_piedra_") and str(r1.get("wet_sample", "")).begins_with("step_mojado_"), "local: piedra mojada = piedra + capa mojada")
    check((r1.get("layers", []) as Array).has("wet") and fa.wet_played == 1 and fa.last_local_wet, "local: registra la capa mojada")
    var p1: Dictionary = fa.play_local("piedra", false, true, true, false, false)
    check(str(p1.get("sample", "")).begins_with("step_charco_") and fa.puddle_played == 1 and fa.last_local_puddle, "local: charco suena a chapoteo")
    check(not (p1.get("layers", []) as Array).has("wet") and fa.wet_played == 1, "local: el charco no apila la capa mojada")
    fa.reset_local()
    var h1: Dictionary = fa.play_local("piedra", false, false, false, true, false)
    check(str(h1.get("sample", "")).begins_with("step_casco_") and fa.hoof_played == 1, "local: montura reproduce casco")
    check(fa.pending_local.size() == 1, "cascos: el segundo golpe queda programado con su cadencia")
    fa._process(0.04)
    check(fa.hoof_played == 1 and not fa.pending_local.is_empty(), "cascos: el segundo golpe no suena antes de beat_gap")
    fa._process(0.06)
    check(fa.hoof_played == 2 and fa.pending_local.is_empty(), "cascos: suena el segundo golpe tras beat_gap")
    check(str(fa.last_hoof_sample).begins_with("step_casco_") and str(fa.last_hoof_sample) != str(h1.get("sample", "")), "cascos: el segundo golpe usa otra muestra")
    var h2: Dictionary = fa.play_local("piedra", false, true, false, true, false)
    check(str(h2.get("sample", "")).begins_with("step_casco_") and str(h2.get("wet_sample", "")).begins_with("step_mojado_"), "montura con lluvia: casco + capa mojada")
    fa._process(0.2)
    fa.reset_local()
    var j_before: int = fa.jingle_played
    var jw: Dictionary = fa.play_local("piedra", false, false, false, false, true)
    check(fa.jingle_played == j_before and not jw.has("jingle_sample"), "equipo pesado caminando no tintinea")
    var j1: Dictionary = fa.play_local("piedra", true, false, false, false, true)
    check(str(j1.get("jingle_sample", "")).begins_with("step_tintineo_") and fa.jingle_played == j_before + 1, "equipo pesado al correr tintinea")
    var jv: float = float(j1.get("jingle_volume_db", 0.0))
    check(jv >= -13.001 and jv <= -10.999, "tintineo suave: volumen -12 dB +-1 (%.2f)" % jv)
    var j2: Dictionary = fa.play_local("piedra", true, false, false, false, true)
    check(fa.jingle_played == j_before + 1 and not j2.has("jingle_sample"), "tintineo respeta su espera minima entre pasos")
    fa._process(0.2)
    var j3: Dictionary = fa.play_local("piedra", true, false, false, false, true)
    check(j3.has("jingle_sample") and fa.jingle_played == j_before + 2, "tintineo vuelve tras la espera minima")
    var rw: Dictionary = fa.play_remote("piedra", false, Vector3(2, 0, 2), -1, true, false, false, null)
    check(str(rw.get("sample", "")).begins_with("step_piedra_") and str(rw.get("wet_sample", "")).begins_with("step_mojado_"), "remoto: piedra mojada = piedra + capa mojada")
    var rp: Dictionary = fa.play_remote("piedra", false, Vector3(2, 0, 2), -1, true, true, false, null)
    check(str(rp.get("sample", "")).begins_with("step_charco_") and not (rp.get("layers", []) as Array).has("wet"), "remoto: charco suena a chapoteo sin capa extra")
    var rm: Dictionary = fa.play_remote("piedra", false, Vector3(2, 0, 2), -1, false, false, true, null)
    check(str(rm.get("sample", "")).begins_with("step_casco_") and fa.pending_remote.size() == 1, "remoto: montura reproduce casco y programa el segundo golpe")
    fa._process(0.1)
    check(fa.pending_remote.is_empty(), "remoto: el segundo casco suena tras beat_gap")
    var hlm := {}
    var rhw: Dictionary = fa.play_remote("piedra", false, Vector3(2, 0, 2), -1, false, false, false, hlm, true)
    check(not rhw.has("jingle_sample") and fa.remote_jingle_played == 0 and fa.last_remote_heavy, "remoto: equipo pesado caminando no tintinea")
    var rh1: Dictionary = fa.play_remote("piedra", true, Vector3(2, 0, 2), -1, false, false, false, hlm, true)
    check(str(rh1.get("jingle_sample", "")).begins_with("step_tintineo_") and fa.remote_jingle_played == 1 and (rh1.get("layers", []) as Array).has("jingle"), "remoto: equipo pesado al correr anade tintineo 3D: %s" % str(rh1.get("jingle_sample", "")))
    var rjv: float = float(rh1.get("jingle_volume_db", 0.0))
    check(rjv >= -13.001 and rjv <= -10.999, "remoto: tintineo suave a -12 dB +-1 (%.2f)" % rjv)
    var rh2: Dictionary = fa.play_remote("piedra", true, Vector3(2, 0, 2), -1, false, false, false, hlm, true)
    check(fa.remote_jingle_played == 1 and not rh2.has("jingle_sample"), "remoto: tintineo respeta su espera minima por emisor")
    hlm["jingle_cd"] = 0.0
    var rh3: Dictionary = fa.play_remote("piedra", true, Vector3(2, 0, 2), -1, false, false, false, hlm, true)
    check(rh3.has("jingle_sample") and fa.remote_jingle_played == 2, "remoto: el tintineo vuelve tras la espera minima")
    var lm := {}
    var a1: Dictionary = fa.play_remote("madera", true, Vector3(2, 0, 2), -1, true, false, false, lm)
    var a2: Dictionary = fa.play_remote("madera", true, Vector3(2, 0, 2), -1, true, false, false, lm)
    check(int(a1["index"]) != int(a2["index"]) and str(a1["sample"]) != str(a2["sample"]), "remoto: no repite muestra base por emisor")
    check(int(a1.get("wet_index", -1)) != int(a2.get("wet_index", -1)) and str(a1.get("wet_sample", "")) != str(a2.get("wet_sample", "")), "remoto: no repite muestra de capa mojada por emisor")
    fa.queue_free()
    sfx.queue_free()
    await process_frame


# ========== FASE D: CATALOGO DE EFECTOS ==========

func run_phase_d_config() -> void:
    print("== FASE D: CATALOGO DE EFECTOS (RECURSOS ACTUALES Y PROPIOS) ==")
    var cues = SfxCues.new()
    cues.setup(GameData.sfx())
    check(cues.warnings.is_empty(), "catalogo sfx sin avisos (%s)" % str(cues.warnings))
    check(cues.cues.size() == 26, "26 cues definidas en data.json (hay %d)" % cues.cues.size())
    check(cues.missing_cues().is_empty(), "ninguna cue del catalogo se queda sin archivo")
    # Recursos actuales reutilizados (sin marcador).
    var reused := {
        "monedas_recibir": "aureus", "cursor_click": "click",
    }
    for cid in reused.keys():
        var c: Dictionary = cues.resolve(str(cid))
        check(str(c.get("sound", "")) == str(reused[cid]) and not bool(c.get("marker", true)), "%s reutiliza el recurso actual '%s'" % [cid, str(reused[cid])])
    check(str(cues.resolve("ataque_arma").get("sound", "")) == "ataque_arma" and not bool(cues.resolve("ataque_arma").get("marker", true)), "ataque sin arma usa WAV propio ataque_arma")
    check(str(cues.resolve("impacto_arma").get("sound", "")) == "impacto_arma" and not bool(cues.resolve("impacto_arma").get("marker", true)), "impacto fisico generico usa WAV propio impacto_arma")
    # Ataque distinto por arma: las 7 armas de Combat.ITEMS tienen cue propia con volumen/tono.
    var weapon_sounds := {}
    var weapon_ok := true
    var arms := 0
    for wid in Combat.ITEMS.keys():
        if str(Combat.ITEMS[wid]["slot"]) != "arma":
            continue
        arms += 1
        var wc: String = cues.weapon_attack_cue(str(wid))
        var cw: Dictionary = cues.resolve(wc)
        if wc == "" or cw.is_empty() or bool(cw.get("missing", true)) or str(cw.get("sound", "")) == "":
            weapon_ok = false
        weapon_sounds[str(wid)] = wc
    check(weapon_ok and arms == 7 and weapon_sounds.size() == 7, "las 7 armas tienen cue de ataque valida (%d)" % weapon_sounds.size())
    var wc_a: Dictionary = cues.resolve(str(weapon_sounds.get("espada_hierro", "")))
    var wc_b: Dictionary = cues.resolve(str(weapon_sounds.get("daga", "")))
    var wc_c: Dictionary = cues.resolve(str(weapon_sounds.get("hacha_guerra", "")))
    var uniq_weapons := {}
    var own_weapon_ok := true
    for wid2 in weapon_sounds.keys():
        var cw2: Dictionary = cues.resolve(str(weapon_sounds[wid2]))
        var snd2 := str(cw2.get("sound", ""))
        if snd2 == "" or uniq_weapons.has(snd2) or bool(cw2.get("marker", true)):
            own_weapon_ok = false
        uniq_weapons[snd2] = true
    check(own_weapon_ok and uniq_weapons.size() == 7, "cada una de las 7 armas tiene WAV de ataque propio y distinto (%d)" % uniq_weapons.size())
    check(str(wc_b.get("sound", "")) == "ataque_daga" and str(wc_c.get("sound", "")) == "ataque_hacha_guerra" and str(wc_a.get("sound", "")) == "ataque_espada_hierro" and absf(float(wc_b.get("pitch", 0.0)) - 1.22) < 0.001 and absf(float(wc_c.get("pitch", 0.0)) - 0.76) < 0.001, "daga, espada de hierro y hacha usan cue propia con su tono")
    check(cues.weapon_attack_cue("no_existe") == "ataque_arma" and cues.weapon_attack_cue("") == "ataque_arma", "arma desconocida -> ataque_arma (WAV propio)")
    check(cues.weapon_impact_cue("") == "impacto_arma" and cues.weapon_impact_cue("baston_arcano") == "impacto_magico" and cues.weapon_impact_cue("mazo") == "impacto_mazo" and cues.weapon_impact_cue("daga") == "impacto_arma", "impacto: arma normal -> impacto_arma (WAV propio); baston arcano -> impacto_magico; mazo -> impacto_mazo")
    # Efectos propios: WAV final <cue>.wav, sin respaldo de marcador.
    var expect_finals := ["ataque_arma", "ataque_daga", "ataque_espada_hierro", "ataque_lanza", "ataque_espada_acero", "ataque_hacha_guerra", "ataque_baston_arcano", "ataque_mazo", "impacto_arma", "impacto_magico", "impacto_mazo", "equipar", "guardar", "monedas_pagar", "ventana_abrir", "ventana_cerrar", "campanario", "grunido_lobo", "grunido_goblin", "grunido_orco", "grunido_trol", "grunido_jefe", "grunido_criatura", "grunido_ambar"]
    var markers: Array = cues.marker_cues()
    check(markers.is_empty(), "ningun cue usa marcador de respaldo (hay %d)" % markers.size())
    var final_ok := true
    for fid in expect_finals:
        var c: Dictionary = cues.resolve(str(fid))
        var s := str(c.get("sound", ""))
        if bool(c.get("marker", false)) or s != str(fid) or not ResourceLoader.exists("res://assets/sfx/%s.wav" % s):
            final_ok = false
    check(final_ok, "cada cue propio usa su WAV final <cue>.wav")
    # Gruñidos por criatura.
    var kinds := {"lobo": "grunido_lobo", "goblin": "grunido_goblin", "orco": "grunido_orco", "trol": "grunido_trol", "jefe": "grunido_jefe"}
    var kinds_ok := true
    for k in kinds.keys():
        if cues.creature_growl_cue(str(k)) != str(kinds[k]):
            kinds_ok = false
    for k in GameData.creatures().keys():
        if not kinds.has(str(k)) or cues.resolve(cues.creature_growl_cue(str(k))).is_empty():
            kinds_ok = false
    check(kinds_ok and cues.creature_growl_cue("desconocida") == "grunido_criatura", "gruñido por tipo de data.json y fallback para tipo desconocido")
    # Configuracion rota o vacia: avisa sin fallar.
    var bad = SfxCues.new()
    bad.setup({"cues": {"fantasma": {"volume_db": -3.0}, "malo": "x"}, "weapons": {"daga": "no_existe"}, "creature_kinds": {}})
    var r: Dictionary = bad.resolve("fantasma")
    check(bool(r.get("missing", false)) and str(r.get("sound", "")) == "" and bad.warnings.size() == 2, "cue sin archivo final ni marcador: aviso y silencio (%d avisos)" % bad.warnings.size())
    check(bad.missing_cues().has("fantasma") and bad.missing_cues().has("malo"), "missing_cues lista las cues sin archivo")
    check(bad.creature_growl_cue("lobo") == "grunido_criatura", "sin tipos configurados usa el gruñido generico")
    var empty = SfxCues.new()
    empty.setup({})
    check(empty.cues.is_empty() and empty.warnings.is_empty() and empty.resolve("equipar").is_empty(), "catalogo vacio no falla ni avisa")
    var weird = SfxCues.new()
    weird.setup("no es un diccionario")
    check(weird.cues.is_empty() and weird.warnings.size() == 1, "configuracion no valida avisa sin fallar")


func _pool_has_stream(sfx, file_name: String, ui := false) -> bool:
    var arr: Array = sfx.ui_players if ui else sfx.players
    for p in arr:
        if p.stream != null and str(p.stream.resource_path).ends_with("/" + file_name):
            return true
    return false


func _pool_pitch_for(sfx, file_name: String) -> float:
    for p in sfx.players:
        if p.stream != null and str(p.stream.resource_path).ends_with("/" + file_name):
            return float(p.pitch_scale)
    return 0.0


func run_phase_d_playback() -> void:
    print("== FASE D: REPRODUCCION, BUS Y TONO == ")
    ClientOptions.ensure_buses()
    var sfx = Sfx.new()
    sfx.name = "SfxTestD"
    root.add_child(sfx)
    await process_frame
    var cues = SfxCues.new()
    cues.setup(GameData.sfx())
    var r1: Dictionary = cues.play(sfx, "equipar")
    check(str(sfx.last_played_name) == "equipar" and not sfx.last_was_ui and int(sfx.play_calls) == 1, "cue equipar suena en el pool SFX: %s" % str(sfx.last_played_name))
    check(not bool(r1.get("marker", true)) and str(r1.get("bus", "")) == "SFX" and _pool_has_stream(sfx, "equipar.wav"), "cue equipar: WAV final en voz del bus SFX")
    sfx._last_played.clear()
    cues.play(sfx, "ataque_daga")
    var dag_pitch: float = _pool_pitch_for(sfx, "ataque_daga.wav")
    check(str(sfx.last_played_name) == "ataque_daga" and dag_pitch >= 1.12 and dag_pitch <= 1.32, "ataque_daga usa su WAV propio con tono propio (~1.22, %.3f)" % dag_pitch)
    sfx._last_played.clear()
    cues.play(sfx, "cursor_click")
    check(str(sfx.last_played_name) == "click" and not sfx.last_was_ui and _pool_has_stream(sfx, "click.wav"), "clic del cursor reutiliza click en el bus SFX")
    var ui_cues = SfxCues.new()
    ui_cues.setup({"cues": {"prueba_ui": {"sound": "click", "volume_db": -6.0, "bus": "UI"}}})
    sfx._last_played.clear()
    ui_cues.play(sfx, "prueba_ui")
    check(str(sfx.last_played_name) == "click" and sfx.last_was_ui and _pool_has_stream(sfx, "click.wav", true), "cue con bus UI usa el pool de interfaz")
    sfx._last_played.clear()
    var calls_before: int = int(sfx.play_calls)
    var bad = SfxCues.new()
    bad.setup({"cues": {"fantasma": {}}})
    var rm: Dictionary = bad.play(sfx, "fantasma")
    check(bool(rm.get("missing", false)) and int(sfx.play_calls) == calls_before, "cue sin archivo no reproduce nada")
    sfx._last_played.clear()
    sfx.play("click", -6.0, 0.0, 0.0)
    var base_ok := false
    for p in sfx.players:
        if p.stream != null and str(p.stream.resource_path).ends_with("/click.wav") and absf(float(p.pitch_scale) - 1.0) < 0.0001:
            base_ok = true
    check(base_ok, "Sfx.play sin tono base conserva el comportamiento (1.0)")
    sfx.queue_free()
    await process_frame


func run_scene() -> void:
    print("== FASE A: PREVIEW, VISOR F3 Y HUD ==")
    SaveGame.override_dir = "user://_test_saves/footsteps_%d" % Time.get_ticks_msec()
    SaveGame.disabled = true
    var scene = load("res://preview.tscn").instantiate()
    root.add_child(scene)
    for i in 10:
        await process_frame
    check(scene.footsteps != null, "preview crea el gestor de superficies")
    check(scene.point.distance_to(Vector3(0, 0, 22)) < 0.2, "el jugador empieza en Puerta Sur")
    check(scene.surface_at(scene.point.x, scene.point.z) == "piedra", "superficie bajo el jugador en Puerta Sur: piedra")
    check(scene.footsteps.zone_at(0.0, 22.0) == "camino_sur", "zona bajo la Puerta Sur: camino_sur")
    scene.warp(1)
    await process_frame
    check(scene.surface_at(scene.point.x, scene.point.z) == "piedra", "plaza: piedra")
    scene.warp(3)
    await process_frame
    check(scene.surface_at(scene.point.x, scene.point.z) == "madera", "terraza (spot 3): madera")
    scene.warp_point(Vector3(10.0, 0.0, 30.0))
    await process_frame
    check(scene.surface_at(scene.point.x, scene.point.z) == "hierba", "campos en (10, 30): hierba")
    check(not scene.surface_debug_on and scene.surface_debug_root == null, "visor de superficies empieza apagado")
    var ev := InputEventKey.new()
    ev.keycode = KEY_F3
    ev.pressed = true
    scene._unhandled_key_input(ev)
    check(scene.surface_debug_on and scene.surface_debug_root != null and scene.surface_debug_root.visible, "F3 enciende el visor de zonas")
    var nzones: int = scene.footsteps.zones_for_debug().size()
    check(scene.surface_debug_root.get_child_count() == nzones * 3, "visor dibuja relleno, borde y etiqueta por zona (%d nodos, %d zonas)" % [scene.surface_debug_root.get_child_count(), nzones])
    var mesh_nodes := 0
    var label_nodes := 0
    for ch in scene.surface_debug_root.get_children():
        if ch is MeshInstance3D and ch.mesh != null and ch.mesh.get_surface_count() > 0:
            mesh_nodes += 1
        elif ch is Label3D:
            label_nodes += 1
    check(mesh_nodes == nzones * 2, "cada zona tiene malla de relleno y de borde (%d mallas)" % mesh_nodes)
    check(label_nodes == nzones, "cada zona tiene su etiqueta con nombre y superficie (%d etiquetas)" % label_nodes)
    var labels_ok := true
    for ch in scene.surface_debug_root.get_children():
        if ch is Label3D:
            if str(ch.text).find(" · ") < 0 or str(ch.name).begins_with("Etiqueta_") == false:
                labels_ok = false
    check(labels_ok, "etiquetas con formato zona · superficie")
    for i in 3:
        await process_frame
    var has_env := false
    for line in scene.hud.env_lines:
        if str(line).find("Superficie: Hierba") >= 0 and str(line).find("campos_sur") >= 0:
            has_env = true
    check(has_env, "el HUD muestra superficie y zona bajo el jugador con el visor encendido")
    # La superficie en el HUD cambia al mover al jugador a la tarima (madera).
    scene.warp_point(Vector3(2.0, 0.0, 47.7))
    scene.toggle_surface_debug(true)
    var has_tarima := false
    for line in scene.hud.env_lines:
        if str(line).find("Superficie: Madera") >= 0 and str(line).find("tarima_embarcadero") >= 0:
            has_tarima = true
    check(has_tarima, "el HUD muestra Madera / tarima_embarcadero en el embarcadero")
    # La tarima del embarcadero es pisable: se sube desde la orilla y se para en el borde del estanque.
    check(scene.town.on_dock(2.0, 47.7) and not scene.town.blocked(2.0, 47.7), "la tarima del embarcadero es pisable (fuera del bloqueo del estanque)")
    check(scene.town.blocked(5.0, 47.5) and scene.town.blocked(3.5, 47.7) and scene.town.blocked(2.0, 49.0) and not scene.town.blocked(-2.0, 47.7), "el estanque sigue bloqueado fuera de la tarima y la orilla oeste libre")
    check(not scene.town.puddle_at(2.0, 47.7, 0.0), "sin charcos de clima sobre la tarima")
    scene.warp_point(Vector3(0.9, 0.0, 47.7))
    for i in 40:
        scene.walk(Vector2(0.08, 0))
    check(scene.point.x > 2.0 and absf(scene.point.y - scene.town.DOCK_Y) < 0.01 and scene.surface_at(scene.point.x, scene.point.z) == "madera", "caminar por la tarima sube a los tablones (x=%.2f, y=%.3f) y suena madera" % [scene.point.x, scene.point.y])
    var dock_x: float = scene.point.x
    for i in 10:
        scene.walk(Vector2(0.08, 0))
    check(absf(scene.point.x - dock_x) < 0.001 and scene.point.x < 3.0, "la tarima termina antes del agua (x=%.2f)" % scene.point.x)
    for i in 50:
        scene.walk(Vector2(-0.08, 0))
    check(scene.point.x < 0.62 and absf(scene.point.y) < 0.01, "se baja de la tarima a la orilla (x=%.2f, y=%.3f)" % [scene.point.x, scene.point.y])
    scene._unhandled_key_input(ev)
    check(not scene.surface_debug_on and not scene.surface_debug_root.visible, "F3 apaga el visor de zonas")
    scene.warp(0)
    check(scene.surface_at(2.0, 47.7) == "madera" and scene.footsteps.surface_name("madera") == "Madera", "consulta directa: tarima del embarcadero es Madera")
    print("== FASE B: ESCENA, PASOS LOCALES Y REMOTOS ==")
    check(scene.footstep_audio != null, "preview crea el reproductor de pasos")
    check(scene.footsteps.warnings.is_empty(), "preview carga la configuracion de pasos sin avisos (%s)" % str(scene.footsteps.warnings))
    check(scene.HERO_ANIMS["walk"][2] < scene.HERO_ANIMS["run"][2], "correr anima mas rapido que caminar (%.0f vs %.0f fps)" % [scene.HERO_ANIMS["walk"][2], scene.HERO_ANIMS["run"][2]])
    check(scene._hero_step_sprite(scene.look_root) != null, "encuentra la capa base de la animacion local")
    check(scene._is_support_frame("walk", 1) and scene._is_support_frame("walk", 3) and not scene._is_support_frame("walk", 0) and not scene._is_support_frame("walk", 2), "fotogramas de apoyo de caminar (1 y 3)")
    check(scene._is_support_frame("run", 1) and scene._is_support_frame("run", 3) and not scene._is_support_frame("run", 0) and not scene._is_support_frame("run", 2), "fotogramas de apoyo de correr (1 y 3)")
    scene.warp(0)
    var idle_before: int = int(scene.footstep_audio.local_played)
    for i in 24:
        await process_frame
    check(int(scene.footstep_audio.local_played) == idle_before, "en reposo no se reproducen pasos")
    scene.warp(0)
    await physics_frame
    var before_walk: int = int(scene.footstep_audio.local_played)
    Input.action_press("ui_right")
    for i in 34:
        await physics_frame
    Input.action_release("ui_right")
    await physics_frame
    check(int(scene.footstep_audio.local_played) > before_walk, "caminar por el Camino Sur genera pasos (%d)" % (int(scene.footstep_audio.local_played) - before_walk))
    check(str(scene.footstep_audio.last_local_sample).begins_with("step_piedra_") and scene.footstep_audio.last_local_surface == "piedra", "paso local en piedra: %s" % str(scene.footstep_audio.last_local_sample))
    check(not scene.footstep_audio.last_local_running, "caminar no usa el refuerzo de correr")
    scene.warp_point(Vector3(10.0, 0.0, 30.0))
    await physics_frame
    var before_grass: int = int(scene.footstep_audio.local_played)
    Input.action_press("ui_right")
    for i in 34:
        await physics_frame
    Input.action_release("ui_right")
    await physics_frame
    check(int(scene.footstep_audio.local_played) > before_grass, "caminar por los campos genera pasos (%d)" % (int(scene.footstep_audio.local_played) - before_grass))
    check(str(scene.footstep_audio.last_local_sample).begins_with("step_hierba_"), "paso local en hierba: %s" % str(scene.footstep_audio.last_local_sample))
    var dead_before: int = int(scene.footstep_audio.local_played)
    scene.combat.set_state(Combat.State.DEAD, 5.0)
    scene.motion = "walk"
    scene._footsteps_observe_local(0.016)
    scene.combat.set_state(Combat.State.DYING, 5.0)
    scene._footsteps_observe_local(0.016)
    scene.combat.set_state(Combat.State.RESPAWNING, 5.0)
    scene._footsteps_observe_local(0.016)
    check(int(scene.footstep_audio.local_played) == dead_before, "muerto, agonizando o reapareciendo no se generan pasos")
    scene.combat.set_state(Combat.State.ALIVE, 0.0)
    scene.pause_open = true
    scene.motion = "walk"
    scene._footsteps_observe_local(0.016)
    scene.pause_open = false
    scene.motion = "idle"
    scene._footsteps_observe_local(0.016)
    check(int(scene.footstep_audio.local_played) == dead_before, "en pausa o en reposo no se generan pasos")
    var remote_before: int = int(scene.footstep_audio.remote_played)
    scene.upsert_remote(2, Vector3(2.0, 0.0, 2.0), 0, "walk", "Remoto", "aventurero|verde|corto|castano|ninguna|ninguna", "ALIVE")
    for i in 40:
        await physics_frame
    check(int(scene.footstep_audio.remote_played) > remote_before, "jugador remoto caminando genera pasos 3D (%d)" % (int(scene.footstep_audio.remote_played) - remote_before))
    check(str(scene.footstep_audio.last_remote_sample).begins_with("step_piedra_"), "paso remoto en la plaza (piedra): %s" % str(scene.footstep_audio.last_remote_sample))
    var r3: AudioStreamPlayer3D = scene.footstep_audio.players_3d[0]
    check(r3.stream != null and r3.bus == "SFX" and absf(r3.max_distance - 15.0) < 0.001, "voz 3D remota: recurso, bus SFX y alcance 15 m")
    check(r3.global_position.distance_to(Vector3(2.0, 0.0, 2.0)) < 0.05, "voz 3D remota en la posicion del remoto (%.2f, %.2f)" % [r3.global_position.x, r3.global_position.z])
    check(r3.pitch_scale >= 0.949 and r3.pitch_scale <= 1.051, "voz 3D remota con tono +-5 %% (%.3f)" % r3.pitch_scale)
    check(scene.audio_listener != null and scene.audio_listener.is_current(), "oyente 3D activo en el jugador (escucha por distancia real, no desde la camara)")
    check(scene.audio_listener != null and scene.audio_listener.global_position.distance_to(scene.point + Vector3(0.0, 1.5, 0.0)) < 0.05, "oyente 3D en la posicion del jugador (%.2f, %.2f, %.2f)" % [scene.audio_listener.global_position.x, scene.audio_listener.global_position.y, scene.audio_listener.global_position.z])
    scene.apply_remote_state(2, "DYING", "", Vector3.ZERO)
    var remote_dead_before: int = int(scene.footstep_audio.remote_played)
    for i in 30:
        await physics_frame
    check(int(scene.footstep_audio.remote_played) == remote_dead_before, "jugador remoto muerto no genera pasos")
    scene.remove_remote(2)
    print("== FASE C: ESCENA, LLUVIA, BARRO, CHARCO, MONTURA Y EQUIPO ==")
    scene.life.set_weather("soleado")
    scene.town.puddle = 0.0
    scene.warp(0)
    check(not scene._weather_wet(), "en soleado el suelo esta seco")
    check(not scene._in_puddle_at(scene.point), "sin lluvia los charcos no estan activos")
    check(not scene._local_mounted() and not scene._local_heavy_gear(), "sin montura ni equipo pesado al inicio")
    scene.life.set_weather("lluvia")
    check(scene._weather_wet(), "con lluvia el suelo esta mojado")
    check(scene.footsteps.surface_at_weather(0.0, 35.0, true) == "barro", "camino de tierra con lluvia: barro")
    scene.town.puddle = 0.0
    scene.warp_point(Vector3(0.0, 0.0, 35.0))
    await physics_frame
    var c_before: int = int(scene.footstep_audio.local_played)
    var c_wet_before: int = int(scene.footstep_audio.wet_played)
    Input.action_press("ui_down")
    for i in 34:
        await physics_frame
    Input.action_release("ui_down")
    await physics_frame
    check(int(scene.footstep_audio.local_played) > c_before, "caminar bajo la lluvia genera pasos (%d)" % (int(scene.footstep_audio.local_played) - c_before))
    check(scene.footstep_audio.last_local_surface == "barro" and str(scene.footstep_audio.last_local_sample).begins_with("step_barro_"), "tierra con lluvia suena a barro: %s" % str(scene.footstep_audio.last_local_sample))
    check(str(scene.footstep_audio.last_wet_sample).begins_with("step_mojado_") and int(scene.footstep_audio.wet_played) > c_wet_before, "la lluvia anade capa de pisada mojada: %s" % str(scene.footstep_audio.last_wet_sample))
    scene.life.set_weather("soleado")
    scene.town.puddle = 0.0
    scene.warp_point(Vector3(0.0, 0.0, 35.0))
    await physics_frame
    var d_before: int = int(scene.footstep_audio.local_played)
    var d_wet_before: int = int(scene.footstep_audio.wet_played)
    Input.action_press("ui_down")
    for i in 34:
        await physics_frame
    Input.action_release("ui_down")
    await physics_frame
    check(int(scene.footstep_audio.local_played) > d_before and scene.footstep_audio.last_local_surface == "tierra" and str(scene.footstep_audio.last_local_sample).begins_with("step_tierra_"), "tierra seca suena a tierra: %s" % str(scene.footstep_audio.last_local_sample))
    check(int(scene.footstep_audio.wet_played) == d_wet_before, "sin lluvia no hay capa mojada")
    scene.life.set_weather("lluvia")
    scene.town.puddle = 1.0
    var sh: Dictionary = {}
    for s in scene.town.puddle_shapes:
        if int(s.get("floor", -1)) == 0:
            sh = s
            break
    check(not sh.is_empty() and scene.town.puddle_shapes.size() == scene.town.puddle_pts.size(), "town guarda la forma de sus charcos (%d)" % scene.town.puddle_shapes.size())
    if not sh.is_empty():
        var pc: Vector2 = sh["pos"]
        var py: float = float(sh["y"])
        scene.warp_point(Vector3(pc.x, py, pc.y))
        check(scene._in_puddle_at(scene.point), "puddle_at detecta el charco del clima en su centro")
        check(not scene.town.puddle_at(pc.x + 40.0, pc.y + 40.0, py), "puddle_at no detecta un punto lejano")
        scene.town.puddle = 0.0
        check(not scene._in_puddle_at(scene.point), "charco sin mojar (puddle bajo) no suena a charco")
        scene.town.puddle = 1.0
        var pr: Dictionary = scene._footstep_emit_local(false)
        check(str(pr.get("sample", "")).begins_with("step_charco_") and (pr.get("layers", []) as Array).has("puddle"), "pisar un charco con lluvia suena a chapoteo: %s" % str(pr.get("sample", "")))
        check(not (pr.get("layers", []) as Array).has("wet"), "el chapoteo del charco no apila la capa mojada")
    scene.town.puddle = 0.0
    scene.life.set_weather("soleado")
    scene.warp(0)
    scene.look["mount"] = "caballo"
    scene.rebuild_look()
    check(scene._local_mounted(), "montura detectada en el aspecto local")
    var hb: int = int(scene.footstep_audio.hoof_played)
    var hr: Dictionary = scene._footstep_emit_local(false)
    check(str(hr.get("sample", "")).begins_with("step_casco_"), "con montura los pasos son cascos: %s" % str(hr.get("sample", "")))
    scene.footstep_audio._process(0.2)
    check(int(scene.footstep_audio.hoof_played) >= hb + 2, "cascos con su cadencia: 2 golpes por apoyo (%d)" % (int(scene.footstep_audio.hoof_played) - hb))
    scene.look["mount"] = "ninguna"
    scene.rebuild_look()
    check(not scene._local_mounted(), "sin montura vuelve a pasos normales")
    var hg_before: int = int(scene.footstep_audio.jingle_played)
    check(not scene._local_heavy_gear(), "sin equipo pesado no hay tintineo")
    scene.combat.equipped["armadura"] = "coraza_placas"
    check(scene._local_heavy_gear(), "coraza de placas cuenta como equipo pesado")
    scene.footstep_audio.jingle_cd = 0.0
    var wres: Dictionary = scene._footstep_emit_local(false)
    check(int(scene.footstep_audio.jingle_played) == hg_before and not wres.has("jingle_sample"), "equipo pesado caminando no tintinea")
    scene.footstep_audio.jingle_cd = 0.0
    var rres: Dictionary = scene._footstep_emit_local(true)
    check(int(scene.footstep_audio.jingle_played) == hg_before + 1 and str(rres.get("jingle_sample", "")).begins_with("step_tintineo_"), "equipo pesado corriendo tintinea suavemente: %s" % str(rres.get("jingle_sample", "")))
    scene.combat.equipped["armadura"] = "ropa_viaje"
    check(not scene._local_heavy_gear(), "ropa de viaje no es equipo pesado")
    scene.peer_vitals[77] = {"equipped": {"armadura": "coraza_placas"}}
    check(scene._remote_heavy_gear(77), "el equipo pesado remoto se deriva del equipamiento recibido del cliente")
    scene.peer_vitals[77]["equipped"] = {"armadura": "ropa_viaje"}
    check(not scene._remote_heavy_gear(77), "ropa de viaje remota no es equipo pesado")
    scene.peer_vitals.erase(77)
    scene.life.set_weather("lluvia")
    scene.town.puddle = 0.0
    var rw_before: int = int(scene.footstep_audio.remote_played)
    var rw_wet_before: int = int(scene.footstep_audio.wet_played)
    scene.upsert_remote(3, Vector3(2.0, 0.0, 2.0), 0, "walk", "RemotoLluvia", "aventurero|verde|corto|castano|ninguna|ninguna", "ALIVE")
    for i in 40:
        await physics_frame
    check(int(scene.footstep_audio.remote_played) > rw_before, "jugador remoto camina bajo la lluvia (%d pasos)" % (int(scene.footstep_audio.remote_played) - rw_before))
    check(scene.footstep_audio.last_remote_wet and int(scene.footstep_audio.wet_played) > rw_wet_before and str(scene.footstep_audio.last_wet_sample).begins_with("step_mojado_"), "remoto: capa mojada con el clima sincronizado")
    scene.remove_remote(3)
    var rm_before: int = int(scene.footstep_audio.hoof_played)
    scene.upsert_remote(4, Vector3(2.0, 0.0, 2.0), 0, "walk", "RemotoMontura", "aventurero|verde|corto|castano|ninguna|caballo", "ALIVE")
    for i in 40:
        await physics_frame
    check(int(scene.footstep_audio.hoof_played) > rm_before and scene.footstep_audio.last_remote_mounted, "remoto con montura (aspecto sincronizado) suena a cascos")
    scene.remove_remote(4)
    scene.upsert_remote(5, Vector3(2.0, 0.0, 2.0), 0, "run", "RemotoPesado", "aventurero|verde|corto|castano|ninguna|ninguna", "ALIVE", true)
    var rj_before: int = int(scene.footstep_audio.remote_jingle_played)
    for i in 40:
        await physics_frame
    check(bool(scene.remote_actors.get(5, {}).get("heavy", false)), "upsert_remote guarda la marca de equipo pesado")
    check(int(scene.footstep_audio.remote_jingle_played) > rj_before and scene.footstep_audio.last_remote_heavy and str(scene.footstep_audio.last_remote_jingle_sample).begins_with("step_tintineo_"), "remoto con equipo pesado (marca sincronizada) tintinea al correr: %s" % str(scene.footstep_audio.last_remote_jingle_sample))
    scene.remove_remote(5)
    scene.life.set_weather("soleado")
    scene.life.apply_server_state([12.0, 1, "tormenta", "tormenta", 0])
    scene.life.advance_weather(4.0)
    check(scene._weather_wet(), "estado de tormenta aplicado por apply_server_state moja el suelo sin RPC nuevas")
    scene.life.set_weather("soleado")
    await run_phase_d_scene(scene)
    scene.queue_free()
    await process_frame


func run_phase_d_scene(scene) -> void:
    print("== FASE D: ESCENA, ARMAS, VENTANAS, GUARDADO, CAMPANARIO, GRUNIDOS Y AMBAR ==")
    check(scene.sfx_cues != null and scene.sfx_cues.warnings.is_empty(), "preview crea el catalogo de efectos sin avisos")
    check(scene.life.sfx_cues == scene.sfx_cues, "life comparte el catalogo de efectos")
    # Ataque por arma local
    scene.combat.equipped["mano_derecha"] = "espada_hierro"
    scene.combat.atk_cd = 0.0
    scene.sfx._last_played.clear()
    scene.do_attack()
    check(str(scene.sfx.last_played_name) == "ataque_espada_hierro", "atacar con espada de hierro suena a su WAV propio: %s" % str(scene.sfx.last_played_name))
    check(scene._impact_cue_for(scene.local_actor_id()) == "impacto_arma", "espada: impacto fisico (impacto_arma)")
    scene.combat.equipped["mano_derecha"] = "baston_arcano"
    scene.combat.atk_cd = 0.0
    scene.sfx._last_played.clear()
    scene.do_attack()
    check(str(scene.sfx.last_played_name) == "ataque_baston_arcano", "atacar con baston arcano suena a su sonido: %s" % str(scene.sfx.last_played_name))
    check(scene._impact_cue_for(scene.local_actor_id()) == "impacto_magico", "baston arcano local: impacto magico")
    scene.combat.equipped["mano_derecha"] = "mazo"
    scene.combat.atk_cd = 0.0
    scene.sfx._last_played.clear()
    scene.do_attack()
    check(str(scene.sfx.last_played_name) == "ataque_mazo", "atacar con mazo suena a su sonido: %s" % str(scene.sfx.last_played_name))
    check(scene._impact_cue_for(scene.local_actor_id()) == "impacto_mazo", "mazo local: impacto contundente propio")
    check(scene._impact_cue_for(999) == "impacto_arma", "impacto de atacante remoto: impacto por defecto (impacto_arma)")
    scene.combat.equipped["mano_derecha"] = "espada_hierro"
    scene.combat.atk_cd = 0.0
    # Ventanas: abrir/cerrar (inventario E)
    scene.warp(0)
    await process_frame
    scene.sfx._last_played.clear()
    scene.toggle_window("equipo")
    check(scene.win.visible and str(scene.sfx.last_played_name) == "ventana_abrir", "abrir ventana suena a ventana_abrir: %s" % str(scene.sfx.last_played_name))
    scene.sfx._last_played.clear()
    scene.toggle_window("equipo")
    check(not scene.win.visible and str(scene.sfx.last_played_name) == "ventana_cerrar", "cerrar ventana suena a ventana_cerrar: %s" % str(scene.sfx.last_played_name))
    # Equipo: tecla 4 (mano derecha) con la ventana abierta
    scene.toggle_window("equipo")
    scene.sfx._last_played.clear()
    var key := InputEventKey.new()
    key.keycode = KEY_4
    key.pressed = true
    scene._unhandled_key_input(key)
    check(str(scene.sfx.last_played_name) == "equipar", "cambiar de equipo con 1-8 suena a equipar: %s" % str(scene.sfx.last_played_name))
    scene.toggle_window("equipo")
    # Cierre con Escape
    scene.toggle_window("equipo")
    scene.sfx._last_played.clear()
    var esc := InputEventKey.new()
    esc.keycode = KEY_ESCAPE
    esc.pressed = true
    scene._unhandled_key_input(esc)
    check(not scene.win.visible and str(scene.sfx.last_played_name) == "ventana_cerrar", "Esc cierra la ventana con ventana_cerrar: %s" % str(scene.sfx.last_played_name))
    # Guardado: save_now(true) anuncia; save_now() silencioso
    scene.sfx._last_played.clear()
    var calls0: int = int(scene.sfx.play_calls)
    SaveGame.disabled = false
    scene.save_env_off = false
    scene.save_profile_name = "test_fase_d_%d" % Time.get_ticks_msec()
    var saved: bool = scene.save_now(false)
    var silent_ok: bool = int(scene.sfx.play_calls) == calls0
    scene.sfx._last_played.clear()
    var saved2: bool = scene.save_now(true)
    check(saved and saved2 and silent_ok, "save_now guarda en el perfil temporal (autoguardado silencioso)")
    check(str(scene.sfx.last_played_name) == "guardar", "guardado anunciado suena a guardar: %s" % str(scene.sfx.last_played_name))
    SaveGame.disabled = true
    scene.save_env_off = true
    # Monedas
    scene.sfx._last_played.clear()
    scene.cue_play("monedas_pagar")
    check(str(scene.sfx.last_played_name) == "monedas_pagar", "pagar suena a monedas_pagar: %s" % str(scene.sfx.last_played_name))
    scene.sfx._last_played.clear()
    scene.cue_play("monedas_recibir")
    check(str(scene.sfx.last_played_name) == "aureus", "recibir monedas reutiliza aureus: %s" % str(scene.sfx.last_played_name))
    # Campanario: campanada al amanecer cerca de la torre, una vez por dia
    scene.warp_point(Vector3(0.0, 1.8, -15.0))
    scene.life.set_time(6.05)
    scene.life.day = 7
    scene.last_bell_day = -1
    scene.sfx._last_played.clear()
    var bc0: int = int(scene.sfx.play_calls)
    scene._bell_tick()
    check(int(scene.sfx.play_calls) == bc0 + 1 and str(scene.sfx.last_played_name) == "campanario", "campanario: campanada al amanecer cerca de la torre (%s)" % str(scene.sfx.last_played_name))
    scene.sfx._last_played.clear()
    scene._bell_tick()
    check(int(scene.sfx.play_calls) == bc0 + 1, "campanario: no repite la campanada el mismo dia")
    scene.life.set_time(12.0)
    scene.life.day = 8
    scene.last_bell_day = -1
    scene._bell_tick()
    check(int(scene.sfx.play_calls) == bc0 + 1, "campanario: a mediodia no suena")
    scene.warp_point(Vector3(30.0, 0.0, 60.0))
    scene.life.set_time(6.1)
    scene.life.day = 9
    scene.last_bell_day = -1
    scene._bell_tick()
    check(int(scene.sfx.play_calls) == bc0 + 1, "campanario: demasiado lejos (>60 m) no suena")
    scene.life.set_time(8.0)
    scene.warp(0)
    # Gruñidos de criaturas
    var wolf: Dictionary = {}
    for c in scene.life.creatures:
        if str(c.get("kind", "")) == "lobo" and bool(c.get("alive", false)):
            wolf = c
            break
    check(not wolf.is_empty(), "hay un lobo vivo para probar el gruñido")
    if not wolf.is_empty():
        scene.sfx._last_played.clear()
        scene.life._creature_growl(wolf)
        check(str(scene.sfx.last_played_name) == "grunido_lobo", "gruñido de lobo suena a su sonido: %s" % str(scene.sfx.last_played_name))
        var snap1: Array = scene.life.creature_snapshot()
        for e in snap1:
            if e is Array and e.size() >= 8:
                e[5] = false
                if str(e[3]) != "DYING" and str(e[3]) != "DEAD":
                    e[3] = "IDLE"
                    e[6] = "idle"
        scene.life.apply_creature_snapshot(snap1)
        scene.life.update_creatures_remote(0.0)
        scene.sfx._last_played.clear()
        var snap2: Array = scene.life.creature_snapshot()
        var target_id: String = str(wolf.get("id", ""))
        for e in snap2:
            if e is Array and e.size() >= 8:
                e[5] = str(e[0]) == target_id
                if str(e[0]) == target_id:
                    e[3] = "WALK"
                    e[6] = "run"
        scene.life.apply_creature_snapshot(snap2)
        scene.life.update_creatures_remote(0.0)
        check(str(scene.sfx.last_played_name) == "grunido_lobo", "criatura remota al pasar a aggro gruñe (%s)" % str(scene.sfx.last_played_name))
    # Ambar: sonido periodico en el fondo del menu
    scene.sfx._last_played.clear()
    scene.menu_mode = true
    scene.amber_growl_t = 0.01
    var before_amber: int = int(scene.sfx.play_calls)
    scene._menu_background_tick(0.05)
    check(int(scene.sfx.play_calls) == before_amber + 1 and str(scene.sfx.last_played_name) == "grunido_ambar", "Ambar gruñe en el menu: %s" % str(scene.sfx.last_played_name))
    check(float(scene.amber_growl_t) >= 6.0, "Ambar espera varios segundos antes de repetir (%.1f s)" % float(scene.amber_growl_t))
    scene.menu_mode = false
    scene.amber_growl_t = 0.0
