extends Node3D

@onready var meleeplay = $AnimationMelee
@onready var hitbox = $"../HitBox"
@onready var weapon_mesh = $MeshInstance3D2

const hit = preload("res://Resource/scenes/hit.tscn")
const blood = preload("res://Resource/scenes/blood.tscn")

var can_attack = true
var attack_in_progress = false

func _ready():
	weapon_mesh.visible = false
	meleeplay.connect("animation_finished", _on_melee_animation_finished)

func _input(event):
	if event.is_action_pressed("Melee") and can_attack:
		start_melee_attack()

func start_melee_attack():
	can_attack = false
	attack_in_progress = true
	weapon_mesh.visible = true
	
	if not meleeplay.is_playing():
		meleeplay.play("attackmelee")
	
	# Esperar un momento específico de la animación para detectar colisión
	await get_tree().create_timer(0.2).timeout # Ajusta este tiempo según tu animación
	
	if attack_in_progress: # Solo verificar si aún estamos atacando
		check_hitbox_collision()

func check_hitbox_collision():
	if hitbox.is_colliding():
		var collider = hitbox.get_collider()
		var collision_point = hitbox.get_collision_point()
		var collision_normal = hitbox.get_collision_normal()
		
		if collider and collider.is_in_group("Enemy"):
			collider.TakeDamage(10)
			spawn_effect(blood, collision_point)
		else:
			spawn_effect(hit, collision_point)

func spawn_effect(effect_scene, position):
	var eff = effect_scene.instantiate()
	get_parent().add_child(eff)
	eff.global_position = position
	# Opcional: hacer que el efecto se auto-destruya después de un tiempo
	eff.add_to_group("temp_effects")

func _on_melee_animation_finished(anim_name):
	if anim_name == "attackmelee":
		attack_in_progress = false
		weapon_mesh.visible = false
		can_attack = true

# Limpiar efectos temporales si es necesario
func _exit_tree():
	for eff in get_tree().get_nodes_in_group("temp_effects"):
		eff.queue_free()
