extends SceneTree
## Contrato de selección: las aprobaciones sobreviven a los selectores antiguos.
var fallos: int = 0
var comprobaciones: int = 0

func ok(b: bool, texto: String) -> void:
	comprobaciones += 1
	if not b:
		fallos += 1
		print("FALLO ", texto)

func _initialize() -> void:
	call_deferred("probar")

func probar() -> void:
	var filas: Array = JSON.parse_string(FileAccess.get_file_as_string("res://output/auditoria_sfx_integracion_2026-11-30/aprobados.json"))
	var originales: Array = [Sfx.GRABADOS, Sfx.SONNISS, Sfx.PACK_MAGIA]
	for mascara in range(8):
		Sfx.GRABADOS = bool(mascara & 1)
		Sfx.SONNISS = bool(mascara & 2)
		Sfx.PACK_MAGIA = bool(mascara & 4)
		for fila in filas:
			var cat: Dictionary = Sfx.CATALOGO if fila.catalogo == "Sfx" else Sfx3D.CATALOGO if fila.catalogo == "Sfx3D" else Sfx3D.AMBIENTES
			var cfg: Dictionary = cat[fila.nombre]
			var archivos: Array = [cfg.f] if fila.catalogo == "Ambiente3D" else Sfx.archivos_de(cfg)
			ok(archivos == fila.archivos, "%s %s: selector %d" % [fila.catalogo, fila.nombre, mascara])
			for archivo in archivos:
				ok(load(Sfx.CARPETA + String(archivo)) is AudioStream, "recurso " + String(archivo))
	var respaldo := {"validado": true, "f_sn": ["ausente_para_prueba.wav"], "f": ["ui_rechazo_sutil.wav"]}
	ok(Sfx.archivos_de(respaldo) == respaldo.f, "respaldo si no está instalada una fuente licenciada")
	Sfx.GRABADOS = originales[0]
	Sfx.SONNISS = originales[1]
	Sfx.PACK_MAGIA = originales[2]
	for nombre in {"fuego_impacto": -15.0, "salto": -20.0, "aterrizar": -16.0, "chapoteo": -16.0, "flecha_clava": -10.0}:
		var esperado: float = {"fuego_impacto": -15.0, "salto": -20.0, "aterrizar": -16.0, "chapoteo": -16.0, "flecha_clava": -10.0}[nombre]
		ok(is_equal_approx(Sfx.db_de(nombre), esperado), "nivel aprobado " + nombre)
	ok(is_equal_approx(float(Sfx3D.CATALOGO.veneno_bola.db), -13.0), "nivel aprobado de lanzamiento de veneno")
	Sfx.REGISTRAR = true
	Sfx._ultima.clear()
	Sfx.play_ui("ui_tick", -1.0)
	ok(float(Sfx.ULTIMOS.back().db) <= Sfx.db_de("ui_tick"), "una llamada antigua no amplifica el clic aprobado")
	var a := Node3D.new()
	var b := Node3D.new()
	root.add_child(a)
	root.add_child(b)
	var tanda15: Dictionary = {"paso_golem": [-4.0, 0.6], "golem_rugido": [-8.0, 0.8], "loberno_ladrido": [-6.0, 1.0], "loberno_muere": [-5.0, 1.0], "limo_divide": [-9.0, 1.0], "raices_brotan": [-8.0, 1.0]}
	for nombre in tanda15:
		Sfx3D._ultima.clear()
		Sfx3D.play(a, nombre)
		var p: AudioStreamPlayer3D = root.get_children().back() as AudioStreamPlayer3D
		var cfg: Dictionary = Sfx3D.CATALOGO[nombre]
		ok(p != null and p.stream.resource_path.get_file() == Sfx.archivos_de(cfg)[0], "reproducción de variante aprobada " + nombre)
		ok(p != null and is_equal_approx(p.volume_db, float(tanda15[nombre][0])), "volumen de la escucha " + nombre)
		ok(is_equal_approx(float(cfg.get("base", 1.0)), float(tanda15[nombre][1])), "tono base de la escucha " + nombre)
	Sfx.vaciar_registro()
	Sfx._ultima.clear()
	Sfx.play(a, "agua_impacto")
	Sfx.play(b, "agua_impacto")
	Sfx.play(a, "agua_impacto")
	ok(Sfx.veces("agua_impacto") == 2, "emisores simultáneos independientes; duplicados del mismo emisor filtrados")
	a.queue_free()
	b.queue_free()
	print("ENTRADAS: %d COMPROBACIONES: %d FALLOS: %d" % [filas.size(), comprobaciones, fallos])
	quit(1 if fallos else 0)
