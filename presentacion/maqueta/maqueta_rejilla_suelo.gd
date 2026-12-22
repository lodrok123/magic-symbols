@abstract
# Maqueta (prueba_test2), capa 3 de 12: utilidades de rejilla (letra, hash, tipo de suelo), juntas entre materiales, contacto del suelo y construccion del suelo.
extends "res://presentacion/maqueta/maqueta_shaders.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _plantilla(id: String, ruta: String = "") -> Array

## 13/11: cronómetro del montaje. Solo escribe con la variable de entorno MS_MEDIR_MONTAJE=1 (para medir los viajes entre niveles).
static var _crono_t: int = -1

func _crono(que: String) -> void:
	if OS.get_environment("MS_MEDIR_MONTAJE") != "1":
		return
	var ahora: int = Time.get_ticks_msec()
	if _crono_t >= 0 and que != "antes de bibliotecas":
		print("[montaje %s] %s: %d ms" % [nivel, que, ahora - _crono_t])
	_crono_t = ahora

func _letra(c: Vector2i) -> String:
	# 13/10 (M5, paso 3): con datos propios la letra la contesta el terreno (que es quien la cambia). Antes de `cargar_datos` (durante
	# `_leer_nivel` y hasta fijar `_lado`) aún no hay, y se lee la copia de carga. OJO: no quitar el respaldo, o Terreno3D volvería
	# a preguntarle a esta función y se quedaría en bucle.
	if Terreno3D.datos_propios:
		return Terreno3D.letra_de(c)
	if c.y < 0 or c.y >= _lado or c.x < 0 or c.x >= _mapa[c.y].length():
		return "#"
	return _mapa[c.y][c.x]

func _centro_celda(c: Vector2i, y: float) -> Vector3:
	return Vector3((float(c.x) + 0.5) * S, y, (float(c.y) + 0.5) * S)

func _hash(x: int, y: int, sal: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663) ^ (sal * 83492791))

func _es_agua(l: String) -> bool:
	return l == "~" or l == "b"

## Tipo de suelo de una casilla para la mezcla: 0 hierba, 1 camino, 2 tierra, 3 piedra.
func _tipo_suelo(c: Vector2i) -> int:
	var l: String = _letra(c)
	if _germinadas.has(c) and not _es_agua(l):
		return 0            # germinada en juego (naturaleza sobre tierra mojada): suelo de hierba
	if _interior() and (l == "#" or l == "." or l == "," or l == "v" or l == "g" or l == "R"):
		return 3            # 2/12: ruinas de interior: todo es losa (bajo la masa de muro, `_suelo_oscuro_interior` la tapa)
	if l == "#" and estilo == "ruinas":
		# 25/11 (Pablo: «no está integrado el suelo con el muro»): el muro fino va por el eje de su casilla y la casilla `#` era hierba, así que entre el
		# muro y las losas de la sala quedaba media casilla de hierba. En las ruinas, bajo el muro va el suelo de la sala de al lado: piedra si alguna
		# vecina es piedra, si no tierra si alguna es tierra; si no, hierba (las vecinas que son muro no cuentan).
		# 26/11: el lado enlosado ya lo cubren las losas del pack por cuartos (`_paredes_ss`); el suelo de la casilla es el del OTRO lado (hierba o
		# tierra), que si no asomaba piedra media casilla sobre la hierba. Piedra solo si todas las vecinas de suelo son piedra.
		var mejor: int = -1
		var piedra: bool = false
		for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
			var q: Vector2i = c + d
			if _en_mapa(q) and _letra(q) != "#" and not _es_agua(_letra(q)):
				var tq: int = _tipo_suelo(q)
				if tq == 3:
					piedra = true
				else:
					mejor = maxi(mejor, tq)
		if mejor >= 0:
			return mejor
		return 3 if piedra else 0
	if _reglas != null or _de_archivo or (_modo_nivel and nivel != "test2"):
		# Test de jugabilidad y niveles editables (salvo el Test 2, que conserva su aldea): el suelo sale de las letras (hierba de bosque; camino bajo la puerta, la salida y las losas).
		if l == "c" or l == "e" or l == "u" or l == "-" or l == "L" or l == "R":
			return 3        # 9.6: lecho de piedras del cauce seco; piedra bajo la fuente eléctrica, la tinaja y los canales
		if l == "g" or l == "F" or l == "T" or l == "B" or l == "t" or l == "y" or l == "o" or l == "x" or l == "V" or l == "C":
			return 2        # tierra pisada bajo el campamento goblin (y bajo el cuenco `C`, que se pone en él)
		if l == "X" or l == "E" or l == "S" or l == "p" or l == "a" or l == "w" or _es_agua(l):
			return 1
		return 0
	if l == "g" or l == "F" or l == "T" or l == "B":
		return 2
	if l == "X" or l == "E" or l == "S" or l == "n" or l == "Q" or l == "M":
		return 1
	if l == "K" or l == "R":
		return 3
	if _es_agua(l):
		return 1    # orilla de arena alrededor del agua
	if l == "#":
		return 0
	# El camino principal (aldea -> plaza -> puerta) y el pasillo este-oeste de la fila 16.
	if (c.x >= 18 and c.x <= 20 and c.y >= 6) or c.y == 16:
		return 1
	# La aldea y la plaza: camino con manchas de hierba.
	if c.x >= 14 and c.x <= 25 and c.y >= 7 and c.y <= 38:
		return 1 if _hash(c.x, c.y, 11) % 3 != 0 else 0
	if _hash(c.x, c.y, 12) % 11 == 0:
		return 2
	return 0


