extends RefCounted
## ESTILO COMÚN DE PACKS EN EL JUEGO (5/12/2026, decisión de Pablo: «bosque primero»; docs/COHERENCIA_VISUAL_PACKS_2026-12-05.md).
## El decorado del juego ya comparte un material (Ocluso3D: transparencia ante la jugadora, quemado, viento…). Aquí NO se sustituye:
## se le inyecta el embudo de color por familia que se probó en el piloto V7, igual que hace Albedos3D con su corrección.
##   1) tope de saturación · 2) valor dentro del intervalo de la carta · 3) tinte de familia (solo donde la superficie es de una sola cosa)
##   4) mate: sin metal, rugosidad alta y poco brillo, para que un pack PBR y uno de color plano respondan igual a la luz.
## Se carga con preload (sin class_name: no hace falta abrir el editor para registrarlo).
##   const EstiloComun3D := preload("res://presentacion/estilo_comun_3d.gd")
##   EstiloComun3D.preparar()                      # tras Ocluso3D.preparar(), antes de crear materiales
##   EstiloComun3D.aplicar(material, id, malla)    # por cada material ya convertido de una pieza
##   EstiloComun3D.poner(true|false)               # interruptor en vivo (global): Mayús+F12 en el juego
## Lanzar con `-- sin-estilo-comun` lo deja apagado desde el principio.

const FAMILIAS := preload("res://presentacion/estilo_comun/estilo_comun.gd")
const PARAM := "estilo_comun"
const MARCA := "// ESTILO_COMUN"

## Por familia: [saturación máxima, valor mínimo, valor máximo, fuerza del tinte, tinte]. Carta del bosque (la del piloto V7).
const CARTA_BOSQUE: Dictionary = {
	"piedra": [0.36, 0.16, 0.88, 0.30, Color(0.72, 0.66, 0.50)],
	"corteza": [0.58, 0.10, 0.74, 0.30, Color(0.52, 0.35, 0.21)],
	"madera": [0.58, 0.12, 0.82, 0.30, Color(0.62, 0.40, 0.22)],
	"follaje": [0.78, 0.08, 0.90, 0.0, Color.WHITE],
	"helecho": [0.78, 0.08, 0.90, 0.0, Color.WHITE],
	"copa": [0.78, 0.08, 0.90, 0.0, Color.WHITE],
	"metal": [0.30, 0.12, 0.70, 0.0, Color.WHITE],
	"objeto": [0.70, 0.10, 0.90, 0.0, Color.WHITE],
}
## Carta de las RUINAS (7/12/2026, Pablo: «unifica los materiales»). La referencia es el material maestro del pack de ruinas (piedra_stylescape.gdshader,
## que NO pasa por aquí): piedra gris templada, madera oscura y poco saturada (la opción A del 7/12) y musgo apagado. Lo que llega de otros packs (cajas,
## barriles y velas de Lost Cave, barriles y arcones de sh_, plantas de Stylescape HD, cofres de Fantasy) se acerca a eso: menos saturación, valor más
## bajo (las cajas claras de Lost Cave se iban a blanco al sol) y un tinte de familia algo más fuerte que en el bosque.
const CARTA_RUINAS: Dictionary = {
	"piedra": [0.22, 0.12, 0.78, 0.30, Color(0.62, 0.60, 0.55)],
	"corteza": [0.38, 0.08, 0.58, 0.30, Color(0.40, 0.31, 0.23)],
	"madera": [0.60, 0.38, 0.82, 0.85, Color(1.0, 0.72, 0.44)],     # 7/12, Pablo: «prefiero el tono del barril de explosivos»: ámbar medido en el barril (28°, 0,53, 0,46); las cajas quedan en 24°, 0,55, 0,42. Tinte fuerte: las texturas de Lost Cave y sh_ tiran a rojo o rosa
	"follaje": [0.50, 0.08, 0.72, 0.20, Color(0.46, 0.55, 0.36)],
	"helecho": [0.50, 0.08, 0.72, 0.20, Color(0.46, 0.55, 0.36)],
	"copa": [0.50, 0.08, 0.72, 0.20, Color(0.46, 0.55, 0.36)],
	"metal": [0.20, 0.08, 0.58, 0.0, Color.WHITE],
	"objeto": [0.42, 0.08, 0.72, 0.0, Color.WHITE],
}
## 7/12: familia fija de algunas piezas en las ruinas (trozo del id -> familia).
const ID_RUINAS: Dictionary = {"coin": "metal", "cadena": "metal", "farol": "metal", "lost_table": "madera", "prov_bench": "madera", "prov_stool": "madera",
	"raices": "corteza", "hojas_caidas": "follaje", "shd_grass": "helecho"}
