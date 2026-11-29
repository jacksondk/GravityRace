extends Area2D
# Enemy projectile. Flies straight, damages the rocket, is absorbed by walls.

var direction = Vector2.RIGHT
var speed = 200.0
var damage = 10
var lifetime = 4.0
var friendly = false  # true = fired by the player: hurts turrets, passes the rocket

func _ready():
	add_to_group("bullets")
	body_entered.connect(_on_body_entered)

func _physics_process(delta):
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0:
		queue_free()

func _on_body_entered(body):
	if friendly:
		if body.is_in_group("player"):
			return
		if body.has_method("destroy"):
			body.destroy()
	else:
		if body.is_in_group("turret"):
			return
		if body.has_method("damage"):
			body.damage(damage)
	queue_free()

func _draw():
	if friendly:
		draw_circle(Vector2.ZERO, 6, Color(0.2, 0.7, 1, 0.25))
		draw_circle(Vector2.ZERO, 3.5, Color(0.4, 0.85, 1))
		draw_circle(Vector2.ZERO, 1.8, Color(0.95, 1, 1))
		return
	draw_circle(Vector2.ZERO, 6, Color(1, 0.5, 0.1, 0.25))
	draw_circle(Vector2.ZERO, 3.5, Color(1, 0.75, 0.3))
	draw_circle(Vector2.ZERO, 1.8, Color(1, 1, 0.9))
