class_name Microclima3D
extends RefCounted
## MICROCLIMA (15/12/2026, entrega R8 de docs/PLAN_REACTIVIDAD_2026-12-14.md): «el vendaval orienta hojas y vapor».
## El vendaval ya existía como estado de zona (`EstadoZona3D`: empuja a la jugadora, desvía proyectiles y lleva el fuego), pero no se VEÍA hacia dónde soplaba: la
## hierba y las copas se movían con el viento de decorado de siempre (`Ocluso3D.VIENTO_DIR`) y el vapor subía recto. Esto une las tres cosas a UNA dirección:
##   · PISTA: mientras hay vendaval, el viento común del decorado (hierba, arbustos, copas, enredaderas) apunta hacia donde EMPUJA el vendaval, con rachas más fuertes.
##     Al acabar, vuelve la dirección y la fuerza de antes. Es solo presentación: lee la zona, no la cambia.
##   · VAPOR: una nube de vapor material (`mundo/vapor_material_3d.gd`) dentro de un vendaval se va con él (`viento_para_vapor`).
## La regla que se prueba (herramientas/prueba_r8_microclima.gd): en los cuatro giros, la pista, el empuje a la jugadora y el desplazamiento del vapor van hacia el
## mismo lado. `tic` lo llama el reloj del nivel (`Mundo3D._process`).

const RACHA_VENDAVAL: float = 2.2          ## fuerza de las rachas del decorado con vendaval (la de siempre es 1)
const VEL_VAPOR: float = 2.5               ## u/s a las que el vendaval se lleva el vapor (lo mismo que un hechizo de viento)
const SUBE_VAPOR: float = 0.6              ## u/s hacia arriba que conserva

static var activo: bool = true             ## false = como antes de R8 (ni pista ni vapor)
static var pista: Vector2i = Vector2i.ZERO ## la dirección que se está enseñando ahora (ZERO = no hay vendaval)
static var cambios: int = 0                ## veces que ha cambiado la pista (las pruebas)
static var _base_dir: Vector2 = Vector2.ZERO
static var _base_racha: float = 1.0
static var _hay_base: bool = false


## La dirección del vendaval en `celda` (ZERO si no sopla o no hay zona).
static func direccion(celda: Vector2i) -> Vector2i:
	if not activo or EstadoZona3D.actual == null or not is_instance_valid(EstadoZona3D.actual):
		return Vector2i.ZERO
	return EstadoZona3D.actual.direccion_viento(celda)


## Pone la pista del decorado al día con el vendaval de `celda_ref` (la casilla de la jugadora). Solo toca el decorado cuando la dirección cambia.
static func tic(celda_ref: Vector2i) -> void:
	var d: Vector2i = direccion(celda_ref)
	if d == pista:
		return
	if d != Vector2i.ZERO:
		if not _hay_base:
			_base_dir = Ocluso3D.VIENTO_DIR
			_base_racha = Ocluso3D.RACHA_FUERZA
			_hay_base = true
		Ocluso3D.poner_viento_global(Vector2(float(d.x), float(d.y)), RACHA_VENDAVAL)
	elif _hay_base:
		Ocluso3D.poner_viento_global(_base_dir, _base_racha)
		_hay_base = false
	pista = d
	cambios += 1


## El viento que un vendaval le pone a una nube de vapor en `celda`; `propio` (el que ya llevaba) si no sopla.
static func viento_para_vapor(celda: Vector2i, propio: Vector3) -> Vector3:
	var d: Vector2i = direccion(celda)
	if d == Vector2i.ZERO:
		return propio
	return Vector3(float(d.x), 0.0, float(d.y)) * VEL_VAPOR + Vector3.UP * SUBE_VAPOR


## Deja el decorado como estaba (al salir de un nivel o al acabar una prueba).
static func restaurar() -> void:
	if _hay_base:
		Ocluso3D.poner_viento_global(_base_dir, _base_racha)
	_hay_base = false
	pista = Vector2i.ZERO
	cambios = 0
	activo = true
