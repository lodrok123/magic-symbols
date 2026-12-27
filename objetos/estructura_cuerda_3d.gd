extends Node3D
## 16/12/2026 · ESTRUCTURA DE LA CUERDA de las placas de peso (Pablo: «crea una estructura para las cuerdas, eso no es un sistema con pesos y
## poleas», al ver la cuerda tirada por el suelo de PtRuinasPuzles). Sustituye a la cuerda por el suelo de `cuerda_polea_3d.gd` en las
## conexiones de cadena de PESO (las demás no llevan línea: regla de Pablo del 16/12). Se lee como un aparejo de verdad:
##   · Sobre la PLACA, un poste de madera con brazo (la horca de `PesoColgante3D`) y una polea colgada. La cuerda sale de una argolla en la placa,
##     sube recta a la polea y sigue por el aire: la placa es el peso que tira hacia abajo.
##   · La cuerda corre en el aire a `ALTO` u sobre el suelo (por encima de la cabeza). En cada giro de 90° del camino, un POSTE con una rueda
##     acostada (eje vertical) en lo alto, por el lado de dentro del giro; el poste va por el de fuera.
##   · Junto a la reja, una POLEA en una ménsula de hierro clavada al muro, encima del cerrojo: la cuerda la rodea y baja recta al cerrojo, del
##     que tira hacia arriba.
##   · Floja (en reposo), cada vano entre poleas hace barriga (`COMBA`); al pisar la placa se tensa entera a la vez, corre `RECORRIDO` y las
##     ruedas giran lo que corre por su garganta. La mueve `_tiro` de conexiones_puzle_3d.gd (`tirar`), como a la cuerda de antes.
## Las ruedas son las de `polea.glb` (Geo.polea); madera, hierro y piedra, los comunes de los mecanismos. Los postes no tienen colisión.
##   · 26/12 (Pablo: arden todas; lo que las guarda es dónde están): el fuego la quema donde le da (`soga_arde_3d.gd`). De un tiro desde el suelo solo se alcanza el
##     cabo que baja a la placa; lo demás va por encima de la cabeza. Quemada, la placa se queda sin tirar de nada y la cuerda vuelve a los 6 s.
##     La del bloque atado que cuelga en la sima (`hueco`) no arde: se quedaría flotando.
##   var e := ESTRUCTURA.new(); padre.add_child(e); e.montar(suelo, atada, normal, desde_placa)

const SOGA = preload("res://objetos/soga_arde_3d.gd")
const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")

const ALTO: float = 2.45                   ## u sobre el suelo más alto del camino: la cuerda horizontal
const SOBRE_CERROJO: float = 0.9           ## u mínimas entre lo alto del cerrojo y la cuerda horizontal
const R_POLEA: float = 0.16                ## radio de las poleas (garganta)
const R_CUERDA: float = 0.024
const RECORRIDO: float = 0.3               ## u que corre la cuerda al tensarse
const COMBA: float = 0.16                  ## u que cuelga el centro de un vano de 4 u, floja (proporcional al largo, con tope)
const COLOR_CUERDA: Color = Color(0.62, 0.47, 0.28)
const SIN_GIRO_MURO: float = 2.4           ## u (una casilla): el último giro, si queda más cerca del final, se quita (el último vano va en diagonal)
const FUERA_PLACA: float = 0.66            ## casillas del centro de la placa al poste (fuera de la losa)

## Muestras del eje (para las pruebas): {p (tenso), aire (true: no apoya en el suelo)}
var muestras: Array = []
var largo: float = 0.0
## Ruedas: {nodo (gira sobre su Z local), signo, radio, giro0, pie (la de la pared), placa (la de la placa)}
var ruedas: Array = []
var y_cuerda: float = 0.0                  ## altura (global) de la cuerda horizontal
var corre: float = 0.0
var _tenso: PackedVector3Array = PackedVector3Array()     ## eje tenso (vértices)
var _vanos: Array = []                     ## {i0, i1}: tramos horizontales entre ruedas que hacen barriga
var _eje: PackedVector3Array = PackedVector3Array()
var _malla: MeshInstance3D = null
var _f: float = 0.0
var _madera: Material = null
var _hierro: Material = null
var _piedra: Material = null
var _colgante: Node3D = null
var soga: Area3D = null                    ## 26/12: su zona de golpe y su reloj (null: no arde)
var _luz: OmniLight3D = null
const COLOR_ARDE: Color = PesoColgante3D.COLOR_ARDE
const ALTO_COLGANTE: float = 1.3          ## u: de los pies del bloque a donde se ata la cuerda (su argolla, arriba)


