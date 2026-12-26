shader_type spatial;
render_mode blend_mix, cull_disabled;
// Detalle de superficie para la ciudad rehecha de Valdoria.
// Las mallas fusionadas solo traen color de vertice (sRGB) y la categoria de superficie
// va codificada en el alfa del color (1..9). Aqui se anade textura triplanar, moteado,
// manchas y envejecido en coordenadas del mundo para que muros, suelos, tejados, maderas
// y copas no se vean como colores planos. Sin UV propias: todo usa la posicion del mundo.

uniform int forced_category = 0; // 0 = leer la categoria del alfa del vertice
uniform float roughness_base = 0.86;
uniform float metallic_base = 0.0;
uniform float specular_base = 0.22;
uniform float emission_energy = 0.0;
uniform vec3 emission_color = vec3(1.0, 0.77, 0.42);
uniform float detail = 1.0; // fuerza de texturas y patrones
uniform float mottle = 1.0; // fuerza de manchas, vetas y desgaste
uniform float saturation = 1.12;

uniform sampler2D tex_plaster : filter_nearest_mipmap, repeat_enable;
uniform sampler2D tex_stone : filter_nearest_mipmap, repeat_enable;
uniform sampler2D tex_cobble : filter_nearest_mipmap, repeat_enable;
uniform sampler2D tex_roof : filter_nearest_mipmap, repeat_enable;
uniform sampler2D tex_wood : filter_nearest_mipmap, repeat_enable;

varying vec3 wpos;
varying vec3 wnrm;
varying vec3 vcol;
varying float vcat;

