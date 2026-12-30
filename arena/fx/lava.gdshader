shader_type spatial;
// Quello che si vede nelle fughe, e nell'abisso attorno. `wave` è un'onda di calore che parte dal centro.
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float now = 0.0;
uniform float heat = 0.3;
uniform float scale = 0.12;
uniform vec2 wave_at = vec2(0.0);
uniform float wave = 100.0;
uniform float far = 60.0;
uniform float dim = 1.0;
uniform vec3 night : source_color = vec3(0.06, 0.02, 0.09);
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = at * scale;
	float a = texture(noise, p + vec2(now * 0.012, now * 0.02)).r;
	float n = texture(noise, p * 1.7 + a * 0.35 - vec2(now * 0.02, 0.0)).g;
	float ring = smoothstep(3.5, 0.0, abs(length(at - wave_at) - wave)) * exp(-wave * 0.06);
	float h = clamp(heat + ring, 0.0, 1.6);
	float v = clamp(n * 0.75 + a * 0.5 - 0.62 + h * 0.62, 0.0, 1.0);
	vec3 color = mix(night, vec3(0.55, 0.03, 0.02), smoothstep(0.05, 0.35, v));
	color = mix(color, vec3(1.7, 0.42, 0.05), smoothstep(0.30, 0.62, v));
	color = mix(color, vec3(2.4, 1.7, 0.8), smoothstep(0.68, 1.0, v));
	ALBEDO = mix(color, night, smoothstep(far * 0.35, far, length(at))) * dim;
}
