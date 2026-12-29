shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Nubi basse sulla mappa: coprono ciò che non si conosce ancora.

#include "dusk.gdshaderinc"

uniform vec3 color : source_color = vec3(0.17, 0.2, 0.44);
uniform float density = 0.8;
uniform vec2 drift = vec2(0.035, 0.012);

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 from_middle = (UV - 0.5) * 2.0;
	float far = length(from_middle);
	float shape = fbm(place * 0.23 + TIME * drift);
	float lit = fbm(place * 0.23 + TIME * drift + vec2(0.35, -0.5));
	ALBEDO = color * (0.5 + clamp((shape - lit) * 4.0 + 0.45, 0.0, 1.3));
	ALPHA = smoothstep(0.32, 0.72, shape + (1.0 - far) * 0.34 - 0.08) * smoothstep(1.0, 0.45, far) * density;
}
