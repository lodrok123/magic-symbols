extends SceneTree
## Comprueba las variantes que se pueden colocar desde la biblioteca de mapas.
## godot --headless --path . --script res://herramientas/prueba_lesmas_generador.gd
const Gen = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const UI = preload("res://herramientas/generador_mapas/generador_mapas_ui.gd")
const Biblioteca = preload("res://herramientas/generador_mapas/biblioteca.gd")
var fallos := 0

func comprobar(ok:bool, caso:String) -> void:
	print(("OK " if ok else "FALLO ")+caso)
	if not ok: fallos+=1

func _initialize() -> void:
	await process_frame
	var ui := UI.new()
	var mundo := Node3D.new()
	root.add_child(mundo)
	var variantes := PackedStringArray([""])
	variantes.append_array(Limo3D.ELEMENTOS)
	for e in variantes:
		var id := "limo" if e=="" else "limo_"+e
		var extra := "" if e=="" else " elemento="+e
		var ficha: Dictionary = Gen.ENEMIGOS.get(id,{})
		comprobar(Gen.ORDEN_ENEMIGOS.count(id)==1 and ficha.get("pieza")=="limo" and ficha.get("extra","")==extra and Biblioteca.FAMILIA_ENEMIGO.get(id)=="limos",id+" catálogo")
		var mapa: Dictionary = Gen.new().generar({"semilla":73},{},{},{},{},[{"que":"enemigo","tipo":id,"c":Vector2i(12,12)}])
		var linea := ""
		for dato in mapa.lineas:
			if String(dato).begins_with("; pieza enemigo_m1 limo "): linea=String(dato)
		comprobar(linea!="" and (linea.ends_with(extra) if e!="" else not linea.contains("elemento=")),id+" mapa "+linea)
		var tipo := linea.get_slice("elemento=",1) if linea.contains("elemento=") else ""
		ui._lineas_id["x"]={"pieza":"limo","claves":{"elemento":tipo}}
		comprobar(ui.clave_icono({"tipo":"limo","id":"x"})==id,id+" icono")
		var audio := e if e!="" else "neutra"
		for fase in ["salto","caida","carga","golpe"]:
			var clave: String = "lesma_"+audio+"_"+fase
			comprobar(Sfx3D.CATALOGO.has(clave) and ResourceLoader.exists("res://audio/lesmas/"+audio+"_"+fase+".res"), clave)
		if e in ["fuego","agua","tierra"]:
			var anillo: GDScript = Limo3D.ANILLOS.get(e)
			comprobar(anillo!=null and anillo.resource_path.ends_with("/anillo_"+e+"_lesma.gd"),id+" impacto")
		else:
			comprobar(LimoVisual3D.PATRONES.has(e) and (e=="" or LimoVisual3D.PATRONES[e]!=0),id+" patrón")
		for tam in [-1,0,1]:
			if e=="" and tam==1: continue
			var l := Limo3D.crear(mundo,Vector3.ZERO,tipo,tam==1,tam==-1)
			l.quieto=true
			var r := l.receta()
			var b := Combate3D.recrear(r,mundo,null,null) as Limo3D
			comprobar(b!=null and b.elemento==e and b.grande==l.grande and b.pequeno==l.pequeno and b.cuerpo.tamano==l.cuerpo.tamano,id+" reintento "+str(tam))
			for criatura in [l,b]:
				if criatura==null: continue
				var v: LimoVisual3D = criatura.cuerpo
				comprobar(v.elemento==e and v._forma==v._forma_obj and v.carga_actual()==(0.0 if e=="" else 1.0) and v.vfx_activo()==(e!="") and v._material_ojo.get_shader_parameter("borde").is_equal_approx(LimoVisual3D.BORDES_OJO[e]),id+" aspecto inicial "+str(tam)+(" al crear" if criatura==l else " al reintentar"))
				criatura.retirar()
		await process_frame
	ui.free()
	mundo.queue_free()
	await process_frame
	print("FALLOS: ",fallos)
	quit(1 if fallos else 0)