float lum3(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm2(vec2 p) {
	return 0.62 * vnoise(p) + 0.38 * vnoise(p * 2.07 + vec2(11.7, 5.3));
}

vec3 tri(sampler2D t, vec3 p, vec3 w, float s) {
	return texture(t, p.zy * s).rgb * w.x + texture(t, p.xz * s).rgb * w.y + texture(t, p.xy * s).rgb * w.z;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vcol = COLOR.rgb;
	vcat = COLOR.a;
}

void fragment() {
	vec3 p = wpos;
	vec3 an = abs(wnrm);
	vec3 w = pow(an, vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	float dt = clamp(detail, 0.0, 1.5);
	float mt = clamp(mottle, 0.0, 1.5);
	int cat = forced_category > 0 ? forced_category : int(floor(vcat * 10.0 + 0.5));
	vec3 col = vcol;
	float rough = roughness_base;
	float em_var = 1.0;

	if (cat == 1) {
		// Muro encalado: estuco, manchas grandes, veladuras de lluvia y tinte por zonas.
		float lm = lum3(tri(tex_plaster, p, w, 0.30)) / 0.886;
		float big = fbm2(vec2((p.x + p.z) * 0.47, p.y * 0.40) + vec2(2.3, 1.1));
		float streak = vnoise(vec2((p.x + p.z) * 1.35, p.y * 0.16) + vec2(9.0, 3.0));
		float rain = smoothstep(0.50, 0.90, streak);
		float k = mix(1.0, lm, 0.72 * dt) * (0.88 + 0.23 * big);
		col *= mix(1.0, k, mt);
		col *= mix(vec3(1.0), mix(vec3(0.955, 0.97, 1.0), vec3(1.04, 1.01, 0.94), big), mt);
		col *= 1.0 - 0.16 * rain * mt;
		// Tinte de barrio: crema, ocre o rosado lavanda en manchas amplias.
		float zone = vnoise(vec2(p.x * 0.05 + 3.0, p.z * 0.05) + vec2(p.y * 0.013, 0.0));
		vec3 zt = mix(vec3(1.055, 1.0, 0.90), vec3(0.965, 0.975, 1.045), smoothstep(0.30, 0.72, zone));
		float zone2 = vnoise(vec2(p.x * 0.075 + 17.0, p.z * 0.075 + 4.0));
		zt = mix(zt, vec3(1.045, 0.965, 0.975), smoothstep(0.70, 0.95, zone2));
		col *= mix(vec3(1.0), zt, mt);
	} else if (cat == 2) {
		// Piedra: adoquin en suelos, sillares en muros y zocalos, musgo y manchas.
		if (wnrm.y > 0.55) {
			float lf = lum3(tri(tex_cobble, p, w, 0.29)) / 0.533;
			float bigf = vnoise(p.xz * 0.19 + vec2(5.0, 2.0));
			float k = mix(1.0, lf, 0.72 * dt) * (0.89 + 0.18 * bigf);
			col *= mix(1.0, k, mt);
			float stain = smoothstep(0.62, 0.88, fbm2(p.xz * 0.31 + vec2(21.0, 7.0)));
			col = mix(col, col * vec3(0.82, 0.88, 0.78), 0.42 * stain * mt);
			col *= mix(vec3(1.0), mix(vec3(0.97, 0.98, 1.0), vec3(1.03, 1.0, 0.95), bigf), mt);
			rough = roughness_base - 0.08;
		} else {
			float lw = lum3(tri(tex_stone, p, w, 0.46)) / 0.590;
			float bigw = fbm2(vec2((p.x + p.z) * 0.41, p.y * 0.36) + vec2(7.1, 4.2));
			float k = mix(1.0, lw, 0.46 * dt) * (0.88 + 0.20 * bigw);
			col *= mix(1.0, k, mt);
			float stain2 = smoothstep(0.66, 0.90, vnoise(vec2((p.x + p.z) * 0.8, p.y * 0.26) + vec2(4.0, 8.0)));
			col = mix(col, col * vec3(0.84, 0.86, 0.80), 0.30 * stain2 * mt);
		}
	} else if (cat == 3) {
		// Madera lacada: veta, junta y brillo.
		float lw = lum3(tri(tex_wood, p, w, 1.0)) / 0.315;
		float grain = vnoise(vec2((p.x + p.z) * 11.0, p.y * 2.2) + vec2(4.0, 1.0));
		float k = mix(1.0, lw, 0.44 * dt) * (0.88 + 0.20 * grain);
		col *= mix(1.0, k, mt);
		rough = roughness_base + (grain - 0.5) * 0.12;
	} else if (cat == 4) {
		// Teja: filas de tejas, tono por zona y musgo.
		float lt = lum3(tri(tex_roof, p, w, 0.42)) / 0.452;
		float big = vnoise(p.xz * 0.23 + vec2(3.7, 9.2));
		float tile = vnoise(vec2((p.x + p.z) * 1.15, p.y * 0.9) + vec2(6.0, 2.0));
		float k = mix(1.0, lt, 0.88 * dt) * (0.88 + 0.20 * big) * (0.89 + 0.19 * tile);
		col *= mix(1.0, k, mt);
		float moss = smoothstep(0.58, 0.86, vnoise(p.xz * 0.36 + vec2(17.0, 5.0))) * 0.42 * mt;
		col = mix(col, col * vec3(0.78, 0.90, 0.70), moss);
		// Tinte de barrio: pizarra azul, teja calida o verdosa en manchas amplias.
		float zoneT = vnoise(p.xz * 0.055 + vec2(31.0, 12.0));
		vec3 rt = mix(vec3(0.89, 0.95, 1.07), vec3(1.06, 0.99, 0.88), smoothstep(0.25, 0.75, zoneT));
		float zoneT2 = vnoise(p.xz * 0.045 + vec2(5.0, 23.0));
		rt = mix(rt, vec3(0.90, 1.02, 0.94), smoothstep(0.68, 0.95, zoneT2));
		col *= mix(vec3(1.0), rt, mt);
		rough = roughness_base + (big - 0.5) * 0.14;
	} else if (cat == 5) {
		// Copas, flores y enredaderas: moteado de hojas y claros mas calidos.
		float c1 = fbm2(vec2(p.x + p.z * 0.77, p.y) * 2.0 + vec2(1.3, 4.1));
		float c2 = vnoise(vec2(p.x - p.z * 0.61, p.y * 1.3) * 6.2 + vec2(8.4, 2.6));
		float k = 0.80 + 0.30 * c1 + 0.22 * (c2 - 0.5);
		col *= mix(1.0, k, dt);
		vec3 warm = mix(vec3(0.86, 0.93, 0.99), vec3(1.10, 1.07, 0.88), smoothstep(0.22, 0.80, c1));
		col *= mix(vec3(1.0), warm, mt);
		rough = 0.85 + (c2 - 0.5) * 0.14;
	} else if (cat == 6) {
		// Celosia sin encender: papel con fibra y sombra suave.
		float f = fbm2(vec2((p.x + p.z) * 2.6, p.y * 2.4) + vec2(5.0, 3.0));
		col *= 0.92 + 0.14 * f * dt;
	} else if (cat == 7) {
		// Papel iluminado.
		float f = fbm2(vec2((p.x + p.z) * 2.8, p.y * 2.5) + vec2(2.0, 6.0));
		col *= 0.93 + 0.12 * f * dt;
		em_var = 0.90 + 0.18 * f;
	} else if (cat == 8) {
		// Farolillo encendido.
		float f = vnoise(vec2((p.x + p.z) * 4.2, p.y * 3.1) + vec2(3.0, 1.0));
		col *= 0.88 + 0.18 * f;
		em_var = 0.86 + 0.22 * f;
	}

	if (saturation != 1.0) {
		float l = lum3(col);
		col = mix(vec3(l), col, saturation);
	}
	col = clamp(col, 0.0, 1.0);
	ALBEDO = pow(col, vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = metallic_base;
	SPECULAR = specular_base;
	if (emission_energy > 0.0) {
		EMISSION = emission_color * emission_energy * em_var;
	}
}
