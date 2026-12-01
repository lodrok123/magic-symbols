extends "res://herramientas/escenario_base.gd"
## 1/12 (Pablo): fotos de la PRESENTACIÓN del elemental jefe (escenas/PruebaPtJefeElemental.tscn, secuencia=si) con la cámara del juego: camino despejado, enredaderas cerrando, jefe saliendo,
## primer plano con rótulo y encuadre de combate. Guarda PNG en docs/capturas/jefe_elemental/ (o la carpeta que se pida).
## NECESITA VENTANA:
##   godot --path . --resolution 1280x720 --script res://herramientas/captura_secuencia_jefe_elemental.gd -- [aparicion=suelo|muerte] [carpeta]
## `aparicion` elige la forma de salir (la pieza dice `aparicion=suelo` por defecto): «suelo» sube desde debajo del suelo; «muerte» reproduce el clip death al revés. Los archivos llevan el modo
## en el nombre (seq_suelo_01_camino.png…, seq_muerte_01_camino.png…) para poder comparar las dos.

var _dir: String = "res://docs/capturas/jefe_elemental"
var _modo: String = "suelo"
var _sufijo: String = ""


func _foto(archivo: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join("seq_%s_%s%s.png" % [_modo, archivo, _sufijo]))
	print("foto seq_%s_%s%s  %s" % [_modo, archivo, _sufijo, str(img.get_size())])


## Avanza fotogramas hasta que la secuencia está en `fase` (tope en s de reloj) y `extra` s más.
func _hasta(seq: SecuenciaJefe, fase: SecuenciaJefe.Fase, extra: float = 0.0) -> void:
	var tope: float = reloj.t + 15.0
	while seq.fase != fase and reloj.t < tope:
		await process_frame
	if extra > 0.0:
		await avanzar_s(extra)


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if String(a).begins_with("aparicion="):
			_modo = String(a).substr(10)
		elif String(a).begins_with("verja="):
			SecuenciaJefe.VERJA_MODELO = String(a).substr(6)         # raices | enredadera | pieza (ver SecuenciaJefe.VERJA_MODELO)
		elif String(a).begins_with("pareja="):
			ElementalJefe.SENTADO_PAREJA = int(String(a).substr(7))   # sentado: 0 = suelo (elegida), 1 = cuclillas sobre roca
		elif String(a).begins_with("sufijo="):
			_sufijo = String(a).substr(7)                            # se añade al nombre de cada foto (p. ej. «_alt»)
		elif String(a) != "":
			_dir = String(a)
	if _modo != "muerte" and _modo != "dormido" and _modo != "sentado":
		_modo = "suelo"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir) if _dir.begins_with("res://") else _dir)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaPtJefeElemental.tscn", true)
	if maqueta == null:
		return
	var jefe: Combate3D = null
	for n in get_nodes_in_group("combate3d"):
		if (n as Combate3D).elemental and (n as Combate3D)._jefe_elem != null:
			jefe = n as Combate3D
	if jefe == null or jefe._jefe_elem.secuencia == null:
		_ok("el escenario tiene al jefe con secuencia", false)
		return
	var seq: SecuenciaJefe = jefe._jefe_elem.secuencia
	var celda_camino: Vector2i = Vector2i(11, 15)
	var celda_disparo: Vector2i = Vector2i(11, 13)
	if _modo == "dormido" or _modo == "sentado":
		jefe._jefe_elem.reconfigurar(_modo)          # (el mapa trae uno de los dos: se reconfigura en el pedido, en la misma casilla)
		await avanzar(3)
		celda_camino = Vector2i(11, 9)              # a la vista del jefe dormido junto a la salida, sin disparar (fila > 8)
		celda_disparo = Vector2i(12, 8)
	else:
		# El mapa trae el modo `dormido`: para las otras formas se coloca al jefe en (11,8) con la fila 13 y se reconfigura.
		jefe.position = Terreno3D.centro_de(Vector2i(11, 8), Terreno3D.y_pies(Vector2i(11, 8)))
		seq.fila_disparo = 13
		seq.radio_disparo = 0.0
		jefe._jefe_elem.reconfigurar(_modo)
		await avanzar(3)
	(jugador as Jugador3D).vida = 1.0e9
	# 1 · camino despejado: entrando, a mitad del pasillo hacia la arena
	colocar_jugador(celda_camino)
	await avanzar_s(1.2)
	await _foto("01_camino")
	if _modo == "dormido" or _modo == "sentado":
		# Vista amplia (cámara guionizada solo para la foto): el jefe dormido junto a la salida y el camino de ella.
		maqueta.call("camara_guion", (jefe.position + jugador.position) * 0.5, 11.0, 20.0)
		await avanzar_s(1.0)
		await _foto("01a_vista_amplia")
		# Primer plano del jefe dormido (cámara guionizada solo para la foto) para ver si se lee como dormido.
		maqueta.call("camara_guion", jefe.position + Vector3(0.0, 0.8, 0.0), 5.0, 20.0)
		await avanzar_s(1.0)
		await _foto("01b_dormido_cerca")
		maqueta.call("camara_guion_soltar")
		await avanzar_s(1.2)
	# 2 · enredaderas cerrando (crujido, a mitad del brote)
	colocar_jugador(celda_disparo)
	await _hasta(seq, SecuenciaJefe.Fase.CIERRE, 0.25)
	await _foto("02a_cierre_inicio")
	await avanzar_s(0.45)
	await _foto("02b_cierre_mitad")
	await avanzar_s(0.75)
	await _foto("02c_cierre_cerrado")
	# 3 · el jefe saliendo (a mitad de la aparición)
	await _hasta(seq, SecuenciaJefe.Fase.APARICION)
	var d_ap: float = seq.duracion_aparicion
	await avanzar_s(d_ap / 3.0)
	await _foto("03a_levantando_un_tercio")
	await avanzar_s(d_ap / 6.0)
	await _foto("03_sale")
	await avanzar_s(d_ap / 6.0)
	await _foto("03b_levantando_dos_tercios")
	await avanzar_s(d_ap / 3.0 - 0.1)
	await _foto("03c_levantado")
	# 4 · primer plano con el rótulo (el rótulo ya entero)
	await _hasta(seq, SecuenciaJefe.Fase.ROTULO, SecuenciaJefe.ROTULO_ENTRA + 0.45)
	await _foto("04_primer_plano_rotulo")
	# 5 · encuadre de combate (control libre, barra, los dos en pantalla)
	await _hasta(seq, SecuenciaJefe.Fase.LISTA, 1.2)
	await _foto("05_combate")
	print("Fotos guardadas en ", ProjectSettings.globalize_path(_dir) if _dir.begins_with("res://") else _dir)
	# Al cerrar, Godot imprime avisos de «leaked at exit»: inofensivos; las fotos ya están guardadas.
