class_name CuerdaPolea3D
extends Node3D
## 7/12/2026 · CUERDA CON POLEAS de las conexiones de cadena (placa o botón → cerrojo). Pablo: «integra también las poleas con cuerdas, haz
## que quede realista». Sustituye a los eslabones que se deslizaban por el surco.
##   · La cuerda va por el FONDO del surco (rectos y codos de `AcueductoMeshy`). En cada giro de 90° del suelo la cuerda abraza una RUEDA
##     de polea acostada (la rueda de `polea.glb`, eje vertical, con su perno), metida en la esquina de dentro del codo: es por donde tira.
##   · Al pie del muro, la POLEA entera (`polea.glb`, de pie, la base hundida en el suelo): la cuerda llega por el suelo, la rodea por
##     debajo y sube recta hasta el cerrojo, del que tira.
##   · Destensada, la cuerda culebrea un poco dentro del surco y hace barriga en la subida. Funciona CON PESO (7/12, Pablo): al pisar la
##     placa, su peso tira de la cuerda ENTERA a la vez (no estira: nada de frente que avanza como el agua), corre `RECORRIDO` hacia el
##     activador, cada rueda gira lo que corre por su garganta y el cerrojo sube. Al soltarse, el peso del cerrojo la devuelve: cae
##     acelerando y rebota un poco (`tirar`, movido por `_tiro` en conexiones_puzle_3d.gd). `poner` (por frentes) queda para las pruebas.
## La cuerda es una malla propia (un tubo a lo largo del camino) con un sombreador de tres cabos retorcidos que corren con ella.
##   var c := CuerdaPolea3D.new(); padre.add_child(c); c.montar(puntos, normal); c.poner(tensa, suelta)   (0..1 del largo)

const RADIO: float = 0.022                 ## u: grosor de la cuerda (la casilla mide 2,3; la jugadora ~1)
const LADOS: int = 8
const R_ESQUINA: float = 0.13              ## u: radio por donde la cuerda abraza la rueda de una esquina (eje de la cuerda)
const R_PIE: float = 0.15                  ## u: lo mismo en la polea del pie del muro
const HOLGURA: float = 0.035               ## u: culebreo de lado, destensada, dentro del surco (su canal deja ±0,067)
const BARRIGA: float = 0.07                ## u: barriga de la subida, destensada, hacia la sala
const ONDA: float = 0.9                    ## u: largo de cada culebreo
const RECORRIDO: float = 0.3               ## u: lo que corre la cuerda al tensarse (la holgura que recoge)
const FRENTE: float = 0.6                  ## u: lo que tarda en enderezarse detrás del frente de tensión
const ALTO_SUELO: float = 0.006            ## u: la cuerda apoya en el fondo del canal (a ras del suelo)
const COLOR_CABO: Color = Color(0.62, 0.47, 0.28)       ## la cuerda del juego (`Cuerda3D.COLOR_ENTERA`), algo más clara
const COLOR_SURCO: Color = Color(0.36, 0.27, 0.16)

## Muestras del eje de la cuerda TENSA: {p, l (u desde el activador), lado (hacia dónde se aparta destensada), onda (0 = nada; sin(n·π·t))}
var muestras: Array = []
var largo: float = 0.0
## Ruedas: {nodo (la rueda, gira sobre su X local), signo, radio (u, eje de la cuerda), centro, eje (global), pie (bool)}
var ruedas: Array = []
var tensa: float = 0.0                     ## 0..1: hasta dónde llega la tensión desde el activador
var suelta: float = 0.0                    ## 0..1: hasta dónde ha vuelto la holgura (al soltarse)
var corre: float = 0.0                     ## u que ha corrido la cuerda hacia el activador
var _malla: MeshInstance3D = null
var _mat: ShaderMaterial = null
var _eje_cuerda: PackedVector3Array = PackedVector3Array()   ## el eje de ahora (para las pruebas)
var _piezas: Array = []                    ## {inv (global -> GLB), t (GLB -> global), rejilla} de cada recto y codo del surco


