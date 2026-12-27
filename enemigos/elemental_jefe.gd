class_name ElementalJefe
extends "res://enemigos/elemental/elemental_raices.gd"

## ---------------------------------------------------------------------------------------------------------------------
## ESTRUCTURA DEL ARCHIVO (27/12/2026): este script se partió en una cadena de herencia (tools/trocear_gd.py), sin cambiar nada de lo que hace.
## Cada capa extiende la anterior; este archivo es la última: conserva la fábrica (`nuevo`), el `tick`, la muerte y la recogida (`class_name ElementalJefe`).
##   enemigos/elemental/elemental_cuerpo.gd   base: señal, constantes y estado compartidos, y el cuerpo (tamaño, cámara, movimiento pesado).
##   enemigos/elemental/elemental_poses.gd   poses: calibración (static vars) y constructores estáticos de las poses y clips del despertar.
##   enemigos/elemental/elemental_obstaculos.gd   obstáculos: el muro de fuego (lo aturde y le corta la charca) y el puzle de la columna.
##   enemigos/elemental/elemental_charcas.gd   fases por vida y charcas: ir a beber, beber y abandonar.
##   enemigos/elemental/elemental_despertar.gd   despertar: el guion sentado hasta la guardia, su sonido y las luces de ojos y gema.
##   enemigos/elemental/elemental_secuencia.gd   presentación: rótulo y barra, modos de espera (hundido, dormido, sentado) y los seq_* de SecuenciaJefe.
##   enemigos/elemental/elemental_siembra.gd   siembra: semillas y raíces del conjuro, dónde brotan y sus plantadas.
##   enemigos/elemental/elemental_aliento.gd   aliento del bosque: aspirar, soplar y cortarlo.
##   enemigos/elemental/elemental_barrido.gd   barrido de ramas: aviso, animación, rama y daño.
##   enemigos/elemental/elemental_raices.gd   raíces quemadas: brasas, rodillas, núcleo y las enredaderas como defensa.
## OJO: `get_script_constant_map()`, `get_script_method_list()` y `source_code` de ESTE script solo devuelven lo suyo, no lo heredado:
## lee las constantes con `ConstantesGuion.de(script)` (nucleo/constantes_guion.gd), que recorre `get_base_script()`.
## ---------------------------------------------------------------------------------------------------------------------
## EL ELEMENTAL DEL BOSQUE COMO JEFE (1/12/2026, Pablo aprobó docs/PROPUESTA_JEFES_ELEMENTAL_GOLEM_2026-12-01.md, sección 1). OPT-IN: solo el elemental creado con
## `Combate3D.invocar_elemental_jefe` (o la pieza de mapa `elemental_jefe`) lo lleva (`Combate3D._jefe_elem`); el elemental normal no cambia en nada.
## Jefe «Guardián de la boca de la cueva», al salir de Cueva_Terrafina. La jugadora solo tiene fuego + flecha + línea vertical (muro) + línea horizontal (haz).
##
## Patrón de AsesinoSigilo y CanouroV2: Combate3D solo guarda `_jefe_elem` y lo llama en `_physics_process` (`tick`), en `_ia` (`ia`), en `_brotar_enredaderas`
## (`n_enredaderas`, `punto_enredadera`), en `_lanzar_raices` (`k_raices_cd`), en `_enredadera_arde` (`al_arder_enredadera`), en `EnlaceEnredadera.on_spell_hit`
## (`al_golpe_enredadera`) y en `_morir_elemental` (`al_morir`). Todo lo demás del V2 (enfurecido al arder, corteza delantera, tirantes, raíces, enredaderas que curan) se queda igual.
##
## REGLAS:
##  1. PRESENTACIÓN: `PresentacionJefe` (epíteto + nombre al ver a la jugadora por primera vez, y su barra). Sustituye a la barra grande de Combate3D (`_construir_barra_jefe`), que aquí se quita.
##  2. FASES por vida (solo avanzan, aunque beba y se cure): F1 100-60 %, F2 60-25 %, F3 < 25 %. `fase_cambiada`, PlayLog «elemental_jefe_fase» y un texto corto.
##  3. CHARCAS (F2 y F3): el agua que lo cura es la del escenario. Cada T_IR_A_CHARCA s, o al cruzar de fase, va a la casilla de agua más cercana a la que llegue en línea recta
##     (no rutea: el elemental no cabe por los pasos de una casilla), bebe T_BEBER s y entonces `_agua_elemental()` (cura y crece la primera vez). Lo aturden, lo congelan, lo empujan
##     o recibe un golpe de DANO_ABANDONA o más de una vez → lo deja. Sin agua en el mapa no hace nada.
##  4. EL MURO DE FUEGO LO ATURDE: si su cuerpo toca una casilla de un muro de fuego de la jugadora (la zona del `muro_geo` de fuego, `ZonaV2.sin_dano_propio`; o la solidez de una
##     barrera de fuego) se prende y queda ELEM_BARRERA_ATURDE s aturdido por el mismo camino que la barrera (`_aturdir_barrera`), con recarga T_RECARGA_MURO s. Cancela lo de la charca.
##     Además el muro de fuego quema las enredaderas que cubre.
##  5. F3: las raíces bajo la jugadora tienen la mitad de recarga y el conjuro saca 3 enredaderas EN FILA a lo largo de la recta él-jugadora (el haz las quema de una pasada).
##  6. LAS ENREDADERAS SON UNA DEFENSA (cambio de Pablo, mismo día): quemarlas YA NO le quita vida (en el elemental normal siguen costándole ELEM_DANO_ENREDADERA_ARDE). Paran lo que
##     no es línea: una flecha que cruza su casilla se detiene contra ella (el mecanismo de siempre: `EnlaceEnredadera` es un reactivo, y el proyectil se acaba en el primer reactivo que
##     golpea, `HechizoVivo._golpes_areas`); un hechizo con línea (haz, muro) las atraviesa. Aquí solo se les añade el aviso: texto «¡Enredadera!» y golpe seco.

