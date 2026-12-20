extends Control
## EL BRAZAL EN EL HUD: la gema activa y lo que le queda, y las cargas de cada gema. La guardia decide el gasto.
## 20/12/2026 (revisión de menús, Pablo: «Sí, aplícalas»). Antes era una franja roja fija con texto («Alza la guardia») y los cuatro huecos siempre a la vista;
## el rojo chocaba con la vida (reservado para ella desde la maqueta del HUD). Ahora, como el círculo del consumible:
##   · siempre: un círculo de pergamino con el brazal; el anillo de color es lo que le queda a la esencia activa;
##   · solo con la guardia alzada, o `T_ABIERTO` s tras un cambio: los cuatro huecos (1–4) en una tira de pergamino, y el nombre de la activa.
## Nombres: «gema» = cada hueco (1–4); «esencia» = lo que se gasta. Sin texto fijo.
const BRAZAL := preload("res://arte/iconos/brazal_resguardo.png")
const NOMBRES := ["Resina","Baba","Humo","Rocío"]
const T_ABIERTO := 2.5                             ## s que siguen a la vista los huecos tras un cambio
const RADIO := 34.0
const CENTRO := Vector2(48, 72)
const RADIO_HUECO := 16.0
const HUECO_X := 118.0
const PASO_HUECO := 52.0
var _cantidades := PackedInt32Array([0,0,0,0])
var _activa := -1
var _decimas := 0
var _alzada := false
var _viaje := 1.0
var _destello := 0.0
var _t_cambio := -100.0
var _abierto := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name = "EsenciasBrazal"
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left=14
	offset_top=-129
	offset_bottom=-14
	offset_right=372
	pivot_offset=Vector2(0,115)
	visible=false


func actualizar(g: Guardia) -> void:
	if g==null or not Guardia.ACTIVA:
		visible=false
		return
	var antes := _activa
	_activa=-1
	var total := 0
	var cambio := false
	for i in 4:
		var id: String=Guardia.ESENCIAS[i]
		var n := Estado.i().cuenta(id) if Estado.i().engarzada(i) else -1
		total+=maxi(0,n)
		if _cantidades[i]!=n:
			_cantidades[i]=n
			cambio=true
		if Guardia.INFUSIONES[id]["efecto"]==g.infusion:
			_activa=i
	var ahora := Time.get_ticks_msec() / 1000.0
	if cambio or antes != _activa:
		_t_cambio = ahora
	var fase: float = g._engarces.fase if is_instance_valid(g._engarces) else 1.0
	var luz: float = g._engarces.llegada if is_instance_valid(g._engarces) else 0.0
	if fase!=_viaje or luz!=_destello:
		_viaje = fase
		_destello = luz
		cambio = true
	var d := ceili(g.t_infusion*10.)
	var factor := clampf((get_viewport_rect().size.x*0.5-105.)/358.,0.60,1.)
	scale=Vector2.ONE*factor
	var abierto := g.levantada or ahora - _t_cambio < T_ABIERTO or _viaje < 1.0
	var mostrar := g.levantada or _activa>=0 or total>0
	if mostrar and (not visible or cambio or d!=_decimas or antes!=_activa or _alzada!=g.levantada or abierto!=_abierto):
		queue_redraw()
	_decimas=d
	_alzada=g.levantada
	_abierto=abierto
	visible=mostrar


func _hueco(i: int) -> Vector2:
	return Vector2(HUECO_X + i * PASO_HUECO, CENTRO.y)


func _texto(p: Vector2, s: String, tam: int, color: Color, ancho: float = -1.0, contorno: bool = false) -> void:
	var f: Font = TemaInterfaz.fuente()
	var alineacion := HORIZONTAL_ALIGNMENT_CENTER if ancho>0. else HORIZONTAL_ALIGNMENT_LEFT
	if contorno:
		draw_string_outline(f,p,s,alineacion,ancho,tam,TemaInterfaz.CONTORNO_PX,TemaInterfaz.CONTORNO)
	draw_string(f,p,s,alineacion,ancho,tam,color)


