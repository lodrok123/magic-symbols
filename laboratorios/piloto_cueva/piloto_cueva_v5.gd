extends "res://laboratorios/piloto_cueva/piloto_cueva_v4.gd"
## PILOTO DE ARTE DE LA CUEVA, V5 (7/12/2026). Pablo (chat, 7/12): «prueba lo siguiente», seis mejoras por prioridad:
##   1 · Suelo que describa el recorrido: bandas de desgaste anchas entre accesos y objetivos en la galería y la mina, con depósitos a los
##       lados (antes `zona_paso` solo dependía de la distancia a la pared). Mismo tono de suelo. Referencia: Tunic.
##   2 · Decorado en masas mayores: en la galería, grupos que nacen de la pared y se extienden hacia los afloramientos, con tamaños y huecos
##       variados (en vez de viñetas sueltas). Referencia: Trine.
##   3 · Un hito reconocible por sala: raíz dominante en la galería, frente de extracción con raíles en la mina, altar en el santuario y
##       formación de cristal en el este. Luz y detalle alrededor de un destino (referencia: Ori).
##   4 · Musgo y raíces: manchas más planas y unidas, con bordes dispersos y musgo sobre las rocas; raíces pequeñas medio enterradas o
##       pegadas a la pared.
##   5 · Oclusiones y apoyos: huella completa al excluir el decorado (no solo la casilla del punto), trama de transparencia menos visible.
##   6 · Atrezo de la mina con lógica: raíles seguidos, herramientas que apuntan al frente, cajas en almacenes.
##
## Hereda de la V4 (que sigue en PilotoCuevaV4.tscn para comparar) y va sobre el mismo mapa. Ctrl+F2 alterna V5 y V3 (lo que pone la
## V5 encima de la V3); para la V4, su escena.

const LC5 := "res://arte/lostcave/piezas/"

## --- 1 · Recorrido ---
const RECORRIDO_SALAS: Array = ["galeria_oeste", "galeria_este", "mina"]
const RUTA_NUCLEO: float = 1.5              ## u: medio ancho de la banda de desgaste
const RUTA_DEPOSITO: float = 2.9            ## u: hasta dónde llegan los depósitos de los lados
const RUTA_LIBRE: float = 1.15              ## u desde el eje del recorrido sin decorado (el paso queda limpio)
const RUTA_FUERZA: float = 1.0              ## `recorrido` del sombreador del suelo
const RUTA_PX_POR_U: float = 2.0            ## resolución de la máscara del recorrido
const RUTA_PIEDRAS: float = 0.30            ## probabilidad de piedra suelta cada 0,8 u a cada lado del paso
const RUTA_FUNDIDO: float = 3.0             ## u en las que la banda se estrecha hasta desaparecer al llegar a una sala sin recorrido
const SUELO_V5: Dictionary = {"zona_paso": 0.3}   ## el paso claro genérico, más suave: ahora lo marca el recorrido
## Revisión de Pablo (7/12, segunda tanda): claridad, desgaste y depósitos por separado; dos intensidades para comparar desde la cámara.
## «suave» es la de la primera entrega de la V5.
const RUTAS_V5: Dictionary = {
	"suave": {"recorrido_claro": 0.30, "recorrido_liso": 0.6, "recorrido_deposito": 0.6},
	"marcada": {"recorrido_claro": 0.42, "recorrido_liso": 0.7, "recorrido_deposito": 0.35},
}
const RUTA_INICIAL: String = "marcada"
## --- 2 · Masas de la galería ---
const LENGUAS_POR_SALA: int = 7             ## grupos que nacen de la pared hacia dentro (además de los que van a los afloramientos)
const LENGUA_LARGO: Vector2 = Vector2(2.0, 3.6)   ## casillas
const LENGUA_SEPARACION: float = 4.0        ## casillas entre arranques
## --- 3 · Hitos ---
## [sala, tipo, variante] (las dos raíces, con silueta distinta: «barrido» se va hacia un lado, «nudo» son dos troncos sobre un montón de piedras)
const HITOS: Array = [["galeria_oeste", "raiz", "barrido"], ["galeria_este", "raiz", "nudo"], ["mina", "frente", ""], ["santuario", "altar", ""],
	["este", "cristales", ""]]
const HITO_RESERVA: float = 2.3             ## u alrededor del hito sin decorado suelto
const RAIZ_TRONCO_ESCALA: float = 1.3         ## la raíz gruesa que sube por la pared (lost_root_b)
## --- 4 · Musgo y raíces ---
const MUSGO_V5_TAM: Vector2 = Vector2(0.14, 0.34)   ## radio del cojín (u): más ancho que en la V3 (0,07-0,20)…
const MUSGO_V5_ALTO: Vector2 = Vector2(0.6, 1.0)    ## …y mucho más bajo (malla propia de la V5: una mancha de borde lobulado, 0,1 de alto)
const MUSGO_BORDE: float = 0.4              ## cojines sueltos alrededor de cada corro (× los del corro)
const MUSGO_ROCA_PROB: float = 0.45         ## rocas con musgo encima
const RAIZ_ENTERRADA: Vector2 = Vector2(0.35, 0.5)  ## fracción del alto enterrada (junto a la pared, en lo abierto)
## --- 5 · Oclusión ---
## Segunda tanda: el círculo solo se abre cuando algo con cuerpo tapa DE VERDAD a la jugadora (rayos de la cámara a sus pies, pecho y
## cabeza); entonces es un hueco limpio (se ve con su color), no una trama. Si nada la tapa, no hay círculo: las rocas bajas no se punteán.
const OCLUSION_RADIO: float = 1.45          ## radio del hueco cuando la tapan (la escena de la V4 lleva 1,9 siempre)
const OCLUSION_ALFA_MIN: float = 0.0        ## opacidad en el centro del hueco (Ocluso3D lleva 0,12; la primera V5, 0,4)
const OCLUSION_PUNTOS: Array = [0.25, 0.9, 1.5]   ## alturas (u) de la jugadora a las que se tiran los rayos
const OCLUSION_VELOCIDAD: float = 7.0       ## u/s a las que se abre y se cierra el hueco
## --- Musgo fundido con el suelo (segunda tanda): máscara de vegetación del sombreador (tierra húmeda y verde alrededor de cada mancha) ---
const VEG_BORDE: float = 0.6                ## u de tierra húmeda que rodean cada pieza de musgo (además de su tamaño)
const VEG_FUERZA: float = 0.9               ## veg_suelo
const VEG_MARGEN: float = 2.0               ## × el radio de cada mancha de musgo
const VEG_PX_POR_U: float = 3.0
## --- 6 · Mina ---
const RAIL: String = LC5 + "lost_straightrail_a.tscn"   ## 2,41 u de largo (eje X)
const RAIL_PASO: float = 2.36
const RAILES_MAX: int = 7
const ALMACENES: int = 2
const APARTADERO: bool = true               ## vía corta paralela con las vagonetas sueltas (las del mapa se quitan del mapa)

var _v5_rng := RandomNumberGenerator.new()
var _v5_ok := true
var _v5_en_hito := false
var _v5_reservas: Array = []                ## Vector3(x, z, radio)
var _v5_atrezo_pos: Array = []              ## Vector2 (u) de las piezas del mapa
var _v5_isla: Dictionary = {}               ## casillas de los afloramientos
var _v5_dist := PackedFloat32Array()        ## distancia (u) al eje del recorrido, por píxel de la máscara
var _v5_w := 0
var _v5_h := 0
var _v5_rect := Vector4.ZERO
var _v5_rutas: Array = []                   ## [sala, PackedVector2Array (u), PackedFloat32Array (peso 0-1 por punto)]
var _v5_mascara: ImageTexture
var v5_hitos: Array = []                    ## [{sala, tipo, celda, pos}] (las capturas los leen)
var _v5_frente: Dictionary = {}
var _v5_railes_mapa: Array = []             ## Node3D de los raíles del mapa (la vía de la mina)
var _v5_caminos: Dictionary = {}            ## sala -> [siguiente casilla hacia el hito, casilla del hito]
var _v5_veg: ImageTexture
var _v5_veg0 = null
var _v5_veg_suelo0 = null
var ruta_v5: String = RUTA_INICIAL
var _v5_radio := 0.0
var _v5_tapa_t := 0.0
var v5_tapada := false


func _esperar_base() -> void:
	_v5_rng.seed = 51207
	await super._esperar_base()
	if not v4_listo:
		return
	_v5_oclusion()
	_v5_mascara_veg()
	print("PilotoCuevaV5: hitos ", v5_hitos)
	poner_v4(true)


func poner_v4(activo: bool) -> void:
	super.poner_v4(activo)
	var mat: ShaderMaterial = _pc_lab.get("_mat") as ShaderMaterial
	if mat != null and _v5_mascara != null:
		mat.set_shader_parameter("mascara_paso", _v5_mascara)
		mat.set_shader_parameter("recorrido", RUTA_FUERZA if activo else 0.0)
		var preset: Dictionary = RUTAS_V5.get(ruta_v5, RUTAS_V5[RUTA_INICIAL])
		for k in preset:
			mat.set_shader_parameter(k, preset[k])
		if activo:                                  # al apagar, la V4 ya devuelve los de partida
			for k in SUELO_V5:
				mat.set_shader_parameter(k, SUELO_V5[k])
	if mat != null and _v5_veg != null:
		if _v5_veg_suelo0 == null:
			_v5_veg_suelo0 = mat.get_shader_parameter("veg_suelo")
		mat.set_shader_parameter("mascara_veg", _v5_veg if activo else _v5_veg0)
		mat.set_shader_parameter("veg_suelo", VEG_FUERZA if activo else _v5_veg_suelo0)
	if _rotulo_pc != null and piloto_activo:
		_rotulo_pc.text = "PILOTO DE CUEVA %s\nCtrl+F1 piloto / base · Ctrl+F2 V5 / V3 · Ctrl+1…7 salas · Ins cámara" % ("V5" if activo else "V3")


