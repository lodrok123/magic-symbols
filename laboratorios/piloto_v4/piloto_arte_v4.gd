extends "res://laboratorios/lab_camara_perspectiva_3d.gd"
## PILOTO DE ARTE V4 (5/12/2026): integración de piedra, suelo y sotobosque; luz de tarde selectiva.
## Conserva el trazado de PilotoArteV3.txt (30 × 30) y sus rutas jugables para comparar el acabado.
## Decisiones de Pablo en docs/DIARIO.md (5/12): luz libre con el agua igual, tarde dorada, mapa a mano, packs + piezas propias de Blender,
## santuario castreño, se compone para la cámara A4, belleza antes que rendimiento, jugable.
##
## Qué NO se toca: los archivos del agua, su shader, su lecho ni su simulación. El agua y su lecho pasan a una capa de render aparte que sigue
## alumbrando el sol de siempre, intacto; la tierra recibe un sol nuevo (ver `_luz_tarde`). El ambiente global (`amb_sombra`) no cambia.
##
## Teclas: Ctrl+F1 alterna el piloto y la base del laboratorio · Ctrl+1..7 visita los rincones · Ins / Supr cámara · Esc suelta el cursor.

const PN := "res://arte/pure_nature/juego/"
const SH := "res://arte/stylescape_hd/piezas/"
const LC := "res://arte/lostcave/piezas/"
const PZ := "res://arte/piezas/"
const V4 := "res://laboratorios/piloto_v4/"
const V4M := "res://arte/piloto_v4/"
const CAPA_AGUA: int = 2                    ## capa de render (bit 1) del agua, el lecho y las paredes del cauce
const PX_ZONAS: int = 8                     ## muestras por casilla de la textura de zonas del suelo

## Sendero principal (en casillas, con decimales) y ramales. El suelo, la hierba y el vestido lo respetan.
var RUTA: Array[Vector2] = [Vector2(8.5, 26.6), Vector2(9.2, 24.6), Vector2(10.6, 22.4), Vector2(11.0, 20.0), Vector2(12.0, 17.6),
	Vector2(12.5, 15.4), Vector2(12.5, 14.9), Vector2(12.5, 12.9), Vector2(13.3, 11.9), Vector2(14.6, 11.3), Vector2(15.0, 10.9), Vector2(15.0, 8.8), Vector2(15.0, 6.6)]
var RAMAL_CASTRO: Array[Vector2] = [Vector2(11.0, 20.0), Vector2(13.6, 19.6), Vector2(16.4, 19.2), Vector2(19.4, 19.4)]
var RAMAL_BRASERO: Array[Vector2] = [Vector2(10.6, 22.4), Vector2(13.4, 23.8), Vector2(16.4, 24.4), Vector2(18.3, 25.0)]
## Montículos jugables (hasta 1 u): x, z (casillas), radio (u), alto (u). Los pies suben por ellos.
var MONTICULOS: Array[Vector4] = [
	Vector4(5.3, 23.6, 5.2, 0.90), Vector4(14.2, 27.2, 4.6, 0.70), Vector4(6.0, 19.6, 3.6, 0.65), Vector4(16.6, 17.2, 4.4, 0.75),
	Vector4(23.6, 17.0, 4.8, 1.00), Vector4(26.4, 26.6, 5.0, 0.90), Vector4(21.6, 22.0, 3.4, 0.50), Vector4(3.6, 6.2, 4.6, 0.85),
	Vector4(24.0, 4.0, 5.2, 1.00), Vector4(6.4, 11.2, 3.2, 0.50), Vector4(22.0, 9.4, 3.4, 0.55), Vector4(9.0, 17.6, 2.6, 0.32)]
var VISTAS: Array = [[Vector2i(8, 26), 0.0], [Vector2i(11, 20), 10.0], [Vector2i(12, 16), 0.0], [Vector2i(15, 11), 0.0], [Vector2i(15, 7), 0.0],
	[Vector2i(20, 20), 20.0], [Vector2i(19, 26), 30.0]]

## --- Anclas de la composición (5/12, V8). Todo lo que antes eran coordenadas escritas dentro de las funciones: los valores de aquí son los del
## mapa PilotoArteV3 (pilotos V4 a V7, sin cambios). El piloto V8 los cambia en su `_init` para vestir otro mapa con el mismo guion.
var TZ0 := Vector2(9, 4)                 ## terraza: esquina noroeste (casillas)
var TZ1 := Vector2(21, 9)                ## terraza: esquina sureste (exclusiva)
var ALTAR := Vector2(15.0, 6.4)          ## centro del santuario
var ESC := Vector2(14, 9)                ## escalera: casilla noroeste de su bloque 2 × 2
var PUENTE := Vector3(12.5, 13.0, 15.0)  ## x del eje del puente, z de su extremo norte, z de su extremo sur
var CASA := Vector2(21.0, 19.7)          ## casa de castro
var BRASERO := Vector2(19.5, 25.5)       ## claro del brasero
var BANCO := Vector2(22.0, 26.4)         ## tronco caído que hace de banco
var COFRE := Vector2(5.6, 11.5)          ## el cofre a la vista (V7)
var PETROGLIFO_ENTRADA := Vector2(6.9, 26.2)
var MENHIR_CRUCE := Vector2(9.7, 19.6)
var ARBOLES_TERRAZA: Array[Vector2] = [Vector2(18.6, 5.0), Vector2(10.6, 6.6)]
var RIBERA_Z := Vector2(9.5, 18.5)       ## franja (filas) donde se siembra la ribera
var RIBERA_N := 1500
var ARBOLES_NOMBRE: Array = [
		[6.4, 24.6, 3, 13.5], [4.6, 22.0, 1, 11.0], [12.6, 27.6, 2, 10.5], [15.4, 25.6, 4, 9.5],
		[6.2, 19.4, 2, 12.0], [9.2, 17.4, 8, 7.5], [8.2, 21.4, 8, 6.5],
		[16.8, 17.0, 1, 14.0], [14.6, 19.6, 4, 9.0],
		[23.8, 16.8, 3, 13.0], [26.6, 18.6, 2, 10.5], [27.0, 26.4, 1, 12.5], [22.6, 26.6, 8, 7.0],
		[3.2, 6.4, 1, 13.5], [6.6, 5.2, 4, 10.0], [7.2, 9.6, 2, 11.5], [2.6, 12.0, 8, 7.5],
		[23.6, 4.2, 3, 14.5], [26.2, 2.6, 2, 11.0], [22.4, 8.6, 4, 10.5], [21.6, 5.6, 8, 7.0],
		[8.0, 2.4, 2, 12.5], [12.0, 1.8, 3, 14.0], [16.4, 2.0, 1, 15.0], [19.6, 2.6, 4, 12.0],
	]
var ROQUEDOS: Array = [
		[5.0, 24.6, 5, 1.7, true], [7.3, 23.9, 2, 0.9, false], [13.6, 26.6, 3, 1.3, true], [10.2, 19.0, 1, 0.7, false],
		[17.6, 18.2, 5, 2.1, true], [15.8, 16.2, 2, 1.1, true], [24.6, 17.8, 4, 1.6, true], [22.4, 15.6, 1, 1.0, false],
		[26.0, 22.0, 3, 1.2, true], [27.4, 25.0, 5, 1.9, true], [3.0, 16.8, 2, 1.0, false], [8.6, 16.4, 4, 0.8, false],
		[4.4, 7.4, 5, 2.0, true], [2.6, 4.4, 3, 1.3, true], [7.6, 11.0, 1, 0.9, false], [23.0, 5.4, 5, 2.2, true],
		[25.4, 9.6, 2, 1.1, true], [21.4, 10.4, 4, 0.8, false], [18.8, 10.6, 3, 0.9, false],
	]
var MADERA_CAIDA: Array = [[7.4, 20.8, 2.6, 0.5], [18.6, 22.6, 3.0, 2.1], [4.4, 10.4, 2.4, 1.0], [24.6, 7.0, 2.8, 2.6]]
var DERIVA: Array = [[8.6, 16.0, 0.5, 0], [17.6, 15.3, 2.3, 1], [22.6, 14.3, 1.1, 0], [5.6, 12.3, 2.9, 1], [20.4, 10.9, 0.3, 0], [26.4, 13.4, 1.9, 1]]
var BOLOS: Array = [[8.4, 15.6, 3, 0.9], [2.4, 16.6, 5, 1.3], [19.6, 14.9, 2, 0.8], [23.9, 13.9, 4, 1.1], [18.4, 11.2, 1, 0.7], [27.2, 13.2, 3, 0.9], [9.6, 12.2, 2, 0.6]]

## Luz de la tarde: sol bajo desde el oeste-suroeste. Con la cámara mirando al norte ilumina de lado y un poco de frente: las caras que ve
## la cámara quedan con luz y las sombras caen largas hacia el este. (A contraluz, desde el noroeste, todo lo que mira a cámara salía negro.)
const SOL_GIRO: Vector3 = Vector3(-31.0, -68.0, 0.0)
const SOL_COLOR: Color = Color(1.0, 0.89, 0.76)
const SOL_ENERGIA: float = 1.50
const COLOR_SOL_MAT: Vector3 = Vector3(1.0, 0.86, 0.68)
const COLOR_CIELO_MAT: Vector3 = Vector3(0.52, 0.68, 0.88)
const COLOR_BRUMA: Vector3 = Vector3(0.90, 0.68, 0.42)
const SOMBRA_SUELO: Vector3 = Vector3(0.23, 0.31, 0.43)

var piloto_activo := true
var _v4: Node3D                                  ## todo el vestido del piloto
var _rng := RandomNumberGenerator.new()
var _escenas: Dictionary = {}
var _materiales: Dictionary = {}
var _tex_ruido: ImageTexture
var _ocultos: Array[Node3D] = []
var _hierba_base: Hierba3D
var _hierba_v4: Hierba3D
var _suelo_base: Dictionary = {}
var _shader_base: Shader
var _shader_v4: Shader
var _luz_base: Dictionary = {}
var _sol_tarde: DirectionalLight3D               ## el sol del piloto (la tierra); `_sol`, el de siempre, se queda para el agua
var _arboles: Array[Vector3] = []                ## x, z, radio de copa (u)
var _rocas: Array[Vector3] = []                  ## x, z, radio del pie (u)
var _cuerpos: Node3D
var _bloqueos: Dictionary = {}
var _realces_base: Dictionary = {}
var _rotulo_v4: Label
var _rev_solidez := 0
var _tramos: Array = []                          ## [a, b, ancho] en unidades de mundo
var _mat_cajas: Dictionary = {}
var _sin_sombra := false                         ## mientras vale true, lo que se coloca no proyecta sombra (el fondo lejano)
var _realces_extra: Array[Vector4] = []        ## piedras bajas que se pisan (x, z de mundo, radio, alto): el altar y el petroglifo de la entrada
var _atm: Node3D                                 ## rayos, motas y luciérnagas
var _motas: GPUParticles3D
var _materiales_escalera: Array = []          ## [malla, superficie, material de antes, material del piloto]
var _losas_colocadas: Array[Vector3] = []      ## x, z, radio: evita losas superpuestas incluso entre grupos


func _ready() -> void:
	super._ready()
	_rng.seed = 512203
	_v4 = Node3D.new()
	_v4.name = "VestidoV4"
	add_child(_v4)
	_cuerpos = Node3D.new()
	_cuerpos.name = "CuerposV4"
	add_child(_cuerpos)
	_tex_ruido = _textura_ruido(256)
	_preparar_tramos()
	_guardar_base()
	_relieve()
	_componer()
	_agrupar()
	_suelo_v4()
	_v4_hierba()
	_luz_tarde()
	_atmosfera()
	_rotulo()
	poner_piloto(true)
	call_deferred("_refrescar_solidez", _rev_solidez)
	print("V4: %d árboles, %d rocas, %d cuerpos sólidos" % [_arboles.size(), _rocas.size(), _cuerpos.get_child_count()])


# ---------------------------------------------------------------------------------------------------------------------
#  Base del laboratorio: qué se guarda y qué se oculta
# ---------------------------------------------------------------------------------------------------------------------

func _guardar_base() -> void:
	_hierba_base = _hierba
	_realces_base = Terreno3D.realces.duplicate(true)
	_shader_base = _mat_suelo.shader
	for n in _props.get_children():
		if n is MultiMeshInstance3D:
			var nombre := String(n.name)
			for id in ["pino", "arbol", "sauce", "arbusto", "helecho", "flor", "margarita", "ramas", "raices", "roca", "piedra", "laja", "seta", "hoja", "musgo", "pn_", "shd_", "tocon", "mata", "tronco"]:
				if nombre.begins_with("lote_" + id):
					_ocultos.append(n)
					break
	var borde := get_node_or_null("ArteBordeBosque")
	if borde is Node3D:
		_ocultos.append(borde)
	var escalera := get_node_or_null("EscalerasLab")
	if escalera != null:
		for n in escalera.get_children():
			if n is MeshInstance3D and (n as MeshInstance3D).mesh is BoxMesh:
				_mat_cajas[n] = (n as MeshInstance3D).material_override
			elif n is BordePiedras3D or (n is Node3D and not n is MeshInstance3D and not String(n.name).begins_with("lost_stair") and n.get_child_count() > 0):
				_ocultos.append(n)


