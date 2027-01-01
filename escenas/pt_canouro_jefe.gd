extends Node
## SALA DE PRUEBA DEL CANOURO COMO JEFE (12/12/2026, encargo de Pablo). Solo para el nivel `PtCanouroJefe`: no toca al canouro del bosque.
## Pregunta que contesta: en una cueva muy oscura, ¿se lee un canouro grande del que solo se ven los ojos, y funcionan los dos caminos para quitarle el velo?
##   1. ANTORCHAS: cuatro en la arena y dos en los refugios. Se apagan solas a los 20 s.
##   2. MOTES DE LUZ: el cofre da un lote de 3 y hay motes SUELTOS por la arena que se recogen al pasar (hoy el `bulbo_luz`, lanzado con G). Donde cae deja un charco de luz MOTE_S s: si el jefe está o entra, pierde el velo.
## Fuera de la luz conserva el velo COLA_S s más y le rebrota. En esta sala un golpe de fuego NO se lo quita (`CanouroV2.fuego_disipa = false`): solo la luz.
## FasesJefe y GlifosJefe coordinan los ataques y la combustión del rastro sobre CanouroV2.
## Todo lo ajustable está en las constantes.

const CELDA_JEFE: Vector2i = Vector2i(6, 2)
const ESCALA: float = 2.2                   ## × el canouro normal (0,55 u de alto → ~1,2 u)
const MODELO: String = "canouro_jefe"       ## arte/modelos/canouro_jefe.glb (fuera de git: 57 MB, sin decimar). Si falta, sale el canouro normal a ESCALA
const ALTO_JEFE: float = 1.07               ## u de alto del modelo propio: el mismo cuerpo ×2,2 (este modelo es más bajo de orejas que el canouro normal)
const VIDA: float = 160.0                   ## el normal tiene 40
const OJO_IZQ: Vector3 = Vector3(-0.04, 0.146, 0.018)   ## ojos del velo en el marco del hueso Head del modelo propio (X = su derecha, Y = delante, Z = arriba)
const OJO_DER: Vector3 = Vector3(0.04, 0.146, 0.018)
## Rescoldo de las antorchas APAGADAS: una luz muy corta y tenue para que se sepa dónde están en la sala a oscuras (no cuenta como luz para el velo).
const RESCOLDO_COLOR: Color = Color(1.0, 0.42, 0.14)
const RESCOLDO_ENERGIA: float = 0.9
const RESCOLDO_RADIO: float = 1.6
const RESCOLDO_ALTO: float = 0.75
const NOMBRE: String = "Canouro, Señor de la Niebla"
## Cartel de jefe (PresentacionJefe: epíteto pequeño y nombre grande, y al acabar la barra de vida arriba). Sale al crearse el jefe.
const EPITETO_JEFE: String = "Señor de la Niebla"
const NOMBRE_JEFE: String = "Canouro"
## --- Animaciones propias del jefe (13/12): clips que el modelo ya traía y el canouro normal no usa. "" = no usar ese clip. ---
const CLIP_ANTES: String = "Eating"              ## antes de verte: come, de espaldas a la entrada, sin IA (`Combate3D.quieto`)
const CLIP_ENTRADA: String = "Jump_ToIdle"       ## al verte: salta, y con él sale el cartel de jefe
const CLIP_DESLUMBRADO: String = "Idle_HitReact2"   ## respingo al perder el velo por la luz
const CLIP_ATURDIDO: String = "Idle_2_HeadLow"   ## cabeza gacha mientras dura el aturdimiento de morder la burbuja
const CLIP_ZARPAZO: String = "Zarpazo"           ## segundo ataque: uno de cada ZARPAZO_CADA es zarpazo en vez de mordisco (mismo daño y mismo aviso)
const CLIP_SALTO: String = "Gallop_Jump"         ## el salto final de la embestida
const RADIO_DESPIERTA: float = 5.5               ## u: a esta distancia te ve y empieza la pelea (también si le llega luz o daño)
const T_DESLUMBRADO: float = 0.7                 ## s que se queda parado al perder el velo (0 = solo el gesto, sin pararse)
const ZARPAZO_CADA: int = 2                      ## 0 = nunca
const MOMENTO_ZARPAZO: float = 0.5               ## fracción del clip en la que cae el zarpazo (se acelera para que coincida con el aviso)
const D_SALTO: float = 2.8                       ## u de la jugadora a los que salta durante la embestida
const VEL_SALTO: float = 1.5                     ## velocidad del clip del salto
## Motes sueltos en el suelo (BotinObjeto3D: se imantan y van a la bolsa al pasar cerca). Cada casilla repone el suyo MOTE_REPONE_S s
## después de recogerlo (0 = no se repone). Llevan una lucecita para verse a oscuras; no cuenta como luz para el velo.
const CELDAS_MOTES: Array[Vector2i] = [Vector2i(4, 5), Vector2i(8, 5)]      ## delante de los rincones de refugio del jefe
const MOTE_REPONE_S: float = 25.0
const MOTE_SUELTO_ENERGIA: float = 0.7
const MOTE_SUELTO_RADIO: float = 1.3
const RADIO_ANTORCHA: float = 4.0           ## u de luz de una antorcha encendida (la casilla mide 2,3 u: las antorchas están a 13,8 u una de otra)
const RADIO_MOTE: float = 3.2               ## u alrededor de donde cae un mote
const MOTE_S: float = 6.0                   ## s que dura el charco de luz de un mote
const COLA_S: float = 2.5                   ## s que sigue sin velo al salir de la luz (luego rebrota en CanouroV2.T_REBROTE)
const OBJETO_MOTE: String = "bulbo_luz"
const COLOR_MOTE: Color = Color(1.0, 0.62, 0.22)   ## luz cálida, como la antorcha (la fría de las setas no le hace nada)

