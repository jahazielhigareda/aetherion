extends SceneTree
# Pruebas del gestor de efectos pixelfx (Fases B, C y D):
# lectura del JSON, fotogramas y duraciones, reproducción única y en bucle,
# reserva de instancias, efecto en un nodo que se elimina, archivo ausente, mezcla
# y las 7 variantes de color de los Primordiales.
# Ejecutar: copiar a game/_test_fx.gd y lanzar con --headless --path game --script res://_test_fx.gd

const GameData = preload("res://game_data.gd")
const FxSheet = preload("res://fx_sheet.gd")

var fails := 0
var checks := 0

func check(cond: bool, nm: String) -> void:
	checks += 1
	if cond:
		print("PASS ", nm)
	else:
		fails += 1
		print("FAIL ", nm)

func near(a: float, b: float, eps: float = 0.002) -> bool:
	return absf(a - b) <= eps

func vec_near(a: Vector3, b: Vector3, eps: float = 0.004) -> bool:
	return absf(a.x - b.x) <= eps and absf(a.y - b.y) <= eps and absf(a.z - b.z) <= eps

func _initialize() -> void:
	print("== PRUEBAS FX ==")
	var fm = root.get_node_or_null("FxManager")
	check(fm != null and fm.has_method("play_at"), "autoload FxManager presente")
	if fm == null:
		print("RESUMEN FX checks=%d fails=%d" % [checks, fails])
		quit(1)
		return
	fm.reload()
	fm.clear()
	await process_frame

	# ---------- 1. Configuración en data.json ----------
	var cfg: Dictionary = GameData.fx()
	var ids := ["click_wave", "click_rune", "double_slash", "hit_spark", "crit_hit", "coin_spin", "chest_open", "collect_burst", "poof", "disintegrate", "respawn_beam", "brazier"]
	var all_ids := true
	for eid in ids:
		if not cfg.has(eid):
			all_ids = false
	check(all_ids, "data.json -> fx define los 12 efectos del paquete")
	var c_hit: Dictionary = cfg.get("hit_spark", {})
	check(str(c_hit.get("file", "")) == "res://assets/fx/pixelfx/impacts/hit-spark/hit-spark.json", "hit_spark.file en data.json")
	check(near(float(c_hit.get("scale", 0.0)), 0.010) and near(float(c_hit.get("height", 1.0)), 0.0), "hit_spark escala y altura en data.json")
	check(str(c_hit.get("blend", "")) == "add" and near(float(c_hit.get("duration", 0.0)), 0.45), "hit_spark mezcla aditiva y duración 0.45")
	check(str(cfg.get("double_slash", {}).get("blend", "")) == "add" and str(cfg.get("crit_hit", {}).get("blend", "")) == "add", "tajos y crítico con mezcla aditiva")
	check(str(cfg.get("coin_spin", {}).get("blend", "")) == "mix" and str(cfg.get("chest_open", {}).get("blend", "")) == "mix", "moneda y cofre con mezcla normal")
	check(str(cfg.get("poof", {}).get("blend", "")) == "mix" and str(cfg.get("brazier", {}).get("blend", "")) == "mix", "humo y brasero con mezcla normal")
	check(str(cfg.get("disintegrate", {}).get("blend", "")) == "add" and str(cfg.get("respawn_beam", {}).get("blend", "")) == "add", "disolución y rayo con mezcla aditiva")
	check(str(cfg.get("respawn_beam", {}).get("file", "")) == "res://assets/fx/pixelfx/holy/holy-pillar/holy-pillar.json", "respawn_beam apunta a holy-pillar")
	check(bool(cfg.get("click_rune", {}).get("top", false)) and bool(cfg.get("click_wave", {}).get("top", false)), "click_wave y click_rune sin prueba de profundidad (top)")
	var c_wave: Dictionary = cfg.get("click_wave", {})
	check(near(float(c_wave.get("scale", 0.0)), 0.006) and near(float(c_wave.get("duration", 0.0)), 0.45), "click_wave escala 0.006 y duración 0.45 (aviso simple)")
	check(near(fm.playback_duration("collect_burst"), 1.35), "playback_duration usa la duración de data.json")

	# ---------- 2. Cargador de hojas ----------
	var sh_hit = FxSheet.new()
	check(sh_hit.load_json("res://assets/fx/pixelfx/impacts/hit-spark/hit-spark.json"), "carga hit-spark.json")
	check(sh_hit.valid and sh_hit.texture != null, "hit-spark válido con textura")
	check(sh_hit.frame_count == 16 and sh_hit.frames.size() == 16, "hit-spark 16 fotogramas")
	check(sh_hit.columns == 4 and sh_hit.rows == 4 and sh_hit.frame_size == Vector2i(136, 80), "hit-spark 4x4 columnas y 136x80")
	check(sh_hit.pivot == Vector2(44, 64), "hit-spark pivote (44,64)")
	check(near(sh_hit.fps, 30.0) and not sh_hit.loop, "hit-spark fps 30 sin bucle")
	check(sh_hit.frame_rect(0) == Rect2(0, 0, 136, 80), "fotograma 0 en (0,0)")
	check(sh_hit.frame_rect(5) == Rect2(136, 80, 136, 80), "fotograma 5 en (136,80)")
	check(near(sh_hit.frame_duration(0), 0.033, 0.0005), "duración de fotograma 33 ms")
	check(near(sh_hit.total_duration, 0.528, 0.001), "duración total de hit-spark 0.528 s")
	check(sh_hit.frame_index_at(0.0) == 0 and sh_hit.frame_index_at(0.10) == 3 and sh_hit.frame_index_at(0.50) == 15, "frame_index_at avanza por duraciones")
	var sh_coin = FxSheet.new()
	check(sh_coin.load_json("res://assets/fx/pixelfx/pickups/coin-spin/coin-spin.json"), "carga coin-spin.json")
	check(sh_coin.frame_count == 48 and sh_coin.columns == 7 and sh_coin.rows == 7 and sh_coin.loop, "coin-spin 48 fotogramas, 7x7, en bucle")
	check(sh_coin.frame_size == Vector2i(56, 56) and sh_coin.pivot == Vector2(28, 48), "coin-spin 56x56 y pivote (28,48)")
	check(near(sh_coin.total_duration, 1.584, 0.002), "duración total de coin-spin 1.584 s")
	var sh_rune = FxSheet.new()
	check(sh_rune.load_json("res://assets/fx/pixelfx/arcane/rune-circle/rune-circle.json"), "carga rune-circle.json")
	check(sh_rune.frame_count == 120 and sh_rune.columns == 10 and sh_rune.rows == 12 and sh_rune.loop, "rune-circle 120 fotogramas, 10 columnas, en bucle")
	check(sh_rune.frame_size == Vector2i(136, 100) and sh_rune.pivot == Vector2(68, 80), "rune-circle 136x100 y pivote (68,80)")
	check(sh_rune.frame_rect(11) == Rect2(136, 100, 136, 100), "rune-circle fotograma 11 en (136,100)")
	check(near(sh_rune.total_duration, 3.96, 0.004), "duración total de rune-circle 3.96 s")
	var sh_chest = FxSheet.new()
	check(sh_chest.load_json("res://assets/fx/pixelfx/pickups/chest-open/chest-open.json"), "carga chest-open.json")
	check(sh_chest.frame_count == 139 and sh_chest.columns == 10 and sh_chest.rows == 14 and not sh_chest.loop, "chest-open 139 fotogramas, 10 columnas, sin bucle")
	check(sh_chest.frame_size == Vector2i(176, 112) and sh_chest.pivot == Vector2(88, 96), "chest-open 176x112 y pivote (88,96)")
	check(near(sh_chest.total_duration, 4.587, 0.004), "duración total de chest-open 4.587 s")
	var sh_fire = FxSheet.new()
	check(sh_fire.load_json("res://assets/fx/pixelfx/fire/brazier/brazier.json"), "carga brazier.json")
	check(sh_fire.frame_count == 90 and sh_fire.columns == 11 and sh_fire.rows == 9 and sh_fire.loop, "brazier 90 fotogramas, 11 columnas, en bucle")
	check(sh_fire.frame_size == Vector2i(112, 148) and sh_fire.pivot == Vector2(56, 136), "brazier 112x148 y pivote (56,136)")
	check(near(sh_fire.total_duration, 2.97, 0.004), "duración total de brazier 2.97 s")
	check(fm.sheet_for("hit_spark") != null and fm.sheet_for("hit_spark") == fm.sheet_for("hit_spark"), "hoja cacheada en FxManager")
	check(fm.sheet_for("no_existe") == null, "sheet_for de id desconocido devuelve null")

	# ---------- 3. Punto del mundo, mezcla aditiva y sin luz ----------
	fm.clear()
	await process_frame
	var st0: Dictionary = fm.stats()
	var fx = fm.play_at("hit_spark", Vector3(0, 1, 22))
	check(fx != null and fx is Sprite3D, "play_at devuelve Sprite3D")
	var s3: Sprite3D = fx
	check(s3.visible and s3.is_inside_tree() and s3.get_parent() == fm._world_root, "instancia visible bajo WorldFx")
	check(s3.hframes == 4 and s3.vframes == 4 and s3.frame == 0, "billboard con 4x4 fotogramas")
	check(near(s3.pixel_size, 0.010) and vec_near(s3.position, Vector3(0.24, 1.24, 22.0)), "escala 0.010 y pivote en (0,1,22)")
	check(s3.billboard == BaseMaterial3D.BILLBOARD_ENABLED and near(s3.rotation.x, 0.0), "billboard de cara a la cámara")
	check(s3.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and not s3.shaded, "sin sombra y sin sombreado")
	var mat = s3.material_override
	check(mat is StandardMaterial3D, "hit_spark usa material propio")
	if mat is StandardMaterial3D:
		var m: StandardMaterial3D = mat
		check(m.blend_mode == BaseMaterial3D.BLEND_MODE_ADD, "mezcla aditiva (BLEND_MODE_ADD)")
		check(m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED, "sin iluminación del entorno (UNSHADED)")
		check(m.billboard_mode == BaseMaterial3D.BILLBOARD_ENABLED and m.billboard_keep_scale, "material aditivo con billboard")
		check(m.albedo_texture == sh_hit.texture and m.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST, "textura de la hoja y filtro NEAREST")
		check(not m.no_depth_test, "hit_spark con prueba de profundidad")
	check(fm.active_count() == 1 and int(fm.stats()["created3d"]) == int(st0["created3d"]) + 1, "1 efecto activo y 1 nodo creado")

	# ---------- 4. Reproducción única y reserva de instancias ----------
	check(fm.stop(fx), "stop devuelve la instancia a la reserva")
	check(fm.active_count() == 0 and not s3.visible, "instancia oculta tras stop")
	var st1: Dictionary = fm.stats()
	var fx2 = fm.play_at("hit_spark", Vector3(0, 1, 22), {"duration": 0.30})
	check(fx2 == fx and int(fm.stats()["created3d"]) == int(st1["created3d"]), "reutiliza el nodo de la reserva sin crear otro")
	var f_mid := 0
	for _i in 12:
		await create_timer(0.03).timeout
		f_mid = (fx2 as Sprite3D).frame
		if f_mid > 0:
			break
	check(f_mid > 0, "los fotogramas avanzan (%d fotograma tras esperar)" % f_mid)
	await create_timer(0.35).timeout
	check(fm.active_count() == 0 and not (fx2 as Sprite3D).visible, "efecto único termina solo y se oculta")
	check(int(fm.stats()["free3d"]) >= 1, "vuelve a la reserva al terminar")
	# Duración por defecto de data.json (0.45 s)
	var fx3 = fm.play_at("hit_spark", Vector3(0, 1, 22))
	await create_timer(0.2).timeout
	check(fm.active_count() == 1, "hit_spark sigue activo a los 0.2 s")
	await create_timer(0.42).timeout
	check(fm.active_count() == 0, "hit_spark termina tras 0.45 s")

	# ---------- 5. Bucle ----------
	var lp = fm.play_at("coin_spin", Vector3(-1, 0, 22))
	check(lp != null and (lp as Sprite3D).material_override == null, "coin_spin con mezcla normal (sin material aditivo)")
	await create_timer(0.09).timeout
	var lf1: int = (lp as Sprite3D).frame
	await create_timer(0.22).timeout
	var lf2: int = (lp as Sprite3D).frame
	check(fm.active_count() == 1 and lf1 != lf2, "bucle de la hoja: sigue activo y cambia de fotograma")
	await create_timer(1.6).timeout
	check(fm.active_count() == 1, "en bucle sigue activo tras 1.6 s")
	check(fm.stop(lp) and fm.active_count() == 0, "stop detiene el bucle")
	var lp2 = fm.play_at("coin_spin", Vector3(-1, 0, 22), {"loop": false, "duration": 0.12})
	check(lp2 != null, "coin_spin con loop=false")
	await create_timer(0.24).timeout
	check(fm.active_count() == 0, "loop=false termina solo")
	var lb = fm.play_at("hit_spark", Vector3(0, 1, 22), {"loop": true, "duration": 0.15})
	await create_timer(0.4).timeout
	check(lb != null and fm.active_count() == 1, "hit_spark en bucle forzado sigue activo")
	fm.stop(lb)
	var br = fm.play_at("brazier", Vector3(2, 0, 22))
	check(br != null and (br as Sprite3D).frame == 0, "brazier en bucle por la hoja")
	await create_timer(0.2).timeout
	check(br != null and fm.stop(br) and fm.active_count() == 0, "brazier sigue activo y se puede detener")

	# ---------- 6. Plano en el suelo y sin profundidad ----------
	var fl = fm.play_at("brazier", Vector3(1, 0, 22), {"space": "floor", "duration": 0.15})
	var fs: Sprite3D = fl
	check(fl != null and fs.billboard == BaseMaterial3D.BILLBOARD_DISABLED and near(fs.rotation.x, PI * 0.5), "space=floor: sin billboard y tumbado en el suelo")
	check(vec_near(fs.position, Vector3(1.0, 0.02, 22.744)) and near(fs.pixel_size, 0.012), "centro en el suelo con pivote (56,136)")
	check(fs.material_override == null, "brazier en el suelo con mezcla normal")
	check(fs.no_depth_test and fs.double_sided, "plano en el suelo sin prueba de profundidad y visible por ambas caras")
	fm.stop(fl)
	var fl2 = fm.play_at("coin_spin", Vector3(1, 0, 22), {"space": "floor", "blend": "mix", "duration": 0.15})
	check(fl2 != null and (fl2 as Sprite3D).billboard == BaseMaterial3D.BILLBOARD_DISABLED and (fl2 as Sprite3D).material_override == null, "plano en el suelo con mezcla normal")
	check(vec_near((fl2 as Sprite3D).position, Vector3(1.0, 0.02, 22.32)), "coin_spin en el suelo con pivote (28,48)")
	fm.stop(fl2)
	var cw = fm.play_at("click_wave", Vector3(0, 0, 22), {"duration": 0.15})
	check(cw != null and near((cw as Sprite3D).pixel_size, 0.006) and vec_near((cw as Sprite3D).position, Vector3(0.0, 0.024, 22.0)), "click_wave escala 0.006 y pivote en (68,30)")
	check(cw != null and (cw as Sprite3D).material_override is StandardMaterial3D and ((cw as Sprite3D).material_override as StandardMaterial3D).blend_mode == BaseMaterial3D.BLEND_MODE_ADD, "click_wave aditivo con billboard")
	fm.stop(cw)
	var rn = fm.play_at("click_rune", Vector3(0, 0, 22), {"duration": 0.15})
	check(rn != null and near((rn as Sprite3D).pixel_size, 0.008) and vec_near((rn as Sprite3D).position, Vector3(0.0, 0.24, 22.0)), "click_rune escala 0.008 y pivote (68,80)")
	check(rn != null and (rn as Sprite3D).no_depth_test and (rn as Sprite3D).material_override is StandardMaterial3D and ((rn as Sprite3D).material_override as StandardMaterial3D).no_depth_test, "click_rune top=true sin prueba de profundidad")
	check(rn != null and (rn as Sprite3D).material_override is StandardMaterial3D and ((rn as Sprite3D).material_override as StandardMaterial3D).billboard_mode == BaseMaterial3D.BILLBOARD_ENABLED, "click_rune aditivo con billboard")
	fm.stop(rn)

	# ---------- 7. Efecto en un nodo que se elimina ----------
	var dummy := Node3D.new()
	dummy.name = "DummyFx"
	dummy.position = Vector3(3, 0, 22)
	root.add_child(dummy)
	var fol = fm.play_on("hit_spark", dummy, {"offset": Vector3(0, 1, 0), "duration": 0.4})
	check(fol != null and vec_near((fol as Sprite3D).position, Vector3(3.24, 1.24, 22.0)), "play_on coloca el efecto sobre el nodo con offset")
	dummy.position = Vector3(5, 0, 25)
	await process_frame
	await process_frame
	check(vec_near((fol as Sprite3D).position, Vector3(5.24, 1.24, 25.0)), "play_on sigue al nodo al moverse")
	dummy.queue_free()
	await process_frame
	await create_timer(0.05).timeout
	check(is_instance_valid(fol) and (fol as Sprite3D).visible, "al eliminar el nodo el efecto sigue sin errores")
	await create_timer(0.5).timeout
	check(fm.active_count() == 0, "el efecto del nodo eliminado termina y vuelve a la reserva")
	check(fm.play_on("hit_spark", null) == null, "play_on con nodo nulo devuelve null")

	# ---------- 8. Pantalla ----------
	var sf = fm.play_screen("hit_spark", Vector2(640, 360), {"blend": "add", "scale": 2.0, "duration": 0.12})
	check(sf != null and sf is Sprite2D, "play_screen devuelve Sprite2D")
	var sp: Sprite2D = sf
	check(sp.visible and sp.region_enabled and sp.region_rect == Rect2(0, 0, 136, 80), "Sprite2D con región del fotograma 0")
	check(sp.position == Vector2(640.0 - 44.0 * 2.0, 360.0 - 64.0 * 2.0) and sp.scale == Vector2(2, 2), "posición por pivote y escala 2 en pantalla")
	check(sp.texture == sh_hit.texture and sp.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "textura de hoja y filtro NEAREST en pantalla")
	var spmat = sp.material
	check(spmat is CanvasItemMaterial and (spmat as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, "pantalla con mezcla aditiva")
	await create_timer(0.07).timeout
	check(sp.region_rect != Rect2(0, 0, 136, 80), "la región avanza de fotograma en pantalla")
	await create_timer(0.16).timeout
	check(fm.active_count() == 0 and not sp.visible, "efecto de pantalla termina solo")
	var sp2 = fm.play_screen("coin_spin", Vector2(200, 200), {"duration": 0.1})
	check(sp2 != null and (sp2 as Sprite2D).material == null and (sp2 as Sprite2D).scale == Vector2(2, 2), "pantalla con mezcla normal y screen_scale de data.json")
	check(sp2 == sp, "reutiliza el Sprite2D de la reserva")
	fm.stop(sp2)

	# ---------- 9. Archivo ausente (sin fallo) ----------
	var bad = FxSheet.new()
	check(not bad.load_json("res://assets/fx/pixelfx/no_existe.json") and not bad.valid, "load_json ausente devuelve false")
	fm.config["roto"] = {"file": "res://assets/fx/pixelfx/no_existe.json", "scale": 0.03, "height": 0.0, "blend": "mix", "duration": 0.2}
	fm.sheets.erase("roto")
	fm.missing.erase("roto")
	check(fm.play_at("roto", Vector3.ZERO) == null, "play_at con archivo ausente devuelve null")
	check(fm.play_screen("roto", Vector2.ZERO) == null, "play_screen con archivo ausente devuelve null")
	check(fm.missing.has("roto") and fm.sheet_for("roto") == null, "id con archivo ausente queda en missing")
	fm.reload()
	check(not fm.config.has("roto") and fm.missing.is_empty(), "reload limpia config y missing")

	# ---------- 10. Fase D: variantes de color de los 7 Primordiales ----------
	var prims := ["solkar", "sylvara", "ignath", "thalassa", "chronar", "aeralis", "umbros"]
	var bond_hex := ["#f4d696", "#8fe08a", "#ff8a5c", "#7cc4ff", "#c9a2ff", "#9ce8ec", "#8a7a9c"]
	var elems := ["Luz", "Naturaleza", "Fuego", "Agua", "Tiempo", "Viento", "Sombra"]
	var prim_files := true
	var prim_meta := true
	var pal_ok := true
	for i in prims.size():
		var pid := str(prims[i])
		var eid := "rune_" + pid
		var e: Dictionary = cfg.get(eid, {})
		if e.is_empty():
			prim_files = false
			continue
		if str(e.get("file", "")) != "res://assets/fx/pixelfx/arcane/rune-circle-%s/rune-circle-%s.json" % [pid, pid]:
			prim_files = false
		var pal = e.get("palette", [])
		if not (pal is Array) or pal.size() != 8 or str(pal[5]).to_lower() != bond_hex[i] or str(e.get("element", "")) != elems[i] or str(e.get("primordial", "")) == "":
			pal_ok = false
		if not bool(e.get("loop", false)) or not near(float(e.get("screen_scale", 0.0)), 0.6) or str(e.get("blend", "")) != "add" or not bool(e.get("top", false)):
			prim_meta = false
	check(prim_files, "data.json -> fx añade las 7 variantes rune_<primordial> con su archivo")
	check(cfg.size() == 19, "catálogo fx con 19 efectos (12 del paquete + 7 variantes)")
	check(pal_ok, "cada variante guarda primordial, elemento y paleta de 8 pasos (color del Vínculo en el paso 5)")
	check(prim_meta, "variantes en bucle, aditivas, top y screen_scale 0.6")
	var base_md5 := FileAccess.get_md5(ProjectSettings.globalize_path("res://assets/fx/pixelfx/arcane/rune-circle/rune-circle.png"))
	var seen_md5 := {}
	var sh_var_ok := true
	for pid in prims:
		var eid2 := "rune_" + str(pid)
		var shv: FxSheet = fm.sheet_for(eid2)
		if shv == null or not shv.valid or shv.frame_count != 120 or shv.columns != 10 or shv.rows != 12 or shv.frame_size != Vector2i(136, 100) or shv.pivot != Vector2(68, 80) or not shv.loop or not near(shv.total_duration, 3.96, 0.004):
			sh_var_ok = false
		var md5 := FileAccess.get_md5(ProjectSettings.globalize_path("res://assets/fx/pixelfx/arcane/rune-circle-%s/rune-circle-%s.png" % [str(pid), str(pid)]))
		if md5 == "" or md5 == base_md5 or seen_md5.has(md5):
			sh_var_ok = false
		seen_md5[md5] = true
	check(sh_var_ok, "las 7 hojas rune-circle-<primordial> cargan (120 fotogramas, 10x12, pivote 68,80) con imagen propia distinta")
	fm.clear()
	await process_frame
	var active_var := 0
	var var_screen_ok := true
	for i in prims.size():
		var sx := 640.0 + (float(i) - 3.0) * 80.0
		var sfx = fm.play_screen("rune_" + str(prims[i]), Vector2(sx, 532.0), {"loop": true})
		if sfx == null or not (sfx is Sprite2D):
			var_screen_ok = false
			continue
		var s2: Sprite2D = sfx
		active_var += 1
		if not s2.visible or s2.scale != Vector2(0.6, 0.6) or s2.position.distance_to(Vector2(sx - 40.8, 484.0)) > 0.01 or s2.material == null or not (s2.material is CanvasItemMaterial) or s2.texture != fm.sheet_for("rune_" + str(prims[i])).texture:
			var_screen_ok = false
	check(var_screen_ok and active_var == 7 and fm.active_count() == 7, "las 7 variantes se dibujan en pantalla a escala 0.6 y posición por pivote (68,80)")
	await create_timer(0.12).timeout
	var moved_var := 0
	for h in fm._active2d:
		if int(h["frame"]) > 0:
			moved_var += 1
	check(moved_var >= 1 and fm.active_count() == 7, "las variantes en pantalla avanzan de fotograma y siguen en bucle")
	var stopped_var: int = fm.stop_all()
	check(stopped_var == 7 and fm.active_count() == 0, "stop_all detiene las 7 variantes")

	fm.stop_all()
	await process_frame
	var stf: Dictionary = fm.stats()
	check(fm.active_count() == 0, "sin efectos activos al terminar")

	# ---------- 11. Fase E: catálogo completo sin hojas ausentes ----------
	fm.reload()
	fm.clear()
	var all_sheets_ok := true
	for eid in fm.config.keys():
		var sh_e: FxSheet = fm.sheet_for(str(eid))
		if sh_e == null or not sh_e.valid or sh_e.texture == null or sh_e.frame_count < 1:
			all_sheets_ok = false
	check(fm.config.size() == 19, "Fase E: el catálogo completo tiene 19 efectos")
	check(all_sheets_ok and fm.missing.is_empty(), "Fase E: las 19 hojas cargan con textura y ninguna queda en missing")
	print("INFO catalogo=", fm.config.size(), " missing=", fm.missing.size(), " stats=", stf)
	print("RESUMEN FX checks=%d fails=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
