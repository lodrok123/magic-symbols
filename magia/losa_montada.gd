class_name LosaMontada
extends Node3D

## 20/12/2026 · LA LOSA QUE TE LLEVA (tanda tierra_identidad, lámina 7, aceptada por Pablo; docs/MONTAJE_TIERRA_2026-12-19.md, F5). Sin glifo nuevo: se lanza el TRAMO
## (tierra + suelo + flecha) y se vuelve a pulsar su página antes de `Lanzador3D.VENTANA_LOSA_S` (como el haz sostenido: «pulsar otra vez = sostener»). Entonces:
##   · nace una losa BAJO LOS PIES (la misma losa de tierra del tramo, `TierraToy.MALLA_PLATAFORMA`) que sube `ALTO` y avanza RECTA hacia donde se lanzó, con la
##     jugadora encima (su casilla se pisa a la cota de la losa, `Terreno3D.plataformas_tierra`, y la jugadora se desplaza con ella);
##   · cruza el vacío (sima, foso seco o la losa de otro hechizo) hasta `MAX_CAS` casillas; al llegar a TIERRA FIRME se para en ella y se deshace;
##   · si delante hay AGUA, entra y SE HUNDE con ella (la regla de la tierra: nunca cruza el agua): `TierraHundida` y la jugadora cae (vuelve a la orilla);
##   · si algo le corta el paso sobre el vacío (muro, objeto, el tope), se para donde está y queda como una losa del tramo (caduca igual).
## La jugadora puede bajarse andando cuando quiera (si se baja sobre el vacío, cae). Avanza con el reloj del juego (`Lanzador3D._avanzar_caducidades`).

const ALTO: float = 0.2              ## u: la losa baja del tramo (ALTO_LOSA_SUELO)
const T_SUBE: float = 0.25           ## s que tarda en asomar bajo los pies antes de arrancar
const VEL: float = 3.2               ## u/s de crucero
const ACELERA: float = 8.0           ## u/s²: arranca suave
const MAX_CAS: int = 8               ## casillas de vacío que cruza como mucho (el tope del tramo)
const T_DESHACE: float = 0.35        ## s que tarda en deshacerse al llegar

enum Fase { SUBE, VIAJA, LLEGA, HUNDE, FIN }

var lanz: Lanzador3D = null
var hechizo: Hechizo = null
var fase: int = Fase.SUBE
var paso: Vector2i = Vector2i(0, -1)
var origen: Vector2i = Vector2i.ZERO        ## casilla de la orilla (de donde se sale; a donde vuelve la jugadora si cae)
var base: float = 0.0                       ## cota del suelo de la orilla
var celda: Vector2i = Vector2i.ZERO         ## casilla bajo el centro de la losa
var cruzadas: int = 0                       ## casillas de vacío cruzadas
var llego_a: Vector2i = Vector2i(-9999, -9999)
var hundida_en: Vector2i = Vector2i(-9999, -9999)
var _t: float = 0.0
var _vel: float = 0.0
var _destino: Vector3 = Vector3.ZERO        ## centro de la casilla a la que va ahora
var _marcadas: Dictionary = {}              ## casilla → cota que tenía en plataformas_tierra antes (null si no tenía)
var _visual: Node3D = null


static func crear(lanzador: Lanzador3D, h: Hechizo, dir: Vector3) -> LosaMontada:
	var j: Node3D = lanzador.jugador as Node3D
	if j == null:
		return null
	var l := LosaMontada.new()
	l.name = "LosaMontada"
	l.lanz = lanzador
	l.hechizo = h
	l.paso = GlifoSuelo.paso_de(dir)
	l.origen = Terreno3D.celda_de(j.global_position)
	l.celda = l.origen
	l.base = Terreno3D.y_pies(l.origen)
	l._montar()
	lanzador.mundo.add_child(l)
	l.global_position = Terreno3D.centro_de(l.origen, l.base - ALTO)
	l._destino = l.global_position
	PlayLog.event("losa_montada", {"celda": [l.origen.x, l.origen.y], "paso": [l.paso.x, l.paso.y]})
	return l


