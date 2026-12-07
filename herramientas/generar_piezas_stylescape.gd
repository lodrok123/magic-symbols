extends SceneTree

## GENERADOR (25/11/2026) de las piezas de MURO FINO del pack «Stylescape: Ruins» (Fab) para el estilo «ruinas» de la maqueta
## (presentacion/paredes_stylescape.gd). Antes: exportar desde Unreal (tools/ue_exportar_stylescape.py), preparar (tools/preparar_stylescape.py)
## e importar en Godot. Crea, sin tocar nada del juego:
##   arte/stylescape/texturas/<textura>_beige.res   el color del pack HORNEADO al beige de nuestros muros (el «modo 3» de LabStylescape)
##   arte/stylescape/materiales/<material>.tres     StandardMaterial3D: beige + normal + oclusión (R) y rugosidad (G) del AORM del pack
##   arte/stylescape/mallas_res/<id>.res             la malla
##   arte/stylescape/piezas/ss_<nombre>.tscn         con el formato de arte/piezas: raíz con metadata, `modelo/malla` y `cuerpo` (capa 1024)
## Las piezas salen con lo LARGO a lo largo de X, centradas en planta y con la base en y = 0, a 0,575 u por metro (4 m = una casilla).
## Reejecutable: sobrescribe.   godot --headless --path . --script res://herramientas/generar_piezas_stylescape.gd

const PAREDES = preload("res://presentacion/paredes_stylescape.gd")
const MALLAS: String = "res://arte/stylescape/mallas/"
const TEX: String = "res://arte/stylescape/texturas/"
const MATERIALES: String = "res://arte/stylescape/materiales/"
const MALLAS_RES: String = "res://arte/stylescape/mallas_res/"
const ESCALA: float = 0.575
const CAPA_MUNDO: int = 1024
const ORIGEN: String = "Stylescape: Ruins (Stylescape, Fab)"

## El beige de nuestros muros (muro_ruina y muro_agrietado), calibrado en pantalla en LabStylescape (ver PIEDRA_MUROS allí), y cuánto
## claroscuro de la textura del pack sobrevive (el `detalle` del modo 3). El cálculo es el del shader del lab, en lineal.
## 2/12/2026 (Pablo: «los tonos deben de ser grisáceos», referencia: el granito de «Ciudadela de Gondemunde»): el tono pasa del beige de los
## muros de Meshy (0,715·0,62·0,555) a un GRIS de granito apenas cálido, cerca del gris del propio pack (su textura mide 112·106·95, sat 0,15).
## El nombre de la constante y el sufijo `_beige` de las texturas horneadas se quedan (los leen paredes_stylescape.gd y el laboratorio).
## Para volver al beige: Color(0.715, 0.62, 0.555) y AJUSTE_LOSAS = Vector3(1.22, 1.06, 0.93), y regenerar.
const BEIGE: Color = Color(0.62, 0.61, 0.59)
const DETALLE: float = 0.75
## Material de Unreal -> [color, normal, AORM]
const RECETAS: Dictionary = {
	"MI_Walls": ["T_WallTrim_NoMoss_D", "T_WallTrim_NoMoss_N", "T_WallTrim_NoMoss_AORS"],
	"MI_Stones": ["T_StoneRuins_D", "T_StoneRuins_N", "T_StoneRuins_AORM"],
	"MI_Walls_Dmg": ["T_WallTrim_Dmg_D", "T_WallTrim_Dmg_N", "T_WallTrim_Dmg_AORM"],
	# 25/11 (los adornos: losas, caja, hiedra). Las losas, con la piedra de los muros (beige); la madera y la hiedra, con su color (cuarto dato = sin hornear).
	"MI_Floors": ["T_WallTrim_NoMoss_D", "T_WallTrim_NoMoss_N", "T_WallTrim_NoMoss_AORS", "losa"],
	"MI_Wall_Wood": ["T_Wood_D", "T_Wood_N", "T_Wood_AORM", "natural"],
	"MI_Ivy_Leaf": ["T_IvyLeaves_D", "", "", "hiedra"],
	"MI_Ivy_Vine_01": ["T_IvyBranch_01_D", "", "", "hiedra"],
	"MI_Ivy_Vine_02": ["T_IvyBranch_02_D", "", "", "hiedra"],
	"MI_Stairs": ["T_StoneRuins_D", "T_StoneRuins_N", "T_StoneRuins_AORM"],      # 26/11: la escalera de piedra (en Unreal, la misma piedra que MI_Stones)
}
## Las losas del pack (MI_Floors, la misma textura que los muros): reciben la luz de arriba y salen más claras que el frente del muro; esto las iguala.
## 25/11, 2.º (Pablo: «diferencia ligeramente el color del suelo»): un poco más oscuro y más gris que el ladrillo, para que muro y suelo no se fundan.
## (Antes Color(0,9·0,86·0,8) lo igualaba al muro: 43°·0,247·0,631 contra 44°·0,224·0,627.)
## 2/12: neutro (antes 0,84·0,81·0,78, que casaba con el beige).
const COLOR_LOSAS: Color = Color(0.82, 0.82, 0.82)
## 3.º (Pablo: «marca las juntas»): oclusión entera con luz directa y más relieve (antes 0,6 y 1,6). Con la luz de arriba eso apenas se notaba
## (las juntas de esta textura casi no tienen AO), así que además las juntas se OSCURECEN en el color (`_losa_juntas`).
const SUELO_TINTE: Color = Color(1.0, 0.95, 0.87)     ## 7/12: tinte del material de las losas (MI_Floors), algo más cálido que el gris de antes
const AO_LOSAS: float = 1.0
const RELIEVE_LOSAS: float = 2.4
## Cuánto oscurece el color según lo inclinada que está la normal (juntas y bordes de losa) y hasta dónde como mucho.
const JUNTAS_GANANCIA: float = 2.2
const JUNTAS_MIN: float = 0.5
## La hiedra del pack es un verde muy claro (en Unreal la oscurecía su `Ivy Tint`): se multiplica por esto para que no brille más que la hierba.
const TINTE_HIEDRA: Color = Color(0.62, 0.68, 0.55)

