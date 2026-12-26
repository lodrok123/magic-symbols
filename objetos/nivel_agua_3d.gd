class_name NivelAgua3D
extends Node3D

## DETECTOR DE NIVEL (Fase 13.8 · laboratorio de puzles de agua, 15/10, Juego). La CONDICIÓN de un puzle de agua
## (escenas/puzle.gd, 12.3): mira la profundidad de UNA casilla (AguaSim3D.profundidad_casilla) y avisa con `nivel_alcanzado(true)`
## cuando se cumple lo pedido, y con `nivel_alcanzado(false)` cuando deja de cumplirse. Tres formas de pedirlo:
##   · `objetivo` solo:            se cumple con profundidad ≥ objetivo («llena la cuenca hasta la marca»).
##   · `invertido = true`:         se cumple con profundidad ≤ objetivo («vacía el vado», «la presa ha cortado el agua»).
##   · `banda > 0`:                se cumple con |profundidad − objetivo| ≤ banda («el nivel justo»: ni de más ni de menos).
## Con HISTÉRESIS (`histeresis` u): una vez cumplido hace falta salirse ese margen de más para que deje de estarlo. Sin ella, las
## olas de un trocito a otro (sub 3) abrirían y cerrarían la puerta diez veces por segundo.
## Lee cada CADA s, no cada fotograma: es lo que cuesta nada y lo que hace repetible la prueba sin ventana.
## Se dibuja solo: un pilar de piedra con un anillo de bronce a la altura del objetivo (anillo y remate se encienden en dorado al cumplirse) y un flotador que sube con el agua.

signal nivel_alcanzado(si: bool)

const CADA: float = 0.1
const COLOR_MARCA: Color = Color(0.62, 0.45, 0.25)       ## bronce
const ESCALA_FLOTADOR: float = 2.6         ## el bloque de madera, ~0,45 u de ancho
const CALADO_FLOTADOR: float = 0.13        ## u del bloque que quedan bajo el agua
const COLOR_ENCENDIDA: Color = Color(1.0, 0.74, 0.28)    ## 25/12/2026: dorado cálido (antes verde neón)
const COLOR_APAGADA: Color = Color(0.42, 0.31, 0.19)     ## bronce apagado
const COLOR_APAGADA_INV: Color = Color(0.38, 0.17, 0.11) ## cobre oscuro: la marca de «vaciar»
const PILAR: String = "res://arte/gondemunde/go_marca_nivel.glb"
const PILAR_ALTO: float = 2.44             ## u: de la base a lo alto del remate
const ASOMA: float = 0.65                  ## u: lo que asoma el remate sobre el suelo de la sala (entre 0,5 y 0,8)
const T_ENCENDER: float = 0.35
static var DB_PIERDE: float = -6.0   ## 6/12 revisión SFX H10: dB del toque al perder el nivel, respecto al de alcanzarlo

var celda: Vector2i = Vector2i.ZERO
var objetivo: float = 0.45
var banda: float = 0.0
var invertido: bool = false
var histeresis: float = 0.05
var alcanzado: bool = false
var profundidad: float = 0.0               ## la última leída
var _t: float = 0.0
var _mat_marca: StandardMaterial3D = null     ## el del anillo
var _mat_remate: StandardMaterial3D = null    ## el del remate
var _tw: Tween = null
var _flotador: Node3D = null


func preparar(p_celda: Vector2i, p_objetivo: float, p_banda: float = 0.0, p_invertido: bool = false) -> void:
	celda = p_celda
	objetivo = p_objetivo
	banda = p_banda
	invertido = p_invertido
	# El poste va en la esquina de la casilla para no tapar el agua.
	position = Terreno3D.centro_de(celda, Terreno3D.alto_suelo) + Vector3(Terreno3D.casilla * 0.38, 0.0, Terreno3D.casilla * 0.38)


func _ready() -> void:
	_dibujar()
	set_physics_process(true)


## 22/12/2026 (playtest de Pablo en Gondemunde: «el agua debería llegar hasta los sensores de nivel»; antes, un palo con una bola encima que no decía hasta dónde): un pilarcillo de
## piedra con la MARCA de bronce a la altura pedida y, a su lado, el FLOTADOR de madera de las columnas (Meshy), que sube y baja con el agua de verdad. Al llegar a la marca, se enciende.
func _dibujar() -> void:
	var y_suelo: float = _y_suelo_casilla() - Terreno3D.alto_suelo
	_mat_marca = _mat_bronce(COLOR_APAGADA_INV if invertido else COLOR_APAGADA)
	_mat_remate = _mat_bronce(COLOR_APAGADA)
	if not _dibujar_pilar(y_suelo):
		_dibujar_respaldo(y_suelo)
	_flotador = Node3D.new()
	_flotador.name = "Flotador"
	add_child(_flotador)
	# 25/12/2026: con el brocal al sur (entre la cámara y el pilar) se arriman a la esquina norte de la casilla; si no, el anillo de abajo no se vería.
	var z: float = 0.0
	if _y_suelo_de(celda + Vector2i(0, 1)) > _y_suelo_casilla() + 0.2:
		z = -Terreno3D.casilla * 0.76
	_flotador.position = Vector3(-0.52, y_suelo, z)
	var pilar: Node3D = get_node_or_null("Pilar") as Node3D
	if pilar != null:
		pilar.position.z = z
	_montar_flotador()


