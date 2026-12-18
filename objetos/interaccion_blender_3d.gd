extends Area3D
## Caldera dañable y barril de apertura. El barril de pólvora usa Barril3D.
signal cambiado
signal apertura_cambiada(valor: bool)
signal danada
## 13/12 (Pablo, revisión de reactivos, caldera: «Crear un efecto de metal caliente»; la medida decía que fuego y agua «no cuadran con lo previsto»): el FUEGO
## pone la caldera AL ROJO (el hierro emite rojo-naranja, una luz que late, calima) y se enfría sola en T_ENFRIA s; el AGUA sobre la caldera caliente da una
## nube de VAPOR y la enfría de golpe. Fría, el agua no le hace nada (y no dice que reacciona).
signal calentada
signal enfriada
const T_CALIENTA: float = 0.45          ## s que tarda en ponerse al rojo
const T_ENFRIA: float = 10.0            ## s que tarda en enfriarse sola
const UMBRAL_CALIENTE: float = 0.25
var caliente := false                   ## condición medible: está al rojo
var vapores: int = 0                    ## veces que el agua la ha hecho soltar vapor (las pruebas)
## 15/12/2026 (idea «caldera de niebla», aceptada por Pablo): con `niebla=si` el vapor de la caldera al rojo es una PANTALLA: marca vapor de suelo en su
## casilla y las de alrededor durante NIEBLA_S s y esas casillas cortan la vista de los enemigos (`CoberturaVapor.pantallas`). Hay que volver a calentarla
## para repetirlo, y se enfría sola: no es una cortina permanente.
const NIEBLA_RADIO: int = 1
const NIEBLA_S: float = 8.0
var niebla := false
var nieblas: int = 0                    ## pantallas de vapor dadas (las pruebas)
var _calentando := false
var _luz_calor: OmniLight3D
var _calima: GPUParticles3D
var _t_late: float = 0.0
const ESTADOS = preload("res://presentacion/estados_blender_3d.gd")
var tipo: String = "caldera"
var celda := Vector2i.ZERO
var flag: String = ""
var abollada := false
var abierto := false
var calor := 0.0
var visual: Node3D
var _bisagra: Node3D
var _tween: Tween
var _hierro: Array[StandardMaterial3D] = []

func preparar(c: Vector2i, clase: String, clave: String) -> void:
	celda=c; tipo=clase; flag=clave
	position=Terreno3D.centro_de(c,Terreno3D.y_pies(c))

func _ready() -> void:
	collision_mask=0; monitoring=false
	collision_layer=Lanzador3D.CAPA_REACTIVO if tipo=="caldera" else 0
	Terreno3D.bloquear_celda(celda)
	abollada=tipo=="caldera" and flag!="" and Flags.i().tiene(flag)
	abierto=tipo=="barril_almacen" and flag!="" and Flags.i().tiene(flag)
	_montar()
	var forma:=CollisionShape3D.new()
	var caja:=BoxShape3D.new()
	var medida: AABB=Pieza3D._caja(visual,Transform3D.IDENTITY)
	caja.size=medida.size; forma.shape=caja; forma.position=medida.get_center()
	add_child(forma)
	if tipo=="caldera": add_to_group("explosionable")
	else:
		add_to_group("barril_abrible")
		# La pista común también avisa a CargarObjeto3D de que E tiene
		# una interacción prioritaria; evita coger un objeto cercano.
		add_to_group(PistaProximidad.GRUPO)
		PistaProximidad.asegurar(get_tree())
	set_process(false)
	set_process_unhandled_input(tipo=="barril_almacen")

