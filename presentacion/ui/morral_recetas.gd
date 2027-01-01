extends Control

# El pergamino comparte los datos de síntesis sin descubrir recetas al consultarlas.
const TINTA := Color("493526")
const VERDE := Color("375b41")
const FALTA := Color("893e2c")
const NOMBRES := {"frio":"Frío","electrico":"Eléctrico","toxico":"Tóxico","proteccion":"Protección"}
const SELOS := {"vital":"576d46","viento":"406969","electrico":"856127","resonante":"68517a","raro":"695378","tinta":"4c5572","agua":"396782","calor":"995034","frio":"487181","tierra":"785639","toxico":"70527a","proteccion":"74552f"}
var menu
var fuente := SystemFont.new()
var datos := {}
var recetas := []
var nivel := 0
var indice := 0
var destino := -1
var origen := ""

static func resultado(rid: String) -> String:
	var da := String(BD.receta(rid).get("da",""))
	match da:
		"mejora:capacidad": return "inventario"
		"mejora:defensa": return "corteza"
		"mejora:tinta_frasco": return "fragmento_tintero"
		"mejora:cura_pocion": return "pocion_grande"
	return da.get_slice(":",0)

static func progreso(rid: String) -> Dictionary:
	# Contar también los materiales que requieren elección manual en el taller.
	var e := Estado.i()
	var opciones := e.items.duplicate()
	if Sintesis.usa_cofre(rid):
		for id in e.almacen:
			opciones[id] = Sintesis.disponible(id,e)
	var p := Sintesis.puede(rid,opciones)
	var filas := []
	var req := Sintesis.requisitos(rid)
	var suma := Sintesis.totales(opciones)
	for et in req:
		filas.append([et,mini(req[et],suma.get(et,0)),req[et]])
	var base := Sintesis.ancla(rid)
	if base != "":
		filas.append([base, int(Sintesis.disponible(base,e,rid)>0),1])
	var oro := int(BD.receta(rid).get("oro",0))
	if oro > 0:
		filas.append(["oro",mini(Estado.i().oro,oro),oro])
	var estado := "Lista para preparar" if "hoguera" in BD.receta(rid).donde else "Lista con el alquimista"
	if "cocina" in BD.receta(rid).donde:
		estado = "Lista para la olla"
	match p.motivo:
		"ancla": estado = "Falta " + Objetos.nombre(base).to_lower()
		"oro": estado = "Falta oro · %d" % p.oro_falta
		"tope": estado = "Mejora al máximo"
		"gema": estado = "Falta la gema"
		"falta":
			var et: String = p.falta.keys()[0]
			estado = "Falta %s · %d" % [et.capitalize(),p.falta[et]]
	return {"filas":filas,"ok":p.ok,"estado":estado,"motivo":p.motivo}

func _ready() -> void:
	fuente.font_names = PackedStringArray(["Georgia","Noto Serif","DejaVu Serif"])
	mouse_filter = MOUSE_FILTER_STOP

func actualizar(d: Dictionary) -> bool:
	if datos.get("id","") != d.get("id",""):
		nivel = 0
		indice = 0
	datos = d
	recetas = Sintesis.recetas_que_usan(d.id) if not d.is_empty() else []
	if recetas.is_empty():
		nivel = 0
	indice = clampi(indice,0,maxi(0,recetas.size()-1))
	visible = destino >= 0 or nivel > 0 or (d.get("zona","") == "zurron" and Objetos.categoria(d.id) == "componentes")
	queue_redraw()
	return visible

func entrar() -> void:
	if recetas.is_empty():
		return
	nivel = mini(2,nivel+1)
	menu._detalle.mostrar(menu.detalle())
	menu._marco_mochila.queue_redraw()
	Sfx.clic_menu("ui_cambiar")

