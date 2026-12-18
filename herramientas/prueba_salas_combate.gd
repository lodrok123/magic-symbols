extends SceneTree
## 30/11/2026 · SALAS DE COMBATE COMO PLANTILLAS DEL CATÁLOGO (Pablo: «generar salas de combate como un puzzle más»). Sin ventana y sin escribir nada en el repo:
##   godot --headless --path . --script res://herramientas/prueba_salas_combate.gd
## Comprueba que:
##   1. `; tipo combate` se lee (las demás plantillas siguen siendo «premio», «paso» o «salida» = puzles) y `Catalogo.es_combate` lo dice;
##   2. las seis plantillas de combate están, con su título, su `; necesita`, su `; validacion pendiente`, sus pruebas (una solución que resuelve y una `nada`), su vigía y su premio;
##   3. cada una se estampa a mano en una sala de un mapa generado, con sus enemigos de verdad (letras W / A y piezas limo, chamán), el vigía, el cerrojo de la emboscada y el cofre; el mapa
##      pasa `ExportadorMapa.validar` y el generador no avisa de nada;
##   4. el recuento `stats.tipos_sala` cuenta cada tipo por separado (puzle, combate, campamento, jefe);
##   5. el reparto automático los separa: `puzles` NUNCA reparte combates (los mapas que ya existen salen igual que antes) y `puzles_combate` reparte solo combates;
##   6. con los kits de la demo (proto_bosques) se pueden ganar todas (solo fuego + flecha), y el filtro de bioma deja cada una en su estilo.

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")

## id → enemigos que tiene que dejar la plantilla en el mapa (por tipo de objeto), y su estilo propio si lo tiene.
const COMBATES: Dictionary = {
	"emboscada_goblins": {"guerrero": 3},
	"arqueros_a_cubierto": {"arquero": 3},
	"arena_reactiva": {"guerrero": 3},
	"guardia_del_cofre": {"guerrero": 2, "chaman": 1},
	"limos_entre_columnas": {"limo": 3},
	"ruinas_trampa_viva": {"guerrero": 2},       # rehecha con el dragón en el centro: dos guerreros

}
## 30/11: las dos del jabalí (Verraco3D): sin vigía (no es un Combate3D) y `; solo_mano si`; se prueban aparte en prueba_generador_verraco.gd.
const JABALIES: Array = ["jabali_barda_piedra", "jabali_barda_madera"]
const BIOMA: Dictionary = {"limos_entre_columnas": "cueva", "ruinas_trampa_viva": "ruinas"}
const ENEMIGOS: Array = ["guerrero", "arquero", "limo", "chaman", "gatopedro", "mouro", "golem", "elemental"]

var _fallos: int = 0
var _hechas: int = 0


func _initialize() -> void:
	Catalogo.recargar()
	var t0: int = Time.get_ticks_msec()
	_leer_tipo()
	_plantillas()
	_estampadas()
	_reparto()
	_runas_y_bioma()
	print("%d comprobaciones en %d ms" % [_hechas, Time.get_ticks_msec() - t0])
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _ok(cond: bool, texto: String, detalle: String = "") -> void:
	_hechas += 1
	if cond:
		print("OK    %s" % texto)
	else:
		_fallos += 1
		print("FALLO %s  %s" % [texto, detalle])


func _par_base(semilla: int, extra: Dictionary = {}) -> Dictionary:
	var par: Dictionary = {"algoritmo": "pagina", "semilla": semilla, "nombre": "PruebaCombate", "kit": "proto_bosques", "estilo": "cueva", "luz": "cueva", "ancho": 70, "alto": 60,
		"n_salas": 10, "lado_min": 7, "lado_max": 11, "simetria": false, "pasillos": 20, "bucles": 10, "enemigos": 0.0, "arqueros": 0, "jarrones": 0.0, "braseros": 0.0, "charcas": 0,
		"tesoro": false, "llave": false, "salas_cerradas": 0, "puzles": 0, "barreras": 0, "campamentos": 0, "sala_jefe": "no", "rotulo": true}
	par.merge(extra, true)
	return par


# 1 ------------------------------------------------------------------------------------------------------------------

