extends "res://laboratorios/piloto_cueva/piloto_cueva_v3.gd"
## PILOTO DE ARTE DE LA CUEVA, V4 (7/12/2026). Pablo (chat, 7/12), tras jugar la V3: «Revisa el suelo y revisa las referencias. Aumenta la
## densidad de componentes en la composición». Hereda de la V3 (que sigue igual para comparar) y va sobre el mismo mapa.
##
## LO QUE SE VIO AL REVISAR (capturas de la V3 frente a Tunic, Fae Farm y Kena, las de tablero_referencias.html y las de la cueva):
##   · En las referencias el suelo nunca es un llano: está partido en zonas (paso claro, bordes más oscuros, losas y lajas que asoman) y
##     casi cada rincón tiene algo. En la V3, en la galería y en la mina más de la mitad de la imagen es suelo liso de un solo tono.
##   · El pie de las paredes es una línea limpia: la pared «se posa» sobre el suelo. En las referencias hay un zócalo de piedras,
##     raíces y plantas que hace de transición.
##   · El pozo de la mina deja una mancha casi blanca.
##   · Las piedras al pie de los afloramientos (`pn_mountains_pebble1`, una placa, y `lost_brokenparts`, que parece un ladrillo) desentonan.
##
## QUÉ AÑADE:
##   1 · Zócalo al pie de las paredes: piedras de varios tamaños hundidas, rocas con musgo, raíces, matas y musgo, más denso en los
##       rincones y con huecos (ruido), nunca una fila regular.
##   2 · Viñetas en lo abierto: pequeños grupos (laja que asoma con piedras y musgo, rocas, raíces, setas, cristales, aperos de mina),
##       repartidos con separación mínima, según el tema de cada sala. Todo bajo (≤ 0,6 u) para no tapar a la jugadora.
##   3 · Mina vestida: barriles, cajas, sacos, herramientas y raíles rotos contra las paredes de la mina.
##   4 · Suelo con zonas: más oscuro al pie de las paredes, más claro en el paso, grietas grandes más marcadas.
##   5 · Pozo de la mina más suave y derrubio con piedras de verdad.
##
## Teclas: las de la V1 (Ctrl+F1 piloto / base) y Ctrl+F2 = V4 / V3.

const PN4P := "res://arte/pure_nature/piezas/"
const LC4 := "res://arte/lostcave/piezas/"

## --- 1 · Zócalo ---
const ZOCALO_POR_CASILLA: Vector2i = Vector2i(2, 7)      ## piezas por casilla de suelo junto a la pared (de lo abierto al rincón)
const ZOCALO_HUECOS: float = 0.30                         ## umbral del ruido por debajo del cual la casilla queda sin zócalo
## Rocas: copias pequeñas de la MISMA roca de los muros (Lost Cave), a escala uniforme: derrubio caído de la pared. [ruta, escala mín, máx]
## (las piedras de Pure Nature llevan la cara de arriba verde: se leían como losas de césped)
const ZOCALO_GRANDES: Array = [[LC4 + "lost_stonearray_a.tscn", 0.14, 0.24], [LC4 + "lost_stonearray_b.tscn", 0.16, 0.26],
	[LC4 + "lost_stonearray_c.tscn", 0.35, 0.55]]
const ZOCALO_MEDIAS: Array = [[LC4 + "lost_stonearray_c.tscn", 0.13, 0.28], [LC4 + "lost_stonearray_a.tscn", 0.06, 0.11],
	[LC4 + "lost_stonearray_b.tscn", 0.07, 0.12]]
