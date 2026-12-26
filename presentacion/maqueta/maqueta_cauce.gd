@abstract
# Maqueta (prueba_test2), capa 4 de 12: cauce del agua: relleno de cueva, paredes y lecho del cauce, pozos, rumor de llenado, labio y niebla del fondo.
extends "res://presentacion/maqueta/maqueta_rejilla_suelo.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _campo_ruido(n: int) -> Image
@abstract func _construir_bordes_agua(mat_lado: Material) -> void
@abstract func _construir_lecho_rio(celdas: Array[Transform3D]) -> void
@abstract func _construir_orillas() -> void

func _construir_suelo(dibujar: bool = true) -> void:
	# Mapa de tipos para el shader.
	if is_instance_valid(_frente_fuego):
		if is_instance_valid(_hierba):
			_hierba.actualizar_ceniza(PackedVector4Array())
		_frente_fuego.queue_free()
		_frente_fuego = null
	_germinadas.clear()       # un mapa nuevo empieza sin germinaciones de la partida anterior
	_rc_tipo = {}
	_rc_enlosada = {}
	_rc_piezas = []
	_mat_losas = null
	if _ruinas_completas_activas():
		RuinasCompletas.planificar(self)       # 27/11: el enlosado roto de las ruinas (solo cambia el mapa de tipos que pinta el shader)
	var img := Image.create_empty(_lado, _lado, false, Image.FORMAT_RGBA8)
	for y in range(_lado):
		for x in range(_lado):
			var t: int = _tipo_suelo(Vector2i(x, y))
			if t == 0 and ORILLA_SIEMPRE and _junto_a_agua(Vector2i(x, y)):
				t = 1       # 16/10 (Pablo): la orilla de arena va SIEMPRE alrededor del agua (solo el color del suelo: la hierba y su fuego no cambian)
			if not _rc_tipo.is_empty() and _rc_tipo.has(Vector2i(x, y)) and not (_interior() and int(_rc_tipo[Vector2i(x, y)]) == 0):
				t = int(_rc_tipo[Vector2i(x, y)])         # (2/12: en interior no asoma hierba por las losas que faltan)
			if t == 0 and estilo == "ruinas" and _interior() and _letra(Vector2i(x, y)) == "z":
				t = 2       # 22/12 (Gondemunde, la acequia): bajo las raíces secas de un interior hay tierra, no césped
			img.set_pixel(x, y, Color(1.0 if t == 0 else 0.0, 1.0 if t == 1 else 0.0, 1.0 if t == 2 else 0.0, 1.0 if t == 3 else 0.0))
	_img_mapa = img
	_img_zona_v = null
	if _solo_zona_v():
		_img_zona_v = Image.create_empty(_lado, _lado, false, Image.FORMAT_RGBA8)
		for y in range(_lado):
			for x in range(_lado):
				var lz: String = _letra(Vector2i(x, y))
				_img_zona_v.set_pixel(x, y, Color(1.0 if lz == "v" or lz == "," else 0.0, 0.0, 0.0, 0.0))     # `,` = hierba corta (9.6)
	_img_campo = _campo_ruido(_lado * 8)
	Ambiente3D.preparar_global()   # el shader declara amb_sombra
	var mat_suelo := ShaderMaterial.new()
	mat_suelo.shader = _shader_de(CODIGO_SUELO)
	_tex_mapa = ImageTexture.create_from_image(img)
	mat_suelo.set_shader_parameter("mapa", _tex_mapa)
	mat_suelo.set_shader_parameter("campo", ImageTexture.create_from_image(_img_campo))
	# 2/12: la hierba del TERRENO de Pure Nature en vez de la lámina pintada, si está (presentacion/hierba_terreno.gd).
	var tex_hierba: Texture2D = HierbaTerreno.textura(_tex(SUELO + "hierba_arriba.png"), estilo)
	mat_suelo.set_shader_parameter("t_hierba", tex_hierba)
	HierbaTerreno.aplicar(mat_suelo, estilo)
	# 2/12: la arena del TERRENO de Pure Nature en vez de la lámina pintada, si está (presentacion/arena_terreno.gd).
	mat_suelo.set_shader_parameter("t_camino", ArenaTerreno.textura(_tex(SUELO + "path_arriba.png"), estilo))
	ArenaTerreno.aplicar(mat_suelo, estilo)
	# Tierra: la nueva (tierra_arriba.png + su normal) si está; si no, la de siempre.
	var hay_tierra_nueva: bool = ResourceLoader.exists(SUELO + "tierra_arriba.png") and ResourceLoader.exists(SUELO + "tierra_arriba_normal.png")
	mat_suelo.set_shader_parameter("t_tierra", TierraTerreno.textura(_tex(SUELO + ("tierra_arriba.png" if hay_tierra_nueva else "dirt_arriba.png")), estilo))
	if hay_tierra_nueva:
		mat_suelo.set_shader_parameter("normal_tierra", load(SUELO + "tierra_arriba_normal.png") as Texture2D)
		mat_suelo.set_shader_parameter("usa_normal_tierra", 1.0)
	# 2/12: la tierra del TERRENO de Pure Nature, si está (presentacion/tierra_terreno.gd): sustituye también ese mapa de normales.
	TierraTerreno.aplicar(mat_suelo, estilo)
	if estilo == "ruinas" and _interior():
		# 7/12 (Pablo: «más variedad de suelo»): la tierra que asoma entre las losas de las ruinas de interior, más oscura y menos naranja que la del bosque
		mat_suelo.set_shader_parameter("tinte_tierra", TINTE_TIERRA_RUINAS)
	# 11/10 (Pablo): piedra = las losas que pasó Pablo (losas_piedra.png, 3×3 losas, se repite sin costura) si están; si no, la de siempre.
	# Es el suelo de tipo 3: bajo el cristal, la tinaja, los canales y el cauce seco.
	var piedra: String = "losas_piedra.png" if ResourceLoader.exists(SUELO + "losas_piedra.png") else "stone_arriba.png"
	mat_suelo.set_shader_parameter("t_piedra", _tex(SUELO + piedra))
	# 25/11 (estilo «ruinas»): las mismas losas teñidas con el color de los muros del pack Stylescape, para que suelo y muro sean de la misma piedra
	# (herramientas/generar_piezas_stylescape.gd las crea; sin ellas, las de siempre).
	if estilo == "ruinas" and ResourceLoader.exists(LOSAS_RUINAS):
		mat_suelo.set_shader_parameter("t_piedra", load(LOSAS_RUINAS) as Texture2D)
		# 2/12: el relieve de esas losas (juntas hundidas) y su tamaño: 3 losas en 1,5 casillas = dos losas por casilla (antes 1,53 u cada una).
		if ResourceLoader.exists(LOSAS_RUINAS_NORMAL):
			mat_suelo.set_shader_parameter("normal_piedra", load(LOSAS_RUINAS_NORMAL) as Texture2D)
			mat_suelo.set_shader_parameter("usa_normal_piedra", 1.0)
			mat_suelo.set_shader_parameter("tam_piedra", S * TAM_LOSAS_RUINAS)
	# Borde de hierba (15/10, DIARIO 84): si no está la textura el shader no pinta nada (borde_fuerza = 0).
	if ResourceLoader.exists(SUELO + "hierba_borde.png"):
		mat_suelo.set_shader_parameter("t_borde", load(SUELO + "hierba_borde.png") as Texture2D)
		mat_suelo.set_shader_parameter("borde_fuerza", 1.0)
	# La Cueva: todo el suelo es roca de cueva y el de tipo «piedra» (bajo la fuente, la tinaja, la lava…), basalto. Sin borde de hierba.
	if estilo == "cueva" and ResourceLoader.exists(SUELO + "roca_cueva_arriba.png"):
		var roca: Texture2D = _tex(SUELO + "roca_cueva_arriba.png")
		for p in ["t_hierba", "t_camino", "t_tierra"]:
			mat_suelo.set_shader_parameter(p, roca)
		mat_suelo.set_shader_parameter("usa_normal_tierra", 0.0)
		mat_suelo.set_shader_parameter("borde_fuerza", 0.0)
		if ResourceLoader.exists(SUELO + "basalto_arriba.png"):
			mat_suelo.set_shader_parameter("t_piedra", _tex(SUELO + "basalto_arriba.png"))
		# 27/10: el tinte del mojado de siempre es azulado y con la luz azul de la Cueva no se leía. Aquí el mojado OSCURECE (casi neutro) y
		# brilla más: la roca mojada se distingue por oscura y lustrosa, no por el color.
		mat_suelo.set_shader_parameter("tinte_mojado", MOJADO_CUEVA_TINTE)
		mat_suelo.set_shader_parameter("espec_mojado", MOJADO_CUEVA_ESPEC)
		mat_suelo.set_shader_parameter("rug_mojado", MOJADO_CUEVA_RUG)
	# El Pantano (8/11): la tierra (letra `g`) y la orilla de las aguas (el «camino» de arena) pasan a BARRO: `barro_arriba.png` si ya ha llegado de Meshy; si no, la tierra
	# oscurecida y teñida de verde pantano (`_textura_barro`). Los demás estilos no pasan por aquí.
	if estilo == "pantano":
		mat_suelo.set_shader_parameter("t_hierba", _tintar(tex_hierba, HIERBA_PANTANO_TINTE, HIERBA_PANTANO_FUERZA, HIERBA_PANTANO_VALOR))
		# la orilla MOJADA (estado del suelo junto al agua) oscurece a barro húmedo; con el brillo y el tinte de siempre salia un pretil gris pálido
		mat_suelo.set_shader_parameter("tinte_mojado", Vector3(0.52, 0.56, 0.44))
		mat_suelo.set_shader_parameter("espec_mojado", 0.12)
		mat_suelo.set_shader_parameter("rug_mojado", 0.6)
		if ResourceLoader.exists(SUELO + "hierba_borde.png"):
			mat_suelo.set_shader_parameter("borde_fuerza", 0.3)       # el borde de hierba es lima del bosque: aquí solo un toque
		var barro: Texture2D = _textura_barro()
		if barro != null:
			mat_suelo.set_shader_parameter("t_tierra", barro)
			mat_suelo.set_shader_parameter("t_camino", barro)
			mat_suelo.set_shader_parameter("usa_normal_tierra", 0.0)
	mat_suelo.set_shader_parameter("celda", S)
	mat_suelo.set_shader_parameter("respetar_especular_luz", has_node("LuzPortatilCueva"))
	mat_suelo.set_shader_parameter("lado", float(_lado))
	mat_suelo.set_shader_parameter("tam_tex", S * 2.0)
	mat_suelo.set_shader_parameter("brillo", OSCURECER_SUELO)
	Albedos3D.aplicar_suelo(mat_suelo, albedos_eow)       # albedos: compresión de contraste y valor por familia del suelo
	mat_suelo.set_shader_parameter("contraste", _contraste)
	mat_suelo.set_shader_parameter("normal_suelo", _normal_suelo())
	mat_suelo.set_shader_parameter("rugosidad", _rugosidad)
	_img_pisado = Image.create_empty(_lado, _lado, false, Image.FORMAT_R8)
	_tex_pisado = ImageTexture.create_from_image(_img_pisado)
	# El estado oficial del juego (R quemada · G mojada · B helada · A segada) y el interruptor. La textura se vuelve a pedir cada fotograma
	# (`_subir_estado_juego`): es siempre el mismo objeto salvo que el mapa cambie de tamaño; entonces la reparte al suelo, al agua y a la hierba.
	mat_suelo.set_shader_parameter("estado_eow", 1.0 if estado_suelo_eow else 0.0)
	# 6/11: el escombro del suelo (segunda imagen de estado + su textura). Si falta el PNG el shader no pinta escombro (escombro_fuerza = 0).
	if ResourceLoader.exists(SUELO + "escombro_arriba.png"):
		mat_suelo.set_shader_parameter("t_escombro", load(SUELO + "escombro_arriba.png") as Texture2D)
		mat_suelo.set_shader_parameter("escombro_fuerza", 1.0)
	_aplicar_joints(mat_suelo)       # joints: tiras de transición (mapa de «fuera» + tabla de pares)
	_mat_suelo = mat_suelo
	_aplicar_juntas_entremezcladas()
	_preparar_contacto_suelo(mat_suelo)
	if _contacto_tex != null:
		mat_suelo.set_shader_parameter("ribera_mascara", _mascara_ribera())
		mat_suelo.set_shader_parameter("junta_vegetal_suave", _junta_vegetal_suave)
		mat_suelo.set_shader_parameter("junta_piedra_suave", _junta_piedra_suave)
		mat_suelo.set_shader_parameter("ribera_activa", _ribera_activa)

	var mat_lado: StandardMaterial3D
	if estilo == "cueva" and ResourceLoader.exists(SUELO + "pared_foso_cueva.png"):
		# 23/10 (hoja D4): los costados (pared de la charca, borde del mapa, terrazas) son la pared de piedra mojada de la cueva, no la franja de tierra del Bosque.
		# La textura es 2:1 y se repite en horizontal: se estira el eje Y del triplanar para que las piedras no salgan alargadas.
		mat_lado = _mat_triplanar(SUELO + "pared_foso_cueva.png", Color(0.3, 0.33, 0.4))
		mat_lado.uv1_scale = Vector3(1.0, PARED_FOSO_ESCALA_V, 1.0) / (S * 2.0)
		mat_lado.albedo_color = mat_lado.albedo_color * PARED_FOSO_BRILLO
	else:
		mat_lado = _mat_triplanar(SUELO + "cuerpo.png", Color(0.85, 0.66, 0.5))
		if estilo == "pantano":          # 8/11: los costados (la pared de las charcas, el borde del mapa) son barro oscuro, no la franja anaranjada del bosque
			mat_lado.albedo_color = mat_lado.albedo_color * Color(0.55, 0.62, 0.52)
		if _mat_piedra_pack("ruinas_ladrillo") != null:
			mat_lado = _mat_piedra_pack("ruinas_ladrillo", Color(0.8, 0.8, 0.8))      # 2/12 (ruinas): los costados, con el ladrillo del pack
	Ambiente3D.preparar_global()
	_mat_agua = ShaderMaterial.new()
	_mat_agua.shader = _shader_de(CODIGO_AGUA)
	_mat_agua.set_shader_parameter("orilla", ImageTexture.create_from_image(_mapa_orilla()))
	_mat_agua.set_shader_parameter("campo", mat_suelo.get_shader_parameter("campo"))
	_mat_agua.set_shader_parameter("t_agua", _tex(SUELO + "water_arriba.png"))
	_mat_agua.set_shader_parameter("normal_agua", _normal_agua())
	_mat_agua.set_shader_parameter("celda", S)
	_mat_agua.set_shader_parameter("lado", float(_lado))
	_mat_agua.set_shader_parameter("tam_tex", S * 2.0)
	_mat_agua.set_shader_parameter("brillo", OSCURECER_SUELO)
	_mat_agua.set_shader_parameter("contraste", maxf(_contraste * 0.6, 1.0))
	_mat_agua.set_shader_parameter("estilizada", 1.0 if agua_estilizada else 0.0)
	_subir_estado_juego()      # el suelo y el agua reciben el estado oficial (la hierba, cuando se siembra)

	if not dibujar:
		return

	var tierra: Array[Transform3D] = []
	var agua: Array[Transform3D] = []
	var cauce: Array[Vector2i] = []
	for y in range(_lado):
		for x in range(_mapa[y].length()):
			var c := Vector2i(x, y)
			var t := Transform3D(Basis.IDENTITY, _centro_celda(c, 0.0))
			if _letra(c) == " ":
				continue          # casilla sin pintar del nivel editable: sin suelo
			if _letra(c) == "c":
				cauce.append(c)   # 9.7: el cauce seco va aparte (hundido y con su agua lista para llenarse)
				continue
			if _es_agua(_letra(c)):
				agua.append(t)
			else:
				tierra.append(t)
	_multimalla(_malla_bloque(ALTO, mat_suelo, mat_lado), tierra)
	if agua_fisica:
		# agua filtro: el bloque del lecho lleva su propio material (cantos + cáusticas) en vez del del suelo; `aplicar_agua_filtro` lo cambia en vivo con `surface_set_material`.
		_mat_lecho_agua = LechoRio3D.crear_material(OSCURECER_SUELO)
		if estilo == "pantano":          # 8/11: agua turbia: casi sin las redes de luz (cáusticas) del lecho
			_mat_lecho_agua.set_shader_parameter("causticas", 0.02)
			_mat_lecho_agua.set_shader_parameter("caus_color", Color(0.55, 0.65, 0.52))
		_mat_suelo_lecho = mat_suelo
		_malla_lecho_agua = _malla_bloque(ALTO_AGUA - Lanzador3D.LECHO_AGUA, _mat_lecho_agua if (agua_filtro and not Engine.is_editor_hint()) else mat_suelo, mat_lado)
		_multimalla(_malla_lecho_agua, agua)   # solo el lecho (el mismo de la simulación): el agua la dibuja AguaRender3D
	else:
		_multimalla(_malla_bloque(ALTO_AGUA, _mat_agua, mat_lado), agua)
	_construir_cauce(cauce, mat_lado)
	_construir_orillas()
	_mat_lado_suelo = mat_lado
	_construir_lecho_rio(agua)
	_construir_bordes_agua(mat_lado)
	_construir_bisel_mapa()
	_construir_precipicio()
	reconstruir_bordes_cauce()      # labio cauce
	_construir_relleno_cueva()

