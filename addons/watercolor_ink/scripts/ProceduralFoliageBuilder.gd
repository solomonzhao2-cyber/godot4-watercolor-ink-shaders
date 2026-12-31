class_name ProceduralFoliageBuilder
extends RefCounted

# Procedural oak and pine generator implementing the exact vertex contract
# required by camera_avoid_foliage.gdshader:
#   - SurfaceTool.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
#   - CUSTOM0 = (cluster_center_local.xyz, cluster_radius) on canopy; (0,0,0,0) on trunk
#   - COLOR   = srgb_to_linear() vertex color
#   - UV.y    = 1.0 on swayable foliage, 0.0 on rigid bark

const SHADER_PATH: String = "res://addons/watercolor_ink/shaders/camera_avoid_foliage.gdshader"

const BARK_COL := Color(0.28, 0.21, 0.15)
const OAK_LO := Color(0.16, 0.29, 0.17)
const OAK_HI := Color(0.42, 0.54, 0.27)
const PINE_LO := Color(0.12, 0.24, 0.19)
const PINE_HI := Color(0.27, 0.42, 0.30)


static func create_foliage_material(clear_len: float = 4.6) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = ResourceLoader.load(SHADER_PATH) as Shader
	mat.set_shader_parameter("clear_len", clear_len)
	mat.set_shader_parameter("clear_gap", 0.55)
	mat.set_shader_parameter("clear_soft", 0.85)
	return mat


static func _begin_surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom(0, Color(0.0, 0.0, 0.0, 0.0))
	return st


static func build_oak_mesh(seed_v: int = 17) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var st := _begin_surface()
	var tall: float = rng.randf_range(5.6, 6.8)
	var wide: float = rng.randf_range(2.2, 2.8)
	var look: Dictionary = {"lo": OAK_LO, "hi": OAK_HI, "y0": tall * 0.24, "y1": tall}
	var top := Vector3(rng.randf_range(-0.25, 0.25), tall * 0.52, rng.randf_range(-0.25, 0.25))
	_add_limb(st, Vector3(0.0, -0.3, 0.0), top, 0.30, 0.16, Color(0.0, 0.0, 0.0, 0.0))
	for i in range(9):
		var a: float = i * 2.4 + rng.randf() * 0.4
		var lv: float = float(i) / 8.0
		var rad: float = wide * (1.0 - absf(lv - 0.35) * 0.95) * rng.randf_range(0.68, 0.95)
		var c := Vector3(cos(a) * rad, tall * lerpf(0.40, 0.88, lv), sin(a) * rad)
		var r: float = rng.randf_range(1.0, 1.35) * (1.0 - lv * 0.22)
		if i < 4:
			_add_limb(st, top * 0.75, c, 0.11, 0.05, Color(c.x, c.y, c.z, r * 1.1))
		_add_blob(st, rng, c, Vector3(1.12, 0.84, 1.12) * r, look)
	return st.commit()


static func build_pine_mesh(seed_v: int = 31) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var st := _begin_surface()
	var tall: float = rng.randf_range(6.8, 8.2)
	_add_limb(st, Vector3(0.0, -0.3, 0.0), Vector3(0.0, tall * 0.55, 0.0), 0.20, 0.09, Color(0.0, 0.0, 0.0, 0.0))
	var tiers: int = 7
	var seg: int = 10
	for i in range(tiers):
		var y0: float = lerpf(1.2, tall * 0.82, float(i) / float(tiers))
		var y1: float = minf(tall, y0 + tall * 0.26)
		var r: float = lerpf(1.85, 0.48, float(i) / float(tiers))
		st.set_custom(0, Color(0.0, y0 + 0.5, 0.0, r + 0.55))
		for j in range(seg):
			var a: float = TAU * (float(j) + float(i) * 0.5) / float(seg)
			var b: float = TAU * (float(j + 1) + float(i) * 0.5) / float(seg)
			var p := Vector3(cos(a), 0.0, sin(a)) * r * rng.randf_range(0.84, 1.08) + Vector3(0.0, y0 - 0.10, 0.0)
			var q := Vector3(cos(b), 0.0, sin(b)) * r * rng.randf_range(0.80, 1.04) + Vector3(0.0, y0 + 0.16, 0.0)
			var n := Vector3(cos((a + b) * 0.5), 0.55, sin((a + b) * 0.5)).normalized()
			for v in [Vector3(0.0, y1, 0.0), q, p]:
				_add_foliage_vert(st, v, n, {"lo": PINE_LO, "hi": PINE_HI, "y0": 0.0, "y1": tall * 1.05})
	return st.commit()


static func _add_blob(st: SurfaceTool, rng: RandomNumberGenerator, c: Vector3, r: Vector3, look: Dictionary) -> void:
	var seg: int = 8
	var rings: int = 5
	st.set_custom(0, Color(c.x, c.y, c.z, maxf(r.x, r.y)))
	var grid: Array = []
	for i in range(rings + 1):
		var row: Array = []
		for j in range(seg):
			var a: float = PI * float(i) / float(rings)
			var b: float = TAU * (float(j) + 0.5 * float(i % 2)) / float(seg)
			var d := Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b))
			var k: float = rng.randf_range(0.88, 1.10) if i > 0 and i < rings else 1.0
			row.append([c + d * r * k, d])
		grid.append(row)
	for i in range(rings):
		for j in range(seg):
			var j2: int = (j + 1) % seg
			for q in [grid[i][j], grid[i + 1][j2], grid[i][j2], grid[i][j], grid[i + 1][j], grid[i + 1][j2]]:
				_add_foliage_vert(st, q[0], q[1], look)


static func _add_foliage_vert(st: SurfaceTool, p: Vector3, n: Vector3, look: Dictionary) -> void:
	var y0: float = float(look["y0"])
	var t: float = clampf((p.y - y0) / (float(look["y1"]) - y0) * 0.65 + n.y * 0.24 + 0.08, 0.0, 1.0)
	st.set_color((look["lo"] as Color).lerp(look["hi"], smoothstep(0.0, 1.0, t)).srgb_to_linear())
	st.set_uv(Vector2(clampf(p.y * 0.1, 0.0, 1.0), 1.0))
	st.set_normal(n)
	st.add_vertex(p)


static func _add_limb(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, clump: Color) -> void:
	st.set_custom(0, clump)
	var axis: Vector3 = (b - a).normalized()
	var s: Vector3 = axis.cross(Vector3(0.3, 0.1, 1.0)).normalized()
	var t: Vector3 = axis.cross(s)
	for j in range(6):
		var d0: Vector3 = s * cos(TAU * float(j) / 6.0) + t * sin(TAU * float(j) / 6.0)
		var d1: Vector3 = s * cos(TAU * float(j + 1) / 6.0) + t * sin(TAU * float(j + 1) / 6.0)
		for q in [[a + d0 * ra, d0], [b + d0 * rb, d0], [b + d1 * rb, d1], [a + d0 * ra, d0], [b + d1 * rb, d1], [a + d1 * ra, d1]]:
			st.set_color(BARK_COL.srgb_to_linear())
			st.set_uv(Vector2.ZERO)
			st.set_normal(q[1])
			st.add_vertex(q[0])
