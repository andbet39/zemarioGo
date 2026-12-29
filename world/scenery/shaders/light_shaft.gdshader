shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Lama di sole che entra da una finestra, con la polvere che vi galleggia.

#include "dusk.gdshaderinc"

uniform float strength = 0.34;
uniform float slant = 2.6;

void vertex() {
	VERTEX.x += UV.y * slant;
	VERTEX.x *= 1.0 + UV.y * 0.12;
	VERTEX.z += UV.y * 1.6;
}

void fragment() {
	float sides = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);
	float length_fade = pow(1.0 - UV.y, 1.3) * smoothstep(0.0, 0.16, UV.y);
	float dust = 0.72 + 0.5 * value_noise(vec2(UV.x * 5.0 + TIME * 0.05, UV.y * 9.0 - TIME * 0.12));
	ALBEDO = BACK_COLOR * strength * sides * length_fade * dust;
}
