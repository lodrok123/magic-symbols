extends "res://herramientas/prueba_sumicio_agua.gd"
## 01/01/2027 (MS-1145): LA HOJA COSIDA de Marimanta (la cuarta página).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_hoja_cosida.gd
## Por partes, a la vez: -- solo=apagada|falta|entera|cortada
## A. Lección apagada: la entrega es la de siempre (dos frases, sin escena) y el recordatorio, el de siempre.
## B. Encendida, faltando un apunte: no hay escena ni premios, y Marimanta dice qué hueco sigue en blanco.
## C. Encendida y entera: premios una sola vez y guardados ANTES de la escena, menos de 15 s, las tres cosas, la hoja cosida, y al acabar todo como estaba.
## D. Saltada con Esc en cada fase: el mismo estado final. Sin haber visto antes una ceremonia no se salta. Cortada (guardar y cargar) no se repite.

const LeccionAgua = preload("res://nucleo/leccion_agua.gd")
const FASES: Array = ["cuaderno", "apuntes", "libro", "hoja", "cosido", "destello", "cierra"]

var _antes := {}
var _final_entero := {}


func _correr() -> void:
	Partida.carpeta = "user://partidas_prueba_hoja_cosida/"
	Partida.AUTOGUARDADO = false
	var solo := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("solo="):
			solo = a.trim_prefix("solo=")
			Partida.carpeta = "user://partidas_prueba_hoja_cosida_%s/" % solo
	var partes := {"apagada": [_apagada], "falta": [_falta], "entera": [_entera, _saltada], "cortada": [_cortada]}      # saltarla se compara con verla entera
	if solo != "" and not partes.has(solo):
		_ok("la parte «%s» existe" % solo, false)
	for p in partes:
		if solo == "" or solo == p:
			for f: Callable in partes[p]:
				await f.call()
	LeccionAgua.activa = false
	Partida.borrar(Partida.RANURA_AUTO)
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


## Mid en el despacho, junto a Marimanta, con el agua ganada y el encargo recibido con los apuntes de `hechos`.
func _ante_marimanta(encendida: bool, hechos: Array, vista := true) -> Node:
	# Con la lección encendida, sus tres pasos de fuera ya hechos: aquí solo se mide la entrega.
	LeccionAgua.activa = encendida
	_nuevo()
	for p in LeccionAgua.PASOS:
		Flags.i().poner(String(p))
	await _remontar()
	var v: Node = _visita()
	v._entrar(_maq().torre, true)
	v._sala_torre.ir_a_planta(4)
	for i in range(v.AUDIENCIA.size()):
		v._hablar_con_marimanta()
	v._mid.position = _maq().cofre.global_position + Vector3(0, 0, 1.0)
	v._entregar_uniforme()
	await _esperar_cofre_listo()
	EncargoMarimanta.dar_sello_agua()
	Flags.i().poner(EncargoMarimanta.COFRE_AGUA)
	v._cofre_agua.abrir_ya()
	if vista:
		Flags.i().poner(CeremoniaCofre3D.FLAG_VISTA)
	for i in range(v.ENCARGO.size()):
		v._marimanta_despues()
	for f in hechos:
		Flags.i().poner(String(f))
	EncargoMarimanta.sincronizar()
	var sitio: Vector3 = _maq().marimanta.global_position + Vector3(0.5, 0, 1.4)
	v._mid.position = sitio
	v._mid.pj.position = sitio
	v._posicion_en_torre = sitio
	v._sala_torre.seguir(sitio, 0.0, true)
	v._dialogo.text = ""
	for i in 40:
		await process_frame
	_antes = _foto_estado()
	return v


## Lo que la escena tiene que dejar como estaba.
func _foto_estado() -> Dictionary:
	var v: Node = _visita()
	var cam: Camera3D = get_root().get_camera_3d()
	return {
		"camara_de_la_torre": cam == v._sala_torre.camara,
		"pose": cam.global_transform,
		"fov": cam.fov,
		"luz": cam.environment.ambient_light_energy if cam.environment != null else -1.0,
		"mid": (v._mid.position as Vector3).snapped(Vector3.ONE * 0.05),
		"externa": v._mid.animacion_externa,
		"bloqueada": v._mid.bloqueado,
		"rotulos": v._sala_torre.find_children("*", "Label3D", true, false).map(func(l: Node) -> bool: return (l as Label3D).visible),
		"planta": v._sala_torre.planta,
	}


