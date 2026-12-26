extends Node3D
## Mejoras visuales del mapa: texturas y colores, detalle de casas, puestos y props,
## estanque con agua animada, aldeanos, animales y particulas ambientales.

const GameData = preload("res://game_data.gd")
const Neighbors = preload("res://neighbors.gd")
const CityE = preload("res://city_e.gd")

# Valdoria (Fase E visual): arquitectura tradicional china.
# Muros encalados cálidos (blanco Jiangnan / crema) y tejas cerámicas gris azuladas.
const VALDORIA_WALL_TINTS := [
	Color(0.98, 0.95, 0.88), Color(0.95, 0.91, 0.83), Color(0.93, 0.93, 0.88),
	Color(0.97, 0.92, 0.85), Color(0.91, 0.92, 0.90), Color(0.99, 0.94, 0.84),
]
const VALDORIA_ROOF_TINTS := [
	Color(0.52, 0.60, 0.68), Color(0.42, 0.50, 0.58), Color(0.58, 0.63, 0.68),
	Color(0.38, 0.47, 0.54), Color(0.49, 0.56, 0.62), Color(0.44, 0.52, 0.60),
]
const VALDORIA_LANTERN_COLORS := {
	"red": Color("ff5a45"),
	"white": Color("ffe6a8"),
	"off": Color("232a36"),
	"sealed": Color("9a7cff"),
}
const VALDORIA_LANTERN_ENERGY := {"red": 1.7, "white": 1.25, "sealed": 1.45, "off": 0.0}
const VALDORIA_DOOR_OPEN := -1.05
# Estilos de las 12 casas (casas grandes, mínimo 208 m²): pisos variados (1, 2, 3 y 4 pisos)
# con su altura de planta ya escalada para fachadas de 16–18 m.
const VALDORIA_HOUSE_STYLES := {
	"elyra": {"floors": 1, "tier_h": 2.00},
	"bao": {"floors": 1, "tier_h": 2.00},
	"chen": {"floors": 1, "tier_h": 2.00},
	"pareja_puente": {"floors": 1, "tier_h": 2.00},
	"mei_abuela": {"floors": 2, "tier_h": 3.15},
	"hao": {"floors": 2, "tier_h": 3.15},
	"lyria": {"floors": 2, "tier_h": 3.15},
	"mei_tejedora": {"floors": 2, "tier_h": 3.15},
	"wen": {"floors": 2, "tier_h": 3.30},
	"theron": {"floors": 3, "tier_h": 2.85},
	"nyssara": {"floors": 3, "tier_h": 2.85},
	"lin": {"floors": 4, "tier_h": 2.25},
}
# Palacio de Valdoria: huella en el bloque noroeste (x, z, ancho, fondo con escalinata),
# ampliada 2,5 veces respecto al diseño anterior (el nodo del palacio va escalado 2,5).
const VALDORIA_PALACE_RECT := Rect2(-74.25, 82.5, 40.0, 22.75)
# Puerta del palacio: identificador de interior, punto de llamada junto al pie de la escalinata
# (dentro de DOOR_REACH desde la calle) y centro de la puerta doble (para el clic en el mundo).
const VALDORIA_PALACE_ID := "palacio"
const VALDORIA_PALACE_DOOR_POS := Vector3(-54.25, 0.0, 104.6)
const VALDORIA_PALACE_CLICK_POS := Vector3(-54.25, 5.6, 100.15)
# Hueco libre de la puerta norte (x ±7.0); a cada lado van los bastiones y la muralla.
const VALDORIA_GATE_CLEAR := 7.0
# Zonas verdes de Valdoria (parque del este y bosque del suroeste): tienen decoración propia.
const VALDORIA_PARK_RECTS := [Rect2(33.5, 84.0, 25.0, 19.5), Rect2(-77.0, 170.8, 49.0, 19.0)]

const POND_CENTER := Vector2(6.0, 47.5)
const POND_RX := 4.6
const POND_RZ := 3.4
const DOCK_RECT := Rect2(0.62, 47.12, 2.5, 1.16)
const DOCK_Y := 0.275
const BLOCK_CELL := 4.0

const WALLS := {
	"Campanario": ["stone", Color(0.95, 0.9, 0.8), 0.4],
	"Casa del alcalde": ["plaster", Color(1.0, 0.96, 0.85), 0.45],
	"Casa de la anciana": ["plaster", Color(0.87, 0.94, 0.86), 0.45],
	"Herrería": ["stone", Color(0.85, 0.82, 0.77), 0.42],
	"Tienda": ["plaster", Color(1.0, 0.92, 0.76), 0.45],
	"Taberna": ["plaster", Color(0.97, 0.84, 0.64), 0.45],
	"Posada": ["plaster", Color(0.86, 0.93, 0.98), 0.45],
	"Mercado": ["plaster", Color(0.96, 0.83, 0.71), 0.45],
	"Casa del panadero": ["plaster", Color(0.99, 0.89, 0.79), 0.45],
	"Torreón oeste": ["stone", Color(0.84, 0.81, 0.76), 0.4],
	"Torreón este": ["stone", Color(0.84, 0.81, 0.76), 0.4],
	"Muralla oeste": ["stone", Color(0.84, 0.81, 0.76), 0.36],
	"Muralla este": ["stone", Color(0.84, 0.81, 0.76), 0.36],
	"Fuente": ["stone", Color(0.95, 0.92, 0.85), 0.5],
	"Molino": ["plaster", Color(0.98, 0.94, 0.86), 0.45],
	"Torre vigía": ["stone", Color(0.87, 0.84, 0.78), 0.4],
}
const ROOFS := {
	"Campanario": ["slate", Color(0.92, 0.97, 1.0)],
	"Casa del alcalde": ["roof", Color(1.0, 0.78, 0.64)],
	"Casa de la anciana": ["roof", Color(0.9, 0.74, 0.7)],
	"Herrería": ["roof", Color(0.92, 0.68, 0.58)],
	"Tienda": ["roof", Color(1.0, 0.82, 0.66)],
	"Taberna": ["roof", Color(0.95, 0.68, 0.52)],
	"Posada": ["slate", Color(0.92, 0.96, 1.0)],
	"Mercado": ["roof", Color(1.0, 0.8, 0.62)],
	"Casa del panadero": ["roof", Color(0.98, 0.76, 0.6)],
	"Torreón oeste": ["slate", Color(0.9, 0.95, 1.0)],
	"Torreón este": ["slate", Color(0.9, 0.95, 1.0)],
	"Molino": ["roof", Color(1.0, 0.8, 0.64)],
	"Torre vigía": ["slate", Color(0.88, 0.93, 1.0)],
}
const FACES := {
	"Casa del alcalde": "+z", "Casa de la anciana": "+z", "Campanario": "+z",
	"Herrería": "+x", "Tienda": "+x", "Taberna": "+x",
	"Posada": "-x", "Mercado": "-x", "Casa del panadero": "-x",
	"Molino": "-x", "Torre vigía": "+x",
}
const DOOR_U := {
	"Casa del alcalde": 0.42, "Casa de la anciana": 0.6, "Campanario": 0.5,
	"Herrería": 0.5, "Tienda": 0.55, "Taberna": 0.45,
	"Posada": 0.5, "Mercado": 0.52, "Casa del panadero": 0.48,
	"Molino": 0.5, "Torre vigía": 0.5,
}
const SIGNS := {
	"Herrería": "Herrería", "Tienda": "Tienda", "Taberna": "Taberna",
	"Posada": "Posada", "Mercado": "Mercado", "Casa del panadero": "Panadería",
	"Molino": "Molino", "Torre vigía": "Vigía",
}
const AWNING := {
	"Tienda": [Color("b8452f"), Color("f3e6cc")],
	"Taberna": [Color("9a3232"), Color("f0dcae")],
	"Mercado": [Color("3a7d86"), Color("f3ecd8")],
	"Casa del panadero": [Color("d99a3a"), Color("f6efdc")],
	"Posada": [Color("45618f"), Color("f1ecdf")],
	"Herrería": [Color("6e5238"), Color("e8dcc2")],
}
const BANNER := {
	"Taberna": Color("8e2f2f"), "Posada": Color("3c5688"),
	"Mercado": Color("2f7078"), "Herrería": Color("5a4430"),
}
const FLOWER_COLS := [Color("e8607a"), Color("f2c14e"), Color("f5f1e6"), Color("a678de"), Color("e85a3c"), Color("7ec8f0")]
# altura del tejado sobre la pared (s.top incluye el tejado)
const ROOF_H := {
	"Campanario": 3.16, "Casa del alcalde": 1.55, "Casa de la anciana": 1.46,
	"Herrería": 1.43, "Tienda": 1.3, "Taberna": 1.61, "Posada": 1.74,
	"Mercado": 1.36, "Casa del panadero": 1.49, "Molino": 2.79, "Torre vigía": 2.48,
}

var world: Dictionary
var geometry: Node3D
var life
var rng := RandomNumberGenerator.new()
var t := 0.0
var tex_cache := {}
var window_mat: StandardMaterial3D
var lantern_mat: StandardMaterial3D
var water_mat: ShaderMaterial
var npcs: Array = []
var chickens: Array = []
var butterflies: Array = []
var birds: Array = []
var smoke_fx: Array = []
var mill_rotor: Node3D
var fires: Array = []
var sheep: Array = []
var placed: Array = []
var blockers: Array = []
var _block_grid: Dictionary = {}
var _block_grid_count := -1
var snow_mat: StandardMaterial3D
var puddle_mat: ShaderMaterial
var mist_mat: StandardMaterial3D
var ground_mats: Array = []
var puddle_pts: Array = []
var puddle_shapes: Array = []
var mists: Array = []
var splashes: GPUParticles3D
var snowman: Node3D
var wet_ground := 0.0
var puddle := 0.0
var snow_cover := 0.0
var pollen: GPUParticles3D
var leaves: GPUParticles3D
var villager_frames: Array = []
var npcs_named := {}
var valdoria_root: Node3D
var valdoria_houses := {}
var valdoria_palace_glow: StandardMaterial3D
var valdoria_npcs := {}
var valdoria_state: Dictionary = {}
var _valdoria_registered := false
var city_root: Node3D
var city_pop_root: Node3D
var city_population: Array = []
var city_animals: Array = []
var city_birds: Array = []
var city_pop_t := 0.0
var old_house_indices: Array = []
var _city_land_floors: Array = []
var _city_solid_list: Array = []
var _city_floor_cache: Dictionary = {}
var _city_free_cache: Dictionary = {}
var _city_pop_rank_pos := Vector2(99999.0, 99999.0)
var _city_pop_active_set: Dictionary = {}
var _city_pop_move_acc := 0.0

func setup(p_world: Dictionary, p_geometry: Node3D, p_life) -> void:
	world = p_world
	geometry = p_geometry
	life = p_life
	rng.seed = 20261222
	_register_valdoria_world()
	puddle_pts.clear()
	puddle_shapes.clear()
	window_mat = StandardMaterial3D.new()
	window_mat.albedo_color = Color("233348")
	window_mat.roughness = 0.25
	window_mat.emission_enabled = true
	window_mat.emission = Color("ffc46b")
	window_mat.emission_energy_multiplier = 0.15
	lantern_mat = StandardMaterial3D.new()
	lantern_mat.albedo_color = Color("ffd794")
	lantern_mat.emission_enabled = true
	lantern_mat.emission = Color("ffbe6a")
	lantern_mat.emission_energy_multiplier = 1.2
	snow_mat = StandardMaterial3D.new()
	snow_mat.albedo_color = Color(0.93, 0.96, 1.0, 0.0)
	snow_mat.roughness = 0.88
	snow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat = StandardMaterial3D.new()
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.albedo_color = Color(0.86, 0.9, 0.93, 0.0)
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.disable_receive_shadows = true
	puddle_mat = ShaderMaterial.new()
	puddle_mat.shader = load("res://shaders/puddle.gdshader")
	for path in ["res://assets/villager_blue.png", "res://assets/villager_red.png", "res://assets/villager_purple.png", "res://assets/villager_cream.png", "res://assets/villager_gray.png"]:
		villager_frames.append(build_walker_frames(path))
	restyle_map()
	var det := Node3D.new()
	det.name = "Detalles"
	add_child(det)
	build_town_details(det)
	build_props_extra(det)
	build_fountain(det)
	build_village_fill(det)
	build_fields_fill(det)
	build_weather_details(det)
	build_pond()
	build_city_nueva()
	build_ambient_fx()
	build_villagers()
	build_animals()
	var env_w := OS.get_environment("SHOT_WEATHER")
	if env_w == "lluvia" or env_w == "tormenta":
		wet_ground = 1.0
		puddle = 1.0
	elif env_w == "nieve":
		snow_cover = 1.0

# ---------- utilidades ----------

func mat(color: Color, rough := 0.9, emission := Color(0, 0, 0), energy := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	return m

func tex_mat(tex: String, tint: Color, scale: float, rough := 0.9) -> StandardMaterial3D:
	var key := "%s|%s|%.2f|%.2f" % [tex, tint.to_html(false), scale, rough]
	if tex_cache.has(key):
		return tex_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/tex/%s.png" % tex)
	m.albedo_color = tint
	m.roughness = rough
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	tex_cache[key] = m
	return m

func ground_mat(tex_name: String, tint: Color, scale: float, rough := 0.9) -> ShaderMaterial:
	var key := "g|%s|%s|%.2f|%.2f" % [tex_name, tint.to_html(false), scale, rough]
	if tex_cache.has(key):
		return tex_cache[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ground.gdshader")
	m.set_shader_parameter("base_tex", load("res://assets/tex/%s.png" % tex_name))
	m.set_shader_parameter("snow_tex", load("res://assets/tex/%s_snow.png" % tex_name))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("tex_scale", scale)
	m.set_shader_parameter("roughness_base", rough)
	m.set_shader_parameter("snow", 0.0)
	m.set_shader_parameter("wet", 0.0)
	tex_cache[key] = m
	return m

func add_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot_y := 0.0, rough := 0.9, material: Material = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material if material != null else mat(color, rough)
	m.position = pos
	m.rotation.y = rot_y
	parent.add_child(m)
	return m

func add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, color: Color, rot := Vector3.ZERO, rough := 0.9) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bot
	mesh.height = h
	mesh.radial_segments = 10
	mesh.rings = 2
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat(color, rough)
	m.position = pos
	m.rotation = rot
	parent.add_child(m)
	return m

func add_sphere(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, rough := 0.9) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 5
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat(color, rough)
	m.position = pos
	parent.add_child(m)
	return m

func floor_y(x: float, z: float) -> float:
	for f in world.floors:
		if f.get("type", "land") == "stairs":
			continue
		if x >= f.x and x <= f.X and z >= f.z and z <= f.Z:
			return float(f.y)
	return 0.0

# ---------- texturas y colores del mapa ----------

func solid_material(s: Dictionary) -> Material:
	var nm := String(s.get("name", ""))
	if s.kind == "tree":
		return tex_mat("bark", Color(0.85, 0.8, 0.72), 0.7)
	if nm == "Roca":
		return tex_mat("rock", Color(0.88, 0.88, 0.84), 0.45)
	if WALLS.has(nm):
		var w: Array = WALLS[nm]
		return tex_mat(w[0], w[1], w[2], 0.92)
	return tex_mat("plaster", Color(1.0, 0.95, 0.85), 0.45)

func roof_material(s: Dictionary) -> Material:
	var nm := String(s.get("name", ""))
	if ROOFS.has(nm):
		var r: Array = ROOFS[nm]
		return tex_mat(r[0], r[1], 0.55, 0.8)
	return tex_mat("roof", Color(1.0, 0.78, 0.62), 0.55, 0.8)

func restyle_map() -> void:
	for m in geometry.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name)
		var material: Material = null
		var parts := n.split("_")
		if (n.begins_with("Solid_") or n.begins_with("Roof_") or n.begins_with("Trim_")) and parts.size() > 1:
			if parts[1].to_int() in old_house_indices:
				(m as MeshInstance3D).visible = false
				continue
		if n.begins_with("Floor_") and parts.size() > 1:
			match parts[1].to_int():
				0: material = ground_mat("cobble", Color(1.0, 0.93, 0.82), 0.42)
				1: material = ground_mat("dirt", Color(0.98, 0.88, 0.72), 0.42)
				2: material = ground_mat("cobble", Color(0.95, 0.9, 0.82), 0.42)
				3: material = ground_mat("stone", Color(0.98, 0.93, 0.85), 0.5)
				4: material = ground_mat("grass", Color(0.96, 1.0, 0.86), 0.36)
			if material != null:
				ground_mats.append({"mat": material})
		elif n.begins_with("Treads_"):
			material = ground_mat("stone", Color(1.0, 0.94, 0.84), 0.5)
			ground_mats.append({"mat": material})
		elif n.begins_with("Solid_") and parts.size() > 1:
			var i := parts[1].to_int()
			if i < world.solids.size():
				var sd: Dictionary = world.solids[i]
				if String(sd.get("name", "")) == "Roca":
					(m as MeshInstance3D).visible = false
				else:
					material = solid_material(sd)
		elif n.begins_with("Roof_") and parts.size() > 1:
			var i2 := parts[1].to_int()
			if i2 < world.solids.size():
				material = roof_material(world.solids[i2])
		elif n.begins_with("Trim_"):
			material = tex_mat("wood", Color(0.6, 0.45, 0.34), 0.55)
		elif n.begins_with("Crown_") and parts.size() > 1:
			var v := 0.85 + float((parts[1].to_int() * 37) % 5) * 0.045
			material = tex_mat("needles", Color(v * 0.86, v, v * 0.78), 0.55)
		elif n.begins_with("Post_"):
			material = tex_mat("wood", Color(0.42, 0.34, 0.3), 0.8)
		if material != null:
			var mi := m as MeshInstance3D
			mi.material_override = material
			if n.begins_with("Roof_") and parts.size() > 1:
				var ri := parts[1].to_int()
				if ri < world.solids.size():
					snow_roof_copy(mi, world.solids[ri])
			elif n.begins_with("Crown_") and parts.size() > 1:
				var ci := parts[1].to_int()
				if ci < world.solids.size():
					snow_crown_copy(mi, world.solids[ci])

# ---------- detalle de casas ----------

func wall_point(s: Dictionary, face: String, u: float, y: float, out: float) -> Vector3:
	match face:
		"+x": return Vector3(s.X + out, s.y + y, lerpf(s.z, s.Z, u))
		"-x": return Vector3(s.x - out, s.y + y, lerpf(s.z, s.Z, u))
		"+z": return Vector3(lerpf(s.x, s.X, u), s.y + y, s.Z + out)
		_: return Vector3(lerpf(s.x, s.X, u), s.y + y, s.z - out)

func wall_rot_y(face: String) -> float:
	match face:
		"+x": return PI * 0.5
		"-x": return -PI * 0.5
		"-z": return PI
	return 0.0

func wall_box(parent: Node3D, s: Dictionary, face: String, u: float, y: float, out: float, length: float, height: float, depth: float, material: Material) -> MeshInstance3D:
	var p := wall_point(s, face, u, y, out)
	var size := Vector3(depth, height, length) if face.ends_with("x") else Vector3(length, height, depth)
	var mesh := BoxMesh.new()
	mesh.size = size
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = p
	parent.add_child(m)
	return m

func build_town_details(root: Node3D) -> void:
	for s in world.solids:
		if bool(s.get("disabled", false)):
			continue
		var nm := String(s.get("name", ""))
		if FACES.has(nm):
			build_building_details(root, s, FACES[nm], nm)

func build_building_details(root: Node3D, s: Dictionary, face: String, nm: String) -> void:
	if nm in CityE.OLD_HOUSE_NAMES:
		return
	var W: float = (s.Z - s.z) if face.ends_with("x") else (s.X - s.x)
	var depth: float = (s.X - s.x) if face.ends_with("x") else (s.Z - s.z)
	var roofH: float = float(ROOF_H.get(nm, 1.5))
	var wallH: float = s.top - s.y - roofH
	var door_u: float = DOOR_U.get(nm, 0.5)
	var rot := wall_rot_y(face)
	var wood_dark := tex_mat("wood", Color(0.46, 0.34, 0.26), 0.9)
	var wood_door := tex_mat("wood", Color(0.68, 0.5, 0.35), 0.9)
	var stone_l := tex_mat("stone", Color(0.95, 0.9, 0.82), 0.6)
	# puerta con marco, aldaba y escalon
	wall_box(root, s, face, door_u, 1.12, 0.03, 1.38, 2.26, 0.08, wood_dark)
	wall_box(root, s, face, door_u, 1.02, 0.08, 1.06, 2.04, 0.1, wood_door)
	wall_box(root, s, face, door_u + 0.22 / W, 1.0, 0.15, 0.09, 0.09, 0.05, mat(Color("e0b34a"), 0.4))
	wall_box(root, s, face, door_u, 0.06, 0.34, 1.55, 0.13, 0.52, stone_l)
	# ventanas (una o dos plantas segun la altura de la pared)
	var rows := [1.78]
	if wallH >= 4.7:
		rows.append(wallH - 1.15)
	for y in rows:
		for u in [0.2, 0.8]:
			if absf(y - 1.02) < 1.3 and absf(u - door_u) * W < 1.3:
				continue
			if nm == "Campanario" and y > 2.0:
				continue
			wall_box(root, s, face, u, y, 0.05, 1.04, 1.1, 0.09, wood_dark)
			wall_box(root, s, face, u, y, 0.11, 0.8, 0.86, 0.06, window_mat)
			wall_box(root, s, face, u, y, 0.14, 0.06, 0.88, 0.05, wood_dark)
			wall_box(root, s, face, u, y, 0.14, 0.82, 0.06, 0.05, wood_dark)
			wall_box(root, s, face, u, y - 0.6, 0.14, 1.18, 0.09, 0.2, stone_l)
	# jardinera con flores bajo una ventana
	for u in [0.2, 0.8]:
		if absf(u - door_u) * W >= 1.3 and not (nm == "Campanario" or nm == "Torre vigía"):
			wall_box(root, s, face, u, 1.02, 0.18, 1.0, 0.2, 0.24, tex_mat("wood", Color(0.52, 0.38, 0.28), 0.9))
			for k in 4:
				var fx: float = u + (k - 1.5) * 0.2 / W
				var c: Color = FLOWER_COLS[(k + int(u * 10.0)) % FLOWER_COLS.size()]
				wall_box(root, s, face, fx, 1.17, 0.2, 0.13, 0.13, 0.13, mat(c, 0.7))
			break
	# cartel con el nombre
	if SIGNS.has(nm) and wallH >= 2.7:
		var sy: float = clampf(wallH - 0.3, 2.6, 3.05)
		wall_box(root, s, face, door_u, sy, 0.16, 1.72, 0.52, 0.1, wood_dark)
		var lbl := Label3D.new()
		lbl.text = SIGNS[nm]
		lbl.font_size = 52
		lbl.pixel_size = 0.0038
		lbl.outline_size = 8
		lbl.modulate = Color("ffe9c2")
		lbl.outline_modulate = Color("2c1d12")
		lbl.position = wall_point(s, face, door_u, sy, 0.22)
		lbl.rotation.y = rot
		root.add_child(lbl)
	# toldo de rayas
	if AWNING.has(nm):
		var cols: Array = AWNING[nm]
		var aw := Node3D.new()
		aw.position = wall_point(s, face, door_u, minf(wallH - 0.62, 2.72), 0.04)
		aw.rotation.y = rot
		aw.rotation.x = 0.32
		root.add_child(aw)
		var width: float = minf(W - 1.2, 2.9)
		var n := 7
		var seg := width / n
		for i in n:
			var bm := BoxMesh.new()
			bm.size = Vector3(seg, 0.06, 1.25)
			var st := MeshInstance3D.new()
			st.mesh = bm
			st.material_override = mat(cols[i % 2], 0.85)
			st.position = Vector3((i - (n - 1) * 0.5) * seg, 0.0, 0.68)
			aw.add_child(st)
		for sx in [-1.0, 1.0]:
			add_box(aw, Vector3(0.07, 0.07, 1.25), Vector3(sx * (width * 0.5 + 0.05), -0.02, 0.68), Color("5a4030"))
	# chimenea con humo, apoyada en la cumbre del tejado
	if wallH >= 2.7 and nm != "Campanario" and nm != "Torre vigía":
		var cu: float = clampf(door_u + 0.18, 0.3, 0.7)
		var ch := Node3D.new()
		ch.position = wall_point(s, face, cu, wallH + roofH - 0.3, -depth * 0.5)
		root.add_child(ch)
		add_box(ch, Vector3(0.54, 1.5, 0.54), Vector3.ZERO, Color.WHITE, 0.0, 0.9, tex_mat("stone", Color(0.82, 0.58, 0.48), 0.9))
		add_box(ch, Vector3(0.7, 0.14, 0.7), Vector3(0, 0.75, 0), Color.WHITE, 0.0, 0.9, tex_mat("stone", Color(0.6, 0.55, 0.5), 0.9))
		add_smoke(ch, Vector3(0, 0.9, 0))
	# macetas junto a la puerta
	for side in [-1.0, 1.0]:
		var pu: float = door_u + side * 0.95 / W
		if pu < 0.06 or pu > 0.94:
			continue
		var bp := wall_point(s, face, pu, 0.0, 0.38)
		add_cyl(root, 0.15, 0.11, 0.3, bp + Vector3(0, 0.15, 0), Color("a85a3c"), Vector3.ZERO, 0.85)
		add_sphere(root, 0.2, 0.32, bp + Vector3(0, 0.42, 0), Color("3f7a44"), 0.95)
		for k in 3:
			var c2: Color = FLOWER_COLS[(k + int(side + 3.0) + int(door_u * 5.0)) % FLOWER_COLS.size()]
			add_box(root, Vector3(0.09, 0.09, 0.09), bp + Vector3((k - 1) * 0.11, 0.56 + (k % 2) * 0.05, 0.06 * (k - 1)), c2, 0.0, 0.7)

func add_smoke(parent: Node3D, pos: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.amount = 12
	p.lifetime = 4.0
	p.preprocess = 4.0
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 8, 6))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.14, 0.05, 0.14)
	pm.direction = Vector3(0.12, 1.0, 0.05)
	pm.spread = 10.0
	pm.gravity = Vector3(0.18, 0.22, 0.05)
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 0.95
	pm.scale_min = 0.5
	pm.scale_max = 1.15
	p.process_material = pm
	var puff := SphereMesh.new()
	puff.radius = 0.16
	puff.height = 0.32
	puff.radial_segments = 6
	puff.rings = 3
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(0.86, 0.86, 0.88, 0.34)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.disable_receive_shadows = true
	puff.material = sm
	p.draw_pass_1 = puff
	p.position = pos
	parent.add_child(p)
	smoke_fx.append(p)

# ---------- props extra ----------

func add_stall(parent: Node3D, x: float, z: float, ry: float, ca: Color, cb: Color, wares: Array) -> void:
	var n := Node3D.new()
	n.position = Vector3(x, 0.0, z)
	n.rotation.y = ry
	parent.add_child(n)
	for sx in [-1.18, 1.18]:
		for sz in [-0.55, 0.55]:
			add_box(n, Vector3(0.1, 2.1, 0.1), Vector3(sx, 1.05, sz), Color("6e4d2e"), 0.0, 0.85)
	add_box(n, Vector3(2.6, 0.12, 1.2), Vector3(0, 0.86, 0), Color("a0754a"), 0.0, 0.85)
	add_box(n, Vector3(2.4, 0.52, 0.08), Vector3(0, 0.6, -0.56), Color("7a5632"), 0.0, 0.85)
	add_box(n, Vector3(2.4, 0.3, 0.08), Vector3(0, 0.5, 0.56), Color("7a5632"), 0.0, 0.85)
	for side in [1.0, -1.0]:
		var pan := Node3D.new()
		pan.position = Vector3(0, 2.26, 0)
		pan.rotation.x = side * 0.42
		n.add_child(pan)
		for i in 8:
			add_box(pan, Vector3(0.36, 0.06, 1.0), Vector3((i - 3.5) * 0.36, 0, side * 0.47), ca if i % 2 == 0 else cb, 0.0, 0.85)
	# cajas y fruta sobre el mostrador
	for ci in 3:
		var cx: float = (ci - 1) * 0.78
		add_box(n, Vector3(0.62, 0.22, 0.8), Vector3(cx, 1.03, 0), Color("9a6a3a"), 0.0, 0.9)
		var wc: Color = wares[ci % wares.size()]
		for gi in 2:
			for gj in 3:
				add_sphere(n, 0.08, 0.16, Vector3(cx + (gi - 0.5) * 0.22, 1.2, (gj - 1) * 0.24), wc.lerp(Color.WHITE, 0.08 * gi), 0.7)
	block_rect(x, z, 0.72, 1.36)

func add_cart(parent: Node3D, x: float, z: float, ry: float) -> void:
	var n := Node3D.new()
	n.position = Vector3(x, 0.0, z)
	n.rotation.y = ry
	parent.add_child(n)
	add_box(n, Vector3(1.7, 0.12, 0.9), Vector3(0, 0.78, 0), Color("9a6b3a"), 0.0, 0.9)
	add_box(n, Vector3(1.7, 0.3, 0.08), Vector3(0, 0.95, 0.42), Color("7a5632"), 0.0, 0.9)
	add_box(n, Vector3(1.7, 0.3, 0.08), Vector3(0, 0.95, -0.42), Color("7a5632"), 0.0, 0.9)
	add_box(n, Vector3(0.08, 0.3, 0.9), Vector3(-0.83, 0.95, 0), Color("7a5632"), 0.0, 0.9)
	for sz in [-0.54, 0.54]:
		add_cyl(n, 0.42, 0.42, 0.1, Vector3(0.05, 0.44, sz), Color("5a3c22"), Vector3(PI * 0.5, 0, 0), 0.85)
		add_cyl(n, 0.12, 0.12, 0.14, Vector3(0.05, 0.44, sz), Color("8c6232"), Vector3(PI * 0.5, 0, 0), 0.8)
	for sz in [-0.3, 0.3]:
		add_box(n, Vector3(0.95, 0.07, 0.07), Vector3(-1.28, 0.74, sz), Color("6b4a26"), 0.0, 0.9)
	add_box(n, Vector3(0.9, 0.5, 0.7), Vector3(0.2, 1.09, 0), Color("d8b45a"), 0.0, 0.95)
	add_box(n, Vector3(0.5, 0.42, 0.5), Vector3(-0.42, 1.05, 0.1), Color("b98a4a"), 0.15, 0.9)
	block_circle(x, z, 0.95)

func add_laundry(parent: Node3D, a: Vector3, b: Vector3, colors: Array) -> void:
	var n := Node3D.new()
	parent.add_child(n)
	for p in [a, b]:
		add_box(n, Vector3(0.1, 2.5, 0.1), Vector3(p.x, p.y + 1.25, p.z), Color("6b4a2c"), 0.0, 0.9)
	var mid := (a + b) * 0.5
	var d := b - a
	var ry := atan2(-d.z, d.x)
	var length := Vector2(d.x, d.z).length()
	add_box(n, Vector3(length, 0.035, 0.035), Vector3(mid.x, mid.y + 2.38, mid.z), Color("4a3a2c"), ry, 0.9)
	var heights := [0.62, 0.5, 0.7, 0.55]
	for i in 4:
		var tt: float = (i + 1.2) / 5.4
		var p := a.lerp(b, tt)
		var h: float = heights[i % heights.size()]
		var c: Color = colors[i % colors.size()]
		add_box(n, Vector3(0.46, h, 0.035), Vector3(p.x, mid.y + 2.34 - h * 0.5, p.z), c, ry, 0.9)

func add_lantern_string(parent: Node3D, a: Vector3, b: Vector3, count := 7) -> void:
	var n := Node3D.new()
	parent.add_child(n)
	var mid := (a + b) * 0.5
	var d := b - a
	var ry := atan2(-d.z, d.x)
	var length := Vector2(d.x, d.z).length()
	add_box(n, Vector3(length, 0.035, 0.035), Vector3(mid.x, mid.y, mid.z), Color("3a2e24"), ry, 0.9)
	for i in count:
		var tt: float = (i + 0.5) / float(count)
		var p := a.lerp(b, tt)
		# curva suave de la cuerda
		var sag := -0.28 * sin(tt * PI)
		add_box(n, Vector3(0.15, 0.21, 0.15), Vector3(p.x, p.y + sag - 0.16, p.z), Color.WHITE, ry, 0.6, lantern_mat)
		add_box(n, Vector3(0.21, 0.05, 0.21), Vector3(p.x, p.y + sag - 0.02, p.z), Color("3a2e24"), ry, 0.9)

