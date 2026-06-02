# ui_event_bus.gd - Autoload (Singleton)
extends Node

# Señales para comunicación entre componentes UI
signal item_detected(item_id: int, position: Vector2, can_pickup: bool)
signal item_lost()
signal item_picked_up(item_id: int)

signal weapon_changed(weapon_data: Dictionary)
signal stats_updated(stat_type: String, value: int)
signal damage_received(amount: int, source: Node)
signal healing_received(amount: int)

# Señales para UI global
signal ui_component_ready(component_name: String, component_ref: Node)
signal ui_theme_changed(theme: String)

signal stamina_used(amount: float)
signal stamina_regenerated(amount: float)
signal ui_sound_requested(sound_name: String)
signal weapon_fired(weapon_data: Dictionary)
signal reload_started(weapon_data: Dictionary)
signal reload_finished(weapon_data: Dictionary)


# Métodos para emitir señales de forma segura
func emit_item_detected(item_id: int, position: Vector2, can_pickup: bool):
	item_detected.emit(item_id, position, can_pickup)

func emit_item_lost():
	item_lost.emit()

func emit_weapon_changed(weapon_data: Dictionary):
	weapon_changed.emit(weapon_data)
