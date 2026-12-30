shader_type spatial;
// Una palla di fuoco: si gonfia, si buca e finisce in cenere.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "swarm.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 hot_color : source_color = vec3(1.0, 0.93, 0.66);
uniform vec3 mid_color : source_color = vec3(1.0, 0.45, 0.07);
uniform vec3 low_color : source_color = vec3(0.62, 0.06, 0.03);
uniform vec3 ash_color : source_color = vec3(0.075, 0.045, 0.085);
varying vec3 ball;
varying float time;
varying float seed;

void vertex() {
	float age = now - MODEL_MATRIX[1].x;
	time = age / MODEL_MATRIX[1].y;
	seed = COLOR.a;
	ball = VERTEX;
	if (time < 0.0 || time >= 1.0) {
		VERTEX = SWARM_AWAY;
	} else {
		vec3 at = swarm_fly(MODEL_MATRIX[3].xyz, MODEL_MATRIX[0].xyz, MODEL_MATRIX[2].x, MODEL_MATRIX[2].y, age);
		float grow = 1.0 - pow(1.0 - time, 5.0);
		float bump = textureLod(noise, ball.xy * 0.45 + vec2(seed * 7.0, seed * 3.0 - age * 0.35) + ball.z * 0.2, 1.0).r;
		float size = MODEL_MATRIX[1].z * (0.25 + 0.75 * grow);
		VERTEX = (VIEW_MATRIX * vec4(at + ball * size * (0.72 + 0.62 * bump), 1.0)).xyz;
		NORMAL = normalize((VIEW_MATRIX * vec4(ball, 0.0)).xyz);
	}
}

void fragment() {
	// Dal lato di chi guarda, così le nuvole restano tonde.
	vec3 face = normalize(NORMAL);
	vec2 at = face.xy * (0.34 - face.z * 0.10) + vec2(seed * 5.0, seed * 9.0 - time * 0.22);
	float n = texture(noise, at).r * 0.75 + texture(noise, at * 2.1).g * 0.25;
	float hole = smoothstep(0.30, 1.0, time);
	if (n < hole * 0.95) {
		discard;
	}
	float edge = 1.0 - smoothstep(0.0, 0.10, n - hole * 0.95);
	float heat = clamp(1.25 - time * 2.4 + (n - 0.5) * 1.1 + max(face.z, 0.0) * 0.35 + face.y * 0.12, 0.0, 1.0);
	vec3 color = mix(ash_color, low_color * 1.3, smoothstep(0.02, 0.28, heat));
	color = mix(color, mid_color * 1.9, smoothstep(0.24, 0.55, heat));
	color = mix(color, hot_color * 2.6, smoothstep(0.62, 0.92, heat));
	ALBEDO = mix(color, mid_color * 2.0, edge * (1.0 - time) * 1.2);
}
