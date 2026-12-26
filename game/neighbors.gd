extends RefCounted
# Vecinos de Valdoria (Fases A–D): datos de la ciudad nueva, barrios, casas, puestos, NPC,
# diálogos y misiones. Lee res://neighbors.json (sin RPC ni cambios de escena). El anfitrión
# calcula el estado con state_at(hour, opts) a partir de la hora ya sincronizada (life.hour /
# s2c_world); los clientes solo representan ese estado. Los textos de interfaz viven en es.json;
# los nombres, saludos, temas y misiones de los vecinos viven en neighbors.json.
#
# Campos principales:
# - bands: morning/afternoon/night con start/end (hora del juego 0..24, night cruza medianoche).
# - houses: casa con barrio, clase (quest/conversation/vecina), edificio, huella, puerta, ventana,
#   farolillo (base, quest_available, sealed_until_stage) y residentes (uno o más NPC; también
#   las casas vecinales, de construcción ligera, tienen su vecino).
# - npcs: nombre, título, casa, barrio, clase (quest/conversation/service), hoja de aldeano
#   existente (blue/red/purple/cream/gray), saludo (greet), temas (topics, para conversación)
#   y horario por franja con lugar (place/inside) y desplazamiento opcional (offset [dx, dz]
#   respecto al lugar; los vecinos de barrio lo usan para estar junto a su casa de día).
# - quests: misiones de las casas de misión (npc, house, kind de criatura, need, reward_aureus
#   y textos offer/active/ready/claimed). Se combinan con las de data.json en quests.gd.
# - places / stalls: puntos de la ciudad y puestos; los lugares resuelven la posición.
# - Farolillo: rojo (misión disponible), blanco (solo conversación), apagado (nadie fuera),
#   sellado (sealed_until_stage > story_stage). opts.quest_available_by_house permite al
#   anfitrión marcar qué casa tiene todavía su misión disponible según el estado de misiones.

const PATH := "res://neighbors.json"
const VERSION := 1
const CLASSES := ["quest", "conversation", "service"]
const HOUSE_KINDS := ["quest", "conversation", "vecina"]
const LANTERN_STATES := ["red", "white", "off", "sealed"]
const VILLAGER_SHEETS := ["blue", "red", "purple", "cream", "gray"]
const BAND_ORDER := ["morning", "afternoon", "night"]
# Iconos de minimapa (Fase D: los dibuja hud.gd con minimap_icons() y el estado
# autoritativo). Cada entrada de minimap_icons() lleva su id de icono y su color.
const MINIMAP_ICONS := {
	"npc_quest": "npc_mision",
	"npc_conversation": "npc_conversacion",
	"npc_service": "npc_servicio",
	"house_quest": "casa_mision",
	"house_conversation": "casa_conversacion",
	"lantern_red": "farolillo_rojo",
	"lantern_white": "farolillo_blanco",
	"lantern_off": "farolillo_apagado",
	"lantern_sealed": "farolillo_sellado",
	"gate": "puerta",
	"bridge": "puente",
}
const MINIMAP_COLORS := {
	"npc_quest": Color("ffd27a"),
	"npc_conversation": Color("cfe6ff"),
	"npc_service": Color("a6e3b5"),
	"house_quest": Color("ff5a45"),
	"house_conversation": Color("ffe6a8"),
	"lantern_red": Color("ff5a45"),
	"lantern_white": Color("ffe6a8"),
	"lantern_off": Color("6b7280"),
	"lantern_sealed": Color("9a7cff"),
	"gate": Color("ffd27a"),
	"bridge": Color("c9a26b"),
}

static var _data: Dictionary = {}
static var _loaded := false
static var _warnings: Array = []


static func reload() -> void:
	_data = {}
	_loaded = false
	_warnings = []


static func data() -> Dictionary:
	if not _loaded:
		_load()
	return _data


static func _load() -> void:
	_loaded = true
	_data = {}
	_warnings = []
	var text := FileAccess.get_file_as_string(PATH)
	var parsed = JSON.parse_string(text) if text != "" else null
	if parsed is Dictionary:
		_data = parsed
		_warnings = validate(_data)
	else:
		_warnings = ["neighbors.json ausente o inválido"]


# Carga datos ya parseados (pruebas o recarga controlada). Devuelve los avisos.
static func apply_data(parsed: Dictionary) -> Array:
	_data = parsed
	_loaded = true
	_warnings = validate(_data)
	return _warnings


