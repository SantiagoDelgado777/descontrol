extends Node3D

@export var door_nodes: Array[Node3D]
@onready var enemy_container := $Enemy
var enemies: Array = []

func _ready():
	for child in enemy_container.get_children():
		if child.has_method("TakeDamage"):
			enemies.append(child)

func _process(_delta):
	# Verifica si todos los enemigos murieron
	enemies = enemies.filter(func(e): return is_instance_valid(e) and !e.died)
	if enemies.is_empty():
		open_doors()

func open_doors():
	for door in door_nodes:
		if door.has_method("open"):
			door.open()
