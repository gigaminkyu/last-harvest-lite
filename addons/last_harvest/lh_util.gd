class_name LHUtil
extends RefCounted
## Shared helpers for the Last Harvest add-on (pure GDScript, no plugins).

const ADDON_ROOT := "res://addons/last_harvest"
const DEFAULT_DATA_DIR := "res://addons/last_harvest/data"


static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("[LastHarvest] missing JSON: %s" % path)
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("[LastHarvest] cannot open: %s" % path)
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("[LastHarvest] invalid JSON dictionary: %s" % path)
		return {}
	return parsed


static func write_json(path: String, data: Dictionary) -> bool:
	var dir := path.get_base_dir()
	if dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true


static func deep_copy(value):
	return value.duplicate(true)


static func clampf01(v: float) -> float:
	return clampf(v, 0.0, 1.0)


static func _norm_rgb(a) -> Color:
	if typeof(a) == TYPE_COLOR:
		return a
	if typeof(a) != TYPE_ARRAY or a.size() < 3:
		return Color.WHITE
	var r: float = float(a[0]); var g: float = float(a[1]); var b: float = float(a[2])
	if r > 1.5 or g > 1.5 or b > 1.5:
		r /= 255.0; g /= 255.0; b /= 255.0
	return Color(r, g, b)


static func lerp_color(a, b, t: float) -> Color:
	# Accepts either 0..1 float arrays (layer tints) or 0..255 byte arrays (sun/cloud colours).
	return _norm_rgb(a).lerp(_norm_rgb(b), clampf(t, 0.0, 1.0))


static func arr_to_color(a: Array, alpha: float = 1.0) -> Color:
	if a == null or a.size() < 3:
		return Color(1, 1, 1, alpha)
	var r: float = float(a[0]); var g: float = float(a[1]); var b: float = float(a[2])
	if r > 1.5 or g > 1.5 or b > 1.5:
		r /= 255.0; g /= 255.0; b /= 255.0
	return Color(r, g, b, alpha)


static func smooth(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
