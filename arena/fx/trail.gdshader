shader_type spatial;
// La scia di una lama vera: il nastro lo costruisce trail.gd, qui si sfilaccia.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0, 0.42, 0.1);
uniform float energy = 2.6;

void fragment() {
	// UV.x: 1 appena passata, 0 sta sparendo. UV.y: 1 sul filo.
	float n = texture(noise, vec2(UV2.x * 0.35, UV.y * 0.6)).g;
	float across = pow(UV.y, 1.6);
	float edge = smoothstep(0.78, 0.98, UV.y);
	float body = smoothstep(1.0 - UV.x, 1.3 - UV.x, n * 0.7 + across * 0.75);
	ALBEDO = mix(tint, vec3(1.0, 0.95, 0.85), clamp(edge * UV.x + across * UV.x * 0.4, 0.0, 1.0)) * energy;
	ALPHA = clamp(body * across + edge * UV.x, 0.0, 1.0) * COLOR.a * smoothstep(0.0, 0.25, UV.x);
}