## 28/11 (Pablo, opción B: muros más estrechos): con las caras de los muros estrechadas quedan huecos entre ellas y la roca de detrás, y por ellos se veía la textura del suelo (bajo
## cada `#` hay un bloque de suelo igual que bajo el resto). Un único plano oscuro (una malla, una llamada de dibujo) sobre todas las casillas `#` a `ALTO_RELLENO_CUEVA` sobre el suelo
## lo tapa. Sin sombras ni colisión. Los tabiques (muro de 1 casilla entre dos suelos) quedan sin plano: su lámina centrada deja suelo a los dos lados, que es lo que se ve.
## Solo el kit de cueva generado desde letras (no el lostcave, ni las ruinas, ni un nivel horneado o con escena propia).
func _construir_relleno_cueva() -> void:
	if estilo != "cueva" or _lostcave() or _ruinas_ss() or _modo_nivel or (usar_escena and ResourceLoader.exists(_ruta_escena())) or not RELLENO_CUEVA_ACTIVO:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r: float = S * 0.5
	var y: float = ALTO + ALTO_RELLENO_CUEVA
	var n_cel: int = 0
	for cy in range(_mapa.size()):
		for cx in range(String(_mapa[cy]).length()):
			var c := Vector2i(cx, cy)
			if _letra(c) != "#":
				continue
			var n_s: bool = _suelo_de_cueva(c + Vector2i(0, -1))
			var s_s: bool = _suelo_de_cueva(c + Vector2i(0, 1))
			var o_s: bool = _suelo_de_cueva(c + Vector2i(-1, 0))
			var e_s: bool = _suelo_de_cueva(c + Vector2i(1, 0))
			if (n_s and s_s) or (o_s and e_s):
				continue        # tabique
			var p: Vector3 = _centro_celda(c, y)
			_quad(st, p + Vector3(-r, 0, -r), p + Vector3(r, 0, -r), p + Vector3(r, 0, r), p + Vector3(-r, 0, r), Vector3.UP)
			n_cel += 1
	if n_cel == 0:
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = COLOR_RELLENO_CUEVA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	var mi := MeshInstance3D.new()
	mi.name = "RellenoCueva"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## 9.7 · LECHO DEL CAUCE SECO: bloque hundido ALTO_CAUCE con la piedra del suelo oscurecida y parda (material propio) y
