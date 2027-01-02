@abstract
# Maqueta (prueba_test2), capa 6 de 12: decorado (bibliotecas de Meshy), borde natural, setos, objetos reactivos, telaranas y plantillas de lotes.
extends "res://presentacion/maqueta/maqueta_orilla_hielo.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _poner_colision(id_pedido: String, t: Transform3D) -> void
@abstract func _poner_fase(c: Vector2i, fase: int) -> void

## 29/11: las bibliotecas se abren BAJO DEMANDA (el índice «pieza → archivo» y lo abierto viven en Pieza3D: ver `Pieza3D.preparar_indice`). Antes cada montaje leía e
## instanciaba aquí los 217 GLB sueltos y las 7 bibliotecas grandes, los usara el nivel o no, y los soltaba al acabar.
var _bibliotecas_cerradas: bool = true           ## antes de `_cargar_bibliotecas` y acabado el montaje `_buscar_pieza` no encuentra nada (como antes, con las bibliotecas ya liberadas)

func _cargar_bibliotecas() -> void:
	_busqueda_piezas.clear()
	_bibliotecas_cerradas = false
	for ruta in BIBLIOTECAS:
		if not ResourceLoader.exists(String(ruta)):
			_avisos.append("falta " + String(ruta).get_file())
	Pieza3D.preparar_indice(true)

## El id que se usa de verdad: la sustituta si existe en alguna biblioteca.
func _id_real(id: String) -> String:
	var nuevo: String = String(SUSTITUTAS.get(id, ""))
	if nuevo != "" and _hay_pieza(nuevo):
		# Una regenerada suelta con el id viejo (meshy/piezas/<id>.glb) gana a la sustituta.
		if _hay_pieza(id) and _en_piezas_sueltas(id):
			return id
		return nuevo
	return id

## 13/11: lo que encuentra `find_child` en las bibliotecas, por id: [nodo de la primera biblioteca que lo tiene (o null), ¿está en alguna suelta?].
## Se buscaba de nuevo (recorriendo todas las bibliotecas) hasta tres veces por pieza puesta: ~1 s del montaje del Bosque 02.
var _busqueda_piezas: Dictionary = {}

func _buscar_pieza(id: String) -> Array:
	if _busqueda_piezas.has(id):
		return _busqueda_piezas[id]
	var primero: Node3D = null if _bibliotecas_cerradas else Pieza3D.nodo_de(id)
	var suelta: bool = primero != null and Pieza3D.ruta_de_pieza(id).begins_with(CARPETA_PIEZAS)
	var res: Array = [primero, suelta]
	_busqueda_piezas[id] = res
	return res

func _hay_pieza(id: String) -> bool:
	return _buscar_pieza(id)[0] != null

func _en_piezas_sueltas(id: String) -> bool:
	return bool(_buscar_pieza(id)[1])

## Copia de una pieza escalada a su medida, con la base en y = 0. null si no está en ninguna biblioteca.
func _pieza(id: String, con_variantes: bool = true) -> Node3D:
	# 26/11: pieza de la TABLA DE DECORADO que viene de un pack (`pn_…` de Pure Nature con el material del juego, `lost_…` de Lost Cave): su visual lo da Pieza3D
	if TablaDecorado.es_externa(id):
		var ext: Node3D = Pieza3D.visual_decorado(id)
		if ext == null and not _avisos.has("sin pieza " + id):
			_avisos.append("sin pieza " + id)
		return _a_paleta(ext, id) if ext != null else null
	# 26/11: vegetación que Pablo eligió sustituir por la del pack Pure Nature (TablaVariantes), al tamaño de la pieza que sustituye
	var variante: Node3D = Pieza3D.visual_variante(id, TablaVariantes.elegir(id)) if con_variantes else null
	if variante != null: return _a_paleta(variante, id)
	var aprobado: Node3D = Pieza3D.visual_aprobado(id)
	if aprobado != null: return _a_paleta(aprobado,id)
	# 12/10: modelo suelto `meshy/piezas/<id>.glb` (p. ej. el cristal de la fuente eléctrica): se usa tal cual, sin depender del nombre del nodo.
	var suelto: String = "res://arte/meshy/piezas/" + id + ".glb"
	if ResourceLoader.exists(suelto):
		var escena_suelta: PackedScene = Pieza3D.escena(suelto)      # 29/11: se queda en memoria entre niveles (ver Pieza3D.escena)
		if escena_suelta != null:
			var suelto_n: Node3D = escena_suelta.instantiate() as Node3D
			suelto_n.rotation.y = deg_to_rad(Pieza3D.giro_de(id))      # giro por modelo: lo endereza (ver Pieza3D.GIRO_MODELO), antes de medirlo en _normalizar
			return _a_paleta(_normalizar(suelto_n, id), id)
	var n: Node3D = _buscar_pieza(id)[0]
	if n != null:
		var copia: Node3D = n.duplicate() as Node3D
		copia.transform = Transform3D.IDENTITY
		copia.rotation.y = deg_to_rad(Pieza3D.giro_de(id))       # 4/11: enderezar el modelo (Pieza3D.GIRO_MODELO), antes de medirlo
		return _a_paleta(_normalizar(copia, id), id)
	# 13/12: con las bibliotecas ya cerradas (acabado el montaje) no encontrar la pieza aquí es lo normal, no un fallo: quien la pide
	# entonces (recolectables, jarrón con `modelo=`, la losa del guardián: BrilloPulso3D.modelo) carga después su `arte/piezas/<id>.tscn`.
	# El aviso se queda para el montaje, que es cuando una pieza que falta deja un hueco en el nivel.
	if not _bibliotecas_cerradas and not _avisos.has("sin pieza " + id):
		_avisos.append("sin pieza " + id)
	return null

## 14.2 (c): las piezas de Meshy que se salen de la paleta se tiñen hacia ella (Paleta3D.PIEZAS: lo medido y a qué color se acercan).
const ArbustoAgua = preload("res://presentacion/arbusto_agua.gd")

func _a_paleta(n: Node3D, id: String) -> Node3D:
	ArbustoAgua.registrar(n, id)
	if n != null:
		var t: Color = Paleta3D.tinte_de_pieza(id)
		if t != Color.WHITE:
			Paleta3D.tintar(n, t)
	return n

func _normalizar(modelo: Node3D, id: String) -> Node3D:
	var caja: AABB = _caja(modelo, Transform3D.IDENTITY)
	var raiz := Node3D.new()
	raiz.add_child(modelo)
	if caja.size.y <= 0.0001:
		return raiz
	var f: float = 1.0
	if MEDIDA_ANCHO.has(id):
		f = float(MEDIDA_ANCHO[id]) / maxf(caja.size.x, caja.size.z)
	else:
		f = float(MEDIDA.get(id, 1.0)) / caja.size.y
	modelo.scale *= f
	var cx: float = caja.position.x + caja.size.x * 0.5
	var cz: float = caja.position.z + caja.size.z * 0.5
	modelo.position = -Vector3(cx, caja.position.y, cz) * f
	if PLANAS.has(id):
		# Pieza plana: se entierra salvo un grosor fijo, sea cual sea el que traiga la malla (placa 0,05, baldosa 0,04).
		var grosor: float = float(PLANAS[id])
		var alto_final: float = caja.size.y * f
		if alto_final > grosor:
			modelo.position.y -= alto_final - grosor
	return raiz

func _caja(n: Node, acum: Transform3D) -> AABB:
	var t: Transform3D = acum
	if n is Node3D:
		t = acum * (n as Node3D).transform
	var res := AABB()
	var vacia: bool = true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		res = t * (n as MeshInstance3D).mesh.get_aabb()
		vacia = false
	for h in n.get_children():
		var sub: AABB = _caja(h, t)
		if sub.size != Vector3.ZERO:
			res = sub if vacia else res.merge(sub)
			vacia = false
	return res

