shader_type spatial;
render_mode diffuse_burley;
// Terreno e muri: colore dai vertici, con un filo di luce sui bordi.

#include "dusk.gdshaderinc"

uniform float rim_strength = 0.35;

varying vec3 paint;

void vertex() {
	paint = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	ALBEDO = paint;
	EMISSION = SUN_COLOR * sun_rim(NORMAL, VIEW, 4.0) * paint * rim_strength * 3.0;
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
}