func tecla(k: Key) -> bool:
	if nivel == 0:
		return false
	match k:
		KEY_ESCAPE, KEY_BACKSPACE:
			nivel -= 1
			Sfx.clic_menu("ui_volver")
		KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT:
			indice = posmod(indice + (-1 if k in [KEY_LEFT,KEY_UP] else 1),recetas.size())
			Sfx.clic_menu("ui_tick")
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_F:
			if nivel == 1:
				entrar()
			else:
				var e := Estado.i()
				e.receta_fijada = "" if e.receta_fijada == recetas[indice] else recetas[indice]
				e.cambiado.emit()
				Sfx.clic_menu("ui_cambiar")
		_: return false
	menu._detalle.mostrar(menu.detalle())
	menu._marco_mochila.queue_redraw()
	return true

func _gui_input(ev: InputEvent) -> void:
	if not ev is InputEventMouseButton or not ev.pressed or destino >= 0:
		return
	if ev.button_index == MOUSE_BUTTON_RIGHT:
		tecla(KEY_ESCAPE)
	elif ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		tecla(KEY_UP if ev.button_index == MOUSE_BUTTON_WHEEL_UP else KEY_DOWN)
	elif ev.button_index == MOUSE_BUTTON_LEFT:
		if nivel > 0 and ev.position.y < 42:
			tecla(KEY_ESCAPE)
		elif nivel == 1:
			var fila := floori((ev.position.y-124)/91)
			var pos := indice / 3 * 3 + fila
			if fila in [0,1,2] and pos < recetas.size():
				indice = pos
				entrar()
			elif ev.position.y > 400:
				tecla(KEY_RIGHT if ev.position.x > 202 else KEY_LEFT)
		elif nivel == 2:
			if ev.position.y > 389:
				tecla(KEY_F)
		elif ev.position.y > 324:
			entrar()

func texto(s: String, y: float, px: int, color := TINTA, x := 202.0, ancho := 352.0, titulo := false) -> void:
	var f: Font = fuente if titulo else TemaInterfaz.fuente()
	while px > 11 and f.get_string_size(s,0,-1,px).x > ancho:
		px -= 1
	draw_string(f,Vector2(x-ancho/2,y),s,1,ancho,px,color)

func linea(y: float) -> void:
	var c := Color("a08051")
	for lado in [-1,1]:
		draw_line(Vector2(202+lado*6,y),Vector2(202+lado*132,y),c,1,true)
		for j in 3:
			var p := Vector2(202+lado*(10+j*10),y)
			draw_colored_polygon(PackedVector2Array([p,p+Vector2(lado*3,-5),p+Vector2(lado*10,-7),p+Vector2(lado*7,-2)]),c)
	draw_circle(Vector2(202,y),3,c)

func sello(et: String, p: Vector2) -> void:
	draw_circle(p,17,Color("947040"),true,-1,true)
	draw_circle(p,15,Color("f4d8a2"),true,-1,true)
	draw_circle(p,14,Color(SELOS.get(et,"665843")),true,-1,true)
	var c := Color("ffedc3")
	if et == "vital":
		draw_polyline(PackedVector2Array([p+Vector2(-5,5),p+Vector2(-6,0),p+Vector2(-3,-4),p+Vector2(6,-7),p+Vector2(5,1),p+Vector2(2,5),p+Vector2(-5,5)]),c,1.5,true)
		draw_line(p+Vector2(-7,7),p+Vector2(2,-3),c,1.5,true)
	elif et == "viento":
		for i in [1,-1]:
			draw_line(p+Vector2(-8,i*2),p+Vector2(3,i*2),c,1.6,true)
			draw_arc(p+Vector2(3,i*5),3,-i*PI/2,i*PI,12,c,1.6,true)
	else:
		match et:
			"agua","tinta":
				draw_arc(p+Vector2(0,2),5.5,-0.5,PI+0.5,16,c,1.6,true)
				draw_polyline(PackedVector2Array([p+Vector2(-5,0),p+Vector2(0,-8),p+Vector2(5,0)]),c,1.6,true)
				if et=="tinta":
					draw_circle(p+Vector2(0,2),3,c)
			"frio","calor","resonante":
				var n := 6 if et=="frio" else 8
				for i in n:
					var v := Vector2.UP.rotated(TAU*i/n)
					draw_line(p+v*(0 if et=="frio" else 5),p+v*9,c,1.5,true)
				if et!="frio":
					draw_circle(p,3,c,et=="calor",1.3,true)
			"electrico":
				draw_polyline(PackedVector2Array([p+Vector2(3,-9),p+Vector2(-4,1),p+Vector2(4,0),p+Vector2(-3,9)]),c,2,true)
			"proteccion":
				draw_polyline(PackedVector2Array([p+Vector2(-6,-6),p+Vector2(6,-6),p+Vector2(5,3),p+Vector2(0,8),p+Vector2(-5,3),p+Vector2(-6,-6)]),c,1.6,true)
			"toxico":
				draw_circle(p+Vector2(0,-4),4,c,false,1.5,true)
				for lado in [-1,1]:
					draw_line(p+Vector2(-5,4+lado*3),p+Vector2(5,4-lado*3),c,1.5,true)
			_:
				draw_polyline(PackedVector2Array([p+Vector2(-8,4),p+Vector2(0,-7),p+Vector2(8,4),p+Vector2(-8,4)]),c,1.6,true)