## Intensidad del recorrido («suave» o «marcada»; ver RUTAS_V5).
func poner_ruta(nombre: String) -> void:
	ruta_v5 = nombre
	poner_v4(v4_activo)


# ---------------------------------------------------------------------------------------------------------------------
#  Antes de vestir: hitos, recorrido, masas de la galería y raíles (la V4 viste después y respeta lo reservado)
# ---------------------------------------------------------------------------------------------------------------------

func _v4_antes_de_vestir() -> void:
	var S: float = Terreno3D.casilla
	for a in _pc_reglas.get("atrezo"):
		var nd: Node3D = a[0] as Node3D
		if nd != null and is_instance_valid(nd):
			_v5_atrezo_pos.append(Vector2(nd.global_position.x, nd.global_position.z))
			if String(a[1]).contains("rail") and not String(a[1]).contains("broken"):
				_v5_railes_mapa.append(nd)

		else:
			var c: Vector2i = a[2]
			_v5_atrezo_pos.append(Vector2((float(c.x) + 0.5) * S, (float(c.y) + 0.5) * S))
	for isla in _v3_islas:
		for c in isla[1]:
			_v5_isla[c] = true
	_v5_en_hito = true
	for h in _pc_hitos():
		_v5_hito(String(h[0]), String(h[1]), String(h[2]))
	_v5_en_hito = false
	_v5_recorrido()
	# Almacenes y apartadero de la mina, lejos del paso; luego su propio camino al frente (el desgaste llega hasta ellos).
	var zonas: Array = _v5_almacenes()
	if APARTADERO:
		var ap: Vector2i = _v5_apartadero()
		if ap.x >= 0:
			zonas.append(ap)
	for c in zonas:
		if _v5_caminos.has("mina"):
			_v5_trazar("mina", _v5_caminos["mina"][0], c, _v5_caminos["mina"][1], true)
	_v5_rasterizar()
	_v4_cuenta["recorridos"] = _v5_rutas.size()
	_v5_en_hito = true
	_v5_railes()
	_v5_en_hito = false
	_v5_depositos()
	_v5_lenguas()


func _v4_temas() -> Dictionary:
	var t: Dictionary = TEMAS.duplicate(true)
	t["mina"] = {"rocas": 3, "laja": 2}         # los aperos sueltos de la V4 iban sin orden: ahora van en almacenes y junto al frente
	return t


## Sin viñetas en el recorrido ni en la galería (allí van las masas).
func _v4_vineta_ok(c: Vector2i) -> bool:
	if String(_v4_sala.get(c, "")).begins_with("galeria"):
		return false
	return _v5_dist_ruta(_v5_centro(c)) > RUTA_NUCLEO + 0.6


## Lo libre de la V4, sin el eje del recorrido (el paso queda limpio también de musgo).
func _v4_libre_en(q: Vector2) -> bool:
	return super._v4_libre_en(q) and (_v5_en_hito or _v5_dist_ruta(q) > RUTA_LIBRE * 0.8)


func _v5_centro(c: Vector2i) -> Vector2:
	return Vector2((float(c.x) + 0.5) * Terreno3D.casilla, (float(c.y) + 0.5) * Terreno3D.casilla)


func _v5_celda(q: Vector2) -> Vector2i:
	return Vector2i(int(floor(q.x / Terreno3D.casilla)), int(floor(q.y / Terreno3D.casilla)))


func _v5_casilla_libre(c: Vector2i) -> bool:
	return _pc_suelo(c) and not _pc_agua(c) and not _v2_ocupadas.has(c) and not _v3_piezas.has(c) and not _v4_atrezo.has(c)


# ---------------------------------------------------------------------------------------------------------------------
#  5 · Huella completa: el decorado se excluye mirando toda su planta, no solo la casilla del punto
# ---------------------------------------------------------------------------------------------------------------------

func _v5_huella_libre(q: Vector2, r: float) -> bool:
	if not _v5_en_hito:
		if _v5_dist_ruta(q) < RUTA_LIBRE + r * 0.5:
			return false
		for v in _v5_reservas:
			if Vector2(v.x, v.y).distance_to(q) < float(v.z) + r:
				return false
	for k in 9:
		var p: Vector2 = q if k == 0 else q + Vector2.from_angle(TAU * float(k) / 8.0) * r
		var c := _v5_celda(p)
		if _letra(c) == "#":
			continue                              # contra la pared, sí (el zócalo se mete en ella)
		if not _pc_suelo(c) or _pc_agua(c) or _v2_ocupadas.has(c) or _v3_piezas.has(c):
			return false
	for a in _v5_atrezo_pos:
		if (a as Vector2).distance_to(q) < r + 0.55:
			return false
	return true


func _v4_poner(ruta: String, q: Vector2, esc: float, hunde: float = 0.0, incl: float = 0.0, tinte = null) -> void:
	var caja: AABB = _v4_caja(ruta)
	var r: float = maxf(caja.size.x, caja.size.z) * 0.5 * esc * 0.8
	_v5_ok = _v5_huella_libre(q, r)
	if not _v5_ok:
		_v4_cuenta["fuera_por_huella"] = int(_v4_cuenta.get("fuera_por_huella", 0)) + 1
		return
	super._v4_poner(ruta, q, esc, hunde, incl, tinte)


func _v4_atrezo_real(id: String, q: Vector2, esc: float) -> void:
	if not _v5_huella_libre(q, 0.15 * esc):
		_v4_cuenta["fuera_por_huella"] = int(_v4_cuenta.get("fuera_por_huella", 0)) + 1
		return
	super._v4_atrezo_real(id, q, esc)


## Una pieza con giro y altura dados (hitos, raíles, almacenes). Sin comprobar nada: quien llama ya ha mirado el sitio.
func _v5_pieza(ruta: String, q: Vector2, giro: float, esc: float, hunde: float = 0.0, tinte = null, sobre: float = 0.0) -> void:
	_v5_pieza_b(ruta, Basis(Vector3.UP, giro).scaled(Vector3.ONE * esc), Vector3(q.x, Terreno3D.alto_suelo - hunde + sobre, q.y), tinte)


func _v5_pieza_b(ruta: String, b: Basis, origen: Vector3, tinte = null) -> void:
	if not _v4_lotes.has(ruta):
		_v4_lotes[ruta] = [[], tinte]
	(_v4_lotes[ruta][0] as Array).append(Transform3D(b, origen))
	var tipo: String = ruta.get_file().get_basename()
	_v4_cuenta[tipo] = int(_v4_cuenta.get(tipo, 0)) + 1


## Pieza de verdad (emisión: velas, farol, cristales, plantas luminosas) con giro y altura.
func _v5_atrezo(id: String, q: Vector2, giro_g: float, esc: float, dy: float = 0.0) -> void:
	var props: Node3D = get("_props") as Node3D
	var c := _v5_celda(q)
	var centro := _v5_centro(c)
	var t := PackedStringArray(["atrezo", id, str(c.x), str(c.y), "giro=%.1f" % giro_g, "dx=%.3f" % (q.x - centro.x),
		"dz=%.3f" % (q.y - centro.y), "dy=%.3f" % dy, "escala=%.2f" % esc, "sombra=no"])
	var antes: int = props.get_child_count()
	call("_atrezo_del_mapa", t)
	if props.get_child_count() > antes:
		props.get_child(props.get_child_count() - 1).reparent(_v4)
		_v4_cuenta[id] = int(_v4_cuenta.get(id, 0)) + 1
	else:
		push_warning("PilotoCuevaV5: no se puso «%s»" % id)


func _v5_luz(q: Vector2, alto: float, color: Color, energia: float, alcance: float) -> void:
	var l := OmniLight3D.new()
	l.name = "LuzHito"
	l.light_color = color
	l.light_energy = energia
	l.omni_range = alcance
	l.omni_attenuation = 1.2
	l.shadow_enabled = false
	_v4.add_child(l)
	l.global_position = Vector3(q.x, Terreno3D.alto_suelo + alto, q.y)


# ---------------------------------------------------------------------------------------------------------------------
#  3 · Hitos: uno por sala, contra una pared del norte (la que mira a la cámara), cerca del centro de la sala
# ---------------------------------------------------------------------------------------------------------------------

## Dirección de la pared principal (sin contar los afloramientos) desde la casilla `c`.
func _v5_hacia_muro(c: Vector2i) -> Vector2:
	var v := Vector2.ZERO
	for d in _v4_vecinas8():
		var q: Vector2i = c + d
		if _en_mapa(q) and _letra(q) == "#" and not _v5_isla.has(q):
			v += Vector2(d).normalized()
	return v.normalized() if v != Vector2.ZERO else Vector2.ZERO


