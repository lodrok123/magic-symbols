@abstract
# Pj3D · aspecto: materiales de juguete, luz, rim, silueta y sombra de contacto; apoyo en el suelo, alto y escala del modelo.
extends "res://jugador/pj/pj_clips.gd"

## Sombra de contacto propia, por GLB: [ancho, largo en unidades del modelo, opacidad]. El loberno es alargado y sus calcetines oscuros necesitan asiento contra la hierba.
const SOMBRA_PROPIA: Dictionary = {"loberno_fraga": [2.1, 4.0, 0.55]}

# --- V5 «personajes juguete» (docs/PLAN_EOW_VISUAL.md): rim de color, silueta tras paredes y sombra de contacto ---
## Interruptores (static var para poder apagarlos desde una prueba o una captura «antes» sin tocar el código). Cada cosa se apaga sola.
static var rim_activo: bool = true                 ## el fresnel de color en el borde (MaterialPersonaje3D.rim)

static var silueta_activa: bool = true             ## la silueta a través de lo que tapa a la JUGADORA

static var silueta_enemigos: bool = false          ## lo mismo para los enemigos (apagado: con muchos goblins sería un enjambre de manchas)

static var sombra_contacto_activa: bool = true     ## la mancha suave bajo los pies (SombraContacto3D)

static var pbr_juguete_activo: bool = true         ## rugosidad media-alta en vez de 1,0 (sin ello no hay brillo de plástico)

## V5 punto 5: shader de juguete (rampa de 3 tonos + matcap, sin PBR) en lugar del StandardMaterial3D. false = lo de antes. Constantes en MaterialPersonaje3D
## (MATCAP_INTENSIDAD, PISO_SOMBRA, BRILLO_LUZ; el color de la sombra es el global `amb_sombra_pers` de Ambiente3D). Hay que fijarlo ANTES de cargar() el personaje.
static var material_juguete: bool = true

var _juguete: Array = []                           ## [material de control, ShaderMaterial, último estado copiado] por superficie opaca

var _juguete_de_prenda: Dictionary = {}            ## id de prenda puesta -> sus ShaderMaterial de juguete (ver `tenir_prenda`)

const ROUGHNESS_JUGUETE: float = 0.72              ## media-alta: un brillo ancho y suave, no un espejo (metalness sigue en 0)

const RIM_POTENCIA: float = 7.0                    ## cuánto se pega el brillo a la arista (más = más fino). 21/10 (Pablo): con 1,8 / 1,1 rodeaba al personaje como un halo

const RIM_INTENSIDAD: float = 0.6               ## 22/10: con potencia 3,0 y 0,5 el rim cubría casi media superficie (en una pose inclinada, capa y gorro enteros) y velaba al personaje de pálido en zonas oscuras (fondo del cauce); con 7,0 solo la arista. Ver RIM_COBERTURA_MAX

static var rim_solo_jugadora: bool = true           ## 21/10 (Pablo): el rim solo en la jugadora; NPC y enemigos sin borde (el material sigue, a intensidad 0, por la silueta)

const RIM_UMBRAL_VISIBLE: float = 0.08          ## brillo añadido por el rim a partir del cual se nota sobre el color del personaje

const RIM_COBERTURA_MAX: float = 0.30           ## fracción máxima de la superficie (normales uniformes en el hemisferio visto) donde el rim supera ese umbral

const RIM_JUGADORA: Color = Color(1.0, 0.72, 0.42)   ## cálido: la elfa es lo que el ojo debe encontrar primero

const RIM_NPC: Color = Color(1.0, 0.86, 0.66)        ## cálido pálido, para que no compita con la jugadora

const RIM_ENEMIGO: Color = Color(0.55, 0.72, 1.0)    ## frío por defecto; Combate3D lo cambia al color de su debilidad (set_rol_visual)

const SILUETA_COLOR: Color = Color(0.72, 0.66, 0.92, 0.95)     ## 4/11: relleno plano de la jugadora tapada (lavanda apagada; antes ámbar translúcido 0,42)

const SILUETA_CLAROSCURO: float = 0.35

const CONTORNO_COLOR: Color = Color(0.17, 0.10, 0.30, 1.0)     ## ciruela oscuro: el dorado de los marcos (TemaInterfaz.BORDE_CALIDO) se perdía sobre el follaje amarillo-verdoso

