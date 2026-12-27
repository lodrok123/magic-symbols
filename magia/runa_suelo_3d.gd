class_name RunaSuelo3D
extends Node3D

## LA RUNA EN EL SUELO DEL CHAMÁN (28/10; Pablo: «un ROMBO, el gesto de la barrera, dentro de su sello circular; que se vea dibujarse siguiendo la punta del bastón»).
## Un sello circular y, dentro, el rombo, como líneas de luz verde (naturaleza): emisivas, aditivas y sin sombras. NACEN DE LA PUNTA REAL del bastón: `punta_mundo(p, baja)` (cada fotograma, con
## la posición de la punta ya con la pose del fotograma) añade un punto al trazo en curso mientras la punta toca el suelo, y la línea llega exactamente hasta ella, sin desfase. El chamán gira en el sitio
## con la punta fuera (ChamanRitual + AnimacionesChaman.yaw_en), así que el sello queda centrado en sus pies y mide lo que alcanza el bastón (`radio_trazo`, ~0,55 u).
## Al CLAVAR (`activar`) el sello crece hasta el tamaño del sello de efecto (`radio`) a la vez que sale la onda verde, y en T_FUNDE s el trazo a mano (con sus imperfecciones) se funde en la FORMA
## LIMPIA (círculo y rombo perfectos, orientados con el `p_yaw` de `crear`), con el mismo grosor fino (27/12/2026). `cancelar()`: se rompe y se apaga en rojo-gris. `progreso(u)` solo apunta qué fracción del ritual va (para `completa()`).
## Señales `activada`, `cancelada`, `onda_avanza(radio)` (cada fotograma de la onda: quien reparte escudos mira a los aliados dentro de ese radio).
## El nodo está en el centro del sello, sin giro: los puntos se guardan en coordenadas de mundo relativas a él.

signal activada
signal cancelada
signal onda_avanza(radio: float)

const Paleta := preload("res://presentacion/vfx/toy/natura_paleta.gd")
const Brotes := preload("res://presentacion/vfx/toy/natura_brotes_vfx.gd")
const VERDE: Color = Paleta.LINEA                ## 27/12/2026: verde vivo (antes tiraba a menta); el color vive en natura_paleta.gd
const ROJO_GRIS: Color = Color(0.7, 0.3, 0.28)
const ONDA_CASILLAS: float = 3.0               ## radio máximo de la onda (casillas)
const T_ONDA: float = 0.8                      ## s que tarda la onda en llegar a su radio máximo
const T_EXPANDE: float = 0.55                  ## s que tarda el dibujo en crecer hasta el sello grande
const T_FLASH: float = 0.18
const T_DESVANECE: float = 0.7                 ## s que tardan en apagarse las líneas, a partir de que acaban de crecer
const T_ROMPE: float = 0.7                     ## s de la cancelación
const ALTO_SUELO: float = 0.05                 ## u sobre el suelo
const ANCHO: float = 0.028                     ## u, grosor de la línea, al dibujar y ya ampliada: no se escala (27/12/2026)
const T_FUNDE: float = 0.15                    ## s que tarda el trazo a mano en fundirse en la forma limpia al activar (27/12/2026)
const PUNTOS_CIRCULO: int = 144                ## puntos del círculo limpio (27/12/2026)
const PUNTOS_LADO: int = 24                    ## puntos por lado del rombo limpio (27/12/2026)
const BRILLO: float = 1.8
const PASO_MIN: float = 0.012                  ## u: distancia mínima entre dos puntos del trazo

var radio: float = 2.3                         ## radio del sello grande (u)
var radio_trazo: float = 0.55                  ## radio del sello que dibuja la punta (u)
var color: Color = VERDE
var u_dibujado: float = 0.0                    ## fracción del ritual (0..1) que lleva
var estado: String = "dibujando"               ## dibujando · activa · cancelada
var radio_onda: float = 0.0
var t_estado: float = 0.0
var escala_dibujo: float = 1.0                 ## 1 al dibujar; sube hasta radio / radio_trazo al activar
var punta: Vector3 = Vector3.ZERO              ## la punta (mundo)
var punta_baja: bool = false
var trazos: Array = []                         ## [PackedVector3Array en coordenadas relativas al centro] (los trazos dibujados por la punta)
var _abierto: bool = false                     ## ¿se está dibujando un trazo (la punta toca)?
var yaw_sello: float = 0.0                     ## hacia dónde miran los vértices del rombo limpio (y a 90° de ellos)
var _origen: Vector3 = Vector3.ZERO            ## centro respecto al que se guardaron los `trazos` (al clavar, la runa se mueve)
var _ideal: Array = []                         ## la forma limpia a tamaño de trazo: [círculo, rombo], relativa al centro
var _mano: Array = []                          ## el trazo a mano al activar: [{desde, hasta}] para fundirlo en la forma limpia

var _malla: MeshInstance3D = null
var _mat: StandardMaterial3D = null
var _mat_trazo: ShaderMaterial = null        ## 27/12/2026: la línea a pincel (natura_trazo.gdshader)
var _tinta: MeshInstance3D = null              ## punto brillante y gotitas en la punta del trazo
var _onda: MeshInstance3D = null
var _onda_mat: StandardMaterial3D = null
var _luz: OmniLight3D = null
var _t: float = 0.0


