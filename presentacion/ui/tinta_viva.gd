extends RefCounted

## TINTA VIVA (21/12/2026, Pablo: «que se sienta el dibujar satisfactorio sin perder el control»; docs/PROPUESTA_DIBUJO_SATISFACTORIO_2026-12-21.md, tanda 2).
## Lo que hace que el trazo del libro parezca tinta y no una línea: grosor que sigue la velocidad de la mano, brillo de tinta fresca que se seca, el vuelo del trazo a su
## hueco y el sonido de la pluma. Solo ASPECTO y sonido: los puntos que lee el reconocedor son los mismos, ni uno se mueve.
## Lo usa `LibroRojo` por `preload` (no tiene `class_name`: así no hay que reimportar el proyecto). Las funciones de dibujo solo se pueden llamar desde el `_draw` de `lienzo`.

const GROSOR_LENTO: float = 4.8                ## px con la mano parada (la tinta se acumula)
const GROSOR_RAPIDO: float = 2.2               ## px a VEL_FINA px/s o más
const VEL_FINA: float = 1100.0
const SUAVIZA_GROSOR: float = 0.30             ## 0..1: cuánto se acerca cada punto al grosor que toca (sin esto el trazo sale a bultos)
const T_SECADO: float = 0.6                    ## s que tarda un punto en pasar de tinta fresca a seca
const N_VUELO: int = 40                        ## puntos con que se remuestrea cada trazo para el vuelo

## 29/12/2026 · TRAZO BONITO: el trazo se curva entre los puntos del ratón, se afina en las puntas y solo lleva uniones redondas donde gira. Apagado, el dibujo de antes.
static var TRAZO_BONITO: bool = true
const PASO_JUNTO: float = 4.0                  ## px entre puntos: la mano parada (se promedia del todo)
const LARGO_PUNTA: float = 16.0                ## px del principio en los que la línea se afina (el final, ×1,5)
const PERGAMINO: Color = Color(0.96, 0.91, 0.79)    ## el fondo: la tinta con alfa se mezcla antes, para que las juntas no salgan como cuentas

## --- Un trazo: `anchos` y `tiempos` van en paralelo a sus puntos ---
var anchos: PackedFloat32Array = PackedFloat32Array()
var tiempos: PackedFloat32Array = PackedFloat32Array()


func punto(velocidad: float, ahora: float) -> void:
	var objetivo: float = lerpf(GROSOR_LENTO, GROSOR_RAPIDO, clampf(velocidad / VEL_FINA, 0.0, 1.0))
	anchos.append(objetivo if anchos.is_empty() else lerpf(anchos[anchos.size() - 1], objetivo, SUAVIZA_GROSOR))
	tiempos.append(ahora)


## Al levantar la pluma los últimos puntos se afinan.
func levantar() -> void:
	if TRAZO_BONITO:
		return                                     # la punta la afina `curvar`: sería doble
	var n: int = anchos.size()
	var cola: int = mini(4, n - 1)
	for k in range(cola):
		var i: int = n - 1 - k
		anchos[i] *= lerpf(0.55, 0.95, float(k) / float(maxi(cola, 1)))


## Pinta un trazo. `tinta` = instancia con sus anchos (null, o de otro tamaño: grosor fijo de siempre). `humeda` → `seca` según la edad de cada punto.
static func dibujar(lienzo: CanvasItem, pts: PackedVector2Array, tinta: RefCounted, ahora: float, seca: Color, humeda: Color, grosor_fijo: float = 3.0, k_grosor: float = 1.0, terminado: bool = true) -> void:
	if pts.size() < 2:
		return
	if tinta == null or (tinta.get("anchos") as PackedFloat32Array).size() != pts.size():
		lienzo.draw_polyline(pts, seca, grosor_fijo, true)
		return
	var an: PackedFloat32Array = tinta.get("anchos")
	var ti: PackedFloat32Array = tinta.get("tiempos")
	if TRAZO_BONITO:
		_dibujar_bonito(lienzo, curvar(pts, an, ti, terminado), ahora, seca, humeda, k_grosor)
		return
	for i in range(pts.size()):
		var g: float = an[i] * k_grosor
		var col: Color = humeda.lerp(seca, clampf((ahora - ti[i]) / T_SECADO, 0.0, 1.0))
		if i > 0:
			lienzo.draw_line(pts[i - 1], pts[i], col, (an[i - 1] * k_grosor + g) * 0.5, true)
		lienzo.draw_circle(pts[i], g * 0.5, col)


