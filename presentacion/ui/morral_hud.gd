extends Control

const Ficha = preload("res://presentacion/ui/morral_recetas.gd")
const Marco = preload("res://presentacion/ui/equipo_inventario.gd")
const LUZ := Color("f6ead1")
const ORO := Color("efd4a0")
const ESPERA := 0.28
var hud
var tiempo := -1.0
var seleccion := -1
var receta := ""
var avance := {}
var aviso := 0.0
var fuente := SystemFont.new()

func _ready() -> void:
	fuente.font_names = PackedStringArray(["Georgia","Noto Serif","DejaVu Serif"])
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	actualizar_receta()
	Estado.i().cambiado.connect(actualizar_receta,CONNECT_DEFERRED)

func actualizar_receta() -> void:
	var id := Estado.i().receta_fijada
	if id != receta:
		receta = id if BD.recetas().has(id) else ""
		avance = Ficha.progreso(receta) if receta else {}
		aviso = 0
		queue_redraw()
	elif receta:
		var ahora := Ficha.progreso(receta)
		var sube := false
		for i in ahora.filas.size():
			if ahora.filas[i][1] > avance.filas[i][1]:
				sube = true
		if sube or (ahora.ok and not avance.ok):
			aviso = 3.2
			if ahora.ok and not avance.ok:
				Sfx.clic_menu("ui_cambiar")
		avance = ahora
		queue_redraw()

func cancelar() -> void:
	tiempo = -1
	seleccion = -1
	queue_redraw()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		cancelar()

func actualizar(delta: float) -> void:
	if aviso > 0.0:
		aviso = maxf(0,aviso-delta)
		queue_redraw()
	if tiempo < 0:
		return
	if not hud.libre() or hud.en_guardia:
		cancelar()
		return
	tiempo += delta
	if tiempo >= ESPERA and seleccion < 0:
		var e := Estado.i()
		seleccion = maxi(0,e.bolsillo.find(hud.consumibles.equipado()))
		if e.cuenta(e.bolsillo[seleccion]) <= 0:
			mover(1)
		queue_redraw()

func mover(paso: int) -> void:
	var e := Estado.i()
	for i in range(1,Estado.HEBILLAS+1):
		var pos := posmod(seleccion+paso*i,Estado.HEBILLAS)
		if e.cuenta(e.bolsillo[pos])>0:
			seleccion = pos
			Sfx.clic_menu("ui_tick")
			queue_redraw()
			break

func entrada(ev: InputEvent) -> bool:
	if tiempo >= 0 and ev.is_action_released("cambiar_consumible"):
		if hud.libre() and not hud.en_guardia:
			if seleccion < 0:
				hud.cambiar_equipado()
			else:
				var id: String = Estado.i().bolsillo[seleccion]
				if not id or not hud.consumibles.equipar(id):
					hud.cambiar_equipado()
				else:
					hud.destello_equipado()
					Sfx.clic_menu("ui_cambiar")
		cancelar()
		return true
	if ev is InputEventKey and ev.pressed and not ev.echo and not ev.alt_pressed and not ev.ctrl_pressed and not ev.meta_pressed:
		if ev.is_action("cambiar_consumible") and hud.libre():
			if hud.en_guardia:
				hud.cambiar_equipado()
			else:
				tiempo = 0.0
			return true
		if seleccion >= 0:
			match ev.keycode:
				KEY_LEFT, KEY_UP: mover(-1)
				KEY_RIGHT, KEY_DOWN: mover(1)
				KEY_ESCAPE: cancelar()
				_:
					cancelar()
					return false
			return true
	if seleccion >= 0 and ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		mover(-1 if ev.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
		return true
	return false

func _draw() -> void:
	if seleccion >= 0:
		var e := Estado.i()
		var p := size-Vector2(374,300)
		draw_texture_rect_region(Marco.ATLAS,Rect2(p,Vector2(356,177)),Marco.BOLSILLO)
		var id: String = e.bolsillo[seleccion]
		draw_string(fuente,p+Vector2(15,37),Objetos.nombre(id) if id else "Bolsillo vacío",1,326,21,ORO)
		for j in Estado.HEBILLAS:
			var c := p+Vector2(59+79*j,85)
			var on := seleccion == j
			BolsaUI._caja(Color("506454") if on else Color("162d28"),ORO if on else Color("71816a"),2 if on else 1,9).draw(get_canvas_item(),Rect2(c-Vector2(30,30),Vector2(60,60)))
			var obj: String = e.bolsillo[j]
			if obj:
				if e.cuenta(obj)>0:
					BolsaUI.dibujar_objeto(self,obj,c,53,true)
				else:
					draw_string(fuente,c+Vector2(-20,6),"—",1,40,18,LUZ)
				draw_circle(c+Vector2(22,21),11,Color("193329"))
				draw_string(TemaInterfaz.fuente(),c+Vector2(10,26),str(e.cuenta(obj)),1,24,14,LUZ)
				if obj == hud.consumibles.equipado():
					var q := c+Vector2(24,-23)
					draw_circle(q,10,Color("506454"))
					draw_circle(q,10,ORO,false,1,true)
					draw_polyline(PackedVector2Array([q+Vector2(-5,0),q+Vector2(-1,4),q+Vector2(6,-4)]),LUZ,2,true)
		draw_string(TemaInterfaz.fuente(),p+Vector2(10,148),"← →   Elige    ·    Suelta %s para equipar" % Controles.texto_teclas("cambiar_consumible"),1,336,16,LUZ)
	if aviso > 0 and receta:
		var p := Vector2(size.x-361,100)
		var lineas := PackedStringArray()
		for fila in avance.filas:
			var et: String = fila[0]
			var nombre := Objetos.nombre(et) if et==Sintesis.ancla(receta) else et.capitalize()
			lineas.append("%s %d/%d" % [nombre,fila[1],fila[2]])
		var s := "Ya tienes los ingredientes" if avance.ok else "  ·  ".join(lineas)
		if not avance.ok and lineas.size() > 2:
			s = "  ·  ".join(lineas.slice(0,2))+"\n"+"  ·  ".join(lineas.slice(2))
		if avance.motivo in ["tope","gema"]:
			s = avance.estado
		var alto := 81 if s.length()<33 and not s.contains("\n") else 103
		BolsaUI._caja(Color("162e29ef"),Color("958869"),1,13).draw(get_canvas_item(),Rect2(p,Vector2(342,alto)))
		BolsaUI.dibujar_objeto(self,Ficha.resultado(receta),p+Vector2(41,42),61,true)
		var nombre := Sintesis.nombre_receta(receta)
		var px := 18
		while px > 12 and fuente.get_string_size(nombre,0,-1,px).x > 254:
			px -= 1
		draw_string(fuente,p+Vector2(79,30),nombre,0,256,px,ORO)
		if avance.ok and aviso > 2:
			var d := sin((aviso-2)*PI/1.2)*8
			var c := p+Vector2(61,22)
			draw_line(c-Vector2.UP*d,c+Vector2.UP*d,ORO,2,true)
			draw_line(c-Vector2.RIGHT*d,c+Vector2.RIGHT*d,ORO,2,true)
		draw_multiline_string(TemaInterfaz.fuente(),p+Vector2(79,56),s,0,254,15,2,LUZ)
