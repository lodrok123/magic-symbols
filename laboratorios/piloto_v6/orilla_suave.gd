
extends RefCounted
## ORILLA NATURAL DEL RÍO Y LAS CHARCAS DEL BOSQUE (29/11/2026; Pablo: «revisa cómo queda la orilla: es demasiado recta y cuadrada»).
##
## POR QUÉ SE VEÍA CUADRADA. Cada casilla de agua `~` es un bloque a ras del suelo (la lámina de agua queda 4 cm por debajo de la cara de arriba de la tierra) con el lecho
## 0,9 u más abajo, así que la orilla es el costado del bloque de tierra: una pared vertical a escuadra, y la línea de agua (la arista de la casilla) cae exactamente en el
## canto del bloque, recta como una regla. Lo que había para suavizarlo (la «ribera curva» de BordePiedras3D) trae `ribera_ruido` SIN asignar en todos los niveles
## generados, así que su ancho era siempre 0,48 u y la silueta salía recta igual (solo desplazada 0,4 u).
##
## QUÉ HACE. Una playa y un talud pegados a cada arista tierra ↔ agua, en UNA malla de dos superficies para todo el mapa (no un nodo por casilla):
##   · PLAYA (material del suelo, con UV2 en espejo para que siga la textura y el tipo de casilla de la orilla sin rayas): sale del canto de la tierra y baja casi plana hasta
##     la lámina de agua. Donde la corta es la LÍNEA DE AGUA, y su distancia al canto (`ALCANCE_MIN`..`ALCANCE_MAX`) varía con un ruido de coordenadas de MUNDO: la costa se
##     entra y se sale como una orilla de verdad, y es estable (misma semilla del ruido = mismo dibujo; las casillas vecinas casan porque muestrean el mismo punto).
##   · TALUD (material del costado con color por vértice: arena húmeda → barro → fondo oscuro): de la línea de agua al lecho, inclinado en vez de vertical. Se ve a través del agua.
##   · CANTOS rodados sueltos en la línea de agua (un MultiMesh con la malla de canto que ya usa el lecho del río), para romper aún más la línea.
## SOLO ES DIBUJO: ni colisión ni casillas pisables ni la simulación de agua cambian. Cubre como mucho `REACH_MAX` u de la casilla de agua desde cada lado (una charca de una
## casilla no se cierra), no pasa del lecho y se deshace con el interruptor `activa` (o `orilla_natural = false` en la escena) volviendo a la pared de siempre.

## Interruptor global: lo mira la maqueta al montar el nivel. Un escenario puede ponerlo a false ANTES de cargar para sacar el «antes».
static var activa: bool = true
## Interruptor de la sensación de profundidad del cauce hondo (pared retranqueada, fondo y agua más oscuros; ver `prueba_test2.gd`, «PROFUNDIDAD DEL CAUCE HONDO»). Solo actúa con `activa`.
static var hondo_activo: bool = true
## ── SISTEMA GENERAL (29/11, Pablo: «debe ser una solución general, no del mapa») ──
## Se aplica a TODA el agua física de cualquier nivel y bioma (hecho a mano, horneado o generado). Lo que cambia de un sitio a otro NO es el nombre del nivel sino el MATERIAL del terreno que rodea
## el agua en cada arista: `perfil_de(estilo, tipo de suelo)` elige un PERFIL de `PERFILES` (datos, fáciles de ampliar):
##   natural    hierba, arena y tierra: playa suave y labio con vuelo (lo que había solo en bosque)      roca     la roca de la cueva: costa más corta y labio de roca
##   blando     el barro del pantano: orilla más ancha y blanda                                          construido  piedra tallada (losas, vados, canales, pozos de obra): borde RECTO (no se toca; el agua sí gana profundidad)
## La profundidad (agua más oscura, banda de oclusión junto a las paredes, pared retranqueada con degradado) no depende del perfil sino de la masa de agua: ver `INTENSIDAD_PROFUNDIDAD`.
## EXCEPCIONES: niveles cuyo aspecto aprobado por Pablo no se toca (dato explícito con su motivo).
const EXCEPCIONES: Dictionary = {
	"LagoCoca": "lago de la Coca: aspecto propio aprobado (cauces a ras, cuenca con su luz y su agua); decide Pablo si entra en el sistema",
}
## Perfil: alcance = distancia de la línea de agua al canto (min, max, u); talud = cuánto baja más allá hasta el lecho; vuelo = lo que el labio de un foso entra sobre él (min, max, u); recta = no se toca.
const PERFILES: Dictionary = {
	"natural": {"alcance": Vector2(0.20, 0.55), "talud": 0.75, "vuelo": Vector2(0.03, 0.30), "recta": false},
	"roca": {"alcance": Vector2(0.03, 0.40), "talud": 0.45, "vuelo": Vector2(0.02, 0.16), "recta": false},
	"blando": {"alcance": Vector2(0.15, 1.00), "talud": 0.60, "vuelo": Vector2(0.05, 0.40), "recta": false},
	"construido": {"alcance": Vector2(0.0, 0.0), "talud": 0.0, "vuelo": Vector2(0.0, 0.0), "recta": true},
}
## Tipos de suelo de la maqueta (`_tipo_suelo`: 0 hierba, 1 camino/arena, 2 tierra, 3 piedra) → familia de material; y familia → perfil. Los estilos que cambian el material de todo el suelo lo dicen aquí.
const FAMILIA_DE_TIPO: Array = ["hierba", "arena", "tierra", "piedra"]
const PERFIL_DE_FAMILIA: Dictionary = {"hierba": "natural", "arena": "natural", "tierra": "natural", "piedra": "construido", "roca": "roca", "barro": "blando"}
const FAMILIA_POR_ESTILO: Dictionary = {
	"cueva": {"hierba": "roca", "arena": "roca", "tierra": "roca"},        # en la cueva todo el suelo es roca (y la «piedra» de losas sigue siendo obra)
	"pantano": {"hierba": "barro", "arena": "barro", "tierra": "barro"},    # en el pantano el suelo es barro
}
## Intensidad de la PROFUNDIDAD (0-1) por tipo de masa de agua (se escribe por trocito en la textura `cauce` del agua): un foso o cuenca hondos, el máximo; un río o charca de lecho
## visible, un efecto suave (la misma columna de agua se ve más clara porque no hay paredes que la encierren); lo demás, nada.
const INTENSIDAD_PROFUNDIDAD: Dictionary = {"foso": 1.0, "rio": 0.35}