static func _dibujar_bonito(lienzo: CanvasItem, curva: Dictionary, ahora: float, seca: Color, humeda: Color, k_grosor: float) -> void:
	var pts: PackedVector2Array = curva["puntos"]
	var an: PackedFloat32Array = curva["anchos"]
	var ti: PackedFloat32Array = curva["tiempos"]
	var n: int = pts.size()
	var cols := PackedColorArray()
	for i in range(n):
		var col: Color = humeda.lerp(seca, clampf((ahora - ti[i]) / T_SECADO, 0.0, 1.0))
		cols.append(Color(PERGAMINO.lerp(Color(col, 1.0), col.a), 1.0))
	# 31/12/2026: el trazo es UNA cinta con el borde difuminado. Tramo a tramo con `draw_line`, los extremos se pisaban y dejaban una muesca cada 5 px.
	var v := PackedVector2Array()
	var cv := PackedColorArray()
	var ind := PackedInt32Array()
	for i in range(1, n):
		var d: Vector2 = pts[i] - pts[i - 1]
		if d.length() < 0.01:
			continue
		d = d.normalized()
		var base: int = v.size()
		for e in [i - 1, i]:
			var q: int = e
			var vecino: Vector2 = (pts[q] - pts[q - 1]).normalized() if q == i - 1 and q > 0 else ((pts[q + 1] - pts[q]).normalized() if q == i and q < n - 1 else d)
			# En una curva suave los dos tramos comparten la normal; en una esquina cada uno lleva la suya y la junta es un círculo.
			var nor: Vector2 = ((d + vecino).normalized() if vecino.dot(d) > 0.9 else d).orthogonal()
			var r: float = maxf(an[q] * k_grosor, 1.0) * 0.5
			for lado in [-(r + 0.5), -maxf(r - 0.5, 0.0), maxf(r - 0.5, 0.0), r + 0.5]:
				v.append(pts[q] + nor * float(lado))
				cv.append(Color(cols[q], 0.0 if absf(float(lado)) > r else 1.0))
		for k in range(3):
			ind.append_array(PackedInt32Array([base + k, base + k + 1, base + k + 5, base + k, base + k + 5, base + k + 4]))
	if not ind.is_empty():
		RenderingServer.canvas_item_add_triangle_array(lienzo.get_canvas_item(), ind, v, cv)
	lienzo.draw_circle(pts[0], an[0] * k_grosor * 0.75, cols[0], true, -1.0, true)       # la gota donde se posa la pluma
	for i in range(1, n - 1):
		if (pts[i] - pts[i - 1]).normalized().dot((pts[i + 1] - pts[i]).normalized()) <= 0.9:
			lienzo.draw_circle(pts[i], maxf(an[i] * k_grosor * 0.5, 0.4), cols[i], true, -1.0, true)


