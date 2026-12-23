extends SceneTree
# Verificacion real en ventana (sin --headless): carga preview.tscn, deja correr el
# AudioManager ~6 s y comprueba que cada proceso oye lo suyo segun su hora/clima.
# Uso:
#   AETHERION_NO_SAVE=1 SHOT_TIME=22 SHOT_WEATHER=tormenta \
#     LIVE_EXPECT_THEME=valdoria_noche LIVE_EXPECT_LAYERS=clima_tormenta \
#     LIVE_EXPECT_AMB=lluvia_charcos,lluvia_gotas,valdoria_voces \
#     Godot --path game --script res://_live_audio_check.gd
# Variables LIVE_EXPECT_LAYERS y LIVE_EXPECT_AMB: lista separada por comas (vacia = ninguna).

var fails := 0
var checks := 0


func check(cond: bool, nm: String) -> void:
    checks += 1
    if cond:
        print("PASS ", nm)
    else:
        fails += 1
        print("FAIL ", nm)


func split_csv(s: String) -> Array:
    var out: Array = []
    for part in s.split(",", false):
        var t := part.strip_edges()
        if t != "":
            out.append(t)
    out.sort()
    return out


func _initialize() -> void:
    await process_frame
    var scene = load("res://preview.tscn").instantiate()
    root.add_child(scene)
    for i in 8:
        await process_frame
    await create_timer(6.0).timeout
    var am = root.get_node_or_null("AudioManager")
    check(am != null, "AudioManager presente")
    if am == null:
        print("LIVE_AUDIO_RESULT checks=%d fails=%d" % [checks, fails])
        quit(1)
        return
    var life = scene.life
    var ctx: Dictionary = scene.audio_context()
    var base_playing := false
    if am._cur_slot >= 0 and am._cur_slot < am._slots.size():
        var bp = am._slots[am._cur_slot].get("player", null)
        base_playing = bp != null and bp.playing
    var layers_db := {}
    var layers_playing := {}
    for s in am._layer_slots:
        if bool(s["active"]) and not bool(s["stopping"]):
            var lp = s.get("player", null)
            layers_db[str(s["id"])] = float(lp.volume_db) if lp != null else -999.0
            layers_playing[str(s["id"])] = lp != null and lp.playing
    var amb_db := {}
    var amb_playing := {}
    for e in am._amb_loops:
        if bool(e["active"]) and not bool(e["stopping"]):
            var ap = e.get("player", null)
            amb_db[str(e["id"])] = float(ap.volume_db) if ap != null else -999.0
            amb_playing[str(e["id"])] = ap != null and ap.playing
    var src_playing := {}
    for src in am._amb_sources:
        var p3 = src.get("player", null)
        src_playing[str(src["id"])] = p3 != null and p3.playing
    var music_idx := AudioServer.get_bus_index("Music")
    var amb_idx := AudioServer.get_bus_index("Ambience")
    var report := {
        "hour": float(life.hour),
        "weather": str(life.weather_now),
        "point": [scene.point.x, scene.point.z],
        "ctx": ctx,
        "theme": am.current_id(),
        "theme_db": am.current_db(),
        "theme_len": am.current_length(),
        "base_playing": base_playing,
        "layers": am.active_layer_ids(),
        "layers_db": layers_db,
        "layers_playing": layers_playing,
        "amb": am.active_ambience_ids(),
        "amb_db": amb_db,
        "amb_playing": amb_playing,
        "sources": am.active_source_ids(),
        "sources_playing": src_playing,
        "thunder_count": am.thunder_count,
        "audio_driver": AudioServer.get_driver_name(),
        "peak_music_db": AudioServer.get_bus_peak_volume_left_db(music_idx, 0) if music_idx >= 0 else -999.0,
        "peak_amb_db": AudioServer.get_bus_peak_volume_left_db(amb_idx, 0) if amb_idx >= 0 else -999.0,
    }
    print("LIVE_AUDIO ", JSON.stringify(report))
    check(am.preview == scene, "AudioManager sigue el contexto de esta ventana (attach_preview)")
    var exp_theme := OS.get_environment("LIVE_EXPECT_THEME")
    if exp_theme != "":
        check(am.current_id() == exp_theme, "tema actual %s (esperado %s)" % [am.current_id(), exp_theme])
        check(base_playing, "reproductor del tema base activo")
        check(am.current_db() > -30.0, "tema base audible tras 6 s (%.1f dB)" % am.current_db())
    var exp_layers := split_csv(OS.get_environment("LIVE_EXPECT_LAYERS"))
    if OS.get_environment("LIVE_EXPECT_LAYERS") != "" or exp_layers.is_empty():
        var got_layers: Array = am.active_layer_ids()
        got_layers.sort()
        check(got_layers == exp_layers, "capas activas %s (esperado %s)" % [str(got_layers), str(exp_layers)])
        for lid in got_layers:
            check(bool(layers_playing.get(lid, false)), "capa '%s' reproduciendo" % lid)
            check(float(layers_db.get(lid, -999.0)) > -20.0, "capa '%s' audible (%.1f dB)" % [lid, float(layers_db.get(lid, -999.0))])
    var exp_amb_raw := OS.get_environment("LIVE_EXPECT_AMB")
    if exp_amb_raw != "" or OS.get_environment("LIVE_EXPECT_THEME") != "":
        var exp_amb := split_csv(exp_amb_raw)
        var got_amb: Array = am.active_ambience_ids()
        got_amb.sort()
        check(got_amb == exp_amb, "ambientes activos %s (esperado %s)" % [str(got_amb), str(exp_amb)])
        for aid in got_amb:
            check(bool(amb_playing.get(aid, false)), "ambiente '%s' reproduciendo" % aid)
            check(float(amb_db.get(aid, -999.0)) > -30.0, "ambiente '%s' audible (%.1f dB)" % [aid, float(amb_db.get(aid, -999.0))])
        var got_src: Array = am.active_source_ids()
        got_src.sort()
        check(got_src == ["fuente", "herreria", "molino"], "fuentes 3D activas %s" % str(got_src))
        for sid in got_src:
            check(bool(src_playing.get(sid, false)), "fuente 3D '%s' reproduciendo" % sid)
    print("LIVE_AUDIO_RESULT checks=%d fails=%d" % [checks, fails])
    quit(0 if fails == 0 else 1)
