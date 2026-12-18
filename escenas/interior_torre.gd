extends "res://escenas/interior_palloza.gd"
## El mismo rellano del mundo sirve a las cinco plantas. Cada sala es una escena editable bajo Plantas.
## La visita conserva las transiciones de escalera, la audiencia y los cofres en sus plantas.
const RADIO := 3
const PUNTOS: Dictionary = {
	# 14/11: (±2, −2) caía en el muro redondo y los cofres quedaban dentro de la pared: van a los lados de Marimanta.
	# 12/12 (revisión B3): Marimanta da un paso al frente y deja detrás su escritorio y sus dos cofres (antes estaban en primer plano).
	"marimanta": Vector2i(0, -1),
	"cofre_uniforme": Vector2i(1, -2),
	"cofre_agua": Vector2i(-1, -2),
	"cofre_magico": Vector2i(-2, 1),
}
## 14/11 (decisión de Pablo): LA AUDIENCIA SUBE AL DESPACHO. Marimanta y sus dos cofres viven en la planta 4; el cofre mágico se queda
## en el aula, que es un servicio y no tiene sentido subirlo cuatro plantas. La casilla de cada uno no cambia (PUNTOS): cambia la planta.
## El mobiliario de aula y despacho deja libres las casillas de sus puntos.
const PLANTA_DE: Dictionary = {
	"marimanta": 4,
	"cofre_uniforme": 4,
	"cofre_agua": 4,
	"cofre_magico": 0,
}
const PLANTAS: Array = [
	{"nombre": "Torre Verde · el aula"},
	{"nombre": "Torre Verde · sala de estudio"},
	{"nombre": "Torre Verde · biblioteca"},
	{"nombre": "Torre Verde · celdas"},
	{"nombre": "Torre Verde · despacho de la Maestre"},
]

## Semiancho del tramo caminable entre las barandillas.
const MEDIO_TRAMO := 0.65
## El umbral de la puerta, solo en la planta baja (arriba el sur es muro: no se puede salir desde un piso alto).
const SALIDA_PUERTA := Vector2i(0, 3)
const SIN_SALIDA := Vector2i(0, 99)

