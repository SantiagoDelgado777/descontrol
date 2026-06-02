# res://Resource/scripts/Interfaces/IHighlightable.gd
extends Resource
class_name IHighlightable

# Interfaz que cualquier objeto highlightable debe implementar
# Esto permite que el sistema funcione con cualquier nodo (3D o 2D)

func set_highlight_enabled(enabled: bool, highlight_type: String = "default") -> void:
	"""Activa/desactiva el highlight en el objeto"""
	push_error("IHighlightable: set_highlight_enabled debe ser implementado")
