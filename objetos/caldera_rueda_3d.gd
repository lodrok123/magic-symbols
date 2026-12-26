extends Molino3D

## LA CALDERA Y LA RUEDA (25/12/2026, lámina de Pablo T02b, Torre de Hedra). Sale del molinillo de vapor: `; pieza <id> molino <x> <y> vapor=si vacia=si`.
## La casilla de la pieza es la de la CALDERA (cobre sobre un horno de piedra apagado y vacía); la rueda de latón va dos casillas al ESTE, unida por un caño, y de ella
## sale una cadena hasta el muro este.
##   · A: agua a la caldera (se ve dentro) + fuego al horno, en cualquier orden → hierve ~1 s con vapor → la rueda gira y ya no para (la reja que la escuche se abre).
##   · B: una nube de vapor junto a la rueda (agua en el suelo y fuego encima) también la mueve.
##   · Fuego sin agua: el horno arde y no pasa nada. Agua sin fuego: está llena y nada más. Agua o fuego directos a la rueda: nada.
## Sin `class_name` (lo carga `puzle_piezas.gd` con preload). Hereda de `Molino3D` por el contrato (`girando`, `activo`); el dibujo y la lógica son propios.

const ARTE: String = "res://arte/gondemunde/%s.glb"
const RUEDA_DX: int = 2              ## casillas al este de la caldera (el caño del modelo mide justo eso)
const PARED_DX: int = 6              ## casillas al este hasta el muro donde acaba la cadena
const ALTO_EJE: float = 1.30
const T_HIERVE: float = 1.0
const W_GIRO: float = 2.2
const CADA_VAPOR: float = 0.35
const MOJADO_DURA: float = 20.0       ## s que cuenta como mojado el suelo junto a la rueda (lo que dura «mojada» en el suelo)

var llena: bool = false
var encendido: bool = false
var hirviendo_s: float = -1.0
var _agua: Node3D = null
var _ancla_vapor: Vector3 = Vector3(0.0, 2.05, 0.0)
var _ancla_fuego: Vector3 = Vector3(0.0, 0.20, 0.55)
var _t_mira: float = 0.0
var _t_humo: float = 0.0
var _mojado_s: float = 0.0           ## s que aún cuenta como mojado el suelo junto a la rueda


func _ready() -> void:
	monitoring = false
	monitorable = true
	collision_mask = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(Terreno3D.casilla * 1.04, 2.2, Terreno3D.casilla * 1.04)
	forma.shape = caja
	forma.position = Vector3(0.0, 1.1, 0.0)
	add_child(forma)
	# La caldera, el caño, la rueda y la cadena no se atraviesan andando; los hechizos les pasan por encima (`bajas`), salvo lo que para la propia caldera. Se pasa por el oeste.
	for dx in range(0, PARED_DX):
		var c: Vector2i = celda + Vector2i(dx, 0)
		if Terreno3D.letra_de(c) == "#":
			break
		Terreno3D.bloquear_celda(c)
		Terreno3D.bajas[c] = true
	_montar()
	if Mundo3D.actual != null:
		Mundo3D.actual.impacto.connect(_al_impacto)
	set_physics_process(true)


func _exit_tree() -> void:
	if Mundo3D.actual != null and Mundo3D.actual.impacto.is_connected(_al_impacto):
		Mundo3D.actual.impacto.disconnect(_al_impacto)


func _montar() -> void:
	var s: float = Terreno3D.casilla
	var cal: Node3D = _modelo("go_caldera")
	if cal == null:
		cal = _caldera_primitiva()
	add_child(cal)
	_agua = cal.find_child("agua", true, false) as Node3D
	if _agua != null:
		_agua.visible = false
	var fa := cal.find_child("fuego_ancla", true, false) as Node3D
	var va := cal.find_child("vapor_ancla", true, false) as Node3D
	if fa != null:
		_ancla_fuego = fa.position
	if va != null:
		_ancla_vapor = va.position
	var cano: Node3D = _modelo("go_cano")
	if cano == null:
		cano = _cano_primitivo()
	add_child(cano)
	var x_rueda: float = float(RUEDA_DX) * s
	var soporte: Node3D = _modelo("go_rueda_soporte")
	if soporte == null:
		soporte = _soporte_primitivo()
	soporte.position = Vector3(x_rueda, 0.0, 0.0)
	add_child(soporte)
	_rueda = Node3D.new()
	_rueda.name = "rueda"
	_rueda.position = Vector3(x_rueda, ALTO_EJE, 0.0)
	add_child(_rueda)
	var r: Node3D = _modelo("go_rueda")
	if r == null:
		r = _rueda_primitiva()
	_rueda.add_child(r)
	_cy = ALTO_EJE
	# La cadena: tramos de 1 u, el primero centrado a 1,45 u de la rueda, hasta el muro este (se solapan lo justo; nada se estira).
	var primero: float = x_rueda + 1.45
	var ultimo: float = float(_pared_dx()) * s - 0.5       # 25/12: el muro este de verdad (la caldera ya no está siempre a seis casillas)
	var n: int = maxi(1, int(ceil(ultimo - primero)) + 1)
	for i in range(n):
		var t: Node3D = _modelo("go_cadena")
		if t == null:
			t = _cadena_primitiva()
		t.position = Vector3(lerpf(primero, ultimo, float(i) / float(maxi(1, n - 1))), ALTO_EJE, 0.0)
		add_child(t)


