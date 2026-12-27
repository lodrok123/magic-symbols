class_name Respiradero3D
extends Area3D

## RESPIRADERO = SETA VENENOSA (18/11/2026, puzle «Respiraderos» del laboratorio de fuego). Una SETA grande (~1,6 u de alto) que EXHALA una nube de veneno (`NubeVeneno3D`) cada `cada` s: la nube dura `vida` s,
## tiene `radio` casillas y NO nace completa: brota del centro de la seta y se EXTIENDE hasta su radio en `crece` s (clave `crece=`, 1,5; el crecimiento es real: `NubeVeneno3D.radio_actual`). Con `dir=n|e|s|o`
## la nube nace media casilla hacia ese lado (el gas sale «hacia fuera»; sin `dir` brota centrada en la seta). Las nubes de un respiradero llevan ONDAS (`NubeVeneno3D.ondas`): anillos que salen de la seta y viajan al
## borde de la nube, para que se vea de dónde viene el gas. Un segundo antes de cada exhalación (AVISO_S) la seta se HINCHA y brilla de verde cada vez más (se ve venir); al exhalar se ENCOGE de golpe (el «puf», T_PUF s).
## No bloquea su casilla (se pisa; lo peligroso es la nube). Hasta el 18/11 era una reja en el suelo: la mecánica y las claves no han cambiado.
##
## EL ASPECTO: la pieza del decorado `setas_pantano` (arte/piezas; un corro de setas que las plantas recolectables NO usan: allí van las rojas, azules y marrones), escalada a ALTO_SETA de alto y teñida de verde
## venenoso con una emisión que se enciende en el aviso, para que no se confunda con una seta que se coge. Sin esa pieza, una seta de primitivas (pie y sombrero). Atascada (agua/hielo): apagada y más oscura, sin brillo.
##
## QUÉ LE HACE CADA ELEMENTO (decisión de esta pieza, lo más barato que es coherente con lo que ya hace la nube):
##   · FUEGO (a la seta o a una nube suya): PRENDE EL GAS (`prender`). Estado «ardiendo» durante `arde_s` s (clave `arde=`, 6): la seta no exhala ni avisa, su nube viva se consume al instante (las nubes que suelta
##     llevan `consume_propio_s = quema_s`, clave `quema=`, 0,5 s, en vez de los 4 s de la tabla `veneno`, que siguen valiendo para el chamán, la colmena y la pieza `nube_veneno`) y se ve: una llama pequeña de
##     primitivas rojo-naranja (nunca amarilla) SOBRE EL SOMBRERO y luz cálida en vez de la verde. Al acabar (`se_apaga_llama`) vuelve a su ciclo DESDE 0 (la primera nube, `cada` s después). La nube de una seta que arde
##     avisa a su seta (`NubeVeneno3D.quemar` → `prender`): fuego a la niebla o a la seta es lo mismo, y el fuego a una nube prende también la seta vecina si su nube cae en el radio (1,5 casillas). Una seta ATASCADA no
##     prende (mojada); `spell_reacts` es true para el fuego siempre (el proyectil se gasta en la seta). El hueco limpio que deja es `arde_s` + `cada` s (el aviso de la siguiente nube va en el último segundo).
##   · AGUA o HIELO (`Materia.via`, como la trampa de pared): atascan la seta `T_AGUA_S` s (8): no exhala ni avisa; SOBRE UNA SETA ARDIENDO apagan además la llama (`se_apaga_llama`) y la dejan atascada.
##     `agua=no` en la pieza lo impide. La TIERRA y el resto no le hacen nada.
##   · `apagar(s)` / `encender()` (acciones del mapa, igual que `trampa_flechas`). `apagar` también quita la llama.
## Señales `exhala`, `apagado`, `encendido_otra_vez`, `prende` (empieza a arder) y `se_apaga_llama`; condiciones de la pieza `activo` | `apagado` | `ardiendo`.
## Pieza `respiradero` (alias `seta_veneno`) del mapa (escenas/puzle.gd); dueño: Juego.
##
## 27/12/2026 · SEMBRADA (`sembrada`, creada por código con `sembrar`: la deja la bola del druida goblin, `Druida3D`): más pequeña (ALTO_SEMBRADA), exhala cada CADA_SEMBRADA s una nube de VIDA_SEMBRADA s y
## 1 casilla, la primera a los PRIMERA_SEMBRADA s. El FUEGO la mata (arde ARDE_SEMBRADA s y se marchita, no vuelve); el AGUA la atasca como a las demás. La seta de mapa no cambia en nada.