const RAICES: Array = [PN4P + "pn_fantasyforest_smallroot1.tscn", PN4P + "pn_fantasyforest_smallroot2.tscn", LC4 + "lost_root_d.tscn"]
const MATAS: Array = [LC4 + "lost_wallgrassclump_a.tscn", LC4 + "lost_wallgrassclump_b.tscn", LC4 + "lost_wallgrassclump_c.tscn", LC4 + "lost_fern_a.tscn"]
const RAMITAS: Array = [PN4P + "pn_fantasyforest_branches.tscn"]
## --- 2 · Viñetas ---
const VINETA_SEPARACION: float = 1.15                     ## casillas entre centros de viñeta (más bajo = más denso)
const VINETA_DESDE: float = 0.12                           ## umbral del ruido (zonas sin viñetas: el suelo respira)
## Lajas: losas de Lost Cave hundidas hasta que asoman poco. [ruta, escala mín, máx] (las hexagonales salen blancas en lote y las placas de
## Pure Nature llevan la cara de arriba verde)
const LAJAS: Array = [[LC4 + "lost_stair_d.tscn", 0.40, 0.65], [LC4 + "lost_flatstone_a.tscn", 0.20, 0.32]]
const LAJA_ASOMA: Vector2 = Vector2(0.08, 0.20)            ## u que asoma la laja sobre el suelo
## Setas: en lote salen blancas (la trampa de la V3), así que van como atrezo de verdad (ids del mapa).
const SETITAS: Array = ["lost_smallmushrooms_a", "lost_smallmushrooms_b", "lost_smallmushrooms_c", "lost_groundmushrooms_b"]
## Cristales sueltos: como las setas, atrezo de verdad (en lote salen blancos por la emisión). Pocos: el azul ya pasa de la carta en la charca.
const CRISTALITOS: Array = ["lost_smallcrystals", "lost_singlecrystal_blue_b", "lost_singlecrystal_blue_c", "lost_singlecrystal_blue_d"]
## Temas por sala (nombre de FOCOS): pesos de cada viñeta.
const TEMAS: Dictionary = {
	"boca": {"laja": 3, "rocas": 3, "raices": 2},
	"galeria_oeste": {"laja": 3, "rocas": 2, "raices": 3, "setas": 1},
	"galeria_este": {"laja": 3, "rocas": 2, "raices": 3, "setas": 1},
	"charca": {"rocas": 3, "laja": 2, "setas": 1, "cristal": 1},
	"mina": {"mina": 4, "laja": 2, "rocas": 2},
	"setas": {"setas": 5, "rocas": 2, "raices": 1},
	"este": {"rocas": 3, "laja": 2, "raices": 2, "setas": 1, "cristal": 1},
	"cristales": {"cristal": 4, "rocas": 2, "laja": 1},
	"santuario": {"laja": 4, "rocas": 2, "cristal": 1},
	"santuario_este": {"laja": 3, "rocas": 2, "cristal": 2},
}
## --- 3 · Mina ---
## (los sacos tienen el color a 1 y salen blancos con el brillo; el farol también: fuera)
const MINA_PARED: Array = [
	[LC4 + "lost_barrel.tscn", LC4 + "lost_barrel_a.tscn", LC4 + "lost_brokenbox_b.tscn"],
	[LC4 + "lost_box_a.tscn", LC4 + "lost_brokenbox_a.tscn", LC4 + "lost_barrel_b.tscn"],
	[LC4 + "lost_box_b.tscn", LC4 + "lost_box_c.tscn", LC4 + "lost_pickaxe.tscn"],
	[LC4 + "lost_box_c.tscn", LC4 + "lost_brokenbox_b.tscn", LC4 + "lost_shovel.tscn"],
	[LC4 + "lost_barrel_b.tscn", LC4 + "lost_toolbox.tscn", LC4 + "lost_dynamite_a.tscn"],
]
const MINA_SUELO: Array = [LC4 + "lost_woodenplank.tscn", LC4 + "lost_brokenrail_a.tscn", LC4 + "lost_brokenrail_b.tscn", LC4 + "lost_dynamite_a.tscn"]
const MINA_PARED_PROB: float = 0.45                        ## casillas de pared de la mina con un grupo de aperos
## --- 4 · Suelo con zonas (parámetros del sombreador del suelo; se ven los de partida al arrancar) ---
const SUELO_V4: Dictionary = {"pie_pared": 1.3, "pie_tramos": 0.0, "zona_paso": 0.7, "grietas": 0.7}
## --- 6 · Sombra de contacto (SombraContacto3D, la del bosque) ---
const SOMBRA_ALFA_V4: float = 0.34                         ## opacidad en el centro (la del bosque, SOMBRA_ALFA de la maqueta)
const SOMBRA_COLOR_V4: Color = Color(0.03, 0.04, 0.05)
const SOMBRA_MARGEN: float = 1.3                           ## × la planta del objeto (la mancha asoma por los lados)
const SOMBRA_MIN_ALTO: float = 0.05                        ## u sobre el suelo por debajo de las que no se pone (lo plano)
## --- 5 · Pozo de la mina y derrubio ---
const POZO_MINA: Vector2 = Vector2(34.0, 28.5)             ## casilla del pozo de la mina (POZOS_V3)
## El haz de los pozos (cono del sombreador rayo_cueva), visto desde arriba, deja una mancha casi blanca en el suelo: se baja en todos.
const POZO_HAZ_V4: float = 0.4                            ## × la fuerza del haz
const POZO_MINA_ENERGIA: float = 0.22                      ## × la energía que le da la V3
## Derrubio de la V3 (afloramientos y pozos): copias pequeñas de la roca de los muros en vez de la placa y el ladrillo.
const DERRUBIO_V4: Array = [LC4 + "lost_stonearray_c.tscn", LC4 + "lost_stonearray_a.tscn"]
const DERRUBIO_V4_ESCALA: Dictionary = {"lost_stonearray_c": Vector2(0.10, 0.24), "lost_stonearray_a": Vector2(0.05, 0.09)}
## Tinte de la roca de Pure Nature (sale más clara y cálida que la de Lost Cave).
const ROCA_TINTE: Color = Color(0.84, 0.86, 0.90)