func build_props_extra(root: Node3D) -> void:
	# puestos de mercado en la plaza
	add_stall(root, -6.9, 1.0, PI * 0.5, Color("b8452f"), Color("f3e6cc"), [Color("c8362e"), Color("e89a2a"), Color("7fa845")])
	add_stall(root, 6.4, 6.4, -PI * 0.5, Color("3a7d86"), Color("f3ecd8"), [Color("e0b34a"), Color("d9c08a"), Color("a8603c")])
	# carro cerca de la puerta sur
	add_cart(root, 2.4, 11.8, -0.3)
	# ropa tendida en dos rincones de la plaza
	add_laundry(root, Vector3(-8.2, 0, 12.9), Vector3(-5.2, 0, 12.9), [Color("f1e9d8"), Color("b94a3c"), Color("5a7fb0"), Color("e0b85a")])
	add_laundry(root, Vector3(5.2, 0, 13.0), Vector3(8.2, 0, 13.0), [Color("f1e9d8"), Color("6a9a6e"), Color("c97a8e"), Color("e6d5b0")])
	# guirnaldas de farolillos en la plaza y en la puerta sur
	add_lantern_string(root, Vector3(-8.9, 3.6, 9.6), Vector3(8.9, 3.6, 9.6), 9)
	add_lantern_string(root, Vector3(-8.9, 3.7, -6.4), Vector3(8.9, 3.7, -6.4), 9)
	add_lantern_string(root, Vector3(-3.8, 2.95, 16.6), Vector3(3.8, 2.95, 16.6), 5)
	add_lantern_string(root, Vector3(-3.8, 2.95, 20.6), Vector3(3.8, 2.95, 20.6), 5)
	add_lantern_string(root, Vector3(-3.8, 2.95, 24.6), Vector3(3.8, 2.95, 24.6), 5)
	# cajas, barriles y sacos junto a los puestos
	add_box(root, Vector3(0.5, 0.5, 0.5), Vector3(-5.2, 0.25, 2.6), Color("a9793f"), 0.3)
	add_box(root, Vector3(0.46, 0.46, 0.46), Vector3(-5.15, 0.71, 2.62), Color("9a6a3a"), 0.1)
	add_cyl(root, 0.27, 0.3, 0.74, Vector3(7.6, 0.37, 7.2), Color("8a5a32"), Vector3.ZERO, 0.85)
	add_sphere(root, 0.28, 0.5, Vector3(-7.4, 0.28, 4.5), Color("c9b48a"), 0.95)
	add_sphere(root, 0.24, 0.44, Vector3(-7.1, 0.24, 4.9), Color("b9a27a"), 0.95)

# ---------- detalles de clima ----------

func snow_roof_copy(mi: MeshInstance3D, s: Dictionary) -> void:
	var nm := String(s.get("name", ""))
	var roofH: float = float(ROOF_H.get(nm, 1.5))
	var pivot := Vector3((float(s.x) + float(s.X)) * 0.5, float(s.top) - roofH, (float(s.z) + float(s.Z)) * 0.5)
	var snap := MeshInstance3D.new()
	snap.mesh = mi.mesh
	snap.material_override = snow_mat
	snap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.get_parent().add_child(snap)
	snap.transform = mi.transform * Transform3D(Basis.IDENTITY, pivot) * Transform3D(Basis.from_scale(Vector3(1.025, 1.045, 1.025)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -pivot)

func snow_crown_copy(mi: MeshInstance3D, s: Dictionary) -> void:
	var pivot := Vector3((float(s.x) + float(s.X)) * 0.5, float(s.y), (float(s.z) + float(s.Z)) * 0.5)
	var snap := MeshInstance3D.new()
	snap.mesh = mi.mesh
	snap.material_override = snow_mat
	snap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.get_parent().add_child(snap)
	snap.transform = mi.transform * Transform3D(Basis.IDENTITY, pivot) * Transform3D(Basis.from_scale(Vector3(1.06, 1.035, 1.06)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -pivot)

func place_puddles(root: Node3D, floor_index: int, count: int) -> void:
	var f: Dictionary = world.floors[floor_index]
	var n := 0
	var tries := 0
	while n < count and tries < 500:
		tries += 1
		var x := rng.randf_range(f.x + 0.9, f.X - 0.9)
		var z := rng.randf_range(f.z + 0.9, f.Z - 0.9)
		if blocked(x, z) or on_dock(x, z):
			continue
		var ok := true
		for p in puddle_pts:
			if Vector2(x, z).distance_to(p) < 1.6:
				ok = false
				break
		if not ok:
			continue
		for s in world.solids:
			if x > s.x - 0.6 and x < s.X + 0.6 and z > s.z - 0.6 and z < s.Z + 0.6:
				ok = false
				break
		if not ok:
			continue
		puddle_pts.append(Vector2(x, z))
		var rx := rng.randf_range(0.7, 1.55)
		var rz := rng.randf_range(0.5, 1.05)
		var rot := rng.randf() * TAU
		puddle_shapes.append({"pos": Vector2(x, z), "rx": rx, "rz": rz, "rot": rot, "y": float(f.y), "floor": floor_index})
		var pm := PlaneMesh.new()
		pm.size = Vector2(rx * 2.0, rz * 2.0)
		var m := MeshInstance3D.new()
		m.mesh = pm
		m.material_override = puddle_mat
		m.position = Vector3(x, float(f.y) + 0.022, z)
		m.rotation.y = rot
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)
		n += 1

# Charco del clima bajo (x, z); si se da y, exige estar en el mismo piso.
func puddle_at(x: float, z: float, y: float = NAN) -> bool:
	for s in puddle_shapes:
		if not is_nan(y) and absf(y - float(s["y"])) > 0.6:
			continue
		var d := (Vector2(x, z) - (s["pos"] as Vector2)).rotated(float(s["rot"]))
		var nx := d.x / float(s["rx"])
		var nz := d.y / float(s["rz"])
		if nx * nx + nz * nz <= 1.0:
			return true
	return false


func add_snowman(x: float, z: float, rot_y: float) -> void:
	var n := Node3D.new()
	n.position = Vector3(x, floor_y(x, z), z)
	n.rotation.y = rot_y
	add_child(n)
	var white := Color("f2f6fb")
	add_sphere(n, 0.44, 0.84, Vector3(0, 0.42, 0), white, 0.9)
	add_sphere(n, 0.32, 0.62, Vector3(0, 1.0, 0), white, 0.9)
	add_sphere(n, 0.23, 0.46, Vector3(0, 1.44, 0), white, 0.9)
	add_cyl(n, 0.0, 0.055, 0.26, Vector3(0, 1.45, 0.3), Color("e8842a"), Vector3(PI * 0.5, 0, 0), 0.8)
	for sx in [-0.08, 0.08]:
		add_sphere(n, 0.03, 0.05, Vector3(sx, 1.52, 0.2), Color("1e1e24"), 0.6)
	for i in 3:
		add_sphere(n, 0.035, 0.06, Vector3(0, 1.12 - i * 0.17, 0.29 - i * 0.02), Color("1e1e24"), 0.6)
	add_cyl(n, 0.24, 0.26, 0.05, Vector3(0, 1.66, 0), Color("1e1e24"), Vector3.ZERO, 0.8)
	add_cyl(n, 0.15, 0.16, 0.26, Vector3(0, 1.8, 0), Color("1e1e24"), Vector3.ZERO, 0.8)
	add_box(n, Vector3(0.7, 0.07, 0.09), Vector3(0.52, 1.12, 0), Color("6b4a2c"), 0.0, 0.9).rotation.z = -0.4
	add_box(n, Vector3(0.7, 0.07, 0.09), Vector3(-0.52, 1.12, 0), Color("6b4a2c"), 0.0, 0.9).rotation.z = 0.4
	add_box(n, Vector3(0.46, 0.09, 0.46), Vector3(0, 1.27, 0), Color("b53a34"), 0.0, 0.9)
	n.visible = false
	snowman = n

func build_weather_details(root: Node3D) -> void:
	place_puddles(root, 0, 12)
	place_puddles(root, 1, 4)
	place_puddles(root, 2, 2)
	place_puddles(root, 4, 28)
	# salpicaduras de la lluvia al tocar el suelo
	splashes = GPUParticles3D.new()
	splashes.amount = 240
	splashes.lifetime = 0.34
	splashes.preprocess = 0.34
	splashes.local_coords = false
	splashes.visibility_aabb = AABB(Vector3(-22, -4, -22), Vector3(44, 8, 44))
	splashes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sp := ParticleProcessMaterial.new()
	sp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sp.emission_box_extents = Vector3(14.0, 0.03, 14.0)
	sp.direction = Vector3(0, 1, 0)
	sp.spread = 55.0
	sp.gravity = Vector3(0.5, -9.8, 0.2)
	sp.initial_velocity_min = 1.0
	sp.initial_velocity_max = 2.2
	sp.scale_min = 0.5
	sp.scale_max = 1.0
	splashes.process_material = sp
	var drop := SphereMesh.new()
	drop.radius = 0.035
	drop.height = 0.07
	drop.radial_segments = 4
	drop.rings = 2
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.albedo_color = Color(0.86, 0.92, 1.0, 0.75)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.disable_receive_shadows = true
	drop.material = dm
	splashes.draw_pass_1 = drop
	splashes.amount_ratio = 0.0
	splashes.emitting = false
	add_child(splashes)
	# bancos de niebla baja
	var mist_sphere := SphereMesh.new()
	mist_sphere.radius = 1.0
	mist_sphere.height = 2.0
	mist_sphere.radial_segments = 10
	mist_sphere.rings = 5
	for p in [[-5.0, 6.0, 3.6, 0.0], [5.5, -3.0, 3.0, 0.0], [0.0, -16.0, 3.2, 1.8], [-7.0, 10.0, 2.6, 0.0], [8.0, 8.0, 2.8, 0.0], [0.0, 34.0, 4.2, 0.0], [-10.0, 44.0, 3.6, 0.0], [10.0, 50.0, 4.0, 0.0], [18.0, 60.0, 3.4, 0.0], [-22.0, 58.0, 3.8, 0.0], [0.0, 58.0, 3.2, 0.0], [-16.0, 32.0, 3.0, 0.0], [20.0, 38.0, 3.2, 0.0]]:
		var mm := MeshInstance3D.new()
		mm.mesh = mist_sphere
		mm.material_override = mist_mat
		var base := Vector3(p[0], float(p[3]) + 0.9, p[1])
		mm.position = base
		mm.scale = Vector3(p[2], p[2] * 0.22, p[2] * 0.75)
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mm)
		mists.append({"node": mm, "pos": base, "phase": rng.randf() * TAU})
	# muneco de nieve (aparece cuando hay nieve acumulada)
	add_snowman(-1.6, -6.3, 0.25)

# ---------- estanque ----------

func pond_uv(x: float, z: float) -> Vector2:
	return Vector2((x - POND_CENTER.x) / POND_RX, (z - POND_CENTER.y) / POND_RZ)

func blocked(x: float, z: float) -> bool:
	if not on_dock(x, z) and pond_uv(x, z).length_squared() < 1.1:
		return true
	if blockers.is_empty():
		return false
	if _block_grid_count != blockers.size():
		_block_grid_rebuild()
	var lst = _block_grid.get(Vector2i(int(floor(x / BLOCK_CELL)), int(floor(z / BLOCK_CELL))), [])
	for bi in lst:
		var b: Dictionary = blockers[int(bi)]
		if b.has("c"):
			if Vector2(x, z).distance_squared_to(b["c"]) < float(b["r"]) * float(b["r"]):
				return true
		else:
			var c: Vector2 = b["r2"]
			var h: Vector2 = b["h"]
			if absf(x - c.x) < h.x and absf(z - c.y) < h.y:
				return true
	return false

# Indice espacial de bloqueadores por celdas de 4 m (solo se consultan los de la celda).
func _block_grid_rebuild() -> void:
	_block_grid.clear()
	_block_grid_count = blockers.size()
	for i in blockers.size():
		var b: Dictionary = blockers[i]
		var x0 := 0.0
		var x1 := 0.0
		var z0 := 0.0
		var z1 := 0.0
		if b.has("c"):
			var c: Vector2 = b["c"]
			var r := float(b["r"])
			x0 = c.x - r
			x1 = c.x + r
			z0 = c.y - r
			z1 = c.y + r
		else:
			var c2: Vector2 = b["r2"]
			var h: Vector2 = b["h"]
			x0 = c2.x - h.x
			x1 = c2.x + h.x
			z0 = c2.y - h.y
			z1 = c2.y + h.y
		var i0 := int(floor(x0 / BLOCK_CELL))
		var i1 := int(floor(x1 / BLOCK_CELL))
		var j0 := int(floor(z0 / BLOCK_CELL))
		var j1 := int(floor(z1 / BLOCK_CELL))
		for j in range(j0, j1 + 1):
			for ii in range(i0, i1 + 1):
				var key := Vector2i(ii, j)
				if _block_grid.has(key):
					_block_grid[key].append(i)
				else:
					_block_grid[key] = [i]

func on_dock(x: float, z: float) -> bool:
	return DOCK_RECT.has_point(Vector2(x, z))

func block_circle(x: float, z: float, r: float) -> void:
	blockers.append({"c": Vector2(x, z), "r": r})

func block_rect(cx: float, cz: float, hw: float, hd: float) -> void:
	blockers.append({"r2": Vector2(cx, cz), "h": Vector2(hw, hd)})

# ---------- props nuevos ----------

func add_bench(parent: Node3D, x: float, z: float, rot_y := 0.0) -> void:
	var y := floor_y(x, z)
	var n := Node3D.new()
	n.position = Vector3(x, y, z)
	n.rotation.y = rot_y
	parent.add_child(n)
	if absf(sin(rot_y)) > 0.7: block_rect(x, z, 0.28, 0.78)
	else: block_rect(x, z, 0.78, 0.28)
	add_box(n, Vector3(1.5, 0.09, 0.46), Vector3(0, 0.44, 0), Color("9a6b3a"))
	add_box(n, Vector3(1.5, 0.3, 0.08), Vector3(0, 0.72, -0.22), Color("9a6b3a"))
	add_box(n, Vector3(0.09, 0.44, 0.4), Vector3(-0.62, 0.22, 0), Color("5a3c22"))
	add_box(n, Vector3(0.09, 0.44, 0.4), Vector3(0.62, 0.22, 0), Color("5a3c22"))
	add_box(n, Vector3(1.48, 0.06, 0.44), Vector3(0, 0.515, 0), Color.WHITE, 0.0, 0.9, snow_mat)

func add_barrel(parent: Node3D, x: float, z: float, rot_y := 0.0) -> void:
	var y := floor_y(x, z)
	var n := Node3D.new()
	n.position = Vector3(x, y, z)
	n.rotation.y = rot_y
	parent.add_child(n)
	add_cyl(n, 0.26, 0.29, 0.72, Vector3(0, 0.36, 0), Color("8a5a32"), Vector3.ZERO, 0.85)
	add_cyl(n, 0.31, 0.32, 0.07, Vector3(0, 0.14, 0), Color("4a3a2e"), Vector3.ZERO, 0.6)
	add_cyl(n, 0.30, 0.31, 0.07, Vector3(0, 0.58, 0), Color("4a3a2e"), Vector3.ZERO, 0.6)
	add_cyl(n, 0.24, 0.24, 0.03, Vector3(0, 0.725, 0), Color("6e4526"), Vector3.ZERO, 0.85)
	block_circle(x, z, 0.3)

func add_crate(parent: Node3D, x: float, z: float, rot_y := 0.0, size := 0.56) -> void:
	var y := floor_y(x, z)
	var n := Node3D.new()
	n.position = Vector3(x, y, z)
	n.rotation.y = rot_y
	parent.add_child(n)
	var h := size
	add_box(n, Vector3(h, h, h), Vector3(0, h * 0.5, 0), Color("a9793f"), 0.0, 0.9)
	add_box(n, Vector3(h + 0.02, 0.06, h + 0.02), Vector3(0, h * 0.22, 0), Color("6b4a26"))
	add_box(n, Vector3(h + 0.02, 0.06, h + 0.02), Vector3(0, h * 0.78, 0), Color("6b4a26"))
	add_box(n, Vector3(0.07, h + 0.02, h + 0.02), Vector3(0, h * 0.5, 0), Color("6b4a26"))
	block_circle(x, z, h * 0.42)

func add_planter(parent: Node3D, x: float, z: float, w: float, d: float) -> void:
	var y := floor_y(x, z)
	var n := Node3D.new()
	n.position = Vector3(x, y, z)
	parent.add_child(n)
	var stone := tex_mat("stone", Color(0.92, 0.88, 0.8), 0.8)
	add_box(n, Vector3(w, 0.28, 0.16), Vector3(0, 0.14, -d * 0.5), Color.WHITE, 0.0, 0.9, stone)
	add_box(n, Vector3(w, 0.28, 0.16), Vector3(0, 0.14, d * 0.5), Color.WHITE, 0.0, 0.9, stone)
	add_box(n, Vector3(0.16, 0.28, d), Vector3(-w * 0.5, 0.14, 0), Color.WHITE, 0.0, 0.9, stone)
	add_box(n, Vector3(0.16, 0.28, d), Vector3(w * 0.5, 0.14, 0), Color.WHITE, 0.0, 0.9, stone)
	add_box(n, Vector3(w - 0.3, 0.2, d - 0.3), Vector3(0, 0.2, 0), Color("5a4630"), 0.0, 1.0)
	for i in int(w * 3.2):
		for j in 2:
			var fx: float = (i + 0.5) / int(w * 3.2) * (w - 1.0) - (w - 1.0) * 0.5 + rng.randf_range(-0.1, 0.1)
			var fz: float = (j - 0.5) * (d - 1.0) * 0.7 + rng.randf_range(-0.08, 0.08)
			var c: Color = FLOWER_COLS[(i + j * 3) % FLOWER_COLS.size()]
			add_box(n, Vector3(0.13, 0.2, 0.13), Vector3(fx, 0.4, fz), Color("3f7a44"), 0.0, 0.9)
			add_sphere(n, 0.1, 0.14, Vector3(fx, 0.55, fz), c, 0.7)
	add_box(n, Vector3(w - 0.32, 0.05, d - 0.32), Vector3(0, 0.33, 0), Color.WHITE, 0.0, 0.9, snow_mat)
	block_rect(x, z, w * 0.5 + 0.08, d * 0.5 + 0.08)

func add_pot_tree(parent: Node3D, x: float, z: float, leaf: Color, accent: Color) -> void:
	var y := floor_y(x, z)
	var n := Node3D.new()
	n.position = Vector3(x, y, z)
	parent.add_child(n)
	add_cyl(n, 0.42, 0.3, 0.56, Vector3(0, 0.28, 0), Color("a85a3c"), Vector3.ZERO, 0.9)
	add_cyl(n, 0.46, 0.44, 0.1, Vector3(0, 0.55, 0), Color("8c4a30"), Vector3.ZERO, 0.9)
	add_cyl(n, 0.1, 0.14, 1.2, Vector3(0, 1.15, 0), Color("6e4a2e"), Vector3.ZERO, 0.9)
	add_sphere(n, 0.58, 1.05, Vector3(0, 2.0, 0), leaf, 0.95)
	add_sphere(n, 0.42, 0.78, Vector3(0.32, 1.78, 0.16), leaf.lightened(0.08), 0.95)
	add_sphere(n, 0.4, 0.74, Vector3(-0.3, 1.8, -0.14), leaf.darkened(0.06), 0.95)
	for i in 5:
		var a := i * 1.3
		add_sphere(n, 0.08, 0.14, Vector3(cos(a) * 0.46, 1.92 + 0.22 * sin(a * 2.0), sin(a) * 0.42), accent, 0.7)
	block_circle(x, z, 0.4)

func add_posts_for_string(parent: Node3D, a: Vector3, b: Vector3) -> void:
	for p in [a, b]:
		var base := floor_y(p.x, p.z)
		var h: float = p.y + 0.12 - base
		add_box(parent, Vector3(0.14, h, 0.14), Vector3(p.x, base + h * 0.5, p.z), Color("6b4a2c"), 0.0, 0.9)
		add_box(parent, Vector3(0.24, 0.08, 0.24), Vector3(p.x, p.y + 0.12, p.z), Color("4a3420"), 0.0, 0.9)

func add_flag_string(parent: Node3D, a: Vector3, b: Vector3, cols: Array, count := 9) -> void:
	var n := Node3D.new()
	parent.add_child(n)
	var mid := (a + b) * 0.5
	var d := b - a
	var ry := atan2(-d.z, d.x)
	var length := Vector2(d.x, d.z).length()
	add_box(n, Vector3(length, 0.03, 0.03), Vector3(mid.x, mid.y, mid.z), Color("3a2e24"), ry, 0.9)
	for i in count:
		var tt: float = (i + 0.5) / float(count)
		var p := a.lerp(b, tt)
		var sag := -0.22 * sin(tt * PI)
		var c: Color = cols[i % cols.size()]
		add_box(n, Vector3(0.26, 0.32, 0.025), Vector3(p.x, p.y + sag - 0.16, p.z), c, ry, 0.85)

func add_signpost(parent: Node3D, x: float, z: float, ry: float, text: String, text_y: float) -> void:
	var y := floor_y(x, z)
	var n := Node3D.new()
	n.position = Vector3(x, y, z)
	parent.add_child(n)
	add_box(n, Vector3(0.13, 2.2, 0.13), Vector3(0, 1.1, 0), Color("6b4a2c"), 0.0, 0.9)
	var board := Node3D.new()
	board.position = Vector3(0, text_y, 0)
	board.rotation.y = ry
	n.add_child(board)
	add_box(board, Vector3(1.45, 0.36, 0.08), Vector3(0, 0, 0.08), Color("a9793f"), 0.0, 0.9)
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = 44
	lbl.pixel_size = 0.0036
	lbl.outline_size = 8
	lbl.modulate = Color("ffe9c2")
	lbl.outline_modulate = Color("2c1d12")
	lbl.position = Vector3(0, 0, 0.14)
	board.add_child(lbl)
	block_circle(x, z, 0.16)

func add_notice_board(parent: Node3D, x: float, z: float, ry: float) -> void:
	var y := floor_y(x, z)
	var n := Node3D.new()
	n.position = Vector3(x, y, z)
	n.rotation.y = ry
	parent.add_child(n)
	for sx in [-0.7, 0.7]:
		add_box(n, Vector3(0.11, 2.15, 0.11), Vector3(sx, 1.07, 0), Color("6b4a2c"), 0.0, 0.9)
	add_box(n, Vector3(1.7, 1.05, 0.08), Vector3(0, 1.55, 0.02), Color("8c6232"), 0.0, 0.9)
	add_box(n, Vector3(1.9, 0.1, 0.2), Vector3(0, 2.14, 0.03), Color("5a3c22"), 0.0, 0.9)
	var sheets := [[-0.52, 1.7, 0.32, 0.38, "f6efdc"], [-0.12, 1.62, 0.3, 0.28, "e9d9ae"], [0.3, 1.72, 0.34, 0.4, "f6efdc"], [0.56, 1.42, 0.24, 0.26, "d9c9a0"], [-0.4, 1.34, 0.34, 0.22, "efe4c4"]]
	for sh in sheets:
		add_box(n, Vector3(sh[2], sh[3], 0.03), Vector3(sh[0], sh[1], 0.08), Color(sh[4]), 0.0, 0.9)
	var lbl := Label3D.new()
	lbl.text = "Tablón de avisos"
	lbl.font_size = 40
	lbl.pixel_size = 0.0034
	lbl.outline_size = 8
	lbl.position = Vector3(0, 2.34, 0.08)
	n.add_child(lbl)
	block_rect(x, z, 0.9, 0.2)

func add_hay_bale(parent: Node3D, x: float, z: float, ry: float, lying := true) -> void:
	var y := floor_y(x, z)
	var n := Node3D.new()
	n.position = Vector3(x, y, z)
	n.rotation.y = ry
	parent.add_child(n)
	if lying:
		add_cyl(n, 0.42, 0.42, 1.0, Vector3(0, 0.42, 0), Color("d8b45a"), Vector3(0, 0, PI * 0.5), 0.95)
		for dx in [-0.3, 0.3]:
			add_cyl(n, 0.44, 0.44, 0.06, Vector3(dx, 0.42, 0), Color("a9843a"), Vector3(0, 0, PI * 0.5), 0.95)
	else:
		add_box(n, Vector3(0.9, 0.65, 0.72), Vector3(0, 0.325, 0), Color("d8b45a"), 0.0, 0.95)
		add_box(n, Vector3(0.92, 0.07, 0.74), Vector3(0, 0.33, 0), Color("a9843a"))
	if lying:
		add_sphere(n, 0.36, 0.2, Vector3(0, 0.8, 0), Color.WHITE, 0.9).material_override = snow_mat
	else:
		add_box(n, Vector3(0.88, 0.07, 0.7), Vector3(0, 0.69, 0), Color.WHITE, 0.0, 0.9, snow_mat)
	block_circle(x, z, 0.5)

func add_campfire(parent: Node3D, x: float, z: float) -> void:
	var y := floor_y(x, z)
	var n := Node3D.new()
	n.position = Vector3(x, y, z)
	parent.add_child(n)
	for i in 7:
		var a := TAU * i / 7.0
		add_sphere(n, 0.17, 0.24, Vector3(cos(a) * 0.62, 0.08, sin(a) * 0.62), Color("8a8880"), 0.95)
	for i in 3:
		var a2 := i * PI / 3.0
		add_cyl(n, 0.09, 0.1, 0.95, Vector3(cos(a2) * 0.12, 0.14, sin(a2) * 0.12), Color("6a4526"), Vector3(PI * 0.5, a2, 0.25), 0.9)
	var flame := add_sphere(n, 0.26, 0.62, Vector3(0, 0.42, 0), Color.WHITE, 0.6)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("ff9a3c")
	fm.emission_enabled = true
	fm.emission = Color("ff7a22")
	fm.emission_energy_multiplier = 2.6
	flame.material_override = fm
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.7, 0)
	light.light_color = Color("ffa04a")
	light.light_energy = 1.4
	light.omni_range = 6.0
	light.omni_attenuation = 1.2
	n.add_child(light)
	fires.append({"light": light, "flame": flame, "phase": rng.randf() * TAU})
	block_circle(x, z, 0.6)

# ---------- fuente decorada ----------

func build_fountain(root: Node3D) -> void:
	var n := Node3D.new()
	n.position = Vector3(0.0, 0.0, 1.0)
	root.add_child(n)
	var stone := Color("d2c8b6")
	for p in [[Vector3(0, 1.3, -1.95), Vector3(4.1, 0.24, 0.24)], [Vector3(0, 1.3, 1.95), Vector3(4.1, 0.24, 0.24)], [Vector3(-1.95, 1.3, 0), Vector3(0.24, 0.24, 4.1)], [Vector3(1.95, 1.3, 0), Vector3(0.24, 0.24, 4.1)]]:
		add_box(n, p[1], p[0], stone, 0.0, 0.9)
	add_cyl(n, 1.86, 1.86, 0.06, Vector3(0, 1.24, 0), Color("3f8aa6"), Vector3.ZERO, 0.15)
	add_cyl(n, 0.34, 0.44, 1.4, Vector3(0, 1.9, 0), Color("cbc2b0"), Vector3.ZERO, 0.9)
	add_cyl(n, 0.74, 0.3, 0.3, Vector3(0, 2.66, 0), Color("d2c8b6"), Vector3.ZERO, 0.9)
	add_cyl(n, 0.58, 0.58, 0.05, Vector3(0, 2.78, 0), Color("4a9bb6"), Vector3.ZERO, 0.15)
	add_sphere(n, 0.18, 0.36, Vector3(0, 2.98, 0), Color("d8cfbc"), 0.8)

# ---------- relleno de la aldea ----------

func build_village_fill(root: Node3D) -> void:
	# colisiones de los props que ya existian en life.gd
	for p in [[3.3, 11.6], [4.4, 10.6], [-4.4, 5.6], [3.2, -8.3], [-3.4, 12.2], [-8.0, 11.6], [7.2, 12.0], [8.3, -9.0]]:
		block_circle(p[0], p[1], 0.27)
	for p in [[7.6, 2.8], [7.8, 3.5], [-7.6, 10.0], [-7.4, 10.7], [10.3, 37.6], [9.7, 38.3]]:
		block_circle(p[0], p[1], 0.3)
	for p in [[3.6, -2.6, true], [-3.6, 5.2, true], [5.2, 8.3, false], [-3.4, -8.4, false]]:
		if p[2]: block_rect(p[0], p[1], 0.28, 0.78)
		else: block_rect(p[0], p[1], 0.78, 0.28)
	for p in [[3.6, -2.6, -PI * 0.5], [-3.6, 5.2, PI * 0.5], [5.2, 8.3, PI], [-3.4, -8.4, 0.0]]:
		add_box(root, Vector3(1.48, 0.06, 0.44), Vector3(p[0], 0.515, p[1]), Color.WHITE, p[2], 0.9, snow_mat)
	for p in [[-20.6, 57.4], [18.6, 59.2]]:
		block_circle(p[0], p[1], 0.18)
	for p in [[-4.4, 26.6], [4.4, 31.0], [-15.6, 50.6], [6.2, 62.0]]:
		block_circle(p[0], p[1], 0.14)
	for p in [[9.6, 37.4], [9.0, 38.3], [9.2, 44.6], [18.9, 42.6], [18.4, 46.0], [11.0, 46.2], [18.6, 43.4], [19.4, 44.1]]:
		block_circle(p[0], p[1], 0.48)
	# parterres de flores en la plaza y la terraza
	add_planter(root, -5.3, -5.6, 2.8, 1.5)
	add_planter(root, 5.3, -5.6, 2.8, 1.5)
	add_planter(root, -5.2, -15.8, 2.4, 1.4)
	add_planter(root, 5.2, -15.8, 2.4, 1.4)
	# arboles en maceta
	add_pot_tree(root, -8.3, -2.6, Color("3f7a44"), Color("e8607a"))
	add_pot_tree(root, 8.2, 0.0, Color("3f7a44"), Color("f2c14e"))
	add_pot_tree(root, -8.2, 6.2, Color("c26a32"), Color("f2c14e"))
	add_pot_tree(root, 8.2, 8.4, Color("3f7a44"), Color("f5f1e6"))
	add_pot_tree(root, -12.0, -17.2, Color("3f7a44"), Color("e8607a"))
	add_pot_tree(root, 12.0, -17.2, Color("c26a32"), Color("f2c14e"))
	# tablon de avisos y bancos
	add_notice_board(root, -5.6, -9.2, 0.06)
	add_bench(root, -5.5, -21.6, 0.0)
	add_bench(root, 5.5, -21.6, 0.0)
	add_bench(root, 12.9, 51.6, -PI * 0.5)
	add_bench(root, 16.4, 60.2, -PI * 0.5)
	# guirnaldas en la terraza
	add_lantern_string(root, Vector3(-8.0, 4.4, -21.5), Vector3(8.0, 4.4, -21.5), 9)
	add_posts_for_string(root, Vector3(-6.2, 4.5, -18.0), Vector3(6.2, 4.5, -18.0))
	add_flag_string(root, Vector3(-6.2, 4.5, -18.0), Vector3(6.2, 4.5, -18.0), [Color("c8402e"), Color("f2c14e"), Color("3a7d86"), Color("f5f1e6"), Color("8a5ab0")], 11)
	# suelo de hierba a los lados del Camino Sur (antes era vacio) y vallas
	for r in [Rect2(-30.0, 14.0, 26.0, 12.0), Rect2(4.0, 14.0, 26.0, 12.0)]:
		var pm := PlaneMesh.new()
		pm.size = r.size
		var gm := MeshInstance3D.new()
		gm.mesh = pm
		gm.material_override = ground_mat("grass", Color(0.96, 1.0, 0.86), 0.36)
		ground_mats.append({"mat": gm.material_override})
		gm.position = Vector3(r.position.x + r.size.x * 0.5, 0.0, r.position.y + r.size.y * 0.5)
		gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(gm)
	for side in [-1.0, 1.0]:
		for k in 7:
			var fz: float = 14.9 + k * 1.7
			add_box(root, Vector3(0.12, 0.86, 0.12), Vector3(side * 4.45, 0.43, fz), Color("7a5632"), 0.0, 0.9)
			add_box(root, Vector3(0.07, 0.09, 1.7), Vector3(side * 4.45, 0.62, fz + 0.85), Color("8f663a"), 0.0, 0.9)
			add_box(root, Vector3(0.07, 0.09, 1.7), Vector3(side * 4.45, 0.32, fz + 0.85), Color("8f663a"), 0.0, 0.9)
	# arbustos, flores y pinos decorativos a los lados del Camino Sur
	for p in [[-6.4, 16.2, 22.0], [6.2, 17.6, 18.0], [-7.6, 20.4, 26.0], [7.8, 22.4, 20.0], [-5.9, 24.3, 14.0], [6.8, 15.2, 12.0], [-9.2, 18.0, 24.0], [9.6, 20.0, 16.0]]:
		var size: float = 0.9 + float(int(p[2]) % 5) * 0.12
		add_sphere(root, 0.62 * size, 0.9 * size, Vector3(p[0], 0.32 * size, p[1]), [Color("35603a"), Color("3f7a44"), Color("2f6b3f")][int(p[2]) % 3], 1.0)
	for p in [[-5.4, 15.6], [5.6, 23.4], [-7.0, 23.2], [7.4, 16.4]]:
		add_deco_pine(root, p[0], p[1], 0.95)
		placed.append(Vector2(p[0], p[1]))
	# postes de las guirnaldas del Camino Sur
	for sz in [16.6, 20.6, 24.6]:
		add_posts_for_string(root, Vector3(-3.8, 2.95, sz), Vector3(3.8, 2.95, sz))
	# mapa de la aldea (chismes y direcciones)
	add_signpost(root, -2.8, 27.4, 0.0, "Campos del Sur", 2.0)
	add_signpost(root, -1.6, 51.8, 0.0, "Estanque", 1.9)
	add_signpost(root, 10.2, 40.8, 0.0, "Molino", 1.9)
	add_signpost(root, -13.8, 47.4, 0.0, "Torre vigia", 1.9)
	# barriles, cajas y sacos en el Camino Sur
	add_barrel(root, -3.5, 15.7, 0.3)
	add_barrel(root, 3.5, 18.4, 1.0)
	add_crate(root, 3.4, 22.6, 0.2)
	add_crate(root, -3.5, 24.7, -0.15, 0.5)
	add_barrel(root, -3.5, 19.0, 0.6)
	# faroles extra en el Camino Sur
	for p in [[-3.85, 15.2], [3.85, 19.6], [-3.85, 23.2]]:
		var n := Node3D.new()
		n.position = Vector3(p[0], 0.0, p[1])
		root.add_child(n)
		add_box(n, Vector3(0.1, 2.5, 0.1), Vector3(0, 1.25, 0), Color("3d3a44"))
		add_box(n, Vector3(0.5, 0.07, 0.09), Vector3(-0.2 * signf(p[0]), 2.46, 0), Color("3d3a44"))
		add_box(n, Vector3(0.22, 0.28, 0.22), Vector3(-0.36 * signf(p[0]), 2.2, 0), Color.WHITE, 0.0, 0.6, lantern_mat)
		block_circle(p[0], p[1], 0.14)

