extends "res://laboratorios/piloto_cueva/piloto_cueva_v5.gd"
## COPIA JUGABLE del concepto de GRAFOS de la Cueva de Terra Fina (29/12/2026; Pablo: «si, monta la copia jugable de la cueva»).
## Es escenas/cueva_terra_fina.gd con las salas de ESTE plano (CuevaTerrafinaConcepto01, que escribe tools/montar_cueva_concepto.py). No está en la ruta.
##
## PARTIDA APARTE: guarda y lee en `CARPETA_PARTIDAS`, así que ni pisa ni usa las partidas de la demo. El kit es el de la cueva de la ruta (fuego y flecha,
## dos huecos de glifo) y lo pone la escena (`kit`).
const NIVEL_COPIA: String = "CuevaTerrafinaConcepto01"
const CARPETA_PARTIDAS: String = "user://partidas_cueva_concepto"

## Tema y casilla de la antorcha de pie de cada sala (junto a una pared y lejos de sus piezas), como en cueva_terra_fina.gd.
const SALAS_TF: Array = [
	["boca", Vector2i(10, 116)],             # La entrada
	["mina", Vector2i(30, 110)],             # Galería de los gatopedros
	["este", Vector2i(32, 97)],              # Cruce de los braseros
	["galeria_este", Vector2i(12, 93)],      # La vagoneta contra el muro
	["charca", Vector2i(43, 86)],            # El muro que suena hueco
	["santuario_este", Vector2i(40, 83)],    # El secreto de las sombras
	["galeria_oeste", Vector2i(21, 84)],     # La vía de la vagoneta
	["cristales", Vector2i(9, 57)],          # Cruce de las lesmas
	["setas", Vector2i(14, 55)],             # Cruce de las piedras
	["santuario", Vector2i(14, 43)],         # La pista de las dos piedras
	["setas", Vector2i(27, 36)],             # Las raíces de dos
	["santuario", Vector2i(25, 17)],         # Peso de la piedra
	["galeria_este", Vector2i(23, 12)],      # La galería cortada
	["boca", Vector2i(12, 18)],              # Salida al bosque
]
const HITOS_TF: Array = [["mina", "frente", ""], ["boca", "raiz", "barrido"], ["cristales", "cristales", ""]]
const RECORRIDO_TF: Array = ["mina"]
const POZOS_TF: Array = [[25.0, 113.0, 1.5], [15.0, 16.0, 1.4]]      ## el segundo: la luz de fuera, en la salida (lámina 38 de Terra-Fina.pdf)
const SUELO_TF: Dictionary = {
	"ZONAS_HUMEDAS": [
		[Vector2(19.9, 109.9), Vector2(1.7, 0.9), 0.0, ["lost_fern_a", "helechos_cueva", "lost_wallgrassclump_a", "lost_smallmushrooms_a"]],
		[Vector2(32.4, 91.8), Vector2(0.8, 1.6), 0.0, ["lost_wallgrassclump_b", "lost_roundleaf_cluster", "lost_smallmushrooms_b"]],
	],
	"LAJAS_FIJAS": [Vector2i(21, 115), Vector2i(23, 97)],
	"TRAMO_SUELO": Vector2i(-50, -50),
}
const SITIOS_TF: Array = [["entrada", Vector2i(13, 114)], ["gatopedros", Vector2i(24, 115)], ["sala_haz", Vector2i(20, 72)], ["lesmas", Vector2i(7, 61)],
	["rostro", Vector2i(27, 46)], ["raices_de_dos", Vector2i(23, 34)], ["arena", Vector2i(23, 27)]]


func _enter_tree() -> void:
	Partida.carpeta = CARPETA_PARTIDAS
	Niveles.registrar(NIVEL_COPIA, "res://escenas/PruebaCuevaTerrafinaConcepto01.tscn")        # para reaparecer y volver del bosque


func _ready() -> void:
	var reglas: Node = get_node_or_null("Reglas")
	if reglas != null:
		reglas.set("SITIOS", SITIOS_TF)
		reglas.set("lab_config", SUELO_TF)
	super()
	# Como en cueva_terra_fina.gd: la luz es la del piloto; las zonas del mapa se quedan con su nombre y su rótulo.
	var z: Node = get_node_or_null("Zonas3D")
	if z != null:
		for zona in z.get("zonas"):
			zona["luz"] = ""
		z.set("_defecto", "")


