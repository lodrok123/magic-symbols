extends RefCounted
## PIEDRA CÁLIDA DE TERRA FINA (7/12/2026, Pablo: «Para darle identidad vamos a hacer que la cueva de terrafina tenga el color de piedra de la
## cara, un gris más cálido»). La referencia es la piedra del rostro dormido de Giamonios (arte/identidad_cueva/rostro_giamonios.glb): mediana de
## los píxeles de piedra de su textura (sin el musgo) = #918574.
##
## Cómo tiñe: a cada textura de PIEDRA se le mide el color medio y se le da una ganancia por canal que lleva su TONO al de la cara sin cambiar
## su luminancia (la cueva no se aclara; solo pasa de gris verdoso o azulado a gris cálido). `fuerza` 0..1 mezcla con la ganancia 1.
##   · materiales del shader común (Ocluso3D): se multiplica su uniforme `color` (el material es propio del nivel: se toca en sitio);
##   · StandardMaterial3D (piezas del pack sin convertir): se DUPLICA (el .tres se comparte) y se pone en la malla como override;
##   · suelo del terreno: los uniformes `tinte_hierba`/`tinte_arena`/`tinte_tierra`/`tinte_piedra` de cada capa cuya textura sea piedra.
## Qué es piedra: el nombre de la textura (TEXTURAS_PIEDRA). Lo que emite luz, los cristales y los objetos de puzle no se tocan.
## Se carga con preload (sin class_name):  const TintePiedra3D := preload("res://presentacion/tinte_piedra_3d.gd")

const PIEDRA_CARA: Color = Color8(145, 133, 116)     ## #918574, sRGB
const TEXTURAS_PIEDRA: Array = [
	"cueva_pared", "cueva_esquina", "estalagmita", "rocas_pequenas", "muro_agrietado", "roca_cueva", "basalto", "pared_foso", "suelo_lc_roca",
	"T_StoneArray", "M_RockArray", "M_RockTiles", "M_Stalagmite", "M_StoneColumn", "M_Tunnel", "T_FlatStone", "T_FlatPlatform", "T_LW_",
	"T_Totem", "T_Stair", "T_Arch", "T_LargeArch", "T_MineArch", "T_ShrineArch", "Boulders",
]
const META := "tinte_piedra"
const CAPAS_SUELO: Dictionary = {"t_hierba": "tinte_hierba", "t_camino": "tinte_arena", "t_tierra": "tinte_tierra", "t_piedra": "tinte_piedra"}

static var _medias: Dictionary = {}       ## Texture2D -> Color media (sRGB)
static var recuento: Dictionary = {}


static func es_piedra(tex: Texture2D) -> bool:
	if tex == null:
		return false
	var n := tex.resource_path.get_file()
	for p in TEXTURAS_PIEDRA:
		if n.contains(p):
			return true
	return false


## Color medio (sRGB) de una textura: reducida a 16 × 16.
static func media(tex: Texture2D) -> Color:
	if _medias.has(tex):
		return _medias[tex]
	var c := Color(0.5, 0.5, 0.5)
	var img := tex.get_image()
	if img != null:
		img = img.duplicate()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGB8)
		img.resize(16, 16, Image.INTERPOLATE_BILINEAR)
		var s := Vector3.ZERO
		for y in 16:
			for x in 16:
				var p := img.get_pixel(x, y)
				s += Vector3(p.r, p.g, p.b)
		s /= 256.0
		c = Color(s.x, s.y, s.z)
	_medias[tex] = c
	return c


static func _lum(c: Color) -> float:
	return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b


## Ganancia por canal (sRGB) que lleva el tono de `m` al de `objetivo` sin cambiar su luminancia.
static func ganancia(m: Color, objetivo: Color = PIEDRA_CARA, fuerza: float = 1.0) -> Color:
	var lo := maxf(_lum(objetivo), 0.001)
	var lm := maxf(_lum(m), 0.001)
	var g := Color(objetivo.r / lo * lm / maxf(m.r, 0.001), objetivo.g / lo * lm / maxf(m.g, 0.001), objetivo.b / lo * lm / maxf(m.b, 0.001))
	return Color(lerpf(1.0, g.r, fuerza), lerpf(1.0, g.g, fuerza), lerpf(1.0, g.b, fuerza))