static func warnings() -> Array:
	if not _loaded:
		_load()
	return _warnings.duplicate()


static func validate(src: Dictionary) -> Array:
	var out: Array = []
	if not (src is Dictionary) or src.is_empty():
		return ["datos vacíos"]
	if int(src.get("version", 0)) != VERSION:
		out.append("version distinta de %d" % VERSION)
	var city_v = src.get("city", {})
	if not (city_v is Dictionary) or city_v.is_empty():
		out.append("falta city")
	else:
		if str(city_v.get("id", "")) == "" or str(city_v.get("name", "")) == "":
			out.append("city sin id o nombre")
		var b = city_v.get("bounds", {})
		if not (b is Dictionary) or not _valid_vec2(b.get("x")) or not _valid_vec2(b.get("z")):
			out.append("city.bounds inválido")
		if not _valid_vec2(city_v.get("entry")):
			out.append("city.entry inválido")
		for key in ["river", "bridge"]:
			var r = city_v.get(key, {})
			if not (r is Dictionary) or not _valid_rect(r.get("rect")):
				out.append("city.%s inválido" % key)
		var pal_v = city_v.get("palace", {})
		if pal_v is Dictionary and not pal_v.is_empty() and not _valid_rect(pal_v.get("rect")):
			out.append("city.palace inválido")
		var plz_v = city_v.get("plazas", [])
		if plz_v is Array:
			for pz in plz_v:
				if not (pz is Dictionary) or not _valid_rect(pz.get("rect")):
					out.append("city.plazas inválido")
	var districts_v = src.get("districts", {})
	if not (districts_v is Dictionary) or districts_v.is_empty():
		out.append("faltan districts")
		districts_v = {}
	else:
		for did in districts_v.keys():
			var dv = districts_v[did]
			if not (dv is Dictionary) or str(dv.get("name", "")) == "":
				out.append("distrito %s sin nombre" % str(did))
	var bands_v = src.get("bands", {})
	if not (bands_v is Dictionary):
		out.append("faltan bands")
		bands_v = {}
	for bid in BAND_ORDER:
		var bv = bands_v.get(bid, null)
		if not (bv is Dictionary):
			out.append("banda %s ausente" % bid)
			continue
		if not _is_num(bv.get("start", null)) or not _is_num(bv.get("end", null)):
			out.append("banda %s con start/end inválidos" % bid)
		else:
			var bs := float(bv["start"])
			var be := float(bv["end"])
			if bs < 0.0 or bs >= 24.0 or be < 0.0 or be >= 24.0 or bs == be:
				out.append("banda %s fuera de 0..24" % bid)
	var places_v = src.get("places", {})
	if not (places_v is Dictionary):
		out.append("faltan places")
		places_v = {}
	for pid in places_v.keys():
		var pv = places_v[pid]
		if not (pv is Dictionary):
			out.append("lugar %s inválido" % str(pid))
			continue
		if str(pv.get("name", "")) == "":
			out.append("lugar %s sin nombre" % str(pid))
		if not districts_v.has(str(pv.get("district", ""))):
			out.append("lugar %s: barrio inexistente" % str(pid))
		if not _valid_vec2(pv.get("pos")):
			out.append("lugar %s: pos inválida" % str(pid))
	var stalls_v = src.get("stalls", {})
	if not (stalls_v is Dictionary):
		out.append("faltan stalls")
		stalls_v = {}
	for sid in stalls_v.keys():
		var sv = stalls_v[sid]
		if not (sv is Dictionary):
			out.append("puesto %s inválido" % str(sid))
			continue
		if str(sv.get("name", "")) == "":
			out.append("puesto %s sin nombre" % str(sid))
		if not districts_v.has(str(sv.get("district", ""))):
			out.append("puesto %s: barrio inexistente" % str(sid))
		if not _valid_vec2(sv.get("pos")):
			out.append("puesto %s: pos inválida" % str(sid))
	var houses_v = src.get("houses", {})
	if not (houses_v is Dictionary):
		out.append("faltan houses")
		houses_v = {}
	var npcs_v = src.get("npcs", {})
	if not (npcs_v is Dictionary):
		out.append("faltan npcs")
		npcs_v = {}
	# Puestos: el dueño debe existir.
	for sid2 in stalls_v.keys():
		var st = stalls_v[sid2]
		if st is Dictionary:
			var owner := str(st.get("owner", ""))
			if owner != "" and not npcs_v.has(owner):
				out.append("puesto %s: dueño ausente %s" % [str(sid2), owner])
	for hid in houses_v.keys():
		var hv = houses_v[hid]
		if not (hv is Dictionary):
			out.append("casa %s inválida" % str(hid))
			continue
		if str(hv.get("name", "")) == "":
			out.append("casa %s sin nombre" % str(hid))
		if not districts_v.has(str(hv.get("district", ""))):
			out.append("casa %s: barrio inexistente" % str(hid))
		if not (str(hv.get("kind", "")) in HOUSE_KINDS):
			out.append("casa %s: kind inválido" % str(hid))
		if str(hv.get("building", "")) == "":
			out.append("casa %s: falta building" % str(hid))
		if not _valid_vec2(hv.get("center")) or not _valid_vec2(hv.get("size")):
			out.append("casa %s: center/size inválidos" % str(hid))
		for key2 in ["door", "window"]:
			var part = hv.get(key2, null)
			if not (part is Dictionary) or not _valid_vec2(part.get("pos")) or not (int(part.get("facing", -1)) in [0, 2, 4, 6]):
				out.append("casa %s: %s inválido" % [str(hid), key2])
		var lc = hv.get("lantern", null)
		if not (lc is Dictionary):
			out.append("casa %s: farolillo inválido" % str(hid))
		else:
			if not (str(lc.get("base", "")) in ["white", "red"]):
				out.append("casa %s: farolillo base inválido" % str(hid))
			if not (lc.get("quest_available", null) is bool):
				out.append("casa %s: quest_available debe ser bool" % str(hid))
			if not _is_num(lc.get("sealed_until_stage", null)) or int(lc.get("sealed_until_stage", 0)) < 0:
				out.append("casa %s: sealed_until_stage inválido" % str(hid))
		var res = hv.get("residents", [])
		if not (res is Array):
			out.append("casa %s: residents inválido" % str(hid))
		elif res.is_empty():
			# Todas las casas (también las vecinales) tienen al menos un vecino.
			out.append("casa %s: sin residentes" % str(hid))
		else:
			for rid in res:
				if not npcs_v.has(str(rid)):
					out.append("casa %s: residente ausente %s" % [str(hid), str(rid)])
	for nid in npcs_v.keys():
		var nv = npcs_v[nid]
		if not (nv is Dictionary):
			out.append("NPC %s inválido" % str(nid))
			continue
		if str(nv.get("name", "")) == "":
			out.append("NPC %s sin nombre" % str(nid))
		if not (str(nv.get("class", "")) in CLASSES):
			out.append("NPC %s: clase inválida" % str(nid))
		if not (str(nv.get("sheet", "")) in VILLAGER_SHEETS):
			out.append("NPC %s: hoja inválida" % str(nid))
		var hid2 := str(nv.get("house", ""))
		var sid3 := str(nv.get("stall", ""))
		if hid2 == "" and sid3 == "":
			out.append("NPC %s: sin casa ni puesto" % str(nid))
		if hid2 != "":
			if not houses_v.has(hid2):
				out.append("NPC %s: casa inexistente %s" % [str(nid), hid2])
			else:
				var hdef = houses_v[hid2]
				if hdef is Dictionary:
					if str(nv.get("district", "")) != str(hdef.get("district", "")):
						out.append("NPC %s: barrio distinto al de su casa" % str(nid))
					var res2 = hdef.get("residents", [])
					var listed := false
					if res2 is Array:
						for rid2 in res2:
							if str(rid2) == str(nid):
								listed = true
					if not listed:
						out.append("NPC %s: no figura en los residentes de %s" % [str(nid), hid2])
		if sid3 != "" and not stalls_v.has(sid3):
			out.append("NPC %s: puesto inexistente %s" % [str(nid), sid3])
		var sch = nv.get("schedule", null)
		if not (sch is Dictionary):
			out.append("NPC %s: schedule inválido" % str(nid))
		else:
			for bid2 in BAND_ORDER:
				var se = sch.get(bid2, null)
				if not (se is Dictionary):
					out.append("NPC %s: falta franja %s" % [str(nid), bid2])
					continue
				if not (se.get("inside", null) is bool):
					out.append("NPC %s: %s inside debe ser bool" % [str(nid), bid2])
				var place_id := str(se.get("place", ""))
				if bool(se.get("inside", false)):
					if place_id != hid2 or not houses_v.has(place_id):
						out.append("NPC %s: %s dentro debe estar en su casa" % [str(nid), bid2])
				else:
					# Fuera: un lugar, un puesto o una casa (junto a su puerta).
					if not (places_v.has(place_id) or stalls_v.has(place_id) or houses_v.has(place_id)):
						out.append("NPC %s: %s lugar inexistente %s" % [str(nid), bid2, place_id])
				var off = se.get("offset", null)
				if off != null and not _valid_vec2(off):
					out.append("NPC %s: %s offset inválido" % [str(nid), bid2])
		if str(nv.get("greet", "")).strip_edges() == "":
			out.append("NPC %s: falta greet" % str(nid))
		var topics_v = nv.get("topics", [])
		if not (topics_v is Array):
			out.append("NPC %s: topics inválido" % str(nid))
		else:
			var tids := {}
			for tp in topics_v:
				if not (tp is Dictionary) or str(tp.get("id", "")) == "" or str(tp.get("label", "")) == "" or str(tp.get("text", "")) == "":
					out.append("NPC %s: tema inválido" % str(nid))
					continue
				if tids.has(str(tp["id"])):
					out.append("NPC %s: tema duplicado %s" % [str(nid), str(tp["id"])])
				tids[str(tp["id"])] = true
			if str(nv.get("class", "")) == "conversation" and topics_v.is_empty():
				out.append("NPC %s: conversación sin temas" % str(nid))
	var quests_v = src.get("quests", {})
	if not (quests_v is Dictionary):
		out.append("quests inválido")
	else:
		var qhouses := {}
		var qnpcs := {}
		for qid in quests_v.keys():
			var qv = quests_v[qid]
			if not (qv is Dictionary):
				out.append("misión %s inválida" % str(qid))
				continue
			for k in ["title", "offer", "active", "ready", "claimed"]:
				if str(qv.get(k, "")).strip_edges() == "":
					out.append("misión %s: falta %s" % [str(qid), k])
			var qnpc := str(qv.get("npc", ""))
			var qhouse := str(qv.get("house", ""))
			if not npcs_v.has(qnpc):
				out.append("misión %s: NPC ausente %s" % [str(qid), qnpc])
			elif not (npcs_v[qnpc] is Dictionary) or str(npcs_v[qnpc].get("house", "")) != qhouse:
				out.append("misión %s: casa distinta a la del NPC" % str(qid))
			if not houses_v.has(qhouse):
				out.append("misión %s: casa ausente %s" % [str(qid), qhouse])
			if str(qv.get("kind", "")) == "":
				out.append("misión %s: falta kind" % str(qid))
			if not _is_num(qv.get("need", null)) or int(qv.get("need", 0)) < 1:
				out.append("misión %s: need inválido" % str(qid))
			if not _is_num(qv.get("reward_aureus", null)) or int(qv.get("reward_aureus", -1)) < 0:
				out.append("misión %s: recompensa inválida" % str(qid))
			if qhouses.has(qhouse):
				out.append("misión %s: casa %s con más de una misión" % [str(qid), qhouse])
			if qnpcs.has(qnpc):
				out.append("misión %s: NPC %s con más de una misión" % [str(qid), qnpc])
			qhouses[qhouse] = true
			qnpcs[qnpc] = true
	return out


