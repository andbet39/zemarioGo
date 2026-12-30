shader_type spatial;
// Lingue di fuoco: la forma viene da Blender (rosso del colore = altezza, verde = numero a caso), qui ondeggiano e si bucano.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float now = 0.0;
uniform float power = 1.0;
uniform float sway = 0.32;
uniform vec3 hot_color : source_color = vec3(1.0, 0.90, 0.55);
uniform vec3 mid_color : source_color = vec3(1.0, 0.42, 0.06);
uniform vec3 low_color : source_color = vec3(0.75, 0.07, 0.03);
varying float high;
varying float seed;
varying vec3 shape;

void vertex() {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	high = pow(COLOR.r, 1.0 / 2.2);
	seed = pow(COLOR.g, 1.0 / 2.2);
#else
	high = COLOR.r;
	seed = COLOR.g;
#endif
	shape = VERTEX;
	float t = now * 3.4 + seed * 20.0;
	vec3 wave = vec3(sin(t - high * 4.0), 0.35 * sin(t * 1.7), cos(t * 0.8 - high * 3.0)) * sway * high * high;
	VERTEX += wave * power + NORMAL * 0.05 * sin(t * 2.3 + high * 9.0);
}

void fragment() {
	float n = texture(noise, vec2(shape.x * 0.55 + shape.z * 0.4 + seed * 3.0, shape.y * 0.32 - now * 0.85)).r;
	float cut = high * 0.98 - (power - 1.0) * 0.4;
	if (n < cut - 0.12) {
		discard;
	}
	float heat = clamp(n - cut + 0.55 + max(dot(NORMAL, VIEW), 0.0) * 0.25, 0.0, 1.0);
	vec3 color = mix(low_color * 1.2, mid_color * 1.35, smoothstep(0.42, 0.72, heat));
	ALBEDO = mix(color, hot_color * 1.7, smoothstep(0.84, 1.06, heat + (1.0 - high) * 0.12)) * (0.6 + 0.4 * power);
}
