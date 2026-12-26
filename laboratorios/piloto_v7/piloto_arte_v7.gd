extends "res://laboratorios/piloto_v6/piloto_arte_v6.gd"
## PILOTO DE ARTE V7 (5/12/2026). Plan: docs/PLAN_PILOTO_ARTE_V7_2026-12-05.md, medido contra el tablero de referencias.
## Orden del plan: primero LUZ, VALOR y PALETA (lo que más separaba la V6 de Tiny Glade, Hob, Trine 4 y Ori), después suelo, árboles, piedra y cebos.
## Absorbe lo aprovechable de la V7 que otra sesión dejó a medias (decisión de Pablo, 5/12): ruido isotrópico, relieve compuesto, roble del puente,
## corros de una especie dominante y calzada en tramos. Su guion original queda al lado como `piloto_arte_v7_otra_sesion.gd.txt`.
## El agua sigue protegida: nada de aquí toca su sol, sus materiales ni lo sumergido.

const V7 := "res://presentacion/estilo_comun/"    ## los shaders v7_* y el estilo común viven ya en presentacion/estilo_comun/
const V7M := "res://arte/piloto_v7/"
## Capa de render de las masas de dosel (solo dan sombra, y solo al sol de la tarde: el sol del agua no las ve).
const CAPA_DOSEL: int = 1 << 3

## Claros de luz: donde entra el sol. [x, z (casillas), radio x, radio z (casillas)]. Fuera de ellos manda la sombra del dosel.
## Van encadenados a lo largo del recorrido: desde cada uno se ve el siguiente (la luz como cebo).
var CLAROS: Array = [
	[8.6, 25.8, 2.3, 2.6],      # entrada
	[11.0, 20.4, 2.3, 2.0],     # bifurcación
	[12.5, 16.3, 2.1, 2.0],     # acceso sur del puente
	[14.6, 11.4, 2.6, 1.5],     # pie de la escalera
	[15.0, 6.2, 3.0, 2.8],      # santuario
	[21.0, 19.7, 2.2, 2.0],     # casa de castro
	[19.5, 25.5, 2.2, 2.0],     # claro del brasero
	[6.0, 17.6, 1.8, 1.4],      # orilla de la poza
	[24.0, 7.0, 2.0, 1.8],      # bosque del norte
	[21.6, 23.2, 1.2, 1.0],     # paso entre el castro y el brasero
]
const SOL_COLOR_V7: Color = Color(1.0, 0.80, 0.56)
const SOL_ENERGIA_V7: float = 2.15
const SOMBRA_SUELO_V7: Vector3 = Vector3(-0.115, -0.065, 0.040)    ## lo que el sol deja en la sombra del suelo. El rojo NEGATIVO resta parte del ambiente
                                                                  ## general (que es del agua y no se toca): así la sombra oscurece de verdad y vira a azul violeta
const CIELO_V7: Vector3 = Vector3(0.40, 0.50, 0.86)               ## luz de cielo de follaje y corteza en la sombra
const CIELO_PIEDRA_V7: Vector3 = Vector3(0.56, 0.58, 0.80)        ## la piedra en sombra tira a violeta
const BRUMA_V7: Vector3 = Vector3(0.42, 0.56, 0.66)               ## planos fríos al fondo

## Carta de color (lineal). Cada familia: sombra, medio, luz.
const VERDES: Dictionary = {
	"roble": [Color(0.05, 0.15, 0.10), Color(0.20, 0.38, 0.10), Color(0.62, 0.68, 0.18)],
	"olmo": [Color(0.04, 0.15, 0.13), Color(0.13, 0.36, 0.19), Color(0.42, 0.62, 0.27)],
	"abedul": [Color(0.24, 0.22, 0.07), Color(0.62, 0.50, 0.12), Color(0.95, 0.78, 0.24)],
	"helecho": [Color(0.03, 0.12, 0.10), Color(0.07, 0.32, 0.21), Color(0.28, 0.60, 0.33)],
	"arbusto": [Color(0.04, 0.13, 0.06), Color(0.14, 0.34, 0.11), Color(0.44, 0.60, 0.16)],
	"hierba": [Color(0.10, 0.19, 0.07), Color(0.30, 0.43, 0.11), Color(0.64, 0.66, 0.20)],
	"musgo": [Color(0.05, 0.16, 0.11), Color(0.13, 0.36, 0.20), Color(0.40, 0.60, 0.30)],
}

## --- Anclas de la composición de la V7 (5/12, V8): ver las de piloto_arte_v4.gd. Valores del mapa PilotoArteV3.
var VAGUADA_V7 := Vector2(11.9, 23.7)
var HOMBRO_V7 := Vector2(19.0, 7.7)
var ROBLE_HITO := Vector2(10.0, 11.9)
var ESQUINA_POZA := Rect2(2.4, 18.8, 5.2, 3.4)      ## (casillas) nada alto aquí: por esta esquina entra la cámara a la poza
var HOJAS_CENTRO := Vector2(12.0, 18.5)
var LOMOS_V7: Array = [Vector4(7.0, 23.8, 5.2, 1.10), Vector4(14.5, 19.0, 5.7, 0.90), Vector4(9.8, 11.6, 4.0, 0.65)]
var CALZADAS: Array = [Vector3(9.3, 24.7, 0.2), Vector3(10.9, 20.8, -0.3), Vector3(12.1, 17.2, 0.1)]
var AFLORAMIENTOS: Array = [Vector4(7.0, 23.4, 5, 1.35), Vector4(14.6, 18.8, 3, 1.25), Vector4(10.0, 11.5, 2, 0.85)]
var GRUPOS: Array = [Vector2(7.2, 24.0), Vector2(13.9, 18.6), Vector2(9.4, 11.4), Vector2(18.9, 7.8), Vector2(22.9, 18.6), Vector2(17.2, 24.2), Vector2(22.3, 27.3), Vector2(25.6, 8.4), Vector2(22.2, 5.4), Vector2(4.4, 20.2)]
var SITIOS_PARADA: Array = [Vector2(6.0, 18.0), Vector2(5.6, 11.5), Vector2(19.5, 25.5), Vector2(20.5, 20.5), Vector2(24.0, 7.0)]
var CEBOS_GLIFO: Array = [[11.9, 21.5, 0.4, 0.48], [13.1, 12.1, 1.9, 0.52], [19.2, 21.6, 1.1, 0.50], [24.0, 7.0, 2.6, 0.62]]
var HOJAS_GRANDES: Array = [[8.7, 15.8], [15.4, 15.3], [16.9, 11.9]]
var SETAS_BRILLO: Array = [[7.3, 21.6], [9.9, 23.3], [13.0, 19.0], [10.9, 17.7], [17.0, 12.1], [12.7, 8.4], [22.6, 19.0], [18.0, 23.6], [21.6, 27.4], [25.2, 8.2], [22.6, 6.0], [4.6, 19.6]]
var FLORES: Array = [
		[7.0, 24.9, 0.9, 2.2, 54, "lavanda"], [10.3, 25.9, 2.4, 1.8, 40, "lavanda"], [10.5, 23.6, 0.4, 1.6, 26, "lavanda"],
		[9.6, 20.9, 1.6, 1.5, 24, "lavanda"],
		[10.7, 16.4, 0.1, 2.6, 36, "margarita"], [14.3, 16.5, 2.9, 2.6, 34, "margarita"], [5.6, 18.4, 0.6, 1.4, 34, "margarita"],
		[12.6, 11.4, 0.2, 1.6, 30, "lupino"], [16.9, 11.5, 2.9, 1.8, 34, "lupino"],
		[12.4, 7.7, 0.3, 1.8, 30, "lupino"], [17.6, 7.6, 2.8, 1.8, 30, "lupino"], [15.0, 3.6, 0.0, 2.2, 26, "lupino"],
		[21.4, 21.4, 0.5, 1.8, 40, "margarita"], [19.0, 27.2, 0.2, 1.8, 34, "lavanda"], [17.4, 25.0, 1.4, 1.5, 22, "lavanda"],
		[24.4, 8.6, 0.4, 1.9, 34, "lupino"], [22.6, 6.2, 2.2, 1.5, 22, "lupino"], [4.2, 19.4, 1.2, 1.4, 24, "margarita"],
	]

