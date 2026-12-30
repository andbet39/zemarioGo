shader_type spatial;
// Braci e anime: puntini che danzano. Con `homing` le anime tornano verso `target`.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "swarm.gdshaderinc"
uniform float energy = 2.0;
uniform float homing = 0.0;
uniform vec3 target = vec3(0.0);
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
		float seed = COLOR.a * 40.0;
		vec3 at = swarm_fly(MODEL_MATRIX[3].xyz, MODEL_MATRIX[0].xyz, MODEL_MATRIX[2].x, MODEL_MATRIX[2].y, age);
		at += vec3(sin(now * 2.1 + seed), 0.4 * sin(now * 1.7 + seed * 2.0), cos(now * 1.9 + seed * 1.3)) * 0.35 * (1.0 - homing);
		float pull = homing * smoothstep(0.25, 1.0, t);
		vec3 side = vec3(cos(seed), 0.6, sin(seed)) * sin(pull * PI) * 1.4;
		at = mix(at, target, pull * pull) + side;
		vec3 view = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
		float size = MODEL_MATRIX[1].z * mix(sqrt(clamp(left, 0.0, 1.0)), 1.0, homing) * (0.8 + 0.2 * sin(now * 19.0 + seed));
		VERTEX = view + vec3(VERTEX.xy * size, 0.0);
	}
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float core = smoothstep(0.45, 0.10, r);
	float halo = pow(clamp(1.0 - r, 0.0, 1.0), 2.2);
	ALBEDO = mix(tint.rgb, vec3(1.0), core * 0.8) * energy;
	ALPHA = clamp(core + halo * 0.6, 0.0, 1.0) * mix(smoothstep(0.0, 0.3, left) * smoothstep(1.0, 0.85, left), 1.0, homing);
}
