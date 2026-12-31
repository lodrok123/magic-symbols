extends RefCounted

## LAS CASILLAS DE UN HECHIZO, vistas desde arriba (21/12/2026, tanda 3 de docs/PROPUESTA_DIBUJO_SATISFACTORIO_2026-12-21.md; amplía MS-197). El libro pinta con esto qué casillas toca
## la página antes de lanzarla, y cuáles pone cada glifo. Es un ESQUEMA en suelo llano y sin obstáculos: el recorrido real (muros, agua, enemigos) lo sigue diciendo el indicador al apuntar
## (`PrevisionHechizo`). Las medidas NO se inventan aquí: salen de los campos del `Hechizo` y, para los volúmenes, del mismo rasterizado del juego (`Lanzador3D.GeometriaV2.celdas`).
## 27/12/2026 (MS-1041) · EL LIBRO DICE LA VERDAD: «rebota» y «persigue» solo donde actúan (si no, «sin efecto»); sin onda del Pulso con Suelo; y con Posición el haz, la flecha y la fila de Suelo
## se pintan desde el punto apuntado, no desde la jugadora. Interruptor: `VERAZ` (false = el esquema y las notas de antes).
##
## Coordenadas: la jugadora en (0, 0) mirando a +x; y = de lado. `calcular` devuelve
##   {golpe: {Vector2i: true}   donde actúa,
##    paso:  {Vector2i: true}   por donde vuela sin quedarse (la ruta de una flecha),
##    onda:  {Vector2i: true}   lo que alcanza el pulso ᚱ junto al punto donde nace (por agua y vetas llega más lejos),
##    apuntas: bool             nace donde apuntas: el dibujo lo pone a `DONDE_APUNTAS` casillas,
##    nota: String}             lo que un esquema plano no puede decir («rebota 2 veces», «te sigue»)
## Sin `class_name`: se usa por `preload`.

const DONDE_APUNTAS: int = 3                   ## = Lanzador3D.ALCANCE_ORIGEN (el borde del anillo): solo es dónde se dibuja
const NOTA_REBOTE_NADA: String = "Rebote: sin efecto"              ## cortas a propósito: el hueco del libro mide 130 px y a 13 px «Rebote: aquí no hace nada» (156 px) se cortaba
const NOTA_BUSCAR_NADA: String = "Buscar: sin efecto"
const NOTA_PULSO_NADA: String = "Pulso: sin onda"                  ## no «sin efecto»: el Pulso sí cuenta para la potencia (`Sigils.cuenta_dano`), y Rebote y Buscar no

## 27/12/2026 (MS-1041): el libro solo promete lo que el juego hace (ver la cabecera). Con false, `calcular` devuelve las casillas y las notas de antes.
static var VERAZ: bool = true
## 27/12/2026 (MS-1041): notas de Carga (`tarda`, `pega ×`, o `luego:` si la Carga es un «al impactar») y de Permanencia (`dura`). Solo salen si el hechizo lleva ese glifo. Con false, las notas de antes.
static var TIEMPOS: bool = true
const NOTA_DONDE: String = "donde apuntes"
const NOTA_DURA_IGUAL: String = "dura lo mismo"


## 27/12/2026 (MS-1041): la rama del esquema que le toca a `h` ("" sin hechizo o sin elemento). Es el único criterio: lo usan `calcular` y `sin_efecto`. El orden importa.
static func rama_de(h: Hechizo) -> String:
	if h == null or h.elemento == "":
		return ""
	if h.toque:
		return "toque"
	if h.es_piedra_tierra():
		return "piedra"
	if h.suelo:
		return "suelo"
	if h.haz:
		return "haz"
	if h.orbita:
		return "orbita"
	if h.es_plataforma_tierra():
		return "plataforma"
	if h.proyectil:
		return "proyectil"
	return "volumen"


