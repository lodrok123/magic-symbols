extends Node
## EL PUESTO DEL GUARDABOSQUES POR DENTRO (19/12/2026, Pablo: «Vamos a dejar una hoja ahí, busquemos hacerlo transitable. Dentro de la cabaña del
## guardabosques vamos a encontrar una trampilla que va a trasladar a la cueva del canouro. El objetivo de esta parte es recolectar la historia y en el
## final de la historia se revelará que ha estado excavando un túnel a la madriguera de la bestia.»).
##
## Nodo hijo de la maqueta del lugar «CabanaGuardabosques» (escenas/PruebaCabanaGuardabosques.tscn). Dos salas:
##   · la VIGÍA de la torre de vigilancia (pieza cab_torre): se sube con E en su puerta; arriba está la hoja `cab_hoja_torre`.
##   · el INTERIOR de la cabaña (pieza cab_casa): se entra con E en su puerta; dentro, la casa de Leonardo amueblada, la última hoja
##     (`cab_hoja_final`, delante del escritorio) y la trampilla (`cab_trampilla`, una salida `modo=usar` a la Cueva del Canouro).
##     La trampilla está ESCONDIDA bajo la alfombra: al leer la última hoja la alfombra se aparta y solo entonces se puede bajar.
## Las salas son casillas reales del plano (letra g) en el margen sur del mapa, detrás de la cámara, rodeadas de masa (#): la masa hace de pared.
## Se ven con una cámara propia que solo pinta la capa CAPA (las salas, la jugadora y las hojas); la cámara del juego no pinta esa capa,
## así que desde fuera las salas no existen. Mientras estás dentro se apagan los soles del exterior (sus sombras caerían en la sala).
## Para retocar: las listas SALAS y los muebles de `_montar_cabana` / `_montar_torre`. Las salas en el plano: herramientas/cabana_kit/mapa_cabana.py.
##
## 22/12/2026 · EL PUESTO DE LEONARDO (hilo de la demo, nivel `PuestoLeonardo`, mapa de 40 × 42). El mismo motor de salas sirve a las dos escenas, y lo que cambia lo decide `leonardo`
## (el nivel de la maqueta es HiloDemo.N_PUESTO): tres salas en vez de dos (casa, PISO DE ARRIBA y vigía), de noche, sin trampilla ni alfombra, con un hogar que se abre más tarde
## y una escalera al piso. La historia (hojas, vigas, flags) NO vive aquí: la lleva `puesto_leonardo.gd`, que habla con este nodo por sus variables (`ocupada`, `hogar_abierto`,
## `camara_libre`) y sus señales (`entro`, `salio`). Con `leonardo` en false todo es como el 19/12 (CabanaGuardabosques y su prueba herramientas/cabana_kit/prueba_puesto.gd).

signal entro(sala: String)                            ## la jugadora ya está dentro de esa sala (también al cambiar de sala y al cargar una partida dentro)
signal salio(sala: String)                            ## ya no está en esa sala

const CAPA: int = 20                                  ## capa de render de las salas (1..20)
const KIT: String = "res://arte/cabana_guardabosques/godot/"
const PIEZAS: String = "res://arte/piezas/"
const MALLAS: String = "res://arte/meshy/piezas/"
const ALCANCE: float = 1.7                            ## u: a cuánto de una puerta o de la trampilla vale E
const T_FUNDIDO: float = 0.16
const DESTINO: String = "PtCanouroJefe:inicio"
const F_HOJA_FINAL: String = "cabanaguardabosques.hoja.final"     ## la pone la nota cab_hoja_final al leerse (flag= en el plano)
## Cada sala: rect de casillas del plano, casilla de llegada, hacia dónde mira al llegar, y la puerta de fuera (pieza y punto en su local).
const SALAS: Dictionary = {
	"cabana": {"rect": Rect2i(2, 24, 4, 3), "llega": Vector2i(2, 25), "mira": Vector3.RIGHT,
		"pieza": "cab_casa", "puerta": Vector3(-2.3, 0.0, 2.55), "entrar": "E · Entrar en la cabaña", "salir": "E · Salir"},
	"torre": {"rect": Rect2i(20, 24, 3, 3), "llega": Vector2i(21, 26), "mira": Vector3.FORWARD,
		"pieza": "cab_torre", "puerta": Vector3(0.0, 0.0, 2.55), "entrar": "E · Subir a la vigía", "salir": "E · Bajar"},
}
const TRAMPILLA: Vector2i = Vector2i(5, 25)           ## casilla de la trampilla (la de la pieza cab_trampilla)
## 22/12/2026 · Las salas del puesto de Leonardo (PuestoLeonardo.txt, filas 38-40 del mapa, rodeadas de masa). La casa lleva la puerta al oeste y la escalera al este; el piso se
## alcanza SOLO por la escalera (`desde`: de dónde viene y por dónde se vuelve: `vuelve` es la casilla de la casa junto a la escalera, y mira hacia el oeste).
const SALAS_LEONARDO: Dictionary = {
	"cabana": {"rect": Rect2i(2, 38, 4, 3), "llega": Vector2i(2, 39), "mira": Vector3.RIGHT,
		"pieza": "cab_casa", "puerta": Vector3(-2.3, 0.0, 2.55), "entrar": "E · Entrar en la casa", "salir": "E · Salir"},
	"piso": {"rect": Rect2i(10, 38, 3, 3), "llega": Vector2i(10, 40), "mira": Vector3.FORWARD,
		"desde": "cabana", "vuelve": Vector2i(4, 39), "mira_vuelta": Vector3.LEFT, "entrar": "E · Subir", "salir": "E · Bajar"},
	"torre": {"rect": Rect2i(20, 38, 3, 3), "llega": Vector2i(21, 40), "mira": Vector3.FORWARD,
		"pieza": "cab_torre", "puerta": Vector3(0.0, 0.0, 2.55), "entrar": "E · Subir a la vigía", "salir": "E · Bajar"},
}
const ESCALERA: Vector2i = Vector2i(5, 39)            ## casilla de la escalera de la casa al piso (Leonardo)
const ALCANCE_ESCALERA: float = 1.4                   ## u: a cuánto de esa casilla vale E
const HOGAR_E: Vector3 = Vector3(-1.7, 0.0, -1.5)     ## donde se pisa para bajar por el hogar, en local de la sala de la casa (delante del fuego)
const ALCANCE_HOGAR: float = 1.7                      ## u: a cuánto de HOGAR_E vale E
const CAM_ALTO: float = 7.4
const CAM_ATRAS: float = 7.2
const CAM_FOV: float = 42.0
const BAJO_COPAS: float = 6.0                         ## u: cuánto por debajo del suelo de la vigía nacen los árboles que se ven abajo

