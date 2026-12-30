// Il tramonto eterno: cielo, sole e bordo luminoso condivisi da tutti gli shader.

// 0 = il tramonto di sempre, 1 = notte. Lo cambia solo il finale.
global uniform float dusk_night;
// 1 = l'alba: gli stessi luoghi con i colori del mattino.
global uniform float dusk_dawn;

const float SUN_RADIUS = 0.088;
const vec3 MOON_DIR = vec3(-0.139, 0.196, -0.971);
const float MOON_RADIUS = 0.034;

vec3 sun_dir() {
	return normalize(vec3(0.0992, mix(0.0843, -0.16, dusk_night), -0.9915));
}

#define SUN_DIR sun_dir()
#define SUN_COLOR (mix(vec3(1.0, 0.52, 0.22), vec3(1.0, 0.70, 0.40), dusk_dawn) * (1.0 - smoothstep(0.35, 0.9, dusk_night)))
// La luce che arriva alle spalle delle cose: il sole di sempre, di notte la luna.
#define BACK_COLOR (SUN_COLOR + vec3(0.42, 0.62, 1.15) * smoothstep(0.6, 1.0, dusk_night))

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float sum = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 5; i++) {
		sum += amp * value_noise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		amp *= 0.5;
	}
	return sum;
}

vec3 dusk_gradient(float h) {
	vec3 c = mix(vec3(1.0, 0.50, 0.17), vec3(0.86, 0.23, 0.19), smoothstep(0.0, 0.07, h));
	c = mix(c, vec3(0.26, 0.065, 0.24), smoothstep(0.05, 0.14, h));
	c = mix(c, vec3(0.035, 0.03, 0.14), smoothstep(0.12, 0.27, h));
	c = mix(c, vec3(0.018, 0.022, 0.09), smoothstep(0.3, 0.75, h));
	vec3 m = mix(vec3(1.0, 0.80, 0.44), vec3(0.98, 0.52, 0.42), smoothstep(0.0, 0.08, h));
	m = mix(m, vec3(0.62, 0.42, 0.60), smoothstep(0.05, 0.17, h));
	m = mix(m, vec3(0.24, 0.36, 0.68), smoothstep(0.13, 0.30, h));
	m = mix(m, vec3(0.12, 0.24, 0.58), smoothstep(0.3, 0.75, h));
	c = mix(c, m, dusk_dawn);
	vec3 night = mix(vec3(0.10, 0.10, 0.30), vec3(0.012, 0.016, 0.075), smoothstep(0.0, 0.3, h));
	return mix(c, night, smoothstep(0.25, 1.0, dusk_night));
}

