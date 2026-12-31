@tool
extends EditorScenePostImport

## Post-importación de las once piezas de botín de Meshy (31/12, hoja `materiales_botin`). Va puesto en el `import_script/path` del `.import` de su .glb, así que vale en todos los sitios
## donde sale la pieza (botín suelto, adorno, escenas), sobrevive a re-hornear `arte/piezas/<id>.tscn` y a reinstalar el modelo, y no cuesta nada al soltarlas.
## · Todas: una emisión floja de su propio color, para que en la penumbra de la cueva no se queden negras.
## · `baba_limo` y `resina` (Meshy las deja opacas): brillo húmedo, luz que atraviesa y algo de alfa, escribiendo profundidad para que no se dibujen mal consigo mismas.

const LUZ_PROPIA: float = 0.14
## id de la pieza -> [alfa, emisión propia, contraluz, rugosidad]
const TRANSLUCIDAS: Dictionary = {
	"baba_limo": [0.86, 0.05, Color(0.45, 0.75, 0.2), 0.10],
	"resina": [0.90, 0.06, Color(0.95, 0.6, 0.12), 0.12],
}


func _post_import(escena: Node) -> Object:
	for n in escena.find_children("*", "", true, false):
		if n is ImporterMeshInstance3D and (n as ImporterMeshInstance3D).mesh != null:
			var malla: ImporterMesh = (n as ImporterMeshInstance3D).mesh
			for s in range(malla.get_surface_count()):
				_ajustar(malla.get_surface_material(s))
		elif n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var m: Mesh = (n as MeshInstance3D).mesh
			for s in range(m.get_surface_count()):
				_ajustar(m.surface_get_material(s))
	return escena


func _ajustar(material: Material) -> void:
	var m: BaseMaterial3D = material as BaseMaterial3D
	if m == null:
		return
	m.emission_enabled = true
	m.emission = Color.WHITE
	m.emission_texture = m.albedo_texture
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_energy_multiplier = LUZ_PROPIA
	var id: String = get_source_file().get_file().get_basename()
	if not TRANSLUCIDAS.has(id):
		return
	var a: Array = TRANSLUCIDAS[id]
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	m.cull_mode = BaseMaterial3D.CULL_BACK
	m.albedo_color = Color(1.0, 1.0, 1.0, float(a[0]))
	m.metallic = 0.0
	m.metallic_texture = null
	m.roughness_texture = null
	m.roughness = float(a[3])
	m.emission_energy_multiplier = float(a[1])
	m.backlight_enabled = true
	m.backlight = a[2]
