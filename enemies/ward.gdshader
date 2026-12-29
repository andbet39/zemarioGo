shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// La luce che protegge il guardiano: un guscio sottile, percorso da segni che salgono. Finché c'è, è inutile colpirlo.

#include "res://world/scenery/shaders/dusk.gdshaderinc"

instance uniform float power = 0.0;
instance uniform float hit = 0.0;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.6);
	float turn = atan(at.x, at.z);
	float flow = value_noise(vec2(turn * 5.0, at.y * 3.0 - TIME * 1.1));
	float thread = smoothstep(0.06, 0.0, abs(flow - 0.5)) * 0.35;
	float fade = smoothstep(-1.35, -0.7, at.y);
	ALBEDO = mix(vec3(1.0, 0.52, 0.16), vec3(1.0, 0.9, 0.7), hit) * (rim * 0.8 + thread * (0.35 + rim) + hit * (0.35 + rim)) * power * fade;
}
