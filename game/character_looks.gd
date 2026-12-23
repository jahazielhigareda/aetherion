extends RefCounted
# Aspecto de creación de personaje (versión básica): IDs numéricos y paletas.
# appearance_json guarda {"version": 1, "body", "skin", "hair", "hair_color",
# "beard", "beard_color", "beard_match", "eyes"}.
# Las capas de pelo, barba, piel y ojos son hojas en gris; el shader
# res://shaders/char_palette.gdshader aplica estas paletas.

const VERSION := 1
const HAIR_STYLES := ["calvo", "corto", "largo", "mono", "cresta", "rizado", "ondas", "coleta", "trenza", "despeinado"]
const HAIR_BACK := [2, 6, 7, 8]
const BEARD_COUNT := 8          # 0 = sin barba; 1..7 con hoja char_beard_<id>
const BODY_COUNT := 2           # 0 = Mujer (A), 1 = Hombre (B)
const NATURAL_HAIR_COLORS := 12 # 0..11 naturales (desbloqueados); 12..15 fantasía (bloqueados)
const BEARD_MATCH_DEFAULT := 1

# [claro, medio, oscuro]
const SKINS := [
	["#ffe2c8", "#f4c4a0", "#d69a72"],
	["#ffd8b4", "#f0b98a", "#ce8f60"],
	["#f8cf9e", "#e6ae7a", "#c08854"],
	["#f0c090", "#dca070", "#b47a4e"],
	["#e0aa78", "#c68a58", "#9e683c"],
	["#d6a470", "#b88654", "#906238"],
	["#c08a5a", "#a26e42", "#7c502c"],
	["#a8703f", "#8a562e", "#663c1e"],
	["#8c5a34", "#6e4224", "#4e2c16"],
	["#6e4526", "#54321a", "#3a2010"],
	["#52301c", "#3c2212", "#28140a"],
	["#3e2618", "#2c1a10", "#1c0e08"],
]
const HAIR_COLORS := [
	["#4a4658", "#2e2c38", "#1c1a24"], ["#4a3022", "#2f1e14", "#1d120c"],
	["#8a5a36", "#6b4226", "#4a2c18"], ["#b07a4a", "#8c5c32", "#644020"],
	["#b89458", "#94723c", "#6a4e26"], ["#e2be68", "#bf9846", "#8e6c2e"],
	["#f2dc96", "#d8bc6e", "#a8904c"], ["#c86432", "#9c4420", "#6e2c14"],
	["#d88848", "#b0642c", "#7e421a"], ["#a8a8b0", "#7e7e88", "#5a5a64"],
	["#f2f2f6", "#cfcfd8", "#a8a8b4"], ["#a05a38", "#7a4024", "#522a16"],
	["#6aa8f0", "#3f7bd0", "#294f9c"], ["#6ad07a", "#3aa254", "#276e3c"],
	["#f08ac8", "#cc58a0", "#943874"], ["#a888f0", "#7a56cc", "#523494"],
]
const EYES := [
	"#2e2016", "#5a3a22", "#8a6a32", "#b8862e", "#3f7a48",
	"#6aa860", "#3a6aa8", "#6a9ad8", "#7a8898", "#c87a2a",
]
const DEFAULT := {"version": 1, "body": 0, "skin": 0, "hair": 1, "hair_color": 2, "beard": 0, "beard_color": 0, "beard_match": 1, "eyes": 0}
const LOOK_KEYS := ["body", "skin", "hair", "hair_color", "beard", "beard_color", "beard_match", "eyes"]
# Nombres heredados para el aspecto de siempre (mira, ropa, etc.) y monturas.
const LEGACY_HAIR := ["calvo", "corto", "largo", "mono", "cresta", "corto", "corto", "corto", "corto", "corto"]
const LEGACY_HAIR_COLOR := ["negro", "negro", "castano", "castano", "rubio", "rubio", "rubio", "castano", "castano", "blanco", "blanco", "castano", "negro", "castano", "rubio", "blanco"]
const LEGACY_HAIR_FROM := {"calvo": 0, "corto": 1, "largo": 2, "mono": 3, "cresta": 4}
const LEGACY_HAIR_COLOR_FROM := {"negro": 0, "castano": 2, "rubio": 5, "blanco": 10}


