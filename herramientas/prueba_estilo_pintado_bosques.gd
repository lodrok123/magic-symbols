extends "res://herramientas/escenario_base.gd"
## Estilo pintado de serie en los bosques (17/12). Por nivel: que se monta el nodo «Pintura» y queda en P5 + filtro, sin cartel ni teclas;
## foto Original/Pintado en el MISMO arranque y tiempo de GPU de cada uno (mediana de 90 fotogramas, sin --headless).
## Uso: ... --script res://herramientas/prueba_estilo_pintado_bosques.gd [-- Escena1 Escena2 ...]
## Salida: output/estilo_pintado_bosques/<escena>_{original,pintado}.png y resumen.json
## 27/12/2026: sin ventana no hay imagen ni GPU: se saltan capturas y medidas (con AVISO) y se comprueban igual todas las escenas.

const DIR := "res://output/estilo_pintado_bosques/"
const ESCENAS := ["PruebaBosque01", "PruebaBosque02", "PruebaBosqueGen01", "PruebaBosqueProto01", "PruebaBosqueCabana",
	"PruebaBosqueLugares01", "PruebaPtFuegoBosque", "PruebaPtJefeBosque"]

func _gpu(n: int) -> float:
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var t := []
	for i in n:
		await avanzar(1)
		t.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	t.sort()
	return t[t.size() / 2]

func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	var lista: Array = Array(OS.get_cmdline_user_args()) if not OS.get_cmdline_user_args().is_empty() else ESCENAS
	var resumen := {}
	for esc in lista:
		Flags.nuevo()
		Estado.nuevo()
		await cargar("res://escenas/%s.tscn" % esc, true)
		var p = maqueta.get_node_or_null("Pintura")
		_ok("%s: monta Pintura" % esc, p != null)
		if p == null:
			continue
		for i in 600:
			if p.listo:
				break
			await avanzar(1)
		_ok("%s: pintura lista" % esc, p.listo)
		if not p.listo:
			continue
		_ok("%s: P5 + filtro, sin cartel ni teclas" % esc, p.modo == 6 and not p.cartel.visible and not p.comparar)
		if DisplayServer.get_name() == "headless":
			_aviso("%s: sin ventana, sin capturas ni medidas de GPU" % esc)
		else:
			await avanzar(60)
			var r := {}
			for m in [[6, "pintado"], [0, "original"], [6, "pintado2"]]:
				p.poner(m[0])
				await avanzar(20)
				r[m[1]] = snappedf(await _gpu(90), 0.01)
				if m[1] != "pintado2":
					root.get_texture().get_image().save_png(DIR + "%s_%s.png" % [esc, m[1]])
			print("GPU %s original %.2f pintado %.2f / %.2f ms" % [esc, r["original"], r["pintado"], r["pintado2"]])
			resumen[esc] = r
		maqueta.queue_free()
		await avanzar(5)
	if resumen.is_empty():      # sin ventana no se pisa el resumen de una pasada con medidas
		return
	var f := FileAccess.open(DIR + "resumen.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(resumen, "  "))
