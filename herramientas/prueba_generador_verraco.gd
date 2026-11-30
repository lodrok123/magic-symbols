extends "res://herramientas/escenario_base.gd"
## GENERADOR: EL JABALÍ (VERRACO) CON SUS DOS VARIANTES (30/11/2026, Pablo: «hay un enemigo jabalí con 2 variantes»).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_generador_verraco.gd
## 1. A MANO (pestaña «Enemigos»): un jabalí de barda de piedra y otro de madera en la sala más grande, más un cofre común enlazado a los dos («aparece al caer»):
##    salen las dos líneas `; pieza … verraco … barda=piedra|madera`, cuentan como enemigos del mapa, el mapa pasa la validación y NO avisa de poco sitio.
##    El vigía NO cuenta al jabalí (no es un Combate3D): el enlace se hace con una regla `; puzle … cuando=<id>.derrotado hace=flag.poner(…)`, sin vigía para él.
## 2. En un rincón sin carril avisa de «poco sitio para embestir».
## 3. En el juego: dos `Verraco3D`, cada uno con su barda; el cofre sigue oculto al caer el primero y APARECE al caer el segundo.
## 4. Las dos plantillas de combate del jabalí (`jabali_barda_piedra`, `jabali_barda_madera`): se estampan en una sala, no llevan vigía, el mapa pasa la validación, no se reparten solas
##    (`; solo_mano si`) y se ganan con el kit de la demo; en el juego el cofre aparece al caer el jabalí.

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
## Un nombre de nivel distinto por cada carga: `load` guarda en caché la escena exportada y una segunda con el mismo nombre se montaría con el terreno de la primera.
const NOMBRES: Array = ["ZzVerraco", "ZzVerracoP", "ZzVerracoM"]
const PLANTILLAS: Array = ["jabali_barda_piedra", "jabali_barda_madera"]

var _pz: Puzle3D = null
var _nombre: String = "ZzVerraco"


func _escenario() -> void:
	Catalogo.recargar()
	await _a_mano()
	await _plantillas()
	_borrar()


func _par() -> Dictionary:
	return {"algoritmo": "salas", "semilla": 3, "nombre": _nombre, "enemigos": 0.0, "puzles": 0, "barreras": 0, "salas_cerradas": 0, "estilo": "cueva"}


func _sin_camara(avisos) -> Array:
	var r: Array = []
	for a in avisos:
		if not String(a).contains("la cámara tendrá que acercarse"):
			r.append(String(a))
	return r


# 1 · 2 · 3 ---------------------------------------------------------------------------------------------------------------

