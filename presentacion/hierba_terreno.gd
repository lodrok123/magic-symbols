extends RefCounted
## HIERBA DEL TERRENO (2/12/2026, Pablo: «la hierba [el suelo verde] parece muy pintada… que no parezca un bloque pintado»).
## El suelo verde deja la lámina de matas dibujadas (arte/suelo_meshy/hierba_arriba.png) y usa la capa de hierba del TERRENO de Pure Nature
## (Meadows, Grass01: la que en Unreal alimenta el RVT), con su mapa de normales. La receta sale del grafo de Unreal
## (docs/fab_ue/grafos/MM_BK_Landscape.txt): una sola textura suave, repetida muy grande y con «TextureVariation» para que no se vea la repetición.
## Aquí la variación la hacen la segunda muestra girada del shader del suelo (`muestra`) y unas manchas de tono a gran escala (`macro_hierba`).
##
## Texturas: arte/pure_nature/suelo/ (fuera de git). Se generan con tools/ue_exportar_suelo_landscape.py y tools/preparar_suelo_landscape.py.
## Si faltan, o con ACTIVA = false, el suelo es el de siempre.
## Se usa con `const HierbaTerreno = preload("res://presentacion/hierba_terreno.gd")`.

const ACTIVA: bool = true
const COLOR: String = "res://arte/pure_nature/suelo/hierba_terreno.png"
const NORMAL: String = "res://arte/pure_nature/suelo/hierba_terreno_normal.png"
## Casillas de mundo que cubre una repetición de la textura (el resto del suelo repite cada 2). Más grande = manchas más anchas y menos repetición.
const CASILLAS_POR_REPETICION: float = 2.0
## Tinte sobre la textura (multiplica, en lineal). (1, 1, 1) = el verde de Meadows tal cual. Es un Vector3: a un vec3 de shader nunca se le pasa un Color.
const TINTE: Vector3 = Vector3(1.15, 1.10, 0.95)     # un punto más claro y cálido: a medio camino del lima de las matas y los bordes del juego
## Manchas de tono a gran escala (0 = ninguna · 1 = las dos puntas enteras): zonas algo más oscuras y frías y zonas más claras y cálidas.
const MACRO: float = 1.0
const MACRO_OSCURO: Vector3 = Vector3(0.72, 0.84, 0.78)
const MACRO_CLARO: Vector3 = Vector3(1.22, 1.14, 0.90)
## Fuerza del relieve propio de la textura (su mapa de normales) sobre la hierba. 0 = sin él.
const RELIEVE: float = 1.5     # con 2,5 algunas briznas del mapa salían como rayitas oscuras sueltas
## Estilos en los que el suelo «de hierba» no es hierba.
const ESTILOS_SIN: Array = ["cueva"]

## Para las herramientas de captura (antes / después): -1 = lo que diga ACTIVA · 0 = apagada · 1 = encendida.
static var forzar: int = -1


static func activa(estilo: String = "bosque") -> bool:
	if ESTILOS_SIN.has(estilo) or not (ACTIVA if forzar < 0 else forzar == 1):
		return false
	return ResourceLoader.exists(COLOR)


## La textura de color de la hierba del suelo: la del terreno si está activa; si no, `de_siempre`.
static func textura(de_siempre: Texture2D, estilo: String = "bosque") -> Texture2D:
	return (load(COLOR) as Texture2D) if activa(estilo) else de_siempre


## Pone en el material del suelo (el ShaderMaterial de `CODIGO_SUELO`) el resto de la receta. No toca `t_hierba` (ver `textura`).
static func aplicar(mat: ShaderMaterial, estilo: String = "bosque") -> void:
	if not activa(estilo):
		return
	mat.set_shader_parameter("esc_hierba", 2.0 / CASILLAS_POR_REPETICION)
	mat.set_shader_parameter("tinte_hierba", TINTE)
	mat.set_shader_parameter("macro_hierba", MACRO)
	mat.set_shader_parameter("macro_oscuro", MACRO_OSCURO)
	mat.set_shader_parameter("macro_claro", MACRO_CLARO)
	if RELIEVE > 0.0 and ResourceLoader.exists(NORMAL):
		mat.set_shader_parameter("normal_hierba", load(NORMAL) as Texture2D)
		mat.set_shader_parameter("usa_normal_hierba", 1.0)
		mat.set_shader_parameter("relieve_hierba_tex", RELIEVE)