## Crea la runa colgada de `en`, centrada en `centro` (mundo). `p_radio_trazo` = el radio del sello que dibuja la punta (u).
static func crear(en: Node, p_centro: Vector3, p_yaw: float = 0.0, p_radio: float = -1.0, p_radio_trazo: float = 0.55, p_color: Color = VERDE) -> RunaSuelo3D:
	var r := RunaSuelo3D.new()
	r.name = "RunaSuelo"
	en.add_child(r)
	r.radio_trazo = p_radio_trazo
	r.yaw_sello = p_yaw
	r.empezar(p_centro, p_radio if p_radio > 0.0 else Terreno3D.casilla, p_color)
	return r


func empezar(p_centro: Vector3, p_radio: float, p_color: Color) -> void:
	global_position = p_centro
	radio = p_radio
	color = p_color
	estado = "dibujando"
	u_dibujado = 0.0
	t_estado = 0.0
	escala_dibujo = 1.0
	trazos.clear()
	_ideal.clear()
	_mano.clear()
	_origen = p_centro
	_abierto = false
	_construir()


func _construir() -> void:
	if _malla != null:
		return
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.vertex_color_use_as_albedo = true
	_mat.vertex_color_is_srgb = true          # sin esto el verde se ve lavado, casi blanco
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_malla = MeshInstance3D.new()
	_malla.name = "Lineas"
	_mat_trazo = Paleta.material("trazo")
	_malla.material_override = _mat_trazo
	_malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_malla)
	var mt: StandardMaterial3D = _mat.duplicate() as StandardMaterial3D
	mt.render_priority = 2
	_tinta = MeshInstance3D.new()
	_tinta.name = "Punta"
	_tinta.material_override = mt
	_tinta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tinta.top_level = true
	add_child(_tinta)


## Apunta qué fracción (0..1) del ritual de trazo va.
func progreso(u: float) -> void:
	if estado == "dibujando":
		u_dibujado = clampf(u, 0.0, 1.0)


## La punta del bastón está ahora en `p` (mundo) y toca el suelo (`baja`) o va alzada: si toca, la línea se alarga hasta ella (empieza un trazo nuevo si venía alzada).
func punta_mundo(p: Vector3, baja: bool = true) -> void:
	punta = p
	punta_baja = baja
	if estado != "dibujando":
		return
	var rel: Vector3 = Vector3(p.x - global_position.x, 0.0, p.z - global_position.z)
	if not baja:
		_abierto = false
		return
	if not _abierto:
		trazos.append(PackedVector3Array([rel]))
		_abierto = true
		return
	var t: PackedVector3Array = trazos[trazos.size() - 1]
	if t[t.size() - 1].distance_to(rel) >= PASO_MIN:
		t.append(rel)
		trazos[trazos.size() - 1] = t


## ¿Está el dibujo completo (el ritual ha llegado al final del rombo)?
func completa() -> bool:
	return u_dibujado >= TrazosRitual.ROMBO_FIN - 0.0001


## Al clavar el bastón: destello, onda verde, el dibujo crece hasta el sello grande y se desvanece.
func activar() -> void:
	if estado != "dibujando":
		return
	estado = "activa"
	t_estado = 0.0
	radio_onda = 0.0
	u_dibujado = 1.0
	_abierto = false
	_quitar_tinta()
	_preparar_forma()
	_crear_onda()
	if HOJAS_AL_ACTIVAR and is_inside_tree():
		OndaHojas.crear(self, global_position, radio * HOJAS_RADIO)        # 27/12/2026 (lámina del chamán, viñeta 3)
	if BROTES_AL_ACTIVAR and is_inside_tree():
		Brotes.sello(get_parent(), global_position, radio)                # 27/12/2026: del borde brotan helechos y zarcillos (viven más que la runa)
	activada.emit()


## Interrumpida: el dibujo se rompe y se apaga. Con ROTURA_FRAGMENTOS (27/12/2026), el sello se parte en arcos y el rombo en cheurones que saltan hacia fuera girando y pasan de verde
## a gris; `punto_golpe` (mundo, opcional) pone un chispazo naranja en el sitio del golpe. Sin el interruptor, la rotura de antes (rojo-gris).
func cancelar(punto_golpe: Vector3 = Vector3.INF) -> void:
	if estado != "dibujando":
		return
	estado = "cancelada"
	t_estado = 0.0
	_quitar_tinta()
	if ROTURA_FRAGMENTOS:
		_partir()
		if punto_golpe != Vector3.INF:
			_chispazo(punto_golpe)
		if BROTES_AL_ACTIVAR and is_inside_tree() and not _frags.is_empty():
			Brotes.rotos(self, radio_trazo)                              # los brotes se parten y caen
	cancelada.emit()


