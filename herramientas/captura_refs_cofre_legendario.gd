extends "res://herramientas/escenario_base.gd"
## REFERENCIAS PARA EL VÍDEO DE APERTURA DEL COFRE LEGENDARIO (6/12). NECESITA VENTANA (no --headless); una sola ejecución saca las cinco capturas:
##   E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols --resolution 1920x1080 --script res://herramientas/captura_refs_cofre_legendario.gd -- [carpeta]
## Carpeta por defecto: E:/magic-symbols/output/cofre_legendario_b2 (ruta absoluta; no toca las `ref_0N_*.png` que ya hay).
## Qué saca (todo del juego real: PruebaCueva, sala C6 con el cofre legendario `tesoro`; la jugadora es la de la partida):
##   cap_fondo_cueva.png           la sala sin jugadora, sin HUD y sin cofre (el cofre se esconde con visible = false).
##   cap_fondo_cueva_con_cofre.png la misma con el cofre legendario cerrado (desellado, sin columna de luz).
##   cap_mid_tres_cuartos.png      la jugadora sola, cuerpo entero, a 3/4, sobre fondo gris liso. Se la sube al cielo del mapa y se mira con una cámara
##                                 propia cuyo Environment es el del juego (misma luz y ambiente) con el fondo de color liso.
##   cap_cofre_cerrado.png / cap_cofre_abierto.png   `arte/piezas/cofre_legendario.tscn` igual (Cofre3D.abrir_ya para el abierto).
##   cap_runa_pulso.png            el glifo «pulso» que ve el jugador = id `raido` (ᚱ, Sigils.NOMBRE_VISIBLE), PNG `art/ui/glyphs/raido.png` (96 px) dibujado
##                                 por un TextureRect en un SubViewport transparente a 768x768 (el juego lo escala igual, con filtro lineal).
##   cap_hud.png                   la cueva con la jugadora al lado del cofre y el HUD real a la vista.

const RUTA: String = "res://escenas/PruebaCueva.tscn"
const CARPETA: String = "E:/magic-symbols/output/cofre_legendario_b2"
const ALTURA_CIELO: float = 120.0           ## a esta altura sobre el mapa no hay nada: ahí se fotografían la jugadora y el cofre
const GRIS: Color = Color(0.42, 0.43, 0.46)

var _dir: String = CARPETA
var _z: Puzle3D = null
var _cam: Camera3D = null
var _tesoro: Puzle3D.CofrePuzle = null


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0] != "":
		_dir = a[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA, true)
	if maqueta == null or jugador == null:
		return
	for n in get_nodes_in_group("combate3d"):
		(n as Combate3D).quieto = true
	await avanzar(30)
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	_cam = maqueta.get("_camara") as Camera3D
	_tesoro = _z.nodo("tesoro") as Puzle3D.CofrePuzle
	var receptor: ReceptorPulso3D = _z.nodo("ante_cofre") as ReceptorPulso3D
	_ok("0 están el cofre `tesoro` y el receptor", _tesoro != null and receptor != null)
	if _tesoro == null:
		return
	if receptor != null:
		receptor.activar()                      # desellado: sin la columna de luz del cofre sellado
	var c: Vector2i = _tesoro.celda
	print("cofre en ", c, " ; tam_camara ", maqueta.get("_tam_camara"), " ; ventana ", root.get_viewport().get_visible_rect().size)

	# 5 (primero, con la jugadora y el HUD): cap_hud
	colocar_jugador(c + Vector2i(-1, 1))
	for i in 3:                                  # las tres casillas de página con un elemento cada una (si no, el HUD las enseña vacías)
		lanzador.select_page(i)
		lanzador.clear_sequence()
		lanzador.place_element(["fuego", "agua", "rayo"][i])
	lanzador.select_page(0)
	await avanzar_s(2.5)
	if OS.get_cmdline_user_args().has("frente") or OS.get_cmdline_user_args().has("claves") or OS.get_cmdline_user_args().has("juego") or OS.get_cmdline_user_args().has("juego2"):
		_ocultar_ui(root, false)                 # modos de claves: no se vuelve a sacar cap_hud
	elif OS.get_cmdline_user_args().has("secuencia") or OS.get_cmdline_user_args().has("brillo"):
		pass                                     # la secuencia entera se saca CON el HUD del juego
	else:
		await _foto("cap_hud")

	if OS.get_cmdline_user_args().has("brillo"):
		await _brillo_fotos(c)
		return
	if OS.get_cmdline_user_args().has("secuencia"):
		await _secuencia(c)
		return
	if OS.get_cmdline_user_args().has("juego") or OS.get_cmdline_user_args().has("juego2"):
		await _juego(c, OS.get_cmdline_user_args().has("juego2"))
		return
	if OS.get_cmdline_user_args().has("frente"):
		await _frente(c)
		return
	if OS.get_cmdline_user_args().has("claves"):
		await _claves(c)
		return

	# 1 · fondo de la cueva sin jugadora, sin HUD
	_ocultar_ui(root, false)
	colocar_jugador(c)
	_visible_jugadora(false)
	await avanzar_s(2.0)
	_visible_jugadora(false)
	await _foto("cap_fondo_cueva_con_cofre")
	_esconder_cofre(true)
	await avanzar_s(0.5)
	_visible_jugadora(false)
	await _foto("cap_fondo_cueva")
	_esconder_cofre(false)

	# 2 · jugadora sola
	await _estudio_jugadora()
	# 3 · cofre cerrado y abierto
	await _estudio_cofre()
	# 4 · runa
	await _runa()


