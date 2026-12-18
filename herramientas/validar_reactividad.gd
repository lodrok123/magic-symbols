extends SceneTree
## RF11 del plan de reactividad (14/12/2026, docs/PLAN_REACTIVIDAD_2026-12-14.md): VALIDADOR de reglas y datos de reactividad. Sin ventana y rápido:
## no monta niveles, solo lee los mapas con el lector del propio juego (`Puzle3D.parsear`) y las tablas de `nucleo/datos`.
##   godot --headless --path . --script res://herramientas/validar_reactividad.gd -- [mapa.txt …] [autoprueba]
## Sin mapas mira todos los de mundo/datos_nivel/mapas. Con `autoprueba` valida primero un montaje ROTO a propósito (tiene que encontrar sus cinco
## defectos) y después uno válido (cero hallazgos): si el validador no los distingue, lo dice y sale con error.
## Qué busca:
##   · REFERENCIA ROTA  una regla o una pieza nombra algo que no existe (un activador sin destinatario, un destino sin pieza). Es lo que el juego avisa al
##                      cargar y deja sin montar; aquí sale para todos los mapas de golpe.
##   · CICLO            reglas que se disparan en círculo: A enciende B y B vuelve a encender A, o una flag que se pone a sí misma. Se da como AVISO:
##                      puede ser a propósito (un reloj), pero un ciclo automático sin fin no debe llegar a un nivel sin que alguien lo haya mirado.
##   · PAPEL DESCONOCIDO un retoque `papeles=` con un nombre que no existe (se ignoraría en silencio).
##   · SALIDA AUSENTE   un botín de `reactivos_mapa.tsv` que nombra un objeto o una tabla que no existe.
##   · VUELTA A SÍ MISMO una receta que da el mismo objeto que pide.
##   · PARTES (15/12, RF04) una definición de partes mal escrita (sin cajas, id repetido, lado nulo, o que cambia hacia una reacción que no existe), y una pieza
##                      que pide `+por_partes` siendo de un tipo sin partes (no haría nada).
##   · CABLE / CUBO     (RF08, R9) un cable cuyo otro contacto cae en agua o en pared; un `dosis=` en un colgante que no es un cubo.
## Salida: una línea por hallazgo («GRAVEDAD mapa: texto»), resumen e informe en output/validacion_reactividad.md. Código 1 si hay algún ERROR.

const MAPAS: String = "res://mundo/datos_nivel/mapas"
const INFORME: String = "res://output/validacion_reactividad.md"
const ROTO: String = """; pieza a pulsador 1 1 modo=magia
; pieza b compuerta 2 1
; pieza a brasero 3 1
; pieza c brasero 4 1
; pieza d brasero 5 1
; puzle sin_destino cuando=a.pulsado hace=fantasma.abrir
; puzle sin_origen cuando=nadie.pulsado hace=b.abrir
; puzle ida cuando=c.encendido hace=d.encender
; puzle vuelta cuando=d.encendido hace=c.encender
; puzle flag_a cuando=flag.vr.x.uno hace=flag.poner(vr.x.dos)
; puzle flag_b cuando=flag.vr.x.dos hace=flag.poner(vr.x.uno)
"""
const VALIDO: String = """; pieza a pulsador 1 1 modo=magia
; pieza b compuerta 2 1
; pieza c brasero 4 1
; puzle abre cuando=a.pulsado hace=b.abrir
; puzle marca cuando=c.encendido hace=flag.poner(vr.x.hecho)
"""

var _hallazgos: Array = []        ## [gravedad, donde, texto]


func _h(gravedad: String, donde: String, texto: String) -> void:
	_hallazgos.append([gravedad, donde, texto])


