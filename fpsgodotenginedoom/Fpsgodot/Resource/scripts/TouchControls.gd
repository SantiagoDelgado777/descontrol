# TouchControls.gd
extends CanvasLayer

# Señales para comunicación con el player
signal look_input(vector)
signal move_input(vector)
signal fire_pressed
signal reload_pressed
signal jump_pressed
signal weapon_switched(slot)

# Referencias a nodos
@onready var left_joystick = $LeftJoystick
@onready var joystick_handle = $LeftJoystick/JoystickHandle
@onready var right_touch_area = $RightTouchArea
@onready var fire_button = $FireButton
@onready var reload_button = $ReloadButton
@onready var jump_button = $JumpButton
@onready var weapon_buttons = $WeaponButtons

# Estados de input
var right_touch_index: int = -1
var right_touch_pos: Vector2 = Vector2.ZERO
var right_touch_delta: Vector2 = Vector2.ZERO

var left_touch_index: int = -1
var left_touch_pos: Vector2 = Vector2.ZERO
var joystick_center: Vector2 = Vector2.ZERO
var joystick_radius: float = 100.0

# Configuración
var look_sensitivity: float = 2.0
var dead_zone: float = 10.0

func _ready():
	print("🎮 Controles táctiles inicializados")
	
	# Configurar áreas táctiles
	setup_touch_areas()
	
	# Conectar botones
	connect_buttons()
	
	# Guardar posición inicial del joystick
	joystick_center = left_joystick.position + left_joystick.size * 0.5
	joystick_radius = left_joystick.size.x * 0.4
	
	# Conectar señal de redimensionado
	get_viewport().size_changed.connect(_on_viewport_size_changed)

# CORRECCIÓN: Usar señal en lugar de notificación
func _on_viewport_size_changed():
	# Cuando la pantalla cambia de tamaño, actualizar layout
	update_controls_layout()

func setup_touch_areas():
	# Configurar área de mira para que ocupe la mitad derecha de la pantalla
	var screen_size = get_viewport().get_visible_rect().size
	right_touch_area.size = Vector2(screen_size.x * 0.5, screen_size.y)
	right_touch_area.position = Vector2(screen_size.x * 0.5, 0)
	
	# Hacer el área transparente pero funcional
	right_touch_area.color = Color(1, 1, 1, 0.1)

func connect_buttons():
	if fire_button:
		fire_button.pressed.connect(_on_fire_pressed)
	
	if reload_button:
		reload_button.pressed.connect(_on_reload_pressed)
	
	if jump_button:
		jump_button.pressed.connect(_on_jump_pressed)
	
	# Conectar botones de armas
	for i in range(4):
		var weapon_button = weapon_buttons.get_child(i) if weapon_buttons and i < weapon_buttons.get_child_count() else null
		if weapon_button:
			weapon_button.pressed.connect(_on_weapon_button_pressed.bind(i))

func _input(event):
	# Procesar input táctil
	if event is InputEventScreenTouch:
		handle_screen_touch(event)
	elif event is InputEventScreenDrag:
		handle_screen_drag(event)

func handle_screen_touch(event):
	if event.pressed:
		# Touch en área derecha (mira)
		if is_point_in_right_area(event.position):
			if right_touch_index == -1:
				right_touch_index = event.index
				right_touch_pos = event.position
		
		# Touch en área izquierda (movimiento)
		elif is_point_in_left_area(event.position) and left_touch_index == -1:
			left_touch_index = event.index
			left_touch_pos = event.position
			update_joystick_position(event.position)
	else:
		# Liberar touch
		if event.index == right_touch_index:
			right_touch_index = -1
			right_touch_delta = Vector2.ZERO
			look_input.emit(Vector2.ZERO)
		
		if event.index == left_touch_index:
			left_touch_index = -1
			move_input.emit(Vector2.ZERO)
			reset_joystick()

func handle_screen_drag(event):
	# Procesar arrastre en área derecha (mira)
	if event.index == right_touch_index:
		var delta = event.position - right_touch_pos
		right_touch_pos = event.position
		
		# Aplicar sensibilidad y emitir
		right_touch_delta = delta * look_sensitivity / 100.0
		look_input.emit(right_touch_delta)
	
	# Procesar arrastre en área izquierda (movimiento)
	elif event.index == left_touch_index:
		update_joystick_position(event.position)