## Cuánto se adentra la playa hacia dentro de la casilla de tierra (u): arranca un poco antes del canto para tapar la arista (1 cm por encima de la cara de arriba: no titila).
const ENTRANTE: float = 0.08
const ELEVA_ARRANQUE: float = 0.012
## Distancia de la línea de agua al canto de la casilla de tierra (u), de la entrada más cerrada a la más abierta de la costa.
const ALCANCE_MIN: float = 0.06
const ALCANCE_MAX: float = 0.88
## Cuánto más allá de la línea de agua baja el talud hasta el lecho (u, según el ruido) y tope de lo que cubre desde el canto (fracción de casilla: 0,46 → dos orillas no se tocan
## en una charca de una casilla).
const TALUD_ALCANCE: float = 0.55
const REACH_MAX: float = 0.46
## Frecuencia del ruido de la costa (ciclos por unidad de mundo: 0,42 = una entrada cada ~2,4 u, algo más que una casilla) y semilla.
const RUIDO_FRECUENCIA: float = 0.18
const RUIDO_SEMILLA: int = 29112026
## Pasos por lado de casilla: con 6 la costa tiene un vértice cada ~0,4 u.
const PASOS: int = 18
## Los extremos de un tramo sin continuación (esquina de la tierra) recogen la playa con este tramo de t (0–1): ahí la pared queda asomando como un bisel.
const RECOGE_EXTREMO: float = 0.55
## 3/12/2026: en las esquinas convexas de la tierra la playa no se recoge: gira un cuarto de círculo (`_esquina_redonda`) en estos pasos. false = el bisel de antes.
## Solo se recoge ya donde la esquina no se puede redondear (la otra orilla no lleva playa, o la casilla en diagonal es tierra).
static var ESQUINAS_REDONDAS: bool = true
const ESQUINA_PASOS: int = 18
## Radio mínimo (u) del arco de una esquina de tierra (la playa crece hasta él cerca de la esquina) y radio del arco de arena que redondea un rincón del agua.
const ESQUINA_ALCANCE_MIN: float = 0.34
const RINCON_RADIO: float = 0.6
## Cantos: probabilidad por arista (de 5) y rango de diámetro (u).
const CANTOS_DE_CADA_5: int = 2
const CANTO_MIN: float = 0.16
const CANTO_MAX: float = 0.40
## Colores por vértice del talud (se multiplican por la textura del costado): húmedo junto a la línea de agua, barro a media altura, fondo oscuro.
const COLOR_TALUD_ALTO: Color = Color(0.78, 0.70, 0.56)
const COLOR_TALUD_MEDIO: Color = Color(0.56, 0.50, 0.40)
const COLOR_TALUD_FONDO: Color = Color(0.40, 0.38, 0.33)


## ── ORILLA EN U (4/12/2026; Pablo: «Haz U en la orilla»; «la orilla es lo único débil que tenemos ahora mismo en el agua») ──
## Antes el perfil eran dos tramos rectos: la playa arrancaba ENTRANTE u DENTRO de la casilla de tierra, 1,2 cm sobre su cara, y bajaba a la línea de agua; el talud seguía recto
## hasta el lecho. Con una playa corta (perfil «roca» de la cueva) cruzaba la cara del bloque antes del canto: dos superficies a < 1 cm que la tarjeta no ordenaba (parpadeo en
## dientes, PruebaCuevaTerrafinaLuz). Ahora es UNA curva continua por orilla, media U: sale del canto horizontal (como el suelo, sin montarse sobre él), baja a la línea de agua
## y luego al lecho, donde llega horizontal. Dos tramos de Hermite (canto → línea de agua, línea de agua → pie) con la pendiente de la línea de agua igual a la media
## armónica de las de los dos tramos: nunca sube ni hace escalón. `ORILLA_U = false` = el perfil de dos tramos rectos de antes.
static var ORILLA_U: bool = true
const U_PASOS_PLAYA: int = 8          ## segmentos de la playa (canto → línea de agua)
const U_PASOS_TALUD: int = 10          ## segmentos del talud (línea de agua → pie): más que la playa, su curva al pie es más cerrada
const U_ELEVA: float = 0.002          ## la curva sale 2 mm sobre la cara del bloque, en el mismo canto (tapa la arista sin solaparse con la cara)
static var SOLAPE_CANTO: float = 0.07 ## u que la playa monta sobre la casilla de tierra antes del canto (0 = arranca en el canto, como antes)
const SOLAPE_ELEVA: float = 0.004     ## y cuánto más alta va en ese arranque: baja hacia el canto, no es coplanar con la cara (no titila)