## 27/12/2026 (MS-1041): los glifos de la receta que aquí no hacen nada, por su id. Es una pregunta sobre el juego: no depende de `VERAZ`. El Rebote actúa en lo que viaja (flecha y muro que viaja) y en el haz;
## Buscar, en la flecha, en el haz (29/12: hereda los glifos, `HechizoVivo.HAZ_HEREDA_GLIFOS`) y en la órbita; en el toque, Buscar sí (31/12: la bola espera y va al que se acerque) y el Rebote no; el Pulso nunca lo suelta lo plantado con Suelo (ahí sigue contando para la potencia, como glifo ofensivo: lo que no hace es su onda).
static func sin_efecto(h: Hechizo) -> PackedStringArray:
	var nada: PackedStringArray = PackedStringArray()
	var rama: String = rama_de(h)
	if rama == "":
		return nada
	var avanza: bool = rama == "suelo" and GlifoSuelo.es_avance(h)      # 31/12: el suelo que avanza rebota y (menos la tierra) busca
	if h.rebotes > 0 and not (avanza or rama == "proyectil" or (rama == "volumen" and h.volumen_viaja) or (rama == "haz" and HechizoVivo.HAZ_HEREDA_GLIFOS)):      # 26/12: el haz hereda los glifos
		nada.append("rebote")
	if h.busca > 0.0 and not (avanza and h.elemento != "tierra") and rama != "proyectil" and rama != "orbita" and rama != "toque" and not (rama == "haz" and HechizoVivo.HAZ_HEREDA_GLIFOS):
		nada.append("buscar")
	if h.resuena > 0.0 and rama == "suelo" and not (GlifoSuelo.PULSO_AL_SALTAR and _es_trampa(h)):      # 27/12/2026 (MS-1041): con `PULSO_AL_SALTAR` la trampa sí suelta la onda al explotar
		nada.append("raido")
	return nada


## El esquema de `h` (ver la cabecera del archivo). Con `VERAZ` (27/12, MS-1041) las notas y la onda callan lo que no actúa (`sin_efecto`) y con Posición el haz y la flecha salen del punto apuntado.
static func calcular(h: Hechizo) -> Dictionary:
	var r: Dictionary = {"golpe": {}, "paso": {}, "onda": {}, "apuntas": false, "nota": ""}
	if h == null or h.elemento == "":
		return r
	var golpe: Dictionary = r["golpe"]
	var paso: Dictionary = r["paso"]
	var notas: PackedStringArray = PackedStringArray()
	var fines: Array = []                      # donde acaba cada cosa: de ahí sale el pulso
	var nada: PackedStringArray = sin_efecto(h) if VERAZ else PackedStringArray()
	var salida: int = DONDE_APUNTAS if (VERAZ and h.en_punto) else 0      # 27/12 (MS-1041): de dónde salen el haz y la flecha
	match rama_de(h):
		"toque":
			golpe[Vector2i(1, 0)] = true
			fines.append(Vector2i(1, 0))
		"piedra":
			golpe[Vector2i(0, 0)] = true
			notas.append("te sigue")
			fines.append(Vector2i(0, 0))
		"suelo":
			_suelo(h, golpe, paso, fines)
			if h.glifos.has("posicion"):
				r["apuntas"] = true
		"haz":
			_haces(h, golpe, fines, salida)
			if salida > 0:
				r["apuntas"] = true
		"orbita":
			for x in range(-1, 2):
				for y in range(-1, 2):
					if x != 0 or y != 0:
						golpe[Vector2i(x, y)] = true
			notas.append("gira a tu alrededor")
			fines.append(Vector2i(0, 0))
		"plataforma":
			for i in range(h.longitud_plataforma_tierra()):
				golpe[Vector2i(DONDE_APUNTAS + i, 0)] = true
			r["apuntas"] = true
			fines.append(Vector2i(DONDE_APUNTAS, 0))
		"proyectil":
			_proyectil(h, golpe, paso, fines, salida)
			if salida > 0:
				r["apuntas"] = true
		_:
			_volumen(h, r, fines)
	if h.rebotes > 0:
		if nada.has("rebote"):
			notas.append(NOTA_REBOTE_NADA)
		else:
			notas.append("rebota %s" % ["1 vez" if h.rebotes == 1 else "%d veces" % h.rebotes])
	if h.busca > 0.0:
		if h.toque:
			notas.append_array(["espera en bola", "va al que se acerque"])      # dos cortas: juntas no caben en el hueco
		else:
			notas.append(NOTA_BUSCAR_NADA if nada.has("buscar") else "persigue")
	if h.retorna and not h.orbita:
		notas.append("vuelve")
	if h.rafaga:
		notas.append("%d seguidas" % h.copias)
	if bool(r["apuntas"]) and not TIEMPOS:
		notas.append(NOTA_DONDE)
	if nada.has("raido"):
		notas.append(NOTA_PULSO_NADA)
	elif h.resuena > 0.0:
		for f in fines:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if not golpe.has(f + d):
					(r["onda"] as Dictionary)[f + d] = true
	if TIEMPOS:
		# 27/12/2026 (MS-1041): el libro enseña tres notas. Delante, lo que el esquema no puede dibujar y más cambia la decisión; «donde apuntes», lo último (la mira ya está dibujada).
		var delante: PackedStringArray = _notas_de_tiempo(h)
		delante.append_array(notas)
		notas = delante
		if bool(r["apuntas"]):
			notas.append(NOTA_DONDE)
	r["nota"] = " · ".join(notas)
	return r


