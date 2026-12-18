extends Node2D

const Modelo = preload("res://objetos/mecanismos/molino_nubes.gd")
const ORO := Color("ffc569")
const AGUA := Color("60dbeb")
const VERDE := Color("8bebbb")
const ROJO := Color("ff8867")
const PAPEL := Color("e6f0ed")
var m := Modelo.new()

func _physics_process(dt: float) -> void:
	m.avanzar(dt)
	queue_redraw()

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		tecla(ev.keycode)

func tecla(k: int) -> void:
	if m.indice>=0:
		match k:
			KEY_COMMA,KEY_BACKSPACE: m.revisar(-15)
			KEY_PERIOD: m.revisar(15)
			KEY_ENTER: m.terminar(true)
			KEY_ESCAPE: m.terminar(false)
		return
	match k:
		KEY_A: m.agua = not m.agua
		KEY_V: m.viento = not m.viento
		KEY_F: m.freno = not m.freno
		KEY_E: m.embrague = not m.embrague
		KEY_G: m.reduccion = not m.reduccion
		KEY_C: m.transmision = (m.transmision+1)%3
		KEY_X: m.bloqueo = not m.bloqueo
		KEY_L: m.lastre = not m.lastre
		KEY_T: m.puerto = (m.puerto+1)%3
		KEY_M: m.motor = not m.motor
		KEY_B: m.bomba = not m.bomba
		KEY_D: m.corte = false
		KEY_H: m.horno = not m.horno
		KEY_1: m.cuerda.mojar(0.12)
		KEY_2: m.cuerda.mojar(0.55)
		KEY_3: m.cuerda.mojar(1.0)
		KEY_4: m.lluvia = not m.lluvia
		KEY_R: m = Modelo.new()
		KEY_BACKSPACE: m.revisar(-15)

func texto(x: float,y: float,s: String,tam: int = 18,c: Color = PAPEL) -> void:
	draw_string(ThemeDB.fallback_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,tam,c)

func barra(x: float,y: float,f: float,c: Color) -> void:
	draw_rect(Rect2(x,y,300,8),Color("30485a"))
	draw_rect(Rect2(x,y,300*clampf(f,0,1),8),c)

func rueda(p: Vector2,r: float,a: float,n: int,c: Color) -> void:
	draw_circle(p,r,Color("193345"))
	draw_arc(p,r-5,0,TAU,64,c,6,true)
	for j in range(n):
		var d := Vector2.from_angle(a+j*TAU/n)
		draw_line(p+d*(r-5),p+d*(r+4),c,7,true)
		if j%3==0:
			draw_line(p,p+d*(r-7),c,4,true)
	draw_circle(p,9,ORO)
	draw_circle(p+Vector2.from_angle(a)*(r-6),5,Color.WHITE)

func estado() -> String:
	if m.indice>=0:
		return "REVISIÓN   −%.1f s     Coma / punto  ±0,5 s     Intro  confirmar     Esc  cancelar" % ((int(m.presente.tic)-m.tic)/120.0)
	if m.rota:
		return "La cuerda cedió. Retrocede y enfríala con 2 o activa la lluvia."
	if m.victoria:
		return "Entrega completada   ·   R para ensayar otra ruta"
	if m.corte:
		return "Sobrecarga. Desactiva la bomba o retira el lastre y pulsa D."
	if m.mecha.combustible>0:
		return "Enciende H hasta consumir la mecha. Protege la cuerda con 2 o 4."
	if m.horno:
		return "Cerrojo libre. Apaga H para proteger la cuerda."
	if m.bloqueo or m.freno:
		return "Libera el eje con X o el freno con F."
	if m.atasco and m.reduccion:
		return "El eje no puede con la carga. Retira el lastre con L o cambia la transmisión con C."
	if m.atasco:
		return "Falta par. Pulsa G para reducir la velocidad y ganar fuerza."
	if m.embrague:
		return "Ruta mecánica    ·    Abre el agua con A. E desacopla el eje."
	return "Usa A + G + E o carga con V, pulsa T dos veces y activa M."