var v4_listo := false
var v4_activo := false
var _v4: Node3D
var _v4_rng := RandomNumberGenerator.new()
var _v4_lotes: Dictionary = {}                     ## ruta -> [xfs, tinte]
var _v4_musgo: Array = []
var _v4_dpared: Dictionary = {}                    ## Vector2i -> casillas a la pared (1 = toca la pared)
var _v4_dagua: Dictionary = {}
var _v4_sala: Dictionary = {}                      ## Vector2i -> nombre de la sala (FOCOS)
var _v4_atrezo: Dictionary = {}                    ## casillas con atrezo del mapa
var _v4_suelo0: Dictionary = {}
var _v4_pozo: SpotLight3D
var _v4_cuenta: Dictionary = {}
var _v4_haces: Dictionary = {}                     ## ShaderMaterial del haz -> fuerza de partida


func _v3_derrubio() -> Array:
	return DERRUBIO_V4


func _v3_derrubio_escala(ruta: String) -> float:
	var r: Vector2 = DERRUBIO_V4_ESCALA.get(ruta.get_file().get_basename(), Vector2.ONE)
	return _v3_rng.randf_range(r.x, r.y)


func _esperar_base() -> void:
	_v4_rng.seed = 71227
	await super._esperar_base()
	if not v3_listo:
		return
	_v4 = Node3D.new()
	_v4.name = "VestidoPilotoCuevaV4"
	add_child(_v4)
	_v4_campos()
	_v4_antes_de_vestir()
	_v4_zocalo()
	_v4_vinetas()
	_v4_mina()
	_v4_volcar()
	_v4_sombras()
	_v4_preparar_suelo()
	print("PilotoCuevaV4: ", _v4_cuenta)
	v4_listo = true
	poner_v4(true)


func poner_piloto(activo: bool) -> void:
	super.poner_piloto(activo)
	if v4_listo:
		poner_v4(activo and v4_activo)
	if _rotulo_pc != null and activo:
		_rotulo_pc.text = "PILOTO DE CUEVA %s\nCtrl+F1 piloto / base · Ctrl+F2 V4 / V3 · Ctrl+1…7 salas · Ins cámara" % ("V4" if v4_activo else "V3")


## Solo lo de la V4 (la V3 queda debajo, encendida).
func poner_v4(activo: bool) -> void:
	if not v4_listo:
		return
	if activo and not piloto_activo:
		super.poner_piloto(true)
	v4_activo = activo
	_v4.visible = activo
	var mat: ShaderMaterial = _pc_lab.get("_mat") as ShaderMaterial
	if mat != null:
		for k in SUELO_V4:
			mat.set_shader_parameter(k, SUELO_V4[k] if activo else _v4_suelo0.get(k))
	if _v4_pozo != null and is_instance_valid(_v4_pozo):
		var e3: float = POZO_ENERGIA * POZO_V3_ENERGIA
		_v4_pozo.light_energy = e3 * (POZO_MINA_ENERGIA if activo else 1.0)
	for m in _v4_haces:
		(m as ShaderMaterial).set_shader_parameter("fuerza", float(_v4_haces[m]) * (POZO_HAZ_V4 if activo else 1.0))
	if _rotulo_pc != null and piloto_activo:
		_rotulo_pc.text = "PILOTO DE CUEVA %s\nCtrl+F1 piloto / base · Ctrl+F2 V4 / V3 · Ctrl+1…7 salas · Ins cámara" % ("V4" if activo else "V3")


func _unhandled_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k != null and k.pressed and not k.echo and k.ctrl_pressed and k.keycode == KEY_F2 and Repertoire.teclas_de_prueba():      # 16/12 (MS-75): no en la demo (CuevaTerraFina hereda de aquí)
		poner_v4(not v4_activo)
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(ev)


# ---------------------------------------------------------------------------------------------------------------------
#  Campos: distancia a la pared y al agua, sala de cada casilla, casillas con atrezo
# ---------------------------------------------------------------------------------------------------------------------