func _v5_elegir_hito(sala: String) -> Vector2i:
	var medio := Vector2.ZERO
	var n := 0
	for c in _v4_sala:
		if String(_v4_sala[c]) == sala:
			medio += Vector2(c)
			n += 1
	if n == 0:
		return Vector2i(-1, -1)
	medio /= float(n)
	var foco := Vector2i(-99, -99)
	for f in _pc_focos():
		if String(f[0]) == sala:
			foco = f[1]
	for umbral in [-0.7, -0.3]:
		var mejor := Vector2i(-1, -1)
		var mejor_p := 1e9
		for c in _v4_sala:
			if String(_v4_sala[c]) != sala or _v4_pared(c) != 1 or not _v5_casilla_libre(c):
				continue
			var h := _v5_hacia_muro(c)
			if h.y > umbral:
				continue
			var hueco := 0
			for k in [Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(1, 2), Vector2i(-1, 2)]:
				if _v5_casilla_libre(c + k):
					hueco += 1
			if hueco < 6 or not _v5_casilla_libre(c + Vector2i(0, 1)) or not _v5_casilla_libre(c + Vector2i(0, 2)):
				continue
			var p: float = Vector2(c).distance_to(medio) - float(hueco) * 0.6
			if Vector2(c).distance_to(Vector2(foco)) < 2.5:
				p += 6.0
			for k in [Vector2i(1, 0), Vector2i(-1, 0)]:
				if _v4_pared(c + k) != 1 or _v5_hacia_muro(c + k).y > -0.5:
					p += 2.5
			if p < mejor_p:
				mejor_p = p
				mejor = c
		if mejor.x >= 0:
			return mejor
	return Vector2i(-1, -1)


func _v5_hito(sala: String, tipo: String, variante: String = "") -> void:
	var c := Vector2i(-1, -1)
	var hacia := Vector2(0.0, -1.0)
	if tipo == "frente":
		var fin: Array = _v5_fin_de_via(sala)
		if not fin.is_empty():
			c = fin[0]
			hacia = fin[1]
	if c.x < 0:
		c = _v5_elegir_hito(sala)
	if c.x < 0:
		print("PilotoCuevaV5: sin sitio para el hito de ", sala)
		return
	var S: float = Terreno3D.casilla
	var fr := -hacia                      # hacia la sala
	var lado := Vector2(-fr.y, fr.x)
	var giro0: float = atan2(fr.x, fr.y)  # gira las piezas que miran a +Z para que miren a la sala
	var w: Vector2 = _v5_centro(c) + hacia * S * 0.5      # el pie de la pared
	var R := _v5_rng
	match tipo:
		"raiz":
			_v5_hito_raiz(w, fr, lado, giro0, variante)
			for _i in 34:
				var p := w + fr * absf(R.randfn(1.3, 0.7)) + lado * R.randfn(0.0, 1.5)
				_v4_musgo.append(_v3_xf_musgo(Vector3(p.x, Terreno3D.alto_suelo, p.y), 1.2))
			for _i in 7:
				_v5_atrezo("lost_glowingplant_c", w + fr * R.randf_range(0.8, 2.0) + lado * R.randf_range(-2.0, 2.0), R.randf() * 360.0, R.randf_range(1.3, 2.0))
			for _i in 2:
				_v5_pieza(LC5 + "lost_largegroundplant.tscn", w + fr * R.randf_range(1.0, 1.8) + lado * R.randf_range(-2.0, 2.0), R.randf() * TAU, R.randf_range(0.9, 1.3), 0.0, MASA_TINTE)
			for _i in 3:
				_v5_pieza(LC5 + "lost_violetflowercluster.tscn", w + fr * R.randf_range(1.0, 2.0) + lado * R.randf_range(-2.2, 2.2), R.randf() * TAU, R.randf_range(1.0, 1.6))
			_v5_luz(w + fr * 1.4, 1.1, Color(0.55, 0.95, 0.78), 1.3, 4.6)
		"frente":
			# Frente de extracción: la boca de una galería de mina (con su entibado) contra la pared, escombro y aperos alrededor, un farol.
			_v5_pieza(LC5 + "lost_minearch.tscn", w + fr * 0.2, giro0, 1.0, 0.0)
			for _i in 10:
				var s2: float = -1.0 if R.randf() < 0.5 else 1.0
				var p := w + fr * R.randf_range(0.6, 1.6) + lado * s2 * R.randf_range(1.0, 2.1)
				_v4_roca(ZOCALO_MEDIAS, p, R.randf_range(0.45, 0.9), 0.04, 12.0)
			_v5_pieza(LC5 + "lost_blastingmachine.tscn", w + fr * 1.1 + lado * 2.0, giro0 + R.randf_range(-0.4, 0.4), 1.2)
			_v5_pieza(LC5 + "lost_dynamite_a.tscn", w + fr * 1.5 + lado * 2.3, R.randf() * TAU, 1.0)
			_v5_pieza(LC5 + "lost_box_a.tscn", w + fr * 0.75 - lado * 2.0, giro0 + 0.1, 1.0)
			_v5_atrezo("lost_lantern", w + fr * 0.75 - lado * 2.0, 20.0, 1.2, _v4_caja(LC5 + "lost_box_a.tscn").size.y)
			# Herramientas tumbadas, con la cabeza hacia el frente.
			_v5_herramienta(LC5 + "lost_pickaxe.tscn", w + fr * 2.3 - lado * 1.2, w + fr * 0.6, 1.2)
			_v5_herramienta(LC5 + "lost_shovel.tscn", w + fr * 2.5 - lado * 1.9, w + fr * 0.6 - lado * 0.6, 1.0)
			_v5_luz(w + fr * 1.3, 1.6, Color(1.0, 0.68, 0.38), 1.8, 5.0)
			_v5_frente = {"pos": w + fr * 0.4, "celda": c, "en_via": not _v5_railes_mapa.is_empty()}
		"altar":
			# Altar: un tótem contra la pared, dos piedras talladas a los lados, un peldaño delante con velas.
			_v5_pieza(LC5 + "lost_totem_a.tscn", w + fr * 0.4, giro0, 1.0, 0.0)
			for s3 in [-1.0, 1.0]:
				_v5_pieza(LC5 + "lost_totemstone_b.tscn", w + fr * 0.45 + lado * s3 * 1.55, giro0 + s3 * 0.15, 0.8, 0.0)
			var peldano := LC5 + "lost_stair_d.tscn"
			_v5_pieza(peldano, w + fr * 1.35, giro0, 0.45, 0.05, ROCA_TINTE)
			var alto_p: float = _v4_caja(peldano).size.y * 0.45 - 0.05
			for k in 5:
				_v5_atrezo("lost_candle_b" if k % 2 == 0 else "lost_candle_e", w + fr * R.randf_range(1.15, 1.6) + lado * (float(k) - 2.0) * 0.32, R.randf() * 360.0, R.randf_range(1.0, 1.4), alto_p)
			for k in 3:
				_v5_atrezo("lost_candle_b", w + fr * R.randf_range(2.0, 2.4) + lado * R.randf_range(-1.4, 1.4), R.randf() * 360.0, R.randf_range(1.0, 1.3))
			for _i in 4:
				_v5_pieza(LC5 + "lost_violetflowercluster.tscn", w + fr * R.randf_range(0.6, 1.8) + lado * (R.randf_range(1.0, 2.2) * (-1.0 if R.randf() < 0.5 else 1.0)), R.randf() * TAU, R.randf_range(1.0, 1.5))
			for _i in 10:
				var p := w + fr * absf(R.randfn(0.8, 0.5)) + lado * R.randfn(0.0, 1.6)
				_v4_musgo.append(_v3_xf_musgo(Vector3(p.x, Terreno3D.alto_suelo, p.y), 1.0))
			_v5_luz(w + fr * 1.5, 1.3, Color(1.0, 0.72, 0.42), 1.5, 4.5)
		"cristales":
			# Formación de cristal: una roca de la pared, dos cristales grandes y varios medianos y pequeños alrededor.
			_v5_pieza(LC5 + "lost_stonearray_c.tscn", w + fr * 0.4, R.randf() * TAU, 0.5, 0.2, ROCA_TINTE)
			for k in 2:
				_v5_atrezo("lost_crystal_blue_a", w + fr * R.randf_range(0.7, 1.0) + lado * (float(k) - 0.5) * 0.9, R.randf() * 360.0, R.randf_range(1.6, 2.0))
			for k in 3:
				_v5_atrezo("lost_crystal_blue_b" if k != 1 else "lost_crystal_blue_c", w + fr * R.randf_range(1.2, 1.6) + lado * (float(k) - 1.0) * 1.2, R.randf() * 360.0, R.randf_range(1.2, 1.5))
			for _i in 5:
				var p := w + fr * R.randf_range(0.8, 2.2) + lado * R.randf_range(-2.0, 2.0)
				_v5_atrezo(_al_azar(CRISTALITOS), p, R.randf() * 360.0, R.randf_range(1.0, 1.4))
			for _i in 10:
				var p := w + fr * absf(R.randfn(1.0, 0.5)) + lado * R.randfn(0.0, 1.4)
				_v4_musgo.append(_v3_xf_musgo(Vector3(p.x, Terreno3D.alto_suelo, p.y), 1.0))
			_v5_luz(w + fr * 1.3, 1.2, Color(0.45, 0.78, 1.0), 1.6, 5.0)
	var centro: Vector2 = w + fr * 1.0
	_v5_reservas.append(Vector3(centro.x, centro.y, HITO_RESERVA))
	var obj: Vector2i = c + Vector2i(roundi(fr.x) * 2, roundi(fr.y) * 2)
	if not _pc_suelo(obj):
		obj = c + Vector2i(roundi(fr.x), roundi(fr.y))
	v5_hitos.append({"sala": sala, "tipo": tipo, "celda": c, "objetivo": obj, "pos": centro})


