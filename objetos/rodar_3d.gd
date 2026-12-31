extends Node

## 22/12/2026 · RODAR (docs/PROPUESTA_FISICA_2026-12-21.md, regla 3; Pablo, 22/12: «prepara el sistema de físicas para ser usado en el juego»). Lo redondo rueda hasta que choca.
## Un barril (`Barril3D`) al que le dan un golpe (F, un enemigo lanzado contra él, la embestida del jabalí) se tumba y rueda en línea recta, por casillas, hasta que algo lo para:
##   · pared, puerta, roca, barrera, escalón de subida ... se para delante
##   · otro barril ........................................ le pasa el golpe: sale rodando el otro
##   · un jarrón o una caja ................................ lo rompe y sigue
##   · un enemigo .......................................... le da `DANO`, lo empuja (y él puede chocar con el de detrás, `Combate3D._paso_empuje`) y se para
##   · agua o vacío ........................................ se pierde y vuelve a su sitio del mapa
##   · TOPE_CASILLAS ....................................... se queda sin fuerza
## ENCENDIDO explota donde choca (como el pequeño lanzado): toque de fuego + F = bomba que rueda. Si pasa junto a algo que arde se enciende solo (`Barril3D._vigilar_fuego`).
## Nunca deja un puzle sin salida: el barril del mapa que explota o se pierde lejos de su casilla vuelve a ella; el que se queda tirado, también, cuando la jugadora se aleja.
## CUESTAS (22/12/2026, `mundo/cuestas_3d.gd`; solo en los mapas con `; rampa` o `; desnivel`): el barril lleva su velocidad encima. Bajando la gana, subiendo la pierde y en llano se
## frena como siempre. Si no le llega para subir, se para y vuelve rodando. Un golpe F no sube un nivel; un golpe más una bajada, sí. Por un borde sin rampa, cae.
## 22/12/2026: el barril grande de un puzle (`Barril3D.repone`) también vuelve a los 12 s si explota sin haberse movido, salvo que su puzle ya esté resuelto (`Barril3D.resuelto`): entonces espera,
## y si deja de estarlo (una reja que se vuelve a cerrar), vuelve.
## Es un nodo hijo del barril; se crea con el primer golpe. Se usa con `preload` (sin class_name).

const Choques = preload("res://nucleo/choques_3d.gd")
const Cuestas = preload("res://mundo/cuestas_3d.gd")
const VEL: float = 5.0                       ## u/s al salir (la jugadora corre a menos: lo ve irse)
const VEL_FIN: float = 1.6                   ## u/s con la que llega a su última casilla
const TOPE_CASILLAS: int = 8
const DANO: float = 8.0                      ## a un enemigo o a la jugadora; el golpe F son 5
const EMPUJE: float = 3800.0                 ## fuerza de `recibir_golpe_cuerpo` (el golpe F son 5000)
const RADIO_CUERPO: float = 0.45
const T_VUELVE: float = 3.0                  ## s que tarda en volver el que se pierde en el agua o en el vacío
const T_VUELVE_EXPLOTADO: float = 12.0       ## s que tarda en volver el que explotó fuera de su casilla
const T_ABANDONADO: float = 8.0              ## s lejos de la jugadora hasta que el que quedó fuera de su sitio vuelve
const LEJOS_CASILLAS: float = 7.0
const VEL_SUELTO: float = 0.6                ## u/s con la que echa a rodar solo el que se queda sin calzo en una rampa
const TOPE_CUESTAS: int = 60                 ## casillas de una tirada con cuestas (por si un mapa lo dejara dando vueltas)

