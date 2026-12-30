shader_type spatial;
// La sagoma dell'eroe dove qualcosa lo copre.
render_mode unshaded, blend_mix, depth_draw_never, depth_test_inverted, shadows_disabled, fog_disabled;

void vertex() {
	// Si confronta come se fosse due metri più vicino: solo il boss davanti lo copre, non le sue stesse braccia.
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 here = PROJECTION_MATRIX * view;
	vec4 near = PROJECTION_MATRIX * (view + vec4(0.0, 0.0, 2.0, 0.0));
	POSITION = vec4(here.xy, near.z / near.w * here.w, here.w);
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.2);
	ALBEDO = mix(vec3(0.08, 0.30, 0.62), vec3(0.6, 0.9, 1.0), rim);
	ALPHA = 0.45 + 0.45 * rim;
}