## El frente de la mina va donde acaba la vía del mapa contra una pared: [casilla de suelo del final, dirección de la pared].
func _v5_fin_de_via(sala: String) -> Array:
	var S: float = Terreno3D.casilla
	var mejor: Array = []
	var mejor_d := 1e9
	for nd in _v5_railes_mapa:
		var n3: Node3D = nd as Node3D
		var eje3: Vector3 = n3.global_transform.basis.x
		var eje := Vector2(eje3.x, eje3.z)
		var medio := Vector2(n3.global_position.x, n3.global_position.z)
		var mitad: float = eje.length() * _v4_caja(LC5 + "lost_straightrail_b.tscn").size.x * 0.5
		eje = eje.normalized()
		for sg in [-1.0, 1.0]:
			var fin: Vector2 = medio + eje * sg * mitad
			var c := _v5_celda(fin)
			if String(_v4_sala.get(c, "")) != sala:
				continue
			# ¿hay pared justo después, siguiendo la vía?
			for paso in [0.5, 1.0, 1.5, 2.0]:
				var q: Vector2 = fin + eje * sg * float(paso) * S
				var cq := _v5_celda(q)
				if _letra(cq) == "#":
					var d4 := Vector2(signf(eje.x * sg) if absf(eje.x) > absf(eje.y) else 0.0, signf(eje.y * sg) if absf(eje.y) >= absf(eje.x) else 0.0)
					var cf: Vector2i = cq - Vector2i(roundi(d4.x), roundi(d4.y))
					var pd: float = float(paso) + (0.0 if d4.y < 0.0 else 3.0)    # mejor una pared del norte (mira a la cámara)
					if _pc_suelo(cf) and pd < mejor_d:
						mejor_d = pd
						mejor = [cf, d4]
					break
	return mejor


## Una herramienta tumbada en `q` con la cabeza (su +Y) hacia `apunta`.
func _v5_herramienta(ruta: String, q: Vector2, apunta: Vector2, esc: float) -> void:
	var d: Vector2 = (apunta - q).normalized()
	var b := Basis(Vector3.UP, atan2(d.x, d.y)) * Basis(Vector3.RIGHT, PI * 0.5)
	var grueso: float = _v4_caja(ruta).size.z * esc
	_v5_pieza_b(ruta, b.scaled(Vector3.ONE * esc), Vector3(q.x, Terreno3D.alto_suelo + grueso * 0.5, q.y))


# ---------------------------------------------------------------------------------------------------------------------
#  1 · Recorrido: de cada acceso de la sala a su hito, por el camino más cómodo (lejos de las paredes y de las piezas)
# ---------------------------------------------------------------------------------------------------------------------

func _v5_recorrido() -> void:
	var S: float = Terreno3D.casilla
	for sala in _pc_recorrido():
		var objetivo := Vector2i(-1, -1)
		for h in v5_hitos:
			if String(h["sala"]) == sala:
				objetivo = h["objetivo"]
		if objetivo.x < 0 or not _pc_suelo(objetivo):
			continue
		# Accesos: cada tramo de frontera con otra sala (componentes conexas), por su casilla más central.
		var frontera: Dictionary = {}     # sala vecina -> {casilla: true}
		for c in _v4_sala:
			if String(_v4_sala[c]) != sala:
				continue
			for d in _v4_vecinas4():
				var q: Vector2i = c + d
				if _v4_sala.has(q) and String(_v4_sala[q]) != sala:
					var otra: String = String(_v4_sala[q])
					if not frontera.has(otra):
						frontera[otra] = {}
					frontera[otra][c] = true
		var caminos := _v5_dijkstra(sala, objetivo)
		_v5_caminos[sala] = [caminos, objetivo]
		for otra in frontera:
			for comp in _v5_componentes(frontera[otra]):
				var medio := Vector2.ZERO
				for c in comp:
					medio += Vector2(c)
				medio /= float(comp.size())
				var acceso: Vector2i = comp[0]
				for c in comp:
					if Vector2(c).distance_to(medio) < Vector2(acceso).distance_to(medio):
						acceso = c
				_v5_trazar(sala, caminos, acceso, objetivo, _pc_recorrido().has(otra))
		# Mecanismos de verdad (piezas del nivel): un ramal desde la casilla libre más cercana a cada grupo de piezas.
		var piezas: Dictionary = {}
		for c in _v3_piezas:
			if String(_v4_sala.get(c, "")) == sala:
				piezas[c] = true
		for comp in _v5_componentes(piezas):
			var medio2 := Vector2.ZERO
			for c in comp:
				medio2 += Vector2(c)
			medio2 /= float(comp.size())
			var mejor := Vector2i(-1, -1)
			for c in comp:
				for d in _v4_vecinas8():
					var q: Vector2i = c + d
					if (caminos.has(q) or q == objetivo) and not piezas.has(q):
						if mejor.x < 0 or Vector2(q).distance_to(medio2) < Vector2(mejor).distance_to(medio2):
							mejor = q
			if mejor.x >= 0:
				_v5_trazar(sala, caminos, mejor, objetivo, true)
				_v4_cuenta["ramales_mecanismo"] = int(_v4_cuenta.get("ramales_mecanismo", 0)) + 1


## Añade el camino de `desde` al objetivo (por `caminos`). `cont` = false: se funde al empezar (acceso a una sala sin recorrido).
func _v5_trazar(sala: String, caminos: Dictionary, desde: Vector2i, objetivo: Vector2i, cont: bool) -> void:
	if not caminos.has(desde):
		return
	var celdas: Array = []
	var k: Vector2i = desde
	while k != objetivo:
		celdas.append(k)
		k = caminos[k]
	celdas.append(objetivo)
	if celdas.size() < 3:
		return
	var pts := PackedVector2Array()
	for c in celdas:
		pts.append(_v5_centro(c))
	pts = _v5_chaikin(_v5_chaikin(pts))
	var pesos := PackedFloat32Array()
	var acum := 0.0
	for i in pts.size():
		if i > 0:
			acum += pts[i].distance_to(pts[i - 1])
		pesos.append(1.0 if cont else clampf(acum / RUTA_FUNDIDO, 0.0, 1.0))
	_v5_rutas.append([sala, pts, pesos])


## Camino más cómodo de cada casilla de la sala al objetivo (siguiente casilla hacia él).
func _v5_dijkstra(sala: String, objetivo: Vector2i) -> Dictionary:
	var dist: Dictionary = {objetivo: 0.0}
	var sig: Dictionary = {}
	var abiertas: Array = [objetivo]
	var cerradas: Dictionary = {}
	while not abiertas.is_empty():
		var mi := 0
		for i in abiertas.size():
			if float(dist[abiertas[i]]) < float(dist[abiertas[mi]]):
				mi = i
		var c: Vector2i = abiertas[mi]
		abiertas.remove_at(mi)
		if cerradas.has(c):
			continue
		cerradas[c] = true
		for d in _v4_vecinas8():
			var q: Vector2i = c + d
			if cerradas.has(q) or not _v4_sala.has(q) or String(_v4_sala[q]) != sala:
				continue
			if d.x != 0 and d.y != 0 and (not _pc_suelo(c + Vector2i(d.x, 0)) or not _pc_suelo(c + Vector2i(0, d.y))):
				continue
			var coste: float = (1.414 if d.x != 0 and d.y != 0 else 1.0) * (1.0 + 3.0 / float(maxi(_v4_pared(q), 1)))
			if _pc_agua(q) or _v2_ocupadas.has(q) or _v3_piezas.has(q):
				coste += 40.0
			elif _v4_atrezo.has(q):
				coste += 4.0
			var nd: float = float(dist[c]) + coste
			if not dist.has(q) or nd < float(dist[q]):
				dist[q] = nd
				sig[q] = c
				abiertas.append(q)
	return sig


func _v5_componentes(celdas: Dictionary) -> Array:
	var vistas: Dictionary = {}
	var res: Array = []
	for c0 in celdas:
		if vistas.has(c0):
			continue
		var comp: Array = [c0]
		vistas[c0] = true
		var i := 0
		while i < comp.size():
			var c: Vector2i = comp[i]
			i += 1
			for d in _v4_vecinas8():
				if celdas.has(c + d) and not vistas.has(c + d):
					vistas[c + d] = true
					comp.append(c + d)
		res.append(comp)
	return res


func _v5_chaikin(p: PackedVector2Array) -> PackedVector2Array:
	if p.size() < 3:
		return p
	var r := PackedVector2Array([p[0]])
	for i in p.size() - 1:
		r.append(p[i].lerp(p[i + 1], 0.25))
		r.append(p[i].lerp(p[i + 1], 0.75))
	r.append(p[p.size() - 1])
	return r