var m: Variant = null                                 ## la maqueta (PruebaTest2 y herederos)
var leonardo: bool = false                            ## ¿es el puesto de Leonardo (nivel PuestoLeonardo)? Se decide al arrancar
var salas_def: Dictionary = SALAS                     ## las salas de ESTE nivel (SALAS o SALAS_LEONARDO)
var ocupada: bool = false                             ## una escena manda (las vigas): nada de E, y el reconcilio de salas calla
var hogar_abierto: bool = false                       ## ¿se puede bajar por el hogar? (lo pone `puesto_leonardo.gd` con la flag de las vigas)
var camara_libre: bool = false                        ## con true, `_process` no sigue a la jugadora: la cámara de la sala la lleva la escena
var dentro: String = ""                               ## "" fuera; si no, la clave de SALAS
var _salas: Dictionary = {}                           ## clave → Node3D de la sala
var _camara: Camera3D = null
var _entornos: Dictionary = {}
var _soles: Array = []
var _fundido: ColorRect = null
var _aviso: Label = null
var _t_aviso: float = 0.0
var _en_transicion: bool = false
var _listo: bool = false
var _descubierta: bool = false
var _t_negro: float = 0.0                             ## cuánto lleva la pantalla en negro sin transición en marcha (seguro)                        ## ¿la alfombra ya no tapa la trampilla?
var dijo: String = ""                                 ## el último aviso (las pruebas)


func _ready() -> void:
	call_deferred("_arrancar")


func _arrancar() -> void:
	m = get_parent()
	leonardo = String((m as Object).get("nivel")) == HiloDemo.N_PUESTO
	salas_def = SALAS_LEONARDO if leonardo else SALAS
	_montar_hud()
	# Las piezas del plano (casa, torre, hojas, trampilla) las monta el nodo Puzles después del _ready de la maqueta.
	# En el puesto de Leonardo hace falta además la salida del hogar (`a_hogar`) para quitarle su E.
	var espera: float = 0.0
	while espera < 15.0 and ((m as Node).find_child("cab_casa", true, false) == null or (leonardo and (m as Node).find_child(HiloDemo.SALIDA_HOGAR, true, false) == null)):
		await get_tree().process_frame
		espera += get_process_delta_time()
	_salas["cabana"] = _montar_cabana()
	if leonardo:
		_salas["piso"] = _montar_piso()
	_salas["torre"] = _montar_torre()
	for k in _salas:
		(m as Node).add_child(_salas[k])
		_a_capa(_salas[k])
	if leonardo:
		# 22/12/2026: la salida del hogar la dispara este nodo (cuando las vigas ya han pasado), no su propia E: si no, se bajaría sin ver la escena de las vigas.
		var hogar: Node = (m as Node).find_child(HiloDemo.SALIDA_HOGAR, true, false)
		if hogar != null:
			hogar.set_process_unhandled_input(false)
	else:
		for id in ["cab_hoja_torre", "cab_hoja_final", "cab_trampilla"]:
			var n: Node = (m as Node).find_child(id, true, false)
			if n != null:
				_a_capa(n)
		var trampilla: Node = (m as Node).find_child("cab_trampilla", true, false)
		if trampilla != null:
			trampilla.set_process_unhandled_input(false)      # la E la decide este nodo (la tranca)
	_camara = Camera3D.new()
	_camara.name = "CamaraSalas"
	_camara.fov = CAM_FOV
	_camara.cull_mask = 1 << (CAPA - 1)
	add_child(_camara)
	_entornos["cabana"] = _entorno(Color(0.035, 0.028, 0.022), Color(0.62, 0.48, 0.34), 0.55)
	if leonardo:
		_entornos["piso"] = _entorno(Color(0.035, 0.028, 0.022), Color(0.62, 0.48, 0.34), 0.40)
		# 22/12/2026: la vigía de NOCHE (el puesto de Leonardo no tiene día hasta vencer al Canouro): fondo y bruma azul oscuros.
		_entornos["torre"] = _entorno(Color(0.05, 0.07, 0.11), Color(0.35, 0.45, 0.62), 0.45)
		(_entornos["torre"] as Environment).fog_light_color = Color(0.05, 0.07, 0.11)
	else:
		_entornos["torre"] = _entorno(Color(0.55, 0.66, 0.70), Color(0.50, 0.56, 0.62), 0.55)
		(_entornos["torre"] as Environment).fog_light_color = Color(0.55, 0.66, 0.70)
	(_entornos["torre"] as Environment).fog_enabled = true          # las copas de abajo se pierden en la bruma
	(_entornos["torre"] as Environment).fog_mode = Environment.FOG_MODE_DEPTH
	(_entornos["torre"] as Environment).fog_depth_begin = 13.0
	(_entornos["torre"] as Environment).fog_depth_end = 32.0
	var cam_juego: Camera3D = m.get("_camara") as Camera3D
	if cam_juego != null:
		cam_juego.set_cull_mask_value(CAPA, false)
	_listo = true


## Pasa a la capa de las salas lo que se cuelga de ellas desde fuera (las hojas de `puesto_leonardo.gd`): solo se ve con la cámara de la sala.
func poner_en_capa(n: Node) -> void:
	_a_capa(n)


