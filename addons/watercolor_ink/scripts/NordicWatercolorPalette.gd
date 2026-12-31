class_name NordicWatercolorPalette
extends RefCounted

# Curated low-saturation Nordic watercolor palettes and shader defaults.

const SHADOW_COLD_SLATE := Color(0.22, 0.34, 0.49)
const MID_WATERCOLOR := Color(0.92, 0.92, 0.90)
const HIGHLIGHT_WARM := Color(1.04, 0.99, 0.90)
const INK_DARK_SLATE := Color(0.11, 0.15, 0.21)
const RIM_MIST_BLUE := Color(0.64, 0.78, 0.90)

const PALETTE_KEYS: PackedStringArray = [
	"nordic_slate", "crimson_clay", "moss_sage", "ochre_forge", "dusk_violet", "harbor_teal",
]

const PALETTES: Dictionary = {
	"nordic_slate": {
		"label": "Nordic Slate",
		"primary": Color(0.21, 0.36, 0.53),
		"secondary": Color(0.16, 0.27, 0.41),
		"trim": Color(0.74, 0.59, 0.28),
		"stone": Color(0.72, 0.69, 0.63),
		"shadow": Color(0.22, 0.34, 0.49),
		"emblem": 0,
	},
	"crimson_clay": {
		"label": "Crimson Clay",
		"primary": Color(0.58, 0.22, 0.24),
		"secondary": Color(0.42, 0.16, 0.18),
		"trim": Color(0.76, 0.61, 0.30),
		"stone": Color(0.75, 0.70, 0.61),
		"shadow": Color(0.24, 0.32, 0.46),
		"emblem": 1,
	},
	"moss_sage": {
		"label": "Moss Sage",
		"primary": Color(0.23, 0.44, 0.35),
		"secondary": Color(0.16, 0.33, 0.26),
		"trim": Color(0.77, 0.81, 0.77),
		"stone": Color(0.70, 0.71, 0.67),
		"shadow": Color(0.20, 0.34, 0.45),
		"emblem": 3,
	},
	"ochre_forge": {
		"label": "Ochre Forge",
		"primary": Color(0.58, 0.38, 0.22),
		"secondary": Color(0.42, 0.27, 0.16),
		"trim": Color(0.74, 0.68, 0.56),
		"stone": Color(0.65, 0.63, 0.60),
		"shadow": Color(0.21, 0.31, 0.44),
		"emblem": 2,
	},
	"dusk_violet": {
		"label": "Dusk Violet",
		"primary": Color(0.38, 0.30, 0.55),
		"secondary": Color(0.27, 0.21, 0.42),
		"trim": Color(0.63, 0.74, 0.83),
		"stone": Color(0.68, 0.69, 0.72),
		"shadow": Color(0.23, 0.31, 0.50),
		"emblem": 4,
	},
	"harbor_teal": {
		"label": "Harbor Teal",
		"primary": Color(0.22, 0.52, 0.56),
		"secondary": Color(0.16, 0.39, 0.44),
		"trim": Color(0.83, 0.80, 0.72),
		"stone": Color(0.73, 0.71, 0.66),
		"shadow": Color(0.21, 0.35, 0.48),
		"emblem": 5,
	},
}


static func get_palette(key: String) -> Dictionary:
	var k: String = key if PALETTES.has(key) else "nordic_slate"
	return (PALETTES[k] as Dictionary).duplicate()


static func get_watercolor_defaults() -> Dictionary:
	return {
		"fusion_strength": 1.0,
		"shadow_tint": SHADOW_COLD_SLATE,
		"mid_tint": MID_WATERCOLOR,
		"highlight_tint": HIGHLIGHT_WARM,
		"rim_tint": RIM_MIST_BLUE,
		"paper_strength": 0.06,
		"rim_strength": 0.11,
		"noise_suppress": 0.42,
	}


static func get_outline_defaults(preset: String = "showcase") -> Dictionary:
	if preset == "closeup":
		return {
			"ink_color": INK_DARK_SLATE,
			"line_width": 0.72,
			"depth_thresh": 0.018,
			"max_alpha": 0.42,
			"fade_start": 14.0,
			"fade_end": 42.0,
			"min_world_y": -1000.0,
		}
	return {
		"ink_color": INK_DARK_SLATE,
		"line_width": 0.78,
		"depth_thresh": 0.020,
		"max_alpha": 0.45,
		"fade_start": 32.0,
		"fade_end": 96.0,
		"min_world_y": -1000.0,
	}
