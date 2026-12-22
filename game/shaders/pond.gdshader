shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
// Agua pixel-art para el estanque: franjas de profundidad, olas, destellos y espuma en la orilla.
uniform vec3 deep_color : source_color = vec3(0.07, 0.27, 0.40);
uniform vec3 mid_color : source_color = vec3(0.13, 0.45, 0.54);
uniform vec3 shallow_color : source_color = vec3(0.38, 0.70, 0.66);
uniform vec3 foam_color : source_color = vec3(0.87, 0.95, 0.96);
uniform vec3 glint_color : source_color = vec3(1.0, 0.98, 0.86);
uniform float wave_speed = 0.55;
uniform float wind = 0.0;
uniform float brightness = 1.0;
uniform float freeze = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float d = length(uv);
	if (d > 1.0) discard;
	// cuadricula "pixelada" para que se lea como pixel-art
	vec2 q = floor(uv * 30.0) / 30.0;
	float t = TIME * wave_speed * (1.0 + wind * 0.8) * (1.0 - freeze * 0.8);
	float w1 = noise(q * 3.2 + vec2(t * 0.35, t * 0.22));
	float w2 = noise(q * 6.5 - vec2(t * 0.5, -t * 0.31));
	float wave = w1 * 0.65 + w2 * 0.35;
	// profundidad en bandas
	float depth = clamp(1.0 - d * 1.05 + (wave - 0.5) * 0.38, 0.0, 1.0);
	float band = floor(depth * 5.0 + 0.5) / 5.0;
	vec3 col = mix(shallow_color, mid_color, smoothstep(0.0, 0.5, band));
	col = mix(col, deep_color, smoothstep(0.5, 1.0, band));
	// ondulacion de brillo por bandas
	float shimmer = step(0.62, wave) * 0.10;
	col += vec3(shimmer * 0.8, shimmer * 0.9, shimmer);
	// destellos del sol
	float glint = step(0.93, noise(q * 15.0 + vec2(t * 1.3, -t * 0.8)));
	col = mix(col, glint_color, glint * (0.4 + 0.5 * smoothstep(0.35, 1.0, depth)));
	// espuma en la orilla (onda poligonal)
	float ang = atan(uv.y, uv.x);
	float edge = 0.85 + 0.045 * sin(ang * 7.0 + t * 1.4) + 0.02 * sin(ang * 13.0 - t * 2.1);
	float foam = smoothstep(edge - 0.04, edge, d) * step(0.0, 1.0);
	foam *= step(0.32, noise(q * 10.0 + vec2(t * 0.6, 0.0)));
	col = mix(col, foam_color, foam * 0.85);
	// hielo y nieve sobre el agua
	float ang2 = atan(uv.y, uv.x);
	float ice_edge = 0.55 + 0.18 * sin(ang2 * 4.0 + 0.7) + 0.1 * sin(ang2 * 9.0);
	float ice = smoothstep(ice_edge, ice_edge + 0.18, freeze) * 0.85;
	col = mix(col, vec3(0.82, 0.90, 0.95), clamp(freeze * 0.5 + ice * 0.5, 0.0, 0.92));
	ALBEDO = col * brightness;
}
