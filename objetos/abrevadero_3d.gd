extends "res://objetos/pieza_reactiva_3d.gd"
## 01/01/2027 · EL ABREVADERO SECO (lección de agua de Marimanta, lámina «2 · Llenar», MS-1145). Una artesa de madera en la cerca del corral que se llena con lo que le
## echen: cada hechizo de agua (toque, flecha, muro que lo toque) sube un cuarto; el haz SOSTENIDO la llena seguida en `S_LLENA` s (`llenar_chorro`, el mismo contrato que el cubo de
## `peso_colgante_3d.gd`, lo llama `Lanzador3D._llenar_con_haz`). El agua se queda donde cae: no baja entre golpe y golpe. Lo que no es agua no lo llena, pero contesta.
## Sin `class_name`: se usa por ruta.

signal llenado                        ## acaba de llenarse (una vez)

const MODELO := "res://arte/meshy/piezas/sumicio_pesebre.res"
const DOSIS := 0.25                   ## lo que sube con un hechizo de agua
const S_LLENA := 2.0                  ## s de haz sostenido para llenarlo de vacío
const VEDA_S := 0.3                   ## dos golpes del mismo lanzamiento (un muro que late) no cuentan doble
const LARGO := 2.15                   ## u de largo: escala UNIFORME del modelo
const NIVEL_MIN := 0.28               ## fracción del alto del modelo donde está el fondo de la artesa
const NIVEL_MAX := 0.78               ## y donde queda el agua llena

var nivel := 0.0                      ## 0 seco … 1 lleno
var lleno := false
var hondo := Vector2(0.22, 0.5)       ## y del fondo y del agua llena, en u sobre la base (salen del modelo)
var ultimo_golpe := -1.0              ## reloj propio del último golpe que contó (las pruebas)

var _reloj := 0.0
var _modelo: Node3D
var _agua: MeshInstance3D
var _visto := 0.0                     ## el nivel que se dibuja (sube con suavidad hacia `nivel`)
var _tamano := Vector3(LARGO, 0.7, 0.8)


func _ready() -> void:
	name = "Abrevadero"
	_hacerse_blanco()
	add_to_group(HechizoVivo.GRUPO_TOCABLE)      # el toque, el muro y las zonas golpean por casillas
	_montar_modelo()
	_agua = MeshInstance3D.new()
	_agua.name = "Agua"
	var lamina := BoxMesh.new()
	lamina.size = Vector3(_tamano.x * 0.80, 0.05, _tamano.z * 0.52)
	_agua.mesh = lamina
	_agua.material_override = AcueductoMeshy.material_agua(true)        # el agua aprobada, nunca un azul propio
	_agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_agua)
	_poner_caja_de_golpe(Vector3(_tamano.x, 1.2, maxf(_tamano.z, 0.9)), Vector3(0.0, 0.6, 0.0))
	# Choca como lo que se ve: la jugadora no lo atraviesa.
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "Solido"
	cuerpo.collision_layer = Terreno3D.CAPA_SOLIDO
	cuerpo.collision_mask = 0
	var cs := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(_tamano.x, 1.0, _tamano.z)
	cs.shape = caja
	cs.position = Vector3(0.0, 0.5, 0.0)
	cuerpo.add_child(cs)
	add_child(cuerpo)
	_visto = nivel
	_dibujar()


func _montar_modelo() -> void:
	var raiz := Node3D.new()
	raiz.name = "Modelo"
	add_child(raiz)
	_modelo = raiz
	if not ResourceLoader.exists(MODELO):
		return
	var mi := MeshInstance3D.new()
	mi.mesh = load(MODELO) as Mesh
	raiz.add_child(mi)
	var bb := mi.mesh.get_aabb()
	var largo_en_x := bb.size.x >= bb.size.z
	var k := LARGO / maxf(bb.size.x if largo_en_x else bb.size.z, 0.01)
	mi.scale = Vector3.ONE * k
	if not largo_en_x:
		mi.rotation.y = PI * 0.5
	var centro := mi.basis * bb.get_center()
	mi.position = Vector3(-centro.x, -bb.position.y * k, -centro.z)
	var alto := bb.size.y * k
	_tamano = Vector3(LARGO, alto, (bb.size.z if largo_en_x else bb.size.x) * k)
	hondo = Vector2(alto * NIVEL_MIN, alto * NIVEL_MAX)


func _process(delta: float) -> void:
	_reloj += delta
	if is_equal_approx(_visto, nivel):
		return
	_visto = move_toward(_visto, nivel, delta * 0.9)
	_dibujar()


func _dibujar() -> void:
	if _agua == null:
		return
	_agua.visible = _visto > 0.001
	_agua.position.y = lerpf(hondo.x, hondo.y, _visto)


## Deja el abrevadero lleno sin avisar (partida cargada con el paso ya hecho).
func llenar_ya() -> void:
	nivel = 1.0
	_visto = 1.0
	lleno = true
	_dibujar()


func _sumar(cuanto: float) -> void:
	if lleno:
		return
	nivel = minf(1.0, nivel + cuanto)
	if nivel >= 0.999:
		nivel = 1.0
		lleno = true
		_rebosar()
		llenado.emit()


func llenar_chorro(segundos: float, elemento: String) -> void:
	if elemento == "agua":
		_sumar(segundos / S_LLENA)


func _es_agua(rune_data: RuneData, hechizo: Hechizo) -> bool:
	if rune_data == null:
		return false
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	return Materia.riega(m) or Materia.moja(m)


func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if not _es_agua(rune_data, hechizo):
		_contestar(rune_data, hechizo)
		return
	if lleno or (ultimo_golpe >= 0.0 and _reloj - ultimo_golpe < VEDA_S):
		return
	ultimo_golpe = _reloj
	Sfx.play(self, "agua")
	if is_inside_tree() and get_parent() is Node3D:
		VfxPuzle3D.salpicadura(get_parent() as Node3D, global_position + Vector3(0.0, hondo.y, 0.0), 0.6)
	_sumar(DOSIS)


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	return not lleno and _es_agua(rune_data, hechizo)


## Lo que no es agua: la artesa tiembla y suena a madera; el fuego, además, hace vapor si hay agua dentro.
func _contestar(rune_data: RuneData, hechizo: Hechizo) -> void:
	if rune_data == null or _modelo == null:
		return
	if Materia.calienta(Materia.de(hechizo if hechizo != null else rune_data)) and nivel > 0.0 and get_parent() is Node3D:
		VfxPuzle3D.vapor(get_parent() as Node3D, global_position + Vector3(0.0, hondo.y, 0.0), 0.8)
	Sfx.play(self, "mecanismo_asienta")
	var tw := create_tween()
	for i in 4:
		tw.tween_property(_modelo, "position", Vector3(0.03 if i % 2 == 0 else -0.03, 0.0, 0.0), 0.04)
	tw.tween_property(_modelo, "position", Vector3.ZERO, 0.04)


func _rebosar() -> void:
	Sfx.play(self, "agua")
	if not is_inside_tree() or not (get_parent() is Node3D):
		return
	var padre := get_parent() as Node3D
	for i in 3:
		var dx := (float(i) - 1.0) * _tamano.x * 0.3
		VfxPuzle3D.salpicadura(padre, global_position + global_basis * Vector3(dx, hondo.y + 0.05, _tamano.z * 0.4), 0.9)
	VfxPuzle3D.anillo_caida(padre, global_position + Vector3(0.0, 0.08, 0.0), 1.1)