signal exhala                       ## acaba de salir una nube
signal apagado                      ## se atascó (agua, hielo o una regla)
signal encendido_otra_vez           ## volvió a funcionar
signal prende                       ## el fuego prendió el gas: empieza a arder
signal se_apaga_llama               ## la llama se acabó (`arde_s`) o la apagó el agua / una regla
signal se_marchita                  ## 27/12: la seta sembrada muere (fuego, tope del druida o muerte del druida)

static var ALTO_SEMBRADA: float = 0.6       ## u de alto de la seta sembrada (27/12/2026: media altura de goblin, como en la lámina; con 0,9 tapaba a la jugadora)
static var CADA_SEMBRADA: float = 6.0       ## s entre dos nubes suyas
static var VIDA_SEMBRADA: float = 4.0       ## s que dura cada nube
static var RADIO_SEMBRADA: float = 1.0      ## casillas
static var PRIMERA_SEMBRADA: float = 3.0    ## s desde que nace hasta la primera nube
static var ARDE_SEMBRADA: float = 1.5       ## s que arde antes de marchitarse
const T_MARCHITANDO: float = 0.6            ## s que tarda en encogerse y desaparecer

const CADA_DEFECTO: float = 8.0
const VIDA_DEFECTO: float = 5.0
const RADIO_DEFECTO: float = 1.0    ## casillas
const CRECE_DEFECTO: float = 1.5    ## s que tarda su nube en extenderse del centro de la seta hasta su radio
const AVISO_S: float = 1.0
const T_PUF: float = 0.35           ## s que dura el «puf» al exhalar (la seta se encoge de golpe y vuelve a su tamaño)
const ALTO_CAJA_U: float = 1.5      ## alto de la caja con la que recibe hechizos (la seta mide ALTO_SETA; la caja, lo que un barril)
const ALTO_SETA: float = 1.6        ## u de alto de la seta (la jugadora mide ~1)
const ANCHO_SETA: float = 1.9       ## u de ancho máximo (el pasillo de F12 mide una casilla = 2,3 u)
const RUTA_SETA: String = "res://arte/piezas/setas_pantano.tscn"
const TINTE_SETA: Color = Color(0.50, 1.0, 0.34)             ## se multiplica por los colores de la pieza (amarillos): sale un verde venenoso
const T_AGUA_S: float = 8.0
const COLOR_GAS: Color = Color(0.55, 0.85, 0.25)
const QUEMA_DEFECTO: float = 0.5    ## s que tarda en consumirse una nube suya cuando arde (`consume_propio_s`)
const ARDE_DEFECTO: float = 6.0     ## s que arde la seta tras prenderla el fuego
const COLOR_LLAMA: Color = Color(1.0, 0.36, 0.08)          ## rojo-naranja (nunca amarillo)
const COLOR_LLAMA_FONDO: Color = Color(0.82, 0.14, 0.05)
const COLOR_LLAMA_LUZ: Color = Color(1.0, 0.22, 0.05)
const DIRS: Dictionary = {"n": Vector3(0.0, 0.0, -1.0), "e": Vector3(1.0, 0.0, 0.0), "s": Vector3(0.0, 0.0, 1.0), "o": Vector3(-1.0, 0.0, 0.0)}

var celda: Vector2i = Vector2i.ZERO
var cada: float = CADA_DEFECTO
var vida: float = VIDA_DEFECTO
var radio: float = RADIO_DEFECTO
var crece: float = CRECE_DEFECTO    ## s que tarda su nube en extenderse hasta `radio` (0 = nace completa)
var dir: String = ""                ## "" = centrada; n|e|s|o = media casilla hacia ese lado
var desfase_s: float = 0.0
var apaga_con_agua: bool = true
var activo: bool = true             ## false = atascado (agua, hielo o una regla)
var exhalaciones: int = 0           ## cuántas nubes ha soltado (las pruebas)
var ultima: NubeVeneno3D = null     ## la última nube que soltó (las pruebas)
var en_aviso: bool = false
var quema_s: float = QUEMA_DEFECTO  ## lo que tardan en consumirse sus nubes cuando arden
var arde_s: float = ARDE_DEFECTO    ## lo que arde la seta tras prenderla el fuego
var ardiendo: bool = false          ## el gas está prendido: no exhala ni avisa