## Perfil de una orilla: [playa, talud]. playa = Array de Vector2 (distancia fuera del canto, y); talud = Array de [Vector2, Color]. `a` = distancia de la línea de
## agua al canto, `d_toe` = la del pie del talud. Con ORILLA_U la curva en U; si no, los dos tramos rectos de antes.
static func perfil(a: float, d_toe: float, y_alto: float, y_agua: float, y_bajo: float) -> Array:
	var y_linea: float = y_agua - 0.012
	var colores: Array = [COLOR_TALUD_ALTO, COLOR_TALUD_MEDIO, COLOR_TALUD_FONDO]
	if not ORILLA_U:
		var talud_v: Array = []
		var pts: Array = [Vector2(a, y_linea), Vector2((a + d_toe) * 0.5, lerpf(y_linea, y_bajo, 0.5)), Vector2(d_toe, y_bajo + 0.01)]
		for k in 3:
			talud_v.append([pts[k], colores[k]])
		return [[Vector2(-ENTRANTE, y_alto + ELEVA_ARRANQUE), Vector2(a * 0.5, lerpf(y_alto, y_linea, 0.3)), Vector2(a, y_linea)], talud_v]
	var y0: float = y_alto + U_ELEVA
	var y2: float = y_bajo + 0.01
	var a_: float = maxf(a, 0.02)
	var d_: float = maxf(d_toe, a_ + 0.05)
	var s1: float = (y_linea - y0) / a_
	var s2: float = (y2 - y_linea) / (d_ - a_)
	var m: float = 2.0 * s1 * s2 / (s1 + s2) if (s1 + s2) < -1e-6 else 0.0     # media armónica (las dos pendientes son negativas)
	var playa: Array = []
	# 12/12/2026 (Pablo: «quita también la raya tenue del recodo»): la playa arrancaba justo EN el canto y, como su malla y la del suelo no comparten
	# vértices, quedaba una fila de puntos claros a lo largo de la arista (se veía el costado por la rendija). Ahora monta SOLAPE_CANTO u sobre la casilla.
	if SOLAPE_CANTO > 0.0:
		playa.append(Vector2(-SOLAPE_CANTO, y0 + SOLAPE_ELEVA))
	for i in range(U_PASOS_PLAYA + 1):
		var t: float = float(i) / U_PASOS_PLAYA
		playa.append(Vector2(a_ * t, _hermite(y0, 0.0, y_linea, m, a_, t)))
	var talud: Array = []
	for i in range(U_PASOS_TALUD + 1):
		var t2: float = float(i) / U_PASOS_TALUD
		var c: Color = colores[0].lerp(colores[1], t2 * 2.0) if t2 < 0.5 else colores[1].lerp(colores[2], t2 * 2.0 - 1.0)
		talud.append([Vector2(lerpf(a_, d_, t2), _hermite(y_linea, m, y2, 0.0, d_ - a_, t2)), c])
	return [playa, talud]


## Hermite cúbico de y0 (pendiente m0) a y1 (pendiente m1) a lo largo de `ancho` u, en t ∈ [0, 1].
static func _hermite(y0: float, m0: float, y1: float, m1: float, ancho: float, t: float) -> float:
	var t2: float = t * t
	var t3: float = t2 * t
	return (2.0 * t3 - 3.0 * t2 + 1.0) * y0 + (t3 - 2.0 * t2 + t) * ancho * m0 + (-2.0 * t3 + 3.0 * t2) * y1 + (t3 - t2) * ancho * m1


## ¿Se aplica al nivel? (interruptor global y excepciones explícitas; ya NO depende del estilo ni del nombre)
static func aplica_a(nivel: String) -> bool:
	return activa and not EXCEPCIONES.has(nivel)


## El perfil de orilla que corresponde a una casilla de tierra de ese estilo y tipo de suelo (datos en `PERFILES`, `FAMILIA_*`, `PERFIL_DE_FAMILIA`).
static func perfil_de(estilo: String, tipo_suelo: int) -> String:
	var fam: String = String(FAMILIA_DE_TIPO[clampi(tipo_suelo, 0, FAMILIA_DE_TIPO.size() - 1)])
	var por_estilo: Dictionary = FAMILIA_POR_ESTILO.get(estilo, {})
	fam = String(por_estilo.get(fam, fam))
	return String(PERFIL_DE_FAMILIA.get(fam, "natural"))


static func ruido_costa() -> FastNoiseLite:
	var r := FastNoiseLite.new()
	r.seed = RUIDO_SEMILLA
	r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	r.frequency = RUIDO_FRECUENCIA
	r.fractal_type = FastNoiseLite.FRACTAL_FBM
	r.fractal_octaves = 2
	return r


## Alcance de la línea de agua (u) en un punto de mundo, ya sin recoger extremos.
static func alcance_en(ruido: FastNoiseLite, p: Vector3, rango: Vector2 = Vector2(ALCANCE_MIN, ALCANCE_MAX)) -> float:
	var n: float = clampf(ruido.get_noise_2d(p.x, p.z) * 1.5, -1.0, 1.0) * 0.5 + 0.5
	return lerpf(rango.x, rango.y, n)


