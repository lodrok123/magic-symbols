class_name AcueductoMeshy
extends RefCounted

## 7/12/2026 · Piezas de Meshy del activador de agua y de las conexiones (arte/meshy/activador_agua, LEEME.md): embudo, columna con engranaje,
## flotador, surco recto y codo, cerrojo con pestillo, cuenco de fuego y polea. `piezas/medidas.json` lo saca `scripts/preparar.py` midiendo
## cada malla con rayos (unidades del GLB, ejes de Godot). Con esas medidas el agua del juego va POR DENTRO de cada pieza: la lámina del
## embudo sigue su pared (la boca está inclinada y rebosa por delante), el agua del surco corre por su fondo, la columna se llena detrás de
## la ranura desde la entrada de abajo y el flotador flota en ella (calado 40 %); el engranaje gira lo que sube la cremallera.
## Sin los GLB (o con `usar = false`), todo vuelve a las piezas simples.

const Recursos = preload("res://presentacion/elementos/recursos_elementales.gd")
const Norn = preload("res://presentacion/elementos/norn/materiales.gd")

static var usar: bool = true
const CARPETA: String = "res://arte/meshy/activador_agua/piezas/"
const CALADO: float = 0.4                   ## parte del alto del flotador que queda bajo el agua (madera)

static var _medidas: Dictionary = {}
static var _leidas: bool = false


static func medidas() -> Dictionary:
	if not _leidas:
		_leidas = true
		var f := FileAccess.open(CARPETA + "medidas.json", FileAccess.READ)
		if f != null:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_medidas = d
	return _medidas


static func hay(nombre: String) -> bool:
	return usar and medidas().has(nombre) and ResourceLoader.exists(CARPETA + String((medidas()[nombre] as Dictionary)["glb"]))


static func m(nombre: String) -> Dictionary:
	return medidas().get(nombre, {})


static func pieza(nombre: String) -> Node3D:
	if not hay(nombre):
		return null
	var n: Node3D = (load(CARPETA + String(m(nombre)["glb"])) as PackedScene).instantiate() as Node3D
	n.name = nombre
	return n


static func v3(a: Variant) -> Vector3:
	var l: Array = a
	return Vector3(float(l[0]), float(l[1]), float(l[2]))


## Malla de la superficie del agua a la altura `nivel` dentro de una boca medida por ángulos (`perfil`: por cada ángulo k·10°, desde +X
## hacia -Z, la lista [r, alto] del centro a la cresta). En cada ángulo el agua llega hasta donde el fondo alcanza `nivel`. Devuelve null
## si el nivel está por debajo del fondo.
static func lamina(medida: Dictionary, nivel: float) -> ArrayMesh:
	var perfiles: Array = medida.get("perfil", [])
	if perfiles.is_empty():
		return null
	var c: Vector3 = v3(medida["boca_centro"])
	var borde: PackedVector3Array = PackedVector3Array()
	var hay_agua: bool = false
	for k in range(perfiles.size()):
		var prof: Array = perfiles[k]
		var r: float = 0.0
		var anterior: Array = prof[0]
		if float(anterior[1]) < nivel:
			hay_agua = true
		r = float(prof[prof.size() - 1][0])
		for q in prof:
			var qa: Array = q
			if float(qa[1]) >= nivel:
				var z0: float = float(anterior[1])
				var f: float = 0.0 if absf(float(qa[1]) - z0) < 0.00001 else clampf((nivel - z0) / (float(qa[1]) - z0), 0.0, 1.0)
				r = lerpf(float(anterior[0]), float(qa[0]), f)
				break
			anterior = qa
		var ang: float = deg_to_rad(10.0 * k)
		borde.append(Vector3(c.x + r * cos(ang), nivel, c.z - r * sin(ang)))
	if not hay_agua:
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var centro := Vector3(c.x, nivel, c.z)
	for k in range(borde.size()):
		var a: Vector3 = borde[k]
		var b: Vector3 = borde[(k + 1) % borde.size()]
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(centro)
		st.set_uv(Vector2(0.5 + (b.x - c.x) * 3.0, 0.5 + (b.z - c.z) * 3.0))
		st.add_vertex(b)
		st.set_uv(Vector2(0.5 + (a.x - c.x) * 3.0, 0.5 + (a.z - c.z) * 3.0))
		st.add_vertex(a)
	return st.commit()