## `pts`: el camino de la conexión (globales; en el suelo y, al final, la subida vertical) cuyo ÚLTIMO punto es donde se ata la cuerda (el
## cerrojo). `normal`: hacia la sala (la barriga de la subida). `surco`: el nodo de `AcueductoMeshy.tender_surco` (la cuerda apoya en el fondo
## de verdad de su canal, medido en su `rejilla`: el de Meshy no es plano).
func montar(pts: Array, normal: Vector3, surco: Node3D = null) -> void:
	_piezas.clear()
	if surco != null:
		for pz in surco.get_children():
			var n3: Node3D = pz as Node3D
			var nombre: String = "surco_codo" if n3.scene_file_path.get_file().begins_with("surco_codo") else "surco_recto"
			if n3.has_meta("rejilla_de"):
				nombre = String(n3.get_meta("rejilla_de"))
			_meter_pieza(n3, nombre)
	for h in get_children():
		h.queue_free()
	muestras.clear()
	ruedas.clear()
	var p: Array = []
	for k in range(pts.size()):
		var q: Vector3 = pts[k]
		var subida_final: bool = k == pts.size() - 1
		p.append(q if subida_final else q + Vector3(0.0, RADIO + ALTO_SUELO - 0.01, 0.0))
	p = _sin_repetidos(p)
	if p.size() < 2:
		return
	# Esquinas: rueda acostada en los giros de 90° del suelo, la polea entera donde el suelo pasa a la subida. En lo demás (una bajada),
	# la cuerda dobla sin rueda.
	var tramos: Array = []                 # [desde, hasta] rectos entre ruedas
	var arcos: Array = []                  # por esquina con rueda: {c, r, din, dout, t1, t2, pie}
	var desde: Vector3 = p[0]
	for i in range(1, p.size() - 1):
		var v: Vector3 = p[i]
		var din: Vector3 = (v - (p[i - 1] as Vector3)).normalized()
		var dout: Vector3 = ((p[i + 1] as Vector3) - v).normalized()
		var l_in: float = v.distance_to(p[i - 1])
		var l_out: float = v.distance_to(p[i + 1])
		var giro_suelo: bool = absf(din.y) < 0.1 and absf(dout.y) < 0.1 and absf(din.dot(dout)) < 0.2
		var al_pie: bool = i == p.size() - 2 and dout.y > 0.9 and absf(din.y) < 0.1
		if not giro_suelo and not al_pie:
			tramos.append([desde, v])
			desde = v
			continue
		var r: float = minf(R_PIE if al_pie else R_ESQUINA, 0.45 * minf(l_in, l_out))
		var a := {"c": v - din * r + dout * r, "r": r, "din": din, "dout": dout, "t1": v - din * r, "t2": v + dout * r, "pie": al_pie}
		# la rueda a la altura de la cuerda apoyada en el fondo de verdad (en ruinas el fondo de Meshy sube hasta 3 cm)
		var y_f: float = _fondo(a["t1"])
		if not al_pie:
			var y_f2: float = _fondo(a["t2"])
			if is_finite(y_f2):
				y_f = y_f2 if not is_finite(y_f) else maxf(y_f, y_f2)
		if is_finite(y_f):
			var dy := Vector3(0.0, y_f + RADIO + 0.002 - (a["t1"] as Vector3).y, 0.0)
			for key in ["c", "t1", "t2"]:
				a[key] = (a[key] as Vector3) + dy
		tramos.append([desde, a["t1"]])
		tramos.append(a)
		desde = a["t2"]
	tramos.append([desde, p[p.size() - 1]])
	# Muestras: rectos cada 4 cm, arcos cada 7,5°.
	var l_acum: float = 0.0
	for tr in tramos:
		if tr is Dictionary:
			var a: Dictionary = tr
			var c: Vector3 = a["c"]
			var r2: float = a["r"]
			if muestras.is_empty():
				muestras.append({"p": a["t1"], "l": 0.0, "lado": Vector3.ZERO, "t": 0.0, "n": 0.0})
			for j in range(1, 13):
				var th: float = PI * 0.5 * float(j) / 12.0
				var q: Vector3 = c - (a["dout"] as Vector3) * r2 * cos(th) + (a["din"] as Vector3) * r2 * sin(th)
				l_acum += q.distance_to((muestras[muestras.size() - 1] as Dictionary)["p"])
				muestras.append({"p": q, "l": l_acum, "lado": Vector3.ZERO, "t": 0.0, "n": 0.0, "aire": true})
			_poner_rueda(a)
			continue
		var a0: Vector3 = tr[0]
		var a1: Vector3 = tr[1]
		var lt: float = a0.distance_to(a1)
		if lt < 0.0005:
			continue
		var d: Vector3 = (a1 - a0) / lt
		var vertical: bool = absf(d.y) > 0.9
		var lado: Vector3 = normal.normalized() if vertical else Vector3.UP.cross(d).normalized()
		var ondas: float = 0.0
		if lt > 0.3:
			ondas = 1.0 if vertical else maxf(1.0, roundf(lt / ONDA))
		var n_m: int = maxi(1, ceili(lt / 0.04))
		for j in range(0 if muestras.is_empty() else 1, n_m + 1):
			var t: float = float(j) / float(n_m)
			var q: Vector3 = a0.lerp(a1, t)
			if not muestras.is_empty():
				l_acum += q.distance_to((muestras[muestras.size() - 1] as Dictionary)["p"])
			muestras.append({"p": q, "l": l_acum, "lado": lado * (BARRIGA if vertical else HOLGURA), "t": t, "n": ondas, "aire": vertical})
	largo = l_acum
	_mat = ShaderMaterial.new()
	_mat.shader = _sombreador()
	_mat.set_shader_parameter("color_cabo", COLOR_CABO)
	_mat.set_shader_parameter("color_surco", COLOR_SURCO)
	_malla = MeshInstance3D.new()
	_malla.name = "Cuerda"
	_malla.material_override = _mat
	add_child(_malla)
	poner(0.0, 0.0)


