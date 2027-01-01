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
## TRASVASE (7/12): el embudo se vacía por el caño con un chorro mientras el frente de agua avanza dentro de cada pieza; la columna
## sube al llegar.
## T y PUENTE (7/12): si un mismo activador abre dos cosas, la segunda conexión sigue la ruta de la primera hasta un punto J y sale
## en perpendicular por un SURCO EN T (`_ruta_t`, `poner_t`; con cuerda, una argolla). Si dos conexiones se cruzan en ángulo recto,
## la de arriba pasa por un PUENTE (`_cruces`, `poner_puente`); `cruces_sin_puente` cuenta los que no caben.
##
## SOLO ES DIBUJO: no abre nada ni cambia ninguna regla; lee el estado con `Puzle3D._cumple`. No bloquea casillas ni para hechizos.
## Piezas simples (cajas y cilindros) hasta que lleguen los modelos de Meshy. `activas = false` lo quita en todos los niveles.

static var activas: bool = true

const MAX_CASILLAS: int = 10               ## más lejos que esto no se traza surco (queda para la marca compartida, si Pablo la pide)
const VELOCIDAD: float = 5.0               ## casillas por segundo a las que avanza lo que corre por el surco
## 7/12 (Pablo, vídeo: «es demasiado instantáneo»): el agua va más despacio. El embudo se vacía por el caño mientras el frente avanza
## por el surco, y la columna sube después.
const VEL_AGUA: float = 2.0
const SUBE_COLUMNA: float = 1.0            ## de la columna llena por segundo (antes 3: subía en 0,3 s; una pila con rearme=3 aún llega)
const ANCHO: float = 0.26                  ## u, ancho del surco
const ALTO: float = 0.04                   ## u, lo que asoma del suelo
const SEPARA: float = 0.32                 ## u entre dos surcos que van juntos
const ALTO_CERROJO: float = 1.05           ## u del suelo al primer cerrojo
const T_PESTILLO: float = 0.18             ## s que tarda el pestillo en correrse
const COLOR_SURCO: Color = Color(0.36, 0.34, 0.32)  ## vacío: un poco más oscuro que la losa, sin llamar la atención (regla del documento)
const COLOR: Dictionary = {
	"agua": Color(0.32, 0.6, 0.9),
	"fuego": Color(0.95, 0.32, 0.12),       # rojo anaranjado, nunca amarillo (gusto de Pablo)
	"pulso": Color(0.75, 0.62, 1.0),
	"cadena": Color(0.62, 0.62, 0.66),
}
const TIPOS_OBJETIVO: Array = ["puerta", "compuerta"]
const CUERDA_POLEA = preload("res://objetos/cuerda_polea_3d.gd")     ## 7/12: la cuerda con poleas de las conexiones de cadena
const ESTRUCTURA_CUERDA = preload("res://objetos/estructura_cuerda_3d.gd")     ## 16/12: la de PESO va por el aire, en postes con poleas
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
		if fuente != null and String(fuente.get("tipo")) == "colgante":
			continue                         # 7/12: un peso colgante lleva su propia cuerda por el aire (PesoColgante3D), sin surco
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
		conds = _expandir_logica(pz, conds)
		# 25/12: la barra de una `lengua` ya es su conexión con la reja: ni surco ni cuerda (las demás entradas de la misma lógica, sí).
		conds = conds.filter(func(x: Dictionary) -> bool:
			var f: Object = pz.call("pieza", String(x["id"]))
			return f == null or String(f.get("tipo")) != "lengua")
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
			# 8/12 (playtest de Pablo, molinillo de vapor): el molino de vapor lleva su propia transmisión (engranaje y cadena de hierro hasta la reja),
			# sin surco ni cuerda con poleas en el suelo: una cuerda a mano invitaba a quemarla.
			var nf: Node = fuente.get("nodo")
			if nf is Molino3D and (nf as Molino3D).vapor and obj.get("nodo") is Node3D:
				(nf as Molino3D).enlazar(obj.get("nodo") as Node3D)
				continue
			var cx := Conexion.new()
			cx.name = "C_%s_%s" % [String(c["id"]), String(o)]
			raiz.add_child(cx)                  # antes de preparar: coloca sus piezas con coordenadas globales
			# 7/12: si este activador ya tiene surco (abre otra cosa), este sale de aquel por una T
			var primera: Conexion = null
			for x in raiz.conexiones:
				if String((x as Conexion).fuente_id) == String(c["id"]) and (x as Conexion)._t_base == null:
					primera = x
					break
			if primera != null and primera._meshy:
				cx._t_base = primera
			cx.logica = c.get("logica", null)
			cx.turno = int(c.get("turno", -1))
			cx.preparar(pz, fuente, String(c["cond"]), obj, ocupadas, lado_usado, i, lista.size())
			raiz.conexiones.append(cx)
			if cx._t_base != null:
				var t: Node3D = (cx._t_base as Conexion).poner_t(cx)
				if t != null:
					raiz.piezas_t += 1
					if cx._cuerda != null:
						cx._cuerda.call("anadir_pieza", t, "surco_t")
	raiz._cruces()
	return raiz


## 7/12 · Donde dos surcos se cruzan, uno pasa por un PUENTE sobre el otro (PROMPTS_CONEXIONES: «dos surcos no se cruzan: si tienen que
## hacerlo, uno pasa por un puente de piedra pequeño sobre el otro»). El de arriba necesita un tramo recto que quepa el puente entero y el
## de abajo, recto donde pasa (sin codos bajo el arco). Arriba va el agua si puede (un acueducto). Lo que no cabe se cuenta en `cruces_sin_puente`.
var piezas_t: int = 0
var puentes: int = 0
var cruces_sin_puente: int = 0
func _cruces() -> void:
	if not AcueductoMeshy.hay("surco_puente"):
		return
	var medio: float = float(AcueductoMeshy.m("surco_puente")["largo"]) * AcueductoMeshy.k_puente() * 0.5
	for i in range(conexiones.size()):
		for j in range(i + 1, conexiones.size()):
			var p: Conexion = conexiones[i]
			var q: Conexion = conexiones[j]
			if not p._meshy or not q._meshy or p.fuente_id == q.fuente_id:
				continue
			for tp in p.tramos_suelo():
				for tq in q.tramos_suelo():
					var r: Dictionary = _cruce(tp, tq)
					if r.is_empty():
						continue
					# ¿quién arriba? (margen del puente en el suyo; el otro, recto bajo el arco)
					var p_arriba: bool = float(r["dp"]) >= medio + 0.3 and float(r["dq"]) >= 1.2
					var q_arriba: bool = float(r["dq"]) >= medio + 0.3 and float(r["dp"]) >= 1.2
					if p_arriba and q_arriba:
						p_arriba = p.contenido == "agua" or q.contenido != "agua"
						q_arriba = not p_arriba
					if p_arriba:
						p.poner_puente(r["x"], r["dir_p"])
						puentes += 1
					elif q_arriba:
						var xq: Vector3 = r["x"]
						xq.y = (tq[0] as Vector3).y
						q.poner_puente(xq, r["dir_q"])
						puentes += 1
					else:
						cruces_sin_puente += 1


## Cruce en planta de dos tramos perpendiculares: {x (en el alto del primero), dir_p, dir_q, dp, dq (distancia del cruce al extremo más
## cercano de cada tramo)}. {} si no se cruzan.
static func _cruce(tp: Array, tq: Array) -> Dictionary:
	var a: Vector3 = tp[0]
	var b: Vector3 = tp[1]
	var c: Vector3 = tq[0]
	var e: Vector3 = tq[1]
	var dp := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var dq := Vector3(e.x - c.x, 0.0, e.z - c.z)
	if dp.length() < 0.05 or dq.length() < 0.05:
		return {}
	var up: Vector3 = dp.normalized()
	var uq: Vector3 = dq.normalized()
	if absf(up.dot(uq)) > 0.1:
		return {}
	# a + up*t = c + uq*u (en planta)
	var den: float = up.x * uq.z - up.z * uq.x
	var w := Vector3(c.x - a.x, 0.0, c.z - a.z)
	var t: float = (w.x * uq.z - w.z * uq.x) / den
	var u: float = (w.x * up.z - w.z * up.x) / den
	if t <= 0.0 or t >= dp.length() or u <= 0.0 or u >= dq.length():
		return {}
	var x: Vector3 = a.lerp(b, t / dp.length())
	return {"x": x, "dir_p": up, "dir_q": uq, "dp": minf(t, dp.length() - t), "dq": minf(u, dq.length() - u)}


