extends SceneTree
# Generador de Valdoria rehecha (Fase B). Uso: lanzador tools/city_gen.sh
# Salidas: game/city/city.tscn, game/city/samples.tscn, game/city/meshes/*.res y game/city_meta.json
# No toca game/world.json ni game/data.json. Semilla fija: 20261225.

const Plan = preload("res://_city_plan.gd")
const GeoLib = preload("res://_city_geo.gd")
const Kit = preload("res://_city_house_kit.gd")
const Terrain = preload("res://_city_terrain.gd")
const TerrainGeo = preload("res://_city_terrain_geo.gd")
const Barrio = preload("res://_city_barrio.gd")
const Eje = preload("res://_city_eje.gd")
const Distritos = preload("res://_city_distrito.gd")
const DistritoSpecs = preload("res://_city_distrito_specs.gd")

const TREE_KINDS := ["sofora", "sauce", "ginkgo", "cerezo", "osmanthus", "ciruelo", "bambu", "pino", "arbol_frutal"]
const PD_ORDER := ["eje", "puerta_sur", "oficios", "mercado", "ribera", "colina", "viejo", "murallas"]
const SAMPLE_SPECS := [
	{"type": 1, "variant": 1, "palette": "", "state": "nuevo"},
	{"type": 2, "variant": 2, "palette": "", "state": "envejecido"},
	{"type": 3, "variant": 1, "palette": "", "state": "restaurado"},
	{"type": 4, "variant": 2, "palette": "", "state": "musgo"},
	{"type": 5, "variant": 1, "palette": "", "state": "tejado_roto"},
]

var _fails: Array = []


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var code := run()
	print("city_gen: %s (%.1f s)" % ["OK" if code == 0 else "FALLO", float(Time.get_ticks_msec() - t0) / 1000.0])
	quit(code)


func fail(msg: String) -> void:
	_fails.append(msg)
	printerr("city_gen ERROR: " + msg)


