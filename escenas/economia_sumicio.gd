extends Node3D
## 2/1/2027 · LA ECONOMÍA DE PRUEBA, por fuera (interruptor y motivo: `nucleo/economia_prueba.gd`). Solo existe con `EconomiaPrueba.activa`;
## lo cuelga `monte_sumicio_visita.gd` del mundo, antes que la lección de agua (así la rejilla de Marimanta ya cuenta con la olla).
##   · Una olla de cocina apagada entre la plaza y la palloza de la tendera: se enciende con fuego y la E abre la cocina (objetos/olla_cocina_3d.gd).
##   · Cuatro setas recogibles (`Recolectable3D`, las del bosque), dos junto al corral grande y dos al borde del camino de subida, fuera del paso.
## La tienda y sus verduras van por datos (nucleo/datos/tiendas.tsv). Sin `class_name`: se usa por ruta.

const EconomiaPrueba = preload("res://nucleo/economia_prueba.gd")
const LeccionAgua = preload("res://nucleo/leccion_agua.gd")
const LeccionExterior = preload("res://escenas/leccion_agua_marimanta.gd")
const OllaCocina = preload("res://objetos/olla_cocina_3d.gd")

## Centro de la casilla (17,9). Ojo al moverla: las casillas (12..16, 9) y (12..13, 10) son paso único entre las dos mitades del pueblo, y más al suroeste
## la tapa el tejado del obrador.
const OLLA := Vector3(40.25, 0.0, 21.85)
const RADIO_CUERPO := 0.5
## Casillas: dos al norte del corral grande y dos al borde oeste del camino de subida (junto al corral pequeño las tapaba la copa de un árbol).
const SETAS: Array[Vector2i] = [Vector2i(17, 13), Vector2i(18, 13), Vector2i(8, 24), Vector2i(8, 25)]

var olla: Reactivo3D = null
var setas: Array[Recolectable3D] = []


func montar(mundo: Node3D) -> void:
	# Sin la lección nadie apunta las terrazas, y los hechizos morirían antes de llegar a la olla.
	if not LeccionAgua.activa:
		LeccionExterior.allanar_para_la_magia()
	_montar_olla(mundo)
	_montar_setas(mundo)


static func _en_suelo(p: Vector3) -> Vector3:
	return Vector3(p.x, Terreno3D.y_pies(Terreno3D.celda_de(p)) + Terreno3D.realce_en(p), p.z)


func _montar_olla(mundo: Node3D) -> void:
	var p := _en_suelo(OLLA)
	var celda := Terreno3D.celda_de(p)
	var br := Reactivo3D.new()
	br.name = "OllaSumicio"
	br.preparar("brasero", celda, "", mundo.get("_fx") as Vfx3D, null)
	br.position = p
	add_child(br)
	OllaCocina.vestir(br)
	var cuerpo := StaticBody3D.new()              # se ve maciza: choca, como las lumbres de la lección
	cuerpo.name = "Solido"
	cuerpo.collision_layer = Terreno3D.CAPA_SOLIDO
	cuerpo.collision_mask = 0
	var cs := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = RADIO_CUERPO
	forma.height = 1.2
	cs.shape = forma
	cs.position.y = 0.6
	cuerpo.add_child(cs)
	br.add_child(cuerpo)
	# Solo el cuerpo, sin marcar la casilla entera: marcada era un muro invisible alrededor del cazo y cortaba las rutas por casillas.
	olla = br


func _montar_setas(mundo: Node3D) -> void:
	for c in SETAS:
		var s := Recolectable3D.new()
		s.name = "SetaSumicio_%d_%d" % [c.x, c.y]
		s.preparar(c, "", 0.0, mundo)
		s.position = _en_suelo(s.position)        # las plantas del pueblo tienen realce: a ras del suelo de verdad
		add_child(s)
		setas.append(s)
