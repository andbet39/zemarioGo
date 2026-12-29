shader_type spatial;
render_mode diffuse_burley;
// Una pietra che si ricompone dalla polvere: a `power` 0 restano pochi granelli che brillano, a 1 è intera.

#include "res://world/scenery/shaders/dusk.gdshaderinc"
#include "res://world/scenery/shaders/paint.gdshaderinc"

instance uniform float power = 0.0;
uniform vec3 ember : source_color = vec3(1.0, 0.62, 0.24);
// I solchi: si accendono da soli.
uniform float glow = 0.0;

varying vec3 paint;
varying vec3 at;

void vertex() {
	paint = vertex_paint(COLOR.rgb);
	at = VERTEX;
}

void fragment() {
	vec2 flat_at = at.xy + vec2(at.z * 0.71, at.z * 0.37);
	float n = value_noise(flat_at * 2.3 + 7.0) * 0.6 + value_noise(flat_at * 7.0) * 0.4;
	float edge = power * 1.2 - n - 0.02;
	vec2 cell = flat_at * 7.0;
	float seed = hash21(floor(cell));
	float grain = step(0.86, seed) * pow(max(sin(TIME * (0.5 + fract(seed * 91.0) * 1.1) + seed * 60.0), 0.0), 6.0)
		* smoothstep(0.42, 0.05, length(fract(cell) - 0.5));
	// Da nascosta i solchi respirano appena, a tratti: è il segno che lì c'è qualcosa.
	float breath = glow * (0.5 + 0.5 * sin(TIME * 1.4 + at.x * 1.6)) * smoothstep(0.35, 0.6, value_noise(flat_at * 3.0 + TIME * 0.35));
	if (edge < 0.0 && breath < 0.05 && grain < 0.04) {
		discard;
	}
	float there = step(0.0, edge);
	float rim = there * smoothstep(0.22, 0.0, edge) * (1.0 - smoothstep(0.96, 1.0, power));
	ALBEDO = paint * there;
	EMISSION = ember * (rim * 4.0 + (grain * 3.0 + breath * 0.9) * (1.0 - there) + glow * there * 2.6)
		+ BACK_COLOR * sun_rim(NORMAL, VIEW, 4.0) * paint * there;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
}