## `bordes`: [{c: Vector2i (casilla de TIERRA), v: Vector2i (hacia el agua), y_alto, y_bajo}], los de BordePiedras3D. `y_agua`: la y de la lámina de agua.
## `mat_playa`: material del suelo (con UV2). `mat_talud`: material del costado (se duplica y se le pone el color por vértice).
## Devuelve {malla: ArrayMesh (2 superficies), cantos: MultiMesh, tris: int, bordes: int}; malla null si no hay nada que dibujar.
static func construir(bordes: Array, lado: float, y_agua: float, mat_playa: Material, mat_talud: Material, ruido: FastNoiseLite = null) -> Dictionary:
	var res: Dictionary = {"malla": null, "cantos": null, "tris": 0, "bordes": 0}
	if bordes.is_empty():
		return res
	if ruido == null:
		ruido = ruido_costa()
	var tramos: Dictionary = {}
	var dibujados: Dictionary = {}       # 3/12: los tramos que de verdad llevan playa (con pared de verdad y perfil no recto), para las esquinas redondas
	for b in bordes:
		var cc: Vector2i = b["c"]
		var vv: Vector2i = b["v"]
		tramos[Vector4i(cc.x, cc.y, vv.x, vv.y)] = true
		var pb: Dictionary = PERFILES.get(String(b.get("perfil", "natural")), PERFILES["natural"])
		if float(b["y_alto"]) - float(b["y_bajo"]) >= 0.2 and not bool(pb["recta"]):
			dibujados[Vector4i(cc.x, cc.y, vv.x, vv.y)] = true
	var esquinas_hechas: Dictionary = {}
	var st_playa := SurfaceTool.new()
	st_playa.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_playa.set_material(mat_playa)
	var st_talud := SurfaceTool.new()
	st_talud.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mt: Material = mat_talud
	if mat_talud is BaseMaterial3D:
		var d: BaseMaterial3D = (mat_talud as BaseMaterial3D).duplicate() as BaseMaterial3D
		d.vertex_color_use_as_albedo = true
		mt = d
	st_talud.set_material(mt)
	var tfs: Array[Transform3D] = []
	var cols: Array[Color] = []
	var tris: int = 0
	for b in bordes:
		var celda: Vector2i = b["c"]
		var v: Vector2i = b["v"]
		var y_alto: float = float(b["y_alto"])
		var y_bajo: float = float(b["y_bajo"])
		if y_alto - y_bajo < 0.2:
			continue          # sin pared de verdad (agua poco profunda o puente): nada que suavizar
		var perfil: Dictionary = PERFILES.get(String(b.get("perfil", "natural")), PERFILES["natural"])
		if bool(perfil["recta"]):
			continue          # obra de piedra: su borde recto no se toca (lo sigue dibujando BordePiedras3D)
		var rango: Vector2 = perfil["alcance"]
		var talud_k: float = float(perfil["talud"])
		var tg := Vector2i(absi(v.y), absi(v.x))
		var clave := Vector4i(celda.x, celda.y, v.x, v.y)
		var paso := Vector4i(tg.x, tg.y, 0, 0)
		# Solo se recoge la playa en las esquinas CONVEXAS de la tierra (la casilla también da al agua por ese lado): en una esquina cóncava la otra orilla ya cierra el rincón y
		# recogerla pellizcaba la costa en forma de pajarita.
		var hay_antes: bool = tramos.has(clave - paso) or not tramos.has(Vector4i(celda.x, celda.y, -tg.x, -tg.y))
		var hay_despues: bool = tramos.has(clave + paso) or not tramos.has(Vector4i(celda.x, celda.y, tg.x, tg.y))
		var hacia := Vector3(v.x, 0.0, v.y)
		var eje := Vector3(tg.x, 0.0, tg.y)
		var inicio: Vector3 = Vector3(celda.x + 0.5, 0.0, celda.y + 0.5) * lado + (hacia - eje) * lado * 0.5
		var tope: float = lado * REACH_MAX
		# 3/12 (Pablo: «redondéalas»): en una esquina convexa de la tierra la playa ya no se recoge (dejaba la pared asomando en ángulo recto):
		# llega entera a la esquina y un cuarto de círculo (`_esquina_redonda`) la une con la del otro lado.
		var redondo_antes: bool = false
		var redondo_despues: bool = false
		# 5/12/2026 (Pablo, bosque generado: «los picos anormales que se forman»): el arco de un rincón del agua usa el perfil del ruido EN la esquina, y el tramo
		# llegaba a la tangencia con el suyo (otro punto del ruido): la línea de agua daba un salto en pico. Junto a un rincón el tramo toma el perfil de la esquina.
		var rincon_antes: bool = false
		var rincon_despues: bool = false
		if ESQUINAS_REDONDAS:
			for lado_e in [-1, 1]:
				var w: Vector2i = tg * lado_e
				var punta: Vector3 = Vector3(celda.x + 0.5, 0.0, celda.y + 0.5) * lado + (hacia + Vector3(w.x, 0.0, w.y)) * lado * 0.5
				var k_esq := Vector2i(roundi(punta.x / lado * 2.0), roundi(punta.z / lado * 2.0))
				if (lado_e < 0 and hay_antes) or (lado_e > 0 and hay_despues):
					# Rincón del AGUA (esquina cóncava de la tierra): la casilla de agua tiene tierra con playa también por el lado `w` (otra casilla, `otra`).
					# Las dos playas se cortaban en ángulo recto: se rellena el rincón con un arco de arena (`_rincon_redondo`).
					var otra: Vector2i = celda + v + w
					if not tramos.has(Vector4i(celda.x, celda.y, w.x, w.y)) and dibujados.has(Vector4i(otra.x, otra.y, -w.x, -w.y)):
						if lado_e < 0:
							rincon_antes = true
						else:
							rincon_despues = true
					if not tramos.has(Vector4i(celda.x, celda.y, w.x, w.y)) and dibujados.has(Vector4i(otra.x, otra.y, -w.x, -w.y)) and not esquinas_hechas.has(k_esq):
						esquinas_hechas[k_esq] = true
						tris += _rincon_redondo(st_playa, st_talud, punta, hacia, Vector3(w.x, 0.0, w.y), rango, talud_k, tope, float(b["y_alto"]), y_agua, y_bajo, ruido)
					continue
				if not _esquina_libre(celda, v, w, dibujados, tramos):
					continue
				if lado_e < 0:
					hay_antes = true
					redondo_antes = true
				else:
					hay_despues = true
					redondo_despues = true
				if esquinas_hechas.has(k_esq):
					continue
				esquinas_hechas[k_esq] = true
				tris += _esquina_redonda(st_playa, st_talud, punta, hacia, Vector3(w.x, 0.0, w.y), rango, talud_k, tope, float(b["y_alto"]), y_bajo, y_agua, ruido)
		var pf_prev: Array = []
		var pt_prev: Array = []
		for i in range(PASOS + 1):
			var t: float = float(i) / PASOS
			var centro: Vector3 = inicio + eje * t * lado
			var f: float = 1.0
			if not hay_antes:
				f *= smoothstep(0.0, RECOGE_EXTREMO, t)
			if not hay_despues:
				f *= smoothstep(0.0, RECOGE_EXTREMO, 1.0 - t)
			var a: float = alcance_en(ruido, centro, rango) * f
			var n2: float = clampf(ruido.get_noise_2d(centro.x + 91.7, centro.z + 33.1) * 1.5, -1.0, 1.0) * 0.5 + 0.5
			if rincon_antes or rincon_despues:
				var largo: float = minf(RINCON_RADIO + rango.y, lado * 0.5)
				var k0: float = (1.0 - smoothstep(largo, largo + 0.6, t * lado)) if rincon_antes else 0.0
				var k1: float = (1.0 - smoothstep(largo, largo + 0.6, (1.0 - t) * lado)) if rincon_despues else 0.0
				var fin: Vector3 = inicio + eje * lado
				var suma: float = maxf(k0 + k1, 1.0)
				var propio: float = maxf(0.0, 1.0 - k0 - k1)
				a = propio * a + (k0 * alcance_en(ruido, inicio, rango) + k1 * alcance_en(ruido, fin, rango)) / suma
				var n_ini: float = clampf(ruido.get_noise_2d(inicio.x + 91.7, inicio.z + 33.1) * 1.5, -1.0, 1.0) * 0.5 + 0.5
				var n_fin: float = clampf(ruido.get_noise_2d(fin.x + 91.7, fin.z + 33.1) * 1.5, -1.0, 1.0) * 0.5 + 0.5
				n2 = propio * n2 + (k0 * n_ini + k1 * n_fin) / suma
			# Junto a una esquina redonda la playa crece hasta `ESQUINA_ALCANCE_MIN` (el radio del arco): si el ruido daba poca playa justo ahí, el arco era un pellizco.
			if redondo_antes:
				a = maxf(a, ESQUINA_ALCANCE_MIN * (1.0 - smoothstep(0.0, 0.5, t)))
			if redondo_despues:
				a = maxf(a, ESQUINA_ALCANCE_MIN * (1.0 - smoothstep(0.0, 0.5, 1.0 - t)))
			var e: float = talud_k * (0.75 + 0.5 * n2) * (0.4 + 0.6 * f)
			var d_toe: float = minf(a + e, tope)
			a = minf(a, d_toe - 0.12) if d_toe > 0.2 else a
			# (distancia fuera del canto, y): la media U de esta orilla (ver `perfil`)
			var pu: Array = perfil(a, d_toe, y_alto, y_agua, y_bajo)
			var pf: Array = []     # [posición, uv2]
			for q in pu[0]:
				var qq: Vector2 = q
				var pos: Vector3 = centro + hacia * qq.x + Vector3.UP * qq.y
				var fuera: float = maxf(qq.x, 0.0)
				pf.append([pos, Vector2(-v.x, -v.y) * 2.0 * fuera])
			var pt: Array = []     # [posición, color]
			for q2 in pu[1]:
				var qq2: Vector2 = q2[0]
				pt.append([centro + hacia * qq2.x + Vector3.UP * qq2.y, q2[1]])
			if not pf_prev.is_empty():
				for j in range(pf.size() - 1):
					tris += _quad(st_playa, pf_prev[j], pf[j], pf[j + 1], pf_prev[j + 1], hacia, false)
				for j in range(pt.size() - 1):
					tris += _quad(st_talud, pt_prev[j], pt[j], pt[j + 1], pt_prev[j + 1], hacia, true)
			pf_prev = pf
			pt_prev = pt
		# Cantos sueltos en la línea de agua.
		var sal: int = absi((celda.x * 73856093) ^ (celda.y * 19349663) ^ ((v.x * 3 + v.y * 5 + 11) * 83492791))
		if sal % 5 < CANTOS_DE_CADA_5:
			var rng := RandomNumberGenerator.new()
			rng.seed = sal + RUIDO_SEMILLA
			for k in range(1 + sal % 2):
				var p: Vector3 = inicio + eje * rng.randf_range(0.15, 0.85) * lado
				var aq: float = alcance_en(ruido, p, rango)
				var diam: float = rng.randf_range(CANTO_MIN, CANTO_MAX)
				p += hacia * aq * rng.randf_range(0.7, 1.1)
				p.y = y_agua - 0.02 + diam * 0.12
				var giro := Basis(Vector3.UP, rng.randf() * TAU)
				tfs.append(Transform3D(giro.scaled(Vector3(diam, diam * 0.57, diam * 0.79)), p))
				cols.append(Color("777564").lerp(Color("AEA48A"), rng.randf()))
	if tris == 0:
		return res
	st_playa.index()
	st_playa.generate_normals()
	st_talud.index()
	st_talud.generate_normals()
	var malla := ArrayMesh.new()
	st_playa.commit(malla)
	st_talud.commit(malla)
	res["malla"] = malla
	res["tris"] = tris
	res["bordes"] = bordes.size()
	if not tfs.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = BordePiedras3D._malla_canto(true)
		mm.instance_count = tfs.size()
		for i in range(tfs.size()):
			mm.set_instance_transform(i, tfs[i])
			mm.set_instance_color(i, cols[i])
		res["cantos"] = mm
	return res