## Valida el texto de un mapa. Devuelve cuántos hallazgos ha añadido.
func validar_texto(nombre: String, texto: String) -> int:
	var antes: int = _hallazgos.size()
	var r: Dictionary = Puzle3D.parsear(texto)
	for av in (r["avisos"] as Array):
		var t: String = String(av)
		var rota: bool = t.contains("no hay ninguna pieza") or t.contains("no existe") or t.contains("repetido") or t.contains("desconocid")
		_h("ERROR" if rota else "AVISO", nombre, ("REFERENCIA ROTA · " if rota else "LÍNEA MAL ESCRITA · ") + t)
	# Ciclos: nodo = pieza o «flag:<nombre>»; arista = una regla lleva de su disparador a cada cosa que toca.
	var grafo: Dictionary = {}
	var de_regla: Dictionary = {}
	for rg in (r["reglas"] as Array):
		var regla: Dictionary = rg
		var origen: String = ("flag:" + String(regla.get("cuando_flag", ""))) if String(regla.get("cuando_flag", "")) != "" else String(regla.get("cuando_id", ""))
		if origen == "":
			continue
		for ac in (regla.get("acciones", []) as Array):
			var a: Dictionary = ac
			var destino: String = String(a.get("id", ""))
			if destino == Puzle3D.ID_FLAG:
				var nf: String = String(a.get("nombre", ""))
				if String(a.get("accion", "")) != "poner" or nf == "":
					continue
				destino = "flag:" + nf
			if destino == "":
				continue
			if not grafo.has(origen):
				grafo[origen] = []
			(grafo[origen] as Array).append(destino)
			de_regla[origen + ">" + destino] = String(regla.get("nombre", "?"))
	for ciclo in _ciclos(grafo):
		var nombres: Array = []
		for k in range((ciclo as Array).size()):
			nombres.append(String(de_regla.get(String(ciclo[k]) + ">" + String(ciclo[(k + 1) % (ciclo as Array).size()]), "?")))
		# Una pieza que se toca a sí misma, o pieza → flag → la misma pieza (marcar y restaurar al recargar), es el patrón de guardado: NOTA. Lo demás, AVISO.
		var n_flags: int = 0
		for nodo in (ciclo as Array):
			n_flags += int(String(nodo).begins_with("flag:"))
		var guardado: bool = (ciclo as Array).size() == 1 or ((ciclo as Array).size() == 2 and n_flags == 1)
		_h("NOTA" if guardado else "AVISO", nombre, "CICLO · %s (reglas: %s)" % [" → ".join(ciclo) + " → " + String(ciclo[0]), ", ".join(nombres)])
	# Papeles: retoques mal escritos.
	for pz in (r["piezas"] as Array):
		var p: Dictionary = (pz as Puzle3D.Pieza).p
		if p.has("papeles"):
			for ficha in String(p["papeles"]).split(",", false):
				var f: String = ficha.strip_edges()
				var limpio: String = f.substr(1) if (f.begins_with("+") or f.begins_with("-")) else f
				if not Reactivo3D.PAPELES_VALIDOS.has(limpio):
					_h("ERROR", nombre, "PAPEL DESCONOCIDO · pieza «%s»: «%s»" % [(pz as Puzle3D.Pieza).id, f])
				elif f == "+" + Reactivo3D.P_POR_PARTES and not Reactivo3D.PARTES_POR_TIPO.has((pz as Puzle3D.Pieza).tipo):
					_h("AVISO", nombre, "PARTES · pieza «%s» (%s) pide +por_partes y su tipo no tiene partes" % [(pz as Puzle3D.Pieza).id, (pz as Puzle3D.Pieza).tipo])
		if (pz as Puzle3D.Pieza).tipo == "cable":
			for otra in (p.get("hasta", []) as Array):
				var l: String = _letra(texto, otra as Vector2i)
				if l == "~" or l == "#" or l == "":
					_h("ERROR", nombre, "CABLE · «%s»: su otro contacto %s cae en «%s» (tiene que ser suelo seco)" % [(pz as Puzle3D.Pieza).id, otra, l if l != "" else "fuera del mapa"])
		if (pz as Puzle3D.Pieza).tipo == "colgante" and p.has("dosis") and String(p.get("tipo", "cesta")) != "cubo":
			_h("AVISO", nombre, "CUBO · «%s»: dosis= solo vale con tipo=cubo" % (pz as Puzle3D.Pieza).id)
	return _hallazgos.size() - antes


## La letra del plano en una casilla ("" fuera). El plano son las líneas que no empiezan por «;».
func _letra(texto: String, c: Vector2i) -> String:
	var y: int = 0
	for l in texto.split("\n"):
		var fila: String = l.strip_edges(false, true)
		if fila.begins_with(";") or fila == "":
			continue
		if y == c.y:
			return fila.substr(c.x, 1) if c.x >= 0 and c.x < fila.length() else ""
		y += 1
	return ""