func run() -> int:
	var cfg_text := FileAccess.get_file_as_string("res://city_config.json")
	if cfg_text.is_empty():
		fail("no se pudo leer game/city_config.json")
		return 1
	var cfg = JSON.parse_string(cfg_text)
	if typeof(cfg) != TYPE_DICTIONARY:
		fail("city_config.json invalido")
		return 1
	if int(cfg.get("seed", 0)) != 20261225:
		fail("semilla distinta de 20261225")
		return 1
	var source_sha := Plan.sha256_text(cfg_text)
	var out_city := ProjectSettings.globalize_path("res://city")
	var mesh_dir := out_city.path_join("meshes")
	DirAccess.make_dir_recursive_absolute(mesh_dir)
	_clean_dir(mesh_dir)
	# Limpiar escenas previas.
	for f in ["city.tscn", "samples.tscn"]:
		var p := out_city.path_join(f)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

	# ---- Modelo del terreno y plan de lotes ----
	var model := Terrain.build_model(cfg)
	# Fase D: Campanas y los 7 distritos colocan su propia vegetacion (MultiMesh por especie).
	# Los arboles genericos de Fase B se sustituyen por los de cada barrio; las macetas de
	# escaleras, puentes y plazas se conservan fuera de Campanas.
	model["trees"] = []
	model["pots"] = _filter_campanas(model["pots"])
	var layout := Plan.build_layout(cfg)
	var blocks := TerrainGeo.build_blocks(cfg, model)
	var campanas := Barrio.build(cfg, layout, model, blocks)
	# Fase D: item 1 (eje y Plaza de Alba) + 7 distritos. CITY_PD_STAGE (1..8) permite
	# generar solo los primeros items para medir y capturar barrio a barrio.
	var pd_stage_raw := OS.get_environment("CITY_PD_STAGE")
	var pd_limit := 8
	if pd_stage_raw.is_valid_int():
		pd_limit = clampi(int(pd_stage_raw), 1, 8)
	var eje := Eje.build(cfg, model, blocks)
	var distritos := {}
	var pd_built: Array = ["eje"]
	for pd_i in range(7):
		if pd_i + 2 > pd_limit:
			break
		var did: String = str(PD_ORDER[pd_i + 1])
		distritos[did] = Distritos.build(cfg, layout, model, blocks, did)
		pd_built.append(did)
	print("city_gen: fase D items %s" % str(pd_built))
	var mats := GeoLib.make_materials()

	# ---- Validacion de las 50 variantes tipo x variante ----
	var details_pool: Array = cfg.get("details", [])
	var pal0 := str(cfg.get("palettes", [{}])[0].get("id", ""))
	var variants_meta: Array = []
	for type_id in range(1, 6):
		for variant_id in range(1, 11):
			var v := Plan.variant_of(cfg, type_id, variant_id)
			if v.is_empty():
				fail("falta variante %d_%d en config" % [type_id, variant_id])
				continue
			var geos := GeoLib.new_geo_set()
			var spec := {
				"type": type_id, "variant": variant_id, "palette": pal0, "state": "nuevo",
				"roof": str(v.get("roof", "dos_aguas")), "storeys": int(v.get("storeys", 1)), "bays": int(v.get("bays", 3)),
				"traits": v.get("traits", []), "details": details_pool.slice(0, 8), "w": 10.5, "d": 9.0,
			}
			var res: Dictionary = Kit.build_into(geos, spec, Transform3D.IDENTITY, cfg, type_id * 100 + variant_id)
			var tris := int(res.get("tris", 0))
			var ndet := int(res.get("details", 0))
			if tris <= 0:
				fail("variante %d_%d sin triangulos" % [type_id, variant_id])
			if ndet < int(cfg.get("rules", {}).get("details_min", 8)):
				fail("variante %d_%d con %d detalles" % [type_id, variant_id, ndet])
			variants_meta.append({
				"type": type_id, "variant": variant_id, "type_name": Plan.type_name(cfg, type_id),
				"variant_name": str(v.get("name", "")), "roof": str(v.get("roof", "")),
				"storeys": int(v.get("storeys", 1)), "bays": int(v.get("bays", 3)),
				"traits": v.get("traits", []), "tris": tris, "details": ndet, "top_y": res.get("top_y", 0.0),
				"door_local": res.get("door_local", [0.0, 0.0]),
			})
	print("city_gen: variantes validadas %d (50 esperadas)" % variants_meta.size())

	# ---- Mallas externas por bloque ----
	var mesh_paths: Array = []
	var tri_total := 0
	var tri_by_cat := {}
	var block_records: Array = []
	for b in blocks:
		var m: Dictionary = b["meta"]
		var geos: Dictionary = b["geos"]
		var mesh := GeoLib.build_mesh(geos, mats, true)
		var rel := ""
		var tris := 0
		if mesh != null:
			var c := GeoLib.geo_tris(geos)
			for k in c:
				tris += int(c[k])
				tri_by_cat[k] = int(tri_by_cat.get(k, 0)) + int(c[k])
			rel = "res://city/meshes/%s.res" % str(m["id"])
			var err := ResourceSaver.save(mesh, ProjectSettings.globalize_path(rel))
			if err != OK:
				fail("no se guardo malla %s (%d)" % [rel, err])
			mesh.take_over_path(rel)
			mesh_paths.append(rel)
		tri_total += tris
		block_records.append({"meta": m, "mesh": mesh, "mesh_path": rel, "tris": tris, "cats": GeoLib.geo_tris(geos), "trees": b["trees"], "pots": b["pots"]})
	print("city_gen: bloques %d mallas %d triangulos %d" % [blocks.size(), mesh_paths.size(), tri_total])

	# ---- Mallas compartidas de arboles y macetas ----
	var tree_meshes: Array = []
	for tk in TREE_KINDS:
		tree_meshes.append(_make_tree_mesh(str(tk), mats))
	var tree_paths: Array = []
	for ti in range(TREE_KINDS.size()):
		var rel2 := "res://city/meshes/arbol_%s.res" % str(TREE_KINDS[ti])
		var err2 := ResourceSaver.save(tree_meshes[ti], ProjectSettings.globalize_path(rel2))
		if err2 != OK:
			fail("no se guardo %s" % rel2)
		tree_meshes[ti].take_over_path(rel2)
		tree_paths.append(rel2)
	var pot_mesh := _make_pot_mesh(mats)
	var pot_rel := "res://city/meshes/maceta.res"
	if ResourceSaver.save(pot_mesh, ProjectSettings.globalize_path(pot_rel)) != OK:
		fail("no se guardo maceta.res")
	pot_mesh.take_over_path(pot_rel)

	# ---- Escena city.tscn ----
	var stats := {"nodes": 0, "meshes": 0, "multimeshes": 0, "occluders": 0, "omni_lights": 0, "static_bodies": 0, "collision_shapes": 0, "trees": 0, "pots": 0}
	var root := Node3D.new()
	root.name = "ValdoriaRehecha"
	stats["nodes"] += 1
	var we := WorldEnvironment.new()
	we.name = "Entorno"
	we.environment = _make_env()
	_add(root, we, stats)
	var sun := DirectionalLight3D.new()
	sun.name = "Sol"
	sun.rotation_degrees = Vector3(-42, -32, 0)
	sun.light_color = Color("fff1dc")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 14.0
	_add(root, sun, stats)
	var terreno := Node3D.new()
	terreno.name = "Terreno"
	_add(root, terreno, stats)
	var rng_t := Plan.make_rng(int(cfg["seed"]), 907)
	for rec in block_records:
		var m: Dictionary = rec["meta"]
		var bnode := Node3D.new()
		bnode.name = str(m["id"])
		_add(terreno, bnode, stats)
		if rec["mesh"] != null:
			var mi := MeshInstance3D.new()
			mi.name = "Malla"
			mi.mesh = rec["mesh"]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			_add(bnode, mi, stats)
			stats["meshes"] += 1
		# Arboles en MultiMesh por especie (una malla propia por especie).
		var groups := {}
		for tr in rec["trees"]:
			var tk := str(tr["kind"])
			if not TREE_KINDS.has(tk):
				tk = "sofora"
			if not groups.has(tk):
				groups[tk] = []
			groups[tk].append(tr)
		for tk in TREE_KINDS:
			var lst: Array = groups.get(str(tk), [])
			if lst.is_empty():
				continue
			var gi: int = TREE_KINDS.find(str(tk))
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = tree_meshes[gi]
			mm.instance_count = lst.size()
			for i in range(lst.size()):
				var tr: Dictionary = lst[i]
				var h: float = float(tr["h"])
				var yaw: float = rng_t.randf_range(0.0, TAU)
				var basis := Basis(Vector3.UP, yaw).scaled(Vector3(h * 0.95, h, h * 0.95))
				mm.set_instance_transform(i, Transform3D(basis, Vector3(float(tr["x"]), float(tr["y"]), float(tr["z"]))))
				stats["trees"] += 1
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Arboles_" + str(tk)
			mmi.multimesh = mm
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			_add(bnode, mmi, stats)
			stats["multimeshes"] += 1
		# Macetas en MultiMesh.
		if not rec["pots"].is_empty():
			var pm := MultiMesh.new()
			pm.transform_format = MultiMesh.TRANSFORM_3D
			pm.mesh = pot_mesh
			pm.instance_count = rec["pots"].size()
			for i in range(rec["pots"].size()):
				var p: Dictionary = rec["pots"][i]
				var b0 := Basis(Vector3.UP, rng_t.randf_range(0.0, TAU)).scaled(Vector3(0.9, 0.9, 0.9))
				pm.set_instance_transform(i, Transform3D(b0, Vector3(float(p["x"]), float(p["y"]), float(p["z"]))))
				stats["pots"] += 1
			var pmi := MultiMeshInstance3D.new()
			pmi.name = "Macetas"
			pmi.multimesh = pm
			pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_add(bnode, pmi, stats)
			stats["multimeshes"] += 1
		# Ocluidor de bloque (caja bajo el suelo).
		var oc := OccluderInstance3D.new()
		oc.name = "Ocluidor"
		var box := BoxOccluder3D.new()
		box.size = Vector3(maxf(1.0, float(m["x1"]) - float(m["x0"]) - 1.5), 3.0, maxf(1.0, float(m["z1"]) - float(m["z0"]) - 1.5))
		oc.occluder = box
		oc.position = Vector3((float(m["x0"]) + float(m["x1"])) * 0.5, float(m["floor_y"]) - 2.2, (float(m["z0"]) + float(m["z1"])) * 0.5)
		_add(bnode, oc, stats)
		stats["occluders"] += 1
		# Colision: solidos recortados al bloque.
		var sb := StaticBody3D.new()
		sb.name = "Colision"
		_add(bnode, sb, stats)
		stats["static_bodies"] += 1
		for s in model["solids"]:
			var ix0: float = maxf(float(s["x"]), float(m["x0"]))
			var ix1: float = minf(float(s["X"]), float(m["x1"]))
			var iz0: float = maxf(float(s["z"]), float(m["z0"]))
			var iz1: float = minf(float(s["Z"]), float(m["z1"]))
			var y: float = float(s["y"])
			var top: float = float(s["top"])
			if ix1 - ix0 < 0.05 or iz1 - iz0 < 0.05 or top - y < 0.05:
				continue
			var cs := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(ix1 - ix0, top - y, iz1 - iz0)
			cs.shape = shape
			cs.position = Vector3((ix0 + ix1) * 0.5, (y + top) * 0.5, (iz0 + iz1) * 0.5)
			_add(sb, cs, stats)
			stats["collision_shapes"] += 1
	var luces := Node3D.new()
	luces.name = "Luces"
	_add(root, luces, stats)
	for l in model["lights"]:
		var ol := OmniLight3D.new()
		ol.name = str(l["id"])
		ol.position = Vector3(float(l["x"]), float(l["y"]), float(l["z"]))
		ol.light_color = Color(1.0, 0.85, 0.62)
		ol.light_energy = float(l["energy"])
		ol.omni_range = float(l["range"])
		ol.omni_attenuation = 1.2
		ol.shadow_enabled = false
		_add(luces, ol, stats)
		stats["omni_lights"] += 1
	_own_all(root, root)
	var ps := PackedScene.new()
	var perr := ps.pack(root)
	if perr != OK:
		fail("pack city.tscn fallo (%d)" % perr)
	var serr := ResourceSaver.save(ps, ProjectSettings.globalize_path("res://city/city.tscn"))
	if serr != OK:
		fail("save city.tscn fallo (%d)" % serr)
	root.free()
	print("city_gen: city.tscn nodos %d mallas %d multimesh %d ocluidores %d luces %d colisiones %d" % [stats["nodes"], stats["meshes"], stats["multimeshes"], stats["occluders"], stats["omni_lights"], stats["collision_shapes"]])

	# ---- Escena samples.tscn (5 casas, una por tipo) ----
	var samples_meta := _build_samples(cfg, mats, out_city, mesh_dir)

	# ---- Manifiesto ----
	var manifest := _build_manifest(cfg, source_sha, layout, model, variants_meta, block_records, stats, tri_total, tri_by_cat, tree_paths, pot_rel, samples_meta, campanas, eje, distritos, pd_built, pd_limit)
	var pretty := JSON.stringify(manifest, "  ", true)
	var parsed = JSON.parse_string(pretty)
	parsed["manifest_sha256"] = Plan.sha256_text(Plan.canonical(parsed))
	var out_text := JSON.stringify(parsed, "  ", true) + "\n"
	var mf := FileAccess.open(ProjectSettings.globalize_path("res://city_meta.json"), FileAccess.WRITE)
	if mf == null:
		fail("no se pudo escribir game/city_meta.json")
		return 1
	mf.store_string(out_text)
	mf.close()
	# Fase C: puerta de calidad del Barrio de las Campanas.
	var camp_houses: Array = campanas.get("houses", [])
	if camp_houses.size() != 50:
		fail("Campanas: casas %d != 50" % camp_houses.size())
	var camp_empty := float((campanas.get("empty_run", {}) as Dictionary).get("max_m", 999.0))
	if camp_empty > 6.0:
		fail("Campanas: tramo vacio %.2f m > 6 m" % camp_empty)
	if int(campanas.get("visible_levels_count", 0)) < 3:
		fail("Campanas: solo %d alturas visibles desde la plaza" % int(campanas.get("visible_levels_count", 0)))
	if int(campanas.get("contiguous_conflicts", 1)) != 0:
		fail("Campanas: %d casas contiguas repetidas" % int(campanas.get("contiguous_conflicts", 1)))
	var camp_tgap := float((campanas.get("tree_gaps", {}) as Dictionary).get("max_m", 999.0))
	if camp_tgap > 25.0:
		fail("Campanas: hueco de arboles %.2f m > 25 m" % camp_tgap)
	if int((campanas.get("pots", {}) as Dictionary).get("min", 0)) < 3:
		fail("Campanas: minimo de macetas por casa %d < 3" % int((campanas.get("pots", {}) as Dictionary).get("min", 0)))
	if int((campanas.get("details", {}) as Dictionary).get("min", 0)) < 8:
		fail("Campanas: minimo de detalles por casa %d < 8" % int((campanas.get("details", {}) as Dictionary).get("min", 0)))
	var camp_mpp := float((campanas.get("street", {}) as Dictionary).get("m_per_prop", 0.0))
	if camp_mpp < 3.0 or camp_mpp > 4.0:
		fail("Campanas: un prop de calle cada %.2f m (fuera de 3-4 m)" % camp_mpp)
	var camp_ratio := float((campanas.get("windows", {}) as Dictionary).get("lit_ratio", 0.0))
	if camp_ratio < 0.25 or camp_ratio > 0.40:
		fail("Campanas: ventanas encendidas %.3f fuera de 25-40%%" % camp_ratio)
	print("city_gen: campanas casas %d props_calle %d tramo_vacio %.2f alturas %d ventanas %.3f arboles %d macetas %d" % [camp_houses.size(), int(campanas.get("street_props_total", 0)), camp_empty, int(campanas.get("visible_levels_count", 0)), camp_ratio, int(campanas.get("trees_total", 0)), int(campanas.get("pots_total", 0))])
	if pd_limit >= 8:
		var per_d: Dictionary = layout["per_district"]
		var dhouses_total := 0
		var dtris_total := 0
		for dk in DistritoSpecs.DISTRICTS:
			var dr: Dictionary = distritos.get(dk, {})
			var dhouses: Array = dr.get("houses", [])
			dhouses_total += dhouses.size()
			dtris_total += int(dr.get("tris", 0))
			var expect: int = int(per_d.get(dk, 0))
			if dhouses.size() != expect:
				fail("%s: casas %d != %d" % [dk, dhouses.size(), expect])
			if int(dr.get("contiguous_conflicts", 1)) != 0:
				fail("%s: %d casas contiguas repetidas" % [dk, int(dr.get("contiguous_conflicts", 1))])
			var tgap := float((dr.get("tree_gaps", {}) as Dictionary).get("max_m", 999.0))
			if tgap > 25.0:
				fail("%s: hueco de arboles %.2f m > 25 m" % [dk, tgap])
			var pm := int((dr.get("pots", {}) as Dictionary).get("min", 0))
			if pm < 3:
				fail("%s: minimo de macetas por casa %d < 3" % [dk, pm])
			var dmin := int((dr.get("details", {}) as Dictionary).get("min", 0))
			if dmin < 8:
				fail("%s: minimo de detalles por casa %d < 8" % [dk, dmin])
			var mpp := float((dr.get("street", {}) as Dictionary).get("m_per_prop", 0.0))
			if mpp < 3.0 or mpp > 4.0:
				fail("%s: un prop de calle cada %.2f m (fuera de 3-4 m)" % [dk, mpp])
			var lr := float((dr.get("windows", {}) as Dictionary).get("lit_ratio", 0.0))
			if lr < 0.25 or lr > 0.40:
				fail("%s: ventanas encendidas %.3f fuera de 25-40%%" % [dk, lr])
		if dhouses_total != 200:
			fail("fase D: casas de distritos %d != 200" % dhouses_total)
		print("city_gen: fase D distritos %d casas %d tris %d eje_casas %d" % [distritos.size(), dhouses_total, dtris_total, (eje.get("houses", []) as Array).size()])
	# Resumen y comprobaciones minimas.
	var per_d: Dictionary = layout["per_district"]
	var total_lots := 0
	for k in per_d:
		total_lots += int(per_d[k])
	if total_lots != 250:
		fail("lotes %d != 250" % total_lots)
	if int(layout["conflicts"]) != 0:
		fail("conflictos anti-repeticion: %d" % int(layout["conflicts"]))
	if int(layout["variants_used"]) != 50:
		fail("variantes usadas %d != 50" % int(layout["variants_used"]))
	if stats["omni_lights"] > 14:
		fail("luces omni %d > 14" % stats["omni_lights"])
	print("city_gen: lotes %d conflictos %d variantes %d detalles_min_ok=%s" % [total_lots, int(layout["conflicts"]), int(layout["variants_used"]), str(_fails.is_empty())])
	print("city_gen: manifest_sha256=%s source_sha256=%s" % [str(parsed["manifest_sha256"]), source_sha])
	return 0 if _fails.is_empty() else 1