var _t: float = 0.0                 ## s desde la última exhalación
var _arde_t: float = 0.0            ## s que le quedan de arder
var _t_llama: float = 0.0
var _t_anim: float = 0.0            ## reloj de los latidos de la seta en el aviso
var _puf_t: float = 0.0             ## s que le quedan al «puf» de la exhalación
var _k_aviso: float = 0.0           ## lo hinchada que está por el aviso (0..1)
var _seta: Node3D = null            ## la seta entera (su origen es la base: escala desde el suelo)
var _mats: Array = []               ## sus materiales (StandardMaterial3D propios): emisión y tinte
var _albedos: Array = []            ## el albedo teñido de cada material (para oscurecerla atascada)
var _llama: Node3D = null
var _conos: Array = []
var _apagado_t: float = 0.0
var _apagado_fijo: bool = false
var _luz: OmniLight3D = null
var _mundo: Node = null
var _alto_visible: float = ALTO_SETA
var sembrada: bool = false          ## 27/12: la sembró un druida (ver cabecera)
var marchita: bool = false          ## ya se está retirando
var alto_u: float = ALTO_SETA       ## medidas de ESTA seta (la sembrada es más pequeña)
var ancho_u: float = ANCHO_SETA
var _marchita_en: float = -1.0      ## s que faltan para empezar a marchitarse (-1 = no)
var vfx: SetaVenenoVfx = null       ## 27/12: el aspecto de la sembrada (la de mapa no lo tiene)
var _quemada: bool = false


## 27/12: siembra una seta en `pos` (a ras de suelo) bajo `en`. `p_mundo`: la maqueta, para colgar sus nubes.
static func sembrar(en: Node, pos: Vector3, p_mundo: Node = null) -> Respiradero3D:
	var r := Respiradero3D.new()
	r.name = "SetaSembrada"
	r.sembrada = true
	r.alto_u = ALTO_SEMBRADA
	r.ancho_u = ANCHO_SETA * ALTO_SEMBRADA / ALTO_SETA
	r.preparar(Terreno3D.celda_de(pos), CADA_SEMBRADA, VIDA_SEMBRADA, RADIO_SEMBRADA, "", CADA_SEMBRADA - PRIMERA_SEMBRADA, p_mundo)
	r.arde_s = ARDE_SEMBRADA
	r.position = pos
	en.add_child(r, true)
	return r


## 27/12: la seta muere (tras `retraso` s): deja de exhalar, no recibe hechizos, se encoge y se libera. No vuelve.
func marchitar(retraso: float = 0.0) -> void:
	if marchita:
		return
	if retraso > 0.0:
		_marchita_en = retraso if _marchita_en < 0.0 else minf(_marchita_en, retraso)
		return
	marchita = true
	_marchita_en = -1.0
	activo = false
	_apagado_fijo = true
	ardiendo = false
	collision_layer = 0
	remove_from_group("respiradero")
	if _llama != null:
		_llama.visible = false
	if _luz != null:
		_luz.light_energy = 0.0
	_soltar_vfx()
	se_marchita.emit()
	set_physics_process(false)
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector3(0.6, 0.05, 0.6), T_MARCHITANDO)
	tw.tween_callback(queue_free)


## 27/12: el dibujo se queda en el mundo acabando solo (carbonizada o mustia) y la seta, como regla, se va.
func _soltar_vfx() -> void:
	if vfx == null or not is_instance_valid(vfx) or vfx.is_queued_for_deletion():
		return
	if _quemada:
		vfx.destruir()
	else:
		vfx.marchitar()
	if get_parent() != null:
		vfx.reparent(get_parent())


