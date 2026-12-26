extends Node
## 25/12/2026 · Nivel de prueba PtAserradero (tools\probar_aserradero.cmd). Pone lo que es de este nivel y no toca reglas: la noche (como en el puesto), la rampa de tablas, los
## faroles y la sala compuesta como la lámina 2 (cobertizo y noria al oeste de la rampa, la caseta de la reja arriba a la izquierda, sillares al pie de la terraza, tocón en la
## esquina). Los decorados grandes cierran sus casillas.
## MODELOS (`res://arte/bosque03/`, sin escalar). Si no existe un .glb, ese adorno no sale (la rampa y los faroles tienen primitiva).

const CARPETA: String = "res://arte/bosque03/"
const Cuestas = preload("res://mundo/cuestas_3d.gd")
const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const HORA_NOCHE: float = 22.5
const RAMPA: Rect2i = Rect2i(9, 9, 2, 2)           ## las casillas de la rampa del mapa
const COFRE := Vector2i(6, 5)
## Detrás y al este de la balanza está su marco: el carro del plato no tiene por dónde salir ni hay dónde ponerse a empujarlo.
const CIERRA_BALANZA: Array = [Vector2i(13, 6), Vector2i(14, 6), Vector2i(15, 6), Vector2i(16, 6), Vector2i(16, 7), Vector2i(16, 8)]
## [casilla, desplazamiento en casillas]: dos al pie de la rampa. El tercero solo si la balanza no trae los suyos.
const FAROLES: Array = [[Vector2i(8, 10), Vector2(0.35, 0.35)], [Vector2i(11, 10), Vector2(-0.35, 0.35)]]
const FAROL_BALANZA: Array = [Vector2i(13, 7), Vector2(-0.3, -0.38)]
const ALTO_FAROL: float = 1.75
const LUZ_FAROL_MODELO := Vector3(0.0, 1.58, 0.54)
## nombre, sitio en casillas (x, z), casilla que da la altura del suelo, casillas que cierra, si la jugadora choca con su contorno (false = la casilla entera)
const DECORADO: Array = [
	["as_caseta", Vector2(6.5, 5.93), Vector2i(6, 5), [Vector2i(5, 4), Vector2i(6, 4), Vector2i(7, 4), Vector2i(5, 5), Vector2i(7, 5), Vector2i(5, 6), Vector2i(7, 6)], false],
	["as_cobertizo", Vector2(5.5, 10.7), Vector2i(5, 11), [Vector2i(4, 10), Vector2i(5, 10), Vector2i(6, 10), Vector2i(4, 11), Vector2i(5, 11), Vector2i(6, 11)], true],
	["as_noria", Vector2(3.6, 10.45), Vector2i(3, 10), [Vector2i(3, 9), Vector2i(3, 10), Vector2i(3, 11)], true],
	["as_tablones", Vector2(3.5, 12.5), Vector2i(3, 12), [Vector2i(3, 12)], true],
	["as_virutas", Vector2(6.4, 12.15), Vector2i(6, 12), [], false],
	["as_tocon", Vector2(16.55, 11.5), Vector2i(16, 11), [Vector2i(16, 11)], true],
	["as_sillar_triskel", Vector2(12.0, 9.09), Vector2i(12, 9), [Vector2i(12, 9)], true],
	["ca_sillares", Vector2(14.9, 9.07), Vector2i(14, 9), [Vector2i(14, 9), Vector2i(15, 9)], true],
]
## Luz de los faroles que traen los modelos: nombre -> posiciones (en el modelo).
const LUCES: Dictionary = {
	"as_caseta": [Vector3(-1.28, 1.61, 1.62), Vector3(1.28, 1.61, 1.62)],
	"as_cobertizo": [Vector3(-1.9, 2.08, 1.6), Vector3(1.9, 2.08, 1.6)],
}
## Luces bajas y cálidas sin farol, [casilla x, z, alto, energía, alcance en casillas]: los dos carros, el tocón y la noria no se pierden en la noche.
const RELLENOS: Array = [[13.3, 13.3, 1.9, 1.4, 1.5], [16.0, 12.4, 1.6, 0.8, 1.4], [4.6, 12.4, 1.7, 0.9, 1.6], [10.5, 12.4, 1.8, 0.9, 1.4]]
const COFRE_AL_HUECO: float = 0.65               ## casillas hacia el sur: en el centro de su casilla el cofre quedaba metido en el muro del fondo de la caseta
const SIERRA_VAIVEN: float = 0.12
const VEL_NORIA: float = 0.7                       ## rad/s

