extends "res://herramientas/escenario_base.gd"
## GENERADOR: EL GOBLIN ASESINO (1/12/2026, Pablo: «añade el asesino goblin a los enemigos» del generador de mapas, como el chamán, el gatopedro o el jabalí).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_generador_asesino.gd
## 1. A MANO (pestaña «Enemigos»): un asesino y un cofre común enlazado a él («aparece al caer») en la sala más grande: sale `; pieza … asesino x y`, se dibuja como «asesino», cuenta como
##    enemigo, es movible, el mapa pasa la validación y no avisa de nada. A diferencia del jabalí SÍ es un Combate3D: lo cuenta un VIGÍA (`vigia_ap1`, flag `….aparece`) y no hace falta regla.
## 2. En el juego: el nodo `enemigo_m1` es un Combate3D asesino (id `goblin_asesino…`) en SU casilla de partida; el cofre nace oculto y la flag de limpieza no está; al matarlo (`receive_damage`
##    de verdad, como hace el comprobador) la flag se pone y el cofre aparece. NO se mira su visibilidad: lleva «sigilo» (AsesinoSigilo), casi invisible, y eso no cambia nada de lo anterior.
## 3. Una plantilla de catálogo (inventada aquí, en memoria: no se crea ninguna del catálogo) con `; pieza … asesino` se estampa, se cuenta y se dibuja como asesino; su vigía lo cuenta y la
##    flag de limpieza se pone al matarlo en el juego (lo mismo que hace «derrota todos» del comprobador).
## 4. SIN asesino todo sigue igual: el reparto automático nunca lo pone (varias semillas y estilos) y los mapas generados que hay en disco (BosqueGen01…) se regeneran idénticos desde su cabecera.

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
## Un nombre de nivel distinto por cada carga: `load` guarda en caché la escena exportada y una segunda con el mismo nombre se montaría con el terreno de la primera.
const NOMBRES: Array = ["ZzAsesino", "ZzAsesinoC"]
const PLANTILLA_PRUEBA: String = "zz_asesino_prueba"
const TEXTO_PLANTILLA: String = """; catalogo zz_asesino_prueba
; titulo Sala de prueba del asesino
; tipo combate
; necesita fuego+flecha
; validacion pendiente
; solo_mano si
; resuelto vg.todos_derrotados
#########
##.....##
##.....##
##.....##
##.....##
##.....##
##.....##
.........
; pieza as asesino 4 3
; pieza vg vigia 2 1 de=2,1..6,6 flag=$NIVEL.$ID.limpio
; pieza cofre cofre 4 1 abre_si=flag.$NIVEL.$ID.limpio abierto=$NIVEL.$ID.cofre da=oro:60
"""
## Mapas generados que hay en disco: se regeneran desde su cabecera y tienen que salir igual (los que no sean generados se avisan y se saltan).
## (BosqueGenPrueba NO está: ya no se regenera idéntico desde antes de esto, por cambios anteriores del generador —suelo `g`, textos de las notas de paso, parámetros—; no es cosa del asesino.)
## 3/12: MazmorraGen, RuinasGen y RuinasPrueba se borraron (niveles desfasados que el juego no usaba); el de ruinas es ahora RuinasGlifos.
const EN_DISCO: Array = ["BosqueGen01", "BosqueGen02", "BosqueCabana", "CuevaPrueba", "RuinasGlifos"]

var _pz: Puzle3D = null
var _nombre: String = "ZzAsesino"


func _escenario() -> void:
	Catalogo.recargar()
	await _a_mano()
	await _plantilla()
	Catalogo.recargar()          # fuera la plantilla inventada
	_sin_asesino()
	_borrar()


func _par() -> Dictionary:
	return {"algoritmo": "salas", "semilla": 3, "nombre": _nombre, "enemigos": 0.0, "puzles": 0, "barreras": 0, "salas_cerradas": 0, "estilo": "cueva"}


func _sin_camara(avisos) -> Array:
	var r: Array = []
	for a in avisos:
		if not String(a).contains("la cámara tendrá que acercarse"):
			r.append(String(a))
	return r