## guijarros aplastados de tonos tierra-gris encima. Cada casilla trae ya su bloque de agua, oculto: llenar_cauce lo sube.
## Por qué un bloque de agua por casilla y no un MultiMesh: el Juego puede llenar solo una parte (el agua avanza).
func _construir_cauce(celdas: Array[Vector2i], mat_lado: Material) -> void:
	_tapas_cauce.clear()
	for pz in _pozos_cauce.values():
		if is_instance_valid(pz):
			(pz as Node).queue_free()
	_pozos_cauce.clear()
	_estado_pozo.clear()
	_estado_abierta.clear()
	_guijarros_cauce.clear()
	_celdas_cauce = celdas.duplicate()
	_guijarros = null
	_malla_lecho_plano = null
	if celdas.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bola := SphereMesh.new()
	bola.radius = 1.0
	bola.height = 2.0
	bola.radial_segments = 8
	bola.rings = 4
	var mg := StandardMaterial3D.new()
	mg.vertex_color_use_as_albedo = true
	mg.roughness = 0.9
	bola.material = mg
	mm.mesh = bola
	var malla_agua: ArrayMesh = _malla_bloque(ALTO_AGUA, _mat_agua, mat_lado)
	for c in celdas:
		var agua := MeshInstance3D.new()
		agua.mesh = malla_agua
		agua.position = _centro_celda(c, 0.0)
		agua.visible = false
		add_child(agua)
		_agua_cauce[c] = agua
	# Tapa propia (no el shader del suelo): piedra apagada y algo parda, que se lea «seco» al lado de la hierba y del río.
	var mat_lecho: StandardMaterial3D = _mat_triplanar(SUELO + "stone_arriba.png", Color(0.5, 0.47, 0.42))
	mat_lecho.albedo_color = mat_lecho.albedo_color * Color(0.72, 0.66, 0.58)
	if _mat_piedra_pack("ruinas_panel") != null:
		mat_lecho = _mat_piedra_pack("ruinas_panel", Color(0.86, 0.86, 0.86))      # 2/12 (ruinas): el lecho seco, con los paneles de piedra del pack (antes la piedra del bosque teñida de pardo)
	# Un bloque por casilla (no un MultiMesh): cada uno se oculta cuando su casilla se abre y pasa a ser pozo.
	_albedo_lecho_base = mat_lecho.albedo_color
	mat_lecho.vertex_color_use_as_albedo = true      # cauce profundo: la oclusión va en el color de vértice (las mallas sin color lo dan blanco: no cambia nada)
	_mat_lecho_cauce = mat_lecho
	_mat_falda_cauce = mat_lecho.duplicate() as StandardMaterial3D
	_mat_piedra_pozo = _mat_triplanar(SUELO + "stone_arriba.png", Color(0.5, 0.47, 0.42))
	_mat_piedra_pozo_hondo = _mat_piedra_pozo.duplicate() as StandardMaterial3D
	_mat_piedra_pozo_hondo.albedo_color = _mat_piedra_pozo.albedo_color * Color(PARED_FOSO_OSCURA, PARED_FOSO_OSCURA, PARED_FOSO_OSCURA)
	# 2/12 (ruinas): las paredes del foso, con el ladrillo del pack. El color de vértice del foso hondo (`HONDO_COLOR_*`) es frío a propósito (profundidad);
	# sobre piedra gris la dejaba azul liso: el tinte de la pared lo compensa (queda el degradado de claro a oscuro, sin el azul).
	var ladrillo: StandardMaterial3D = _mat_piedra_pack("ruinas_ladrillo")
	if ladrillo != null:
		ladrillo.vertex_color_use_as_albedo = true
		_mat_piedra_pozo = ladrillo
		_mat_piedra_pozo_hondo = ladrillo.duplicate() as StandardMaterial3D
		_mat_piedra_pozo_hondo.albedo_color = Color(1.18, 1.10, 0.98) * PARED_FOSO_PACK
	_malla_lecho_plano = _malla_bloque(ALTO_CAUCE, mat_lecho, mat_lado)
	for c in celdas:
		var tapa := MeshInstance3D.new()
		tapa.mesh = _malla_lecho_plano
		tapa.position = _centro_celda(c, 0.0)
		add_child(tapa)
		_tapas_cauce[c] = tapa
		_estado_pozo[c] = false
	_guijarros = MultiMeshInstance3D.new()
	_guijarros.multimesh = mm
	add_child(_guijarros)
	aplicar_cauce_profundo()

## cauce profundo · ¿esa casilla vecina de una `c` hace de pared (suelo, muro, terraza)? No lo son otra `c`, el agua ni el vacío.
func _pared_de_cauce(n: Vector2i) -> bool:
	var l: String = _letra(n)
	return _en_mapa(n) and l != "c" and l != " " and not _es_agua(l)

## cauce profundo · oclusión falsa: multiplicador de luz (1 = nada, menos = más oscuro) en el punto (x, z) local de la casilla `c`, según la distancia a sus lados con pared.
func _oclusion_cauce(c: Vector2i, x: float, z: float) -> float:
	var r: float = S * 0.5
	var f: float = 1.0
	for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if not _pared_de_cauce(c + (v as Vector2i)):
			continue
		var d: float = r - (x * float((v as Vector2i).x) + z * float((v as Vector2i).y))
		var t: float = clampf(1.0 - d / OCLUSION_ANCHO, 0.0, 1.0)
		f = minf(f, 1.0 - OCLUSION_FUERZA * t * t)
	return f

## cauce profundo · la tapa del lecho de una casilla con la oclusión en el color de vértice (rejilla de OCLUSION_REJILLA²). Los costados son los de la malla lisa.
func _malla_lecho_oscurecida(c: Vector2i) -> ArrayMesh:
	var malla: ArrayMesh = _malla_tapa_oscurecida(c, ALTO_CAUCE)
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _malla_lecho_plano.surface_get_arrays(1))
	malla.surface_set_material(1, _malla_lecho_plano.surface_get_material(1))
	return malla

## cauce profundo · solo la TAPA con la oclusión en el color de vértice, a la altura `y` (el lecho de 10 cm, o el fondo del foso con `cauce_hondo`). Una superficie.
func _malla_tapa_oscurecida(c: Vector2i, y: float) -> ArrayMesh:
	var n: int = OCLUSION_REJILLA
	var r: float = S * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(_mat_lecho_cauce)
	for iz in range(n):
		for ix in range(n):
			var x0: float = -r + S * float(ix) / float(n)
			var x1: float = -r + S * float(ix + 1) / float(n)
			var z0: float = -r + S * float(iz) / float(n)
			var z1: float = -r + S * float(iz + 1) / float(n)
			for p in [[x0, z0], [x1, z0], [x1, z1], [x0, z0], [x1, z1], [x0, z1]]:
				var f: float = _oclusion_cauce(c, float(p[0]), float(p[1]))
				st.set_color(Color(f, f, f))
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(float(p[0]), float(p[1])))
				st.add_vertex(Vector3(float(p[0]), y, float(p[1])))
	return st.commit()

## 13/12 (Pablo, el muíño: el dique de la compuerta era un bloque marrón de losas en mitad de la hierba): la tapa de la casilla `c` se dibuja como SUELO (un dique de tierra, la orilla que sigue)
## en vez de como lecho de losas. Solo dibujo. Lo pide la compuerta con `modelo=esclusa` (Compuerta3D._poner_esclusa).
var _tapas_como_suelo: Dictionary = {}

func tapa_cauce_como_suelo(c: Vector2i) -> void:
	if not _tapas_cauce.has(c) or _mat_suelo == null:
		return
	_tapas_como_suelo[c] = true
	(_tapas_cauce[c] as MeshInstance3D).mesh = _malla_bloque(ALTO, _mat_suelo, _mat_lado_suelo if _mat_lado_suelo != null else _mat_suelo)

## cauce profundo · aplica (o quita) la lectura de profundidad del cauce seco: color del lecho y de la pared, tapas con oclusión, grava nueva y bordes. Se llama sola al cambiar el interruptor.
func aplicar_cauce_profundo() -> void:
	if _tapas_cauce.is_empty() or _malla_lecho_plano == null or _mat_lecho_cauce == null:
		return
	var p: bool = cauce_profundo
	_mat_lecho_cauce.albedo_color = _albedo_lecho_base * (Color(LECHO_CAUCE_OSCURO, LECHO_CAUCE_OSCURO, LECHO_CAUCE_OSCURO) if p else Color.WHITE)
	_mat_falda_cauce.albedo_color = _albedo_lecho_base * (Color(PARED_CAUCE_OSCURA, PARED_CAUCE_OSCURA, PARED_CAUCE_OSCURA) if p else Color.WHITE)
	for c in _tapas_cauce.keys():
		if _tapas_como_suelo.has(c):
			continue
		(_tapas_cauce[c] as MeshInstance3D).mesh = _malla_lecho_oscurecida(c) if p else _malla_lecho_plano
	# cauce hondo: los fosos se rehacen (fondo con oclusión o liso, pared más oscura, hondo o no) y `_sincronizar_pozos` los vuelve a poner donde toque.
	for pz in _pozos_cauce.values():
		if is_instance_valid(pz):
			(pz as Node).queue_free()
	_pozos_cauce.clear()
	for c in _tapas_cauce.keys():
		_estado_pozo[c] = false
		_estado_abierta[c] = false
		(_tapas_cauce[c] as MeshInstance3D).visible = true
	_rellenar_guijarros()
	if not _sincronizar_pozos():
		reconstruir_bordes_cauce()

