extends RefCounted
## REVISIÓN DE ARTE DEL BOSQUE EN PERSPECTIVA (5/12/2026). Con la cámara A (perspectiva, cerca del suelo) se ven defectos que la cámara de
## siempre disimula. Revisión pegada por Pablo, en su orden:
##   1. Suelo: las briznas dibujadas hacen remolinos «de pelo» → menos contraste y relieve; la hierba la dan las matas con volumen.
##   2. Manchas: verde amarillento por todas partes, manchas de tamaño parecido → zonas amplias y suaves (frío junto a los pinos, cálido al sol),
##      saturación −20 %.
##   3. Recorrido: entre la protagonista y el enemigo, verde indiferenciado → una franja de hierba aplastada con tierra que asoma.
##   4. Borde del bosque: los pinos acaban a pelo sobre el césped → agujas secas, tierra oscura, raíces, piedras y helechos en grupos desiguales.
##   5. Vegetación: el arbusto casi fluorescente junto a pinos apagados → el arbusto pasa por la paleta de copa; puntas de hierba menos blancas.
##   6. Lectura: la capucha se confunde con el verde → luz de borde suave sobre hombros y cabeza.
##   (El plano gris de los pisos es del laboratorio: lo viste lab_camara_perspectiva_3d.gd.)
##
## NO toca el juego: el suelo de hierba de Meadows lo aceptó Pablo el 2/12 («Me vale así»). Todo son parámetros que por defecto dejan el aspecto de
## siempre (shader del suelo, `verdes_copa_extra`, rim `arriba`). Lo usa el laboratorio de cámara con Mayús+Ins para comparar antes / después.
## Si Pablo lo acepta, se pasa al juego llamando a lo mismo desde la maqueta.
##
## Uso: `ArteBosque.antes_de_montar(maqueta)` ANTES de `super._ready()` (la paleta del arbusto se pone al crear los lotes) y
## `ArteBosque.montar(maqueta, sendero)` después; `ArteBosque.encender(maqueta, true/false)` alterna.

const TablaDecorado = preload("res://presentacion/tabla_decorado_bioma.gd")

## --- 1 y 2 · Suelo ---
const SUELO: Dictionary = {
	"contraste_hierba": 0.45,      ## briznas dibujadas a menos de la mitad de contraste: base tranquila
	"relieve_hierba_tex": 0.55,    ## relieve de la textura (era 1,5)
	"sat_hierba": 0.80,            ## −20 % de saturación
	"macro_escala": 0.35,          ## manchas de tono ~3 veces más anchas
	"macro_hierba": 0.7,
	"macro_oscuro": Vector3(0.84, 0.92, 0.84),     ## verde musgo
	"macro_claro": Vector3(1.08, 1.06, 0.92),
	"zonas_fuerza": 1.0,
	"zona_frio": Vector3(0.80, 0.90, 0.88),        ## junto a los pinos: más frío y algo más oscuro
	"zona_sol": Vector3(1.10, 1.06, 0.82),         ## al sol: un poco de amarillo
	"zona_sendero": Vector3(0.94, 0.91, 0.78),     ## hierba aplastada
	"sendero_tierra": 0.3,                         ## con 0,6 ya era un camino marrón (la revisión pide que no lo sea)
	"orilla_banda": 1.0,                           ## revisión del vídeo, punto 5: el brillo de la orilla solo pegado al agua
}
## Parámetros cuyo valor «de siempre» es 0 (si el material no lo tenía puesto, al apagar se vuelve a 0, no a 1).
const SUELO_CERO: Array = ["zonas_fuerza", "sendero_tierra", "orilla_banda"]
const RES: int = 4                                 ## muestras de la textura de zonas por casilla
const FRIO_RADIO: Vector2 = Vector2(1.0, 6.5)      ## u desde el tronco: 1 de lleno → 0 a esta distancia
const SOL_ESCALA: float = 7.0                      ## casillas: tamaño de las manchas de sol
const SENDERO_ANCHO: Vector2 = Vector2(0.45, 1.25) ## u desde el eje: pleno hasta .x, nada desde .y (franja de ~1,5 u)