static func city() -> Dictionary:
	var v = data().get("city", {})
	return v if v is Dictionary else {}


# Rectángulo de la ciudad (x, z); vacío si los datos no son válidos.
static func city_rect() -> Rect2:
	var b = city().get("bounds", {})
	if not (b is Dictionary) or not _valid_vec2(b.get("x")) or not _valid_vec2(b.get("z")):
		return Rect2()
	var bx: Array = b["x"]
	var bz: Array = b["z"]
	return Rect2(float(bx[0]), float(bz[0]), float(bx[1]) - float(bx[0]), float(bz[1]) - float(bz[0]))


static func river_rect() -> Rect2:
	var r = city().get("river", {})
	return _rect2_from(r.get("rect", [])) if r is Dictionary else Rect2()


static func bridge_rect() -> Rect2:
	var b = city().get("bridge", {})
	return _rect2_from(b.get("rect", [])) if b is Dictionary else Rect2()


static func palace_rect() -> Rect2:
	var p = city().get("palace", {})
	return _rect2_from(p.get("rect", [])) if p is Dictionary else Rect2()


# ¿Está (x, z) dentro de Valdoria? La ciudad es zona segura (sin atacar ni aggro).
static func in_city(x: float, z: float) -> bool:
	if is_nan(x) or is_nan(z) or is_inf(x) or is_inf(z):
		return false
	var r := city_rect()
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return false
	return x >= r.position.x - 0.001 and x <= r.end.x + 0.001 and z >= r.position.y - 0.001 and z <= r.end.y + 0.001


