shader_type spatial;
// Il fendente: una falce di luce che corre lungo l'arco e lascia le sfilacciature.
// Colonna 0 (direzione, inclinazione, verso), colonna 1 (nascita, durata, raggio), colonna 2 (quanto arco, larghezza, -).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "swarm.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float energy = 1.9;
varying vec4 tint;
varying float time;

void vertex() {
	float age = now - MODEL_MATRIX[1].x;
	time = age / MODEL_MATRIX[1].y;
	tint = COLOR;
	if (time < 0.0 || time >= 1.0) {
		VERTEX = SWARM_AWAY;
	} else {
		float grow = MODEL_MATRIX[1].z * (0.82 + 0.24 * (1.0 - pow(1.0 - time, 3.0)));
		float arc = MODEL_MATRIX[2].x;
		float a = (UV.x - 0.5) * arc * MODEL_MATRIX[0].z;
		float moon = sin(clamp(UV.x, 0.0, 1.0) * PI);
		float r = 1.0 - (1.0 - UV.y) * MODEL_MATRIX[2].y * (0.15 + 0.85 * sqrt(moon));
		vec3 p = vec3(sin(a) * r, 0.0, cos(a) * r) * grow;
		// Inclinato attorno alla direzione del colpo, poi girato.
		p = swarm_turn(p, vec3(0.0, 0.0, 1.0), MODEL_MATRIX[0].y);
		p = swarm_turn(p, vec3(0.0, 1.0, 0.0), MODEL_MATRIX[0].x);
		VERTEX = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + p, 1.0)).xyz;
	}
}

void fragment() {
	// La testa corre veloce, la coda la insegue.
	float head = 1.0 - pow(1.0 - clamp(time * 1.9, 0.0, 1.0), 2.5);
	float tail = smoothstep(0.15, 1.0, time);
	float along = smoothstep(tail - 0.25, tail + 0.25, UV.x) * (1.0 - smoothstep(head, head + 0.06, UV.x));
	float n = texture(noise, vec2(UV.x * 0.9 - time * 0.7 + tint.a, UV.y * 0.55 + tint.a * 3.0)).g;
	float across = pow(UV.y, 1.8);
	float edge = smoothstep(0.80, 0.97, UV.y);
	float streak = smoothstep(time * 0.9 - 0.15, time * 0.9 + 0.35, n * 0.6 + across * 0.7);
	ALBEDO = mix(tint.rgb, vec3(1.0), clamp(edge * 0.75 + across * 0.2, 0.0, 1.0)) * energy;
	ALPHA = clamp((across * streak * 0.8 + edge) * along, 0.0, 1.0) * (1.0 - time * time);
}
