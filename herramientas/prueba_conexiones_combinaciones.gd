extends "res://herramientas/catalogo_jugar.gd"
## 7/12/2026 · Las conexiones activador → reja (surco, embudo, columna con flotador, cerrojos) en MUCHAS combinaciones, para que nada quede
## ajustado a mano a un solo nivel. Pablo: «prueba varias combinaciones para que no estén hardcodeados los puzzles».
## Por cada plantilla del catálogo que abre una reja con activadores × cada bioma (ruinas, bosque, cueva) monta un mapa GENERADO (otra semilla
## por bioma: otra sala, otro mapa y, con `v: 2`, la plantilla reflejada o no) y, en cada conexión, comprueba:
##   · el surco va a escuadra (tramos en X o en Z) y en llano, salvo la subida final por el marco;
##   · no pasa por casillas de pared;
##   · el embudo es el de su bioma, su caño mira por el primer tramo y el surco empieza en la boca del caño;
##   · la columna es la de su bioma y el surco acaba en su entrada;
##   · las piezas del surco son las de su bioma; cada codo cae en un giro del camino con sus dos brazos encima del camino; cada recto, encima;
##   · al cumplir la condición (pila, brasero, placa) lo que corre llega al final, el cerrojo se abre y, si es una columna, el flotador sube;
##   · con el agua ya corriendo, el agua va DENTRO del molde de sus piezas (`molde_agua.gd`: surco, embudo a varios niveles y columna);
##   · 7/12: la cadena es una cuerda con poleas (`objetos/cuerda_polea_3d.gd`): una rueda en cada giro del suelo y la polea al pie del muro;
##     floja y tensa, va por el fondo del surco sin meterse en la piedra; tensa, recta (el camino de las poleas) y las ruedas han girado.
## Al final, una tabla plantilla × bioma.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_conexiones_combinaciones.gd
##   … -- cb_fuego_y_agua bosque            (filtra por plantilla y/o bioma)

const PLANTILLAS: Array = [
	"cb_fuego_y_agua", "cb_eco_y_brasa", "cb_reja_que_se_seca", "cb_agua_y_tierra", "cb_dos_pilas_mojadas", "cb_grieta_pila_placa",
	"cb_pulso_y_agua", "cb_tres_elementos", "cb_pulso_agua_prensa", "cb_cuerda_prensa", "placa_y_boton", "braseros_puerta",
	# 7/12 · las salas de revisión (PtRevisionAgua, PtRevisionPeso): T, puente, cuerdas
	"rv_pila_dos_rejas", "rv_acueducto_sobre_fuego", "rv_peso_largo", "rv_dos_placas", "rv_placa_dos_rejas", "rv_placa_boton_cruce",
]
## 7/12 · piezas en T y puentes que tiene que poner cada plantilla de revisión (las demás: las que salgan, y ningún cruce sin puente)
## 16/12 (regla de Pablo: surco solo para el agua; el fuego sin línea; la cuerda, solo en puzles de peso y sin surco): ya no hay T de
## cuerda (va atada con una argolla) ni puentes sobre el fuego o la cuerda.
const ESPERA: Dictionary = {
	"rv_pila_dos_rejas": [1, 0], "rv_acueducto_sobre_fuego": [0, 0], "rv_peso_largo": [0, 0], "rv_dos_placas": [0, 0],
	"rv_placa_dos_rejas": [0, 0], "rv_placa_boton_cruce": [0, 0],
}
const BIOMAS: Dictionary = {"ruinas": 3, "bosque": 11, "cueva": 19}       ## bioma -> primera semilla (cada uno, otro mapa)
const TOL: float = 0.04
const MoldeAgua = preload("res://herramientas/molde_agua.gd")

var _tabla: Dictionary = {}                 ## "plantilla|bioma" -> "OK n" / "FALLO …" / "—"
var _fallos_caso: int = 0


func _escenario() -> void:
	prefijo = "ConxComb%d_" % (OS.get_process_id() % 100000)
	_limpiar()
	var filtro: PackedStringArray = OS.get_cmdline_user_args()
	var solo_p: Array = PLANTILLAS.filter(func(x: String) -> bool: return filtro.has(x))
	var solo_b: Array = BIOMAS.keys().filter(func(x: String) -> bool: return filtro.has(x))
	var n: int = 0
	for cid in (solo_p if not solo_p.is_empty() else PLANTILLAS):
		for bioma in (solo_b if not solo_b.is_empty() else BIOMAS.keys()):
			n += 1
			await _combinacion(String(cid), String(bioma), "C%d" % n)
	_limpiar()
	print("")
	print("TABLA plantilla × bioma")
	for cid in PLANTILLAS:
		var fila: String = "  %-22s" % cid
		for bioma in BIOMAS.keys():
			fila += "  %-6s %-18s" % [bioma, String(_tabla.get(cid + "|" + bioma, "·"))]
		print(fila)


