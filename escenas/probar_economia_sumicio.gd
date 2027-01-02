extends Node
## 2/1/2027 · PROBAR LA ECONOMÍA DE PRUEBA (nucleo/economia_prueba.gd): Monte Sumicio con la visita admitida y el uniforme puesto, fuego + Flecha en la página 1,
## 30 de oro, 2 de carne de jabalí (como si viniera de cazar en la Fraga) y la jugadora junto a la olla. Partida vacía en carpeta propia; no se guarda nada.
##   godot --path . res://escenas/PruebaEconomiaSumicio.tscn
## Lo usa `tools\probar_economia_sumicio.cmd`.

const EconomiaPrueba = preload("res://nucleo/economia_prueba.gd")
const ESCENA := "res://escenas/PruebaMonteSumicio.tscn"
const CARPETA := "user://partidas_probar_economia_sumicio/"
const ORO := 30
const CARNE := 2
const SITIO := Vector3(38.35, 0.0, 22.3)      ## al oeste de la olla, mirándola
const GLIFOS := ["flecha", "haz", "muro", "rebote", "raido", "buscar", "suelo", "retardo"]    ## los de la ruta al llegar a Sumicio

var lista := false
var nivel: Node


func _ready() -> void:
	Partida.carpeta = CARPETA
	Partida.AUTOGUARDADO = false
	EconomiaPrueba.activa = true
	preparar_partida()
	nivel = (load(ESCENA) as PackedScene).instantiate()
	add_child(nivel)
	await _colocar()
	lista = true
	print("PROBAR_ECONOMIA_SUMICIO listo")


## Partida vacía con la admisión hecha, el uniforme recogido (la tendera despacha), el oro y la carne.
static func preparar_partida() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Misiones.nuevo()
	Estadisticas.reiniciar()
	Repertoire.recordados = []
	for f in [HiloDemo.F_GUARDIA_SUMICIO, "montesumicio.torre.admitida", "montesumicio.torre.uniforme_recogido"]:
		Flags.i().poner(f)
	Estado.i().agregar("atuendo_sumicio")
	Estado.i().dar_oro(ORO - Estado.i().oro)
	Estado.i().agregar("carne_jabali", CARNE)


func _colocar() -> void:
	var visita := nivel.get_node("Visita")
	var lanzador: Lanzador3D = null
	while visita.get("_mid") == null or not visita.is_physics_processing() or lanzador == null or not bool(lanzador.jugador.puede_lanzar()):
		await get_tree().process_frame
		lanzador = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	var mid: Jugador3D = visita.get("_mid")
	Atuendos.poner(mid.pj, "atuendo_sumicio")
	poner_libro(lanzador)
	CicloDia3D.HORA = 12.0
	var p := Vector3(SITIO.x, Terreno3D.y_pies(Terreno3D.celda_de(SITIO)) + Terreno3D.realce_en(SITIO), SITIO.z)
	mid.pj.position = p
	mid.position = p
	mid.mirar_hacia(Vector3.RIGHT)


static func poner_libro(lanzador: Lanzador3D) -> void:
	for g in GLIFOS:
		Repertoire.unlock_sigil(g)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("fuego")
	lanzador.place_sigil("flecha")
