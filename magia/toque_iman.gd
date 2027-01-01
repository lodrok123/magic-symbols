extends Node3D
## 31/12/2026 (Pablo: «que la bola tenga una imantación cuando un enemigo se acerca») · TOQUE CON BUSCAR: LA BOLA IMANTADA.
## El toque con Buscar no estalla al nacer: queda una bola flotando en la casilla de delante (`Lanzador3D.ajustar_toque`) y ESPERA. En cuanto hay un blanco al alcance (`Lanzador3D.blanco_de_toque`:
## en cualquier dirección, a `Hechizo.TOQUE_ALCANCE_CAS` de la BOLA) va hacia él a `Hechizo.TOQUE_IMAN_CAS_S` casillas por segundo, siguiéndolo, y al llegar hace ahí el toque de siempre.
## Si en el camino se le cruza una pared, o si nadie se acerca en `Hechizo.TOQUE_ESPERA_S` (más lo que dé la Permanencia), hace el toque donde esté. Con Carga, primero la Carga y después la bola.
## Aquí solo se decide DÓNDE y CUÁNDO: el golpe, el agua, el Pulso y lo demás son el `HechizoVivo` del toque, que se crea al llegar.
## Cuelga del `HechizoVivo` del lanzamiento (que cuenta en el linaje mientras la bola vive) y se va con él; la jugadora muerta o el cambio de nivel la apagan sin golpe.
## Lo que se ve es la bola de la mano (`FuegoToy` / `AguaToy`): la misma que se cargaba, o una igual si no había carga. Sin `class_name`: se usa por `preload`.

const GRUPO: StringName = &"bola_imantada"
const T_DE_LA_MANO_S: float = 0.15            ## lo que tarda la bola de la mano en llegar a su casilla (solo dibujo)

var vivo: HechizoVivo                         ## el del lanzamiento (el padre)
var lanz: Lanzador3D
var h: Hechizo
var desde: Vector2i                           ## la casilla en la que nació
var celda: Vector2i                           ## la casilla en la que está
var eje: Vector2i                             ## hacia dónde se lanzó
var pies: Vector2i                            ## la casilla desde la que se lanzó
var blanco: Node3D = null                     ## a quién va (null = esperando)
var bola: Node3D = null                       ## el toy
var espera_carga: float = 0.0
var espera: float = 0.0                       ## lo que le queda de esperar a alguien
var _suelo: Vector2i                          ## la última casilla con suelo por la que pasó (ahí cae si se para sobre un hueco)
var _altura_y: float = 0.0                    ## la `y` del lanzamiento (la del toque)
var _pos: Vector3
var _vuelo: float = 0.0
var _de_la_mano: Vector3 = Vector3.ZERO
var _t_mano: float = 0.0
var _mundo_de: int = 0
var _fin: bool = false


func empezar(v: HechizoVivo, donde: Dictionary, y: float, casilla_pies: Vector2i) -> void:
	vivo = v
	lanz = v.lanz
	h = v.h
	desde = donde["celda"]
	celda = desde
	_suelo = desde
	eje = GlifoSuelo.paso_de(donde["dir"])
	pies = casilla_pies
	_altura_y = y
	_mundo_de = HechizoVivo._id_mundo()
	espera_carga = h.retardo
	espera = Hechizo.TOQUE_ESPERA_S + h.permanencia
	_pos = _sitio(desde)
	add_to_group(GRUPO)
	set_physics_process(not v.manual)
	if espera_carga <= 0.0:
		_aparecer(true)


func _sitio(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c) + HechizoVivo.CENTRO_ENEMIGO_U)


func _physics_process(delta: float) -> void:
	avanzar(delta)


## Un paso de `dt` segundos (las pruebas y los laboratorios lo llaman a mano).
func avanzar(dt: float) -> void:
	if _fin:
		return
	var jug: Node = lanz.jugador if lanz != null and is_instance_valid(lanz.jugador) else null
	if (jug != null and jug.get("muerto") == true) or HechizoVivo._id_mundo() != _mundo_de:
		_apagar()                                          # sin golpe: ya no hay quien lo lance ni dónde
		return
	if espera_carga > 0.0:
		espera_carga -= dt
		if espera_carga > 0.0:
			return
		_aparecer(false)
	if blanco != null and not lanz.es_blanco_de_toque(h, blanco):
		blanco = null                                      # ha muerto, se ha encendido o ya no está: vuelve a mirar desde donde está
	if blanco != null and Terreno3D.altura_en(lanz.celda_de(blanco.global_position)) != Terreno3D.altura_en(desde):
		blanco = null
	if blanco == null:
		var frente := Vector3(float(eje.x), 0.0, float(eje.y))
		blanco = lanz.blanco_de_toque(h, celda, frente, pies)
	if blanco != null:
		_ir(dt)
	else:
		espera -= dt
		if espera <= 0.0:
			_estallar()
	_dibujar(dt)


