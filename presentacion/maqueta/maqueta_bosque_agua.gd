# Maqueta (prueba_test2), capa 12 de 12: API del Bosque (runas de puerta, llenar cauce, agua electrificada, agua fisica, canal, ondas, vitrina VFX).
extends "res://presentacion/maqueta/maqueta_camara.gd"

## Enciende (o apaga) la runa `elemento` ("fuego" | "agua" | "rayo") de la puerta: color pleno por encima de 1 (en Forward+
## el bloom la hace brillar), destello del elemento y una luz pequeña que se queda. Con las tres, la puerta es del Juego.
func encender_runa(elemento: String, si: bool = true) -> void:
	if not _runas_puerta.has(elemento):
		return
	var m: StandardMaterial3D = (_runas_puerta[elemento] as Array)[0]
	var p: Vector3 = (_runas_puerta[elemento] as Array)[1]
	var destino: Color = Color(1.6, 1.6, 1.6, 1.0) if si else Color(0.22, 0.21, 0.24, 0.9)
	create_tween().tween_property(m, "albedo_color", destino, 0.6).set_trans(Tween.TRANS_SINE)
	if si:
		_fx.chispazo(p, elemento)
		_luz(p + Vector3(0.0, 0.0, 0.3), COLOR_ELEMENTO.get(elemento, Color.WHITE), 0.8, 2.5)

