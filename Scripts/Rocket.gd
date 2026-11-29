extends CharacterBody2D

# The player object login

var start_position
var in_goal_start = 0
var in_goal = false

var speed = Vector2(0,0)
var rotation_speed = 0

var life
var max_life

var fuel
var max_fuel

var gui

var extra_drag

var powerups
var level_node
var started = false

const BULLET_SCENE = preload("res://Levels/Bullet.tscn")
const SHOT_COOLDOWN = 0.25
const SHOT_SPEED = 380.0
const NOSE_DISTANCE = 22.0
var shot_timer = 0.0
const GAMEPAD_TRIGGER_DEADZONE = 0.05
const XBOX_RIGHT_TRIGGER_AXIS = 5

signal goal_entered
signal crashed

func _get_controller_throttle() -> float:
	var strongest_trigger := 0.0
	for device_id in Input.get_connected_joypads():
		var trigger_value = Input.get_joy_axis(device_id, XBOX_RIGHT_TRIGGER_AXIS)
		# Some drivers report triggers in [-1..1], others in [0..1].
		if trigger_value < 0.0:
			trigger_value = (trigger_value + 1.0) * 0.5
		trigger_value = clamp(trigger_value, 0.0, 1.0)
		strongest_trigger = max(strongest_trigger, trigger_value)
	if strongest_trigger < GAMEPAD_TRIGGER_DEADZONE:
		return 0.0
	return strongest_trigger

func add_fuel(extra_fuel):
	fuel = min(fuel + extra_fuel, max_fuel)
	
func add_life(extra_life):
	life = min(life + extra_life, max_life)

func reset_to_start():
	started = false
	position = start_position
	rotation = 0
	fuel = max_fuel
	life = max_life
	speed = Vector2(0,0)
	rotation_speed = 0
	

# Setup game based on the levels properties
func _ready():
	add_to_group("player")
	start_position = position
	set_physics_process(true)
	gui = self.get_parent().get_node("CanvasLayer/GUI")
	level_node = self.get_parent();

	if level_node.has_node("Powerups"):
		powerups = level_node.get_node("Powerups")
		print("Found %d power ups" % powerups.get_child_count())
	
	var properties = level_node.get_start_properties()
	fuel = properties["fuel"]
	max_fuel = properties["max_fuel"]
	life = properties["life"]
	max_life = properties["max_life"]
	
	# When the goal area signals that we have been there long enough
	# then we finish the level
	var goal = level_node.get_node("Goal")
	if goal:
		goal.connect("player_stayed_long_enough", Callable(self, "finish"))
	
func finish(player = null):
	# A wrecked rocket must not score, even if its wreck is sitting in the goal.
	if life <= 0:
		return
	# Compute elapsed time since level start (ms)
	var elapsed = 0
	if "start_time" in level_node:
		elapsed = Time.get_ticks_msec() - level_node.start_time
	# build a details dictionary with time, fuel, life and score
	var details = {
		"level": level_node.level,
		"time": elapsed,
		"fuel": fuel,
		"life": life,
		"max_fuel": max_fuel,
		"max_life": max_life,
		"score": int(elapsed) # currently score is just time in ms
	}
	# notify the level to record/transition to score scene
	if level_node.has_method("record_score"):
		level_node.record_score(details)
	else:
		# fallback: emit existing signal
		emit_signal("goal_entered", true)
	
func _process(delta):	
	if life <= 0:
		return
	gui.set_life(life, max_life)
	gui.set_fuel(fuel, max_fuel)

	if Input.is_action_pressed("ui_right"):
		rotation_speed += level_node.rotate_speed * delta;		
		started = true
		gui.start()
	if Input.is_action_pressed("ui_left"):
		rotation_speed -= level_node.rotate_speed * delta;		
		started = true
		gui.start()

	# Shooting (space / ui_select; Y on a controller)
	shot_timer = max(shot_timer - delta, 0.0)
	if Input.is_action_pressed("ui_select") and shot_timer <= 0.0:
		shoot()
		shot_timer = SHOT_COOLDOWN

	# Add up forces
	var force = level_node.gravity
	var throttle = max(Input.get_action_strength("ui_up"), _get_controller_throttle())
	if throttle > 0.0 and fuel > 0:
		gui.start()
		started = true
		var dir_rad = self.get_transform().get_rotation()
		var dir = Vector2(0,-1).rotated(dir_rad)*level_node.thrust*throttle
		force = force + dir
		self.get_node("AnimatedSprite2D").play("power")
		if not self.get_node("AudioStreamPlayer").playing:
			self.get_node("AudioStreamPlayer").playing = true
		fuel = max(fuel-delta*10*throttle, 0.0)
		gui.set_fuel(fuel, max_fuel)		
	else:
		self.get_node("AnimatedSprite2D").play("default")
		self.get_node("AudioStreamPlayer").playing = false
		
	extra_drag = 1
	if Input.is_action_pressed("ui_down"):
		extra_drag = 10
	
	if not started:
		return
	force = force - (level_node.drag*extra_drag)*sqrt(speed.dot(speed))*speed.normalized()
	
	speed = speed + force*delta
	gui.set_velocity(floor(speed.length()/5)*5)
	rotation_speed -= rotation_speed*level_node.drag
	
	self.rotate(rotation_speed*delta)
	var collision = self.move_and_collide(speed*delta)
	if not collision:
		in_goal_start = 0
	else:
		var collider = collision.get_collider()
		if powerups and powerups.is_ancestor_of(collider):
			var powup = collision.get_collider()
			powup.apply_powerup(self)
			powup.get_parent().remove_child(powup)
		else:
			print(str(life))
			var collision_speed = floor(speed.length()/5)
			if collision_speed > 5:
				damage(int(collision_speed))
				speed = speed.bounce(collision.get_normal())*0.9
			else:
				speed = speed.bounce(collision.get_normal())*0.3

func shoot():
	var dir = Vector2(0, -1).rotated(rotation)
	var bullet = BULLET_SCENE.instantiate()
	bullet.direction = dir
	bullet.speed = SHOT_SPEED
	bullet.lifetime = 2.5
	bullet.friendly = true
	level_node.add_child(bullet)
	bullet.global_position = global_position + dir * NOSE_DISTANCE

# Called by crashes and by enemy bullets.
func damage(amount):
	if life <= 0:
		return
	life = life - amount
	gui.set_life(life, max_life)
	if life <= 0:
		life = 0
		self.get_node("AudioStreamPlayer").playing = false  # engine off
		self.get_node("AnimatedSprite2D").visible = false
		self.get_node("AudioStreamPlayer2").playing = true
		var timer = self.get_node("Timer")
		if not timer.is_connected("timeout", Callable(self, "restart")):
			timer.connect("timeout", Callable(self, "restart"))
		timer.start()

func restart():
	# Make the rocket visible and return to start
	self.get_node("AnimatedSprite2D").visible = true
	level_node.fail()
