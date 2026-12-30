shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
uniform bool line = false;
void fragment() {
	if (line) {
		ALBEDO = vec3(1.0, 0.78, 0.5) * 0.55 * COLOR.g;
		ALPHA = 1.0;
	} else {
		vec2 p = UV * 2.0 - 0.0;
		p = UV;
		float r = length(p);
		float core = smoothstep(0.17, 0.05, r);
		float cross_ = max(smoothstep(0.045, 0.0, abs(p.x)) * smoothstep(0.95, 0.1, abs(p.y)), smoothstep(0.045, 0.0, abs(p.y)) * smoothstep(0.7, 0.1, abs(p.x)));
		float halo = pow(max(1.0 - r, 0.0), 3.0) * 0.35;
		float beat = 0.86 + 0.14 * sin(TIME * (1.0 + COLOR.r) + COLOR.r * 40.0);
		ALBEDO = (vec3(1.0, 0.9, 0.7) * core * 2.4 + vec3(1.0, 0.75, 0.42) * (cross_ * 1.1 + halo)) * beat;
		ALPHA = 1.0;
	}
}