func _draw() -> void:
	var tam := get_viewport_rect().size
	var escala := minf(tam.x/1280,tam.y/720)
	draw_rect(Rect2(Vector2.ZERO,tam),Color("0c1926"))
	draw_set_transform((tam-Vector2(1280,720)*escala)*0.5,0,Vector2.ONE*escala)
	texto(42,49,"EL MOLINO DE LAS NUBES",30,ORO)
	texto(805,46,"Eleva las semillas hasta la terraza  ·  5 m",19)
	for x in [36,444,852]:
		draw_rect(Rect2(x,82,392,470),Color("15293b"))
	texto(62,121,"01    TRANSMISIÓN",21,AGUA)
	texto(470,121,"02    CRISTAL",21,VERDE)
	texto(878,121,"03    ELEVADOR",21,ORO)
	for i in range(3):
		var y := 268.0+i*10
		draw_line(Vector2(49,y),Vector2(412,y),AGUA if m.agua else Color("365267"),4)
	var r := 72.0 if m.reduccion else 24.0
	rueda(Vector2(145,215),66,m.giro,24,AGUA)
	rueda(Vector2(235,215),24,m.giro,9,ORO)
	rueda(Vector2(261+r,215),r,m.salida,27 if m.reduccion else 9,ROJO if m.atasco else VERDE)
	texto(62,330,"%.1f rad/s    ·    %d:1    ·    %s" % [m.omega,int(m.relacion()),"Atasco" if m.atasco else ("Acoplado" if m.embrague else "Libre")])
	var puntos := [Vector2(515,211),Vector2(640,211),Vector2(765,211)]
	draw_line(puntos[0],puntos[2],Color("365267"),4)
	for i in range(3):
		var p: Vector2 = puntos[i]
		draw_circle(p,24,Color("30485a"))
		texto(p.x-42,270,["Generador","En mano","Receptores"][i],16)
		if i==m.puerto:
			draw_colored_polygon(PackedVector2Array([p+Vector2.UP*44,p+Vector2.RIGHT*26,p+Vector2.DOWN*44,p+Vector2.LEFT*26]),VERDE.lerp(AGUA,m.carga/100))
			draw_line(p+Vector2.UP*37,p+Vector2.DOWN*28,PAPEL,3)
	texto(470,320,"%.1f / 100    ·    %s" % [m.carga,"Corte" if m.corte else "Reserva"],20,ROJO if m.corte else VERDE)
	barra(470,335,m.carga/100,VERDE)
	if m.transmision!=0:
		for signo in [-1,1]:
			draw_line(Vector2(235,215+signo*24),Vector2(261+r,215+signo*r),PAPEL,3)
	var cesta := 294-m.altura*27
	draw_line(Vector2(880,157),Vector2(1030,157),ORO,6)
	if not m.rota:
		draw_line(Vector2(970,157),Vector2(970,cesta),ROJO if m.cuerda.pieza.ardiendo else ORO,5)
	draw_rect(Rect2(927,cesta,86,30),Color("bd7648"))
	for j in range(5):
		draw_circle(Vector2(938+j*16,cesta),7,VERDE)
	texto(1050,174,"%.2f m" % m.altura,22)
	texto(1050,204,"%.1f kg" % m.peso())
	texto(1050,242,"Mecha %.0f %%" % (100*m.mecha.combustible),17,ROJO if m.mecha.pieza.ardiendo else ORO)
	texto(1050,271,"Cuerda %.0f %%" % (100*m.cuerda.combustible),17,ROJO if m.cuerda.pieza.ardiendo else PAPEL)
	texto(1050,300,"%.0f °C · %.0f kg máx." % [m.cuerda.pieza.temperatura,m.resistencia_cuerda()])
	barra(890,335,m.cuerda.pieza.humedad,AGUA)
	var columnas := [["A  Agua","E  Embrague","G  Reducción","C  "+["Engranajes","Correa","Cadena"][m.transmision],"F  Freno","X  Bloquear eje"],["V  Generador eólico","T  Transportar cristal","M  Motor","B  Bomba de agua","D  Rearmar protección","L  Lastre"],["H  Horno","1  Bruma","2  Chorro","3  Inmersión","4  Lluvia","Humedad    %.0f %%" % (100*m.cuerda.pieza.humedad)]]
	var activos := [[m.agua,m.embrague,m.reduccion,m.transmision!=0,m.freno,m.bloqueo],[m.viento,false,m.motor,m.bomba,m.corte,m.lastre],[m.horno,false,false,false,m.lluvia,false]]
	for i in range(3):
		for j in range(6):
			texto(62+408*i,382+j*29,columnas[i][j],17,VERDE if activos[i][j] else PAPEL)
	texto(42,610,estado(),23,ORO)
	texto(42,672,"Retroceso   Revisar los últimos 8 s       ·       R   Reiniciar       ·       Verde   Control activo",18,AGUA)

