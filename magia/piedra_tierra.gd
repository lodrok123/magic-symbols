class_name PiedraTierra
extends Node3D

## 7/12/2026 (Pablo): TIERRA SOLA (el sello de tierra sin ningún glifo) = PIEDRA ESCUDO. Antes levantaba un escalón pisable; ahora ese escalón es de suelo + tierra (`GlifoSuelo`) y la tierra sola
## crea una piedra que LEVITA a media altura, a ~1 casilla de la jugadora hacia donde mira, y la SIGUE mientras dura (suave, no pegada a rajatabla).
##   · PARA los proyectiles enemigos que la alcanzan: `Contacto.flecha_en` (flechas de goblin y de trampa) y `BolaVeneno3D` (bola del chamán) le preguntan `Lanzador3D.piedra_contiene(p)`, igual que a la
##     burbuja y a la guardia. No se pisa ni bloquea a la jugadora (no tiene cuerpo físico). No para golpes cuerpo a cuerpo ni el aliento del dragón.
##   · Dura lo que dura la tierra (`persiste` de su runa + `permanencia`); los últimos `Lanzador3D.AVISO_CADUCA` s parpadea. Al acabar CAE al suelo, DAÑA a los enemigos de la casilla donde cae
##     (el golpe de tierra de siempre: `Lanzador3D._golpear`) y se ROMPE en cascotes (`ImpactoTierraToy`, GOLPE). No se queda ni pesa en placas
##     (20/12: salvo en un PLATO de balanza, cesta o ascensor, donde se queda y pesa 1: `_posar_en_plato`).
##   · Una sola piedra viva a la vez: si se lanza otra, la anterior cae.
## La lógica avanza con `Lanzador3D._avanzar_caducidades` (el reloj del juego: determinista, lo miden las pruebas). Aquí solo hay lógica y dibujo; todo lo ajustable son estas constantes.

const ALTURA_FLOTA_U: float = 1.0               ## altura del CENTRO de la piedra sobre los pies de la jugadora (≈ 1 m: a media altura)
## 7/12/2026 (Pablo: «son ahora demasiado grandes»): antes 1,0 casillas, 1,1 u y 0,95 u (la piedra era casi tan alta como la jugadora y flotaba a 2,3 u).
const DISTANCIA_CAS: float = 0.6                ## a cuántas casillas de la jugadora flota, hacia donde mira (0,6 ≈ 1,4 u)
const SUAVIZADO: float = 6.0                    ## cuánto de rápido alcanza su sitio (1/s): más alto = más pegada; 6 ≈ medio segundo de retraso
const TAMANO_U: float = 0.55                    ## lado mayor de la piedra en u (escala UNIFORME de la malla: nada de deformarla)
const RADIO_BLOQUEO_U: float = 0.75             ## a menos de esto de su centro, un proyectil enemigo se para (algo más que la piedra, para que el escudo perdone)
const GRAVEDAD_CAIDA_U: float = 30.0            ## aceleración de la caída final (u/s²): desde 1 u de altura tarda ≈ 0,26 s
const BALANCEO_AMP_U: float = 0.08              ## cuánto sube y baja al flotar (solo dibujo)
const BALANCEO_HZ: float = 0.7                  ## ciclos por segundo del balanceo
const GIRO_RAD_S: float = 0.5                   ## giro lento sobre sí misma (rad/s)
const INCLINACION_RAD: float = 0.12             ## cuánto se ladea al balancearse (rad)
const RADIO_ROTURA_CAS: float = 0.55            ## radio (casillas) del impacto de tierra que la rompe en cascotes

enum Estado { SIGUE, CAE, ROTA, POSADA }        # POSADA (20/12): se quedó en un plato y pesa (`_posar_en_plato`)

var estado: int = Estado.SIGUE
var lanz: Lanzador3D = null
var jugador: Node3D = null
var hechizo: Hechizo = null
var resta: float = 0.0                          ## s que le quedan de levitar
var dano_hecho: int = 0                         ## a cuántos enemigos golpeó al caer (para las pruebas)
var _lado: Vector3 = Vector3.RIGHT              ## hacia dónde está respecto a la jugadora (horizontal, unitario)
var _vel_caida: float = 0.0
var _t: float = 0.0
var _visual: Node3D = null
var _y_base: float = 0.0                        ## cota de los pies de la jugadora la última vez que se miró