## Convierte en jefe al elemental `c`. null si el interruptor está apagado o `c` no es un elemental. Quita su barra grande (la de la presentación la sustituye).
static func nuevo(c: Combate3D, epiteto: String = "", nombre: String = "") -> ElementalJefe:
	if not JEFE_ELEMENTAL or c == null or not c.elemental:
		return null
	var j := ElementalJefe.new()
	j._c = c
	j._vida_previa = c.health
	if c._jefe_capa != null and is_instance_valid(c._jefe_capa):
		c._jefe_capa.queue_free()               # que no salgan dos barras
	c._jefe_capa = null
	j.epiteto = epiteto if epiteto != "" else EPITETO
	j.nombre_jefe = nombre if nombre != "" else NOMBRE
	j.presentacion = PresentacionJefe.crear(c, j.epiteto, j.nombre_jefe)
	c.nombre = j.nombre_jefe.replace("_", " ")
	j._agrandar(ESCALA_JEFE)
	j._preparar_corteza()
	if PESADO:
		c.zancada_sonido *= ZANCADA_K               # 2/12 (Pablo): zancada del modelo grande (pisadas más separadas)
	j._a_camara(true)
	return j

## Lo llama `Combate3D._physics_process` cada fotograma (con la IA parada por hitstop no).
func tick(delta: float) -> void:
	var c: Combate3D = _c
	if c.muerto:
		return
	_inercia_tick(delta)                            # 2/12 (Pablo): movimiento pesado, remate del paso si la IA no anduvo el fotograma anterior
	_cd_muro = maxf(0.0, _cd_muro - delta)
	_cd_texto = maxf(0.0, _cd_texto - delta)
	_cd_texto_beber = maxf(0.0, _cd_texto_beber - delta)
	var caida: float = (_vida_previa - c.health) if _vida_previa >= 0.0 else 0.0
	_vida_previa = c.health
	if _durmiendo:
		_tick_dormido(delta, caida)
	_actualizar_presentacion()
	if _encuadrar_frontera and is_instance_valid(c.jugador) and is_instance_valid(c.pj):
		var minimo := maxf(12.5,c._dist(c.jugador.position)*1.31)
		c.pj.set_meta("distancia_minima_encuadre",minimo)
		if minimo<=12.5:
			_encuadrar_frontera = false
	_actualizar_fase()
	if is_instance_valid(corteza):
		corteza.avanzar(delta,fase,_fraccion())
	_tick_plantadas(delta)
	_tick_siembra(delta)
	_tick_barrido(delta)
	_tick_raices(delta)
	_tick_aliento(delta)
	if de_rodillas():
		return
	_vigilar_muro_de_fuego()
	if fase == 2:
		_t_charca += delta
		if not _quiere and estado == Modo.LIBRE and _t_charca >= T_IR_A_CHARCA:
			_quiere = true
	if estado != Modo.LIBRE:
		_vigilar_charca(delta, caida)