var _relieve_compuesto := false
var _roble_hito: Node3D
var _grupos_v7 := 0
var _dosel: MeshInstance3D
var _arboles_bajados := 0
var _cofre_v7: Node3D
var _luz_cofre: OmniLight3D
var _brillos: Array[Vector3] = []          ## dónde hay una planta luminosa (lleva su lucecita)


func _ready() -> void:
	super._ready()
	poner_piloto(true)
	print("V7: %d claros de luz, %d grupos dirigidos, %d árboles bajados a mata por tapar la vista" % [CLAROS.size(), _grupos_v7, _arboles_bajados])


# ---------------------------------------------------------------------------------------------------------------------
#  Absorbido de la V7 a medias: ruido, relieve, roble, corros, calzada
# ---------------------------------------------------------------------------------------------------------------------

func _textura_ruido(n: int) -> ImageTexture:
	# Ruido símplex que se repite sin costura (lo cose el propio motor): R ancho, G medio, B fino. El ruido de valor de V4 dejaba una trama de
	# rejilla que se leía como tejido en la piedra y en la tierra.
	var canales: Array[Image] = []
	for k in 3:
		var ruido := FastNoiseLite.new()
		ruido.seed = 71251 + k * 139
		ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		ruido.frequency = [0.012, 0.030, 0.075][k]
		ruido.fractal_octaves = 3
		canales.append(ruido.get_seamless_image(n, n, false, false, 0.25))
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			img.set_pixel(x, y, Color(canales[0].get_pixel(x, y).r, canales[1].get_pixel(x, y).r, canales[2].get_pixel(x, y).r))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _crear_superficie(nivel_terreno: int) -> void:
	if not _relieve_compuesto:
		_relieve_compuesto = true
		var ruta := "%s/relieve_v7_%s.bin" % [DIR_CACHE, _clave_cache()]
		var leido := false
		if _usa_cache() and FileAccess.file_exists(ruta):
			var datos: Variant = FileAccess.open(ruta, FileAccess.READ).get_var()
			if datos is Array and (datos as Array).size() == 2 and (datos[0] as PackedFloat32Array).size() == _rejilla * _rejilla:
				_alturas_bajas_v5 = datos[0]
				_alturas_altas_v5 = datos[1]
				leido = true
		if not leido:
			_componer_relieve_v7()
			DirAccess.make_dir_recursive_absolute(DIR_CACHE)
			var g := FileAccess.open(ruta, FileAccess.WRITE)
			if g != null:
				g.store_var([_alturas_bajas_v5, _alturas_altas_v5])
	super._crear_superficie(nivel_terreno)
	if nivel_terreno == 2:
		if _parches_nuevos:
			_parches_nuevos = false
			DirAccess.make_dir_recursive_absolute(DIR_CACHE)
			var gp := FileAccess.open("%s/parches_%s.bin" % [DIR_CACHE, _clave_cache()], FileAccess.WRITE)
			if gp != null:
				gp.store_var(_parches_cache)
		_parches_cache = {}


func _componer_relieve_v7() -> void:
	for iz in _rejilla:
		for ix in _rejilla:
			var p := Vector2(ix, iz) * _paso_v5
			var acceso := smoothstep(0.0, 1.7, _dist_rect(p, ESC * S - Vector2(0.3, 0.7), (ESC + Vector2(2, 2)) * S + Vector2(0.3, 0.7)))
			var margen := smoothstep(1.3, 4.0, _dist_agua(p)) * acceso
			var lomo := 0.0
			for d in LOMOS_V7:
				var q := (p - Vector2(d.x, d.y) * S).rotated(0.45)
				q /= Vector2(d.z, d.z * 0.70)
				lomo += d.w * exp(-2.0 * q.length_squared())
			var vaguada := 0.28 * exp(-1.6 * ((p - VAGUADA_V7 * S) / Vector2(4.0, 6.0)).length_squared())
			var senda := lerpf(0.15, 1.0, smoothstep(0.7, 2.6, _dist_senda(p)))
			var i := iz * _rejilla + ix
			# (Sin suelo mínimo: junto al agua el perfil ha de quedar en 0 para casar con la orilla.)
			_alturas_bajas_v5[i] = maxf(0.0, _alturas_bajas_v5[i] + (lomo - vaguada) * margen * senda)
			var hombro := 0.65 * exp(-1.8 * ((p - HOMBRO_V7 * S) / Vector2(4.5, 3.2)).length_squared())
			var ritual := smoothstep(3.4, 5.5, p.distance_to(ALTAR * S))
			_alturas_altas_v5[i] += hombro * ritual * acceso


func _corro(p: Vector2, escala: float) -> void:
	# Una especie dominante y acompañamiento bajo; sin flores aleatorias en cada árbol.
	if not _libre(p, 1.65):
		return
	_v4_pieza(PN + "pn_fantasyforest_bush2.tscn", Vector3(p.x, _y_suelo(p) - 0.06, p.y), escala * 0.90, "arbusto")
	for i in 3:
		var pp := p + Vector2(cos(i * 2.3), sin(i * 2.3)) * escala * 1.25
		if _libre(pp, 1.25):
			_v4_pieza(SH + "shd_fern_01.tscn", Vector3(pp.x, _y_suelo(pp) - 0.02, pp.y), escala * (0.50 if i == 0 else 0.32), "helecho")


func _grupo_dirigido(p: Vector2) -> void:
	_grupos_v7 += 1
	for i in 12:
		var ang := _rng.randf() * TAU
		var pp := p + Vector2(cos(ang) * 2.4, sin(ang) * 1.4) * sqrt(_rng.randf())
		var c := Vector2i(floori(pp.x / S), floori(pp.y / S))
		if not _en_mapa(c) or not ".,".contains(_letra(c)) or _dist_senda(pp) < 1.3:
			continue
		var ruta := SH + ("shd_fern_01.tscn" if i < 4 else "shd_mossy_grass_01.tscn")
		_v4_pieza(ruta, Vector3(pp.x, _y_suelo(pp) - 0.025, pp.y), _rng.randf_range(0.30, 0.60), "helecho" if i < 4 else "hierba")


func _hitos_del_camino() -> void:
	# Tramos de calzada, separados por tierra. Evita la fila uniforme de piedras aisladas.
	for d in CALZADAS:
		for i in 5:
			var q := Vector2(d.x, d.y) * S + Vector2((i % 2 - 0.5) * 0.70, (i / 2.0 - 1.0) * 0.75).rotated(d.z)
			_modelo("losa_%s" % "abde"[i % 4], Vector3(q.x, _y_suelo(q) - 0.16, q.y), d.z + _rng.randf_range(-0.2, 0.2), _rng.randf_range(0.65, 0.82), "losa")
	var q := PETROGLIFO_ENTRADA * S
	_modelo("petroglifo_b", Vector3(q.x, _y_suelo(q) - 0.12, q.y), 0.8, 1.0, "petroglifo")
	_realces_extra.append(Vector4(q.x, q.y, 0.95, 0.36))
	_rocas.append(Vector3(q.x, q.y, 1.0))
	q = MENHIR_CRUCE * S
	_modelo("menhir_a", Vector3(q.x, _y_suelo(q) - 0.3, q.y), 0.5, 1.0)
	_cilindro_solido(Vector3(q.x, ALTO, q.y), 0.42, 2.2)


