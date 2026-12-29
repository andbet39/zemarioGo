shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Il lago: sotto la superficie c'è una copia capovolta dello sfondo, qui
// la si increspa e si aggiunge il luccichio del sole.

#include "dusk.gdshaderinc"

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.80, 0.70, 0.86);

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float distance_to_camera = length(world_position - CAMERA_POSITION_WORLD);
	vec2 p = world_position.xz;
	float slow = value_noise(p * vec2(0.22, 0.7) + vec2(TIME * 0.12, TIME * 0.25));
	float fast = value_noise(p * vec2(0.8, 2.6) - vec2(TIME * 0.3, TIME * 0.55));
	float wave = (slow - 0.5) + (fast - 0.5) * 0.6;
	float fade = clamp(26.0 / distance_to_camera, 0.0, 1.0);
	vec2 uv = SCREEN_UV + vec2(wave * 0.006, wave * 0.022) * fade;
	vec3 reflected = textureLod(screen_texture, uv, 1.0).rgb;

	vec3 ray = normalize(world_position - CAMERA_POSITION_WORLD);
	float azimuth = atan(ray.x, -ray.z) - atan(SUN_DIR.x, -SUN_DIR.z);
	float path = exp(-pow(azimuth / 0.07, 2.0));
	float sparkle = smoothstep(0.62, 0.92, value_noise(p * vec2(1.1, 3.4) + vec2(TIME * 0.5, -TIME * 0.9)));
	ALBEDO = reflected * tint + SUN_COLOR * sparkle * (path * 2.2 + 0.05);
	float moon_azimuth = atan(ray.x, -ray.z) - atan(MOON_DIR.x, -MOON_DIR.z);
	ALBEDO += vec3(0.5, 0.62, 1.0) * sparkle * exp(-pow(moon_azimuth / 0.05, 2.0)) * smoothstep(0.55, 1.0, dusk_night);
}
