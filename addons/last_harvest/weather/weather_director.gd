class_name LHWeatherDirector
extends Node
## Last Harvest — Weather Director
##
## One entry point changes the entire weather state:
##
##     weather.transition_to("drought", 8.0)
##
## The director owns the 10 data-driven weather profiles, blends between them
## over time and pushes a flat parameter set to any bound LHWeatherRig (post
## shader + particle field + roof masking).  It also works headless with no rig.
##
## Signals:
##   transition_started(from_id, to_id, duration)
##   profile_changed(id)            — emitted when a transition completes (or snaps)
##   transition_finished(id)
##   blend_updated(blend, params)   — every frame while transitioning

signal transition_started(from_id: String, to_id: String, duration: float)
signal profile_changed(id: String)
signal transition_finished(id: String)
signal blend_updated(blend: float, params: Dictionary)

const DATA_PATH := "res://addons/last_harvest/data/weather_profiles.json"
const REQUIRED_KEYS := ["id", "name", "sky", "shader", "layers", "sun", "clouds", "particles", "scarcity"]

var data_path: String = DATA_PATH
var profiles: Dictionary = {}          # id -> profile Dictionary
var profile_order: Array[String] = []

var current_id: String = "clear"
var target_id: String = "clear"
var from_id: String = "clear"
var is_transitioning: bool = false
var transition_duration: float = 0.0
var transition_elapsed: float = 0.0
var blend: float = 1.0                  # eased 0..1 (1 = fully at target)
var rig: Node = null
var auto_process: bool = true

var _loaded: bool = false
var _params: Dictionary = {}


func _ready() -> void:
	_ensure_loaded()
	set_process(auto_process)


func set_auto_process(v: bool) -> void:
	auto_process = v
	set_process(v)


func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	load_data(data_path)


func load_data(path: String = DATA_PATH) -> void:
	data_path = path
	profiles.clear()
	profile_order.clear()
	var data: Dictionary = LHUtil.read_json(path)
	var list: Array = data.get("profiles", [])
	for p in list:
		if typeof(p) != TYPE_DICTIONARY or not p.has("id"):
			continue
		var id: String = str(p["id"])
		profiles[id] = p
		profile_order.append(id)
	if profiles.has("clear"):
		current_id = "clear"
	elif profile_order.size() > 0:
		current_id = profile_order[0]
	target_id = current_id
	from_id = current_id
	blend = 1.0
	is_transitioning = false
	transition_elapsed = 0.0
	transition_duration = 0.0
	_params = _compute_params()


func profile_ids() -> Array[String]:
	return profile_order.duplicate()


func profile_count() -> int:
	return profiles.size()


func has_profile(id: String) -> bool:
	_ensure_loaded()
	return profiles.has(id)


func get_profile(id: String = "") -> Dictionary:
	_ensure_loaded()
	if id == "":
		id = target_id if is_transitioning else current_id
	return profiles.get(id, {})


## The one-line API. Returns true when a transition (or instant switch) started.
func transition_to(profile_id: String, duration: float = -1.0) -> bool:
	_ensure_loaded()
	if not profiles.has(profile_id):
		push_warning("[LastHarvest] unknown weather profile: %s" % profile_id)
		return false
	var prof: Dictionary = profiles[profile_id]
	if duration < 0.0:
		duration = float(prof.get("transition_default", 5.0))
	# Starting point is whatever is on screen right now (target if mid-way).
	from_id = target_id if is_transitioning else current_id
	if duration <= 0.0:
		current_id = profile_id
		target_id = profile_id
		from_id = profile_id
		is_transitioning = false
		blend = 1.0
		transition_elapsed = 0.0
		transition_duration = 0.0
		_params = _compute_params()
		_push_to_rig()
		profile_changed.emit(profile_id)
		transition_finished.emit(profile_id)
		blend_updated.emit(1.0, _params)
		return true
	target_id = profile_id
	is_transitioning = true
	transition_duration = duration
	transition_elapsed = 0.0
	blend = 0.0
	_params = _compute_params()
	transition_started.emit(from_id, target_id, duration)
	_push_to_rig()
	blend_updated.emit(0.0, _params)
	return true