func _add(parent: Node, node: Node, stats: Dictionary) -> void:
	parent.add_child(node)
	stats["nodes"] += 1


func _own_all(node: Node, owner: Node) -> void:
	for c in node.get_children():
		c.owner = owner
		_own_all(c, owner)


func _filter_campanas(arr: Array) -> Array:
	# Quita arboles y macetas genericos dentro del Barrio de las Campanas (z -192..-118).
	var out: Array = []
	for it in arr:
		var z := float(it.get("z", 0.0))
		if z >= -192.0 - 0.001 and z <= -118.0 + 0.001:
			continue
		out.append(it)
	return out


func _clean_dir(dir_path: String) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		if not d.current_is_dir():
			d.remove(f)
		f = d.get_next()
	d.list_dir_end()


func _make_env() -> Environment:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("3f6fb4")
	sm.sky_horizon_color = Color("a9c3de")
	sm.ground_bottom_color = Color("6f757c")
	sm.ground_horizon_color = Color("b9c4cf")
	sm.sun_angle_max = 30.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.14
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.78, 0.84)
	env.fog_density = 0.0009
	env.fog_sky_affect = 0.2
	return env


func _make_tree_mesh(kind: String, mats: Dictionary) -> ArrayMesh:
	var geos := GeoLib.new_geo_set()
	var leaf_a := Color("6f9550")
	var leaf_b := Color("4f7a48")
	var leaf_c := Color("7fa86a")
	match kind:
		"sauce":
			leaf_a = Color("7fa86a"); leaf_b = Color("6b9552"); leaf_c = Color("8fb87a")
		"ginkgo":
			leaf_a = Color("c2b24a"); leaf_b = Color("a99a3c"); leaf_c = Color("d9c95a")
		"cerezo":
			leaf_a = Color("e0a5b8"); leaf_b = Color("c98aa0"); leaf_c = Color("f2c2d2")
		"osmanthus":
			leaf_a = Color("4e7040"); leaf_b = Color("3d5c34"); leaf_c = Color("5f8648")
		"ciruelo":
			leaf_a = Color("d9669a"); leaf_b = Color("b84a7a"); leaf_c = Color("e88ab0")
		"bambu":
			leaf_a = Color("8aa84c"); leaf_b = Color("6f8f3c"); leaf_c = Color("a3bf62")
		"pino":
			leaf_a = Color("3f6e4c"); leaf_b = Color("2f563c"); leaf_c = Color("4e7e58")
		"arbol_frutal":
			leaf_a = Color("6d9450"); leaf_b = Color("557c40"); leaf_c = Color("82aa62")
	var hleaf = geos["hoja"]
	if kind == "bambu":
		# Canas altas y finas con penachos.
		for i in 4:
			var a: float = float(i) * 1.5708
			var ox: float = cos(a) * 0.16
			var oz: float = sin(a) * 0.16
			var hh: float = 0.86 + 0.1 * float(i % 3)
			hleaf.add_cyl(Vector3(ox, hh * 0.5, oz), 0.03, hh, 6, Color("7f9a4a") if i % 2 == 0 else Color("96b05a"))
			hleaf.add_box(Vector3(ox + 0.07, hh * 0.84, oz), Vector3(0.32, 0.06, 0.16), leaf_a if i % 2 == 0 else leaf_c, Vector3(0.2, a, 0.35))
	elif kind == "pino":
		# Conico de pisos oscuros.
		hleaf.add_cyl(Vector3(0, 0.3, 0), 0.07, 0.6, 6, Color("4a382c"))
		for i in 3:
			var pw: float = 0.42 - 0.1 * float(i)
			hleaf.add_cyl(Vector3(0, 0.56 + 0.2 * float(i), 0), pw, 0.3, 6, leaf_a if i % 2 == 0 else leaf_b)
	else:
		hleaf.add_cyl(Vector3(0, 0.34, 0), 0.075, 0.68, 6, Color("5a4030"))
		hleaf.add_box(Vector3(0, 0.8, 0), Vector3(0.54, 0.38, 0.54), leaf_a, Vector3(0.1, 0.5, 0.05))
		hleaf.add_box(Vector3(-0.14, 0.94, 0.1), Vector3(0.34, 0.26, 0.34), leaf_b, Vector3(-0.08, 0.2, 0.1))
		hleaf.add_box(Vector3(0.17, 0.68, -0.12), Vector3(0.3, 0.26, 0.3), leaf_a, Vector3(0.12, 0.8, -0.08))
		if kind == "sauce":
			for i in 2:
				var ang: float = float(i) * 3.1416 + 0.4
				hleaf.add_box(Vector3(cos(ang) * 0.3, 0.58, sin(ang) * 0.3), Vector3(0.16, 0.52, 0.16), leaf_b if i % 2 == 0 else leaf_c)
		elif kind == "osmanthus":
			for i in 3:
				var fa: float = float(i) * 2.094 + 0.3
				hleaf.add_box(Vector3(cos(fa) * 0.24, 0.9 + 0.04 * float(i % 2), sin(fa) * 0.24), Vector3(0.16, 0.14, 0.16), Color("e0b84a"))
		elif kind == "ciruelo":
			for i in 3:
				var ca: float = float(i) * 2.094 + 0.7
				hleaf.add_box(Vector3(cos(ca) * 0.24, 0.82 + 0.06 * float(i % 2), sin(ca) * 0.24), Vector3(0.18, 0.16, 0.18), leaf_c)
		elif kind == "arbol_frutal":
			for i in 4:
				var ra: float = float(i) * 1.5708 + 0.6
				hleaf.add_box(Vector3(cos(ra) * 0.27, 0.74 + 0.05 * float(i % 2), sin(ra) * 0.27), Vector3(0.12, 0.12, 0.12), Color("d94a3a"))
	return GeoLib.build_mesh(geos, mats)


