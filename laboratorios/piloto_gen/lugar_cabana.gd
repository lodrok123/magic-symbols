extends "res://laboratorios/piloto_gen/piloto_arte_gen.gd"
## LUGAR «LA CABAÑA DEL GUARDABOSQUES» CON EL ASPECTO PILOTO Y LA CÁMARA A (12/12/2026).
## Pablo, viendo la primera versión: «La cámara no es la más actualizada. Revisa el suelo en general. La luz. Mejora la copa.
## Mira los concept y busca lo mismo» (docs/conceptos/cabana_guardabosques/concepto_1_camino.webp y concepto_2_cabana.webp).
##
## Hereda del aspecto piloto de los bosques generados (luz, suelo, hierba, masa de bosque, cámara A) y añade lo que es de ESTE lugar:
##   · suelo   = tierra parda y húmeda en vez de la tierra clara; el patio es tierra con LOSAS DE PIZARRA oscura y musgo en las juntas
##               (las losas claras de la letra R no se pintan); lajas sueltas en las sendas y charcos que brillan;
##               las sendas son trazos dibujados aquí (CL_SENDAS), no la banda recta de casillas `g`;
##   · verde   = bolos de granito con musgo, helechos en masa y robles que enmarcan el claro (los conceptos no tienen prado abierto);
##   · cierre  = el muro de piedra del mapa, con el granito musgoso del piloto en vez del gris liso;
##   · luz     = sol bajo y dorado sobre la luz blanca de la V8 (sombra neutra, no turquesa: decisión del 10/12), y el farol del porche
##               y la ventana mandando en el patio. Ctrl+F3 enseña la tarde de la V7 para comparar.
## Las coordenadas son casillas del mapa mundo/datos_nivel/mapas/CabanaGuardabosques.txt (lo escribe herramientas/cabana_kit/mapa_cabana.py).

const CL_PATIO := Rect2(9.75, 10.35, 5.55, 2.55)            ## casillas: de la fachada al cierre del sur
const CL_CASA := Vector2(12.5, 9.5)
const CL_SENDAS: Array = [
	[Vector2(12.9, 24.5), Vector2(13.0, 21.4), Vector2(13.7, 19.0), Vector2(13.8, 16.8), Vector2(13.1, 14.6), Vector2(12.9, 12.9)],      # sur: la llegada
	[Vector2(2.3, 11.9), Vector2(4.6, 12.2), Vector2(6.9, 11.5), Vector2(9.2, 11.7)],                                                     # oeste
	[Vector2(15.8, 12.4), Vector2(17.5, 12.5), Vector2(19.8, 12.9), Vector2(21.6, 13.5), Vector2(27.0, 13.5)],                            # este: cancela y arroyo
]
const PIZARRA_OSCURA := Color(0.09, 0.105, 0.15)
const PIZARRA_CLARA := Color(0.46, 0.52, 0.64)
const SOL_LUGAR := Color(1.0, 0.80, 0.54)
const SOL_LUGAR_ENERGIA: float = 1.9
const SOL_LUGAR_MAT := Vector3(1.0, 0.86, 0.64)
const SOMBRA_LUGAR := Vector3(0.050, 0.070, 0.066)         ## rebote en la sombra del suelo: neutro, un punto verde (el bosque), nunca turquesa
const AMBIENTE_LUGAR := Color(0.70, 0.80, 0.80)
const PIZARRA_TEJADO := Color(0.66, 0.74, 0.96)            ## el tejado de Meshy sale gris claro con el sol dorado: se enfría hacia el azul pizarra del concepto
const COPA_CASTANO := Color(0.50, 0.62, 0.15)               ## verde amarillo de las hojas del castaño en el concepto 1
const TINTE_HOJAS := Color(0.70, 0.95, 0.40)
## [x, z, variante 1-5, alto] bolos de granito con musgo (los que más se ven en los dos conceptos)
const BOLOS_LUGAR: Array = [[7.4, 9.5, 5, 1.5], [6.6, 13.7, 3, 1.1], [17.6, 14.7, 2, 1.1], [20.7, 11.0, 4, 0.9], [9.3, 16.4, 1, 0.8], [21.3, 14.6, 5, 1.2],
	[19.3, 6.6, 1, 1.0], [14.9, 18.6, 4, 0.7], [25.3, 14.6, 3, 0.9]]
## [x, z, radio, n] manchas de helecho
const HELECHOS_LUGAR: Array = [[7.6, 10.6, 1.5, 9], [8.2, 13.4, 1.3, 8], [16.9, 13.8, 1.4, 9], [18.3, 9.0, 1.2, 7], [5.6, 13.4, 1.4, 8], [20.2, 14.2, 1.5, 9],
	[10.6, 15.6, 1.2, 7], [15.6, 16.4, 1.3, 8], [9.0, 7.6, 1.3, 7], [16.2, 8.6, 0.9, 5], [21.3, 9.6, 1.1, 6], [15.2, 20.0, 1.2, 7], [10.9, 19.4, 1.2, 7],
	[4.6, 10.0, 1.2, 6], [18.6, 16.6, 1.3, 7], [24.9, 12.2, 1.0, 5], [8.5, 12.6, 0.7, 4], [16.4, 11.4, 0.6, 4], [11.4, 14.0, 0.8, 5], [14.9, 14.0, 0.8, 5]]
