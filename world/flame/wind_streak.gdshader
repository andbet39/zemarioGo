shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Un filo d'aria: sottile, sfumato alle estremità. L'opacità arriva dal colore dell'istanza.

void fragment() {
	float along = sin(UV.x * PI);
	float across = 1.0 - abs(UV.y - 0.5) * 2.0;
	ALBEDO = COLOR.rgb * COLOR.a * along * along * across * 0.6;
}