## Crea la piedra de `h` junto a `lanzador.jugador`, mirando hacia `dir`, y la cuelga de `mundo`.
static func crear(lanzador: Lanzador3D, h: Hechizo, dir: Vector3, vida_s: float) -> PiedraTierra:
	var p := PiedraTierra.new()
	p.name = "PiedraTierra"
	p.lanz = lanzador
	p.jugador = lanzador.jugador as Node3D
	p.hechizo = h
	p.resta = maxf(vida_s, 1.0)
	var d := Vector3(dir.x, 0.0, dir.z)
	p._lado = d.normalized() if d.length() > 0.001 else Vector3.RIGHT
	p._montar()
	lanzador.mundo.add_child(p)
	p.global_position = p.objetivo()
	return p


## Dónde quiere estar: a `DISTANCIA_CAS` casillas de la jugadora hacia donde mira, a `ALTURA_FLOTA_U` sobre sus pies.
func objetivo() -> Vector3:
	if jugador == null or not is_instance_valid(jugador):
		return global_position
	_y_base = jugador.global_position.y
	return jugador.global_position + _lado * DISTANCIA_CAS * Terreno3D.casilla + Vector3.UP * ALTURA_FLOTA_U


## ¿Está `p` dentro de la piedra (lo que para a un proyectil enemigo)? Solo mientras no se haya roto.
func contiene(p: Vector3) -> bool:
	return (estado == Estado.SIGUE or estado == Estado.CAE) and (p - global_position).length() <= RADIO_BLOQUEO_U


## Hace caer la piedra ya (la sustituye otra, o se acabó el tiempo). Si ya cae o está rota, no hace nada.
func soltar() -> void:
	if estado != Estado.SIGUE:
		return
	estado = Estado.CAE
	_vel_caida = 0.0
	if _visual != null:
		_visual.position.y = 0.0
	PlayLog.event("piedra_tierra_cae", {"celda": [Terreno3D.celda_de(global_position).x, Terreno3D.celda_de(global_position).y]})


func avanzar(delta: float) -> void:
	_t += delta
	match estado:
		Estado.SIGUE:
			if jugador == null or not is_instance_valid(jugador):
				soltar()
				return
			_actualizar_lado()
			global_position = global_position.lerp(objetivo(), 1.0 - exp(-SUAVIZADO * delta))
			_balancear()
			resta -= delta
			visible = resta > Lanzador3D.AVISO_CADUCA or int(resta * 6.0) % 2 == 0
			if resta <= 0.0:
				visible = true
				soltar()
		Estado.CAE:
			_vel_caida += GRAVEDAD_CAIDA_U * delta
			var p: Vector3 = global_position
			p.y -= _vel_caida * delta
			var suelo: float = _suelo_bajo(p)
			if p.y <= suelo:
				p.y = suelo
				global_position = p
				_romper()
			else:
				global_position = p


## La piedra se queda del lado hacia el que mira la jugadora (si la jugadora lo sabe decir): sigue su mirada, suavizada por el propio seguimiento de la posición.
func _actualizar_lado() -> void:
	if jugador.has_method("mirada"):
		var m: Vector3 = jugador.call("mirada")
		m.y = 0.0
		if m.length() > 0.001:
			_lado = m.normalized()


func _balancear() -> void:
	if _visual == null:
		return
	_visual.position.y = sin(_t * TAU * BALANCEO_HZ) * BALANCEO_AMP_U
	_visual.rotation = Vector3(sin(_t * TAU * BALANCEO_HZ * 0.8) * INCLINACION_RAD, _t * GIRO_RAD_S, cos(_t * TAU * BALANCEO_HZ * 0.6) * INCLINACION_RAD)


## La cota a la que se posa el centro de la piedra: el suelo de su casilla (o, sobre vacío o fuera del mapa, la de los pies de la jugadora) más media piedra.
func _suelo_bajo(p: Vector3) -> float:
	var c: Vector2i = Terreno3D.celda_de(p)
	var base: float = Terreno3D.y_pies(c) if (Terreno3D.en_mapa(c) and not Terreno3D.es_vacio(c)) else _y_base
	if _sobre_agua(c):
		base = Terreno3D.superficie_agua(c)          # 19/12: sobre el agua se para en la superficie y ahí se hunde (`TierraHundida`)
	return base + TAMANO_U * 0.5