## [x, z, giro] tramos de lajas en las sendas
const CL_LAJAS: Array = [[13.0, 20.6, 0.1], [13.8, 17.6, -0.2], [13.1, 14.2, 0.3], [5.6, 11.9, 1.4], [19.0, 12.7, 1.5], [21.4, 13.4, 1.8]]
## [x, z, radio, giro] charcos
const CL_CHARCOS: Array = [[11.55, 11.76, 1.24, 1.48], [14.2, 11.2, 0.7, 1.9], [13.0, 13.4, 0.6, 2.6], [13.6, 16.0, 0.8, 0.9], [13.2, 19.2, 0.7, 2.2], [20.4, 13.0, 0.7, 1.2], [6.3, 11.7, 0.65, 0.2], [10.1, 12.4, 0.55, 3.0]]

var _charcos: MeshInstance3D


## ÁRBOLES DE LA MASA (Pablo, 12/12: «mira si podemos tener árboles distintos, algo que encajen con un estilo estilizado»).
## 0 = los del piloto (copas de bola); 1 = los generados con Meshy (hoja grande, como el castaño); 2 = los de Pure Nature (copa de pincelada).
## También se elige con la variable de entorno CABANA_ARBOLES, para las capturas. Muestrario: herramientas/cabana_kit/muestrario_arboles.gd.
## Decisión de Pablo (12/12, chat): «Sí, hoja grande» → 1 por defecto en este lugar.
@export_range(0, 2) var arboles_lugar: int = 1
## Los tres últimos son variantes de copa hechas con las hojas de los primeros (Pablo, 12/12: «genera un par de árboles más del mismo
## trazo»): herramientas/cabana_kit/arboles_hoja_variantes.py. Están en ARBOLES_VARIANTES, no en arte/piezas.
const ARBOLES_MESHY: Array = ["arbol_redondo", "arbol_redondo_2", "arbol_hoja_alto", "arbol_hoja_ancho", "arbol_hoja_alto", "arbol_hoja_ancho", "arbol_viejo_frondoso", "arbol_viejo"]
const ARBOLES_VARIANTES: String = "res://arte/cabana_guardabosques/godot/%s.glb"
## Verde de la hoja de cada modelo de la masa: algo más hondo que el del castaño (COPA_CASTANO), para que el castaño siga siendo el hito.
const PALETA_ARBOLES: Dictionary = {"arbol_redondo": Color(0.36, 0.52, 0.16), "arbol_redondo_2": Color(0.29, 0.46, 0.17), "arbol_viejo": Color(0.43, 0.55, 0.15),
	"arbol_hoja_alto": Color(0.31, 0.49, 0.15), "arbol_hoja_ancho": Color(0.40, 0.55, 0.17), "arbol_viejo_frondoso": Color(0.38, 0.50, 0.14)}
var _arboles_mat: Dictionary = {}
const ARBOLES_PN: Array = ["pn_meadows_oak3", "pn_meadows_oak5", "pn_meadows_elm2", "pn_meadows_elm1", "pn_meadows_oak3", "pn_meadows_elm2", "pn_meadows_birch4"]
var _arboles_escena: Dictionary = {}
var _arboles_puestos: int = 0


func _v4_pieza(ruta: String, p: Vector3, tam: float, tipo: String, ancho: bool = false) -> Node3D:
	if tipo != "arbol" or arboles_lugar == 0 or _tapa_la_vista(Vector2(p.x, p.z)):
		return super._v4_pieza(ruta, p, tam, tipo, ancho)
	var lista: Array = ARBOLES_MESHY if arboles_lugar == 1 else ARBOLES_PN
	var nombre: String = lista[_rng.randi() % lista.size()]
	var ruta_nueva: String = ("res://arte/piezas/%s.tscn" if arboles_lugar == 1 else PN + "%s.tscn") % nombre
	if arboles_lugar == 1 and ResourceLoader.exists(ARBOLES_VARIANTES % nombre):
		ruta_nueva = ARBOLES_VARIANTES % nombre
	if not _arboles_escena.has(ruta_nueva):
		var escena := load(ruta_nueva) as PackedScene
		var prueba := escena.instantiate() as Node3D
		add_child(prueba)
		_arboles_escena[ruta_nueva] = [escena, _caja(prueba, Transform3D.IDENTITY)]
		prueba.queue_free()
	var caja: AABB = _arboles_escena[ruta_nueva][1]
	var n := (_arboles_escena[ruta_nueva][0] as PackedScene).instantiate() as Node3D
	_v4.add_child(n)
	# Sin la marca «suelto»: el piloto los junta en lotes (misma malla y mismo material por zona), como hace con los suyos.
	# El material es el común del juego (Ocluso3D), uno por modelo: se aparta ante la cámara, coge la paleta del lugar y se mece.
	for obj in n.find_children("*", "MeshInstance3D", true, false):
		var mi := obj as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var origen := mi.get_active_material(i)
			if origen == null:
				continue
			var clave := "%s|%d" % [ruta_nueva, origen.get_instance_id()]
			if not _arboles_mat.has(clave):
				var m := Ocluso3D.convertir(origen)
				if arboles_lugar == 1 and m is ShaderMaterial and Ocluso3D.es_comun(m):
					Ocluso3D.poner_viento(m, 0.22, mi.mesh)
					(m as ShaderMaterial).set_shader_parameter("paleta_copa", PALETA_ARBOLES.get(nombre, PALETA_ARBOLES["arbol_redondo"]))
					(m as ShaderMaterial).set_shader_parameter("fuerza_paleta_copa", 0.7)
				_arboles_mat[clave] = m
			mi.set_surface_override_material(i, _arboles_mat[clave])
	# Los generados son anchos y de tronco grueso: a la misma altura que una bola abultan el doble. Van algo más bajos.
	var esc := tam * (0.72 if arboles_lugar == 1 else 0.95) / maxf(caja.size.y, 0.001)
	var giro := _rng.randf() * TAU
	n.scale *= esc
	n.rotation.y = giro
	n.position = Vector3(p.x, p.y + _desplazamiento(Vector2(p.x, p.z)) - 0.05, p.z) - Basis(Vector3.UP, giro) * Vector3(caja.get_center().x, caja.position.y, caja.get_center().z) * esc
	for obj in n.find_children("*", "CollisionObject3D", true, false):
		(obj as CollisionObject3D).collision_layer = 0
		(obj as CollisionObject3D).collision_mask = 0
	_arboles_puestos += 1
	return n