func _draw() -> void:
	if destino >= 0:
		_comparar()
	elif nivel == 1:
		_lista()
	elif nivel == 2:
		_requisitos()
	elif not datos.is_empty():
		_material()

func texto_breve(s: String,y: float) -> void:
	var f := TemaInterfaz.fuente()
	var px := 16
	while px > 12 and f.get_multiline_string_size(s,1,365,px).y>f.get_height(px)*2.1:
		px -= 1
	draw_multiline_string(f,Vector2(20,y),s,1,365,px,3,TINTA)

func _material() -> void:
	var id: String = datos.id
	texto(datos.tipo.to_upper(),24,14)
	BolsaUI.dibujar_objeto(self,id,Vector2(202,102),142,true)
	texto(datos.nombre,196,30,TINTA,202,325,true)
	linea(217)
	var desc := Objetos.descripcion(id).split(" Aporta")[0]
	if id == "lavanda":
		desc = "Su aroma calma a las criaturas del bosque."
	for uso in datos.usos:
		if not String(uso).begins_with("Entra en:") and not desc.to_lower().contains(String(uso).to_lower()) and id!="lavanda":
			desc = desc.trim_suffix(".")+". "+String(uso)
	texto_breve(desc,244)
	var ets := Objetos.etiquetas(id)
	var paso := minf(136,370.0/maxi(ets.size(),1))
	for i in ets.size():
		var x := 202 + (i-(ets.size()-1)*0.5)*paso
		sello(ets[i],Vector2(x-paso/2+21,303))
		texto("%s +%d" % [NOMBRES.get(ets[i],String(ets[i]).capitalize()),Objetos.potencia(id)],309,17,TINTA,x+18,paso-41,true)
	if id == "baya" and datos.aviso:
		texto(datos.aviso,383,17)
	elif not recetas.is_empty():
		texto("Recetas conocidas",357,20,TINTA,202,340,true)
		var n := mini(5,recetas.size())
		for j in n:
			BolsaUI.dibujar_objeto(self,resultado(recetas[j]),Vector2(202+(j-(n-1)*0.5)*56,390),50,true)
		if recetas.size()>n:
			texto("+%d" % (recetas.size()-n),395,15,TINTA,365,40)
	else:
		if BD.objeto(id).get("uso") == "comer":
			texto(datos.aviso if datos.aviso else "Enter  ·  Comer",383,17)
		else:
			texto("Sin recetas conocidas",383,17)
	texto("%d en el zurrón" % datos.cantidad + ("   ·   %d en el cofre" % datos.en_cofre if datos.en_cofre else ""),446,15)