## `p_mundo`: la maqueta (para colgar las nubes de su contenedor de piezas; sin ella, del padre de la seta).
func preparar(p_celda: Vector2i, p_cada: float, p_vida: float, p_radio: float, p_dir: String, p_desfase: float, p_mundo: Node = null) -> void:
	celda = p_celda
	cada = maxf(p_cada, 1.0)
	vida = maxf(p_vida, 0.5)
	radio = maxf(p_radio, 0.2)
	dir = p_dir if DIRS.has(p_dir) else ""
	desfase_s = p_desfase
	_mundo = p_mundo
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


func _ready() -> void:
	add_to_group("respiradero")
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(Terreno3D.casilla * 0.7, ALTO_CAJA_U, Terreno3D.casilla * 0.7)      # alta como la de un barril: una flecha vuela a la altura de la mano y a ras no la tocaría
	forma.shape = caja
	forma.position = Vector3(0.0, ALTO_CAJA_U * 0.5, 0.0)
	add_child(forma)
	_t = fposmod(desfase_s, cada)
	_construir()
	if sembrada:
		_seta.visible = false                # 27/12: la sembrada se ve con SetaVenenoVfx (brota del charco)
		vfx = SetaVenenoVfx.new()
		vfx.name = "SetaVfx"
		add_child(vfx)
		vfx.montar(alto_u)
		vfx.brotar()
	_pintar(0.0)
	set_physics_process(true)


## La seta (la pieza `setas_pantano` teñida de verde o, sin ella, pie y sombrero de primitivas), la luz verde y la llama (solo mientras arde).
func _construir() -> void:
	_seta = Node3D.new()
	_seta.name = "Seta"
	add_child(_seta)
	var modelo: Node3D = _modelo_seta()
	if modelo == null:
		modelo = _seta_primitivas()
	_seta.add_child(modelo)
	_tenir(modelo)
	_luz = OmniLight3D.new()
	_luz.name = "Luz"
	_luz.light_color = COLOR_GAS
	_luz.light_energy = 0.0
	_luz.omni_range = 3.2
	_luz.shadow_enabled = false
	_luz.position = Vector3(0.0, _alto_visible * 0.7, 0.0)
	add_child(_luz)
	# La llama (solo mientras arde). 13/12 (Pablo, revisión de reactivos: «Revisar el fuego»): eran tres conos lisos de primitivas y la seta se ponía amarilla.
	# Ahora son lenguas del fuego de los reactivos (`llama_superficie.gdshader`, el de CombustionObjeto3D: dos quads cruzados por lengua), repartidas sobre el
	# sombrero y más altas que la seta, y la seta se oscurece como chamuscada en vez de brillar.
	_llama = Node3D.new()
	_llama.name = "Llama"
	_llama.position = Vector3(0.0, _alto_visible * 0.74, 0.0)
	_llama.visible = false
	add_child(_llama)
	var sombra_llama: Shader = load("res://presentacion/llama_superficie.gdshader") as Shader
	var r_cap: float = minf(ancho_u, _alto_visible) * 0.30
	# [posición sobre el sombrero, alto de la lengua]
	var lenguas: Array = [[Vector3(0.0, 0.10, 0.0), 1.5], [Vector3(r_cap, 0.0, r_cap * 0.5), 1.05], [Vector3(-r_cap, 0.0, r_cap * 0.35), 1.15],
		[Vector3(r_cap * 0.3, -0.05, r_cap * 1.1), 0.95], [Vector3(-r_cap * 0.45, 0.05, -r_cap * 0.9), 1.1]]
	for k in range(lenguas.size()):
		var l: Array = lenguas[k]
		var foco := Node3D.new()
		foco.position = l[0]
		for giro in [0.0, PI * 0.5]:
			var mi := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(float(l[1]) * 0.7, float(l[1]))
			mi.mesh = quad
			mi.position.y = float(l[1]) * 0.5
			mi.rotation.y = giro
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mt := ShaderMaterial.new()
			mt.shader = sombra_llama
			mt.set_shader_parameter("semilla", float(k) * 2.37 + giro)
			mi.material_override = mt
			foco.add_child(mi)
		_llama.add_child(foco)
		_conos.append(foco)
	if sembrada:
		_llama.scale = Vector3.ONE * (alto_u / ALTO_SETA)


