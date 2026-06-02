extends Panel

signal confirmed
signal canceled

func _ready():
	hide()

func setup(current_weapon: String, new_weapon: String, slot_index: int):
	print("🔁 Confirmar reemplazo: ", current_weapon, " -> ", new_weapon, " en slot ", slot_index + 1)
	
	# Por ahora, confirmar automáticamente
	await get_tree().create_timer(0.1).timeout
	confirmed.emit()

func _input(event):
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			canceled.emit()
