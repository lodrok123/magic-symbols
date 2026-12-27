extends RefCounted
## PALETA DE LA NATURALEZA DEL CHAMÁN (27/12/2026): el ÚNICO sitio con sus colores. Esmeralda y verde hoja, luz crema-dorada y sombra verde azulada; nada de blanco ni negro puros.
## (El veneno del druida es lima con sombra ciruela: no se mezclan.) Los shaders `natura_*` reciben estos colores por `material()`; las mallas de Blender solo llevan máscaras.

const SOMBRA: Color = Color(0.02, 0.21, 0.22)        ## verde azulado
const ESMERALDA: Color = Color(0.06, 0.52, 0.27)
const HOJA: Color = Color(0.30, 0.72, 0.15)
const LUZ: Color = Color(0.76, 0.95, 0.38)
const CREMA: Color = Color(0.98, 0.93, 0.66)
const ORO: Color = Color(0.95, 0.70, 0.18)
const ENVES: Color = Color(0.40, 0.66, 0.46)         ## el revés de las hojas, más pálido y frío
const TALLO_SOMBRA: Color = Color(0.03, 0.18, 0.13)
const TALLO: Color = Color(0.20, 0.45, 0.13)
const TALLO_LUZ: Color = Color(0.58, 0.76, 0.24)
const LINEA: Color = Color(0.36, 1.0, 0.30)          ## la luz del sello y la onda
const RESPLANDOR: Color = Color(0.16, 0.78, 0.26)
const MENTA_SOMBRA: Color = Color(0.30, 0.80, 0.42)  ## las cruces de cura: menta claro luminoso
const MENTA: Color = Color(0.56, 0.98, 0.54)
const MENTA_LUZ: Color = Color(0.84, 1.0, 0.72)
const POLVO_SOMBRA: Color = Color(0.33, 0.28, 0.24)  ## polvo de pasos: beige tierra con sombra marrón gris (viñeta 5 del druida); sin ciruela ni verde
const POLVO: Color = Color(0.53, 0.45, 0.35)
const POLVO_LUZ: Color = Color(0.69, 0.60, 0.47)
const POLVO_CLARO: Color = Color(0.80, 0.73, 0.59)
# con fuego (rojo-naranja, no amarillo)
const FUEGO: Color = Color(0.90, 0.20, 0.04)
const BRASA: Color = Color(1.0, 0.38, 0.05)
const CENIZA: Color = Color(0.14, 0.07, 0.06)

const RUTA: String = "res://presentacion/vfx/toy/"


## Material con el shader `natura_<nombre>` y la paleta puesta (los uniformes que el shader no tenga se ignoran).
static func material(nombre: String, extra: Dictionary = {}, prioridad: int = 0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(RUTA + "natura_" + nombre + ".gdshader") as Shader
	m.render_priority = prioridad
	var colores: Dictionary = {"c_sombra": SOMBRA, "c_esmeralda": ESMERALDA, "c_hoja": HOJA, "c_luz": LUZ, "c_crema": CREMA, "c_oro": ORO, "c_enves": ENVES,
		"c_tallo_sombra": TALLO_SOMBRA, "c_tallo": TALLO, "c_tallo_luz": TALLO_LUZ, "c_menta_sombra": MENTA_SOMBRA, "c_menta": MENTA, "c_menta_luz": MENTA_LUZ,
		"c_fuego": FUEGO, "c_brasa": BRASA, "c_ceniza": CENIZA}
	for k in colores:
		m.set_shader_parameter(k, colores[k])
	for k in extra:
		m.set_shader_parameter(k, extra[k])
	return m
