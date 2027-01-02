class_name Pj3D
extends "res://jugador/pj/pj_lanzar.gd"

## ---------------------------------------------------------------------------------------------------------------------
## ESTRUCTURA DEL ARCHIVO (27/12/2026): este script se partió en una cadena de herencia (tools/trocear_gd.py), sin cambiar nada de lo que hace.
## Cada capa extiende la anterior; este archivo es la última: conserva la carga (`cargar`, `validar`), `_process` y las consultas estáticas,
## y es el que se usa (`class_name Pj3D`).
##   jugador/pj/pj_datos.gd       datos: tablas de clips y modelos, estado común y `glb_de`.
##   jugador/pj/pj_clips.gd       buscar y reproducir los clips de cada rol; duración, ritmo y consultas.
##   jugador/pj/pj_aspecto.gd     materiales, luz, rim, silueta, sombra, alto y escala.
##   jugador/pj/pj_cuerpo.gd      proporciones, postura, giro del cuerpo y la cabeza, huesos.
##   jugador/pj/pj_equipo.gd      ropa, piezas de equipo y de mano, arco y flecha, chispas.
##   jugador/pj/pj_retoques.gd    correcciones de los clips al cargar.
##   jugador/pj/pj_goblin.gd      empujado, levantarse, mano quemada y ataque doble de los goblins.
##   jugador/pj/pj_libro.gd       el grimorio en las manos y su ceremonia.
##   jugador/pj/pj_acciones.gd    voltereta, beber, golpes, reacciones y clips de marcha.
##   jugador/pj/pj_lanzar.gd      lanzar y apuntar: cast points, casteo con el libro y conjuro.
## OJO: `get_script_constant_map()`, `get_script_method_list()` y `source_code` de ESTE script solo devuelven lo suyo, no lo heredado:
## usa `ConstantesGuion.de(script)` / `ConstantesGuion.fuente(script)` (nucleo/constantes_guion.gd), que recorren toda la cadena.

## Un personaje del pipeline como modelo 3D vivo (la chibi, hero_v2...). Sin sprites ni atlas:
## se carga el GLB maestro de res://arte/modelos/<id>.glb, se apoya en el suelo y se anima con el
## AnimationPlayer del propio modelo. Se gira libremente hacia donde se mueve (no hay 8 filas).

## Si cada personaje se valida al cargarlo (una vez por id y sesión).
static var validar_al_cargar: bool = true

static var _validados: Dictionary = {}

