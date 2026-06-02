extends Node

# Señales
signal animation_changed(animation_name: String)
signal animation_finished(animation_name: String)

# Referencias
var player: Node
var gun_2d: AnimatedSprite2D
var screen_blood: AnimationPlayer
var screen_shield: AnimationPlayer

# Estados
enum WeaponState { IDLE, WALKING, FIRING, RELOADING, JUMPING, FALLING }
var current_weapon_state: WeaponState = WeaponState.IDLE
var previous_velocity_y: float = 0.0

func _ready():
	print("AnimationSystem inicializado")

func initialize(player_ref: Node):
	self.player = player_ref
	find_animation_nodes()

func find_animation_nodes():
	# Buscar nodos de animación en el player
	if player.has_node("Guics16/GunBase/AnimatedSprite2D"):
		gun_2d = player.get_node("Guics16/GunBase/AnimatedSprite2D")
	
	if player.has_node("ScreenBlood"):
		screen_blood = player.get_node("ScreenBlood") as AnimationPlayer
	
	if player.has_node("AnimationShield"):
		screen_shield = player.get_node("AnimationShield") as AnimationPlayer
	
	print("Nodos de animación encontrados:")
	print("  Gun2D: ", "✅" if gun_2d else "❌")
	print("  ScreenBlood: ", "✅" if screen_blood else "❌")
	print("  ScreenShield: ", "✅" if screen_shield else "❌")

func update_weapon_state(movement_state: String, is_firing: bool = false, is_reloading: bool = false):
	if not gun_2d:
		return
	
	var new_state: WeaponState
	
	if is_reloading:
		new_state = WeaponState.RELOADING
	elif is_firing:
		new_state = WeaponState.FIRING
	else:
		match movement_state:
			"walk":
				new_state = WeaponState.WALKING
			"jump":
				new_state = WeaponState.JUMPING
			"fall":
				new_state = WeaponState.FALLING
			_:
				new_state = WeaponState.IDLE
	
	if new_state != current_weapon_state:
		current_weapon_state = new_state
		play_weapon_animation()

func play_weapon_animation():
	if not gun_2d:
		return
	
	match current_weapon_state:
		WeaponState.IDLE:
			gun_2d.play("idle")
		WeaponState.WALKING:
			gun_2d.play("walk")
		WeaponState.FIRING:
			gun_2d.play("shot")
		WeaponState.JUMPING:
			gun_2d.play("jump")
		WeaponState.FALLING:
			gun_2d.play("fall")
		WeaponState.RELOADING:
			gun_2d.play("reload")

func play_damage_effect():
	if screen_blood:
		screen_blood.play("Pain")
		animation_changed.emit("damage")

func play_shield_effect(is_hit: bool = true):
	if screen_shield:
		if is_hit:
			screen_shield.play("ShieldHit")
		else:
			screen_shield.play("ShieldBreak")
		animation_changed.emit("shield_hit")

func play_screen_effect(effect_name: String):
	match effect_name:
		"low_health":
			if screen_blood:
				screen_blood.play("LowHealth")
		"heal":
			if screen_blood:
				screen_blood.play("Heal")

func apply_weapon_bob(bob_offset: Vector2):
	if gun_2d:
		# Aplicar offset de balanceo al arma
		var base_position = Vector2(0, 0)  # Ajustar según tu escena
		gun_2d.position = base_position + bob_offset

func on_animation_finished(anim_name: String):
	animation_finished.emit(anim_name)
	
	# Lógica de transición después de animaciones
	if anim_name == "shot":
		update_weapon_state("idle")

func set_gun_sprite(sprite: AnimatedSprite2D):
	gun_2d = sprite

func get_current_state() -> WeaponState:
	return current_weapon_state
