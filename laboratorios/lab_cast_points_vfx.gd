extends Node3D
## MODO CAST POINTS del LabVfxComparativa3D (7/12, Pablo: «prepáralo para un laboratorio rápido donde pueda ampliar y revisar los cast point girando la cámara»).
## No es un lab nuevo: es un modo del lab de VFX (Ctrl+P, o el acceso directo LAB_CAST_POINTS.cmd, que lo abre ya puesto). Repite el proceso del juego con la jugadora real:
##   ESPACIO (1.ª vez) = apuntar: la carga de la mano (la del juego desde el 7/12, VfxToyJuego.CARGA_AL_APUNTAR) crece en la mano libre y se queda EN BUCLE
##                       (llena, respira y las chispas siguen cayendo) hasta que se dispara: no hace falta sostener la tecla para girar la cámara
##   ESPACIO (2.ª vez) = disparar: el gesto de la FAMILIA elegida (CastPoints.POR_FAMILIA) con su clip recortado; en su `instante` el hechizo NACE en el cast point
##   Retroceso         = deja de apuntar sin lanzar
##                      (Pj3D.posicion_punto con su origen + el desplazamiento de la variación), como Lanzador3D._pos_cast_point.
## Marcas: ROJA = el cast point en vivo (sigue la mano mientras dura el gesto) · AMARILLA = donde nació el último (se queda hasta el siguiente) · AZUL = la mano libre.
## Teclas (con el modo puesto mandan estas; las demás del lab siguen igual: Z elemento, C cámara, H panel, flechas / WASD andar):
##   1-7 familia: bola · zona · pilar · muro · barrera · onda · haz       Espacio apunta (carga en bucle) / Espacio dispara · Retroceso cancela · Intro repite sin cargar
##   K pausa / sigue · J un paso (1/30 s) · L cámara lenta ×1 → ×0,25 → ×0,1
##   F foco de la cámara: el cuerpo / el cast point (para acercarse con la rueda a la mano)
##   Cámara libre: ratón dcho. arrastrando gira, rueda acerca, central desplaza; teclado num. 4/6 gira, 8/2 sube/baja, 7/9 acerca/aleja, 5 repone
## La figura que nace es la de la familia con los tamaños validados de F7 (aprox.: el juego la saca de la receta); la onda es un muro que avanza.

const NOMBRE: String = "CastPointsVfx"
const RUTA: String = "res://laboratorios/lab_cast_points_vfx.gd"
const ARG: String = "cast-points"                 ## argumento de usuario que abre el lab con el modo puesto (LAB_CAST_POINTS.cmd)
const CARGA_S: float = 1.2                       ## = VfxToyJuego.CARGA_APUNTAR_S
const RADIO_CARGA: float = 0.4                   ## = RADIO_BOLA_LAB: tan grande como la carga de G (7/12, Pablo); el juego usa 0,12 (RADIO_BOLA_JUEGO)
const LENTAS: Array = [1.0, 0.25, 0.1]
const PASO_S: float = 1.0 / 30.0
const DIST_INICIAL: float = 3.2
const ONDA_VEL: float = 2.5                      ## m/s del muro que avanza
const ONDA_S: float = 1.4
## Figura de FuegoToy y semiejes (m) de cada familia: los validados de F7 (FIGURAS_PARAM); la zona, una bola aplanada.
const FIGURA: Dictionary = {"bola": [0, Vector3(0.4, 0.4, 0.4)], "zona": [0, Vector3(0.9, 0.18, 0.9)], "pilar": [2, Vector3(0.5, 4.0, 0.5)], "muro": [1, Vector3(3.45, 1.5, 0.3)],
	"barrera": [3, Vector3(1.5, 1.5, 1.5)], "onda": [1, Vector3(1.6, 1.0, 0.3)], "haz": [4, Vector3(1.5, 0.5, 0.15)]}

