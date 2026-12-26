extends Area3D

## LA LENGUA (25/12/2026): el cerrojo de una reja. `; pieza <id> lengua <x> <y> tipo=pez|cuenco reja=<id> [dura=7] [pide=1.6] [cabe=3.0] [fuga=0.25] [resto=0.35] [flag=…]`
## Un pilar en su casilla (la de al lado y un paso por delante de la reja) del que sale una barra de bronce que cruza por delante de la puerta.
## Es SOLO la condición (`suelta` / `echada`): no abre la reja; eso lo dicen las reglas.
##   · pez: fría, la barra no se mueve. El calor la ablanda `dura` s (otro golpe rearma); la barra se retira y vuelve al enfriarse. Agua o frío mientras
##     está blanda: se endurece al momento, con vapor.
##   · cuenco: guarda agua (u³), pierde `fuga` por segundo. Con `pide` o más la barra se retira; vuelve por debajo de `pide - HISTERESIS`. El fuego evapora.
##     La raja está por encima del fondo: siempre queda `resto` u³ de agua (tras el playtest del 25/12: vacío parecía un pebetero y Pablo le tiró fuego).
## La barra acompaña antes de soltarse: la del cuenco se levanta a medias según sube el agua y la de la pez vuelve a asomar en los últimos `T_AVISO` s.
## La acción `fijar` la deja retirada para siempre (y pone `flag`, si tiene); con `flag` ya puesta al montar, nace así.
## El modelo sale hacia +X: si la reja está a la izquierda se gira 180° (nunca escala negativa).
## Sin `class_name` (lo carga `puzle_piezas.gd` con preload).

signal cambio(suelta: bool)

const MODELOS: Dictionary = {"pez": "res://arte/gondemunde/go_cerrojo_pez.glb", "cuenco": "res://arte/gondemunde/go_cerrojo_cuenco.glb"}
const RETIRA_X: float = -1.35            ## u que se mete la barra (X local)
const T_BARRA: float = 0.35
const T_AVISO: float = 2.0               ## s antes de endurecerse: la barra de la pez ya vuelve
const K_AVISO: float = 0.5               ## lo metida que sigue justo antes de cerrar
const K_PARCIAL: float = 0.5             ## lo que se levanta la del cuenco justo antes de soltarse
const PALANCA_X: float = 0.66           ## cuenco: eje de la palanca (el soporte de bronce del borde); la barra se LEVANTA, no se mete (atravesaría el agua)
const PALANCA_GIRO: float = 1.22         ## rad
const HISTERESIS: float = 0.15           ## u³
const EVAPORA: float = 0.6               ## u³ que quita un golpe de fuego al cuenco
const BAJA_PEZ: float = 0.12             ## u que se hunde la pez blanda
const C_PEZ_FRIA: Color = Color(0.045, 0.038, 0.035)
const C_PEZ_CALIENTE: Color = Color(0.86, 0.2, 0.04)      ## rojo anaranjado, nunca amarillo
const C_PEZ_EMISION: Color = Color(0.95, 0.24, 0.03)
const CUENCO_R: float = 0.48             ## radio del disco de agua (el interior del cuenco es de 0,50)
const AGUA_Y0: float = 0.73
const AGUA_Y1: float = 1.07              ## lleno (`cabe`): justo bajo el borde (1,10)
const FLOTA_Y0: float = 0.74
const FLOTA_Y1: float = 1.05

var celda: Vector2i = Vector2i.ZERO
var tipo: String = "pez"
var reja_celda: Vector2i = Vector2i.ZERO
var dura: float = 7.0
var pide: float = 1.6
var cabe: float = 3.0
var fuga: float = 0.25
var resto: float = 0.35                  ## cuenco: u³ por debajo de la raja, que no se escapan
var flag: String = ""
var suelta: bool = false                 ## la barra está retirada
var fijada: bool = false                 ## retirada para siempre: ya no reacciona
var volumen: float = 0.0                 ## cuenco: u³ de agua
var blanda: float = 0.0                  ## pez: s que le quedan de blanda