var b: Barril3D = null
var origen: Vector2i = Vector2i.ZERO         ## su casilla del mapa
var rodando: bool = false
var dir: Vector2i = Vector2i.ZERO
var recorridas: int = 0                      ## casillas de esta tirada (las pruebas)
var paro: String = ""                        ## qué lo paró la última vez: "muro", "enemigo", "barril", "agua", "vacio", "cansado", "jugadora" (las pruebas)
var _destino: Vector2i = Vector2i.ZERO
var _s: float = 0.0
var _ultima: bool = false                    ## tras tocar a alguien acaba la casilla y se para
var _giro: float = 0.0                       ## rad que ha rodado
var _eje: Vector2i = Vector2i(1, 0)          ## hacia dónde rodó (para pintarlo tumbado)
var _tumbado: bool = false
var _ha_rodado: bool = false                 ## solo vuelve por abandono el que se movió rodando: el que la jugadora dejó a mano (en una placa) se queda
var _tocados: Array = []
var _t_volver: float = -1.0
var _t_lejos: float = 0.0
var _t_mirar: float = 0.0
var _v: float = 0.0                          ## u/s ahora (solo con cuestas; en llano sale de lo recorrido)
var _vy: float = 0.0                         ## u/s de caída por un borde sin rampa
var _y_cae: float = 0.0                      ## desde dónde cae
var caidas: int = 0                          ## bordes por los que ha caído (las pruebas)
var vueltas: int = 0                         ## veces que se ha dado la vuelta en una cuesta en esta tirada (las pruebas)


## Le dan un golpe a `barril` hacia `d` (cardinal). false si no puede salir: no se mueve nada.
static func golpear(barril: Barril3D, d: Vector2i) -> bool:
	if not Choques.RODAR or barril == null or not is_instance_valid(barril) or not barril.is_inside_tree() or barril.explotado or barril.en_brazos or absi(d.x) + absi(d.y) != 1:
		return false
	return bool(_crear(barril).call("_empezar", d))


## Se queda sin nada que lo sujete en una rampa: echa a rodar solo hacia `d` (cuesta abajo). false si algo lo sujeta.
static func soltar(barril: Barril3D, d: Vector2i) -> bool:
	if not Choques.RODAR or not Choques.CUESTAS or sujeto(barril, barril.celda + d):
		return false
	var r: Node = de(barril)
	if r != null and bool(r.get("rodando")):
		return false
	r = _crear(barril)
	if not bool(r.call("_empezar", d)):
		return false
	r.set("_v", VEL_SUELTO)
	return true


## ¿Hay algo en `c` que calce a un barril parado? A diferencia de `_que_hay`, no rompe nada: un jarrón o una caja también lo sujetan.
static func sujeto(barril: Barril3D, c: Vector2i) -> bool:
	if not Terreno3D.en_mapa(c) or Terreno3D.bloqueada(c) or Cuestas.escalon(barril.celda, c) > Cuestas.ESCALON:
		return true
	var arbol: SceneTree = barril.get_tree()
	for n in arbol.get_nodes_in_group("rompible"):
		if n is Rompible3D and is_instance_valid(n) and not (n as Rompible3D).roto_ya and not (n as Rompible3D).en_brazos and (n as Rompible3D).celda == c:
			return true
	for n in arbol.get_nodes_in_group("combate3d"):
		if n is Combate3D and not (n as Combate3D).muerto and Terreno3D.celda_de((n as Combate3D).global_position) == c:
			return true
	var j: Node3D = barril._jugadora()
	return j != null and Terreno3D.celda_de(j.global_position) == c


static func _crear(barril: Barril3D) -> Node:
	var r: Node = de(barril)
	if r == null:
		r = (load("res://objetos/rodar_3d.gd") as GDScript).new()
		r.name = "rodar"
		r.set("b", barril)
		r.set("origen", barril.celda_mapa if barril.vuelve or barril.repone else barril.celda)      # el pequeño pudo llegar hasta aquí en brazos
		barril.add_child(r)
	return r


## El barril pequeño del mapa (`Barril3D.vuelve`) acaba de explotar, en el suelo, en brazos o en el aire: vuelve a su casilla a los `T_VUELVE_EXPLOTADO` s. No hace falta que haya rodado.
static func volver_tras_explotar(barril: Barril3D) -> void:
	_crear(barril).set_process(true)


