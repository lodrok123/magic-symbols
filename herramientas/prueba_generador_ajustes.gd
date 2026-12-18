extends SceneTree
## PRUEBA: el mapa se genera CON LOS AJUSTES hechos en él (11/12/2026; Pablo: «revisa que se genere con los ajustes que se hacen en los mapas»).
## Sin ventana y sin escribir nada en el proyecto (los lotes reciben el .txt en memoria, `texto_txt`):
##   godot --headless --path . --script res://herramientas/prueba_generador_ajustes.gd
## A · `Generador.llevar_por_sala` (lo usan la herramienta y los lotes): cada clave por sala va a su sala nueva; lo que no tiene pareja, a «sin sitio».
## B · Regenerar un nivel de lote SIN cambiar el lote devuelve el .txt ajustado IDÉNTICO: casillas pintadas, movidos, quitados, nombres de sala, «Reflejar»,
##     tiradas, salas fijas y vacías, y el vestido. Y abrirlo (generar desde el texto) también.
## C · Si el lote cambia la FORMA, lo que va por sala sigue a SU sala (la del mismo sitio), no al número: nombres de sala, «Reflejar», tiradas, fijas, vacías.
##     Antes los lotes dejaban los nombres en el número viejo (caían en otra sala sin avisar).

const Gen = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")
const NOMBRE: String = "PruebaAjustesTmp"
const BASE: Dictionary = {"algoritmo": "salas", "semilla": 7, "v": 2, "puzles": 2, "ancho": 50, "alto": 40, "enemigos": 1.5, "nombre": NOMBRE}

var _fallos: int = 0
var _hechas: int = 0


func _initialize() -> void:
	var t0: int = Time.get_ticks_msec()
	_a_unidad()
	_b_sin_cambios()
	_c_cambia_forma()
	print("%d comprobaciones en %d ms" % [_hechas, Time.get_ticks_msec() - t0])
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _ok(cond: bool, que: String, detalle: String = "") -> void:
	_hechas += 1
	if cond:
		print("OK    " + que)
	else:
		_fallos += 1
		print("FALLO " + que + ("" if detalle == "" else "  · " + detalle))


func _a_unidad() -> void:
	var par: Dictionary = {"tiradas": {"1": 2, "9": 4}, "salas_fijas": {"1": true}, "espejos": {"2": "si"}, "salas_vacias": [2, 9], "titulos_claros": "1=El arroyo;9=Lejos",
		"nombres_salas": {"2": "La guardia", "9": "Perdida"}, "otra": 5}
	var r: Dictionary = Gen.llevar_por_sala(par, {1: "pz_a", 9: "pz_b"}, [{"cofre": "c1", "enemigos": ["pz1", "g3"]}, {"cofre": "c2", "enemigos": ["pz9"]}], {1: 5, 2: 7})
	var p: Dictionary = r["par"]
	_ok(p["tiradas"] == {"5": 2} and p["salas_fijas"] == {"5": true} and p["espejos"] == {"7": "si"} and p["salas_vacias"] == [7], "A · tiradas, fijas, «Reflejar» y vacías van a la sala nueva", str(p))
	_ok(String(p["titulos_claros"]) == "5=El arroyo" and p["nombres_salas"] == {"7": "La guardia"}, "A · títulos de claro y nombres de sala también", "%s · %s" % [p["titulos_claros"], str(p["nombres_salas"])])
	_ok(r["puzles"] == {5: "pz_a"} and r["apariciones"] == [{"cofre": "c1", "enemigos": ["pz5", "g3"]}], "A · puzles a mano y «aparece al resolver el puzle de la sala»", str([r["puzles"], r["apariciones"]]))
	var tipos: Array = (r["sin"] as Array).map(func(h: Dictionary) -> String: return String(h["tipo"]))
	tipos.sort()
	_ok(tipos == ["aparicion", "nombre", "puzle", "tirada", "titulo", "vacia"], "A · lo de la sala 9 (sin pareja) va a «sin sitio», uno por retoque", str(tipos))
	_ok(int(p["otra"]) == 5 and not par["tiradas"].has("5"), "A · no toca las demás claves ni el diccionario que recibe")


## El mapa base con ajustes de todas las clases, como los guardaría la herramienta.
func _ajustado() -> Dictionary:
	var m0: Dictionary = Gen.new().generar(BASE.duplicate(true))
	var salas: Array = (m0["salas"] as Array).filter(func(s: Dictionary) -> bool: return String(s.get("rol", "")) == "")
	var s1: int = int(salas[0]["id"])
	var s2: int = int(salas[1]["id"])
	var s3: int = int(salas[2]["id"])
	var par: Dictionary = BASE.duplicate(true)
	par["nombres_salas"] = {str(s1): "La del ajuste"}
	par["espejos"] = {str(s2): "si"}
	par["tiradas"] = {str(s3): 3}
	par["salas_fijas"] = {str(s2): true}
	var enemigo: Dictionary = {}
	for o in m0["objetos"]:
		if ["guerrero", "arquero"].has(String(o["tipo"])):
			enemigo = o
			break
	if not enemigo.is_empty():
		par["quitados"] = ["%d,%d:%s" % [(enemigo["c"] as Vector2i).x, (enemigo["c"] as Vector2i).y, String(enemigo["tipo"])]]
	# Una casilla de suelo pintada como losa, en una sala que no sea la del enemigo quitado.
	var ret: Dictionary = {}
	var r3: Rect2i = salas[2]["rect"]
	ret[r3.position + Vector2i(1, 1)] = "R"
	return {"par": par, "retoques": ret, "salas": [s1, s2, s3]}