// Sotto l'orizzonte il cielo è specchiato: è ciò che riflette il lago.
vec3 dusk_sky(vec3 dir) {
	vec3 d = normalize(vec3(dir.x, abs(dir.y), dir.z));
	float h = d.y;
	float angle = acos(clamp(dot(d, SUN_DIR), -1.0, 1.0));
	vec3 c = dusk_gradient(h);
	// Al mattino l'alone è più debole: il cielo è già chiaro, e il disco del sole si perderebbe.
	c += SUN_COLOR * exp(-angle * 7.0) * mix(0.9, 0.4, dusk_dawn);

	float azimuth = atan(d.x, -d.z);
	vec2 star_cell = vec2(azimuth, h) * 90.0;
	float star_seed = hash21(floor(star_cell));
	vec2 star_offset = fract(star_cell) - vec2(0.3 + 0.4 * star_seed, 0.3 + 0.4 * fract(star_seed * 57.0));
	float stars = step(mix(0.93, 0.80, dusk_night), star_seed) * smoothstep(0.075, 0.0, length(star_offset)) * (0.4 + fract(star_seed * 113.0));
	c += stars * mix(smoothstep(0.12, 0.26, h) * 1.3 * (1.0 - dusk_dawn), smoothstep(0.01, 0.07, h) * 2.4, dusk_night);

	float disc = smoothstep(SUN_RADIUS, SUN_RADIUS - 0.0025, angle);
	float up = clamp((d.y - SUN_DIR.y) / SUN_RADIUS * 0.5 + 0.5, 0.0, 1.0);
	c = mix(c, mix(mix(vec3(1.7, 0.42, 0.14), vec3(2.3, 1.35, 0.6), up), vec3(2.6, 2.0, 1.2), dusk_dawn), disc);

	if (dusk_night > 0.4) {
		float moon_angle = acos(clamp(dot(d, MOON_DIR), -1.0, 1.0));
		float moon = smoothstep(MOON_RADIUS, MOON_RADIUS - 0.002, moon_angle);
		// Un'altra sfera, spostata, la riduce a una falce.
		float bite = smoothstep(MOON_RADIUS, MOON_RADIUS - 0.004, acos(clamp(dot(d, normalize(MOON_DIR + vec3(0.02, 0.012, 0.0))), -1.0, 1.0)));
		float shown = smoothstep(0.55, 1.0, dusk_night);
		// La Via Lattea: una fascia inclinata di polvere viola, con il cuore d'ambra.
		vec2 sky_at = vec2(azimuth, h * 1.6);
		float across = dot(sky_at - vec2(0.12, 0.42), normalize(vec2(-0.62, 1.0)));
		float along = dot(sky_at, normalize(vec2(1.0, 0.62)));
		float dust = fbm(vec2(along * 5.0, across * 13.0) + 11.0);
		float river = exp(-pow((across + (dust - 0.5) * 0.12) / 0.13, 2.0)) * smoothstep(0.04, 0.2, h);
		c += mix(vec3(0.10, 0.09, 0.30), vec3(0.42, 0.24, 0.30), smoothstep(0.45, 0.8, dust)) * river * smoothstep(0.25, 0.75, dust) * 0.55 * shown;
		vec2 fine_cell = mat2(vec2(0.86, 0.51), vec2(-0.51, 0.86)) * sky_at * 170.0;
		float fine = hash21(floor(fine_cell));
		c += vec3(0.75, 0.8, 1.0) * step(0.86, fine) * smoothstep(0.13, 0.0, length(fract(fine_cell) - 0.2 - 0.6 * vec2(fract(fine * 91.7), fract(fine * 57.3)))) * river * fract(fine * 313.0) * 1.4 * shown;
		c += (vec3(0.8, 0.9, 1.25) * 1.6 * moon * (1.0 - bite) + vec3(0.22, 0.30, 0.62) * (exp(-moon_angle * 7.0) * 0.7 + exp(-moon_angle * 30.0) * 0.8)) * shown;
	}

	float n = fbm(vec2(azimuth * 5.0 + 3.0, h * 38.0));
	float band = smoothstep(0.015, 0.06, h) * (1.0 - smoothstep(0.24, 0.42, h));
	float cloud = smoothstep(0.5, 0.68, n) * band;
	float edge = cloud * (1.0 - smoothstep(0.58, 0.8, n));
	vec3 cloud_color = mix(vec3(0.20, 0.07, 0.24), vec3(0.95, 0.30, 0.18), exp(-angle * 3.2));
	cloud_color = mix(cloud_color, mix(vec3(0.56, 0.42, 0.62), vec3(1.0, 0.62, 0.42), exp(-angle * 2.4)), dusk_dawn);
	cloud_color = mix(cloud_color, vec3(0.05, 0.05, 0.16), smoothstep(0.3, 0.95, dusk_night));
	c = mix(c, cloud_color, cloud * mix(0.8, 0.5, dusk_night));
	c += SUN_COLOR * edge * exp(-angle * 4.0) * 0.8;
	return c;
}

// Bordo acceso dal sole basso alle spalle degli oggetti.
float sun_rim(vec3 normal, vec3 view, float power) {
	return pow(1.0 - clamp(dot(normalize(normal), normalize(view)), 0.0, 1.0), power);
}
