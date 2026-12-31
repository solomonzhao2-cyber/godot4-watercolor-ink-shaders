// ORM-aware dynamic faction/team tinting with seamless PBR <-> Nordic watercolor blend.
// Defaults work out-of-the-box without external textures (`has_albedo_tex = 0.0`,
// mid-grey base so luma mask activates immediately); set `has_albedo_tex = 1.0` to tint textured PBR rigs.
// Note: `instance uniform shade_bias` must be assigned via MeshInstance3D.set_instance_shader_parameter().
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;

uniform float has_albedo_tex = 0.0;
uniform float has_orm_tex = 0.0;
uniform float has_normal_tex = 0.0;
uniform float normal_scale = 1.0;

uniform vec4 base_albedo : source_color = vec4(0.58, 0.58, 0.58, 1.0);
uniform float roughness_val = 0.72;
uniform float metallic_val = 0.0;

uniform vec4 primary_color : source_color = vec4(0.21, 0.36, 0.53, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.74, 0.59, 0.28, 1.0);
uniform int tint_mode = 0;
uniform float tint_strength = 0.85;

uniform float metal_max = 0.35;
uniform float rough_min = 0.45;
uniform float sat_min = 0.0;
uniform float sat_max = 1.0;
uniform float luma_min = 0.08;
uniform float luma_max = 0.92;
uniform float exclude_brown = 0.0;
uniform float blue_only = 0.0;
uniform float red_only = 0.0;