# ---------- relleno de los campos ----------

const FIELD_PATHS := [
	[Vector2(0.0, 26.2), Vector2(0.0, 42.5), 2.4],
	[Vector2(0.0, 42.5), Vector2(1.6, 47.4), 1.7],
	[Vector2(0.0, 42.5), Vector2(11.4, 42.6), 1.7],
	[Vector2(0.0, 42.5), Vector2(-16.4, 46.2), 1.6],
	[Vector2(0.0, 42.5), Vector2(-0.6, 59.5), 1.4],
	[Vector2(10.4, 43.8), Vector2(18.8, 57.4), 1.3],
]
const CROP_PLOTS := [Rect2(-28.0, 54.0, 6.0, 5.0), Rect2(20.0, 55.2, 6.0, 5.0), Rect2(1.0, 60.0, 4.5, 4.5)]

func dist_point_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)

func can_place(x: float, z: float, r: float) -> bool:
	if x < -29.0 or x > 29.0 or z < 27.0 or z > 69.0:
		return false
	if pond_uv(x, z).length() < 1.24:
		return false
	for plot in CROP_PLOTS:
		if x > plot.position.x - r - 0.8 and x < plot.end.x + r + 0.8 and z > plot.position.y - r - 0.8 and z < plot.end.y + r + 0.8:
			return false
	var p := Vector2(x, z)
	for seg in FIELD_PATHS:
		if dist_point_segment(p, seg[0], seg[1]) < float(seg[2]) * 0.5 + r + 0.45:
			return false
	for s in world.solids:
		if x > s.x - r - 0.5 and x < s.X + r + 0.5 and z > s.z - r - 0.5 and z < s.Z + r + 0.5:
			return false
	for sp in world.spots:
		if p.distance_to(Vector2(sp[1], sp[2])) < r + 2.2:
			return false
	for po in placed:
		if p.distance_to(po) < r + 1.1:
			return false
	for b in blockers:
		if b.has("c") and p.distance_to(b["c"]) < r + float(b["r"]) + 1.0:
			return false
	return true

func add_field_path(parent: Node3D, a: Vector2, b: Vector2, width: float) -> void:
	var d := b - a
	var length := d.length()
	var pm := PlaneMesh.new()
	pm.size = Vector2(length + width * 0.6, width)
	var m := MeshInstance3D.new()
	m.mesh = pm
	m.material_override = ground_mat("dirt", Color(0.95, 0.86, 0.7), 0.5, 1.0)
	ground_mats.append({"mat": m.material_override})
	m.position = Vector3((a.x + b.x) * 0.5, 0.014, (a.y + b.y) * 0.5)
	m.rotation = Vector3(0.0, atan2(-d.y, d.x), 0.0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	var patch := CylinderMesh.new()
	patch.top_radius = 1.0
	patch.bottom_radius = 1.0
	patch.height = 0.02
	patch.radial_segments = 18
	patch.rings = 1
	for end in [a, b]:
		var c := MeshInstance3D.new()
		c.mesh = patch
		c.material_override = m.material_override
		c.position = Vector3(end.x, 0.012, end.y)
		c.scale = Vector3(width * 0.56, 1.0, width * 0.56)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(c)

func add_deco_pine(parent: Node3D, x: float, z: float, s: float) -> void:
	var y := floor_y(x, z)
	var n := Node3D.new()
	n.position = Vector3(x, y, z)
	parent.add_child(n)
	add_cyl(n, 0.16 * s, 0.24 * s, 1.3 * s, Vector3(0, 0.65 * s, 0), Color("6e4a2e"), Vector3.ZERO, 0.95)
	var g1 := Color("2f6b3f").lerp(Color("3f7a44"), rng.randf())
	add_cyl(n, 0.0, 1.2 * s, 1.55 * s, Vector3(0, 2.0 * s, 0), g1, Vector3.ZERO, 1.0)
	add_cyl(n, 0.0, 0.95 * s, 1.35 * s, Vector3(0, 2.9 * s, 0), g1.lightened(0.06), Vector3.ZERO, 1.0)
	add_cyl(n, 0.0, 0.65 * s, 1.15 * s, Vector3(0, 3.75 * s, 0), g1.lightened(0.12), Vector3.ZERO, 1.0)
	add_cyl(n, 0.0, 0.62 * s, 0.5 * s, Vector3(0, 2.46 * s, 0), Color.WHITE).material_override = snow_mat
	add_cyl(n, 0.0, 0.46 * s, 0.45 * s, Vector3(0, 3.36 * s, 0), Color.WHITE).material_override = snow_mat
	add_cyl(n, 0.0, 0.3 * s, 0.4 * s, Vector3(0, 4.17 * s, 0), Color.WHITE).material_override = snow_mat
	block_circle(x, z, 0.28)

func add_orchard(parent: Node3D, x: float, z: float, fruit: Color) -> void:
	var y := floor_y(x, z)
	var n := Node3D.new()
	n.position = Vector3(x, y, z)
	parent.add_child(n)
	add_cyl(n, 0.14, 0.22, 1.5, Vector3(0, 0.75, 0), Color("6e4a2e"), Vector3.ZERO, 0.95)
	add_sphere(n, 1.05, 1.9, Vector3(0, 2.3, 0), Color("3f7a44"), 0.95)
	add_sphere(n, 0.7, 1.3, Vector3(0.55, 2.0, 0.3), Color("4b8a4e"), 0.95)
	add_sphere(n, 0.65, 1.2, Vector3(-0.5, 2.1, -0.3), Color("357040"), 0.95)
	for i in 7:
		var a := i * 1.9
		add_sphere(n, 0.09, 0.16, Vector3(cos(a) * 0.78, 1.85 + 0.45 * sin(a * 1.7), sin(a) * 0.72), fruit, 0.6)
	block_circle(x, z, 0.34)

func add_deco_rock(parent: Node3D, x: float, z: float, s: float) -> void:
	var y := floor_y(x, z)
	var r := add_sphere(parent, 0.45 * s, 0.5 * s, Vector3(x, y + 0.18 * s, z), [Color("8a8880"), Color("9a968c"), Color("777870")][rng.randi() % 3], 0.95)
	r.scale = Vector3(rng.randf_range(0.85, 1.3), rng.randf_range(0.6, 0.9), rng.randf_range(0.85, 1.3))
	r.rotation.y = rng.randf() * TAU
	var cap := add_sphere(parent, 0.4 * s, 0.26 * s, Vector3(x, y + 0.36 * s, z), Color.WHITE, 0.9)
	cap.scale = r.scale
	cap.rotation.y = r.rotation.y
	cap.material_override = snow_mat
	block_circle(x, z, 0.36 * s)

func add_flower_cluster(parent: Node3D, x: float, z: float) -> void:
	var y := floor_y(x, z)
	add_cyl(parent, 0.42, 0.46, 0.04, Vector3(x, y + 0.02, z), Color("4a7c46"), Vector3.ZERO, 0.95)
	var col: Color = FLOWER_COLS[rng.randi() % FLOWER_COLS.size()]
	for i in 6:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(0.08, 0.4)
		var c: Color = col if rng.randf() < 0.7 else Color("f5f1e6")
		add_box(parent, Vector3(0.07, 0.16, 0.07), Vector3(x + cos(a) * rr, y + 0.1, z + sin(a) * rr), Color("3f7a44"), 0.0, 0.9)
		add_sphere(parent, 0.075, 0.11, Vector3(x + cos(a) * rr, y + 0.22, z + sin(a) * rr), c, 0.7)

func make_sheep(home: Vector2, col: Color) -> Dictionary:
	var node := Node3D.new()
	var gy := floor_y(home.x, home.y)
	node.position = Vector3(home.x, gy, home.y)
	add_child(node)
	var wool := add_sphere(node, 0.36, 0.62, Vector3(0, 0.62, 0), col, 0.95)
	wool.scale = Vector3(1.25, 0.95, 1.0)
	add_sphere(node, 0.17, 0.3, Vector3(0, 0.68, -0.42), Color("3f3834"), 0.9)
	add_sphere(node, 0.1, 0.17, Vector3(0, 0.78, -0.36), col.lightened(0.1), 0.95)
	for ex in [-0.15, 0.15]:
		add_box(node, Vector3(0.1, 0.04, 0.14), Vector3(ex, 0.72, -0.46), Color("3f3834"), 0.0, 0.9)
	for lx in [-0.2, 0.2]:
		for lz in [-0.24, 0.24]:
			add_box(node, Vector3(0.08, 0.38, 0.08), Vector3(lx, 0.19, lz), Color("3f3834"), 0.0, 0.9)
	return {"node": node, "home": home, "target": home, "wait": rng.randf_range(0.0, 3.0), "heading": 0.0}

func build_fields_fill(root: Node3D) -> void:
	var f := Node3D.new()
	f.name = "CamposExtra"
	root.add_child(f)
	# rocas: piedras redondeadas en lugar de los cubos del blockout
	for s in world.solids:
		if String(s.get("name", "")) == "Roca":
			var cx := (float(s.x) + float(s.X)) * 0.5
			var cz := (float(s.z) + float(s.Z)) * 0.5
			var base := float(s.y)
			add_sphere(f, 0.72, 0.9, Vector3(cx - 0.18, base + 0.42, cz - 0.1), Color("8a8880"), 0.95)
			add_sphere(f, 0.46, 0.62, Vector3(cx + 0.45, base + 0.3, cz - 0.3), Color("9a968c"), 0.95)
			add_sphere(f, 0.4, 0.52, Vector3(cx + 0.12, base + 0.28, cz + 0.48), Color("777870"), 0.95)
			add_sphere(f, 0.3, 0.4, Vector3(cx - 0.45, base + 0.2, cz + 0.35), Color("8a8880"), 0.95)
			add_sphere(f, 0.62, 0.3, Vector3(cx - 0.18, base + 0.84, cz - 0.1), Color.WHITE, 0.9).material_override = snow_mat
			add_sphere(f, 0.36, 0.2, Vector3(cx + 0.45, base + 0.6, cz - 0.3), Color.WHITE, 0.9).material_override = snow_mat
	# caminos de tierra
	for seg in FIELD_PATHS:
		add_field_path(f, seg[0], seg[1], seg[2])
	# molino con aspas giratorias
	var mx := 12.0
	var mz := 42.5
	for s in world.solids:
		if String(s.get("name", "")) == "Molino":
			mx = float(s.x)
			mz = (float(s.z) + float(s.Z)) * 0.5
	var mill := Node3D.new()
	mill.position = Vector3(mx - 0.28, 6.9, mz)
	mill.rotation.y = PI * 0.5
	f.add_child(mill)
	mill_rotor = Node3D.new()
	mill.add_child(mill_rotor)
	add_cyl(mill_rotor, 0.2, 0.24, 0.5, Vector3.ZERO, Color("5a4030"), Vector3(PI * 0.5, 0, 0), 0.9)
	for k in 4:
		var arm := Node3D.new()
		arm.rotation.z = k * PI * 0.5 + 0.3
		mill_rotor.add_child(arm)
		add_box(arm, Vector3(0.09, 3.9, 0.07), Vector3(0, 1.95, 0), Color("6b4a2c"), 0.0, 0.9)
		add_box(arm, Vector3(0.7, 2.2, 0.04), Vector3(0.4, 2.55, 0.03), Color("e8dcc0"), 0.0, 0.9)
		for r in 4:
			add_box(arm, Vector3(0.78, 0.06, 0.06), Vector3(0.4, 1.55 + r * 0.66, 0.06), Color("b99a6a"), 0.0, 0.9)
	# fuego de campamento
	if can_place(-11.5, 37.0, 1.0):
		add_campfire(f, -11.5, 37.0)
		placed.append(Vector2(-11.5, 37.0))
	# prados de flores
	var flowers := 0
	var tries := 0
	while flowers < 46 and tries < 500:
		tries += 1
		var x := rng.randf_range(-27.5, 27.5)
		var z := rng.randf_range(28.0, 68.0)
		if not can_place(x, z, 0.55):
			continue
		placed.append(Vector2(x, z))
		add_flower_cluster(f, x, z)
		flowers += 1
	# rocas
	var rocks := 0
	tries = 0
	while rocks < 22 and tries < 400:
		tries += 1
		var x := rng.randf_range(-27.0, 27.0)
		var z := rng.randf_range(28.0, 68.0)
		if not can_place(x, z, 0.7):
			continue
		placed.append(Vector2(x, z))
		add_deco_rock(f, x, z, rng.randf_range(0.7, 1.25))
		rocks += 1
	# pinos decorativos (sobre todo en los bordes)
	var pines := 0
	tries = 0
	while pines < 30 and tries < 700:
		tries += 1
		var x := rng.randf_range(-27.0, 27.0)
		var z := rng.randf_range(28.0, 68.0)
		if rng.randf() < 0.6:
			if rng.randf() < 0.5:
				x = (-1.0 if rng.randf() < 0.5 else 1.0) * rng.randf_range(23.5, 28.0)
			else:
				z = rng.randf_range(65.0, 68.2)
		if not can_place(x, z, 0.9):
			continue
		placed.append(Vector2(x, z))
		add_deco_pine(f, x, z, rng.randf_range(0.85, 1.25))
		pines += 1
	# huerto al este
	for p in [[26.8, 34.8, Color("c8362e")], [25.2, 37.8, Color("e89a2a")], [27.4, 43.8, Color("c8362e")], [21.2, 47.6, Color("e89a2a")], [24.6, 51.4, Color("c8362e")], [27.8, 49.8, Color("e89a2a")]]:
		if can_place(p[0], p[1], 1.0):
			placed.append(Vector2(p[0], p[1]))
			add_orchard(f, p[0], p[1], p[2])
	# gavillas extra cerca del molino y las parcelas
	for p in [[10.6, 39.4, 0.4, true], [13.4, 46.6, 1.1, true], [14.8, 46.9, 0.2, false], [19.4, 53.0, 0.7, true], [-22.4, 52.8, 0.3, true], [6.2, 59.8, 1.0, true], [7.4, 60.1, 0.2, false]]:
		if can_place(p[0], p[1], 0.65):
			placed.append(Vector2(p[0], p[1]))
			add_hay_bale(f, p[0], p[1], p[2], p[3])
	# ovejas
	for p in [[16.0, 62.4, Color("f2eee2")], [1.8, 56.8, Color("efe8d8")], [-20.4, 51.8, Color("ece5d4")]]:
		sheep.append(make_sheep(Vector2(p[0], p[1]), p[2]))


func build_pond() -> void:
	var n := Node3D.new()
	n.name = "Estanque"
	add_child(n)
	var cx := POND_CENTER.x
	var cz := POND_CENTER.y
	# orilla de arena
	var sand := CylinderMesh.new()
	sand.top_radius = 1.0
	sand.bottom_radius = 1.0
	sand.height = 0.05
	sand.radial_segments = 36
	sand.rings = 1
	var sm := MeshInstance3D.new()
	sm.mesh = sand
	sm.material_override = mat(Color("8f7a56"), 1.0)
	sm.position = Vector3(cx, 0.02, cz)
	sm.scale = Vector3(POND_RX * 1.14, 1.0, POND_RZ * 1.14)
	n.add_child(sm)
	# agua
	var plane := PlaneMesh.new()
	plane.size = Vector2(POND_RX * 2.0, POND_RZ * 2.0)
	var water := MeshInstance3D.new()
	water.mesh = plane
	water.position = Vector3(cx, 0.055, cz)
	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://shaders/pond.gdshader")
	water.material_override = water_mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(water)
	# piedras alrededor
	for i in 30:
		var a := TAU * float(i) / 30.0 + rng.randf_range(-0.06, 0.06)
		var px := cx + cos(a) * POND_RX * rng.randf_range(1.01, 1.07)
		var pz := cz + sin(a) * POND_RZ * rng.randf_range(1.01, 1.07)
		var r := rng.randf_range(0.18, 0.42)
		add_sphere(n, r, r * 1.5, Vector3(px, r * 0.4, pz), [Color("8a8880"), Color("9a968c"), Color("7a7a74")][i % 3], 0.95)
	# juncos
	for k in [[-2.6, 0.9], [1.8, 1.05], [-1.4, -1.05], [2.7, -0.75], [0.4, 1.1], [-3.4, -0.2]]:
		var bx: float = cx + k[0]
		var bz: float = cz + k[1] * POND_RZ * 0.96
		for j in 5:
			var ox := rng.randf_range(-0.25, 0.25)
			var oz := rng.randf_range(-0.2, 0.2)
			var h := rng.randf_range(0.8, 1.35)
			add_cyl(n, 0.018, 0.028, h, Vector3(bx + ox, h * 0.5, bz + oz), Color("4f7a3e"), Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)), 0.9)
			if j % 3 == 0:
				add_cyl(n, 0.05, 0.05, 0.24, Vector3(bx + ox, h + 0.05, bz + oz), Color("6a4a2a"), Vector3.ZERO, 0.9)
	# nenufares
	for k in [[-1.2, 0.3], [0.6, -0.5], [1.6, 0.45], [-0.3, 0.75], [2.4, 0.1], [-2.0, -0.4], [0.9, 0.15]]:
		var lx: float = cx + k[0] * 1.1
		var lz: float = cz + k[1] * 1.1
		add_cyl(n, 0.26, 0.26, 0.03, Vector3(lx, 0.075, lz), Color("3f7d4a"), Vector3.ZERO, 0.8)
		if rng.randf() < 0.45:
			add_sphere(n, 0.07, 0.1, Vector3(lx + 0.05, 0.13, lz), Color("f2b6c8"), 0.7)
	# embarcadero de madera en la orilla oeste
	var wood := tex_mat("wood", Color(0.72, 0.55, 0.38), 1.1)
	for i in 7:
		var plank_x: float = cx - POND_RX + 1.55 - i * 0.36
		add_box(n, Vector3(0.3, 0.07, 1.15), Vector3(plank_x, 0.24, cz + 0.2 + i * 0.02), Color.WHITE, 0.0, 0.9, wood)
	for pz in [cz - 0.32, cz + 0.72]:
		add_box(n, Vector3(0.11, 0.75, 0.11), Vector3(cx - POND_RX + 1.5, 0.3, pz), Color("5a4030"), 0.0, 0.9)
		add_box(n, Vector3(0.11, 0.75, 0.11), Vector3(cx - POND_RX + 0.0, 0.3, pz), Color("5a4030"), 0.0, 0.9)

# ---------- particulas ambientales ----------

func build_ambient_fx() -> void:
	# polen / motas flotando de dia
	pollen = GPUParticles3D.new()
	pollen.amount = 90
	pollen.lifetime = 7.0
	pollen.preprocess = 7.0
	pollen.local_coords = false
	pollen.visibility_aabb = AABB(Vector3(-20, -4, -20), Vector3(40, 12, 40))
	pollen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(13.0, 2.2, 13.0)
	pm.direction = Vector3(0.3, 0.4, 0.1)
	pm.spread = 180.0
	pm.gravity = Vector3(0.05, 0.03, 0.02)
	pm.initial_velocity_min = 0.08
	pm.initial_velocity_max = 0.3
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	pollen.process_material = pm
	var dot := SphereMesh.new()
	dot.radius = 0.022
	dot.height = 0.044
	dot.radial_segments = 4
	dot.rings = 2
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(1.0, 0.95, 0.72, 0.8)
	pmat.emission_enabled = true
	pmat.emission = Color(1.0, 0.9, 0.6)
	pmat.emission_energy_multiplier = 0.8
	dot.material = pmat
	pollen.draw_pass_1 = dot
	pollen.amount_ratio = 0.0
	pollen.emitting = false
	add_child(pollen)
	# hojas cayendo
	leaves = GPUParticles3D.new()
	leaves.amount = 28
	leaves.lifetime = 6.0
	leaves.preprocess = 6.0
	leaves.local_coords = false
	leaves.visibility_aabb = AABB(Vector3(-18, -8, -18), Vector3(36, 18, 36))
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lm := ParticleProcessMaterial.new()
	lm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	lm.emission_box_extents = Vector3(12.0, 5.0, 12.0)
	lm.direction = Vector3(0.4, -0.2, 0.15)
	lm.spread = 30.0
	lm.gravity = Vector3(0.25, -0.5, 0.1)
	lm.initial_velocity_min = 0.4
	lm.initial_velocity_max = 1.0
	lm.scale_min = 0.6
	lm.scale_max = 1.3
	leaves.process_material = lm
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.11, 0.075)
	var lmat := StandardMaterial3D.new()
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	lmat.billboard_keep_scale = true
	lmat.albedo_color = Color(0.62, 0.72, 0.3)
	lmat.disable_receive_shadows = true
	leaf.material = lmat
	leaves.draw_pass_1 = leaf
	leaves.amount_ratio = 0.0
	leaves.emitting = false
	add_child(leaves)

# ---------- aldeanos ----------

func build_walker_frames(sheet_path: String) -> SpriteFrames:
	var sheet: Texture2D = load(sheet_path)
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var anims := {"idle": [0, 2, 3.0], "walk": [2, 4, 9.0]}
	for anim_name in anims:
		var start: int = anims[anim_name][0]
		var count: int = anims[anim_name][1]
		var speed: float = anims[anim_name][2]
		for row in 8:
			var anim := "%s_%d" % [anim_name, row]
			frames.add_animation(anim)
			frames.set_animation_speed(anim, speed)
			frames.set_animation_loop(anim, true)
			for i in count:
				var atlas := AtlasTexture.new()
				atlas.atlas = sheet
				atlas.region = Rect2((start + i) * 32, row * 32, 32, 32)
				frames.add_frame(anim, atlas)
	return frames