## --- Suelo ---

## 16/10 (Pablo): arena (el suelo de «camino», marrón claro) en las casillas de tierra pegadas al agua por sus 4 lados, en los niveles
## editables y los de archivo. Es solo el color del suelo del shader: `_tipo_suelo` no cambia, así que `_es_hierba` (dónde crece y arde
## la hierba) sigue igual. En el Test 2 no: conserva su aldea y su suelo de siempre. `false` lo quita.
const ORILLA_SIEMPRE: bool = true

func _junto_a_agua(c: Vector2i) -> bool:
	if not (_reglas != null or _de_archivo or (_modo_nivel and nivel != "test2")):
		return false
	for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if _es_agua(_letra(c + v)):
			return true
	return false

## joints · TABLA DE PARES. Clave «a_b» con a < b en el orden hierba, camino, tierra, piedra. Medidas en u de mundo (1 casilla = 2,3 u).
##   - parejas de MIGAS (camino→tierra, camino→piedra, tierra→piedra): «sobre» = el suelo cuyas migas caen sobre el otro (el que «lame» en `pareja`),
##     «ancho» = hasta dónde llegan, «amp» = cuánto desplaza el ruido la frontera antes de cortar, «dens» = densidad en la frontera (0-1),
##     «escala» = frecuencia del grano sobre el campo de ruido, «tinte» = lo que se multiplica el color de las migas.
##   - parejas de MATAS de hierba (hierba→camino, hierba→piedra): «ancho» = hasta dónde se adentran, «fuerza» = su opacidad. Hierba→tierra ya tenía matas
##     (`invade_hierba`, alcance 1,5 × `borde_ancho` + 0,6 u); se anota aquí para completar la tabla pero no cambia.
##   - todas llevan además lo de antes: la franja de hojas de la hierba y el degradado «lame» de `pareja`.
## Textura de borde: PROCEDURAL (migas = máscara de ruido del campo × la textura del suelo que lame; matas = la máscara de `invade_hierba` con la textura de
## hierba). No hay asset: arte/meshy/PROMPTS_JOINTS.md propone uno para pedirlo si se quiere sustituir.
const JOINTS_PARES: Dictionary = {
	"camino_tierra": {"sobre": "camino", "textura": "migas de arena", "ancho": 0.9, "amp": 0.35, "dens": 1.0, "escala": 2.3, "tinte": Color(1.0, 1.0, 1.0), "lamina_ancho": 1.7},
	"camino_piedra": {"sobre": "camino", "textura": "migas de arena", "ancho": 0.8, "amp": 0.3, "dens": 1.0, "escala": 2.3, "tinte": Color(1.0, 1.0, 1.0), "lamina_ancho": 1.9},
	"tierra_piedra": {"sobre": "tierra", "textura": "migas de tierra / grava", "ancho": 0.9, "amp": 0.35, "dens": 1.0, "escala": 2.3, "tinte": Color(1.0, 1.0, 1.0), "lamina_ancho": 1.9},
	"hierba_camino": {"sobre": "hierba", "textura": "matas de hierba", "ancho": 1.4, "fuerza": 0.7, "lamina_ancho": 1.3},
	"hierba_piedra": {"sobre": "hierba", "textura": "matas de hierba entre las losas", "ancho": 1.2, "fuerza": 0.8, "lamina_ancho": 1.3},
	"hierba_tierra": {"sobre": "hierba", "textura": "matas de hierba (invade_hierba)", "ancho": 1.0, "fuerza": 1.0},
}