var _lab: Node3D = null
var familia_i: int = 0
var estado: String = "quieto"                    ## quieto · apuntando · gesto
var lenta_i: int = 0
var pausa: bool = false
var foco_en_punto: bool = false
var ultimo: Dictionary = {}                      ## {familia, id, punto: Vector3, dist_mano, t_instante}
var _carga: Node3D = null
var _onda: Node3D = null
var _onda_t: float = 0.0
var _marca_viva: MeshInstance3D = null
var _marca_nacio: MeshInstance3D = null
var _marca_mano: MeshInstance3D = null
var _rotulo: Label3D = null
var _paso_pendiente: int = 0


# ------------------------------------------------------------------ desde el lab ------------------------------------------------------------------

## Ctrl+P: pone o quita el modo. Devuelve el modo (o null si se ha quitado).
static func alternar(lab: Node3D) -> Node:
	var m: Node = lab.get_node_or_null(NOMBRE)
	if m != null:
		m.call("quitar")
		return null
	return poner(lab)


static func poner(lab: Node3D) -> Node:
	var m: Node3D = (load(RUTA) as GDScript).new()
	m.name = NOMBRE
	m.set("_lab", lab)
	lab.add_child(m)
	return m


static func de(lab: Node3D) -> Node:
	return lab.get_node_or_null(NOMBRE)


static func texto(lab: Node3D) -> String:
	var m: Node = de(lab)
	if m == null:
		return "\nCtrl+P MODO CAST POINTS (apuntar con Espacio, gesto de cada familia, marca donde nace, cámara que gira y acerca)"
	return String(m.call("texto_modo"))


# ------------------------------------------------------------------ montaje ------------------------------------------------------------------

func _ready() -> void:
	_marca_viva = _esfera(0.035, Color(1.0, 0.15, 0.1))
	_marca_nacio = _esfera(0.05, Color(1.0, 0.85, 0.1))
	_marca_mano = _esfera(0.025, Color(0.25, 0.6, 1.0))
	_marca_nacio.visible = false
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.fixed_size = true
	_rotulo.pixel_size = 0.0012
	_rotulo.font_size = 22
	_rotulo.outline_size = 6
	_rotulo.modulate = Color(1.0, 0.9, 0.3)
	_rotulo.visible = false
	add_child(_rotulo)
	# la cámara libre, cerca y de lado: lo que se mira es la mano
	var camaras: Array = _lab.get("CAMARAS")
	_lab.call("poner_camara", camaras.find("libre"))
	_lab.set("_orb_dist", DIST_INICIAL)
	var d: Vector3 = _lab.get("_dir")
	_lab.set("_orb_yaw", atan2(-d.x, -d.z) + 1.35)      # de lado, un poco por delante
	_lab.set("_orb_pitch", 0.22)


func quitar() -> void:
	Engine.time_scale = 1.0
	if _carga != null and is_instance_valid(_carga):
		_carga.call("cancelar_carga")
	_lab.set("_orb_pan", Vector3.ZERO)
	queue_free()


func _esfera(r: float, c: Color) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	mi.mesh = sm
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = c
	mat.no_depth_test = true                   # se ve a través del cuerpo y del efecto
	mat.render_priority = 10
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	add_child(mi)
	return mi


# ------------------------------------------------------------------ datos ------------------------------------------------------------------

func familia() -> String:
	return String(CastPoints.FAMILIAS[familia_i])


## La variación de CastPoints que usa la familia elegida (la tabla del juego).
func id() -> String:
	var v: String = String(CastPoints.POR_FAMILIA.get(familia(), ""))
	return v if CastPoints.existe(v) else ""


func _pj() -> Pj3D:
	return _lab.get("_pj") as Pj3D


func _dir() -> Vector3:
	var d: Vector3 = _lab.get("_dir")
	d.y = 0.0
	return d.normalized() if d.length() > 0.001 else Vector3.FORWARD


