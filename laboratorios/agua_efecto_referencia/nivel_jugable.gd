extends "res://presentacion/prueba_test2.gd"
## Nivel real con Jugador3D, grimorio, hechizos y AguaSim3D del juego.
## La sustitución de presentación vive sólo en esta subclase de prueba.
const AguaRef=preload("res://laboratorios/agua_efecto_referencia/agua_jugable.gd")
const FlotadorRef=preload("res://laboratorios/agua_efecto_referencia/flotador.gd")
const VADEO=Rect2i(3,4,4,4)
const HONDA=Rect2i(10,4,4,4)
var agua_ensayo: Node3D
var flotantes_ref: Array[RigidBody3D]=[]
var _hud_ref: Label
var _ref_lista: bool=false
var _ref_paso: float=0.0
var _ref_pos_antes: Vector3
var luz_ref: bool=true
var _sol_original_ref: Vector3

func _ready() -> void:
	super._ready()
	_preparar_prueba.call_deferred()

func _montar_agua_fisica() -> void:
	if not agua_fisica or Engine.is_editor_hint():return
	# Mismo cableado de la maqueta; el único cambio es la clase de presentación.
	# No se sustituye la fábrica global ni se crea una segunda simulación.
	agua_ensayo=AguaRef.new()
	_agua_render=agua_ensayo
	_agua_render.name="AguaReferenciaJugable"
	_agua_render.proveedor=func() -> Variant:return Terreno3D.agua_sim
	_agua_render.proveedor_topes=_topes_agua_canal
	if agua_corre:_agua_render.proveedor_flujo=_flujo_rio
	_agua_render.caida_detectada.connect(_onda_de_caida)
	_agua_render.agua_refraccion=agua_refraccion
	_agua_render.olas_tercera_escala=agua_olas_tercera
	_agua_render.agua_filtro=agua_filtro
	_agua_render.estilo_pantano=estilo=="pantano"
	_agua_render.bajada_lamina=0.0
	if _mat_lecho_agua!=null:_agua_render.enlazar_lecho(_mat_lecho_agua)
	if _adornos_lecho!=null:_agua_render.enlazar_adornos(_adornos_lecho)
	if _orilla_general() and ORILLA_NATURAL.hondo_activo:
		var extra:Dictionary={}
		for yy in range(_lado):
			for xx in range(String(_mapa[yy]).length()):
				if _letra(Vector2i(xx,yy))=="~":extra[Vector2i(xx,yy)]=float(ORILLA_NATURAL.INTENSIDAD_PROFUNDIDAD["rio"])
		_agua_render.intensidad_extra=extra
		_ajustar_agua_hondo()
	add_child(_agua_render)
	_ajustar_filo_ribera()
	if _contacto_tex!=null:
		_agua_render.ajustar("electricidad_mapa",_tex_estado_extra)
		_agua_render.ajustar("electricidad_extension",float(_lado)*S)
		_agua_render.ajustar("electricidad_activa",_descarga_integrada)
	var reloj_mojado:=Timer.new()
	reloj_mojado.wait_time=0.125
	reloj_mojado.autostart=true
	reloj_mojado.timeout.connect(_actualizar_suelo_mojado)
	add_child(reloj_mojado)

func _preparar_prueba() -> void:
	for i in range(600):
		if agua_ensayo!=null and agua_ensayo.listo_ref and get_tree().get_first_node_in_group("spellcaster")!=null:break
		await get_tree().process_frame
	if agua_ensayo==null or not agua_ensayo.listo_ref:return
	_asegurar_ondas()
	_sol_original_ref=_sol.rotation_degrees
	# La luz de bosque cae desde el lado de la cámara: su reflejo queda fuera
	# de la vista. Este ángulo permite comparar el reflejo sin girar la cámara.
	_sol.rotation_degrees=Vector3(-55,165,0)
	# Con el sol enfrente, el suelo húmedo del bosque tapa el ensayo con
	# reflejos blancos. Ajuste de este material local, común a A y B.
	_mat_suelo.set_shader_parameter("rug_mojado",0.82)
	if _contacto_aviso!=null:_contacto_aviso.hide()
	for control in get_tree().root.find_children("*","Control",true,false):
		var guion:Script=control.get_script()
		if guion!=null and guion.resource_path=="res://presentacion/ui/rune_palette.gd":control.hide()
	var lanzador:Node=get_tree().get_first_node_in_group("spellcaster")
	for i in range(3):
		lanzador.select_page(i)
		lanzador.clear_sequence()
		lanzador.place_element(["agua","hielo","viento"][i])
		lanzador.place_sigil("flecha")
	lanzador.select_page(0)
	for rect in [VADEO,HONDA]:_soporte_flotadores(rect)
	reponer_flotantes()
	if Mundo3D.actual!=null:Mundo3D.actual.impacto.connect(_impacto_ref)
	_ui_ref()
	_ref_lista=true
	print("AGUA_REFERENCIA_JUGABLE_LISTA")

func _soporte_flotadores(rect:Rect2i) -> void:
	var a:AguaSim3D=Terreno3D.agua_sim
	var centro:Vector3=Terreno3D.centro_de(rect.position,0.0)
	centro+=Vector3(rect.size.x-1,0,rect.size.y-1)*Terreno3D.casilla*0.5
	var suelo:float=a.superficie_en(centro)-a.profundidad_en(centro)
	var tam:=Vector2(rect.size)*Terreno3D.casilla
	_colision_ref(Vector3(centro.x,suelo-0.1,centro.z),Vector3(tam.x,0.2,tam.y))
	for s in [-1,1]:
		_colision_ref(Vector3(centro.x+s*(tam.x*0.5+0.12),suelo+0.5,centro.z),Vector3(0.24,1.0,tam.y+0.48))
		_colision_ref(Vector3(centro.x,suelo+0.5,centro.z+s*(tam.y*0.5+0.12)),Vector3(tam.x,1.0,0.24))