func _limpiar_maqueta() -> void:
	Flags.nuevo()
	Estado.nuevo()
	if maqueta != null and is_instance_valid(maqueta):
		maqueta.get_parent().remove_child(maqueta)
		maqueta.queue_free()
		maqueta = null
		await avanzar(5)


# 1 · 2 -------------------------------------------------------------------------------------------------------------------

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
	var c2: Vector2i = grande.get_center() + Vector2i(1, 1)
	_ok("1 las enumeraciones del generador traen al asesino", Generador.ORDEN_ENEMIGOS.has("asesino") and Generador.ENEMIGOS.has("asesino") and String(Generador.ENEMIGOS["asesino"]["pieza"]) == "asesino"
		and Generador.TIPOS_ENEMIGO.has("asesino") and Generador.MOVIBLES.has("asesino"))
	_ok("1 y la interfaz lo ofrece (icono y lista de tipos)", load("res://herramientas/generador_mapas/generador_mapas_ui.gd").ICONOS.has("asesino") and load("res://herramientas/generador_mapas/generador_mapas_ui.gd").TIPOS_ENEMIGO.has("asesino"))
	var anadidos: Array = [{"que": "enemigo", "tipo": "asesino", "c": c1}, {"que": "cofre", "tipo": "comun", "c": c2}]
	var apar: Array = [{"cofre": "a1", "enemigos": ["a0"]}]
	var m: Dictionary = Generador.new().generar(par, {}, {}, {}, {}, anadidos, apar)
	var lineas: String = "\n".join(m["lineas"])
	var hechos: Array = m["anadidos"]
	_ok("1 se ponen los dos añadidos", hechos.size() == 2, str(hechos.size()))
	var ce: Vector2i = hechos[0]["c"]
	_ok("1 sale `; pieza enemigo_m1 asesino x y`", lineas.contains("; pieza enemigo_m1 asesino %d %d" % [ce.x, ce.y]), lineas.right(400))
	var n_as: int = 0
	for o in m["objetos"]:
		if String(o["tipo"]) == "asesino" and o.has("anadido"):
			n_as += 1
	_ok("1 se dibuja un asesino (tipo «asesino») con su marca de añadido", n_as == 1, str(n_as))
	_ok("1 cuenta como enemigo en las estadísticas", int((m["stats"] as Dictionary)["enemigos"]) == 1, str(m["stats"]["enemigos"]))
	_ok("1 no avisa de nada que no sea la cámara", _sin_camara(m["avisos"]).is_empty(), str(m["avisos"]))
	_ok("1 el enlace se guarda (apariciones_hechas)", (m["apariciones"] as Array).size() == 1, str(m["apariciones"]))
	_ok("1 el cofre se enlaza por VIGÍA (es un Combate3D): `vigia_ap1` con su casilla en `de=` y sin regla `derrotado`", lineas.contains(" vigia_ap1 vigia ") and lineas.contains("de=%d,%d" % [ce.x, ce.y])
		and not lineas.contains(".derrotado hace=flag.poner("), lineas.right(600))
	var err: PackedStringArray = Exportador.validar(m)
	_ok("1 el mapa pasa la validación del exportador", err.is_empty(), "\n".join(err))
	var texto: String = Exportador.texto_mapa(m)
	_ok("1 y de ahí vuelve a salir el mismo archivo", Exportador._sin_fecha(Exportador._regenerado(texto)) == Exportador._sin_fecha(texto))
	# 2 · En el juego.
	_ok("2 se exporta", bool(Exportador.exportar(m)["ok"]))
	await cargar(Exportador.ruta_escena(_nombre), true)
	if maqueta == null:
		return
	_pz = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("2 Puzle3D sin avisos", _pz != null and _pz.avisos.is_empty(), str(_pz.avisos) if _pz != null else "")
	await avanzar_s(0.5)
	var a: Node = _pz.nodo("enemigo_m1") if _pz != null else null
	_ok("2 enemigo_m1 es un Combate3D con el modelo del goblin asesino", a is Combate3D and (a as Combate3D).pj != null and (a as Combate3D).pj.id.begins_with("goblin_asesino"), str(a) + (" id " + (a as Combate3D).pj.id if a is Combate3D and (a as Combate3D).pj != null else ""))
	if not (a is Combate3D):
		return
	var asn: Combate3D = a as Combate3D
	_ok("2 su casilla de partida es la pedida %s" % str(ce), Terreno3D.celda_de(asn.casa) == ce, str(Terreno3D.celda_de(asn.casa)))
	_ok("2 está en los grupos de combate (lo que mira el vigía)", asn.is_in_group("combate3d") and asn.is_in_group("goblins"))
	var cofre: Node = _nodo_cofre(m)
	var flag: String = _flag_vigia(m)
	_ok("2 el cofre enlazado está y nace oculto, y la flag de limpieza no está puesta (%s)" % flag, cofre != null and bool(cofre.get("es_oculto")) and flag != "" and not Flags.i().tiene(flag), str(cofre))
	if cofre == null:
		return
	await avanzar_s(1.0)
	_ok("2 pasado un segundo vivo, el cofre SIGUE oculto y la flag sin poner", bool(cofre.get("es_oculto")) and not Flags.i().tiene(flag) and not asn.muerto)
	asn.receive_damage(10000.0)
	var t: float = 0.0
	while t < 5.0 and bool(cofre.get("es_oculto")):
		t += await avanzar_s(0.2)
	_ok("2 al matarlo el cofre APARECE (%.1f s)" % t, not bool(cofre.get("es_oculto")))
	_ok("2 y la flag de limpieza del vigía está puesta", Flags.i().tiene(flag), flag)