## Máscara del suelo: R = centro de la banda, G = depósitos a los lados. Y la distancia al eje, para dejar el paso limpio.
func _v5_rasterizar() -> void:
	var mat: ShaderMaterial = _pc_lab.get("_mat") as ShaderMaterial
	if mat == null:
		return
	_v5_rect = mat.get_shader_parameter("mascara_rect")
	_v5_w = int(ceil(_v5_rect.z * RUTA_PX_POR_U))
	_v5_h = int(ceil(_v5_rect.w * RUTA_PX_POR_U))
	_v5_dist.resize(_v5_w * _v5_h)
	_v5_dist.fill(1e9)
	var efec := PackedFloat32Array()
	efec.resize(_v5_w * _v5_h)
	efec.fill(1e9)
	var px: float = _v5_rect.z / float(_v5_w)
	var pz: float = _v5_rect.w / float(_v5_h)
	var alcance: float = RUTA_DEPOSITO + RUTA_FUNDIDO + 0.5
	for ru in _v5_rutas:
		var pts: PackedVector2Array = ru[1]
		var pesos: PackedFloat32Array = ru[2]
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var i0: int = clampi(int((minf(a.x, b.x) - alcance - _v5_rect.x) / px), 0, _v5_w - 1)
			var i1: int = clampi(int((maxf(a.x, b.x) + alcance - _v5_rect.x) / px), 0, _v5_w - 1)
			var j0: int = clampi(int((minf(a.y, b.y) - alcance - _v5_rect.y) / pz), 0, _v5_h - 1)
			var j1: int = clampi(int((maxf(a.y, b.y) + alcance - _v5_rect.y) / pz), 0, _v5_h - 1)
			var ab: Vector2 = b - a
			var l2: float = maxf(ab.length_squared(), 1e-6)
			for j in range(j0, j1 + 1):
				for ii in range(i0, i1 + 1):
					var p := Vector2(_v5_rect.x + (float(ii) + 0.5) * px, _v5_rect.y + (float(j) + 0.5) * pz)
					var t: float = clampf((p - a).dot(ab) / l2, 0.0, 1.0)
					var d: float = p.distance_to(a + ab * t)
					var wgt: float = lerpf(pesos[i], pesos[i + 1], t)
					var de: float = d + (1.0 - wgt) * (RUTA_DEPOSITO + 0.5)     # al fundirse, la banda se estrecha hasta desaparecer
					var k: int = j * _v5_w + ii
					if d < _v5_dist[k]:
						_v5_dist[k] = d
					if de < efec[k]:
						efec[k] = de
	var img := Image.create(_v5_w, _v5_h, false, Image.FORMAT_RGBA8)
	for j in _v5_h:
		for ii in _v5_w:
			var de2: float = efec[j * _v5_w + ii]
			if de2 > RUTA_DEPOSITO + 0.2:
				continue
			var nr: float = 1.0 - smoothstep(RUTA_NUCLEO * 0.5, RUTA_NUCLEO, de2)
			var ng: float = smoothstep(RUTA_NUCLEO * 0.75, RUTA_NUCLEO * 1.1, de2) * (1.0 - smoothstep(RUTA_DEPOSITO * 0.65, RUTA_DEPOSITO, de2))
			img.set_pixel(ii, j, Color(nr, ng, 0.0, 1.0))
	_v5_mascara = ImageTexture.create_from_image(img)


func _v5_dist_ruta(q: Vector2) -> float:
	if _v5_dist.is_empty():
		return 1e9
	var ii: int = int((q.x - _v5_rect.x) / _v5_rect.z * float(_v5_w))
	var j: int = int((q.y - _v5_rect.y) / _v5_rect.w * float(_v5_h))
	if ii < 0 or j < 0 or ii >= _v5_w or j >= _v5_h:
		return 1e9
	return _v5_dist[j * _v5_w + ii]


## Piedras sueltas y musgo a los lados del paso (los depósitos), más donde el paso se arrima a la pared.
func _v5_depositos() -> void:
	for ru in _v5_rutas:
		var pts: PackedVector2Array = ru[1]
		var pesos: PackedFloat32Array = ru[2]
		var acum := 0.0
		var siguiente := 0.0
		for i in range(1, pts.size()):
			var a: Vector2 = pts[i - 1]
			var b: Vector2 = pts[i]
			var tramo: float = a.distance_to(b)
			var dir: Vector2 = (b - a).normalized()
			var lado := Vector2(-dir.y, dir.x)
			while siguiente <= acum + tramo:
				var p: Vector2 = a + dir * (siguiente - acum)
				var wgt: float = lerpf(pesos[i - 1], pesos[i], clampf((siguiente - acum) / maxf(tramo, 1e-4), 0.0, 1.0))
				for s in [-1.0, 1.0]:
					if _v5_rng.randf() > RUTA_PIEDRAS * wgt:
						continue
					var q: Vector2 = p + lado * s * _v5_rng.randf_range(RUTA_NUCLEO * 1.05, RUTA_DEPOSITO * 0.85)
					_v4_roca(ZOCALO_MEDIAS, q, _v5_rng.randf_range(0.3, 0.55), 0.03, 14.0)
				siguiente += 0.8
			acum += tramo


# ---------------------------------------------------------------------------------------------------------------------
#  6 · Mina: raíles seguidos desde el frente por el recorrido, almacenes de cajas y barriles en los rincones
# ---------------------------------------------------------------------------------------------------------------------

func _v5_railes() -> void:
	if _v5_frente.is_empty() or bool(_v5_frente.get("en_via", false)):
		return                                    # la vía del mapa ya llega al frente
	# El recorrido más largo de la mina, empezando en el frente.
	var mejor: PackedVector2Array
	for ru in _v5_rutas:
		if String(ru[0]) == "mina" and (ru[1] as PackedVector2Array).size() > mejor.size():
			mejor = ru[1]
	if mejor.size() < 2:
		return
	var pts := PackedVector2Array([_v5_frente["pos"]])
	for i in range(mejor.size() - 1, -1, -1):     # los recorridos van del acceso al objetivo: se invierten
		pts.append(mejor[i])
	var largo := 0.0
	var acum: Array = [0.0]
	for i in range(1, pts.size()):
		largo += pts[i].distance_to(pts[i - 1])
		acum.append(largo)
	var puestos := 0
	var s := 0.0
	while s + RAIL_PASO <= largo and puestos < RAILES_MAX:
		var a := _v5_en(pts, acum, s)
		var b := _v5_en(pts, acum, s + RAIL_PASO)
		var m: Vector2 = (a + b) * 0.5
		var libre := true
		for p in [a, m, b]:
			var c := _v5_celda(p)
			if _letra(c) != "#" and (not _pc_suelo(c) or _pc_agua(c) or _v2_ocupadas.has(c) or _v3_piezas.has(c)):
				libre = false
		if not libre:
			break
		var d: Vector2 = (b - a).normalized()
		_v5_pieza(RAIL, m, atan2(-d.y, d.x), 1.0)
		if puestos == 1:
			_v5_pieza(LC5 + "lost_trolley_d.tscn", m, atan2(-d.y, d.x), 1.0, 0.0, null, 0.1)
		elif puestos == 3:
			var lado := Vector2(-d.y, d.x)
			_v5_pieza(LC5 + "lost_woodenplank.tscn", m + lado * 1.1, atan2(-d.y, d.x) + 0.12, 0.8)
		puestos += 1
		s += RAIL_PASO
	_v4_cuenta["railes"] = puestos


func _v5_en(pts: PackedVector2Array, acum: Array, s: float) -> Vector2:
	for i in range(1, pts.size()):
		if float(acum[i]) >= s:
			var t: float = (s - float(acum[i - 1])) / maxf(float(acum[i]) - float(acum[i - 1]), 1e-4)
			return pts[i - 1].lerp(pts[i], t)
	return pts[pts.size() - 1]


func _v4_mina() -> void:
	pass                                          # la V5 pone los almacenes antes de vestir (_v5_almacenes)


func _v5_almacenes() -> Array:
	var cand: Array = []
	for c in _v4_dpared:
		if int(_v4_dpared[c]) != 1 or String(_v4_sala.get(c, "")) != "mina" or not _v5_casilla_libre(c):
			continue
		var muros := 0
		for d in _v4_vecinas8():
			if _en_mapa(c + d) and _letra(c + d) == "#":
				muros += 1
		var q := _v5_centro(c)
		if muros < 4 or _v5_dist_ruta(q) < RUTA_DEPOSITO + 0.5:
			continue
		var cerca := false
		for v in _v5_reservas:
			if Vector2(v.x, v.y).distance_to(q) < float(v.z) + 1.5:
				cerca = true
		if not cerca:
			cand.append([float(muros) + _v5_rng.randf(), c])
	cand.sort_custom(func(x, y): return float(x[0]) > float(y[0]))
	var puestos: Array = []
	for e in cand:
		if puestos.size() >= ALMACENES:
			break
		var c: Vector2i = e[1]
		var lejos := true
		for o in puestos:
			if Vector2(c).distance_to(Vector2(o)) < 6.0:
				lejos = false
		if lejos:
			puestos.append(c)
			_v5_almacen(c)
	_v4_cuenta["almacenes"] = puestos.size()
	return puestos


