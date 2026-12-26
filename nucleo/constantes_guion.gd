class_name ConstantesGuion
extends RefCounted
## Las constantes (y el texto) de un script INCLUIDAS las de sus scripts base.
##
## `Script.get_script_constant_map()` y `Script.source_code` solo devuelven lo del PROPIO script, no lo heredado. Eso importa desde que
## la maqueta (`presentacion/prueba_test2.gd`, 22/12/2026) y `escenas/puzle.gd` (21/12/2026) son cadenas de herencia de varias capas: sus
## constantes (VEL_ANDAR, ALTO, CLAVES…) viven en las capas base, y un lector que use `get_script_constant_map()` a secas las pierde EN SILENCIO
## (con `.get(clave, valor_por_defecto)` se queda con el valor por defecto). Tampoco las ven los niveles que heredan de la maqueta.
## Siempre que haya que leer constantes de un script que puede ser una cadena (o una subclase de una), pasa por aquí.


## Todas las constantes del script y de sus bases. Si una clave está en varios, gana la del más derivado (como en el lenguaje).
static func de(guion: Script) -> Dictionary:
	var k: Dictionary = {}
	while guion != null:
		var m: Dictionary = guion.get_script_constant_map()
		for clave in m:
			if not k.has(clave):
				k[clave] = m[clave]
		guion = guion.get_base_script()
	return k


## El texto de todas las capas del script, concatenado (para las pruebas que comprueban que cierto código existe).
static func fuente(guion: Script) -> String:
	var t: String = ""
	while guion != null:
		t += guion.source_code + "\n"
		guion = guion.get_base_script()
	return t
