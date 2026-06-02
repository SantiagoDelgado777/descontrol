extends Node

func _ready():
	print("✅ AutoSaveManager inicializado")

func _notification(what):
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			print("🚪 Cerrando aplicación - Guardando automáticamente...")
			save_on_exit()

func save_on_exit():
	if SaveSystem:
		SaveSystem.quick_save()
		print("💾 Partida guardada automáticamente")
