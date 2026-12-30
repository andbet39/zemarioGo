shader_type spatial;
// Scintille: strisce di luce lunghe quanto corrono.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "swarm.gdshaderinc"
uniform float energy = 3.0;
uniform float stretch = 0.045;
varying vec4 tint;
varying float left;

void vertex() {
	float age = now - MODEL_MATRIX[1].x;
	float t = age / MODEL_MATRIX[1].y;
	tint = COLOR;
	left = 1.0 - t;
	if (t < 0.0 || t >= 1.0) {
		VERTEX = SWARM_AWAY;
	} else {
		vec3 at = swarm_fly(MODEL_MATRIX[3].xyz, MODEL_MATRIX[0].xyz, MODEL_MATRIX[2].x, MODEL_MATRIX[2].y, age);
		vec3 before = swarm_fly(MODEL_MATRIX[3].xyz, MODEL_MATRIX[0].xyz, MODEL_MATRIX[2].x, MODEL_MATRIX[2].y, max(age - 0.016, 0.0));
		at.y = max(at.y, 0.05);
		before.y = max(before.y, 0.05);
		vec3 view = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
		vec3 run = (VIEW_MATRIX * vec4((at - before) / 0.016, 0.0)).xyz;
		float speed = length(run.xy);
		vec2 way = speed > 0.01 ? run.xy / speed : vec2(0.0, 1.0);
		float size = MODEL_MATRIX[1].z * (0.25 + 0.75 * left);
		VERTEX = view + vec3(way * VERTEX.y * (size + speed * stretch * (0.3 + 0.7 * left)) + vec2(-way.y, way.x) * VERTEX.x * size, 0.0);
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float body = clamp(1.0 - length(p), 0.0, 1.0);
	float core = clamp(1.0 - length(p * vec2(2.4, 1.2)), 0.0, 1.0);
	ALBEDO = mix(tint.rgb, vec3(1.0), core * 0.75) * energy;
	ALPHA = clamp(body * body + core, 0.0, 1.0) * smoothstep(0.0, 0.35, left);
}
