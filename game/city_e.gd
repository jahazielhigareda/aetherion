extends RefCounted
# Valdoria rehecha — Fase E: datos y utilidades de integración.
# Lee city_meta.json (bloque fase_e) y city_config.json; no genera geometría.
# - Navegación y colisión: aplica suelos, rampas, escaleras y sólidos al world en memoria.
# - Superficies y zonas de música/ambiente por barrio.
# - Volúmenes de transparencia por categoría (árboles, tejados, muros altos, pisos superiores).
# - Puntos de aparición nuevos, 25 casas visitables, carteles con sellos rúnicos y minimapa.

const META_PATH := "res://city_meta.json"
const CFG_PATH := "res://city_config.json"
const SCENE_PATH := "res://city/city.tscn"
const OLD_HOUSE_NAMES := [
	"Herrería", "Tienda", "Taberna", "Posada", "Mercado",
	"Casa del panadero", "Casa del alcalde", "Casa de la anciana",
]
const TRANSPARENCY_CATS := ["arboles", "tejados", "muros_altos", "pisos_superiores"]

static var _loaded := false
static var _meta: Dictionary = {}
static var _cfg: Dictionary = {}
static var _fe: Dictionary = {}
static var _surfaces: Array = []
static var _vis_by_id: Dictionary = {}
static var _district_by_id: Dictionary = {}


static func reload() -> void:
	_loaded = false
	_meta = {}
	_cfg = {}
	_fe = {}
	_surfaces = []
	_vis_by_id = {}
	_district_by_id = {}
	_ensure()


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	var mt := FileAccess.get_file_as_string(META_PATH)
	var ct := FileAccess.get_file_as_string(CFG_PATH)
	var m = JSON.parse_string(mt) if mt != "" else null
	var c = JSON.parse_string(ct) if ct != "" else null
	_meta = m if m is Dictionary else {}
	_cfg = c if c is Dictionary else {}
	_fe = _meta.get("fase_e", {}) if _meta.get("fase_e", {}) is Dictionary else {}
	_surfaces = []
	for s in _fe.get("surfaces", []):
		if s is Dictionary:
			_surfaces.append(s)
	_surfaces.sort_custom(func(a, b): return float(a.get("priority", 0.0)) > float(b.get("priority", 0.0)))
	_vis_by_id = {}
	for v in _fe.get("visitable", []):
		if v is Dictionary:
			_vis_by_id[str(v.get("id", ""))] = v
	_district_by_id = {}
	for d in _fe.get("districts", []):
		if d is Dictionary:
			_district_by_id[str(d.get("id", ""))] = d


static func meta() -> Dictionary:
	_ensure()
	return _meta


static func cfg() -> Dictionary:
	_ensure()
	return _cfg


static func fe() -> Dictionary:
	_ensure()
	return _fe


static func has_data() -> bool:
	return not fe().is_empty()


static func bounds() -> Rect2:
	_ensure()
	var b = fe().get("city", {}).get("bounds", [-150.0, -286.0, 150.0, 14.0])
	if b is Array and b.size() >= 4:
		return Rect2(float(b[0]), float(b[1]), float(b[2]) - float(b[0]), float(b[3]) - float(b[1]))
	return Rect2(-150.0, -286.0, 300.0, 300.0)


static func preserved_rect() -> Rect2:
	_ensure()
	var p = fe().get("city", {}).get("preserved", [-14.0, -25.0, 14.0, 14.0])
	if p is Array and p.size() >= 4:
		return Rect2(float(p[0]), float(p[1]), float(p[2]) - float(p[0]), float(p[3]) - float(p[1]))
	return Rect2(-14.0, -25.0, 28.0, 39.0)


# Interior de la ciudad nueva (incluye el casco preservado y el Camino Sur hasta z=26).
static func in_city(x: float, z: float) -> bool:
	if is_nan(x) or is_nan(z) or is_inf(x) or is_inf(z):
		return false
	var b := bounds()
	return x >= b.position.x - 0.001 and x <= b.end.x + 0.001 and z >= b.position.y - 0.001 and z <= 26.0