func _ready() -> void:
	if OS.get_environment("CABANA_ARBOLES") != "":
		arboles_lugar = int(OS.get_environment("CABANA_ARBOLES"))
	super._ready()
	if arboles_lugar > 0:
		print("LUGAR: árboles de prueba %d: %d puestos" % [arboles_lugar, _arboles_puestos])
	# Las piezas del mapa las monta el nodo Puzles, que puede ir algún fotograma por detrás.
	for intento in 120:
		if find_child("cab_casa", true, false) != null:
			break
		await get_tree().process_frame
	_vestir_piezas_del_mapa()
	_detalles_del_patio()
	_mas_vida()


## MÁS DENSIDAD (Pablo, 12/12: «mira si puedes añadir de los assets generados más cosas para mejorar la densidad de elementos»).
## Piezas generadas que ya estaban en arte/piezas y no se usaban aquí. Van tal cual (sus materiales, sin cuerpo), a escala uniforme.
## [pieza, x, z (casillas), medida (u), "alto" | "ancho" = qué mide, fijo = no se quita aunque caiga en senda o patio]
const MAS_VIDA: Array = [
	# la leña y el trabajo del guardabosques
	["troncos_apilados", 9.35, 9.6, 0.75, "alto", true], ["troncos_apilados", 15.65, 9.2, 0.6, "alto", true],
	["colmena", 16.6, 8.95, 0.72, "alto", true], ["colmena", 16.65, 9.7, 0.62, "alto", true],
	["jarron_alto", 14.8, 12.45, 0.7, "alto", true], ["jarron", 15.25, 12.2, 0.45, "alto", true],
	["tronco_musgoso", 17.2, 17.0, 2.3, "ancho", false], ["tronco_musgoso", 6.3, 15.9, 1.9, "ancho", false],
	["raices_musgo", 18.35, 8.6, 0.45, "alto", false],
	# hojarasca bajo el castaño y al pie del cierre
	["hojas_monton", 18.6, 10.2, 1.1, "ancho", false], ["hojas_monton", 19.9, 9.95, 0.9, "ancho", false], ["hojas_monton", 20.3, 8.9, 1.0, "ancho", false],
	["hojas_monton", 16.5, 11.0, 0.8, "ancho", true], ["hojas_caidas", 19.3, 8.2, 1.5, "ancho", false], ["hojas_caidas", 10.2, 13.75, 1.3, "ancho", false],
	["hojas_caidas", 15.5, 13.75, 1.3, "ancho", false], ["hojas_caidas", 18.2, 11.1, 1.4, "ancho", false], ["hojas_caidas", 8.6, 9.6, 1.3, "ancho", false],
	["ramas_suelo", 7.3, 16.4, 1.0, "ancho", false], ["ramas_suelo", 16.4, 18.3, 1.1, "ancho", false], ["ramas_suelo", 20.6, 15.8, 0.9, "ancho", false],
	["ramas_suelo", 6.0, 9.0, 1.0, "ancho", false],
	# setas en la sombra: al pie del castaño, de los troncos y de los bolos
	["setas_marrones", 18.75, 9.75, 0.24, "alto", false], ["setas_marrones", 20.0, 9.5, 0.2, "alto", false], ["setas_marrones", 17.0, 16.7, 0.24, "alto", false],
	["setas_marrones", 9.1, 9.95, 0.22, "alto", true], ["setas_marrones", 6.6, 15.6, 0.24, "alto", false], ["setas_rojas", 7.95, 9.95, 0.26, "alto", false],
	["setas_rojas", 18.0, 14.3, 0.24, "alto", false], ["setas_rojas", 21.0, 10.6, 0.22, "alto", false], ["setas", 16.9, 9.3, 0.2, "alto", true],
	["setas", 10.0, 16.9, 0.22, "alto", false],
	# flores y matas al pie del cierre y a los lados de las sendas
	["flores_amarillas", 9.4, 13.7, 0.34, "alto", false], ["flores_amarillas", 16.4, 13.7, 0.32, "alto", false], ["flores_amarillas", 12.0, 16.2, 0.34, "alto", false],
	["flores_amarillas", 5.2, 13.0, 0.32, "alto", false], ["flores_amarillas", 18.9, 14.0, 0.3, "alto", false],
	["flores_colores", 11.3, 13.75, 0.34, "alto", false], ["flores_colores", 14.4, 13.75, 0.32, "alto", false], ["flores_colores", 14.7, 17.3, 0.34, "alto", false],
	["flores_colores", 8.3, 10.9, 0.32, "alto", false], ["flores_colores", 18.1, 13.5, 0.3, "alto", false], ["flores_colores", 4.4, 10.9, 0.32, "alto", false],
	["planta_violeta", 8.6, 12.6, 0.4, "alto", false], ["planta_violeta", 11.8, 18.5, 0.4, "alto", false], ["planta_violeta", 17.95, 10.6, 0.38, "alto", false],
	["planta_violeta", 15.2, 15.2, 0.4, "alto", false],
	["hierba_espesa", 9.7, 13.55, 0.4, "alto", false], ["hierba_espesa", 15.0, 13.6, 0.42, "alto", false], ["hierba_espesa", 17.95, 9.6, 0.42, "alto", false],
	["hierba_espesa", 17.9, 13.45, 0.4, "alto", false], ["hierba_espesa", 16.75, 10.2, 0.36, "alto", true], ["hierba_espesa", 9.6, 10.2, 0.36, "alto", true],
	["planta_hojas", 10.7, 13.6, 0.42, "alto", false], ["planta_hojas", 16.2, 13.55, 0.4, "alto", false], ["planta_hojas", 15.9, 8.6, 0.42, "alto", true],
	["helecho_ancho", 9.0, 9.0, 0.55, "alto", false], ["helecho_ancho", 16.1, 12.6, 0.45, "alto", true],
	# cantos al borde de las sendas
	["rocas_pequenas", 12.1, 17.5, 0.7, "ancho", true], ["rocas_pequenas", 14.7, 19.6, 0.7, "ancho", true], ["rocas_pequenas", 6.2, 12.75, 0.6, "ancho", true],
	["rocas_pequenas", 19.2, 13.7, 0.7, "ancho", true], ["rocas_pequenas", 11.9, 21.0, 0.6, "ancho", true],
	# el arroyo: nenúfares en el agua ("agua" = flota en la lámina) y juncos en la orilla
	["nenufar", 22.7, 7.6, 0.6, "agua", true], ["nenufar_flor", 23.3, 9.6, 0.6, "agua", true], ["nenufar", 24.3, 15.4, 0.55, "agua", true],
	["nenufar_flor", 23.2, 18.6, 0.6, "agua", true], ["nenufar", 23.9, 11.6, 0.5, "agua", true],
	["juncos", 21.75, 8.6, 0.8, "alto", true], ["juncos", 22.7, 14.75, 0.75, "alto", true], ["juncos", 25.3, 16.3, 0.8, "alto", true],
	["juncos", 21.7, 17.4, 0.75, "alto", true], ["planta_agua", 21.8, 10.4, 0.45, "alto", true], ["planta_agua", 25.25, 12.4, 0.45, "alto", true],
]
## Lo menudo va en corro: tres piezas juntas por entrada.
const EN_CORRO: Array = ["flores_amarillas", "flores_colores", "planta_violeta", "setas_marrones", "setas_rojas", "setas", "hierba_espesa", "juncos"]

