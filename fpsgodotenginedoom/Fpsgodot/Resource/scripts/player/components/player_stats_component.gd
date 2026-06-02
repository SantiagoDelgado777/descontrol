# player_stats_component.gd
extends Node
class_name PlayerStatsComponent

signal health_updated(health_value, max_health)
signal shield_updated(shield_value, max_shield)
signal stamina_updated(stamina_value, max_stamina)
signal player_damage_taken(damage, remaining_health)
signal player_healed(amount, new_health)
signal player_died
signal god_mode_toggled(enabled)

@export_category("Estadísticas Base")
@export var max_health: int = 100:
	set(value):
		max_health = value
		health = min(health, max_health)
		health_updated.emit(health, max_health)

@export var max_shield: int = 100:
	set(value):
		max_shield = value
		shield = min(shield, max_shield)
		shield_updated.emit(shield, max_shield)

@export var max_stamina: float = 100.0:
	set(value):
		max_stamina = value
		stamina = min(stamina, max_stamina)
		stamina_updated.emit(stamina, max_stamina)

@export_category("Regeneración")
@export var health_regen_rate: float = 0.0
@export var shield_regen_rate: float = 0.0
@export var stamina_regen_rate: float = 20.0
@export var stamina_drain_rate: float = 25.0
@export var regen_delay: float = 3.0

@export_category("Protección")
@export var invincibility_frames: float = 0.5
@export var damage_reduction: float = 0.0
@export var god_mode: bool = false:
	set(value):
		god_mode = value
		god_mode_toggled.emit(god_mode)

@export_category("Crítico")
@export var critical_chance: float = 0.05
@export var critical_multiplier: float = 2.0

var health: int:
	set(value):
		health = clampi(value, 0, max_health)
		health_updated.emit(health, max_health)
		if health <= 0 and not is_dead:
			die()

var shield: int:
	set(value):
		shield = clampi(value, 0, max_shield)
		shield_updated.emit(shield, max_shield)

var stamina: float:
	set(value):
		stamina = clampf(value, 0.0, max_stamina)
		stamina_updated.emit(stamina, max_stamina)

var is_dead: bool = false
var is_invincible: bool = false
var last_damage_time: float = 0.0
var regen_timer: float = 0.0
var damage_flash_timer: float = 0.0

var player: CharacterBody3D
var feedback_component: Node

func setup(player_node: CharacterBody3D, feedback: Node = null):
	player = player_node
	feedback_component = feedback
	
	health = max_health
	shield = 0
	stamina = max_stamina
	
	print("✅ PlayerStatsComponent inicializado - Salud: ", health, "/", max_health)

func take_damage(damage: int, damage_source: Node = null) -> bool:
	if god_mode or is_dead or is_invincible:
		return false
	
	var actual_damage = damage
	
	if damage_reduction > 0:
		actual_damage = int(actual_damage * (1.0 - damage_reduction))
	
	var damage_to_shield = mini(actual_damage, shield)
	var damage_to_health = actual_damage - damage_to_shield
	
	shield -= damage_to_shield
	health -= damage_to_health
	
	last_damage_time = Time.get_unix_time_from_system()
	regen_timer = 0.0
	
	start_invincibility_frames()
	
	player_damage_taken.emit(actual_damage, health)
	
	if feedback_component and feedback_component.has_method("add_camera_shake"):
		var shake_intensity = clampf(float(actual_damage) / 50.0, 0.1, 0.5)
		feedback_component.add_camera_shake(shake_intensity)
	
	if health <= 0:
		die()
	
	return true

func heal(amount: int) -> int:
	if is_dead:
		return 0
	
	var old_health = health
	health = mini(health + amount, max_health)
	var actual_heal = health - old_health
	
	if actual_heal > 0:
		player_healed.emit(actual_heal, health)
	
	return actual_heal

func add_shield(amount: int) -> int:
	if is_dead:
		return 0
	
	var old_shield = shield
	shield = mini(shield + amount, max_shield)
	return shield - old_shield

func add_stamina(amount: float) -> float:
	if is_dead:
		return 0.0
	
	var old_stamina = stamina
	stamina = minf(stamina + amount, max_stamina)
	return stamina - old_stamina

func consume_stamina(amount: float) -> bool:
	if stamina < amount:
		return false
	
	stamina -= amount
	return true

