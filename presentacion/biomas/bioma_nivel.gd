extends Node
## Componente opcional para escenas 3D basadas en prueba_test2.gd.
## Añadir como hijo del nivel. Si no se asigna un recurso, resuelve estilo y zona_luz.
const Biomas = preload("res://presentacion/biomas/configuracion.gd")
@export var perfil: Biomas.Perfil
@export var activo := true
var configuracion := Biomas.new()

func _ready() -> void:
	# Los materiales de agua se crean después de enlazar la simulación.
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree() and activo:
		aplicar(perfil)

func aplicar(elegido: Biomas.Perfil = null) -> void:
	var nivel = get_parent()
	if not ("estilo" in nivel and "zona_luz" in nivel and "_mat_suelo" in nivel):
		push_error("Bioma visual requiere un nivel de prueba_test2.gd como padre")
		return
	var agua := []
	var rio = nivel.get("_agua_render")
	if rio != null:
		for mat in [rio.material_override,rio.get("_material_redondo"),rio.get("_mat_pared")]:
			if mat is ShaderMaterial and not agua.has(mat):
				agua.append(mat)
	var p := elegido if elegido != null else Biomas.resolver(nivel.estilo,nivel.zona_luz)
	configuracion.aplicar(p,{"entorno":nivel.get("_env"),"sol":nivel.get("_sol"),
		"suelo":nivel._mat_suelo,"agua":agua,"hierba":nivel.get("_hierba")})

func restaurar() -> void:
	configuracion.restaurar()

func _exit_tree() -> void:
	restaurar()
