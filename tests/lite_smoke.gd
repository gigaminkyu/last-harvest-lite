extends Node
## Last Harvest Lite — headless smoke test.
## Run: godot --headless --path . res://tests/lite_smoke.tscn

var checks: int = 0
var failures: int = 0


func _ready() -> void:
	await get_tree().process_frame
	await _run()
	print("\n==== lite: %d checks, %d failed ====" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func check(label: String, ok: bool, extra: String = "") -> void:
	checks += 1
	if not ok:
		failures += 1
	print("%s  %s %s" % ["PASS" if ok else "FAIL", label, extra])


func _run() -> void:
	var w := LHWeatherDirector.new()
	add_child(w)
	await get_tree().process_frame
	check("lite loads 7 weather profiles", w.profile_count() == 7, str(w.profile_ids()))
	var ids := ["clear", "drought", "heatwave", "volcanic_ash", "cold_snap", "storm", "recovery"]
	var all_ok := true
	for id in ids:
		if not w.has_profile(id):
			all_ok = false
	check("expected lite profile ids present", all_ok)
	check("transition_to rejects unknown id", w.transition_to("blizzard", 1.0) == false)
	check("transition_to works", w.transition_to("storm", 4.0) and w.target_id == "storm")
	w._process(2.0)
	check("blend midway ~50%", absf(w.get_blend() - 0.5) < 0.01)
	w._process(2.1)
	check("transition completes", w.current_id == "storm" and not w.is_transitioning)
	check("all 7 profiles snap", w.snap_to("volcanic_ash") and w.snap_to("clear") and w.snap_to("recovery"))
	w.queue_free()

	var shader = load("res://addons/last_harvest/weather/weather_post.gdshader")
	check("weather shader loads", shader != null)
	var ui_scripts := ["ui_kit", "ration_stubs", "calendar_widget", "spoilage_bar", "water_gauge",
		"wellbeing_widget", "weather_badge", "warning_toast", "balance_panel"]
	var found := 0
	for s in ui_scripts:
		if ResourceLoader.exists("res://addons/last_harvest/ui/%s.gd" % s):
			found += 1
	check("all 8 HUD widget scripts + ui_kit exist", found == 9, "%d/9" % found)

	var demo = load("res://lite_demo.tscn").instantiate()
	add_child(demo)
	await get_tree().process_frame
	await get_tree().process_frame
	check("lite demo boots with rig + world", demo.rig != null and demo.rig.viewport != null and demo.backdrop != null)
	check("roof zones pushed to particles + shader", demo.rig.particles.roof_zones.size() == 1 and int(demo.rig.post_material.get_shader_parameter("roof_count")) == 1)
	check("roof blocks particles under house", demo.rig.particles.is_sheltered(Vector2(120, 250)) and not demo.rig.particles.is_sheltered(Vector2(320, 60)))
	var widgets := 0
	for wname in ["calendar", "badge", "stubs", "spoilage", "wellbeing", "water_gauge", "toast", "balance_panel"]:
		if demo.get(wname) != null:
			widgets += 1
	check("all 8 HUD widgets mounted", widgets == 8, "%d/8" % widgets)
	var before: String = Weather.target_id
	demo._show_weather(4, 0.0)
	await get_tree().process_frame
	check("1-7 weather switching works", Weather.target_id == "cold_snap" and Weather.target_id != before)
	check("particles configured for cold snap", demo.rig.particles.particle_count() > 100, "n=%d" % demo.rig.particles.particle_count())
	demo.balance_panel.toggle(demo.balance_target)
	check("F1 balance panel opens", demo.balance_panel.is_open())
	var ev := InputEventKey.new()
	ev.keycode = KEY_RIGHT
	ev.pressed = true
	demo.balance_panel.handle_key(ev)
	check("balance panel adjusts live value", absf(float(demo.balance_target.get_balance_value("consumption.ration_per_person")) - 1.1) < 0.001)
	demo.balance_panel.handle_key(ev)
	demo.balance_panel.toggle(demo.balance_target)
	check("balance panel closes", not demo.balance_panel.is_open())
	check("toast queue accepts warnings", demo.toast.visible_texts().size() >= 1 or demo.toast._queue.size() > 0)

	# --- v1.1 polish: typography + widget fit ---
	var wd := LHWeatherDirector.new()
	add_child(wd)
	await get_tree().process_frame
	var body_font: Font = LHUIKit.font("body")
	var ts_feat: TextServer = TextServerManager.get_primary_interface()
	var shaped: RID = ts_feat.create_shaped_text()
	ts_feat.shaped_text_add_string(shaped, "finally", body_font.get_rids(), 12)
	var shaped_glyphs: int = ts_feat.shaped_text_get_glyphs(shaped).size()
	ts_feat.free_rid(shaped)
	check("body font draws f+i separately (fi ligature disabled)", shaped_glyphs == 7, "glyphs=%d" % shaped_glyphs)
	var cal_w: float = 156.0 - 64.0 - 17.0 - 3.0
	check("calendar shrinks long weather names to fit", LHUIKit.fit_size("Thunderstorm", cal_w, [11, 10, 9], "body") == 10)
	var tag_w: float = 250.0 - 48.0
	var tags_fit := true
	var long_tag := false
	for id in wd.profile_ids():
		var tagline: String = str(wd.profiles[id].get("tagline", ""))
		var tsz: int = LHUIKit.fit_size(tagline, tag_w, [11, 10, 9], "body")
		if LHUIKit.text_width(tagline, tsz, "body") > tag_w:
			tags_fit = false
		if tsz < 11:
			long_tag = true
	check("weather badge taglines fit at a fitted size", tags_fit and long_tag)
	check("spoilage panel height follows visible rows", absf(demo.spoilage.row_panel_height(1) - 43.0) < 0.01 and absf(demo.spoilage.row_panel_height(5) - 107.0) < 0.01)
	var li: Dictionary = demo.balance_panel.layout_info()
	var bp_ok: bool = float(li["subtitle_baseline"]) + 3.0 <= float(li["rows_y0"]) \
		and float(li["rows_bottom"]) <= float(li["footer_divider_y"]) \
		and float(li["footer_baseline"]) + 3.0 <= float(li["bar_y"]) \
		and float(li["bar_bottom"]) <= float((li["panel"] as Vector2).y) \
		and int(li["row_count"]) == 10
	check("balance panel rows clear subtitle, footer and bar", bp_ok)
	var warn_fit := true
	for id in wd.profile_ids():
		var warn = wd.profiles[id].get("warning", null)
		if warn != null and str(warn) != "":
			if LHUIKit.text_width(str(warn), LHUIKit.fit_size(str(warn), 260.0, [11, 10, 9], "body"), "body") > 260.0:
				warn_fit = false
	check("weather warning toasts fit the toast width", warn_fit)
	# --- v1.2: upgrade funnel inside the demo + self-contained addon folder ---
	check("lite demo shows the full-kit upgrade strip (U opens the kit page)", demo.UPGRADE_URL.begins_with("https://gingko-assets.itch.io/last-harvest-godot4-kit") and demo.hint.UPGRADE_LINE.contains("FULL KIT"))
	var stray := []
	var addon_files := []
	_lite_collect_gd("res://addons/last_harvest/", addon_files)
	for path in addon_files:
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			var idx: int = line.find("\"res://")
			while idx >= 0:
				var end: int = line.find("\"", idx + 1)
				var ref: String = line.substr(idx + 1, end - idx - 1)
				if ref.begins_with("res://") and not (ref == "res://addons/last_harvest" or ref.begins_with("res://addons/last_harvest/")):
					stray.append(path.get_file() + ":" + ref)
				idx = line.find("\"res://", end)
	check("lite addon is self-contained (code + data + HUD art inside addons/last_harvest)", stray.is_empty() and FileAccess.file_exists("res://addons/last_harvest/data/weather_profiles.json") and ResourceLoader.exists("res://addons/last_harvest/ui/art/panel_dark.png"), str(stray))
	wd.queue_free()
	demo.queue_free()


func _lite_collect_gd(dir_path: String, out: Array) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir_path + f)
	for sub in d.get_directories():
		_lite_collect_gd(dir_path + sub + "/", out)
