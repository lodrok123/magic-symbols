extends Control
const Base = preload("res://presentacion/elementos/base_elementos.gd")
const Reactor = preload("res://objetos/reactor_elemental_3d.gd")
const Greedy = preload("res://presentacion/elementos/solidos_greedy.gd")
const Selector = preload("res://enemigos/selector_contextual.gd")
const Destinos = preload("res://enemigos/muestreador_destinos.gd")
const Vapor = preload("res://presentacion/elementos/vapor_compuesto_3d.gd")
const MODOS: Array[String] = ["Condensación y baba", "Líquidos por capas", "Sólidos: fusión de caras", "Jefe y destinos seguros", "Chorro instalado", "Vapor recuperable real"]
var modo: int = 0
var mundo: Node3D
var geometria: Node3D
var camara: Camera3D
var visor: SubViewport
var acciones: HFlowContainer
var datos: Label
var nota: Label
var reactor: Node
var baba: Node
var gas: Node3D
var gotas: Node
var emisor: GPUParticles3D
var selector = Selector.new()
var destinos = Destinos.new()
var distancia: float = 6
var mojada: bool = false
var ocupada: bool = false
var ultima_orden: String = "Sin ataques"
var reloj: float = 0
var guardado: Dictionary = {}
var celdas: Dictionary = {}
var greedy = Greedy.new()
var destino: Dictionary = {}
var sim: AguaSim3D
var nube_vapor: Node
var agua: Node3D

func _ready() -> void:
	var columna := VBoxContainer.new()
	columna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(columna)
	var navegacion := HFlowContainer.new()
	columna.add_child(navegacion)
	for i in range(MODOS.size()): boton(navegacion,MODOS[i],cambiar.bind(i))
	boton(navegacion,"Reiniciar",reiniciar)
	boton(navegacion,"Girar cámara",func():
		camara.position=Vector3(-camara.position.z,camara.position.y,camara.position.x)
		camara.look_at(Vector3(0,0.8,0)))
	nota=Label.new()
	nota.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	columna.add_child(nota)
	acciones=HFlowContainer.new()
	columna.add_child(acciones)
	var contenedor := SubViewportContainer.new()
	contenedor.stretch=true
	contenedor.size_flags_vertical=Control.SIZE_EXPAND_FILL
	columna.add_child(contenedor)
	visor=SubViewport.new()
	visor.world_3d=World3D.new()
	visor.size=Vector2i(1280,640)
	visor.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	contenedor.add_child(visor)
	datos=Label.new()
	datos.custom_minimum_size.y=88
	datos.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	columna.add_child(datos)
	cambiar(0)

func boton(padre: Node, texto: String, accion: Callable) -> void:
	var b := Button.new()
	b.text=texto
	b.custom_minimum_size.y=34
	b.pressed.connect(accion)
	padre.add_child(b)

func reiniciar() -> void: cambiar(modo)

func cambiar(i: int) -> void:
	modo=i
	for n in acciones.get_children(): n.free()
	if is_instance_valid(mundo): mundo.free()
	gotas=null
	reactor=null
	baba=null
	gas=null
	emisor=null
	nube_vapor=null
	agua=null
	sim=null
	reloj=0
	mundo=Node3D.new()
	visor.add_child(mundo)
	camara=Camera3D.new()
	camara.projection=Camera3D.PROJECTION_ORTHOGONAL
	camara.size=13
	mundo.add_child(camara)
	camara.position=Vector3(8,10,12)
	camara.look_at(Vector3(0,0.8,0))
	var entorno := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("243544")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d4e5e9")
	env.ambient_light_energy=0.65
	entorno.environment=env
	mundo.add_child(entorno)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees=Vector3(-55,-35,0)
	luz.shadow_enabled=true
	mundo.add_child(luz)
	caja(mundo,Vector3(0,-0.2,0),Vector3(15,0.3,11),Color("919681"))
	geometria=Node3D.new()
	mundo.add_child(geometria)
	match modo:
		0: montar_materiales()
		1: montar_capas()
		2: montar_solidos()
		3: montar_jefe()
		4: montar_chorro()
		5: montar_vapor_real()
	refrescar()

