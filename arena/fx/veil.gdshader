shader_type canvas_item;
// Il bordo dello schermo: scuro sempre, rosso quando la vita è poca, azzurro quando la furia è piena.
uniform float danger = 0.0;
uniform float fury = 0.0;
uniform float now = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = dot(p, p);
	float dark = smoothstep(0.55, 2.0, r) * 0.62;
	float beat = 0.7 + 0.3 * sin(now * 6.0);
	vec3 color = mix(vec3(0.02, 0.0, 0.05), vec3(0.75, 0.02, 0.05), danger * beat);
	color = mix(color, vec3(0.15, 0.55, 1.0), fury * 0.5 * beat * (1.0 - danger));
	COLOR = vec4(color, clamp(dark + (danger * 0.35 + fury * 0.12) * smoothstep(0.6, 1.9, r) * beat, 0.0, 0.9));
}
