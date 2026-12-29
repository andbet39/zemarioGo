shader_type spatial;
render_mode diffuse_burley;
// Terreno e muri: colore dai vertici, con un filo di luce sui bordi.

#include "dusk.gdshaderinc"
#include "paint.gdshaderinc"

uniform float rim_strength = 0.35;

varying vec3 paint;

void vertex() {
	paint = vertex_paint(COLOR.rgb);
}

void fragment() {
	ALBEDO = paint;
	EMISSION = BACK_COLOR * sun_rim(NORMAL, VIEW, 4.0) * paint * rim_strength * 3.0;
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
}
