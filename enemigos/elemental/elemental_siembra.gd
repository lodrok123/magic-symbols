# ElementalJefe, capa 7 de 10: siembra: semillas y raíces del conjuro, dónde brotan y sus plantadas.
extends "res://enemigos/elemental/elemental_secuencia.gd"

## × la recarga de las raíces (0,5 en F3).
func k_raices_cd() -> float:
	return RAICES_CD_F3 if fase >= 3 else 1.0

## Completa las tres raíces si alguna no pudo brotar en el conjuro anterior.
func n_enredaderas(_base: int) -> int:
	return RAICES_NUCLEO - raices_quemadas - _brasas.size()

var _siembra: Array[Dictionary] = []

var _id_siembra := -1

var _reloj_siembra := 0.0

const PASO_BROTES := 0.22

## Ambos conjuros comparten el momento de brote, pero se distinguen
## desde la primera pose. El lanzamiento coincide con la salida de las manos.
const SOLTAR := 0.46

const IMPACTO := 0.58

func animar_siembra(dur: float) -> void:
	var ap := _ap_pj()
	var sk := _c.pj._esqueleto()
	if ap == null or sk == null or not ap.has_animation(POSE_BASE_CLIP) or _c.pj.arbol() == null:
		return
	var frutos := fase == 2
	var clip := "Elem_Bellotas" if frutos else "Elem_Enraizar"
	if not ap.has_animation(clip):
		var base := ap.get_animation(POSE_BASE_CLIP)
		var guardia := _pose_guardia(sk,base,0,0,0)
		var claves := [[0.0,guardia]]
		var tiempo := dur*Combate3D.ELEM_MOMENTO_CONJURO
		if frutos:
			var junta := _pose_guardia(sk,base,-0.16,18.0,0)
			_brazos(sk,junta,Vector3(0.30,0.69,0.76),false,Vector3(0.85,-0.36,-0.18),Vector3(-0.3,0.19,0.42))
			var lanza := _pose_guardia(sk,base,0.045,-12,0)
			_brazos(sk,lanza,Vector3(0.17,0.51,0.42),true,Vector3(0.65,-0.29,-0.15),Vector3(0.18,0.68,0.58))
			var guia := _pose_guardia(sk,base,-0.06,9.0,0)
			_brazos(sk,guia,Vector3(0.19,0.02,0.63),true,Vector3(0.78,-0.54,0.1),Vector3(0.06,-0.19,0.72))
			claves.append_array([[tiempo*0.19,junta],[tiempo*0.34,junta],[tiempo*0.59,lanza],[tiempo*0.81,lanza],[tiempo*1.14,guia]])
		else:
			var alza := _pose_guardia(sk,base,0.04,-17,0)
			_brazos(sk,alza,Vector3(0.1,0.66,0.13),true,Vector3(0.63,0.33,-0.18),Vector3(-0.14,0.7,0.23))
			var golpe := _pose_guardia(sk,base,-0.24,56,0)
			_brazos(sk,golpe,Vector3(0.43,0.15,0.68),false,AGACHADO_CODO,AGACHADO_PUNO_DIR)
			PosesElemental.girar(sk,golpe,"mixamorig_Head",Vector3.RIGHT,-17)
			claves.append_array([[tiempo*0.29,alza],[tiempo*0.42,alza],[tiempo*IMPACTO,golpe],[tiempo*1.23,golpe]])
		claves.append([dur,guardia])
		ap.get_animation_library("").add_animation(clip,PosesElemental.clip_de_claves(sk,claves,0.045))
	_c.anim_orden = ""
	_c.pj.mirar(_c.mirada,1.0)
	_c.pj.set_velocidad_animacion(1.0,false)
	_c.pj.arbol().pedir("atacar_"+clip,clip,{"bucle":Animation.LOOP_NONE,"mezcla":0.1,"reiniciar":true})
	_c.pj.animacion_actual = clip

func _palmas() -> Vector3:
	var izq: Variant = _c.pj.hueso_ahora("mixamorig_LeftHand")
	var der: Variant = _c.pj.hueso_ahora("mixamorig_RightHand")
	if izq is Transform3D and der is Transform3D:
		return (izq.origin+der.origin)*0.5 + Vector3.UP*0.39 + _c.mirada*0.49
	return _c.global_position + Vector3.UP*_c.altura*0.7

