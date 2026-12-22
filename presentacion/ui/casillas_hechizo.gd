extends RefCounted

## LAS CASILLAS DE UN HECHIZO, vistas desde arriba (21/12/2026, tanda 3 de docs/PROPUESTA_DIBUJO_SATISFACTORIO_2026-12-21.md; amplía MS-197). El libro pinta con esto qué casillas toca
## la página antes de lanzarla, y cuáles pone cada glifo. Es un ESQUEMA en suelo llano y sin obstáculos: el recorrido real (muros, agua, enemigos) lo sigue diciendo el indicador al apuntar
## (`PrevisionHechizo`). Las medidas NO se inventan aquí: salen de los campos del `Hechizo` y, para los volúmenes, del mismo rasterizado del juego (`Lanzador3D.GeometriaV2.celdas`).
##
## Coordenadas: la jugadora en (0, 0) mirando a +x; y = de lado. `calcular` devuelve
##   {golpe: {Vector2i: true}   donde actúa,
##    paso:  {Vector2i: true}   por donde vuela sin quedarse (la ruta de una flecha),
##    onda:  {Vector2i: true}   lo que alcanza el pulso ᚱ junto al punto donde nace (por agua y vetas llega más lejos),
##    apuntas: bool             nace donde apuntas: el dibujo lo pone a `DONDE_APUNTAS` casillas,
##    nota: String}             lo que un esquema plano no puede decir («rebota 2 veces», «te sigue»)
## Sin `class_name`: se usa por `preload`.

const DONDE_APUNTAS: int = 3                   ## = Lanzador3D.ALCANCE_ORIGEN (el borde del anillo): solo es dónde se dibuja


static func calcular(h: Hechizo) -> Dictionary:
	var r: Dictionary = {"golpe": {}, "paso": {}, "onda": {}, "apuntas": false, "nota": ""}
	if h == null or h.elemento == "":
		return r
	var golpe: Dictionary = r["golpe"]
	var paso: Dictionary = r["paso"]
	var notas: PackedStringArray = PackedStringArray()
	var fines: Array = []                      # donde acaba cada cosa: de ahí sale el pulso
	if h.toque:
		golpe[Vector2i(1, 0)] = true
		fines.append(Vector2i(1, 0))
	elif h.es_piedra_tierra():
		golpe[Vector2i(0, 0)] = true
		notas.append("te sigue")
		fines.append(Vector2i(0, 0))
	elif h.suelo:
		_suelo(h, golpe, fines)
		if h.glifos.has("posicion"):
			r["apuntas"] = true
	elif h.haz:
		for i in range(1, int(roundf(h.alcance_haz)) + 1):
			golpe[Vector2i(i, 0)] = true
		fines.append(Vector2i(int(roundf(h.alcance_haz)), 0))
	elif h.orbita:
		for x in range(-1, 2):
			for y in range(-1, 2):
				if x != 0 or y != 0:
					golpe[Vector2i(x, y)] = true
		notas.append("gira a tu alrededor")
		fines.append(Vector2i(0, 0))
	elif h.es_plataforma_tierra():
		for i in range(h.longitud_plataforma_tierra()):
			golpe[Vector2i(DONDE_APUNTAS + i, 0)] = true
		r["apuntas"] = true
		fines.append(Vector2i(DONDE_APUNTAS, 0))
	elif h.proyectil:
		_proyectil(h, golpe, paso, fines)
	else:
		_volumen(h, r, fines)
	if h.rebotes > 0:
		notas.append("rebota %s" % ("1 vez" if h.rebotes == 1 else "%d veces" % h.rebotes))
	if h.busca > 0.0:
		notas.append("persigue")
	if h.retorna and not h.orbita:
		notas.append("vuelve")
	if h.rafaga:
		notas.append("%d seguidas" % h.copias)
	if bool(r["apuntas"]):
		notas.append("donde apuntes")
	if h.resuena > 0.0:
		for f in fines:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if not golpe.has(f + d):
					(r["onda"] as Dictionary)[f + d] = true
	r["nota"] = " · ".join(notas)
	return r


