# Script para el marcador de enemigos (adjuntar a TextureRect)
extends TextureRect

var enemy_id: int = 0

func _ready():
	# Configurar apariencia del marcador
	texture = preload("res://Resource/assets/uimap/circle.png")  # Textura circular simple
	#expand = true
	modulate = Color.RED
	size = Vector2(8, 8)
