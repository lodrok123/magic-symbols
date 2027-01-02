extends SceneTree
## PRUEBA DE LOS VECINOS POR PIEZAS (1/1/2027, encargo de Pablo: «un sistema que nos permita crear varios personajes juntando las piezas»):
## `jugador/vecinos.gd`, `nucleo/datos/vecinos.json`, `Pj3D.tenir_prenda` y el tinte del shader de juguete. Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_vecinos.gd
## (1) el json: sin errores; cada pieza con modelo tiene su prenda y su .glb; las pendientes se listan y no se sortean.
## (2) la ficha: la misma semilla da lo mismo; una pieza por ranura y en su ranura; solo piezas y colores de la receta; semillas distintas, gente distinta.
## (3) las reglas: una capucha tapa el tocado; el cuerpo en espera no se sortea pero se puede pedir, y pedirlo no cambia el resto de la ficha.
## (4) montar: el personaje lleva puestas las prendas de la ficha y solo esas, teñidas las que tocan y no las demás; la jugadora no lleva tinte.
## (5) los vecinos con nombre: lo fijado a mano manda sobre el sorteo.
## (6) los errores: un nombre mal escrito en el json se detecta.
## (7) una prenda por cuerpo: la misma pieza se pone con un modelo en ella y otro en él, y quien no tiene el suyo no la lleva.
## (8) las cabezas de recambio: se sortean sin cambiar la ropa de nadie, nunca bajo un sombrero o una capucha, apagan la cabeza del cuerpo y
##     cambian de pelo y de piel con él.

const N: int = 300

var _fallos: int = 0


func _initialize() -> void:
	await _probar()
	print("FALLOS: %d" % _fallos)
	quit(0 if _fallos == 0 else 1)


