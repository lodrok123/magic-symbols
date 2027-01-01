extends RefCounted
## RECORTE EN TRAMA de una maqueta alrededor de la jugadora (el de escenas/terra_fina_plaza.gd, reutilizable): lo que queda entre la cámara
## y ella se vuelve translúcido, y lo pegado a la cámara. La REGLA DEL SUELO (qué no se recorta nunca) la pone cada nivel.
##
##   var recorte := Recorte.new("bool tf_suelo = …;")   # GLSL; tiene a mano tf_y, tf_w (mundo), tf_arriba (normal.y) y oc_jugador (su pecho)
##   recorte.anadir(raiz)                                 # MeshInstance3D y MultiMeshInstance3D que cuelgan de `raiz`
##   recorte.abrir(camara, pecho)                         # cada fotograma
##   recorte.cerrar()                                     # todo opaco (para un encuadre fijo)

## Lo que se abre alrededor de ella (u), con margen.
const HOLGURA_ABRIR := 2.6

var _regla: String
var _fundidos: Dictionary = {}          ## material de la maqueta -> su versión que se abre
var _sombreadores: Dictionary = {}      ## código -> Shader: muchos materiales llevan el mismo, y compilar uno por material alarga la carga
var _trozos: Array[Dictionary] = []     ## cada trozo con su caja y sus materiales que se abren


func _init(regla_suelo: String) -> void:
	_regla = regla_suelo
	Ocluso3D.preparar()


func anadir(raiz: Node) -> void:
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.find_parent("Vecino_*") != null:
			continue
		var abiertos: Array[Material] = []
		for s in mi.mesh.get_surface_count():
			abiertos.append(_abierto(mi.mesh.surface_get_material(s)))
		_trozos.append({"nodo": mi, "caja": mi.global_transform * mi.get_aabb(), "abiertos": abiertos, "abierto": false})
	for mm: MultiMeshInstance3D in raiz.find_children("*", "MultiMeshInstance3D", true, false):
		var material := mm.material_override
		if material == null:
			continue
		var abiertos: Array[Material] = [_abierto(material)]
		_trozos.append({"nodo": mm, "caja": mm.global_transform * mm.get_aabb(), "abiertos": abiertos, "cerrado": material, "abierto": false})


## Cuántos trozos están abiertos ahora (para las pruebas).
func cuantos_abiertos() -> int:
	var n := 0
	for t: Dictionary in _trozos:
		n += 1 if t["abierto"] else 0
	return n


func abrir(camara: Camera3D, pecho: Vector3) -> void:
	if camara == null:
		return
	var ojo := camara.global_position
	for trozo: Dictionary in _trozos:
		var caja: AABB = (trozo["caja"] as AABB).grow(HOLGURA_ABRIR)
		var tapa: bool = caja.has_point(ojo) or ((trozo["caja"] as AABB).end.y > pecho.y - 0.3 and caja.intersects_segment(ojo, pecho) != null)
		if tapa != trozo["abierto"]:
			_poner(trozo, tapa)


func cerrar() -> void:
	for trozo: Dictionary in _trozos:
		if trozo["abierto"]:
			_poner(trozo, false)


func _poner(trozo: Dictionary, abierto: bool) -> void:
	trozo["abierto"] = abierto
	var abiertos: Array[Material] = trozo["abiertos"]
	if trozo["nodo"] is MultiMeshInstance3D:
		var mm: MultiMeshInstance3D = trozo["nodo"]
		mm.material_override = abiertos[0] if abierto else trozo["cerrado"]
		return
	var mi: MeshInstance3D = trozo["nodo"]
	for s in abiertos.size():
		mi.set_surface_override_material(s, abiertos[s] if abierto else null)


func _abierto(mat: Material) -> Material:
	if mat == null:
		return null
	if not _fundidos.has(mat):
		_fundidos[mat] = _fundible(mat)
	return _fundidos[mat]


## El material con el recorte añadido. Los materiales normales pasan por el común del juego (`Ocluso3D.convertir`) pero sin su luz ni su
## recorte, para que se vean como antes.
func _fundible(mat: Material) -> Material:
	var origen := mat
	if mat is BaseMaterial3D:
		origen = Ocluso3D.convertir(mat)
	if not (origen is ShaderMaterial):
		return mat
	var codigo := (origen as ShaderMaterial).shader.code
	var del_comun := codigo.contains("uniform vec4 oc_jugador;")
	if del_comun:
		codigo = codigo.replace("if (oc_jugador.w > 0.0 && !IN_SHADOW_PASS) {", "if (false) {")
		# Ni el ajuste de color de las piezas del bosque (Albedos3D): lo que se abre cambiaba de tono al acercarse Mid.
		codigo = codigo.replace("ta.rgb = albedos_eow(tex_albedo, ta.rgb);", "")
		var luz := codigo.find("void light()")
		if luz >= 0:
			codigo = codigo.substr(0, luz)
	var cabeza := RegEx.create_from_string("void\\s+fragment\\s*\\(\\s*\\)\\s*\\{").search(codigo)
	if cabeza == null:
		return mat
	var recorte := """
	if (!IN_SHADOW_PASS) {
		float tf_trama = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (smoothstep(1.2, 2.4, -VERTEX.z) < tf_trama) {
			discard;
		}
		if (oc_jugador.w > 0.0) {
			vec3 tf_p = (VIEW_MATRIX * vec4(oc_jugador.xyz, 1.0)).xyz;
			float tf_d = length(VERTEX.xy * (tf_p.z / VERTEX.z) - tf_p.xy);
			vec3 tf_w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
			float tf_y = tf_w.y;
			float tf_arriba = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
			""" + _regla + """
			if (!tf_suelo && tf_y > oc_jugador.y - 0.3 && (-VERTEX.z) < (-tf_p.z - 0.5) && tf_d < oc_jugador.w) {
				if (mix(0.12, 1.0, smoothstep(oc_jugador.w * 0.55, oc_jugador.w, tf_d)) < tf_trama) {
					discard;
				}
			}
		}
	}
"""
	var declara := "" if del_comun else "global uniform vec4 oc_jugador;\n"
	var entero := codigo.substr(0, cabeza.get_start()) + declara + cabeza.get_string() + recorte + codigo.substr(cabeza.get_end())
	if not _sombreadores.has(entero):
		var shader := Shader.new()
		shader.code = entero
		_sombreadores[entero] = shader
	var nuevo := origen.duplicate() as ShaderMaterial
	nuevo.shader = _sombreadores[entero]
	return nuevo
