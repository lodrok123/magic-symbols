@abstract
# ElementalJefe, capa 8 de 10: aliento del bosque: aspirar, soplar y cortarlo.
extends "res://enemigos/elemental/elemental_siembra.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func de_rodillas() -> bool
@abstract func _mostrar_nucleo() -> void
@abstract func _ocultar_nucleo() -> void

var _estela: Trazos

const VientoBosque := preload("res://enemigos/aliento_bosque.gd")

const T_ASPIRAR := 2.6

const T_RAFAGA := 0.55

const FIN_ALIENTO := T_ASPIRAR + 1.15

const ATURDE_ALIENTO := 1.8

var _viento: VientoBosque

var _id_aliento := -1

var _t_aliento := 0.0

var _cd_aliento := 0.0

var _dir_aliento := Vector3.ZERO

var _golpe_aliento := false

var _pecho_aliento := Vector3.ZERO

func en_aliento() -> bool:
	return _id_aliento >= 0

func aspirando() -> bool:
	return en_aliento() and _t_aliento < T_ASPIRAR

func puede_aspirar(dist: float) -> bool:
	if fase < 2 or not _plantadas.is_empty() or estado != Modo.LIBRE or _cd_aliento > 0.0 or de_rodillas() or en_aliento():
		return false
	if _c._ataque > 0.0 or _c._descanso > 0.0 or _c._t_raices > 0.0 or _c.stun_timer > 0.0 or _c.congelado > 0.0:
		return false
	if fase == 2 and (_quiere or _t_charca + FIN_ALIENTO >= T_IR_A_CHARCA):
		return false
	# Una flecha sencilla debe poder llegar. Las raíces y la piedra dan cobertura.
	return dist >= 2.0 and dist <= 5.6 and is_instance_valid(_c.jugador) and Terreno3D.linea_libre(_c.position, _c.jugador.position) and columna_que_la_esconde() == null

func iniciar_aliento() -> void:
	_parar_pesado()
	_c.moviendo = 0
	_c._carga = 0.0
	_c._ataque_id += 1
	_id_aliento = _c._ataque_id
	_c._ataque = FIN_ALIENTO
	_c._t_anim = FIN_ALIENTO
	_c._descanso = FIN_ALIENTO + 0.65
	_c._cd_raices = maxf(_c._cd_raices, FIN_ALIENTO + 0.65)
	_c.anim_orden = ""
	_t_aliento = 0.0
	_golpe_aliento = false
	_cd_aliento = 11.0 if fase == 3 else 14.0
	_dir_aliento = Vector3(_c.mirada.x, 0, _c.mirada.z).normalized()
	_c.pj.mirar(_dir_aliento, 1.0)
	_animar_aliento()
	_mostrar_nucleo()
	_viento = VientoBosque.new()
	_c.add_child(_viento)
	_viento.preparar(_dir_aliento)
	_actualizar_aspiracion()
	Combate3D.flotante(_c.mundo, _c.position + Vector3.UP * (_c.altura * 0.9), "¡Aliento! Fuego + flecha", Color(1.0,0.92,0.67), 1.25)
	Sfx.play_en(_c, "viento_carga", _c.position)
	PlayLog.event("xiganton_aspira", {"fase": fase})

func _animar_aliento() -> void:
	var ap := _ap_pj()
	var sk := _c.pj._esqueleto()
	if ap == null or sk == null or not ap.has_animation(POSE_BASE_CLIP) or _c.pj.arbol() == null:
		return
	if not ap.has_animation("Elem_Aliento"):
		var base := ap.get_animation(POSE_BASE_CLIP)
		var guardia := _pose_guardia(sk, base, 0.0, 0.0, 0.0)
		var abre := _pose_guardia(sk, base, 0.045, -16.0, 0.08)
		_brazos(sk, abre, Vector3(0.69,-0.11,0.05), true, Vector3(0.42,-0.68,-0.38), Vector3(0.32,0.76,0.26))
		var carga := PosesElemental.copia(abre)
		PosesElemental.girar(sk, carga, "mixamorig_Spine1", Vector3.RIGHT, -9.0)
		PosesElemental.girar(sk, carga, "mixamorig_Head", Vector3.RIGHT, -7.0)
		var soplo := _pose_guardia(sk, base, -0.23, 49.0, -0.14)
		_brazos(sk, soplo, Vector3(0.55,0.18,0.77), false, AGACHADO_CODO, AGACHADO_PUNO_DIR)
		PosesElemental.girar(sk, soplo, "mixamorig_Head", Vector3.RIGHT, -25.0)
		var claves := [[0.0, guardia], [0.72, abre], [T_ASPIRAR - 0.15, carga],
			[T_ASPIRAR + 0.12, soplo], [T_ASPIRAR + 0.43, soplo], [FIN_ALIENTO, guardia]]
		ap.get_animation_library("").add_animation("Elem_Aliento", PosesElemental.clip_de_claves(sk, claves, 0.07))
	_c.pj.set_velocidad_animacion(1.0, false)
	_c.pj.arbol().pedir("atacar_aliento", "Elem_Aliento", {"bucle": Animation.LOOP_NONE, "mezcla": 0.16, "reiniciar": true})
	_c.pj.animacion_actual = "aliento"