func _v4_vecinas4() -> Array:
	return [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


func _v4_vecinas8() -> Array:
	return [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]


func _v4_campos() -> void:
	var de_pared: Array = []
	var de_agua: Array = []
	for cy in _mapa.size():
		for cx in String(_mapa[cy]).length():
			var c := Vector2i(cx, cy)
			if not _pc_suelo(c):
				continue
			for d in _v4_vecinas8():
				if _en_mapa(c + d) and _letra(c + d) == "#" and not _v4_dpared.has(c):
					_v4_dpared[c] = 1
					de_pared.append(c)
				if _pc_agua(c + d) and not _v4_dagua.has(c):
					_v4_dagua[c] = 1
					de_agua.append(c)
	for par in [[de_pared, _v4_dpared], [de_agua, _v4_dagua]]:
		var cola: Array = par[0]
		var campo: Dictionary = par[1]
		var i := 0
		while i < cola.size():
			var c: Vector2i = cola[i]
			i += 1
			for d in _v4_vecinas4():
				var q: Vector2i = c + d
				if _pc_suelo(q) and not campo.has(q):
					campo[q] = int(campo[c]) + 1
					cola.append(q)
	# Sala: la del foco más cercano por el suelo (búsqueda en anchura desde todos a la vez).
	var cola2: Array = []
	for f in _pc_focos():
		var c0: Vector2i = f[1]
		if _pc_suelo(c0) and not _v4_sala.has(c0):
			_v4_sala[c0] = String(f[0])
			cola2.append(c0)
	var j := 0
	while j < cola2.size():
		var c2: Vector2i = cola2[j]
		j += 1
		for d in _v4_vecinas4():
			var q2: Vector2i = c2 + d
			if _pc_suelo(q2) and not _v4_sala.has(q2):
				_v4_sala[q2] = _v4_sala[c2]
				cola2.append(q2)
	for a in _pc_reglas.get("atrezo"):
		_v4_atrezo[a[2]] = true


## Ganchos para la V5 (en la V4 no hacen nada).
func _v4_antes_de_vestir() -> void:
	pass


func _v4_temas() -> Dictionary:
	return TEMAS


func _v4_vineta_ok(_c: Vector2i) -> bool:
	return true


## Una raíz corta: `hacia` es la dirección de la pared (cero en lo abierto).
func _v4_poner_raiz(lista: Array, q: Vector2, _hacia: Vector2, emin: float, emax: float, hunde: float) -> void:
	_v4_poner(_al_azar(lista), q, _v4_rng.randf_range(emin, emax), hunde)


func _v4_pared(c: Vector2i) -> int:
	return int(_v4_dpared.get(c, 99))


func _v4_agua(c: Vector2i) -> int:
	return int(_v4_dagua.get(c, 99))


## Hacia dónde está la pared desde la casilla `c` (media de las vecinas de muro), normalizado.
func _v4_hacia_pared(c: Vector2i) -> Vector2:
	var v := Vector2.ZERO
	for d in _v4_vecinas8():
		if _en_mapa(c + d) and _letra(c + d) == "#":
			v += Vector2(d).normalized()
	return v.normalized() if v != Vector2.ZERO else Vector2.ZERO


func _v4_libre_en(q: Vector2) -> bool:
	if not _v3_libre(q):
		return false
	var c := Vector2i(int(floor(q.x / Terreno3D.casilla)), int(floor(q.y / Terreno3D.casilla)))
	return not _pc_agua(c)


# ---------------------------------------------------------------------------------------------------------------------
#  Poner piezas (todo en lotes: MultiMesh sin sombra ni cuerpo)
# ---------------------------------------------------------------------------------------------------------------------

## Una pieza en `q` (u, en el plano), girada al azar, a escala `esc` (uniforme: nada de deformar), hundida `hunde` u y con una inclinación
## de hasta `incl` grados.
func _v4_poner(ruta: String, q: Vector2, esc: float, hunde: float = 0.0, incl: float = 0.0, tinte = null) -> void:
	if not _v4_lotes.has(ruta):
		_v4_lotes[ruta] = [[], tinte]
	var b := Basis(Vector3.UP, _v4_rng.randf() * TAU)
	if incl > 0.0:
		var eje := Vector3(_v4_rng.randf_range(-1.0, 1.0), 0.0, _v4_rng.randf_range(-1.0, 1.0)).normalized()
		var ang: float = deg_to_rad(_v4_rng.randf_range(0.0, incl))
		b = Basis(eje, ang) * b
		# Asiento (Pablo, 7/12: «revisa cómo están asentados»): al inclinarla, un borde sube; se hunde lo que sube ese borde para que no quede aire.
		var caja: AABB = _v4_caja(ruta)
		hunde += maxf(caja.size.x, caja.size.z) * 0.5 * esc * sin(ang)
	b = b.scaled(Vector3.ONE * esc)
	(_v4_lotes[ruta][0] as Array).append(Transform3D(b, Vector3(q.x, Terreno3D.alto_suelo - hunde, q.y)))
	var tipo: String = ruta.get_file().get_basename()
	_v4_cuenta[tipo] = int(_v4_cuenta.get(tipo, 0)) + 1


var _v4_cajas: Dictionary = {}


## Caja (AABB) de la pieza a escala 1.
func _v4_caja(ruta: String) -> AABB:
	if not _v4_cajas.has(ruta):
		var caja := AABB()
		if ResourceLoader.exists(ruta):
			var raiz: Node = (load(ruta) as PackedScene).instantiate()
			var mallas: Array = raiz.find_children("*", "MeshInstance3D", true, false)
			if raiz is MeshInstance3D:
				mallas.append(raiz)
			for h in mallas:
				var mi: MeshInstance3D = h as MeshInstance3D
				if mi.mesh != null:
					var bb: AABB = mi.transform * mi.mesh.get_aabb()
					caja = bb if caja.size == Vector3.ZERO else caja.merge(bb)
			raiz.free()
		_v4_cajas[ruta] = caja
	return _v4_cajas[ruta]


## Una roca de la lista [ruta, escala mín, máx], a la escala que toque × `f`.
func _v4_roca(lista: Array, q: Vector2, f: float, hunde: float, incl: float) -> void:
	var r: Array = lista[_v4_rng.randi() % lista.size()]
	_v4_poner(String(r[0]), q, _v4_rng.randf_range(float(r[1]), float(r[2])) * f, hunde, incl, ROCA_TINTE)


## Una pieza de verdad (como las del mapa), movida al nodo de la V4: para las que en lote pierden el material.
func _v4_atrezo_real(id: String, q: Vector2, esc: float) -> void:
	var props: Node3D = get("_props") as Node3D
	var c := Vector2i(int(floor(q.x / Terreno3D.casilla)), int(floor(q.y / Terreno3D.casilla)))
	var centro := Vector2((float(c.x) + 0.5) * Terreno3D.casilla, (float(c.y) + 0.5) * Terreno3D.casilla)
	var t := PackedStringArray(["atrezo", id, str(c.x), str(c.y), "giro=%.1f" % (_v4_rng.randf() * 360.0), "dx=%.3f" % (q.x - centro.x),
		"dz=%.3f" % (q.y - centro.y), "escala=%.2f" % esc, "sombra=no"])
	var antes: int = props.get_child_count()
	call("_atrezo_del_mapa", t)
	if props.get_child_count() > antes:
		props.get_child(props.get_child_count() - 1).reparent(_v4)
		_v4_cuenta[id] = int(_v4_cuenta.get(id, 0)) + 1


func _v4_corro_musgo(q: Vector2, n: int, ancho: float) -> void:
	for _i in n:
		var p := q + Vector2(_v4_rng.randfn(0.0, ancho), _v4_rng.randfn(0.0, ancho * 0.8))
		if _v4_libre_en(p):
			_v4_musgo.append(_v3_xf_musgo(Vector3(p.x, Terreno3D.alto_suelo, p.y)))


func _v4_volcar() -> void:
	var guarda: Node3D = _v2
	_v2 = _v4
	for ruta in _v4_lotes:
		_v2_lote(ruta, _v4_lotes[ruta][0], _v4_lotes[ruta][1], false)
	_v2 = guarda
	var g3: Node3D = _v3
	_v3 = _v4
	_v3_lote_musgo(_v4_musgo)
	_v3 = g3
	for mmi in _v4.find_children("*", "MultiMeshInstance3D", true, false):
		(mmi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_v4_cuenta["musgo"] = _v4_musgo.size()


func _al_azar(lista: Array) -> String:
	return String(lista[_v4_rng.randi() % lista.size()])


# ---------------------------------------------------------------------------------------------------------------------
#  1 · Zócalo al pie de las paredes
# ---------------------------------------------------------------------------------------------------------------------

func _v4_zocalo() -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = 4242
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = 0.18
	var S: float = Terreno3D.casilla
	for c in _v4_dpared:
		if int(_v4_dpared[c]) != 1 or _v2_ocupadas.has(c) or _v3_piezas.has(c):
			continue
		var n: float = ruido.get_noise_2d(float(c.x), float(c.y)) * 0.5 + 0.5
		if n < ZOCALO_HUECOS:
			continue
		var muros := 0
		for d in _v4_vecinas8():
			if _en_mapa(c + d) and _letra(c + d) == "#":
				muros += 1
		var rincon: float = clampf(float(muros - 2) / 4.0, 0.0, 1.0)
		var cuantas: int = int(round(lerpf(float(ZOCALO_POR_CASILLA.x), float(ZOCALO_POR_CASILLA.y), clampf(n * 0.6 + rincon * 0.7, 0.0, 1.0))))
		var hacia: Vector2 = _v4_hacia_pared(c)
		var lado := Vector2(-hacia.y, hacia.x)
		var medio := Vector2((float(c.x) + 0.5) * S, (float(c.y) + 0.5) * S)
		var sala: String = String(_v4_sala.get(c, ""))
		var cerca_agua: bool = _v4_agua(c) <= 1
		for _i in cuantas:
			# Pegado a la pared: de 0,15 a 0,5 casillas del centro hacia ella, repartido a lo largo.
			var q: Vector2 = medio + hacia * S * _v4_rng.randf_range(0.15, 0.5) + lado * S * _v4_rng.randf_range(-0.5, 0.5)
			if not _v4_libre_en(q):
				continue
			var t: float = _v4_rng.randf()
			if t < 0.16:
				_v4_roca(ZOCALO_GRANDES, q + hacia * S * 0.15, 1.0, 0.12, 6.0)
			elif t < 0.48:
				_v4_roca(ZOCALO_MEDIAS, q, 1.0, 0.04, 10.0)
			elif t < 0.60 and sala != "mina":
				_v4_poner_raiz(RAICES, q, hacia, 0.7, 1.1, 0.02)
			elif t < 0.72:
				_v4_poner(_al_azar(MATAS), q, _v4_rng.randf_range(0.8, 1.2), 0.0, 0.0, ORILLA_TINTE if cerca_agua else MASA_TINTE)
			elif t < 0.80:
				_v4_poner(_al_azar(RAMITAS), q, _v4_rng.randf_range(0.5, 0.8), 0.0)
			else:
				_v4_corro_musgo(q, _v4_rng.randi_range(6, 12), 0.18)


# ---------------------------------------------------------------------------------------------------------------------
#  2 · Viñetas en lo abierto
# ---------------------------------------------------------------------------------------------------------------------

func _v4_vinetas() -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = 9090
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = 0.09
	var S: float = Terreno3D.casilla
	var centros: Array = []
	# Candidatas: cada casilla de suelo a 2 o más de la pared, no junto al agua ni a piezas; en orden al azar (reparto de disco de Poisson).
	var cand: Array = []
	for c in _v4_dpared:
		if _v4_pared(c) >= 2 and _v4_agua(c) >= 2 and not _v2_ocupadas.has(c) and not _v3_piezas.has(c) and _v4_vineta_ok(c):
			cand.append(c)
	var diag := {"suelo": 0, "pared<2": 0, "agua<2": 0, "puzle": 0, "pieza": 0, "atrezo": 0}
	for c in _v4_dpared:
		diag["suelo"] += 1
		if _v4_pared(c) < 2: diag["pared<2"] += 1
		elif _v4_agua(c) < 2: diag["agua<2"] += 1
		elif _v2_ocupadas.has(c): diag["puzle"] += 1
		elif _v3_piezas.has(c): diag["pieza"] += 1
		elif _v4_atrezo.has(c): diag["atrezo"] += 1
	print("PilotoCuevaV4: candidatas a viñeta %d de %s" % [cand.size(), diag])
	for i in range(cand.size() - 1, 0, -1):
		var j := _v4_rng.randi_range(0, i)
		var tmp = cand[i]
		cand[i] = cand[j]
		cand[j] = tmp
	var sep: float = VINETA_SEPARACION * S
	for c in cand:
		var n: float = ruido.get_noise_2d(float(c.x), float(c.y)) * 0.5 + 0.5
		if n < VINETA_DESDE:
			continue
		var q := Vector2((float(c.x) + _v4_rng.randf_range(0.2, 0.8)) * S, (float(c.y) + _v4_rng.randf_range(0.2, 0.8)) * S)
		var lejos := true
		for p in centros:
			if (p as Vector2).distance_to(q) < sep:
				lejos = false
				break
		if not lejos:
			continue
		centros.append(q)
		var tema: Dictionary = _v4_temas().get(String(_v4_sala.get(c, "")), {"laja": 2, "rocas": 2})
		_v4_vineta(_v4_elegir(tema), q)
	_v4_cuenta["vinetas"] = centros.size()


func _v4_elegir(pesos: Dictionary) -> String:
	var total := 0
	for k in pesos:
		total += int(pesos[k])
	var r := _v4_rng.randi_range(1, total)
	for k in pesos:
		r -= int(pesos[k])
		if r <= 0:
			return String(k)
	return String(pesos.keys()[0])


func _v4_cerca(q: Vector2, r0: float, r1: float) -> Vector2:
	var ang := _v4_rng.randf() * TAU
	return q + Vector2(cos(ang), sin(ang)) * _v4_rng.randf_range(r0, r1)


func _v4_vineta(tipo: String, q: Vector2) -> void:
	_v4_cuenta["v_" + tipo] = int(_v4_cuenta.get("v_" + tipo, 0)) + 1
	match tipo:
		"laja":
			# Una laja hundida que asoma poco, algo inclinada; piedras y musgo en uno de sus bordes.
			var lj: Array = LAJAS[_v4_rng.randi() % LAJAS.size()]
			var ruta: String = String(lj[0])
			var esc: float = _v4_rng.randf_range(float(lj[1]), float(lj[2]))
			var alto: float = _v2_alto(ruta) * esc
			_v4_poner(ruta, q, esc, maxf(alto - _v4_rng.randf_range(LAJA_ASOMA.x, LAJA_ASOMA.y), 0.0), 3.0, ROCA_TINTE)
			var borde := _v4_cerca(q, 0.6, 0.9)
			for _i in _v4_rng.randi_range(1, 3):
				var p := _v4_cerca(borde, 0.0, 0.4)
				if _v4_libre_en(p):
					_v4_roca(ZOCALO_MEDIAS, p, 0.5, 0.03, 12.0)
			_v4_corro_musgo(borde, _v4_rng.randi_range(5, 10), 0.16)
		"rocas":
			_v4_roca(ZOCALO_MEDIAS, q, 0.9, 0.06, 10.0)
			for _i in _v4_rng.randi_range(2, 3):
				var p := _v4_cerca(q, 0.4, 0.8)
				if _v4_libre_en(p):
					_v4_roca(ZOCALO_MEDIAS, p, 0.45, 0.03, 14.0)
			_v4_corro_musgo(_v4_cerca(q, 0.2, 0.45), _v4_rng.randi_range(6, 12), 0.17)
		"raices":
			# (la raíz larga suelta en medio parecía un palo: en lo abierto solo raíces cortas)
			for _i in _v4_rng.randi_range(2, 3):
				var p := _v4_cerca(q, 0.3, 0.8)
				if _v4_libre_en(p):
					_v4_poner_raiz(RAICES.slice(0, 2), p, Vector2.ZERO, 0.8, 1.1, 0.02)
			var p2 := _v4_cerca(q, 0.4, 0.8)
			if _v4_libre_en(p2):
				_v4_roca(ZOCALO_MEDIAS, p2, 0.5, 0.03, 12.0)
			_v4_corro_musgo(_v4_cerca(q, 0.2, 0.5), _v4_rng.randi_range(4, 8), 0.15)
		"setas":
			for _i in _v4_rng.randi_range(4, 7):
				var p := _v4_cerca(q, 0.0, 0.45)
				if _v4_libre_en(p):
					_v4_atrezo_real(_al_azar(SETITAS), p, _v4_rng.randf_range(0.8, 1.3))
			_v4_corro_musgo(q, _v4_rng.randi_range(6, 10), 0.2)
			var p3 := _v4_cerca(q, 0.4, 0.7)
			if _v4_libre_en(p3):
				_v4_roca(ZOCALO_MEDIAS, p3, 0.5, 0.03, 12.0)
		"cristal":
			_v4_roca(ZOCALO_MEDIAS, q, 0.7, 0.05, 10.0)
			for _i in _v4_rng.randi_range(1, 3):
				var p := _v4_cerca(q, 0.25, 0.5)
				if _v4_libre_en(p):
					_v4_atrezo_real(_al_azar(CRISTALITOS), p, _v4_rng.randf_range(0.9, 1.4))
			_v4_corro_musgo(_v4_cerca(q, 0.2, 0.4), _v4_rng.randi_range(5, 9), 0.15)
		"mina":
			_v4_poner(_al_azar(MINA_SUELO), q, 1.0, 0.0)
			for _i in _v4_rng.randi_range(1, 2):
				var p := _v4_cerca(q, 0.4, 0.8)
				if _v4_libre_en(p):
					_v4_roca(ZOCALO_MEDIAS, p, 0.45, 0.03, 12.0)


# ---------------------------------------------------------------------------------------------------------------------
#  6 · Sombra de contacto (como en el bosque: SombraContacto3D, la mancha suave que usa la maqueta bajo el decorado)
# ---------------------------------------------------------------------------------------------------------------------

## Una mancha oscura y suave bajo cada objeto que la V3 y la V4 ponen en el suelo (rocas, lajas, raíces, setas, cristales, aperos, antorchas).
## No va bajo el musgo (ya lleva el pie oscuro), ni bajo las gradas de los muros, ni bajo lo plano. Un solo MultiMesh.
func _v4_sombras() -> void:
	var cajas: Array = []
	for raiz in [_v3, _v4]:
		for nd in (raiz as Node3D).get_children():
			if nd is MultiMeshInstance3D:
				var mmi: MultiMeshInstance3D = nd as MultiMeshInstance3D
				if String(mmi.name).begins_with("MusgoCueva") or mmi.get_layer_mask_value(CAPA_MUROS) or mmi.multimesh == null or mmi.multimesh.mesh == null:
					continue
				var bb: AABB = mmi.multimesh.mesh.get_aabb()
				for i in mmi.multimesh.instance_count:
					cajas.append((mmi.global_transform * mmi.multimesh.get_instance_transform(i)) * bb)
			elif nd is Node3D and not nd is MeshInstance3D and not nd is Light3D:
				var caja := AABB()
				for h in (nd as Node3D).find_children("*", "MeshInstance3D", true, false):
					var mi: MeshInstance3D = h as MeshInstance3D
					if mi.mesh == null or not mi.visible:
						continue
					var g: AABB = mi.global_transform * mi.mesh.get_aabb()
					caja = g if caja.size == Vector3.ZERO else caja.merge(g)
				if caja.size != Vector3.ZERO:
					cajas.append(caja)
	var xfs: Array = []
	var suelo: float = Terreno3D.alto_suelo
	for c in cajas:
		var caja2: AABB = c
		var alto: float = caja2.end.y - suelo
		var ancho: float = maxf(caja2.size.x, caja2.size.z)
		if alto < SOMBRA_MIN_ALTO or ancho < 0.1:
			continue
		var centro := caja2.get_center()
		var celda := Vector2i(int(floor(centro.x / Terreno3D.casilla)), int(floor(centro.z / Terreno3D.casilla)))
		if _pc_agua(celda):
			continue
		# Las piezas altas y estrechas (antorchas, estalagmitas) no se ensanchan: la mancha es la de su pie.
		var k: float = SOMBRA_MARGEN
		xfs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(caja2.size.x * k, 1.0, caja2.size.z * k)), Vector3(centro.x, suelo + 0.012, centro.z)))
	if xfs.is_empty():
		return
	var mat: ShaderMaterial = SombraContacto3D.material(SOMBRA_ALFA_V4, 0.0)
	mat.set_shader_parameter("color", SOMBRA_COLOR_V4)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = SombraContacto3D.malla(mat)
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi2 := MultiMeshInstance3D.new()
	mmi2.name = "SombrasContactoV4"
	mmi2.multimesh = mm
	mmi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_v4.add_child(mmi2)
	_v4_cuenta["sombras"] = xfs.size()


