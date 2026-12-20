class_name LHWeatherParticles
extends Node2D
## Pixel-art weather particle field (rain, ash, snow, sand, dust, embers, pollen,
## mist).  Drawn with _draw() so it works identically in the browser (WebGL2 /
## GL Compatibility) without GPUParticles2D.  Roof zones block precipitation:
## any particle entering a roof rectangle vanishes and respawns above the sky.

var view_size: Vector2 = Vector2(640, 360)
var ground_y: float = 352.0
## Regions where rain / ash / snow must NOT fall (roof top → ground), in view px.
var roof_zones: Array[Rect2] = []
var enabled: bool = true
var rng_seed: int = 1337

var _sets: Array = []           # [ {layers: [...], weight: float}, ... ]
var _splashes: Array = []       # {x, y, age, life, color, vx}
var _time: float = 0.0
var _rng := RandomNumberGenerator.new()
var _configured: bool = false
var draw_count: int = 0


func _ready() -> void:
	z_index = 900
	_rng.seed = rng_seed
	set_process(true)


func configure(from_layers: Array, to_layers: Array) -> void:
	_rng.seed = rng_seed
	_splashes.clear()
	_sets.clear()
	_sets.append({"layers": _build_layers(from_layers), "weight": 1.0})
	_sets.append({"layers": _build_layers(to_layers), "weight": 0.0})
	_configured = true


func set_blend(t: float) -> void:
	if not _configured or _sets.size() < 2:
		return
	t = clampf(t, 0.0, 1.0)
	_sets[0]["weight"] = 1.0 - t
	_sets[1]["weight"] = t


func set_roof_zones(rects: Array) -> void:
	roof_zones.clear()
	for r in rects:
		if r is Rect2:
			roof_zones.append(r)


func is_sheltered(p: Vector2) -> bool:
	for r in roof_zones:
		if p.x >= r.position.x and p.x <= r.end.x and p.y >= r.position.y and p.y <= r.end.y:
			return true
	return false


func particle_count() -> int:
	var n := 0
	for s in _sets:
		for l in s["layers"]:
			n += int(l["count"])
	return n


func debug_state() -> Dictionary:
	return {"draws": draw_count, "sets": _sets.size(), "enabled": enabled, "visible_in_tree": is_visible_in_tree(), "pos": Vector2(position), "z": z_index}


func active_particle_count() -> int:
	## Particles whose set is currently visible (weight > 0.01).
	var n := 0
	for s in _sets:
		if float(s["weight"]) > 0.01:
			for l in s["layers"]:
				n += int(l["count"])
	return n


func _build_layers(cfgs: Array) -> Array:
	var out: Array = []
	for cfg in cfgs:
		if typeof(cfg) != TYPE_DICTIONARY:
			continue
		var count: int = int(cfg.get("count", 0))
		if count <= 0:
			continue
		var l := {
			"kind": str(cfg.get("kind", "dust")),
			"count": count,
			"speed": float(cfg.get("speed", 50.0)),
			"vx": float(cfg.get("vx", 0.0)),
			"vy": float(cfg.get("vy", 0.0)),
			"size": float(cfg.get("size", 1.0)),
			"length": float(cfg.get("length", 1.0)),
			"alpha": float(cfg.get("alpha", 0.8)),
			"wobble": float(cfg.get("wobble", 0.0)),
			"splash": bool(cfg.get("splash", false)),
			"colors": cfg.get("colors", [[255, 255, 255]]),
			"px": PackedFloat32Array(), "py": PackedFloat32Array(),
			"mul": PackedFloat32Array(), "phase": PackedFloat32Array(),
			"cindex": PackedInt32Array(),
		}
		# velocity direction (unit), interpreted per kind:
		#   rain/ash/snow: speed = fall speed, vx = horizontal drift
		#   sand:          speed = horizontal wind, vy = vertical drift
		#   others:        (vx, vy) is the drift vector
		var kind: String = l["kind"]
		var vv := Vector2(l["vx"], l["vy"])
		if kind in ["rain", "ash", "snow"]:
			vv = Vector2(l["vx"], l["speed"])
		elif kind == "sand":
			vv = Vector2(l["speed"], l["vy"])
		if vv.length() < 0.001:
			vv = Vector2(0, 1)
		l["dx"] = vv.normalized().x
		l["dy"] = vv.normalized().y
		l["falling"] = kind in ["rain", "ash", "snow", "sand"]
		var colors: Array = l["colors"]
		for i in range(count):
			l["px"].append(_spawn_x(l))
			l["py"].append(_spawn_y(l))
			l["mul"].append(_rng.randf_range(0.65, 1.35))
			l["phase"].append(_rng.randf() * TAU)
			l["cindex"].append(_rng.randi_range(0, max(0, colors.size() - 1)))
		out.append(l)
	return out


