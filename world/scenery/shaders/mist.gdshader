shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Banco di nebbia: un velo verticale che scorre piano e si dirada verso l'alto.

#include "dusk.gdshaderinc"

uniform vec3 color : source_color = vec3(0.32, 0.42, 0.85);
uniform float density = 0.5;
uniform float drift = 0.25;
uniform float grain = 0.09;

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy;
}

void fragment() {
	float up = 1.0 - UV.y;
	float slow = fbm(vec2(place.x * grain + TIME * drift * grain, place.y * grain * 2.8 - TIME * 0.02));
	float shape = smoothstep(0.28 + up * 0.42, 0.85, slow + (1.0 - up) * 0.22);
	float ends = smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
	ALBEDO = color * (0.55 + 0.6 * slow);
	ALPHA = shape * density * ends * smoothstep(0.0, 0.18, up) * smoothstep(1.0, 0.6, up);
}
