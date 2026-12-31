class_name ColumnaJefe3D
extends MuroAgrietado3D

## COLUMNA DEL JEFE ELEMENTAL (2/12/2026, Pablo, MS-206 «B: columna»): puzle alternativo para dañar al jefe del bosque con SU PROPIO ataque, sin glifo nuevo.
## Es una MuroAgrietado3D como COLUMNA (modelo `columna_agrietada`, grietas) con otras reglas:
##   · NO la rompe nada de la jugadora: ni los pulsos, ni las explosiones, ni los hechizos (fuego, flecha, línea). Solo el PUÑETAZO del elemental jefe (`ElementalJefe.columna_golpeada`).
##   · Si la jugadora se pone detrás de ella, en línea con él, él pega: el puño da en la columna (no en ella) y la columna se TUMBA HACIA ÉL (no hacia `cae`).
##   · Al llegar al suelo, si el cuerpo del jefe queda bajo la caída: daño grande y aturdimiento (`ElementalJefe.al_aplastar`).
##   · UN SOLO USO: tumbada, se deshace por celdas (como la columna de siempre) y su casilla queda LIBRE (el escombro es solo visual: no estorba el combate).
## En el mapa: `; pieza <id> columna <x> <y> jefe=si`.
## LEGIBILIDAD: grietas marcadas y un brillo cálido en ellas, que late (más fuerte cuando el jefe y la jugadora están cerca). Sin texto. `AYUDA_GRIETAS = false` lo quita todo.

const GRUPO: String = "columna_jefe"
const GRIETAS_JEFE: float = 0.7                 ## grietas visibles de serie (0..1; la columna de pulsos nace con 0,3): que se lea «esto se rompe»
const AYUDA_GRIETAS: bool = true                ## false = sin el brillo que late en las grietas (ni polvillo)
const BRILLO_ENERGIA: float = 0.9               ## energía de la luz cálida de las grietas en reposo
const BRILLO_ENERGIA_AVISO: float = 2.2         ## … y cuando el jefe está cerca y ella también (la pista de «escóndete detrás»)
const BRILLO_ALCANCE: float = 3.2               ## u de alcance de la luz
const RADIO_AVISO_JEFE: float = 9.0             ## u: el jefe «está cerca» de la columna
const RADIO_AVISO_JUGADORA: float = 3.5         ## u: la jugadora «está al lado»
const T_POLVILLO: float = 2.5                   ## s entre un hilo de polvo y otro cayendo de las grietas, mientras avisa (0 = sin polvillo)
const T_CAER_JEFE: float = 0.6                  ## s que tarda en tumbarse (el sillar se inclina y cae; acelera)
const TEMBLOR_CAIDA: float = 0.7                ## temblor de cámara al llegar al suelo (0..1; el de un cuerpo grande al caer es 0,3)
const POLVO_CAIDA: float = 2.0                  ## radio del polvo de la caída
const MARGEN_ALCANCE: float = 0.5               ## u de más (sobre ALTO_COLUMNA + su radio) en que aún lo aplasta: el mismo margen con que `ElementalJefe.columna_golpeada` da por buena la columna
const MARGEN_LATERAL: float = 0.4              ## u a cada lado del eje de la caída, además del radio del cuerpo, en que aplasta
const BRILLO_COLOR: Color = Color(1.0, 0.55, 0.2)    ## naranja cálido (nunca amarillo)

var golpeada_por: Combate3D = null              ## el jefe que la ha golpeado
var dir_caida: Vector3 = Vector3(0.0, 0.0, 1.0) ## hacia dónde cae (hacia él)
var aplasto: bool = false                       ## al caer le cayó encima (pruebas)
var _luz: OmniLight3D = null
var _t: float = 0.0
var _t_polvo: float = 0.0
var _tw_caida: Tween = null                     ## la caída en curso (se corta si hay que reponerla a medias)
var _base_en_pie: Basis = Basis.IDENTITY        ## la postura del cuerpo antes de tumbarse


func _init() -> void:
	como_columna("s")


func _ready() -> void:
	super._ready()
	remove_from_group(Pulso3D.GRUPO_PULSABLE)        # los pulsos no la tocan
	remove_from_group("explosionable")               # ni las explosiones
	add_to_group(GRUPO)
	_poner_grietas(GRIETAS_JEFE)
	if AYUDA_GRIETAS:
		_luz = OmniLight3D.new()
		_luz.name = "BrilloGrietas"
		_luz.light_color = BRILLO_COLOR
		_luz.light_energy = BRILLO_ENERGIA
		_luz.omni_range = BRILLO_ALCANCE
		_luz.shadow_enabled = false
		_luz.position = Vector3(0.0, ALTO * 0.8, 0.0)
		add_child(_luz)
		set_process(true)


func on_pulso(_pulso: Pulso3D) -> bool:
	return false


func recibir_explosion(_punto: Vector3) -> void:
	pass


## ¿Está el jefe cerca y la jugadora al lado? (la pista visual)
func _avisando() -> bool:
	if roto_ya:
		return false
	var jefe: Combate3D = null
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n is Combate3D and (n as Combate3D)._jefe_elem != null and not (n as Combate3D).muerto:
			jefe = n
			break
	if jefe == null or global_position.distance_to(jefe.global_position) > RADIO_AVISO_JEFE:
		return false
	var j: Variant = jefe.jugador
	return j is Node3D and is_instance_valid(j) and global_position.distance_to((j as Node3D).global_position) <= RADIO_AVISO_JUGADORA


