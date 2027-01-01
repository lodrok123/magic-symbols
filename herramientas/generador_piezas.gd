@tool
class_name GeneradorPiezas
extends RefCounted

## 7.1 · GENERADOR DE PIEZAS-ESCENA. Crea `poc_25d/piezas/<id>.tscn` para cada pieza de la maqueta (las de Pieza3D.MEDIDA con
## modelo): una escena que se arrastra al nivel desde el editor y que ya lleva su colisión.
##
## Estructura de cada pieza (todas iguales, para que el cargador y Pablo sepan qué esperar):
##   <id>  (Node3D, origen = centro de la BASE, y = 0)        metadatos: id, bloquea, reactivo, inflamable
##     modelo  (Node3D)     el modelo del .glb ya a su medida (el mismo que dibuja la maqueta)
##     cuerpo  (StaticBody3D, capa MUNDO) con una CollisionShape3D por trozo: sale del modelo (ver COLISION)
##   o, para hierba y telaraña, un Area3D «zona» sin cuerpo.
##
## Cómo se usa: en el editor, abrir `poc_25d/herramientas/generar_piezas_editor.gd` y pulsar Archivo → Ejecutar (Ctrl+Shift+X);
## o desde consola: godot --headless --path . --script res://herramientas/generar_piezas_cli.gd
## Regenera TODAS las piezas: si Pablo ha retocado una pieza a mano, que la renombre antes (esto sobrescribe).

const CARPETA: String = "res://arte/piezas/"
const CAPA_MUNDO: int = 1 << 10          ## capa 11 «MUNDO» (= Lanzador3D.CAPA_SOLIDO)

