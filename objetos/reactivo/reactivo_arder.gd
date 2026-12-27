@abstract
# Reactivo3D · combustión: prender, carbonizar, contagiar por contacto, apagar, consumir, rebrotar y derrumbar la torre.
extends "res://objetos/reactivo/reactivo_estados.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _fin_avivado() -> void

const ARDE_ASTILLADO_X: float = 0.5        ## la leña astillada por la tierra arde el doble de rápido (menos tiempo de llama y paso abierto antes)

var _calor_extra: float = 0.0            ## s que el calor le ha quitado ya a la leña que arde

func can_burn() -> bool:
	return tiene_papel(P_INFLAMABLE) and estado == EstadoObj.SANO and not esta_mojado() and not helada and _congelado_s <= 0.0 and _escarcha_s <= 0.0

## Segundos que tarda ESTA pieza en consumirse (la fila de su tipo; astillada, la mitad).
func t_arder() -> float:
	return float(_num_combustible()[0]) * (ARDE_ASTILLADO_X if astillado else 1.0)

func _montar_combustion() -> void:
	var previo: float = 0.0
	var guardado: Dictionary={}
	if is_instance_valid(_combustion):
		previo = _combustion.progreso
		guardado=_combustion.estado_carbonizacion()
		_combustion.free()
		_combustion = null
	if visual == null or not Ocluso3D.usar_quemado_disolver: return
	_combustion = preload("res://presentacion/combustion_objeto_3d.gd").new()
	add_child(_combustion)
	_combustion.montar(visual,tipo == "telarana",tipo in ["tronco","puerta_goblin","torre_goblin"] and not has_meta("tocon"))
	_combustion.restos_ceniza = MATERIAL_POR_TIPO.get(tipo,"") == "vegetal" and not has_meta("tocon")   # 7/12 (MS-320): la mata deja ceniza con brasas
	if _combustion.materiales.is_empty() or _combustion.puntos.is_empty():
		_combustion.free()
		_combustion = null
	else:
		var clave: String=_clave_carbonizacion()
		if guardado.is_empty() and clave!="":
			var dato: Variant=Flags.i().valor(clave,"")
			if dato is String and dato!="":
				var valor: Variant=JSON.parse_string(dato)
				if valor is Dictionary: guardado=valor
		if not guardado.is_empty(): _combustion.restaurar_carbonizacion(guardado)
		if estado == EstadoObj.ARDIENDO:
			_combustion.prender()
			_combustion.actualizar(maxf(previo,_t/maxf(t_arder(),0.01)))

func _clave_carbonizacion() -> String:
	return clave_carbonizacion if clave_carbonizacion!="" else (flag_consumido+".carbonizacion" if flag_consumido!="" else "")

func _guardar_carbonizacion() -> void:
	var clave: String=_clave_carbonizacion()
	if clave=="" or _combustion==null or _combustion.progreso<=0.0: return
	Flags.i().poner(clave,JSON.stringify(_combustion.estado_carbonizacion()))

func ignite(_desde: Vector3 = Vector3.INF) -> void:
	if not can_burn():
		return
	estado = EstadoObj.ARDIENDO
	is_lit = true
	_reaccionar(Mundo3D.R_PRENDIDO)
	_t = 0.0
	_calor_extra = 0.0
	_t_contagio = 0.0
	var d: Array = _num_combustible()
	if _combustion != null:
		_combustion.prender(_desde)
	else:
		_llama = VfxReaccion3D.llama_vertical(self, Vector3.ZERO, float(d[2]), 1.15 * float(d[1]))
		_luz = _crear_luz(Color(1.0, 0.6, 0.3), 0.9, 3.0, Vector3(0.0, 0.8, 0.0))
		LuzTitila3D.aplicar(_luz)
	_snd_fuego = Sfx3D.ambiente(self, "fuego")
	_ver_ardiendo(true)
	if _hay_comun():
		if _tween != null and _tween.is_valid():
			_tween.kill()                   # un apagado anterior aún volviendo a sano no puede pelearse con el frente
		_poner_quemado(0.0)                 # lo sube _process con el tiempo que lleva ardiendo
	else:
		_animar_k(1.0)
	set_process(true)
	if hierba_cerca.is_valid():
		hierba_cerca.call(global_position, CONTAGIO, Vector3.ZERO)

