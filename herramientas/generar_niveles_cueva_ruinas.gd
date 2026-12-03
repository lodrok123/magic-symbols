extends "res://herramientas/escenario_base.gd"
## LOS NIVELES DE REVISIÓN DE ASSETS DE LAS RUINAS Y LA CUEVA (27/11/2026). Pablo: «quiero que montes niveles de prueba para la cueva y las ruinas; la idea es revisar que todos los assets se
## corresponden con el proyecto. Diseña puzles para ellos: ruinas con assets tipo pulsadores / trampas, y cueva con puzles para agua y tierra».
## 3/12 (fase 4 del generador): la tabla NIVELES que había aquí es ahora DATOS, herramientas/generador_mapas/lotes/cueva_ruinas.json, y este script es un envoltorio
## fino de `Lotes.exportar_lote("cueva_ruinas")` (herramientas/generador_mapas/lotes.gd: la colocación de muestrarios, puzles y enemigos extra es `_colocar_salas`).
## Los retoques hechos en el generador se conservan al volver a lanzarlo (ver la cabecera de lotes.gd); los niveles iguales no se reescriben.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/generar_niveles_cueva_ruinas.gd [-- nivel=CuevaPrueba] [-- sin_cargar] [-- recolocar] [-- buscar]
## Ojo con el TAMAÑO: los mapas «ruinas» grandes consumen muchísima memoria al CARGAR la escena (8-9 GB de pico a 76 × 66): con `sin_cargar` solo se genera el texto.
## Lo comprueba también `prueba_niveles_cueva_ruinas.gd`.

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")
const LOTE: String = "cueva_ruinas"
## Avisos del generador que se aceptan en estos niveles (en el lote: `colocar.avisos_ok`): con «pagina» salen pasillos de 1 × 5 que cuentan como «sala».
const AVISOS_CAMARA: Array = ["la cámara tendrá que acercarse al máximo"]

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
		_inventariar(nombre, inf["mapa"])
		if _cargar:
			await _comprobar_escena(nombre)
	print("---- INVENTARIO ----")
	for l in _inventario:
		print(l)


# --- Inventario (para los documentos) ---

func _inventariar(nombre: String, m: Dictionary) -> void:
	var cat: Dictionary = Catalogo.todos()
	var st: Dictionary = m["stats"]
	var asign: Dictionary = m.get("puzles_mano", {})
	var salas: Dictionary = {}
	for s in m["salas"]:
		salas[int(s["id"])] = s
	var cuenta: Dictionary = {}
	for o in m["objetos"]:
		cuenta[String(o["tipo"])] = int(cuenta.get(String(o["tipo"]), 0)) + 1
	_inventario.append("## %s · %d × %d · semilla %d · %d salas · %d enemigos · %d cofres · %d jarrones" % [nombre, int(m["ancho"]), int(m["alto"]), int(m["parametros"]["semilla"]),
		(m["salas"] as Array).size(), int(st["enemigos"]), int(st["cofres"]), int(st["jarrones"])])
	var ids: Array = asign.keys().filter(func(k: Variant) -> bool: return salas.has(int(k)) and cat.has(String(asign[k])))
	ids.sort_custom(func(a, b) -> bool: return int(salas[a]["dist"]) < int(salas[b]["dist"]))
	for sid in ids:
		var e: Dictionary = cat[String(asign[sid])]
		var nec: String = Catalogo.necesita_dicho(e)
		_inventario.append("  sala %d (%s) · %s (`%s`) · %s · %s" % [int(sid), str(salas[sid]["rect"]), String(e["titulo"]), String(asign[sid]), nec if nec != "" else "empujar/andar", String(e["validacion"])])
	for s in m["salas"]:
		_inventario.append("  sala %d rol=%s rect=%s dist=%s enemigos=%d" % [int(s["id"]), String(s["rol"]), str(s["rect"]), str(s.get("dist", -1)), int(s["enemigos"])])
	_inventario.append("  objetos: " + str(cuenta))
	_inventario.append("  avisos: " + str(m["avisos"]))


# --- Comprobaciones al cargar la escena ---

func _comprobar_escena(nombre: String) -> void:
	var ruta: String = Exportador.ruta_escena(nombre)
	await cargar(ruta, false)
	if maqueta == null:
		return
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("%s: Puzle3D sin avisos" % nombre, pz != null and pz.avisos.is_empty(), str(pz.avisos.slice(0, 5)) if pz != null else "sin Puzle3D")
	maqueta.get_parent().remove_child(maqueta)
	maqueta.queue_free()
	maqueta = null
	await avanzar(5)
