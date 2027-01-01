extends "res://presentacion/camara_perspectiva_3d.gd"
## TERRA FINA, LA MOURINDADE (fase 1, 30/12/2026; barrio bajo, 31/12/2026): la ciudad de la maqueta de Codex andando con la jugadora y la
## cámara A, sin carga ni corte: plaza alta, las dos escaleras, terraza baja y puente bajo. Escena: escenas/PrototipoTerraFinaPlaza.tscn
## (tools\probar_terrafina_plaza.cmd).
##
##   · lo pisable  = mundo/datos_nivel/mapas/TerraFinaPlaza.txt, más las barreras de `_cerrar_atrezo` y `_cerrar_barrio_bajo`;
##   · las alturas = las que mide el exportador sobre la geometría (puentes, escaleras, terraza), en `Terreno3D.perfil_relieve`;
##   · lo que se ve = arte/terra_fina_pueblo/mourindade_{plaza,baja,fondo,cierre}.scn (herramientas/terra_fina_codex/exportar.py);
##   · lo que tapa a Mid (casas y rocas del talud, toldos, galerías del sur) se vuelve translúcido a su alrededor (`Ocluso3D`);
##   · el suelo del juego no se dibuja aquí: los estados (mojado, quemado, helado) se pintan en una lámina propia sobre el empedrado.
##
## El río de abajo es solo imagen: no es agua del juego.

const CARPETA := "res://arte/terra_fina_pueblo/"
## La maqueta está hecha para una Mid de unos 2,2 m (puertas de 2,75 m), igual que el interior de la casa: 1/2,2, uniforme en los tres ejes.
const ESCALA := 1.0 / 2.2
## Altura del empedrado de la plaza alta en la maqueta.
const PISO_MAQUETA := 4.68
## Lo más bajo que se pisa (la terraza de abajo): queda a ras del suelo del juego (ALTO) y el resto sube con `_relieve`. No puede quedar
## nada andable por debajo: el juego no deja pasar a una casilla cuyo suelo esté más alto que los pies.
const PISO_BASE := -0.05
## Dónde cae el (0, 0) de la maqueta: x = 0 (el río) en el centro de la columna 6, y z = -5 (el puente) en el centro de la fila 5.
const ORIGEN := Vector3(6.5 * S, ALTO - PISO_BASE * ESCALA, 5.5 * S + 5.0 * ESCALA)
## Lo que se ve en cada borde del empedrado (maqueta): cara de las barandas del río, fachadas, borde sur, extremos y pretiles del puente.
const CARA_BARANDA := 3.66
const FACHADAS_Z := -10.9
const BORDE_SUR_Z := -1.35
const EXTREMO_X := 20.7
const PRETIL := 1.95
## Barrio bajo: las escaleras van entre la baranda del río y su muro (|x|), y bajan de BORDE_SUR_Z al pie de las casas del talud; la
## terraza llega hasta la baranda del sur y, por los lados, hasta las escaleras de las galerías. BOCA_X = donde empieza el túnel cerrado.
const MURO_ESCALERA_X := 7.0
const PIE_TALUD_Z := 6.0
const BARANDA_SUR_Z := 19.05
const EXTREMO_BAJO_X := 19.9
const PUENTE_BAJO_Z := 10.0
const BOCA_X := 19.0
## A cuánto llega el centro de Mid de cada uno (u). La barrera para a `MARGEN_HUELLA` de su línea, así que la línea va esa diferencia por fuera.
const ARRIMO := 0.1
const METE := (Terreno3D.MARGEN_HUELLA - ARRIMO) / ESCALA
## Delante de la Casa de Mid (maqueta).
const INICIO_MAQUETA := Vector2(-11.45, -9.4)
## Donde se aparece al salir de la casa.
const SALIDA_DE_CASA := Vector2(-11.45, -9.3)
## La puerta: a partir de esta z (hacia el norte) se entra.
const PUERTA_MID := Vector2(-11.45, -9.95)
## «Subida a Terra Fina», el marco de la fachada norte: a partir de esta z se sube al valle; al bajar de él se aparece delante.
const PUERTA_VALLE := Vector2(6.0, -10.2)
const LLEGADA_DEL_VALLE := Vector2(6.0, -9.1)
const Comun := preload("res://escenas/terra_fina_comun.gd")
const COLOR_FONDO := Color(0.030, 0.043, 0.085)
const COLOR_FAROL := Color(1.0, 0.66, 0.32)