func _colision_ref(p:Vector3,tam:Vector3) -> void:
	var cuerpo:=StaticBody3D.new()
	cuerpo.name="SoporteFlotadores"
	cuerpo.position=p
	var col:=CollisionShape3D.new()
	var forma:=BoxShape3D.new()
	forma.size=tam
	col.shape=forma
	cuerpo.add_child(col)
	add_child(cuerpo)

func reponer_flotantes() -> void:
	for f in flotantes_ref:
		if is_instance_valid(f):f.queue_free()
	flotantes_ref.clear()
	for ficha in [["caja",Vector2i(11,5)],["tronco",Vector2i(12,6)],["piedra",Vector2i(11,6)]]:
		var f=FlotadorRef.new()
		var tipo:String=ficha[0]
		f.name="Referencia_"+tipo
		f.modelo=agua_ensayo.modelo
		f.agua=Terreno3D.agua_sim
		f.vaiven=0.0
		f.reacciona_ondas=0.45
		f.tamano=Vector3(1.7,0.4,0.4) if tipo=="tronco" else Vector3(0.8,0.65,0.8)
		f.densidad=2.6 if tipo=="piedra" else (0.65 if tipo=="tronco" else 0.45)
		f.color=Color(0.34,0.36,0.36) if tipo=="piedra" else (Color(0.42,0.24,0.09) if tipo=="tronco" else Color(0.77,0.49,0.16))
		f.position=Terreno3D.centro_de(ficha[1],0)
		f.position.y=Terreno3D.agua_sim.superficie_en(f.position)+1.2
		add_child(f)
		flotantes_ref.append(f)

func _process(delta:float) -> void:
	super._process(delta)
	if not _ref_lista:return
	if luz_ref:_sol.rotation_degrees=Vector3(-55,165,0)
	var lanzador:Node=get_tree().get_first_node_in_group("spellcaster")
	var j:Node3D=lanzador.jugador if lanzador!=null else null
	_ref_paso-=delta
	if j!=null and _ref_paso<=0.0:
		_ref_paso=0.12
		if j.position.distance_to(_ref_pos_antes)>0.025:agua_ensayo.huella(j.position)
		_ref_pos_antes=j.position
	if _hud_ref!=null:
		_hud_ref.text="%s · %s · %.1f u³\nIzquierda: vadear · Derecha: honda y flotación\n1 agua · 2 hielo · 3 viento (mantener y soltar)\nWASD mover · T grimorio · F1 paleta · Alt+V comparar A/B/C" % [["A · AGUA ACTUAL","B · AGUA NUEVA","C · ACABADO C"][agua_ensayo.modo],["Azul","Clara","Turbia"][agua_ensayo.perfil_ref],Terreno3D.agua_sim.volumen_total()]

func _actualizar_hud() -> void:
	# El HUD técnico de la maqueta tapa el agua y los controles del playtest.
	if _hud!=null:_hud.hide()

func _impacto_ref(p:Vector3,_elemento:String,_radio:float) -> void:
	agua_ensayo.huella(p,0.5)

## 3/12: pasa por A → B → C (C = agua oficial con el acabado C; ver agua_jugable.gd).
func alternar_agua() -> void:
	if agua_ensayo!=null:agua_ensayo.poner_modo((agua_ensayo.modo+1)%3)

func _input(ev:InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.alt_pressed and ev.keycode==KEY_V:
		alternar_agua()
		get_viewport().set_input_as_handled()

func _ui_ref() -> void:
	var capa:=CanvasLayer.new()
	capa.layer=8
	add_child(capa)
	var panel:=PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left=-520
	panel.offset_right=-12
	panel.offset_top=10
	var estilo:=StyleBoxFlat.new()
	estilo.bg_color=Color(0.025,0.055,0.07,0.9)
	estilo.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel",estilo)
	capa.add_child(panel)
	var columna:=VBoxContainer.new()
	panel.add_child(columna)
	_hud_ref=Label.new()
	_hud_ref.add_theme_color_override("font_color",Color(0.62,0.9,0.96))
	_hud_ref.add_theme_font_size_override("font_size",15)
	columna.add_child(_hud_ref)
	var fila:=HFlowContainer.new()
	columna.add_child(fila)
	_boton_ref(fila,"Comparar A/B/C",alternar_agua)
	for i in range(3):_boton_ref(fila,["Azul","Clara","Turbia"][i],agua_ensayo.poner_perfil.bind(i))
	_boton_ref(fila,"Microdetalle",func():agua_ensayo.poner_micro(not agua_ensayo.microdetalle))
	_boton_ref(fila,"Luz bosque / ensayo",cambiar_luz_prueba)
	_boton_ref(fila,"Helar / fundir",helar_fundir_prueba)
	_boton_ref(fila,"Reponer objetos",reponer_flotantes)

func cambiar_luz_prueba() -> void:
	luz_ref=not luz_ref
	_sol.rotation_degrees=Vector3(-55,165,0) if luz_ref else _sol_original_ref

func helar_fundir_prueba() -> void:
	var p:Vector3=Terreno3D.centro_de(Vector2i(12,6),0.0)
	var sim:AguaSim3D=Terreno3D.agua_sim
	p.y=sim.superficie_en(p)
	Mundo3D.aplicar_accion(AccionElemental.nueva("fuego" if sim.hielo_en(p)!=-INF else "hielo",p))

func _boton_ref(fila:Container,texto:String,accion:Callable) -> void:
	var b:=Button.new()
	b.text=texto
	b.focus_mode=Control.FOCUS_NONE
	b.pressed.connect(accion)
	fila.add_child(b)
