# res://Resource/scripts/Base/BaseHighlightable.gd
extends Node
class_name BaseHighlightable

# Clase base para objetos que pueden ser highlightados
# Cualquier nodo puede heredar de esta o usar el componente

@export var highlight_enabled: bool = true
@export var default_highlight_type: HighlightComponent.HighlightType = HighlightComponent.HighlightType.DEFAULT

var _highlight_component: HighlightComponent = null

func _ready():
	_setup_highlight_component()

func _setup_highlight_component() -> void:
	# Buscar o crear componente de highlight
	_highlight_component = get_node_or_null("HighlightComponent")
	
	if not _highlight_component and highlight_enabled:
		_highlight_component = HighlightComponent.new()
		_highlight_component.name = "HighlightComponent"
		add_child(_highlight_component)

func set_highlight(enabled: bool, highlight_type: int = -1) -> void:
	if not _highlight_component:
		return
	
	var final_type = default_highlight_type if highlight_type == -1 else highlight_type
	_highlight_component.set_highlight(enabled, final_type)

func get_highlight_component() -> HighlightComponent:
	return _highlight_component