## 12/12 (revisión del interior, A5): lo que se usa con E en cada planta, aparte de Marimanta y los cofres (eso lo lleva la visita).
## `nodo` es la ruta dentro de la planta; cada E dice la frase siguiente. `accion` = "descansar" en la cama de Mid.
## El archivo de mapas no tiene mueble propio: se toma la posición de su rótulo (Rotulos/…), que en el juego está escondido.
const ALCANCE_USO := 1.6
const USOS: Array = [
	[   # 0 · el aula
		{"nodo": "Habitantes/AprendizUno", "pista": "[E] Hablar", "frases": [
			"Aprendiz · ¿Tú eres la de Terra Fina? Aquí abajo copiamos runas hasta que la Maestre nos deja subir.",
			"Aprendiz · Arriba están la sala de estudio, la biblioteca y las celdas. El despacho, arriba del todo."]},
		{"nodo": "Habitantes/AprendizDos", "pista": "[E] Hablar", "frases": [
			"Aprendiz · Si te sobra tinta, no la gastes en el aula: la Maestre cuenta los tinteros.",
			"Aprendiz · Yo voy por mi tercer intento del Nivel I. Este año es el bueno."]},
		{"nodo": "Habitantes/AprendizTres", "pista": "[E] Hablar", "frases": [
			"Aprendiz · Lo que no te quepa en la mochila, déjalo en el cofre mágico de la esquina.",
			"Aprendiz · Los del gorro verde te cambian cualquier cosa. Luego no digas que no te avisé."]},
		{"nodo": "HuecoCentral", "pista": "[E] Mirar la piedra rúnica", "alcance": 2.0, "frases": [
			"Es una piedra de la vieja torre arcana. De ella sube la luz que atraviesa las cinco plantas: el ojo de la torre."]},
	],
	[   # 1 · la sala de estudio
		{"nodo": "Muebles/Atril", "pista": "[E] Leer el atril", "frases": [
			"«La Torre Verde se alzó sobre las piedras de la vieja torre arcana. Quien estudia aquí, estudia para que los Sumicios no vuelvan a olvidar.»",
			"«Nivel I: Historia, Botánica y Herboristería, Orientación y Cuaderno de Campo, y Competencia Rúnica.»"]},
		{"nodo": "Habitantes/AprendizUno", "pista": "[E] Hablar", "frases": [
			"Aprendiz · Shh, que estoy repasando las runas de tierra. Las de agua me las sé de memoria."]},
		{"nodo": "Habitantes/AprendizDos", "pista": "[E] Hablar", "frases": [
			"Aprendiz · Dicen que la Maestre aprobó el Nivel I con tu edad. Yo no me lo creo."]},
		{"nodo": "Habitantes/AprendizTres", "pista": "[E] Hablar", "frases": [
			"Aprendiz · La escalera sigue hasta el despacho. Si subes, no corras: la Maestre oye los pasos."]},
		{"nodo": "HuecoCentral", "pista": "[E] Asomarse al hueco", "alcance": 2.0, "frases": [
			"Por el hueco sube la luz de la piedra rúnica del aula. Aquí huele a las hierbas que se secan en la pared."]},
	],
	[   # 2 · la biblioteca
		{"nodo": "Estanteria/ArmarioMapas", "pista": "[E] Archivo de mapas", "frases": [
			"El archivo de mapas está cerrado con llave. Los mapas de la torre están prohibidos hasta el Nivel I."]},
		{"nodo": "Habitantes/AyudanteArchivo", "pista": "[E] Hablar", "frases": [
			"Ayudante · El archivo está cerrado para los de primero. Órdenes de la Maestre: cada uno hace sus propios mapas.",
			"Ayudante · Cuando tengas el Nivel I, ven a verme. Hay mapas de sitios que ni te imaginas."]},
		{"nodo": "Habitantes/Lector", "pista": "[E] Hablar", "frases": [
			"Lector · Shh. Botánica e historia, en los anaqueles de la izquierda. Los de la derecha los estoy usando yo."]},
		{"nodo": "Muebles/Anaquel", "pista": "[E] Hojear un libro", "frases": [
			"«Herbario de la Fraga»: el helecho común crece donde el suelo guarda el agua.",
			"«Aves del norte»: el mirlo hace el nido bajo, entre raíces y piedras."]},
		{"nodo": "Muebles/Anaquel2", "pista": "[E] Hojear un libro", "frases": [
			"«Crónica de la Noche de la Fada»: las últimas páginas están arrancadas.",
			"«Runas básicas, tomo I»: el mismo que usabas en Terra Fina, con más notas al margen."]},
		{"nodo": "HuecoCentral", "pista": "[E] Asomarse al hueco", "alcance": 2.0, "frases": [
			"La luz del hueco llega hasta aquí sin perder fuerza. Dicen que se puede leer a su lado toda la noche."]},
	],
	[   # 3 · las celdas
		{"nodo": "Muebles/Cama4", "pista": "[E] Descansar", "accion": "descansar", "frases": [
			"Mid descansa un rato en su celda. Vida y tinta al máximo; partida guardada."]},
		{"nodo": "Habitantes/AprendizEnCelda", "pista": "[E] Hablar", "frases": [
			"Aprendiz · Esa cama es la tuya. Dormir aquí sale gratis: es lo único gratis en Monte Sumicio."]},
		{"nodo": "Habitantes/AprendizEnCeldaNorte", "pista": "[E] Hablar", "frases": [
			"Aprendiz · Si oyes a la Maestre cerrar la puerta de golpe, mejor no subas."]},
		{"nodo": "HuecoCentral", "pista": "[E] Asomarse al hueco", "alcance": 2.0, "frases": [
			"Desde las celdas se ve el hueco a oscuras, con el brillo verde al fondo. Se duerme bien con esa luz."]},
	],
	[   # 4 · el despacho
		{"nodo": "Muebles/Escritorio", "pista": "[E] Mirar el escritorio", "antes_que_maestre": true, "frases": [
			"Sobre el escritorio de la Maestre hay cartas lacradas con el sello de Terra Fina. Mejor no tocarlas."]},
		{"nodo": "HuecoCentral", "pista": "[E] Mirar el cristal", "alcance": 2.0, "frases": [
			"El cristal flota sobre el hueco y recoge la luz que sube desde el aula. La Maestre no le quita ojo."]},
	],
]
## 12/12: el fondo de la torre (antes, el cielo del exterior por encima de los muros: la sala parecía flotar). Penumbra verdosa.
const FONDO_TORRE := Color(0.14, 0.15, 0.13)

