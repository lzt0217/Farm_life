class_name PixelArtSpec
extends RefCounted

const TILE_SIZE := 32
const PLAYER_FRAME_SIZE := Vector2i(32, 48)
const TOOL_FRAME_SIZE := Vector2i(48, 48)
const ANIMAL_FRAME_SIZE := Vector2i(48, 48)
const CROP_FRAME_SIZE := Vector2i(32, 32)

const OUTLINE_PX := 1
const LARGE_OBJECT_OUTLINE_PX := 2
const DETAIL_LINE_PX := 1
const SHADOW_OFFSET := Vector2i(2, 3)
const SHADOW_ALPHA := 0.20
const SATURATION_BACKGROUND := Vector2(0.35, 0.62)
const SATURATION_INTERACTIVE := Vector2(0.48, 0.78)
const SATURATION_RARE_ACCENT := Vector2(0.70, 0.92)
const HIGHLIGHT_AREA_MAX_RATIO := 0.25

# 动画节奏保持低帧率和整数像素位移，避免像素画在运行时出现模糊插值。
const ANIMATION_RULES := {
	"player_walk_fps": 6.0,
	"player_tool_fps": 8.0,
	"crop_sway_fps": 4.0,
	"animal_idle_fps": 4.0,
	"animal_walk_fps": 6.0,
	"water_fps": 4.0,
	"weather_fps": 8.0,
}

const PALETTE := {
	"outline": "262626",
	"outline_warm": "3d291d",
	"shadow": "050403",
	"grass": "6fa755",
	"grass_dark": "568c46",
	"grass_light": "82bf65",
	"path": "c9a66b",
	"path_dark": "9c7a47",
	"soil": "9a673c",
	"soil_dark": "664026",
	"water": "4e9ad0",
	"water_light": "8cd7f4",
	"sand": "d8bd77",
	"sand_dark": "b89155",
	"wood": "8a5a35",
	"wood_dark": "5d361c",
	"roof": "6f3c2e",
	"wall": "b66a4d",
	"door": "704832",
	"stone": "9ca8a6",
	"stone_dark": "6f7a7a",
	"leaf": "4f8a43",
	"leaf_light": "86cc6b",
	"flower_pink": "f8b8d4",
	"flower_yellow": "fff0a8",
	"accent_gold": "f1d86a",
	"ui_panel": "171711",
	"ui_border": "d3b780",
}

const SCALE_RULES := {
	"crop": Vector2i(18, 24),
	"forage": Vector2i(14, 14),
	"rock": Vector2i(20, 16),
	"small_tree_tile": Vector2i(28, 32),
	"npc_body": Vector2i(18, 34),
	"animal_small": Vector2i(26, 20),
	"animal_large": Vector2i(34, 24),
	"building_small": Vector2i(3, 2),
	"building_medium": Vector2i(5, 4),
	"building_large": Vector2i(8, 6),
}

const PROPORTION_RULES := {
	"tile": Vector2i(32, 32),
	"player_frame": Vector2i(32, 48),
	"npc_frame": Vector2i(32, 48),
	"tool_frame": Vector2i(48, 48),
	"ui_icon_small": Vector2i(24, 24),
	"ui_icon": Vector2i(32, 32),
	"door_width_px": Vector2i(26, 36),
	"memory_landmark_min_tiles": Vector2i(1, 2),
	"memory_landmark_preferred_tiles": Vector2i(2, 2),
}

const ATLAS_RULES := {
	"farm_tiles": {"tile_size": Vector2i(32, 32), "atlas_size": Vector2i(8, 9), "path": "res://assets/tiles/farm_tiles.png"},
	"outdoor_tiles": {"tile_size": Vector2i(32, 32), "atlas_size": Vector2i(80, 1), "path": "res://assets/tiles/outdoor_tiles.png"},
	"interior_tiles": {"tile_size": Vector2i(32, 32), "atlas_size": Vector2i(8, 5), "path": "res://assets/tiles/interior_tiles.png"},
	"player": {"frame_size": Vector2i(32, 48), "sheet_size": Vector2i(3, 4), "path": "res://assets/characters/player_v1.png"},
	"tools": {"frame_size": Vector2i(48, 48), "sheet_size": Vector2i(3, 28), "path": "res://assets/characters/tool_actions_placeholder.png"},
	"animals": {"frame_size": Vector2i(48, 48), "sheet_size": Vector2i(4, 5), "path": "res://assets/animals/animals_v1.png"},
	"crops": {"frame_size": Vector2i(32, 32), "sheet_size": Vector2i(4, 29), "path": "res://assets/crops/crops_v1.png"},
}

static func color(name: String, alpha := 1.0) -> Color:
	var hex: String = str(PALETTE.get(name, "ffffff"))
	var result := Color(hex)
	result.a = alpha
	return result

static func palette_names() -> PackedStringArray:
	var names := PackedStringArray()
	for key in PALETTE.keys():
		names.append(str(key))
	names.sort()
	return names

static func scale_rule(name: String) -> Vector2i:
	return SCALE_RULES.get(name, Vector2i.ZERO)

static func proportion_rule(name: String) -> Vector2i:
	return PROPORTION_RULES.get(name, Vector2i.ZERO)

static func atlas_rule(name: String) -> Dictionary:
	return ATLAS_RULES.get(name, {})

static func animation_fps(name: String) -> float:
	return float(ANIMATION_RULES.get(name, 1.0))
