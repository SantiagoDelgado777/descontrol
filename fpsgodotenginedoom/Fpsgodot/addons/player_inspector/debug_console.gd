# =============================================================================
# debug_console.gd - Consola de Desarrollo Tipo Minecraft/Doom
# Versión optimizada con búsqueda dinámica de referencias
# =============================================================================

extends CanvasLayer

# ===== SEÑALES =====
signal console_toggled(visible: bool)

# ===== VARIABLES PRINCIPALES =====
var is_open: bool = false
var command_history: Array[String] = []
var history_index: int = -1
var command_buffer: String = ""

# ===== REFERENCIAS A SISTEMAS (CACHÉ PARA OPTIMIZAR) =====
var _player_cache: Node = null
var _object_spawner_cache: Node = null
var _wave_manager_cache: Node = null
var _enemy_spawner_cache: Node = null
var _pause_manager_cache: Node = null
var _cache_timer: float = 0.0
const CACHE_REFRESH_INTERVAL: float = 2.0

# ===== REFERENCIAS UI =====
var panel: ColorRect = null
var output: RichTextLabel = null
var input_line: LineEdit = null
var submit_button: Button = null

# ===== COMANDOS REGISTRADOS =====
var commands: Dictionary = {}

# ===== CONSTANTES =====
const MAX_HISTORY: int = 50
const MAX_OUTPUT_LINES: int = 500
const MAX_COMMAND_LENGTH: int = 200

# =============================================================================
# 🚀 INICIALIZACIÓN
# =============================================================================

func _ready() -> void:
	name = "DebugConsole"
	add_to_group("DebugConsole")
	
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process_input(true)
	
	_create_ui()
	_find_pause_manager()
	_register_commands()
	
	print("🎮 Consola de desarrollo inicializada")
	print("   📍 Capa: ", layer)

func _create_ui() -> void:
	"""Crea la UI de la consola"""
	panel = ColorRect.new()
	panel.name = "ConsolePanel"
	panel.color = Color(0, 0, 0, 0.95)
	panel.visible = false
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	add_child(panel)
	
	var margin := MarginContainer.new()
	margin.name = "MarginContainer"
	margin.anchor_right = 1.0
	margin.anchor_bottom = 1.0
	margin.offset_left = 50
	margin.offset_top = 80
	margin.offset_right = -50
	margin.offset_bottom = -80
	panel.add_child(margin)
	
	var vbox := VBoxContainer.new()
	vbox.name = "VBoxContainer"
	vbox.anchor_right = 1.0
	vbox.anchor_bottom = 1.0
	margin.add_child(vbox)
	
	output = RichTextLabel.new()
	output.name = "Output"
	output.size_flags_vertical = Control.SIZE_EXPAND
	output.custom_minimum_size.y = 250
	output.bbcode_enabled = true
	output.scroll_following = true
	output.add_theme_color_override("default_color", Color(0.8, 0.8, 0.8))
	output.add_theme_font_size_override("normal_font_size", 14)
	vbox.add_child(output)
	
	vbox.add_child(HSeparator.new())
	
	var hbox := HBoxContainer.new()
	hbox.name = "HBoxContainer"
	hbox.size_flags_horizontal = Control.SIZE_EXPAND
	vbox.add_child(hbox)
	
	var prompt := Label.new()
	prompt.text = "> "
	prompt.add_theme_color_override("font_color", Color(0.3, 0.8, 0.3))
	prompt.add_theme_font_size_override("font_size", 16)
	hbox.add_child(prompt)
	
	input_line = LineEdit.new()
	input_line.name = "InputLine"
	input_line.placeholder_text = "Escribe un comando... (TAB para autocompletar)"
	input_line.size_flags_horizontal = Control.SIZE_EXPAND
	input_line.add_theme_font_size_override("font_size", 16)
	input_line.text_submitted.connect(_on_command_submitted)
	hbox.add_child(input_line)
	
	submit_button = Button.new()
	submit_button.name = "SubmitButton"
	submit_button.text = "Enviar"
	submit_button.add_theme_color_override("font_color", Color(0.2, 0.8, 0.2))
	submit_button.pressed.connect(_on_submit_pressed)
	hbox.add_child(submit_button)
	
	print("✅ UI de consola creada")

