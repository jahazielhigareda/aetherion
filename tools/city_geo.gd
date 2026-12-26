extends RefCounted
# Acumulador de geometria en mallas fusionadas por categoria (Fase B de Valdoria rehecha).
# Cada Geo guarda triangulos con posicion, normal y color de vertice. Sin UV ni texturas.

const CATS := ["muro", "piedra", "madera", "teja", "hoja", "emisiva", "celosia", "farol", "agua"]
const OPAQUE_CATS := ["muro", "piedra", "madera", "teja", "hoja", "celosia"]
# Codigo de categoria por superficie (va en el alfa del color de vertice; lo lee city_detail.gdshader).
const CAT_CODE := {"muro": 1, "piedra": 2, "madera": 3, "teja": 4, "hoja": 5, "celosia": 6, "emisiva": 7, "farol": 8, "agua": 9}
const DETAIL_SHADER := "res://shaders/city_detail.gdshader"

class Geo:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()

	func is_empty() -> bool:
		return v.is_empty()

	func tri_count() -> int:
		return v.size() / 3

	# a, b, c en sentido horario visto desde fuera. Normal = (c - a) x (b - a).
	func add_tri(a: Vector3, b: Vector3, c_: Vector3, col: Color, xf := Transform3D.IDENTITY) -> void:
		var pa: Vector3 = xf * a
		var pb: Vector3 = xf * b
		var pc: Vector3 = xf * c_
		var nrm: Vector3 = (pc - pa).cross(pb - pa)
		if nrm.length_squared() < 1e-14:
			return
		nrm = nrm.normalized()
		v.append(pa); v.append(pb); v.append(pc)
		n.append(nrm); n.append(nrm); n.append(nrm)
		c.append(col); c.append(col); c.append(col)

	func add_quad(a: Vector3, b: Vector3, c_: Vector3, d: Vector3, col: Color, xf := Transform3D.IDENTITY) -> void:
		var pa: Vector3 = xf * a
		var pb: Vector3 = xf * b
		var pc: Vector3 = xf * c_
		var pd: Vector3 = xf * d
		var nrm: Vector3 = (pc - pa).cross(pb - pa)
		if nrm.length_squared() < 1e-14:
			nrm = (pd - pa).cross(pc - pa)
		if nrm.length_squared() < 1e-14:
			return
		nrm = nrm.normalized()
		v.append(pa); v.append(pb); v.append(pc)
		v.append(pa); v.append(pc); v.append(pd)
		for i in 6:
			n.append(nrm)
			c.append(col)

	# Quad con orientacion automatica: la normal debe alejarse de ref (punto interior).
	func add_quad_out(a: Vector3, b: Vector3, c_: Vector3, d: Vector3, col: Color, ref: Vector3, xf := Transform3D.IDENTITY) -> void:
		var nrm: Vector3 = (c_ - a).cross(b - a)
		var center: Vector3 = (a + b + c_ + d) * 0.25
		if nrm.dot(center - ref) >= 0.0:
			add_quad(a, b, c_, d, col, xf)
		else:
			add_quad(a, d, c_, b, col, xf)

	func add_tri_out(a: Vector3, b: Vector3, c_: Vector3, col: Color, ref: Vector3, xf := Transform3D.IDENTITY) -> void:
		var nrm: Vector3 = (c_ - a).cross(b - a)
		var center: Vector3 = (a + b + c_) / 3.0
		if nrm.dot(center - ref) >= 0.0:
			add_tri(a, b, c_, col, xf)
		else:
			add_tri(a, c_, b, col, xf)

	func add_box(center: Vector3, size: Vector3, col: Color, rot := Vector3.ZERO, xf := Transform3D.IDENTITY) -> void:
		var hx: float = size.x * 0.5
		var hy: float = size.y * 0.5
		var hz: float = size.z * 0.5
		var local := Transform3D(Basis.from_euler(rot), center)
		if xf != Transform3D.IDENTITY:
			local = xf * local
		# +Z
		add_quad(Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz), col, local)
		# -Z
		add_quad(Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz), Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), col, local)
		# +X
		add_quad(Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), col, local)
		# -X
		add_quad(Vector3(-hx, hy, -hz), Vector3(-hx, hy, hz), Vector3(-hx, -hy, hz), Vector3(-hx, -hy, -hz), col, local)
		# +Y
		add_quad(Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz), col, local)
		# -Y
		add_quad(Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), col, local)

	func add_box_minmax(mn: Vector3, mx: Vector3, col: Color, xf := Transform3D.IDENTITY) -> void:
		add_box((mn + mx) * 0.5, mx - mn, col, Vector3.ZERO, xf)

	func add_cyl(center: Vector3, radius: float, height: float, seg: int, col: Color, xf := Transform3D.IDENTITY) -> void:
		var hy: float = height * 0.5
		var local := xf * Transform3D(Basis.IDENTITY, center)
		for i in seg:
			var a0: float = TAU * float(i) / float(seg)
			var a1: float = TAU * float(i + 1) / float(seg)
			var b0 := Vector3(cos(a0) * radius, -hy, sin(a0) * radius)
			var b1 := Vector3(cos(a1) * radius, -hy, sin(a1) * radius)
			var t0 := Vector3(b0.x, hy, b0.z)
			var t1 := Vector3(b1.x, hy, b1.z)
			add_quad_out(b0, b1, t1, t0, col, Vector3.ZERO, local)
			add_tri_out(t0, t1, Vector3(0.0, hy, 0.0), col, Vector3(0.0, -hy, 0.0), local)
			add_tri_out(b0, b1, Vector3(0.0, -hy, 0.0), col, Vector3(0.0, hy, 0.0), local)