## Ciclos simples de un grafo dirigido (cada uno una vez, empezando por su nodo menor).
func _ciclos(grafo: Dictionary) -> Array:
	var res: Array = []
	var vistos: Dictionary = {}
	for inicio in grafo.keys():
		var pila: Array = [[String(inicio), [String(inicio)]]]
		while not pila.is_empty():
			var tope: Array = pila.pop_back()
			var nodo: String = tope[0]
			var camino: Array = tope[1]
			for sig in (grafo.get(nodo, []) as Array):
				var s: String = String(sig)
				if s == String(inicio):
					var orden: Array = camino.duplicate()
					orden.sort()
					var clave: String = ",".join(orden)
					if not vistos.has(clave):
						vistos[clave] = true
						res.append(camino.duplicate())
				elif not camino.has(s) and camino.size() < 12:
					pila.append([s, camino + [s]])
	return res


## RF04: las definiciones de partes del código (cuenco, molino). `extra` deja probar una definición rota en la autoprueba.
func validar_partes(extra: Dictionary = {}) -> void:
	var todas: Dictionary = Reactivo3D.PARTES_POR_TIPO.duplicate()
	todas["molino"] = Molino3D.PARTES
	todas.merge(extra, true)
	for tipo in todas:
		for e in PartesReactivo.errores(todas[tipo] as Array, Reactivo3D.REACCIONES if tipo != "molino" else []):
			_h("ERROR", "partes de «%s»" % tipo, "PARTES · " + e)