## ---- 27/12/2026 · HOJAS AL ACTIVAR (OndaHojas) Y SELLO ROTO EN FRAGMENTOS (lámina del chamán, viñetas 3 y 5) ----
static var HOJAS_AL_ACTIVAR: bool = true        ## 27/12/2026: al clavar, hojas en órbita y anillos (OndaHojas) como hijo de la runa
static var BROTES_AL_ACTIVAR: bool = true       ## 27/12/2026: brotes en el borde al clavar y brotes partidos al romperse
static var ROTURA_FRAGMENTOS: bool = true       ## 27/12/2026: la cancelación parte el dibujo (false = la de antes, para comparar)
static var HOJAS_RADIO: float = 1.25            ## 27/12/2026: radio de la onda de hojas, en veces el radio del sello grande
const FRAG_ARCOS: int = 6                       ## arcos en que se parte el círculo (27/12/2026)
const FRAG_HUECO: float = 0.19                  ## parte de cada arco que se pierde (el hueco entre dos) (27/12/2026)
const FRAG_BRAZO: float = 0.40                  ## largo de cada brazo de un cheurón, en partes de la arista del rombo (27/12/2026)
const FRAG_SALTO: float = 0.22                  ## u que se separan hacia fuera (27/12/2026)
const FRAG_ESQUIRLAS: int = 7
const GRIS_ROTO: Color = Color(0.45, 0.47, 0.45)
const T_CHISPAZO: float = 0.4

var _frags: Array = []                          ## {pts (relativos a su centro), c, dir, giro, lejos, salto}
var _chispazo_mi: MeshInstance3D = null
var _chispazo_pos: Vector3 = Vector3.ZERO
var _chispazo_rayos: Array = []


func fragmentos() -> int:
	return _frags.size()


func _partir() -> void:
	_frags.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 27122026
	var lejos_max: float = 0.0
	for t in trazos:
		var pts: PackedVector3Array = _remuestrear(t, 0.025)
		if pts.size() < 8:
			continue
		for p in pts:
			lejos_max = maxf(lejos_max, Vector2(p.x, p.z).length())
		var esquinas: Array = _esquinas(pts)
		if esquinas.size() >= 3:
			# figura con esquinas: un cheurón en cada una y dos más pequeños a media arista, todos con la punta hacia fuera
			var n: int = pts.size() - 1                 # cerrada: el último punto repite el primero
			var arista: float = float(n) / float(esquinas.size())
			var brazo: int = maxi(int(arista * FRAG_BRAZO), 3)
			for e in esquinas:
				var trozo := PackedVector3Array()
				for q in range(-brazo, brazo + 1):
					trozo.append(pts[posmod(int(e) + q, n)])
				_anadir_frag(trozo, rng)
			for k in [0, 2]:
				var medio: Vector3 = pts[posmod(int(esquinas[k]) + int(arista * 0.5), n)]
				var fuera: Vector3 = Vector3(medio.x, 0.0, medio.z).normalized()
				var lado: Vector3 = Vector3(-fuera.z, 0.0, fuera.x)
				var trozo := PackedVector3Array()
				for q in range(-5, 6):
					var u: float = float(q) / 5.0
					trozo.append(medio + lado * u * 0.11 - fuera * absf(u) * 0.075)
				_anadir_frag(trozo, rng, 0.6)
		else:
			# círculo: arcos sueltos de puntas afiladas, con huecos entre ellos
			var tramo: float = float(pts.size() - 1) / float(FRAG_ARCOS)
			for k in FRAG_ARCOS:
				var desde: int = int((float(k) + FRAG_HUECO * 0.5) * tramo)
				var hasta: int = int((float(k) + 1.0 - FRAG_HUECO * 0.5) * tramo)
				if hasta - desde >= 2:
					_anadir_frag(pts.slice(desde, hasta + 1), rng)
	# esquirlas pequeñas alrededor
	for i in (FRAG_ESQUIRLAS if lejos_max > 0.0 else 0):
		var a: float = float(i) / float(FRAG_ESQUIRLAS) * TAU + rng.randf_range(-0.35, 0.35)
		var d := Vector3(cos(a), 0.0, sin(a))
		var eje := Vector3(cos(a + 1.1), 0.0, sin(a + 1.1)) * rng.randf_range(0.03, 0.055)
		var c: Vector3 = d * lejos_max * rng.randf_range(1.05, 1.22)
		var trozo := PackedVector3Array([c - eje, c - eje * 0.3, c + eje * 0.3, c + eje])
		_anadir_frag(trozo, rng, 1.0)


## Índices de las esquinas (> 50°) de un trazo; si está cerrado se mira dando la vuelta, así cuenta también la de salida.
static func _esquinas(pts: PackedVector3Array) -> Array:
	var r: Array = []
	var cerrado: bool = pts[0].distance_to(pts[pts.size() - 1]) < 0.08
	var n: int = pts.size() - 1 if cerrado else pts.size()
	var dobla := PackedFloat32Array()
	dobla.resize(n)
	for i in n:
		if not cerrado and (i < 5 or i >= n - 5):
			continue
		var a: Vector3 = pts[posmod(i, n)] - pts[posmod(i - 5, n)]
		var b: Vector3 = pts[posmod(i + 5, n)] - pts[posmod(i, n)]
		dobla[i] = a.angle_to(b)
	for i in n:
		if dobla[i] <= deg_to_rad(50.0):
			continue
		var pico := true
		for q in range(-7, 8):
			var j: int = posmod(i + q, n)
			if dobla[j] > dobla[i] or (dobla[j] == dobla[i] and j < i):
				pico = false
		if pico:
			r.append(i)
	return r