static func in_preserved(x: float, z: float) -> bool:
	return preserved_rect().has_point(Vector2(x, z))


static func district_at(x: float, z: float) -> String:
	_ensure()
	var b := bounds()
	if not (x >= b.position.x - 0.001 and x <= b.end.x + 0.001 and z >= b.position.y - 0.001 and z <= 26.001):
		return ""
	# Las franjas de Murallas (oeste/este) se superponen en z con Campanas, Oficios,
	# Mercado y Colina; se comprueban primero para que el barrio sea Murallas.
	var order: Array = []
	for d in fe().get("districts", []):
		if d is Dictionary and str(d.get("id", "")) == "murallas":
			order.append(d)
	for d in fe().get("districts", []):
		if d is Dictionary and str(d.get("id", "")) != "murallas":
			order.append(d)
	for d in order:
		for r in d.get("rects", []):
			if r is Array and r.size() >= 4:
				if x >= float(r[0]) - 0.001 and x <= float(r[2]) + 0.001 and z >= float(r[1]) - 0.001 and z <= float(r[3]) + 0.001:
					return str(d.get("id", ""))
	# Franjas entre distritos: muelle/canal (Ribera) y casco antiguo (Viejo).
	if z >= -37.0 and z < -25.0:
		return "ribera"
	if z >= -25.0:
		return "viejo"
	return ""


static func district(id: String) -> Dictionary:
	_ensure()
	return _district_by_id.get(id, {})


static func district_name(id: String) -> String:
	return str(district(id).get("name", id))


# Zona de ambiente/musica del barrio en (x, z); {} fuera de la ciudad.
static func zone_at(x: float, z: float) -> Dictionary:
	var did := district_at(x, z)
	if did == "":
		return {}
	var d := district(did)
	if d.is_empty():
		return {}
	return {
		"barrio": did, "name": str(d.get("name", did)),
		"music": d.get("music", {}), "ambience": d.get("ambience", {}),
		"rune": str(d.get("rune", "")), "rune_color": str(d.get("rune_color", "")),
	}


# Superficie de paso en la ciudad nueva: {surface, zone} o {} si no aplica.
static func surface_at(x: float, z: float) -> Dictionary:
	_ensure()
	if _surfaces.is_empty() or not in_city(x, z) or z > 14.0:
		return {}
	if in_preserved(x, z):
		return {}
	for s in _surfaces:
		var r = s.get("rect", [])
		if r is Array and r.size() >= 4:
			if x >= float(r[0]) and x <= float(r[2]) and z >= float(r[1]) and z <= float(r[3]):
				return {"surface": str(s.get("surface", "piedra")), "zone": str(s.get("id", ""))}
	return {}


static func visitable_list() -> Array:
	_ensure()
	var out: Array = []
	for v in fe().get("visitable", []):
		if v is Dictionary:
			out.append(v)
	return out


static func visitable(id: String) -> Dictionary:
	_ensure()
	return _vis_by_id.get(id, {})


static func is_visitable(id: String) -> bool:
	_ensure()
	return _vis_by_id.has(id)


static func visitable_name(id: String) -> String:
	var v := visitable(id)
	return str(v.get("name", id)) if not v.is_empty() else ""


static func nearest_visitable(x: float, z: float, reach: float) -> String:
	_ensure()
	var best := ""
	var bd := reach
	for v in fe().get("visitable", []):
		if not (v is Dictionary):
			continue
		var f = v.get("front", [])
		if not (f is Array and f.size() >= 3):
			continue
		var d := Vector2(float(f[0]) - x, float(f[2]) - z).length()
		if d <= bd:
			bd = d
			best = str(v.get("id", ""))
	return best


static func signs() -> Array:
	_ensure()
	var out: Array = []
	for s in fe().get("signs", []):
		if s is Dictionary:
			out.append(s)
	return out


static func transparency_volumes() -> Array:
	_ensure()
	var out: Array = []
	for v in fe().get("transparency", {}).get("volumes", []):
		if v is Dictionary:
			out.append(v)
	return out


static func minimap_data() -> Dictionary:
	_ensure()
	return fe().get("minimap", {})