static func de(barril: Barril3D) -> Node:
	return barril.get_node_or_null("rodar")


func _empezar(d: Vector2i) -> bool:
	if rodando:
		return false
	if Cuestas.es_rampa(b.celda) and d != Cuestas.subida(b.celda) and d != -Cuestas.subida(b.celda):
		d = -Cuestas.subida(b.celda)                   # golpeado de lado en una rampa: se va cuesta abajo
	dir = d
	_v = VEL
	_vy = 0.0
	vueltas = 0
	recorridas = 0
	_tocados.clear()
	_ultima = false
	paro = ""
	var que: String = _que_hay(b.celda + d, b.celda)
	if que == "barril":
		_pasar_golpe(b.celda + d)
		return true
	if que == "muro":
		return false                                   # pegado a la pared: ni se mueve ni explota
	rodando = true
	_ha_rodado = true
	_t_volver = -1.0
	_tumbado = true
	if _eje != d:
		_giro = 0.0
	_eje = d
	_apuntar(b.celda + d)
	Sfx.play(b, "rodar", 1.25)
	PlayLog.event("barril_rueda", {"celda": [b.celda.x, b.celda.y], "dir": [d.x, d.y], "encendido": b.encendido})
	return true


## Qué hay en la casilla `c` viniendo de `ref`: "" (libre), "barril", "agua", "vacio" o "muro". Lo que se rompe (jarrón, caja), lo rompe aquí.
func _que_hay(c: Vector2i, ref: Vector2i) -> String:
	if not Terreno3D.en_mapa(c):
		return "muro"
	for n in get_tree().get_nodes_in_group(Barril3D.GRUPO_BARRILES):
		if n != b and n is Barril3D and is_instance_valid(n) and not (n as Barril3D).explotado and not (n as Barril3D).en_brazos and (n as Barril3D).celda == c:
			return "barril"
	for n in get_tree().get_nodes_in_group("rompible"):
		if n is Rompible3D and is_instance_valid(n) and not (n as Rompible3D).roto_ya and not (n as Rompible3D).en_brazos and (n as Rompible3D).celda == c:
			(n as Rompible3D).golpear(b.global_position)
	if Terreno3D.es_vacio(c) and not Terreno3D.plataformas_tierra.has(c):
		return "vacio"
	if Terreno3D.es_agua(c):                             # el agua honda cuenta como bloqueada: se mira antes
		return "agua"
	if Terreno3D.bloqueada(c) or Terreno3D.celda_solida(c, Terreno3D.altura_en(c)) or _sube_de_golpe(c, ref):
		return "muro"
	var lz: Lanzador3D = get_tree().get_first_node_in_group("spellcaster") as Lanzador3D
	if lz != null and lz.solidez_en(Terreno3D.centro_de(c, Terreno3D.y_pies(c) + 0.6)) != null:
		return "muro"
	return ""


## ¿Hay un escalón de subida entre `ref` y `c`? Con cuestas se mira el borde: de lo alto de una rampa a la terraza no lo hay, y contra el costado de una rampa sí.
func _sube_de_golpe(c: Vector2i, ref: Vector2i) -> bool:
	return Cuestas.escalon(ref, c) > Cuestas.ESCALON if Cuestas.caidas else Terreno3D.altura_en(c) > Terreno3D.altura_en(ref)


## Reserva la casilla a la que va antes de moverse: nadie se cuela.
func _apuntar(c: Vector2i) -> void:
	_destino = c
	_s = 0.0
	if not Terreno3D.es_agua(c) and not Terreno3D.es_vacio(c):
		Terreno3D.bloquear_celda(c)


