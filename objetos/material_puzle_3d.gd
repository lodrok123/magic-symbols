extends "res://objetos/reactor_elemental_3d.gd"
## Pieza de campaña, creada por el catálogo de Puzle3D. No depende del lab.
signal secada
signal rota
signal llenado
signal separado
const Registro = preload("res://mundo/materiales_nivel.gd")
const Recursos = preload("res://presentacion/elementos/recursos_elementales.gd")
const Greedy = preload("res://presentacion/elementos/solidos_greedy.gd")
const VaporVisual = preload("res://presentacion/elementos/vapor_compuesto_3d.gd")
const Caldera = preload("res://arte/meshy/blender_interacciones/caldera_abollada.glb")
const Pila = preload("res://arte/piezas/pila_ofrenda.tscn")
const Frasco = preload("res://arte/piezas/pocion_alq_0.tscn")
const FrascoAceite = preload("res://arte/piezas/pocion_alq_3.tscn")
const Norn = preload("res://presentacion/elementos/norn/materiales.gd")
const ImpactoNorn = preload("res://presentacion/elementos/norn/impacto.gd")
var celda := Vector2i.ZERO
var nivel_material: String = ""
var id_material: String = ""
var recogidos = Capas.new()
var parametros: Dictionary = {}
var dibujo: Node3D
var rotulo: Label3D
var vapor_visual: Node3D
var _bloqueaba: bool = false
var ultima_reaccion: String = ""
var esta_seca: bool:
	get: return inventario.solido>0
var esta_rota: bool:
	get: return inventario.escombro>0
var esta_lleno: bool:
	get: return inventario.condensada>=inventario.capacidad-0.001
var esta_separado: bool:
	get: return float(recogidos.cantidades.get("aceite",0))>=0.999

func preparar(c: Vector2i, nivel: String, id: String, tipo: String, p: Dictionary) -> void:
	celda=c
	nivel_material=nivel
	id_material=id
	modo={"baba":"baba","condensador":"condensacion","liquidos":"capas"}[tipo]
	parametros=p.duplicate(true)
	position=Terreno3D.centro_de(c,Terreno3D.y_pies(c))

func _ready() -> void:
	super._ready()
	add_to_group(Reactivo3D.GRUPO_REACTIVO)
	add_to_group("comparacion_norn")
	if modo=="condensacion":
		inventario.agua=clampf(float(parametros.get("agua",8)),0,100)
		inventario.capacidad=clampf(float(parametros.get("capacidad",6)),0.1,100)
	elif modo=="baba" and bool(parametros.get("seca",false)):
		inventario.baba=0
		inventario.solido=3
		inventario.vapor=1
	elif modo=="capas":
		for id in ["agua","aceite","salmuera"]:
			var cantidad: float = clampf(float(parametros.get(id,1)),0,20)
			if cantidad>0: liquidos.anadir(id,cantidad)
	solido.get_parent().collision_layer=Terreno3D.CAPA_SOLIDO
	var forma := BoxShape3D.new()
	forma.size=Vector3(1.8,1.2,1.8)
	solido.shape=forma
	solido.position.y=0.6
	dibujo=Node3D.new()
	add_child(dibujo)
	rotulo=Label3D.new()
	rotulo.font_size=32
	rotulo.pixel_size=0.007
	rotulo.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.position.y=2.1
	rotulo.no_depth_test=false
	add_child(rotulo)
	vapor_visual=VaporVisual.new()
	add_child(vapor_visual)
	cambio.connect(_refrescar)
	Registro.registrar(self)
	_refrescar()

func _exit_tree() -> void:
	# El estado ya se actualiza al cambiar; no escribir durante la descarga.
	if _bloqueaba and Terreno3D.hay_mundo(): Terreno3D.liberar_celda(celda)

func ocupada() -> bool:
	if super.ocupada(): return true
	# Jugador3D se mueve como Node3D: no aparece en intersect_shape.
	var actores: Array[Node] = get_tree().get_nodes_in_group("combate3d")
	for lanzador in get_tree().get_nodes_in_group("spellcaster"):
		var jugador: Variant = lanzador.get("jugador")
		if jugador is Node3D: actores.append(jugador)
	for actor in actores:
		if not is_instance_valid(actor) or not (actor is Node3D): continue
		var p: Vector3 = to_local(actor.global_position)
		if absf(p.x)<1.2 and absf(p.z)<1.2 and p.y<1.2 and p.y+1.6>0: return true
	return false