func _montar() -> void:
	if is_instance_valid(visual):
		remove_child(visual); visual.queue_free()
	_hierro.clear()
	visual=ESTADOS.cargar("barril_articulado" if tipo=="barril_almacen" else "caldera_abollada") if tipo=="barril_almacen" or abollada else PiezaFuego3D.crear("caldera_cuerpo")
	if visual==null: visual=Node3D.new()
	visual.name="visual"
	add_child(visual)
	if tipo=="barril_almacen":
		_bisagra=visual.find_child("bisagra_tapa",true,false)
		if _bisagra!=null: _bisagra.rotation.x=-deg_to_rad(105) if abierto else 0.0
	else:
		for m: MeshInstance3D in visual.find_children("*","MeshInstance3D",true,false):
			for s in m.mesh.get_surface_count():
				var mat: Material=m.get_active_material(s)
				if mat is StandardMaterial3D:
					var copia:=mat.duplicate() as StandardMaterial3D
					m.set_surface_override_material(s,copia); _hierro.append(copia)
			m.material_override=null
		poner_calor(calor)

func poner_calor(valor: float) -> void:
	calor=clampf(valor,0,1)
	for m in _hierro:
		m.emission_enabled=calor>0.02
		m.emission=Color(1,0.10,0.0)
		m.emission_energy_multiplier=calor*calor*0.7
		# El hierro claro más la emisión roja daba rosa: al calentarse el propio metal se oscurece hacia rojo (así el rojo queda saturado).
		if not m.has_meta("albedo_frio"): m.set_meta("albedo_frio",m.albedo_color)
		var frio: Color=m.get_meta("albedo_frio")
		m.albedo_color=frio.lerp(Color(frio.r*0.62,frio.g*0.16,frio.b*0.12,frio.a),calor)
	var era: bool=caliente
	caliente=calor>=UMBRAL_CALIENTE
	if is_inside_tree():
		if calor>0.02 and _luz_calor==null:
			var medida: AABB=Pieza3D._caja(visual,Transform3D.IDENTITY) if is_instance_valid(visual) else AABB(Vector3.ZERO,Vector3.ONE)
			_luz_calor=OmniLight3D.new()
			_luz_calor.name="luz_calor"
			_luz_calor.light_color=Color(1.0,0.18,0.03)
			_luz_calor.omni_range=maxf(2.0,medida.size.length()*1.3)
			_luz_calor.shadow_enabled=false
			_luz_calor.position=medida.get_center()+Vector3(0,medida.size.y*0.2,medida.size.z*0.6)
			add_child(_luz_calor)
			# Calima: humo fino y oscuro que sube del hierro caliente.
			_calima=VfxPuzle3D._emisor(self,medida.get_center()+Vector3(0,medida.size.y*0.5,0),"",7,1.5,0.5,0.55,
				{"color":Color(0.2,0.13,0.11,0.4),"gravedad":0.6,"abanico":22.0,"continuo":true,"radio_emision":maxf(0.2,medida.size.x*0.3),"crece":true})
			_calima.name="calima_calor"
		if _luz_calor!=null: _luz_calor.light_energy=calor*calor*0.8
		if _calima!=null: _calima.emitting=caliente
	if caliente!=era:
		if caliente: calentada.emit()
		else: enfriada.emit()
		cambiado.emit()

## FUEGO: sube al rojo en T_CALIENTA s y luego se enfría sola.
func calentar() -> void:
	_calentando=true
	set_process(true)
	Sfx.play(self,"fuego")

## AGUA: si estaba caliente, vapor y fría de golpe. Devuelve si soltó vapor.
func enfriar_con_agua() -> bool:
	var estaba: bool=calor>0.05
	_calentando=false
	if estaba:
		vapores+=1
		if niebla and Terreno3D.estados!=null:
			nieblas+=1
			for dx in range(-NIEBLA_RADIO,NIEBLA_RADIO+1):
				for dy in range(-NIEBLA_RADIO,NIEBLA_RADIO+1):
					var cn:=celda+Vector2i(dx,dy)
					if Terreno3D.estados.poner(cn,EstadosSuelo3D.VAPOR,true,1.0,NIEBLA_S) or Terreno3D.estados.tiene(cn,EstadosSuelo3D.VAPOR):
						CoberturaVapor.marcar_pantalla(cn)
		if get_parent() is Node3D and is_inside_tree():
			var medida: AABB=Pieza3D._caja(visual,Transform3D.IDENTITY)
			var arriba: Vector3=global_position+medida.get_center()+Vector3(0,medida.size.y*0.4,0)
			VfxPuzle3D.vapor(get_parent() as Node3D,arriba,1.8)
			VfxPuzle3D.vapor(get_parent() as Node3D,arriba+Vector3(0.25,0.3,0.2),1.3)
			Mundo3D.avisar_reaccion(Mundo3D.R_APAGADO_AGUA,global_position,self)
		Sfx.play(self,"agua")
	poner_calor(0)
	return estaba

