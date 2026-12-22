@abstract
# Maqueta (prueba_test2), capa 5 de 12: orilla, diorama, bordes blandos, lecho del rio, hielo, hierba base, ruido y materiales auxiliares (malla, triplanar, tintar).
extends "res://presentacion/maqueta/maqueta_cauce.gd"

## --- 6.16 ORILLA: transición agua → hierba ---
## En cada casilla de tierra pegada a una de agua (por sus 4 lados) se pone una franja de arena de ~0,22 casillas con el borde
## ondulado y, de vez en cuando, un par de piedrecitas: la hierba ya no pasa de golpe al bloque de agua. Todo en dos MultiMesh.
const COLOR_ARENA: Color = Color(0.86, 0.76, 0.56)

const ANCHO_ORILLA: float = 0.24         ## fracción de casilla

## 11/10 (Pablo): las franjas planas sueltas se leían como «trampolines» que sobresalen del borde del agua, por muy redondeadas que fueran.
## Apagadas: la transición la dan el suelo de arena del shader y la espuma del agua, que sí siguen la orilla. Con `true` vuelven.
const FRANJAS_ARENA: bool = false

## Franja de arena de la orilla: una «píldora» plana de 1 x 1 (el largo va en X, el grosor en Z; la escala la ensancha) con los dos
## extremos en semicírculo. El radio de los extremos (en unidades de la malla) es medio grosor medio: ANCHO_ORILLA / 2 del largo,
## así que al escalar el semicírculo sale circular. Arriba en y = 0,01 (la parte de arriba de la caja de 0,02 de antes).
func _malla_franja_redonda(segmentos: int = 12) -> ArrayMesh:
	var rx: float = clampf(ANCHO_ORILLA * 0.5, 0.05, 0.5)
	var contorno: PackedVector2Array = PackedVector2Array()
	for i in range(segmentos + 1):          # extremo +X: de -90° a +90°
		var a: float = -PI * 0.5 + PI * float(i) / float(segmentos)
		contorno.append(Vector2(0.5 - rx + rx * cos(a), 0.5 * sin(a)))
	for i in range(segmentos + 1):          # extremo -X: de 90° a 270°
		var a2: float = PI * 0.5 + PI * float(i) / float(segmentos)
		contorno.append(Vector2(-0.5 + rx + rx * cos(a2), 0.5 * sin(a2)))
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var idx := PackedInt32Array()
	vs.append(Vector3(0.0, 0.01, 0.0))
	ns.append(Vector3.UP)
	for p in contorno:
		vs.append(Vector3(p.x, 0.01, p.y))
		ns.append(Vector3.UP)
	var n: int = contorno.size()
	for i in range(n):
		idx.append(0)
		idx.append(1 + i)
		idx.append(1 + (i + 1) % n)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_INDEX] = idx
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return malla

func _construir_orillas() -> void:
	var franjas: Array[Transform3D] = []
	var piedras: Array[Transform3D] = []
	var dirs: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for y in range(_lado):
		for x in range(_mapa[y].length()):
			var c := Vector2i(x, y)
			if _es_agua(_letra(c)) or _letra(c) == "#" or _letra(c) == " " or _letra(c) == "c":
				continue          # el cauce va hundido: una franja de arena a la altura del suelo quedaría flotando
			for d in dirs:
				var v: Vector2i = d
				if not _es_agua(_letra(c + v)):
					continue
				var h: int = _hash(c.x, c.y, v.x * 3 + v.y * 5 + 11)
				var grosor: float = S * ANCHO_ORILLA * (0.8 + 0.4 * float(h % 100) / 99.0)
				var largo: float = S * (0.96 + 0.04 * float((h >> 3) % 10) / 9.0)
				# La franja está pegada al borde de la casilla que da al agua: su eje largo va a lo largo del borde.
				var centro: Vector3 = _centro_celda(c, ALTO + 0.012) + Vector3(float(v.x), 0.0, float(v.y)) * (S * 0.5 - grosor * 0.5)
				var giro: float = 0.0 if v.y != 0 else PI * 0.5
				var b := Basis(Vector3.UP, giro).scaled(Vector3(largo, 1.0, grosor))
				if FRANJAS_ARENA:
					franjas.append(Transform3D(b, centro))
				if h % 3 == 0:
					var q: Vector3 = _centro_celda(c, ALTO) + Vector3(float(v.x), 0.0, float(v.y)) * (S * 0.5 - grosor * 0.6)
					var a: Vector3 = Vector3(float(v.y), 0.0, float(v.x)) * (float((h >> 5) % 100) / 99.0 - 0.5) * S * 0.7
					var tam: float = 0.07 + 0.05 * float((h >> 9) % 10) / 9.0
					piedras.append(Transform3D(Basis(Vector3.UP, float(h % 628) / 100.0).scaled(Vector3.ONE * tam), q + a))
	if not franjas.is_empty():
		# 11/10 (Pablo): las franjas de arena eran cajas planas con las cuatro esquinas afiladas. Ahora son una «píldora» plana: lados
		# rectos y los dos extremos semicirculares (sin esquinas).
		var caja: ArrayMesh = _malla_franja_redonda()
		var m := StandardMaterial3D.new()
		m.albedo_color = COLOR_ARENA * OSCURECER_SUELO
		m.roughness = 1.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		caja.surface_set_material(0, m)
		_multimalla(caja, franjas)
	if not piedras.is_empty():
		var roca: Mesh = Formas3D.malla("piedra")
		_multimalla(roca, piedras)


## --- 14.2 · Presentación del escenario (diorama, bordes blandos, lecho del río) ---