func _ir(dt: float) -> void:
	_vuelo += dt
	var meta: Vector3 = blanco.global_position
	meta.y = _pos.y
	var falta: Vector3 = meta - _pos
	var paso: float = Hechizo.TOQUE_IMAN_CAS_S * Terreno3D.casilla * dt
	var llega: bool = falta.length() <= paso
	var nueva: Vector3 = meta if llega else _pos + falta.normalized() * paso
	var c: Vector2i = lanz.celda_de(nueva)
	if c != celda and not _puede_entrar(c, lanz.celda_de(meta)):
		_estallar()                                        # se le ha cruzado una pared: el toque, donde está
		return
	_pos = nueva
	celda = c
	if not Terreno3D.es_vacio(c):
		_suelo = c
	if llega or _vuelo >= Hechizo.LIM_VIDA_S:
		_estallar()


## ¿Puede pasar de su casilla a `c`? La misma regla que para elegir blanco: en el mapa, sin pared en medio (la casilla del blanco puede estar ocupada por él mismo), sin subir de nivel
## y sin colarse por el vértice de una esquina cerrada.
func _puede_entrar(c: Vector2i, del_blanco: Vector2i) -> bool:
	if not lanz.en_mapa(c) or Terreno3D.letra_de(c) == "#" or Terreno3D.altura_en(c) > Terreno3D.altura_en(desde):
		return false
	if not Terreno3D.linea_libre(lanz.centro_de(celda), lanz.centro_de(c), {del_blanco: true}):
		return false
	return not (absi(c.x - celda.x) == 1 and absi(c.y - celda.y) == 1 and Terreno3D.bloqueada(Vector2i(c.x, celda.y)) and Terreno3D.bloqueada(Vector2i(celda.x, c.y)))


## El toque de siempre en la casilla en la que está la bola.
func _estallar() -> void:
	_fin = true
	remove_from_group(GRUPO)
	_apagar_bola()
	var toque: Hechizo = h.copiar()
	toque.retardo = 0.0                                    # la Carga ya se esperó
	var sitio: Dictionary = lanz.colocar_toque_en(toque, desde, _suelo, eje, _altura_y)
	HechizoVivo.crear(toque, sitio["origen"], sitio["dir"], lanz, vivo.linaje, vivo.golpeados, vivo.manual, 0, {}, true)
	vivo._iman_acabado()


func _apagar() -> void:
	_fin = true
	remove_from_group(GRUPO)
	_apagar_bola()
	vivo._iman_acabado()


func _exit_tree() -> void:
	_apagar_bola()


## `al_lanzar`: solo entonces la bola de la mano es la suya. Si aparece después (Carga), lo que haya en la mano es ya el conjuro siguiente y no se toca (31/12, MS-1143).
func _aparecer(al_lanzar: bool) -> void:
	var elemento: String = h.elemento
	if lanz == null or lanz.mundo == null or not VfxToyJuego.usa_toy(elemento):
		return
	var r: float = VfxToyJuego._radio_carga(h)
	var vfx: VfxToyJuego = lanz.mundo.get_node_or_null("VfxToyJuego") as VfxToyJuego
	var dir := Vector3(float(eje.x), 0.0, float(eje.y))
	if vfx != null and al_lanzar:
		bola = vfx._tomar_carga(elemento)                  # la MISMA bola que se cargaba en la mano
	if bola != null:
		_de_la_mano = bola.global_position - _pos
		_t_mano = T_DE_LA_MANO_S
		bola.call("soltar", dir)
	else:
		bola = VfxToyJuego._instancia(elemento)
		bola.call("definir", FuegoToy.Figura.BOLA, r, r, r, true)
		lanz.mundo.add_child(bola)
		bola.global_position = _pos
		bola.call("lanzar", -1.0)
	_dibujar(0.0)


func _dibujar(dt: float) -> void:
	if bola == null or not is_instance_valid(bola) or not bola.is_inside_tree():
		return
	_t_mano = maxf(_t_mano - dt, 0.0)
	bola.global_position = _pos + _de_la_mano * (_t_mano / T_DE_LA_MANO_S)
	if blanco != null and is_instance_valid(blanco):
		var d: Vector3 = blanco.global_position - _pos
		d.y = 0.0
		if d.length() > 0.05:
			bola.look_at(bola.global_position + d.normalized(), Vector3.UP)


func _apagar_bola() -> void:
	if bola != null and is_instance_valid(bola) and not bola.is_queued_for_deletion() and bola.is_inside_tree():
		bola.call("morir")
	bola = null