## 21/12/2026 (la ruta sigue a Ruinas 01): la Cueva del Canouro ya NO es el final. Al caer el jefe se guarda la victoria en la flag `F_VENCIDO`, que abre el portón de la pared
## norte (regla del mapa PtCanouroJefe.txt) y enciende la luz de fuera. Con la flag ya puesta al montar (volver desde Ruinas 01, cargar partida) no hay jefe ni presentación:
## el portón nace abierto y la sala queda con sus antorchas apagadas. `fin_de_demo` (el nombre viene del 16/12) = «esta sala lleva la victoria»; false (Canouro.tscn,
## CanouroFase1.tscn y otras salas de prueba) = sin flag ni portón. El «Fin de la demo» sale ahora al llegar al borde de la ciénaga (escenas/transito_pantano.gd).
const F_VENCIDO: String = "ptcanourojefe.jefe.hecho"     ## las flags se escriben nivel.sala.hecho (Flags.nombre_valido)
const CELDA_PORTAL: Vector2i = Vector2i(6, 1)            ## el portón de la salida (pieza `portal_norte` del mapa)
const LUZ_PORTAL_COLOR: Color = Color(1.0, 0.95, 0.8)    ## el día de fuera
const LUZ_PORTAL_ENERGIA: float = 2.2
const LUZ_PORTAL_RADIO: float = 5.5
const LUZ_PORTAL_ALTO: float = 1.4
const T_LUZ_PORTAL: float = 2.0                          ## s que tarda en encenderse la luz
@export var fin_de_demo: bool = true
var jefe: Combate3D = null
var vencido_de_antes: bool = false          ## la flag ya estaba puesta al montar: no hay jefe (lo leen las pruebas)
var luz_portal: OmniLight3D = null
var _flag_leida: bool = false
var en_luz: bool = false                   ## lo leen las pruebas
var con_modelo_propio: bool = false         ## salió con arte/modelos/canouro_jefe.glb
var motes: Array = []                       ## [{p: Vector3, t: float}] charcos de luz vivos
var presentacion: PresentacionJefe = null
var sueltos: Array = []                     ## uno por casilla de CELDAS_MOTES: {nodo: BotinObjeto3D, t: float (s para reponer)}
var texto_extra: String = ""                ## línea de más en el texto de la esquina (la pone `pt_canouro_jefe_fases.gd`: la fase)
var t_sin_rescoldos: float = 0.0            ## s que las antorchas apagadas no enseñan su rescoldo (el aullido de la fase 3)
var sin_deslumbrar: bool = false            ## true = al perder el velo no hace el respingo ni se para (lo pone `pt_canouro_jefe_glifos.gd` cuando va a robar la luz)
var despierto: bool = false                 ## ya te ha visto (antes come, sin IA)
var clips_jefe: Dictionary = {}             ## clip propio → veces que se ha pedido (lo leen las pruebas)
var _m: Node3D = null
var _comiendo: bool = false
var _t_entrada: float = 0.0
var _exp_antes: bool = false
var _fase_antes: int = -1
var _n_ataques: int = 0
var _salto_hecho: bool = false
var _parados_antes: int = 0
var _jug: Jugador3D = null
var _hud: Label = null
var _marcas: Array[ShaderMaterial] = []