var _mats: Dictionary = {}


func _initialize() -> void:
	# el shader maestro declara el global del círculo de transparencia (Ocluso3D): que exista antes de cargarlo
	RenderingServer.global_shader_parameter_add("oc_jugador", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO)
	for d in [MATERIALES, MALLAS_RES, PAREDES.RUTA]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
	if not ResourceLoader.exists(MALLAS + "SM_Wall_04.fbx"):
		print("FALLO  no hay mallas en %s: antes, tools/preparar_stylescape.py e importar" % MALLAS)
		quit(1)
		return
	# 26/11 (Pablo: «pon en el nivel todos los assets nuevos»): TODAS las mallas del pack (menos las EXCLUIDAS); las que no son de PAREDES.TODAS
	# salen sin cuerpo (son para el muestrario y para colocar a mano con `; ss` en el mapa).
	var nombres: Array = PAREDES.TODAS.duplicate()
	for f in DirAccess.get_files_at(MALLAS):
		if f.ends_with(".fbx"):
			var nm: String = f.get_basename()
			if not nm in nombres and not nm in PAREDES.EXCLUIDAS:
				nombres.append(nm)
	var bien: int = 0
	for nombre in nombres:
		if _pieza(String(nombre)):
			bien += 1
	print("RESULTADO piezas=%d de %d" % [bien, nombres.size()])
	_piedra_repetible()
	var losas: bool = _losas_ruinas()
	var sombra: bool = _sombra_base()
	quit(0 if bien == nombres.size() and losas and sombra else 1)


