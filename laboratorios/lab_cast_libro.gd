extends Node3D
## MODO CASTEO CON LIBRO del LabVfxComparativa3D (9/12, Pablo: «mira el concepto para la nueva animación de cast; revísala y haz las 3 variantes»; vídeo de Kling
## kling_20261209_VIDEO_Fixed_came_4157_0.mp4). No es un lab nuevo: Ctrl+L dentro del lab de VFX, o LAB_CAST_LIBRO.cmd, que lo abre ya puesto.
## 9/12 (Pablo: «enlázalos con los hechizos»): la coreografía del cuerpo y del libro está en `jugador/casteo_libro_3d.gd` (CasteoLibro3D), la MISMA que usa el juego;
## aquí quedan las teclas, la cámara y los efectos de muestra de cada variante (en el juego sale el hechizo de verdad):
##   1 FRENTE (fuego)  la bola nace en la punta del dedo y sale volando.
##   2 ARRIBA (agua)   del dedo sube un chorro de agua (el haz del toy de agua, de pie); al bajar el brazo se rompe en gotas.
##   3 SUELO (tierra)  el índice toca el suelo: círculo rúnico (del componente) y púas de tierra alrededor.
## Con el proceso del juego: ESPACIO (1.ª) = apuntar · ESPACIO (2.ª) = soltar · Intro = todo seguido · Retroceso = cancelar.
## Los tiempos y posiciones del gesto son las `static var` de CasteoLibro3D (valen para el juego); las de aquí, solo para los efectos de muestra.

const NOMBRE: String = "CastLibro"
const RUTA: String = "res://laboratorios/lab_cast_libro.gd"
const ARG: String = "cast-libro"

const VARIANTES: Array = ["frente", "arriba", "suelo"]
const ELEMENTO: Dictionary = {"frente": "fuego", "arriba": "agua", "suelo": "tierra"}
const LENTAS: Array = [1.0, 0.25, 0.1]

static var RITMO_VIDEO: float = 3.0       ## «ritmo vídeo»: todo más lento, como el concepto de Kling (unos 3 s por variante)
static var N_PUAS: int = 6
static var CHORRO_LARGO: float = 1.3       ## arriba: largo del chorro de agua que sale del dedo, en alturas de la jugadora
static var CHORRO_RADIO: float = 0.05      ## arriba: radio del chorro donde se abre (en el dedo es el del haz del toy)
static var CHORRO_VIDA: float = 0.8        ## arriba: s que se sostiene el chorro entero (sin contar lo que tarda en salir y en romperse en gotas)
static var RADIO_CARGA: float = 0.06      ## radio final de la carga en la punta del dedo, en alturas (la del juego es 0,12 m)

var _lab: Node3D = null
var _c: CasteoLibro3D = null               ## el gesto (el mismo del juego)
var variante_i: int = 0
var ritmo_video: bool = false
var lenta_i: int = 0
var pausa: bool = false
var _auto_soltar: float = -1.0            ## Intro: s que se queda en el bucle antes de soltar solo
var _carga: Node3D = null
var _chorro: Node3D = null                 ## arriba: el chorro de agua, que sigue al dedo hasta que baja el brazo
var fase: String:                          ## quieto · apuntar · soltar · volver (la del gesto)
	get:
		return _c.fase if _c != null else "quieto"
var ultimo: Dictionary:
	get:
		return _c.ultimo if _c != null else {}


# ------------------------------------------------------------------ desde el lab ------------------------------------------------------------------

static func alternar(lab: Node3D) -> Node:
	var m: Node = lab.get_node_or_null(NOMBRE)
	if m != null:
		m.call("quitar")
		return null
	return poner(lab)


static func poner(lab: Node3D) -> Node:
	var m: Node3D = (load(RUTA) as GDScript).new()
	m.name = NOMBRE
	m.set("_lab", lab)
	lab.add_child(m)
	return m


static func de(lab: Node3D) -> Node:
	return lab.get_node_or_null(NOMBRE)


static func texto(lab: Node3D) -> String:
	var m: Node = de(lab)
	if m == null:
		return "\nCtrl+L MODO CASTEO CON LIBRO (concepto del 9/12: frente, arriba, suelo)"
	return String(m.call("texto_modo"))


# ------------------------------------------------------------------ montaje ------------------------------------------------------------------

