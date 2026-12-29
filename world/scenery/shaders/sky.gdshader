shader_type sky;

#include "dusk.gdshaderinc"

void sky() {
	COLOR = dusk_sky(EYEDIR);
}