var _duracion_previa: float = -1.0
var _hora_previa: float = -1.0
var _sierra: Node3D = null
var _sierra_y: float = 0.0
var _rueda: Node3D = null
var _t: float = 0.0


func _ready() -> void:
	var m: Node3D = get_parent() as Node3D
	while Niveles._jugador(get_tree()) == null:
		await get_tree().process_frame
	CicloDia3D.montar(m, true)
	_duracion_previa = CicloDia3D.DURACION_DIA_S
	_hora_previa = CicloDia3D.HORA
	CicloDia3D.DURACION_DIA_S = 0.0
	CicloDia3D.HORA = HORA_NOCHE
	_poner_rampa(m)
	_poner_decorado(m)
	for c: Vector2i in CIERRA_BALANZA:
		Terreno3D.bloquear_celda(c)
	for f in FAROLES:
		_poner_farol(m, f[0], f[1])
	if not ResourceLoader.exists(CARPETA + "as_balanza_marco.glb"):
		_poner_farol(m, FAROL_BALANZA[0], FAROL_BALANZA[1])
	_sacar_cofre(m)
	_alumbrar_cofre(m)
	for r: Array in RELLENOS:
		var sitio := Vector2i(int(r[0]), int(r[1]))
		_luz(m, Vector3(float(r[0]) * Terreno3D.casilla, Terreno3D.y_pies(sitio) + float(r[2]), float(r[1]) * Terreno3D.casilla), float(r[3]), float(r[4]))


func _process(delta: float) -> void:
	_t += delta
	if _sierra != null:
		_sierra.position.y = _sierra_y + SIERRA_VAIVEN * sin(_t * 4.5)
	if _rueda != null:
		_rueda.rotation.x = fposmod(_rueda.rotation.x + VEL_NORIA * delta, TAU)


func _exit_tree() -> void:
	if _duracion_previa >= 0.0:
		CicloDia3D.DURACION_DIA_S = _duracion_previa
		CicloDia3D.HORA = _hora_previa


func _modelo(nombre: String) -> Node3D:
	var ruta: String = CARPETA + nombre + ".glb"
	if not ResourceLoader.exists(ruta):
		return null
	var escena: PackedScene = load(ruta) as PackedScene
	return escena.instantiate() as Node3D if escena != null else null


func _poner_decorado(m: Node3D) -> void:
	var s: float = Terreno3D.casilla
	for d in DECORADO:
		var n: Node3D = _modelo(String(d[0]))
		if n == null:
			continue
		var sitio: Vector2 = d[1]
		n.position = Vector3(sitio.x * s, Terreno3D.y_pies(d[2]), sitio.y * s)
		m.add_child(n)
		for c: Vector2i in d[3]:
			if bool(d[4]):
				Terreno3D.bloquear_celda(c, n)
			else:
				Terreno3D.bloquear_celda(c)
		for p: Vector3 in LUCES.get(d[0], []):
			_luz(n, p, 1.2, 1.7)
		if d[0] == "as_cobertizo":
			_sierra = n.find_child("sierra", true, false) as Node3D
			if _sierra != null:
				_sierra_y = _sierra.position.y
		elif d[0] == "as_noria":
			_rueda = n.find_child("rueda", true, false) as Node3D


func _luz(padre: Node3D, pos: Vector3, energia: float, alcance_casillas: float) -> OmniLight3D:
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.64, 0.3)
	luz.light_energy = energia
	luz.omni_range = Terreno3D.casilla * alcance_casillas
	luz.position = pos
	padre.add_child(luz)
	return luz


