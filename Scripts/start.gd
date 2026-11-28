extends MarginContainer

var level_list
var high_score_list
var f12_handled = false

const HEADER_COLOR = Color(0.6, 0.7, 0.85)
const EMPTY_COLOR = Color(0.35, 0.4, 0.5)
const ROW_COLOR =Color(0.8, 0.86, 0.94)
# gold, silver, bronze - matches the rank stamp on the score screen
const ROW_COLORS = [Color(1, 0.8, 0.25), Color(0.82, 0.86, 0.92), Color(0.85, 0.52, 0.25)]

func _ready():
	# Called every time the node is added to the scene.
	# Initialization here
	self.get_node("HBoxContainer/VBoxContainer/StartButton").connect("button_down", Callable(self, "start"))
	level_list = $HBoxContainer/Right/VBoxContainer2/Levels
	high_score_list = $HBoxContainer/Right/VBoxContainer2/GridContainer
	setup_levels()
	select_level(GlobalState.get_current_level())
	$HBoxContainer/Right/VBoxContainer2/PlayerNameTextEdit.text = Highscore.get_user_name()

func setup_levels():
	level_list.add_item("Level 1",null,true)
	level_list.add_item("Level 2",null,true)
	level_list.add_item("Level 3",null,true)
	level_list.add_item("Level 4",null,true)

func current_level():
	return level_list.get_selected_items()[0]

func select_level(index):
	index = max(0,index)
	index = min(level_list.item_count,index)	
	level_list.select(index, true)
	GlobalState.set_current_level(index)
	setup_high_score(index+1)

func setup_high_score(level):
	var list = Highscore.read_scores(level)
	$HBoxContainer/Right/VBoxContainer2/HighScoreLabel.text = "HIGH SCORES - LEVEL %d" % level

	for child in high_score_list.get_children():
		high_score_list.remove_child(child)
		child.queue_free()

	_add_cell("Pos", HORIZONTAL_ALIGNMENT_RIGHT, HEADER_COLOR, 40)
	_add_cell("Time", HORIZONTAL_ALIGNMENT_RIGHT, HEADER_COLOR, 80)
	_add_cell("Name", HORIZONTAL_ALIGNMENT_LEFT, HEADER_COLOR, 0, true)
	_add_cell("Date", HORIZONTAL_ALIGNMENT_LEFT, HEADER_COLOR)

	var index = 1
	for item in list:
		var color = ROW_COLORS[index - 1] if index <= ROW_COLORS.size() else ROW_COLOR
		var timestamp = "-"
		if item.size() >= 3 and item[2] != "":
			timestamp = format_timestamp(item[2])
		_add_cell(str(index), HORIZONTAL_ALIGNMENT_RIGHT, color, 40)
		_add_cell("%.2f s" % (int(item[0]) / 1000.0), HORIZONTAL_ALIGNMENT_RIGHT, color, 80)
		_add_cell(str(item[1]), HORIZONTAL_ALIGNMENT_LEFT, color, 0, true)
		_add_cell(timestamp, HORIZONTAL_ALIGNMENT_LEFT, color)
		index = index + 1

	# Pad to 10 rows so the panel keeps the same size whatever the score count.
	while index <= 10:
		_add_cell(str(index), HORIZONTAL_ALIGNMENT_RIGHT, EMPTY_COLOR, 40)
		_add_cell("", HORIZONTAL_ALIGNMENT_RIGHT, EMPTY_COLOR, 80)
		_add_cell("", HORIZONTAL_ALIGNMENT_LEFT, EMPTY_COLOR, 0, true)
		_add_cell("", HORIZONTAL_ALIGNMENT_LEFT, EMPTY_COLOR)
		index = index + 1

func _add_cell(text, align, color, min_width = 0, expand = false):
	var label = Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.custom_minimum_size = Vector2(min_width, 0)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 18)
	label.clip_text = expand
	if expand:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	high_score_list.add_child(label)

# Godot has no locale-aware date formatting, so pick a common pattern per language.
# timestamp is "YYYY-MM-DDTHH:MM:SS" (system local time, see Highscore.add_score).
func format_timestamp(timestamp: String) -> String:
	var d = Time.get_datetime_dict_from_datetime_string(timestamp, false)
	if d.is_empty() or not d.has("year"):
		return timestamp
	var locale = OS.get_locale()
	var lang = OS.get_locale_language()
	if locale == "en_US" or locale.begins_with("en_US"):
		var hour12 = d.hour % 12
		if hour12 == 0:
			hour12 = 12
		return "%02d/%02d/%d %d:%02d %s" % [d.month, d.day, d.year, hour12, d.minute, "AM" if d.hour < 12 else "PM"]
	if lang in ["ja", "zh", "ko", "sv", "lt", "hu"]:
		return "%d-%02d-%02d %02d:%02d" % [d.year, d.month, d.day, d.hour, d.minute]
	if lang in ["de", "da", "nb", "no", "nn", "fi", "ru", "pl", "cs", "sk", "tr", "uk", "et"]:
		return "%02d.%02d.%d %02d:%02d" % [d.day, d.month, d.year, d.hour, d.minute]
	return "%02d/%02d/%d %02d:%02d" % [d.day, d.month, d.year, d.hour, d.minute]

func start():
	var level = current_level()
	Highscore.set_name($HBoxContainer/Right/VBoxContainer2/PlayerNameTextEdit.text)
	match level:
		0: 
			Fade.change_scene_to_file("res://Levels/Level1.tscn")
		1:
			Fade.change_scene_to_file("res://Levels/Level2.tscn")
		2:
			Fade.change_scene_to_file("res://Levels/Level3.tscn")
		3:
			Fade.change_scene_to_file("res://Levels/Level4.tscn")
		

func _process(_delta):
	if Input.is_action_pressed("ui_accept"):
		start()
	elif Input.is_action_just_pressed("ui_up"):
		select_level(current_level()-1)
	elif Input.is_action_just_pressed("ui_down"):
		select_level(current_level()+1)
	
	if Input.is_key_pressed(KEY_F12):
		if not f12_handled:
			Highscore.reset_all_scores()
			setup_high_score(current_level()+1)
			f12_handled = true
	else:
		f12_handled = false

func set_current_player_name(user_name: String) -> void:
	Highscore.set_user_name(user_name)