static func default_appearance() -> Dictionary:
	return DEFAULT.duplicate()


static func _as_int(v) -> int:
	if typeof(v) == TYPE_INT:
		return int(v)
	if typeof(v) == TYPE_FLOAT:
		var f := float(v)
		if absf(f - roundf(f)) < 0.0001:
			return int(roundf(f))
	return -999


static func in_range(key: String, v: int) -> bool:
	match key:
		"version":
			return v == VERSION
		"body":
			return v >= 0 and v < BODY_COUNT
		"skin":
			return v >= 0 and v < SKINS.size()
		"hair":
			return v >= 0 and v < HAIR_STYLES.size()
		"hair_color":
			return v >= 0 and v < HAIR_COLORS.size()
		"beard":
			return v >= 0 and v < BEARD_COUNT
		"beard_color":
			return v >= 0 and v < HAIR_COLORS.size()
		"beard_match":
			return v == 0 or v == 1
		"eyes":
			return v >= 0 and v < EYES.size()
	return false


static func is_natural_color(id: int) -> bool:
	return id >= 0 and id < NATURAL_HAIR_COLORS


# Desbloqueos iniciales de un personaje nuevo (tabla character_unlocks).
# Formato: [[item_type, item_id], ...]. Los colores de fantasía (12..15) no están.
static func default_unlocks() -> Array:
	var out: Array = []
	for i in BODY_COUNT:
		out.append(["body", i])
	for i in SKINS.size():
		out.append(["skin", i])
	for i in HAIR_STYLES.size():
		out.append(["hair", i])
	for i in NATURAL_HAIR_COLORS:
		out.append(["hair_color", i])
	for i in BEARD_COUNT:
		out.append(["beard", i])
	for i in NATURAL_HAIR_COLORS:
		out.append(["beard_color", i])
	for i in EYES.size():
		out.append(["eyes", i])
	return out


static func is_default_unlocked(item_type: String, item_id: int) -> bool:
	if not in_range(item_type, item_id):
		return false
	if item_type in ["hair_color", "beard_color"]:
		return is_natural_color(item_id)
	return true


# Valida una apariencia nueva sin sanear: rechaza rangos inválidos y objetos bloqueados.
# Devuelve {"ok": bool, "code": "", "appearance": Dictionary}.
static func validate_new(raw) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "code": "invalid_appearance", "appearance": {}}
	var out := {}
	for key in ["version"] + LOOK_KEYS:
		if not raw.has(key):
			return {"ok": false, "code": "invalid_appearance", "appearance": {}}
		var iv := _as_int(raw[key])
		if iv == -999:
			return {"ok": false, "code": "invalid_appearance", "appearance": {}}
		if not in_range(str(key), iv):
			return {"ok": false, "code": "invalid_appearance", "appearance": {}}
		out[str(key)] = iv
	# El anfitrión rechaza cualquier objeto no desbloqueado al crear.
	for item_type in ["body", "skin", "hair", "hair_color", "beard", "beard_color", "eyes"]:
		if item_type == "beard_color" and int(out["beard_match"]) == 1:
			continue
		var it := str(item_type)
		var check_type: String = "hair_color" if it == "beard_color" else it
		if not is_default_unlocked(check_type, int(out[it])):
			return {"ok": false, "code": "locked_item", "appearance": {}}
	if not is_default_unlocked("hair_color", int(out["hair_color"])):
		return {"ok": false, "code": "locked_item", "appearance": {}}
	return {"ok": true, "code": "", "appearance": out}