# =============================================================================
# 🔄 MÉTODOS DE BÚSQUEDA DINÁMICA (CON CACHÉ)
# =============================================================================

func _process(delta: float) -> void:
	"""Actualiza la caché de referencias periódicamente"""
	_cache_timer -= delta
	if _cache_timer <= 0.0:
		_cache_timer = CACHE_REFRESH_INTERVAL
		_refresh_reference_cache()

func _refresh_reference_cache() -> void:
	"""Actualiza la caché de referencias a sistemas"""
	var players: Array = get_tree().get_nodes_in_group("Player")
	_player_cache = players[0] if not players.is_empty() else null
	
	var spawners: Array = get_tree().get_nodes_in_group("ObjectSpawner")
	_object_spawner_cache = spawners[0] if not spawners.is_empty() else null
	
	var waves: Array = get_tree().get_nodes_in_group("WaveManager")
	_wave_manager_cache = waves[0] if not waves.is_empty() else null
	
	var enemy_spawners: Array = get_tree().get_nodes_in_group("EnemySpawner")
	if enemy_spawners.is_empty() and _wave_manager_cache and _wave_manager_cache.has_method("get_enemy_spawner"):
		_enemy_spawner_cache = _wave_manager_cache.get_enemy_spawner()
	else:
		_enemy_spawner_cache = enemy_spawners[0] if not enemy_spawners.is_empty() else null

func _get_player() -> Node:
	"""Obtiene el jugador (con caché)"""
	if not is_instance_valid(_player_cache):
		_refresh_reference_cache()
	return _player_cache

func _get_enemy_spawner() -> Node:
	"""Obtiene el EnemySpawner (con caché)"""
	if not is_instance_valid(_enemy_spawner_cache):
		_refresh_reference_cache()
	return _enemy_spawner_cache

func _get_wave_manager() -> Node:
	"""Obtiene el WaveManager (con caché)"""
	if not is_instance_valid(_wave_manager_cache):
		_refresh_reference_cache()
	return _wave_manager_cache

func _find_pause_manager() -> void:
	"""Busca el PauseManager en el árbol"""
	var managers: Array = get_tree().get_nodes_in_group("PauseManager")
	if not managers.is_empty():
		_pause_manager_cache = managers[0]
		print("   ✅ PauseManager encontrado")
		return
	
	_pause_manager_cache = get_tree().root.get_node_or_null("PauseManager")
	if _pause_manager_cache:
		print("   ✅ PauseManager encontrado en root")
		return
	
	var level_manager: Node = get_tree().get_first_node_in_group("LevelManager")
	if level_manager:
		_pause_manager_cache = level_manager.get_node_or_null("PauseManager")
		if _pause_manager_cache:
			print("   ✅ PauseManager encontrado en LevelManager")
			return
	
	print("   ⚠️ PauseManager no encontrado - Se usará pausa manual")

# =============================================================================
# 🎮 TOGGLE CONSOLA
# =============================================================================

func toggle_console() -> void:
	is_open = !is_open
	
	if not panel:
		return
	
	panel.visible = is_open
	
	if is_open:
		print("🎮 Consola ABIERTA")
		_pause_game()
		panel.show()
		_force_console_on_top()
		
		if input_line:
			input_line.grab_focus()
			input_line.text = command_buffer
			input_line.caret_column = command_buffer.length()
		
		if output and output.text.is_empty():
			_show_welcome()
	else:
		print("🎮 Consola CERRADA")
		
		if input_line:
			command_buffer = input_line.text
		
		_resume_game()
		panel.hide()
		
		if input_line:
			input_line.release_focus()
	
	console_toggled.emit(is_open)