## La rueda de una esquina (acostada, con su perno) o la polea entera del pie del muro.
func _poner_rueda(a: Dictionary) -> void:
	if not AcueductoMeshy.hay("polea"):
		return
	var mp: Dictionary = AcueductoMeshy.m("polea")
	var r: float = a["r"]
	var k: float = (r - RADIO) / float(mp["garganta_radio"])       # la cuerda apoya en la garganta
	var c: Vector3 = a["c"]
	var eje: Vector3 = (a["din"] as Vector3).cross(a["dout"] as Vector3).normalized()     # eje de giro (vertical en el suelo)
	var po: Node3D = AcueductoMeshy.pieza("polea")
	var rueda: Node3D = po.find_child("rueda", true, false) as Node3D
	var base: Node3D
	if bool(a["pie"]):
		# la polea entera, de pie (su Y arriba), el eje de la rueda (su X) a lo ancho del giro; la base queda hundida
		add_child(po)
		var bx: Vector3 = eje
		var b := Basis(bx, Vector3.UP, bx.cross(Vector3.UP).normalized())
		var rc: Vector3 = AcueductoMeshy.v3(mp["rueda_centro"])
		po.global_transform = Transform3D(b.scaled(Vector3(k, k, k)), c - b * (rc * k))
		base = po
	else:
		# solo la rueda, acostada (su X = vertical), con un perno de hierro que la atraviesa
		base = Node3D.new()
		base.name = "RuedaEsquina"
		add_child(base)
		var bx2: Vector3 = Vector3.UP
		var bz2: Vector3 = (a["din"] as Vector3)
		base.global_transform = Transform3D(Basis(bx2, bz2.cross(bx2).normalized(), bz2).scaled(Vector3(k, k, k)), c)
		if rueda != null:
			rueda.owner = null
			rueda.get_parent().remove_child(rueda)
			base.add_child(rueda)
			rueda.position = Vector3.ZERO
			rueda.rotation = Vector3.ZERO
		po.queue_free()
		var perno := MeshInstance3D.new()
		perno.name = "Perno"
		var cil := CylinderMesh.new()
		cil.top_radius = 0.045
		cil.bottom_radius = 0.045
		cil.height = 0.55
		cil.radial_segments = 10
		perno.mesh = cil
		var hierro := StandardMaterial3D.new()
		hierro.albedo_color = Color(0.2, 0.2, 0.22)
		hierro.metallic = 0.6
		hierro.roughness = 0.55
		perno.material_override = hierro
		perno.rotation = Vector3(0.0, 0.0, PI * 0.5)          # el cilindro (Y) a lo largo del eje de la rueda (X local)
		base.add_child(perno)
	if rueda == null:
		return
	# hacia dónde gira cuando la cuerda corre hacia el activador (-din en el punto donde llega)
	var r_vec: Vector3 = (a["t1"] as Vector3) - c
	var w: Vector3 = r_vec.cross(-(a["din"] as Vector3))
	var eje_rueda: Vector3 = (base.global_basis.x).normalized()
	ruedas.append({"nodo": rueda, "signo": signf(w.dot(eje_rueda)), "radio": r, "centro": c, "eje": eje, "pie": bool(a["pie"]),
			"giro0": rueda.rotation.x})