## ¿Ya están montadas las salas? (`puesto_leonardo.gd` y las pruebas esperan a esto.)
func listo() -> bool:
	return _listo


## Un aviso en la franja del puesto (`seg` segundos).
func decir(texto: String, seg: float) -> void:
	_decir(texto, seg)


## La cámara de las salas (para que una escena la lleve con `camara_libre`).
func camara_salas() -> Camera3D:
	return _camara


## El nodo de una sala (null si no existe).
func nodo_sala(k: String) -> Node3D:
	return _salas.get(k) as Node3D


## El Environment de la cámara de una sala (para cambiar su luz: el día tras vencer al Canouro).
func entorno_de(k: String) -> Environment:
	return _entornos.get(k) as Environment


# ---------------------------------------------------------------------------------------------------------------------- las salas

func _centro_sala(r: Rect2i) -> Vector3:
	var a: Vector3 = Terreno3D.centro_de(r.position, Terreno3D.y_pies(r.position))
	var b: Vector3 = Terreno3D.centro_de(r.end - Vector2i.ONE, Terreno3D.y_pies(r.position))
	return (a + b) * 0.5


func _sala_base(nombre: String, r: Rect2i, suelo: String) -> Node3D:
	var sala := Node3D.new()
	sala.name = nombre
	sala.position = _centro_sala(r)
	var ancho: float = r.size.x * Terreno3D.casilla
	var fondo: float = r.size.y * Terreno3D.casilla
	var piso := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(ancho, fondo)
	piso.mesh = plano
	piso.material_override = load(suelo)
	piso.position.y = 0.01
	piso.name = "Suelo"
	sala.add_child(piso)
	return sala


## Un módulo del kit de la cabaña, en local de la sala. giro en grados (0 = la cara buena mira al sur, +Z).
func _pon(sala: Node3D, ruta: String, pos: Vector3, giro: float = 0.0, escala: float = 1.0) -> Node3D:
	var res: PackedScene = load(ruta) as PackedScene
	if res == null:
		push_warning("Puesto: no carga " + ruta)
		return null
	var n: Node3D = res.instantiate() as Node3D
	n.position = pos
	n.rotation_degrees.y = giro
	n.scale = Vector3.ONE * escala
	sala.add_child(n)
	for c in n.find_children("*", "CollisionObject3D", true, false):
		c.queue_free()                                   # en las salas manda la rejilla del plano (la masa de alrededor)
	return n


## Muros de piedra de la casa por el norte, el oeste y el este (el sur queda abierto hacia la cámara, como en la Torre Verde).
func _muros(sala: Node3D, r: Rect2i, puerta_oeste: int = -1, ventanas: bool = false) -> void:
	var c: float = Terreno3D.casilla
	var t: float = 0.411                                  # medio grueso del muro del kit
	var ax: float = r.size.x * c * 0.5
	var az: float = r.size.y * c * 0.5
	for i in r.size.x:
		var x: float = -ax + (i + 0.5) * c
		var mod: String = "casa_muro_ventana" if ventanas and i == r.size.x / 2 else "casa_muro_recto"
		_pon(sala, KIT + mod + ".gltf", Vector3(x, 0.0, -az - t), 0.0)
	for j in r.size.y:
		var z: float = -az + (j + 0.5) * c
		var oeste: String = "casa_muro_puerta" if j == puerta_oeste else "casa_muro_recto"
		_pon(sala, KIT + oeste + ".gltf", Vector3(-ax - t, 0.0, z), 90.0)
		_pon(sala, KIT + "casa_muro_recto.gltf", Vector3(ax + t, 0.0, z), -90.0)
	for sx in [-1.0, 1.0]:
		_pon(sala, KIT + "casa_esquinal.gltf", Vector3(sx * (ax + t), 0.0, -az - t), 0.0)