## ¿La esquina de `celda` entre sus orillas `v` y `w` (perpendiculares, las dos hacia el agua) se puede redondear? Las dos llevan playa y la casilla
## en diagonal no es tierra (si lo fuera, el cuarto de círculo se metería en ella).
static func _esquina_libre(celda: Vector2i, v: Vector2i, w: Vector2i, dibujados: Dictionary, tramos: Dictionary) -> bool:
	if not dibujados.has(Vector4i(celda.x, celda.y, v.x, v.y)) or not dibujados.has(Vector4i(celda.x, celda.y, w.x, w.y)):
		return false
	var d: Vector2i = celda + v + w
	return not tramos.has(Vector4i(d.x, d.y, -v.x, -v.y)) and not tramos.has(Vector4i(d.x, d.y, -w.x, -w.y))


## 3/12/2026 · ESQUINA REDONDA (Pablo: «crea una piscina con formas redondeadas tipo orilla de una playa»; «redondéalas»). En la esquina convexa `punta` de una casilla de
## tierra que da al agua por `v1` y por `v2`, la playa y el talud giran un cuarto de vuelta alrededor de la esquina con el mismo perfil con el que acaban los dos tramos ahí
## (mismo ruido en `punta`, sin recoger), así que casan con ellos: la línea de agua dibuja un arco en vez del ángulo recto. Devuelve los triángulos añadidos.
static func _esquina_redonda(st_playa: SurfaceTool, st_talud: SurfaceTool, punta: Vector3, v1: Vector3, v2: Vector3, rango: Vector2, talud_k: float, tope: float,
		y_alto: float, y_bajo: float, y_agua: float, ruido: FastNoiseLite) -> int:
	var a: float = maxf(alcance_en(ruido, punta, rango), ESQUINA_ALCANCE_MIN)
	var n2: float = clampf(ruido.get_noise_2d(punta.x + 91.7, punta.z + 33.1) * 1.5, -1.0, 1.0) * 0.5 + 0.5
	var e: float = talud_k * (0.75 + 0.5 * n2)
	var d_toe: float = minf(a + e, tope)
	a = minf(a, d_toe - 0.12) if d_toe > 0.2 else a
	# (distancia desde la esquina, y): el mismo perfil que los tramos (`perfil`), pero la playa arranca EN la esquina (con el perfil de antes, un arco de radio
	# −ENTRANTE se doblaría sobre sí mismo).
	var pu: Array = perfil(a, d_toe, y_alto, y_agua, y_bajo)
	var playa: Array = []
	for q in pu[0]:
		playa.append(Vector2(maxf((q as Vector2).x, 0.0), (q as Vector2).y))
	var tris: int = 0
	var pf_prev: Array = []
	var pt_prev: Array = []
	var dir_prev: Vector3 = v1
	for i in range(ESQUINA_PASOS + 1):
		var ang: float = PI * 0.5 * float(i) / ESQUINA_PASOS
		var dir: Vector3 = v1 * cos(ang) + v2 * sin(ang)
		var pf: Array = []
		for q in playa:
			var qq: Vector2 = q
			pf.append([punta + dir * qq.x + Vector3.UP * qq.y, Vector2(-dir.x, -dir.z) * 2.0 * maxf(qq.x, 0.0)])
		var pt: Array = []
		for q2 in pu[1]:
			var qq2: Vector2 = q2[0]
			pt.append([punta + dir * qq2.x + Vector3.UP * qq2.y, q2[1]])
		if not pf_prev.is_empty():
			var medio: Vector3 = (dir + dir_prev).normalized()
			for j in range(pf.size() - 1):
				tris += _quad(st_playa, pf_prev[j], pf[j], pf[j + 1], pf_prev[j + 1], medio, false)
			for j in range(pt.size() - 1):
				tris += _quad(st_talud, pt_prev[j], pt[j], pt[j + 1], pt_prev[j + 1], medio, true)
		pf_prev = pf
		pt_prev = pt
		dir_prev = dir
	return tris


