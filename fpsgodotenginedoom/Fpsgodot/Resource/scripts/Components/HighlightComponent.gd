# res://Resource/scripts/Components/HighlightComponent.gd
extends Node
class_name HighlightComponent

const HIGHLIGHT_COLORS = {
	0: Color(1, 1, 0, 0.8),
	1: Color(1, 0, 0, 0.8),
	2: Color(0, 1, 0, 0.8),
	3: Color(0, 0.8, 0, 0.8),
	4: Color(0, 0.5, 1, 0.8)
}

const DAMAGE_FLASH_DURATION: float = 0.2  # Flash de daño de 0.2 segundos

var _original_modulate: Color = Color.WHITE
var _target_node: Node = null
var _damage_tween: Tween = null

func _ready():
	_target_node = _find_target_node(get_parent())
	
	if _target_node:
		print("✅ HighlightComponent: Nodo objetivo encontrado - ", _target_node.name, " (", _target_node.get_class(), ")")
		_original_modulate = _target_node.modulate if _target_node.has_method("get_modulate") else Color.WHITE
	else:
		print("⚠️ HighlightComponent: No se encontró AnimatedSprite3D/Sprite3D en: ", get_parent().name)

func _find_target_node(node: Node) -> Node:
	if node is AnimatedSprite3D or node is Sprite3D:
		return node
	
	for child in node.get_children():
		if child is AnimatedSprite3D or child is Sprite3D:
			return child
		if child.get_child_count() > 0:
			var found = _find_target_node(child)
			if found:
				return found
	
	return null


func flash_damage() -> void:
	if not _target_node or not _target_node.has_method("set_modulate"):
		print("⚠️ No se puede hacer flash de daño - target node no disponible")
		return
	
	# 🔥 MATAR TWEEN ANTERIOR SI EXISTE
	if _damage_tween and _damage_tween.is_valid():
		_damage_tween.kill()
		_damage_tween = null
	
	# Guardar modulate original si no está guardado
	if _original_modulate == Color.WHITE:
		_original_modulate = _target_node.modulate
	
	# Flash rojo
	_target_node.modulate = Color(1, 0.2, 0.2, 1)
	
	_damage_tween = create_tween()
	_damage_tween.tween_property(_target_node, "modulate", _original_modulate, DAMAGE_FLASH_DURATION)
	_damage_tween.finished.connect(_on_damage_flash_finished, CONNECT_ONE_SHOT)
	print("💥 Flash de daño en ", get_parent().name)


func _on_damage_flash_finished() -> void:
	if _target_node and _target_node.has_method("set_modulate"):
		_target_node.modulate = _original_modulate
	_damage_tween = null


func cleanup() -> void:
	if _damage_tween:
		_damage_tween.kill()
		_damage_tween = null

func test_damage_flash() -> void:
	print("🧪 Probando flash de daño en: ", get_parent().name)
	flash_damage()
