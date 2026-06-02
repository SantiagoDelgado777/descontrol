# InventoryTooltipSystem.gd
extends Node
class_name InventoryTooltipSystem

var inventory_manager: InventoryManager
var tooltip_panel: Panel

func initialize(manager: InventoryManager):
	inventory_manager = manager
	print("💬 InventoryTooltipSystem inicializado")

func show_tooltip(item_data: Dictionary, position: Vector2):
	if not inventory_manager.inventory_ui:
		return
	
	inventory_manager.inventory_ui.show_item_details(item_data, position)

func hide_tooltip():
	if inventory_manager.inventory_ui:
		inventory_manager.inventory_ui.hide_item_details()

func get_item_description(item_data: Dictionary) -> String:
	var description = item_data.get("description", "")
	
	match item_data.get("type"):
		"weapon":
			var damage = item_data.get("damage", 0)
			var fire_rate = item_data.get("fire_rate", 0.3)
			var ammo = item_data.get("max_ammo", 0)
			description += "\n\n📊 Estadísticas:"
			description += "\n   • Daño: %d" % damage
			description += "\n   • Cadencia: %.1f" % fire_rate
			description += "\n   • Cargador: %d" % ammo
		
		"consumable":
			var heal = item_data.get("heal_amount", 0)
			var shield = item_data.get("shield_amount", 0)
			if heal > 0:
				description += "\n\n❤️ Cura: %d HP" % heal
			if shield > 0:
				description += "\n\n🛡️ Escudo: +%d" % shield
	
	return description