func _combinacion(cid: String, bioma: String, etq: String) -> void:
	var montado: bool = await _caso(cid, etq, "", 0, 0, 0, {"estilo": bioma, "v": 2}, int(BIOMAS[bioma]))
	var clave: String = cid + "|" + bioma
	if not montado or _z == null:
		_tabla[clave] = "sin montar"
		return
	await avanzar_s(1.0)
	var raiz: ConexionesPuzle3D = _buscar(maqueta, func(x: Node) -> bool: return x is ConexionesPuzle3D) as ConexionesPuzle3D
	if raiz == null or raiz.conexiones.is_empty():
		_tabla[clave] = "— (sin conexiones)"
		print("      %s / %s: la plantilla no tiene conexiones" % [cid, bioma])
		return
	var antes: int = _fallos
	_ok("%s/%s: AcueductoMeshy.bioma = %s" % [cid, bioma, bioma], AcueductoMeshy.bioma == bioma)
	print("      %s/%s: %d T · %d puentes · %d cruces sin puente" % [cid, bioma, raiz.piezas_t, raiz.puentes, raiz.cruces_sin_puente])
	_ok("%s/%s: ningún cruce de surcos sin puente" % [cid, bioma], raiz.cruces_sin_puente == 0, "%d" % raiz.cruces_sin_puente)
	if ESPERA.has(cid):
		_ok("%s/%s: %d T y %d puentes" % [cid, bioma, ESPERA[cid][0], ESPERA[cid][1]],
				raiz.piezas_t == int(ESPERA[cid][0]) and raiz.puentes == int(ESPERA[cid][1]), "hay %d T y %d puentes" % [raiz.piezas_t, raiz.puentes])
	for c in raiz.conexiones:
		_geometria(c, "%s/%s %s" % [cid, bioma, String(c.fuente_id)], bioma)
	# en reposo, el surco seco (7/12: un codo pegado al activador salía lleno antes de mojar nada)
	for c in raiz.conexiones:
		var llenas: Array = (c.get("_aguas_pieza") as Array).filter(func(x: Dictionary) -> bool: return (x["nodo"] as Node3D).visible)
		_ok("%s/%s %s: en reposo no se ve agua en el surco" % [cid, bioma, String(c.fuente_id)], llenas.is_empty(), "%d láminas" % llenas.size())
	for c in raiz.conexiones:
		await _cuerda(c, "%s/%s %s" % [cid, bioma, String(c.fuente_id)], false)
	for c in raiz.conexiones:
		await _activar(c, "%s/%s %s" % [cid, bioma, String(c.fuente_id)])
	for c in raiz.conexiones:
		await _molde(c, "%s/%s %s" % [cid, bioma, String(c.fuente_id)])
		await _cuerda(c, "%s/%s %s" % [cid, bioma, String(c.fuente_id)], true)
	_tabla[clave] = ("OK %d" % raiz.conexiones.size()) if _fallos == antes else ("FALLO %d" % (_fallos - antes))


# ---------------------------------------------------------------------------------------------------------------------
#  Geometría
# ---------------------------------------------------------------------------------------------------------------------