func _letra_suelo(c: Vector2i) -> bool:
	return _en_mapa(c) and ".,SAWTz".contains(_letra(c))


# ---------------------------------------------------------------------------------------------------------------------
#  Sendero y medidas
# ---------------------------------------------------------------------------------------------------------------------

func _preparar_tramos() -> void:
	for dato in [[RUTA, 1.0], [RAMAL_CASTRO, 0.62], [RAMAL_BRASERO, 0.55]]:
		var ruta: Array[Vector2] = dato[0]
		for i in ruta.size() - 1:
			_tramos.append([ruta[i] * S, ruta[i + 1] * S, float(dato[1])])


## Distancia (u) al sendero más cercano, dividida por su ancho relativo: el principal manda más.
func _dist_senda(p: Vector2, solo_principal: bool = false) -> float:
	var d := 10000.0
	for t in _tramos:
		if solo_principal and float(t[2]) < 0.99:
			continue
		var a: Vector2 = t[0]
		var ab: Vector2 = (t[1] as Vector2) - a
		var q := a + ab * clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		d = minf(d, p.distance_to(q) / float(t[2]))
	return d


func _alto_relieve(p: Vector2) -> float:
	var altura := 0.0
	for m in MONTICULOS:
		var d := p.distance_to(Vector2(m.x, m.y) * S)
		var k := clampf((m.z - d) / (m.z * Terreno3D.REALCE_BORDE), 0.0, 1.0)
		altura = maxf(altura, m.w * k * k * (3.0 - 2.0 * k))
	return altura


## Altura del suelo en un punto del mundo (terraza incluida) con el relieve del piloto.
func _y_suelo(p: Vector2) -> float:
	var c := Vector2i(floori(p.x / S), floori(p.y / S))
	var n: int = Terreno3D.altura_en(c) if _en_mapa(c) else 0
	if n > 0:
		return ALTO + float(n) * Terreno3D.ALTO_NIVEL
	return ALTO + _alto_relieve(p)


## ¿Se puede vestir aquí? Suelo llano de abajo, lejos del sendero, del agua, del puente y de la escalera.
func _libre(p: Vector2, margen: float = 1.3) -> bool:
	var c := Vector2i(floori(p.x / S), floori(p.y / S))
	if not _en_mapa(c) or not ".,".contains(_letra(c)) or Terreno3D.altura_en(c) != 0:
		return false
	if _dist_senda(p) < margen or _casillas_escalera().has(c):
		return false
	# Accesos al puente y pie de la escalera.
	if p.x > (PUENTE.x - 1.3) * S and p.x < (PUENTE.x + 1.4) * S and p.y > (PUENTE.y - 1.8) * S and p.y < (PUENTE.z + 1.4) * S:
		return false
	if p.x > (ESC.x - 0.6) * S and p.x < (ESC.x + 2.6) * S and p.y > (ESC.y + 1.4) * S and p.y < (ESC.y + 3.2) * S:
		return false
	return true


func _dist_agua(p: Vector2) -> float:
	var c := Vector2i(floori(p.x / S), floori(p.y / S))
	var d := 10000.0
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var v := c + Vector2i(dx, dy)
			if _en_mapa(v) and "~b".contains(_letra(v)):
				var q := Vector2(clampf(p.x, v.x * S, (v.x + 1) * S), clampf(p.y, v.y * S, (v.y + 1) * S))
				d = minf(d, p.distance_to(q))
	return d


# ---------------------------------------------------------------------------------------------------------------------
#  Relieve: montículos jugables
# ---------------------------------------------------------------------------------------------------------------------

func _registrar_monticulos(activos: bool) -> void:
	Terreno3D.realces = _realces_base.duplicate(true)
	if not activos:
		return
	for m in MONTICULOS:
		var p := Vector2(m.x, m.y) * S
		var r := Vector4(p.x, p.y, m.z, m.w)
		var centro := Vector2i(floori(m.x), floori(m.y))
		var alcance := ceili(m.z / S) + 1
		for dz in range(-alcance, alcance + 1):
			for dx in range(-alcance, alcance + 1):
				var c := centro + Vector2i(dx, dz)
				if not Terreno3D.realces.has(c):
					Terreno3D.realces[c] = []
				(Terreno3D.realces[c] as Array).append(r)
	for r in _realces_extra:
		var centro := Vector2i(floori(r.x / S), floori(r.y / S))
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var c := centro + Vector2i(dx, dz)
				if not Terreno3D.realces.has(c):
					Terreno3D.realces[c] = []
				(Terreno3D.realces[c] as Array).append(r)


## Una sola malla con todo el relieve (rejilla de 0,23 u), con el material del suelo: solo se emite donde hay altura.
func _relieve() -> void:
	var paso := S / 10.0
	var n := _lado * 10
	var alturas := PackedFloat32Array()
	alturas.resize((n + 1) * (n + 1))
	for iz in n + 1:
		for ix in n + 1:
			alturas[iz * (n + 1) + ix] = _alto_relieve(Vector2(ix * paso, iz * paso))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normal := func(ix: int, iz: int) -> Vector3:
		var x0 := alturas[iz * (n + 1) + maxi(ix - 1, 0)]
		var x1 := alturas[iz * (n + 1) + mini(ix + 1, n)]
		var z0 := alturas[maxi(iz - 1, 0) * (n + 1) + ix]
		var z1 := alturas[mini(iz + 1, n) * (n + 1) + ix]
		return Vector3(x0 - x1, 2.0 * paso, z0 - z1).normalized()
	for iz in n:
		for ix in n:
			var h00 := alturas[iz * (n + 1) + ix]
			var h10 := alturas[iz * (n + 1) + ix + 1]
			var h01 := alturas[(iz + 1) * (n + 1) + ix]
			var h11 := alturas[(iz + 1) * (n + 1) + ix + 1]
			if maxf(maxf(h00, h10), maxf(h01, h11)) < 0.0015:
				continue
			# Sentido horario visto desde arriba (cara hacia +Y en Godot).
			for v in [[ix, iz, h00], [ix + 1, iz, h10], [ix, iz + 1, h01], [ix + 1, iz, h10], [ix + 1, iz + 1, h11], [ix, iz + 1, h01]]:
				st.set_normal(normal.call(v[0], v[1]))
				st.set_uv(Vector2(v[0], v[1]) * paso / S)
				st.set_color(Color.WHITE)
				st.add_vertex(Vector3(v[0] * paso, ALTO + float(v[2]) + 0.006, v[1] * paso))
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = "RelieveV4"
	mi.mesh = st.commit()
	mi.material_override = _mat_suelo
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_v4.add_child(mi)


# ---------------------------------------------------------------------------------------------------------------------
#  Composición
# ---------------------------------------------------------------------------------------------------------------------

func _componer() -> void:
	_bosque()
	_terraza()
	_santuario()
	_casa_castro()
	_puente_y_escalera()
	_hitos_del_camino()
	_ribera()
	_claro_del_brasero()
	_sotobosque()
	_praderas()
	_fondo()


func _arbol(q: Vector2, variante: int, alto: float, solido: bool = true) -> void:
	var p := q * S
	# Robles y olmos del pack: pies compactos y copas más continuas que los bigtree de raíces colgantes.
	var ruta := PN + String(["pn_meadows_oak5.tscn", "pn_meadows_oak3.tscn", "pn_meadows_elm3.tscn", "pn_meadows_oak4.tscn"][clampi(variante, 1, 4) - 1])
	if variante == 5:
		ruta = PN + "pn_meadows_oak5.tscn"
	elif variante == 6:
		ruta = PN + "pn_meadows_oak3.tscn"
	elif variante == 7:
		ruta = PN + "pn_meadows_elm3.tscn"
	elif variante == 8:
		ruta = PN + "pn_meadows_birch5.tscn"
	var y := _y_suelo(p)
	var n := _v4_pieza(ruta, Vector3(p.x, y, p.y), alto, "arbol")
	if n == null:
		return
	n.position.y -= alto * (0.16 if variante != 8 else 0.045)
	_arboles.append(Vector3(p.x, p.y, alto * 0.42))
	var c := Vector2i(floori(q.x), floori(q.y))
	if solido and _en_mapa(c) and _letra(c) != "#":
		_tronco_solido(Vector3(p.x, y, p.y), alto * (0.032 if variante != 8 else 0.022))


func _bosque() -> void:
	# 1 · Masa del perímetro: cada casilla de pared lleva árbol, con fustes y alturas alternados.
	for y in range(_lado):
		for x in range(_lado):
			var c := Vector2i(x, y)
			if _letra(c) != "#":
				continue
			var borde := x == 0 or y == 0 or x == _lado - 1 or y == _lado - 1
			var q := Vector2(x + 0.5 + _rng.randf_range(-0.22, 0.22), y + 0.5 + _rng.randf_range(-0.22, 0.22))
			if borde and y == _lado - 1:
				# El borde sur no lleva árboles: ahí vuela la cámara. Matorral, helechos y algún bolo; la línea de árboles va más afuera (`_fondo`).
				var p := q * S
				_v4_pieza(PN + "pn_fantasyforest_bush%d.tscn" % _rng.randi_range(1, 3), Vector3(p.x, ALTO - 0.05, p.y), _rng.randf_range(1.3, 2.1), "arbusto")
				_v4_pieza(PN + "pn_fantasyforest_largefern%d.tscn" % _rng.randi_range(2, 3), Vector3(p.x + 0.8, ALTO - 0.03, p.y - 0.5), _rng.randf_range(0.6, 0.95), "helecho")
				if x % 3 == 0:
					_v4_pieza(PN + "pn_fantasyforest_mossyrock_%d.tscn" % _rng.randi_range(1, 5), Vector3(p.x - 0.6, ALTO - 0.25, p.y + 0.2), _rng.randf_range(0.9, 1.6), "roca")
			elif borde:
				# El norte, alto y denso (es el fondo); los lados, alternados.
				var alto := _rng.randf_range(9.0, 12.5)
				if (x + y) % 2 == 0 or y == 0:
					_arbol(q, [1, 2, 3, 4, 5, 6, 7][_rng.randi() % 7], alto, false)
			else:
				_arbol(q, [1, 2, 3, 4, 2, 4][_rng.randi() % 6], _rng.randf_range(9.5, 13.0), false)
	# 2 · Árboles con nombre: enmarcan los rincones y dan escala. [x, z, variante, alto]
	for d in ARBOLES_NOMBRE:
		_arbol(Vector2(d[0], d[1]), d[2], d[3])


func _sotobosque() -> void:
	# Roquedos con nombre. [x, z, variante, alto, sólido]
	for d in ROQUEDOS:
		_roca(Vector2(d[0], d[1]), d[2], d[3], d[4])
	# Corros de sotobosque al pie de cada árbol interior y de cada roquedo.
	for a in _arboles:
		var p := Vector2(a.x, a.y)
		var hacia := (Vector2(_lado, _lado) * 0.5 * S - p).normalized()
		_corro(p + hacia * 1.5, _rng.randf_range(0.9, 1.3))
		_pie_de_arbol(p)
	for r in _rocas:
		_corro(Vector2(r.x, r.y) + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(0.4, 1.2)) * (r.z + 0.4), _rng.randf_range(0.8, 1.1))
	# Madera caída.
	for d in MADERA_CAIDA:
		var p := Vector2(d[0], d[1]) * S
		if _libre(p, 1.2):
			var n := _v4_pieza(SH + "shd_fallenlog_0%d.tscn" % _rng.randi_range(1, 3), Vector3(p.x, _y_suelo(p) - 0.10, p.y), d[2], "madera", true)
			if n != null:
				n.rotation.y = d[3]
			_v4_pieza(PN + "pn_fantasyforest_mushroomsstack_7.tscn", Vector3(p.x + 0.5, _y_suelo(p) + 0.05, p.y + 0.2), 0.34, "seta")


func _roca(q: Vector2, variante: int, alto: float, solida: bool) -> void:
	var p := q * S
	var y := _y_suelo(p)
	var n := _v4_pieza(PN + "pn_fantasyforest_mossyrock_%d.tscn" % variante, Vector3(p.x, y - alto * 0.16, p.y), alto, "roca")
	if n == null:
		return
	var caja := _caja(n, Transform3D.IDENTITY)
	var radio := minf(maxf(caja.size.x, caja.size.z) * 0.40, alto * 1.25)
	_rocas.append(Vector3(p.x, p.y, radio))
	if solida:
		_cilindro_solido(Vector3(p.x, y, p.y), radio * 0.8, alto)
	# Cantos menores alrededor: la roca grande nunca está sola.
	for i in _rng.randi_range(2, 4):
		var a := _rng.randf() * TAU
		var pp := p + Vector2(cos(a), sin(a)) * (radio + _rng.randf_range(0.2, 0.9))
		if _libre(pp, 0.9):
			_v4_pieza(PN + "pn_fantasyforest_mossyrock_%d.tscn" % _rng.randi_range(1, 4), Vector3(pp.x, _y_suelo(pp) - 0.10, pp.y), _rng.randf_range(0.22, 0.45), "roca")