func _ready() -> void:
	_m = get_parent() as Node3D
	if "_hud_oculto" in _m:
		_m.set("_hud_oculto", true)          # cámara A (lab_camara_perspectiva_3d.gd): sin su texto de laboratorio; Mayús+Fin lo enseña
	get_tree().node_added.connect(_al_entrar_nodo)
	var capa := CanvasLayer.new()
	capa.layer = 6
	add_child(capa)
	_hud = Label.new()
	_hud.position = Vector2(24.0, 96.0)
	_hud.add_theme_font_size_override("font_size", 18)
	_hud.add_theme_color_override("font_outline_color", Color.BLACK)
	_hud.add_theme_constant_override("outline_size", 6)
	capa.add_child(_hud)


func _physics_process(delta: float) -> void:
	if _m == null:
		return
	_hud.visible = Repertoire.teclas_de_prueba()          # 26/12: el estado del jefe en texto es de laboratorio: en la demo no sale
	if jefe == null:
		if not _flag_leida:
			# Se lee en el primer fotograma y no en `_ready`: al cargar una partida («Continuar») las flags del archivo las pone `Partida.aplicar_continuar`, que corre
			# en el `_ready` de la escena, DESPUÉS del de sus hijos (medido 22/12: leída en `_ready`, salía el jefe con la victoria guardada).
			_flag_leida = true
			vencido_de_antes = fin_de_demo and Flags.i().tiene(F_VENCIDO)
		if vencido_de_antes:
			_rescoldos()                          # sin jefe: solo se ve dónde están las antorchas apagadas y se enciende la luz del portón
			_luz_del_portal()
		else:
			_crear_jefe()
		return
	t_sin_rescoldos = maxf(0.0, t_sin_rescoldos - delta)
	_rescoldos()
	_motes_sueltos(delta)
	for i in range(motes.size() - 1, -1, -1):
		motes[i]["t"] = float(motes[i]["t"]) - delta
		if float(motes[i]["t"]) <= 0.0:
			motes.remove_at(i)
	if not is_instance_valid(jefe) or jefe.muerto:
		for mat in _marcas:
			mat.set_shader_parameter("restante", 0.0)
		_hud.text = "El Canouro ha caído."
		if fin_de_demo and not Flags.i().tiene(F_VENCIDO):
			Flags.i().poner(F_VENCIDO)            # 21/12: abre el portón (regla del mapa) y se recuerda al volver o cargar
			PlayLog.event("canouro_vencido", {})
		if fin_de_demo:
			_luz_del_portal()
		if presentacion != null:
			presentacion.fijar_vida(0.0)
			presentacion.ocultar_barra()
		return
	var cv2: CanouroV2 = jefe._cv2
	if cv2 == null:
		return
	en_luz = hay_luz_en(jefe.position)
	_animaciones(delta, cv2)
	if en_luz:
		if not cv2.expuesto():
			cv2.disipar()
		cv2._t_niebla = COLA_S               # mientras siga en la luz, la cola no corre
	_avisos(cv2)
	if presentacion != null:
		presentacion.fijar_vida(clampf(jefe.health / VIDA, 0.0, 1.0))
	_hud.text = "%s\nAntorchas: fuego (20 s)   ·   Motes en la bolsa: %d (G)" % ["SIN VELO" if cv2.expuesto() else "con velo", Estado.i().cuenta(OBJETO_MOTE)]
	if texto_extra != "":
		_hud.text = texto_extra + "   ·   " + _hud.text