## Casillas al este hasta el primer muro (como mucho PARED_DX).
func _pared_dx() -> int:
	for dx in range(RUEDA_DX, PARED_DX):
		if Terreno3D.letra_de(celda + Vector2i(dx, 0)) == "#":
			return dx
	return PARED_DX


func _modelo(nombre: String) -> Node3D:
	var ruta: String = ARTE % nombre
	if not ResourceLoader.exists(ruta):
		return null
	return (load(ruta) as PackedScene).instantiate() as Node3D


func _mat(color: Color, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = 0.55 if metal > 0.0 else 0.95
	return m


func _pieza_malla(padre: Node3D, malla: PrimitiveMesh, mat: Material, pos: Vector3, giro: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	malla.material = mat
	mi.mesh = malla
	mi.position = pos
	mi.rotation = giro
	padre.add_child(mi)
	return mi


func _cil(radio: float, alto: float, lados: int = 20) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = radio
	c.bottom_radius = radio
	c.height = alto
	c.radial_segments = lados
	return c


func _caj(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


## Respaldo: horno de piedra de 2,0 × 1,0 × 1,9 u con la boca al sur y caldera de cobre de 1,0 u de radio y 1,0 u de alto (labio a 2,02), con el disco `agua` a 1,86.
func _caldera_primitiva() -> Node3D:
	var n := Node3D.new()
	var piedra := _mat(Color(0.36, 0.40, 0.40))
	_pieza_malla(n, _caj(2.0, 1.0, 1.9), piedra, Vector3(0.0, 0.5, 0.0))
	_pieza_malla(n, _caj(0.8, 0.55, 0.06), _mat(Color(0.05, 0.04, 0.04)), Vector3(0.0, 0.35, 0.96))
	var cobre := _mat(Color(0.55, 0.27, 0.13), 0.7)
	_pieza_malla(n, _cil(0.95, 0.95, 24), cobre, Vector3(0.0, 1.48, 0.0))
	var labio := TorusMesh.new()
	labio.inner_radius = 0.86
	labio.outer_radius = 1.02
	_pieza_malla(n, labio, cobre, Vector3(0.0, 1.96, 0.0))
	var ag := _pieza_malla(n, _cil(0.86, 0.04, 24), _mat(Color(0.18, 0.52, 0.66), 0.2), Vector3(0.0, 1.97, 0.0))
	ag.name = "agua"
	return n


## Respaldo: tubo de cobre de 0,13 u de radio del costado de la caldera hasta x = 3,72 a 1,30 de alto.
func _cano_primitivo() -> Node3D:
	var n := Node3D.new()
	_pieza_malla(n, _cil(0.13, 2.8, 10), _mat(Color(0.55, 0.27, 0.13), 0.7), Vector3(2.32, ALTO_EJE, 0.0), Vector3(0.0, 0.0, PI * 0.5))
	return n


## Respaldo: basa de 1,9 × 0,2 × 1,2 u y dos pies hasta el eje (1,30).
func _soporte_primitivo() -> Node3D:
	var n := Node3D.new()
	var piedra := _mat(Color(0.30, 0.42, 0.40))
	_pieza_malla(n, _caj(1.9, 0.2, 1.2), piedra, Vector3(0.0, 0.1, 0.0))
	for x in [-0.75, 0.75]:
		_pieza_malla(n, _caj(0.3, 1.3, 0.5), piedra, Vector3(x, 0.75, 0.0))
	return n


## Respaldo: aro de latón de 1,12 u de radio con ocho palas y eje de 1,96 u a lo largo de X (gira en X).
func _rueda_primitiva() -> Node3D:
	var n := Node3D.new()
	var laton := _mat(Color(0.78, 0.58, 0.26), 0.8)
	var aro := TorusMesh.new()
	aro.inner_radius = 0.95
	aro.outer_radius = 1.12
	_pieza_malla(n, aro, laton, Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5))
	_pieza_malla(n, _cil(0.09, 1.96, 10), _mat(Color(0.22, 0.22, 0.24), 0.8), Vector3.ZERO, Vector3(0.0, 0.0, PI * 0.5))
	for k in range(8):
		var a: float = TAU * float(k) / 8.0
		_pieza_malla(n, _caj(0.42, 0.09, 1.0), laton, Vector3(0.0, sin(a) * 0.5, -cos(a) * 0.5), Vector3(a, 0.0, 0.0))
	return n


## Respaldo: tres eslabones de 0,3 × 0,07 × 0,05 u (1 u a lo largo de X).
func _cadena_primitiva() -> Node3D:
	var n := Node3D.new()
	var mat := _mat(Color(0.62, 0.48, 0.22), 0.85)
	for k in range(3):
		_pieza_malla(n, _caj(0.34, 0.11 if k % 2 == 0 else 0.04, 0.04 if k % 2 == 0 else 0.11), mat, Vector3((float(k) - 1.0) * 0.33, 0.0, 0.0))
	return n


## --- Hechizos: solo la caldera (y su horno). La rueda no tiene área: agua o fuego directos a ella no hacen nada. ---

func on_spell_hit(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo_lanzado: Hechizo = null) -> void:
	if rune_data == null:
		return
	var m: Dictionary = Materia.de(hechizo_lanzado if hechizo_lanzado != null else rune_data)
	if Materia.riega(m):
		llenar()
	elif Materia.calienta(m):
		encender()


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo_lanzado: Hechizo = null) -> bool:
	if rune_data == null:
		return false
	var m: Dictionary = Materia.de(hechizo_lanzado if hechizo_lanzado != null else rune_data)
	return (Materia.riega(m) and not llena) or (Materia.calienta(m) and not encendido)


func llenar() -> void:
	if llena:
		return
	llena = true
	if _agua != null:
		_agua.visible = true
	Sfx.play(self, "chapoteo")
	_probar_hervor()


func encender() -> void:
	if encendido:
		return
	encendido = true
	for dx in [-0.22, 0.22]:
		VfxReaccion3D.llama_vertical(self, _ancla_fuego + Vector3(dx, -0.12, 0.05), 0.22, 0.6, 0.8 if dx < 0.0 else 0.0)
	Sfx.play(self, "fuego_impacto")
	Sfx3D.ambiente(self, "fuego")
	_probar_hervor()


func _probar_hervor() -> void:
	if llena and encendido and hirviendo_s < 0.0 and not activo:
		hirviendo_s = T_HIERVE
		Sfx.play(self, "hundido_burbujas")
		_humear(_ancla_vapor, 1.3)


func _humear(p: Vector3, escala: float) -> void:
	VfxReaccion3D.vapor(self, p, escala)


func carried_element() -> RuneData:
	return null


func punto_activacion() -> Vector3:
	return to_global(Vector3(0.0, 1.0, 0.0))


## La cadena la pone la propia pieza: no hay que dibujar otra hasta la reja (`ConexionesPuzle3D`).
func enlazar(_destino: Node3D) -> void:
	pass


func _girar() -> void:
	if activo:
		return
	activo = true
	Sfx.play(self, "molino_eje")
	girando.emit(true)


## El suelo junto a la rueda: su casilla y las cuatro vecinas.
func _junto_a_la_rueda() -> Array:
	var c: Vector2i = celda + Vector2i(RUEDA_DX, 0)
	return [c, c + Vector2i(1, 0), c + Vector2i(-1, 0), c + Vector2i(0, 1), c + Vector2i(0, -1)]


## Mira si el suelo junto a la rueda está mojado (agua de la simulación o estado) y si ya hay una nube de vapor.
func _mirar_suelo() -> bool:
	var e = Terreno3D.estados
	var sim: AguaSim3D = Terreno3D.agua_sim
	var nube: bool = false
	for c in _junto_a_la_rueda():
		if (sim != null and sim.profundidad_casilla(c) >= 0.004) or (e != null and e.tiene(c, "mojada")):
			_mojado_s = MOJADO_DURA
		if e != null and e.tiene(c, "vapor"):
			nube = true
	return nube


## Fuego sobre el suelo mojado de junto a la rueda: hace nube (el agua de la simulación se evapora sin dejar estado «vapor»).
func _al_impacto(punto: Vector3, elemento: String, _radio: float) -> void:
	if elemento == "fuego" and not activo and _mojado_s > 0.0 and _junto_a_la_rueda().has(Terreno3D.celda_de(punto)):
		_mover_con_nube()


func _mover_con_nube() -> void:
	_humear(Vector3(float(RUEDA_DX) * Terreno3D.casilla, 0.5, 0.0), 1.4)
	Sfx.play(self, "siseo_apagado")
	_girar()


func _physics_process(delta: float) -> void:
	if hirviendo_s >= 0.0:
		hirviendo_s -= delta
		_t_humo -= delta
		if _t_humo <= 0.0:
			_t_humo = CADA_VAPOR
			_humear(_ancla_vapor, 1.0)
		if hirviendo_s < 0.0:
			_girar()
	_t_mira += delta
	_mojado_s = maxf(_mojado_s - delta, 0.0)
	if not activo and _t_mira >= 0.2:
		_t_mira = 0.0
		if _mirar_suelo():
			_mover_con_nube()
	velocidad = move_toward(velocidad, W_GIRO if activo else 0.0, delta * 1.8)
	if _rueda != null and velocidad != 0.0:
		_rueda.rotate_object_local(Vector3.RIGHT, velocidad * delta)
		if llena and encendido:
			_t_humo -= delta
			if _t_humo <= 0.0:
				_t_humo = 1.2
				_humear(_ancla_vapor, 0.7)