# ---------------------------------------------------------------------------------------------------------------------

#  Fotogramas clave de la apertura (clave_A1..A4): misma cámara fija en las cuatro. Se lanza con el argumento `claves` tras `--`
#  (solo hace esto; sin él saca las capturas de referencia). Imprime los píxeles (1920x1080) del centro y de la boca del cofre.

func _luces_cofre(n: Node, acum: Array) -> void:
	if n is Light3D or n is GPUParticles3D or n is CPUParticles3D:
		acum.append(n)
	for h in n.get_children():
		_luces_cofre(h, acum)


func _fx_cofre(encendido: bool) -> void:
	var lista: Array = []
	_luces_cofre(_tesoro, lista)
	if _tesoro.columna != null and is_instance_valid(_tesoro.columna):
		_tesoro.columna.visible = encendido
		_luces_cofre(_tesoro.columna, lista)
	for n in lista:
		(n as Node3D).visible = encendido


func _px(cam: Camera3D, p: Vector3) -> Vector2:
	var f: float = 1920.0 / root.get_viewport().get_visible_rect().size.x
	return cam.unproject_position(p) * f


func _claves(c: Vector2i) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("giro="):
			GIRO_PJ = deg_to_rad(float(a.substr(5)))
	_ocultar_ui(root, false)
	colocar_jugador(c)
	await avanzar_s(2.5)
	var tr0: Transform3D = _cam.global_transform
	var tam0: float = _cam.size
	maqueta.set_process(false)                     # la cámara deja de seguir a la jugadora
	jugador.set_process(false)
	jugador.set_physics_process(false)
	_cam.global_transform = tr0
	var cpos: Vector3 = _tesoro.global_position
	var der: Vector3 = _cam.global_transform.basis.x
	der.y = 0.0
	der = der.normalized()
	var hacia_cam: Vector3 = _cam.global_transform.basis.z
	hacia_cam.y = 0.0
	hacia_cam = hacia_cam.normalized()
	var lista: Array = []
	_luces_cofre(_tesoro, lista)
	print("cofre en ", cpos, " luces/particulas: ", lista.size(), " columna: ", _tesoro.columna)
	var ctrl: Cofre3D = Cofre3D.en(_tesoro.modelo if _tesoro.modelo != null else _tesoro)
	_ok("claves: Cofre3D del cofre del tesoro", ctrl != null)
	var pj: Node3D = jugador.get("pj") as Node3D
	_visible_jugadora(true)
	var plan: Array = [
		["clave_A1_inicio", 1.05, false, true], ["clave_A2_oscuro", 1.05, false, false],
		["clave_A3_abierto_luz", 2.3, true, true], ["clave_A4_abierto_apagado", 2.3, true, false]]
	for p in plan:
		var d: float = p[1]
		var pos: Vector3 = cpos - der * d + hacia_cam * 0.25
		jugador.position = pos
		pj.position = pos
		var mira: Vector3 = (cpos - pos).normalized() * 0.8 + hacia_cam * 0.55          # hacia el cofre y algo hacia la cámara: tres cuartos
		pj.rotation.y = atan2(mira.x, mira.z) + GIRO_PJ
		if p[2] and ctrl != null:
			ctrl.abrir_ya()
		_fx_cofre(p[3])
		_visible_jugadora(true)
		await avanzar_s(1.6)
		_fx_cofre(p[3])
		_visible_jugadora(true)
		_ok("claves: cámara fija en %s" % p[0], _cam.global_transform.is_equal_approx(tr0) and is_equal_approx(_cam.size, tam0))
		print("%s centro cofre px %s ; boca px %s ; Mid pies px %s" % [p[0], _px(_cam, cpos + Vector3(0, 0.45, 0)), _px(_cam, cpos + Vector3(0, 0.75, 0)), _px(_cam, pos)])
		await _foto(String(p[0]))