## Un almacén en el rincón `c`: fila de cajas contra la pared (una encima), barriles delante, caja de herramientas al lado.
func _v5_almacen(c: Vector2i) -> void:
	var S: float = Terreno3D.casilla
	var hacia: Vector2 = _v4_hacia_pared(c)
	var lado := Vector2(-hacia.y, hacia.x)
	var base: Vector2 = _v5_centro(c) + hacia * S * 0.28
	var g: float = atan2(-lado.y, lado.x)
	var R := _v5_rng
	var cajas: Array = [LC5 + "lost_box_a.tscn", LC5 + "lost_box_b.tscn", LC5 + "lost_box_c.tscn"]
	for k in 3:
		_v5_pieza(String(cajas[k]), base + lado * (float(k) - 1.0) * 0.56, g + R.randf_range(-0.08, 0.08), 1.0)
	_v5_pieza(LC5 + "lost_box_c.tscn", base + lado * 0.28, g + R.randf_range(-0.2, 0.2), 1.0, 0.0, null, _v4_caja(LC5 + "lost_box_b.tscn").size.y)
	var barriles: Array = [LC5 + "lost_barrel.tscn", LC5 + "lost_barrel_a.tscn", LC5 + "lost_barrel_b.tscn"]
	for k in 3:
		_v5_pieza(String(barriles[k]), base - hacia * 0.62 + lado * (float(k) - 1.2) * 0.5, R.randf() * TAU, 1.0)
	_v5_pieza(LC5 + "lost_brokenbox_a.tscn", base - hacia * 0.5 + lado * 1.15, R.randf() * TAU, 1.0)
	_v5_pieza(LC5 + "lost_toolbox.tscn", base - hacia * 1.05 + lado * 0.6, g + R.randf_range(-0.3, 0.3), 1.0)
	var centro: Vector2 = base - hacia * 0.5
	_v5_reservas.append(Vector3(centro.x, centro.y, 1.4))


# ---------------------------------------------------------------------------------------------------------------------
#  2 · Masas de la galería: lenguas de musgo, raíces y rocas que nacen de la pared y van hacia los afloramientos
# ---------------------------------------------------------------------------------------------------------------------

func _v5_lenguas() -> void:
	var S: float = Terreno3D.casilla
	var arranques: Array = []
	# Hacia cada afloramiento de la galería: una desde la pared principal más cercana y otra, más corta, desde el afloramiento.
	for isla in _v3_islas:
		if String(isla[0]) != "galeria":
			continue
		var celdas: Array = isla[1]
		var medio := Vector2.ZERO
		for c in celdas:
			medio += _v5_centro(c)
		medio /= float(celdas.size())
		var mejor := Vector2i(-1, -1)
		for c in _v4_dpared:
			if int(_v4_dpared[c]) != 1 or not String(_v4_sala.get(c, "")).begins_with("galeria") or _v5_hacia_muro(c) == Vector2.ZERO:
				continue
			if mejor.x < 0 or _v5_centro(c).distance_to(medio) < _v5_centro(mejor).distance_to(medio):
				mejor = c
		if mejor.x < 0:
			continue
		var a: Vector2 = _v5_centro(mejor) + _v5_hacia_muro(mejor) * S * 0.4
		var cb: Vector2i = celdas[0]
		for c in celdas:
			if _v5_centro(c).distance_to(a) < _v5_centro(cb).distance_to(a):
				cb = c
		var b: Vector2 = _v5_centro(cb) + (a - _v5_centro(cb)).normalized() * S * 0.55
		var largo: float = a.distance_to(b)
		if largo > 9.0 * S or largo < 0.5 * S:
			continue
		_v5_lengua(a, (b - a).normalized(), largo * 0.62, 1.0)
		_v5_lengua(b, (a - b).normalized(), largo * 0.32, 0.7)
		arranques.append(mejor)
	# Desde la pared hacia dentro, repartidas.
	var cand: Array = []
	for c in _v4_dpared:
		if int(_v4_dpared[c]) == 1 and String(_v4_sala.get(c, "")).begins_with("galeria") and _v5_hacia_muro(c) != Vector2.ZERO and _v5_casilla_libre(c):
			cand.append(c)
	for i in range(cand.size() - 1, 0, -1):
		var j := _v5_rng.randi_range(0, i)
		var tmp = cand[i]
		cand[i] = cand[j]
		cand[j] = tmp
	var por_sala: Dictionary = {}
	for c in cand:
		var sala: String = String(_v4_sala[c])
		if int(por_sala.get(sala, 0)) >= LENGUAS_POR_SALA:
			continue
		var lejos := true
		for o in arranques:
			if Vector2(c).distance_to(Vector2(o)) < LENGUA_SEPARACION:
				lejos = false
		if not lejos or _v5_dist_ruta(_v5_centro(c)) < RUTA_NUCLEO + 0.5:
			continue
		var hacia: Vector2 = _v5_hacia_muro(c)
		var a2: Vector2 = _v5_centro(c) + hacia * S * 0.4
		_v5_lengua(a2, (-hacia).rotated(_v5_rng.randf_range(-0.35, 0.35)), _v5_rng.randf_range(LENGUA_LARGO.x, LENGUA_LARGO.y) * S, _v5_rng.randf_range(0.8, 1.1))
		arranques.append(c)
		por_sala[sala] = int(por_sala.get(sala, 0)) + 1
	_v4_cuenta["lenguas"] = arranques.size()


## Una masa alargada desde `a` en la dirección `dir`: ancha y con rocas grandes al arrancar, más fina y menuda al final; con huecos.
func _v5_lengua(a: Vector2, dir: Vector2, largo: float, ancho0: float) -> void:
	var lado := Vector2(-dir.y, dir.x)
	var ruido := FastNoiseLite.new()
	ruido.seed = _v5_rng.randi()
	ruido.frequency = 0.6
	var paso := 0.3
	var n: int = maxi(int(largo / paso), 1)
	var R := _v5_rng
	for i in n + 1:
		var t: float = float(i) / float(n)
		var p: Vector2 = a + dir * (t * largo) + lado * ruido.get_noise_1d(float(i) * 0.3 + 50.0) * 0.5
		var w: float = lerpf(ancho0, 0.3, t)
		if ruido.get_noise_1d(float(i)) < -0.3 and t > 0.15:
			continue                                   # hueco
		if _v5_dist_ruta(p) < RUTA_NUCLEO:
			continue                                   # donde cruza el paso, se corta
		for _k in (2 if t < 0.6 else 1):
			var pm: Vector2 = p + lado * R.randfn(0.0, w * 0.5)
			if _v5_huella_libre(pm, 0.1):
				_v4_musgo.append(_v3_xf_musgo(Vector3(pm.x, Terreno3D.alto_suelo, pm.y), 1.25 - t * 0.5))
		if R.randf() < 0.3:
			var pr: Vector2 = p + lado * R.randf_range(-w, w)
			if t < 0.3:
				_v4_roca(ZOCALO_GRANDES, pr, 0.75, 0.10, 6.0)
			elif t < 0.7:
				_v4_roca(ZOCALO_MEDIAS, pr, 0.8, 0.05, 10.0)
			else:
				_v4_roca(ZOCALO_MEDIAS, pr, 0.4, 0.03, 12.0)
		if R.randf() < 0.14 and t < 0.75:
			_v5_raiz(p + lado * R.randf_range(-w * 0.6, w * 0.6), dir.rotated(R.randf_range(-0.4, 0.4)), 1.0, RAIZ_ENTERRADA.x)
		if t < 0.45 and R.randf() < 0.16:
			_v4_poner(_al_azar(MATAS), p + lado * R.randf_range(-w, w), R.randf_range(0.8, 1.2), 0.0, 0.0, MASA_TINTE)
		if t > 0.3 and t < 0.8 and R.randf() < 0.06:
			var borde: Vector2 = p + lado * w * (-1.0 if R.randf() < 0.5 else 1.0)
			for _k in R.randi_range(2, 3):
				_v4_atrezo_real(_al_azar(SETITAS), borde + Vector2(R.randfn(0.0, 0.15), R.randfn(0.0, 0.15)), R.randf_range(0.8, 1.2))


# ---------------------------------------------------------------------------------------------------------------------
#  4 · Musgo plano y unido, con musgo sobre las rocas; raíces medio enterradas y pegadas a la pared
# ---------------------------------------------------------------------------------------------------------------------

func _v3_malla_musgo() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ruido := FastNoiseLite.new()
	ruido.seed = 616
	ruido.frequency = 0.9
	var SEG := 28
	var anillos: Array = [[1.0, -0.012, 0.5], [0.86, 0.035, 0.75], [0.62, 0.06, 0.95], [0.32, 0.07, 1.0]]   # [radio, alto, mezcla pie→color]
	for a in anillos.size():
		for sg in SEG:
			var ang: float = TAU * float(sg) / float(SEG)
			var lobulo: float = 1.0 + 0.42 * ruido.get_noise_2d(cos(ang) * 2.2, sin(ang) * 2.2)
			var r: float = float(anillos[a][0]) * lobulo
			st.set_color(MUSGO_COLOR_PIE.lerp(MUSGO_COLOR, float(anillos[a][2])))
			st.add_vertex(Vector3(cos(ang) * r, float(anillos[a][1]) * (1.0 + 0.3 * ruido.get_noise_2d(cos(ang) * 4.0 + 9.0, sin(ang) * 4.0)), sin(ang) * r))
	st.set_color(MUSGO_COLOR)
	st.add_vertex(Vector3(0.0, 0.075, 0.0))
	var cima: int = anillos.size() * SEG
	for a in anillos.size():
		for sg in SEG:
			var s2: int = (sg + 1) % SEG
			var i0: int = a * SEG + sg
			var i1: int = a * SEG + s2
			if a == anillos.size() - 1:
				for i in [i0, i1, cima]:
					st.add_index(i)
			else:
				var j0: int = (a + 1) * SEG + sg
				var j1: int = (a + 1) * SEG + s2
				for i in [i0, i1, j1, i0, j1, j0]:
					st.add_index(i)
	st.generate_normals()
	var base: ArrayMesh = super._v3_malla_musgo()
	st.set_material(base.surface_get_material(0))
	return st.commit()