func snap_to(profile_id: String) -> bool:
	return transition_to(profile_id, 0.0)


func finish_immediately() -> void:
	if not is_transitioning:
		return
	transition_elapsed = transition_duration
	blend = 1.0
	current_id = target_id
	is_transitioning = false
	_params = _compute_params()
	_push_to_rig()
	profile_changed.emit(current_id)
	transition_finished.emit(current_id)


func _process(delta: float) -> void:
	if not is_transitioning:
		return
	transition_elapsed += delta
	var raw: float = clampf(transition_elapsed / maxf(0.0001, transition_duration), 0.0, 1.0)
	blend = LHUtil.smooth(raw)
	_params = _compute_params()
	_push_to_rig()
	blend_updated.emit(blend, _params)
	if raw >= 1.0:
		is_transitioning = false
		blend = 1.0
		current_id = target_id
		from_id = target_id
		_params = _compute_params()
		_push_to_rig()
		profile_changed.emit(current_id)
		transition_finished.emit(current_id)
		blend_updated.emit(1.0, _params)


func bind_rig(node: Node) -> void:
	rig = node
	_ensure_loaded()
	_params = _compute_params()
	_push_to_rig()


func _push_to_rig() -> void:
	if rig != null and is_instance_valid(rig):
		if rig.has_method("apply_weather"):
			rig.call("apply_weather", params_from(), params_to(), blend, _params)


func params_from() -> Dictionary:
	_ensure_loaded()
	return profiles.get(from_id, profiles.get(current_id, {}))


func params_to() -> Dictionary:
	_ensure_loaded()
	return profiles.get(target_id, profiles.get(current_id, {}))


func get_blend() -> float:
	return blend


func get_current_params() -> Dictionary:
	_ensure_loaded()
	return _params


func get_active_scarcity() -> Dictionary:
	## Scarcity rules of the weather currently being displayed (target profile).
	_ensure_loaded()
	var p: Dictionary = profiles.get(target_id, profiles.get(current_id, {}))
	return p.get("scarcity", {})


func get_active_weather_id() -> String:
	return target_id if is_transitioning else current_id


func snapshot() -> Dictionary:
	return {
		"current_id": current_id,
		"target_id": target_id,
		"from_id": from_id,
		"is_transitioning": is_transitioning,
		"blend": blend,
		"elapsed": transition_elapsed,
		"duration": transition_duration,
	}


func _lerp_num(a, b, t: float) -> float:
	return lerpf(float(a), float(b), t)


