class_name CocaSinAgua
extends Node3D
## «DÉJALA SIN AGUA»: la variante EN GRIS del jefe de la Coca (30/11/2026; Pablo: «la idea sería que haya varias soluciones al jefe» → «monta la 1 en gris con las cuatro soluciones»).
##
## UN objetivo que se lee de un vistazo: que no le quede ninguna poza por la que salir. Entonces se vara en el bajío con la runa a la vista (eso ya lo hacía `Coca3D`).
## Cuatro caminos, que se pueden mezclar (una caliente, otra tapada, el lago bajo…):
##   1. CALENTAR la poza: cualquier hechizo de FUEGO que pase por encima de ella. Dura CALOR_S y se va enfriando (el vapor baja). El agua de la jugadora y el chorro de la Coca la enfrían.
##   2. TAPARLA: tierra + suelo, como siempre (la losa). Eso es de `Lanzador3D` / `Coca3D.poza_libre`; aquí solo se enseña en el mojón.
##   3. VACIAR EL LAGO: taponar el CAÑO que lo alimenta con cualquier hechizo de TIERRA. El nivel baja en VACIAR_S; por debajo de NIVEL_SECO todas las pozas están secas.
##      El tapón aguanta TAPON_S (se va encogiendo) y el lago vuelve a subir en LLENAR_S.
##   4. SACARLA TÚ: provocar el mordisco y ponerle un muro o unas púas: se queda aturdida con la cabeza en la orilla. Eso ya existía y no pasa por aquí.
##
## Las referencias visuales (todo en gris: cajas, cilindros y esferas, sin arte):
##   · cada poza tiene un ARO de piedra y, detrás, un MOJÓN con un farol: el farol ENCENDIDO = esa poza está cerrada para ella (por lo que sea). Tres faroles = se vara.
##   · poza caliente: disco rojizo sobre el agua, aro al rojo y columna de VAPOR cuya altura es lo que le queda de calor.
##   · el caño: una caja en la pared del lago con su chorrito; taponado, un bloque pardo que se encoge con el tiempo que le queda. El lago baja de verdad (la simulación).
##
## Este nodo NO es hijo de la Coca (ella se mueve): cuelga de su padre y ella lo retira al salir del árbol. `Coca3D` le pregunta `estado(c)` y le avisa de sus rechazos y reinicios.

static var CALOR_S: float = 22.0                    ## lo que aguanta caliente una poza
static var TAPON_S: float = 18.0                    ## lo que aguanta el tapón del caño
static var VACIAR_S: float = 8.0                    ## lo que tarda el lago en bajar del todo con el caño taponado
static var LLENAR_S: float = 4.0                    ## lo que tarda en volver a subir
static var NIVEL_SECO: float = 0.3                  ## fracción de agua por debajo de la cual las pozas cuentan como secas
static var VAPOR_ALTO: float = 2.4                  ## alto (u) de la columna de vapor recién calentada

const COLOR_PIEDRA: Color = Color(0.46, 0.47, 0.5)
const COLOR_CALOR: Color = Color(0.95, 0.3, 0.1)    ## rojo anaranjado (nunca amarillo)
const COLOR_FAROL: Color = Color(1.0, 0.42, 0.14)
const COLOR_TAPON: Color = Color(0.42, 0.3, 0.2)
const COLOR_AGUA: Color = Color(0.35, 0.7, 0.95)

var coca: Coca3D = null
var mundo: Node = null
var pozas: Array[Vector2i] = []
var cano: Vector2i = Vector2i(-9999, -9999)
var hay_cano: bool = false
var calor: Dictionary = {}                          ## celda -> s que le quedan caliente
var calor_k: float = 1.0                            ## × CALOR_S (ella se adapta: enfría antes)
var tapon: float = 0.0                              ## s que le quedan al tapón (0 = caño abierto)
var tapon_k: float = 1.0                            ## × TAPON_S
var nivel: float = 1.0                              ## 1 = lago lleno · 0 = vacío
var calentadas: int = 0
var enfriadas: int = 0
var tapones: int = 0
var _piezas: Dictionary = {}                        ## celda -> {aro, disco, vapor, farol}
var _mat_tapon: StandardMaterial3D = null
var _tapon_nodo: MeshInstance3D = null
var _chorrito: MeshInstance3D = null
var _nivel_puesto: float = 1.0


