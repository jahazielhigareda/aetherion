extends RefCounted
# Celdas de sprite con paleta para las vistas previas de interfaz (login y ventana de
# personaje). Aplica la misma regla que shaders/char_palette.gdshader sobre las hojas
# en gris: gris claro/medio/oscuro -> tono de la paleta; con passthrough conserva los
# píxeles con color (pantalón y botas del cuerpo).
# pal = [Color claro, Color medio, Color oscuro]. Devuelve siempre 32x32.

static var cache := {}


static func clear_cache() -> void:
	cache.clear()


static func _pal_key(pal: Array) -> String:
	return "%s|%s|%s" % [pal[0].to_html(), pal[1].to_html(), pal[2].to_html()]


static func cell(tex: Texture2D, col: int, row: int, pal: Array, passthrough: bool = false) -> Texture2D:
	if tex == null:
		return null
	var key := "%d|%d|%d|%s|%d" % [tex.get_instance_id(), col, row, _pal_key(pal), 1 if passthrough else 0]
	if cache.has(key):
		return cache[key]
	var img := tex.get_image()
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	var cell_img := img.get_region(Rect2i(col * 32, row * 32, 32, 32))
	var lc: Color = pal[0]
	var mc: Color = pal[1]
	var dc: Color = pal[2]
	for y in 32:
		for x in 32:
			var p := cell_img.get_pixel(x, y)
			if p.a < 0.01:
				continue
			var mx := maxf(p.r, maxf(p.g, p.b))
			var mn := minf(p.r, minf(p.g, p.b))
			if not passthrough or (mx - mn) < 0.03:
				var c: Color = lc if p.r > 0.82 else (mc if p.r > 0.45 else dc)
				cell_img.set_pixel(x, y, Color(c.r, c.g, c.b, p.a))
	var out := ImageTexture.create_from_image(cell_img)
	cache[key] = out
	return out