#  Modo `frente` (clave_F1..F4): Mid ENFRENTE del cofre (en pantalla, debajo de él), de espaldas a cámara, con la cámara de juego a tamaño reducido
#  (`tam=<n>`, por defecto TAM_FRENTE) y centrada para dejar aire por encima del cofre (columna de luz / runa). Receptor de la derecha oculto en las cuatro.
const TAM_FRENTE: float = 5.0
const CENTRO_COFRE_Y: float = 0.60              ## fracción de la altura de imagen donde queda el centro del cofre


func _caja_px(cam: Camera3D, n: Node) -> Rect2:
	var r := Rect2()
	var primero: bool = true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m as MeshInstance3D
		if not mi.visible or mi.mesh == null:
			continue
		var bb: AABB = mi.get_aabb()
		for i in 8:
			var q: Vector2 = _px(cam, mi.global_transform * bb.get_endpoint(i))
			if primero:
				r = Rect2(q, Vector2.ZERO)
				primero = false
			else:
				r = r.expand(q)
	return r


#  Modo `juego` (juego_<t>.png): lanza la CEREMONIA REAL (CofrePuzle.abrir → CeremoniaCofre3D) en la sala C6 con la cámara fija del modo `frente` (`tam=<n>`, 5,8) y saca un
#  fotograma en cada instante de ceremonia de TIEMPOS_JUEGO. Sin HUD. Receptor oculto como en `frente`.
const TIEMPOS_JUEGO: Array = [0.0, 0.20, 0.40, 0.70, 1.00, 1.18, 1.25, 1.45, 1.90]


func _juego(c: Vector2i, v2: bool = false) -> void:
	var tam: float = 5.8
	for a in OS.get_cmdline_user_args():
		if a.begins_with("tam="):
			tam = float(a.substr(4))
	_ocultar_ui(root, false)
	colocar_jugador(c + Vector2i(0, 2))
	await avanzar_s(2.5)
	maqueta.set_process(false)                     # la cámara deja de seguir a la jugadora
	var rec: Node3D = _z.nodo("ante_cofre") as Node3D
	if rec != null:
		rec.visible = false
	_cam.size = tam
	var cpos: Vector3 = _tesoro.global_position
	for i in 3:
		var p: Vector2 = _px(_cam, cpos + Vector3(0, 0.55, 0))
		var d := Vector2(960.0 - p.x, CENTRO_COFRE_Y * 1080.0 - p.y)
		_cam.global_position += _cam.global_transform.basis.y * (d.y * tam / 1080.0) - _cam.global_transform.basis.x * (d.x * tam / 1080.0)
	var tr0: Transform3D = _cam.global_transform
	Engine.time_scale = 0.05                      # cámara lenta: los fotogramas caen en el instante pedido (el delta de la ceremonia se escala)
	_ok("juego: se abre la ceremonia real", _tesoro.abrir())
	var seq: CeremoniaCofre3D = _tesoro.secuencia
	seq.set_process(false)                         # se avanza a mano a pasos de 0,02 s de ceremonia: los fotogramas caen en el instante pedido
	if v2:
		await _juego2(seq, cpos, tr0)
		Engine.time_scale = 1.0
		return
	var k: int = 0
	while k < TIEMPOS_JUEGO.size() and not seq.hecha:
		if seq.t >= float(TIEMPOS_JUEGO[k]):
			_ocultar_ui(root, false)
			await RenderingServer.frame_post_draw
			var img: Image = root.get_viewport().get_texture().get_image()
			img.save_png(_dir.path_join("juego_%.2f.png" % float(TIEMPOS_JUEGO[k])))
			print("foto juego_%.2f (t real de ceremonia %.3f, fase %s/%s, luz %.2f) cam fija %s" % [float(TIEMPOS_JUEGO[k]), seq.t, seq.fase, seq.fase_anticipacion, seq.luz_baja, _cam_fija(seq, tr0)])
			k += 1
		else:
			seq._process(0.02)
			await process_frame
	Engine.time_scale = 1.0


