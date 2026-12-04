extends SceneTree
const Orilla = preload("res://laboratorios/agua_vapor_completo/orilla_dinamica.gd")
const AguaNueva = preload("res://laboratorios/agua_vapor_completo/agua_experimental.gd")
const Gas = preload("res://laboratorios/agua_vapor_completo/campo_gas.gd")
const GasVisual = preload("res://laboratorios/agua_vapor_completo/gas_visual.gd")
const Particulas = preload("res://laboratorios/agua_vapor_completo/particulas_liquidas.gd")
const Superficie = preload("res://laboratorios/agua_vapor_completo/superficie_liquida.gd")
const Vapor = preload("res://laboratorios/agua_vapor_completo/vapor_experimental.gd")
const Metaballs = preload("res://laboratorios/agua_vapor_completo/metaballs_referencia.gd")
var fallos: int = 0
var comprobaciones: int = 0


func _ok(condicion: bool, texto: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		print("FALLO: ", texto)


func _initialize() -> void:
	call_deferred("_ejecutar")


func _ejecutar() -> void:
	var sim := AguaSim3D.new()
	sim.configurar(6, 6, 1, 1.0, func(_c: Vector2i) -> float: return 0.0, func(c: Vector2i) -> bool: return c.x == 0 or c.y == 0 or c.x == 5 or c.y == 5)
	for c in [Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 2)]: sim.llenar_casilla(c, 0.5)
	_ok(Orilla.campo(sim, Vector2(1.5, 1.5)) > 0.0, "el agua real genera superficie")
	_ok(Orilla.campo(sim, Vector2(4.5, 4.5)) < 0.0, "el campo no inventa un charco lejos del agua")
	_ok(Orilla.campo(sim, Vector2(0.5, 1.5)) < 0.0, "la superficie no invade una pared")
	var m: ArrayMesh = Orilla.crear(sim, Rect2i(0, 0, 6, 6))
	_ok(m.get_surface_count() == 1, "la orilla produce una malla dinámica")
	var antes: float = sim.volumen_total()
	var agua := AguaNueva.new()
	root.add_child(agua)
	agua.enlazar(sim)
	agua.set_process(false)
	_ok(agua.subidas == 2, "inicialización de dos texturas")
	agua._leer(false)
	_ok(agua.subidas == 2, "sin cambio no hay subida redundante")
	var topologia: int = agua.mallas_superficie
	var regiones: int = agua.reconstrucciones
	agua._leer(false)
	_ok(agua.reconstrucciones == regiones, "sin cambios no se reconstruyen las regiones")
	sim.anadir(Vector3(1.5, 0, 1.5), 0.2)
	agua._leer(false)
	_ok(agua.subidas == 3, "un cambio solo sube una textura")
	_ok(agua.mallas_superficie == topologia, "subir el nivel sin cambiar cobertura conserva la triangulación")
	_ok(absf(sim.volumen_total() - antes - 0.2) < 0.00001, "dibujar no modifica el volumen de la simulación")
	var fuente := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type spatial; uniform sampler2D datos; uniform float lado_trocito; uniform float usa_datos;"
	fuente.shader = sh
	agua.enlazar_lecho(fuente)
	sim.anadir(Vector3(2.5, 0, 1.5), 0.2)
	agua._leer(false)
	_ok(fuente.get_shader_parameter("datos") == agua.textura_datos(), "el lecho se vuelve a enlazar tras el intercambio")
	agua.free()
	for y in range(1,5):
		for x in range(1,5):sim.llenar_casilla(Vector2i(x,y),0.5)
	sim.quitar(Vector3(2.5,0,2.5),10.0,0.1)
	_ok(Orilla.campo(sim,Vector2(2.5,2.5))<0.0,"una celda seca rodeada de agua conserva su hueco")
	_gas()
	_liquido()
	print("Agua/vapor completo: %d comprobaciones; TOTAL DE FALLOS: %d" % [comprobaciones, fallos])
	quit(1 if fallos > 0 else 0)


func _gas() -> void:
	var gas := Gas.new()
	gas.configurar(Vector3i(7,5,5),0.5,Vector3.ZERO)
	gas.disipacion=0.0
	gas.viento=Vector3.RIGHT
	for y in range(5):
		for z in range(5): gas.bloquear(Vector3i(3,y,z),true)
	_ok(gas.anadir(Vector3(0.75,1.25,1.25),8.0)==8.0,"el gas recibe inventario real")
	_ok(gas.anadir(Vector3(1.75,1.25,1.25),2.0)==0.0,"el gas no nace dentro de la pared")
	_ok(gas.anadir(Vector3.ZERO,-2.0)==0.0,"el gas rechaza cantidades negativas")
	for i in range(40):gas.paso(0.1)
	_ok(absf(gas.total()-8.0)<0.0001,"la difusión conserva cantidad sin disipación")
	var cruzado:float=0.0
	for z in range(5):
		for y in range(5):
			for x in range(4,7):cruzado+=gas.concentracion[gas.indice(Vector3i(x,y,z))]
	_ok(cruzado==0.0,"el viento y la difusión respetan la pared completa")
	gas.disipacion=0.5
	for i in range(10):gas.paso(0.1)
	_ok(absf(gas.total()+gas.perdida-gas.inyectado)<0.0002,"la disipación se contabiliza sin perder el balance")
	var visual:=GasVisual.new()
	root.add_child(visual)
	visual.enlazar(gas)
	visual.actualizar(0.1)
	_ok(visual.subidas==1,"un campo sin cambios no vuelve a subir la textura 3D")
	gas.anadir(Vector3(0.75,1.25,1.25),1.0)
	visual.actualizar(0.1)
	_ok(visual.subidas==2,"una versión nueva actualiza la densidad visual")
	visual.free()


func _liquido()->void:
	var a:=Particulas.new()
	var b:=Particulas.new()
	for i in range(90):a.paso(1.0/30.0);b.paso(1.0/30.0)
	_ok(a.posiciones==b.posiciones,"las dos representaciones comparten trayectorias reproducibles")
	_ok(a.posiciones.size()<=64,"la emisión tiene capacidad acotada")
	var volumen:=Superficie.new()
	var puntos:Array[Vector3]=[Vector3(1.0,1.0,1.5),Vector3(1.2,1.0,1.5)]
	var m:ArrayMesh=volumen.construir(puntos,0.3)
	_ok(m.get_surface_count()==1 and volumen.triangulos>0,"las gotas generan una superficie volumétrica real")
	var arrays:Array=m.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normales:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var bien:bool=true
	for i in range(vertices.size()):bien=bien and vertices[i].is_finite() and normales[i].is_finite()
	_ok(bien,"la superficie y las normales no contienen valores no finitos")
	var vacia:Array[Vector3]=[]
	_ok(volumen.construir(vacia,0.3).get_surface_count()==0,"sin partículas no queda una envolvente fantasma")