## cauce profundo · los guijarros del lecho seco. Con `cauce_profundo`: pocos, pequeños, de tonos tierra-gris (srgb: el color se lee como lo escrito, no como lineal, que salía casi
## blanco) y oscurecidos por la misma oclusión que el lecho. Sin él: los 9 de antes, sin tocar. Una casilla ya abierta a cuenca los lleva al fondo del pozo (`_mover_guijarros_cauce`).
func _rellenar_guijarros() -> void:
	if _guijarros == null:
		return
	var p: bool = cauce_profundo
	var por: int = GUIJARROS_CAUCE if p else GUIJARROS_ANTES
	var mm: MultiMesh = _guijarros.multimesh
	((mm.mesh as SphereMesh).material as StandardMaterial3D).vertex_color_is_srgb = p
	mm.instance_count = _celdas_cauce.size() * por
	_guijarros_cauce.clear()
	var i: int = 0
	for c in _celdas_cauce:
		var base_guij: Array = []
		for k in range(por):
			var h: int = _hash(c.x, c.y, 40 + k)
			var off := Vector3(float(h % 97) / 96.0 - 0.5, 0.0, float((h >> 7) % 97) / 96.0 - 0.5) * S * 0.85
			var r: float = (GUIJARRO_RADIO_MIN + GUIJARRO_RADIO_VAR * float((h >> 3) % 10) / 9.0) if p else (0.1 + float((h >> 3) % 10) / 70.0)
			var largo: float = GUIJARRO_ALARGADO if p else 1.4
			var alto: float = GUIJARRO_ALTO if p else 0.45
			var giro := Basis(Vector3.UP, float(h % 360))
			var forma: Basis = (giro * Basis.from_scale(Vector3(r * largo, r * alto, r))) if p else giro.scaled(Vector3(r * largo, r * alto, r))      # cauce profundo: el óvalo gira con su ángulo (antes todos miraban a lo mismo)
			var tf_g := Transform3D(forma, _centro_celda(c, ALTO_CAUCE) + off)
			mm.set_instance_transform(i, tf_g)
			base_guij.append(tf_g)
			if p:
				var gris: float = GUIJARRO_GRIS_MIN + GUIJARRO_GRIS_VAR * float((h >> 11) % 10) / 9.0
				var f: float = _oclusion_cauce(c, off.x, off.z)
				mm.set_instance_color(i, Color(gris * GUIJARRO_TINTE.r * f, gris * GUIJARRO_TINTE.g * f, gris * GUIJARRO_TINTE.b * f))
			else:
				var gris2: float = 0.32 + 0.16 * float((h >> 11) % 10) / 9.0
				mm.set_instance_color(i, Color(gris2 * 1.05, gris2, gris2 * 0.9))
			i += 1
		_guijarros_cauce[c] = [i - por, base_guij]
	for c in _celdas_cauce:
		if bool(_estado_pozo.get(c, false)):
			_mover_guijarros_cauce(c, true)

## 13.9 · POZOS: cada 0,1 s mira qué casillas `c` están abiertas a la simulación (`Terreno3D.es_cuenca`). Abierta = pozo (PozoCauce3D, sin
## tapa, fondo en `alto_agua − LECHO_AGUA` como el lecho del río y el suelo de la simulación) y los guijarros bajan al fondo; cerrada = el lecho
## seco de siempre. Se mira por sondeo y no por señal porque quien abre (`Surtidor3D`, `Mundo3D.abrir_cauce`, las compuertas) escribe directamente
## en `Terreno3D.cauces_abiertos`. Entre dos pozos vecinos, y contra el agua de río, no se dibuja pared.
func _actualizar_pozos(delta: float) -> void:
	if _tapas_cauce.is_empty():
		return
	_fundir_rumor_llenado(delta)
	_t_pozos += delta
	if _t_pozos < 0.1:
		return
	_t_pozos = 0.0
	_sincronizar_pozos()
	# 16/10 (diario 97): lo que se ve y se oye mientras el pozo se llena. La marca de humedad sube con el nivel y se queda al bajar; el
	# sonido de llenado sube de tono con el nivel (de 0,7 a 1,6) y suena cada ~0,8 s mientras el agua sube.
	for c in _pozos_cauce.keys():
		if not bool(_estado_pozo.get(c, false)):
			continue
		var pz: PozoCauce3D = _pozos_cauce[c]
		var sup: float = Terreno3D.superficie_agua(c)
		var nivel: float = clampf((sup - pz.y_fondo) / maxf(pz.y_borde - pz.y_fondo, 0.01), 0.0, 1.0)
		pz.poner_nivel(sup)
		var subiendo: bool = nivel > float(_nivel_pozo.get(c, 0.0)) + 0.004 and nivel < 0.97
		_nivel_pozo[c] = nivel
		if LLENADO_RUMOR:
			if subiendo and float(_t_sonido_pozo.get(c, 0.0)) < 1.0e8:     # las casillas que calla la Coca (reloj a 1e9) llevan su propio rumor
				_rumor_t = RUMOR_SOSTEN_S
				_rumor_nivel = maxf(_rumor_nivel, nivel)
			continue
		var t_s: float = float(_t_sonido_pozo.get(c, 0.0)) - 0.1
		if subiendo and t_s <= 0.0:
			Sfx.llenado(pz, nivel)
			t_s = 0.8
		_t_sonido_pozo[c] = maxf(t_s, 0.0)

## 3/12/2026 (Pablo: «el sonido es muy sintético y molesto»). Medido en PruebaAguaReferencia: al llenarse una piscina sonaban 16 «glu-glu» sintetizados
## (`Sfx.llenado`, llenado.wav de gen_sfx) A LA VEZ, uno por casilla de pozo que sube, y repetidos cada 0,8 s; un hechizo de agua o una crecida, decenas.
## Es lo mismo que el 30/11 molestó en la Coca, que lo cambió por un rumor de agua. Ahora vale para todo el juego: mientras ALGÚN pozo o cuenca sube suena
## UN bucle de agua grabado (`Sfx3D.bucle("agua")`, la referencia de Pablo del 29/11) que entra y sale con fundido, con el tono algo más agudo cuanto más lleno
## (como un vaso). LLENADO_RUMOR = false vuelve al «glu-glu» por casilla de antes.
static var LLENADO_RUMOR: bool = true

const RUMOR_DB: float = -6.0                 ## volumen del rumor (el archivo es flojo: ~−37 dBFS de media)

const RUMOR_TONO: Vector2 = Vector2(0.8, 1.0) ## tono con el pozo vacío y casi lleno

const RUMOR_SOSTEN_S: float = 0.6            ## s que sigue sonando tras la última subida (que no corte entre lecturas de la simulación)

const RUMOR_FUNDIDO_DB_S: float = 45.0       ## dB por segundo del fundido (de −60 a su nivel en ~1,2 s)

var _rumor: AudioStreamPlayer = null

var _rumor_t: float = 0.0

var _rumor_nivel: float = 0.0

func _fundir_rumor_llenado(delta: float) -> void:
	if not LLENADO_RUMOR:
		return
	_rumor_t = maxf(_rumor_t - delta, 0.0)
	var suena: bool = _rumor_t > 0.0
	if _rumor == null:
		if not suena:
			return
		var flujo: AudioStream = Sfx3D.bucle("agua")
		if flujo == null:
			return
		_rumor = AudioStreamPlayer.new()
		_rumor.name = "RumorLlenado"
		_rumor.stream = flujo
		_rumor.bus = Sfx3D.BUS_MUNDO if AudioServer.get_bus_index(Sfx3D.BUS_MUNDO) >= 0 else &"Master"
		_rumor.volume_db = -60.0
		add_child(_rumor)
	_rumor.pitch_scale = lerpf(RUMOR_TONO.x, RUMOR_TONO.y, clampf(_rumor_nivel, 0.0, 1.0))
	_rumor.volume_db = move_toward(_rumor.volume_db, RUMOR_DB if suena else -60.0, RUMOR_FUNDIDO_DB_S * delta)
	if suena and not _rumor.playing:
		_rumor.play()
	elif not suena and _rumor.playing and _rumor.volume_db <= -59.5:
		_rumor.stop()
		_rumor_nivel = 0.0

## cauce hondo · ¿se dibuja la casilla `c` como foso (PozoCauce3D, sin tapa)? Una cuenca abierta a la simulación, o cualquier `c` del cauce con `cauce_hondo` (también cuando ya pasó a «~»:
## el foso sigue siendo foso, ahora con agua). Y ¿con agua? Cuenca abierta, o letra de agua (`~`) / puente (`b`) en una casilla que fue `c`.
## 28/11 (la crecida de la Coca, con el cauce A RAS): una `c` abierta a la simulación que `llenar_cauce` ya pasó a «~» dejaba de ser «cuenca» (la letra ya no es `c`) y, sin cauce hondo,
## volvía a dibujarse con la TAPA del lecho seco encima del agua: la casilla era agua para el juego y se veía seca. Ahora sigue siendo pozo con agua (`_abierta_y_llena`).
func _hueco_de(c: Vector2i) -> bool:
	return (Terreno3D.cauce_hondo and not Terreno3D.cauces_a_ras.has(c)) or Terreno3D.es_cuenca(c) or _abierta_y_llena(c)

func _con_agua_de(c: Vector2i) -> bool:
	return Terreno3D.es_cuenca(c) or _abierta_y_llena(c) or (Terreno3D.cauce_hondo and not Terreno3D.cauces_a_ras.has(c) and _es_agua(_letra(c)))

## ¿Es una casilla que fue cauce seco, se abrió a la simulación y ya es agua (`~`)?
func _abierta_y_llena(c: Vector2i) -> bool:
	return Terreno3D.cauces_abiertos.has(c) and _es_agua(_letra(c))