## La pieza del decorado, a su medida (alto ALTO_SETA y ancho ≤ ANCHO_SETA), con la base en y = 0 centrada. null si no existe la escena.
func _modelo_seta() -> Node3D:
	if not ResourceLoader.exists(RUTA_SETA):
		return null
	var esc: PackedScene = load(RUTA_SETA) as PackedScene
	if esc == null:
		return null
	var n: Node3D = esc.instantiate() as Node3D
	if n == null:
		return null
	var caja: AABB = Pieza3D._caja(n, Transform3D.IDENTITY)
	if caja.size.y <= 0.0001:
		n.free()
		return null
	var f: float = minf(alto_u / caja.size.y, ancho_u / maxf(maxf(caja.size.x, caja.size.z), 0.0001))
	var raiz := Node3D.new()
	raiz.name = "Modelo"
	raiz.add_child(n)
	n.scale *= f
	n.position = -Vector3(caja.position.x + caja.size.x * 0.5, caja.position.y, caja.position.z + caja.size.z * 0.5) * f
	_alto_visible = caja.size.y * f
	return raiz


## Sin la pieza: un pie y un sombrero (una esfera achatada) de primitivas, del mismo alto.
func _seta_primitivas() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Modelo"
	var pie := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.16
	cil.bottom_radius = 0.24
	cil.height = ALTO_SETA * 0.62
	pie.mesh = cil
	var m_pie := StandardMaterial3D.new()
	m_pie.albedo_color = Color(0.86, 0.88, 0.66)
	pie.material_override = m_pie
	pie.position = Vector3(0.0, ALTO_SETA * 0.31, 0.0)
	raiz.add_child(pie)
	var sombrero := MeshInstance3D.new()
	var es := SphereMesh.new()
	es.radius = 0.8
	es.height = 0.9
	sombrero.mesh = es
	var m_somb := StandardMaterial3D.new()
	m_somb.albedo_color = Color(0.9, 0.9, 0.5)
	sombrero.material_override = m_somb
	sombrero.position = Vector3(0.0, ALTO_SETA * 0.7, 0.0)
	raiz.add_child(sombrero)
	_alto_visible = ALTO_SETA * 0.7 + 0.45
	var k: float = alto_u / ALTO_SETA          # 27/12: la sembrada, a escala
	raiz.scale = Vector3.ONE * k
	_alto_visible *= k
	return raiz


## Material propio por malla (no se comparte con las setas del decorado), teñido de verde y con la emisión verde que enciende el aviso.
func _tenir(nodo: Node) -> void:
	if nodo is MeshInstance3D:
		var mi: MeshInstance3D = nodo as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var m: Material = mi.get_surface_override_material(s) if mi.get_surface_override_material(s) != null else mi.get_active_material(s)
				var d: StandardMaterial3D = null
				if m is BaseMaterial3D:
					d = (m as BaseMaterial3D).duplicate() as StandardMaterial3D
				if d == null:
					d = StandardMaterial3D.new()
				d.albedo_color = d.albedo_color * TINTE_SETA
				d.emission_enabled = true
				d.emission = COLOR_GAS
				d.emission_energy_multiplier = 0.15
				mi.set_surface_override_material(s, d)
				_mats.append(d)
				_albedos.append(d.albedo_color)
	for h in nodo.get_children():
		_tenir(h)


# ---------------------------------------------------------------------------------------------------------------------
#  Marcha
# ---------------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_t_anim += delta
	_puf_t = maxf(_puf_t - delta, 0.0)
	if _marchita_en >= 0.0:
		_marchita_en -= delta
		if _marchita_en <= 0.0:
			marchitar()
			return
	if not activo:
		if not _apagado_fijo:
			_apagado_t -= delta
			if _apagado_t <= 0.0:
				encender()
		en_aviso = false
		_pintar(0.0)
		return
	if ardiendo:
		_arde_t -= delta
		en_aviso = false
		_quemar_nubes()                  # por si le quedara alguna nube viva
		if _arde_t <= 0.0:
			_quitar_llama(true)
		else:
			_pintar(0.0, delta)
		return
	_t += delta
	if _t >= cada:
		_t = fposmod(_t, cada)
		exhalar()
	var aviso: float = minf(AVISO_S, cada)
	en_aviso = _t >= cada - aviso
	_pintar(clampf((_t - (cada - aviso)) / aviso, 0.0, 1.0) if en_aviso else 0.0)