func _compute_params() -> Dictionary:
	var a: Dictionary = profiles.get(from_id, {})
	var b: Dictionary = profiles.get(target_id, {})
	var t: float = blend if is_transitioning else 1.0
	if not is_transitioning:
		a = b
		t = 1.0
	var sa: Dictionary = a.get("shader", {})
	var sb: Dictionary = b.get("shader", {})
	var sh := {
		"tint": LHUtil.lerp_color(sa.get("tint", [1, 1, 1]), sb.get("tint", [1, 1, 1]), t),
		"saturation": _lerp_num(sa.get("saturation", 1.0), sb.get("saturation", 1.0), t),
		"contrast": _lerp_num(sa.get("contrast", 1.0), sb.get("contrast", 1.0), t),
		"brightness": _lerp_num(sa.get("brightness", 1.0), sb.get("brightness", 1.0), t),
		"grade_color": LHUtil.lerp_color(sa.get("grade_color", [1, 1, 1]), sb.get("grade_color", [1, 1, 1]), t),
		"grade_amount": _lerp_num(sa.get("grade_amount", 0.0), sb.get("grade_amount", 0.0), t),
		"vignette": _lerp_num(sa.get("vignette", 0.0), sb.get("vignette", 0.0), t),
		"vignette_color": LHUtil.lerp_color(sa.get("vignette_color", [0.1, 0.1, 0.1]), sb.get("vignette_color", [0.1, 0.1, 0.1]), t),
		"heat_haze": _lerp_num(sa.get("heat_haze", 0.0), sb.get("heat_haze", 0.0), t),
		"fog_density": _lerp_num(sa.get("fog_density", 0.0), sb.get("fog_density", 0.0), t),
		"fog_color": LHUtil.lerp_color(sa.get("fog_color", [0.9, 0.9, 0.85]), sb.get("fog_color", [0.9, 0.9, 0.85]), t),
		"frost": _lerp_num(sa.get("frost", 0.0), sb.get("frost", 0.0), t),
		"grain": _lerp_num(sa.get("grain", 0.0), sb.get("grain", 0.0), t),
		"shelter_strength": _lerp_num(sa.get("shelter_strength", 0.8), sb.get("shelter_strength", 0.8), t),
	}
	var la: Dictionary = a.get("layers", {})
	var lb: Dictionary = b.get("layers", {})
	var lay := {
		"blight": _lerp_num(la.get("blight", 0.0), lb.get("blight", 0.0), t),
		"water_level": _lerp_num(la.get("water_level", 1.0), lb.get("water_level", 1.0), t),
		"far_tint": LHUtil.lerp_color(la.get("far_tint", [1, 1, 1]), lb.get("far_tint", [1, 1, 1]), t),
		"near_tint": LHUtil.lerp_color(la.get("near_tint", [1, 1, 1]), lb.get("near_tint", [1, 1, 1]), t),
		"ground_tint": LHUtil.lerp_color(la.get("ground_tint", [1, 1, 1]), lb.get("ground_tint", [1, 1, 1]), t),
		"prop_tint": LHUtil.lerp_color(la.get("prop_tint", [1, 1, 1]), lb.get("prop_tint", [1, 1, 1]), t),
		"glow": _lerp_num(la.get("glow", 0.0), lb.get("glow", 0.0), t),
		"volcano_glow": _lerp_num(la.get("volcano_glow", 0.0), lb.get("volcano_glow", 0.0), t),
	}
	var sua: Dictionary = a.get("sun", {})
	var sub: Dictionary = b.get("sun", {})
	var sun := {
		"x": _lerp_num(sua.get("x", 512.0), sub.get("x", 512.0), t),
		"y": _lerp_num(sua.get("y", 60.0), sub.get("y", 60.0), t),
		"scale": _lerp_num(sua.get("scale", 1.0), sub.get("scale", 1.0), t),
		"color": LHUtil.lerp_color(sua.get("color", [255, 240, 200]), sub.get("color", [255, 240, 200]), t),
		"alpha": _lerp_num(sua.get("alpha", 0.9), sub.get("alpha", 0.9), t),
		"rays": _lerp_num(sua.get("rays", 0.3), sub.get("rays", 0.3), t),
	}
	var ca: Dictionary = a.get("clouds", {})
	var cb: Dictionary = b.get("clouds", {})
	var clouds := {
		"alpha": _lerp_num(ca.get("alpha", 0.8), cb.get("alpha", 0.8), t),
		"speed": _lerp_num(ca.get("speed", 5.0), cb.get("speed", 5.0), t),
		"color": LHUtil.lerp_color(ca.get("color", [255, 255, 255]), cb.get("color", [255, 255, 255]), t),
		"ash_plume": _lerp_num(ca.get("ash_plume", 0.0), cb.get("ash_plume", 0.0), t),
	}
	var aa: Dictionary = a.get("ambient", {})
	var ab: Dictionary = b.get("ambient", {})
	var amb := {
		"track": ab.get("track", aa.get("track", "")),
		"volume": _lerp_num(aa.get("volume", 0.2), ab.get("volume", 0.2), t),
		"lightning": bool(ab.get("lightning", false)) and t > 0.6,
	}
	return {
		"from_id": from_id, "to_id": target_id, "blend": t,
		"sky_from": a.get("sky", "clear"), "sky_to": b.get("sky", "clear"),
		"shader": sh, "layers": lay, "sun": sun, "clouds": clouds, "ambient": amb,
		"particles_from": a.get("particles", []), "particles_to": b.get("particles", []),
		"hud_color": b.get("hud_color", "#ffffff"),
		"warning": b.get("warning", null),
		"name": b.get("name", ""),
		"tagline": b.get("tagline", ""),
		"id": target_id,
	}