static func _sin_repetidos(p: Array) -> Array:
	var r: Array = [p[0]]
	for k in range(1, p.size()):
		if (p[k] as Vector3).distance_to(r[r.size() - 1]) > 0.01:
			r.append(p[k])
	return r


## `p_tensa`: hasta dónde ha llegado la tensión (0..1 del largo, desde el activador); `p_suelta`: hasta dónde ha vuelto la holgura al
## soltarse (0 = nada). Rehace la malla, corre la cuerda y gira las ruedas.
func poner(p_tensa: float, p_suelta: float) -> void:
	tensa = clampf(p_tensa, 0.0, 1.0)
	suelta = clampf(p_suelta, 0.0, 1.0)
	if muestras.size() < 2 or _malla == null:
		return
	var l_t: float = tensa * largo
	var l_s: float = suelta * largo
	_eje_cuerda.resize(muestras.size())
	for i in range(muestras.size()):
		var m: Dictionary = muestras[i]
		var q: Vector3 = m["p"]
		if float(m["n"]) > 0.0:
			var l: float = m["l"]
			# 1 = destensada: por delante del frente de tensión, o por detrás del de la holgura que vuelve
			var flojo: float = smoothstep(l_t, l_t + FRENTE, l) if tensa < 1.0 else 0.0
			if suelta > 0.0:
				flojo = maxf(flojo, 1.0 - smoothstep(l_s - FRENTE, l_s, l))
			if tensa >= 1.0 and suelta <= 0.0:
				flojo = 0.0
			# (7/12: sobre una T o un puente, quieta en el centro del canal: su canal no es el del recto)
			if not _junto_a_pieza(q):
				q += (m["lado"] as Vector3) * sin(float(m["n"]) * PI * float(m["t"])) * flojo
		if not bool(m.get("aire", false)):
			var y_f: float = _fondo(q)
			if is_finite(y_f):
				q.y = y_f + RADIO + 0.002                # apoyada en el fondo del canal
		_eje_cuerda[i] = q
	# lo que ha corrido: la holgura recogida (la parte ya tensa)
	var recogido: float = tensa if suelta <= 0.0 else maxf(0.0, tensa - suelta)
	corre = RECORRIDO * recogido
	_mat.set_shader_parameter("corre", corre)
	for rd in ruedas:
		(rd["nodo"] as Node3D).rotation.x = float(rd["giro0"]) + float(rd["signo"]) * corre / maxf(float(rd["radio"]), 0.01)
	_malla.mesh = _tubo(_eje_cuerda)


## 7/12 (Pablo: «las cuerdas deben funcionar con peso, no tiene sentido que actúen como agua»): la cuerda no se tensa por tramos sino
## ENTERA A LA VEZ, porque no estira. `f` (0..1) es lo que ha tirado el peso: 0 = floja, 1 = tensa y recta; corre `RECORRIDO · f` y las
## ruedas giran con ella. Quien mueve `f` es la conexión (`_tiro`): el peso de la placa tira; al soltarse, el peso del cerrojo la devuelve.
func tirar(f: float) -> void:
	f = clampf(f, 0.0, 1.0)
	tensa = f
	suelta = 0.0
	if muestras.size() < 2 or _malla == null:
		return
	var flojo: float = 1.0 - smoothstep(0.0, 1.0, f)
	_eje_cuerda.resize(muestras.size())
	for i in range(muestras.size()):
		var m: Dictionary = muestras[i]
		var q: Vector3 = m["p"]
		if float(m["n"]) > 0.0 and not _junto_a_pieza(q):
			q += (m["lado"] as Vector3) * sin(float(m["n"]) * PI * float(m["t"])) * flojo
		if not bool(m.get("aire", false)):
			var y_f: float = _fondo(q)
			if is_finite(y_f):
				q.y = y_f + RADIO + 0.002
		_eje_cuerda[i] = q
	corre = RECORRIDO * f
	_mat.set_shader_parameter("corre", corre)
	for rd in ruedas:
		(rd["nodo"] as Node3D).rotation.x = float(rd["giro0"]) + float(rd["signo"]) * corre / maxf(float(rd["radio"]), 0.01)
	_malla.mesh = _tubo(_eje_cuerda)