func _nodo_cofre(m: Dictionary) -> Node:
	for l in m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[2] == "cofre" and String(l).contains(" aparece_si="):
			return _pz.nodo(t[1])
	return null


## El valor de `flag=` de la primera línea de vigía del mapa.
func _flag_vigia(m: Dictionary) -> String:
	for l in m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 3 and t[0] == "pieza" and t[2] == "vigia":
			for k in range(3, t.size()):
				if t[k].begins_with("flag="):
					return t[k].substr(5)
	return ""


# 3 -----------------------------------------------------------------------------------------------------------------------

func _par_plantilla(semilla: int) -> Dictionary:
	return {"algoritmo": "pagina", "semilla": semilla, "nombre": _nombre, "kit": "proto_bosques", "estilo": "cueva", "luz": "cueva", "ancho": 70, "alto": 60,
		"n_salas": 10, "lado_min": 7, "lado_max": 11, "simetria": false, "pasillos": 20, "bucles": 10, "enemigos": 0.0, "arqueros": 0, "jarrones": 0.0, "braseros": 0.0, "charcas": 0,
		"tesoro": false, "llave": false, "salas_cerradas": 0, "puzles": 0, "barreras": 0, "campamentos": 0, "sala_jefe": "no", "rotulo": true}


func _plantilla() -> void:
	await _limpiar_maqueta()
	_nombre = "ZzAsesinoC"
	# Se inventa en memoria (no hay archivo en el catálogo): se mete en la caché y se quita con `recargar` al acabar.
	var e: Dictionary = Catalogo.leer_texto(TEXTO_PLANTILLA, PLANTILLA_PRUEBA)
	_ok("3 la plantilla inventada se lee como sala de combate con su asesino y su vigía", Catalogo.es_combate(e) and (e["lineas"] as Array).size() == 3 and String((e["lineas"] as Array)[0]).contains(" asesino "), str(e["lineas"]))
	Catalogo.todos()[PLANTILLA_PRUEBA] = e
	var r: Dictionary = _poner(PLANTILLA_PRUEBA)
	_ok("3 el generador la estampa a mano en una sala", not r.is_empty())
	if r.is_empty():
		return
	var m: Dictionary = r["m"]
	var txt: String = "\n".join(m["lineas"])
	_ok("3 lleva `; pieza cat1_as asesino` y su vigía", txt.contains(" cat1_as asesino ") and txt.contains(" vigia "), txt.right(400))
	var cuenta: int = 0
	for o in m["objetos"]:
		cuenta += 1 if String(o["tipo"]) == "asesino" else 0
	_ok("3 deja un asesino en el mapa (dibujado como asesino, no como «?»)", cuenta == 1, str(cuenta))
	_ok("3 cuenta como enemigo y como sala de combate", int((m["stats"] as Dictionary)["enemigos"]) == 1 and int(((m["stats"] as Dictionary)["tipos_sala"] as Dictionary)["combate"]) == 1, str(m["stats"]))
	var err: PackedStringArray = Exportador.validar(m)
	_ok("3 el mapa pasa la validación del exportador", err.is_empty(), "\n".join(err))
	_ok("3 el generador no avisa de nada (salvo la cámara de la antesala)", _sin_camara(m["avisos"]).is_empty(), str(m["avisos"]))
	_ok("3 se exporta", bool(Exportador.exportar(m)["ok"]))
	await cargar(Exportador.ruta_escena(_nombre), true)
	if maqueta == null:
		return
	_pz = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("3 Puzle3D sin avisos", _pz != null and _pz.avisos.is_empty(), str(_pz.avisos) if _pz != null else "")
	await avanzar_s(0.5)
	var a: Node = _pz.nodo("cat1_as") if _pz != null else null
	_ok("3 cat1_as es un Combate3D asesino", a is Combate3D and (a as Combate3D).pj != null and (a as Combate3D).pj.id.begins_with("goblin_asesino"), str(a))
	var vg: Node = _pz.nodo("cat1_vg") if _pz != null else null
	var flag: String = _flag_vigia(m)
	_ok("3 el vigía lo vigila (lo cuenta como a un guerrero)", vg != null and vg.has_method("restantes") and int(vg.call("restantes")) == 1 and not Flags.i().tiene(flag), "restantes " + (str(vg.call("restantes")) if vg != null and vg.has_method("restantes") else "?"))
	if a is Combate3D:
		(a as Combate3D).receive_damage(10000.0)
		var t: float = 0.0
		while t < 5.0 and not Flags.i().tiene(flag):
			t += await avanzar_s(0.2)
		_ok("3 al matarlo la flag de limpieza se pone (%.1f s): %s" % [t, flag], Flags.i().tiene(flag))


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


