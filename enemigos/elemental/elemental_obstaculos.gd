@abstract
# ElementalJefe, capa 3 de 10: obstáculos: el muro de fuego (lo aturde y le corta la charca) y el puzle de la columna.
extends "res://enemigos/elemental/elemental_poses.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _abandonar(motivo: String) -> void

## Las casillas de los muros de fuego vivos de la jugadora (Dictionary Vector2i -> true): la zona del `muro_geo` de fuego (`sin_dano_propio`: el flag que solo ponen los muros de la
## jugadora, no las explosiones de una flecha ni las zonas ajenas) y la solidez de una barrera de fuego. No cuentan el suelo quemado ni las llamas de las enredaderas.
func celdas_de_muro_de_fuego() -> Dictionary:
	var r: Dictionary = {}
	var l: Lanzador3D = _c.lanz
	if l == null or not is_instance_valid(l):
		return r
	for z in l._zonas_v2:
		if is_instance_valid(z) and not (z as Node).is_queued_for_deletion() and String(z.elemento) == "fuego" and bool(z.sin_dano_propio) and float(z.vida) > 0.0 and not z.has_meta("toque") and (z.muro == null or z.tramo > 0.0):
			r.merge(z.celdas)
	for s in l._solideces_v2:
		if is_instance_valid(s) and not (s as Node).is_queued_for_deletion() and String(s.elemento) == "fuego" and not s.retraida():
			r.merge(s.celdas)
	return r

## ¿Hay una casilla de `muros` en la recta de `a` a `b` (sin contar la de `a`)? Se muestrea a un cuarto de casilla.
func _muro_entre(muros: Dictionary, a: Vector3, b: Vector3) -> bool:
	if muros.is_empty():
		return false
	var inicio: Vector2i = Terreno3D.celda_de(a)
	var pasos: int = maxi(1, ceili(Vector2(b.x - a.x, b.z - a.z).length() / (Terreno3D.casilla * 0.25)))
	for i in range(1, pasos + 1):
		var cq: Vector2i = Terreno3D.celda_de(a.lerp(b, float(i) / float(pasos)))
		if cq != inicio and muros.has(cq):
			return true
	return false

## ¿Un muro de fuego le impide beber? Si cubre la casilla de la charca, la suya o alguna de la recta entre las dos (donde bebe).
func _muro_en_el_trago(muros: Dictionary) -> bool:
	if muros.is_empty():
		return false
	var c: Combate3D = _c
	return muros.has(celda_charca) or muros.has(Terreno3D.celda_de(c.position)) or _muro_entre(muros, c.position, Terreno3D.centro_de(celda_charca, c.position.y))

func _no_puede_beber() -> void:
	if _cd_texto_beber > 0.0:
		return
	no_pudo_beber += 1                           # una vez por aviso (no por fotograma)
	_cd_texto_beber = T_TEXTO_ENREDADERA
	_c.texto("¡No puede beber!", Color(1.0, 0.55, 0.25), 0.3)
	PlayLog.event("elemental_jefe_no_bebe", {"motivo": "muro de fuego"})

## ¿Esta enredadera suya no lo cura porque un muro de fuego corta la recta entre los dos? (su tirante se corta mientras tanto). Vale con el muro puesto sobre ella o entre medias.
func enredadera_cortada(vid: Enredadera3D) -> bool:
	if vid == null or not is_instance_valid(vid):
		return false
	var muros: Dictionary = celdas_de_muro_de_fuego()
	if muros.is_empty():
		return false
	var p: Vector3 = vid.global_position
	return muros.has(Terreno3D.celda_de(p)) or _muro_entre(muros, _c.position, p)

