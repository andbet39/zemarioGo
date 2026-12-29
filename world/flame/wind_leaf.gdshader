shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Una foglia strappata dal vento: due archi che si toccano alle punte.

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float body = 0.55 * (1.0 - p.x * p.x);
	ALBEDO = COLOR.rgb * (0.65 + 0.35 * step(0.0, p.y));
	ALPHA = COLOR.a * smoothstep(0.0, 0.08, body - abs(p.y));
}