func _process(delta: float) -> void:
	if _luz == null or roto_ya:
		if _luz != null and is_instance_valid(_luz):
			_luz.light_energy = 0.0
		return
	_t += delta
	var aviso: bool = _avisando()
	var base: float = BRILLO_ENERGIA_AVISO if aviso else BRILLO_ENERGIA
	_luz.light_energy = base * (0.65 + 0.35 * sin(_t * (4.0 if aviso else 2.2)))
	if aviso and T_POLVILLO > 0.0:
		_t_polvo -= delta
		if _t_polvo <= 0.0:
			_t_polvo = T_POLVILLO
			if get_parent() is Node3D:
				VfxPuzle3D.polvo(get_parent() as Node3D, global_position + Vector3(0.0, ALTO * 0.9, 0.0), 0.35)


## Lo llama `ElementalJefe.columna_golpeada`: el puñetazo del jefe `c` da en la columna; cae hacia él. Devuelve false si ya estaba rota (un solo uso).
func golpeada_por_jefe(c: Combate3D) -> bool:
	if roto_ya or c == null:
		return false
	golpeada_por = c
	var d: Vector3 = c.global_position - global_position
	d.y = 0.0
	dir_caida = d.normalized() if d.length() > 0.01 else Vector3(0.0, 0.0, 1.0)
	romper({"por": "enemigo", "causante_id": str(c.nombre)})
	return true


## La columna se tumba HACIA el jefe (cualquier dirección, no solo n|e|s|o): gira sobre su base acelerando; al llegar al suelo, `_aterrizar`; luego se deshace por celdas.
func _caer() -> void:
	cayendo = true
	_poner_grietas(1.0)
	Sfx.play(self, "tierra")
	if get_parent() is Node3D:
		VfxPuzle3D.polvo(get_parent() as Node3D, global_position + Vector3(0.0, 0.1, 0.0), 0.9)      # cruje y suelta polvo al empezar a inclinarse
	var eje: Vector3 = Vector3.UP.cross(dir_caida)
	var base: Basis = _cuerpo.basis
	_base_en_pie = base
	var tw: Tween = create_tween()
	_tw_caida = tw
	tw.tween_method(func(a: float) -> void: _cuerpo.basis = Basis(eje, a) * base, 0.0, PI * 0.5, T_CAER_JEFE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_aterrizar)
	tw.tween_interval(ESPERA_DESHACER)
	if _capa != null:
		tw.tween_callback(func() -> void:
			for g in _cuerpo.find_children("*", "GeometryInstance3D", true, false):
				(g as GeometryInstance3D).material_overlay = null)
	tw.tween_method(_poner_disolver, 0.0, 1.0, T_DESHACER).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: _cuerpo.visible = false)


## 22/12/2026: ella murió y el jefe se vuelve a crear (`Combate3D.recrear`): la columna caída vuelve a estar en pie, entera y tapando su casilla. Sin esto, el segundo intento empezaba
## sin las columnas gastadas en el primero (son de un solo uso) y el puzle de aplastarlo ya no se podía repetir. En pie, no hace nada.
func reponer() -> void:
	if not roto_ya or _cuerpo == null:
		return
	if _tw_caida != null:
		_tw_caida.kill()                        # murió con la columna aún cayendo o deshaciéndose
		_tw_caida = null
	_cuerpo.basis = _base_en_pie
	_cuerpo.visible = true
	_poner_disolver(0.0)
	if _capa != null:
		for g in _cuerpo.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).material_overlay = _capa
	_poner_grietas(GRIETAS_JEFE)
	roto_ya = false
	cayendo = false
	aplasto = false
	golpeada_por = null
	recibidos = 0
	collision_layer = Lanzador3D.CAPA_REACTIVO
	Terreno3D.bloquear_celda(celda)


## Llega al suelo: derrumbe, polvo, temblor fuerte y, si el cuerpo del jefe queda bajo la caída, lo aplasta.
func _aterrizar() -> void:
	cayendo = false
	Sfx.play(self, "derrumbe")
	if get_parent() is Node3D:
		var padre := get_parent() as Node3D
		VfxPuzle3D.polvo(padre, global_position + dir_caida * (ALTO_COLUMNA * 0.8) + Vector3(0.0, 0.1, 0.0), POLVO_CAIDA)
		VfxPuzle3D.polvo(padre, global_position + dir_caida * (ALTO_COLUMNA * 0.35) + Vector3(0.0, 0.1, 0.0), POLVO_CAIDA * 0.7)
	var c: Combate3D = golpeada_por
	if c == null or not is_instance_valid(c):
		return
	Sensacion3D.temblor_cuerpo_grande(c, TEMBLOR_CAIDA)
	if c.muerto or c._jefe_elem == null:
		return
	if aplasta_a(c.global_position, 0.7 * c.altura / Combate3D.ELEM_ALTO_REF):
		aplasto = true
		c._jefe_elem.al_aplastar(self)


## ¿Queda bajo la columna caída un cuerpo en `p` de radio `r`? La columna tumbada ocupa de su base a ALTO_COLUMNA hacia `dir_caida`, con el ancho del cuerpo.
func aplasta_a(p: Vector3, r: float) -> bool:
	var rel: Vector3 = p - global_position
	rel.y = 0.0
	var a: float = rel.dot(dir_caida)
	var lado: float = absf(rel.dot(Vector3(-dir_caida.z, 0.0, dir_caida.x)))
	return a >= -r * 0.3 and a <= ALTO_COLUMNA + r + MARGEN_ALCANCE and lado <= r + MARGEN_LATERAL
