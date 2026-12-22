shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Charco de lluvia: refleja el cielo, se muestra segun lo mojado que este el suelo
// y dibuja ondas que salen de los puntos donde caen las gotas.
uniform float wet = 0.0;
uniform float brightness = 1.0;
uniform vec3 water_color : source_color = vec3(0.16, 0.23, 0.32);
uniform vec3 sky_color : source_color = vec3(0.55, 0.66, 0.78);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float ripple_ring(vec2 uv, float t) {
	vec2 cell = floor(uv);
	vec2 f = fract(uv);
	float acc = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 h = hash2(c);
			float rate = 0.55 + h.x * 0.55;
			float phase = fract(t * rate * 0.35 + h.y);
			vec2 center = vec2(float(x), float(y)) + 0.2 + h * 0.6;
			float d = length(f - center);
			float r = phase * 0.62;
			float ring = smoothstep(0.09, 0.02, abs(d - r)) * (1.0 - phase);
			acc += ring;
		}
	}
	return acc;
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float d = length(uv);
	if (d > 1.0) discard;
	// borde irregular del charco
	float wobble = 0.07 * sin(atan(uv.y, uv.x) * 5.0 + 1.3) + 0.05 * sin(atan(uv.y, uv.x) * 9.0);
	float edge = smoothstep(1.0, 0.62, d + wobble);
	vec3 col = mix(water_color, sky_color, 0.32 + 0.3 * (1.0 - d));
	// ondas de las gotas
	float t = TIME * (0.6 + 0.6 * wet);
	float rings = ripple_ring(UV * 5.0 + vec2(3.1, 7.7), t);
	rings += ripple_ring(UV * 8.0 + vec2(11.3, 2.9), t * 1.3) * 0.7;
	col = mix(col, vec3(0.86, 0.93, 1.0), clamp(rings, 0.0, 1.0) * 0.75);
	// borde oscuro humedo
	col *= brightness;
	ALBEDO = col;
	ALPHA = edge * clamp(wet, 0.0, 1.0) * 0.86;
}