var planta := 0
var _vueltas: Dictionary = {}
@onready var _plantas: Node3D = $Plantas
var _planta_anterior := -1
var _fov_base: float
## Lo que la visita coloca en la sala y no monta esta escena (Marimanta, el cofre del uniforme, el legendario, el cofre mágico):
## [nodo, planta en la que vive, si se veía por sí mismo]. Se registran con `registrar`, porque algunos (el cofre del uniforme) no son
## hijos de la sala y la sala no puede encontrarlos de otro modo.
var _invitados: Array = []


func montar() -> void:
	if _montada:
		return
	_montada = true
	torre = true
	entrada = Vector2i(0, 2)
	position = Terreno3D.centro_de(centro, Terreno3D.alto_suelo)
	for sala in _plantas.get_children():
		for grupo in ["Magia", "Atrezo"]:
			_poblar_magia(sala.get_node_or_null(grupo))
		_montar_colisiones(sala)
		_preparar_planta(sala)
	_construir()
	_ajustar_camara()
	_fondo_en_penumbra()


## 12/12 (revisión A2): los rótulos de cada planta son notas de edición; en el juego se esconden (en el editor se siguen viendo).
## El muro de granito y cal mide su zócalo desde el suelo de la sala, que en el juego ya no está en y = 0.
func _preparar_planta(sala: Node) -> void:
	var rotulos := sala.get_node_or_null("Rotulos") as Node3D
	if rotulos != null:
		rotulos.hide()
	for n in sala.find_children("*", "MeshInstance3D", true, false):
		var mat := (n as MeshInstance3D).material_override as ShaderMaterial
		if mat != null and mat.shader != null and mat.shader.resource_path.ends_with("muro_torre_sumicio.gdshader"):
			mat.set_shader_parameter("suelo_y", global_position.y)


## 12/12 (decisión de Pablo MS-363: «más densidad, ya que tenemos más assets (del tipo mágico)»). Cada Marker3D del nodo Magia de una
## planta lleva en metadata/pieza una pieza del pack Lost Cave (cristales, frascos, velas, plantas que brillan). El pack está fuera de git
## (tools\preparar_lostcave.cmd): si no está, la planta sale sin ellas. metadata/luz añade un brillo de ese color.
## Se ponen y se mueven en el editor (herramientas/color_plantas_torre.py las coloca la primera vez).
## 12/12 (B3-B5): el nodo Atrezo funciona igual, con piezas de Lost Cave que no brillan (libros, sacos, escalera de mano);
## lo coloca herramientas/distribuir_torre.py.
const PIEZA_MAGIA := "res://arte/lostcave/piezas/%s.tscn"


func _poblar_magia(magia: Node) -> void:
	if magia == null:
		return
	for marca in magia.get_children():
		if not marca is Node3D or marca.get_child_count() > 0:
			continue
		var nombre := String(marca.get_meta("pieza", ""))
		var ruta := nombre if nombre.begins_with("res://") else PIEZA_MAGIA % nombre
		if nombre == "" or not ResourceLoader.exists(ruta):
			continue
		var pieza := (load(ruta) as PackedScene).instantiate()
		marca.add_child(pieza)
		_apagar_emision(pieza, marca.get_meta("luz", Color.WHITE))
		if marca.has_meta("luz"):
			var brillo := OmniLight3D.new()
			brillo.light_color = marca.get_meta("luz")
			brillo.light_energy = 0.8
			brillo.omni_range = 2.6
			brillo.position = Vector3(0.0, 0.5, 0.0)
			marca.add_child(brillo)


