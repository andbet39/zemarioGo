shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Vetro chiaro di una lanterna, sporco di sale: si vede il cielo attraverso, con riflessi di luna in diagonale e i bordi più chiari.

#include "res://world/scenery/shaders/dusk.gdshaderinc"
#include "res://world/scenery/shaders/paint.gdshaderinc"

varying vec3 paint;
varying vec3 at;

void vertex() {
	paint = vertex_paint(COLOR.rgb);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// I riflessi scorrono piano mentre ci si muove.
	float slide = at.x * 0.62 + at.y - INV_VIEW_MATRIX[3].x * 0.22;
	float streak = smoothstep(0.62, 0.78, value_noise(vec2(slide * 0.55, 3.0))) * 0.6 + smoothstep(0.72, 0.8, value_noise(vec2(slide * 1.9, 9.0))) * 0.4;
	float salt = fbm(at.xy * 1.3) * smoothstep(0.3, 0.9, fbm(at.xy * 0.45 + 4.0));
	ALBEDO = mix(vec3(0.20, 0.27, 0.56), vec3(0.62, 0.74, 1.15), streak) + BACK_COLOR * 0.04;
	ALPHA = clamp(0.07 + streak * 0.20 + salt * 0.16, 0.0, 0.5);
}