# -------------------------------------------------------------------------------------------- 27/12/2026 (MS-1041): Carga y Permanencia

static func _notas_de_tiempo(h: Hechizo) -> PackedStringArray:
	var notas: PackedStringArray = PackedStringArray()
	# La Carga entre dos formas no es carga: al impactar sale otro hechizo. Solo lo dispara un proyectil que se para (`Hechizo.DISPARADOR["eventos"]`): en las demás ramas el hijo no nace y no se promete.
	if not h.hijo_siguiente.is_empty() and rama_de(h) == "proyectil":
		notas.append("luego: %s" % _forma_del_hijo(h.hijo_siguiente.get("glifos", {}) as Dictionary))
	if h.glifos.has("retardo") and h.retardo > 0.0:
		notas.append("tarda %s s" % _num(h.retardo))
		if h.potencia > 1.001 and _pega(h):
			notas.append("pega ×%s" % _num(h.potencia))
	if h.glifos.has("permanencia"):
		var sin: Hechizo = h.copiar()
		var aporte: float = float(((Sigils.GLIFOS["permanencia"]["modificadores"] as Array)[0] as Dictionary)["valor"]) * float(int(h.glifos["permanencia"])) * Sigils.quality_factor(h.calidad)
		sin.permanencia = maxf(h.permanencia - aporte, 0.0)
		var dura: float = queda_s(h)
		notas.append(NOTA_DURA_IGUAL if dura <= 0.0 or absf(dura - queda_s(sin)) < 0.05 else "dura %s s" % _num(dura))
	return notas


## 27/12/2026 (MS-1041): segundos que dura lo que el hechizo deja en el mundo y que la Permanencia puede alargar (zona, bloque, protección, trampa, piedra, orbes). 0 = no deja nada así
## (el haz golpea una vez; el charco del agua dura lo que dura, con o sin el glifo). En lo que viaja, contado desde que llega. Las reglas son las de `HechizoVivo` y `GlifoSuelo`.
static func queda_s(h: Hechizo) -> float:
	var vida: float = h.persiste + h.permanencia
	match rama_de(h):
		"piedra":
			return vida
		"suelo":
			if GlifoSuelo.es_escalera(h):
				return GlifoSuelo.vida_escalera(h)
			return GlifoSuelo.vida_de(GlifoSuelo.Caso.TRAMPA if _es_trampa(h) else GlifoSuelo.Caso.CAPA_TIERRA, h)
		"plataforma":
			return maxf(vida, 1.0)
		"orbita":
			return clampf(vida, HechizoVivo.ORBITA_VIDA_MIN_S, Hechizo.LIM_VIDA_S)
		"proyectil":
			if h.retorna or (h.elemento == "tierra" and h.permanencia <= 0.0 and h.solidez <= 0.0):
				return 0.0                              # la que vuelve no deja nada; la flecha de tierra sin Permanencia solo golpea
			return _queda_materia(h, vida)
		"toque", "volumen":
			if h.estalla:
				return maxf(maxf(vida, Hechizo.ESTALLIDO_MIN_S), HechizoVivo.tiempo_de_crecer(h.crece, h.escala_nace, maxf(h.semieje_x, h.semieje_z)))
			if h.volumen_viaja:
				var s: float = 0.0
				if h.solidez > 0.0:
					s = HechizoVivo.COLA_SOLIDEZ_S if h.retorna else maxf(vida, HechizoVivo.VIDA_MIN_SOLIDEZ_V2)
				if h.estado_materia in ["plasma", "gas", "campo"]:
					var vel: float = h.velocidad if h.velocidad > 0.0 else Hechizo.VELOCIDAD_VIAJE_DEFECTO
					s = maxf(s, maxf((2.0 * float(h.geo()["z"]) + 1.0) / vel + h.permanencia, h.intervalo))      # lo que tarda en pasar por la última casilla + Permanencia
				return s
			return _queda_materia(h, vida)
	return 0.0