static func in_safe_zone(x: float, z: float) -> bool:
	return in_city(x, z)


# Firma estable del estado (ignora la hora exacta): el anfitrión solo reenvía
# s2c_valdoria cuando cambia la franja o la representación.
static func state_signature(st: Dictionary) -> String:
	var core := {
		"band": str(st.get("band", "")),
		"npcs": st.get("npcs", {}),
		"houses": st.get("houses", {}),
	}
	return JSON.stringify(core, "", true)


# Iconos del minimapa a partir de un estado ya calculado (state_at en el anfitrión
# o s2c_valdoria en el cliente). Sin dependencias de UI.
static func minimap_icons(state: Dictionary) -> Array:
	var out: Array = []
	var houses_st = state.get("houses", {})
	if not (houses_st is Dictionary):
		houses_st = {}
	for hid in houses().keys():
		var sh := str(hid)
		var hv: Dictionary = house(sh)
		# Las casas vecinales no llevan icono en el minimapa (solo su huella).
		if str(hv.get("kind", "")) == "vecina":
			continue
		var hs = houses_st.get(sh, {})
		var lstate := str(hs.get("lantern", "off")) if hs is Dictionary else "off"
		if not (lstate in LANTERN_STATES):
			lstate = "off"
		var kind := str(hv.get("kind", "conversation"))
		var door = hv.get("door", {})
		var pos := _vec(door.get("pos", [])) if door is Dictionary else Vector2(INF, INF)
		var key := "lantern_" + lstate
		out.append({
			"type": "house", "id": sh, "name": str(hv.get("name", sh)), "kind": kind,
			"pos": [pos.x, pos.y], "lantern": lstate,
			"present": bool(hs.get("present", false)) if hs is Dictionary else false,
			"window_lit": bool(hs.get("window_lit", false)) if hs is Dictionary else false,
			"icon": str(MINIMAP_ICONS.get(key, MINIMAP_ICONS["lantern_off"])),
			"color": MINIMAP_COLORS.get(key, Color("6b7280")),
			"house_icon": str(MINIMAP_ICONS.get("house_" + kind, MINIMAP_ICONS["house_conversation"])),
		})
	var npcs_st = state.get("npcs", {})
	if not (npcs_st is Dictionary):
		npcs_st = {}
	for nid in npcs().keys():
		var sn := str(nid)
		var ns = npcs_st.get(sn, {})
		if not (ns is Dictionary) or bool(ns.get("inside", true)):
			continue
		var nd: Dictionary = npc(sn)
		# Los vecinos de las casas vecinales no llevan icono (saturarían el minimapa).
		if str(house(str(nd.get("house", ""))).get("kind", "")) == "vecina":
			continue
		var p: Vector2 = _vec(ns.get("pos", []))
		if is_inf(p.x) or is_inf(p.y) or is_nan(p.x) or is_nan(p.y):
			continue
		var cls := str(nd.get("class", "conversation"))
		var nkey := "npc_" + cls
		out.append({
			"type": "npc", "id": sn, "name": str(nd.get("name", sn)), "class": cls,
			"place": str(ns.get("place", "")), "pos": [p.x, p.y],
			"icon": str(MINIMAP_ICONS.get(nkey, MINIMAP_ICONS["npc_conversation"])),
			"color": MINIMAP_COLORS.get(nkey, Color("cfe6ff")),
		})
	var entry: Vector2 = _vec(city().get("entry", []))
	out.append({"type": "gate", "id": "puerta_ciudad", "name": "Puerta de la Ciudad", "pos": [entry.x, entry.y], "icon": MINIMAP_ICONS["gate"], "color": MINIMAP_COLORS["gate"]})
	var br: Rect2 = bridge_rect()
	var bc: Vector2 = br.get_center()
	out.append({"type": "bridge", "id": "puente", "name": str(city().get("bridge", {}).get("name", "Puente")), "pos": [bc.x, bc.y], "icon": MINIMAP_ICONS["bridge"], "color": MINIMAP_COLORS["bridge"]})
	return out


