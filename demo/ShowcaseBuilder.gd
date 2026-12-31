extends Node3D

# ============================================================================
# Interactive Zero-External-Asset 3D Showcase (demo/ShowcaseBuilder.gd)
# Demonstrates all 6 shaders in addons/watercolor_ink/ using 100% procedural
# geometry, an Image.FORMAT_RF float heightmap, and real-time HUD controls.
#
# CLI modes:
#   -- --headless-smoke   Run 1 frame after build and quit(0) for CI compile checks
#   -- --capture-shots    Capture 3 README comparison PNGs into docs/screenshots/
# ============================================================================

const SURFACE_SHADER := preload("res://addons/watercolor_ink/shaders/watercolor_surface.gdshader")
const FACTION_SHADER := preload("res://addons/watercolor_ink/shaders/faction_pbr_tint.gdshader")
const TERRAIN_SHADER := preload("res://addons/watercolor_ink/shaders/painted_terrain_blocks.gdshader")

const TERRAIN_SIZE: float = 60.0
const TERRAIN_RES: int = 128

var _cam: Camera3D
var _ui_layer: CanvasLayer
var _faction_mats: Array[ShaderMaterial] = []
var _surface_mats: Array[ShaderMaterial] = []
var _foliage_mat: ShaderMaterial
var _outline_enabled: bool = true
var _fusion_strength: float = 1.0
var _foliage_clear_enabled: bool = true
var _active_view: int = 0
var _orbit_angle: float = 0.0
var _auto_orbit: bool = true
var _status_label: Label


func _ready() -> void:
	WatercolorEnvPreset.apply_nordic_daylight(self)
	_build_painted_terrain()
	_build_nordic_keep()
	_build_six_banners()
	_build_six_faction_statues()
	_build_foliage_grove()
	_setup_camera()
	_build_hud()
	_apply_camera_view(0)

	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--headless-smoke"):
		call_deferred("_run_headless_smoke")
	elif args.has("--capture-shots"):
		_auto_orbit = false
		call_deferred("_run_capture_shots")


func _process(delta: float) -> void:
	if _auto_orbit and _active_view == 0 and _cam != null:
		_orbit_angle += delta * 0.14
		var r: float = 16.5
		_cam.position = Vector3(sin(_orbit_angle) * r, 7.2, cos(_orbit_angle) * r)
		_cam.look_at(Vector3(0.0, 2.2, 0.0), Vector3.UP)


func _terrain_height(x: float, z: float) -> float:
	var dist: float = Vector2(x, z).length()
	var plaza_flat: float = smoothstep(8.5, 16.0, dist)
	var ridge: float = (sin(x * 0.17) * cos(z * 0.14) * 2.2 + sin((x + z) * 0.09) * 1.4) * plaza_flat
	var cliff: float = smoothstep(18.0, 28.0, dist) * 2.6 * (0.45 + 0.55 * sin(x * 0.23 - z * 0.19))
	return maxf(-0.2, ridge + cliff)