## Los cristales y las plantas de Lost Cave brillan a 2,4 (pensado para la cueva a oscuras): con la luz de la torre salían blancos.
## Aquí se bajan a EMISION_MAGIA para que se vea su color. Copia del material: la cueva no cambia.
const EMISION_MAGIA := 0.45


## `tinte`: el color de su brillo (metadata/luz). La textura de los cristales es casi blanca; teñidos se leen como cristal azul o rojo.
func _apagar_emision(pieza: Node, tinte: Color) -> void:
	for m in pieza.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for s in mi.get_surface_override_material_count():
			var mat := mi.get_active_material(s) as BaseMaterial3D
			if mat == null or not mat.emission_enabled:
				continue
			var copia := mat.duplicate() as BaseMaterial3D
			copia.emission_energy_multiplier = minf(copia.emission_energy_multiplier, EMISION_MAGIA)
			# Metálicos al 100 % y sin nada que reflejar, los cristales se veían grises: así enseñan su azul o su rojo.
			copia.metallic = minf(copia.metallic, 0.25)
			copia.albedo_color = copia.albedo_color * tinte.lerp(Color.WHITE, 0.25)
			copia.emission = tinte
			mi.set_surface_override_material(s, copia)


## La cámara de la torre usa el ambiente del mundo, pero con fondo liso en penumbra en vez del cielo.
func _fondo_en_penumbra() -> void:
	var mundo := camara.get_world_3d()
	var base: Environment = mundo.environment if mundo != null else null
	var ambiente := base.duplicate() as Environment if base != null else Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = FONDO_TORRE
	if base == null or base.sky == null:
		ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		ambiente.ambient_light_color = Color(0.55, 0.55, 0.5)
	camara.environment = ambiente


## Lo que Mid tiene al alcance en esta planta (`USOS`), el más cercano, o {} si no hay nada.
func uso_cerca(p: Vector3) -> Dictionary:
	var sala := _plantas.get_child(planta)
	var mejor := {}
	var cerca := INF
	for uso in USOS[planta]:
		var n := sala.get_node_or_null(String(uso["nodo"])) as Node3D
		if n == null:
			continue
		# El ojo de la torre se mira desde fuera de su barandilla: tiene alcance propio. Se compara lo que sobra hasta el alcance.
		var d := Vector2(p.x - n.global_position.x, p.z - n.global_position.z).length() - float(uso.get("alcance", ALCANCE_USO))
		if d < 0.0 and d < cerca:
			cerca = d
			mejor = uso
	return mejor


## Dónde está la cosa de `uso` en la planta actual (global).
func posicion_uso(uso: Dictionary) -> Vector3:
	var n := _plantas.get_child(planta).get_node_or_null(String(uso.get("nodo", ""))) as Node3D
	return n.global_position if n != null else global_position


## La frase que toca de `uso` (cada E, la siguiente). Si es un habitante, gira la cabeza y habla.
func usar(uso: Dictionary) -> String:
	var clave := "%d:%s" % [planta, uso["nodo"]]
	var vuelta := int(_vueltas.get(clave, 0))
	_vueltas[clave] = vuelta + 1
	var n := _plantas.get_child(planta).get_node_or_null(String(uso["nodo"]))
	if n != null and n.has_method("hablar"):
		n.hablar()
	var frases: Array = uso["frases"]
	return String(frases[vuelta % frases.size()])


## Cambia de planta. Lo llama la visita entre los dos tramos del fundido.
func ir_a_planta(n: int) -> void:
	planta = clampi(n, 0, PLANTAS.size() - 1)
	_construir()


