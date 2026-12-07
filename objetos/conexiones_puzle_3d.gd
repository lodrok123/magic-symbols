class_name ConexionesPuzle3D
extends Node3D

## 7/12/2026 · CONEXIONES ENTRE ACTIVADOR Y LO QUE ABRE (decisión de Pablo, DIARIO; arte/meshy/PROMPTS_CONEXIONES.md y
## PROMPTS_ACTIVADOR_AGUA.md). Pablo: «diseña el asset que conecte elementos para que quede claro».
##
## Por cada regla `; puzle … hace=<puerta o compuerta>.abrir`, cada pieza de la que depende (la de `cuando=` y las de `si=`) se une con
## un SURCO en el suelo hasta el marco de lo que abre. Por el surco corre lo que pide esa condición:
##   · pila de agua (`pulsador modo=agua`) y brasero que hay que APAGAR -> agua;
##   · brasero que hay que encender -> fuego (sigue ardiendo mientras arde el brasero);
##   · receptor de pulso -> pulso;
##   · lo demás (placas, botones…) -> una cadena que se tensa y se desliza.
## El surco acaba en un CERROJO por condición, en el marco, que se abre cuando su condición se cumple (aunque la reja aún no se abra:
## así se ve qué falta). El de agua es la COLUMNA CON FLOTADOR: el nivel sube, el flotador y la cremallera suben y el engranaje gira; si
## la pila tiene `rearme`, la columna gotea y el flotador baja durante esos segundos (es el reloj).
##
## SOLO ES DIBUJO: no abre nada ni cambia ninguna regla; lee el estado con `Puzle3D._cumple`. No bloquea casillas ni para hechizos.
## Piezas simples (cajas y cilindros) hasta que lleguen los modelos de Meshy. `activas = false` lo quita en todos los niveles.

static var activas: bool = true

const MAX_CASILLAS: int = 10               ## más lejos que esto no se traza surco (queda para la marca compartida, si Pablo la pide)
const VELOCIDAD: float = 5.0               ## casillas por segundo a las que avanza lo que corre por el surco
const ANCHO: float = 0.26                  ## u, ancho del surco
const ALTO: float = 0.04                   ## u, lo que asoma del suelo
const SEPARA: float = 0.32                 ## u entre dos surcos que van juntos
const ALTO_CERROJO: float = 1.05           ## u del suelo al primer cerrojo
const COLOR_SURCO: Color = Color(0.36, 0.34, 0.32)  ## vacío: un poco más oscuro que la losa, sin llamar la atención (regla del documento)
const COLOR: Dictionary = {
	"agua": Color(0.32, 0.6, 0.9),
	"fuego": Color(0.95, 0.32, 0.12),       # rojo anaranjado, nunca amarillo (gusto de Pablo)
	"pulso": Color(0.75, 0.62, 1.0),
	"cadena": Color(0.62, 0.62, 0.66),
}
const TIPOS_OBJETIVO: Array = ["puerta", "compuerta"]
const ACCIONES_ABREN: Array = ["abrir", "alternar"]

var conexiones: Array = []                 ## las Conexion montadas (para las pruebas)


