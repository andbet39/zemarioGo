// Nel browser la trasparenza si mescola nei colori dello schermo e non in valori di luce: la stessa acqua verrebbe
// scura e spenta. Qui si rimette la luce che manca.
vec3 water_paint(vec3 c, float alpha, float lift) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return min(c * vec3(1.0, 1.05, 0.85) * pow(alpha, -1.2) * lift, vec3(1.0));
#else
	return c;
#endif
}