## En qué planta vive un punto de interés (`PUNTOS`).
func planta_de(sitio: String) -> int:
	return int(PLANTA_DE.get(sitio, 0))


## Apunta un nodo que la visita coloca en la sala, para esconderlo cuando no estemos en su planta.
func registrar(n: Node3D, sitio: String) -> void:
	if n == null:
		return
	_invitados.append([n, planta_de(sitio), n.visible])
	_aplicar_invitados()


func puede_subir() -> bool:
	return planta < PLANTAS.size() - 1


func puede_bajar() -> bool:
	return planta > 0


func llegada(delta: int) -> Vector3:
	var sala := _plantas.get_child(planta)
	var rellano := sala.get_node("Bajada/Llegada" if delta > 0 else "Subida/Llegada") as Marker3D
	return rellano.global_position


## El cambio ocurre al atravesar la línea de Cambio en el sentido del tramo.
func cambio_por_posicion(anterior: Vector3, actual: Vector3) -> int:
	var sala := _plantas.get_child(planta)
	if puede_subir() and _cruza(sala.get_node("Subida"), anterior, actual):
		return 1
	if puede_bajar() and _cruza(sala.get_node("Bajada"), anterior, actual):
		return -1
	return 0


func _cruza(tramo: Node3D, anterior: Vector3, actual: Vector3) -> bool:
	var inicio := tramo.get_node("Inicio") as Marker3D
	var fin := tramo.get_node("Fin") as Marker3D
	var cambio := tramo.get_node("Cambio") as Marker3D
	var eje := Vector2(fin.global_position.x - inicio.global_position.x, fin.global_position.z - inicio.global_position.z).normalized()
	var a := Vector2(anterior.x - cambio.global_position.x, anterior.z - cambio.global_position.z)
	var b := Vector2(actual.x - cambio.global_position.x, actual.z - cambio.global_position.z)
	var antes := a.dot(eje)
	var despues := b.dot(eje)
	if antes >= 0.0 or despues < 0.0:
		return false
	var cruce := a.lerp(b, -antes / (despues - antes))
	return absf(cruce.cross(eje)) <= MEDIO_TRAMO


func nombre_planta() -> String:
	return String(PLANTAS[planta]["nombre"])


## Ocultar una planta también retira sus cuerpos físicos. El mobiliario se conserva al volver a ella.
func _construir() -> void:
	salida = SALIDA_PUERTA if planta == 0 else SIN_SALIDA
	for sala in _plantas.get_children():
		var activa := sala.get_index() == planta
		sala.visible = activa
		sala.process_mode = Node.PROCESS_MODE_INHERIT if activa else Node.PROCESS_MODE_DISABLED
	_aplicar_limites()
	_registrar_tramos()
	_aplicar_invitados()


func _registrar_tramos() -> void:
	Terreno3D.rampas_acotadas.clear()
	var sala := _plantas.get_child(planta)
	for nombre in ["Subida", "Bajada"]:
		var tramo := sala.get_node_or_null(nombre)
		if tramo == null:
			continue
		var inicio := (tramo.get_node("Inicio") as Marker3D).global_position
		var fin := (tramo.get_node("Fin") as Marker3D).global_position
		inicio.y -= global_position.y
		fin.y -= global_position.y
		Terreno3D.rampas_acotadas.append({"inicio": inicio, "fin": fin, "semiancho": MEDIO_TRAMO})


func _aplicar_limites() -> void:
	# El GridMap sigue delimitando la sala. Cada planta comparte perímetro y cambia el umbral del sur.
	for z in range(-RADIO, RADIO + 1):
		for x in range(-RADIO, RADIO + 1):
			var v := Vector2i(x, z)
			var c := centro + v
			Terreno3D.liberar_celda(c)
			if v != salida and es_muro(v):
				Terreno3D.bloquear_celda_completa(c)


