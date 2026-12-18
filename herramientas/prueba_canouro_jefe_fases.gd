extends "res://herramientas/escenario_base.gd"
## PRUEBA de las fases del canouro jefe (`escenas/pt_canouro_jefe_fases.gd`, 13/12/2026).
## Afirma lo determinista (rastro, combustión que recorre y alcanza, tramo suelto que no pasa el fuego, sofocar, ojos falsos, aullido, cadena y
## agotamiento) e INFORMA de lo que depende del azar de la pelea (fintas, medias vueltas ante las antorchas).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_canouro_jefe_fases.gd

const NIVEL: String = "res://escenas/PruebaPtCanouroJefe.tscn"
const Guion: GDScript = preload("res://escenas/pt_canouro_jefe.gd")
const Fases: GDScript = preload("res://escenas/pt_canouro_jefe_fases.gd")

var _g: Node = null
var _f: Node = null
var _jefe: Combate3D = null


func _escenario() -> void:
	seed(11)
	await cargar(NIVEL, false)
	if maqueta == null:
		return
	_g = maqueta.get_node_or_null("CanouroJefe")
	_f = maqueta.get_node_or_null("FasesJefe")
	await avanzar(20)
	_jefe = _g.get("jefe") as Combate3D
	_ok("0 la sala trae el guion de fases y al jefe", _f != null and _jefe != null)
	if _f == null or _jefe == null:
		return
	var j: Jugador3D = jugador as Jugador3D
	j.vida = 100000.0
	var cv2: CanouroV2 = _jefe._cv2
	var braseros: Array = []
	for r in (maqueta.get("_reactivos") as Array):
		if r.tipo == "brasero":
			braseros.append(r)

	# --- fase 1: rastro ---
	colocar_jugador(Vector2i(6, 4))
	await avanzar_s(8.0)
	var rastro: Array = _f.get("rastro")
	_ok("1 despierto y en fase 1, deja rastro de niebla al moverse", bool(_g.get("despierto")) and int(_f.get("fase")) == 1 and rastro.size() >= 3, "%d tramos" % rastro.size())

	# --- combustión: recorre el rastro unido y lo alcanza ---
	_jefe.quieto = true
	await avanzar(3)
	_limpiar_rastro()
	var p0: Vector3 = _jefe.position
	for k in range(5, 0, -1):
		_f.call("poner_tramo", p0 + Vector3(float(k) * 1.2, 0.0, 0.0))        # del más lejano al más cercano (el más nuevo, junto a él)
	_f.set("_ultimo_tramo", p0)
	var vida0: float = _jefe.health
	_ok("2 a oscuras y quieto conserva el velo", not cv2.expuesto())
	_f.call("prender", 0)
	await avanzar_s(1.2)
	var ardiendo: int = 0
	for tr in (_f.get("rastro") as Array):
		if float(tr["fuego"]) >= 0.0:
			ardiendo += 1
	var cuenta: Dictionary = _f.get("cuenta")
	_ok("3 el fuego recorre los cinco tramos unidos", ardiendo == 5, "%d ardiendo" % ardiendo)
	_ok("4 la combustión lo alcanza: pierde el velo y recibe daño", int(cuenta.get("alcanzado", 0)) == 1 and cv2.expuesto() and _jefe.health < vida0, "vida %.1f → %.1f, cuenta %s, expuesto %s" % [vida0, _jefe.health, str(cuenta), str(cv2.expuesto())])
	await avanzar_s(Fases.T_LLAMA + 0.5)
	_ok("5 los tramos ardidos se consumen", (_f.get("rastro") as Array).is_empty(), str((_f.get("rastro") as Array).size()))

	# --- un rastro cortado no pasa el fuego ---
	_limpiar_rastro()
	for x in [8.0, 6.8, 5.6, 2.0, 0.8]:                       # hueco de 3,6 u entre el 3.º y el 4.º
		_f.call("poner_tramo", p0 + Vector3(x, 0.0, 6.0))
	_f.call("prender", 0)
	await avanzar_s(1.0)
	ardiendo = 0
	for tr in (_f.get("rastro") as Array):
		if float(tr["fuego"]) >= 0.0:
			ardiendo += 1
	_ok("6 el fuego no salta un hueco mayor que CONEXION", ardiendo == 3, "%d ardiendo de 5" % ardiendo)
	_limpiar_rastro()
	await avanzar_s(Guion.COLA_S + CanouroV2.T_EXPUESTO + CanouroV2.T_REBROTE + 1.0)

	# --- fase 2: sofoca antorchas y ojos falsos ---
	_jefe.quieto = false
	_f.set("sofoca_con_niebla", true)             # 13/12: por defecto las apaga escarbando (pt_canouro_jefe_glifos.gd, con su prueba); aquí se mide el sofoco a distancia
	if maqueta.get_node_or_null("GlifosJefe") != null:
		maqueta.get_node("GlifosJefe").set("_t_ladron", 9999.0)
	_jefe.health = Guion.VIDA * 0.6
	(braseros[0] as Reactivo3D).encender_llama()
	(braseros[3] as Reactivo3D).encender_llama()
	await avanzar(3)
	_ok("7 al 60 % de vida entra en la fase 2", int(_f.get("fase")) == 2)
	await avanzar_s(Fases.T_SOFOCA_CADA + Fases.T_AVISO_SOFOCA + 1.0)
	cuenta = _f.get("cuenta")
	var encendidas: int = braseros.filter(func(b) -> bool: return bool(b.is_lit)).size()
	_ok("8 avisa y sofoca una antorcha encendida", int(cuenta.get("aviso_sofoca", 0)) >= 1 and int(cuenta.get("sofoca", 0)) >= 1 and encendidas <= 1, "sofocadas %d, quedan encendidas %d" % [int(cuenta.get("sofoca", 0)), encendidas])
	_ok("9 aparecen ojos falsos en la oscuridad", int(cuenta.get("ojos", 0)) >= 1, "apariciones %d, ahora %d pares" % [int(cuenta.get("ojos", 0)), (_f.get("ojos_falsos") as Array).size()])
	await avanzar_s(25.0)
	cuenta = _f.get("cuenta")
	print("INFO  cuenta %s" % str(cuenta))
	print("INFO  fase 2, 35 s de pelea: fintas %d · medias vueltas ante antorchas %d · sofocadas %d · mordiscos %d" % [int(cuenta.get("finta", 0)), int(cuenta.get("evita", 0)), int(cuenta.get("sofoca", 0)), cv2.mordiscos])
	var fintas0: int = int(cuenta.get("finta", 0))
	var mord_f: int = cv2.mordiscos
	_f.set("forzar_finta", true)
	await avanzar_s(14.0)
	_f.set("forzar_finta", false)
	cuenta = _f.get("cuenta")
	_ok("10 la finta se da la vuelta antes de morder", int(cuenta.get("finta", 0)) - fintas0 >= 2 and cv2.mordiscos - mord_f <= 1, "fintas %d, mordiscos en ese rato %d" % [int(cuenta.get("finta", 0)) - fintas0, cv2.mordiscos - mord_f])

	# --- fase 3: aullido, cadenas y agotamiento ---
	for b in braseros:
		(b as Reactivo3D).encender_llama()
	_jefe.health = Guion.VIDA * 0.3
	await avanzar(4)
	cuenta = _f.get("cuenta")
	_ok("11 al 30 % aúlla y apaga todas las antorchas", int(_f.get("fase")) == 3 and int(cuenta.get("aullido", 0)) == 1 and braseros.all(func(b) -> bool: return not bool(b.is_lit)))
	_ok("12 unos segundos sin rescoldos y parado aullando", float(_g.get("t_sin_rescoldos")) > 0.0 and _jefe.stun_timer > 0.0, "%.1f s sin rescoldos" % float(_g.get("t_sin_rescoldos")))
	var mord0: int = cv2.mordiscos
	await avanzar_s(30.0)
	cuenta = _f.get("cuenta")
	print("INFO  fase 3, 30 s de pelea: ataques encadenados %d · agotamientos %d · mordiscos %d" % [int(cuenta.get("cadena", 0)), int(cuenta.get("exhausto", 0)), cv2.mordiscos - mord0])
	_ok("13 encadena ataques", int(cuenta.get("cadena", 0)) >= 2, str(int(cuenta.get("cadena", 0))))
	_ok("14 queda exhausto tras la cadena", int(cuenta.get("exhausto", 0)) >= 1, str(int(cuenta.get("exhausto", 0))))
	_ok("15 las antorchas se pueden volver a encender", _reencender(braseros[1]))
	# Dos carreras esquivadas sin pasar por MORDER. La primera prepara el regreso.
	_jefe.stun_timer = 0.0
	cv2._volver_a_orbitar()
	_f.set("_en_cadena", 0)
	_f.set("_t_cadena", 0.0)
	_f.call("_cadenas", 0.01, _jefe, cv2, true, CanouroV2.Fase.EMBESTIDA, true)
	_ok("16 esquivar también provoca el regreso", float(_f.get("_t_cadena")) > 0.0)
	_f.call("_cadenas", 0.5, _jefe, cv2, false, CanouroV2.Fase.ORBITA, false)
	_ok("17 el regreso empieza con otro aviso completo", cv2.fase == CanouroV2.Fase.EMBESTIDA and not cv2.corriendo_recto and cv2._t_fase == 0.0)
	cv2._volver_a_orbitar()
	_f.call("_cadenas", 0.01, _jefe, cv2, true, CanouroV2.Fase.EMBESTIDA, true)
	_ok("18 esquivar ambas deja dos segundos para atacar", is_equal_approx(_jefe.stun_timer, 2.0))
	_jefe.stun_timer = 0.0
	_f.set("_t_cadena", 0.3)
	cv2.disipar()
	_f.call("_cadenas", 0.01, _jefe, cv2, false, CanouroV2.Fase.ORBITA, false)
	_ok("19 la luz cancela el regreso", float(_f.get("_t_cadena")) == 0.0)


func _reencender(b: Reactivo3D) -> bool:
	b.encender_llama()
	return bool(b.is_lit)


func _limpiar_rastro() -> void:
	for tr in (_f.get("rastro") as Array):
		if is_instance_valid(tr["nodo"]):
			(tr["nodo"] as Node).queue_free()
	(_f.get("rastro") as Array).clear()
	(_g.get("motes") as Array).clear()
