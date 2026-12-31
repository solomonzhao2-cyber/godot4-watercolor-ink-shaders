// Zero-photo-texture painted terrain blocks: 3-tone grass wash, dirt road edge,
// slope-based rock banding, and low-elevation sand.
// Expects `hmap` as Image.FORMAT_RF (float height in meters) and `mask` (R=road, G=shade).
shader_type spatial;
render_mode diffuse_burley;

uniform sampler2D hmap : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D mask : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform float size = 60.0;
uniform float res = 128.0;
uniform float rock_a = 0.56;
uniform float rock_b = 0.84;
uniform float sand_h = -1000.0;
uniform vec3 col_mid : source_color = vec3(0.32, 0.43, 0.25);
uniform vec3 col_light : source_color = vec3(0.45, 0.54, 0.31);
uniform vec3 col_dark : source_color = vec3(0.22, 0.33, 0.21);
uniform vec3 col_road : source_color = vec3(0.56, 0.48, 0.37);
uniform vec3 col_rock : source_color = vec3(0.50, 0.51, 0.52);
uniform vec3 col_sand : source_color = vec3(0.71, 0.65, 0.52);

varying vec3 wp;

float height_at(vec2 p) { return texture(hmap, p / size + 0.5).r; }

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float e = size / res * 1.2;
	vec3 n = normalize(vec3(
		height_at(wp.xz - vec2(e, 0.0)) - height_at(wp.xz + vec2(e, 0.0)),
		2.0 * e,
		height_at(wp.xz - vec2(0.0, e)) - height_at(wp.xz + vec2(0.0, e))
	));
	vec4 m = texture(mask, wp.xz / size + 0.5);
	float broad = vnoise(wp.xz * 0.085) * 0.65 + vnoise(wp.xz * 0.23 + 7.0) * 0.35;
	float edge = (vnoise(wp.xz * 1.7) - 0.5) * 0.10 + (vnoise(wp.xz * 4.1) - 0.5) * 0.05;
	vec3 a = mix(col_dark, col_mid, smoothstep(0.22, 0.50, broad + edge * 2.2));
	a = mix(a, col_light, smoothstep(0.48, 0.80, broad + edge * 2.2));
	a *= 1.0 + (vnoise(wp.xz * 6.0) - 0.5) * 0.06;
	a = mix(a, a * vec3(0.76, 0.86, 0.84), m.g * 0.55);
	float r = m.r + edge * 1.4;
	float road = smoothstep(0.44, 0.52, r);
	a = mix(a, a * 0.84, smoothstep(0.26, 0.44, r) * (1.0 - road));
	vec3 road_c = col_road * (0.95 + 0.09 * smoothstep(0.42, 0.58, vnoise(wp.xz * vec2(0.45, 1.1)))) * (1.0 + (vnoise(wp.xz * 5.0) - 0.5) * 0.05);
	a = mix(a, road_c, road);
	float rock = 1.0 - smoothstep(rock_a, rock_b, n.y + edge * 0.6);
	a = mix(a, col_rock * (0.90 + 0.18 * smoothstep(0.42, 0.58, fract(wp.y * 0.9 + broad * 1.5))), smoothstep(0.35, 0.55, rock));
	a = mix(a, col_sand, smoothstep(sand_h + 0.10, sand_h - 0.08, wp.y + edge));
	ALBEDO = a;
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