func _geometria(c: Object, n: String, bioma: String) -> void:
	var pts: Array = c.puntos
	var suf: String = {"bosque": "_bosque", "cueva": "_cueva"}.get(bioma, "")
	print("      %s: %s · %d puntos · %.1f m · camino %s" % [n, c.contenido, pts.size(), c.total, str(c.camino)])
	# 16/12 · regla de Pablo: solo el agua lleva surco; el fuego y lo que tira sin peso, ninguna línea (solo el cerrojo)
	if bool(c.get("sin_linea")):
		_ok("%s: sin línea (%s): ni surco ni cuerda" % [n, c.contenido], c.find_child("SurcoMeshy", false, false) == null and c.get("_cuerda") == null)
		_ok("%s: sin línea: tiene su cerrojo" % n, c.get("_pos_cerrojo") != Vector3.INF or bool(c.get("_sin_cerrojo")))
		return
	# a escuadra y en llano (la subida final, vertical)
	var malos: Array = []
	for k in range(pts.size() - 1):
		var d: Vector3 = (pts[k + 1] as Vector3) - (pts[k] as Vector3)
		# 7/12: en llano o en BAJADA (un desnivel del suelo, a escuadra en planta); vertical solo la subida final por el marco
		var vertical: bool = Vector2(d.x, d.z).length() < 0.05 and absf(d.y) > 0.05
		if vertical:
			if k != pts.size() - 2 or absf(d.x) > 0.02 or absf(d.z) > 0.02:
				malos.append("tramo %d sube y no es el último o no es vertical %s" % [k, str(d)])
		elif minf(absf(d.x), absf(d.z)) > 0.02:
			malos.append("tramo %d en diagonal %s" % [k, str(d)])
	_ok("%s: el surco va a escuadra" % n, malos.is_empty(), "; ".join(PackedStringArray(malos)))
	if not malos.is_empty():
		print("        puntos %s · camino %s" % [str(pts), str(c.camino)])
	# no pisa paredes (salvo el marco: el cerrojo o la columna van pegados al muro, junto a la reja)
	var cam: Array = c.camino
	var nrm: Vector3 = c.get("_normal")
	var reja: Vector2i = (cam[cam.size() - 1] as Vector2i) - Vector2i(roundi(nrm.x), roundi(nrm.z))
	var en_pared: Array = []
	for k in range(pts.size() - 1):
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		if Vector2(b.x - a.x, b.z - a.z).length() < 0.05:
			continue
		var l: float = a.distance_to(b)
		var pasos: int = maxi(1, ceili(l / 0.3))
		for i in range(pasos + 1):
			var p: Vector3 = a.lerp(b, float(i) / pasos)
			var cc: Vector2i = Terreno3D.celda_de(p)
			if Terreno3D.letra_de(cc) == "#" and not en_pared.has(cc) and maxi(absi(cc.x - reja.x), absi(cc.y - reja.y)) > 1:
				en_pared.append(cc)
				print("        pared %s en el tramo %d de %s (reja %s, camino %s)" % [str(cc), k, str(pts), str(reja), str(cam)])
	_ok("%s: el surco no pasa por paredes" % n, en_pared.is_empty(), str(en_pared))
	if not bool(c.get("_meshy")):
		_ok("%s: usa las piezas de Meshy" % n, false)
		return
	# embudo
	var pul: Object = c.get("_pulsador")
	if pul != null and pul.get("_embudo_modelo") != null:
		var emb: Node3D = pul.get("_embudo_modelo")
		_ok("%s: el embudo es el de su bioma" % n, emb.scene_file_path.get_file() == "embudo%s.glb" % suf, emb.scene_file_path.get_file())
		var sal: Vector3 = pul.call("salida_cano")
		_ok("%s: el surco empieza en la boca del caño" % n, _xz(sal, pts[0]) < TOL, "%.3f" % _xz(sal, pts[0]))
		var d0: Vector3 = (pts[1] as Vector3) - (pts[0] as Vector3)
		d0.y = 0.0
		var eje: Vector3 = emb.global_basis.x
		eje.y = 0.0
		_ok("%s: el caño mira por el primer tramo" % n, d0.length() > 0.01 and eje.normalized().dot(d0.normalized()) > 0.98, "%.3f" % eje.normalized().dot(d0.normalized()))
	# columna
	var col: Node3D = c.get("_col_modelo")
	if col != null:
		_ok("%s: la columna es la de su bioma" % n, col.scene_file_path.get_file() == "columna%s.glb" % suf, col.scene_file_path.get_file())
		var ent: Vector3 = col.global_transform * AcueductoMeshy.v3(AcueductoMeshy.m("columna")["entrada"])
		_ok("%s: el surco acaba en la entrada de la columna" % n, _xz(ent, pts[pts.size() - 1]) < TOL, "%.3f" % _xz(ent, pts[pts.size() - 1]))
		var flo: Node3D = c.get("_flotador")
		_ok("%s: el flotador es el de su bioma" % n, flo != null and flo.scene_file_path.get_file() == AcueductoMeshy.m("flotador")["glb"], flo.scene_file_path.get_file() if flo != null else "sin flotador")
	# piezas del surco
	var surco: Node = c.find_child("SurcoMeshy", false, false)
	if bool(c.get("sin_surco")):
		_ok("%s: la cuerda va sin surco" % n, surco == null)
		return
	if surco == null:
		_ok("%s: hay surco de piezas" % n, false)
		return
	var mc: Dictionary = AcueductoMeshy.m("surco_codo")
	var esq: Vector3 = AcueductoMeshy.v3(mc["esquina"])
	var n_rectos: int = 0
	var n_codos: int = 0
	var fuera: Array = []
	var ajenas: Array = []
	for p in surco.get_children():
		var nodo: Node3D = p as Node3D
		var archivo: String = nodo.scene_file_path.get_file()
		if archivo.begins_with("surco_codo"):
			n_codos += 1
			if archivo != "surco_codo%s.glb" % suf:
				ajenas.append(archivo)
			var giro: Vector3 = nodo.global_transform * Vector3(esq.x, 0.0, esq.z)
			var bx: Vector3 = nodo.global_transform * Vector3(esq.x + float(mc["brazo_x"]), 0.0, esq.z)
			var bz: Vector3 = nodo.global_transform * Vector3(esq.x, 0.0, esq.z - float(mc["brazo_z"]))
			var en_vertice: bool = pts.any(func(q: Vector3) -> bool: return _xz(q, giro) < TOL)
			if not en_vertice or _a_rectas(bx, pts) > TOL or _a_rectas(bz, pts) > TOL:
				fuera.append("codo en %s (giro %s, brazos a %.3f y %.3f)" % [str(giro), "sí" if en_vertice else "NO", _a_rectas(bx, pts), _a_rectas(bz, pts)])
		elif archivo.begins_with("surco_recto"):
			n_rectos += 1
			if archivo != "surco_recto%s.glb" % suf:
				ajenas.append(archivo)
			if absf(nodo.global_basis.y.normalized().y) > 0.7:          # tumbado o en bajada (los de pie suben por el marco)
				var centro: Vector3 = nodo.global_transform * Vector3(0.0, 0.0, float(AcueductoMeshy.m("surco_recto")["centro_z"]))
				if _a_rectas(centro, pts, nodo.global_basis.x) > TOL:
					fuera.append("recto en %s a %.3f del camino" % [str(centro), _a_rectas(centro, pts, nodo.global_basis.x)])
	_ok("%s: las piezas del surco son las de su bioma (%d rectos, %d codos)" % [n, n_rectos, n_codos], ajenas.is_empty() and n_rectos + n_codos > 0, str(ajenas))
	_ok("%s: codos en los giros y rectos encima del camino" % n, fuera.is_empty(), "; ".join(PackedStringArray(fuera)))