static func _queda_materia(h: Hechizo, vida: float) -> float:
	var s: float = maxf(vida, HechizoVivo.VIDA_MIN_SOLIDEZ_V2) if h.solidez > 0.0 else 0.0
	match h.estado_materia:
		"solido":
			s = maxf(s, vida if vida > 0.0 else Lanzador3D.DURACION_TIERRA)
		"plasma", "gas", "campo":
			s = maxf(s, maxf(vida, h.intervalo))
	return s


## ¿Lo que planta Suelo en terreno llano es una trampa? (la misma regla que `GlifoSuelo.decidir_materia`: ni sólido frío ni sólido denso).
static func _es_trampa(h: Hechizo) -> bool:
	var m: Dictionary = Materia.de(h)
	return not (Materia.es_solido(m) and Materia.enfria(m)) and not Materia.golpea(m)


## ¿El daño de ESTE hechizo (con su `potencia`) llega a un enemigo en esta rama? Medido el 27/12: la zona de plasma, gas o campo golpea con la runa, sin el Hechizo, así que la Carga no la hace pegar más.
static func _pega(h: Hechizo) -> bool:
	if h.dano <= 0.0:
		return false
	match rama_de(h):
		"proyectil", "haz", "orbita":
			return true
		"suelo":
			return _es_trampa(h)
		"toque":
			return true                                  # el toque cargado golpea con su Hechizo, también el de fuego (meta `toque_cargado`, hechizo_vivo_zonas.gd)
		"volumen":
			return h.estalla or not (h.estado_materia in ["plasma", "gas", "campo"])
	return false


static func _forma_del_hijo(glifos: Dictionary) -> String:
	var vertical: int = int(glifos.get("linea_z", 0))
	var horizontal: int = int(glifos.get("linea_x", 0))
	if glifos.has("barrera") or (vertical > 0 and vertical >= horizontal):
		return "muro"
	if horizontal > 0 and not glifos.has("flecha"):
		return "haz"
	return "flecha"


## Con coma y sin ceros de más: «2», «1,5».
static func _num(v: float) -> String:
	var x: float = snappedf(v, 0.1)
	return str(roundi(x)) if is_equal_approx(x, roundf(x)) else ("%.1f" % x).replace(".", ",")


## ᛒ: a los pies, o (tierra) en la casilla de delante; con flecha, el tramo de losas o (26/12/2026) el reguero de `GlifoSuelo`. 27/12 (MS-1041, `VERAZ`): con Posición la fila sale del punto apuntado,
## como en el juego: el reguero empieza EN la casilla apuntada y el tramo de tierra (y la escalera), en la de después.
static func _suelo(h: Hechizo, golpe: Dictionary, paso: Dictionary, fines: Array) -> void:
	if GlifoSuelo.es_avance(h):
		# 31/12: por donde pasa, `paso`; donde se queda, `golpe` (suponiendo que no choca con nada)
		var f: Dictionary = SueloAvanza.figura(h)
		var x0: int = DONDE_APUNTAS if h.glifos.has("posicion") else 0
		var fin: int = x0 + SueloAvanza.alcance(h)
		var ancho: int = int(f["ancho"])
		for y in range(-((ancho - 1) >> 1), (ancho >> 1) + 1):
			for i in int(f["largo"]):
				if fin - i >= (x0 if h.glifos.has("posicion") else 1):
					golpe[Vector2i(fin - i, y)] = true
					fines.append(Vector2i(fin - i, y))
			for x in range(x0 if h.glifos.has("posicion") else 1, fin):
				if not golpe.has(Vector2i(x, y)):
					paso[Vector2i(x, y)] = true
		return
	if GlifoSuelo.es_fila(h):
		var reguero: bool = GlifoSuelo.es_reguero(h)
		var n: int = GlifoSuelo.largo_reguero(h) if reguero else GlifoSuelo.largo_tramo(h)
		var primera: int = 1
		if VERAZ and h.glifos.has("posicion"):
			primera = DONDE_APUNTAS if reguero else DONDE_APUNTAS + 1
		var onda_trampas: bool = GlifoSuelo.PULSO_AL_SALTAR and _es_trampa(h)      # 27/12/2026 (MS-1041): cada trampa suelta su onda
		if GlifoSuelo.es_de_traves(h):
			# 27/12/2026 (MS-1041): fila de través, centrada en la casilla de delante (o la apuntada); con número par la de más va a y = +1.
			var x: int = (DONDE_APUNTAS + (0 if reguero else 1)) if (VERAZ and h.glifos.has("posicion")) else 1
			for y in range(-((n - 1) >> 1), (n >> 1) + 1):
				golpe[Vector2i(x, y)] = true
				if onda_trampas:
					fines.append(Vector2i(x, y))
			if not onda_trampas:
				fines.append(Vector2i(x, 0))
			return
		for i in range(primera, primera + n):
			golpe[Vector2i(i, 0)] = true
			if onda_trampas:
				fines.append(Vector2i(i, 0))
		if not onda_trampas:
			fines.append(Vector2i(primera + n - 1, 0))
		return
	var c := Vector2i(0, 0)
	if h.glifos.has("posicion"):
		c = Vector2i(DONDE_APUNTAS, 0)
	elif h.elemento == "tierra":
		c = Vector2i(1, 0)
	golpe[c] = true
	fines.append(c)