func _mat_bronce(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.45
	m.roughness = 0.45
	m.emission_enabled = true
	m.emission = COLOR_ENCENDIDA
	m.emission_energy_multiplier = 0.0
	return m


## 25/12/2026: el pilar modelado. El anillo va a la altura pedida: cuando el agua llega, lo tapa (esa es la lectura). El pilar NO se estira: se hunde en el fondo lo que haga
## falta para que el remate asome sobre el suelo de la sala. false si falta el modelo.
func _dibujar_pilar(y_suelo: float) -> bool:
	if not ResourceLoader.exists(PILAR):
		return false
	var pilar: Node3D = (load(PILAR) as PackedScene).instantiate() as Node3D
	var anillo: Node3D = pilar.find_child("anillo", true, false) as Node3D
	var remate: Node3D = pilar.find_child("remate", true, false) as Node3D
	if anillo == null or remate == null:
		pilar.free()
		return false
	pilar.name = "Pilar"
	add_child(pilar)
	var base: float = minf(y_suelo, ASOMA - PILAR_ALTO)
	pilar.position.y = base
	anillo.position.y = y_suelo + objetivo - base
	_vestir(anillo, _mat_marca)
	_vestir(remate, _mat_remate)
	return true


func _vestir(n: Node3D, mat: Material) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_override = mat
	for h in n.find_children("*", "MeshInstance3D", true, false):
		(h as MeshInstance3D).material_override = mat


## Sin el modelo: el pilarcillo de cajas de antes.
func _dibujar_respaldo(y_suelo: float) -> void:
	var alto: float = maxf(objetivo + 0.45, -y_suelo + 0.55)
	var mp := StandardMaterial3D.new()
	mp.albedo_color = Color(0.36, 0.34, 0.32)
	mp.roughness = 0.95
	var poste := _caja(Vector3(0.2, alto, 0.2), mp)
	poste.position = Vector3(0.0, y_suelo + alto * 0.5, 0.0)
	var marca := _caja(Vector3(0.3, 0.07, 0.3), _mat_marca)
	marca.position = Vector3(0.0, y_suelo + objetivo, 0.0)
	# El remate se enciende con la marca: con el agua por encima, la marca queda sumergida y no se vería.
	var tapa := _caja(Vector3(0.28, 0.1, 0.28), _mat_remate)
	tapa.position = Vector3(0.0, y_suelo + alto + 0.05, 0.0)


func _montar_flotador() -> void:
	var pieza: Node3D = AcueductoMeshy.pieza("flotador") if AcueductoMeshy.hay("flotador") else null
	if pieza != null:
		_flotador.add_child(pieza)
		pieza.scale = Vector3.ONE * ESCALA_FLOTADOR
	else:
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color(0.45, 0.3, 0.18)
		var bloque := _caja(Vector3(0.4, 0.28, 0.4), mm)
		remove_child(bloque)
		_flotador.add_child(bloque)
		bloque.position.y = 0.14


func _caja(tam: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := BoxMesh.new()
	c.size = tam
	mi.mesh = c
	mi.material_override = mat
	add_child(mi)
	return mi


## El flotador sigue al agua (sin llegar a saltar con cada ola).
func _process(delta: float) -> void:
	if _flotador == null:
		return
	var y: float = _y_suelo_casilla() - Terreno3D.alto_suelo + maxf(profundidad - CALADO_FLOTADOR, 0.0)
	_flotador.position.y = lerpf(_flotador.position.y, y, 1.0 - exp(-4.0 * delta))


## Suelo de la casilla para la simulación (el lecho bajo un cauce, el suelo normal en lo demás).
func _y_suelo_casilla() -> float:
	return _y_suelo_de(celda)


func _y_suelo_de(c: Vector2i) -> float:
	if Terreno3D.es_canal_ruinas(c):
		return Terreno3D.alto_suelo + Terreno3D.FONDO_CANAL
	if Terreno3D.letra_de(c) == "~" or Terreno3D.es_cauce_seco(c):
		return Terreno3D.alto_agua - Terreno3D.LECHO_AGUA
	return Terreno3D.alto_suelo + float(Terreno3D.altura_en(c)) * Terreno3D.ALTO_NIVEL


func _physics_process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = CADA
	leer()


## Lee la casilla y emite si cambia. Devuelve si está cumplido. Se puede llamar a mano (las pruebas).
func leer() -> bool:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null:
		return alcanzado
	profundidad = sim.profundidad_casilla(celda)
	var ahora: bool = _cumple(profundidad, alcanzado)
	if ahora != alcanzado:
		alcanzado = ahora
		# 6/12 revisión SFX H10: un toque al cruzar el umbral (tras la histéresis); al perderlo, el mismo más suave.
		Sfx.play(self, "nivel_agua_toca", 0.0, 0.0 if alcanzado else DB_PIERDE)
		_encender(alcanzado)
		nivel_alcanzado.emit(alcanzado)
	return alcanzado


## Anillo y remate pasan de bronce a dorado (y vuelven) con una transición corta.
func _encender(si: bool) -> void:
	if _mat_marca == null or not is_inside_tree():
		return
	if _tw != null:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	var apagada: Color = COLOR_APAGADA_INV if invertido else COLOR_APAGADA
	for par in [[_mat_marca, apagada, 1.1], [_mat_remate, COLOR_APAGADA, 0.7]]:
		_tw.tween_property(par[0], "albedo_color", COLOR_ENCENDIDA if si else par[1], T_ENCENDER)
		_tw.tween_property(par[0], "emission_energy_multiplier", float(par[2]) if si else 0.0, T_ENCENDER)


## ¿Se cumple con esta profundidad? `ya` = estaba cumplido (entonces hay que salirse `histeresis` de más para dejar de estarlo).
func _cumple(p: float, ya: bool) -> bool:
	var h: float = histeresis if ya else 0.0
	if banda > 0.0:
		return absf(p - objetivo) <= banda + h
	if invertido:
		return p <= objetivo + h
	return p >= objetivo - h
