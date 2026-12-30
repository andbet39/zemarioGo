shader_type spatial;
// Il Divoratore: ossa e ferro dipinti sui vertici, braci nell'alfa, un filo di luce fredda sui bordi per staccarlo dal pavimento.
render_mode diffuse_burley, cull_disabled;
#include "res://world/scenery/shaders/paint.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float now = 0.0;
uniform float fury = 0.3;
uniform float hit = 0.0;
uniform float gone = 0.0;
varying vec3 paint;
varying float ember;
varying vec3 shape;

void vertex() {
	paint = vertex_paint(COLOR.rgb);
	ember = 1.0 - COLOR.a;
	shape = VERTEX;
}

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	float cloud = texture(noise, shape.xy * 0.22 + shape.z * 0.13).r * 0.7 + texture(noise, shape.zy * 0.5).g * 0.3;
	float edge = 0.0;
	if (gone > 0.0) {
		if (cloud < gone * 1.1) {
			discard;
		}
		edge = 1.0 - smoothstep(0.0, 0.09, cloud - gone * 1.1);
	}
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.2);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float sky = clamp(dot(n, up) * 0.5 + 0.5, 0.0, 1.0);
	float beat = 0.8 + 0.2 * sin(now * 5.0 + shape.y * 2.0);
	vec3 fire = mix(vec3(1.0, 0.24, 0.03), vec3(1.0, 0.78, 0.36), clamp(ember * (0.4 + fury * 0.6), 0.0, 1.0));
	// Le vene di brace si aprono nelle ossa quando si infuria.
	float veins = smoothstep(1.0 - fury * 0.16, 1.0, texture(noise, shape.xy * 0.17 + shape.zy * 0.11).g) * fury;
	ALBEDO = paint * 1.08;
	EMISSION = fire * ember * (1.4 + 3.0 * fury) * beat
		+ vec3(1.0, 0.25, 0.04) * veins * 2.6 * beat
		+ mix(vec3(0.34, 0.38, 0.95) * 0.75, vec3(1.0, 0.32, 0.08) * 1.3, fury * 0.75) * rim * sky
		+ vec3(1.0, 0.85, 0.7) * hit * hit * (0.10 + rim * 0.9)
		+ vec3(1.0, 0.45, 0.1) * edge * 5.0;
	ROUGHNESS = 0.55;
	SPECULAR = 0.45;
}