## Un trazo del ratón convertido en curva de tinta: {puntos, anchos, tiempos}. Solo dibujo: los puntos que lee el reconocedor no se tocan.
## `anchos` y `tiempos` van en paralelo a `pts`. `terminado` = false es el trazo en curso: aún sin punta final.
static func curvar(pts: PackedVector2Array, anchos_in: PackedFloat32Array, tiempos_in: PackedFloat32Array, terminado: bool) -> Dictionary:
	var n: int = pts.size()
	var puntos := PackedVector2Array()
	var an := PackedFloat32Array()
	var ti := PackedFloat32Array()
	if n < 2:
		return {"puntos": pts.duplicate(), "anchos": anchos_in.duplicate(), "tiempos": tiempos_in.duplicate()}
	# Solo los puntos muy juntos (mano lenta, donde se nota el temblor) se promedian: así no se comen las esquinas.
	var q: PackedVector2Array = pts.duplicate()
	for i in range(1, n - 1):
		var paso: float = (pts[i].distance_to(pts[i - 1]) + pts[i + 1].distance_to(pts[i])) * 0.5
		var temblor: float = clampf(1.0 - (paso - PASO_JUNTO) / 12.0, 0.0, 1.0)
		q[i] = pts[i].lerp((pts[i - 1] + pts[i] * 2.0 + pts[i + 1]) * 0.25, temblor)
	for i in range(n - 1):
		var trocitos: int = clampi(int(ceil(q[i].distance_to(q[i + 1]) / 5.0)), 1, 8)
		for j in range(trocitos):
			var k: float = float(j) / float(trocitos)
			puntos.append(q[i].cubic_interpolate(q[i + 1], q[maxi(i - 1, 0)], q[mini(i + 2, n - 1)], k))
			an.append(lerpf(anchos_in[i], anchos_in[i + 1], k))
			ti.append(lerpf(tiempos_in[i], tiempos_in[i + 1], k))
	puntos.append(q[n - 1])
	an.append(anchos_in[n - 1])
	ti.append(tiempos_in[n - 1])
	var total: float = largo_de(puntos)
	var hecho: float = 0.0
	for i in range(puntos.size()):
		if i > 0:
			hecho += puntos[i].distance_to(puntos[i - 1])
		var f: float = lerpf(0.72, 1.0, clampf(hecho / LARGO_PUNTA, 0.0, 1.0))        # la pluma se posa: empieza algo fina
		if terminado:
			var k1: float = clampf((total - hecho) / (LARGO_PUNTA * 1.5), 0.0, 1.0)
			f *= lerpf(0.28, 1.0, k1 * (2.0 - k1))                                     # y se levanta: acaba en punta
		an[i] *= f
	return {"puntos": puntos, "anchos": an, "tiempos": ti}


## --- Geometría ---

static func largo_de(pts: PackedVector2Array) -> float:
	var l: float = 0.0
	for i in range(1, pts.size()):
		l += pts[i].distance_to(pts[i - 1])
	return l


## `n` puntos repartidos por igual a lo largo del trazo (así dos trazos de distinta forma se pueden mezclar punto a punto).
static func remuestrear(pts: PackedVector2Array, n: int = N_VUELO) -> PackedVector2Array:
	var res := PackedVector2Array()
	if pts.is_empty():
		return res
	var total: float = largo_de(pts)
	if total < 0.001:
		for _i in range(n):
			res.append(pts[0])
		return res
	var i: int = 1
	var hecho: float = 0.0
	for k in range(n):
		var s: float = total * float(k) / float(n - 1)
		while i < pts.size() - 1 and hecho + pts[i].distance_to(pts[i - 1]) < s:
			hecho += pts[i].distance_to(pts[i - 1])
			i += 1
		var seg: float = pts[i].distance_to(pts[i - 1])
		res.append(pts[i - 1].lerp(pts[i], clampf((s - hecho) / seg, 0.0, 1.0) if seg > 0.0001 else 0.0))
	return res


## El trozo de un trazo entre dos fracciones (0..1) de su recorrido.
static func trozo(pts: PackedVector2Array, desde: float, hasta: float) -> PackedVector2Array:
	var res := PackedVector2Array()
	var total: float = largo_de(pts)
	if pts.size() < 2 or total < 0.001:
		return res
	var a: float = clampf(desde, 0.0, 1.0) * total
	var b: float = clampf(hasta, 0.0, 1.0) * total
	var s: float = 0.0
	for i in range(1, pts.size()):
		var seg: float = pts[i].distance_to(pts[i - 1])
		if seg > 0.0001 and s + seg >= a and s <= b:
			if res.is_empty():
				res.append(pts[i - 1].lerp(pts[i], clampf((a - s) / seg, 0.0, 1.0)))
			res.append(pts[i - 1].lerp(pts[i], clampf((b - s) / seg, 0.0, 1.0)))
		s += seg
	return res