func _a_mano() -> void:
	Flags.nuevo()
	Estado.nuevo()
	var par: Dictionary = _par()
	var base: Dictionary = Generador.new().generar(par)
	var grande: Rect2i = Rect2i()
	for sala in base["salas"]:
		var r: Rect2i = sala["rect"]
		if String(sala["rol"]) == "" and r.get_area() > grande.get_area():
			grande = r
	_ok("1 hay una sala grande sin papel (%s)" % str(grande), grande.get_area() >= 36)
	var c1: Vector2i = grande.position + Vector2i(1, 1)
	var c2: Vector2i = grande.position + grande.size - Vector2i(2, 2)
	var c3: Vector2i = grande.get_center()
	_ok("1 las enumeraciones del generador traen las dos variantes", Generador.ORDEN_ENEMIGOS.has("verraco_piedra") and Generador.ORDEN_ENEMIGOS.has("verraco_madera")
		and String(Generador.ENEMIGOS["verraco_piedra"]["extra"]) == " barda=piedra" and String(Generador.ENEMIGOS["verraco_madera"]["extra"]) == " barda=madera"
		and Generador.TIPOS_ENEMIGO.has("verraco") and Generador.MOVIBLES.has("verraco"))
	_ok("1 los títulos dicen la debilidad", String(Generador.ENEMIGOS["verraco_piedra"]["titulo"]).contains("débil a tierra") and String(Generador.ENEMIGOS["verraco_madera"]["titulo"]).contains("débil a fuego"))
	var anadidos: Array = [{"que": "enemigo", "tipo": "verraco_piedra", "c": c1}, {"que": "enemigo", "tipo": "verraco_madera", "c": c2}, {"que": "cofre", "tipo": "comun", "c": c3}]
	var apar: Array = [{"cofre": "a2", "enemigos": ["a0", "a1"]}]
	var m: Dictionary = Generador.new().generar(par, {}, {}, {}, {}, anadidos, apar)
	var lineas: String = "\n".join(m["lineas"])
	var hechos: Array = m["anadidos"]
	_ok("1 se ponen los tres añadidos", hechos.size() == 3, str(hechos.size()))
	_ok("1 sale `; pieza enemigo_m1 verraco x y barda=piedra`", lineas.contains("; pieza enemigo_m1 verraco %d %d barda=piedra" % [(hechos[0]["c"] as Vector2i).x, (hechos[0]["c"] as Vector2i).y]), lineas.right(400))
	_ok("1 sale `; pieza enemigo_m2 verraco x y barda=madera`", lineas.contains("; pieza enemigo_m2 verraco %d %d barda=madera" % [(hechos[1]["c"] as Vector2i).x, (hechos[1]["c"] as Vector2i).y]))
	var n_verr: int = 0
	for o in m["objetos"]:
		if String(o["tipo"]) == "verraco" and o.has("anadido"):
			n_verr += 1
	_ok("1 se dibujan dos jabalíes (tipo «verraco») con su marca de añadido", n_verr == 2, str(n_verr))
	_ok("1 cuentan como enemigos en las estadísticas", int((m["stats"] as Dictionary)["enemigos"]) == 2, str(m["stats"]["enemigos"]))
	_ok("1 en una sala grande no avisa de poco sitio ni de nada que no sea la cámara", _sin_camara(m["avisos"]).is_empty(), str(m["avisos"]))
	# El cofre enlazado: aparece al caer los dos, por reglas (el vigía no ve al jabalí).
	_ok("1 el enlace se guarda (apariciones_hechas)", (m["apariciones"] as Array).size() == 1, str(m["apariciones"]))
	var cofre_l: String = ""
	for l in m["lineas"]:
		if String(l).contains(" cofre %d %d" % [(hechos[2]["c"] as Vector2i).x, (hechos[2]["c"] as Vector2i).y]):
			cofre_l = String(l)
	_ok("1 el cofre lleva `aparece_si` con DOS flags", cofre_l.contains("aparece_si=") and cofre_l.split("aparece_si=")[1].split(" ")[0].count("flag.") == 2, cofre_l)
	_ok("1 hay una regla por jabalí con su señal `derrotado` y SIN vigía para ellos", lineas.contains("cuando=enemigo_m1.derrotado hace=flag.poner(") and lineas.contains("cuando=enemigo_m2.derrotado hace=flag.poner(")
		and not lineas.contains(" vigia "), lineas.right(700))
	var err: PackedStringArray = Exportador.validar(m)
	_ok("1 el mapa pasa la validación del exportador", err.is_empty(), "\n".join(err))
	var texto: String = Exportador.texto_mapa(m)
	_ok("1 y de ahí vuelve a salir el mismo archivo", Exportador._sin_fecha(Exportador._regenerado(texto)) == Exportador._sin_fecha(texto))
	# Un jabalí y un limo en el mismo cofre: el limo va por el vigía y el jabalí por su regla.
	var m_mix: Dictionary = Generador.new().generar(par, {}, {}, {}, {}, [{"que": "enemigo", "tipo": "verraco_madera", "c": c1}, {"que": "enemigo", "tipo": "limo", "c": c2}, {"que": "cofre", "tipo": "comun", "c": c3}],
		[{"cofre": "a2", "enemigos": ["a0", "a1"]}])
	var l_mix: String = "\n".join(m_mix["lineas"])
	_ok("1 jabalí y limo en el mismo cofre: vigía para el limo y regla para el jabalí", l_mix.contains(" vigia_ap1 vigia ") and l_mix.contains(".derrotado hace=flag.poner(") and l_mix.count("flag.") >= 3, l_mix.right(500))
	# 2 · Un rincón sin carril.
	var rincon: Vector2i = _rincon_estrecho(base)
	if rincon.x < 0:
		_aviso("2 no hay un rincón estrecho en este mapa para probar el aviso", "")
	else:
		var m2: Dictionary = Generador.new().generar(par, {}, {}, {}, {}, [{"que": "enemigo", "tipo": "verraco_piedra", "c": rincon}])
		_ok("2 un jabalí en un rincón estrecho avisa de que tiene poco sitio para embestir (%s)" % str(rincon), "\n".join(m2["avisos"]).contains("poco sitio para embestir"), str(m2["avisos"]))
	# 3 · En el juego.
	_ok("3 se exporta", bool(Exportador.exportar(m)["ok"]))
	await cargar(Exportador.ruta_escena(_nombre), true)
	if maqueta == null:
		return
	_pz = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("3 Puzle3D sin avisos", _pz != null and _pz.avisos.is_empty(), str(_pz.avisos) if _pz != null else "")
	await avanzar_s(0.5)
	var v1: Node = _pz.nodo("enemigo_m1") if _pz != null else null
	var v2: Node = _pz.nodo("enemigo_m2") if _pz != null else null
	_ok("3 enemigo_m1 es un Verraco3D con barda de PIEDRA", v1 is Verraco3D and (v1 as Verraco3D).barda == "piedra", str(v1))
	_ok("3 enemigo_m2 es un Verraco3D con barda de MADERA", v2 is Verraco3D and (v2 as Verraco3D).barda == "madera", str(v2))
	var cofre: Node = _nodo_cofre(m)
	_ok("3 el cofre enlazado está y nace oculto", cofre != null and bool(cofre.get("es_oculto")), str(cofre))
	if not (v1 is Verraco3D and v2 is Verraco3D and cofre != null):
		return
	(v1 as Verraco3D).recibir(10000.0)
	await avanzar_s(1.0)
	_ok("3 al caer solo el primer jabalí el cofre SIGUE oculto", bool(cofre.get("es_oculto")))
	(v2 as Verraco3D).recibir(10000.0)
	var t: float = 0.0
	while t < 4.0 and bool(cofre.get("es_oculto")):
		t += await avanzar_s(0.2)
	_ok("3 al caer el segundo el cofre APARECE (%.1f s)" % t, not bool(cofre.get("es_oculto")))