func anticipar_brote(p: Vector3, frente: Vector3, n: int, tiempo: float) -> void:
	if _siembra.is_empty():
		_id_siembra = _c._ataque_id
		_reloj_siembra = 0.0
		_parar_pesado()
		_c.texto("¡Semillas!" if fase == 2 else "¡Raíces vinculadas!", Color(0.82, 1.0, 0.48), 0.35)
	var punto: Node3D
	var raiz: TiranteEnredadera3D
	var semilla: Semilla
	var grieta: Trazos
	if fase == 2:
		semilla = Semilla.new()
		punto = semilla
	else:
		punto = Node3D.new()
	_c.mundo.add_child(punto)
	punto.global_position = p
	if semilla != null:
		semilla.preparar(frente, n)
		semilla.quemada.connect(_quemar_semilla.bind(semilla), CONNECT_ONE_SHOT)
	else:
		raiz = TiranteEnredadera3D.crear(punto, punto, _c)
		raiz.set_process(false)
		raiz.anunciar(0.0)
		grieta = Trazos.new()
		punto.add_child(grieta)
	_siembra.append({"punto": punto, "grieta":grieta, "raiz": raiz, "frente": frente, "n": n, "semilla": semilla,
		"lateral": (_siembra.size()-(n-1)*0.5)*0.56, "inicio": PASO_BROTES * _siembra.size(), "duracion": tiempo})

func _cancelar_siembra() -> void:
	for s in _siembra:
		if is_instance_valid(s.punto):
			s.punto.queue_free()
	_siembra.clear()

## Después del aterrizaje cada semilla usa su propio reloj. Cambiar de
## ataque no cancela lo ya plantado ni permite sembrar otra tanda encima.
func hay_siembra() -> bool:
	return not _siembra.is_empty() or not _plantadas.is_empty() or not _brasas.is_empty()

func _quemar_semilla(semilla: Semilla) -> void:
	if not _plantadas.has(semilla):
		return
	_plantadas.erase(semilla)
	var hilo := TiranteEnredadera3D.crear(_c.mundo, semilla, _c)
	hilo.tree_exiting.connect(semilla.queue_free, CONNECT_ONE_SHOT)
	hilo.prender()
	_brasas.append(hilo)
	PlayLog.event("xiganton_semilla_quemada", {"quedan": _plantadas.size()})

func _retirar_plantadas() -> void:
	for semilla in _plantadas:
		if is_instance_valid(semilla):
			semilla.retirar()
			semilla.queue_free()
	_plantadas.clear()

func _tick_plantadas(delta: float) -> void:
	for i in range(_plantadas.size() - 1, -1, -1):
		var semilla := _plantadas[i]
		if not is_instance_valid(semilla):
			_plantadas.remove_at(i)
			continue
		if not semilla.avanzar(delta):
			continue
		_plantadas.remove_at(i)
		var pos := semilla.global_position
		var celda := Terreno3D.celda_de(pos)
		if not Terreno3D.bloqueada(celda) and not Terreno3D.es_agua(celda):
			Sensacion3D.polvo(_c.mundo, pos, 0.62)
			_brote_visual(pos)
			_c._crear_enredadera(pos, semilla.frente, semilla.cantidad)
			PlayLog.event("xiganton_semilla_brota", {"celda": celda})
		semilla.queue_free()

func _brote_visual(pos: Vector3) -> void:
	var espiral := Trazos.new()
	_c.mundo.add_child(espiral)
	espiral.global_position = pos
	espiral.brotar()
	Trazos.saltar(_c,pos+Vector3.UP*0.36,true)

func _tick_siembra(delta: float) -> void:
	if _siembra.is_empty():
		return
	if _id_siembra != _c._ataque_id or _c.stun_timer > 0.0 or _c.congelado > 0.0:
		_cancelar_siembra()
		_c._t_conjuro = 0.0
		return
	var antes := _reloj_siembra
	_reloj_siembra += delta
	var primera := _siembra[0]
	var palmas := _palmas() if primera.semilla != null else Vector3.ZERO
	var impacto: float = primera.duracion*IMPACTO
	if primera.semilla == null and antes < impacto and _reloj_siembra >= impacto:
		var centro := _c.global_position + _c.mirada*_c.altura*0.39
		sacudir(0.13)
		Sfx3D.play(_c,"elemental_golpe_suelo",-4.0)
		Sensacion3D.polvo(_c.mundo,centro,1.35)
		for lado in [-1,1]:
			Trazos.saltar(_c,centro+_c.mirada.cross(Vector3.UP)*lado*0.98)
	for i in range(_siembra.size() - 1, -1, -1):
		var s := _siembra[i]
		var k := clampf((_reloj_siembra - s.inicio) / s.duracion, 0.0, 1.0)
		var punto: Node3D = s.punto
		var semilla: Semilla = s.semilla
		if semilla != null:
			var suelta: float = s.duracion*SOLTAR + s.inicio*0.32
			var vuelo := clampf((_reloj_siembra-suelta)/(s.duracion+s.inicio-suelta),0,1)
			var origen := palmas+_c.mirada.cross(Vector3.UP)*float(s.lateral)
			if absf(s.lateral)<0.1 and s.n>1:
				origen.y += 0.21
			semilla.volar(origen,vuelo,smoothstep(0.03,0.22,_reloj_siembra))
		else:
			var avance := clampf((_reloj_siembra-impacto)/(s.duracion+s.inicio-impacto),0,1)
			var lado := _c.mirada.cross(Vector3.UP)*float(s.lateral)
			s.grieta.fisura(_c.global_position+_c.mirada*_c.altura*0.39+lado,avance)
			s.raiz.anunciar(avance)
		if k < 1.0:
			continue
		var pos := punto.global_position
		var celda := Terreno3D.celda_de(pos)
		if not Terreno3D.bloqueada(celda) and not Terreno3D.es_agua(celda):
			if semilla != null:
				_plantadas.append(semilla)
				semilla.plantar()
				_siembra.remove_at(i)
				continue
			Sensacion3D.polvo(_c.mundo, pos, 0.52)
			_brote_visual(pos)
			_c._crear_enredadera(pos, s.frente, s.n)
		punto.queue_free()
		_siembra.remove_at(i)
	if _siembra.is_empty() and not _plantadas.is_empty():
		PlayLog.event("xiganton_semillas_plantadas", {"n": _plantadas.size()})
	elif _siembra.is_empty():
		PlayLog.event("elemental_enredaderas", {"n": _c._vides.size()})

