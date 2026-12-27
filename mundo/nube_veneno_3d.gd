class_name NubeVeneno3D
extends Area3D

## LA NUBE DE VENENO (F4 de docs/PLAN_BASE_DATOS.md §6, 29/10, Juego): el estado `veneno` del mundo, el único DINÁMICO que nace de un hechizo ENEMIGO. Una nube tiene VIDA propia: nace, dura y se
## dispersa. Los números (daño, cuánto sigue envenenando, cuánto tarda el viento, cuánto el fuego, el radio del fuego) viven en la fila `veneno` de `estados_mundo.tsv`.
##
## DE DÓNDE NACE: de la bola del chamán al estallar (`BolaVeneno3D._caer`, 3 s), de la colmena quemada (`Colmena3D.arder`, 3 s) y de la pieza `; pieza <id> nube_veneno x y [vida=s] [radio=casillas]`
## de Puzle3D (`vida=0` = permanente hasta que el viento o el fuego la quiten). `NubeVeneno3D.crear(en, pos, vida, radio)`.
## QUÉ HACE: a quien entra (la jugadora si no `protegida("veneno")`; un enemigo si no `inmune_a("veneno")`: los goblins sí, el limo, el chamán y el gólem no) lo envenena con `dano_s` por segundo durante
## `sigue_s` s más (el `envenenar` que ya había). Se comprueba en horizontal (radio en CASILLAS) y con una altura parecida.
## EL VIENTO la empuja en su dirección durante `T_SOPLO` s y la dispersa: su vida baja a `dispersa_s` como mucho (`on_spell_hit` de viento y `push`). EL FUEGO la consume: su vida baja a `consume_s`;
## y cualquier casilla que PRENDA a ≤ `consume_casillas` de ella también (`EstadoZona3D._al_cambiar_suelo` → `quemar_en`). Es un reactivo de hechizos más (capa `Lanzador3D.CAPA_REACTIVO`).
## 18/11: `consume_propio_s` (−1 = la tabla) cambia SOLO para esa nube lo que tarda en consumirse cuando arde; lo pone el `Respiradero3D` (0,5 s) y esa nube, al arder, avisa a su `respiradero` (`prender`). Las nubes
## del chamán, la colmena y la pieza `nube_veneno` no lo tienen: siguen con `consume_s`.
## 18/11 (seta venenosa): `crece_s` > 0 hace que la nube NAZCA PEQUEÑA y se EXTIENDA desde su centro hasta `radio` en esos segundos (curva de salida rápida: `fraccion_radio`). El crecimiento es de la LÓGICA, no solo del dibujo:
## `radio_actual()` (casillas) es el que usan `dentro`, `cubre_celda`, `quemar_en` y la esfera de colisión (que se actualiza cada fotograma mientras crece). 0 = como siempre (nace a radio completo): las nubes del chamán,
## la colmena y la pieza `nube_veneno` no lo tienen. `ondas` pide a su dibujo los anillos que viajan desde el centro hasta el borde (solo las de respiradero). Se guardan (`crece_s`, `ondas`, `edad`).
## SE REGISTRA en `vivas` al entrar en el árbol: `EstadoZona3D.estados_en` dice que una casilla bajo una nube tiene `veneno`, y `a_dic` / `desde_dic` la guardan y la recrean.

signal disipada
signal envenenado_a(quien: Node)

const VIDA_DEFECTO: float = 6.0
const RADIO_DEFECTO: float = 1.0               ## casillas
const DERIVA: float = 1.4                      ## u/s a los que el viento la mueve mientras sopla
const T_SOPLO: float = 1.2                     ## s que sigue a la deriva tras un soplo
const ALTO_VERTICAL: float = 1.6               ## u de diferencia en altura a los que aún está «dentro»
const COLOR: Color = Color(0.45, 0.75, 0.25, 0.35)   ## (el dibujo usa los verdes de NubeVenenoVfx; se conserva por si algo lo lee)

## Las nubes vivas (en el árbol). Estático: lo lee `EstadoZona3D` sin conocerlas una a una.
static var vivas: Array = []

