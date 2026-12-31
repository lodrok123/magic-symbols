class_name Reactivo3D
extends "res://objetos/reactivo/reactivo_tinaja.gd"

## ---------------------------------------------------------------------------------------------------------------------
## ESTRUCTURA DEL ARCHIVO (27/12/2026): este script se partió en una cadena de herencia (tools/trocear_gd.py), sin cambiar nada de lo que hace.
## Cada capa extiende la anterior; este archivo es la última: conserva el ciclo de vida (`preparar`, `_ready`, `_process`, `_physics_process`,
## `_unhandled_input`, `_exit_tree`), el impacto (`on_spell_hit`) y el punto de activación, y es el que se usa (`class_name Reactivo3D`).
##   objetos/reactivo/reactivo_datos.gd         datos: señales, grupos, medidas, combustibles y fuentes, estado y variables comunes.
##   objetos/reactivo/reactivo_papeles.gd       papeles y material de cada tipo: qué es la pieza y qué puede hacer.
##   objetos/reactivo/reactivo_aspecto.gd       aspecto y cuerpo: materiales, tintes, quemado, luz, caja de acierto y cambio de modelo.
##   objetos/reactivo/reactivo_reaccion.gd      decisión: qué le hace un hechizo (`reaccion_a`, `spell_reacts`), partes e inspector.
##   objetos/reactivo/reactivo_estados.gd       estados con reloj (mojado, congelado, enredado, conducción) y lo que se recoge (sacudir, helar).
##   objetos/reactivo/reactivo_arder.gd         combustión: prender, contagiar, apagar, consumir, rebrotar y derrumbar.
##   objetos/reactivo/reactivo_fuentes.gd       fogatas y braseros: encender y apagar, calor del haz, relé y brasero que va y viene.
##   objetos/reactivo/reactivo_mecanismos.gd    tótem, cristal emisor de rayo, puente, placa de peso, surtidor, cuenco y la nube de vapor.
##   objetos/reactivo/reactivo_tinaja.gd        tinaja: llenarse, inclinarse, verter, volcar y el material del agua que corre.
## OJO: `get_script_constant_map()`, `get_script_method_list()` y `source_code` de ESTE script solo devuelven lo suyo, no lo heredado:
## usa `ConstantesGuion.de(script)` / `ConstantesGuion.fuente(script)` (nucleo/constantes_guion.gd), que recorren toda la cadena.

## Se llama una vez, con `visual` ya hijo (o sin él), antes de añadirlo al árbol.
func preparar(p_tipo: String, p_celda: Vector2i, p_elemento: String, p_fx: Vfx3D, p_visual: Node3D) -> void:
	tipo = p_tipo
	celda = p_celda
	elemento = p_elemento
	fx = p_fx
	visual = p_visual


## --- Papeles: consulta ---

func _ready() -> void:
	add_to_group(GRUPO_REACTIVO)
	if tipo == "brasero":
		add_to_group(GRUPO_BRASERO)          # 28/11: `busca` persigue braseros apagados (HechizoVivo._buscar)
	var reacciona: bool = tipo != "puente"
	collision_layer = Lanzador3D.CAPA_REACTIVO if reacciona else 0
	collision_mask = 0xFFFFF if tipo == "placa" else 0
	monitoring = tipo == "placa"
	monitorable = reacciona
	var alto: float = _alto_cuerpo()
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(float(ANCHO_CUERPO.get(tipo, S * (0.7 if tipo == "placa" else 0.9))), alto, float(FONDO_CUERPO.get(tipo, S * (0.7 if tipo == "placa" else 0.9))))
	forma.shape = caja
	forma.position = Vector3(S * 0.5 if tipo == "puente" else 0.0, alto * 0.5, 0.0)
	_ajustar_cuerpo(caja, forma)
	if tipo == "emisor_rayo":          # el cristal: `tipo` del Reactivo es «emisor_rayo»; «roca_cristal» es el tipo del marcador, no este
		forma.position += Vector3(0.0, 0.0, 0.0)      # después de _ajustar_cuerpo, que recoloca la caja y se comería el desvío
	add_child(forma)
	_forma_cuerpo = forma                       # A2: `toca_punto` mide contra esta caja
	_recoger_materiales()
	if tipo == "seto":
		_montar_hojarasca()
	if tiene_papel(P_INFLAMABLE):
		_montar_combustion()
		add_to_group(GRUPO_ARDE)
	if tiene_papel(P_PESADO):
		add_to_group(GRUPO_PESO)            # lo que pesa lo detectan las placas (antes solo el bloque de tierra y el empujable)
	if tiene_papel(P_SACUDIBLE):
		add_to_group(GRUPO_SACUDIBLE)       # el golpe F (GolpeCuerpo) los busca por aquí
	set_process_unhandled_input(false)       # solo lo helado se coge con E: se enciende en `_helar`
	if tiene_papel(P_FUENTE_FUEGO):
		add_to_group(Pulso3D.GRUPO_PULSABLE)    # fase 3 del Pulso: un pulso de FUEGO que llega al brasero lo enciende (`on_pulso`)
		_montar_fuente()
		set_process_unhandled_input(true)       # F3: con E, una llama encendida es una hoguera (`hoguera_abierta`)
	match tipo:                              # el montaje visual sigue por tipo: depende del modelo, no de cómo reacciona
		"totem":
			_montar_totem()
		"puente":
			rotation.z = deg_to_rad(80.0)       # plegado: levantado contra la orilla
		"placa":
			_pintar_emision(Color(0.5, 0.9, 0.6), 0.0)
			if visual != null:
				visual.position.y += ALZA_PLACA      # 13/12: el centro rehundido del modelo quedaba bajo la hierba y la placa se veía como un aro hueco
				_y_placa = visual.position.y
		"emisor_rayo":
			_montar_emisor()
		"surtidor":
			_montar_surtidor()
		"cuenco":
			_montar_cuenco()
	if visual != null:
		_feedback_materia = preload("res://presentacion/feedback_objeto_3d.gd").instalar(self,visual)
	set_process(false)
	set_physics_process(tipo == "placa")