func _process(delta: float) -> void:
	if b == null or not is_instance_valid(b):
		return
	if _t_volver >= 0.0:
		_t_volver -= delta
		if _t_volver < 0.0:
			if b.explotado and b.repone and b.resuelto():      # 22/12: ya no hace falta. Se vuelve a mirar cada segundo: una reja con placa se puede cerrar otra vez
				_t_volver = 1.0
				return
			_volver()
		return
	if b.en_brazos:                                      # la jugadora lo ha cogido: de pie otra vez
		if _tumbado:
			_poner_de_pie()
		return
	if b.explotado:
		if rodando:                                      # se le acabó la mecha a mitad de camino
			_soltar_destino()
			rodando = false
		if b.vuelve or b.repone or (not b.pequeno and Terreno3D.celda_de(b.global_position) != origen):
			_t_volver = T_VUELVE_EXPLOTADO
		else:
			set_process(false)
		return
	if rodando:
		_rodar(minf(delta, 0.1))
	elif _ha_rodado:
		_vigilar_abandono(delta)
	if _tumbado and not b.explotado and _t_volver < 0.0:
		_pintar()


func _rodar(delta: float) -> void:
	if Cuestas.caidas:
		_rodar_cuestas(delta)
		return
	var S: float = Terreno3D.casilla
	var v: float = lerpf(VEL, VEL_FIN, clampf((float(recorridas) + _s / S) / float(TOPE_CASILLAS), 0.0, 1.0))
	_s += v * delta
	_giro += v * delta / _radio()
	var f: float = clampf(_s / S, 0.0, 1.0)
	var a: Vector3 = Terreno3D.centro_de(b.celda, Terreno3D.y_pies(b.celda))
	var z: Vector3 = Terreno3D.centro_de(_destino, Terreno3D.y_pies(_destino))
	b.global_position = a.lerp(z, f)
	if not _ultima:
		_tocar_gente()
		if b.explotado:
			return
	if f >= 1.0:
		_llegar(recorridas + 1 >= TOPE_CASILLAS)


## En el centro de la casilla nueva. `sin_fuerza`: aquí se le acaba.
func _llegar(sin_fuerza: bool) -> void:
	if Terreno3D.es_vacio(_destino) and not Terreno3D.plataformas_tierra.has(_destino):
		_perderse("vacio")
		return
	if Terreno3D.es_agua(_destino):
		_perderse("agua")
		return
	Terreno3D.liberar_celda(b.celda)
	b.celda = _destino
	recorridas += 1
	Sfx.play(b, "rodar", 1.25)
	if _ultima:
		_parar(paro)
		return
	if sin_fuerza:
		_parar("cansado")
		return
	if Cuestas.activo:
		for n in get_tree().get_nodes_in_group("plato_peso"):
			if n.has_method("plato_en") and n.call("plato_en", b.celda) != null:
				_parar("plato")                        # el brocal del plato de un contrapeso recoge lo que rueda
				return
	var sig: Vector2i = b.celda + dir
	var que: String = _que_hay(sig, b.celda)
	if que == "barril":
		var encendido: bool = b.encendido
		if not encendido:                                # encendido, la explosión ya lo prende
			_pasar_golpe(sig)
		_parar("barril")
	elif que == "muro":
		_parar("muro")
	else:
		_apuntar(sig)


