shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

// Una stella vicina: un cuore di luce, quattro punte lunghe, quattro corte di traverso e un alone.

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float beat = 0.9 + 0.1 * sin(TIME * 2.4);
	float r = length(p) / beat;
	float core = smoothstep(0.17, 0.07, r);
	float rays = max(smoothstep(0.06, 0.0, abs(p.x)) * smoothstep(0.85, 0.1, abs(p.y)), smoothstep(0.06, 0.0, abs(p.y)) * smoothstep(0.6, 0.1, abs(p.x)));
	vec2 q = mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707)) * p;
	float cross_rays = max(smoothstep(0.035, 0.0, abs(q.x)) * smoothstep(0.34, 0.05, abs(q.y)), smoothstep(0.035, 0.0, abs(q.y)) * smoothstep(0.34, 0.05, abs(q.x)));
	float halo = pow(max(1.0 - r, 0.0), 3.0) * 0.5;
	ALBEDO = vec3(1.0, 0.97, 0.88) * core * 2.6 + vec3(0.78, 0.88, 1.0) * (rays * 1.5 + cross_rays + halo);
	ALPHA = 1.0;
}