static func new_spawns() -> Array:
	_ensure()
	var out: Array = []
	for s in fe().get("spawns", []):
		if s is Dictionary:
			out.append(s)
	return out


static func color_from_hex(h: String) -> Color:
	var s := h.strip_edges()
	if s.begins_with("#"):
		s = s.substr(1)
	if s.length() == 6:
		return Color(s)
	return Color("d9b56a")


# ---------- Integración con world (suelos, sólidos, apariciones) ----------

# Marca las 8 casas viejas del bloque base como sustituidas: se oculta su pintado y
# dejan de bloquear (top = y) sin cambiar los índices de world.solids.
static func mark_old_houses(world: Dictionary) -> Array:
	var idxs: Array = []
	var solids = world.get("solids", [])
	if not (solids is Array):
		return idxs
	for i in solids.size():
		var s = solids[i]
		if s is Dictionary and str(s.get("name", "")) in OLD_HOUSE_NAMES:
			s["disabled"] = true
			s["replaced_by_city"] = true
			s["top"] = float(s.get("y", 0.0))
			idxs.append(i)
	return idxs


# Añade al world en memoria los suelos, escaleras, rampas, sólidos y puntos de aparición
# de la ciudad nueva. Los 5 suelos y los 10 puntos originales conservan su índice.
static func register_world(world: Dictionary, town = null) -> Dictionary:
	_ensure()
	if not world.has("floors") or not (world["floors"] is Array):
		world["floors"] = []
	if not world.has("solids") or not (world["solids"] is Array):
		world["solids"] = []
	if not world.has("spots") or not (world["spots"] is Array):
		world["spots"] = []
	if world.has("_city_e"):
		return world["_city_e"]
	var old_idxs: Array = []
	if town != null and town.get("old_house_indices") != null:
		old_idxs = town.old_house_indices
	else:
		old_idxs = mark_old_houses(world)
	var info := {"base_floors": world["floors"].size(), "base_solids": world["solids"].size(), "old_houses": old_idxs}
	var t: Dictionary = _meta.get("terrain", {})
	var added_floors := 0
	for f in t.get("floors", []):
		if not (f is Dictionary):
			continue
		var fl := {
			"name": str(f.get("name", "")), "type": str(f.get("type", "land")),
			"x": float(f.get("x", 0.0)), "z": float(f.get("z", 0.0)),
			"X": float(f.get("X", 0.0)), "Z": float(f.get("Z", 0.0)),
			"y": float(f.get("y", 0.0)),
			"axis": str(f.get("axis", "")), "end": float(f.get("end", f.get("y", 0.0))),
			"thickness": float(f.get("thickness", 0.65)),
		}
		world["floors"].append(fl)
		added_floors += 1
	# Pasarelas de apoyo en el muelle (Fase E): rodean los extremos de los pretiles de las
	# escaleras del canal para conectar escaleras, muelle y puentes sin atravesar muros.
	for lg in [
		[-8.8, -4.0, "e_apoyo_canal_oeste_core"], [4.0, 8.8, "e_apoyo_canal_este_core"],
		[-21.0, -16.5, "e_apoyo_muelle_oeste"], [16.5, 21.0, "e_apoyo_muelle_este"],
	]:
		world["floors"].append({
			"name": str(lg[2]), "type": "land", "x": float(lg[0]), "z": -31.0,
			"X": float(lg[1]), "Z": -29.0, "y": 0.0, "axis": "", "end": 0.0, "thickness": 0.4,
		})
		added_floors += 1
	var added_solids := 0
	for s in t.get("solids", []):
		if not (s is Dictionary):
			continue
		var sd := {
			"kind": str(s.get("kind", "casa")), "name": str(s.get("name", "")),
			"x": float(s.get("x", 0.0)), "z": float(s.get("z", 0.0)),
			"X": float(s.get("X", 0.0)), "Z": float(s.get("Z", 0.0)),
			"y": float(s.get("y", 0.0)), "top": float(s.get("top", 0.0)),
		}
		world["solids"].append(sd)
		added_solids += 1
	var added_spots := 0
	var have := {}
	for sp in world["spots"]:
		if sp is Array and sp.size() >= 4:
			have["%s|%.2f|%.2f" % [str(sp[0]), float(sp[1]), float(sp[2])]] = true
	for sp in new_spawns():
		var key := "%s|%.2f|%.2f" % [str(sp.get("name", "")), float(sp.get("x", 0.0)), float(sp.get("z", 0.0))]
		if have.has(key):
			continue
		world["spots"].append([str(sp.get("name", "")), float(sp.get("x", 0.0)), float(sp.get("z", 0.0)), float(sp.get("y", 0.0))])
		have[key] = true
		added_spots += 1
	info["added_floors"] = added_floors
	info["added_solids"] = added_solids
	info["added_spots"] = added_spots
	world["_city_e"] = info
	return info