func validar_datos() -> void:
	var objetos: Dictionary = {}
	var tablas: Dictionary = {}
	for l in FileAccess.get_file_as_string("res://nucleo/datos/objetos.tsv").split("\n", false).slice(1):
		objetos[l.split("\t")[0].strip_edges()] = true
	for l in FileAccess.get_file_as_string("res://nucleo/datos/botin_tablas.tsv").split("\n", false).slice(1):
		tablas[l.split("\t")[0].strip_edges()] = true
	var filas: PackedStringArray = FileAccess.get_file_as_string("res://nucleo/datos/reactivos_mapa.tsv").split("\n", false)
	var cab: PackedStringArray = filas[0].split("\t")
	var i_botin: int = cab.find("botin")
	for k in range(1, filas.size()):
		var c: PackedStringArray = filas[k].split("\t")
		if c.size() <= i_botin:
			continue
		for trozo in c[i_botin].strip_edges().split(",", false):
			var t: String = trozo.strip_edges()
			if t == "" or t == "-":
				continue
			var kv: PackedStringArray = t.split(":")
			if kv.size() != 2 or not (kv[1].substr(0, 1).is_valid_int() or kv[0] == "tabla") or kv[1].contains("<"):
				continue                                # texto de documentación de la fila (`da=`, «objeto de la planta»…), no un botín que se lea
			if kv[0] == "tabla":
				if kv.size() < 2 or not tablas.has(kv[1]):
					_h("ERROR", "reactivos_mapa.tsv", "SALIDA AUSENTE · %s + %s: la tabla «%s» no existe" % [c[0], c[1], t])
			elif not objetos.has(kv[0]):
				_h("ERROR", "reactivos_mapa.tsv", "SALIDA AUSENTE · %s + %s: el objeto «%s» no existe" % [c[0], c[1], kv[0]])
	var recetas: PackedStringArray = FileAccess.get_file_as_string("res://nucleo/datos/recetas.tsv").split("\n", false)
	var cr: PackedStringArray = recetas[0].split("\t")
	var i_req: int = cr.find("requiere")
	var i_da: int = cr.find("da")
	for k in range(1, recetas.size()):
		var c: PackedStringArray = recetas[k].split("\t")
		if c.size() <= maxi(i_req, i_da):
			continue
		var da: String = c[i_da].split(":")[0].strip_edges()
		for req in c[i_req].split(",", false):
			var nombre_req: String = req.strip_edges().split(">")[0].split(":")[0].strip_edges()
			if da != "" and da != "-" and nombre_req == da:
				_h("AVISO", "recetas.tsv", "VUELTA A SÍ MISMO · la receta «%s» pide y da «%s»" % [c[0], da])
		if da != "" and da != "-" and da != "mejora" and not objetos.has(da):
			_h("ERROR", "recetas.tsv", "SALIDA AUSENTE · la receta «%s» da «%s», que no existe" % [c[0], da])


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var fallo_autoprueba: bool = false
	if args.has("autoprueba"):
		validar_texto("ROTO", ROTO)
		var textos: Array = []
		for h in _hallazgos:
			textos.append(String(h[2]))
		var junto: String = "\n".join(textos)
		var pedidos: Dictionary = {"destino que no existe": "fantasma", "origen que no existe": "nadie", "id repetido": "repetido",
			"ciclo de piezas": "c → d", "ciclo de flags": "flag:vr.x."}
		# (en el montaje roto los dos ciclos son de verdad: dos piezas que se encienden una a otra y dos flags que se ponen una a otra)
		for nombre in pedidos:
			var visto: bool = junto.contains(String(pedidos[nombre]))
			print(("OK    " if visto else "FALLO ") + "autoprueba, montaje roto: detecta " + nombre)
			fallo_autoprueba = fallo_autoprueba or not visto
		_hallazgos.clear()
		validar_partes({"rota": [{"id": "a", "cajas": []}, {"id": "a", "cajas": [[Vector3.ZERO, Vector3(1, 0, 1)]], "cambia": {"vaporiza": "evapora"}}]})
		var n_partes: int = _hallazgos.size()
		print(("OK    " if n_partes == 4 else "FALLO ") + "autoprueba, partes rotas: detecta sus cuatro defectos  (%d)" % n_partes)
		fallo_autoprueba = fallo_autoprueba or n_partes != 4
		_hallazgos.clear()
		validar_texto("CABLE", "..~.\n....\n; pieza cb cable 0 0 hasta=2,0\n; pieza cc colgante 1 1 tipo=cesta dosis=3\n")
		var n_cable: int = _hallazgos.filter(func(h): return String(h[2]).begins_with("CABLE") or String(h[2]).begins_with("CUBO")).size()
		print(("OK    " if n_cable == 2 else "FALLO ") + "autoprueba: detecta el cable sobre agua y el dosis= fuera de un cubo  (%d)" % n_cable)
		for h in _hallazgos:
			print("      ", h[2])
		fallo_autoprueba = fallo_autoprueba or n_cable != 2
		_hallazgos.clear()
		var n_valido: int = validar_texto("VALIDO", VALIDO)
		print(("OK    " if n_valido == 0 else "FALLO ") + "autoprueba, montaje válido: cero hallazgos  (%d)" % n_valido)
		for h in _hallazgos:
			print("      ", h[2])
		fallo_autoprueba = fallo_autoprueba or n_valido != 0
		_hallazgos.clear()
	var mapas: Array = []
	for a in args:
		if a.ends_with(".txt"):
			mapas.append(a)
	if mapas.is_empty():
		for f in DirAccess.get_files_at(MAPAS):
			if f.ends_with(".txt"):
				mapas.append(f)
	mapas.sort()
	for m in mapas:
		validar_texto(String(m), FileAccess.get_file_as_string(MAPAS + "/" + String(m)))
	validar_datos()
	validar_partes()
	var cuenta: Dictionary = {"ERROR": 0, "AVISO": 0, "NOTA": 0}
	var md: String = "# Validación de reactividad\n\n%d mapas · tablas de nucleo/datos\n\n| Gravedad | Dónde | Hallazgo |\n|---|---|---|\n" % mapas.size()
	for h in _hallazgos:
		cuenta[h[0]] = int(cuenta[h[0]]) + 1
		if String(h[0]) != "NOTA":
			print("%s %s: %s" % [h[0], h[1], String(h[2]).substr(0, 260)])
		md += "| %s | %s | %s |\n" % [h[0], h[1], String(h[2]).replace("|", "/")]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(INFORME.get_base_dir()))
	var fa := FileAccess.open(INFORME, FileAccess.WRITE)
	if fa != null:
		fa.store_string(md)
		fa.close()
	print("MAPAS: %d · ERRORES: %d · AVISOS: %d · NOTAS: %d (en el informe)" % [mapas.size(), cuenta["ERROR"], cuenta["AVISO"], cuenta["NOTA"]])
	print("FALLOS: %d" % int(fallo_autoprueba))
	quit(1 if fallo_autoprueba or int(cuenta["ERROR"]) > 0 else 0)
