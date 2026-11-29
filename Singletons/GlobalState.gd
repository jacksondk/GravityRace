extends Node

var current_level = 0
# Scene to reload from the "mission failed" screen.
var failed_scene = ""

func set_current_level(level):
	current_level = level

func get_current_level():
	return current_level
