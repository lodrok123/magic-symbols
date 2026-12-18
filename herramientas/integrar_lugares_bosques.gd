extends SceneTree
## 12/12/2026 · LOS LUGARES ÚNICOS, EN LOS DOS BOSQUES DE LA RUTA (decisión de Pablo del 12/12, DIARIO: reparto entre BosqueProto01 y BosqueProto02).
## Cambia la línea `; puzles` de cada bosque para poner sus lugares y lo vuelve a generar con sus mismos parámetros, semilla y retoques.
##   godot --headless --path . --script res://herramientas/integrar_lugares_bosques.gd                  ENSAYO: genera, comprueba y dice qué cambiaría (no escribe)
##   godot --headless --path . --script res://herramientas/integrar_lugares_bosques.gd -- exportar      escribe el mapa y la escena (el exportador deja copia del mapa anterior)
## CRITERIO DE CLAROS (para no quitar ningún puzle aceptado): la llegada y la salida, en sus claros (0 y 1); los demás lugares, primero en claros libres y
## después en el de un puzle RECHAZADO o PENDIENTE de validar que se le parezca. Los puzles aceptados no se tocan.
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")

## nivel → {sala: lugar}. Entre paréntesis, lo que había en ese claro.
const REPARTO: Dictionary = {
	"BosqueProto01": {
		0: "lugar_boca_tuneles",            # claro de inicio (llegada desde la cueva, por el norte)
		6: "lugar_laxe_laberinto",          # (rebote_brasero_pared, pendiente: la laxe es ese mismo puzle con otra forma, y da el Rebote)
		5: "lugar_fuente_peto",             # (piedra_pista, RECHAZADO) a media ruta
		14: "lugar_raiz_sangra",            # claro libre, el rincón más lejano: desvío con premio (fragmento de savia)
		3: "lugar_cortin",                  # claro libre
	},
	"BosqueProto02": {
		7: "lugar_apostadero_biosbardo",    # claro libre, cerca de la entrada: la nota que abre el portón
		10: "lugar_foxo_lobo",              # (roca_tapa_chorro, pendiente) combate con premio a media ruta
		2: "lugar_muino_ribera",            # (pista_dos_piedras) 13/12: del claro 4 al 2: cerrado por detrás, en el 4 cortaba el paso
		1: "lugar_porton_leno",             # claro de la salida a Monte Sumicio (norte)
		# El campamento y el jefe, FIJADOS donde estaban: el jefe elige «la sala grande más lejana» después de estampar, y con el río del muíño de por medio
		# las distancias cambian y los dos se intercambiaban de claro.
		5: "campamento",
		14: "jefe_elemental",
	},
	# Decisión de Pablo (12/12): la cabaña es una sala única del bosque del Guardabosques. Va en el claro donde estaba la provisional (`cabana`, que se apaga).
	"BosqueCabana": {
		8: "lugar_cabana_guardabosques",
	},
}
## nivel → parámetros del generador que cambian.
const PARAMETROS: Dictionary = {
	"BosqueCabana": {"cabana": ""},
}


func _initialize() -> void:
	var exportar: bool = OS.get_cmdline_user_args().has("exportar")
	var fallos: int = 0
	for nivel in REPARTO:
		var texto: String = FileAccess.get_file_as_string(Exportador.ruta_mapa(nivel))
		var lugares: Dictionary = REPARTO[nivel]
		var salida: PackedStringArray = []
		var quitados: Array = []
		for linea in texto.split("\n"):
			var l: String = String(linea)
			if l.begins_with("; generador ") and PARAMETROS.has(nivel):
				var pg: Variant = JSON.parse_string(l.substr(12))
				if pg is Dictionary:
					for k in PARAMETROS[nivel]:
						if pg.get(k) != PARAMETROS[nivel][k]:
							quitados.append("%s=%s" % [String(k), str(pg.get(k))])
						pg[k] = PARAMETROS[nivel][k]
					l = "; generador " + JSON.stringify(pg)
			elif l.begins_with("; puzles "):
				var pares: Dictionary = {}
				for par in l.substr(9).split(" ", false):
					var kv: PackedStringArray = String(par).split(">")
					if kv.size() == 2:
						pares[kv[0].to_int()] = kv[1]
				for s in lugares:
					if pares.has(int(s)) and String(pares[int(s)]) != String(lugares[s]):
						quitados.append("%d: %s" % [int(s), String(pares[int(s)])])
					pares[int(s)] = String(lugares[s])
				var claves: Array = pares.keys()
				claves.sort()
				var trozos: PackedStringArray = []
				for k in claves:
					trozos.append("%d>%s" % [int(k), String(pares[k])])
				l = "; puzles " + " ".join(trozos)
			elif l.begins_with("; apariciones "):
				# Un cofre añadido que aparecía al resolver el puzle de un claro que ahora es un lugar se queda sin su condición (el lugar no tiene «hecho»).
				var quedan: PackedStringArray = []
				for ap in l.substr(14).split(" ", false):
					var de: String = String(ap).get_slice("<", 1)
					if de.begins_with("pz") and lugares.has(de.substr(2).to_int()):
						quitados.append("aparición %s" % String(ap))
					else:
						quedan.append(String(ap))
				l = "; apariciones " + " ".join(quedan) if not quedan.is_empty() else ""
			salida.append(l)
		var m: Dictionary = Exportador.generar_desde_texto("\n".join(salida))
		var puestos: Dictionary = m.get("puzles", {})
		print("==== %s (cede: %s)" % [nivel, ", ".join(PackedStringArray(quitados)) if not quitados.is_empty() else "nada"])
		for s in lugares:
			var ok: bool = String(puestos.get(s, puestos.get(str(s), ""))) == String(lugares[s])
			print("%s sala %d: %s" % ["OK   " if ok else "FALLO", int(s), String(lugares[s])])
			fallos += 0 if ok else 1
		for a in m.get("avisos", []):
			print("aviso: ", String(a).left(300))
		for e in m.get("errores", []):
			print("ERROR del mapa: ", String(e).left(300))
			fallos += 1
		for h in m.get("huerfanos", []):
			print("huérfano: ", str(h).left(300))
		for l2 in m["lineas"]:
			if String(l2).contains(" entrada ") or String(l2).contains(" salida "):
				print("   ", String(l2).left(120))
		if exportar and fallos == 0:
			print("exportado: ", str(Exportador.exportar(m, true)).left(400))
	print("FALLOS: %d%s" % [fallos, "" if exportar else "   (ensayo: no se ha escrito nada; con `-- exportar` se escribe)"])
	quit(1 if fallos > 0 else 0)