func _anadir_frag(trozo: PackedVector3Array, rng: RandomNumberGenerator, salto_k: float = 1.0) -> void:
	var c := Vector3.ZERO
	for p in trozo:
		c += p
	c /= float(trozo.size())
	for q in trozo.size():
		trozo[q] = trozo[q] - c
	var dir := Vector3(c.x, 0.0, c.z)
	dir = dir.normalized() if dir.length() > 0.01 else Vector3(1, 0, 0)
	_frags.append({"pts": trozo, "c": c, "dir": dir, "giro": rng.randf_range(0.05, 0.22) * (1.0 if rng.randf() < 0.5 else -1.0), "lejos": FRAG_SALTO * salto_k * rng.randf_range(0.75, 1.2), "salto": rng.randf_range(0.03, 0.14)})


static func _remuestrear(t: PackedVector3Array, paso: float) -> PackedVector3Array:
	var r := PackedVector3Array()
	if t.is_empty():
		return r
	r.append(t[0])
	for i in range(1, t.size()):
		var a: Vector3 = r[r.size() - 1]
		var d: float = a.distance_to(t[i])
		var n: int = int(d / paso)
		for k in n:
			r.append(a.lerp(t[i], float(k + 1) * paso / d))
	return r


func _dibujar_fragmentos(k: float) -> void:
	if _malla == null:
		return
	if _frags.is_empty():
		_malla.mesh = null
		return
	var alfa: float = 1.0 - smoothstep(0.55, 1.0, k)
	if alfa <= 0.0:
		_malla.mesh = null
		return
	var col: Color = color.lerp(GRIS_ROTO, smoothstep(0.55, 0.95, k))
	var sale: float = 1.0 - pow(1.0 - clampf(k * 2.2, 0.0, 1.0), 3.0)
	# cada trozo es un tramo del mismo trazo a pincel del sello: mismo grosor y mismo halo, solo que suelto
	var tramos: Array[Vector3] = []
	for f in _frags:
		var pts: PackedVector3Array = f["pts"]
		var bas := Basis(Vector3.UP, float(f["giro"]) * sale)
		var c: Vector3 = (f["c"] as Vector3) + (f["dir"] as Vector3) * float(f["lejos"]) * sale
		c.y = ALTO_SUELO + float(f["salto"]) * sin(PI * clampf(k * 2.2, 0.0, 1.0))
		for q in range(1, pts.size()):
			var a: Vector3 = c + bas * pts[q - 1]
			var b: Vector3 = c + bas * pts[q]
			if a.distance_to(b) >= 0.0001:
				tramos.append_array([a, b])
	_malla_de([[tramos, alfa]], col, ANCHO)

## Golpe en `p` (mundo): núcleo blanco-amarillo con resplandor naranja, rayos finos, chispas sueltas y la estela por donde vino.
func _chispazo(p: Vector3) -> void:
	_chispazo_pos = p
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	m.render_priority = 6
	_chispazo_mi = MeshInstance3D.new()
	_chispazo_mi.name = "Chispazo"
	_chispazo_mi.material_override = m
	_chispazo_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chispazo_mi.top_level = true
	add_child(_chispazo_mi)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5122
	_chispazo_rayos.clear()
	for i in 13:
		_chispazo_rayos.append([float(i) / 13.0 * TAU + rng.randf_range(-0.2, 0.2), rng.randf_range(0.6, 1.0) * (1.0 if i % 3 == 0 else 0.55), rng.randf_range(0.7, 1.5), rng.randf_range(-0.25, 0.25)])


