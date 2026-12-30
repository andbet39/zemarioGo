shader_type spatial;
// Le lastre: colore dai vertici, grana dall'immagine, rune che si accendono con la furia del boss.
render_mode diffuse_burley;
#include "res://world/scenery/shaders/paint.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float now = 0.0;
uniform float heat = 0.3;
uniform vec3 rune : source_color = vec3(1.0, 0.36, 0.06);
uniform vec2 wave_at = vec2(0.0);
uniform float wave = 100.0;
varying vec3 paint;
varying float ember;
varying vec3 place;

void vertex() {
	paint = vertex_paint(COLOR.rgb);
	ember = 1.0 - COLOR.a;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float grain = texture(noise, place.xz * 0.11).r;
	float chips = texture(noise, place.xz * 0.35).b;
	float veins = texture(noise, place.xz * 0.19 + 0.4).g;
	float up = smoothstep(-0.35, 0.0, place.y);
	vec3 stone = mix(vec3(dot(paint, vec3(0.33))), paint, 0.55) * mix(0.34, 0.86, grain * grain + 0.15) * mix(0.72, 1.0, smoothstep(0.0, 0.12, chips));
	float ring = smoothstep(2.2, 0.0, abs(length(place.xz - wave_at) - wave)) * exp(-wave * 0.05);
	float turn = 0.65 + 0.35 * sin(atan(place.x, place.z) * 3.0 - now * 1.6);
	float glow = ember * (heat * heat * 1.5 * turn + 0.06 + ring * 2.5);
	ALBEDO = mix(stone, vec3(0.05, 0.02, 0.025), ember * up);
	EMISSION = rune * glow * 2.6 + rune * (veins * veins * heat * heat * 0.10 + ring * 0.22) * up;
	ROUGHNESS = mix(0.95, 0.55, grain);
	SPECULAR = 0.35;
}
