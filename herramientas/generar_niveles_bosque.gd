extends "res://herramientas/escenario_base.gd"
## LOS NIVELES DE BOSQUE DE LA SECCIÓN JUGABLE (26/11/2026). Pablo: «hacer al menos 3 niveles medio grandes de bosque para las siguientes escenas: 01, 02 y
## cabaña del guardabosques, con el objetivo de preparar una sección jugable… el flujo será primero generar una aproximación con el generador y retocar a mano».
## 3/12 (fase 4 del generador, «una sola fuente de verdad»): la tabla NIVELES que había aquí es ahora un archivo de DATOS,
## herramientas/generador_mapas/lotes/bosque.json (parámetros, semilla, receta de colocación y la colocación ya hecha), y este script es un envoltorio fino de
## `Lotes.exportar_lote("bosque")` (herramientas/generador_mapas/lotes.gd). Lo que cambia: si el .txt de un nivel se retocó en el generador, los retoques
## SE CONSERVAN (los parámetros del lote mandan; lo que deja de encajar sale en el informe como huérfano); los niveles iguales no se reescriben; la copia de lo
## anterior va a output/copias_niveles/<fecha>/. Después carga cada escena y comprueba lo básico, e imprime el inventario de cada nivel para el documento.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/generar_niveles_bosque.gd [-- nivel=BosqueGen02] [-- sin_cargar] [-- recolocar] [-- buscar]
##   · `nivel=<Nombre>`: solo ese nivel.  · `sin_cargar`: no monta las escenas.  · `recolocar`: vuelve a colocar los puzles con la receta (manda el lote sobre los
##     puzles retocados).  · `buscar`: además busca semilla desde `semilla_ini`. Con los dos, la colocación nueva se guarda en el lote.
## Los enlaces entre niveles (Niveles.ESCENAS: BosqueGen01 → BosqueGen02 → BosqueCabana) son filas de nucleo/niveles.gd.

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")
const LOTE: String = "bosque"
const SEMILLAS_MAX: int = 60            ## (lo usa sonda_bosques_demo.gd; en el lote es `colocar.semillas_max`)

var _solo: String = ""
var _cargar: bool = true
var _inventario: Array = []


func _escenario() -> void:
	var opciones: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nivel="):
			_solo = a.substr(6)
		elif a == "sin_cargar":
			_cargar = false
		elif a == "buscar" or a == "recolocar":
			opciones[a] = true
	opciones["solo"] = _solo
	var r: Dictionary = Lotes.exportar_lote(LOTE, opciones)
	for e in r["errores"]:
		_ok("lote %s" % LOTE, false, String(e))
	for inf in r["niveles"]:
		var nombre: String = String(inf["nombre"])
		_ok("%s: se construye y exporta (%s)" % [nombre, String(inf["estado"])], String(inf["estado"]) != "error" and String(inf["estado"]) != "a_mano", String(inf["error"]))
		for l in inf["resumen"]:
			print("  %s · %s" % [nombre, String(l)])
		for h in inf["huerfanos"]:
			_aviso("%s: huérfano %s %s" % [nombre, String(h.get("tipo", "")), String(h.get("clave", ""))], String(h.get("motivo", "")))
		if (inf["mapa"] as Dictionary).is_empty():
			continue
		_inventariar(inf, inf["mapa"])
		if _cargar:
			await _comprobar_escena(nombre, inf["mapa"])
	print("---- INVENTARIO ----")
	for l in _inventario:
		print(l)


# --- Lo que usa sonda_bosques_demo.gd (que extiende este script): los parámetros de partida del lote y su colocador ---

func _parametros(cfg: Dictionary, semilla: int) -> Dictionary:
	var par: Dictionary = Generador.parametros_defecto()
	par.merge(Exportador._tipar(Lotes.leer_lote(LOTE).get("comun", {})), true)
	par.merge(cfg["params"] as Dictionary, true)
	par["nombre"] = String(cfg["nombre"])
	par["semilla"] = semilla
	return par