func _montar_cabana() -> Node3D:
	var r: Rect2i = salas_def["cabana"]["rect"]
	var sala := _sala_base("SalaCabana", r, "res://arte/suelo_meshy/madera_torre_sumicio.tres")
	_muros(sala, r, salas_def["cabana"]["llega"].y - r.position.y, true)
	var c: float = Terreno3D.casilla
	var ax: float = r.size.x * c * 0.5
	var az: float = r.size.y * c * 0.5
	# La casa de Leonardo (19/12, Pablo: «el típico mobiliario del interior de una casa»). Coordenadas en local de la sala:
	# x de -4,6 (oeste, la puerta) a 4,6 (este); z de -3,45 (muro del norte) a 3,45 (el sur, abierto a la cámara). La fila del medio
	# (z ≈ 0) queda libre: de la puerta a la trampilla. Muebles de la Torre Verde y del hogar de Sumicio (Meshy), a escala uniforme.
	# [malla o escena, x, z, giro, lado largo en u, sólido]
	var muebles: Array = [
		[PIEZAS + "sumicio/hogar_encendido.tscn", -1.7, -2.75, 0.0, 0.0, true],         # el hogar, contra el muro del norte
		[MALLAS + "hogar_cesto.res", -3.15, -2.85, 20.0, 0.75, true],                     # leña junto al fuego
		[MALLAS + "hogar_varas_ahumado.res", -1.7, -3.05, 0.0, 1.6, false],               # varas de ahumar sobre el hogar
		[MALLAS + "torre_escritorio.res", 1.15, -2.95, 0.0, 1.7, true],                   # escritorio bajo la ventana
		[MALLAS + "sumicio_silla.res", 0.05, -2.6, 110.0, 0.7, true],                     # (delante del escritorio está la última hoja)
		[MALLAS + "torre_vela.res", 1.55, -3.0, 0.0, 0.3, false],
		[MALLAS + "torre_cama.res", 3.55, -2.35, 90.0, 2.2, true],                        # la cama, en el rincón del noreste
		[MALLAS + "sumicio_estanteria_despacho.res", 4.05, 2.35, 90.0, 1.8, true],       # estantería en el muro del este
		[MALLAS + "sumicio_mesa_pan.res", -1.5, 1.85, 0.0, 1.8, true],                    # la mesa de comer
		[MALLAS + "sumicio_silla.res", -2.55, 1.85, 90.0, 0.7, true],
		[MALLAS + "sumicio_silla.res", -0.45, 1.85, -90.0, 0.7, true],
		[MALLAS + "torre_vela.res", -1.3, 1.75, 0.0, 0.3, false],
		[MALLAS + "sumicio_arcon_aprendiz.res", 1.6, 2.7, 0.0, 1.2, true],                # arcón
		[PIEZAS + "barril.tscn", -4.0, 2.75, 0.0, 0.0, true],
		[PIEZAS + "tinaja_barro.tscn", -4.05, -2.8, 0.0, 0.0, true],
	]
	if leonardo:
		# 22/12/2026: la cama sube al piso y la estantería deja el muro del este a la escalera que sube a él (lado largo 1,6 u; su casilla, ESCALERA, queda libre).
		muebles = muebles.filter(func(mu: Array) -> bool: return not String(mu[0]).ends_with("torre_cama.res") and not String(mu[0]).ends_with("sumicio_estanteria_despacho.res"))
		muebles.append([MALLAS + "torre_escalera.res", 3.75, -0.2, 90.0, 1.6, true])
	for mu in muebles:
		var n: Node3D = _mueble(sala, String(mu[0]), Vector3(float(mu[1]), 0.0, float(mu[2])), float(mu[3]), float(mu[4]))
		if n != null and bool(mu[5]):
			_solido(sala, n)
	if not leonardo:
		# la trampilla, escondida bajo la alfombra hasta que se lee la última hoja
		var tr: Vector3 = Terreno3D.centro_de(TRAMPILLA, 0.0) - sala.position
		tr.y = 0.0
		_trampilla(sala, tr)
		var alfombra := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(2.0, 1.6)
		alfombra.mesh = q
		alfombra.material_override = load("res://arte/suelo_meshy/alfombra_torre_despacho.tres")
		alfombra.position = tr + Vector3(0.0, 0.1, 0.0)
		alfombra.name = "Alfombra"
		sala.add_child(alfombra)
	else:
		_hogar_negro(sala)
		# La vela del escritorio alumbra de verdad (el modelo es solo la vela): se apaga con el Farol cuando aparece el Canouro.
		var vela := OmniLight3D.new()
		vela.name = "LuzVela"
		vela.light_color = Color(1.0, 0.72, 0.38)
		vela.light_energy = 0.9
		vela.omni_range = 3.2
		vela.position = Vector3(1.55, 0.55, -2.8)
		vela.light_cull_mask = 1 << (CAPA - 1)
		sala.add_child(vela)
	var farol := OmniLight3D.new()
	farol.name = "Farol"
	farol.light_color = Color(1.0, 0.68, 0.36)
	farol.light_energy = 1.6
	farol.omni_range = 8.0
	farol.position = Vector3(0.8, 2.3, 0.2)
	farol.light_cull_mask = 1 << (CAPA - 1)
	sala.add_child(farol)
	var fuego := OmniLight3D.new()
	fuego.light_color = Color(1.0, 0.5, 0.2)
	fuego.light_energy = 2.2
	fuego.omni_range = 4.5
	fuego.position = Vector3(-1.7, 0.8, -2.2)
	fuego.light_cull_mask = 1 << (CAPA - 1)
	fuego.name = "LuzHogar"
	sala.add_child(fuego)
	return sala


## 22/12/2026: el hueco negro que queda en el hogar cuando el fuego muere y se puede bajar («detrás de la ceniza, el hogar sigue hacia abajo»). Oculto hasta `hogar_abierto`.
## Un plano horizontal sobre la fogata, como el hueco de la trampilla de antes.
func _hogar_negro(sala: Node3D) -> void:
	var negro := MeshInstance3D.new()
	negro.name = "HogarNegro"
	var plano := PlaneMesh.new()
	plano.size = Vector2(1.1, 0.9)
	negro.mesh = plano
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.01, 0.008, 0.006)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	negro.material_override = mat
	negro.position = Vector3(-1.7, 0.3, -2.75)
	negro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	negro.visible = false
	sala.add_child(negro)


## 22/12/2026 · EL PISO DE ARRIBA (puesto de Leonardo): una habitación pequeña con la cama, un arcón y una vela. Se sube por la escalera de la casa y se baja por la boca de la escalera,
## como la vigía. La última hoja sale de su cama (hoja V).
func _montar_piso() -> Node3D:
	var r: Rect2i = salas_def["piso"]["rect"]
	var sala := _sala_base("SalaPiso", r, "res://arte/suelo_meshy/madera_torre_sumicio.tres")
	_muros(sala, r, -1, true)
	var muebles: Array = [
		[MALLAS + "torre_cama.res", 2.2, -2.3, 90.0, 2.2, true],
		[MALLAS + "sumicio_arcon_aprendiz.res", -2.6, -2.8, 0.0, 1.0, true],
		[MALLAS + "torre_vela.res", 1.0, -2.9, 0.0, 0.3, false],
	]
	for mu in muebles:
		var n: Node3D = _mueble(sala, String(mu[0]), Vector3(float(mu[1]), 0.0, float(mu[2])), float(mu[3]), float(mu[4]))
		if n != null and bool(mu[5]):
			_solido(sala, n)
	var luz := OmniLight3D.new()
	luz.name = "LuzPiso"
	luz.light_color = Color(1.0, 0.72, 0.4)
	luz.light_energy = 0.9
	luz.omni_range = 6.0
	luz.position = Vector3(0.6, 1.8, -1.0)
	luz.light_cull_mask = 1 << (CAPA - 1)
	sala.add_child(luz)
	# la boca de la escalera, bajo la casilla de llegada (como en la vigía)
	var boca := MeshInstance3D.new()
	boca.name = "BocaEscalera"
	var negro := StandardMaterial3D.new()
	negro.albedo_color = Color(0.03, 0.02, 0.015)
	var qb := PlaneMesh.new()
	qb.size = Vector2(1.3, 1.0)
	boca.mesh = qb
	boca.material_override = negro
	var llega: Vector3 = Terreno3D.centro_de(salas_def["piso"]["llega"], 0.0) - sala.position
	boca.position = Vector3(llega.x, 0.02, llega.z + 0.55)
	sala.add_child(boca)
	return sala


