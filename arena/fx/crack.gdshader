shader_type spatial;
// Il pavimento spaccato: crepe che corrono fuori, roventi, e si spengono.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "swarm.gdshaderinc"
uniform sampler2D crack : filter_linear_mipmap, repeat_disable;
varying vec4 tint;
varying float time;
varying float age;
varying vec2 place;

void vertex() {
	age = now - MODEL_MATRIX[1].x;
	time = age / MODEL_MATRIX[1].y;
	tint = COLOR;
	if (time < 0.0 || time >= 1.0) {
		VERTEX = SWARM_AWAY;
	} else {
		float turn = COLOR.a * 6.28;
		vec2 p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xz * MODEL_MATRIX[1].z * 2.0;
		place = MODEL_MATRIX[3].xz + p;
		VERTEX = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + vec3(p.x, 0.0, p.y), 1.0)).xyz;
	}
}

void fragment() {
	vec3 c = texture(crack, UV).rgb;
	float shown = 1.0 - smoothstep(age * 9.0, age * 9.0 + 0.12, c.b);
	float heat = exp(-age * 1.5);
	float core = smoothstep(0.12, 0.45, c.r);
	vec3 fire = mix(tint.rgb * 1.4, vec3(1.0, 0.92, 0.72) * 2.4, smoothstep(0.35, 1.0, heat * c.r * 1.3));
	float lit = smoothstep(0.10, 0.45, heat);
	ALBEDO = mix(vec3(0.012, 0.006, 0.02), fire * (0.35 + 0.65 * lit), smoothstep(0.02, 0.35, heat));
	ALPHA = clamp(max(core * mix(0.55, 1.0, lit), c.g * heat * 0.75), 0.0, 1.0) * shown * (1.0 - smoothstep(0.55, 1.0, time)) * (1.0 - smoothstep(13.7, 14.1, length(place)));
}
