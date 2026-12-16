extends "res://herramientas/escenario_base.gd"
## 16/12/2026 · Torno de dos marchas (concepto `torno_marchas`). El embudo abre un caudal limitado al molino; en marcha rápida el molino no puede con la
## reja; en lenta sí, pero una tanda de agua no basta y sin nada la reja vuelve a bajar; la tierra al torno la calza; más agua al embudo y arriba.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/escenario_torno_marchas.gd

const C_EMBUDO := Vector2i(2, 4)
const C_TIRO_EMBUDO := Vector2i(2, 6)
const C_TORNO := Vector2i(9, 4)
const C_TIRO_TORNO := Vector2i(9, 6)


func _agua_al_embudo(sala: Puzle3D, molino: Molino3D, rotulo: String) -> float:
	_ok("Agua al embudo (%s)" % rotulo, lanzar_a_celda("agua", ["flecha"], C_EMBUDO, C_TIRO_EMBUDO))
	var t := reloj.t
	while not molino.activo and reloj.t - t < 20.0:
		await avanzar(5)
	_ok("El caudal del embudo mueve el molino (%s)" % rotulo, molino.activo, "%.1f s" % (reloj.t - t))
	return reloj.t


func _hasta_que_pare(molino: Molino3D, torno: TornoMarchas3D) -> float:
	var maximo: float = 0.0
	var t := reloj.t
	while molino.activo and reloj.t - t < 40.0:
		await avanzar(5)
		maximo = maxf(maximo, torno.subida)
	return maximo


func _escenario() -> void:
	await cargar("res://laboratorios/TornoMarchas.tscn", true, 3000)
	if _fallos: return
	await avanzar(5)
	var lab = maqueta.get_node("Reglas")
	var sala: Puzle3D = lab.puzles
	_ok("Montaje sin avisos", sala != null and sala.avisos.is_empty(), str(sala.avisos) if sala != null else "")
	var torno := sala.nodo("torno") as TornoMarchas3D
	var molino := sala.nodo("molino") as Molino3D
	var reja = sala.nodo("reja")
	_ok("Piezas", torno != null and molino != null and reja != null)
	if _fallos: return
	_ok("Modelos de Meshy cargados (engranajes y palanca)", torno.get_node("EngranajeGrande").get_child_count() > 0 and torno.get_node("Pinon").get_child_count() > 0 and torno.get_node("Palanca").get_child_count() >= 2)
	_ok("La reja cuelga del torno", torno._objetivos.has(reja) and reja.colgada)
	await avanzar_s(1.0)
	_ok("Nace en marcha rápida, con la reja abajo y cerrada", not torno.lenta and torno.subida == 0.0 and not reja.abierta)
	# 1) Rápida: el molino gira y no puede.
	await _agua_al_embudo(sala, molino, "rápida")
	await avanzar_s(2.0)
	_ok("En rápida el molino tira y no puede", torno.tirando and not torno.puede and torno.subida == 0.0, "fuerza %.1f de %.1f" % [torno.fuerza(), torno.pide])
	var dura: float = reloj.t
	await _hasta_que_pare(molino, torno)
	dura = reloj.t - dura
	_ok("El molino se para cuando se acaba el caudal", not molino.activo, "%.1f s más" % dura)
	# 2) Lenta: E en la palanca.
	torno.cambiar_marcha()
	await avanzar_s(0.6)
	_ok("La palanca pasa a lenta y el piñón entra", torno.lenta and absf(torno._pinon.position.z - TornoMarchas3D.Z_ENGRANAJE) < 0.02)
	var t0: float = await _agua_al_embudo(sala, molino, "lenta 1")
	await avanzar_s(1.0)
	_ok("En lenta sí puede: la reja sube", torno.puede and torno.subida > 0.0)
	var maximo: float = await _hasta_que_pare(molino, torno)
	_ok("Una tanda de agua no basta para subirla entera", maximo > 0.15 and maximo < 0.95, "llegó al %d %% en %.1f s" % [roundi(maximo * 100.0), reloj.t - t0])
	await avanzar_s(TornoMarchas3D.T_BAJAR + 0.5)
	_ok("Sin agua y sin cuña, la reja vuelve a bajar", torno.subida < 0.05, "%d %%" % roundi(torno.subida * 100.0))
	# 3) Otra tanda, y tierra al engranaje mientras sube.
	await _agua_al_embudo(sala, molino, "lenta 2")
	await avanzar_s(2.0)
	_ok("Tierra al torno", lanzar_a_celda("tierra", ["flecha"], C_TORNO, C_TIRO_TORNO))
	await avanzar_s(1.0)
	_ok("La tierra mete la cuña", torno.puesta_cuna)
	maximo = await _hasta_que_pare(molino, torno)
	var calzada: float = torno.subida
	await avanzar_s(4.0)
	_ok("Con la cuña la reja no baja", torno.subida >= calzada - 0.01 and torno.subida > 0.15, "%d %% → %d %%" % [roundi(calzada * 100.0), roundi(torno.subida * 100.0)])
	# 4) Más agua al embudo y terminar (puede hacer falta más de una con la cuña puesta).
	var tandas: int = 0
	while not torno.en_lo_alto and tandas < 4:
		tandas += 1
		await _agua_al_embudo(sala, molino, "lenta %d" % (tandas + 2))
		await _hasta_que_pare(molino, torno)
	_ok("Con la cuña y más agua la reja llega arriba y abre", torno.en_lo_alto and reja.abierta, "%d tandas más" % tandas)
	await avanzar_s(4.0)
	_ok("Y se queda abierta", reja.abierta)
	# 5) El agua al torno quita la cuña: la reja cae y cierra.
	_ok("Agua al torno", lanzar_a_celda("agua", ["flecha"], C_TORNO, C_TIRO_TORNO))
	await avanzar_s(TornoMarchas3D.T_BAJAR + 2.0)
	_ok("Sin cuña la reja baja y cierra", not torno.puesta_cuna and not reja.abierta and torno.subida < 0.05)
