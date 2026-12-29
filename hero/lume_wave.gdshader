shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// L'onda di luce del lume quando si ferma: mostra fin dove rivela.

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float ring = smoothstep(0.80, 0.97, r) * smoothstep(1.0, 0.97, r);
	ALBEDO = vec3(1.0, 0.62, 0.26) * (ring * 0.32 + smoothstep(1.0, 0.0, r) * 0.03);
	ALPHA = 1.0;
}