func _leer_tipo() -> void:
	var e: Dictionary = Catalogo.leer_texto("; catalogo x\n; tipo combate\n.\n", "x")
	_ok(String(e["tipo"]) == "combate" and Catalogo.es_combate(e), "1 `; tipo combate` se lee y es_combate lo dice", str(e["tipo"]))
	for t in ["premio", "paso", "salida"]:
		var o: Dictionary = Catalogo.leer_texto("; catalogo y\n; tipo %s\n.\n" % t, "y")
		_ok(String(o["tipo"]) == t and not Catalogo.es_combate(o), "1 `; tipo %s` sigue siendo un puzle (no es combate)" % t)
	var sin: Dictionary = Catalogo.leer_texto("; catalogo z\n.\n", "z")
	_ok(String(sin["tipo"]) == "premio" and not Catalogo.es_combate(sin), "1 sin `; tipo` vale «premio» (puzle), como siempre")
	var raro: Dictionary = Catalogo.leer_texto("; catalogo w\n; tipo inventado\n.\n", "w")
	_ok(String(raro["tipo"]) == "premio" and not Catalogo.es_combate(raro), "1 un tipo desconocido cae en «premio»")
	var cat: Dictionary = Catalogo.todos()
	var combates: Array = cat.keys().filter(func(c) -> bool: return Catalogo.es_combate(cat[c]))
	combates.sort()
	var esperados: Array = COMBATES.keys() + JABALIES
	esperados.sort()
	# 11/12: el catálogo ya tiene muchas más salas de combate (gd01-24, tandas de combate de diciembre); aquí se miran solo estas ocho.
	var faltan: Array = esperados.filter(func(c) -> bool: return not combates.has(c))
	_ok(faltan.is_empty(), "1 las seis con vigía y los dos jabalíes son plantillas de combate del catálogo (los jabalíes, sin vigía y `solo_mano`, los prueba prueba_generador_verraco)", "faltan %s" % str(faltan))
	var puzles: int = cat.size() - combates.size()
	_ok(puzles >= 60, "1 el resto del catálogo (%d plantillas) sigue siendo de puzle: ninguna cambió de tipo" % puzles)
	var conteo: Dictionary = Catalogo.contar_tipos({1: "emboscada_goblins", 2: "braseros_premio", 3: "arena_reactiva", 4: Generador.CAMPAMENTO, 5: "jefe_elemental"}, Generador.CAMPAMENTO, Generador.JEFES.keys())
	_ok(int(conteo["puzle"]) == 1 and int(conteo["combate"]) == 2 and int(conteo["campamento"]) == 1 and int(conteo["jefe"]) == 1, "1 contar_tipos separa puzle, combate, campamento y jefe", str(conteo))


# 2 ------------------------------------------------------------------------------------------------------------------

func _plantillas() -> void:
	var cat: Dictionary = Catalogo.todos()
	for cid in COMBATES:
		if not cat.has(cid):
			_ok(false, "2 «%s» está en el catálogo" % cid)
			continue
		var e: Dictionary = cat[cid]
		_ok(String(e["titulo"]) != cid and String(e["titulo"]).length() > 8, "2 %s: tiene `; titulo`" % cid, String(e["titulo"]))
		_ok(not (e["necesita"] as Array).is_empty() and Catalogo.necesita_dicho(e).contains("fuego") and Catalogo.necesita_dicho(e).contains("flecha"), "2 %s: `; necesita` fuego + flecha (lo mínimo para ganar)" % cid, Catalogo.necesita_dicho(e))
		# Nacieron «pendiente»; Pablo las ha ido validando (aceptado / ajustes). Solo falla si alguna se rechaza.
		_ok(["pendiente", "aceptado", "ajustes"].has(String(e["validacion"])), "2 %s: `; validacion` pendiente, aceptado o ajustes (no rechazada)" % cid, String(e["validacion"]))
		var nada: bool = false
		var sol: bool = false
		for p in e["pruebas"]:
			nada = nada or String(p).begins_with("nada:")
			sol = sol or String(p).begins_with("solucion")
		_ok(nada and sol, "2 %s: lleva `; prueba solucion…` y `; prueba nada:` para el comprobador" % cid)
		var texto: String = "\n".join(e["lineas"])
		_ok(texto.contains(" vigia ") and (texto.contains("aparece_si=") or texto.contains("abre_si=")) and texto.contains(" cofre "), "2 %s: tiene su vigía y su cofre (aparece o se abre al limpiar)" % cid)
		_ok(int(e["ancho"]) <= 12 and int(e["alto"]) <= 12, "2 %s: cabe en un claro de 5-6 o una sala de ruinas de 9-12 (%d × %d)" % [cid, int(e["ancho"]), int(e["alto"])])
		var bi: Array = e["bioma"]
		_ok((BIOMA.has(cid) and bi == [BIOMA[cid]]) or (not BIOMA.has(cid) and bi.is_empty()), "2 %s: `; bioma` %s" % [cid, str(BIOMA.get(cid, "(ninguno: vale en todos)"))], str(bi))
	var emb: Dictionary = cat["emboscada_goblins"]
	_ok("\n".join(emb["lineas"]).contains(" cerrojo "), "2 la emboscada lleva su cerrojo")