## Cómo se hace la colisión de cada pieza (21/10: las convexas/troncos/mesas de esta tabla ya NO se hornean como un casco único: ver `_tipo` y `ColisionPieza.MODO`; esta tabla
## solo decide hoy el cofre, el puente y el pasadero, y es la referencia del tipo antiguo de cada pieza):
##   "tronco"  → convexa solo con la parte baja y estrecha del modelo (el tronco, no la copa: se pasa por debajo)
##   "mesa"    → convexa solo con la parte baja (la mesa del puesto, sin el toldo)
##   "convexa" → casco convexo de todo el modelo (roca, tocón, caja…)
##   "cuerpo"  → casco convexo SOLO de lo que cuelga del nodo `cofre_cuerpo` (el cofre animado: la tapa que gira no cuenta)
##   "trimesh" → la malla tal cual (puente, pasarela: se camina sobre ellos)
##   "ninguna" → sin cuerpo
const COLISION: Dictionary = {
	"arbol_redondo": "tronco", "arbol_redondo_2": "tronco", "pino": "tronco", "pino_2": "tronco",
	"arbusto": "convexa", "arbusto_flores": "convexa", "arbusto_otono": "convexa", "seto_seco": "convexa",
	"roca_cristal": "convexa", "roca_grande": "convexa", "piedras": "convexa", "tocon": "convexa", "tronco": "convexa",
	"valla": "convexa", "cartel": "convexa", "totem_runico": "convexa", "brasero": "convexa", "fogata": "convexa",
	"puesto": "mesa", "puesto_mercado": "mesa", "dummy": "convexa", "caja_pequena": "convexa", "caja": "convexa",
	"barril": "convexa", "cofre": "cuerpo", "cofre_legendario": "cuerpo", "cofre_epico": "cuerpo", "cofre_raro": "cuerpo", "pilar": "convexa",
	"seta_reactiva": "convexa", "flor_reactiva": "convexa", "raiz_reactiva": "convexa",
	"puente": "trimesh", "pasadero": "trimesh",
	# 10/10: tinaja y campamento goblin (los canales son suelo: se camina por encima, sin cuerpo).
	"tinaja_ruina": "convexa", "tienda_goblin": "convexa", "torre_goblin": "convexa", "puerta_goblin": "convexa",
	"empalizada_goblin": "convexa", "estandarte_goblin": "convexa", "canal_recto": "ninguna", "canal_codo": "ninguna",
	# 15/10: campamento del guardabosques (decorado que bloquea; la tienda es una caja convexa: no se entra en ella).
	"campamento_tienda": "convexa", "campamento_cazo": "convexa", "campamento_rocas": "convexa", "campamento_cofre": "convexa",
	# 15/10: elementos de prado: la roca musgosa bloquea; las pequeñas, la hierba y las hojas son decorado que se pisa.
	"roca_musgosa": "convexa", "rocas_pequenas": "ninguna",
	# 15/10: bosque_crafting / bosque_tile. Seta y troncos bloquean (como las demás plantas reactivas); raíz, cristal, paja y losas se pisan.
	"seta_quemada": "convexa", "tronco_resina": "convexa", "tronco_sin_resina": "convexa", "raiz_mundo": "ninguna", "cristal_elemental": "ninguna",
	"paja": "ninguna", "losa_runas_llana": "ninguna", "losa_runas_remaches": "ninguna", "losa_runas_ovalo": "ninguna", "hierba_alta": "ninguna", "hojas_caidas": "ninguna",
	# 15/10: flora del bosque: los troncos bloquean; helecho, cañas y flores son decorado que se pisa.
	"tronco_musgoso": "convexa", "troncos_apilados": "convexa", "helecho": "ninguna", "canas": "ninguna", "flores_blancas": "ninguna",
}
## Bloquea por defecto (cada instancia del nivel puede cambiarlo con el metadato `bloquea`). Lo que no sale aquí no bloquea.
const BLOQUEA: Array = ["arbol_redondo", "arbol_redondo_2", "pino", "pino_2", "arbusto", "arbusto_flores", "arbusto_otono",
	"seto_seco", "roca_cristal", "roca_grande", "tocon", "tronco", "valla", "cartel", "totem_runico", "brasero", "fogata",
	"puesto", "puesto_mercado", "dummy", "caja_pequena", "caja", "barril", "cofre", "cofre_legendario", "cofre_epico", "cofre_raro", "pilar", "seta_reactiva", "flor_reactiva",
	"raiz_reactiva", "tinaja_ruina", "tienda_goblin", "torre_goblin", "puerta_goblin", "empalizada_goblin", "estandarte_goblin",
	"campamento_tienda", "campamento_cazo", "campamento_rocas", "campamento_cofre", "roca_musgosa",
	"tronco_musgoso", "troncos_apilados", "seta_quemada", "tronco_resina", "tronco_sin_resina"]
## Las que tienen comportamiento propio (las crea `Reactivo3D` / el Juego; la pieza solo da modelo y colisión).
const REACTIVO: Array = ["seto_seco", "tronco", "totem_runico", "fogata", "brasero", "placa_peso", "seta_reactiva",
	"flor_reactiva", "raiz_reactiva", "puente", "dummy", "tinaja_ruina", "torre_goblin", "puerta_goblin"]
## Las que arden.
const INFLAMABLE: Array = ["arbol_redondo", "arbol_redondo_2", "pino", "pino_2", "arbusto", "arbusto_flores", "arbusto_otono",
	"seto_seco", "tronco", "tocon", "valla", "matas", "juncos", "cartel", "puesto", "puesto_mercado", "caja", "caja_pequena", "barril", "torre_goblin", "puerta_goblin"]
## Parte baja que cuenta como «tronco» y como «mesa»: fracción de la altura del modelo, y radio máximo del tronco.
const TRONCO_ALTO_MAX: float = 1.9
const TRONCO_RADIO_MAX: float = 0.45
const MESA_FRACCION: float = 0.45

