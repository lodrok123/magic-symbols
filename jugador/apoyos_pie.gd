extends RefCounted

## Fases de jugadora_intermedia medidas con medir_apoyos.gd. Cada Vector2
## describe entrada y salida. Un final > 1 continúa por la costura.
const ANDAR := [Vector2(0.255, 0.79), Vector2(0.755, 1.29)]
const CORRER := [Vector2(0.297, 0.54), Vector2(0.758, 1.035)]
const IZQ := 1
const DER := 2

var perfil: Array = []
var anterior := -1.0
var serie := -1
var vuelta := 0
var ultimo := 0
var arbol_id := 0

## Conserva el porcentaje recorrido entre impactos del mismo par de pies.
static func entrada(a: ArbolAnimPj, rol: String, clip: String, largo: float) -> float:
	var hacia_carrera := rol == "run"
	if clip != ("Running" if hacia_carrera else "Walking") or a.estado != a.estado_real():
		return -1.0
	if a.estado_real() != ("andar" if hacia_carrera else "correr") or a.largo() <= 0.0:
		return -1.0
	if absf(largo - (0.666667 if hacia_carrera else 1.041667)) >= 0.001:
		return -1.0
	if absf(a.largo() - (1.041667 if hacia_carrera else 0.666667)) >= 0.001 or a.definicion(a.estado).bucle != Animation.LOOP_LINEAR:
		return -1.0
	var origen := ANDAR if hacia_carrera else CORRER
	var destino := CORRER if hacia_carrera else ANDAR
	if a.clip_actual() != ("Walking" if hacia_carrera else "Running"):
		return -1.0
	var fase := a.posicion() / a.largo()
	var i := 0 if fase >= origen[0].x and fase < origen[1].x else 1
	var t := fposmod(fase - origen[i].x, 1.0) / fposmod(origen[1 - i].x - origen[i].x, 1.0)
	return fposmod(destino[i].x + t * fposmod(destino[1 - i].x - destino[i].x, 1.0), 1.0)

func reiniciar() -> void:
	serie = -1
	perfil = []
	anterior = -1.0
	ultimo = 0
	vuelta = 0

## Validación solo al cambiar de reproducción. Nunca ajustar otros modelos
## por coincidencia de nombre ni aplicar marcas al recorte de otro gesto.
func preparar(pj: Pj3D) -> bool:
	if pj == null or pj.id != "jugadora_intermedia" or pj._arbol == null:
		if serie >= 0:
			reiniciar()
		return false
	var a := pj._arbol
	if serie != a.reproduccion or arbol_id != a.get_instance_id():
		var previo := ultimo
		var cambio := arbol_id == a.get_instance_id() and serie + 1 == a.reproduccion
		reiniciar()
		arbol_id = a.get_instance_id()
		serie = a.reproduccion
		var d := a.definicion(a.estado)
		if d.get("desde", -1.0) == 0.0 and d.get("bucle") == Animation.LOOP_LINEAR:
			if a.estado == "andar" and d.clip == "Walking" and absf(d.hasta - 1.041667) < 0.001:
				perfil = ANDAR
			elif a.estado == "correr" and d.clip == "Running" and absf(d.hasta - 0.666667) < 0.001:
				perfil = CORRER
		if cambio and not perfil.is_empty():
			ultimo = previo
	return not perfil.is_empty()

## Máscara de entradas en (anterior, fase]. Se consume también contra pared.
func avanzar(fase: float, permitido: bool) -> int:
	var inicio := anterior
	anterior = fase
	if not permitido or inicio < 0.0 or fase < 0.0:
		ultimo = 0
		return 0
	var tramo := fase - inicio
	if tramo < 0.0:
		tramo += 1.0
		vuelta += 1
	if tramo <= 0.0 or tramo > 0.75:
		return 0
	var marcas := 0
	for i in 2:
		var apoyo: Vector2 = perfil[i]
		var distancia := apoyo.x - inicio
		if distancia <= 0.0:
			distancia += 1.0
		var lado := 1 << i
		if distancia <= tramo:
			marcas |= lado
	# Dos cruces en un tick largo incluyen la liberación del pie anterior.
	if marcas == ultimo:
		return 0
	if marcas != 0:
		ultimo = marcas if marcas != 3 else (DER if fase >= perfil[1].x or fase < perfil[0].x else IZQ)
	return marcas

func punto(pj: Pj3D, lado: int, suelo: Vector3) -> Vector3:
	var p := Vector3.INF
	if is_instance_valid(pj.paso_apuntado):
		p = pj.paso_apuntado.apoyo(lado)
	if p == Vector3.INF:
		var h: Variant = pj.hueso_ahora("LeftToeBase" if lado == IZQ else "RightToeBase")
		if h == null:
			return Vector3.INF
		p = h.origin
	p += suelo - pj.global_position
	p.y = suelo.y
	# 15/12 (Pablo: «ha detectado agua en la arena cerca de la orilla»): la punta va por delante del cuerpo y, andando junto al agua, caía en la
	# casilla de agua aunque la jugadora siguiera en la arena (chapoteo de vadeo en seco). El pie no pisa agua ni vacío antes que el cuerpo:
	# se queda en el borde de la casilla del cuerpo (ahí sigue contando como orilla).
	var c := Terreno3D.celda_de(p)
	var c_cuerpo := Terreno3D.celda_de(suelo)
	if c != c_cuerpo and Terreno3D.en_mapa(c_cuerpo) and (not Terreno3D.en_mapa(c) or Terreno3D.es_agua(c) or Terreno3D.es_vacio(c)) and not Terreno3D.es_agua(c_cuerpo):
		var centro := Terreno3D.centro_de(c_cuerpo)
		var medio := Terreno3D.casilla * 0.5 - 0.01
		p.x = clampf(p.x, centro.x - medio, centro.x + medio)
		p.z = clampf(p.z, centro.z - medio, centro.z + medio)
	return p if Terreno3D.en_mapa(Terreno3D.celda_de(p)) else Vector3.INF