## La luz de fuera sobre el portón de la salida: sale despacio y se queda. Se llama cada fotograma una vez vencido el jefe; crea la luz la primera vez.
func _luz_del_portal() -> void:
	if luz_portal == null:
		luz_portal = OmniLight3D.new()
		luz_portal.name = "LuzPortal"
		luz_portal.light_color = LUZ_PORTAL_COLOR
		luz_portal.light_energy = 0.0
		luz_portal.omni_range = LUZ_PORTAL_RADIO
		luz_portal.shadow_enabled = false
		_m.add_child(luz_portal)
		luz_portal.global_position = Terreno3D.centro_de(CELDA_PORTAL, Terreno3D.y_pies(CELDA_PORTAL)) + Vector3(0.0, LUZ_PORTAL_ALTO, 0.0)
	var paso: float = LUZ_PORTAL_ENERGIA * get_physics_process_delta_time() / T_LUZ_PORTAL
	luz_portal.light_energy = minf(luz_portal.light_energy + paso, LUZ_PORTAL_ENERGIA)


func _avisos(cv2: CanouroV2) -> void:
	if not is_instance_valid(jefe._niebla):
		return
	var fija := cv2.fase == CanouroV2.Fase.EMBESTIDA and not cv2.corriendo_recto
	for ojo in jefe._niebla.ojos:
		ojo.scale = Vector3(2.2, 0.7, 1.6) if fija else Vector3.ONE
	var resto := clampf(cv2._t_niebla / COLA_S, 0.0, 1.0) if cv2.expuesto() else 0.0
	for mat in _marcas:
		mat.set_shader_parameter("restante", resto)


func _montar_marcas() -> void:
	if not con_modelo_propio or not is_instance_valid(jefe._niebla):
		return
	for pieza in jefe._niebla.cuerpo:
		if pieza.material_overlay != null or pieza.mesh.get_surface_count() != 1:
			continue
		var base := pieza.get_surface_override_material(0) as BaseMaterial3D
		if base == null:
			base = pieza.mesh.surface_get_material(0) as BaseMaterial3D
		if base == null or base.albedo_texture == null:
			continue
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://presentacion/canouro_marcas.gdshader")
		mat.set_shader_parameter("piel", base.albedo_texture)
		var caja := pieza.mesh.get_aabb()
		mat.set_shader_parameter("eje", Vector2(caja.position.z, maxf(caja.size.z, 0.001)))
		pieza.material_overlay = mat
		_marcas.append(mat)


## Cada casilla repone su mote tras MOTE_REPONE_S segundos.
func _motes_sueltos(delta: float) -> void:
	if _jug == null:
		return
	if sueltos.is_empty():
		for c in CELDAS_MOTES:
			sueltos.append({"nodo": _poner_mote(c), "t": 0.0})
		return
	for i in sueltos.size():
		var s: Dictionary = sueltos[i]
		if is_instance_valid(s["nodo"]):
			continue
		if MOTE_REPONE_S <= 0.0:
			continue
		s["t"] = float(s["t"]) + delta
		if float(s["t"]) >= MOTE_REPONE_S:
			s["nodo"] = _poner_mote(CELDAS_MOTES[i])
			s["t"] = 0.0