## 2/12/2026 (foso, lecho y costados del agua de las ruinas con la piedra del pack): la textura de muro del pack es una HOJA DE BANDAS (molduras arriba,
## cuatro paneles en medio, ladrillo abajo), no se puede repetir entera. De ella salen dos texturas CUADRADAS que sí se repiten, para los materiales
## triplanares del foso (prueba_test2.gd, `_mat_piedra_pack`): la banda de ladrillo (filas 768–1023) y la de paneles (512–767), cada una apilada cuatro
## veces (1024 × 1024 = 4 × 4 m del pack = una casilla). Con su mapa de normales. `ruinas_ladrillo_D/_N.res` y `ruinas_panel_D/_N.res`.
const BANDAS_REPETIBLES: Dictionary = {"ruinas_ladrillo": 768, "ruinas_panel": 512}
func _piedra_repetible() -> void:
	for sufijo in ["_D", "_N"]:
		var hoja := Image.load_from_file(ProjectSettings.globalize_path(TEX + "T_WallTrim_NoMoss" + sufijo + ".png"))
		if hoja == null or hoja.is_empty():
			print("AVISO  no está T_WallTrim_NoMoss%s.png: sin piedra repetible para el foso" % sufijo)
			return
		hoja.convert(Image.FORMAT_RGB8)
		var lado: int = hoja.get_width()
		var alto_banda: int = lado / 4
		for nombre in BANDAS_REPETIBLES:
			var y0: int = int(BANDAS_REPETIBLES[nombre]) * lado / 1024
			var im := Image.create_empty(lado, lado, false, Image.FORMAT_RGB8)
			for k in range(4):
				im.blit_rect(hoja, Rect2i(0, y0, lado, alto_banda), Vector2i(0, k * alto_banda))
			im.generate_mipmaps(sufijo == "_N")
			ResourceSaver.save(ImageTexture.create_from_image(im), TEX + String(nombre) + sufijo + ".res")
	print("OK     piedra repetible del pack: ruinas_ladrillo y ruinas_panel")


## 25/11 (Pablo: «una sombra estrecha y suave pegada a la base»): la franja de sombra de contacto (presentacion/sombra_base_ruinas.gdshader), de MEDIA
## casilla de largo (un brazo de muro) y con Z local de la cara del muro (0) hacia fuera. Sin cuerpo ni sombra propia.
func _sombra_base() -> bool:
	var raiz := Node3D.new()
	var id: String = PAREDES.SOMBRA_BASE
	raiz.name = id
	raiz.set_meta("id", id)
	raiz.set_meta("bloquea", false)
	raiz.set_meta("reactivo", false)
	raiz.set_meta("inflamable", false)
	raiz.set_meta("origen", "Magic Symbols")
	raiz.set_meta("categoria", "sombra")
	var plano := PlaneMesh.new()
	plano.size = Vector2(PAREDES.S * 0.5, 0.5)
	plano.center_offset = Vector3(0.0, 0.0, 0.25)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://presentacion/sombra_base_ruinas.gdshader")
	plano.material = mat
	var mi := MeshInstance3D.new()
	mi.name = "malla"
	mi.mesh = plano
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mi)
	mi.owner = raiz
	var emp := PackedScene.new()
	emp.pack(raiz)
	var err: int = ResourceSaver.save(emp, PAREDES.RUTA + id + ".tscn")
	raiz.free()
	print("%s    %s (sombra de contacto)" % ["OK " if err == OK else "FALLO", id])
	return err == OK