func make_shadow(size: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var m := MeshInstance3D.new()
	m.mesh = quad
	m.rotation_degrees.x = -90.0
	m.position.y = 0.035
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([Color(0.05, 0.06, 0.1, 0.5), Color(0.05, 0.06, 0.1, 0.26), Color(0.05, 0.06, 0.1, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = tex
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.disable_receive_shadows = true
	m.material_override = gm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func facing_from(d: Vector2) -> int:
	return posmod(int(round(atan2(d.x, d.y) / (PI / 4.0))), 8)

func spawn_villager(sheet_index: int, speed: float, points: Array, start_wait := 0.0) -> void:
	var node := Node3D.new()
	add_child(node)
	var sprite := AnimatedSprite3D.new()
	sprite.sprite_frames = villager_frames[sheet_index % villager_frames.size()]
	sprite.pixel_size = 0.062
	sprite.offset = Vector2(0, 15)
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = true
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(sprite)
	node.add_child(make_shadow(0.95))
	var p: Vector2 = points[0]
	node.position = Vector3(p.x, floor_y(p.x, p.y), p.y)
	sprite.play("idle_0")
	npcs.append({"node": node, "sprite": sprite, "points": points, "idx": 1, "speed": speed, "wait": start_wait, "dir": 0, "anim": "idle"})

func build_villagers() -> void:
	spawn_villager(0, 1.35, [Vector2(-4.0, 5.5), Vector2(-4.0, -4.0), Vector2(4.0, -4.5), Vector2(5.5, 1.5), Vector2(3.6, 6.6)])
	spawn_villager(1, 1.5, [Vector2(2.6, 12.2), Vector2(0.0, 16.0), Vector2(0.0, 22.0), Vector2(0.5, 28.0), Vector2(2.2, 33.0), Vector2(0.5, 28.0), Vector2(0.0, 22.0), Vector2(0.0, 16.0)], 2.0)
	spawn_villager(2, 0.85, [Vector2(-6.6, 6.0), Vector2(-5.4, 7.4), Vector2(-4.4, 9.8), Vector2(-5.4, 7.4)], 1.0)
	spawn_villager(3, 1.2, [Vector2(8.0, 6.2), Vector2(5.5, 6.0), Vector2(3.0, 4.6), Vector2(3.2, 7.0)], 3.0)
	spawn_villager(4, 1.05, [Vector2(2.0, 34.0), Vector2(5.0, 41.0), Vector2(-2.0, 39.5), Vector2(-4.0, 33.0), Vector2(-7.0, 30.0)], 1.5)
	spawn_villager(0, 1.3, [Vector2(0.0, 42.5), Vector2(11.8, 43.5), Vector2(11.8, 54.2), Vector2(0.0, 54.2)], 4.0)
	spawn_villager(2, 0.9, [Vector2(-1.0, -17.2), Vector2(5.0, -17.0), Vector2(5.5, -14.0), Vector2(0.0, -13.8), Vector2(-5.0, -14.0), Vector2(-5.0, -17.0)], 0.5)
	spawn_villager(1, 1.15, [Vector2(-7.0, -7.5), Vector2(-7.0, -1.0), Vector2(0.0, -8.0), Vector2(7.0, -7.5), Vector2(7.0, -1.0)], 2.5)
	build_named_npcs()

# NPC con nombre y conversación (Fase 3): quietos en su sitio, con etiqueta y bloqueo.
# Las definiciones (posición, hoja, título, tienda y misión) están en data.json -> npcs.
func build_named_npcs() -> void:
	npcs_named.clear()
	var defs: Dictionary = GameData.npcs().duplicate(true)
	defs["barbero"] = {"name": "Tilda", "title": "Barbera de Aldea Alba", "sheet": "purple", "pos": [-3.4, 6.4], "facing": 2}
	var sheets := ["blue", "red", "purple", "cream", "gray"]
	for id in defs.keys():
		var def: Dictionary = defs[id]
		var pos: Array = def.get("pos", [0, 0])
		var x := float(pos[0])
		var z := float(pos[1])
		var node := Node3D.new()
		node.name = "NPC_" + str(id)
		add_child(node)
		var sprite := AnimatedSprite3D.new()
		var si: int = maxi(0, sheets.find(str(def.get("sheet", "blue"))))
		sprite.sprite_frames = villager_frames[si % villager_frames.size()]
		sprite.pixel_size = 0.062
		sprite.offset = Vector2(0, 15)
		sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sprite.shaded = true
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(sprite)
		node.add_child(make_shadow(0.95))
		node.position = Vector3(x, floor_y(x, z), z)
		var dir: int = posmod(int(def.get("facing", 0)), 8)
		sprite.play("idle_%d" % dir)
		var label := Label3D.new()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 34
		label.pixel_size = 0.0062
		label.outline_size = 11
		label.modulate = Color("fff0c4")
		label.outline_modulate = Color("182030")
		label.position = Vector3(0, 2.2, 0)
		var title_s := str(def.get("title", ""))
		var short_title := title_s.split(" ")[0] if title_s != "" else ""
		label.text = str(def.get("name", "NPC")) + ((" · " + short_title) if short_title != "" else "")
		node.add_child(label)
		npcs_named[str(id)] = {"id": str(id), "node": node, "sprite": sprite, "label": label, "pos": node.position, "def": def}
		# el jugador no atraviesa al NPC
		if not blocked(x, z):
			block_circle(x, z, 0.42)

func update_villagers(delta: float, night: float) -> void:
	for c in npcs:
		var node: Node3D = c["node"]
		var sprite: AnimatedSprite3D = c["sprite"]
		var points: Array = c["points"]
		if night > 0.55:
			c["anim"] = "idle"
			_play(sprite, "idle", c["dir"])
			continue
		if c["wait"] > 0.0:
			c["wait"] = float(c["wait"]) - delta
			c["anim"] = "idle"
			if c["wait"] <= 0.0:
				c["idx"] = (int(c["idx"]) + 1) % points.size()
			_play(sprite, "idle", c["dir"])
			continue
		var target: Vector2 = points[int(c["idx"])]
		var pos := node.position
		var d := Vector2(target.x - pos.x, target.y - pos.z)
		if d.length() < 0.15:
			c["wait"] = rng.randf_range(1.2, 4.5)
			c["anim"] = "idle"
			_play(sprite, "idle", c["dir"])
			continue
		var dirv := d.normalized()
		c["dir"] = facing_from(dirv)
		c["anim"] = "walk"
		var step: float = minf(float(c["speed"]) * delta, d.length())
		var nx: float = pos.x + dirv.x * step
		var nz: float = pos.z + dirv.y * step
		node.position = Vector3(nx, floor_y(nx, nz), nz)
		_play(sprite, "walk", c["dir"])

func _play(sprite: AnimatedSprite3D, anim_name: String, dir: int) -> void:
	var want := "%s_%d" % [anim_name, dir]
	if sprite.animation != want or not sprite.is_playing():
		sprite.play(want)

# ---------- animales ----------

func build_animals() -> void:
	# gallinas
	var homes := [Vector2(-4.8, 8.6), Vector2(2.6, -6.2), Vector2(9.0, 11.0), Vector2(18.6, 57.4), Vector2(3.2, 56.0)]
	var sizes := [1.0, 0.9, 1.05, 0.95, 1.0]
	var cols := [Color("f4efe4"), Color("c98a4a"), Color("f4efe4"), Color("b8783e"), Color("f0e8d8")]
	for i in homes.size():
		chickens.append(make_chicken(homes[i], sizes[i], cols[i]))
	# mariposas
	var spots := [Vector2(-6.0, 6.5), Vector2(5.2, -5.0), Vector2(-9.5, 5.0), Vector2(6.0, 11.0), Vector2(-25.0, 56.5), Vector2(23.0, 57.5), Vector2(3.2, 62.3), Vector2(-14.0, 31.0)]
	var bcols := [Color("f6d35a"), Color("f5f1e6"), Color("7fb8f0"), Color("f08a5a"), Color("f6d35a"), Color("f0a0c0"), Color("f5f1e6"), Color("a678de")]
	for i in spots.size():
		butterflies.append(make_butterfly(spots[i], bcols[i % bcols.size()]))
	# pajaros en el cielo
	var centers := [Vector3(0, 0, 2), Vector3(-4, 0, 15), Vector3(2, 0, 34), Vector3(-8, 0, 9), Vector3(6, 0, 48)]
	for i in 5:
		birds.append(make_bird(centers[i], 8.0 + i * 2.2, 11.0 + (i % 3) * 1.6, rng.randf() * TAU, 1.8 + i * 0.25))

func make_chicken(home: Vector2, s: float, col: Color) -> Dictionary:
	var node := Node3D.new()
	var gy := floor_y(home.x, home.y)
	node.position = Vector3(home.x, gy, home.y)
	add_child(node)
	var body := add_sphere(node, 0.17 * s, 0.28 * s, Vector3(0, 0.26 * s, 0), col, 0.9)
	body.scale = Vector3(1.15, 0.95, 0.9)
	add_sphere(node, 0.11 * s, 0.2 * s, Vector3(0, 0.32 * s, -0.14 * s), col.lerp(Color.WHITE, 0.15), 0.9)
	add_box(node, Vector3(0.04 * s, 0.09 * s, 0.1 * s), Vector3(0, 0.4 * s, -0.13 * s), Color("c83a2e"))
	add_box(node, Vector3(0.05 * s, 0.04 * s, 0.09 * s), Vector3(0, 0.33 * s, -0.25 * s), Color("e8a03a"))
	var head := Node3D.new()
	head.position = Vector3(0, 0.3 * s, -0.16 * s)
	node.add_child(head)
	var hb := add_sphere(head, 0.085 * s, 0.16 * s, Vector3(0, 0.07 * s, -0.03 * s), col.lerp(Color.WHITE, 0.1), 0.9)
	hb.scale = Vector3(0.9, 1.0, 0.95)
	add_box(head, Vector3(0.035 * s, 0.07 * s, 0.08 * s), Vector3(0, 0.15 * s, -0.03 * s), Color("c83a2e"))
	add_cyl(head, 0.0, 0.03 * s, 0.09 * s, Vector3(0, 0.04 * s, -0.12 * s), Color("e8a03a"), Vector3(-PI * 0.5, 0, 0))
	add_sphere(node, 0.09 * s, 0.16 * s, Vector3(0, 0.34 * s, 0.16 * s), col.lerp(Color.WHITE, 0.2), 0.9)
	for lx in [-0.06, 0.06]:
		add_box(node, Vector3(0.03 * s, 0.14 * s, 0.03 * s), Vector3(lx * s, 0.08 * s, 0), Color("d8963a"))
	return {"node": node, "head": head, "home": home, "s": s, "target": home, "wait": rng.randf_range(0.5, 3.0), "heading": 0.0, "peck": rng.randf() * 10.0}

func make_butterfly(center: Vector2, col: Color) -> Dictionary:
	var node := Node3D.new()
	var gy := floor_y(center.x, center.y)
	node.position = Vector3(center.x, gy + 0.8, center.y)
	add_child(node)
	var mat_w := StandardMaterial3D.new()
	mat_w.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_w.albedo_color = col
	mat_w.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_w.disable_receive_shadows = true
	var wings := []
	for side in [-1.0, 1.0]:
		var hinge := Node3D.new()
		node.add_child(hinge)
		var quad := QuadMesh.new()
		quad.size = Vector2(0.16, 0.12)
		var wm := MeshInstance3D.new()
		wm.mesh = quad
		wm.material_override = mat_w
		wm.position.x = side * 0.085
		wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hinge.add_child(wm)
		hinge.rotation.y = side * 0.6
		wings.append([hinge, side])
	add_box(node, Vector3(0.025, 0.025, 0.12), Vector3.ZERO, Color("3a2e24"))
	return {"node": node, "wings": wings, "center": center, "gy": gy, "phase": rng.randf() * TAU, "speed": rng.randf_range(0.5, 0.9), "radius": rng.randf_range(0.9, 1.8), "height": rng.randf_range(0.5, 1.15)}

func make_bird(center, radius: float, height: float, phase: float, speed: float) -> Dictionary:
	var node := Node3D.new()
	add_child(node)
	var c: Vector3 = center
	node.position = Vector3(c.x + cos(phase) * radius, height, c.z + sin(phase) * radius)
	var wm := StandardMaterial3D.new()
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.albedo_color = Color("2c2f3a")
	wm.disable_receive_shadows = true
	var wings := []
	for side in [-1.0, 1.0]:
		var hinge := Node3D.new()
		node.add_child(hinge)
		var bm := BoxMesh.new()
		bm.size = Vector3(0.55, 0.035, 0.16)
		var wm2 := MeshInstance3D.new()
		wm2.mesh = bm
		wm2.material_override = wm
		wm2.position.x = side * 0.28
		wm2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hinge.add_child(wm2)
		wings.append([hinge, side])
	var body := BoxMesh.new()
	body.size = Vector3(0.12, 0.08, 0.34)
	var b := MeshInstance3D.new()
	b.mesh = body
	b.material_override = wm
	node.add_child(b)
	return {"node": node, "wings": wings, "center": c, "radius": radius, "height": height, "phase": phase, "speed": speed}

func update_animals(delta: float, night: float, daylight: float, wet: float) -> void:
	# gallinas: picotean y caminan cerca de su casa
	for c in chickens:
		var node: Node3D = c["node"]
		var home: Vector2 = c["home"]
		c["wait"] = float(c["wait"]) - delta
		var target: Vector2 = c["target"]
		var pos := Vector3(node.position.x, 0, node.position.z)
		if c["wait"] <= 0.0:
			if Vector2(pos.x, pos.z).distance_to(target) < 0.25 or rng.randf() < 0.25:
				var a := rng.randf() * TAU
				var r := rng.randf_range(0.3, 1.8)
				c["target"] = Vector2(home.x + cos(a) * r, home.y + sin(a) * r)
				c["wait"] = rng.randf_range(1.0, 3.5)
		var d := Vector2(float(c["target"].x) - pos.x, float(c["target"].y) - pos.z)
		if d.length() > 0.12:
			var dirv := d.normalized()
			c["heading"] = atan2(-dirv.x, -dirv.y)
			var nx: float = pos.x + dirv.x * 0.75 * delta
			var nz: float = pos.z + dirv.y * 0.75 * delta
			node.position = Vector3(nx, floor_y(nx, nz), nz)
			node.rotation.y = lerp_angle(node.rotation.y, float(c["heading"]), clampf(delta * 6.0, 0.0, 1.0))
		# picoteo de la cabeza
		var peck: Node3D = c["head"]
		var bob := maxf(0.0, sin(t * 2.2 + float(c["peck"]))) * 0.5
		peck.rotation.x = lerpf(peck.rotation.x, bob, clampf(delta * 8.0, 0.0, 1.0))
	# mariposas
	var bf_vis := daylight > 0.25 and wet < 0.4
	for b in butterflies:
		var node: Node3D = b["node"]
		node.visible = bf_vis
		if not bf_vis:
			continue
		var ph: float = float(b["phase"]) + t * float(b["speed"])
		var r: float = float(b["radius"])
		var center: Vector2 = b["center"]
		var x: float = center.x + cos(ph) * r + sin(ph * 2.3) * r * 0.35
		var z: float = center.y + sin(ph * 1.3) * r + cos(ph * 2.7) * r * 0.3
		var y: float = float(b["gy"]) + float(b["height"]) + sin(ph * 2.1) * 0.22
		node.position = Vector3(x, y, z)
		node.rotation.y = sin(ph * 0.7) * 0.8
		var flap: float = sin(t * 17.0 + ph * 3.0) * 0.9 + 0.5
		for w in b["wings"]:
			var hinge: Node3D = w[0]
			hinge.rotation.z = float(w[1]) * flap
	# pajaros: circulos amplios en el cielo
	var bird_vis := daylight > 0.3 and wet < 0.5
	for b in birds:
		var node: Node3D = b["node"]
		node.visible = bird_vis
		if not bird_vis:
			continue
		var ph2: float = float(b["phase"]) + t * float(b["speed"]) / float(b["radius"])
		var c2: Vector3 = b["center"]
		var r2: float = b["radius"]
		node.position = Vector3(c2.x + cos(ph2) * r2, float(b["height"]) + sin(ph2 * 3.0) * 0.4, c2.z + sin(ph2) * r2)
		node.rotation.y = -ph2 + PI * 0.5
		var flap2: float = sin(t * 8.0 + float(b["phase"]) * 3.0) * 0.55
		for w in b["wings"]:
			var hinge: Node3D = w[0]
			hinge.rotation.z = float(w[1]) * flap2

# ---------- proceso ----------

func _process(delta: float) -> void:
	if life == null:
		return
	t += delta
	var ph: Dictionary = life.day_phase()
	var night: float = ph["night"]
	var daylight: float = ph["daylight"]
	var rain: float = life.rain_amount
	var snow: float = life.snow_amount
	var fog: float = life.fog_amount
	var storm: float = life.storm_amount
	var cloud: float = life.cloud_amount
	var wet: float = clampf(rain + snow * 0.8 + storm, 0.0, 1.0)
	# ventanas y farolillos: se encienden de noche o con mal tiempo
	var glow: float = clampf(night + cloud * 0.3 + rain * 0.2 + fog * 0.25, 0.0, 1.0)
	window_mat.emission_energy_multiplier = 0.15 + 2.6 * glow
	lantern_mat.emission_energy_multiplier = 0.9 + 1.6 * glow
	# agua del estanque
	if water_mat != null:
		water_mat.set_shader_parameter("wind", clampf(rain * 0.6 + storm * 1.0, 0.0, 1.0))
		water_mat.set_shader_parameter("brightness", lerpf(1.0, 0.32, night) * lerpf(1.0, 0.78, cloud))
		water_mat.set_shader_parameter("freeze", clampf(snow_cover * 1.05, 0.0, 1.0))
	update_valdoria_lights(night, glow)
	# --- clima sobre el mundo: suelo mojado, charcos, nieve acumulada ---
	var focus: Vector3 = life.focus_point
	var rainy := clampf(rain + storm * 0.35, 0.0, 1.0)
	if rainy > wet_ground:
		wet_ground = move_toward(wet_ground, rainy, delta * 0.2)
	else:
		wet_ground = move_toward(wet_ground, rainy, delta * 0.07)
	if rainy > puddle:
		puddle = move_toward(puddle, rainy, delta * 0.12)
	else:
		puddle = move_toward(puddle, rainy, delta * 0.05)
	var snow_target := clampf(snow, 0.0, 1.0)
	if snow_target > snow_cover:
		snow_cover = move_toward(snow_cover, snow_target, delta * 0.06)
	else:
		snow_cover = move_toward(snow_cover, snow_target, delta * 0.05)
	for fm in ground_mats:
		var gm: ShaderMaterial = fm["mat"]
		gm.set_shader_parameter("snow", snow_cover)
		gm.set_shader_parameter("wet", wet_ground)
	snow_mat.albedo_color = Color(0.93, 0.96, 1.0, clampf(snow_cover * 0.96, 0.0, 0.96))
	mist_mat.albedo_color = Color(0.86, 0.9, 0.93, clampf(fog * 0.32, 0.0, 0.28))
	if puddle_mat != null:
		puddle_mat.set_shader_parameter("wet", clampf(puddle, 0.0, 1.0))
		puddle_mat.set_shader_parameter("brightness", lerpf(1.0, 0.42, night) * lerpf(1.0, 0.8, cloud))
	if splashes != null:
		var sr := clampf(rain * (1.0 - snow * 0.7) * (0.55 + 0.45 * wet_ground), 0.0, 1.0)
		splashes.position = focus + Vector3(0, 0.25, 0)
		splashes.amount_ratio = sr
		splashes.emitting = sr > 0.03
	for ms in mists:
		var mnode: MeshInstance3D = ms["node"]
		var mbase: Vector3 = ms["pos"]
		var mph: float = float(ms["phase"])
		mnode.position = mbase + Vector3(sin(t * 0.05 + mph) * 2.2, 0.0, cos(t * 0.04 + mph * 1.7) * 1.4)
	if snowman != null:
		snowman.visible = snow_cover > 0.42
	# particulas ambientales
	if pollen != null:
		var pr := clampf(daylight * (1.0 - wet) * (1.0 - fog * 0.6) * 0.85, 0.0, 1.0)
		pollen.position = focus + Vector3(0, 1.8, 0)
		pollen.amount_ratio = pr
		pollen.emitting = pr > 0.04
	if leaves != null:
		leaves.position = focus + Vector3(0, 7.0, 0)
		leaves.amount_ratio = 0.7
		leaves.emitting = true
	if mill_rotor != null:
		mill_rotor.rotation.z += delta * (0.32 + (rain + storm) * 0.5)
	for fd in fires:
		var fl: float = float(fd["phase"]) + t
		var light: OmniLight3D = fd["light"]
		light.light_energy = (1.0 + 0.3 * sin(fl * 9.0) + 0.18 * sin(fl * 17.0)) * (0.55 + night * 0.9)
		var flame: MeshInstance3D = fd["flame"]
		var fs := 1.0 + 0.12 * sin(fl * 11.0) + 0.08 * sin(fl * 19.0)
		flame.scale = Vector3(fs, fs * (1.0 + 0.1 * sin(fl * 13.0)), fs)
	update_sheep(delta)
	update_villagers(delta, night)
	update_animals(delta, night, daylight, wet)
	_update_city_population(delta, focus)

func update_sheep(delta: float) -> void:
	for sh in sheep:
		var node: Node3D = sh["node"]
		var home: Vector2 = sh["home"]
		sh["wait"] = float(sh["wait"]) - delta
		var target: Vector2 = sh["target"]
		var pos := node.position
		var to := Vector2(target.x - pos.x, target.y - pos.z)
		if to.length() < 0.25 or float(sh["wait"]) <= 0.0:
			if to.length() < 0.25:
				sh["wait"] = rng.randf_range(2.0, 6.0)
			if float(sh["wait"]) <= 0.0:
				var a := rng.randf() * TAU
				var r := rng.randf_range(0.5, 2.4)
				sh["target"] = Vector2(home.x + cos(a) * r, home.y + sin(a) * r)
				sh["wait"] = rng.randf_range(3.0, 7.0)
		if to.length() > 0.3 and float(sh["wait"]) > 0.0:
			var dirv := to.normalized()
			var nx: float = pos.x + dirv.x * 0.55 * delta
			var nz: float = pos.z + dirv.y * 0.55 * delta
			if pond_uv(nx, nz).length() > 1.25:
				sh["heading"] = atan2(-dirv.x, -dirv.y)
				node.position = Vector3(nx, floor_y(nx, nz), nz)
				node.rotation.y = lerp_angle(node.rotation.y, float(sh["heading"]), clampf(delta * 4.0, 0.0, 1.0))

# ---------- Valdoria (Fase B): ciudad al sur de Campos del Sur ----------

func _add_valdoria_floor(nm: String, x0: float, z0: float, x1: float, z1: float) -> void:
	world.floors.append({
		"type": "land", "axis": "", "end": 0.0, "thickness": 0.65,
		"name": nm, "x": x0, "z": z0, "X": x1, "Z": z1, "y": 0.0,
	})

# Suelos y bloqueadores de Valdoria en memoria (walk-data.json no se modifica).
# Registro de Valdoria nueva en memoria (walk-data.json no se modifica): desactiva las
# 8 casas viejas sustituidas y añade suelos, escaleras, rampas, sólidos y puntos de aparición.
func _register_valdoria_world() -> void:
	if _valdoria_registered or world.is_empty():
		return
	if not world.has("floors") or not (world.floors is Array):
		world["floors"] = []
	if not world.has("solids") or not (world.solids is Array):
		world["solids"] = []
	if not world.has("spots") or not (world.spots is Array):
		world["spots"] = []
	_valdoria_registered = true
	old_house_indices = CityE.mark_old_houses(world)
	CityE.register_world(world, self)


func _valdoria_ground_material(tex_name: String, tint: Color, scale: float, rough := 0.9) -> ShaderMaterial:
	var m := ground_mat(tex_name, tint, scale, rough)
	for g in ground_mats:
		if g.get("mat") == m:
			return m
	ground_mats.append({"mat": m})
	return m

func _add_valdoria_plane(parent: Node3D, cx: float, cz: float, w: float, d: float, y: float, material: Material) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, d)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = material
	mi.position = Vector3(cx, y, cz)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _valdoria_world(local: Vector3, center: Vector2, ry: float) -> Vector3:
	return Vector3(center.x, 0.0, center.y) + local.rotated(Vector3.UP, ry)

# ---------- Valdoria rehecha (Fase E): escena horneada, carteles y poblacion ----------

func _build_city_landings_visual(root: Node3D) -> void:
	var slab := mat(Color("8b8880"), 0.9)
	var edge := mat(Color("6f6c65"), 0.92)
	for lg in [[-8.8, -4.0], [4.0, 8.8], [-21.0, -16.5], [16.5, 21.0]]:
		var x0: float = float(lg[0])
		var x1: float = float(lg[1])
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(x1 - x0, 0.34, 2.0)
		mi.mesh = bm
		mi.material_override = slab
		mi.position = Vector3((x0 + x1) * 0.5, -0.17, -30.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		var rim_i := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(x1 - x0, 0.08, 0.1)
		rim_i.mesh = rm
		rim_i.material_override = edge
		rim_i.position = Vector3((x0 + x1) * 0.5, -0.35, -30.96)
		rim_i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(rim_i)


func build_city_nueva() -> void:
	valdoria_houses.clear()
	valdoria_npcs.clear()
	valdoria_palace_glow = null
	valdoria_state = {}
	valdoria_root = Node3D.new()
	valdoria_root.name = "Valdoria"
	add_child(valdoria_root)
	city_root = null
	if ResourceLoader.exists(CityE.SCENE_PATH):
		var ps = load(CityE.SCENE_PATH)
		if ps != null:
			var inst = ps.instantiate()
			inst.name = "CiudadNueva"
			valdoria_root.add_child(inst)
			city_root = inst
			for ch in inst.get_children():
				if ch is DirectionalLight3D:
					ch.visible = false
					ch.light_energy = 0.0
				elif ch is WorldEnvironment:
					ch.environment = null
					ch.queue_free()
	CityE.build_signs(valdoria_root, true)
	_build_city_landings_visual(valdoria_root)
	city_pop_t = 0.0
	_build_city_population()
	_build_city_animals()
	set_valdoria_state({})


func _city_prep_lists() -> void:
	if not _city_land_floors.is_empty():
		return
	for f in world.floors:
		if str(f.get("type", "land")) == "land":
			_city_land_floors.append(f)
	for sd in world.solids:
		if not bool(sd.get("disabled", false)):
			_city_solid_list.append(sd)


func _city_floor_nan(x: float, z: float) -> float:
	_city_prep_lists()
	var key: int = int(round(x * 10.0)) * 1000003 + int(round(z * 10.0))
	if _city_floor_cache.has(key):
		return float(_city_floor_cache[key])
	var res := NAN
	for f in _city_land_floors:
		if x >= float(f.x) and x <= float(f.X) and z >= float(f.z) and z <= float(f.Z):
			res = float(f.y)
			break
	_city_floor_cache[key] = res
	return res


func _city_point_free(x: float, z: float, pad: float = 0.45) -> bool:
	_city_prep_lists()
	var key: int = int(round(x * 10.0)) * 1000003 + int(round(z * 10.0)) + int(round(pad * 100.0)) * 7919
	if _city_free_cache.has(key):
		return bool(_city_free_cache[key])
	var res := true
	if is_nan(_city_floor_nan(x, z)):
		res = false
	else:
		for sd in _city_solid_list:
			if x >= float(sd.x) - pad and x <= float(sd.X) + pad and z >= float(sd.z) - pad and z <= float(sd.Z) + pad:
				res = false
				break
	_city_free_cache[key] = res
	return res


# Hasta 64 vecinos simples repartidos por calles y plazas; se activan los 40 mas cercanos.
func _build_city_population() -> void:
	city_population.clear()
	city_pop_root = Node3D.new()
	city_pop_root.name = "PoblacionAmbiental"
	valdoria_root.add_child(city_pop_root)
	if not CityE.has_data() or villager_frames.is_empty():
		return
	var rngp := RandomNumberGenerator.new()
	rngp.seed = 20261225
	var streets: Array = []
	for st in CityE.minimap_data().get("streets", []):
		if st is Dictionary and (float(st.get("x1", 0.0)) - float(st.get("x0", 0.0)) >= 3.0 or float(st.get("z1", 0.0)) - float(st.get("z0", 0.0)) >= 3.0):
			streets.append(st)
	for pz in CityE.minimap_data().get("plazas", []):
		if pz is Dictionary:
			streets.append(pz)
	if streets.is_empty():
		return
	var guard := 0
	while city_population.size() < 64 and guard < 3000:
		guard += 1
		var st: Dictionary = streets[rngp.randi() % streets.size()]
		var x0 := minf(float(st["x0"]), float(st["x1"])) + 0.7
		var x1 := maxf(float(st["x0"]), float(st["x1"])) - 0.7
		var z0 := minf(float(st["z0"]), float(st["z1"])) + 0.7
		var z1 := maxf(float(st["z0"]), float(st["z1"])) - 0.7
		if x1 <= x0 or z1 <= z0:
			continue
		var px := rngp.randf_range(x0, x1)
		var pz := rngp.randf_range(z0, z1)
		if not _city_point_free(px, pz, 0.55):
			continue
		if rngp.randf() < 0.5 and (x1 - x0) >= (z1 - z0):
			var mz := clampf(pz, z0, z1)
			pz = mz
			var a := Vector2(x0, pz)
			var b2 := Vector2(x1, pz)
			if not (_city_point_free(a.x, a.y, 0.55) and _city_point_free(b2.x, b2.y, 0.55)):
				continue
		else:
			if (x1 - x0) > (z1 - z0):
				px = clampf(px, x0, x1)
			var a2 := Vector2(px, z0)
			var b3 := Vector2(px, z1)
			if not (_city_point_free(a2.x, a2.y, 0.55) and _city_point_free(b3.x, b3.y, 0.55)):
				continue
		var p0 := Vector2(px, pz)
		for cand in city_population:
			if (cand["pos"] as Vector2).distance_to(p0) < 2.0:
				p0 = Vector2.INF
				break
		if is_inf(p0.x):
			continue
		var node := Node3D.new()
		node.name = "VecinoAmb_%02d" % city_population.size()
		city_pop_root.add_child(node)
		var si: int = city_population.size() % maxi(1, villager_frames.size())
		var sprite := AnimatedSprite3D.new()
		sprite.sprite_frames = villager_frames[si]
		sprite.pixel_size = 0.062
		sprite.offset = Vector2(0, 15)
		sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sprite.shaded = true
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.play("idle_0")
		node.add_child(sprite)
		node.visible = false
		var dirv := Vector2(1.0, 0.0) if rngp.randf() < 0.5 else Vector2(0.0, 1.0)
		var aa := p0 - dirv * minf(4.0, rngp.randf_range(2.0, 6.0))
		var bb := p0 + dirv * minf(4.0, rngp.randf_range(2.0, 6.0))
		if _city_point_free(aa.x, aa.y, 0.55) and _city_point_free(bb.x, bb.y, 0.55):
			pass
		else:
			aa = p0
			bb = p0 + dirv * 1.5
			if not _city_point_free(bb.x, bb.y, 0.55):
				bb = p0
		city_population.append({
			"node": node, "sprite": sprite, "a": aa, "b": bb, "pos": p0,
			"t": rngp.randf_range(0.0, 1.0), "dir": 1.0 if rngp.randf() < 0.5 else -1.0,
			"speed": rngp.randf_range(0.55, 1.05), "sheet": si, "active": false, "facing": 0,
		})


func _build_city_animals() -> void:
	city_animals.clear()
	city_birds.clear()
	if city_pop_root == null:
		return
	var rnga := RandomNumberGenerator.new()
	rnga.seed = 20261226
	var homes := [
		[Vector2(-5.0, -15.0), 5.5], [Vector2(4.0, -16.5), 4.5], [Vector2(5.0, -132.0), 6.0],
		[Vector2(-6.0, -133.5), 5.0], [Vector2(-8.0, -74.0), 5.5], [Vector2(7.0, -76.0), 5.0],
		[Vector2(-12.0, -49.0), 6.0], [Vector2(11.0, -48.0), 5.0], [Vector2(-10.0, 6.0), 5.5],
		[Vector2(9.0, 8.0), 4.5], [Vector2(-6.0, -270.0), 5.0], [Vector2(8.0, -272.0), 4.5],
	]
	var body_mats := [Color("d8c7a2"), Color("b98b4e"), Color("8d8f96"), Color("e9e2d0"), Color("a06a3c"), Color("c9c2b0")]
	for i in homes.size():
		var home: Vector2 = homes[i][0]
		if not _city_point_free(home.x, home.y, 0.3):
			var found := false
			for off in [Vector2(0.9, 0.0), Vector2(-0.9, 0.0), Vector2(0.0, 0.9), Vector2(0.0, -0.9), Vector2(1.5, 1.0), Vector2(-1.5, 1.0), Vector2(1.5, -1.0), Vector2(-1.5, -1.0), Vector2(2.4, 0.0), Vector2(-2.4, 0.0), Vector2(0.0, 2.4), Vector2(0.0, -2.4)]:
				if _city_point_free(home.x + off.x, home.y + off.y, 0.3):
					home = Vector2(home.x + off.x, home.y + off.y)
					found = true
					break
			if not found:
				continue
		var node := Node3D.new()
		node.name = "AnimalAmb_%02d" % i
		city_pop_root.add_child(node)
		var mat_a := mat(body_mats[i % body_mats.size()], 0.9)
		var body := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var big: bool = i % 3 == 0
		bm.size = Vector3(0.42 if not big else 0.62, 0.32 if not big else 0.46, 0.72 if not big else 0.95)
		body.mesh = bm
		body.material_override = mat_a
		body.position = Vector3(0, 0.24 if not big else 0.32, 0)
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(body)
		if not big:
			var head := MeshInstance3D.new()
			var hm := BoxMesh.new()
			hm.size = Vector3(0.24, 0.24, 0.24)
			head.mesh = hm
			head.material_override = mat_a
			head.position = Vector3(0, 0.42, -0.4)
			head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(head)
		var y0 := _city_floor_nan(home.x, home.y)
		node.position = Vector3(home.x, y0 if not is_nan(y0) else 0.0, home.y)
		city_animals.append({"node": node, "home": home, "r": float(homes[i][1]), "target": home,
			"wait": rnga.randf_range(0.5, 4.0), "speed": 0.35 if big else 0.55, "heading": 0.0})
	var bird_mats := [mat(Color("2d3442"), 0.9), mat(Color("6a5440"), 0.9), mat(Color("e6e1d5"), 0.9)]
	var bird_c := [Vector2(0.0, -8.0), Vector2(-30.0, -76.0), Vector2(24.0, -76.0), Vector2(0.0, -132.0),
		Vector2(-40.0, -160.0), Vector2(0.0, -210.0), Vector2(0.0, -270.0), Vector2(-80.0, -48.0),
		Vector2(70.0, -48.0), Vector2(0.0, 6.0)]
	for bi in bird_c.size():
		var bc: Vector2 = bird_c[bi]
		if not _city_point_free(bc.x, bc.y, 0.2):
			continue
		var bn := Node3D.new()
		bn.name = "AveAmb_%02d" % bi
		city_pop_root.add_child(bn)
		var bmesh := MeshInstance3D.new()
		var bq := BoxMesh.new()
		bq.size = Vector3(0.62, 0.06, 0.18)
		bmesh.mesh = bq
		bmesh.material_override = bird_mats[bi % bird_mats.size()]
		bmesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bn.add_child(bmesh)
		var by := _city_floor_nan(bc.x, bc.y)
		var base_y := (by if not is_nan(by) else 0.0) + 9.5 + float(bi % 4) * 1.8
		city_birds.append({"node": bn, "center": bc, "y": base_y, "radius": 6.0 + float((bi * 7) % 9), "phase": rnga.randf() * TAU, "speed": 0.35 + float(bi % 5) * 0.05})
		bn.visible = false
		bn.position = Vector3(bc.x + 6.0, base_y, bc.y)


func _update_city_population(delta: float, focus: Vector3) -> void:
	if city_pop_root == null or (city_population.is_empty() and city_animals.is_empty()):
		return
	city_pop_t += delta
	var in_or_near := focus.z < 45.0 and absf(focus.x) < 185.0
	var active_set := {}
	if in_or_near and not city_population.is_empty():
		# La lista de 40 vecinos activos solo se recalcula al moverse mas de 1,5 m.
		if _city_pop_active_set.is_empty() or Vector2(focus.x - _city_pop_rank_pos.x, focus.z - _city_pop_rank_pos.y).length() > 1.5 or _city_pop_rank_pos.y > 45.0:
			var ranked: Array = []
			for i in city_population.size():
				var c: Dictionary = city_population[i]
				var p: Vector2 = c["pos"]
				ranked.append([Vector2(p.x - focus.x, p.y - focus.z).length(), i])
			ranked.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
			for k in mini(40, ranked.size()):
				active_set[int(ranked[k][1])] = true
			_city_pop_active_set = active_set
			_city_pop_rank_pos = Vector2(focus.x, focus.z)
		else:
			active_set = _city_pop_active_set
		for i in city_population.size():
			var c2: Dictionary = city_population[i]
			var node: Node3D = c2["node"]
			var want: bool = active_set.has(i)
			if not want:
				if bool(c2["active"]):
					node.visible = false
					c2["active"] = false
				continue
			if not bool(c2["active"]):
				c2["active"] = true
				node.visible = true
	else:
		_city_pop_active_set = {}
		_city_pop_rank_pos = Vector2(99999.0, 99999.0)
		for c3 in city_population:
			if bool(c3["active"]):
				(c3["node"] as Node3D).visible = false
				c3["active"] = false
	# El movimiento (y el chequeo de suelo) se actualiza a 20 Hz para no recorrer
	# 495 solidos por cada vecino en cada fotograma.
	_city_pop_move_acc += delta
	if _city_pop_move_acc < 0.05:
		return
	var mdt := _city_pop_move_acc
	_city_pop_move_acc = 0.0
	if in_or_near and not city_population.is_empty():
		for i in city_population.size():
			var c2: Dictionary = city_population[i]
			if not bool(c2["active"]):
				continue
			var node: Node3D = c2["node"]
			var a: Vector2 = c2["a"]
			var b2: Vector2 = c2["b"]
			var span := b2 - a
			var length := span.length()
			if length > 0.05:
				c2["t"] = float(c2["t"]) + float(c2["dir"]) * float(c2["speed"]) * mdt / length
				if float(c2["t"]) >= 1.0:
					c2["t"] = 1.0
					c2["dir"] = -1.0
				elif float(c2["t"]) <= 0.0:
					c2["t"] = 0.0
					c2["dir"] = 1.0
				var np: Vector2 = a + span * float(c2["t"])
				if _city_point_free(np.x, np.y, 0.4):
					c2["pos"] = np
					node.position = Vector3(np.x, _city_floor_nan(np.x, np.y), np.y)
			var mvdir: Vector2 = span * float(c2["dir"])
			if mvdir.length() > 0.01:
				var f: int = facing_from(mvdir.normalized())
				if f != int(c2["facing"]):
					c2["facing"] = f
				var spr: AnimatedSprite3D = c2["sprite"]
				if not spr.is_playing() or spr.animation != "walk_%d" % f:
					spr.play("walk_%d" % f)
	# animales
	for an in city_animals:
		var an_node: Node3D = an["node"]
		var home2: Vector2 = an["home"]
		var far: bool = Vector2(home2.x - focus.x, home2.y - focus.z).length() > 75.0
		an_node.visible = not far
		if far:
			continue
		an["wait"] = float(an["wait"]) - mdt
		var tgt: Vector2 = an["target"]
		var pos2 := Vector2(an_node.position.x, an_node.position.z)
		var to := tgt - pos2
		if to.length() < 0.2 or float(an["wait"]) <= 0.0:
			if float(an["wait"]) <= 0.0:
				var ang := float(posmod(hash(int(home2.x * 13.0 + home2.y * 7.0)) + int(city_pop_t * 0.7), 360)) * PI / 180.0
				var rr := float(an["r"]) * 0.6
				var cand2 := home2 + Vector2(cos(ang), sin(ang)) * rr
				if _city_point_free(cand2.x, cand2.y, 0.35):
					an["target"] = cand2
				an["wait"] = 1.6 + float(posmod(int(city_pop_t * 10.0) + int(home2.x), 4)) * 0.6
			continue
		var dv := to.normalized()
		var np2 := pos2 + dv * float(an["speed"]) * mdt
		if _city_point_free(np2.x, np2.y, 0.35):
			var ay := _city_floor_nan(np2.x, np2.y)
			an_node.position = Vector3(np2.x, ay if not is_nan(ay) else an_node.position.y, np2.y)
			an_node.rotation.y = lerp_angle(an_node.rotation.y, atan2(-dv.x, -dv.y), clampf(mdt * 4.0, 0.0, 1.0))
	# aves
	for bd in city_birds:
		var bn2: Node3D = bd["node"]
		var ctr: Vector2 = bd["center"]
		var near_b: bool = Vector2(ctr.x - focus.x, ctr.y - focus.z).length() < 95.0
		bn2.visible = near_b
		if not near_b:
			continue
		var ph: float = float(bd["phase"]) + city_pop_t * float(bd["speed"])
		var rr2: float = float(bd["radius"])
		bn2.position = Vector3(ctr.x + cos(ph) * rr2, float(bd["y"]) + sin(ph * 2.3) * 0.7, ctr.y + sin(ph) * rr2)
		bn2.rotation.y = -ph


func build_valdoria() -> void:
	if Neighbors.data().is_empty():
		return
	valdoria_houses.clear()
	valdoria_npcs.clear()
	valdoria_palace_glow = null
	valdoria_state = {}
	valdoria_root = Node3D.new()
	valdoria_root.name = "Valdoria"
	add_child(valdoria_root)
	_build_valdoria_ground(valdoria_root)
	_build_valdoria_walls_and_gate(valdoria_root)
	_build_valdoria_river_and_bridge(valdoria_root)
	var houses_def: Dictionary = Neighbors.houses()
	var idx := 0
	for hid in houses_def.keys():
		var hv = houses_def[hid]
		if hv is Dictionary and str(hv.get("kind", "")) == "vecina":
			_build_valdoria_generic_house(valdoria_root, str(hid), hv, idx)
		else:
			_build_valdoria_house(valdoria_root, str(hid), hv, idx)
		idx += 1
	_build_valdoria_palace(valdoria_root)
	_build_valdoria_stall(valdoria_root)
	_build_valdoria_decor(valdoria_root)
	_build_valdoria_parks(valdoria_root)
	_build_valdoria_forest(valdoria_root)
	_build_valdoria_surroundings(valdoria_root)
	_build_valdoria_npcs(valdoria_root)
	set_valdoria_state({})

func _valdoria_rect(v) -> Rect2:
	if v is Array and v.size() == 4:
		var x0 := float(v[0])
		var z0 := float(v[1])
		var x1 := float(v[2])
		var z1 := float(v[3])
		if is_finite(x0) and is_finite(z0) and is_finite(x1) and is_finite(z1):
			return Rect2(x0, z0, x1 - x0, z1 - z0)
	return Rect2()

func _valdoria_plazas() -> Array:
	var city: Dictionary = Neighbors.city()
	var pl = city.get("plazas", [])
	return pl if pl is Array else []

func _build_valdoria_ground(root: Node3D) -> void:
	var g := Node3D.new()
	g.name = "Suelos"
	root.add_child(g)
	var cr: Rect2 = Neighbors.city_rect()
	var rr: Rect2 = Neighbors.river_rect()
	if cr.size.x <= 0.0 or cr.size.y <= 0.0:
		return
	var grass := _valdoria_ground_material("grass", Color(0.78, 0.93, 0.78), 0.32, 0.95)
	var path := _valdoria_ground_material("stone", Color(0.80, 0.80, 0.76), 0.46, 0.9)
	var street := _valdoria_ground_material("stone", Color(0.68, 0.70, 0.70), 0.52, 0.88)
	var plaza := _valdoria_ground_material("cobble", Color(0.80, 0.79, 0.75), 0.42, 0.86)
	var cx: float = cr.get_center().x
	var cw: float = cr.size.x
	# Hierba al norte y al sur del río (el cauce queda sin suelo).
	var north_z1: float = rr.position.y if rr.size.y > 0.0 else cr.end.y
	_add_valdoria_plane(g, cx, (cr.position.y + north_z1) * 0.5, cw, north_z1 - cr.position.y, 0.012, grass)
	if rr.size.y > 0.0:
		_add_valdoria_plane(g, cx, (rr.end.y + cr.end.y) * 0.5, cw, cr.end.y - rr.end.y, 0.012, grass)
	# Camino desde Campos del Sur y calles de la ciudad (desde los datos).
	_add_valdoria_plane(g, 0.0, 74.0, VALDORIA_GATE_CLEAR * 2.0, 8.0, 0.016, path)
	var city: Dictionary = Neighbors.city()
	var streets = city.get("streets", [])
	if streets is Array:
		for s in streets:
			if not (s is Dictionary):
				continue
			var sr := _valdoria_rect(s.get("rect", []))
			if sr.size.x <= 0.0 or sr.size.y <= 0.0:
				continue
			# La calle que cruza el río se dibuja en dos tramos (el agua queda a la vista).
			if rr.size.y > 0.0 and sr.position.y < rr.position.y - 0.01 and sr.end.y > rr.end.y + 0.01:
				_add_valdoria_plane(g, sr.get_center().x, (sr.position.y + rr.position.y) * 0.5, sr.size.x, rr.position.y - sr.position.y, 0.028, street)
				_add_valdoria_plane(g, sr.get_center().x, (rr.end.y + sr.end.y) * 0.5, sr.size.x, sr.end.y - rr.end.y, 0.028, street)
			else:
				_add_valdoria_plane(g, sr.get_center().x, sr.get_center().y, sr.size.x, sr.size.y, 0.030, street)
	# Plazas empedradas y cenefa de piedra oscura alrededor.
	var edge := mat(Color("5a5d5e"), 0.9)
	for pz in _valdoria_plazas():
		if not (pz is Dictionary):
			continue
		var pr := _valdoria_rect(pz.get("rect", []))
		if pr.size.x <= 0.0 or pr.size.y <= 0.0:
			continue
		_add_valdoria_plane(g, pr.get_center().x, pr.get_center().y, pr.size.x, pr.size.y, 0.034, plaza)
		var inset := 0.10
		for e in [
			[pr.get_center().x, pr.position.y + inset, pr.size.x - 0.2, 0.14],
			[pr.get_center().x, pr.end.y - inset, pr.size.x - 0.2, 0.14],
			[pr.position.x + inset, pr.get_center().y, 0.14, pr.size.y - 0.2],
			[pr.end.x - inset, pr.get_center().y, 0.14, pr.size.y - 0.2],
		]:
			add_box(g, Vector3(e[2], 0.025, e[3]), Vector3(e[0], 0.05, e[1]), Color.WHITE, 0.0, 0.9, edge)
func _build_valdoria_walls_and_gate(root: Node3D) -> void:
	var w := Node3D.new()
	w.name = "Murallas"
	root.add_child(w)
	var cr: Rect2 = Neighbors.city_rect()
	if cr.size.x <= 0.0 or cr.size.y <= 0.0:
		return
	var z_n: float = cr.position.y
	var z_s: float = cr.end.y
	var stone := tex_mat("stone", Color(0.70, 0.72, 0.74), 0.55, 0.92)
	var brick := tex_mat("stone", Color(0.56, 0.59, 0.61), 0.72, 0.94)
	var tile := _cn_roof_mat(Color(0.42, 0.46, 0.50))
	var ridge := mat(Color("25292e"), 0.82)
	var red := mat(Color("a62a1d"), 0.52)
	var red_dark := mat(Color("701b14"), 0.62)
	var wood_dark := mat(Color("3d2a22"), 0.86)
	var gold := mat(Color("d9b56a"), 0.42)
	var gate_half: float = VALDORIA_GATE_CLEAR
	var bast_c: float = gate_half + 2.0
	var wall_x0: float = gate_half + 4.0
	var wall_h := 4.2
	# Muralla norte con hueco para la puerta.
	var seg_len: float = cr.end.x - wall_x0
	var seg_cx: float = wall_x0 + seg_len * 0.5
	for sx in [-1.0, 1.0]:
		add_box(w, Vector3(seg_len, wall_h, 1.25), Vector3(sx * seg_cx, wall_h * 0.5, z_n), Color.WHITE, 0.0, 0.9, stone)
		add_box(w, Vector3(seg_len + 0.1, 0.42, 1.45), Vector3(sx * seg_cx, 0.21, z_n), Color.WHITE, 0.0, 0.9, brick)
		add_box(w, Vector3(seg_len + 0.2, 0.16, 1.55), Vector3(sx * seg_cx, wall_h + 0.08, z_n), Color.WHITE, 0.0, 0.85, ridge)
		var n_merl: int = int(seg_len / 2.7)
		for k in n_merl:
			var mx: float = wall_x0 + 1.35 + float(k) * 2.7
			add_box(w, Vector3(1.0, 0.62, 1.35), Vector3(sx * mx, wall_h + 0.45, z_n), Color.WHITE, 0.0, 0.9, stone)
			add_box(w, Vector3(1.12, 0.14, 1.47), Vector3(sx * mx, wall_h + 0.82, z_n), Color.WHITE, 0.0, 0.85, ridge)
	# Bastiones de la puerta.
	for sx in [-1.0, 1.0]:
		var tx: float = sx * bast_c
		add_box(w, Vector3(4.0, 6.6, 3.4), Vector3(tx, 3.3, z_n), Color.WHITE, 0.0, 0.9, brick)
		add_box(w, Vector3(4.2, 0.46, 3.6), Vector3(tx, 0.23, z_n), Color.WHITE, 0.0, 0.9, stone)
		add_box(w, Vector3(4.3, 0.22, 3.7), Vector3(tx, 6.7, z_n), Color.WHITE, 0.0, 0.85, ridge)
		for ox in [-1.15, 0.0, 1.15]:
			add_box(w, Vector3(0.72, 0.6, 0.72), Vector3(tx + ox, 7.12, z_n), Color.WHITE, 0.0, 0.9, stone)
			add_box(w, Vector3(0.82, 0.13, 0.82), Vector3(tx + ox, 7.48, z_n), Color.WHITE, 0.0, 0.85, ridge)
	# Dintel rojo, jambas y portón abierto de la puerta norte.
	var span: float = (bast_c - 1.0) * 2.0
	add_box(w, Vector3(span, 1.05, 1.8), Vector3(0.0, 5.05, z_n), Color.WHITE, 0.0, 0.9, brick)
	add_box(w, Vector3(span, 0.36, 1.95), Vector3(0.0, 5.62, z_n), Color.WHITE, 0.0, 0.75, red)
	add_box(w, Vector3(span, 0.16, 1.98), Vector3(0.0, 5.84, z_n), Color.WHITE, 0.0, 0.8, wood_dark)
	for sx in [-1.0, 1.0]:
		_cn_cyl(w, 0.24, 0.28, 4.85, Vector3(sx * (gate_half - 0.10), 2.43, z_n - 0.95), red, Vector3.ZERO, 12)
		_cn_cyl(w, 0.24, 0.28, 4.85, Vector3(sx * (gate_half - 0.10), 2.43, z_n + 0.95), red, Vector3.ZERO, 12)
		add_box(w, Vector3(0.74, 0.38, 0.74), Vector3(sx * (gate_half - 0.10), 0.19, z_n - 0.95), Color.WHITE, 0.0, 0.9, stone)
		add_box(w, Vector3(0.74, 0.38, 0.74), Vector3(sx * (gate_half - 0.10), 0.19, z_n + 0.95), Color.WHITE, 0.0, 0.9, stone)
		# Hoja de portón abierta contra el muro interior.
		add_box(w, Vector3(0.20, 4.1, 2.25), Vector3(sx * (gate_half - 0.12), 2.25, z_n + 1.35), Color.WHITE, 0.0, 0.78, red_dark)
		for k in 5:
			for j in 4:
				add_box(w, Vector3(0.05, 0.14, 0.14), Vector3(sx * (gate_half - 0.22), 0.85 + j * 0.95, z_n + 0.48 + k * 0.44), Color.WHITE, 0.0, 0.42, gold)
	# Placa de la puerta norte.
	_cn_plaque(w, str(Neighbors.city().get("name", "Valdoria")), Vector3(0.0, 5.02, z_n - 1.0), 4.6, 0.95, 64, 0.0066, -1.0)
	# Torre sobre la puerta (城楼): plataforma, columnas rojas, barandilla y tejado curvo.
	add_box(w, Vector3(22.6, 0.5, 3.6), Vector3(0.0, 6.05, z_n), Color.WHITE, 0.0, 0.86, wood_dark)
	add_box(w, Vector3(23.0, 0.2, 3.85), Vector3(0.0, 6.38, z_n), Color.WHITE, 0.0, 0.86, red_dark)
	var cols_x := [-10.2, -6.9, -3.45, 3.45, 6.9, 10.2]
	for cx in cols_x:
		for cz in [z_n - 1.55, z_n + 1.55]:
			_cn_cyl(w, 0.18, 0.22, 2.5, Vector3(cx, 7.75, cz), red, Vector3.ZERO, 10)
			add_box(w, Vector3(0.56, 0.2, 0.56), Vector3(cx, 6.55, cz), Color.WHITE, 0.0, 0.9, stone)
	# Barandillas y celosías de la torre.
	for zx in [z_n - 1.55, z_n + 1.55]:
		add_box(w, Vector3(20.8, 0.16, 0.16), Vector3(0.0, 7.62, zx), Color.WHITE, 0.0, 0.8, red)
		add_box(w, Vector3(20.8, 0.13, 0.13), Vector3(0.0, 6.95, zx), Color.WHITE, 0.0, 0.8, red_dark)
		for k in 24:
			add_box(w, Vector3(0.09, 0.60, 0.09), Vector3(-9.9 + float(k) * 0.86, 7.3, zx), Color.WHITE, 0.0, 0.8, wood_dark)
	for cx in cols_x:
		add_box(w, Vector3(0.15, 0.34, 2.9), Vector3(cx, 7.7, z_n), Color.WHITE, 0.0, 0.8, red_dark)
	add_box(w, Vector3(20.9, 0.28, 0.22), Vector3(0.0, 8.82, z_n - 1.55), Color.WHITE, 0.0, 0.8, red)
	add_box(w, Vector3(20.9, 0.28, 0.22), Vector3(0.0, 8.82, z_n + 1.55), Color.WHITE, 0.0, 0.8, red)
	add_box(w, Vector3(20.9, 0.22, 3.3), Vector3(0.0, 8.98, z_n), Color.WHITE, 0.0, 0.85, wood_dark)
	for bx in [-8.4, -5.0, -2.0, 2.0, 5.0, 8.4]:
		add_box(w, Vector3(0.62, 0.22, 0.48), Vector3(bx, 8.8, z_n - 1.5), Color.WHITE, 0.0, 0.7, gold)
		add_box(w, Vector3(0.44, 0.2, 0.62), Vector3(bx, 9.02, z_n - 1.5), Color.WHITE, 0.0, 0.8, red_dark)
	_cn_roof(w, 24.8, 5.8, 9.12, 1.75, tile, ridge, 0.78, 1.6)
	# Farolillos rojos bajo el dintel y luz cálida del paso.
	var gate_paper := mat(Color("c23a2c"), 0.56, Color("ff6240"), 0.9)
	for sx in [-1.0, 1.0]:
		add_box(w, Vector3(0.04, 0.26, 0.04), Vector3(sx * 4.9, 4.72, z_n - 0.95), Color.WHITE, 0.0, 0.9, wood_dark)
		_cn_round_lantern(w, Vector3(sx * 4.9, 4.15, z_n - 0.95), gate_paper, 2.0)
	var gate_light := OmniLight3D.new()
	gate_light.light_color = Color(1.0, 0.74, 0.46)
	gate_light.light_energy = 1.0
	gate_light.omni_range = 16.0
	gate_light.omni_attenuation = 1.2
	gate_light.position = Vector3(0.0, 3.8, z_n - 1.7)
	w.add_child(gate_light)
	# Murallas oeste, este y sur con remate de teja.
	var side_cz: float = (z_n + z_s) * 0.5
	var side_len: float = z_s - z_n
	for sx in [-1.0, 1.0]:
		var wx: float = cr.end.x - 0.3 if sx > 0.0 else cr.position.x + 0.3
		add_box(w, Vector3(1.0, wall_h, side_len), Vector3(wx, wall_h * 0.5, side_cz), Color.WHITE, 0.0, 0.9, stone)
		add_box(w, Vector3(1.25, 0.16, side_len + 0.2), Vector3(wx, wall_h + 0.08, side_cz), Color.WHITE, 0.0, 0.85, ridge)
		var n_side: int = int(side_len / 2.7)
		for k in n_side:
			var mz: float = z_n + 1.35 + float(k) * 2.7
			add_box(w, Vector3(1.08, 0.62, 1.0), Vector3(wx, wall_h + 0.45, mz), Color.WHITE, 0.0, 0.9, stone)
			add_box(w, Vector3(1.18, 0.14, 1.12), Vector3(wx, wall_h + 0.82, mz), Color.WHITE, 0.0, 0.85, ridge)
	var south_z: float = z_s - 0.3
	add_box(w, Vector3(cr.size.x, wall_h, 1.0), Vector3(cr.get_center().x, wall_h * 0.5, south_z), Color.WHITE, 0.0, 0.9, stone)
	add_box(w, Vector3(cr.size.x + 0.2, 0.16, 1.25), Vector3(cr.get_center().x, wall_h + 0.08, south_z), Color.WHITE, 0.0, 0.85, ridge)
	var n_south: int = int(cr.size.x / 2.7)
	for k in n_south:
		var mx2: float = cr.position.x + 1.35 + float(k) * 2.7
		add_box(w, Vector3(1.0, 0.62, 1.08), Vector3(mx2, wall_h + 0.45, south_z), Color.WHITE, 0.0, 0.9, stone)
		add_box(w, Vector3(1.12, 0.14, 1.18), Vector3(mx2, wall_h + 0.82, south_z), Color.WHITE, 0.0, 0.85, ridge)
func _build_valdoria_river_and_bridge(root: Node3D) -> void:
	var b := Node3D.new()
	b.name = "RioYPuente"
	root.add_child(b)
	var cr: Rect2 = Neighbors.city_rect()
	var rrect: Rect2 = Neighbors.river_rect()
	var brect: Rect2 = Neighbors.bridge_rect()
	# Agua del río con el shader del estanque (se actualiza en _process).
	if rrect.size.x > 0.0 and rrect.size.y > 0.0 and water_mat != null:
		_add_valdoria_plane(b, rrect.get_center().x, rrect.get_center().y, rrect.size.x, rrect.size.y, 0.01, water_mat)
	if brect.size.x <= 0.0 or brect.size.y <= 0.0 or cr.size.x <= 0.0 or rrect.size.x <= 0.0:
		return
	# Orillas de piedra a ambos lados del cauce (con hueco para el puente).
	var stone := tex_mat("stone", Color(0.74, 0.76, 0.76), 0.65, 0.92)
	var stone_pale := tex_mat("stone", Color(0.84, 0.84, 0.80), 0.66, 0.88)
	var stone_dark := tex_mat("stone", Color(0.56, 0.59, 0.61), 0.74, 0.92)
	var bank_z := [rrect.position.y - 0.12, rrect.end.y + 0.12]
	for bz in bank_z:
		for sx in [-1.0, 1.0]:
			var x0: float = brect.end.x + 0.06 if sx > 0.0 else cr.position.x
			var x1: float = cr.end.x if sx > 0.0 else brect.position.x - 0.06
			add_box(b, Vector3(x1 - x0, 0.46, 0.44), Vector3((x0 + x1) * 0.5, 0.23, bz), Color.WHITE, 0.0, 0.9, stone)
			add_box(b, Vector3(x1 - x0, 0.10, 0.56), Vector3((x0 + x1) * 0.5, 0.51, bz), Color.WHITE, 0.0, 0.9, stone_dark)
	# Puente de piedra (su rectángulo sale de los datos).
	var bw: float = brect.size.x
	var bd: float = brect.size.y
	var bcx: float = brect.get_center().x
	var bcz: float = brect.get_center().y
	add_box(b, Vector3(bw, 0.38, bd), Vector3(bcx, -0.17, bcz), Color.WHITE, 0.0, 0.9, stone_pale)
	var planks: int = maxi(5, int(bd / 0.92))
	for i in planks:
		var pz: float = brect.position.y + 0.62 + float(i) * ((bd - 1.24) / float(planks - 1))
		add_box(b, Vector3(bw - 0.9, 0.026, 0.09), Vector3(bcx, 0.034, pz), Color.WHITE, 0.0, 0.9, stone_dark)
	# Pilas y arcos laterales decorativos.
	for dz in [-3.6, 3.6]:
		add_box(b, Vector3(bw + 0.4, 1.0, 0.9), Vector3(bcx, -0.48, bcz + dz), Color.WHITE, 0.0, 0.9, stone)
	for sx in [-1.0, 1.0]:
		var rx: float = brect.position.x + 0.25 if sx < 0.0 else brect.end.x - 0.25
		# Balaustrada de piedra con tableros y remate.
		add_box(b, Vector3(0.34, 0.62, bd + 0.1), Vector3(rx, 0.31, bcz), Color.WHITE, 0.0, 0.9, stone_pale)
		add_box(b, Vector3(0.44, 0.17, bd + 0.1), Vector3(rx, 1.46, bcz), Color.WHITE, 0.0, 0.88, stone_pale)
		add_box(b, Vector3(0.18, 0.44, bd - 0.7), Vector3(rx, 0.92, bcz), Color.WHITE, 0.0, 0.9, stone_dark)
		var n_posts := 7
		for i in n_posts:
			var pz2: float = brect.position.y + 0.95 + float(i) * ((bd - 1.9) / float(n_posts - 1))
			add_box(b, Vector3(0.38, 1.5, 0.38), Vector3(rx, 0.75, pz2), Color.WHITE, 0.0, 0.9, stone_pale)
			add_box(b, Vector3(0.48, 0.14, 0.48), Vector3(rx, 1.58, pz2), Color.WHITE, 0.0, 0.9, stone_dark)
			_cn_sphere(b, 0.16, 0.28, Vector3(rx, 1.80, pz2), stone_pale)
		for pz3 in [brect.position.y + 0.55, brect.end.y - 0.55]:
			add_box(b, Vector3(0.80, 1.95, 0.80), Vector3(rx, 0.98, pz3), Color.WHITE, 0.0, 0.9, stone_pale)
			add_box(b, Vector3(0.98, 0.20, 0.98), Vector3(rx, 2.04, pz3), Color.WHITE, 0.0, 0.9, stone_dark)
			_cn_sphere(b, 0.24, 0.40, Vector3(rx, 2.30, pz3), stone_pale)
			_cn_round_lantern(b, Vector3(rx, 2.72, pz3), mat(Color("b9342a"), 0.62, Color("ff6f4d"), 0.4), 1.35)
func _apply_valdoria_house_state(hid: String, hs: Dictionary) -> void:
	if not valdoria_houses.has(hid):
		return
	var h: Dictionary = valdoria_houses[hid]
	var lstate := str(hs.get("lantern", "off"))
	if not (lstate in Neighbors.LANTERN_STATES):
		lstate = "off"
	h["lantern_state"] = lstate
	var col: Color = VALDORIA_LANTERN_COLORS.get(lstate, VALDORIA_LANTERN_COLORS["off"])
	var lm: StandardMaterial3D = h["lantern_mat"]
	lm.albedo_color = Color("2b303c") if lstate == "off" else col
	lm.emission = col
	lm.emission_energy_multiplier = 0.0 if lstate == "off" else (2.3 if lstate in ["red", "white"] else 1.7)
	# Las casas vecinales no tienen OmniLight propio (solo material emisivo): se salta si falta.
	var light_v = h.get("lantern_light", null)
	if light_v is OmniLight3D:
		var light: OmniLight3D = light_v
		light.light_color = col
		light.visible = lstate != "off"
		if not light.visible:
			light.light_energy = 0.0
	var seal_v = h.get("lantern_seal", null)
	if seal_v is Node3D:
		(seal_v as Node3D).visible = lstate == "sealed"
	var lit_v = hs.get("window_lit", false)
	var lit: bool = lit_v if lit_v is bool else false
	h["window_lit"] = lit
	var wm: StandardMaterial3D = h["window_mat"]
	wm.albedo_color = Color("5a4326") if lit else Color("233348")
	wm.emission_energy_multiplier = 0.9 if lit else 0.02
	var present_v = hs.get("present", false)
	var present: bool = present_v if present_v is bool else false
	present = present and lstate in ["red", "white"]
	h["present"] = present
	var leaf: Node3D = h["door_leaf"]
	leaf.rotation.y = VALDORIA_DOOR_OPEN if present else 0.0

func _valdoria_npc_facing(place_id: String) -> int:
	match place_id:
		"garita":
			return 2
		"calle_oficios":
			return 6
		"rincon_este", "puesto_mei":
			return 0
		_:
			return 4

func _apply_valdoria_npc_state(nid: String, ns: Dictionary) -> void:
	if not valdoria_npcs.has(nid):
		return
	var e: Dictionary = valdoria_npcs[nid]
	var place_id := str(ns.get("place", ""))
	var inside_v = ns.get("inside", true)
	var inside_ok: bool = inside_v if inside_v is bool else true
	var hide: bool = ns.is_empty() or inside_ok
	var p := Vector3.ZERO
	if not hide:
		var pa = ns.get("pos", [])
		if pa is Array and pa.size() >= 2 and (typeof(pa[0]) in [TYPE_INT, TYPE_FLOAT]) and (typeof(pa[1]) in [TYPE_INT, TYPE_FLOAT]):
			var px := float(pa[0])
			var pz := float(pa[1])
			if is_nan(px) or is_nan(pz) or is_inf(px) or is_inf(pz):
				hide = true
			else:
				p = Vector3(px, floor_y(px, pz), pz)
		else:
			hide = true
	var node: Node3D = e["node"]
	if hide:
		node.visible = false
		e["active"] = false
		e["inside"] = true
		e["pos"] = Vector3.ZERO
		e["place"] = place_id
		return
	var fac := _valdoria_npc_facing(place_id)
	if not bool(e.get("active", false)) or e.get("pos", Vector3.INF) != p or str(e.get("place", "")) != place_id:
		node.position = p
		e["pos"] = p
		e["place"] = place_id
		e["facing"] = fac
		_play(e["sprite"], "idle", fac)
	node.visible = true
	e["active"] = true
	e["inside"] = false

# Estado autoritativo recibido del anfitrión (o calculado en un jugador/anfitrión).
func set_valdoria_state(state: Dictionary) -> void:
	valdoria_state = state if state is Dictionary else {}
	var houses_st = valdoria_state.get("houses", {})
	if not (houses_st is Dictionary):
		houses_st = {}
	for hid in valdoria_houses.keys():
		var hs = houses_st.get(str(hid), {})
		_apply_valdoria_house_state(str(hid), hs if hs is Dictionary else {})
	var npcs_st = valdoria_state.get("npcs", {})
	if not (npcs_st is Dictionary):
		npcs_st = {}
	for nid in valdoria_npcs.keys():
		var ns = npcs_st.get(str(nid), {})
		_apply_valdoria_npc_state(str(nid), ns if ns is Dictionary else {})

func update_valdoria_lights(night: float, glow: float) -> void:
	var g := clampf(glow, 0.0, 1.0)
	var n := clampf(night, 0.0, 1.0)
	for hid in valdoria_houses.keys():
		var h: Dictionary = valdoria_houses[hid]
		var light_v = h.get("lantern_light", null)
		if light_v is OmniLight3D:
			var light: OmniLight3D = light_v
			if not light.visible:
				light.light_energy = 0.0
			else:
				var stt := str(h.get("lantern_state", "off"))
				var base: float = float(VALDORIA_LANTERN_ENERGY.get(stt, 0.0))
				var phase := float(posmod(hash(str(hid)), 17))
				var pulse := 0.06 * sin(t * 3.1 + phase)
				light.light_energy = base * (0.35 + 0.65 * g) + pulse * (0.4 + 0.6 * n)
		var wm: StandardMaterial3D = h["window_mat"]
		wm.emission_energy_multiplier = (0.45 + 2.15 * g) if bool(h.get("window_lit", false)) else 0.02
	if valdoria_palace_glow != null:
		valdoria_palace_glow.emission_energy_multiplier = 0.40 + 0.85 * g

func valdoria_lantern_state(hid: String) -> String:
	if valdoria_houses.has(hid):
		return str(valdoria_houses[hid].get("lantern_state", "off"))
	return "off"

func valdoria_door_pos(hid: String) -> Vector3:
	if hid == VALDORIA_PALACE_ID:
		return VALDORIA_PALACE_DOOR_POS
	if valdoria_houses.has(hid):
		return valdoria_houses[hid].get("door_world", Vector3.ZERO)
	return Vector3.ZERO

func has_interactive_npc(id: String) -> bool:
	if npcs_named.has(id):
		return true
	if valdoria_npcs.has(id):
		return bool(valdoria_npcs[id].get("active", false))
	return false

func interactive_npc_ids() -> Array:
	var out: Array = []
	for id in npcs_named.keys():
		out.append(str(id))
	for id in valdoria_npcs.keys():
		if bool(valdoria_npcs[id].get("active", false)):
			out.append(str(id))
	return out

func interactive_npc(id: String) -> Dictionary:
	if npcs_named.has(id):
		return npcs_named[id]
	if valdoria_npcs.has(id) and bool(valdoria_npcs[id].get("active", false)):
		return valdoria_npcs[id]
	return {}

func _cn_box_rot(parent: Node3D, size: Vector3, pos: Vector3, rot: Vector3, material: Material) -> MeshInstance3D:
	var mi := add_box(parent, size, pos, Color.WHITE, 0.0, 0.9, material)
	mi.rotation = rot
	return mi

func _cn_roof_mat(tint: Color) -> StandardMaterial3D:
	# Teja cerámica gris azulada: conserva el dibujo de la teja original, teñido en gris frío.
	var key := "cn_tile|" + tint.to_html(false)
	if tex_cache.has(key):
		return tex_cache[key]
	var src: Texture2D = load("res://assets/tex/roof.png")
	var img: Image = src.get_image()
	img.convert(Image.FORMAT_RGB8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var lum := clampf((c.get_luminance() - 0.18) / 0.46, 0.0, 1.0)
			var f := 0.74 + lum * 0.42
			img.set_pixel(x, y, Color(clampf(tint.r * f, 0.0, 1.0), clampf(tint.g * f, 0.0, 1.0), clampf(tint.b * f, 0.0, 1.0)))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 0.68
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.62, 0.62, 0.62)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	tex_cache[key] = m
	return m

func _cn_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, material: Material, rot := Vector3.ZERO, seg := 12) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bot
	mesh.height = h
	mesh.radial_segments = seg
	mesh.rings = 2
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

func _cn_sphere(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material, scale := Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 6
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.scale = scale
	parent.add_child(mi)
	return mi

func _cn_torus(parent: Node3D, inner_r: float, outer_r: float, pos: Vector3, material: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner_r
	mesh.outer_radius = outer_r
	mesh.rings = 12
	mesh.ring_segments = 6
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

# Tejado chino de dos aguas con pendiente cóncava, alero ancho y esquinas levantadas.
func _cn_roof(parent: Node3D, w: float, d: float, y_eave: float, rise: float, roof_mat: Material, ridge_mat: Material, uplift := 0.42, detail := 1.0) -> void:
	var nu: int = maxi(16, int(16.0 * detail))
	var nv: int = maxi(7, int(7.0 * detail))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sz in [1.0, -1.0]:
		var rows: Array = []
		for iv in range(nv + 1):
			var v := float(iv) / float(nv)
			var z: float = sz * v * d * 0.5
			var base_y: float = y_eave + rise * pow(1.0 - v, 1.45)
			var row: Array = []
			for iu in range(nu + 1):
				var u := -1.0 + 2.0 * float(iu) / float(nu)
				var corner: float = pow(absf(u), 3.2) * pow(v, 3.0)
				row.append(Vector3(u * w * 0.5, base_y + uplift * corner, z))
			rows.append(row)
		for iv in range(nv):
			for iu in range(nu):
				var a: Vector3 = rows[iv][iu]
				var b: Vector3 = rows[iv][iu + 1]
				var c: Vector3 = rows[iv + 1][iu]
				var e: Vector3 = rows[iv + 1][iu + 1]
				var n := Vector3(0.0, 0.80, sz * 0.60).normalized()
				var tri: Array = [a, c, b, b, c, e] if sz > 0.0 else [a, b, c, b, e, c]
				for pv in tri:
					st.set_normal(n)
					st.add_vertex(pv)
	var mesh := ArrayMesh.new()
	st.commit(mesh)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = roof_mat
	parent.add_child(mi)
	var ridge_y: float = y_eave + rise
	add_box(parent, Vector3(w + 0.26 * detail, 0.17 * detail, 0.24 * detail), Vector3(0.0, ridge_y + 0.07 * detail, 0.0), Color.WHITE, 0.0, 0.85, ridge_mat)
	for sx in [-1.0, 1.0]:
		_cn_box_rot(parent, Vector3(0.18 * detail, 0.44 * detail, 0.24 * detail), Vector3(sx * (w * 0.5 + 0.03 * detail), ridge_y + 0.25 * detail, 0.0), Vector3(0.0, 0.0, -sx * 0.6), ridge_mat)
		for sz in [-1.0, 1.0]:
			_cn_box_rot(parent, Vector3(0.20 * detail, 0.10 * detail, 0.38 * detail), Vector3(sx * (w * 0.5 - 0.02 * detail), y_eave + uplift + 0.03 * detail, sz * (d * 0.5 - 0.06 * detail)), Vector3(-sz * 0.35, 0.0, 0.0), ridge_mat)
	_cn_sphere(parent, 0.11 * detail, 0.20 * detail, Vector3(0.0, ridge_y + 0.33 * detail, 0.0), ridge_mat)
func _cn_eave_skirt(parent: Node3D, w_out: float, d_out: float, w_in: float, d_in: float, y_hi: float, drop: float, roof_mat: Material, ridge_mat: Material, uplift := 0.16, detail := 1.0) -> void:
	var hw_out := w_out * 0.5
	var hd_out := d_out * 0.5
	var hw_in := clampf(w_in * 0.5, 0.2, hw_out - 0.12)
	var hd_in := clampf(d_in * 0.5, 0.2, hd_out - 0.12)
	var y_lo := y_hi - drop
	var mid_y := (y_hi + y_lo) * 0.5
	var th: float = 0.11 * detail
	var tr: float = 0.09 * detail
	var front_dz := hd_out - hd_in
	var front_len := sqrt(front_dz * front_dz + drop * drop)
	var front_ang := atan2(drop, front_dz)
	for sz in [1.0, -1.0]:
		_cn_box_rot(parent, Vector3(w_out, th, front_len), Vector3(0.0, mid_y, sz * (hd_out + hd_in) * 0.5), Vector3(sz * front_ang, 0.0, 0.0), roof_mat)
		add_box(parent, Vector3(w_out - 0.08 * detail, tr, 0.14 * detail), Vector3(0.0, y_lo - 0.01 * detail, sz * (hd_out - 0.02 * detail)), Color.WHITE, 0.0, 0.82, ridge_mat)
	var side_dx := hw_out - hw_in
	var side_len := sqrt(side_dx * side_dx + drop * drop)
	var side_ang := atan2(drop, side_dx)
	for sx in [1.0, -1.0]:
		_cn_box_rot(parent, Vector3(side_len, th, d_out), Vector3(sx * (hw_out + hw_in) * 0.5, mid_y, 0.0), Vector3(0.0, 0.0, -sx * side_ang), roof_mat)
		add_box(parent, Vector3(0.14 * detail, tr, d_out - 0.08 * detail), Vector3(sx * (hw_out - 0.02 * detail), y_lo - 0.01 * detail, 0.0), Color.WHITE, 0.0, 0.82, ridge_mat)
	for sx in [1.0, -1.0]:
		for sz in [1.0, -1.0]:
			_cn_box_rot(parent, Vector3(0.14 * detail, 0.12 * detail, 0.48 * detail), Vector3(sx * (hw_out - 0.12 * detail), y_lo + uplift * 0.6, sz * (hd_out - 0.14 * detail)), Vector3(-sz * 0.55, 0.0, 0.0), ridge_mat)
			_cn_box_rot(parent, Vector3(0.48 * detail, 0.12 * detail, 0.14 * detail), Vector3(sx * (hw_out - 0.14 * detail), y_lo + uplift * 0.6, sz * (hd_out - 0.12 * detail)), Vector3(0.0, 0.0, -sx * 0.55), ridge_mat)
func _cn_tier_window(parent: Node3D, pos: Vector3, w: float, h: float, normal: Vector3, glow_mat: Material, frame_mat: Material, lat_mat: Material) -> void:
	var n_abs := Vector3(absf(normal.x), 0.0, absf(normal.z))
	var a_abs := Vector3(absf(normal.z), 0.0, absf(normal.x))
	add_box(parent, a_abs * (w + 0.24) + n_abs * 0.12 + Vector3(0.0, h + 0.24, 0.0), pos, Color.WHITE, 0.0, 0.78, frame_mat)
	add_box(parent, a_abs * w + n_abs * 0.05 + Vector3(0.0, h, 0.0), pos + normal * 0.06, Color.WHITE, 0.0, 0.3, glow_mat)
	for i in 3:
		var off: float = (float(i) - 1.0) * w * 0.25
		var cross := Vector3(-normal.z, 0.0, normal.x)
		add_box(parent, a_abs * 0.045 + n_abs * 0.04 + Vector3(0.0, h, 0.0), pos + normal * 0.095 + cross * off, Color.WHITE, 0.0, 0.8, lat_mat)
		add_box(parent, a_abs * w + n_abs * 0.04 + Vector3(0.0, 0.045, 0.0), pos + normal * 0.095 + Vector3(0.0, off * (h / w), 0.0), Color.WHITE, 0.0, 0.8, lat_mat)

# Farolillo chino redondo (cuerpo con material emisivo, casquillos dorados y borla).
func _cn_round_lantern(parent: Node3D, pos: Vector3, body_mat: Material, scale := 1.0) -> void:
	var gold := mat(Color("d9b56a"), 0.45)
	_cn_sphere(parent, 0.19 * scale, 0.36 * scale, pos, body_mat)
	_cn_cyl(parent, 0.095 * scale, 0.095 * scale, 0.055 * scale, pos + Vector3(0.0, 0.19 * scale, 0.0), gold)
	_cn_cyl(parent, 0.085 * scale, 0.065 * scale, 0.055 * scale, pos + Vector3(0.0, -0.185 * scale, 0.0), gold)
	_cn_cyl(parent, 0.018 * scale, 0.022 * scale, 0.20 * scale, pos + Vector3(0.0, -0.31 * scale, 0.0), mat(Color("b9342a"), 0.8))

# Placa de madera oscura con borde dorado y rótulo.
func _cn_plaque(parent: Node3D, text: String, pos: Vector3, w: float, h: float, label_font: int, label_size := 0.0048, front := 1.0) -> Label3D:
	var wood := mat(Color("3c1d16"), 0.74)
	var gold := mat(Color("d9b56a"), 0.42)
	add_box(parent, Vector3(w, h, 0.07), pos, Color.WHITE, 0.0, 0.85, wood)
	add_box(parent, Vector3(w + 0.08, 0.055, 0.10), pos + Vector3(0.0, h * 0.5, 0.01 * front), Color.WHITE, 0.0, 0.5, gold)
	add_box(parent, Vector3(w + 0.08, 0.055, 0.10), pos - Vector3(0.0, h * 0.5, -0.01 * front), Color.WHITE, 0.0, 0.5, gold)
	for sx in [-1.0, 1.0]:
		add_box(parent, Vector3(0.055, h + 0.04, 0.10), pos + Vector3(sx * w * 0.5, 0.0, 0.01 * front), Color.WHITE, 0.0, 0.5, gold)
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = label_font
	lbl.pixel_size = label_size
	lbl.outline_size = 10
	lbl.modulate = Color("ffe4a6")
	lbl.outline_modulate = Color("2a130f")
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = pos + Vector3(0.0, 0.0, 0.09 * front)
	parent.add_child(lbl)
	return lbl

func _cn_lantern_string(parent: Node3D, a: Vector3, b: Vector3, count := 7) -> void:
	var wood := tex_mat("wood", Color(0.42, 0.12, 0.10), 1.15, 0.78)
	var gold := mat(Color("d9b56a"), 0.45)
	for p in [a, b]:
		var base := floor_y(p.x, p.z)
		var h: float = p.y + 0.12 - base
		_cn_cyl(parent, 0.085, 0.11, h, Vector3(p.x, base + h * 0.5, p.z), wood, Vector3.ZERO, 10)
		add_box(parent, Vector3(0.28, 0.10, 0.28), Vector3(p.x, base + 0.10, p.z), Color.WHITE, 0.0, 0.9, tex_mat("stone", Color(0.76, 0.76, 0.72), 0.6, 0.92))
		add_box(parent, Vector3(0.24, 0.08, 0.24), Vector3(p.x, p.y + 0.10, p.z), Color.WHITE, 0.0, 0.6, gold)
	var n := Node3D.new()
	parent.add_child(n)
	var mid := (a + b) * 0.5
	var d := b - a
	var length := Vector2(d.x, d.z).length()
	add_box(n, Vector3(length, 0.035, 0.035), Vector3(mid.x, mid.y, mid.z), Color("3a2a24"), 0.0, 0.9)
	var paper := mat(Color("c23a2c"), 0.58, Color("ff6240"), 0.85)
	for i in count:
		var tt: float = (i + 0.5) / float(count)
		var p := a.lerp(b, tt)
		var sag := -0.28 * sin(tt * PI)
		var lp := Vector3(p.x, p.y + sag - 0.23, p.z)
		add_box(n, Vector3(0.03, 0.14, 0.03), lp + Vector3(0.0, 0.22, 0.0), Color("3a2a24"), 0.0, 0.9)
		_cn_round_lantern(n, lp, paper, 0.95)

func _cn_stone_lantern(parent: Node3D, x: float, z: float, force := false) -> void:
	if not force and not _valdoria_spot_clear(x, z, 0.45):
		return
	var n := Node3D.new()
	n.position = Vector3(x, floor_y(x, z), z)
	parent.add_child(n)
	var stone := tex_mat("stone", Color(0.80, 0.80, 0.76), 0.62, 0.9)
	var dark := tex_mat("stone", Color(0.52, 0.55, 0.55), 0.7, 0.92)
	add_box(n, Vector3(0.42, 0.18, 0.42), Vector3(0.0, 0.09, 0.0), Color.WHITE, 0.0, 0.9, stone)
	_cn_sphere(n, 0.14, 0.22, Vector3(0.0, 0.30, 0.0), stone)
	_cn_cyl(n, 0.12, 0.15, 0.62, Vector3(0.0, 0.68, 0.0), stone, Vector3.ZERO, 8)
	add_box(n, Vector3(0.46, 0.10, 0.46), Vector3(0.0, 1.02, 0.0), Color.WHITE, 0.0, 0.9, stone)
	add_box(n, Vector3(0.34, 0.30, 0.34), Vector3(0.0, 1.22, 0.0), Color.WHITE, 0.0, 0.6, mat(Color("e8c98a"), 0.55, Color("ffbf6a"), 0.55))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			add_box(n, Vector3(0.055, 0.34, 0.055), Vector3(sx * 0.19, 1.22, sz * 0.19), Color.WHITE, 0.0, 0.9, dark)
	add_box(n, Vector3(0.62, 0.10, 0.62), Vector3(0.0, 1.43, 0.0), Color.WHITE, 0.0, 0.9, dark)
	add_box(n, Vector3(0.42, 0.12, 0.42), Vector3(0.0, 1.53, 0.0), Color.WHITE, 0.0, 0.9, dark)
	_cn_sphere(n, 0.08, 0.16, Vector3(0.0, 1.66, 0.0), dark)
func _cn_pot_tree(parent: Node3D, x: float, z: float, leaf: Color, accent: Color) -> void:
	var y := floor_y(x, z)
	var n := Node3D.new()
	n.position = Vector3(x, y, z)
	parent.add_child(n)
	var porcelain := tex_mat("plaster", Color(0.88, 0.91, 0.95), 0.9, 0.5)
	add_cyl(n, 0.36, 0.28, 0.52, Vector3(0.0, 0.26, 0.0), Color.WHITE, Vector3.ZERO, 0.9)
	add_cyl(n, 0.40, 0.40, 0.08, Vector3(0.0, 0.50, 0.0), Color("3a4a78"), Vector3.ZERO, 0.8)
	var trunk_col := Color("5a3c2a")
	add_cyl(n, 0.08, 0.12, 1.15, Vector3(0.0, 1.08, 0.0), trunk_col, Vector3.ZERO, 0.9)
	_cn_box_rot(n, Vector3(0.09, 0.85, 0.09), Vector3(0.22, 1.45, 0.0), Vector3(0.0, 0.0, -0.55), tex_mat("wood", trunk_col, 1.2, 0.9))
	_cn_box_rot(n, Vector3(0.08, 0.75, 0.08), Vector3(-0.2, 1.4, 0.06), Vector3(0.1, 0.0, 0.55), tex_mat("wood", trunk_col, 1.2, 0.9))
	for i in 6:
		var a := i * 1.15
		_cn_sphere(n, 0.36 + 0.08 * sin(a * 2.0), 0.42, Vector3(cos(a) * 0.46, 1.86 + 0.20 * sin(a * 1.7), sin(a) * 0.38), mat(leaf.lightened(0.04 * (i % 3)), 0.95), Vector3(1.25, 0.72, 1.25))
	for i in 5:
		var a2 := i * 1.3
		add_sphere(n, 0.075, 0.13, Vector3(cos(a2) * 0.4, 1.94 + 0.22 * sin(a2 * 2.0), sin(a2) * 0.36), accent, 0.7)
	block_circle(x, z, 0.4)

# Ventana grande de fachada con celosía de madera, papel cálido y dos macetas en el alféizar.
func _cn_house_window(parent: Node3D, pos: Vector3, w: float, h: float, glow_mat: Material, frame_mat: Material, lat_mat: Material, trim_mat: Material) -> void:
	var x0: float = pos.x
	var y0: float = pos.y
	var z0: float = pos.z
	add_box(parent, Vector3(w + 0.40, h + 0.40, 0.16), Vector3(x0, y0, z0 + 0.06), Color.WHITE, 0.0, 0.78, frame_mat)
	add_box(parent, Vector3(w + 0.14, h + 0.14, 0.07), Vector3(x0, y0, z0 + 0.13), Color.WHITE, 0.0, 0.8, trim_mat)
	add_box(parent, Vector3(w, h, 0.06), Vector3(x0, y0, z0 + 0.17), Color.WHITE, 0.0, 0.3, glow_mat)
	for i in 5:
		var bx: float = x0 - w * 0.5 + w * (float(i) + 1.0) / 6.0
		add_box(parent, Vector3(0.055, h + 0.04, 0.055), Vector3(bx, y0, z0 + 0.21), Color.WHITE, 0.0, 0.8, lat_mat)
		var by: float = y0 - h * 0.5 + h * (float(i) + 1.0) / 6.0
		add_box(parent, Vector3(w + 0.04, 0.055, 0.055), Vector3(x0, by, z0 + 0.21), Color.WHITE, 0.0, 0.8, lat_mat)
	# Alféizar de madera con dos macetas.
	add_box(parent, Vector3(w + 0.56, 0.13, 0.46), Vector3(x0, y0 - h * 0.5 - 0.13, z0 + 0.25), Color.WHITE, 0.0, 0.82, trim_mat)
	for k in 2:
		var px: float = x0 - w * 0.26 + k * w * 0.52
		add_cyl(parent, 0.095, 0.075, 0.21, Vector3(px, y0 - h * 0.5 - 0.02, z0 + 0.27), Color("e8ecec"), Vector3.ZERO, 0.55)
		add_sphere(parent, 0.12, 0.24, Vector3(px, y0 - h * 0.5 + 0.16, z0 + 0.27), Color("4f8a5a"), 0.9)
		add_sphere(parent, 0.06, 0.12, Vector3(px + 0.02, y0 - h * 0.5 + 0.31, z0 + 0.27), Color("f2e6c8") if k == 0 else Color("e8a2b4"), 0.8)

func _build_valdoria_house(root: Node3D, hid: String, hv: Dictionary, idx: int) -> void:
	var center: Vector2 = Neighbors._vec(hv.get("center", []))
	var size: Vector2 = Neighbors._vec(hv.get("size", []))
	if is_inf(center.x) or is_inf(center.y) or is_inf(size.x) or is_inf(size.y) or size.x <= 0.0 or size.y <= 0.0:
		return
	block_rect(center.x, center.y, size.x * 0.5, size.y * 0.5)
	var door = hv.get("door", {})
	var facing := int(door.get("facing", 0)) if door is Dictionary else 0
	var door_pos: Vector2 = Neighbors._vec(door.get("pos", [])) if door is Dictionary else Vector2(INF, INF)
	var win = hv.get("window", {})
	var win_pos: Vector2 = Neighbors._vec(win.get("pos", [])) if win is Dictionary else Vector2(INF, INF)
	var ry := 0.0
	match facing:
		2:
			ry = PI * 0.5
		4:
			ry = PI
		6:
			ry = -PI * 0.5
	var fwd := Vector2(sin(ry), cos(ry))
	var right := Vector2(cos(ry), -sin(ry))
	var local_w := size.x if facing in [0, 4] else size.y
	var local_d := size.y if facing in [0, 4] else size.x
	var door_rel: Vector2 = door_pos - center
	var door_lx := clampf(door_rel.dot(right), -local_w * 0.5 + 1.6, local_w * 0.5 - 1.6)
	var win_rel: Vector2 = win_pos - center
	var win_lx := clampf(win_rel.dot(right), -local_w * 0.5 + 2.6, local_w * 0.5 - 2.6)
	var front_z := local_d * 0.5
	var base_y := 0.42
	var wall_h := 4.10
	var roof_h := 2.60
	var wall_top := base_y + wall_h
	var style: Dictionary = VALDORIA_HOUSE_STYLES.get(hid, {})
	var floors: int = maxi(1, int(style.get("floors", 1)))
	var tier_h: float = float(style.get("tier_h", 3.15))
	var upper_total: float = float(floors - 1) * tier_h
	var top_roof_h: float = roof_h if floors <= 2 else maxf(1.55, roof_h - 0.22 * float(floors - 2))
	var house_node := Node3D.new()
	house_node.name = "Casa_" + hid
	house_node.position = Vector3(center.x, 0.0, center.y)
	house_node.rotation.y = ry
	root.add_child(house_node)
	# Materiales de arquitectura tradicional china.
	var stone_mat := tex_mat("stone", Color(0.76, 0.76, 0.72), 0.6, 0.92)
	var brick_mat := tex_mat("stone", Color(0.56, 0.59, 0.60), 0.74, 0.93)
	var wall_mat := tex_mat("plaster", VALDORIA_WALL_TINTS[idx % VALDORIA_WALL_TINTS.size()], 0.48, 0.92)
	var roof_mat := _cn_roof_mat(VALDORIA_ROOF_TINTS[idx % VALDORIA_ROOF_TINTS.size()])
	var ridge_mat := mat(Color("24292e"), 0.84)
	var red_mat := mat(Color("a62a1d"), 0.5)
	var red_dark := mat(Color("701b14"), 0.62)
	var trim_mat := mat(Color("4a2c22"), 0.82)
	var door_mat := mat(Color("7a3522"), 0.66)
	var gold_mat := mat(Color("d9b56a"), 0.42)
	var lat_mat := mat(Color("571c15"), 0.72)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color("233348")
	wm.roughness = 0.25
	wm.emission_enabled = true
	wm.emission = Color("ffc46b")
	wm.emission_energy_multiplier = 0.02
	# Zócalo de piedra (台基) y muro encalado.
	add_box(house_node, Vector3(local_w + 1.0, 0.46, local_d + 1.0), Vector3(0.0, 0.23, 0.0), Color.WHITE, 0.0, 0.9, stone_mat)
	add_box(house_node, Vector3(local_w + 0.7, 0.16, local_d + 0.7), Vector3(0.0, 0.50, 0.0), Color.WHITE, 0.0, 0.9, brick_mat)
	add_box(house_node, Vector3(local_w, wall_h, local_d), Vector3(0.0, base_y + wall_h * 0.5, 0.0), Color.WHITE, 0.0, 0.9, wall_mat)
	# Zócalo de ladrillo gris en el frente y los costados.
	add_box(house_node, Vector3(local_w + 0.10, 0.72, 0.12), Vector3(0.0, base_y + 0.36, front_z + 0.07), Color.WHITE, 0.0, 0.9, brick_mat)
	for sx in [-1.0, 1.0]:
		add_box(house_node, Vector3(0.12, 0.72, local_d + 0.06), Vector3(sx * (local_w * 0.5 + 0.065), base_y + 0.36, 0.0), Color.WHITE, 0.0, 0.9, brick_mat)
	if floors <= 1:
		# Casa de un piso: tejado curvo con alero ancho y esquinas levantadas.
		_cn_roof(house_node, local_w + 1.05, local_d + 1.55, wall_top + 0.03, roof_h, roof_mat, ridge_mat, 0.62, 1.8)
	else:
		# Casa de varios pisos (楼阁): cuerpo alto retranqueado, alero entre plantas, columnas
		# rojas, celosías con papel emisivo, barandilla y farolillos en cada piso.
		var ground_top: float = wall_top + 0.40
		add_box(house_node, Vector3(local_w - 0.04, 0.40, local_d - 0.04), Vector3(0.0, wall_top + 0.20, 0.0), Color.WHITE, 0.0, 0.9, wall_mat)
		add_box(house_node, Vector3(local_w + 0.10, 0.18, local_d + 0.10), Vector3(0.0, ground_top - 0.09, 0.0), Color.WHITE, 0.0, 0.78, red_mat)
		var prev_w := local_w
		var prev_d := local_d
		var tier_y: float = ground_top
		for fl in range(1, floors):
			var is_top: bool = fl == floors - 1
			var tw: float = prev_w - 1.10
			var td: float = prev_d - 1.10
			var front_t: float = td * 0.5
			# Alero del piso inferior (anillo de teja que rodea el cuerpo alto).
			_cn_eave_skirt(house_node, prev_w + 2.10, prev_d + 2.10, tw + 0.02, td + 0.02, tier_y + 0.78, 0.52, roof_mat, ridge_mat, 0.30, 1.7)
			# Muro de la planta alta.
			add_box(house_node, Vector3(tw, tier_h, td), Vector3(0.0, tier_y + tier_h * 0.5, 0.0), Color.WHITE, 0.0, 0.9, wall_mat)
			add_box(house_node, Vector3(tw - 0.12, 0.24, 0.14), Vector3(0.0, tier_y + 0.12, front_t + 0.06), Color.WHITE, 0.0, 0.9, brick_mat)
			for sx in [-1.0, 1.0]:
				add_box(house_node, Vector3(0.14, 0.24, td - 0.12), Vector3(sx * (tw * 0.5 - 0.04), tier_y + 0.12, 0.0), Color.WHITE, 0.0, 0.9, brick_mat)
				_cn_cyl(house_node, 0.13, 0.17, tier_h, Vector3(sx * (tw * 0.5 - 0.07), tier_y + tier_h * 0.5, front_t + 0.14), red_mat, Vector3.ZERO, 12)
				_cn_cyl(house_node, 0.13, 0.17, tier_h, Vector3(sx * (tw * 0.5 - 0.07), tier_y + tier_h * 0.5, -front_t - 0.04), red_mat, Vector3.ZERO, 12)
			# Celosías con papel cálido (se encienden con la ventana de la casa).
			var nw: int = clampi(int(tw / 2.7), 3, 7)
			var ww: float = clampf(tw / float(nw + 1) * 0.62, 1.0, 1.38)
			var wh: float = clampf(tier_h - 0.88, 1.0, 1.55)
			var wy: float = tier_y + 0.36 + wh * 0.5
			for wi in nw:
				var wx: float = (-(float(nw) - 1.0) * 0.5 + float(wi)) * (tw / float(nw + 1))
				_cn_tier_window(house_node, Vector3(wx, wy, front_t + 0.08), ww, wh, Vector3(0.0, 0.0, 1.0), wm, red_dark, lat_mat)
			# Dintel rojo, zapatas doradas y ménsulas.
			add_box(house_node, Vector3(tw + 0.08, 0.22, 0.18), Vector3(0.0, tier_y + tier_h - 0.12, front_t + 0.09), Color.WHITE, 0.0, 0.78, red_mat)
			add_box(house_node, Vector3(tw - 0.40, 0.11, 0.12), Vector3(0.0, tier_y + tier_h - 0.40, front_t + 0.10), Color.WHITE, 0.0, 0.8, red_dark)
			for bx in [-tw * 0.40, -tw * 0.14, tw * 0.14, tw * 0.40]:
				add_box(house_node, Vector3(0.42, 0.14, 0.44), Vector3(bx, tier_y + tier_h - 0.01, front_t + 0.24), Color.WHITE, 0.0, 0.7, gold_mat)
				add_box(house_node, Vector3(0.28, 0.17, 0.56), Vector3(bx, tier_y + tier_h + 0.13, front_t + 0.32), Color.WHITE, 0.0, 0.8, red_dark)
			# Barandilla roja de galería sobre el alero.
			var rail_z: float = front_t + 0.48
			add_box(house_node, Vector3(tw + 0.50, 0.085, 0.10), Vector3(0.0, tier_y + 1.02, rail_z), Color.WHITE, 0.0, 0.8, red_mat)
			add_box(house_node, Vector3(tw + 0.50, 0.07, 0.08), Vector3(0.0, tier_y + 0.60, rail_z), Color.WHITE, 0.0, 0.8, red_dark)
			var rails_n: int = maxi(6, int((tw + 0.4) / 0.46))
			for k in rails_n:
				var rx: float = -(tw + 0.1) * 0.5 + 0.18 + float(k) * ((tw + 0.1 - 0.36) / float(rails_n - 1))
				add_box(house_node, Vector3(0.07, 0.44, 0.07), Vector3(rx, tier_y + 0.81, rail_z), Color.WHITE, 0.0, 0.8, trim_mat)
			# Farolillos rojos decorativos en las esquinas del alero.
			var deco_paper := mat(Color("c23a2c"), 0.58, Color("ff6240"), 0.75)
			for sx in [-1.0, 1.0]:
				add_box(house_node, Vector3(0.04, 0.55, 0.04), Vector3(sx * (tw * 0.5 - 0.16), tier_y + 0.22, front_t + 0.88), Color.WHITE, 0.0, 0.9, trim_mat)
				_cn_round_lantern(house_node, Vector3(sx * (tw * 0.5 - 0.16), tier_y - 0.15, front_t + 0.88), deco_paper, 0.95)
			# Banda y viga de remate de la planta.
			add_box(house_node, Vector3(tw + 0.56, 0.26, td + 0.56), Vector3(0.0, tier_y + tier_h + 0.03, 0.0), Color.WHITE, 0.0, 0.9, wall_mat)
			add_box(house_node, Vector3(tw + 0.64, 0.19, td + 0.64), Vector3(0.0, tier_y + tier_h - 0.14, 0.0), Color.WHITE, 0.0, 0.78, red_mat)
			if is_top:
				_cn_roof(house_node, tw + 1.05, td + 1.55, tier_y + tier_h + 0.03, top_roof_h, roof_mat, ridge_mat, 0.62, 1.8)
			prev_w = tw
			prev_d = td
			tier_y += tier_h
	# Hastiales escalonados de muro blanco con remate de teja (马头墙), más altos si hay más pisos.
	var g_thick: float = 0.62
	for sx in [-1.0, 1.0]:
		var gx: float = sx * (local_w * 0.5 - (0.30 if floors > 1 else 0.06))
		var steps: Array = []
		if floors <= 1:
			steps = [
				[local_d * 0.36, local_d * 0.24, 0.92],
				[local_d * 0.18, local_d * 0.20, 1.72],
				[0.0, local_d * 0.22, roof_h + 0.46],
				[-local_d * 0.18, local_d * 0.20, 1.72],
				[-local_d * 0.36, local_d * 0.24, 0.92],
			]
		else:
			# Escalones calculados sobre el tejado superior para que todos asomen por encima.
			var g_base: float = wall_top - 0.10
			var g_eave: float = wall_top + 0.40 + upper_total + 0.03
			var g_roof_d: float = (local_d - 1.10 * float(floors - 1)) + 1.55
			for st_def in [[local_d * 0.36, local_d * 0.24], [local_d * 0.18, local_d * 0.20], [0.0, local_d * 0.22], [-local_d * 0.18, local_d * 0.20], [-local_d * 0.36, local_d * 0.24]]:
				var sz2: float = st_def[0]
				var sd2: float = st_def[1]
				var vv: float = clampf(absf(sz2) / (g_roof_d * 0.5), 0.0, 0.97)
				var roof_y: float = g_eave + top_roof_h * pow(1.0 - vv, 1.45)
				steps.append([sz2, sd2, maxf(0.80, roof_y + 0.24 - g_base)])
		for st in steps:
			var step_z: float = st[0]
			var step_d: float = st[1]
			var step_h: float = st[2]
			var gb: float = wall_top - 0.10
			var bh: float = step_h + 0.10
			add_box(house_node, Vector3(g_thick, bh, step_d), Vector3(gx, gb + bh * 0.5, step_z), Color.WHITE, 0.0, 0.9, wall_mat)
			add_box(house_node, Vector3(g_thick + 0.24, 0.18, step_d + 0.24), Vector3(gx, gb + bh + 0.09, step_z), Color.WHITE, 0.0, 0.85, ridge_mat)
			_cn_box_rot(house_node, Vector3(g_thick + 0.20, 0.14, 0.30), Vector3(gx, gb + bh + 0.18, step_z + step_d * 0.5 + 0.20), Vector3(-0.48, 0.0, 0.0), ridge_mat)
			_cn_box_rot(house_node, Vector3(g_thick + 0.20, 0.14, 0.30), Vector3(gx, gb + bh + 0.18, step_z - step_d * 0.5 - 0.20), Vector3(0.48, 0.0, 0.0), ridge_mat)
	# Columnas rojas de la fachada y esquinas.
	var col_h: float = wall_h + (0.40 if floors > 1 else 0.06)
	var col_y: float = base_y + col_h * 0.5
	for sx in [-1.0, 1.0]:
		_cn_cyl(house_node, 0.15, 0.19, col_h, Vector3(sx * (local_w * 0.5 - 0.08), col_y, front_z + 0.16), red_mat, Vector3.ZERO, 12)
		add_box(house_node, Vector3(0.56, 0.24, 0.56), Vector3(sx * (local_w * 0.5 - 0.08), base_y + 0.12, front_z + 0.16), Color.WHITE, 0.0, 0.9, stone_mat)
		_cn_cyl(house_node, 0.15, 0.19, col_h, Vector3(sx * (local_w * 0.5 - 0.08), col_y, -front_z - 0.02), red_mat, Vector3.ZERO, 12)
	for sx in [-1.0, 1.0]:
		_cn_cyl(house_node, 0.14, 0.18, col_h, Vector3(door_lx + sx * 1.42, col_y, front_z + 0.16), red_mat, Vector3.ZERO, 12)
		add_box(house_node, Vector3(0.52, 0.22, 0.52), Vector3(door_lx + sx * 1.42, base_y + 0.11, front_z + 0.16), Color.WHITE, 0.0, 0.9, stone_mat)
	# Vigas rojas, zapatas y ménsulas bajo el alero.
	add_box(house_node, Vector3(local_w + 0.16, 0.26, 0.20), Vector3(0.0, wall_top - 0.13, front_z + 0.14), Color.WHITE, 0.0, 0.78, red_mat)
	add_box(house_node, Vector3(local_w - 0.50, 0.14, 0.14), Vector3(0.0, wall_top - 0.48, front_z + 0.14), Color.WHITE, 0.0, 0.8, red_dark)
	for bx in [-local_w * 0.41, -local_w * 0.15, local_w * 0.15, local_w * 0.41]:
		add_box(house_node, Vector3(0.48, 0.16, 0.50), Vector3(bx, wall_top + 0.08, front_z + 0.30), Color.WHITE, 0.0, 0.7, gold_mat)
		add_box(house_node, Vector3(0.32, 0.18, 0.64), Vector3(bx, wall_top + 0.26, front_z + 0.38), Color.WHITE, 0.0, 0.8, red_dark)
	# Puerta de madera: marco, hueco oscuro, umbral, hoja con aldabón y studs dorados.
	add_box(house_node, Vector3(2.32, 3.36, 0.22), Vector3(door_lx, base_y + 1.66, front_z + 0.11), Color.WHITE, 0.0, 0.78, trim_mat)
	add_box(house_node, Vector3(1.86, 3.08, 0.10), Vector3(door_lx, base_y + 1.55, front_z + 0.21), Color.WHITE, 0.0, 1.0, mat(Color("120d0b"), 1.0))
	add_box(house_node, Vector3(2.60, 0.16, 1.15), Vector3(door_lx, 0.10, front_z + 0.66), Color.WHITE, 0.0, 0.9, stone_mat)
	add_box(house_node, Vector3(2.44, 0.12, 0.50), Vector3(door_lx, 0.26, front_z + 0.32), Color.WHITE, 0.0, 0.9, stone_mat)
	# Cuarteles rojos (tiras decorativas) a los lados de la puerta.
	for sx in [-1.0, 1.0]:
		for k in 6:
			add_box(house_node, Vector3(0.055, 0.055, 0.03), Vector3(door_lx + sx * 1.10, base_y + 0.72 + k * 0.42, front_z + 0.235), Color.WHITE, 0.0, 0.45, gold_mat)
	var hinge := Node3D.new()
	hinge.name = "Puerta_" + hid
	hinge.position = Vector3(door_lx - 0.86, base_y + 1.52, front_z + 0.30)
	house_node.add_child(hinge)
	add_box(hinge, Vector3(1.70, 2.92, 0.12), Vector3(0.85, 0.0, 0.0), Color.WHITE, 0.0, 0.78, door_mat)
	for k in 6:
		add_box(hinge, Vector3(0.045, 2.74, 0.03), Vector3(0.20 + k * 0.26, 0.0, 0.075), Color("1e0d0a"), 0.0, 0.9)
	for ky in [-0.96, -0.32, 0.32, 0.96]:
		add_box(hinge, Vector3(1.46, 0.075, 0.045), Vector3(0.85, ky, 0.075), Color("1e0d0a"), 0.0, 0.9)
		add_box(hinge, Vector3(1.42, 0.032, 0.04), Vector3(0.85, ky + 0.045, 0.09), Color("d9b56a"), 0.0, 0.45)
	for sx in [0.32, 1.36]:
		for ky in [0.46, -0.46]:
			_cn_cyl(hinge, 0.06, 0.06, 0.05, Vector3(sx, ky, 0.09), gold_mat, Vector3(PI * 0.5, 0.0, 0.0), 8)
	_cn_torus(hinge, 0.07, 0.14, Vector3(1.36, 0.0, 0.10), gold_mat, Vector3(PI * 0.5, 0.0, 0.0))
	_cn_cyl(hinge, 0.055, 0.055, 0.045, Vector3(1.36, 0.10, 0.09), gold_mat, Vector3(PI * 0.5, 0.0, 0.0), 8)
	# Ventanas con celosía de madera y papel cálido (se encienden si hay alguien dentro).
	var win_y := base_y + 2.02
	_cn_house_window(house_node, Vector3(win_lx, win_y, front_z), 1.80, 1.95, wm, red_dark, lat_mat, trim_mat)
	if absf(win_lx) > 0.6:
		_cn_house_window(house_node, Vector3(-win_lx, win_y, front_z), 1.80, 1.95, wm, red_dark, lat_mat, trim_mat)
	# Farolillo de 4 estados: cuerpo redondo chino con material emisivo, luz y sello.
	var lantern_side: float = -1.0 if win_lx >= 0.0 else 1.0
	var lantern_lx: float = clampf(door_lx + lantern_side * 2.15, -local_w * 0.5 + 0.70, local_w * 0.5 - 0.70)
	var lantern_world_local := Vector3(lantern_lx, base_y + 2.62, front_z + 0.72)
	var lantern_body := Node3D.new()
	lantern_body.name = "Farolillo_" + hid
	lantern_body.position = lantern_world_local
	house_node.add_child(lantern_body)
	add_box(house_node, Vector3(0.20, 0.30, 0.10), Vector3(lantern_lx, base_y + 3.10, front_z + 0.06), Color.WHITE, 0.0, 0.9, trim_mat)
	add_box(house_node, Vector3(0.075, 0.075, 0.62), Vector3(lantern_lx, base_y + 3.10, front_z + 0.36), Color.WHITE, 0.0, 0.9, trim_mat)
	add_box(house_node, Vector3(0.04, 0.26, 0.04), Vector3(lantern_lx, base_y + 2.88, front_z + 0.66), Color.WHITE, 0.0, 0.9, trim_mat)
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = VALDORIA_LANTERN_COLORS["off"]
	lmat.roughness = 0.38
	lmat.emission_enabled = true
	lmat.emission = VALDORIA_LANTERN_COLORS["off"]
	lmat.emission_energy_multiplier = 0.0
	_cn_sphere(lantern_body, 0.30, 0.56, Vector3.ZERO, lmat)
	_cn_cyl(lantern_body, 0.145, 0.145, 0.085, Vector3(0.0, 0.30, 0.0), gold_mat)
	_cn_cyl(lantern_body, 0.13, 0.10, 0.08, Vector3(0.0, -0.29, 0.0), gold_mat)
	_cn_cyl(lantern_body, 0.03, 0.04, 0.30, Vector3(0.0, -0.47, 0.0), mat(Color("b9342a"), 0.8))
	var seal := Node3D.new()
	seal.name = "Sello_" + hid
	lantern_body.add_child(seal)
	var seal_mat := mat(Color("9a7cff"), 0.4, Color("9a7cff"), 1.2)
	add_box(seal, Vector3(0.44, 0.095, 0.41), Vector3.ZERO, Color.WHITE, 0.0, 0.4, seal_mat)
	add_box(seal, Vector3(0.095, 0.56, 0.41), Vector3.ZERO, Color.WHITE, 0.0, 0.4, seal_mat)
	seal.visible = false
	var light := OmniLight3D.new()
	light.light_color = VALDORIA_LANTERN_COLORS["off"]
	light.light_energy = 0.0
	light.omni_range = 8.5
	light.omni_attenuation = 1.25
	light.position = Vector3(0.0, 0.0, 0.12)
	light.visible = false
	lantern_body.add_child(light)
	# Rótulo con el nombre de la casa en placa de madera.
	var name_lbl := _cn_plaque(house_node, str(hv.get("name", hid)), Vector3(door_lx, base_y + 3.52, front_z + 0.27), 4.1, 0.62, 44, 0.0052)
	name_lbl.name = "Rotulo_" + hid
	valdoria_houses[hid] = {
		"id": hid, "node": house_node, "door_leaf": hinge, "window_mat": wm,
		"lantern_mat": lmat, "lantern_light": light, "lantern_seal": seal,
		"lantern_state": "off", "window_lit": false, "door_ajar": false, "present": false,
		"door_world": _valdoria_world(Vector3(door_lx, base_y + 1.55, front_z + 0.24), center, ry),
		"door_out": fwd, "door_right": right,
		"lantern_world": _valdoria_world(lantern_world_local, center, ry),
		"def": hv,
	}

# Ventana ligera de las casas vecinales: marco rojo, papel cálido, celosía y alféizar.
func _cn_generic_window(parent: Node3D, pos: Vector3, w: float, h: float, glow_mat: Material, frame_mat: Material, trim_mat: Material) -> void:
	add_box(parent, Vector3(w + 0.30, h + 0.30, 0.12), pos + Vector3(0.0, 0.0, 0.06), Color.WHITE, 0.0, 0.78, frame_mat)
	add_box(parent, Vector3(w, h, 0.06), pos + Vector3(0.0, 0.0, 0.13), Color.WHITE, 0.0, 0.3, glow_mat)
	for i in 2:
		add_box(parent, Vector3(0.06, h, 0.05), pos + Vector3(-w * 0.25 + float(i) * w * 0.5, 0.0, 0.17), Color.WHITE, 0.0, 0.8, trim_mat)
	add_box(parent, Vector3(w, 0.055, 0.05), pos + Vector3(0.0, 0.0, 0.17), Color.WHITE, 0.0, 0.8, trim_mat)
	add_box(parent, Vector3(w + 0.44, 0.11, 0.36), pos + Vector3(0.0, -h * 0.5 - 0.20, 0.18), Color.WHITE, 0.0, 0.82, trim_mat)

# Casa vecinal: casa china de un piso (208 m²) más ligera que las 12 casas con vecino,
# para las 188 viviendas nuevas de los barrios del sur, oeste y este. Su vecino vive en ella:
# puerta practicable (auto-entrada al caminar), ventana y farolillo (material emisivo, sin
# OmniLight propio) cambian con el horario; sin rótulo.
func _build_valdoria_generic_house(root: Node3D, hid: String, hv: Dictionary, idx: int) -> void:
	var center: Vector2 = Neighbors._vec(hv.get("center", []))
	var size: Vector2 = Neighbors._vec(hv.get("size", []))
	if is_inf(center.x) or is_inf(center.y) or is_inf(size.x) or is_inf(size.y) or size.x <= 0.0 or size.y <= 0.0:
		return
	block_rect(center.x, center.y, size.x * 0.5, size.y * 0.5)
	var door = hv.get("door", {})
	var facing := int(door.get("facing", 0)) if door is Dictionary else 0
	var door_pos: Vector2 = Neighbors._vec(door.get("pos", [])) if door is Dictionary else Vector2(INF, INF)
	var win = hv.get("window", {})
	var win_pos: Vector2 = Neighbors._vec(win.get("pos", [])) if win is Dictionary else Vector2(INF, INF)
	var ry := 0.0
	match facing:
		2:
			ry = PI * 0.5
		4:
			ry = PI
		6:
			ry = -PI * 0.5
	var fwd := Vector2(sin(ry), cos(ry))
	var right := Vector2(cos(ry), -sin(ry))
	var local_w := size.x if facing in [0, 4] else size.y
	var local_d := size.y if facing in [0, 4] else size.x
	var door_rel: Vector2 = door_pos - center
	var door_lx := clampf(door_rel.dot(right), -local_w * 0.5 + 1.6, local_w * 0.5 - 1.6)
	var win_rel: Vector2 = win_pos - center
	var win_lx := clampf(win_rel.dot(right), -local_w * 0.5 + 2.6, local_w * 0.5 - 2.6)
	var front_z := local_d * 0.5
	var base_y := 0.42
	var wall_h := 3.90
	var roof_h := 2.35
	var wall_top := base_y + wall_h
	var house_node := Node3D.new()
	house_node.name = "Casa_" + hid
	house_node.position = Vector3(center.x, 0.0, center.y)
	house_node.rotation.y = ry
	root.add_child(house_node)
	var stone_mat := tex_mat("stone", Color(0.76, 0.76, 0.72), 0.6, 0.92)
	var brick_mat := tex_mat("stone", Color(0.56, 0.59, 0.60), 0.74, 0.93)
	var wall_mat := tex_mat("plaster", VALDORIA_WALL_TINTS[idx % VALDORIA_WALL_TINTS.size()], 0.48, 0.92)
	var roof_mat := _cn_roof_mat(VALDORIA_ROOF_TINTS[idx % VALDORIA_ROOF_TINTS.size()])
	var ridge_mat := mat(Color("24292e"), 0.84)
	var red_mat := mat(Color("a62a1d"), 0.5)
	var red_dark := mat(Color("701b14"), 0.62)
	var trim_mat := mat(Color("4a2c22"), 0.82)
	var door_mat := mat(Color("7a3522"), 0.66)
	var gold_mat := mat(Color("d9b56a"), 0.42)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color("233348")
	wm.roughness = 0.25
	wm.emission_enabled = true
	wm.emission = Color("ffc46b")
	wm.emission_energy_multiplier = 0.02
	# Zócalo de piedra, muro encalado y zócalo de ladrillo.
	add_box(house_node, Vector3(local_w + 0.8, 0.46, local_d + 0.8), Vector3(0.0, 0.23, 0.0), Color.WHITE, 0.0, 0.9, stone_mat)
	add_box(house_node, Vector3(local_w, wall_h, local_d), Vector3(0.0, base_y + wall_h * 0.5, 0.0), Color.WHITE, 0.0, 0.9, wall_mat)
	add_box(house_node, Vector3(local_w + 0.10, 0.68, 0.12), Vector3(0.0, base_y + 0.34, front_z + 0.07), Color.WHITE, 0.0, 0.9, brick_mat)
	for sx in [-1.0, 1.0]:
		add_box(house_node, Vector3(0.12, 0.68, local_d + 0.06), Vector3(sx * (local_w * 0.5 + 0.065), base_y + 0.34, 0.0), Color.WHITE, 0.0, 0.9, brick_mat)
	# Tejado curvo, hastiales escalonados y columnas rojas.
	_cn_roof(house_node, local_w + 1.05, local_d + 1.55, wall_top + 0.03, roof_h, roof_mat, ridge_mat, 0.62, 0.8)
	var g_thick := 0.58
	for sx in [-1.0, 1.0]:
		var gx: float = sx * (local_w * 0.5 - 0.06)
		for st in [[local_d * 0.34, local_d * 0.26, 0.90], [0.0, local_d * 0.26, roof_h + 0.44], [-local_d * 0.34, local_d * 0.26, 0.90]]:
			var step_z: float = st[0]
			var step_d: float = st[1]
			var bh: float = float(st[2])
			add_box(house_node, Vector3(g_thick, bh, step_d), Vector3(gx, wall_top - 0.06 + bh * 0.5, step_z), Color.WHITE, 0.0, 0.9, wall_mat)
			add_box(house_node, Vector3(g_thick + 0.20, 0.16, step_d + 0.20), Vector3(gx, wall_top - 0.06 + bh + 0.08, step_z), Color.WHITE, 0.0, 0.85, ridge_mat)
	for sx in [-1.0, 1.0]:
		_cn_cyl(house_node, 0.14, 0.18, wall_h, Vector3(sx * (local_w * 0.5 - 0.08), base_y + wall_h * 0.5, front_z + 0.14), red_mat, Vector3.ZERO, 10)
		add_box(house_node, Vector3(0.50, 0.22, 0.50), Vector3(sx * (local_w * 0.5 - 0.08), base_y + 0.11, front_z + 0.14), Color.WHITE, 0.0, 0.9, stone_mat)
	add_box(house_node, Vector3(local_w + 0.16, 0.24, 0.20), Vector3(0.0, wall_top - 0.12, front_z + 0.12), Color.WHITE, 0.0, 0.78, red_mat)
	# Puerta: marco, hueco oscuro, umbral y hoja de madera (sin bisagra móvil).
	add_box(house_node, Vector3(2.32, 3.20, 0.20), Vector3(door_lx, base_y + 1.60, front_z + 0.10), Color.WHITE, 0.0, 0.78, trim_mat)
	add_box(house_node, Vector3(1.86, 2.94, 0.10), Vector3(door_lx, base_y + 1.48, front_z + 0.19), Color.WHITE, 0.0, 1.0, mat(Color("120d0b"), 1.0))
	add_box(house_node, Vector3(2.56, 0.14, 1.05), Vector3(door_lx, 0.09, front_z + 0.62), Color.WHITE, 0.0, 0.9, stone_mat)
	var hinge := Node3D.new()
	hinge.name = "Puerta_" + hid
	hinge.position = Vector3(door_lx - 0.82, base_y + 1.46, front_z + 0.28)
	house_node.add_child(hinge)
	add_box(hinge, Vector3(1.64, 2.84, 0.12), Vector3(0.82, 0.0, 0.0), Color.WHITE, 0.0, 0.78, door_mat)
	for ky in [-0.92, 0.0, 0.92]:
		add_box(hinge, Vector3(1.42, 0.07, 0.045), Vector3(0.82, ky, 0.075), Color("1e0d0a"), 0.0, 0.9)
	_cn_torus(hinge, 0.06, 0.12, Vector3(1.34, 0.0, 0.10), gold_mat, Vector3(PI * 0.5, 0.0, 0.0))
	# Ventana con celosía y papel cálido (se enciende de noche, cuando su vecino está dentro).
	var win_y := base_y + 1.98
	_cn_generic_window(house_node, Vector3(win_lx, win_y, front_z), 1.80, 1.85, wm, red_dark, trim_mat)
	if absf(win_lx) > 0.6:
		_cn_generic_window(house_node, Vector3(-win_lx, win_y, front_z), 1.80, 1.85, wm, red_dark, trim_mat)
	# Farolillo junto a la puerta (sin OmniLight propio; su material refleja el estado).
	var lantern_side: float = -1.0 if win_lx >= 0.0 else 1.0
	var lantern_lx: float = clampf(door_lx + lantern_side * 2.15, -local_w * 0.5 + 0.70, local_w * 0.5 - 0.70)
	var lantern_world_local := Vector3(lantern_lx, base_y + 2.48, front_z + 0.64)
	add_box(house_node, Vector3(0.20, 0.28, 0.10), Vector3(lantern_lx, base_y + 3.00, front_z + 0.06), Color.WHITE, 0.0, 0.9, trim_mat)
	add_box(house_node, Vector3(0.075, 0.075, 0.60), Vector3(lantern_lx, base_y + 3.00, front_z + 0.34), Color.WHITE, 0.0, 0.9, trim_mat)
	var deco_paper := mat(Color("b9342a"), 0.6, Color("e8553f"), 0.35)
	_cn_round_lantern(house_node, Vector3(lantern_lx, base_y + 2.48, front_z + 0.64), deco_paper, 0.85)
	valdoria_houses[hid] = {
		"id": hid, "node": house_node, "door_leaf": hinge, "window_mat": wm,
		"lantern_mat": deco_paper, "lantern_light": null, "lantern_seal": null,
		"lantern_state": "off", "window_lit": false, "door_ajar": false, "present": false,
		"generic": true,
		"door_world": _valdoria_world(Vector3(door_lx, base_y + 1.48, front_z + 0.24), center, ry),
		"door_out": fwd, "door_right": right,
		"lantern_world": _valdoria_world(lantern_world_local, center, ry),
		"def": hv,
	}

# Palacio de Valdoria (palacio chino de dos aleros en el bloque noroeste, frente a la Calle del Norte).
func _build_valdoria_palace(root: Node3D) -> void:
	var p := Node3D.new()
	p.name = "PalacioValdoria"
	p.position = Vector3(-54.25, 0.0, 92.75)
	p.scale = Vector3(2.5, 2.5, 2.5)
	root.add_child(p)
	block_rect(-54.25, 93.875, 20.0, 11.375)
	var stone := tex_mat("stone", Color(0.78, 0.78, 0.74), 0.58, 0.92)
	var marble := tex_mat("stone", Color(0.92, 0.91, 0.86), 0.66, 0.82)
	var brick := tex_mat("stone", Color(0.56, 0.59, 0.60), 0.74, 0.93)
	var wall := tex_mat("plaster", Color(0.99, 0.94, 0.84), 0.46, 0.9)
	var tile := _cn_roof_mat(Color(0.40, 0.48, 0.56))
	var ridge := mat(Color("22272c"), 0.82)
	var red := mat(Color("a62a1d"), 0.5)
	var red_dark := mat(Color("701b14"), 0.62)
	var trim := mat(Color("4a2c22"), 0.82)
	var gold := mat(Color("d9b56a"), 0.42)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("5a4326")
	glow.roughness = 0.35
	glow.emission_enabled = true
	glow.emission = Color("ffc46b")
	glow.emission_energy_multiplier = 0.85
	valdoria_palace_glow = glow
	# Terraza de piedra (台基) en dos alturas.
	add_box(p, Vector3(16.0, 0.55, 8.2), Vector3(0.0, 0.275, 0.0), Color.WHITE, 0.0, 0.9, stone)
	add_box(p, Vector3(15.2, 0.18, 7.5), Vector3(0.0, 0.64, 0.0), Color.WHITE, 0.0, 0.88, marble)
	add_box(p, Vector3(16.1, 0.10, 8.3), Vector3(0.0, 0.05, 0.0), Color.WHITE, 0.0, 0.9, brick)
	var ty := 0.73
	# Escalinata central de cinco peldaños (frente sur, hacia la Calle del Norte).
	for k in 5:
		var sw: float = 4.2 - k * 0.05
		add_box(p, Vector3(sw, 0.16, 0.24), Vector3(0.0, 0.66 - k * 0.14, 4.14 + k * 0.18), Color.WHITE, 0.0, 0.88, marble)
	for sx in [-1.0, 1.0]:
		add_box(p, Vector3(0.34, 0.68, 0.98), Vector3(sx * 2.32, 0.34, 4.52), Color.WHITE, 0.0, 0.9, stone)
		add_box(p, Vector3(0.46, 0.12, 1.06), Vector3(sx * 2.32, 0.72, 4.52), Color.WHITE, 0.0, 0.85, marble)
	# Balaustrada de mármol: frente (hueco central), laterales y trasera.
	for sx in [-1.0, 1.0]:
		for i in 5:
			var rx: float = sx * (2.70 + float(i) * 1.295)
			add_box(p, Vector3(0.24, 0.92, 0.24), Vector3(rx, ty + 0.46, 3.96), Color.WHITE, 0.0, 0.85, marble)
			_cn_sphere(p, 0.12, 0.22, Vector3(rx, ty + 1.02, 3.96), marble)
			if i < 4:
				add_box(p, Vector3(1.12, 0.52, 0.12), Vector3(rx + sx * 0.6475, ty + 0.42, 3.96), Color.WHITE, 0.0, 0.86, marble)
				add_box(p, Vector3(1.16, 0.10, 0.18), Vector3(rx + sx * 0.6475, ty + 0.74, 3.96), Color.WHITE, 0.0, 0.82, marble)
		for i in 6:
			var rz: float = -3.96 + float(i) * 1.584
			add_box(p, Vector3(0.24, 0.92, 0.24), Vector3(sx * 7.88, ty + 0.46, rz), Color.WHITE, 0.0, 0.85, marble)
			_cn_sphere(p, 0.12, 0.22, Vector3(sx * 7.88, ty + 1.02, rz), marble)
			if i < 5:
				add_box(p, Vector3(0.12, 0.52, 1.38), Vector3(sx * 7.88, ty + 0.42, rz + 0.79), Color.WHITE, 0.0, 0.86, marble)
				add_box(p, Vector3(0.18, 0.10, 1.42), Vector3(sx * 7.88, ty + 0.74, rz + 0.79), Color.WHITE, 0.0, 0.82, marble)
	for i in 12:
		var bx2: float = -7.88 + float(i) * 1.43
		add_box(p, Vector3(0.24, 0.92, 0.24), Vector3(bx2, ty + 0.46, -3.96), Color.WHITE, 0.0, 0.85, marble)
		if i < 11:
			add_box(p, Vector3(1.20, 0.52, 0.12), Vector3(bx2 + 0.72, ty + 0.42, -3.96), Color.WHITE, 0.0, 0.86, marble)
	# Salón principal (大殿): zócalo de ladrillo, muro encalado y columnas rojas.
	var hw := 11.2
	var hd := 5.4
	var hh := 4.35
	var y1 := ty + hh
	var fz := hd * 0.5
	add_box(p, Vector3(hw + 0.30, 0.34, hd + 0.30), Vector3(0.0, ty + 0.17, 0.0), Color.WHITE, 0.0, 0.9, stone)
	add_box(p, Vector3(hw, hh, hd), Vector3(0.0, ty + hh * 0.5, 0.0), Color.WHITE, 0.0, 0.9, wall)
	add_box(p, Vector3(hw + 0.06, 0.52, 0.10), Vector3(0.0, ty + 0.26, fz + 0.05), Color.WHITE, 0.0, 0.9, brick)
	for sx in [-1.0, 1.0]:
		add_box(p, Vector3(0.10, 0.52, hd + 0.04), Vector3(sx * (hw * 0.5 + 0.05), ty + 0.26, 0.0), Color.WHITE, 0.0, 0.9, brick)
	for cx in [-5.45, -4.45, -2.25, 2.25, 4.45, 5.45]:
		_cn_cyl(p, 0.16, 0.20, hh, Vector3(cx, ty + hh * 0.5, fz + 0.20), red, Vector3.ZERO, 12)
		add_box(p, Vector3(0.56, 0.16, 0.56), Vector3(cx, ty + 0.08, fz + 0.20), Color.WHITE, 0.0, 0.9, marble)
		_cn_cyl(p, 0.23, 0.23, 0.16, Vector3(cx, y1 - 0.28, fz + 0.20), gold, Vector3.ZERO, 12)
	# Dintel rojo, viga dorada y ménsulas bajo el primer alero.
	add_box(p, Vector3(hw + 0.42, 0.30, 0.22), Vector3(0.0, y1 - 0.12, fz + 0.14), Color.WHITE, 0.0, 0.78, red)
	add_box(p, Vector3(hw + 0.34, 0.13, 0.28), Vector3(0.0, y1 + 0.06, fz + 0.18), Color.WHITE, 0.0, 0.45, gold)
	for bx in [-4.95, -3.35, -1.10, 1.10, 3.35, 4.95]:
		add_box(p, Vector3(0.36, 0.16, 0.50), Vector3(bx, y1 + 0.20, fz + 0.36), Color.WHITE, 0.0, 0.7, gold)
		add_box(p, Vector3(0.24, 0.18, 0.62), Vector3(bx, y1 + 0.36, fz + 0.42), Color.WHITE, 0.0, 0.8, red_dark)
	# Puerta doble roja con clavos y aldabones dorados.
	add_box(p, Vector3(3.30, 3.28, 0.16), Vector3(0.0, ty + 1.66, fz + 0.08), Color.WHITE, 0.0, 0.8, trim)
	add_box(p, Vector3(2.78, 3.04, 0.06), Vector3(0.0, ty + 1.60, fz + 0.14), Color.WHITE, 0.0, 1.0, mat(Color("120d0b"), 1.0))
	add_box(p, Vector3(3.44, 0.16, 0.86), Vector3(0.0, ty + 0.08, fz + 0.48), Color.WHITE, 0.0, 0.9, marble)
	for sx in [-1.0, 1.0]:
		add_box(p, Vector3(1.30, 2.88, 0.10), Vector3(sx * 0.67, ty + 1.58, fz + 0.20), Color.WHITE, 0.0, 0.7, red_dark)
		for kx in 3:
			for ky in 5:
				_cn_cyl(p, 0.045, 0.045, 0.035, Vector3(sx * (0.26 + kx * 0.36), ty + 0.52 + ky * 0.52, fz + 0.26), gold, Vector3(PI * 0.5, 0.0, 0.0), 8)
		_cn_torus(p, 0.06, 0.115, Vector3(sx * 0.30, ty + 1.48, fz + 0.28), gold, Vector3(PI * 0.5, 0.0, 0.0))
		_cn_sphere(p, 0.05, 0.09, Vector3(sx * 0.30, ty + 1.56, fz + 0.27), gold)
	add_box(p, Vector3(0.05, 2.88, 0.10), Vector3(0.0, ty + 1.58, fz + 0.215), Color.WHITE, 0.0, 0.9, gold)
	# Ventanas de celosía cálida a ambos lados del portón.
	for sx in [-1.0, 1.0]:
		_cn_tier_window(p, Vector3(sx * 3.35, ty + 2.20, fz + 0.06), 1.35, 1.70, Vector3(0.0, 0.0, 1.0), glow, red_dark, trim)
	# Placa con el nombre del palacio.
	var pl := _cn_plaque(p, "Palacio de Valdoria", Vector3(0.0, ty + 3.50, fz + 0.22), 3.5, 0.62, 46, 0.0052)
	pl.name = "RotuloPalacio"
	# Farolillos rojos colgantes a los lados del portón y luz cálida de bienvenida.
	var paper := mat(Color("c23a2c"), 0.56, Color("ff6240"), 1.0)
	for sx in [-1.0, 1.0]:
		add_box(p, Vector3(0.04, 0.04, 0.50), Vector3(sx * 2.25, y1 - 0.36, fz + 0.36), Color.WHITE, 0.0, 0.9, trim)
		add_box(p, Vector3(0.035, 0.36, 0.035), Vector3(sx * 2.25, y1 - 0.55, fz + 0.54), Color.WHITE, 0.0, 0.9, trim)
		_cn_round_lantern(p, Vector3(sx * 2.25, y1 - 0.86, fz + 0.54), paper, 1.5)
		var pl3 := OmniLight3D.new()
		pl3.light_color = Color(1.0, 0.68, 0.40)
		pl3.light_energy = 1.05
		pl3.omni_range = 10.5
		pl3.omni_attenuation = 1.25
		pl3.position = Vector3(sx * 2.25, y1 - 0.9, fz + 1.05)
		p.add_child(pl3)
	# Primer alero (重檐) y cuerpo alto (阁楼) con celosías y galería.
	var uw := 8.8
	var ud := 3.5
	var uh := 2.45
	var y2 := y1 + uh
	_cn_eave_skirt(p, hw + 1.7, hd + 1.7, uw + 0.03, ud + 0.03, y1 + 0.66, 0.42, tile, ridge, 0.34)
	add_box(p, Vector3(uw, uh, ud), Vector3(0.0, y1 + uh * 0.5, 0.0), Color.WHITE, 0.0, 0.9, wall)
	add_box(p, Vector3(uw + 0.08, 0.22, 0.12), Vector3(0.0, y1 + 0.13, ud * 0.5 + 0.05), Color.WHITE, 0.0, 0.9, brick)
	for sx in [-1.0, 1.0]:
		_cn_cyl(p, 0.11, 0.14, uh, Vector3(sx * (uw * 0.5 - 0.05), y1 + uh * 0.5, ud * 0.5 + 0.12), red, Vector3.ZERO, 10)
		_cn_cyl(p, 0.11, 0.14, uh, Vector3(sx * (uw * 0.5 - 0.05), y1 + uh * 0.5, -ud * 0.5 - 0.02), red, Vector3.ZERO, 10)
	for wx2 in [-2.6, 0.0, 2.6]:
		_cn_tier_window(p, Vector3(wx2, y1 + 1.25, ud * 0.5 + 0.06), 1.10, 1.15, Vector3(0.0, 0.0, 1.0), glow, red_dark, trim)
	add_box(p, Vector3(uw + 0.08, 0.18, 0.14), Vector3(0.0, y2 - 0.10, ud * 0.5 + 0.07), Color.WHITE, 0.0, 0.78, red)
	add_box(p, Vector3(uw - 0.30, 0.09, 0.10), Vector3(0.0, y2 - 0.31, ud * 0.5 + 0.08), Color.WHITE, 0.0, 0.8, red_dark)
	for bx in [-3.2, -1.1, 1.1, 3.2]:
		add_box(p, Vector3(0.32, 0.13, 0.36), Vector3(bx, y2 - 0.02, ud * 0.5 + 0.18), Color.WHITE, 0.0, 0.7, gold)
		add_box(p, Vector3(0.22, 0.15, 0.46), Vector3(bx, y2 + 0.10, ud * 0.5 + 0.24), Color.WHITE, 0.0, 0.8, red_dark)
	# Galería con barandilla roja delante del cuerpo alto.
	var rail_z: float = ud * 0.5 + 0.50
	add_box(p, Vector3(uw + 0.34, 0.06, 0.08), Vector3(0.0, y1 + 0.58, rail_z), Color.WHITE, 0.0, 0.8, red)
	add_box(p, Vector3(uw + 0.34, 0.055, 0.07), Vector3(0.0, y1 + 0.28, rail_z), Color.WHITE, 0.0, 0.8, red_dark)
	for k in 27:
		var rx2: float = -4.20 + float(k) * 0.323
		add_box(p, Vector3(0.055, 0.32, 0.055), Vector3(rx2, y1 + 0.43, rail_z), Color.WHITE, 0.0, 0.8, trim)
	add_box(p, Vector3(uw + 0.44, 0.20, ud + 0.44), Vector3(0.0, y2 + 0.04, 0.0), Color.WHITE, 0.0, 0.9, wall)
	add_box(p, Vector3(uw + 0.50, 0.14, ud + 0.50), Vector3(0.0, y2 - 0.08, 0.0), Color.WHITE, 0.0, 0.78, red)
	_cn_roof(p, uw + 1.5, ud + 1.7, y2 + 0.10, 1.85, tile, ridge, 0.70)
	# Alas laterales (厢房) con tejadillo curvo y celosía.
	for sx in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "Ala_" + ("Oeste" if sx < 0.0 else "Este")
		wing.position = Vector3(sx * 6.9, 0.0, 0.25)
		p.add_child(wing)
		add_box(wing, Vector3(1.9, 2.65, 3.7), Vector3(0.0, ty + 1.325, 0.0), Color.WHITE, 0.0, 0.9, wall)
		add_box(wing, Vector3(1.96, 0.46, 3.74), Vector3(0.0, ty + 0.23, 0.0), Color.WHITE, 0.0, 0.9, brick)
		for cx2 in [-0.86, 0.86]:
			_cn_cyl(wing, 0.09, 0.11, 2.65, Vector3(cx2, ty + 1.325, 1.86), red, Vector3.ZERO, 10)
		add_box(wing, Vector3(2.0, 0.16, 0.16), Vector3(0.0, ty + 2.58, 1.90), Color.WHITE, 0.0, 0.78, red)
		_cn_tier_window(wing, Vector3(0.0, ty + 1.62, 1.86), 0.82, 0.86, Vector3(0.0, 0.0, 1.0), glow, red_dark, trim)
		_cn_roof(wing, 2.7, 4.4, ty + 2.68, 0.82, tile, ridge, 0.30)
	# Guardianes de piedra flanqueando la escalinata.
	for sx in [-1.0, 1.0]:
		var gx2: float = sx * 3.15
		add_box(p, Vector3(0.72, 0.62, 0.72), Vector3(gx2, 0.31, 4.62), Color.WHITE, 0.0, 0.9, stone)
		add_box(p, Vector3(0.62, 0.10, 0.62), Vector3(gx2, 0.66, 4.62), Color.WHITE, 0.0, 0.85, marble)
		_cn_sphere(p, 0.28, 0.46, Vector3(gx2, 0.94, 4.60), stone)
		_cn_sphere(p, 0.20, 0.32, Vector3(gx2 + sx * 0.04, 1.22, 4.66), stone)
		for ex in [-0.13, 0.13]:
			_cn_sphere(p, 0.075, 0.13, Vector3(gx2 + ex, 1.42, 4.66), stone)
		for fx in [-0.17, 0.17]:
			add_box(p, Vector3(0.14, 0.30, 0.18), Vector3(gx2 + fx, 0.78, 4.82), Color.WHITE, 0.0, 0.9, stone)


func _build_valdoria_npcs(root: Node3D) -> void:
	var npcs_root := Node3D.new()
	npcs_root.name = "Vecinos"
	root.add_child(npcs_root)
	var defs: Dictionary = Neighbors.npcs()
	for nid in defs.keys():
		var nd: Dictionary = defs[nid]
		var id := str(nid)
		var node := Node3D.new()
		node.name = "Vecino_" + id
		npcs_root.add_child(node)
		var sprite := AnimatedSprite3D.new()
		var si: int = maxi(0, Neighbors.VILLAGER_SHEETS.find(str(nd.get("sheet", "blue"))))
		sprite.sprite_frames = villager_frames[si % maxi(1, villager_frames.size())]
		sprite.pixel_size = 0.062
		sprite.offset = Vector2(0, 15)
		sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sprite.shaded = true
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(sprite)
		node.add_child(make_shadow(0.95))
		var label := Label3D.new()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 34
		label.pixel_size = 0.0062
		label.outline_size = 11
		label.modulate = Color("fff0c4")
		label.outline_modulate = Color("182030")
		label.position = Vector3(0, 2.2, 0)
		label.text = str(nd.get("name", "Vecino"))
		node.add_child(label)
		node.visible = false
		valdoria_npcs[id] = {
			"id": id, "node": node, "sprite": sprite, "label": label,
			"pos": Vector3.ZERO, "def": nd, "inside": true, "active": false,
			"place": "", "facing": 0,
		}

func _build_valdoria_stall(root: Node3D) -> void:
	var st: Dictionary = Neighbors.stall("puesto_mei")
	if st.is_empty():
		return
	var sp := Neighbors._vec(st.get("pos", []))
	if is_inf(sp.x):
		return
	var n := Node3D.new()
	n.name = "PuestoMei"
	n.position = Vector3(sp.x, 0.0, sp.y)
	n.scale = Vector3(1.4, 1.4, 1.4)
	root.add_child(n)
	var red := mat(Color("a62a1d"), 0.52)
	var wood := mat(Color("7d4d2e"), 0.82)
	var wood_dark := mat(Color("462c1f"), 0.86)
	var tile := _cn_roof_mat(Color(0.44, 0.50, 0.55))
	var ridge := mat(Color("24292e"), 0.84)
	var gold := mat(Color("d9b56a"), 0.42)
	for sx in [-1.0, 1.0]:
		for sz in [-0.72, 0.62]:
			_cn_cyl(n, 0.065, 0.085, 2.38, Vector3(sx * 0.98, 1.19, sz), red if sz < 0.0 else wood, Vector3.ZERO, 10)
			add_box(n, Vector3(0.24, 0.10, 0.24), Vector3(sx * 0.98, 0.05, sz), Color.WHITE, 0.0, 0.9, tex_mat("stone", Color(0.76, 0.76, 0.72), 0.6, 0.92))
	# Mostrador al sur del NPC (4.2, 85.0); deja libre su punto de aparición.
	add_box(n, Vector3(2.0, 0.82, 0.34), Vector3(0.0, 0.41, 0.62), Color.WHITE, 0.0, 0.86, wood)
	add_box(n, Vector3(2.1, 0.08, 0.42), Vector3(0.0, 0.86, 0.62), Color.WHITE, 0.0, 0.8, wood_dark)
	add_box(n, Vector3(1.86, 0.10, 0.03), Vector3(0.0, 0.70, 0.80), Color.WHITE, 0.0, 0.7, red)
	block_rect(sp.x, sp.y + 0.62 * 1.4, 1.0 * 1.4, 0.22 * 1.4)
	# Tejadillo curvo de teja gris y cortina recogida.
	_cn_roof(n, 2.85, 2.15, 2.32, 0.58, tile, ridge, 0.24)
	add_box(n, Vector3(1.9, 0.18, 0.05), Vector3(0.0, 2.24, -0.70), Color("3a6d7c"), 0.0, 0.85)
	for sx in [-1.0, 1.0]:
		for k in 3:
			add_box(n, Vector3(0.035, 0.035, 0.5), Vector3(sx * (0.86 - k * 0.12), 2.36, -0.86), Color.WHITE, 0.0, 0.7, red)
	# Piezas de tela y madejas sobre el mostrador.
	var cols := [Color("b8452f"), Color("3a7d86"), Color("e0b34a"), Color("7a5aa8")]
	for i in 4:
		add_box(n, Vector3(0.34, 0.16, 0.3), Vector3(-0.66 + i * 0.44, 0.98, 0.60), cols[i % cols.size()], 0.12 * i, 0.85)
	add_sphere(n, 0.12, 0.22, Vector3(0.82, 1.02, 0.58), cols[0], 0.8)
	add_sphere(n, 0.10, 0.18, Vector3(0.6, 0.99, 0.7), cols[2], 0.8)
	# Rótulo del puesto en placa de madera.
	var sign_lbl := _cn_plaque(n, "Tejidos de Mei", Vector3(0.0, 2.02, 0.86), 2.0, 0.38, 38, 0.0044)
	sign_lbl.name = "RotuloPuesto"
	# Cestas de mimbre y rollos de tela junto al puesto.
	for b in [[-1.05, 1.0, 0.34, 0.42], [1.15, 1.05, 0.28, 0.36]]:
		add_cyl(n, b[2], b[2] * 0.85, b[3], Vector3(b[0], b[3] * 0.5, b[1]), Color("a9793f"), Vector3.ZERO, 0.9)
		add_cyl(n, b[2] * 0.9, b[2] * 0.9, 0.06, Vector3(b[0], b[3] - 0.04, b[1]), cols[int(absf(b[0]) * 10.0) % cols.size()], Vector3.ZERO, 0.8)
	for i in 3:
		_cn_cyl(n, 0.09, 0.09, 0.62, Vector3(0.70 + i * 0.18, 1.12, 0.48), mat(cols[(i + 1) % cols.size()], 0.8), Vector3(0.0, 0.0, PI * 0.5), 8)


func _valdoria_spot_clear(x: float, z: float, r: float = 0.0) -> bool:
	if not Neighbors.in_city(x, z):
		return false
	var cr: Rect2 = Neighbors.city_rect()
	var p := Vector2(x, z)
	if cr.size.x <= 0.0 or not cr.grow(-(2.5 + r)).has_point(p):
		return false
	if z < cr.position.y + 4.5 + r:
		return false
	var rr: Rect2 = Neighbors.river_rect()
	if rr.size.x > 0.0 and rr.grow(1.5 + r).has_point(p):
		return false
	var br: Rect2 = Neighbors.bridge_rect()
	if br.size.x > 0.0 and br.grow(1.5 + r).has_point(p):
		return false
	# Aproximaciones al puente y a la puerta norte.
	if absf(x) < 9.0 + r and z > 128.0 - r and z < 152.0 + r:
		return false
	var city: Dictionary = Neighbors.city()
	var streets = city.get("streets", [])
	if streets is Array:
		for s in streets:
			if s is Dictionary:
				var sr := _valdoria_rect(s.get("rect", []))
				if sr.size.x > 0.0 and sr.grow(1.0 + r).has_point(p):
					return false
	for pz in _valdoria_plazas():
		if pz is Dictionary:
			var pr := _valdoria_rect(pz.get("rect", []))
			if pr.size.x > 0.0 and pr.grow(0.8 + r).has_point(p):
				return false
	# Parques y bosque (se decoran aparte).
	for prk in VALDORIA_PARK_RECTS:
		if (prk as Rect2).grow(0.5 + r).has_point(p):
			return false
	if VALDORIA_PALACE_RECT.grow(1.8 + r).has_point(p):
		return false
	var houses_v: Dictionary = Neighbors.houses()
	for hid in houses_v.keys():
		var hv: Dictionary = houses_v[hid]
		var c: Vector2 = Neighbors._vec(hv.get("center", []))
		var s2: Vector2 = Neighbors._vec(hv.get("size", []))
		if is_inf(c.x) or is_inf(s2.x):
			continue
		if absf(x - c.x) < s2.x * 0.5 + 1.2 + r and absf(z - c.y) < s2.y * 0.5 + 1.2 + r:
			return false
	var places_v: Dictionary = Neighbors.places()
	for pid in places_v.keys():
		var pl: Vector2 = Neighbors._vec(places_v[pid].get("pos", []))
		if p.distance_to(pl) < 2.4 + r:
			return false
	var stalls_v: Dictionary = Neighbors.stalls()
	for sid in stalls_v.keys():
		var p2: Vector2 = Neighbors._vec(stalls_v[sid].get("pos", []))
		if p.distance_to(p2) < 3.2 + r:
			return false
	return true
func _build_valdoria_decor(root: Node3D) -> void:
	# Macetas de porcelana con árboles y flores (sin invadir calles, plazas, parques ni puertas).
	for pot in [[-11.8, 91.0, "3f7a44", "e8607a"], [11.9, 99.5, "3f7a44", "f2c14e"], [-11.8, 97.5, "c26a32", "f2c14e"], [33.2, 104.4, "3f7a44", "f5f1e6"], [-31.0, 104.0, "3f7a44", "e8607a"], [35.0, 132.0, "3f7a44", "f2c14e"], [-42.0, 132.0, "c26a32", "f2c14e"], [33.0, 170.5, "3f7a44", "e8607a"], [-26.0, 171.6, "3f7a44", "f5f1e6"], [55.0, 186.0, "c26a32", "f2c14e"]]:
		_cn_pot_tree(root, float(pot[0]), float(pot[1]), Color(str(pot[2])), Color(str(pot[3])))
	# Farolillos rojos colgados sobre la Calle Mayor.
	for gz in [88.0, 97.0, 115.0, 126.0, 152.0, 158.0, 173.0, 184.0]:
		var a := Vector3(-5.6, 4.9, gz)
		var b := Vector3(5.6, 4.9, gz)
		_cn_lantern_string(root, a, b, 9)
	# Linternas de piedra junto a la Calle Mayor y al paseo sur.
	for pos in [[6.6, 114.0], [-6.6, 114.0], [6.6, 120.0], [-6.6, 120.0], [6.6, 126.0], [-6.6, 126.0], [6.6, 131.5], [-6.6, 131.5], [6.6, 172.0], [-6.6, 172.0], [6.6, 178.0], [-6.6, 178.0], [6.6, 184.0], [-6.6, 184.0], [6.6, 189.0], [-6.6, 189.0], [37.5, 171.0]]:
		_cn_stone_lantern(root, float(pos[0]), float(pos[1]))
	# Matas y flores silvestres en la hierba (sin colisión).
	var placed_n := 0
	var tries := 0
	while placed_n < 110 and tries < 2800:
		tries += 1
		var px := rng.randf_range(-77.2, 77.2)
		var pz := rng.randf_range(82.9, 190.2)
		if not _valdoria_spot_clear(px, pz, 0.35):
			continue
		placed_n += 1
		var base_col: Color = FLOWER_COLS[(placed_n * 7 + tries) % FLOWER_COLS.size()]
		for k in 3:
			var ox := rng.randf_range(-0.28, 0.28)
			var oz := rng.randf_range(-0.22, 0.22)
			var hh := rng.randf_range(0.16, 0.26)
			add_cyl(root, 0.018, 0.026, hh, Vector3(px + ox, hh * 0.5, pz + oz), Color("4f7a3e"), Vector3.ZERO, 0.9)
			add_sphere(root, rng.randf_range(0.06, 0.1), 0.14, Vector3(px + ox, hh + 0.04, pz + oz), base_col if k == 0 else Color("f5f1e6"), 0.8)
	# Barrios nuevos del sur y de las alas: ristras sobre la Avenida del Sur, linternas
	# de piedra en cada cruce y pinos en los bordes ajardinados junto a la muralla.
	for gz in [213.0, 251.0, 289.0, 327.0, 365.0, 403.0]:
		_cn_lantern_string(root, Vector3(-5.6, 4.9, gz), Vector3(5.6, 4.9, gz), 9)
		for sx in [-1.0, 1.0]:
			_cn_stone_lantern(root, sx * 7.8, gz - 4.6, true)
			_cn_stone_lantern(root, sx * 7.8, gz + 4.6, true)
	for tz in range(204, 431, 15):
		for sx in [-1.0, 1.0]:
			add_deco_pine(root, sx * 150.0, float(tz), 1.0 + 0.06 * float((tz / 15) % 3))
	for tx in range(-135, 136, 15):
		add_deco_pine(root, float(tx), 430.0, 1.0 + 0.06 * float(((tx + 135) / 15) % 3))

func _add_valdoria_disc(parent: Node3D, cx: float, cz: float, radius: float, y: float, material: Material, seg := 28) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.045
	cm.radial_segments = seg
	cm.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = material
	mi.position = Vector3(cx, y, cz)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _add_valdoria_ring(parent: Node3D, cx: float, cz: float, radius: float, width: float, y: float, material: Material, seg := 28) -> MeshInstance3D:
	var tm := TorusMesh.new()
	tm.inner_radius = radius - width
	tm.outer_radius = radius + width
	tm.rings = seg
	tm.ring_segments = 4
	var mi := MeshInstance3D.new()
	mi.mesh = tm
	mi.material_override = material
	mi.scale = Vector3(1.0, 0.22, 1.0)
	mi.position = Vector3(cx, y, cz)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

# Estatua de león guardián de piedra sobre pedestal (mira hacia +z local).
func _cn_statue_lion(parent: Node3D, x: float, z: float, rot_y := 0.0, s := 1.0) -> void:
	var n := Node3D.new()
	n.position = Vector3(x, floor_y(x, z), z)
	n.rotation.y = rot_y
	n.scale = Vector3(s, s, s)
	parent.add_child(n)
	var stone := tex_mat("stone", Color(0.80, 0.80, 0.76), 0.62, 0.9)
	var stone_pale := tex_mat("stone", Color(0.90, 0.89, 0.84), 0.66, 0.86)
	var stone_dark := tex_mat("stone", Color(0.56, 0.59, 0.61), 0.74, 0.92)
	var stone_mane := tex_mat("stone", Color(0.68, 0.69, 0.66), 0.72, 0.92)
	var dark := mat(Color("2a2d30"), 0.6)
	# Pedestal.
	add_box(n, Vector3(1.14, 0.22, 1.14), Vector3(0.0, 0.11, 0.0), Color.WHITE, 0.0, 0.9, stone_dark)
	add_box(n, Vector3(0.94, 0.78, 0.94), Vector3(0.0, 0.61, 0.0), Color.WHITE, 0.0, 0.9, stone)
	add_box(n, Vector3(1.08, 0.16, 1.08), Vector3(0.0, 1.08, 0.0), Color.WHITE, 0.0, 0.9, stone_pale)
	# León sentado.
	var ly := 1.16
	_cn_sphere(n, 0.34, 0.74, Vector3(0.0, ly + 0.30, -0.12), stone, Vector3(1.0, 0.82, 1.15))
	_cn_sphere(n, 0.30, 0.66, Vector3(0.0, ly + 0.60, 0.10), stone)
	for sx in [-1.0, 1.0]:
		add_box(n, Vector3(0.17, 0.60, 0.22), Vector3(sx * 0.19, ly + 0.30, 0.28), Color.WHITE, 0.0, 0.9, stone)
		add_box(n, Vector3(0.20, 0.13, 0.32), Vector3(sx * 0.19, ly + 0.065, 0.36), Color.WHITE, 0.0, 0.9, stone_pale)
		_cn_sphere(n, 0.12, 0.24, Vector3(sx * 0.27, ly + 1.02, 0.18), stone)
		_cn_sphere(n, 0.05, 0.10, Vector3(sx * 0.10, ly + 1.05, 0.48), dark)
		add_box(n, Vector3(0.13, 0.06, 0.10), Vector3(sx * 0.10, ly + 1.10, 0.44), Color.WHITE, 0.0, 0.9, stone_dark)
	_cn_sphere(n, 0.29, 0.56, Vector3(0.0, ly + 0.90, 0.14), stone_mane)
	_cn_sphere(n, 0.23, 0.44, Vector3(0.0, ly + 0.99, 0.28), stone)
	add_box(n, Vector3(0.24, 0.16, 0.20), Vector3(0.0, ly + 0.88, 0.46), Color.WHITE, 0.0, 0.9, stone_pale)
	_cn_sphere(n, 0.06, 0.11, Vector3(0.0, ly + 0.93, 0.55), dark)
	block_circle(x, z, 0.62 * s)

# Estatua de sabio con manto, sombrero cónico y bastón sobre pedestal con placa (mira hacia +z local).
func _cn_statue_sage(parent: Node3D, x: float, z: float, rot_y := 0.0, s := 1.0, title := "") -> void:
	var n := Node3D.new()
	n.position = Vector3(x, floor_y(x, z), z)
	n.rotation.y = rot_y
	n.scale = Vector3(s, s, s)
	parent.add_child(n)
	var stone := tex_mat("stone", Color(0.80, 0.80, 0.76), 0.62, 0.9)
	var stone_pale := tex_mat("stone", Color(0.90, 0.89, 0.84), 0.66, 0.86)
	var stone_dark := tex_mat("stone", Color(0.56, 0.59, 0.61), 0.74, 0.92)
	var figure := tex_mat("stone", Color(0.72, 0.74, 0.72), 0.58, 0.88)
	var gold := mat(Color("d9b56a"), 0.45)
	# Pedestal de tres cuerpos.
	add_box(n, Vector3(1.70, 0.24, 1.70), Vector3(0.0, 0.12, 0.0), Color.WHITE, 0.0, 0.9, stone_dark)
	add_box(n, Vector3(1.40, 1.00, 1.40), Vector3(0.0, 0.74, 0.0), Color.WHITE, 0.0, 0.9, stone)
	add_box(n, Vector3(1.58, 0.18, 1.58), Vector3(0.0, 1.33, 0.0), Color.WHITE, 0.0, 0.9, stone_pale)
	var sy := 1.42
	# Figura: túnica, torso, cabeza, barba, sombrero cónico y brazos.
	_cn_cyl(n, 0.27, 0.52, 1.60, Vector3(0.0, sy + 0.80, 0.0), figure, Vector3.ZERO, 14)
	_cn_cyl(n, 0.34, 0.30, 0.20, Vector3(0.0, sy + 1.56, 0.0), figure, Vector3.ZERO, 14)
	_cn_sphere(n, 0.22, 0.42, Vector3(0.0, sy + 2.00, 0.02), stone_pale)
	_cn_sphere(n, 0.15, 0.34, Vector3(0.0, sy + 1.84, 0.16), stone_pale)
	_cn_cyl(n, 0.02, 0.36, 0.36, Vector3(0.0, sy + 2.34, 0.02), figure, Vector3.ZERO, 12)
	_cn_cyl(n, 0.60, 0.60, 0.035, Vector3(0.0, sy + 2.17, 0.02), figure, Vector3.ZERO, 16)
	for sx in [-1.0, 1.0]:
		_cn_cyl(n, 0.10, 0.14, 1.08, Vector3(sx * 0.36, sy + 1.24, 0.18), figure, Vector3(0.35, 0.0, sx * 0.16), 10)
		_cn_sphere(n, 0.06, 0.11, Vector3(sx * 0.27, sy + 0.78, 0.36), stone_pale)
		_cn_sphere(n, 0.028, 0.05, Vector3(sx * 0.09, sy + 2.04, 0.23), stone_dark)
	# Bastón con remate dorado.
	_cn_cyl(n, 0.045, 0.055, 2.20, Vector3(0.64, sy + 1.10, 0.36), stone_dark, Vector3.ZERO, 8)
	_cn_sphere(n, 0.13, 0.25, Vector3(0.64, sy + 2.28, 0.36), gold)
	# Placa grabada en el pedestal (hacia +z).
	add_box(n, Vector3(0.94, 0.38, 0.07), Vector3(0.0, 0.86, 0.71), Color.WHITE, 0.0, 0.5, gold)
	if title != "":
		var lbl := Label3D.new()
		lbl.text = title
		lbl.font_size = 34
		lbl.pixel_size = 0.0038
		lbl.outline_size = 8
		lbl.modulate = Color("2a130f")
		lbl.outline_modulate = Color("ffe4a6")
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.position = Vector3(0.0, 0.86, 0.84)
		n.add_child(lbl)
	block_circle(x, z, 0.86 * s)

# Parques de Valdoria: Parque del Este (con monumento central), leones de la puerta,
# estatua del puente y franjas de pinos junto a las murallas.
func _build_valdoria_parks(root: Node3D) -> void:
	var p := Node3D.new()
	p.name = "Parques"
	root.add_child(p)
	var path := _valdoria_ground_material("dirt", Color(0.88, 0.82, 0.68), 0.55, 0.95)
	var paved := _valdoria_ground_material("cobble", Color(0.80, 0.80, 0.76), 0.42, 0.88)
	var edge := mat(Color("5a5d5e"), 0.9)
	# ---- Parque del Este: x 33,5..58,5, z 84..103,5 ----
	var pcx := 46.0
	var pcz := 93.7
	_add_valdoria_plane(p, 39.3, pcz, 7.4, 1.8, 0.040, path)
	_add_valdoria_plane(p, 52.7, pcz, 7.4, 1.8, 0.040, path)
	_add_valdoria_plane(p, pcx, 88.0, 1.8, 5.6, 0.041, path)
	_add_valdoria_plane(p, pcx, 99.6, 1.8, 5.6, 0.041, path)
	_add_valdoria_disc(p, pcx, pcz, 3.4, 0.048, paved)
	_add_valdoria_ring(p, pcx, pcz, 3.46, 0.16, 0.070, edge)
	# Monumento central a la fundadora.
	_cn_statue_sage(p, pcx, pcz, 0.0, 1.0, "Fundadora de Valdoria")
	# Leones guardianes en la entrada sur del parque y flanqueando la puerta norte.
	_cn_statue_lion(p, 43.7, 101.6, 0.0, 1.0)
	_cn_statue_lion(p, 48.3, 101.6, 0.0, 1.0)
	_cn_statue_lion(p, -7.5, 85.0, PI, 1.05)
	_cn_statue_lion(p, 7.5, 85.0, PI, 1.05)
	# Estatua del puente.
	_cn_statue_sage(p, 12.8, 151.4, 0.0, 0.85, "Tejedores de Valdoria")
	# Árboles del parque (pinos y frutales de flor).
	var park_trees := [[35.9, 86.2, "p"], [41.2, 86.4, "f"], [51.0, 86.4, "f"], [56.1, 86.0, "p"], [35.8, 91.8, "f"], [56.2, 91.6, "p"], [35.9, 100.0, "f"], [56.0, 99.8, "f"], [39.8, 100.9, "p"], [52.2, 100.9, "p"], [38.4, 90.9, "f"], [53.6, 90.9, "p"], [53.4, 96.7, "f"], [41.8, 98.9, "p"]]
	var fruit_cols := [Color("e8a2b4"), Color("f2c14e"), Color("f5f1e6"), Color("e89a2a")]
	var ti := 0
	for pt in park_trees:
		if str(pt[2]) == "p":
			add_deco_pine(p, float(pt[0]), float(pt[1]), 0.9 + 0.08 * float(ti % 3))
		else:
			add_orchard(p, float(pt[0]), float(pt[1]), fruit_cols[ti % fruit_cols.size()])
		ti += 1
	# Bancos, jardineras, flores y linternas del parque.
	add_bench(p, 43.7, 96.9, PI)
	add_bench(p, 48.2, 90.5, 0.0)
	add_bench(p, 38.8, 86.9, 0.0)
	add_planter(p, 39.4, 98.2, 2.0, 1.0)
	add_planter(p, 52.6, 88.6, 2.0, 1.0)
	for fc in [[37.4, 88.6], [54.6, 88.2], [37.2, 97.9], [54.6, 98.2], [43.8, 87.0], [49.6, 87.2], [42.0, 99.6]]:
		add_flower_cluster(p, float(fc[0]), float(fc[1]))
	for sl in [[44.2, 89.6], [47.8, 97.8], [36.6, 95.9], [55.2, 95.6]]:
		_cn_stone_lantern(p, float(sl[0]), float(sl[1]), true)
	# ---- Franjas verdes interiores junto a las murallas y la Calle Mayor ----
	var bi := 0
	for tx in [-31.0, -26.4, -21.8, -17.2, -12.6, 18.6, 23.2, 27.8, 32.4, 37.0, 41.6, 46.2, 50.8, 55.4, 60.0, 64.6, 69.2, 73.8]:
		add_deco_pine(p, tx, 81.3, 0.95 + 0.08 * float(bi % 3))
		bi += 1
	for tx in [32.0, 36.5, 41.0, 45.5, 50.0, 54.5, 59.0, 63.5, 68.0, 72.5, 77.0]:
		add_deco_pine(p, tx, 190.6, 0.95 + 0.08 * float(bi % 3))
		bi += 1
	for tz in [84.0, 90.0, 96.0, 102.0, 114.0, 120.0, 126.0, 131.0, 151.0, 156.0, 176.0, 182.0, 188.0]:
		add_deco_pine(p, -76.6, tz, 1.0)
	for tz in [84.0, 102.0, 114.0, 120.0, 126.0, 131.0, 151.0, 156.0, 188.0]:
		add_deco_pine(p, 76.6, tz, 1.0)

func _valdoria_forest_spot_ok(x: float, z: float, trees: Array) -> bool:
	if x < -75.5 or x > -29.4 or z < 171.4 or z > 189.4:
		return false
	if absf(x + 38.75) < 2.6:
		return false
	if absf(z - 178.0) < 2.5:
		return false
	if Vector2(x, z).distance_to(Vector2(-38.75, 178.0)) < 4.8:
		return false
	if Vector2(x, z).distance_to(Vector2(-62.5, 178.0)) < 4.6:
		return false
	if Vector2(x, z).distance_to(Vector2(-53.0, 183.4)) < 3.0:
		return false
	for bn in [Vector2(-35.4, 177.6), Vector2(-43.2, 180.9), Vector2(-57.7, 180.4)]:
		if Vector2(x, z).distance_to(bn) < 2.0:
			return false
	var places_v: Dictionary = Neighbors.places()
	for pid in places_v.keys():
		var pp: Vector2 = Neighbors._vec(places_v[pid].get("pos", []))
		if Vector2(x, z).distance_to(pp) < 3.0:
			return false
	for t in trees:
		if Vector2(x, z).distance_to(t) < 2.6:
			return false
	return true

# Bosque del suroeste: avenida desde la Calle del Sur, plazoletas del huerto y la parcela,
# estatua del guardián, bancos, rocas, flores y 54 árboles entre pinos y frutales.
func _build_valdoria_forest(root: Node3D) -> void:
	var f := Node3D.new()
	f.name = "BosqueSuroeste"
	root.add_child(f)
	var dirt := _valdoria_ground_material("dirt", Color(0.80, 0.72, 0.56), 0.5, 0.98)
	var paved := _valdoria_ground_material("cobble", Color(0.76, 0.75, 0.70), 0.45, 0.9)
	_add_valdoria_plane(f, -38.75, 179.6, 2.3, 21.2, 0.036, dirt)
	_add_valdoria_plane(f, -50.7, 178.0, 18.6, 2.0, 0.038, dirt)
	_add_valdoria_plane(f, -65.6, 178.0, 4.8, 2.0, 0.038, dirt)
	_add_valdoria_plane(f, -38.75, 178.0, 5.4, 5.4, 0.042, paved)
	_add_valdoria_plane(f, -62.5, 178.0, 5.0, 5.0, 0.042, paved)
	_cn_statue_sage(f, -53.0, 183.4, PI, 0.9, "Guardián del bosque")
	add_bench(f, -35.4, 177.6, -PI * 0.5)
	add_bench(f, -43.2, 180.9, 0.0)
	add_bench(f, -57.7, 180.4, 0.0)
	var trees: Array = []
	var placed_n := 0
	var tries := 0
	var fruit_cols := [Color("e89a2a"), Color("c8362e"), Color("f2b6c8"), Color("f5f1e6")]
	while placed_n < 54 and tries < 1600:
		tries += 1
		var tx := rng.randf_range(-75.5, -29.4)
		var tz := rng.randf_range(171.4, 189.4)
		if not _valdoria_forest_spot_ok(tx, tz, trees):
			continue
		trees.append(Vector2(tx, tz))
		if placed_n % 3 == 0:
			add_orchard(f, tx, tz, fruit_cols[placed_n % fruit_cols.size()])
		else:
			add_deco_pine(f, tx, tz, rng.randf_range(0.95, 1.5))
		placed_n += 1
	for i in 22:
		tries = 0
		while tries < 80:
			tries += 1
			var fx := rng.randf_range(-74.0, -30.5)
			var fz := rng.randf_range(172.5, 188.5)
			if absf(fx + 38.75) < 1.7 or absf(fz - 178.0) < 1.5:
				continue
			if Vector2(fx, fz).distance_to(Vector2(-53.0, 183.4)) < 1.9:
				continue
			var ok := true
			for t in trees:
				if Vector2(fx, fz).distance_to(t) < 1.15:
					ok = false
					break
			if not ok:
				continue
			add_flower_cluster(f, fx, fz)
			break
	for i in 14:
		tries = 0
		while tries < 80:
			tries += 1
			var rx := rng.randf_range(-74.0, -30.5)
			var rz := rng.randf_range(172.5, 188.5)
			if absf(rx + 38.75) < 1.9 or absf(rz - 178.0) < 1.7:
				continue
			if Vector2(rx, rz).distance_to(Vector2(-53.0, 183.4)) < 2.1:
				continue
			var ok2 := true
			for t in trees:
				if Vector2(rx, rz).distance_to(t) < 1.5:
					ok2 = false
					break
			if not ok2:
				continue
			add_deco_rock(f, rx, rz, rng.randf_range(0.6, 1.0))
			break

func _valdoria_wild_pine(parent: Node3D, x: float, z: float, s: float, tone := 0.0) -> void:
	var n := Node3D.new()
	n.position = Vector3(x, -0.05, z)
	parent.add_child(n)
	add_cyl(n, 0.16 * s, 0.24 * s, 1.5 * s, Vector3(0.0, 0.75 * s, 0.0), Color("5a4030"), Vector3.ZERO, 0.95)
	var c := Color("2f6b3f").lerp(Color("4f8a4e"), clampf(tone, 0.0, 1.0))
	add_cyl(n, 0.0, 1.25 * s, 2.0 * s, Vector3(0.0, 2.2 * s, 0.0), c, Vector3.ZERO, 1.0)
	add_cyl(n, 0.0, 0.92 * s, 1.7 * s, Vector3(0.0, 3.25 * s, 0.0), c.lightened(0.08), Vector3.ZERO, 1.0)
	add_cyl(n, 0.0, 0.58 * s, 1.3 * s, Vector3(0.0, 4.2 * s, 0.0), c.lightened(0.16), Vector3.ZERO, 1.0)

func _valdoria_wild_hill(parent: Node3D, x: float, z: float, r: float, h: float, material: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 26
	mesh.rings = 12
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = Vector3(x, -h * 0.22, z)
	mi.scale = Vector3(r, h, r * 0.82)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

# Paisaje exterior de Valdoria: llanuras, campos, río prolongado, colinas, montañas y
# bosques alrededor de la muralla para que nunca se vea vacío al acabar la ciudad.
# Todo se coloca a partir del rectángulo de la ciudad (Neighbors.city_rect()).
func _build_valdoria_surroundings(root: Node3D) -> void:
	var sur := Node3D.new()
	sur.name = "AlrededoresValdoria"
	root.add_child(sur)
	var cr: Rect2 = Neighbors.city_rect()
	if cr.size.x <= 0.0 or cr.size.y <= 0.0:
		return
	var cx: float = cr.get_center().x
	var cz: float = cr.get_center().y
	var grass_far := _valdoria_ground_material("grass", Color(0.68, 0.84, 0.68), 0.12, 0.97)
	var field := _valdoria_ground_material("dirt", Color(0.88, 0.80, 0.58), 0.22, 0.96)
	var field_green := _valdoria_ground_material("grass", Color(0.80, 0.90, 0.58), 0.24, 0.96)
	# Llanura de fondo muy amplia (cubre todo el horizonte alrededor de la ciudad).
	_add_valdoria_plane(sur, cx, cz, cr.size.x + 920.0, cr.size.y + 720.0, -0.06, grass_far)
	# Campos de cultivo alrededor de la ciudad.
	var plots := [
		[cr.position.x - 62.0, 112.0, 48.0, 30.0, field],
		[cr.position.x - 70.0, 200.0, 46.0, 38.0, field_green],
		[cr.end.x + 60.0, 112.0, 44.0, 30.0, field],
		[cr.end.x + 68.0, 196.0, 50.0, 36.0, field_green],
		[cx - 95.0, cr.position.y - 45.0, 50.0, 24.0, field],
		[cx + 70.0, cr.position.y - 48.0, 52.0, 26.0, field_green],
		[cx + 150.0, cr.end.y + 52.0, 44.0, 22.0, field_green],
		[cx - 140.0, cr.end.y + 55.0, 46.0, 24.0, field],
	]
	for pc in plots:
		_add_valdoria_plane(sur, float(pc[0]), float(pc[1]), float(pc[2]), float(pc[3]), -0.03, pc[4])
	# El río de Valdoria sigue más allá de las murallas (este y oeste).
	if water_mat != null:
		for sx in [-1.0, 1.0]:
			var wx: float = cr.position.x - 125.0 if sx < 0.0 else cr.end.x + 125.0
			_add_valdoria_plane(sur, wx, 140.5, 250.0, 10.0, 0.008, water_mat)
	var bank_stone := tex_mat("stone", Color(0.74, 0.76, 0.76), 0.65, 0.92)
	for bz in [135.35, 145.65]:
		for sx in [-1.0, 1.0]:
			var bx0: float = cr.end.x if sx > 0.0 else cr.position.x - 250.0
			var bx1: float = cr.end.x + 250.0 if sx > 0.0 else cr.position.x
			add_box(sur, Vector3(bx1 - bx0, 0.34, 0.5), Vector3((bx0 + bx1) * 0.5, 0.12, bz), Color.WHITE, 0.0, 0.9, bank_stone)
	# Colinas verdes y montañas lejanas alrededor de la ciudad.
	var hill_a := mat(Color("6f9a6a"), 1.0)
	var hill_b := mat(Color("7fa878"), 1.0)
	var half_w: float = cr.size.x * 0.5
	var hills := [
		[cx - half_w - 115.0, 112.0, 54.0, 20.0, hill_a],
		[cx - half_w - 122.0, cr.end.y - 60.0, 58.0, 24.0, hill_b],
		[cx + half_w + 110.0, 115.0, 52.0, 19.0, hill_b],
		[cx + half_w + 116.0, cr.end.y - 78.0, 56.0, 22.0, hill_a],
		[cx - 90.0, cr.end.y + 105.0, 72.0, 32.0, hill_a],
		[cx + 95.0, cr.end.y + 115.0, 78.0, 35.0, hill_b],
		[cx - 10.0, cr.position.y - 103.0, 60.0, 24.0, hill_a],
		[cx + 140.0, cr.position.y - 105.0, 55.0, 22.0, hill_b],
	]
	for hl in hills:
		_valdoria_wild_hill(sur, float(hl[0]), float(hl[1]), float(hl[2]), float(hl[3]), hl[4])
	var mountain_mat := mat(Color("7d8aa0"), 0.96)
	var snow_far := mat(Color("e8eef5"), 0.9)
	var mountains := [
		[cr.position.x - 250.0, cr.end.y + 95.0, 85.0, 115.0],
		[cx - 120.0, cr.end.y + 145.0, 95.0, 128.0],
		[cx + 95.0, cr.end.y + 150.0, 90.0, 122.0],
		[cr.end.x + 260.0, cr.end.y + 100.0, 88.0, 118.0],
		[cr.position.x - 240.0, 200.0, 82.0, 105.0],
		[cr.end.x + 245.0, 205.0, 84.0, 108.0],
		[cr.position.x - 280.0, 20.0, 70.0, 82.0],
		[cr.end.x + 290.0, 10.0, 72.0, 86.0],
	]
	for mm in mountains:
		var mt := Node3D.new()
		mt.position = Vector3(float(mm[0]), 0.0, float(mm[1]))
		sur.add_child(mt)
		add_cyl(mt, float(mm[2]) * 0.05, float(mm[2]), float(mm[3]), Vector3(0.0, float(mm[3]) * 0.5, 0.0), Color.WHITE, Vector3.ZERO, 0.96).material_override = mountain_mat
		add_cyl(mt, float(mm[2]) * 0.05, float(mm[2]) * 0.32, float(mm[3]) * 0.34, Vector3(0.0, float(mm[3]) * 0.83, 0.0), Color.WHITE, Vector3.ZERO, 0.9).material_override = snow_far
	# Corona de pinos alrededor de la ciudad (fuera de las murallas).
	var out_pts: Array = []
	var trees_n := 0
	var tries := 0
	while trees_n < 150 and tries < 3200:
		tries += 1
		var side := rng.randi() % 4
		var x := 0.0
		var z := 0.0
		if side == 0:
			x = rng.randf_range(cr.position.x - 140.0, cr.position.x - 28.0)
			z = rng.randf_range(cr.position.y - 20.0, cr.end.y + 20.0)
		elif side == 1:
			x = rng.randf_range(cr.end.x + 28.0, cr.end.x + 140.0)
			z = rng.randf_range(cr.position.y - 20.0, cr.end.y + 20.0)
		elif side == 2:
			x = rng.randf_range(cr.position.x - 120.0, cr.end.x + 120.0)
			z = rng.randf_range(cr.end.y + 28.0, cr.end.y + 130.0)
		else:
			x = rng.randf_range(cr.position.x - 165.0, cr.end.x + 165.0)
			z = rng.randf_range(cr.position.y - 52.0, cr.position.y - 27.0)
			if absf(x) < 40.0:
				continue
		if absf(z - 140.5) < 8.0:
			continue
		var blocked_pt := false
		for po in out_pts:
			if Vector2(x, z).distance_to(po) < 4.2:
				blocked_pt = true
				break
		if blocked_pt:
			continue
		for pc in plots:
			var px: float = float(pc[0])
			var pz: float = float(pc[1])
			var pw: float = float(pc[2]) * 0.5 + 2.5
			var pd: float = float(pc[3]) * 0.5 + 2.5
			if x > px - pw and x < px + pw and z > pz - pd and z < pz + pd:
				blocked_pt = true
				break
		if blocked_pt:
			continue
		for hl in hills:
			var hx: float = float(hl[0])
			var hz: float = float(hl[1])
			var hr: float = float(hl[2])
			var hrz: float = hr * 0.82
			if ((x - hx) / hr) * ((x - hx) / hr) + ((z - hz) / hrz) * ((z - hz) / hrz) < 1.12:
				blocked_pt = true
				break
		if blocked_pt:
			continue
		for mm in mountains:
			if Vector2(x, z).distance_to(Vector2(float(mm[0]), float(mm[1]))) < float(mm[2]) * 0.7:
				blocked_pt = true
				break
		if blocked_pt:
			continue
		out_pts.append(Vector2(x, z))
		_valdoria_wild_pine(sur, x, z, rng.randf_range(0.95, 1.75), rng.randf())
		trees_n += 1