## --- 4 · Borde del bosque ---
## [ruta, escala mín, escala máx]. Uniforme siempre (assets sin deformar).
## 5/12: los montones de agujas de Stylescape HD (shd_needle_pile) tienen la textura mal exportada (casi sin opacidad: se veían como estrellas
## oscuras moradas). En su lugar, ramas secas del juego; la tierra oscura junto a los árboles ya la pone el humus bajo las copas (manta del bosque).
const AGUJAS: Array = [["res://arte/piezas/ramas_suelo.tscn", 0.7, 1.0]]
const HELECHOS: Array = [["res://arte/stylescape_hd/piezas/shd_fern_01.tscn", 0.8, 1.2], ["res://arte/stylescape_hd/piezas/shd_fern_02.tscn", 0.8, 1.15]]
## (las raíces pequeñas de Pure Nature, agrandadas, parecían una araña oscura; las `piedras` salían lilas: fuera)
const RAICES: Array = [["res://arte/piezas/raices_secas.tscn", 0.6, 0.9]]
const PIEDRAS: Array = [["res://arte/piezas/rocas_pequenas.tscn", 0.7, 1.0]]
const BORDE_HUECOS: float = 0.42                   ## fracción del borde que queda sin grupo (grupos desiguales con huecos)

## --- 5 · Vegetación ---
const ARBUSTO_VERDE: Color = Color("7A9154")       ## entre el pino (6C8652) y el árbol redondo (8B9B58)
const PUNTA_HIERBA: Vector3 = Vector3(0.64, 0.80, 0.50)   ## puntas de las briznas (eran 0.76, 0.93, 0.63: casi blancas a contraluz)
const BRILLO_TARJETAS: float = 0.86                ## las matas de tarjeta, un poco menos claras

## --- Pétalos y hojas del aire (revisión del vídeo, 5/12, punto 1: «un pétalo rosa ocupa más pantalla que el enemigo») ---
## Son las partículas del aire aprobadas el 6/10 (`_ambiente()` de la maqueta: «Ambiente1» pétalos, «Ambiente2» hojas). Con la cámara de siempre nunca
## pasan cerca del objetivo; en perspectiva sí. Se desvanecen cerca de la cámara (transparentes a FUNDE.x u, enteras desde FUNDE.y), salen más pequeñas,
## algo apagadas y medio transparentes (que no parezcan un objeto que se coge), y en combate quedan muy pocas.
const AMBIENTES: Array = ["Ambiente1", "Ambiente2"]
const AMBIENTE_TAM: float = 0.7
const AMBIENTE_COLOR: Color = Color(0.86, 0.82, 0.84, 0.75)
const AMBIENTE_FUNDE: Vector2 = Vector2(2.0, 4.5)
const AMBIENTE_EN_COMBATE: float = 0.3      ## fracción de partículas con enemigos persiguiendo

## --- 6 · Luz de borde de la jugadora ---
const RIM: Dictionary = {"potencia": 2.8, "intensidad": 0.5, "arriba": 1.0}

static var _orig_suelo: Dictionary = {}
static var _orig_hierba: Dictionary = {}
static var _orig_rim: Dictionary = {}
static var encendido: bool = false


static func antes_de_montar(m: Node) -> void:
	var extra: Dictionary = m.get("verdes_copa_extra")
	extra["arbusto"] = ARBUSTO_VERDE
	extra["arbusto_flores"] = ARBUSTO_VERDE