func _modelo(nombre: String, p: Vector3, giro: float, escala: float = 1.0, tipo: String = "castro") -> Node3D:
	var n := super._modelo(nombre, p, giro, escala, tipo)
	if n == null:
		return n
	if nombre.begins_with("bloque_") and absf(p.x - PUENTE.x * S) < 2.6 and p.z > (PUENTE.y - 0.5) * S and p.z < (PUENTE.z + 0.7) * S:
		n.scale *= Vector3(0.90, 0.78, 0.92)
	if nombre.begins_with("castro_muro_") or nombre.begins_with("castro_casa_"):
		# La hiedra, solo en los muros (no en la piedra fita ni en el altar): variante del material con cortinas que cuelgan.
		var alto_muro := nombre.begins_with("castro_muro_")
		var clave := "v7hiedra|" + ("alto" if alto_muro else "bajo")
		if not _materiales.has(clave):
			var sm := (_mat_propio(tipo) as ShaderMaterial).duplicate() as ShaderMaterial
			sm.set_shader_parameter("colgante", 0.45)
			sm.set_shader_parameter("alto_pieza", 1.9 if alto_muro else 1.45)
			_materiales[clave] = sm
		for obj in n.find_children("*", "MeshInstance3D", true, false):
			for i in (obj as MeshInstance3D).mesh.get_surface_count():
				(obj as MeshInstance3D).set_surface_override_material(i, _materiales[clave])
	if nombre == "menhir_c":
		n.scale *= 1.45      # la piedra fita manda: ha de verse desde el puente, recortada contra el claro del santuario
	if nombre == "menhir_b" and tipo == "castro_alto":
		n.scale *= 0.82
		n.rotation.z = -0.065 if p.x < ALTAR.x * S else 0.045
	return n


# ---------------------------------------------------------------------------------------------------------------------
#  Composición
# ---------------------------------------------------------------------------------------------------------------------

func _componer() -> void:
	super._componer()
	var estado := _rng.state
	_rng.seed = 712205
	_roble_del_puente()
	# Afloramientos y sotobosque agrupan la nueva loma, con corredores libres entre masas.
	for d in AFLORAMIENTOS:
		_roca(Vector2(d.x, d.y), int(d.z), d.w, true)
	for centro in GRUPOS:
		_grupo_dirigido(centro * S)
	_plaza_del_santuario()
	_cebos()
	_masas_de_dosel()
	_rng.state = estado


func _roble_del_puente() -> void:
	# El árbol único del nivel: en la orilla norte, junto al puente. Su copa queda por encima de la sombra del dosel y siempre recoge el sol.
	var q := ROBLE_HITO * S
	_roble_hito = _arbol_propio("roble_hito", Vector3(q.x, _y_suelo(q) + _desplazamiento(q) - 0.25, q.y), 15.5, "roble", 0.6)
	if _roble_hito == null:
		return
	_arboles.append(Vector3(q.x, q.y, 6.5))
	_tronco_solido(Vector3(q.x, _y_suelo(q), q.y), 1.0)


# ---------------------------------------------------------------------------------------------------------------------
#  Árboles y matas propios (copas en volumen)
# ---------------------------------------------------------------------------------------------------------------------

## Los árboles y arbustos de tarjetas de los packs se sustituyen por los propios: copa redonda que se lee desde arriba.
func _v4_pieza(ruta: String, p: Vector3, tam: float, tipo: String, ancho: bool = false) -> Node3D:
	if tipo == "arbol":
		# El santuario es el claro final: fuera el árbol de la terraza que quedaba entre él y el sol.
		if Vector2(p.x, p.z).distance_to(ARBOLES_TERRAZA[1] * S) < 0.5:
			return null
		# Regla de colocación (plan, 4.4): nada alto en el cono entre la cámara y el camino. La cámara mira al norte desde 5-6 u al sur
		# de la jugadora: un árbol con el sendero o un sitio de parada justo al norte se queda en mata (conserva la masa, no tapa).
		if _tapa_la_vista(Vector2(p.x, p.z)):
			_arboles_bajados += 1
			p.y += _desplazamiento(Vector2(p.x, p.z))
			return _arbol_propio("mata_%s" % "abc"[_rng.randi() % 3], p, 1.25, "arbusto", _rng.randf() * TAU, 1.0)
		var familia := _familia_de(ruta, tipo)
		var nombre: String
		if familia == "abedul":
			nombre = "abedul_%s" % "ab"[_rng.randi() % 2]
		elif familia == "olmo":
			nombre = "olmo_%s" % "ab"[_rng.randi() % 2]
		else:
			nombre = "roble_%s" % "abc"[_rng.randi() % 3]
		p.y += _desplazamiento(Vector2(p.x, p.z))
		return _arbol_propio(nombre, p, tam, familia, _rng.randf() * TAU)
	if tipo == "arbusto":
		p.y += _desplazamiento(Vector2(p.x, p.z))
		return _arbol_propio("mata_%s" % "abc"[_rng.randi() % 3], p, tam * 1.15, "arbusto", _rng.randf() * TAU, 1.0)
	return super._v4_pieza(ruta, p, tam, tipo, ancho)


func _tapa_la_vista(p: Vector2) -> bool:
	# La orilla sur de la poza se mira en diagonal: nada alto en la esquina por donde entra la cámara.
	if Rect2(ESQUINA_POZA.position * S, ESQUINA_POZA.size * S).has_point(p):
		return true
	for d in [1.6, 2.8, 4.0]:
		var q := p + Vector2(0.0, -float(d))
		if _dist_senda(q) < 0.9:
			return true
		for sitio in SITIOS_PARADA:
			if q.distance_to(sitio * S) < 3.2:
				return true
	return false


## `alto_modelo`: lo que mide el modelo de alto (los árboles se modelan a 10 u; las matas, a 1 u).
func _arbol_propio(nombre: String, p: Vector3, alto: float, familia: String, giro: float, alto_modelo: float = 10.0) -> Node3D:
	var ruta := V7M + nombre + ".glb"
	if not _escenas.has(ruta):
		_escenas[ruta] = load(ruta) if ResourceLoader.exists(ruta) else null
		if _escenas[ruta] == null:
			push_warning("V7: falta " + ruta)
	if _escenas[ruta] == null:
		return null
	var n := (_escenas[ruta] as PackedScene).instantiate() as Node3D
	_v4.add_child(n)
	n.position = p
	n.rotation.y = giro
	n.scale = Vector3.ONE * (alto / alto_modelo)
	for obj in n.find_children("*", "MeshInstance3D", true, false):
		var mi := obj as MeshInstance3D
		var es_copa := String(mi.name).to_lower().contains("copa")
		if _sin_sombra:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, _mat_copa(familia, nombre) if es_copa else _mat_tronco(familia))
	return n


