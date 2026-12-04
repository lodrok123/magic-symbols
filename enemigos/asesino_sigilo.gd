class_name AsesinoSigilo
extends RefCounted
## SIGILO DEL GOBLIN ASESINO (1/12, Pablo: «estará translúcido, casi invisible, y acechará al jugador en invisible; la luz le revela. La luz puede ser
## el fuego o el bulbo de luz»). Lo crea Combate3D en `_ready` para los id «goblin_asesino*» (`AsesinoSigilo.nuevo`) y lo consulta en `_physics_process`
## (`tick`), en `_ia` (`vel_acecho`, y no da el «!» de alerta mientras está oculto), en `apuntable` y en `golpe` (`al_golpe`). Interruptor: SIGILO.
##
##  1. OCULTO: casi invisible (ALFA_OCULTO), sin sombra, sin barra de vida, sin silueta a través de paredes, y la asistencia de apuntado lo ignora (como la
##     niebla del canouro). Persigue ANDANDO (acecha) y ataca igual; al preparar el golpe se deja ver un poco (ALFA_ATACANDO) y el aviso del suelo sale como
##     siempre, para que la jugadora pueda reaccionar.
##  2. LA LUZ LO REVELA: está a la luz si su casilla está iluminada (`Mundo3D.iluminada`: el bulbo de luz) o si tiene fuego a ≤ R_LUZ_FUEGO casillas
##     (`Combate3D.celdas_de_fuego`: zonas de fuego de la jugadora, objetos ardiendo, braseros, fogatas y el suelo quemado), o si él mismo arde.
##     Revelado se ve entero y pelea como un goblin normal; al salir de la luz sigue visible T_REVELADO s y luego se desvanece.
##  3. Un golpe de FUEGO también lo revela (aunque no deje fuego en el suelo); cualquier otro golpe lo deja ver T_GOLPE_VISIBLE s.

static var SIGILO: bool = true

## opacidad oculto (0 = invisible del todo). Baja porque la malla de Meshy tiene muchas capas de tela y pelo superpuestas y cada una suma la suya:
## con 0,10 se veía como un fantasma al ~25 %; con 0,04 se adivina como un temblor si se mira con atención (captura_asesino_sigilo.gd).
const ALFA_OCULTO: float = 0.04
const ALFA_ATACANDO: float = 0.45          ## opacidad mientras prepara y lanza el golpe
const ALFA_REVELADO: float = 1.0
const VEL_FUNDIDO: float = 3.0             ## fracción de opacidad por segundo al aparecer / desvanecerse (de oculto a visible ~0,3 s)
const R_LUZ_FUEGO: float = 2.5             ## casillas: el fuego a esta distancia lo revela
const T_REVELADO: float = 3.0              ## s que sigue visible tras salir de la luz
const T_GOLPE_VISIBLE: float = 1.0         ## s visible tras recibir un golpe que no es de fuego
const VEL_ACECHO: float = 0.55             ## oculto anda (no corre): multiplica su velocidad al perseguir
const UMBRAL_OCULTO: float = 0.5           ## por debajo de esta opacidad cuenta como oculto (apuntado, alerta, barra)

var alfa: float = ALFA_OCULTO
var revelado_t: float = 0.0
var a_la_luz: bool = false

var _c: Combate3D = null
var _mallas: Array[GeometryInstance3D] = []
var _recolectado: int = -1
var _sombra_apagada: bool = false


static func nuevo(c: Combate3D) -> AsesinoSigilo:
	if not SIGILO or c == null or c.pj == null or not c.pj.id.begins_with("goblin_asesino"):
		return null
	var s := AsesinoSigilo.new()
	s._c = c
	return s


func oculto() -> bool:
	return alfa < UMBRAL_OCULTO


## ¿Está a la luz ahora? (bulbo de luz, fuego cerca o él mismo ardiendo)
func esta_a_la_luz() -> bool:
	var c: Combate3D = _c
	if c.esta_ardiendo():
		return true
	var celda: Vector2i = Terreno3D.celda_de(c.position)
	if Mundo3D.iluminada(celda):
		return true
	if c.is_inside_tree():
		var fuego: Dictionary = Combate3D.celdas_de_fuego(c.get_tree(), c.lanz)
		var r: float = R_LUZ_FUEGO
		for f in fuego:
			if Vector2((f as Vector2i) - celda).length() <= r:
				return true
	return false


func tick(delta: float) -> void:
	if _c.muerto:
		_poner_alfa(1.0)
		return
	a_la_luz = esta_a_la_luz()
	if a_la_luz:
		revelado_t = T_REVELADO
	else:
		revelado_t = maxf(0.0, revelado_t - delta)
	var meta: float = ALFA_OCULTO
	if revelado_t > 0.0:
		meta = ALFA_REVELADO
	elif _c._ataque > 0.0 or _c._carga > 0.0:
		meta = ALFA_ATACANDO
	alfa = move_toward(alfa, meta, VEL_FUNDIDO * delta)
	_poner_alfa(alfa)


## Le han dado: el fuego lo revela del todo; lo demás, un momento.
func al_golpe(hechizo: Hechizo) -> void:
	if hechizo != null and (hechizo.elemento == "fuego" or hechizo.elemento == "magma"):
		revelado_t = maxf(revelado_t, T_REVELADO)
	else:
		revelado_t = maxf(revelado_t, T_GOLPE_VISIBLE)


func vel_acecho() -> float:
	return VEL_ACECHO if oculto() else 1.0


func _poner_alfa(a: float) -> void:
	var pj: Pj3D = _c.pj
	if pj == null or not is_instance_valid(pj):
		return
	# Las mallas se recogen de nuevo si cambia el número de hijos (el equipo se cuelga después de `_ready`).
	var n: int = pj.get_child_count(true)
	if n != _recolectado or _mallas.is_empty():
		_recolectado = n
		_mallas.clear()
		for m in pj.find_children("*", "GeometryInstance3D", true, false):
			if m is MeshInstance3D and (m as Node).name == "sombra_contacto":
				continue
			_mallas.append(m as GeometryInstance3D)
	var trans: float = clampf(1.0 - a, 0.0, 1.0)
	var visible_del_todo: bool = a >= 0.999
	for g in _mallas:
		if is_instance_valid(g):
			g.transparency = trans
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if visible_del_todo else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# La silueta a través de paredes lo delataría: solo con el cuerpo entero a la vista. Y el rim (el brillo del borde) escribe su propio alfa:
	# sin atenuarlo, oculto se le veía el contorno naranja casi entero sobre la hierba (captura_asesino_sigilo.gd).
	if pj._rim_mat != null:
		pj._rim_mat.set_shader_parameter("intensidad", pj._intensidad_rim() * a)
		var con: bool = visible_del_todo and pj.silueta_activa and pj.silueta_enemigos
		var pase: Material = (pj._con_mat if pj.contorno_activo else pj._sil_mat) if con else null
		if pj._rim_mat.next_pass != pase:
			pj._rim_mat.next_pass = pase
	# Sombra de contacto, solo si no está oculto (la barra de vida, el rombo y el nombre los oculta Combate3D con `oculto()`).
	if pj._sombra != null and is_instance_valid(pj._sombra):
		pj._sombra.visible = a >= UMBRAL_OCULTO and not _c.muerto