func _mas_vida() -> void:
	if OS.get_environment("CABANA_SIN_VIDA") != "":      # para medir cuánto pesan (herramientas/cabana_kit/medir_cabana.gd)
		return
	var escenas: Dictionary = {}
	var puestas := 0
	for i in MAS_VIDA.size():
		var d: Array = MAS_VIDA[i]
		var q := Vector2(d[1], d[2]) * S
		if not bool(d[5]) and (_dist_senda(q) < 0.45 or _dist_agua(q) < 0.5):
			continue
		var ruta := "res://arte/piezas/%s.tscn" % d[0]
		if not escenas.has(ruta):
			escenas[ruta] = load(ruta) if ResourceLoader.exists(ruta) else null
		if escenas[ruta] == null:
			push_warning("LUGAR: falta " + ruta)
			continue
		for k in (3 if EN_CORRO.has(d[0]) else 1):
			var qk := q + (Vector2.from_angle(i * 1.7 + k * 2.2) * (0.30 + 0.08 * k) if k > 0 else Vector2.ZERO)
			var n := (escenas[ruta] as PackedScene).instantiate() as Node3D
			_atm.add_child(n)
			var caja := _caja(n, Transform3D.IDENTITY)
			var medida := caja.size.y if d[4] == "alto" else maxf(caja.size.x, caja.size.z)
			if medida < 0.0001:
				n.queue_free()
				continue
			var esc := float(d[3]) / medida * (1.0 - 0.18 * k)
			var giro := fposmod(float(d[1]) * 7.3 + float(d[2]) * 3.1 + i + k * 2.0, TAU)
			n.scale *= esc
			n.rotation.y = giro
			var y := (ALTO_AGUA + 0.012) if d[4] == "agua" else (_y_suelo(qk) - 0.01)
			n.position = Vector3(qk.x, y, qk.y) - Basis(Vector3.UP, giro) * Vector3(caja.get_center().x, caja.position.y, caja.get_center().z) * esc
			for obj in n.find_children("*", "CollisionObject3D", true, false):
				(obj as CollisionObject3D).collision_layer = 0
				(obj as CollisionObject3D).collision_mask = 0
			if float(d[3]) < 0.5 and d[4] != "ancho":
				for obj in n.find_children("*", "MeshInstance3D", true, false):
					(obj as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			puestas += 1
	# Más erizos de castaña bajo la copa.
	for q in [Vector2(18.2, 9.6), Vector2(20.4, 9.4), Vector2(19.4, 11.2), Vector2(18.3, 10.9)]:
		var erizos := preload("res://arte/meshy/cabana_guardabosques/modelos/erizos_castana.glb").instantiate() as Node3D
		erizos.position = Vector3(q.x * S, _y_suelo(q * S) + 0.015, q.y * S)
		erizos.rotation.y = q.x * 5.0
		_atm.add_child(erizos)
	print("LUGAR: %d piezas generadas más (MAS_VIDA)" % puestas)


func _detalles_del_patio() -> void:
	var banco := find_child("cab_banco", true, false) as Node3D
	if banco == null:
		return
	var manta := preload("res://arte/cabana_guardabosques/godot/patio/manta_respaldo.gltf").instantiate() as Node3D
	manta.position = Vector3(0.39, 0.46, -0.18)
	banco.add_child(manta)
	var botas := preload("res://arte/meshy/cabana_guardabosques/modelos/botas_guardabosques.glb").instantiate() as Node3D
	botas.position = Vector3(-0.16, 0.025, 0.32)
	botas.rotation.y = -0.25
	banco.add_child(botas)
	for q in [Vector2(10.03, 12.31), Vector2(18.89, 10.63), Vector2(19.72, 10.46)]:
		var erizos := preload("res://arte/meshy/cabana_guardabosques/modelos/erizos_castana.glb").instantiate() as Node3D
		erizos.position = Vector3(q.x * S, _y_suelo(q * S) + 0.015, q.y * S)
		erizos.rotation.y = q.x
		_atm.add_child(erizos)


func _anclas_v8() -> void:
	super._anclas_v8()
	# Robles que enmarcan: detrás de la casa y a los lados del claro. Nada alto al sur del patio (ahí vuela la cámara).
	ARBOLES_NOMBRE = [[8.2, 6.6, 1, 11.5], [15.6, 6.0, 4, 12.5], [5.4, 8.6, 2, 10.5], [4.2, 14.8, 4, 11.0], [18.8, 17.6, 1, 10.0], [7.0, 17.8, 2, 9.5]]
	MADERA_CAIDA = [[17.4, 16.2, 2.6, 0.5], [6.2, 15.8, 2.4, 2.2]]
	VISTAS = [[Vector2i(12, 13), 0.0]]


## Las losas claras de la letra R no se pintan: el patio es tierra, y las losas son piezas (pizarra). En el arroyo la R sigue siendo el vado.
func _tipo_suelo(c: Vector2i) -> int:
	# El vado va como arena, no como piedra (Pablo, 12/12, «quita la línea recta de la arena en la orilla»): con piedra la orilla toma el
	# perfil «construido» y el agua acaba a escuadra contra él, con una arista recta que cruza la arena. La piedra la ponen las lajas de encima.
	if _gl(c.x, c.y) == "R":
		return 1 if _es_vado(c) else 0
	return super._tipo_suelo(c)


func _es_vado(c: Vector2i) -> bool:
	return _gl(c.x, c.y - 1) == "~" or _gl(c.x, c.y + 1) == "~"


func _dist_patio(p: Vector2) -> float:
	var r := Rect2(CL_PATIO.position * S, CL_PATIO.size * S)
	var d := Vector2(maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0), maxf(maxf(r.position.y - p.y, p.y - r.end.y), 0.0)).length()
	return d + (_vruido(p / 1.7, 4127) - 0.5) * 0.9