func _contacto_muro(p: Vector3, radio: float) -> bool:
	for z: Lanzador3D.ZonaV2 in _c.lanz._zonas_v2:
		if not is_instance_valid(z) or z.is_queued_for_deletion() or z.elemento != "fuego" or not z.sin_dano_propio or z.vida <= 0.0:
			continue
		if z.muro != null:
			if z.toca_muro(p, radio, radio * 2.0):
				return true
			continue
		if z.has_meta("toque"):
			continue
		for o in [Vector3.ZERO, Vector3.RIGHT * radio, Vector3.LEFT * radio, Vector3.FORWARD * radio, Vector3.BACK * radio]:
			if z.celdas.has(Terreno3D.celda_de(p + o)):
				return true
	for sol in _c.lanz._solideces_v2:
		if is_instance_valid(sol) and not sol.is_queued_for_deletion() and sol.elemento == "fuego" and not sol.retraida():
			for o in [Vector3.ZERO, Vector3.RIGHT * radio, Vector3.LEFT * radio, Vector3.FORWARD * radio, Vector3.BACK * radio]:
				if sol.celdas.has(Terreno3D.celda_de(p + o)):
					return true
	return false

func _vigilar_muro_de_fuego() -> void:
	var c: Combate3D = _c
	var celdas: Dictionary = celdas_de_muro_de_fuego()
	if celdas.is_empty():
		return
	# El muro quema las enredaderas que cubre (la zona golpea lo que está en sus casillas, pero la enredadera no es un Reactivo3D).
	for v in c._vides:
		if is_instance_valid(v) and (v as Enredadera3D).fase in [Enredadera3D.Fase.VIVA, Enredadera3D.Fase.BROTANDO] \
				and _contacto_muro((v as Node3D).global_position, 0.35):
			(v as Enredadera3D).quemar()
	if _cd_muro > 0.0 or c.congelado > 0.0:
		return
	if _contacto_muro(c.global_position, _radio() * 0.8):
		_aturdir_por_muro()

func _aturdir_por_muro() -> void:
	var c: Combate3D = _c
	_cd_muro = T_RECARGA_MURO
	aturdidos_por_muro += 1
	c.prender_por_contacto()                     # se prende (quemando) si puede: mojado o congelado no
	_abandonar("muro")
	c._aturdir_barrera()                         # el mismo aturdimiento de la barrera (`_aturdido_v2`, ELEM_BARRERA_ATURDE s)
	PlayLog.event("elemental_jefe_muro_fuego", {"s": Combate3D.ELEM_BARRERA_ATURDE})


# ---------------------------------------------------------------------------------------------------------------------
#  5 · F3: raíces y enredaderas
# ---------------------------------------------------------------------------------------------------------------------

const COLUMNA_DANO: float = 0.15                ## fracción de su vida máxima que le quita la columna al aplastarlo

const T_ATURDIDO_COLUMNA: float = 4.0           ## s aturdido (el mismo aturdimiento que el muro de fuego y la barrera: `_aturdido_v2`; el de la barrera dura 1,5)

const RANGO_EXTRA_COLUMNA: float = 2.0          ## u de más en su rango de golpe cuando ella está escondida tras una columna (él no puede acercarse: la casilla de la columna lo frena a ~2,3 u de su centro)

const LADO_ESCONDITE: float = 1.4               ## u: ella está «detrás» de la columna si su centro queda a esto o menos del eje él-columna

const LADO_COLUMNA: float = 1.5                 ## u a cada lado del eje de su puño en que da a una columna (como mucho el ancho del puño)

const MARGEN_ALCANCE_COLUMNA: float = 0.5       ## u de más sobre lo que la columna le alcanza al caer (ALTO_COLUMNA + su radio): más lejos el puñetazo no cuenta como golpe a la columna

var columnas_golpeadas: int = 0                 ## cuántas columnas ha tumbado con su puñetazo (pruebas)

var aplastado_veces: int = 0                    ## cuántas veces le ha caído una encima (pruebas)

## Las columnas del puzle que siguen en pie.
func _columnas_en_pie() -> Array:
	var r: Array = []
	for n in _c.get_tree().get_nodes_in_group(ColumnaJefe3D.GRUPO):
		if is_instance_valid(n) and n is ColumnaJefe3D and not (n as ColumnaJefe3D).roto_ya:
			r.append(n)
	return r

