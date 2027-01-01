class_name PlataformaContrapeso3D
extends Node3D

## 20/12/2026 · EL ASCENSOR DE CONTRAPESO (tanda tierra_identidad, lámina 6, aceptada por Pablo; docs/MONTAJE_TIERRA_2026-12-19.md, F4).
## «La tierra es masa: pesa, empuja y aguanta.» Una plataforma de madera que lleva a la jugadora, atada por una cuerda a un PLATO de al lado:
##   · cuando lo que hay en el plato pesa `pide` (1) o más, el plato baja y la plataforma SUBE `niveles` (1) alturas; sin peso, baja despacio;
##   · el peso es el de la placa de peso (`Pulsador3D.peso_en_casilla`): lo del grupo `peso` (rocas 1/2/3, la piedra de la tierra sola que cae en el
##     plato —`PiedraTierra._posar_en_plato`—) y cualquier tierra de un hechizo en la casilla (1). La tierra se deshace: la plataforma baja sola;
##   · la cota de su casilla es la cara de arriba de la tabla (`Terreno3D.plataformas_tierra`, la que lee `y_pies`): la jugadora sube y baja con ella sin
##     más, y solo para arriba o abajo del todo (nunca queda entre dos alturas: la plataforma no se para a medias);
##   · `cornisa=<casillas>` levanta esas casillas a +`niveles` (`Terreno3D.fijar_altura`): la cornisa a la que lleva.
## El plato baja poco (HUNDE_PLATO) aunque la plataforma suba un nivel entero: un torno de dos radios en el eje de la polea, como el de los pesos colgantes.
## Señales `arriba` (llegó arriba del todo) y `abajo` (volvió al suelo); condición `arriba` (`en_lo_alto`).

signal arriba
signal abajo

const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const Assets = preload("res://objetos/mecanismos/assets_conjuntos.gd")

const VEL_SUBE: float = 1.0          ## u/s al subir (un nivel ≈ 1 s)
const VEL_BAJA: float = 0.45         ## u/s al bajar: despacio, que se vea venir
const ESPERA_BAJA_S: float = 0.5     ## sin peso, espera esto antes de bajar (un peso que entra y sale no la hace temblar)
const ALTO_TABLA: float = 0.08       ## u: la cara de arriba de la tabla en reposo, sobre el suelo del plato
const HUNDE_PLATO: float = 0.35      ## u que baja el plato con la plataforma arriba del todo
const ANCHO_TABLA: float = 0.86      ## de la casilla: la plataforma casi llena la casilla (se ve que se sube encima)
const ANCHO_PLATO: float = 0.6       ## de la casilla
const R_POLEA: float = 0.16
const COLOR_CUERDA: Color = Color(0.62, 0.47, 0.28)

var celda: Vector2i = Vector2i.ZERO
var plato: Vector2i = Vector2i(0, 1)
var pide: float = 1.0
var niveles: int = 1
var vel_sube: float = VEL_SUBE       ## 22/12: `vel=` de la pieza (más despacio, si hay que llegar corriendo a subirse)
var cornisa: Array[Vector2i] = []
var base_y: float = 0.0              ## suelo del plato (y la tabla en reposo, menos ALTO_TABLA)
var subida: float = 0.0              ## u que ha subido la tabla
var carga: float = 0.0               ## lo que pesa ahora lo del plato (pruebas)
var en_lo_alto: bool = false
var en_el_suelo: bool = true
var _espera: float = 0.0
var _tabla: Node3D = null
var _plato_n: Node3D = null
var _cuerdas: Array = []             ## [{"m": MeshInstance3D, "arriba": Vector3, "de": "tabla"|"plato", "dx": Vector3}]
var _mat_madera: Material = null
var _mat_hierro: Material = null
var _mat_piedra: Material = null
var _mat_cuerda: StandardMaterial3D = null


