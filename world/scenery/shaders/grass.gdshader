shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Fili d'erba: ondeggiano al vento e si piegano al passaggio dell'eroe.

#include "dusk.gdshaderinc"
#include "paint.gdshaderinc"

global uniform vec3 hero_position;
global uniform float wind_now;
uniform vec3 root_color : source_color = vec3(0.04, 0.10, 0.10);
uniform vec3 tip_color : source_color = vec3(0.42, 0.44, 0.20);

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 origin = MODEL_MATRIX[3].xyz;
	float bend = UV.y * UV.y;
	float gust = sin(TIME * 1.6 + origin.x * 0.45) * 0.6 + sin(TIME * 3.9 + origin.x * 1.7 + origin.z) * 0.25;
	// Con la raffica i fili si coricano e fremono.
	float shiver = 0.8 + 0.2 * sin(TIME * 17.0 + origin.x * 2.3 + origin.z);
	world.x += ((0.12 + gust * 0.16) * (1.0 - abs(wind_now) * 0.7) + wind_now * 0.75 * shiver) * bend;
	world.y -= abs(wind_now) * 0.22 * bend;
	vec2 away = origin.xy - hero_position.xy;
	float push = smoothstep(1.3, 0.0, length(away)) * bend;
	world.x += sign(away.x) * push * 0.45;
	world.y -= push * 0.25;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	NORMAL = (inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

void fragment() {
	vec3 color = mix(root_color, tip_color, UV.y) * vertex_factor(COLOR.rgb);
	ALBEDO = color;
	BACKLIGHT = color * 0.9;
	EMISSION = SUN_COLOR * color * smoothstep(0.55, 1.0, UV.y) * 0.8;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