const TIPOS_SUELO: Array = ["hierba", "camino", "tierra", "piedra"]

## joints · ¿esta casilla es suelo llano que pinta el shader (y por tanto puede llevar tira)? No: sin pintar (« »), agua, cauce seco («c»; es un
## hueco con su propio lecho) ni las casillas del borde sin letra.
func _suelo_llano(c: Vector2i) -> bool:
	if not _en_mapa(c):
		return false
	var l: String = _letra(c)
	return l != " " and l != "c" and not _es_agua(l)

## joints · tipo de suelo de la casilla tal como lo pinta el mapa (con la orilla de arena junto al agua), o -1 si no es suelo llano.
func _tipo_joint(c: Vector2i) -> int:
	if not _suelo_llano(c):
		return -1
	var t: int = _tipo_suelo(c)
	if t == 0 and ORILLA_SIEMPRE and _junto_a_agua(c):
		t = 1
	return t

## joints · las aristas entre casillas de suelo llano de tipos distintos (la lista que el shader pinta como tira; la usan las pruebas). Cada una:
## {c, v (vecino a la derecha o abajo), par ("a_b" de JOINTS_PARES), a, b}. Con `joints_suelo = false` no hay ninguna.
func joints_aristas() -> Array:
	var res: Array = []
	if not joints_suelo:
		return res
	for y in range(_lado):
		for x in range(_lado):
			var c := Vector2i(x, y)
			var a: int = _tipo_joint(c)
			if a < 0:
				continue
			for v in [Vector2i(1, 0), Vector2i(0, 1)]:
				var b: int = _tipo_joint(c + (v as Vector2i))
				if b < 0 or b == a:
					continue
				res.append({"c": c, "v": c + (v as Vector2i), "par": "%s_%s" % [TIPOS_SUELO[mini(a, b)], TIPOS_SUELO[maxi(a, b)]], "a": a, "b": b})
	return res

## joints lámina · el atlas de tiras (5 filas de 128 px) o null si no está el archivo (entonces el suelo usa la tira procedural). Ruta sustituible para las pruebas.
var joints_atlas_ruta: String = JOINTS_ATLAS

func joints_atlas_textura() -> Texture2D:
	if not ResourceLoader.exists(joints_atlas_ruta):
		return null
	return load(joints_atlas_ruta) as Texture2D

