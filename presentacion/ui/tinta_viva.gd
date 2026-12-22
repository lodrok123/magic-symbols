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

## --- Un trazo: `anchos` y `tiempos` van en paralelo a sus puntos ---
var anchos: PackedFloat32Array = PackedFloat32Array()
var tiempos: PackedFloat32Array = PackedFloat32Array()


func punto(velocidad: float, ahora: float) -> void:
	var objetivo: float = lerpf(GROSOR_LENTO, GROSOR_RAPIDO, clampf(velocidad / VEL_FINA, 0.0, 1.0))
	anchos.append(objetivo if anchos.is_empty() else lerpf(anchos[anchos.size() - 1], objetivo, SUAVIZA_GROSOR))
	tiempos.append(ahora)


## Al levantar la pluma los últimos puntos se afinan.
func levantar() -> void:
	var n: int = anchos.size()
	var cola: int = mini(4, n - 1)
	for k in range(cola):
		var i: int = n - 1 - k
		anchos[i] *= lerpf(0.55, 0.95, float(k) / float(maxi(cola, 1)))


## Pinta un trazo. `tinta` = instancia con sus anchos (null, o de otro tamaño: grosor fijo de siempre). `humeda` → `seca` según la edad de cada punto.
static func dibujar(lienzo: CanvasItem, pts: PackedVector2Array, tinta: RefCounted, ahora: float, seca: Color, humeda: Color, grosor_fijo: float = 3.0, k_grosor: float = 1.0) -> void:
	if pts.size() < 2:
		return
	if tinta == null or (tinta.get("anchos") as PackedFloat32Array).size() != pts.size():
		lienzo.draw_polyline(pts, seca, grosor_fijo, true)
		return
	var an: PackedFloat32Array = tinta.get("anchos")
	var ti: PackedFloat32Array = tinta.get("tiempos")
	for i in range(pts.size()):
		var g: float = an[i] * k_grosor
		var col: Color = humeda.lerp(seca, clampf((ahora - ti[i]) / T_SECADO, 0.0, 1.0))
		if i > 0:
			lienzo.draw_line(pts[i - 1], pts[i], col, (an[i - 1] * k_grosor + g) * 0.5, true)
		lienzo.draw_circle(pts[i], g * 0.5, col)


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