## Sendas del lugar: trazos con curva dibujados a mano, de ancho irregular; y el patio, que es tierra pisada como ellas.
func _dist_senda(p: Vector2, _solo_principal: bool = false) -> float:
	var d := 1000.0
	for trazo in CL_SENDAS:
		for i in (trazo as Array).size() - 1:
			var a: Vector2 = trazo[i] * S
			var b: Vector2 = trazo[i + 1] * S
			d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	d += (_vruido(p / 2.1, 977) - 0.5) * 0.7 - 0.30
	return maxf(0.0, minf(d, _dist_patio(p) + 0.35))


func _peso_hierba_v4(x: float, z: float) -> float:
	var c := Vector2i(floori(x / S), floori(z / S))
	if _gl(c.x, c.y) == "R":
		return 0.0 if _es_vado(c) else 0.75 * smoothstep(0.5, 1.4, _dist_patio(Vector2(x, z)))
	return super._peso_hierba_v4(x, z)


## Tierra parda y húmeda (concepto 1), no la tierra clara y dorada del piloto.
func _suelo_v4() -> void:
	super._suelo_v4()
	var antes := "v4_tierra = mix(v4_tierra, vec3(0.42, 0.28, 0.15), 0.65) * (0.88 + 0.24 * vg.g);"
	if not _shader_v4.code.contains(antes):
		push_warning("lugar_cabana: no encuentro la línea de la tierra del piloto; la senda queda clara.")
		return
	_shader_v4.code = _shader_v4.code.replace(antes, "v4_tierra = mix(v4_tierra, vec3(0.16, 0.093, 0.064), 0.88) * (0.74 + 0.50 * vg.g);")