func _sello(i: int, c: Vector2, tinta: Color, hueco: Color) -> void:
	draw_set_transform(c, 0.0, Vector2.ONE * 0.8)
	match i:
		0:
			draw_colored_polygon(PackedVector2Array([Vector2(-1,-12),Vector2(4,-4),Vector2(7,-6),Vector2(9,3),Vector2(5,9),Vector2(0,11),Vector2(-6,8),Vector2(-9,2),Vector2(-5,-6),Vector2(-4,0)]),tinta)
			draw_colored_polygon(PackedVector2Array([Vector2(0,-2),Vector2(4,6),Vector2(0,10),Vector2(-4,6)]),hueco)
		1:
			draw_circle(Vector2(-3,4),6.5,tinta)
			draw_circle(Vector2(5,-5),4.5,tinta)
			draw_circle(Vector2(-6,-7),2.3,tinta)
			draw_circle(Vector2(-5,2),1.7,hueco)
		2:
			for n in 3:
				var puntos := PackedVector2Array()
				for x in 21:
					puntos.append(Vector2(x-10.,(n-1)*6.+sin(x*0.30+n*0.38)*2.1))
				draw_polyline(puntos,tinta,2.4,true)
		3:
			draw_colored_polygon(PackedVector2Array([Vector2(0,-12),Vector2(7,0),Vector2(-7,0)]),tinta)
			draw_circle(Vector2(0,2),7.4,tinta)
			draw_arc(Vector2(0,2),4.,0.4,1.8,12,hueco,1.7,true)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	var activa := _activa>=0
	var luz: Color=Guardia.INFUSIONES[Guardia.ESENCIAS[_activa]]["color"] if activa else Color("#95cefa")
	var papel: Color = TemaInterfaz.PERGAMINO_HUD
	# La tira con los cuatro huecos (detrás del círculo), solo cuando hace falta elegir o algo acaba de cambiar.
	if _abierto:
		var tira := StyleBoxFlat.new()
		tira.bg_color = Color(papel, 0.94)
		tira.border_color = TemaInterfaz.BORDE_CALIDO
		tira.set_border_width_all(2)
		tira.set_corner_radius_all(22)
		tira.shadow_color = Color(0,0,0,0.35)
		tira.shadow_size = 4
		tira.anti_aliasing = true
		draw_style_box(tira, Rect2(CENTRO.x, CENTRO.y - 24, HUECO_X - CENTRO.x + PASO_HUECO * 3 + 30, 48))
		for i in 4:
			var p := _hueco(i)
			if _cantidades[i] < 0:                     # sin la gema: hueco vacío y punteado
				draw_arc(p, RADIO_HUECO, 0.0, TAU, 40, Color(TemaInterfaz.BORDE_CALIDO_OSCURO, 0.55), 1.5, true)
				_texto(p + Vector2(-10, 5), str(i+1), 14, Color(TemaInterfaz.TINTA_PERGAMINO, 0.5), 20)
				continue
			var tinta: Color = Guardia.INFUSIONES[Guardia.ESENCIAS[i]]["color"]
			var disponible := _cantidades[i] > 0
			if not disponible and i != _activa:
				tinta = Color("#9a958a")
			if i == _activa:
				draw_circle(p, RADIO_HUECO + 5.0, Color(tinta, 0.30))
			draw_circle(p, RADIO_HUECO, papel.lerp(tinta, 0.18))
			draw_arc(p, RADIO_HUECO, 0.0, TAU, 40, tinta.darkened(0.25), 2.6 if i == _activa else 1.4, true)
			_sello(i, p, tinta.darkened(0.15), papel.lerp(tinta, 0.18))
			# La tecla arriba a la izquierda y las cargas abajo a la derecha.
			_texto(p + Vector2(-RADIO_HUECO - 6, -RADIO_HUECO + 6), str(i+1), 14, TemaInterfaz.TINTA_PERGAMINO, 12)
			_texto(p + Vector2(RADIO_HUECO - 6, RADIO_HUECO + 4), str(_cantidades[i]), 14, TemaInterfaz.TINTA_PERGAMINO if disponible else HudEoW.COLOR_VIDA_BAJA, 14)
		if activa:
			_texto(Vector2(HUECO_X - RADIO_HUECO, CENTRO.y - 32), "%s · %.1f s" % [NOMBRES[_activa], _decimas/10.], 15, TemaInterfaz.TEXTO, -1.0, true)
	# El círculo del brazal, como el del consumible: sombra, marco cálido y pergamino.
	draw_circle(CENTRO + Vector2(0, 3), RADIO + 3.0, Color(0, 0, 0, 0.5))
	draw_circle(CENTRO, RADIO + 2.0, TemaInterfaz.BORDE_CALIDO_OSCURO)
	draw_circle(CENTRO, RADIO, papel)
	draw_arc(CENTRO, RADIO - 1.0, 0.0, TAU, 48, TemaInterfaz.BORDE_CALIDO, 3.0, true)
	Guardia.Engarces.dibujar_icono(self,BRAZAL,Rect2(CENTRO-Vector2(39,40),Vector2(78,78)),_activa)
	if activa:
		var resto := clampf(_decimas/(10.*Guardia.INFUSION_S),0.,1.)
		draw_arc(CENTRO, RADIO + 6.0, -PI/2., -PI/2. + TAU*resto, 40, Color(0, 0, 0, 0.6), 6.0, true)
		draw_arc(CENTRO, RADIO + 6.0, -PI/2., -PI/2. + TAU*resto, 40, luz, 3.5, true)
		draw_circle(CENTRO + Vector2(RADIO * 0.68, RADIO * 0.62), 8.5, TemaInterfaz.BORDE_CALIDO_OSCURO)
		draw_circle(CENTRO + Vector2(RADIO * 0.68, RADIO * 0.62), 7.0, luz)
	if activa and (_viaje<1.0 or _destello>0.0):
		var color: Color = Guardia.Engarces.COLORES[_activa]
		var origen := _hueco(_activa)
		var fin := CENTRO
		# La estela salta del hueco al brazal por encima de la tira.
		for i in range(17,-1,-1):
			var k := float(i)/18.0
			var u := clampf(_viaje-0.37*k,0.0,1.0)
			var p := origen.lerp(fin,u)+Vector2.UP*(sin(u*PI)*23.0)
			if _viaje<1.0:
				draw_circle(p,4.0-2.6*k,Color(color,(1.0-k)*0.84),true,-1,true)
				if i==0:
					draw_circle(p,10.0,Color(color,0.22))
					draw_circle(p,2.7,Color.WHITE,true,-1,true)
		draw_circle(fin,17,Color(color,0.38*_destello))
		draw_circle(fin,6,Color(Color.WHITE,0.84*_destello),true,-1,true)