## 19/12/2026 (lámina 0 de tierra_identidad): ¿cae sobre agua de verdad (ni losa encima ni poza de la Coca)? Entonces se hunde en vez de romperse.
func _sobre_agua(c: Vector2i) -> bool:
	if not Terreno3D.en_mapa(c) or Terreno3D.plataformas_tierra.has(c) or not Terreno3D.es_agua(c):
		return false
	return lanz == null or not is_instance_valid(lanz) or not lanz.pozas_tapables.has(c)


## Llegó al suelo: el golpe de tierra de siempre a los enemigos de la casilla, los cascotes y fuera.
func _romper() -> void:
	estado = Estado.ROTA
	var c: Vector2i = Terreno3D.celda_de(global_position)
	if _sobre_agua(c):
		TierraHundida.hundir(lanz if (lanz != null and is_instance_valid(lanz)) else null, c, TAMANO_U, "losa")
		PlayLog.event("piedra_tierra_hundida", {"celda": [c.x, c.y]})
		if lanz != null and is_instance_valid(lanz):
			lanz.piedra_rota(self)
		queue_free()
		return
	if _encajar(c):
		return
	if _posar_en_plato(c):
		return
	var pie: Vector3 = Terreno3D.centro_de(c, global_position.y - TAMANO_U * 0.5)
	if lanz != null and is_instance_valid(lanz) and lanz.is_inside_tree() and hechizo != null and hechizo.fuente != null and Terreno3D.en_mapa(c):
		var hd: Hechizo = hechizo.copiar()
		hd.eventos = {}
		for obj in HechizoVivo.nodos_en(lanz, "combate3d", {c: true}):
			var radial: Vector3 = (obj as Node3D).global_position - pie
			radial.y = 0.0
			lanz._golpear(obj, hechizo.fuente, radial.normalized() if radial.length() > 0.01 else Vector3.FORWARD, (obj as Node3D).global_position, 0, false, pie, hd)
			dano_hecho += 1
		lanz._sonar_fase_v2("impacto", "tierra", "abajo", pie)
	var mundo: Node = get_parent()
	if mundo != null:
		var cascotes: Node3D = ImpactoTierraToy.crear(ImpactoTierraToy.Variante.GOLPE, Vector3.UP, Terreno3D.casilla * RADIO_ROTURA_CAS)
		mundo.add_child(cascotes)
		cascotes.global_position = pie
	PlayLog.event("piedra_tierra_rota", {"celda": [c.x, c.y], "golpeados": dano_hecho})
	if lanz != null and is_instance_valid(lanz):
		lanz.piedra_rota(self)
	queue_free()


## 19/12/2026 (tierra_identidad, lámina 1 «La piedra que se encaja», aceptada): si cae sobre una casilla de SIMA (vacío), se ENCAJA en el hueco y queda de paso: una losa de tierra
## a la cota del borde (los pies de la jugadora), que dura lo que una losa del tramo y se deshace igual. Devuelve true si se encajó (entonces ya no daña ni se rompe).
func _encajar(c: Vector2i) -> bool:
	if lanz == null or not is_instance_valid(lanz) or not lanz.is_inside_tree() or hechizo == null:
		return false
	if not Terreno3D.en_mapa(c) or not Terreno3D.es_vacio(c) or Terreno3D.plataformas_tierra.has(c) or lanz.losa_en_camino(c):
		return false
	var celdas: Array[Vector2i] = [c]
	lanz.levantar_plataforma_tierra(celdas, maxf(GlifoSuelo.vida_de(GlifoSuelo.Caso.PLATAFORMA_TIERRA, hechizo), GlifoSuelo.RELLENO_SIMA_MIN_S), _y_base, GlifoSuelo.TRAMO_EMERGE_S)   # la losa baja del tramo, no el escalón
	GlifoSuelo.efecto_asentar(lanz, c, _y_base)
	if get_parent() is Node3D:
		VfxPuzle3D.polvo(get_parent() as Node3D, Terreno3D.centro_de(c, _y_base) + Vector3(0.0, 0.1, 0.0), 0.7)
	lanz._sonar_fase_v2("impacto", "tierra", "abajo", Terreno3D.centro_de(c, _y_base))
	PlayLog.event("piedra_tierra_encaja", {"celda": [c.x, c.y]})
	estado = Estado.ROTA
	lanz.piedra_rota(self)
	queue_free()
	return true