func _ready() -> void:
	var pj: Pj3D = _pj()
	if pj == null:
		return
	_c = CasteoLibro3D.new()
	_c.name = "Gesto"
	add_child(_c)
	if not _c.preparar(pj):
		_c.queue_free()
		_c = null
		return
	_c.carga_empieza.connect(_empezar_carga)
	_c.nace.connect(_al_nacer)
	_c.guarda.connect(_cortar_chorro)
	_c.termino.connect(_al_terminar)
	# Cámara libre de tres cuartos, como el vídeo.
	var camaras: Array = _lab.get("CAMARAS")
	_lab.call("poner_camara", camaras.find("libre"))
	_lab.set("_orb_dist", 1.6)
	_mirar_al_frente()
	var d: Vector3 = _dir()
	_lab.set("_orb_yaw", atan2(d.x, d.z) + 0.75)           # de frente, un poco ladeada (se ven el libro y el dedo); la cámara está en foco + (sin, ·, cos) × dist
	_lab.set("_orb_pitch", 0.25)
	_lab.set("_orb_pan", Vector3(0, -0.4, 0))              # el foco del lab está a 0,9 m (por encima de la cabeza: mide 1 m)


## La jugadora del lab mira a +Z hasta que anda, y `_dir` empieza en −Z: se la gira hacia `_dir` (como hace el lab al andar), para que libro, dedo y hechizo vayan al frente.
func _mirar_al_frente() -> void:
	var pj: Pj3D = _pj()
	if pj == null:
		return
	pj.look_at(pj.global_position + _dir(), Vector3.UP)
	pj.rotate_y(PI)                                         # los modelos miran a +Z


func quitar() -> void:
	Engine.time_scale = 1.0
	_lab.set("_orb_pan", Vector3.ZERO)
	_cortar_chorro()
	_quitar_carga()
	if _c != null:
		_c.quitar()
	_al_terminar()
	queue_free()


# ------------------------------------------------------------------ datos ------------------------------------------------------------------

func variante() -> String:
	return String(VARIANTES[variante_i])


func elemento() -> String:
	return String(ELEMENTO[variante()])


func _pj() -> Pj3D:
	return _lab.get("_pj") as Pj3D


func _dir() -> Vector3:
	var d: Vector3 = _lab.get("_dir")
	d.y = 0.0
	return d.normalized() if d.length() > 0.001 else Vector3.FORWARD


func _alto() -> float:
	var pj: Pj3D = _pj()
	return pj.alto_modelo() * pj.scale.y if pj != null else 1.0


func punta_dedo() -> Vector3:
	return _c.punta_dedo() if _c != null else Vector3.ZERO


func _escala_tiempo() -> float:
	return RITMO_VIDEO if ritmo_video else 1.0


# ------------------------------------------------------------------ teclas ------------------------------------------------------------------

func tecla(k: InputEventKey) -> bool:
	match k.keycode:
		KEY_1, KEY_2, KEY_3:
			if fase == "quieto":
				variante_i = k.keycode - KEY_1
		KEY_SPACE:
			if fase == "quieto":
				empezar_apuntar()
			elif fase == "apuntar":
				soltar()
		KEY_ENTER, KEY_KP_ENTER:
			if fase == "quieto":
				empezar_apuntar()
				_auto_soltar = 0.25
		KEY_BACKSPACE:
			if fase == "apuntar":
				_c.volver()
		KEY_T:
			ritmo_video = not ritmo_video
		KEY_K:
			pausa = not pausa
			Engine.time_scale = 0.0 if pausa else float(LENTAS[lenta_i])
		KEY_L:
			lenta_i = (lenta_i + 1) % LENTAS.size()
			if not pausa:
				Engine.time_scale = float(LENTAS[lenta_i])
		_:
			return false
	return true


# ------------------------------------------------------------------ el proceso ------------------------------------------------------------------

func empezar_apuntar() -> void:
	var pj: Pj3D = _pj()
	if pj == null or _c == null:
		return
	_quitar_carga()
	_cortar_chorro()
	_mirar_al_frente()
	_auto_soltar = -1.0
	_c.escala_tiempo = _escala_tiempo()
	var clip: String = pj.clip_de("cast_conjuro_mantener")
	if clip != "":
		pj._ap.play(clip, 0.2, 1.0)
	_c.apuntar(variante(), elemento())


