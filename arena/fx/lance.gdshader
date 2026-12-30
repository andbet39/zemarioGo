shader_type spatial;
// Lance di ossidiana: scattano fuori dal pavimento, restano un attimo e affondano.
render_mode diffuse_burley, skip_vertex_transform, cull_disabled;
#include "swarm.gdshaderinc"
#include "res://world/scenery/shaders/paint.gdshaderinc"
varying vec3 paint;
varying float heat;
varying float cold;

void vertex() {
	float age = now - MODEL_MATRIX[1].x;
	float life = MODEL_MATRIX[1].y;
	paint = vertex_paint(COLOR.rgb);
	heat = 1.0 - COLOR.a;
	if (age < 0.0 || age >= life) {
		VERTEX = SWARM_AWAY;
		NORMAL = vec3(0.0, 0.0, 1.0);
		cold = 1.0;
	} else {
		float t = clamp(age / 0.13, 0.0, 1.0);
		float up = 1.0 + 2.6 * pow(t - 1.0, 3.0) + 1.6 * pow(t - 1.0, 2.0);
		float down = smoothstep(life - 0.38, life, age);
		float turn = MODEL_MATRIX[2].z;
		vec3 axis = vec3(0.0, 1.0, 0.0);
		vec3 p = swarm_turn(VERTEX, axis, turn) * MODEL_MATRIX[1].z;
		p.y = p.y * up - down * 3.6 * MODEL_MATRIX[1].z;
		// Pendono verso dove corre il colpo.
		p.xz += MODEL_MATRIX[0].xz * max(p.y, 0.0);
		VERTEX = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + p, 1.0)).xyz;
		NORMAL = normalize((VIEW_MATRIX * vec4(swarm_turn(NORMAL, axis, turn), 0.0)).xyz);
		cold = clamp(age * 1.6, 0.0, 1.0);
	}
}

void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	ALBEDO = paint;
	EMISSION = vec3(1.0, 0.33, 0.05) * heat * mix(4.5, 0.8, cold) + vec3(0.55, 0.35, 1.0) * rim * 0.35 + vec3(1.0, 0.5, 0.15) * (1.0 - cold) * 0.55;
	ROUGHNESS = 0.32;
	SPECULAR = 0.7;
}
