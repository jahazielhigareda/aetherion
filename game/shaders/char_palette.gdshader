shader_type spatial;
// Capas del aspecto nuevo (sprites 3D): billboard fijo en Y, pipeline transparente y
// sin escritura de profundidad. layer_bias (unidades de mundo hacia la cámara) separa
// las capas coplanares para que el orden sea estable (mayor = encima).
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled, blend_mix;
// Paleta de 3 tonos para las capas de creación de personaje (en gris) sobre sprites 3D.
// El UV del AnimatedSprite3D ya apunta a la celda de la hoja (textura completa en `tex`).
// color_mode: 0 = todo paleta de 3 tonos; 1 = paleta salvo píxeles con color (cuerpo con
// pantalón/botas); 2 = sin paleta, colores originales (ropa, equipo, armas).
uniform vec4 col_light : source_color = vec4(0.784, 0.784, 0.784, 1.0);
uniform vec4 col_mid : source_color = vec4(0.6, 0.6, 0.6, 1.0);
uniform vec4 col_dark : source_color = vec4(0.251, 0.251, 0.251, 1.0);
uniform int color_mode = 0;
uniform float layer_bias = 0.0;
uniform sampler2D tex : filter_nearest, repeat_disable;

varying vec4 v_mod;

vec3 to_linear(vec3 c) {
	return mix(pow((c + vec3(0.055)) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
}

void vertex() {
	v_mod = COLOR;
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec2 h2 = vec2(cam.x - origin.x, cam.z - origin.z);
	if (length(h2) > 0.0001) {
		h2 = normalize(h2);
		vec3 fwd = vec3(h2.x, 0.0, h2.y);
		vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), fwd));
		mat4 bb = mat4(
			vec4(right * length(MODEL_MATRIX[0].xyz), 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(fwd * length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(origin, 1.0)
		);
		mat4 mv = VIEW_MATRIX * bb;
		mv[3].z += layer_bias;
		MODELVIEW_MATRIX = mv;
		MODELVIEW_NORMAL_MATRIX = mat3(mv);
	}
}

void fragment() {
	vec4 t = texture(tex, UV);
	if (t.a < 0.5) {
		discard;
	}
	vec3 c = t.rgb;
	float mx = max(t.r, max(t.g, t.b));
	float mn = min(t.r, min(t.g, t.b));
	bool use_palette = color_mode == 0 || (color_mode == 1 && (mx - mn) < 0.03);
	if (use_palette) {
		if (t.r > 0.82) {
			c = col_light.rgb;
		} else if (t.r > 0.45) {
			c = col_mid.rgb;
		} else {
			c = col_dark.rgb;
		}
	} else {
		c = to_linear(c);
	}
	ALBEDO = c * v_mod.rgb;
	ALPHA = 1.0;
}
