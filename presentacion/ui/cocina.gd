extends Control
## Capa del zurrón. Trabaja en las mismas coordenadas que la ficha del morral.
signal al_cambiar
const Cocina = preload("res://jugador/cocina.gd")
const ORO := Color("efd4a0")
const LUZ := Color("ffefd1")
const VERDE := Color("a6db9f")
const SUAVE := Color("bfd0b9")
const ABRIR := Rect2(24,-76,164,34)
const GUARDAR := Rect2(519,310,186,48)
const COMER := Rect2(718,310,264,48)
var activa := false
var indice := 0
var recetas: Array[String] = []
var aviso := ""
var jugadora: Jugador3D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 12


func _fila(i: int) -> Rect2:
	return Rect2(30, 95+61*i, 418, 54)


func entrada(ev: InputEvent, j: Jugador3D) -> bool:
	var tecla := ev as InputEventKey
	var k := tecla.keycode if tecla and tecla.pressed and not tecla.echo else KEY_NONE
	var clic := ev as InputEventMouseButton
	var pulsa := clic != null and clic.pressed and clic.button_index == MOUSE_BUTTON_LEFT
	var p := get_global_transform_with_canvas().affine_inverse() * clic.position if pulsa else Vector2.INF
	if k == KEY_K or ABRIR.has_point(p) or (activa and k in [KEY_ESCAPE, KEY_BACKSPACE]):
		activa = not activa
		jugadora = j
		recetas = Sintesis.conocidas("cocina")
		indice = 0
		aviso = ""
		Sfx.clic_menu("ui_cambiar")
		al_cambiar.emit()
		queue_redraw()
		return true
	if not activa:
		return false
	if tecla and tecla.is_action("mochila"):
		return false
	if k in [KEY_UP,KEY_DOWN]:
		indice = posmod(indice + (1 if k == KEY_DOWN else -1), recetas.size())
		aviso = ""
		Sfx.clic_menu("ui_tick")
	if pulsa:
		for i in recetas.size():
			if _fila(i).has_point(p):
				indice = i
				aviso = ""
	var comer := k == KEY_E or COMER.has_point(p)
	if comer or k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] or GUARDAR.has_point(p):
		var antes := j.vida if j != null else 0.0
		aviso = Cocina.preparar(j, recetas[indice], comer)
		if aviso == "":
			aviso = "Has recuperado %d de vida." % roundi(j.vida-antes) if comer else "Plato guardado en el zurrón."
			Sfx.clic_menu("ui_cambiar")
		else:
			Sfx.clic_menu("ui_volver")
		al_cambiar.emit()
	if pulsa or k != KEY_NONE:
		queue_redraw()
	return true


func caja(r: Rect2, fondo: String, borde: Color) -> void:
	BolsaUI._caja(Color(fondo),borde,1,9).draw(get_canvas_item(),r)


func texto(s: String, x: int, y: int, tam: int, color: Color, ancho: int, centro := false) -> void:
	draw_string(TemaInterfaz.fuente(),Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if centro else HORIZONTAL_ALIGNMENT_LEFT,ancho,tam,color)


func _draw() -> void:
	caja(ABRIR,"385743",ORO)
	texto("K   ·   Volver" if activa else "K   ·   Cocina",24,-53,18,LUZ,164,true)
	if not activa or recetas.is_empty():
		return
	caja(Rect2(-33,-29,1120,527),"142d25",Color("ac945f"))
	caja(Rect2(489,0,526,465),"203c31",Color("657e63"))
	texto("Cocina de viaje",32,41,31,ORO,416)
	texto("RECETAS",32,76,15,SUAVE,235)
	texto("PREPARADOS",314,76,15,SUAVE,140,true)
	for i in recetas.size():
		var id := recetas[i]
		var r := _fila(i)
		var disponible: bool = Sintesis.puede(id,Sintesis.sugerir(id),"cocina").ok
		caja(r,"405e47" if i == indice else "1a362c",ORO if i == indice else Color("47614f"))
		var y := int(r.position.y)+34
		Objetos.dibujar(self,id,Vector2(64,y-7),16)
		texto(Objetos.nombre(id),96,y,20,LUZ if disponible else SUAVE,228)
		texto("× %d" % Estado.i().cuenta(id),326,y,20,ORO,100,true)
	texto("Solo se usan ingredientes del zurrón.",32,443,17,SUAVE,430)
	var id := recetas[indice]
	var cura := int(Objetos.efecto(id).cura)
	var vida := jugadora.vida if is_instance_valid(jugadora) else 0.0
	var maximo := Estado.i().vida_max
	Objetos.dibujar(self,id,Vector2(937,58),32)
	texto(Objetos.nombre(id),520,49,29,LUZ,365)
	texto("Recupera %d de vida" % cura,520,82,20,VERDE,460)
	texto("Vida   %d  →  %d  /  %d" % [vida,minf(vida+cura,maximo),maximo],520,122,19,LUZ,460)
	for par in [[maximo,"13251e"],[minf(vida+cura,maximo),"aed775"],[vida,"51a476"]]:
		draw_rect(Rect2(520,137,460*float(par[0])/maximo,10),Color(par[1]))
	texto("INGREDIENTES",520,186,15,ORO,450)
	if id in ["guiso_jabali","caldo_verduras"]:
		texto("Admite patata o zanahoria",520,282,16,SUAVE,460)
	var elegidos := Sintesis.sugerir(id)
	var y := 219
	for obj in elegidos:
		Objetos.dibujar(self,obj,Vector2(533,y-7),10)
		texto("%d × %s" % [elegidos[obj],Objetos.nombre(obj)],555,y,19,LUZ,415)
		y += 28
	var faltan: Dictionary = Sintesis.puede(id,elegidos,"cocina").falta
	if id == "patata_asada" and elegidos.is_empty():
		texto("Falta 1 patata",520,y,18,ORO,460)
	else:
		for et in faltan:
			var nombre: String = {"carne":"carne de jabalí","verdura":"patata o zanahoria","comestible":"seta"}.get(et,et)
			texto("Falta   %d × %s" % [faltan[et],nombre],520,y,18,ORO,460)
			y += 28
	caja(GUARDAR,"324e40",ORO)
	caja(COMER,"426b46",ORO)
	texto("Enter   Cocinar",519,341,18,LUZ,186,true)
	texto("E   Cocinar y comer",718,341,18,LUZ,264,true)
	texto(aviso if aviso else Cocina.bloqueo(jugadora,false),516,403,18,ORO,470,true)