## Material del agua de estas piezas: el agua APROBADA (7/12, Pablo: «el agua tiene que comportarse como el agua aprobada»), el mismo
## líquido que el resto del agua contenida del juego (`RecursosElementales.liquido`: paleta oficial, cáusticas que se mueven, borde por
## Fresnel y espuma donde toca la piedra). El contacto se afina como en los recipientes de `MaterialPuzle3D`, porque el agua de un surco
## o de un embudo mide centímetros y el fundido de un charco la borraría. Con F8 (Norn), el líquido de Norn.
## En el surco el agua corre a unos 5 cm del fondo: con el contacto de un recipiente la espuma la tapaba entera (salía blanca), así que
## allí va `somera = true` (fundido de 8 mm y la espuma de contacto baja).
static func material_agua(somera: bool = false) -> ShaderMaterial:
	if Norn.activo():
		return Norn.liquido()
	var mat: ShaderMaterial = Recursos.liquido()
	mat.set_shader_parameter("suavidad_contacto", 0.008 if somera else 0.025)
	if somera:
		mat.set_shader_parameter("espuma_contacto", 0.08)
	return mat


# ---------------------------------------------------------------------------------------------------------------------------------------
#  Surco: escala de las piezas y cómo se tienden por un camino
# ---------------------------------------------------------------------------------------------------------------------------------------

## Ancho exterior del surco recto en el juego (u). El codo se escala para que su canal mida lo mismo por dentro.
const ANCHO_SURCO: float = 0.3


static func k_recto() -> float:
	return ANCHO_SURCO / float(m("surco_recto")["ancho_ext"])


static func k_codo() -> float:
	return k_recto() * float(m("surco_recto")["ancho_int"]) / float(m("surco_codo")["ancho_int"])


## Hundimiento de la pieza para que el FONDO de su canal quede a ras del suelo (las piezas no se deforman: se hunden).
static func hundir(nombre: String, k: float) -> float:
	return -float(m(nombre)["fondo"]) * k


## Alto (sobre el fondo, ya a ras) al que corre el agua del surco y su ancho, en u.
static func agua_surco() -> Vector2:
	var r: Dictionary = m("surco_recto")
	var k: float = k_recto()
	return Vector2((float(r["labio"]) - float(r["fondo"])) * k * 0.45, float(r["ancho_int"]) * k)