## [sala → puzle, mapa] o [] (el `_colocar` de antes; el código está en `Lotes._colocar_claros`).
func _colocar(par: Dictionary, cfg: Dictionary, motivos: PackedStringArray) -> Array:
	var c: Dictionary = Lotes._colocar_claros(par, {"puzles": cfg["puzles"], "cofre": cfg.get("cofre", "comun"), "avisos_ok": cfg.get("avisos_ok", [])}, motivos)
	return [] if c.is_empty() else [c["puzles_mano"], c["mapa"]]


# --- Inventario (para docs/NIVELES_BOSQUE_2026-11-26.md) ---

func _inventariar(inf: Dictionary, m: Dictionary) -> void:
	var cat: Dictionary = Catalogo.todos()
	var st: Dictionary = m["stats"]
	var asign: Dictionary = m.get("puzles_mano", {})
	var salas: Dictionary = {}
	for s in m["salas"]:
		salas[int(s["id"])] = s
	var cuenta: Dictionary = {}
	for o in m["objetos"]:
		cuenta[String(o["tipo"])] = int(cuenta.get(String(o["tipo"]), 0)) + 1
	_inventario.append("## %s · %d × %d · semilla %d · %d claros · %d enemigos · %d cofres · %d jarrones" % [String(inf["nombre"]), int(m["ancho"]), int(m["alto"]), int(m["parametros"]["semilla"]),
		(m["salas"] as Array).size(), int(st["enemigos"]), int(st["cofres"]), int(st["jarrones"])])
	var ts: Dictionary = st.get("tipos_sala", {})
	if not ts.is_empty():                  # 30/11: cuántas salas de cada tipo lleva el mapa
		_inventario.append("  salas por tipo: %d de puzle · %d de combate · %d campamentos · %d de jefe" % [int(ts["puzle"]), int(ts["combate"]), int(ts["campamento"]), int(ts["jefe"])])
	var ids: Array = asign.keys().filter(func(k: Variant) -> bool: return salas.has(int(k)) and cat.has(String(asign[k])))
	ids.sort_custom(func(a, b) -> bool: return int(salas[a]["dist"]) < int(salas[b]["dist"]))
	for sid in ids:
		var e: Dictionary = cat[String(asign[sid])]
		var nec: String = Catalogo.necesita_dicho(e)
		_inventario.append("  claro %d (%s) · %s%s (`%s`) · %s · %s" % [int(sid), str(salas[sid]["rect"]), "⚔ " if Catalogo.es_combate(e) else "", String(e["titulo"]), String(asign[sid]), nec if nec != "" else "empujar", String(e["validacion"])])
	for s in m["salas"]:
		_inventario.append("  sala %d rol=%s rect=%s dist=%s enemigos=%d" % [int(s["id"]), String(s["rol"]), str(s["rect"]), str(s.get("dist", -1)), int(s["enemigos"])])
	_inventario.append("  objetos: " + str(cuenta))
	_inventario.append("  avisos: " + str(m["avisos"]))
	if not (m["cabana"] as Dictionary).is_empty():
		_inventario.append("  cabaña: " + str(m["cabana"]))


# --- Comprobaciones al cargar la escena ---

func _comprobar_escena(nombre: String, m: Dictionary) -> void:
	var ruta: String = Exportador.ruta_escena(nombre)
	await cargar(ruta, false)
	if maqueta == null:
		return
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("%s: Puzle3D sin avisos" % nombre, pz != null and pz.avisos.is_empty(), str(pz.avisos.slice(0, 5)) if pz != null else "sin Puzle3D")
	var avisos_maqueta: Array = maqueta.get("_avisos") if maqueta.get("_avisos") != null else []
	_ok("%s: la maqueta no da avisos de piezas" % nombre, avisos_maqueta.is_empty(), str(avisos_maqueta.slice(0, 6)))
	if not (m["cabana"] as Dictionary).is_empty():
		var gc: Node = maqueta.get_node_or_null("GuardabosquesCabana")
		_ok("%s: el nodo de la guardabosques está" % nombre, gc != null)
	maqueta.get_parent().remove_child(maqueta)
	maqueta.queue_free()
	maqueta = null
	await avanzar(5)
