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
	"contraste_hierba": 0.35,      ## briznas dibujadas a un tercio de contraste: base tranquila (5/12: 0,45; 7/12, MS-312: «suavizar más el detalle fino»)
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
	# 7/12 (MS-312, revisión del vídeo, punto 3): junto al río, más oscuro y más liso; y el detalle fino de las briznas, más suave en todo el suelo.
	"humedad_rio": 1.0,
	"zona_humeda": Vector3(0.66, 0.74, 0.72),       ## 0,74/0,80/0,78 apenas se leía en la cámara A (captura rio_*, 7/12)
	"humedad_liso": 0.6,
}
## Parámetros cuyo valor «de siempre» es 0 (si el material no lo tenía puesto, al apagar se vuelve a 0, no a 1).
const SUELO_CERO: Array = ["zonas_fuerza", "sendero_tierra", "orilla_banda", "humedad_rio", "humedad_liso"]
const RES: int = 4                                 ## muestras de la textura de zonas por casilla
const FRIO_RADIO: Vector2 = Vector2(1.0, 6.5)      ## u desde el tronco: 1 de lleno → 0 a esta distancia
const SOL_ESCALA: float = 7.0                      ## casillas: tamaño de las manchas de sol
const SENDERO_ANCHO: Vector2 = Vector2(0.45, 1.25) ## u desde el eje: pleno hasta .x, nada desde .y (franja de ~1,5 u)
const HUMEDAD_CASILLAS: Vector2 = Vector2(1.0, 2.5) ## casillas desde el borde del agua (~ y b): húmedo de lleno hasta .x, seco desde .y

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

## --- Fondo en perspectiva (7/12, MS-316, revisión del vídeo, punto 10) ---
## Fuera del mapa no había nada: entre los pinos del borde se veía el color liso del fondo y el borde era una fila de pinos iguales, como una valla.
## Ahora, por fuera: un suelo oscuro de bosque (bajo el del mapa: solo asoma fuera) y una SEGUNDA LÍNEA de árboles más altos y variados, con las
## mismas piezas que los árboles del nivel, en bandas a FONDO_BANDA casillas del borde y con huecos. Con el cielo y la niebla del lab (Fin) se funden.
const FONDO_BANDA: Vector2 = Vector2(1.2, 5.5)     ## casillas fuera del borde: de dónde a dónde van los árboles
const FONDO_PASO: float = 1.6                      ## u entre árboles (antes del desorden)
const FONDO_ESCALA: Vector2 = Vector2(1.25, 1.9)   ## uniforme
const FONDO_SECTOR: float = 10.0                   ## u de lado de cada lote del fondo (16/12: para que la cámara y las sombras descarten lo que no ven)
const FONDO_HUECOS: float = 0.30                  ## fracción de sitios sin árbol (claros por ruido)
const FONDO_SUELO: Color = Color(0.16, 0.19, 0.12)

## --- Hierba alta deshilachada (7/12, MS-317): ver `PruebaTest2.hierba_deshilachada`. Solo aspecto. ---
const DESHILACHAR: float = 0.55

## --- Luz por planos (7/12, MS-313, revisión del vídeo, punto 2) ---
## Sombras más frías: lo que llena la sombra es el ambiente (color liso, `AMBIENT_SOURCE_COLOR`): un poco más azul, misma energía aproximada.
## El pie de las matas, más oscuro (oclusión pintada en briznas y tarjetas). Las hojas claras sin quemarse: más margen al blanco del tonemap.
const AMBIENTE_FRIO: Color = Color(0.89, 0.93, 1.02)     ## (0,84; 0,90; 1,06) volvía lilas las piedras grises
const PIE_OSCURO: float = 0.62
const BLANCO_TONEMAP: float = 1.25          ## multiplica `tonemap_white` (solo si el tonemap no es lineal)