## Tiende el surco por `puntos` (globales, en el suelo). En los giros de 90° en planta pone un codo; en lo demás, rectos seguidos (si no
## cabe uno entero, se solapan un poco; se alternan 4 mm de alto para que no parpadeen). Un tramo vertical (sube por el marco) va con rectos
## de pie, abiertos hacia `normal`. Devuelve el nodo con todo.
static func tender_surco(puntos: Array, normal: Vector3) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "SurcoMeshy"
	if puntos.size() < 2:
		return raiz
	var kr: float = k_recto()
	var kc: float = k_codo()
	var mc: Dictionary = m("surco_codo")
	var esq: Vector3 = v3(mc["esquina"])
	var brazo_x: float = float(mc["brazo_x"]) * kc
	var brazo_z: float = float(mc["brazo_z"]) * kc
	# recortes por extremo de cada tramo (lo que ocupa el codo)
	var corte_ini: Array = []
	var corte_fin: Array = []
	for k in range(puntos.size() - 1):
		corte_ini.append(0.0)
		corte_fin.append(0.0)
	var codos: Array = []
	for k in range(1, puntos.size() - 1):
		var p: Vector3 = puntos[k]
		var d_in: Vector3 = (p - (puntos[k - 1] as Vector3))
		var d_out: Vector3 = ((puntos[k + 1] as Vector3) - p)
		if absf(d_in.y) > 0.05 or absf(d_out.y) > 0.05 or d_in.length() < 0.05 or d_out.length() < 0.05:
			continue
		var u: Vector3 = -d_in.normalized()
		var v: Vector3 = d_out.normalized()
		if absf(u.dot(v)) > 0.2:
			continue                                  # no es un giro de 90°
		# brazo +X del codo y brazo -Z: el par (u, v) o (v, u) que no lo refleje (X × -Z = +Y)
		var bx: Vector3 = u
		var bz: Vector3 = v
		if u.cross(v).y < 0.0:
			bx = v
			bz = u
		var brazo_in: float = brazo_x if bx == u else brazo_z      # lo que ocupa el codo en el tramo que llega
		var brazo_out: float = brazo_z if bx == u else brazo_x     # y en el que sale
		# ¿caben los brazos en los dos tramos? (si no, rectos solapados)
		# el primer tramo puede meterse un poco bajo el activador y el último en la columna o el marco
		var holgura_in: float = 0.6 if k == 1 else 0.0
		var holgura_out: float = 0.6 if k == puntos.size() - 2 else 0.0
		if d_in.length() + holgura_in < brazo_in + 0.05 or d_out.length() + holgura_out < brazo_out + 0.05:
			continue
		var base_c := Basis(bx, Vector3.UP, -bz)
		var t := Transform3D(base_c.scaled(Vector3(kc, kc, kc)), Vector3.ZERO)
		var origen: Vector3 = p - base_c * (Vector3(esq.x, 0.0, esq.z) * kc)
		origen.y = p.y + hundir("surco_codo", kc)
		codos.append(Transform3D(t.basis, origen))
		corte_fin[k - 1] = brazo_in
		corte_ini[k] = brazo_out
	for t in codos:
		var c: Node3D = pieza("surco_codo")
		if c != null:
			raiz.add_child(c)
			c.transform = t
	var largo_r: float = float(m("surco_recto")["largo"]) * kr
	var cz: float = float(m("surco_recto")["centro_z"]) * kr
	var alterna: int = 0
	for k in range(puntos.size() - 1):
		var a: Vector3 = puntos[k]
		var b: Vector3 = puntos[k + 1]
		var d: Vector3 = b - a
		var l: float = d.length()
		if l < 0.02:
			continue
		var dir: Vector3 = d / l
		var ultimo: bool = k == puntos.size() - 2
		# en un giro sin codo los dos rectos llegan hasta cubrir la esquina (medio ancho de más)
		var mas_ini: float = ANCHO_SURCO * 0.5 if k > 0 and float(corte_ini[k]) == 0.0 else 0.0
		var mas_fin: float = ANCHO_SURCO * 0.5 if not ultimo and float(corte_fin[k]) == 0.0 else 0.0
		l = l - float(corte_ini[k]) + mas_ini - float(corte_fin[k]) + mas_fin
		if l < 0.05:
			continue                                  # lo cubren los codos
		a = a + dir * (float(corte_ini[k]) - mas_ini)
		b = a + dir * l
		var vertical: bool = absf(dir.y) > 0.9
		var eje_y: Vector3 = normal.normalized() if vertical else Vector3.UP
		var eje_z: Vector3 = dir.cross(eje_y).normalized()
		var base_r := Basis(dir, eje_y, eje_z)
		var n: int = maxi(1, ceili(l / largo_r - 0.02))
		var hueco: float = 0.0 if n == 1 else (l - largo_r) / float(n - 1)
		for i in range(n):
			var centro: Vector3 = a + dir * (largo_r * 0.5 + hueco * i)
			if n == 1 and l < largo_r:
				# un tramo más corto que una pieza: sobra por el lado que queda tapado (bajo el activador en el primero; dentro de la
				# columna o del marco en el último); en medio, centrado
				if k == 0 and not ultimo:
					centro = b - dir * largo_r * 0.5
				elif ultimo and k > 0 and vertical:
					centro = b - dir * largo_r * 0.5          # el que sube por el marco: lo que sobra queda bajo el suelo
				elif ultimo and k > 0:
					centro = a + dir * largo_r * 0.5
				else:
					centro = (a + b) * 0.5
			var r: Node3D = pieza("surco_recto")
			if r == null:
				continue
			raiz.add_child(r)
			var sube: float = hundir("surco_recto", kr) + (0.004 if alterna % 2 == 1 else 0.0)
			alterna += 1
			r.transform = Transform3D(base_r.scaled(Vector3(kr, kr, kr)), centro + eje_y * sube - eje_z * cz)
	return raiz