# ---------------------------------------------------------------------------------------------------------------------
#  1 · Presentación
# ---------------------------------------------------------------------------------------------------------------------

## Los shaders de código de este jefe y de sus ataques, para que el calentador los estrene detrás del velo de carga.
static func shaders_de_codigo() -> Array[Shader]:
	var out: Array[Shader] = [_shader_rama(), _shader_nucleo(), RaicesElemental3D.shader_garra(), VientoBosque.shader_aviso()]
	return out

const FIN_MUERTE := 4.35

var _derrumbe: Tween

func _muerte_bosque(arrodillado: bool) -> void:
	if not arrodillado:
		_pose_rodillas()
	if not is_instance_valid(_nucleo):
		_mostrar_nucleo()
	corteza._apagando = true
	_derrumbe = _c.create_tween()
	var tw := _derrumbe
	tw.tween_method(_ultimo_latido, 0.0, T_CAIDA, T_CAIDA)
	tw.tween_callback(func():
		if not arrodillado:
			sacudir(0.17)
			Sensacion3D.polvo(_c.mundo, _c.position, POLVO_APARICION)
		_pose_rodillas(true))
	tw.tween_method(_ultimo_latido, T_CAIDA, 1.35, 1.35 - T_CAIDA)
	tw.tween_callback(_ocultar_nucleo)
	tw.tween_callback(func(): sacudir(0.09))
	tw.tween_method(corteza.desmoronar, 0.0, 1.0, 0.88)
	tw.tween_callback(_c.pj.hide)

func _ultimo_latido(t: float) -> void:
	var k := smoothstep(T_CAIDA, 1.35, t)
	var luz := (1.0-k) * (1.0 + 0.45 * sin(PI*k*3.0))
	corteza.apagar(1.0-smoothstep(0.12,1.08,t))
	if not is_instance_valid(_nucleo):
		return
	var pecho: Variant = _c.pj.hueso_ahora("mixamorig_Spine2")
	if pecho is Transform3D:
		_nucleo.global_position = (pecho as Transform3D).origin + _c.mirada * (_c.altura * 0.16)
	_nucleo.scale = Vector3.ONE * (0.32 + 0.68*luz)
	_nucleo.material_override.set_shader_parameter("latido", luz)
	(_nucleo.get_child(0) as OmniLight3D).light_energy = luz*1.55

func _apagar_brasas() -> void:
	for hilo in _brasas:
		if is_instance_valid(hilo):
			hilo.queue_free()
	_brasas.clear()

## 22/12/2026: lo llama `Combate3D.retirar` (ella murió y al jefe se le recrea): quita del mundo lo que él colgó allí, sin la animación de muerte. Si no, las semillas plantadas se quedaban
## en la arena para siempre, porque su reloj lo llevaba él. La roca y el montículo solo se quitan si no llegó a despertar: el nuevo pone los suyos.
func recoger() -> void:
	_retirar_plantadas()
	cancelar_aliento()
	cancelar_barrido()
	_cancelar_siembra()
	_apagar_brasas()
	if is_instance_valid(_c.pj):
		_a_camara(false)
	if _abierta:
		return
	for n in [_roca, _monticulo]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_roca = null
	_monticulo = null

func al_morir() -> void:
	if _muerto_visto:
		return
	_muerto_visto = true
	var derrumbe := not _c.se_hundio and is_instance_valid(corteza)
	var arrodillado := de_rodillas()
	_retirar_plantadas()
	cancelar_aliento()
	cancelar_barrido()
	_cancelar_siembra()
	if derrumbe:
		_caida = 0.0
		_muerte_bosque(arrodillado)
	else:
		_cerrar_nucleo()
	_apagar_brasas()
	estado = Modo.LIBRE
	_a_camara(false)
	if presentacion != null and is_instance_valid(presentacion):
		presentacion.ocultar_barra()
	_parar_pesado()


# ---------------------------------------------------------------------------------------------------------------------
#  9 · Movimiento pesado (2/12, Pablo: «haz que el elemental tenga un movimiento pesado»). Solo el jefe.
#  Inercia (arranca poco a poco, no frena en seco, giro limitado), pisadas que se notan (temblor de cámara y polvo, solo si ella está cerca) y animación de andar al ritmo real.
#  Combate3D solo llama: `paso_pesado` (en `_mover_paso`), `al_pisada` (en `_sonar_pasos`), `deslizando` y `vel_anim` (en `_animar`). El elemental normal no pasa por nada de esto.
# ---------------------------------------------------------------------------------------------------------------------
