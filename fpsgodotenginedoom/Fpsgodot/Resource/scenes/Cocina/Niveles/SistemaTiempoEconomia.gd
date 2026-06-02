extends Node
class_name SistemaTiempoEconomia

signal tiempo_actualizado(segundos_restantes)
signal dia_completado(platos_vendidos, ganancias_totales, platos_preparados)
signal platillo_vendido(nombre_platillo, calidad, ganancia)

@export var tiempo_por_nivel: float = 120.0  # 2 minutos
@export var precios_base: Dictionary = {
	"Sandwich Simple": 50,
	"Ensalada Simple": 40,
	"Plato Mixto": 70
}

var tiempo_restante: float = 0.0
var tiempo_activo: bool = false
var platos_preparados: Array = []
var ganancias_totales: int = 0
var dia_actual: int = 1
var multiplicador_dia: Dictionary = {
	1: 0.8,   # Lunes
	2: 0.9,   # Martes
	3: 1.0,   # Miércoles
	4: 1.1,   # Jueves
	5: 1.2,   # Viernes
	6: 1.5,   # Sábado
	7: 1.3    # Domingo
}

var probabilidades_venta: Dictionary = {
	0: 0.95,  # ÓPTIMO
	1: 0.75,  # ACEPTABLE
	2: 0.45,  # CRUDO
	3: 0.15,  # QUEMADO
	4: 0.05   # PASADO
}

@onready var timer = Timer.new()

func _ready():
	timer.wait_time = 1.0
	timer.timeout.connect(_on_timer_timeout)
	add_child(timer)

func _on_timer_timeout():
	if tiempo_activo:
		tiempo_actualizado.emit(int(tiempo_restante))

func _process(delta):
	if tiempo_activo:
		tiempo_restante -= delta
		if tiempo_restante <= 0:
			tiempo_restante = 0
			terminar_nivel()

func iniciar_nivel():
	tiempo_restante = tiempo_por_nivel
	tiempo_activo = true
	platos_preparados.clear()
	timer.start()
	print("🕐 Nivel iniciado - Tiempo: ", tiempo_restante, "s")

func terminar_nivel():
	tiempo_activo = false
	timer.stop()
	
	var platos_vendidos = calcular_ventas()
	dia_completado.emit(platos_vendidos.size(), ganancias_totales, platos_preparados.size())
	
	print("🏁 Nivel terminado!")
	print("📊 Platos preparados: ", platos_preparados.size())
	print("💰 Platos vendidos: ", platos_vendidos.size())

func registrar_platillo_completado(nombre_platillo: String, calidad: int):
	if not tiempo_activo:
		return
	
	var platillo = {
		"nombre": nombre_platillo,
		"calidad": calidad,
		"timestamp": tiempo_restante
	}
	platos_preparados.append(platillo)
	print("📝 Platillo registrado: ", nombre_platillo, " (Calidad: ", calidad, ")")

func calcular_ventas() -> Array:
	var platos_vendidos = []
	var multiplicador = multiplicador_dia[dia_actual]
	
	for platillo in platos_preparados:
		var probabilidad = probabilidades_venta[platillo.calidad] * multiplicador
		var se_vendio = randf() <= probabilidad
		
		if se_vendio:
			var ganancia = calcular_ganancia(platillo.nombre, platillo.calidad, multiplicador)
			ganancias_totales += ganancia
			platos_vendidos.append(platillo)
			platillo_vendido.emit(platillo.nombre, platillo.calidad, ganancia)
	
	return platos_vendidos

func calcular_ganancia(nombre_platillo: String, calidad: int, multiplicador_dia: float) -> int:
	var precio_base = precios_base.get(nombre_platillo, 30)
	var multiplicador_calidad = 1.0
	
	match calidad:
		0: multiplicador_calidad = 1.5
		1: multiplicador_calidad = 1.0
		2: multiplicador_calidad = 0.6
		3: multiplicador_calidad = 0.3
		4: multiplicador_calidad = 0.1
	
	return int(precio_base * multiplicador_calidad * multiplicador_dia)

func obtener_nombre_dia(dia: int) -> String:
	match dia:
		1: return "Lunes"
		2: return "Martes"
		3: return "Miércoles"
		4: return "Jueves"
		5: return "Viernes"
		6: return "Sábado"
		7: return "Domingo"
		_: return "Día " + str(dia)

func avanzar_dia():
	dia_actual = (dia_actual % 7) + 1
	print("📅 Nuevo día: ", obtener_nombre_dia(dia_actual))

func get_tiempo_formateado() -> String:
	var minutos = int(tiempo_restante) / 60
	var segundos = int(tiempo_restante) % 60
	return "%02d:%02d" % [minutos, segundos]

func pausar_tiempo():
	tiempo_activo = false

func reanudar_tiempo():
	tiempo_activo = true