## joints · el mapa de «no es suelo llano» (R = 1 en agua, cauce seco y huecos) que apaga las tiras junto a ellos, y los uniforms de la tabla.
func _aplicar_joints(mat: ShaderMaterial) -> void:
	var fuera := Image.create_empty(_lado, _lado, false, Image.FORMAT_R8)
	for y in range(_lado):
		for x in range(_lado):
			var l: String = _letra(Vector2i(x, y))
			fuera.set_pixel(x, y, Color(1.0 if (l == " " or l == "c" or _es_agua(l)) else 0.0, 0.0, 0.0))
	mat.set_shader_parameter("mapa_fuera", ImageTexture.create_from_image(fuera))
	for par in ["camino_tierra", "camino_piedra", "tierra_piedra"]:
		var d: Dictionary = JOINTS_PARES[par]
		var suf: String = {"camino_tierra": "ct", "camino_piedra": "cp", "tierra_piedra": "tp"}[par]
		mat.set_shader_parameter("joint_" + suf, Vector4(float(d["ancho"]), float(d["amp"]), float(d["dens"]), float(d["escala"])))
		var tn: Color = d["tinte"]
		mat.set_shader_parameter("joint_tinte_" + suf, Vector3(tn.r, tn.g, tn.b))
	var mc: Dictionary = JOINTS_PARES["hierba_camino"]
	var mp: Dictionary = JOINTS_PARES["hierba_piedra"]
	mat.set_shader_parameter("joint_matas", Vector3(float(mc["fuerza"]), 0.0, float(mp["fuerza"])))
	mat.set_shader_parameter("joint_matas_ancho", Vector3(float(mc["ancho"]), 0.0, float(mp["ancho"])))
	mat.set_shader_parameter("joints_fuerza", 1.0 if joints_suelo else 0.0)
	var atlas: Texture2D = joints_atlas_textura()
	if atlas != null:
		mat.set_shader_parameter("t_joints", atlas)
	mat.set_shader_parameter("joints_lamina", 1.0 if (joints_lamina and joints_suelo and atlas != null) else 0.0)
	mat.set_shader_parameter("joints_contraste", JOINTS_CONTRASTE)
	mat.set_shader_parameter("joints_escala", JOINTS_ESCALA)
	mat.set_shader_parameter("joints_linea", JOINTS_LINEA)
	mat.set_shader_parameter("joints_afina", JOINTS_AFINA)
	mat.set_shader_parameter("joints_piedra_ref", JOINTS_PIEDRA_REF)
	# Ancho de la tira del atlas por pareja («lamina_ancho» de JOINTS_PARES): 1 = proporción pintada.
	var anchos: Array = []
	for par in ["camino_tierra", "camino_piedra", "tierra_piedra", "hierba_camino", "hierba_piedra"]:
		anchos.append(float(JOINTS_PARES[par].get("lamina_ancho", 1.0)))
	mat.set_shader_parameter("joints_ancho", Vector4(anchos[0], anchos[1], anchos[2], anchos[3]))
	mat.set_shader_parameter("joints_ancho4", anchos[4])

var _contacto_img: Image

var _contacto_tex: ImageTexture

var _contacto_colores: Array[Color] = []

var _contacto_rocas: Array[ShaderMaterial] = []

var _contacto_activo: bool = true

var _ribera_activa: bool = true

var _tramos_ribera: Array = []

var _forma_ribera_activa: bool = true

var _contacto_aviso: Label

var _copas_integradas: bool = true

var _descarga_integrada: bool = true

var _materiales_integrados: bool = true

var _junta_vegetal_suave: bool = true

var _junta_piedra_suave: bool = true

var _ruina_integrada: bool = true

var _detalle_ruina: Node3D

var _ribera_con_cantos: bool = true

var _cantos_ribera: MultiMeshInstance3D

var _vistas_abiertas: bool = true

var _arboles_vista: Array[Dictionary] = []

var _entrada_cueva_integrada: bool = true

var _piedras_umbral: MultiMeshInstance3D

var _marca_cueva: MeshInstance3D

var _materiales_musgo: Array[ShaderMaterial] = []

const RuinaVegetacion = preload("res://presentacion/ruina_vegetacion_3d.gd")

var _tex_manta_bosque: ImageTexture

var _materiales_copas: Array[ShaderMaterial] = []

## 5/12: más piezas que pasan por la paleta de copa (id → verde objetivo), sin tocar VERDES_COPA. Vacío = como siempre. Lo rellena
## presentacion/arte_bosque.gd ANTES de montar el nivel (el arbusto, que salía casi fluorescente junto a los pinos).
var verdes_copa_extra: Dictionary = {}

