extends MarginContainer

var pending = null

func goToStartScene():
	Fade.change_scene_to_file("res://UIScenes/start.tscn")


func _ready():
	# If there's a pending score from the last run, show it
	pending = Highscore.get_pending_score()
	%NameEdit.text = Highscore.get_user_name()
	if pending:
		var ms = int(pending.get("time", 0))
		var fuel = int(pending.get("fuel", 0))
		var max_fuel = max(int(pending.get("max_fuel", fuel)), 1)
		var life = int(pending.get("life", 0))
		var max_life = max(int(pending.get("max_life", life)), 1)
		%LevelLabel.text = "Level %d" % int(pending.get("level", 0))
		%TimeValue.text = "%.2f s" % (ms / 1000.0)
		%FuelBar.max_value = max_fuel
		%FuelBar.value = fuel
		%FuelValue.text = "%d / %d" % [fuel, max_fuel]
		%LifeBar.max_value = max_life
		%LifeBar.value = life
		%LifeValue.text = "%d / %d" % [life, max_life]
		var rank = _get_rank(pending)
		%PositionValue.text = _rank_text(rank)
		%Stamp.setup(rank)
	else:
		%LevelLabel.text = ""
		%TimeValue.text = "%.2f s" % (Highscore.get_last_score() / 1000.0)
		%FuelBar.value = 0
		%LifeBar.value = 0
		%FuelValue.text = "-"
		%LifeValue.text = "-"
		%PositionValue.text = "-"
		%Stamp.setup(0)

	%SaveButton.pressed.connect(Callable(self, "_on_SaveButton_pressed"))
	%NameEdit.text_submitted.connect(Callable(self, "_on_NameEdit_submitted"))
	%NameEdit.grab_focus()


func _process(_delta):
	if Input.is_action_pressed("ui_cancel"):
		# emulate Save+Return on ESC
		_on_SaveButton_pressed()


func _on_SaveButton_pressed():
	var name = %NameEdit.text.strip_edges()
	if name == "":
		name = "Player 1"
	Highscore.set_user_name(name)
	if pending:
		var lvl = pending.get("level", 0)
		var score_val = int(pending.get("score", 0))
		Highscore.add_score(lvl, score_val)
		# clear pending
		Highscore.set_pending_score({})
	goToStartScene()


func _on_NameEdit_submitted(_new_text: String) -> void:
	# Treat Enter in the name field as Save + Return.
	_on_SaveButton_pressed()


func _get_rank(details: Dictionary) -> int:
	var lvl = int(details.get("level", 0))
	var score_val = int(details.get("score", 0))
	var scores = Highscore.read_scores(lvl)
	var name = Highscore.get_user_name()
	scores.append([score_val, name, ""])
	scores.sort_custom(Callable(Highscore.SortClass, "sort"))
	for i in range(scores.size()):
		if int(scores[i][0]) == score_val and str(scores[i][1]) == name:
			return i + 1
	return -1


func _rank_text(rank: int) -> String:
	if rank < 0:
		return "-"
	if rank > 10:
		return "#%d (outside top 10)" % rank
	return "#%d" % rank