## Lo llama Puzle3D.iniciar cuando ya están todas las piezas y las reglas.
static func montar(pz: Object, cont: Node) -> ConexionesPuzle3D:
	if not activas or cont == null:
		return null
	# objetivo -> [{id, cond}] sin repetir
	var por_objetivo: Dictionary = {}
	for r in pz.call("reglas"):
		var rr: Dictionary = r
		var objetivos: Array = []
		for a in (rr.get("acciones", []) as Array):
			var ad: Dictionary = a
			var obj: Object = pz.call("pieza", String(ad.get("id", "")))
			if obj != null and TIPOS_OBJETIVO.has(String(obj.get("tipo"))) and ACCIONES_ABREN.has(String(ad.get("accion", ""))):
				objetivos.append(String(ad["id"]))
		if objetivos.is_empty():
			continue
		var conds: Array = []
		var fuente: Object = pz.call("pieza", String(rr.get("cuando_id", "")))
		if fuente != null:
			var c: String = _cond_de_senal(String(fuente.get("tipo")), String(rr.get("senal", "")))
			if c != "":
				conds.append({"id": String(rr["cuando_id"]), "cond": c})
		var expr: Array = rr.get("si_expr", [])
		if expr.size() == 1:                 # solo un grupo de Y (con O no se sabe qué hace falta)
			for t in (expr[0] as Array):
				var td: Dictionary = t
				if String(td.get("tipo", "")) == "pieza" and not bool(td.get("neg", false)):
					conds.append({"id": String(td["id"]), "cond": String(td["cond"])})
		for o in objetivos:
			var lista: Array = por_objetivo.get(o, [])
			for c in conds:
				var ya: bool = false
				for x in lista:
					if String(x["id"]) == String(c["id"]):
						ya = true
				if not ya:
					lista.append(c)
			por_objetivo[o] = lista
	if por_objetivo.is_empty():
		return null
	var raiz := ConexionesPuzle3D.new()
	raiz.name = "Conexiones"
	cont.add_child(raiz)
	var ocupadas: Dictionary = {}
	for x in pz.call("piezas"):
		ocupadas[(x as Object).get("celda")] = true
	for o in por_objetivo.keys():
		var obj: Object = pz.call("pieza", String(o))
		var lista: Array = por_objetivo[o]
		var lado_usado: Dictionary = {}
		for i in range(lista.size()):
			var c: Dictionary = lista[i]
			var fuente: Object = pz.call("pieza", String(c["id"]))
			if fuente == null or not is_instance_valid(fuente.get("nodo")) or not is_instance_valid(obj.get("nodo")):
				continue
			var cx := Conexion.new()
			cx.name = "C_%s_%s" % [String(c["id"]), String(o)]
			raiz.add_child(cx)                  # antes de preparar: coloca sus piezas con coordenadas globales
			cx.preparar(pz, fuente, String(c["cond"]), obj, ocupadas, lado_usado, i, lista.size())
			raiz.conexiones.append(cx)
	return raiz


## La condición que deja cumplida una señal (`pulsado` -> `activo`; `encendido` -> `encendido`). "" = no se sabe leer.
static func _cond_de_senal(tipo: String, senal: String) -> String:
	var conds: Dictionary = Puzle3D.CONDICIONES.get(tipo, {})
	if conds.has(senal):
		return senal
	if senal in ["pulsado", "activado"] and conds.has("activo"):
		return "activo"
	return ""


static func contenido_de(fuente: Object, cond: String) -> String:
	match String(fuente.get("tipo")):
		"pulsador":
			var n: Object = fuente.get("nodo")
			return "agua" if n != null and String(n.get("modo")) == "agua" else "cadena"
		"brasero":
			return "fuego" if cond == "encendido" else "agua"
		"receptor":
			return "pulso"
	return "cadena"


static func _material(color: Color, emision: float = 0.0, alfa: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alfa)
	m.roughness = 0.7
	if alfa < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emision > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emision
	return m