func _poner_mote(c: Vector2i) -> BotinObjeto3D:
	var b: BotinObjeto3D = BotinObjeto3D.soltar(_m, _jug, OBJETO_MOTE, 1, Terreno3D.centro_de(c, Terreno3D.y_pies(c)))
	if b == null:
		return null
	var luz := OmniLight3D.new()
	luz.light_color = COLOR_MOTE
	luz.light_energy = MOTE_SUELTO_ENERGIA
	luz.omni_range = MOTE_SUELTO_RADIO
	luz.shadow_enabled = false
	luz.position = Vector3(0.0, 0.35, 0.0)
	b.add_child(luz)
	return b


## Cada antorcha lleva su rescoldo (se crea la primera vez); encendida, se oculta: ya alumbra su llama.
func _rescoldos() -> void:
	var reactivos: Variant = _m.get("_reactivos")
	if not reactivos is Array:
		return
	for r in (reactivos as Array):
		if not is_instance_valid(r) or r.tipo != "brasero":
			continue
		var luz: OmniLight3D = (r as Node3D).get_node_or_null("Rescoldo") as OmniLight3D
		if luz == null:
			luz = OmniLight3D.new()
			luz.name = "Rescoldo"
			luz.light_color = RESCOLDO_COLOR
			luz.light_energy = RESCOLDO_ENERGIA
			luz.omni_range = RESCOLDO_RADIO
			luz.shadow_enabled = false
			luz.position = Vector3(0.0, RESCOLDO_ALTO, 0.0)
			(r as Node3D).add_child(luz)
		luz.visible = not bool(r.is_lit) and t_sin_rescoldos <= 0.0


## ¿Hay luz cálida en `p`? Una antorcha encendida a ≤ RADIO_ANTORCHA o un charco de mote a ≤ RADIO_MOTE.
func hay_luz_en(p: Vector3) -> bool:
	for mt in motes:
		if _plano(p, mt["p"]) <= float(mt.get("r", RADIO_MOTE)):      # "r": luz más corta (un tramo de rastro ardiendo)
			return true
	for r in (_m.get("_reactivos") as Array):
		if is_instance_valid(r) and r.tipo == "brasero" and bool(r.is_lit) and _plano(p, (r as Node3D).global_position) <= RADIO_ANTORCHA:
			return true
	return false


static func _plano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _equipar_jefe(pj: Pj3D, jug: Jugador3D) -> Combate3D:
	return Combate3D.equipar(pj, _m, jug, jug.lanz)