# 4 -----------------------------------------------------------------------------------------------------------------------

func _sin_asesino() -> void:
	# El reparto automático no lo pone: varias semillas, tres estilos, enemigos al máximo y puzles de combate.
	var salio: bool = false
	var total_enem: int = 0
	for estilo in ["cueva", "bosque", "ruinas"]:
		for s in range(1, 7):
			var a: Dictionary = Generador.new().generar(_par_plantilla(s).merged({"estilo": estilo, "enemigos": 2.0, "arqueros": 3, "puzles": 4, "puzles_combate": 4, "ancho": 90, "alto": 80, "n_salas": 14}, true))
			salio = salio or "\n".join(a["lineas"]).contains(" asesino ")
			for o in a["objetos"]:
				salio = salio or String(o["tipo"]) == "asesino"
			total_enem += int((a["stats"] as Dictionary)["enemigos"])
	_ok("4 el reparto automático nunca pone un asesino (18 mapas, %d enemigos repartidos)" % total_enem, not salio and total_enem > 0)
	# Los mapas generados que hay en disco se regeneran idénticos (nada de lo nuevo los toca).
	var comparados: int = 0
	for nivel in EN_DISCO:
		var ruta: String = Exportador.ruta_mapa(nivel)
		if not FileAccess.file_exists(ruta):
			_aviso("4 %s no está en disco: se salta" % nivel)
			continue
		var texto: String = FileAccess.get_file_as_string(ruta)
		var regen: String = Exportador._regenerado(texto)
		if regen == "":
			_aviso("4 %s no tiene cabecera de generador (hecho a mano): se salta" % nivel)
			continue
		comparados += 1
		_ok("4 %s: el archivo de disco se regenera idéntico desde su cabecera (y no lleva asesino)" % nivel, Exportador._sin_fecha(regen) == Exportador._sin_fecha(texto) and not texto.contains(" asesino "))
	_ok("4 se compararon al menos tres mapas de disco (%d)" % comparados, comparados >= 3)


func _borrar() -> void:
	for n in NOMBRES:
		for r in [Exportador.ruta_mapa(n), Exportador.ruta_escena(n)]:
			if FileAccess.file_exists(r):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(r))