func _pause_game() -> void:
	"""Pausa el juego usando PauseManager o fallback"""
	if _pause_manager_cache and _pause_manager_cache.has_method("pause_game"):
		_pause_manager_cache.pause_game()
	else:
		get_tree().paused = true
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _resume_game() -> void:
	"""Reanuda el juego usando PauseManager o fallback"""
	if _pause_manager_cache and _pause_manager_cache.has_method("resume_game"):
		_pause_manager_cache.resume_game()
	else:
		get_tree().paused = false
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _force_console_on_top() -> void:
	"""Fuerza la consola al frente"""
	layer = 128
	if panel:
		panel.show()
		for child in panel.get_children():
			if child is Control:
				child.show()

func _show_welcome() -> void:
	if not output:
		return
	
	var welcome_text: String = """
[color=cyan]═══════════════════════════════════════════════════════════[/color]
[color=gold]🎮 CONSOLA DE DESARROLLO - JUEGO PAUSADO[/color]
[color=cyan]═══════════════════════════════════════════════════════════[/color]

[color=yellow]💡 COMANDOS BÁSICOS:[/color]
  [color=white]help[/color]         - Muestra ayuda
  [color=white]spawn basic[/color]  - Spawnea un enemigo básico
  [color=white]heal[/color]         - Te cura (+100 HP)
  [color=white]wave start[/color]   - Inicia la siguiente oleada
  [color=white]god[/color]          - Activa/desactiva modo Dios

[color=yellow]💡 TIPS:[/color]
  • Presiona [color=white]F1[/color] para abrir/cerrar
  • Usa [color=white]↑[/color] y [color=white]↓[/color] para historial
  • Presiona [color=white]TAB[/color] para autocompletar

[color=red]⚠️ EL JUEGO ESTÁ PAUSADO[/color]

[color=cyan]═══════════════════════════════════════════════════════════[/color]
[color=green]✅ Escribe "help" para ver todos los comandos[/color]
[color=cyan]═══════════════════════════════════════════════════════════[/color]
"""
	output.text = welcome_text

# =============================================================================
# ⌨️ MANEJO DE INPUT
# =============================================================================

func _input(event: InputEvent) -> void:
	if not is_open:
		return
	
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_F1, KEY_ESCAPE:
				toggle_console()
				get_viewport().set_input_as_handled()
			KEY_TAB:
				if input_line and input_line.has_focus():
					_handle_autocomplete()
					get_viewport().set_input_as_handled()
			KEY_UP:
				if input_line and input_line.has_focus():
					_navigate_history(-1)
					get_viewport().set_input_as_handled()
			KEY_DOWN:
				if input_line and input_line.has_focus():
					_navigate_history(1)
					get_viewport().set_input_as_handled()

# =============================================================================
# 🔄 AUTOCOMPLETADO E HISTORIAL
# =============================================================================

func _handle_autocomplete() -> void:
	if not input_line:
		return
	
	var text: String = input_line.text.strip_edges()
	if text.is_empty():
		return
	
	var partial: String = text.split(" ", true, 1)[0]
	var matches: Array[String] = []
	
	for cmd: String in commands.keys():
		if cmd.begins_with(partial):
			matches.append(cmd)
	
	if matches.is_empty():
		return
	
	matches.sort()
	
	if matches.size() == 1:
		input_line.text = matches[0] + " "
		input_line.caret_column = input_line.text.length()
	else:
		var options: String = " → ".join(Array(matches))
		_add_output("[color=yellow]Opciones:[/color] " + options)

func _navigate_history(direction: int) -> void:
	if not input_line or command_history.is_empty():
		return
	
	history_index += direction
	history_index = clamp(history_index, -1, command_history.size() - 1)
	
	input_line.text = command_buffer if history_index == -1 else command_history[history_index]
	input_line.caret_column = input_line.text.length()