## --- Composiciones (7/12, MS-319, revisión del vídeo, punto 9): grupos pequeños en vez de objetos sueltos, sin llenar el claro ---
## roca + helechos + piedras pequeñas (en la mitad de las rocas, al azar fijo) · brasero (`T`) + ceniza en el suelo + ramas quemadas.
## (árbol + raíces + hojarasca ya lo hace la riqueza del suelo y el borde del bosque.)
const ROCAS_COMPONER: Array = ["piedra_est_musgo_1", "piedra_est_musgo_2", "piedra_est_musgo_3", "piedra_est_musgo_4", "piedras"]
const ROCA_PROB: float = 0.55
const CENIZA_COLOR: Color = Color(0.17, 0.15, 0.13, 0.85)
const CENIZA_RADIO: float = 0.75            ## u

## --- 6 · Luz de borde de la jugadora ---
const RIM: Dictionary = {"potencia": 2.8, "intensidad": 0.5, "arriba": 1.0}

static var _orig_suelo: Dictionary = {}
static var _orig_hierba: Dictionary = {}
static var _orig_rim: Dictionary = {}
static var _orig_env: Dictionary = {}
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
	_orig_env.clear()          # cada escena trae su entorno (y su luz de zona)
	for k in SUELO.keys():
		_orig_suelo[k] = mat.get_shader_parameter(k)
	mat.set_shader_parameter("zonas_hierba", ImageTexture.create_from_image(_zonas(m, sendero)))
	var h: Node = m.get("_hierba")
	if h != null:
		var mm: ShaderMaterial = h.get("_mat_matojo")
		var mt: ShaderMaterial = h.get("_mat_tarjeta")
		_orig_hierba = {"punta": mm.get_shader_parameter("punta") if mm != null else null, "brillo": mt.get_shader_parameter("brillo") if mt != null else null}
	_montar_borde(m, sendero + evitar)
	_montar_fondo(m)
	_montar_composiciones(m, sendero + evitar)


static func encender(m: Node, si: bool) -> void:
	encendido = si
	var mat: ShaderMaterial = m.get("_mat_suelo")
	if mat != null:
		for k in SUELO.keys():
			var v: Variant = SUELO[k] if si else _orig_suelo.get(k)
			if v == null:
				v = Vector3.ONE if SUELO[k] is Vector3 else (0.0 if SUELO_CERO.has(k) else 1.0)
			mat.set_shader_parameter(k, v)
	var borde: Node = m.get_node_or_null("ArteBordeBosque")
	if borde != null:
		(borde as Node3D).visible = si
	for nombre in ["ArteFondoBosque", "ArteComposiciones"]:
		var nd: Node = m.get_node_or_null(nombre)
		if nd != null:
			(nd as Node3D).visible = si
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
		for mh in [mm, mt]:
			if mh != null:
				(mh as ShaderMaterial).set_shader_parameter("pie_oscuro", PIE_OSCURO if si else 1.0)
	var env: Environment = m.get("_env")
	if env != null:
		if _orig_env.is_empty():
			_orig_env = {"ambiente": env.ambient_light_color, "blanco": env.tonemap_white}
		env.ambient_light_color = AMBIENTE_FRIO if si else _orig_env["ambiente"]
		var lineal: bool = env.tonemap_mode == Environment.TONE_MAPPER_LINEAR
		env.tonemap_white = float(_orig_env["blanco"]) * (BLANCO_TONEMAP if si and not lineal else 1.0)
	aplicar_rim(m)
	_ambiente(m, si)
	if "hierba_deshilachada" in m and h != null:
		var d: float = DESHILACHAR if si else 0.0
		if float(m.get("hierba_deshilachada")) != d:
			m.set("hierba_deshilachada", d)
			h.call("rehacer_todo")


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
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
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
	# A: humedad junto al agua (distancia de cada muestra al borde de la casilla de agua más cercana, con el borde ondulado por el ruido).
	var humedo := PackedFloat32Array()
	humedo.resize(n * n)
	var mapa: PackedStringArray = m.get("_mapa")
	var alcance: float = HUMEDAD_CASILLAS.y * 1.25 * s
	for cy in range(mapa.size()):
		for cx in range(mapa[cy].length()):
			if mapa[cy][cx] != "~" and mapa[cy][cx] != "b":
				continue
			var x0: float = float(cx) * s
			var z0: float = float(cy) * s
			for y in range(maxi(int((z0 - alcance) * ppu), 0), mini(int((z0 + s + alcance) * ppu) + 1, n)):
				for x in range(maxi(int((x0 - alcance) * ppu), 0), mini(int((x0 + s + alcance) * ppu) + 1, n)):
					var pw0 := Vector2((float(x) + 0.5) / ppu, (float(y) + 0.5) / ppu)
					var ddx: float = maxf(maxf(x0 - pw0.x, pw0.x - x0 - s), 0.0)
					var ddz: float = maxf(maxf(z0 - pw0.y, pw0.y - z0 - s), 0.0)
					var d: float = Vector2(ddx, ddz).length() / s * (0.8 + 0.4 * float(m.call("_vruido", pw0 / s / 1.3, 53)))
					var hv: float = 1.0 - smoothstep(HUMEDAD_CASILLAS.x, HUMEDAD_CASILLAS.y, d)
					if hv > humedo[y * n + x]:
						humedo[y * n + x] = hv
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
			img.set_pixel(x, y, Color(r_f, sol, b, humedo[y * n + x]))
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