var _centros_quietos: Array = []          ## 7/12: centros de la T y el puente (sin culebreo a menos de 1,2 u)


func _junto_a_pieza(q: Vector3) -> bool:
	for c in _centros_quietos:
		if Vector2(q.x - (c as Vector3).x, q.z - (c as Vector3).z).length() < 1.2:
			return true
	return false


## 7/12 · Una pieza más del surco por la que va la cuerda (la T o el puente, que se ponen después de montarla).
func anadir_pieza(n3: Node3D, nombre: String) -> void:
	_meter_pieza(n3, nombre)
	var caja := AABB()
	var primera: bool = true
	for mi in n3.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		caja = b if primera else caja.merge(b)
		primera = false
	_centros_quietos.append(caja.get_center() if not primera else n3.global_position)
	poner(tensa, suelta)


func _meter_pieza(n3: Node3D, nombre: String) -> void:
	var med: Dictionary = AcueductoMeshy.m(nombre)
	if med.has("rejilla"):
		# (el puente sube su canal hasta 0,27 u sobre el suelo: más margen de alto para reconocerlo como suyo)
		# (la T y el puente mandan: los rectos de al lado se recortan bajo ellos, pero su rejilla sigue diciendo que hay fondo)
		_piezas.append({"inv": n3.global_transform.affine_inverse(), "t": n3.global_transform, "rj": med["rejilla"],
				"tol": 0.45 if bool(med.get("sigue_fondo", false)) else 0.25, "manda": n3.has_meta("rejilla_de")})


## Alto (global) del fondo del canal bajo `q`: el más alto de las piezas que tienen canal ahí (donde se solapan, la cuerda va por encima).
## INF si ninguna.
func _fondo(q: Vector3) -> float:
	var mejor: float = -INF
	var mejor_manda: float = -INF
	for pz in _piezas:
		var l: Vector3 = (pz["inv"] as Transform3D) * q
		var rj: Dictionary = pz["rj"]
		var paso: float = float(rj["paso"])
		var ix: int = roundi((l.x - float(rj["x0"])) / paso)
		var iz: int = roundi((l.z - float(rj["z0"])) / paso)
		if ix < 0 or iz < 0 or ix >= int(rj["nx"]) or iz >= int(rj["nz"]):
			continue
		var h: float = float((rj["h"] as Array)[iz * int(rj["nx"]) + ix])
		if h >= 9.0:
			continue
		# si la pieza está muy por encima o por debajo (otra planta, la subida), no es la suya
		var y: float = ((pz["t"] as Transform3D) * Vector3(l.x, h, l.z)).y
		if absf(y - q.y) > float(pz.get("tol", 0.25)):
			continue
		if bool(pz.get("manda", false)):
			mejor_manda = maxf(mejor_manda, y)
		mejor = maxf(mejor, y)
	if mejor_manda > -INF:
		return mejor_manda
	return mejor if mejor > -INF else INF


func eje_actual() -> PackedVector3Array:
	return _eje_cuerda


func eje_tenso() -> PackedVector3Array:
	var r := PackedVector3Array()
	for m in muestras:
		r.append(m["p"])
	return r