## `suelo`: el camino de la conexión por el suelo (globales), del activador al pie del muro (sin la subida vertical). `atada`: lo alto del cerrojo.
## `normal`: hacia la sala desde el muro de la reja. `desde_placa`: empieza en una placa (polea sobre ella); si no (rama de una T), empieza ya en el
## aire, atada con una argolla a la otra cuerda.
## 16/12 · `hueco` (centro de una casilla de vacío) y `colgante` (el bloque atado): la cuerda sale de lo alto del bloque y sube a una polea en un poste
## sobre la sima. Mientras el bloque se mueve o cae, el primer tramo lo sigue (`_process`).
func montar(suelo: Array, atada: Vector3, normal: Vector3, desde_placa: bool = true, hueco: Vector3 = Vector3.INF, colgante: Node3D = null) -> void:
	_colgante = colgante
	_madera = Geo.comun("madera")
	_hierro = Geo.comun("hierro")
	_piedra = Geo.comun("piedra")
	# camino en planta: sin repetidos ni puntos en línea; el último, bajo el cerrojo
	var xz: Array = []
	for q in suelo:
		var v := Vector3((q as Vector3).x, 0.0, (q as Vector3).z)
		if xz.is_empty() or v.distance_to(xz[xz.size() - 1]) > 0.05:
			xz.append(v)
	if hueco != Vector3.INF:
		xz[0] = Vector3(hueco.x, 0.0, hueco.z)       # la cuerda sale de la sima (el bloque no es un giro: sin poste junto a él)
	var fin := Vector3(atada.x, 0.0, atada.z)
	if xz.size() >= 2 and (xz[xz.size() - 1] as Vector3).distance_to(fin) < 0.6:
		xz[xz.size() - 1] = fin
	else:
		xz.append(fin)
	var k: int = 1
	while k < xz.size() - 1:
		var a: Vector3 = ((xz[k] as Vector3) - (xz[k - 1] as Vector3)).normalized()
		var b: Vector3 = ((xz[k + 1] as Vector3) - (xz[k] as Vector3)).normalized()
		if a.dot(b) > 0.99:
			xz.remove_at(k)
		else:
			k += 1
	# 16/12 · sin giro pegado al muro (a menos de `SIN_GIRO_MURO` del final): dos postes en la boca de la reja la enmarcaban como una horca.
	# La cuerda va por el aire: el último vano puede ir en diagonal hasta la polea del muro.
	if xz.size() > 2 and ((xz[xz.size() - 2] as Vector3).distance_to(fin) < SIN_GIRO_MURO):
		xz.remove_at(xz.size() - 2)
	var y_suelo: float = -INF
	for q in suelo:
		y_suelo = maxf(y_suelo, (q as Vector3).y)
	y_cuerda = maxf(y_suelo + ALTO, atada.y + SOBRE_CERROJO)
	var Y: float = y_cuerda
	var pts := PackedVector3Array()
	var d0: Vector3 = ((xz[1] as Vector3) - (xz[0] as Vector3)).normalized()
	var p0: Vector3 = xz[0]
	if desde_placa:
		var y_placa: float = (suelo[0] as Vector3).y + 0.14
		pts.append(Vector3(p0.x, y_placa, p0.z))
		var c0: Vector3 = p0 + d0 * R_POLEA + Vector3(0.0, Y - R_POLEA, 0.0)
		_arco(pts, c0, -d0, Vector3.UP - d0, Vector3.UP)
		_polea(c0, d0, Vector3.UP, false, {"placa": true})
		if hueco != Vector3.INF:
			_horca_sima(p0, (suelo[0] as Vector3), c0)
			pts[0] = _punto_colgante()
		else:
			_horca(p0, d0, c0, y_placa)
		var argolla := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.035
		t.outer_radius = 0.06
		argolla.mesh = t
		argolla.material_override = _hierro
		add_child(argolla)
		argolla.global_position = Vector3(p0.x, y_placa - 0.02, p0.z)
	else:
		pts.append(Vector3(p0.x, Y, p0.z))
	# giros
	for i in range(1, xz.size() - 1):
		var din: Vector3 = ((xz[i] as Vector3) - (xz[i - 1] as Vector3)).normalized()
		var dout: Vector3 = ((xz[i + 1] as Vector3) - (xz[i] as Vector3)).normalized()
		var esq: Vector3 = (xz[i] as Vector3) + Vector3(0.0, Y, 0.0)
		var c: Vector3 = esq + (dout - din) * R_POLEA
		_vanos.append(pts.size() - 1)
		_arco(pts, c, -dout, din - dout, din)
		_polea(c, din, Vector3.UP, true, {})
		_poste_esquina(xz[i], din, dout, c)
	# la pared: polea sobre el cerrojo, la cuerda baja recta
	var dl: Vector3 = ((xz[xz.size() - 1] as Vector3) - (xz[xz.size() - 2] as Vector3)).normalized()
	var ce: Vector3 = fin - dl * R_POLEA + Vector3(0.0, Y - R_POLEA, 0.0)
	_vanos.append(pts.size() - 1)
	_arco(pts, ce, Vector3.UP, Vector3.UP + dl, dl)
	pts.append(atada)
	_polea(ce, dl, Vector3.UP, false, {"pie": true})
	_mensula(ce, normal)
	_tenso = pts
	largo = 0.0
	for i in range(1, pts.size()):
		largo += pts[i - 1].distance_to(pts[i])
	muestras.clear()
	for p in pts:
		muestras.append({"p": p, "aire": true})
	_malla = MeshInstance3D.new()
	_malla.name = "Cuerda"
	_malla.material_override = Geo.material(COLOR_CUERDA)
	add_child(_malla)
	tirar(0.0)
	if hueco == Vector3.INF:
		_montar_soga(desde_placa)


