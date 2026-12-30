shader_type spatial;
// Pietre, ossa e teschi: volano, rimbalzano sul pavimento, rotolano e si consumano.
render_mode diffuse_burley, skip_vertex_transform;
#include "swarm.gdshaderinc"
#include "res://world/scenery/shaders/paint.gdshaderinc"
uniform float hot = 0.0;
varying vec3 paint;
varying float ember;

void vertex() {
	float age = now - MODEL_MATRIX[1].x;
	float t = age / MODEL_MATRIX[1].y;
	float seed = COLOR.a;
	paint = vertex_paint(COLOR.rgb);
	ember = 0.0;
	if (t < 0.0 || t >= 1.0) {
		VERTEX = SWARM_AWAY;
		NORMAL = vec3(0.0, 0.0, 1.0);
	} else {
		float g = MODEL_MATRIX[2].x;
		vec3 speed = MODEL_MATRIX[0].xyz;
		vec3 at = MODEL_MATRIX[3].xyz;
		float size = MODEL_MATRIX[1].z;
		float rest = size * 0.32;
		float pace = 1.0;
		float rolled = 0.0;
		float remains = age;
		float high = max(at.y, rest);
		float up = speed.y;
		for (int i = 0; i < 5; i++) {
			float fall = (up + sqrt(max(up * up + 2.0 * g * (high - rest), 0.0))) / g;
			float step_time = i == 4 ? 0.0 : min(remains, fall);
			at.xz += speed.xz * pace * step_time;
			rolled += step_time * pace;
			if (remains < fall || i == 4) {
				high = i == 4 ? rest : high + up * remains - 0.5 * g * remains * remains;
				break;
			}
			remains -= fall;
			up = (g * fall - up) * 0.38;
			high = rest;
			pace *= 0.52;
		}
		at.y = high;
		vec3 axis = normalize(vec3(swarm_hash(seed + 0.1), swarm_hash(seed + 0.2), swarm_hash(seed + 0.3)) - 0.5);
		float angle = seed * 50.0 + rolled * MODEL_MATRIX[2].z;
		float shrink = size * (1.0 - smoothstep(0.78, 1.0, t));
		VERTEX = (VIEW_MATRIX * vec4(at + swarm_turn(VERTEX, axis, angle) * shrink, 1.0)).xyz;
		NORMAL = normalize((VIEW_MATRIX * vec4(swarm_turn(NORMAL, axis, angle), 0.0)).xyz);
		ember = hot * exp(-age * 2.2);
	}
}

void fragment() {
	ALBEDO = paint;
	EMISSION = mix(vec3(1.0, 0.22, 0.03), vec3(1.0, 0.7, 0.25), ember) * ember * 3.0;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