func preparar(p_celda: Vector2i, p: Dictionary) -> void:
	celda = p_celda
	var en: Variant = p.get("plato", [])
	plato = (en[0] as Vector2i) if en is Array and (en as Array).size() > 0 else celda + Vector2i(0, 1)
	pide = maxf(float(p.get("pide", 1.0)), 0.1)
	niveles = maxi(int(p.get("niveles", 1)), 1)
	vel_sube = clampf(float(p.get("vel", VEL_SUBE)), 0.1, 4.0)
	cornisa.clear()
	var co: Variant = p.get("cornisa", [])
	if co is Array:
		for c in co:
			cornisa.append(c as Vector2i)
	base_y = Terreno3D.y_pies(plato)
	position = Terreno3D.centro_de(celda, base_y)


func recorrido() -> float:
	return maxf(Terreno3D.ALTO_NIVEL * float(niveles) - ALTO_TABLA, 0.1)


## La cara de arriba de la tabla (lo que pisa la jugadora).
func cota() -> float:
	return base_y + ALTO_TABLA + subida


## El plato de `c` (o null): `PiedraTierra` cuelga ahí la piedra que cae en él, para que baje con el plato.
func plato_en(c: Vector2i) -> Node3D:
	return _plato_n if c == plato else null


func _ready() -> void:
	add_to_group("plato_peso")
	for c in cornisa:
		Terreno3D.fijar_altura(c, niveles)
	_mat_madera = Geo.comun("madera")
	_mat_hierro = Geo.comun("hierro")
	_mat_piedra = Geo.comun("piedra")
	_mat_cuerda = StandardMaterial3D.new()
	_mat_cuerda.albedo_color = COLOR_CUERDA
	_mat_cuerda.roughness = 0.95
	_montar()
	_poner_cota()
	set_process(true)


func _exit_tree() -> void:
	if Terreno3D.plataformas_tierra.get(celda, null) != null and absf(float(Terreno3D.plataformas_tierra[celda]) - cota()) < 0.01:
		Terreno3D.plataformas_tierra.erase(celda)


## Lo que pesa lo que hay en el plato: como la placa de peso (rocas por su `peso_valor`, otro «peso» 1) más 1 si hay tierra de un hechizo.
const Peso = preload("res://nucleo/peso_3d.gd")
func peso_en_plato() -> float:
	return float(Peso.en_casilla(get_tree(), plato)) if is_inside_tree() else 0.0      # 22/12: la cuenta común


func _process(delta: float) -> void:
	carga = peso_en_plato()
	var sube: bool = carga >= pide - 0.001
	if sube:
		_espera = ESPERA_BAJA_S
	else:
		_espera = maxf(0.0, _espera - delta)
	var antes: float = subida
	if sube:
		subida = minf(recorrido(), subida + vel_sube * delta)
	elif _espera <= 0.0:
		subida = maxf(0.0, subida - VEL_BAJA * delta)
	if subida != antes:
		_poner_cota()
		if antes == 0.0:
			Sfx.play(self, "placa_hunde")
			en_el_suelo = false
			PlayLog.event("ascensor_sube" if sube else "ascensor_baja", {"celda": [celda.x, celda.y], "carga": carga})
	if subida >= recorrido() - 0.0001 and not en_lo_alto:
		en_lo_alto = true
		Sfx.play(self, "derrumbe")
		PlayLog.event("ascensor_arriba", {"celda": [celda.x, celda.y]})
		arriba.emit()
	elif subida < recorrido() - 0.0001 and en_lo_alto:
		en_lo_alto = false
	if subida <= 0.0 and not en_el_suelo:
		en_el_suelo = true
		PlayLog.event("ascensor_abajo", {"celda": [celda.x, celda.y]})
		abajo.emit()