#  Modo `juego2` (juego2_*.png): como `juego` pero con el temblor/empujón de la 5.ª orden. Pasos de 0,004 s para caer en el extremo de cada sacudida.
#  Saca además dos recortes ampliados del cofre en extremos opuestos del temblor (juego2_temblor_izq / _der) y los compara píxel a píxel.
func _t_ciclo(n: int, frac: float) -> float:
	# instante (s de ceremonia) en el que el ciclo `n` del temblor llega a la fracción `frac`: a·tau² + b·tau = n + frac
	var dur: float = CeremoniaCofre3D.T_TEMBLOR_FIN - CeremoniaCofre3D.T_QUIETO_FIN
	var a: float = 0.5 * (CeremoniaCofre3D.TEMBLOR_HZ_FIN - CeremoniaCofre3D.TEMBLOR_HZ_INI) / dur
	var b: float = CeremoniaCofre3D.TEMBLOR_HZ_INI
	var ph: float = float(n) + frac
	return CeremoniaCofre3D.T_QUIETO_FIN + (-b + sqrt(b * b + 4.0 * a * ph)) / (2.0 * a)


func _juego2(seq: CeremoniaCofre3D, cpos: Vector3, tr0: Transform3D) -> void:
	var peticiones: Array = [
		["juego2_00.00", 0.0], ["juego2_hundido_0.30", 0.30], ["juego2_quieto_0.44", 0.44],
		["juego2_temblor_a", _t_ciclo(3, 0.25)], ["juego2_temblor_b", _t_ciclo(3, 0.75)], ["juego2_temblor_rendija", _t_ciclo(5, 0.58)],
		["juego2_temblor_c", _t_ciclo(7, 0.25)], ["juego2_temblor_d", _t_ciclo(7, 0.75)],
		["juego2_empuje_antes_1.49", 1.49], ["juego2_empuje_aire_1.68", 1.68], ["juego2_empuje_aterriza_1.95", 1.95],
		["juego2_runa_2.30", 2.30],
	]
	peticiones.sort_custom(func(x: Array, y: Array) -> bool: return float(x[1]) < float(y[1]))
	var k: int = 0
	var recortes: Dictionary = {}
	while k < peticiones.size() and not seq.hecha:
		if seq.t >= float(peticiones[k][1]):
			_ocultar_ui(root, false)
			await RenderingServer.frame_post_draw
			var img: Image = root.get_viewport().get_texture().get_image()
			var nombre: String = peticiones[k][0]
			img.save_png(_dir.path_join(nombre + ".png"))
			var mid: Vector3 = seq._jugador.global_position if is_instance_valid(seq._jugador) else Vector3.ZERO
			print("foto %s (t %.3f, fase %s/%s) empuje %.2f m, Mid y %.3f, cofre_dx %.3f dy %.3f tapa %s mid_pos_px %s cam fija %s" % [nombre, seq.t, seq.fase, seq.fase_anticipacion, seq.empuje_dist, mid.y, (seq._vis.global_position - cpos).dot(seq._lateral) if seq._vis != null else 0.0, seq._vis.position.y - seq._vis_t0.origin.y if seq._vis != null else 0.0, seq._tapa_nodo.quaternion.get_angle() if seq._tapa_nodo != null else 0.0, _px(_cam, mid), _cam_fija(seq, tr0)])
			var centro: Vector2 = _px(_cam, cpos + Vector3(0, 0.45, 0))
			var r := Rect2i(int(centro.x) - 170, int(centro.y) - 160, 340, 280)
			var corte: Image = img.get_region(r)
			recortes[nombre] = corte
			if nombre == "juego2_temblor_a" or nombre == "juego2_temblor_b":
				var ampliado: Image = corte.duplicate()
				ampliado.resize(r.size.x * 3, r.size.y * 3, Image.INTERPOLATE_LANCZOS)
				ampliado.save_png(_dir.path_join("juego2_temblor_%s.png" % ("der" if nombre == "juego2_temblor_a" else "izq")))
			k += 1
		else:
			await process_frame                    # primero se mueve todo el juego (la jugadora corrige su altura)...
			seq._process(0.004)                   # ...y luego la ceremonia, como con su process_priority: lo dibujado es lo que ella fija
	if recortes.has("juego2_temblor_a") and recortes.has("juego2_temblor_b"):
		var ia: Image = recortes["juego2_temblor_a"]
		var ib: Image = recortes["juego2_temblor_b"]
		var distintos: int = 0
		for y in ia.get_height():
			for x in ia.get_width():
				var ca: Color = ia.get_pixel(x, y)
				var cb: Color = ib.get_pixel(x, y)
				if absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) > 0.15:
					distintos += 1
		print("recortes del cofre en extremos opuestos: %d de %d px distintos (%.1f %%)" % [distintos, ia.get_width() * ia.get_height(), 100.0 * distintos / float(ia.get_width() * ia.get_height())])