## Un mueble: una malla suelta (.res, .glb) o una escena (.tscn). Se escala de forma UNIFORME para que su lado largo mida `largo` u
## (0 = tal cual) y se apoya en el suelo.
func _mueble(sala: Node3D, ruta: String, pos: Vector3, giro: float, largo: float) -> Node3D:
	var recurso: Resource = load(ruta)
	if recurso == null:
		push_warning("Puesto: no carga " + ruta)
		return null
	var n: Node3D
	if recurso is Mesh:
		var mi := MeshInstance3D.new()
		mi.mesh = recurso as Mesh
		n = Node3D.new()
		n.add_child(mi)
	else:
		n = (recurso as PackedScene).instantiate() as Node3D
	n.name = ruta.get_file().get_basename().capitalize().replace(" ", "")
	sala.add_child(n)
	for col in n.find_children("*", "CollisionObject3D", true, false):
		col.queue_free()
	var caja: AABB = _caja_de(n)
	var s: float = 1.0
	if largo > 0.0 and maxf(caja.size.x, caja.size.z) > 0.001:
		s = largo / maxf(caja.size.x, caja.size.z)
	n.scale = Vector3.ONE * s
	n.rotation_degrees.y = giro
	n.position = pos - Vector3(0.0, caja.position.y * s, 0.0)
	return n


## La caja de las mallas de un nodo, en su espacio local (sin su propia transformación). No usa global_transform: la sala aún no
## está en el árbol cuando se amuebla. Las partículas (humo, chispas) no cuentan: su caja de visibilidad es enorme.
func _caja_de(n: Node3D) -> AABB:
	var caja := AABB()
	var hay: bool = false
	for v in n.find_children("*", "GeometryInstance3D", true, false):
		if v is GPUParticles3D or v is CPUParticles3D or not (v as Node3D).visible:
			continue
		var t := Transform3D.IDENTITY
		var x: Node = v
		while x != n and x is Node3D:
			t = (x as Node3D).transform * t
			x = x.get_parent()
		var b: AABB = t * (v as GeometryInstance3D).get_aabb()
		caja = b if not hay else caja.merge(b)
		hay = true
	return caja


## Choca de verdad (no por casillas): una caja con la medida del mueble, algo más pequeña para que no se enganche.
func _solido(sala: Node3D, n: Node3D) -> void:
	var caja: AABB = _caja_de(n)
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = Terreno3D.CAPA_SOLIDO
	cuerpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(maxf(caja.size.x - 0.15, 0.1), maxf(caja.size.y, 0.3), maxf(caja.size.z - 0.15, 0.1))
	forma.shape = bx
	forma.position = caja.get_center()
	cuerpo.add_child(forma)
	n.add_child(cuerpo)


## La trampilla: un hueco oscuro con su tapa de tablas. Va bajo la alfombra; al leer la última hoja la alfombra se aparta.
func _trampilla(sala: Node3D, pos: Vector3) -> void:
	var madera: Material = load("res://arte/suelo_meshy/madera_torre_sumicio.tres")
	var hueco := MeshInstance3D.new()
	var negro := StandardMaterial3D.new()
	negro.albedo_color = Color(0.02, 0.015, 0.01)
	var qh := PlaneMesh.new()
	qh.size = Vector2(1.25, 1.25)
	hueco.mesh = qh
	hueco.material_override = negro
	hueco.position = pos + Vector3(0, 0.02, 0)
	hueco.name = "TrampillaHueco"
	sala.add_child(hueco)
	var tapa := MeshInstance3D.new()
	var bt := BoxMesh.new()
	bt.size = Vector3(1.15, 0.05, 1.15)
	tapa.mesh = bt
	tapa.material_override = madera
	tapa.position = pos + Vector3(0, 0.04, 0)
	tapa.name = "TrampillaTapa"
	sala.add_child(tapa)
	var aro := MeshInstance3D.new()
	var to := TorusMesh.new()
	to.inner_radius = 0.07
	to.outer_radius = 0.11
	aro.mesh = to
	var hierro := StandardMaterial3D.new()
	hierro.albedo_color = Color(0.15, 0.14, 0.13)
	hierro.metallic = 0.6
	aro.material_override = hierro
	aro.position = pos + Vector3(0.0, 0.075, 0.35)
	sala.add_child(aro)


