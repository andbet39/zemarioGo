shader_type spatial;
// Raggi che escono dal petto del boss quando il sole si libera.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float power = 0.0;
uniform float now = 0.0;

void fragment() {
	float across = pow(1.0 - abs(UV.x * 2.0 - 1.0), 1.6);
	float along = pow(1.0 - UV.y, 1.3) * smoothstep(0.0, 0.06, UV.y);
	ALBEDO = mix(vec3(1.0, 0.45, 0.08), vec3(1.0, 0.92, 0.7), across * along) * 2.2;
	ALPHA = across * along * power * (0.8 + 0.2 * sin(now * 31.0 + COLOR.r * 40.0));
}