func _spawn_x(l: Dictionary) -> float:
	var kind: String = l["kind"]
	if kind in ["sand"]:
		return _rng.randf_range(-30.0, view_size.x + 10.0)
	return _rng.randf_range(-24.0, view_size.x + 24.0)


func _spawn_y(l: Dictionary) -> float:
	var kind: String = l["kind"]
	match kind:
		"rain", "ash", "snow":
			return _rng.randf_range(-40.0, view_size.y * 0.55)
		"sand":
			return _rng.randf_range(0.0, ground_y)
		"dust", "pollen", "sparkle":
			return _rng.randf_range(0.05 * view_size.y, ground_y)
		"ember":
			return _rng.randf_range(view_size.y * 0.45, ground_y)
		"mist":
			return _rng.randf_range(view_size.y * 0.42, view_size.y * 0.9)
	return _rng.randf_range(0.0, view_size.y)


func _respawn(l: Dictionary, i: int, from_hit: bool = false) -> void:
	var kind: String = l["kind"]
	match kind:
		"mist":
			l["px"][i] = -l["size"] * 1.2 if l["dx"] >= 0.0 else view_size.x + l["size"] * 1.2
			l["py"][i] = _rng.randf_range(view_size.y * 0.42, view_size.y * 0.9)
		"sand":
			if from_hit:
				l["px"][i] = -20.0
				l["py"][i] = _rng.randf_range(0.0, ground_y)
			else:
				l["px"][i] = _rng.randf_range(-20.0, view_size.x * 0.4)
				l["py"][i] = _rng.randf_range(0.0, ground_y)
		"ember", "pollen", "dust":
			l["px"][i] = _rng.randf_range(0.0, view_size.x)
			l["py"][i] = ground_y - _rng.randf_range(0.0, 12.0) if kind == "ember" else _rng.randf_range(0.1 * view_size.y, ground_y)
		_:
			# rain / ash / snow / anything falling: come back from the top
			l["px"][i] = _rng.randf_range(-30.0, view_size.x + 30.0) - l["dx"] * 40.0
			l["py"][i] = _rng.randf_range(-30.0, -2.0)


func simulate_step(delta: float) -> void:
	_time += delta
	for si in range(_sets.size()):
		var s: Dictionary = _sets[si]
		var weight: float = float(s["weight"])
		if weight <= 0.01:
			continue
		for l in s["layers"]:
			var kind: String = l["kind"]
			var count: int = int(l["count"])
			var px: PackedFloat32Array = l["px"]
			var py: PackedFloat32Array = l["py"]
			var mul: PackedFloat32Array = l["mul"]
			var phase: PackedFloat32Array = l["phase"]
			var speed: float = float(l["speed"])
			var dx: float = float(l["dx"])
			var dy: float = float(l["dy"])
			var wob: float = float(l["wobble"])
			var falling: bool = bool(l["falling"])
			for i in range(count):
				var m: float = mul[i]
				var x: float = px[i]
				var y: float = py[i]
				if kind == "rain":
					x += (dx * speed + 0.0) * m * delta
					y += dy * speed * m * delta
				elif kind == "sand":
					x += dx * speed * m * delta
					y += (dy * speed * m + sin(_time * 2.0 + phase[i]) * 8.0 * m) * delta
				elif kind == "mist":
					x += dx * speed * m * delta
					y += sin(_time * 0.4 + phase[i]) * 1.2 * delta
				elif kind == "ember":
					x += (dx * speed + sin(_time * 2.4 + phase[i]) * wob) * m * delta
					y += dy * speed * m * delta
				elif kind == "pollen":
					x += (dx * speed + sin(_time * 1.3 + phase[i]) * wob) * m * delta
					y += (dy * speed + cos(_time * 1.7 + phase[i]) * wob * 0.6) * m * delta
				elif kind == "dust":
					x += (dx * speed + sin(_time * 1.1 + phase[i]) * wob) * m * delta
					y += (dy * speed + cos(_time * 0.9 + phase[i]) * wob * 0.5) * m * delta
				else:
					# ash / snow: slow drift + flutter
					x += (dx * speed + sin(_time * 1.6 + phase[i]) * wob) * m * delta
					y += dy * speed * m * delta
				# roof masking: any precipitation inside a roof zone vanishes
				if falling and is_sheltered(Vector2(x, y)):
					# small splash on the roof edge is skipped — just respawn on top
					x = _rng.randf_range(-30.0, view_size.x + 30.0) - dx * 40.0
					y = _rng.randf_range(-30.0, -2.0)
				# bounds / ground
				if y >= ground_y:
					if bool(l["splash"]) and not is_sheltered(Vector2(x, ground_y - 4.0)):
						_add_splash(x, ground_y - 2.0, l)
					if kind in ["sand"]:
						x = -20.0 - _rng.randf_range(0.0, 30.0)
						y = _rng.randf_range(0.0, ground_y)
					elif kind == "ember":
						x = _rng.randf_range(0.0, view_size.x)
						y = ground_y - _rng.randf_range(0.0, 10.0)
					else:
						_respawn(l, i, true)
				elif x > view_size.x + 40.0:
					if kind in ["mist", "sand"]:
						_respawn(l, i, true)
					else:
						x = -30.0
				elif x < -40.0:
					if kind in ["mist", "sand"]:
						_respawn(l, i, true)
					else:
						x = view_size.x + 30.0
				elif y < -50.0:
					_respawn(l, i, true)
				px[i] = x
				py[i] = y
			l["px"] = px
			l["py"] = py
	# splash updates
	var i2 := 0
	while i2 < _splashes.size():
		_splashes[i2]["age"] += delta
		if _splashes[i2]["age"] > _splashes[i2]["life"]:
			_splashes.remove_at(i2)
		else:
			i2 += 1


