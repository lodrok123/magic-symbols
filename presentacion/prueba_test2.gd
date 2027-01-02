extends "res://presentacion/maqueta/maqueta_bosque_agua.gd"

## ---------------------------------------------------------------------------------------------------------------------
## ESTRUCTURA DEL ARCHIVO (22/12/2026): este script se partió en una cadena de herencia, sin cambiar nada de lo que hace.
## Cada capa extiende la anterior; este archivo es la última: conserva el ciclo de vida del nodo (`_ready`, `_process`,
## `_unhandled_input`, `_exit_tree`) y es el que se instancia y el que heredan los niveles.
##   presentacion/maqueta/maqueta_datos.gd   datos: constantes, estado y opciones de la maqueta (los `@export` y las variables de instancia).
##   presentacion/maqueta/maqueta_shaders.gd   los dos shaders grandes en texto (CODIGO_SUELO y CODIGO_AGUA).
##   presentacion/maqueta/maqueta_rejilla_suelo.gd   utilidades de rejilla (letra, hash, tipo de suelo), juntas entre materiales, contacto del suelo y construccion del suelo.
##   presentacion/maqueta/maqueta_cauce.gd   cauce del agua: relleno de cueva, paredes y lecho del cauce, pozos, rumor de llenado, labio y niebla del fondo.
##   presentacion/maqueta/maqueta_orilla_hielo.gd   orilla, diorama, bordes blandos, lecho del rio, hielo, hierba base, ruido y materiales auxiliares (malla, triplanar, tintar).
##   presentacion/maqueta/maqueta_decorado_reactivos.gd   decorado (bibliotecas de Meshy), borde natural, setos, objetos reactivos, telaranas y plantillas de lotes.
##   presentacion/maqueta/maqueta_cueva_ruinas.gd   estilo cueva, pack Lost Cave, estilo ruinas (muros finos, techos, atrezo, interior, exterior).
##   presentacion/maqueta/maqueta_letras_nivel.gd   lo que pide cada letra del plano (_colocar_letras), puentes, hilos, colisiones, horneado y nivel editable (.tscn).
##   presentacion/maqueta/maqueta_personajes_hierba.gd   personajes, gato, efectos, hierba en matas y adornos, siembra de riqueza del suelo.
##   presentacion/maqueta/maqueta_estado_suelo.gd   estado del suelo (pisado, quemado, mojado), impactos de hechizos, hierba que arde y se apaga, avance del estado.
##   presentacion/maqueta/maqueta_camara.gd   API de camara (guion, encuadre, salas, zona muerta), cartografia, impactar_en e ir_a.
##   presentacion/maqueta/maqueta_bosque_agua.gd   API del Bosque (runas de puerta, llenar cauce, agua electrificada, agua fisica, canal, ondas, vitrina VFX).
## OJO: `get_script_constant_map()`, `get_script_method_list()` y `source_code` de ESTE script solo devuelven lo suyo, no lo heredado:
## lee las constantes con `ConstantesGuion.de(script)` (nucleo/constantes_guion.gd), que recorre `get_base_script()`.
## ---------------------------------------------------------------------------------------------------------------------

## MAQUETA 3D DE TEST 2 (estética pastel).
## Lee el mismo plano de letras de test_2.gd (40 x 40) y lo monta en 3D: bloques con el suelo pintado y
## TRANSICIONES suaves entre hierba / camino / tierra / piedra (shader), agua animada, el decorado de Meshy
## (bosque.glb, objetos.glb, magia.glb), partículas (fuego, humo, brasas, esporas, destellos, pétalos) y los
## personajes chibi del pipeline. Es solo visual: se pasea con la chibi; no hay hechizos ni pruebas.
##
## Teclas: WASD mover · Shift correr · + / - zoom (la inclinación está fija a 45º, decisión de Pablo del 31/12/2026) · H sombras · P partículas
##         K decorado on/off · G hierba 3D on/off · L luz plana/suave de personajes · [ / ] tamaño de la chibi
##
## Rendimiento: el decorado va por LOTES (un MultiMesh por pieza y malla, no un
## nodo por casilla), la hierba en bloques que Godot descarta fuera de cámara y sin sombra, y la sombra del sol
## llega a 30 m. El HUD enseña llamadas de dibujo, primitivas y memoria de vídeo para la tabla de §1.2.