## 12/10 (Pablo): PUNTO DE ACTIVACIÓN, en coordenadas del mundo: donde el hechizo «toca» este objeto y la acción se dispara. Antorcha/brasero,
## fogata, tótem y cristal: la parte de arriba (el cuenco, la piedra); la tinaja: la boca; el resto: el centro del cuerpo. El Lanzador lo usa
## para colocar el impacto y la chispa. (La caja de acierto es una columna que llega hasta él: acierta cualquier disparo por debajo.)
func punto_activacion() -> Vector3:
	match tipo:
		"surtidor":
			if _pivote != null and is_instance_valid(_pivote):
				return _pivote.to_global(BOCA_CENTRO - PIVOTE_TINAJA)
		"totem", "fogata", "brasero", "emisor_rayo":
			var ab: AABB = _aabb_visual()
			if ab.size.y > 0.05:
				return to_global(Vector3(ab.get_center().x, ab.end.y - PUNTO_BAJO_TECHO, ab.get_center().z))
		"seto", "tronco", "telarana":
			# 13/10 (P2): la caja de acierto de estos se ajusta a lo que SE VE (centro del visual), así que la mano los toca ahí; antes el
			# punto era la mitad del alto «de diseño» (p. ej. 1,0 en la telaraña) y no coincidía con la red.
			var av: AABB = _aabb_visual()
			if av.size.y > 0.05:
				return to_global(av.get_center())
	return to_global(Vector3(0.0, _alto_cuerpo() * 0.5, 0.0))

func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if _es_tinaja and vuelca and rune_data != null and Materia.golpea(Materia.de(hechizo if hechizo != null else rune_data)):
		volcar_hacia(direccion)
		return
	if rune_data != null and (_congelado_s>0.0 or _escarcha_s>0.0) and Materia.golpea(Materia.de(hechizo if hechizo != null else rune_data)) and get_parent() is Node3D:
		preload("res://presentacion/feedback_objeto_3d.gd").rafaga(get_parent(),global_position+Vector3.UP*0.5,"escarcha",Color(0.6,0.82,0.95),6)
	match _reaccion_por_parte(rune_data, hechizo):
		"hiela":
			_helar()
		"congela":
			_poner_congelado(true)
		"derrite":
			_escarcha_s = 0.0
			_poner_congelado(false)
		"enreda":
			_poner_enredado(true)
		"libera":
			_poner_enredado(false)
		"escarcha":
			_escarcha_s = ESCARCHA_S
			_tinte_estado()
			_actualizar_conductor()
			set_process(true)
		"calienta":
			_caliente_s = CALIENTE_S
			_tinte_estado()
			set_process(true)
		"seca":
			if tiene_papel(P_INFLAMABLE):
				_secar_lena()
				_dosis_calor += 1
			else:
				_conduce_s = 0.0
				_actualizar_conductor()
		"prende":
			if esta_mojado() and (has_meta("secadero") or String(Materia.de(hechizo if hechizo != null else rune_data).get("elemento", "")) == "magma"):
				_secar_lena()                                    # R2: el magma es calor fuerte: se salta la dosis y quita la humedad en el mismo golpe
			_escarcha_s = 0.0                                    # 21/12: con escarcha no se prende por contagio, pero este golpe la ha fundido (tela, magma)
			ignite(Lanzador3D.ultimo_impacto)
		"apaga":
			if tiene_papel(P_INFLAMABLE):
				_apagar()
			else:
				_apagar_fuente()
		"moja":
			if tiene_papel(P_CONDUCE):
				_conduce_s = T_CONDUCE
				_actualizar_conductor()
				set_process(true)
				return
			_mojar_lena()
		"crece":
			_mojar_lena()
			_reverdecer()
		"agita":
			_feedback_visual("hoja", Color(0.45, 0.62, 0.28), 6)
		"astilla":
			astillado = true
			_tinte_estado()
			_feedback_visual("astilla", Color(0.72, 0.52, 0.32), 10)
		"chamusca":
			_k = maxf(_k, _quemado_v)
			_animar_k(maxf(_k, CHAMUSCA_K))
			_feedback_visual("astilla", Color(0.16, 0.12, 0.10), 6)
		"aviva":
			_contagiar(CONTAGIO_VIENTO, direccion)
		"enciende":
			if not solo_mecha:
				_encender(true)
		"activa":
			_activar_totem()
		"brota":
			brotar()
		"vaporiza":
			_vaporizar()