var _modelo: Node3D = null
var _barra: Node3D = null
var _barra_x0: float = 0.0
var _barra_y0: float = 0.0
var _barra_k: float = 0.0                ## 0 cruza la puerta, 1 retirada
var _pez: Node3D = null
var _pez_y0: float = 0.0
var _mat_pez: StandardMaterial3D = null
var _flotador: Node3D = null
var _agua: MeshInstance3D = null
var _mat_gota: StandardMaterial3D = null
var _t_gota: float = 0.0


## El agua que echa un golpe de `h` (u³): la misma cuenta que `HechizoVivo._materia_liquido`.
static func agua_de(h: Hechizo) -> float:
	var v: float = Sigils.VOLUMEN_AGUA_BASE_V2
	if h != null and not h.toque:
		v = Sigils.volumen_agua_v2(h.geo())
	return v * pow(Terreno3D.casilla, 3.0) * HechizoVivo.FACTOR_AGUA_HECHIZO


## Una gota (o astilla) que cae de `desde` a la altura `hasta_y` (coordenadas de `padre`) y se va.
static func gota(padre: Node3D, desde: Vector3, hasta_y: float, mat: Material, radio: float = 0.035) -> void:
	var m := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = radio
	e.height = radio * 2.6
	e.radial_segments = 6
	e.rings = 3
	m.mesh = e
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = desde
	padre.add_child(m)
	var tw: Tween = m.create_tween()
	tw.tween_property(m, "position:y", hasta_y, sqrt(maxf(desde.y - hasta_y, 0.05) / 4.9)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(m.queue_free)


func preparar(p_celda: Vector2i, p: Dictionary, p_reja_celda: Vector2i) -> void:
	celda = p_celda
	reja_celda = p_reja_celda
	tipo = String(p.get("tipo", "pez"))
	dura = maxf(float(p.get("dura", 7.0)), 0.1)
	pide = float(p.get("pide", 1.6))
	cabe = maxf(float(p.get("cabe", 3.0)), pide)
	fuga = maxf(float(p.get("fuga", 0.25)), 0.0)
	resto = clampf(float(p.get("resto", 0.35)), 0.0, pide * 0.5)
	flag = String(p.get("flag", ""))
	if tipo == "cuenco":
		volumen = resto
	fijada = flag != "" and Flags.i().tiene(flag)
	suelta = fijada
	position = Terreno3D.centro_de(celda, Terreno3D.y_pies(celda))


func _ready() -> void:
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	add_to_group(HechizoVivo.GRUPO_TOCABLE)      # el toque, el muro y las zonas golpean por casillas
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(1.1, 1.5, 1.1)
	forma.shape = caja
	forma.position = Vector3(0.0, 0.75, 0.0)
	add_child(forma)
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = Lanzador3D.CAPA_SOLIDO
	cuerpo.collision_mask = 0
	var fs := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 0.55
	cil.height = 1.2
	fs.shape = cil
	fs.position.y = 0.6
	cuerpo.add_child(fs)
	add_child(cuerpo)
	_dibujar()
	Terreno3D.bloquear_celda(celda, self)


func _exit_tree() -> void:
	Terreno3D.liberar_celda(celda)


func _dibujar() -> void:
	var ruta: String = String(MODELOS.get(tipo, MODELOS["pez"]))
	if ResourceLoader.exists(ruta):
		_modelo = (load(ruta) as PackedScene).instantiate() as Node3D
	if _modelo == null:
		_modelo = _respaldo()
	_modelo.name = "Modelo"
	add_child(_modelo)
	if reja_celda.x < celda.x:
		_modelo.rotation.y = PI
	_barra = _modelo.find_child("lengua", true, false) as Node3D
	if _barra != null:
		_barra_x0 = _barra.position.x
		_barra_y0 = _barra.position.y
		if suelta:
			_mover_barra(1.0)
	_mat_gota = StandardMaterial3D.new()
	_mat_gota.roughness = 0.3
	if tipo == "pez":
		_mat_gota.albedo_color = C_PEZ_CALIENTE
		_mat_gota.emission_enabled = true
		_mat_gota.emission = C_PEZ_EMISION
		_mat_gota.emission_energy_multiplier = 0.6
		_pez = _modelo.find_child("pez", true, false) as Node3D
		if _pez != null:
			_pez_y0 = _pez.position.y
			_mat_pez = StandardMaterial3D.new()
			var mallas: Array = _pez.find_children("*", "MeshInstance3D", true, false)
			if _pez is MeshInstance3D:
				mallas.append(_pez)
			for n in mallas:
				(n as MeshInstance3D).material_override = _mat_pez
		_pintar_pez()
		return
	_mat_gota.albedo_color = Color(0.45, 0.68, 0.9, 0.85)
	_mat_gota.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flotador = _modelo.find_child("flotador", true, false) as Node3D
	_agua = MeshInstance3D.new()
	_agua.name = "Agua"
	var disco := CylinderMesh.new()
	disco.top_radius = CUENCO_R
	disco.bottom_radius = CUENCO_R
	disco.height = 0.02
	_agua.mesh = disco
	_agua.material_override = AcueductoMeshy.material_agua(true)        # el agua aprobada, como el cubo
	_modelo.add_child(_agua)
	_pintar_agua()


## Sin el .glb: pilar, barra y lo suyo, con las medidas del modelo.
func _respaldo() -> Node3D:
	var raiz := Node3D.new()
	var piedra := _mat(Color(0.45, 0.43, 0.39))
	var bronce := _mat(Color(0.62, 0.45, 0.25))
	bronce.metallic = 0.6
	var y_barra: float = 0.98 if tipo == "pez" else 0.55
	var alto_pilar: float = 1.2 if tipo == "pez" else 0.72
	var pilar := _caja(Vector3(0.7, alto_pilar, 0.7), piedra)
	pilar.position.y = alto_pilar * 0.5
	raiz.add_child(pilar)
	var barra := Node3D.new()
	barra.name = "lengua"
	barra.position = Vector3(0.0, y_barra, 0.0)
	var hierro := _caja(Vector3(2.25, 0.14, 0.14), bronce)
	hierro.position = Vector3(1.125, 0.0, 0.42)
	barra.add_child(hierro)
	raiz.add_child(barra)
	if tipo == "pez":
		var pez := Node3D.new()
		pez.name = "pez"
		pez.position = Vector3(0.4, y_barra, 0.42)
		var bola := MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 0.26
		esf.height = 0.42
		bola.mesh = esf
		pez.add_child(bola)
		raiz.add_child(pez)
		return raiz
	for i in range(14):
		var a: float = TAU * float(i) / 14.0
		var duela := _caja(Vector3(0.24, 0.38, 0.05), piedra)
		duela.position = Vector3(cos(a) * 0.53, 0.91, sin(a) * 0.53)
		duela.rotation.y = -a + PI * 0.5
		raiz.add_child(duela)
	var flotador := Node3D.new()
	flotador.name = "flotador"
	flotador.position = Vector3(0.0, FLOTA_Y0, 0.0)
	flotador.add_child(_caja(Vector3(0.24, 0.12, 0.24), _mat(Color(0.56, 0.38, 0.22))))
	raiz.add_child(flotador)
	return raiz


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


func _caja(tam: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	m.mesh = b
	m.material_override = mat
	return m


func _pintar_pez() -> void:
	var k: float = sqrt(clampf(blanda / dura, 0.0, 1.0))
	if _mat_pez != null:
		_mat_pez.albedo_color = C_PEZ_FRIA.lerp(C_PEZ_CALIENTE, k)
		_mat_pez.roughness = lerpf(0.98, 0.35, k)
		_mat_pez.emission_enabled = k > 0.001
		_mat_pez.emission = C_PEZ_EMISION
		_mat_pez.emission_energy_multiplier = 1.1 * k
	if _pez != null:
		_pez.position.y = _pez_y0 - BAJA_PEZ * k


func _pintar_agua() -> void:
	var k: float = clampf(volumen / cabe, 0.0, 1.0)
	if _agua != null:
		_agua.visible = volumen > 0.01
		_agua.position.y = lerpf(AGUA_Y0, AGUA_Y1, k)
	if _flotador != null:
		_flotador.position.y = lerpf(FLOTA_Y0, FLOTA_Y1, k)


func _poner_suelta(si: bool) -> void:
	if suelta == si:
		return
	suelta = si
	Sfx.play(self, "mecanismo_asienta")
	cambio.emit(si)


## Dónde debe estar la barra ahora mismo (0 cruza la puerta, 1 retirada).
func _meta_barra() -> float:
	if fijada:
		return 1.0
	if tipo == "pez":
		return lerpf(K_AVISO, 1.0, clampf(blanda / T_AVISO, 0.0, 1.0)) if suelta else 0.0
	if suelta:
		return 1.0
	return K_PARCIAL * clampf((volumen - resto) / maxf(pide - resto, 0.01), 0.0, 1.0)


## La barra a medio camino: la de la pez se mete en su caja; la del cuenco sube como una palanca que empuja el flotador.
func _mover_barra(k: float) -> void:
	_barra_k = k
	if tipo == "pez":
		_barra.position.x = _barra_x0 + RETIRA_X * k
		return
	var a: float = PALANCA_GIRO * k
	_barra.rotation.z = a
	_barra.position.x = _barra_x0 + PALANCA_X * (1.0 - cos(a))
	_barra.position.y = _barra_y0 - PALANCA_X * sin(a)


## Acción `fijar`: retirada para siempre.
func fijar() -> void:
	if fijada:
		return
	fijada = true
	blanda = 0.0
	if flag != "":
		Flags.i().poner(flag)
	_pintar_pez()
	_poner_suelta(true)


func _physics_process(delta: float) -> void:
	if _barra != null:
		var meta: float = _meta_barra()
		if not is_equal_approx(_barra_k, meta):
			_mover_barra(move_toward(_barra_k, meta, delta / T_BARRA))
	_t_gota -= delta
	if tipo == "pez":
		if blanda <= 0.0:
			return
		blanda = maxf(0.0, blanda - delta)
		_pintar_pez()
		if blanda > 0.0 and _t_gota <= 0.0:
			_t_gota = 0.6
			gota(_modelo, Vector3(randf_range(0.2, 0.55), 0.8, 0.45), 0.03, _mat_gota, 0.045)
		if blanda <= 0.0 and not fijada:
			_poner_suelta(false)
		return
	if volumen <= resto:
		return
	volumen = maxf(resto, volumen - fuga * delta)
	_pintar_agua()
	if _t_gota <= 0.0 and fuga > 0.0:
		_t_gota = 0.35
		gota(_modelo, Vector3(0.0, 0.8, 0.56), 0.03, _mat_gota)
	_mirar_nivel()


func _mirar_nivel() -> void:
	if fijada:
		return
	if volumen >= pide - 0.0001:
		_poner_suelta(true)
	elif volumen < pide - HISTERESIS:
		_poner_suelta(false)


func _anadir(u3: float) -> void:
	volumen = minf(cabe, volumen + u3)
	_pintar_agua()
	_mirar_nivel()


func _vapor(y: float, esc: float) -> void:
	if get_parent() is Node3D:
		VfxReaccion3D.vapor(get_parent() as Node3D, global_position + Vector3(0.0, y, 0.0), esc)


## --- Contrato con los hechizos ---

func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if not spell_reacts(rune_data, direccion, hechizo):
		return
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if tipo == "pez":
		if Materia.calienta(m):
			blanda = dura
			_t_gota = 0.2
			_pintar_pez()
			_poner_suelta(true)
		else:
			blanda = 0.0
			_pintar_pez()
			_vapor(1.0, 1.1)
			Sfx.play(self, "siseo_apagado")
			_poner_suelta(false)
		return
	if Materia.calienta(m):
		volumen = maxf(0.0, volumen - EVAPORA)
		_pintar_agua()
		_vapor(1.15, 0.9)
		Sfx.play(self, "siseo_apagado")
		_mirar_nivel()
	else:
		_anadir(agua_de(hechizo))
		Sfx.play(self, "agua_impacto")


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if rune_data == null or fijada:
		return false
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if tipo == "pez":
		return Materia.calienta(m) or (blanda > 0.0 and (Materia.riega(m) or Materia.enfria(m)))
	if Materia.calienta(m):
		return volumen > 0.0
	return Materia.riega(m)


## El haz de agua sostenido llena el cuenco de forma continua, como al cubo (`Lanzador3D._llenar_con_haz`).
func llenar_chorro(segundos: float, elemento: String) -> void:
	if tipo == "cuenco" and elemento == "agua" and not fijada:
		_anadir(Hechizo.HAZ_AGUA_U3_S * segundos)


func carried_element() -> RuneData:
	return null


func nivel_altura() -> int:
	return 1


func punto_activacion() -> Vector3:
	return to_global(Vector3(0.0, 1.0, 0.0))
