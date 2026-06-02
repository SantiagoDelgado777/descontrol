# WorldItem.gd
extends Area3D

# Señal para cuando el item es recogido
signal item_collected(item_type, item_data)

# Configuración del item
@export var item_type: int = 0  # Usar el enum ItemType del Player
@export var item_name: String = "Item"
@export var item_description: String = "Descripción del item"
@export var item_icon: String = "❓"
@export var item_value: int = 0
@export var item_damage: int = 0

# Referencias
@onready var mesh_instance = $MeshInstance3D
@onready var collision_shape = $CollisionShape3D
@onready var interaction_label = $SubViewport/Control/Label

# Variables
var player_near: bool = false
var can_interact: bool = false

func _ready():
	# Configurar el item basado en el tipo
	setup_item()
	
	# Conectar señales
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	# Ocultar etiqueta de interacción inicialmente
	if interaction_label:
		interaction_label.hide()

func setup_item():
	# Configurar propiedades según el tipo de item
	match item_type:
		0: # HEALTH_POTION
			item_name = "Poción de Vida"
			item_description = "Restaura 50 HP"
			item_icon = "🩸"
			item_value = 50
			if mesh_instance:
				mesh_instance.material_override.albedo_color = Color.RED
			
		1: # SHIELD_POTION
			item_name = "Poción de Escudo"
			item_description = "Restaura 25 de escudo" 
			item_icon = "🛡️"
			item_value = 25
			if mesh_instance:
				mesh_instance.material_override.albedo_color = Color.BLUE
			
		2: # AMMO_PACK
			item_name = "Paquete de Munición"
			item_description = "30 balas para armas"
			item_icon = "🎯"
			item_value = 30
			if mesh_instance:
				mesh_instance.material_override.albedo_color = Color.YELLOW
			
		3: # WEAPON_PISTOL
			item_name = "Pistola"
			item_description = "Arma básica - Daño: 15"
			item_icon = "🔫"
			item_value = 15
			item_damage = 15
			if mesh_instance:
				mesh_instance.material_override.albedo_color = Color.GRAY
			
		4: # WEAPON_SWORD
			item_name = "Espada"
			item_description = "Arma cuerpo a cuerpo - Daño: 20"
			item_icon = "⚔️"
			item_value = 20
			item_damage = 20
			if mesh_instance:
				mesh_instance.material_override.albedo_color = Color.SILVER
			
		5: # WEAPON_AXE
			item_name = "Hacha"
			item_description = "Arma pesada - Daño: 25" 
			item_icon = "🪓"
			item_value = 25
			item_damage = 25
			if mesh_instance:
				mesh_instance.material_override.albedo_color = Color.BROWN
			
		6: # WEAPON_BOW
			item_name = "Arco"
			item_description = "Arma a distancia - Daño: 18"
			item_icon = "🏹"
			item_value = 18
			item_damage = 18
			if mesh_instance:
				mesh_instance.material_override.albedo_color = Color.DARK_GREEN

func _on_body_entered(body):
	if body.is_in_group("Player"):
		player_near = true
		can_interact = true
		show_interaction_label()
		print("Jugador cerca del item: ", item_name)

func _on_body_exited(body):
	if body.is_in_group("Player"):
		player_near = false
		can_interact = false
		hide_interaction_label()
		print("Jugador se alejó del item: ", item_name)

func show_interaction_label():
	if interaction_label:
		interaction_label.text = "Presiona E para recoger: " + item_name
		interaction_label.show()

func hide_interaction_label():
	if interaction_label:
		interaction_label.hide()

func interact():
	if can_interact:
		# Crear datos del item
		var item_data = {
			"name": item_name,
			"description": item_description,
			"icon": item_icon,
			"type": "weapon" if item_type >= 3 else "consumable",
			"value": item_value,
			"damage": item_damage
		}
		
		# Emitir señal de item recogido
		item_collected.emit(item_type, item_data)
		
		# Efectos visuales/sonoros
		play_collection_effects()
		
		# Deshabilitar colisión y ocultar
		collision_shape.disabled = true
		if mesh_instance:
			mesh_instance.hide()
		if interaction_label:
			interaction_label.hide()
		
		print("Item recogido: ", item_name)
		
		# Programar eliminación después de efectos
		await get_tree().create_timer(1.0).timeout
		queue_free()

func play_collection_effects():
	# Aquí puedes añadir efectos de partículas, sonido, etc.
	# Por ahora solo un mensaje de debug
	print("¡Item recogido! ", item_name)

# Función para hacer el item giratorio (opcional)
func _process(delta):
	if mesh_instance and player_near:
		mesh_instance.rotate_y(delta * 2)  # Gira más rápido cuando el jugador está cerca

# Función para configurar item personalizado
func setup_custom_item(type: int, name: String, description: String, icon: String, value: int, damage: int = 0):
	item_type = type
	item_name = name
	item_description = description
	item_icon = icon
	item_value = value
	item_damage = damage
	setup_item()
