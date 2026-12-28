extends RefCounted
## Punto único de activación. Los llamadores conservan los contratos anteriores.
const Calidad = preload("res://nucleo/calidad_elementos.gd")
const Agua = preload("res://presentacion/elementos/agua_base_3d.gd")
const Gotas = preload("res://presentacion/elementos/agua_volumen_3d.gd")
const VAPOR = preload("res://presentacion/elementos/vapor_suave.gdshader")
const Nube = preload("res://mundo/vapor_material_3d.gd")
const Gas = preload("res://presentacion/elementos/gas_visual_3d.gd")
const Recursos = preload("res://presentacion/elementos/recursos_elementales.gd")

static func crear_nube(padre: Node, pos: Vector3, cantidad: float, simulacion: AguaSim3D, guardado: Dictionary = {}) -> Node:
	Calidad.valores()
	if not Calidad.activa: return null
	Nube.presentar = presentar_nube
	return Nube.crear(padre,pos,cantidad,simulacion,guardado)

static func presentar_nube(nube: Node) -> void:
	if not Calidad.activa: return
	var gas := Gas.new()
	gas.escala_densidad = 0.025
	gas.seguir_calidad = true
	nube.add_child(gas)
	gas.enlazar(nube.campo)
	gas.material.set_shader_parameter("extincion",9.0)
	gas.material.set_shader_parameter("borde_fundido",0.3)      # 28/12: sin esto la nube enseña su caja (rectángulos grises)
	gas.material.set_shader_parameter("muestras",int(Calidad.valores().gas_muestras))
	nube.visual = gas

static func crear_agua() -> AguaRender3D:
	Calidad.valores()
	Nube.presentar = presentar_nube
	return Agua.new() if Calidad.activa else AguaRender3D.new()

static func crear_gotas() -> AguaMetaballs3D:
	Calidad.valores()
	return Gotas.new() if Calidad.activa else AguaMetaballs3D.new()

static func preparar_vapor(emisor: GPUParticles3D, hoja: Texture2D) -> void:
	Calidad.valores()
	if not Calidad.activa or hoja == null: return
	var m: ShaderMaterial = Recursos.vapor(hoja,0.65 if HumoRegla.capas.get("vapor", false) else 1.0)
	emisor.draw_pass_1 = emisor.draw_pass_1.duplicate()
	emisor.draw_pass_1.material = m
