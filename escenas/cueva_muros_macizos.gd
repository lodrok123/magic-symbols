extends RefCounted
## MUROS MACIZOS Y ANCLAJE DE LA COPIA DE LA CUEVA (29/12/2026, Pablo: «muros macizos que hagan de pared sin huecos» y «que no haya objetos levitando o sin anclar a su
## posición lógica»). Lo usa escenas/cueva_terrafina_concepto.gd; solo aspecto: las casillas `#` ya bloquean y los cuerpos de las rocas (hechizos, cámara) se quedan.
##
## NÚCLEO: las paredes del modo «homogeneo» (presentacion/paredes_lostcave.gd) son rocas sueltas, y los tabiques, tres lajas de pie por casilla: entre ellas se veía el
## otro lado. `nucleo` hace UNA malla cerrada de roca con todas las casillas `#` a 3 o menos del suelo. Los tabiques se quedan solo con ella (`esconder_lajas`); en los
## muros gruesos, las rocas asoman por encima como relieve. Bajo las gradas de piloto_cueva_v2/v3 sube hasta su base: tampoco flotan.

const TINTE = preload("res://presentacion/tinte_piedra_3d.gd")
const N: int = 4                          ## trozos por casilla
const FILAS: int = 5                      ## trozos de alto de cada cara
const ANILLO: int = 3                     ## casillas de muro con núcleo, contando desde el suelo
const ALTO_TABIQUE: float = 1.9           ## u (la jugadora mide 1): menos que las lajas (3,3), que tapaban el pasillo de detrás
const ALTO_MURO: float = 2.1              ## u; las rocas miden 2,8 y asoman
const ALTO_FONDO: float = 3.4             ## u bajo la segunda grada (su base va a 3,05)
const METIDO: float = 0.03                ## u: lo mínimo que la cara queda dentro de su casilla (nunca invade el suelo)
const RELIEVE: float = 0.16               ## u: lo que además entra la roca, según el ruido
const LAJA: String = "lost_totemrock_a"
const ROCA: String = "res://arte/lostcave/piezas/lost_stonearray_c.tscn"
const TEXTURAS: Array = ["res://arte/lostcave/texturas/suelo_lc_roca.png", "res://arte/meshy/piezas/cueva_pared_0.jpg"]     ## la segunda, sin el pack
const COLOR_MUROS: Color = Color(0.74, 0.77, 0.82)      ## MUROS_TINTE de piloto_cueva_v2.gd
const CAPA_MUROS: int = 5                 ## la de piloto_cueva_v1.gd (luz de contorno)

var mapa: PackedStringArray
var _alto: Dictionary = {}                ## casilla # -> alto del núcleo
var _ruido := FastNoiseLite.new()


func _init(p_mapa: PackedStringArray) -> void:
	mapa = p_mapa
	_ruido.seed = 2912
	_ruido.frequency = 0.45
	for y in mapa.size():
		for x in mapa[y].length():
			var c := Vector2i(x, y)
			if solido(c):
				var h: float = _alto_de(c)
				if h > 0.0:
					_alto[c] = h


func solido(c: Vector2i) -> bool:
	return c.y < 0 or c.y >= mapa.size() or c.x < 0 or c.x >= mapa[c.y].length() or mapa[c.y][c.x] == "#" or mapa[c.y][c.x] == " "


## `#` con suelo a los dos lados opuestos (la misma cuenta que paredes_lostcave.gd).
func es_tabique(c: Vector2i) -> bool:
	return solido(c) and ((not solido(c + Vector2i.LEFT) and not solido(c + Vector2i.RIGHT)) or (not solido(c + Vector2i.UP) and not solido(c + Vector2i.DOWN)))


func _alto_de(c: Vector2i) -> float:
	if es_tabique(c):
		return ALTO_TABIQUE
	var d: int = 99
	for j in range(-ANILLO, ANILLO + 1):
		for i in range(-ANILLO, ANILLO + 1):
			if not solido(c + Vector2i(i, j)):
				d = mini(d, maxi(absi(i), absi(j)))
	if d > ANILLO:
		return 0.0
	return ALTO_FONDO if d == ANILLO and range(-1, 2).any(func(k: int) -> bool: return not solido(c + Vector2i(k, 3)) or not solido(c + Vector2i(3, k)) or not solido(c + Vector2i(-3, k))) else ALTO_MURO


