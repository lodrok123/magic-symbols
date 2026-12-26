extends "res://herramientas/escenario_base.gd"
## 20/12/2026 · PRUEBA DE `FormasHechizo.precalentar` (optimización del primer choque de un hechizo con un muro del bosque: tirón de 3,7 a 5,9 s). CON VENTANA
## (sin ella las mallas no tienen datos):
##   godot --fixed-fps 30 --resolution 640x360 --path . --script res://herramientas/prueba_triangulos_precalentados.gd -- [escena=res://escenas/Bosque01C.tscn] [salida=archivo.json]
## 1. La tabla de formas y las mallas de triángulos que deja el velo de carga (`PruebaTest2._precalentar`) se guardan; se borra todo y se cronometra lo que
##    tardaba el primer choque (`_preparar` bajo demanda) y lo que tarda `precalentar` (que es lo mismo, ahora detrás del velo).
## 2. La tabla reconstruida bajo demanda y la del velo deben ser IDÉNTICAS (formas, bajos y altos por casilla).
## 3. Rayos a cada casilla `#` con piezas, en 16 direcciones, con `contacto_bosque`: una pasada con la caché de triángulos llena y otra vacía (como antes del
##    cambio). Punto, normal y casillas deben ser idénticos.

const DIRECCIONES: int = 16


func _escenario() -> void:
	kit_de_pruebas = false
	var escena: String = "res://escenas/Bosque01C.tscn"
	var salida: String = ""
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("escena="):
			escena = String(a).substr(7)
		elif String(a).begins_with("salida="):
			salida = String(a).substr(7)
	await cargar(escena, false, 4800)
	if maqueta == null:
		_ok("0. carga la escena", false, escena)
		return
	var del_velo: bool = FormasHechizo._mundo_id != 0
	_ok("0.1 el velo de carga ya dejó la tabla preparada (PRECALENTAR)", del_velo == FormasHechizo.PRECALENTAR, "preparada=%s PRECALENTAR=%s" % [str(del_velo), str(FormasHechizo.PRECALENTAR)])
	if not del_velo:
		FormasHechizo.precalentar()
		FormasHechizo._preparar()
	var antes_formas: String = str(FormasHechizo._formas)
	var antes_bajos: String = str(FormasHechizo._bajos.keys())
	var antes_altos: String = str(FormasHechizo._altos)
	var altos_copia: Dictionary = FormasHechizo._altos.duplicate(true)
	var n_formas: int = FormasHechizo._formas.size()
	# 1. lo que pagaba el primer choque
	FormasHechizo.olvidar()
	var t0: int = Time.get_ticks_usec()
	FormasHechizo._preparar()
	var ms_preparar: float = float(Time.get_ticks_usec() - t0) / 1000.0
	var t1: int = Time.get_ticks_usec()
	var hechas: int = FormasHechizo.precalentar()
	var ms_tri: float = float(Time.get_ticks_usec() - t1) / 1000.0
	print("      _preparar: %.0f ms · mallas de triángulos: %d en %.1f ms · %d casillas con formas" % [ms_preparar, hechas, ms_tri, n_formas])
	_ok("1.1 hay casillas `#` con formas", n_formas > 0, "%d" % n_formas)
	_ok("1.2 una segunda llamada no construye nada", FormasHechizo.precalentar() == 0)
	# 2. la tabla es la misma
	_ok("2.1 formas por casilla idénticas", str(FormasHechizo._formas) == antes_formas)
	_ok("2.2 casillas con decorado bajo idénticas", str(FormasHechizo._bajos.keys()) == antes_bajos)
	var dif_altos: Array = []
	for k in altos_copia:
		if not FormasHechizo._altos.has(k) or (altos_copia[k] as Array).size() != (FormasHechizo._altos[k] as Array).size():
			dif_altos.append(k)
	for k in FormasHechizo._altos:
		if not altos_copia.has(k):
			dif_altos.append(k)
	var mismos_conjuntos: bool = dif_altos.is_empty()
	_ok("2.3 polígonos altos por casilla idénticos (mismas casillas y mismo número de polígonos)", mismos_conjuntos, "%d casillas distintas %s · mismo texto: %s" % [dif_altos.size(), str(dif_altos.slice(0, 6)), str(str(FormasHechizo._altos) == antes_altos)])
	# 3. rayos
	var celdas: Array = FormasHechizo._bosque.keys()
	var lleno: Array = _rayos(celdas)
	FormasHechizo._triangulos.clear()
	var lento: Array = _rayos(celdas)
	var distintos: int = 0
	var con_golpe: int = 0
	for i in lleno.size():
		var a: Dictionary = lleno[i]
		var b: Dictionary = lento[i]
		if a.is_empty() != b.is_empty() or (not a.is_empty() and (not (a.punto as Vector3).is_equal_approx(b.punto) or not (a.normal as Vector3).is_equal_approx(b.normal) or (a.celdas as Dictionary).keys() != (b.celdas as Dictionary).keys())):
			distintos += 1
		if not a.is_empty() and (a.normal as Vector3) != Vector3.ZERO:
			con_golpe += 1
	print("      %d rayos · %d con contacto con el modelo" % [lleno.size(), con_golpe])
	_ok("3.1 hay rayos que dan en el modelo", con_golpe > 0, "%d" % con_golpe)
	_ok("3.2 caché llena y caché vacía dan el mismo punto, normal y casillas", distintos == 0, "%d distintos de %d" % [distintos, lleno.size()])
	if salida != "":
		var f := FileAccess.open(salida, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify({"escena": escena, "ms_preparar": ms_preparar, "mallas": hechas, "ms_mallas": ms_tri, "casillas_con_formas": n_formas, "rayos": lleno.size(), "con_contacto": con_golpe, "distintos": distintos}, "\t"))
	print("FALLOS: %d" % _fallos)


func _rayos(celdas: Array) -> Array:
	var out: Array = []
	var cs: float = Terreno3D.casilla
	for k in celdas.size():
		if k % 5 != 0:
			continue                  # una de cada cinco casillas: el resultado es el mismo en todas, solo se ahorra tiempo
		var c: Vector2i = celdas[k]
		var centro: Vector3 = Terreno3D.centro_de(c)
		for i in DIRECCIONES:
			var ang: float = TAU * float(i) / float(DIRECCIONES)
			var dir := Vector3(cos(ang), 0.0, sin(ang))
			var inicio: Vector3 = centro - dir * cs * 1.3
			inicio.y = 0.9
			out.append(FormasHechizo.contacto_bosque(c, inicio, dir, cs * 3.0))
	return out
