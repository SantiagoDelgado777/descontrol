extends Node

func _ready():
	# Usar call_deferred para ejecutar después de que todo esté cargado
	call_deferred("generar_spriteframes_basicos")

func generar_spriteframes_basicos():
	print("🎨 Generando SpriteFrames básicos...")
	
	var tipos = ["basic", "sniper", "tank", "rusher", "grenadier", 
				"medic", "stalker", "technician", "berserker", "commander", "fast"]
	
	var creados = 0
	var errores = 0
	
	for tipo in tipos:
		var result = generar_spriteframe_para_tipo(tipo)
		if result:
			creados += 1
		else:
			errores += 1
	
	print("🎉 Resumen:")
	print("   ✅ Creados: " + str(creados))
	print("   ❌ Errores: " + str(errores))
	
	if errores > 0:
		print("⚠️ Algunos archivos no se pudieron crear. Ejecuta Godot como administrador o crea las carpetas manualmente.")

func generar_spriteframe_para_tipo(tipo: String) -> bool:
	#print("   🔄 Procesando: " + tipo.upper())
	
	# Crear ruta
	var folder_path = "res://Resource/assets/enemies/" + tipo + "/"
	var file_path = folder_path + "sprite_frames.tres"
	
	# 1. Verificar si ya existe
	if ResourceLoader.exists(file_path):
		print("     📁 Ya existe, omitiendo...")
		return true
	
	# 2. Intentar crear directorio
	if not crear_directorio(folder_path):
		print("     ❌ No se pudo crear directorio para: " + tipo)
		return false
	
	# 3. Crear SpriteFrames básico
	var frames = crear_frames_basicos(tipo)
	
	# 4. Intentar guardar
	if guardar_frames(frames, file_path, tipo):
		print("     ✅ Generado: " + file_path)
		return true
	else:
		print("     ❌ Error guardando: " + tipo)
		return false

func crear_directorio(path: String) -> bool:
	# En tiempo de ejecución, no podemos crear directorios en res://
	# Solo podemos crear en user://
	
	# Verificar si el directorio ya existe en res://
	var dir = DirAccess.open("res://")
	if dir and dir.dir_exists(path.replace("res://", "")):
		return true
	
	print("     ⚠️ No se puede crear directorio en tiempo de ejecución: " + path)
	print("     ℹ️ Crea manualmente la carpeta: Resource/assets/enemies/" + path.get_file())
	
	return false

func crear_frames_basicos(tipo: String) -> SpriteFrames:
	var frames = SpriteFrames.new()
	
	# Animaciones básicas para todos
	var animaciones = ["idle", "walk", "attack", "hit", "dead"]
	
	for anim in animaciones:
		frames.add_animation(anim)
		frames.set_animation_speed(anim, 4.0)
		
		# Crear 4 frames de placeholder
		for i in range(4):
			var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
			
			# Color según tipo
			var color = Color.WHITE
			match tipo:
				"sniper": color = Color(0.3, 0.3, 1.0)      # Azul
				"tank": color = Color(0.5, 0.5, 0.5)        # Gris
				"rusher": color = Color(1.0, 0.3, 0.3)      # Rojo
				"grenadier": color = Color(1.0, 0.7, 0.2)   # Naranja
				"medic": color = Color(0.3, 1.0, 0.3)       # Verde
				"stalker": color = Color(0.2, 0.2, 0.2)     # Negro
				"technician": color = Color(0.3, 0.3, 1.0)  # Azul claro
				"berserker": color = Color(1.0, 0.2, 0.2)   # Rojo intenso
				"commander": color = Color(1.0, 1.0, 0.3)   # Amarillo
				"fast": color = Color(0.8, 1.0, 0.8)        # Verde claro
				"basic": color = Color(0.8, 0.8, 0.8)       # Gris claro
			
			# Variar ligeramente el color por frame
			var variacion = float(i) / 4.0 * 0.3
			color.r = clamp(color.r + variacion, 0.0, 1.0)
			color.g = clamp(color.g - variacion * 0.5, 0.0, 1.0)
			color.b = clamp(color.b + variacion * 0.2, 0.0, 1.0)
			
			# Ajustes por animación
			match anim:
				"dead": color = Color(0.1, 0.1, 0.1, 0.8)  # Oscuro para muerte
				"hit": color = Color(1.0, 1.0, 0.0, 0.9)   # Amarillo para golpe
				"attack": color = Color(1.0, 0.5, 0.5, 1.0) # Rojo claro para ataque
			
			img.fill(color)
			
			# Añadir borde para ver mejor
			for x in range(64):
				img.set_pixel(x, 0, Color.BLACK)
				img.set_pixel(x, 63, Color.BLACK)
			for y in range(64):
				img.set_pixel(0, y, Color.BLACK)
				img.set_pixel(63, y, Color.BLACK)
			
			var texture = ImageTexture.create_from_image(img)
			frames.add_frame(anim, texture)
	
	return frames

func guardar_frames(frames: SpriteFrames, path: String, tipo: String) -> bool:
	# En tiempo de ejecución no podemos guardar en res://
	# Podemos guardar en user:// como temporal
	
	var user_path = "user://" + tipo + "_sprite_frames.tres"
	
	# Guardar en user:// como backup
	var error = ResourceSaver.save(frames, user_path)
	if error == OK:
		print("     💾 Guardado temporal en: " + user_path)
		print("     ⚠️ Para guardar permanentemente, copia manualmente a: " + path)
		return true
	else:
		print("     ❌ Error al guardar: " + str(error))
		return false

# Función para crear manualmente desde el editor (ejecutar en modo editor)
func crear_desde_editor():
	if not Engine.is_editor_hint():
		print("❌ Esta función solo funciona en el editor de Godot")
		return
	
	print("🛠️ Creando desde editor...")
	
	var tipos = ["basic", "sniper", "tank", "rusher", "grenadier", 
				"medic", "stalker", "technician", "berserker", "commander", "fast"]
	
	for tipo in tipos:
		crear_desde_editor_para_tipo(tipo)
	
	print("✅ Todos creados desde editor!")

func crear_desde_editor_para_tipo(tipo: String):
	var path = "res://Resource/assets/enemies/" + tipo + "/sprite_frames.tres"
	
	# Crear directorio
	var dir = DirAccess.open("res://")
	dir.make_dir_recursive("Resource/assets/enemies/" + tipo)
	
	# Crear frames
	var frames = crear_frames_basicos(tipo)
	
	# Guardar
	ResourceSaver.save(frames, path)
	#print("✅ " + tipo.upper() + ": " + path)