## Lo helado se coge con E si la jugadora está cerca (ALCANCE_RECOGER u).
func _unhandled_input(ev: InputEvent) -> void:
	if tiene_papel(P_FUENTE_FUEGO):
		if is_lit and ev is InputEventKey and (ev as InputEventKey).pressed and not (ev as InputEventKey).echo and (ev as InputEventKey).is_action("interactuar") and _jugadora_junto(ALCANCE_HOGUERA):
			hoguera_abierta.emit(celda)
			get_viewport().set_input_as_handled()
		return
	if not helada or cogida or not (ev is InputEventKey):
		return
	var k: InputEventKey = ev as InputEventKey
	if not k.pressed or k.echo or not k.is_action("interactuar"):
		return
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
	var j: Node3D = lanz.get("jugador") as Node3D if lanz != null else null
	if j == null:
		return
	var d: Vector3 = j.global_position - global_position
	d.y = 0.0
	if d.length() > ALCANCE_RECOGER + Terreno3D.casilla * 0.3:
		return
	if recoger_helado():
		get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	if _conduciendo:
		_conduciendo = false
		NexoRayo3D.poner_conductor(celda, false, self)

func _process(delta: float) -> void:
	if _mojado_s > 0.0:
		_mojado_s = maxf(0.0, _mojado_s - delta)
		if _mojado_s <= 0.0:
			PiezaFuego3D.mojado(visual, false)
			_reaccionar(Mundo3D.R_SECADO)
	_avanzar_relojes(delta)
	if not _lleno_agua: _humedad_visual = maxf(0.0,_humedad_visual-delta/4.0)
	if _feedback_materia != null:
		var electrificada: bool = false
		if _conduciendo:
			for fuente in get_tree().get_nodes_in_group("emisor_rayo"):
				if (fuente.get("electrificada") as Array).has(celda): electrificada = true
		_feedback_materia.estado(maxf(_humedad_visual,maxf(_mojado_s/T_MOJADO,_conduce_s/T_CONDUCE)),maxf(_congelado_s/CONGELADO_S,_escarcha_s/ESCARCHA_S),_caliente_s/CALIENTE_S,1.0 if electrificada else 0.0)
	if rele_activo and is_lit:
		_avanzar_rele(delta)
	if estado != EstadoObj.ARDIENDO:
		if _mojado_s <= 0.0 and not (rele_activo and is_lit) and not _hay_relojes():
			set_process(false)
		return
	_t += delta
	if _hay_comun():
		_poner_quemado(clampf(_t / maxf(t_arder(), 0.01), 0.0, 1.0))
	if _combustion != null:
		_combustion.actualizar(_t / maxf(t_arder(),0.01))
		_guardar_carbonizacion()
	_t_contagio += delta
	if _t_contagio >= INTERVALO_CONTAGIO:
		_t_contagio = 0.0
		_contagiar(CONTAGIO, Vector3.ZERO)
	if _t >= t_arder():
		if not rebrote_familia.is_empty() and not _familia_prendio_junta():
			_rebrotar()
		elif not tiene_papel(P_SE_CONSUME):
			_quedar_chamuscado()
		else:
			_consumir()

func _physics_process(delta: float) -> void:
	if _vaiven.size() > 1:
		_mover_vaiven(delta)         # 28/11: solo los braseros con `ruta` (el resto no entra aquí)
		if tipo != "placa":
			return                   # lo de abajo es de la placa (el brasero no monitoriza áreas: get_overlapping_* daría error)
	if usado:
		set_physics_process(false)
		return
	for a in get_overlapping_areas():
		if a.is_in_group(GRUPO_PESO):
			pesar()
			return
	for b in get_overlapping_bodies():
		if b.is_in_group(GRUPO_PESO):
			pesar()
			return
	_ceder_placa(_jugadora_encima())