## Piezas propias (Meshy) que son piedra aunque su nombre no lo diga en inglés.
const ID_PIEDRA := ["roca", "piedra", "rocas", "menhir", "losa", "muro", "escombro", "petroglifo", "castro"]

const FUNCION := """
global uniform vec4 estilo_comun;        // ESTILO_COMUN: x = 1 activo
uniform vec4 estilo_fam = vec4(0.0);     // saturación máxima · valor mínimo · valor máximo · fuerza del tinte (x = 0: la pieza queda fuera)
uniform vec3 estilo_tinte : source_color = vec3(1.0);
vec3 estilo_embudo(vec3 col) {
	if (estilo_comun.x < 0.5 || estilo_fam.x <= 0.0) {
		return col;
	}
	float mx = max(col.r, max(col.g, col.b));
	float mn = min(col.r, min(col.g, col.b));
	float sat = (mx - mn) / max(mx, 0.001);
	float lum = dot(col, vec3(0.2126, 0.7152, 0.0722));
	col = mix(vec3(lum), col, min(1.0, estilo_fam.x / max(sat, 0.001)));
	float v = max(col.r, max(col.g, col.b));
	col *= mix(estilo_fam.y, estilo_fam.z, smoothstep(0.02, 0.92, v)) / max(v, 0.001);
	return mix(col, estilo_tinte * clamp(lum * 1.7 + 0.12, 0.0, 1.0), estilo_fam.w);
}
"""

static var activo: bool = true
static var recuento: Dictionary = {}
static var _registrado: bool = false


static func preparar() -> int:
	if not _registrado:
		_registrado = true
		if "sin-estilo-comun" in OS.get_cmdline_user_args():
			activo = false
		RenderingServer.global_shader_parameter_add(PARAM, RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(1.0 if activo else 0.0, 0.0, 0.0, 0.0))
	recuento.clear()
	var hechas := 0
	for cull in ["cull_back", "cull_disabled", "cull_front"]:
		var sh: Shader = Ocluso3D._shader(cull)
		if sh == null:
			continue
		if sh.code.contains(MARCA):
			hechas += 1
			continue
		var codigo: String = sh.code
		var ancla_fn := "void fragment() {"
		var ancla_color := "\tif (fuerza_contacto > 0.0) {\n\t\tfloat base = 1.0 - smoothstep(contacto_altura.x, contacto_altura.y, vy);"
		var ancla_mate := "\tif (piedra_mate > 0.0) {"
		if codigo.count(ancla_fn) != 1 or codigo.count(ancla_color) != 1 or codigo.count(ancla_mate) != 1:
			push_warning("EstiloComun3D: el shader común ha cambiado y no se puede parchear (%s)" % cull)
			continue
		codigo = codigo.replace(ancla_fn, FUNCION + ancla_fn)
		# Antes del contacto con el suelo, la paleta de copas, el quemado y el disolver: todo eso sigue mandando sobre el color ya normalizado.
		codigo = codigo.replace(ancla_color, "\ta.rgb = estilo_embudo(a.rgb);   " + MARCA + "\n" + ancla_color)
		codigo = codigo.replace(ancla_mate, "\tif (estilo_comun.x > 0.5 && estilo_fam.x > 0.0) {\n\t\tMETALLIC = 0.0;\n\t\tROUGHNESS = max(ROUGHNESS, 0.90);\n\t\tSPECULAR *= 0.40;\n\t}\n" + ancla_mate)
		sh.code = codigo
		hechas += 1
	return hechas