func _clave_cache() -> String:
	return (super._clave_cache() + FileAccess.get_file_as_string("res://laboratorios/piloto_gen/lugar_cabana.gd").md5_text()).md5_text()


func _mat_propio(tipo: String) -> Material:
	var mat := super._mat_propio(tipo)
	if tipo == "pizarra" and mat is ShaderMaterial and not mat.has_meta("pizarra"):
		mat.set_meta("pizarra", true)
		var sm := mat as ShaderMaterial
		sm.set_shader_parameter("tono_oscuro", PIZARRA_OSCURA)
		sm.set_shader_parameter("tono_claro", PIZARRA_CLARA)
		sm.set_shader_parameter("tono_liquen", Color(0.55, 0.58, 0.52))
		sm.set_shader_parameter("musgo", 0.30)
		sm.set_shader_parameter("humedad", 0.75)
	return mat


## Una losa de pizarra casi enrasada (asoma un par de centímetros). Las del patio van juntas: no pasan por el filtro de separación del piloto.
func _losa(q: Vector2, giro: float, escala: float, i: int, junta: bool = false) -> void:
	if junta:
		_losas_colocadas.clear()
	_modelo("losa_%s" % "abdec"[i % 5], Vector3(q.x, _y_suelo(q) - 0.178 * escala, q.y), giro, escala, "pizarra")


## Aquí va lo propio del lugar (el piloto generado deja este hueco vacío): losas, bolos, helechos.
func _hitos_del_camino() -> void:
	var estado := _rng.state
	_rng.seed = 121226
	# 1 · Patio: losas de pizarra a tresbolillo, casi juntas, con junta de tierra y musgo. El borde, roto.
	var r := Rect2(CL_PATIO.position * S, CL_PATIO.size * S)
	var paso := 1.34
	var fila := 0
	var z := r.position.y + 0.45
	var i := 0
	while z < r.end.y + 0.5:
		var x := r.position.x + 0.3 + (paso * 0.5 if fila % 2 == 1 else 0.0)
		while x < r.end.x + 0.2:
			var q := Vector2(x, z) + Vector2(_rng.randf_range(-0.07, 0.07), _rng.randf_range(-0.06, 0.06))
			var borde := minf(minf(q.x - r.position.x, r.end.x - q.x), r.end.y - q.y)
			if borde > 0.6 or _rng.randf() < 0.55:
				_losa(q, _rng.randf() * TAU, _rng.randf_range(1.42, 1.55), i, true)
			i += 1
			x += paso
		z += paso * 0.87
		fila += 1
	_losas_colocadas.clear()
	# 2 · Lajas sueltas en las sendas: tramos cortos, separados por tierra.
	for d in CL_LAJAS:
		for k in 4:
			var q := Vector2(d[0], d[1]) * S + Vector2((k % 2 - 0.5) * 1.0, (k / 2.0 - 0.75) * 1.15).rotated(d[2])
			_losa(q, float(d[2]) + _rng.randf_range(-0.4, 0.4), _rng.randf_range(0.85, 1.2), k + 1)
	# 4 · Bolos de granito con musgo, y helechos al pie.
	for d in BOLOS_LUGAR:
		var q := Vector2(d[0], d[1])
		if ".,v".contains(_gl(int(q.x), int(q.y))) and _dist_senda(q * S) > 1.4:
			_roca(q, int(d[2]), float(d[3]), true)
	for d in HELECHOS_LUGAR:
		var centro := Vector2(d[0], d[1]) * S
		for k in int(d[3]):
			var a := _rng.randf() * TAU
			var q := centro + Vector2(cos(a), sin(a) * 0.8) * sqrt(_rng.randf()) * float(d[2]) * S * 0.5
			var c := Vector2i(floori(q.x / S), floori(q.y / S))
			if not ".,vgR".contains(_gl(c.x, c.y)) or _dist_senda(q) < 0.75:
				continue
			var grande := k % 3 == 0
			_v4_pieza(PN + "pn_fantasyforest_largefern%d.tscn" % (2 if k % 2 == 0 else 3), Vector3(q.x, _y_suelo(q) - 0.03, q.y), _rng.randf_range(0.75, 1.05) if grande else _rng.randf_range(0.42, 0.68), "helecho")
	# Grupos bajos junto a la fachada y en los extremos del patio.
	for pie in [Vector2(10.65, 10.55), Vector2(13.86, 10.78), Vector2(14.86, 11.17), Vector2(9.56, 12.62), Vector2(15.45, 12.77), Vector2(11.45, 13.05), Vector2(14.43, 13.06)]:
		for k in 5:
			var q: Vector2 = pie * S + Vector2.from_angle(k * 2.4) * k * 0.18
			_v4_pieza(PN + "pn_fantasyforest_largefern%d.tscn" % (2 + k % 2), Vector3(q.x, _y_suelo(q) - 0.04, q.y), 0.82 - k * 0.10, "helecho")
	_rng.state = estado


