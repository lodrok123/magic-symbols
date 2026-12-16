extends Resource
## Perfil compartido. Los valores relativos se calculan sobre la escena de partida.
@export var nombre := "Bosque"
@export var zona_luz := "bosque"
@export_group("Suelo")
@export var hierba := Vector3.ONE
@export var tierra := Vector3.ONE
@export var arena := Vector3.ONE
@export_range(0,1) var humedad := 0.0
@export_range(0,2) var musgo := 1.0
@export_range(0,1) var vegetacion := 1.0
@export_group("Agua")
@export var agua := Color(0.06,0.33,0.38)
@export_range(0.1,4) var densidad := 1.0
@export_range(0,1) var opacidad := 0.45
@export_range(0,1) var corriente := 1.0
@export_group("Atmósfera")
@export var bruma := Color(0.70,0.85,0.86)
@export_range(0,3) var niebla := 1.0
@export_range(0,2) var haces := 1.0
@export_range(0,2) var viento := 1.0
@export_range(0,1) var hojas := 1.0
@export_range(0,1) var particulas := 1.0
@export var color_particula := Color(1.0,0.91,0.68)
@export_range(-1,1) var caida := 0.0