## Suelta una nube ahora (el reloj lo hace solo; público para las pruebas). Ardiendo no exhala (null). La nube nace del centro de la seta, con `crece` s para extenderse y con sus ondas.
func exhalar() -> NubeVeneno3D:
	if ardiendo:
		return null
	exhalaciones += 1
	var donde: Vector3 = position if sembrada else Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))      # la sembrada no está en el centro de su casilla
	if dir != "":
		donde += (DIRS[dir] as Vector3) * Terreno3D.casilla * 0.5
	var padre: Node = _contenedor()
	var nube: NubeVeneno3D = NubeVeneno3D.crear(padre, donde, vida, radio, null, crece, true)
	nube.consume_propio_s = quema_s
	nube.respiradero = self
	ultima = nube
	_puf_t = T_PUF                       # el «puf»: la seta se encoge de golpe
	if vfx != null and is_instance_valid(vfx):
		vfx.exhalar()
	_k_aviso = 0.0
	Sfx.play(self, "respiradero_sopla")  # 6/12 revisión SFX H18: un soplo por exhalación (la seta suelta una sola nube cada vez)
	exhala.emit()
	return nube


func _contenedor() -> Node:
	if _mundo is Object:
		var pr: Variant = (_mundo as Object).get("_props")
		if pr is Node:
			return pr
	return get_parent() if get_parent() != null else self


## Lo hinchada que está la seta por el aviso (0 = normal, 1 = al máximo) y, mientras dura el «puf», negativa no: eso es `puf()`.
func hinchazon() -> float:
	return _k_aviso


## Lo que le queda al «puf» de la exhalación (1 = recién exhalada, 0 = ya pasó).
func puf() -> float:
	return _puf_t / T_PUF


## Escala actual de la seta (x = z = ancho, y = alto): las pruebas y las capturas.
func escala_seta() -> Vector3:
	return _seta.scale if _seta != null else Vector3.ONE


func _poner_emision(color: Color, energia: float, oscuridad: float) -> void:
	for i in range(_mats.size()):
		var m: StandardMaterial3D = _mats[i]
		m.emission = color
		m.emission_energy_multiplier = energia
		m.albedo_color = (_albedos[i] as Color) * oscuridad


func _pintar(k: float, delta: float = 0.0) -> void:
	_k_aviso = k
	if vfx != null and is_instance_valid(vfx) and k > 0.0:
		vfx.hinchar(k)
	if ardiendo:
		# La llama (luz cálida y el sombrero rojizo en vez de verde) parpadea con el reloj de la seta.
		_t_llama += delta
		_poner_emision(COLOR_LLAMA_FONDO, 0.30, 0.42)        # 13/12: chamuscada y con un rescoldo rojo, no amarilla
		if _seta != null:
			_seta.scale = Vector3.ONE
		if _luz != null:
			_luz.light_color = COLOR_LLAMA_LUZ
			_luz.light_energy = 0.9 + 0.25 * sin(_t_llama * 17.0) + 0.12 * sin(_t_llama * 29.0)
		for i in range(_conos.size()):
			var cn: Node3D = _conos[i]
			var f: float = _t_llama * (11.0 + 3.0 * float(i)) + float(i) * 2.1
			cn.scale = Vector3(1.0 + 0.10 * sin(f * 1.3), 1.0 + 0.22 * sin(f), 1.0 + 0.10 * sin(f * 1.3 + 1.0))
		return
	var p: float = _puf_t / T_PUF
	var e: float = p * p
	if not activo:
		# atascada (mojada): apagada, más oscura y un poco caída, sin brillo
		_poner_emision(COLOR_GAS, 0.0, 0.55)
		if _seta != null:
			_seta.scale = Vector3(1.0, 0.93, 1.0)
		if _luz != null:
			_luz.light_energy = 0.0
		return
	# hinchada por el aviso (con un latido que se acelera) y encogida de golpe al exhalar
	var latido: float = 0.045 * k * sin(_t_anim * (10.0 + 10.0 * k))
	if _seta != null:
		_seta.scale = Vector3(1.0 + 0.40 * k - 0.30 * e + latido, 1.0 + 0.22 * k - 0.24 * e + latido, 1.0 + 0.40 * k - 0.30 * e + latido)
	_poner_emision(COLOR_GAS, 0.10 + 0.4 * k + 0.5 * e, 1.0)
	if _luz != null:
		_luz.light_color = COLOR_GAS
		_luz.light_energy = 0.5 * k + 0.5 * e


