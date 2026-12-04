extends SceneTree
const Escena = preload("res://escenas/ControlMaterialesProyecto.tscn")
var fallos: int = 0
var comprobaciones: int = 0
var auditoria: Array[Dictionary] = []
func _initialize() -> void: call_deferred("ejecutar")
func verificar(condicion: bool, texto: String) -> void:
	comprobaciones+=1
	if not condicion: fallos+=1;print("FALLO: ",texto)
func ejecutar() -> void:
	var partida: Dictionary = Partida.mundo.duplicate(true)
	var banco: Node3D = Escena.instantiate()
	root.add_child(banco)
	for i in range(banco.CASOS.size()):
		banco.carga=1
		banco.mostrar(i)
		var estado: Dictionary = banco.inventario()
		var geometria: String = banco.huella_geometria()
		var camara: Transform3D = banco.camara.transform
		banco.aplicar(1)
		verificar(banco.inventario()==estado and banco.huella_geometria()==geometria and banco.camara.transform==camara,"A/B conserva escena de "+banco.CASOS[i])
		banco.aplicar(0)
		verificar(banco.inventario()==estado,"retorno A conserva "+banco.CASOS[i])
		var recursos: Dictionary = banco.recursos_usados()
		verificar(not recursos.recursos_externos_norn,"materiales sin texturas del paquete externo: "+banco.CASOS[i])
		auditoria.append({"caso":banco.CASOS[i],"recursos":recursos})
		var total: int = banco.mallas.size()
		banco.carga=9
		banco.mostrar(i)
		verificar(banco.mallas.size()==total*9,"carga visual x9 sin cambiar cantidades: "+banco.CASOS[i])
		verificar(banco.inventario()==estado,"copiar el dibujo no multiplica materia: "+banco.CASOS[i])
	verificar(Partida.mundo==partida,"banco no escribe el registro de campaña")
	var valores: Array[float] = [8,1,2,4]
	verificar(banco.percentil(valores,.5)==2 and banco.percentil(valores,.95)==8,"percentiles por rango sin confundir mediana con media")
	banco.free()
	var carpeta: String = "res://output/control_materiales_proyecto_2026-12-02"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(carpeta))
	var archivo := FileAccess.open(carpeta+"/auditoria_recursos.json",FileAccess.WRITE)
	archivo.store_string(JSON.stringify(auditoria,"\t"))
	await process_frame
	print("Control recursos del juego: ",comprobaciones," comprobaciones. TOTAL DE FALLOS: ",fallos)
	quit(1 if fallos else 0)