# =============================================================================
# 📝 PROCESAMIENTO DE COMANDOS
# =============================================================================

func _on_command_submitted(raw_command: String) -> void:
	var command: String = raw_command.strip_edges()
	if command.is_empty() or command.length() > MAX_COMMAND_LENGTH:
		return
	
	command_history.append(command)
	if command_history.size() > MAX_HISTORY:
		command_history.pop_front()
	history_index = -1
	command_buffer = ""
	
	_add_output("[color=white]> " + command + "[/color]")
	# 🔥 CORREGIDO: Usar await
	await _execute_command(command)
	
	if input_line:
		input_line.clear()
	
	await get_tree().process_frame
	if input_line:
		input_line.grab_focus()

func _execute_command(full_command: String) -> void:
	var cmd_string: String = full_command
	if cmd_string.begins_with("/"):
		cmd_string = cmd_string.substr(1)
	
	var parts: PackedStringArray = cmd_string.split(" ", false)
	var cmd: String = parts[0].to_lower()
	var args: Array = parts.slice(1) if parts.size() > 1 else []
	
	if not commands.has(cmd):
		_add_output("[color=red]❌ Comando desconocido: '" + cmd + "'[/color]")
		_add_output("[color=yellow]   💡 Escribe 'help' para ver comandos[/color]")
		return
	
	# 🔥 CORREGIDO: Usar await para funciones asíncronas
	var result: Variant = await commands[cmd].call(args)
	if result != null and result != "":
		_add_output("[color=green]✅ " + str(result) + "[/color]")

func _add_output(text: String) -> void:
	if not output:
		return
	
	output.text += text + "\n"
	
	var lines: PackedStringArray = output.text.split("\n")
	if lines.size() > MAX_OUTPUT_LINES:
		var limited_lines: PackedStringArray = lines.slice(-MAX_OUTPUT_LINES)
		output.text = "\n".join(Array(limited_lines)) + "\n"
	
	await get_tree().process_frame
	var scrollbar: ScrollBar = output.get_v_scroll_bar()
	if scrollbar:
		scrollbar.value = scrollbar.max_value

func _on_submit_pressed() -> void:
	if input_line:
		_on_command_submitted(input_line.text)

# =============================================================================
# 📋 REGISTRO DE COMANDOS
# =============================================================================

func _register_commands() -> void:
	commands = {
		"help": _cmd_help,
		"clear": _cmd_clear,
		"cls": _cmd_clear,
		"exit": _cmd_exit,
		"player": _cmd_player,
		"pos": _cmd_pos,
		"heal": _cmd_heal,
		"god": _cmd_god,
		"spawn": _cmd_spawn,
		"spawn_types": _cmd_spawn_types,
		"kill_all": _cmd_kill_all,
		"wave": _cmd_wave,
		"money": _cmd_money,
		"ammo": _cmd_ammo,
	}
	print("   📋 ", commands.size(), " comandos registrados")

# =============================================================================
# 📋 IMPLEMENTACIÓN DE COMANDOS
# =============================================================================

func _cmd_help(_args: Array) -> String:
	_add_output("""
[color=cyan]═══════════════════════════════════════════════════════════[/color]
[color=gold]📋 COMANDOS DISPONIBLES[/color]
[color=cyan]═══════════════════════════════════════════════════════════[/color]

[color=yellow]🛠️ BÁSICOS:[/color]       help, clear, cls, exit
[color=yellow]👤 JUGADOR:[/color]       player, pos, heal, god, money, ammo
[color=yellow]👾 ENEMIGOS:[/color]      spawn, spawn_types, kill_all
[color=yellow]🌊 OLEADAS:[/color]       wave start, wave stop, wave info

[color=cyan]═══════════════════════════════════════════════════════════[/color]
[color=yellow]💡 Usa 'help <comando>' para más detalles[/color]
[color=cyan]═══════════════════════════════════════════════════════════[/color]
""")
	return "Ayuda mostrada"

