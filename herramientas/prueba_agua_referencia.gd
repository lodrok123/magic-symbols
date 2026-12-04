extends SceneTree
const Modelo=preload("res://laboratorios/agua_efecto_referencia/modelo.gd")
const Lab=preload("res://laboratorios/agua_efecto_referencia/laboratorio.gd")
var fallos:int=0
var comprobaciones:int=0
func _initialize() -> void: ejecutar.call_deferred()
func verificar(si:bool,texto:String) -> void:
	comprobaciones+=1
	if not si:fallos+=1;print("FALLO: ",texto)
func ejecutar() -> void:
	var m=Modelo.new()
	var p:=Vector2(3.2,4.6)
	m.tiempo=1.7
	var r:Vector3=m.altura_gradiente(p)
	var eps:float=0.001
	var dx:float=(m.altura_gradiente(p+Vector2(eps,0)).x-m.altura_gradiente(p-Vector2(eps,0)).x)/(2*eps)
	var dz:float=(m.altura_gradiente(p+Vector2(0,eps)).x-m.altura_gradiente(p-Vector2(0,eps)).x)/(2*eps)
	verificar(absf(dx-r.y)<0.0001 and absf(dz-r.z)<0.0001,"la normal representa la derivada de la altura que usan las sondas")
	m.olas=false
	verificar(m.altura_gradiente(p)==Vector3.ZERO,"apagar olas detiene altura y pendiente juntas")
	var tex:ImageTexture=Modelo.crear_normal(7541,32)
	var copia:ImageTexture=Modelo.crear_normal(7541,32)
	verificar(tex.get_image().get_data()==copia.get_image().get_data(),"normales reproducibles por semilla")
	verificar(tex.get_image().has_mipmaps(),"normal fina con mipmaps contra alias a distancia")
	var nivel_anterior=Terreno3D.agua_sim
	var escena=Lab.new()
	escena.tam_normal=32
	root.add_child(escena)
	for i in range(8):await process_frame
	verificar(escena.listo,"el laboratorio monta los consumidores reales")
	if escena.listo:
		escena.poner_pausa(true)
		var volumen:float=escena.sim.volumen_total()
		var estado:PackedFloat32Array=escena.sim.prof.duplicate()
		var cuerpos:Array=escena.objetos.duplicate()
		for i in range(3):
			escena.cambiar_perfil(i)
			escena.cambiar_modo(i%2)
			escena.poner_micro(i!=1)
		verificar(is_equal_approx(escena.sim.volumen_total(),volumen) and escena.sim.prof==estado,"A/B, perfiles y microdetalle no alteran materia")
		verificar(escena.objetos==cuerpos,"A/B conserva las instancias físicas")
		verificar(Terreno3D.agua_sim==nivel_anterior,"el ensayo no sustituye el agua global del juego")
		var t:float=escena.tiempo
		escena._process(0.5)
		verificar(escena.tiempo==t,"pausa mantiene el reloj visual")
		escena.poner_pausa(false)
		escena._process(0.1)
		verificar(escena.tiempo>t,"reanudar avanza el reloj")
		var v:float=escena.sim.volumen_total()
		escena.impacto()
		verificar(is_equal_approx(v,escena.sim.volumen_total()),"impacto y espuma no crean agua")
		verificar(escena.espuma.cola.size()>0,"impacto alimenta memoria de espuma")
		verificar(escena.objetos[0].agua==escena.sim and escena.objetos[0].modelo==escena.modelo,"flotador consulta la simulación y el mismo modelo de olas")
		escena.cambiar_modo(1)
		verificar(escena.superficie.visible and not escena.actual.visible,"modo B dibuja una sola superficie")
		escena.cambiar_modo(0)
		verificar(escena.actual.visible and not escena.superficie.visible,"modo A dibuja una sola superficie")
		var tecla:=InputEventKey.new()
		tecla.keycode=KEY_TAB
		tecla.pressed=true
		root.push_input(tecla)
		verificar(escena.modo==1,"TAB atraviesa GUI y cambia A/B")
		escena._acciones["Microdetalle"].button_pressed=false
		verificar(not escena.micro and float(escena.material.get_shader_parameter("micro_fuerza"))==0.0,"interruptor de GUI modifica la capa del material")
		escena.cambiar_luz()
		verificar(escena.luz_juego and not escena.entorno.environment.glow_enabled,"segunda luz cambia la iluminación compartida")
		verificar(is_equal_approx(escena.sim.volumen_total(),volumen),"luz y GUI conservan el volumen")
		for i in range(20):escena.crear_objeto("caja",Vector3(3,3,3))
		verificar(escena.objetos.size()==16,"límite de cuerpos evita crecimiento sin límite al pulsar")
	escena.queue_free()
	for i in range(4):await process_frame
	print("COMPROBACIONES: ",comprobaciones," · TOTAL DE FALLOS: ",fallos)
	quit(1 if fallos else 0)