#  Modo `secuencia` (secuencia/sec_0000.png…): la ceremonia ENTERA como en el juego (cámara real con su travelling, HUD a la vista, Mid animada de verdad), un fotograma cada 1/12 s.
#  Hay que lanzarlo con `--fixed-fps 12` (cada fotograma del motor dura exactamente 1/12 s: la animación de Mid avanza de verdad y no a saltos):
#    tools\Godot_v4.7.2-stable_win64.exe --path . --resolution 1920x1080 --fixed-fps 12 --script res://herramientas/captura_refs_cofre_legendario.gd -- E:/magic-symbols/output/cofre_legendario_b2 secuencia
#  Pulsa «continuar» solo (E) CONTINUAR_TRAS_PAUSA s después de que empiece la pausa. Termina 0,5 s después de devolver el control.
const CONTINUAR_TRAS_PAUSA: float = 1.5
const FPS_SECUENCIA: float = 12.0


func _secuencia(c: Vector2i) -> void:
	var carpeta: String = _dir.path_join("secuencia")
	DirAccess.make_dir_recursive_absolute(carpeta)
	for f in DirAccess.get_files_at(carpeta):
		if f.begins_with("sec_") and f.ends_with(".png"):
			DirAccess.remove_absolute(carpeta.path_join(f))
	_aquietar_cristales()
	colocar_jugador(c + Vector2i(0, 1))                  # a una casilla del cofre, como quien llega andando y pulsa E (con 2 casillas el cofre queda en el borde de arriba del plano)
	await avanzar_s(5.0)                       # la cámara del juego sigue a la jugadora con retardo: se deja asentar como cuando uno llega andando
	_ok("secuencia: se abre la ceremonia real", _tesoro.abrir())
	var seq: CeremoniaCofre3D = _tesoro.secuencia
	var n: int = 0
	var en_pausa: int = 0
	var fin_extra: int = 0
	var t_prev: float = -1.0
	var fase_ant_vista: String = ""
	var arco: float = 0.0                      # 7/12: lo que sube el modelo visible de Mid en el empujón
	while n < 600 and fin_extra < 6:
		await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_viewport().get_texture().get_image()
		img.save_png(carpeta.path_join("sec_%04d.png" % n))
		if not seq.hecha and seq.t >= CeremoniaCofre3D.T_ESTALLIDO and seq.t <= CeremoniaCofre3D.T_ESTALLIDO + CeremoniaCofre3D.EMPUJE_T + 0.05:
			arco = maxf(arco, (jugador.get("pj") as Node3D).global_position.y - seq._acercar_a.y)
		if seq.fase_anticipacion != fase_ant_vista or (seq.esperando_input and en_pausa == 0):
			fase_ant_vista = seq.fase_anticipacion
			var cam_v: Camera3D = root.get_viewport().get_camera_3d()
			print("FASE sec_%04d t=%.3f fase_anticipacion=%s fase=%s cofre_px=%s" % [n, seq.t, seq.fase_anticipacion, seq.fase, _px(cam_v, _tesoro.global_position + Vector3(0, 0.5, 0)) if cam_v != null else Vector2.ZERO])
		if n % 6 == 0 or seq.esperando_input and en_pausa == 0:
			print("sec_%04d t=%.2f fase=%s/%s pausa=%s Mid=%s escritura=%.2f" % [n, seq.t, seq.fase, seq.fase_anticipacion, seq.esperando_input, _px(_cam, jugador.global_position), seq.escritura])
		if seq.hecha:
			fin_extra += 1
		elif seq.esperando_input:
			en_pausa += 1
			if float(en_pausa) / FPS_SECUENCIA >= CONTINUAR_TRAS_PAUSA:
				print("sec_%04d: continuar (pausa de %.2f s)" % [n, float(en_pausa) / FPS_SECUENCIA])
				for _i in 3:
					if seq.esperando_input:
						seq._pulsar_continuar()
		t_prev = seq.t
		n += 1
	print("secuencia: arco visible del empujón %.3f m (pedido %.2f)" % [arco, CeremoniaCofre3D.EMPUJE_ALTURA])
	print("secuencia: %d fotogramas en %s" % [n, carpeta])


