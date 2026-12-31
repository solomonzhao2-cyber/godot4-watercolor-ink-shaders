// Screen-space Reverse-Z diagonal depth ink outline (Godot 4.3+ Forward+ / Mobile).
// Zero external textures; distance fade + world-height floor gate.
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 ink_color : source_color = vec3(0.11, 0.15, 0.21);
uniform float line_width : hint_range(0.4, 2.0) = 0.68;
uniform float depth_thresh : hint_range(0.005, 0.12) = 0.026;
uniform float max_alpha : hint_range(0.0, 1.0) = 0.34;
uniform float fade_start : hint_range(5.0, 120.0) = 34.0;
uniform float fade_end : hint_range(10.0, 220.0) = 96.0;
uniform float min_world_y = -1000.0;

vec3 _view_pos(vec2 uv, mat4 inv_proj) {
	float d = textureLod(depth_tex, uv, 0.0).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return v.xyz / max(v.w, 0.00001);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float d_c = textureLod(depth_tex, uv, 0.0).r;
	if (d_c <= 0.0001) {
		discard;
	}
	vec3 vc = _view_pos(uv, INV_PROJECTION_MATRIX);
	float lin_z = max(0.2, -vc.z);
	vec3 world_p = (INV_VIEW_MATRIX * vec4(vc, 1.0)).xyz;
	float above_floor = smoothstep(min_world_y - 0.12, min_world_y + 0.08, world_p.y);
	float dist_fade = 1.0 - smoothstep(fade_start, fade_end, lin_z);
	if (above_floor < 0.02 || dist_fade < 0.02) {
		discard;
	}

	float eff_w = line_width * mix(1.0, 0.65, smoothstep(fade_start * 0.4, fade_end, lin_z));
	vec2 texel = (1.0 / VIEWPORT_SIZE) * eff_w;
	float z_tl = -_view_pos(clamp(uv + vec2(-texel.x, -texel.y), vec2(0.001), vec2(0.999)), INV_PROJECTION_MATRIX).z;
	float z_br = -_view_pos(clamp(uv + vec2(texel.x, texel.y), vec2(0.001), vec2(0.999)), INV_PROJECTION_MATRIX).z;
	float z_tr = -_view_pos(clamp(uv + vec2(texel.x, -texel.y), vec2(0.001), vec2(0.999)), INV_PROJECTION_MATRIX).z;
	float z_bl = -_view_pos(clamp(uv + vec2(-texel.x, texel.y), vec2(0.001), vec2(0.999)), INV_PROJECTION_MATRIX).z;
	float rel_z = max(abs(z_tl - z_br), abs(z_tr - z_bl)) / max(lin_z, 0.75);
	float depth_edge = smoothstep(depth_thresh, depth_thresh * 2.3, rel_z);

	float ink = depth_edge * above_floor * dist_fade * max_alpha;
	if (ink < 0.02) {
		discard;
	}
	ALBEDO = ink_color;
	ALPHA = ink;
}