## Para las capturas: sin la roca, la cascada ni la galería.
@export var con_fondo: bool = true
## Terra Fina es de antes del Canouro: Mid no lleva el Brazal en el antebrazo, ni hay guardia, hasta tenerlo en la mochila (`Guardia._activa`).
var pide_brazal := true
## En la ciudad no se lanzan hechizos (`Lanzador3D.sin_hechizos`): ni teclas, ni libro de hechizos, ni sus huecos en pantalla.
var sin_hechizos := true
## Dónde cae el (0, 0) de la maqueta en ESTE nivel: `ORIGEN` en la plaza suelta; Terra Fina entera (terra_fina_unida.gd) la desplaza.
var origen: Vector3 = ORIGEN

var _raiz_tf: Node3D
var _perfil := PackedVector2Array()
var _perfil_bajo := PackedVector2Array()
var _perfil_escalera := PackedVector2Array()
var _suelo_bajo := 0.0
var _fundidos: Dictionary = {}       ## material de la maqueta -> su versión que se abre alrededor de la jugadora
var _abribles: Array[Dictionary] = []  ## cada trozo de la maqueta con su caja y sus materiales que se abren
var _cerrados: Dictionary = {}       ## material -> su versión con solo el bloque extra (los trozos de `_lleva_corte`)
var _sombreadores_cerrados: Dictionary = {}  ## código -> Shader, para no compilar uno por material
var _mat_estados: ShaderMaterial
var _llega_de_la_casa := false
var _llega_del_valle := false
## Lo que se abre alrededor de ella (u), con margen.
const HOLGURA_ABRIR := 2.6


func _ready() -> void:
	Comun.dar_de_alta()
	_llega_de_la_casa = Niveles.entrada_pendiente == "casa_mid"
	_llega_del_valle = Niveles.entrada_pendiente == "valle"
	if _llega_de_la_casa or _llega_del_valle:
		Comun.sin_resumen()
	super._ready()
	_ocultar_dibujo_del_juego()
	_montar_maqueta()
	_cerrar_atrezo()
	_cerrar_barrio_bajo()
	_montar_estados()
	_montar_luces()
	_montar_paredes()
	_montar_puerta()
	_colocar_jugadora(INICIO_MAQUETA)
	_hud_oculto = true      # el texto de laboratorio de la cámara A no sale en este nivel


func _exit_tree() -> void:
	Terreno3D.perfil_relieve = Callable()
	Terreno3D.jambas.clear()
	super._exit_tree()


func _process(delta: float) -> void:
	super._process(delta)
	_abrir_lo_que_tapa()
	if _mat_estados != null and _mat_suelo != null:
		_mat_estados.set_shader_parameter("estado_juego", _mat_suelo.get_shader_parameter("estado_juego"))
	# El viaje ya ha puesto a la jugadora en el centro de la casilla de la entrada: se arrima a la puerta, aún con la pantalla en negro.
	if (_llega_de_la_casa or _llega_del_valle) and Niveles.entrada_pendiente == "" and _jugador != null:
		var delante := LLEGADA_DEL_VALLE if _llega_del_valle else SALIDA_DE_CASA
		_llega_de_la_casa = false
		_llega_del_valle = false
		_montar_ambiente()      # el viaje acaba de reponer la luz de la zona
		Comun.llegar(self, punto_maqueta(delante.x, delante.y), Vector3(0.0, 0.0, 1.0))
		_pies_suave = punto_maqueta(delante.x, delante.y)
		_camara_salto = true


## Coordenadas de la maqueta (x, z) → punto del mundo del juego, a ras de la plaza.
func punto_maqueta(x: float, z: float) -> Vector3:
	return Vector3(origen.x + x * ESCALA, ALTO, origen.z + z * ESCALA)


## La maqueta del juego dibuja suelo, muros, adornos y el borde de lo que no se pisa (paredes de precipicio a lo largo del «barranco») a
## partir de las letras: aquí todo eso lo pone la maqueta de Codex.
func _ocultar_dibujo_del_juego() -> void:
	_props.visible = false
	for hijo in get_children():
		_ocultar_si_es_del_juego(hijo)
	child_entered_tree.connect(_ocultar_si_es_del_juego, CONNECT_DEFERRED)