func _make_pot_mesh(mats: Dictionary) -> ArrayMesh:
	var geos := GeoLib.new_geo_set()
	geos["piedra"].add_box(Vector3(0, 0.17, 0), Vector3(0.34, 0.34, 0.34), Color("b0684a"))
	geos["piedra"].add_box(Vector3(0, 0.48, 0), Vector3(0.38, 0.28, 0.38), Color("4f7a48"), Vector3(0.1, 0.4, 0.05))
	geos["piedra"].add_box(Vector3(0, 0.66, 0), Vector3(0.2, 0.14, 0.2), Color("d9583a"))
	return GeoLib.build_mesh(geos, mats)


func _build_samples(cfg: Dictionary, mats: Dictionary, out_city: String, _mesh_dir: String) -> Array:
	var root := Node3D.new()
	root.name = "MuestrasValdoriaFaseB"
	var cnt := {"nodes": 1}
	var we := WorldEnvironment.new()
	we.name = "Entorno"
	we.environment = _make_env()
	_add(root, we, cnt)
	var sun := DirectionalLight3D.new()
	sun.name = "Sol"
	sun.rotation_degrees = Vector3(-42, -32, 0)
	sun.light_color = Color("fff1dc")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	_add(root, sun, cnt)
	# Plataforma de exposicion en dos alturas (delantera y trasera elevada 3.2 m).
	var gbase := GeoLib.new_geo_set()
	gbase["piedra"].add_box_minmax(Vector3(-28, -0.5, -8), Vector3(28, 0.0, 8), Color("#8f8c84"))
	gbase["piedra"].add_box_minmax(Vector3(-28, 0.0, 5.0), Vector3(28, 0.06, 8), Color("#b8ac93"))
	gbase["piedra"].add_box_minmax(Vector3(-28, -0.5, -24), Vector3(28, 3.14, -8), Color("#8a867d"))
	gbase["piedra"].add_box_minmax(Vector3(-28, 3.14, -20.5), Vector3(28, 3.2, -8), Color("#b8ac93"))
	gbase["piedra"].add_box_minmax(Vector3(-28, 3.14, -24), Vector3(28, 3.2, -20.5), Color("#6f7f63"))
	var base_mesh := GeoLib.build_mesh(gbase, mats)
	var base_rel := "res://city/meshes/muestras_base.res"
	if ResourceSaver.save(base_mesh, ProjectSettings.globalize_path(base_rel)) != OK:
		fail("no se guardo muestras_base.res")
	base_mesh.take_over_path(base_rel)
	var bmi := MeshInstance3D.new()
	bmi.name = "Base"
	bmi.mesh = base_mesh
	_add(root, bmi, cnt)
	var pal_ids: Array = []
	for p in cfg.get("palettes", []):
		pal_ids.append(str(p["id"]))
	var details_pool: Array = cfg.get("details", [])
	# Posiciones: 3 delante (z=0, y=0) y 2 detras en la terraza (z=-15.5, y=3.2).
	var pos := [[-17.5, 0.0, 0.0], [0.0, 0.0, 0.0], [17.5, 0.0, 0.0], [-11.0, 3.2, -15.5], [11.0, 3.2, -15.5]]
	var label_pos := [[-17.5, 0.45, 6.0], [0.0, 0.45, 6.0], [17.5, 0.45, 6.0], [-11.2, 3.8, -8.4], [11.2, 3.8, -8.4]]
	var labels := ["Tipo 1 · Casa de patio", "Tipo 2 · Casa de aldea", "Tipo 3 · Taller con soportal", "Tipo 4
Pabellón", "Tipo 5
Casa de esquina"]
	var out: Array = []
	for i in range(SAMPLE_SPECS.size()):
		var sdef: Dictionary = SAMPLE_SPECS[i]
		var type_id := int(sdef["type"])
		var variant_id := int(sdef["variant"])
		var v := Plan.variant_of(cfg, type_id, variant_id)
		var pal_id := str(sdef.get("palette", ""))
		if pal_id == "":
			pal_id = str(pal_ids[(i * 2 + 1) % maxi(1, pal_ids.size())])
		var spec := {
			"type": type_id, "variant": variant_id, "palette": pal_id, "state": str(sdef["state"]),
			"roof": str(v.get("roof", "dos_aguas")), "storeys": int(v.get("storeys", 1)), "bays": int(v.get("bays", 3)),
			"traits": v.get("traits", []), "details": details_pool.slice(i, i + 8) if details_pool.size() >= i + 8 else details_pool.slice(0, 8),
			"w": 11.2, "d": 9.0,
		}
		var geos := GeoLib.new_geo_set()
		var xf := Transform3D(Basis.IDENTITY, Vector3(float(pos[i][0]), float(pos[i][1]), float(pos[i][2])))
		var res: Dictionary = Kit.build_into(geos, spec, xf, cfg, 5000 + type_id * 100 + variant_id)
		var mesh := GeoLib.build_mesh(geos, mats)
		var rel := "res://city/meshes/muestra_tipo_%d.res" % type_id
		if ResourceSaver.save(mesh, ProjectSettings.globalize_path(rel)) != OK:
			fail("no se guardo " + rel)
		mesh.take_over_path(rel)
		var mi := MeshInstance3D.new()
		mi.name = "CasaTipo%d" % type_id
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_add(root, mi, cnt)
		var lb := Label3D.new()
		lb.name = "EtiquetaTipo%d" % type_id
		lb.text = labels[i]
		lb.font_size = 42
		lb.pixel_size = 0.012
		lb.modulate = Color("fff4d6")
		lb.outline_size = 12
		lb.outline_modulate = Color(0.08, 0.07, 0.06, 0.95)
		lb.position = Vector3(float(label_pos[i][0]), float(label_pos[i][1]), float(label_pos[i][2]))
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_add(root, lb, cnt)
		out.append({
			"type": type_id, "variant": variant_id, "type_name": Plan.type_name(cfg, type_id),
			"palette": pal_id, "state": str(sdef["state"]), "tris": int(res.get("tris", 0)),
			"details": int(res.get("details", 0)), "top_y": res.get("top_y", 0.0),
			"pos": [pos[i][0], pos[i][2]], "label": labels[i], "mesh": rel,
		})
	var cam := Camera3D.new()
	cam.name = "Camara"
	cam.fov = 44.0
	cam.far = 400.0
	cam.current = true
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 15.5, 35.0), Vector3(0.0, 4.0, -6.5), Vector3.UP)
	_own_all(root, root)
	var ps := PackedScene.new()
	if ps.pack(root) != OK:
		fail("pack samples.tscn fallo")
	if ResourceSaver.save(ps, ProjectSettings.globalize_path("res://city/samples.tscn")) != OK:
		fail("save samples.tscn fallo")
	root.free()
	print("city_gen: samples.tscn con %d muestras, nodos %d" % [out.size(), cnt["nodes"]])
	return out


