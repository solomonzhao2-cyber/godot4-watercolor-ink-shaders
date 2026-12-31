// Procedural world-space Nordic watercolor surface with 3-band cool/warm shading.
// Zero external textures; ideal for stylized architecture, stone, props, and diorama tiles.
shader_type spatial;
render_mode cull_back;

uniform vec4 albedo_color : source_color = vec4(0.72, 0.69, 0.63, 1.0);
uniform vec3 shadow_tint : source_color = vec3(0.22, 0.34, 0.49);
uniform vec3 mid_tint : source_color = vec3(0.92, 0.92, 0.90);
uniform vec3 highlight_tint : source_color = vec3(1.04, 0.99, 0.90);
uniform vec3 rim_tint : source_color = vec3(0.64, 0.78, 0.90);
uniform vec3 emit_color : source_color = vec3(0.0, 0.0, 0.0);
uniform float emit_energy : hint_range(0.0, 2.5) = 0.0;
uniform float paper_strength : hint_range(0.0, 0.25) = 0.06;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.88;
uniform float metallic_val : hint_range(0.0, 0.45) = 0.0;
uniform float rim_strength : hint_range(0.0, 0.5) = 0.10;
uniform float top_sun_lift : hint_range(0.0, 0.2) = 0.05;

varying vec3 v_world_pos;
varying vec3 v_world_nrm;

float _hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nrm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	float w_broad = _vnoise(v_world_pos.xz * 0.36 + vec2(v_world_pos.y * 0.21, -v_world_pos.y * 0.15));
	float w_grain = _vnoise(v_world_pos.xz * 3.2 + vec2(11.3, 6.7));
	float wash = ((w_broad - 0.5) * 0.72 + (w_grain - 0.5) * 0.28) * paper_strength;
	float up_lift = clamp(v_world_nrm.y, 0.0, 1.0) * top_sun_lift;
	vec3 base = albedo_color.rgb * (1.0 + wash + up_lift);
	ALBEDO = clamp(base, vec3(0.0), vec3(1.0));

	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	float rim_mask = 0.26 + 0.74 * max(v_world_nrm.y, 0.0);
	EMISSION = fres * rim_strength * rim_tint * rim_mask + emit_color * emit_energy;
	ROUGHNESS = roughness_val;
	METALLIC = metallic_val;
	SPECULAR = 0.20;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float atten_crisp = smoothstep(0.18, 0.46, ATTENUATION);
	float band1 = smoothstep(-0.06, 0.16, ndl) * atten_crisp;
	float band2 = smoothstep(0.42, 0.68, ndl) * atten_crisp;
	vec3 shade_col = mix(shadow_tint, mid_tint, band1);
	shade_col = mix(shade_col, highlight_tint, band2 * 0.54);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * shade_col * 0.58;
	if (metallic_val > 0.10) {
		vec3 h = normalize(LIGHT + VIEW);
		float sp = pow(max(dot(NORMAL, h), 0.0), 18.0) * atten_crisp * metallic_val * 0.26;
		SPECULAR_LIGHT += LIGHT_COLOR * sp;
	}
}