# Sanea una apariencia guardada (acepta el formato numérico nuevo y el antiguo de texto).
static func sanitize(raw) -> Dictionary:
	var out := default_appearance()
	if not (raw is Dictionary):
		return out
	if raw.has("version") or raw.has("body") or raw.has("skin") or raw.has("eyes") or raw.has("beard"):
		for key in LOOK_KEYS:
			var iv := _as_int(raw.get(key, DEFAULT[key]))
			if iv != -999 and in_range(str(key), iv):
				out[key] = iv
		if int(out["beard_match"]) == 1:
			out["beard_color"] = 0
		return out
	# Formato antiguo (Fase C inicial): solo se conservan peinado y color equivalentes.
	var lh := str(raw.get("hair", ""))
	if LEGACY_HAIR_FROM.has(lh):
		out["hair"] = int(LEGACY_HAIR_FROM[lh])
	var lc := str(raw.get("hair_color", ""))
	if LEGACY_HAIR_COLOR_FROM.has(lc):
		out["hair_color"] = int(LEGACY_HAIR_COLOR_FROM[lc])
	return out


static func palette(kind: String, id: int) -> Array:
	var row: Array = []
	match kind:
		"skin":
			row = SKINS[clampi(id, 0, SKINS.size() - 1)] if SKINS.size() > 0 else []
		"hair_color", "beard_color":
			row = HAIR_COLORS[clampi(id, 0, HAIR_COLORS.size() - 1)] if HAIR_COLORS.size() > 0 else []
		"eyes":
			var c: String = str(EYES[clampi(id, 0, EYES.size() - 1)]) if EYES.size() > 0 else "#ffffff"
			return [Color(c), Color(c), Color(c)]
	if row.size() < 3:
		return [Color.WHITE, Color(0.6, 0.6, 0.6), Color(0.25, 0.25, 0.25)]
	return [Color(str(row[0])), Color(str(row[1])), Color(str(row[2]))]


static func swatch(kind: String, id: int) -> Color:
	return palette(kind, id)[1]


# Aspecto numérico -> diccionario look del juego (claves de texto de siempre + claves nuevas).
static func to_look(app: Dictionary) -> Dictionary:
	var a := sanitize(app)
	var hi := int(a["hair"])
	var hc := int(a["hair_color"])
	return {
		"outfit": "aventurero", "clothes": "verde", "mask": "ninguna", "mount": "ninguna",
		"hair": str(LEGACY_HAIR[hi]), "hair_color": str(LEGACY_HAIR_COLOR[hc]),
		"body": int(a["body"]), "skin": int(a["skin"]), "hair_id": hi, "hair_color_id": hc,
		"beard": int(a["beard"]), "beard_color_id": int(a["beard_color"]),
		"beard_match": int(a["beard_match"]), "eyes": int(a["eyes"]),
	}


static func look_has_new(look: Dictionary) -> bool:
	return look.has("hair_id") and look.has("body") and look.has("skin") and look.has("eyes")


# look del juego -> aspecto numérico (para guardar en appearance_json o perfiles).
# Acepta las claves nuevas (hair_id, hair_color_id, beard_color_id) y las del aspecto.
static func from_look(look: Dictionary) -> Dictionary:
	var out := default_appearance()
	if not (look is Dictionary):
		return out
	for pair in [["body", "body"], ["skin", "skin"], ["hair", "hair_id"], ["hair_color", "hair_color_id"], ["beard", "beard"], ["beard_color", "beard_color_id"], ["beard_match", "beard_match"], ["eyes", "eyes"]]:
		var dst := str(pair[0])
		var alt := str(pair[1])
		for src in [alt, dst]:
			if not look.has(src):
				continue
			var iv := _as_int(look[src])
			if iv != -999 and in_range(dst, iv):
				out[dst] = iv
			break
	if not look_has_new(look):
		var lh := str(look.get("hair", ""))
		if LEGACY_HAIR_FROM.has(lh):
			out["hair"] = int(LEGACY_HAIR_FROM[lh])
		var lc := str(look.get("hair_color", ""))
		if LEGACY_HAIR_COLOR_FROM.has(lc):
			out["hair_color"] = int(LEGACY_HAIR_COLOR_FROM[lc])
	if int(out["beard_match"]) == 1:
		out["beard_color"] = 0
	return out


static func clooks_key(kind: String, id: int) -> String:
	return "clooks.%s.%d" % [kind, id]