func _ocultar_si_es_del_juego(hijo: Node) -> void:
	var nombre := String(hijo.name)
	if hijo is MultiMeshInstance3D or (hijo is Node3D and (nombre == "Precipicio" or nombre == "Hierba" or nombre.begins_with("Bordes"))):
		(hijo as Node3D).visible = false


func _montar_maqueta() -> void:
	_raiz_tf = Node3D.new()
	_raiz_tf.name = "Mourindade"
	_raiz_tf.position = origen
	_raiz_tf.scale = Vector3.ONE * ESCALA
	add_child(_raiz_tf)
	var plaza := (load(CARPETA + "mourindade_plaza.scn") as PackedScene).instantiate() as Node3D
	_raiz_tf.add_child(plaza)
	var baja := (load(CARPETA + "mourindade_baja.scn") as PackedScene).instantiate() as Node3D
	_raiz_tf.add_child(baja)
	var cierre := (load(CARPETA + "mourindade_cierre.scn") as PackedScene).instantiate() as Node3D
	_raiz_tf.add_child(cierre)
	if con_fondo:
		_raiz_tf.add_child((load(CARPETA + "mourindade_fondo.scn") as PackedScene).instantiate())
	_perfil = plaza.get_meta("puente_perfil", PackedVector2Array())
	_perfil_bajo = baja.get_meta("puente_perfil", PackedVector2Array())
	_perfil_escalera = baja.get_meta("escalera_perfil", PackedVector2Array())
	_suelo_bajo = float(baja.get_meta("suelo_bajo", 0.0))
	Terreno3D.perfil_relieve = _relieve
	Ocluso3D.preparar()
	_hacer_fundible(_raiz_tf)
	for barrio: Node3D in [plaza, baja]:
		for ap: AnimationPlayer in barrio.find_children("*", "AnimationPlayer", true, false):
			for clip in ap.get_animation_list():
				if "idle" in clip.to_lower():
					ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
					ap.play(clip)
					break


## Lo que puede quedar entre la cámara y Mid se abre alrededor de ella, igual que los árboles y las paredes del juego (`Ocluso3D`).
func _hacer_fundible(nodo: Node) -> void:
	_abribles.clear()
	for mi: MeshInstance3D in nodo.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.find_parent("Vecino_*") != null:
			continue
		var abiertos: Array[Material] = []
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s)
			if mat != null and not _fundidos.has(mat):
				_fundidos[mat] = _fundible(mat)
			abiertos.append(_fundidos.get(mat))
		var trozo := {"mi": mi, "caja": mi.global_transform * mi.get_aabb(), "abiertos": abiertos, "abierto": false}
		if _lleva_corte(trozo["caja"]):
			trozo["cerrados"] = _poner_cerrados(mi)
		_abribles.append(trozo)


## Ganchos para el nivel que hereda (Terra Fina entera corta la maqueta por encima de su escalera): qué trozos llevan el bloque extra
## también cuando están cerrados, las funciones GLSL que usa y el bloque que va al principio de `fragment`. Aquí, nada.
func _lleva_corte(_caja_mundo: AABB) -> bool:
	return false


func _funciones_extra() -> String:
	return ""


func _bloque_extra() -> String:
	return ""


## Pone en cada superficie de `mi` su material con el bloque extra y los devuelve.
func _poner_cerrados(mi: MeshInstance3D) -> Array[Material]:
	var cerrados: Array[Material] = []
	for s in mi.mesh.get_surface_count():
		var mat := mi.mesh.surface_get_material(s)
		if mat != null and not _cerrados.has(mat):
			_cerrados[mat] = _fundible(mat, true)
			if _cerrados[mat] == mat:
				push_warning("Terra Fina: el material «%s» de %s no admite el bloque extra" % [mat.resource_name, mi.name])
		cerrados.append(_cerrados.get(mat))
		mi.set_surface_override_material(s, cerrados[s])
	return cerrados


