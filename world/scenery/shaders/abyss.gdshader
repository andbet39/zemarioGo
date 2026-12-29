shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
// Buio che sale dai vuoti: copre il pavimento lontano, che altrimenti sembrerebbe calpestabile.

uniform vec3 color : source_color = vec3(0.012, 0.008, 0.03);

void fragment() {
	float drift = sin(UV.x * 9.0 + TIME * 0.5) * 0.02 + sin(UV.x * 23.0 - TIME * 0.7) * 0.012;
	ALBEDO = color;
	ALPHA = smoothstep(0.0, 0.42, UV.y + drift) * 0.97;
}