## (a) DIORAMA. Cámara ortogonal a 60°: la profundidad de un punto del suelo crece 1,73 u por cada unidad que sube en pantalla (el suelo
## se ve de lado: sen 30° arriba por cada cos 30° de profundidad), así que media pantalla cubre ≈ 0,87 × `_tam_camara` de profundidad. La
## zona nítida y la transición se miden en esa unidad, y la distancia de referencia es la del JUGADOR a la cámara (no un valor fijo):
## si la cámara se acerca o se aleja con el zoom o el seguimiento, la nitidez sigue pegada a él.
func _montar_diorama() -> void:
	_camara_dof = CameraAttributesPractical.new()
	_camara_dof.dof_blur_far_enabled = false
	_camara_dof.dof_blur_near_enabled = false      # solo el fondo: lo de delante (el borde de abajo de la pantalla) se queda nítido
	_camara.attributes = _camara_dof
	_actualizar_diorama()

## F2: la banda de tilt-shift (TiltShift3D, capa 0: por debajo del HUD). Apagada salvo que `tilt_shift` esté marcado.
func _montar_tilt_shift() -> void:
	_tilt = TiltShift3D.new()
	_tilt.encendido = tilt_shift
	add_child(_tilt)
	Posproceso3D.montar_vineta(self)    # V1: viñeta suave (capa 0, después del tilt-shift para quedar encima; el HUD sigue por encima de todo)

## F3: una sonda de reflejos que cubre el mapa entero (la sala), horneada una vez. Si ya hay una, se quita y se crea otra (así se vuelve a hornear).
func _montar_sonda() -> void:
	for s in _sondas:
		if is_instance_valid(s):
			(s as Node).queue_free()
	_sondas.clear()
	if _sonda != null:
		_sonda.queue_free()
		_sonda = null
	if not sonda_reflejos or _lado <= 0:
		return
	if sondas_por_sala:       # agua EoW: una por sala (o bloque) con agua o hielo
		_sondas = LuzZona3D.sondas_por_cajas(self, cajas_sondas(), S)
		if not _sondas.is_empty():
			_sonda = _sondas[0]
		return
	var centro: Vector3 = _centro_celda(Vector2i(_lado / 2, _lado / 2), 3.0)
	_sonda = LuzZona3D.sonda_reflejos(self, centro, Vector3(_lado * S, 10.0, _lado * S))
	_sondas = [_sonda]

## agua EoW: las cajas (en casillas) de las sondas por sala. Las salas las ofrece el primer hijo con `salas_rects()` (los laboratorios); sin ellas, bloques de `SONDA_BLOQUE`.
## Una casilla «tiene agua» si es `~`, `b` (puente sobre agua) o `c` (cauce seco que se llena); el hielo solo existe sobre agua, así que ya está contado.
func cajas_sondas() -> Array:
	var salas: Array = []
	for h in get_children():
		if h.has_method("salas_rects"):
			salas = h.call("salas_rects")
			break
	var ancho: int = _lado
	for fila in _mapa:
		ancho = maxi(ancho, fila.length())
	return LuzZona3D.cajas_sondas(_hay_agua_sonda, ancho, _lado, salas)

func _hay_agua_sonda(c: Vector2i) -> bool:
	var l: String = _letra(c)
	return _es_agua(l) or l == "c"

## agua EoW: las sondas que hay montadas ahora (para las pruebas).
func sondas_montadas() -> Array:
	return _sondas.filter(func(s) -> bool: return is_instance_valid(s))

func _actualizar_diorama() -> void:
	if _camara_dof == null or _camara == null:
		return
	# En Compatibilidad la profundidad de campo no existe (la documentación de CameraAttributesPractical la limita a Forward+ y Mobile).
	var activo: bool = diorama and diorama_fuerza > 0.0 and RenderingServer.get_current_rendering_method() != "gl_compatibility"
	_camara_dof.dof_blur_far_enabled = activo
	if not activo:
		return
	var ref: Vector3 = _centro(_jugador) if _jugador != null else _foco
	var adelante: Vector3 = -_camara.global_transform.basis.z
	var d: float = maxf((ref - _camara.global_position).dot(adelante), 1.0)
	var media: float = 0.87 * _tam_camara
	_camara_dof.dof_blur_far_distance = d + diorama_nitidez * media
	_camara_dof.dof_blur_far_transition = 0.6 * media
	_camara_dof.dof_blur_amount = 0.12 * diorama_fuerza

## (b) BORDES BLANDOS DEL AGUA. Falda al pie del talud (hasta el lecho, que se ve a través del agua) y anillo de cantos en el labio. Solo
## junto a `~`: el puente (`b`) no lleva ni falda ni piedras (taparían el paso), el cauce seco (`c`) ya lleva sus guijarros.
func _construir_bordes_agua(mat_lado: Material) -> void:
	if not bordes_blandos:
		return
	var y_bajo: float = (ALTO_AGUA - Lanzador3D.LECHO_AGUA) if agua_fisica else ALTO_AGUA
	var bordes: Array = []
	var dirs: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for y in range(_lado):
		for x in range(_mapa[y].length()):
			var c := Vector2i(x, y)
			var l: String = _letra(c)
			if _es_agua(l) or l == "#" or l == " " or l == "c":
				continue
			for v in dirs:
				if _letra(c + (v as Vector2i)) == "~":
					bordes.append({"c": c, "v": v, "y_alto": ALTO, "y_bajo": y_bajo, "perfil": ORILLA_NATURAL.perfil_de(estilo, _tipo_suelo(c))})      # 29/11: el perfil sale del MATERIAL de la casilla de tierra
	_bordes = BordePiedras3D.new()
	_bordes.name = "BordesAgua"
	_bordes.ancho_labio = BORDE_LABIO_ANCHO
	_bordes.sobresale_labio = BORDE_LABIO_SOBRESALE
	add_child(_bordes)
	_bordes.construir(bordes, S, mat_lado, _mat_suelo if bisel_suelo else null)     # V3: el labio lleva el shader del suelo (la tapa continúa por encima de la arista)
	_orilla_natural_montada = false
	if agua_fisica and _orilla_general() and not bordes.is_empty():
		_montar_orilla_natural(bordes, mat_lado, y_bajo)
	if _contacto_tex != null and agua_fisica and not bordes.is_empty():
		_ribera_curva = MeshInstance3D.new()
		_ribera_curva.name = "RiberaCurva"
		_tramos_ribera = bordes
		_ribera_curva.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ribera_curva)
		_aplicar_forma_ribera()

