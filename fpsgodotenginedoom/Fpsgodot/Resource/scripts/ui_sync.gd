extends Node

class_name UISync

# Referencias
var guics16: CanvasLayer

func initialize(ui_ref: CanvasLayer):
	self.guics16 = ui_ref

func update_health(value: int):
	var label = guics16.find_child("HealthLabel", true, false)
	if label: label.text = str(value)

func update_shield(value: int):
	var label = guics16.find_child("ShieldLabel", true, false)
	if label: label.text = str(value)

func update_ammo(current: int, max_ammo: int):
	var label = guics16.find_child("AmmoLabel", true, false)
	if label: label.text = str(current) + " / " + str(max_ammo)