func _b_sin_cambios() -> void:
	var aj: Dictionary = _ajustado()
	var m1: Dictionary = Gen.new().generar(aj["par"].duplicate(true), aj["retoques"])
	var t1: String = Exportador.texto_mapa(m1)
	_ok((m1.get("huerfanos", []) as Array).is_empty(), "B · el mapa ajustado sale sin huérfanos", str(m1.get("huerfanos", [])))
	var m_abrir: Dictionary = Exportador.generar_desde_texto(t1)
	_ok(Exportador._sin_fecha(Exportador.texto_mapa(m_abrir)) == Exportador._sin_fecha(t1), "B · abrir el .txt ajustado (generar desde el texto) da el mismo mapa")
	var entrada: Dictionary = {"nombre": NOMBRE, "parametros": BASE.duplicate(true)}
	var inf: Dictionary = Lotes.construir(entrada, {"lote": "prueba_ajustes", "comun": {}}, {"texto_txt": t1, "texto_escena": ""})
	_ok(String(inf["estado"]) != "error", "B · el lote construye el nivel", String(inf["error"]))
	var igual: bool = Exportador._sin_fecha(String(inf["texto"])) == Exportador._sin_fecha(t1)
	_ok(igual, "B · regenerar con el lote SIN cambios devuelve el .txt ajustado idéntico", str(inf.get("resumen", [])))
	var pl: Dictionary = Exportador.parametros_de(String(inf["texto"]))
	for k in ["nombres_salas", "espejos", "tiradas", "salas_fijas", "quitados"]:
		_ok(pl.has(k) and var_to_str(pl[k]) == var_to_str(Exportador.parametros_de(t1)[k]), "B · «%s» sigue en el .txt regenerado" % k)
	_ok(Exportador.retoques_de(String(inf["texto"])).size() == 1, "B · la casilla pintada sigue")


func _c_cambia_forma() -> void:
	var aj: Dictionary = _ajustado()
	var m1: Dictionary = Gen.new().generar(aj["par"].duplicate(true), aj["retoques"])
	var t1: String = Exportador.texto_mapa(m1)
	var rect_de: Dictionary = {}
	for s in m1["salas"]:
		rect_de[int(s["id"])] = s["rect"]
	# El lote cambia un parámetro de forma (más callejones podados: las salas se quedan, el laberinto cambia y los ids pueden cambiar de orden).
	var cambios: Array = [{"ancho": 52}, {"callejones": 40}, {"semilla": 8}]
	var probados: int = 0
	for cambio in cambios:
		var par_lote: Dictionary = BASE.duplicate(true)
		par_lote.merge(cambio, true)
		var inf: Dictionary = Lotes.construir({"nombre": NOMBRE, "parametros": par_lote}, {"lote": "prueba_ajustes", "comun": {}}, {"texto_txt": t1, "texto_escena": ""})
		if String(inf["estado"]) == "error" or (inf["mapa"] as Dictionary).is_empty():
			_ok(false, "C · el lote construye el nivel con %s" % str(cambio), String(inf["error"]))
			continue
		var m2: Dictionary = inf["mapa"]
		var pares: Dictionary = Gen.reanclar(m1["salas"], m2["salas"])["pares"]
		var par2: Dictionary = Exportador.parametros_de(String(inf["texto"]))
		var huerf: Array = inf["huerfanos"]
		var bien: bool = true
		var dicho: PackedStringArray = PackedStringArray()
		for par_k in [["nombres_salas", 0], ["espejos", 1], ["salas_fijas", 1], ["tiradas", 2]]:
			var viejo: int = int(aj["salas"][par_k[1]])
			var d: Dictionary = par2.get(String(par_k[0]), {})
			if pares.has(viejo):
				var esta: bool = d.has(str(int(pares[viejo])))
				var sobra: bool = d.has(str(viejo)) and int(pares[viejo]) != viejo
				bien = bien and esta and not sobra
				dicho.append("%s %d→%d %s" % [String(par_k[0]), viejo, int(pares[viejo]), "bien" if esta and not sobra else "MAL " + str(d)])
			else:
				var al_huerf: bool = huerf.any(func(h: Dictionary) -> bool: return String(h.get("clave", "")) == str(viejo))
				bien = bien and not d.has(str(viejo)) and al_huerf
				dicho.append("%s %d sin pareja %s" % [String(par_k[0]), viejo, "→ huérfano" if al_huerf else "MAL"])
		var se_movio: bool = pares.keys().any(func(k: int) -> bool: return int(pares[k]) != k)
		probados += 1 if se_movio else 0
		_ok(bien, "C · con %s en el lote, lo de cada sala sigue a su sala%s" % [str(cambio), " (los ids cambian)" if se_movio else ""], " · ".join(dicho))
	_ok(probados > 0, "C · al menos un cambio de forma renumera las salas (si no, C no demostraría nada)")
