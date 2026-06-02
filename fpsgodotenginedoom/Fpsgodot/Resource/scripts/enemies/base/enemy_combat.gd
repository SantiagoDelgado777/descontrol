extends Node
class_name CombatComponent

var attack_cooldown_timer: float = 0.0
var attack_range: float = 2.0
var damage: int = 10
var can_attack: bool = true
var parent: BaseEnemy

func _ready():
	parent = get_parent() as BaseEnemy
	if parent and parent.enemy_stats:
		attack_range = parent.enemy_stats.attack_range
		damage = parent.enemy_stats.damage

func update(delta: float):
	if attack_cooldown_timer > 0:
		attack_cooldown_timer -= delta
		can_attack = attack_cooldown_timer <= 0

func try_attack(target: Node3D) -> bool:
	if not can_attack:
		return false
	
	if not target or not is_instance_valid(target):
		return false
	
	var distance = parent.global_position.distance_to(target.global_position)
	
	# 🔥 Añadir margen de tolerancia (0.5 unidades)
	var effective_range = attack_range + 0.5
	
	if distance > effective_range:
		return false
	
	perform_attack(target)
	attack_cooldown_timer = parent.enemy_stats.attack_cooldown
	can_attack = false
	return true
func perform_attack(target: Node3D):
	if target.has_method("take_damage"):
		target.take_damage(damage)
		if parent.audio_component:
			parent.audio_component.play_attack()