# 3 ------------------------------------------------------------------------------------------------------------------

## Estampa `cid` a mano en la primera sala libre donde cabe (semillas 1…) y devuelve el mapa y la sala. {} si no cabe en 30 semillas.
func _poner(cid: String, extra: Dictionary = {}) -> Dictionary:
	for s in range(1, 31):
		var par: Dictionary = _par_base(s, extra)
		var base: Dictionary = Generador.new().generar(par)
		for sala in base["salas"]:
			if String(sala["rol"]) != "":
				continue
			var m: Dictionary = Generador.new().generar(par, {}, {}, {int(sala["id"]): cid})
			if (m["puzles"] as Dictionary).get(int(sala["id"]), "") == cid and (m["errores"] as Array).is_empty():
				return {"m": m, "sala": int(sala["id"]), "par": par}
	return {}


func _estampadas() -> void:
	for cid in COMBATES:
		var estilo: String = String(BIOMA.get(cid, "cueva"))
		var r: Dictionary = _poner(cid, {"estilo": estilo, "luz": estilo})
		_ok(not r.is_empty(), "3 %s: el generador la pone en una sala (estilo %s)" % [cid, estilo])
		if r.is_empty():
			continue
		var m: Dictionary = r["m"]
		var cuentan: Dictionary = {}
		for o in m["objetos"]:
			if ENEMIGOS.has(String(o["tipo"])):
				cuentan[String(o["tipo"])] = int(cuentan.get(String(o["tipo"]), 0)) + 1
		_ok(cuentan == (COMBATES[cid] as Dictionary), "3 %s: deja sus enemigos en el mapa como enemigos (no como interrogaciones)" % cid, str(cuentan))
		var letras: String = "\n".join(m["filas"])
		_ok(String(letras).count("W") == int((COMBATES[cid] as Dictionary).get("guerrero", 0)) and letras.count("A") == int((COMBATES[cid] as Dictionary).get("arquero", 0)), "3 %s: las letras W / A del plano son las de sus goblins" % cid)
		_ok(bool(m["arqueros"]) == ((COMBATES[cid] as Dictionary).has("arquero")), "3 %s: el mapa pide la escena de arqueros solo si los lleva" % cid)
		var texto: String = "\n".join(m["lineas"])
		_ok(texto.contains(" vigia ") and texto.contains("cat1_vg"), "3 %s: el vigía va con el prefijo de la instancia" % cid)
		_ok(not texto.contains("$"), "3 %s: no queda ningún comodín sin sustituir" % cid, texto)
		var sala: Dictionary = {}
		for s in m["salas"]:
			if int(s["id"]) == int(r["sala"]):
				sala = s
		_ok(sala.has("vigia"), "3 %s: la sala sabe que lleva vigía (un enemigo no sale de ella al moverlo)" % cid)
		var err: PackedStringArray = Exportador.validar(m)
		_ok(err.is_empty(), "3 %s: el mapa pasa la validación del exportador" % cid, "\n".join(err))
		# El aviso de la CÁMARA («la cámara tendrá que acercarse…») sale de la antesala de la plantilla cuando asoma de la sala; lo dan igual las plantillas de puzle de siempre con antesala
		# (ver la referencia más abajo): no es de la sala de combate. Cualquier otro aviso sí es un fallo.
		var otros: Array = []
		for a in (m["avisos"] as PackedStringArray):
			if not String(a).contains("la cámara tendrá que acercarse"):
				otros.append(a)
		_ok(otros.is_empty(), "3 %s: el generador no avisa de nada (salvo la cámara de la antesala)" % cid, "\n".join(otros))
		var tipos: Dictionary = (m["stats"] as Dictionary).get("tipos_sala", {})
		_ok(int(tipos.get("combate", -1)) == 1 and int(tipos.get("puzle", -1)) == 0, "3 %s: stats.tipos_sala la cuenta como combate y no como puzle" % cid, str(tipos))
		if cid == "emboscada_goblins":
			_ok(texto.contains(" cerrojo ") and texto.contains("cat1_cj.abrir") and texto.contains("hasta="), "3 la emboscada: cerrojo con su regla de abrir al limpiar")
		if cid == "guardia_del_cofre":
			_ok(texto.contains("abre_si=flag."), "3 la guardia: el cofre está a la vista y sellado hasta limpiar")
		else:
			_ok(texto.contains("aparece_si=flag."), "3 %s: el cofre aparece al limpiar" % cid)
	# Un puzle de los de siempre sigue contando como puzle (y, de referencia, da el mismo aviso de cámara con su antesala).
	var p: Dictionary = _poner("peso_y_brasero")
	if not p.is_empty():
		var t2: Dictionary = (p["m"]["stats"] as Dictionary).get("tipos_sala", {})
		_ok(int(t2.get("puzle", -1)) == 1 and int(t2.get("combate", -1)) == 0, "3 un puzle de los de siempre cuenta como puzle", str(t2))
		print("      [referencia] avisos de peso_y_brasero en el mismo mapa: %s" % str(p["m"]["avisos"]))