func _mat_copa(familia: String, nombre: String) -> ShaderMaterial:
	var hito := nombre == "roble_hito"
	var clave := "v7copa|" + familia + ("|hito" if hito else "")
	if _materiales.has(clave):
		return _materiales[clave]
	var sm := ShaderMaterial.new()
	sm.shader = load(V7 + "v7_copa.gdshader")
	sm.set_shader_parameter("ruido", _tex_ruido)
	var tonos: Array = VERDES[familia]
	sm.set_shader_parameter("tono_sombra", tonos[0])
	sm.set_shader_parameter("tono_medio", tonos[1])
	sm.set_shader_parameter("tono_luz", tonos[2])
	sm.set_shader_parameter("otono", 0.22 if familia == "roble" and not hito else 0.0)
	if familia == "arbusto":
		sm.set_shader_parameter("racimo", 0.17)
		sm.set_shader_parameter("abulta", 0.05)
		sm.set_shader_parameter("movimiento", 0.012)
	elif familia == "abedul":
		sm.set_shader_parameter("racimo", 0.6)
	if hito:
		# La copa del roble del puente, más clara y dorada: es el hito que se ve desde la entrada.
		sm.set_shader_parameter("tono_medio", Color(0.34, 0.46, 0.10))
		sm.set_shader_parameter("tono_luz", Color(0.86, 0.80, 0.22))
		sm.set_shader_parameter("racimo", 1.3)
	_poner_luz_material(sm)
	_materiales[clave] = sm
	return sm


func _mat_tronco(familia: String) -> ShaderMaterial:
	var clave := "v7tronco|" + familia
	if _materiales.has(clave):
		return _materiales[clave]
	var sm := ShaderMaterial.new()
	sm.shader = load(V7 + "v7_corteza.gdshader")
	sm.set_shader_parameter("usa_textura", false)
	sm.set_shader_parameter("ruido", _tex_ruido)
	sm.set_shader_parameter("suelo_y", ALTO)
	if familia == "abedul":
		sm.set_shader_parameter("tono_oscuro", Color(0.30, 0.27, 0.24))
		sm.set_shader_parameter("tono_claro", Color(0.95, 0.90, 0.78))
		sm.set_shader_parameter("musgo", 0.25)
	else:
		sm.set_shader_parameter("tono_oscuro", Color(0.20, 0.13, 0.09))
		sm.set_shader_parameter("tono_claro", Color(0.66, 0.45, 0.27))
		sm.set_shader_parameter("musgo", 0.42)
	sm.set_shader_parameter("tono_musgo", Color(0.16, 0.30, 0.10))
	_poner_luz_material(sm)
	_materiales[clave] = sm
	return sm


## El santuario como plaza circular: un anillo de piedras menores alrededor del altar y una sola piedra fita que manda (ver `_modelo`).
func _plaza_del_santuario() -> void:
	var centro := ALTAR * S + Vector2(0.0, -0.6)
	var arriba := ALTO + 2.0 * Terreno3D.ALTO_NIVEL
	for i in 13:
		var a := TAU * i / 13.0 + 0.12
		if absf(wrapf(a, -PI, PI)) < 0.42:
			continue      # la entrada, al sur, queda abierta
		var q := centro + Vector2(sin(a), cos(a)) * 2.25
		_modelo("bloque_%s" % "bd"[i % 2], Vector3(q.x, arriba - 0.10, q.y), a + _rng.randf_range(-0.3, 0.3), _rng.randf_range(0.42, 0.58), "castro_alto")


## Cebos y hitos (bloque 7 del plan): algo que brilla donde aún no has pisado y la recompensa a la vista antes de saber cómo llegar.
func _cebos() -> void:
	# Rastro del color reservado: petroglifos pequeños que brillan apenas en la bifurcación y al pie de la escalera; crece hacia el altar.
	for d in CEBOS_GLIFO:
		var q := Vector2(d[0], d[1]) * S
		_modelo("petroglifo_b", Vector3(q.x, _y_suelo(q) - 0.10, q.y), float(d[2]), float(d[3]), "petroglifo_brilla")
		_rocas.append(Vector3(q.x, q.y, 0.6))
	# Recompensa a la vista: un cofre en la otra orilla de la poza. Se ve desde el sur; se llega cruzando el puente. Es decorado, no se abre.
	var qc := COFRE * S
	var cofre := super._v4_pieza(PZ + "cofre.tscn", Vector3(qc.x, _y_suelo(qc), qc.y), 0.95, "cofre")
	if cofre != null:
		cofre.rotation.y = 0.0
		cofre.set_meta("suelto", true)
		_cofre_v7 = cofre
	for i in 5:
		var a := TAU * i / 5.0 + 0.4
		var qq := qc + Vector2(sin(a), cos(a)) * 1.25
		_modelo("bloque_%s" % "bd"[i % 2], Vector3(qq.x, _y_suelo(qq) - 0.14, qq.y), a, _rng.randf_range(0.5, 0.7))
	# Hojas grandes de cuento junto al agua (Trine 2): tres puntos de la ribera.
	for d in HOJAS_GRANDES:
		var q := Vector2(d[0], d[1]) * S
		for i in 3:
			var qq := q + Vector2(_rng.randf_range(-0.7, 0.7), _rng.randf_range(-0.5, 0.5))
			_v4_pieza(PN + "pn_jungle_elephant%d.tscn" % [2, 4][i % 2], Vector3(qq.x, _y_suelo(qq) - 0.04, qq.y), _rng.randf_range(0.9, 1.5), "helecho")
	# Puntos de brillo dentro del verde: corros de setas con su lucecita, en la sombra, a los lados del recorrido.
	for d in SETAS_BRILLO:
		var q := Vector2(d[0], d[1]) * S
		var c := Vector2i(floori(q.x / S), floori(q.y / S))
		if not _en_mapa(c) or not ".,".contains(_letra(c)):
			continue
		for k in 3:
			var qq := q + Vector2(_rng.randf_range(-0.35, 0.35), _rng.randf_range(-0.35, 0.35))
			_v4_pieza(PN + "pn_fantasyforest_mushroomsstack_7.tscn", Vector3(qq.x, _y_suelo(qq) - 0.01, qq.y), _rng.randf_range(0.28, 0.46), "seta")
		_brillos.append(Vector3(q.x, _y_suelo(q) + _desplazamiento(q) + 0.45, q.y))


## ¿Cuánto claro hay en este punto del mundo? 1 en el centro de un claro, 0 fuera.
func _claro(p: Vector2) -> float:
	var v := 0.0
	for c in CLAROS:
		var d: Vector2 = (p - Vector2(c[0], c[1]) * S) / (Vector2(c[2], c[3]) * S)
		v = maxf(v, 1.0 - smoothstep(0.55, 1.15, d.length()))
	return v


