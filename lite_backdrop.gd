extends Node2D
## Minimal valley backdrop for the Lite demo: sky crossfade, sun, clouds,
## far mountains, volcano glow, lush→dry ground and a roof-masked farmhouse.

const SKY_DIR := "res://art/sky/"
const TERRAIN_DIR := "res://art/terrain/"
const HOUSES_DIR := "res://art/houses/"

var sky_a: Sprite2D
var sky_b: Sprite2D
var sun: Sprite2D
var sun_rays: Sprite2D
var mtn_far: Sprite2D
var volcano_glow: Sprite2D
var ground_lush: Sprite2D
var ground_dry: Sprite2D
var house: Sprite2D
var house_glow: Sprite2D
var clouds: Array = []
var _sky_from: String = "clear"
var _sky_to: String = "clear"
var _tex_cache: Dictionary = {}
var clouds_speed: float = 5.0
var clouds_color: Color = Color.WHITE
var clouds_alpha: float = 0.8
var ash_plume: float = 0.0


func _ready() -> void:
	sky_a = _sprite(SKY_DIR + "sky_clear.png", -100)
	sky_b = _sprite(SKY_DIR + "sky_clear.png", -99)
	sun_rays = _sprite(SKY_DIR + "sun_rays.png", -97, Vector2(512, 60), true)
	sun = _sprite(SKY_DIR + "sun.png", -96, Vector2(512, 60), true)
	mtn_far = _sprite(SKY_DIR + "mountains_far.png", -80)
	volcano_glow = _sprite(SKY_DIR + "volcano_glow.png", -79)
	ground_lush = _sprite(TERRAIN_DIR + "ground_lush.png", -70)
	ground_dry = _sprite(TERRAIN_DIR + "ground_dry.png", -69)
	house = _sprite(HOUSES_DIR + "house.png", -46)
	house_glow = _sprite(HOUSES_DIR + "house_glow.png", -45)
	ground_dry.modulate = Color(1, 1, 1, 0.0)
	volcano_glow.modulate = Color(1, 1, 1, 0.0)
	house_glow.modulate = Color(1, 1, 1, 0.0)
	for c in [["cloud_3", 40.0, 34.0, 0.55], ["cloud_1", 250.0, 62.0, 0.85], ["cloud_2", 430.0, 26.0, 0.7], ["cloud_1", 560.0, 78.0, 1.0]]:
		var sp := _sprite(SKY_DIR + c[0] + ".png", -90)
		sp.position = Vector2(c[1], c[2])
		clouds.append({"sprite": sp, "x": c[1], "y": c[2], "mul": c[3], "tex": c[0], "w": 128.0})
		sp.modulate = Color(1, 1, 1, 0.0)


func _tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	_tex_cache[path] = t
	return t


func _sprite(path: String, z: int, pos: Vector2 = Vector2.ZERO, centered: bool = false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(path)
	s.centered = centered
	s.position = pos
	s.z_index = z
	add_child(s)
	return s


func apply_weather(p: Dictionary) -> void:
	var sf: String = str(p.get("sky_from", "clear"))
	var st: String = str(p.get("sky_to", "clear"))
	if sf != _sky_from:
		_sky_from = sf
		sky_a.texture = _tex(SKY_DIR + "sky_%s.png" % sf)
	if st != _sky_to:
		_sky_to = st
		sky_b.texture = _tex(SKY_DIR + "sky_%s.png" % st)
	var t: float = float(p.get("blend", 1.0))
	sky_b.modulate = Color(1, 1, 1, t)
	var layers: Dictionary = p.get("layers", {})
	var blight: float = float(layers.get("blight", 0.0))
	var tg: Color = layers.get("ground_tint", Color.WHITE)
	var tp: Color = layers.get("prop_tint", Color.WHITE)
	ground_lush.modulate = Color(tg.r, tg.g, tg.b, 1.0)
	ground_dry.modulate = Color(tg.r, tg.g, tg.b, blight)
	mtn_far.modulate = layers.get("far_tint", Color.WHITE)
	house.modulate = tp
	volcano_glow.modulate = Color(1, 1, 1, float(layers.get("volcano_glow", 0.0)))
	house_glow.modulate = Color(1, 1, 1, float(layers.get("glow", 0.0)) * 0.9)
	var s: Dictionary = p.get("sun", {})
	sun.position = Vector2(float(s.get("x", 512.0)), float(s.get("y", 60.0)))
	sun_rays.position = sun.position
	var sc: float = float(s.get("scale", 1.0))
	sun.scale = Vector2(sc, sc)
	sun_rays.scale = Vector2(sc * 1.08, sc * 1.08)
	var scol: Color = s.get("color", Color(255, 240, 200))
	var sa: float = float(s.get("alpha", 0.9))
	sun.modulate = Color(scol.r, scol.g, scol.b, sa)
	sun_rays.modulate = Color(scol.r, scol.g, scol.b, sa * float(s.get("rays", 0.3)) * 0.55)
	sun.visible = sa > 0.02
	sun_rays.visible = sun_rays.modulate.a > 0.02
	var c: Dictionary = p.get("clouds", {})
	clouds_alpha = float(c.get("alpha", 0.8))
	clouds_color = c.get("color", Color.WHITE)
	clouds_speed = float(c.get("speed", 5.0))
	ash_plume = float(c.get("ash_plume", 0.0))
	var dark: bool = (clouds_color.r + clouds_color.g + clouds_color.b) < 1.55
	for cl in clouds:
		cl["sprite"].texture = _tex(SKY_DIR + ("cloud_ash.png" if dark else cl["tex"] + ".png"))
		cl["sprite"].modulate = Color(clouds_color.r, clouds_color.g, clouds_color.b, clouds_alpha)
		cl["sprite"].visible = clouds_alpha > 0.02


func _process(delta: float) -> void:
	for cl in clouds:
		cl["x"] += clouds_speed * delta * float(cl["mul"]) * 6.0
		if cl["x"] > 660.0:
			cl["x"] = -140.0
		cl["sprite"].position = Vector2(roundf(float(cl["x"])), roundf(float(cl["y"])))
	if sun_rays.visible:
		sun_rays.rotation += delta * 0.12
