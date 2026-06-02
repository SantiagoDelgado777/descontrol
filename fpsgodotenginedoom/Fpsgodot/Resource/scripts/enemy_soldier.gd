
extends CharacterBody3D
class_name EnemySoldier
signal died

@export var patrol_points: Array[Node3D]
@export var patrol_speed = 3.0
@export var chase_speed = 6.0
@export var health = 50
@export var damage = 10
@export var fire_rate = 1.5
@export var bullet_scene: PackedScene = preload("res://Resource/scenes/shot3d.tscn")

@onready var head = $Head
@onready var gun = $Head/Gun
@onready var ray = $Head/RayCast3D

var current_patrol_index = 0
var fire_timer: Timer

func _ready():
	fire_timer = Timer.new()
	fire_timer.wait_time = fire_rate
	fire_timer.one_shot = false
	add_child(fire_timer)
	fire_timer.connect("timeout", Callable(self, "_on_fire_timeout"))
	set_process(true)

func _process(delta):
	if health <= 0:
		return
	ray.force_raycast_update()
	if ray.is_colliding() and ray.get_collider().is_in_group("Player"):
		_chase_and_attack(delta)
	else:
		_patrol(delta)

func _patrol(delta):
	var target = patrol_points[current_patrol_index].global_transform.origin
	_move_towards(target, patrol_speed, delta)
	if global_transform.origin.distance_to(target) < 1.0:
		current_patrol_index = (current_patrol_index + 1) % patrol_points.size()
		look_at(patrol_points[current_patrol_index].global_transform.origin, Vector3.UP)

func _chase_and_attack(delta):
	var player_pos = get_tree().get_nodes_in_group("Player")[0].global_transform.origin
	_move_towards(player_pos, chase_speed, delta)
	look_at(player_pos, Vector3.UP)
	if not fire_timer.is_stopped():
		return
	fire_timer.start()

func _move_towards(target: Vector3, speed: float, delta):
	var dir = (target - global_transform.origin).normalized()
	velocity = dir * speed
	move_and_slide()

func _on_fire_timeout():
	if ray.is_colliding() and ray.get_collider().is_in_group("Player"):
		var bullet = bullet_scene.instantiate()
		get_parent().add_child(bullet)
		bullet.global_transform = gun.global_transform
		bullet.damage = damage
	else:
		fire_timer.stop()

func take_damage(amount):
	health -= amount
	if health <= 0:
		health = 0
		die()

func die():
	emit_signal("died")
	queue_free()
