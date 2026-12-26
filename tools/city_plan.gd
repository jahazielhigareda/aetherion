extends RefCounted
# Plan deterministico de Valdoria rehecha (Fase B): 250 lotes, variantes, paletas,
# estados y detalles a partir de game/city_config.json y la semilla fija.

const FACING_DIR := {0: Vector2(0, 1), 2: Vector2(1, 0), 4: Vector2(0, -1), 6: Vector2(-1, 0)}


static func r2(v: float) -> float:
	return snappedf(v, 0.01)


static func make_rng(seed_value: int, salt: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 1000003 + salt * 7919 + 17
	return rng


static func variant_of(cfg: Dictionary, type_id: int, variant_id: int) -> Dictionary:
	for t in cfg.get("types", []):
		if int(t.get("id", 0)) != type_id:
			continue
		for v in t.get("variants", []):
			if int(v.get("variant", 0)) == variant_id:
				return v
	return {}


static func type_name(cfg: Dictionary, type_id: int) -> String:
	for t in cfg.get("types", []):
		if int(t.get("id", 0)) == type_id:
			return str(t.get("name", ""))
	return ""


static func district_of(cfg: Dictionary, id: String) -> Dictionary:
	for d in cfg.get("districts", []):
		if str(d.get("id", "")) == id:
			return d
	return {}


static func palette_of(cfg: Dictionary, id: String) -> Dictionary:
	for p in cfg.get("palettes", []):
		if str(p.get("id", "")) == id:
			return p
	return {}


static func alloc_segments(segments: Array, count: int) -> Array:
	# Reparte "count" casas entre segmentos proporcionalmente a su longitud util.
	var lens: Array = []
	var total := 0.0
	for s in segments:
		var l: float = maxf(0.0, float(s[1]) - float(s[0]) - 1.4)
		lens.append(l)
		total += l
	var raw: Array = []
	var base: Array = []
	var used := 0
	for l in lens:
		var r: float = float(count) * float(l) / maxf(total, 0.001)
		raw.append(r)
		var b := int(floor(r))
		base.append(b)
		used += b
	var order: Array = []
	for i in range(segments.size()):
		order.append(i)
	order.sort_custom(func(a, b):
		var fa: float = float(raw[a]) - float(base[a])
		var fb: float = float(raw[b]) - float(base[b])
		if absf(fa - fb) > 1e-9:
			return fa > fb
		if absf(float(lens[a]) - float(lens[b])) > 1e-9:
			return float(lens[a]) > float(lens[b])
		return int(a) < int(b))
	var rem := count - used
	for k in range(mini(rem, order.size())):
		base[order[k]] += 1
	return base


static func _build_lots(cfg: Dictionary) -> Array:
	var seed_value := int(cfg.get("seed", 0))
	var rng_pal := make_rng(seed_value, 11)
	var rng_state := make_rng(seed_value, 23)
	var rng_details := make_rng(seed_value, 37)
	var details_all: Array = cfg.get("details", [])
	var states_all: Array = cfg.get("states", [])
	var rows_by_id := {}
	for r in cfg.get("rows", []):
		rows_by_id[str(r.get("id", ""))] = r
	var lots: Array = []
	var serial := 0
	for d in cfg.get("districts", []):
		var did := str(d.get("id", ""))
		var didx := 0
		for drow in cfg.get("rows", []):
			if str(drow.get("district", "")) != did:
				continue
			var axis := str(drow.get("axis", "z"))
			var center := float(drow.get("center", 0.0))
			var depth := float(drow.get("depth", 9.0))
			var facing := int(drow.get("facing", 0))
			var floor_y := float(drow.get("floor_y", 0.0))
			var min_w := float(drow.get("min_w", 6.0))
			var max_w := float(drow.get("max_w", 12.0))
			var segments: Array = drow.get("segments", [])
			var counts := alloc_segments(segments, int(drow.get("count", 0)))
			for si in range(segments.size()):
				var n: int = int(counts[si])
				if n <= 0:
					continue
				var s0 := float(segments[si][0])
				var s1 := float(segments[si][1])
				var pitch: float = (s1 - s0 - 1.4) / float(n)
				var w: float = clampf(pitch - 1.0, min_w, max_w)
				for k in range(n):
					var run_c: float = s0 + 0.7 + pitch * (float(k) + 0.5)
					var cx: float
					var cz: float
					var ww: float
					var dd: float
					if axis == "x":
						cx = center
						cz = run_c
						ww = w          # frente a lo largo de z
						dd = depth      # fondo a lo largo de x
					else:
						cx = run_c
						cz = center
						ww = w          # frente a lo largo de x
						dd = depth      # fondo a lo largo de z
					var half_x: float = (ww if axis != "x" else dd) * 0.5
					var half_z: float = (dd if axis != "x" else ww) * 0.5
					# La variante se asigna despues; el indice de serie fija tipo y variante base.
					var type_id: int = (lots.size() % 5) + 1
					var variant_id: int = (int(lots.size() / 5) % 10) + 1
					var dir: Vector2 = FACING_DIR.get(facing, Vector2(0, 1))
					var door_off: float = (half_x if facing == 2 or facing == 6 else half_z) + 0.35
					var lot := {
						"id": "lote_%03d" % (serial + 1),
						"district": did,
						"row": str(drow.get("id", "")),
						"center": [r2(cx), r2(cz)],
						"size": [r2(ww), r2(dd)],
						"facing": facing,
						"floor_y": r2(floor_y),
						"rect": [r2(cx - half_x), r2(cz - half_z), r2(cx + half_x), r2(cz + half_z)],
						"door": [r2(cx + dir.x * door_off), r2(cz + dir.y * door_off)],
						"type": type_id,
						"variant": variant_id,
					}
					lot["_axis"] = axis
					lots.append(lot)
					serial += 1
		didx += 1
	return lots


static func _apply_variant(cfg: Dictionary, lot: Dictionary) -> void:
	var type_id := int(lot["type"])
	var variant_id := int(lot["variant"])
	var v := variant_of(cfg, type_id, variant_id)
	var storeys := int(v.get("storeys", 1))
	if str(lot.get("district", "")) == "colina":
		storeys = mini(storeys, 2)
	lot["type_name"] = type_name(cfg, type_id)
	lot["variant_name"] = str(v.get("name", ""))
	lot["storeys"] = storeys
	lot["bays"] = int(v.get("bays", 3))
	lot["roof"] = str(v.get("roof", "dos_aguas"))
	lot["traits"] = v.get("traits", [])


static func combo_of(lot: Dictionary) -> Array:
	return [int(lot["type"]), int(lot["variant"]), str(lot["palette"]), str(lot["roof"]), str(lot["state"])]


static func nearest_indices(lots: Array, idx: int, k: int) -> Array:
	var c: Array = lots[idx]["center"]
	var cx := float(c[0])
	var cz := float(c[1])
	var dists: Array = []
	for j in range(lots.size()):
		if j == idx:
			continue
		var o: Array = lots[j]["center"]
		var dx := float(o[0]) - cx
		var dz := float(o[1]) - cz
		dists.append([dx * dx + dz * dz, j])
	dists.sort_custom(func(a, b):
		if absf(float(a[0]) - float(b[0])) > 1e-9:
			return float(a[0]) < float(b[0])
		return int(a[1]) < int(b[1]))
	var out: Array = []
	for i in range(mini(k, dists.size())):
		out.append(int(dists[i][1]))
	return out


static func has_conflict(lots: Array, idx: int, combo: Array, neighbors_cache: Array, k: int) -> bool:
	for j in neighbors_cache[idx]:
		if combo == combo_of(lots[int(j)]):
			return true
	return false


static func build_layout(cfg: Dictionary) -> Dictionary:
	var lots := _build_lots(cfg)
	var seed_value := int(cfg.get("seed", 0))
	var rng_pal := make_rng(seed_value, 11)
	var rng_state := make_rng(seed_value, 23)
	var rng_details := make_rng(seed_value, 37)
	var details_all: Array = cfg.get("details", [])
	var states_all: Array = cfg.get("states", [])
	var dmin := int(cfg.get("rules", {}).get("details_min", 8))
	var dmax := int(cfg.get("rules", {}).get("details_max", 11))
	var k := int(cfg.get("rules", {}).get("anti_repetition_neighbors", 8))
	# Paletas y estados por lote (orden fijo).
	for i in range(lots.size()):
		var lot: Dictionary = lots[i]
		var d := district_of(cfg, str(lot["district"]))
		var pals: Array = d.get("palettes", [])
		var pal_id := str(pals[rng_pal.randi_range(0, maxi(0, pals.size() - 1))])
		lot["palette"] = pal_id
		var roll := rng_state.randi_range(0, 99)
		var st: String = "nuevo"
		if roll < 30:
			st = "nuevo"
		elif roll < 55:
			st = "envejecido"
		elif roll < 75:
			st = "restaurado"
		elif roll < 90:
			st = "musgo"
		else:
			st = "tejado_roto"
		if states_all.size() > 0 and not states_all.has(st):
			st = str(states_all[0])
		lot["state"] = st
		# Detalles distintos (8 a 11) barajados con la semilla.
		var pool: Array = []
		for dn in details_all:
			pool.append(str(dn))
		# Fisher-Yates determinista.
		for a in range(pool.size() - 1, 0, -1):
			var b := rng_details.randi_range(0, a)
			var tmp = pool[a]
			pool[a] = pool[b]
			pool[b] = tmp
		var nd := rng_details.randi_range(dmin, dmax)
		nd = mini(nd, pool.size())
		lot["details"] = pool.slice(0, nd)
		_apply_variant(cfg, lot)
		lot.erase("_axis")
	# Cache de 8 vecinas mas cercanas.
	var neighbors_cache: Array = []
	for i in range(lots.size()):
		neighbors_cache.append(nearest_indices(lots, i, k))
	# Pasada anti-repeticion: si coincide con una vecina, avanza la variante.
	for i in range(lots.size()):
		var lot: Dictionary = lots[i]
		var changed := false
		for attempt in range(10):
			if not has_conflict(lots, i, combo_of(lot), neighbors_cache, k):
				break
			lot["variant"] = (int(lot["variant"]) % 10) + 1
			_apply_variant(cfg, lot)
			changed = true
		if changed and has_conflict(lots, i, combo_of(lot), neighbors_cache, k):
			for attempt in range(10):
				lot["type"] = (int(lot["type"]) % 5) + 1
				_apply_variant(cfg, lot)
				if not has_conflict(lots, i, combo_of(lot), neighbors_cache, k):
					break
	# Cobertura de las 50 combinaciones tipo x variante.
	var combo_used := {}
	var combo_count := {}
	for lot in lots:
		var key := [int(lot["type"]), int(lot["variant"])]
		combo_used[key] = true
		combo_count[key] = int(combo_count.get(key, 0)) + 1
	var missing: Array = []
	for t in range(1, 6):
		for v in range(1, 11):
			if not combo_used.has([t, v]):
				missing.append([t, v])
	for need in missing:
		var done := false
		# Primero un lote del mismo tipo con variante repetida.
		for pass_same in [true, false]:
			for i in range(lots.size()):
				if done:
					break
				var lot: Dictionary = lots[i]
				if pass_same and int(lot["type"]) != int(need[0]):
					continue
				var cur := [int(lot["type"]), int(lot["variant"])]
				if cur == need or int(combo_count.get(cur, 0)) <= 1:
					continue
				var old_type := int(lot["type"])
				var old_variant := int(lot["variant"])
				var old_traits: Array = lot.get("traits", []).duplicate()
				var old_name := str(lot.get("variant_name", ""))
				var old_roof := str(lot.get("roof", ""))
				var old_storeys := int(lot.get("storeys", 1))
				var old_bays := int(lot.get("bays", 3))
				lot["type"] = int(need[0])
				lot["variant"] = int(need[1])
				_apply_variant(cfg, lot)
				if has_conflict(lots, i, combo_of(lot), neighbors_cache, k):
					lot["type"] = old_type
					lot["variant"] = old_variant
					lot["traits"] = old_traits
					lot["variant_name"] = old_name
					lot["roof"] = old_roof
					lot["storeys"] = old_storeys
					lot["bays"] = old_bays
					continue
				combo_count[cur] = int(combo_count[cur]) - 1
				var nk := [int(need[0]), int(need[1])]
				combo_count[nk] = int(combo_count.get(nk, 0)) + 1
				combo_used[nk] = true
				done = true
	# Recuento final.
	var conflicts := 0
	for i in range(lots.size()):
		if has_conflict(lots, i, combo_of(lots[i]), neighbors_cache, k):
			conflicts += 1
	var variants_used := {}
	for lot in lots:
		variants_used["%d_%d" % [int(lot["type"]), int(lot["variant"])]] = true
	var per_district := {}
	for lot in lots:
		per_district[str(lot["district"])] = int(per_district.get(str(lot["district"]), 0)) + 1
	return {
		"lots": lots,
		"conflicts": conflicts,
		"variants_used": variants_used.size(),
		"missing_variants": missing,
		"per_district": per_district,
		"neighbors": k,
	}


static func sha256_text(text: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(text.to_utf8_buffer())
	return ctx.finish().hex_encode()


static func canonical(data) -> String:
	return JSON.stringify(data, "", true)