## Con cuestas: la velocidad es la que lleva. En llano pierde lo mismo por casilla que siempre; en la rampa, lo que suba o baje.
func _rodar_cuestas(delta: float) -> void:
	var S: float = Terreno3D.casilla
	var a: Vector3 = Terreno3D.centro_de(b.celda)
	var z: Vector3 = Terreno3D.centro_de(_destino)
	var p0: Vector3 = a.lerp(z, clampf(_s / S, 0.0, 1.0))
	var paso: float = maxf(_v, 0.25) * delta
	var p1: Vector3 = a.lerp(z, clampf((_s + paso) / S, 0.0, 1.0))
	var en_rampa: bool = Cuestas.es_rampa(Terreno3D.celda_de(p1)) or Cuestas.es_rampa(Terreno3D.celda_de(p0))
	var y1: float = Cuestas.y_en(p1)
	var caida: bool = _vy > 0.0 or b.global_position.y - y1 > Cuestas.ESCALON
	if en_rampa and not caida:
		var v2: float = _v * _v - 2.0 * Cuestas.G * (y1 - Cuestas.y_en(p0))
		if v2 <= 0.04:
			_dar_la_vuelta()
			return
		_v = sqrt(v2)
	elif not caida:
		_v = maxf(_v - (VEL - VEL_FIN) / (float(TOPE_CASILLAS) * S) * paso, 0.25)
	_s += paso
	_giro += paso / _radio()
	if caida:                                              # ha pasado un borde sin rampa
		if _vy <= 0.0:
			_y_cae = b.global_position.y
		_vy += Choques.G_CAIDA * delta
		p1.y = maxf(b.global_position.y - _vy * delta, y1)
		if p1.y <= y1 + 0.001:
			b.global_position = p1
			_tocar_tierra()
			if b.explotado:
				return
	else:
		p1.y = y1
	b.global_position = p1
	if not _ultima:
		_tocar_gente()
		if b.explotado:
			return
	if _s >= S:
		_llegar(recorridas + 1 >= TOPE_CUESTAS or (_v <= VEL_FIN + 0.02 and not Cuestas.es_rampa(_destino)))


## Llega al suelo de abajo: aplasta lo que haya y, encendido, explota.
func _tocar_tierra() -> void:
	var h: float = _y_cae - b.global_position.y
	_vy = 0.0
	caidas += 1
	Choques.suena_caida(b, 1)
	var dados: int = Choques.aplastar(b, b.global_position, 1, h, Vector3(dir.x, 0.0, dir.y))
	PlayLog.event("barril_cae", {"celda": [b.celda.x, b.celda.y], "niveles": Choques.niveles(h), "aplasta": dados, "encendido": b.encendido})
	if b.encendido and Choques.CAIDAS and Choques.niveles(h) >= 1:
		b.de_arriba = true                                 # MS-1134: los escudos no paran lo que cae de arriba
		_explotar_aqui()
		b.de_arriba = false


## No le llega para subir: se para un instante y vuelve por donde venía. La casilla que tenía reservada delante pasa a ser la suya.
func _dar_la_vuelta() -> void:
	var c: Vector2i = b.celda
	b.celda = _destino
	_destino = c
	_s = maxf(Terreno3D.casilla - _s, 0.0)
	dir = -dir
	_giro = -_giro
	_eje = dir
	_v = 0.0
	_ultima = false
	_tocados.clear()
	vueltas += 1


func _pasar_golpe(c: Vector2i) -> void:
	for n in get_tree().get_nodes_in_group(Barril3D.GRUPO_BARRILES):
		if n != b and n is Barril3D and is_instance_valid(n) and not (n as Barril3D).explotado and (n as Barril3D).celda == c:
			golpear(n as Barril3D, dir)
			return


## Enemigos, jabalí y jugadora delante del barril: el golpe, una vez a cada uno.
func _tocar_gente() -> void:
	var d := Vector3(dir.x, 0.0, dir.y)
	for n in get_tree().get_nodes_in_group("combate3d"):
		var c := n as Combate3D
		if c == null or not is_instance_valid(c) or c.muerto or _tocados.has(c) or not _delante(c.global_position, d, c._radio_cuerpo()):
			continue
		_tocados.append(c)
		paro = "enemigo"
		if not b.encendido:
			c.recibir_golpe_cuerpo(d, DANO, EMPUJE)
	for n in get_tree().get_nodes_in_group("verraco"):
		var ve := n as Verraco3D
		if ve != null and is_instance_valid(ve) and not _tocados.has(ve) and ve.fase != Verraco3D.Fase.MUERTO and _delante(ve.global_position, d, Verraco3D.RADIO_CUERPO):
			_tocados.append(ve)
			paro = "enemigo"
	var j: Node3D = b._jugadora()
	if j != null and not _tocados.has(j) and _delante(j.global_position, d, 0.3):
		_tocados.append(j)
		paro = "jugadora"
		if not b.encendido and j.has_method("recibir_dano"):
			j.call("recibir_dano", DANO, b.global_position)
	if _tocados.is_empty():
		return
	Sensacion3D.golpe_sordo(b)
	if b.encendido:
		_explotar_aqui()
	else:
		_ultima = true