func soltar() -> void:
	if fase != "apuntar":
		return
	# Arriba, el brazo se queda arriba lo que el chorro tarda en salir y se sostiene (tiempos del toy, en segundos de verdad).
	var sostener: float = (AguaToy.T_HAZ_NACER_IF + CHORRO_VIDA) / _escala_tiempo() if variante() == "arriba" else -1.0
	_c.soltar(variante(), elemento(), "", sostener)


## Fin del gesto: el cuerpo vuelve a idle.
func _al_terminar() -> void:
	_quitar_carga()
	var pj: Pj3D = _pj()
	if pj != null and is_instance_valid(pj):
		var idle: String = pj.clip_de("idle")
		if idle != "":
			pj._ap.play(idle, 0.25, 1.0)


func _quitar_carga() -> void:
	if _carga != null and is_instance_valid(_carga) and _carga.has_method("cancelar_carga"):
		_carga.call("cancelar_carga")
	_carga = null


func _process(_delta: float) -> void:
	if _c == null:
		return
	if fase == "apuntar" and _auto_soltar >= 0.0:
		var listo: float = CasteoLibro3D.T_SACAR + (CasteoLibro3D.T_CERRAR if variante() == "suelo" else CasteoLibro3D.T_MOJAR)
		if _c._t >= listo:
			_auto_soltar -= _delta / _escala_tiempo()
			if _auto_soltar <= 0.0:
				_auto_soltar = -1.0
				soltar()
	if _carga != null and is_instance_valid(_carga):
		_carga.global_position = punta_dedo()
	_colocar_chorro()


# ---------------------------------------- efectos de muestra ----------------------------------------

func _empezar_carga(dura: float) -> void:
	_quitar_carga()
	_carga = _lab.call("_nuevo_toy_de", elemento()) as Node3D
	if _carga == null:
		return
	(_lab.get("_efectos") as Node3D).add_child(_carga)
	_carga.global_position = punta_dedo()
	if _carga.has_method("empezar_carga"):
		_carga.call("empezar_carga", dura * _escala_tiempo(), RADIO_CARGA * _alto())


func _al_nacer(p: Vector3, dir: Vector3) -> void:
	match variante():
		"frente":
			# La misma bola del dedo sale volando (como el lab de cast points y el juego).
			if _carga != null and is_instance_valid(_carga) and _carga.has_method("soltar"):
				_carga.call("soltar", dir)
				(_lab.get("_bolas") as Array).append({"nodo": _carga, "origen": p, "dir": dir, "modo": "fin", "alcance": 3.5, "normal": -dir})
				_lab.set("ultimo_efecto", _carga)
				_carga = null
		"arriba":
			_estallar_carga(0.25)
			_nacer_chorro()
		"suelo":
			_estallar_carga(0.2)
			_puas(p)


func _estallar_carga(dura: float) -> void:
	if _carga != null and is_instance_valid(_carga) and _carga.has_method("estallar_carga"):
		_carga.call("estallar_carga", dura)
		_carga = null
	_quitar_carga()


## ARRIBA: el chorro (HAZ del toy de agua) puesto de pie, saliendo de la punta del dedo.
func _nacer_chorro() -> void:
	var e: Node3D = _lab.call("_nuevo_toy_de", elemento()) as Node3D
	if e == null or not e.has_method("definir"):
		if e != null:
			e.queue_free()
		return
	e.call("definir", 4, CHORRO_LARGO * 0.5 * _alto(), 0.4, CHORRO_RADIO * _alto(), false)
	(_lab.get("_efectos") as Node3D).add_child(e)
	_chorro = e
	_colocar_chorro()
	# Se corta (morir) cuando baja el brazo; esta vida es solo un tope. Tiene que cubrir nacer + sostenerse + morir: el toy empieza a morir cuando le
	# queda T_HAZ_MORIR_IF (9/12: con 1,4 s solo crecía un 29 % antes de cortarse, por eso parecía que el haz «no salía»).
	e.call("lanzar", AguaToy.T_HAZ_NACER_IF + CHORRO_VIDA + AguaToy.T_HAZ_MORIR_IF + 0.5)
	_lab.set("ultimo_efecto", e)


