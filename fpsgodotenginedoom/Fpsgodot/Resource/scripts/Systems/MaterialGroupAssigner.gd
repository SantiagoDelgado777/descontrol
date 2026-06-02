# MaterialGroupAssigner.gd
extends Node

# Script para asignar grupos de materiales a objetos
func _ready():
	# Este script se asigna a objetos que necesitan grupos de materiales
	pass

# Función para asignar grupo manualmente
func assign_material_group(material_type: String):
	add_to_group(material_type.capitalize())
	print("✅ Objeto asignado al grupo: ", material_type.capitalize())