func _cmd_clear(_args: Array) -> String:
	if output:
		output.text = ""
	return "Consola limpiada"

func _cmd_exit(_args: Array) -> String:
	toggle_console()
	return "Consola cerrada"

func _cmd_player(_args: Array) -> String:
	var p: Node = _get_player()
	if not p:
		return "Jugador no encontrado"
	
	var health: Variant = p.get_health() if p.has_method("get_health") else "?"
	var money: Variant = p.get_money() if p.has_method("get_money") else 0
	return "Jugador: %s | Salud: %s | Dinero: $%s" % [p.name, str(health), str(money)]

func _cmd_pos(_args: Array) -> String:
	var p: Node = _get_player()
	if not p:
		return "Jugador no encontrado"
	
	var pos: Vector3 = p.global_position
	return "Posición: X=%d Y=%d Z=%d" % [int(pos.x), int(pos.y), int(pos.z)]

func _cmd_heal(args: Array) -> String:
	var p: Node = _get_player()
	if not p or not p.has_method("heal"):
		return "No se puede curar"
	
	var amount: int = int(args[0]) if args.size() > 0 else 100
	amount = max(1, amount)
	p.heal(amount)
	return "Curado +%d HP" % amount

func _cmd_god(_args: Array) -> String:
	var p: Node = _get_player()
	if not p:
		return "Jugador no encontrado"
	
	if "god_mode" in p:
		p.god_mode = not p.god_mode
		
		# ACTIVAR/DESACTIVAR VUELO
		var movement: Node = p.get_node_or_null("MovementController")
		if movement and movement.has_method("set_flying"):
			movement.set_flying(p.god_mode)
		
		if p.god_mode:
			return "Modo Dios: ACTIVADO ✅ (VUELO ACTIVADO)"
		else:
			return "Modo Dios: DESACTIVADO ❌"
	
	return "Modo Dios no disponible"

func _cmd_money(args: Array) -> String:
	var p: Node = _get_player()
	if not p or not p.has_method("add_money"):
		return "No se puede añadir dinero"
	
	var amount: int = int(args[0]) if args.size() > 0 else 1000
	amount = max(1, amount)
	p.add_money(amount, "console")
	return "💰 +$%d" % amount

func _cmd_ammo(_args: Array) -> String:
	var p: Node = _get_player()
	if not p:
		return "Jugador no encontrado"
	
	var wm: Node = p.get_node_or_null("WeaponManager")
	if wm and wm.has_method("give_max_ammo"):
		wm.give_max_ammo()
		return "🔫 Munición máxima"
	return "No se pudo dar munición"

func _cmd_spawn(args: Array) -> String:
	if args.is_empty():
		return "Uso: spawn <tipo> [cantidad] | spawn_types para ver tipos"
	
	var spawner: Node = _get_enemy_spawner()
	if not spawner:
		return "EnemySpawner no encontrado"
	
	var enemy_type: String = str(args[0]).to_lower()
	var cantidad: int = int(args[1]) if args.size() > 1 else 1
	cantidad = clamp(cantidad, 1, 50)
	
	var type_map: Dictionary = {
		"basic": "basic", "tank": "tank", "sniper": "sniper",
		"fast": "fast", "rusher": "rusher", "berserker": "berserker",
		"grenadier": "grenadier", "medic": "medic", "stalker": "stalker",
		"technician": "technician", "commander": "commander"
	}
	
	var spawn_type: String = type_map.get(enemy_type, "")
	if spawn_type.is_empty():
		return "Tipo desconocido. Usa 'spawn_types'"
	
	# Si es solo 1 enemigo, no usar await
	if cantidad == 1:
		if spawner.has_method("spawn_single_enemy"):
			spawner.spawn_single_enemy(spawn_type)
		elif spawner.has_method("spawn_enemy"):
			var original_mode = spawner.spawn_mode
			var original_specific = spawner.specific_enemy_type
			spawner.spawn_mode = spawner.SpawnMode.SPECIFIC
			spawner.specific_enemy_type = spawn_type
			spawner.spawn_enemy()
			spawner.spawn_mode = original_mode
			spawner.specific_enemy_type = original_specific
	else:
		# Para múltiples enemigos, usar el bucle con await
		for i in range(cantidad):
			if spawner.has_method("spawn_single_enemy"):
				spawner.spawn_single_enemy(spawn_type)
			elif spawner.has_method("spawn_enemy"):
				var original_mode = spawner.spawn_mode
				var original_specific = spawner.specific_enemy_type
				spawner.spawn_mode = spawner.SpawnMode.SPECIFIC
				spawner.specific_enemy_type = spawn_type
				spawner.spawn_enemy()
				spawner.spawn_mode = original_mode
				spawner.specific_enemy_type = original_specific
			
			if i < cantidad - 1:
				await get_tree().create_timer(0.2).timeout
	
	return "👾 %d enemigo(s) %s spawneados" % [cantidad, enemy_type]