func _actualizar_aspiracion() -> void:
	var k := _t_aliento / T_ASPIRAR
	var pecho: Variant = _c.pj.hueso_ahora("mixamorig_Spine2")
	var centro: Vector3 = pecho.origin if pecho is Transform3D else _c.global_position + Vector3.UP * _c.altura * 0.57
	_pecho_aliento = centro + _dir_aliento * _c.altura * 0.19
	_nucleo.global_position = _pecho_aliento
	_nucleo.scale = Vector3.ONE * (0.76 + 0.36*k + 0.09*sin(18.0*k + 12.0*k*k))
	_viento.mover(_pecho_aliento, k, -1.0)

func _tick_aliento(delta: float) -> void:
	_cd_aliento = maxf(0.0, _cd_aliento - delta)
	if not en_aliento():
		return
	var jug := _c.jugador
	if _id_aliento != _c._ataque_id or _c.stun_timer > 0.0 or _c.congelado > 0.0 or not is_instance_valid(jug) or jug.muerto:
		cancelar_aliento()
		return
	var antes := _t_aliento
	_t_aliento += delta
	if aspirando():
		_actualizar_aspiracion()
		return
	if antes < T_ASPIRAR:
		_ocultar_nucleo()
		Sfx.play_en(_c, "viento_impacto", _c.position)
		sacudir(0.09)
		PlayLog.event("xiganton_sopla", {"fase": fase})
	var onda := (_t_aliento - T_ASPIRAR) / T_RAFAGA
	var cabeza: Variant = _c.pj.hueso_ahora("mixamorig_Head")
	var boca: Vector3 = cabeza.origin if cabeza is Transform3D else _pecho_aliento
	_viento.mover(boca + _dir_aliento*0.24, 1.0, onda)
	if not _golpe_aliento and antes < T_ASPIRAR + T_RAFAGA:
		var v := jug.global_position - _c.global_position
		var misma_altura := absf(v.y) < Terreno3D.ALTO_NIVEL * 0.85
		v.y = 0.0
		var r := v.length() / VientoBosque.RADIO
		var previa := maxf(0.0, (antes - T_ASPIRAR) / T_RAFAGA)
		if misma_altura and r <= minf(1.0, onda) and r >= previa - 0.09 and v.normalized().dot(_dir_aliento) >= cos(VientoBosque.ANGULO):
			if Terreno3D.linea_libre(_c.position, jug.position) and columna_que_la_esconde() == null:
				_golpe_aliento = true
				var vida := jug.vida
				jug.recibir_dano(28.0, _c.position)
				if jug.vida < vida and not jug.muerto:
					jug.push(_dir_aliento, 7.0)
	if _t_aliento >= FIN_ALIENTO:
		cancelar_aliento()

func interrumpir_aliento() -> void:
	if not aspirando():
		return
	_c._cancelar_ataque()
	_c._descanso = ATURDE_ALIENTO
	_c._aturdido_v2 = true
	_c._aturdir(ATURDE_ALIENTO)
	_c.texto_grande("¡Aliento cortado!", Combate3D.COLORES["fuego"])
	Sensacion3D.ping_debil(_c)
	PlayLog.event("xiganton_aliento_interrumpido", {"fase": fase})

func cancelar_aliento() -> void:
	if not en_aliento():
		return
	_id_aliento = -1
	_ocultar_nucleo()
	if is_instance_valid(_viento):
		_viento.queue_free()
	_viento = null
