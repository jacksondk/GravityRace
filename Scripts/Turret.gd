extends StaticBody2D
# Stationary enemy. Tracks and shoots the rocket while it has a clear line of sight.
# Drop Levels/Turret.tscn into any level; tune the exports in the Inspector.

@export var detection_range: float = 450.0
@export var fire_interval: float = 1.5
@export var bullet_speed: float = 200.0
@export var bullet_damage: int = 10
@export var aim_speed: float = 3.0  # radians per second

const BULLET_SCENE = preload("res://Levels/Bullet.tscn")
const MUZZLE_DISTANCE = 18.0

var aim_angle = -PI / 2.0
var cooldown = 0.5
var alerted = false

func _ready():
	add_to_group("turret")

func _physics_process(delta):
	var rocket = get_parent().get_node_or_null("Rocket")
	var in_view = rocket != null and _can_see(rocket)
	if in_view != alerted:
		alerted = in_view
		queue_redraw()
	if not in_view:
		cooldown = max(cooldown, 0.5)  # short reaction delay when the rocket reappears
		return

	var target_angle = (rocket.global_position - global_position).angle()
	aim_angle = rotate_toward(aim_angle, target_angle, aim_speed * delta)
	queue_redraw()

	cooldown -= delta
	if cooldown <= 0 and abs(angle_difference(aim_angle, target_angle)) < 0.2:
		_fire()
		cooldown = fire_interval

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

func _draw():
	var body_col = Color(0.55, 0.2, 0.2) if alerted else Color(0.35, 0.38, 0.45)
	draw_circle(Vector2.ZERO, 11, body_col.darkened(0.4))
	draw_circle(Vector2.ZERO, 9, body_col)
	var dir = Vector2.from_angle(aim_angle)
	draw_line(dir * 4, dir * 17, Color(0.2, 0.22, 0.27), 5.0)
	draw_line(dir * 4, dir * 17, body_col.lightened(0.2), 2.5)
	var eye = Color(1, 0.25, 0.2) if alerted else Color(0.4, 0.1, 0.1)
	draw_circle(Vector2.ZERO, 3, eye)
