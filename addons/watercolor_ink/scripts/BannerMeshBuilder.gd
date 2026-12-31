class_name BannerMeshBuilder
extends RefCounted

# Builds subdivided top-pinned cloth banner meshes (with optional swallowtail)
# and ready-to-place flagstaff nodes driven by cloth_banner_wind.gdshader.

const SHADER_PATH: String = "res://addons/watercolor_ink/shaders/cloth_banner_wind.gdshader"
const SURFACE_SHADER_PATH: String = "res://addons/watercolor_ink/shaders/watercolor_surface.gdshader"


static func build_cloth_mesh(
	width: float = 0.95,
	height: float = 2.05,
	seg_x: int = 6,
	seg_y: int = 12,
	swallowtail: bool = true
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = seg_x + 1
	var rows: int = seg_y + 1
	for iy in range(rows):
		var v: float = float(iy) / float(seg_y)
		for ix in range(cols):
			var u: float = float(ix) / float(seg_x)
			var x: float = (u - 0.5) * width
			var notch: float = (1.0 - absf(u - 0.5) * 2.0) * height * 0.16 * v * v if swallowtail else 0.0
			var y: float = -(v * height - notch)
			st.set_normal(Vector3(0.0, 0.0, 1.0))
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(x, y, 0.0))
	for iy in range(seg_y):
		for ix in range(seg_x):
			var i0: int = iy * cols + ix
			var i1: int = i0 + 1
			var i2: int = i0 + cols
			var i3: int = i2 + 1
			st.add_index(i0)
			st.add_index(i1)
			st.add_index(i2)
			st.add_index(i1)
			st.add_index(i3)
			st.add_index(i2)
	return st.commit()


static func create_banner_material(palette_key: String, phase_offset: float = 0.0, wind_amp: float = 0.24) -> ShaderMaterial:
	var pal: Dictionary = NordicWatercolorPalette.get_palette(palette_key)
	var defs: Dictionary = NordicWatercolorPalette.get_watercolor_defaults()
	var mat := ShaderMaterial.new()
	mat.shader = ResourceLoader.load(SHADER_PATH) as Shader
	mat.set_shader_parameter("base_color", pal["primary"])
	mat.set_shader_parameter("secondary_color", pal["secondary"])
	mat.set_shader_parameter("emblem_color", pal["trim"])
	mat.set_shader_parameter("shadow_tint", pal["shadow"])
	mat.set_shader_parameter("mid_tint", defs["mid_tint"])
	mat.set_shader_parameter("highlight_tint", defs["highlight_tint"])
	mat.set_shader_parameter("emblem_style", int(pal["emblem"]))
	mat.set_shader_parameter("phase", phase_offset)
	mat.set_shader_parameter("wind_amp", wind_amp)
	return mat


static func build_banner_node(palette_key: String, pole_height: float = 3.8, phase_offset: float = 0.0) -> Node3D:
	var root := Node3D.new()
	var pole_mat := ShaderMaterial.new()
	pole_mat.shader = ResourceLoader.load(SURFACE_SHADER_PATH) as Shader
	pole_mat.set_shader_parameter("albedo_color", Color(0.36, 0.28, 0.21))
	pole_mat.set_shader_parameter("roughness_val", 0.90)

	var pole := MeshInstance3D.new()
	var pole_m := CylinderMesh.new()
	pole_m.top_radius = 0.042
	pole_m.bottom_radius = 0.058
	pole_m.height = pole_height
	pole_m.radial_segments = 8
	pole.mesh = pole_m
	pole.material_override = pole_mat
	pole.position = Vector3(0.0, pole_height * 0.5, 0.0)
	root.add_child(pole)

	var crossbar := MeshInstance3D.new()
	var bar_m := CylinderMesh.new()
	bar_m.top_radius = 0.028
	bar_m.bottom_radius = 0.028
	bar_m.height = 1.15
	bar_m.radial_segments = 8
	crossbar.mesh = bar_m
	crossbar.material_override = pole_mat
	crossbar.position = Vector3(0.0, pole_height - 0.14, 0.08)
	crossbar.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	root.add_child(crossbar)

	var cloth := MeshInstance3D.new()
	cloth.name = "Cloth"
	cloth.mesh = build_cloth_mesh(0.96, 2.05, 6, 12, true)
	cloth.material_override = create_banner_material(palette_key, phase_offset)
	cloth.position = Vector3(0.0, pole_height - 0.14, 0.11)
	root.add_child(cloth)
	return root