#  Modo `brillo` (7.º encargo: brillo_reposo / brillo_min / brillo_max / brillo_temblor .png): el brillo dorado del contorno de la tapa del cofre legendario.
#    tools\Godot_v4.7.2-stable_win64.exe --path . --resolution 1920x1080 --script res://herramientas/captura_refs_cofre_legendario.gd -- E:/magic-symbols/output/cofre_legendario_b2 brillo
func _brillo_fotos(c: Vector2i) -> void:
	_aquietar_cristales()
	colocar_jugador(c + Vector2i(0, 1))
	await avanzar_s(5.0)
	var col: BrilloTapa3D = _tesoro.columna as BrilloTapa3D
	_ok("brillo: en reposo el cofre lleva el brillo de la tapa y no la columna", col != null and _tesoro.find_children("ColumnaLuz", "", true, false).is_empty())
	if col == null:
		return
	var cpos: Vector3 = _tesoro.global_position
	col.fijo = 1.0                              # la foto de reposo se saca en el pico de la respiración (el caso más visible)
	await process_frame
	await _foto("brillo_reposo")
	col.fijo = -1.0
	var centro: Vector2 = _px(_cam, cpos + Vector3(0, 0.45, 0))
	var r := Rect2i(int(centro.x) - 170, int(centro.y) - 160, 340, 280)
	for par: Array in [["brillo_min", 0.0], ["brillo_max", 1.0]]:
		col.fijo = float(par[1])
		await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_viewport().get_texture().get_image().get_region(r)
		img.resize(r.size.x * 3, r.size.y * 3, Image.INTERPOLATE_LANCZOS)
		img.save_png(_dir.path_join(String(par[0]) + ".png"))
		print("foto ", par[0], " intensidad ", col.intensidad())
	col.fijo = -1.0
	_ok("brillo: se abre la ceremonia real", _tesoro.abrir())
	var seq: CeremoniaCofre3D = _tesoro.secuencia
	seq.set_process(false)
	var hecho: bool = false
	var guard: int = 0
	while not hecho and not seq.hecha and guard < 4000:
		guard += 1
		await process_frame
		seq._process(0.004)
		if seq.t > CeremoniaCofre3D.T_QUIETO_FIN and is_instance_valid(seq._brillo) and seq._brillo.nivel > CeremoniaCofre3D.BRILLO_TEMBLOR + CeremoniaCofre3D.BRILLO_SACUDIDA * 0.9:
			await RenderingServer.frame_post_draw
			var img2: Image = root.get_viewport().get_texture().get_image()
			var cen2: Vector2 = _px(root.get_viewport().get_camera_3d(), _tesoro.global_position + Vector3(0, 0.35, 0))
			var r2 := Rect2i(int(cen2.x) - 170, int(cen2.y) - 160, 340, 280)
			var corte: Image = img2.get_region(r2)
			corte.resize(r2.size.x * 3, r2.size.y * 3, Image.INTERPOLATE_LANCZOS)
			corte.save_png(_dir.path_join("brillo_temblor.png"))
			print("foto brillo_temblor t=%.3f nivel %.2f" % [seq.t, seq._brillo.nivel])
			hecho = true
	_ok("brillo: se sacó el fotograma del destello del temblor", hecho)

## Solo para las capturas: el cristal resonante de la sala late solo cada 3 s y su pulso (un aro dorado enorme) sale en pantalla; se le quita el latido en la herramienta, no en el juego.
func _aquietar_cristales() -> void:
	for cr in root.find_children("*", "CristalPulso3D", true, false):
		cr.set_process(false)


func _cam_fija(seq: CeremoniaCofre3D, tr0: Transform3D) -> bool:
	return seq._cam != null and seq._cam.global_transform.is_equal_approx(tr0)