func _crear_jefe() -> void:
	var jug: Jugador3D = null
	for n in _m.get_children():
		if n is Jugador3D:
			jug = n
	if jug == null or jug.lanz == null:
		return                                # la maqueta aún no ha montado a la jugadora: se reintenta
	var pos: Vector3 = _m.call("_pos_marca", CELDA_JEFE, _m.ALTO)
	var pj: Pj3D = null
	if ResourceLoader.exists("res://arte/modelos/%s.glb" % MODELO):
		# El modelo propio del jefe (Meshy, rigeado con herramientas/rig/rigar_canouro_jefe.py sobre el esqueleto y los clips del canouro).
		pj = Pj3D.new()
		pj.position = pos
		_m.add_child(pj)
		pj.cargar(MODELO)
		pj.set_alto(ALTO_JEFE)
		MarchaCuadrupedo3D.para(pj)           # con su id propio: postura y medidas de «canouro_jefe» (Combate3D reutiliza esta capa)
		pj.id = "canouro"                   # para Combate3D es un canouro: niebla, CanouroV2, marcha y botín van por este id
		con_modelo_propio = true
	else:
		pj = _m.call("_personaje", ["canouro"], pos)
		if pj != null:
			pj.scale *= ESCALA                # sin el modelo propio: el canouro normal agrandado
	if pj == null:
		push_warning("PtCanouroJefe: no se pudo crear el canouro (¿falta arte/modelos/canouro.glb?)")
		set_physics_process(false)
		return
	(_m.get("_goblins") as Array).append(pj)
	# Los ojos del velo (NieblaCanouro3D) están medidos para la cabeza del canouro normal: mientras se monta este, los de su cabeza.
	var ojos_antes: Array = [NieblaCanouro3D.OJO_IZQ, NieblaCanouro3D.OJO_DER]
	if con_modelo_propio:
		NieblaCanouro3D.OJO_IZQ = OJO_IZQ
		NieblaCanouro3D.OJO_DER = OJO_DER
	jefe = _equipar_jefe(pj, jug)
	_montar_marcas()
	NieblaCanouro3D.OJO_IZQ = ojos_antes[0]
	NieblaCanouro3D.OJO_DER = ojos_antes[1]
	jefe.vida_max = VIDA
	jefe.health = VIDA
	jefe.nombre = NOMBRE
	if jefe._col != null and jefe._col.shape is CapsuleShape3D:
		(jefe._col.shape as CapsuleShape3D).radius *= ESCALA
	if jefe._cv2 != null:
		jefe._cv2.fuego_disipa = false        # en esta pelea solo la luz quita el velo
	_jug = jug
	jefe.quieto = true                        # hasta que te vea (`_animaciones`): come, sin IA
	# El cartel de jefe del juego: rótulo y, cuando se va, la barra de vida arriba. Sale cuando te ve (`_despertar`).
	presentacion = PresentacionJefe.crear(_m, EPITETO_JEFE, NOMBRE_JEFE)
	presentacion.titulo_terminado.connect(presentacion.mostrar_barra)


## Pide un clip propio del jefe, una vez (o en bucle), y lo protege `bloqueo` s de las animaciones de Combate3D. false si el modelo no lo trae.
## Los enemigos llevan el grafo reducido de animación: un clip suelto solo entra como estado «lanzar_*».
func _clip(clip: String, bloqueo: float, vel: float = 1.0, bucle: bool = false) -> bool:
	if clip == "" or jefe == null or jefe.pj == null or not is_instance_valid(jefe.pj):
		return false
	var pj: Pj3D = jefe.pj
	var arbol: ArbolAnimPj = pj.arbol()
	if arbol == null or not pj.lista_clips().has(clip):
		return false
	pj.set_velocidad_animacion(1.0, false)
	if not arbol.pedir("lanzar_" + clip.to_lower(), clip, {"bucle": Animation.LOOP_LINEAR if bucle else Animation.LOOP_NONE, "vel": vel, "reiniciar": true}):
		return false
	pj.animacion_actual = "jefe_" + clip
	jefe._t_anim = maxf(jefe._t_anim, bloqueo)
	clips_jefe[clip] = int(clips_jefe.get(clip, 0)) + 1
	return true


func _duracion(clip: String) -> float:
	return jefe.pj._ap.get_animation(clip).length if jefe.pj.lista_clips().has(clip) else 0.0