func _pie_de_arbol(p: Vector2) -> void:
	var c := Vector2i(floori(p.x / S), floori(p.y / S))
	if not _en_mapa(c) or c.x < 1 or c.y < 1 or c.x > _lado - 2 or c.y > _lado - 2:
		return
	var y := _y_suelo(p)
	# Hojarasca pequeña y descentrada, sobre el humus del suelo; no un anillo alrededor de cada tronco.
	if _rng.randf() < 0.45:
		var q := p + Vector2(_rng.randf_range(-0.65, 0.65), _rng.randf_range(-0.55, 0.55))
		_v4_pieza(PN + "pn_fantasyforest_deadleaves2.tscn", Vector3(q.x, _y_suelo(q) + 0.008, q.y), _rng.randf_range(0.55, 1.0), "hojas", true)
	if _rng.randf() < 0.60:
		_modelo("raices_%s" % "abc"[_rng.randi() % 3], Vector3(p.x, y - 0.10, p.y), _rng.randf() * TAU, _rng.randf_range(0.7, 1.05), "raiz")


## Un corro: una mata grande, helechos en dos tamaños, hierba alta y alguna flor. Nunca una pieza sola.
func _corro(p: Vector2, escala: float) -> void:
	if not _libre(p, 1.25):
		return
	var y := _y_suelo(p)
	if _rng.randf() < 0.7:
		_v4_pieza(PN + "pn_fantasyforest_bush%d.tscn" % _rng.randi_range(1, 3), Vector3(p.x, y - 0.05, p.y), _rng.randf_range(0.7, 1.15) * escala, "arbusto")
	for i in 3:
		var a := _rng.randf() * TAU
		var pp := p + Vector2(cos(a), sin(a)) * sqrt(_rng.randf()) * 1.5 * escala
		if _libre(pp, 1.2):
			_v4_pieza(PN + "pn_fantasyforest_largefern%d.tscn" % (2 if i % 2 == 0 else 3), Vector3(pp.x, _y_suelo(pp) - 0.025, pp.y), _rng.randf_range(0.40, 0.70) * escala, "helecho")
	for i in 4:
		var pp := p + Vector2(_rng.randf_range(-1.9, 1.9), _rng.randf_range(-1.9, 1.9)) * escala
		if _libre(pp, 1.1):
			_v4_pieza(PN + "pn_fantasyforest_grass%d.tscn" % (2 if i % 2 == 0 else 3), Vector3(pp.x, _y_suelo(pp) - 0.02, pp.y), _rng.randf_range(0.22, 0.40) * escala, "hierba")
	if _rng.randf() < 0.55:
		var flor: String = [SH + "shd_flower_white_04.tscn", SH + "shd_flower_pink_03.tscn", SH + "shd_flower_white_02.tscn"][_rng.randi() % 3]
		for i in 4:
			var pp := p + Vector2(_rng.randf_range(-1.3, 1.3), _rng.randf_range(-1.3, 1.3)) * escala
			if _libre(pp, 1.3):
				_v4_pieza(flor, Vector3(pp.x, _y_suelo(pp) - 0.01, pp.y), _rng.randf_range(0.22, 0.32), "flor")


## Pieza propia (arte/piloto_v4/*.glb) con su origen en `p`, girada y escalada tal cual (sin anclar por la caja).
func _modelo(nombre: String, p: Vector3, giro: float, escala: float = 1.0, tipo: String = "castro") -> Node3D:
	if nombre.begins_with("losa_"):
		var radio := (0.62 if nombre.ends_with("c") else 0.50) * escala
		for otra in _losas_colocadas:
			if Vector2(p.x, p.z).distance_to(Vector2(otra.x, otra.y)) < radio + otra.z + 0.10:
				return null
		_losas_colocadas.append(Vector3(p.x, p.z, radio))
	var ruta := V4M + nombre + ".glb"
	if not _escenas.has(ruta):
		_escenas[ruta] = load(ruta) if ResourceLoader.exists(ruta) else null
		if _escenas[ruta] == null:
			push_warning("V4: falta " + ruta)
	if _escenas[ruta] == null:
		return null
	var n := (_escenas[ruta] as PackedScene).instantiate() as Node3D
	_v4.add_child(n)
	n.position = p
	n.rotation.y = giro
	n.scale = Vector3.ONE * escala
	var mat := _mat_propio(tipo)
	for obj in n.find_children("*", "MeshInstance3D", true, false):
		var mi := obj as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, mat)
	return n


func _mat_propio(tipo: String) -> Material:
	var clave := "propio|" + tipo
	if _materiales.has(clave):
		return _materiales[clave]
	var sm: ShaderMaterial
	if tipo == "raiz":
		sm = ShaderMaterial.new()
		sm.shader = load(V4 + "v4_corteza.gdshader")
		sm.set_shader_parameter("usa_textura", false)
		sm.set_shader_parameter("ruido", _tex_ruido)
		sm.set_shader_parameter("suelo_y", ALTO)
		sm.set_shader_parameter("musgo", 0.85)
		_poner_luz_material(sm)
	else:
		sm = _mat_piedra(null, 0.46, 0.24)
		sm.set_shader_parameter("usa_color", true)
		if tipo == "castro_alto":          # piezas de la terraza: el suelo está 2 niveles más arriba
			sm.set_shader_parameter("suelo_y", ALTO + 2.0 * Terreno3D.ALTO_NIVEL)
		elif tipo == "losa":
			sm.set_shader_parameter("musgo", 0.28)
			sm.set_shader_parameter("humedad", 0.25)
		elif tipo == "losa_alta":
			sm.set_shader_parameter("musgo", 0.28)
			sm.set_shader_parameter("humedad", 0.25)
			sm.set_shader_parameter("suelo_y", ALTO + 2.0 * Terreno3D.ALTO_NIVEL)
		elif tipo == "petroglifo" or tipo == "petroglifo_alto":
			sm.set_shader_parameter("musgo", 0.45)
			sm.set_shader_parameter("anillos", 1.0)
			sm.set_shader_parameter("anillos_escala", 0.52)
			if tipo == "petroglifo_alto":
				sm.set_shader_parameter("suelo_y", ALTO + 2.0 * Terreno3D.ALTO_NIVEL)
				sm.set_shader_parameter("glifo", 1.9)
		elif tipo == "talud":
			sm.set_shader_parameter("musgo", 0.48)
			sm.set_shader_parameter("liquen", 0.25)
	_materiales[clave] = sm
	return sm


## Muro de contención de la terraza: sillares en vez de la pared de tierra, con esquinas y plantas que cuelgan del borde.
func _terraza() -> void:
	var x0 := TZ0.x * S
	var x1 := TZ1.x * S
	var z0 := TZ0.y * S
	var z1 := TZ1.y * S
	var sale := 0.24
	var variantes := "abcd"
	for cx in range(int(TZ0.x), int(TZ1.x)):
		var x := (cx + 0.5) * S
		if cx != int(ESC.x) and cx != int(ESC.x) + 1:
			_modelo("talud_%s" % variantes[_rng.randi() % 4], Vector3(x, ALTO, z1 + sale), 0.0, 1.0, "talud")
		_modelo("talud_%s" % variantes[_rng.randi() % 4], Vector3(x, ALTO, z0 - sale), PI, 1.0, "talud")
	for cz in range(int(TZ0.y), int(TZ1.y)):
		var z := (cz + 0.5) * S
		_modelo("talud_%s" % variantes[_rng.randi() % 4], Vector3(x0 - sale, ALTO, z), -PI * 0.5, 1.0, "talud")
		_modelo("talud_%s" % variantes[_rng.randi() % 4], Vector3(x1 + sale, ALTO, z), PI * 0.5, 1.0, "talud")
	for q in [Vector2(x0 - 0.1, z0 - 0.1), Vector2(x1 + 0.1, z0 - 0.1), Vector2(x0 - 0.1, z1 + 0.1), Vector2(x1 + 0.1, z1 + 0.1), Vector2(ESC.x * S - 0.25, z1 + 0.25), Vector2((ESC.x + 2.0) * S + 0.25, z1 + 0.25)]:
		_modelo("talud_esquina", Vector3(q.x, ALTO, q.y), _rng.randf_range(-0.2, 0.2), 1.0, "talud")
	# Borde vivo: helechos y matas que asoman y cuelgan de la coronación; raíces y bolos al pie.
	var arriba := ALTO + 2.0 * Terreno3D.ALTO_NIVEL
	for i in 24:
		var t := _rng.randf()
		var lado := _rng.randi() % 4
		var q: Vector2
		if lado <= 1:
			q = Vector2(lerpf(x0, x1, t), z1 - _rng.randf_range(0.15, 0.6))       # el borde sur pesa el doble: es el que ve la cámara
		elif lado == 2:
			q = Vector2(x0 + _rng.randf_range(0.15, 0.6), lerpf(z0, z1, t))
		else:
			q = Vector2(x1 - _rng.randf_range(0.15, 0.6), lerpf(z0, z1, t))
		if q.x > (ESC.x - 0.3) * S and q.x < (ESC.x + 2.3) * S and q.y > z1 - 1.2:
			continue
		var cual: String = [PN + "pn_fantasyforest_largefern2.tscn", PN + "pn_fantasyforest_largefern3.tscn", PN + "pn_fantasyforest_grass3.tscn", PN + "pn_fantasyforest_bush2.tscn"][_rng.randi() % 4]
		_v4_pieza(cual, Vector3(q.x, arriba - 0.03, q.y), _rng.randf_range(0.35, 0.7), "helecho" if cual.contains("fern") else ("hierba" if cual.contains("grass") else "arbusto"))
	for i in 14:
		var x := lerpf(x0 - 0.6, x1 + 0.6, _rng.randf())
		if x > (ESC.x - 0.6) * S and x < (ESC.x + 2.6) * S:
			continue
		var q := Vector2(x, z1 + _rng.randf_range(0.75, 1.5))
		if _rng.randf() < 0.45:
			_modelo("bloque_%s" % "abde"[_rng.randi() % 4], Vector3(q.x, ALTO - 0.12, q.y), _rng.randf() * TAU, _rng.randf_range(0.6, 1.1))
			_rocas.append(Vector3(q.x, q.y, 0.5))
		else:
			_v4_pieza(PN + "pn_fantasyforest_largefern%d.tscn" % _rng.randi_range(2, 3), Vector3(q.x, ALTO - 0.02, q.y), _rng.randf_range(0.4, 0.8), "helecho")


## El santuario: un recinto circular de castro en ruinas, abierto al sur (hacia la escalera), con el altar grabado y la piedra fita al fondo.
func _santuario() -> void:
	var centro := ALTAR * S
	var arriba := ALTO + 2.0 * Terreno3D.ALTO_NIVEL
	# Cinco tramos de muro: bajos por delante (que no tapen a la cámara) y altos al fondo.
	for d in [[59.0, "c"], [121.0, "d"], [183.0, "a"], [245.0, "b"], [307.0, "c"]]:
		var giro := deg_to_rad(float(d[0]))
		_modelo("castro_muro_%s" % d[1], Vector3(centro.x, arriba, centro.y), giro, 1.0, "castro_alto")
		if String(d[1]) == "c":
			continue      # los dos tramos bajos de delante se pasan por encima: así la casilla de la entrada no queda cerrada para goblins y hechizos
		for k in 5:
			var a := giro + deg_to_rad(lerpf(-26.0, 26.0, k / 4.0))
			_cilindro_solido(Vector3(centro.x + sin(a) * 3.4, arriba, centro.y + cos(a) * 3.4), 0.42, 1.2)
	_modelo("castro_puerta", Vector3(centro.x, arriba, centro.y + 3.35), 0.0, 1.0, "castro_alto")
	# Enlosado roto del interior y calzada desde la escalera.
	for fila in 5:
		for columna in 5:
			var q := centro + Vector2((columna - 2) * 1.10 + (0.25 if fila % 2 else -0.10), (fila - 2) * 1.05)
			if q.distance_to(centro) > 2.65 or q.distance_to(centro + Vector2(0, -0.6)) < 1.50:
				continue
			q += Vector2(_rng.randf_range(-0.08, 0.08), _rng.randf_range(-0.08, 0.08))
			_modelo("losa_%s" % "abde"[_rng.randi() % 4], Vector3(q.x, arriba - 0.07, q.y), _rng.randf_range(-0.25, 0.25), _rng.randf_range(0.80, 1.0), "losa_alta")
	for i in 6:
		var q := Vector2((ESC.x + 1.0) * S + _rng.randf_range(-0.5, 0.5), lerpf(TZ1.y * S - 0.4, centro.y + 3.0, i / 5.0))
		_modelo("losa_%s" % "abce"[_rng.randi() % 4], Vector3(q.x, arriba - 0.07, q.y), _rng.randf() * TAU, _rng.randf_range(0.7, 0.95), "losa_alta")
	# Altar con el petroglifo que brilla y la piedra fita detrás; dos menhires menores a los lados.
	_modelo("petroglifo_a", Vector3(centro.x, arriba - 0.16, centro.y - 0.6), 0.3, 0.92, "petroglifo_alto")
	_realces_extra.append(Vector4(centro.x, centro.y - 0.6, 1.25, 0.50))      # el altar se pisa: la jugadora sube a la losa grabada
	_modelo("menhir_c", Vector3(centro.x + 0.1, arriba - 0.25, centro.y - 2.45), 0.2, 1.05, "castro_alto")
	_cilindro_solido(Vector3(centro.x + 0.1, arriba, centro.y - 2.45), 0.45, 2.5)
	_modelo("menhir_b", Vector3(centro.x - 1.9, arriba - 0.2, centro.y - 1.7), 1.1, 1.0, "castro_alto")
	_modelo("menhir_b", Vector3(centro.x + 2.0, arriba - 0.2, centro.y - 1.5), 4.0, 0.9, "castro_alto")
	# Verde que se come el recinto: helechos al pie de los muros por dentro y por fuera.
	for i in 18:
		var a := _rng.randf() * TAU
		if absf(wrapf(a, -PI, PI)) < 0.5:
			continue
		var r := 3.4 + (_rng.randf_range(0.5, 1.2) if _rng.randf() < 0.6 else -_rng.randf_range(0.5, 0.9))
		var q := centro + Vector2(sin(a), cos(a)) * r
		var c := Vector2i(floori(q.x / S), floori(q.y / S))
		if Terreno3D.altura_en(c) != 2:
			continue
		var cual: String = [PN + "pn_fantasyforest_largefern2.tscn", PN + "pn_fantasyforest_largefern3.tscn", PN + "pn_fantasyforest_grass2.tscn"][_rng.randi() % 3]
		_v4_pieza(cual, Vector3(q.x, arriba - 0.03, q.y), _rng.randf_range(0.30, 0.55), "helecho" if cual.contains("fern") else "hierba")
	# Roble viejo dentro de la terraza, tras el muro: da techo y sombra moteada al santuario.
	var pa := ARBOLES_TERRAZA[0] * S
	var n := _v4_pieza(PN + "pn_meadows_oak5.tscn", Vector3(pa.x, arriba, pa.y), 12.5, "arbol")
	if n != null:
		n.position.y -= 1.90
		_cilindro_solido(Vector3(pa.x, arriba, pa.y), 0.7, 3.0)
		_modelo("raices_c", Vector3(pa.x, arriba - 0.04, pa.y), 0.7, 1.3, "raiz")
	pa = ARBOLES_TERRAZA[1] * S
	n = _v4_pieza(PN + "pn_meadows_oak3.tscn", Vector3(pa.x, arriba, pa.y), 10.5, "arbol")
	if n != null:
		n.position.y -= 1.55
		_cilindro_solido(Vector3(pa.x, arriba, pa.y), 0.6, 3.0)
		_modelo("raices_a", Vector3(pa.x, arriba - 0.04, pa.y), 2.1, 1.15, "raiz")