var _orilla_natural_montada: bool = false

var _orilla_natural: MeshInstance3D = null

var _orilla_cantos: MultiMeshInstance3D = null

var orilla_natural_medida: Dictionary = {}      ## {bordes, tris, cantos}: para las pruebas

func _montar_orilla_natural(bordes: Array, mat_lado: Material, y_bajo: float) -> void:
	for n in [_orilla_natural, _orilla_cantos]:
		if n != null and is_instance_valid(n):
			(n as Node).queue_free()
	_orilla_natural = null
	_orilla_cantos = null
	# El talud lleva el material del LECHO del río (cantos + cáusticas, el mismo del bloque del fondo) para que la orilla baje al fondo sin cambio de color: con el costado naranja
	# de los bloques (`cuerpo.png`) se veía como una pared de tierra opaca justo bajo la línea de agua, donde el filtro turquesa aún casi no tiñe.
	var mat_talud: Material = _mat_lecho_agua if (_mat_lecho_agua != null and agua_filtro and not Engine.is_editor_hint()) else mat_lado
	var res: Dictionary = ORILLA_NATURAL.construir(bordes, S, ALTO_AGUA, _mat_suelo, mat_talud)
	if res["malla"] == null:
		return
	_orilla_natural = MeshInstance3D.new()
	_orilla_natural.name = "OrillaNatural"
	_orilla_natural.mesh = res["malla"]
	_orilla_natural.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_orilla_natural)
	var n_cantos: int = 0
	if res["cantos"] != null:
		_orilla_cantos = MultiMeshInstance3D.new()
		_orilla_cantos.name = "OrillaCantos"
		_orilla_cantos.multimesh = res["cantos"]
		_orilla_cantos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_orilla_cantos)
		n_cantos = (res["cantos"] as MultiMesh).instance_count
	# Las aristas de obra (perfil «construido»: losas, vados, canales y pozos de piedra) se quedan con el borde recto de siempre; el resto lo dibuja la orilla natural.
	var rectas: Array = bordes.filter(func(b: Dictionary) -> bool: return bool(ORILLA_NATURAL.PERFILES[String(b.get("perfil", "natural"))]["recta"]))
	if rectas.is_empty():
		_bordes.visible = false
	else:
		_bordes.construir(rectas, S, mat_lado, _mat_suelo if bisel_suelo else null)
	_orilla_natural_montada = true
	orilla_natural_medida = {"bordes": int(res["bordes"]), "tris": int(res["tris"]), "cantos": n_cantos}

func _aplicar_forma_ribera() -> void:
	if _ribera_curva == null:
		return
	if _orilla_natural_montada:
		_ribera_curva.visible = false
		if _cantos_ribera != null:
			_cantos_ribera.visible = false
		return
	if _forma_ribera_activa:
		_ribera_curva.mesh = BordePiedras3D.malla_ribera_curva(
			_tramos_ribera, S, _mat_suelo, ribera_ruido, ribera_ancho, ribera_amplitud
		)
		_actualizar_cantos_ribera()
	_ribera_curva.visible = _forma_ribera_activa
	if _cantos_ribera != null:
		_cantos_ribera.visible = _forma_ribera_activa and _ribera_con_cantos
	var labio: Node3D = _bordes.get_node_or_null("labio") as Node3D
	if labio != null:
		labio.visible = not _forma_ribera_activa

func _actualizar_cantos_ribera() -> void:
	if _cantos_ribera == null:
		_cantos_ribera = MultiMeshInstance3D.new()
		_cantos_ribera.name = "CantosRibera"
		_cantos_ribera.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_cantos_ribera)
	_cantos_ribera.multimesh = _bordes.cantos_ribera(_tramos_ribera, S, ribera_ruido, ribera_ancho, ribera_amplitud)

