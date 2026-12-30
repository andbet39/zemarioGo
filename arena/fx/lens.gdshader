shader_type canvas_item;
// L'obiettivo: colori che si separano nei colpi forti, onda che piega l'immagine, grigio quando si perde.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float split = 0.0;
uniform float rush = 0.0;
uniform float gray = 0.0;
uniform vec4 flash : source_color = vec4(1.0, 0.9, 0.7, 0.0);
uniform vec2 wave_at = vec2(0.5);
uniform float wave = -1.0;
uniform float ratio = 1.77;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 away = uv - wave_at;
	away.x *= ratio;
	float r = length(away);
	if (wave >= 0.0) {
		float band = smoothstep(0.13, 0.0, abs(r - wave)) * clamp(1.0 - wave * 0.9, 0.0, 1.0);
		uv -= normalize(away + 0.0001) * vec2(1.0 / ratio, 1.0) * band * 0.035;
	}
	vec2 out_way = (SCREEN_UV - 0.5) * (split * 0.022);
	vec3 c = vec3(texture(screen, uv + out_way).r, texture(screen, uv).g, texture(screen, uv - out_way).b);
	if (rush > 0.0) {
		vec3 sum = c;
		for (int i = 1; i < 6; i++) {
			sum += texture(screen, mix(uv, vec2(0.5), float(i) * 0.016 * rush)).rgb;
		}
		c = mix(c, sum / 6.0, smoothstep(0.08, 0.5, length(SCREEN_UV - 0.5)));
	}
	c = mix(c, vec3(dot(c, vec3(0.30, 0.59, 0.11))) * vec3(0.95, 0.9, 1.05), gray);
	COLOR = vec4(mix(c, flash.rgb, flash.a), 1.0);
}