const VERDES_COPA: Dictionary = {
	"pino": Color("6C8652"),
	"pino_2": Color("6C8652"),
	"arbol_redondo": Color("8B9B58"),
	"arbol_redondo_2": Color("8B9B58"),
	"arbol_viejo": Color("7A904F"),
	"sauce": Color("82985E"),
}

## Albedo medio por material, en lineal y en la misma cuadrícula que el suelo.
## El filtrado suaviza el cambio en el contacto sin leer el suelo ya iluminado.
func _preparar_contacto_suelo(mat: ShaderMaterial) -> void:
	# 17/11 (Pablo: «traslada todos los cambios de terreno a todos los mapas… sí, a todos»): esto solo se preparaba si el nivel se llamaba
	# `Bosque_01_v01`, y de ello cuelgan la orilla integrada, la ribera curva con cantos y las juntas suaves. Ahora, en todos los niveles;
	# `orilla_integrada = false` en la escena lo quita en ese nivel.
	if not orilla_integrada:
		return
	for familia in ["hierba", "camino", "tierra", "piedra"]:
		var tex: Texture2D = mat.get_shader_parameter("t_" + familia)
		var media: Vector3 = Albedos3D.media_lineal(tex)
		var ajuste: Vector2 = mat.get_shader_parameter("alb_" + familia)
		_contacto_colores.append(Color(media.x, media.y, media.z) * ajuste.y)
	_contacto_img = Image.create_empty(_lado, _lado, false, Image.FORMAT_RGBF)
	for y in range(_lado):
		for x in range(_lado):
			_pintar_contacto(Vector2i(x, y))
	_contacto_tex = ImageTexture.create_from_image(_contacto_img)

## 17/11 (Pablo: «traslada todos los cambios de terreno a todos los mapas… sí, a todos»): las JUNTAS Y LOS BORDES que se afinaron en Monte
## Sumicio el 14/11, en todos los niveles: más relieve en el suelo y en la hierba, la franja pintada de la junta casi lisa, sin franja de hojas
## y con la frontera de la hierba rota por ruido fino (matas y calvas entremezcladas con la tierra y la piedra). Los valores son los de
## `presentacion/acabado_suelo.gd` (allí está el porqué de cada uno). 26/11: ya NO hay dos copias: Monte Sumicio (`_vestir_suelo`) y todos los
## niveles de la maqueta, también los del generador de mapas, leen ESE script; lo que se afine allí llega a los dos.
## En estilo «cueva» no se aplica: todo el suelo es roca y el borde de hierba ya está apagado.
## `juntas_entremezcladas = false` en la escena deja el nivel con las juntas de antes.
const AcabadoSuelo = preload("res://presentacion/acabado_suelo.gd")

const HierbaTerreno = preload("res://presentacion/hierba_terreno.gd")

const ArenaTerreno = preload("res://presentacion/arena_terreno.gd")

const TierraTerreno = preload("res://presentacion/tierra_terreno.gd")

func _aplicar_juntas_entremezcladas() -> void:
	if not juntas_entremezcladas or _mat_suelo == null or AcabadoSuelo.ESTILOS_SIN_JUNTAS.has(estilo):
		return
	# La «junta suave» que acompaña a la orilla integrada funde la hierba con la tierra en un degradado borroso: justo lo que Pablo rechazó en
	# Sumicio el 14/11 («debajo la hierba pasa a la tierra en un degradado borroso»). Donde van estas juntas, esa se apaga (las teclas de la
	# maqueta siguen pudiendo encenderla para comparar). Se hace ANTES de `_preparar_contacto_suelo`, que es quien se lo pasa al shader.
	_junta_vegetal_suave = false
	_junta_piedra_suave = false
	# (En el Pantano el relieve de Sumicio sobre el barro mojado sale como un grano brillante por todo el suelo: allí se queda la rugosidad de siempre.
	# Eso lo decide `AcabadoSuelo.ESTILOS_SIN_RUGOSIDAD`.)
	_rugosidad = AcabadoSuelo.aplicar(_mat_suelo, estilo, _rugosidad)