## El chorro de pie en la punta del dedo. El toy lo echa hacia su −Z y lo levanta `_haz_alt` (0,4) sobre su +Y: con −Z hacia arriba y +Y hacia atrás
## de ella, el origen va 0,4 por delante del dedo.
func _colocar_chorro() -> void:
	if _chorro == null or not is_instance_valid(_chorro):
		return
	var atras: Vector3 = -_dir()
	var b := Basis(atras.cross(Vector3.DOWN).normalized(), atras, Vector3.DOWN)        # x, y = atrás, z = abajo (−Z = arriba)
	_chorro.global_transform = Transform3D(b, punta_dedo() - atras * 0.4)


## Corta el chorro: el toy lo suelta del dedo, sube un poco y se rompe en gotas.
func _cortar_chorro() -> void:
	if _chorro != null and is_instance_valid(_chorro) and _chorro.has_method("morir"):
		_chorro.call("morir")
	_chorro = null


## SUELO: púas de tierra alrededor del círculo (la línea de púas del TierraToy, corta y hacia fuera), un instante después de que se dibuje.
func _puas(toque: Vector3) -> void:
	var pie: Vector3 = _pj().global_position
	var centro: Vector3 = Vector3(toque.x, pie.y, toque.z)
	var efectos: Node3D = _lab.get("_efectos")
	for i in range(N_PUAS):
		var ang: float = TAU * float(i) / float(N_PUAS) + 0.3
		var d := Vector3(cos(ang), 0.0, sin(ang))
		var e: Node3D = _lab.call("_nuevo_toy_de", "tierra") as Node3D
		if e == null or not e.has_method("definir"):
			if e != null:
				e.queue_free()
			continue
		e.call("definir", 4, 0.32, 0.38, 0.1, false)
		efectos.add_child(e)
		e.global_position = centro + d * 0.62 * _alto()
		e.look_at(e.global_position + d, Vector3.UP)
		e.visible = false
		var cuando: float = 0.12 * _escala_tiempo() + 0.03 * float(i)
		get_tree().create_timer(cuando, false).timeout.connect(func() -> void:
			if is_instance_valid(e):
				e.visible = true
				e.call("lanzar", 1.6))


# ------------------------------------------------------------------ panel ------------------------------------------------------------------

func texto_modo() -> String:
	var lista: PackedStringArray = []
	for i in VARIANTES.size():
		lista.append(("[%d %s · %s]" if i == variante_i else "%d %s · %s") % [i + 1, VARIANTES[i], ELEMENTO[VARIANTES[i]]])
	var s: String = "\n\nMODO CASTEO CON LIBRO (Ctrl+L lo quita) · el mismo gesto que en el juego (CasteoLibro3D)\n%s\n" % " · ".join(lista)
	s += "ESPACIO apunta (moja la página) · ESPACIO otra vez suelta · Intro todo seguido · Retroceso cancela · ahora: %s\n" % fase
	s += "T ritmo: %s · K pausa %s · L cámara lenta ×%.2f\n" % ["VÍDEO (×%.1f)" % RITMO_VIDEO if ritmo_video else "JUEGO", "SÍ" if pausa else "no", float(LENTAS[lenta_i])]
	s += "tiempos (juego): sacar %.2f · mojar %.2f · tirar %.2f · señalar %.2f → soltar→nace %.2f s · remate %.2f · guardar %.2f" % [CasteoLibro3D.T_SACAR,
		CasteoLibro3D.T_MOJAR, CasteoLibro3D.T_TIRAR, CasteoLibro3D.T_SENALAR, CasteoLibro3D.T_TIRAR + CasteoLibro3D.T_SENALAR, CasteoLibro3D.T_REMATE, CasteoLibro3D.T_GUARDAR]
	if variante() == "suelo":
		s += "\nsuelo: CollectObject baja %.2f–%.2f y sube %.2f–%.2f a ×%.1f · toca %.2f s · %d púas" % [CasteoLibro3D.SUELO_BAJA.x, CasteoLibro3D.SUELO_BAJA.y,
			CasteoLibro3D.SUELO_SUBE.x, CasteoLibro3D.SUELO_SUBE.y, CasteoLibro3D.SUELO_VEL, CasteoLibro3D.T_TOCA, N_PUAS]
	var u: Dictionary = ultimo
	if not u.is_empty():
		s += "\núltimo: %s nació a los %.2f s de soltar" % [u["variante"], float(u["t"])]
	s += "\nEn el juego: la mano (bola, onda, haz) → frente · alto (pilar, muro) → arriba · suelo (zona, barrera) → suelo"
	return s