func _premios() -> Dictionary:
	return {
		"entregado": Flags.i().tiene(EncargoMarimanta.ENTREGADO),
		"tintero": Mejoras.nivel(Tinta.MEJORA_TINTERO),
		"pagina": Flags.i().tiene(EncargoMarimanta.CUARTA_PAGINA),
		"latido": Flags.i().tiene(EncargoMarimanta.PAGINA_NUEVA),
		"paginas": Repertoire.pages_available(Grimorio.PAGES),
	}


func _comprobar_final(nombre: String, tintero0: int) -> void:
	for i in 30:
		await process_frame
	var v: Node = _visita()
	var ahora: Dictionary = _foto_estado()
	var distintos: Array = _antes.keys().filter(func(k: String) -> bool: return ahora[k] != _antes[k])
	_ok(nombre + ": cámara, luz, Mid y rótulos como antes", distintos.is_empty(), str(distintos.map(func(k: String) -> String: return "%s %s → %s" % [k, _antes[k], ahora[k]])))
	_ok(nombre + ": devuelve el control", not v._en_ceremonia() and get_nodes_in_group("ceremonia_cofre_activa").is_empty() and v._hoja == null)
	var p: Dictionary = _premios()
	_ok(nombre + ": premios una vez", p["entregado"] and p["tintero"] == tintero0 + 1 and p["pagina"] and p["latido"] and p["paginas"] == 4, str(p))
	_ok(nombre + ": segunda frase con el tintero y la página", String(v._dialogo.text).begins_with(String(v.ENTREGA[1])) and String(v._dialogo.text).contains("tinta máxima")
		and String(v._dialogo.text).contains("página más: tecla 4"), v._dialogo.text)


func _apagada() -> void:
	var v: Node = await _ante_marimanta(false, EncargoMarimanta.PASOS.slice(0, 2))
	v._marimanta_despues()
	_ok("A1 apagada, faltando: el recordatorio de siempre", v._dialogo.text == v.RECORDATORIO, v._dialogo.text)
	v = await _ante_marimanta(false, EncargoMarimanta.PASOS)
	var tintero0: int = Mejoras.nivel(Tinta.MEJORA_TINTERO)
	v._marimanta_despues()
	_ok("A2 apagada, primera frase: sin premios ni escena", v._dialogo.text == v.ENTREGA[0] and not Flags.i().tiene(EncargoMarimanta.ENTREGADO) and v._hoja == null)
	v._marimanta_despues()
	await _comprobar_final("A3 apagada, segunda frase", tintero0)
	_ok("A3b sin escena", current_scene.get_node_or_null("HojaCosida") == null)


func _falta() -> void:
	var casos: Array = [
		[[1, 2], "el mapa"], [[0, 2], "la planta"], [[0, 1], "la criatura"], [[2], "el mapa y la planta"], [[], "el mapa, la planta y la criatura"]]
	var v: Node = await _ante_marimanta(true, [])
	for caso: Array in casos:
		for f in EncargoMarimanta.PASOS:
			Flags.i().quitar(String(f))
		for i: int in caso[0]:
			Flags.i().poner(String(EncargoMarimanta.PASOS[i]))
		v._marimanta_despues()
		_ok("B1 en blanco %s: lo dice y no hay escena" % caso[1], v._dialogo.text == "Marimanta · Este hueco sigue en blanco: %s." % caso[1]
			and current_scene.get_node_or_null("HojaCosida") == null and not v._en_ceremonia() and not Flags.i().tiene(EncargoMarimanta.ENTREGADO)
			and not Flags.i().tiene(EncargoMarimanta.TINTERO), v._dialogo.text)
	v._entregar_con_hoja()
	_ok("B2 ni llamándola a mano sin el encargo listo", current_scene.get_node_or_null("HojaCosida") == null and not Flags.i().tiene(EncargoMarimanta.ENTREGADO))


func _tecla(codigo: Key) -> void:
	var k := InputEventKey.new()
	k.keycode = codigo
	k.physical_keycode = codigo
	k.pressed = true
	Input.parse_input_event(k)
	var s := k.duplicate() as InputEventKey
	s.pressed = false
	Input.parse_input_event(s)