## El surtidor ha echado agua: las casillas del cauce (todas si `celdas` va vacío, en orden de arriba abajo) se llenan una
## tras otra: el agua sube desde el lecho, salpica y la casilla pasa a ser agua (`~`: bloquea y conduce como el río).
## Los guijarros se hunden bajo el agua.
## 22/10 (cauce hondo): el agua SUBE desde el fondo real del foso (`Terreno3D.fondo_cauce`), no desde 0,1 u bajo el suelo.
##   · Con agua física (`agua_fisica` y simulación) el agua la dibuja AguaRender3D desde la simulación; el bloque opaco `_agua_cauce` NO se enseña (con él puesto a la vez salían los «bloques
##     blancos»: el surtidor de Bosque3D llama aquí por cada casilla que pasa a «~» y el bloque de `_mat_agua` tapaba el agua de verdad dentro del pozo). Si la casilla aún no está abierta a la
##     simulación (llamada directa: la vitrina, una prueba), se abre y se llena subiendo el nivel desde el fondo hasta `ALTO_AGUA`; la letra pasa a «~» cuando ya es agua (como hace el surtidor),
##     no antes: así quien esté dentro sigue pisando el fondo hasta que el agua le llega.
##   · Sin agua física: el bloque de agua sube desde el fondo.
func llenar_cauce(celdas: Array = []) -> void:
	var lista: Array = celdas if not celdas.is_empty() else _agua_cauce.keys()
	var k: int = 0
	var fisica: bool = agua_fisica and Terreno3D.agua_sim != null and not Engine.is_editor_hint()
	var hondo: bool = Terreno3D.cauce_hondo
	for v in lista:
		var c: Vector2i = v
		if not _agua_cauce.has(c) or (_agua_cauce[c] as MeshInstance3D).visible:
			continue
		var mi: MeshInstance3D = _agua_cauce[c]
		if fisica:
			if mi.has_meta("llenando"):
				continue
			mi.set_meta("llenando", true)
			var sim: AguaSim3D = Terreno3D.agua_sim
			var ya_abierta: bool = Terreno3D.cauces_abiertos.has(c)
			if not ya_abierta:
				Terreno3D.cauces_abiertos[c] = true
				sim.solidificar_casilla(c, false)
			var tw_f := create_tween()
			tw_f.tween_interval(0.35 * float(k))
			if not ya_abierta:
				tw_f.tween_method(_subir_agua_cauce.bind(c), ALTO_AGUA - Terreno3D.LECHO_AGUA, ALTO_AGUA, 0.9).set_trans(Tween.TRANS_SINE)
			tw_f.tween_callback(_cauce_a_agua.bind(c))
			k += 1
			continue
		mi.visible = true
		mi.position.y = (Terreno3D.fondo_cauce() + 0.02 if hondo else ALTO_CAUCE) - ALTO_AGUA - (0.0 if hondo else 0.02)          # empieza justo bajo el lecho (cauce hondo: sobre el fondo del foso)
		var tw := mi.create_tween()
		tw.tween_interval(0.35 * float(k))                       # el agua baja hacia el río, no aparece de golpe
		tw.tween_property(mi, "position:y", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(_fx.salpicadura.bind(_centro_celda(c, ALTO_AGUA), 0.7))
		Terreno3D.poner_letra(c, "~")      # 13/10 (M5): ídem
		_bloqueadas[c] = true
		k += 1
	if k > 0 and _guijarros != null and not hondo:
		_guijarros.create_tween().tween_property(_guijarros, "position:y", -0.16, 0.9 + 0.35 * float(k))

## llenar_cauce con agua física: sube el nivel de la casilla en la simulación (y = superficie).
func _subir_agua_cauce(y: float, c: Vector2i) -> void:
	if Terreno3D.agua_sim != null:
		Terreno3D.agua_sim.llenar_casilla(c, y)

## llenar_cauce con agua física: el agua ya llegó. La casilla pasa a «~» (bloquea y conduce como el río) y salpica.
func _cauce_a_agua(c: Vector2i) -> void:
	Terreno3D.poner_letra(c, "~")      # 13/10 (M5): ídem
	_bloqueadas[c] = true
	_fx.salpicadura(_centro_celda(c, ALTO_AGUA), 0.7)

## Nombre que pidió el Juego (diario 10/10 03:00, punto 4): dibuja el agua de las casillas `c` que acaban de pasar a `~`.
## Si el Juego ya cambió la letra y el bloqueo (Surtidor3D), esto solo pone el agua y las salpicaduras.
func poner_agua(celdas: Array) -> void:
	llenar_cauce(celdas)

## Agua electrificada (9.10): en cada casilla, chispas eléctricas que corren a ras del agua, una luz amarilla que parpadea
## cada tres casillas y, cada 0,3 s, un chispazo en una casilla al azar. `activo = false` lo quita de esas casillas.
func electrificar_agua(celdas: Array, activo: bool = true) -> void:
	var n: int = 0
	for v in celdas:
		var c: Vector2i = v
		# 13/10 (M2): el HECHO «electrificada» es del mundo; las chispas (abajo) son solo dibujo y se quedan aquí.
		if Terreno3D.estados != null:
			Terreno3D.estados.poner(c, EstadosSuelo3D.ELECTRIFICADA, activo, 1.0, 0.0)     # C2 (3/11): lo mantiene quien llama (el canal del Bosque 1 queda electrificado hasta que se apague): sin la caducidad de 2 s
		if not activo:
			if _chispas_agua.has(c):
				(_chispas_agua[c] as Node3D).queue_free()
				_chispas_agua.erase(c)
			continue
		if _chispas_agua.has(c):
			continue
		# 13/10 (Pablo): chispas SUTILES y azules (las del hechizo de rayo, Vfx3D.chispas_agua), sobre el agua de verdad:
		# en el canal, sobre la tira de agua de cada mitad (su altura y el sitio del marcador); en el río, sobre la casilla.
		var raiz := Node3D.new()
		_efectos.add_child(raiz)
		var punto: Vector3 = _centro_celda(c, ALTO_AGUA + 0.06)
		var k: int = _canal_orden.find(c) if _canal != null else -1
		if k >= 0:
			# 11/10 (Pablo): centellas por TODA el agua, no 3 sueltas en el centro de la tira. Cada tira (y el relleno de la cámara)
			# lleva chispas según su superficie (CHISPAS_AGUA_M2) y salen por todo su ancho.
			var tiras: Array = []
			for m in _canal.mitades(k):
				tiras.append([m[0], m[1], _canal.ancho_agua])
			tiras.append_array(_canal.rellenos(k))
			for m in tiras:
				var pv: Node3D = m[0]
				var largo: float = float(m[1])
				var ancho: float = float(m[2])
				var gp: GPUParticles3D = _fx.chispas_agua(maxi(3, ceili(largo * ancho * CHISPAS_AGUA_M2)))
				var pm: ParticleProcessMaterial = gp.process_material as ParticleProcessMaterial
				pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
				pm.emission_box_extents = Vector3(ancho * 0.48, 0.01, largo * 0.5)
				Vfx3D.atenuar(gp, BRILLO_CHISPAS_CANAL)          # más vivas que las de un hechizo sobre el agua (se tienen que ver)
				pm.scale_min *= TAM_CHISPAS_CANAL
				pm.scale_max *= TAM_CHISPAS_CANAL
				raiz.add_child(gp)
				var t: Transform3D = pv.global_transform.orthonormalized()
				gp.global_transform = Transform3D(t.basis, t * Vector3(0.0, 0.02, largo * 0.5))
			punto = _canal_centro(c) + Vector3(0.0, _canal.alto_agua + 0.03, 0.0)
		else:
			raiz.position = punto
			var gp2: GPUParticles3D = _fx.chispas_agua(5)
			var pm2: ParticleProcessMaterial = gp2.process_material as ParticleProcessMaterial
			pm2.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pm2.emission_box_extents = Vector3(S * 0.45, 0.02, S * 0.45)
			raiz.add_child(gp2)
			gp2.global_position = punto
		raiz.set_meta("punto", punto)
		if n % 3 == 0:
			var l := OmniLight3D.new()
			l.light_color = Vfx3D.COLOR_CHISPA_AGUA
			l.omni_range = 2.5
			l.shadow_enabled = false
			raiz.add_child(l)
			l.global_position = punto + Vector3(0.0, 0.4, 0.0)
			var tw := l.create_tween().set_loops()
			for e in [1.2, 0.3, 0.9, 0.15, 1.4, 0.5]:
				tw.tween_property(l, "light_energy", float(e) * LUZ_AGUA_ELECTRICA, 0.06)
				tw.tween_interval(0.04 + 0.08 * float(e))
		_chispas_agua[c] = raiz
		n += 1
	if _t_rayo_agua == null:
		_t_rayo_agua = Timer.new()
		_t_rayo_agua.wait_time = 0.45         # 11/10: más seguidos para que se vea la corriente (13/10 era 0,9; antes 0,3)
		add_child(_t_rayo_agua)
		_t_rayo_agua.timeout.connect(_chispazo_agua)
	if _chispas_agua.is_empty():
		_t_rayo_agua.stop()
	elif _t_rayo_agua.is_stopped():
		_t_rayo_agua.start()

func _chispazo_agua() -> void:
	if _chispas_agua.is_empty():
		return
	var cs: Array = _chispas_agua.keys()
	var c: Vector2i = cs[randi() % cs.size()]
	var p: Vector3 = (_chispas_agua[c] as Node3D).get_meta("punto", _centro_celda(c, ALTO_AGUA + 0.1))
	var r: float = 0.25 if _canal_orden.has(c) else 0.8          # en el canal, sobre la tira de agua
	_fx.chispazo_suave(p + Vector3(randf_range(-r, r), 0.0, randf_range(-r, r)))

## 13/10: energía de la luz azul del agua electrificada (1 = la de antes, amarilla y fuerte).
const LUZ_AGUA_ELECTRICA: float = 0.35

## 11/10: chispas por metro cuadrado de agua electrificada en el canal (una tira de 1 × 0,6 lleva ~10). Más = más centellas.
const CHISPAS_AGUA_M2: float = 16.0

## 11/10: brillo (multiplica el de Vfx3D.chispas_agua, que ya viene a 0,55) y tamaño de las chispas del canal electrificado.
const BRILLO_CHISPAS_CANAL: float = 3.0

const TAM_CHISPAS_CANAL: float = 3.0

func _ajustar_filo_ribera() -> void:
	if _contacto_tex != null and _agua_render != null:
		_agua_render.ajustar("filo_ribera", 0.42 if _ribera_activa else 1.0)
	_rizado_agua_pack()

## 2/12/2026 (Pablo: «mira el agua: es un papel pintado»): RIZADO FINO del agua con el mapa de normales de agua del pack Lost Cave (`T_Water_01_N`), solo en
## el estilo «ruinas» (ver `normal_detalle` en agua_render_3d.gd). El mapa está en la carpeta fuente del pack (fuera de git y sin importar): se lee del
## disco una vez; si no está, el agua queda como siempre. `fuerza` = cuánto inclina la normal · `tam` = u por repetición · `luz` = claroscuro en el color.
const NORMAL_AGUA_PACK: String = "res://arte/lostcave/_fuente/texturas/T_Water_01_N.png"

const RIZADO_AGUA: Dictionary = {"fuerza": 0.35, "tam": 2.6, "luz": 0.35}

## 7/12 (MS-188): `_fuente` no entra en una build. Primero la copia importada que deja tools\preparar_lostcave.cmd (generar_piezas_lostcave.gd); si esta máquina
## no la tiene, la de la carpeta fuente, como antes.
const RIZADO_AGUA_IMPORTADO: String = "res://arte/lostcave/texturas/agua_rizado.png"

static var _tex_rizado_agua: Texture2D = null

func _rizado_agua_pack() -> void:
	if estilo != "ruinas" or _agua_render == null:
		return
	if _tex_rizado_agua == null and ResourceLoader.exists(RIZADO_AGUA_IMPORTADO):
		_tex_rizado_agua = load(RIZADO_AGUA_IMPORTADO) as Texture2D
	if _tex_rizado_agua == null:
		var ruta: String = ProjectSettings.globalize_path(NORMAL_AGUA_PACK)
		if not FileAccess.file_exists(ruta):
			return
		var im := Image.load_from_file(ruta)
		if im == null or im.is_empty():
			return
		if im.get_width() > 1024:
			im.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
		im.generate_mipmaps(true)
		_tex_rizado_agua = ImageTexture.create_from_image(im)
	_agua_render.ajustar("normal_detalle", _tex_rizado_agua)
	_agua_render.ajustar("normal_detalle_fuerza", float(RIZADO_AGUA["fuerza"]))
	_agua_render.ajustar("normal_detalle_tam", float(RIZADO_AGUA["tam"]))
	_agua_render.ajustar("normal_detalle_luz", float(RIZADO_AGUA["luz"]))

## 12/10 (Fase 11.7) · Agua física: AguaRender3D dibuja la simulación del Lanzador. Si la simulación aún no existe (el Lanzador la crea
## al cargar el nivel, 11.3), el dibujo se enlaza solo en cuanto aparece. En el editor (VistaSuelo) no se monta: sigue el agua pintada.
func _montar_agua_fisica() -> void:
	if not agua_fisica or Engine.is_editor_hint():
		return
	_agua_render = preload("res://presentacion/elementos/base_elementos.gd").crear_agua()
	_agua_render.name = "AguaFisica"
	# 13/10: la simulación de agua se lee de Terreno3D (capa mundo/), ya no por reflexión sobre el Lanzador (ARQUITECTURA_MODULAR §5.2).
	_agua_render.proveedor = func() -> Variant: return Terreno3D.agua_sim
	_agua_render.proveedor_topes = _topes_agua_canal        # 13.9 (c): el agua del canal no sobresale de la piedra
	if agua_corre:
		_agua_render.proveedor_flujo = _flujo_rio           # 15/10 (diario 95): el río corre hacia su salida (si no, se lee como un lago)
	_agua_render.caida_detectada.connect(_onda_de_caida)    # y donde el agua CAE se levantan anillos en la base
	_agua_render.agua_refraccion = agua_refraccion          # agua EoW: refracción y tercera escala de olas (interruptores de la maqueta)
	_agua_render.olas_tercera_escala = agua_olas_tercera
	_agua_render.agua_filtro = agua_filtro                 # agua filtro (22/10): el agua como filtro turquesa sobre el lecho real
	_agua_render.estilo_pantano = estilo == "pantano"      # 8/11: agua turbia verde parda (AguaRender3D.PANTANO)
	# 3/12: acabado C del agua (AguaRender3D.ACABADO_C). En el pantano no: su agua es turbia y el lecho turquesa de C no casa. Sin sol (cueva, interiores) sin chispas.
	_agua_render.acabado_c = AguaRender3D.ACABADO_C and estilo != "pantano"
	_agua_render.ajustar("c_hay_sol", 0.0 if (estilo == "cueva" or _interior()) else 1.0)
	if _mat_lecho_agua != null:
		_agua_render.enlazar_lecho(_mat_lecho_agua)         # el lecho lee la profundidad del agua para sus cáusticas
	if _adornos_lecho != null:
		_agua_render.enlazar_adornos(_adornos_lecho)        # adornos agua: las algas siguen la corriente
	# 29/11 · PROFUNDIDAD GENERAL: la intensidad sale del TIPO de agua (foso/cuenca = 1, río o charca = suave); sin `if estilo`. Ver `OrillaNatural3D.INTENSIDAD_PROFUNDIDAD`.
	if _orilla_general() and ORILLA_NATURAL.hondo_activo:
		var extra: Dictionary = {}
		for yy in range(_lado):
			for xx in range(String(_mapa[yy]).length()):
				if _letra(Vector2i(xx, yy)) == "~":
					extra[Vector2i(xx, yy)] = float(ORILLA_NATURAL.INTENSIDAD_PROFUNDIDAD["rio"])
		_agua_render.intensidad_extra = extra
		_ajustar_agua_hondo()
	add_child(_agua_render)
	_ajustar_filo_ribera()
	if _contacto_tex != null:
		_agua_render.ajustar("electricidad_mapa", _tex_estado_extra)
		_agua_render.ajustar("electricidad_extension", float(_lado) * S)
		_agua_render.ajustar("electricidad_activa", _descarga_integrada)
	# 11.10: el suelo lee la textura de mojado de la simulación unas 8 veces por segundo (si la simulación la ofrece: 11.4).
	var reloj := Timer.new()
	reloj.wait_time = 0.125
	reloj.autostart = true
	reloj.timeout.connect(_actualizar_suelo_mojado)
	add_child(reloj)

## 20/10 (entrada 204, W1 del PLAN_TRES_FRENTES): F10 alterna el dibujo del agua entre AguaRender3D (el de siempre) y la capa nueva AguaCapa3D (superficie ×4
## que sigue a la simulación, ver `agua_capa_3d.gd`) SOBRE EL MAPA REAL, para compararlas con la misma simulación. Es una prueba: la capa ya tiene hielo, ondas,
## cascada y orilla con ruido (W2, entrada 208), pero NO paredes ni topes del canal: en un canal de piedra el agua puede sobresalir. El sitio donde verla entera es
## `laboratorios/LabAguaCapa3D.tscn` (entrada 209). Al encenderla se imprime lo
## que cuesta (GPU y lectura); al apagarla se para la capa y vuelve el dibujo de siempre.
var _capa_agua: AguaCapa3D = null

func _alternar_capa_agua() -> void:
	if _agua_render == null or Terreno3D.agua_sim == null:
		print("Capa de agua (F10): este mapa no tiene agua física (agua_fisica = false o aún sin simulación)")
		return
	if _capa_agua == null:
		_capa_agua = AguaCapa3D.new()
		_capa_agua.name = "AguaCapa"
		add_child(_capa_agua)
		_capa_agua.process_mode = Node.PROCESS_MODE_DISABLED
		_capa_agua.visible = false
	var encender: bool = not _capa_agua.visible
	if encender:
		if _capa_agua.sim != Terreno3D.agua_sim:
			_capa_agua.enlazar(Terreno3D.agua_sim)             # la primera vez, o si el nivel se ha recargado con otra simulación
	_capa_agua.visible = encender
	_capa_agua.process_mode = Node.PROCESS_MODE_INHERIT if encender else Node.PROCESS_MODE_DISABLED
	_agua_render.visible = not encender
	if encender:
		var d: Vector2i = _capa_agua.dimension_fina()
		print("Capa de agua (F10): ENCENDIDA · %d × %d texels · F10 vuelve al dibujo de siempre" % [d.x, d.y])
		get_tree().create_timer(3.0).timeout.connect(_informar_capa_agua)
	else:
		print("Capa de agua (F10): apagada (dibujo de siempre)")

func _informar_capa_agua() -> void:
	if _capa_agua != null and _capa_agua.visible:
		print("Capa de agua: GPU %.3f ms por pasada · lectura de la simulación %.3f ms (a %.0f Hz)" % [_capa_agua.milisegundos_gpu(), _capa_agua.milisegundos_lectura(), _capa_agua.hz_lectura])

## 12/10 (Fase 11.18, Pipeline) · Chorros y salpicaduras de gotas (AguaMetaballs3D) para el Juego y la tinaja. Solo con agua física; sin ella
## devuelven null y quien llama sigue con su dibujo de siempre. El nodo se crea la primera vez que se pide (necesita la cámara, que se monta
## después que el agua) y se queda como `_gotas_agua`.
var _gotas_agua: AguaMetaballs3D = null

func _asegurar_gotas_agua() -> AguaMetaballs3D:
	if not agua_fisica or Engine.is_editor_hint() or _camara == null:
		return null
	if _gotas_agua == null:
		_gotas_agua = preload("res://presentacion/elementos/base_elementos.gd").crear_gotas()
		_gotas_agua.name = "GotasAgua"
		_gotas_agua.camara = _camara
		add_child(_gotas_agua)
		# 13.9 (e): cada salpicadura (la del chorro al caer, la de un impacto) levanta una onda en el agua de ese punto.
		_gotas_agua.salpico.connect(func(pos: Vector3) -> void:
			var o: AguaOndas3D = _asegurar_ondas()
			if o != null:
				o.impulso(pos, FUERZA_ONDA_SALPICA, RADIO_ONDA)
		)
	return _gotas_agua

## 13.9 (e) · Ondas del agua (AguaOndas3D): hasta ahora NO estaban montadas en el juego (solo existían como clase). Una zona de 40 u que sigue a la
## cámara; el agua dibujada (AguaRender3D) suma su pendiente a la normal y espuma en las crestas. Se crea la primera vez que algo las pide.
## Medido en el canal (15/10, ventana virtual): con 0,12 u cada 0,35 s las ondas, encerradas en un cauce de 0,8 u, se acumulaban y la espuma de crestas
## lo cubría todo de blanco; con ≈ 0,04 u se ven los anillos sin tapar el agua.
const ONDAS_AGUA: bool = true                    ## false = sin ondas (por si el Bosque baja de fps: son 2 SubViewport de 256² a 60 pasos/s)

const FUERZA_ONDA_SALPICA: float = 0.05          ## altura (u) de la onda de una salpicadura

const FUERZA_ONDA_CHORRO: float = 0.035          ## y la del chorro continuo al caer (cada SEG_ONDA_CHORRO s)

const RADIO_ONDA: float = 0.6

const SEG_ONDA_CHORRO: float = 0.3

## 13.9 (c) · Y (sobre el suelo) hasta la que se DIBUJA el agua en una casilla de canal de ruinas. Medido en la pieza `canal_recto` escalada
## al mundo: borde a 0,475 u, fondo del cauce a 0,107 u (cabe ≈ 0,37 u de agua); el codo llega a 0,507. 0,44 deja siempre el borde por encima.
const BORDE_CANAL: float = 0.44

var _ondas_agua: AguaOndas3D = null

func _asegurar_ondas() -> AguaOndas3D:
	if not ONDAS_AGUA or not agua_fisica or Engine.is_editor_hint() or _camara == null or _agua_render == null:
		return null
	if _ondas_agua == null:
		_ondas_agua = AguaOndas3D.new()
		_ondas_agua.name = "OndasAgua"
		_ondas_agua.objetivo = _camara
		_ondas_agua.nivel_y = Terreno3D.alto_suelo
		add_child(_ondas_agua)
		_ondas_agua.conectar(_agua_render)
	return _ondas_agua

## 15/10 (diario 95) · Corriente propia del río (`AguaRender3D.proveedor_flujo`): {casilla: dirección}. El río del Bosque está cerrado por `#`
## (no toca el borde), así que la salida es su extremo SUR: las casillas de río con la Y mayor. El mapa aún no dice por dónde sale el agua;
## si un nivel lo necesita distinto, que Juego añada una instrucción de mapa y esto la lea (aquí solo se decide la salida).
func _flujo_rio() -> Dictionary:
	var lado: int = Terreno3D.lado_del_mapa()
	var es_rio := func(c: Vector2i) -> bool: return Terreno3D.letra_de(c) == "~" or Terreno3D.letra_de(c) == "b"
	var y_sur: int = -1
	for y in range(lado):
		for x in range(lado):
			if es_rio.call(Vector2i(x, y)):
				y_sur = y
	if y_sur < 0:
		return {}
	var es_salida := func(c: Vector2i) -> bool: return c.y == y_sur
	return AguaRender3D.flujo_hacia_salidas(lado, es_rio, es_salida)

## 15/10 (diario 95) · Una caída detectada en la simulación (cuenca que se llena, agua que baja de un escalón): anillos en su base.
const FUERZA_ONDA_CAIDA: float = 0.03

func _onda_de_caida(pos: Vector3, salto: float) -> void:
	var o: AguaOndas3D = _asegurar_ondas()
	if o != null:
		o.impulso(pos, FUERZA_ONDA_CAIDA * clampf(salto / 0.5, 0.5, 2.0), RADIO_ONDA)
	# 16/10 (diario 97): donde el chorro cae al agua, un anillo que se abre, niebla que rebota y burbujas que suben (VfxPuzle3D). Cada
	# sitio se repite como mucho cada 0,45 s: la simulación avisa cada 0,33 s por cada trocito de la base y se apilarían.
	if salto < 0.3 or not is_inside_tree():
		return
	var clave := Vector2i(roundi(pos.x * 2.0), roundi(pos.z * 2.0))
	var ahora: float = float(Time.get_ticks_msec()) / 1000.0
	if ahora - float(_t_caida_fx.get(clave, -9.0)) < 0.45:
		return
	_t_caida_fx[clave] = ahora
	VfxPuzle3D.anillo_caida(self, pos, 0.9)
	VfxPuzle3D.caida_chorro(self, pos, 1.0, false)
	VfxPuzle3D.burbujas(self, pos - Vector3(0.0, 0.1, 0.0), 0.3, false)

## 13.9 (c) · {casilla: Y máxima del agua dibujada} de todas las casillas de canal de ruinas del mapa (`AguaRender3D.proveedor_topes`).
func _topes_agua_canal() -> Dictionary:
	var d: Dictionary = {}
	var lado: int = Terreno3D.lado_del_mapa()
	for y in range(lado):
		for x in range(lado):
			var c := Vector2i(x, y)
			if Terreno3D.es_canal_ruinas(c):
				d[c] = Terreno3D.alto_suelo + BORDE_CANAL
	return d

## 13.9 (e) · mientras el chorro cae (emitiendo), una onda en su punto de caída cada SEG_ONDA_CHORRO s.
func _ondear_chorro(chorro: Variant) -> void:
	if chorro == null or not is_instance_valid(chorro) or not is_inside_tree():
		return
	var e: GPUParticles3D = chorro as GPUParticles3D
	if e == null or not e.emitting:
		return
	var o: AguaOndas3D = _asegurar_ondas()
	if o != null and e.has_meta("caida"):
		o.impulso(e.get_meta("caida") as Vector3, FUERZA_ONDA_CHORRO, RADIO_ONDA)
	get_tree().create_timer(SEG_ONDA_CHORRO).timeout.connect(_ondear_chorro.bind(e))

## Un chorro de agua que sale HORIZONTAL de `origen` hacia `dir`, cae `y` u y llega `x` u más allá (ver AguaMetaballs3D.chorro_fisico). `dura` ≤ 0:
## hasta pararlo con `parar_chorro_agua`. `caudal` > 0 fija las gotas por segundo (la tinaja). Devuelve el emisor, o null sin agua física.
func chorro_agua(origen: Vector3, dir: Vector3, x: float, y: float, r: float = 0.25, dura: float = -1.0, caudal: float = -1.0,
		salpica: bool = true) -> Variant:
	var g: AguaMetaballs3D = _asegurar_gotas_agua()
	if g == null:
		return null
	var e: GPUParticles3D = g.chorro_fisico(origen, dir, x, y, r, dura, caudal, salpica)
	if e != null and not salpica:
		_ondear_chorro(e)               # 13.9 (e): con salpicadura ya llega una onda por cada una (señal `salpico`); sin ella, las ondas van por su cuenta
	return e

func parar_chorro_agua(chorro: Variant) -> void:
	if _gotas_agua != null and chorro != null:
		_gotas_agua.detener(chorro as GPUParticles3D)

func _actualizar_suelo_mojado() -> void:
	if _mat_suelo == null or _agua_render == null or _agua_render.sim == null:
		return
	var sim: AguaSim3D = _agua_render.sim
	if not sim.has_method("textura_mojado"):
		return
	_mat_suelo.set_shader_parameter("mojado_fisico", sim.call("textura_mojado"))
	_mat_suelo.set_shader_parameter("mojado_rect", Vector4(0.0, 0.0, float(sim.w) * sim.l, float(sim.h) * sim.l))
	_mat_suelo.set_shader_parameter("mojado_activo", 1.0)

## 10/10 · Canal de ruinas: las casillas `-` (recto) y `L` (codo) conectadas a la casilla de DELANTE de la tinaja (hacia donde
## vierte: Reactivo3D.INCLINA_HACIA con su giro) forman el canal (letras del mapa o marcadores `-`/`L` del nivel); se ordenan por distancia (anchura) y se llenan una a una con
## `Canal3D.retraso` / `t_casilla` (ajustables: `_canal.retraso = 0.5`). Si no hay tinaja o no hay canal pegado, no hace nada.
func _montar_canal() -> void:
	var tinaja: Reactivo3D = null
	for r in _reactivos:
		if r.tipo == "surtidor" and bool(r.get("_es_tinaja")):
			tinaja = r
	if tinaja == null:
		return
	# Hacia donde vierte (Reactivo3D.INCLINA_HACIA, local de la tinaja) con el giro de la pieza.
	var avance: Vector3 = tinaja.transform.basis * Reactivo3D.dir_vertido()
	var dir := Vector2i(roundi(avance.x), roundi(avance.z))
	var inicio: Vector2i = tinaja.celda + dir
	if not _es_canal(inicio):
		# 13/12: solo es un fallo si la tinaja TIENE un canal de ruinas pegado y mira hacia otro lado. Sin ninguno al lado, el nivel no usa
		# este canal: su cauce «c» lo abre una regla del puzle (`; pieza … tinaja … canal=<casillas>`), y avisar aquí era una falsa alarma.
		var pegado: bool = false
		for v: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
			pegado = pegado or _es_canal(tinaja.celda + v)
		if pegado:
			_avisos.append("tinaja en %s: tiene un canal (`-` o `L`) al lado, pero no en la casilla de delante %s (hacia donde vierte)" % [tinaja.celda, inicio])
		return
	var orden: Array = [inicio]
	var visto: Dictionary = {inicio: true}
	var i: int = 0
	while i < orden.size():
		var c: Vector2i = orden[i]
		i += 1
		for v in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
			var n: Vector2i = c + v
			# 12/10: el agua solo pasa de una casilla a otra si las dos tienen abierto el lado que las une (según el GIRO del marcador).
			if not visto.has(n) and _es_canal(n) and _abre_hacia(c, v) and _abre_hacia(n, -v):
				visto[n] = true
				orden.append(n)
	if agua_fisica:
		# 15/10 (Juego, Fase 13.8 · pedido de Pablo). Con agua física el agua del canal la DIBUJA AguaRender3D desde la simulación; no hay
		# Canal3D (la tira de agua pintada) ni el arroyo de la tinaja: serían la misma agua dos veces, la una pintada y la otra física.
		# La simulación empieza a recibir agua cuando el chorro de la tinaja LLEGA al canal (agua_llega), por el mismo orden de casillas
		# (de la caída hacia abajo). `abrir_cauce` es idempotente: si además el hechizo golpea el Surtidor3D de Bosque3D, no suma dos veces.
		tinaja.sin_arroyo()        # el chorro cae ya en el canal: agua_llega sale en cuanto cae, sin la tira del arroyo
		tinaja.agua_llega.connect(func() -> void: Mundo3D.abrir_cauce(orden, Surtidor3D.CAUDAL_TINAJA))
		return
	var centros: Array = []
	for c in orden:
		centros.append(_canal_centro(c))
	_canal = Canal3D.new()
	_canal.name = "Canal"
	add_child(_canal)
	_canal_orden = orden
	# 13/10 (Pablo): el río empieza JUSTO donde cae el chorro de la tinaja (antes: un arroyo hasta el borde de la casilla y una
	# salpicadura en la caída).
	var caida: Vector3 = tinaja.punto_caida_global()
	caida.y = (centros[0] as Vector3).y
	_canal.configurar(centros, Vector3(dir.x, 0.0, dir.y), caida)
	# Casillas cuyo marcador pide `lleno`: empiezan con agua.
	var llenas: Array = []
	for k in range(orden.size()):
		if _canal_llenos.has(orden[k]):
			llenas.append(k)
	if not llenas.is_empty():
		_canal.marcar_llenas(llenas)
	tinaja.sin_arroyo()        # el canal ya empieza en la caída: el agua llega en cuanto cae el chorro
	# El canal se llena cuando el agua LLEGA a él (el arroyo termina de avanzar), no al golpear la tinaja ni al empezar a verter.
	# Electricidad (11/10): el agua se electrifica casilla a casilla al pasar por la fuente `e`, con el mismo ritmo que el fluido.
	# El cristal (fuente `e`) solo electrifica por su canal azul (12/10): la casilla a la que apunta es la que puede electrificarse.
	# Si el canal no pasa por esa casilla, el canal no se electrifica nunca. El agua de la casilla a la que apunta el cristal se electrifica al llegar el
	# agua de la tinaja (ver `_al_llenarse_canal`), nunca antes.
	var celda_rayo: Vector2i = _celda_frente_fuente()
	var primera: int = orden.size()
	for k in range(orden.size()):
		if orden[k] == celda_rayo:
			primera = k
			break
	_canal.casilla_llena.connect(_electrificar_canal.bind(orden, primera))
	_canal.lleno.connect(_al_llenarse_canal.bind(celda_rayo))
	tinaja.agua_llega.connect(_canal.llenar.bind(false))

## 11/10: la casilla `i` del canal acaba de llenarse. Desde la primera casilla que toca la fuente eléctrica en adelante, el agua
## que pasa se electrifica (chispas amarillas). Va con el llenado, así que el frente eléctrico sigue al agua y no aparece de golpe.
func _electrificar_canal(i: int, orden: Array, primera: int) -> void:
	if i == primera:
		# 11/10 (Pablo: «centellas en todo el agua»): al llegar el agua a la casilla del cristal se electrifica TODA la que ya
		# hay en el canal, también la de antes del cristal (la cámara junto a la tinaja); la de después, según va llegando.
		electrificar_agua(orden.slice(0, i + 1))
	elif i > primera and i < orden.size():
		electrificar_agua([orden[i]])

## 12/10: la casilla a la que apunta el cristal (fuente `e`). El cristal tiene un canal azul por su lado +Z local (hacia donde mira
## con giro 0, basis.z): ESA es la dirección por la que toca el agua. Con el giro del marcador se gira el canal azul hacia el agua.
## Devuelve Vector2i(-99, -99) si no hay cristal en el nivel.
func _celda_frente_fuente() -> Vector2i:
	for r in _reactivos:
		if is_instance_valid(r) and r.tipo == "emisor_rayo":
			var f: Vector3 = r.transform.basis.z
			return r.celda + Vector2i(roundi(f.x), roundi(f.z))
	return Vector2i(-99, -99)

## 12/10: el canal acaba de llenarse (llega el agua de la tinaja). Solo entonces se electrifica la casilla a la que apunta el
## cristal si tiene agua o canal: el agua que se conecta con la tinaja es la que se electrifica.
func _al_llenarse_canal(celda_rayo: Vector2i) -> void:
	if _en_mapa(celda_rayo) and (_letra(celda_rayo) == "~" or _es_canal(celda_rayo)):
		electrificar_agua([celda_rayo])

## 12/10: ¿la casilla de canal `c` tiene abierto su lado hacia `v` (Vector2i en 4 direcciones)? Los lados salen del marcador:
## recto (`-`): corre a lo largo de su eje X local (giro 0 = este-oeste, 90 = norte-sur); codo (`L`): abre al oeste y al sur con
## giro 0, y gira con el marcador. Así el agua sigue el giro que le pongas al marcador, también en un codo.
func _abre_hacia(c: Vector2i, v: Vector2i) -> bool:
	if Terreno3D.datos_propios:
		return Terreno3D.abre_hacia(c, v)
	var giro: float = deg_to_rad(float(_giros.get(c, 0.0)))
	var base: Array = [Vector2(-1, 0), Vector2(1, 0)] if _letra(c) != "L" else [Vector2(-1, 0), Vector2(0, 1)]
	for b in base:
		var lx: float = b.x
		var lz: float = b.y
		# Mismo giro que Basis(UP, giro): eje X local = (cos, 0, -sin); eje Z local = (sin, 0, cos).
		var mx: int = roundi(lx * cos(giro) + lz * sin(giro))
		var mz: int = roundi(-lx * sin(giro) + lz * cos(giro))
		if Vector2i(mx, mz) == v:
			return true
	return false

func _es_canal(c: Vector2i) -> bool:
	if Terreno3D.datos_propios:
		return Terreno3D.es_canal(c)
	# Con las letras: `-` y `L` del mapa. Con el nivel horneado (Nivel_Bosque.tscn) esas letras ya no existen: son las piezas
	# canal_recto / canal_codo que `_leer_nivel` apuntó en `_celdas_canal`.
	return _celdas_canal.has(c) or (_en_mapa(c) and (_letra(c) == "-" or _letra(c) == "L"))

## Vitrina (`vitrina_vfx`): todo lo de 9.7 a la vista a la vez, sin jugar. Runas, cauce y agua electrificada se quedan; el
## surtidor echa un chorro cada 5 s. El agua electrificada es la conectada por 4 vecinas a las casillas del cauce.
func _vitrina_vfx() -> void:
	for el in ["fuego", "agua", "rayo"]:
		encender_runa(el)
	llenar_cauce()
	var hecho: Dictionary = {}
	var cola: Array = _agua_cauce.keys()
	for c in cola:
		hecho[c] = true
	var i: int = 0
	while i < cola.size():
		var c: Vector2i = cola[i]
		i += 1
		for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + v
			if not hecho.has(n) and _en_mapa(n) and _letra(n) == "~":
				hecho[n] = true
				cola.append(n)
	# 12/10: sin electrificar al empezar. El agua se electrifica solo cuando la tinaja la conecta (`_al_llenarse_canal`).
	var t := Timer.new()
	t.wait_time = 5.0
	t.autostart = true
	add_child(t)
	t.timeout.connect(func() -> void:
		for r in _reactivos:
			if is_instance_valid(r) and r.tipo == "surtidor":
				r.brotar())

## Esconde la correa de la mochila (`BolsaUI._pie`) mientras `mostrar_correa_mochila` sea false. La mochila grande (I) no cambia.
## Si el Juego cambia el nombre del nodo, no pasa nada: simplemente no se esconde nada. El arreglo de fondo es suyo (diario 10/10).
func _ocultar_correa_mochila() -> void:
	if mostrar_correa_mochila:
		return
	for n in get_tree().root.find_children("*", "BolsaUI", true, false):
		var pie = n.get("_pie")
		if pie is Control:
			(pie as Control).visible = false
