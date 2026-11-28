extends Control
# Olympic-style rank stamp: gold/silver/bronze for places 1-3, blue for the rest of the top 10.

var _col := Color.WHITE
var _top := ""
var _big := ""
var _small := ""

func setup(rank: int) -> void:
	match rank:
		1:
			_col = Color(1.0, 0.8, 0.2)
			_top = "GRAVITY RACE"
			_big = "1ST"
			_small = "PLACE"
		2:
			_col = Color(0.82, 0.86, 0.92)
			_top = "GRAVITY RACE"
			_big = "2ND"
			_small = "PLACE"
		3:
			_col = Color(0.85, 0.52, 0.25)
			_top = "GRAVITY RACE"
			_big = "3RD"
			_small = "PLACE"
		_:
			if rank >= 4 and rank <= 10:
				_col = Color(0.4, 0.7, 1.0)
				_top = "TOP 10"
				_big = "#%d" % rank
				_small = "FINISH"
			else:
				_big = ""
	visible = _big != ""
	queue_redraw()
	if visible:
		_animate()

func _animate() -> void:
	# "Stamp" onto the page: start large and transparent, slam down to normal size.
	await get_tree().process_frame  # wait for the container to give us our real size
	pivot_offset = size / 2.0
	rotation = deg_to_rad(-12)
	scale = Vector2(2.6, 2.6)
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.set_parallel(true)
	tw.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 1.0, 0.12)

func _draw() -> void:
	if _big == "":
		return
	var c := size / 2.0
	var r: float = min(size.x, size.y) / 2.0 - 6.0
	draw_set_transform(c, 0.0, Vector2.ONE)
	draw_circle(Vector2.ZERO, r, Color(_col, 0.14))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 72, _col, 5.0, true)
	draw_arc(Vector2.ZERO, r - 12.0, 0.0, TAU, 72, _col, 2.0, true)
	var f := ThemeDB.fallback_font
	_text(f, _top, -r * 0.40, int(r * 0.15))
	_text(f, _big, r * 0.30, int(r * 0.62))
	_text(f, _small, r * 0.62, int(r * 0.17))

func _text(f: Font, t: String, baseline: float, font_size: int) -> void:
	var w := size.x
	draw_string(f, Vector2(-w / 2.0, baseline), t, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, _col)
