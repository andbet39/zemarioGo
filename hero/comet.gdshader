shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Il dardo: una punta quasi bianca con la scia d'ambra che si sfilaccia. La testa è a destra (UV.x = 1).

#include "res://world/scenery/shaders/dusk.gdshaderinc"

uniform float strength = 2.2;

void fragment() {
	float back = 1.0 - UV.x;
	float torn = value_noise(vec2(back * 7.0 - TIME * 14.0, UV.y * 3.0)) - 0.5;
	float y = (UV.y - 0.5) * 2.0 + torn * back * 0.7;
	float body = 0.36 * pow(clamp(back * 9.0, 0.0, 1.0), 0.5) * pow(max(1.0 - back, 0.0), 0.8);
	float heat = clamp(1.0 - abs(y) / max(body, 0.001), 0.0, 1.0);
	vec3 c = mix(vec3(1.0, 0.36, 0.05), vec3(1.4, 1.05, 0.6), smoothstep(0.3, 0.95, heat) * (1.0 - back * 0.8));
	ALBEDO = c * strength * smoothstep(0.0, 0.5, heat) * smoothstep(1.0, 0.35, back);
}