## Una casilla de suelo del mapa con poco suelo alrededor (< VERRACO_SUELO_MIN a 3 o menos) y sin carril de VERRACO_CARRIL_MIN: la más pobre que no esté ocupada.
func _rincon_estrecho(base: Dictionary) -> Vector2i:
	var filas: Array = base["filas"]
	var ocupadas: Dictionary = {}
	for o in base["objetos"]:
		ocupadas[o["c"]] = true
	var mejor: Vector2i = Vector2i(-1, -1)
	var mejor_n: int = 9999
	for y in range(2, int(base["alto"]) - 2):
		for x in range(2, int(base["ancho"]) - 2):
			var c: Vector2i = Vector2i(x, y)
			if filas[y][x] != "." or ocupadas.has(c):
				continue
			var n: int = 0
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					var q: Vector2i = c + Vector2i(dx, dy)
					if Vector2(dx, dy).length() <= 3.0 and q.x >= 0 and q.y >= 0 and q.y < filas.size() and q.x < String(filas[q.y]).length() and filas[q.y][q.x] != "#":
						n += 1
			if n < mejor_n:
				mejor_n = n
				mejor = c
	return mejor if mejor_n < Generador.VERRACO_SUELO_MIN else Vector2i(-1, -1)


func _nodo_cofre(m: Dictionary) -> Node:
	for l in m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[2] == "cofre" and String(l).contains(" aparece_si="):
			return _pz.nodo(t[1])
	return null


# 4 -----------------------------------------------------------------------------------------------------------------------

func _par_plantilla(semilla: int) -> Dictionary:
	return {"algoritmo": "pagina", "semilla": semilla, "nombre": _nombre, "kit": "proto_bosques", "estilo": "cueva", "luz": "cueva", "ancho": 70, "alto": 60,
		"n_salas": 10, "lado_min": 7, "lado_max": 11, "simetria": false, "pasillos": 20, "bucles": 10, "enemigos": 0.0, "arqueros": 0, "jarrones": 0.0, "braseros": 0.0, "charcas": 0,
		"tesoro": false, "llave": false, "salas_cerradas": 0, "puzles": 0, "barreras": 0, "campamentos": 0, "sala_jefe": "no", "rotulo": true}