## Calibrado en pantalla (25/11, docs/capturas/stylescape/trampas/2_patio_dragon.png, sin los píxeles de musgo): con el color medio tal cual el suelo
## salía 0,583·0,566·0,492 y el frente del muro 0,624·0,593·0,471 (al muro le da otra luz); se corrige con la razón de los dos, en lineal.
## 2.º ajuste (25/11, Pablo: «los colores no casan»), con el musgo del muro a 0,15: el suelo seguía más amarillo (tono 50°) que el ladrillo (42°): más rojo, menos verde.
## 2/12 (gris): sin corrección de tono. El 1,22 del rojo era lo que dejaba el suelo como barro cocido (en pantalla 155·114·84, sat 0,46).
const AJUSTE_LOSAS: Vector3 = Vector3(1.0, 1.0, 1.0)
## 25/11 (Pablo: «integra el suelo exterior con el muro, los colores de las texturas son distintos»): las losas del suelo del juego (arte/suelo_meshy/
## losas_piedra.png, gris lila) TEÑIDAS con el color medio de los muros del pack: mismo dibujo, el tono de la piedra de los muros. Cada canal se
## multiplica por (color del muro / color medio de las losas), en lineal. La usa la maqueta en el suelo de piedra con estilo «ruinas».
func _losas_ruinas() -> bool:
	var origen: String = "res://arte/suelo_meshy/losas_piedra.png"
	var im := Image.load_from_file(ProjectSettings.globalize_path(origen))
	if im == null or im.is_empty():
		print("FALLO  no está %s" % origen)
		return false
	im.convert(Image.FORMAT_RGB8)
	var alt: Image = _altura_losas(im)          # 2/12: antes de teñir (la altura sale de la luminancia del dibujo original)
	var media := Color(0, 0, 0)
	var chica: Image = im.duplicate()
	chica.resize(64, 64, Image.INTERPOLATE_BILINEAR)
	for yy in range(64):
		for xx in range(64):
			media += chica.get_pixel(xx, yy).srgb_to_linear()
	media = Color(media.r / 4096.0, media.g / 4096.0, media.b / 4096.0)
	var muro: Color = PAREDES.color_piedra().srgb_to_linear()
	var k := Vector3(muro.r / maxf(media.r, 0.001), muro.g / maxf(media.g, 0.001), muro.b / maxf(media.b, 0.001)) * AJUSTE_LOSAS
	for yy in range(im.get_height()):
		for xx in range(im.get_width()):
			var p: Color = im.get_pixel(xx, yy).srgb_to_linear()
			# 2/12: la junta, más oscura (hundida no recibe luz): sin esto el relieve solo se leía con luz rasante
			var hj: float = alt.get_pixel(xx * LADO_ALTURA / im.get_width(), yy * LADO_ALTURA / im.get_height()).r
			var o: float = lerpf(JUNTA_OSCURA, 1.0, hj)
			im.set_pixel(xx, yy, Color(minf(p.r * k.x * o, 1.0), minf(p.g * k.y * o, 1.0), minf(p.b * k.z * o, 1.0)).linear_to_srgb())
	im.generate_mipmaps()
	var ruta: String = TEX + "losas_piedra_ruinas.res"
	ResourceSaver.save(ImageTexture.create_from_image(im), ruta)
	_normal_losas(alt)
	print("OK     losas del suelo teñidas: %s (media de las losas %s -> muro %s)" % [ruta, media.linear_to_srgb(), muro.linear_to_srgb()])
	return true


## 2/12/2026 (Pablo: «veo las texturas como pintadas, sin ninguna sensación de profundidad, como un panel pintado encima»): RELIEVE de las losas
## del suelo. El suelo pintado no tenía relieve propio: llevaba el ruido genérico (un craquelado que cruzaba losas y juntas por igual). De la
## luminancia del dibujo sale una ALTURA (la junta, oscura, queda hundida; la cara de la losa, plana arriba) y de ella un mapa de normales que
## se repite sin costura (`losas_piedra_ruinas_normal.res`; lo usa el shader del suelo con `usa_normal_piedra`).
const LADO_ALTURA: int = 512
const JUNTA_LUM: Vector2 = Vector2(0.46, 0.64)     ## luminancia (sRGB) del fondo de la junta y de donde empieza la cara (medido: junta < 0,55, cara > 0,63)
const RELIEVE_LOSAS_SUELO: float = 5.0            ## pendiente del bisel de la losa: más = junta más honda
const JUNTA_OSCURA: float = 0.74                  ## (con 0,5 la junta salía como una raya de tinta negra) por cuánto se multiplica el color en el fondo de la junta


## La altura (0 junta · 1 cara) de las losas, LADO_ALTURA × LADO_ALTURA, suavizada para que el canto de la losa sea un bisel y no un escalón.
func _altura_losas(original: Image) -> Image:
	var g: Image = original.duplicate()
	g.resize(LADO_ALTURA, LADO_ALTURA, Image.INTERPOLATE_LANCZOS)
	for yy in range(LADO_ALTURA):
		for xx in range(LADO_ALTURA):
			var p: Color = g.get_pixel(xx, yy)
			var h: float = smoothstep(JUNTA_LUM.x, JUNTA_LUM.y, p.r * 0.299 + p.g * 0.587 + p.b * 0.114)
			g.set_pixel(xx, yy, Color(h, h, h))
	g.resize(LADO_ALTURA / 2, LADO_ALTURA / 2, Image.INTERPOLATE_BILINEAR)
	g.resize(LADO_ALTURA, LADO_ALTURA, Image.INTERPOLATE_CUBIC)
	return g