func _montar_torre() -> Node3D:
	var r: Rect2i = salas_def["torre"]["rect"]
	var sala := _sala_base("SalaTorre", r, "res://arte/suelo_meshy/madera_torre_sumicio.tres")
	var c: float = Terreno3D.casilla
	var ax: float = r.size.x * c * 0.5
	var az: float = r.size.y * c * 0.5
	# la vigía: pilares de piedra en las esquinas y la cancela de baranda (como la torre por fuera), abierta al cielo
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_pon(sala, KIT + "casa_esquinal.gltf", Vector3(sx * (ax + 0.2), 0.0, sz * (az + 0.2)), 0.0 if sz > 0 else 180.0)
	for i in r.size.x:
		var x: float = -ax + (i + 0.5) * c
		_pon(sala, KIT + "cancela_madera.gltf", Vector3(x, 0.0, -az - 0.15), 0.0, 0.85)
	for j in r.size.y:
		var z: float = -az + (j + 0.5) * c
		_pon(sala, KIT + "cancela_madera.gltf", Vector3(-ax - 0.15, 0.0, z), 90.0, 0.85)
		_pon(sala, KIT + "cancela_madera.gltf", Vector3(ax + 0.15, 0.0, z), -90.0, 0.85)
	# la boca de la escalera, por donde se sube y se baja
	var boca := MeshInstance3D.new()
	var negro := StandardMaterial3D.new()
	negro.albedo_color = Color(0.03, 0.02, 0.015)
	var qb := PlaneMesh.new()
	qb.size = Vector2(1.3, 1.0)
	boca.mesh = qb
	boca.material_override = negro
	var llega: Vector3 = Terreno3D.centro_de(salas_def["torre"]["llega"], 0.0) - sala.position
	boca.position = Vector3(llega.x, 0.02, llega.z + 0.55)
	sala.add_child(boca)
	_pon(sala, PIEZAS + "tinaja_barro.tscn", Vector3(ax - 0.5, 0.0, -az + 0.5), 0.0, 0.8)
	# allá abajo, las copas del bosque: la vigía está alta (solo se ven las copas, el tronco queda bajo el borde)
	var copas: Array = [["arbol_redondo", -9.0, -7.5, 1.3], ["arbol_viejo", -2.0, -11.0, 1.5], ["arbol_redondo_2", 6.5, -9.5, 1.35],
		["arbol_redondo", 11.0, -3.0, 1.2], ["arbol_redondo_2", -11.5, 1.5, 1.25], ["arbol_viejo", 10.5, 4.5, 1.3]]
	for a in copas:
		_pon(sala, PIEZAS + String(a[0]) + ".tscn", Vector3(float(a[1]), -BAJO_COPAS, float(a[2])), randf() * 360.0, float(a[3]))
	var sol := DirectionalLight3D.new()
	sol.light_color = Color(1.0, 0.8, 0.6) if not leonardo else Color(0.62, 0.72, 1.0)       # 22/12/2026: en el puesto de Leonardo la vigía es de noche (la luna)
	sol.light_energy = 1.3 if not leonardo else 0.5
	sol.rotation_degrees = Vector3(-38.0, -35.0, 0.0)
	sol.light_cull_mask = 1 << (CAPA - 1)
	sol.shadow_enabled = true
	sol.visible = false
	sol.name = "SolVigia"
	sala.add_child(sol)
	return sala


func _entorno(fondo: Color, ambiente: Color, energia: float) -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = fondo
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = ambiente
	e.ambient_light_energy = energia
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	return e


## Todo lo visible del nodo pasa a pintarse SOLO en la capa de las salas.
func _a_capa(n: Node) -> void:
	var todos: Array = n.find_children("*", "VisualInstance3D", true, false)
	if n is VisualInstance3D:
		todos.append(n)
	for v in todos:
		if v is Light3D:
			continue
		(v as VisualInstance3D).layers = 1 << (CAPA - 1)


## La jugadora se pinta en las dos capas (la del juego y la de las salas).
func _jugadora_en_capa(si: bool) -> void:
	var j: Node3D = _jugadora()
	if j == null:
		return
	for v in j.find_children("*", "VisualInstance3D", true, false):
		if not (v is Light3D):
			(v as VisualInstance3D).set_layer_mask_value(CAPA, si)


# ---------------------------------------------------------------------------------------------------------------------- entrar y salir

func _jugadora() -> Node3D:
	return m.get("_jugador") as Node3D if m != null else null


static func _dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## La puerta de fuera de una sala, en el mundo (null si su pieza no está).
func _puerta(k: String) -> Variant:
	var pieza: Node3D = (m as Node).find_child(salas_def[k]["pieza"], true, false) as Node3D
	return pieza.to_global(salas_def[k]["puerta"]) if pieza != null else null


## El punto del mundo donde se pisa para bajar por el hogar (delante del fuego).
func punto_hogar() -> Vector3:
	var sala_casa: Node3D = _salas.get("cabana") as Node3D
	return sala_casa.to_global(HOGAR_E) if sala_casa != null else Vector3.INF


## Lo que hay a tiro de E: ["entrar", sala] | ["salir", sala] | ["trampilla", ""] | ["hogar", ""] | [].
## En el puesto de Leonardo: fuera, solo las salas con pieza (la casa y la vigía; el piso se sube por la escalera); en la casa, el hogar (si `hogar_abierto`) y la escalera; con `ocupada`, nada.
func a_tiro() -> Array:
	var j: Node3D = _jugadora()
	if j == null or not _listo or ocupada:
		return []
	if dentro == "":
		for k in salas_def:
			if not (salas_def[k] as Dictionary).has("pieza"):
				continue
			var p: Variant = _puerta(k)
			if p != null and _dist(j.global_position, p) <= ALCANCE:
				return ["entrar", k]
		return []
	if leonardo and dentro == "cabana":
		if hogar_abierto and _dist(j.global_position, punto_hogar()) <= ALCANCE_HOGAR:
			return ["hogar", ""]
		if _dist(j.global_position, Terreno3D.centro_de(ESCALERA, 0.0)) <= ALCANCE_ESCALERA:
			return ["entrar", "piso"]
	if dentro == "cabana" and _descubierta and _dist(j.global_position, Terreno3D.centro_de(TRAMPILLA)) <= ALCANCE + 0.4:
		return ["trampilla", ""]
	if _dist(j.global_position, Terreno3D.centro_de(salas_def[dentro]["llega"])) <= ALCANCE:
		return ["salir", dentro]
	return []


func _process(delta: float) -> void:
	# Seguro: el fundido nunca se queda en negro. Si algo cortara una transición a medias, a los 1,5 s se levanta solo.
	if _fundido != null and _fundido.visible and _fundido.color.a > 0.9:
		_t_negro += delta
		if _t_negro > 1.5:
			push_warning("PUESTO: el fundido llevaba %.1f s en negro (dentro=%s); se levanta" % [_t_negro, dentro])
			_t_negro = 0.0
			_fundido.color.a = 0.0
			_fundido.hide()
			_en_transicion = false
	if not _listo:
		return
	_t_aviso = maxf(_t_aviso - delta, 0.0)
	var t: Array = a_tiro()
	if _t_aviso <= 0.0:
		var texto: String = ""
		if not t.is_empty() and not _en_transicion:
			match String(t[0]):
				"entrar": texto = salas_def[t[1]]["entrar"]
				"salir": texto = salas_def[t[1]]["salir"]
				"trampilla": texto = "E · Bajar por la trampilla"
				"hogar": texto = "E · Bajar por el hogar"
		_aviso.text = texto
	_reconciliar()
	if dentro != "":
		if not camara_libre:
			_seguir(delta)
		if not leonardo and dentro == "cabana" and not _descubierta and Flags.i().tiene(F_HOJA_FINAL):
			descubrir()
		if leonardo:
			var negro: Node = (_salas["cabana"] as Node).get_node_or_null("HogarNegro")
			if negro != null:
				(negro as Node3D).visible = hogar_abierto


