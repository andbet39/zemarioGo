shader_type spatial;
// Un pezzo di sole che cade: crosta nera e crepe bianche.
render_mode unshaded, shadows_disabled, fog_disabled;
#include "res://world/scenery/shaders/paint.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float now = 0.0;
varying vec3 paint;
varying float ember;
varying vec3 shape;

void vertex() {
	paint = vertex_paint(COLOR.rgb);
	ember = 1.0 - COLOR.a;
	shape = VERTEX;
}

void fragment() {
	float n = texture(noise, shape.xy * 0.8 + vec2(0.0, now * 0.4)).g;
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 1.6);
	ALBEDO = paint * 0.6 + mix(vec3(1.0, 0.25, 0.03), vec3(1.0, 0.85, 0.5), ember) * (ember * 2.6 + n * 0.5) + vec3(1.0, 0.35, 0.06) * rim * 1.8;
}