func _ready() -> void:
	# 13/10 (M2): el Mundo3D se crea AQUÍ, el primero, para que exista antes de que el Jugador llame a Lanzador3D.configurar.
	# Es el dueño del estado del suelo (helada, electrificada…); esta maqueta solo lo dibuja y le escucha `casilla_cambio`.
	_mundo = Mundo3D.new()
	_mundo.name = "Mundo"
	add_child(_mundo)
	_mundo.casilla_cambio.connect(_al_cambiar_casilla)
	_mundo.impacto.connect(_al_impacto_mundo)
	# 14.2 · P3: el estado «segada» de una casilla lo marca el Juego en EstadosSuelo3D; aquí solo se DIBUJA su rastrojo.
	_rastrojo = Rastrojo3D.new()
	_rastrojo.name = "Rastrojo"
	_rastrojo.lado = S
	add_child(_rastrojo)
	Terreno3D.estados.cambio.connect(_al_cambiar_estado_suelo)
	Terreno3D.estados.material_cambiado.connect(_al_cambiar_material)     # la naturaleza germina la tierra: hay que pintar hierba y meterla en el autómata
	_arte_entorno = ARTE_ENTORNO.new()                                     # escombro en relieve, vapor y brotes (ver arte_entorno_3d.gd)
	_arte_entorno.name = "ArteEntorno"
	add_child(_arte_entorno)
	_arte_entorno.conectar(Terreno3D.estados)
	_modo_nivel = usar_escena and HorneadorNivel.existe_nivel(nivel)      # nombre exacto: ver existe_nivel (Windows no distingue mayúsculas)
	if reglas == "jugabilidad" or (reglas == "" and nivel == "jugabilidad"):
		_reglas = Jugabilidad3D.new()
		_reglas.name = "Reglas"
	elif reglas == "bosque":
		# 9.6: las reglas del Bosque 1 (Bosque3D, 9.8) son del Juego; mientras no exista su archivo, el nivel va sin reglas.
		if ResourceLoader.exists(REGLAS_BOSQUE):
			_reglas = (load(REGLAS_BOSQUE) as GDScript).new()
			_reglas.name = "Reglas"
		else:
			_avisos.append("reglas «bosque»: aún no existe bosque_3d.gd (Juego, 9.8); el nivel va sin reglas")
	if nivel == "jugabilidad":
		_mapa = Jugabilidad3D.MAPA
		_giros = Jugabilidad3D.giros()
		_guardados = Jugabilidad3D.GUARDADOS
		_empuj_def = Jugabilidad3D.empujables()
	elif nivel == "pruebas":
		_mapa = NivelPruebas.MAPA              # 7.12: el banco de pruebas (16×16); lo demás vacío
		_giros = {}
		_guardados = []
		_empuj_def = []
	elif not _modo_nivel and HorneadorNivel.ruta_mapa(nivel) != "":
		# 9.5: las letras salen de `niveles/mapas/<nivel>.txt` (el mapa del plan tal cual). F9 lo hornea en Nivel_<Nivel>.tscn.
		var tam: Array = []
		var giros: Dictionary = {}
		_mapa = HorneadorNivel.leer_mapa(nivel, tam, giros)
		_ancho = int(tam[0])
		_alto = int(tam[1])
		_de_archivo = true
		_giros = giros           # `; giro x y grados` del archivo (arcos que se cruzan de oeste a este…)
		_guardados = []
		_empuj_def = []
	elif _modo_nivel and nivel != "test2":
		# Un nivel nuevo de Pablo (Nivel_Bosque.tscn…): todo sale del .tscn. Sin esto heredaba el botín, los rótulos y los
		# colores de prueba del Test 2, puestos en las casillas del Test 2.
		_mapa = PackedStringArray()
		_giros = {}
		_guardados = []
		_empuj_def = []
	else:
		_mapa = TEST2.MAPA_TEST2
		_giros = GIROS_CELDA
		_guardados = TEST2.GUARDADOS_T2
		_suelo_obj = TEST2.SUELO_T2
		_rotulos = TEST2.ROTULOS
		_color_prueba = TEST2.COLOR_PRUEBA
	if _modo_nivel:
		_leer_nivel()
	_lado = _mapa.size()
	# 13/10 (M5, paso 1): el terreno recibe el mapa UNA vez y contesta solo (letra, canal, lados abiertos…). `_bloqueadas`, `_celdas_canal`
	# y `_giros` se comparten por referencia (aquí no se reasignan después); el mapa se COPIA: cambiar una letra ya es `Terreno3D.poner_letra`.
	Terreno3D.cargar_datos(_mapa, _bloqueadas, _celdas_canal, _giros)
	# B4 (6/11): el material «hierba» de una casilla lo dice esta maqueta (`_es_hierba` mira también el tipo de suelo y las zonas V, no solo la letra `v`); sin esto, `puede_prender` no
	# reconocería como hierba la que hoy prende y los mapas actuales dejarían de arder.
	Terreno3D.estados.hierba_en = Callable(self, "_es_hierba")
	Terreno3D.fijar_cauce_hondo(cauce_hondo)     # cauce hondo: antes de construir el cauce (el setter no corre con el valor de serie)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	# Bloque 4 EoW: escala del render 3D (EoW dibuja a 1408 × 792 y reescala). Por debajo de 1, FSR reescala con nitidez; el HUD no se toca.
	if escala_render < 0.999:
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
		get_viewport().scaling_3d_scale = clampf(escala_render, 0.5, 1.0)

	var entorno := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.81, 0.91, 0.94)
	if estilo == "cueva" or _interior():
		# Casi negro: lo que queda fuera del mapa o entre dos paredes es roca a oscuras, no cielo. Con el celeste de serie el agua lo
		# reflejaba (manchas blancas en la charca) y se veía por los huecos entre las paredes.
		env.background_color = Color(0.035, 0.04, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.94, 1.0)
	env.ambient_light_energy = LUZ_AMBIENTE
	entorno.environment = env
	Paleta3D.aplicar_ajuste(env)        # 14.2 (c): ajuste de color ÚNICO (brillo/contraste/saturación): ver Paleta3D y ARTE.md §10
	VfxKit3D.activar_glow(env)          # bloom: solo brilla lo que pasa de 1,4 en HDR (el corazón del fuego nuevo); agua y cristales no llegan
	Posproceso3D.aplicar_entorno(env, get_viewport())   # V1 (21/10): SSAO, tonemap y FXAA (todo apagable: ver posproceso_3d.gd)
	add_child(entorno)

	_sol = DirectionalLight3D.new()
	_sol.rotation_degrees = Vector3(-55.0, 25.0, 0.0)
	_sol.light_color = Color(1.0, 0.96, 0.88)
	_sol.light_energy = LUZ_SOL
	_sol.shadow_enabled = true
	_sol.directional_shadow_max_distance = 30.0
	add_child(_sol)
	_env = env
	LuzZona3D.aplicar(env, _sol, zona_luz)    # F1: sol y ambiente de la zona (con «bosque» queda igual que lo de arriba)

	_props = Node3D.new()
	_props.name = "Decorado"
	add_child(_props)
	_efectos = Node3D.new()
	_efectos.name = "Efectos"
	add_child(_efectos)
	_fx = Vfx3D.new()
	_fx.estilo_fuego_nuevo = fuego_nuevo
	if fuego_nuevo:
		_fx.escala = ESCALA_VFX_NUEVO      # 10/10 (Pablo): la flecha de fuego y el resto del kit nuevo, al 0,6 que fijó en el Lab
	_efectos.add_child(_fx)
	_fx.impacto.connect(_al_impactar)
	# enganche logros (diario 245): la presentacion de las reacciones (A4) y de los logros (PLAN_EOW_VISUAL §4) se engancha AQUI, una vez por nivel montado,
	# no en cada laboratorio. `conectar` es idempotente por mundo (is_connected sobre un Callable estatico), asi que el lab que la repita no duplica.
	ReaccionesVfx3D.conectar(_mundo, _efectos)
	Logros3D.conectar(_mundo, _efectos)

	Albedos3D.activo = albedos_eow          # albedos: antes de crear ningún material
	if transparencia_jugador and decorado_por_lotes:
		Ocluso3D.preparar()
		Albedos3D.parchear_ocluso()         # albedos: la corrección de las piezas entra en el shader común (idempotente); el interruptor es el uniforme global
		Albedos3D.poner_piezas(albedos_eow)
		if estilo == "bosque" or estilo == "ruinas":
			ESTILO_COMUN.preparar()             # estilo común de packs: embudo de color por familia dentro del shader común (7/12: también en las ruinas)
	_crono("antes de bibliotecas")
	_cargar_bibliotecas()
	_crono("bibliotecas")
	_construir_suelo()
	_crono("suelo")
	_modo_escena = usar_escena and not _modo_nivel and ResourceLoader.exists(_ruta_escena())
	PAREDES_SS.interior = _interior()      # 2/12: la pared sur cortada de las ruinas de interior
	PAREDES_SS.gruesos = ruinas_muros_gruesos and estilo == "ruinas"      # 2/12: muros gruesos del pack
	PAREDES_SS.corte_sur = ruinas_corte_pared_sur if ruinas_corte_pared_sur > 0.0 else PAREDES_SS.ESCALA_SUR_INTERIOR      # 2/12: altura de la pared sur
	Pulsador3D.modelo_por_defecto = "ruinas" if estilo == "ruinas" else ""      # 2/12: placas, pilas y pedestales de las ruinas (objetos/pulsador_3d.gd)
	AcueductoMeshy.bioma = estilo      # 7/12: embudo, surcos y columna de su bioma (objetos/acueducto_meshy.gd)
	_colocar_letras()
	_suelo_oscuro_interior()      # 2/12: ruinas de interior (no hace nada fuera de ellas)
	if _ruinas_ss() or (atrezo_en_cueva and estilo == "cueva"):
		_extras_ss()      # 26/11: piezas del pack puestas a mano (`; ss`) y el muestrario (`; muestrario_ss`)
	if _ruinas_completas_activas():
		ruinas_cuentas = RuinasCompletas.vestir(self, S, ALTO)      # 27/11: losas sueltas, pilares, arcos y escombros del bioma ruinas
		print("Ruinas completas: ", _rc_tipo.size(), " casillas repintadas, ", (ruinas_cuentas["losas"]), " losas del pack en ", (ruinas_cuentas["lotes"]), " lotes, ", (ruinas_cuentas["pilares"]), " pilares, ",
			(ruinas_cuentas["arcos"]), " arcos, ", (ruinas_cuentas["hiedras"]), " hiedras, ", (ruinas_cuentas["escombros"]), " escombros")
	_crono("letras")
	_montar_canal()
	_montar_agua_fisica()
	_colocar_extras()
	if _modo_nivel:
		_instanciar_nivel()
	elif _modo_escena:
		_instanciar_escena()
	_colocar_empujables()
	_crono("canal, agua, extras, nivel, empujables")
	CUESTAS.leer(HorneadorNivel.ruta_mapa(nivel))
	if CUESTAS.activo:                      # 22/12: la báscula y el ascensor, sin hierba entre los tablones (solo aquí: en los demás mapas movería el reparto de plantas)
		_sin_hierba.merge(CUESTAS.limpias)
	_sembrar_adornos()
	_sembrar_riqueza_suelo()
	_sembrar_exterior_ruinas()      # 3/12: vegetación baja sobre la masa de muro de las ruinas de interior
	_crono("adornos")
	CUESTAS.subir_decorado(self)      # 22/12: el decorado de las terrazas y las rampas, a la altura de su suelo
	_construir_lotes()
	_crono("lotes")
	if _contacto_tex != null:
		_construir_ruina_integrada()
		_tex_manta_bosque = _generar_manta_bosque()
		_mat_suelo.set_shader_parameter("manta_bosque", _tex_manta_bosque)
		_mat_suelo.set_shader_parameter("manta_bosque_activa", _materiales_integrados)
	_crono("ruina y manta")
	_sembrar_hierba()
	_crono("hierba")
	_ambiente()
	poner_piedra_calida(float(OS.get_environment("PIEDRA_CALIDA")) if OS.has_environment("PIEDRA_CALIDA") else piedra_calida)     # la variable: solo para capturas
	for b in _bibliotecas:
		b.free()
	_bibliotecas.clear()
	_bibliotecas_cerradas = true
	_busqueda_piezas.clear()      # guardaba nodos de las bibliotecas que se acaban de liberar
	# El .tscn del nivel se instancia fuera del árbol solo para leerlo: hay que liberarlo a mano. Si no, todas sus piezas,
	# mallas y marcadores se quedaban vivos hasta cerrar el juego (Godot lo avisa al parar: «mesh is null», «leaked»).
	if _nivel_raiz != null and is_instance_valid(_nivel_raiz):
		_nivel_raiz.free()
	_nivel_raiz = null

	_camara = Camera3D.new()
	_camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camara.size = _tam_camara
	_camara.near = 0.1
	_camara.far = 300.0
	add_child(_camara)
	_camara.make_current()
	if _jugador != null:
		_foco = _centro(_jugador)
	_colocar_camara()
	_montar_diorama()
	_montar_tilt_shift()
	_montar_sonda()

	var capa := CanvasLayer.new()
	add_child(capa)
	_hud = Label.new()
	_hud.position = Vector2(12.0, 8.0)
	_hud.add_theme_color_override("font_outline_color", Color.BLACK)
	_hud.add_theme_constant_override("outline_size", 6)
	_hud.visible = false      # el texto de depuración de la maqueta ya no sale en los niveles; solo en los labs de hechizos (ver `_actualizar_hud`)
	capa.add_child(_hud)
	_actualizar_hud()
	# El panel de comparación de arte (`_contacto_aviso`) ya no se pinta: las teclas de esas variantes siguen vivas, pero sin rótulo en pantalla.
	_precalentar(capa)
	Jugador3D.montar(self)
	CUESTAS.montar(self)              # 22/12: después de la jugadora, que reinicia el terreno
	# 16/10 (T6b): el VFX del conjuro (voluta del libro a la mano y forma en la mano, por elemento). Escucha `conjuro_fase` del Lanzador3D del Juego.
	ConjuroVfx3D.conectar(get_node_or_null("Lanzador3D"), self)
	# 18/10 (H5): el VFX por ESTADO de la receta V2 (VfxEstado3D, diario 155/162). Escucha `hechizo_v2` y dibuja el volumen X·Y·Z según el estado del
	# elemento, con lo que manda la señal (persiste, suelo, t_caida, eventos, celdas). Se cuelga de esta maqueta como «VfxEstado3D». El dibujo de forma
	# antiguo (Vfx3D.lanzar_forma) ya no lo pide ningún hechizo: `_materializar` es solo la V2. Medidas del terreno: las mismas que usa el Lanzador3D.
	var vfx_estado: VfxEstado3D = VfxEstado3D.conectar(get_node_or_null("Lanzador3D"), self)
	vfx_estado.casilla = Terreno3D.casilla
	vfx_estado.alto_nivel = Terreno3D.ALTO_NIVEL
	vfx_estado.y_pies = func(c: Vector2i) -> float: return Terreno3D.y_pies(c)
	if _velo != null and not _ya_precalentado:
		vfx_estado.precalentar(_jugador.position)       # detrás del velo de «Preparando efectos…»: compila los siete efectos antes de jugar
		CalentadorShaders.calentar(self)                # 20/12: y TODOS los shaders del juego (carga, estela, impactos, calor…), un cuadradito de cada uno
		GlifoSueloVfx.precalentar(self, _jugador.position)   # 26/12: la primera trampa de fuego o agua costaba 45-63 ms
		# 22/12/2026: y los 23 shaders de compute del gas, que solo se compilaban al lanzar el primer haz (~0,4 s de parón). La caché de SPIR-V hace gratis la llamada de conectar().
		if HazGasJuego.disponible():
			HazGasSolver.precompilar()
			HazGas.precargar()                  # y los ruidos y paletas que comparte cada haz
	# 20/10 (entrada 203): el efecto por ELEMENTO vuelve a mandar. VfxElemento3D escucha lo mismo que VfxEstado3D (el `HechizoVivo` que entra en el
	# lanzador y `hechizo_v2`) y cuelga del HechizoVivo las piezas de VfxKit3D del elemento. VfxEstado3D (por estado de la materia) se queda APAGADO hasta
	# validarlo elemento por elemento (F8 lo enciende y apaga), para que no se dibuje encima del de elemento.
	var vfx_elemento: VfxElemento3D = VfxElemento3D.conectar(get_node_or_null("Lanzador3D"), self)
	vfx_elemento.casilla = Terreno3D.casilla
	VfxToyJuego.conectar(get_node_or_null("Lanzador3D"), self)      # A1 (2/11): FuegoToy/AguaToy en el juego; inerte salvo con `magic_symbols/vfx_procedural` = true
	GlifoComunVfx.conectar(get_node_or_null("Lanzador3D") as Lanzador3D, self)     # 24/11 (HECHIZOS): efectos comunes de glifo (ᚠ al soltar, ᚢ en cada rebote), sea cual sea el elemento
	vfx_estado.encendido = false
	# Bloque 2 EoW (23/10): con el libro abierto o apuntando, lo que reaccionaría al hechizo se marca con un borde de luz (Realce3D).
	var lz: Lanzador3D = get_node_or_null("Lanzador3D") as Lanzador3D
	if lz != null:
		Realce3D.montar(lz, self)
	# Bloque 3 EoW (23/10): luz y cámara por área, de las líneas «; zona» del mapa del nivel (Zonas3D). Sin esas líneas no cambia nada.
	Zonas3D.montar(self)
	_ruinas_mapa_y_camara()
	_montar_camara_salas()
	# Tercera tanda (2/11): los puntos de objetivo de las misiones son de ESTE mundo (el nivel los pone al iniciarse, después de esta línea); el ciclo de día y noche solo en los mapas
	# exteriores (Bosque*, nunca cueva ni salas: después de Zonas3D, que le da la luz de la zona que MULTIPLICA); y el ambiente sonoro por zona en todos.
	Misiones.i().limpiar_puntos()
	CicloDia3D.montar(self)
	if _sol != null:
		# Capa 1 de contraste (preset conmutable desde F3). Se aplica JUSTO ANTES de montar el panel para que sus «originales» (restaurar) ya sean los de la capa 1; el SSAO ya está montado
		# (Posproceso3D.aplicar_entorno va antes) y el ciclo aún no ha escrito. Idempotente.
		ContrasteLuz3D.aplicar(self)
		_panel_luz = PanelLuz3D.montar(self)          # F3: luz del mapa afinable en caliente (oculto)
	AmbienteZona.montar(self)
	# 17/12 (plan de capacidades F0-F6, aprobado por Pablo): mejoras de luz, aire, haces de cueva, AA y sonido de lugar ENCIMA de lo de cada nivel.
	# Ctrl+F6 las apaga y enciende para comparar; MS_CAPACIDADES=0 las quita. Ver presentacion/capacidades_3d.gd.
	Capacidades3D.montar(self)
	# Bloque 3 EoW: bruma baja en el fondo de los cauces secos hondos (NieblaFoso3D); se va cuando se llenan.
	if niebla_fosos:
		# 30/11 (v2): con el sistema general NO hay bruma de foso: eran láminas con borde recto por casilla («bandas grises» y «bloques», en la cueva tapaban el agua). La profundidad la dan la pared, el fondo y el agua.
		if not (_orilla_general() and ORILLA_NATURAL.hondo_activo):
			NieblaFoso3D.montar(self)
	if niebla_agua:
		NieblaFoso3D.montar_agua(self)
	_ocultar_correa_mochila()
	if _modo_escena or _modo_nivel:
		_activar_solidez_por_nodos()
	_antes_de_cargar_partida()
	# 2/11 (tercera tanda A1): «Continuar»/«Cargar» valen para cualquier nivel, no solo Jugabilidad3D: se carga la ranura ANTES de que las reglas definan sus misiones.
	if Partida.continuar:
		var jug_c: Node = get_node_or_null("Jugador3D")
		if jug_c != null:
			Partida.tinta = jug_c.get("tinta")
		Partida.aplicar_continuar(self, jug_c)
	if _reglas != null:
		add_child(_reglas)
		_reglas.iniciar(self)
	elif vitrina_vfx:
		_vitrina_vfx()
	# MS_ACABADO_BOSQUE=0 lo apaga sin tocar escenas (para medir: herramientas/medir_acabado_bosque.gd).
	if acabado_bosque and estilo == "bosque" and paredes_cueva == "" and not ruinas_completas and not ruinas_interior \
			and OS.get_environment("MS_ACABADO_BOSQUE") != "0":
		_acabado_bosque = preload("res://presentacion/acabado_bosque/acabado_bosque_3d.gd").new()
		_acabado_bosque.name = "AcabadoBosque3D"
		add_child(_acabado_bosque)
		# 17/12 (Pablo: «implementar el estilo pintado a los niveles bosque»): la pintura de Bosque01Pintado (P5 + filtro) de serie. Necesita el
		# acabado de bosque. No va en los pilotos (llevan su propio suelo y su pintura de prueba) ni si la escena ya trae su nodo «Pintura» (el lab).
		# MS_ESTILO_PINTADO=0 o estilo_pintado = false lo dejan como antes.
		if estilo_pintado and get("_v4") == null and get_node_or_null("Pintura") == null and OS.get_environment("MS_ESTILO_PINTADO") != "0":
			var pintura: Node = preload("res://presentacion/acabado_bosque/pintado/bosque_01_pintado.gd").new()
			pintura.name = "Pintura"
			pintura.comparar = false
			add_child(pintura)
	# 17/12 (Pablo: «que de base los niveles de bosque se implementen así»): árboles por distancia en modo Rápido. Cerca de la cámara, calidad
	# normal; lejos, LOD basto y sin sombra. Ver presentacion/acabado_bosque/arboles_por_distancia.gd. ARBOLES_DISTANCIA=0 lo deja como antes (para medir).
	if arboles_por_distancia and estilo == "bosque" and paredes_cueva == "" and not ruinas_completas and not ruinas_interior \
			and get_node_or_null("ArbolesPorDistancia") == null:
		var arboles: Node = preload("res://presentacion/acabado_bosque/arboles_por_distancia.gd").new()
		arboles.name = "ArbolesPorDistancia"
		add_child(arboles)
	RunasGastadas3D.montar(self)          # 22/12: las runas de la jugadora, gastadas en los muros de ruina y en el suelo de la cueva; solo ambiente
	_crono("resto de _ready")