## El mapa de normales (convención de Godot, Y+) de esa altura; los bordes dan la vuelta (la textura se repite).
func _normal_losas(alt: Image) -> void:
	var n := Image.create_empty(LADO_ALTURA, LADO_ALTURA, false, Image.FORMAT_RGB8)
	for yy in range(LADO_ALTURA):
		for xx in range(LADO_ALTURA):
			var dx: float = alt.get_pixel(posmod(xx + 1, LADO_ALTURA), yy).r - alt.get_pixel(posmod(xx - 1, LADO_ALTURA), yy).r
			var dy: float = alt.get_pixel(xx, posmod(yy + 1, LADO_ALTURA)).r - alt.get_pixel(xx, posmod(yy - 1, LADO_ALTURA)).r
			var v := Vector3(-dx * RELIEVE_LOSAS_SUELO, dy * RELIEVE_LOSAS_SUELO, 1.0).normalized()
			n.set_pixel(xx, yy, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5))
	n.generate_mipmaps()
	ResourceSaver.save(ImageTexture.create_from_image(n), TEX + "losas_piedra_ruinas_normal.res")
	print("OK     relieve de las losas del suelo: ", TEX + "losas_piedra_ruinas_normal.res")


## 25/11 (Pablo: «marca las juntas»): el beige de las losas con las juntas oscurecidas. Se sacan de la normal del pack: donde la superficie se
## inclina (los bordes biselados de cada losa) el color baja, f = 1 − (1 − n.z) × JUNTAS_GANANCIA, sin bajar de JUNTAS_MIN. Solo las losas: el muro no cambia.
func _losa_juntas(nombre: String, normal: String) -> Texture2D:
	var ruta_res: String = TEX + nombre + "_losa.res"
	var base: Image = _beige(nombre).get_image().duplicate()
	if base.is_compressed():
		base.decompress()
	base.clear_mipmaps()
	base.convert(Image.FORMAT_RGB8)
	var nm := Image.load_from_file(ProjectSettings.globalize_path(TEX + normal + ".png"))
	if nm == null or nm.is_empty():
		return _beige(nombre)
	nm.convert(Image.FORMAT_RGB8)
	if nm.get_size() != base.get_size():
		nm.resize(base.get_width(), base.get_height(), Image.INTERPOLATE_BILINEAR)
	for yy in range(base.get_height()):
		for xx in range(base.get_width()):
			var n: Color = nm.get_pixel(xx, yy)
			var nx: float = n.r * 2.0 - 1.0
			var ny: float = n.g * 2.0 - 1.0
			var nz: float = sqrt(maxf(1.0 - nx * nx - ny * ny, 0.0))
			var f: float = clampf(1.0 - (1.0 - nz) * JUNTAS_GANANCIA, JUNTAS_MIN, 1.0)
			var p: Color = base.get_pixel(xx, yy).srgb_to_linear()
			base.set_pixel(xx, yy, Color(p.r * f, p.g * f, p.b * f).linear_to_srgb())
	base.generate_mipmaps()
	ResourceSaver.save(ImageTexture.create_from_image(base), ruta_res)
	return load(ruta_res) as Texture2D


