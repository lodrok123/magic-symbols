extends SceneTree
## 7/12/2026 · Niveles de REVISIÓN de las piezas de Meshy integradas (Pablo: «prepara una revisión tanto para los elementos con peso
## (poleas + cuerdas) y otro para agua con los elementos nuevos integrados. Crea puzzles que utilicen los 10 elementos nuevos»):
##   · PtRevisionAgua (lote revision_agua): Una pila, dos rejas (T) · El agua pasa por encima del fuego (puente, cuenco de fuego) ·
##     La reja que se seca (columna que gotea).
##   · PtRevisionPeso (lote revision_peso; 7/12, Pablo: «pon pesos colgando»): La cesta y las rocas · El cubo que se llena ·
##     El contrapeso (placa o fuego) · La balanza. Pesos colgantes con cuerda por el aire (objetos/peso_colgante_3d.gd).
## Sin --exportar, comprueba el montaje sin escribir niveles.
##   · PtRevisionLaminas (lote revision_laminas): los puzles de las láminas de agua y tierra hechos con lo que ya hay.
##   · PtRevisionLaminas (lote revision_laminas): los puzles de las láminas de agua y tierra hechos con lo que ya hay.
##   godot --headless --path . --script res://herramientas/generar_revision_meshy.gd [-- --exportar] [revision_laminas …]  (sin lotes: todos) [revision_laminas …]  (sin lotes: todos)
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")
const NIVELES: Dictionary = {
	"revision_agua": ["PtRevisionAgua", ["rv_pila_dos_rejas", "rv_acueducto_sobre_fuego", "cb_reja_que_se_seca"]],
	"revision_peso": ["PtRevisionPeso", ["rv_cesta_rocas", "rv_cubo_agua", "rv_contrapeso_placa", "rv_balanza"]],
	# 7/12 · láminas de puzles de agua y tierra de Pablo (arte/conceptos/puzles_agua_tierra_2026-12-07), con piezas que ya existen
	# 8/12: Pablo acepta 1-4; dos placas, veta y mural, descartados (`; validacion rechazado`)
	"revision_laminas": ["PtRevisionLaminas", ["lm_puente_moldeado", "lm_escalones_tierra", "escudo_flechas", "lm_escudo_en_marcha"]],
	# 8/12 · láminas nuevas de agua y tierra de Pablo (output/conceptos_puzles_2026-12-08), tanda 1: agua 8, 10, 12 y tierra 9, 10, con plantillas lm_* nuevas
	# 8/12 (tanda 2, decisión de Pablo): + agua 5 (el puente en llamas), agua 18 (la trampa de vapor) y tierra 4 (la cuña y la compuerta)
	"revision_laminas2": ["PtRevisionLaminas2", ["lm_puente_en_llamas", "lm_cuenco_tras_muro", "lm_ni_una_gota", "lm_camino_basalto", "lm_dragon_pasillo", "lm_trampa_de_vapor", "lm_ola_que_avanza", "lm_cuna_compuerta", "lm_pulso_otro_lado", "lm_camino_que_nace", "lm_muro_que_despeja", "lm_muro_esquina"]],
	# 7/12 · láminas de puzles de fuego del bosque de Pablo (arte/conceptos/puzles_fuego_bosque_2026-12-07), puzles 1-8 con piezas que ya existen
	"revision_fuego_bosque": ["PtFuegoBosque", ["lf_puente_suspendido", "lf_mecha_bifurcada", "choque_termico", "braseros_orden",
		"setas_veneno", "rele_braseros", "gotera_brasero", "lf_jarron_une_llamas"]],
	# 8/12 · puzles 9-12 de las mismas láminas, con piezas nuevas: molino con resina y con vapor, pista de sombras del brasero, puente de barro
	"revision_fuego_bosque2": ["PtFuegoBosque2", ["lf_eje_resina", "lf_molinillo_vapor", "lf_secreto_sombras", "lf_paso_barro"]],
	"revision_fuego_bosque3": ["PtFuegoBosque3", ["rebote_brasero_pared", "lf_tras_el_tabique", "lf_dos_a_la_vez", "lf_peine_zarzas", "lf_orbita_santuario", "buscar_farol_movil", "lf_onda_otro_lado"]],
}