func start_invincibility_frames():
	if invincibility_frames <= 0:
		return
	
	is_invincible = true
	
	if feedback_component and feedback_component.has_method("start_damage_flash"):
		feedback_component.start_damage_flash(invincibility_frames)
	
	player.get_tree().create_timer(invincibility_frames).timeout.connect(
		func(): is_invincible = false,
		CONNECT_ONE_SHOT
	)

func process_regen(delta: float):
	if is_dead:
		return
	
	regen_timer += delta
	
	var time_since_damage = Time.get_unix_time_from_system() - last_damage_time
	
	if time_since_damage >= regen_delay:
		if shield < max_shield and shield_regen_rate > 0:
			shield = mini(shield + int(shield_regen_rate * delta), max_shield)
		
		if health < max_health and health_regen_rate > 0:
			health = mini(health + int(health_regen_rate * delta), max_health)
	
	if stamina < max_stamina and stamina_regen_rate > 0:
		stamina = minf(stamina + stamina_regen_rate * delta, max_stamina)

func process_stamina_drain(delta: float, is_sprinting: bool, is_moving: bool):
	if is_dead:
		return
	
	if is_sprinting and is_moving and player.is_on_floor():
		var drain = stamina_drain_rate * delta
		if stamina <= 0:
			drain *= 1.5
		stamina = maxf(stamina - drain, 0.0)

func die():
	if is_dead or god_mode:
		return
	
	is_dead = true
	player_died.emit()
	
	if feedback_component and feedback_component.has_method("play_death_effect"):
		feedback_component.play_death_effect()
	
	player.set_process(false)
	player.set_physics_process(false)
	player.hide()

func revive():
	is_dead = false
	health = max_health
	shield = 0
	stamina = max_stamina
	
	player.set_process(true)
	player.set_physics_process(true)
	player.show()

func reset_stats():
	health = max_health
	shield = 0
	stamina = max_stamina
	is_dead = false
	is_invincible = false
	last_damage_time = 0.0
	regen_timer = 0.0

func get_health_percentage() -> float:
	if max_health <= 0:
		return 0.0
	return float(health) / float(max_health)

func get_shield_percentage() -> float:
	if max_shield <= 0:
		return 0.0
	return float(shield) / float(max_shield)

func get_stamina_percentage() -> float:
	if max_stamina <= 0:
		return 0.0
	return stamina / max_stamina

func is_stamina_depleted() -> bool:
	return stamina <= 0.0

func apply_damage_reduction(amount: float, duration: float):
	var original_reduction = damage_reduction
	damage_reduction = amount
	
	player.get_tree().create_timer(duration).timeout.connect(
		func(): damage_reduction = original_reduction,
		CONNECT_ONE_SHOT
	)

func set_temporary_invincibility(duration: float):
	if is_invincible:
		return
	
	is_invincible = true
	
	player.get_tree().create_timer(duration).timeout.connect(
		func(): is_invincible = false,
		CONNECT_ONE_SHOT
	)

func set_max_health(value: int):
	max_health = value

func set_max_shield(value: int):
	max_shield = value

func set_max_stamina(value: float):
	max_stamina = value

func get_health() -> int:
	return health

func get_shield() -> int:
	return shield

func get_stamina() -> float:
	return stamina

func get_max_health() -> int:
	return max_health

func get_max_shield() -> int:
	return max_shield

func get_max_stamina() -> float:
	return max_stamina

func is_full_health() -> bool:
	return health >= max_health

func is_full_shield() -> bool:
	return shield >= max_shield

func is_full_stamina() -> bool:
	return stamina >= max_stamina

func apply_critical_bonus(damage: int) -> Dictionary:
	var is_critical = randf() < critical_chance
	var final_damage = damage
	
	if is_critical:
		final_damage = int(damage * critical_multiplier)
	
	return {
		"damage": final_damage,
		"is_critical": is_critical,
		"multiplier": critical_multiplier if is_critical else 1.0
	}

func save_state() -> Dictionary:
	return {
		"health": health,
		"max_health": max_health,
		"shield": shield,
		"max_shield": max_shield,
		"stamina": stamina,
		"max_stamina": max_stamina,
		"is_dead": is_dead
	}

func load_state(data: Dictionary):
	if data.has("health"):
		health = data.health
	if data.has("max_health"):
		max_health = data.max_health
	if data.has("shield"):
		shield = data.shield
	if data.has("max_shield"):
		max_shield = data.max_shield
	if data.has("stamina"):
		stamina = data.stamina
	if data.has("max_stamina"):
		max_stamina = data.max_stamina
	if data.has("is_dead") and data.is_dead:
		die()