## 7/12: ¿prendió toda la familia de rebrote a la vez? (ver REBROTE_VENTANA). Un hermano ya liberado cuenta como consumido.
func _familia_prendio_junta() -> bool:
	for n in rebrote_familia:
		if n == self or not is_instance_valid(n):
			continue
		var h: Reactivo3D = n as Reactivo3D
		if h == null or h.estado == EstadoObj.CONSUMIDO:
			continue
		if h.estado != EstadoObj.ARDIENDO or absf(h._t - _t) > rebrote_ventana:
			return false
	return true

## 14/12 (RF02): lo que arde sin `se_consume` (un tronco que hace de paso) se apaga solo al acabar su tiempo y se queda EN PIE, chamuscado: sigue bloqueando o
## sirviendo de cruce como antes, no suelta nada y no vuelve a prender (`agotado`). Mientras ardió sí pasó la llama si tiene `propaga_llama`.
## Límite conocido: `agotado` no se guarda en la partida; al volver al nivel la pieza vuelve a estar sana.
func _quedar_chamuscado() -> void:
	estado = EstadoObj.SANO
	is_lit = false
	agotado = true
	_t = 0.0
	_quitar_fuego()
	_ver_ardiendo(false)
	remove_from_group(GRUPO_ARDE)
	fx.ceniza(global_position)
	chamuscado.emit(celda)
	set_process(_mojado_s > 0.0 or _hay_relojes())

## 7/12: la raíz rebrota: vuelve a sana, sin llama y sin chamuscado (el chamuscado vuelve a cero con un fundido).
func _rebrotar() -> void:
	estado = EstadoObj.SANO
	is_lit = false
	_t = 0.0
	_quitar_fuego()
	if _clave_carbonizacion() != "":
		Flags.i().quitar(_clave_carbonizacion())
	if _combustion != null and _combustion.has_method("reiniciar"):
		_combustion.call("reiniciar")
	_ver_ardiendo(false)
	_k = maxf(_k, _quemado_v)
	_animar_k(0.0)
	fx.ceniza(global_position)
	rebrotado.emit(celda)
	set_process(_mojado_s > 0.0 or _hay_relojes())

func _apagar() -> void:
	estado = EstadoObj.SANO
	is_lit = false
	_reaccionar(Mundo3D.R_APAGADO_AGUA)             # solo lo apaga el agua o el frío (`humedo` en on_spell_hit); el viento no apaga, lleva la llama
	_quitar_fuego()
	if _combustion != null:
		_combustion.apagar()
		_guardar_carbonizacion()
	_ver_ardiendo(false)
	_k = maxf(_k, _quemado_v)               # el fundido a sano parte de lo que llevara quemado (con el material común _k no se anima mientras arde)
	_animar_k(0.0)
	fx.vapor(global_position + Vector3(0.0, 0.5, 0.0))
	set_process(false)

func _consumir() -> void:
	if estado == EstadoObj.CONSUMIDO: return
	estado = EstadoObj.CONSUMIDO
	if _clave_carbonizacion()!="": Flags.i().quitar(_clave_carbonizacion())
	if flag_consumido != "": Flags.i().poner(flag_consumido)
	if has_meta("tocon") and get_parent() is Node3D:
		var medida: Vector3 = Pieza3D._caja(visual,Transform3D.IDENTITY).size if visual != null else Vector3.ZERO
		preload("res://presentacion/estados_blender_3d.gd").restos(get_parent(),global_transform,true,medida)
	is_lit = false
	_reaccionar(Mundo3D.R_CONSUMIDO)
	_quitar_fuego()
	var t_derrumbe: float = _derrumbar_torre() if tipo == "torre_goblin" else 0.0      # 13/12: la torre goblin se derrumba antes de deshacerse
	if _combustion != null and t_derrumbe <= 0.0:
		_combustion.consumir()
	fx.ceniza(global_position)
	collision_layer = 0
	remove_from_group(GRUPO_ARDE)
	consumido.emit(celda)
	if tiene_papel(P_INFLAMABLE) and tiene_papel(P_DEJA_PRODUCTO):
		productos_dados += 1
		_soltar(Botin.tirar(TABLA_QUEMADO))        # F1: al consumirse un seto, tronco o puerta goblin cae lo de `seto_quemado` (30 % carbón) en su casilla
	set_process(false)
	var tw := create_tween()
	tw.set_parallel(true)
	if _hay_comun():
		# V6: se deshace por celdas con el borde brillante en vez de aplastarse; carbonizado del todo (ceniza) mientras tanto.
		_poner_quemado(1.0)
		tw.tween_method(_poner_disolver, 0.0, 1.0, T_DISOLVER).set_delay(t_derrumbe)
	else:
		tw.tween_property(self, "scale", Vector3(1.0, 0.05, 1.0), T_DISOLVER).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN).set_delay(t_derrumbe)
	for s in _sprites:
		tw.tween_property(s[0], "modulate:a", 0.0, 0.5)
	tw.chain().tween_callback(queue_free)