## Masas de dosel: mallas que SOLO dan sombra, colocadas hacia el sol de cada punto que ha de quedar en sombra. Así la sombra es de verdad
## (cae sobre el suelo, la hierba, la jugadora y las piedras) y los claros los decide la colocación, no una máscara pintada.
func _masas_de_dosel() -> void:
	var hacia_sol: Vector3 = Basis.from_euler(SOL_GIRO * PI / 180.0).z.normalized()
	var horizontal := Vector2(hacia_sol.x, hacia_sol.z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var masas := 0
	var paso := 2.6
	var z := -4.0
	while z < _lado * S + 4.0:
		var x := -4.0
		while x < _lado * S + 4.0:
			var p := Vector2(x + _rng.randf_range(-0.9, 0.9), z + _rng.randf_range(-0.9, 0.9))
			x += paso
			var claro := _claro(p)
			# Fuera de los claros, casi todo es sombra, con huecos de sol sueltos (motas grandes de luz).
			if claro > 0.25 or _vruido(p / 5.5, 731) < 0.12 + claro:
				continue
			# Bajas (4-6 u): cuanto más lejos del suelo, más se deshace la sombra en penumbra y deja de leerse como masa.
			var alto := _rng.randf_range(4.0, 6.0)
			var centro := Vector3(p.x, ALTO + alto, p.y) + Vector3(horizontal.x, 0.0, horizontal.y) * (alto * horizontal.length() / maxf(hacia_sol.y, 0.2))
			for k in _rng.randi_range(5, 8):
				var c := centro + Vector3(_rng.randf_range(-1.7, 1.7), _rng.randf_range(-0.5, 0.5), _rng.randf_range(-1.7, 1.7))
				var radio := _rng.randf_range(0.9, 1.9)
				var base := Basis(Vector3(1, 0, 0), _rng.randf_range(-0.5, 0.5)) * Basis(Vector3(0, 0, 1), _rng.randf_range(-0.5, 0.5))
				var lados := 9
				var borde: Array[Vector3] = []
				for i in lados:
					var a := TAU * i / lados
					borde.append(c + base * (Vector3(cos(a), 0.0, sin(a)) * radio * _rng.randf_range(0.62, 1.0)))
				for i in lados:
					st.add_vertex(c)
					st.add_vertex(borde[i])
					st.add_vertex(borde[(i + 1) % lados])
			masas += 1
		z += paso
	_dosel = MeshInstance3D.new()
	_dosel.name = "MasasDeDoselV7"
	_dosel.mesh = st.commit()
	_dosel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_dosel.layers = CAPA_DOSEL
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_dosel.material_override = mat
	_dosel.set_meta("suelto", true)
	_v4.add_child(_dosel)
	print("V7: %d masas de dosel" % masas)


func _praderas() -> void:
	# Flores EN MASA, una especie dominante por zona y siempre en el borde de un claro (donde les da el sol):
	# violeta en la entrada, blanco en la ribera, rosa en la subida y la terraza. El resto del prado descansa.
	# [x, z, giro, largo (u), cuántas, especie]
	var especies: Dictionary = {
		"lupino": [[PN + "pn_meadows_lupin1.tscn", PN + "pn_meadows_lupin2.tscn"], 0.55, 0.95],
		"lavanda": [[PN + "pn_meadows_lavender.tscn"], 0.38, 0.60],
		"margarita": [[PN + "pn_meadows_daisy.tscn", SH + "shd_flower_white_04.tscn"], 0.24, 0.40],
	}
	for d in FLORES:
		var centro := Vector2(d[0], d[1]) * S
		var eje := Vector2(cos(float(d[2])), sin(float(d[2])))
		var e: Array = especies[d[5]]
		for i in int(d[4]):
			var pp := centro + eje * _rng.randfn(0.0, 0.55) * float(d[3]) + Vector2(-eje.y, eje.x) * _rng.randfn(0.0, 0.42)
			var c := Vector2i(floori(pp.x / S), floori(pp.y / S))
			if not _en_mapa(c) or not ".,".contains(_letra(c)) or _casillas_escalera().has(c) or _dist_senda(pp) < 0.95 or _dist_agua(pp) < 1.5:
				continue
			if Terreno3D.altura_en(c) == 2 and pp.distance_to(ALTAR * S) < 3.9:
				continue
			var rutas: Array = e[0]
			_v4_pieza(String(rutas[_rng.randi() % rutas.size()]), Vector3(pp.x, _y_suelo(pp) - 0.01, pp.y), _rng.randf_range(float(e[1]), float(e[2])), "flor")


# ---------------------------------------------------------------------------------------------------------------------
#  Paleta y materiales
# ---------------------------------------------------------------------------------------------------------------------

func _familia_de(ruta: String, tipo: String) -> String:
	if ruta.contains("mossy_grass") or ruta.contains("grassmoss") or ruta.contains("HierbaBajaPN"):
		return "musgo"
	if tipo == "helecho":
		return "helecho"
	if tipo == "arbusto":
		return "arbusto"
	if tipo == "hierba":
		return "hierba"
	if ruta.contains("birch"):
		return "abedul"
	if ruta.contains("elm"):
		return "olmo"
	return "roble"


## Estilo común de packs (docs/COHERENCIA_VISUAL_PACKS_2026-12-06.md). La variable de entorno V7_SIN_ESTILO lo apaga para comparar.
const ESTILO := preload("res://presentacion/estilo_comun/estilo_comun.gd")
var ESTILO_PILOTO := not OS.has_environment("V7_SIN_ESTILO")
var _estilo_cambiados := 0


func _material(original: BaseMaterial3D, tipo: String, ruta: String, mi: MeshInstance3D, caja: AABB) -> Material:
	var mat := super._material(original, tipo, ruta, mi, caja)
	if mat is BaseMaterial3D and ESTILO_PILOTO:
		# Estilo común: lo que V4 dejaba con el material del pack (flores, setas, madera, atrezo) pasa por el embudo de su familia.
		var comun: Material = ESTILO.material(original, tipo + " " + ruta.get_file(), mi, null, true)
		if comun is ShaderMaterial and not comun.has_meta("v7"):
			comun.set_meta("v7", true)
			_poner_luz_material(comun)
			_estilo_cambiados += 1
		return comun
	if not (mat is ShaderMaterial) or mat.has_meta("v7"):
		return mat
	var sm := mat as ShaderMaterial
	sm.set_meta("v7", true)
	var camino := sm.shader.resource_path
	if camino.ends_with("v4_follaje.gdshader") or camino.ends_with("cubierta_baja.gdshader"):
		sm.shader = load(V7 + ("v7_cubierta.gdshader" if camino.ends_with("cubierta_baja.gdshader") else "v7_follaje.gdshader"))
		var tonos: Array = VERDES[_familia_de(ruta, tipo)]
		sm.set_shader_parameter("tono_sombra", tonos[0])
		sm.set_shader_parameter("tono_medio", tonos[1])
		sm.set_shader_parameter("tono_luz", tonos[2])
		sm.set_shader_parameter("tono_otono", Color(0.80, 0.42, 0.08))
		if tipo == "arbol":
			sm.set_shader_parameter("otono", 0.0 if ruta.contains("birch") else 0.35)
	elif camino.ends_with("v4_corteza.gdshader"):
		sm.shader = load(V7 + "v7_corteza.gdshader")
		if not ruta.contains("birch"):
			sm.set_shader_parameter("tono_oscuro", Color(0.20, 0.13, 0.09))
			sm.set_shader_parameter("tono_claro", Color(0.60, 0.40, 0.23))
		sm.set_shader_parameter("tono_musgo", Color(0.16, 0.30, 0.10))
	return mat


func _mat_propio(tipo: String) -> Material:
	var mat := super._mat_propio(tipo)
	if mat is ShaderMaterial and not mat.has_meta("v7"):
		mat.set_meta("v7", true)
		var sm := mat as ShaderMaterial
		if sm.shader.resource_path.ends_with("v4_corteza.gdshader"):
			sm.shader = load(V7 + "v7_corteza.gdshader")
			sm.set_shader_parameter("tono_oscuro", Color(0.20, 0.13, 0.09))
			sm.set_shader_parameter("tono_claro", Color(0.60, 0.40, 0.23))
			sm.set_shader_parameter("tono_musgo", Color(0.16, 0.30, 0.10))
		if tipo == "losa" or tipo == "losa_alta":
			sm.set_shader_parameter("humedad", 0.10)
			sm.set_shader_parameter("musgo", 0.30)
		elif tipo == "talud":
			sm.set_shader_parameter("colgante", 1.0)
			sm.set_shader_parameter("alto_pieza", 2.3)
		elif tipo == "petroglifo_brilla":
			sm.set_shader_parameter("musgo", 0.25)
			sm.set_shader_parameter("anillos", 1.0)
			sm.set_shader_parameter("anillos_escala", 0.52)
			sm.set_shader_parameter("glifo", 0.40)
		elif tipo == "petroglifo":
			sm.set_shader_parameter("glifo", 0.4)
	return mat


func _mat_piedra(original: BaseMaterial3D, musgo: float, liquen: float) -> ShaderMaterial:
	var mat := super._mat_piedra(original, musgo, liquen)
	mat.shader = load(V7 + "v7_piedra.gdshader")
	# Granito dorado: claro y cálido al sol; la sombra la tiñe de violeta la luz de cielo.
	mat.set_shader_parameter("tono_oscuro", Color(0.34, 0.32, 0.27))
	mat.set_shader_parameter("tono_claro", Color(0.84, 0.77, 0.56))
	mat.set_shader_parameter("tono_musgo_a", Color(0.13, 0.26, 0.10))
	mat.set_shader_parameter("tono_musgo_b", Color(0.44, 0.54, 0.18))
	mat.set_shader_parameter("tono_liquen", Color(0.84, 0.78, 0.50))
	mat.set_shader_parameter("humedad", 0.28)
	mat.set_shader_parameter("musgo", musgo * 0.75)
	mat.set_shader_parameter("color_cielo", CIELO_PIEDRA_V7)
	return mat


func _poner_luz_material(mat: ShaderMaterial) -> void:
	super._poner_luz_material(mat)
	mat.set_shader_parameter("color_cielo", CIELO_V7)
	mat.set_shader_parameter("color_bruma", BRUMA_V7)
	mat.set_shader_parameter("bruma_max", 0.42)


# ---------------------------------------------------------------------------------------------------------------------
#  Suelo
# ---------------------------------------------------------------------------------------------------------------------

# ---------------------------------------------------------------------------------------------------------------------
#  Carga: lo que se calcula punto a punto y siempre da lo mismo se guarda en disco (user://cache_piloto_v7)
# ---------------------------------------------------------------------------------------------------------------------
## La clave cambia si cambia cualquiera de los guiones del piloto o el mapa: nunca se lee un cálculo viejo.
## `-- sin-cache` (o la variable de entorno V7_SIN_CACHE) lo recalcula todo, para comparar.
const DIR_CACHE := "user://cache_piloto_v7"
var _clave_cache_v7 := ""

func _clave_cache() -> String:
	if _clave_cache_v7 == "":
		var partes := PackedStringArray()
		for ruta in ["res://laboratorios/piloto_v4/piloto_arte_v4.gd", "res://laboratorios/piloto_v5/piloto_arte_v5.gd", "res://laboratorios/piloto_v6/piloto_arte_v6.gd",
				"res://laboratorios/piloto_v7/piloto_arte_v7.gd", "res://mundo/terreno_3d.gd", (get_script() as Script).resource_path]:
			partes.append(FileAccess.get_md5(ruta))
		var letras := PackedStringArray()
		for z in _lado:
			for x in _lado:
				letras.append(_letra(Vector2i(x, z)) + str(Terreno3D.altura_en(Vector2i(x, z))))
		partes.append("".join(letras))
		partes.append("%s|%s|%s" % [_lado, S, ALTO])
		_clave_cache_v7 = "|".join(partes).md5_text()
	return _clave_cache_v7


func _usa_cache() -> bool:
	return not ("sin-cache" in OS.get_cmdline_user_args()) and not OS.has_environment("V7_SIN_CACHE")


func _calcular_alturas_v5() -> void:
	var ruta := "%s/relieve_%s.bin" % [DIR_CACHE, _clave_cache()]
	var total := _rejilla * _rejilla
	if _usa_cache() and FileAccess.file_exists(ruta):
		var f := FileAccess.open(ruta, FileAccess.READ)
		var datos: Variant = f.get_var()
		if datos is Array and (datos as Array).size() == 3 and (datos[0] as PackedFloat32Array).size() == total:
			_alturas_bajas_v5 = datos[0]
			_alturas_altas_v5 = datos[1]
			_agua_dist = datos[2]
			return
	super._calcular_alturas_v5()
	DirAccess.make_dir_recursive_absolute(DIR_CACHE)
	var g := FileAccess.open(ruta, FileAccess.WRITE)
	if g != null:
		g.store_var([_alturas_bajas_v5, _alturas_altas_v5, _agua_dist])


## Los parches del suelo continuo: un solo archivo con los vértices de todos. {} en un parche = vacío.
var _parches_cache: Dictionary = {}
var _parches_leidos := false
var _parches_nuevos := false

func _malla_parche(nivel_terreno: int, cx0: int, cz0: int) -> ArrayMesh:
	var ruta := "%s/parches_%s.bin" % [DIR_CACHE, _clave_cache()]
	if not _parches_leidos:
		_parches_leidos = true
		if _usa_cache() and FileAccess.file_exists(ruta):
			var datos: Variant = FileAccess.open(ruta, FileAccess.READ).get_var()
			if datos is Dictionary:
				_parches_cache = datos
	var nombre := "%d_%d_%d" % [nivel_terreno, cx0, cz0]
	if _parches_cache.has(nombre):
		var guardado: Variant = _parches_cache[nombre]
		if not (guardado is Array) or (guardado as Array).is_empty():
			return null
		var malla := ArrayMesh.new()
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, guardado)
		return malla
	var nueva := super._malla_parche(nivel_terreno, cx0, cz0)
	_parches_cache[nombre] = nueva.surface_get_arrays(0) if nueva != null else []
	_parches_nuevos = true
	return nueva


