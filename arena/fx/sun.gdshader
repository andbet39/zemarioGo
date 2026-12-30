shader_type spatial;
// Il sole prigioniero: una superficie che ribolle.
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float now = 0.0;
uniform float power = 1.0;
varying vec3 ball;

void vertex() {
	ball = VERTEX;
	VERTEX += NORMAL * 0.04 * power * sin(now * 7.0 + VERTEX.y * 9.0);
}

void fragment() {
	float n = texture(noise, ball.xy * 0.55 + vec2(now * 0.10, now * 0.16)).g * 0.6 + texture(noise, ball.zy * 0.9 - vec2(now * 0.13, 0.0)).r * 0.5;
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.0);
	vec3 color = mix(vec3(1.0, 0.30, 0.03), vec3(1.0, 0.86, 0.42), smoothstep(0.35, 0.75, n));
	ALBEDO = (color * 1.7 + vec3(1.0, 0.45, 0.1) * rim * 1.6) * power;
}