func _dibujar_chispazo() -> void:
	if _chispazo_mi == null:
		return
	var u: float = t_estado / T_CHISPAZO
	if u >= 1.0:
		_chispazo_mi.queue_free()
		_chispazo_mi = null
		return
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var bc: Basis = cam.global_basis if cam != null else Basis.IDENTITY
	var x: Vector3 = bc.x
	var y: Vector3 = bc.y
	var apaga: float = 1.0 - smoothstep(0.5, 1.0, u)
	var crece: float = 0.65 + 0.35 * clampf(u * 4.0, 0.0, 1.0)
	_chispazo_mi.global_transform = Transform3D(Basis.IDENTITY, _chispazo_pos)
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	# resplandor y núcleo (discos que se apagan hacia el borde)
	for disco in [[0.25, Color(1.0, 0.30, 0.0, 0.60 * apaga)], [0.12, Color(1.0, 0.72, 0.15, 0.95 * apaga)], [0.062, Color(1.0, 0.98, 0.82, apaga)], [0.040, Color(1.0, 1.0, 0.90, apaga)]]:
		var col: Color = disco[1]
		var fuera := Color(col.r, col.g * 0.6, col.b * 0.5, 0.0)
		for i in 20:
			var a0: float = TAU * float(i) / 20.0
			var a1: float = TAU * float(i + 1) / 20.0
			im.surface_set_color(col)
			im.surface_add_vertex(Vector3.ZERO)
			im.surface_set_color(fuera)
			im.surface_add_vertex((x * cos(a0) + y * sin(a0)) * float(disco[0]) * crece)
			im.surface_add_vertex((x * cos(a1) + y * sin(a1)) * float(disco[0]) * crece)
	# rayos finos que salen del núcleo y chispas sueltas más allá
	for r in _chispazo_rayos:
		var a: float = r[0]
		var d: Vector3 = x * cos(a) + y * sin(a)
		var n: Vector3 = x * -sin(a) + y * cos(a)
		_aguja(im, Vector3.ZERO, d * float(r[1]) * 0.30 * crece, n * 0.016, Color(1.0, 0.85, 0.35, apaga), Color(1.0, 0.30, 0.0, 0.0))
		var d2: Vector3 = x * cos(a + float(r[3])) + y * sin(a + float(r[3]))
		var p0: Vector3 = d2 * float(r[2]) * (0.16 + 0.16 * u)
		_aguja(im, p0, p0 + d2 * 0.075 * (1.0 - u * 0.6), (x * -d2.dot(y) + y * d2.dot(x)) * 0.009, Color(1.0, 0.62, 0.08, apaga), Color(1.0, 0.95, 0.60, apaga))
	# la estela: viene de arriba y de un lado, hacia el punto, con la cabeza encendida
	var viene: Vector3 = (x * 0.85 + y * 0.35).normalized()
	var lado: Vector3 = (y * 0.85 - x * 0.35).normalized()
	_aguja(im, viene * 0.55, viene * 1.15, lado * 0.026, Color(1.0, 0.42, 0.02, apaga), Color(1.0, 0.15, 0.0, 0.0))
	_aguja(im, viene * 0.55, viene * 0.12, lado * 0.026, Color(1.0, 0.42, 0.02, apaga), Color(1.0, 0.30, 0.0, 0.25 * apaga))
	_aguja(im, viene * 0.55, viene * 0.72, lado * 0.012, Color(1.0, 0.95, 0.65, apaga), Color(1.0, 0.6, 0.1, 0.0))
	_aguja(im, viene * 0.55, viene * 0.40, lado * 0.012, Color(1.0, 0.95, 0.65, apaga), Color(1.0, 0.6, 0.1, 0.0))
	for i in 4:
		var p1: Vector3 = viene * (0.50 + 0.20 * i) + lado * (0.10 - 0.06 * i)
		_aguja(im, p1, p1 + viene * 0.09, lado * 0.007, Color(1.0, 0.70, 0.15, apaga), Color(1.0, 0.25, 0.0, 0.0))
	im.surface_end()
	_chispazo_mi.mesh = im


## Aguja: rombo de `a` a `b`, ancho en `a` (media anchura `medio`), con un color en cada punta.
func _aguja(im: ImmediateMesh, a: Vector3, b: Vector3, medio: Vector3, ca: Color, cb: Color) -> void:
	var atras: Vector3 = a - (b - a) * 0.08
	for tri in [[a + medio, b, a - medio], [a - medio, atras, a + medio]]:
		im.surface_set_color(ca)
		im.surface_add_vertex(tri[0])
		im.surface_set_color(cb if tri[1] == b else ca)
		im.surface_add_vertex(tri[1])
		im.surface_set_color(ca)
		im.surface_add_vertex(tri[2])


func _crear_onda() -> void:
	_onda_mat = StandardMaterial3D.new()
	_onda_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_onda_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_onda_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_onda_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_onda_mat.vertex_color_use_as_albedo = true
	_onda_mat.vertex_color_is_srgb = true
	_onda = MeshInstance3D.new()
	_onda.name = "Onda"
	_onda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_onda.material_override = _onda_mat
	add_child(_onda)
	_onda.position = Vector3(0, ALTO_SUELO * 1.5, 0)
	_luz = OmniLight3D.new()
	_luz.light_color = color
	_luz.light_energy = 3.0
	_luz.omni_range = radio * 1.5
	_luz.shadow_enabled = false
	_luz.position = Vector3(0, 0.5, 0)
	add_child(_luz)


func _process(delta: float) -> void:
	_t += delta
	t_estado += delta
	if estado == "dibujando":
		_dibujar(1.0, color, 1.0, ANCHO, 0.0)
		_dibujar_tinta()
	elif estado == "activa":
		var e: float = clampf(t_estado / T_EXPANDE, 0.0, 1.0)
		e = 1.0 - (1.0 - e) * (1.0 - e)                      # sale rápido y frena
		escala_dibujo = lerpf(1.0, radio / maxf(radio_trazo, 0.01), e)
		var k: float = clampf((t_estado - T_EXPANDE) / T_DESVANECE, 0.0, 1.0)
		_dibujar_activa(1.0 - k, escala_dibujo, smoothstep(0.0, 1.0, t_estado / T_FUNDE))
		radio_onda = lerpf(0.0, ONDA_CASILLAS * Terreno3D.casilla, clampf(t_estado / T_ONDA, 0.0, 1.0))
		_dibujar_onda()
		onda_avanza.emit(radio_onda)
		if _luz != null:
			_luz.light_energy = 1.6 * clampf(1.0 - t_estado / T_FLASH, 0.0, 1.0) + 0.4 * (1.0 - k)
		if t_estado >= T_EXPANDE + T_DESVANECE and t_estado >= T_ONDA + 0.4:
			queue_free()
	elif estado == "cancelada":
		var k2: float = clampf(t_estado / T_ROMPE, 0.0, 1.0)
		if ROTURA_FRAGMENTOS:
			_dibujar_fragmentos(k2)
			_dibujar_chispazo()
		else:
			_dibujar(1.0 - k2, ROJO_GRIS, 1.0, ANCHO, k2)
		if t_estado >= T_ROMPE:
			queue_free()