## 22/12/2026 · RECONCILIAR LA SALA CON DÓNDE ESTÁ LA JUGADORA. `dentro` solo cambiaba al entrar por la puerta, así que al CARGAR una partida guardada dentro de una sala, o al aparecer
## en una entrada que cae dentro (la vuelta de la cueva: `desde_cueva`), la jugadora estaba entre las paredes con la cámara del juego (que no pinta las salas) y se veía el bosque.
## Ahora: si su casilla está en el rectángulo de una sala distinta de `dentro`, se activa esa; si hay una activa y ya no está en ninguna, se desactiva. Calla durante un fundido y
## durante una escena (`ocupada`).
func _reconciliar() -> void:
	if _en_transicion or ocupada:
		return
	var j: Node3D = _jugadora()
	if j == null:
		return
	var c: Vector2i = Terreno3D.celda_de(j.global_position)
	var en: String = ""
	for k in salas_def:
		if (salas_def[k]["rect"] as Rect2i).has_point(c):
			en = k
			break
	if en != "" and en != dentro:
		_activar(en)
	elif en == "" and dentro != "":
		_desactivar()


func _seguir(delta: float) -> void:
	var j: Node3D = _jugadora()
	if j == null:
		return
	var r: Rect2i = salas_def[dentro]["rect"]
	var centro: Vector3 = _centro_sala(r)
	var foco: Vector3 = j.global_position + Vector3.UP * 0.8
	# en salas pequeñas la cámara apenas se mueve: se queda a medio camino entre la jugadora y el centro
	foco = foco.lerp(centro + Vector3.UP * 0.8, 0.55)
	var meta: Vector3 = foco + Vector3(0.0, CAM_ALTO, CAM_ATRAS)
	var k: float = 1.0 if delta <= 0.0 else 1.0 - exp(-6.0 * delta)
	_camara.global_position = _camara.global_position.lerp(meta, k)
	_camara.look_at(_camara.global_position - Vector3(0.0, CAM_ALTO, CAM_ATRAS), Vector3.UP)


func _unhandled_input(ev: InputEvent) -> void:
	if not _listo or _en_transicion or not (ev is InputEventKey):
		return
	var k: InputEventKey = ev as InputEventKey
	if not k.pressed or k.echo or not k.is_action("interactuar"):
		return
	var t: Array = a_tiro()
	if t.is_empty():
		return
	get_viewport().set_input_as_handled()
	usar(t)


## Hace lo que haya a tiro (también lo llaman las pruebas). Devuelve lo hecho.
func usar(t: Array) -> String:
	if t.is_empty():
		return ""
	match String(t[0]):
		"entrar": entrar(String(t[1]))
		"salir": salir()
		"trampilla": bajar_trampilla()
		"hogar": bajar_hogar()
	return String(t[0])