# 5 ------------------------------------------------------------------------------------------------------------------

func _reparto() -> void:
	var separados: bool = true
	var con_combate: int = 0
	var con_puzle: int = 0
	var detalle: String = ""
	for s in range(1, 21):
		# `puzles` solo reparte puzles
		var m: Dictionary = Generador.new().generar(_par_base(s, {"puzles": 5, "ancho": 90, "alto": 80, "n_salas": 14}))
		var t: Dictionary = (m["stats"] as Dictionary)["tipos_sala"]
		if int(t["combate"]) != 0:
			separados = false
			detalle += " puzles:semilla %d lleva %d combates;" % [s, int(t["combate"])]
		con_puzle += 1 if int(t["puzle"]) > 0 else 0
		# `puzles_combate` solo reparte combates
		var m2: Dictionary = Generador.new().generar(_par_base(s, {"puzles_combate": 3, "ancho": 90, "alto": 80, "n_salas": 14}))
		var t2: Dictionary = (m2["stats"] as Dictionary)["tipos_sala"]
		if int(t2["puzle"]) != 0:
			separados = false
			detalle += " puzles_combate:semilla %d lleva %d puzles;" % [s, int(t2["puzle"])]
		con_combate += 1 if int(t2["combate"]) > 0 else 0
		# los dos a la vez: cada cuenta lo suyo
		var m3: Dictionary = Generador.new().generar(_par_base(s, {"puzles": 2, "puzles_combate": 2, "ancho": 90, "alto": 80, "n_salas": 14}))
		var t3: Dictionary = (m3["stats"] as Dictionary)["tipos_sala"]
		if int(t3["puzle"]) > 2 or int(t3["combate"]) > 2:
			separados = false
			detalle += " mixto:semilla %d lleva %d puzles y %d combates;" % [s, int(t3["puzle"]), int(t3["combate"])]
		_ok((m3["errores"] as Array).is_empty() and Exportador.validar(m3).is_empty(), "5 semilla %d con puzles y combates juntos: mapa válido" % s, "\n".join(Exportador.validar(m3)))
	_ok(separados, "5 `puzles` reparte solo puzles y `puzles_combate` solo combates", detalle)
	_ok(con_puzle >= 15 and con_combate >= 15, "5 y los dos repartos funcionan (puzles en %d de 20 semillas, combates en %d de 20)" % [con_puzle, con_combate])


# 6 ------------------------------------------------------------------------------------------------------------------

func _runas_y_bioma() -> void:
	var runas: Array = Generador.runas_de({"kit": "proto_bosques"})
	var cat: Dictionary = Catalogo.todos()
	for cid in COMBATES:
		_ok(Catalogo.se_puede(cat[cid], runas), "6 %s se gana con el kit proto_bosques (sin barrera ni altura)" % cid, str(runas))
		_ok(not runas.has("barrera") and not runas.has("altura"), "6 el kit no trae barrera ni altura")
		for estilo in ["bosque", "cueva", "ruinas", "pantano"]:
			var dice: bool = Catalogo.vale_en_estilo(cat[cid], estilo)
			var debe: bool = (not BIOMA.has(cid)) or String(BIOMA[cid]) == estilo
			_ok(dice == debe, "6 %s en estilo %s: el reparto automático %s" % [cid, estilo, "la admite" if debe else "NO la admite"])