## 13/12 (Pablo, revisión de reactivos, torre goblin: «Mejorar cómo colapsa al final»): la torre quemada no se deshace de pie. Cruje y se ladea, cede y cae de
## lado hundiéndose un poco, levanta polvo y astillas carbonizadas al dar en el suelo y deja las tablas quemadas; solo entonces se deshace. Devuelve los
## segundos que dura la caída (lo que espera la disolución); 0 si no hay modelo que tumbar.
const T_TORRE_CRUJE: float = 0.4

const T_TORRE_CAE: float = 0.6

const T_TORRE_REPOSA: float = 0.5

func _derrumbar_torre() -> float:
	if visual == null or not is_inside_tree():
		return 0.0
	if _combustion != null:
		_combustion.ardiendo = false
		for f in _combustion.focos: f.visible = false       # las llamas no giran con el modelo: fuera antes de tumbarlo
	var alto: float = maxf(1.0, Pieza3D._caja(visual, Transform3D.IDENTITY).size.y)
	var lado: float = -1.0 if (celda.x + celda.y) % 2 == 0 else 1.0          # hacia el este o el oeste: de lado a la cámara, que se vea caer
	var base_y: float = visual.position.y
	var padre: Node3D = get_parent() as Node3D
	var aqui: Vector3 = global_position
	var cae := create_tween()
	cae.tween_property(visual, "rotation:z", 0.10 * lado, T_TORRE_CRUJE * 0.5)
	cae.tween_property(visual, "rotation:z", 0.06 * lado, T_TORRE_CRUJE * 0.2)
	cae.tween_property(visual, "rotation:z", 0.20 * lado, T_TORRE_CRUJE * 0.3)
	cae.tween_callback(func() -> void:
		Sfx.play(self, "derrumbe", 0.8)
		if padre != null: VfxPuzle3D.polvo(padre, aqui + Vector3(0.0, 0.3, 0.0), 1.0))
	cae.tween_property(visual, "rotation:z", 1.42 * lado, T_TORRE_CAE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	cae.parallel().tween_property(visual, "position:y", base_y - 0.18, T_TORRE_CAE)
	cae.tween_callback(func() -> void:
		var golpe: Vector3 = aqui + Vector3(-lado * alto * 0.55, 0.2, 0.0)
		if padre != null:
			VfxPuzle3D.polvo(padre, golpe, 1.6)
			VfxPuzle3D.polvo(padre, aqui + Vector3(-lado * alto * 0.15, 0.2, 0.0), 1.2)
			preload("res://presentacion/feedback_objeto_3d.gd").rafaga(padre, golpe + Vector3(0.0, 0.3, 0.0), "astilla", Color(0.10, 0.07, 0.05), 14, 3.0)
		if _combustion != null: _combustion.consumir())     # ahora sí: tablas carbonizadas y cola de humo
	cae.tween_property(visual, "rotation:z", 1.36 * lado, 0.12)             # rebota un poco y se asienta
	cae.tween_property(visual, "rotation:z", 1.42 * lado, 0.12)
	return T_TORRE_CRUJE + T_TORRE_CAE + T_TORRE_REPOSA

## La telaraña de modelos (PruebaTest2._poner_telarana) trae dos hijas en `visual`: "sana" y "ardiendo" (la red con brasas).
## Sin ellas (la de Formas3D, otro combustible) no hace nada: basta el chamuscado del material.
func _ver_ardiendo(si: bool) -> void:
	if _combustion != null: return   # conservar la red sana: el shader consume sus hilos
	if visual == null:
		return
	var sana: Node3D = visual.get_node_or_null("sana") as Node3D
	var ardiendo: Node3D = visual.get_node_or_null("ardiendo") as Node3D
	if sana == null or ardiendo == null:
		return
	sana.visible = not si
	ardiendo.visible = si

func _quitar_fuego() -> void:
	_fin_avivado()
	Sfx3D.parar(_snd_fuego)
	_snd_fuego = null
	if _llama != null and is_instance_valid(_llama):
		_llama.morir()
	_llama = null
	if _luz != null and is_instance_valid(_luz):
		_luz.queue_free()
	_luz = null

## ¿Está esto ardiendo ahora? Un inflamable en llamas o una fogata / un brasero encendidos (A2). Es el «está ardiendo» de la regla de Pablo.
func esta_ardiendo() -> bool:
	return estado == EstadoObj.ARDIENDO or (tiene_papel(P_FUENTE_FUEGO) and is_lit)

## ¿Pasa la llama, ahora, a lo inflamable que lo TOCA con el cuerpo? Arde Y (propaga la llama O es fuente de fuego). Lo que arde con
## `-propaga_llama` se consume sin pasarla, igual que en `_contagiar`.
func emite_fuego_por_contacto() -> bool:
	return esta_ardiendo() and (tiene_papel(P_PROPAGA_LLAMA) or tiene_papel(P_FUENTE_FUEGO))

## Contagia a los objetos que arden de alrededor (y a la hierba, vía `hierba_cerca`): `viento` ≠ 0 = solo en su cono.
## A2: esto es el «vecino de rejilla» (ver la cabecera): el contacto entre PIEZAS de casillas vecinas. El contacto con CUERPOS (goblins, flechas)
## va por `toca_punto` desde `Combate3D`.
func _contagiar(radio: float, viento: Vector3) -> void:
	# 17/12: las raíces que rebrotan no pasan la llama a otros setos, pero si TODO su grupo arde a la vez sí encienden el brasero de mecha que tocan
	# (la mecha de la sala central de Terra Fina no podía llegar nunca a su brasero).
	var solo_braseros: bool = false
	if not tiene_papel(P_PROPAGA_LLAMA):      # lo que arde pero no propaga (`-propaga_llama`) se consume sin pasar la llama
		if rebrote_familia.is_empty() or not _familia_prendio_junta():
			return
		solo_braseros = true
	for otro in get_tree().get_nodes_in_group(GRUPO_ARDE):
		if otro == self or not is_instance_valid(otro) or not otro.has_method("can_burn"):
			continue
		# 7/12 (lámina de fuego del bosque, «la mecha bifurcada»): un brasero `por_hierba` también lo prende la llama de un seto vecino, no solo la hierba.
		var brasero_mecha: bool = otro is Reactivo3D and (otro as Reactivo3D).enciende_por_hierba and not (otro as Reactivo3D).is_lit
		if not brasero_mecha and (solo_braseros or not otro.can_burn()):
			continue
		var hacia: Vector3 = (otro as Node3D).global_position - global_position
		hacia.y = 0.0
		if hacia.length() > radio:
			continue
		if viento != Vector3.ZERO and hacia.normalized().dot(viento.normalized()) < PUNTO_VIENTO:
			continue
		if brasero_mecha:
			(otro as Reactivo3D).encender_llama()
		else:
			otro.ignite(global_position)
	if not solo_braseros:
		QUIMICA.llama_vecina(get_tree(), global_position, radio, tipo, viento)      # 22/12: setas, ramas, cajas y colmenas de al lado
	if hierba_cerca.is_valid() and not solo_braseros:
		hierba_cerca.call(global_position, radio, viento)


## --- Tótems ---