func _add_splash(x: float, y: float, l: Dictionary) -> void:
	if _splashes.size() >= 90:
		return
	var colors: Array = l["colors"]
	var ci: int = randi() % max(1, colors.size())
	_splashes.append({"x": x, "y": y, "age": 0.0, "life": 0.16, "vx": _rng.randf_range(-14.0, 14.0), "color": colors[ci]})


func _process(delta: float) -> void:
	if not enabled:
		return
	simulate_step(delta)
	queue_redraw()


func _draw() -> void:
	if not enabled:
		return
	draw_count += 1
	for s in _sets:
		var weight: float = float(s["weight"])
		if weight <= 0.01:
			continue
		for l in s["layers"]:
			var kind: String = l["kind"]
			var count: int = int(l["count"])
			var px: PackedFloat32Array = l["px"]
			var py: PackedFloat32Array = l["py"]
			var phase: PackedFloat32Array = l["phase"]
			var cidx: PackedInt32Array = l["cindex"]
			var colors: Array = l["colors"]
			var alpha: float = float(l["alpha"]) * weight
			var length: float = float(l["length"])
			var size: float = float(l["size"])
			var dx: float = float(l["dx"])
			var dy: float = float(l["dy"])
			if kind in ["rain", "sand"]:
				for i in range(count):
					var c: Color = _col(colors[cidx[i]], alpha)
					var x: float = px[i]
					var y: float = py[i]
					draw_line(Vector2(x, y), Vector2(x - dx * length, y - dy * length), c, 1.0)
			elif kind == "mist":
				for i in range(count):
					var c: Color = _col(colors[cidx[i]], alpha)
					var x: float = px[i]
					var y: float = py[i]
					var w: float = size * 1.9
					var h: float = float(l["length"])
					draw_rect(Rect2(x - w * 0.5, y, w, h), c, true)
					draw_rect(Rect2(x - w * 0.32 + sin(_time * 0.6 + phase[i]) * 8.0, y - h * 0.6, w * 0.64, h * 0.6), Color(c.r, c.g, c.b, c.a * 0.8), true)
			elif kind == "snow":
				for i in range(count):
					var c: Color = _col(colors[cidx[i]], alpha)
					var x: float = px[i]
					var y: float = py[i]
					draw_rect(Rect2(round(x), round(y), size, size), c, true)
					if i % 3 == 0:
						draw_rect(Rect2(round(x) - 1, round(y) + size * 0.5, size + 2, 1), c, true)
			elif kind == "ash":
				for i in range(count):
					var c: Color = _col(colors[cidx[i]], alpha)
					var x: float = round(px[i])
					var y: float = round(py[i])
					draw_rect(Rect2(x, y, size, size), c, true)
			else:
				for i in range(count):
					var c: Color = _col(colors[cidx[i]], alpha)
					var x: float = round(px[i])
					var y: float = round(py[i])
					draw_rect(Rect2(x, y, size, size), c, true)
	# splashes
	for sp in _splashes:
		var k: float = sp["age"] / sp["life"]
		var c2: Color = _col(sp["color"], (1.0 - k) * 0.85)
		var x2: float = sp["x"] + sp["vx"] * sp["age"]
		var y2: float = sp["y"] - 3.0 * sin(k * PI)
		draw_rect(Rect2(round(x2 - 1.0), round(y2), 1, 1), c2, true)
		draw_rect(Rect2(round(x2 + 1.0 + k * 3.0), round(y2 + 1.0), 1, 1), c2, true)


func _col(arr, alpha: float) -> Color:
	var r: float = float(arr[0]); var g: float = float(arr[1]); var b: float = float(arr[2])
	if r > 1.5 or g > 1.5 or b > 1.5:
		r /= 255.0; g /= 255.0; b /= 255.0
	return Color(r, g, b, clampf(alpha, 0.0, 1.0))