## Dónde nace el hechizo AHORA (lo mismo que Lanzador3D._pos_cast_point): el origen de la variación más su desplazamiento.
func punto_cast() -> Vector3:
	var v: String = id()
	var pj: Pj3D = _pj()
	if v == "" or pj == null:
		return Vector3.ZERO
	var d: Dictionary = CastPoints.datos(v)
	return pj.posicion_punto(String(d["origen"]), _dir(), CastPoints.mano_libro(v)) + CastPoints.desplazamiento_mundo(v, _dir())


func mano_libre() -> Vector3:
	var pj: Pj3D = _pj()
	var v: String = id()
	return pj.posicion_mano(CastPoints.mano_libre(v)) if pj != null and v != "" else Vector3.ZERO


# ------------------------------------------------------------------ teclas ------------------------------------------------------------------

## Devuelve true si la tecla es de este modo (el lab entonces no la mira).
func tecla(k: InputEventKey) -> bool:
	match k.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7:
			elegir(k.keycode - KEY_1)
		KEY_SPACE:
			# 7/12 (Pablo: «deja la carga en bucle mientras se apunta o previo a lanzar y después disparas»): una pulsación apunta y la carga
			# se queda en bucle (llena, respira y las chispas siguen cayendo) el tiempo que haga falta; otra pulsación dispara. Así se gira la cámara sin sostener nada.
			if estado == "quieto":
				empezar_apuntar()
			elif estado == "apuntando":
				soltar_apuntar()
		KEY_ENTER, KEY_KP_ENTER:
			lanzar_sin_carga()
		KEY_BACKSPACE:
			cancelar_apuntar()
		KEY_K:
			poner_pausa(not pausa)
		KEY_J:
			un_paso()
		KEY_L:
			lenta_i = (lenta_i + 1) % LENTAS.size()
			if not pausa:
				Engine.time_scale = float(LENTAS[lenta_i])
		KEY_F:
			foco_en_punto = not foco_en_punto
			if not foco_en_punto:
				_lab.set("_orb_pan", Vector3.ZERO)
		_:
			return false
	return true


func elegir(i: int) -> void:
	familia_i = clampi(i, 0, CastPoints.FAMILIAS.size() - 1)


func poner_pausa(si: bool) -> void:
	pausa = si
	Engine.time_scale = 0.0 if si else float(LENTAS[lenta_i])


## Avanza un fotograma de 1/30 s con el mundo en pausa.
func un_paso() -> void:
	if not pausa:
		poner_pausa(true)
		return
	_paso_pendiente = 2                               # un fotograma con el tiempo en marcha y se vuelve a parar


# ------------------------------------------------------------------ el proceso del hechizo ------------------------------------------------------------------

## Espacio (1.ª pulsación): apuntar. La carga crece en la mano libre (como en el juego al apuntar) y el libro sale a la mano.
func empezar_apuntar() -> void:
	if estado != "quieto":
		return
	var v: String = id()
	var pj: Pj3D = _pj()
	if v == "" or pj == null:
		return
	if pj.has_method("libro_en_manos"):
		pj.libro_en_manos(true, 0.25, CastPoints.mano_libro(v), true)
	_quitar_carga()
	_carga = _lab.call("_nuevo_toy") as Node3D
	_lab.call("_aplicar_mandos_carga", _carga)      # 7/12: la misma carga que G (chispas, brillo y destello de los mandos del lab)
	(_lab.get("_efectos") as Node3D).add_child(_carga)
	_carga.global_position = mano_libre()
	if _carga.has_method("empezar_carga"):
		_carga.call("empezar_carga", CARGA_S, RADIO_CARGA)
	estado = "apuntando"


## Espacio (2.ª pulsación): el gesto de la familia; el hechizo nace en su instante.
func soltar_apuntar() -> void:
	if estado != "apuntando":
		return
	var v: String = id()
	var sostener: float = Hechizo.HAZ_DURA_S if familia() == "haz" else -1.0
	if not bool(_lab.call("empezar_gesto", v, sostener)):
		_nacer()
		estado = "quieto"
		return
	estado = "gesto"