const CONTORNO_PX: float = 3.5                            ## grosor del anillo en píxeles de pantalla

static var contorno_activo: bool = true               ## el anillo claro alrededor de la silueta (false = solo el relleno)

const SILUETA_SESGO_ALTURAS: float = 0.4           ## cuánto más cerca (en alturas del personaje) debe estar lo que lo tapa para dibujar la silueta

const SOMBRA_DIAMETRO_ALTURAS: float = 0.7         ## diámetro de la mancha en alturas del modelo

const SOMBRA_ALFA: float = 0.36

const IDS_JUGADORA: Array = ["woodland_wanderer", "chibi_elf", "chibi_test", "jugadora_base", "jugadora_intermedia"]   ## prefijos de id que son la jugadora (rol «jugadora»); jugadora_base (23/10) es la candidata a sustituirla

var _rim_mat: ShaderMaterial = null

var _sil_mat: ShaderMaterial = null

var _con_mat: ShaderMaterial = null

var _sombra: MeshInstance3D = null

## Sombra de contacto bajo los pies (V5): la misma mancha suave que el decorado (SombraContacto3D) en vez del disco duro de antes, para que el
## personaje y las piezas se vean igual de asentados. Va en unidades del modelo (el `scale` del Pj3D la agranda con él). Se apaga con
## `apagar_sombra()` al morir/hundirse: si no, una mancha se quedaría en el suelo bajo un cuerpo que se hunde en el agua.
func _crear_sombra() -> void:
	if _sombra != null and is_instance_valid(_sombra):
		_sombra.queue_free()
		_sombra = null
	if not sombra_contacto_activa:
		return
	var d: float = alto_modelo() * SOMBRA_DIAMETRO_ALTURAS
	var propia: Array = SOMBRA_PROPIA.get(glb_de(id), [d, d, SOMBRA_ALFA])
	_sombra = SombraContacto3D.poner(self, float(propia[0]), float(propia[1]), 0.02, float(propia[2]))

## Quita la sombra de contacto (el personaje muere, se hunde o desaparece).
func apagar_sombra() -> void:
	if _sombra != null and is_instance_valid(_sombra):
		_sombra.visible = false

## ¿Cuál es el rol visual de este id? La jugadora por prefijo de id; el resto, NPC (Combate3D lo pasa a «enemigo» al equiparse).
func _rol_por_defecto() -> String:
	for p in IDS_JUGADORA:
		if personaje.begins_with(String(p)):
			return "jugadora"
	return "npc"

## Fija el rol visual: el color del rim (`color_rim` alfa 0 = el de serie del rol) y si lleva silueta a través de paredes.
func set_rol_visual(rol: String, color_rim: Color = Color(0, 0, 0, 0)) -> void:
	var cambio := rol_visual != rol
	rol_visual = rol
	if cambio and id in SUMICIOS:
		for par in _juguete:
			par[1].set_shader_parameter("sumicio", SUMICIOS[id] if rol == "enemigo" else 0)
		_pintar_equipo_sumicio()
	if _rim_mat == null:
		return
	var c: Color = color_rim
	if c.a <= 0.0:
		c = RIM_JUGADORA if rol == "jugadora" else (RIM_ENEMIGO if rol == "enemigo" else RIM_NPC)
	_rim_mat.set_shader_parameter("color", Vector3(c.r, c.g, c.b))
	_rim_mat.set_shader_parameter("intensidad", _intensidad_rim())
	var con_silueta: bool = silueta_activa and (rol == "jugadora" or (silueta_enemigos and rol == "enemigo"))
	_rim_mat.next_pass = (_con_mat if contorno_activo else _sil_mat) if con_silueta else null
	_actualizar_silueta()

## El sesgo de la silueta va en unidades de mundo: depende de lo alto que mide el personaje YA escalado.
func _actualizar_silueta() -> void:
	if _sil_mat != null:
		_sil_mat.set_shader_parameter("sesgo", alto_modelo() * scale.y * SILUETA_SESGO_ALTURAS)
	if _con_mat != null:
		_con_mat.set_shader_parameter("sesgo", alto_modelo() * scale.y * SILUETA_SESGO_ALTURAS)