static func poner(encendido: bool) -> void:
	activo = encendido
	if _registrado:
		RenderingServer.global_shader_parameter_set(PARAM, Vector4(1.0 if activo else 0.0, 0.0, 0.0, 0.0))


## Familia de un material YA convertido por Ocluso3D (ha perdido el nombre: se mira su textura, su recorte y el nombre de la pieza y de la malla).
static func familia_de(mat: ShaderMaterial, id: String, malla: String, ruinas: bool = false) -> String:
	var tex = mat.get_shader_parameter("tex_albedo")
	var nombre_tex: String = (tex as Texture2D).resource_path.get_file() if tex is Texture2D else ""
	var recorte = mat.get_shader_parameter("recorte")
	var d := {"tex": tex, "color": Color.WHITE, "alfa": recorte != null and float(recorte) > 0.0, "vcol": false, "nombres": nombre_tex}
	if ruinas:
		# 7/12: piezas del vestido de ruinas que el clasificador general pone en otra familia (vistas con ESTILO_DEPURA=1)
		for k in ID_RUINAS:
			if id.contains(k):
				return String(ID_RUINAS[k])
	if not id.begins_with("pn_") and not id.begins_with("lost_") and not id.begins_with("shd_") and not id.begins_with("fe_"):
		# Piezas propias: una sola textura para todo el objeto (tronco y copa juntos). Solo se distingue la piedra; el resto, color normalizado sin tinte.
		for p in ID_PIEDRA:
			if id.contains(p):
				return "piedra"
		if ruinas:
			# 7/12: en las ruinas, los muebles de sh_ y los propios (barril, caja, arcón, mesa…) son madera, como los de Lost Cave
			for p in FAMILIAS.P_MADERA + ["arcon", "mesa", "banco", "estante", "paja"]:
				if id.contains(p):
					return "madera"
		return "follaje" if d["alfa"] else "objeto"
	return FAMILIAS.familia(d, id, malla)


static func aplicar(mat: Material, id: String, malla: String = "", carta: Dictionary = CARTA_BOSQUE) -> void:
	if not (mat is ShaderMaterial) or not Ocluso3D.es_comun(mat):
		return
	var sm := mat as ShaderMaterial
	var emision = sm.get_shader_parameter("emision")
	if emision is Color and ((emision as Color).r + (emision as Color).g + (emision as Color).b) > 0.01:
		return      # lo que emite luz se deja como está
	var fam := familia_de(sm, id, malla, carta == CARTA_RUINAS)
	var f: Array = carta.get(fam, carta["objeto"])
	# 7/12: para la lámina de maderas, `ESTILO_MADERA=sat,vmin,vmax,fuerza[,r,g,b]` sustituye la fila de la madera de la carta de ruinas (solo pruebas)
	if fam == "madera" and carta == CARTA_RUINAS and OS.has_environment("ESTILO_MADERA"):
		var v: PackedFloat64Array = OS.get_environment("ESTILO_MADERA").split_floats(",")
		if v.size() == 4:
			f = [v[0], v[1], v[2], v[3], f[4]]
		elif v.size() == 7:
			f = [v[0], v[1], v[2], v[3], Color(v[4], v[5], v[6])]
	sm.set_shader_parameter("estilo_fam", Vector4(f[0], f[1], f[2], f[3]))
	sm.set_shader_parameter("estilo_tinte", f[4])
	recuento[fam] = int(recuento.get(fam, 0)) + 1
	if OS.has_environment("ESTILO_DEPURA"):
		print("ESTILO3D %s · %s · %s" % [id, malla, fam])
