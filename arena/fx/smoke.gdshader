shader_type spatial;
// Polvere e fumo: sbuffi tondi, chiari in alto, che si sfilacciano.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "swarm.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec4 tint;
varying float time;

void vertex() {
	float age = now - MODEL_MATRIX[1].x;
	time = age / MODEL_MATRIX[1].y;
	tint = COLOR;
	if (time < 0.0 || time >= 1.0) {
		VERTEX = SWARM_AWAY;
	} else {
		vec3 at = swarm_fly(MODEL_MATRIX[3].xyz, MODEL_MATRIX[0].xyz, MODEL_MATRIX[2].x, MODEL_MATRIX[2].y, age);
		at.y = max(at.y, 0.25);
		float size = MODEL_MATRIX[1].z * (0.45 + 0.9 * (1.0 - pow(1.0 - time, 3.0)));
		float turn = COLOR.a * 6.28 + age * MODEL_MATRIX[2].z;
		vec2 p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy;
		VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz + vec3(p * size, 0.2);
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = texture(noise, UV * 0.42 + vec2(tint.a * 7.0, tint.a * 3.0) + time * 0.05).r;
	float body = 1.0 - length(p) - (1.0 - n) * 0.55;
	float shape = smoothstep(0.0, 0.10, body - time * 0.42);
	ALBEDO = tint.rgb * mix(0.55, 1.35, smoothstep(0.1, 0.8, n + body * 0.5));
	ALPHA = shape * 0.72 * (1.0 - smoothstep(0.55, 1.0, time));
}