## Pone una pieza en una casilla, algo desplazada, girada y con un tamaño variado para que no marque la rejilla.
## 4/11 (Pablo, playtest del Bosque 02): las piezas ya NO giran al azar (era herencia de la vista isométrica, con ángulos de 30-40°):
## miran a norte, sur, este u oeste, y se elige el giro que mejor se lee con la cámara fija al norte (masa visual y reconocibilidad).
##   FRENTE_A_CAMARA  piezas con una cara que se lee (cartel, tótem, cofre, brasero, tienda, estatua…): 0°, de cara a la cámara.
##   ALARGADAS        lo largo va de este a oeste (0° o 180°): así enseñan toda su masa y no se acortan en profundidad.
##   el resto         0, 90, 180 o 270 según la casilla (variedad sin ángulos raros).
## La telaraña ya nacía a 0° (su red en el plano XY, de cara a la cámara). `GIRO_CARDINAL = false` vuelve al giro libre de antes.
const GIRO_CARDINAL: bool = true

const FRENTE_A_CAMARA: Array = ["cartel", "totem_runico", "brasero", "fogata", "tienda_goblin", "estandarte_goblin", "puerta_goblin",
	"torre_goblin", "estatua_piedra", "cofre", "cofre_epico", "cofre_legendario", "puesto", "puesto_mercado", "dummy", "tinaja_ruina",
	"cristal_sanctuario", "portal_salida", "arco_ruina", "arco_puerta", "telarana", "pilar"]

const ALARGADAS: Array = ["tronco", "troncos_apilados", "tronco_musgoso", "tronco_enredadera", "tronco_seco", "tronco_resina",
	"tronco_sin_resina", "seto_seco", "arbusto_otono", "valla", "valla_lianas", "empalizada_goblin", "banco", "laja_piedra"]

## Una pieza del papel `papel` (ver la tabla) para el estilo de este nivel. `k` es el entero del reparto (un hash de la casilla, o `rng.randi()`).
## Con `decorado_bioma` apagado salen solo las piezas del juego (las listas de antes de la tabla); con él encendido, también las del pack, y la
## semilla del mapa entra en el reparto. "" si el papel no tiene piezas.
func _del_papel(papel: String, k: int) -> String:
	if decorado_bioma:
		return TablaDecorado.elegir(estilo, papel, k + semilla_decorado * 40503, true)
	return TablaDecorado.elegir(estilo, papel, k, false)

## 26/11: cuántos modelos DISTINTOS de un mismo papel hay como mucho en cada TROZO de 7×7 casillas (el tamaño de un lote, `BLOQUE_LOTE`). Cada modelo distinto es
## un MultiMesh más por trozo (y cada uno, una llamada de dibujo más): con los 20 modelos de árbol de la tabla mezclados al azar, un trozo llevaba 20 lotes. Así,
## cada trozo lleva unos pocos (elegidos por peso, según el trozo y la semilla) y el bosque cambia de especie de un trozo a otro, como un bosque de verdad.
## 0 = sin límite. Solo con `decorado_bioma`.
const MODELOS_POR_TROZO: Dictionary = {"arbol_masa": 4, "arbol_borde": 3, "masa_menor": 2, "decor_claro": 4, "adorno_borde": 4}

const LADO_TROZO: int = 7

## Como `_del_papel`, pero limitado a `MODELOS_POR_TROZO` modelos distintos en el trozo de la casilla `c`.
func _del_papel_en(papel: String, k: int, c: Vector2i) -> String:
	var n: int = int(MODELOS_POR_TROZO.get(papel, 0))
	if not decorado_bioma or n <= 0 or c.x < 0:
		return _del_papel(papel, k)
	var lista: Array = TablaDecorado.filas(estilo, papel, true)
	if lista.size() <= n:
		return _del_papel(papel, k)
	var sub: Array = []
	var i: int = 0
	while sub.size() < n and i < n * 6:
		var id: String = TablaDecorado.elegir_de(lista, _hash(floori(c.x / float(LADO_TROZO)), floori(c.y / float(LADO_TROZO)), 800 + i * 13 + papel.length() * 7 + semilla_decorado))
		if id != "" and not sub.has(id):
			sub.append(id)
		i += 1
	return String(sub[posmod(k, sub.size())]) if not sub.is_empty() else _del_papel(papel, k)

func _giro_por_defecto(id: String, h: int) -> float:
	if not GIRO_CARDINAL:
		return float(h % 360)
	if FRENTE_A_CAMARA.has(id):
		return 0.0
	if ALARGADAS.has(id):
		return 180.0 * float(h % 2)
	return 90.0 * float(h % 4)

## 5/11: los muros goblin (empalizada `x` y puerta `y`) se orientan por sus vecinas: 90° si el muro sigue por Z (vecina de arriba o abajo
## y ninguna a los lados), 0° en cualquier otro caso (sigue por X, o suelta). Así el modelo queda en la línea del muro y su colisión (que sale del modelo) también.
func _giro_de_tramo(c: Vector2i) -> float:
	var vertical: bool = _es_tramo(c + Vector2i(0, -1)) or _es_tramo(c + Vector2i(0, 1))
	var horizontal: bool = _es_tramo(c + Vector2i(-1, 0)) or _es_tramo(c + Vector2i(1, 0))
	return 90.0 if vertical and not horizontal else 0.0

func _es_tramo(c: Vector2i) -> bool:
	if c.y < 0 or c.y >= _mapa.size() or c.x < 0 or c.x >= String(_mapa[c.y]).length():
		return false
	return ["x", "y"].has(String(_mapa[c.y])[c.x])

## 8/11 (Pantano): el muro # NO es una fila de iguales: manglar (la mayoria), sauce al fondo, arbol muerto si ya existe la pieza, y de vez en cuando un matojo de eneas o unas raices (huecos),
## cada uno con giro libre por casilla y la escala de _poner (0,88-1,12).
func _muro_pantano(c: Vector2i, h: int) -> void:
	var k: int = (h >> 3) % 10
	var id: String = _del_papel_en("arbol_borde" if _borde_de_muro(c) else "arbol_masa", h >> 4, c)      # 26/11: el manglar de siempre + (con `decorado_bioma`) árboles del pack
	if id == "":
		id = "arbol_manglar"
	if k == 4 and not _borde_de_muro(c):
		id = "sauce"
	elif k == 5 and ResourceLoader.exists("res://arte/piezas/arbol_muerto.tscn"):
		id = "arbol_muerto"
	elif k == 6:
		id = "juncos_altos"
	elif k == 7:
		id = "raices_musgo"
	_poner(id, c, ALTO, true, true, float((h >> 5) % 360))

## El árbol viejo y el sauce tienen el TRONCO descentrado (las raíces y el tronco hueco salen hacia un lado del modelo): girados, invaden la
## casilla de al lado. Pegado a algo que se pisa solo va el pino (tronco centrado) y los otros dos quedan para el fondo del muro.
## (4/11: con ellos en el borde, el pasillo del escondite (8,26) del Bosque 02 quedaba tapado.)
func _arbol_de_muro(h: int, c: Vector2i = Vector2i(-1, -1)) -> String:
	if estilo == "pantano":          # 8/11: los muros del pantano son manglares (el sauce, de vez en cuando, en el fondo)
		return "arbol_manglar" if (c.x >= 0 and _borde_de_muro(c)) or (h >> 3) % 4 != 0 else "sauce"
	if c.x >= 0 and _borde_de_muro(c):
		var borde: String = _del_papel_en("arbol_borde", h >> 3, c)
		return borde if borde != "" else "pino"
	var arbol: String = _del_papel_en("arbol_masa", h >> 3, c)
	return arbol if arbol != "" else "pino"

## ---- 20/12/2026 · BORDE NATURAL LEGIBLE (Pablo: «integra para crear muros naturales algo para que sea legible dónde es transitable y dónde no; revisa
## cómo lo hacen otros juegos para que sea natural») ----
## La masa `#` del bosque bloquea su casilla ENTERA (2,3 u), pero lo que se veía era un árbol por casilla movido al azar: entre tronco y tronco se veía suelo
## y el choque llegaba antes que el modelo (la «colisión fantasma» del borde; ver docs/BORDE_NATURAL_LEGIBLE.md). Como en los juegos de vista alta (el seto
## o el acantilado de Zelda que marca su casilla, la roca y la raíz de borde de Hob o Tunic), cada CARA de la masa que da a suelo pisable lleva una CINTA DE
## CIERRE: piezas del papel `cierre_borde` (matas densas, helechos grandes y raíces, ~0,8 u) seguidas a lo largo de la cara, con su FRENTE en la línea
## de la casilla, que es justo donde para la jugadora. Solo cambia lo que se ve: la colisión sigue siendo la casilla. No va al horneado (`_registro`):
## sale de las letras en cada carga, también en los niveles horneados.
## `MS_CIERRE_BORDE=0` lo apaga (para comparar).
var cierre_borde: bool = OS.get_environment("MS_CIERRE_BORDE") != "0"