static func minimap_icons_at(hour: float, opts: Dictionary = {}) -> Array:
	return minimap_icons(state_at(hour, opts))


static func minimap_bounds_rect() -> Rect2:
	return city_rect()


static func _rect2_from(v) -> Rect2:
	if not _valid_rect(v):
		return Rect2()
	return Rect2(float(v[0]), float(v[1]), float(v[2]) - float(v[0]), float(v[3]) - float(v[1]))


static func bands() -> Dictionary:
	var v = data().get("bands", {})
	return v if v is Dictionary else {}


static func districts() -> Dictionary:
	var v = data().get("districts", {})
	return v if v is Dictionary else {}


static func district(id: String) -> Dictionary:
	var v = districts().get(id, {})
	return v if v is Dictionary else {}


static func places() -> Dictionary:
	var v = data().get("places", {})
	return v if v is Dictionary else {}


static func stalls() -> Dictionary:
	var v = data().get("stalls", {})
	return v if v is Dictionary else {}


static func stall(id: String) -> Dictionary:
	var v = stalls().get(id, {})
	return v if v is Dictionary else {}


static func houses() -> Dictionary:
	var v = data().get("houses", {})
	return v if v is Dictionary else {}


static func house(id: String) -> Dictionary:
	var v = houses().get(id, {})
	return v if v is Dictionary else {}


