extends "res://escenas/canouro_circular_vfx.gd"
## 31/12/2026 · LOS ATAQUES ESPECIALES DEL CANOURO EN LA CUEVA DE LA RUTA. Pablo: «integra este combate como el combate del canouro mas actualizado».
## Es el mando de la versión D del lab (CanouroCircularVFX.tscn) sin nada de laboratorio: sin rótulo, sin teclas de prueba, sin telemetría en disco, sin libro ni amanecer
## propios y sin recargar la escena (de la muerte se ocupa canouro_ruta.gd y del final, canouro_desenlace.gd). Lo crea canouro_ruta.gd como hijo de la maqueta.
## Los ataques y sus números son los del lab: aquí solo se quita y se apunta en el registro de la partida.
## La magia lo busca en `Engine.get_meta("can_lab")`: ese nombre no se cambia.

## Sucesos que van al registro de la partida (además de los que empiezan por un prefijo de PREFIJOS). Nada de los de cada fotograma: llenarían el registro.
const SUCESOS: Array = ["bloqueo", "bloqueo_golpe", "espalda", "vinculo_cortado", "absorbidos", "anillo_prendido"]
const PREFIJOS: Array = ["inicia_", "fin_", "interrumpe_", "disipa_"]


func _ready() -> void:
	# Sin `super`: el del lab monta su rótulo, abre los archivos de telemetría, toca `fin_de_demo` y no se para con la pausa.
	process_mode = Node.PROCESS_MODE_INHERIT
	scene = get_parent()
	g = scene.get_node("CanouroJefe")
	conectar_arena()
	ver = "D"
	level = 3
	configurar_variante()
	Engine.set_meta("can_lab", self)
	add_child(visuals)
	add_child(fx)
	prepare_art()
	smoke_mat = mat(Color(0.10, 0.065, 0.17, 0.86))
	light_mat = mat(Color(0.49, 0.86, 1.0), 1.8)
	amber_mat = mat(Color(1.0, 0.43, 0.09), 2.2)
	hud.visible = false                               # la base escribe en él; suelto, sin padre, sería una fuga
	add_child(hud)


func _exit_tree() -> void:
	finish("salida")
	_soltar_meta()                                    # no vale el de la base: compara `false` con el nodo cuando el meta ya no está


func _input(_e: InputEvent) -> void:
	pass


func key(_k) -> void:
	pass


func _process(dt: float) -> void:
	art_update(dt)


func _reintentar() -> void:
	pass


func _recargar(_variante) -> void:
	pass


func dawn() -> void:
	pass


## Sin pistas en pantalla (decisión vigente).
func msg(_s) -> void:
	pass


func event(tag: String, data: Dictionary = {}) -> void:
	if ended:
		return
	super.event(tag, data)                            # las chispas del rebote y la cuenta `total`; sin archivo abierto la base no escribe nada
	if SUCESOS.has(tag) or PREFIJOS.any(func(p: String) -> bool: return tag.begins_with(p)):
		_anotar(tag, data, action)


## El daño de un especial se mide alrededor de `run`, que es donde pega: el salto hace daño y termina en el mismo fotograma, así que para cuando
## la base ve el cambio de vida (`vida_mid`) `action` ya está vacío y no se sabría qué ataque fue.
func run(dt: float, speed: float) -> void:
	var ataque: String = action
	var antes: float = mid.vida
	super.run(dt, speed)
	if not ended and mid.vida < antes:
		_anotar("dano_especial", {"cantidad": snappedf(antes - mid.vida, 0.1)}, ataque)


func finish(_motivo) -> void:
	if ended:
		return
	ended = true
	action = ""
	forced = ""
	clear_fx()
	_limpiar_sueltos()
	_soltar_meta()


## Lo que el ataque deja fuera de `visuals`: el rastro que arde, las chispas, las ondas y el hilo de la luz robada.
func _limpiar_sueltos() -> void:
	rastro.clear()
	wisps.clear()
	lamp_fx = null
	for n in fx.get_children():
		n.queue_free()


func _soltar_meta() -> void:
	if Engine.has_meta("can_lab") and is_same(Engine.get_meta("can_lab"), self):
		Engine.remove_meta("can_lab")


func _anotar(suceso: String, datos: Dictionary, ataque: String) -> void:
	var linea: Dictionary = {"suceso": suceso, "fase": g.fase, "ataque": ataque, "datos": datos}
	if is_instance_valid(boss):
		linea["vida_jefe"] = snappedf(boss.health, 0.1)
	if is_instance_valid(mid):
		linea["vida"] = snappedf(mid.vida, 0.1)
	PlayLog.event("canouro_especial", linea)
