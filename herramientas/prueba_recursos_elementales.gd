extends SceneTree
const Recursos = preload("res://presentacion/elementos/recursos_elementales.gd")
const Base = preload("res://presentacion/elementos/base_elementos.gd")
const Vapor = preload("res://presentacion/elementos/vapor_compuesto_3d.gd")
const Superficie = preload("res://presentacion/elementos/superficie_liquida.gd")
const SuperficieAnterior = preload("res://laboratorios/agua_vapor_completo/superficie_liquida.gd")
var fallos: int = 0
var comprobaciones: int = 0

func _initialize() -> void: call_deferred("ejecutar")
func verificar(si: bool, texto: String) -> void:
	comprobaciones+=1
	if not si: fallos+=1; print("FALLO: ",texto)

func ejecutar() -> void:
	var m: ShaderMaterial = Recursos.liquido()
	verificar(m.get_shader_parameter("causticas")==Recursos.CAUSTICAS,"cáusticas conectadas al material completo")
	verificar(m.get_shader_parameter("flujo")==Recursos.FLUJO,"flujo conectado al material completo")
	for nombre in Recursos.Paleta.uniforms(): verificar(m.get_shader_parameter(nombre)==Recursos.Paleta.uniforms()[nombre],"paleta compartida: "+nombre)
	verificar(Recursos.HOJA.get_width()==768 and Recursos.HOJA.get_height()==512,"atlas de vapor coincide con 6x4 fotogramas de 128")
	var otro: ShaderMaterial = Recursos.liquido()
	m.set_shader_parameter("bandas",7.0)
	verificar(otro.get_shader_parameter("bandas")==3.0 and otro.get_shader_parameter("flujo")==m.get_shader_parameter("flujo"),"parámetros aislados y texturas compartidas entre materiales")
	var gotas := Base.crear_gotas()
	root.add_child(gotas)
	gotas.set_process(false)
	var e: GPUParticles3D = gotas.chorro(Vector3.ZERO,Vector3.UP)
	var real: ShaderMaterial = gotas.emisores[e.get_instance_id()].malla.material_override
	verificar(real.get_shader_parameter("causticas")==Recursos.CAUSTICAS and real.get_shader_parameter("flujo")==Recursos.FLUJO,"emisor real lleva las dos texturas del laboratorio")
	gotas.free()
	for contacto in [false,true]:
		var vapor := Vapor.new()
		vapor.contacto=contacto
		root.add_child(vapor)
		vapor.set_process(false)
		vapor.emitir(Vector3.ZERO)
		var hoja: GPUParticles3D = vapor.get_child(0)
		var material: ShaderMaterial = hoja.draw_pass_1.material
		verificar(is_equal_approx(float(material.get_shader_parameter("suavidad_contacto")),0.4 if contacto else 0.0),"contacto de la hoja respeta el interruptor "+str(contacto))
		verificar(material.get_shader_parameter("hoja")==Recursos.HOJA,"vapor usa la misma hoja sin duplicar la textura")
		vapor.free()
	var automatico := Vapor.new()
	root.add_child(automatico)
	automatico.emitir(Vector3.ZERO)
	var humo: Node = automatico.get_child(1)
	# El nodo promovido avanza el emisor procedural en uso independiente.
	verificar(automatico.is_processing(),"vapor colocado fuera del banco tiene reloj automático")
	automatico._process(0.1)
	verificar(humo.vivas()>0,"el reloj automático emite bocanadas")
	automatico.free()
	var puntos: Array[Vector3] = [Vector3(1,1,1.5),Vector3(1.2,1,1.5)]
	var generador := Superficie.new()
	var anterior := SuperficieAnterior.new()
	var nueva: Array = generador.construir(puntos,0.3).surface_get_arrays(0)
	var vieja: Array = anterior.construir(puntos,0.3).surface_get_arrays(0)
	var v: PackedVector3Array = nueva[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = nueva[Mesh.ARRAY_NORMAL]
	var ids: PackedInt32Array = nueva[Mesh.ARRAY_INDEX]
	verificar(ids.size()==generador.triangulos*3 and v.size()<ids.size(),"superficie indexada reutiliza los cruces")
	var igual: bool = ids.size()==vieja[Mesh.ARRAY_VERTEX].size()
	for i in range(ids.size()):
		igual=igual and v[ids[i]].distance_to(vieja[Mesh.ARRAY_VERTEX][i])<0.00001 and n[ids[i]].distance_to(vieja[Mesh.ARRAY_NORMAL][i])<0.00001
	verificar(igual,"indexación conserva todos los triángulos y normales de la superficie anterior")
	verificar(generador.bytes_malla<generador.triangulos*3*24,"indexación reduce bytes de geometría incluidos índices")
	print("Malla: ",generador.triangulos," triángulos / ",generador.vertices_unicos," vértices / ",generador.bytes_malla," bytes frente a ",generador.triangulos*3*24)
	var agua := Base.crear_agua()
	root.add_child(agua)
	agua.enlazar(null)
	verificar(agua.mesh==null,"sin simulación no se accede a un material inexistente")
	agua.free()
	await process_frame
	print("Recursos elementales: ",comprobaciones," comprobaciones. TOTAL DE FALLOS: ",fallos)
	quit(1 if fallos>0 else 0)