## El color del pack teñido de beige: beige × (1 + (lum − 0,4) × 2, entre 0,2 y 1,6) mezclado al DETALLE, todo en lineal.
func _beige(nombre: String) -> Texture2D:
	var ruta_res: String = TEX + nombre + "_beige.res"
	var im := Image.load_from_file(ProjectSettings.globalize_path(TEX + nombre + ".png"))
	if im == null or im.is_empty():
		return null
	im.convert(Image.FORMAT_RGB8)
	var b: Color = BEIGE.srgb_to_linear()
	for yy in range(im.get_height()):
		for xx in range(im.get_width()):
			var p: Color = im.get_pixel(xx, yy).srgb_to_linear()
			var lum: float = p.r * 0.299 + p.g * 0.587 + p.b * 0.114
			var f: float = lerpf(1.0, clampf(1.0 + (lum - 0.4) * 2.0, 0.2, 1.6), DETALLE)
			im.set_pixel(xx, yy, Color(b.r * f, b.g * f, b.b * f).linear_to_srgb())
	im.generate_mipmaps()
	ResourceSaver.save(ImageTexture.create_from_image(im), ruta_res)
	return load(ruta_res) as Texture2D


func _material(m: String) -> Material:
	if _mats.has(m):
		return _mats[m]
	var r: Array = RECETAS.get(m, [])
	var modo: String = String(r[3]) if r.size() > 3 else "beige"
	if modo == "hiedra":
		var mat := StandardMaterial3D.new()
		mat.resource_name = m
		# hojas en tarjetas: recorte por alfa, las dos caras, sin normal ni AORM
		mat.albedo_texture = load(TEX + r[0] + ".png")
		mat.albedo_color = TINTE_HIEDRA
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.4
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.9
		ResourceSaver.save(mat, MATERIALES + m + ".tres")
		_mats[m] = load(MATERIALES + m + ".tres")
		return _mats[m]
	# 2/12/2026 (Pablo: «los shaders del pack no están metidos; haz que se parezca TODO lo posible al pack»): el material MAESTRO del pack portado
	# (presentacion/piedra_stylescape.gdshader) con las texturas ORIGINALES y los valores de cada instancia de Unreal (informe.json sobre los de
	# serie del padre, informe_padres.json). Antes: StandardMaterial3D con el color sustituido por un tono liso (`_beige`, `_losa_juntas`).
	var maestro: ShaderMaterial = _material_maestro(m)
	if maestro == null:
		_mats[m] = null
		return null
	ResourceSaver.save(maestro, MATERIALES + m + ".tres")
	_mats[m] = load(MATERIALES + m + ".tres")
	return _mats[m]


## Parámetro de Unreal -> uniform de piedra_stylescape.gdshader.
const UE_ESCALARES: Dictionary = {"Spec Power": "spec_potencia", "Roughness Power": "rug_potencia", "AO Power": "ao_potencia", "Normal Flatness": "normal_plana",
	"Top Layer Opacity": "capa_opacidad", "Top Layer Tiling": "capa_mosaico", "Blend Normal": "capa_mezcla_normal", "Top Layer Min Blend": "capa_min",
	"Top Layer Max Blend": "capa_max", "Top Layer Specular": "capa_spec", "Top Layer Roughness Contrast": "capa_rug_contraste",
	"Top Layer Roughness Min": "capa_rug_min", "Top Layer Roughness Max": "capa_rug_max", "Top Layer Normal Softness": "capa_normal_suave", "Desaturation": "capa_desaturacion"}
const UE_VECTORES: Dictionary = {"Tint": "tinte", "Top Layer Tint": "capa_tinte"}
const UE_TEXTURAS: Dictionary = {"Diffuse": "tex_color", "Normal": "tex_normal", "AO_R_S": "tex_aors", "Top Layer Diffuse": "capa_color", "Top Layer Normal": "capa_normal"}
const SHADER_MAESTRO: String = "res://presentacion/piedra_stylescape.gdshader"
## 7/12/2026 (Pablo, opción A): musgo de la textura H64 S0,66 -> H74 S0,35; madera H26 S0,45 V0,49 -> H20 S0,35 V0,38 (medido sobre la textura).
## En pantalla, antes: musgo H62 S0,42 y madera H33 S0,53 (piloto de ruinas V2). Para volver al pack tal cual: 0, blanco, 0, blanco, y regenerar.
const MUSGO_DESATURACION: float = 0.4
const MUSGO_TINTE: Color = Color(0.92, 1.0, 0.92)
const MADERA_DESATURACION: float = 0.1     # 7/12 (Pablo: «el mismo tono [del barril de explosivos] a la madera del pack»); antes 0,5
const MADERA_TINTE: Color = Color(0.85, 0.75, 0.68)     # 7/12: ámbar del barril; antes (0,86; 0,78; 0,74), que la dejaba rosada
## Con la madera más oscura, el musgo de la capa tapaba los peldaños (la escalera se leía verde): en la madera, menos musgo (en el pack, 1).
const MADERA_MUSGO: float = 0.3     # 7/12: menos musgo en la madera (el verde la apartaba del barril); antes 0,55
var _informe: Dictionary = {}
var _padres: Dictionary = {}