func _montar_soga(desde_placa: bool) -> void:
	soga = SOGA.new()
	add_child(soga)
	var tramos: Array = []
	for i in range(1, _tenso.size()):
		tramos.append([to_local(_tenso[i - 1]), to_local(_tenso[i])])
	soga.call("poner", tramos)
	var mat: StandardMaterial3D = _malla.material_override
	soga.connect("prendida", func() -> void:
		mat.albedo_color = COLOR_ARDE.darkened(0.75)
		mat.emission_enabled = true
		mat.emission = COLOR_ARDE
		mat.emission_energy_multiplier = 1.0
		_luz = OmniLight3D.new()
		_luz.light_color = Color(1.0, 0.6, 0.3)
		_luz.omni_range = 3.0
		add_child(_luz)
		_luz.global_position = _tenso[0] + Vector3(0.0, 1.0 if desde_placa else 0.0, 0.0))
	soga.connect("apagada", _sin_llama)
	soga.connect("quemada", func() -> void:
		_sin_llama()
		_malla.visible = false)
	soga.connect("vuelve", func() -> void: _malla.visible = true)


func _sin_llama() -> void:
	var mat: StandardMaterial3D = _malla.material_override
	mat.albedo_color = COLOR_CUERDA
	mat.emission_enabled = false
	if _luz != null:
		_luz.queue_free()
		_luz = null


## Tres puntos de arco alrededor de la rueda de centro `c`: de `c + a·R` a `c + b·R` pasando por `c + m·R` (direcciones unitarias).
func _arco(pts: PackedVector3Array, c: Vector3, a: Vector3, m: Vector3, b: Vector3) -> void:
	var mm: Vector3 = (a.normalized() + b.normalized())
	if mm.length() < 0.01:
		mm = m
	pts.append(c + a.normalized() * R_POLEA)
	pts.append(c + mm.normalized() * R_POLEA)
	pts.append(c + b.normalized() * R_POLEA)