## Pies en el origen y el centro del modelo sobre la vertical.
func _apoyar_en_el_suelo(modelo: Node3D) -> void:
	_caja_vacia = true
	_acumular_caja(modelo, Transform3D.IDENTITY)
	if _caja_vacia:
		return
	var cx: float = _caja.position.x + _caja.size.x * 0.5
	var cz: float = float(CENTRO_Z.get(glb_de(id), _caja.position.z + _caja.size.z * 0.5))
	modelo.position -= Vector3(cx, _caja.position.y, cz)

func _acumular_caja(n: Node, acum: Transform3D) -> void:
	var t: Transform3D = acum
	if n is Node3D:
		t = acum * (n as Node3D).transform
	if n is MeshInstance3D:
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh != null:
			var caja_mi: AABB = t * mi.mesh.get_aabb()
			if _caja_vacia:
				_caja = caja_mi
				_caja_vacia = false
			else:
				_caja = _caja.merge(caja_mi)
	for h in n.get_children():
		_acumular_caja(h, t)

## Copia los materiales (sin metal: sin reflejos se ve negro) para poder alternar luz plana y suave.
func _preparar_materiales(modelo: Node3D) -> void:
	# El acabado pintado es de la jugadora. Los vecinos con su cuerpo (CUERPO_DE) van sin él: se separa el pelo de la piel por el color original
	# de la textura, y el recolor de `colorear` lo cambia antes.
	var pintada := personaje == id and glb_de(id) == "jugadora_intermedia"
	var mallas: Array[Node] = modelo.find_children("*", "MeshInstance3D", true, false)
	for n in mallas:
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.get_active_material(s)
			if mat is StandardMaterial3D:
				var copia: StandardMaterial3D = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				# 20/11: el shader de juguete no sabe aplicar una textura de emisión (solo el color plano `emission`): el mapa emisivo de Meshy (ojos que brillan)
				# pintaría todo el cuerpo de blanco. El brillo de los ojos ya va en el albedo, así que se apaga la emisión.
				if copia.emission_enabled and copia.emission_texture != null:
					copia.emission_enabled = false
				copia.metallic = 0.0
				copia.roughness = ROUGHNESS_JUGUETE if pbr_juguete_activo else 1.0
				# Rim (+ silueta encadenada): solo en superficies opacas. Un material con alfa (pelo, hojas) pintaría el rim sobre el recorte.
				if rim_activo and copia.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
					if _rim_mat == null:
						_rim_mat = MaterialPersonaje3D.rim(RIM_NPC, RIM_POTENCIA, RIM_INTENSIDAD)
						_sil_mat = MaterialPersonaje3D.silueta(SILUETA_COLOR, 0.4)
					_sil_mat.set_shader_parameter("claroscuro", SILUETA_CLAROSCURO)
					_con_mat = MaterialPersonaje3D.contorno(CONTORNO_COLOR, 0.4, CONTORNO_PX)
					_con_mat.next_pass = _sil_mat
					copia.next_pass = _rim_mat
				# Juguete (V5 punto 5): las superficies opacas se pintan con el shader de rampa + matcap; `copia` queda como material de control
				# (Combate3D le escribe el tinte; sincronizar_juguete() lo pasa al shader). Las de alfa (pelo, hojas) conservan su StandardMaterial3D.
				if material_juguete and copia.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and copia.cull_mode != BaseMaterial3D.CULL_FRONT:
					var sm: ShaderMaterial = MaterialPersonaje3D.juguete(copia)
					# Las zonas de recorte de capuchas incluyen triángulos del cuello y las orejas.
					var zona: String = mi.mesh.surface_get_name(s)
					var cabeza: bool = zona == "piel" or zona.begins_with("pelo_fuera_")
					sm.set_shader_parameter("jugadora_pintada", pintada)
					if pintada and (cabeza or zona in ["piel_cuerpo", "brazo_resguardo"]):
						sm.set_shader_parameter("piel_suave", true)
						sm.set_shader_parameter("rostro_elfa", cabeza)
						sm.set_shader_parameter("brillo_luz", 0.66)
					elif mi.mesh.surface_get_name(s) in ["oliva_canesu", "cuello_lino", "broche_jade", "vivo_oro", "teja_cruzada", "panuelo", "lino_marfil", "bandolera"]:
						sm.set_shader_parameter("tela_canesu", true)
						sm.set_shader_parameter("matcap_intensidad", 0.10)
					sm.next_pass = copia.next_pass
					_juguete.append([copia, sm, [copia.albedo_color, copia.emission_enabled, copia.emission, copia.emission_energy_multiplier, copia.shading_mode]])
					mi.set_surface_override_material(s, sm)
				else:
					MaterialPersonaje3D.marcar_plantilla(copia)      # el pelo también marca dónde se ve el personaje
					mi.set_surface_override_material(s, copia)
				_materiales.append(copia)