## Lo que el canouro normal no tiene: come hasta que te ve, entra saltando con el cartel, se deslumbra al perder el velo,
## agacha la cabeza aturdido, alterna mordisco y zarpazo, y salta al final de la embestida.
func _animaciones(delta: float, cv2: CanouroV2) -> void:
	var d: float = _plano(jefe.position, _jug.position)
	if not despierto:
		if _t_entrada > 0.0:
			_t_entrada -= delta
			if _t_entrada <= 0.0:
				despierto = true
				jefe.quieto = false
			return
		if not _comiendo:
			_comiendo = true
			if _clip(CLIP_ANTES, 0.0, 1.0, true):
				jefe.pj.animacion_actual = "idle"       # así el «idle» de Combate3D no lo pisa mientras está quieto
		if d <= RADIO_DESPIERTA or jefe.health < VIDA or en_luz:
			_despertar()
		return
	var expuesto: bool = cv2.expuesto()
	# Aturdido, Combate3D corta el ataque y pide «idle» cada fotograma: el clip propio se queda puesto diciéndole que el idle ya está (como al comer).
	if expuesto and not _exp_antes and cv2.fase != CanouroV2.Fase.MORDER and not sin_deslumbrar:
		if _clip(CLIP_DESLUMBRADO, T_DESLUMBRADO) and T_DESLUMBRADO > 0.0:
			jefe.stun_timer = maxf(jefe.stun_timer, T_DESLUMBRADO)
			_como_idle()
	_exp_antes = expuesto
	if cv2.mordiscos_parados > _parados_antes:
		if _clip(CLIP_ATURDIDO, jefe.stun_timer):
			_como_idle()
	_parados_antes = cv2.mordiscos_parados
	if int(cv2.fase) != _fase_antes:
		_fase_antes = int(cv2.fase)
		if cv2.fase == CanouroV2.Fase.EMBESTIDA:
			_salto_hecho = false
		elif cv2.fase == CanouroV2.Fase.MORDER:
			_n_ataques += 1
			if ZARPAZO_CADA > 0 and _n_ataques % ZARPAZO_CADA == 0 and _duracion(CLIP_ZARPAZO) > 0.0:
				jefe.anim_orden = ""              # en vez del «attack» (mordisco) que acaba de pedir CanouroV2
				_clip(CLIP_ZARPAZO, 0.0, clampf(_duracion(CLIP_ZARPAZO) * MOMENTO_ZARPAZO / (CanouroV2.T_AVISO_MORDISCO * jefe.ritmo()), 0.4, 8.0))
	if cv2.fase == CanouroV2.Fase.EMBESTIDA and not _salto_hecho and d <= D_SALTO and _duracion(CLIP_SALTO) > 0.0:
		_salto_hecho = true
		_clip(CLIP_SALTO, _duracion(CLIP_SALTO) / VEL_SALTO * 0.85, VEL_SALTO)


func _como_idle() -> void:
	jefe.pj.animacion_actual = "idle"
	if jefe.anim_orden == "hit":
		jefe.anim_orden = ""                  # el gesto de «golpe» del mismo instante no pisa el clip propio


func _despertar() -> void:
	_t_entrada = maxf(_duracion(CLIP_ENTRADA), 0.05) if CLIP_ENTRADA != "" else 0.05
	jefe.pj.mirar(_jug.position - jefe.position, 0.0)
	_clip(CLIP_ENTRADA, _t_entrada)
	presentacion.mostrar_titulo()


## Un mote en el aire: al caer deja su charco de luz MOTE_S s (y no los 60 s del bulbo), en color cálido.
func _al_entrar_nodo(n: Node) -> void:
	var l: Lanzable3D = n as Lanzable3D
	if l == null or l.objeto != OBJETO_MOTE:
		return
	l.aterrizo.connect(_al_caer_mote.bind(l))


func _al_caer_mote(_res: Dictionary, l: Lanzable3D) -> void:
	motes.append({"p": l.hasta, "t": MOTE_S})
	if Engine.has_meta("can_lab"): Engine.get_meta("can_lab").event("mote")
	PlayLog.event("mote_luz", {"celda": [Terreno3D.celda_de(l.hasta).x, Terreno3D.celda_de(l.hasta).y]})
	_vestir_mote.call_deferred(l)


func _vestir_mote(l: Lanzable3D) -> void:
	if not is_instance_valid(l):
		return
	for h in l.get_children():
		if h is OmniLight3D:
			(h as OmniLight3D).light_color = COLOR_MOTE
			(h as OmniLight3D).omni_range = RADIO_MOTE * 1.6
	get_tree().create_timer(MOTE_S, false).timeout.connect(l.queue_free)