## --- Imágenes de árboles para el fondo lejano (16/12/2026; encendido en todos los bosques, decisión de Pablo; `fondo_imagenes = false` lo apaga) ---
## Los árboles de Meshy no admiten LOD (herramientas/diag_lod_generar.gd). Cada árbol tiene en arte/imagenes_arboles/<id>.png una tira con
## IMAGEN_VARIANTES fotos suyas (herramientas/hornear_imagenes_arboles.gd), tomadas a IMAGEN_ELEVACION grados sobre la horizontal.
const IMAGEN_DIR: String = "res://arte/imagenes_arboles"
const IMAGEN_VARIANTES: int = 4
const IMAGEN_ELEVACION: float = 24.0
const IMAGEN_DESDE: float = 2.6          ## casillas fuera del borde del mapa: más cerca, el árbol sigue siendo el modelo
const IMAGEN_BRILLO: float = 1.0
static var _atlas: Dictionary = {}       # id -> Texture2D (o null si no hay imagen)
static var _sh_imagen: Shader = null


## Lado de la foto cuadrada (u) y altura a la que va el centro de la tarjeta para que el pie del árbol caiga en el suelo. A escala 1.
## La usan el horneado y el fondo: así no hay medidas guardadas que se puedan desfasar.
static func medida_imagen(partes: Array) -> Vector2:
	var caja := AABB()
	var primera := true
	for parte in partes:
		var c: AABB = (parte[1] as Transform3D) * (parte[0] as Mesh).get_aabb()
		caja = c if primera else caja.merge(c)
		primera = false
	var el: float = deg_to_rad(IMAGEN_ELEVACION)
	var radio: float = maxf(maxf(absf(caja.position.x), absf(caja.end.x)), maxf(absf(caja.position.z), absf(caja.end.z)))
	var alto: float = caja.end.y
	var lado: float = maxf(radio * 2.0, alto * cos(el) + radio * 2.0 * sin(el)) * 1.04
	return Vector2(lado, alto * 0.5 * cos(el))


static func _atlas_imagen(id: String) -> Texture2D:
	if not _atlas.has(id):
		var ruta: String = "%s/%s.png" % [IMAGEN_DIR, id]
		var tex: Texture2D = null
		if ResourceLoader.exists(ruta):
			var img: Image = (load(ruta) as Texture2D).get_image()
			if img != null:
				if img.is_compressed():
					img.decompress()
				img.generate_mipmaps()
				tex = ImageTexture.create_from_image(img)
		_atlas[id] = tex
	return _atlas[id]


