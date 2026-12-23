extends Node
# Gestor de efectos pixelfx (autoload `FxManager`).
# Lee la tabla `fx` de data.json: cada efecto tiene archivo (JSON de la hoja), escala
# (metros por píxel de hoja en el mundo), ajuste de altura, mezcla ("add" para luz
# aditiva sin iluminación del entorno, "mix" normal), duración de reproducción y,
# opcionalmente, espacio ("billboard" de cara a la cámara o "floor" plano en el
# suelo), "top" (ignorar profundidad), "loop" y "screen_scale" (píxeles de pantalla
# por píxel de hoja).
# Los efectos son locales: cada cliente los reproduce a partir de eventos ya
# sincronizados; no hay RPC. Las instancias se reutilizan desde una reserva.

const GameData = preload("res://game_data.gd")
const FxSheet = preload("res://fx_sheet.gd")

const MAX_POOL := 48
const MAX_ACTIVE := 96
const FLOOR_LIFT := 0.02
const DEFAULT_SCALE := 0.03

var config: Dictionary = {}
var sheets: Dictionary = {}        # id -> FxSheet o null (archivo ausente/cacheado)
var missing: Array = []            # ids sin hoja válida
var created3d := 0
var created2d := 0

var _world_root: Node3D = null
var _screen_layer: CanvasLayer = null
var _free3d: Array = []
var _free2d: Array = []
var _active3d: Array = []          # [{node, id, sheet, t, dur, loop, frame, target, offset, scale, height, space}]
var _active2d: Array = []          # [{node, id, sheet, t, dur, loop, frame}]
var _mats3d: Dictionary = {}       # "imagen|billboard|top" -> StandardMaterial3D aditivo
var _mat2d_add: CanvasItemMaterial = null
var _booted := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_boot()

func _boot() -> void:
	if _booted:
		return
	_booted = true
	_ensure_roots()
	reload()

func _ensure_roots() -> void:
	if _world_root == null:
		_world_root = Node3D.new()
		_world_root.name = "WorldFx"
		add_child(_world_root)
	if _screen_layer == null:
		_screen_layer = CanvasLayer.new()
		_screen_layer.name = "ScreenFx"
		_screen_layer.layer = 30
		add_child(_screen_layer)

# Relee la tabla `fx` de data.json y limpia la caché de hojas y materiales.
func reload() -> void:
	_boot()
	var c = GameData.fx()
	config = c if c is Dictionary else {}
	sheets.clear()
	missing.clear()
	_mats3d.clear()

func effect_ids() -> Array:
	_boot()
	return config.keys()

func effect_config(effect_id: String) -> Dictionary:
	_boot()
	var e = config.get(effect_id)
	return e if e is Dictionary else {}

# Hoja cargada (con caché). null si el efecto no está configurado o falta su archivo.
func sheet_for(effect_id: String) -> FxSheet:
	_boot()
	if sheets.has(effect_id):
		var cached = sheets[effect_id]
		if cached is FxSheet:
			return cached
		return null
	var entry := effect_config(effect_id)
	var file := str(entry.get("file", ""))
	var sh: FxSheet = null
	if file != "":
		var loaded := FxSheet.new()
		if loaded.load_json(file):
			sh = loaded
	if sh == null:
		if not missing.has(effect_id):
			missing.append(effect_id)
		sheets[effect_id] = null
		return null
	sheets[effect_id] = sh
	return sh

func playback_duration(effect_id: String, opts: Dictionary = {}) -> float:
	var sh := sheet_for(effect_id)
	if sh == null:
		return 0.0
	var r := _resolve(effect_id, sh, opts)
	return float(r["duration"])

# Une la configuración de data.json con las opciones de la llamada.
func _resolve(effect_id: String, sh: FxSheet, opts: Dictionary) -> Dictionary:
	var entry := effect_config(effect_id)
	var scale := float(opts.get("scale", entry.get("scale", DEFAULT_SCALE)))
	if scale <= 0.0:
		scale = DEFAULT_SCALE
	var height := float(opts.get("height", entry.get("height", 0.0)))
	var blend := str(opts.get("blend", entry.get("blend", "mix"))).to_lower()
	if blend != "add":
		blend = "mix"
	var space := str(opts.get("space", entry.get("space", "billboard"))).to_lower()
	if space != "floor":
		space = "billboard"
	var top := bool(opts.get("top", entry.get("top", space == "floor")))
	var loop := sh.loop
	if entry.has("loop"):
		loop = bool(entry["loop"])
	if opts.has("loop"):
		loop = bool(opts["loop"])
	var dur := float(opts.get("duration", entry.get("duration", 0.0)))
	if dur <= 0.0:
		dur = sh.total_duration
	if dur <= 0.0:
		dur = 0.1
	var screen_scale := float(opts.get("scale", entry.get("screen_scale", 1.0)))
	if screen_scale <= 0.0:
		screen_scale = 1.0
	return {"scale": scale, "height": height, "blend": blend, "space": space, "top": top, "loop": loop, "duration": dur, "screen_scale": screen_scale}