## Una rueda de polea en `c`. De pie (`acostada` false): la cuerda corre en el plano vertical que contiene `d`. Acostada: en el horizontal.
func _polea(c: Vector3, d: Vector3, _y: Vector3, acostada: bool, extra: Dictionary) -> void:
	var eje := Node3D.new()
	eje.name = "Polea"
	add_child(eje)
	var x: Vector3 = d.normalized()
	var z: Vector3 = Vector3.UP if acostada else x.cross(Vector3.UP).normalized()
	var y: Vector3 = z.cross(x).normalized()
	eje.global_transform = Transform3D(Basis(x, y, z), c)
	var portador: Node3D = Geo.polea(eje, Vector3.ZERO, R_POLEA + 0.025, _hierro, true)
	var r := {"nodo": portador, "signo": 1.0, "radio": R_POLEA, "giro0": portador.rotation.z, "pie": bool(extra.get("pie", false)), "placa": bool(extra.get("placa", false))}
	ruedas.append(r)
	# el perno de la rueda
	Geo.tubo(eje, Vector3(0, 0, -0.07), Vector3(0, 0, 0.07), 0.025, _hierro)


## Poste con brazo junto a la placa: la polea cuelga del brazo, encima de la placa.
func _horca(p0: Vector3, d0: Vector3, c0: Vector3, y_placa: float) -> void:
	var lado: Vector3 = d0.cross(Vector3.UP).normalized()
	var base: Vector3 = p0 + lado * (Terreno3D.casilla * FUERA_PLACA)
	base.y = Terreno3D.y_pies(Terreno3D.celda_de(base))
	var y_brazo: float = c0.y + R_POLEA + 0.32
	_viga(base, Vector3(base.x, y_brazo + 0.12, base.z), 0.22, _madera)
	_caja(Vector3(0.46, 0.14, 0.46), base + Vector3(0.0, 0.07, 0.0), _piedra)
	var a := Vector3(base.x, y_brazo, base.z)
	var b := Vector3(c0.x, y_brazo, c0.z) - lado * 0.1
	_viga(a + lado * 0.11, b, 0.16, _madera)
	_viga(Vector3(base.x, y_brazo - 0.7, base.z), a - lado * 0.6, 0.09, _madera)          # tornapunta
	_viga(Vector3(c0.x, y_brazo - 0.06, c0.z), Vector3(c0.x, c0.y + 0.03, c0.z), 0.05, _hierro)    # colgadero


## 16/12 · Poste al borde de la sima, a un lado del camino del bloque (que llega empujado desde `origen`), con el brazo sobre el centro del hueco.
func _horca_sima(hueco: Vector3, origen: Vector3, c0: Vector3) -> void:
	var cas: float = Terreno3D.casilla
	var empuje: Vector3 = Vector3(hueco.x - origen.x, 0.0, hueco.z - origen.z).normalized()
	var perp: Vector3 = empuje.cross(Vector3.UP).normalized()
	var base: Vector3 = Vector3.INF
	for lado in [perp, -perp]:
		var q: Vector3 = hueco - empuje * (cas * 0.56) + (lado as Vector3) * (cas * 0.44)
		var cq: Vector2i = Terreno3D.celda_de(q)
		if not Terreno3D.es_vacio(cq) and Terreno3D.letra_de(cq) != "#":
			base = q
			break
	if base == Vector3.INF:
		base = hueco - empuje * (cas * 0.56) + perp * (cas * 0.44)
	base.y = origen.y
	var y_brazo: float = c0.y + R_POLEA + 0.32
	_viga(base, Vector3(base.x, y_brazo + 0.12, base.z), 0.22, _madera)
	_caja(Vector3(0.46, 0.14, 0.46), base + Vector3(0.0, 0.07, 0.0), _piedra)
	var a := Vector3(base.x, y_brazo, base.z)
	var b := Vector3(c0.x, y_brazo, c0.z)
	var u: Vector3 = (b - a).normalized()
	_viga(a - u * 0.11, b + u * 0.1, 0.16, _madera)
	_viga(Vector3(base.x, y_brazo - 0.7, base.z), a + u * 0.6, 0.09, _madera)          # tornapunta
	_viga(Vector3(c0.x, y_brazo - 0.06, c0.z), Vector3(c0.x, c0.y + 0.03, c0.z), 0.05, _hierro)


func _punto_colgante() -> Vector3:
	return _colgante.global_position + Vector3(0.0, ALTO_COLGANTE, 0.0)


func _process(_delta: float) -> void:
	if _colgante == null or not is_instance_valid(_colgante) or _tenso.is_empty():
		return
	var p: Vector3 = _punto_colgante()
	if p.distance_to(_tenso[0]) > 0.004:
		_tenso[0] = p
		tirar(_f)