## Punto de la malla: esquina (i, j) de la cuadrícula fina, a la fracción `t` del alto. Depende solo del sitio, así que las casillas vecinas casan sin rendija.
func _punto(i: int, j: int, t: float) -> Vector3:
	var paso: float = Terreno3D.casilla / float(N)
	var der: int = 0
	var aba: int = 0
	var libre: bool = false
	var alto: float = 99.0
	for dy in [-1, 0]:
		for dx in [-1, 0]:
			var c := Vector2i(floori(float(i + (0 if dx == 0 else -1)) / N), floori(float(j + (0 if dy == 0 else -1)) / N))
			var s: bool = solido(c)
			der += (1 if dx == 0 else -1) * int(s)
			aba += (1 if dy == 0 else -1) * int(s)
			libre = libre or not s
			if _alto.has(c):
				alto = minf(alto, _alto[c])
	if alto > 90.0:
		alto = ALTO_MURO
	var x: float = i * paso
	var z: float = j * paso
	var cima: float = alto + 0.22 * _ruido.get_noise_2d(x * 1.7, z * 1.7) - (0.16 if libre else 0.0)
	var y: float = cima * t
	if libre:
		var entra: float = _entra(x, y, z, t)
		x += signf(der) * entra
		z += signf(aba) * entra
	return Vector3(x, Terreno3D.alto_suelo - 0.05 + y, z)


## Cuánto queda la cara de la roca por dentro del borde de su casilla.
func _entra(x: float, y: float, z: float, t: float) -> float:
	return METIDO + RELIEVE * clampf(0.5 + _ruido.get_noise_3d(x * 2.0, y * 2.0, z * 2.0), 0.0, 1.0) + 0.10 * t * t


func malla() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)                 # caras planas: roca facetada
	for c: Vector2i in _alto:
		var i0: int = c.x * N
		var j0: int = c.y * N
		for j in N:
			for i in N:
				_cuadro(st, _punto(i0 + i, j0 + j, 1.0), _punto(i0 + i + 1, j0 + j, 1.0), _punto(i0 + i + 1, j0 + j + 1, 1.0), _punto(i0 + i, j0 + j + 1, 1.0), 1.0, 1.0, 1)
		for lado in [[Vector2i.DOWN, 0, N, 1, 0], [Vector2i.UP, N, 0, -1, 0], [Vector2i.RIGHT, N, N, 0, -1], [Vector2i.LEFT, 0, 0, 0, 1]]:
			if _alto.has(c + lado[0]):            # también se cierra por detrás, donde acaba el macizo
				continue
			for k in N:
				var a := Vector2i(i0 + lado[1] + lado[3] * k, j0 + lado[2] + lado[4] * k)
				var b := a + Vector2i(lado[3], lado[4])
				for f in FILAS:
					var t0: float = float(f) / FILAS
					var t1: float = float(f + 1) / FILAS
					_cuadro(st, _punto(a.x, a.y, t1), _punto(b.x, b.y, t1), _punto(b.x, b.y, t0), _punto(a.x, a.y, t0), t1, t0, 2 if lado[3] == 0 else 0)
	st.generate_normals()
	return st.commit()


## Dos triángulos a-b-c-d (a favor de las agujas vistos desde fuera). `eje`: hacia dónde mira (0 z, 1 arriba, 2 x), para proyectar la textura. La base, más oscura.
func _cuadro(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, t_ab: float, t_cd: float, eje: int) -> void:
	for v in [[a, t_ab], [b, t_ab], [c, t_cd], [a, t_ab], [c, t_cd], [d, t_cd]]:
		var p: Vector3 = v[0]
		var k: float = lerpf(0.55, 1.0, v[1])
		st.set_color(Color(k, k, k))
		st.set_uv((Vector2(p.x, p.z) if eje == 1 else Vector2(p.x, -p.y) if eje == 0 else Vector2(p.z, -p.y)) / (Terreno3D.casilla * 2.0))
		st.add_vertex(p)