## Pone al día lo que se dibuja de cada casilla `c` (tapa o foso, guijarros, bordes y paredes entre fosos vecinos) si su estado cambió desde la última vez. true = hubo cambios.
func _sincronizar_pozos() -> bool:
	var cambio: bool = false
	for c in _tapas_cauce.keys():
		var hueco: bool = _hueco_de(c)
		var agua: bool = _con_agua_de(c)
		if hueco == bool(_estado_pozo.get(c, false)) and agua == bool(_estado_abierta.get(c, false)):
			continue
		var cambio_hueco: bool = hueco != bool(_estado_pozo.get(c, false))
		_estado_pozo[c] = hueco
		_estado_abierta[c] = agua
		cambio = true
		(_tapas_cauce[c] as MeshInstance3D).visible = not hueco
		if hueco and not _pozos_cauce.has(c):
			var p := PozoCauce3D.new()
			p.position = _centro_celda(c, 0.0)
			add_child(p)
			if Terreno3D.cauce_hondo:
				var natural_pozo: bool = _cauce_natural()      # 29/11: pared de roca oscura y sin el bordillo recto (lo sustituye el labio irregular)
				var hondo_pozo: bool = natural_pozo and ORILLA_NATURAL.hondo_activo      # 29/11: sensación de profundidad (pared retranqueada con degradado, fondo oscuro y frío, agua más oscura)
				if hondo_pozo:
					p.inclinacion = HONDO_INCLINACION
					p.color_pie = HONDO_COLOR_PIE
					p.color_medio = HONDO_COLOR_MEDIO
					p.color_boca = HONDO_COLOR_BOCA
					_ajustar_agua_hondo()
				p.construir(S, ALTO_AGUA - Terreno3D.LECHO_AGUA, ALTO, _pared_cauce_roca() if natural_pozo else _mat_piedra_pozo_hondo, _mat_fondo_hondo(_perfil_de_pozo(c)) if hondo_pozo else _mat_lecho_cauce, _malla_tapa_oscurecida(c, ALTO_AGUA - Terreno3D.LECHO_AGUA) if cauce_profundo else null, not natural_pozo)
			else:
				p.construir(S, ALTO_AGUA - Terreno3D.LECHO_AGUA, ALTO, _mat_piedra_pozo, _mat_lecho_cauce)
			_pozos_cauce[c] = p
		if _pozos_cauce.has(c):
			(_pozos_cauce[c] as Node3D).visible = hueco
		if cambio_hueco:
			_mover_guijarros_cauce(c, hueco)
	if cambio:
		reconstruir_bordes_cauce()      # labio cauce: la casilla que se abre/cierra cambia de seco a orilla (o al revés)
		for c in _pozos_cauce.keys():
			var p: PozoCauce3D = _pozos_cauce[c]
			for i in range(PozoCauce3D.LADOS.size()):
				var n: Vector2i = (c as Vector2i) + PozoCauce3D.LADOS[i]
				var sin_pared: bool = bool(_estado_pozo.get(n, false)) or _letra(n) == "~"
				p.mostrar_lado(i, not sin_pared)
	return cambio

## labio cauce · BORDE DEL CAUCE SECO. Una arista por cada lado de casilla entre suelo normal y `c` (nada entre `c` y `c`, ni hacia agua, muros o vacío).
## Se reutiliza BordePiedras3D: labio V3 con el shader del suelo (`_mat_suelo`, así el estado y las tiras de joints siguen por encima de la arista), falda y cantos.
##   · `c` CERRADA (lecho seco, 0,1 u por debajo del suelo): la pared mide 0,1, así que el labio (0,2) la cubre ENTERA y la falda (0,3) es en la práctica
##     una rampa de 0,1 sobre el lecho; por eso la falda lleva el material del LECHO (`_mat_lecho_cauce`, que es el suelo que continúa), no el costado del suelo.
##     Cantos más pequeños y escasos (2 por lado, 0,25–0,45 u): contra una zanja de 10 cm los de 0,6 u parecerían rocas.
##   · `c` ABIERTA (pozo, `_estado_pozo`): pasa a ser ORILLA de agua, igual que una casilla de tierra junto a `~`: fondo en el del pozo, falda con el material del
##     costado y cantos de serie. El labio no se tapa con el agua (está 0,04 por encima de ella) y sigue siendo la arista de arriba de la pared del pozo. Un nodo
##     por estado y se rehacen los dos cuando una casilla cambia: nunca queda un borde seco flotando sobre un pozo ni uno de pozo sobre un lecho cerrado.
##   · Sin duplicar las orillas de agua: `_construir_bordes_agua` solo mira suelo ↔ `~` y aquí solo suelo ↔ `c`; un pozo pegado a `~` no tiene arista (misma agua).
## Una malla de labio y una de falda por estado, y un MultiMesh de cantos: no hay nodos por casilla. Sin colisión.
func reconstruir_bordes_cauce() -> void:
	var secos: Array = []
	var abiertos: Array = []
	if bisel_cauce and bisel_suelo and _mat_suelo != null and _mat_lado_suelo != null and not _tapas_cauce.is_empty():
		var dirs: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
		var y_fondo_pozo: float = ALTO_AGUA - Terreno3D.LECHO_AGUA
		for cc in _tapas_cauce.keys():
			var c: Vector2i = cc
			var hueco: bool = bool(_estado_pozo.get(c, false))      # cauce hondo: el foso seco también baja hasta el fondo (borde de lecho, no de orilla)
			var abierta: bool = bool(_estado_abierta.get(c, false))
			for v in dirs:
				var n: Vector2i = c + (v as Vector2i)
				var l: String = _letra(n)
				if _es_agua(l) or l == "#" or l == " " or l == "c" or not _en_mapa(n) or Terreno3D.altura_en(n) > 0:
					continue
				# La casilla ALTA es la de suelo (n) y el lado bajo queda hacia la `c`: dirección -v.
				var b: Dictionary = {"c": n, "v": -(v as Vector2i), "y_alto": ALTO, "y_bajo": y_fondo_pozo if hueco else ALTO_CAUCE, "perfil": ORILLA_NATURAL.perfil_de(estilo, _tipo_suelo(n))}
				if not bordes_blandos:
					b["solo_labio"] = true
				(abiertos if abierta else secos).append(b)
	if _bordes_cauce == null:
		_bordes_cauce = BordePiedras3D.new()
		_bordes_cauce.name = "BordesCauce"
		_bordes_cauce.ancho_labio = BORDE_LABIO_ANCHO
		_bordes_cauce.sobresale_labio = BORDE_LABIO_SOBRESALE
		_bordes_cauce.falda_arriba = 0.8         # pared de 10 cm: la falda es una rampa, no una pared (si no, banda oscura)
		_bordes_cauce.piedras_por_borde = 2
		_bordes_cauce.piedra_min = 0.25
		_bordes_cauce.piedra_max = 0.45
		add_child(_bordes_cauce)
		_bordes_cauce_abierto = BordePiedras3D.new()
		_bordes_cauce_abierto.name = "BordesCauceAbierto"
		_bordes_cauce_abierto.ancho_labio = BORDE_LABIO_ANCHO
		_bordes_cauce_abierto.sobresale_labio = BORDE_LABIO_SOBRESALE
		add_child(_bordes_cauce_abierto)
	# cauce profundo: la pared interior (falda) más oscura que el lecho, el pie del labio como pared vertical y el labio con sombra sobre el lecho. Apagado = lo de antes.
	_bordes_cauce.labio_pie_arriba = PIE_LABIO_CAUCE if cauce_profundo else BordePiedras3D.LABIO_PIE_ARRIBA
	_bordes_cauce.labio_proyecta_sombra = cauce_profundo
	# cauce hondo: la pared mide 0,94 u (no 10 cm): falda de pared (normal horizontal) y cantos de serie; el foso con agua conserva el labio con sombra.
	_bordes_cauce.falda_arriba = 0.0 if Terreno3D.cauce_hondo else 0.8
	_bordes_cauce.piedras_por_borde = 3 if Terreno3D.cauce_hondo else 2
	_bordes_cauce.piedra_min = 0.3 if Terreno3D.cauce_hondo else 0.25
	_bordes_cauce.piedra_max = 0.6 if Terreno3D.cauce_hondo else 0.45
	_bordes_cauce_abierto.labio_pie_arriba = PIE_LABIO_CAUCE if (cauce_profundo and Terreno3D.cauce_hondo) else BordePiedras3D.LABIO_PIE_ARRIBA
	_bordes_cauce_abierto.labio_proyecta_sombra = cauce_profundo and Terreno3D.cauce_hondo
	_bordes_cauce.construir(secos, S, _mat_falda_cauce if (cauce_profundo and _mat_falda_cauce != null) else _mat_lecho_cauce, _mat_suelo)
	# 29/11: la franja naranja a los lados del agua era la FALDA de este nodo (0,3 u al pie de la pared, con el costado `cuerpo.png` de los bloques de tierra): con la orilla natural lleva la roca oscura del pozo.
	var natural: bool = _cauce_natural()
	_bordes_cauce_abierto.construir(abiertos, S, _pared_cauce_roca() if natural else _mat_lado_suelo, _mat_suelo)
	if natural:
		for nodo in [_bordes_cauce, _bordes_cauce_abierto]:
			var lb: Node3D = (nodo as Node3D).get_node_or_null("labio") as Node3D
			if lb != null:
				lb.visible = false          # el labio recto de siempre lo sustituye el irregular de `_montar_labio_cauce` (los nodos y sus cuentas se quedan)
	_montar_labio_cauce(secos + abiertos if natural else [])

## 29/11 · LABIO IRREGULAR DEL CAUCE HONDO (OrillaNatural3D.construir_labio_cauce): una malla de 2 superficies + cantos para todo el cauce, rehecha con cada cambio de estado. Solo con `orilla_natural`,
## estilo bosque y `Terreno3D.cauce_hondo` (el estanque de Bosque_01); cueva y ruinas no. Solo las aristas hacia un foso hondo (no las del lecho seco de 10 cm).
var _cauce_labio: MeshInstance3D = null

var _cauce_labio_cantos: MultiMeshInstance3D = null

var _mat_pared_cauce: StandardMaterial3D = null

var cauce_labio_medida: Dictionary = {}