func _v3_xf_musgo(pos: Vector3, mas: float = 1.0) -> Transform3D:
	var r: float = _v3_rng.randf_range(MUSGO_V5_TAM.x, MUSGO_V5_TAM.y) * mas
	var b := Basis(Vector3.UP, _v3_rng.randf() * TAU).scaled(Vector3(r, r * _v3_rng.randf_range(MUSGO_V5_ALTO.x, MUSGO_V5_ALTO.y), r * _v3_rng.randf_range(0.6, 1.0)))
	return Transform3D(b, pos)


func _v4_corro_musgo(q: Vector2, n: int, ancho: float) -> void:
	super._v4_corro_musgo(q, n, ancho)
	# Borde disperso: unos pocos cojines pequeños sueltos alrededor del corro.
	for _i in int(ceil(float(n) * MUSGO_BORDE)):
		var p := q + Vector2(_v5_rng.randfn(0.0, ancho * 2.4), _v5_rng.randfn(0.0, ancho * 2.0))
		if _v4_libre_en(p):
			_v4_musgo.append(_v3_xf_musgo(Vector3(p.x, Terreno3D.alto_suelo, p.y), 0.3))


func _v4_roca(lista: Array, q: Vector2, f: float, hunde: float, incl: float) -> void:
	var r: Array = lista[_v4_rng.randi() % lista.size()]
	var ruta: String = String(r[0])
	var esc: float = _v4_rng.randf_range(float(r[1]), float(r[2])) * f
	_v4_poner(ruta, q, esc, hunde, incl, ROCA_TINTE)
	if not _v5_ok or _v5_rng.randf() > MUSGO_ROCA_PROB:
		return
	# Musgo encima: unos cojines planos en lo alto de la roca (se meten un poco en ella), que siguen la mancha del suelo.
	var caja: AABB = _v4_caja(ruta)
	var alto: float = caja.size.y * esc - hunde
	var planta: float = maxf(caja.size.x, caja.size.z) * esc
	if alto < 0.08 or planta < 0.25:
		return
	for _i in _v5_rng.randi_range(1, 3):
		var p := q + Vector2(_v5_rng.randfn(0.0, planta * 0.12), _v5_rng.randfn(0.0, planta * 0.12))
		_v4_musgo.append(_v3_xf_musgo(Vector3(p.x, Terreno3D.alto_suelo + alto * 0.72, p.y), clampf(planta * 0.9, 0.5, 1.6)))
	var ang0: float = _v5_rng.randf() * TAU
	for k in _v5_rng.randi_range(1, 3):
		var p2 := q + Vector2.from_angle(ang0 + float(k) * 0.5) * planta * _v5_rng.randf_range(0.4, 0.6)
		if _v4_libre_en(p2):
			_v4_musgo.append(_v3_xf_musgo(Vector3(p2.x, Terreno3D.alto_suelo, p2.y), 0.7))


func _v4_poner_raiz(lista: Array, q: Vector2, hacia: Vector2, emin: float, emax: float, _hunde: float) -> void:
	var ruta: String = _al_azar(lista)
	var esc: float = _v4_rng.randf_range(emin, emax)
	if hacia != Vector2.ZERO:
		# Pegada a la pared, saliendo de ella.
		_v5_raiz_ruta(ruta, q + hacia * Terreno3D.casilla * 0.18, (-hacia).rotated(_v5_rng.randf_range(-0.6, 0.6)), esc, RAIZ_ENTERRADA.x)
	else:
		_v5_raiz_ruta(ruta, q, Vector2.from_angle(_v5_rng.randf() * TAU), esc, RAIZ_ENTERRADA.y)


func _v5_raiz(q: Vector2, dir: Vector2, esc: float, enterrada: float) -> void:
	_v5_raiz_ruta(_al_azar(RAICES.slice(0, 2)), q, dir, esc * _v5_rng.randf_range(0.85, 1.15), enterrada)


## Una raíz con su eje largo en la dirección `dir`, hundida la fracción `enterrada` de su alto.
func _v5_raiz_ruta(ruta: String, q: Vector2, dir: Vector2, esc: float, enterrada: float) -> void:
	var caja: AABB = _v4_caja(ruta)
	if not _v5_huella_libre(q, 0.2):
		_v4_cuenta["fuera_por_huella"] = int(_v4_cuenta.get("fuera_por_huella", 0)) + 1
		return
	var g: float = atan2(-dir.y, dir.x) + (0.0 if caja.size.x >= caja.size.z else PI * 0.5)
	_v5_pieza(ruta, q, g, esc, (caja.size.y + caja.position.y) * esc * enterrada)


# ---------------------------------------------------------------------------------------------------------------------
#  5 · Oclusión: círculo más pequeño y trama más suave
# ---------------------------------------------------------------------------------------------------------------------

func _v5_oclusion() -> void:
	set("radio_transparencia", OCLUSION_RADIO)
	var n := 0
	for raiz in [self]:
		for h in (raiz as Node).find_children("*", "GeometryInstance3D", true, false):
			var gi: GeometryInstance3D = h as GeometryInstance3D
			var mats: Array = [gi.material_override]
			if gi is MeshInstance3D:
				var mi: MeshInstance3D = gi as MeshInstance3D
				for s in mi.get_surface_override_material_count():
					mats.append(mi.get_surface_override_material(s))
			for m in mats:
				if m is ShaderMaterial and (m as ShaderMaterial).get_shader_parameter("alfa_min") != null:
					(m as ShaderMaterial).set_shader_parameter("alfa_min", OCLUSION_ALFA_MIN)
					n += 1
	_v4_cuenta["oclusion_materiales"] = n
	_v5_radio = 0.0


# ---------------------------------------------------------------------------------------------------------------------
#  Segunda tanda · oclusión según lo que tapa de verdad
# ---------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if v4_listo:
		_v5_tapa_t -= delta
		if _v5_tapa_t <= 0.0:
			_v5_tapa_t = 0.05
			v5_tapada = _v5_tapada()
		var obj: float = OCLUSION_RADIO
		if v4_activo:
			obj = OCLUSION_RADIO if v5_tapada else 0.0
		_v5_radio = move_toward(_v5_radio, obj, delta * OCLUSION_VELOCIDAD)
		set("radio_transparencia", _v5_radio)
	super._process(delta)


## ¿Algo con cuerpo (muro, roca, pieza que bloquea) entre la cámara y los pies, el pecho o la cabeza de la jugadora?
func _v5_tapada() -> bool:
	var j: Node3D = get("_jugador") as Node3D
	var cam: Camera3D = get_viewport().get_camera_3d()
	if j == null or cam == null:
		return false
	var espacio: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var excl: Array[RID] = []
	if j is CollisionObject3D:
		excl.append((j as CollisionObject3D).get_rid())
	for h in OCLUSION_PUNTOS:
		var meta: Vector3 = j.global_position + Vector3(0.0, float(h), 0.0)
		var q := PhysicsRayQueryParameters3D.create(cam.global_position, meta)
		q.exclude = excl
		var r: Dictionary = espacio.intersect_ray(q)
		if not r.is_empty() and (r["position"] as Vector3).distance_to(meta) > 0.4:
			return true
	return false


# ---------------------------------------------------------------------------------------------------------------------
#  Segunda tanda · raíces con silueta propia, puntas enterradas y uniones tapadas
# ---------------------------------------------------------------------------------------------------------------------