## Las piezas de equipo (el grimorio, un bastón) marcan la plantilla como el cuerpo: son parte de lo que «se ve» del personaje, y la silueta
## de «tapada» no debe pintarse encima de ellas (ver MaterialPersonaje3D, PLANTILLA). Sus materiales son del GLB de la pieza, compartidos:
## se duplican antes de tocarlos.
func _marcar_equipo() -> void:
	for pieza in _equipo:
		_marcar_pieza(pieza)
	if rol_visual == "enemigo" and id in SUMICIOS:
		_pintar_equipo_sumicio()

## Índices del shader de MaterialPersonaje3D. El mismo modelo puede aparecer como NPC. 0 = sin repintar: el asesino (26/12) ya trae los colores de su lámina.
const SUMICIOS := {"goblin_warrior_chibi": 1, "goblin_espadachin": 2, "goblin_tapadero": 0, "goblin_hondero": 0, "goblin_archer_chibi": 3, "goblin_asesino": 0, "goblin_chaman": 5}

func _pintar_equipo_sumicio() -> void:
	var enemigo := rol_visual == "enemigo"
	for pieza in _equipo:
		var tipo := str(pieza.get_meta("equipo_id", ""))
		if tipo.begins_with("daga_asesino") or tipo == "espada_mellada":
			continue                    # 26/12: traen su propio atlas y el verde del veneno; el tinte de Sumicio los apagaba. 28/12: la mellada, igual
		if tipo == "espada_goblin":
			pieza.rotation_degrees = Equipo3D.GARROTE_GIRO_GUERRERO_REVISION if enemigo else Equipo3D.GARROTE_GIRO
		var mallas := pieza.find_children("*", "MeshInstance3D", true, false)
		if pieza is MeshInstance3D:
			mallas.append(pieza)
		for nodo in mallas:
			var mi := nodo as MeshInstance3D
			if mi.mesh == null or "orbe" in str(mi.name).to_lower():
				continue
			for i in mi.mesh.get_surface_count():
				var base := mi.get_active_material(i) as StandardMaterial3D
				if base == null or base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					continue
				if not enemigo:
					if base.has_meta("original_sumicio"):
						mi.set_surface_override_material(i, base.get_meta("original_sumicio"))
					continue
				var mat := base.duplicate() as StandardMaterial3D
				mat.set_meta("original_sumicio", base)
				var metal := tipo in ["espada_goblin", "flecha"]
				mat.albedo_color = Color("b8e3ff") if metal else Color("ffc98b")
				mat.emission_enabled = true
				mat.emission = Color(0.14, 0.28, 0.43) if metal else Color(0.155, 0.066, 0.029)
				if id == "goblin_archer_chibi":
					mat.albedo_color = Color("ffe0a6")
					mat.emission = Color(0.42, 0.21, 0.062)
				mat.emission_texture = mat.albedo_texture
				mat.emission_energy_multiplier = 0.53 if mat.albedo_texture != null else 0.12
				mi.set_surface_override_material(i, mat)

## Lo mismo para una pieza suelta: las del equipo fijo y las que se cogen con la mano (`equipar`: el libro abierto al conjurar, una poción).
func _marcar_pieza(pieza: Node) -> void:
	if pieza == null or not is_instance_valid(pieza):
		return
	var mallas: Array[Node] = pieza.find_children("*", "MeshInstance3D", true, false)
	if pieza is MeshInstance3D:
		mallas.append(pieza)
	for n in mallas:
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.get_active_material(s)
			if mat is BaseMaterial3D and not mat.has_meta("plantilla"):
				var copia: BaseMaterial3D = mat.duplicate() as BaseMaterial3D
				MaterialPersonaje3D.marcar_plantilla(copia)
				copia.set_meta("plantilla", true)
				mi.set_surface_override_material(s, copia)