func cargar(p_id: String) -> bool:
	personaje = p_id
	id = String(CUERPO_DE.get(p_id, p_id))
	malla = malla_de(p_id)
	_atuendo_vigente = false
	var ruta: String = "res://arte/modelos/%s.glb" % malla
	if not ResourceLoader.exists(ruta):
		push_warning("Pj3D: falta %s. Ejecuta poc_25d\\COPIAR_MODELOS.cmd y abre Godot para que lo importe." % ruta)
		return false
	var escena: PackedScene = load(ruta) as PackedScene
	if escena == null:
		push_warning("Pj3D: %s no se pudo cargar como escena." % ruta)
		return false
	_modelo = escena.instantiate() as Node3D
	add_child(_modelo)
	_dar_forma(_modelo)
	_apoyar_en_el_suelo(_modelo)
	_preparar_materiales(_modelo)
	set_brillo_ojos()
	_relajar_manos()     # antes de traducir los clips: ClipsFamilia lee el reposo de los dedos (no tienen pista) y así los deja en todos los clips

	var aps: Array[Node] = _modelo.find_children("*", "AnimationPlayer", true, false)
	if aps.is_empty():
		_ap = _poner_clips_de_familia(glb_de(id))
		if _ap != null:
			aps.append(_ap)
	if not aps.is_empty():
		_ap = aps[0] as AnimationPlayer
		_poner_clips_extra(_ap)
		for nombre in _ap.get_animation_list():
			_ap.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
		_preparar_empujado()
		_preparar_mano_quemada()
		_preparar_ataque_doble()
		_arbol = ArbolAnimPj.new()
		_arbol.name = "ArbolAnim"
		_ap.get_parent().add_child(_arbol)
		_arbol.montar(_ap, grafo, _buscar_clip("cast_conjuro_mantener") if id == "jugadora_intermedia" else "")

	_anular_raiz("roll")
	_colocar_nado()
	_acortar_paso()
	_calmar_cabeza()
	_aplicar_factor_zancada()
	_corregir_postura()
	if id == "jugadora_intermedia" and _ap != null:
		preload("res://jugador/correcciones_revision_jugadora.gd").aplicar(_ap, _esqueleto())
		_montar_golpe_grimorio()
		_reacciones_mid = ReaccionesMid.preparar(_ap, _esqueleto())
	if id == "goblin_warrior_chibi" and _ap != null:
		preload("res://jugador/correcciones_revision_goblin.gd").aplicar(_ap, _esqueleto())
	if _ap != null:
		preload("res://jugador/correcciones_revision_npc.gd").aplicar(id, _ap, _esqueleto())
	# Elemental de bosque: sus clips traen la cadera desplazada (attack se adelanta 0,3 y acaba 8 cm fuera de sitio; walk se
	# balancea ±0,33; hit_fire acaba 7 cm atrás). El Juego es quien lo mueve, así que se queda en su sitio: si no, al
	# cambiar de clip el modelo salta de golpe (los «tirones»).
	if id.begins_with("elemental"):
		for rol in ["attack", "walk", "hit"]:
			_anular_raiz(rol)
	for rol in (RAIZ_ANULADA.get(id, []) as Array):
		_anular_raiz(String(rol))
	_crear_proporcion()
	if personaje == "jugadora_intermedia":
		var sk_pelo := _esqueleto()
		var pelo := preload("res://jugador/pelo_suelto_3d.gd").new()
		pelo.name = "PeloSuelto"
		sk_pelo.add_child(pelo)
		pelo.preparar(sk_pelo, casteo_libro_activo)
	_equipo = Equipo3D.equipar(personaje, _modelo)
	_marcar_equipo()
	if CON_PUNO.has(id):
		_poner_punos()
	if id == "jugadora_base":
		_ajustar_resguardo(true)
	for prenda in (ROPA_FIJA.get(personaje, []) as Array):
		poner_ropa(String(prenda))
	vestir_por_defecto()
	_crear_sombra()
	set_rol_visual(_rol_por_defecto())
	set_modo_luz(modo_luz)
	jugar("idle")
	if validar_al_cargar and not _validados.has(personaje):
		_validados[personaje] = true
		var avisos: PackedStringArray = validar()
		for a in avisos:
			push_warning("Pj3D[%s]: %s" % [id, a])
	return true

## El segundo del clip del rol `nombre` (a velocidad 1) en que ocurre lo que el Juego sincroniza (INSTANTE_CLIP); 0 si el rol no tiene.
static func instante_clip_de(p_id: String, nombre: String) -> float:
	return float((INSTANTE_CLIP_MODELO.get(p_id, {}) as Dictionary).get(nombre, INSTANTE_CLIP.get(nombre, 0.0)))

static func instante_clip(nombre: String) -> float:
	return float(INSTANTE_CLIP.get(nombre, 0.0))

func _process(delta: float) -> void:
	_actualizar_agarre_baston(delta)
	_actualizar_cabeza(delta)
	_actualizar_inclinacion(delta)
	_actualizar_equipo_solo_en()
	if not _juguete.is_empty():
		sincronizar_juguete()    # juguete: el tinte que Combate3D escribe en el material de control pasa al shader
	_seguir_conjuro()
	if _cp.is_empty() or _arbol == null or not _arbol.listo():
		return
	# `posicion()` es relativa al recorte [a, b]; el instante, en segundos absolutos del clip como siempre. El congelado es la velocidad 0 del árbol:
	# se queda en el primer fotograma que pasa del instante (≤ 1 fotograma de diferencia con el seek exacto de antes).
	var t: float = float(_cp["a"]) + _arbol.posicion()
	if float(_cp["hold"]) > 0.0:
		_cp["hold"] = float(_cp["hold"]) - delta
		if float(_cp["hold"]) <= 0.0:
			_arbol.retenido = false
		return
	if not bool(_cp["paso"]) and t >= float(_cp["t_inst"]):
		_cp["paso"] = true
		_arbol.poner_vel_estado(float(_cp.get("vel_despues", _cp["vel"])))     # 9/12: pasado el instante, la salida va a la velocidad de siempre
		if float(_cp["sostener"]) > 0.0:
			_arbol.retenido = true
			_cp["hold"] = float(_cp["sostener"])
			return
	if not bool(_cp["fin"]) and t >= float(_cp["b"]) - 0.001:
		_cp["fin"] = true
		_arbol.retenido = true

