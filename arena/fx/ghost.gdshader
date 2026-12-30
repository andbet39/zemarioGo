shader_type spatial;
// L'immagine che resta indietro nella schivata.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(0.25, 0.65, 1.0);
uniform float left = 0.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.4);
	ALBEDO = tint * (0.35 + rim * 1.6);
	ALPHA = left;
}
