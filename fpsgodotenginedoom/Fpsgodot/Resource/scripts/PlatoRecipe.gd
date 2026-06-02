# PlatoRecipe.gd - CORREGIDO
class_name PlatoRecipe
extends Resource

@export var nombre: String
@export var ingredientes_requeridos: Array[String]  # ["Huevo_cocinado", "Tocino_cocinado"]
@export var textura_platillo: Texture2D
@export var textura_quemado: Texture2D
@export var textura_crudo: Texture2D

# Nueva: Recetas alternativas (comidas fallidas)
@export var recetas_alternativas: Array[RecetaAlternativa] = []

class RecetaAlternativa extends Resource:
	@export var nombre_platillo: String = ""
	@export var ingredientes_requeridos: Array[String] = []
	@export var textura_platillo: Texture2D
	@export var es_fallido: bool = true
	@export var descripcion: String = "¡Algo salió mal!"

# Función para verificar recetas alternativas
func verificar_receta_alternativa(ingredientes_actuales: Array[String]) -> Dictionary:
	for receta_alt in recetas_alternativas:
		if ingredientes_coinciden(ingredientes_actuales, receta_alt.ingredientes_requeridos):
			return {
				"exito": true,
				"nombre": receta_alt.nombre_platillo,
				"textura": receta_alt.textura_platillo,
				"es_fallido": receta_alt.es_fallido,
				"descripcion": receta_alt.descripcion
			}
	return {"exito": false}

func ingredientes_coinciden(actuales: Array[String], requeridos: Array[String]) -> bool:
	# Lógica para verificar si los ingredientes actuales coinciden con una receta alternativa
	for ingrediente in requeridos:
		if not actuales.has(ingrediente):
			return false
	return true