## 16/12/2026 (fase 1, pieza `logica`): una lógica no tiene cuerpo que unir con un surco; lo que se une son SUS ENTRADAS, cada una con su
## cerrojo en el marco (así una Y hecha con `logica modo=y` se ve igual que la de las dos reglas espejo). Cada entrada lleva su lógica y su
## turno (`logica`, `turno`) para que el cerrojo enseñe el modo (decisión de Pablo, 16/12, lámina docs/conceptos/logica_visible):
##   · orden  = cerrojos en escalera en un solo lado, el I arriba, con su número; se abren por turno y un fallo los cierra todos.
##   · reloj  = la columna con flotador que gotea si la entrada es agua; si no, una clepsidra junto al cerrojo. Avisan al final.
##   · memoria (memoria=si o flag=) = un pasador que cae y clava el cerrojo.
##   · o y no = UN cerrojo común al que llegan los surcos de todas sus entradas; se suelta con un «clac» al resolverse la lógica (Pablo,
##     16/12: «puedes usar un cerrojo común para los dos que se libera con un clac al resolver el puzzle»). En la NO el surco lleno es lo
##     que lo tiene echado: al vaciarse (la entrada se apaga), se suelta. Úsense en salas cerradas donde el puzle se entienda.
## Entra en lógicas anidadas (una lógica que es entrada de otra).
## 16/12 · El FUEGO no lleva surco (Pablo: «No hace falta un canal para fuego, solo deja el canal para mecanismos con agua»): solo su
## cerrojo con el cuenco de aceite, que arde al encenderse el brasero. La cuerda de placas y botones, tampoco («quita también el canal
## de la cuerda»): va por el suelo con sus poleas, y SOLO en puzles de peso («las cuerdas úsalas para puzzles con pesos»); lo demás que
## tira (botón de magia, palanca…) no lleva línea, solo su cerrojo. Regla de Pablo (16/12): el surco solo para el agua; el fuego se señala
## solo; la cuerda, para los pesos.
static func _expandir_logica(pz: Object, conds: Array, hondo: int = 0) -> Array:
	var fuera: Array = []
	for c in conds:
		var p: Object = pz.call("pieza", String((c as Dictionary)["id"]))
		var nd: Node = p.get("nodo") if p != null else null
		if p == null or String(p.get("tipo")) != "logica" or not (nd is Logica3D):
			fuera.append(c)
			continue
		var lg: Logica3D = nd as Logica3D
		if hondo > 4 or not (lg.modo in ["y", "o", "no", "orden", "reloj"]) or String((c as Dictionary)["cond"]) != "activo":
			continue
		var dentro: Array = []
		var terms: Array = lg.terminos()
		for k in range(terms.size()):
			var td: Dictionary = terms[k]
			if String(td.get("tipo", "")) == "pieza" and not bool(td.get("neg", false)):
				dentro.append({"id": String(td["id"]), "cond": String(td["cond"]), "logica": lg, "turno": k})
		fuera.append_array(_expandir_logica(pz, dentro, hondo + 1))
	return fuera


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
		"nivel":
			return "agua"        # 22/12 (Pablo, el lavadoiro: «que al llenar los vasos un sensor de nivel sea lo que active»): el estanque lleno hasta la marca rebosa por el surco
		"receptor":
			return "pulso"
	return "cadena"


## 16/12 · Para lo que va POR EL SUELO sin surco (la cuerda): en cada tramo que cambia de altura (un escalón entre casillas) va a la altura
## de arriba hasta el borde y baja (o sube) en 0,1 u, en vez de cruzar en diagonal el canto del escalón. La subida final (vertical), igual.
static func _escalones(pts: Array) -> Array:
	var r: Array = [pts[0]]
	for k in range(pts.size() - 1):
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		var h := Vector3(b.x - a.x, 0.0, b.z - a.z)
		var l: float = h.length()
		if absf(b.y - a.y) < 0.05 or l < 0.05:
			r.append(b)
			continue
		var d: Vector3 = h / l
		var y_a: float = Terreno3D.y_pies(Terreno3D.celda_de(a))
		var borde: float = -1.0
		var s: float = 0.0
		while s <= l:
			var q: Vector3 = a + d * s
			if absf(Terreno3D.y_pies(Terreno3D.celda_de(q)) - y_a) > 0.05:
				borde = s
				break
			s += 0.02
		if borde < 0.0:
			r.append(b)
			continue
		if b.y < a.y:                                   # baja: arriba hasta el borde
			r.append(Vector3(a.x, a.y, a.z) + d * borde)
			r.append(Vector3(a.x, b.y, a.z) + d * minf(borde + 0.1, l))
		else:                                           # sube: abajo hasta antes del borde
			r.append(Vector3(a.x, a.y, a.z) + d * maxf(borde - 0.1, 0.0))
			r.append(Vector3(a.x, b.y, a.z) + d * borde)
		if r[r.size() - 1].distance_to(b) > 0.01:
			r.append(b)
	return r