## La roca del suelo del pack, con el tono y el brillo medios de las rocas de las paredes, en el material común (el que se abre alrededor de la jugadora).
func material(reglas: Node, calida: float) -> Material:
	var m := StandardMaterial3D.new()
	m.roughness = 1.0
	m.vertex_color_use_as_albedo = true
	for ruta in TEXTURAS:
		if ResourceLoader.exists(ruta) or FileAccess.file_exists(ruta):
			m.albedo_texture = reglas.call("_textura", ruta) as Texture2D
			break
	if m.albedo_texture == null:
		m.albedo_color = Color(0.40, 0.37, 0.33)
		return Ocluso3D.convertir(m)
	var mia: Color = TINTE.media(m.albedo_texture)
	var suya: Color = mia
	if ResourceLoader.exists(ROCA):
		var r: Node = (load(ROCA) as PackedScene).instantiate()
		for mi in r.find_children("*", "MeshInstance3D", true, false):
			var mr: StandardMaterial3D = (mi as MeshInstance3D).get_active_material(0) as StandardMaterial3D
			if mr != null and mr.albedo_texture != null:
				suya = TINTE.media(mr.albedo_texture) * mr.albedo_color
				break
		r.free()
	var g: Color = TINTE.ganancia(suya, TINTE.PIEDRA_CARA, calida)
	var k: Callable = func(de: float, a: float, por: float, t: float) -> float: return clampf(a * por / maxf(de, 0.02), 0.2, 2.5) * t
	m.albedo_color = Color(k.call(mia.r, suya.r, g.r, COLOR_MUROS.r), k.call(mia.g, suya.g, g.g, COLOR_MUROS.g), k.call(mia.b, suya.b, g.b, COLOR_MUROS.b))
	return Ocluso3D.convertir(m)


