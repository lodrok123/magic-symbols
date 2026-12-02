extends RefCounted
## ARENA DEL TERRENO (2/12/2026, Pablo: «revisa si esta técnica puede ser aprovechable en otros suelos» → «sí, la arena»).
## El suelo de «camino» (la arena de los caminos y de la orilla del agua) deja la lámina pintada (arte/suelo_meshy/path_arriba.png) y usa la capa de
## arena del TERRENO de Pure Nature (Meadows, Sand01), con su mapa de normales. Misma receta que la hierba (presentacion/hierba_terreno.gd):
## una textura suave, un tinte, manchas de tono a gran escala y su relieve propio.
##
## Texturas: arte/pure_nature/suelo/ (fuera de git). Se generan con tools/ue_exportar_suelo_landscape.py y
## `python tools/preparar_suelo_landscape.py Meadows Sand01 arena_terreno`. Si faltan, o con ACTIVA = false, la arena es la de siempre.
## Se usa con `const ArenaTerreno = preload("res://presentacion/arena_terreno.gd")`.

const ACTIVA: bool = true
const COLOR: String = "res://arte/pure_nature/suelo/arena_terreno.png"
const NORMAL: String = "res://arte/pure_nature/suelo/arena_terreno_normal.png"
## Casillas de mundo que cubre una repetición de la textura (el resto del suelo repite cada 2).
const CASILLAS_POR_REPETICION: float = 2.0
## Tinte sobre la textura (multiplica, en lineal). (1, 1, 1) = la arena de Meadows tal cual, que es más pálida y gris que la del juego.
## Es un Vector3: a un vec3 de shader nunca se le pasa un Color.
const TINTE: Vector3 = Vector3(1.22, 1.13, 0.88)     # más clara y cálida: hacia el dorado de la arena pintada de antes (tal cual quedaba gris)
## Manchas de tono a gran escala (0 = ninguna · 1 = las dos puntas enteras): zonas algo más tostadas y zonas más claras.
const MACRO: float = 1.0
const MACRO_OSCURO: Vector3 = Vector3(0.90, 0.84, 0.74)
const MACRO_CLARO: Vector3 = Vector3(1.08, 1.06, 1.0)
## Fuerza del relieve propio de la textura (su mapa de normales) sobre la arena. 0 = sin él.
const RELIEVE: float = 0.3     # con 1 las ondas anchas del mapa pillaban la luz y salían manchas blancas de brillo
## Estilos en los que el suelo de «camino» no es arena (la cueva lo pinta de roca y el pantano de barro).
const ESTILOS_SIN: Array = ["cueva", "pantano"]

## Para las herramientas de captura (antes / después): -1 = lo que diga ACTIVA · 0 = apagada · 1 = encendida.
static var forzar: int = -1


static func activa(estilo: String = "bosque") -> bool:
	if ESTILOS_SIN.has(estilo) or not (ACTIVA if forzar < 0 else forzar == 1):
		return false
	return ResourceLoader.exists(COLOR)


## La textura de color de la arena del suelo: la del terreno si está activa; si no, `de_siempre`.
static func textura(de_siempre: Texture2D, estilo: String = "bosque") -> Texture2D:
	return (load(COLOR) as Texture2D) if activa(estilo) else de_siempre


## Pone en el material del suelo (el ShaderMaterial de `CODIGO_SUELO`) el resto de la receta. No toca `t_camino` (ver `textura`).
static func aplicar(mat: ShaderMaterial, estilo: String = "bosque") -> void:
	if not activa(estilo):
		return
	mat.set_shader_parameter("esc_arena", 2.0 / CASILLAS_POR_REPETICION)
	mat.set_shader_parameter("tinte_arena", TINTE)
	mat.set_shader_parameter("macro_arena", MACRO)
	mat.set_shader_parameter("macro_arena_oscuro", MACRO_OSCURO)
	mat.set_shader_parameter("macro_arena_claro", MACRO_CLARO)
	if RELIEVE > 0.0 and ResourceLoader.exists(NORMAL):
		mat.set_shader_parameter("normal_arena", load(NORMAL) as Texture2D)
		mat.set_shader_parameter("usa_normal_arena", 1.0)
		mat.set_shader_parameter("relieve_arena_tex", RELIEVE)