## 20/12/2026 (tierra_identidad, láminas 5 «La balanza nivelada» y 6 «El ascensor de contrapeso», aceptadas): si cae en un PLATO (de una balanza, una cesta o el
## ascensor: nodos del grupo «plato_peso» con `plato_en(c)`), se QUEDA en él y PESA 1 (grupo `peso`) durante VIDA_EN_PLATO_S; los últimos segundos parpadea y se
## deshace en cascotes. Va colgada del plato, así que sube y baja con él. En cualquier otro sitio sigue rompiéndose al caer, como siempre.
const VIDA_EN_PLATO_S: float = 12.0
var peso_valor: int = 1
var _resta_plato: float = 0.0

func _posar_en_plato(c: Vector2i) -> bool:
	if not is_inside_tree():
		return false
	var nodo_plato: Node3D = null
	for p in get_tree().get_nodes_in_group("plato_peso"):
		if is_instance_valid(p) and p.has_method("plato_en"):
			var n: Variant = p.call("plato_en", c)
			if n is Node3D and is_instance_valid(n):
				nodo_plato = n as Node3D
				break
	if nodo_plato == null:
		return false
	estado = Estado.POSADA
	visible = true
	reparent(nodo_plato, true)
	position = Vector3(0.0, TAMANO_U * 0.45, 0.0)
	if _visual != null:
		_visual.position = Vector3.ZERO
	add_to_group("peso")
	_resta_plato = VIDA_EN_PLATO_S
	set_process(true)
	if lanz != null and is_instance_valid(lanz) and lanz.mundo is Node3D:
		VfxPuzle3D.polvo(lanz.mundo as Node3D, global_position - Vector3(0.0, TAMANO_U * 0.3, 0.0), 0.5)
	if lanz != null and is_instance_valid(lanz):
		lanz._sonar_fase_v2("impacto", "tierra", "abajo", global_position)
		lanz.piedra_rota(self)
	PlayLog.event("piedra_tierra_en_plato", {"celda": [c.x, c.y]})
	return true


func _process(delta: float) -> void:
	if estado != Estado.POSADA:
		return
	_resta_plato -= delta
	visible = _resta_plato > Lanzador3D.AVISO_CADUCA or int(_resta_plato * 6.0) % 2 == 0
	if _resta_plato > 0.0:
		return
	estado = Estado.ROTA
	remove_from_group("peso")
	var mundo: Node = lanz.mundo if (lanz != null and is_instance_valid(lanz)) else null
	if mundo != null:
		var cascotes: Node3D = ImpactoTierraToy.crear(ImpactoTierraToy.Variante.GOLPE, Vector3.UP, Terreno3D.casilla * RADIO_ROTURA_CAS * 0.6)
		mundo.add_child(cascotes)
		cascotes.global_position = global_position - Vector3(0.0, TAMANO_U * 0.45, 0.0)
	PlayLog.event("piedra_tierra_plato_deshecha", {"celda": [Terreno3D.celda_de(global_position).x, Terreno3D.celda_de(global_position).y]})
	queue_free()


## La roca de siempre (`TierraToy.MALLA_BOLA`, la más redonda del juego) a escala UNIFORME, con su material de tierra.
func _montar() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	var roca := MeshInstance3D.new()
	roca.name = "Roca"
	var m: Mesh = TierraToy.malla_roca(TierraToy.MALLA_BOLA)
	roca.mesh = m
	roca.material_override = TierraToy.material_roca()
	var a: AABB = m.get_aabb()
	var esc: float = TAMANO_U / maxf(maxf(a.size.x, maxf(a.size.y, a.size.z)), 0.001)
	roca.transform = TierraToy.centrar(m, Basis.from_scale(Vector3.ONE * esc), Vector3.ZERO)
	_visual.add_child(roca)
