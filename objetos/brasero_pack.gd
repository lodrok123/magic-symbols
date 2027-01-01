class_name BraseroPack
extends RefCounted
## BRASEROS Y ANTORCHAS DE LAS RUINAS CON EL MODELO DEL PACK (3/12/2026, Pablo: «nos vienen bien las antorchas que hay» y «hay antorchas de
## pared que puedes repartir»). Viste un brasero YA montado (el Reactivo3D de la letra «T») con una pieza del pack «Fantasy Environment»:
##   pie    `fe_bigtorch_01b`: cesto de hierro sobre pedestal de piedra. Es el brasero de las ruinas de serie.
##   pared  `fe_torch_01a`: cesto con soporte, colgado del muro que toca la casilla. La casilla queda libre para pasar.
## Solo cambia el modelo (Reactivo3D.cambiar_visual): sigue siendo el mismo brasero, que se enciende con fuego, se apaga con agua, da luz y
## dispara las reglas `; puzle … cuando=<id>.encendido`. Si el pack no está en esta máquina (va fuera de git) no hace nada: queda el del juego.
## En el mapa: `; pieza <id> brasero x y modelo=pared` (o `modelo=pie`, o `modelo=juego` para el de siempre). Lo llaman PruebaTest2 (todas las
## «T» de un nivel de estilo ruinas) y Puzle (la clave `modelo`).

const RUTA: String = "res://arte/fantasy_env/piezas/%s.tscn"
const S: float = 2.3
## modelo -> [pieza, escala (uniforme: los assets no se deforman), datos de fuente = alto de las llamas, escala de la llama, radio, alto del cuerpo]
## Tamaños medidos en escenas/PruebaMazmorraPacks: el de pie a 1,8 iguala al brasero del juego; el de pared a 2,5 se lee desde la cámara.
## 3/12 (Pablo, con captura: «este brasero tiene menos radio; el contorno de fuego queda fuera»). El fuego del brasero es un pilar de FuegoToy,
## que en su base dibuja un aro de brasas de 5,2 × radio de diámetro: con el radio del brasero del juego (cuenco ancho) el aro medía 0,68 u y
## el cesto de este solo 0,61 por fuera, y además la base estaba 0,2 u por debajo del borde, así que el aro rodeaba el cesto por fuera.
## Medido con herramientas/medir_cesto_brasero_pack.gd (pieza × escala): de pie, borde del cesto a 1,72 u de alto y 0,61 u de ancho (0,47 el
## cuerpo); de pared, borde a 0,81 u sobre su pivote (1,61 con PARED_ALTO) y 0,80 u de ancho. La llama nace justo bajo el borde y el aro
## (5,2 × radio) queda DENTRO de él: 0,52 u en el de pie, 0,68 en el de pared.
const MODELOS: Dictionary = {
	"pie": ["fe_bigtorch_01b", 1.8, [1.66, 0.6, 0.10, 1.7]],
	"pared": ["fe_torch_01a", 2.5, [1.55, 0.5, 0.13, 1.8]],
}
## Antorcha de pared: a qué altura queda su pivote y cuánto se separa del centro del muro (media anchura del muro grueso del pack de ruinas).
const PARED_ALTO: float = 0.80
const PARED_SALIENTE: float = 0.42
## Cuánto se tiñe de naranja el modelo al arder (1 = como el brasero de metal del juego; ahí el pedestal de piedra entero salía naranja).
const EMISION_AL_ARDER: float = 0.2
const PARED_SALIENTE_FINO: float = 0.16     ## con los muros finos (0,29 u de grueso)
## 7/12/2026 («La fila que se apaga» en la cueva): en estilo cueva el muro es roca que ocupa TODA su casilla, y la antorcha metida hasta el centro del muro
## (S − saliente) quedaba enterrada: no se veía ni apagada ni ardiendo. Ahí se separa del centro de SU casilla solo esto (u), a ras de la cara de la roca.
const PARED_CUEVA: float = 0.95
## Lado del muro -> [casilla vecina, giro en grados]. La pieza mira al sur tal cual (soporte al norte).
const LADOS: Array = [[Vector2i(0, -1), 0.0], [Vector2i(-1, 0), 90.0], [Vector2i(1, 0), -90.0], [Vector2i(0, 1), 180.0]]


static func disponible(modelo: String = "pie") -> bool:
	return MODELOS.has(modelo) and ResourceLoader.exists(RUTA % String(MODELOS[modelo][0]))