## Tipo de personaje para la lista mínima de clips: heroe, goblin, arquero o npc.
static func tipo_de(p_id: String) -> String:
	if p_id.begins_with("golem"):
		return "golem"
	if p_id == "goblin_chaman":
		return "chaman"
	if p_id.begins_with("goblin_archer"):
		return "arquero"
	if p_id == "goblin_base":
		return "npc"   # goblin NPC (trabaja y habla), no enemigo: sin attack/hit/death
	if p_id.begins_with("goblin"):
		return "goblin"
	if p_id.begins_with("elemental"):
		return "elemental"
	if p_id.begins_with("lober") or p_id == "lince" or p_id == "gatipedro":
		return "bestia"
	if p_id.begins_with("chibi_elf") or p_id == "chibi_test" or p_id.begins_with("hero") or p_id.begins_with("woodland_wanderer") or p_id == "jugadora_base" or p_id == "jugadora_intermedia":
		return "heroe"
	return "npc"

## Comprueba el GLB cargado (DISENO_FUTURO §5, versión 3D): clips mínimos de su tipo, que los clips "en su sitio"
## no arrastren la cadera, y que la escala del modelo sea la de un personaje de ~1,7. Devuelve los avisos
## (vacío = todo bien); cargar() los saca por consola, como hacía ActorAnimator._check_sheets.
func validar() -> PackedStringArray:
	var avisos := PackedStringArray()
	if _modelo == null:
		return avisos
	if _ap == null:
		avisos.append("el GLB no trae AnimationPlayer: no hay ningún clip")
		return avisos
	var tipo: String = tipo_de(id)
	for rol in MINIMOS[tipo]:
		var clip: String = _buscar_clip(String(rol))
		if clip == "":
			var buscado: Array = CLIPS_DE.get(id, {}).values() + SINONIMOS.get(rol, [rol])
			avisos.append("falta el clip '%s' de un %s (busca: %s). Clips del GLB: %s" % [rol, tipo,
				", ".join(PackedStringArray(buscado)), ", ".join(_ap.get_animation_list())])
			continue
		if EN_SITIO.has(rol):
			var d: float = _desplazamiento(clip)
			if d > float((DESPLAZA_PERMITIDO.get(id, {}) as Dictionary).get(rol, DESPLAZA_MAX)):
				avisos.append("el clip '%s' (%s) arrastra la cadera %.2f alturas de cadera: se verá fuera de su sitio" % [rol, clip, d])
	if not _caja_vacia and (_caja.size.y < ALTO_BRUTO.x or _caja.size.y > ALTO_BRUTO.y):
		avisos.append("el modelo mide %.2f unidades tal como viene (se espera %.1f–%.1f, ~1,7): ¿escala en cm o en m?" % [
			_caja.size.y, ALTO_BRUTO.x, ALTO_BRUTO.y])
	return avisos

## Cuánto se aleja la cadera de su primera posición en el plano del suelo durante un clip, en alturas de cadera
## (0 = en su sitio). Lee la pista de posición del hueso "Hips"; 0 si el clip no la tiene.
func _desplazamiento(clip: String) -> float:
	var anim: Animation = _ap.get_animation(clip)
	if anim == null:
		return 0.0
	for i in range(anim.get_track_count()):
		if anim.track_get_type(i) != Animation.TYPE_POSITION_3D:
			continue
		if not String(anim.track_get_path(i)).to_lower().ends_with("hips"):
			continue
		var n: int = anim.track_get_key_count(i)
		if n < 2:
			return 0.0
		var p0: Vector3 = anim.track_get_key_value(i, 0)
		var alto: float = maxf(absf(p0.y), 0.0001)
		var mas: float = 0.0
		for k in range(1, n):
			var p: Vector3 = anim.track_get_key_value(i, k)
			mas = maxf(mas, Vector2(p.x - p0.x, p.z - p0.z).length())
		return mas / alto
	return 0.0