# ---------------------------------------------------------------------------------------------------------------------
#  Prender el gas
# ---------------------------------------------------------------------------------------------------------------------

## El fuego prende el gas: arde `arde_s` s (no exhala ni avisa) y su nube viva se consume al instante. false si ya ardía o está atascada (mojada).
func prender() -> bool:
	if ardiendo or not activo:
		return false
	ardiendo = true
	_arde_t = arde_s
	_t_llama = 0.0
	en_aviso = false
	if vfx != null and is_instance_valid(vfx):
		vfx.arder(arde_s)                    # su fuego es el de FuegoToy
	elif _llama != null:
		_llama.visible = true
	_quemar_nubes()
	_pintar(0.0)
	prende.emit()
	return true


## Quema al instante las nubes vivas que soltó esta seta (cada una tarda `quema_s`, por su `consume_propio_s`).
func _quemar_nubes() -> void:
	for v in NubeVeneno3D.vivas.duplicate():
		if is_instance_valid(v) and (v as NubeVeneno3D).respiradero == self and not (v as NubeVeneno3D).ardiendo:
			(v as NubeVeneno3D).quemar(quema_s)


## Quita la llama. `ciclo_nuevo`: acabó de arder (vuelve a su ciclo desde 0); si no, la apagó el agua o una regla (el ciclo lo gobierna el atasco).
func _quitar_llama(ciclo_nuevo: bool) -> void:
	if not ardiendo:
		return
	ardiendo = false
	_arde_t = 0.0
	if _llama != null:
		_llama.visible = false
	if ciclo_nuevo:
		_t = 0.0
	_pintar(0.0)
	_quemada = ciclo_nuevo
	se_apaga_llama.emit()
	if ciclo_nuevo and sembrada:
		marchitar()                       # 27/12: quemada, la sembrada no vuelve


# ---------------------------------------------------------------------------------------------------------------------
#  Apagar / encender (reglas del mapa, agua, hielo)
# ---------------------------------------------------------------------------------------------------------------------

## La atasca `segundos` s (0 o menos = hasta `encender`).
func apagar(segundos: float = 0.0) -> void:
	var estaba: bool = activo
	activo = false
	_quitar_llama(false)
	if vfx != null and is_instance_valid(vfx):
		vfx.mojar(segundos if segundos > 0.0 else 3600.0)
	if segundos > 0.0:
		_apagado_fijo = false
		_apagado_t = maxf(_apagado_t, segundos)
	else:
		_apagado_fijo = true
		_apagado_t = 0.0
	if estaba:
		apagado.emit()


func encender() -> void:
	if activo:
		return
	activo = true
	_apagado_fijo = false
	_apagado_t = 0.0
	_t = 0.0
	if vfx != null and is_instance_valid(vfx):
		vfx.secar()
	encendido_otra_vez.emit()


# --- Contrato con los hechizos (el agua y el hielo la atascan) ---

func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	var e: String = Materia.via(Materia.de(hechizo if hechizo != null else rune_data))
	if e == "fuego":
		prender()
	elif apaga_con_agua and (e == "agua" or e == "hielo"):
		apagar(T_AGUA_S)


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	var e: String = Materia.via(Materia.de(hechizo if hechizo != null else rune_data))
	if e == "fuego":
		return true
	if not apaga_con_agua or not activo:
		return false
	return e == "agua" or e == "hielo"


func carried_element() -> RuneData:
	return null


func nivel_altura() -> int:
	return 1


func punto_activacion() -> Vector3:
	return to_global(Vector3(0.0, 0.2, 0.0))