func _delante(p: Vector3, d: Vector3, radio: float) -> bool:
	var v: Vector3 = p - b.global_position
	if absf(v.y) > (0.8 if _vy <= 0.0 else 1.2):
		return false
	v.y = 0.0
	return v.length() <= RADIO_CUERPO + radio + 0.1 and v.dot(d) > -0.1


func _parar(que: String) -> void:
	if _vy > 0.0:                                          # algo lo para a media caída: acaba de caer aquí
		b.global_position.y = Cuestas.y_en(b.global_position)
		_tocar_tierra()
		if b.explotado:
			return
	paro = que
	rodando = false
	_t_lejos = 0.0
	b.global_position = Terreno3D.centro_de(b.celda, Cuestas.y_centro(b.celda))
	if que in ["muro", "barril"]:
		Sfx.play(b, "escudo_golpe", 0.8)
		if b.get_parent() is Node3D:
			VfxPuzle3D.polvo(b.get_parent() as Node3D, b.global_position + Vector3(dir.x, 0.3, dir.y) * 0.5)
	PlayLog.event("barril_para", {"celda": [b.celda.x, b.celda.y], "contra": que, "casillas": recorridas, "encendido": b.encendido})
	if b.encendido and que != "cansado":
		_explotar_aqui()


## Explota donde está. La casilla que tenía reservada delante queda libre (la suya la suelta el propio barril).
func _explotar_aqui() -> void:
	if rodando:
		_soltar_destino()
		rodando = false
	b._t = 0.0
	b._explotar()


func _soltar_destino() -> void:
	if _destino != b.celda and not Terreno3D.es_agua(_destino) and not Terreno3D.es_vacio(_destino):
		Terreno3D.liberar_celda(_destino)


## Al agua o al vacío: se apaga, deja de verse y vuelve a su casilla del mapa.
func _perderse(que: String) -> void:
	paro = que
	rodando = false
	if b.encendido:
		b.apagar()
	if que == "agua":
		Sfx.play(b, "chapoteo")
	Terreno3D.liberar_celda(b.celda)
	b._sin_celda = true
	b.collision_layer = 0
	b.visible = false
	b.remove_from_group(Barril3D.GRUPO_BARRILES)
	_t_volver = T_VUELVE
	PlayLog.event("barril_perdido", {"en": que})


func _vigilar_abandono(delta: float) -> void:
	if b.celda == origen or b.encendido:
		_t_lejos = 0.0
		return
	_t_mirar -= delta
	if _t_mirar > 0.0:
		return
	_t_mirar = 0.5
	var j: Node3D = b._jugadora()
	var lejos: bool = j == null or Vector2(j.global_position.x - b.global_position.x, j.global_position.z - b.global_position.z).length() > LEJOS_CASILLAS * Terreno3D.casilla
	_t_lejos = _t_lejos + 0.5 if lejos else 0.0
	if _t_lejos >= T_ABANDONADO:
		Terreno3D.liberar_celda(b.celda)
		b._sin_celda = true
		_volver()


