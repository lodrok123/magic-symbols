extends RefCounted
## Adaptador reutilizable por nivel. Recibe materiales de instancia, nunca escenas.
const Perfil = preload("res://presentacion/biomas/perfil.gd")
const PERFILES := {
	"bosque": preload("res://presentacion/biomas/bosque.tres"),
	"pantano": preload("res://presentacion/biomas/pantano.tres"),
	"cueva": preload("res://presentacion/biomas/cueva.tres"),
	"ruinas": preload("res://presentacion/biomas/ruinas.tres"),
	"montana": preload("res://presentacion/biomas/montana.tres"),
	"fundicion": preload("res://presentacion/biomas/fundicion.tres"),
	"hielo": preload("res://presentacion/biomas/hielo.tres")
}
const ALIAS := {"mazmorra":"ruinas","mazmorra_techada":"ruinas","cueva_lava":"fundicion",
	"cueva_goblin":"cueva","cueva_hielo":"hielo","cueva_ruinas":"ruinas","santuario":"ruinas",
	"montaña":"montana","fuego":"fundicion","fundición":"fundicion"}
var _cambios: Array = []
var _viento := Vector4.ZERO
var _hierba: Node
var _activo := false

static func resolver(estilo: String, zona: String = "") -> Perfil:
	var id := estilo.strip_edges().to_lower()
	var luz := zona.strip_edges().to_lower()
	if id == "cueva" and luz.begins_with("cueva_"):
		id = luz
	elif id in ["","bosque"] and (luz in ALIAS or luz in PERFILES):
		id = luz
	return PERFILES.get(ALIAS.get(id,id),PERFILES.bosque)

func _propiedad(obj: Object,clave: String,valor: Variant) -> void:
	_cambios.append([obj,clave,obj.get(clave),false])
	obj.set(clave,valor)

func _uniformes(mat: ShaderMaterial, valores: Dictionary) -> void:
	if mat == null or mat.shader == null:
		return
	for campo in mat.shader.get_shader_uniform_list():
		var clave: String = campo.name
		if not valores.has(clave):
			continue
		_cambios.append([mat,clave,mat.get_shader_parameter(clave),true])
		mat.set_shader_parameter(clave,valores[clave])

func restaurar() -> void:
	if not _activo:
		return
	while not _cambios.is_empty():
		var c: Array = _cambios.pop_back()
		if not is_instance_valid(c[0]):
			continue
		if c[3]:
			c[0].set_shader_parameter(c[1],c[2])
		else:
			c[0].set(c[1],c[2])
	if is_instance_valid(_hierba):
		Ocluso3D.poner_viento_global(Vector2(_viento.x,_viento.y),_viento.z)
		_hierba.set_rafaga(Vector4.ZERO)
	_hierba = null
	_activo = false

## Cada entrada es opcional, para admitir interiores sin agua o niveles sin hierba.
func aplicar(p: Perfil, destino: Dictionary) -> void:
	restaurar()
	if p == null:
		return
	_activo = true
	var sol: DirectionalLight3D = destino.get("sol")
	var env: Environment = destino.get("entorno")
	var zona: Dictionary = LuzZona3D.ZONAS.get(p.zona_luz,LuzZona3D.ZONAS.bosque)
	if sol != null:
		_propiedad(sol,"light_color",zona.sol_color)
		_propiedad(sol,"light_energy",sol.light_energy*float(zona.sol_energia))
	if env != null:
		_propiedad(env,"ambient_light_color",zona.ambiente_arriba)
		_propiedad(env,"ambient_light_energy",env.ambient_light_energy*float(zona.ambiente_energia)/0.6)
	var suelo: ShaderMaterial = destino.get("suelo")
	if suelo != null:
		var valores := {"humedad_rio":p.humedad,"bioma_musgo":p.musgo,"bioma_humedad":p.humedad}
		for par in [["tinte_hierba",p.hierba],["tinte_tierra",p.tierra],["tinte_arena",p.arena]]:
			var anterior = suelo.get_shader_parameter(par[0])
			valores[par[0]] = par[1]*(anterior if anterior is Vector3 else Vector3.ONE)
		_uniformes(suelo,valores)
	for mat in destino.get("agua",[]):
		_uniformes(mat,{"filtro_dens":p.densidad,"filtro_opacidad":p.opacidad,"filtro_hondo":p.agua,
			"bioma_flujo":p.corriente})
	_uniformes(destino.get("atmosfera"),{"bioma_bruma":Vector3(p.bruma.r,p.bruma.g,p.bruma.b),
		"bioma_niebla":p.niebla,"bioma_haces":p.haces})
	for mat in destino.get("vegetacion",[]):
		_uniformes(mat,{"bioma_hierba":p.hierba,"bioma_densidad":p.vegetacion})
	for nodo in destino.get("grupos",[]):
		if nodo is MultiMeshInstance3D and nodo.multimesh != null:
			_propiedad(nodo.multimesh,"visible_instance_count",roundi(nodo.multimesh.instance_count*p.vegetacion))
	_uniformes(destino.get("hojas"),{"bioma_cantidad":p.hojas})
	_uniformes(destino.get("particulas"),{"bioma_cantidad":p.particulas,"bioma_caida":p.caida,
		"bioma_polvo":Vector3(p.color_particula.r,p.color_particula.g,p.color_particula.b)})
	_hierba = destino.get("hierba")
	if _hierba != null:
		_viento = Ocluso3D.viento_global()
		Ocluso3D.poner_viento_global(Vector2(_viento.x,_viento.y),_viento.z*p.viento)
		_hierba.set_rafaga(Vector4.ZERO)