func _build_painted_terrain() -> void:
	# Generate exact Image.FORMAT_RF heightmap + RGBA8 mask (R=road, G=shade)
	var h_img := Image.create_empty(TERRAIN_RES, TERRAIN_RES, false, Image.FORMAT_RF)
	var m_img := Image.create_empty(TERRAIN_RES, TERRAIN_RES, false, Image.FORMAT_RGBA8)
	for iy in range(TERRAIN_RES):
		var v: float = float(iy) / float(TERRAIN_RES - 1)
		var wz: float = (v - 0.5) * TERRAIN_SIZE
		for ix in range(TERRAIN_RES):
			var u: float = float(ix) / float(TERRAIN_RES - 1)
			var wx: float = (u - 0.5) * TERRAIN_SIZE
			var h: float = _terrain_height(wx, wz)
			h_img.set_pixel(ix, iy, Color(h, 0.0, 0.0, 1.0))
			# Dirt road curving from south (+Z) into central plaza
			var road_cx: float = sin(wz * 0.14) * 2.2
			var road_d: float = absf(wx - road_cx)
			var road_mask: float = clampf(1.0 - smoothstep(1.3, 2.5, road_d), 0.0, 1.0) * smoothstep(-3.0, 2.0, wz)
			var plaza_ring: float = clampf(1.0 - smoothstep(4.2, 6.2, Vector2(wx, wz).length()), 0.0, 1.0)
			var road_val: float = maxf(road_mask, plaza_ring * 0.82)
			var shade_val: float = smoothstep(10.0, 21.0, Vector2(wx, wz).length()) * 0.65
			m_img.set_pixel(ix, iy, Color(road_val, shade_val, 0.0, 1.0))

	var h_tex := ImageTexture.create_from_image(h_img)
	var m_tex := ImageTexture.create_from_image(m_img)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 84
	for iz in range(segs + 1):
		var fz: float = float(iz) / float(segs)
		var wz: float = (fz - 0.5) * TERRAIN_SIZE
		for ix in range(segs + 1):
			var fx: float = float(ix) / float(segs)
			var wx: float = (fx - 0.5) * TERRAIN_SIZE
			st.set_uv(Vector2(fx, fz))
			st.add_vertex(Vector3(wx, _terrain_height(wx, wz), wz))
	var cols: int = segs + 1
	for iz in range(segs):
		for ix in range(segs):
			var i0: int = iz * cols + ix
			var i1: int = i0 + 1
			var i2: int = i0 + cols
			var i3: int = i2 + 1
			st.add_index(i0)
			st.add_index(i1)
			st.add_index(i2)
			st.add_index(i1)
			st.add_index(i3)
			st.add_index(i2)
	st.generate_normals()

	var mat := ShaderMaterial.new()
	mat.shader = TERRAIN_SHADER
	mat.set_shader_parameter("hmap", h_tex)
	mat.set_shader_parameter("mask", m_tex)
	mat.set_shader_parameter("size", TERRAIN_SIZE)
	mat.set_shader_parameter("res", float(TERRAIN_RES))

	var terrain_mi := MeshInstance3D.new()
	terrain_mi.name = "PaintedTerrain"
	terrain_mi.mesh = st.commit()
	terrain_mi.material_override = mat
	add_child(terrain_mi)


