extends Resource
## Datos compartibles. El estado de la conversación se guarda en cada instancia.
@export var nombre := ""
@export var oficio := ""
@export var modelo: PackedScene
@export_range(0.1,3.0,0.01) var escala := 1.0
@export_multiline var saludo := ""
@export_multiline var al_volver := ""
@export var accion: StringName
@export_group("Animaciones opcionales")
@export var reposo: StringName
@export var hablar: StringName
@export var caminar: StringName
@export_range(-180,180,1) var frente_grados := 0.0

