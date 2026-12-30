shader_type spatial;
// Un segno a terra: contorno netto e brace che cresce fino al bordo. Le misure sono in metri, le stesse usate per colpire.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform int kind = 0; // 0 cerchio, 1 cono, 2 striscia, 3 anello
uniform float reach = 4.0;
uniform float width = 1.0;
uniform float fill = 0.0;
uniform float flash = 0.0;
uniform float fade = 1.0;
uniform float now = 0.0;
// Fuori dall'arena non c'è niente da leggere.
uniform float arena = 14.0;
varying vec2 at;
varying vec2 place;

void vertex() {
	at = VERTEX.xz;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// `edge`: distanza dal bordo, positiva dentro. `way`: da 0 a 1, dove arriva il riempimento.
	float edge;
	float way;
	float r = length(at);
	if (kind == 0) {
		edge = reach - r;
		way = r / reach;
	} else if (kind == 1) {
		float side = (width - abs(atan(at.x, at.y))) * r;
		edge = min(reach - r, side);
		way = r / reach;
	} else if (kind == 2) {
		edge = min(width - abs(at.x), min(at.y, reach - at.y));
		way = at.y / reach;
	} else {
		edge = min(reach - r, r - width);
		way = 1.0 - (r - width) / (reach - width);
	}
	float soft = fwidth(r) + 0.001;
	edge = min(edge, arena - length(place));
	float inside = smoothstep(0.0, soft, edge);
	float line = 1.0 - smoothstep(0.11, 0.11 + soft * 2.0, edge);
	float rim = exp(-edge * 1.9);
	float full = 1.0 - smoothstep(fill - 0.01, fill + 0.01, way);
	float front = full * smoothstep(fill - 0.16, fill, way);
	float n = texture(noise, place * 0.16 + vec2(0.0, now * 0.10)).g;
	float hurry = smoothstep(0.65, 1.0, fill) * (0.5 + 0.5 * sin(now * 34.0));
	vec3 color = mix(vec3(0.62, 0.02, 0.02), vec3(1.0, 0.16, 0.02), full * (0.45 + n));
	color = mix(color, vec3(1.0, 0.55, 0.14), clamp(max(line, front * 0.8) + rim * 0.35, 0.0, 1.0));
	color = mix(color, vec3(1.0, 0.93, 0.75), max(flash, hurry * line * 0.8)) * (1.0 + 0.7 * max(line, front));
	ALBEDO = color;
	ALPHA = inside * fade * clamp(max(max(mix(0.30, 0.56, full) + n * 0.18 * full + rim * 0.2, line), max(front * 0.85, flash * 0.9)), 0.0, 1.0);
}