## 3/12/2026 · RINCÓN REDONDO. En el rincón del agua `punta` (esquina de una casilla de agua con tierra por `v` —la playa avanza hacia `v`— y por `w` —la playa avanza hacia −`w`—)
## las dos playas acaban con el mismo perfil (mismo ruido en `punta`) y se cortaban en ángulo recto. Se pone delante del rincón la misma playa y el mismo talud doblados en arco:
## cada punto del perfil (canto, media playa, línea de agua, medio talud, pie) es un arco de radio `RINCON_RADIO` tangente a las dos orillas a esa distancia de los cantos.
## En las tangencias coincide con las dos playas (misma altura), así que la línea de agua dibuja un arco sea cual sea la altura a la que se pinte la lámina. Devuelve los triángulos.
static func _rincon_redondo(st_playa: SurfaceTool, st_talud: SurfaceTool, punta: Vector3, v: Vector3, w: Vector3, rango: Vector2, talud_k: float, tope: float,
		y_alto: float, y_agua: float, y_bajo: float, ruido: FastNoiseLite) -> int:
	var a: float = alcance_en(ruido, punta, rango)
	var n2: float = clampf(ruido.get_noise_2d(punta.x + 91.7, punta.z + 33.1) * 1.5, -1.0, 1.0) * 0.5 + 0.5
	var d_toe: float = minf(a + talud_k * (0.75 + 0.5 * n2), tope)
	a = minf(a, d_toe - 0.12) if d_toe > 0.2 else a
	# Los anillos son los puntos del mismo perfil que los tramos (`perfil`): [distancia, y] en la playa y [distancia, y, color] en el talud.
	var pu: Array = perfil(a, d_toe, y_alto, y_agua, y_bajo)
	var playa: Array = []
	for q in pu[0]:
		playa.append([maxf((q as Vector2).x, 0.0), (q as Vector2).y])
	var talud: Array = []
	for q2 in pu[1]:
		talud.append([(q2[0] as Vector2).x, (q2[0] as Vector2).y, q2[1]])
	var hacia: Vector3 = (v - w).normalized()
	var tris: int = 0
	for parte in [[st_playa, playa, false], [st_talud, talud, true]]:
		var filas: Array = []
		for an in parte[1]:
			var dist: float = float(an[0])
			var cc: Vector3 = punta + (v - w) * (dist + RINCON_RADIO)
			var fila: Array = []
			for i in range(ESQUINA_PASOS + 1):
				var ang: float = PI * 0.5 * float(i) / ESQUINA_PASOS
				var pos: Vector3 = cc - v * RINCON_RADIO * cos(ang) + w * RINCON_RADIO * sin(ang)
				pos.y = float(an[1])
				# playa: UV2 en espejo hacia la tierra de `v` (como su tramo); talud: color por vértice.
				fila.append([pos, an[2] if bool(parte[2]) else Vector2(-v.x, -v.z) * 2.0 * maxf((pos - punta).dot(v), 0.0)])
			filas.append(fila)
		for j in range(filas.size() - 1):
			for i in range(ESQUINA_PASOS):
				tris += _quad(parte[0], filas[j][i], filas[j][i + 1], filas[j + 1][i + 1], filas[j + 1][i], hacia, bool(parte[2]))
	return tris