func _pintar_contacto(c: Vector2i) -> void:
	var tipo: Color = _img_mapa.get_pixelv(c)
	var indice: int = 0 if tipo.r > 0.5 else (1 if tipo.g > 0.5 else (2 if tipo.b > 0.5 else 3))
	_contacto_img.set_pixelv(c, _contacto_colores[indice])

func _construir_ruina_integrada() -> void:
	var arcos: Array = _lotes.get("arco_ruina", [])
	if arcos.is_empty():
		return
	var ubicacion: Transform3D = arcos[0]
	var plantas: ArrayMesh = RuinaVegetacion.enredaderas(_plantilla("arco_ruina"))
	if plantas == null:
		return
	_detalle_ruina = Node3D.new()
	_detalle_ruina.name = "DetalleRuina"
	_detalle_ruina.transform = ubicacion
	_props.add_child(_detalle_ruina)
	var enredaderas := MeshInstance3D.new()
	enredaderas.name = "Enredaderas"
	enredaderas.mesh = plantas
	enredaderas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_detalle_ruina.add_child(enredaderas)
	for lado in [-1.0, 1.0]:
		var sombra: MeshInstance3D = SombraContacto3D.poner(_detalle_ruina, 1.50, 1.62, 0.024, 0.44)
		sombra.position.x = lado * 1.02
	_mat_suelo.set_shader_parameter("centro_ruina", Vector2(ubicacion.origin.x, ubicacion.origin.z))
	_aplicar_ruina_integrada()
	_montar_umbral_cueva(ubicacion)
	_aplicar_acceso_cueva.call_deferred()

func _montar_umbral_cueva(ubicacion: Transform3D) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BordePiedras3D._malla_canto(true)
	mm.instance_count = 5
	for i in mm.instance_count:
		var lado: float = -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(lado * (0.85 + 0.13 * floorf(float(i) * 0.5)), 0.006, -0.75 - 0.18 * i)
		var tam: float = 0.32 + 0.035 * i
		var base := Basis(Vector3.UP, i * 1.17)
		mm.set_instance_transform(i, Transform3D(base.scaled(Vector3(tam * 1.2, 0.12, tam)), p))
		mm.set_instance_color(i, Color("758680").lerp(Color("84938B"), float(i) / 4.0))
	_piedras_umbral = MultiMeshInstance3D.new()
	_piedras_umbral.name = "PiedrasUmbralCueva"
	_piedras_umbral.multimesh = mm
	_piedras_umbral.transform = ubicacion
	_props.add_child(_piedras_umbral)

func _aplicar_acceso_cueva() -> void:
	_mat_suelo.set_shader_parameter("acceso_cueva_integrado", _entrada_cueva_integrada)
	_piedras_umbral.visible = _entrada_cueva_integrada
	if _marca_cueva == null:
		for salida in get_tree().get_nodes_in_group("salida_nivel"):
			if salida is SalidaNivel3D and salida.destino == "Cueva:desde_bosque" and is_ancestor_of(salida):
				_marca_cueva = salida.get_node_or_null("marca_46_18") as MeshInstance3D
				break
	if _marca_cueva != null:
		_marca_cueva.visible = not _entrada_cueva_integrada

func _aplicar_ruina_integrada() -> void:
	_detalle_ruina.visible = _ruina_integrada
	_mat_suelo.set_shader_parameter("ruina_integrada", _ruina_integrada)
	for mat in _materiales_musgo:
		mat.set_shader_parameter("musgo_ruina", 0.92 if _ruina_integrada else 0.0)

func _preparar_musgo_ruina(mat: Material, caja: AABB) -> void:
	if mat is ShaderMaterial and caja.size.y > 0.001:
		var sm: ShaderMaterial = mat
		sm.set_shader_parameter("musgo_altura", Vector2(caja.position.y, caja.size.y))
		_materiales_musgo.append(sm)

