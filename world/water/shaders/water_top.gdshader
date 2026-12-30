shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, depth_draw_always;
// La superficie dell'acqua vicina: scura, con una rete di luce che si muove piano.

#include "res://world/scenery/shaders/dusk.gdshaderinc"
#include "res://world/water/shaders/water_color.gdshaderinc"

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = at.xz * vec2(0.5, 1.25);
	float a = value_noise(p + TIME * vec2(0.22, 0.10));
	float b = value_noise(p * 1.35 - TIME * vec2(0.16, 0.20) + 7.0);
	float net = smoothstep(0.075, 0.0, abs(a - b));
	vec3 c = mix(vec3(0.010, 0.085, 0.13), vec3(0.025, 0.20, 0.25), a);
	c += vec3(0.16, 0.62, 0.60) * net * 0.42;
	ALPHA = 0.84;
	ALBEDO = water_paint(c, ALPHA, 2.0);
}