## Las zonas dependen además de dónde han caído árboles y rocas: entran en la clave.
func _imagen_zonas() -> Image:
	var firma := PackedStringArray()
	for a in _arboles:
		firma.append("%.3f,%.3f,%.3f" % [a.x, a.y, a.z])
	for r in _rocas:
		firma.append("%.3f,%.3f,%.3f" % [r.x, r.y, r.z])
	var ruta := "%s/zonas_%s.png" % [DIR_CACHE, (_clave_cache() + "|".join(firma)).md5_text()]
	if _usa_cache() and FileAccess.file_exists(ruta):
		var img := Image.load_from_file(ruta)
		if img != null and img.get_width() == _lado * PX_ZONAS:
			img.convert(Image.FORMAT_RGBA8)
			return img
	var nueva := super._imagen_zonas()
	DirAccess.make_dir_recursive_absolute(DIR_CACHE)
	nueva.save_png(ruta)
	return nueva


func _suelo_v4() -> void:
	super._suelo_v4()
	var codigo := _shader_v4.code
	var ancla := "// Manchas amplias cálidas y frías sobre la hierba."
	assert(codigo.contains(ancla))
	codigo = codigo.replace(ancla, """// V7: el prado es un color de la carta, con manchas amplias de tres verdes; sin el tejido fino del albedo anterior.
	vec3 v7_prado = mix(vec3(0.17, 0.30, 0.10), vec3(0.34, 0.42, 0.11), smoothstep(0.20, 0.80, vn.r * 0.8 + vf.g * 0.2));
	v7_prado = mix(v7_prado, vec3(0.44, 0.43, 0.13), smoothstep(0.60, 0.90, vn.g) * 0.5);
	col = mix(col, v7_prado * (0.95 + vf.b * 0.10), v4_h * 0.94);
	// Manchas amplias cálidas y frías sobre la hierba.""")
	# Tierra del sendero y limo de la ribera: más claros y cálidos (piedra y tierra nunca en gris neutro).
	var tierra := "v4_tierra *= 0.82 + 0.36 * vg.g;"
	assert(codigo.contains(tierra))
	codigo = codigo.replace(tierra, "v4_tierra = mix(v4_tierra, vec3(0.42, 0.28, 0.15), 0.65) * (0.88 + 0.24 * vg.g);")
	for par in [["float v4_senda = smoothstep(0.36, 0.58, v4_s);", "float v4_senda = smoothstep(0.50, 0.70, v4_s);"],
			["float v4_orla = smoothstep(0.18, 0.36, v4_s) * (1.0 - v4_senda);", "float v4_orla = smoothstep(0.26, 0.50, v4_s) * (1.0 - v4_senda);"]]:
		assert(codigo.contains(par[0]))
		codigo = codigo.replace(par[0], par[1])
	_shader_v4.code = codigo


