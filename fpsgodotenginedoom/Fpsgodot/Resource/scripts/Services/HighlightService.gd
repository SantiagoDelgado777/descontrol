# res://Resource/scripts/Services/HighlightService.gd
# 🔥 SIN class_name - Este script va como Autoload

extends Node

# Señales para comunicación desacoplada
signal highlight_requested(object: Node, enabled: bool, highlight_type: int)
signal highlight_changed(object: Node, is_highlighted: bool)

# Estado interno
var _active_highlights: Dictionary = {}  # objeto -> info

# Colores predefinidos (ahora como constantes, no enum de class)
const HIGHLIGHT_TYPE_DEFAULT = 0
const HIGHLIGHT_TYPE_ENEMY = 1
const HIGHLIGHT_TYPE_PICKUP = 2
const HIGHLIGHT_TYPE_SHOP = 3
const HIGHLIGHT_TYPE_INTERACTIVE = 4

# Configuración
var highlight_intensity: float = 1.5
var highlight_grow_amount: float = 0.03

func _ready():
	print("✅ HighlightService inicializado como Autoload")


func request_highlight(object: Node, enabled: bool, highlight_type: int = HIGHLIGHT_TYPE_DEFAULT) -> bool:
	if not is_instance_valid(object):
		return false
	
	var highlight_component = _find_highlight_component(object)
	
	if not highlight_component and enabled:
		highlight_component = _auto_add_highlight_component(object)
	
	if highlight_component:
		highlight_component.set_highlight(enabled, highlight_type)
		
		if enabled:
			_active_highlights[object] = {"type": highlight_type, "component": highlight_component}
		else:
			# 🔥 FORZAR LIMPIEZA cuando se desactiava
			if object in _active_highlights:
				_active_highlights.erase(object)
			
			# Asegurar que el outline se oculta inmediatamente
			if highlight_component.has_method("_disable_outline"):
				highlight_component._disable_outline()
		
		highlight_changed.emit(object, enabled)
		return true
	
	return false

func _find_highlight_component(node: Node) -> Node:
	# Buscar en el nodo
	var comp = node.get_node_or_null("HighlightComponent")
	if comp:
		return comp
	
	# Buscar en hijos
	for child in node.get_children():
		comp = _find_highlight_component(child)
		if comp:
			return comp
	
	return null

func _auto_add_highlight_component(node: Node) -> Node:
	# Auto-agregar componente si el nodo es compatible
	var comp = load("res://Resource/scripts/Components/HighlightComponent.gd").new()
	comp.name = "HighlightComponent"
	node.add_child(comp)
	print("🔧 Auto-agregado HighlightComponent a: ", node.name)
	return comp

# Limpiar todos los highlights
func clear_all_highlights() -> void:
	for object in _active_highlights.keys():
		if is_instance_valid(object):
			request_highlight(object, false)
	_active_highlights.clear()

# Obtener objeto actualmente highlightado por tipo
func get_highlighted_objects(highlight_type: int = -1) -> Array:
	var result = []
	for object in _active_highlights.keys():
		if is_instance_valid(object):
			if highlight_type == -1 or _active_highlights[object]["type"] == highlight_type:
				result.append(object)
	return result