## EL MURO DE FUEGO Y LAS RAÍCES QUE REBROTAN (29/12/2026, Pablo: «aumentar la colisión del muro: es muy molesto que no prenda fuego cuando visualmente parece que sí»).
## En su partida el muro tocaba siempre las dos raíces, pero la que aún ardía del intento anterior no volvía a empezar, y nunca caían juntas. Aquí, solo con las raíces:
##   · un muro que las toca las pone a todas a cero, ardan ya o no;
##   · y las toca aunque se queden a media casilla de la llama (MURO_MARGEN_CAS).
## Las flechas y el haz no pasan por aquí: con ellas, igual que siempre.
const MURO_MARGEN_CAS: float = 0.5

func _physics_process(_delta: float) -> void:
	if not _muro_sombras_puesto:
		var pista: SombraPista3D = find_child("cats11_brasero_sombra", true, false) as SombraPista3D
		if pista != null and pista.get_child_count() > 0:
			_muro_sombras_puesto = true
			vestir_muro_sombras(pista)
	var lanzador: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	if lanzador == null:
		return
	for z in lanzador._zonas_v2:
		if not is_instance_valid(z) or z.muro == null or z.elemento != "fuego" or z.has_meta("raices"):
			continue
		var familia: Array = []
		for r in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_ARDE):
			if r is Reactivo3D and not r.rebrote_familia.is_empty() and r.estado != Reactivo3D.EstadoObj.CONSUMIDO and z.toca_muro(r.global_position, Terreno3D.casilla * (0.5 + MURO_MARGEN_CAS), 2.0):
				familia.append(r)
		# La llama crece desde el centro hacia los lados: se espera a que las alcance a todas (o a que haya terminado de abrirse).
		if familia.is_empty() or (z.tramo < z.muro.largo and familia.size() < (familia[0] as Reactivo3D).rebrote_familia.size()):
			continue
		z.set_meta("raices", true)
		for r in familia:
			r.ignite(z.muro.centro)
			if r.estado == Reactivo3D.EstadoObj.ARDIENDO:
				r._t = 0.0


## EL MURO DE «EL SECRETO DE LAS SOMBRAS» (29/12/2026, Pablo: «pon un muro no placeholder, usaría el muro de ruinas a ver si queda bien y las sombras se distinguen»).
## `SombraPista3D` pone una caja lisa; aquí se cambia por el muro grueso de los niveles de ruinas (pack Stylescape): dos hiladas y su cornisa, con la cara justo donde
## estaba la de la caja, así que sombras y huecos no se tocan. Si el pack no está generado en esta máquina, se queda la caja (con aviso).
const MURO_RUINA: String = "res://arte/stylescape/piezas/ss_wall_thick_04.tscn"
const CORNISA_RUINA: String = "res://arte/stylescape/piezas/ss_wall_ledge_thick_04.tscn"
const HUECO_TALLADO: Color = Color(0.44, 0.40, 0.34)      ## el de serie (0.30) es casi el tono de una sombra sobre el muro: no se veía cuándo la sombra caía dentro
var _muro_sombras_puesto: bool = false


static func vestir_muro_sombras(pista: SombraPista3D, ruta_muro: String = MURO_RUINA, ruta_cornisa: String = CORNISA_RUINA) -> bool:
	for h in pista.get_children():
		var m: StandardMaterial3D = (h as MeshInstance3D).material_override as StandardMaterial3D if h is MeshInstance3D else null
		if m != null and m.albedo_color.is_equal_approx(SombraPista3D.COLOR_MOLDE):
			m.albedo_color = HUECO_TALLADO
	var caja: MeshInstance3D = null
	for h in pista.get_children():
		if h is MeshInstance3D and (h as MeshInstance3D).mesh is BoxMesh:
			caja = h
			break
	if caja == null:
		return false
	if not ResourceLoader.exists(ruta_muro):
		push_warning("cueva_terrafina_concepto: falta el muro de ruinas (¿pack Stylescape sin generar?); se queda la caja")
		return false
	var tam: Vector3 = (caja.mesh as BoxMesh).size
	var x0: float = caja.position.x - tam.x * 0.5
	var cara: float = caja.position.z + tam.z * 0.5
	var n: int = roundi(tam.x / Terreno3D.casilla)
	var ancho: float = tam.x / float(n)
	for i in range(n):
		for hilada in range(2):
			_encajar(pista, ruta_muro, AABB(Vector3(x0 + ancho * i, tam.y * 0.5 * hilada, cara), Vector3(ancho, tam.y * 0.5, 0.0)))
		if ResourceLoader.exists(ruta_cornisa):
			_encajar(pista, ruta_cornisa, AABB(Vector3(x0 + ancho * i, tam.y, cara), Vector3(ancho, 0.0, 0.0)))
	caja.visible = false
	return true