func _preparar_contacto_roca(mat: Material, caja: AABB) -> void:
	if not mat is ShaderMaterial or caja.size.y <= 0.001:
		return
	var sm: ShaderMaterial = mat
	sm.set_shader_parameter("contacto_suelo", _contacto_tex)
	sm.set_shader_parameter("fuerza_contacto", 0.7 if _contacto_activo else 0.0)
	sm.set_shader_parameter("contacto_extension", float(_lado) * S)
	sm.set_shader_parameter("piedra_mate", 0.85 if _materiales_integrados else 0.0)
	sm.set_shader_parameter("contacto_altura", Vector2(caja.position.y, caja.position.y + caja.size.y * 0.60))
	_contacto_rocas.append(sm)

func _preparar_paleta_copa(mat: Material, objetivo: Color) -> void:
	if mat is ShaderMaterial:
		var sm: ShaderMaterial = mat
		sm.set_shader_parameter("paleta_copa", objetivo)
		sm.set_shader_parameter("fuerza_paleta_copa", 0.80 if _copas_integradas else 0.0)
		_materiales_copas.append(sm)

## Cada copa aporta una mancha suave. Los máximos conservan el mismo tono
## cuando se solapan varios árboles en un grupo.
func _generar_manta_bosque() -> ImageTexture:
	const MUESTRAS: int = 8
	var medida: int = _lado * MUESTRAS
	var pixeles_por_unidad: float = float(MUESTRAS) / S
	var img := Image.create_empty(medida, medida, false, Image.FORMAT_R8)
	var ids_copa: Array = VERDES_COPA.keys()
	for id_l in _lotes:
		if not VERDES_COPA.has(id_l) and TablaDecorado.copa_como(String(id_l)) != "":
			ids_copa.append(id_l)      # 26/11: los árboles del pack de la tabla de decorado también dan su mancha de sombra verde al suelo
	for id in ids_copa:
		for transformacion: Transform3D in _lotes.get(id, []):
			var pos: Vector3 = transformacion.origin
			var centro := Vector2(pos.x, pos.z) * pixeles_por_unidad
			var escala: Vector3 = transformacion.basis.get_scale().abs()
			var radio: float = clampf(maxf(escala.x, escala.z) * 3.7, 1.8, 5.0) * pixeles_por_unidad
			for y in range(maxi(floori(centro.y - radio), 0), mini(ceili(centro.y + radio), medida)):
				for x in range(maxi(floori(centro.x - radio), 0), mini(ceili(centro.x + radio), medida)):
					var d: float = centro.distance_to(Vector2(x + 0.5, y + 0.5)) / radio
					var cobertura: float = 1.0 - smoothstep(0.18, 1.0, d)
					if cobertura > img.get_pixel(x, y).r:
						img.set_pixel(x, y, Color(cobertura, 0.0, 0.0))
	return ImageTexture.create_from_image(img)

func _alternar_materiales_bosque() -> void:
	_materiales_integrados = not _materiales_integrados
	_mat_suelo.set_shader_parameter("manta_bosque_activa", _materiales_integrados)
	if _hierba != null:
		_hierba.poner_manta_bosque(_tex_manta_bosque, _materiales_integrados)
	for mat in _contacto_rocas:
		mat.set_shader_parameter("piedra_mate", 0.85 if _materiales_integrados else 0.0)

func _alternar_contacto() -> void:
	_contacto_activo = not _contacto_activo
	if _hierba != null:
		_hierba.poner_contacto_suelo(_contacto_tex, _contacto_activo)
	for mat in _contacto_rocas:
		mat.set_shader_parameter("fuerza_contacto", 0.7 if _contacto_activo else 0.0)
	_actualizar_aviso_contacto()