var vida: float = VIDA_DEFECTO                 ## s que le quedan (ignorado mientras `permanente`)
var vida_max: float = VIDA_DEFECTO
var radio: float = RADIO_DEFECTO               ## casillas
var permanente: bool = false
var ardiendo: bool = false
var deriva: Vector3 = Vector3.ZERO
var jugador: Jugador3D = null                  ## null = la del lanzador del nivel (`Botin.jugador_de`)
var envenenadas: int = 0                       ## veces que envenenó a la jugadora (las pruebas)
var envenenados: int = 0                       ## veces que envenenó a un enemigo
var consume_propio_s: float = -1.0             ## 18/11: lo que tarda ESTA nube en consumirse cuando arde (`quemar`, `quemar_en`, fuego a la nube). -1 = el de la tabla (`consume_s` de `veneno`); solo lo pone el respiradero
var respiradero: Node = null                   ## 18/11: la reja que la soltó (la avisa de que arde: el fuego a la nube prende el gas). null = las demás nubes (chamán, colmena, pieza `nube_veneno`)
var crece_s: float = 0.0                       ## 18/11: s que tarda en extenderse desde el centro hasta `radio` (0 = nace completa). Lo pone el respiradero (clave `crece=`)
var ondas: bool = false                        ## 18/11: su dibujo saca anillos que viajan del centro al borde (solo las nubes de respiradero)
var aspecto_druida: bool = false               ## 27/12: la nube del druida y de su seta sembrada se dibuja distinta (humo modelado y mancha en puntas); la lógica es la misma
var _esfera: SphereShape3D = null
var _soplo: float = 0.0
var _vfx: NubeVenenoVfx = null                 ## su dibujo (presentacion/vfx/toy/nube_veneno_vfx.gd): translucido, no toca la logica
var _edad: float = 0.0                          ## s desde que nacio (el dibujo brota desde el centro)
var _muerta: bool = false


## Crea una nube en `pos` (mundo) colgada de `en`. `p_vida` <= 0 = permanente. `p_radio` en casillas.
## `p_crece_s` > 0: nace pequeña y se extiende hasta `p_radio` en esos segundos; `p_ondas`: su dibujo lleva los anillos del origen (las dos las pone el respiradero; por defecto, la nube de siempre).
static func crear(en: Node, pos: Vector3, p_vida: float = VIDA_DEFECTO, p_radio: float = RADIO_DEFECTO, p_jugador: Jugador3D = null, p_crece_s: float = 0.0, p_ondas: bool = false) -> NubeVeneno3D:
	var n := NubeVeneno3D.new()
	n.name = "NubeVeneno"
	n.permanente = p_vida <= 0.0
	n.vida = p_vida if p_vida > 0.0 else 60.0
	n.vida_max = n.vida
	n.radio = maxf(p_radio, 0.05)
	n.jugador = p_jugador
	n.crece_s = maxf(p_crece_s, 0.0)
	n.ondas = p_ondas
	en.add_child(n)
	if n.is_inside_tree():
		n.global_position = pos
	else:
		n.position = pos
	return n


func _enter_tree() -> void:
	if not NubeVeneno3D.vivas.has(self):
		NubeVeneno3D.vivas.append(self)


func _exit_tree() -> void:
	NubeVeneno3D.vivas.erase(self)


func _ready() -> void:
	add_to_group("nube_veneno")
	collision_layer = Lanzador3D.CAPA_REACTIVO
	collision_mask = 0
	monitoring = false
	monitorable = true
	var forma := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = maxf(radio_actual() * Terreno3D.casilla, 0.02)
	_esfera = esfera
	forma.shape = esfera
	forma.position = Vector3(0.0, 0.8, 0.0)
	add_child(forma)
	_vfx = NubeVenenoVfx.new()
	_vfx.name = "Dibujo"
	add_child(_vfx)
	_vfx.montar(radio * Terreno3D.casilla, ondas)


func _process(delta: float) -> void:
	avanzar(delta)


## Un paso del reloj: deriva si sopla el viento, pierde vida, envenena a quien esté dentro y se desvanece al acabarse. Público para que las pruebas la lleven a mano.
func avanzar(dt: float) -> void:
	if _muerta:
		return
	if _soplo > 0.0:
		var t: float = minf(dt, _soplo)
		_soplo -= dt
		var p: Vector3 = _pos()
		_poner_pos(p + deriva * t)
	if not permanente:
		vida -= dt
		if vida <= 0.0:
			retirar()
			return
	_envenenar_dentro()
	_edad += dt
	if _esfera != null and crece_s > 0.0:
		_esfera.radius = maxf(radio_actual() * Terreno3D.casilla, 0.02)       # la colisión crece con la nube
	if not aspecto_druida and respiradero != null and is_instance_valid(respiradero) and respiradero.get("sembrada") == true:
		vestir_druida()          # la suelta una seta sembrada por un druida (el respiradero se apunta después de crearla)
	if _vfx != null:
		_vfx.avanzar(dt, _pos(), _edad, vida, vida_max, permanente, ardiendo, fraccion_radio() if crece_s > 0.0 else -1.0)