func _process(delta: float) -> void:
	if tipo!="caldera":
		set_process(false)
		return
	_t_late+=delta
	if _calentando:
		poner_calor(calor+delta/T_CALIENTA)
		if calor>=1.0: _calentando=false
	elif calor>0.0:
		poner_calor(calor-delta/T_ENFRIA)
	if _luz_calor!=null: _luz_calor.light_energy=calor*calor*(0.8+0.2*sin(_t_late*6.0))
	if calor<=0.0 and not _calentando: set_process(false)

func abollar() -> void:
	if tipo!="caldera" or abollada: return
	abollada=true
	if flag!="": Flags.i().poner(flag)
	_montar()
	preload("res://presentacion/feedback_objeto_3d.gd").sacudir(visual,0.05)
	Sfx.play(self,"tierra")
	cambiado.emit()
	danada.emit()

func on_spell_hit(runa: RuneData, _dir: Vector3=Vector3.ZERO, hechizo: Hechizo=null) -> void:
	if tipo!="caldera" or runa==null: return
	var materia: Dictionary=Materia.de(hechizo if hechizo!=null else runa)
	var via: String=Materia.via(materia)
	if via=="fuego": calentar()
	elif via in ["agua","hielo"]: enfriar_con_agua()
	elif Materia.golpea(materia): abollar()

func spell_reacts(runa: RuneData, _dir: Vector3=Vector3.ZERO, hechizo: Hechizo=null) -> bool:
	if tipo!="caldera" or runa==null: return false
	var materia: Dictionary=Materia.de(hechizo if hechizo!=null else runa)
	var via: String=Materia.via(materia)
	return via=="fuego" or (via in ["agua","hielo"] and calor>0.05) or (not abollada and Materia.golpea(materia))
func recibir_explosion(_punto: Vector3) -> void: abollar()
func nivel_altura() -> int: return 1
func carried_element() -> RuneData: return null

func poner_abierto(valor: bool, animar: bool=true) -> void:
	if tipo!="barril_almacen" or abierto==valor: return
	abierto=valor
	if flag!="": Flags.i().poner(flag,valor)
	if _tween!=null and _tween.is_valid(): _tween.kill()
	if _bisagra!=null:
		var destino: float=-deg_to_rad(105) if abierto else 0.0
		if animar:
			_tween=create_tween()
			_tween.tween_property(_bisagra,"rotation:x",destino,0.55).set_trans(Tween.TRANS_SINE)
		else: _bisagra.rotation.x=destino
	cambiado.emit()
	apertura_cambiada.emit(abierto)

func abrir() -> void: poner_abierto(true)
func cerrar() -> void: poner_abierto(false)

func _jugador() -> Node3D:
	var lanz:=get_tree().get_first_node_in_group("spellcaster")
	return lanz.get("jugador") as Node3D if lanz!=null else null
func accion_pista() -> String:
	if tipo!="barril_almacen": return ""
	var pj:=_jugador()
	if pj==null or pj.global_position.distance_to(global_position)>2.4: return ""
	if pj is Jugador3D and pj.lleva_carga(): return ""
	return "Cerrar" if abierto else "Abrir"
func _unhandled_input(evento: InputEvent) -> void:
	if not evento.is_action_pressed("interactuar",false): return
	if accion_pista()=="": return
	var pj:=_jugador()
	if pj==null or pj.global_position.distance_to(global_position)>2.4: return
	for otro in get_tree().get_nodes_in_group("barril_abrible"):
		if otro!=self and pj.global_position.distance_to(otro.global_position)<pj.global_position.distance_to(global_position): return
	poner_abierto(not abierto)
	get_viewport().set_input_as_handled()