## Copia a los shaders de juguete lo que Combate3D (o set_modo_luz) escribió en los materiales de control. Solo toca los uniforms si algo cambió.
func sincronizar_juguete() -> void:
	for e in _juguete:
		var base: StandardMaterial3D = e[0]
		var estado: Array = e[2]
		if base.albedo_color != estado[0] or base.emission_enabled != estado[1] or base.emission != estado[2] \
				or base.emission_energy_multiplier != estado[3] or base.shading_mode != estado[4]:
			MaterialPersonaje3D.copiar_estado(base, e[1])
			e[2] = [base.albedo_color, base.emission_enabled, base.emission, base.emission_energy_multiplier, base.shading_mode]

## Color de la sombra suave de los personajes de juguete (frío o cálido según la zona). Desde el bloque de ambiente es un global
## (`amb_sombra_pers`): cambia para TODOS los personajes y criaturas a la vez, no por material. Nadie lo llama en el juego, solo la prueba.
func set_sombra_juguete(c: Color) -> void:
	Ambiente3D.poner_sombra_pers(c, Ambiente3D.sombra_pers().w)

func set_modo_luz(m: int) -> void:
	modo_luz = m
	for mat in _materiales:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if m == 0 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	sincronizar_juguete()
	# La luz plana es el modo «sin sombreado» del laboratorio: sin rim (un borde que brilla en un muñeco plano lo estropea). La silueta sigue.
	if _rim_mat != null:
		_rim_mat.set_shader_parameter("intensidad", _intensidad_rim())

## Intensidad del rim según el modo de luz y el rol (con `rim_solo_jugadora`, solo la jugadora brilla en el borde).
func _intensidad_rim() -> float:
	if modo_luz == 0 or (rim_solo_jugadora and rol_visual != "jugadora"):
		return 0.0
	return RIM_INTENSIDAD

## Alto del modelo tal como viene (antes de escalar), medido por su caja. 1,7 si no se pudo medir.
func alto_modelo() -> float:
	if _caja_vacia or _caja.size.y <= 0.0001:
		return 1.7
	return float(ALTO_CUERPO.get(glb_de(id), _caja.size.y)) + _cambio_por_proporcion()

## El material «Ojos» del modelo (el loberno nuevo lo trae en superficie aparte), o null. Es el material de control: para cambiar su brillo,
## `set_brillo_ojos()`.
func material_ojos() -> StandardMaterial3D:
	for m in _materiales:
		if m is StandardMaterial3D and (m as StandardMaterial3D).resource_name == "Ojos":
			return m
	return null

## Enciende los ojos (ver BRILLO_OJOS, que documenta cómo subirlo). Sin argumentos, el brillo de serie del modelo; sin entrada en la tabla no hace nada.
func set_brillo_ojos(energia: float = -1.0, color: Color = Color(0, 0, 0, 0)) -> void:
	var serie: Array = BRILLO_OJOS.get(glb_de(id), [])
	var m: StandardMaterial3D = material_ojos()
	if serie.is_empty() or m == null:
		return
	m.emission_enabled = true
	m.emission_texture = null
	m.emission = color if color.a > 0.0 else (serie[0] as Color)
	m.emission_energy_multiplier = energia if energia >= 0.0 else float(serie[1])
	sincronizar_juguete()

## Lo que crece o encoge el modelo por sus proporciones, en unidades del modelo.
func _cambio_por_proporcion() -> float:
	if proporcion == null:
		return 0.0
	var sk: Skeleton3D = proporcion.get_skeleton()
	if sk == null:
		return 0.0
	# Transformación del esqueleto respecto a la raíz del modelo.
	var t := Transform3D.IDENTITY
	var n: Node = sk
	while n != null and n != _modelo:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	var escala: float = t.basis.get_scale().y
	var cabeza_y: float = 0.0
	var hc: int = proporcion._cabeza
	if hc >= 0:
		cabeza_y = (t * sk.get_bone_global_rest(hc).origin).y
	var alto_cabeza: float = maxf(0.0, (_caja.position.y + _caja.size.y) - cabeza_y) / maxf(escala, 0.0001)
	return proporcion.cambio_de_altura(alto_cabeza) * escala

## Escala el personaje para que mida `alto` unidades.
func set_alto(alto: float) -> void:
	set_escala(alto / alto_modelo())

func set_escala(s: float) -> void:
	scale = Vector3.ONE * s
	_actualizar_silueta()