## Entero, de pie y sin mecha en su casilla del mapa. Si hay alguien encima, espera.
func _volver() -> void:
	if _ocupada(origen):
		_t_volver = 1.0
		return
	_t_volver = -1.0
	_t_lejos = 0.0
	_ha_rodado = false
	b.en_brazos = false
	b.rotation = Vector3.ZERO
	b.scale = Vector3.ONE
	b.explotado = false
	b.roto_ya = false
	b.encendido = false
	b.mojado_s = 0.0
	b.escarcha_s = 0.0
	if b.astillado:                                      # 22/12: si no, cada vuelta tras un golpe de tierra dejaba la mecha a la mitad
		b.t_mecha /= Barril3D.MECHA_X
	b.astillado = false
	b.prendio = ""
	b.celda = origen
	b._sin_celda = false
	b.global_position = Terreno3D.centro_de(origen, Cuestas.y_centro(origen))
	Terreno3D.bloquear_celda(origen)
	b.collision_layer = Lanzador3D.CAPA_REACTIVO
	b.visible = true
	if not b.is_in_group(Barril3D.GRUPO_BARRILES):
		b.add_to_group(Barril3D.GRUPO_BARRILES)
	for n in [b._cuerpo, b._aro, b._mecha]:
		if n != null:
			(n as Node3D).visible = true
	b._pintar_reposo()
	b._actualizar_mecha()
	_poner_de_pie()
	if b.get_parent() is Node3D:
		VfxPuzle3D.polvo(b.get_parent() as Node3D, b.global_position + Vector3.UP * 0.2)


func _ocupada(c: Vector2i) -> bool:
	if Terreno3D.bloqueada(c):
		return true
	var j: Node3D = b._jugadora()
	if j != null and Terreno3D.celda_de(j.global_position) == c:
		return true
	for n in get_tree().get_nodes_in_group("combate3d"):
		if n is Combate3D and not (n as Combate3D).muerto and Terreno3D.celda_de((n as Combate3D).global_position) == c:
			return true
	for n in get_tree().get_nodes_in_group("verraco"):        # 22/12: el jabalí no es un Combate3D
		if n is Verraco3D and (n as Verraco3D).fase != Verraco3D.Fase.MUERTO and Terreno3D.celda_de((n as Verraco3D).global_position) == c:
			return true
	return false


# --- El dibujo: tumbado y girando. El nodo del barril no gira (su posición manda en las casillas, el aviso y la explosión): giran sus piezas. ---

func _radio() -> float:
	return 0.49 * b.escala_modelo()


func _piezas() -> Array:
	return [b._cuerpo, b._aro, b._mecha, b._punta, b._luz, b._chispas]


func _pintar() -> void:
	b._actualizar_mecha()                               # deja la mecha, la punta y las chispas a su altura «de pie»
	var d := Vector3(_eje.x, 0.0, _eje.y)
	var eje: Vector3 = Vector3.UP.cross(d)              # rueda hacia `d` girando sobre este eje
	var tumbar := Basis(d, PI * 0.5)                    # el alto del barril queda a lo largo del eje de giro
	var x := Transform3D(Basis(eje, _giro) * tumbar, Vector3(0.0, _radio(), 0.0)) * Transform3D(Basis.IDENTITY, Vector3(0.0, -b.alto * 0.5, 0.0))
	for n in _piezas():
		if n == null or not is_instance_valid(n):
			continue
		var p := n as Node3D
		var de_pie := Transform3D(Basis.IDENTITY.scaled(_escala(p)), Vector3(0.0, _alto_de_pie(p), 0.0))
		p.transform = x * de_pie


func _escala(p: Node3D) -> Vector3:
	return Vector3.ONE * b.escala_modelo() if p == b._cuerpo and b._modelo_ok else Vector3.ONE


## La altura de cada pieza con el barril de pie: el modelo nace en el suelo; el cilindro y el aro de las primitivas, en el medio; la mecha y lo suyo las acaba de poner `_actualizar_mecha`.
func _alto_de_pie(p: Node3D) -> float:
	if p == b._cuerpo:
		return 0.0 if b._modelo_ok else b.alto * 0.5
	if p == b._aro:
		return b.alto * 0.5
	return p.position.y


func _poner_de_pie() -> void:
	_tumbado = false
	_giro = 0.0
	b._actualizar_mecha()
	for n in _piezas():
		if n != null and is_instance_valid(n):
			var p := n as Node3D
			p.transform = Transform3D(Basis.IDENTITY.scaled(_escala(p)), Vector3(0.0, _alto_de_pie(p), 0.0))