# ---------------------------------------------------------------------------------------------------------------------
#  3 · Mina vestida
# ---------------------------------------------------------------------------------------------------------------------

func _v4_mina() -> void:
	var S: float = Terreno3D.casilla
	var grupos := 0
	for c in _v4_dpared:
		if int(_v4_dpared[c]) != 1 or String(_v4_sala.get(c, "")) != "mina" or _v2_ocupadas.has(c) or _v3_piezas.has(c):
			continue
		if _v4_rng.randf() > MINA_PARED_PROB:
			continue
		var hacia: Vector2 = _v4_hacia_pared(c)
		var lado := Vector2(-hacia.y, hacia.x)
		var base: Vector2 = Vector2((float(c.x) + 0.5) * S, (float(c.y) + 0.5) * S) + hacia * S * 0.32 + lado * S * _v4_rng.randf_range(-0.3, 0.3)
		var grupo: Array = MINA_PARED[_v4_rng.randi() % MINA_PARED.size()]
		var k := 0
		for ruta in grupo:
			var p: Vector2 = base + lado * (float(k) - 1.0) * 0.55 + hacia * _v4_rng.randf_range(-0.1, 0.1)
			k += 1
			if _v4_libre_en(p):
				_v4_poner(String(ruta), p, 1.0, 0.0)
		grupos += 1
	_v4_cuenta["mina_grupos"] = grupos