func _casillas_vado() -> Array[Vector2i]:
	var res: Array[Vector2i] = []
	for z in _g_lado:
		for x in _g_lado:
			if _gl(x, z) == "b":
				res.append(Vector2i(x, z))
	return res


## No se viste encima del patio ni pegado a la casa.
func _libre(p: Vector2, margen: float = 1.3) -> bool:
	if _dist_patio(p) < 0.5 or ((p / S - CL_CASA).abs().x < 2.6 and (p / S - CL_CASA).abs().y < 1.4):
		return false
	return super._libre(p, margen)


# ---------------------------------------------------------------------------------------------------------------------
#  Luz: sol bajo y dorado, sombra neutra
# ---------------------------------------------------------------------------------------------------------------------

## (La ribera al sol —la «lámina negra» de la orilla— está ya en el guion común: `_claro` de piloto_arte_gen.gd.)

func _luz_blanca_en(mat: ShaderMaterial) -> void:
	super._luz_blanca_en(mat)
	mat.set_shader_parameter("color_sol", SOL_LUGAR_MAT)


func _aplicar_luz_blanca(si: bool) -> void:
	super._aplicar_luz_blanca(si)
	if si and _sol_tarde != null:
		_sol_tarde.light_color = SOL_LUGAR
		_sol_tarde.light_energy = SOL_LUGAR_ENERGIA
		_env.ambient_light_color = AMBIENTE_LUGAR
		_mat_suelo.set_shader_parameter("v4_sombra", SOMBRA_LUGAR)


func _colgar_farol(luz: OmniLight3D) -> void:
	var hierro := StandardMaterial3D.new()
	hierro.albedo_color = Color(0.12, 0.085, 0.06)
	var vidrio := StandardMaterial3D.new()
	vidrio.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vidrio.albedo_color = Color(1.0, 0.76, 0.32)
	vidrio.emission_enabled = true
	vidrio.emission = Color(1.0, 0.59, 0.14)
	vidrio.emission_energy_multiplier = 2.0
	# El vidrio cuelga del anillo en el frente del porche. La luz queda detrás para bañar la puerta.
	var centro := Vector3(-0.26, -0.14, 0.66)
	for pieza in [
		[Vector3.ZERO, Vector3(0.25, 0.32, 0.25), vidrio],
		[Vector3.UP * 0.18, Vector3(0.36, 0.05, 0.36), hierro],
		[Vector3.DOWN * 0.18, Vector3(0.30, 0.05, 0.30), hierro],
		[Vector3.UP * 0.29, Vector3(0.035, 0.20, 0.035), hierro],
		[Vector3(0.125, 0, 0.125), Vector3(0.03, 0.32, 0.03), hierro],
		[Vector3(-0.125, 0, 0.125), Vector3(0.03, 0.32, 0.03), hierro],
		[Vector3(0.125, 0, -0.125), Vector3(0.03, 0.32, 0.03), hierro],
		[Vector3(-0.125, 0, -0.125), Vector3(0.03, 0.32, 0.03), hierro],
	]:
		var caja := BoxMesh.new()
		caja.size = pieza[1]
		var parte := MeshInstance3D.new()
		parte.mesh = caja
		parte.material_override = pieza[2]
		parte.position = centro + pieza[0]
		parte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		luz.add_child(parte)


func _atmosfera() -> void:
	super._atmosfera()
	_poner_charcos()
	_montar_pontella()


func _poner_puente_fijo(_c: Vector2i) -> void:
	# El tablero de este mapa se monta con los apoyos en _montar_pontella.
	pass


func _montar_pontella() -> void:
	# Las casillas b conducen el agua bajo la piedra y permiten cruzar en seco.
	var tramo := preload("res://arte/cabana_guardabosques/godot/patio/pontella_tramo.gltf")
	var apoyo := preload("res://arte/cabana_guardabosques/godot/patio/pontella_apoyo.gltf")
	var escalon := preload("res://arte/cabana_guardabosques/godot/patio/escalon_granito.gltf")
	var celdas := _casillas_vado()
	for c in celdas:
		var q := (Vector2(c) + Vector2(0.5, 0.5)) * S
		var losa := tramo.instantiate() as Node3D
		losa.position = Vector3(q.x, ALTO - 0.19, q.y)
		Terreno3D.fijar_y_puente(c, ALTO + 0.08)
		_atm.add_child(losa)
		for lado in [-1, 1]:
			var extremo := not celdas.has(c + Vector2i(lado, 0))
			if not extremo and lado == 1:
				continue
			var pie := apoyo.instantiate() as Node3D
			pie.rotation.y = PI / 2.0
			pie.position = losa.position + Vector3(lado * (S * 0.5 - (0.25 if extremo else 0.0)), -0.59, 0)
			_atm.add_child(pie)
			if extremo:
				var peldano := escalon.instantiate() as Node3D
				peldano.rotation.y = -lado * PI / 2.0
				peldano.position = Vector3(q.x + lado * (S * 0.5 + 0.31), ALTO - 0.14, q.y)
				_atm.add_child(peldano)


