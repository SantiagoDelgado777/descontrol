extends StaticBody3D

signal turret_destroyed

var health: int = 80
var damage: int = 20
var fire_rate: float = 1.2
var attack_range: float = 18.0
var current_target = null
var shoot_cooldown: float = 0.0
var is_active: bool = true

@onready var detection_area = $DetectionArea

func _ready():
	add_to_group("PlayerTurret")
	detection_area.body_entered.connect(_on_body_entered)

func setup(params: Dictionary):
	if "health" in params: health = params["health"]
	if "damage" in params: damage = params["damage"]
	if "fire_rate" in params: fire_rate = params["fire_rate"]
	if "range" in params: attack_range = params["range"]

func _process(delta):
	if not is_active:
		return
	if shoot_cooldown > 0:
		shoot_cooldown -= delta
	if current_target and shoot_cooldown <= 0:
		_shoot()
		shoot_cooldown = 1.0 / fire_rate

func _shoot():
	if current_target and current_target.has_method("take_damage"):
		current_target.take_damage(damage)

func take_damage(dmg: int):
	health -= dmg
	if health <= 0:
		queue_free()

func _on_body_entered(body):
	if body.is_in_group("Enemy") and not current_target:
		current_target = body

func is_alive() -> bool:
	return health > 0