# ---------------------------------------------------------------------------------------------------------------------
#  4 y 5 · Suelo con zonas y pozo de la mina
# ---------------------------------------------------------------------------------------------------------------------

func _v4_preparar_suelo() -> void:
	var mat: ShaderMaterial = _pc_lab.get("_mat") as ShaderMaterial
	if mat != null:
		var ver: Array = []
		for k in ["pie_pared", "pie_rincon", "pie_tramos", "zona_paso", "zona_humeda", "zona_calida", "grietas", "contraste_tex", "normal_fuerza",
				"escala", "saturacion", "brillo", "base", "paso_liso", "polvo_juntas"]:
			ver.append("%s=%s" % [k, str(mat.get_shader_parameter(k))])
		print("PilotoCuevaV4: suelo de partida: ", ", ".join(ver))
		for k in SUELO_V4:
			_v4_suelo0[k] = mat.get_shader_parameter(k)
	for nd in _pc.get_children():
		if nd is MeshInstance3D and (nd as MeshInstance3D).material_override is ShaderMaterial:
			var sm: ShaderMaterial = (nd as MeshInstance3D).material_override as ShaderMaterial
			if sm.get_shader_parameter("fuerza") != null and not _v4_haces.has(sm):
				_v4_haces[sm] = float(sm.get_shader_parameter("fuerza"))
	_v4_cuenta["haces"] = _v4_haces.size()
	var S: float = Terreno3D.casilla
	var donde := Vector3(POZO_MINA.x * S, Terreno3D.alto_suelo, POZO_MINA.y * S)
	var mejor := 1e9
	for nd in _pc.get_children():
		if nd is SpotLight3D:
			var p: Vector3 = (nd as SpotLight3D).global_position
			var dd: float = Vector2(p.x - donde.x, p.z - donde.z).length()
			if dd < mejor:
				mejor = dd
				_v4_pozo = nd as SpotLight3D
	if _v4_pozo != null:
		print("PilotoCuevaV4: pozo de la mina %s a %.1f u, energía %.2f" % [_v4_pozo.name, mejor, _v4_pozo.light_energy])