func _sum_district_houses(distritos: Dictionary) -> int:
	var n := 0
	for dk in distritos:
		n += ((distritos[dk] as Dictionary).get("houses", []) as Array).size()
	return n


func _sum_district_tris(distritos: Dictionary) -> int:
	var n := 0
	for dk in distritos:
		n += int((distritos[dk] as Dictionary).get("tris", 0))
	return n


func _build_fase_d(cfg: Dictionary, eje: Dictionary, distritos: Dictionary, pd_built: Array, pd_limit: int) -> Dictionary:
	var summary := {}
	for dk in DistritoSpecs.DISTRICTS:
		if not distritos.has(dk):
			continue
		var dr: Dictionary = distritos[dk]
		summary[dk] = {
			"name": str(dr.get("name", dk)),
			"houses": (dr.get("houses", []) as Array).size(),
			"tris": int(dr.get("tris", 0)),
			"street_length_m": float((dr.get("street", {}) as Dictionary).get("length_m", 0.0)),
			"street_props": int(dr.get("street_props_total", 0)),
			"extras_props": int(dr.get("extras_props_total", 0)),
			"props_total": int(dr.get("props_total", 0)),
			"trees": int(dr.get("trees_total", 0)),
			"pots": int(dr.get("pots_total", 0)),
			"lit_ratio": float((dr.get("windows", {}) as Dictionary).get("lit_ratio", 0.0)),
			"max_tree_gap_m": float((dr.get("tree_gaps", {}) as Dictionary).get("max_m", 0.0)),
			"contiguous_conflicts": int(dr.get("contiguous_conflicts", 0)),
			"errors": str(dr.get("error", "")),
		}
	return {
		"version": "faseD-1",
		"phase": "D",
		"order": PD_ORDER,
		"stage_mask": pd_limit,
		"built": pd_built,
		"eje": eje,
		"districts": distritos,
		"summary": summary,
		"identity": {
			"puerta_sur": "espina de pez gris, farolillos rojos, soforas, flores rojas, arcos y puestos",
			"oficios": "losas azul grisaceo, portales de taller, bambu, ciruelos, flores blancas y azules",
			"mercado": "adoquin ocre/terracota, toldos, ginkgos, calendulas, plazuela con pozo y miradores",
			"ribera": "muelle de piedra, sauces, canas, nenufares, glicinas, casas blancas de tejado negro",
			"colina": "jardines clasicos: estanques con carpas y lotos, tings, puente en zigzag, peonias, pinos, cerezos, ciruelos y bambu",
			"viejo": "muros gastados gris calido, madera vieja, ciruelos, flores rojas, pozos y rincones",
			"murallas": "10 casas por lado, calle de ronda, huertos con valla y arboles frutales",
		},
	}