static func _shader_imagen() -> Shader:
	if _sh_imagen == null:
		_sh_imagen = Shader.new()
		_sh_imagen.code = """shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Tarjeta que gira sobre la vertical para mirar a la cámara (o al sol, en la pasada de sombras: así su sombra tiene forma de árbol).
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float variantes = 4.0;
uniform float brillo = 1.0;
varying float v_k;
void vertex() {
	float esc = length(MODEL_MATRIX[0].xyz);
	vec3 hacia = INV_VIEW_MATRIX[2].xyz;
	hacia.y = 0.0;
	hacia = normalize(hacia + vec3(0.0, 0.0, 0.0001));
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), hacia));
	mat4 mm = mat4(vec4(lado * esc, 0.0), vec4(0.0, esc, 0.0, 0.0), vec4(hacia * esc, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * mm;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	v_k = INSTANCE_CUSTOM.x;
}
void fragment() {
	vec4 t = texture(atlas, vec2((UV.x * 0.96 + 0.02 + v_k) / variantes, UV.y));
	ALBEDO = t.rgb * brillo;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	// La foto ya lleva el volumen del árbol: la luz de la escena le llega como a una superficie que mira hacia arriba, pareja en toda la tarjeta.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
"""
	return _sh_imagen


## --- Fondo: suelo oscuro y segunda línea de árboles por fuera del mapa ---
static func _montar_fondo(m: Node) -> void:
	var viejo: Node = m.get_node_or_null("ArteFondoBosque")
	if viejo != null:
		viejo.free()
	var raiz := Node3D.new()
	raiz.name = "ArteFondoBosque"
	m.add_child(raiz)
	var s: float = Terreno3D.casilla
	var lado: int = int(m.get("_lado"))
	var ancho: float = float(lado) * s
	var alto: float = float((m.get("_mapa") as PackedStringArray).size()) * s
	# Suelo: un plano bajo el del mapa (5 cm), que cubre la banda de fuera.
	var plano := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	var margen: float = (FONDO_BANDA.y + 3.0) * s
	pm.size = Vector2(ancho + margen * 2.0, alto + margen * 2.0)
	plano.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = FONDO_SUELO
	mat.roughness = 1.0
	plano.material_override = mat
	plano.position = Vector3(ancho * 0.5, -0.05, alto * 0.5)
	plano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(plano)
	# Qué árboles: los del nivel (pinos y árboles), cada uno con su peso según cuántos hay.
	var lotes: Dictionary = m.get("_lotes")
	var ids: Array = []
	for id in lotes.keys():
		var es_arbol: bool = String(id).begins_with("pino") or String(id).begins_with("arbol") or String(id) == "sauce" \
			or TablaDecorado.copa_como(String(id)) != ""
		if es_arbol and not (lotes[id] as Array).is_empty():
			ids.append(String(id))
	if ids.is_empty():
		return
	ids.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7122026
	var puestos: Dictionary = {}      # id -> Array[Transform3D]
	var tarjetas: Dictionary = {}     # id -> Array de [pie (Vector3), escala, variante]
	var con_imagenes: bool = m.get("fondo_imagenes") != false      # 16/12 (Pablo: «enciende el fondo con imágenes en todos los bosques»): de serie, sí; un nivel lo apaga con `fondo_imagenes = false`
	var x0: float = -FONDO_BANDA.y * s
	var x1: float = ancho + FONDO_BANDA.y * s
	var z0: float = -FONDO_BANDA.y * s
	var z1: float = alto + FONDO_BANDA.y * s
	var z: float = z0
	while z <= z1:
		var x: float = x0
		while x <= x1:
			var p := Vector2(x + rng.randf_range(-0.6, 0.6), z + rng.randf_range(-0.6, 0.6))
			x += FONDO_PASO
			# Distancia por fuera del rectángulo del mapa, en casillas: solo la banda.
			var fx: float = maxf(maxf(-p.x, p.x - ancho), 0.0)
			var fz: float = maxf(maxf(-p.y, p.y - alto), 0.0)
			var fuera: float = maxf(fx, fz) / s
			if fuera < FONDO_BANDA.x or fuera > FONDO_BANDA.y:
				continue
			if float(m.call("_vruido", p / s / 3.1, 61)) < FONDO_HUECOS:
				continue
			var id: String = ids[rng.randi() % ids.size()]
			var esc: float = rng.randf_range(FONDO_ESCALA.x, FONDO_ESCALA.y) * (1.0 + 0.08 * (fuera - FONDO_BANDA.x))
			var giro: float = rng.randf() * TAU
			# Con imágenes: lo que queda a más de IMAGEN_DESDE casillas del borde es una tarjeta (si ese árbol tiene imagen horneada).
			if con_imagenes and fuera >= IMAGEN_DESDE and _atlas_imagen(id) != null:
				if not tarjetas.has(id):
					tarjetas[id] = []
				(tarjetas[id] as Array).append([Vector3(p.x, -0.05, p.y), esc, int(giro / TAU * float(IMAGEN_VARIANTES)) % IMAGEN_VARIANTES])
				continue
			if not puestos.has(id):
				puestos[id] = []
			(puestos[id] as Array).append(Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * esc), Vector3(p.x, -0.05, p.y)))
		z += FONDO_PASO
	for id in tarjetas:
		var medida: Vector2 = medida_imagen(m.call("_plantilla", id))
		var mat_t := ShaderMaterial.new()
		mat_t.shader = _shader_imagen()
		mat_t.set_shader_parameter("atlas", _atlas_imagen(id))
		mat_t.set_shader_parameter("variantes", float(IMAGEN_VARIANTES))
		mat_t.set_shader_parameter("brillo", IMAGEN_BRILLO)
		var sectores_t: Dictionary = {}
		for t in tarjetas[id]:
			var sector_t := Vector2i(floori((t[0] as Vector3).x / FONDO_SECTOR), floori((t[0] as Vector3).z / FONDO_SECTOR))
			if not sectores_t.has(sector_t):
				sectores_t[sector_t] = []
			(sectores_t[sector_t] as Array).append(t)
		for sector_t in sectores_t:
			var lista: Array = sectores_t[sector_t]
			var mm_t := MultiMesh.new()
			mm_t.transform_format = MultiMesh.TRANSFORM_3D
			mm_t.use_custom_data = true
			mm_t.mesh = QuadMesh.new()
			mm_t.instance_count = lista.size()
			for i in range(lista.size()):
				var esc_t: float = float(lista[i][1])
				mm_t.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * medida.x * esc_t), (lista[i][0] as Vector3) + Vector3.UP * medida.y * esc_t))
				mm_t.set_instance_custom_data(i, Color(float(lista[i][2]), 0.0, 0.0, 0.0))
			var mi_t := MultiMeshInstance3D.new()
			mi_t.name = "Imagenes_%s_%d_%d" % [id, sector_t.x, sector_t.y]
			mi_t.multimesh = mm_t
			mi_t.material_override = mat_t
			mi_t.extra_cull_margin = medida.x * FONDO_ESCALA.y
			raiz.add_child(mi_t)
	# 16/12/2026 · Un lote por SECTOR (FONDO_SECTOR u de lado), no uno para toda la banda: un MultiMesh se dibuja entero o no se dibuja, y con un solo
	# lote los ~1.500 árboles del fondo (12.000 triángulos cada uno) entraban siempre en la imagen y en las cascadas de sombra aunque la cámara mirase
	# a otro lado. Medido en DemoNovedades: 78 millones de triángulos por fotograma. Los mismos árboles en los mismos sitios: no cambia el aspecto.
	for id in puestos:
		var partes: Array = m.call("_plantilla", id)
		var sectores: Dictionary = {}      # Vector2i del sector -> Array[Transform3D]
		for copia in puestos[id]:
			var o: Vector3 = (copia as Transform3D).origin
			var sector := Vector2i(floori(o.x / FONDO_SECTOR), floori(o.z / FONDO_SECTOR))
			if not sectores.has(sector):
				sectores[sector] = []
			(sectores[sector] as Array).append(copia)
		for sector in sectores:
			var copias: Array = sectores[sector]
			for parte in partes:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = parte[0] as Mesh
				mm.instance_count = copias.size()
				for i in range(copias.size()):
					mm.set_instance_transform(i, (copias[i] as Transform3D) * (parte[1] as Transform3D))
				var mi := MultiMeshInstance3D.new()
				mi.multimesh = mm
				if parte[2] != null:
					mi.material_override = parte[2] as Material
				raiz.add_child(mi)