func _xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Distancia en planta de `p` a la RECTA de algún tramo en llano (con `dir`, solo a los tramos paralelos a ella), si `p` cae a lo largo del
## tramo o como mucho 0,9 u más allá de sus puntas: las piezas pueden asomar bajo el embudo, dentro de la columna o cubrir una esquina.
func _a_rectas(p: Vector3, pts: Array, dir: Vector3 = Vector3.ZERO) -> float:
	var mejor: float = INF
	for k in range(pts.size() - 1):
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		if Vector2(b.x - a.x, b.z - a.z).length() < 0.05:
			continue                                          # la subida vertical por el marco
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var l: float = ab.length()
		if l < 0.01:
			continue
		var u: Vector2 = ab / l
		if dir != Vector3.ZERO and absf(u.dot(Vector2(dir.x, dir.z).normalized())) < 0.98:
			continue
		var ap := Vector2(p.x - a.x, p.z - a.z)
		var t: float = ap.dot(u)
		if t < -0.9 or t > l + 0.9:
			continue
		mejor = minf(mejor, absf(ap.cross(u)))
	return mejor


## Distancia en planta de `p` a la polilínea (solo tramos en llano).
func _a_polilinea(p: Vector3, pts: Array) -> float:
	var mejor: float = INF
	for k in range(pts.size() - 1):
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		if Vector2(b.x - a.x, b.z - a.z).length() < 0.05:
			continue                                          # la subida vertical por el marco
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var ap := Vector2(p.x - a.x, p.z - a.z)
		var t: float = clampf(ap.dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		mejor = minf(mejor, (ap - ab * t).length())
	return mejor


# ---------------------------------------------------------------------------------------------------------------------
#  Funcionamiento: se cumple la condición y lo que corre llega
# ---------------------------------------------------------------------------------------------------------------------

func _activar(c: Object, n: String) -> void:
	var nodo: Node = _z.nodo(String(c.fuente_id))
	if nodo == null:
		_ok("%s: encuentro la pieza" % n, false)
		return
	var tipo: String = String(c.contenido)
	var hecho: String = ""
	if nodo is Pulsador3D and String(nodo.get("modo")) == "agua":
		nodo.call("pulsar")
		hecho = "pila"
	elif nodo is Pulsador3D:
		nodo.set("activo", true)
		nodo.set_process(false)
		hecho = "placa"
	elif nodo.has_method("encender_llama") and String(c.cond) == "encendido":
		nodo.call("encender_llama")
		hecho = "brasero encendido"
	elif nodo.has_method("apagar_llama"):
		nodo.call("apagar_llama")
		hecho = "brasero apagado"
	if hecho == "":
		print("      %s: no sé activar «%s» (%s): solo geometría" % [n, String(c.fuente_id), tipo])
		return
	var maximo: float = 0.0
	var t: float = 0.0
	while t < 4.0:
		t += await avanzar_s(0.1)
		maximo = maxf(maximo, float(c.nivel))
		if bool(c.cumplida) and float(c.cabeza) >= float(c.total) - 0.01 and bool(c.cerrojo_abierto) and (c.get("_flotador") == null or maximo > 0.9):
			break
	_ok("%s (%s): se cumple" % [n, hecho], bool(c.cumplida))
	_ok("%s (%s): %s llega al final del surco" % [n, hecho, tipo], float(c.cabeza) >= float(c.total) - 0.01, "%.2f de %.2f" % [float(c.cabeza), float(c.total)])
	_ok("%s (%s): el cerrojo se abre" % [n, hecho], bool(c.cerrojo_abierto))
	if c.get("_flotador") != null:
		_ok("%s (%s): el flotador sube" % [n, hecho], maximo > 0.9, "máximo %.2f" % maximo)


## 7/12 · Con el agua corriendo: ¿va dentro de las piezas? (rayos contra sus mallas, `molde_agua.gd`)
func _molde(c: Object, n: String) -> void:
	if String(c.contenido) != "agua" or not bool(c.get("_meshy")):
		return
	var nodos: Array = []
	var aguas: Array = []
	# 7/12: con una T, las conexiones del mismo activador comparten surco (hasta la T, el de la primera; la T, en la primera)
	for x in c.get_parent().get("conexiones"):
		if x != c and String(x.fuente_id) != String(c.fuente_id):
			continue
		var surco: Node = x.find_child("SurcoMeshy", false, false)
		if surco != null:
			nodos.append_array(surco.get_children())
		aguas.append_array((x.get("_aguas_pieza") as Array).map(func(y: Dictionary) -> Node: return y["nodo"]))
	var pul: Object = c.get("_pulsador")
	if pul != null and pul.get("_embudo_modelo") != null:
		nodos.append(pul.get("_embudo_modelo"))
	if c.get("_col_modelo") != null:
		nodos.append(c.get("_col_modelo"))
	var molde := MoldeAgua.new(self)
	await molde.preparar(nodos, aguas)
	var malos: Array = molde.surco(c)
	_ok("%s: el agua va dentro del surco" % n, malos.is_empty(), "; ".join(PackedStringArray(malos.map(func(x): return String(x)))))
	if pul != null and pul.get("_embudo_modelo") != null and pul.get("_embudo_agua") != null:
		malos = molde.embudo(pul)
		_ok("%s: el agua va dentro del embudo" % n, malos.is_empty(), "; ".join(PackedStringArray(malos.map(func(x): return String(x)))))
	if c.get("_col_modelo") != null:
		malos = molde.columna(c)
		_ok("%s: el agua va dentro de la columna" % n, malos.is_empty(), "; ".join(PackedStringArray(malos.map(func(x): return String(x)))))
	molde.limpiar()


## 7/12 · La cuerda con poleas de una conexión de cadena, floja (`tensa` false, en reposo) o tensa (ya activada).
func _cuerda(c: Object, n: String, tensa: bool) -> void:
	if String(c.contenido) != "cadena" or bool(c.get("sin_linea")) or not bool(c.get("_meshy")) or not AcueductoMeshy.hay("polea"):
		return
	var cu: Object = c.get("_cuerda")
	_ok("%s: la cadena es una cuerda con poleas" % n, cu != null)
	if cu == null:
		return
	var estado: String = "tensa" if tensa else "floja"
	if not tensa:
		# una rueda por giro de 90° en el suelo y la polea entera al pie del muro
		var pts: Array = c.puntos
		var giros: int = 0
		# (7/12: la de una T empieza en la T, atada a la otra: sus giros, de ahí en adelante)
		var desde_k: int = int(c.get("_t_k")) + 1 if c.get("_t_base") != null else 1
		for k in range(desde_k, pts.size() - 1):
			var din: Vector3 = ((pts[k] as Vector3) - (pts[k - 1] as Vector3)).normalized()
			var dout: Vector3 = ((pts[k + 1] as Vector3) - (pts[k] as Vector3)).normalized()
			if absf(din.y) < 0.1 and absf(dout.y) < 0.1 and absf(din.dot(dout)) < 0.2:
				giros += 1
		var ruedas: Array = cu.get("ruedas")
		var al_pie: int = ruedas.filter(func(x: Dictionary) -> bool: return bool(x["pie"])).size()
		_ok("%s: una rueda en cada giro (%d) y la polea al pie" % [n, giros], ruedas.size() - al_pie == giros and al_pie == 1, "%d ruedas, %d al pie" % [ruedas.size(), al_pie])
		var eje_f: PackedVector3Array = cu.call("eje_actual")
		var eje_t: PackedVector3Array = cu.call("eje_tenso")
		var aparte: float = 0.0
		for i in range(eje_f.size()):
			aparte = maxf(aparte, eje_f[i].distance_to(eje_t[i]))
		_ok("%s: en reposo la cuerda está floja (se aparta del camino tenso)" % n, aparte > 0.02, "%.3f u" % aparte)
	else:
		var eje_f2: PackedVector3Array = cu.call("eje_actual")
		var eje_t2: PackedVector3Array = cu.call("eje_tenso")
		var aparte2: float = 0.0
		for i in range(eje_f2.size()):
			# en planta (la altura sigue el fondo de verdad del canal, que en ruinas no es plano)
			aparte2 = maxf(aparte2, Vector2(eje_f2[i].x - eje_t2[i].x, eje_f2[i].z - eje_t2[i].z).length())
		_ok("%s: activada, la cuerda está tensa (recta entre poleas, en planta)" % n, aparte2 < 0.002, "%.4f u" % aparte2)
		var giradas: int = 0
		for rd in (cu.get("ruedas") as Array):
			if absf((rd["nodo"] as Node3D).rotation.x - float(rd["giro0"])) > 0.5:
				giradas += 1
		_ok("%s: las ruedas han girado lo que corre la cuerda" % n, giradas == (cu.get("ruedas") as Array).size(), "%d de %d" % [giradas, (cu.get("ruedas") as Array).size()])
	# 16/12 · sin surco: la cuerda apoya en el SUELO (ni flota ni se hunde), salvo la subida por el marco y lo que abraza las ruedas
	var eje: PackedVector3Array = cu.call("eje_actual")
	var mu: Array = cu.get("muestras")
	var malos: Array = []
	var radio: float = CuerdaPolea3D.RADIO
	for i in range(mini(eje.size(), mu.size())):
		if bool((mu[i] as Dictionary).get("aire", false)):
			continue
		var p: Vector3 = eje[i]
		# el suelo de alrededor (±0,12 u): junto a un escalón la cuerda baja por el borde, entre las dos alturas
		var y_min: float = INF
		var y_max: float = -INF
		for o in [Vector3.ZERO, Vector3(0.12, 0, 0), Vector3(-0.12, 0, 0), Vector3(0, 0, 0.12), Vector3(0, 0, -0.12)]:
			var yf: float = Terreno3D.y_pies(Terreno3D.celda_de(p + o))
			y_min = minf(y_min, yf)
			y_max = maxf(y_max, yf)
		var bajo: float = p.y - radio - y_min           # no se mete en el suelo
		var alto: float = p.y - radio - y_max           # ni flota
		if bajo < -0.01 or alto > 0.04:
			malos.append("%.3f/%.3f u en %s" % [bajo, alto, str(p)])
	_ok("%s: la cuerda %s apoya en el suelo" % [n, estado], malos.is_empty(), "%d puntos; %s" % [malos.size(), "; ".join(PackedStringArray(malos.slice(0, 3)))])


func _buscar(x: Node, f: Callable) -> Node:
	if x == null:
		return null
	if f.call(x):
		return x
	for h in x.get_children():
		var r: Node = _buscar(h, f)
		if r != null:
			return r
	return null