func _entera() -> void:
	var v: Node = await _ante_marimanta(true, EncargoMarimanta.PASOS)
	var tintero0: int = Mejoras.nivel(Tinta.MEJORA_TINTERO)
	Partida.borrar(Partida.RANURA_AUTO)
	v._interactuar()
	var h: Node = v._hoja
	_ok("C1 la E empieza la escena con la primera frase", h != null and h.activa and v._en_ceremonia() and v._dialogo.text == v.ENTREGA[0], v._dialogo.text)
	if h == null:
		return
	var p: Dictionary = _premios()
	_ok("C2 el tintero y la página ya están ANTES de la escena", p["entregado"] and p["tintero"] == tintero0 + 1 and p["pagina"], str(p))
	var frames := 0
	var fases: Array = []
	var cosas := 0
	var puntadas := 0
	var rotulos := 0
	var camara_otra := false
	var giro := 0.0
	var e_pulsada := false
	while v._hoja != null and frames < 900:
		if not fases.has(h.fase):
			fases.append(h.fase)
		if h.t > 5.0 and h.t < 5.6:
			cosas = h._apuntes.filter(func(n: Node3D) -> bool: return n.visible and n.scale.x > 0.95).size()
			camara_otra = get_root().get_camera_3d() != v._sala_torre.camara
			giro = get_root().get_camera_3d().global_basis.get_rotation_quaternion().angle_to((_antes["pose"] as Transform3D).basis.get_rotation_quaternion())
			rotulos = v._sala_torre.find_children("*", "Label3D", true, false).filter(func(l: Node) -> bool: return (l as Label3D).is_visible_in_tree()).size()
			if not e_pulsada:
				e_pulsada = true
				_tecla(KEY_E)
		if h.t > 10.0 and h.t < 10.5:
			puntadas = h._libro.puntadas()
		await process_frame
		frames += 1
	_ok("C3 entera en menos de 15 s (%.1f s)" % (frames / 30.0), v._hoja == null and frames / 30.0 < 15.0 and frames / 30.0 > 8.0)
	_ok("C4 pasa por todas las fases, en orden", fases.filter(func(f: String) -> bool: return f != "fin") == FASES, str(fases))
	_ok("C5 salen las tres cosas, sin rótulos flotantes", cosas == 3 and rotulos == 0, "cosas %d, rótulos %d" % [cosas, rotulos])
	_ok("C6 la cámara se acerca sin girar", camara_otra and giro < 0.01, "giro %.3f" % giro)
	_ok("C7 la hoja queda cosida (%d puntadas)" % puntadas, puntadas == 6)
	await _comprobar_final("C8 al acabar", tintero0)
	_final_entero = _premios()
	v._marimanta_despues()
	_ok("C9 hablar otra vez: ni escena ni más premios", v._hoja == null and _premios() == _final_entero and String(v._dialogo.text).contains("otras asignaturas"), v._dialogo.text)
	await _remontar()
	v = _visita()
	_ok("C10 al volver a entrar ya entregado no pasa nada", v._hoja == null and current_scene.get_node_or_null("HojaCosida") == null and get_nodes_in_group("ceremonia_cofre_activa").is_empty())


func _saltada() -> void:
	for fase: String in FASES:
		var v: Node = await _ante_marimanta(true, EncargoMarimanta.PASOS)
		var tintero0: int = Mejoras.nivel(Tinta.MEJORA_TINTERO)
		v._interactuar()
		var h: Node = v._hoja
		var n := 0
		while v._hoja != null and h.fase != fase and n < 900:
			await process_frame
			n += 1
		var llego: bool = v._hoja != null and h.fase == fase
		_tecla(KEY_ESCAPE)
		for i in 3:
			await process_frame
		_ok("D Esc en «%s» la salta" % fase, llego and v._hoja == null)
		await _comprobar_final("D saltada en «%s»" % fase, tintero0)
	var v2: Node = await _ante_marimanta(true, EncargoMarimanta.PASOS, false)
	v2._interactuar()
	for i in 60:
		await process_frame
	_tecla(KEY_ESCAPE)
	for i in 3:
		await process_frame
	_ok("D2 sin haber visto antes una ceremonia no se salta (como la del cofre)", v2._hoja != null and v2._hoja.activa)


## Cortada a media escena: guardar y cargar.
func _cortada() -> void:
	var v: Node = await _ante_marimanta(true, EncargoMarimanta.PASOS)
	v._interactuar()
	for i in 150:
		await process_frame
	_ok("E1 (a media escena)", v._en_ceremonia())
	await _guardar_y_cargar(_maq().porton.global_position + Vector3(0, 0, -3.0))
	v = _visita()
	var p: Dictionary = _premios()
	_ok("E2 al cargar: entregado, con la cuarta página, y sin escena", p["entregado"] and p["pagina"] and p["paginas"] == 4 and v._hoja == null
		and get_nodes_in_group("ceremonia_cofre_activa").is_empty() and get_root().get_camera_3d() != null and get_root().get_camera_3d().name != "CamaraHoja", str(p))
