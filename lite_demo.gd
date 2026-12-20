extends Control
## Last Harvest Lite — free Weather Director + 8 HUD widgets demo (MIT).
## Keys: 1-7 switch weather profile · F1 toggle live balance panel ·
##       UP/DOWN select row, LEFT/RIGHT adjust value · U opens the full kit page.

const UPGRADE_URL := "https://gingko-assets.itch.io/last-harvest-godot4-kit?utm_source=lite_demo&utm_medium=ingame"
const WEATHER_ORDER := ["clear", "drought", "heatwave", "volcanic_ash", "cold_snap", "storm", "recovery"]

var rig: LHWeatherRig
var backdrop: Node2D
var hint: Control
var hud_root: Control
var calendar: LHCalendarWidget
var badge: LHWeatherBadge
var stubs: LHRationStubs
var spoilage: LHSpoilageBar
var water_gauge: LHWaterGauge
var wellbeing: LHWellbeingWidget
var toast: LHWarningToast
var balance_panel: LHBalancePanel
var balance_target: Node
var current_index: int = 0


func _ready() -> void:
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rig = LHWeatherRig.new()
	add_child(rig)
	rig.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop = load("res://lite_backdrop.gd").new()
	rig.world.add_child(backdrop)
	rig.set_roof_zones([Rect2(50, 184, 156, 104)], [Rect2(64, 236, 130, 54)])
	rig.weather_applied.connect(_on_weather_applied)
	_build_hud()
	balance_target = load("res://lite_balance_target.gd").new()
	add_child(balance_target)
	Weather.bind_rig(rig)
	_show_weather(0, 0.0)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	hud_root = Control.new()
	hud_root.size = Vector2(640, 360)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud_root)

	calendar = LHCalendarWidget.new()
	calendar.position = Vector2(6, 4)
	hud_root.add_child(calendar)

	badge = LHWeatherBadge.new()
	badge.position = Vector2(166, 4)
	badge.clip_contents = true
	hud_root.add_child(badge)

	stubs = LHRationStubs.new()
	stubs.position = Vector2(422, 4)
	hud_root.add_child(stubs)
	stubs.set_progress(3, 7)

	spoilage = LHSpoilageBar.new()
	spoilage.position = Vector2(6, 54)
	hud_root.add_child(spoilage)
	spoilage.set_rows([
		{"food_id": "bread", "name": "Bread", "icon": "ico_bread", "qty": 2.0, "rations": 4.0, "freshness": 0.82, "storage": "fridge", "spoiled": false},
		{"food_id": "greens", "name": "Greens", "icon": "ico_greens", "qty": 3.0, "rations": 6.0, "freshness": 0.36, "storage": "pantry", "spoiled": false},
		{"food_id": "turnip", "name": "Turnips", "icon": "ico_turnip", "qty": 2.0, "rations": 4.0, "freshness": 0.64, "storage": "fridge", "spoiled": false},
		{"food_id": "meat", "name": "Salted Meat", "icon": "ico_meat", "qty": 1.0, "rations": 4.0, "freshness": 0.21, "storage": "pantry", "spoiled": false},
		{"food_id": "beans", "name": "Beans", "icon": "ico_can", "qty": 0.0, "rations": 0.0, "freshness": 0.0, "storage": "pantry", "spoiled": true},
	])

	wellbeing = LHWellbeingWidget.new()
	wellbeing.position = Vector2(214, 44)
	hud_root.add_child(wellbeing)
	wellbeing.set_values(12, 64, 71, true)

	water_gauge = LHWaterGauge.new()
	water_gauge.position = Vector2(452, 300)
	hud_root.add_child(water_gauge)
	water_gauge.set_water(41.5, 76.0, 8.4)

	toast = LHWarningToast.new()
	toast.position = Vector2(8, 300)
	toast.size = Vector2(300, 60)
	hud_root.add_child(toast)
	toast.push("WATER SHORT by 3 units", "danger")

	balance_panel = LHBalancePanel.new()
	balance_panel.position = Vector2(340, 54)
	hud_root.add_child(balance_panel)

	var hint_layer := CanvasLayer.new()
	hint_layer.layer = 11
	add_child(hint_layer)
	hint = load("res://lite_hint.gd").new()
	hint_layer.add_child(hint)


func _show_weather(idx: int, duration: float = 2.5) -> void:
	current_index = posmod(idx, WEATHER_ORDER.size())
	var id: String = WEATHER_ORDER[current_index]
	Weather.transition_to(id, duration)


func _on_weather_applied(params: Dictionary) -> void:
	backdrop.apply_weather(params)
	var to_id: String = str(params.get("to_id", "clear"))
	var prof: Dictionary = Weather.get_profile(to_id)
	var nm: String = str(params.get("name", to_id))
	var tag: String = str(prof.get("tagline", ""))
	badge.set_weather(to_id, nm, tag, str(params.get("hud_color", "#ffffff")))
	calendar.set_day(3, 7, to_id, nm)
	hint.weather_name = nm
	hint.tagline = tag
	hint.queue_redraw()
	var warn = prof.get("warning", null)
	if warn != null and str(warn) != "" and duration_warning_ok(params):
		toast.push(str(warn), "danger")


func duration_warning_ok(_params: Dictionary) -> bool:
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode
		if k == KEY_F1:
			balance_panel.toggle(balance_target)
			return
		if balance_panel.is_open():
			if balance_panel.handle_key(event):
				return
		if k >= KEY_1 and k <= KEY_7:
			_show_weather(k - KEY_1)
		elif k == KEY_SPACE:
			_show_weather(current_index + 1)
		elif k == KEY_ESCAPE:
			balance_panel.close_panel()
		elif k == KEY_U:
			open_upgrade()


## Opens the full-kit page (the upgrade path printed in the bottom strip).
func open_upgrade() -> void:
	if DisplayServer.get_name() == "headless":
		return
	OS.shell_open(UPGRADE_URL)