## Restos de una casa de castro al sureste: tres tramos de muro, el hogar y un menhir caído. Cuenta que aquí vivió alguien.
func _casa_castro() -> void:
	var centro := CASA * S
	var y := _y_suelo(centro)
	for d in [[80.0, "a"], [172.0, "c"], [262.0, "b"]]:
		var giro := deg_to_rad(float(d[0]))
		_modelo("castro_casa_%s" % d[1], Vector3(centro.x, y - 0.03, centro.y), giro, 1.0)
		for k in 4:
			var a := giro + deg_to_rad(lerpf(-34.0, 34.0, k / 3.0))
			_cilindro_solido(Vector3(centro.x + sin(a) * 2.15, y, centro.y + cos(a) * 2.15), 0.36, 1.0)
		_rocas.append(Vector3(centro.x + sin(giro) * 2.15, centro.y + cos(giro) * 2.15, 1.3))
	for i in 9:
		var a := _rng.randf() * TAU
		var q := centro + Vector2(sin(a), cos(a)) * sqrt(_rng.randf()) * 1.5
		_modelo("losa_%s" % "abde"[_rng.randi() % 4], Vector3(q.x, y - 0.075, q.y), _rng.randf() * TAU, _rng.randf_range(0.6, 0.9), "losa")
	_modelo("bloque_e", Vector3(centro.x - 0.2, y - 0.14, centro.y + 0.1), 0.6, 0.9)
	_modelo("menhir_b", Vector3(centro.x + 3.2, y + 0.18, centro.y + 1.6), 0.4, 1.0).rotation.x = 1.42
	for i in 16:
		var a := _rng.randf() * TAU
		var q := centro + Vector2(sin(a), cos(a)) * _rng.randf_range(2.6, 3.6)
		if _dist_senda(q) > 0.8:
			var cual: String = [PN + "pn_fantasyforest_largefern2.tscn", PN + "pn_fantasyforest_largefern3.tscn", PN + "pn_fantasyforest_bush1.tscn"][_rng.randi() % 3]
			_v4_pieza(cual, Vector3(q.x, _y_suelo(q) - 0.03, q.y), _rng.randf_range(0.4, 0.85), "helecho" if cual.contains("fern") else "arbusto")


## Apoyos del puente y pie de la escalera: estribos de sillares, losas de acceso y dos mojones.
func _puente_y_escalera() -> void:
	var xp := PUENTE.x * S
	for extremo in [[PUENTE.y * S, -1.0], [PUENTE.z * S, 1.0]]:
		var z: float = extremo[0]
		var hacia: float = extremo[1]
		for lado in [-1.0, 1.0]:
			var q := Vector2(xp + lado * 1.30, z + hacia * 0.30)
			# Zócalo del estribo: continuidad bajo el remate, en lugar del lateral naranja expuesto.
			_modelo("bloque_f", Vector3(xp + lado * 1.08, ALTO - 0.66, z + hacia * 0.12), PI * 0.5, 1.22)
			_modelo("bloque_%s" % ("c" if lado < 0 else "e"), Vector3(q.x, ALTO - 0.16, q.y), _rng.randf_range(-0.2, 0.2) + PI * 0.5, 1.05)
			_modelo("bloque_%s" % "bd"[_rng.randi() % 2], Vector3(q.x + lado * 0.1, ALTO + 0.30, q.y + hacia * 0.05), _rng.randf() * TAU, 0.9)
			_modelo("bloque_d", Vector3(q.x + lado * 0.7, ALTO - 0.10, q.y + hacia * 0.5), _rng.randf() * TAU, 0.85)
			_rocas.append(Vector3(q.x, q.y, 0.7))
		for i in 4:
			var q := Vector2(xp + _rng.randf_range(-0.42, 0.42), z + hacia * (0.5 + i * 0.85))
			_modelo("losa_%s" % "abce"[_rng.randi() % 4], Vector3(q.x, ALTO - 0.075, q.y), _rng.randf() * TAU, _rng.randf_range(0.6, 0.85), "losa")
	# Pie de la escalera (casillas 14-15, 9-10): rellano de losas y dos mojones grabados.
	var pie := Vector2((ESC.x + 1.0) * S, (ESC.y + 2.0) * S)
	for i in 7:
		var q := pie + Vector2(_rng.randf_range(-1.7, 1.7), _rng.randf_range(0.1, 1.3))
		_modelo("losa_%s" % "abcde"[_rng.randi() % 5], Vector3(q.x, ALTO - 0.075, q.y), _rng.randf() * TAU, _rng.randf_range(0.6, 0.9), "losa")
	for lado in [-1.0, 1.0]:
		var q := pie + Vector2(lado * 2.75, 0.35)
		_modelo("menhir_b", Vector3(q.x, ALTO - 0.2, q.y), _rng.randf() * TAU, 0.82)
		_rocas.append(Vector3(q.x, q.y, 0.6))
	# Umbral en lo alto de la escalera: dos sillares tendidos cierran el hueco entre el último peldaño y el césped.
	var alto_t := ALTO + 2.0 * Terreno3D.ALTO_NIVEL
	for x in [ESC.x + 0.35, ESC.x + 1.0, ESC.x + 1.65]:
		_modelo("bloque_f", Vector3(float(x) * S, alto_t - 0.31, ESC.y * S - 0.10), _rng.randf_range(-0.02, 0.02), 1.04, "castro_alto")
	# Los peldaños del pack, con el mismo granito.
	var escalera := get_node_or_null("EscalerasLab")
	if escalera != null:
		var mat := _mat_piedra(null, 0.35, 0.3)
		for obj in escalera.find_children("*", "MeshInstance3D", true, false):
			var mi := obj as MeshInstance3D
			if mi.mesh is BoxMesh or mi.mesh is PlaneMesh:
				continue
			for i in mi.mesh.get_surface_count():
				var original := mi.get_active_material(i)
				if original is BaseMaterial3D:
					var sm := _mat_piedra(original as BaseMaterial3D, 0.32, 0.3)
					_materiales_escalera.append([mi, i, mi.get_surface_override_material(i), sm])


## Hitos a lo largo del sendero: losas viejas a medio enterrar, un petroglifo junto a la salida y la piedra fita de la bifurcación.
func _hitos_del_camino() -> void:
	for t in _tramos:
		if float(t[2]) < 0.99:
			continue
		var a: Vector2 = t[0]
		var b: Vector2 = t[1]
		var pasos := int(a.distance_to(b) / 1.25)
		for i in pasos:
			if _rng.randf() < 0.45:
				continue
			var q := a.lerp(b, (i + _rng.randf()) / maxf(pasos, 1)) + Vector2(_rng.randf_range(-0.45, 0.45), _rng.randf_range(-0.3, 0.3))
			var c := Vector2i(floori(q.x / S), floori(q.y / S))
			if not _en_mapa(c) or not ".,S".contains(_letra(c)) or Terreno3D.altura_en(c) != 0 or _casillas_escalera().has(c):
				continue
			_modelo("losa_%s" % "abde"[_rng.randi() % 4], Vector3(q.x, _y_suelo(q) - 0.08, q.y), _rng.randf() * TAU, _rng.randf_range(0.5, 0.8), "losa")
	var q1 := PETROGLIFO_ENTRADA * S
	_modelo("petroglifo_b", Vector3(q1.x, _y_suelo(q1) - 0.12, q1.y), 0.8, 1.0, "petroglifo")
	_realces_extra.append(Vector4(q1.x, q1.y, 0.95, 0.36))
	_rocas.append(Vector3(q1.x, q1.y, 1.0))
	var q2 := MENHIR_CRUCE * S
	_modelo("menhir_a", Vector3(q2.x, _y_suelo(q2) - 0.3, q2.y), 0.5, 1.0)
	_cilindro_solido(Vector3(q2.x, ALTO, q2.y), 0.42, 2.2)
	_rocas.append(Vector3(q2.x, q2.y, 0.8))
	_modelo("bloque_d", Vector3(q2.x + 0.7, ALTO - 0.1, q2.y + 0.3), 1.0, 0.9)
	_modelo("bloque_b", Vector3(q2.x - 0.6, ALTO - 0.12, q2.y + 0.5), 2.0, 0.8)


## La ribera: espadañas al borde, cantos rodados, hierba de humedal y madera de deriva. Todo en tierra seca: el cauce y el agua no se tocan.
func _ribera() -> void:
	for i in RIBERA_N:
		var pp := Vector2(_rng.randf_range(1.0, _lado - 1.0), _rng.randf_range(RIBERA_Z.x, RIBERA_Z.y)) * S
		var agua := _dist_agua(pp)
		if agua > 2.9 or agua < 0.25 or not _libre(pp, 0.85):
			continue
		var y := _y_suelo(pp)
		var azar := _rng.randf()
		var mancha := _vruido(pp / 2.6, 941)
		if agua < 0.9:
			if azar < 0.55:
				_v4_pieza(SH + "shd_forestrock_0%d.tscn" % _rng.randi_range(1, 5), Vector3(pp.x, y - 0.05, pp.y), _rng.randf_range(0.07, 0.24), "roca")
			elif mancha > 0.62 and azar < 0.80:
				_v4_pieza(SH + "shd_bulrush_0%d.tscn" % _rng.randi_range(1, 5), Vector3(pp.x, y - 0.04, pp.y), _rng.randf_range(0.7, 1.25), "junco")
		elif agua < 2.0:
			if mancha > 0.5 and azar < 0.5:
				_v4_pieza(PN + "pn_savanna_wetgrass%d.tscn" % _rng.randi_range(1, 2), Vector3(pp.x, y - 0.03, pp.y), _rng.randf_range(0.32, 0.62), "hierba")
			elif azar > 0.86:
				_v4_pieza(PN + "pn_meadows_stone%d.tscn" % _rng.randi_range(1, 5), Vector3(pp.x, y - 0.08, pp.y), _rng.randf_range(0.16, 0.42), "roca")
		elif mancha > 0.55 and azar < 0.35:
			_v4_pieza(PN + "pn_fantasyforest_grass%d.tscn" % _rng.randi_range(2, 3), Vector3(pp.x, y - 0.03, pp.y), _rng.randf_range(0.28, 0.5), "hierba")
	# Madera de deriva y bolos grandes en los recodos. [x, z, giro, tipo]
	for dd in DERIVA:
		var pp := Vector2(dd[0], dd[1]) * S
		if not _libre(pp, 0.9):
			continue
		var n := _v4_pieza(SH + ("shd_driftwood_log.tscn" if int(dd[3]) == 0 else "shd_driftwood_branch_0%d.tscn" % _rng.randi_range(1, 2)), Vector3(pp.x, _y_suelo(pp) - 0.08, pp.y), _rng.randf_range(1.6, 2.4), "madera", true)
		if n != null:
			n.rotation.y = float(dd[2])
	for dd in BOLOS:
		if _libre(Vector2(dd[0], dd[1]) * S, 0.9):
			_roca(Vector2(dd[0], dd[1]), dd[2], dd[3], dd[3] > 0.85)


