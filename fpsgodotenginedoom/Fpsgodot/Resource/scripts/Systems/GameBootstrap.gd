# res://Resource/scripts/Systems/GameBootstrap.gd
extends Node

func _ready():
	print("🎮 Iniciando juego...")
	
	# Crear y configurar GameCoordinator
	var coordinator = load("res://Resource/scripts/Systems/GameCoordinator.gd").new()
	coordinator.name = "GameCoordinator"
	coordinator.add_to_group("GameCoordinator")
	get_tree().root.add_child(coordinator)
	
	# Esperar inicialización
	await coordinator.systems_initialized
	
	print("🚀 Juego listo para empezar!")