## ¿Rige el sistema general de orilla y profundidad en este nivel? (29/11: sin condiciones de estilo ni de nombre; solo capacidades —hay bordes blandos y suelo con shader— y las
## EXCEPCIONES explícitas de `OrillaNatural3D`.)
func _orilla_general() -> bool:
	return orilla_natural and bordes_blandos and bisel_suelo and _mat_suelo != null and ORILLA_NATURAL.aplica_a(nivel)

func _cauce_natural() -> bool:
	return _orilla_general() and Terreno3D.cauce_hondo

## La pared del pozo hondo con la roca oscura y rugosa de la pared de foso (`pared_foso_cueva.png`, la misma que ya usan los costados en la cueva), que casa con el lecho de losas.
func _pared_cauce_roca() -> StandardMaterial3D:
	if _mat_pared_cauce == null and _mat_piedra_pack("ruinas_ladrillo") != null:
		# 2/12 (ruinas): la pared del foso, con el ladrillo del pack (antes la roca de la cueva con emisión azulada: se leía como un panel azul liso).
		# El tinte compensa el frío del color de vértice del foso hondo; un mínimo de emisión neutra para que no salga negra al fondo.
		_mat_pared_cauce = _mat_piedra_pack("ruinas_ladrillo", Color(1.18, 1.10, 0.98) * PARED_FOSO_PACK)
		_mat_pared_cauce.vertex_color_use_as_albedo = true
		# la pared del foso se ve de refilón y en sombra: con el ladrillo a su tamaño (24 hiladas por casilla) salía un gris liso. Hiladas ×2,5 y más relieve.
		_mat_pared_cauce.uv1_scale = Vector3.ONE / (S * LADRILLO_FOSO_ESCALA)
		_mat_pared_cauce.normal_scale = 1.6
		_mat_pared_cauce.emission_enabled = true
		_mat_pared_cauce.emission_texture = _mat_pared_cauce.albedo_texture
		_mat_pared_cauce.emission = Color(0.8, 0.8, 0.8)
		_mat_pared_cauce.emission_energy_multiplier = PARED_EMISION * 0.25
	if _mat_pared_cauce == null:
		_mat_pared_cauce = _mat_triplanar(SUELO + "pared_foso_cueva.png", Color(0.3, 0.33, 0.4))
		_mat_pared_cauce.uv1_scale = Vector3(1.0, PARED_FOSO_ESCALA_V, 1.0) / (S * 2.0)
		_mat_pared_cauce.albedo_color = _mat_pared_cauce.albedo_color * PARED_FOSO_BRILLO
		# 30/11: emisión mínima con la propia textura (ver `PARED_EMISION`): la pared nunca sale negra plana aunque la luz no baje al foso.
		_mat_pared_cauce.emission_enabled = true
		_mat_pared_cauce.emission_texture = _mat_pared_cauce.albedo_texture
		_mat_pared_cauce.emission = Color(0.62, 0.70, 0.85)
		_mat_pared_cauce.emission_energy_multiplier = PARED_EMISION
	return _mat_pared_cauce

## 29/11 · PROFUNDIDAD DEL CAUCE HONDO (Pablo: «faltaría una sensación de profundidad»; solo dibujo; se apaga con `ORILLA_NATURAL.hondo_activo = false` o `orilla_natural = false`).
## Lleno, el foso de ~0,94 u se leía como una alfombra de losas azuladas a ras de la hierba: el agua lo aclaraba a propósito (`filtro_realce` 1,7 y velo turquesa 0,5, del 23/10) y no había pared a la vista.
## Pistas: pared retranqueada por abajo (se ve una franja de pared desde arriba) con degradado vertical (boca en sombra bajo el vuelo del labio, pie oscuro y frío), fondo más oscuro y frío,
## y en el agua de este foso (solo donde `cauce` = 1): más absorción, menos realce/velo, y una banda de oclusión pegada a las paredes. Sin luces nuevas: color de vértice y parámetros de shader.
const HONDO_NIEBLA_COLOR: Color = Color(0.50, 0.60, 0.74)

const HONDO_NIEBLA_ALFA: float = 0.08

const HONDO_INCLINACION: float = 0.30

## 30/11 (v2): la pared salía NEGRA PURA: textura de roca ya oscura × albedo ×0,55 × color de vértice (0,26–0,58) × 0,9 y sin luz que llegara al fondo del foso. Ahora los colores de vértice son más claros y la
## pared lleva una EMISIÓN mínima con su propia textura (`PARED_EMISION`): nunca negra plana, se lee la roca y su relieve aunque la luz no llegue.
const HONDO_COLOR_PIE: Color = Color(0.32, 0.38, 0.50)

const HONDO_COLOR_MEDIO: Color = Color(0.70, 0.74, 0.82)

const HONDO_COLOR_BOCA: Color = Color(0.62, 0.62, 0.66)

const PARED_EMISION: float = 0.12

## Fondo del foso por PERFIL de orilla (no losas en todos: un estanque natural no lleva losas talladas): tinte frío y escala de la textura (u por mosaico).
## natural → lecho de cantos del río (`LechoRio3D`), roca → roca de cueva, blando → barro, construido → las losas de siempre.
const HONDO_FONDO_TINTE: Color = Color(0.32, 0.40, 0.56)

const HONDO_FONDO_TINTE_LOSAS: Color = Color(0.55, 0.62, 0.80)

var _mats_fondo_hondo: Dictionary = {}

## El perfil de orilla de un foso: el de su primera casilla de tierra vecina (o el del suelo «hierba» del estilo).
func _perfil_de_pozo(c: Vector2i) -> String:
	for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		var n: Vector2i = c + (d as Vector2i)
		var l: String = _letra(n)
		if _en_mapa(n) and l != "c" and l != "#" and l != " " and not _es_agua(l):
			return ORILLA_NATURAL.perfil_de(estilo, _tipo_suelo(n))
	return ORILLA_NATURAL.perfil_de(estilo, 0)

func _mat_fondo_hondo(perfil: String) -> Material:
	if not _mats_fondo_hondo.has(perfil):
		var m: StandardMaterial3D = null
		var ruta: String = ""
		var tex: Texture2D = null
		var escala_u: float = 4.0
		match perfil:
			"natural":
				tex = LechoRio3D.textura()
				escala_u = LechoRio3D.TAM_TEXTURA_ARCHIVO_U if LechoRio3D.hay_textura_archivo() else LechoRio3D.TAM_TEXTURA_U
			"roca":
				ruta = SUELO + "roca_cueva_arriba.png"
				escala_u = S * 2.0
			"blando":
				tex = _textura_barro()
				escala_u = S * 2.0
		if ruta != "" and ResourceLoader.exists(ruta):
			tex = _tex(ruta)
		if tex != null:
			m = StandardMaterial3D.new()
			m.albedo_texture = tex
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3.ONE / escala_u
			m.roughness = 1.0
			m.metallic_specular = 0.0
			m.vertex_color_use_as_albedo = true       # la oclusión del fondo va en el color de vértice
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			m.albedo_color = Color(OSCURECER_SUELO, OSCURECER_SUELO, OSCURECER_SUELO) * HONDO_FONDO_TINTE
			m.emission_enabled = true      # un mínimo propio de visibilidad (en la cueva a oscuras el fondo del foso se intuye)
			m.emission_texture = tex
			m.emission = Color(0.55, 0.65, 0.85)
			m.emission_energy_multiplier = PARED_EMISION * 0.6
		else:
			m = _mat_lecho_cauce.duplicate() as StandardMaterial3D       # construido: las losas de siempre, algo más oscuras y frías
			m.albedo_color = _mat_lecho_cauce.albedo_color * (Color(0.62, 0.64, 0.68) if _mat_piedra_pack("ruinas_panel") != null else HONDO_FONDO_TINTE_LOSAS)      # (2/12, ruinas: el panel del pack, más oscuro y casi sin azul)
		_mats_fondo_hondo[perfil] = m
	return _mats_fondo_hondo[perfil]

## Parámetros del agua del nivel según el perfil dominante de su suelo (`OrillaNatural3D.AGUA_POR_PERFIL`): en cueva menos oscuridad y más color propio, para que el agua SE VEA.
func _ajustar_agua_hondo() -> void:
	if _agua_render == null:
		return
	var p: Dictionary = ORILLA_NATURAL.AGUA_POR_PERFIL[ORILLA_NATURAL.perfil_de(estilo, 0)]
	_agua_render.ajustar("cauce_dens", float(p["dens"]))
	_agua_render.ajustar("cauce_oscuro", float(p["oscuro"]))
	_agua_render.ajustar("cauce_centro", float(p["centro"]))
	_agua_render.ajustar("filtro_realce", float(p["realce"]))
	_agua_render.ajustar("filtro_velo", float(p["velo"]))
	_agua_render.ajustar("cauce_borde", float(p["borde"]))
	_agua_render.ajustar("cauce_borde_ancho", float(p["ancho"]))
	if p.has("hondo"):
		_agua_render.ajustar("filtro_hondo", p["hondo"])

func _montar_labio_cauce(bordes: Array) -> void:
	for n in [_cauce_labio, _cauce_labio_cantos]:
		if n != null and is_instance_valid(n):
			(n as Node).queue_free()
	_cauce_labio = null
	_cauce_labio_cantos = null
	cauce_labio_medida = {}
	var y_pozo: float = ALTO_AGUA - Terreno3D.LECHO_AGUA
	var hondos: Array = []
	for b in bordes:
		if absf(float((b as Dictionary)["y_bajo"]) - y_pozo) < 0.01:
			hondos.append(b)
	if hondos.is_empty():
		return
	var res: Dictionary = ORILLA_NATURAL.construir_labio_cauce(hondos, S, _mat_suelo, _pared_cauce_roca())
	if res["malla"] == null:
		return
	_cauce_labio = MeshInstance3D.new()
	_cauce_labio.name = "CauceLabio"
	_cauce_labio.mesh = res["malla"]
	_cauce_labio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cauce_labio)
	var n_c: int = 0
	if res["cantos"] != null:
		_cauce_labio_cantos = MultiMeshInstance3D.new()
		_cauce_labio_cantos.name = "CauceLabioCantos"
		_cauce_labio_cantos.multimesh = res["cantos"]
		_cauce_labio_cantos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_cauce_labio_cantos)
		n_c = (res["cantos"] as MultiMesh).instance_count
	cauce_labio_medida = {"bordes": int(res["bordes"]), "tris": int(res["tris"]), "cantos": n_c}