const FE_RUNES := ["solkar", "sylvara", "ignath", "thalassa", "chronar", "aeralis", "umbros"]
const FE_RUNE_COLORS := ["#f5c26b", "#67d17a", "#e85a45", "#4aa8e0", "#9a7cff", "#f2ecd8", "#6a5acd"]
const FE_SERVICES := [
	["tienda_general", "Tienda general", "puerta_sur", -84.0, -10.5],
	["herreria", "Herrería", "oficios", -40.0, -104.5],
	["botica", "Botica", "oficios", 40.0, -104.5],
	["posada", "Posada", "puerta_sur", 84.0, -10.5],
	["banco", "Banco", "mercado", -65.0, -76.5],
	["gremio", "Gremio", "mercado", 65.0, -76.5],
	["santuario", "Santuario", "colina", -12.0, -242.0],
	["panaderia", "Panadería", "mercado", -25.0, -76.5],
	["taberna", "Taberna", "ribera", -28.0, -49.8],
	["casa_te", "Casa de té", "ribera", 28.0, -49.8],
	["casa_kaelen", "Casa de Kaelen", "viejo", -34.0, -9.0],
]
const FE_NEIGHBORS := [
	["vecino_casa_01", "Casa de vecino 1", "campanas", -60.0, -146.0],
	["vecino_casa_02", "Casa de vecino 2", "campanas", 60.0, -146.0],
	["vecino_casa_03", "Casa de vecino 3", "campanas", -60.0, -175.0],
	["vecino_casa_04", "Casa de vecino 4", "campanas", 60.0, -175.0],
	["vecino_casa_05", "Casa de vecino 5", "murallas", -144.0, -80.0],
	["vecino_casa_06", "Casa de vecino 6", "murallas", 144.0, -80.0],
	["vecino_casa_07", "Casa de vecino 7", "colina", -60.0, -214.0],
	["vecino_casa_08", "Casa de vecino 8", "colina", 60.0, -214.0],
	["vecino_casa_09", "Casa de vecino 9", "mercado", -90.0, -76.5],
	["vecino_casa_10", "Casa de vecino 10", "mercado", 90.0, -76.5],
	["vecino_casa_11", "Casa de vecino 11", "oficios", -90.0, -104.5],
	["vecino_casa_12", "Casa de vecino 12", "ribera", -90.0, -49.8],
	["vecino_casa_13", "Casa de vecino 13", "viejo", -44.0, -9.0],
	["vecino_casa_14", "Casa de vecino 14", "puerta_sur", 108.0, -10.5],
]
const FE_SPAWNS := [
	["Barrio Viejo", -34.0, 1.0, -9.0, "viejo"],
	["Ribera", 0.0, 0.0, -49.8, "ribera"],
	["Puente Mayor", 0.0, 0.45, -33.0, "ribera"],
	["Mercado", 0.0, 3.6, -75.0, "mercado"],
	["Oficios", 0.0, 4.6, -104.5, "oficios"],
	["Campanas", 2.0, 7.6, -132.0, "campanas"],
	["Campanas altas", 0.0, 9.2, -165.0, "campanas"],
	["Colina alta", -12.5, 18.0, -270.0, "colina"],
	["Murallas Oeste", -147.4, 3.6, -78.0, "murallas"],
	["Murallas Este", 147.4, 3.6, -78.0, "murallas"],
	["Puerta Norte", 0.0, 18.0, -282.0, "colina"],
]
const FE_BARRIO_RUNE := {
	"puerta_sur": 0, "viejo": 5, "ribera": 3, "mercado": 2,
	"oficios": 4, "campanas": 1, "colina": 6, "murallas": 0,
}