static func npcs() -> Dictionary:
	var v = data().get("npcs", {})
	return v if v is Dictionary else {}


static func npc(id: String) -> Dictionary:
	var v = npcs().get(id, {})
	return v if v is Dictionary else {}


static func quests() -> Dictionary:
	var v = data().get("quests", {})
	return v if v is Dictionary else {}


static func quest(id: String) -> Dictionary:
	var v = quests().get(id, {})
	return v if v is Dictionary else {}


static func quest_id_for_npc(npc_id: String) -> String:
	for qid in quests().keys():
		var qv = quests()[qid]
		if qv is Dictionary and str(qv.get("npc", "")) == npc_id:
			return str(qid)
	return ""


static func quest_id_for_house(house_id: String) -> String:
	for qid in quests().keys():
		var qv = quests()[qid]
		if qv is Dictionary and str(qv.get("house", "")) == house_id:
			return str(qid)
	return ""


static func band_at(hour: float) -> String:
	var h := fposmod(hour, 24.0)
	for id in bands().keys():
		var b = bands()[id]
		if not (b is Dictionary):
			continue
		var s := float(b.get("start", 0.0))
		var e := float(b.get("end", 0.0))
		if s < e:
			if h >= s and h < e:
				return str(id)
		elif h >= s or h < e:
			return str(id)
	return ""


static func _vec(v) -> Vector2:
	if v is Array and v.size() >= 2 and _is_num(v[0]) and _is_num(v[1]):
		return Vector2(float(v[0]), float(v[1]))
	return Vector2(INF, INF)


static func _place_position(place_id: String) -> Vector2:
	if place_id == "":
		return Vector2(INF, INF)
	if places().has(place_id):
		return _vec(places()[place_id].get("pos", []))
	if stalls().has(place_id):
		return _vec(stalls()[place_id].get("pos", []))
	if houses().has(place_id):
		var door = houses()[place_id].get("door", {})
		if door is Dictionary:
			return _vec(door.get("pos", []))
	return Vector2(INF, INF)


static func has_place(place_id: String) -> bool:
	return places().has(place_id) or stalls().has(place_id) or houses().has(place_id)


# Franja, lugar, interior/exterior y posición resuelta del NPC a una hora del juego.
static func schedule_for(npc_id: String, hour: float) -> Dictionary:
	var nd := npc(npc_id)
	if nd.is_empty():
		return {}
	var band := band_at(hour)
	if band == "":
		return {}
	var sch = nd.get("schedule", null)
	if not (sch is Dictionary):
		return {}
	var entry = sch.get(band, null)
	if not (entry is Dictionary):
		return {}
	var place_id := str(entry.get("place", ""))
	if place_id == "":
		return {}
	var pos: Vector2 = _place_position(place_id)
	var off = entry.get("offset", null)
	if _valid_vec2(off):
		pos += Vector2(float(off[0]), float(off[1]))
	return {
		"npc": npc_id, "band": band, "place": place_id,
		"inside": bool(entry.get("inside", false)),
		"pos": pos,
	}


