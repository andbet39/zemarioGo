shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// Il taglio frontale: si vede cosa c'è sotto, sempre meno man mano che si scende.

#include "res://world/scenery/shaders/dusk.gdshaderinc"
#include "res://world/water/shaders/water_color.gdshaderinc"

uniform float height = 18.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float depth = UV.y * height;
	float deep = clamp(depth / 10.0, 0.0, 1.0);
	vec3 c = mix(vec3(0.035, 0.30, 0.36), vec3(0.006, 0.055, 0.13), pow(deep, 0.6));
	float shaft = value_noise(vec2((at.x + depth * 0.4) * 0.8 + TIME * 0.12, TIME * 0.18));
	c += vec3(0.10, 0.45, 0.45) * smoothstep(0.58, 0.95, shaft) * exp(-depth * 0.4) * 0.45;
	ALPHA = mix(0.36, 0.78, pow(deep, 0.75));
	ALBEDO = water_paint(c, ALPHA, 0.9);
}