func _material_maestro(m: String) -> ShaderMaterial:
	if _informe.is_empty():
		_informe = JSON.parse_string(FileAccess.get_file_as_string("res://arte/stylescape/informe.json"))
		_padres = JSON.parse_string(FileAccess.get_file_as_string("res://arte/stylescape/informe_padres.json"))
	var info: Dictionary = (_informe["materiales"] as Dictionary).get(m, {})
	if info.is_empty() or String(info.get("padre", "")) != "M_RuinsMaster":
		return null
	var padre: Dictionary = (_padres["padres"] as Dictionary)["M_RuinsMaster"]
	var mat := ShaderMaterial.new()
	mat.resource_name = m
	mat.shader = load(SHADER_MAESTRO) as Shader
	for grupo in ["texturas", "escalares", "vectores"]:
		var valores: Dictionary = (padre[grupo] as Dictionary).duplicate()
		valores.merge(info.get(grupo, {}) as Dictionary, true)
		for k in valores:
			if grupo == "texturas" and UE_TEXTURAS.has(k):
				var ruta: String = TEX + String(valores[k]) + ".png"
				if ResourceLoader.exists(ruta):
					mat.set_shader_parameter(String(UE_TEXTURAS[k]), load(ruta))
				else:
					print("AVISO  %s: falta la textura %s" % [m, ruta])
			elif grupo == "escalares" and UE_ESCALARES.has(k):
				mat.set_shader_parameter(String(UE_ESCALARES[k]), float(valores[k]))
			elif grupo == "vectores" and UE_VECTORES.has(k):
				var v: Array = valores[k]
				mat.set_shader_parameter(String(UE_VECTORES[k]), Color(float(v[0]), float(v[1]), float(v[2])).linear_to_srgb())      # en Unreal van en lineal
	mat.set_shader_parameter("u_por_metro", ESCALA)
	# 7/12/2026 (Pablo, «Sí, opción A», tras el análisis de color del piloto de ruinas V2): el musgo de la capa, menos saturado y un poco hacia el
	# verde de la hiedra; la madera, más oscura y apagada. La piedra (tex_color y tinte de las demás) no cambia.
	mat.set_shader_parameter("capa_desaturacion", MUSGO_DESATURACION)
	mat.set_shader_parameter("capa_tinte", MUSGO_TINTE)
	if m == "MI_Wall_Wood":
		mat.set_shader_parameter("desaturacion", MADERA_DESATURACION)
		mat.set_shader_parameter("tinte", MADERA_TINTE)
		mat.set_shader_parameter("capa_opacidad", MADERA_MUSGO)
	if m == "MI_Floors":
		mat.set_shader_parameter("tinte", SUELO_TINTE)      # 7/12 (Pablo: «más variedad de suelo»): losas algo más cálidas
	return mat


