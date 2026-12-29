shader_type sky;

#include "dusk.gdshaderinc"

void sky() {
	COLOR = dusk_sky(EYEDIR);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// Nel browser il colore del cielo si dà come si vede a schermo, non in valori di luce.
	COLOR = pow(COLOR, vec3(1.0 / 2.2));
#endif
}
