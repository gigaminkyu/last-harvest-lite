class_name LHWeatherRig
extends Control
## Drop-in weather rendering rig: SubViewport (640x360 pixel world) → post-FX
## shader on the SubViewportContainer → LHWeatherParticles on top of the world.
## Add your backdrop / game world as children of `world`.
##
## Bind it to a LHWeatherDirector:  weather.bind_rig(rig)
## Register roof zones:            rig.set_roof_zones(block_rects, shelter_rects)

signal weather_applied(params: Dictionary)
signal lightning_struck

@export var view_size: Vector2i = Vector2i(640, 360)
@export var shader_path: String = "res://addons/last_harvest/weather/weather_post.gdshader"
@export var create_particles: bool = true
@export var auto_lightning: bool = true

var container: SubViewportContainer
var viewport: SubViewport
var world: Node2D
var particles: LHWeatherParticles
var post_material: ShaderMaterial

var roof_block: Array[Rect2] = []
var roof_shelter: Array[Rect2] = []

var flash: float = 0.0
var lightning_enabled: bool = false
var last_params: Dictionary = {}
var _lightning_timer: float = 0.0
var _pair_key: String = ""
var _built: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_build()
	set_process(true)


func _build() -> void:
	if _built:
		return
	_built = true
	if get_parent() is Control and size == Vector2.ZERO:
		set_anchors_preset(Control.PRESET_FULL_RECT)
	if size == Vector2.ZERO:
		size = Vector2(view_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 4242

	container = SubViewportContainer.new()
	container.name = "WeatherViewportContainer"
	container.stretch = true
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)

	viewport = SubViewport.new()
	viewport.name = "WeatherViewport"
	viewport.size = view_size
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.transparent_bg = false
	viewport.handle_input_locally = false
	viewport.gui_disable_input = true
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	viewport.snap_2d_transforms_to_pixel = true
	container.add_child(viewport)

	world = Node2D.new()
	world.name = "World"
	viewport.add_child(world)

	if create_particles:
		particles = LHWeatherParticles.new()
		particles.name = "WeatherParticles"
		particles.view_size = Vector2(view_size)
		viewport.add_child(particles)

	post_material = ShaderMaterial.new()
	if ResourceLoader.exists(shader_path):
		post_material.shader = load(shader_path)
	post_material.set_shader_parameter("view_size", Vector2(view_size))
	post_material.set_shader_parameter("roof_count", 0)
	container.material = post_material


func apply_weather(from_p: Dictionary, to_p: Dictionary, t: float, params: Dictionary) -> void:
	if not _built:
		_build()
	last_params = params
	var sh: Dictionary = params.get("shader", {})
	post_material.set_shader_parameter("tint", sh.get("tint", Color.WHITE))
	post_material.set_shader_parameter("saturation", float(sh.get("saturation", 1.0)))
	post_material.set_shader_parameter("contrast", float(sh.get("contrast", 1.0)))
	post_material.set_shader_parameter("brightness", float(sh.get("brightness", 1.0)))
	post_material.set_shader_parameter("grade_color", sh.get("grade_color", Color.WHITE))
	post_material.set_shader_parameter("grade_amount", float(sh.get("grade_amount", 0.0)))
	post_material.set_shader_parameter("vignette", float(sh.get("vignette", 0.0)))
	post_material.set_shader_parameter("vignette_color", sh.get("vignette_color", Color(0.1, 0.1, 0.1)))
	post_material.set_shader_parameter("heat_haze", float(sh.get("heat_haze", 0.0)))
	post_material.set_shader_parameter("fog_density", float(sh.get("fog_density", 0.0)))
	post_material.set_shader_parameter("fog_color", sh.get("fog_color", Color(0.9, 0.9, 0.85)))
	post_material.set_shader_parameter("frost", float(sh.get("frost", 0.0)))
	post_material.set_shader_parameter("grain", float(sh.get("grain", 0.0)))
	post_material.set_shader_parameter("shelter_strength", float(sh.get("shelter_strength", 0.8)))
	if particles != null:
		var key: String = str(from_p.get("id", "?")) + ">" + str(to_p.get("id", "?"))
		if key != _pair_key:
			_pair_key = key
			particles.configure(from_p.get("particles", []), to_p.get("particles", []))
		particles.set_blend(t)
	var amb: Dictionary = params.get("ambient", {})
	lightning_enabled = auto_lightning and bool(amb.get("lightning", false))
	weather_applied.emit(params)


func set_roof_zones(block_rects: Array, shelter_rects: Array = []) -> void:
	roof_block.clear()
	for r in block_rects:
		roof_block.append(r)
	roof_shelter.clear()
	for r in shelter_rects:
		roof_shelter.append(r)
	if roof_shelter.is_empty():
		for r in roof_block:
			roof_shelter.append(Rect2(r.position.x + 8, r.position.y + 0.55 * r.size.y, r.size.x - 16, 0.45 * r.size.y))
	if particles != null:
		particles.set_roof_zones(block_rects)
	if post_material != null:
		var arr: Array = []
		var count: int = 0
		for r in roof_shelter:
			if count >= 8:
				break
			arr.append(Vector4(r.position.x / view_size.x, r.position.y / view_size.y, r.end.x / view_size.x, r.end.y / view_size.y))
			count += 1
		while arr.size() < 8:
			arr.append(Vector4(0, 0, 0, 0))
		post_material.set_shader_parameter("roofs", arr)
		post_material.set_shader_parameter("roof_count", count)


func trigger_flash(strength: float = 1.0) -> void:
	flash = clampf(strength, 0.0, 1.0)
	if post_material != null:
		post_material.set_shader_parameter("flash", flash)
	lightning_struck.emit()


func _process(delta: float) -> void:
	if flash > 0.0:
		flash = maxf(0.0, flash - delta * 3.8)
		if post_material != null:
			post_material.set_shader_parameter("flash", flash)
	if lightning_enabled:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			trigger_flash(_rng.randf_range(0.65, 1.0))
			_lightning_timer = _rng.randf_range(2.8, 7.0)
	else:
		_lightning_timer = _rng.randf_range(1.5, 3.5)