func _cmd_spawn_types(_args: Array) -> String:
	var types: String = "basic, tank, sniper, fast, rusher, berserker, grenadier, medic, stalker, technician, commander"
	_add_output("[color=yellow]Tipos de enemigos:[/color] " + types)
	return "Tipos mostrados"

func _cmd_kill_all(_args: Array) -> String:
	var enemies: Array = get_tree().get_nodes_in_group("Enemy")
	var count: int = enemies.size()
	
	for enemy in enemies:
		if enemy.has_method("die"):
			enemy.die()
		elif enemy.has_method("queue_free"):
			enemy.queue_free()
	
	return "💀 %d enemigos eliminados" % count if count > 0 else "No hay enemigos"

func _cmd_wave(args: Array) -> String:
	var wm: Node = _get_wave_manager()
	if not wm:
		return "WaveManager no encontrado"
	
	if args.is_empty():
		return "Uso: wave start|stop|info"
	
	var action: String = str(args[0]).to_lower()
	match action:
		"start":
			if wm.has_method("start_next_wave"):
				wm.start_next_wave()
				return "🌊 Iniciando oleada..."
			return "No se puede iniciar"
		
		"stop":
			# 1. Matar enemigos
			var enemies: Array = get_tree().get_nodes_in_group("Enemy")
			var count: int = enemies.size()
			for enemy in enemies:
				if enemy.has_method("die"):
					enemy.die()
				elif enemy.has_method("queue_free"):
					enemy.queue_free()
			
			# 2. Detener el timer si existe
			if wm.has_method("stop_wave"):
				wm.stop_wave()
			
			# 3. Resetear estado interno (acceso directo a variables si existen)
			if "is_wave_active" in wm:
				wm.is_wave_active = false
			if "current_wave_enemies" in wm:
				wm.current_wave_enemies = 0
			if "is_starting_wave" in wm:
				wm.is_starting_wave = false
			
			return "⏹️ Oleada DETENIDA - %d enemigos eliminados" % count
		
		"info":
			if wm.has_method("get_current_wave_info"):
				var info: Dictionary = wm.get_current_wave_info()
				var wave_num: int = info.get("wave", 0)
				var is_active: bool = info.get("is_active", false)
				return "Oleada: %d | Activa: %s" % [wave_num, "Sí" if is_active else "No"]
			return "Sin información"
		
		_:
			return "Acción desconocida. Usa: start, stop, info"

# =============================================================================
# 🛡️ MÉTODOS PÚBLICOS
# =============================================================================

func is_console_open() -> bool:
	return is_open

func print_message(msg: String, msg_type: String = "info") -> void:
	var color: String = "white"
	match msg_type:
		"error": color = "red"
		"warning": color = "yellow"
		"success": color = "green"
		"info": color = "cyan"
	_add_output("[color=%s]💬 %s[/color]" % [color, msg])