static func solid_disabled(s) -> bool:
	return s is Dictionary and bool(s.get("disabled", false))


# ---------- Construcción visual de carteles, placas y puertas visitables ----------

static func _sign_material(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("2a2118")
	m.roughness = 0.78
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 0.35
	return m


static func _gold_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("d9b56a")
	m.metallic = 0.35
	m.roughness = 0.42
	return m


# Crea los carteles de barrio y de tienda y las placas de las 14 casas de vecino.
# Devuelve la raíz con los nodos nuevos (los carteles no entran en city.tscn).
static func build_signs(parent: Node3D, with_vecinos: bool = true) -> Node3D:
	_ensure()
	var root := Node3D.new()
	root.name = "Carteles"
	parent.add_child(root)
	var gold := _gold_material()
	var count := 0
	for s in signs():
		var col := color_from_hex(str(s.get("color", "#d9b56a")))
		var node := Node3D.new()
		node.name = "Cartel_%s" % str(s.get("id", str(count)))
		node.position = Vector3(float(s.get("x", 0.0)), float(s.get("y", 0.0)), float(s.get("z", 0.0)))
		root.add_child(node)
		var is_barrio := str(s.get("type", "")) == "barrio"
		var plaque := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.35 if is_barrio else 1.95, 0.62 if is_barrio else 0.52, 0.10)
		plaque.mesh = bm
		plaque.material_override = _sign_material(col)
		plaque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(plaque)
		var edge := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(bm.size.x + 0.10, 0.07, 0.14)
		edge.mesh = em
		edge.material_override = gold
		edge.position = Vector3(0, bm.size.y * 0.5, 0)
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(edge)
		var lbl := Label3D.new()
		lbl.name = "Texto"
		lbl.text = "◆ %s" % str(s.get("text", ""))
		lbl.font_size = 48 if is_barrio else 40
		lbl.pixel_size = 0.0072 if is_barrio else 0.0064
		lbl.outline_size = 12
		lbl.modulate = col
		lbl.outline_modulate = Color(0.08, 0.07, 0.05, 0.96)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = false
		lbl.position = Vector3(0, 0, 0.08)
		node.add_child(lbl)
		count += 1
	if with_vecinos:
		for v in visitable_list():
			if str(v.get("kind", "")) != "vecino":
				continue
			var col2 := color_from_hex(str(v.get("color", "#d9b56a")))
			var fr = v.get("front", [0.0, 0.0, 0.0])
			var node2 := Node3D.new()
			node2.name = "Visitable_%s" % str(v.get("id", ""))
			node2.position = Vector3(float(fr[0]), float(fr[1]) + 2.15, float(fr[2]))
			root.add_child(node2)
			var plate := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.42, 0.42, 0.07)
			plate.mesh = pm
			plate.material_override = _sign_material(col2)
			plate.rotation.z = PI * 0.25
			plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node2.add_child(plate)
			var lbl2 := Label3D.new()
			lbl2.name = "Texto"
			lbl2.text = "◆ %s" % str(v.get("name", ""))
			lbl2.font_size = 32
			lbl2.pixel_size = 0.0058
			lbl2.outline_size = 10
			lbl2.modulate = col2
			lbl2.outline_modulate = Color(0.08, 0.07, 0.05, 0.96)
			lbl2.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lbl2.position = Vector3(0, 0.8, 0)
			node2.add_child(lbl2)
			count += 1
	root.set_meta("signs_count", count)
	return root
