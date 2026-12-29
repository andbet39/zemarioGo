shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never;
// Il mare della mappa: scuro e trasparente quanto basta per vedere i fondali, con la scia della luna e i fuochi che ci si specchiano.

#include "dusk.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.035, 0.05, 0.19);
uniform vec3 moonlight : source_color = vec3(0.62, 0.74, 1.0);
// Fuochi: x e z sul piano, forza in w.
uniform vec4 fires[6];

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = place.xz;
	float slow = fbm(p * vec2(0.22, 0.5) + vec2(TIME * 0.05, TIME * 0.09));
	float fine = value_noise(p * vec2(2.6, 9.0) + vec2(TIME * 0.5, -TIME * 0.8)) * 0.6 + value_noise(p * vec2(5.3, 17.0) + vec2(-TIME * 0.7, TIME * 0.9)) * 0.4;
	float path = exp(-pow((p.x - 9.0 + p.y * 0.16) / 8.0, 2.0));
	float glint = smoothstep(0.62, 0.95, fine * 0.72 + slow * 0.5);
	vec3 c = deep * (0.7 + slow * 0.8) + moonlight * glint * (0.06 + path * 0.5);
	for (int i = 0; i < 6; i++) {
		vec2 away = p - fires[i].xz;
		// Il riflesso si allunga verso chi guarda.
		float column = exp(-pow(away.x / (0.7 + abs(away.y) * 0.12), 2.0)) * exp(-max(away.y, 0.0) * 0.26) * step(0.0, away.y);
		c += vec3(1.0, 0.45, 0.14) * fires[i].w * (column * (0.25 + 1.5 * smoothstep(0.45, 0.9, fine)) * 0.5 + exp(-dot(away, away) * 0.03) * 0.12);
	}
	ALBEDO = c;
	ALPHA = clamp(0.66 + glint * path * 0.3, 0.0, 1.0);
}