## La cota de la casilla para quien la pisa, la tabla, el plato y las cuerdas.
func _poner_cota() -> void:
	Terreno3D.plataformas_tierra[celda] = cota()
	if _tabla != null:
		_tabla.position.y = ALTO_TABLA + subida
	var f: float = subida / recorrido()
	if _plato_n != null:
		_plato_n.position.y = (Terreno3D.centro_de(plato, base_y) - global_position).y + ALTO_TABLA - HUNDE_PLATO * f
	for cu in _cuerdas:
		var d: Dictionary = cu
		var nodo: Node3D = _tabla if String(d["de"]) == "tabla" else _plato_n
		if nodo == null:
			continue
		var abajo_p: Vector3 = nodo.position + (d["dx"] as Vector3) + Vector3(0.0, 0.05, 0.0)
		_tender(d["m"] as MeshInstance3D, d["arriba"] as Vector3, abajo_p)


# ---------------------------------------------------------------------------------------------------------------------------------------
# Dibujo: la tabla de madera y el plato (la balsa de los conjuntos), un pórtico de madera con dos poleas sobre ellos y
# las cuerdas. Nada se estira: la balsa se escala igual en los tres ejes.

func _montar() -> void:
	var cas: float = Terreno3D.casilla
	var o_p: Vector3 = Terreno3D.centro_de(plato, base_y) - global_position
	o_p.y = 0.0
	_tabla = Node3D.new()
	_tabla.name = "Tabla"
	add_child(_tabla)
	# La balsa irregular quedaba bajo la losa en reposo. Tablones planos a la cota de apoyo.
	var ancho := cas * ANCHO_TABLA
	for i in range(7):
		var tabla := _caja(Vector3(ancho * 0.94, 0.13, ancho * 0.94 / 7.0 - 0.012), _mat_madera, _tabla)
		tabla.position = Vector3(0.0, -0.065, float(i - 3) * ancho * 0.94 / 7.0)
	# El mismo marco de bronce identifica el soporte móvil, con los cuatro remaches bajo los tirantes.
	var marco := preload("res://arte/bosque03/herrajes_placa.scn").instantiate() as Node3D
	var escala_marco := cas * ANCHO_TABLA * 0.42 / 1.05
	marco.scale = Vector3(escala_marco, 0.65, escala_marco)
	marco.position.y = -0.084
	_tabla.add_child(marco)
	_plato_n = _balsa(cas * ANCHO_PLATO, "Plato")
	_plato_n.position = o_p
	# el plato baja a un pozo poco hondo: un brocal de piedra a ras de suelo
	for i in range(4):
		var lado_b: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK][i]
		var piedra := _caja(Vector3(cas * 0.78, 0.12, 0.12) if absf(lado_b.z) > 0.5 else Vector3(0.12, 0.12, cas * 0.78), _mat_piedra, self)
		piedra.position = o_p + lado_b * cas * 0.39 + Vector3(0.0, 0.06, 0.0)
	# pórtico: dos postes en los lados de fuera (perpendicular a la línea tabla–plato) y una viga por encima de los dos
	var eje: Vector3 = o_p.normalized() if o_p.length() > 0.05 else Vector3.BACK
	var lado: Vector3 = eje.cross(Vector3.UP).normalized()
	var y_viga: float = ALTO_TABLA + recorrido() + 2.6
	var medio: Vector3 = o_p * 0.5
	var largo_viga: float = o_p.length() + cas * 0.7
	for s in [-1.0, 1.0]:
		var pie: Vector3 = medio + eje * (s * largo_viga * 0.5) + lado * (cas * 0.5)
		var poste := _caja(Vector3(0.22, y_viga + 0.1, 0.22), _mat_madera, self)
		poste.position = pie + Vector3(0.0, (y_viga + 0.1) * 0.5, 0.0)
		var zapata := _caja(Vector3(0.46, 0.14, 0.46), _mat_piedra, self)
		zapata.position = pie + Vector3(0.0, 0.07, 0.0)
	var a: Vector3 = medio - eje * largo_viga * 0.5 + lado * (cas * 0.5) + Vector3(0.0, y_viga, 0.0)
	var b: Vector3 = medio + eje * largo_viga * 0.5 + lado * (cas * 0.5) + Vector3(0.0, y_viga, 0.0)
	_viga(a, b, 0.18, _mat_madera)
	# brazos de la viga sobre el centro de la tabla y del plato, cada uno con su polea
	for centro in [Vector3.ZERO, o_p]:
		var desde: Vector3 = Vector3(centro.x, y_viga, centro.z) + lado * (cas * 0.5)
		var hasta: Vector3 = Vector3(centro.x, y_viga, centro.z)
		_viga(desde, hasta - lado * 0.05, 0.14, _mat_madera)
		var eje_p := Node3D.new()
		add_child(eje_p)
		eje_p.transform = Transform3D(Basis(eje, Vector3.DOWN, eje.cross(Vector3.DOWN)), hasta - Vector3(0.0, 0.3, 0.0))
		Geo.polea(eje_p, Vector3.ZERO, R_POLEA, _mat_hierro, true)
	# la cuerda de arriba, de polea a polea
	var cuerda_alta := MeshInstance3D.new()
	cuerda_alta.material_override = _mat_cuerda
	add_child(cuerda_alta)
	_tender(cuerda_alta, Vector3(0.0, y_viga - 0.3 + R_POLEA, 0.0), Vector3(o_p.x, y_viga - 0.3 + R_POLEA, o_p.z))
	# cuatro tirantes a la tabla (a sus esquinas) y uno al plato
	var y_polea: float = y_viga - 0.3 - R_POLEA
	for e in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
		_cuerda(Vector3(0.0, y_polea, 0.0) + (e as Vector3) * 0.04, "tabla", (e as Vector3) * cas * ANCHO_TABLA * 0.42)
	_cuerda(Vector3(o_p.x, y_polea, o_p.z), "plato", Vector3.ZERO)


