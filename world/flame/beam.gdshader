shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Il fascio del faro: un cono di luce con la nebbia che gli scorre dentro.

#include "res://world/scenery/shaders/dusk.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0, 0.72, 0.36);
uniform float strength = 0.0;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Pieno al centro del cono, morbido verso i bordi.
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float core = pow(facing, 2.2);
	float away = UV.y * 2.0;
	float fade = pow(clamp(1.0 - away, 0.0, 1.0), 1.7) * smoothstep(0.0, 0.02, away);
	float mist = 0.55 + 0.8 * fbm(place.xy * 0.13 + vec2(TIME * 0.12, 0.0));
	ALBEDO = color * strength * core * fade * mist;
}