func _actualizar_aviso_contacto() -> void:
	if _contacto_aviso == null:
		return      # el panel ya no se crea (lo tapaba todo en los niveles); las variantes de arte se siguen cambiando con sus teclas
	var modo: String = "B · Vegetación integrada" if _contacto_activo else "A · Original"
	var orilla: String = "Orilla integrada" if _ribera_activa else "Orilla original"
	var forma: String = "Silueta curva" if _forma_ribera_activa else "Silueta recta"
	var copas: String = "Copas integradas" if _copas_integradas else "Copas originales"
	var descarga: String = "Descarga integrada" if _descarga_integrada else "Descarga original"
	var suelo: String = "Suelo y rocas integrados" if _materiales_integrados else "Suelo y rocas originales"
	var junta: String = "Junta suave" if _junta_vegetal_suave else "Junta original"
	var piedra: String = "Junta de piedra suave" if _junta_piedra_suave else "Junta de piedra original"
	var ruina: String = "Ruina integrada" if _ruina_integrada else "Ruina original"
	var tramos: String = "Cantos" if _ribera_con_cantos else "Sin cantos"
	var vistas: String = "Vistas abiertas" if _vistas_abiertas else "Vistas originales"
	var cueva: String = "Umbral integrado" if _entrada_cueva_integrada else "Umbral original"
	_contacto_aviso.text = "Mayús+F7/F8/F9  |  " + tramos + " · " + vistas + " · " + cueva + "\nMayús+F3  |  " + ruina + "\nMayús+F4  |  " + piedra + "\nMayús+F6  |  " + junta + "\nMayús+F2  |  " + suelo + "\nF6  |  " + modo + "\nF5  |  " + orilla + "\nF4  |  " + forma + "\nF2  |  " + copas + "\nMayús+F5  |  " + descarga

## Campo de cercanía a la ribera fija, en coordenadas del suelo.
## El ancho es inferior a una casilla, así que basta extender cada celda de agua a sus vecinas.
func _mascara_ribera() -> ImageTexture:
	const MUESTRAS: int = 8
	const ANCHO: float = 0.72
	var medida: int = _lado * MUESTRAS
	var mapa := Image.create_empty(medida, medida, false, Image.FORMAT_R8)
	for y in range(_lado):
		for x in range(_lado):
			if not _es_agua(_letra(Vector2i(x, y))):
				continue
			var esquina := Vector2i(x, y) * MUESTRAS
			for py in range(maxi(esquina.y - MUESTRAS, 0), mini(esquina.y + MUESTRAS * 2, medida)):
				for px in range(maxi(esquina.x - MUESTRAS, 0), mini(esquina.x + MUESTRAS * 2, medida)):
					var local := (Vector2(px, py) + Vector2(0.5, 0.5) - Vector2(esquina)) / float(MUESTRAS)
					var fuera: Vector2 = local - local.clamp(Vector2.ZERO, Vector2.ONE)
					var peso: float = 1.0 - fuera.length() / ANCHO
					if peso > mapa.get_pixel(px, py).r:
						mapa.set_pixel(px, py, Color(peso, 0.0, 0.0))
	return ImageTexture.create_from_image(mapa)

func _antes_de_cargar_partida() -> void:
	pass

## 26/11: los árboles de los muros, los arbustos de la masa, el decorado de los claros y las flores de borde ya no son listas de aquí: salen de
## `presentacion/tabla_decorado_bioma.gd`, por estilo y por papel (con los pesos de siempre; allí se mete, se quita o se veta una pieza).
## (4/11, Pablo: en los muros solo los árboles DETALLADOS: pino, árbol viejo y sauce; el redondo claro de la biblioteca vieja ya no sale.)
const TablaDecorado = preload("res://presentacion/tabla_decorado_bioma.gd")

## 2/12: ruinas de interior (ver `ruinas_interior`).
func _interior() -> bool:
	return ruinas_interior and estilo == "ruinas"

func _en_mapa(c: Vector2i) -> bool:
	if Terreno3D.datos_propios:
		return Terreno3D.en_mapa(c)
	return c.x >= 0 and c.y >= 0 and c.x < _lado and c.y < _lado