func _xf(n: Node, raiz: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var p: Node = n
	while p != null and p != raiz:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


func _pieza(nombre: String) -> bool:
	var ps: PackedScene = load(MALLAS + nombre + ".fbx") as PackedScene
	if ps == null:
		print("FALLO  no se importó ", nombre)
		return false
	var esc: Node = ps.instantiate()
	var mi_orig: MeshInstance3D = null
	for h in esc.find_children("*", "MeshInstance3D", true, false):
		mi_orig = h
		break
	if mi_orig == null:
		esc.free()
		print("FALLO  %s sin malla" % nombre)
		return false
	var malla: Mesh = mi_orig.mesh
	var xf: Transform3D = _xf(mi_orig, esc)
	var c0: AABB = xf * malla.get_aabb()
	var giro: float = 90.0 if c0.size.z > c0.size.x else 0.0
	var base := Basis(Vector3.UP, deg_to_rad(giro)) * Basis.from_scale(Vector3.ONE * ESCALA)
	var caja: AABB = Transform3D(base, Vector3.ZERO) * c0
	var t := Transform3D(base, -Vector3(caja.position.x + caja.size.x * 0.5, caja.position.y, caja.position.z + caja.size.z * 0.5))
	var id: String = PAREDES.id_de(nombre)
	var ruta_malla: String = MALLAS_RES + id + ".res"
	ResourceSaver.save(malla, ruta_malla)
	malla = load(ruta_malla) as Mesh

	var raiz := Node3D.new()
	raiz.name = id
	raiz.set_meta("id", id)
	raiz.set_meta("bloquea", true)
	raiz.set_meta("reactivo", false)
	raiz.set_meta("inflamable", false)
	raiz.set_meta("origen", ORIGEN)
	raiz.set_meta("pieza_original", nombre)
	raiz.set_meta("categoria", "muro")
	raiz.set_meta("caja", (t * xf) * malla.get_aabb())      # 26/11: la caja en la pieza (el muestrario la lee sin instanciar)
	var modelo := Node3D.new()
	modelo.name = "modelo"
	raiz.add_child(modelo)
	var mi := MeshInstance3D.new()
	mi.name = "malla"
	mi.mesh = malla
	mi.transform = t * xf
	modelo.add_child(mi)
	var mats: Array = []
	for s in range(malla.get_surface_count()):
		var orig: Material = malla.surface_get_material(s)
		var nm: String = orig.resource_name if orig != null else ""
		mats.append(nm)
		var mat: Material = _material(nm)
		if mat != null:
			mi.set_surface_override_material(s, mat)
	# Colisión: la caja del muro (para los hechizos; a pie ya bloquea la casilla entera). Los adornos (hiedra, escombros, losas…) no llevan cuerpo.
	if nombre in PAREDES.ADORNOS or not nombre in PAREDES.TODAS:
		raiz.set_meta("bloquea", false)
		# las de piedra de muro (pilares, cornisas, barandillas, muros sueltos…) llevan el musgo de los muros; suelos, madera y hiedra, no
		raiz.set_meta("categoria", "muro" if not nombre in PAREDES.ADORNOS and (mats.has("MI_Walls") or mats.has("MI_Walls_Dmg") or mats.has("MI_Stones") or mats.has("MI_Stairs")) else "adorno")
		for n2 in [modelo, mi]:
			(n2 as Node).owner = raiz
		var emp := PackedScene.new()
		emp.pack(raiz)
		var sal: String = PAREDES.RUTA + id + ".tscn"
		var e2: int = ResourceSaver.save(emp, sal)
		raiz.free()
		esc.free()
		print("OK     %-28s %5.2f x %5.2f x %5.2f u  giro %3d  %s  (adorno)" % [id, caja.size.x, caja.size.y, caja.size.z, int(giro), str(mats)])
		return e2 == OK
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "cuerpo"
	cuerpo.collision_layer = CAPA_MUNDO
	cuerpo.collision_mask = 0
	raiz.add_child(cuerpo)
	var cs := CollisionShape3D.new()
	cs.name = "forma_0"
	var bx := BoxShape3D.new()
	bx.size = caja.size
	cs.shape = bx
	cs.position = Vector3(0.0, caja.size.y * 0.5, 0.0)
	cuerpo.add_child(cs)
	for n in [modelo, mi, cuerpo, cs]:
		(n as Node).owner = raiz
	var empaquetada := PackedScene.new()
	empaquetada.pack(raiz)
	var salida: String = PAREDES.RUTA + id + ".tscn"
	var err: int = ResourceSaver.save(empaquetada, salida)
	raiz.free()
	esc.free()
	if err != OK:
		print("FALLO  no se pudo guardar ", salida)
		return false
	print("OK     %-28s %5.2f x %5.2f x %5.2f u  giro %3d  %s" % [id, caja.size.x, caja.size.y, caja.size.z, int(giro), str(mats)])
	return true
