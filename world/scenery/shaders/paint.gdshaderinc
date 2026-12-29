// I colori dei vertici sono salvati come si vedono a schermo. Il motore da computer li passa così come sono,
// quello del browser li ha già convertiti in valori di luce: qui si rimettono d'accordo.

// Il colore del vertice in valori di luce.
vec3 vertex_paint(vec3 raw) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return raw;
#else
	return pow(raw, vec3(2.2));
#endif
}

// Il numero scritto nel vertice, per chi lo usa come moltiplicatore.
vec3 vertex_factor(vec3 raw) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return pow(raw, vec3(1.0 / 2.2));
#else
	return raw;
#endif
}