## Las piezas del mapa: el cierre con el granito musgoso del piloto, el tejado hacia el azul pizarra, y las luces de la casa, que manden.
func _vestir_piezas_del_mapa() -> void:
	var piedra := _mat_piedra(null, 0.9, 0.30)
	piedra.set_shader_parameter("usa_color", false)
	piedra.set_shader_parameter("tono_oscuro", Color(0.24, 0.24, 0.23))
	piedra.set_shader_parameter("tono_claro", Color(0.66, 0.64, 0.56))
	var n_muros := 0
	for n in find_children("cab_muro*", "Node", true, false):
		for obj in n.find_children("*", "MeshInstance3D", true, false):
			var mi := obj as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, piedra)
			n_muros += 1
	var casa := find_child("cab_casa", true, false)
	var n_tejado := 0
	if casa != null:
		var frios: Dictionary = {}
		for obj in casa.find_children("*", "MeshInstance3D", true, false):
			var mi := obj as MeshInstance3D
			var ruta := String(casa.get_path_to(mi)).to_lower()
			if not (ruta.contains("tejado") or ruta.contains("cumbrera") or ruta.contains("porche")):
				continue
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i)
				if m is ShaderMaterial and Ocluso3D.es_comun(m):
					# El juego ya le ha dado a cada malla su material (Ocluso3D): basta su color.
					Ocluso3D.poner_color(m, PIZARRA_TEJADO if not ruta.contains("porche") else PIZARRA_TEJADO.lerp(Color.WHITE, 0.5))
					n_tejado += 1
				elif m is BaseMaterial3D:
					if not frios.has(m):
						var copia := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
						copia.albedo_color = PIZARRA_TEJADO if not ruta.contains("porche") else PIZARRA_TEJADO.lerp(Color.WHITE, 0.5)
						frios[m] = copia
					mi.set_surface_override_material(i, frios[m])
					n_tejado += 1
		for l in casa.find_children("*", "OmniLight3D", true, false):
			var luz := l as OmniLight3D
			if luz.name == "luz_porche":
				luz.light_color = Color(1.0, 0.57, 0.20)
				_colgar_farol(luz)
				luz.light_energy *= 2.5
				luz.omni_range *= 1.35
			else:
				luz.light_energy *= 1.45
	# La copa del castaño (material `castano_hojas`, ver herramientas/cabana_kit/castano_copa.py): se mece y coge el verde claro del concepto.
	var n_copa := 0
	var castano := find_child("cab_castano", true, false)
	if castano != null:
		for obj in castano.find_children("*", "MeshInstance3D", true, false):
			var mi := obj as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var origen := mi.mesh.surface_get_material(i)
				var m := mi.get_active_material(i)
				if origen == null or not String(origen.resource_name).contains("hojas") or not (m is ShaderMaterial and Ocluso3D.es_comun(m)):
					continue
				Ocluso3D.poner_viento(m, 0.35, mi.mesh)
				(m as ShaderMaterial).set_shader_parameter("paleta_copa", COPA_CASTANO)
				(m as ShaderMaterial).set_shader_parameter("fuerza_paleta_copa", 1.0)
				Ocluso3D.poner_color(m, TINTE_HOJAS)      # la textura de Meshy sale crema al sol: se lleva al verde de las hojas
				n_copa += 1
	print("LUGAR: %d mallas del cierre con granito musgoso, %d del tejado enfriadas, %d de la copa del castaño" % [n_muros, n_tejado, n_copa])


## Charcos: una lámina oscura y lisa que devuelve el brillo del sol y del farol. No es agua de juego (no moja ni apaga): solo brillo en el suelo.
func _poner_charcos() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d in CL_CHARCOS:
		var c := Vector2(d[0], d[1]) * S
		var radio := float(d[2])
		var y := _y_suelo(c) + 0.065
		var base := Basis(Vector3.UP, float(d[3]))
		for v in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var o := base * Vector3(v.x * radio * 1.25, 0.0, v.y * radio * 0.8)
			st.set_normal(Vector3.UP)
			st.set_uv(v * 0.5 + Vector2(0.5, 0.5))
			st.set_color(Color(float(d[3]) / TAU, 0.0, 0.0))
			st.add_vertex(Vector3(c.x, y, c.y) + o)
	_charcos = MeshInstance3D.new()
	_charcos.name = "CharcosDelLugar"
	_charcos.mesh = st.commit()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, ambient_light_disabled;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 fondo = vec3(0.060, 0.040, 0.030);
uniform vec3 cielo = vec3(0.34, 0.42, 0.46);
void fragment() {
	vec2 p = UV - 0.5;
	float n = texture(ruido, UV * 0.55 + COLOR.r * 3.1).r;
	float borde = length(p) * 2.0 + (n - 0.5) * 0.75;
	float dentro = 1.0 - smoothstep(0.60, 0.82, borde);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = fondo;
	EMISSION = cielo * (0.24 + 0.55 * fres) * dentro;
	float ondas = texture(ruido, UV * vec2(5.0, 1.6) + COLOR.r).r;
	ROUGHNESS = 0.29 + ondas * 0.14;
	SPECULAR = 0.44;
	ALPHA = dentro * (0.28 + 0.42 * smoothstep(0.32, 0.66, ondas));
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("ruido", _tex_ruido)
	_charcos.material_override = mat
	_charcos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_atm.add_child(_charcos)
