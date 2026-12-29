shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// L'alone attorno a una luce nella foschia. Costa niente e funziona anche nel browser.

uniform vec3 color : source_color = vec3(1.0, 0.5, 0.18);
uniform float strength = 0.22;
// Raggi sottili come in una lente bagnata; 0 per un alone liscio.
uniform float rays = 0.0;

void vertex() {
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 place = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[0].xyz * VERTEX.x * size.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y * size.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place, 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float glow = pow(max(1.0 - r, 0.0), 2.6);
	float a = atan(p.y, p.x);
	float star = pow(abs(cos(a * 3.0 + TIME * 0.05)), 40.0) * pow(max(1.0 - r, 0.0), 3.0) + exp(-abs(p.y) * 60.0) * pow(max(1.0 - abs(p.x), 0.0), 3.0);
	ALBEDO = color * (glow + star * rays) * strength;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO *= 1.8;
#endif
}
