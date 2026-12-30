shader_type spatial;
// Un segno a terra: contorno netto e riempimento che cresce. Le misure sono in metri, le stesse usate per colpire.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform int kind = 0; // 0 cerchio, 1 cono, 2 striscia, 3 anello
uniform float reach = 4.0;
uniform float width = 1.0;
uniform float fill = 0.0;
uniform float flash = 0.0;
uniform float fade = 1.0;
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
	float line = 1.0 - smoothstep(0.10, 0.10 + soft * 2.0, edge);
	float full = 1.0 - smoothstep(fill - 0.01, fill + 0.01, way);
	float front = full * smoothstep(fill - 0.12, fill, way);
	vec3 color = mix(vec3(0.80, 0.03, 0.02), vec3(1.0, 0.20, 0.02), full);
	color = mix(color, vec3(1.0, 0.62, 0.22), max(line, front * 0.7));
	color = mix(color, vec3(1.0, 0.95, 0.85), flash);
	ALBEDO = color;
	ALPHA = inside * fade * max(max(mix(0.42, 0.74, full), line * 0.95), max(front * 0.8, flash * 0.9));
}