## ᛒ: a los pies, o (tierra) en la casilla de delante; con flecha, el tramo de losas de `GlifoSuelo`.
static func _suelo(h: Hechizo, golpe: Dictionary, fines: Array) -> void:
	if GlifoSuelo.es_tramo(h):
		var n: int = GlifoSuelo.largo_tramo(h)
		for i in range(1, n + 1):
			golpe[Vector2i(i, 0)] = true
		fines.append(Vector2i(n, 0))
		return
	var c := Vector2i(0, 0)
	if h.glifos.has("posicion"):
		c = Vector2i(DONDE_APUNTAS, 0)
	elif h.elemento == "tierra":
		c = Vector2i(1, 0)
	golpe[c] = true
	fines.append(c)


## Una flecha (o sus copias en abanico, `HechizoVivo.salida_de_copia`): vuela `distancia_max` casillas y actúa donde se para.
static func _proyectil(h: Hechizo, golpe: Dictionary, paso: Dictionary, fines: Array) -> void:
	var n: int = maxi(h.copias, 1)
	for i in range(n):
		var ang: float = 0.0 if n == 1 else deg_to_rad(lerpf(-h.dispersion * 0.5, h.dispersion * 0.5, float(i) / float(n - 1)))
		var lado: float = 0.0 if n == 1 else (float(i) - float(n - 1) * 0.5) * h.separacion
		var dir := Vector2(cos(ang), sin(ang))
		var pasos: int = maxi(int(ceilf(h.distancia_max * 2.0)), 1)
		var ultima := Vector2i(0, 0)
		for k in range(1, pasos + 1):
			var p: Vector2 = Vector2(0.5, 0.5 + lado) + dir * (h.distancia_max * float(k) / float(pasos))
			var c := Vector2i(int(floorf(p.x)), int(floorf(p.y)))
			if c != Vector2i(0, 0):
				paso[c] = true
				ultima = c
		golpe[ultima] = true
		fines.append(ultima)
		if h.radio_explosion > 0.0:
			_disco(golpe, ultima, h.radio_explosion)
	for c in golpe:
		paso.erase(c)


## Un volumen quieto o que viaja entero (muro, bola, barrera): las casillas del rasterizado del juego, con sus copias a los lados.
static func _volumen(h: Hechizo, r: Dictionary, fines: Array) -> void:
	var golpe: Dictionary = r["golpe"]
	var paso: Dictionary = r["paso"]
	var g: Dictionary = h.geo()
	var desde: float = 0.5
	if h.en_punto:
		r["apuntas"] = true
		desde += float(DONDE_APUNTAS)
	var n: int = maxi(h.copias, 1)
	var sep: float = maxf(2.0 * h.semieje_x + h.separacion, HechizoVivo.SEPARACION_COPIAS_MIN_CASILLAS)
	var mitad: int = floori(float(n - 1) * 0.5)
	for i in range(n):
		var o := Vector2(desde, 0.5 + float(i - mitad) * sep)
		var suyas: Array = Lanzador3D.GeometriaV2.celdas(g, o, Vector2.RIGHT, 1.0)
		for c in suyas:
			golpe[c] = true
		if h.distancia_max > 0.0:
			var avance: int = int(roundf(h.distancia_max))
			for c in suyas:
				golpe.erase(c)
				for k in range(avance):
					paso[(c as Vector2i) + Vector2i(k, 0)] = true
				golpe[(c as Vector2i) + Vector2i(avance, 0)] = true
		fines.append(Vector2i(int(floorf(o.x)) + int(roundf(h.distancia_max)), int(floorf(o.y))))
	if h.estalla:
		for f in fines:
			_disco(golpe, f, h.radio_estallido)
	for c in golpe:
		paso.erase(c)