static func _por(a: Color, g: Color) -> Color:
	return Color(a.r * g.r, a.g * g.g, a.b * g.b, a.a)


## Tiñe un material; devuelve el que hay que usar (el mismo, o una copia si era un recurso compartido) o null si no es piedra.
static func material(m: Material, fuerza: float) -> Material:
	if m == null or m.has_meta(META):
		return null
	if m is ShaderMaterial:
		var sm := m as ShaderMaterial
		if not Ocluso3D.es_comun(sm):
			return null
		var tex = sm.get_shader_parameter("tex_albedo")
		if not (tex is Texture2D) or not es_piedra(tex):
			return null
		var em = sm.get_shader_parameter("emision")
		if em is Color and ((em as Color).r + (em as Color).g + (em as Color).b) > 0.01:
			return null
		var col = sm.get_shader_parameter("color")
		var base: Color = col if col is Color else Color.WHITE
		sm.set_shader_parameter("color", _por(base, ganancia(media(tex), PIEDRA_CARA, fuerza)))
		sm.set_meta(META, true)
		recuento["comun"] = int(recuento.get("comun", 0)) + 1
		return sm
	if m is StandardMaterial3D:
		var st := m as StandardMaterial3D
		if not es_piedra(st.albedo_texture) or st.emission_enabled:
			return null
		var copia := st.duplicate() as StandardMaterial3D
		copia.albedo_color = _por(st.albedo_color, ganancia(media(st.albedo_texture), PIEDRA_CARA, fuerza))
		copia.set_meta(META, true)
		recuento["pack"] = int(recuento.get("pack", 0)) + 1
		return copia
	return null


## Recorre `raiz` y tiñe toda la piedra que cuelga de ella. Se puede llamar otra vez sobre lo que se añada después (no tiñe dos veces).
static func aplicar(raiz: Node, fuerza: float = 1.0) -> void:
	for g in raiz.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi.material_override != null:
			var r := material(gi.material_override, fuerza)
			if r != null:
				gi.material_override = r
			continue
		if gi is MeshInstance3D:
			var mi := gi as MeshInstance3D
			if mi.mesh == null:
				continue
			for i in mi.mesh.get_surface_count():
				var actual: Material = mi.get_surface_override_material(i)
				if actual == null:
					actual = mi.mesh.surface_get_material(i)
				var r2 := material(actual, fuerza)
				if r2 != null and r2 != actual:
					mi.set_surface_override_material(i, r2)
		elif gi is MultiMeshInstance3D:
			var mm := (gi as MultiMeshInstance3D).multimesh
			if mm == null or mm.mesh == null:
				continue
			for i in mm.mesh.get_surface_count():
				var actual2: Material = mm.mesh.surface_get_material(i)
				var r3 := material(actual2, fuerza)
				if r3 != null and r3 != actual2:
					mm.mesh.surface_set_material(i, r3)     # la malla de un lote es del nivel


## El suelo del terreno: cada capa cuya textura es piedra recibe su tinte (en lineal: los uniformes del suelo no son source_color).
static func suelo(mat: ShaderMaterial, fuerza: float = 1.0) -> void:
	if mat == null or mat.has_meta(META):
		return
	for capa in CAPAS_SUELO:
		var tex = mat.get_shader_parameter(capa)
		if not (tex is Texture2D) or not es_piedra(tex):
			continue
		var g := ganancia(media(tex), PIEDRA_CARA, fuerza)
		var lineal := Vector3(pow(g.r, 2.2), pow(g.g, 2.2), pow(g.b, 2.2))
		var antes = mat.get_shader_parameter(CAPAS_SUELO[capa])
		var v: Vector3 = antes if antes is Vector3 else Vector3.ONE
		mat.set_shader_parameter(CAPAS_SUELO[capa], v * lineal)
		recuento["suelo"] = int(recuento.get("suelo", 0)) + 1
	mat.set_meta(META, true)