const CIERRE_POR_CARA: int = 3            ## piezas por cara de casilla (2,3 u): con piezas de ~0,9-1,2 u se solapan y no queda hueco

const CIERRE_DENTRO: float = 0.9          ## fracción del radio en planta que la pieza se mete hacia la masa: el resto asoma justo hasta la línea

const CIERRE_JITTER: float = 0.12         ## u de desorden a lo largo de la cara

var _radios_planta: Dictionary = {}

var n_cierre: int = 0                     ## piezas de cierre puestas (para las pruebas y la medida)

## Radio en planta (mitad del lado mayor de su caja) de la pieza `id` a escala 1.
func _radio_planta(id: String) -> float:
	if _radios_planta.has(id):
		return float(_radios_planta[id])
	var caja := AABB()
	var primero: bool = true
	for parte in _plantilla(id):
		var m: Mesh = (parte as Array)[0] as Mesh
		if m == null:
			continue
		var a: AABB = ((parte as Array)[1] as Transform3D) * m.get_aabb()
		caja = a if primero else caja.merge(a)
		primero = false
	var r: float = 0.0 if primero else 0.5 * maxf(caja.size.x, caja.size.z)
	_radios_planta[id] = r
	return r

## ¿Se anda por la casilla `q` (para decidir qué caras de la masa llevan cinta)? Suelo del mapa que no es muro, agua ni vacío.
func _pisable_para_borde(q: Vector2i) -> bool:
	if not _en_mapa(q):
		return false
	var l: String = _letra(q)
	return l != "#" and l != " " and not _es_agua(l)

## 02/01/2027: los rodeos de las puertas (`; cierra_recintos si` en el mapa; ver `cierre_recintos.gd`). Aquí se apunta qué caras llevan seto y se
## adelanta el de los lados de cada arco; `huellas_muros` pone lo que frena.
const CIERRE_RECINTOS := preload("res://presentacion/cierre_recintos.gd")
var cierre_recintos: RefCounted = null

func _cierre_de_recintos() -> RefCounted:
	if cierre_recintos == null:
		cierre_recintos = CIERRE_RECINTOS.new()
		cierre_recintos.leer(HorneadorNivel.ruta_mapa(nivel), _mapa)
	return cierre_recintos

const RELLENO_ESCALA: float = 0.75        ## escala (uniforme) de los helechos del relleno del arco

## Matas y seto de la cara `normal` de la casilla de centro `centro`, adelantados hacia la puerta hasta detrás del canto del arco.
## El seto va en TRES bultos, como cada cara: el acabado del bosque los lee de tres en tres (`setos.indexar`) para ponerles las hojas, y con uno
## suelto dejaba el nivel entero en bolas lisas. Salen de la masa hacia la puerta, así que solo tienen el grueso del arco.
func _relleno_de_arco_borde(centro: Vector3, normal: Vector3) -> void:
	var tangente := Vector3(-normal.z, 0.0, normal.x)
	var puerta: Vector3 = centro + normal * S
	var largo: float = 0.48
	var alto: float = SETO_ALTO * 0.5
	var base := Basis(Vector3.UP.cross(tangente), Vector3.UP, tangente) * Basis.from_scale(Vector3(largo, alto, 0.36))
	for j in range(SETO_BULTOS):
		var ps: Vector3 = puerta - normal * (CIERRE_RECINTOS.ALCANCE_RELLENO + largo + 0.77 * float(j))
		ps.y = ALTO + alto * 0.7
		_setos.append(Transform3D(base, ps))
	var id: String = "pn_fantasyforest_largefern3"
	if not _tiene_plantilla(id):
		return
	var r: float = _radio_planta(id) * RELLENO_ESCALA
	for lado: float in [-0.14, 0.14]:
		var p: Vector3 = puerta - normal * (CIERRE_RECINTOS.ALCANCE_RELLENO + r) + tangente * lado
		var giro: float = atan2(normal.x, normal.z) + (0.0 if lado < 0.0 else PI)
		if not _lotes.has(id):
			_lotes[id] = []
		(_lotes[id] as Array).append(Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * RELLENO_ESCALA), p))
		n_cierre += 1

## La cinta de cierre de la casilla de masa `c` (ver arriba). Solo el bosque: la cueva, el pantano y las ruinas tienen su propia pared.
func _cierre_borde(c: Vector2i) -> void:
	if not cierre_borde or not decorado_por_lotes or estilo != "bosque" or _interior():
		return
	var recintos: RefCounted = _cierre_de_recintos()
	var centro: Vector3 = _centro_celda(c, ALTO)
	var caras: Array = []
	for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
		if _pisable_para_borde(c + d):
			caras.append(d)
	for d in caras:
		var dd: Vector2i = d
		var normal := Vector3(float(dd.x), 0.0, float(dd.y))              # hacia el suelo
		var tangente := Vector3(-float(dd.y), 0.0, float(dd.x))
		for k in range(CIERRE_POR_CARA):
			var h: int = _hash(c.x * 4 + dd.x + 2, c.y * 4 + dd.y + 2, 9100 + k * 31)
			var id: String = _del_papel_en("cierre_borde", h >> 2, c)
			if id == "" or not _tiene_plantilla(id):
				continue
			var escala: float = 0.9 + float(h % 21) / 100.0                # uniforme (nada de estirar: «assets sin deformar»)
			var r: float = _radio_planta(id) * escala
			var a_lo_largo: float = ((float(k) + 0.5) / float(CIERRE_POR_CARA) - 0.5) * S + (float((h >> 5) % 25) / 24.0 - 0.5) * 2.0 * CIERRE_JITTER
			# Las esquinas: si la cara vecina también da a suelo, la pieza del extremo se queda dentro de la casilla (no invade la otra cara).
			a_lo_largo = clampf(a_lo_largo, -S * 0.5 + r * 0.6, S * 0.5 - r * 0.6)
			var p: Vector3 = centro + normal * (S * 0.5 - r * CIERRE_DENTRO) + tangente * a_lo_largo
			var giro: float = float((h >> 9) % 360)
			var t := Transform3D(Basis(Vector3.UP, deg_to_rad(giro)).scaled(Vector3.ONE * escala), p)
			if not _lotes.has(id):
				_lotes[id] = []
			(_lotes[id] as Array).append(t)
			if SOMBRA_CONTACTO.has(id):
				var rs: float = float(SOMBRA_CONTACTO[id]) * escala
				_sombras.append(Transform3D(Basis.IDENTITY.scaled(Vector3(rs * 2.0, 1.0, rs * 1.7)), Vector3(p.x, Y_DECAL - 0.005, p.z)))
			n_cierre += 1
		# 20/12 (Pablo: «usaría setos con poco detalle para rellenar huecos; así es más legible dónde se puede pasar y dónde no»): detrás de la orla,
		# un SETO continuo de bultos lisos a lo largo de toda la cara. No es el `seto_seco` (ese es de puzle y se quema: enseñaría que el borde arde).
		if seto_borde:
			for j in range(SETO_BULTOS):
				var hs: int = _hash(c.x * 4 + dd.x + 2, c.y * 4 + dd.y + 2, 9300 + j * 17)
				var largo: float = ((float(j) + 0.5) / float(SETO_BULTOS) - 0.5) * S
				var ancho: float = S / float(SETO_BULTOS) * 0.75 + float(hs % 9) / 100.0          # semieje a lo largo: se solapan con el vecino
				var alto: float = SETO_ALTO * 0.5 * (0.9 + float((hs >> 4) % 21) / 100.0)
				var fondo: float = SETO_FONDO * 0.5
				var ps: Vector3 = centro + normal * (S * 0.5 - fondo - SETO_RETRANQUEO) + tangente * largo
				ps.y = ALTO + alto * 0.7
				var base := Basis(-tangente, Vector3.UP, normal)          # (-t) × arriba = normal: base directa, sin espejo
				_setos.append(Transform3D(base.scaled(Vector3(ancho, alto, fondo)), ps))
			if recintos.activo:
				recintos.apuntar_cara(c, dd)
				if recintos.relleno_de(c, dd):
					_relleno_de_arco_borde(centro, normal)

