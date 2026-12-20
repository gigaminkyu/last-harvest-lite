extends Node
## Tiny stand-in target so the F1 Live Balance Panel can be shown in the Lite
## demo without the full Scarcity Director. In the full kit, pass the
## LHScarcityDirector instead — it exposes the same two methods.

var values: Dictionary = {
	"consumption.ration_per_person": 1.0,
	"consumption.water_per_person": 0.7,
	"spoilage.base_decay_per_day": 0.16,
	"spoilage.fridge_multiplier": 0.36,
	"ration_levels.fair.food_ratio": 1.0,
	"ration_levels.generous.food_ratio": 1.25,
	"shortage.hunger_health": -9.0,
	"thresholds.morale_migration": 34.0,
	"weather_scale": 1.0,
	"starting.water_capacity": 76.0,
}


func get_balance_value(path: String):
	return values.get(path, null)


func set_balance_value(path: String, value) -> bool:
	if not values.has(path):
		return false
	values[path] = float(value)
	return true