## Retroceso: deja de apuntar sin lanzar (la carga se encoge y se apaga, como al cancelar en el juego).
func cancelar_apuntar() -> void:
	if estado != "apuntando":
		return
	_quitar_carga()
	var pj: Pj3D = _pj()
	if pj != null and pj.has_method("libro_en_manos"):
		pj.libro_en_manos(false, 0.25, CastPoints.mano_libro(id()), true)
	estado = "quieto"


## Intro: el gesto sin la fase de apuntar (para repetirlo rápido).
func lanzar_sin_carga() -> void:
	if estado != "quieto":
		return
	empezar_apuntar()
	if _carga != null and is_instance_valid(_carga) and _carga.has_method("cancelar_carga"):
		_carga.call("cancelar_carga")
		_carga = null
	soltar_apuntar()


func _process(delta: float) -> void:
	if _paso_pendiente > 0:
		_paso_pendiente -= 1
		Engine.time_scale = 1.0 if _paso_pendiente == 1 else 0.0
	var p: Vector3 = punto_cast()
	var m: Vector3 = mano_libre()
	if _carga != null and is_instance_valid(_carga) and _carga.has_method("esta_cargando") and bool(_carga.call("esta_cargando")):
		_carga.global_position = m if estado == "apuntando" else p
	_marca_viva.global_position = p
	_marca_mano.global_position = m
	if estado == "gesto":
		var g: Dictionary = _lab.call("estado_gesto")
		if String(g.get("id", "")) == "" or String(g.get("fase", "")) != "hacia":
			_nacer()
			estado = "quieto"
	if _onda != null and is_instance_valid(_onda):
		_onda_t += delta
		_onda.global_position += _dir() * ONDA_VEL * delta
		if _onda_t >= ONDA_S:
			_onda = null                                 # se apaga sola: `lanzar(ONDA_S)`
	if foco_en_punto:
		var pj: Pj3D = _pj()
		if pj != null:
			_lab.set("_orb_pan", p - (pj.global_position + Vector3(0, 0.9, 0)))


## El instante del gesto: marca dónde nace y lo hace nacer ahí.
func _nacer() -> void:
	var p: Vector3 = punto_cast()
	var m: Vector3 = mano_libre()
	var fam: String = familia()
	ultimo = {"familia": fam, "id": id(), "punto": p, "dist_mano": snappedf(p.distance_to(m), 0.001), "origen": String(CastPoints.datos(id()).get("origen", ""))}
	_marca_nacio.global_position = p
	_marca_nacio.visible = true
	_rotulo.global_position = p + Vector3(0, 0.12, 0)
	_rotulo.text = "nace aquí · %s (%s)" % [fam, id()]
	_rotulo.visible = true
	var dir: Vector3 = _dir()
	var efectos: Node3D = _lab.get("_efectos")
	if fam == "bola" and _carga != null and is_instance_valid(_carga) and _carga.has_method("soltar"):
		_carga.global_position = p
		_carga.call("soltar", dir)                     # la MISMA bola de la mano (pop) sale volando
		(_lab.get("_bolas") as Array).append({"nodo": _carga, "origen": p, "dir": dir, "modo": "fin", "alcance": 3.5, "normal": -dir})
		_lab.set("ultimo_efecto", _carga)
		_carga = null
		return
	if fam == "haz" and _carga != null and is_instance_valid(_carga) and _carga.has_method("estallar_carga"):
		_carga.global_position = p
		_carga.call("estallar_carga", clampf((FIGURA["haz"][1] as Vector3).z * FuegoToy.HAZ_ABRE, 0.2, 0.5))      # 7/12: como en el juego (VfxToyJuego._estallar_carga_haz): la carga se suelta con su destello y de ahí sale el chorro
		_carga = null
	_quitar_carga()
	var f: Array = FIGURA[fam]
	var s: Vector3 = f[1]
	var e: Node3D = _lab.call("_nuevo_toy") as Node3D
	if not e.has_method("definir"):
		e.queue_free()
		return
	var pie_y: float = _pj().global_position.y
	if fam == "haz":
		s.y = maxf(p.y - pie_y, 0.4)                   # 7/12: como VfxToyJuego._haz: el toy en el suelo y el eje del chorro a la altura del cast point (antes salía por encima de la cabeza)
	e.call("definir", int(f[0]), s.x, s.y, s.z, false)
	efectos.add_child(e)
	# Lo que sale de la mano (haz, onda) nace en el cast point; lo que se planta (zona, pilar, muro, barrera) en el DESTINO, una casilla delante, como
	# Lanzador3D.origen_conjuro: el cast point es de dónde sale la energía (manos arriba, golpe al suelo), no dónde se levanta la figura.
	var destino: Vector3 = destino_figura()
	match fam:
		"haz":
			e.global_position = Vector3(p.x, pie_y, p.z)
			e.look_at(e.global_position + Vector3(dir.x, 0.0, dir.z), Vector3.UP)
		"onda":
			e.global_position = Vector3(p.x, destino.y, p.z)
			e.look_at(e.global_position + dir, Vector3.UP)
		"zona":
			e.global_position = destino + Vector3(0, 0.05, 0)
		"barrera":
			e.global_position = destino
		_:
			e.global_position = destino
			e.look_at(e.global_position + dir, Vector3.UP)
	e.call("lanzar", Hechizo.HAZ_DURA_S if fam == "haz" else (ONDA_S if fam == "onda" else 2.0))
	_lab.set("ultimo_efecto", e)
	if fam == "onda":
		_onda = e
		_onda_t = 0.0


