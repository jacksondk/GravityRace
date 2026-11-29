extends CenterContainer
# "Mission failed" screen shown when the rocket is destroyed. No score is recorded.

func _ready():
	%RetryButton.pressed.connect(_retry)
	%MenuButton.pressed.connect(_to_menu)
	%RetryButton.grab_focus()

func _process(_delta):
	if Input.is_action_just_pressed("ui_cancel"):
		_to_menu()

func _retry():
	var scene = GlobalState.failed_scene
	if scene == "":
		_to_menu()
	else:
		Fade.change_scene_to_file(scene)

func _to_menu():
	Fade.change_scene_to_file("res://UIScenes/start.tscn")