static func _caja(tam: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## -------------------------------------------------------------------------------------------------------------------------------
## Una conexión: surco + lo que corre por él + su cerrojo (o la columna con flotador, si es agua de una pila).
## -------------------------------------------------------------------------------------------------------------------------------
class Conexion extends Node3D:
	var puzle: Object = null
	var fuente_id: String = ""
	var cond: String = ""
	var contenido: String = "cadena"
	var cumplida: bool = false                 ## lo último que se leyó (para las pruebas)
	var camino: Array = []                     ## Vector2i: casillas por las que pasa
	var puntos: Array = []                     ## Vector3 globales del surco (suelo, y al final sube por el marco)
	var largos: Array = []                     ## float: largo acumulado al principio de cada tramo
	var total: float = 0.0
	var cabeza: float = 0.0                    ## m de surco llenos desde el activador
	var cola: float = 0.0                      ## m ya vaciados desde el activador (al dejar de cumplirse)
	var nivel: float = 0.0                     ## 0..1 de la columna (agua de una pila)
	var cerrojo_abierto: bool = false
	var _rellenos: Array = []                  ## por tramo: {pivote, largo}
	var _llamas: Array = []                    ## {nodo, s}
	var _eslabones: Array = []
	var _mat_relleno: StandardMaterial3D = null
	var _mat_cadena: StandardMaterial3D = null
	var _pestillo: Node3D = null
	var _pestillo_cerrado: Vector3 = Vector3.ZERO
	var _pestillo_abierto: Vector3 = Vector3.ZERO
	var _boca_mat: StandardMaterial3D = null
	# columna
	var _pulsador: Object = null
	var _agua_col: MeshInstance3D = null
	var _flotador: Node3D = null
	var _engranaje: Node3D = null
	var _alto_col: float = 2.2
	var _base_col: Vector3 = Vector3.ZERO
	var _t_gota: float = 0.0
	var _col_arriba: bool = false
	var _t: float = 0.0

	func preparar(pz: Object, fuente: Object, p_cond: String, objetivo: Object, ocupadas: Dictionary, lado_usado: Dictionary, i: int, n: int) -> void:
		puzle = pz
		fuente_id = String(fuente.get("id"))
		cond = p_cond
		contenido = ConexionesPuzle3D.contenido_de(fuente, cond)
		if String(fuente.get("tipo")) == "pulsador" and contenido == "agua":
			_pulsador = fuente.get("nodo")
		var c_src: Vector2i = fuente.get("celda")
		var c_obj: Vector2i = objetivo.get("celda")
		var puerta: Node3D = objetivo.get("nodo") as Node3D
		# Ejes de la puerta: «a» = a lo ancho del vano; «normal» = hacia la casilla de delante del lado del activador.
		var girada: bool = absf(sin(puerta.rotation.y)) > 0.5
		var a := Vector3(0.0, 0.0, 1.0) if girada else Vector3(1.0, 0.0, 0.0)
		var paso := Vector2i(1, 0) if girada else Vector2i(0, 1)
		var delante: Vector2i = c_obj + paso
		var detras: Vector2i = c_obj - paso
		if (Vector2(detras - c_src)).length() < (Vector2(delante - c_src)).length():
			delante = detras
		var normal := Vector3(delante.x - c_obj.x, 0.0, delante.y - c_obj.y).normalized()
		var centro: Vector3 = Terreno3D.centro_de(c_obj, Terreno3D.y_pies(delante))
		# Lado del marco: el del activador; si ya lo usa otra conexión, el otro (con tres o más se apilan en altura).
		var desde_centro: Vector3 = Terreno3D.centro_de(c_src) - centro
		var lado: float = 1.0 if desde_centro.dot(a) >= 0.0 else -1.0
		if n > 1 and lado_usado.has(lado) and not lado_usado.has(-lado):
			lado = -lado
		var piso: int = int(lado_usado.get(lado, 0))
		lado_usado[lado] = piso + 1
		var jamba: float = PuertaPuzle_ancho() + 0.25
		var es_columna: bool = _pulsador != null
		var pie: Vector3 = centro + a * lado * (jamba + (0.2 if es_columna else 0.0)) + normal * (0.45 if es_columna else 0.32)
		pie.y = Terreno3D.y_pies(delante) + 0.01
		# Camino por casillas libres del activador a la de delante de la puerta.
		camino = ConexionesPuzle3D._camino(c_src, delante, ocupadas)
		if camino.is_empty():
			camino = [c_src, delante]
		var pts: Array = []
		for k in range(camino.size()):
			var cc: Vector2i = camino[k]
			pts.append(Terreno3D.centro_de(cc, Terreno3D.y_pies(cc) + 0.01))
		# Del centro de la casilla de delante al pie del cerrojo (en L, pegado al muro).
		var ultimo: Vector3 = pts[pts.size() - 1]
		var esquina: Vector3 = ultimo + a * a.dot(pie - ultimo)
		if esquina.distance_to(ultimo) > 0.05:
			pts.append(esquina)
		pts.append(pie)
		pts = ConexionesPuzle3D._sin_retrocesos(pts)
		# Separar surcos que van juntos.
		if n > 1:
			pts = ConexionesPuzle3D._desplazar(pts, (float(i) - float(n - 1) * 0.5) * SEPARA)
			pts[pts.size() - 1] = pie
		# Sale del borde del activador, no de su centro.
		if pts.size() >= 2:
			var d0: Vector3 = (pts[1] - pts[0])
			if d0.length() > 0.6:
				pts[0] = pts[0] + d0.normalized() * 0.45
		var y_cerrojo: float = pie.y + ALTO_CERROJO + piso * 0.55
		if not es_columna:
			pts.append(Vector3(pie.x, y_cerrojo - 0.3, pie.z))      # sube por el marco hasta la boca del cerrojo
		puntos = pts
		# El caño del embudo apunta a donde sale el surco.
		if _pulsador != null and pts.size() >= 2:
			var cano: Node3D = (_pulsador as Node).find_child("Caño", false, false) as Node3D
			var d: Vector3 = (pts[1] as Vector3) - (pts[0] as Vector3)
			d.y = 0.0
			if cano != null and d.length() > 0.01:
				d = d.normalized()
				cano.position = Vector3(d.x * 0.4, 0.1, d.z * 0.4)
				cano.rotation.y = atan2(d.x, d.z)
		_medir()
		_dibujar_surco()
		if es_columna:
			_dibujar_columna(pie, a * lado, normal)
		else:
			_dibujar_cerrojo(Vector3(pie.x, y_cerrojo, pie.z), a * lado, normal)
		set_process(true)

	static func PuertaPuzle_ancho() -> float:
		return Puzle3D.PuertaPuzle.ANCHO_MARCO * Terreno3D.casilla * 0.5

	func _medir() -> void:
		largos.clear()
		total = 0.0
		for k in range(puntos.size() - 1):
			largos.append(total)
			total += (puntos[k + 1] as Vector3).distance_to(puntos[k])

	## Punto y dirección a `s` m del principio del surco.
	func punto(s: float) -> Vector3:
		for k in range(puntos.size() - 1):
			var l: float = (puntos[k + 1] as Vector3).distance_to(puntos[k])
			if s <= float(largos[k]) + l or k == puntos.size() - 2:
				var f: float = clampf((s - float(largos[k])) / maxf(l, 0.0001), 0.0, 1.0)
				return (puntos[k] as Vector3).lerp(puntos[k + 1], f)
		return puntos[0]

	func _dibujar_surco() -> void:
		var mat_s: StandardMaterial3D = ConexionesPuzle3D._material(COLOR_SURCO)
		var col: Color = COLOR[contenido]
		_mat_relleno = ConexionesPuzle3D._material(col, 0.0 if contenido == "agua" else 1.2, 0.85 if contenido == "agua" else 1.0)
		if contenido == "agua":
			_mat_relleno.roughness = 0.1
			_mat_relleno.emission_enabled = true
			_mat_relleno.emission = col
			_mat_relleno.emission_energy_multiplier = 0.25
		for k in range(puntos.size() - 1):
			var p0: Vector3 = puntos[k]
			var p1: Vector3 = puntos[k + 1]
			var l: float = p0.distance_to(p1)
			if l < 0.01:
				_rellenos.append({"pivote": null, "largo": l})
				continue
			var dir: Vector3 = (p1 - p0) / l
			var arriba: Vector3 = Vector3.UP if absf(dir.y) < 0.9 else Vector3(0.0, 0.0, 1.0)
			# El surco (piedra oscura, un poco más largo para cerrar las esquinas).
			var s := ConexionesPuzle3D._caja(Vector3(ANCHO, ALTO, l + ANCHO), mat_s)
			add_child(s)
			s.global_transform = Transform3D(Basis.looking_at(dir, arriba), (p0 + p1) * 0.5)
			# Lo que corre dentro: un pivote en p0 que se estira a lo largo del tramo.
			var piv := Node3D.new()
			add_child(piv)
			piv.global_transform = Transform3D(Basis.looking_at(dir, arriba), p0)
			if contenido != "cadena":
				var r := ConexionesPuzle3D._caja(Vector3(ANCHO * 0.62, ALTO * 0.6, l), _mat_relleno)
				r.position = Vector3(0.0, ALTO * 0.35, -l * 0.5)
				piv.add_child(r)
			piv.visible = false
			_rellenos.append({"pivote": piv, "largo": l})
		if contenido == "fuego":
			var s2: float = 0.25
			while s2 < total:
				var ll := MeshInstance3D.new()
				var cono := CylinderMesh.new()
				cono.top_radius = 0.0
				cono.bottom_radius = 0.07
				cono.height = 0.22
				ll.mesh = cono
				ll.material_override = ConexionesPuzle3D._material(Color(1.0, 0.45, 0.15), 2.0)
				ll.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(ll)
				ll.global_position = punto(s2) + Vector3(0.0, 0.12, 0.0)
				ll.visible = false
				_llamas.append({"nodo": ll, "s": s2})
				s2 += 0.55
		if contenido == "cadena":
			_mat_cadena = ConexionesPuzle3D._material(Color(0.33, 0.33, 0.36))
			var s3: float = 0.0
			var n: int = 0
			while s3 < total:
				var e := MeshInstance3D.new()
				var t := TorusMesh.new()
				t.inner_radius = 0.035
				t.outer_radius = 0.07
				e.mesh = t
				e.material_override = _mat_cadena
				e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(e)
				_eslabones.append(e)
				n += 1
				s3 += 0.14
			_colocar_eslabones(0.0)

	func _colocar_eslabones(desliz: float) -> void:
		for k in range(_eslabones.size()):
			var s: float = fposmod(k * 0.14 + desliz, maxf(total, 0.01))
			var e: Node3D = _eslabones[k]
			var p: Vector3 = punto(s)
			var q: Vector3 = punto(minf(s + 0.05, total))
			var d: Vector3 = q - p
			e.global_position = p + Vector3(0.0, 0.05, 0.0)
			if d.length() > 0.001:
				var up: Vector3 = Vector3.UP if absf(d.normalized().y) < 0.9 else Vector3(0.0, 0.0, 1.0)
				e.global_basis = Basis.looking_at(d.normalized(), up) * Basis(Vector3(0.0, 0.0, 1.0), PI * 0.5 * (k % 2)) * Basis(Vector3(1.0, 0.0, 0.0), PI * 0.5)

	## Cerrojo en el marco: caja de hierro, pestillo que entra en la reja y, debajo, la boca de su elemento.
	func _dibujar_cerrojo(pos: Vector3, hacia_fuera: Vector3, normal: Vector3) -> void:
		var hierro: StandardMaterial3D = ConexionesPuzle3D._material(Color(0.22, 0.22, 0.25))
		var base := Node3D.new()
		add_child(base)
		base.global_transform = Transform3D(Basis.looking_at(normal, Vector3.UP), pos)   # -Z local mira a la sala
		var caja := ConexionesPuzle3D._caja(Vector3(0.34, 0.42, 0.2), hierro)
		base.add_child(caja)
		_pestillo = ConexionesPuzle3D._caja(Vector3(0.42, 0.1, 0.1), ConexionesPuzle3D._material(Color(0.55, 0.55, 0.6)))
		base.add_child(_pestillo)
		var hacia_dentro: Vector3 = base.global_basis.inverse() * (-hacia_fuera)
		_pestillo_cerrado = hacia_dentro * 0.3 + Vector3(0.0, 0.08, -0.06)
		_pestillo_abierto = hacia_dentro * 0.02 + Vector3(0.0, 0.08, -0.06)
		_pestillo.position = _pestillo_cerrado
		# Boca: lo que recibe el surco.
		var col: Color = COLOR[contenido]
		_boca_mat = ConexionesPuzle3D._material(col.darkened(0.45))
		var boca := MeshInstance3D.new()
		match contenido:
			"fuego":
				var cu := CylinderMesh.new()
				cu.top_radius = 0.16
				cu.bottom_radius = 0.09
				cu.height = 0.12
				boca.mesh = cu
			"pulso":
				var pr := PrismMesh.new()
				pr.size = Vector3(0.18, 0.26, 0.18)
				boca.mesh = pr
			_:
				var to := TorusMesh.new()
				to.inner_radius = 0.06
				to.outer_radius = 0.13
				boca.mesh = to
				boca.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		boca.material_override = _boca_mat
		boca.position = Vector3(0.0, -0.32, -0.08)
		base.add_child(boca)

	## Columna con flotador (agua de una pila): dos pilares y fondo de piedra con una ranura delante; dentro, el agua, el flotador con su
	## cremallera y, arriba, el engranaje. Va pegada al marco, del lado de la sala.
	func _dibujar_columna(pie: Vector3, hacia_fuera: Vector3, normal: Vector3) -> void:
		var piedra: StandardMaterial3D = ConexionesPuzle3D._material(Color(0.42, 0.4, 0.42))
		var base := Node3D.new()
		add_child(base)
		base.global_transform = Transform3D(Basis.looking_at(normal, Vector3.UP), pie)   # -Z local mira a la sala
		_base_col = pie
		var an: float = 0.62
		var fo: float = 0.5
		var al: float = _alto_col
		for x in [-1.0, 1.0]:
			var pil := ConexionesPuzle3D._caja(Vector3(0.2, al, fo), piedra)
			pil.position = Vector3(x * (an * 0.5 - 0.1), al * 0.5, 0.0)
			base.add_child(pil)
		var fondo := ConexionesPuzle3D._caja(Vector3(an, al, 0.1), piedra)
		fondo.position = Vector3(0.0, al * 0.5, fo * 0.5 - 0.05)
		base.add_child(fondo)
		var zocalo := ConexionesPuzle3D._caja(Vector3(an + 0.06, 0.18, fo + 0.06), piedra)
		zocalo.position = Vector3(0.0, 0.09, 0.0)
		base.add_child(zocalo)
		var tapa := ConexionesPuzle3D._caja(Vector3(an + 0.06, 0.14, fo + 0.06), piedra)
		tapa.position = Vector3(0.0, al - 0.07, 0.0)
		base.add_child(tapa)
		# Agua dentro (crece desde el zócalo).
		_agua_col = ConexionesPuzle3D._caja(Vector3(an - 0.42, 1.0, fo - 0.14), _mat_relleno)
		_agua_col.position = Vector3(0.0, 0.18, 0.02)
		_agua_col.scale = Vector3(1.0, 0.001, 1.0)
		base.add_child(_agua_col)
		# Flotador de madera con la cremallera de hierro encima.
		_flotador = Node3D.new()
		base.add_child(_flotador)
		var madera := ConexionesPuzle3D._caja(Vector3(an - 0.44, 0.2, fo - 0.16), ConexionesPuzle3D._material(Color(0.62, 0.4, 0.2)))
		madera.position = Vector3(0.0, 0.1, 0.02)
		_flotador.add_child(madera)
		var hierro: StandardMaterial3D = ConexionesPuzle3D._material(Color(0.22, 0.22, 0.25))
		var barra := ConexionesPuzle3D._caja(Vector3(0.05, 1.0, 0.05), hierro)
		barra.position = Vector3(0.0, 0.7, 0.02)
		_flotador.add_child(barra)
		for k in range(8):
			var diente := ConexionesPuzle3D._caja(Vector3(0.05, 0.04, 0.04), hierro)
			diente.position = Vector3(0.045, 0.3 + k * 0.11, 0.02)
			_flotador.add_child(diente)
		_flotador.position = Vector3(0.0, 0.18, 0.0)
		# Engranaje arriba, delante, con el eje hacia la sala.
		_engranaje = Node3D.new()
		_engranaje.position = Vector3(0.0, al - 0.32, -fo * 0.5 - 0.06)
		base.add_child(_engranaje)
		var rueda := MeshInstance3D.new()
		var ci := CylinderMesh.new()
		ci.top_radius = 0.2
		ci.bottom_radius = 0.2
		ci.height = 0.07
		rueda.mesh = ci
		rueda.material_override = hierro
		rueda.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		_engranaje.add_child(rueda)
		for k in range(10):
			var d := ConexionesPuzle3D._caja(Vector3(0.07, 0.09, 0.07), hierro)
			var ang: float = TAU * k / 10.0
			d.position = Vector3(cos(ang) * 0.23, sin(ang) * 0.23, 0.0)
			d.rotation = Vector3(0.0, 0.0, ang)
			_engranaje.add_child(d)
		var eje := MeshInstance3D.new()
		var ce := CylinderMesh.new()
		ce.top_radius = 0.05
		ce.bottom_radius = 0.05
		ce.height = 0.12
		eje.mesh = ce
		eje.material_override = ConexionesPuzle3D._material(Color(0.62, 0.45, 0.25))
		eje.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		eje.position = Vector3(0.0, 0.0, -0.06)
		_engranaje.add_child(eje)
		# Pestillo que sale de la columna hacia la reja.
		var hacia_dentro: Vector3 = base.global_basis.inverse() * (-hacia_fuera)
		_pestillo = ConexionesPuzle3D._caja(Vector3(0.42, 0.1, 0.1), ConexionesPuzle3D._material(Color(0.55, 0.55, 0.6)))
		base.add_child(_pestillo)
		_pestillo_cerrado = hacia_dentro * (an * 0.5 + 0.12) + Vector3(0.0, ALTO_CERROJO, 0.0)
		_pestillo_abierto = hacia_dentro * (an * 0.5 - 0.15) + Vector3(0.0, ALTO_CERROJO, 0.0)
		_pestillo.position = _pestillo_cerrado

	func _process(delta: float) -> void:
		_t += delta
		cumplida = puzle != null and bool(puzle.call("_cumple", fuente_id, cond))
		var vel: float = VELOCIDAD * Terreno3D.casilla * delta
		var antes: float = cabeza
		if cumplida:
			cola = 0.0
			cabeza = move_toward(cabeza, total, vel)
		else:
			cola = move_toward(cola, cabeza, vel)
			if cola >= cabeza - 0.001:
				cola = 0.0
				cabeza = 0.0
		var lleno: bool = cumplida and cabeza >= total - 0.001
		# Relleno de cada tramo.
		for k in range(_rellenos.size()):
			var r: Dictionary = _rellenos[k]
			var piv: Node3D = r["pivote"]
			if piv == null:
				continue
			var l: float = r["largo"]
			var s0: float = largos[k]
			var ini: float = clampf(cola - s0, 0.0, l)
			var fin: float = clampf(cabeza - s0, 0.0, l)
			piv.visible = fin - ini > 0.005
			if piv.visible:
				var p0: Vector3 = puntos[k]
				var dir: Vector3 = ((puntos[k + 1] as Vector3) - p0) / l
				piv.global_position = p0 + dir * ini
				piv.scale = Vector3(1.0, 1.0, (fin - ini) / l)
		# Fuego: llamitas que tiemblan donde hay aceite ardiendo.
		for ll in _llamas:
			var nodo: Node3D = ll["nodo"]
			var s: float = ll["s"]
			nodo.visible = s >= cola and s <= cabeza
			if nodo.visible:
				var f: float = 0.8 + 0.35 * sin(_t * 11.0 + s * 7.0) + 0.15 * sin(_t * 23.0 + s * 3.0)
				nodo.scale = Vector3(1.0, f, 1.0)
		if contenido == "fuego" and _mat_relleno != null:
			_mat_relleno.emission_energy_multiplier = 1.1 + 0.3 * sin(_t * 9.0)
		# Cadena: se desliza mientras se tensa o se afloja; tensa, clara.
		if contenido == "cadena" and not _eslabones.is_empty():
			if absf(cabeza - antes) > 0.0001 or cola > 0.0:
				_colocar_eslabones(cabeza * 0.35 - cola * 0.35)
			_mat_cadena.albedo_color = Color(0.33, 0.33, 0.36).lerp(Color(0.72, 0.72, 0.76), clampf(cabeza / maxf(total, 0.01), 0.0, 1.0))
		# Columna con flotador.
		if _flotador != null:
			var objetivo: float = 0.0
			if lleno and _pulsador != null:
				var rearme: float = float(_pulsador.get("rearme"))
				# Se llena hasta arriba y, con `rearme`, baja por la fuga: arriba el primer 15 % del tiempo, abajo justo al acabar.
				objetivo = 1.0 if rearme <= 0.0 else clampf(float(_pulsador.get("_t_rearme")) / rearme * 1.15, 0.0, 1.0)
			var antes_n: float = nivel
			if objetivo > nivel:
				nivel = move_toward(nivel, objetivo, delta * 3.0)          # sube rápido (≈ 0,3 s)
			else:
				nivel = move_toward(nivel, objetivo, delta * (1.5 if cumplida else 4.0))
			if cumplida and nivel >= 0.9:
				_col_arriba = true
			elif not cumplida:
				_col_arriba = false
			var sube: float = (_alto_col - 1.45) * nivel
			_agua_col.scale = Vector3(1.0, maxf(sube + 0.02, 0.001), 1.0)
			_agua_col.position.y = 0.18 + _agua_col.scale.y * 0.5
			_flotador.position.y = 0.18 + sube
			_engranaje.rotation.z = -nivel * TAU * 0.6
			if nivel > 0.02 and nivel < antes_n and _pulsador != null and float(_pulsador.get("rearme")) > 0.0:
				_gotear(delta)
		# Cerrojo.
		var abrir: bool = _col_arriba if _flotador != null else lleno     # la columna: abierto desde que el flotador llega arriba hasta que la pila se rearma
		if abrir != cerrojo_abierto:
			cerrojo_abierto = abrir
			if abrir:
				Sfx.play(self, "mecanismo_asienta")
			if _pestillo != null:
				var tw: Tween = create_tween()
				tw.tween_property(_pestillo, "position", _pestillo_abierto if abrir else _pestillo_cerrado, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if _boca_mat != null:
			var col: Color = COLOR[contenido]
			_boca_mat.emission_enabled = lleno
			_boca_mat.emission = col
			_boca_mat.emission_energy_multiplier = 1.4
			_boca_mat.albedo_color = col if lleno else col.darkened(0.45)

	## La fuga de la columna: gotas que caen por la grieta de la base mientras se vacía.
	func _gotear(delta: float) -> void:
		_t_gota -= delta
		if _t_gota > 0.0 or not is_inside_tree():
			return
		_t_gota = 0.22
		var g := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.035
		sm.height = 0.07
		g.mesh = sm
		g.material_override = _mat_relleno
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g)
		g.global_position = _base_col + Vector3(randf_range(-0.12, 0.12), 0.2, randf_range(-0.12, 0.12))
		var tw: Tween = create_tween()
		tw.tween_property(g, "global_position:y", _base_col.y, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(g.queue_free)


## Camino más corto por casillas libres (4 vecinas). `ocupadas`: casillas con piezas, que se evitan salvo el principio y el final.
static func _camino(desde: Vector2i, hasta: Vector2i, ocupadas: Dictionary) -> Array:
	if desde == hasta:
		return [desde]
	var previo: Dictionary = {desde: desde}
	var cola: Array = [desde]
	var vecinas: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not cola.is_empty():
		var c: Vector2i = cola.pop_front()
		if c == hasta:
			break
		for v in vecinas:
			var n: Vector2i = c + (v as Vector2i)
			if previo.has(n):
				continue
			if absi(n.x - desde.x) + absi(n.y - desde.y) > MAX_CASILLAS * 2:
				continue
			if n != hasta and (Terreno3D.bloqueada(n) or ocupadas.has(n) or Terreno3D.letra_de(n) == "#"):
				continue
			previo[n] = c
			cola.append(n)
	if not previo.has(hasta):
		return []
	var ruta: Array = [hasta]
	var x: Vector2i = hasta
	while x != desde:
		x = previo[x]
		ruta.push_front(x)
	if ruta.size() - 1 > MAX_CASILLAS:
		return []
	# Quitar los puntos intermedios de los tramos rectos.
	var limpia: Array = [ruta[0]]
	for k in range(1, ruta.size() - 1):
		var d0: Vector2i = (ruta[k] as Vector2i) - (ruta[k - 1] as Vector2i)
		var d1: Vector2i = (ruta[k + 1] as Vector2i) - (ruta[k] as Vector2i)
		if d0 != d1:
			limpia.append(ruta[k])
	limpia.append(ruta[ruta.size() - 1])
	return limpia


## Quita los puntos donde el surco daría media vuelta (ir hasta el centro de la casilla de delante y volver a la jamba del mismo lado).
static func _sin_retrocesos(pts: Array) -> Array:
	var r: Array = pts.duplicate()
	var cambio: bool = true
	while cambio and r.size() > 2:
		cambio = false
		for k in range(1, r.size() - 1):
			var d0: Vector3 = (r[k] as Vector3) - (r[k - 1] as Vector3)
			var d1: Vector3 = (r[k + 1] as Vector3) - (r[k] as Vector3)
			if d0.length() < 0.01 or d1.length() < 0.01 or d0.normalized().dot(d1.normalized()) < -0.99:
				r.remove_at(k)
				cambio = true
				break
	return r


## La misma polilínea desplazada `d` m a su derecha (en el suelo), con las esquinas en inglete.
static func _desplazar(pts: Array, d: float) -> Array:
	if absf(d) < 0.001 or pts.size() < 2:
		return pts
	var res: Array = []
	for k in range(pts.size()):
		var dir_a: Vector3 = Vector3.ZERO
		var dir_b: Vector3 = Vector3.ZERO
		if k > 0:
			dir_a = ((pts[k] as Vector3) - (pts[k - 1] as Vector3))
			dir_a.y = 0.0
			dir_a = dir_a.normalized()
		if k < pts.size() - 1:
			dir_b = ((pts[k + 1] as Vector3) - (pts[k] as Vector3))
			dir_b.y = 0.0
			dir_b = dir_b.normalized()
		var dir: Vector3 = (dir_a + dir_b)
		if dir.length() < 0.001:
			dir = dir_b if dir_b != Vector3.ZERO else dir_a
		dir = dir.normalized()
		var lado := Vector3(-dir.z, 0.0, dir.x)
		var f: float = 1.0
		if dir_a != Vector3.ZERO and dir_b != Vector3.ZERO:
			f = 1.0 / maxf(0.5, lado.dot(Vector3(-dir_a.z, 0.0, dir_a.x)))
		res.append((pts[k] as Vector3) + lado * d * f)
	return res