## `sendero`: casillas por las que pasa la franja (en orden). Vacío = sin sendero. `evitar`: casillas donde no se siembra el borde (el pie de
## una escalera, el sendero). El borde se siembra junto a la masa de árboles (`#`) y al pie de lo que está más alto (pisos, terrazas).
static func montar(m: Node, sendero: Array, evitar: Array = []) -> void:
	var mat: ShaderMaterial = m.get("_mat_suelo")
	if mat == null:
		return
	_orig_suelo.clear()
	for k in SUELO.keys():
		_orig_suelo[k] = mat.get_shader_parameter(k)
	mat.set_shader_parameter("zonas_hierba", ImageTexture.create_from_image(_zonas(m, sendero)))
	var h: Node = m.get("_hierba")
	if h != null:
		var mm: ShaderMaterial = h.get("_mat_matojo")
		var mt: ShaderMaterial = h.get("_mat_tarjeta")
		_orig_hierba = {"punta": mm.get_shader_parameter("punta") if mm != null else null, "brillo": mt.get_shader_parameter("brillo") if mt != null else null}
	_montar_borde(m, sendero + evitar)


static func encender(m: Node, si: bool) -> void:
	encendido = si
	var mat: ShaderMaterial = m.get("_mat_suelo")
	if mat != null:
		for k in SUELO.keys():
			var v: Variant = SUELO[k] if si else _orig_suelo.get(k)
			if v == null:
				v = 0.0 if SUELO_CERO.has(k) else 1.0
			mat.set_shader_parameter(k, v)
	var borde: Node = m.get_node_or_null("ArteBordeBosque")
	if borde != null:
		(borde as Node3D).visible = si
	# 5: el arbusto con la paleta de copa (fuerza 0,8 como los árboles) o sin ella; las puntas de la hierba.
	for sm in (m.get("_materiales_copas") as Array):
		var pal: Variant = (sm as ShaderMaterial).get_shader_parameter("paleta_copa")
		if pal is Color and (pal as Color).is_equal_approx(ARBUSTO_VERDE):
			(sm as ShaderMaterial).set_shader_parameter("fuerza_paleta_copa", 0.8 if si else 0.0)
	var h: Node = m.get("_hierba")
	if h != null and not _orig_hierba.is_empty():
		var mm: ShaderMaterial = h.get("_mat_matojo")
		var mt: ShaderMaterial = h.get("_mat_tarjeta")
		if mm != null and _orig_hierba["punta"] != null:
			mm.set_shader_parameter("punta", PUNTA_HIERBA if si else _orig_hierba["punta"])
		if mt != null and _orig_hierba["brillo"] != null:
			mt.set_shader_parameter("brillo", BRILLO_TARJETAS if si else _orig_hierba["brillo"])
	aplicar_rim(m)
	_ambiente(m, si)


static func _ambiente(m: Node, si: bool) -> void:
	var fx: Node = m.get("_efectos")
	if fx == null:
		return
	for nombre in AMBIENTES:
		var gp: GPUParticles3D = fx.get_node_or_null(nombre) as GPUParticles3D
		if gp == null or not (gp.draw_pass_1 is QuadMesh):
			continue
		var q: QuadMesh = gp.draw_pass_1 as QuadMesh
		if not gp.has_meta("arte_tam"):
			gp.set_meta("arte_tam", q.size)
		var mat: StandardMaterial3D = q.material as StandardMaterial3D
		q.size = (gp.get_meta("arte_tam") as Vector2) * (AMBIENTE_TAM if si else 1.0)
		if mat != null:
			mat.albedo_color = AMBIENTE_COLOR if si else Color.WHITE
			mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA if si else BaseMaterial3D.DISTANCE_FADE_DISABLED
			mat.distance_fade_min_distance = AMBIENTE_FUNDE.x
			mat.distance_fade_max_distance = AMBIENTE_FUNDE.y
		gp.amount_ratio = 1.0


