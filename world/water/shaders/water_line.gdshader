shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// La linea chiara dove l'acqua tocca il vetro dell'acquario.

void fragment() {
	ALBEDO = vec3(0.35, 1.15, 1.10);
	ALPHA = 0.9;
}
