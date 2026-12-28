extends Area3D
## 26/12/2026 (Pablo: «La cuerda debe quemarse también» y «si posicionalmente no llegas, no pasa nada»): LA SOGA QUE SE QUEMA DONDE LE DA EL FUEGO. Es la zona
## de golpe de una cuerda que cuelga o va por el aire: una caja fina a lo largo de cada tramo, a su altura de verdad. No hay cuerdas a prueba de fuego: la que
## no se puede quemar es porque queda alta o lejos, y eso lo decide el sitio donde está puesta.
##   · Se golpea la SOGA, no lo que cuelga de ella: el fuego contra el cubo, la cesta o el platillo no la quema.
##   · El agua la apaga mientras arde (`T_ARDE` s). Quemada, vuelve sola a los `T_VUELVE` s, como la mecha: ninguna sala se queda sin salida.
##   · No está en `Reactivo3D.GRUPO_ARDE` ni en «reactivo3d»: esos grupos se miran por casilla, sin altura, y una llama en el suelo la alcanzaría.
## La llevan `peso_colgante_3d.gd` (cesta, cubo y balanza) y `estructura_cuerda_3d.gd` (de la placa a la reja). Solo es la zona y el reloj: cada una dibuja
## la suya y decide qué pasa al romperse, con estas señales.

signal prendida
signal apagada
signal quemada
signal vuelve

static var ARDE: bool = true               ## false: como antes del 26/12, no arde ninguna de estas
const T_ARDE: float = 1.0
const T_VUELVE: float = 6.0
const GRUESO: float = 0.2                  ## u: lado de la caja de golpe (la soga se dibuja con 5 cm)
const CORTO: float = 0.12                  ## u: los tramos de rodear una polea no llevan caja

var ardiendo: bool = false
var rota: bool = false
var tramos: Array = []                     ## [[a, b]…] locales, los que tienen caja
var _t: float = 0.0
var _formas: Array = []


func _ready() -> void:
	name = "Soga"
	monitoring = false
	monitorable = true
	collision_mask = 0
	_poner_capa()


## Por dónde pasa la soga ahora (en local): se llama cada vez que se dibuja.
func poner(nuevos: Array) -> void:
	tramos = nuevos.filter(func(t: Array) -> bool: return (t[0] as Vector3).distance_to(t[1]) >= CORTO)
	while _formas.size() < tramos.size():
		var f := CollisionShape3D.new()
		f.shape = BoxShape3D.new()
		add_child(f)
		_formas.append(f)
	for i in range(_formas.size()):
		var f: CollisionShape3D = _formas[i]
		f.disabled = i >= tramos.size()
		if f.disabled:
			continue
		var a: Vector3 = tramos[i][0]
		var b: Vector3 = tramos[i][1]
		var y: Vector3 = (b - a).normalized()
		var x: Vector3 = (Vector3.UP.cross(y) if absf(y.y) < 0.99 else Vector3.RIGHT).normalized()
		(f.shape as BoxShape3D).size = Vector3(GRUESO, a.distance_to(b), GRUESO)
		f.transform = Transform3D(Basis(x, y, x.cross(y)).orthonormalized(), (a + b) * 0.5)


func can_burn() -> bool:
	return ARDE and not ardiendo and not rota


func ignite(_desde: Vector3 = Vector3.INF) -> void:
	if not can_burn():
		return
	ardiendo = true
	_t = 0.0
	prendida.emit()


func apagar() -> void:
	if ardiendo:
		ardiendo = false
		apagada.emit()


func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if not spell_reacts(rune_data, _direccion, hechizo):
		return
	if ardiendo:
		apagar()
	else:
		ignite()


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if rune_data == null:
		return false
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if Materia.calienta(m) or Materia.conduce(m):
		return can_burn()
	return ardiendo and (Materia.riega(m) or Materia.enfria(m))


## Un proyectil solo se para en ella si le hace algo; los demás pasan de largo (una soga es fina).
func acepta_proyectil(elemento: String) -> bool:
	if elemento in ["fuego", "rayo"]:
		return can_burn()
	return ardiendo and elemento in ["agua", "hielo"]


func _process(delta: float) -> void:
	if ardiendo:
		_t += delta
		if _t >= T_ARDE:
			ardiendo = false
			rota = true
			_t = 0.0
			_poner_capa()
			quemada.emit()
	elif rota:
		_t += delta
		if _t >= T_VUELVE:
			rota = false
			_poner_capa()
			vuelve.emit()


func _poner_capa() -> void:
	collision_layer = Lanzador3D.CAPA_REACTIVO if ARDE and not rota else 0
