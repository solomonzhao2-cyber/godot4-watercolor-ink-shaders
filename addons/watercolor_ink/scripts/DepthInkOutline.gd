class_name DepthInkOutline
extends RefCounted

# Plug-and-play Camera3D attachment helper for depth_ink_outline.gdshader.
# Reuses a shared QuadMesh & ShaderMaterial cache, sets extra_cull_margin=16384
# to avoid frustum popping, and safely uses queue_free() on detach.

const SHADER_PATH: String = "res://addons/watercolor_ink/shaders/depth_ink_outline.gdshader"
const OVERLAY_NAME: String = "DepthInkOverlay"

static var _shader: Shader = null
static var _quad_mesh: QuadMesh = null
static var _mat_cache: Dictionary = {}


static func clear_cache() -> void:
	_mat_cache.clear()
	_shader = null
	_quad_mesh = null


static func get_shader() -> Shader:
	if _shader == null and ResourceLoader.exists(SHADER_PATH):
		_shader = ResourceLoader.load(SHADER_PATH) as Shader
	return _shader


static func _get_quad_mesh() -> QuadMesh:
	if _quad_mesh == null:
		var q := QuadMesh.new()
		q.size = Vector2(2.0, 2.0)
		_quad_mesh = q
	return _quad_mesh


static func get_material(preset: String = "showcase") -> ShaderMaterial:
	var key: String = "closeup" if preset == "closeup" else "showcase"
	if _mat_cache.has(key):
		return _mat_cache[key] as ShaderMaterial
	var sh: Shader = get_shader()
	if sh == null:
		return null
	var cfg: Dictionary = NordicWatercolorPalette.get_outline_defaults(key)
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.render_priority = 20
	for pk in ["ink_color", "line_width", "depth_thresh", "max_alpha", "fade_start", "fade_end", "min_world_y"]:
		mat.set_shader_parameter(pk, cfg[pk])
	_mat_cache[key] = mat
	return mat


static func attach_or_update(cam: Camera3D, preset: String = "showcase", enabled: bool = true) -> Dictionary:
	if cam == null or not is_instance_valid(cam) or cam.is_queued_for_deletion():
		push_error("DepthInkOutline.attach_or_update: invalid camera")
		return {"ok": false, "msg": "invalid_camera"}
	if not enabled:
		var ov_off: Node = cam.get_node_or_null(OVERLAY_NAME)
		if ov_off is MeshInstance3D:
			(ov_off as MeshInstance3D).visible = false
		return {"ok": true, "attached": false, "overlay": ov_off}

	var mat: ShaderMaterial = get_material(preset)
	if mat == null:
		push_error("DepthInkOutline: shader unavailable at " + SHADER_PATH)
		return {"ok": false, "msg": "shader_unavailable"}

	var mi: MeshInstance3D = cam.get_node_or_null(OVERLAY_NAME) as MeshInstance3D
	if mi == null:
		mi = MeshInstance3D.new()
		mi.name = OVERLAY_NAME
		mi.mesh = _get_quad_mesh()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 16384.0
		mi.position = Vector3(0.0, 0.0, -1.0)
		cam.add_child(mi)
	mi.material_override = mat
	mi.visible = true
	return {"ok": true, "attached": true, "overlay": mi, "material": mat}


static func detach(cam: Camera3D) -> bool:
	if cam == null or not is_instance_valid(cam):
		return false
	var ov: Node = cam.get_node_or_null(OVERLAY_NAME)
	if ov == null:
		return false
	cam.remove_child(ov)
	ov.queue_free()
	return true


static func set_param(preset: String, param_name: String, value: Variant) -> void:
	var mat: ShaderMaterial = get_material(preset)
	if mat != null:
		mat.set_shader_parameter(param_name, value)