## Poste de esquina por el lado de FUERA del giro, con un brazo corto hasta encima de la rueda.
func _poste_esquina(esq: Vector3, din: Vector3, dout: Vector3, c: Vector3) -> void:
	var fuera: Vector3 = (din - dout).normalized()
	var y0: float = Terreno3D.y_pies(Terreno3D.celda_de(esq + fuera * 0.45))
	var base: Vector3 = esq + fuera * 0.45
	base.y = y0
	var y_brazo: float = c.y + 0.3
	_viga(base, Vector3(base.x, y_brazo + 0.1, base.z), 0.2, _madera)
	_caja(Vector3(0.42, 0.13, 0.42), base + Vector3(0.0, 0.065, 0.0), _piedra)
	_viga(Vector3(base.x, y_brazo, base.z), Vector3(c.x, y_brazo, c.z), 0.14, _madera)
	_viga(Vector3(c.x, y_brazo - 0.06, c.z), Vector3(c.x, c.y + 0.07, c.z), 0.05, _hierro)


## Ménsula de hierro desde el muro (detrás del cerrojo) hasta encima de la polea de la pared.
func _mensula(ce: Vector3, normal: Vector3) -> void:
	var n: Vector3 = Vector3(normal.x, 0.0, normal.z).normalized()
	var y_m: float = ce.y + R_POLEA + 0.25
	var muro := Vector3(ce.x, y_m, ce.z) - n * 0.35
	_viga(muro, Vector3(ce.x, y_m, ce.z) + n * 0.05, 0.07, _hierro)
	_viga(muro - Vector3(0.0, 0.45, 0.0), Vector3(ce.x, y_m, ce.z) - n * 0.08, 0.05, _hierro)     # tirante
	_caja(Vector3(0.22, 0.3, 0.06), muro + Vector3(0.0, -0.1, 0.0), _hierro)                       # placa clavada al muro
	_viga(Vector3(ce.x, y_m, ce.z), Vector3(ce.x, ce.y + 0.07, ce.z), 0.045, _hierro)


## 0..1: lo que ha tirado el peso. Floja (0), cada vano cuelga; tensa (1), recta. Las ruedas giran lo que corre la cuerda.
func tirar(f: float) -> void:
	_f = clampf(f, 0.0, 1.0)
	corre = _f * RECORRIDO
	for r in ruedas:
		(r["nodo"] as Node3D).rotation.z = float(r["giro0"]) + float(r["signo"]) * corre / float(r["radio"])
	_eje = PackedVector3Array()
	for i in range(_tenso.size()):
		_eje.append(_tenso[i])
		if _vanos.has(i) and i + 1 < _tenso.size():
			var a: Vector3 = _tenso[i]
			var b: Vector3 = _tenso[i + 1]
			var l: float = a.distance_to(b)
			var comba: float = minf(COMBA * l / 4.0, 0.3) * (1.0 - _f)
			var n: int = maxi(2, ceili(l / 0.25))
			for j in range(1, n):
				var t: float = float(j) / n
				_eje.append(a.lerp(b, t) - Vector3(0.0, comba * 4.0 * t * (1.0 - t), 0.0))
	var local := PackedVector3Array()
	for p in _eje:
		local.append(to_local(p))
	_malla.mesh = Geo.cuerda(local, R_CUERDA)


func eje_actual() -> PackedVector3Array:
	return _eje


## El eje tenso, con los mismos puntos que el actual (para comparar uno a uno).
func eje_tenso() -> PackedVector3Array:
	var f0: float = _f
	tirar(1.0)
	var r: PackedVector3Array = _eje.duplicate()
	tirar(f0)
	return r


func _viga(a: Vector3, b: Vector3, grueso: float, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(grueso, 1.0, grueso)
	m.mesh = bx
	m.material_override = mat
	add_child(m)
	var d: Vector3 = b - a
	if d.length() < 0.001:
		m.visible = false
		return
	var y: Vector3 = d.normalized()
	var x: Vector3 = Vector3.UP.cross(y) if absf(y.y) < 0.99 else Vector3.RIGHT
	x = x.normalized()
	m.global_transform = Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3(1.0, d.length(), 1.0)), (a + b) * 0.5)


func _caja(tam: Vector3, pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = tam
	m.mesh = bx
	m.material_override = mat
	add_child(m)
	m.global_position = pos