## ---- 27/12/2026 · LA FORMA LIMPIA: al activar, el sello que queda es un círculo y un rombo perfectos, no el trazo a mano ampliado ----

## Los dos trazos limpios (cerrados) a tamaño `radio_trazo`, relativos al centro de la runa: [círculo, rombo].
func forma_ideal() -> Array:
	var circulo := PackedVector3Array()
	for i in PUNTOS_CIRCULO + 1:
		var a: float = yaw_sello + TAU * float(i % PUNTOS_CIRCULO) / float(PUNTOS_CIRCULO)
		circulo.append(Vector3(sin(a), 0.0, cos(a)) * radio_trazo)
	var rombo := PackedVector3Array()
	var r: float = radio_trazo * TrazosRitual.RADIO_ROMBO
	for k in 4:
		var a0: float = yaw_sello + PI * 0.5 * float(k)
		var p0 := Vector3(sin(a0), 0.0, cos(a0)) * r
		var p1 := Vector3(sin(a0 + PI * 0.5), 0.0, cos(a0 + PI * 0.5)) * r
		for i in PUNTOS_LADO:
			rombo.append(p0.lerp(p1, float(i) / float(PUNTOS_LADO)))
	rombo.append(rombo[0])
	return [circulo, rombo]


func _preparar_forma() -> void:
	_ideal = forma_ideal()
	_mano.clear()
	# los puntos se guardaron respecto al centro de antes: se recolocan para que el trazo a mano no dé un tirón al moverse la runa
	var corre := Vector3(_origen.x - global_position.x, 0.0, _origen.z - global_position.z)
	for t in trazos:
		var desde: PackedVector3Array = _remuestrear(t, 0.02)
		var hasta := PackedVector3Array()
		for i in desde.size():
			desde[i] = desde[i] + corre
			hasta.append(_en_ideal(desde[i]))
		_mano.append({"desde": desde, "hasta": hasta})


## El punto de la forma limpia (a tamaño de trazo) más cercano a `p`.
func _en_ideal(p: Vector3) -> Vector3:
	var mejor: Vector3 = p.normalized() * radio_trazo if p.length() > 0.001 else Vector3(sin(yaw_sello), 0.0, cos(yaw_sello)) * radio_trazo
	var rombo: PackedVector3Array = _ideal[1]
	for k in 4:
		var q: Vector3 = Geometry3D.get_closest_point_to_segment(p, rombo[k * PUNTOS_LADO], rombo[(k + 1) * PUNTOS_LADO])
		if p.distance_squared_to(q) < p.distance_squared_to(mejor):
			mejor = q
	return mejor


## El sello activado: la forma limpia aparece mientras el trazo a mano se acerca a ella y se apaga (`funde` 0..1); ambos crecen `escala` veces. El grosor no cambia.
func _dibujar_activa(alfa: float, escala: float, funde: float) -> void:
	if _malla == null:
		return
	var capas: Array = []
	if funde > 0.0:
		var limpio: Array[Vector3] = []
		for t in _ideal:
			_tramos_de(t, escala, limpio)
		capas.append([limpio, alfa * funde])
	if funde < 1.0:
		var mano: Array[Vector3] = []
		for m in _mano:
			var desde: PackedVector3Array = m["desde"]
			var hasta: PackedVector3Array = m["hasta"]
			var t := PackedVector3Array()
			for i in desde.size():
				t.append(desde[i].lerp(hasta[i], funde))
			_tramos_de(t, escala, mano)
		capas.append([mano, alfa * (1.0 - funde)])
	_malla_de(capas, color, ANCHO)


func _tramos_de(t: PackedVector3Array, escala: float, tramos: Array[Vector3]) -> void:
	for i in range(1, t.size()):
		var a: Vector3 = _a_local(t[i - 1], escala, 0.0, 0, i - 1)
		var b: Vector3 = _a_local(t[i], escala, 0.0, 0, i)
		if a.distance_to(b) >= 0.0001:
			tramos.append_array([a, b])