## El material que se abre descarta píxeles, y eso cuesta gráfica en toda la pantalla: solo lo llevan los trozos que pueden quedar entre
## la cámara y ella (o pegados a la cámara); el resto se dibuja con el suyo.
func _abrir_lo_que_tapa() -> void:
	var camara := get_viewport().get_camera_3d()
	if camara == null or _jugador == null:
		return
	var ojo := camara.global_position
	var pecho: Vector3 = _jugador.position + Vector3(0.0, 0.8, 0.0)
	for trozo: Dictionary in _abribles:
		var caja: AABB = (trozo["caja"] as AABB).grow(HOLGURA_ABRIR)
		var tapa: bool = caja.has_point(ojo) or ((trozo["caja"] as AABB).end.y > pecho.y - 0.3 and caja.intersects_segment(ojo, pecho) != null)
		if tapa == trozo["abierto"]:
			continue
		trozo["abierto"] = tapa
		var mi: MeshInstance3D = trozo["mi"]
		var abiertos: Array[Material] = trozo["abiertos"]
		var cerrados: Array = trozo.get("cerrados", [])
		for s in abiertos.size():
			var cerrado: Material = null if cerrados.is_empty() else cerrados[s]
			mi.set_surface_override_material(s, abiertos[s] if tapa else cerrado)


## El material de la maqueta con un recorte en trama añadido: alrededor de la jugadora, lo que está delante de ella y por encima de sus
## rodillas; y lo pegado a la cámara. Los suelos (caras hacia arriba a la altura de la plaza o por debajo) no se recortan nunca. Los
## materiales normales pasan por el común del juego (`Ocluso3D.convertir`) pero sin su luz ni su recorte, para que se vean como antes.
## Con `solo_extra` no se añade la trama: solo el bloque del nivel (`_bloque_extra`).
func _fundible(mat: Material, solo_extra := false) -> Material:
	var base_mat := mat
	if mat is BaseMaterial3D:
		base_mat = Ocluso3D.convertir(mat)
	if not (base_mat is ShaderMaterial):
		return mat
	var codigo := (base_mat as ShaderMaterial).shader.code
	var del_comun := codigo.contains("uniform vec4 oc_jugador;")
	if del_comun:
		codigo = codigo.replace("if (oc_jugador.w > 0.0 && !IN_SHADOW_PASS) {", "if (false) {")
		# Ni el ajuste de color de las piezas del bosque (Albedos3D): lo que se abre cambiaba de tono al acercarse Mid.
		codigo = codigo.replace("ta.rgb = albedos_eow(tex_albedo, ta.rgb);", "")
		var luz := codigo.find("void light()")
		if luz >= 0:
			codigo = codigo.substr(0, luz)
	var cabeza := RegEx.create_from_string("void\\s+fragment\\s*\\(\\s*\\)\\s*\\{").search(codigo)
	if cabeza == null:
		return mat
	var recorte := """
	if (!IN_SHADOW_PASS) {
		float tf_trama = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (smoothstep(1.2, 2.4, -VERTEX.z) < tf_trama) {
			discard;
		}
		if (oc_jugador.w > 0.0) {
			vec3 tf_p = (VIEW_MATRIX * vec4(oc_jugador.xyz, 1.0)).xyz;
			float tf_d = length(VERTEX.xy * (tf_p.z / VERTEX.z) - tf_p.xy);
			float tf_y = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y;
			vec3 tf_w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
			// Suelo: lo que mira hacia arriba y queda a sus pies, y los peldaños de las dos escaleras enteros (si no, se agujerean).
			bool tf_escalera = tf_y < %.3f && tf_w.z > %.3f && tf_w.z < %.3f && (abs(tf_w.x - (%.3f)) < %.3f || abs(tf_w.x - (%.3f)) < %.3f);
			bool tf_suelo = (tf_y < oc_jugador.y + 0.3 || tf_escalera) && (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y > 0.6;
			if (!tf_suelo && tf_y > oc_jugador.y - 0.3 && (-VERTEX.z) < (-tf_p.z - 0.5) && tf_d < oc_jugador.w) {
				if (mix(0.12, 1.0, smoothstep(oc_jugador.w * 0.55, oc_jugador.w, tf_d)) < tf_trama) {
					discard;
				}
			}
		}
	}
""" % [origen.y + PISO_MAQUETA * ESCALA + 0.12, punto_maqueta(0.0, -1.5).z, punto_maqueta(0.0, 5.8).z,
		punto_maqueta(-5.46, 0.0).x, 1.6 * ESCALA, punto_maqueta(5.46, 0.0).x, 1.6 * ESCALA]
	var declara := "" if del_comun else "global uniform vec4 oc_jugador;\n"
	if solo_extra:
		declara = ""
		recorte = ""
	var entero := codigo.substr(0, cabeza.get_start()) + declara + _funciones_extra() + cabeza.get_string() + _bloque_extra() + recorte \
		+ codigo.substr(cabeza.get_end())
	var shader: Shader = _sombreadores_cerrados.get(entero) if solo_extra else null
	if shader == null:
		shader = Shader.new()
		shader.code = entero
		if solo_extra:
			_sombreadores_cerrados[entero] = shader
	var nuevo := base_mat.duplicate() as ShaderMaterial
	nuevo.shader = shader
	return nuevo


