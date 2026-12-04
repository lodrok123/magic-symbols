extends SceneTree
const PiezaMaterial = preload("res://objetos/material_puzle_3d.gd")
const Registro = preload("res://mundo/materiales_nivel.gd")
class MundoFalso extends Node3D:
	const S: float = 2.3
	const ALTO: float = 1.035
	const ALTO_AGUA: float = 0.621
	var _lado: int = 8
	var _mapa := PackedStringArray(["########","#......#","#......#","#......#","#......#","#......#","#......#","########"])
	var _bloqueadas: Dictionary = {}
	var _helada: Dictionary = {}
	var _props: Node3D
	func _letra(c: Vector2i) -> String: return _mapa[c.y][c.x]
class LanzadorFalso extends Node:
	var jugador: Node3D
var fallos: int = 0
var comprobaciones: int = 0
func _initialize() -> void: call_deferred("ejecutar")
func verificar(si: bool, texto: String) -> void:
	comprobaciones+=1
	if not si: fallos+=1; print("FALLO: ",texto)
func runa(id: String) -> RuneData: return load("res://nucleo/"+id+"_rune.tres")
func ejecutar() -> void:
	Partida.mundo={}
	var mapa: String = FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/MuestraMateriales.txt")
	var parseado: Dictionary = Puzle3D.parsear(mapa)
	verificar(parseado.avisos.is_empty(),"mapa real reconocido por catálogo y reglas: "+str(parseado.avisos))
	verificar(Niveles.existe("MuestraMateriales"),"nivel registrado para viajes y continuar")
	var mundo := MundoFalso.new()
	mundo._props=Node3D.new()
	mundo.add_child(mundo._props)
	root.add_child(mundo)
	Lanzador3D.configurar(mundo)
	var puzles := Puzle3D.new()
	mundo.add_child(puzles)
	puzles.iniciar(mundo,"MaterialesPrueba","; pieza baba baba 2 3\n; pieza con condensador 4 3 agua=6 capacidad=4\n; pieza dec liquidos 6 3 agua=1 aceite=1 salmuera=1")
	verificar(puzles.avisos.is_empty() and puzles.piezas().size()==3,"catálogo crea las tres piezas en el contenedor normal")
	var baba: Node = puzles.nodo("baba")
	baba.ocupacion=func() -> bool: return true
	baba.on_spell_hit(runa("fire"))
	verificar(not baba.esta_seca,"ocupación real bloquea la solidificación")
	baba.ocupacion=Callable()
	var falso := LanzadorFalso.new()
	falso.jugador=Node3D.new()
	root.add_child(falso.jugador)
	falso.jugador.global_position=baba.global_position
	root.add_child(falso)
	falso.add_to_group("spellcaster")
	baba.on_spell_hit(runa("fire"))
	verificar(not baba.esta_seca,"jugadora Node3D dentro del hueco no queda atrapada")
	falso.jugador.free()
	falso.free()
	baba.ocupacion=func() -> bool: return false
	baba.on_spell_hit(runa("fire"))
	await process_frame
	verificar(baba.esta_seca and not baba.solido.disabled,"calor forma tapón con colisión")
	verificar(Terreno3D.bloqueada(Vector2i(2,3)),"tapón informa al terreno y navegación")
	baba.on_spell_hit(runa("earth"))
	await process_frame
	verificar(baba.esta_rota and baba.solido.disabled and not Terreno3D.bloqueada(Vector2i(2,3)),"tierra rompe y libera la casilla")
	verificar(is_equal_approx(baba.inventario.total(),4),"baba conserva sólido, escombro y vapor")
	var con: Node = puzles.nodo("con")
	for i in range(3): con.on_spell_hit(runa("fire"))
	for i in range(3): con.on_spell_hit(runa("ice"))
	verificar(con.esta_lleno and con.inventario.condensada==4 and con.inventario.vapor==2,"receptor conserva sobrante al llenarse")
	var dec: Node = puzles.nodo("dec")
	dec.on_spell_hit(runa("wind"))
	verificar(dec.esta_separado and dec.recogidos.cantidades.get("aceite")==1.0,"viento recoge la capa superior")
	verificar(is_equal_approx(dec.liquidos.total()+dec.recogidos.total(),3),"extracción no elimina el material")
	var estado: Dictionary = Registro.guardar("MaterialesPrueba")
	verificar(estado.size()==3 and estado.dec.recogidos.aceite==1.0,"snapshot guarda inventarios y recipientes separados")
	dec.on_spell_hit(runa("wind"))
	Registro.restaurar("MaterialesPrueba",estado)
	verificar(dec.recogidos.total()==1 and dec.liquidos.total()==2,"restauración atómica de ambas partes")
	var antes: Dictionary = dec.a_dic()
	var corrupto: Dictionary = antes.duplicate(true)
	corrupto.liquidos={"agua":-2}
	verificar(not dec.desde_dic(corrupto) and dec.a_dic()==antes,"estado inválido no aplica una restauración parcial")
	var carpeta: String = Partida.carpeta
	Partida.carpeta="user://prueba_materiales_nivel/"
	verificar(Partida.guardar(77,{"mapa_actual":"MuestraMateriales","mundo":{"MaterialesPrueba":{"materiales":estado}}}),"serialización mediante Partida real")
	var leido: Dictionary = Partida.cargar(77)
	verificar(leido.mundo.MaterialesPrueba.materiales.dec.recogidos.aceite==1.0,"archivo conserva la identidad del aceite")
	Partida.carpeta=carpeta
	mundo.free()
	var mundo_nuevo := MundoFalso.new()
	mundo_nuevo._props=Node3D.new()
	mundo_nuevo.add_child(mundo_nuevo._props)
	root.add_child(mundo_nuevo)
	Lanzador3D.configurar(mundo_nuevo)
	var otra := PiezaMaterial.new()
	otra.preparar(Vector2i(2,3),"MaterialesPrueba","baba","baba",{})
	root.add_child(otra)
	verificar(otra.esta_rota,"pieza recreada recuerda el estado del nivel")
	otra.free()
	var distinto := PiezaMaterial.new()
	distinto.preparar(Vector2i(2,3),"OtroNivel","baba","baba",{})
	root.add_child(distinto)
	verificar(not distinto.esta_rota and distinto.inventario.baba==4,"mismo id en otro nivel conserva su propio inventario")
	distinto.free()
	mundo_nuevo.free()
	await process_frame
	print("Materiales de nivel: ",comprobaciones," comprobaciones. TOTAL DE FALLOS: ",fallos)
	quit(1 if fallos>0 else 0)