## Los 9 guijarros de una casilla: sobre el lecho (cerrada) o en el fondo del pozo (abierta).
func _mover_guijarros_cauce(c: Vector2i, abierta: bool) -> void:
	if _guijarros == null or not _guijarros_cauce.has(c):
		return
	var datos: Array = _guijarros_cauce[c]
	var mm: MultiMesh = _guijarros.multimesh
	var dy: float = (ALTO_AGUA - Terreno3D.LECHO_AGUA + 0.02 - ALTO_CAUCE) if abierta else 0.0
	for k in range((datos[1] as Array).size()):
		var tf: Transform3D = (datos[1] as Array)[k]
		tf.origin.y += dy
		mm.set_instance_transform(int(datos[0]) + k, tf)

## 29/11: la orilla natural (OrillaNatural3D) sustituye a la pared recta del río y las charcas: una malla de playa y talud + unos cantos para todo el mapa. Los nodos viejos de la orilla
## (BordePiedras3D: labio, falda y ribera curva) se QUEDAN construidos —las pruebas los cuentan— pero ocultos: no dibujan ni cuestan llamadas.
const ORILLA_NATURAL = preload("res://presentacion/orilla_natural_3d.gd")      # preload: el nombre de clase global no existe hasta que el editor reescanea el proyecto

## V3 · LABIO DEL BORDE DEL MAPA. Los bloques de tierra que dan al vacío (el borde del cuadrado, o una casilla « » sin suelo) enseñan una pared con
## la arista de arriba viva. Solo labio: no hay suelo bajo el que fundir una falda ni se ponen piedras. No se tocan el agua, los puentes ni el
## cauce seco (su banco ya lleva lo suyo). Las terrazas (`Terreno3D.alturas`, las pone el nivel después) llevan su propio labio en `_vigilar_alturas`;
## el de una casilla elevada en el borde del mapa (hoy ninguna) quedaría enterrado en su columna.
func _construir_bisel_mapa() -> void:
	if not bisel_suelo or _mat_suelo == null:
		return
	var bordes: Array = []
	var simas: Array[Vector2i] = []      # 25/12: en las ruinas, las simas de dentro llevan brocal de sillares (BrocalPiedra) y no este labio (salía verde lima)
	if estilo == "ruinas":
		simas = Precipicio3D.huecos_interiores(_lado, _letra)
	var dirs: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for y in range(_lado):
		for x in range(_mapa[y].length()):
			var c := Vector2i(x, y)
			var l: String = _letra(c)
			if _es_agua(l) or l == " " or l == "c":
				continue
			for v in dirs:
				var vec: Vector2i = c + (v as Vector2i)
				var fuera: bool = vec.x < 0 or vec.y < 0 or vec.y >= _lado or vec.x >= _mapa[vec.y].length() or _letra(vec) == " "
				if fuera and not simas.has(vec):
					bordes.append({"c": c, "v": v, "y_alto": ALTO, "y_bajo": 0.0, "solo_labio": true})
	if bordes.is_empty():
		return
	_bordes_mapa = BordePiedras3D.new()
	_bordes_mapa.name = "BordesMapa"
	_bordes_mapa.ancho_labio = BORDE_LABIO_ANCHO
	_bordes_mapa.sobresale_labio = BORDE_LABIO_SOBRESALE
	add_child(_bordes_mapa)
	_bordes_mapa.construir(bordes, S, _mat_lado_suelo, _mat_suelo)

## 24/11 · PRECIPICIO: las casillas « » de DENTRO del mapa (el paso de tierra de los bosques generados) llevan paredes de roca que bajan a
## la oscuridad y un fondo negro (`Precipicio3D`). Encima, el labio del borde (`_construir_bisel_mapa`) y el costado del bloque, como siempre.
var _precipicio: Precipicio3D = null

func _construir_precipicio() -> void:
	if _precipicio != null and is_instance_valid(_precipicio):
		_precipicio.queue_free()
	_precipicio = null
	var huecos: Array[Vector2i] = Precipicio3D.huecos_interiores(_lado, _letra)
	if huecos.is_empty():
		return
	_precipicio = Precipicio3D.new()
	_precipicio.name = "Precipicio"
	add_child(_precipicio)
	var cueva: bool = estilo == "cueva" or estilo == "ruinas"      # 25/12: en las ruinas la sima salía naranja (el costado de los bloques de tierra): roca gris, como la cueva
	# La roca: en cueva, la de la pared del foso; fuera, la del costado de los bloques (`cuerpo.png`), algo más gris: la tierra sigue en roca.
	var ruta: String = SUELO + ("pared_foso_cueva.png" if cueva else "cuerpo.png")
	var tinte: Color = Color(1.0, 0.98, 1.02) if cueva else Color(0.8, 0.74, 0.7)
	_precipicio.construir(huecos, _letra, _centro_celda, S, _tex(ruta), tinte * OSCURECER_SUELO)

## V4/B2: pide la imagen del estado del juego (`Mundo3D.textura_estados()`: se rehace sola si algo cambió y es el mismo objeto de siempre) y se la da
## al suelo (`estado_juego`), al agua (`estado`, B = helado) y a la hierba. Solo vuelve a asignar los uniforms si el objeto cambió (el mapa cambió de
## tamaño, o es la primera vez). Barato: sin cambios no sube nada. La hierba, al sembrarse, la pide ella misma (`set_estado`).
func _subir_estado_juego() -> void:
	if _mat_suelo == null:
		return
	var tex: ImageTexture = Mundo3D.textura_estados()
	var extra: ImageTexture = Mundo3D.textura_estados_extra()
	if extra != _tex_estado_extra:
		_tex_estado_extra = extra
		_mat_suelo.set_shader_parameter("estado_extra", extra)
		if _contacto_tex != null and _agua_render != null:
			_agua_render.ajustar("electricidad_mapa", extra)
	if tex != _tex_estado_juego:
		_tex_estado_juego = tex
		_mat_suelo.set_shader_parameter("estado_juego", tex)
		if _mat_losas != null:
			_mat_losas.set_shader_parameter("estado_juego", tex)      # 7/12: las losas del pack de las ruinas pintan los estados encima
		if _mat_agua != null:
			_mat_agua.set_shader_parameter("estado", tex)
		if _hierba != null:
			_hierba.set_estado_textura(tex)

## Distancia de cada casilla de agua a la tierra más cercana (0 = tierra), /4 para caber en un byte.
func _mapa_orilla() -> Image:
	var orilla := Image.create_empty(_lado, _lado, false, Image.FORMAT_R8)
	var dist: Dictionary = {}
	var cola: Array[Vector2i] = []
	for y in range(_lado):
		for x in range(_mapa[y].length()):
			if not _es_agua(_letra(Vector2i(x, y))):
				dist[Vector2i(x, y)] = 0
				cola.append(Vector2i(x, y))
	var i: int = 0
	while i < cola.size():
		var c: Vector2i = cola[i]
		i += 1
		for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + v
			if n.x < 0 or n.y < 0 or n.y >= _lado or n.x >= _mapa[n.y].length() or dist.has(n):
				continue
			dist[n] = int(dist[c]) + 1
			cola.append(n)
	for y in range(_lado):
		for x in range(_lado):
			orilla.set_pixel(x, y, Color(clampf(float(dist.get(Vector2i(x, y), 0)) / 4.0, 0.0, 1.0), 0.0, 0.0))
	# 10/10: la distancia sale por casillas (de 4 en 4 vecinos) y su contorno es un rombo: la orilla salía en picos. Se
	# amplía con interpolación cúbica para que el contorno sea curvo; el shader lee igual (solo cambia la resolución).
	orilla.resize(_lado * 4, _lado * 4, Image.INTERPOLATE_CUBIC)
	return orilla

## Normal del agua: la pintada por Pablo (suelo_meshy/agua_normal.png) si existe; si no, ruido suave.
## Relieve del suelo: suelo_meshy/suelo_normal.png si existe; si no, ruido fino convertido a normal.
func _normal_suelo() -> Texture2D:
	if ResourceLoader.exists(SUELO + "suelo_normal.png"):
		return load(SUELO + "suelo_normal.png") as Texture2D
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.035
	n.fractal_octaves = 4
	n.fractal_lacunarity = 2.4
	n.fractal_gain = 0.55
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 10.0
	nt.noise = n
	return nt

func _normal_agua() -> Texture2D:
	if ResourceLoader.exists(SUELO + "agua_normal.png"):
		return load(SUELO + "agua_normal.png") as Texture2D
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.02
	n.fractal_octaves = 2
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 6.0
	nt.noise = n
	return nt

## 13/11: el Shader del suelo y el del agua, uno por código para toda la sesión (si no, cada nivel los recompila en su primer fotograma).
static var _shaders: Dictionary = {}

static func _shader_de(codigo: String) -> Shader:
	if not _shaders.has(codigo):
		var sh := Shader.new()
		sh.code = codigo
		_shaders[codigo] = sh
	return _shaders[codigo]

func _tex(ruta: String) -> Texture2D:
	if ResourceLoader.exists(ruta):
		return load(ruta) as Texture2D
	_avisos.append("falta " + ruta.get_file())
	return null

