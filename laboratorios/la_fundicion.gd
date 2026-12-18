extends Node2D

const Banco = preload("res://objetos/mecanismos/fundicion.gd")
const TECLAS := [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_P,KEY_R]
const ACCIONES := ["1  Rayo","2  Agua","3  Horno","4  Hielo","5  Clima","6  Techo","7  Contacto","8  Polaridad","9  Material","P  Pausa","R  Reinicio"]
const ORO := Color("ffbd64")
const AZUL := Color("62e4ed")
const TINTA := Color("102330")
const BLANCO := Color("edf6f5")
var banco := Banco.new()
var pausa := false
var reloj := 0.0

func _ready() -> void:
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()
	for i in range(ACCIONES.size()):
		var boton := Button.new()
		boton.text = ACCIONES[i]
		boton.position = Vector2(42+(i%6)*200,574+floori(i/6.0)*57)
		boton.size = Vector2(190,46)
		boton.focus_mode = Control.FOCUS_NONE
		boton.pressed.connect(accion.bind(i))
		add_child(boton)

func _ajustar() -> void:
	var tam := get_viewport_rect().size
	scale = Vector2.ONE*minf(tam.x/1280,tam.y/720)
	position = (tam-Vector2(1280,720)*scale)*0.5

func accion(i: int) -> void:
	match i:
		0,1,2,3: banco.aplicar([Banco.RAYO,Banco.AGUA,Banco.FUEGO,Banco.HIELO][i])
		4: banco.red.cambiar_clima(banco.red.clima+1)
		5: banco.puente.cubierta = not banco.puente.cubierta
		6: banco.separar()
		7: banco.polaridad *= -1
		8:
			var ids := Materia.MATERIALES
			var indice := (ids.find(banco.puente.id)+1)%ids.size()
			banco = Banco.new(ids[indice])
		9: pausa = not pausa
		10:
			banco = Banco.new()
			reloj = 0
			pausa = false
	queue_redraw()

func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var i := TECLAS.find(ev.keycode)
		if i>=0:
			accion(i)

func _physics_process(dt: float) -> void:
	if not pausa:
		reloj += dt
		banco.avanzar(dt)
		queue_redraw()

func _texto(x: float,y: float,s: String,tam: int = 20,color: Color = BLANCO) -> void:
	draw_string(ThemeDB.fallback_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,tam,color)

func _draw() -> void:
	var b := banco
	var p := b.puente
	var clima := b.red.clima
	draw_rect(Rect2(0,0,1280,720),TINTA)
	_texto(42,53,"LA FUNDICIÓN",34,ORO)
	_texto(345,50,"MATERIALES    /    CONTACTO Y CLIMA",18)
	_texto(840,51,"%s    %d °C    %d m/s" % [Banco.Red.CLIMAS[clima],Banco.Red.AMBIENTE[clima],Banco.Red.VIENTO[clima]],23,AZUL)
	draw_rect(Rect2(40,84,1200,454),Color("1c3546"))
	for i in range(30):
		draw_line(Vector2(50+i*40,85),Vector2(50+i*40,536),Color("233f50"))
	if clima in [1,2]:
		for i in range(145):
			var q := Vector2(50+fposmod(i*113+reloj*54,1170),90+fposmod(i*71+reloj*(260 if clima==1 else 48),430))
			if p.cubierta and q.x>425 and q.x<800 and q.y>163:
				continue
			if clima==1:
				draw_line(q,q+Vector2(3,10),Color("5596ae"),1.5)
			else:
				draw_circle(q,2,BLANCO)
	elif clima==3:
		draw_circle(Vector2(1160,128),26,ORO)
	_texto(70,126,"01    FUENTE",17,ORO)
	_texto(455,126,"02    PUENTE  /  "+p.id.to_upper(),17,ORO)
	_texto(860,126,"03    ELECTROIMÁN",17,ORO)
	if p.cubierta:
		draw_rect(Rect2(425,151,375,12),ORO)
	for i in range(3):
		var pieza := b.red.piezas[i]
		var x := 70+i*395
		var tono := Color(String(Materia.Catalogo.DATOS[pieza.id].color))
		tono = tono.lerp(Color("2479bd"),pieza.humedad*0.8)
		tono = tono.lerp(Color("ff6636"),clampf((pieza.temperatura-45)/145,0,1))
		if pieza.helado:
			tono = AZUL
		if not pieza.fundido:
			draw_rect(Rect2(x,185,300,65),tono)
			for k in range(8):
				draw_rect(Rect2(x+12+k*36,195,9,45),Color(0,0,0,0.18))
		draw_rect(Rect2(x,257,300,5),AZUL if pieza.electrificada else Color("506778"))
		_texto(x,294,"%.1f °C    %d %%    %s" % [pieza.temperatura,roundi(pieza.humedad*100),"ACTIVO" if pieza.electrificada else "—"])
		if i<2 and (i==0 or b.contacto):
			draw_line(Vector2(x+300,216),Vector2(x+395,216),AZUL if pieza.electrificada and b.red.piezas[i+1].electrificada else Color("627887"),7)
	_texto(70,333,("Rayo ON" if not b.red.fuentes.is_empty() else "Rayo OFF")+("   ·   Horno ON" if b.horno else "   ·   Horno OFF"),19,ORO)
	var fase := "Fundido" if p.fundido else ("Ardiendo" if p.ardiendo else ("Helado" if p.helado else ("Húmedo" if p.humedad>0 else "Seco")))
	_texto(465,333,fase+("   ·   Unido" if b.contacto else "   ·   Separado"),19)
	_texto(860,333,"Atracción" if b.polaridad>0 else "Repulsión",19,AZUL)
	draw_rect(Rect2(90,455,865,9),Color("728b97"))
	var cx := 110+320*b.x
	draw_rect(Rect2(cx,403,100,42),BLANCO)
	for offset in [20,80]:
		draw_circle(Vector2(cx+offset,446),10,ORO)
	for k in range(6):
		draw_rect(Rect2(878+k*13,386,10,68),AZUL if b.bobina.electrificada else Color("886249"))
	draw_rect(Rect2(1050,377,116,88),Color("0c1a25"))
	draw_rect(Rect2(1050,377,116,88*(1-b.puerta)),ORO)
	_texto(90,504,"Carro magnético    %.2f / 2 m" % b.x)
	_texto(990,504,"ABIERTA" if b.puerta>=1 else "Compuerta",22,AZUL)
	_texto(46,562,"PAUSA" if pausa else "Objetivo   ·   Alimenta la bobina y lleva el carro hasta el final del carril.",18,ORO)