## «barrido»: un tronco grueso y raíces que se van casi todas hacia un lado, de largos muy distintos. «nudo»: dos troncos que se cruzan
## sobre un montón de piedras, con pocas raíces cortas que corren pegadas a la pared hacia los dos lados.
func _v5_hito_raiz(w: Vector2, fr: Vector2, lado: Vector2, giro0: float, variante: String) -> void:
	var R := _v5_rng
	var base: Vector2 = w + fr * 0.55
	var raices: Array = []                                    # [ángulo respecto a la sala, escala]
	if variante == "nudo":
		_v5_pieza(LC5 + "lost_root_b.tscn", w + fr * 0.2 - lado * 0.8, giro0 - 0.25, 1.0, 0.25)
		_v5_pieza(LC5 + "lost_root_b.tscn", w + fr * 0.15 + lado * 0.9, giro0 + 0.35, 1.4, 0.2)
		for a in [-1.9, -1.45, 1.35, 1.85]:
			raices.append([float(a) + R.randf_range(-0.15, 0.15), R.randf_range(0.7, 1.15)])
		for _i in 6:
			_v4_roca(ZOCALO_MEDIAS, base + lado * R.randf_range(-0.9, 0.9) + fr * R.randf_range(-0.15, 0.35), R.randf_range(0.8, 1.2), 0.05, 10.0)
		_v4_roca(ZOCALO_GRANDES, w + fr * 0.35, 0.8, 0.12, 6.0)
	else:
		_v5_pieza(LC5 + "lost_root_b.tscn", w + fr * 0.25, giro0 + R.randf_range(-0.15, 0.15), RAIZ_TRONCO_ESCALA, 0.2)
		var sg: float = -1.0 if R.randf() < 0.5 else 1.0
		# Tres raíces de largos muy distintos hacia un lado: la larga casi pegada a la pared, una media y un muñón.
		for r0 in [[1.4, 2.0], [0.55, 1.2], [-0.25, 0.6]]:
			raices.append([sg * float(r0[0]) + R.randf_range(-0.1, 0.1), float(r0[1]) * R.randf_range(0.92, 1.08)])
		_v4_roca(ZOCALO_MEDIAS, base - lado * sg * 0.6 + fr * 0.2, R.randf_range(0.7, 0.9), 0.05, 8.0)
	var ruta: String = LC5 + "lost_root_d.tscn"
	var caja: AABB = _v4_caja(ruta)
	var largo_x: bool = caja.size.x >= caja.size.z
	var largo0: float = maxf(caja.size.x, caja.size.z)
	for r in raices:
		var dir: Vector2 = fr.rotated(float(r[0]))
		var esc: float = float(r[1])
		var media: float = largo0 * esc * 0.5
		var centro: Vector2 = base + dir * media * 0.8
		var g: float = atan2(-dir.y, dir.x) + (0.0 if largo_x else PI * 0.5)
		# La punta se mete en el suelo (inclinada hacia abajo por su extremo): no se ve el corte.
		var eje := Vector3(dir.y, 0.0, -dir.x).normalized()
		var b: Basis = Basis(eje, deg_to_rad(R.randf_range(8.0, 12.0))) * Basis(Vector3.UP, g).scaled(Vector3.ONE * esc)
		_v5_pieza_b(ruta, b, Vector3(centro.x, Terreno3D.alto_suelo - caja.size.y * esc * 0.3, centro.y))
		var punta: Vector2 = base + dir * media * 1.65
		if R.randf() < 0.7:
			_v4_roca(ZOCALO_MEDIAS, punta, R.randf_range(0.45, 0.75), 0.04, 12.0)
		for _i in R.randi_range(3, 6):
			var pm := punta + Vector2(R.randfn(0.0, 0.25), R.randfn(0.0, 0.25))
			_v4_musgo.append(_v3_xf_musgo(Vector3(pm.x, Terreno3D.alto_suelo, pm.y), 0.9))
		if R.randf() < 0.5:
			_v4_roca(ZOCALO_MEDIAS, base + dir * 0.35, R.randf_range(0.5, 0.8), 0.04, 10.0)


# ---------------------------------------------------------------------------------------------------------------------
#  Segunda tanda · musgo fundido con el suelo (máscara de vegetación del sombreador)
# ---------------------------------------------------------------------------------------------------------------------

func _v5_mascara_veg() -> void:
	var mat: ShaderMaterial = _pc_lab.get("_mat") as ShaderMaterial
	if mat == null or _v5_rect == Vector4.ZERO:
		return
	var w: int = int(ceil(_v5_rect.z * VEG_PX_POR_U))
	var h: int = int(ceil(_v5_rect.w * VEG_PX_POR_U))
	var acc := PackedFloat32Array()
	acc.resize(w * h)
	_v5_veg0 = mat.get_shader_parameter("mascara_veg")
	if _v5_veg0 is Texture2D:
		var im: Image = (_v5_veg0 as Texture2D).get_image()
		if im != null:
			if im.is_compressed():
				im.decompress()
			im.resize(w, h)
			for y in h:
				for x in w:
					acc[y * w + x] = im.get_pixel(x, y).r
	var n := 0
	# Todo el musgo de los vestidos (el de la V3 cuelga del nodo de la V2), también el nuevo de este piloto.
	for raiz in [self]:
		for nd in (raiz as Node).find_children("MusgoCueva*", "MultiMeshInstance3D", true, false):
			var mmi: MultiMeshInstance3D = nd as MultiMeshInstance3D
			if not mmi.is_visible_in_tree() and not String(mmi.get_parent().name).contains("V2"):
				continue
			var mm: MultiMesh = mmi.multimesh
			for k in mm.instance_count:
				var xf: Transform3D = mmi.global_transform * mm.get_instance_transform(k)
				if xf.origin.y > Terreno3D.alto_suelo + 0.15:
					continue                                  # el musgo de encima de las rocas no moja el suelo
				var radio: float = (xf.basis.x.length() * VEG_MARGEN + VEG_BORDE) * VEG_PX_POR_U
				var cx: float = (xf.origin.x - _v5_rect.x) * VEG_PX_POR_U
				var cz: float = (xf.origin.z - _v5_rect.y) * VEG_PX_POR_U
				var r2: int = int(ceil(radio))
				for j in range(-r2, r2 + 1):
					for i in range(-r2, r2 + 1):
						var x: int = int(cx) + i
						var y: int = int(cz) + j
						if x < 0 or y < 0 or x >= w or y >= h:
							continue
						var d: float = Vector2(float(i), float(j)).length() / maxf(radio, 0.5)
						acc[y * w + x] = maxf(acc[y * w + x], clampf(1.0 - d * d * 0.7, 0.0, 1.0))
				n += 1
	var img := Image.create(w, h, false, Image.FORMAT_L8)
	for y in h:
		for x in w:
			var v: float = acc[y * w + x]
			img.set_pixel(x, y, Color(v, v, v))          # L8 guarda la luminancia: hay que darle gris, no solo rojo
	_v5_veg = ImageTexture.create_from_image(img)
	_v4_cuenta["musgo_en_mascara"] = n
	print("PilotoCuevaV5: máscara de humedad %dx%d con %d piezas de musgo (base %s)" % [w, h, n, "sí" if _v5_veg0 is Texture2D else "no"])


# ---------------------------------------------------------------------------------------------------------------------
#  Segunda tanda · apartadero de la mina: una vía corta paralela a la del mapa, con dos vagonetas y un tope
# ---------------------------------------------------------------------------------------------------------------------

func _v5_apartadero() -> Vector2i:
	if _v5_railes_mapa.is_empty():
		return Vector2i(-1, -1)
	var S: float = Terreno3D.casilla
	var e3: Vector3 = (_v5_railes_mapa[0] as Node3D).global_transform.basis.x
	var eje := Vector2(e3.x, e3.z).normalized()
	var d := Vector2i(roundi(eje.x), roundi(eje.y))
	if d == Vector2i.ZERO:
		d = Vector2i(0, 1)
	var via: Array = []
	for nd in _v5_railes_mapa:
		via.append(Vector2((nd as Node3D).global_position.x, (nd as Node3D).global_position.z))
	var mejor := Vector2i(-1, -1)
	var mejor_p := 1e9
	for c in _v4_sala:
		if String(_v4_sala[c]) != "mina":
			continue
		var ok := true
		for k in [-1, 0, 1]:
			var q: Vector2i = c + d * int(k)
			if not _v5_casilla_libre(q) or _v5_dist_ruta(_v5_centro(q)) < RUTA_NUCLEO + 0.9:
				ok = false
				break
			for v in _v5_reservas:
				if Vector2(v.x, v.y).distance_to(_v5_centro(q)) < float(v.z) + 0.8:
					ok = false
		if not ok:
			continue
		var dv := 1e9
		for pv in via:
			dv = minf(dv, (pv as Vector2).distance_to(_v5_centro(c)))
		if dv < 2.5 * S:
			continue
		var pp: float = absf(dv - 3.0 * S) + float(_v4_pared(c)) * 0.8
		if pp < mejor_p:
			mejor_p = pp
			mejor = c
	if mejor.x < 0:
		print("PilotoCuevaV5: sin sitio para el apartadero")
		return mejor
	var m := _v5_centro(mejor)
	var dd := Vector2(d)
	var g: float = atan2(-dd.y, dd.x)
	var R := _v5_rng
	_v5_pieza(LC5 + "lost_straightrail_b.tscn", m, g, 1.0)
	_v5_pieza(LC5 + "lost_trolley_c.tscn", m - dd * 1.0, g, 1.0, 0.0, null, 0.1)
	_v5_pieza(LC5 + "lost_trolley_e.tscn", m + dd * 1.25, g + 0.04, 1.0, 0.0, null, 0.1)
	_v5_pieza(LC5 + "lost_woodenplank.tscn", m + dd * 2.55, g + PI * 0.5, 0.6)          # tope al final de la vía
	_v5_pieza(LC5 + "lost_brokenbox_b.tscn", m + dd * 2.95 + Vector2(-dd.y, dd.x) * 0.45, R.randf() * TAU, 1.0)
	_v5_reservas.append(Vector3(m.x, m.y, 2.8))
	_v4_cuenta["apartadero"] = mejor
	return mejor


## 9/12/2026 · GANCHO para otros mapas (escenas/cueva_terra_fina.gd, la escena completa sobre el nivel rehecho): devuelve la
## constante; una escena hija lo redefine con las casillas y salas de SU mapa. El piloto no cambia.
func _pc_hitos() -> Array:
	return HITOS


func _pc_recorrido() -> Array:
	return RECORRIDO_SALAS