## La rampa de tablas: `as_rampa_tablas` (origen en el centro del borde bajo, sube hacia -Z) o, sin modelo, tablas atravesadas con un larguero a cada lado.
func _poner_rampa(m: Node3D) -> void:
	var s: float = Terreno3D.casilla
	var pie := Vector3((float(RAMPA.position.x) + float(RAMPA.size.x) * 0.5) * s, Terreno3D.y_pies(Vector2i(RAMPA.position.x, RAMPA.end.y)), float(RAMPA.end.y) * s)
	var rampa: Node3D = _modelo("as_rampa_tablas")
	if rampa != null:
		rampa.position = pie
		m.add_child(rampa)
		return
	rampa = Node3D.new()
	rampa.name = "RampaTablas"
	rampa.position = pie
	m.add_child(rampa)
	var largo: float = float(RAMPA.size.y) * s
	var ancho: float = float(RAMPA.size.x) * s - 0.1
	var cuesta := Node3D.new()                        # inclinada: su -Z sube
	cuesta.rotation.x = atan2(Terreno3D.ALTO_NIVEL, largo)
	rampa.add_child(cuesta)
	var tramo: float = Vector2(largo, Terreno3D.ALTO_NIVEL).length()
	var n: int = 11
	var paso: float = tramo / float(n)
	var tonos: Array = [Geo.material(Color(0.66, 0.43, 0.21)), Geo.material(Color(0.54, 0.34, 0.16))]
	for i in n:
		Geo.caja(cuesta, Vector3(ancho, 0.06, paso - 0.07), Vector3(0.0, 0.0, -paso * (float(i) + 0.5)), tonos[i % 2])
	var canto: Material = Geo.material(Color(0.36, 0.22, 0.10))
	for x in [-1.0, 1.0]:
		Geo.caja(cuesta, Vector3(0.14, 0.12, tramo), Vector3(float(x) * ancho * 0.5, 0.03, -tramo * 0.5), canto)


func _sacar_cofre(m: Node3D) -> void:
	var puzle: Puzle3D = m.get_node_or_null("Puzles") as Puzle3D
	var cofre: Node3D = puzle.nodo("as_cofre") as Node3D if puzle != null else null
	if cofre != null:
		cofre.position.z += COFRE_AL_HUECO * Terreno3D.casilla


## Una luz baja y cálida dentro de la caseta: el cofre se ve desde fuera, que es lo que se gana.
func _alumbrar_cofre(m: Node3D) -> void:
	var luz: OmniLight3D = _luz(m, Terreno3D.centro_de(COFRE, Terreno3D.y_pies(COFRE)) + Vector3(0.0, 1.2, 1.7), 1.6, 1.3)
	luz.name = "LuzCofre"


func _poner_farol(m: Node3D, c: Vector2i, d: Vector2) -> void:
	var p: Vector3 = Terreno3D.centro_de(c) + Vector3(d.x, 0.0, d.y) * Terreno3D.casilla
	p.y = Terreno3D.y_pies(c)
	var farol: Node3D = _modelo("as_farol_poste")
	var donde: Vector3 = LUZ_FAROL_MODELO + Vector3(0.0, 0.0, 0.15)
	if farol == null:
		donde = Vector3(0.0, ALTO_FAROL + 0.15, 0.3)
		farol = Node3D.new()
		var madera: Material = Geo.material(Color(0.22, 0.13, 0.07))
		var hierro: Material = Geo.material(Color(0.14, 0.14, 0.16), true)
		Geo.caja(farol, Vector3(0.14, ALTO_FAROL, 0.14), Vector3(0.0, ALTO_FAROL * 0.5, 0.0), madera)
		var cristal := StandardMaterial3D.new()
		cristal.albedo_color = Color(1.0, 0.50, 0.14)
		cristal.emission_enabled = true
		cristal.emission = cristal.albedo_color
		cristal.emission_energy_multiplier = 1.5
		Geo.caja(farol, Vector3(0.24, 0.3, 0.24), Vector3(0.0, ALTO_FAROL + 0.15, 0.0), cristal)
		for y in [ALTO_FAROL, ALTO_FAROL + 0.32]:
			Geo.caja(farol, Vector3(0.34, 0.06, 0.34), Vector3(0.0, float(y), 0.0), hierro)
	farol.position = p
	m.add_child(farol)
	_luz(farol, donde, 2.2, 2.6)
