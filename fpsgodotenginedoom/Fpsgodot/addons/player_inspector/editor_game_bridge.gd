# res://addons/player_inspector/editor_game_bridge.gd
@tool
extends Node

# Puente entre editor y juego
signal property_changed(property_name, value)

var editor_plugin_ref = null
var is_in_game = false

func _ready():
	is_in_game = not Engine.is_editor_hint()
	
	if is_in_game:
		print("🎮 EditorGameBridge inicializado en JUEGO")
	else:
		print("🔧 EditorGameBridge inicializado en EDITOR")

func set_editor_plugin(plugin):
	editor_plugin_ref = plugin

func send_to_game(property_name: String, value):
	if is_in_game:
		# Estamos en el juego, aplicar directamente
		_apply_to_player(property_name, value)
	else:
		# Estamos en el editor, buscar el juego en ejecución
		_send_to_running_game(property_name, value)

func _apply_to_player(property_name: String, value):
	var player = _find_player_in_scene()
	if player and player.has(property_name):
		player.set(property_name, value)
		print("✅ Aplicado en juego: " + property_name + " = " + str(value))
		
		# Emitir señal para UI
		property_changed.emit(property_name, value)

func _send_to_running_game(property_name: String, value):
	# En el editor, no podemos comunicarnos directamente con el juego en ejecución
	# Godot no permite comunicación entre editor y juego en tiempo real
	print("⚠️ Para aplicar cambios en tiempo real:")
	print("   1. Modifica los valores en el editor")
	print("   2. Presiona F5 para reiniciar el juego")
	print("   3. Los nuevos valores se aplicarán automáticamente")

func _find_player_in_scene() -> Node:
	# Verificar si tenemos un árbol de escena
	if not has_node("/root"):
		return null
	
	# Buscar el jugador en la escena actual
	var scene_root = get_tree().root if get_tree() else null
	if not scene_root:
		return null
	
	return _find_player_recursive(scene_root)

func _find_player_recursive(node: Node) -> Node:
	# Buscar jugador por script
	if node.get_script():
		var script_path = node.get_script().resource_path
		if script_path == "res://Resource/scenes/play.gd":
			return node
	
	for child in node.get_children():
		var result = _find_player_recursive(child)
		if result:
			return result
	
	return null