static func _disco(donde: Dictionary, centro: Vector2i, radio: float) -> void:
	var n: int = int(ceilf(radio))
	for x in range(-n, n + 1):
		for y in range(-n, n + 1):
			if Vector2(x, y).length() <= radio + 0.001:
				donde[centro + Vector2i(x, y)] = true


## Las casillas que están en `con` y no en `sin` (lo que pone un glifo): {Vector2i: true}.
static func nuevas(con: Dictionary, sin: Dictionary) -> Dictionary:
	var res: Dictionary = {}
	for grupo in ["golpe", "paso", "onda"]:
		for c in (con.get(grupo, {}) as Dictionary):
			if not (sin.get("golpe", {}) as Dictionary).has(c) and not (sin.get("paso", {}) as Dictionary).has(c) and not (sin.get("onda", {}) as Dictionary).has(c):
				res[c] = true
	return res


## Hasta dónde llega: (la casilla más lejana por delante, la más lejana de lado), sin signo.
static func extension(r: Dictionary) -> Vector2i:
	var m := Vector2i(0, 0)
	for grupo in ["golpe", "paso", "onda"]:
		for c in (r.get(grupo, {}) as Dictionary):
			m = Vector2i(maxi(m.x, (c as Vector2i).x), maxi(m.y, absi((c as Vector2i).y)))
	return m


## Pinta la cuadrícula dentro de `caja` (solo desde el `_draw` de `lienzo`). `resaltar` = casillas que late `pulso` (0..1). `perdidas` = las que dejaría de tocar.
static func dibujar(lienzo: CanvasItem, caja: Rect2, r: Dictionary, col: Color, tinta: Color, resaltar: Dictionary = {}, pulso: float = 0.0, perdidas: Dictionary = {}, filas: int = 5, columnas: int = 11) -> void:
	var lado: float = floorf(minf(caja.size.x / float(columnas), caja.size.y / float(filas)))
	if lado < 4.0:
		return
	var o: Vector2 = caja.position + Vector2(0.0, (caja.size.y - lado * float(filas)) * 0.5)
	var cy: int = filas >> 1
	var golpe: Dictionary = r.get("golpe", {})
	var paso: Dictionary = r.get("paso", {})
	var onda: Dictionary = r.get("onda", {})
	for x in range(columnas):
		for y in range(filas):
			var c := Vector2i(x - 1, y - cy)        # una columna por detrás de la jugadora
			var q := Rect2(o + Vector2(x, y) * lado, Vector2(lado, lado)).grow(-0.75)
			lienzo.draw_rect(q, Color(tinta, 0.07))
			if golpe.has(c):
				lienzo.draw_rect(q, Color(col, 0.80))
			elif paso.has(c):
				lienzo.draw_rect(q.grow(-lado * 0.30), Color(col, 0.65))        # de paso: un punto, no la casilla llena
			elif onda.has(c):
				lienzo.draw_rect(q.grow(-1.0), Color(col, 0.55), false, 1.2)
			if resaltar.has(c):
				lienzo.draw_rect(q.grow(1.0), Color(tinta, 0.45 + 0.50 * pulso), false, 1.8)
			elif perdidas.has(c):
				lienzo.draw_line(q.position, q.end, Color(tinta, 0.45), 1.0)
	# La jugadora: un punto con su flecha de mirada.
	var pj: Vector2 = o + (Vector2(1.5, float(cy) + 0.5)) * lado
	lienzo.draw_circle(pj, lado * 0.26, tinta)
	lienzo.draw_line(pj, pj + Vector2(lado * 0.46, 0.0), tinta, 1.8, true)
	if bool(r.get("apuntas", false)):
		var a: Vector2 = o + Vector2(1.5 + float(DONDE_APUNTAS), float(cy) + 0.5) * lado
		lienzo.draw_arc(a, lado * 0.72, 0.0, TAU, 20, Color(tinta, 0.6), 1.2, true)        # la mira: nace donde apuntas