func _make_surface_mat(albedo: Color, rough: float = 0.88, metal: float = 0.0, emit: Color = Color.BLACK, emit_e: float = 0.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE_SHADER
	mat.set_shader_parameter("albedo_color", albedo)
	mat.set_shader_parameter("roughness_val", rough)
	mat.set_shader_parameter("metallic_val", metal)
	mat.set_shader_parameter("emit_color", emit)
	mat.set_shader_parameter("emit_energy", emit_e)
	_surface_mats.append(mat)
	return mat


func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _build_nordic_keep() -> void:
	var keep := Node3D.new()
	keep.name = "NordicKeep"
	keep.position = Vector3(0.0, 0.0, -3.2)
	add_child(keep)

	var stone_light := _make_surface_mat(Color(0.74, 0.71, 0.65), 0.90)
	var stone_dark := _make_surface_mat(Color(0.55, 0.54, 0.52), 0.92)
	var roof_slate := _make_surface_mat(Color(0.24, 0.34, 0.45), 0.82)
	var wood_dark := _make_surface_mat(Color(0.36, 0.27, 0.20), 0.90)
	var window_glow := _make_surface_mat(Color(0.95, 0.74, 0.38), 0.5, 0.0, Color(1.0, 0.72, 0.32), 1.35)

	# Stepped plinth & main watchtower
	_add_box(keep, Vector3(6.6, 0.9, 6.6), Vector3(0.0, 0.45, 0.0), stone_dark)
	_add_box(keep, Vector3(4.6, 5.8, 4.6), Vector3(0.0, 3.8, 0.0), stone_light)
	_add_box(keep, Vector3(5.2, 0.55, 5.2), Vector3(0.0, 6.85, 0.0), stone_dark)

	# Crenellations around top parapet
	for side_z in [-2.35, 2.35]:
		for bx in [-2.0, -0.68, 0.68, 2.0]:
			_add_box(keep, Vector3(0.72, 0.72, 0.44), Vector3(bx, 7.45, side_z), stone_light)
	for side_x in [-2.35, 2.35]:
		for bz in [-1.1, 1.1]:
			_add_box(keep, Vector3(0.44, 0.72, 0.72), Vector3(side_x, 7.45, bz), stone_light)

	# Steep Nordic pitched spire roof
	var roof := MeshInstance3D.new()
	var pyr := CylinderMesh.new()
	pyr.top_radius = 0.08
	pyr.bottom_radius = 2.75
	pyr.height = 3.2
	pyr.radial_segments = 4
	roof.mesh = pyr
	roof.material_override = roof_slate
	roof.position = Vector3(0.0, 8.7, 0.0)
	roof.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	keep.add_child(roof)

	# Flank curtain wall wings + timber gate + warm glowing windows
	_add_box(keep, Vector3(3.6, 3.1, 1.3), Vector3(-4.0, 1.55, 0.6), stone_light)
	_add_box(keep, Vector3(3.6, 3.1, 1.3), Vector3(4.0, 1.55, 0.6), stone_light)
	_add_box(keep, Vector3(1.5, 2.3, 0.25), Vector3(0.0, 1.95, 2.32), wood_dark)
	_add_box(keep, Vector3(0.55, 1.05, 0.16), Vector3(-1.1, 4.7, 2.32), window_glow)
	_add_box(keep, Vector3(0.55, 1.05, 0.16), Vector3(1.1, 4.7, 2.32), window_glow)


func _build_six_banners() -> void:
	var slots: Array = [
		Vector3(-5.2, 0.0, 1.2),
		Vector3(-3.3, 0.0, 0.6),
		Vector3(-1.6, 0.0, 0.3),
		Vector3(1.6, 0.0, 0.3),
		Vector3(3.3, 0.0, 0.6),
		Vector3(5.2, 0.0, 1.2),
	]
	for i in range(NordicWatercolorPalette.PALETTE_KEYS.size()):
		var key: String = NordicWatercolorPalette.PALETTE_KEYS[i]
		var pos: Vector3 = slots[i]
		pos.y = _terrain_height(pos.x, pos.z)
		var b: Node3D = BannerMeshBuilder.build_banner_node(key, 3.9, float(i) * 1.05)
		b.position = pos
		add_child(b)


func _create_faction_mat(pal: Dictionary, is_metal: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = FACTION_SHADER
	mat.set_shader_parameter("has_albedo_tex", 0.0)
	mat.set_shader_parameter("primary_color", pal["primary"])
	mat.set_shader_parameter("secondary_color", pal["trim"])
	mat.set_shader_parameter("shadow_tint", pal["shadow"])
	mat.set_shader_parameter("fusion_strength", _fusion_strength)
	if is_metal:
		# High metallic automatically bypasses cloth tint & triggers steel highlight lift
		mat.set_shader_parameter("base_albedo", Color(0.50, 0.54, 0.58))
		mat.set_shader_parameter("metallic_val", 0.84)
		mat.set_shader_parameter("roughness_val", 0.32)
	else:
		# sRGB 0.58 gives shade^1.85 ~= 0.70 for saturated Nordic watercolor cloth
		mat.set_shader_parameter("base_albedo", Color(0.58, 0.58, 0.58))
		mat.set_shader_parameter("tint_strength", 0.96)
		mat.set_shader_parameter("metallic_val", 0.04)
		mat.set_shader_parameter("roughness_val", 0.82)
	_faction_mats.append(mat)
	return mat


func _build_six_faction_statues() -> void:
	# Six stylized armored soldier silhouettes demonstrating cloth tint + steel preservation
	for i in range(NordicWatercolorPalette.PALETTE_KEYS.size()):
		var key: String = NordicWatercolorPalette.PALETTE_KEYS[i]
		var pal: Dictionary = NordicWatercolorPalette.get_palette(key)
		var cloth_mat: ShaderMaterial = _create_faction_mat(pal, false)
		var steel_mat: ShaderMaterial = _create_faction_mat(pal, true)

		var unit := Node3D.new()
		var x: float = -4.5 + float(i) * 1.8
		var z: float = 3.2
		unit.position = Vector3(x, _terrain_height(x, z), z)
		add_child(unit)

		# Pedestal
		var ped := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.52
		pm.bottom_radius = 0.58
		pm.height = 0.24
		pm.radial_segments = 10
		ped.mesh = pm
		ped.material_override = _make_surface_mat(pal["stone"], 0.90)
		ped.position = Vector3(0.0, 0.12, 0.0)
		unit.add_child(ped)

		# Tunic torso (cloth-tinted) + per-instance shade_bias variation
		var torso := MeshInstance3D.new()
		var tm := CapsuleMesh.new()
		tm.radius = 0.34
		tm.height = 1.18
		torso.mesh = tm
		torso.material_override = cloth_mat
		torso.set_instance_shader_parameter("shade_bias", (float(i) - 2.5) * 0.025)
		torso.position = Vector3(0.0, 0.80, 0.0)
		unit.add_child(torso)

		# Steel pauldrons & helm (auto-protected from faction dye by metallic mask)
		var helm := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.24
		hm.height = 0.48
		helm.mesh = hm
		helm.material_override = steel_mat
		helm.position = Vector3(0.0, 1.54, 0.0)
		unit.add_child(helm)

		for sx in [-0.36, 0.36]:
			var pauldron := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.17
			sp.height = 0.28
			pauldron.mesh = sp
			pauldron.material_override = steel_mat
			pauldron.position = Vector3(sx, 1.22, 0.0)
			unit.add_child(pauldron)

		# Kite shield with faction cloth face + steel rim
		var shield := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.56, 0.84, 0.08)
		shield.mesh = sm
		shield.material_override = cloth_mat
		shield.position = Vector3(-0.34, 0.83, 0.32)
		shield.rotation_degrees = Vector3(0.0, -18.0, 0.0)
		unit.add_child(shield)


func _build_foliage_grove() -> void:
	_foliage_mat = ProceduralFoliageBuilder.create_foliage_material(5.2)
	var oak_a: ArrayMesh = ProceduralFoliageBuilder.build_oak_mesh(17)
	var oak_b: ArrayMesh = ProceduralFoliageBuilder.build_oak_mesh(43)
	var pine_a: ArrayMesh = ProceduralFoliageBuilder.build_pine_mesh(31)

	# Dedicated hero foreground oak positioned at (-6.8, y, 8.6) so panoramic view stays unobstructed,
	# while camera view #3 stands directly behind this oak looking toward the keep.
	var placements: Array = [
		[Vector3(-6.8, 0.0, 8.6), oak_a, 1.0],
		[Vector3(-9.6, 0.0, -1.5), oak_b, 1.1],
		[Vector3(9.6, 0.0, -2.0), oak_a, 1.05],
		[Vector3(-11.8, 0.0, 4.8), pine_a, 1.05],
		[Vector3(11.4, 0.0, 4.4), pine_a, 1.0],
		[Vector3(-7.4, 0.0, -9.2), pine_a, 1.15],
		[Vector3(7.6, 0.0, -9.8), pine_a, 1.12],
		[Vector3(0.5, 0.0, -12.4), oak_b, 1.18],
	]
	for idx in range(placements.size()):
		var item: Array = placements[idx]
		var pos: Vector3 = item[0]
		pos.y = _terrain_height(pos.x, pos.z)
		var mi := MeshInstance3D.new()
		mi.name = "Tree_%d" % idx
		mi.mesh = item[1] as ArrayMesh
		mi.material_override = _foliage_mat
		mi.position = pos
		mi.scale = Vector3.ONE * float(item[2])
		add_child(mi)


func _setup_camera() -> void:
	_cam = Camera3D.new()
	_cam.name = "ShowcaseCamera"
	_cam.fov = 46.0
	_cam.near = 0.15
	_cam.far = 160.0
	add_child(_cam)
	_cam.current = true
	DepthInkOutline.attach_or_update(_cam, "showcase", true)


func _apply_camera_view(idx: int) -> void:
	_active_view = idx
	if idx == 0:
		_cam.position = Vector3(7.2, 6.4, 15.2)
		_cam.look_at(Vector3(0.0, 2.6, -0.8), Vector3.UP)
	elif idx == 1:
		# Centered directly on the 6 statues & keep so split-screen cuts cleanly through the composition
		_cam.position = Vector3(0.9, 2.35, 8.2)
		_cam.look_at(Vector3(0.9, 1.35, 2.8), Vector3.UP)
	else:
		# Placed behind the foreground oak at (-6.8, y, 8.6) aimed slightly left so the solid trunk stands clearly right of center while the keep & banners appear beside it
		_cam.position = Vector3(-8.8, 3.2, 11.2)
		_cam.look_at(Vector3(-1.6, 2.4, -1.0), Vector3.UP)


func _set_fusion_strength(val: float) -> void:
	_fusion_strength = clampf(val, 0.0, 1.0)
	for m in _faction_mats:
		m.set_shader_parameter("fusion_strength", _fusion_strength)
	_update_status()


func _set_outline_enabled(en: bool) -> void:
	_outline_enabled = en
	DepthInkOutline.attach_or_update(_cam, "showcase", _outline_enabled)
	_update_status()


func _set_foliage_clear_enabled(en: bool) -> void:
	_foliage_clear_enabled = en
	if _foliage_mat != null:
		_foliage_mat.set_shader_parameter("clear_len", 5.8 if _foliage_clear_enabled else 0.0)
	_update_status()


func _update_status() -> void:
	if _status_label != null:
		_status_label.text = "fusion=%.2f | ink=%s | clear_canopy=%s" % [
			_fusion_strength,
			"ON" if _outline_enabled else "OFF",
			"ON" if _foliage_clear_enabled else "OFF",
		]


func _build_hud() -> void:
	_ui_layer = CanvasLayer.new()
	add_child(_ui_layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.15, 0.18, 0.84)
	sb.border_color = Color(0.74, 0.59, 0.28, 0.7)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	_ui_layer.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "Nordic Watercolor & Depth-Ink Showcase"
	title.add_theme_font_size_override("font_size", 14)
	vb.add_child(title)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.modulate = Color(0.84, 0.88, 0.90)
	vb.add_child(_status_label)
	_update_status()

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = 1.0
	slider.custom_minimum_size = Vector2(220, 20)
	slider.value_changed.connect(_set_fusion_strength)
	vb.add_child(slider)

	var cb := CheckButton.new()
	cb.text = "Depth Ink Outline"
	cb.button_pressed = true
	cb.toggled.connect(_set_outline_enabled)
	vb.add_child(cb)

	var cb_foliage := CheckButton.new()
	cb_foliage.text = "Camera-Avoid Foliage"
	cb_foliage.button_pressed = true
	cb_foliage.toggled.connect(_set_foliage_clear_enabled)
	vb.add_child(cb_foliage)

	var views: Array[String] = ["1. Panorama", "2. Faction Tint", "3. Camera-Avoid Tree"]
	for i in range(views.size()):
		var btn := Button.new()
		btn.text = views[i]
		btn.pressed.connect(func():
			_auto_orbit = (i == 0)
			_apply_camera_view(i)
		)
		vb.add_child(btn)


func _run_headless_smoke() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	print("SHOWCASE_SMOKE_OK faction_mats=%d surface_mats=%d" % [_faction_mats.size(), _surface_mats.size()])
	get_tree().quit(0)


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _make_split_image(left_img: Image, right_img: Image) -> Image:
	var w: int = left_img.get_width()
	var h: int = left_img.get_height()
	var out: Image = left_img.duplicate()
	var half: int = w / 2
	out.blit_rect(right_img, Rect2i(half, 0, w - half, h), Vector2i(half, 0))
	# Crisp 3px vertical divider down the center
	for y in range(h):
		for dx in range(-1, 2):
			out.set_pixel(clampi(half + dx, 0, w - 1), y, Color(0.96, 0.94, 0.88, 1.0))
	return out


func _run_capture_shots() -> void:
	_ui_layer.visible = false
	var out_dir: String = ProjectSettings.globalize_path("res://docs/screenshots")
	DirAccess.make_dir_recursive_absolute(out_dir)

	# 1. Hero Panorama (all 6 shaders together)
	_apply_camera_view(0)
	_set_fusion_strength(1.0)
	_set_outline_enabled(true)
	_foliage_mat.set_shader_parameter("clear_len", 5.2)
	await _wait_frames(12)
	var img1: Image = get_viewport().get_texture().get_image()
	img1.save_png(out_dir.path_join("01_nordic_panorama.png"))

	# 2. Split comparison: Left = Standard PBR (fusion=0, outline=OFF) vs Right = Watercolor + Depth Ink (fusion=1, outline=ON)
	_apply_camera_view(1)
	_set_fusion_strength(0.0)
	_set_outline_enabled(false)
	await _wait_frames(8)
	var img2_left: Image = get_viewport().get_texture().get_image()

	_set_fusion_strength(1.0)
	_set_outline_enabled(true)
	await _wait_frames(8)
	var img2_right: Image = get_viewport().get_texture().get_image()
	_make_split_image(img2_left, img2_right).save_png(out_dir.path_join("02_pbr_vs_watercolor_split.png"))

	# 3. Split comparison: Camera-Avoid Foliage (Left = clear_len=0 blocked vs Right = clear_len=5.8 collapsed canopy, trunk intact)
	_apply_camera_view(2)
	_set_fusion_strength(1.0)
	_set_outline_enabled(true)
	_foliage_mat.set_shader_parameter("clear_len", 0.0)
	await _wait_frames(8)
	var img3_left: Image = get_viewport().get_texture().get_image()

	_foliage_mat.set_shader_parameter("clear_len", 5.8)
	await _wait_frames(8)
	var img3_right: Image = get_viewport().get_texture().get_image()
	_make_split_image(img3_left, img3_right).save_png(out_dir.path_join("03_camera_avoid_foliage_split.png"))

	print("SHOWCASE_CAPTURE_OK dir=%s count=3" % out_dir)
	get_tree().quit(0)
