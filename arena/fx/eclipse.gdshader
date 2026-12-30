shader_type spatial;
// Il cielo dietro l'arena: un sole nero con la corona, visibile solo quando la camera si abbassa.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float now = 0.0;
uniform float dawn = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p) * 3.0;
	float a = atan(p.y, p.x) / TAU;
	float n = texture(noise, vec2(a * 2.0, now * 0.012)).r * 0.6 + texture(noise, vec2(a * 6.0, now * 0.02 + 0.4)).g * 0.4;
	float disc = smoothstep(0.985, 1.0, r);
	float corona = disc * pow(clamp(1.0 - (r - 1.0) / (0.9 + n * 1.3), 0.0, 1.0), 3.0);
	float ring = disc * smoothstep(1.09, 1.0, r);
	vec3 color = mix(vec3(1.0, 0.30, 0.10), vec3(1.0, 0.85, 0.55), ring) * (corona * (0.7 + n) + ring * 1.6);
	color = mix(color, vec3(1.6, 1.1, 0.55) * (1.0 - smoothstep(0.98, 1.02, r)) + vec3(1.0, 0.55, 0.2) * pow(clamp(1.6 - r * 0.6, 0.0, 1.0), 2.5), dawn);
	ALBEDO = color;
	ALPHA = smoothstep(1.0, 0.8, length(p));
}