## Una flecha (o sus copias en abanico, `HechizoVivo.salida_de_copia`): vuela `distancia_max` casillas y actúa donde se para. `salida` = casillas por delante de la jugadora desde las que sale
## (27/12, MS-1041: `DONDE_APUNTAS` con Posición; 0 si no). La casilla de salida no se pinta como paso.
static func _proyectil(h: Hechizo, golpe: Dictionary, paso: Dictionary, fines: Array, salida: int = 0) -> void:
	var n: int = maxi(h.copias, 1)
	var origen := Vector2i(salida, 0)
	for i in range(n):
		var ang: float = 0.0 if n == 1 else deg_to_rad(lerpf(-h.dispersion * 0.5, h.dispersion * 0.5, float(i) / float(n - 1)))
		var lado: float = 0.0 if n == 1 else (float(i) - float(n - 1) * 0.5) * h.separacion
		var dir := Vector2(cos(ang), sin(ang))
		var pasos: int = maxi(int(ceilf(h.distancia_max * 2.0)), 1)
		var ultima: Vector2i = origen
		for k in range(1, pasos + 1):
			var p: Vector2 = Vector2(0.5 + float(salida), 0.5 + lado) + dir * (h.distancia_max * float(k) / float(pasos))
			var c := Vector2i(int(floorf(p.x)), int(floorf(p.y)))
			if c != origen:
				paso[c] = true
				ultima = c
		golpe[ultima] = true
		fines.append(ultima)
		if h.radio_explosion > 0.0:
			_disco(golpe, ultima, h.radio_explosion)
	for c in golpe:
		paso.erase(c)


## 29/12/2026 (MS-1110): el haz, uno por copia. El reparto del abanico es el del juego (`HechizoVivo.salida_de_copia`) y las casillas, la recta de cada haz muestreada a un cuarto de casilla, como
## `HechizoVivo._haz_celdas`: por eso los haces se juntan cerca de la mano. No se pinta la casilla de la que salen.
static func _haces(h: Hechizo, golpe: Dictionary, fines: Array, salida: int = 0) -> void:
	var n: int = maxi(h.copias, 1) if HechizoVivo.HAZ_HEREDA_GLIFOS and h.profundidad == 0 else 1
	var origen := Vector2i(salida, 0)
	var pasos: int = maxi(int(ceilf(h.alcance_haz * 4.0)), 1)
	for i in range(n):
		var s: Dictionary = HechizoVivo.salida_de_copia(h, i, n, Vector3.RIGHT)
		var dir := Vector2((s["dir"] as Vector3).x, (s["dir"] as Vector3).z)
		var desvio: Vector3 = (s["desvio"] as Vector3) / Terreno3D.casilla
		var ultima: Vector2i = origen
		for k in range(pasos + 1):
			var p: Vector2 = Vector2(0.5 + float(salida) + desvio.x, 0.5 + desvio.z) + dir * (h.alcance_haz * float(k) / float(pasos))
			var c := Vector2i(int(floorf(p.x)), int(floorf(p.y)))
			if c != origen:
				golpe[c] = true
				ultima = c
		if not fines.has(ultima):
			fines.append(ultima)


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
