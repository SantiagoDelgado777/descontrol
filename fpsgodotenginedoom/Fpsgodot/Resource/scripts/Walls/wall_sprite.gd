extends Node3D

@onready var hitbox = get_parent()
@onready var hitbox_owner = get_parent().get_owner()
@onready var wall = preload("res://Resource/assets/Walls/wall.tscn")

# Variables para almacenar la posición y rotación
var target_position: Vector3
var target_rotation: Vector3

func _ready():
	# No usar set_as_toplevel para Node3D
	# En su lugar, actualizamos manualmente la posición
	pass

func _input(event):
	if Input.is_action_just_pressed("Fire"):  # "Fire" debería ser "fire" si es el nombre de la acción
		var w = wall.instantiate()
		w.global_transform = global_transform
		get_tree().get_root().add_child(w)
		queue_free()

func _process(delta):
	# Actualizar posición y rotación basado en el hitbox
	if hitbox and hitbox.has_method("get_collision_point"):
		global_position = hitbox.get_collision_point()
	
	if hitbox_owner:
		rotation = hitbox_owner.rotation