## Lo que mide de frente a espalda el tronco de una malla de cuerpo a la altura de la barriga (0,94 a 1,00), sin brazos ni manos (|x| < 0,12).
func _fondo_del_tronco(m: Mesh) -> float:
	var delante: float = -10.0
	var detras: float = 10.0
	for s in m.get_surface_count():
		for p in (m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			if p.y > 0.94 and p.y < 1.00 and absf(p.x) < 0.12:
				delante = maxf(delante, p.z)
				detras = minf(detras, p.z)
	return delante - detras


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	if not bien:
		_fallos += 1
	print(("OK    " if bien else "FALLO ") + nombre + ("  " + info if info != "" else ""))


## Los ShaderMaterial de juguete de una prenda puesta y cuántos llevan el tinte encendido.
func _tenidos(pj: Pj3D, prenda: String) -> Vector2i:
	var suyos: Array = (pj.get("_juguete_de_prenda") as Dictionary).get(prenda, [])
	var n: int = 0
	for m in suyos:
		var v: Variant = (m as ShaderMaterial).get_shader_parameter("tenir")
		if v != null and float(v) > 0.0:
			n += 1
	return Vector2i(suyos.size(), n)


func _probar() -> void:
	Estado.nuevo()
	Flags.nuevo()
	Vecinos.recargar()

	# 1 · el json
	_ok("1 vecinos.json se lee y no tiene errores", Vecinos.errores().is_empty(), str(Vecinos.errores()))
	_ok("1 hay ranuras, piezas, oficios y vecinos", Vecinos.ranuras().size() >= 3 and Vecinos.piezas().size() >= 8 and Vecinos.oficios().size() >= 3
		and Vecinos.vecinos().size() >= 1, "%d ranuras, %d piezas, %d oficios, %d vecinos" % [Vecinos.ranuras().size(), Vecinos.piezas().size(),
		Vecinos.oficios().size(), Vecinos.vecinos().size()])
	var con_modelo: int = 0
	var malas: Array = []
	for id in Vecinos.piezas():
		if Vecinos.pendientes().has(id):
			if Vecinos.disponible(String(id)):
				malas.append("%s está pendiente y disponible a la vez" % id)
			continue
		con_modelo += 1
		if not Vecinos.disponible(String(id)):
			malas.append("%s no está disponible" % id)
		if (Vecinos.pieza(String(id)).get("telas", {}) as Dictionary).is_empty():
			malas.append("%s no tiene ninguna tela que teñir" % id)
	_ok("1 cada pieza con modelo está disponible y tiene al menos una tela; las pendientes no lo están", malas.is_empty() and con_modelo >= 8,
		"%d con modelo, %d pendientes %s" % [con_modelo, Vecinos.pendientes().size(), str(malas)])
	_ok("1 la lista de lo que falta dice qué le falta a cada oficio", Vecinos.faltan_en("calderero").has("turbante")
		and Vecinos.faltan_en("calderero").has("chaleco_bordado") and Vecinos.faltan_en("estudiante").is_empty(),
		"calderero %s, estudiante %s" % [Vecinos.faltan_en("calderero"), Vecinos.faltan_en("estudiante")])
	# estudiante: 2 túnicas × 3 abrigos = 6 atuendos, cada uno con 2 colores de pantalón × 2 de túnica × 2 de abrigo = 8.
	_ok("1 atuendos posibles de estudiante: 48 (contado a mano)", Vecinos.atuendos_posibles("estudiante") == 48, str(Vecinos.atuendos_posibles("estudiante")))

	# 2 · la ficha
	var a: Dictionary = Vecinos.ficha("hilandera", 7)
	var b: Dictionary = Vecinos.ficha("hilandera", 7)
	_ok("2 la misma semilla da la misma ficha", not a.is_empty() and Vecinos.texto(a) == Vecinos.texto(b) and a["piezas"] == b["piezas"] and a["colores"] == b["colores"],
		Vecinos.texto(a))
	_ok("2 un oficio que no existe no da ficha", Vecinos.ficha("astronauta", 1).is_empty() and Vecinos.montar({}) == null)
	var fuera: Array = []
	var distintas: Dictionary = {}
	var atuendos: Dictionary = {}
	var usadas: Dictionary = {}
	for o in Vecinos.oficios():
		var receta: Dictionary = Vecinos.oficio(String(o))
		for i in N:
			var f: Dictionary = Vecinos.ficha(String(o), i)
			distintas[Vecinos.texto(f)] = true
			atuendos["%s %s %s" % [o, f["piezas"], f["colores"]]] = true
			if Vecinos.CUERPOS_EN_ESPERA.has(f["cuerpo"]):
				fuera.append("%s %d: cuerpo en espera %s" % [o, i, f["cuerpo"]])
			for r in (f["piezas"] as Dictionary):
				var p: String = String(f["piezas"][r])
				usadas[p] = true
				if not (receta["piezas"].get(r, {}) as Dictionary).has(p):
					fuera.append("%s %d: %s no está en su receta de %s" % [o, i, p, r])
				if String(Vecinos.pieza(p).get("ranura", "")) != String(r):
					fuera.append("%s %d: %s puesta en %s" % [o, i, p, r])
				if not Vecinos.disponible(p):
					fuera.append("%s %d: lleva %s, que no tiene modelo" % [o, i, p])
			for clave in (f["colores"] as Dictionary):
				if not (f["piezas"] as Dictionary).values().has(String(clave).get_slice(".", 0)):
					fuera.append("%s %d: color para %s, que no lleva" % [o, i, clave])
				if not (receta.get("colores", {}).get(clave, {}) as Dictionary).has(f["colores"][clave]):
					fuera.append("%s %d: %s en «%s», que su receta no admite" % [o, i, clave, f["colores"][clave]])
			for r in (f["piezas"] as Dictionary):
				for t in (Vecinos.pieza(String(f["piezas"][r])).get("tapa", []) as Array):
					if (f["piezas"] as Dictionary).has(t):
						fuera.append("%s %d: lleva %s bajo %s, que la tapa" % [o, i, f["piezas"][t], f["piezas"][r]])
	_ok("2 en %d por oficio: solo piezas de su receta, en su ranura y con modelo; solo colores que la receta admite" % N, fuera.is_empty(), str(fuera.slice(0, 4)))
	_ok("2 casi todos son personas distintas", distintas.size() > int(N * Vecinos.oficios().size() * 0.97), "%d de %d" % [distintas.size(), N * Vecinos.oficios().size()])
	_ok("2 salen muchos atuendos distintos (más de 150)", atuendos.size() > 150, str(atuendos.size()))
	var sin_usar: Array = []
	for id in Vecinos.piezas():
		if Vecinos.disponible(String(id)) and not usadas.has(id):
			sin_usar.append(id)
	_ok("2 toda pieza con modelo la lleva alguien", sin_usar.is_empty(), str(sin_usar))

	# 3 · las reglas
	# El turbante no tiene modelo: para probar que una capucha tapa el tocado se le presta en memoria la prenda de otra pieza.
	var datos: Dictionary = Vecinos.datos()
	datos["piezas"]["turbante"] = {"ranura": "tocado", "prenda": "capucha_verde_int", "telas": {}}
	datos["oficios"]["estudiante"]["piezas"]["tocado"] = {"turbante": 1}
	var con_capucha: int = 0
	var tapados_mal: int = 0
	for i in 60:
		var f: Dictionary = Vecinos.ficha("estudiante", i)
		if String(f["piezas"].get("abrigo", "")) != "":
			con_capucha += 1
			if (f["piezas"] as Dictionary).has("tocado"):
				tapados_mal += 1
	_ok("3 quien lleva capucha no lleva tocado (60 estudiantes, todos con capucha)", con_capucha == 60 and tapados_mal == 0, "%d con capucha, %d con tocado debajo" % [con_capucha, tapados_mal])
	datos["oficios"]["calderero"]["piezas"]["tocado"] = {"turbante": 1}
	var f_t: Dictionary = Vecinos.ficha("calderero", 1)
	_ok("3 y quien no lleva capucha sí lo lleva", String(f_t["piezas"].get("tocado", "")) == "turbante", str(f_t["piezas"]))
	Vecinos.recargar()
	# El cuerpo se puede pedir a mano: sale ese cuerpo, y todas sus piezas tienen prenda para él (una pieza solo de ella no le cae a él).
	var pedida: Dictionary = Vecinos.ficha("viajera", 5, "varon")
	var todas_suyas: bool = true
	for r3 in (pedida["piezas"] as Dictionary):
		todas_suyas = todas_suyas and Vecinos.prenda_de(String(pedida["piezas"][r3]), "varon") != ""
	_ok("3 el cuerpo se puede pedir a mano, y sale vestido con prendas de ese cuerpo", pedida["cuerpo"] == "varon" and Vecinos.ficha("viajera", 5, "mujer")["cuerpo"] == "mujer"
		and todas_suyas and not (pedida["piezas"] as Dictionary).is_empty(), Vecinos.texto(pedida))
	_ok("3 un cuerpo que no existe no da ficha", Vecinos.ficha("labradora", 5, "ogro").is_empty())
	var juntas: int = 0
	var con_mandil: int = 0
	var con_falda: int = 0
	for i in N:
		var fl: Dictionary = Vecinos.ficha("labradora", i)
		con_mandil += int(String(fl["piezas"].get("torso", "")) == "mandil")
		con_falda += int(String(fl["piezas"].get("falda", "")) == "falda_larga")
		juntas += int(String(fl["piezas"].get("torso", "")) == "mandil" and String(fl["piezas"].get("falda", "")) == "falda_larga")
	_ok("3 dos piezas que no casan (mandil y falda larga) no salen juntas, y las dos siguen saliendo", juntas == 0 and con_mandil > 10 and con_falda > 10,
		"%d con mandil, %d con falda, %d con las dos, de %d" % [con_mandil, con_falda, juntas, N])

	# 4 · montar
	var f4: Dictionary = {}
	for i in 100:
		f4 = Vecinos.ficha("hilandera", i, "mujer")
		if (f4["piezas"] as Dictionary).size() == 3 and String(f4["colores"].get("conjunto.camisa", "x")) == "" and String(f4["colores"].get("conjunto.pantalon", "")) != "":
			break
	var pj: Pj3D = Vecinos.montar(f4)
	_ok("4 una hilandera con tres piezas se monta", pj != null and (f4["piezas"] as Dictionary).size() == 3, Vecinos.texto(f4))
	if pj == null:
		return
	root.add_child(pj)
	var esperadas: Array = []
	for r in Vecinos.ranuras():
		if (f4["piezas"] as Dictionary).has(r):
			esperadas.append(Vecinos.prenda_de(String(f4["piezas"][r]), "mujer"))
	_ok("4 lleva puestas las prendas de su ficha y solo esas", Array(pj.ropa_puesta()) == esperadas, "%s / %s" % [pj.ropa_puesta(), esperadas])
	_ok("4 es un habitante (no la jugadora) y recuerda su ficha", pj.personaje.begins_with("habitante_mujer") and pj.rol_visual == "npc" and pj.get_meta("ficha", {}) == f4)
	var tenidas: Array = []
	for r in Vecinos.ranuras():
		var id: String = String(f4["piezas"].get(r, ""))
		if id == "":
			continue
		var quiere: bool = not Vecinos.telas_de(id, f4["colores"]).is_empty()
		var t: Vector2i = _tenidos(pj, Vecinos.prenda_de(id, "mujer"))
		tenidas.append("%s %d/%d" % [id, t.y, t.x])
		_ok("4 %s: %s" % [id, "teñida en todas sus superficies" if quiere else "sin teñir"], t.x > 0 and t.y == (t.x if quiere else 0), "%d de %d" % [t.y, t.x])
	_ok("4 el conjunto se tiñe solo en el pantalón (una ventana), no en la camisa", Vecinos.telas_de("conjunto", f4["colores"]).size() == 1, str(tenidas))
	var otra: Dictionary = Vecinos.ficha("viajera", 6)
	var puestas: Array = Vecinos.vestir(pj, otra)
	_ok("4 se puede volver a vestir con otra ficha: se quita lo anterior", Array(pj.ropa_puesta()) == puestas and not puestas.is_empty(), "%s" % [pj.ropa_puesta()])
	var jug := Pj3D.new()
	root.add_child(jug)
	jug.cargar("jugadora_intermedia")
	var con_tinte: int = 0
	for e in (jug.get("_juguete") as Array):
		var v: Variant = (e[1] as ShaderMaterial).get_shader_parameter("tenir")
		if v != null and float(v) > 0.0:
			con_tinte += 1
	_ok("4 la jugadora no lleva tinte (su shader hace lo de siempre)", con_tinte == 0, str(con_tinte))
	_ok("4 teñir una prenda que no lleva puesta no hace nada", jug.tenir_prenda("capa_larga_int", [{"tono": 0.0, "ancho": 0.04}]) == 0)

	# 5 · con nombre
	var h: Dictionary = Vecinos.ficha_de("hilandera_del_castano")
	_ok("5 la hilandera del castaño: cana, con corpiño, mantón y falda parda y sin pañuelo, como está escrita", not h.is_empty() and h["complexion"]["pelo"] == "cano"
		and h["piezas"].get("torso", "") == "corpino" and h["piezas"].get("abrigo", "") == "manton" and not (h["piezas"] as Dictionary).has("tocado")
		and h["colores"].get("falda_larga.tela", "") == "pardo" and h["nombre"] == "La hilandera del castaño", Vecinos.texto(h))
	_ok("5 sus colores son solo de piezas que lleva", h["colores"].keys().all(func(k): return (h["piezas"] as Dictionary).values().has(String(k).get_slice(".", 0))),
		str(h["colores"]))
	_ok("5 un vecino que no existe no da ficha", Vecinos.ficha_de("nadie").is_empty())
	var pj5: Pj3D = Vecinos.montar(h)
	# 1/1/2027: desde que hay cabezas de mujer lleva la suya, escrita en su ficha (la cana de media melena), no la que le tocara en el sorteo.
	_ok("5 y se monta, con su cabeza", pj5 != null and Array(pj5.ropa_puesta()) == ["conjunto_int", "falda_larga_int", "corpino_int", "manton_int", "cabeza_09_int"]
		and String(h.get("cabeza", "")) == "cabeza_m09", str(pj5.ropa_puesta() if pj5 != null else []))
	if pj5 != null:
		pj5.free()

	# 6 · errores
	Vecinos.datos()["oficios"]["hilandera"]["piezas"]["torso"]["tunica_korta"] = 1
	Vecinos.datos()["oficios"]["hilandera"]["colores"]["capelina.tela"]["fucsia"] = 1
	Vecinos.datos()["oficios"]["hilandera"]["piezas"]["abrigo"]["tunica_corta"] = 1
	var errs: Array = Vecinos.errores()
	_ok("6 una pieza mal escrita, un color que no existe y una pieza en otra ranura se detectan (3 errores)", errs.size() == 3, str(errs))
	Vecinos.recargar()
	_ok("6 y al recargar el json vuelve a estar bien", Vecinos.errores().is_empty())

	# 7 · una prenda por cuerpo
	# Se prueba en memoria con una tabla a propósito: la túnica corta con una prenda distinta para él y la de campana solo para ella.
	var d7: Dictionary = Vecinos.datos()
	d7["piezas"]["tunica_corta"]["prenda"] = {"mujer": "tunica_verde_int", "varon": "chaleco_rojo_var"}
	d7["piezas"]["tunica_corta"].erase("cuerpos")
	d7["piezas"]["tunica_campana"]["prenda"] = {"mujer": "tunica_campana_int"}
	_ok("7 con prendas por cuerpo el json sigue sin errores", Vecinos.errores().is_empty(), str(Vecinos.errores()))
	_ok("7 cada cuerpo tiene la suya; el que no la tiene, ninguna", Vecinos.prenda_de("tunica_corta", "mujer") == "tunica_verde_int"
		and Vecinos.prenda_de("tunica_corta", "varon") == "chaleco_rojo_var" and Vecinos.prenda_de("tunica_campana", "varon") == ""
		and Vecinos.prenda_de("capelina", "varon") == "capelina_campana_var" and Vecinos.prenda_de("capelina", "mujer") == "capelina_campana_int"
		and Vecinos.disponible("tunica_campana"))
	var ella_campana: int = 0
	var el_campana: int = 0
	var el_corta: int = 0
	for i in 80:
		if String(Vecinos.ficha("hilandera", i, "mujer")["piezas"].get("torso", "")) == "tunica_campana":
			ella_campana += 1
		var fv: Dictionary = Vecinos.ficha("hilandera", i, "varon")
		if String(fv["piezas"].get("torso", "")) == "tunica_campana":
			el_campana += 1
		if String(fv["piezas"].get("torso", "")) == "tunica_corta":
			el_corta += 1
	_ok("7 la pieza que solo tiene modelo para ella no le sale nunca a él (80 hilanderas y 80 hilanderos)", ella_campana > 0 and el_campana == 0 and el_corta > 0,
		"a ella %d veces, a él %d; la que sí tiene, a él %d" % [ella_campana, el_campana, el_corta])
	var f7: Dictionary = {}
	for i in 80:
		f7 = Vecinos.ficha("hilandera", i, "varon")
		if String(f7["piezas"].get("torso", "")) == "tunica_corta":
			break
	var pj7: Pj3D = Vecinos.montar(f7)
	_ok("7 y al montarlo lleva la prenda de su cuerpo, no la de ella", pj7 != null and pj7.ropa_puesta().has("chaleco_rojo_var") and pj7.ropa_puesta().has("conjunto_var") and not pj7.ropa_puesta().has("tunica_verde_int"),
		str(pj7.ropa_puesta() if pj7 != null else []))
	if pj7 != null:
		pj7.free()
	d7["piezas"]["tunica_corta"]["prenda"] = {"mujer": "tunica_verde_int", "ogro": "chaleco_rojo_var", "varon": "no_existe_int"}
	_ok("7 un cuerpo o una prenda mal escritos en esa tabla se detectan (2 errores)", Vecinos.errores().size() == 2, str(Vecinos.errores()))
	Vecinos.recargar()

	# (8) cabezas de recambio
	var ids_cab: Array = Vecinos.cabezas().keys()
	_ok("8 hay cabezas de recambio y todas tienen modelo", not ids_cab.is_empty() and ids_cab.all(func(c): return Vecinos.cabeza_disponible(String(c))), str(ids_cab))
	var con_cab: int = 0
	var cab_mal: Array = []
	var vistas: Dictionary = {}
	var f8: Dictionary = {}
	for id in Vecinos.oficios():
		for i in N:
			var f: Dictionary = Vecinos.ficha(String(id), i)
			var cab: String = String(f.get("cabeza", ""))
			if cab == "":
				continue
			con_cab += 1
			vistas[cab] = true
			if String(Vecinos.cabezas()[cab]["cuerpo"]) != String(f["cuerpo"]) or Vecinos.cubre_cabeza(f["piezas"].values()):
				cab_mal.append(Vecinos.texto(f))
			elif f8.is_empty() and String(id) == "cantero":
				f8 = f
	_ok("8 en %d por oficio salen cabezas, siempre del cuerpo del vecino y nunca bajo un tocado o una capucha" % N, con_cab > 20 and cab_mal.is_empty(),
		"%d con cabeza; mal: %s" % [con_cab, str(cab_mal.slice(0, 3))])
	_ok("8 toda cabeza le sale a alguien", vistas.size() == ids_cab.size(), "%s de %s" % [vistas.keys(), ids_cab])
	# Las cabezas tienen su propio dado: sin ellas, la ropa y los colores de todos son los mismos.
	var antes8: Array = []
	for i in 60:
		var f: Dictionary = Vecinos.ficha("labradora", i)
		antes8.append([f["piezas"], f["colores"], f["complexion"]["pelo"]])
	var d8: Dictionary = Vecinos.datos()
	var guardadas: Dictionary = d8["cabezas"]
	d8["cabezas"] = {}
	var iguales: bool = true
	var alguna: bool = false
	for i in 60:
		var f: Dictionary = Vecinos.ficha("labradora", i)
		iguales = iguales and [f["piezas"], f["colores"], f["complexion"]["pelo"]] == antes8[i]
		alguna = alguna or String(f["cabeza"]) != ""
	_ok("8 sin cabezas en el json, la ropa, los colores y el pelo de 60 labradores son los mismos, y nadie lleva cabeza", iguales and not alguna)
	d8["cabezas"] = {"cabeza_mala": {"cuerpo": "ogro", "prenda": "no_existe_var"}}
	# (Con la tabla de cabezas cambiada por la mala, la hilandera se queda además sin la suya: ese tercer aviso no es de esta prueba.)
	_ok("8 una cabeza mal escrita se detecta (2 errores)", Vecinos.errores().filter(func(e): return String(e).begins_with("cabeza cabeza_mala")).size() == 2,
		str(Vecinos.errores()))
	d8["cabezas"] = guardadas
	Vecinos.recargar()
	var pj8: Pj3D = Vecinos.montar(f8)
	_ok("8 un cantero con cabeza de recambio se monta", pj8 != null and not f8.is_empty(), Vecinos.texto(f8))
	if pj8 != null:
		var prenda8: String = String(Vecinos.cabezas()[String(f8["cabeza"])]["prenda"])
		_ok("8 lleva la cabeza puesta, y la del cuerpo apagada", pj8.ropa_puesta().has(prenda8) and Ropa3D.zonas_tapadas(pj8.get("_modelo")).has("piel_cabeza"),
			str(pj8.ropa_puesta()))
		var suyos: Array = (pj8.get("_juguete_de_prenda") as Dictionary).get(prenda8, [])
		# Lo mismo que lleva la piel del cuerpo (su material `piel`): recolor, color de pelo, tinte de piel y luz.
		var del_cuerpo: ShaderMaterial = null
		for e in (pj8.get("_juguete") as Array):
			if (e[0] as StandardMaterial3D).resource_name == "piel":
				del_cuerpo = e[1]
		var bien8: bool = not suyos.is_empty() and del_cuerpo != null
		if bien8:
			for m in suyos:
				for par in ["recolor", "color_pelo", "tinte_piel", "plano"]:
					bien8 = bien8 and (m as ShaderMaterial).get_shader_parameter(par) == del_cuerpo.get_shader_parameter(par)
		_ok("8 la cabeza nueva lleva el pelo, la piel y la luz de su cuerpo", bien8, "%d materiales; %s" % [suyos.size(), Vecinos.texto(f8)])
		# Volver a vestirlo sin cabeza: se quita y vuelve la del cuerpo.
		var sin: Dictionary = f8.duplicate(true)
		sin["cabeza"] = ""
		Vecinos.vestir(pj8, sin)
		_ok("8 al vestirlo sin ella se quita y vuelve la cabeza del cuerpo", not pj8.ropa_puesta().has(prenda8) and not Ropa3D.zonas_tapadas(pj8.get("_modelo")).has("piel_cabeza"))
		pj8.free()

	# 9. EL CUERPO GRUESO (1/1/2027, Pablo: «un modelo de personaje más obeso para la cara gorda»): el varón engordado al cargar (Silueta «grueso»),
	#    que le toca a quien lleva una cabeza gruesa.
	var gruesas: Array = []
	for c9 in Vecinos.cabezas():
		if String(Vecinos.cabezas()[c9].get("personaje", "")) == "habitante_grueso":
			gruesas.append(String(c9))
	_ok("9 hay cabezas que piden el cuerpo grueso", not gruesas.is_empty(), str(gruesas))
	var casan: bool = true
	var f_gruesa: Dictionary = {}
	var f_flaca: Dictionary = {}
	for i in 200:
		var f9: Dictionary = Vecinos.ficha("cantero", i)
		var es_gruesa: bool = gruesas.has(String(f9.get("cabeza", "")))
		casan = casan and (String(f9["complexion"]["personaje"]) == "habitante_grueso") == es_gruesa
		if es_gruesa and f_gruesa.is_empty():
			f_gruesa = f9
		elif not es_gruesa and String(f9.get("cabeza", "")) != "" and f_flaca.is_empty():
			f_flaca = f9
	_ok("9 en 200 canteros, cuerpo grueso si y solo si la cabeza es gruesa", casan and not f_gruesa.is_empty() and not f_flaca.is_empty())
	_ok("9 y su ropa es la del varón, pieza a pieza", String(f_gruesa.get("cuerpo", "")) == "varon" and Vecinos.texto(f_gruesa).contains("(grueso)"), Vecinos.texto(f_gruesa))
	# La cuenta: en el anillo del cuello, la cabeza, las manos y los pies no se mueve nada; la barriga sale hacia delante.
	var grueso: Silueta.Perfil = Silueta.perfil("grueso")
	_ok("9 la silueta «grueso» está en siluetas.json", grueso != null and is_equal_approx(grueso.anillo, 1.36))
	var cuello := Vector3(0.05, 1.36, 0.04)
	var barriga := Vector3(0.0, 0.98, 0.10)
	# Los números del varón grueso son los de antes de pasar a siluetas.json (entonces escritos en FormaGruesa): cada punto, donde estaba.
	_ok("9 la cuenta del varón grueso es la de siempre", grueso != null and Silueta.como_tronco(barriga, grueso).distance_to(Vector3(0.0, 0.962, 0.256269)) < 0.0001
		and Silueta.como_tronco(Vector3(0.15, 1.20, -0.06), grueso).distance_to(Vector3(0.179323, 1.2, -0.070846)) < 0.0001, str(Silueta.como_tronco(barriga, grueso)))
	_ok("9 el tronco no se mueve en el anillo del cuello y la barriga sale más del doble", grueso != null and Silueta.como_tronco(cuello, grueso).is_equal_approx(cuello)
		and Silueta.como_tronco(barriga, grueso).z > barriga.z * 2.0 and is_equal_approx(Silueta.como_tronco(barriga, grueso).x, 0.0))
	var pj9: Pj3D = Vecinos.montar(f_gruesa)
	var pj9f: Pj3D = Vecinos.montar(f_flaca)
	_ok("9 un cantero grueso y uno flaco se montan", pj9 != null and pj9f != null)
	if pj9 != null and pj9f != null:
		var c9g: MeshInstance3D = Ropa3D.cuerpo(pj9.get("_modelo"))
		var c9f: MeshInstance3D = Ropa3D.cuerpo(pj9f.get("_modelo"))
		_ok("9 el grueso carga la malla del varón con la forma puesta; el flaco, sin ella", pj9.personaje == "habitante_grueso" and pj9.malla == "habitante_varon"
			and c9g != null and c9g.has_meta(Silueta.META_FORMA) and c9f != null and not c9f.has_meta(Silueta.META_FORMA))
		var con_forma: int = 0
		var prendas9: int = 0
		for mi in pj9.get("_modelo").find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).has_meta("ropa_id"):
				prendas9 += 1
				con_forma += 1 if (mi as MeshInstance3D).has_meta(Silueta.META_FORMA) else 0
		_ok("9 todas sus prendas llevan la misma forma", prendas9 >= 4 and con_forma == prendas9, "%d de %d" % [con_forma, prendas9])
		if c9g != null and c9f != null:
			var caja_g: AABB = c9g.mesh.get_aabb()
			var caja_f: AABB = c9f.mesh.get_aabb()
			# Por delante, la caja del flaco la marca la punta del pie (0,17); la del grueso, la barriga.
			_ok("9 el cuerpo grueso es más hondo, igual de alto y con las mismas superficies", caja_g.end.z > caja_f.end.z + 0.05
				and absf(caja_g.end.y - caja_f.end.y) < 0.001 and absf(caja_g.position.y - caja_f.position.y) < 0.001
				and c9g.mesh.get_surface_count() == c9f.mesh.get_surface_count(),
				"fondo %.3f frente a %.3f; suelo %.4f frente a %.4f" % [caja_g.end.z, caja_f.end.z, caja_g.position.y, caja_f.position.y])
			var iguales9: bool = true
			for s9 in c9g.mesh.get_surface_count():
				iguales9 = iguales9 and (c9g.mesh as ArrayMesh).surface_get_name(s9) == (c9f.mesh as ArrayMesh).surface_get_name(s9) \
					and c9g.mesh.surface_get_array_len(s9) == c9f.mesh.surface_get_array_len(s9)
			_ok("9 superficie a superficie: mismo nombre y mismos vértices (las zonas se apagan igual)", iguales9)
		_ok("9 la misma prenda se comparte: la malla gruesa sale de la caché", Silueta.malla_de(c9f.mesh, c9f.skin, null, "grueso") == c9g.mesh)
	if pj9 != null:
		pj9.free()
	if pj9f != null:
		pj9f.free()

	# 10. LA CABEZA DE ELLA, APARTE (1/1/2027, cabezas de recambio de las vecinas): la vecina lleva el cuerpo de la jugadora con `piel` partida por
	#     el cuello al cargar (CabezaAparte), para que una cabeza de recambio la pueda apagar. La jugadora, el mismo .glb sin partir.
	var vecina := Pj3D.new()
	vecina.cargar("habitante_mujer")
	var jugadora := Pj3D.new()
	jugadora.cargar("jugadora_intermedia")
	var cv: MeshInstance3D = Ropa3D.cuerpo(vecina.get("_modelo"))
	var cj: MeshInstance3D = Ropa3D.cuerpo(jugadora.get("_modelo"))
	_ok("10 la vecina y la jugadora cargan con cuerpo", cv != null and cj != null)
	if cv != null and cj != null:
		var nv: int = cv.mesh.get_surface_count()
		var nj: int = cj.mesh.get_surface_count()
		var nombres_j: Array = []
		for s10 in nj:
			nombres_j.append(cj.mesh.surface_get_name(s10))
		_ok("10 la jugadora no tiene `piel_cabeza`; la vecina sí, la última, y las demás en el mismo orden", not nombres_j.has(CabezaAparte.ZONA)
			and nv == nj + 1 + CabezaAparte.ZONAS_PIERNA.size() and cv.mesh.surface_get_name(nv - 1) == CabezaAparte.ZONA and cv.has_meta(CabezaAparte.META) and not cj.has_meta(CabezaAparte.META)
			and range(nj).all(func(i): return cv.mesh.surface_get_name(i) == nombres_j[i]), "%d y %d superficies" % [nj, nv])
		var ip: int = nombres_j.find(CabezaAparte.DE)
		# 2/1/2027: las piernas van en cinco zonas propias (ZONAS_PIERNA), entre las de la jugadora y `piel_cabeza`, y suman con `piel_cuerpo` lo que tenía.
		var ic: int = nombres_j.find(CabezaAparte.DE_PIERNAS)
		if ic >= 0 and nv == nj + 1 + CabezaAparte.ZONAS_PIERNA.size():
			var suma10: int = (cv.mesh.surface_get_arrays(ic)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
			var zonas_bien: bool = true
			for k10 in CabezaAparte.ZONAS_PIERNA.size():
				zonas_bien = zonas_bien and cv.mesh.surface_get_name(nj + k10) == String(CabezaAparte.ZONAS_PIERNA[k10][0])
				suma10 += (cv.mesh.surface_get_arrays(nj + k10)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
			_ok("10 las piernas de la vecina van en sus zonas, y no se pierde ni un triángulo de `piel_cuerpo`", zonas_bien
				and suma10 == (cj.mesh.surface_get_arrays(ic)[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), "%d índices" % suma10)
			var con_botas: Array = []
			vecina.quitar_ropa("conjunto_int")
			if vecina.poner_ropa("cazadora_botas_int"):
				for s11 in nv:
					if cv.get_surface_override_material(s11) != null and cv.get_surface_override_material(s11) == cv.get_surface_override_material(nj):
						con_botas.append(cv.mesh.surface_get_name(s11))
				_ok("10 unas botas apagan la planta, el pie y el tobillo, y no el muslo", con_botas.has("piel_planta") and con_botas.has("piel_pie")
					and con_botas.has("piel_tobillo_1") and not con_botas.has("piel_muslo") and not con_botas.has(CabezaAparte.DE_PIERNAS), str(con_botas))
				vecina.quitar_ropa("cazadora_botas_int")
		if ip >= 0 and nv == nj + 1 + CabezaAparte.ZONAS_PIERNA.size():
			var tri_j: int = (cj.mesh.surface_get_arrays(ip)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
			var abajo10: Array = cv.mesh.surface_get_arrays(ip)
			var arriba10: Array = cv.mesh.surface_get_arrays(nv - 1)
			var tri_v: int = (abajo10[Mesh.ARRAY_INDEX] as PackedInt32Array).size() + (arriba10[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
			var y_abajo: float = -INF
			for v10 in (abajo10[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				y_abajo = maxf(y_abajo, v10.y)
			var y_arriba: float = INF
			for v10 in (arriba10[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				y_arriba = minf(y_arriba, v10.y)
			_ok("10 no se pierde ni un triángulo, y el corte va por el anillo del cuello", tri_v == tri_j and absf(y_abajo - CabezaAparte.ANILLO_CUELLO) < 0.02
				and absf(y_arriba - CabezaAparte.ANILLO_CUELLO) < 0.02, "%d y %d índices; bajo llega a %.3f, cabeza baja a %.3f" % [tri_j, tri_v, y_abajo, y_arriba])
			_ok("10 la cabeza conserva huesos, pesos y UV", arriba10[Mesh.ARRAY_BONES] != null and arriba10[Mesh.ARRAY_WEIGHTS] != null and arriba10[Mesh.ARRAY_TEX_UV] != null
				and (arriba10[Mesh.ARRAY_BONES] as PackedInt32Array).size() == (arriba10[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 4)
		# Los materiales: la superficie nueva lleva el mismo tratamiento de piel que el resto (el de juguete, con el recolor).
		var n_piel: int = 0
		for e10 in (vecina.get("_juguete") as Array):
			n_piel += 1 if (e10[0] as StandardMaterial3D).resource_name == CabezaAparte.ZONA else 0
		_ok("10 `piel_cabeza` tiene su material de personaje (se tiñe con el cuerpo)", n_piel == 1, str(n_piel))
	vecina.free()
	jugadora.free()

	# 11. CABEZAS DE RECAMBIO DE LAS VECINAS (1/1/2027, lámina de Pablo «para el modelo femenino»): doce, sobre el cuerpo de ella.
	var de_mujer: Array = []
	for c11 in Vecinos.cabezas():
		if String(Vecinos.cabezas()[c11]["cuerpo"]) == "mujer":
			de_mujer.append(String(c11))
	_ok("11 hay doce cabezas de mujer, todas con modelo y encajadas a jugadora_intermedia", de_mujer.size() == 12
		and de_mujer.all(func(c): return Vecinos.cabeza_disponible(c) and String(Ropa3D.datos_de(String(Vecinos.cabezas()[c]["prenda"])).get("cuerpo", "")) == "jugadora_intermedia"),
		str(de_mujer))
	var zonas_pelo: int = 0
	var apagan: bool = true
	var cv11 := Pj3D.new()
	cv11.cargar("habitante_mujer")
	var cuerpo11: MeshInstance3D = Ropa3D.cuerpo(cv11.get("_modelo"))
	var superficies11: Array = []
	for s11 in cuerpo11.mesh.get_surface_count():
		superficies11.append(cuerpo11.mesh.surface_get_name(s11))
		zonas_pelo += 1 if String(superficies11[s11]).begins_with("pelo_fuera_") else 0
	for c11 in de_mujer:
		var oculta: Array = Ropa3D.datos_de(String(Vecinos.cabezas()[c11]["prenda"])).get("oculta", [])
		apagan = apagan and oculta.has(CabezaAparte.ZONA) and superficies11.all(func(z): return not String(z).begins_with("pelo_fuera_") or oculta.has(z))
	_ok("11 cada una apaga `piel_cabeza` y las %d zonas de pelo del cuerpo" % zonas_pelo, apagan and zonas_pelo > 0)
	cv11.free()
	var f11: Dictionary = {}
	for of11 in Vecinos.oficios():
		for i in 60:
			var f: Dictionary = Vecinos.ficha(String(of11), i, "mujer")
			if f11.is_empty() and not f.is_empty() and de_mujer.has(String(f.get("cabeza", ""))):
				f11 = f
	var pj11: Pj3D = Vecinos.montar(f11) if not f11.is_empty() else null
	_ok("11 una vecina con cabeza de recambio se monta", pj11 != null, Vecinos.texto(f11) if not f11.is_empty() else "a ninguna le sale")
	if pj11 != null:
		var prenda11: String = String(Vecinos.cabezas()[f11["cabeza"]]["prenda"])
		# Las superficies del cuerpo que de verdad se han quedado sin dibujar (el cuerpo de ella viene ya partido: se mira su material).
		var apagadas_de := func(pj: Pj3D) -> Array:
			var res: Array = []
			var c: MeshInstance3D = Ropa3D.cuerpo(pj.get("_modelo"))
			for s in c.mesh.get_surface_count():
				if c.get_surface_override_material(s) == Ropa3D._material_apagado():
					res.append(c.mesh.surface_get_name(s))
			return res
		var apagadas11: Array = apagadas_de.call(pj11)
		var nodo11: MeshInstance3D = Ropa3D.puesta(pj11.get("_modelo"), prenda11)
		_ok("11 lleva la cabeza puesta y la del cuerpo apagada, con todo su pelo", pj11.ropa_puesta().has(prenda11) and nodo11 != null
			and apagadas11.has(CabezaAparte.ZONA) and apagadas11.filter(func(z): return String(z).begins_with("pelo_fuera_")).size() == zonas_pelo
			and not apagadas11.has("piel"), str(apagadas11.size()))
		if nodo11 != null:
			var caja11: AABB = nodo11.mesh.get_aabb()
			_ok("11 la cabeza arranca en el anillo del cuello y tiene tamaño de cabeza", absf(caja11.position.y - CabezaAparte.ANILLO_CUELLO) < 0.03
				and caja11.size.y > 0.25 and caja11.size.y < 0.50 and caja11.size.x < 0.55, "de %.3f a %.3f; ancho %.3f" % [caja11.position.y, caja11.end.y, caja11.size.x])
		var sin11: Dictionary = f11.duplicate(true)
		sin11["cabeza"] = ""
		Vecinos.vestir(pj11, sin11)
		_ok("11 al vestirla sin ella vuelve la cabeza del cuerpo", not pj11.ropa_puesta().has(prenda11) and not (apagadas_de.call(pj11) as Array).has(CabezaAparte.ZONA))
		pj11.free()

	# 12. LAS SILUETAS DE ELLA (1/1/2027, Pablo: «por Blender, usando a la jugadora, crea varios cuerpos distintos de mujer: más voluptuosa, más
	#     gorda, etc.»): el cuerpo de la vecina y su ropa, deformados al cargar (Silueta, nucleo/datos/siluetas.json).
	var de_ella: Array = ["voluptuosa", "rellena", "gruesa", "robusta", "delgada"]
	var tablas: bool = true
	for s12 in de_ella:
		var pers: String = "habitante_mujer_" + String(s12)
		var formas: PackedStringArray = String(Pj3D.FORMA_DE.get(pers, "")).split("+", false)
		tablas = tablas and Silueta.existe("mujer_" + String(s12)) and formas.has("mujer_" + String(s12)) and formas.has("cabeza_aparte") \
			and Pj3D.cuerpo_de_ropa(pers) == "jugadora_intermedia" and Pj3D.ROPA_POR_DEFECTO.get(pers, []) == Pj3D.ROPA_POR_DEFECTO["habitante_mujer"]
	_ok("12 hay cinco siluetas de mujer, cada una con su personaje, el armario de ella y la cabeza aparte", tablas, str(Silueta.ids()))
	var quietas: bool = true
	for s12 in de_ella:
		var f12: Silueta.Perfil = Silueta.perfil("mujer_" + String(s12))
		for punto in [Vector3(0.04, 1.27, 0.03), Vector3(0.0, 1.30, -0.04), Vector3(-0.05, 1.262, 0.0)]:
			quietas = quietas and f12 != null and Silueta.como_tronco(punto, f12).is_equal_approx(punto)
	_ok("12 ninguna mueve nada del anillo del cuello para arriba (las cabezas de recambio casan igual)", quietas)
	var vol: Silueta.Perfil = Silueta.perfil("mujer_voluptuosa")
	var gru: Silueta.Perfil = Silueta.perfil("mujer_gruesa")
	var del: Silueta.Perfil = Silueta.perfil("mujer_delgada")
	var busto := Vector3(0.05, 1.15, 0.13)
	var talle := Vector3(0.097, 1.04, 0.046)
	var tripa := Vector3(0.0, 0.97, 0.12)
	var cadera := Vector3(0.17, 0.82, 0.015)
	_ok("12 la voluptuosa saca el busto y la cadera y recoge la cintura", vol != null and Silueta.como_tronco(busto, vol).z > busto.z + 0.025
		and Silueta.como_tronco(talle, vol).x < talle.x - 0.003 and Silueta.como_tronco(cadera, vol).x > cadera.x + 0.02,
		"busto %.3f, cintura %.3f, cadera %.3f" % [Silueta.como_tronco(busto, vol).z, Silueta.como_tronco(talle, vol).x, Silueta.como_tronco(cadera, vol).x])
	_ok("12 la gruesa saca la barriga más que nada y ensancha la cintura", gru != null and Silueta.como_tronco(tripa, gru).z > tripa.z + 0.07
		and Silueta.como_tronco(talle, gru).x > talle.x + 0.03, "barriga %.3f, cintura %.3f" % [Silueta.como_tronco(tripa, gru).z, Silueta.como_tronco(talle, gru).x])
	_ok("12 la delgada afina el tronco", del != null and Silueta.como_tronco(talle, del).x < talle.x - 0.003 and Silueta.como_tronco(busto, del).z < busto.z - 0.01)
	# El cuerpo cargado: mismas superficies y vértices, misma altura, y la cabeza sin tocar.
	var serie12 := Pj3D.new()
	serie12.cargar("habitante_mujer")
	var cs12: MeshInstance3D = Ropa3D.cuerpo(serie12.get("_modelo"))
	var cuerpos_bien: bool = cs12 != null
	var medidas12: PackedStringArray = []
	var movidos12: PackedStringArray = []
	for s12 in de_ella:
		var pj12 := Pj3D.new()
		pj12.cargar("habitante_mujer_" + String(s12))
		var c12: MeshInstance3D = Ropa3D.cuerpo(pj12.get("_modelo"))
		var bien12: bool = c12 != null and cs12 != null and String(c12.get_meta(Silueta.META_FORMA, "")) == "mujer_" + String(s12) and c12.has_meta(CabezaAparte.META) \
			and c12.mesh.get_surface_count() == cs12.mesh.get_surface_count()
		if bien12:
			var caja_s: AABB = cs12.mesh.get_aabb()
			var caja_n: AABB = c12.mesh.get_aabb()
			bien12 = absf(caja_n.end.y - caja_s.end.y) < 0.001 and absf(caja_n.position.y - caja_s.position.y) < 0.001
			for z12 in c12.mesh.get_surface_count():
				var nombre12: String = c12.mesh.surface_get_name(z12)
				bien12 = bien12 and nombre12 == cs12.mesh.surface_get_name(z12) and c12.mesh.surface_get_array_len(z12) == cs12.mesh.surface_get_array_len(z12)
				if bien12 and (nombre12 == CabezaAparte.ZONA or nombre12.begins_with("pelo_fuera_")):
					var suyos: PackedVector3Array = c12.mesh.surface_get_arrays(z12)[Mesh.ARRAY_VERTEX]
					var de_serie: PackedVector3Array = cs12.mesh.surface_get_arrays(z12)[Mesh.ARRAY_VERTEX]
					for v12 in suyos.size():
						if suyos[v12].distance_to(de_serie[v12]) > 0.00001:
							bien12 = false
							movidos12.append("%s %s: %s -> %s" % [s12, nombre12, de_serie[v12], suyos[v12]])
							break
			# El tronco, de frente a espalda, a la altura de la barriga y sin los brazos.
			medidas12.append("%s %.3f" % [s12, _fondo_del_tronco(c12.mesh)])
		var prendas12: int = 0
		var con12: int = 0
		for mi in pj12.get("_modelo").find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).has_meta("ropa_id"):
				prendas12 += 1
				con12 += 1 if String((mi as MeshInstance3D).get_meta(Silueta.META_FORMA, "")) == "mujer_" + String(s12) else 0
		cuerpos_bien = cuerpos_bien and bien12 and prendas12 >= 1 and con12 == prendas12
		pj12.free()
	_ok("12 las cinco cargan: mismas superficies y vértices, misma altura, cabeza y pelo sin tocar, y su ropa de serie con la misma silueta", cuerpos_bien,
		"fondo del tronco: de serie %.3f; %s %s" % [_fondo_del_tronco(cs12.mesh) if cs12 != null else 0.0, ", ".join(medidas12), " | se mueven: ".join(movidos12.slice(0, 3))])
	_ok("12 la jugadora y la vecina de serie no llevan silueta", cs12 != null and not cs12.has_meta(Silueta.META_FORMA))
	serie12.free()
	# El sorteo: salen las cuatro del json, la gruesa solo con cara gruesa, y nada más cambia.
	var gruesas12: Array = []
	for c12 in Vecinos.cabezas():
		if String(Vecinos.cabezas()[c12].get("personaje", "")) == "habitante_mujer_gruesa":
			gruesas12.append(String(c12))
	var vistas12: Dictionary = {}
	var casan12: bool = true
	var f_gruesa12: Dictionary = {}
	var antes12: Array = []
	for i in N:
		var f: Dictionary = Vecinos.ficha("hilandera", i, "mujer")
		var pers: String = String(f["complexion"]["personaje"])
		vistas12[pers] = int(vistas12.get(pers, 0)) + 1
		var cara_gruesa: bool = gruesas12.has(String(f.get("cabeza", "")))
		casan12 = casan12 and (pers == "habitante_mujer_gruesa") == cara_gruesa and (cara_gruesa or pers == (String(f["silueta"]) if String(f["silueta"]) != "" else "habitante_mujer"))
		if cara_gruesa and f_gruesa12.is_empty():
			f_gruesa12 = f
		antes12.append([f["piezas"], f["colores"], f["cabeza"], f["complexion"]["pelo"], f["complexion"]["piel"], f["complexion"]["alto"]])
	_ok("12 hay tres caras gruesas de mujer y en %d hilanderas salen las seis siluetas" % N, gruesas12.size() == 3 and vistas12.size() == 6, str(vistas12))
	_ok("12 cuerpo grueso si y solo si la cara es gruesa; las demás, la silueta de su sorteo", casan12)
	var varones12: bool = true
	for i in 100:
		var fv: Dictionary = Vecinos.ficha("cantero", i)
		varones12 = varones12 and String(fv.get("silueta", "")) == ""
	_ok("12 al varón no le toca silueta en el sorteo (la suya es la de la cara gruesa)", varones12)
	var d12: Dictionary = Vecinos.datos()
	var guardadas12: Dictionary = d12["siluetas"]
	d12["siluetas"] = {}
	var iguales12: bool = true
	for i in N:
		var f: Dictionary = Vecinos.ficha("hilandera", i, "mujer")
		iguales12 = iguales12 and [f["piezas"], f["colores"], f["cabeza"], f["complexion"]["pelo"], f["complexion"]["piel"], f["complexion"]["alto"]] == antes12[i] \
			and ["habitante_mujer", "habitante_mujer_gruesa"].has(String(f["complexion"]["personaje"]))
	_ok("12 sin siluetas en el json, la ropa, los colores, la cabeza, el pelo, la piel y la estatura de todas son los mismos", iguales12)
	d12["siluetas"] = {"mujer": {"": 1, "habitante_varon": 1, "no_existe": 1}, "ogro": {}}
	_ok("12 una silueta mal escrita se detecta (3 errores) y no le toca a nadie", Vecinos.errores().filter(func(e): return String(e).begins_with("siluetas")).size() == 3
		and range(60).all(func(i): return String(Vecinos.ficha("hilandera", i, "mujer")["silueta"]) == ""), str(Vecinos.errores()))
	d12["siluetas"] = guardadas12
	(d12["vecinos"]["hilandera_del_castano"] as Dictionary)["silueta"] = "habitante_mujer_robusta"
	_ok("12 una vecina con nombre puede llevar la silueta escrita", String(Vecinos.ficha_de("hilandera_del_castano")["complexion"]["personaje"]) == "habitante_mujer_robusta"
		and Vecinos.errores().is_empty(), str(Vecinos.errores()))
	(d12["vecinos"]["hilandera_del_castano"] as Dictionary)["silueta"] = "habitante_varon"
	_ok("12 y una que no es de su cuerpo se avisa y no se pone", Vecinos.errores().size() == 1 and String(Vecinos.ficha_de("hilandera_del_castano")["complexion"]["personaje"]) == "habitante_mujer",
		str(Vecinos.errores()))
	Vecinos.recargar()
	var pj12g: Pj3D = Vecinos.montar(f_gruesa12) if not f_gruesa12.is_empty() else null
	_ok("12 una hilandera gruesa se monta con su cara y su ropa", pj12g != null and pj12g.personaje == "habitante_mujer_gruesa"
		and Vecinos.texto(f_gruesa12).contains("mujer (gruesa)"), Vecinos.texto(f_gruesa12) if not f_gruesa12.is_empty() else "a ninguna le sale")
	if pj12g != null:
		var total12: int = 0
		var con_silueta12: int = 0
		for mi in pj12g.get("_modelo").find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).has_meta("ropa_id"):
				total12 += 1
				con_silueta12 += 1 if (mi as MeshInstance3D).has_meta(Silueta.META_FORMA) else 0
		_ok("12 todas sus prendas, la cabeza incluida, pasan por la silueta", total12 >= 3 and con_silueta12 == total12, "%d de %d" % [con_silueta12, total12])
		pj12g.free()

	# 13. LOS TONOS DE PIEL (1/1/2027, Pablo: «ve generando distintos tonos de piel tomando de base los tonos de las cabezas»).
	var nombres13: Dictionary = {}
	var tintes13: bool = true
	var luz_antes: float = 2.0
	var en_orden: bool = true
	for e13 in Complexion.PIELES:
		nombres13[String(e13[0])] = true
		var t13: Color = e13[1]
		tintes13 = tintes13 and t13.r <= 1.0 and t13.g <= t13.r and t13.b <= t13.g and t13.b > 0.1 and float(e13[2]) > 0.0
		if String(e13[0]) != "rosada":
			en_orden = en_orden and t13.get_luminance() < luz_antes
			luz_antes = t13.get_luminance()
	_ok("13 hay diez tonos de piel con nombre propio, de la clara (la de la textura) al ébano", Complexion.PIELES.size() == 10 and nombres13.size() == 10
		and (Complexion.PIELES[0][1] as Color).is_equal_approx(Color.WHITE) and String(Complexion.PIELES[9][0]) == "ebano")
	_ok("13 cada tinte oscurece sin virar (rojo ≥ verde ≥ azul) y van de más clara a más oscura", tintes13 and en_orden)
	_ok("13 los nombres de antes siguen valiendo", ["clara", "rosada", "triguena", "morena", "oscura"].all(func(n): return nombres13.has(n)))