## 23/10: los cofres de la Cueva (hoja D2) traen `cofre_cuerpo` y `cofre_tapa` con la bisagra en el origen de la tapa (arte/meshy/montar_cofre.py):
## llevan el controlador `Cofre3D` como el cofre de siempre.
const COFRES_CUEVA: Array = ["cofre_legendario", "cofre_epico", "cofre_raro"]

## Zonas sin cuerpo (hierba crecida y telaraña): id → tamaño de la zona (la casilla entera).
const ZONAS: Dictionary = {"hierba_crecida": Vector3(2.3, 1.2, 2.3), "telarana": Vector3(2.3, 1.2, 2.3)}


## Genera todas. Devuelve cuántas escribió.
static func generar_todas() -> int:
	DirAccess.make_dir_recursive_absolute(CARPETA)
	var n: int = 0
	var ids: Array = Pieza3D.MEDIDA.keys()
	# Las piezas medidas por ANCHO (canales, puerta y empalizada del campamento) no están en MEDIDA: sin esto nunca se generaban
	# y el horneado avisaba «no hay piezas/canal_recto.tscn» (10/10).
	for k in Pieza3D.MEDIDA_ANCHO.keys():
		if not ids.has(k):
			ids.append(k)
	ids.sort()
	for id in ids:
		if generar(String(id)):
			n += 1
	for z in ZONAS.keys():
		if _generar_zona(String(z)):
			n += 1
	return n


## Una pieza. false si no hay modelo para ese id (no se escribe nada: se avisa).
static func generar(id: String) -> bool:
	var vis: Node3D = Pieza3D.crear_visual(id)
	if vis == null:
		push_warning("GeneradorPiezas: sin modelo para '%s' (falta la biblioteca .glb); no se genera." % id)
		return false
	var raiz := Node3D.new()
	raiz.name = id
	raiz.set_meta("id", id)
	raiz.set_meta("bloquea", BLOQUEA.has(id))        # (más abajo se le suma «tiene un cuerpo medido sobre el contorno»)
	raiz.set_meta("reactivo", REACTIVO.has(id))
	raiz.set_meta("inflamable", INFLAMABLE.has(id))
	vis.name = "modelo"
	raiz.add_child(vis)
	vis.owner = raiz
	_dueno(vis, raiz)
	# 16/10: el cofre lleva su controlador puesto (el GLB sale con la tapa abierta y `Cofre3D` la deja cerrada al entrar en el árbol).
	if id == "cofre" or COFRES_CUEVA.has(id):
		var ctrl := Cofre3D.new()
		ctrl.name = "Cofre3D"
		raiz.add_child(ctrl)
		ctrl.owner = raiz
	var tipo: String = _tipo(id)
	# El lote aprobado cambia el dibujo. Conservar el contorno físico anterior
	# evita que elegir otro modelo altere casillas o puzles ya montados.
	var vis_fisico: Node3D = Pieza3D.crear_visual(id,false) if Pieza3D.VISUALES_APROBADOS.has(id) else vis
	if vis_fisico == null: vis_fisico = vis
	var formas_previas: Array = _formas(vis_fisico, tipo, id) if tipo != "ninguna" else []
	if vis_fisico != vis and vis_fisico != null: vis_fisico.free()
	if tipo != "ninguna" and formas_previas.is_empty() and _usa_contorno(tipo):
		# 4/11: más baja que ColisionPieza.ALTO_MIN_SOLIDO (0,45): se pisa y se sube encima. Sin cuerpo y sin `bloquea` (aunque esté en BLOQUEA).
		raiz.set_meta("bloquea", false)
	elif tipo != "ninguna":
		var cuerpo := StaticBody3D.new()
		cuerpo.name = "cuerpo"
		cuerpo.collision_layer = CAPA_MUNDO
		cuerpo.collision_mask = 0
		raiz.add_child(cuerpo)
		cuerpo.owner = raiz
		var formas: Array = formas_previas
		if _usa_contorno(tipo) and not formas.is_empty():
			raiz.set_meta("bloquea", true)               # 21/10: lo que tiene cuerpo medido bloquea (las 43 nuevas salen de `ColisionPieza.MODO`, sin una segunda tabla)
		var i: int = 0
		for f in formas:
			var cs := CollisionShape3D.new()
			cs.name = "forma_%d" % i
			cs.shape = f as Shape3D
			cuerpo.add_child(cs)
			cs.owner = raiz
			i += 1
		if formas.is_empty():
			push_warning("GeneradorPiezas: '%s' no ha producido colisión (%s)." % [id, tipo])
	return _guardar(raiz, id)