## 16/12 · ¿Es un activador de PESO? (la cuerda solo va en estos): el pulsador `modo=presencia` (la placa que se pisa o carga) o con `peso=`.
static func es_de_peso(fuente: Object) -> bool:
	if String(fuente.get("tipo")) in ["bloque", "roca_empujable"]:
		var nb: Object = fuente.get("nodo")
		return nb != null and bool(nb.get("atado"))          # 16/12: el bloque atado que se empuja al vacío
	if String(fuente.get("tipo")) != "pulsador":
		return false
	var n: Object = fuente.get("nodo")
	if n == null:
		return false
	return String(n.get("modo")) == "presencia" or int(n.get("peso_min") if n.get("peso_min") != null else 0) > 0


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
	var sin_surco: bool = false                ## 16/12: solo el agua lleva surco (el fuego y la cuerda, no)
	var sin_linea: bool = false                ## 16/12: ni surco ni cuerda (el fuego; lo que tira y no es de peso): solo el cerrojo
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
	var _t_fuga: float = 0.0                   ## lo que le quedaba al reloj de la pila cuando el flotador llegó arriba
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
	var _tiro: float = 0.0              ## 7/12: 0..1, lo que ha tirado el peso de la cuerda (toda a la vez; ver `_mover_tiro`)
	var _v_tiro: float = 0.0            ## su velocidad (1/s): cae acelerando con el peso
	var _k_polea: float = 1.0
	var _llama_cuenco: Node3D = null
	# 7/12 · BIFURCACIÓN (surco en T): un activador que abre dos cosas. La segunda conexión sigue el surco de la primera (`_t_base`) hasta
	# `_t_punto` y allí sale de lado (`_t_tallo`) por una pieza en T; la primera lleva la T.
	var _t_base: Object = null
	var _t_k: int = -1                         ## índice de la T en `puntos` (lo de antes es el surco de la primera)
	var _t_s: float = 0.0
	var _t_punto: Vector3 = Vector3.ZERO
	var _t_dir: Vector3 = Vector3.ZERO         ## dirección del surco de la primera en la T
	var _t_tallo: Vector3 = Vector3.ZERO       ## por donde sale esta
	var _chorro: MeshInstance3D = null         ## 7/12: el agua que cae del caño del embudo al surco mientras se vacía
	var _chorro_arriba: Vector3 = Vector3.ZERO
	var _chorro_alto: float = 0.0
	# 16/12 · lógica visible (fase 1): la pieza `logica` de la que esta conexión es entrada, y su turno en ella
	var logica: Object = null
	var turno: int = -1
	var _pos_cerrojo: Vector3 = Vector3.INF
	var _basis_cerrojo: Basis = Basis()
	var _pasador: Node3D = null                ## memoria: el pasador que cae y clava el cerrojo
	var _pasador_arriba: Vector3 = Vector3.ZERO
	var clavado: bool = false
	var _sin_cerrojo: bool = false             ## o / no: esta entrada llega al cerrojo común que dibuja otra
	var _clepsidra: Node3D = null              ## reloj (entrada que no es agua): la arena que queda
	var _fuente_nodo: Node3D = null            ## 16/12: el nodo del activador (el bloque atado: la cuerda lo sigue)
	var _arena_arriba: MeshInstance3D = null
	var _arena_abajo: MeshInstance3D = null
	var _mat_arena: StandardMaterial3D = null
	var _arena_h: float = 0.22                 ## alto de cada cono de arena lleno (unidades de la clepsidra)
	var _arena_cuello: float = 0.03            ## donde se apoya la arena de arriba
	var _arena_fondo: float = -0.28            ## el fondo del vidrio de abajo
	var _arena_eje: Vector3 = Vector3.ZERO     ## el eje del vidrio (x, z)
	var reloj_frac: float = 0.0                ## 0..1 lo que le queda al reloj (para las pruebas)

	## 22/12/2026: la reja/compuerta que abre esta conexión y si la fuente es un sensor de nivel (no hay pila): el cerrojo sigue a la reja que recuerda y la columna se llena por nivel.
	var puerta_objetivo: Object = null
	var _de_nivel: bool = false
	var _sujeto: float = 0.0                   ## 0..1: lo que la reja recordada sujeta el pestillo de una placa (la cuerda está floja: sin esto se dibujaba echado con la reja abierta)
	var _recien_montada: bool = true           ## el primer fotograma: lo que ya estaba abierto aparece abierto, sin «clac» ni recorrido

	var _cuerda_directa: bool = false          ## 22/12: `puerta … cuerda=directa`: de la placa a la reja por el aire, sin postes de giro (el del claro de los tocones caía en el carril del barril)

	func preparar(pz: Object, fuente: Object, p_cond: String, objetivo: Object, ocupadas: Dictionary, lado_usado: Dictionary, i: int, n: int) -> void:
		puzle = pz
		fuente_id = String(fuente.get("id"))
		cond = p_cond
		contenido = ConexionesPuzle3D.contenido_de(fuente, cond)
		if contenido == "fuego" or (contenido == "cadena" and not ConexionesPuzle3D.es_de_peso(fuente)):
			_t_base = null                        # 16/12: sin línea no hay T que compartir
		if String(fuente.get("tipo")) == "pulsador" and contenido == "agua":
			_pulsador = fuente.get("nodo")
		_fuente_nodo = fuente.get("nodo") as Node3D
		_cuerda_directa = String((objetivo.get("p") as Dictionary).get("cuerda", "")) == "directa"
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
		# 16/12 · o / no: cerrojo común. Todos los surcos van al mismo sitio del marco (lado y altura del primero) y solo el primero lo dibuja.
		if _es_comun():
			var clave_c: String = "comun_%d" % (logica as Node).get_instance_id()
			if lado_usado.has(clave_c):
				lado = float((lado_usado[clave_c] as Array)[0])
				piso = int((lado_usado[clave_c] as Array)[1])
				_sin_cerrojo = true
			else:
				lado_usado[clave_c] = [lado, piso]
		# 16/12 · orden: todos en el lado del primero, el I arriba (escalera)
		elif _es_orden():
			var clave_l: String = "orden_lado_%d" % (logica as Node).get_instance_id()
			if lado_usado.has(clave_l):
				lado = float(lado_usado[clave_l])
			else:
				lado_usado[clave_l] = lado
			piso = ((logica as Object).call("terminos") as Array).size() - 1 - turno
		var jamba: float = PuertaPuzle_ancho() + 0.25
		var de_nivel: bool = String(fuente.get("tipo")) == "nivel"
		_de_nivel = de_nivel
		puerta_objetivo = puerta
		var es_columna: bool = _pulsador != null or de_nivel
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
		camino = ConexionesPuzle3D._camino(c_src, delante, ocupadas, de_nivel)
		if camino.is_empty():
			camino = [c_src, delante]
		var pts: Array = []
		for k in range(camino.size()):
			var cc: Vector2i = camino[k]
			pts.append(Terreno3D.centro_de(cc, Terreno3D.y_pies(cc) + 0.01))
		if de_nivel and pts.size() >= 2:
			# el surco del nivel empieza en el borde del estanque (entre su casilla, que está honda, y la primera seca), a la altura del suelo
			pts[0] = Vector3(((pts[0] as Vector3).x + (pts[1] as Vector3).x) * 0.5, (pts[1] as Vector3).y, ((pts[0] as Vector3).z + (pts[1] as Vector3).z) * 0.5)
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
			if _t_base != null:
				var por_t: Array = _ruta_t(fin, normal if es_columna else a)
				if por_t.is_empty():
					_t_base = null                  # sin sitio para la T: su propio surco, como antes
				else:
					pts = por_t
		# Sale del borde del activador, no de su centro (el embudo de Meshy ya lo pone en la boca de su caño).
		var con_cano: bool = _pulsador != null and (_pulsador as Object).get("_embudo_modelo") != null
		if pts.size() >= 2 and not con_cano and not de_nivel and _t_base == null:      # (con T, el principio ya es el de la primera)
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
		if contenido == "cadena" and _meshy and not es_columna:
			pts = ConexionesPuzle3D._escalones(pts)     # 16/12: la cuerda, sin surco, baja los escalones por el borde (no atraviesa el canto)
		puntos = pts
		# 16/12 (Pablo: «No hace falta un canal para fuego, solo deja el canal para mecanismos con agua»): el fuego no lleva surco; su
		# cerrojo, con el cuenco de aceite, arde en cuanto arde el brasero.
		# La cuerda tampoco (Pablo: «quita también el canal de la cuerda»): va por el suelo con sus poleas, sin piedra debajo. Y solo en los
		# puzles de PESO (Pablo: «las cuerdas úsalas para puzzles con pesos»): una placa que se pisa o en la que se deja algo. Lo demás que
		# tira (botón de magia, palanca, campana…) no lleva línea, solo su cerrojo, como el fuego.
		sin_surco = contenido == "fuego" or contenido == "cadena"
		sin_linea = contenido == "fuego" or (contenido == "cadena" and not ConexionesPuzle3D.es_de_peso(fuente))
		if sin_linea:
			var boca_p := Vector3(pie.x, y_cerrojo, pie.z)
			puntos = [boca_p, boca_p + Vector3(0.0, 0.01, 0.0)]
		_medir()
		if not sin_linea:
			_dibujar_surco()
		if con_cano:
			_preparar_trasvase()
		if es_columna:
			if _meshy:
				_dibujar_columna_meshy(pie, a * lado, normal)
			else:
				_dibujar_columna(pie, a * lado, normal)
		elif _sin_cerrojo:
			pass                                  # 16/12: el cerrojo común lo pone el primer surco de la O / NO
		elif _meshy and AcueductoMeshy.hay("cerrojo"):
			_dibujar_cerrojo_meshy(Vector3(pie.x, y_cerrojo, pie.z), a * lado, normal)
		else:
			_dibujar_cerrojo(Vector3(pie.x, y_cerrojo, pie.z), a * lado, normal)
		_dibujar_logica(a * lado, normal, es_columna)
		set_process(true)

	func _es_comun() -> bool:
		return logica != null and is_instance_valid(logica) and String(logica.get("modo")) in ["o", "no"]

	func _es_orden() -> bool:
		return logica != null and is_instance_valid(logica) and String(logica.get("modo")) == "orden" and turno >= 0

	func _es_reloj() -> bool:
		return logica != null and is_instance_valid(logica) and String(logica.get("modo")) == "reloj"

	func _recuerda() -> bool:
		return logica != null and is_instance_valid(logica) and (bool(logica.get("memoria")) or String(logica.get("flag")) != "")

	## 16/12 · Lo que enseña el modo de la lógica junto al cerrojo: el número del turno (orden), el pasador (memoria) y la clepsidra (reloj
	## de una entrada que no es agua; con agua, la columna ya es el reloj).
	func _dibujar_logica(hacia_fuera: Vector3, normal: Vector3, es_columna: bool) -> void:
		if logica == null or _pos_cerrojo == Vector3.INF:
			return
		var hierro: StandardMaterial3D = ConexionesPuzle3D._material(Color(0.2, 0.2, 0.23))
		if _es_orden():
			var et := Label3D.new()
			et.text = ["I", "II", "III", "IV", "V", "VI"][mini(turno, 5)]
			et.font_size = 96
			et.pixel_size = 0.004
			et.outline_size = 18
			et.modulate = Color(0.95, 0.9, 0.8)
			et.outline_modulate = Color(0.12, 0.1, 0.08)
			et.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			add_child(et)
			et.global_position = _pos_cerrojo + hacia_fuera * 0.42 + normal * 0.12
		if _recuerda() and AcueductoMeshy.hay("pasador"):
			# 16/12 · pieza de Meshy (PROMPTS_CONEXIONES §8): perno con anilla, la anilla de cara a la sala
			_pasador = Node3D.new()
			add_child(_pasador)
			var kp: float = 0.42 / float(AcueductoMeshy.m("pasador")["alto"])
			var mp: Node3D = AcueductoMeshy.pieza("pasador")
			_pasador.add_child(mp)
			mp.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(kp, kp, kp)), Vector3.ZERO)
			_pasador_arriba = _pos_cerrojo + hacia_fuera * 0.2 + normal * 0.16 + Vector3(0.0, 0.5, 0.0)
			_pasador.global_transform = Transform3D(_basis_cerrojo, _pasador_arriba)
		elif _recuerda():
			_pasador = Node3D.new()
			add_child(_pasador)
			var barra := ConexionesPuzle3D._caja(Vector3(0.07, 0.34, 0.07), hierro)
			_pasador.add_child(barra)
			var cabeza_p := MeshInstance3D.new()
			var esf := SphereMesh.new()
			esf.radius = 0.06
			esf.height = 0.12
			cabeza_p.mesh = esf
			cabeza_p.material_override = hierro
			cabeza_p.position = Vector3(0.0, 0.2, 0.0)
			_pasador.add_child(cabeza_p)
			_pasador_arriba = _pos_cerrojo + hacia_fuera * 0.2 + normal * 0.16 + Vector3(0.0, 0.5, 0.0)
			_pasador.global_position = _pasador_arriba
		if _es_reloj() and not es_columna and AcueductoMeshy.hay("clepsidra"):
			# 16/12 · pieza de Meshy (PROMPTS_CONEXIONES §8): la placa del soporte contra el muro, el vidrio aparte y la arena del juego dentro
			var mq: Dictionary = AcueductoMeshy.m("clepsidra")
			var kc: float = 0.6 / float(mq["alto"])
			var soporte := Node3D.new()
			add_child(soporte)
			soporte.global_transform = Transform3D(_basis_cerrojo, _pos_cerrojo + hacia_fuera * 0.5)
			_clepsidra = AcueductoMeshy.pieza("clepsidra")
			soporte.add_child(_clepsidra)
			_clepsidra.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(kc, kc, kc)), Vector3.ZERO)
			var vid: Node = _clepsidra.find_child("vidrio", true, false)
			if vid != null:
				for mi in ([vid] + vid.find_children("*", "MeshInstance3D", true, false)):
					if mi is MeshInstance3D:
						(mi as MeshInstance3D).material_override = ConexionesPuzle3D._material(Color(0.82, 0.9, 0.95), 0.0, 0.22)
			var vc: Vector3 = AcueductoMeshy.v3(mq["vidrio_centro"])
			var r: float = float(mq["vidrio_radio"]) * 0.82
			_arena_h = float(mq["vidrio_alto"]) * 0.5 * 0.86
			_arena_cuello = vc.y + float(mq["cuello_y"]) + _arena_h * 0.08
			_arena_fondo = vc.y + float(mq["vidrio_abajo"]) + _arena_h * 0.06
			_crear_arena(_clepsidra, Vector3(vc.x, 0.0, vc.z), r, float(mq["cuello_radio"]))
		elif _es_reloj() and not es_columna:
			_clepsidra = Node3D.new()
			add_child(_clepsidra)
			_clepsidra.global_transform = Transform3D(_basis_cerrojo, _pos_cerrojo + hacia_fuera * 0.45 + normal * 0.1)
			var madera: StandardMaterial3D = ConexionesPuzle3D._material(Color(0.45, 0.3, 0.18))
			for yy in [-0.3, 0.3]:
				var tapa := ConexionesPuzle3D._caja(Vector3(0.26, 0.04, 0.26), madera)
				tapa.position = Vector3(0.0, yy, 0.0)
				_clepsidra.add_child(tapa)
			var vidrio := ConexionesPuzle3D._material(Color(0.8, 0.88, 0.95), 0.0, 0.3)
			for s in [1.0, -1.0]:
				var cono := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.11 if s > 0.0 else 0.015
				cm.bottom_radius = 0.015 if s > 0.0 else 0.11
				cm.height = 0.28
				cono.mesh = cm
				cono.material_override = vidrio
				cono.position = Vector3(0.0, 0.14 * s, 0.0)
				_clepsidra.add_child(cono)
			_arena_h = 0.22
			_arena_cuello = 0.03
			_arena_fondo = -0.28
			_crear_arena(_clepsidra, Vector3.ZERO, 0.09, 0.012)

	## Los dos conos de arena dentro del vidrio (en las unidades de `padre`): arriba, apoyado en el cuello; abajo, en el fondo.
	func _crear_arena(padre: Node3D, eje: Vector3, radio: float, cuello: float) -> void:
		_arena_eje = eje
		_mat_arena = ConexionesPuzle3D._material(Color(0.84, 0.68, 0.42))
		_arena_arriba = MeshInstance3D.new()
		var ca := CylinderMesh.new()
		ca.top_radius = radio
		ca.bottom_radius = cuello
		ca.height = _arena_h
		_arena_arriba.mesh = ca
		_arena_arriba.material_override = _mat_arena
		padre.add_child(_arena_arriba)
		_arena_abajo = MeshInstance3D.new()
		var cb := CylinderMesh.new()
		cb.top_radius = cuello
		cb.bottom_radius = radio
		cb.height = _arena_h
		_arena_abajo.mesh = cb
		_arena_abajo.material_override = _mat_arena
		padre.add_child(_arena_abajo)
		_poner_arena(0.0)

	## La arena de la clepsidra: `f` = lo que queda arriba (0..1). Arriba se vacía desde la boca; abajo crece desde el fondo.
	func _poner_arena(f: float) -> void:
		_arena_arriba.visible = f > 0.01
		_arena_arriba.scale = Vector3(1.0, maxf(f, 0.01), 1.0)
		_arena_arriba.position = _arena_eje + Vector3(0.0, _arena_cuello + _arena_h * 0.5 * f, 0.0)
		var g: float = 1.0 - f
		_arena_abajo.scale = Vector3(1.0, maxf(g, 0.01), 1.0)
		_arena_abajo.position = _arena_eje + Vector3(0.0, _arena_fondo + _arena_h * 0.5 * g, 0.0)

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
		if _meshy and not sin_surco:
			# con cuerda, la subida por el marco va al aire (la cuerda sube tensa de la polea del pie al cerrojo): sin surco de pie
			var pts_surco: Array = puntos
			if _con_cuerda() and puntos.size() >= 3 and absf(((puntos[puntos.size() - 1] as Vector3) - (puntos[puntos.size() - 2] as Vector3)).normalized().y) > 0.9:
				pts_surco = puntos.slice(0, puntos.size() - 1)
			surco_n = AcueductoMeshy.tender_surco(pts_surco, _normal, [_t_k] if _t_base != null else [])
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
			if _t_base != null:
				_quitar_tramo_comun(surco_n)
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
			if not _meshy and not sin_surco:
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
				_aguas_pieza.append({"nodo": mi, "s_ini": maxf(s_ini, 0.0), "s_fin": minf(s_fin, total), "base": malla,
						"vals": PackedFloat32Array(), "corte": Vector2(-1.0, -1.0),
						"lo_min": _t_s + _tallo_t() - _entra_t(true) if _t_base != null else -1.0e6})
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


	# ---------------------------------------------------------------------------------------------------------------------------
	#  7/12 · Surco en T (un activador que abre dos cosas) y puente (dos surcos que se cruzan)
	# ---------------------------------------------------------------------------------------------------------------------------

	## Lo que sale el tallo de la T desde el centro del cruce (u).
	static func _tallo_t() -> float:
		var mt: Dictionary = AcueductoMeshy.m("surco_t")
		return (float((mt["cruce"] as Array)[2]) - float(mt["fin_menos_z"])) * AcueductoMeshy.k_t()

	## Lo que le falta al agua de la T para llegar a la punta de su tallo (`tallo`) o de sus brazos de paso (u): ahí empieza el agua del recto.
	static func _entra_t(tallo: bool) -> float:
		var mt: Dictionary = AcueductoMeshy.m("surco_t")
		var cr: Array = mt["cruce"]
		if tallo:
			return AcueductoMeshy.entra_rejilla("surco_t", Vector2(float(cr[0]), float(mt["fin_menos_z"])), Vector2(0.0, 1.0)) * AcueductoMeshy.k_t()
		var fx: Array = mt["fin_x"]
		return maxf(AcueductoMeshy.entra_rejilla("surco_t", Vector2(float(fx[1]), float(cr[2])), Vector2(-1.0, 0.0)),
				AcueductoMeshy.entra_rejilla("surco_t", Vector2(float(fx[0]), float(cr[2])), Vector2(1.0, 0.0))) * AcueductoMeshy.k_t()

	## Medio largo de la T a lo largo del surco que la atraviesa (u).
	static func _medio_t() -> float:
		return float((AcueductoMeshy.m("surco_t")["fin_x"] as Array)[1]) * AcueductoMeshy.k_t()

	## Ruta de esta conexión por el surco de `_t_base` hasta una T y de ahí, a escuadra, hasta `fin` (el último tramo a lo largo de `ultimo`,
	## como siempre: pegado al muro hasta el cerrojo o de frente a la columna). La T va en un tramo recto de la primera, lejos de sus giros
	## (sus codos) y de sus extremos; de las que caben, la que deja el surco más corto y menos metido en la pared. [] si no cabe.
	func _ruta_t(fin: Vector3, ultimo: Vector3) -> Array:
		if not AcueductoMeshy.hay("surco_t"):
			return []
		var base_pts: Array = []
		for q in (_t_base.get("puntos") as Array):
			if base_pts.size() >= 1 and absf((q as Vector3).y - (base_pts[base_pts.size() - 1] as Vector3).y) > 0.3:
				break                               # la subida por el marco
			base_pts.append(q)
		var ult := Vector3(absf(ultimo.x), 0.0, absf(ultimo.z)).normalized()
		var tallo: float = _tallo_t()
		var medio: float = _medio_t()
		var mejor: Array = []
		var mejor_v: float = INF
		var s_acum: float = 0.0
		for k in range(base_pts.size() - 1):
			var a: Vector3 = base_pts[k]
			var b: Vector3 = base_pts[k + 1]
			var l: float = a.distance_to(b)
			if l < 0.01:
				continue
			var d: Vector3 = Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
			var m0: float = 1.0 if k == 0 else 1.2 + medio
			var m1: float = 1.2 + medio
			var t: float = m0
			while t <= l - m1:
				var j: Vector3 = a.lerp(b, t / l)
				var perp := Vector3(-d.z, 0.0, d.x)
				var dp: float = (fin - j).dot(perp)
				if dp < 0.0:
					perp = -perp
					dp = -dp
				var da: float = (fin - j).dot(d)
				var ruta: Array = []
				if dp >= tallo + 0.3:
					if absf(ult.dot(perp)) > 0.9:
						if absf(da) < 0.05:
							j += d * da                  # (justo enfrente: la T se corre ese poco y el tallo va recto)
							ruta = [j, fin]
						elif absf(da) >= 0.6 and dp >= tallo + 0.9:
							var t1: float = minf(maxf(tallo + 0.3, dp * 0.5), dp - 0.6)
							var k1: Vector3 = j + perp * t1
							ruta = [j, k1, k1 + d * da, fin]
					else:
						var kk: Vector3 = j + perp * dp
						if Vector2(fin.x - kk.x, fin.z - kk.z).length() < 0.05:
							ruta = [j, fin]
						elif Vector2(fin.x - kk.x, fin.z - kk.z).length() >= 0.6:
							ruta = [j, kk, fin]
				if not ruta.is_empty():
					var largo_r: float = 0.0
					for i in range(ruta.size() - 1):
						largo_r += (ruta[i] as Vector3).distance_to(ruta[i + 1])
					var v: float = largo_r + 3.0 * float(_en_pared(ruta))
					if v < mejor_v:
						mejor_v = v
						mejor = base_pts.slice(0, k + 1) + ruta
						_t_k = k + 1
						_t_punto = j
						_t_dir = d
						_t_tallo = perp
						_t_s = s_acum + Vector2(j.x - a.x, j.z - a.z).length()
				t += 0.25
			s_acum += l
		return mejor

	## Del surco de esta conexión, fuera lo que comparte con la primera (hasta la T) y el principio del tallo, que es de la T.
	func _quitar_tramo_comun(surco_n: Node3D) -> void:
		var tallo: float = _tallo_t()
		for pz in surco_n.get_children():
			var n3: Node3D = pz as Node3D
			var quitar: bool = int(n3.get_meta("k")) <= _t_k if n3.has_meta("k") else _s_en_planta(n3.global_position) < _t_s + 0.05
			if quitar:
				surco_n.remove_child(n3)
				n3.queue_free()
			elif _s_en_planta(n3.global_position) < _t_s + tallo + 1.5:
				AcueductoMeshy.recortar(n3, Plane(-_t_tallo, _t_punto + _t_tallo * (tallo - 0.06)))      # (se mete bajo la punta del tallo)

	## Parte los rectos de este surco que pisan el trozo [x - medio, x + medio] a lo largo de `d` (ahí va una T o un puente): cada uno en
	## dos copias recortadas, la de antes y la de después (recortadas, no deformadas). Su agua, igual: topes en s.
	func _partir_rectos(surco: Node3D, x: Vector3, d: Vector3, medio: float, agua_lo: float, agua_hi: float) -> void:
		var largo_r: float = float(AcueductoMeshy.m("surco_recto")["largo"]) * AcueductoMeshy.k_recto()
		var lado := Vector3(-d.z, 0.0, d.x)
		# el recto se corta 3 cm antes de donde empieza su agua: la punta de Meshy de la otra pieza no es un corte limpio y, cortado más
		# atrás, su agua quedaba sin fondo
		var s_x: float = _s_en_planta(x)
		var c1: float = minf(medio, s_x - agua_lo) - 0.03
		var c2: float = minf(medio, agua_hi - s_x) - 0.03
		for pz in surco.get_children():
			var n3: Node3D = pz as Node3D
			if not n3.scene_file_path.get_file().begins_with("surco_recto"):
				continue
			if absf(n3.global_basis.x.normalized().dot(d)) < 0.95:
				continue
			var rel: Vector3 = n3.global_position - x
			rel.y = 0.0
			if absf(rel.dot(lado)) > 0.3:
				continue
			var u: float = rel.dot(d)
			if u + largo_r * 0.5 < -c1 or u - largo_r * 0.5 > c2:
				continue
			var copia: Node3D = n3.duplicate() as Node3D
			surco.add_child(copia)
			copia.global_transform = n3.global_transform
			AcueductoMeshy.recortar(n3, Plane(d, x - d * c1))
			AcueductoMeshy.recortar(copia, Plane(-d, x + d * c2))
			for ac in _aguas_pieza.duplicate():
				if (ac["nodo"] as Node).get_parent() != n3:
					continue
				ac["hi_max"] = minf(float(ac.get("hi_max", 1.0e6)), agua_lo)
				var lam: MeshInstance3D = copia.find_child("LaminaAgua", false, false) as MeshInstance3D
				if lam != null:
					var nuevo: Dictionary = ac.duplicate()
					nuevo["nodo"] = lam
					nuevo["vals"] = PackedFloat32Array()
					nuevo["corte"] = Vector2(-1.0, -1.0)
					nuevo["hi_max"] = 1.0e6
					nuevo["lo_min"] = maxf(float(ac.get("lo_min", -1.0e6)), agua_hi)
					_aguas_pieza.append(nuevo)

	## La T en el surco de esta conexión (la primera), donde sale `b`. Devuelve la pieza.
	func poner_t(b: Object) -> Node3D:
		var surco: Node3D = find_child("SurcoMeshy", false, false) as Node3D
		if surco == null:
			if _cuerda != null and b.get("_t_punto") is Vector3:
				# 16/12 · cuerda sin surco: no hay T de piedra; la otra cuerda va atada a esta con la argolla
				var jp: Vector3 = b.get("_t_punto")
				var dd: Vector3 = b.get("_t_dir")
				var tl: Vector3 = b.get("_t_tallo")
				var ar := MeshInstance3D.new()
				ar.name = "Argolla"
				var to := TorusMesh.new()
				to.inner_radius = 0.03
				to.outer_radius = 0.048
				ar.mesh = to
				ar.material_override = ConexionesPuzle3D._material(Color(0.2, 0.2, 0.22))
				add_child(ar)
				var y_t: Variant = _cuerda.get("y_cuerda")    # 16/12: la cuerda de peso va por el aire
				if y_t != null:
					jp.y = float(y_t)
				ar.global_transform = Transform3D(Basis(tl, dd, tl.cross(dd)), jp + Vector3(0.0, 0.035, 0.0))
			return null
		var j: Vector3 = b.get("_t_punto")
		var d: Vector3 = b.get("_t_dir")
		var tallo: Vector3 = b.get("_t_tallo")
		var kt: float = AcueductoMeshy.k_t()
		var mt: Dictionary = AcueductoMeshy.m("surco_t")
		var medio: float = _medio_t()
		var t: Node3D = AcueductoMeshy.pieza("surco_t")
		if t == null:
			return null
		t.name = "SurcoT"
		surco.add_child(t)
		var bx: Vector3 = d if Vector3.UP.cross(d).dot(tallo) > 0.0 else -d
		var base := Basis(bx, Vector3.UP, bx.cross(Vector3.UP))
		var cr: Vector3 = AcueductoMeshy.v3(mt["cruce"])
		var o: Vector3 = j - base * (Vector3(cr.x, 0.0, cr.z) * kt)
		o.y = j.y + AcueductoMeshy.hundir("surco_t", kt)
		t.global_transform = Transform3D(base.scaled(Vector3(kt, kt, kt)), o)
		t.set_meta("rejilla_de", "surco_t")
		var s_j: float = _s_en_planta(j)
		if contenido == "agua" and mt.has("rejilla") and not _aguas_pieza.is_empty():
			var mi := MeshInstance3D.new()
			mi.name = "LaminaAgua"
			mi.mesh = AcueductoMeshy.lamina_rejilla("surco_t", AcueductoMeshy.nivel_agua("surco_t", kt))
			mi.material_override = _mat_surco_agua
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visible = false
			t.add_child(mi)
			_aguas_pieza.append({"nodo": mi, "s_ini": s_j - medio, "s_fin": s_j + medio, "base": mi.mesh,
					"vals": PackedFloat32Array(), "corte": Vector2(-1.0, -1.0)})
		# hasta dónde llega el agua de la T: ahí acaba (y empieza) la de los rectos partidos y empieza la de la otra conexión, tras el tallo
		# 7/12: el agua de la T acaba en un corte RECTO en cada brazo de paso, un poco antes de su punta (la de Meshy es irregular: en la
		# línea del surco no llegaba a donde llegaba en la orilla) y ahí empieza la del recto. Cada brazo mide lo suyo (el cruce no está
		# centrado en la pieza).
		var fx: Array = mt["fin_x"]
		var brazo_mas: float = float(fx[1]) - cr.x              # el brazo +X del GLB
		var brazo_menos: float = cr.x - float(fx[0])
		var entra_mas: float = AcueductoMeshy.entra_rejilla("surco_t", Vector2(float(fx[1]), cr.z), Vector2(-1.0, 0.0))
		var entra_menos: float = AcueductoMeshy.entra_rejilla("surco_t", Vector2(float(fx[0]), cr.z), Vector2(1.0, 0.0))
		# (el más corto de los dos, a los dos lados: lo cubren seguro los dos brazos)
		var hacia_d: float = minf(brazo_mas - entra_mas, brazo_menos - entra_menos) * kt - 0.045
		var hacia_atras: float = hacia_d
		for ac in _aguas_pieza:
			if ac["nodo"] != null and (ac["nodo"] as Node).get_parent() == t:
				ac["lo_min"] = s_j - hacia_atras
				ac["hi_max"] = s_j + hacia_d
		var ext: Array = _extension_agua(t, j, d, tallo)
		_partir_rectos(surco, j, d, medio, s_j - hacia_atras, s_j + hacia_d)
		if ext.size() > 0:
			for ac in (b.get("_aguas_pieza") as Array):
				if float(ac.get("lo_min", -1.0e6)) > -1.0e5:
					ac["lo_min"] = float(b.get("_t_s")) + float(ext[2])
		if _cuerda != null:
			_cuerda.call("anadir_pieza", t, "surco_t")
			# la cuerda de la otra va atada a esta con una argolla de hierro
			var arg := MeshInstance3D.new()
			arg.name = "Argolla"
			var tor := TorusMesh.new()
			tor.inner_radius = 0.03
			tor.outer_radius = 0.048
			arg.mesh = tor
			arg.material_override = ConexionesPuzle3D._material(Color(0.2, 0.2, 0.22))
			add_child(arg)
			arg.global_transform = Transform3D(Basis(tallo, d, tallo.cross(d)), j + Vector3(0.0, 0.035, 0.0))
		return t

	## Un puente de esta conexión sobre otra en `x` (el surco de esta va a lo largo de `d`): esta sube por él y la otra pasa por debajo.
	func poner_puente(x: Vector3, d: Vector3) -> Node3D:
		var surco: Node3D = find_child("SurcoMeshy", false, false) as Node3D
		if surco == null or not AcueductoMeshy.hay("surco_puente"):
			return null
		var kp: float = AcueductoMeshy.k_puente()
		var mp: Dictionary = AcueductoMeshy.m("surco_puente")
		var perfil: Array = mp["perfil_fondo"]
		var medio: float = float(mp["largo"]) * kp * 0.5
		var p: Node3D = AcueductoMeshy.pieza("surco_puente")
		if p == null:
			return null
		p.name = "SurcoPuente"
		surco.add_child(p)
		var base := Basis(d, Vector3.UP, d.cross(Vector3.UP))
		var cx: float = (float((perfil[0] as Array)[0]) + float((perfil[perfil.size() - 1] as Array)[0])) * 0.5
		var pie: float = (float((perfil[0] as Array)[1]) + float((perfil[perfil.size() - 1] as Array)[1])) * 0.5
		var o: Vector3 = x - base * (Vector3(cx, 0.0, float(mp.get("centro_z", 0.0))) * kp)
		o.y = x.y - pie * kp                     # las puntas del canal del puente, a ras del fondo de los rectos
		p.global_transform = Transform3D(base.scaled(Vector3(kp, kp, kp)), o)
		p.set_meta("rejilla_de", "surco_puente")
		var s_x: float = _s_en_planta(x)
		if contenido == "agua" and mp.has("rejilla") and not _aguas_pieza.is_empty():
			var mi := MeshInstance3D.new()
			mi.name = "LaminaAgua"
			mi.mesh = AcueductoMeshy.lamina_sobre_fondo("surco_puente", AcueductoMeshy.agua_surco().x / kp)
			mi.material_override = _mat_surco_agua
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visible = false
			p.add_child(mi)
			_aguas_pieza.append({"nodo": mi, "s_ini": s_x - medio, "s_fin": s_x + medio, "base": mi.mesh,
					"vals": PackedFloat32Array(), "corte": Vector2(-1.0, -1.0)})
		var ext: Array = _extension_agua(p, x, d, Vector3(-d.z, 0.0, d.x))
		_partir_rectos(surco, x, d, medio - 0.02, float(ext[0]) if ext.size() > 0 else s_x - medio, float(ext[1]) if ext.size() > 0 else s_x + medio)
		if _cuerda != null:
			_cuerda.call("anadir_pieza", p, "surco_puente")
		return p

	## Hasta dónde llega el agua de la pieza `pieza` (su LaminaAgua): [s mínima, s máxima] a lo largo de este surco (lo que va por el paso,
	## a menos de 0,2 u de la línea) y lo más lejos que llega hacia `tallo` desde `x`. [] sin agua.
	func _extension_agua(pieza: Node3D, x: Vector3, d: Vector3, tallo: Vector3) -> Array:
		# (sin agua, la cuerda: la misma lámina, solo para medir dónde tiene canal la pieza)
		var nombre: String = String(pieza.get_meta("rejilla_de", ""))
		var malla: Mesh = AcueductoMeshy.lamina_sobre_fondo(nombre, 0.0) if nombre == "surco_puente" \
				else AcueductoMeshy.lamina_rejilla(nombre, AcueductoMeshy.nivel_agua(nombre, AcueductoMeshy.k_t()))
		if malla == null:
			return []
		var vs: PackedVector3Array = malla.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var tr: Transform3D = pieza.global_transform
		var s_x: float = _s_en_planta(x)
		var lo: float = INF
		var hi: float = -INF
		var lejos: float = 0.0
		# donde la lámina corta la LÍNEA del surco (su orilla es irregular: lo que llega en el centro del canal)
		for i in range(0, vs.size() - 2, 3):
			var uw: Array = []
			for e in range(3):
				var g: Vector3 = tr * vs[i + e]
				var rel := Vector3(g.x - x.x, 0.0, g.z - x.z)
				lejos = maxf(lejos, rel.dot(tallo))
				uw.append(Vector2(rel.dot(d), rel.dot(tallo)))
			for e in range(3):
				var p0: Vector2 = uw[e]
				var p1: Vector2 = uw[(e + 1) % 3]
				if (p0.y <= 0.0) != (p1.y <= 0.0):
					var u: float = lerpf(p0.x, p1.x, p0.y / (p0.y - p1.y))
					lo = minf(lo, s_x + u)
					hi = maxf(hi, s_x + u)
		return [lo, hi, lejos] if lo < hi else []

	## Tramos en el suelo de esta conexión (sin la subida; con T, solo lo suyo, desde la T): [a, b, s_a].
	func tramos_suelo() -> Array:
		var r: Array = []
		if sin_surco:
			return r
		for k in range(puntos.size() - 1):
			var a: Vector3 = puntos[k]
			var b: Vector3 = puntos[k + 1]
			if absf(b.y - a.y) > 0.3 or (_t_base != null and k < _t_k):
				continue
			r.append([a, b, float(largos[k])])
		return r

	## 7/12 · TRASVASE del embudo al surco: el embudo se vacía en lo que tarda el agua en recorrer el surco (VEL_AGUA), y mientras se
	## vacía cae un chorro de la boca del caño al agua del surco.
	func _preparar_trasvase() -> void:
		var tarda: float = total / maxf(VEL_AGUA * Terreno3D.casilla, 0.01)
		(_pulsador as Object).set("t_vaciar", maxf(tarda, 0.9))
		var sal: Vector3 = (_pulsador as Object).call("salida_cano")
		var y_agua: float = (puntos[0] as Vector3).y + AcueductoMeshy.agua_surco().x
		_chorro_arriba = sal + Vector3(0.0, 0.03, 0.0)
		_chorro_alto = maxf(_chorro_arriba.y - y_agua, 0.04)
		_chorro = MeshInstance3D.new()
		_chorro.name = "Chorro"
		var cil := CylinderMesh.new()
		cil.top_radius = 0.028
		cil.bottom_radius = 0.04
		cil.height = 1.0
		cil.radial_segments = 10
		cil.rings = 1
		_chorro.mesh = cil
		_chorro.material_override = AcueductoMeshy.material_agua(true)
		_chorro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_chorro.visible = false
		add_child(_chorro)

	## El chorro: tan grueso como lleno esté el embudo (cae más fuerte al principio) y solo mientras el agua avanza por el surco.
	func _poner_chorro() -> void:
		var lleno_e: float = float((_pulsador as Object).get("_nivel_embudo")) if _pulsador != null else 0.0
		_chorro.visible = cumplida and lleno_e > 0.02 and cola <= 0.0
		if not _chorro.visible:
			return
		var g: float = 0.45 + 0.55 * sqrt(lleno_e)
		var temblor: float = 1.0 + 0.08 * sin(_t * 31.0) + 0.05 * sin(_t * 17.0)
		_chorro.scale = Vector3(g * temblor, _chorro_alto, g * (2.0 - temblor))
		_chorro.global_position = _chorro_arriba - Vector3(0.0, _chorro_alto * 0.5, 0.0)

	## Recorta la lámina de una pieza al trozo lleno [cola, cabeza]: el frente del agua avanza DENTRO de la pieza, no a piezas enteras.
	func _frente_agua(ac: Dictionary) -> void:
		var mi_a: MeshInstance3D = ac["nodo"]
		var base: ArrayMesh = ac["base"]
		var vals: PackedFloat32Array = ac["vals"]
		if vals.is_empty():
			# el punto del surco al que cae cada vértice de la lámina (en planta, por el tramo más cercano)
			var vs: PackedVector3Array = base.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			vals.resize(vs.size())
			var tr: Transform3D = mi_a.global_transform
			for i in range(vs.size()):
				vals[i] = _s_en_planta(tr * vs[i])
			ac["vals"] = vals
		# (con margen: la lámina pasa un poco de los cortes de la pieza, por el solape del codo)
		var lo: float = snappedf(cola, 0.01) if cola > float(ac["s_ini"]) + 0.01 else -1.0e6
		var hi: float = snappedf(cabeza, 0.01) if cabeza < float(ac["s_fin"]) - 0.01 else 1.0e6
		lo = maxf(lo, float(ac.get("lo_min", -1.0e6)))          # 7/12: lo que tapa una T o un puente no lleva el agua de esta pieza
		hi = minf(hi, float(ac.get("hi_max", 1.0e6)))
		if ac["corte"] == Vector2(lo, hi):
			return
		ac["corte"] = Vector2(lo, hi)
		mi_a.mesh = base if lo < -1.0e5 and hi > 1.0e5 else AcueductoMeshy.lamina_entre(base, vals, lo, hi)

	func _s_en_planta(q: Vector3) -> float:
		var mejor: float = INF
		var s_mejor: float = 0.0
		for k in range(puntos.size() - 1):
			var a: Vector3 = puntos[k]
			var b: Vector3 = puntos[k + 1]
			var ab := Vector2(b.x - a.x, b.z - a.z)
			var l2: float = ab.length_squared()
			if l2 < 0.0025:
				continue                     # la subida por el marco no tiene planta
			var t: float = clampf(Vector2(q.x - a.x, q.z - a.z).dot(ab) / l2, 0.0, 1.0)
			var d: float = Vector2(q.x - a.x, q.z - a.z).distance_to(ab * t)
			if d < mejor - 0.0001:
				mejor = d
				s_mejor = float(largos[k]) + a.distance_to(b) * t
		return s_mejor

	## 7/12: la cadena de las piezas de Meshy es una cuerda con poleas (la polea, del set de Meshy; sin ella, los eslabones de siempre).
	func _con_cuerda() -> bool:
		return contenido == "cadena" and not sin_linea and _meshy and AcueductoMeshy.hay("polea") and AcueductoMeshy.hay("cerrojo")

	## La cuerda: por el camino de la conexión, con la subida hasta `atada` (debajo del cerrojo, donde tira del pestillo).
	## 16/12 (Pablo: «crea una estructura para las cuerdas, eso no es un sistema con pesos y poleas»): la cuerda de PESO (la única que queda,
	## regla del 16/12) va por el AIRE: poste con polea sobre la placa, postes con rueda en los giros y polea en el muro sobre el cerrojo
	## (`estructura_cuerda_3d.gd`). Tira de lo alto del cerrojo. La de por el suelo (`cuerda_polea_3d.gd`) queda para las pruebas viejas.
	func _montar_cuerda(atada: Vector3) -> void:
		var pts: Array = puntos.duplicate()
		pts[pts.size() - 1] = atada
		var rama: bool = _t_base != null and _t_k > 0
		if rama:
			pts = pts.slice(_t_k)              # 7/12: con T, esta cuerda va atada a la de la primera en la T (una argolla)
		var suelo: Array = pts.slice(0, pts.size() - 1)
		while suelo.size() >= 2 and absf(((suelo[suelo.size() - 1] as Vector3) - (suelo[suelo.size() - 2] as Vector3)).normalized().y) > 0.9:
			suelo.pop_back()                   # sin la subida vertical por el marco
		if _cuerda_directa and suelo.size() > 2:
			suelo = [suelo[0], suelo[suelo.size() - 1]]
		_cuerda = ESTRUCTURA_CUERDA.new()
		_cuerda.name = "EstructuraCuerda"
		add_child(_cuerda)
		# 16/12 (Pablo: «un cubo con una cuerda que empujes al vacío»): el bloque atado cuelga de una polea sobre la sima más cercana en línea recta
		var hueco := Vector3.INF
		var colgante: Node3D = null
		if _fuente_nodo is BloqueEmpujable3D and bool(_fuente_nodo.get("atado")) and not rama:
			var o: Vector2i = _fuente_nodo.get("origen")
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				for k in range(1, 5):
					var cc: Vector2i = o + d * k
					if Terreno3D.es_vacio(cc):
						hueco = Terreno3D.centro_de(cc, Terreno3D.y_pies(o))
						break
					if Terreno3D.letra_de(cc) == "#":
						break
				if hueco != Vector3.INF:
					break
			colgante = _fuente_nodo
			if hueco != Vector3.INF:
				suelo[0] = Terreno3D.centro_de(o, Terreno3D.y_pies(o))
		_cuerda.call("montar", suelo, _pos_cerrojo + Vector3(0.0, 0.3, 0.0), _normal, not rama, hueco, colgante if hueco != Vector3.INF else null)
		# 26/12: quemada, la placa se queda sin cuerda de la que tirar hasta que vuelve (es lo único de este archivo que cambia una regla)
		var soga: Area3D = _cuerda.get("soga")
		if soga != null and _fuente_nodo is Pulsador3D:
			var placa: Pulsador3D = _fuente_nodo
			soga.connect("quemada", func() -> void:
				if is_instance_valid(placa):
					placa.cuerdas_rotas += 1)
			soga.connect("vuelve", func() -> void:
				if is_instance_valid(placa):
					placa.cuerdas_rotas -= 1)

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
		_pos_cerrojo = pos
		_basis_cerrojo = base.global_basis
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
		_pos_cerrojo = pos
		_basis_cerrojo = base.global_basis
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
				if sin_linea:
					return                            # 16/12: sin cuerda, el cerrojo solo (la polea no tendría qué guiar)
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
		var recordada: bool = _reja_recordada()
		cumplida = puzle != null and bool(puzle.call("_cumple", fuente_id, cond))
		var vel: float = (VEL_AGUA if contenido == "agua" else VELOCIDAD) * Terreno3D.casilla * delta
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
		if _cuerda != null:
			_mover_tiro(delta)
			lleno = cumplida and (_tiro >= 0.999 or (cerrojo_abierto and _tiro > 0.8))   # el rebote no lo cierra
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
			var mi_a: MeshInstance3D = ac["nodo"]
			mi_a.visible = cabeza > float(ac["s_ini"]) + 0.01 and cola < float(ac["s_fin"]) - 0.01
			if mi_a.visible:
				_frente_agua(ac)
		if _chorro != null:
			_poner_chorro()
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
		# 7/12 · Cuerda con peso: toda a la vez (`_mover_tiro`); el pestillo del cerrojo sube y baja con ella.
		if _cuerda != null and _pestillo != null:
			if not recordada:
				_sujeto = 0.0
			else:
				_sujeto = 1.0 if _recien_montada else move_toward(_sujeto, 1.0, delta / T_PESTILLO)
			_pestillo.position = _pestillo_cerrado.lerp(_pestillo_abierto, maxf(_tiro, _sujeto))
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
			if _es_reloj():
				# 16/12 · la columna es el reloj de la lógica: llena al armarse, baja con lo que le queda
				var dura_l: float = maxf(float(logica.get("dura")), 0.1)
				objetivo = clampf(float(logica.call("queda")) / dura_l, 0.0, 1.0) if bool(logica.get("activo")) else 0.0
				if objetivo > nivel + 0.3:
					nivel = objetivo                  # se rearma de golpe: vuelve a estar llena
			elif lleno and (_pulsador != null or _de_nivel):
				# 22/12/2026: con un sensor de nivel como fuente no hay pila, solo `_de_nivel`: se llena mientras el nivel se cumple y no hay rearme
				var rearme: float = float(_pulsador.get("rearme")) if _pulsador != null else 0.0
				# Se llena hasta arriba y, con `rearme`, baja por la fuga en lo que le queda al reloj (7/12: el agua ya no llega al instante;
				# la fuga empieza cuando el flotador llega arriba y acaba justo al rearmarse).
				objetivo = 1.0
				if rearme > 0.0 and _col_arriba:
					if _t_fuga <= 0.0:
						_t_fuga = maxf(float(_pulsador.get("_t_rearme")), 0.01)
					objetivo = clampf(float(_pulsador.get("_t_rearme")) / _t_fuga * 1.15, 0.0, 1.0)
			if not cumplida:
				_t_fuga = 0.0
			var antes_n: float = nivel
			if objetivo > nivel:
				nivel = move_toward(nivel, objetivo, delta * SUBE_COLUMNA)   # sube en ≈ 1 s
			else:
				nivel = move_toward(nivel, objetivo, delta * (1.5 if cumplida else 4.0))
			if _es_reloj():
				_col_arriba = bool(logica.get("activo"))
			elif cumplida and nivel >= 0.9:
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
			if nivel > 0.02 and nivel < antes_n and (_es_reloj() or _pulsador != null and float(_pulsador.get("rearme")) > 0.0):
				_gotear(delta * (3.0 if _es_reloj() and nivel < 0.3 else 1.0))      # 16/12: al final gotea más deprisa (el aviso)
		# Cerrojo.
		var abrir: bool = _col_arriba if _flotador != null else lleno     # la columna: abierto desde que el flotador llega arriba hasta que la pila se rearma
		_logica_visible(delta)
		if _es_comun():
			abrir = bool(logica.get("activo"))         # o / no: el común se suelta (con el «clac» de abajo) al resolverse
		elif _es_orden():
			abrir = bool(logica.get("activo")) or int(logica.get("hechas")) > turno      # por turno; un fallo los cierra todos
		elif _es_reloj():
			abrir = bool(logica.get("activo"))
		elif clavado:
			abrir = true
		# 22/12/2026: al volver al nivel la reja nace abierta aunque su condición ya no se cumpla: el cerrojo coincide con la puerta
		if recordada:
			abrir = true
		if abrir != cerrojo_abierto:
			cerrojo_abierto = abrir
			if abrir and not _sin_cerrojo and not _recien_montada:
				Sfx.play(self, "mecanismo_asienta")       # el «clac» (el cerrojo común suena una vez, no por cada surco)
			if _pestillo != null and _cuerda == null and _recien_montada:
				_pestillo.position = _pestillo_abierto if abrir else _pestillo_cerrado
			elif _pestillo != null and _cuerda == null:
				var tw: Tween = create_tween()
				tw.tween_property(_pestillo, "position", _pestillo_abierto if abrir else _pestillo_cerrado, T_PESTILLO).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if _boca_mat != null:
			var col: Color = COLOR[contenido]
			_boca_mat.emission_enabled = lleno
			_boca_mat.emission = col
			_boca_mat.emission_energy_multiplier = 1.4
			_boca_mat.albedo_color = col if lleno else col.darkened(0.45)
		_recien_montada = false

	## 22/12/2026: ¿la puerta de esta conexión recuerda (`abierto=<flag>`) que se abrió, y está abierta?
	func _reja_recordada() -> bool:
		if puerta_objetivo == null or not is_instance_valid(puerta_objetivo) or not bool(puerta_objetivo.get("abierta")):
			return false
		var flag: Variant = puerta_objetivo.get("flag_abierto")
		return flag != null and str(flag) != ""

	## 16/12 · Pasador (memoria) y clepsidra (reloj).
	func _logica_visible(_delta: float) -> void:
		if logica == null or not is_instance_valid(logica):
			return
		var activo: bool = bool(logica.get("activo"))
		if _pasador != null and clavado != (activo and _recuerda()):
			clavado = activo and _recuerda()
			var tw: Tween = create_tween()
			tw.tween_property(_pasador, "global_position", _pasador_arriba - Vector3(0.0, 0.3, 0.0) if clavado else _pasador_arriba, 0.14 if clavado else 0.3).set_trans(Tween.TRANS_BOUNCE if clavado else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			if clavado:
				Sfx.play(self, "mecanismo_asienta")       # el «clac»
		if _es_reloj():
			var dura_l: float = maxf(float(logica.get("dura")), 0.1)
			reloj_frac = clampf(float(logica.call("queda")) / dura_l, 0.0, 1.0) if activo else 0.0
			if _clepsidra != null:
				_poner_arena(reloj_frac)
				# aviso de los últimos segundos: la arena se enciende a pulsos, cada vez más deprisa
				var avisa: bool = activo and reloj_frac < 0.3
				_mat_arena.emission_enabled = avisa
				if avisa:
					_mat_arena.emission = Color(0.95, 0.35, 0.12)
					_mat_arena.emission_energy_multiplier = 0.6 + 0.6 * sin(_t * (10.0 + 20.0 * (0.3 - reloj_frac)))

	## 7/12 · CUERDA CON PESO (Pablo: «las cuerdas deben funcionar con peso, no tiene sentido que actúen como agua»). La cuerda no estira:
	## se mueve entera. Mientras se cumple la condición, el peso de la placa la tira (acelera hacia 1 y asienta con un rebote corto);
	## al soltarse, el peso del cerrojo la devuelve (acelera hacia 0 y rebota un poco). Unos 0,26 s en tensarse (lo que baja la placa, 0,22 s) y 0,32 s en volver.
	const G_TIRA: float = 30.0          ## 1/s², lo que acelera al pisar
	const G_VUELVE: float = 20.0        ## 1/s², lo que acelera al soltar (el cerrojo pesa algo menos que quien pisa)
	const REBOTE: float = 0.25
	func _mover_tiro(delta: float) -> void:
		var antes: float = _tiro
		_v_tiro += (G_TIRA if cumplida else -G_VUELVE) * delta
		_tiro += _v_tiro * delta
		if _tiro >= 1.0:
			_tiro = 1.0
			_v_tiro = -_v_tiro * REBOTE if _v_tiro > 1.0 else 0.0
		elif _tiro <= 0.0:
			_tiro = 0.0
			_v_tiro = -_v_tiro * REBOTE if _v_tiro < -1.0 else 0.0
		if absf(_tiro - antes) > 0.00001:
			_cuerda.call("tirar", _tiro)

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
static func _camino(desde: Vector2i, hasta: Vector2i, ocupadas: Dictionary, en_seco: bool = false) -> Array:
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
			if en_seco and (Terreno3D.letra_de(n) == "c" or Terreno3D.letra_de(n) == "~"):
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