func is_point_in_right_area(point: Vector2) -> bool:
	var area_rect = Rect2(right_touch_area.position, right_touch_area.size)
	return area_rect.has_point(point)

func is_point_in_left_area(point: Vector2) -> bool:
	return not is_point_in_right_area(point) and point.x < get_viewport().get_visible_rect().size.x * 0.5

func update_joystick_position(touch_pos: Vector2):
	var direction = touch_pos - joystick_center
	var distance = direction.length()
	
	# Limitar al radio del joystick
	if distance > joystick_radius:
		direction = direction.normalized() * joystick_radius
	
	# Actualizar posición visual del handle
	joystick_handle.position = joystick_center + direction - joystick_handle.size * 0.5
	
	# Calcular vector de movimiento (normalizado)
	var move_vector = Vector2.ZERO
	if distance > dead_zone:
		move_vector = direction / joystick_radius
		move_vector = move_vector.clamp(Vector2(-1, -1), Vector2(1, 1))
	
	move_input.emit(move_vector)

func reset_joystick():
	joystick_handle.position = joystick_center - joystick_handle.size * 0.5

# Señales de botones
func _on_fire_pressed():
	fire_pressed.emit()

func _on_reload_pressed():
	reload_pressed.emit()

func _on_jump_pressed():
	jump_pressed.emit()

func _on_weapon_button_pressed(slot: int):
	weapon_switched.emit(slot)

# Configuración dinámica
func set_look_sensitivity(sensitivity: float):
	look_sensitivity = clamp(sensitivity, 0.5, 5.0)

func set_opacity(opacity: float):
	# Aplicar opacidad a todos los controles visibles
	var actual_opacity = clamp(opacity, 0.3, 1.0)
	
	if left_joystick:
		left_joystick.modulate.a = actual_opacity
	if joystick_handle:
		joystick_handle.modulate.a = actual_opacity
	if fire_button:
		fire_button.modulate.a = actual_opacity
	if reload_button:
		reload_button.modulate.a = actual_opacity
	if jump_button:
		jump_button.modulate.a = actual_opacity
	if weapon_buttons:
		weapon_buttons.modulate.a = actual_opacity

# Visibilidad
func show_controls():
	visible = true

func hide_controls():
	visible = false

# Función para configurar todos los controles a la vez
func setup_controls_visibility(show: bool, opacity: float = 0.8):
	visible = show
	set_opacity(opacity)

# Función para actualizar posiciones según tamaño de pantalla
func update_controls_layout():
	var screen_size = get_viewport().get_visible_rect().size
	
	# Actualizar área de touch derecha
	if right_touch_area:
		right_touch_area.size = Vector2(screen_size.x * 0.5, screen_size.y)
		right_touch_area.position = Vector2(screen_size.x * 0.5, 0)
	
	# Reposicionar controles según el tamaño de pantalla
	# Joystick izquierdo en esquina inferior izquierda
	if left_joystick:
		left_joystick.position = Vector2(20, screen_size.y - left_joystick.size.y - 20)
	
	# Botones de acción en esquina inferior derecha
	if fire_button:
		fire_button.position = Vector2(screen_size.x - fire_button.size.x - 20, screen_size.y - fire_button.size.y - 20)
	if reload_button:
		reload_button.position = Vector2(screen_size.x - reload_button.size.x - 20, screen_size.y - reload_button.size.y - 120)
	if jump_button:
		jump_button.position = Vector2(screen_size.x - jump_button.size.x - 120, screen_size.y - jump_button.size.y - 20)
	
	# Botones de armas en la parte superior
	if weapon_buttons:
		weapon_buttons.position = Vector2(screen_size.x * 0.5 - weapon_buttons.size.x * 0.5, 20)
	
	# Recalcular centro del joystick
	if left_joystick:
		joystick_center = left_joystick.position + left_joystick.size * 0.5

# Debug
func print_control_status():
	print("=== ESTADO DE CONTROLES TÁCTILES ===")
	print("Touch derecho activo: ", right_touch_index != -1)
	print("Touch izquierdo activo: ", left_touch_index != -1)
	print("Sensibilidad: ", look_sensitivity)
	print("Visible: ", visible)
	print("================================")
