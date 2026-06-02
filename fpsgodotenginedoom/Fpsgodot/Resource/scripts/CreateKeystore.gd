# CreateKeystore.gd (versión para nodo)
extends Node

func _ready():
	print("🔧 Configurando keystore...")
	setup_keystore()
	queue_free()  # Se elimina automáticamente después de usar

func setup_keystore():
	var keystore_config = {
		"export/android/keystore/release": "user://android_debug.keystore",
		"export/android/keystore/release_password": "android",
		"export/android/keystore/release_user": "androiddebugkey",
		"export/android/keystore/release_password_user": "android"
	}
	
	for key in keystore_config:
		ProjectSettings.set_setting(key, keystore_config[key])
	
	ProjectSettings.save()
	print("✅ Keystore configurado!")
	print("Ahora ve a: Editor → Configuración del Editor → Exportación → Android")
	print("y VERIFICA que los campos estén llenos")