static func caja_de(trazos: Array) -> Rect2:
	var r := Rect2()
	var primero: bool = true
	for t in trazos:
		for p in (t as PackedVector2Array):
			r = Rect2(p, Vector2.ZERO) if primero else r.expand(p)
			primero = false
	return r


## Trazos en cualquier escala → centrados en el origen y con el lado mayor de 1 (la LETRA que se guarda y se pinta en el hueco).
static func normalizar(trazos: Array) -> Array:
	var caja: Rect2 = caja_de(trazos)
	var lado: float = maxf(maxf(caja.size.x, caja.size.y), 0.001)
	var c: Vector2 = caja.get_center()
	var res: Array = []
	for t in trazos:
		var n := PackedVector2Array()
		for p in (t as PackedVector2Array):
			n.append((p - c) / lado)
		res.append(n)
	return res


## Letra ↔ listas planas de números, que es lo que aguanta el archivo de partida (JSON): [[x, y, x, y…], …].
static func a_numeros(trazos: Array) -> Array:
	var res: Array = []
	for t in trazos:
		var fila: Array = []
		for p in (t as PackedVector2Array):
			fila.append(snappedf(p.x, 0.001))
			fila.append(snappedf(p.y, 0.001))
		res.append(fila)
	return res


static func de_numeros(filas: Array) -> Array:
	var res: Array = []
	for f in filas:
		if not (f is Array):
			continue
		var pts := PackedVector2Array()
		for i in range(0, (f as Array).size() - 1, 2):
			pts.append(Vector2(float(f[i]), float(f[i + 1])))
		if pts.size() >= 2:
			res.append(pts)
	return res


## Línea de puntos (lo que FALTA por dibujar). `Control.draw_dashed_line` solo une dos puntos.
static func punteada(lienzo: CanvasItem, pts: PackedVector2Array, col: Color, grosor: float, raya: float = 7.0) -> void:
	for i in range(1, pts.size()):
		lienzo.draw_dashed_line(pts[i - 1], pts[i], col, grosor, raya, true)


## --- La pluma que se oye (la misma del libro de siempre: `Spellbook._actualizar_pluma`) ---

## Un paso del bucle de pluma: su volumen sigue la velocidad. Devuelve el reproductor (creado la primera vez), que quien llama guarda y corta con `parar_pluma`.
static func sonar_pluma(quien: Node, p: AudioStreamPlayer, velocidad: float, delta: float) -> AudioStreamPlayer:
	if not Sfx.PLUMA_ACTIVA:
		return p
	if p == null or not is_instance_valid(p):
		var flujo: AudioStream = Sfx.flujo_en_bucle("pluma_bucle")
		if flujo == null:
			return null
		Sfx._asegurar_bus_interfaz()
		p = AudioStreamPlayer.new()
		p.stream = flujo
		p.bus = Sfx.BUS_INTERFAZ
		p.volume_db = Sfx.DB_PLUMA_MIN
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		quien.add_child(p)
		p.play(randf() * maxf(flujo.get_length() - 0.5, 0.0))
		Sfx._anotar("pluma_bucle", Sfx.DB_PLUMA_MIN, 1.0)
	var objetivo: float = lerpf(Sfx.DB_PLUMA_MIN, Sfx.DB_PLUMA_MAX, clampf(velocidad / maxf(Sfx.VELOCIDAD_PLUMA, 1.0), 0.0, 1.0))
	p.volume_db += (objetivo - p.volume_db) * (1.0 - exp(-delta / maxf(Sfx.SUAVIZADO_PLUMA, 0.001)))
	return p


static func parar_pluma(p: AudioStreamPlayer) -> void:
	if p != null and is_instance_valid(p):
		Sfx.parar(p, 0.06)
