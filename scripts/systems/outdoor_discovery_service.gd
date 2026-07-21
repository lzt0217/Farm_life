class_name OutdoorDiscoveryService
extends RefCounted

const HIDDEN_GROVE_UNLOCKED := "forest_hidden_grove_unlocked"
const HIDDEN_GROVE_CHEST_CLAIMED := "forest_hidden_grove_chest_claimed"
const TRAVELING_CARTOGRAPHER_MET := "traveling_cartographer_met"
const OLD_BRIDGE_REPAIRED := "forest_old_bridge_repaired"
const FOREST_CAVE_CACHE_CLAIMED := "forest_cave_cache_claimed"
const FOREST_CAVE_MURAL_READ := "forest_cave_mural_read"
const FOREST_CAVE_ALCOVE_UNLOCKED := "forest_cave_alcove_unlocked"
const FOREST_CAVE_ORIN_BRIEFED := "forest_cave_orin_briefed"
const FOREST_CAVE_LINA_SAMPLE_COMPLETED := "forest_cave_lina_sample_completed"

static func cave_forage_claim_key(day: int) -> String:
	return "forest_cave_forage:%d" % maxi(day, 1)

static func cave_forage_item(events: Dictionary, day: int, season_index: int, flooded: bool) -> String:
	if not bool(events.get(FOREST_CAVE_ALCOVE_UNLOCKED, false)) or bool(events.get(cave_forage_claim_key(day), false)):
		return ""
	var roll := absi(day * 43 + season_index * 17 + (29 if flooded else 0)) % 100
	if roll >= (38 if flooded else 22):
		return ""
	if flooded:
		return "rain_mushroom"
	return "forest_mushroom" if roll % 3 != 0 else "wild_herb"

static func weather_event_key(location_id: String, day: int) -> String:
	return "weather_event:%s:%d" % [location_id, maxi(day, 1)]

static func is_weather_event_active(location_id: String, day: int, rainy: bool) -> bool:
	if not rainy or day <= 0:
		return false
	if location_id == "forest":
		return day % 4 == 1
	if location_id == "beach":
		return day % 5 == 2
	return false

static func is_rare_visitor_active(day: int, rainy: bool) -> bool:
	return day >= 7 and not rainy and day % 11 == 7

static func map_state(location_id: String, events: Dictionary, day: int, rainy: bool, previous_day_rainy := false, season_index := 0) -> Dictionary:
	var weather_key := weather_event_key(location_id, day)
	var cave_flooded := location_id == "forest" and previous_day_rainy
	return {
		"hidden_grove_unlocked": bool(events.get(HIDDEN_GROVE_UNLOCKED, false)),
		"hidden_grove_chest_claimed": bool(events.get(HIDDEN_GROVE_CHEST_CLAIMED, false)),
		"old_bridge_repaired": bool(events.get(OLD_BRIDGE_REPAIRED, false)),
		"cave_cache_claimed": bool(events.get(FOREST_CAVE_CACHE_CLAIMED, false)),
		"cave_alcove_unlocked": bool(events.get(FOREST_CAVE_ALCOVE_UNLOCKED, false)),
		"cave_flooded": cave_flooded,
		"cave_forage_item": cave_forage_item(events, day, season_index, cave_flooded),
		"weather_event_active": is_weather_event_active(location_id, day, rainy),
		"weather_event_claimed": bool(events.get(weather_key, false)),
		"rare_visitor_active": location_id == "forest" and is_rare_visitor_active(day, rainy),
		"rare_visitor_met": bool(events.get(TRAVELING_CARTOGRAPHER_MET, false)),
	}