## 13/10 (M5): los datos del mapa en Terreno3D son estáticos y sobreviven a esta escena: al salir se sueltan, o el nivel siguiente
## empezaría viendo el mapa y los bloqueos de este.
func _exit_tree() -> void:
	Terreno3D.olvidar_datos()
	Terreno3D.fijar_cauce_hondo(false)      # cauce hondo: el interruptor es de esta maqueta; el siguiente nivel pone el suyo
	Logros3D.restaurar_tiempo()      # enganche logros: salir en pleno hitstop no deja el juego a cámara lenta


## --- Utilidades de rejilla ---

func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey):
		return
	var k: InputEventKey = ev as InputEventKey
	if not k.pressed or k.echo:
		return
	# 7/12 (MS-75): en los kits de demo no responden las teclas de prueba (F2-F12, P y K que esconden efectos y objetos, B, N, [ ], RePág…).
	# Solo quedan el zoom y el giro de cámara. `Repertoire.DEPURACION_EN_DEMO = true` las devuelve.
	if not Repertoire.teclas_de_prueba() and not TECLAS_EN_DEMO.has(k.keycode):
		return
	match k.keycode:
		KEY_F2:
			if k.shift_pressed and _tex_manta_bosque != null:
				_alternar_materiales_bosque()
				_actualizar_aviso_contacto()
				get_viewport().set_input_as_handled()
			elif not _materiales_copas.is_empty():
				_copas_integradas = not _copas_integradas
				for mat in _materiales_copas:
					mat.set_shader_parameter("fuerza_paleta_copa", 0.80 if _copas_integradas else 0.0)
				_actualizar_aviso_contacto()
				get_viewport().set_input_as_handled()
		KEY_F3:
			if k.shift_pressed and _detalle_ruina != null:
				_ruina_integrada = not _ruina_integrada
				_aplicar_ruina_integrada()
				_actualizar_aviso_contacto()
				get_viewport().set_input_as_handled()
			elif _panel_luz != null:
				_panel_luz.alternar()
		KEY_F4:
			if k.shift_pressed and _contacto_tex != null:
				_junta_piedra_suave = not _junta_piedra_suave
				_mat_suelo.set_shader_parameter("junta_piedra_suave", _junta_piedra_suave)
				_actualizar_aviso_contacto()
				get_viewport().set_input_as_handled()
			elif _ribera_curva != null:
				_forma_ribera_activa = not _forma_ribera_activa
				_aplicar_forma_ribera()
				_actualizar_aviso_contacto()
				get_viewport().set_input_as_handled()
		KEY_F5:
			if _contacto_tex != null:
				if k.shift_pressed and _agua_render != null:
					_descarga_integrada = not _descarga_integrada
					_agua_render.ajustar("electricidad_activa", _descarga_integrada)
				else:
					_ribera_activa = not _ribera_activa
					_mat_suelo.set_shader_parameter("ribera_activa", _ribera_activa)
					_ajustar_filo_ribera()
				_actualizar_aviso_contacto()
				get_viewport().set_input_as_handled()
		KEY_F6:
			if _contacto_tex != null:
				if k.shift_pressed:
					_junta_vegetal_suave = not _junta_vegetal_suave
					_mat_suelo.set_shader_parameter("junta_vegetal_suave", _junta_vegetal_suave)
					_actualizar_aviso_contacto()
				else:
					_alternar_contacto()
				get_viewport().set_input_as_handled()
		KEY_F9:
			if k.shift_pressed:
				var luz_boca: SpotLight3D = get_node_or_null("LuzBocaCueva") as SpotLight3D
				if luz_boca != null:
					luz_boca.visible = not luz_boca.visible
					get_viewport().set_input_as_handled()
				elif _piedras_umbral != null:
					_entrada_cueva_integrada = not _entrada_cueva_integrada
					_aplicar_acceso_cueva()
					_actualizar_aviso_contacto()
					get_viewport().set_input_as_handled()
			else:
				_hornear_con_aviso()
		KEY_F10:
			_alternar_capa_agua()
		KEY_V:
			# 3/12: Alt+V alterna el agua entre el acabado C y el de antes (A), para comparar en cualquier nivel.
			if k.alt_pressed and _agua_render != null:
				_agua_render.acabado_c = not _agua_render.acabado_c
				get_viewport().set_input_as_handled()
		KEY_Z, KEY_C:
			# Giro de 90° de la cámara (Z/C) para las escenas de prueba que lo habilitan.
			if camara_gira:
				_giro_cam = fposmod(_giro_cam + (90.0 if k.keycode == KEY_Z else -90.0), 360.0)
				_colocar_camara()
		KEY_H:
			# 4/12 (Pablo): la H abre el libro (acción «libro»); alternar las sombras pasa a Mayús+H.
			if k.shift_pressed:
				_sol.shadow_enabled = not _sol.shadow_enabled
		KEY_P:
			_efectos.visible = not _efectos.visible
		KEY_K:
			_props.visible = not _props.visible
		# 12/11 (Pablo): la L ya no alterna la luz de la jugadora en el juego; todos van en luz plana (Pj3D.MODO_LUZ_POR_DEFECTO).
		KEY_F12:
			if k.shift_pressed:
				ESTILO_COMUN.poner(not ESTILO_COMUN.activo)
				print("Estilo común de packs: ", "sí" if ESTILO_COMUN.activo else "no")
				get_viewport().set_input_as_handled()
		KEY_F7:
			if k.shift_pressed and _cantos_ribera != null:
				_ribera_con_cantos = not _ribera_con_cantos
				_cantos_ribera.visible = _forma_ribera_activa and _ribera_con_cantos
				_actualizar_aviso_contacto()
				get_viewport().set_input_as_handled()
				return
			# 14.2 (a): enciende/apaga el diorama (el desenfoque del fondo) para comparar capturas.
			diorama = not diorama
			print("Diorama (desenfoque del fondo): %s" % ("sí" if diorama else "no"))
		# F1–F6 ya no lanzan el VFX de cada elemento (23/10): los hechizos solo salen escribiendo en el libro. F1 es de la paleta de runas.
		KEY_PAGEUP:
			# RePág: siguiente zona de luz (bosque → cenital → atardecer → ruinas → hielo). Solo cambia sol y ambiente.
			zona_luz = LuzZona3D.siguiente(zona_luz)
			LuzZona3D.aplicar(_env, _sol, zona_luz)
			print("Zona de luz: %s" % zona_luz)
		KEY_PAGEDOWN:
			# AvPág: enciende/apaga la banda de tilt-shift.
			tilt_shift = not tilt_shift
			if _tilt != null:
				_tilt.encendido = tilt_shift
			print("Tilt-shift: %s" % ("sí" if tilt_shift else "no"))
		KEY_HOME:
			# Inicio: crea / quita la sonda de reflejos (al crearla se hornea de nuevo con lo que haya ahora).
			sonda_reflejos = not sonda_reflejos
			_montar_sonda()
			print("Sonda de reflejos: %s" % ("sí" if sonda_reflejos else "no"))
		KEY_F8:
			var luz_portatil: Node = get_node_or_null("LuzPortatilCueva")
			if k.shift_pressed and luz_portatil != null:
				luz_portatil.alternar_vista()
				get_viewport().set_input_as_handled()
				return
			if k.shift_pressed and not _arboles_vista.is_empty():
				_alternar_vistas()
				_actualizar_aviso_contacto()
				get_viewport().set_input_as_handled()
				return
			# 20/10 (203): enciende/apaga el VFX por ESTADO de la materia (VfxEstado3D), apagado de serie. Para compararlo con el de elemento.
			var ve: VfxEstado3D = get_node_or_null("VfxEstado3D") as VfxEstado3D
			if ve != null:
				ve.encendido = not ve.encendido
				print("VFX por estado (VfxEstado3D): %s" % ("ENCENDIDO" if ve.encendido else "apagado"))
		KEY_B:
			# Relieve del suelo: 0 (liso) · 0,5 · 1. Para comparar capturas.
			_rugosidad = 0.0 if _rugosidad >= 1.0 else (0.5 if _rugosidad < 0.5 else 1.0)
			_mat_suelo.set_shader_parameter("rugosidad", _rugosidad)
			print("Rugosidad del suelo: %.1f" % _rugosidad)
		KEY_N:
			if _jugador != null:
				_jugador.set_nivel_grimorio(Equipo3D.nivel_grimorio % 3 + 1)
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			_tam_camara = maxf(ZOOM_MINIMO, _tam_camara * 0.9)
			_camara.size = _tam_camara
		KEY_MINUS, KEY_KP_SUBTRACT:
			_tam_camara = minf(60.0, _tam_camara * 1.1)
			_camara.size = _tam_camara
		KEY_BRACKETLEFT:
			if _jugador != null:
				_jugador.set_escala(_jugador.scale.x * 0.9)
		KEY_BRACKETRIGHT:
			if _jugador != null:
				_jugador.set_escala(_jugador.scale.x * 1.1)

