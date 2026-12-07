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
##   · lo demás (placas, botones…) -> una cadena que se tensa y se desliza; con las piezas Meshy, una CUERDA CON POLEAS
##     (`cuerda_polea_3d.gd`): rueda en cada esquina, polea al pie del marco y se tensa desde el activador.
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
const CUERDA_POLEA = preload("res://objetos/cuerda_polea_3d.gd")     ## 7/12: la cuerda con poleas de las conexiones de cadena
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
	var _aguas_pieza: Array = []               ## 7/12: {nodo: lámina de un recto o codo, s_ini, s_fin: el trozo del surco que cubre}
	var _llamas: Array = []                    ## {nodo, s}
	var _eslabones: Array = []
	var _mat_relleno: StandardMaterial3D = null
	var _mat_surco_agua: Material = null        ## el del surco: la misma agua, con el contacto de su poco hondo
	var _mat_dentro: Material = null            ## lo que se ve correr: con agua, el agua aprobada; si no, `_mat_relleno`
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
	# 7/12: piezas de Meshy (AcueductoMeshy): sin ellas, las cajas de siempre
	var _meshy: bool = false
	var _normal: Vector3 = Vector3.FORWARD
	var _col_modelo: Node3D = null             ## la columna (unidades del GLB): el agua, el flotador y el engranaje van dentro
	var _col_k_flot: float = 1.0
	var _col_y0: float = 0.0                   ## suelo del pozo (la entrada)
	var _col_ymax: float = 0.0                 ## agua más alta (la cremallera no sale por la tapa)
	var _rueda: Node3D = null                  ## la rueda de la polea (cadena)
	var _cuerda: Node3D = null          ## 7/12: con piezas de Meshy, la cadena es una cuerda con poleas (objetos/cuerda_polea_3d.gd)
	var _k_polea: float = 1.0
	var _llama_cuenco: Node3D = null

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
		_normal = normal
		_meshy = AcueductoMeshy.hay("surco_recto") and AcueductoMeshy.hay("surco_codo") and (not es_columna or AcueductoMeshy.hay("columna") and AcueductoMeshy.hay("flotador"))
		var pie: Vector3 = centro + a * lado * (jamba + (0.2 if es_columna else 0.0)) + normal * (0.45 if es_columna else 0.32)
		pie.y = Terreno3D.y_pies(delante) + 0.01
		# Con la columna de Meshy el surco acaba en su ENTRADA (abajo, delante, mirando a la sala), no en su pie.
		var entrada_col: Vector3 = Vector3.INF
		if _meshy and es_columna:
			var mc: Dictionary = AcueductoMeshy.m("columna")
			var kcol: float = _alto_col / float(mc["alto"])
			var t_base := Transform3D(Basis.looking_at(normal, Vector3.UP), pie)
			var t_mod := Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(kcol, kcol, kcol)), Vector3.ZERO)
			entrada_col = t_base * t_mod * AcueductoMeshy.v3(mc["entrada"])
			entrada_col.y = pie.y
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
		var fin: Vector3 = entrada_col if entrada_col != Vector3.INF else pie
		var esquina: Vector3 = ultimo + a * a.dot(fin - ultimo)
		if esquina.distance_to(ultimo) > 0.05:
			pts.append(esquina)
		pts.append(fin)
		pts = ConexionesPuzle3D._sin_retrocesos(pts)
		# Separar surcos que van juntos.
		if n > 1:
			pts = ConexionesPuzle3D._desplazar(pts, (float(i) - float(n - 1) * 0.5) * SEPARA)
			pts[pts.size() - 1] = fin
		# 7/12: con las piezas de Meshy el surco va a escuadra (rectos y codos): ruta con giros de 90°.
		if _meshy:
			pts = _ruta_a_escuadra(pts, normal if es_columna else a)
		# Sale del borde del activador, no de su centro (el embudo de Meshy ya lo pone en la boca de su caño).
		var con_cano: bool = _pulsador != null and (_pulsador as Object).get("_embudo_modelo") != null
		if pts.size() >= 2 and not con_cano:
			var d0: Vector3 = (pts[1] - pts[0])
			if d0.length() > 0.6:
				pts[0] = pts[0] + d0.normalized() * 0.45
		var y_cerrojo: float = pie.y + ALTO_CERROJO + piso * 0.55
		if not es_columna:
			pts.append(Vector3(pie.x, y_cerrojo - (0.5 if _meshy else 0.3), pie.z))      # sube por el marco hasta la boca del cerrojo
		# El caño del embudo apunta a donde sale el surco (con el GLB, el embudo entero gira y el surco empieza en la boca del caño).
		if _pulsador != null and pts.size() >= 2:
			var d: Vector3 = (pts[1] as Vector3) - (pts[0] as Vector3)
			d.y = 0.0
			if con_cano:
				# el caño mira por el primer tramo y el embudo se corre de lado hasta que su boca cae en la línea del surco
				(_pulsador as Object).call("orientar_cano", d, pts[1])
				var sal: Vector3 = (_pulsador as Object).call("salida_cano")
				pts[0] = Vector3(sal.x, (pts[0] as Vector3).y, sal.z)
			else:
				var cano: Node3D = (_pulsador as Node).find_child("Caño", false, false) as Node3D
				if cano != null and d.length() > 0.01:
					d = d.normalized()
					cano.position = Vector3(d.x * 0.4, 0.1, d.z * 0.4)
					cano.rotation.y = atan2(d.x, d.z)
		puntos = pts
		_medir()
		_dibujar_surco()
		if es_columna:
			if _meshy:
				_dibujar_columna_meshy(pie, a * lado, normal)
			else:
				_dibujar_columna(pie, a * lado, normal)
		elif _meshy and AcueductoMeshy.hay("cerrojo"):
			_dibujar_cerrojo_meshy(Vector3(pie.x, y_cerrojo, pie.z), a * lado, normal)
		else:
			_dibujar_cerrojo(Vector3(pie.x, y_cerrojo, pie.z), a * lado, normal)
		set_process(true)

	## Ruta a escuadra del principio al final de `pts`. Si el camino por casillas es corto (activador junto a la reja), un solo giro en L
	## con el ÚLTIMO tramo a lo largo de `ultimo_eje` (la columna: entrando de frente; el cerrojo: pegado al muro). Si es largo, el mismo
	## camino con un punto de giro donde dos puntos seguidos no están alineados. Tramos de menos de 0,3 u se quitan sin dejar sesgo (_sin_quiebros).
	func _ruta_a_escuadra(pts: Array, ultimo_eje: Vector3) -> Array:
		var s: Vector3 = pts[0]
		var e: Vector3 = pts[pts.size() - 1]
		var res: Array = [s]
		if pts.size() <= 4:
			var eje: Vector3 = Vector3(absf(ultimo_eje.x), 0.0, absf(ultimo_eje.z))
			var k: Vector3 = Vector3(s.x, s.y, e.z) if eje.x > eje.z else Vector3(e.x, s.y, s.z)
			# 7/12: si esa L bordea el muro POR DENTRO (pisa casillas de pared lejos de la reja), la otra L: por la sala y entrando de frente
			var otra: Vector3 = Vector3(e.x, s.y, s.z) if eje.x > eje.z else Vector3(s.x, s.y, e.z)
			if _en_pared([s, k, e]) > _en_pared([s, otra, e]):
				k = otra
			if k.distance_to(s) > 0.3 and k.distance_to(e) > 0.3:
				res.append(k)
		else:
			for i in range(1, pts.size()):
				var p: Vector3 = pts[i]
				var q: Vector3 = res[res.size() - 1]
				if absf(p.x - q.x) > 0.05 and absf(p.z - q.z) > 0.05:
					var prev_dir_x: bool = res.size() >= 2 and absf((q - (res[res.size() - 2] as Vector3)).x) > 0.05
					var k2: Vector3 = Vector3(p.x, q.y, q.z) if prev_dir_x else Vector3(q.x, q.y, p.z)
					res.append(k2)
				res.append(p)
			res.remove_at(res.size() - 1)
		res.append(e)
		return _sin_quiebros(res)

	## 7/12: fuera los tramos de menos de 0,3 u SIN dejar diagonales. Antes se quitaba el punto y quedaba un tramo sesgado (el quiebro de
	## 0,16 u que deja `_desplazar` al volver al pie del cerrojo o a la entrada de la columna); ahora el tramo de antes (o el de después) se
	## corre ese poco de lado, a escuadra. El final (entrada de la columna o pie del cerrojo) no se mueve; el principio sí, ese poco (sale
	## igual del activador, y con el embudo el surco empieza luego en la boca del caño).
	static func _sin_quiebros(entrada: Array) -> Array:
		var r: Array = _sin_alineados(entrada)
		var vueltas: int = 0
		var cambio: bool = true
		while cambio and vueltas < 20:
			cambio = false
			vueltas += 1
			for j in range(r.size() - 1):
				var d: Vector3 = (r[j + 1] as Vector3) - (r[j] as Vector3)
				if absf(d.y) > 0.05 or d.length() >= 0.3:
					continue
				if j >= 1:
					r[j - 1] = (r[j - 1] as Vector3) + Vector3(d.x, 0.0, d.z)
					r[j] = (r[j] as Vector3) + Vector3(d.x, 0.0, d.z)
					r.remove_at(j + 1 if j + 1 < r.size() - 1 else j)
				elif j + 2 <= r.size() - 2:
					r[j + 1] = (r[j + 1] as Vector3) - Vector3(d.x, 0.0, d.z)
					r[j + 2] = (r[j + 2] as Vector3) - Vector3(d.x, 0.0, d.z)
					r.remove_at(j + 1)
				elif r.size() > 2 and j > 0 and j < r.size() - 2:
					r.remove_at(j + 1)                       # sin sitio para correrlo: se queda el sesgo de antes
				else:
					continue
				r = _sin_alineados(r)
				cambio = true
				break
		return r

	## Cuántas muestras (cada 0,3 u) de la polilínea caen en casillas de pared que no son el marco de la reja (a una casilla del final).
	static func _en_pared(pts: Array) -> int:
		var fin: Vector2i = Terreno3D.celda_de(pts[pts.size() - 1])
		var n: int = 0
		for k in range(pts.size() - 1):
			var a: Vector3 = pts[k]
			var b: Vector3 = pts[k + 1]
			var pasos: int = maxi(1, ceili(a.distance_to(b) / 0.3))
			for i in range(pasos + 1):
				var cc: Vector2i = Terreno3D.celda_de(a.lerp(b, float(i) / pasos))
				if Terreno3D.letra_de(cc) == "#" and maxi(absi(cc.x - fin.x), absi(cc.y - fin.y)) > 1:
					n += 1
		return n

	## Quita los puntos intermedios de tramos que siguen la misma dirección o vuelven sobre ella (y los repetidos).
	static func _sin_alineados(pts: Array) -> Array:
		var r: Array = [pts[0]]
		for k in range(1, pts.size() - 1):
			var a: Vector3 = r[r.size() - 1]
			var p: Vector3 = pts[k]
			var b: Vector3 = pts[k + 1]
			if p.distance_to(a) < 0.01:
				continue
			if absf((p - a).normalized().dot((b - p).normalized())) > 0.999:
				continue                                         # sigue recto o da media vuelta sobre sí mismo
			r.append(p)
		r.append(pts[pts.size() - 1])
		return r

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
		# 7/12 (Pablo: «el agua tiene que comportarse como el agua aprobada»): el agua del surco, de la columna y de sus gotas es el
		# líquido oficial del juego, el mismo de los recipientes (cáusticas que se mueven, Fresnel, espuma donde toca la piedra).
		_mat_dentro = AcueductoMeshy.material_agua() if contenido == "agua" else _mat_relleno
		_mat_surco_agua = AcueductoMeshy.material_agua(true) if contenido == "agua" else _mat_relleno
		# 7/12: con las piezas de Meshy, el surco es de rectos y codos, y lo que corre va por el FONDO de su canal, con su ancho.
		var agua: Vector2 = AcueductoMeshy.agua_surco() if _meshy else Vector2(ALTO * 0.35, ANCHO * 0.62)
		var surco_n: Node3D = null
		if _meshy:
			# con cuerda, la subida por el marco va al aire (la cuerda sube tensa de la polea del pie al cerrojo): sin surco de pie
			var pts_surco: Array = puntos
			if _con_cuerda() and puntos.size() >= 3 and absf(((puntos[puntos.size() - 1] as Vector3) - (puntos[puntos.size() - 2] as Vector3)).normalized().y) > 0.9:
				pts_surco = puntos.slice(0, puntos.size() - 1)
			surco_n = AcueductoMeshy.tender_surco(pts_surco, _normal)
			add_child(surco_n)
			if pts_surco.size() < puntos.size() and pts_surco.size() >= 2:
				# el surco acaba en la polea del pie del muro: lo que se pasaba del último recto se recorta (sin deformarlo; la base de
				# la polea tapa el corte)
				var pie_c: Vector3 = pts_surco[pts_surco.size() - 1]
				var dir_c: Vector3 = (pie_c - (pts_surco[pts_surco.size() - 2] as Vector3))
				dir_c.y = 0.0
				if dir_c.length() > 0.01:
					dir_c = dir_c.normalized()
					for pz in surco_n.get_children():
						AcueductoMeshy.recortar(pz as Node3D, Plane(dir_c, pie_c + dir_c * 0.03))
		# 7/12 (Pablo: «que el agua se comporte dentro del molde del asset»): con agua, cada recto y cada codo llevan SU lámina, sacada de
		# la rejilla del fondo de su canal (`AcueductoMeshy.lamina_rejilla`, de `scripts/medir_agua.py`): llega justo a las paredes, sigue la
		# curva del codo y lo que serpentea el canal de Meshy, y no pasa de donde la pieza rebosaría. Cada recto, solo su trozo del tramo.
		var molde: bool = _meshy and contenido == "agua" and surco_n != null and AcueductoMeshy.m("surco_recto").has("rejilla") \
				and AcueductoMeshy.m("surco_codo").has("rejilla")
		for k in range(puntos.size() - 1):
			var p0: Vector3 = puntos[k]
			var p1: Vector3 = puntos[k + 1]
			var l: float = p0.distance_to(p1)
			if l < 0.01:
				_rellenos.append({"pivote": null, "largo": l})
				continue
			var dir: Vector3 = (p1 - p0) / l
			var arriba: Vector3 = Vector3.UP if absf(dir.y) < 0.9 else (_normal if _meshy else Vector3(0.0, 0.0, 1.0))
			if not _meshy:
				# El surco (piedra oscura, un poco más largo para cerrar las esquinas).
				var s := ConexionesPuzle3D._caja(Vector3(ANCHO, ALTO, l + ANCHO), mat_s)
				add_child(s)
				s.global_transform = Transform3D(Basis.looking_at(dir, arriba), (p0 + p1) * 0.5)
			# Lo que corre dentro: un pivote en p0 que se estira a lo largo del tramo.
			var piv := Node3D.new()
			add_child(piv)
			piv.global_transform = Transform3D(Basis.looking_at(dir, arriba), p0)
			if contenido != "cadena":
				var largo_r: float = l + (agua.y if _meshy else 0.0)          # con piezas: medio ancho de más por punta, cierra los codos
				var r := ConexionesPuzle3D._caja(Vector3(agua.y * (0.98 if _meshy else 1.0), 0.012 if _meshy else ALTO * 0.6, largo_r), _mat_surco_agua)
				if _meshy and contenido == "agua":
					# una sola lámina (como la del embudo): la caja fina ponía dos capas de agua, una encima de otra
					var pl := PlaneMesh.new()
					pl.size = Vector2(agua.y * 0.98, largo_r)
					r.mesh = pl
				r.position = Vector3(0.0, agua.x, -l * 0.5)
				r.visible = not molde                                     # con molde, el agua va en las piezas
				piv.add_child(r)
			piv.visible = false
			_rellenos.append({"pivote": piv, "largo": l})
		if molde:
			var corte_ini: Array = surco_n.get_meta("corte_ini", [])
			var corte_fin: Array = surco_n.get_meta("corte_fin", [])
			var nivel_r: float = AcueductoMeshy.nivel_agua("surco_recto", AcueductoMeshy.k_recto())
			var nivel_c: float = AcueductoMeshy.nivel_agua("surco_codo", AcueductoMeshy.k_codo())
			for pz in surco_n.get_children():
				var nodo: Node = pz as Node
				var malla: ArrayMesh = null
				var s_ini: float = 0.0
				var s_fin: float = 0.0
				if nodo.has_meta("tramo"):
					var kt: int = int(nodo.get_meta("tramo"))
					malla = AcueductoMeshy.lamina_rejilla("surco_recto", nivel_r, float(nodo.get_meta("x_min")), float(nodo.get_meta("x_max")))
					s_ini = float(largos[kt]) + float(nodo.get_meta("s_ini"))
					s_fin = float(largos[kt]) + float(nodo.get_meta("s_fin"))
				elif nodo.has_meta("k"):
					var kc: int = int(nodo.get_meta("k"))
					malla = AcueductoMeshy.lamina_rejilla("surco_codo", nivel_c)
					s_ini = float(largos[kc]) - float(corte_fin[kc - 1])
					s_fin = float(largos[kc]) + float(corte_ini[kc])
				if malla == null:
					continue
				var mi := MeshInstance3D.new()
				mi.name = "LaminaAgua"
				mi.mesh = malla
				mi.material_override = _mat_surco_agua
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visible = false
				nodo.add_child(mi)
				# (dentro del surco: un codo pegado al activador mete su brazo debajo, s < 0, y se veía lleno en reposo)
				_aguas_pieza.append({"nodo": mi, "s_ini": maxf(s_ini, 0.0), "s_fin": minf(s_fin, total)})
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
		if contenido == "cadena" and not _con_cuerda():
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

	## 7/12: la cadena de las piezas de Meshy es una cuerda con poleas (la polea, del set de Meshy; sin ella, los eslabones de siempre).
	func _con_cuerda() -> bool:
		return contenido == "cadena" and _meshy and AcueductoMeshy.hay("polea") and AcueductoMeshy.hay("cerrojo")

	## La cuerda: por el camino de la conexión, con la subida hasta `atada` (debajo del cerrojo, donde tira del pestillo).
	func _montar_cuerda(atada: Vector3) -> void:
		var pts: Array = puntos.duplicate()
		pts[pts.size() - 1] = atada
		_cuerda = CUERDA_POLEA.new()
		_cuerda.name = "CuerdaPolea"
		add_child(_cuerda)
		_cuerda.call("montar", pts, _normal, find_child("SurcoMeshy", false, false))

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
		_agua_col = ConexionesPuzle3D._caja(Vector3(an - 0.42, 1.0, fo - 0.14), _mat_dentro)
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

	## 7/12: la columna de Meshy. Va de pie en `pie`, con la ranura mirando a la sala. Dentro (en unidades del GLB, medidas de
	## AcueductoMeshy): el agua, que sube desde el suelo del pozo (la entrada) detrás de la ranura; el flotador, que flota en ella con su
	## calado, y el engranaje del GLB, que gira lo que sube la cremallera (piñón y cremallera). El pestillo es un cerrojo de Meshy en el lado
	## de la columna que da a la reja.
	func _dibujar_columna_meshy(pie: Vector3, hacia_fuera: Vector3, normal: Vector3) -> void:
		var mc: Dictionary = AcueductoMeshy.m("columna")
		var mf: Dictionary = AcueductoMeshy.m("flotador")
		var base := Node3D.new()
		add_child(base)
		base.global_transform = Transform3D(Basis.looking_at(normal, Vector3.UP), pie)
		_base_col = pie
		var kcol: float = _alto_col / float(mc["alto"])
		_col_modelo = AcueductoMeshy.pieza("columna")
		base.add_child(_col_modelo)
		_col_modelo.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(kcol, kcol, kcol)), Vector3.ZERO)
		_engranaje = _col_modelo.find_child("engranaje", true, false) as Node3D
		var rx: Array = mc["ranura_x"]
		var ry: Array = mc["ranura_y"]
		var ancho_r: float = float(rx[1]) - float(rx[0])
		var x_r: float = (float(rx[0]) + float(rx[1])) * 0.5
		var z_fondo: float = float(mc["ranura_fondo"])
		var z_cara: float = float(mc["cara_delante"])
		_col_y0 = AcueductoMeshy.v3(mc["entrada"]).y
		# Agua del pozo: algo más ancha que la ranura (los bordes quedan tras la piedra), del fondo del pozo a justo detrás de la cara.
		# 7/12: «justo detrás» = un 8 % del hondo del pozo: en la columna de cueva la grieta se abre arriba y, a 3 mm de la cara, las
		# esquinas del agua se veían por fuera (lo vio `molde_agua.gd` en `prueba_conexiones_combinaciones.gd`)
		var z_agua: float = z_cara - maxf(0.003, 0.08 * (z_cara - z_fondo))
		_agua_col = MeshInstance3D.new()
		_agua_col.name = "AguaPozo"
		var caja := BoxMesh.new()
		caja.size = Vector3(ancho_r * 1.25, 1.0, z_agua - z_fondo)
		_agua_col.mesh = caja
		_agua_col.material_override = _mat_dentro
		_agua_col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_agua_col.position = Vector3(x_r, _col_y0, (z_agua + z_fondo) * 0.5)
		_agua_col.scale = Vector3(1.0, 0.001, 1.0)
		_col_modelo.add_child(_agua_col)
		# Flotador: un poco más estrecho que la ranura; su cremallera no puede salir por la tapa.
		_col_k_flot = ancho_r * 0.92 / float(mf["ancho"])
		_flotador = AcueductoMeshy.pieza("flotador")
		_col_modelo.add_child(_flotador)
		_flotador.scale = Vector3(_col_k_flot, _col_k_flot, _col_k_flot)
		var hb: float = float(mf["bloque_alto"]) * _col_k_flot
		var calado: float = AcueductoMeshy.CALADO * hb
		var tope_barra: float = float(mc["alto"]) - 0.006 - float(mf["barra_arriba"]) * _col_k_flot + calado
		var tope_ranura: float = float(ry[1]) - (hb - calado) - 0.004
		_col_ymax = minf(tope_barra, tope_ranura)
		_flotador.position = Vector3(x_r, _col_y0, (z_cara + z_fondo) * 0.5)
		# Cerrojo en el lado de la columna que da a la reja, a la altura de siempre.
		var medio_ancho: float = float((mc["tam"] as Array)[0]) * kcol * 0.5
		if AcueductoMeshy.hay("cerrojo"):
			_dibujar_cerrojo_meshy(pie - hacia_fuera * (medio_ancho + 0.02) + Vector3(0.0, ALTO_CERROJO, 0.0) + normal * 0.05, hacia_fuera, normal, false)

	## Nivel de la columna (0..1) a la altura del agua, del flotador y al giro del engranaje.
	func _poner_columna_meshy() -> void:
		var mf: Dictionary = AcueductoMeshy.m("flotador")
		var hb: float = float(mf["bloque_alto"]) * _col_k_flot
		var calado: float = AcueductoMeshy.CALADO * hb
		var y_agua: float = lerpf(_col_y0, _col_ymax, nivel)
		var y_flot: float = maxf(_col_y0, y_agua - calado)         # sin agua bastante, descansa en el fondo
		_agua_col.scale = Vector3(1.0, maxf(y_agua - _col_y0, 0.0005), 1.0)
		_agua_col.position.y = _col_y0 + _agua_col.scale.y * 0.5
		_agua_col.visible = y_agua > _col_y0 + 0.001
		_flotador.position.y = y_flot
		if _engranaje != null:
			var r: float = float(AcueductoMeshy.m("columna")["engranaje_radio"]) * 0.85        # radio primitivo, ~ el 85 % del exterior
			_engranaje.rotation.x = -(y_flot - _col_y0) / r

	## 7/12: cerrojo de Meshy en el marco: la placa contra el marco, el frente a la sala, el pestillo hacia la reja (se refleja si la reja
	## queda del otro lado: el modelo no es simétrico). Debajo, la boca de su elemento: cuenco de bronce (fuego), polea (cadena) o lo de siempre.
	func _dibujar_cerrojo_meshy(pos: Vector3, hacia_fuera: Vector3, normal: Vector3, con_boca: bool = true) -> void:
		var mc: Dictionary = AcueductoMeshy.m("cerrojo")
		var base := Node3D.new()
		add_child(base)
		base.global_transform = Transform3D(Basis.looking_at(normal, Vector3.UP), pos)   # -Z local mira a la sala
		var k: float = 0.55 / float(mc["alto"])
		var modelo: Node3D = AcueductoMeshy.pieza("cerrojo")
		base.add_child(modelo)
		var hacia_dentro: Vector3 = base.global_basis.inverse() * (-hacia_fuera)
		var refleja: bool = hacia_dentro.x > 0.0
		modelo.transform = Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(-k if refleja else k, k, k)), Vector3.ZERO)
		_pestillo = modelo.find_child("pestillo", true, false) as Node3D
		if _pestillo != null:
			_pestillo_cerrado = _pestillo.position
			_pestillo_abierto = _pestillo.position - Vector3(float(mc["pestillo_recorrido"]), 0.0, 0.0)
		if not con_boca:
			return
		var zocalo: Vector3 = modelo.global_transform * AcueductoMeshy.v3(mc["boca"])          # la parte de abajo del cerrojo
		var col: Color = COLOR[contenido]
		_boca_mat = ConexionesPuzle3D._material(col.darkened(0.45))
		match contenido:
			"fuego":
				if AcueductoMeshy.hay("cuenco_fuego"):
					var mq: Dictionary = AcueductoMeshy.m("cuenco_fuego")
					var kq: float = 0.4 / float((mq["tam"] as Array)[0])
					var cu: Node3D = AcueductoMeshy.pieza("cuenco_fuego")
					add_child(cu)
					# la escuadra (+X del GLB) contra el marco; la boca justo bajo el cerrojo
					cu.global_transform = Transform3D(base.global_basis * Basis(Vector3.UP, -PI * 0.5).scaled(Vector3(kq, kq, kq)), zocalo - Vector3(0.0, float((mq["tam"] as Array)[1]) * kq + 0.02, 0.0))
					# aceite: lámina a 3/4 del rebose, oscura y brillante; arde con una llama cuando llega el fuego
					var aceite := MeshInstance3D.new()
					var nivel_a: float = float(mq["fondo_alto"]) + (float(mq["rebosa_alto"]) - float(mq["fondo_alto"])) * 0.75
					aceite.mesh = AcueductoMeshy.lamina(mq, nivel_a)
					aceite.material_override = _boca_mat
					cu.add_child(aceite)
					_llama_cuenco = MeshInstance3D.new()
					var cono := CylinderMesh.new()
					cono.top_radius = 0.0
					cono.bottom_radius = float(mq["radio_boca"]) * 0.8
					cono.height = 0.25 / kq
					(_llama_cuenco as MeshInstance3D).mesh = cono
					(_llama_cuenco as MeshInstance3D).material_override = ConexionesPuzle3D._material(Color(1.0, 0.42, 0.14), 2.2)
					var bc: Vector3 = AcueductoMeshy.v3(mq["boca_centro"])
					_llama_cuenco.position = Vector3(bc.x, nivel_a + cono.height * 0.5, bc.z)
					_llama_cuenco.visible = false
					cu.add_child(_llama_cuenco)
					return
			"cadena":
				if _con_cuerda():
					_montar_cuerda(zocalo - Vector3(0.0, 0.02, 0.0))      # la polea va al pie del muro, con la cuerda
					return
				if AcueductoMeshy.hay("polea"):
					var mp: Dictionary = AcueductoMeshy.m("polea")
					_k_polea = 0.36 / float((mp["tam"] as Array)[1])
					var po: Node3D = AcueductoMeshy.pieza("polea")
					add_child(po)
					# la placa de la polea contra el marco (su -Y hacia la pared), el eje de la rueda a lo ancho del marco
					po.global_transform = Transform3D(base.global_basis * Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3(_k_polea, _k_polea, _k_polea)), Vector3(pos.x, zocalo.y - 0.22, pos.z))
					_rueda = po.find_child("rueda", true, false) as Node3D
					return
		# pulso y agua: la boca simple de siempre
		var boca := MeshInstance3D.new()
		if contenido == "pulso":
			var pr := PrismMesh.new()
			pr.size = Vector3(0.18, 0.26, 0.18)
			boca.mesh = pr
		else:
			var to := TorusMesh.new()
			to.inner_radius = 0.06
			to.outer_radius = 0.13
			boca.mesh = to
			boca.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		boca.material_override = _boca_mat
		add_child(boca)
		boca.global_position = zocalo - Vector3(0.0, 0.14, 0.0)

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
		for ac in _aguas_pieza:
			(ac["nodo"] as Node3D).visible = cabeza > float(ac["s_ini"]) + 0.01 and cola < float(ac["s_fin"]) - 0.01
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
		# 7/12 · Cuerda: se tensa desde el activador (con la cabeza), corre y gira las poleas; al soltarse vuelve la holgura (con la cola).
		if _cuerda != null and (absf(cabeza - antes) > 0.0001 or cola > 0.0):
			_cuerda.call("poner", cabeza / maxf(total, 0.01), cola / maxf(total, 0.01) if cola > 0.0 else 0.0)
		# Cadena: se desliza mientras se tensa o se afloja; tensa, clara.
		if contenido == "cadena" and not _eslabones.is_empty():
			if absf(cabeza - antes) > 0.0001 or cola > 0.0:
				_colocar_eslabones(cabeza * 0.35 - cola * 0.35)
				if _rueda != null:
					# la rueda gira lo que corre la cadena por su garganta
					_rueda.rotation.x = -(cabeza * 0.35 - cola * 0.35) / maxf(float(AcueductoMeshy.m("polea")["garganta_radio"]) * _k_polea, 0.01)
			_mat_cadena.albedo_color = Color(0.33, 0.33, 0.36).lerp(Color(0.72, 0.72, 0.76), clampf(cabeza / maxf(total, 0.01), 0.0, 1.0))
		if _llama_cuenco != null:
			_llama_cuenco.visible = cumplida and cabeza >= total - 0.001
			if _llama_cuenco.visible:
				_llama_cuenco.scale = Vector3(1.0, 0.85 + 0.3 * sin(_t * 11.0) + 0.1 * sin(_t * 23.0), 1.0)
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
			if _col_modelo != null:
				_poner_columna_meshy()
			else:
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
		g.material_override = _mat_dentro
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