func _frente(c: Vector2i) -> void:
	var tam: float = TAM_FRENTE
	for a in OS.get_cmdline_user_args():
		if a.begins_with("tam="):
			tam = float(a.substr(4))
		if a.begins_with("giro="):
			GIRO_PJ = deg_to_rad(float(a.substr(5)))
	_ocultar_ui(root, false)
	colocar_jugador(c)
	await avanzar_s(2.5)
	maqueta.set_process(false)
	jugador.set_process(false)
	jugador.set_physics_process(false)
	var rec: Node3D = _z.nodo("ante_cofre") as Node3D
	if rec != null:
		rec.visible = false
	_cam.size = tam
	var cpos: Vector3 = _tesoro.global_position
	var f: float = 1080.0 / (1920.0 / root.get_viewport().get_visible_rect().size.x) / root.get_viewport().get_visible_rect().size.y
	for i in 3:                                    # centra el cofre en x (centro) e y (CENTRO_COFRE_Y)
		var p: Vector2 = _px(_cam, cpos + Vector3(0, 0.55, 0))
		var d := Vector2(960.0 - p.x, CENTRO_COFRE_Y * 1080.0 - p.y)
		_cam.global_position += _cam.global_transform.basis.y * (d.y * tam / 1080.0) - _cam.global_transform.basis.x * (d.x * tam / 1080.0)
	var tr0: Transform3D = _cam.global_transform
	var hacia_cam: Vector3 = _cam.global_transform.basis.z
	hacia_cam.y = 0.0
	hacia_cam = hacia_cam.normalized()
	var ctrl: Cofre3D = Cofre3D.en(_tesoro.modelo if _tesoro.modelo != null else _tesoro)
	var pj: Node3D = jugador.get("pj") as Node3D
	var plan: Array = [
		["clave_F1_inicio", 0.95, false, true], ["clave_F2_oscuro", 0.95, false, false],
		["clave_F3_abierto_luz", 1.65, true, true], ["clave_F4_abierto_apagado", 1.65, true, false]]
	for p in plan:
		var pos: Vector3 = cpos + hacia_cam * float(p[1])
		jugador.position = pos
		pj.position = pos
		pj.rotation.y = atan2(-hacia_cam.x, -hacia_cam.z) + GIRO_PJ
		if p[2] and ctrl != null:
			ctrl.abrir_ya()
		_fx_cofre(p[3])
		_visible_jugadora(true)
		await avanzar_s(1.6)
		_fx_cofre(p[3])
		_visible_jugadora(true)
		if rec != null:
			rec.visible = false
		_ok("frente: cámara fija en %s" % p[0], _cam.global_transform.is_equal_approx(tr0) and is_equal_approx(_cam.size, tam))
		print("%s tam %.2f ; caja cofre px %s ; boca px %s ; cabeza Mid px %s ; pies Mid px %s" % [p[0], tam, _caja_px(_cam, _tesoro.modelo if _tesoro.modelo != null else _tesoro),_px(_cam, cpos + Vector3(0, 0.75, 0)), _px(_cam, pos + Vector3(0, 1.3, 0)), _px(_cam, pos)])
		await _foto(String(p[0]))


var GIRO_PJ: float = 0.0                      ## ajuste del frente del modelo (rad); argumento `giro=<grados>` tras `--`


## Jugador3D vuelve a poner `visible` cada fotograma (y dibuja la silueta al tapar un objeto): para esconderla de verdad se le quita la capa de render
## a todo lo visual que cuelga de ella (layers = 0: ni se ve ni da sombra). Se llama antes de cada foto.
func _visible_jugadora(v: bool) -> void:
	jugador.visible = v
	var pj: Node3D = jugador.get("pj") as Node3D
	if pj != null:
		pj.visible = v
	_capas(jugador, 1 if v else 0)
	if pj != null:                               # el Pj3D (modelo) no cuelga de Jugador3D: es hijo de la maqueta
		_capas(pj, 1 if v else 0)


func _capas(n: Node, capas: int) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = capas
	for h in n.get_children():
		_capas(h, capas)


func _esconder_cofre(esconder: bool) -> void:
	_tesoro.visible = not esconder
	if _tesoro.columna != null and is_instance_valid(_tesoro.columna):
		_tesoro.columna.visible = not esconder


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(nombre + ".png"))
	print("foto %s %dx%d" % [nombre, img.get_width(), img.get_height()])


