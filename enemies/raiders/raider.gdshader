shader_type spatial;
render_mode diffuse_burley;
// Goblin e orchi: colore dai vertici, più morbido della pietra, con il bordo acceso dalla luna.

#include "res://world/scenery/shaders/dusk.gdshaderinc"
#include "res://world/scenery/shaders/paint.gdshaderinc"

varying vec3 paint;

void vertex() {
	paint = vertex_paint(COLOR.rgb);
}

void fragment() {
	ALBEDO = paint;
	EMISSION = BACK_COLOR * sun_rim(NORMAL, VIEW, 3.0) * paint * 1.2;
	ROUGHNESS = 0.74;
	SPECULAR = 0.3;
}
