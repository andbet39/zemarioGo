shader_type spatial;
// Onda d'urto: un anello di luce che corre sul pavimento.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "swarm.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float energy = 2.4;
varying vec4 tint;
varying float time;
varying vec2 place;

void vertex() {
	float age = now - MODEL_MATRIX[1].x;
	time = age / MODEL_MATRIX[1].y;
	tint = COLOR;
	if (time < 0.0 || time >= 1.0) {
		VERTEX = SWARM_AWAY;
	} else {
		vec3 at = MODEL_MATRIX[3].xyz + vec3(VERTEX.x, 0.0, VERTEX.z) * MODEL_MATRIX[1].z * 2.0;
		place = at.xz;
		VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float front = 1.0 - pow(1.0 - time, 3.2);
	float angle = atan(p.y, p.x) / TAU;
	float n = texture(noise, vec2(angle * 3.0 + tint.a, r * 0.8 - time * 0.5)).g;
	float width = mix(0.30, 0.10, time);
	float band = smoothstep(front - width, front, r) * (1.0 - smoothstep(front, front + 0.012, r));
	float rim = smoothstep(front - 0.035, front - 0.008, r) * (1.0 - smoothstep(front, front + 0.012, r));
	float left = 1.0 - time;
	ALBEDO = mix(tint.rgb, vec3(1.0), rim * 0.65) * energy;
	ALPHA = clamp(band * band * (0.25 + n) * 0.9 + rim, 0.0, 1.0) * left * left * (1.0 - smoothstep(0.985, 1.0, r)) * (1.0 - smoothstep(13.8, 15.6, length(place)));
}