## Cada 0,5 s mira si cambió `Terreno3D.alturas` (lo escribe el nivel —TerraFina3D— DESPUÉS de que la maqueta se monte, y la maqueta no pinta
## las terrazas: las pinta él) y, si cambió, rehace el borde blando de los escalones. Sondeo y no señal: es dato estático sin aviso.
func _vigilar_alturas(delta: float) -> void:
	if not bordes_blandos or _mat_lado_suelo == null or CUESTAS.activo:      # 22/12: con cuestas, el corte lo dibuja ParedAltura3D
		return
	_t_alturas += delta
	if _t_alturas < 0.5:
		return
	_t_alturas = 0.0
	# 6/11 (422): el hash incluye las casillas de tierra temporal y si el TierraToy las representa (V en el lab lo cambia en caliente sin tocar `alturas`).
	var h: int = Terreno3D.alturas.hash() ^ (Terreno3D.alturas_temporales.hash() * 31) ^ (1 if VfxToyJuego.usa_toy("tierra") else 0)
	if h == _hash_alturas:
		return
	_hash_alturas = h
	var bordes: Array = []
	var dirs: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for c in Terreno3D.alturas.keys():
		var n: int = Terreno3D.altura_en(c)
		if n <= 0:
			continue
		if VfxToyJuego.oculta_terraza(c as Vector2i):
			continue          # 6/11 (422): la tierra temporal del Lanzador la representa SOLO el TierraToy (las rocas cubren la casilla); las terrazas fijas del nivel siguen igual
		for v in dirs:
			var vec: Vector2i = (c as Vector2i) + (v as Vector2i)
			if not _en_mapa(vec) or _letra(vec) == "#":
				continue          # el borde del mapa y los muros ya se ven por sí solos (igual que las terrazas de TerraFina3D)
			var nv: int = Terreno3D.altura_en(vec)
			if nv >= n:
				continue
			# V3: el color del labio es el de la tapa de la terraza (TerraFina3D.COLOR_TOPE, por la letra de la casilla alta, sin su variación por casilla).
			bordes.append({"c": c, "v": v, "y_alto": Terreno3D.alto_suelo + float(n) * Terreno3D.ALTO_NIVEL,
				"y_bajo": Terreno3D.alto_suelo + float(nv) * Terreno3D.ALTO_NIVEL,
				"color": TerraFina3D.COLOR_TOPE.get(_letra(c as Vector2i), TerraFina3D.COLOR_TOPE["."])})
	if _bordes_terraza == null:
		_bordes_terraza = BordePiedras3D.new()
		_bordes_terraza.name = "BordesTerraza"
		_bordes_terraza.ancho_labio = BORDE_LABIO_ANCHO
		_bordes_terraza.sobresale_labio = BORDE_LABIO_SOBRESALE
		add_child(_bordes_terraza)
	if _mat_labio_terraza == null:
		_mat_labio_terraza = StandardMaterial3D.new()          # como el de las terrazas (TerraFina3D._mat_vertices): color por vértice
		_mat_labio_terraza.vertex_color_use_as_albedo = true
		_mat_labio_terraza.roughness = 1.0
	# V7: con TerraFina3D.terrazas_shader_suelo el labio lleva el shader del suelo (igual que la tapa de la terraza); si no, el de vértices de antes.
	var mat_labio: Material = _mat_suelo if (TerraFina3D.terrazas_shader_suelo and _mat_suelo != null) else _mat_labio_terraza
	_bordes_terraza.construir(bordes, S, _mat_lado_suelo, mat_labio if bisel_suelo else null)

