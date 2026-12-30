shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

// Stelle e linee del cielo, in un disegno solo. COLOR.r dà a ogni stella il suo battito;
// COLOR.g è la luce di una linea, zero per le stelle. UV va da -1 a 1 attorno al centro della stella.

// L'alba le spegne tutte insieme.
uniform float strength = 1.0;

void fragment() {
	vec3 light = vec3(1.0, 0.78, 0.5) * 0.55 * COLOR.g;
	if (COLOR.g == 0.0) {
		float r = length(UV);
		float core = smoothstep(0.17, 0.05, r);
		float rays = max(smoothstep(0.045, 0.0, abs(UV.x)) * smoothstep(0.95, 0.1, abs(UV.y)), smoothstep(0.045, 0.0, abs(UV.y)) * smoothstep(0.7, 0.1, abs(UV.x)));
		float halo = pow(max(1.0 - r, 0.0), 3.0) * 0.35;
		float beat = 0.86 + 0.14 * sin(TIME * (1.0 + COLOR.r) + COLOR.r * 40.0);
		light = (vec3(1.0, 0.9, 0.7) * core * 2.4 + vec3(1.0, 0.75, 0.42) * (rays * 1.1 + halo)) * beat;
	}
	ALBEDO = light * strength;
	ALPHA = 1.0;
}
