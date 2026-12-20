@tool
extends EditorPlugin
## One-click install: when this plugin is enabled in Project > Project Settings
## > Plugins, it registers the Weather autoload singleton. Disable it to remove
## the autoload again. Nothing else in addons/last_harvest/ needs the editor
## plugin - the scarcity director, HUD widgets and data are plain GDScript.

const AUTOLOAD_NAME := "Weather"
const AUTOLOAD_PATH := "res://addons/last_harvest/weather/weather_director.gd"


func _enable_plugin() -> void:
	add_autoload_singleton(AUTOLOAD_NAME, AUTOLOAD_PATH)


func _disable_plugin() -> void:
	remove_autoload_singleton(AUTOLOAD_NAME)