## Tubo a lo largo de `eje` (marcos por transporte paralelo, sin giros bruscos). UV: x alrededor, y a lo largo en u.
func _tubo(eje: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = eje.size()
	var t_prev: Vector3 = (eje[1] - eje[0]).normalized()
	var nrm: Vector3 = t_prev.cross(Vector3.UP if absf(t_prev.y) < 0.9 else Vector3.RIGHT).normalized()
	var l: float = 0.0
	var anillos: Array = []
	for i in range(n):
		var t: Vector3
		if i == 0:
			t = (eje[1] - eje[0]).normalized()
		elif i == n - 1:
			t = (eje[n - 1] - eje[n - 2]).normalized()
		else:
			t = (eje[i + 1] - eje[i - 1]).normalized()
		if i > 0:
			l += eje[i].distance_to(eje[i - 1])
			var eje_g: Vector3 = t_prev.cross(t)
			if eje_g.length() > 0.00001:
				nrm = nrm.rotated(eje_g.normalized(), t_prev.angle_to(t))
		nrm = (nrm - t * nrm.dot(t)).normalized()
		var bin: Vector3 = t.cross(nrm)
		anillos.append([eje[i], nrm, bin, l])
		t_prev = t
	for i in range(n):
		var a: Array = anillos[i]
		for j in range(LADOS + 1):
			var ang: float = TAU * float(j) / float(LADOS)
			var dir: Vector3 = (a[1] as Vector3) * cos(ang) + (a[2] as Vector3) * sin(ang)
			st.set_normal(dir)
			st.set_uv(Vector2(float(j) / float(LADOS), float(a[3])))
			st.add_vertex((a[0] as Vector3) + dir * RADIO)
	var fila: int = LADOS + 1
	for i in range(n - 1):
		for j in range(LADOS):
			var v0: int = i * fila + j
			st.add_index(v0)
			st.add_index(v0 + fila)
			st.add_index(v0 + 1)
			st.add_index(v0 + 1)
			st.add_index(v0 + fila)
			st.add_index(v0 + fila + 1)
	# remates: la punta atada al cerrojo y la que se mete bajo el activador, cerradas
	for extremo in [0, n - 1]:
		var a: Array = anillos[extremo]
		var c0: int = (n * fila) + (0 if extremo == 0 else 1)
		var t2: Vector3 = (a[2] as Vector3).cross(a[1] as Vector3) * (-1.0 if extremo == 0 else 1.0)
		st.set_normal(t2)
		st.set_uv(Vector2(0.5, float(a[3])))
		st.add_vertex(a[0])
	for extremo in [0, n - 1]:
		var centro_i: int = (n * fila) + (0 if extremo == 0 else 1)
		for j in range(LADOS):
			var v0: int = extremo * fila + j
			if extremo == 0:
				st.add_index(centro_i)
				st.add_index(v0)
				st.add_index(v0 + 1)
			else:
				st.add_index(centro_i)
				st.add_index(v0 + 1)
				st.add_index(v0)
	st.generate_tangents()
	return st.commit()


## Tres cabos retorcidos (paso de 16 cm) que corren con `corre`, con las fibras de cada cabo y su relieve en el mapa de normales.
static var _shader: Shader = null
static func _sombreador() -> Shader:
	if _shader != null:
		return _shader
	_shader = Shader.new()
	_shader.code = """
shader_type spatial;
render_mode cull_back;
uniform vec3 color_cabo : source_color = vec3(0.62, 0.47, 0.28);
uniform vec3 color_surco : source_color = vec3(0.36, 0.27, 0.16);
uniform float corre = 0.0;
uniform float paso = 0.16;

float ruido(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float v = UV.y + corre;
	// fase de los tres cabos: dan una vuelta entera cada `paso` u
	float fase = 3.0 * (UV.x + v / paso);
	float h = fract(fase);
	float perfil = sin(h * 3.14159);                   // 0 en la junta entre cabos, 1 en el lomo
	// fibras: rayitas finas más inclinadas que el cabo
	float fibra = fract(UV.x * 27.0 + v / paso * 5.0);
	float rayas = smoothstep(0.0, 0.5, fibra) * smoothstep(1.0, 0.5, fibra);
	float mota = ruido(floor(vec2(UV.x * 40.0, v * 90.0)));
	vec3 c = mix(color_surco, color_cabo, smoothstep(0.05, 0.75, perfil));
	c *= 0.86 + 0.14 * rayas;
	c *= 0.94 + 0.12 * mota;
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	AO = mix(0.55, 1.0, perfil);
	AO_LIGHT_AFFECT = 0.6;
	// relieve: el lomo de cada cabo hacia fuera (la pendiente del perfil, a lo largo de la fase)
	float d = cos(h * 3.14159);
	NORMAL_MAP = normalize(vec3(-d * 0.55, -d * 0.35, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
}
"""
	return _shader
