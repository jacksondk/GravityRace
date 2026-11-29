extends StaticBody2D
# Stationary enemy. Tracks and shoots the rocket while it has a clear line of sight.
# Drop Levels/Turret.tscn into any level, pick the `mount` side and tune the exports.
#
# Sprites come from one sheet, Graphics/turret.png (32x32 frames, 12 columns):
#   row 0: head, 12 aim directions (30 degree steps, clockwise from up), idle
#   row 1: mounting bases: floor, ceiling, left wall, right wall (columns 0-3)
#   row 2: head, same 12 directions, alerted (red eye)
#   row 3: wrecked turret incl. base, one per mount (columns 0-3), shown once destroyed
# The node origin is the head's pivot; the wall surface is 12px from it (6px from the
# tile edge when the pivot is placed 12px off the wall).
# Regenerate the sheet with a script or paint over it; the layout is all that matters.

enum Mount { FLOOR, CEILING, LEFT_WALL, RIGHT_WALL }

@export var mount: Mount = Mount.FLOOR
@export var detection_range: float = 450.0
@export var fire_interval: float = 1.5
@export var bullet_speed: float = 200.0
@export var bullet_damage: int = 10
@export var aim_speed: float = 3.0  # radians per second
@export var aim_limit_degrees: float = 100.0  # how far the barrel may turn from straight out of the wall

const BULLET_SCENE = preload("res://Levels/Bullet.tscn")
const MUZZLE_DISTANCE = 15.0
const FRAME = 32
const DIRECTIONS = 12

var out_angle = -PI / 2.0  # direction pointing away from the mounting surface
var aim_angle = -PI / 2.0
var cooldown = 0.5
var alerted = false
var destroyed = false

func _ready():
	add_to_group("turret")
	out_angle = [-PI / 2.0, PI / 2.0, 0.0, PI][mount]
	aim_angle = out_angle
	_apply_state()

# Called by the player's bullets. A destroyed turret never fires again.
func destroy():
	if destroyed:
		return
	destroyed = true
	alerted = false
	set_physics_process(false)
	_apply_state()
	_explode()

# Called when the level restarts without reloading (Home key).
func reset():
	destroyed = false
	alerted = false
	cooldown = 0.5
	aim_angle = out_angle
	set_physics_process(true)
	_apply_state()

func _apply_state():
	$Head.visible = not destroyed
	var base_row = 3 if destroyed else 1
	$Base.region_rect = Rect2(mount * FRAME, base_row * FRAME, FRAME, FRAME)
	_update_head()

func _explode():
	var sound = AudioStreamPlayer2D.new()
	sound.stream = load("res://Sound/explosion.wav")
	sound.volume_db = -8.0
	add_child(sound)
	sound.play()
	sound.finished.connect(sound.queue_free)

	var fx = CPUParticles2D.new()
	fx.one_shot = true
	fx.amount = 24
	fx.lifetime = 0.7
	fx.explosiveness = 1.0
	fx.direction = Vector2.from_angle(out_angle)
	fx.spread = 120.0
	fx.initial_velocity_min = 50.0
	fx.initial_velocity_max = 140.0
	fx.gravity = Vector2(0, 150)
	fx.scale_amount_min = 1.5
	fx.scale_amount_max = 3.5
	fx.color = Color(1, 0.65, 0.2)
	add_child(fx)
	fx.emitting = true
	get_tree().create_timer(1.5).timeout.connect(fx.queue_free)

func _physics_process(delta):
	var rocket = get_parent().get_node_or_null("Rocket")
	var in_view = rocket != null and _can_see(rocket)
	if in_view != alerted:
		alerted = in_view
		_update_head()
	if not in_view:
		cooldown = max(cooldown, 0.5)  # short reaction delay when the rocket reappears
		return

	var target_angle = (rocket.global_position - global_position).angle()
	var limit = deg_to_rad(aim_limit_degrees)
	var reachable = out_angle + clamp(angle_difference(out_angle, target_angle), -limit, limit)
	aim_angle = rotate_toward(aim_angle, reachable, aim_speed * delta)
	_update_head()

	cooldown -= delta
	if cooldown <= 0 and abs(angle_difference(aim_angle, target_angle)) < 0.2:
		_fire()
		cooldown = fire_interval

# Pick the head frame closest to the current aim angle.
func _update_head():
	var step = TAU / DIRECTIONS
	var index = int(round((aim_angle + PI / 2.0) / step)) % DIRECTIONS
	if index < 0:
		index += DIRECTIONS
	var row = 2 if alerted else 0
	$Head.region_rect = Rect2(index * FRAME, row * FRAME, FRAME, FRAME)

func _can_see(rocket) -> bool:
	if rocket.life <= 0:
		return false
	if global_position.distance_to(rocket.global_position) > detection_range:
		return false
	var query = PhysicsRayQueryParameters2D.create(global_position, rocket.global_position, 1)
	query.exclude = [get_rid()]
	var hit = get_world_2d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.collider == rocket

func _fire():
	var dir = Vector2.from_angle(aim_angle)
	var bullet = BULLET_SCENE.instantiate()
	bullet.direction = dir
	bullet.speed = bullet_speed
	bullet.damage = bullet_damage
	get_parent().add_child(bullet)
	bullet.global_position = global_position + dir * MUZZLE_DISTANCE