## Tinte del FALLBACK del barro (estilo «pantano»): oliva pardo hacia #887F69 con algo del verde pantano #346A60, sobre la tierra, y cuánto (0 = tierra tal cual).
const BARRO_FALLBACK_TINTE: Color = Color(0.36, 0.40, 0.30)

const BARRO_FALLBACK_FUERZA: float = 0.55

const BARRO_FALLBACK_VALOR: float = 0.92

## La hierba del suelo en el pantano: se enfría hacia el verde salvia/pantano (#346A60 sobre el lima del bosque) y se apaga un poco.
const HIERBA_PANTANO_TINTE: Color = Color(0.20, 0.42, 0.36)

const HIERBA_PANTANO_FUERZA: float = 0.50

const HIERBA_PANTANO_VALOR: float = 0.82

## Textura del suelo de barro: `arte/suelo_meshy/barro_arriba.png` si existe; si no, la tierra teñida (`_tintar`).
func _textura_barro() -> Texture2D:
	if ResourceLoader.exists(SUELO + "barro_arriba.png"):
		return load(SUELO + "barro_arriba.png") as Texture2D
	var base: Texture2D = load(SUELO + "tierra_arriba.png") as Texture2D if ResourceLoader.exists(SUELO + "tierra_arriba.png") else _tex(SUELO + "dirt_arriba.png")
	return _tintar(base, BARRO_FALLBACK_TINTE, BARRO_FALLBACK_FUERZA, BARRO_FALLBACK_VALOR)

## Una copia de `base` mezclada con `tinte` (alfa `fuerza`) y multiplicada por `valor` (nativo con `blend_rect`, sin bucle por píxel). Si no se puede leer, devuelve `base`.
func _tintar(base: Texture2D, tinte: Color, fuerza: float, valor: float) -> Texture2D:
	if base == null:
		return null
	var img: Image = base.get_image()
	if img == null:
		return base
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var r := Rect2i(0, 0, img.get_width(), img.get_height())
	var capa := Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	capa.fill(Color(tinte.r, tinte.g, tinte.b, fuerza))
	img.blend_rect(capa, r, Vector2i.ZERO)
	capa.fill(Color(0.0, 0.0, 0.0, 1.0 - valor))
	img.blend_rect(capa, r, Vector2i.ZERO)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

## 2/12/2026 (Pablo: «mira el agua y el puente: es un papel pintado»): en el estilo «ruinas», el foso, el lecho seco y los costados del agua llevan la
## PIEDRA DEL PACK Stylescape en vez de la piedra del bosque teñida (parda en el lecho, azulada en el foso). `banda` = "ruinas_ladrillo" (paredes) o
## "ruinas_panel" (fondos): las crea herramientas/generar_piezas_stylescape.gd. Triplanar del mundo, una repetición por casilla, con su mapa de normales.
## null si no es el estilo ruinas o el pack no está generado (entonces, lo de siempre).
const PIEDRA_PACK: String = "res://arte/stylescape/texturas/"

func _mat_piedra_pack(banda: String, tinte: Color = Color.WHITE) -> StandardMaterial3D:
	if estilo != "ruinas" or not ResourceLoader.exists(PIEDRA_PACK + banda + "_D.res"):
		return null
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(PIEDRA_PACK + banda + "_D.res") as Texture2D
	m.albedo_color = tinte
	if ResourceLoader.exists(PIEDRA_PACK + banda + "_N.res"):
		m.normal_enabled = true
		m.normal_texture = load(PIEDRA_PACK + banda + "_N.res") as Texture2D
	m.roughness = 1.0
	m.metallic_specular = 0.2
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / S
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

func _mat_triplanar(ruta: String, color_si_falta: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.roughness = 1.0
	m.metallic_specular = 0.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var t: Texture2D = _tex(ruta)
	if t != null:
		m.albedo_texture = t
		var brillo_bloque: float = OSCURECER_SUELO * Albedos3D.valor_bloque(ruta, albedos_eow)      # albedos: el VALOR de su familia (el contraste no se puede tocar en un StandardMaterial3D)
		m.albedo_color = Color(brillo_bloque, brillo_bloque, brillo_bloque)
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / (S * 2.0)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	else:
		m.albedo_color = color_si_falta
	return m

## Un bloque de una casilla: tapa (material propio) y cuatro costados (material de tierra).
func _malla_bloque(h: float, mat_tapa: Material, mat_lado: Material) -> ArrayMesh:
	var r: float = S * 0.5
	var malla := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat_tapa)
	_quad(st, Vector3(-r, h, -r), Vector3(r, h, -r), Vector3(r, h, r), Vector3(-r, h, r), Vector3.UP)
	st.commit(malla)
	var sl := SurfaceTool.new()
	sl.begin(Mesh.PRIMITIVE_TRIANGLES)
	sl.set_material(mat_lado)
	_quad(sl, Vector3(r, 0, r), Vector3(-r, 0, r), Vector3(-r, h, r), Vector3(r, h, r), Vector3(0, 0, 1))
	_quad(sl, Vector3(r, 0, -r), Vector3(r, 0, r), Vector3(r, h, r), Vector3(r, h, -r), Vector3(1, 0, 0))
	_quad(sl, Vector3(-r, 0, -r), Vector3(r, 0, -r), Vector3(r, h, -r), Vector3(-r, h, -r), Vector3(0, 0, -1))
	_quad(sl, Vector3(-r, 0, r), Vector3(-r, 0, -r), Vector3(-r, h, -r), Vector3(-r, h, r), Vector3(-1, 0, 0))
	sl.commit(malla)
	return malla

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	for v in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.set_uv(Vector2((v as Vector3).x, (v as Vector3).z))
		st.add_vertex(v as Vector3)

func _multimalla(malla: Mesh, transformaciones: Array[Transform3D]) -> void:
	if transformaciones.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malla
	mm.instance_count = transformaciones.size()
	for i in range(transformaciones.size()):
		mm.set_instance_transform(i, transformaciones[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)


## --- Decorado: bibliotecas de Meshy ---

## 28/11: el relleno oscuro de las casillas `#` (ver `_construir_relleno_cueva`): interruptor, altura sobre el suelo en u (la roca mide ~2,2; cerca de la coronación se lee como macizo, a ras
## de suelo como un foso) y color (casi negro con un punto del azul de la penumbra de la cueva).
const RELLENO_CUEVA_ACTIVO: bool = false      # 28/11: descartado con los muros gruesos estrechos (se leía como láminas con franjas oscuras); se deja el código por si se retoma

const ALTO_RELLENO_CUEVA: float = 0.05

const COLOR_RELLENO_CUEVA: Color = Color(0.045, 0.07, 0.15)

func _suelo_de_cueva(q: Vector2i) -> bool:
	return _en_mapa(q) and _letra(q) != "#" and _letra(q) != " "

## --- 24/11: paredes y adornos de cueva con el pack Stylized Lost Cave (`paredes_cueva = "lostcave"`) ---
const PAREDES_LC = preload("res://presentacion/paredes_lostcave.gd")

func _lostcave() -> bool:
	return paredes_cueva == "lostcave" and PAREDES_LC.disponible()

## --- 25/11: estilo «ruinas»: muros finos del pack Stylescape: Ruins en los `#` que tocan suelo (presentacion/paredes_stylescape.gd) ---
const PAREDES_SS = preload("res://presentacion/paredes_stylescape.gd")

const LOSAS_RUINAS_NORMAL: String = "res://arte/stylescape/texturas/losas_piedra_ruinas_normal.res"      ## 2/12: su relieve (generar_piezas_stylescape.gd)

const TAM_LOSAS_RUINAS: float = 1.5      ## casillas que mide una repetición de la textura (3 × 3 losas): 1,5 = dos losas por casilla · 2,0 = como antes

const LOSAS_RUINAS: String = "res://arte/stylescape/texturas/losas_piedra_ruinas.res"      ## 25/11: las losas del suelo con el tono de los muros (estilo «ruinas»)

func _ruinas_ss() -> bool:
	return estilo == "ruinas" and PAREDES_SS.disponible()

## 27/11: el suelo y el vestido de las «ruinas completas» (ver `presentacion/ruinas_completas_3d.gd`): solo con el interruptor, el estilo «ruinas» y el pack generado.
const RuinasCompletas = preload("res://presentacion/ruinas_completas_3d.gd")

func _ruinas_completas_activas() -> bool:
	return ruinas_completas and _ruinas_ss()

## 3/12/2026 (Pablo: «me interesan los assets y crear lo que se necesita; es posible que con los últimos packs haya assets que se puedan usar»): ATREZO DEL MAPA.
##   ; atrezo <id> x y [giro=grados] [dx=u] [dz=u] [dy=u] [escala=n]
## Coloca en la casilla (x, y) CUALQUIER pieza de arte que ya exista, sin tener que darle un tipo de puzle: `lost_*` (Lost Cave), `ss_*` (Stylescape),
## `sh_*` (arte/sh_assets/atrezo), o el nombre de una pieza de arte/piezas o de arte/meshy/piezas. Es decorado: no bloquea ni reacciona.
## `escala` es UNIFORME (regla de Pablo: los assets no se deforman). Si la pieza no existe en esta máquina (packs fuera de git), se avisa y se sigue.
## 2/12/2026: también las `fe_*` (Fantasy Environment) y `shd_*` (Stylescape HD), ver docs/INVENTARIO_PACKS_FANTASY_STYLESCAPEHD_2026-12-02.md.
const TINTE_TIERRA_RUINAS: Vector3 = Vector3(0.34, 0.42, 0.70)     ## multiplica en lineal: la tierra de Meadows es muy naranja; esto la deja parda oscura

func _ruta_escena() -> String:
	return NIVELES + nivel + ".tscn"

## ¿La hierba solo en ZONA_V? Solo en niveles editables (menos el Test 2) y en los mapas de archivo (9.5), si el export está marcado.
func _solo_zona_v() -> bool:
	return hierba_solo_en_zona_v and (_de_archivo or (_modo_nivel and nivel != "test2"))
