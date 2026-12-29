shader_type canvas_item;
// Bordi più scuri; quando l'eroe è ferito si accendono per un istante.

uniform float hurt = 0.0;
uniform float weak = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float edge = smoothstep(0.55, 1.6, length(p * vec2(0.95, 1.0)));
	float beat = weak * (0.35 + 0.25 * sin(TIME * 6.0));
	float glow = clamp(max(hurt, beat), 0.0, 1.0);
	vec3 color = mix(vec3(0.03, 0.0, 0.06), vec3(0.72, 0.1, 0.24), glow);
	COLOR = vec4(color, clamp(edge * (0.55 + glow * 0.9) + hurt * 0.1, 0.0, 0.85));
}
