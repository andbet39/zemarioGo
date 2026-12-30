shader_type spatial;
// Gli scheletri dell'orda: i colori del pacchetto, il lampo di quando sono colpiti e, per quelli di brace, il fuoco dentro.
render_mode diffuse_burley;
uniform sampler2D colors : source_color, filter_linear_mipmap;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float now = 0.0;
uniform float hit = 0.0;
uniform float burning = 0.0;
varying vec3 shape;

void vertex() {
	shape = VERTEX;
}

void fragment() {
	vec3 paint = texture(colors, UV).rgb;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float n = texture(noise, shape.xy * 0.6 + vec2(0.0, -now * 0.5)).g;
	float glow = burning * smoothstep(0.35, 0.8, n + rim * 0.5);
	paint = mix(vec3(dot(paint, vec3(0.33))), paint, 0.8) * vec3(0.66, 0.68, 0.74);
	ALBEDO = mix(paint, vec3(0.05, 0.02, 0.04), burning * 0.75);
	EMISSION = vec3(1.0, 0.30, 0.04) * glow * 2.6 + mix(vec3(0.35, 0.42, 1.0) * 0.45, vec3(1.0, 0.5, 0.1) * 1.4, burning) * rim + vec3(1.0, 0.95, 0.85) * hit;
	ROUGHNESS = 0.7;
}