func _v4_hierba() -> void:
	_registrar_monticulos(true)
	_hierba_v4 = load("res://laboratorios/piloto_v5/v5_hierba.gd").new()
	_hierba_v4.name = "HierbaV7"
	_hierba_v4.brillo = 1.0
	_hierba_v4.albedos_eow = false
	# Pie oscuro: la brizna se despega del prado (con el pie del color del suelo solo se veía la punta, como pintada).
	_hierba_v4.color_base = Color(0.20, 0.34, 0.10)
	_hierba_v4.color_punta = Color(0.50, 0.60, 0.17)
	_hierba_v4.atlas_tarjetas = ""
	_hierba_v4.densidad = 40.0
	_hierba_v4.flores_por_unidad = 0.0
	_hierba_v4.semilla = 512203
	_hierba_v4.casilla = S
	add_child(_hierba_v4)
	_hierba_v4.sembrar(Rect2(0, 0, _lado * S, _lado * S), ALTO, _peso_hierba_v4, true, _alto_hierba_v4)
	_hierba_v4.set_estado(Mundo3D.textura_estados(), _tex_pisado, S, float(_lado))
	_hierba_v4.poner_recibe_sombra(true)
	_hierba_v4.set_radio(4)
	# La hierba en sombra ha de oscurecer como el suelo que tiene debajo: recibe menos luz de ambiente (que es la del agua y no se toca).
	# Copia propia del shader: el de Hierba3D lo comparte el juego.
	var mm: ShaderMaterial = _hierba_v4.get("_mat_matojo")
	if mm != null and mm.shader != null and mm.shader.code.contains("void fragment() {"):
		var sh := Shader.new()
		sh.code = mm.shader.code.replace("void fragment() {", "void fragment() {\n\tAO = 0.80;\n\tAO_LIGHT_AFFECT = 0.0;")
		mm.shader = sh
	_hierba_v4.actualizar(_jugador.position, true)


## Briznas más largas que en V4-V6 (Pablo, 5/12: «parecen metidas en la textura del suelo»; medían 14 cm de mediana).
func _alto_hierba_v4(x: float, z: float) -> float:
	var p := Vector2(x, z)
	return lerpf(0.52, 1.10, _vruido(p / 3.4, 823)) * lerpf(0.50, 1.0, smoothstep(0.8, 3.2, _dist_senda(p)))


# ---------------------------------------------------------------------------------------------------------------------
#  Luz
# ---------------------------------------------------------------------------------------------------------------------

func _luz_tarde() -> void:
	super._luz_tarde()
	_sol_tarde.light_color = SOL_COLOR_V7
	_sol_tarde.light_energy = SOL_ENERGIA_V7
	_sol_tarde.light_angular_distance = 0.55
	_sol_tarde.shadow_blur = 1.1
	# El sol de siempre (el del agua) no ve las masas de dosel: sobre el agua no caen sombras que la base no tenía.
	_sol.shadow_caster_mask = _sol.shadow_caster_mask & ~CAPA_DOSEL