func material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=0.45
	if color.a<1: m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func caja(padre: Node, pos: Vector3, tam: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size=tam
	mi.mesh=mesh
	mi.material_override=material(color)
	padre.add_child(mi)
	mi.position=pos
	return mi

func rotulo(texto: String, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text=texto
	l.font_size=42
	l.pixel_size=0.008
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	geometria.add_child(l)
	l.position=pos

func limpiar() -> void:
	for n in geometria.get_children(): n.free()

func montar_materiales() -> void:
	nota.text="Componentes colocables con on_spell_hit. Calor transforma cantidades; frío llena el receptor hasta 6. La baba no solidifica si hay alguien dentro. Receta de baba de ensayo: 4 → 3 sólido + 1 vapor."
	reactor=Reactor.new()
	mundo.add_child(reactor)
	baba=Reactor.new()
	baba.modo="baba"
	baba.ocupacion=func() -> bool: return ocupada
	mundo.add_child(baba)
	baba.position.x=4
	gas=Vapor.new()
	mundo.add_child(gas)
	gas.set_process(false) # el taller tiene su reloj manual de comparación.
	boton(acciones,"Calor: agua → vapor",hechizo.bind("calor",reactor))
	boton(acciones,"Frío: condensar",hechizo.bind("frio",reactor))
	boton(acciones,"Secar baba",hechizo.bind("calor",baba))
	boton(acciones,"Tierra: romper",hechizo.bind("tierra",baba))
	boton(acciones,"Ocupar / liberar hueco",func(): ocupada=not ocupada; refrescar())
	boton(acciones,"Guardar estado",func(): guardado={"reactor":reactor.a_dic(),"baba":baba.a_dic()}; refrescar())
	boton(acciones,"Restaurar estado",func():
		if not guardado.is_empty(): reactor.desde_dic(guardado.reactor); baba.desde_dic(guardado.baba)
		refrescar())

func hechizo(tag: String, objeto: Node) -> void:
	var runa := RuneData.new()
	runa.tags.assign([tag])
	objeto.on_spell_hit(runa,Vector3.ZERO,Hechizo.new())
	if tag=="calor": gas.emitir(Vector3(-2,1.3,0))
	refrescar()

func montar_capas() -> void:
	nota.text="Aceite, agua y salmuera conservan identidad. La densidad ordena la columna; extraer por arriba retira primero el líquido menos denso. Tipos y densidades de demostración, sin sustituir el agua de campaña."
	reactor=Reactor.new()
	reactor.modo="capas"
	mundo.add_child(reactor)
	for id in ["agua","aceite","salmuera"]:
		reactor.liquidos.anadir(id,1.5)
		boton(acciones,"Añadir "+id,func(): reactor.liquidos.anadir(id,1); refrescar())
	boton(acciones,"Extraer 1 por arriba",func(): reactor.liquidos.extraer_superficie(1); refrescar())
	boton(acciones,"Guardar",func(): guardado={"capas":reactor.a_dic()})
	boton(acciones,"Restaurar",func():
		if guardado.has("capas"): reactor.desde_dic(guardado.capas)
		refrescar())

func montar_solidos() -> void:
	nota.text="Izquierda: un cubo por celda. Derecha: mismas celdas y materiales, solo caras expuestas fusionadas. La colisión estática se genera de esas mismas caras; abrir un hueco actualiza ambos lados."
	celdas.clear()
	for x in range(5):
		for y in range(3):
			for z in range(3): celdas[Vector3i(x,y,z)]=1 if x<3 else 2
	boton(acciones,"Abrir / cerrar hueco",func():
		for y in range(2):
			var c := Vector3i(2,y,1)
			if celdas.has(c): celdas.erase(c)
			else: celdas[c]=1
		refrescar())

func montar_jefe() -> void:
	nota.text="Selector compartido: distancia, objetivo mojado, historial y recargas. Destinos: proyección al suelo y espacio libre mediante consultas; las zonas rojas simulan obstáculos. No modifica la IA del jefe de campaña."
	selector=Selector.new()
	ultima_orden="Sin ataques"
	boton(acciones,"Objetivo cerca / lejos",func(): distancia=2 if distancia>3 else 6; refrescar())
	boton(acciones,"Mojar / secar objetivo",func(): mojada=not mojada; refrescar())
	boton(acciones,"Elegir ataque",func():
		var id: String = selector.elegir(distancia,mojada)
		ultima_orden=id if selector.registrar(id) else "Esperar: todos en recarga"
		refrescar())
	boton(acciones,"Buscar destino seguro",func():
		destino=destinos.buscar(Vector3.ZERO,3,func(p: Vector3) -> Vector3: return Vector3(p.x,0,p.z),func(p: Vector3) -> bool: return p.x<0 and p.z>0)
		refrescar())

func montar_chorro() -> void:
	nota.text="Mismo componente instalado para tinaja y cascadas: chorro_fisico devuelve el emisor y sus metadatos; detener deja caer lo ya emitido. Malla 3D con profundidad, frecuencia y cupo del perfil activo."
	gotas=Base.crear_gotas()
	mundo.add_child(gotas)
	gotas.camara=camara
	boton(acciones,"Abrir chorro",abrir_chorro)
	boton(acciones,"Cerrar chorro",func():
		if is_instance_valid(emisor): gotas.detener(emisor)
		emisor=null)
	boton(acciones,"Salpicadura",func(): gotas.salpicadura(Vector3(2,0.3,0)))
	caja(geometria,Vector3(0,1.5,-1),Vector3(0.35,3,4),Color("8a7969"))
	abrir_chorro()

func abrir_chorro() -> void:
	if is_instance_valid(emisor) and emisor.emitting: return
	emisor=gotas.chorro_fisico(Vector3(-3,3,0),Vector3.RIGHT,5,2.7,0.3,-1,0.5,true)

func montar_vapor_real() -> void:
	nota.text="AguaSim3D y vapor material que ya nacen en el juego al evaporar agua. El frío devuelve el volumen aceptado; el viento cambia el transporte. Guardar y restaurar conserva ambos inventarios."
	camara.position=Vector3(10,10,14)
	camara.look_at(Vector3(3.5,0.8,3.5))
	sim=AguaSim3D.new()
	sim.configurar(7,7,1,1.0,func(_c: Vector2i) -> float: return 0.0,func(c: Vector2i) -> bool: return c.x==0 or c.y==0 or c.x==6 or c.y==6)
	for x in range(2,5):
		for y in range(2,5): sim.llenar_casilla(Vector2i(x,y),0.5)
	agua=Base.crear_agua()
	mundo.add_child(agua)
	agua.enlazar(sim)
	boton(acciones,"Calor: evaporar 0.3 u³",evaporar_real)
	boton(acciones,"Frío: recuperar",func():
		if is_instance_valid(nube_vapor):
			var r := RuneData.new()
			r.tags.assign(["frio"])
			nube_vapor.on_spell_hit(r))
	boton(acciones,"Viento",func():
		if is_instance_valid(nube_vapor):
			var r := RuneData.new()
			r.tags.assign(["viento"])
			nube_vapor.on_spell_hit(r,Vector3.LEFT))
	boton(acciones,"Guardar agua + nube",func(): guardado={"agua":sim.prof.duplicate(),"vapor":nube_vapor.a_dic() if is_instance_valid(nube_vapor) else {}})
	boton(acciones,"Restaurar agua + nube",func():
		if not guardado.has("agua"): return
		sim.prof=guardado.agua.duplicate()
		if is_instance_valid(nube_vapor): nube_vapor.free()
		nube_vapor=null
		if not guardado.vapor.is_empty(): nube_vapor=Base.crear_nube(mundo,Vector3.ZERO,0,sim,guardado.vapor))
	evaporar_real()

func evaporar_real() -> void:
	var pos := Vector3(3.5,0.4,3.5)
	var n: float = sim.quitar(pos,0.3,1)
	if n>0: nube_vapor=Base.crear_nube(mundo,pos,n,sim)

func refrescar() -> void:
	if modo in [4,5]: return
	limpiar()
	match modo:
		0:
			var inv: RefCounted = reactor.inventario
			caja(geometria,Vector3(-3,inv.agua/8,0),Vector3(2,maxf(0.03,inv.agua/4),2),Color("329ec5"))
			caja(geometria,Vector3(0,inv.condensada/6,0),Vector3(2,maxf(0.03,inv.condensada/3),2),Color("72ced5"))
			rotulo("ORIGEN\n%.1f agua"%inv.agua,Vector3(-3,2.8,0))
			rotulo("RECEPTOR\n%.1f / 6"%inv.condensada,Vector3(0,2.8,0))
			var b: RefCounted = baba.inventario
			caja(geometria,Vector3(4,0.45,0),Vector3(2,0.9 if b.solido>0 else 0.18,2),Color("a57d45") if b.solido>0 else Color("8eae54"))
			if b.escombro>0:
				for k in range(3): caja(geometria,Vector3(3.4+0.6*k,0.2,0),Vector3(0.35,0.35,0.4),Color("a57d45"))
			if ocupada: caja(geometria,Vector3(4,1.1,0),Vector3(0.5,1.6,0.5),Color("e9b777"))
			rotulo("BABA / TAPÓN",Vector3(4,2.8,0))
			datos.text="Agua %.1f · vapor %.1f · condensada %.1f | baba %.1f · sólido %.1f · escombro %.1f · vapor %.1f\nBalance: %.1f / 12 unidades · hueco %s · guardado: %s"%[inv.agua,inv.vapor,inv.condensada,b.baba,b.solido,b.escombro,b.vapor,inv.total()+b.total(),"ocupado" if ocupada else "libre","disponible" if guardado.has("reactor") else "vacío"]
		1:
			var y: float = 0
			var texto: String = "De abajo a arriba: "
			for capa in reactor.liquidos.capas():
				var alto: float = float(capa.volumen)*0.45
				caja(geometria,Vector3(0,y+alto/2,0),Vector3(3,alto,2.4),capa.color)
				rotulo(capa.id+" · %.1f"%capa.volumen,Vector3(3,y+alto/2,0))
				y+=alto
				texto+=capa.id+" "
			datos.text=texto+"\nVolumen total: %.2f · densidades: aceite 0.8 / agua 1.0 / salmuera 1.2"%reactor.liquidos.total()
		2:
			for c: Vector3i in celdas: caja(geometria,Vector3(c)*0.65+Vector3(-5,0.325,-1),Vector3.ONE*0.65,Color("875c2e") if celdas[c]==1 else Color("529e69"))
			var mi := MeshInstance3D.new()
			mi.mesh=greedy.construir(celdas,0.65)
			var mat := material(Color.WHITE)
			mat.vertex_color_use_as_albedo=true
			mat.vertex_color_is_srgb=true
			mi.material_override=mat
			geometria.add_child(mi)
			mi.position=Vector3(1,0,-1.325)
			var cuerpo: StaticBody3D = greedy.crear_cuerpo(celdas,0.65)
			geometria.add_child(cuerpo)
			cuerpo.position=mi.position
			rotulo("CUBOS",Vector3(-3.5,3,0))
			rotulo("CARAS FUSIONADAS",Vector3(2.5,3,0))
			datos.text="%d celdas · caras de cubos: %d · caras expuestas: %d · rectángulos fusionados: %d\nTriángulos: %d → %d · materiales separados · colisión de la malla fusionada"%[celdas.size(),celdas.size()*6,greedy.caras_sin_fusionar,greedy.rectangulos,celdas.size()*12,greedy.rectangulos*2]
		3:
			caja(geometria,Vector3(-2,0.7,0),Vector3(1.3,1.4,1.3),Color("aa6e42"))
			caja(geometria,Vector3(-2+distancia,0.6,0),Vector3(0.65,1.2,0.65),Color("52b8db") if mojada else Color("e4c384"))
			for p in destinos.descartados: caja(geometria,p+Vector3(0,0.05,0),Vector3(0.5,0.1,0.5),Color("e56464"))
			if destino.has("posicion"): caja(geometria,destino.posicion+Vector3(0,0.08,0),Vector3(0.7,0.15,0.7),Color("72d593"))
			var lineas: String = "Última orden: "+ultima_orden+" · distancia %.1f · mojada %s\n"%[distancia,mojada]
			for fila in selector.evaluar(distancia,mojada): lineas+="%s: %.1f puntos / CD %.1fs   "%[fila.nombre,fila.puntos,fila.recarga]
			datos.text=lineas

func _process(dt: float) -> void:
	reloj+=dt
	if is_instance_valid(gas): gas.avanzar_humos(dt)
	if modo==3:
		selector.avanzar(dt)
		if reloj>0.25: reloj=0; refrescar()
	if modo==4 and is_instance_valid(gotas):
		datos.text="Gotas visibles: %d · triángulos: %d · última extracción %.2f ms\nFondo: %d nodos creados / %d reutilizados · cola común: %d · no se duplica el aporte de agua del surtidor"%[gotas.particulas_visibles,gotas.triangulos,gotas.cpu_malla_us/1000.0,gotas.fondo.creados,gotas.fondo.reutilizados,gotas.gestor.pendientes.size()]
	if modo==5 and sim!=null:
		sim.paso(dt)
		datos.text="Agua real: %.4f u³"%sim.volumen_total()
		if is_instance_valid(nube_vapor): datos.text+=" · vapor %.4f · disipado %.4f · recuperado %.4f\nVolumen evaporado acumulado: %.4f · el render lee el mismo campo que guarda y condensa el mundo"%[nube_vapor.campo.total(),nube_vapor.campo.perdida,nube_vapor.recuperada,nube_vapor.campo.inyectado]
		else: datos.text+=" · sin vapor recuperable"