func _process(delta: float) -> void:
	_reloj_hierba += delta
	if not _calor_pendiente.is_empty():
		_evaporar_hierba(delta)
	_dt_camara = delta
	_cartografiar_nivel(delta)       # 3/12 en las ruinas, 22/12 en todos: el mapa se dibuja andando
	_actualizar_pozos(delta)
	_vigilar_alturas(delta)
	if _jugador != null:
		if not externo:
			_mover(delta)
		if _hierba != null and not hierba_completa:
			# El radio crece con el zoom para que no se vea el borde de lo sembrado al alejar la cámara.
			_hierba.set_radio(clampi(ceili(_tam_camara * 0.95 / _hierba.lado_bloque) + 1, 2, 7))
			_hierba.actualizar(_jugador.position)
		_foco = _foco.lerp(_objetivo_foco(), 1.0 - exp(-SEGUIMIENTO * delta))     # gamefeel lote 4: el foco se adelanta hacia donde va y apunta (la misma fracción de pantalla a cualquier zoom)
		if transparencia_jugador and decorado_por_lotes:
			Ocluso3D.actualizar(_jugador.position + Vector3(0.0, 0.8, 0.0), radio_transparencia)
		var amb: Node = _efectos.get_node_or_null("Ambiente1")
		if amb != null:
			(amb as Node3D).position = _jugador.position + Vector3(0.0, 5.0, 0.0)
		var amb2: Node = _efectos.get_node_or_null("Ambiente2")
		if amb2 != null:
			(amb2 as Node3D).position = _jugador.position + Vector3(0.0, 5.0, 0.0)
		# Los goblins miran al jugador cuando está cerca.
		for g in _goblins:
			var d: Vector3 = _jugador.position - g.position
			d.y = 0.0
			if not externo and d.length() < 7.0:
				g.mirar(d, delta)
	_colocar_camara()
	_actualizar_diorama()
	for p in _girar:
		p.rotate_y(delta * 0.4)
	# Estado del suelo: avanza las fases de la hierba, levanta lo pisado y sube la textura una vez por frame.
	_t_cast = maxf(_t_cast - delta, 0.0)
	if not _hf.is_empty() or not _pisadas.is_empty():
		var t0: int = Time.get_ticks_usec()
		_avanzar_estado(delta)
		_ms_estado = lerpf(_ms_estado, float(Time.get_ticks_usec() - t0) / 1000.0, 0.1)
	if is_instance_valid(_frente_fuego) and (not _frente_fuego.origenes.is_empty() or not _frente_fuego.uniones.is_empty() or not _frente_fuego.pendientes.is_empty()):
		_frente_fuego.actualizar(delta, _hf)
	if is_instance_valid(_frente_fuego) and is_instance_valid(_hierba):
		_frente_fuego.actualizar_hierba(_hierba)
	if _pisado_sucio:
		_tex_pisado.update(_img_pisado)      # update() reutiliza la textura en GPU; create_from_image la recrearía
		_pisado_sucio = false
	_subir_estado_juego()
	if _hierba != null:
		_hierba.subir_crecida()
		_hierba.avanzar_humedad(delta)
		if _jugador != null:
			_hierba.set_posicion_jugador(_jugador.position)
	if _velo != null:
		# Tiempo REAL (no suma de deltas): si el equipo va lento o compila shaders a tirones, el velo no se eterniza.
		_f_velo += 1
		_t_velo = float(Time.get_ticks_msec() - _ms_velo) / 1000.0
		# 16/12: y que el acabado de bosque haya terminado (lo calcula un hilo; en un mapa grande tarda más que el velo), para que
		# el bosque no cambie de aspecto delante del jugador. Tope de 20 s por si no terminara.
		var acabado_hecho: bool = _acabado_bosque == null or _acabado_bosque.hecho or _t_velo > 20.0
		if _f_velo > 10 and (_t_velo >= PRECALENTAR or _ya_precalentado) and acabado_hecho:
			# 20/12: la tabla de formas de las paredes `#` de los hechizos (el primer choque con un muro tardaba 3,7 a 5,9 s en el Bosque 01) se hace AHORA, con el
			# nivel ya montado entero (como cuando se hacía en el primer choque) y todavía tapado por el velo.
			FormasHechizo.precalentar()
			Terreno3D.precalentar_formas()      # 02/01/2027: y la de los objetos que bloquean su casilla (0,65 s en el primer roce)
			_velo.queue_free()
			_velo = null
			_fx.limpiar_restos()      # 7/12: sin esto los cristales de hielo del precalentado se veían en el punto de aparición
			_precalentando = false
			_ya_precalentado = true
	_t_hud += delta
	if _t_hud > 0.3:
		_t_hud = 0.0
		_actualizar_hud()