# Residentes válidos de una casa (si falta un NPC en los datos, se omite sin fallar).
static func residents_of(house_id: String) -> Array:
	var out: Array = []
	var list = house(house_id).get("residents", [])
	if not (list is Array):
		return out
	for rid in list:
		var sid := str(rid)
		if npcs().has(sid) and not out.has(sid):
			out.append(sid)
	return out


# ¿Hay alguien de la casa fuera a esa hora? (el farolillo solo se enciende si hay alguien).
static func present_at(house_id: String, hour: float) -> bool:
	for nid in residents_of(house_id):
		var s := schedule_for(nid, hour)
		if not s.is_empty() and not bool(s["inside"]):
			return true
	return false


# ¿Hay alguien de la casa dentro a esa hora? (ventana encendida).
static func window_lit(house_id: String, hour: float) -> bool:
	for nid in residents_of(house_id):
		var s := schedule_for(nid, hour)
		if not s.is_empty() and bool(s["inside"]):
			return true
	return false


static func lantern_config(house_id: String) -> Dictionary:
	var l = house(house_id).get("lantern", {})
	return l if l is Dictionary else {}


# Estado del farolillo de una puerta (lo decide el anfitrión):
# "sealed" si la casa está sellada hasta un tramo de historia; "off" si nadie está fuera;
# "red" si hay misión disponible (dato quest_available u opts); "white" en el resto.
# opts.quest_available_by_house (Dictionary casa -> bool) tiene prioridad sobre
# opts.quest_available y sobre el dato de la casa; así el anfitrión apaga el rojo de
# una casa cuando su misión ya fue aceptada o completada.
static func lantern_state(house_id: String, hour: float, opts: Dictionary = {}) -> String:
	if house(house_id).is_empty():
		return "off"
	var lc := lantern_config(house_id)
	var sealed_until := int(lc.get("sealed_until_stage", 0))
	if sealed_until > 0 and int(opts.get("story_stage", 0)) < sealed_until:
		return "sealed"
	if not present_at(house_id, hour):
		return "off"
	var quest := bool(lc.get("quest_available", false))
	var per_house = opts.get("quest_available_by_house", null)
	if per_house is Dictionary and per_house.has(house_id):
		quest = bool(per_house[house_id])
	elif opts.has("quest_available"):
		quest = bool(opts["quest_available"])
	if quest:
		return "red"
	var base := str(lc.get("base", "white")).to_lower()
	return base if base in ["white", "red"] else "white"


static func lantern_for_npc(npc_id: String, hour: float, opts: Dictionary = {}) -> String:
	var hid := str(npc(npc_id).get("house", ""))
	if hid == "":
		return "off"
	return lantern_state(hid, hour, opts)


# Estado completo que el anfitrión calcula desde la hora sincronizada. Determinista:
# los clientes solo deben representar lo que llegue de aquí (sin decidir horarios).
static func state_at(hour: float, opts: Dictionary = {}) -> Dictionary:
	var h := fposmod(hour, 24.0)
	var out := {"city": str(city().get("id", "")), "hour": h, "band": band_at(h), "npcs": {}, "houses": {}}
	for nid in npcs().keys():
		var sid := str(nid)
		var s := schedule_for(sid, h)
		if s.is_empty():
			continue
		var p: Vector2 = s["pos"]
		out["npcs"][sid] = {
			"band": s["band"], "place": s["place"],
			"inside": bool(s["inside"]), "pos": [p.x, p.y],
		}
	for hid in houses().keys():
		var sh := str(hid)
		out["houses"][sh] = {
			"lantern": lantern_state(sh, h, opts),
			"window_lit": window_lit(sh, h),
			"present": present_at(sh, h),
		}
	return out


# ---------- validación de tipos ----------

static func _is_num(v) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


static func _valid_vec2(v) -> bool:
	if not (v is Array) or v.size() != 2:
		return false
	for i in 2:
		if not _is_num(v[i]):
			return false
		var f := float(v[i])
		if is_nan(f) or is_inf(f):
			return false
	return true


static func _valid_rect(v) -> bool:
	if not (v is Array) or v.size() != 4:
		return false
	for i in 4:
		if not _is_num(v[i]):
			return false
		var f := float(v[i])
		if is_nan(f) or is_inf(f):
			return false
	return float(v[2]) > float(v[0]) and float(v[3]) > float(v[1])