func _cuerda(arriba_p: Vector3, de: String, dx: Vector3) -> void:
	var m := MeshInstance3D.new()
	m.material_override = _mat_cuerda
	add_child(m)
	_cuerdas.append({"m": m, "arriba": arriba_p, "de": de, "dx": dx})


func _tender(m: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var largo: float = a.distance_to(b)
	if largo < 0.01:
		m.visible = false
		return
	m.visible = true
	var cil := m.mesh as CylinderMesh
	if cil == null:
		cil = CylinderMesh.new()
		cil.top_radius = 0.028
		cil.bottom_radius = 0.028
		cil.radial_segments = 6
		m.mesh = cil
	cil.height = largo
	var dir: Vector3 = (b - a) / largo
	var x: Vector3 = Vector3.RIGHT if absf(dir.dot(Vector3.RIGHT)) < 0.95 else Vector3.FORWARD
	var z: Vector3 = x.cross(dir).normalized()
	m.transform = Transform3D(Basis(dir.cross(z).normalized(), dir, z), (a + b) * 0.5)


func _balsa(ancho: float, nombre: String) -> Node3D:
	var p := Node3D.new()
	p.name = nombre
	add_child(p)
	var balsa: Node3D = Assets.pieza(p, "balsa", ancho)
	if balsa != null:
		balsa.position.y = -(balsa.get_meta("caja") as AABB).size.y
	else:
		for i in range(5):
			var tabla := _caja(Vector3(ancho / 5.0 - 0.03, 0.08, ancho), _mat_madera, p)
			tabla.position = Vector3(-ancho * 0.5 + ancho * (float(i) + 0.5) / 5.0, -0.04, 0.0)
	return p


func _caja(tam: Vector3, mat: Material, padre: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	m.mesh = b
	m.material_override = mat
	padre.add_child(m)
	return m


func _viga(a: Vector3, b: Vector3, grosor: float, mat: Material) -> void:
	var largo: float = a.distance_to(b)
	if largo < 0.005:
		return
	var m := _caja(Vector3(grosor, grosor, largo), mat, self)
	var dir: Vector3 = (b - a) / largo
	var arriba_v: Vector3 = Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
	m.transform = Transform3D(Basis.looking_at(dir, arriba_v), (a + b) * 0.5)