## Dónde se planta una figura que no sale de la mano: una casilla delante de los pies (Lanzador3D.origen_conjuro).
func destino_figura() -> Vector3:
	var pie: Vector3 = _pj().global_position
	return Vector3(pie.x, pie.y, pie.z) + _dir() * Terreno3D.casilla


func _quitar_carga() -> void:
	if _carga != null and is_instance_valid(_carga) and _carga.has_method("cancelar_carga"):
		_carga.call("cancelar_carga")
	_carga = null


func texto_modo() -> String:
	var v: String = id()
	var d: Dictionary = CastPoints.datos(v)
	var lista: PackedStringArray = []
	for i in CastPoints.FAMILIAS.size():
		lista.append(("[%d %s]" if i == familia_i else "%d %s") % [i + 1, CastPoints.FAMILIAS[i]])
	var s: String = "\n\nMODO CAST POINTS (Ctrl+P lo quita) · elemento %s (Z)\n%s\n" % [String(_lab.get("elemento")).to_upper(), " · ".join(lista)]
	if not d.is_empty():
		var rec: Vector2 = CastPoints.recorte(v)
		s += "gesto %s · clip %s · recorte %.2f–%.2f · instante %.2f · origen %s · libro en la %s · desplazamiento %s\n" % [v, CastPoints.rol_clip(v), rec.x, rec.y, float(d["instante"]),
			String(d["origen"]), CastPoints.mano_libro(v), str(CastPoints.desplazamiento(v))]
	s += "ESPACIO apunta (carga en bucle en la mano) · ESPACIO otra vez dispara (gesto y nace) · Retroceso cancela · Intro repite sin cargar · ahora: %s" % estado
	s += "\nK pausa %s · J un paso · L cámara lenta ×%.2f · F foco en %s" % ["SÍ" if pausa else "no", float(LENTAS[lenta_i]), "el cast point" if foco_en_punto else "el cuerpo"]
	s += "\nmarcas: ROJA cast point en vivo · AMARILLA donde nació el último · AZUL la mano libre"
	if not ultimo.is_empty():
		s += "\núltimo: %s (%s) nació en origen «%s», a %.3f m de la mano libre" % [ultimo["familia"], ultimo["id"], ultimo["origen"], float(ultimo["dist_mano"])]
	return s