## Reconstruye la malla con los trazos guardados, ampliados `escala` veces desde el centro, con `alfa`, grosor `ancho`; `rotura` > 0 los desplaza al azar (cancelación). La línea del trazo en
## curso llega hasta la punta real.
func _dibujar(alfa: float, col: Color, escala: float, ancho: float, rotura: float) -> void:
	if _malla == null:
		return
	# Primero los tramos y luego la malla: con el primer punto del trazo aún no hay ningún tramo, y una superficie sin vértices da
	# «No vertices were added, surface can't be created» en la consola (playtests del 3/11 y del 4/11).
	var tramos: Array[Vector3] = []
	for k in range(trazos.size()):
		var t: PackedVector3Array = trazos[k]
		var prev := Vector3.INF
		for i in range(t.size()):
			var p: Vector3 = _a_local(t[i], escala, rotura, k, i)
			if prev != Vector3.INF and prev.distance_to(p) >= 0.0001:
				tramos.append_array([prev, p])
			prev = p
		if k == trazos.size() - 1 and _abierto and estado == "dibujando" and prev != Vector3.INF:
			var tp: Vector3 = Vector3(punta.x - global_position.x, ALTO_SUELO, punta.z - global_position.z)
			if prev.distance_to(tp) >= 0.0001:
				tramos.append_array([prev, tp])
	_malla_de([[tramos, alfa]], col, ancho)


## La malla «Lineas» con una o varias capas [tramos (pares de puntos), alfa].
func _malla_de(capas: Array, col: Color, ancho: float) -> void:
	var hay: bool = false
	for c in capas:
		hay = hay or not (c[0] as Array).is_empty()
	if not hay:
		_malla.mesh = null
		return
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in capas:
		_pintar(im, c[0], float(c[1]), col, ancho)
	im.surface_end()
	_malla.mesh = im


func _pintar(im: ImmediateMesh, tramos: Array[Vector3], alfa: float, col: Color, ancho: float) -> void:
	var pulso: float = 0.92 + 0.08 * sin(_t * 9.0)
	var linea := Color(col.r, col.g, col.b, clampf(alfa * BRILLO * pulso, 0.0, 1.0))
	var w: float = ancho * 1.9                         # media anchura de la cinta: línea, pelo del pincel y halo (todo dentro)
	# los tramos seguidos forman una pincelada; el borde comparte el lado en las juntas (media de los dos tramos)
	var lados: Dictionary = {}
	var pinceladas: Array = []                         # [primer tramo, último + 1]
	for j in range(0, tramos.size(), 2):
		var n: Vector3 = Vector3.UP.cross((tramos[j + 1] - tramos[j]).normalized()).normalized()
		for q in [tramos[j], tramos[j + 1]]:
			var clave := Vector3i(q * 1000.0)
			lados[clave] = (lados.get(clave, Vector3.ZERO) as Vector3) + n
		if j == 0 or tramos[j].distance_to(tramos[j - 1]) > 0.004:
			pinceladas.append([j, j + 2])
		else:
			(pinceladas[pinceladas.size() - 1] as Array)[1] = j + 2
	for p in pinceladas:
		var desde: int = p[0]
		var hasta: int = p[1]
		var total: float = 0.0
		var centro := Vector3.ZERO
		for j in range(desde, hasta, 2):
			total += tramos[j].distance_to(tramos[j + 1])
			centro += tramos[j]
		centro /= float((hasta - desde) / 2)
		var cerrada: bool = tramos[desde].distance_to(tramos[hasta - 1]) < 0.02 and total > 0.3
		var r_min: float = INF
		var r_max: float = 0.0
		for j in range(desde, hasta, 2):
			var d: float = tramos[j].distance_to(centro)
			r_min = minf(r_min, d)
			r_max = maxf(r_max, d)
		var con_picos: bool = cerrada and r_max - r_min > r_max * 0.12      # el rombo: cada lado es su pincelada
		var s: float = 0.0
		for j in range(desde, hasta, 2):
			var a0: Vector3 = tramos[j]
			var b0: Vector3 = tramos[j + 1]
			var largo: float = a0.distance_to(b0)
			if largo < 0.0001:
				continue
			var na: Vector3 = (lados[Vector3i(a0 * 1000.0)] as Vector3).normalized()
			var nb: Vector3 = (lados[Vector3i(b0 * 1000.0)] as Vector3).normalized()
			var ka: float = _grosor(s, total, cerrada, con_picos)
			var kb: float = _grosor(s + largo, total, cerrada, con_picos)
			var v: Array = [[a0 + na * w, s, 1.0, ka], [b0 + nb * w, s + largo, 1.0, kb], [b0 - nb * w, s + largo, -1.0, kb], [a0 - na * w, s, -1.0, ka]]
			for i in [0, 1, 2, 0, 2, 3]:
				im.surface_set_color(linea)
				im.surface_set_uv(Vector2(float(v[i][1]), float(v[i][2])))
				im.surface_set_uv2(Vector2(float(v[i][3]), 0.0))
				im.surface_add_vertex(v[i][0])
			s += largo


## Grosor vivo de la pincelada a la distancia `s` de su principio (1 = el normal).
static func _grosor(s: float, total: float, cerrada: bool, con_picos: bool) -> float:
	var u: float = s / maxf(total, 0.001)
	if con_picos:
		return 0.52 + 0.68 * pow(absf(sin(PI * u * 4.0)), 0.55) + 0.12 * sin(TAU * u * 3.0 + 1.0)
	if cerrada:
		# un círculo de pincel: engorda y adelgaza, y la costura (entrada y salida) es la parte más fina
		var k: float = 0.95 + 0.27 * sin(TAU * u * 2.0 + 0.6) + 0.14 * sin(TAU * u * 5.0 + 2.0)
		return k * (0.50 + 0.50 * smoothstep(0.0, 0.09, minf(u, 1.0 - u)))
	# a mano, todavía abierta: nace afinada y la punta del trazo va algo más fina
	return (0.90 + 0.22 * sin(s * 11.0)) * (0.20 + 0.80 * smoothstep(0.0, 0.14, s)) * (0.55 + 0.45 * smoothstep(0.0, 0.10, total - s))