## (d) LECHO DEL RÍO. Con la simulación de agua el fondo era un bloque liso a ALTO_AGUA − LECHO_AGUA; con el agua más transparente
## (prof_rio 1,4) se ve entero, así que lleva guijarros de la paleta (piedras claras y oscuras con un toque de tierra mojada) y, cada
## tres casillas, un canto grande. Mismo mecanismo que los guijarros del cauce seco (9.7): un MultiMesh.
func _construir_lecho_rio(celdas: Array[Transform3D]) -> void:
	if not agua_fisica or celdas.is_empty():
		return
	_celdas_agua = celdas
	var filtro: bool = agua_filtro and not Engine.is_editor_hint()      # agua filtro: guijarros más pequeños, menos y desaturados; adornos si hay modelos
	var y_lecho: float = ALTO_AGUA - Lanzador3D.LECHO_AGUA
	var tfs: Array[Transform3D] = []
	var cols: Array[Color] = []
	var casillas_adorno: Array = []
	var dmax: float = 0.0
	for t in celdas:
		var c := Vector2i(int(floorf(t.origin.x / S)), int(floorf(t.origin.z / S)))
		if _letra(c) != "~":
			continue          # bajo el puente (`b`) no se ve el agua ni el lecho: ahí no se esparcen guijarros
		if filtro:
			var junto_a_tierra: bool = false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if _letra(c + (d as Vector2i)) != "~":
					junto_a_tierra = true
			casillas_adorno.append({"c": c, "centro": Vector3(t.origin.x, y_lecho, t.origin.z), "profunda": not junto_a_tierra})
		var n: int = 7 + (1 if _hash(c.x, c.y, 71) % 3 == 0 else 0)
		for k in range(n):
			var h: int = _hash(c.x, c.y, 80 + k)
			var f1: float = float(h % 1000) / 999.0
			var f2: float = float((h >> 10) % 1000) / 999.0
			var f3: float = float((h >> 20) % 1000) / 999.0
			var grande: bool = k == 7                # el canto grande de cada tercera casilla
			if filtro and not grande and float(k) / 6.0 >= LechoRio3D.GUIJARRO_DENSIDAD:
				continue                              # el filtro deja menos guijarros (se cuentan por k para que sea reproducible por casilla)
			var diam: float = lerpf(0.5, 0.75, f1) if grande else lerpf(0.14, 0.34, f1)
			if filtro:
				diam *= LechoRio3D.GUIJARRO_ESCALA
			if not grande:
				dmax = maxf(dmax, diam)
			var alto: float = diam * (0.55 if grande else 0.4)
			var pos := Vector3(t.origin.x + (f2 - 0.5) * S * 0.78, y_lecho + alto * 0.3, t.origin.z + (f3 - 0.5) * S * 0.78)
			tfs.append(Transform3D(Basis(Vector3.UP, float(h % 628) / 100.0).scaled(Vector3(diam, alto, diam * lerpf(0.75, 1.0, f2))), pos))
			var col: Color = Paleta3D.PIEDRA_OSCURA.lerp(Paleta3D.PIEDRA, f3)
			col = col.lerp(Paleta3D.TIERRA, 0.3 if f1 > 0.5 else 0.12)
			cols.append(LechoRio3D.color_guijarro(col) if filtro else col)
	var sat: float = 0.0
	for i in range(tfs.size()):
		sat += cols[i].s
	_lecho_rio_medida = {"n": tfs.size(), "diam_max": dmax, "sat": sat / maxf(float(tfs.size()), 1.0)}
	var previo: Node = get_node_or_null("lecho_rio")
	if previo != null:
		remove_child(previo)
		previo.queue_free()
	if _adornos_lecho != null and is_instance_valid(_adornos_lecho):
		remove_child(_adornos_lecho)
		_adornos_lecho.queue_free()
	_adornos_lecho = null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BordePiedras3D._malla_canto()
	mm.instance_count = tfs.size()
	for i in range(tfs.size()):
		mm.set_instance_transform(i, tfs[i])
		mm.set_instance_color(i, cols[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "lecho_rio"
	mi.multimesh = mm
	if filtro:
		mi.material_override = LechoRio3D.material_guijarro_filtro(mm.mesh.surface_get_material(0))      # los guijarros no quedan negros bajo el filtro turquesa
		mi.material_overlay = LechoRio3D.capa_causticas(Terreno3D.alto_agua)      # 27/10: la red de luz del fondo sigue sobre los guijarros
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if filtro and agua_adornos:
		# adornos agua: algas y rocas de río (ids en LechoRio3D.IDS_ALGAS / IDS_ROCAS): solo si hay modelos en arte/meshy/piezas/ o arte/suelo_meshy/; si no, null y no se pone nada.
		_adornos_lecho = LechoRio3D.construir_adornos(casillas_adorno, S, func(x: int, y: int, sal: int) -> int: return _hash(x, y, sal), Lanzador3D.LECHO_AGUA, OSCURECER_SUELO)
		if _adornos_lecho != null:
			add_child(_adornos_lecho)
			if _agua_render != null:
				_agua_render.enlazar_adornos(_adornos_lecho)       # adornos agua: las algas siguen la corriente del flow map

## agua filtro (22/10): aplica el interruptor `agua_filtro` EN VIVO (también al montar): el sombreado del agua, el material del bloque del lecho, los guijarros y los adornos.
func aplicar_agua_filtro() -> void:
	if _agua_render != null:
		_agua_render.agua_filtro = agua_filtro
	if _malla_lecho_agua != null:
		_malla_lecho_agua.surface_set_material(0, _mat_lecho_agua if (agua_filtro and not Engine.is_editor_hint()) else _mat_suelo_lecho)
	if _orilla_natural != null and is_instance_valid(_orilla_natural) and _orilla_natural.mesh.get_surface_count() > 1:
		# 29/11: el talud de la orilla natural lleva el material del lecho (con el filtro) o el del costado (sin él)
		_orilla_natural.mesh.surface_set_material(1, _mat_lecho_agua if (agua_filtro and not Engine.is_editor_hint()) else _mat_lado_suelo)
	if not _celdas_agua.is_empty():
		_construir_lecho_rio(_celdas_agua)

## --- 6.16 HIELO: capa de pulido sobre el agua helada ---
## Placa translúcida y brillante, con grietas claras, y dos cristales en una esquina (como `cristal_hielo`). Se borra con la casilla.
var _placas_hielo: Dictionary = {}

## Quita la placa de una casilla (el hielo se soltó: ya es agua otra vez). La llama `_al_cambiar_casilla` cuando la casilla deja de estar helada y el
## Lanzador al soltarse el hielo de la simulación (20 s o fuego); también se puede llamar a mano.
func quitar_placa_hielo(c: Vector2i) -> void:
	if not _placas_hielo.has(c):
		return
	var raiz: Node = _placas_hielo[c]
	_placas_hielo.erase(c)
	if is_instance_valid(raiz):
		raiz.queue_free()

func _poner_placa_hielo(c: Vector2i) -> void:
	if _placas_hielo.has(c) or not _es_agua(_letra(c)):
		return
	var raiz := Node3D.new()
	raiz.position = _centro_celda(c, ALTO_AGUA + 0.02)
	add_child(raiz)
	var placa := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(S * 0.97, 0.05, S * 0.97)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.95, 1.0, 0.6)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic = 0.0
	m.metallic_specular = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	caja.material = m
	placa.mesh = caja
	placa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(placa)
	var h: int = _hash(c.x, c.y, 77)
	for i in range(3):
		var g := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(S * (0.35 + 0.25 * float((h >> (i * 3)) % 10) / 9.0), 0.01, 0.025)
		var mg := StandardMaterial3D.new()
		mg.albedo_color = Color(1.0, 1.0, 1.0, 0.85)
		mg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.material = mg
		g.mesh = gm
		g.position = Vector3((float((h >> (i * 5)) % 100) / 99.0 - 0.5) * S * 0.4, 0.03, (float((h >> (i * 7 + 1)) % 100) / 99.0 - 0.5) * S * 0.4)
		g.rotation.y = float((h >> (i * 4)) % 314) / 100.0
		raiz.add_child(g)
	for i in range(2):
		var cr: MeshInstance3D = Formas3D.instancia("cristal", Color.WHITE, 0.3 + 0.12 * float(i))
		cr.position = Vector3(S * (0.28 - 0.1 * float(i)), 0.02, S * (0.3 - 0.06 * float(i)))
		raiz.add_child(cr)
	_placas_hielo[c] = raiz

## Hierba con volumen encima de las casillas de hierba (y su borde ondulado). Va después del decorado
## para no crecer dentro de troncos, puestos o tótems.
func _sembrar_hierba() -> void:
	_hierba = Hierba3D.new()
	_hierba.name = "Hierba"
	_hierba.brillo = OSCURECER_SUELO
	_hierba.albedos_eow = albedos_eow       # albedos
	_hierba.procedural = detalle_en_bloques  # 6/11: matojos distintos entre sí y siembra agrupada (calvas y densidad por ruido)
	_hierba.casilla = S
	if CUESTAS.activo:
		_hierba.alza = CUESTAS.alza
	add_child(_hierba)
	var matas: Callable = _mata_hierba if (hierba_en_matas and _solo_zona_v()) else Callable()     # 5/11: macizos con claros (ver _mata_hierba)
	if matas.is_valid() and detalle_en_bloques and _mat_suelo != null:
		# 6/11 (2.ª pasada): el suelo se tiñe bajo los corros y en las calvas (SUELO_CORROS), para que el corro se lea aunque la hierba sea baja
		_mat_suelo.set_shader_parameter("corros", ImageTexture.create_from_image(_textura_corros()))
		_mat_suelo.set_shader_parameter("fuerza_corro", float(SUELO_CORROS["fuerza"]))
		_mat_suelo.set_shader_parameter("tinte_corro", SUELO_CORROS["tinte_corro"])
		_mat_suelo.set_shader_parameter("tinte_calva", SUELO_CORROS["tinte_calva"])
	_hierba.sembrar(Rect2(0.0, 0.0, float(_lado) * S, float(_lado) * S), ALTO, _peso_hierba, not hierba_completa, _alto_hierba, matas)
	_hierba.set_estado(Mundo3D.textura_estados(), _tex_pisado, S, float(_lado))     # después de sembrar: es ahí donde se crean los materiales
	if _contacto_tex != null:
		_hierba.poner_contacto_suelo(_contacto_tex, _contacto_activo)
		_hierba.poner_manta_bosque(_tex_manta_bosque, _materiales_integrados)
	if not hierba_completa and _jugador != null:
		_hierba.actualizar(_jugador.position, true)     # lo que se ve al empezar, de golpe; el resto al andar

## Campo de ruido para deformar los bordes (RG), mezclar dos muestras de textura (B) y variar el tono (A).
## Ruido de valor hecho aquí (no en el shader) para que CPU y GPU vean exactamente lo mismo.
## 13/11 (viajes entre niveles): era ~2,4 s de cada montaje (416 × 416 píxeles × 7 ruidos × 4 hashes en GDScript). Ahora los valores al azar de la rejilla
## se calculan UNA vez por ruido (`_rejilla_azar`) y el campo hecho se guarda por tamaño (solo depende de `_lado`): volver a un mapa ya visto no cuesta nada.
## El resultado es el mismo bit a bit que el de `_vruido` (mismas cuentas, en el mismo orden).
static var _campos_hechos: Dictionary = {}

func _campo_ruido(n: int) -> Image:
	var clave := Vector2i(n, _lado)
	if _campos_hechos.has(clave):
		return _campos_hechos[clave]
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var celdas: float = float(_lado)
	var escalas: Array = [1.7, 4.3, 1.7, 4.3, 0.6, 0.35, 1.1]
	var tablas: Array = []
	var anchos: PackedInt32Array = PackedInt32Array()
	for sal in range(escalas.size()):
		var w: int = ceili(celdas * float(escalas[sal])) + 2
		anchos.append(w)
		tablas.append(_rejilla_azar(w, sal))
	for y in range(n):
		for x in range(n):
			var c := Vector2(float(x) + 0.5, float(y) + 0.5) / float(n) * celdas
			var r: float = _vruido_t(c * 1.7, tablas[0], anchos[0]) * 0.67 + _vruido_t(c * 4.3, tablas[1], anchos[1]) * 0.33
			var g: float = _vruido_t(c * 1.7, tablas[2], anchos[2]) * 0.67 + _vruido_t(c * 4.3, tablas[3], anchos[3]) * 0.33
			var b: float = _vruido_t(c * 0.6, tablas[4], anchos[4])
			var a: float = _vruido_t(c * 0.35, tablas[5], anchos[5]) * 0.7 + _vruido_t(c * 1.1, tablas[6], anchos[6]) * 0.3
			img.set_pixel(x, y, Color(r, g, b, a))
	_campos_hechos[clave] = img
	return img

## Los `_azar` de la rejilla de un ruido (casillas 0..w-1 en x e y), en una tabla.
func _rejilla_azar(w: int, sal: int) -> PackedFloat64Array:
	var t := PackedFloat64Array()
	t.resize(w * w)
	for iy in range(w):
		for ix in range(w):
			t[iy * w + ix] = _azar(Vector2i(ix, iy), sal)
	return t

## `_vruido` leyendo la rejilla de la tabla (p siempre positivo y dentro de la tabla).
func _vruido_t(p: Vector2, t: PackedFloat64Array, w: int) -> float:
	var ix: int = floori(p.x)
	var iy: int = floori(p.y)
	var f: Vector2 = p - Vector2(ix, iy)
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var k: int = iy * w + ix
	return lerpf(lerpf(t[k], t[k + 1], f.x), lerpf(t[k + w], t[k + w + 1], f.x), f.y)

## Ruido de valor: interpola números al azar puestos en una rejilla.
func _vruido(p: Vector2, sal: int) -> float:
	var i := Vector2i(floori(p.x), floori(p.y))
	var f: Vector2 = p - Vector2(i)
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var a: float = _azar(i, sal)
	var b: float = _azar(i + Vector2i(1, 0), sal)
	var c: float = _azar(i + Vector2i(0, 1), sal)
	var d: float = _azar(i + Vector2i(1, 1), sal)
	return lerpf(lerpf(a, b, f.x), lerpf(c, d, f.x), f.y)

func _azar(i: Vector2i, sal: int) -> float:
	return float(_hash(i.x, i.y, sal + 40) % 10007) / 10006.0

## Lectura bilineal de una imagen como la hace la GPU (centros de texel), con o sin repetición.
func _bilineal(img: Image, uv: Vector2, repetir: bool) -> Color:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var p := Vector2(uv.x * float(w) - 0.5, uv.y * float(h) - 0.5)
	var i := Vector2i(floori(p.x), floori(p.y))
	var f: Vector2 = p - Vector2(i)
	var res := Color(0, 0, 0, 0)
	for k in range(4):
		var o := Vector2i(k % 2, floori(float(k) / 2.0))
		var q: Vector2i = i + o
		if repetir:
			q = Vector2i(posmod(q.x, w), posmod(q.y, h))
		else:
			q = Vector2i(clampi(q.x, 0, w - 1), clampi(q.y, 0, h - 1))
		var peso: float = (f.x if o.x == 1 else 1.0 - f.x) * (f.y if o.y == 1 else 1.0 - f.y)
		res += img.get_pixelv(q) * peso
	return res

## Cuánta hierba hay en un punto del mundo (0..1): lo mismo que pinta el shader del suelo.
## Nada en el agua ni dentro de casillas ocupadas por decorado (salvo los muros de árboles).
func _peso_hierba(x: float, z: float) -> float:
	var celda := Vector2i(floori(x / S), floori(z / S))
	var l: String = _letra(celda)
	if _es_agua(l) or (_bloqueadas.has(celda) and l != "#") or _sin_hierba.has(celda) or _rc_enlosada.has(celda) or _interior():
		return 0.0          # (2/12: en las ruinas de interior no crece hierba)
	var c := Vector2(x, z) / S
	var r: Color = _bilineal(_img_campo, c / float(_lado), true)
	var uvm: Vector2 = (c + Vector2(r.r - 0.5, r.g - 0.5) * 2.0 * 0.45) / float(_lado)
	var e: float = 0.16
	if _img_zona_v != null:
		# Solo ZONA_V: el mismo borde ondulado de siempre, pero el mapa solo tiene esas casillas.
		var zona_v: float = _bilineal(_img_zona_v, uvm, false).r
		if hierba_deshilachada > 0.0:
			zona_v += (_vruido(Vector2(x, z) / S * 2.6, 71) - 0.5) * hierba_deshilachada
		var wz: float = smoothstep(0.5 - e, 0.5 + e, zona_v)
		if wz < 0.02 and detalle_en_bloques and l == ".":
			# 6/11: el suelo llano lleva CORROS de hierba tupida y, entre ellos, matojos ralos y bajos (solo aspecto: `_es_hierba` no los cuenta, no arden)
			var m: float = _mata_hierba(x, z)
			if m >= float(HIERBA_RALA["corro_min"]):
				return float(HIERBA_RALA["peso_corro"])
			if m >= float(HIERBA_RALA["mata_min"]):
				return float(HIERBA_RALA["peso_rala"])
		return wz
	var w0: Color = _bilineal(_img_mapa, uvm, false)
	var wr: float = smoothstep(0.5 - e, 0.5 + e, w0.r)
	var tot: float = wr + smoothstep(0.5 - e, 0.5 + e, w0.g) + smoothstep(0.5 - e, 0.5 + e, w0.b) \
		+ smoothstep(0.5 - e, 0.5 + e, w0.a)
	if tot < 0.05:
		return w0.r
	return wr / tot

## 9.6: la hierba corta decorativa (`,`) sale a algo más de la mitad de alto que la de las zonas V. No arde: `_es_hierba` solo
## cuenta las `v`, así que el fuego no prende ni se propaga en ella.
const ALTO_HIERBA_CORTA: float = 0.55

func _alto_hierba(x: float, z: float) -> float:
	var l: String = _letra(Vector2i(floori(x / S), floori(z / S)))
	if l == ".":
		# 6/11: en el suelo llano, los corros van altos y la hierba rala de entre medias, baja (HIERBA_RALA)
		return float(HIERBA_RALA["alto_corro"]) if _mata_hierba(x, z) >= float(HIERBA_RALA["corro_min"]) else float(HIERBA_RALA["alto_rala"])
	return ALTO_HIERBA_CORTA if l == "," else 1.0

## 6/11 (Pablo: «quitar la planicie», y en la 2.ª pasada «más contraste»): en los niveles de zonas el suelo `.` no llevaba hierba 3D y la llanura del Bosque se veía plana.
## Ahora, donde el campo de matas pasa de `corro_min`, sale un CORRO tupido y alto (peso_corro; Hierba3D lo sube además ×mata_alto_centro), y entre `mata_min` y
## `corro_min`, matojos RALOS y bajos (peso_rala, alto_rala). Por debajo, nada. Solo aspecto: `_es_hierba` sigue sin contarlos (no arden).
const HIERBA_RALA: Dictionary = {"peso_rala": 0.05, "mata_min": 0.35, "alto_rala": 0.35, "corro_min": 0.7, "peso_corro": 0.85, "alto_corro": 0.85}


## --- 5/11 (Pablo, playtest del Bosque 02): la hierba en MATAS y, en los claros, adornos pequeños ---

## 7/12 (MS-317, revisión del vídeo, punto 7): DESHILACHADO del borde de la hierba alta (casillas `v`). Con la cámara en perspectiva se ven las rectas y las
## esquinas de las casillas. >0 = el umbral del borde se mueve con un ruido fino (matas que se adelantan, huecos, alturas distintas por el «borde» de Hierba3D).
## Solo aspecto: qué casilla es hierba para el juego (`_es_hierba`, arder, esconderse) no cambia. 0 = como siempre (de serie).
var hierba_deshilachada: float = 0.0

const TAM_MATA: float = 3.2             ## tamaño de las manchas grandes, en casillas (el ruido de baja frecuencia: una mancha ≈ una vez y media esto)

const TAM_MATA_FINA: float = 1.35       ## el segundo ruido, más fino, que rompe el contorno para que no sean óvalos limpios

const PESO_MATA_FINA: float = 0.30      ## cuánto pesa el fino en la mezcla (el resto es el grande)

const UMBRAL_MATA: float = 0.53         ## valor del ruido a partir del cual hay hierba: más alto = menos matas y más claros

const SUAVE_MATA_ABAJO: float = 0.06    ## la mancha se apaga (de 1 a 0) entre UMBRAL - esto y UMBRAL + SUAVE_MATA_ARRIBA: el borde no es un corte seco

const SUAVE_MATA_ARRIBA: float = 0.12

## Cuánta «mata» hay en un punto del mundo (0 = claro, 1 = corazón de una mancha). Usa `_vruido` (el mismo ruido de valor que el suelo, hecho en CPU).
## Solo depende de (x, z), así que la hierba sale igual cada vez.
func _mata_hierba(x: float, z: float) -> float:
	if not _germinadas.is_empty() and _germinadas.has(Vector2i(floori(x / S), floori(z / S))):
		return 1.0          # 6/11: lo que la naturaleza germinó es una mata entera (si cayera en un claro no se vería brotar nada)
	if _rejilla_mata.is_empty():
		_preparar_rejilla_mata()
	# bilineal sobre la rejilla del ruido (4 lecturas en vez de 8 hashes por punto: la siembra pide este valor miles de veces por bloque)
	var fx: float = clampf(x / S * RES_MATA, 0.0, float(_lado_mata - 2) - 0.001)
	var fz: float = clampf(z / S * RES_MATA, 0.0, float(_lado_mata - 2) - 0.001)
	var ix: int = int(fx)
	var iz: int = int(fz)
	var tx: float = fx - float(ix)
	var tz: float = fz - float(iz)
	var k: int = iz * _lado_mata + ix
	var n: float = lerpf(lerpf(_rejilla_mata[k], _rejilla_mata[k + 1], tx), lerpf(_rejilla_mata[k + _lado_mata], _rejilla_mata[k + _lado_mata + 1], tx), tz)
	return smoothstep(UMBRAL_MATA - SUAVE_MATA_ABAJO, UMBRAL_MATA + SUAVE_MATA_ARRIBA, n)

## 6/11 (2.ª pasada): el tono del suelo bajo los corros (verde oscuro) y en las calvas (tierra clara). `fuerza` 0 = sin tinte. Lo lee el shader del suelo (`corros`).
const SUELO_CORROS: Dictionary = {"fuerza": 1.0, "tinte_corro": Vector3(0.66, 0.82, 0.58), "tinte_calva": Vector3(1.08, 0.98, 0.82), "corro_desde": 0.35, "corro_hasta": 0.8}

## Imagen RG (lado × RES_MATA): R = cuánto corro hay (el campo de matas, de `corro_desde` a `corro_hasta`), G = 1 en las casillas calvas de la hierba (`Hierba3D.es_calva`).
func _textura_corros() -> Image:
	var n: int = _lado * RES_MATA
	var img := Image.create_empty(n, n, false, Image.FORMAT_RG8)
	var sem: int = _hierba.semilla if _hierba != null else 7
	for y in range(n):
		for x in range(n):
			var px: float = (float(x) + 0.5) / float(RES_MATA) * S
			var pz: float = (float(y) + 0.5) / float(RES_MATA) * S
			var c := Vector2i(x / RES_MATA, y / RES_MATA)
			var l: String = _letra(c)
			var corro: float = 0.0
			var calva: float = 0.0
			if l == "." or l == "," or l == "v":
				corro = smoothstep(float(SUELO_CORROS["corro_desde"]), float(SUELO_CORROS["corro_hasta"]), _mata_hierba(px, pz))
				if (l == "," or l == "v") and Hierba3D.es_calva(c, sem):
					calva = 1.0
					corro = 0.0
			img.set_pixel(x, y, Color(corro, calva, 0.0, 1.0))
	return img

const RES_MATA: int = 4                 ## muestras del ruido de las matas por casilla (la mancha más fina mide 1,35 casillas: de sobra)

var _rejilla_mata: PackedFloat32Array = PackedFloat32Array()

var _lado_mata: int = 0

func _preparar_rejilla_mata() -> void:
	_lado_mata = _lado * RES_MATA + 2
	_rejilla_mata.resize(_lado_mata * _lado_mata)
	for j in range(_lado_mata):
		for i in range(_lado_mata):
			var c := Vector2(float(i), float(j)) / float(RES_MATA)
			_rejilla_mata[j * _lado_mata + i] = _vruido(c / TAM_MATA, 11) * (1.0 - PESO_MATA_FINA) + _vruido(c / TAM_MATA_FINA, 12) * PESO_MATA_FINA

func _centro(p: Pj3D) -> Vector3:
	return p.position + Vector3(0.0, 0.85 * p.scale.y, 0.0)