## Altura que pisa la jugadora respecto a la plaza, en unidades del juego: puente alto, escaleras, terraza baja y puente bajo.
func _relieve(p: Vector3) -> float:
	var x := (p.x - origen.x) / ESCALA
	var z := (p.z - origen.z) / ESCALA
	var y := PISO_MAQUETA
	if z <= BORDE_SUR_Z:
		if z > -7.2 and z < -2.8:
			y = _en_puente(_perfil, x, PISO_MAQUETA)
	elif z < PIE_TALUD_Z - 0.1 and not _perfil_escalera.is_empty():
		y = _en_perfil(_perfil_escalera, z)
	else:
		y = _suelo_bajo
		if absf(z - PUENTE_BAJO_Z) < 2.2:
			y = _en_puente(_perfil_bajo, x, _suelo_bajo)
	return (y - PISO_BASE) * ESCALA


## La cara de arriba del puente; desde la orilla (|x| >= 3) manda lo que quede más alto, puente o empedrado.
func _en_puente(perfil: PackedVector2Array, x: float, orilla: float) -> float:
	if perfil.size() < 2 or x <= perfil[0].x or x >= perfil[perfil.size() - 1].x:
		return orilla
	var y := _en_perfil(perfil, x)
	return maxf(y, orilla) if absf(x) >= 3.0 else y


func _en_perfil(perfil: PackedVector2Array, t: float) -> float:
	if t <= perfil[0].x:
		return perfil[0].y
	for i in range(perfil.size() - 1):
		if t <= perfil[i + 1].x:
			return lerpf(perfil[i].y, perfil[i + 1].y, inverse_lerp(perfil[i].x, perfil[i + 1].x, t))
	return perfil[perfil.size() - 1].y