# --- Reproducción en el mundo 3D ---

# Efecto en un punto del mundo (el pivote de la hoja cae en world_pos + altura).
func play_at(effect_id: String, world_pos: Vector3, opts: Dictionary = {}) -> Node3D:
	return _spawn3d(effect_id, world_pos, null, Vector3.ZERO, opts)

# Efecto pegado a un nodo (lo sigue mientras exista; si se elimina, termina en el último punto).
func play_on(effect_id: String, target: Node3D, opts: Dictionary = {}) -> Node3D:
	if target == null or not is_instance_valid(target):
		return null
	var off := Vector3.ZERO
	var o = opts.get("offset")
	if o is Vector3:
		off = o
	var base: Vector3 = target.global_position if target.is_inside_tree() else target.position
	return _spawn3d(effect_id, base, target, off, opts)

func _spawn3d(effect_id: String, anchor: Vector3, target: Node3D, offset: Vector3, opts: Dictionary) -> Node3D:
	var sh := sheet_for(effect_id)
	if sh == null:
		return null
	if _active3d.size() >= MAX_ACTIVE:
		_release3d(0)
	var r := _resolve(effect_id, sh, opts)
	var ps: float = float(r["scale"])
	var height: float = float(r["height"])
	var blend: String = str(r["blend"])
	var space: String = str(r["space"])
	var top: bool = bool(r["top"])
	var node := _acquire3d()
	node.texture = sh.texture
	node.hframes = sh.columns
	node.vframes = sh.rows
	node.frame = 0
	node.pixel_size = ps
	node.centered = true
	node.flip_h = false
	node.flip_v = false
	node.shaded = false
	node.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	node.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.render_priority = 12
	node.double_sided = true
	node.no_depth_test = top
	if space == "floor":
		node.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		node.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	else:
		node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		node.rotation = Vector3.ZERO
	if blend == "add":
		node.material_override = _material3d(sh, space == "billboard", top)
	else:
		node.material_override = null
	node.visible = true
	node.modulate = Color.WHITE
	var center := _center3d(sh, anchor + offset, ps, height, space)
	node.position = center
	_active3d.append({
		"node": node, "id": effect_id, "sheet": sh, "t": 0.0, "dur": float(r["duration"]),
		"loop": bool(r["loop"]), "frame": 0, "target": target, "offset": offset,
		"scale": ps, "height": height, "space": space,
	})
	return node

# Centro del sprite para que el pivote de la hoja caiga en `base`.
func _center3d(sh: FxSheet, base: Vector3, ps: float, height: float, space: String) -> Vector3:
	var fw := float(sh.frame_size.x)
	var fh := float(sh.frame_size.y)
	var dx := (fw * 0.5 - sh.pivot.x) * ps
	var dy := (sh.pivot.y - fh * 0.5) * ps
	if space == "floor":
		return Vector3(base.x + dx, base.y + height + FLOOR_LIFT, base.z + dy)
	return Vector3(base.x + dx, base.y + height + dy, base.z)