## La cara de arriba de la losa (lo que pisa la jugadora) una vez subida.
func cota() -> float:
	return base + ALTO


func _montar() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var malla: Mesh = TierraToy.malla_roca(TierraToy.MALLA_PLATAFORMA)
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = TierraToy.material_plataforma()
	# el nodo está en la cara de ABAJO de la losa: la malla se asienta de 0 a ALTO (escala uniforme en planta: no se estira)
	m.transform = TierraToy.asentar(malla, Basis.IDENTITY, Terreno3D.casilla * 0.9, ALTO, Terreno3D.casilla * 0.9, Vector3.ZERO)
	_visual.add_child(m)


func _jugador() -> Jugador3D:
	return lanz.jugador as Jugador3D if lanz != null and is_instance_valid(lanz) else null


## ¿La jugadora va encima? (sobre la losa, a menos de media casilla de su centro, y a su altura). 31/12 (MS-1065): se mide la distancia y no la casilla: si va un poco
## retrasada (el retroceso del lanzamiento), la losa cambia de casilla antes que ella y la dejaba atrás.
func lleva_jugadora() -> bool:
	var j: Jugador3D = _jugador()
	if j == null:
		return false
	var d: Vector3 = j.position - global_position
	var medio: float = Terreno3D.casilla * 0.5 + 0.01
	return absf(d.x) <= medio and absf(d.z) <= medio and absf(d.y - ALTO) < 0.3


func _marcar(c: Vector2i, y: float) -> void:
	if not _marcadas.has(c):
		_marcadas[c] = Terreno3D.plataformas_tierra.get(c, null)
	Terreno3D.plataformas_tierra[c] = y


func _desmarcar(c: Vector2i) -> void:
	if not _marcadas.has(c):
		return
	var antes: Variant = _marcadas[c]
	_marcadas.erase(c)
	if antes == null:
		Terreno3D.plataformas_tierra.erase(c)
	else:
		Terreno3D.plataformas_tierra[c] = antes


## Suelta las casillas marcadas que ya no están bajo la losa ni bajo la jugadora.
func _soltar_atras() -> void:
	var j: Jugador3D = _jugador()
	var cj: Vector2i = Terreno3D.celda_de(j.position) if j != null else Vector2i(-9999, -9999)
	for k in _marcadas.keys():
		if k != celda and k != cj:
			_desmarcar(k)


## Qué hay en la casilla `c`: "vacio" (se cruza), "agua" (se hunde), "firme" (llega) o "tope" (no pasa).
func que_hay(c: Vector2i) -> String:
	if not Terreno3D.en_mapa(c):
		return "tope"
	if Terreno3D.es_agua(c) and not Terreno3D.plataformas_tierra.has(c):
		return "agua"
	if Terreno3D.es_vacio(c):
		return "vacio"
	if Terreno3D.plataformas_tierra.has(c) and not _marcadas.has(c):
		return "vacio"               # la losa de otro hechizo sobre el vacío o el agua: se pasa por encima
	if Terreno3D.bloqueada(c) or Terreno3D.altura_en(c) != Terreno3D.altura_en(origen) or Lanzador3D.celda_solida(c, 0):
		return "tope"
	return "firme"