## La alfombra se aparta y deja ver la trampilla (al leer la última hoja; si ya estaba leída, al entrar). Sin tirones: se desliza.
func descubrir(inmediato: bool = false) -> void:
	_descubierta = true
	var alfombra: Node3D = (_salas["cabana"] as Node).get_node_or_null("Alfombra") as Node3D
	if alfombra == null:
		return
	var destino: Vector3 = alfombra.position + Vector3(-1.9, 0.0, 0.3)
	if inmediato:
		alfombra.position = destino
		alfombra.rotation_degrees.y = 14.0
		return
	var tw := create_tween().set_parallel(true)
	tw.tween_property(alfombra, "position", destino, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(alfombra, "rotation_degrees:y", 14.0, 0.9)
	_decir("Bajo la alfombra hay una trampilla.", 4.0)


func entrar(k: String) -> void:
	print("PUESTO: entrar en %s (jugadora %s)" % [k, _jugadora().global_position if _jugadora() != null else "sin jugadora"])
	await _fundir(true)
	if _jugadora() == null or not _salas.has(k):
		push_warning("Puesto: no se puede entrar en %s" % k)
		await _fundir(false)
		return
	_activar(k)
	_colocar(salas_def[k]["llega"], salas_def[k]["mira"])
	_seguir(0.0)
	print("PUESTO: dentro de %s · cámara %s en %s · jugadora %s" % [k, get_viewport().get_camera_3d().name, _camara.global_position, _jugadora().global_position])
	await _fundir(false)


## 22/12/2026: la mitad de `entrar` que no mueve a la jugadora (la usa también `_reconciliar`): marca la sala, enciende lo suyo (capa, luz, cámara y entorno) y apaga el sol de fuera
## y el ciclo del día, que si no volvía a encender la luna dentro de la casa en cada fotograma.
func _activar(k: String) -> void:
	var antes: String = dentro
	dentro = k
	_jugadora_en_capa(true)
	if antes == "":
		_soles.clear()
		for s in (m as Node).find_children("*", "DirectionalLight3D", true, false):
			if s.visible and not _es_de_una_sala(s):
				_soles.append(s)
				s.visible = false
		_ciclo_en_marcha(false)
	for otra in _salas:
		var sol_otra: Node = (_salas[otra] as Node).get_node_or_null("SolVigia")
		if sol_otra != null:
			sol_otra.visible = otra == k
	if k == "cabana" and not leonardo and not _descubierta and Flags.i().tiene(F_HOJA_FINAL):
		descubrir(true)
	_camara.environment = _entornos[k]
	_camara.global_position = _jugadora().global_position + Vector3(0.0, CAM_ALTO, CAM_ATRAS)
	_seguir(0.0)
	_camara.make_current()
	if antes != "" and antes != k:
		salio.emit(antes)
	entro.emit(k)


## ¿Es una luz de una de las salas (el sol de la vigía)? Esas no se apagan al entrar.
func _es_de_una_sala(luz: Node) -> bool:
	for k in _salas:
		if (_salas[k] as Node).is_ancestor_of(luz):
			return true
	return false


## Lo contrario de `_activar`: vuelve el sol de fuera, el ciclo del día y la cámara del juego. No coloca a la jugadora.
func _desactivar() -> void:
	var k: String = dentro
	dentro = ""
	for s in _soles:
		if is_instance_valid(s):
			s.visible = true
	_soles.clear()
	for otra in _salas:
		var sol_otra: Node = (_salas[otra] as Node).get_node_or_null("SolVigia")
		if sol_otra != null:
			sol_otra.visible = false
	_ciclo_en_marcha(true)
	_jugadora_en_capa(false)
	var cam_juego: Camera3D = m.get("_camara") as Camera3D
	if cam_juego != null:
		cam_juego.make_current()
	if k != "":
		salio.emit(k)


## El nodo del ciclo del día (si el nivel lo lleva) deja de actuar mientras se está dentro: sin esto, `aplicar` vuelve a encender la Luna (visible) cada fotograma.
func _ciclo_en_marcha(si: bool) -> void:
	var ciclo: Node = (m as Node).get_node_or_null("CicloDia3D")
	if ciclo != null:
		ciclo.set_process(si)


func salir() -> void:
	var k: String = dentro
	await _fundir(true)
	if (salas_def[k] as Dictionary).has("desde"):
		# el piso: se baja a la casa, junto a la escalera, sin salir al patio
		_activar(String(salas_def[k]["desde"]))
		_colocar(salas_def[k]["vuelve"], salas_def[k]["mira_vuelta"])
		_seguir(0.0)
		await _fundir(false)
		return
	_desactivar()
	var p: Variant = _puerta(k)
	var pieza: Node3D = (m as Node).find_child(salas_def[k]["pieza"], true, false) as Node3D
	if p != null:
		var fuera: Vector3 = (p as Vector3) + pieza.global_basis.z.normalized() * 1.1
		_colocar(Terreno3D.celda_de(fuera), pieza.global_basis.z.normalized(), fuera)
	await _fundir(false)


## 22/12/2026: bajar por el hogar a la guarida del Canouro (la salida `a_hogar` del mapa). Solo con el hogar abierto: si no, no pasa nada (la comprobación va aquí y no solo en
## `a_tiro`, porque `usar` también lo llaman las pruebas y otros nodos).
func bajar_hogar() -> void:
	if not hogar_abierto:
		return
	var s: Node = (m as Node).find_child(HiloDemo.SALIDA_HOGAR, true, false)
	if s == null or not s.has_method("usar"):
		_decir("El hogar no lleva a ninguna parte (falta la salida %s)." % HiloDemo.SALIDA_HOGAR, 4.0)
		return
	await _fundir(true)
	_t_negro = -30.0                                   # cargando la cueva: el seguro del fundido no debe levantar el negro
	if not s.call("usar"):
		_t_negro = 0.0
		await _fundir(false)


func bajar_trampilla() -> void:
	var s: Node = (m as Node).find_child("cab_trampilla", true, false)
	if s == null or not s.has_method("usar"):
		_decir("La trampilla no lleva a ninguna parte (falta la pieza cab_trampilla).", 4.0)
		return
	await _fundir(true)
	_t_negro = -30.0                                   # cargando la cueva: el seguro del fundido no debe levantar el negro
	if not s.call("usar"):
		await _fundir(false)


## Lleva a la jugadora a una casilla (o a un punto exacto) mirando hacia `mira`.
func _colocar(c: Vector2i, mira: Vector3, punto: Variant = null) -> void:
	var j: Node3D = _jugadora()
	if j == null:
		return
	m.call("ir_a", c)
	var p: Vector3 = j.global_position
	if punto != null:
		p = Vector3((punto as Vector3).x, Terreno3D.y_pies(c), (punto as Vector3).z)
		j.global_position = p
	var lz: Node = get_tree().get_first_node_in_group("spellcaster")
	var control: Variant = lz.get("jugador") if lz != null else null
	if control is Node3D and control != j:
		(control as Node3D).global_position = p
	if j.has_method("girar_hacia"):
		j.call("girar_hacia", mira, 1.0, TAU)
	m.set("_foco", m.call("_centro", j))
	m.set("_camara_salto", true)


# ---------------------------------------------------------------------------------------------------------------------- pantalla

func _montar_hud() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 60
	add_child(capa)
	_fundido = ColorRect.new()
	_fundido.color = Color(0, 0, 0, 0)
	_fundido.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fundido.hide()
	capa.add_child(_fundido)
	var capa_aviso := CanvasLayer.new()
	capa_aviso.layer = 6
	add_child(capa_aviso)
	_aviso = Label.new()
	_aviso.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_aviso.position = Vector2(-340.0, -290.0)            # por encima de la caja de pergamino de las hojas
	_aviso.custom_minimum_size = Vector2(680.0, 0.0)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso.add_theme_font_size_override("font_size", 22)
	_aviso.add_theme_color_override("font_outline_color", Color.BLACK)
	_aviso.add_theme_constant_override("outline_size", 8)
	capa_aviso.add_child(_aviso)


func _fundir(a_negro: bool) -> void:
	_t_negro = 0.0
	_en_transicion = a_negro
	_fundido.show()
	var tw := create_tween()
	tw.tween_property(_fundido, "color:a", 1.0 if a_negro else 0.0, T_FUNDIDO)
	await tw.finished
	if not a_negro:
		_fundido.hide()
		_en_transicion = false


func _decir(texto: String, seg: float) -> void:
	dijo = texto
	_aviso.text = texto
	_t_aviso = seg
