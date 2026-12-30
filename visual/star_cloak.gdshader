shader_type spatial;
render_mode cull_disabled;
// Il mantello di stelle, premio de La Campana: blu profondo con piccole stelle calde che tremano.
// Le stelle stanno su una griglia nello spazio del modello, perché le UV puntano tutte alla tavolozza.

varying vec3 at;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	// x + z: il mantello si guarda di schiena nel titolo e di lato nel gioco.
	vec2 g = vec2(at.x + at.z, at.y) * 13.0;
	float s = hash(floor(g));
	vec2 o = fract(g) - vec2(0.3 + 0.4 * s, 0.3 + 0.4 * fract(s * 57.0));
	float star = step(0.62, s) * smoothstep(0.17, 0.03, length(o)) * (0.65 + 0.35 * sin(TIME * (1.0 + 2.0 * s) + s * 60.0));
	ALBEDO = mix(vec3(0.03, 0.04, 0.16), vec3(0.10, 0.07, 0.30), smoothstep(-0.2, 1.2, at.y));
	ROUGHNESS = 0.8;
	EMISSION = vec3(1.0, 0.92, 0.75) * star * 2.6 + vec3(0.015, 0.025, 0.1);
}