## Tipo de colisión de la pieza. 21/10 (diario 227, Juego): lo que dice `ColisionPieza.MODO` (cascos medidos sobre el CONTORNO del modelo en la franja por la que pasa el
## personaje) manda sobre `COLISION`, salvo el cofre («cuerpo», animado) y el puente/pasadero («trimesh»), que siguen como estaban. Devuelve "contorno", "tronco",
## "cuerpo", "trimesh" o "ninguna". Antes: un solo casco convexo de TODO el modelo, que rellenaba el hueco de los arcos y las puertas (6,3 m² de muro invisible medidos).
static func _tipo(id: String) -> String:
	var viejo: String = String(COLISION.get(id, "ninguna"))
	if viejo == "cuerpo" or viejo == "trimesh":
		return viejo
	return ColisionPieza.modo(id)


static func _usa_contorno(tipo: String) -> bool:
	return tipo == "contorno" or tipo == "tronco" or tipo == "tronco_bajo"


static func _generar_zona(id: String) -> bool:
	var raiz := Node3D.new()
	raiz.name = id
	raiz.set_meta("id", id)
	raiz.set_meta("bloquea", false)
	raiz.set_meta("reactivo", id == "telarana")
	raiz.set_meta("inflamable", true)
	var area := Area3D.new()
	area.name = "zona"
	area.collision_layer = CAPA_MUNDO
	area.collision_mask = 0
	area.add_to_group(id)
	raiz.add_child(area)
	area.owner = raiz
	var cs := CollisionShape3D.new()
	cs.name = "forma"
	var caja := BoxShape3D.new()
	caja.size = ZONAS[id]
	cs.shape = caja
	cs.position.y = caja.size.y * 0.5
	area.add_child(cs)
	cs.owner = raiz
	return _guardar(raiz, id)


static func _guardar(raiz: Node3D, id: String) -> bool:
	var ps := PackedScene.new()
	var e: int = ps.pack(raiz)
	raiz.free()
	if e != OK:
		push_warning("GeneradorPiezas: no se pudo empaquetar '%s' (%d)." % [id, e])
		return false
	e = ResourceSaver.save(ps, CARPETA + id + ".tscn")
	if e != OK:
		push_warning("GeneradorPiezas: no se pudo guardar '%s' (%d)." % [id, e])
		return false
	return true


static func _dueno(n: Node, raiz: Node) -> void:
	for h in n.get_children():
		h.owner = raiz
		# 15/10: un modelo con animaciones (el cofre) se queda como INSTANCIA del .glb: si se vuelcan también sus hijos a la pieza, el AnimationPlayer
		# se duplica y el guardado no anima (comprobado: current_animation_position se queda en 0).
		# 23/10: lo mismo vale para TODA instancia del .glb, animada o no: con `owner = raiz` en sus hijos, el empaquetado escribía la instancia MÁS una copia
		# horneada de su subárbol (la misma malla dos veces: 90 de las 141 piezas dibujaban el doble de triángulos). Una instancia no se recorre.
		if h.scene_file_path != "":
			continue
		_dueno(h, raiz)


## --- Colisión a partir del modelo ---

