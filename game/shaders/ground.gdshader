shader_type spatial;
render_mode blend_mix;
// Suelo con clima: mezcla progresiva entre la textura normal y su version nevada,
// y oscurece/brilla con la lluvia. Proyeccion triplanar en coordenadas del mundo.
uniform sampler2D base_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D snow_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float tex_scale = 0.42;
uniform float roughness_base = 0.9;
uniform float snow = 0.0;
uniform float wet = 0.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 sample_tri(sampler2D tex, vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(6.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	vec3 cx = texture(tex, p.zy * tex_scale).rgb;
	vec3 cy = texture(tex, p.xz * tex_scale).rgb;
	vec3 cz = texture(tex, p.xy * tex_scale).rgb;
	return cx * w.x + cy * w.y + cz * w.z;
}

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec3 n = abs(wnrm);
	vec3 p = wpos;
	vec3 base = sample_tri(base_tex, p, n) * tint;
	vec3 snowy = sample_tri(snow_tex, p, n);
	// la nieve asoma primero en manchas y luego cubre todo el suelo
	float patch = vnoise(p.xz * 0.42) * 0.65 + vnoise(p.xz * 1.55) * 0.35;
	float k = clamp(snow * 1.85 - (1.0 - patch) * 0.85, 0.0, 1.0);
	vec3 col = mix(base, snowy, k);
	// mojado: mas oscuro y con brillo
	col *= mix(1.0, 0.72, wet);
	ALBEDO = col;
	ROUGHNESS = mix(roughness_base, 0.28, wet);
	METALLIC = 0.0;
}