## Un cuadrilátero p0 p1 p2 p3 (cada punto [posición, uv2 | color]) con la cara frontal hacia (fuera + arriba). Devuelve los triángulos añadidos (2).
static func _quad(st: SurfaceTool, p0: Array, p1: Array, p2: Array, p3: Array, hacia: Vector3, con_color: bool) -> int:
	var ref: Vector3 = hacia + Vector3.UP
	for tri in [[p0, p1, p2], [p0, p2, p3]]:
		var a: Vector3 = tri[0][0]
		var b: Vector3 = tri[1][0]
		var c: Vector3 = tri[2][0]
		var geo: Vector3 = (b - a).cross(c - a)
		if geo.length_squared() < 0.0000001:
			continue
		var orden: Array = [0, 1, 2] if geo.dot(ref) < 0.0 else [0, 2, 1]
		for i in orden:
			var vt: Array = tri[i]
			var pos: Vector3 = vt[0]
			st.set_uv(Vector2(pos.x, pos.z))
			if con_color:
				st.set_color(vt[1] as Color)
			else:
				st.set_uv2(vt[1] as Vector2)
				st.set_color(Color(0.0, 0.0, 0.0, 1.0))      # negro = «textura con la posición real del mundo» en el shader del suelo (ver pm_tex)
			st.add_vertex(pos)
	return 2


# ---------------------------------------------------------------------------------------------------------------------
#  LABIO IRREGULAR DEL CAUCE HONDO (estanque de Bosque_01; 29/11, opción «labio irregular y color» de Pablo)
# ---------------------------------------------------------------------------------------------------------------------
## El cauce hondo (casillas `c` dibujadas como foso, PozoCauce3D) tiene una pared de 0,94 u y su arista de arriba recta. Aquí una malla de DOS superficies para todo el cauce, SOLO dibujo:
##   · LABIO (material del suelo, UV2 en espejo): la hierba/tierra de la casilla de al lado ENTRA sobre el foso `LABIO_VUELO_MIN`..`LABIO_VUELO_MAX` u según un ruido de coordenadas de mundo
##     (las casillas vecinas casan) y cae un poco, como un borde de tierra con vuelo; arranca `ENTRANTE` u antes del canto, 1 cm sobre la cara de arriba.
##   · FRENTE del vuelo (el material de la pared del pozo, con color por vértice de tierra clara a oscura): baja `LABIO_CAIDA` u y deja la pared de roca oscura debajo.
##   · CANTOS rodados encima del labio (la malla de canto de siempre).
## No cambia alturas, colisión, estados del foso ni el agua. La maqueta lo reconstruye cada vez que cambia el estado de una casilla `c` (como los bordes de BordePiedras3D).
const LABIO_VUELO_MIN: float = 0.03
const LABIO_VUELO_MAX: float = 0.30
const LABIO_CAIDA: float = 0.30
const LABIO_RUIDO_FRECUENCIA: float = 0.55
const LABIO_RUIDO_SEMILLA: int = 29112027
const LABIO_COLOR_ALTO: Color = Color(0.85, 0.78, 0.65)
const LABIO_COLOR_MEDIO: Color = Color(0.55, 0.50, 0.42)
const LABIO_COLOR_BAJO: Color = Color(0.34, 0.32, 0.30)
const LABIO_CANTOS_DE_CADA_5: int = 2
## Cuánto se «dobla» la textura del suelo bajo el labio (UV2 = −hacia × este factor × lo que sale del canto): 2 = en espejo, 1 = se arrastra la del canto.
const LABIO_UV2_ESPEJO: float = 2.0


static func ruido_labio() -> FastNoiseLite:
	var r := FastNoiseLite.new()
	r.seed = LABIO_RUIDO_SEMILLA
	r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	r.frequency = LABIO_RUIDO_FRECUENCIA
	r.fractal_type = FastNoiseLite.FRACTAL_FBM
	r.fractal_octaves = 2
	return r


