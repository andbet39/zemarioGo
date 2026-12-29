shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Cose che fanno luce da sole: fiamme di candela e vetri con il tramonto dietro.

#include "paint.gdshaderinc"

uniform float strength = 2.0;
uniform float flicker = 0.0;

varying vec3 paint;

void vertex() {
	paint = vertex_paint(COLOR.rgb);
	vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float beat = sin(TIME * 11.0 + place.x * 9.0 + place.z * 5.0) + 0.6 * sin(TIME * 23.0 + place.x * 4.0);
	paint *= 1.0 + flicker * beat * 0.2;
	VERTEX.x += flicker * beat * 0.008;
}

void fragment() {
	ALBEDO = paint * strength;
}