func avanzar(delta: float) -> void:
	_t += delta
	match fase:
		Fase.SUBE:
			var f: float = clampf(_t / T_SUBE, 0.0, 1.0)
			global_position.y = lerpf(base - ALTO, base, f)      # la cara de arriba pasa de ras de suelo a ALTO sobre él
			_marcar(celda, base + ALTO * f)
			if f >= 1.0:
				fase = Fase.VIAJA
				_t = 0.0
				_siguiente()
		Fase.VIAJA:
			_vel = minf(VEL, _vel + ACELERA * delta)
			var ir: Vector3 = _destino - global_position
			ir.y = 0.0
			var mover: float = minf(_vel * delta, ir.length())
			var d: Vector3 = ir.normalized() * mover if ir.length() > 0.0001 else Vector3.ZERO
			var llevaba: bool = lleva_jugadora()
			global_position += d
			if llevaba:
				(_jugador() as Jugador3D).position += d
			celda = Terreno3D.celda_de(global_position)
			_marcar(celda, cota())
			if llevaba:
				_marcar(Terreno3D.celda_de((_jugador() as Jugador3D).position), cota())      # la suya también se pisa, vaya algo adelantada o retrasada
			_soltar_atras()
			if ir.length() <= mover + 0.0001:
				_siguiente()
		Fase.LLEGA:
			var f2: float = clampf(_t / T_DESHACE, 0.0, 1.0)
			global_position.y = lerpf(base, base - ALTO, f2)
			if f2 >= 1.0:
				_acabar()
		Fase.HUNDE:
			_acabar()


## En el centro de una casilla: decide adónde va.
func _siguiente() -> void:
	if celda != origen and Terreno3D.es_agua(celda) and not Terreno3D.es_vacio(celda):
		_hundir(celda)             # entró en el agua con la jugadora encima: se hunde con ella
		return
	if celda != origen and que_hay(celda) == "firme":
		_llegar(celda)
		return
	var c: Vector2i = celda + paso
	match que_hay(c):
		"vacio":
			if cruzadas < MAX_CAS:
				cruzadas += 1
				_destino = Terreno3D.centro_de(c, global_position.y)
				return
		"firme":
			if celda != origen:
				_destino = Terreno3D.centro_de(c, global_position.y)
				return
			_llegar(celda)            # desde la orilla no hay nada que cruzar: se deshace donde nació
			return
		"agua":
			_destino = Terreno3D.centro_de(c, global_position.y)       # entra en el agua y ahí se hunde (`_siguiente` al llegar)
			return
	_quedarse()


func _llegar(c: Vector2i) -> void:
	llego_a = c
	fase = Fase.LLEGA
	_t = 0.0
	for k in _marcadas.keys():
		_desmarcar(k)
	GlifoSuelo.efecto_asentar(lanz, c, base)
	lanz._sonar_fase_v2("impacto", "tierra", "abajo", Terreno3D.centro_de(c, base))
	PlayLog.event("losa_montada_llega", {"celda": [c.x, c.y], "cruzadas": cruzadas})


func _hundir(c: Vector2i) -> void:
	fase = Fase.HUNDE
	hundida_en = c
	var llevaba: bool = lleva_jugadora()
	var j: Jugador3D = _jugador()
	TierraHundida.hundir(lanz, c, Terreno3D.casilla * 0.8, "losa")
	_visual.visible = false
	for k in _marcadas.keys():
		_desmarcar(k)
	if llevaba and j != null:
		j.caer_de_plataforma(c, origen)        # sin losa debajo cae al agua y vuelve a la orilla (el agua no se cruza)
	PlayLog.event("losa_montada_hundida", {"celda": [c.x, c.y], "con_jugadora": llevaba})


## Algo le corta el paso sobre el vacío: se queda quieta como una losa del tramo (caduca igual).
func _quedarse() -> void:
	for k in _marcadas.keys():
		_desmarcar(k)
	if Terreno3D.es_vacio(celda) and not Terreno3D.plataformas_tierra.has(celda):
		var celdas: Array[Vector2i] = [celda]
		lanz.levantar_plataforma_tierra(celdas, GlifoSuelo.vida_de(GlifoSuelo.Caso.PLATAFORMA_TIERRA, hechizo) if hechizo != null else 8.0, base)
	PlayLog.event("losa_montada_para", {"celda": [celda.x, celda.y], "cruzadas": cruzadas})
	_acabar()


func _acabar() -> void:
	if fase == Fase.FIN:
		return
	fase = Fase.FIN
	for k in _marcadas.keys():
		_desmarcar(k)
	if lanz != null and is_instance_valid(lanz):
		lanz.losa_montada_acabada(self)
	queue_free()