func _fe_pick_lot(lots: Array, district: String, ax: float, az: float, used: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var bd := 1e12
	for l in lots:
		if str(l.get("district", "")) != district or used.has(str(l.get("id", ""))):
			continue
		var door = l.get("door", [0.0, 0.0])
		var d := Vector2(float(door[0]) - ax, float(door[1]) - az).length()
		if d < bd:
			bd = d
			best = l
	return best


func _fe_front(door: Array, y: float, facing: int) -> Array:
	var dx := 0.0
	var dz := 0.0
	match facing:
		0: dz = 1.2
		2: dx = 1.2
		4: dz = -1.2
		_: dx = -1.2
	return [float(door[0]) + dx, y, float(door[1]) + dz]


func _fe_block_id(x: float, z: float) -> String:
	var col := clampi(int(floor((x + 150.0) / 32.0)), 0, 9)
	var row := clampi(int(floor((z + 286.0) / 32.0)), 0, 9)
	return "b%02d" % (row * 10 + col)


func _build_fase_e(cfg: Dictionary, model: Dictionary, lots: Array) -> Dictionary:
	var city: Dictionary = cfg.get("city", {})
	var x0 := float(city.get("x0", -150.0))
	var z0 := float(city.get("z0", -286.0))
	var x1 := float(city.get("x1", 150.0))
	var z1 := float(city.get("z1", 14.0))
	var used := {}
	var visit: Array = []
	var all_defs: Array = []
	for sv in FE_SERVICES:
		all_defs.append({"id": sv[0], "name": sv[1], "kind": "servicio", "district": sv[2], "ax": sv[3], "az": sv[4]})
	for nb in FE_NEIGHBORS:
		all_defs.append({"id": nb[0], "name": nb[1], "kind": "vecino", "district": nb[2], "ax": nb[3], "az": nb[4]})
	var rune_i := 0
	for def in all_defs:
		var lot := _fe_pick_lot(lots, str(def["district"]), float(def["ax"]), float(def["az"]), used)
		if lot.is_empty():
			continue
		used[str(lot["id"])] = true
		var door: Array = lot.get("door", [0.0, 0.0])
		var fy := float(lot.get("floor_y", 0.0))
		var facing := int(lot.get("facing", 0.0))
		var rune := 0 if str(def["id"]) == "casa_kaelen" else rune_i % 7
		visit.append({
			"id": str(def["id"]), "name": str(def["name"]), "kind": str(def["kind"]),
			"district": str(def["district"]), "lot": str(lot["id"]),
			"door": [float(door[0]), fy, float(door[1])],
			"front": _fe_front(door, fy, facing),
			"facing": facing, "floor_y": fy,
			"rune": FE_RUNES[rune], "rune_name": str(FE_RUNES[rune]).capitalize(),
			"color": FE_RUNE_COLORS[rune], "interior_prepared": true,
		})
		if str(def["kind"]) == "servicio":
			rune_i += 1

	# Distritos y zonas de ambiente/musica
	var districts: Array = []
	for d in cfg.get("districts", []):
		var did := str(d.get("id", ""))
		var amb_base := "valdoria_voces"
		var amb_extra := "valdoria_campana" if did == "campanas" else ""
		districts.append({
			"id": did, "name": str(d.get("name", did)), "rects": d.get("rects", []),
			"palette": str(d.get("paving", "#9d978b")), "trees": d.get("trees", []),
			"flowers": d.get("flowers", []),
			"music": {"day": "valdoria_dia", "night": "valdoria_noche"},
			"ambience": {"base": amb_base, "extra": amb_extra, "profile": did},
			"rune": FE_RUNES[int(FE_BARRIO_RUNE.get(did, 0))],
			"rune_color": FE_RUNE_COLORS[int(FE_BARRIO_RUNE.get(did, 0))],
		})

	# Puntos de aparicion nuevos (los 10 preservados siguen primero en world.spots)
	var spawns: Array = []
	for sp in FE_SPAWNS:
		spawns.append({"name": sp[0], "x": float(sp[1]), "y": float(sp[2]), "z": float(sp[3]), "district": sp[4]})

	# Carteles de barrio y de tienda con sello runico
	var signs: Array = []
	var barrio_by_id := {}
	for d in districts:
		barrio_by_id[str(d["id"])] = d
	for sp in spawns:
		if not barrio_by_id.has(str(sp["district"])):
			continue
		var bd: Dictionary = barrio_by_id[str(sp["district"])]
		if str(sp["name"]) == "Puente Mayor":
			continue
		signs.append({
			"id": "sign_barrio_" + str(sp["district"]) + "_" + str(signs.size()),
			"type": "barrio", "text": str(bd["name"]), "barrio": str(sp["district"]),
			"rune": str(bd["rune"]), "color": str(bd["rune_color"]),
			"x": float(sp["x"]), "y": float(sp["y"]) + 3.1, "z": float(sp["z"]),
		})
	for v in visit:
		if str(v["kind"]) != "servicio":
			continue
		var fr: Array = v["front"]
		signs.append({
			"id": "sign_tienda_" + str(v["id"]), "type": "tienda", "text": str(v["name"]),
			"barrio": str(v["district"]), "rune": str(v["rune"]), "color": str(v["color"]),
			"x": float(v["door"][0]) + (float(fr[0]) - float(v["door"][0])) * 0.65,
			"y": float(v["door"][1]) + 2.75,
			"z": float(v["door"][2]) + (float(fr[2]) - float(v["door"][2])) * 0.65,
		})

	# Zonas de superficie (prioridad mayor gana; a igual prioridad, la ultima)
	var surfaces: Array = []
	var base_surf := {"colina": "hierba", "murallas": "tierra"}
	for d in cfg.get("districts", []):
		var did2 := str(d.get("id", ""))
		var base_prio := 9 if did2 == "murallas" else 5
		for r in d.get("rects", []):
			surfaces.append({"id": "barrio_" + did2, "surface": str(base_surf.get(did2, "piedra")), "priority": base_prio, "rect": r})
	for t in cfg.get("terraces", []):
		var tid := str(t.get("id", ""))
		var sf := "hierba" if tid.begins_with("colina") else "piedra"
		surfaces.append({"id": "terraza_" + tid, "surface": sf, "priority": 8, "rect": [t["x0"], t["z0"], t["x1"], t["z1"]]})
	for r in cfg.get("streets", []):
		surfaces.append({"id": "calle_" + str(r["id"]), "surface": "piedra", "priority": 30, "rect": [r["x0"], r["z0"], r["x1"], r["z1"]]})
	for pl in cfg.get("plazas", []):
		surfaces.append({"id": "plaza_" + str(pl["id"]), "surface": "piedra", "priority": 35, "rect": [pl["x0"], pl["z0"], pl["x1"], pl["z1"]]})
	for b in cfg.get("bridges", []):
		var bw := float(b["width"]) * 0.5
		surfaces.append({
			"id": "puente_" + str(b["id"]), "surface": "madera" if str(b["kind"]) == "madera" else "piedra",
			"priority": 45, "rect": [float(b["x"]) - bw, b["z0"], float(b["x"]) + bw, b["z1"]],
		})
	for sl in cfg.get("stairs", []) + cfg.get("ramps", []):
		surfaces.append({"id": "paso_" + str(sl["id"]), "surface": "piedra", "priority": 50, "rect": [sl["x0"], sl["z0"], sl["x1"], sl["z1"]]})
	var canal: Dictionary = cfg.get("canal", {})
	if not canal.is_empty():
		var cz0 := float(canal.get("z0", -37.0))
		var cz1 := float(canal.get("z1", -29.0))
		surfaces.append({"id": "orilla_norte_canal", "surface": "agua_poco_profunda", "priority": 60, "rect": [x0, cz0, x1, cz0 + 0.7]})
		surfaces.append({"id": "orilla_sur_canal", "surface": "agua_poco_profunda", "priority": 60, "rect": [x0, cz1 - 0.7, x1, cz1]})

	# Volumenes de transparencia por categorias
	var vols: Array = []
	for l in lots:
		var rr: Array = l.get("rect", [0.0, 0.0, 0.0, 0.0])
		var lx := (float(rr[0]) + float(rr[2])) * 0.5
		var lz := (float(rr[1]) + float(rr[3])) * 0.5
		var hx := maxf(0.5, (float(rr[2]) - float(rr[0])) * 0.5 + 0.35)
		var hz := maxf(0.5, (float(rr[3]) - float(rr[1])) * 0.5 + 0.35)
		var fy := float(l.get("floor_y", 0.0))
		var st := maxf(1.0, float(l.get("storeys", 1.0)))
		vols.append({"cat": "tejados", "id": str(l.get("id", "")), "block": _fe_block_id(lx, lz),
			"x": lx, "y": fy + st * 3.0 + 1.0, "z": lz, "hx": hx, "hy": 0.95, "hz": hz})
		if st >= 2.0:
			vols.append({"cat": "pisos_superiores", "id": str(l.get("id", "")), "block": _fe_block_id(lx, lz),
				"x": lx, "y": fy + 3.0 + (st - 1.0) * 1.5, "z": lz, "hx": maxf(0.4, hx - 0.6),
				"hy": maxf(1.0, (st - 1.0) * 1.5), "hz": maxf(0.4, hz - 0.6)})
	for tr in model.get("trees", []):
		var tx := float(tr.get("x", 0.0))
		var tz := float(tr.get("z", 0.0))
		var ty := float(tr.get("y", 0.0))
		var th := maxf(2.0, float(tr.get("h", 4.0)))
		vols.append({"cat": "arboles", "id": str(tr.get("kind", "arbol")), "block": _fe_block_id(tx, tz),
			"x": tx, "y": ty + th * 0.62, "z": tz, "hx": 1.7, "hy": th * 0.42, "hz": 1.7})
	for rw in model.get("retaining_walls", []):
		var rx := (float(rw["x0"]) + float(rw["x1"])) * 0.5
		var rz := (float(rw["z0"]) + float(rw["z1"])) * 0.5
		var rhx := maxf(0.4, (float(rw["x1"]) - float(rw["x0"])) * 0.5)
		var rhz := maxf(0.4, (float(rw["z1"]) - float(rw["z0"])) * 0.5)
		vols.append({"cat": "muros_altos", "id": str(rw.get("id", "")), "block": _fe_block_id(rx, rz),
			"x": rx, "y": (float(rw["y_low"]) + float(rw["y_high"])) * 0.5, "z": rz,
			"hx": rhx, "hy": maxf(0.5, (float(rw["y_high"]) - float(rw["y_low"])) * 0.5 + 0.2), "hz": rhz})

	# Datos de minimapa
	var mm_districts: Array = []
	for d in districts:
		var did3 := str(d["id"])
		mm_districts.append({
			"id": did3, "name": str(d["name"]), "rects": d["rects"],
			"color": str(barrio_by_id[did3]["palette"]),
			"rune": str(d["rune"]), "rune_color": str(d["rune_color"]),
		})
	var mm_visit: Array = []
	for v in visit:
		mm_visit.append({"id": str(v["id"]), "name": str(v["name"]), "kind": str(v["kind"]),
			"pos": [float(v["door"][0]), float(v["door"][2])], "barrio": str(v["district"])})
	var mm_spawns: Array = []
	for sp in spawns:
		mm_spawns.append({"name": str(sp["name"]), "pos": [float(sp["x"]), float(sp["z"])]})
	return {
		"version": "faseE-1",
		"city": {"bounds": [x0, z0, x1, z1], "preserved": cfg.get("preserved", {}).get("rect", [-14, -25, 14, 14])},
		"districts": districts,
		"spawns": spawns,
		"visitable": visit,
		"signs": signs,
		"surfaces": surfaces,
		"transparency": {
			"categories": ["arboles", "tejados", "muros_altos", "pisos_superiores"],
			"volumes": vols,
		},
		"minimap": {
			"bounds": [x0, z0, x1, z1],
			"districts": mm_districts,
			"streets": model.get("streets", []),
			"plazas": model.get("plazas", []),
			"canal": model.get("canal", {}),
			"bridges": model.get("bridges", []),
			"gates": model.get("gates", []),
			"visitable": mm_visit,
			"spawns": mm_spawns,
		},
		"ambient": {"max_neighbors": 40, "candidate_neighbors": 64, "animals": 12, "birds": 10, "network": false},
		"counts": {
			"districts": districts.size(), "spawns_new": spawns.size(),
			"visitable": visit.size(), "services": FE_SERVICES.size(), "neighbors": FE_NEIGHBORS.size(),
			"signs": signs.size(), "surfaces": surfaces.size(),
			"transparency_volumes": vols.size(),
		},
	}


func _build_manifest(cfg: Dictionary, source_sha: String, layout: Dictionary, model: Dictionary, variants_meta: Array, block_records: Array, stats: Dictionary, tri_total: int, tri_by_cat: Dictionary, tree_paths: Array, pot_rel: String, samples_meta: Array, campanas: Dictionary, eje: Dictionary, distritos: Dictionary, pd_built: Array, pd_limit: int) -> Dictionary:
	var lots: Array = layout["lots"]
	var out_lots: Array = []
	var type_count := {}
	var pal_count := {}
	var state_count := {}
	for lot in lots:
		var l: Dictionary = (lot as Dictionary).duplicate(true)
		out_lots.append(l)
		type_count[str(int(l["type"]))] = int(type_count.get(str(int(l["type"])), 0)) + 1
		pal_count[str(l["palette"])] = int(pal_count.get(str(l["palette"]), 0)) + 1
		state_count[str(l["state"])] = int(state_count.get(str(l["state"]), 0)) + 1
	var blocks_meta: Array = []
	for rec in block_records:
		var m: Dictionary = rec["meta"]
		blocks_meta.append({
			"id": str(m["id"]), "index": int(m["index"]), "col": int(m["col"]), "row": int(m["row"]),
			"rect": [m["x0"], m["z0"], m["x1"], m["z1"]], "floor_y": m["floor_y"],
			"mesh": rec["mesh_path"], "tris": int(rec["tris"]), "cats": rec["cats"],
			"trees": (rec["trees"] as Array).size(), "pots": (rec["pots"] as Array).size(),
		})
	var spawns: Array = cfg.get("preserved_spawns", [])
	var manifest := {
		"version": "faseD-1",
		"phase": "D",
		"name": str(cfg.get("name", "Valdoria rehecha")),
		"seed": int(cfg.get("seed", 0)),
		"source": "game/city_config.json",
		"source_sha256": source_sha,
		"city": cfg.get("city", {}),
		"budgets": cfg.get("budgets", {}),
		"preserved": cfg.get("preserved", {}),
		"preserved_spawns": spawns,
		"counts": {
			"lots": out_lots.size(),
			"per_district": layout["per_district"],
			"per_type": type_count,
			"per_palette": pal_count,
			"per_state": state_count,
			"variants_used": int(layout["variants_used"]),
			"variants_defined": variants_meta.size(),
			"conflicts": int(layout["conflicts"]),
			"blocks": blocks_meta.size(),
			"trees": int(stats["trees"]),
			"pots": int(stats["pots"]),
			"lights": int(stats["omni_lights"]),
			"solids": (model["solids"] as Array).size(),
			"retaining_walls": (model["retaining_walls"] as Array).size(),
			"perimeter_walls": (model["perimeter_walls"] as Array).size(),
			"floors": (model["floors"] as Array).size(),
			"land_floors": (model["land_floors"] as Array).size(),
			"stairs": (model["slopes"] as Array).size(),
			"bridges": (model["bridges"] as Array).size(),
			"campanas_houses": (campanas.get("houses", []) as Array).size(),
			"campanas_tris": int(campanas.get("tris", 0)),
			"campanas_street_props": int(campanas.get("street_props_total", 0)),
			"campanas_trees": int(campanas.get("trees_total", 0)),
			"campanas_pots": int(campanas.get("pots_total", 0)),
			"fase_d_items": pd_built.size(),
			"fase_d_districts": distritos.size(),
			"fase_d_houses": _sum_district_houses(distritos),
			"fase_d_eje_houses": (eje.get("houses", []) as Array).size(),
			"fase_d_eje_tris": int(eje.get("tris", 0)),
			"fase_d_tris": _sum_district_tris(distritos),
		},
		"variants": variants_meta,
		"lots": out_lots,
		"terrain": {
			"terraces": cfg.get("terraces", []),
			"canal": model["canal"],
			"floors": model["floors"],
			"land_floors": model["land_floors"],
			"slopes": model["slopes"],
			"bridges": model["bridges"],
			"retaining_walls": model["retaining_walls"],
			"perimeter_walls": model["perimeter_walls"],
			"gates": model["gates"],
			"streets": model["streets"],
			"plazas": model["plazas"],
			"solids": model["solids"],
			"trees": model["trees"],
			"pots": model["pots"],
			"lights": model["lights"],
			"blocks": blocks_meta,
			"spawns": spawns,
		},
		"scene": {
			"scene": "res://city/city.tscn",
			"samples": "res://city/samples.tscn",
			"nodes": int(stats["nodes"]),
			"mesh_nodes": int(stats["meshes"]),
			"multimeshes": int(stats["multimeshes"]),
			"occluders": int(stats["occluders"]),
			"omni_lights": int(stats["omni_lights"]),
			"static_bodies": int(stats["static_bodies"]),
			"collision_shapes": int(stats["collision_shapes"]),
			"triangles": tri_total,
			"triangles_by_cat": tri_by_cat,
			"mesh_resources": block_records.size(),
			"tree_meshes": tree_paths,
			"pot_mesh": pot_rel,
		},
		"samples": samples_meta,
		"campanas": campanas,
		"fase_d": _build_fase_d(cfg, eje, distritos, pd_built, pd_limit),
		"fase_e": _build_fase_e(cfg, model, out_lots),
	}
	return manifest