uniform float fusion_strength : hint_range(0.0, 1.0) = 1.0;
uniform vec3 shadow_tint : source_color = vec3(0.22, 0.34, 0.49);
uniform vec3 mid_tint : source_color = vec3(0.92, 0.92, 0.90);
uniform vec3 highlight_tint : source_color = vec3(1.04, 0.99, 0.90);
uniform vec3 rim_tint : source_color = vec3(0.64, 0.78, 0.90);
uniform float paper_strength : hint_range(0.0, 0.25) = 0.055;
uniform float rim_strength : hint_range(0.0, 0.5) = 0.11;
uniform float noise_suppress : hint_range(0.0, 1.0) = 0.42;
instance uniform float shade_bias : hint_range(-0.15, 0.15) = 0.0;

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
	vec3 wn = MODEL_NORMAL_MATRIX * NORMAL;
	float wn_len = length(wn);
	v_world_nrm = wn_len > 0.0001 ? (wn / wn_len) : vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec3 base_rgb = base_albedo.rgb;
	if (has_albedo_tex > 0.5) {
		base_rgb *= texture(albedo_tex, UV).rgb;
	}

	float ao = 1.0;
	float rough = roughness_val;
	float metal = metallic_val;
	if (has_orm_tex > 0.5) {
		vec3 orm = texture(orm_tex, UV).rgb;
		ao = orm.r;
		rough = orm.g;
		metal = orm.b;
	}

	vec3 srgb = pow(max(base_rgb, vec3(0.0001)), vec3(1.0 / 2.2));
	float luma = dot(srgb, vec3(0.299, 0.587, 0.114));
	float mx = max(srgb.r, max(srgb.g, srgb.b));
	float mn = min(srgb.r, min(srgb.g, srgb.b));
	float sat = (mx > 0.001) ? ((mx - mn) / mx) : 0.0;

	float mask = 0.0;
	vec3 target_rgb = primary_color.rgb;
	if (tint_mode == 1) {
		mask = 1.0;
		target_rgb = primary_color.rgb;
	} else if (tint_mode == 2) {
		mask = 1.0;
		target_rgb = secondary_color.rgb;
	} else {
		float m_metal = 1.0 - smoothstep(metal_max - 0.08, metal_max + 0.08, metal);
		float m_rough = smoothstep(rough_min - 0.08, rough_min + 0.08, rough);
		float m_sat = smoothstep(sat_min - 0.04, sat_min + 0.04, sat) * (1.0 - smoothstep(sat_max - 0.04, sat_max + 0.04, sat));
		float m_luma = smoothstep(luma_min - 0.05, luma_min + 0.05, luma) * (1.0 - smoothstep(luma_max - 0.05, luma_max + 0.05, luma));
		mask = m_metal * m_rough * m_sat * m_luma;

		if (exclude_brown > 0.5) {
			bool warm_brown = (srgb.r > srgb.g) && (srgb.g > srgb.b) && ((srgb.r - srgb.b) > 0.06) && (luma < 0.45) && (sat > 0.25);
			if (warm_brown) {
				mask *= 0.08;
			}
		}
		if (blue_only > 0.5) {
			float m_blue = smoothstep(0.02, 0.08, srgb.b - srgb.r) * smoothstep(0.10, 0.20, sat);
			mask *= m_blue;
		}
		if (red_only > 0.5) {
			float m_red = smoothstep(0.04, 0.10, srgb.r - max(srgb.g, srgb.b)) * smoothstep(0.14, 0.24, sat);
			mask *= m_red;
		}
	}

	float base_luma = dot(base_rgb, vec3(0.299, 0.587, 0.114));
	vec3 smooth_base = mix(base_rgb, vec3(base_luma * 0.32) + base_rgb * 0.68, noise_suppress * fusion_strength);
	smooth_base = max(smooth_base, vec3(0.055, 0.062, 0.074) * fusion_strength);

	float shade = clamp(luma * 1.42, 0.22, 1.24);
	vec3 shaded_tint = target_rgb * clamp(pow(shade, 1.85), 0.10, 1.35);
	float tint_w = clamp(mask * tint_strength, 0.0, 1.0);
	vec3 tinted_rgb = mix(smooth_base, shaded_tint, tint_w);

	float steel_mask = smoothstep(0.45, 0.72, metal) * (1.0 - tint_w);
	float neutral_metal = 1.0 - smoothstep(0.18, 0.36, sat);
	vec3 lifted_steel = clamp(base_rgb * vec3(1.55, 1.64, 1.74) + vec3(0.055, 0.064, 0.078), vec3(0.0), vec3(0.82));
	vec3 lifted_warm = clamp(base_rgb * 1.18 + vec3(0.02, 0.015, 0.005), vec3(0.0), vec3(0.90));
	vec3 metal_rgb = mix(lifted_warm, lifted_steel, neutral_metal);

	vec3 raw_albedo = mix(tinted_rgb, metal_rgb, steel_mask);
	float w_broad = _vnoise(v_world_pos.xz * 0.42 + vec2(v_world_pos.y * 0.19, -v_world_pos.y * 0.14));
	float w_grain = _vnoise(v_world_pos.xz * 3.6 + vec2(13.7, 5.9));
	float wash = ((w_broad - 0.5) * 0.70 + (w_grain - 0.5) * 0.30) * paper_strength * fusion_strength;
	float ao_soft = mix(ao, mix(1.0, clamp(ao, 0.45, 1.0), 0.55), fusion_strength);

	ALBEDO = clamp(raw_albedo * (1.0 + wash + shade_bias) * mix(1.0, ao_soft, 0.35), vec3(0.0), vec3(1.0));

	float base_r = mix(rough, clamp(max(rough, 0.32), 0.32, 0.58), steel_mask);
	float fused_r = mix(max(rough, 0.74), clamp(max(rough, 0.42), 0.42, 0.68), steel_mask);
	float base_m = mix(metal, clamp(metal * 0.76, 0.0, 0.78), steel_mask);
	float fused_m = mix(min(metal, 0.25), clamp(metal * 0.65, 0.0, 0.62), steel_mask);
	ROUGHNESS = mix(base_r, fused_r, fusion_strength);
	METALLIC = mix(base_m, fused_m, fusion_strength);
	SPECULAR = mix(0.5, 0.22, fusion_strength);
	AO = ao_soft;

	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	EMISSION = fres * rim_strength * fusion_strength * rim_tint * (0.28 + 0.72 * max(normalize(v_world_nrm).y, 0.0));

	if (has_normal_tex > 0.5) {
		NORMAL_MAP = texture(normal_tex, UV).xyz;
		NORMAL_MAP_DEPTH = normal_scale * mix(1.0, 0.42, fusion_strength);
	}
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float ndl_pos = max(ndl, 0.0);
	float front_gate = smoothstep(0.0, 0.08, ndl);
	vec3 half_v = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, half_v), 0.0);
	float vdh = max(dot(VIEW, half_v), 0.0);

	// Standard PBR-style baseline (fusion_strength == 0.0): energy-conserving diffuse + Fresnel specular
	vec3 base_diff = ALBEDO * (1.0 - METALLIC) * LIGHT_COLOR * ndl_pos * ATTENUATION * 0.62;
	vec3 f0 = mix(vec3(0.04), ALBEDO, METALLIC);
	vec3 fresnel = f0 + (vec3(1.0) - f0) * pow(1.0 - vdh, 5.0);
	float rough_sq = max(ROUGHNESS * ROUGHNESS, 0.04);
	float spec_pow_pbr = mix(16.0, 128.0, 1.0 - rough_sq);
	float spec_norm = (spec_pow_pbr + 8.0) / 25.1327;
	vec3 base_spec = LIGHT_COLOR * fresnel * pow(ndh, spec_pow_pbr) * spec_norm * front_gate * ATTENUATION * SPECULAR_AMOUNT * 0.42;

	// Stylized 3-band Nordic watercolor shading (fusion_strength == 1.0)
	float atten_crisp = smoothstep(0.18, 0.48, ATTENUATION);
	float band1 = smoothstep(-0.08, 0.16, ndl) * atten_crisp;
	float band2 = smoothstep(0.42, 0.68, ndl) * atten_crisp;
	vec3 shade_col = mix(shadow_tint, mid_tint, band1);
	shade_col = mix(shade_col, highlight_tint, band2 * 0.52);
	vec3 styl_diff = ALBEDO * LIGHT_COLOR * shade_col * 0.56;

	vec3 styl_spec = vec3(0.0);
	if (METALLIC > 0.12) {
		float spec_pow = mix(14.0, 26.0, 1.0 - ROUGHNESS);
		float sp = pow(ndh, spec_pow) * atten_crisp * front_gate * METALLIC * 0.30;
		vec3 spec_col = mix(LIGHT_COLOR, ALBEDO * LIGHT_COLOR * 1.15, 0.45);
		styl_spec = spec_col * sp;
	}

	DIFFUSE_LIGHT += mix(base_diff, styl_diff, fusion_strength);
	SPECULAR_LIGHT += mix(base_spec, styl_spec, fusion_strength);
}
