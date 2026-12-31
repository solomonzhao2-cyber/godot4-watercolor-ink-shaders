// Camera-avoiding stylized foliage: collapses foliage clumps between camera and
// focus point toward their local cluster center while keeping tree trunks solid.
//
// REQUIRED VERTEX CONTRACT (see ProceduralFoliageBuilder.gd):
//   1. SurfaceTool.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
//   2. CUSTOM0 = (cluster_center.xyz in local space, cluster_radius); trunks use (0,0,0,0)
//   3. COLOR   = vertex color converted with .srgb_to_linear()
//   4. UV.y    = 1.0 on swayable foliage, 0.0 on rigid trunks
shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform float clear_len = 4.2;
uniform float clear_gap = 0.5;
uniform float clear_soft = 0.8;

varying vec3 v_tint;

void vertex() {
	v_tint = COLOR.rgb;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = UV.x * UV.y;
	VERTEX.x += sin(TIME * 1.1 + w.x * 0.4 + w.z * 0.3) * 0.10 * k;
	VERTEX.y += sin(TIME * 2.3 + w.x * 1.7 + w.z) * 0.02 * k;
	if (CUSTOM0.w > 0.0) {
		vec3 to_c = (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz - CAMERA_POSITION_WORLD;
		// Camera forward vector: Godot 4's CAMERA_DIRECTION_WORLD points backward (+Z), so use -INV_VIEW_MATRIX[2].xyz.
		vec3 ahead = -INV_VIEW_MATRIX[2].xyz;
		vec3 off = to_c - ahead * clamp(dot(to_c, ahead), 0.0, clear_len);
		float gap = length(off) - CUSTOM0.w * length(MODEL_MATRIX[1].xyz);
		VERTEX = mix(CUSTOM0.xyz, VERTEX, smoothstep(clear_gap, clear_gap + clear_soft, gap));
	}
}

void fragment() {
	ALBEDO = v_tint;
	ROUGHNESS = 0.95;
	SPECULAR = 0.05;
	BACKLIGHT = v_tint * 0.18 * UV.y;
}