func _initialize() -> void:
	var exportar: bool = OS.get_cmdline_user_args().has("--exportar")
	var fallos: int = 0
	var pedidos: Array = []
	for a in OS.get_cmdline_user_args():
		if NIVELES.has(a): pedidos.append(a)
	for lote in NIVELES.keys():
		if not pedidos.is_empty() and not pedidos.has(lote): continue
		var resultado: Dictionary = Lotes.exportar_lote(lote, {"escribir": exportar})
		if exportar and resultado["ok"]:
			var error: String = _rotular(String(NIVELES[lote][0]), NIVELES[lote][1])
			if error != "":
				resultado["errores"].append(error)
				resultado["ok"] = false
		for nivel in resultado["niveles"]: print(nivel["nombre"], ": ", nivel["estado"], " ", nivel["error"])
		for error in resultado["errores"]: print("FALLO: ", error)
		print(lote, " · ARCHIVOS ESCRITOS: ", (resultado["escritos"] as Array).size())
		fallos += (resultado["errores"] as Array).size()
	print("TOTAL DE FALLOS: ", fallos)
	quit(0 if fallos == 0 else 1)


## Rótulos de Alt + número (como generar_activador_agua_demo.gd): el origen de cada sala sale de la primera pieza exportada.
func _rotular(nombre: String, plantillas: Array) -> String:
	var ruta: String = "res://mundo/datos_nivel/mapas/%s.txt" % nombre
	var texto: String = FileAccess.get_file_as_string(ruta)
	for i in range(plantillas.size()):
		var plantilla: String = FileAccess.get_file_as_string("res://herramientas/generador_mapas/catalogo/%s.txt" % plantillas[i])
		var titulo: String = plantillas[i]
		var m_t: RegExMatch = RegEx.create_from_string("(?m)^; titulo (.+)$").search(plantilla)
		if m_t != null: titulo = m_t.get_string(1).strip_edges()
		# tamaño de la plantilla: sus filas de rejilla (las que no empiezan por «;»)
		var filas: Array = []
		for l in plantilla.split("\n"):
			if l.strip_edges() != "" and not l.begins_with(";"):
				filas.append(l.strip_edges())
		var ancho: int = (filas[0] as String).length() if not filas.is_empty() else 3
		var alto: int = maxi(filas.size(), 1)
		var origen := Vector2i.ZERO
		var encontrado: bool = false
		# 8/12: la columna puede ser un comodín (`$XC`, plantillas con `; estira x`): entonces se toma la mitad del ancho (el rótulo es aproximado).
		for m in RegEx.create_from_string("(?m)^; pieza (\\w+) \\w+ (\\d+|\\$\\w+) (\\d+)").search_all(plantilla):
			var patron := RegEx.create_from_string("(?m)^; pieza cats%d_%s \\w+ (\\d+) (\\d+)" % [i + 1, m.get_string(1)])
			var e: RegExMatch = patron.search(texto)
			if e == null: continue
			var x_pl: int = m.get_string(2).to_int() if m.get_string(2).is_valid_int() else ancho / 2
			origen = Vector2i(e.get_string(1).to_int() - x_pl, e.get_string(2).to_int() - m.get_string(3).to_int())
			encontrado = true
			break
		if not encontrado: return "%s: no se encuentra el anclaje exportado de %s" % [nombre, plantillas[i]]
		var fin := origen + Vector2i(ancho - 1, alto - 1)
		texto += "; zona %d,%d..%d,%d mazmorra_techada mezcla=0.5 nombre=pt_%s rotulo=%d._%s\n" % [origen.x, origen.y, fin.x, fin.y, plantillas[i], i + 1, titulo.replace(" ", "_").replace(",", "")]
	var archivo := FileAccess.open(ruta, FileAccess.WRITE)
	if archivo == null: return "No se puede escribir " + ruta
	archivo.store_string(texto)
	print(nombre, ": SALAS ROTULADAS PARA ALT + NUMERO: ", plantillas.size())
	return ""