## Lo que reciben los hechizos sobre una poza: un cilindro alto encima de ella. Reacciona (sin parar el hechizo) al fuego y al agua.
class ZonaPoza extends Area3D:
	var sa: CocaSinAgua = null
	var celda: Vector2i = Vector2i.ZERO

	func on_spell_hit(_rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
		if sa == null or hechizo == null:
			return
		if hechizo.elemento == "fuego":
			sa.calentar(celda)
		elif hechizo.elemento == "agua":
			sa.enfriar(celda, true)

	func spell_reacts(_r: RuneData, _d: Vector3 = Vector3.ZERO, h: Hechizo = null) -> bool:
		if sa == null or h == null or sa.coca == null or sa.coca.ocupa(celda):
			return false                                              # con ella asomada ahí, los hechizos son para ella
		return h.elemento == "fuego" or (h.elemento == "agua" and sa.caliente(celda))

	func spell_passes_through() -> bool:
		return true

	func carried_element() -> RuneData:
		return null


## El caño: lo tapona cualquier hechizo de tierra (y lo para).
class ZonaCano extends Area3D:
	var sa: CocaSinAgua = null

	func on_spell_hit(_rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
		if sa != null and hechizo != null and hechizo.elemento == "tierra":
			sa.taponar()

	func spell_reacts(_r: RuneData, _d: Vector3 = Vector3.ZERO, h: Hechizo = null) -> bool:
		return sa != null and h != null and h.elemento == "tierra"

	func carried_element() -> RuneData:
		return null


func montar(p_coca: Coca3D, p_pozas: Array, p_cano: Array, p_mundo: Node) -> void:
	coca = p_coca
	mundo = p_mundo
	name = "CocaSinAgua"
	for c in p_pozas:
		pozas.append(c as Vector2i)
	if not p_cano.is_empty():
		cano = p_cano[0] as Vector2i
		hay_cano = true
	for c in pozas:
		_montar_poza(c)
	if hay_cano:
		_montar_cano()


# ---------------------------------------------------------------------------------------------------------------------
#  Lo que pregunta y lo que manda la Coca
# ---------------------------------------------------------------------------------------------------------------------

func caliente(c: Vector2i) -> bool:
	return float(calor.get(c, 0.0)) > 0.0


## ¿Está bajando o subiendo el lago ahora mismo?
func moviendose() -> bool:
	return (tapon > 0.0 and nivel > 0.0) or (tapon <= 0.0 and nivel < 1.0)


func seca() -> bool:
	return nivel <= NIVEL_SECO


## Por qué está cerrada la poza `c` en lo que toca a este nodo: "calor", "seca" o "" (la losa la mira `Coca3D.poza_libre`).
func estado(c: Vector2i) -> String:
	if caliente(c):
		return "calor"
	if seca():
		return "seca"
	return ""


func calentar(c: Vector2i) -> void:
	if not pozas.has(c):
		return
	calor[c] = CALOR_S * calor_k
	calentadas += 1
	_vapor(c)
	PlayLog.event("coca_poza_caliente", {"celda": [c.x, c.y]})


func enfriar(c: Vector2i, con_vapor: bool = false) -> void:
	if not caliente(c):
		return
	calor.erase(c)
	enfriadas += 1
	if con_vapor:
		_vapor(c)


func taponar() -> void:
	if not hay_cano:
		return
	tapon = TAPON_S * tapon_k
	tapones += 1
	PlayLog.event("coca_cano_taponado", {})


## Tras vararse y volver al agua: todo como al principio (pozas frías, caño abierto; el lago sube solo).
func reiniciar() -> void:
	calor.clear()
	tapon = 0.0


# ---------------------------------------------------------------------------------------------------------------------
#  Marcha
# ---------------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	for c in calor.keys():
		calor[c] = float(calor[c]) - delta
		if float(calor[c]) <= 0.0:
			calor.erase(c)
	tapon = maxf(0.0, tapon - delta)
	var meta: float = 0.0 if tapon > 0.0 else 1.0
	nivel = move_toward(nivel, meta, delta / maxf(VACIAR_S if meta < nivel else LLENAR_S, 0.01))
	if not is_equal_approx(nivel, _nivel_puesto):
		_poner_nivel()
	_dibujar()


## El lago baja y sube DE VERDAD: se le pone el nivel a las casillas de agua del lago (las de las filas de las pozas hacia arriba, y la orilla inundada de la fase 2). Los huecos de la cola no.
func _poner_nivel() -> void:
	_nivel_puesto = nivel
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null or not Terreno3D.hay_mundo():
		return
	var y: float = Terreno3D.alto_agua - Terreno3D.LECHO_AGUA * 0.9 * (1.0 - nivel)
	for c in celdas_lago():
		sim.llenar_casilla(c, y)


func celdas_lago() -> Array[Vector2i]:
	var hasta: int = -1
	for p in pozas:
		hasta = maxi(hasta, p.y)
	var lista: Array[Vector2i] = []
	if not Terreno3D.hay_mundo():
		return lista
	for fy in range(Terreno3D.mapa.size()):
		for fx in range(Terreno3D.mapa[fy].length()):
			var c := Vector2i(fx, fy)
			var del_lago: bool = fy <= hasta or (coca != null and coca.inunda.has(c))
			if del_lago and Terreno3D.letra_de(c) == "~" and not Terreno3D.plataformas_tierra.has(c) and Terreno3D.altura_en(c) == 0:
				lista.append(c)
	return lista


func _vapor(c: Vector2i) -> void:
	var fx: Variant = mundo.get("_fx") if mundo != null and is_instance_valid(mundo) else null
	if fx is Vfx3D:
		(fx as Vfx3D).vapor(Coca3D._centro_agua(c) + Vector3(0, 0.3, 0))


# ---------------------------------------------------------------------------------------------------------------------
#  Las piezas en gris
# ---------------------------------------------------------------------------------------------------------------------

func _mat(color: Color, alfa: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alfa)
	m.roughness = 0.9
	if alfa < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _montar_poza(c: Vector2i) -> void:
	var cas: float = Terreno3D.casilla
	var p: Vector3 = Coca3D._centro_agua(c)
	var raiz := Node3D.new()
	raiz.name = "Poza_%d_%d" % [c.x, c.y]
	raiz.position = p
	add_child(raiz)
	# El aro de piedra: dónde está la poza, también fría.
	var aro := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = cas * 0.4
	toro.outer_radius = cas * 0.5
	aro.mesh = toro
	aro.position = Vector3(0, 0.04, 0)
	aro.scale = Vector3(1, 0.5, 1)
	var mat_aro: StandardMaterial3D = _mat(COLOR_PIEDRA)
	mat_aro.emission_enabled = true
	mat_aro.emission = COLOR_CALOR
	mat_aro.emission_energy_multiplier = 0.0
	aro.material_override = mat_aro
	raiz.add_child(aro)
	# El disco rojizo: el agua caliente.
	var disco := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = cas * 0.4
	cil.bottom_radius = cas * 0.4
	cil.height = 0.02
	disco.mesh = cil
	disco.position = Vector3(0, 0.03, 0)
	var mat_disco: StandardMaterial3D = _mat(COLOR_CALOR, 0.5)
	disco.material_override = mat_disco
	disco.visible = false
	raiz.add_child(disco)
	# El vapor: bolas claras que suben; cuánto suben es cuánto calor le queda.
	var vapor := CPUParticles3D.new()
	var bola := SphereMesh.new()
	bola.radius = 0.16
	bola.height = 0.32
	bola.radial_segments = 8
	bola.rings = 4
	bola.material = _mat(Color(0.92, 0.9, 0.88), 0.55)
	vapor.mesh = bola
	vapor.amount = 14
	vapor.lifetime = 1.6
	vapor.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	vapor.emission_sphere_radius = cas * 0.28
	vapor.direction = Vector3.UP
	vapor.spread = 8.0
	vapor.gravity = Vector3.ZERO
	vapor.initial_velocity_min = 1.2
	vapor.initial_velocity_max = 1.5
	vapor.scale_amount_min = 0.7
	vapor.scale_amount_max = 1.3
	vapor.emitting = false
	vapor.position = Vector3(0, 0.1, 0)
	raiz.add_child(vapor)
	# El mojón con su farol, detrás de la poza (hacia el fondo del lago): encendido = cerrada.
	var mojon := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(0.24, 1.5, 0.24)
	mojon.mesh = caja
	mojon.position = Vector3(0, 0.75, -cas * 0.68)
	mojon.material_override = _mat(COLOR_PIEDRA)
	raiz.add_child(mojon)
	var farol := MeshInstance3D.new()
	var cubo := BoxMesh.new()
	cubo.size = Vector3(0.4, 0.4, 0.4)
	farol.mesh = cubo
	farol.position = Vector3(0, 1.7, -cas * 0.68)
	var mat_farol: StandardMaterial3D = _mat(Color(0.2, 0.2, 0.22))
	mat_farol.emission_enabled = true
	mat_farol.emission = COLOR_FAROL
	mat_farol.emission_energy_multiplier = 0.0
	farol.material_override = mat_farol
	raiz.add_child(farol)
	# El volumen que reciben los hechizos.
	var zona := ZonaPoza.new()
	zona.sa = self
	zona.celda = c
	zona.name = "Zona"
	zona.monitoring = false
	zona.monitorable = true
	zona.collision_mask = 0
	zona.collision_layer = Lanzador3D.CAPA_REACTIVO
	var forma := CollisionShape3D.new()
	var cf := CylinderShape3D.new()
	cf.radius = cas * 0.42
	cf.height = 2.4
	forma.shape = cf
	zona.add_child(forma)
	zona.position = Vector3(0, (Terreno3D.alto_suelo - Terreno3D.alto_agua) + 0.7, 0)
	raiz.add_child(zona)
	_piezas[c] = {"aro": mat_aro, "disco": disco, "disco_mat": mat_disco, "vapor": vapor, "farol": mat_farol}


func cano_en() -> Vector3:
	return Terreno3D.centro_de(cano, Terreno3D.alto_agua) + Vector3(-Terreno3D.casilla * 0.1, 0.0, 0.0)


func _montar_cano() -> void:
	var cas: float = Terreno3D.casilla
	var raiz := Node3D.new()
	raiz.name = "Cano"
	raiz.position = cano_en()
	add_child(raiz)
	var boca := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(cas * 0.6, 0.6, cas * 0.6)
	boca.mesh = caja
	boca.position = Vector3(-cas * 0.2, 1.25, 0)
	boca.material_override = _mat(COLOR_PIEDRA)
	raiz.add_child(boca)
	_chorrito = MeshInstance3D.new()
	var agua := BoxMesh.new()
	agua.size = Vector3(0.16, 1.1, cas * 0.3)
	_chorrito.mesh = agua
	_chorrito.position = Vector3(cas * 0.14, 0.55, 0)
	_chorrito.material_override = _mat(COLOR_AGUA, 0.75)
	raiz.add_child(_chorrito)
	_tapon_nodo = MeshInstance3D.new()
	var bloque := BoxMesh.new()
	bloque.size = Vector3(cas * 0.3, 0.7, cas * 0.6)
	_tapon_nodo.mesh = bloque
	_tapon_nodo.position = Vector3(cas * 0.16, 1.2, 0)
	_mat_tapon = _mat(COLOR_TAPON)
	_tapon_nodo.material_override = _mat_tapon
	_tapon_nodo.visible = false
	raiz.add_child(_tapon_nodo)
	var zona := ZonaCano.new()
	zona.sa = self
	zona.name = "Zona"
	zona.monitoring = false
	zona.monitorable = true
	zona.collision_mask = 0
	zona.collision_layer = Lanzador3D.CAPA_REACTIVO
	var forma := CollisionShape3D.new()
	var cf := BoxShape3D.new()
	cf.size = Vector3(cas * 0.8, 2.4, cas * 0.9)
	forma.shape = cf
	zona.add_child(forma)
	zona.position = Vector3(0, (Terreno3D.alto_suelo - Terreno3D.alto_agua) + 0.7, 0)
	raiz.add_child(zona)


func _dibujar() -> void:
	for c in pozas:
		var pz: Dictionary = _piezas.get(c, {})
		if pz.is_empty():
			continue
		var k: float = clampf(float(calor.get(c, 0.0)) / maxf(CALOR_S * calor_k, 0.01), 0.0, 1.0)
		(pz["aro"] as StandardMaterial3D).emission_energy_multiplier = 2.2 * k
		var disco: MeshInstance3D = pz["disco"]
		disco.visible = k > 0.0
		(pz["disco_mat"] as StandardMaterial3D).albedo_color.a = 0.2 + 0.4 * k
		var vapor: CPUParticles3D = pz["vapor"]
		vapor.emitting = k > 0.0
		vapor.lifetime = maxf(0.25, VAPOR_ALTO * k / 1.35)             # sube a ~1,35 u/s: el alto de la columna es lo que le queda
		var cerrada: bool = coca != null and is_instance_valid(coca) and not coca.poza_libre(c)
		(pz["farol"] as StandardMaterial3D).emission_energy_multiplier = 3.5 if cerrada else 0.0
	if _tapon_nodo != null:
		var kt: float = clampf(tapon / maxf(TAPON_S * tapon_k, 0.01), 0.0, 1.0)
		_tapon_nodo.visible = kt > 0.0
		_tapon_nodo.scale = Vector3.ONE * (0.45 + 0.55 * kt)
		_chorrito.visible = kt <= 0.0
