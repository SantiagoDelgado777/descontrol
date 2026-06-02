extends CharacterBody3D
class_name TargetDummy

@export_category("Configuración")
@export var max_health := 50
@export var show_floating_text := true
@export var reset_health_on_destroy := true

@export_category("Estadísticas")
@export var total_damage_received := 0.0
@export var hits_received := 0
@export var last_hit_damage := 0.0

@onready var health := max_health
@onready var sprite := $AnimatedSprite3D

func _ready():
	add_to_group("Enemy")
	sprite.play("idle")

func take_damage(amount: float):
	health -= amount
	total_damage_received += amount
	hits_received += 1
	last_hit_damage = amount
	
	# Mostrar información detallada
	print("=== IMPACTO ===")
	print("Daño: %0.2f" % amount)
	print("Vida: %0.2f/%0.2f" % [health, max_health])
	print("Total daño recibido: %0.2f" % total_damage_received)
	print("Promedio por hit: %0.2f" % (total_damage_received/hits_received))
	
	# Feedback visual
	sprite.play("hit")
	await sprite.animation_finished
	sprite.play("idle")
	
	if health <= 0:
		if reset_health_on_destroy:
			reset()
		else:
			destroy()

func reset():
	print("\n=== BLANCO REINICIADO ===")
	print("Resumen:")
	print("- Hits recibidos: %d" % hits_received)
	print("- Daño total: %0.2f" % total_damage_received)
	print("- Promedio: %0.2f" % (total_damage_received/hits_received))
	print("- Último daño: %0.2f\n" % last_hit_damage)
	
	health = max_health
	sprite.play("idle")

func destroy():
	print("\n=== BLANCO DESTRUIDO ===")
	print("Estadísticas finales:")
	print("- Hits totales: %d" % hits_received)
	print("- Daño acumulado: %0.2f" % total_damage_received)
	
	sprite.play("destroy")
	await sprite.animation_finished
	queue_free()

func _on_area_entered(area):
	handle_hit(area)

func _on_body_entered(body):
	handle_hit(body)

func handle_hit(hitter):
	if hitter.is_in_group("projectile"):
		var damage = hitter.damage if hitter.has("damage") else 10
		take_damage(damage)
		hitter.queue_free()
