shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform float ready = 1.0;
varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	float r = length(at);
	float soft = fwidth(r) + 0.001;
	float band = smoothstep(0.68, 0.68 + soft, r) * (1.0 - smoothstep(0.80 - soft, 0.80, r));
	float turn = atan(at.x, -at.y) / TAU + 0.5;
	float on = step(turn, ready);
	ALBEDO = mix(vec3(0.25, 0.35, 0.5), vec3(0.62, 0.88, 1.0), on);
	ALPHA = band * mix(0.35, ready >= 1.0 ? 0.9 : 0.7, on);
}