## Proyectar desde el centro del fruto hacia la cámara, también en ortográfica.
## Reservar la posición tapada solo si no existe alternativa en el anillo.
func _semilla_visible(p: Vector3, cam: Camera3D, columnas: Array) -> bool:
	var centro := p + Vector3.UP*0.42
	if not cam.is_position_in_frustum(centro):
		return false
	var ojo := cam.project_ray_origin(cam.unproject_position(centro))
	for col in columnas:
		var pie: Vector3 = col.global_position
		var par := Geometry3D.get_closest_points_between_segments(centro, ojo, pie, pie + Vector3.UP*MuroAgrietado3D.ALTO_COLUMNA)
		if par[0].distance_to(par[1]) < 1.04:
			return false
	return true

## Si el punto elegido cae en agua, junto a la jugadora o en otra raíz,
## buscar otro sitio del mismo anillo antes de perder una raíz de la tanda.
func sitio_raiz(p: Vector3, ocupadas: Dictionary) -> Vector3:
	var radio := p - _c.position
	var cam := _c.get_viewport().get_camera_3d() if fase == 2 and _c.is_inside_tree() else null
	var columnas := _columnas_en_pie() if cam != null else []
	var reserva := Vector3.INF
	for paso in range(16):
		var giro := ceilf(paso * 0.5) * (1.0 if paso % 2 == 0 else -1.0)
		var candidato := _c.position + radio.rotated(Vector3.UP, giro * TAU / 16.0)
		var celda := Terreno3D.celda_de(candidato)
		if ocupadas.has(celda) or not Terreno3D.en_mapa(celda) or Terreno3D.es_agua(celda) or Terreno3D.bloqueada(celda) or Terreno3D.altura_en(celda) > 0:
			continue
		if is_instance_valid(_c.jugador) and (Terreno3D.celda_de(_c.jugador.position) == celda or candidato.distance_to(_c.jugador.position) < FILA_HUECO_JUGADORA):
			continue
		if cam != null and not _semilla_visible(candidato,cam,columnas):
			if reserva == Vector3.INF:
				reserva = candidato
			continue
		ocupadas[celda] = true
		return candidato
	if reserva != Vector3.INF:
		ocupadas[Terreno3D.celda_de(reserva)] = true
	return reserva

## Dónde brota la enredadera `i` de `n`. Antes de F3 se queda donde la dejaba el conjuro (`p_defecto`). En F3 van EN FILA a lo largo de la recta él-jugadora (delante de él, sin
## pasar de la jugadora). Si no caben, las restantes se abren a los lados.
func punto_enredadera(i: int, n: int, p_defecto: Vector3) -> Vector3:
	if fase < 3:
		return p_defecto
	var c: Combate3D = _c
	var f := Vector3(c.mirada.x, 0.0, c.mirada.z)
	f = f.normalized() if f.length() > 0.01 else Vector3(0.0, 0.0, 1.0)
	var d0: float = Combate3D.ELEM_ALTO_REF * c._k_ref()
	var tope: float = 1.0e9
	if c.jugador != null and is_instance_valid(c.jugador):
		tope = c._dist(c.jugador.position) - FILA_HUECO_JUGADORA
	var sep: float = FILA_SEPARACION
	if n > 1 and tope < 1.0e8:
		sep = clampf((tope - d0) / float(n - 1), 1.0, FILA_SEPARACION)
	var dist: float = d0 + sep * float(i)
	if dist > tope:
		return c.position + f.rotated(Vector3.UP, (1.0 if i % 2 == 0 else -1.0) * (2.4 if i == 2 else 1.25)) * d0
	return c.position + f * dist


# ---------------------------------------------------------------------------------------------------------------------
#  6 · Las enredaderas, una defensa
# ---------------------------------------------------------------------------------------------------------------------
