extends "res://objetos/compuerta_3d.gd"

## LA COMPUERTA DE GUILLOTINA (25/12/2026): `; pieza <id> compuerta <x> <y> modelo=guillotina abierta=si`
## El tablero cuelga de una soga. El fuego la quema (`T_ARDE` s ardiendo a la vista; el agua en ese rato la salva) y el tablero cae de golpe: la
## compuerta se cierra y no vuelve a subir. Mientras está abierta y pasa agua, se oye correr.
## Cualquier otro golpe la BALANCEA y tensa la soga, sin cambiar nada (playtest del 25/12: tres haces de agua al tablero y no contestaba).
## Sin `class_name` (lo carga `puzle_piezas.gd` con preload).

const MODELO_GUILLOTINA: String = "res://arte/gondemunde/go_guillotina.glb"
const T_ARDE: float = 0.8
const T_CAIDA: float = 0.25
const T_BALANCEO: float = 1.1
const GIRO_BALANCEO: float = 0.13        ## rad
const Y_CUELGUE: float = 2.35            ## de dónde cuelga la soga
const BAJA_U: float = 1.25               ## lo que baja `hoja` (modelada abierta)

var soga_entera: bool = true

var _hoja: Node3D = null
var _hoja_y0: float = 0.0
var _soga: Node3D = null
var _reposo: Dictionary = {}             ## nodo -> transform en reposo (hoja y soga)
var _tw_bal: Tween = null
var _t_arde: float = -1.0
var _llamas: Array = []
var _corriente: AudioStreamPlayer3D = null
var _t_sin: float = 0.0


func _ready() -> void:
	if not abierta:
		soga_entera = false
	super._ready()
	collision_layer = Lanzador3D.CAPA_REACTIVO if soga_entera else 0
	if soga_entera:
		add_to_group(HechizoVivo.GRUPO_TOCABLE)
		# Abierta, la casilla es cauce hondo y las flechas vuelan a ras del LECHO: la caja de la compuerta (desde el suelo) les quedaba por encima.
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(Terreno3D.casilla * 0.9, Terreno3D.ALTO_NIVEL, Terreno3D.casilla * 0.9)
		forma.shape = caja
		forma.position.y = -Terreno3D.ALTO_NIVEL * 0.5
		add_child(forma)
	elif _soga != null:
		_soga.visible = false
	set_process(true)


func _dibujar() -> void:
	var vis: Node3D = null
	if ResourceLoader.exists(MODELO_GUILLOTINA):
		vis = (load(MODELO_GUILLOTINA) as PackedScene).instantiate() as Node3D
	if vis == null:
		vis = _respaldo()
	vis.name = "Guillotina"
	if not vertical:
		vis.rotation.y = PI * 0.5        # el modelo tiene el agua corriendo en X
	add_child(vis)
	_hoja = vis.find_child("hoja", true, false) as Node3D
	_soga = vis.find_child("soga", true, false) as Node3D
	if _hoja != null:
		_hoja_y0 = _hoja.position.y
	for n in [_hoja, _soga]:
		if n != null:
			_reposo[n] = (n as Node3D).transform


## Sin el .glb: dos postes, un dintel, el tablero arriba y la soga.
func _respaldo() -> Node3D:
	var raiz := Node3D.new()
	var madera := StandardMaterial3D.new()
	madera.albedo_color = C_ESCLUSA_MADERA
	var poste := StandardMaterial3D.new()
	poste.albedo_color = C_ESCLUSA_LISTON
	var cuerda := StandardMaterial3D.new()
	cuerda.albedo_color = Color(0.62, 0.47, 0.28)
	var ancho: float = Terreno3D.casilla * 0.96
	for z in [-ancho * 0.5 + 0.12, ancho * 0.5 - 0.12]:
		_bloque(raiz, Vector3(0.3, 2.4, 0.22), Vector3(0.0, 1.2, z), poste)
	_bloque(raiz, Vector3(0.34, 0.2, ancho), Vector3(0.0, 2.45, 0.0), poste)
	var hoja := Node3D.new()
	hoja.name = "hoja"
	raiz.add_child(hoja)
	_bloque(hoja, Vector3(0.2, 1.3, ancho - 0.5), Vector3(0.0, 1.45, 0.0), madera)
	var soga := Node3D.new()
	soga.name = "soga"
	raiz.add_child(soga)
	_bloque(soga, Vector3(0.07, 0.3, 0.07), Vector3(0.0, 2.25, 0.0), cuerda)
	return raiz