## `bordes`: [{c: casilla de TIERRA, v: hacia el foso, y_alto}]. Devuelve {malla, cantos, tris, bordes} como `construir`.
static func construir_labio_cauce(bordes: Array, lado: float, mat_suelo: Material, mat_frente: Material, ruido: FastNoiseLite = null) -> Dictionary:
	var res: Dictionary = {"malla": null, "cantos": null, "tris": 0, "bordes": 0}
	if bordes.is_empty():
		return res
	if ruido == null:
		ruido = ruido_labio()
	var tramos: Dictionary = {}
	for b in bordes:
		var cc: Vector2i = b["c"]
		var vv: Vector2i = b["v"]
		tramos[Vector4i(cc.x, cc.y, vv.x, vv.y)] = true
	var st_labio := SurfaceTool.new()
	st_labio.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_labio.set_material(mat_suelo)
	var st_frente := SurfaceTool.new()
	st_frente.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mf: Material = mat_frente
	if mat_frente is BaseMaterial3D:
		var d: BaseMaterial3D = (mat_frente as BaseMaterial3D).duplicate() as BaseMaterial3D
		d.vertex_color_use_as_albedo = true
		mf = d
	st_frente.set_material(mf)
	var tfs: Array[Transform3D] = []
	var cols: Array[Color] = []
	var tris: int = 0
	for b in bordes:
		var celda: Vector2i = b["c"]
		var v: Vector2i = b["v"]
		var ya: float = float(b["y_alto"])
		var vuelo: Vector2 = (PERFILES.get(String(b.get("perfil", "natural")), PERFILES["natural"]) as Dictionary)["vuelo"]
		var tg := Vector2i(absi(v.y), absi(v.x))
		var clave := Vector4i(celda.x, celda.y, v.x, v.y)
		var paso := Vector4i(tg.x, tg.y, 0, 0)
		var hay_antes: bool = tramos.has(clave - paso) or not tramos.has(Vector4i(celda.x, celda.y, -tg.x, -tg.y))
		var hay_despues: bool = tramos.has(clave + paso) or not tramos.has(Vector4i(celda.x, celda.y, tg.x, tg.y))
		var hacia := Vector3(v.x, 0.0, v.y)
		var eje := Vector3(tg.x, 0.0, tg.y)
		var inicio: Vector3 = Vector3(celda.x + 0.5, 0.0, celda.y + 0.5) * lado + (hacia - eje) * lado * 0.5
		var prev_l: Array = []
		var prev_f: Array = []
		for i in range(PASOS + 1):
			var t: float = float(i) / PASOS
			var centro: Vector3 = inicio + eje * t * lado
			var f: float = 1.0
			if not hay_antes:
				f *= smoothstep(0.0, RECOGE_EXTREMO, t)
			if not hay_despues:
				f *= smoothstep(0.0, RECOGE_EXTREMO, 1.0 - t)
			var n: float = clampf(ruido.get_noise_2d(centro.x, centro.z) * 1.5, -1.0, 1.0) * 0.5 + 0.5
			var ov: float = lerpf(vuelo.x, vuelo.y, n) * f
			var lab: Array = [Vector2(-ENTRANTE, ya + ELEVA_ARRANQUE), Vector2(ov * 0.5, ya + 0.004), Vector2(ov, ya - 0.05)]
			var fre: Array = [Vector2(ov, ya - 0.05), Vector2(ov * 0.9, ya - 0.05 - LABIO_CAIDA * 0.45), Vector2(ov * 0.75, ya - LABIO_CAIDA)]
			var colf: Array = [LABIO_COLOR_ALTO, LABIO_COLOR_MEDIO, LABIO_COLOR_BAJO]
			var pl: Array = []
			for q in lab:
				var qq: Vector2 = q
				pl.append([centro + hacia * qq.x + Vector3.UP * qq.y, Vector2(-v.x, -v.y) * LABIO_UV2_ESPEJO * maxf(qq.x, 0.0)])
			var pf: Array = []
			for k in range(3):
				var q2: Vector2 = fre[k]
				pf.append([centro + hacia * q2.x + Vector3.UP * q2.y, colf[k]])
			if not prev_l.is_empty():
				for j in range(2):
					tris += _quad(st_labio, prev_l[j], pl[j], pl[j + 1], prev_l[j + 1], hacia, false)
					tris += _quad(st_frente, prev_f[j], pf[j], pf[j + 1], prev_f[j + 1], hacia, true)
			prev_l = pl
			prev_f = pf
		var sal: int = absi((celda.x * 73856093) ^ (celda.y * 19349663) ^ ((v.x * 3 + v.y * 5 + 17) * 83492791))
		if sal % 5 < LABIO_CANTOS_DE_CADA_5:
			var rng := RandomNumberGenerator.new()
			rng.seed = sal + LABIO_RUIDO_SEMILLA
			for k in range(1 + sal % 2):
				var p: Vector3 = inicio + eje * rng.randf_range(0.15, 0.85) * lado
				var diam: float = rng.randf_range(CANTO_MIN, CANTO_MAX)
				p += hacia * rng.randf_range(0.0, 0.2)
				p.y = ya + diam * 0.12
				tfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(diam, diam * 0.57, diam * 0.79)), p))
				cols.append(Color("777564").lerp(Color("AEA48A"), rng.randf()))
	if tris == 0:
		return res
	st_labio.index()
	st_labio.generate_normals()
	st_frente.index()
	st_frente.generate_normals()
	var malla := ArrayMesh.new()
	st_labio.commit(malla)
	st_frente.commit(malla)
	res["malla"] = malla
	res["tris"] = tris
	res["bordes"] = bordes.size()
	if not tfs.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = BordePiedras3D._malla_canto(true)
		mm.instance_count = tfs.size()
		for i in range(tfs.size()):
			mm.set_instance_transform(i, tfs[i])
			mm.set_instance_color(i, cols[i])
		res["cantos"] = mm
	return res

## Parámetros del AGUA según el perfil dominante del suelo del nivel (profundidad general, v2 30/11). dens = absorción extra, oscuro = multiplicador de lo que se ve, centro = oscurecimiento
## extra en el centro del foso (el borde queda más claro y transparente), borde/ancho = banda de oclusión junto a las paredes, realce/velo = aclarado del fondo y velo de color, hondo = color propio del agua profunda.
## En cueva (roca) menos oscuridad y color propio más vivo y claro: el agua tiene que SEGUIR VIÉNDOSE en una sala casi a oscuras.
const AGUA_POR_PERFIL: Dictionary = {
	"natural": {"dens": 1.8, "oscuro": 0.9, "centro": 0.7, "realce": 1.6, "velo": 0.25, "borde": 0.15, "ancho": 0.8},
	"blando": {"dens": 1.5, "oscuro": 0.9, "centro": 0.8, "realce": 1.5, "velo": 0.3, "borde": 0.15, "ancho": 0.8},
	"roca": {"dens": 1.0, "oscuro": 1.0, "centro": 0.85, "realce": 2.4, "velo": 1.1, "borde": 0.0, "ancho": 0.8, "hondo": Color(0.10, 0.52, 0.72)},
	"construido": {"dens": 1.8, "oscuro": 0.9, "centro": 0.7, "realce": 1.6, "velo": 0.25, "borde": 0.15, "ancho": 0.8},
}