## Solo dibujo: la variante de veneno del druida. Las nubes del chamán, la colmena, el mapa y los respiraderos no cambian.
func vestir_druida() -> void:
	aspecto_druida = true
	if _vfx != null:
		_vfx.vestir_druida()


func _pos() -> Vector3:
	return global_position if is_inside_tree() else position


func _poner_pos(p: Vector3) -> void:
	if is_inside_tree():
		global_position = p
	else:
		position = p


## Envenena a la jugadora y a los enemigos que están dentro (cada fotograma: `envenenar` se queda con el mayor, no se acumula).
func _envenenar_dentro() -> void:
	var fila: Dictionary = BD.estado_mundo("veneno")
	var dps: float = float(fila.get("dano_s", 2))
	var sigue: float = float(fila.get("sigue_s", 3))
	var j: Jugador3D = jugador if jugador != null and is_instance_valid(jugador) else Botin.jugador_de(self)
	if j != null and not j.muerto and dentro(j.position) and not j.protegida("veneno"):
		j.envenenar(dps, sigue)
		envenenadas += 1
		envenenado_a.emit(j)
	if not is_inside_tree():
		return
	for g in get_tree().get_nodes_in_group("combate3d"):
		if not is_instance_valid(g) or bool(g.get("muerto")) or not dentro((g as Node3D).position):
			continue
		if g.has_method("inmune_a") and bool(g.call("inmune_a", "veneno")):
			continue
		if g.has_method("envenenar") and bool(g.call("envenenar", dps, sigue)):
			envenenados += 1
			envenenado_a.emit(g)


## Qué parte del radio final tiene ahora (0..1): 1 si no crece (`crece_s` = 0) o ya creció; si no, una curva de salida rápida (el gas sale a presión y se frena) sobre la edad.
func fraccion_radio() -> float:
	return NubeVeneno3D.fraccion_en(_edad, crece_s)


## La misma curva sin nube: la fracción del radio a los `edad` s de nacer con un crecimiento de `crece` s (las pruebas y la sala la usan).
static func fraccion_en(edad: float, crece: float) -> float:
	if crece <= 0.0:
		return 1.0
	var t: float = clampf(edad / crece, 0.0, 1.0)
	return 1.0 - (1.0 - t) * (1.0 - t)


## El radio de AHORA, en casillas: el final (`radio`) salvo mientras la nube se extiende. Es el que vale para envenenar, cubrir casillas, arder y colisionar.
func radio_actual() -> float:
	return radio * fraccion_radio()


## ¿Está el punto `p` (mundo) dentro de la nube? Horizontal a ≤ radio actual (en casillas) y a una altura parecida.
func dentro(p: Vector3) -> bool:
	var c: Vector3 = _pos()
	return Vector2(p.x - c.x, p.z - c.z).length() <= radio_actual() * Terreno3D.casilla and absf(p.y - c.y) <= ALTO_VERTICAL


## ¿Cubre la casilla `celda`? (el punto de la casilla más cercano al centro de la nube está dentro de su radio.)
func cubre_celda(celda: Vector2i) -> bool:
	var c: Vector3 = _pos()
	var lado: float = Terreno3D.casilla
	var x0: float = float(celda.x) * lado
	var z0: float = float(celda.y) * lado
	var cx: float = clampf(c.x, x0, x0 + lado)
	var cz: float = clampf(c.z, z0, z0 + lado)
	return Vector2(c.x - cx, c.z - cz).length() <= radio_actual() * Terreno3D.casilla


## ¿Hay alguna nube viva sobre `celda`?
static func cubre(celda: Vector2i) -> bool:
	for n in vivas:
		if is_instance_valid(n) and not (n as NubeVeneno3D)._muerta and (n as NubeVeneno3D).cubre_celda(celda):
			return true
	return false


## --- El viento y el fuego ---

## Un soplo: la mueve en `dir` (plano XZ) durante `T_SOPLO` s y la dispersa (su vida baja a `dispersa_s` como mucho).
func soplar(dir: Vector3) -> void:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.01 or _muerta:
		return
	deriva = d.normalized() * DERIVA
	_soplo = T_SOPLO
	var disp: float = float(BD.estado_mundo("veneno").get("dispersa_s", 8))
	permanente = false
	vida = minf(vida, disp)


## El fuego la consume: su vida baja a `segundos` como mucho (o a `consume_propio_s` si lo tiene) y arde (la presentación puede teñirla). Si la soltó un respiradero, le avisa de que el gas arde.
func quemar(segundos: float) -> void:
	if _muerta:
		return
	ardiendo = true
	permanente = false
	vida = minf(vida, segundos if consume_propio_s < 0.0 else consume_propio_s)
	if respiradero != null and is_instance_valid(respiradero) and respiradero.has_method("prender"):
		respiradero.call("prender")