func nucleo(reglas: Node, calida: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "NucleoMuros"
	mi.mesh = malla()
	mi.set_surface_override_material(0, material(reglas, calida))
	mi.set_layer_mask_value(CAPA_MUROS, true)
	return mi


## Las lajas de los tabiques dejan de verse (su cuerpo sigue: para los hechizos y el hueco de la cámara).
func esconder_lajas(raiz: Node) -> int:
	var n: int = 0
	for nd in raiz.find_children("*", "Node3D", true, false):
		if String(nd.scene_file_path).get_file().get_basename() == LAJA and es_tabique(Terreno3D.celda_de((nd as Node3D).global_position)):
			for m in nd.find_children("*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).visible = false
			n += 1
	return n


# ---------------------------------------------------------------------------------------------------------------------
#  Anclaje
# ---------------------------------------------------------------------------------------------------------------------

const HOLGURA: float = 0.04               ## u por encima del suelo que aún cuenta como apoyado
const CUELGAN: Array = ["colgante", "hangingivy"]      ## van en la pared, no en el suelo
const AL_PIE: float = 0.22                ## u: lo que se separa de la pared el centro de una pieza que se metía en ella

## Caja (en el mundo) de lo que se ve de un nodo; sin tamaño si no se ve nada.
static func caja_de(nd: Node3D) -> AABB:
	var caja := AABB()
	for m in nd.find_children("*", "MeshInstance3D", true, false) + ([nd] if nd is MeshInstance3D else []):
		var mi: MeshInstance3D = m as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		caja = a if caja.size == Vector3.ZERO else caja.merge(a)
	return caja


## Hacia la pared más cercana de la casilla: [dirección, distancia del punto a esa cara], o [] si no toca ninguna.
func pared_cerca(p: Vector3) -> Array:
	var c: Vector2i = Terreno3D.celda_de(p)
	var medio: float = Terreno3D.casilla * 0.5
	var q := Vector2(p.x - (c.x + 0.5) * Terreno3D.casilla, p.z - (c.y + 0.5) * Terreno3D.casilla)
	var mejor: Array = []
	for d in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
		if solido(c + d):
			var lejos: float = medio - q.dot(Vector2(d))
			if mejor.is_empty() or lejos < mejor[1] - 0.01:
				mejor = [d, lejos]
	return mejor


## Pega `nd` a la pared `d`: su parte de atrás toca la roca (3 cm dentro, para que no se vea la junta).
func pegar(nd: Node3D, d: Vector2i) -> void:
	var caja: AABB = caja_de(nd)
	var c: Vector2i = Terreno3D.celda_de(nd.global_position)
	var y: float = clampf(caja.get_center().y - Terreno3D.alto_suelo, 0.0, ALTO_TABIQUE)
	var borde: Vector2 = (Vector2(c) + Vector2(0.5, 0.5) + Vector2(d) * 0.5) * Terreno3D.casilla
	var q := Vector2(nd.global_position.x if d.x == 0 else borde.x, nd.global_position.z if d.y == 0 else borde.y)
	var cara: Vector2 = borde + Vector2(d) * (_entra(q.x, y, q.y, y / ALTO_TABIQUE) + 0.03)
	if d.x != 0:
		nd.global_position.x += cara.x - (caja.end.x if d.x > 0 else caja.position.x)
	else:
		nd.global_position.z += cara.y - (caja.end.z if d.y > 0 else caja.position.z)


## Repasa el atrezo del vestido ([nodo, id, casilla]) y las antorchas. Devuelve lo que ha hecho, una línea por pieza.
func anclar(escena: Node, atrezo: Array) -> PackedStringArray:
	var hecho: PackedStringArray = []
	for nd in escena.find_children("*", "Flotador3D", true, false):       # troncos y caja de la cueva de prueba, en casillas de OTRO mapa: aquí caían en medio de un pasillo
		var c: Vector2i = Terreno3D.celda_de((nd as Node3D).global_position)
		if solido(c) or mapa[c.y][c.x] != "~":
			hecho.append("quitado flotador en %s" % c)
			nd.queue_free()
	for a in atrezo:
		if not is_instance_valid(a[0]):
			continue
		var nd: Node3D = a[0] as Node3D
		var id: String = String(a[1])
		var caja: AABB = caja_de(nd)
		var con_altura: bool = absf(nd.global_position.y - Terreno3D.y_pies(a[2])) > 0.01       # `dy=` en el mapa: apilada o puesta ahí a propósito
		if caja.size == Vector3.ZERO or con_altura or solido(a[2]) or id.begins_with("arco_"):              # calcas (sin malla), arcos y lo que el mapa pone EN la pared
			continue
		if solido(Terreno3D.celda_de(nd.global_position)):                    # se metía en el muro, que ahora es macizo: al pie, por el lado de su casilla
			var suya: Vector2i = a[2]
			var lim: float = Terreno3D.casilla * 0.5 - AL_PIE
			var centro := Vector2((suya.x + 0.5) * Terreno3D.casilla, (suya.y + 0.5) * Terreno3D.casilla)
			nd.global_position.x = clampf(nd.global_position.x, centro.x - lim, centro.x + lim)
			nd.global_position.z = clampf(nd.global_position.z, centro.y - lim, centro.y + lim)
			hecho.append("%s fuera del muro en %s" % [id, suya])
			caja = caja_de(nd)
		if CUELGAN.any(func(k: String) -> bool: return id.contains(k)):
			var p: Array = pared_cerca(nd.global_position)
			if p.is_empty():
				hecho.append("quitado %s en %s: colgaba sin pared" % [id, a[2]])
				nd.queue_free()
			else:
				pegar(nd, p[0])
				hecho.append("%s en %s, a su pared" % [id, a[2]])
			continue
		var suelo: float = Terreno3D.y_pies(Terreno3D.celda_de(nd.global_position))
		if caja.position.y > suelo + HOLGURA:
			nd.global_position.y -= caja.position.y - suelo
			hecho.append("%s en %s, bajado %.2f" % [id, a[2], caja.position.y - suelo])
	for nd in escena.find_children("Antorcha_*", "Node3D", true, false):
		var an: Node3D = nd as Node3D
		var c2: Vector2i = Terreno3D.celda_de(an.global_position)
		var off := Vector2(an.global_position.x / Terreno3D.casilla - c2.x - 0.5, an.global_position.z / Terreno3D.casilla - c2.y - 0.5)
		if off.length() < 0.25:
			continue                                                               # de pie, en el centro de su casilla
		var d: Vector2i = Vector2i(int(signf(off.x)), 0) if absf(off.x) > absf(off.y) else Vector2i(0, int(signf(off.y)))
		if solido(c2 + d):
			pegar(an, d)
			hecho.append("antorcha de %s, a su pared" % c2)
		else:
			hecho.append("OJO antorcha de %s sin pared detrás" % c2)
	return hecho
