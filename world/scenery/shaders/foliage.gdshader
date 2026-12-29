shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Ridipinge i modelli KayKit Forest. La loro texture è una tavolozza a fasce
// (foglie, corteccia, pietra): qui ogni fascia diventa una nostra sfumatura.

#include "dusk.gdshaderinc"
#include "paint.gdshaderinc"

global uniform float wind_now;
uniform vec3 leaf_dark : source_color = vec3(0.03, 0.10, 0.13);
uniform vec3 leaf_light : source_color = vec3(0.20, 0.40, 0.33);
uniform vec3 bark_dark : source_color = vec3(0.09, 0.05, 0.09);
uniform vec3 bark_light : source_color = vec3(0.30, 0.17, 0.19);
uniform vec3 stone_dark : source_color = vec3(0.12, 0.10, 0.18);
uniform vec3 stone_light : source_color = vec3(0.42, 0.38, 0.50);
uniform float wind = 0.05;
uniform float translucency = 0.5;
uniform float rim_strength = 0.6;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float height = max(VERTEX.y, 0.0);
	float sway = sin(TIME * 1.1 + origin.x * 0.35 + origin.z * 0.2) + 0.5 * sin(TIME * 2.7 + origin.x + VERTEX.y);
	VERTEX.x += sway * wind * height * 0.35;
	// La raffica si applica nel mondo: gli alberi sono girati ognuno a modo suo.
	vec3 push = vec3(wind_now * wind * height * (1.5 + 0.5 * sin(TIME * 9.0 + origin.x)), 0.0, 0.0);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(push, 0.0)).xyz;
}

void fragment() {
	float v = clamp(UV.y, 0.0, 0.749) * 4.0;
	float t = 1.0 - fract(v);
	vec3 rim = BACK_COLOR * sun_rim(NORMAL, VIEW, 3.0) * rim_strength;
	if (v < 1.0) {
		ALBEDO = mix(leaf_dark, leaf_light, t) * vertex_factor(COLOR.rgb);
		BACKLIGHT = (leaf_light + SUN_COLOR * 0.25) * translucency * vertex_factor(COLOR.rgb);
	} else if (v < 2.0) {
		ALBEDO = mix(bark_dark, bark_light, t);
	} else {
		ALBEDO = mix(stone_dark, stone_light, t);
		rim *= 0.6;
	}
	EMISSION = rim * ALBEDO * 3.0;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