## Claro de combate: el brasero dentro de un corro de sillares, con un tronco caído por banco y losas quemadas.
func _claro_del_brasero() -> void:
	var centro := BRASERO * S
	var y := _y_suelo(centro)
	for i in 7:
		var a := TAU * i / 7.0 + _rng.randf_range(-0.2, 0.2)
		if absf(wrapf(a - 3.4, -PI, PI)) < 0.5:
			continue
		var q := centro + Vector2(sin(a), cos(a)) * _rng.randf_range(1.7, 1.95)
		_modelo("bloque_%s" % "abde"[_rng.randi() % 4], Vector3(q.x, y - 0.14, q.y), a + _rng.randf_range(-0.3, 0.3), _rng.randf_range(0.8, 1.1))
		_rocas.append(Vector3(q.x, q.y, 0.5))
	for i in 6:
		var a := _rng.randf() * TAU
		var q := centro + Vector2(sin(a), cos(a)) * _rng.randf_range(0.6, 1.4)
		_modelo("losa_%s" % "abde"[_rng.randi() % 4], Vector3(q.x, y - 0.08, q.y), _rng.randf() * TAU, _rng.randf_range(0.55, 0.8), "losa")
	var banco := BANCO * S
	var n := _v4_pieza(SH + "shd_fallenlog_02.tscn", Vector3(banco.x, _y_suelo(banco) - 0.08, banco.y), 2.8, "madera", true)
	if n != null:
		n.rotation.y = 0.6


## El prado no es una alfombra: manchas de flores de una sola especie, matas de hierba alta por ruido y cantos junto al camino.
func _praderas() -> void:
	# Manchas de flores alargadas, cada una de una especie. [x, z, giro, largo]
	var especies: Array = [SH + "shd_flower_white_04.tscn", SH + "shd_flower_pink_03.tscn", SH + "shd_flower_white_02.tscn", SH + "shd_flower_pink_04.tscn", SH + "shd_flower_red_03.tscn"]
	var manchas: Array = [[10.4, 25.0, 0.4, 2.6, 0], [7.0, 24.0, 2.0, 2.2, 1], [12.4, 21.2, 1.2, 2.8, 2], [9.4, 20.4, 0.2, 2.0, 0], [13.8, 18.4, 2.6, 2.4, 3],
		[10.6, 17.0, 1.0, 2.0, 1], [18.6, 20.6, 0.5, 3.0, 0], [21.6, 24.6, 2.2, 2.6, 2], [24.6, 21.6, 1.5, 2.4, 4], [16.6, 27.0, 0.3, 2.6, 3],
		[5.0, 9.0, 1.1, 2.6, 0], [9.6, 11.0, 0.2, 2.2, 1], [18.6, 9.4, 2.4, 2.4, 2], [23.6, 10.2, 0.8, 2.0, 0], [7.6, 6.6, 1.9, 2.6, 3], [22.0, 6.6, 0.6, 2.2, 1]]
	for m in manchas:
		var centro := Vector2(m[0], m[1]) * S
		var eje := Vector2(cos(float(m[2])), sin(float(m[2])))
		var ruta: String = especies[int(m[4])]
		for i in 22:
			var a := _rng.randfn(0.0, 0.5) * float(m[3])
			var b := _rng.randfn(0.0, 0.32)
			var pp := centro + eje * a + Vector2(-eje.y, eje.x) * b
			if _libre(pp, 0.95):
				_v4_pieza(ruta, Vector3(pp.x, _y_suelo(pp) - 0.01, pp.y), _rng.randf_range(0.20, 0.34), "flor")
	# Matas de hierba alta donde el ruido lo pide: más junto al bosque, casi ninguna en mitad de los claros.
	var hierbas: Array = [PN + "pn_fantasyforest_grass2.tscn", PN + "pn_fantasyforest_grass3.tscn", PN + "pn_meadows_grassmeadows2.tscn", PN + "pn_meadows_grass3.tscn"]
	for i in 1400:
		var pp := Vector2(_rng.randf_range(1.0, _lado - 1.0), _rng.randf_range(1.0, _lado - 1.0)) * S
		if not _libre(pp, 1.0) or _dist_agua(pp) < 1.6:
			continue
		var n := _vruido(pp / 3.2, 931)
		var cerca_arbol := 0.0
		for a in _arboles:
			cerca_arbol = maxf(cerca_arbol, 1.0 - smoothstep(1.5, a.z + 2.5, pp.distance_to(Vector2(a.x, a.y))))
		if _rng.randf() > smoothstep(0.48, 0.72, n) * 0.70 + cerca_arbol * 0.22:
			continue
		var ruta: String = hierbas[_rng.randi() % hierbas.size()]
		_v4_pieza(ruta, Vector3(pp.x, _y_suelo(pp) - 0.03, pp.y), _rng.randf_range(0.30, 0.48), "hierba")
	# Cantos y piedrecillas en la orla del sendero.
	for i in 420:
		var pp := Vector2(_rng.randf_range(1.0, _lado - 1.0), _rng.randf_range(1.0, _lado - 1.0)) * S
		var d := _dist_senda(pp)
		if d < 0.55 or d > 1.5 or not _libre(pp, 0.5):
			continue
		_v4_pieza(SH + "shd_forestrock_0%d.tscn" % _rng.randi_range(1, 5), Vector3(pp.x, _y_suelo(pp) - 0.04, pp.y), _rng.randf_range(0.08, 0.22), "roca")


## Fondo escénico fuera del mapa: suelo que sube y dos filas más de árboles, para que el borde no acabe en una fila recortada.
func _fondo() -> void:
	var lado_u := _lado * S
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paso := 2.0
	var margen := 34.0
	var n := int((lado_u + margen * 2.0) / paso)
	var alto_fondo := func(p: Vector2) -> float:
		var fuera := maxf(maxf(-p.x, p.x - lado_u), maxf(-p.y, p.y - lado_u))
		if fuera <= 0.0:
			return -0.05
		var sube := smoothstep(0.0, 26.0, fuera)
		return sube * (2.5 + 5.5 * _vruido(p / 14.0, 911)) - 0.05
	for iz in n:
		for ix in n:
			var p0 := Vector2(ix * paso - margen, iz * paso - margen)
			if p0.x > 0.0 and p0.x + paso < lado_u and p0.y > 0.0 and p0.y + paso < lado_u:
				continue
			for d in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p: Vector2 = p0 + (d as Vector2) * paso
				st.set_uv(p / 6.0)
				st.add_vertex(Vector3(p.x, ALTO + float(alto_fondo.call(p)), p.y))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "FondoTerreno"
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load(V4 + "v4_fondo.gdshader")
	mat.set_shader_parameter("ruido", _tex_ruido)
	_poner_luz_material(mat)
	mi.material_override = mat
	_v4.add_child(mi)
	# Dos anillos de árboles sobre ese suelo. El sur queda despejado (ahí está la cámara).
	for anillo in 2:
		var fuera := 3.5 + anillo * 6.5
		var cuenta := 26 + anillo * 6
		for i in cuenta:
			var t := float(i) / cuenta
			for lado in 4:      # norte, oeste, este y sur (el sur, más lejos: deja sitio a la cámara)
				var p: Vector2
				if lado == 0:
					p = Vector2(lerpf(-6.0, lado_u + 6.0, t), -fuera)
				elif lado == 1:
					p = Vector2(-fuera, lerpf(-4.0, lado_u + 4.0, t))
				elif lado == 2:
					p = Vector2(lado_u + fuera, lerpf(-4.0, lado_u + 4.0, t))
				else:
					p = Vector2(lerpf(-6.0, lado_u + 6.0, t), lado_u + fuera + 7.5)
				p += Vector2(_rng.randf_range(-1.6, 1.6), _rng.randf_range(-1.6, 1.6))
				var alto := _rng.randf_range(11.0, 16.0) + anillo * 2.0
				var ruta: String = PN + String(["pn_meadows_oak3.tscn", "pn_meadows_oak4.tscn", "pn_meadows_oak5.tscn", "pn_meadows_elm3.tscn"][_rng.randi() % 4])
				_sin_sombra = lado != 1       # solo el oeste, de donde viene el sol, alarga sus sombras sobre el mapa
				var nodo := _v4_pieza(ruta, Vector3(p.x, ALTO + float(alto_fondo.call(p)), p.y), alto, "arbol")
				_sin_sombra = false
				if nodo != null:
					nodo.position.y -= alto * 0.16


# ---------------------------------------------------------------------------------------------------------------------
#  Piezas y materiales
# ---------------------------------------------------------------------------------------------------------------------

## Instancia una pieza con su base en `p`, escalada (uniforme) a `tam` de alto (o de ancho si `ancho`), con los materiales del piloto.
func _v4_pieza(ruta: String, p: Vector3, tam: float, tipo: String, ancho: bool = false) -> Node3D:
	# Selección tras el muestrario: helecho de frondas de Stylescape y gramíneas de Meadows.
	if tipo == "helecho" and ruta.ends_with("pn_fantasyforest_largefern3.tscn"):
		ruta = SH + "shd_fern_01.tscn"
	elif tipo == "hierba" and ruta.contains("pn_fantasyforest_grass"):
		ruta = PN + "pn_meadows_grassmeadows2.tscn"
	if not _escenas.has(ruta):
		if not ResourceLoader.exists(ruta):
			push_warning("V4: falta " + ruta)
			_escenas[ruta] = null
		else:
			_escenas[ruta] = load(ruta)
	if _escenas[ruta] == null:
		return null
	var n := (_escenas[ruta] as PackedScene).instantiate() as Node3D
	_v4.add_child(n)
	var caja := _caja(n, Transform3D.IDENTITY)
	var medida := maxf(caja.size.x, caja.size.z) if ancho else caja.size.y
	if medida < 0.0001:
		n.queue_free()
		return null
	var esc := tam / medida
	n.scale = n.scale * esc
	var giro := _rng.randf() * TAU
	n.rotation.y = giro
	var ancla := Vector3(caja.get_center().x, caja.position.y, caja.get_center().z)
	if tipo == "arbol":
		ancla = Vector3(0.0, caja.position.y, 0.0)
	n.position = p - Basis(Vector3.UP, giro) * ancla * esc
	for obj in n.find_children("*", "CollisionObject3D", true, false):
		(obj as CollisionObject3D).collision_layer = 0
		(obj as CollisionObject3D).collision_mask = 0
	# Lo menudo no da sombra (flores, hierbas, hojarasca, cantos): no se echa de menos y ahorra muchas llamadas en las cascadas de sombra.
	var sin_sombra := tipo in ["flor", "hierba", "hojas", "junco", "seta"] or (tipo == "roca" and tam < 0.3) or _sin_sombra
	for obj in n.find_children("*", "MeshInstance3D", true, false):
		var mi := obj as MeshInstance3D
		if mi.mesh == null:
			continue
		if sin_sombra:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var original := mi.get_active_material(i)
			if original is BaseMaterial3D:
				mi.set_surface_override_material(i, _material(original as BaseMaterial3D, tipo, ruta, mi, caja))
	return n