func _bloque(padre: Node3D, tam: Vector3, pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	m.mesh = b
	m.material_override = mat
	m.position = pos
	padre.add_child(m)


func hoja_de_piedra() -> bool:
	return false


func hoja_de_madera() -> bool:
	return false


func _aplicar(animar: bool) -> void:
	super._aplicar(animar)
	if _hoja == null:
		return
	var y: float = _hoja_y0 if abierta else _hoja_y0 - BAJA_U
	if animar and is_inside_tree():
		var tw: Tween = create_tween()
		tw.tween_property(_hoja, "position:y", y, T_CAIDA).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(_golpe_caida)
	else:
		_hoja.position.y = y


func _golpe_caida() -> void:
	if get_parent() is Node3D:
		VfxPuzle3D.polvo(get_parent() as Node3D, global_position + Vector3(0.0, 0.1, 0.0), 0.9)
	Sfx.play(self, "golpe_sordo")


func abrir() -> void:
	if soga_entera:
		super.abrir()


## El tablero y su soga se mecen desde el dintel y se paran.
func _balancear() -> void:
	_parar_balanceo()
	_tw_bal = create_tween()
	_tw_bal.tween_method(func(k: float) -> void: _girar_colgado(GIRO_BALANCEO * sin(k * TAU * 2.0) * (1.0 - k)), 0.0, 1.0, T_BALANCEO)
	Sfx.play(self, "tronco_cruje")


func _parar_balanceo() -> void:
	if _tw_bal != null:
		_tw_bal.kill()
		_tw_bal = null
	_girar_colgado(0.0)


func _girar_colgado(a: float) -> void:
	var eje := Vector3(0.0, Y_CUELGUE, 0.0)
	var giro := Transform3D(Basis(Vector3.BACK, a), eje) * Transform3D(Basis.IDENTITY, -eje)
	for n in _reposo:
		(n as Node3D).transform = giro * (_reposo[n] as Transform3D)


## Cerrarla (el fuego o una regla) es romper la soga: el tablero cae y no vuelve.
func cerrar() -> void:
	if not abierta:
		return
	soga_entera = false
	_parar_balanceo()
	_apagar_llamas()
	_t_arde = -1.0
	collision_layer = 0
	if is_in_group(HechizoVivo.GRUPO_TOCABLE):
		remove_from_group(HechizoVivo.GRUPO_TOCABLE)
	if _soga != null:
		_soga.visible = false
	super.cerrar()


func _apagar_llamas() -> void:
	for l in _llamas:
		if is_instance_valid(l):
			l.call("morir")
	_llamas.clear()


func _physics_process(delta: float) -> void:
	if _t_arde < 0.0:
		return
	_t_arde += delta
	if _t_arde >= T_ARDE:
		cerrar()


## El agua corriendo, mientras pase agua por el hueco (sin tope de tiempo: se calla cuando no hay corriente y vuelve si la hay).
func _process(delta: float) -> void:
	var sim: AguaSim3D = Terreno3D.agua_sim
	var v: float = sim.corriente_en(global_position).length() if abierta and sim != null else 0.0
	if v >= CORRIENTE_QUIETA:
		_t_sin = 0.0
		if _corriente == null or not is_instance_valid(_corriente):
			_corriente = Sfx3D.ambiente(self, "agua")
	else:
		_t_sin += delta
	if _corriente == null or not is_instance_valid(_corriente):
		return
	var fuerza: float = clampf(v / CORRIENTE_PLENA, 0.0, 1.0)
	_corriente.volume_db = lerpf(_corriente.volume_db, lerpf(-30.0, DB_AGUA, fuerza), clampf(delta * 3.0, 0.0, 1.0))
	if _t_sin >= T_SILENCIO or not abierta:
		Sfx3D.parar(_corriente)
		_corriente = null


## --- Contrato con los hechizos ---

func on_spell_hit(rune_data: RuneData, direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if not spell_reacts(rune_data, direccion, hechizo):
		if rune_data != null and soga_entera and abierta and _t_arde < 0.0 and (_tw_bal == null or not _tw_bal.is_running()):
			_balancear()
		return
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if Materia.calienta(m):
		_t_arde = 0.0
		for y in [2.15, 2.3]:
			_llamas.append(VfxReaccion3D.llama_vertical(self, Vector3(0.0, y, 0.0), 0.16, 0.45, 0.6 if y < 2.2 else 0.0))
		Sfx.play(self, "fuego_impacto")
	else:
		_t_arde = -1.0
		_apagar_llamas()
		if get_parent() is Node3D:
			VfxReaccion3D.vapor(get_parent() as Node3D, global_position + Vector3(0.0, 2.2, 0.0), 0.8)
		Sfx.play(self, "siseo_apagado")


func spell_reacts(rune_data: RuneData, _direccion: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if rune_data == null or not soga_entera or not abierta:
		return false
	var m: Dictionary = Materia.de(hechizo if hechizo != null else rune_data)
	if Materia.calienta(m):
		return _t_arde < 0.0
	return _t_arde >= 0.0 and (Materia.riega(m) or Materia.enfria(m))