## Lo que se ve y no se atraviesa, en coordenadas de la maqueta. Son círculos que solo frenan a la jugadora (`Terreno3D.jambas`):
## los hechizos les pasan por encima.
func _cerrar_atrezo() -> void:
	var rio := CARA_BARANDA - METE
	var norte := FACHADAS_Z - METE
	var sur := BORDE_SUR_Z + METE
	var fin := EXTREMO_X + METE
	var pretil := PRETIL + METE
	for lado: float in [-1.0, 1.0]:
		# Barandas del río, de las fachadas a la baranda del sur, cortadas en los dos puentes; y los pretiles de estos.
		var bajo_n := PUENTE_BAJO_Z - pretil
		var bajo_s := PUENTE_BAJO_Z + pretil
		_barrera(Vector2(lado * rio, norte), Vector2(lado * rio, -5.0 - pretil), 0.0)
		_barrera(Vector2(lado * rio, -5.0 + pretil), Vector2(lado * rio, bajo_n), 0.0)
		_barrera(Vector2(lado * rio, bajo_s), Vector2(lado * rio, BARANDA_SUR_Z + METE), 0.0)
		_barrera(Vector2(-rio, -5.0 + lado * pretil), Vector2(rio, -5.0 + lado * pretil), 0.0)
		_barrera(Vector2(-rio, PUENTE_BAJO_Z + lado * pretil), Vector2(rio, PUENTE_BAJO_Z + lado * pretil), 0.0)
		# La piedra que sobresale en la esquina nordeste de cada puente (30 cm sobre el piso: se pisaría por dentro).
		var centro := -5.0 if lado < 0.0 else PUENTE_BAJO_Z
		_barrera(Vector2(2.1, centro - 1.65), Vector2(2.4, centro - 1.65), 0.1)
		# Fachadas, borde sur (fuera de las escaleras) y los dos extremos con sus escaleras a la galería.
		var muro := MURO_ESCALERA_X + METE
		_barrera(Vector2(lado * rio, norte), Vector2(lado * fin, norte), 0.0)
		_barrera(Vector2(lado * muro, sur), Vector2(lado * fin, sur), 0.0)
		_barrera(Vector2(lado * fin, norte), Vector2(lado * fin, sur), 0.0)
		# Barril, caja y el poste con su farol.
		_barrera(Vector2(lado * 19.4, -8.6), Vector2(lado * 19.4, -8.6), 0.5)
		_barrera(Vector2(lado * 20.5, -8.75), Vector2(lado * 20.5, -8.75), 0.5)
		_barrera(Vector2(lado * 17.84, -7.67), Vector2(lado * 17.84, -7.67), 0.13)
	# Sillares, sillar del trisquel, forja, telares y cesto.
	for x: float in [-16.0, -8.0]:
		_barrera(Vector2(x - 0.95, -7.8), Vector2(x + 0.95, -7.8), 0.17)
	_barrera(Vector2(-12.0, -5.0), Vector2(-12.0, -5.0), 0.56)
	_barrera(Vector2(-20.4, -1.9), Vector2(-18.3, -1.9), 0.91)
	for x: float in [9.0, 15.0]:
		_barrera(Vector2(x - 0.95, -7.0), Vector2(x + 0.95, -7.0), 0.08)
	_barrera(Vector2(-15.0, -4.0), Vector2(-15.0, -4.0), 0.36)
	# Los vecinos de adorno.
	for v: Node in _raiz_tf.find_children("Vecino_*", "Node3D", true, false):
		var p := (v as Node3D).position
		_barrera(Vector2(p.x, p.z), Vector2(p.x, p.z), 0.33)


## El barrio bajo: muro de las escaleras, pie del talud, baranda del sur, extremos, puestos, hogar común, bancos y la boca cerrada.
func _cerrar_barrio_bajo() -> void:
	var muro := MURO_ESCALERA_X + METE
	var pie := PIE_TALUD_Z - METE
	var fondo := BARANDA_SUR_Z + METE
	var fin := EXTREMO_BAJO_X + METE
	for lado: float in [-1.0, 1.0]:
		_barrera(Vector2(lado * muro, BORDE_SUR_Z + METE), Vector2(lado * muro, pie), 0.0)
		_barrera(Vector2(lado * muro, pie), Vector2(lado * fin, pie), 0.0)
		_barrera(Vector2(lado * fin, pie), Vector2(lado * fin, fondo), 0.0)
		_barrera(Vector2(lado * (CARA_BARANDA - METE), fondo), Vector2(lado * fin, fondo), 0.0)
		# Los dos bancos largos del hogar común, a los lados del fuego.
		_barrera(Vector2(-12.0 + lado * 3.1, 8.9), Vector2(-12.0 + lado * 3.1, 11.1), 0.28)
	# La lumbre y el cajón de leña.
	_barrera(Vector2(-12.0, 10.0), Vector2(-12.0, 10.0), 1.4)
	_barrera(Vector2(-14.74, 7.94), Vector2(-14.74, 7.94), 0.6)
	# Los tres puestos del mercado, con sus cajas y cestos delante.
	for x: float in [8.78, 12.88, 16.98]:
		_barrera(Vector2(x - 0.9, 8.2), Vector2(x + 0.9, 8.2), 0.95)
		_barrera(Vector2(x - 1.5, 9.3), Vector2(x + 1.3, 9.3), 0.35)
	# La boca del Túnel de los custodios, cerrada.
	_barrera(Vector2(BOCA_X + METE, pie), Vector2(BOCA_X + METE, 9.45 - METE), 0.0)
	_barrera(Vector2(BOCA_X + METE, 9.45 - METE), Vector2(fin, 9.45 - METE), 0.0)