func _poner_luz_material(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("color_sol", COLOR_SOL_MAT)
	mat.set_shader_parameter("color_cielo", COLOR_CIELO_MAT)
	# Bruma propia de las piezas terrestres; la bruma global del agua conserva la V3.
	mat.set_shader_parameter("color_bruma", Vector3(0.55, 0.63, 0.62))


func _material(original: BaseMaterial3D, tipo: String, ruta: String, mi: MeshInstance3D, caja: AABB) -> Material:
	var con_alfa := original.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	var clase := tipo
	if tipo in ["arbol", "arbusto", "helecho", "hierba"]:
		clase = "follaje" if con_alfa else "corteza"
	elif tipo == "madera":
		clase = "follaje" if con_alfa else "corteza"
	var clave := "%s|%s|%s|%s" % [original.resource_path, original.resource_name, clase, ruta if (clase == "follaje" or ruta.contains("birch")) else tipo]
	if _materiales.has(clave):
		return _materiales[clave]
	var mat: Material
	if clase == "follaje":
		var sm := ShaderMaterial.new()
		sm.shader = load(V4 + "v4_follaje.gdshader")
		sm.set_shader_parameter("tono_sombra", Color(0.13, 0.25, 0.17))
		sm.set_shader_parameter("tono_medio", Color(0.32, 0.47, 0.25))
		sm.set_shader_parameter("tono_luz", Color(0.58, 0.67, 0.34))
		sm.set_shader_parameter("textura", original.albedo_texture)
		sm.set_shader_parameter("ruido", _tex_ruido)
		# Centro y radio de la copa en el espacio de la MALLA (el shader trabaja ahí).
		var a_malla: AABB = mi.mesh.get_aabb()
		var arriba_local := (mi.global_transform.basis.inverse() * Vector3.UP).normalized()
		var radio_vertical := maxf(a_malla.size.dot(arriba_local.abs()) * 0.5, 0.01)
		sm.set_shader_parameter("arriba_local", arriba_local)
		sm.set_shader_parameter("centro_copa", a_malla.get_center())
		sm.set_shader_parameter("radio_copa", radio_vertical)
		if tipo == "arbol":
			sm.set_shader_parameter("otono", 0.16)
			sm.set_shader_parameter("movimiento", radio_vertical * 0.004)
		else:
			sm.set_shader_parameter("esferica", 0.82)
			sm.set_shader_parameter("movimiento", radio_vertical * 0.014)
			sm.set_shader_parameter("traslucido", 0.20)
			if tipo == "helecho":
				sm.set_shader_parameter("tono_sombra", Color(0.18, 0.30, 0.19))
				sm.set_shader_parameter("tono_medio", Color(0.38, 0.54, 0.30))
				sm.set_shader_parameter("tono_luz", Color(0.57, 0.68, 0.38))
			elif tipo == "hierba":
				sm.set_shader_parameter("tono_sombra", Color(0.16, 0.27, 0.12))
				sm.set_shader_parameter("tono_medio", Color(0.36, 0.47, 0.21))
				sm.set_shader_parameter("tono_luz", Color(0.56, 0.62, 0.31))
				sm.set_shader_parameter("esferica", 0.65)
			elif tipo == "arbusto":
				sm.set_shader_parameter("otono", 0.0)
				sm.set_shader_parameter("tono_sombra", Color(0.10, 0.22, 0.14))
				sm.set_shader_parameter("tono_medio", Color(0.27, 0.42, 0.20))
				sm.set_shader_parameter("tono_luz", Color(0.47, 0.59, 0.27))
		_poner_luz_material(sm)
		mat = sm
	elif clase == "corteza":
		var sm := ShaderMaterial.new()
		sm.shader = load(V4 + "v4_corteza.gdshader")
		sm.set_shader_parameter("textura", original.albedo_texture)
		sm.set_shader_parameter("normal_tex", original.normal_texture)
		sm.set_shader_parameter("usa_normal", original.normal_enabled and original.normal_texture != null)
		sm.set_shader_parameter("ruido", _tex_ruido)
		sm.set_shader_parameter("suelo_y", ALTO)
		if ruta.contains("birch"):
			sm.set_shader_parameter("tono_oscuro", Color(0.20, 0.18, 0.16))
			sm.set_shader_parameter("tono_claro", Color(0.86, 0.82, 0.72))
			sm.set_shader_parameter("musgo", 0.3)
		_poner_luz_material(sm)
		mat = sm
	elif clase == "roca":
		mat = _mat_piedra(original, 0.52, 0.22)
	else:
		var copia := original.duplicate() as BaseMaterial3D
		copia.roughness = 1.0
		copia.metallic_specular = 0.06
		if tipo == "hojas":
			copia.albedo_color = Color(0.62, 0.64, 0.40)
		elif tipo == "flor":
			copia.albedo_color = Color(0.86, 0.80, 0.70)
		elif tipo == "junco":
			copia.albedo_color = Color(0.62, 0.66, 0.42)
			copia.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat = copia
	_materiales[clave] = mat
	return mat


func _mat_piedra(original: BaseMaterial3D, musgo: float, liquen: float) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load(V4 + "v4_piedra.gdshader")
	sm.set_shader_parameter("ruido", _tex_ruido)
	sm.set_shader_parameter("textura_musgo", load("res://arte/pure_nature/texturas/PureNature_FantasyForest__T_Moss01_a.png"))
	if original != null:
		sm.set_shader_parameter("textura", original.albedo_texture)
		sm.set_shader_parameter("usa_textura", original.albedo_texture != null)
		sm.set_shader_parameter("normal_tex", original.normal_texture)
		sm.set_shader_parameter("usa_normal", original.normal_enabled and original.normal_texture != null)
	else:
		sm.set_shader_parameter("usa_textura", false)
	sm.set_shader_parameter("musgo", musgo)
	sm.set_shader_parameter("liquen", liquen)
	sm.set_shader_parameter("suelo_y", ALTO)
	_poner_luz_material(sm)
	return sm


## Textura de ruido que se repite sin costura: R ancho, G medio, B fino (ruido de valor periódico, tres octavas por canal).
func _textura_ruido(n: int) -> ImageTexture:
	var img := Image.create_empty(n, n, true, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var tablas: Array = []
	for canal in 3:
		var octavas: Array = []
		for o in 3:
			var periodo: int = [4, 8, 16][o] * [1, 2, 4][canal]
			var t := PackedFloat32Array()
			t.resize(periodo * periodo)
			for i in t.size():
				t[i] = rng.randf()
			octavas.append([periodo, t])
		tablas.append(octavas)
	var datos := PackedByteArray()
	datos.resize(n * n * 3)
	for y in n:
		for x in n:
			for canal in 3:
				var v := 0.0
				var peso := 0.0
				for o in 3:
					var periodo: int = tablas[canal][o][0]
					var t: PackedFloat32Array = tablas[canal][o][1]
					var fx := float(x) / n * periodo
					var fy := float(y) / n * periodo
					var x0 := int(fx) % periodo
					var y0 := int(fy) % periodo
					var x1 := (x0 + 1) % periodo
					var y1 := (y0 + 1) % periodo
					var tx := fx - floorf(fx)
					var ty := fy - floorf(fy)
					tx = tx * tx * (3.0 - 2.0 * tx)
					ty = ty * ty * (3.0 - 2.0 * ty)
					var a := lerpf(t[y0 * periodo + x0], t[y0 * periodo + x1], tx)
					var b := lerpf(t[y1 * periodo + x0], t[y1 * periodo + x1], tx)
					var w: float = [0.55, 0.30, 0.15][o]
					v += lerpf(a, b, ty) * w
					peso += w
				datos[(y * n + x) * 3 + canal] = int(clampf(v / peso, 0.0, 1.0) * 255.0)
	img = Image.create_from_data(n, n, false, Image.FORMAT_RGB8, datos)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Junta las piezas en lotes MultiMesh por malla, materiales y zona de 6 × 6 casillas.
func _agrupar() -> void:
	var grupos: Dictionary = {}
	for raiz in _v4.get_children():
		if raiz is MeshInstance3D or raiz is MultiMeshInstance3D or raiz.has_meta("suelto"):
			continue
		for obj in raiz.find_children("*", "MeshInstance3D", true, false):
			var mi := obj as MeshInstance3D
			if mi.mesh == null:
				continue
			var origen := mi.global_position
			var zona := Vector2i(floori(origen.x / (6.0 * S)), floori(origen.z / (6.0 * S)))
			var clave := "%d/%s/%d" % [mi.mesh.get_instance_id(), zona, mi.cast_shadow]
			var mats: Array = []
			for i in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(i)
				mats.append(mat)
				clave += "/%d" % (mat.get_instance_id() if mat != null else 0)
			if not grupos.has(clave):
				var malla := mi.mesh.duplicate() as Mesh
				for i in mats.size():
					malla.surface_set_material(i, mats[i])
				grupos[clave] = {"mesh": malla, "transforms": [], "sombra": mi.cast_shadow}
			(grupos[clave]["transforms"] as Array).append(mi.global_transform)
		raiz.queue_free()
	for clave in grupos:
		var g: Dictionary = grupos[clave]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = g["mesh"]
		mm.instance_count = (g["transforms"] as Array).size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, g["transforms"][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "v4_lote_%d" % _v4.get_child_count()
		mmi.multimesh = mm
		mmi.cast_shadow = g["sombra"]
		_v4.add_child(mmi)
	print("V4: decorado agrupado en %d lotes" % grupos.size())


# ---------------------------------------------------------------------------------------------------------------------
#  Suelo
# ---------------------------------------------------------------------------------------------------------------------

func _suelo_v4() -> void:
	# Copia del shader del suelo solo para esta escena. La mezcla de arte va ANTES de quemado, mojado y hielo: los estados jugables mandan.
	var codigo: String = _shader_base.code
	codigo = codigo.replace("shader_type spatial;", "shader_type spatial;\nuniform sampler2D v4_zonas : hint_default_black, filter_linear, repeat_disable;\nuniform sampler2D v4_ruido : filter_linear_mipmap, repeat_enable;\nuniform float v4_fuerza = 0.0;\nuniform vec3 v4_sombra = vec3(0.2, 0.27, 0.42);\nuniform float v4_y_agua = 0.99;\nuniform vec3 v4_hacia_sol = vec3(0.0, 1.0, 0.0);\nvarying float v4_seco;")
	var ancla := "vec4 e = texture(estado_juego, uvm);"
	assert(codigo.contains(ancla))
	var mezcla := """vec4 vz = texture(v4_zonas, c / lado);
	vec3 vn = texture(v4_ruido, pm_real * 0.045).rgb;
	vec3 vf = texture(v4_ruido, pm_real * 0.42).rgb;
	vec3 vg = texture(v4_ruido, pm_real * 1.9).rgb;
	// Bajo el nivel del agua NADA del piloto: el lecho y la orilla sumergida se ven a través del agua y han de quedar como estaban.
	v4_seco = smoothstep(v4_y_agua + 0.005, v4_y_agua + 0.045, pm.y);
	float v4_f = v4_fuerza * v4_seco;
	float v4_h = w.r * v4_f;
	// Manchas amplias cálidas y frías sobre la hierba.
	col = mix(col, col * mix(vec3(0.66, 0.85, 0.82), vec3(1.03, 1.02, 0.84), smoothstep(0.22, 0.78, vn.r * 0.80 + vf.g * 0.20)), v4_h * 0.9);
	// Humus bajo las copas: hojarasca parda con grano fino.
	float v4_hum = smoothstep(0.30, 0.80, vz.g + (vf.g - 0.5) * 0.55);
	vec3 v4_humus = mix(vec3(0.075, 0.062, 0.045), vec3(0.19, 0.145, 0.085), vf.b * 0.65 + vg.r * 0.35);
	col = mix(col, mix(col * vec3(0.64, 0.69, 0.59), v4_humus, 0.72), v4_hum * v4_h);
	// Musgo y verde húmedo junto a rocas, muros y agua.
	float v4_mus = smoothstep(0.30, 0.85, vz.b + (vf.r - 0.5) * 0.6);
	vec3 v4_musgo = mix(vec3(0.050, 0.105, 0.025), vec3(0.20, 0.27, 0.06), vg.g);
	col = mix(col, v4_musgo, v4_mus * v4_f * (w.r * 0.85 + w.g * 0.6));
	// La arena de la ribera, parda y húmeda en vez de playa: limo con vetas verdes.
	col = mix(col, mix(vec3(dot(col, vec3(0.3, 0.6, 0.1))) * vec3(1.0, 0.95, 0.84), col, 0.45) * vec3(0.60, 0.58, 0.50) * mix(vec3(0.72, 0.76, 0.66), vec3(1.0, 0.98, 0.92), vf.g), w.g * v4_f);
	// Sendero de tierra batida: borde roto por ruido, centro más claro y pisado, hierba gastada en la orilla.
	float v4_s = vz.r + (vf.b - 0.5) * 0.36 + (vg.r - 0.5) * 0.12 + (vn.g - 0.5) * 0.14;
	float v4_senda = smoothstep(0.36, 0.58, v4_s);
	float v4_orla = smoothstep(0.18, 0.36, v4_s) * (1.0 - v4_senda);
	vec3 v4_mt = mt(t, m);
	vec3 v4_tierra = mix(vec3(dot(v4_mt, vec3(0.3, 0.6, 0.1))) * vec3(1.05, 0.90, 0.72), v4_mt, 0.35) * 0.80;
	v4_tierra = mix(v4_tierra, v4_tierra * vec3(1.25, 1.18, 1.02), smoothstep(0.66, 0.98, v4_s));
	v4_tierra *= 0.82 + 0.36 * vg.g;
	v4_tierra = mix(v4_tierra, v4_tierra * vec3(0.70, 0.74, 0.62), smoothstep(0.55, 0.8, vf.r) * 0.6);
	float v4_guijarro = smoothstep(0.80, 0.86, vg.b) * smoothstep(0.5, 0.9, v4_s);
	v4_tierra = mix(v4_tierra, vec3(0.42, 0.40, 0.36), v4_guijarro * 0.7);
	float v4_donde = clamp(w.r + w.g * 0.75 + w.b, 0.0, 1.0) * v4_f;
	col = mix(col, mix(col, v4_tierra, 0.42), v4_orla * v4_donde);
	col = mix(col, v4_tierra, v4_senda * v4_donde);
	// La tierra seca de la orilla continúa hacia el sotobosque con humus y vegetación baja.
	// El multiplicador v4_f excluye expresamente todo lo sumergido.
	float v4_ribera = w.g * v4_f * smoothstep(0.38, 0.72, vf.g * 0.65 + vn.b * 0.35);
	col = mix(col, mix(col, v4_humus * vec3(0.86, 1.08, 0.90), 0.50), v4_ribera);
	// Losas del santuario y calzada vieja (A): tono de piedra con juntas de musgo.
	float v4_losa = smoothstep(0.35, 0.65, vz.a + (vf.g - 0.5) * 0.4);
	vec3 suelo_ruina = mix(v4_humus * 1.05, vec3(0.17, 0.20, 0.145), vf.r * 0.55 + 0.20);
	col = mix(col, suelo_ruina, v4_losa * v4_f * 0.82);
	vec4 e = texture(estado_juego, uvm);"""
	codigo = codigo.replace(ancla, mezcla)
	# La sombra del suelo, fría, SOLO aquí: el global `amb_sombra` (que comparte el agua) no cambia.
	var luz_vieja := "mix(amb_sombra.rgb, vec3(1.0), luz)"
	assert(codigo.contains(luz_vieja))
	# Con el piloto hay dos soles: el de siempre (solo cuenta en lo SUMERGIDO, que se ve a través del agua) y el de la tarde (solo en lo seco).
	# La dirección identifica el sol terrestre sin depender de su tinte ni de la conversión sRGB.
	var luz_tierra := "step(0.98, dot(LIGHT, normalize((VIEW_MATRIX * vec4(v4_hacia_sol, 0.0)).xyz)))"
	var peso := "mix(1.0, mix(1.0 - v4_seco, v4_seco, " + luz_tierra + "), v4_fuerza)"
	codigo = codigo.replace(luz_vieja, "mix(mix(amb_sombra.rgb, v4_sombra, v4_fuerza * " + luz_tierra + "), vec3(1.0), luz) * " + peso)
	var espec_vieja := "* LIGHT_COLOR * ATTENUATION * especular_luz;"
	assert(codigo.contains(espec_vieja))
	codigo = codigo.replace(espec_vieja, "* LIGHT_COLOR * ATTENUATION * especular_luz * (LIGHT_IS_DIRECTIONAL ? " + peso + " : 1.0);")
	_shader_v4 = Shader.new()
	_shader_v4.code = codigo
	_mat_suelo.set_shader_parameter("v4_zonas", ImageTexture.create_from_image(_imagen_zonas()))
	_mat_suelo.set_shader_parameter("v4_ruido", _tex_ruido)


## La imagen de zonas del suelo, píxel a píxel (lento en GDScript). Aparte para que una versión posterior pueda guardarla en disco.
func _imagen_zonas() -> Image:
	# Zonas: R sendero · G humus · B musgo · A losa.
	var n := _lado * PX_ZONAS
	var ppu := float(PX_ZONAS) / S
	var canal_g := PackedFloat32Array()
	canal_g.resize(n * n)
	var canal_b := PackedFloat32Array()
	canal_b.resize(n * n)
	var salpicar := func(destino: PackedFloat32Array, centro: Vector2, r0: float, r1: float, fuerza: float) -> void:
		var cx := centro.x * ppu
		var cz := centro.y * ppu
		var r := r1 * ppu
		for y in range(maxi(int(cz - r), 0), mini(int(cz + r) + 1, n)):
			for x in range(maxi(int(cx - r), 0), mini(int(cx + r) + 1, n)):
				var d := Vector2(x + 0.5 - cx, y + 0.5 - cz).length() / ppu
				var v := (1.0 - smoothstep(r0, r1, d)) * fuerza
				if v > destino[y * n + x]:
					destino[y * n + x] = v
	for a in _arboles:
		salpicar.call(canal_g, Vector2(a.x, a.y), 0.65, minf(a.z * 0.65, 3.8), 0.95)
	for r in _rocas:
		salpicar.call(canal_b, Vector2(r.x, r.y), r.z * 0.6, r.z + 1.3, 1.0)
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for iz in n:
		for ix in n:
			var p := Vector2((ix + 0.5) / ppu, (iz + 0.5) / ppu)
			var onda := _vruido(p / 2.1, 805)
			var d := _dist_senda(p)
			var senda := 1.0 - smoothstep(0.30 + onda * 0.25, 1.15 + onda * 0.35, d)
			var agua := _dist_agua(p)
			var musgo := maxf(canal_b[iz * n + ix], (1.0 - smoothstep(0.9, 3.6, agua)) * (0.35 + 0.75 * _vruido(p / 1.4, 811)))
			# Pie de la terraza y de los muros: verde húmedo.
			var ruina := 1.0 - smoothstep(2.5, 3.75, p.distance_to(ALTAR * S))
			ruina = maxf(ruina, 1.0 - smoothstep(1.45, 2.75, p.distance_to(CASA * S)))
			img.set_pixel(ix, iz, Color(senda, canal_g[iz * n + ix], musgo, ruina))
	return img


const SUELO_V4: Dictionary = {
	"tinte_hierba": Vector3(0.60, 0.66, 0.42), "contraste_hierba": 0.22, "sat_hierba": 0.74,
	"relieve_hierba_tex": 0.18, "relieve_hierba_k": 0.14, "macro_hierba": 0.55, "macro_escala": 0.6,
	"macro_oscuro": Vector3(0.84, 0.92, 0.82), "macro_claro": Vector3(1.06, 1.05, 0.90),
	"zonas_fuerza": 0.0, "sendero_tierra": 0.0, "fuerza_corro": 0.0,
	"mezcla_hierba": 0.0, "dureza": 0.22,
	"manta_bosque_activa": false,
}


# ---------------------------------------------------------------------------------------------------------------------
#  Hierba
# ---------------------------------------------------------------------------------------------------------------------

func _v4_hierba() -> void:
	_hierba_v4 = load(V4 + "v4_hierba.gd").new()
	_hierba_v4.name = "HierbaV4"
	_hierba_v4.brillo = 0.92
	_hierba_v4.albedos_eow = false
	_hierba_v4.color_base = Color(0.25, 0.36, 0.19)
	_hierba_v4.color_punta = Color(0.43, 0.53, 0.27)
	_hierba_v4.atlas_tarjetas = ""
	_hierba_v4.densidad = 22.0
	_hierba_v4.flores_por_unidad = 0.03
	_hierba_v4.semilla = 512203
	_hierba_v4.casilla = S
	add_child(_hierba_v4)
	_hierba_v4.sembrar(Rect2(0, 0, _lado * S, _lado * S), ALTO, _peso_hierba_v4, true, _alto_hierba_v4)
	_hierba_v4.set_estado(Mundo3D.textura_estados(), _tex_pisado, S, float(_lado))
	_hierba_v4.poner_recibe_sombra(true)
	_hierba_v4.set_radio(4)
	_hierba_v4.actualizar(_jugador.position, true)


func _peso_hierba_v4(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var c := Vector2i(floori(x / S), floori(z / S))
	if not _en_mapa(c) or not ".,".contains(_letra(c)) or Terreno3D.altura_en(c) != 0:
		return 0.0
	for r in _rocas:
		if p.distance_to(Vector2(r.x, r.y)) < r.z * 0.8:
			return 0.0
	var manchas := _vruido(p / 4.0, 821)
	var peso := lerpf(0.16, 0.85, smoothstep(0.22, 0.76, manchas))
	# Bajo las copas hay menos hierba (humus); junto al agua, casi ninguna (arena).
	for a in _arboles:
		var d := p.distance_to(Vector2(a.x, a.y))
		if d < a.z * 0.7:
			peso *= lerpf(0.25, 1.0, smoothstep(0.8, a.z * 0.7, d))
	peso *= smoothstep(1.0, 2.6, _dist_agua(p))
	return peso * smoothstep(0.58, 1.45, _dist_senda(p))


func _alto_hierba_v4(x: float, z: float) -> float:
	var p := Vector2(x, z)
	# Más alta lejos del sendero y en las manchas; corta en la orla del camino.
	return lerpf(0.25, 0.58, _vruido(p / 3.4, 823)) * lerpf(0.45, 1.0, smoothstep(0.8, 3.2, _dist_senda(p)))


# ---------------------------------------------------------------------------------------------------------------------
#  Luz de tarde
# ---------------------------------------------------------------------------------------------------------------------

func _luz_tarde() -> void:
	_luz_base = {
		"color": _sol.light_color, "energia": _sol.light_energy,
		"niebla": _env.fog_enabled, "niebla_modo": _env.fog_mode, "niebla_color": _env.fog_light_color, "niebla_dens": _env.fog_density,
		"niebla_ini": _env.fog_depth_begin, "niebla_fin": _env.fog_depth_end, "niebla_sol": _env.fog_sun_scatter, "niebla_cielo": _env.fog_sky_affect,
	}
	# El sol de siempre NO se toca: con el piloto encendido solo alumbra la capa 2 (el agua, su lecho y lo sumergido del suelo).
	# La tierra recibe un sol nuevo, el de la tarde, que solo alumbra la capa 1. Ver `_repartir_capas_de_luz`.
	_repartir_capas_de_luz()
	_sol_tarde = DirectionalLight3D.new()
	_sol_tarde.name = "SolDeTarde"
	_sol_tarde.rotation_degrees = SOL_GIRO
	_sol_tarde.light_color = SOL_COLOR
	_sol_tarde.light_energy = SOL_ENERGIA
	_sol_tarde.light_cull_mask = 0xFFFFF & ~CAPA_SOLO_AGUA
	_sol_tarde.shadow_enabled = true
	_sol_tarde.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sol_tarde.directional_shadow_max_distance = 44.0
	_sol_tarde.light_angular_distance = 2.5
	_sol_tarde.shadow_blur = 2.0
	add_child(_sol_tarde)


## Capas de luz. Capa 2 (solo el sol de siempre): la lámina de agua (AguaFisica, que crea mallas mientras la simulación corre), el lecho, sus
## adornos, las faldas del cauce, los cantos de la orilla y todo lo que queda entero bajo el nivel del agua. Capas 1 y 2 (los dos soles; el shader
## del suelo elige por fragmento): todo lo que lleva el material del suelo, porque la orilla natural tiene una parte seca y otra sumergida.
const NODOS_DE_AGUA: Array[String] = ["AguaFisica", "lecho_rio", "adornos_lecho_rio", "BordesAgua", "OrillaCantos"]
const CAPA_SOLO_AGUA: int = 1 << (CAPA_AGUA - 1)
const CAPA_SUELO: int = 1 | CAPA_SOLO_AGUA

func _material_de(g: GeometryInstance3D) -> Material:
	if g.material_override != null:
		return g.material_override
	if g is MeshInstance3D and (g as MeshInstance3D).mesh != null and (g as MeshInstance3D).mesh.get_surface_count() > 0:
		return (g as MeshInstance3D).get_active_material(0)
	if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null and (g as MultiMeshInstance3D).multimesh.mesh != null:
		return (g as MultiMeshInstance3D).multimesh.mesh.surface_get_material(0)
	return null


func _mallas_de_agua() -> Array:
	var res: Array = []
	for nombre in NODOS_DE_AGUA:
		var nodo := get_node_or_null(nombre)
		if nodo == null:
			continue
		if nodo is GeometryInstance3D:
			res.append(nodo)
		res.append_array(nodo.find_children("*", "GeometryInstance3D", true, false))
	return res


func _repartir_capas_de_luz() -> void:
	var cuenta := [0, 0]
	for g in _mallas_de_agua():
		(g as GeometryInstance3D).layers = CAPA_SOLO_AGUA
		cuenta[0] += 1
	for n in get_children():
		if n == _v4 or n == _atm or n == _hierba_v4 or n == _hierba_base or n == _props or NODOS_DE_AGUA.has(String(n.name)):
			continue
		var lista: Array = n.find_children("*", "GeometryInstance3D", true, false)
		if n is GeometryInstance3D:
			lista.append(n)
		for obj in lista:
			var g := obj as GeometryInstance3D
			if _material_de(g) == _mat_suelo:
				g.layers = CAPA_SUELO
				cuenta[1] += 1
			elif n.get_parent() == self and n is GeometryInstance3D and (g.global_transform * g.get_aabb()).end.y < ALTO_AGUA - 0.3:
				g.layers = CAPA_SOLO_AGUA       # el fondo del cauce
				cuenta[0] += 1
	# También las piezas del propio piloto y del agua que llevan el material del suelo.
	for obj in find_children("*", "GeometryInstance3D", true, false):
		var g := obj as GeometryInstance3D
		if g.layers != CAPA_SUELO and _material_de(g) == _mat_suelo:
			g.layers = CAPA_SUELO
			cuenta[1] += 1
	print("V4: capas de luz: %d mallas de agua, %d de suelo" % cuenta)


## La simulación crea láminas nuevas al llenar y vaciar: se pasan a la capa del agua según aparecen.
var _cuenta_agua := 0
func _vigilar_capa_agua() -> void:
	_cuenta_agua += 1
	if _cuenta_agua % 15 != 0:
		return
	var agua := get_node_or_null("AguaFisica")
	if agua == null:
		return
	for g in agua.find_children("*", "GeometryInstance3D", true, false):
		if (g as GeometryInstance3D).layers != CAPA_SOLO_AGUA:
			(g as GeometryInstance3D).layers = CAPA_SOLO_AGUA


## La bruma es de profundidad: en la cámara ORTO (lejos del suelo) lo velaría todo, así que solo va en perspectiva.
func fijar_modo(nuevo: int, nuevo_preset: int = 0) -> void:
	super.fijar_modo(nuevo, nuevo_preset)
	if _sol_tarde != null and piloto_activo:
		_env.fog_enabled = cp_modo != Modo.ORTO


func _aplicar_luz(si: bool) -> void:
	_sol_tarde.visible = si
	# Con el piloto, el sol de siempre solo sombrea el agua: le basta una cascada.
	if not _luz_base.has("modo_sombra"):
		_luz_base["modo_sombra"] = _sol.directional_shadow_mode
	_sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if si else _luz_base["modo_sombra"]
	_sol.light_cull_mask = CAPA_SOLO_AGUA if si else 0xFFFFF
	if si:
		_env.fog_enabled = cp_modo != Modo.ORTO
		_env.fog_mode = Environment.FOG_MODE_DEPTH
		_env.fog_light_color = Color(COLOR_BRUMA.x, COLOR_BRUMA.y, COLOR_BRUMA.z)
		_env.fog_density = 0.55
		_env.fog_depth_begin = 24.0
		_env.fog_depth_end = 95.0
		_env.fog_sun_scatter = 0.0
		_env.fog_sky_affect = 1.0
	else:
		_env.fog_enabled = _luz_base["niebla"]
		_env.fog_mode = _luz_base["niebla_modo"]
		_env.fog_light_color = _luz_base["niebla_color"]
		_env.fog_density = _luz_base["niebla_dens"]
		_env.fog_depth_begin = _luz_base["niebla_ini"]
		_env.fog_depth_end = _luz_base["niebla_fin"]
		_env.fog_sun_scatter = _luz_base["niebla_sol"]
		_env.fog_sky_affect = _luz_base["niebla_cielo"]


# ---------------------------------------------------------------------------------------------------------------------
#  Atmósfera: rayos de sol, motas de polvo, luciérnagas y la luz del petroglifo
# ---------------------------------------------------------------------------------------------------------------------

func _atmosfera() -> void:
	_atm = Node3D.new()
	_atm.name = "AtmosferaV4"
	add_child(_atm)
	# Dirección en la que viaja la luz del sol de la tarde.
	var base := Basis.from_euler(Vector3(deg_to_rad(SOL_GIRO.x), deg_to_rad(SOL_GIRO.y), 0.0))
	var dir := -base.z
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [x, z (casillas), ancho (u), fuerza, cuántos]
	for d in [[17.0, 5.2, 1.5, 0.55, 1], [6.0, 23.0, 1.4, 0.50, 1], [23.5, 18.5, 1.6, 0.48, 1],
			[25.0, 5.8, 1.3, 0.45, 1], [4.4, 9.0, 1.5, 0.50, 1]]:
		for k in int(d[4]):
			var pie2 := Vector2(d[0], d[1]) * S + Vector2(_rng.randf_range(-1.8, 1.8), _rng.randf_range(-1.8, 1.8))
			var pie := Vector3(pie2.x, _y_suelo(pie2) - 0.3, pie2.y)
			var largo := _rng.randf_range(15.0, 21.0)
			var arriba := pie - dir * largo
			var ancho := float(d[2]) * _rng.randf_range(0.7, 1.2)
			var semilla := _rng.randf()
			for giro in 3:
				var eje := Vector3.UP.rotated(dir, PI * float(giro) / 3.0 + semilla)
				var lado := dir.cross(eje).normalized() * ancho * 0.5
				var normal := lado.cross(dir).normalized()
				for v in [[arriba - lado, Vector2(0, 0)], [arriba + lado, Vector2(1, 0)], [pie + lado, Vector2(1, 1)], [arriba - lado, Vector2(0, 0)], [pie + lado, Vector2(1, 1)], [pie - lado, Vector2(0, 1)]]:
					st.set_normal(normal)
					st.set_uv(v[1])
					st.set_color(Color(semilla, float(d[3]), 0.0))
					st.add_vertex(v[0])
	var rayos := MeshInstance3D.new()
	rayos.name = "RayosDeSol"
	rayos.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load(V4 + "v4_rayo.gdshader")
	mat.set_shader_parameter("ruido", _tex_ruido)
	rayos.material_override = mat
	rayos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_atm.add_child(rayos)
	# Motas de polvo y polen a contraluz: siguen a la jugadora.
	_motas = GPUParticles3D.new()
	_motas.name = "Motas"
	_motas.amount = 130
	_motas.lifetime = 9.0
	_motas.preprocess = 9.0
	_motas.visibility_aabb = AABB(Vector3(-20, -4, -20), Vector3(40, 16, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(14.0, 3.2, 14.0)
	pm.direction = Vector3(0.6, 0.15, 0.2)
	pm.spread = 70.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.22
	pm.gravity = Vector3(0.0, -0.01, 0.0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.turbulence_noise_scale = 2.5
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.0))
	curva.add_point(Vector2(0.2, 1.0))
	curva.add_point(Vector2(0.8, 1.0))
	curva.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = curva
	pm.alpha_curve = ct
	_motas.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var mq := StandardMaterial3D.new()
	mq.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mq.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mq.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mq.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mq.vertex_color_use_as_albedo = true
	mq.albedo_color = Color(1.0, 0.86, 0.58, 0.55)
	mq.albedo_texture = _textura_punto()
	mq.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mq.distance_fade_min_distance = 1.2
	mq.distance_fade_max_distance = 3.5
	q.material = mq
	_motas.draw_pass_1 = q
	_atm.add_child(_motas)
	# Luciérnagas del santuario y la luz del petroglifo: el único verde azulado de la escena, que tira de la vista hacia el altar.
	var centro := ALTAR * S
	var alto := ALTO + 2.0 * Terreno3D.ALTO_NIVEL
	var luz := OmniLight3D.new()
	luz.name = "LuzPetroglifo"
	luz.light_color = Color(0.35, 0.95, 0.78)
	luz.light_energy = 0.55
	luz.omni_range = 4.6
	luz.omni_attenuation = 1.4
	luz.shadow_enabled = false
	luz.position = Vector3(centro.x, alto + 1.0, centro.y - 0.6)
	_atm.add_child(luz)
	var bichos := GPUParticles3D.new()
	bichos.name = "Luciernagas"
	bichos.amount = 12
	bichos.lifetime = 7.0
	bichos.preprocess = 7.0
	bichos.position = Vector3(centro.x, alto + 1.3, centro.y - 0.4)
	var pb := ParticleProcessMaterial.new()
	pb.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pb.emission_sphere_radius = 3.6
	pb.direction = Vector3(0, 1, 0)
	pb.spread = 180.0
	pb.initial_velocity_min = 0.08
	pb.initial_velocity_max = 0.3
	pb.gravity = Vector3.ZERO
	pb.turbulence_enabled = true
	pb.turbulence_noise_strength = 0.8
	pb.turbulence_noise_scale = 1.6
	pb.alpha_curve = ct
	pb.scale_min = 0.5
	pb.scale_max = 1.5
	bichos.process_material = pb
	var qb := QuadMesh.new()
	qb.size = Vector2(0.075, 0.075)
	var mb := mq.duplicate() as StandardMaterial3D
	mb.albedo_color = Color(0.9, 3.2, 2.4, 1.0)
	qb.material = mb
	bichos.draw_pass_1 = qb
	_atm.add_child(bichos)


func _textura_punto() -> ImageTexture:
	var n := 32
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length() / (n * 0.5)
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)


func _process(delta: float) -> void:
	super._process(delta)
	_vigilar_capa_agua()
	if _motas != null and _jugador != null and piloto_activo:
		_motas.position = _jugador.position + Vector3(0.0, 2.2, 0.0)


# ---------------------------------------------------------------------------------------------------------------------
#  Solidez: troncos, rocas y muros
# ---------------------------------------------------------------------------------------------------------------------

func _tronco_solido(p: Vector3, radio: float) -> void:
	_cilindro_solido(p, maxf(radio, 0.28), 3.0)


func _cilindro_solido(p: Vector3, radio: float, alto: float) -> void:
	var forma := CylinderShape3D.new()
	forma.radius = maxf(radio, 0.2)
	forma.height = maxf(alto, 0.4)
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = Terreno3D.CAPA_SOLIDO
	cuerpo.collision_mask = 0
	cuerpo.position = p + Vector3.UP * forma.height * 0.5
	var col := CollisionShape3D.new()
	col.shape = forma
	cuerpo.add_child(col)
	_cuerpos.add_child(cuerpo)


func _refrescar_solidez(revision: int) -> void:
	await get_tree().physics_frame
	if revision == _rev_solidez:
		if Terreno3D.fuente is Terreno3D.FuenteNodos:
			(Terreno3D.fuente as Terreno3D.FuenteNodos).reconstruir()
		_registrar_monticulos(piloto_activo)
		_registrar_bloqueos(piloto_activo)


## El laboratorio decide por casillas dónde se puede estar: cada cuerpo del piloto añade su huella circular a las casillas que toca.
func _registrar_bloqueos(activos: bool) -> void:
	for c in _bloqueos:
		_bloqueadas.erase(c)
		if _bloqueos[c] == null:
			Terreno3D.huellas.erase(c)
		else:
			Terreno3D.huellas[c] = _bloqueos[c]
	_bloqueos.clear()
	if not activos or not Terreno3D.fuente is Terreno3D.FuenteCasillas:
		return
	for cuerpo in _cuerpos.get_children():
		var forma := (cuerpo.get_child(0) as CollisionShape3D).shape as CylinderShape3D
		var p: Vector3 = cuerpo.position
		var radio := forma.radius
		var c0 := Vector2i(floori((p.x - radio) / S), floori((p.z - radio) / S))
		var c1 := Vector2i(floori((p.x + radio) / S), floori((p.z + radio) / S))
		for z in range(c0.y, c1.y + 1):
			for x in range(c0.x, c1.x + 1):
				var c := Vector2i(x, z)
				if not _en_mapa(c) or (_bloqueadas.has(c) and not _bloqueos.has(c)):
					continue
				if not _bloqueos.has(c):
					_bloqueos[c] = (Terreno3D.huellas[c] as Array).duplicate() if Terreno3D.huellas.has(c) else null
					Terreno3D.huellas[c] = (Terreno3D.huellas[c] as Array).duplicate() if Terreno3D.huellas.has(c) else []
				_bloqueadas[c] = true
				(Terreno3D.huellas[c] as Array).append(Vector3(p.x, p.z, radio))


# ---------------------------------------------------------------------------------------------------------------------
#  Alternar, visitar y rótulo
# ---------------------------------------------------------------------------------------------------------------------

func poner_piloto(si: bool) -> void:
	piloto_activo = si
	_v4.visible = si
	if _atm != null:
		_atm.visible = si
	for n in _ocultos:
		if is_instance_valid(n):
			n.visible = not si
	if _suelo_base.is_empty():
		for k in SUELO_V4:
			_suelo_base[k] = _mat_suelo.get_shader_parameter(k)
	_mat_suelo.shader = _shader_v4 if si else _shader_base
	for k in SUELO_V4:
		_mat_suelo.set_shader_parameter(k, SUELO_V4[k] if si else _suelo_base[k])
	_mat_suelo.set_shader_parameter("v4_fuerza", 1.0 if si else 0.0)
	_mat_suelo.set_shader_parameter("v4_sombra", SOMBRA_SUELO)
	_mat_suelo.set_shader_parameter("v4_y_agua", ALTO_AGUA)
	_mat_suelo.set_shader_parameter("v4_hacia_sol", Basis.from_euler(SOL_GIRO * PI / 180.0).z.normalized())
	for n in _mat_cajas:
		(n as MeshInstance3D).material_override = _mat_tierra_oscura() if si else _mat_cajas[n]
	for e in _materiales_escalera:
		(e[0] as MeshInstance3D).set_surface_override_material(e[1], e[3] if si else e[2])
	_hierba_base.visible = not si
	_hierba_v4.visible = si
	_hierba = _hierba_v4 if si else _hierba_base
	_aplicar_luz(si)
	_registrar_monticulos(si)
	_registrar_bloqueos(si)
	for cuerpo in _cuerpos.get_children():
		(cuerpo as StaticBody3D).collision_layer = Terreno3D.CAPA_SOLIDO if si else 0
	_rev_solidez += 1
	call_deferred("_refrescar_solidez", _rev_solidez)
	_rotulo_v4.text = ("PILOTO DE ARTE V4 · tarde dorada" if si else "BASE · laboratorio sin vestir") + "\nCtrl+F1 comparar · Ctrl+1..7 visitar · Ins cámara · Esc cursor"


var _tierra_oscura: StandardMaterial3D
func _mat_tierra_oscura() -> StandardMaterial3D:
	if _tierra_oscura == null:
		_tierra_oscura = StandardMaterial3D.new()
		_tierra_oscura.albedo_color = Color(0.13, 0.10, 0.075)
		_tierra_oscura.roughness = 1.0
	return _tierra_oscura


func _rotulo() -> void:
	var capa := CanvasLayer.new()
	capa.name = "HudPilotoV4"
	capa.layer = 46
	add_child(capa)
	_rotulo_v4 = Label.new()
	_rotulo_v4.position = Vector2(18, 246)
	_rotulo_v4.add_theme_font_size_override("font_size", 16)
	_rotulo_v4.add_theme_color_override("font_shadow_color", Color.BLACK)
	_rotulo_v4.add_theme_constant_override("shadow_offset_x", 2)
	_rotulo_v4.add_theme_constant_override("shadow_offset_y", 2)
	capa.add_child(_rotulo_v4)


func visitar(indice: int) -> void:
	var vista: Array = VISTAS[indice % VISTAS.size()]
	var p := Terreno3D.centro_de(vista[0], Terreno3D.y_pies(vista[0]))
	_jugador.position = p
	var lanzador := get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	if lanzador != null and lanzador.jugador != null:
		lanzador.jugador.position = p
	_giro_cam = vista[1]
	_camara_salto = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.ctrl_pressed:
		if event.keycode == KEY_F1:
			poner_piloto(not piloto_activo)
			get_viewport().set_input_as_handled()
			return
		elif event.keycode >= KEY_1 and event.keycode <= KEY_7:
			visitar(int(event.keycode - KEY_1))
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)