## Las nubes a ≤ `casillas` casillas de `punto` arden y se consumen en `segundos`. Devuelve cuántas. Lo llama el suelo al prenderse (`EstadoZona3D`).
static func quemar_en(punto: Vector3, casillas: float, segundos: float) -> int:
	var n: int = 0
	for v in vivas.duplicate():
		if not is_instance_valid(v):
			continue
		var nube: NubeVeneno3D = v
		var c: Vector3 = nube._pos()
		if Vector2(c.x - punto.x, c.z - punto.z).length() <= casillas * Terreno3D.casilla + nube.radio_actual() * Terreno3D.casilla:
			nube.quemar(segundos)
			n += 1
	return n


## 22/12 (química, `agua_lava_gas`): el agua la arrastra al suelo en T_LAVA s, arda o no. La permanente de un mapa no: la quita el viento, como siempre. Devuelve si la ha lavado.
const QUIMICA = preload("res://mundo/quimica_entorno_3d.gd")
const T_LAVA: float = 0.8
func lavar() -> bool:
	if _muerta or permanente or vida <= T_LAVA or not QUIMICA.vale("agua_lava_gas"):
		return false
	ardiendo = false
	vida = T_LAVA
	if is_inside_tree() and get_parent() is Node3D:
		VfxReaccion3D.vapor(get_parent() as Node3D, _pos() + Vector3(0.0, 0.7, 0.0), 1.8)
	QUIMICA._apuntar("agua_lava_gas", _pos(), 1)
	return true


# --- Contrato con los hechizos (duck typing, como Colmena3D) ---

## 13/11 (tarea 11): por propiedades (`Materia.via`): el aire la empuja, el calor la quema.
func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	match Materia.via(Materia.de(hechizo if hechizo != null else rune_data)):
		"viento":
			soplar(direccion)
		"fuego":
			var fila: Dictionary = BD.estado_mundo("veneno")
			quemar_en(_pos(), float(fila.get("consume_casillas", 1.5)), float(fila.get("consume_s", 4)))
		"agua":
			lavar()


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	var e: String = Materia.via(Materia.de(hechizo if hechizo != null else rune_data))
	return not _muerta and (e == "viento" or e == "fuego" or (e == "agua" and not permanente and vida > T_LAVA and QUIMICA.vale("agua_lava_gas")))


func carried_element() -> RuneData:
	return null


func nivel_altura() -> int:
	return 1


## El contrato `push` (el viento del Lanzador empuja a quien lo implemente): lo mismo que un soplo.
func push(direccion: Vector3, _fuerza: float, _suelo: bool = false) -> void:
	soplar(direccion)


# --- Fin y guardado ---

func retirar() -> void:
	if _muerta:
		return
	_muerta = true
	NubeVeneno3D.vivas.erase(self)
	disipada.emit()
	if is_inside_tree():
		get_parent().remove_child(self)
	queue_free()


func a_dic() -> Dictionary:
	var p: Vector3 = _pos()
	var d: Dictionary = {"pos": [p.x, p.y, p.z], "vida": vida, "vida_max": vida_max, "radio": radio, "permanente": permanente, "ardiendo": ardiendo, "consume_propio_s": consume_propio_s,
		"crece_s": crece_s, "ondas": ondas, "edad": _edad}
	if aspecto_druida:
		d["druida"] = true
	return d


static func desde_dic(en: Node, d: Dictionary) -> NubeVeneno3D:
	var pv: Variant = d.get("pos", [])
	if not (pv is Array) or (pv as Array).size() < 3:
		return null                                  # una nube mal guardada no se recrea
	var pos: Array = pv
	var n: NubeVeneno3D = crear(en, Vector3(float(pos[0]), float(pos[1]), float(pos[2])), maxf(float(d.get("vida", VIDA_DEFECTO)), 0.1), float(d.get("radio", RADIO_DEFECTO)), null, float(d.get("crece_s", 0.0)), bool(d.get("ondas", false)))
	if n.crece_s > 0.0:
		n._edad = float(d.get("edad", n.crece_s))              # la que se está extendiendo sigue por donde iba (las normales, como siempre: el dibujo brota de nuevo)
	n.vida_max = float(d.get("vida_max", n.vida))
	n.permanente = bool(d.get("permanente", false))
	n.ardiendo = bool(d.get("ardiendo", false))
	n.consume_propio_s = float(d.get("consume_propio_s", -1.0))
	if bool(d.get("druida", false)):
		n.vestir_druida()
	return n