func _lista() -> void:
	texto("‹  Volver",24,15)
	BolsaUI.dibujar_objeto(self,datos.id,Vector2(202,57),58,true)
	texto("Recetas con "+String(datos.nombre).to_lower(),104,24,TINTA,202,351,true)
	for j in 3:
		var i := indice / 3 * 3 + j
		if i >= recetas.size():
			break
		var rid: String = recetas[i]
		var y := 167+j*91
		if i == indice:
			BolsaUI._caja(Color("57734326"),Color("917043"),2,10).draw(get_canvas_item(),Rect2(16,y-41,373,82))
		var p := progreso(rid)
		BolsaUI.dibujar_objeto(self,resultado(rid),Vector2(61,y),62,true)
		texto(Sintesis.nombre_receta(rid),y-6,20,TINTA,232,265,true)
		texto(("Fijada  ·  " if Estado.i().receta_fijada==rid else "")+p.estado,y+21,16,VERDE if p.ok else FALTA,232,270)
	linea(404)
	texto("‹   %d / %d   ›     ·     Bolsa y cofre mágico" % [indice+1,recetas.size()],437,15)

func _requisitos() -> void:
	var rid: String = recetas[indice]
	var p := progreso(rid)
	texto("‹  Recetas",22,15)
	var id := resultado(rid)
	BolsaUI.dibujar_objeto(self,id,Vector2(202,78),99,true)
	texto(Sintesis.nombre_receta(rid),149,25,TINTA,202,360,true)
	var desc := Objetos.descripcion(id)
	match BD.receta(rid).da:
		"mejora:capacidad": desc = "Añade cuatro huecos al zurrón."
		"mejora:defensa": desc = "Aumenta la defensa en un punto."
		"mejora:tinta_frasco": desc = "Cada frasco recarga un 10 % más de tinta."
		"mejora:cura_pocion": desc = "Las pociones curan 10 puntos más."
	if p.motivo in ["gema","tope"]:
		desc = p.estado
	texto_breve(desc.split(" Aporta")[0],174)
	linea(214)
	var paso := 136.0/maxi(3,p.filas.size())
	for i in p.filas.size():
		var fila: Array = p.filas[i]
		var y: float = 284+(i-(p.filas.size()-1)*0.5)*paso
		var et: String = fila[0]
		var nombre: String = NOMBRES.get(et,et.capitalize())
		if et == Sintesis.ancla(rid) or et == "oro":
			BolsaUI.dibujar_objeto(self,et,Vector2(72,y),36,true)
			nombre = "Oro" if et=="oro" else Objetos.nombre(et)+" de base"
		else:
			sello(et,Vector2(72,y))
		texto(nombre,y+6,18,TINTA,182,174,true)
		texto("%d / %d" % [fila[1],fila[2]],y+6,18,VERDE if fila[1]>=fila[2] else FALTA,313,90)
	var lugar := "Hoguera o alquimista" if "hoguera" in BD.receta(rid).donde else "Solo con el alquimista"
	texto("En una olla caliente" if "cocina" in BD.receta(rid).donde else lugar,376,16)
	BolsaUI._caja(VERDE,Color("ad8552"),2,9).draw(get_canvas_item(),Rect2(64,397,276,43))
	texto("Dejar de seguir" if Estado.i().receta_fijada==rid else "Fijar objetivo",425,19,Color("fff0d4"),202,260,true)

func _comparar() -> void:
	var e := Estado.i()
	var sale: String = e.bolsillo[destino]
	var mover := e.en_bolsillo(origen)
	texto("BOLSILLO   ·   POSICIÓN %d" % (destino+1),52,15)
	texto("Intercambiar" if mover else ("Sustituir frasco" if sale else "Al bolsillo"),113,29,TINTA,202,345,true)
	linea(146)
	for i in 2:
		var id := sale if i==0 else origen
		var x := 104+i*196
		texto("Antes" if i==0 else "Después",188,17,TINTA,x,165)
		if id:
			BolsaUI.dibujar_objeto(self,id,Vector2(x,257),107,true)
		texto(Objetos.nombre(id) if id else "Libre",344,20,TINTA,x,178,true)
	texto("⇄" if mover else "→",267,29)
	linea(374)
	texto("Se conserva el equipado." if mover else "Se equipará "+Objetos.nombre(origen)+".",418,16)
