class_name CoberturaVapor
extends RefCounted
## R1 · pantalla de vapor. Una nube de vapor ENTRE el que mira y quien es mirada corta la vista cuando cubre al menos `UMBRAL_CASILLAS` casillas de la línea que los une.
## La regla de los extremos (vapor en la casilla de uno de los dos) ya la aplica `Combate3D._ve`; aquí solo cuenta lo que hay en medio.
## Solo cuenta el estado de suelo VAPOR (no las partículas decorativas, ni VaporMaterial, ni la nube de veneno).
## Todo estático. `tramos`/`casillas` son puras (no leen el mundo); `oculta` es la que usa el juego.

## Opción de laboratorio. Apagada por defecto: la campaña no cambia.
static var activa: bool = false

## 15/12/2026 (idea «caldera de niebla»): casillas de vapor que SÍ hacen de pantalla aunque la opción general esté apagada, porque las puso una pieza
## que lo pide (la caldera con `niebla=si`). Una casilla deja de contar en cuanto se le va el vapor.
static var pantallas: Dictionary = {}


static func marcar_pantalla(c: Vector2i) -> void:
	pantallas[c] = true


static func olvidar_pantallas() -> void:
	pantallas.clear()

## Longitud cubierta (en casillas) a partir de la cual se pierde la vista. Valor inicial: se ajusta con vídeo.
const UMBRAL_CASILLAS: float = 1.0

## Por debajo de esta longitud (unidades) un roce no cuenta (esquinas, redondeos).
const LARGO_MIN: float = 0.001


## Para cada celda de `celdas` (Vector2i) que el segmento a→b atraviesa (proyectado en XZ), `{"celda": c, "largo": unidades}`.
## Las casillas son [x·casilla, (x+1)·casilla] × [y·casilla, (y+1)·casilla] (como `Terreno3D.celda_de`). Se excluyen la celda de `a` y la de `b`.
static func tramos(a: Vector3, b: Vector3, celdas: Array, casilla: float) -> Array:
	var res: Array = []
	if celdas.is_empty() or casilla <= 0.0:
		return res
	var ca := Vector2i(int(floorf(a.x / casilla)), int(floorf(a.z / casilla)))
	var cb := Vector2i(int(floorf(b.x / casilla)), int(floorf(b.z / casilla)))
	for c in celdas:
		var celda: Vector2i = c
		if celda == ca or celda == cb:
			continue
		var largo: float = _largo_en_celda(a, b, celda, casilla)
		if largo > LARGO_MIN:
			res.append({"celda": celda, "largo": largo})
	return res


## Suma, en casillas, de lo que el segmento a→b recorre por `celdas` (sin contar las de los extremos).
static func casillas(a: Vector3, b: Vector3, celdas: Array, casilla: float) -> float:
	if casilla <= 0.0:
		return 0.0
	var total: float = 0.0
	for t in tramos(a, b, celdas, casilla):
		total += float((t as Dictionary)["largo"])
	return total / casilla


## ¿La nube de vapor de suelo que hay entre `a` y `b` les corta la vista? false si la opción está apagada o no hay vapor.
static func oculta(a: Vector3, b: Vector3) -> bool:
	if Terreno3D.estados == null or (not activa and pantallas.is_empty()):
		return false
	if Terreno3D.estados.cuantas(EstadosSuelo3D.VAPOR) == 0:
		pantallas.clear()
		return false
	if activa:
		return casillas(a, b, Terreno3D.estados.celdas(EstadosSuelo3D.VAPOR), Terreno3D.casilla) >= UMBRAL_CASILLAS
	var vivas: Array = []
	for c in pantallas.keys():
		if Terreno3D.estados.tiene(c, EstadosSuelo3D.VAPOR):
			vivas.append(c)
		else:
			pantallas.erase(c)
	return not vivas.is_empty() and casillas(a, b, vivas, Terreno3D.casilla) >= UMBRAL_CASILLAS


## Una misma emisión puede tener huella de suelo y gas. Tomar la mayor
## cobertura evita sumarla dos veces. Puntos y campo en el mismo espacio.
static func cobertura_emision(a: Vector3, b: Vector3, suelo: Array, lado: float, gas: RefCounted) -> float:
	var base := casillas(a,b,suelo,lado)
	if gas == null or a.is_equal_approx(b):
		return base
	var largo := a.distance_to(b)
	var pasos := maxi(1, ceili(largo / (float(gas.lado) * 0.5)))
	var integral := 0.0
	for i in range(pasos):
		var celda: Vector3i = gas.celda(a.lerp(b, (float(i)+0.5)/pasos))
		if gas.dentro(celda):
			integral += float(gas.concentracion[gas.indice(celda)]) * largo / pasos
	return maxf(base, integral / 0.001)


## Liang–Barsky: longitud (unidades) del segmento a→b dentro del rectángulo de la celda, en XZ.
static func _largo_en_celda(a: Vector3, b: Vector3, celda: Vector2i, casilla: float) -> float:
	var x0: float = float(celda.x) * casilla
	var x1: float = x0 + casilla
	var z0: float = float(celda.y) * casilla
	var z1: float = z0 + casilla
	var dx: float = b.x - a.x
	var dz: float = b.z - a.z
	var largo: float = sqrt(dx * dx + dz * dz)
	if largo < 1.0e-9:
		return 0.0
	var t0: float = 0.0
	var t1: float = 1.0
	var p: Array[float] = [-dx, dx, -dz, dz]
	var q: Array[float] = [a.x - x0, x1 - a.x, a.z - z0, z1 - a.z]
	for i in range(4):
		if absf(p[i]) < 1.0e-12:
			if q[i] < 0.0:
				return 0.0                       # paralelo y fuera de la franja
			continue
		var r: float = q[i] / p[i]
		if p[i] < 0.0:
			if r > t1:
				return 0.0
			t0 = maxf(t0, r)
		else:
			if r < t0:
				return 0.0
			t1 = minf(t1, r)
	if t1 <= t0:
		return 0.0
	return (t1 - t0) * largo
