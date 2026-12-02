extends RefCounted
## TIERRA DEL TERRENO (2/12/2026, Pablo, tras aceptar la hierba y la arena: «ahora con la tierra haz lo mismo con la candidata»).
## El suelo de tierra deja la textura de grano duro (arte/suelo_meshy/tierra_arriba.png) y usa la capa de tierra del TERRENO de Pure Nature
## (Meadows, Mud01), con su mapa de normales. Misma receta que la hierba y la arena (presentacion/hierba_terreno.gd, arena_terreno.gd).
## Ojo: el 26/11 Pablo dijo «la tierra no la toques» (hablando de su relieve); este cambio lo pide él el 2/12 y se apaga con ACTIVA = false.
##
## Texturas: arte/pure_nature/suelo/ (fuera de git). Se generan con tools/ue_exportar_suelo_landscape.py y
## `python tools/preparar_suelo_landscape.py Meadows Mud01 tierra_terreno`. Si faltan, o con ACTIVA = false, la tierra es la de siempre.
## Se usa con `const TierraTerreno = preload("res://presentacion/tierra_terreno.gd")`.

const ACTIVA: bool = true
const COLOR: String = "res://arte/pure_nature/suelo/tierra_terreno.png"
const NORMAL: String = "res://arte/pure_nature/suelo/tierra_terreno_normal.png"
## Casillas de mundo que cubre una repetición de la textura (el resto del suelo repite cada 2).
const CASILLAS_POR_REPETICION: float = 2.0
## Tinte sobre la textura (multiplica, en lineal). (1, 1, 1) = la tierra de Meadows tal cual. Es un Vector3: a un vec3 de shader nunca se le pasa un Color.
const TINTE: Vector3 = Vector3(1.0, 1.0, 1.0)
## Manchas de tono a gran escala (0 = ninguna · 1 = las dos puntas enteras): zonas algo más oscuras y zonas más claras.
const MACRO: float = 1.0
const MACRO_OSCURO: Vector3 = Vector3(0.80, 0.78, 0.76)
const MACRO_CLARO: Vector3 = Vector3(1.12, 1.08, 1.0)
## Fuerza del relieve propio de la textura (su mapa de normales) sobre la tierra. 0 = sin él (y sin el de la tierra de antes).
const RELIEVE: float = 0.6
## Estilos en los que el suelo de «tierra» no es tierra (la cueva lo pinta de roca y el pantano de barro).
const ESTILOS_SIN: Array = ["cueva", "pantano"]

## Para las herramientas de captura (antes / después): -1 = lo que diga ACTIVA · 0 = apagada · 1 = encendida.
static var forzar: int = -1


static func activa(estilo: String = "bosque") -> bool:
	if ESTILOS_SIN.has(estilo) or not (ACTIVA if forzar < 0 else forzar == 1):
		return false
	return ResourceLoader.exists(COLOR)


## La textura de color de la tierra del suelo: la del terreno si está activa; si no, `de_siempre`.
static func textura(de_siempre: Texture2D, estilo: String = "bosque") -> Texture2D:
	return (load(COLOR) as Texture2D) if activa(estilo) else de_siempre


## Pone en el material del suelo (el ShaderMaterial de `CODIGO_SUELO`) el resto de la receta. No toca `t_tierra` (ver `textura`).
## Va DESPUÉS de montar la tierra de siempre: sustituye su mapa de normales por el de la tierra del terreno.
static func aplicar(mat: ShaderMaterial, estilo: String = "bosque") -> void:
	if not activa(estilo):
		return
	mat.set_shader_parameter("esc_tierra", 2.0 / CASILLAS_POR_REPETICION)
	mat.set_shader_parameter("tinte_tierra", TINTE)
	mat.set_shader_parameter("macro_tierra", MACRO)
	mat.set_shader_parameter("macro_tierra_oscuro", MACRO_OSCURO)
	mat.set_shader_parameter("macro_tierra_claro", MACRO_CLARO)
	mat.set_shader_parameter("tierra_terreno", 1.0)
	if RELIEVE > 0.0 and ResourceLoader.exists(NORMAL):
		mat.set_shader_parameter("normal_tierra", load(NORMAL) as Texture2D)
		mat.set_shader_parameter("usa_normal_tierra", 1.0)
		mat.set_shader_parameter("relieve_tierra_tex", RELIEVE)
	else:
		mat.set_shader_parameter("usa_normal_tierra", 0.0)
