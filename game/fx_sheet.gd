extends RefCounted
# Cargador de hojas de sprites de pixelfx (JSON estilo Aseprite + meta.pixelfx).
# Sin plugins: lee los rectángulos y duraciones de cada fotograma, los datos de
# meta.pixelfx (fps, bucle, columnas y pivote) y carga la textura PNG de la hoja.

var id := ""
var path := ""
var image_path := ""
var texture: Texture2D = null
var frames: Array = []             # [{"rect": Rect2, "duration": float}] en píxeles de la hoja
var durations := PackedFloat32Array()
var starts := PackedFloat32Array() # tiempo acumulado de inicio de cada fotograma
var fps := 30.0
var loop := false
var columns := 1
var rows := 1
var frame_size := Vector2i.ZERO
var pivot := Vector2.ZERO
var frame_count := 0
var total_duration := 0.0
var valid := false

# Lee JSON + PNG. Devuelve false sin errores si falta algún archivo o el JSON no vale.
func load_json(json_path: String) -> bool:
	valid = false
	path = json_path
	image_path = ""
	texture = null
	frames.clear()
	durations = PackedFloat32Array()
	starts = PackedFloat32Array()
	frame_count = 0
	total_duration = 0.0
	if json_path == "" or not FileAccess.file_exists(json_path):
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	if not (parsed is Dictionary):
		return false
	var data: Dictionary = parsed
	var meta: Dictionary = {}
	if data.get("meta") is Dictionary:
		meta = data["meta"]
	var px: Dictionary = {}
	if meta.get("pixelfx") is Dictionary:
		px = meta["pixelfx"]
	var raw_frames = data.get("frames")
	if not (raw_frames is Array) or raw_frames.is_empty():
		return false
	for fr in raw_frames:
		if not (fr is Dictionary):
			return false
		var fdict: Dictionary = fr
		if not (fdict.get("frame") is Dictionary):
			return false
		var frect: Dictionary = fdict["frame"]
		var rect := Rect2(float(frect.get("x", 0.0)), float(frect.get("y", 0.0)), float(frect.get("w", 0.0)), float(frect.get("h", 0.0)))
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			return false
		frames.append({"rect": rect, "duration": float(fdict.get("duration", 0.0)) / 1000.0})
	# fps, bucle y frameSize desde meta.pixelfx (con respaldo en los propios fotogramas).
	fps = float(px.get("fps", 0.0))
	if fps <= 0.0:
		var d0: float = float(frames[0]["duration"])
		fps = 1.0 / d0 if d0 > 0.0 else 30.0
	loop = bool(px.get("loop", false))
	var first_rect: Rect2 = frames[0]["rect"]
	frame_size = Vector2i(int(round(first_rect.size.x)), int(round(first_rect.size.y)))
	if px.get("frameSize") is Array:
		var fs: Array = px["frameSize"]
		if fs.size() >= 2:
			frame_size = Vector2i(int(fs[0]), int(fs[1]))
	# Columnas: meta.pixelfx.columns o, si falta, cuenta de fotogramas en la primera fila.
	if px.has("columns"):
		columns = maxi(1, int(px["columns"]))
	else:
		var xs := {}
		for f in frames:
			var r: Rect2 = f["rect"]
			if is_equal_approx(r.position.y, first_rect.position.y):
				xs[int(round(r.position.x))] = true
		columns = maxi(1, xs.size())
	columns = mini(columns, frames.size())
	rows = int(ceil(float(frames.size()) / float(columns)))
	# Pivote (origen del efecto) en píxeles del fotograma.
	pivot = Vector2(float(frame_size.x) * 0.5, float(frame_size.y) * 0.5)
	if px.get("pivot") is Array:
		var pv: Array = px["pivot"]
		if pv.size() >= 2:
			pivot = Vector2(float(pv[0]), float(pv[1]))
	# Duraciones por fotograma (si faltan, 1/fps) y tiempos acumulados.
	var accum := 0.0
	for f in frames:
		var d: float = float(f["duration"])
		if d <= 0.0:
			d = 1.0 / fps
			f["duration"] = d
		durations.append(d)
		starts.append(accum)
		accum += d
	total_duration = accum
	frame_count = frames.size()
	# Nombre del efecto (meta.pixelfx.id o el nombre del archivo).
	id = str(px.get("id", json_path.get_file().get_basename()))
	# Imagen: meta.image relativa a la carpeta del JSON, o el mismo nombre con .png.
	var image_name := ""
	if meta.get("image") is String and str(meta["image"]) != "":
		image_name = str(meta["image"])
	else:
		image_name = json_path.get_file().get_basename() + ".png"
	image_path = json_path.get_base_dir().path_join(image_name)
	texture = _load_texture(image_path)
	if texture == null:
		image_path = ""
		return false
	valid = true
	return true

func _load_texture(p: String) -> Texture2D:
	if p == "":
		return null
	if ResourceLoader.exists(p):
		var res = load(p)
		if res is Texture2D:
			return res
	if FileAccess.file_exists(p):
		var img := Image.load_from_file(ProjectSettings.globalize_path(p))
		if img != null:
			return ImageTexture.create_from_image(img)
	return null

func frame_rect(i: int) -> Rect2:
	if frame_count <= 0:
		return Rect2()
	return frames[clampi(i, 0, frame_count - 1)]["rect"]

func frame_duration(i: int) -> float:
	if frame_count <= 0:
		return 0.0
	return durations[clampi(i, 0, frame_count - 1)]

# Índice del fotograma para un tiempo (en segundos) dentro de la hoja; no da la vuelta.
func frame_index_at(t: float) -> int:
	if frame_count <= 0:
		return 0
	var time := clampf(t, 0.0, total_duration)
	var idx := 0
	for i in range(frame_count):
		if time >= starts[i]:
			idx = i
		else:
			break
	return clampi(idx, 0, frame_count - 1)