## Cada fotograma: en combate, pocas partículas del aire (y vuelven poco a poco al acabar).
static func por_fotograma(m: Node, delta: float) -> void:
	if not encendido:
		return
	var fx: Node = m.get("_efectos")
	var j: Node3D = m.get("_jugador") as Node3D
	if fx == null or j == null:
		return
	var meta: float = AMBIENTE_EN_COMBATE if not Sensacion3D.enemigos_en_combate(j).is_empty() else 1.0
	for nombre in AMBIENTES:
		var gp: GPUParticles3D = fx.get_node_or_null(nombre) as GPUParticles3D
		if gp != null:
			gp.amount_ratio = move_toward(gp.amount_ratio, meta, delta * 0.5)


## 6: la luz de borde de la jugadora (Pj3D la recrea al cambiar de ropa: se llama también cada poco desde el lab).
static func aplicar_rim(m: Node) -> void:
	var j: Node = m.get("_jugador")
	var pj: Node = j.get("pj") if j != null else null
	var rim: ShaderMaterial = pj.get("_rim_mat") if pj != null else null
	if rim == null:
		return
	if _orig_rim.is_empty():
		_orig_rim = {"potencia": rim.get_shader_parameter("potencia"), "intensidad": rim.get_shader_parameter("intensidad"), "arriba": 0.0}
	for k in RIM.keys():
		var v: Variant = RIM[k] if encendido else _orig_rim.get(k)
		if v != null and rim.get_shader_parameter(k) != v:
			rim.set_shader_parameter(k, v)