## ¿Hay una columna en pie entre él y ella, con ella escondida detrás (a ≤ LADO_ESCONDITE del eje)? Devuelve la columna o null.
func columna_que_la_esconde() -> ColumnaJefe3D:
	var c: Combate3D = _c
	if c.jugador == null or not is_instance_valid(c.jugador) or c.jugador.muerto:
		return null
	var hacia: Vector3 = c.jugador.position - c.position
	hacia.y = 0.0
	var dist: float = hacia.length()
	if dist < 0.1:
		return null
	var f: Vector3 = hacia / dist
	var lat := Vector3(-f.z, 0.0, f.x)
	for col in _columnas_en_pie():
		var rel: Vector3 = (col as Node3D).global_position - c.position
		rel.y = 0.0
		var delante: float = rel.dot(f)
		if delante > 0.5 and delante < dist and absf(rel.dot(lat)) <= LADO_ESCONDITE:
			return col
	return null

## `Combate3D._rango_ataque`: con ella escondida tras una columna pega desde más lejos (si no, la casilla de la columna le impediría acercarse lo bastante y nunca pegaría).
func rango_extra() -> float:
	return RANGO_EXTRA_COLUMNA if columna_que_la_esconde() != null else 0.0

## `Combate3D._golpe_elemental`, al caer el puño (`f` = hacia dónde mira, `k` = su escala): si una columna en pie queda en el área del puñetazo y ella NO está delante de ella,
## el puño da en la columna: la tumba hacia él y el puñetazo no llega a la jugadora (devuelve true: Combate3D no le hace daño). Si ella está más cerca que la columna, se lo lleva ella.
func columna_golpeada(f: Vector3, k: float) -> bool:
	var c: Combate3D = _c
	var lat := Vector3(-f.z, 0.0, f.x)
	var delante_j: float = INF
	if c.jugador != null and is_instance_valid(c.jugador) and not c.jugador.muerto:
		var rj: Vector3 = c.jugador.position - c.position
		rj.y = 0.0
		var dj: float = rj.dot(f)
		if dj >= -0.3 and dj <= Combate3D.ELEM_ALCANCE_GOLPE * k and absf(rj.dot(lat)) <= Combate3D.ELEM_ANCHO_GOLPE * k:
			delante_j = dj
	var tope: float = minf(Combate3D.ELEM_ALCANCE_GOLPE * k, MuroAgrietado3D.ALTO_COLUMNA + _radio() + MARGEN_ALCANCE_COLUMNA)
	var mejor: ColumnaJefe3D = null
	var d_mejor: float = INF
	for col in _columnas_en_pie():
		var rel: Vector3 = (col as Node3D).global_position - c.position
		rel.y = 0.0
		var delante: float = rel.dot(f)
		if delante < 0.0 or delante > tope or absf(rel.dot(lat)) > minf(Combate3D.ELEM_ANCHO_GOLPE * k, LADO_COLUMNA):
			continue
		if delante_j < delante - 0.3:
			continue                                 # ella está por delante de la columna: el puño la alcanza a ella primero
		if delante < d_mejor:
			d_mejor = delante
			mejor = col
	if mejor == null or not mejor.golpeada_por_jefe(c):
		return false
	columnas_golpeadas += 1
	PlayLog.event("elemental_jefe_golpea_columna", {"distancia": snappedf(d_mejor, 0.1)})
	return true

## La columna le ha caído encima: daño grande y aturdido (por el camino del muro de fuego/barrera: `_aturdido_v2`).
func al_aplastar(_col: ColumnaJefe3D) -> void:
	var c: Combate3D = _c
	if c.muerto:
		return
	aplastado_veces += 1
	_abandonar("columna")                            # si iba a beber o bebía, lo deja
	c.receive_damage(c.vida_max * COLUMNA_DANO)
	PlayLog.event("elemental_jefe_aplastado", {"vida": snappedf(c.health, 0.1), "s": T_ATURDIDO_COLUMNA})
	if c.muerto:
		return
	c._cancelar_ataque()
	c._aturdido_v2 = true
	c._aturdir(T_ATURDIDO_COLUMNA)
	c._cancelar_raices()
	c.texto_grande("¡Aplastado!", Color(1.0, 0.7, 0.3), 0.2)
