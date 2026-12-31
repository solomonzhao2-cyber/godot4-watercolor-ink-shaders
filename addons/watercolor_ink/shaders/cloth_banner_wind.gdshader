// Top-pinned procedural cloth banner with procedural wind-wave normal perturbation, woven twill,
// weathered hem dust, and 6 procedural heraldic emblems. Zero external textures.
// Requires a subdivided mesh with UV.y = 0 at the top bar and UV.y = 1 at the bottom hem.
shader_type spatial;
render_mode cull_disabled;

uniform vec4 base_color : source_color = vec4(0.21, 0.36, 0.53, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.16, 0.27, 0.41, 1.0);
uniform vec4 emblem_color : source_color = vec4(0.74, 0.59, 0.28, 1.0);
uniform vec3 shadow_tint : source_color = vec3(0.22, 0.34, 0.49);
uniform vec3 mid_tint : source_color = vec3(0.92, 0.92, 0.90);
uniform vec3 highlight_tint : source_color = vec3(1.04, 0.99, 0.90);
uniform int emblem_style : hint_range(0, 5) = 0;
uniform float wind_speed : hint_range(0.0, 8.0) = 2.6;
uniform float wind_amp : hint_range(0.0, 0.6) = 0.24;
uniform float phase = 0.0;
uniform float wear_strength : hint_range(0.0, 0.4) = 0.20;

varying float v_fold;
varying vec2 v_uv;

float _hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float _vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = _hash21(i);
	float b = _hash21(i + vec2(1.0, 0.0));
	float c = _hash21(i + vec2(0.0, 1.0));
	float d = _hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float _emblem_mask(vec2 uv, int style) {
	vec2 c = vec2(uv.x - 0.5, (uv.y - 0.42) * 1.45);
	float r = length(c);
	if (style == 0) {
		float d = abs(c.x) * 1.35 + abs(c.y) * 1.10;
		return 1.0 - smoothstep(0.18, 0.21, d);
	}
	if (style == 1) {
		float chev = abs(abs(c.x) * 1.15 - (c.y + 0.12));
		float band = 1.0 - smoothstep(0.045, 0.065, chev);
		return band * step(abs(c.x), 0.26) * step(abs(c.y), 0.24);
	}
	if (style == 2) {
		float h_bar = 1.0 - smoothstep(0.045, 0.065, abs(c.y));
		float v_bar = 1.0 - smoothstep(0.045, 0.065, abs(c.x));
		float box_lim = step(abs(c.x), 0.24) * step(abs(c.y), 0.26);
		return max(h_bar, v_bar) * box_lim;
	}
	if (style == 3) {
		float outer = 1.0 - smoothstep(0.19, 0.22, r);
		float inner = 1.0 - smoothstep(0.12, 0.15, length(c - vec2(0.06, -0.02)));
		return clamp(outer - inner, 0.0, 1.0);
	}
	if (style == 4) {
		float ang = atan(c.y, c.x);
		float rays = 0.14 + 0.07 * cos(ang * 6.0);
		return 1.0 - smoothstep(rays, rays + 0.025, r);
	}
	float ring = smoothstep(0.10, 0.13, r) * (1.0 - smoothstep(0.19, 0.22, r));
	float dot_c = 1.0 - smoothstep(0.05, 0.07, r);
	return clamp(ring + dot_c, 0.0, 1.0);
}

void vertex() {
	v_uv = UV;
	float pin = clamp(UV.y, 0.0, 1.0);
	float pin_sq = pow(pin, 1.35);
	float t = TIME * wind_speed + phase;
	float amp = max(wind_amp, 0.0);
	float w1 = sin(UV.y * 6.4 - t + UV.x * 1.8);
	float w2 = cos(UV.x * 5.2 + UV.y * 3.4 - t * 0.78);
	float drape = sin(UV.x * 9.4 + phase * 1.7) * 0.26 * pin;
	// Outward (+Z) bias guarantees zero pole penetration across all phases while UV.y=0 stays flush on the crossbar
	float flutter = (w1 * 0.68 + w2 * 0.32 + drape + 1.05) * amp * pin_sq;
	VERTEX.z += flutter;
	VERTEX.x += (sin(UV.y * 4.2 - t * 0.85) * 0.34 + 0.16) * amp * pin_sq;
	VERTEX.y += abs(w1) * amp * 0.10 * pin_sq;
	float dw_dy = cos(UV.y * 6.4 - t + UV.x * 1.8) * 6.4 * 0.68 * amp * pin;
	float dw_dx = (-sin(UV.x * 5.2 + UV.y * 3.4 - t * 0.78) * 5.2 * 0.32 + cos(UV.x * 9.4 + phase * 1.7) * 9.4 * 0.26) * amp * pin;
	NORMAL = normalize(NORMAL + vec3(-dw_dx * 0.42, -dw_dy * 0.34, 0.0));
	v_fold = (w1 * 0.65 + drape * 1.35) * pin;
}

void fragment() {
	float warp = sin(v_uv.x * 120.0 + sin(v_uv.y * 18.0) * 0.8) * 0.5 + 0.5;
	float weft = sin(v_uv.y * 175.0) * 0.5 + 0.5;
	float twill = sin((v_uv.x * 55.0 + v_uv.y * 85.0)) * 0.5 + 0.5;
	float weave = (warp * 0.35 + weft * 0.35 + twill * 0.30 - 0.5) * 0.11;
	float blotch = (_vnoise(v_uv * vec2(6.5, 10.5)) - 0.5) * wear_strength;
	float dust = smoothstep(0.62, 1.0, v_uv.y) * wear_strength * 0.68;

	float border_x = smoothstep(0.07, 0.09, v_uv.x) * (1.0 - smoothstep(0.91, 0.93, v_uv.x));
	float border_y = smoothstep(0.04, 0.06, v_uv.y) * (1.0 - smoothstep(0.92, 0.95, v_uv.y));
	float inner_field = border_x * border_y;
	float trim_line = clamp(
		(smoothstep(0.09, 0.11, v_uv.x) * (1.0 - smoothstep(0.89, 0.91, v_uv.x))) *
		(smoothstep(0.06, 0.08, v_uv.y) * (1.0 - smoothstep(0.90, 0.92, v_uv.y))),
		0.0, 1.0
	);
	float border_trim = clamp(inner_field - trim_line, 0.0, 1.0);

	vec3 cloth = mix(secondary_color.rgb, base_color.rgb, inner_field);
	float emb = _emblem_mask(v_uv, emblem_style);
	float deco = clamp(max(emb, border_trim * 0.85), 0.0, 1.0);
	cloth = mix(cloth, emblem_color.rgb, deco);

	cloth *= 1.0 + weave + blotch + v_fold * 0.22;
	cloth = mix(cloth, cloth * vec3(0.72, 0.68, 0.62), dust);
	ALBEDO = clamp(cloth, vec3(0.0), vec3(1.0));
	ROUGHNESS = 0.91;
	METALLIC = deco * 0.14;
	SPECULAR = 0.14;
}

void light() {
	float ndl = abs(dot(NORMAL, LIGHT)) * 0.65 + max(dot(NORMAL, LIGHT), 0.0) * 0.35;
	float atten_crisp = smoothstep(0.18, 0.48, ATTENUATION);
	float band1 = smoothstep(0.04, 0.24, ndl) * atten_crisp;
	float band2 = smoothstep(0.46, 0.72, ndl) * atten_crisp;
	vec3 shade_col = mix(shadow_tint, mid_tint, band1);
	shade_col = mix(shade_col, highlight_tint, band2 * 0.48);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * shade_col * 0.60;
}