## Todos los (MeshInstance3D, transform respecto a la raíz de la pieza) del modelo.
static func _mallas(n: Node, acum: Transform3D, fuera: Array) -> void:
	var t: Transform3D = acum
	if n is Node3D:
		t = acum * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		fuera.append([n, t])
	for h in n.get_children():
		_mallas(h, t, fuera)


static func _formas(vis: Node3D, tipo: String, id: String) -> Array:
	var mallas: Array = []
	_mallas(vis, Transform3D.IDENTITY, mallas)     # vis es hijo de la raíz con transform identidad
	var res: Array = []
	if tipo == "cuerpo":
		# 15/10: el cofre animado tiene dos mallas (cuerpo y tapa): la caja de colisión es solo la del cuerpo (la tapa abierta no debe bloquear).
		var base: Node = vis.find_child("cofre_cuerpo", true, false)
		if base != null:
			mallas = mallas.filter(func(par: Array) -> bool: return par[0] == base or base.is_ancestor_of(par[0] as Node))
		tipo = "convexa"
	if _usa_contorno(tipo):
		# Cascos medidos sobre el contorno (uno por trozo: dos pilares de un arco = dos cascos, el hueco queda libre). `vis` ya está a escala y con la base en y = 0.
		for nube in ColisionPieza.cascos(vis, tipo, ColisionPieza.banda_min(id)):
			res.append(_casco(nube as PackedVector3Array))
		return res
	if tipo == "trimesh":
		for par in mallas:
			var m: Mesh = (par[0] as MeshInstance3D).mesh
			var sh: ConcavePolygonShape3D = m.create_trimesh_shape()
			if sh == null:
				continue
			# la malla vive en el espacio del MeshInstance: lleva su transform dentro de los puntos
			var tf: Transform3D = par[1]
			var caras: PackedVector3Array = sh.get_faces()
			for k in range(caras.size()):
				caras[k] = tf * caras[k]
			sh.set_faces(caras)
			res.append(sh)
		return res
	# convexas: nube de puntos en el espacio de la pieza
	var pts := PackedVector3Array()
	for par in mallas:
		var tf2: Transform3D = par[1]
		for v in (par[0] as MeshInstance3D).mesh.get_faces():
			pts.append(tf2 * v)
	if pts.is_empty():
		return res
	var ymax: float = -INF
	for p in pts:
		ymax = maxf(ymax, p.y)
	var filtrados := PackedVector3Array()
	if tipo == "tronco":
		# la columna central: lo bajo y cerca del eje (los modelos están centrados en el origen). Medido en las bandas de
		# altura: el radio mínimo del tronco es ~0,4 hasta los 3 m, y la copa se ensancha desde los 0,6 m.
		for p in pts:
			if p.y <= TRONCO_ALTO_MAX and Vector2(p.x, p.z).length() <= TRONCO_RADIO_MAX:
				filtrados.append(p)
	elif tipo == "mesa":
		for p in pts:
			if p.y <= ymax * MESA_FRACCION:
				filtrados.append(p)
	else:
		filtrados = pts
	if filtrados.size() < 4:
		return res
	res.append(_casco(filtrados))
	return res


## Casco convexo COMPACTO de una nube de puntos: se le da a un ConvexPolygonShape3D y se leen los vértices de su malla
## de depuración (que es el casco ya calculado), para no guardar miles de puntos en el .tscn.
static func _casco(pts: PackedVector3Array) -> ConvexPolygonShape3D:
	var tmp := ConvexPolygonShape3D.new()
	tmp.points = pts
	var dbg: ArrayMesh = tmp.get_debug_mesh()
	var unicos: Dictionary = {}
	for s in range(dbg.get_surface_count()):
		var arr: Array = dbg.surface_get_arrays(s)
		for v in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			unicos[Vector3(snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001))] = true
	var res := ConvexPolygonShape3D.new()
	var lista := PackedVector3Array()
	for k in unicos.keys():
		lista.append(k)
	res.points = lista if lista.size() >= 4 else pts
	return res