## Pone la pieza con su caja medida: esquina de abajo a la izquierda en `sitio.position` y la cara (lo que más sale hacia +Z) en `sitio.position.z`; ancho y alto, los de `sitio` (0 = el suyo).
static func _encajar(padre: Node3D, ruta: String, sitio: AABB) -> void:
	var pieza: Node3D = (load(ruta) as PackedScene).instantiate() as Node3D
	padre.add_child(pieza)
	for cuerpo in pieza.find_children("*", "CollisionObject3D", true, false):
		cuerpo.queue_free()                              # solo aspecto: la casilla ya bloquea
	var caja := AABB()
	var hay: bool = false
	for m in pieza.find_children("*", "MeshInstance3D", true, false) + ([pieza] if pieza is MeshInstance3D else []):
		var a: AABB = pieza.global_transform.affine_inverse() * (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
		caja = caja.merge(a) if hay else a
		hay = true
	if not hay:
		return
	var k := Vector3(sitio.size.x / caja.size.x, sitio.size.y / caja.size.y if sitio.size.y > 0.0 else 1.0, 1.0)
	pieza.scale = k
	pieza.position = Vector3(sitio.position.x - caja.position.x * k.x, sitio.position.y - caja.position.y * k.y, sitio.position.z - caja.end.z)


## MUROS MACIZOS Y NADA EN EL AIRE (29/12/2026): ver escenas/cueva_muros_macizos.gd. Va antes que el piloto, que mira dónde está cada pieza para ponerle su luz.
const MACIZOS = preload("res://escenas/cueva_muros_macizos.gd")
var muros_macizos: MACIZOS = null
var anclado: PackedStringArray = []

func _esperar_base() -> void:
	var reglas: Node = get_node_or_null("Reglas")
	var n: int = 0
	while reglas != null and reglas.get("lab") == null and n < 1200:            # el laboratorio nace justo después de poner el atrezo y las antorchas
		await get_tree().process_frame
		n += 1
	if reglas != null and not (get("_mapa") as PackedStringArray).is_empty():
		var lineas: PackedStringArray = FileAccess.get_file_as_string(HorneadorNivel.ruta_mapa(nivel)).split("\n")
		lineas.append_array(FileAccess.get_file_as_string(String(reglas.get("mapa_vestido"))).split("\n"))
		muros_macizos = MACIZOS.new(get("_mapa"), Array(lineas).filter(func(l: String) -> bool: return l.begins_with("; pieza") or l.begins_with("; atrezo")))
		add_child(muros_macizos.nucleo())
		var rocas: int = muros_macizos.esconder_rocas(self)
		anclado = muros_macizos.anclar(self, reglas.get("atrezo"))
		print("Cueva concepto: núcleo de muros puesto, %d rocas sueltas escondidas, %d piezas ancladas\n  %s" % [rocas, anclado.size(), "\n  ".join(anclado)])
	await super._esperar_base()


## Las gradas de rocas sueltas detrás de los muros (piloto V2 y V3) sobran: la roca maciza ya sube por ahí.
func _v2_gradas() -> void:
	pass


func _v3_gradas_lados() -> void:
	pass


func _pc_focos() -> Array:
	return SALAS_TF


func _pc_hitos() -> Array:
	return HITOS_TF


func _pc_recorrido() -> Array:
	return RECORRIDO_TF


func _pc_pozos() -> Array:
	return POZOS_TF


func _pc_pozos_v3() -> Array:
	return []