func _atmosfera() -> void:
	super._atmosfera()
	var dir: Vector3 = -Basis.from_euler(SOL_GIRO * PI / 180.0).z.normalized()
	# Un rayo por claro del recorrido, y otro sobre el cofre: señalan el siguiente sitio adonde ir.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d in [[8.6, 25.6, 2.2, 0.9], [11.0, 20.3, 2.0, 0.8], [12.5, 16.2, 1.9, 0.8], [14.8, 11.3, 2.2, 0.9], [15.0, 5.6, 2.6, 1.0], [5.6, 11.5, 1.5, 1.0], [21.0, 19.7, 1.8, 0.7], [19.5, 25.4, 1.9, 0.7], [24.0, 6.9, 1.9, 0.8], [6.0, 17.6, 1.5, 0.6]]:
		var pie2 := Vector2(d[0], d[1]) * S
		var pie := Vector3(pie2.x, _y_suelo(pie2) - 0.3, pie2.y)
		var arriba := pie - dir * _rng.randf_range(15.0, 19.0)
		var semilla := _rng.randf()
		for giro in 3:
			var eje := Vector3.UP.rotated(dir, PI * float(giro) / 3.0 + semilla)
			var lado := dir.cross(eje).normalized() * float(d[2]) * 0.5
			var normal := lado.cross(dir).normalized()
			for v in [[arriba - lado, Vector2(0, 0)], [arriba + lado, Vector2(1, 0)], [pie + lado, Vector2(1, 1)], [arriba - lado, Vector2(0, 0)], [pie + lado, Vector2(1, 1)], [pie - lado, Vector2(0, 1)]]:
				st.set_normal(normal)
				st.set_uv(v[1])
				st.set_color(Color(semilla, float(d[3]), 0.0))
				st.add_vertex(v[0])
	var rayos := MeshInstance3D.new()
	rayos.name = "RayosDeLosClarosV7"
	rayos.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://laboratorios/piloto_v4/v4_rayo.gdshader")
	mat.set_shader_parameter("ruido", _tex_ruido)
	mat.set_shader_parameter("color", Color(1.0, 0.82, 0.50))
	mat.set_shader_parameter("fuerza", 0.20)
	rayos.material_override = mat
	rayos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_atm.add_child(rayos)
	# Lucecitas de las plantas luminosas y del cofre: el color reservado, a pequeña escala.
	for p in _brillos:
		var l := OmniLight3D.new()
		l.light_color = Color(0.35, 0.95, 0.78)
		l.light_energy = 0.6
		l.omni_range = 2.4
		l.omni_attenuation = 1.6
		l.position = p
		_atm.add_child(l)
	var qc := COFRE * S
	var oro := OmniLight3D.new()
	oro.light_color = Color(1.0, 0.80, 0.42)
	oro.light_energy = 1.4
	oro.omni_range = 3.2
	oro.position = Vector3(qc.x, _y_suelo(qc) + 1.0, qc.y)
	_atm.add_child(oro)
	_luz_cofre = oro
	# El cofre se abre al llegar a él (la recompensa del rodeo por el puente). Usa el cofre del juego (Cofre3D); no da botín: es el piloto de arte.
	var reloj := Timer.new()
	reloj.name = "VigiaDelCofreV7"
	reloj.wait_time = 0.2
	reloj.autostart = true
	reloj.timeout.connect(_vigilar_cofre)
	add_child(reloj)
	# El brasero encendido: brasa que alumbra el corro de sillares y chispas que suben. Es el punto cálido del claro de combate.
	var qb := BRASERO * S
	var yb := _y_suelo(qb)
	var brasa := OmniLight3D.new()
	brasa.name = "BrasaV7"
	brasa.light_color = Color(1.0, 0.50, 0.18)
	brasa.light_energy = 2.6
	brasa.omni_range = 5.5
	brasa.omni_attenuation = 1.4
	brasa.position = Vector3(qb.x, yb + 1.15, qb.y)
	_atm.add_child(brasa)
	var chispas := GPUParticles3D.new()
	chispas.name = "ChispasDelBrasero"
	chispas.amount = 26
	chispas.lifetime = 2.6
	chispas.preprocess = 2.6
	chispas.position = Vector3(qb.x, yb + 0.95, qb.y)
	chispas.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 6, 4))
	var pc := ParticleProcessMaterial.new()
	pc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pc.emission_sphere_radius = 0.22
	pc.direction = Vector3.UP
	pc.spread = 16.0
	pc.initial_velocity_min = 0.5
	pc.initial_velocity_max = 1.2
	pc.gravity = Vector3(0.0, 0.25, 0.0)
	pc.turbulence_enabled = true
	pc.turbulence_noise_strength = 0.5
	pc.scale_min = 0.5
	pc.scale_max = 1.3
	var cb := Curve.new()
	cb.add_point(Vector2(0.0, 0.0))
	cb.add_point(Vector2(0.1, 1.0))
	cb.add_point(Vector2(1.0, 0.0))
	var ctb := CurveTexture.new()
	ctb.curve = cb
	pc.alpha_curve = ctb
	chispas.process_material = pc
	var qch := QuadMesh.new()
	qch.size = Vector2(0.07, 0.07)
	var mch := StandardMaterial3D.new()
	mch.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mch.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mch.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mch.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mch.vertex_color_use_as_albedo = true
	mch.albedo_color = Color(3.0, 1.3, 0.35, 1.0)
	mch.albedo_texture = _textura_punto()
	qch.material = mch
	chispas.draw_pass_1 = qch
	_atm.add_child(chispas)
	# Columna de motas que sube del altar: se ve desde el puente, por encima del muro de la terraza.
	var centro := ALTAR * S + Vector2(0.0, -0.6)
	var columna := GPUParticles3D.new()
	columna.name = "ColumnaDelAltar"
	columna.amount = 70
	columna.lifetime = 6.0
	columna.preprocess = 6.0
	columna.position = Vector3(centro.x, ALTO + 2.0 * Terreno3D.ALTO_NIVEL + 0.8, centro.y)
	columna.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 12, 8))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 1.2
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.3
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.0))
	curva.add_point(Vector2(0.15, 1.0))
	curva.add_point(Vector2(0.7, 0.8))
	curva.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = curva
	pm.alpha_curve = ct
	columna.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.10, 0.10)
	var mq := StandardMaterial3D.new()
	mq.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mq.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mq.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mq.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mq.vertex_color_use_as_albedo = true
	mq.albedo_color = Color(0.8, 2.8, 2.2, 1.0)
	mq.albedo_texture = _textura_punto()
	q.material = mq
	columna.draw_pass_1 = q
	_atm.add_child(columna)
	# Hojas que caen en los claros del recorrido.
	var hojas := GPUParticles3D.new()
	hojas.name = "HojasQueCaen"
	hojas.amount = 46
	hojas.lifetime = 9.0
	hojas.preprocess = 9.0
	hojas.position = Vector3(HOJAS_CENTRO.x * S, ALTO + 7.0, HOJAS_CENTRO.y * S)
	hojas.visibility_aabb = AABB(Vector3(-16, -9, -22), Vector3(32, 12, 44))
	var ph := ParticleProcessMaterial.new()
	ph.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	ph.emission_box_extents = Vector3(9.0, 0.5, 18.0)
	ph.direction = Vector3(0.5, -1.0, 0.2)
	ph.spread = 25.0
	ph.initial_velocity_min = 0.5
	ph.initial_velocity_max = 0.9
	ph.gravity = Vector3(0.0, -0.12, 0.0)
	ph.angular_velocity_min = -160.0
	ph.angular_velocity_max = 160.0
	ph.turbulence_enabled = true
	ph.turbulence_noise_strength = 0.6
	ph.alpha_curve = ct
	hojas.process_material = ph
	var qh := QuadMesh.new()
	qh.size = Vector2(0.13, 0.08)
	var mh := StandardMaterial3D.new()
	mh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mh.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mh.vertex_color_use_as_albedo = true
	mh.albedo_color = Color(0.95, 0.66, 0.20, 0.9)
	mh.albedo_texture = _textura_punto()
	mh.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mh.distance_fade_min_distance = 1.5
	mh.distance_fade_max_distance = 3.5
	qh.material = mh
	hojas.draw_pass_1 = qh
	_atm.add_child(hojas)


func _vigilar_cofre() -> void:
	if _cofre_v7 == null or not is_instance_valid(_cofre_v7) or _jugador == null or not _cofre_v7.is_visible_in_tree():
		return
	if _jugador.global_position.distance_to(_cofre_v7.global_position) > 1.5:
		return
	var c := Cofre3D.en(_cofre_v7)
	if c == null or not c.abrir():
		return
	if _luz_cofre != null:
		var tw := create_tween()
		tw.tween_property(_luz_cofre, "light_energy", 0.25, 2.5)


func _aplicar_luz(si: bool) -> void:
	super._aplicar_luz(si)
	if si:
		_env.fog_light_color = Color(BRUMA_V7.x, BRUMA_V7.y, BRUMA_V7.z)
		_env.fog_density = 0.50
		_env.fog_depth_begin = 20.0
		_env.fog_depth_end = 80.0


## Estilo común en lo que no monta el vestido del piloto: puente, brasero, seto, escombros y cofre del juego (piezas de Meshy con su material).
## Se pone como material de superficie y se quita al apagar el piloto. El agua y su lecho no se tocan.
var _estilo_puestos: Array = []

func _estilo_decorado(si: bool) -> void:
	for par in _estilo_puestos:
		if is_instance_valid(par[0]):
			(par[0] as MeshInstance3D).set_surface_override_material(par[1], par[2])
	_estilo_puestos.clear()
	if not si or not ESTILO_PILOTO:
		return
	var raices: Array = []
	for nombre in ["Decorado", "ArteEntorno"]:
		if has_node(nombre):
			raices.append(get_node(nombre))
	if _cofre_v7 != null and is_instance_valid(_cofre_v7):
		raices.append(_cofre_v7)
	for raiz in raices:
		for obj in raiz.find_children("*", "MeshInstance3D", true, false):
			var mi := obj as MeshInstance3D
			if mi.mesh == null or mi.mesh.resource_name == "":
				continue
			for i in mi.mesh.get_surface_count():
				var original := mi.get_active_material(i)
				if original == null or ESTILO.intocable(original):
					continue
				var comun: Material = ESTILO.material(original, mi.mesh.resource_name, mi, null)
				if comun is ShaderMaterial and not comun.has_meta("v7"):
					comun.set_meta("v7", true)
					_poner_luz_material(comun)
				_estilo_puestos.append([mi, i, mi.get_surface_override_material(i)])
				mi.set_surface_override_material(i, comun)


func poner_piloto(si: bool) -> void:
	super.poner_piloto(si)
	_estilo_decorado(si)
	if si:
		_mat_suelo.set_shader_parameter("relieve_hierba_tex", 0.035)
		_mat_suelo.set_shader_parameter("relieve_hierba_k", 0.045)
		_mat_suelo.set_shader_parameter("v4_sombra", SOMBRA_SUELO_V7)
		# Fuera el relieve de tejido de tierra y arena: superficies amplias y tranquilas.
		for k in ["relieve_tierra_tex", "relieve_arena_tex", "relieve_arena_k"]:
			_mat_suelo.set_shader_parameter(k, 0.12)
		_mat_suelo.set_shader_parameter("rugosidad", 0.22)
	if _rotulo_v4 != null:
		_rotulo_v4.text = ("PILOTO DE ARTE V7 · bosque de tarde dorada" if si else "BASE · laboratorio sin vestir") + "\nCtrl+F1 comparar · Ctrl+1..7 visitar · Ins cámara · Esc cursor"
