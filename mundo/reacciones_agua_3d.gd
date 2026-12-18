## ReaccionesAgua3D · qué le hace cada elemento al AGUA de la simulación (M3, 13/10). Sin nodos, sin hechizos.
##
## Es, con el cuerpo tal cual, lo que antes eran `Lanzador3D.hechizo_sobre_agua` y `Lanzador3D.abrir_caudal`. Ahora entra una
## `AccionElemental` (la manda `Mundo3D.aplicar`, o directamente quien no tenga un Mundo3D, como las pruebas).
##
## Lo que NO es del mundo —dibujar vapor, avisar al render del hielo, atrapar troncos y goblins, soltar presos— sale por UN
## `Callable` (`efecto`), que pone Lanzador3D.configurar. Así el mundo no depende hacia arriba de la magia ni del Pipeline.
##   efecto.call(nombre, punto, radio, segundos), con nombre ∈
##     «vapor»          · se evaporó agua (o se fundió hielo) en `punto`
##     «hielo_desde»    · va a helarse desde `punto` (el render hace crecer el hielo desde ahí)
##     «hielo_formado»  · se heló agua en `punto` (radio, segundos): atrapar lo que quede dentro
##     «hielo_cambios»  · la simulación puede haber cambiado hielo: poner al día lo que dependa de él
class_name ReaccionesAgua3D
extends RefCounted

## Agua echada por un hechizo (11.4), en u³. Un impacto de agua es un charco; cada casilla marcada por un muro o un corro, otro.
## 12/10 (Pablo): un 80 % menos (1,2 → 0,24): el agua convocada debe ser sutil; ya se escalará en hechizos grandes.
const VOL_AGUA_IMPACTO: float = 0.24
## Lo que se evapora por un impacto de fuego (u³): un charco desaparece, un río apenas nota un bocado.
## (Un 80 % menos, como el agua que se echa: 1,5 → 0,3.)
const VOL_EVAPORA: float = 0.3
## --- Hielo de verdad (11.13) ---
## Radio (en casillas) del círculo que hiela o funde un impacto. 0,6 casillas = una casilla casi entera, pero sigue la forma del agua.
const RADIO_HIELO: float = 0.6

static var efecto: Callable = Callable()
const VaporMaterial = preload("res://mundo/vapor_material_3d.gd")


static func _efecto(nombre: String, punto: Vector3, radio: float = 0.0, segundos: float = 0.0) -> void:
	if efecto.is_valid():
		efecto.call(nombre, punto, radio, segundos)


## Qué hace cada elemento al agua de la simulación en el punto del impacto. El suelo (hielo, mojado…) lo sigue haciendo la maqueta:
## esto es solo el AGUA. Estática para poder medirla sin escena. No hace nada sin simulación o en una casilla con tierra encima (H4).
##   agua  → echa `cantidad` u³ (por defecto VOL_AGUA_IMPACTO: un charco que corre, se suma al río y puede cruzar una presa abierta);
##           con `duracion` > 0 es un MANANTIAL: `cantidad` u³/s en la casilla mientras dura (un chorro);
##   fuego → evapora `cantidad` u³ (por defecto VOL_EVAPORA) y suelta vapor si de verdad quitó agua (no repite el vapor de la maqueta
##           en las «~»); antes funde el hielo del círculo;
##   hielo → si la maqueta heló la casilla (_helada), el agua se queda quieta y no deja pasar más.
## La tierra (presa) no va aquí: construir_tierra → _recalcular → refrescar_casilla.
static func aplicar(a: AccionElemental) -> void:
	if Terreno3D.agua_sim == null or not Terreno3D.hay_mundo():
		return
	var punto: Vector3 = a.punto
	var c: Vector2i = Terreno3D.celda_de(punto)
	if not Terreno3D.en_mapa(c) or Terreno3D.altura_en(c) >= 1:
		return
	var radio_h: float = a.radio if a.radio > 0.0 else Terreno3D.casilla * RADIO_HIELO
	if Mundo3D.actual != null and a.duracion <= 0.0:
		Mundo3D.actual.impacto.emit(punto, a.elemento, radio_h)       # un chorro que dura no es un impacto por casilla
	match a.elemento:
		"agua":
			if a.duracion > 0.0:
				abrir_caudal(c, a.cantidad, a.duracion)
				return
			var vol: float = a.cantidad if a.cantidad > 0.0 else VOL_AGUA_IMPACTO * a.factor_sintesis
			Terreno3D.agua_sim.anadir(punto, vol, Terreno3D.casilla * 0.2)     # radio 0,35 → 0,2 casillas (el mínimo de la simulación es medio trocito)
		"fuego":
			# Primero funde el hielo del círculo; si no había, evapora (no las dos cosas con un mismo golpe).
			var fundidos: int = Terreno3D.agua_sim.derretir(punto, radio_h)
			if fundidos > 0:
				_efecto("vapor", punto)
			else:
				var vol_e: float = a.cantidad if a.cantidad > 0.0 else VOL_EVAPORA * a.factor_sintesis
				var quitado: float = Terreno3D.agua_sim.quitar(punto, vol_e, Terreno3D.casilla * 0.5)
				if quitado > 0.00001 and Mundo3D.actual != null:
					VaporMaterial.crear(Mundo3D.actual, punto, quitado, Terreno3D.agua_sim)
				if quitado > 0.1 and Terreno3D.letra_de(c) != "~":
					_efecto("vapor", punto)
		"hielo":
			# Hiela los trocitos CON AGUA del círculo, 20 s, y atrapa lo que está dentro (troncos, goblins).
			# El dibujo del hielo crece desde el punto del impacto (Pipeline, 11.16): se avisa ANTES de helar.
			_efecto("hielo_desde", punto)
			var segundos := AguaSim3D.DURA_HIELO * a.factor_sintesis
			if Terreno3D.agua_sim.helar(punto, radio_h, segundos) > 0:
				_efecto("hielo_formado", punto, radio_h, segundos)
	_efecto("hielo_cambios", punto)
	if a.elemento == "hielo":
		# La maqueta heló la casilla ENTERA al impactar; la verdad es la simulación (≥ 5 de 9 trocitos): si no llega, se deshace.
		if Terreno3D.hielo_fisico(c) and not Terreno3D.agua_sim.casilla_helada(c) and Terreno3D.agua_sim.profundidad_casilla(c) > 0.05:
			Terreno3D.poner_helada(c, false)
			if Terreno3D.letra_de(c) == "~":
				Terreno3D.bloquear_celda(c)


