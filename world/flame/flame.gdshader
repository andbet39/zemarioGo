shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Una fiamma viva su un solo rettangolo: lingue che salgono, cuore quasi bianco e punte d'ambra.

#include "res://world/scenery/shaders/dusk.gdshaderinc"

uniform float strength = 1.55;
// Quanto la fiamma si piega: -1 a sinistra, 1 a destra.
instance uniform float lean = 0.0;
uniform float speed = 1.0;

varying float seed;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	seed = at.z * 3.7;
	// Guarda la telecamera restando in piedi.
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 place = at + right * (VERTEX.x + lean * pow(1.0 - UV.y, 1.6) * 0.9) * size + vec3(0.0, VERTEX.y * size * (1.0 - abs(lean) * 0.35), 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place, 1.0);
}

void fragment() {
	float up = 1.0 - UV.y;
	float t = TIME * speed;
	float wide = value_noise(vec2(UV.x * 3.2 + seed, up * 2.6 - t * 2.3)) - 0.5;
	float thin = value_noise(vec2(UV.x * 7.5 - seed, up * 5.5 - t * 4.1)) - 0.5;
	float x = (UV.x - 0.5) * 2.0 + (wide * 0.75 + thin * 0.4) * up;
	// Una goccia: larga in basso, appuntita in alto.
	float body = 0.46 * pow(clamp(up * 5.0, 0.0, 1.0), 0.6) * pow(max(1.0 - up, 0.0), 0.72);
	float inside = 1.0 - abs(x) / max(body, 0.001);
	float heat = clamp(inside, 0.0, 1.0) * (1.0 + thin * 0.7);
	vec3 c = mix(vec3(0.9, 0.12, 0.01), vec3(1.25, 0.42, 0.06), smoothstep(0.0, 0.4, heat));
	c = mix(c, vec3(1.5, 0.92, 0.36), smoothstep(0.38, 0.85, heat) * (1.0 - up * 0.75));
	ALBEDO = c * strength * smoothstep(0.0, 0.25, heat) * smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.8, abs(UV.x - 0.5) * 2.0);
}