## --- Zonas: R junto a los árboles, G al sol, B sendero ---
static func _zonas(m: Node, sendero: Array) -> Image:
	var lado: int = int(m.get("_lado"))
	var s: float = Terreno3D.casilla
	var n: int = lado * RES
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGB8)
	var frio := PackedFloat32Array()
	frio.resize(n * n)
	var ppu: float = float(RES) / s
	for p in _arboles(m):
		var cx: float = p.x * ppu
		var cz: float = p.y * ppu
		var r: float = FRIO_RADIO.y * ppu
		for y in range(maxi(int(cz - r), 0), mini(int(cz + r) + 1, n)):
			for x in range(maxi(int(cx - r), 0), mini(int(cx + r) + 1, n)):
				var d: float = Vector2(x + 0.5 - cx, y + 0.5 - cz).length() / ppu
				var v: float = 1.0 - smoothstep(FRIO_RADIO.x, FRIO_RADIO.y, d)
				if v > frio[y * n + x]:
					frio[y * n + x] = v
	var tramos: Array = []
	for i in range(sendero.size() - 1):
		tramos.append([Terreno3D.centro_de(sendero[i], 0.0), Terreno3D.centro_de(sendero[i + 1], 0.0)])
	for y in n:
		for x in n:
			var pw := Vector2((float(x) + 0.5) / ppu, (float(y) + 0.5) / ppu)
			var r_f: float = frio[y * n + x]
			var ruido: float = float(m.call("_vruido", pw / s / SOL_ESCALA, 41))
			var sol: float = (1.0 - r_f) * smoothstep(0.5, 0.75, ruido)
			var b: float = 0.0
			for t in tramos:
				var a3: Vector3 = t[0]
				var b3: Vector3 = t[1]
				var a := Vector2(a3.x, a3.z)
				var bb := Vector2(b3.x, b3.z)
				var ab: Vector2 = bb - a
				var k: float = clampf((pw - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
				var d2: float = pw.distance_to(a + ab * k)
				# El borde de la franja ondula con el ruido: que no sea una cinta recta.
				var ancho: float = 1.0 + 0.35 * (float(m.call("_vruido", pw / s / 1.7, 43)) - 0.5) * 2.0
				b = maxf(b, 1.0 - smoothstep(SENDERO_ANCHO.x * ancho, SENDERO_ANCHO.y * ancho, d2))
			img.set_pixel(x, y, Color(r_f, sol, b))
	return img


## Posiciones (x, z) de los árboles del decorado (las mismas piezas que dan la «manta» del bosque).
static func _arboles(m: Node) -> Array:
	var res: Array = []
	var lotes: Dictionary = m.get("_lotes")
	for id in lotes.keys():
		var es_arbol: bool = String(id).begins_with("pino") or String(id).begins_with("arbol") or String(id) == "sauce" \
			or TablaDecorado.copa_como(String(id)) != ""
		if not es_arbol:
			continue
		for xf: Transform3D in lotes[id]:
			res.append(Vector2(xf.origin.x, xf.origin.z))
	return res


## --- 4 · Borde del bosque: grupos desiguales a lo largo de la masa de árboles ---
static func _montar_borde(m: Node, evitar: Array) -> void:
	var viejo: Node = m.get_node_or_null("ArteBordeBosque")
	if viejo != null:
		viejo.free()
	var raiz := Node3D.new()
	raiz.name = "ArteBordeBosque"
	m.add_child(raiz)
	var mapa: PackedStringArray = m.get("_mapa")
	var s: float = Terreno3D.casilla
	var rng := RandomNumberGenerator.new()
	rng.seed = 5122026
	var escenas: Dictionary = {}
	var poner := func(lista: Array, p: Vector3) -> void:
		var e: Array = lista[rng.randi() % lista.size()]
		if not escenas.has(e[0]):
			escenas[e[0]] = load(String(e[0]))
		var ps: PackedScene = escenas[e[0]]
		if ps == null:
			return
		var n3: Node3D = ps.instantiate() as Node3D
		n3.position = p
		n3.rotation.y = rng.randf() * TAU
		n3.scale = Vector3.ONE * rng.randf_range(float(e[1]), float(e[2]))
		raiz.add_child(n3)
	for y in range(mapa.size()):
		for x in range(mapa[y].length()):
			var c := Vector2i(x, y)
			if mapa[y][x] != "." and mapa[y][x] != ",":
				continue
			if Terreno3D.altura_en(c) != 0 or evitar.has(c):
				continue
			# Dirección hacia la masa de árboles (o lo alto) vecina, si la hay a 1 casilla.
			var hacia := Vector2.ZERO
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var v := Vector2i(x + dx, y + dy)
					if v.y >= 0 and v.y < mapa.size() and v.x >= 0 and v.x < mapa[v.y].length() \
							and (mapa[v.y][v.x] == "#" or (Terreno3D.altura_en(v) > 0 and not evitar.has(v))):
						hacia += Vector2(dx, dy)
			if hacia == Vector2.ZERO:
				continue
			hacia = hacia.normalized()
			# Huecos: el ruido decide qué trozos del borde llevan grupo; así no sale un cordón continuo.
			var cc: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
			if float(m.call("_vruido", Vector2(x, y) / 2.3, 47)) < BORDE_HUECOS:
				continue
			# Pegado a los árboles: agujas y tierra (la manta ya oscurece), alguna raíz; un poco más fuera: helechos en grupo y alguna piedra.
			var junto: Vector3 = cc + Vector3(hacia.x, 0.0, hacia.y) * s * 0.35
			if rng.randf() < 0.5:
				poner.call(AGUJAS, junto + Vector3(rng.randf_range(-0.5, 0.5), 0.0, rng.randf_range(-0.5, 0.5)))
			if rng.randf() < 0.35:
				poner.call(RAICES, junto + Vector3(hacia.x, 0.0, hacia.y) * 0.3)
			var helechos: int = [0, 1, 2, 3][rng.randi() % 4]
			var centro_h: Vector3 = cc - Vector3(hacia.x, 0.0, hacia.y) * rng.randf_range(0.0, s * 0.3)
			for i in helechos:
				poner.call(HELECHOS, centro_h + Vector3(rng.randf_range(-0.7, 0.7), 0.0, rng.randf_range(-0.7, 0.7)))
			if rng.randf() < 0.25:
				poner.call(PIEDRAS, cc + Vector3(rng.randf_range(-0.8, 0.8), 0.0, rng.randf_range(-0.8, 0.8)))