## Viste `br` con el modelo. `mundo` es la maqueta (para saber dónde hay muro) y `celda` la casilla del brasero. Devuelve false si no pudo.
static func vestir(br: Reactivo3D, modelo: String, mundo: Object = null, celda: Vector2i = Vector2i.ZERO) -> bool:
	if br == null or not disponible(modelo):
		return false
	var m: Array = MODELOS[modelo]
	var pieza: Node3D = (load(RUTA % String(m[0])) as PackedScene).instantiate() as Node3D
	var visual := Node3D.new()
	visual.name = "visual_" + String(m[0])
	visual.add_child(pieza)
	pieza.scale = Vector3.ONE * float(m[1])
	if modelo == "pared":
		# El brasero ENTERO se va al muro (no solo su dibujo): así la llama, la luz y la caja de acierto están donde se ve la antorcha, y todo lo
		# que pregunta «qué hay en esta casilla» por la posición (las flechas, los haces) deja de encontrarla en mitad del pasillo. Probado el 3/12:
		# moviendo solo el dibujo, una flecha lanzada desde su casilla chocaba con ella nada más salir. Su `celda` (la del mapa) no cambia: las
		# reglas `; puzle` la siguen encontrando por ahí.
		var lado: Array = _lado_con_muro(mundo, celda)
		var hacia := Vector3(float((lado[0] as Vector2i).x), 0.0, float((lado[0] as Vector2i).y))
		var gruesos: bool = mundo != null and bool(mundo.get("ruinas_muros_gruesos"))
		var hacia_muro: float = S - (PARED_SALIENTE if gruesos else PARED_SALIENTE_FINO)
		if mundo != null and str(mundo.get("estilo")) == "cueva":        # str(): un mundo sin `estilo` da null y String(null) revienta
			hacia_muro = PARED_CUEVA        # 7/12: en la cueva la roca llena la casilla de muro entera: la antorcha va en su cara, no dentro
		br.position += hacia * hacia_muro
		visual.position = Vector3(0.0, PARED_ALTO, 0.0)
		visual.rotation.y = deg_to_rad(float(lado[1]))
	if not br.llama.is_connected(_al_cambiar_llama.bind(br)):
		br.llama.connect(_al_cambiar_llama.bind(br))
	if br.is_lit:
		_al_cambiar_llama(true, br)
	br.mult_emision = EMISION_AL_ARDER
	br.set_meta("modelo_pack", modelo)
	br.cambiar_visual(visual, m[2])
	if modelo == "pared":
		# La casilla queda libre: fuera el cuerpo sólido que la maqueta le puso al brasero de pie (con él, ni se pasaba ni salía una flecha
		# lanzada desde esa casilla) y fuera la marca de casilla bloqueada. Se repite un poco después por si el cuerpo aún no estaba montado.
		_liberar_casilla(mundo, br, celda)
		if br.is_inside_tree():
			for espera in [0.3, 1.5]:
				br.create_tween().tween_callback(_liberar_casilla.bind(mundo, br, celda)).set_delay(float(espera))      # del brasero: si se va antes, no salta
	return true


## LLAMA PROPIA (3/12, Pablo: «sí, llama propia»). El fuego del brasero es el pilar de FuegoToy, pensado para arder A RAS DE SUELO: una de sus
## capas, «BaseLenguas», son láminas tumbadas que lamen el suelo alrededor del pie del fuego. En el brasero del juego caen dentro de su
## cuenco ancho; sobre el cesto estrecho de este salían de lado, al aire (visto capa a capa con herramientas/captura_llama_brasero_pack.gd).
## Aquí se le quita esa capa a la llama de ESTE brasero cada vez que se enciende. FuegoToy no se toca: el resto de fuegos queda como estaba.
const CAPAS_FUERA: Array = ["BaseLenguas"]


static func _al_cambiar_llama(encendida: bool, br: Reactivo3D) -> void:
	if not encendida or not is_instance_valid(br) or not br.is_inside_tree():
		return
	estrechar_llama(br.get("_llama") as Node3D)
	# el pilar se construye (y se reconstruye) un poco después de encenderse: se repasa
	for espera in [0.05, 0.3, 1.0]:
		br.create_tween().tween_callback(_estrechar_la_de.bind(br)).set_delay(float(espera))      # del brasero: si se va antes, no salta


static func _estrechar_la_de(br: Reactivo3D) -> void:
	estrechar_llama(br.get("_llama") as Node3D)


## Quita de una llama (FuegoToy) las capas que no caben en el cesto. Devuelve cuántas ha quitado.
static func estrechar_llama(llama: Node3D) -> int:
	if llama == null or not is_instance_valid(llama):
		return 0
	var n: int = 0
	for nombre in CAPAS_FUERA:
		for capa in llama.find_children(String(nombre), "", true, false):
			if capa is Node3D and (capa as Node3D).visible:
				(capa as Node3D).visible = false
				n += 1
	return n


static func _liberar_casilla(mundo: Object, br: Reactivo3D, celda: Vector2i) -> void:
	if mundo == null or not is_instance_valid(mundo):
		return
	if "_bloqueadas" in mundo:
		(mundo.get("_bloqueadas") as Dictionary).erase(celda)
	var solidos: Node = (mundo as Node).get_node_or_null("Solidos") if mundo is Node else null
	if solidos != null:
		var p: Vector3 = Terreno3D.centro_de(celda, 0.0)
		for cuerpo in solidos.get_children():
			if cuerpo is StaticBody3D and Vector2(cuerpo.global_position.x - p.x, cuerpo.global_position.z - p.z).length() < 0.6:
				cuerpo.remove_from_group("bloquea")        # ya: la fuente de solidez por nodos lo cuenta mientras siga en el grupo
				cuerpo.queue_free()
				br.set_meta("cuerpos_quitados", int(br.get_meta("cuerpos_quitados", 0)) + 1)
	Terreno3D.liberar_celda(celda)


## El primer lado de la casilla que da a un muro (`#`), empezando por el norte, que es el que se ve desde la cámara.
static func _lado_con_muro(mundo: Object, celda: Vector2i) -> Array:
	if mundo != null and mundo.has_method("_letra") and mundo.has_method("_en_mapa"):
		for lado in LADOS:
			var c: Vector2i = celda + (lado[0] as Vector2i)
			if bool(mundo.call("_en_mapa", c)) and String(mundo.call("_letra", c)) == "#":
				return lado
	return LADOS[0]