## Enseña a Marimanta y a los cofres solo en su planta. Al salir de su planta se apunta si se veían por sí mismos (el cofre legendario
## está oculto hasta que Marimanta recibe el trabajo) para no «encenderlos» al volver.
func _aplicar_invitados() -> void:
	for inv in _invitados:
		var n: Node3D = inv[0]
		if not is_instance_valid(n):
			continue
		var suya := int(inv[1])
		if _planta_anterior == suya and _planta_anterior != planta:
			inv[2] = n.visible
		n.visible = planta == suya and bool(inv[2])
	_planta_anterior = planta


## 12/12 (revisión B5, Pablo: «haz también B3 a B5»): Mid se veía muy pequeña porque la cámara abarcaba la sala entera, de 12 m.
## La cámara se acerca y se cierra (FOV 58 → 40, a 9,6 m del foco): a la altura de Mid sigue cabiendo el ancho de la sala, así que no se
## mueve de lado; solo acompaña a Mid hacia el norte y el sur, frenando en los bordes (como en las salas confinadas, 20/11).
## El ángulo y la orientación no cambian nunca (cámara fija). Mid sale el doble de alta que antes.
const CAMARA_FOV := 40.0
const CAMARA_DISTANCIA := 9.6
## Altura del foco sobre el suelo y límites del foco en z (local de la sala): con 2,2 el borde de abajo llega justo al muro sur.
const CAMARA_ALTO_FOCO := 0.5
const CAMARA_Z_MIN := -3.0
const CAMARA_Z_MAX := 2.2
const CAMARA_SUAVE := 6.0
var _foco_z := 0.0


func _ajustar_camara() -> void:
	camara.fov = CAMARA_FOV
	_fov_base = camara.fov
	get_viewport().size_changed.connect(_encuadrar)
	_encuadrar()
	_colocar_camara()


## La visita lo llama cada fotograma con la posición de Mid (global). `de_golpe` al entrar o al cambiar de planta, tras el fundido.
func seguir(p: Vector3, delta: float, de_golpe := false) -> void:
	var objetivo := clampf(to_local(p).z, CAMARA_Z_MIN, CAMARA_Z_MAX)
	_foco_z = objetivo if de_golpe else lerpf(_foco_z, objetivo, 1.0 - exp(-CAMARA_SUAVE * delta))
	_colocar_camara()


func _colocar_camara() -> void:
	var foco := Vector3(0.0, CAMARA_ALTO_FOCO, _foco_z)
	camara.position = foco + camara.transform.basis.z.normalized() * CAMARA_DISTANCIA


## B4: el cristal que flota sobre el hueco del despacho gira despacio y sube y baja un poco.
func _process(delta: float) -> void:
	var cristal := _plantas.get_child(planta).get_node_or_null("HuecoCentral/CristalFlotante") as Node3D
	if cristal == null or not is_visible_in_tree():
		return
	cristal.rotate_y(delta * 0.5)
	cristal.position.y = 0.75 + sin(Time.get_ticks_msec() * 0.0015) * 0.05


func _encuadrar() -> void:
	var ventana := get_viewport().get_visible_rect().size
	var aspecto := ventana.x / maxf(ventana.y, 1.0)
	var ajuste := maxf(1.0, (16.0 / 9.0) / maxf(aspecto, 0.01))
	camara.fov = minf(85.0, rad_to_deg(2.0 * atan(tan(deg_to_rad(_fov_base * 0.5)) * ajuste)))


func contiene(c: Vector2i) -> bool:
	return Rect2i(centro - Vector2i(RADIO, RADIO), Vector2i(RADIO * 2 + 1, RADIO * 2 + 1)).has_point(c)


## ¿La casilla (desde `centro`) es muro o queda fuera de la sala? (lo usa la prueba para que nada se ponga dentro de la pared)
static func es_muro(v: Vector2i) -> bool:
	return maxi(absi(v.x), absi(v.y)) >= RADIO


## El punto del mundo de un sitio de la sala (`PUNTOS`).
func punto(sitio: String) -> Vector3:
	var c: Vector2i = centro + (PUNTOS[sitio] as Vector2i)
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))
