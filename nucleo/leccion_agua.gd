extends RefCounted
## 01/01/2027 · LA LECCIÓN DE AGUA DE MARIMANTA (MS-1145; láminas de docs/conceptos/leccion_agua_marimanta, aceptadas por Pablo: «si aceptado vamos a preparar la prueba»).
## Cuatro momentos en Monte Sumicio, en lugar de «coger el sello y marcharse»: apagar tres lumbres, llenar el abrevadero, partir la peña del camino de Gondemunde y, opcional,
## la hoja cosida (la cuarta página). Aquí solo viven el interruptor y las flags; lo que pasa fuera está en `escenas/leccion_agua_marimanta.gd` y la hoja en `escenas/hoja_cosida_marimanta.gd`.
## ENCENDIDA EN LA RUTA desde el 01/01/2027 (Pablo: «Enciéndela»). Con `activa = false` Monte Sumicio queda como antes. Para jugarla suelta: tools\probar_leccion_agua.cmd.
## Sin `class_name`: se usa con `const LeccionAgua = preload("res://nucleo/leccion_agua.gd")`.

static var activa: bool = true

const APAGAR := "montesumicio.leccion.apagar"
const LLENAR := "montesumicio.leccion.llenar"
const PARTIR := "montesumicio.leccion.partir"
const PASOS: Array = [APAGAR, LLENAR, PARTIR]


static func hecho(paso: String) -> bool:
	return Flags.i().tiene(paso)


## El primer paso sin hacer ("" si ya están los tres). Con la peña partida la lección se da por acabada, aunque Mid se saltara alguno.
static func siguiente() -> String:
	if hecho(PARTIR):
		return ""
	for p in PASOS:
		if not hecho(String(p)):
			return String(p)
	return ""