## 20/12 · el seto de poco detalle del borde (ver `_cierre_borde`). `MS_SETO_BORDE=0` lo apaga.
var seto_borde: bool = OS.get_environment("MS_SETO_BORDE") != "0"

const SETO_BULTOS: int = 3                ## bultos por cara de casilla

const SETO_ALTO: float = 0.85             ## u (la chibi mide ~1: le llega por el pecho, se lee «no pasa» y no tapa)

const SETO_FONDO: float = 0.9             ## u hacia dentro de la masa

const SETO_RETRANQUEO: float = 0.08       ## u que el frente se queda detrás de la línea, para que la orla asome delante

const SETO_COLOR_PIE: Color = Color(0.10, 0.20, 0.09)

const SETO_COLOR_COPA: Color = Color(0.27, 0.45, 0.17)

var _setos: Array[Transform3D] = []

## Todos los bultos de seto en un solo MultiMesh (una llamada de dibujo).
func _construir_setos() -> void:
	if _setos.is_empty():
		return
	var esfera := SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 2.0
	esfera.radial_segments = 14
	esfera.rings = 7
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform vec3 pie : source_color;
uniform vec3 copa : source_color;
varying vec3 pos_mundo;
varying float alto_local;
void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	alto_local = VERTEX.y;
}
float ruido(vec2 p) { return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float t = smoothstep(-0.6, 0.9, alto_local);
	float n = mix(ruido(pos_mundo.xz * 2.1), ruido(pos_mundo.xz * 2.1 + 0.5), 0.5);
	ALBEDO = mix(pie, copa, t) * (0.9 + 0.2 * n);
	ROUGHNESS = 1.0;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("pie", SETO_COLOR_PIE)
	mat.set_shader_parameter("copa", SETO_COLOR_COPA)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = esfera
	mm.instance_count = _setos.size()
	for i in range(_setos.size()):
		mm.set_instance_transform(i, _setos[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "setos_borde"
	mi.multimesh = mm
	mi.material_override = mat
	_props.add_child(mi)
	_n_lotes += 1

## ¿La casilla de muro `c` toca (en las 8 direcciones) una casilla que no es muro? Fuera del mapa cuenta como muro.
func _borde_de_muro(c: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var y: int = c.y + dy
			var x: int = c.x + dx
			if y < 0 or y >= _mapa.size() or x < 0 or x >= String(_mapa[y]).length():
				continue
			if String(_mapa[y])[x] != "#":
				return true
	return false

func _poner(id_pedido: String, c: Vector2i, y: float, bloquea: bool, variar: bool = true, giro_fijo: float = -1.0, forma_local: Vector3 = Vector3.ONE, desp_local: float = 0.0) -> Node3D:
	var id: String = _id_real(id_pedido)
	var p: Vector3 = _centro_celda(c, y if PLANAS.has(id) else y - HUNDIR)
	var h: int = _hash(c.x, c.y, id_pedido.length())
	var escala: float = 1.0
	if variar:
		p += Vector3(float(h % 61 - 30) / 100.0, 0.0, float((h >> 6) % 61 - 30) / 100.0) * S * 0.5
		escala = 0.88 + float(h % 25) / 100.0
	var giro: float = float(_giros[c]) if _giros.has(c) else (giro_fijo if giro_fijo >= 0.0 else _giro_por_defecto(id_pedido, h))
	# 28/11: `forma_local` estira la pieza en SUS ejes (x = a lo largo de la cara, z = fondo; las paredes de cueva lo usan para estrecharse) y `desp_local` la
	# desplaza en su +Z (hacia el frente). Con los valores por defecto la transformación es idéntica a la de siempre. Una escala de mundo no valdría: el eje de
	# fondo depende del giro de cada pieza.
	var base_giro := Basis(Vector3.UP, deg_to_rad(giro))
	if forma_local != Vector3.ONE:
		p += base_giro * Vector3(0.0, 0.0, desp_local)
	var base: Basis = (base_giro * Basis.from_scale(forma_local)).scaled(Vector3.ONE * escala)
	_registro.append([id_pedido, c, Transform3D(base, p), bloquea,
		"marcador" if _en_marcador else "decor"])
	if _modo_escena or (_modo_nivel and not _en_marcador):
		return null         # el nivel viene del .tscn: lo coloca _instanciar_escena (y de ahí sale qué bloquea)
	if bloquea:
		_bloqueadas[c] = true
	var t_pieza := Transform3D(base, p)
	if _en_marcador and _marca_tf.has(c):
		# 13/10: el marcador tal cual (posición, giro y escala), como lo dibuja el editor. También en los lotes: el decorado
		# va por lotes (decorado_por_lotes) y antes el lote se llenaba con el centro de la casilla, sin la escala del marcador.
		t_pieza = _marca_tf[c]
	if objetos_reactivos and TOCONES.has(id) and _tocon_reactivo(id_pedido, t_pieza):
		return null
	if bloquea and _modo_nivel:
		# 12/11: una pieza que sale de un MARCADOR del nivel (seta, raíz y flor reactivas, dummy…) bloqueaba su casilla ENTERA: no viene del .tscn como pieza, así que
		# no traía cuerpo. Ahora lleva el mismo cuerpo medido sobre el modelo que cualquier otra pieza (`_poner_colision`) y la casilla cuenta como «de pieza».
		_celdas_pieza[c] = true
		_poner_colision(id_pedido, t_pieza)
	if decorado_por_lotes:
		if not _tiene_plantilla(id):
			return null
		if not _lotes.has(id):
			_lotes[id] = []
		(_lotes[id] as Array).append(t_pieza)
		if SOMBRA_CONTACTO.has(id):
			var r: float = float(SOMBRA_CONTACTO[id]) * escala
			_sombras.append(Transform3D(Basis.IDENTITY.scaled(Vector3(r * 2.0, 1.0, r * 1.7)), Vector3(t_pieza.origin.x, Y_DECAL - 0.005, t_pieza.origin.z)))
		return null
	var n: Node3D = _pieza(id)
	if n == null:
		return null
	n.transform = t_pieza
	_props.add_child(n)
	return n

## 13/10: la piedra del canal va donde el marcador está en el editor (posición, giro y escala). Material original (gris).
## Antes se ponía en el centro de la casilla y sin escala, así que no coincidía con lo que se veía en Nivel_Bosque.
func _piedra_canal(n: Node3D, c: Vector2i) -> void:
	if _canal_tf.has(c):
		var t: Transform3D = _canal_tf[c]
		n.transform = Transform3D(t.basis, Vector3(t.origin.x, n.position.y, t.origin.z))

## 13/10: dónde está el marcador de la casilla `c` en el editor (su posición real), o el centro de la casilla a la altura `y`
## si no hay marcador (mapa de letras). Para que personajes y telarañas salgan donde se ven en Nivel_Bosque.
func _pos_marca(c: Vector2i, y: float) -> Vector3:
	if _marca_tf.has(c):
		var o: Vector3 = (_marca_tf[c] as Transform3D).origin
		return Vector3(o.x, y, o.z)
	return _centro_celda(c, y)

## 13/10: centro de una casilla de canal para el agua: el del marcador (dentro de su casilla) o el centro de la casilla.
func _canal_centro(c: Vector2i) -> Vector3:
	var centro: Vector3 = _centro_celda(c, ALTO)
	if _canal_tf.has(c):
		var t: Transform3D = _canal_tf[c]
		centro.x = t.origin.x
		centro.z = t.origin.z
	return centro


## --- Objetos que reaccionan a los hechizos (Reactivo3D, tarea 4.7) ---

## Un tocón como objeto que arde, en la transformación `t` de su pieza. false si no hay modelo (entonces sigue como decorado).
func _tocon_reactivo(id_pedido: String, t: Transform3D) -> bool:
	var raiz: Node3D = _pieza(_id_real(id_pedido))
	if raiz == null:
		return false
	if raiz.get_child_count() == 0:
		raiz.free()
		return false
	var modelo: Node3D = raiz.get_child(0) as Node3D
	raiz.remove_child(modelo)
	raiz.free()
	var c: Vector2i = _celda_de(t.origin)
	# Posición del marcador, no nombre autoasignado del nodo: estable al recargar.
	var clave: String = Rompible3D._limpio(scene_file_path)+".tocon."+Rompible3D._limpio("%s_%d_%d_%d" % [id_pedido,roundi(t.origin.x*100),roundi(t.origin.y*100),roundi(t.origin.z*100)])
	if Flags.i().tiene(clave):
		preload("res://presentacion/estados_blender_3d.gd").restos(_props,_props.global_transform*t,true,Pieza3D._caja(modelo,Transform3D.IDENTITY).size)
		modelo.free()
		return true
	_bloqueadas[c] = true
	var r: Reactivo3D = _nuevo_reactivo("tronco", c, t.origin, modelo, "")
	r.flag_consumido=clave
	r.name = "reactivo_tocon"
	r.set_meta("tocon", id_pedido)
	r.transform = t
	_props.add_child(r)
	return true

## 13/12 (Pablo, revisión de reactivos: «hacerlo recolectable», «crear el recolectable»): la seta, la flor y el corro de setas de letra (`s`, `f`, `h`) eran decorado
## sin comportamiento. Ahora son un Recolectable3D con su modelo de siempre: se cogen con E (seta o flor de luna) y un elemento lanzado antes las transforma, como
## las de `; pieza`. No bloquean el paso. En un nivel que viene de un .tscn se queda como estaba (lo coloca la escena), igual que hace `_poner`.
func _planta_recogible(planta: String, pieza: String, c: Vector2i) -> void:
	if _modo_escena or (_modo_nivel and not _en_marcador):
		return
	var rc := Recolectable3D.new()
	rc.name = "recogible_%s_%d_%d" % [planta, c.x, c.y]
	rc.pieza_propia = pieza
	rc.preparar(c, "", 0.0, self, planta)
	rc.position = _centro_celda(c, ALTO)
	_props.add_child(rc)

## Pone un Reactivo3D con la pieza de Meshy de visual (ya no va a lotes: hace falta como nodo para tintarla).
func _reactivo_pieza(tipo: String, id_pedido: String, c: Vector2i, y: float, bloquea: bool, variar: bool = true,
		giro_fijo: float = -1.0, elemento: String = "", encendida: bool = false) -> Reactivo3D:
	var raiz: Node3D = _pieza(_id_real(id_pedido))
	if raiz == null:
		return null
	var modelo: Node3D = raiz.get_child(0) as Node3D
	raiz.remove_child(modelo)
	raiz.free()
	var p: Vector3 = _centro_celda(c, y if PLANAS.has(_id_real(id_pedido)) else y - HUNDIR)
	var h: int = _hash(c.x, c.y, id_pedido.length())
	var escala: float = 1.0
	if variar:
		p += Vector3(float(h % 61 - 30) / 100.0, 0.0, float((h >> 6) % 61 - 30) / 100.0) * S * 0.5
		escala = 0.88 + float(h % 25) / 100.0
	if tipo == "surtidor" and _desvios.has(c):
		var dv: Vector2 = _desvios[c]          # la tinaja se queda donde la pusiste dentro de la casilla (marcador del nivel)
		p += Vector3(dv.x, 0.0, dv.y)
	var giro: float = float(_giros[c]) if _giros.has(c) else (giro_fijo if giro_fijo >= 0.0 else _giro_por_defecto(id_pedido, h))
	_registro.append([id_pedido, c, Transform3D(Basis(Vector3.UP, deg_to_rad(giro)), p), bloquea, "marcador"])    # solo el giro, para hornear
	if bloquea:
		_bloqueadas[c] = true
	# Sombra de contacto solo de los que se quedan (tótem, fogata, brasero); seto, tronco y telaraña se consumen.
	if (tipo == "totem" or tipo == "fogata" or tipo == "brasero") and SOMBRA_CONTACTO.has(_id_real(id_pedido)):
		var rs: float = float(SOMBRA_CONTACTO[_id_real(id_pedido)]) * escala
		_sombras.append(Transform3D(Basis.IDENTITY.scaled(Vector3(rs * 2.0, 1.0, rs * 1.7)), Vector3(p.x, Y_DECAL - 0.005, p.z)))
	var r: Reactivo3D = _nuevo_reactivo(tipo, c, p, modelo, elemento)
	if tipo in ["tronco","puerta_goblin","torre_goblin"]:
		r.clave_carbonizacion=Rompible3D._limpio(scene_file_path)+".madera."+Rompible3D._limpio("%s_%s_%d_%d" % [tipo,id_pedido,c.x,c.y])+".carbonizacion"
	if _marca_tf.has(c):
		r.transform = _marca_tf[c]     # 13/10: el marcador tal cual, como en el editor (sin variación aleatoria ni desvíos extra)
	else:
		r.scale = Vector3.ONE * escala
		r.rotation_degrees = Vector3(0.0, giro, 0.0)
	r.start_lit = encendida
	_props.add_child(r)
	return r

func _nuevo_reactivo(tipo: String, c: Vector2i, p: Vector3, visual: Node3D, elemento: String) -> Reactivo3D:
	var r := Reactivo3D.new()
	r.name = "reactivo_" + tipo
	if visual != null:
		r.add_child(visual)         # primero: el prerender saca el id de la primera hija
	r.preparar(tipo, c, elemento, _fx, visual)
	r.position = p
	r.hierba_cerca = _hierba_cerca
	r.consumido.connect(_al_consumir)
	r.activado.connect(_al_activar)
	_reactivos.append(r)
	return r

## Modelos de la telaraña (Pablo, 7/10, Tripo). Cada GLB trae DOS piezas lado a lado, que se separan al cargar por el signo de x:
##   telarana_red.glb:  x < 0 la red sana (blanca) · x > 0 la red ardiendo (brasas naranjas). 1 x 0,45 de ancho y alto.
##   telarana_base.glb: x < 0 el tronco seco sobre la roca con musgo (1 de alto) · x > 0 un tronco fino suelto (0,66).
## La BASE es decorado que se queda (la red se quema, los troncos no); la RED es el visual del Reactivo3D, con dos hijas
## "sana" y "ardiendo" que el reactivo alterna al prender y apagar.
const TELARANA_RED: String = "res://arte/meshy/telarana/telarana_red.glb"

const TELARANA_BASE: String = "res://arte/meshy/telarana/telarana_base.glb"

const TELARANA_ESCALA_RED: float = 3.9       ## la red sana mide 0,5 → 1,95 u: cubre la casilla entre los dos troncos

const TELARANA_ESCALA_BASE: float = 2.1      ## el tronco grande mide 1,0 → 2,1 u (el alto del cuerpo de la telaraña es 2)

static var _tel_mallas: Dictionary = {}      ## "sana" | "ardiendo" | "tronco" | "palo" -> [Mesh, AABB de la parte]

static var _tel_probado: bool = false

func _cargar_telarana() -> bool:
	return Pieza3D.telarana_cargar()      # 13/10: el código vive en Pieza3D (lo usa también el marcador `r` del editor)

static func _malla_de_glb(ruta: String) -> Mesh:
	if not ResourceLoader.exists(ruta):
		return null
	var ps: PackedScene = load(ruta) as PackedScene
	if ps == null:
		return null
	var raiz: Node = ps.instantiate()
	var mi: MeshInstance3D = raiz as MeshInstance3D
	if mi == null:
		var l: Array = raiz.find_children("*", "MeshInstance3D", true, false)
		mi = l[0] as MeshInstance3D if not l.is_empty() else null
	var m: Mesh = mi.mesh if mi != null else null
	raiz.free()
	return m

## [Mesh, AABB de la parte]: los triángulos de `malla` cuyo centro tiene x < 0 (`izquierda`) o x >= 0. Conserva UV y material.
static func _mitad_malla(malla: Mesh, izquierda: bool) -> Array:
	var res := ArrayMesh.new()
	var caja := AABB()
	var hay: bool = false
	for si in range(malla.get_surface_count()):
		var arr: Array = malla.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var nuevo := PackedInt32Array()
		var t: int = 0
		while t + 2 < idx.size():
			var mx: float = (v[idx[t]].x + v[idx[t + 1]].x + v[idx[t + 2]].x) / 3.0
			if (mx < 0.0) == izquierda:
				for k in range(3):
					nuevo.append(idx[t + k])
					# La AABB de la parte se mide a mano: la del ArrayMesh cuenta TODOS los vértices, también los de la otra mitad.
					caja = AABB(v[idx[t + k]], Vector3.ZERO) if not hay else caja.expand(v[idx[t + k]])
					hay = true
			t += 3
		arr[Mesh.ARRAY_INDEX] = nuevo
		res.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		res.surface_set_material(res.get_surface_count() - 1, malla.surface_get_material(si))
	return [res, caja]

## Una parte de la telaraña centrada en x/z, apoyada en y = 0 (si `al_suelo`) y escalada.
func _parte_telarana(clave: String, escala_parte: float, al_suelo: bool) -> MeshInstance3D:
	return Pieza3D.telarana_parte(clave, escala_parte, al_suelo)

## La telaraña: la red (reactivo, arde y se va) entre dos troncos (decorado, se quedan). Sin los modelos, la de antes:
## hilos 3D (Formas3D "telarana") en un plano de pie, radio 1.
func _poner_telarana(c: Vector2i) -> void:
	if _cargar_telarana():
		var red := Node3D.new()
		red.name = "telarana"
		var sana: MeshInstance3D = _parte_telarana("sana", TELARANA_ESCALA_RED, false)
		var ardiendo: MeshInstance3D = _parte_telarana("ardiendo", TELARANA_ESCALA_RED, false)
		ardiendo.visible = false
		for h in [sana, ardiendo]:
			var mh: MeshInstance3D = h
			mh.position.y += 1.15
			mh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			red.add_child(mh)
		# Giro y escala del marcador (nivel .tscn): se aplican a la red y a los troncos, no al Reactivo3D, para que su caja
		# de colisión siga siendo la de una casilla (la telaraña bloquea su casilla, la estires o no).
		var giro_t: float = deg_to_rad(float(_giros.get(c, 0.0)))
		var esc_t: Vector3 = _escalas.get(c, Vector3.ONE)
		red.rotation.y = giro_t
		red.scale = esc_t
		var rt: Reactivo3D = _nuevo_reactivo("telarana", c, _pos_marca(c, ALTO), red, "")
		_props.add_child(rt)
		# Los troncos, a los lados de la red (en x, el plano de la red es XY) y un poco hacia atrás.
		var base := Node3D.new()
		base.name = "telarana_base"
		base.position = _pos_marca(c, ALTO)
		base.rotation.y = giro_t
		base.scale = esc_t
		for tr in Pieza3D.telarana_troncos():       # los mismos troncos que dibuja el marcador `r` en el editor
			base.add_child(tr as Node3D)
		_props.add_child(base)
		return
	var s3: MeshInstance3D = Formas3D.instancia("telarana", Color(0.93, 0.93, 0.97))
	s3.name = "telarana"
	s3.position = Vector3(0.0, 1.0, 0.0)
	var r: Reactivo3D = _nuevo_reactivo("telarana", c, _centro_celda(c, ALTO), s3, "")
	_props.add_child(r)

## 11/10 (Pablo: «siempre debe ser cruzable»): el puente de una casilla `b` es la pieza `puente_runico` (Meshy «Ancient Runestone
## Bridge», el tramo largo con arco de la lámina de 4 piezas). No bloquea: la casilla `b` se pisa siempre (Lanzador3D.y_pies la pone a
## ALTO_AGUA + 0,12, y ahí se deja la cubierta del puente). El paso del puente va por el eje Z del modelo: se gira 90° cuando el
## agua sigue hacia el norte o el sur (el río corre de norte a sur y el puente lo cruza de este a oeste).
## CUBIERTA_PUENTE: alto de la cubierta, en fracción del largo del modelo (medido sobre la malla: 0,060 de 0,295).
const PUENTE_FIJO: String = "puente_runico"

const CUBIERTA_PUENTE: float = 0.203

func _poner_puente_fijo(c: Vector2i) -> void:
	var n: Node3D = _pieza(PUENTE_FIJO)
	if n == null:
		_poner("puente", c, ALTO_AGUA + 0.05, false, false, 90.0)      # sin el modelo nuevo: el puente de antes, también fijo
		return
	var largo: float = float(MEDIDA_ANCHO.get(PUENTE_FIJO, S))
	# 5/12: la casilla `b` vecina NO cuenta como agua aquí (`_es_agua` la incluye): con un puente de dos filas el de la primera veía «agua» al sur
	# (la otra `b`) y salía girado, con el paso a lo largo del río.
	var rio_ns: bool = (_es_agua(_letra(c + Vector2i(0, 1))) and _letra(c + Vector2i(0, 1)) != "b") \
		or (_es_agua(_letra(c + Vector2i(0, -1))) and _letra(c + Vector2i(0, -1)) != "b")
	# (Un puente de DOS casillas de ancho sigue saliendo como dos puentes con barandilla en medio: el modelo mide una casilla de ancho y, con uno
	# solo, la otra casilla `b` enseña el lecho seco. Solo lo tiene el Pantano; mejor mapas con puentes de una casilla de ancho.)
	n.name = "puente_%d_%d" % [c.x, c.y]
	n.position = _centro_celda(c, ALTO_AGUA + 0.12 - largo * CUBIERTA_PUENTE)
	n.rotation.y = deg_to_rad(90.0 if rio_ns else 0.0)
	_props.add_child(n)

## El tótem de rayo tiende el puente (nivel_base._on_interruptor).
func _enlazar_reactivos() -> void:
	var puente: Reactivo3D = null
	for r in _reactivos:
		if r.tipo == "puente":
			puente = r
	for r in _reactivos:
		if r.tipo == "totem" and r.elemento == "rayo" and puente != null:
			r.activado.connect(func(_t: String, _e: String) -> void: puente.tender())
	# 13/10 (Pablo): el tótem de rayo es el final del puzzle: al activarse la tinaja deja de echar agua (el totem ya queda activo
	# para siempre: `activo` es true y `spell_reacts` devuelve false, así que no vuelve a reaccionar).
	for r in _reactivos:
		if r.tipo == "totem" and r.elemento == "rayo":
			r.activado.connect(func(_t: String, _e: String) -> void: _parar_tinajas())

func _parar_tinajas() -> void:
	for r in _reactivos:
		if is_instance_valid(r) and r.tipo == "surtidor":     # 5/11: un reactivo ya liberado (roto, recogido) daba «previously freed»
			r.dejar_de_verter()

## Bloqueo / desbloqueo EN JUEGO de una casilla (tierra que se solidifica, hielo, puente, puerta…): siempre por aquí y no
## tocando `_bloqueadas` a mano. Por qué: con el nivel en .tscn la solidez la contesta la fuente de colisión del Lanzador
## (6.10) y esta se enteraría de los cambios solo a través de `bloquear_celda` / `liberar_celda`. El diccionario se sigue
## manteniendo porque la hierba, los NPC y el reparto de objetos lo leen.
func _bloquear(c: Vector2i) -> void:
	_bloqueadas[c] = true
	if Terreno3D.mundo_s == self:
		Lanzador3D.bloquear_celda(c)

func _liberar(c: Vector2i) -> void:
	_bloqueadas.erase(c)
	if Terreno3D.mundo_s == self:
		Lanzador3D.liberar_celda(c)

func _al_consumir(c: Vector2i) -> void:
	_liberar(c)

func _al_activar(tipo: String, _elemento: String) -> void:
	if tipo == "puente":
		for r in _reactivos:
			if is_instance_valid(r) and r.tipo == "puente":
				_liberar(r.celda)

## Lo que el fuego de un objeto hace a la hierba (combustible.gd contagia a TODO lo que arde a ≤ 110 px cada 0,8 s):
## prende la hierba fina o crecida de alrededor, y con viento solo la de su cono.
func _hierba_cerca(pos: Vector3, radio: float, viento: Vector3) -> void:
	var c0: Vector2i = _celda_de(pos)
	var r: int = ceili(radio / S)
	for y in range(c0.y - r, c0.y + r + 1):
		for x in range(c0.x - r, c0.x + r + 1):
			var q := Vector2i(x, y)
			if not _en_mapa(q) or not _es_hierba(q):
				continue
			var d: Vector3 = _centro_celda(q, pos.y) - pos
			d.y = 0.0
			if d.length() > radio:
				continue
			if viento != Vector3.ZERO and d.length() > 0.01 and d.normalized().dot(viento.normalized()) < 0.3:
				continue
			var f: int = int((_hf[q] as Dictionary)["fase"]) if _hf.has(q) else 0
			if f == 0 or f == Fase.CRECIDA:
				_poner_fase(q, Fase.PRENDIENDO)

## El objeto que arde más cercano al centro de una casilla de hierba, si el frente de contagio (en casillas) lo toca.
func _objeto_al_alcance(c: Vector2i, frente: float) -> Reactivo3D:
	var mejor: Reactivo3D = null
	var dm: float = frente
	var centro: Vector3 = _centro_celda(c, ALTO)
	for n in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_ARDE):
		var o: Reactivo3D = n as Reactivo3D
		if o == null or not (o.can_burn() or (o.enciende_por_hierba and not o.is_lit)):
			continue
		var d: Vector3 = o.global_position - centro
		d.y = 0.0
		var dc: float = d.length() / S
		if dc <= dm:
			dm = dc
			mejor = o
	return mejor

## Los tags de cada elemento (contrato on_spell_hit, diario 2026-10-06 00:50). El Lanzador3D usará los .tres del 2D.
const TAGS_ELEMENTO: Dictionary = {
	"fuego": ["fuego", "calor"], "agua": ["agua"], "tierra": ["tierra"], "viento": ["viento"],
	"rayo": ["rayo", "electrico"], "hielo": ["hielo", "frio"],
}

## Lo que hará el Lanzador3D (4.1) con CAPA_REACTIVO: avisa a los objetos reactivos de la casilla del impacto. Mientras
## el Lanzador no exista, F1–F6 pasan por aquí para poder probar los objetos.
func _golpear_objetos(elemento: String, punto: Vector3) -> void:
	if externo or not objetos_reactivos:    # con Lanzador3D (externo) los golpes llegan por on_spell_hit
		return
	var runa := RuneData.new()
	runa.display_name = elemento
	var tags: Array[String] = []
	for t in TAGS_ELEMENTO.get(elemento, []):
		tags.append(String(t))
	runa.tags = tags
	Lanzador3D.ultimo_impacto = punto
	for n in get_tree().get_nodes_in_group(Reactivo3D.GRUPO_REACTIVO):
		var o: Reactivo3D = n as Reactivo3D
		if o == null or not is_instance_valid(o) or o.collision_layer == 0:
			continue
		var d: Vector3 = o.global_position - punto
		d.y = 0.0
		if d.length() > S * 0.6:
			continue
		if o.spell_reacts(runa, _dir_hechizo):
			o.on_spell_hit(runa, _dir_hechizo)
	Lanzador3D.ultimo_impacto = Vector3.INF

## 13/12 (variantes sin original): ¿hay algo que dibujar para `id` en un lote? Lo de siempre es mirar la pieza ORIGINAL. Pero siete plantas
## que Pablo eligió del pack Pure Nature el 26/11 (margaritas, musgo_suelo, flor_heliconia, seta_pradera, setas amarillas) solo existen como
## variante: mirar su original las daba por ausentes, no se sembraban como adorno en ningún nivel y salía «sin pieza …». Para una pieza cuya
## lista de TablaVariantes no incluye la original ("") vale su primera variante (lo resuelve `_plantilla`); para las demás no cambia nada.
func _tiene_plantilla(id: String) -> bool:
	return not _plantilla(id).is_empty()

## Las mallas de una pieza ya medida (como la deja _pieza), con su transformación respecto a la base.
## 26/11: `ruta` = una variante de TablaVariantes (vegetación del pack); "" = la pieza original. Cada una tiene su plantilla.
func _plantilla(id: String, ruta: String = "") -> Array:
	var clave: String = id if ruta == "" else id + "|" + ruta
	if _plantillas.has(clave):
		return _plantillas[clave]
	var res: Array = []
	var n: Node3D = _a_paleta(Pieza3D.visual_variante(id, ruta), id) if ruta != "" else _pieza(id, false)
	if n == null and ruta == "":
		# 13/12: una pieza que solo existe como variante no tiene «original»: quien la pide sin variante recibe la primera, y no es un fallo.
		var variantes: Array = TablaVariantes.lista(id)
		if not variantes.is_empty() and not variantes.has(""):
			n = _a_paleta(Pieza3D.visual_variante(id, String(variantes[0])), id)
			if n != null:
				_avisos.erase("sin pieza " + id)
	if n != null:
		_mallas_de(n, Transform3D.IDENTITY, res)
		n.free()
	for parte in res:
		var malla: Mesh = parte[0] as Mesh
		if recortar_toldo and id == "puesto_mercado":
			malla = Ocluso3D.recortar_toldo(malla)
		if transparencia_jugador:
			malla = Ocluso3D.malla_con_hueco(malla)
			if parte[2] != null:
				parte[2] = Ocluso3D.convertir(parte[2] as Material)
			if estilo == "bosque" or estilo == "ruinas":
				ESTILO_COMUN.aplicar(parte[2] as Material, id, malla.resource_name, _carta_estilo())
				for i in range(malla.get_surface_count()):
					ESTILO_COMUN.aplicar(malla.surface_get_material(i), id, malla.resource_name, _carta_estilo())
			# W5 (2/11): además de los de VIENTO_DECORADO, helechos y hierba alta se mecen un poco, y todos ellos (arbustos incluidos) se apartan al pasar la jugadora (`Caminar3D`).
			var viva: bool = Caminar3D.es_pieza_viva(id)
			if viento_decorado > 0.0 and (VIENTO_DECORADO.has(id) or viva):
				var fuerza: float = float(VIENTO_DECORADO[id]) * viento_decorado if VIENTO_DECORADO.has(id) else Caminar3D.fuerza_viento_pieza() * viento_decorado
				for i in range(malla.get_surface_count()):
					Ocluso3D.poner_viento(malla.surface_get_material(i), fuerza, malla)
					if viva:
						Ocluso3D.poner_apartar(malla.surface_get_material(i), 1.0, malla)
				if parte[2] != null:
					Ocluso3D.poner_viento(parte[2] as Material, fuerza, malla)
					if viva:
						Ocluso3D.poner_apartar(parte[2] as Material, 1.0, malla)
		if _contacto_tex != null and transparencia_jugador and (id.begins_with("piedra_est_") or id in ["roca_musgosa", "roca_grande", "rocas_pequenas"]):
			var caja: AABB = malla.get_aabb()
			if parte[2] != null:
				_preparar_contacto_roca(parte[2] as Material, caja)
			else:
				for i in range(malla.get_surface_count()):
					_preparar_contacto_roca(malla.surface_get_material(i), caja)
		var copa_como: String = id if (VERDES_COPA.has(id) or verdes_copa_extra.has(id)) else TablaDecorado.copa_como(id)      # 26/11: los árboles del pack de la tabla, con el verde del que se les parece
		if _contacto_tex != null and transparencia_jugador and (VERDES_COPA.has(copa_como) or verdes_copa_extra.has(copa_como)):
			var objetivo: Color = verdes_copa_extra[copa_como] if verdes_copa_extra.has(copa_como) else VERDES_COPA[copa_como]
			if parte[2] != null:
				_preparar_paleta_copa(parte[2] as Material, objetivo)
			else:
				for i in range(malla.get_surface_count()):
					_preparar_paleta_copa(malla.surface_get_material(i), objetivo)
		if _contacto_tex != null and transparencia_jugador and id == "arco_ruina":
			var caja_ruina: AABB = malla.get_aabb()
			if parte[2] != null:
				_preparar_musgo_ruina(parte[2] as Material, caja_ruina)
			else:
				for i in range(malla.get_surface_count()):
					_preparar_musgo_ruina(malla.surface_get_material(i), caja_ruina)
		parte[0] = malla
	_plantillas[clave] = res
	return res

func _mallas_de(n: Node, acum: Transform3D, res: Array) -> void:
	var t: Transform3D = acum
	if n is Node3D:
		t = acum * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi: MeshInstance3D = n as MeshInstance3D
		var malla: Mesh = mi.mesh
		# Materiales puestos en el nodo (no en la malla): se copian a una malla propia para el MultiMesh.
		var con_nodo: bool = false
		for i in range(malla.get_surface_count()):
			if mi.get_surface_override_material(i) != null:
				con_nodo = true
		if con_nodo:
			var origen: String = Ocluso3D.origen_de(malla)
			malla = malla.duplicate() as Mesh
			malla.set_meta(&"malla_origen", origen)       # 22/12: la copia pierde la ruta, y con ella las cachés por malla no acertaban entre niveles
			for i in range(malla.get_surface_count()):
				var m: Material = mi.get_surface_override_material(i)
				if m != null:
					malla.surface_set_material(i, m)
		res.append([malla, t, mi.material_override])
	for h in n.get_children():
		_mallas_de(h, t, res)

## Un MultiMesh por pieza, malla y TROZO del mapa (BLOQUE_LOTE x BLOQUE_LOTE): centenares de nodos -> unas
## decenas de llamadas, y cada trozo con su caja para que Godot no dibuje (ni sombree) lo que queda fuera de cámara.
const BLOQUE_LOTE: float = S * 7.0

## Ajusta solo la altura visual de las copas que enmarcan el acceso.
## Se conserva el punto de apoyo y se aplica también al lote de sombras.
func _transformar_vista(id: String, mm: MultiMesh, indice: int, colocacion: Transform3D, local: Transform3D) -> void:
	var original: Transform3D = colocacion * local
	if indice == 0:
		mm.set_meta("modelo_bosque", id)   # 17/12: la pintura del bosque reconoce cada lote por su modelo (Godot renombra los nodos repetidos)
	var arcos: Array = _lotes.get("arco_ruina", [])
	if _contacto_tex == null or not VERDES_COPA.has(id) or arcos.is_empty():
		mm.set_instance_transform(indice, original)
		return
	var arco: Transform3D = arcos[0]
	var p: Vector3 = colocacion.origin - arco.origin
	if absf(p.x) > 5.0 or p.z < -0.5 or p.z > 6.0:
		mm.set_instance_transform(indice, original)
		return
	var altura: float = lerpf(0.60, 0.82, smoothstep(1.8, 5.4, absf(p.x)))
	var bajo := Transform3D(colocacion.basis.scaled(Vector3(1.0, altura, 1.0)), colocacion.origin) * local
	_arboles_vista.append({"malla": mm, "indice": indice, "original": original, "bajo": bajo})
	mm.set_instance_transform(indice, bajo if _vistas_abiertas else original)

func _alternar_vistas() -> void:
	_vistas_abiertas = not _vistas_abiertas
	for entrada in _arboles_vista:
		var mm: MultiMesh = entrada["malla"]
		mm.set_instance_transform(entrada["indice"], entrada["bajo" if _vistas_abiertas else "original"])

## 26/11: los ids de la capa de riqueza del suelo (matas, flores, ramas…) no proyectan sombra: son diminutos y cada lote con sombra cuesta una pasada más.
var _ids_sin_sombra: Dictionary = {}

func _construir_lotes() -> void:
	for id in _lotes:
		var trozos: Dictionary = {}
		for t in (_lotes[id] as Array):
			var o: Vector3 = (t as Transform3D).origin
			var k := Vector2i(floori(o.x / BLOQUE_LOTE), floori(o.z / BLOQUE_LOTE))
			# 26/11: cada trozo es zona + variante (TablaVariantes: vegetación del pack; "" = la original), siempre la misma para el mismo sitio
			var kv: Array = [k, TablaVariantes.elegir_en(String(id), o)]
			if not trozos.has(kv):
				trozos[kv] = []
			(trozos[kv] as Array).append(t)
		for kv in trozos:
			var copias: Array = trozos[kv]
			var k: Vector2i = kv[0]
			for parte in _plantilla(String(id), String(kv[1])):
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = parte[0] as Mesh
				mm.instance_count = copias.size()
				var local: Transform3D = parte[1]
				for i in range(copias.size()):
					_transformar_vista(String(id), mm, i, copias[i], local)
				var mi := MultiMeshInstance3D.new()
				mi.name = "lote_%s_%d_%d" % [String(id), k.x, k.y]
				mi.multimesh = mm
				if SIN_SOMBRA.has(String(id)) or _ids_sin_sombra.has(String(id)):
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if parte[2] != null:
					mi.material_override = parte[2] as Material
				_props.add_child(mi)
				ArbustoAgua.registrar(mi, String(id))
				_n_lotes += 1
				# Bloque 4 EoW: la sombra de árboles y pinos la proyecta una copia REDUCIDA (MallaReducida3D) que no se ve; el árbol de verdad ya no la
				# proyecta. Medido en el Bosque: la pasada de sombra dibujaba ≈ 3,8 M de triángulos de 4,35 M por fotograma.
				if sombra_reducida and (SOMBRA_REDUCIDA.has(String(id)) or TablaDecorado.copa_como(String(id)) != "") and mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					var reducida: Mesh = MallaReducida3D.reducir(mm.mesh, FRACCION_SOMBRA)
					if reducida != mm.mesh:
						var mms := MultiMesh.new()
						mms.transform_format = MultiMesh.TRANSFORM_3D
						mms.mesh = reducida
						mms.instance_count = mm.instance_count
						for i in range(mm.instance_count):
							_transformar_vista(String(id), mms, i, copias[i], local)
						var mis := MultiMeshInstance3D.new()
						mis.name = mi.name + "_sombra"
						mis.multimesh = mms
						mis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
						mis.material_override = mi.material_override
						_props.add_child(mis)
						mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_construir_setos()
	_construir_sombras()

## Un solo MultiMesh con la elipse de contacto de todas las piezas en pie (una llamada de dibujo).
func _construir_sombras() -> void:
	if _sombras.is_empty():
		return
	var mat: ShaderMaterial = SombraContacto3D.material(SOMBRA_ALFA, SOMBRA_DUREZA)     # 14.2 (e): el mismo material que usan las piezas de puzle
	var q: QuadMesh = SombraContacto3D.malla(mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = _sombras.size()
	for i in range(_sombras.size()):
		mm.set_instance_transform(i, _sombras[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "sombras_contacto"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_efectos.add_child(mi)

## Bloques empujables del nivel (los de `Jugabilidad3D.EMPUJABLES`, el Test 2 y los marcadores `empujable` del .tscn): BLOQUES REALES (`BloqueEmpujable3D`, 13/11, tarea 18), no cubos
## solo visuales. «tierra» = piedra (el material de piedra, el bloque de la Cueva) y «hielo» = hielo, en la misma casilla. Se empujan andando contra ellos y bloquean su casilla (el cubo
## visual ya la bloqueaba: `_bloqueadas`, así que ningún paso obligatorio queda tapado de más). Sin la versión visual (CODIGO_BLOQUE, grietas, tecla V) que había antes.
func _colocar_empujables() -> void:
	for e in _empuj_def:
		var c: Vector2i = e[1]
		var bq := BloqueEmpujable3D.new()
		bq.name = "empujable_%d_%d" % [c.x, c.y]
		bq.preparar(c, "hielo" if String(e[0]) == "hielo" else "piedra", self)
		_props.add_child(bq)
		_bloqueadas[c] = true      # como el cubo de antes: a estas alturas `Terreno3D.fuente` puede ser aún null (`preparar` no marcaría nada) y `_activar_solidez_por_nodos` traspasa de aquí a la fuente
		_bloques_reales.append(bq)


## --- Lo que pide cada letra del plano ---

## 7/12: la carta del estilo común según el estilo del nivel (bosque: la del piloto V7; ruinas: la del pack de ruinas).
func _carta_estilo() -> Dictionary:
	return ESTILO_COMUN.CARTA_RUINAS if estilo == "ruinas" else ESTILO_COMUN.CARTA_BOSQUE

func _celda_de(p: Vector3) -> Vector2i:
	return Vector2i(int(floorf(p.x / S)), int(floorf(p.z / S)))

## Hierba en el sentido del 2D (letras v/G): casilla de tipo hierba, sin objeto encima y que no sea agua.
func _es_hierba(c: Vector2i) -> bool:
	var l: String = _letra(c)
	if _germinadas.has(c):
		return not _es_agua(l) and not _bloqueadas.has(c)      # germinada en juego: es hierba aunque la letra no sea `v` (y entra en el autómata del fuego)
	if _solo_zona_v() and l != "v":
		return false
	return l != "#" and not _es_agua(l) and not _bloqueadas.has(c) and _tipo_suelo(c) == 0