## Halo del mismo verde a los dos lados de un tramo, que se apaga hacia fuera.
func _halo_tramo(im: ImmediateMesh, a: Vector3, b: Vector3, ancho: float, c: Color) -> void:
	if a.distance_to(b) < 0.0001:
		return
	var n: Vector3 = Vector3.UP.cross((b - a).normalized()).normalized() * ancho * 0.5
	var nada := Color(c.r, c.g, c.b, 0.0)
	for lado in [n, -n]:
		for v in [[a, c], [a + lado, nada], [b + lado, nada], [a, c], [b + lado, nada], [b, c]]:
			im.surface_set_color(v[1])
			im.surface_add_vertex(v[0])


## La punta del trazo: un punto brillante donde toca el bastón y tres gotitas verdes que saltan de él.
func _dibujar_tinta() -> void:
	if _tinta == null:
		return
	if not punta_baja or trazos.is_empty():
		_tinta.mesh = null
		return
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var bc: Basis = cam.global_basis if cam != null else Basis.IDENTITY
	_tinta.global_transform = Transform3D(Basis.IDENTITY, Vector3(punta.x, global_position.y + ALTO_SUELO + 0.01, punta.z))
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_disco(im, bc, Vector3.ZERO, 0.11, Color(color.r, color.g, color.b, 0.65))
	_disco(im, bc, Vector3.ZERO, 0.045, Color(0.92, 1.0, 0.82, 1.0))
	for i in 3:
		var f: float = fposmod(_t * 1.7 + float(i) * 0.37, 1.0)
		var az: float = float(i) * 2.3 + floorf(_t * 1.7 + float(i) * 0.37) * 1.9
		var p := Vector3(cos(az) * 0.16 * f, 0.20 * sin(PI * f), sin(az) * 0.16 * f)
		var tam: float = 0.030 * (1.0 - 0.5 * f)
		_disco(im, bc, p, tam * 2.2, Color(color.r, color.g, color.b, 0.55 * (1.0 - f)))
		_disco(im, bc, p, tam, Color(0.70, 1.0, 0.55, 1.0 - f * f))
	im.surface_end()
	_tinta.mesh = im


func _disco(im: ImmediateMesh, bc: Basis, c: Vector3, r: float, col: Color) -> void:
	var fuera := Color(col.r, col.g, col.b, 0.0)
	for i in 14:
		var a0: float = TAU * float(i) / 14.0
		var a1: float = TAU * float(i + 1) / 14.0
		im.surface_set_color(col)
		im.surface_add_vertex(c)
		im.surface_set_color(fuera)
		im.surface_add_vertex(c + (bc.x * cos(a0) + bc.y * sin(a0)) * r)
		im.surface_add_vertex(c + (bc.x * cos(a1) + bc.y * sin(a1)) * r)


func _quitar_tinta() -> void:
	if _tinta != null:
		_tinta.mesh = null


func _a_local(q: Vector3, escala: float, rotura: float, k: int, i: int) -> Vector3:
	var p := Vector3(q.x * escala, ALTO_SUELO, q.z * escala)
	if rotura > 0.0:
		var h: float = sin(float(i) * 12.9898 + float(k) * 78.233) * 43758.5453
		h = h - floor(h)
		var h2: float = sin(float(i) * 39.346 + float(k) * 11.135) * 24634.634
		h2 = h2 - floor(h2)
		p += Vector3(h - 0.5, 0.0, h2 - 0.5) * escala * radio_trazo * 0.35 * rotura
	return p


func _cinta(im: ImmediateMesh, a: Vector3, b: Vector3, ancho: float, c: Color) -> void:
	if a == Vector3.INF or a.distance_to(b) < 0.0001:
		return
	var d: Vector3 = (b - a).normalized()
	var n: Vector3 = Vector3.UP.cross(d).normalized() * ancho * 0.5
	im.surface_set_color(c)
	im.surface_add_vertex(a - n)
	im.surface_add_vertex(a + n)
	im.surface_add_vertex(b + n)
	im.surface_add_vertex(a - n)
	im.surface_add_vertex(b + n)
	im.surface_add_vertex(b - n)


func _dibujar_onda() -> void:
	if _onda == null:
		return
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var fade: float = clampf(1.0 - radio_onda / (ONDA_CASILLAS * Terreno3D.casilla), 0.0, 1.0)
	var n: int = 96
	var c := Color(color.r, color.g, color.b, 0.45 * fade)
	for i in range(n):
		var d0 := Vector3(cos(TAU * float(i) / float(n)), 0, sin(TAU * float(i) / float(n)))
		var d1 := Vector3(cos(TAU * float(i + 1) / float(n)), 0, sin(TAU * float(i + 1) / float(n)))
		_halo_tramo(im, d0 * radio_onda, d1 * radio_onda, 0.11, c)
	im.surface_end()
	_onda.mesh = im