# Material aditivo sin iluminación del entorno (unshaded), billboard o plano, filtro NEAREST.
func _material3d(sh: FxSheet, billboard: bool, top: bool) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [sh.image_path, str(billboard), str(top)]
	if _mats3d.has(key):
		return _mats3d[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = sh.texture
	m.albedo_color = Color.WHITE
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	m.billboard_keep_scale = true
	m.no_depth_test = top
	m.render_priority = 12
	_mats3d[key] = m
	return m

# --- Reproducción en pantalla (2D) ---

# Efecto en pantalla en coordenadas de píxel de la interfaz (pivote en screen_pos).
func play_screen(effect_id: String, screen_pos: Vector2, opts: Dictionary = {}) -> Node2D:
	var sh := sheet_for(effect_id)
	if sh == null:
		return null
	if _active2d.size() >= MAX_ACTIVE:
		_release2d(0)
	var r := _resolve(effect_id, sh, opts)
	var sc: float = float(r["screen_scale"])
	var blend: String = str(r["blend"])
	var node := _acquire2d()
	node.texture = sh.texture
	node.centered = false
	node.region_enabled = true
	node.region_rect = sh.frame_rect(0)
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.scale = Vector2(sc, sc)
	node.modulate = Color.WHITE
	node.position = screen_pos - sh.pivot * sc
	if blend == "add":
		node.material = _material2d_add()
	else:
		node.material = null
	node.visible = true
	_active2d.append({"node": node, "id": effect_id, "sheet": sh, "t": 0.0, "dur": float(r["duration"]), "loop": bool(r["loop"]), "frame": 0})
	return node

func _material2d_add() -> CanvasItemMaterial:
	if _mat2d_add == null:
		_mat2d_add = CanvasItemMaterial.new()
		_mat2d_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_mat2d_add.render_priority = 1
	return _mat2d_add

# --- Avance de fotogramas, seguimiento y reserva ---

func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	_tick3d(delta)
	_tick2d(delta)

func _tick3d(delta: float) -> void:
	var i := _active3d.size() - 1
	while i >= 0:
		var a: Dictionary = _active3d[i]
		var sh: FxSheet = a["sheet"]
		var node: Sprite3D = a["node"]
		var dur: float = float(a["dur"])
		var t: float = float(a["t"]) + delta
		a["t"] = t
		if not bool(a["loop"]) and t >= dur:
			_release3d(i)
			i -= 1
			continue
		var cyc := fposmod(t, dur) if bool(a["loop"]) else minf(t, dur)
		var idx := sh.frame_index_at((cyc / dur) * sh.total_duration)
		if idx != int(a["frame"]):
			a["frame"] = idx
			node.frame = idx
		var target = a["target"]
		if target != null:
			if is_instance_valid(target) and target is Node3D:
				var n3: Node3D = target
				var base: Vector3 = n3.global_position if n3.is_inside_tree() else n3.position
				var off: Vector3 = a["offset"]
				node.position = _center3d(sh, base + off, float(a["scale"]), float(a["height"]), str(a["space"]))
			else:
				a["target"] = null
		i -= 1

func _tick2d(delta: float) -> void:
	var i := _active2d.size() - 1
	while i >= 0:
		var a: Dictionary = _active2d[i]
		var sh: FxSheet = a["sheet"]
		var node: Sprite2D = a["node"]
		var dur: float = float(a["dur"])
		var t: float = float(a["t"]) + delta
		a["t"] = t
		if not bool(a["loop"]) and t >= dur:
			_release2d(i)
			i -= 1
			continue
		var cyc := fposmod(t, dur) if bool(a["loop"]) else minf(t, dur)
		var idx := sh.frame_index_at((cyc / dur) * sh.total_duration)
		if idx != int(a["frame"]):
			a["frame"] = idx
			node.region_rect = sh.frame_rect(idx)
		i -= 1

func _acquire3d() -> Sprite3D:
	_ensure_roots()
	if not _free3d.is_empty():
		var reused: Sprite3D = _free3d.pop_back()
		return reused
	var s := Sprite3D.new()
	s.name = "Fx3D"
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world_root.add_child(s)
	created3d += 1
	return s

func _acquire2d() -> Sprite2D:
	_ensure_roots()
	if not _free2d.is_empty():
		var reused: Sprite2D = _free2d.pop_back()
		return reused
	var s := Sprite2D.new()
	s.name = "Fx2D"
	_screen_layer.add_child(s)
	created2d += 1
	return s

func _release3d(index: int) -> void:
	if index < 0 or index >= _active3d.size():
		return
	var a: Dictionary = _active3d[index]
	_active3d.remove_at(index)
	var n = a["node"]
	if n != null and is_instance_valid(n):
		var s: Sprite3D = n
		s.visible = false
		s.material_override = null
		s.texture = null
		if _free3d.size() < MAX_POOL:
			_free3d.append(s)
		else:
			s.queue_free()

func _release2d(index: int) -> void:
	if index < 0 or index >= _active2d.size():
		return
	var a: Dictionary = _active2d[index]
	_active2d.remove_at(index)
	var n = a["node"]
	if n != null and is_instance_valid(n):
		var s: Sprite2D = n
		s.visible = false
		s.material = null
		s.texture = null
		if _free2d.size() < MAX_POOL:
			_free2d.append(s)
		else:
			s.queue_free()

# Detiene y devuelve a la reserva una instancia en reproducción. Devuelve true si la encontró.
func stop(handle) -> bool:
	if handle == null or not is_instance_valid(handle):
		return false
	for i in range(_active3d.size()):
		if _active3d[i]["node"] == handle:
			_release3d(i)
			return true
	for i in range(_active2d.size()):
		if _active2d[i]["node"] == handle:
			_release2d(i)
			return true
	return false

# Detiene todas las instancias (o solo las de un efecto). Devuelve cuántas detuvo.
func stop_all(effect_id: String = "") -> int:
	var n := 0
	var i := _active3d.size() - 1
	while i >= 0:
		if effect_id == "" or str(_active3d[i]["id"]) == effect_id:
			_release3d(i)
			n += 1
		i -= 1
	i = _active2d.size() - 1
	while i >= 0:
		if effect_id == "" or str(_active2d[i]["id"]) == effect_id:
			_release2d(i)
			n += 1
		i -= 1
	return n

# Detiene todo lo que esté en reproducción y vacía la reserva.
func clear() -> void:
	stop_all()
	for s in _free3d:
		if is_instance_valid(s):
			s.queue_free()
	_free3d.clear()
	for s in _free2d:
		if is_instance_valid(s):
			s.queue_free()
	_free2d.clear()

func active_count() -> int:
	return _active3d.size() + _active2d.size()

func active_ids() -> Array:
	var out: Array = []
	for a in _active3d:
		out.append(a["id"])
	for a in _active2d:
		out.append(a["id"])
	return out

func stats() -> Dictionary:
	return {
		"created3d": created3d, "created2d": created2d,
		"active3d": _active3d.size(), "active2d": _active2d.size(),
		"free3d": _free3d.size(), "free2d": _free2d.size(),
		"active": active_count(),
	}