## Tramo de `a` a `b` con radio `r`, todo en metros de la maqueta.
func _barrera(a: Vector2, b: Vector2, r: float) -> void:
	Comun.barrera(punto_maqueta(a.x, a.y), punto_maqueta(b.x, b.y), r * ESCALA)


## Lámina de estados sobre el empedrado.
func _montar_estados() -> void:
	var lamina := Comun.lamina_estados(_lado, S, ALTO, _relieve)
	_mat_estados = lamina.material_override
	add_child(lamina)


## La puerta de la Casa de Mid y la subida al valle: se entra andando hasta ellas (o con E).
func _montar_puerta() -> void:
	var puerta := Comun.Puerta.new()
	puerta.name = "PuertaCasaMid"
	puerta.nivel_raiz = self
	puerta.salida = "a_casa"
	puerta.dentro = func(p: Vector3) -> bool:
		var m := Vector2((p.x - origen.x) / ESCALA, (p.z - origen.z) / ESCALA)
		return absf(m.x - PUERTA_MID.x) < 0.75 and m.y < PUERTA_MID.y
	add_child(puerta)
	var subida := Comun.Puerta.new()
	subida.name = "PuertaValle"
	subida.nivel_raiz = self
	subida.salida = "a_valle"
	subida.dentro = func(p: Vector3) -> bool:
		var m := Vector2((p.x - origen.x) / ESCALA, (p.z - origen.z) / ESCALA)
		return absf(m.x - PUERTA_VALLE.x) < 0.7 and m.y < PUERTA_VALLE.y
	add_child(subida)


## Cueva de noche: fondo azul oscuro y la luz la ponen los faroles. Las energías de la maqueta son del render de compatibilidad.
func _montar_ambiente() -> void:
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = COLOR_FONDO
	_env.ambient_light_color = Color(0.42, 0.52, 0.80)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_energy = 0.34
	_env.tonemap_exposure = 0.78
	_sol.light_color = Color(0.55, 0.68, 1.0)
	_sol.light_energy = 0.12


func _montar_luces() -> void:
	_montar_ambiente()
	for luz: OmniLight3D in _raiz_tf.find_children("*", "OmniLight3D", true, false):
		# El alcance de una luz no se escala con la raíz: se pasa a mano.
		luz.omni_range *= ESCALA
		luz.light_energy *= 0.55
		luz.light_specular = 0.1
	var faroles := PackedVector3Array()
	for barrio: Node in _raiz_tf.get_children():
		faroles.append_array(barrio.get_meta("faroles", PackedVector3Array()))
	for f in faroles:
		var luz := OmniLight3D.new()
		luz.position = origen + f * ESCALA
		luz.light_color = COLOR_FAROL
		luz.light_energy = 0.55
		luz.light_specular = 0.1
		luz.omni_range = 4.29 * ESCALA
		add_child(luz)


## La roca que rodea la ciudad, como cajas en la capa de sólidos: la cámara A no se mete en ella al mirar desde los bordes.
func _montar_paredes() -> void:
	_pared("ParedNorte", Vector2(0.0, -12.4), Vector2(56.0, 1.5))
	_pared("ParedSur", Vector2(0.0, 24.0), Vector2(56.0, 1.0))
	_pared("ParedEste", Vector2(26.0, 6.0), Vector2(1.0, 37.0))
	_pared("ParedOeste", Vector2(-26.0, 6.0), Vector2(1.0, 37.0))


## `centro` y `lados` en metros de la maqueta (x, z); de 2 m bajo la terraza baja a 5 sobre la plaza.
func _pared(nombre: String, centro: Vector2, lados: Vector2) -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.name = nombre
	cuerpo.collision_layer = Terreno3D.CAPA_SOLIDO
	cuerpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(lados.x, PISO_MAQUETA + 7.0, lados.y) * ESCALA
	forma.shape = caja
	forma.position = punto_maqueta(centro.x, centro.y) + Vector3(0.0, caja.size.y * 0.5 - (2.0 - PISO_BASE) * ESCALA, 0.0)
	cuerpo.add_child(forma)
	add_child(cuerpo)


func _colocar_jugadora(p: Vector2) -> void:
	if _jugador == null:
		return
	_jugador.position = punto_maqueta(p.x, p.y)
	_pies_suave = _jugador.position
	_camara_salto = true
