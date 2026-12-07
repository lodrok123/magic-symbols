extends "res://herramientas/prueba_elemental_jefe.gd"
## 6/12: los sonidos de la revisión SFX (audio/integracion_revision_sfx_2026-12-06.json) están en su catálogo, sus archivos cargan
## (el de Sonniss y su respaldo), suenan, y el nivel va dentro del archivo (db 0, salvo la vagoneta). Más: el llenado en bucle
## (una sola voz, se apaga solo), el aire de cueva espaciado y la fanfarria única de nivel completado. Sin ventana.

const LISTA: String = "res://audio/integracion_revision_sfx_2026-12-06.json"
## Los que no van a db 0: la vagoneta, y los avisos y la guardia que Pablo pidió subir el 7/12 al escucharlos en las láminas.
const DB_SUBIDOS: Dictionary = {"vagoneta_chirrido": 6.0, "aviso_arma": 6.5, "aviso_arco": 6.5, "aviso_naturaleza": 7.0,
	"esquiva_perfecta": 6.5, "guardia_sube": 15.5, "guardia_baja": 22.0, "guardia_perfecta": 10.5, "guardia_rota": 14.5}


func _carga(archivo: String) -> bool:
	var s: AudioStream = load(Sfx.CARPETA + archivo) as AudioStream
	return s != null and s.get_length() > 0.05


func _initialize() -> void:
	ProjectSettings.set_setting(VfxToyJuego.AJUSTE, false)
	await process_frame
	_montar()
	Sfx.REGISTRAR = true
	var lista: Array = JSON.parse_string(FileAccess.get_file_as_string(LISTA))
	_ok("la lista de eventos se lee (%d)" % lista.size(), lista.size() >= 60)
	var nodo := Node3D.new()
	_m.add_child(nodo)
	for x in lista:
		var clave: String = String(x["clave"])
		var cat: String = String(x["catalogo"])
		var arch: String = String(x["archivo"])
		_ok("%s: el archivo carga" % clave, _carga(arch), arch)
		if x.has("respaldo"):
			_ok("%s: el respaldo sin Sonniss carga" % clave, _carga(String(x["respaldo"])))
		if cat == "A":
			var e: Dictionary = Sfx3D.AMBIENTES.get(clave, {})
			_ok("%s: está en Sfx3D.AMBIENTES" % clave, String(e.get("f", "")) == arch)
			var p: AudioStreamPlayer3D = Sfx3D.ambiente(nodo, clave)
			_ok("%s: el bucle arranca" % clave, p != null)
			Sfx3D.parar(p)
			continue
		var cfg: Dictionary = (Sfx.CATALOGO if cat == "S" else Sfx3D.CATALOGO).get(clave, {})
		var archivos: Array = cfg.get("f_sn", []) + cfg.get("f", [])
		_ok("%s: está en su catálogo con su archivo" % clave, archivos.has(arch), str(archivos))
		var db_esperado: float = float(DB_SUBIDOS.get(clave, 0.0))
		_ok("%s: el nivel va en el archivo (db %.0f)" % [clave, db_esperado], is_equal_approx(float(cfg.get("db", -99.0)), db_esperado))
		Sfx.vaciar_registro()
		Sfx._ultima.clear()
		Sfx3D._ultima.clear()
		if cat == "S":
			Sfx.play(nodo, clave)
		else:
			Sfx3D.play(nodo, clave)
		_ok("%s: suena" % clave, Sfx.veces(clave) == 1)
	# Llenado: un bucle por recipiente, aunque se pida cada 0,3 s, y se apaga solo al dejar de pedirlo.
	var pozo := Node3D.new()
	_m.add_child(pozo)
	for i in 4:
		Sfx.llenado(pozo, 0.2 * i)
		await create_timer(0.3).timeout
	_ok("llenado: una sola voz mientras sube el agua", Sfx._llenando.size() == 1)
	var voz: Node = Sfx._llenando.values()[0] if Sfx._llenando.size() > 0 else null
	_ok("llenado: el tono no sube con el nivel", voz != null and is_equal_approx(float(voz.get("pitch_scale")), 1.0))
	await create_timer(Sfx.LLENADO_SIGUE + 0.8).timeout
	_ok("llenado: se apaga al dejar de subir", Sfx._llenando.is_empty() and not is_instance_valid(voz))
	# Cueva: el aire elegido suena de vez en cuando; en el bosque, no.
	var amb := AmbienteZona.new()
	_m.add_child(amb)
	AmbienteZona.pedir_tipo(_m, "cueva")
	amb._m = _m
	for i in 200:
		amb.paso(0.1)
	_ok("cueva: el aire espaciado suena de vez en cuando (20 s)", amb.cueva_disparados >= 1 and amb.cueva_disparados <= 4, "veces %d" % amb.cueva_disparados)
	AmbienteZona.pedir_tipo(_m, "bosque")
	var antes: int = amb.cueva_disparados
	for i in 200:
		amb.paso(0.1)
	_ok("bosque: el aire de cueva no suena", amb.cueva_disparados == antes)
	# Nivel completado: un solo sonido propio, sin la fanfarria ni el acierto de antes.
	var fila: Dictionary = Logros3D.TABLA["nivel_completado"]
	_ok("nivel completado: suena su montaje propio y nada más", String(fila["sfx"]) == "nivel_completado" and String(fila["sfx2"]) == "")
	AmbienteZona.pedir_tipo(_m, "")
	for n in [_l, _jug, _m]:
		if is_instance_valid(n):
			n.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