## Un manantial PERMANENTE en un cauce (la tinaja): abre las casillas `celdas` (la primera es donde cae el agua; en orden aguas
## abajo) a la simulación y echa `caudal` u³/s en la primera. Es lo que hacía `Surtidor3D._llenar_con_fisica`, para quien no
## usa un `Surtidor3D` (la maqueta del Pipeline, con su tinaja `Reactivo3D`). Idempotente: llamarla otra vez con la misma
## primera casilla y la misma simulación no suma el caudal dos veces. Devuelve false si no hay simulación.
static var _manantiales: Dictionary = {}          ## Vector2i (primera casilla) -> instance_id de la simulación que ya tiene su manantial


const ARRANQUE_CAUCE: float = 18.0                ## s que tarda el manantial de un cauce en llegar a su caudal, con curva suave (15/10, Pablo: «muy rápido el llenado» y luego «que se rellene de forma natural»; a 18 s el pico de la primera casilla pasa del régimen un 10 %, a 5 s un 60 %)


## `volumen`: u³ que echa el manantial antes de apagarse solo (15/10, Pablo: la tinaja tiene FONDO; con un manantial infinito a 1,5 u³/s la
## cuenca del laboratorio llenaba a 0,9 y vertía 25 u³ a la sala en 60 s). 0 = infinito (el canal del Bosque, que conduce el rayo
## hasta que el tótem para la tinaja: diseño del 13/10); > 0 = finito (el laboratorio, Surtidor3D.VOL_TINAJA como referencia).
## Si el manantial ya existía con OTRO caudal o volumen, se reajusta (apaga y vuelve a arrancar con los nuevos): así el laboratorio puede
## pedir un caudal distinto del de la maqueta para la misma tinaja. Con los mismos valores sigue siendo idempotente.
static var _ajustes: Dictionary = {}              ## Vector2i -> [caudal, volumen] con los que se abrió

static func abrir_cauce(celdas: Array, caudal: float, volumen: float = 0.0) -> bool:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null or celdas.is_empty():
		return false
	volumen = maxf(volumen, 0.0)
	for c in celdas:
		Terreno3D.cauces_abiertos[c] = true
		sim.solidificar_casilla(c as Vector2i, false)      # el foso se abre: el agua puede entrar
	var primera: Vector2i = celdas[0]
	if int(_manantiales.get(primera, 0)) == sim.get_instance_id():
		var a: Array = _ajustes.get(primera, [caudal, volumen])
		if absf(float(a[0]) - caudal) < 1.0e-6 and absf(float(a[1]) - volumen) < 1.0e-6:
			# 16/12 (torno de dos marchas: «rellenar la tinaja y terminar»): una tinaja FINITA que ya se vació vuelve a echar su volumen. Mientras le
			# quede agua (o si es infinita) sigue siendo idempotente. Agotada, `_topes` ya no la tiene y `volumen_restante` da INF.
			if volumen <= 0.0 or sim.volumen_restante(primera) < INF:
				return true
		sim.apagar_fuente(primera)                          # otros valores: se reajusta (rampa incluida)
	_manantiales[primera] = sim.get_instance_id()
	_ajustes[primera] = [caudal, volumen]
	# Desagüe (15/10, Pablo: «el caudal se va fuera del mapa»). Un río que no toca el borde del mapa es una balsa CERRADA: con un
	# manantial permanente subía de 0,9 a 1,4 u, desbordaba y extendía una lámina por todo el bosque (medido: +144 u³ a los 160 s).
	# Donde el cauce desemboca en un río, ese río mantiene su nivel y se lleva lo que sobra, igual que los «~» del borde del mapa.
	for c in celdas:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var r: Vector2i = (c as Vector2i) + (d as Vector2i)
			if Terreno3D.en_mapa(r) and Terreno3D.letra_de(r) == "~":
				sim.fijar_nivel(r, Terreno3D.alto_agua)
	sim.sumar_fuente_gradual(primera, caudal, ARRANQUE_CAUCE)
	sim.limitar_fuente(primera, volumen)
	return true


## Un chorro de agua es un MANANTIAL mientras dura: suma `caudal` u³/s en la casilla y lo retira al acabar `dura` s. Si ahí ya
## corría un río o había un surtidor, el chorro SUMA a su caudal (por eso es `sumar_fuente` y no `fuente_en`).
static func abrir_caudal(c: Vector2i, caudal: float, dura: float) -> void:
	if Terreno3D.agua_sim == null or not Terreno3D.en_mapa(c) or Terreno3D.altura_en(c) >= 1:
		return
	var sim: AguaSim3D = Terreno3D.agua_sim          # la de ahora: si el nivel se recarga, el temporizador no toca la nueva
	sim.sumar_fuente(c, caudal)
	(Engine.get_main_loop() as SceneTree).create_timer(dura, false).timeout.connect(func() -> void: sim.sumar_fuente(c, -caudal))
