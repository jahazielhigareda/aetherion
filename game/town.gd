extends Node3D
## Mejoras visuales del mapa: texturas y colores, detalle de casas, puestos y props,
## estanque con agua animada, aldeanos, animales y particulas ambientales.

const GameData = preload("res://game_data.gd")

const POND_CENTER := Vector2(6.0, 47.5)
const POND_RX := 4.6
const POND_RZ := 3.4
const DOCK_RECT := Rect2(0.62, 47.12, 2.5, 1.16)
const DOCK_Y := 0.275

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

func setup(p_world: Dictionary, p_geometry: Node3D, p_life) -> void:
	world = p_world
	geometry = p_geometry
	life = p_life
	rng.seed = 20261222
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
		var nm := String(s.get("name", ""))
		if FACES.has(nm):
			build_building_details(root, s, FACES[nm], nm)

func build_building_details(root: Node3D, s: Dictionary, face: String, nm: String) -> void:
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
	for b in blockers:
		if b.has("c"):
			if Vector2(x, z).distance_squared_to(b["c"]) < float(b["r"]) * float(b["r"]):
				return true
		else:
			var c: Vector2 = b["r2"]
			var h: Vector2 = b["h"]
			if absf(x - c.x) < h.x and absf(z - c.y) < h.y:
				return true
	return false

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
	var defs: Dictionary = GameData.npcs()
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