## --- Composiciones: helechos y piedras al pie de las rocas; ceniza y ramas junto a los braseros ---
static func _montar_composiciones(m: Node, evitar: Array) -> void:
	var viejo: Node = m.get_node_or_null("ArteComposiciones")
	if viejo != null:
		viejo.free()
	var raiz := Node3D.new()
	raiz.name = "ArteComposiciones"
	m.add_child(raiz)
	var s: float = Terreno3D.casilla
	var mapa: PackedStringArray = m.get("_mapa")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7122027
	var escenas: Dictionary = {}
	var poner := func(lista: Array, p: Vector3) -> void:
		var c: Vector2i = Terreno3D.celda_de(p)
		if c.y < 0 or c.y >= mapa.size() or c.x < 0 or c.x >= mapa[c.y].length() or evitar.has(c):
			return
		var l: String = mapa[c.y][c.x]
		if l != "." and l != "," and l != "v":
			return            # ni en el agua, ni en muros, ni encima de piezas del juego
		var e: Array = lista[rng.randi() % lista.size()]
		if not escenas.has(e[0]):
			escenas[e[0]] = load(String(e[0]))
		var ps: PackedScene = escenas[e[0]]
		if ps == null:
			return
		var n3: Node3D = ps.instantiate() as Node3D
		n3.position = Vector3(p.x, Terreno3D.y_pies(c), p.z)
		n3.rotation.y = rng.randf() * TAU
		n3.scale = Vector3.ONE * rng.randf_range(float(e[1]), float(e[2]))
		raiz.add_child(n3)
	# Rocas
	var lotes: Dictionary = m.get("_lotes")
	for id in ROCAS_COMPONER:
		if not lotes.has(id):
			continue
		for xf: Transform3D in lotes[id]:
			if rng.randf() > ROCA_PROB:
				continue
			var o: Vector3 = xf.origin
			var radio: float = 0.45 + 0.35 * xf.basis.get_scale().x
			# Los helechos se agrupan a un lado (el de la sombra: al norte), no en corona.
			var lado := Vector3(rng.randf_range(-0.5, 0.5), 0.0, -1.0).normalized()
			for i in range(1 + rng.randi() % 3):
				var a: float = rng.randf_range(-0.9, 0.9)
				poner.call(HELECHOS, o + lado.rotated(Vector3.UP, a) * radio * rng.randf_range(0.8, 1.3))
			if rng.randf() < 0.6:
				poner.call(PIEDRAS, o + Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized() * radio * 1.1)
	# Braseros
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.55, Color(1, 1, 1, 0.8))
	tex.gradient = g
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.albedo_color = CENIZA_COLOR
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 1.0
	for y in range(mapa.size()):
		for x in range(mapa[y].length()):
			if mapa[y][x] != "T":
				continue
			var c := Vector2i(x, y)
			var cc: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
			var q := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2.ONE * CENIZA_RADIO * 2.0 * rng.randf_range(0.9, 1.15)
			q.mesh = pm
			q.material_override = mat
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			q.position = cc + Vector3(rng.randf_range(-0.1, 0.1), 0.012, rng.randf_range(-0.1, 0.1))
			q.rotation.y = rng.randf() * TAU
			raiz.add_child(q)
			for i in range(2):
				var ang: float = rng.randf() * TAU
				poner.call(AGUJAS, cc + Vector3(cos(ang), 0.0, sin(ang)) * s * rng.randf_range(0.45, 0.6))