func _plantillas() -> void:
	var cat: Dictionary = Catalogo.todos()
	var runas: Array = Generador.runas_de({"kit": "proto_bosques"})
	for cid in PLANTILLAS:
		if not cat.has(cid):
			_ok("4 %s está en el catálogo" % cid, false)
			continue
		var e: Dictionary = cat[cid]
		var barda: String = "piedra" if cid.ends_with("piedra") else "madera"
		_ok("4 %s: tipo combate, validación pendiente (no la marco aceptada), con `; necesita` y pruebas" % cid,
			Catalogo.es_combate(e) and String(e["validacion"]) == "pendiente" and not (e["necesita"] as Array).is_empty() and (e["pruebas"] as Array).size() >= 2)
		_ok("4 %s: se gana con el kit de los bosques (fuego + flecha, sin barrera ni altura): %s" % [cid, Catalogo.necesita_dicho(e)], Catalogo.se_puede(e, runas) and not runas.has("barrera") and not runas.has("altura"))
		_ok("4 %s: y con el kit «demo» (fuego, agua, tierra)" % cid, Catalogo.se_puede(e, Generador.runas_de({"kit": "demo"})))
		for estilo in ["bosque", "cueva", "ruinas", "pantano"]:
			_ok("4 %s en estilo %s: el reparto automático NO la elige (`; solo_mano si`)" % [cid, estilo], not Catalogo.vale_en_estilo(e, estilo))
		_nombre = "ZzVerracoP" if barda == "piedra" else "ZzVerracoM"
		var r: Dictionary = _poner(cid)
		_ok("4 %s: el generador la estampa a mano en una sala" % cid, not r.is_empty())
		if r.is_empty():
			continue
		var m: Dictionary = r["m"]
		var txt: String = "\n".join(m["lineas"])
		_ok("4 %s: lleva su jabalí con barda de %s y NINGÚN vigía" % [cid, barda], txt.contains(" verraco ") and txt.contains("barda=" + barda) and not txt.contains(" vigia "), txt.right(300))
		_ok("4 %s: la regla pone la flag al dar su señal `derrotado`, con el prefijo de la instancia" % cid, txt.contains("cuando=cat1_jabali.derrotado hace=flag.poner(") and not txt.contains("$"), txt.right(300))
		var cuenta: int = 0
		for o in m["objetos"]:
			cuenta += 1 if String(o["tipo"]) == "verraco" else 0
		_ok("4 %s: deja un jabalí en el mapa (dibujado como jabalí, no como «?»)" % cid, cuenta == 1, str(cuenta))
		_ok("4 %s: cuenta como enemigo y como sala de combate" % cid, int((m["stats"] as Dictionary)["enemigos"]) == 1 and int(((m["stats"] as Dictionary)["tipos_sala"] as Dictionary)["combate"]) == 1, str(m["stats"]))
		var err: PackedStringArray = Exportador.validar(m)
		_ok("4 %s: el mapa pasa la validación del exportador" % cid, err.is_empty(), "\n".join(err))
		_ok("4 %s: el generador no avisa de nada (salvo la cámara de la antesala)" % cid, _sin_camara(m["avisos"]).is_empty(), str(m["avisos"]))
		# Con el reparto automático NO sale nunca (`puzles` y `puzles_combate`).
		var salio: bool = false
		for s in range(1, 9):
			var a: Dictionary = Generador.new().generar(_par_plantilla(s).merged({"puzles": 4, "puzles_combate": 4, "ancho": 90, "alto": 80, "n_salas": 14}, true))
			for v in (a["puzles"] as Dictionary).values():
				salio = salio or String(v) == cid
		_ok("4 %s: no sale en el reparto automático (8 semillas)" % cid, not salio)
		# En el juego.
		Flags.nuevo()
		Estado.nuevo()
		if maqueta != null and is_instance_valid(maqueta):
			maqueta.get_parent().remove_child(maqueta)
			maqueta.queue_free()
			maqueta = null
			await avanzar(5)
		_ok("4 %s: se exporta" % cid, bool(Exportador.exportar(m)["ok"]))
		await cargar(Exportador.ruta_escena(_nombre), true)
		if maqueta == null:
			continue
		_pz = maqueta.get_node_or_null("Puzles") as Puzle3D
		_ok("4 %s: Puzle3D sin avisos" % cid, _pz != null and _pz.avisos.is_empty(), str(_pz.avisos) if _pz != null else "")
		await avanzar_s(0.5)
		var vr: Node = _pz.nodo("cat1_jabali") if _pz != null else null
		var cofre: Node = _pz.nodo("cat1_cofre") if _pz != null else null
		_ok("4 %s: el jabalí es un Verraco3D con barda de %s" % [cid, barda], vr is Verraco3D and (vr as Verraco3D).barda == barda, str(vr))
		_ok("4 %s: el cofre del premio nace oculto" % cid, cofre != null and bool(cofre.get("es_oculto")), str(cofre))
		if vr is Verraco3D and cofre != null:
			(vr as Verraco3D).recibir(10000.0)
			var t: float = 0.0
			while t < 4.0 and bool(cofre.get("es_oculto")):
				t += await avanzar_s(0.2)
			_ok("4 %s: al caer el jabalí el cofre APARECE (%.1f s)" % [cid, t], not bool(cofre.get("es_oculto")))


## Estampa `cid` a mano en la primera sala libre donde cabe (semillas 1…). {} si no cabe en 30 semillas.
func _poner(cid: String) -> Dictionary:
	for s in range(1, 31):
		var par: Dictionary = _par_plantilla(s)
		var base: Dictionary = Generador.new().generar(par)
		for sala in base["salas"]:
			if String(sala["rol"]) != "":
				continue
			var m: Dictionary = Generador.new().generar(par, {}, {}, {int(sala["id"]): cid})
			if (m["puzles"] as Dictionary).get(int(sala["id"]), "") == cid and (m["errores"] as Array).is_empty():
				return {"m": m, "sala": int(sala["id"])}
	return {}


func _borrar() -> void:
	for n in NOMBRES:
		for r in [Exportador.ruta_mapa(n), Exportador.ruta_escena(n)]:
			if FileAccess.file_exists(r):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(r))
