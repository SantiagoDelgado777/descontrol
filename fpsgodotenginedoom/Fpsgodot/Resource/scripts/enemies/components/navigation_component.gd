class_name NavigationComponent
extends Node

@export var agent: NavigationAgent3D
var enemy: CharacterBody3D
var target_position: Vector3 = Vector3.ZERO
var has_target: bool = false

func _ready() -> void:
	enemy = get_parent() as CharacterBody3D
	_setup_agent()

func _setup_agent() -> void:
	if not agent:
		agent = NavigationAgent3D.new()
		add_child(agent)
	
	agent.avoidance_enabled = true
	agent.radius = 0.5

func set_target(position: Vector3) -> void:
	target_position = position
	has_target = true
	agent.target_position = position

func clear_target() -> void:
	has_target = false

func update_movement(delta: float) -> Vector3:
	if not has_target:
		return Vector3.ZERO
	
	if agent.is_navigation_finished():
		return Vector3.ZERO
	
	var next_position = agent.get_next_path_position()
	var direction = (next_position - enemy.global_position).normalized()
	direction.y = 0
	
	return direction

func is_at_target(tolerance: float = 1.0) -> bool:
	if not has_target:
		return true
	return enemy.global_position.distance_to(target_position) < tolerance

func get_remaining_distance() -> float:
	if not has_target:
		return 0.0
	return enemy.global_position.distance_to(target_position)

func warp_to_position(position: Vector3) -> void:
	agent.target_position = position
	enemy.global_position = position