func _ocultar_ui(n: Node, visible: bool) -> void:
	for h in n.get_children():
		if h is CanvasLayer and h.name != Niveles.NOMBRE_FUNDIDO:
			(h as CanvasLayer).visible = visible
		_ocultar_ui(h, visible)


## Cámara propia (perspectiva, 3/4 desde arriba) con el Environment del juego pero fondo liso, mirando a `objetivo`.
func _camara_estudio(objetivo: Vector3, distancia: float, fov: float, cabeceo: float) -> Camera3D:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = fov
	cam.near = 0.1
	cam.far = 300.0
	var env: Environment = (maqueta.get("_env") as Environment).duplicate() as Environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = GRIS
	env.fog_enabled = false
	env.volumetric_fog_enabled = false
	cam.environment = env
	root.add_child(cam)
	var dir := Vector3(0.0, sin(deg_to_rad(cabeceo)), cos(deg_to_rad(cabeceo)))
	cam.global_position = objetivo + dir * distancia
	cam.look_at(objetivo, Vector3.UP)
	cam.make_current()
	return cam


func _estudio_jugadora() -> void:
	_visible_jugadora(true)
	jugador.set_process(false)
	jugador.set_physics_process(false)
	var base := Vector3(0.0, ALTURA_CIELO, 0.0)
	jugador.position = base
	var pj: Node3D = jugador.get("pj") as Node3D
	if pj != null:
		pj.position = base
		pj.rotation_degrees.y = 35.0                 # a 3/4
	_ocultar_ui(root, false)
	var cam: Camera3D = _camara_estudio(base + Vector3(0.0, 0.65, 0.0), 3.3, 30.0, 22.0)
	await avanzar_s(1.0)
	await _foto("cap_mid_tres_cuartos")
	cam.queue_free()
	_visible_jugadora(false)


func _estudio_cofre() -> void:
	var esc: PackedScene = load("res://arte/piezas/cofre_legendario.tscn") as PackedScene
	_ok("3 cofre_legendario.tscn carga", esc != null)
	var n: Node3D = esc.instantiate() as Node3D
	maqueta.add_child(n)
	var base := Vector3(30.0, ALTURA_CIELO, 0.0)
	n.global_position = base
	n.rotation_degrees.y = 35.0
	var cam: Camera3D = _camara_estudio(base + Vector3(0.0, 0.7, 0.0), 4.4, 30.0, 24.0)
	# El cofre solo con la luz de la sala sale casi negro (en el juego lo ilumina la columna dorada): una luz de relleno cálida y una de borde lo dejan leer.
	var l1 := OmniLight3D.new()
	l1.light_color = Color(1.0, 0.85, 0.55)
	l1.light_energy = 6.0
	l1.omni_range = 14.0
	maqueta.add_child(l1)
	l1.global_position = base + Vector3(2.5, 3.5, 3.5)
	var l2 := OmniLight3D.new()
	l2.light_color = Color(0.7, 0.85, 1.0)
	l2.light_energy = 3.0
	l2.omni_range = 14.0
	maqueta.add_child(l2)
	l2.global_position = base + Vector3(-3.0, 2.5, -2.0)
	await avanzar_s(1.0)
	await _foto("cap_cofre_cerrado")
	var ctrl: Cofre3D = Cofre3D.en(n)
	_ok("3 el cofre tiene Cofre3D con estado abierto", ctrl != null)
	if ctrl != null:
		ctrl.abrir_ya()
		await avanzar_s(1.5)
		await _foto("cap_cofre_abierto")
	cam.queue_free()
	n.queue_free()
	l1.queue_free()
	l2.queue_free()


func _runa() -> void:
	var tex: Texture2D = load("res://art/ui/glyphs/raido.png") as Texture2D
	_ok("4 raido.png carga", tex != null)
	var sv := SubViewport.new()
	sv.size = Vector2i(768, 768)
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var tr := TextureRect.new()
	tr.texture = tex
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size = Vector2(768, 768)
	sv.add_child(tr)
	root.add_child(sv)
	await avanzar(4)
	await RenderingServer.frame_post_draw
	var img: Image = sv.get_texture().get_image()
	img.save_png(_dir.path_join("cap_runa_pulso.png"))
	print("foto cap_runa_pulso %dx%d" % [img.get_width(), img.get_height()])
	sv.queue_free()