static func hexcol(s: String) -> Color:
	return Color(s)


# Material con city_detail.gdshader: textura triplanar + moteado sobre el color de vertice.
static func _detail_material(shader: Shader, textures: Dictionary, res_name: String, forced: int, rough: float, metallic: float, spec: float, sat := 1.12, em_energy := 0.0, em_col := Vector3(0.0, 0.0, 0.0)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = res_name
	m.shader = shader
	m.set_shader_parameter("forced_category", forced)
	m.set_shader_parameter("roughness_base", rough)
	m.set_shader_parameter("metallic_base", metallic)
	m.set_shader_parameter("specular_base", spec)
	m.set_shader_parameter("emission_energy", em_energy)
	m.set_shader_parameter("emission_color", em_col)
	m.set_shader_parameter("saturation", sat)
	m.set_shader_parameter("detail", 1.0)
	m.set_shader_parameter("mottle", 1.0)
	for k in textures:
		m.set_shader_parameter(k, textures[k])
	return m


static func make_materials() -> Dictionary:
	var out := {}
	var shader: Shader = load(DETAIL_SHADER)
	var textures := {
		"tex_plaster": load("res://assets/tex/plaster.png"),
		"tex_stone": load("res://assets/tex/stone.png"),
		"tex_cobble": load("res://assets/tex/cobble.png"),
		"tex_roof": load("res://assets/tex/roof.png"),
		"tex_wood": load("res://assets/tex/wood.png"),
	}
	out["muro"] = _detail_material(shader, textures, "CiudadMuro", 1, 0.92, 0.0, 0.22)
	out["piedra"] = _detail_material(shader, textures, "CiudadPiedra", 2, 0.88, 0.0, 0.25)
	out["madera"] = _detail_material(shader, textures, "CiudadMadera", 3, 0.70, 0.0, 0.30)
	out["teja"] = _detail_material(shader, textures, "CiudadTeja", 4, 0.58, 0.08, 0.45)
	out["hoja"] = _detail_material(shader, textures, "CiudadHoja", 5, 0.85, 0.0, 0.10, 1.06)
	out["emisiva"] = _detail_material(shader, textures, "CiudadCelosiaEmisiva", 7, 0.35, 0.0, 0.30, 1.0, 1.15, Vector3(1.0, 0.77, 0.42))
	out["celosia"] = _detail_material(shader, textures, "CiudadCelosia", 6, 0.82, 0.0, 0.18, 1.0)
	out["farol"] = _detail_material(shader, textures, "CiudadFarolillo", 8, 0.45, 0.0, 0.30, 1.0, 1.5, Vector3(1.0, 0.35, 0.23))
	out["opaca"] = _detail_material(shader, textures, "CiudadOpaca", 0, 0.86, 0.0, 0.22, 1.12)
	var agua := StandardMaterial3D.new()
	agua.resource_name = "CiudadAgua"
	agua.albedo_color = Color(0.20, 0.36, 0.43, 0.82)
	agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	agua.roughness = 0.08
	agua.metallic = 0.25
	agua.metallic_specular = 0.7
	agua.cull_mode = BaseMaterial3D.CULL_DISABLED
	out["agua"] = agua
	return out


static func new_geo_set() -> Dictionary:
	var g := {}
	for cat in CATS:
		g[cat] = Geo.new()
	return g


# Copia los colores con el codigo de categoria en el alfa (el shader lo lee como int).
static func _coded_colors(c: PackedColorArray, code: int) -> PackedColorArray:
	var out := PackedColorArray()
	out.resize(c.size())
	var a := float(code) / 10.0
	for i in c.size():
		var col := c[i]
		out[i] = Color(col.r, col.g, col.b, a)
	return out


static func _add_geo_surface(mesh: ArrayMesh, g: Geo, mat: Material, code: int) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = g.v
	arrays[Mesh.ARRAY_NORMAL] = g.n
	arrays[Mesh.ARRAY_COLOR] = _coded_colors(g.c, code)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)


# Construye una ArrayMesh con una superficie por categoria no vacia.
# merge_opaque = true fusiona las categorias opacas en una sola superficie ("opaca").
static func build_mesh(geos: Dictionary, mats: Dictionary, merge_opaque := false) -> ArrayMesh:
	var mesh: ArrayMesh = null
	if merge_opaque:
		var comb := Geo.new()
		for cat0 in OPAQUE_CATS:
			if geos.has(cat0) and not geos[cat0].is_empty():
				var g0: Geo = geos[cat0]
				comb.v.append_array(g0.v)
				comb.n.append_array(g0.n)
				comb.c.append_array(_coded_colors(g0.c, int(CAT_CODE.get(cat0, 1))))
		if not comb.is_empty():
			mesh = ArrayMesh.new()
			_add_geo_surface(mesh, comb, mats["opaca"], int(CAT_CODE["muro"]))
		for cat1 in ["emisiva", "farol", "agua"]:
			if geos.has(cat1) and not geos[cat1].is_empty():
				if mesh == null:
					mesh = ArrayMesh.new()
				_add_geo_surface(mesh, geos[cat1], mats[cat1], int(CAT_CODE.get(cat1, 7)))
		return mesh
	for cat in CATS:
		if not geos.has(cat):
			continue
		var g: Geo = geos[cat]
		if g.is_empty():
			continue
		if mesh == null:
			mesh = ArrayMesh.new()
		_add_geo_surface(mesh, g, mats[cat], int(CAT_CODE.get(cat, 1)))
	return mesh


static func geo_tris(geos: Dictionary) -> Dictionary:
	var out := {}
	for cat in CATS:
		if geos.has(cat) and not geos[cat].is_empty():
			out[cat] = geos[cat].tri_count()
	return out
