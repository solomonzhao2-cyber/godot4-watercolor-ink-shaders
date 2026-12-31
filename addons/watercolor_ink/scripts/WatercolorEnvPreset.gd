class_name WatercolorEnvPreset
extends RefCounted

# Zero-texture Nordic golden-hour lighting & ACES WorldEnvironment preset.
# Balances the 0.56-0.60 watercolor diffuse attenuation so shadows stay crisp cool slate
# while sunlit planes glow warm without blowing out highlights.


static func apply_nordic_daylight(parent: Node3D) -> Dictionary:
	var we := WorldEnvironment.new()
	we.name = "NordicWorldEnv"

	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.34, 0.50, 0.72)
	sky_mat.sky_horizon_color = Color(0.77, 0.83, 0.87)
	sky_mat.ground_bottom_color = Color(0.24, 0.30, 0.35)
	sky_mat.ground_horizon_color = Color(0.68, 0.73, 0.74)
	sky_mat.sun_angle_max = 18.0
	sky_mat.sun_curve = 0.14

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.04
	env.tonemap_white = 5.6
	env.glow_enabled = false
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.52
	env.ambient_light_color = Color(0.56, 0.64, 0.82)
	env.ambient_light_energy = 0.90
	env.ssao_enabled = true
	env.ssao_radius = 0.95
	env.ssao_intensity = 1.25
	env.ssao_power = 1.30
	env.ssao_light_affect = 0.16
	env.fog_enabled = true
	env.fog_light_color = Color(0.80, 0.85, 0.88)
	env.fog_light_energy = 0.96
	env.fog_sky_affect = 0.45
	env.fog_density = 0.0022
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 1.02
	we.environment = env
	parent.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "WarmSunKey"
	sun.light_color = Color(1.0, 0.91, 0.78)
	sun.light_energy = 1.50
	sun.light_specular = 0.38
	sun.rotation_degrees = Vector3(-34.0, 36.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 72.0
	sun.shadow_opacity = 0.58
	sun.shadow_blur = 1.15
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.0
	parent.add_child(sun)

	var rim := DirectionalLight3D.new()
	rim.name = "ColdSkyRim"
	rim.light_color = Color(0.55, 0.65, 0.86)
	rim.light_energy = 0.56
	rim.light_specular = 0.14
	rim.rotation_degrees = Vector3(-20.0, -142.0, 0.0)
	rim.shadow_enabled = false
	parent.add_child(rim)

	return {"env": env, "sun": sun, "rim": rim}