func spell_reacts(runa: RuneData, _dir: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> bool:
	if runa==null: return false
	var tags: Array = hechizo.etiquetas if hechizo!=null else runa.tags
	match modo:
		"baba": return (tags.has("calor") and inventario.baba>=4) or (tags.has("tierra") and esta_seca)
		"condensacion": return (tags.has("calor") and inventario.agua>0) or (tags.has("frio") and inventario.vapor>0 and not esta_lleno)
		"capas": return (tags.has("agua") and liquidos.total()<8) or (tags.has("viento") and liquidos.total()>0)
	return false

func on_spell_hit(runa: RuneData, dir: Vector3 = Vector3.ZERO, hechizo: Hechizo = null) -> void:
	if not spell_reacts(runa,dir,hechizo): return
	var tags: Array = hechizo.etiquetas if hechizo!=null else runa.tags
	var antes: Dictionary = a_dic()
	var seco_antes: bool = esta_seca
	var roto_antes: bool = esta_rota
	var lleno_antes: bool = esta_lleno
	var separado_antes: bool = esta_separado
	if modo=="capas":
		if tags.has("agua"): liquidos.anadir("agua",minf(0.5,8-liquidos.total()))
		if tags.has("viento"):
			var retirado: Dictionary = liquidos.extraer_superficie(1)
			for id in retirado: recogidos.anadir(id,float(retirado[id]))
	else:
		if modo=="baba":
			if tags.has("calor"): inventario.secar(ocupada())
			if tags.has("tierra"): inventario.romper()
		else:
			if tags.has("calor"): inventario.evaporar(2)
			if tags.has("frio"): inventario.condensar(2)
	if a_dic()!=antes:
		if Norn.activo():
			var impacto := ImpactoNorn.new()
			add_child(impacto)
			impacto.position.y=.6
			impacto.preparar("salpicadura",Color(1,.57,0) if modo=="baba" else Color(.35,.85,.88))
		if tags.has("calor"): vapor_visual.emitir(Vector3(0,0.8,0),0.7)
		cambio.emit()
		if esta_seca and not seco_antes: secada.emit()
		if esta_rota and not roto_antes: rota.emit()
		if esta_lleno and not lleno_antes: llenado.emit()
		if esta_separado and not separado_antes: separado.emit()
	elif modo=="baba":
		ultima_reaccion="Aparta a quien ocupa el hueco"
		_refrescar()

func a_dic() -> Dictionary:
	var d: Dictionary = super.a_dic()
	d["recogidos"]=recogidos.guardar()
	return d

func desde_dic(d: Dictionary) -> bool:
	if d.get("modo",modo)!=modo: return false
	var restaurados := Capas.new()
	if not (d.get("recogidos",{}) is Dictionary) or not restaurados.cargar(d.get("recogidos",{})): return false
	var inv := Inventario.new()
	var capas := Capas.new()
	if not (d.get("inventario") is Dictionary) or not inv.cargar(d.inventario): return false
	if not (d.get("liquidos") is Dictionary) or not capas.cargar(d.liquidos): return false
	inventario=inv
	liquidos=capas
	recogidos=restaurados
	cambio.emit()
	return true

func _refrescar() -> void:
	if not is_instance_valid(dibujo): return
	for n in dibujo.get_children(): n.free()
	match modo:
		"baba":
			if esta_seca and _tapon_seco():
				pass
			elif esta_seca:
				var celdas: Dictionary = {}
				for x in range(3):
					for y in range(2):
						for z in range(3): celdas[Vector3i(x,y,z)]=1
				var mi := MeshInstance3D.new()
				mi.mesh=Greedy.new().construir(celdas,0.6)
				var mat := StandardMaterial3D.new()
				mat.vertex_color_use_as_albedo=true
				mat.vertex_color_is_srgb=true
				mat.roughness=0.92
				mi.material_override=mat
				if Norn.activo(): mi.material_override=Norn.solido(true)
				dibujo.add_child(mi)
				mi.position=Vector3(-0.9,0,-0.9)
			elif not esta_rota:
				var mi := MeshInstance3D.new()
				var esfera := SphereMesh.new()
				esfera.radius=0.9
				esfera.height=0.3
				mi.mesh=esfera
				var mat: ShaderMaterial = Recursos.liquido()
				mat.set_shader_parameter("tono_a",Color(0.14,0.3,0.05))
				mat.set_shader_parameter("tono_b",Color(0.4,0.65,0.15))
				mat.set_shader_parameter("tono_c",Color(0.7,0.8,0.35))
				if Norn.activo(): mat=Norn.liquido("baba")
				mi.material_override=mat
				dibujo.add_child(mi)
				mi.position.y=0.17
			else:
				for k in range(3):
					var trozo: MeshInstance3D = _caja(Vector3((k-1)*0.45,0.14,0),Vector3(0.3,0.28,0.36),Color("a57d45"))
					if Norn.activo(): trozo.material_override=Norn.solido(true)
			rotulo.text="BABA · Fuego → Tierra" if not esta_rota else "Paso liberado · residuo conservado"
			if esta_seca: rotulo.text="TAPÓN SECO · rompe con Tierra"
		"condensacion":
			var origen: Vector3 = _recipiente(Caldera,Vector3(-0.5,0,0),1.0,"Origen")
			var receptor: Vector3 = _recipiente(Pila,Vector3(0.55,0,0),0.85,"Receptor")
			# Solo se dibuja contenido real: el receptor vacío deja ver su cavidad.
			if inventario.agua>0:
				_superficie(Vector3(-0.5,origen.y*(0.43+0.38*clampf(inventario.agua/8.0,0,1)),0),0.30,0.012,Color.WHITE,true)
			if inventario.condensada>0:
				_superficie(Vector3(0.55,receptor.y*(0.52+0.28*clampf(inventario.condensada/inventario.capacidad,0,1)),0),0.20,0.012,Color.WHITE,true)
			_etiqueta("Origen",Vector3(-0.5,origen.y+0.12,0))
			_etiqueta("Receptor",Vector3(0.55,receptor.y+0.12,0))
			rotulo.text="CONDENSADOR · Fuego → Hielo\nAgua %.1f · vapor %.1f · receptor %.1f/%.1f"%[inventario.agua,inventario.vapor,inventario.condensada,inventario.capacidad]
		"capas":
			var deposito: Vector3 = _recipiente(Caldera,Vector3(-0.35,0,0),1.15,"Mezcla")
			var alto: float = deposito.y*0.43
			for capa in liquidos.capas():
				var h: float = float(capa.volumen)*deposito.y*0.38/8.0
				_superficie(Vector3(-0.35,alto+h/2,0),0.345,h,capa.color,false)
				alto+=h
			_etiqueta("Mezcla %.1f"%liquidos.total(),Vector3(-0.35,deposito.y+0.12,0))
			for id in recogidos.cantidades:
				var q: float = float(recogidos.cantidades[id])
				var orden: int = ["aceite","agua","salmuera"].find(id)
				if q>0:
					var pos := Vector3(0.62,0,(orden-1)*0.5)
					var tam: Vector3 = _recipiente(FrascoAceite if id=="aceite" else Frasco,pos,0.34,"Recogido_"+id)
					_etiqueta("%s %.1f"%[id,q],pos+Vector3(0,tam.y+0.1,0),Capas.TIPOS[id].color)
			rotulo.text="DECANTADOR · Viento separa por arriba\nMezcla %.1f · recogido %.1f · aceite %.1f"%[liquidos.total(),recogidos.total(),float(recogidos.cantidades.get("aceite",0))]
	_actualizar_solidez.call_deferred()

## 13/12 (Pablo, revisión de reactivos, `baba_seca`: «Falta asset»): el tapón seco era un bloque de vóxeles marrón liso. Ahora es el BLOQUE DE TIERRA de Meshy
## (arte/meshy/piezas/bloque_tierra_1.glb: un terrón cuadrado con piedras al pie), a escala uniforme hasta TAPON_ANCHO y teñido hacia el verde oliva de la
## baba ya seca (la baba viva es verde: se reconoce que es la misma materia, endurecida). Con Norn activo o sin la pieza, el bloque de antes.
const TAPON_SECO: String = "res://arte/meshy/piezas/bloque_tierra_1.glb"
const TAPON_ANCHO: float = 1.7
const TAPON_TINTE: Color = Color(0.74, 0.92, 0.50)

func _tapon_seco() -> bool:
	if Norn.activo() or not PiezaPuzle3D.usar_modelos or not ResourceLoader.exists(TAPON_SECO):
		return false
	var escena: PackedScene = load(TAPON_SECO) as PackedScene
	if escena == null:
		return false
	var tam: Vector3 = _recipiente(escena, Vector3.ZERO, TAPON_ANCHO, "TaponSeco")
	if tam == Vector3.ZERO:
		return false
	for m in dibujo.get_node("TaponSeco").find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in range(mi.mesh.get_surface_count()):
			var mat: BaseMaterial3D = mi.get_active_material(i) as BaseMaterial3D
			if mat == null:
				continue
			var copia: BaseMaterial3D = mat.duplicate() as BaseMaterial3D
			copia.albedo_color = Color(mat.albedo_color.r * TAPON_TINTE.r, mat.albedo_color.g * TAPON_TINTE.g, mat.albedo_color.b * TAPON_TINTE.b, mat.albedo_color.a)
			mi.set_surface_override_material(i, copia)
	return true

func _actualizar_solidez() -> void:
	var bloquea: bool = modo=="baba" and esta_seca
	solido.disabled=not bloquea
	if bloquea and not _bloqueaba: Terreno3D.bloquear_celda(celda,self)
	elif not bloquea and _bloqueaba: Terreno3D.liberar_celda(celda)
	_bloqueaba=bloquea

func _recipiente(escena: PackedScene, pos: Vector3, ancho: float, nombre: String) -> Vector3:
	var soporte := Node3D.new()
	soporte.name=nombre
	dibujo.add_child(soporte)
	var modelo := escena.instantiate() as Node3D
	soporte.add_child(modelo)
	var caja: AABB = _limites_modelo(modelo,Transform3D.IDENTITY)
	var factor: float = ancho/maxf(caja.size.x,caja.size.z)
	# Normalizar sin tocar los assets compartidos ni añadir sus propias colisiones.
	soporte.scale=Vector3.ONE*factor
	soporte.position=pos+Vector3(-caja.get_center().x,-caja.position.y,-caja.get_center().z)*factor
	return caja.size*factor

func _limites_modelo(nodo: Node, acumulada: Transform3D) -> AABB:
	var t: Transform3D = acumulada*nodo.transform if nodo is Node3D else acumulada
	var caja := AABB()
	var vacia: bool = true
	if nodo is MeshInstance3D and nodo.mesh!=null:
		caja=t*nodo.mesh.get_aabb()
		vacia=false
	for hijo in nodo.get_children():
		var sub: AABB = _limites_modelo(hijo,t)
		if sub.size!=Vector3.ZERO:
			caja=sub if vacia else caja.merge(sub)
			vacia=false
	return caja

func _superficie(pos: Vector3, radio: float, altura: float, color: Color, agua: bool) -> void:
	var mi := MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius=radio
	cilindro.bottom_radius=radio
	cilindro.height=altura
	cilindro.radial_segments=40
	mi.mesh=cilindro
	if agua:
		var mat: ShaderMaterial = Recursos.liquido()
		# La cavidad mide centímetros: el fundido de un charco borraría el contenido.
		mat.set_shader_parameter("suavidad_contacto",0.025)
		if Norn.activo(): mat=Norn.liquido()
		mi.material_override=mat
	else:
		# Capas opacas: los volúmenes apilados transparentes mezclaban sus colores
		# y ocultaban cuál era la superficie que se iba a retirar.
		var mat := StandardMaterial3D.new()
		mat.albedo_color=Color(color.r,color.g,color.b,1)
		mat.roughness=0.24
		mi.material_override=mat
		if Norn.activo():
			var liquido_norn: ShaderMaterial = Norn.liquido()
			# Aceite y salmuera no son el veneno de Norn: conservar su identidad.
			liquido_norn.set_shader_parameter("somero",color)
			liquido_norn.set_shader_parameter("hondo",color.darkened(.2))
			liquido_norn.set_shader_parameter("alfa_somero",1.0)
			liquido_norn.set_shader_parameter("alfa_hondo",1.0)
			liquido_norn.set_shader_parameter("borde",color.lightened(.1))
			liquido_norn.set_shader_parameter("fuerza_espuma",0.0)
			mi.material_override=liquido_norn
	dibujo.add_child(mi)
	mi.position=pos

func _etiqueta(texto: String, pos: Vector3, color: Color = Color.WHITE) -> void:
	var etiqueta := Label3D.new()
	etiqueta.text=texto
	etiqueta.font_size=24
	etiqueta.pixel_size=0.005
	etiqueta.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta.modulate=color
	etiqueta.position=pos
	dibujo.add_child(etiqueta)

func _caja(pos: Vector3, tam: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size=tam
	mi.mesh=caja
	var mat := StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=0.65
	if color.a<1: mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override=mat
	dibujo.add_child(mi)
	mi.position=pos
	return mi
