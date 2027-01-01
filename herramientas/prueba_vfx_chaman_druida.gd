extends SceneTree

## PRUEBA SIN VENTANA DE LOS VFX DEL CHAMÁN, EL DRUIDA Y LA SETA (27/12/2026):
##   Godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_vfx_chaman_druida.gd

var _fallos: int = 0
var _oks: int = 0
var _raiz: Node3D = null
var _cont: Dictionary = {}


func _initialize() -> void:
	_correr.call_deferred()


func _ok(nombre: String, cond: bool, extra: String = "") -> void:
	if cond:
		_oks += 1
		print("OK ", nombre)
	else:
		_fallos += 1
		print("FALLO ", nombre, " ", extra)


func _esperar(s: float) -> void:
	var n: int = int(ceil(s * 30.0 - 0.001))
	for i in n:
		await process_frame


func _vivo(o: Variant) -> bool:
	return is_instance_valid(o)


func _nuevo_caso() -> void:
	if _raiz != null and is_instance_valid(_raiz):
		_raiz.queue_free()
	await process_frame
	_raiz = Node3D.new()
	root.add_child(_raiz)
	var cam := Camera3D.new()
	_raiz.add_child(cam)
	cam.global_position = Vector3(0, 3, 5)


func _seta() -> SetaVenenoVfx:
	var s := SetaVenenoVfx.new()
	_raiz.add_child(s)
	s.montar(0.9)
	_cont["fin"] = 0
	s.terminada.connect(func() -> void: _cont["fin"] += 1)
	return s


func _correr() -> void:
	await process_frame
	var huerfanos_antes: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	await _setas()
	await _druida()
	await _chaman()
	await _sello_real()
	_raiz.queue_free()
	await _esperar(0.5)
	var huerfanos: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok("9.1 no quedan nodos huérfanos", huerfanos <= huerfanos_antes, "(antes %d, después %d)" % [huerfanos_antes, huerfanos])
	print("RESULTADO: %d OK, %d FALLO" % [_oks, _fallos])
	print("FALLOS: %d" % _fallos)        # 01/01/2027: la línea que lee el corredor; con la de arriba sola daba SIN RESULTADO aunque pasara
	quit(1 if _fallos > 0 else 0)


func _setas() -> void:
	await _nuevo_caso()
	var s: SetaVenenoVfx = _seta()
	_ok("1.1 recién montada está sana", s.estado()["estado"] == "sana" and s.estado()["motas"] >= 7)
	s.brotar()
	_ok("1.2 al brotar: brotando y diminuta", s.estado()["estado"] == "brotando" and float(s.estado()["escala"]) < 0.45, str(s.estado()))
	_ok("1.3 el brote trae su salpicadura", s.get_node_or_null("ImpactoVeneno") != null)
	await _esperar(1.0)
	_ok("1.4 a 1 s ha crecido y está sana", s.estado()["estado"] == "sana" and absf(float(s.estado()["escala"]) - 1.0) < 0.05, str(s.estado()["escala"]))
	await _esperar(1.0)
	_ok("1.5 la salpicadura se libera sola", s.get_node_or_null("ImpactoVeneno") == null)
	var brillo0: float = s.estado()["brillo_motas"]
	for i in 20:
		s.hinchar(1.0)
		await process_frame
	var e: Dictionary = s.estado()
	_ok("2.1 hinchada: k = 1, brillan más y hay arcos", e["estado"] == "hinchada" and float(e["hinchazon"]) > 0.95 and float(e["brillo_motas"]) > brillo0 + 0.3 and e["arcos"], str(e))
	await _esperar(0.7)
	_ok("2.2 si no se sigue llamando, se deshincha", s.estado()["estado"] == "sana" and float(s.estado()["hinchazon"]) < 0.05, str(s.estado()))
	s.exhalar()
	var alfa_max: float = 0.0
	var chorros: int = 0
	for i in 40:
		await process_frame
		alfa_max = maxf(alfa_max, float(s.estado()["alfa_gas"]))
		chorros = maxi(chorros, int(s.estado()["chorros"]))
	_ok("3.1 exhala 4 chorros", chorros == 4, str(chorros))
	_ok("3.2 opacidad acumulada de los chorros ≤ 0,55", alfa_max > 0.2 and alfa_max <= 0.55, "(%.3f)" % alfa_max)
	_ok("3.3 los chorros se disuelven y vuelve a sana", s.estado()["chorros"] == 0 and s.estado()["estado"] == "sana", str(s.estado()))
	s.mojar(1.0)
	await _esperar(0.5)
	e = s.estado()
	_ok("5.1 mojada: agua puesta y motas atenuadas", e["estado"] == "mojada" and e["agua"] and float(e["mojado"]) > 0.9 and float(e["brillo_motas"]) < brillo0, str(e))
	s.exhalar()
	_ok("5.2 mojada no exhala", s.estado()["estado"] == "mojada" and s.estado()["chorros"] == 0)
	await _esperar(0.8)
	_ok("5.3 se seca sola a su tiempo", s.estado()["estado"] == "sana" and not s.estado()["agua"], str(s.estado()))
	s.arder(1.0)
	await _esperar(0.5)
	e = s.estado()
	_ok("4.1 ardiendo: tres fuegos de FuegoToy (uno detrás y dos al pie) y carbonizándose", e["estado"] == "ardiendo" and int(e["llamas"]) == 3 and float(e["carbon"]) > 0.3, str(e))
	s.mojar(0.2)
	_ok("4.2 el agua apaga la llama", s.estado()["llamas"] == 0 and s.estado()["estado"] == "mojada")
	s.secar()
	s.arder(1.0)
	await _esperar(1.1)
	_ok("4.3 al acabar de arder se desmorona en trozos", s.estado()["estado"] == "desmoronando" and int(s.estado()["restos"]) > 8, str(s.estado()))
	await _esperar(SetaVenenoVfx.T_DESMORONA + 0.2)
	_ok("4.4 se libera sola y avisa una vez", not _vivo(s) and _cont["fin"] == 1)
	var m: SetaVenenoVfx = _seta()
	m.marchitar()
	await _esperar(SetaVenenoVfx.T_MARCHITA + 0.3)
	_ok("6.1 marchita: parda, sin brillo", m.estado()["estado"] == "marchita" and float(m.estado()["mustio"]) > 0.95 and float(m.estado()["brillo_motas"]) < 0.01, str(m.estado()))
	m.hinchar(1.0)
	m.exhalar()
	_ok("6.2 marchita ya no hace nada", m.estado()["estado"] == "marchita" and m.estado()["chorros"] == 0)
	await _esperar(SetaVenenoVfx.T_MARCHITA_QUIETA + SetaVenenoVfx.T_MARCHITA_FIN)
	_ok("6.3 se desvanece y se libera", not _vivo(m) and _cont["fin"] == 1)


func _druida() -> void:
	await _nuevo_caso()
	var i: ImpactoVeneno = ImpactoVeneno.crear(_raiz, Vector3.ZERO, 1.0)
	await _esperar(0.2)
	_ok("10.1 impacto: corona, gotas y bocanada densa", i.estado()["corona"] and int(i.estado()["gotas"]) > 10 and float(i.estado()["alfa_bulto"]) > 0.5)
	await _esperar(1.3)
	_ok("10.2 la bocanada se ha aclarado", float(i.estado()["alfa_bulto"]) <= 0.01, str(i.estado()))
	await _esperar(1.0)
	_ok("10.3 el impacto se libera solo", not _vivo(i))
	var d: DardoVeneno = DardoVeneno.crear(_raiz)
	d.apuntar(Vector3.RIGHT)
	for k in 8:
		d.global_position = Vector3(0.3 * k, 0.6, 0)
		await process_frame
	_ok("11.1 dardo en vuelo deja estela y apunta", d.estado()["viva"] and int(d.estado()["manchas"]) > 4 and (-d.global_basis.z).dot(Vector3.RIGHT) > 0.99, str(d.estado()))
	d.impactar(Vector3(2.4, 0.6, 0))
	_ok("11.2 al impactar salpica y deja de ser vivo", not d.estado()["viva"] and _raiz.get_node_or_null("ImpactoVeneno") != null)
	await _esperar(1.5)
	_ok("11.3 dardo y salpicadura se liberan", not _vivo(d) and _raiz.get_node_or_null("ImpactoVeneno") == null)
	var p: PolvoPasos = PolvoPasos.soltar(_raiz, Vector3.ZERO, Vector3.RIGHT)
	var p2: PolvoPasos = PolvoPasos.soltar(_raiz, Vector3(0.4, 0, 0), Vector3.RIGHT)
	await process_frame
	_ok("12.1 polvo: un solo nodo, dos zancadas", p == p2 and p.estado()["zancadas"] == 2 and int(p.estado()["vivas"]) == PolvoPasos.N_BOCANADAS * 2, str(p.estado()))
	await _esperar(2.0)
	_ok("12.2 el polvo se libera solo", not _vivo(p))
	var a: AvisoAnillosVeneno = AvisoAnillosVeneno.crear(_raiz, Vector3.ZERO, 0.9, 1.0)
	await _esperar(0.5)
	_ok("13.1 aviso: tres anillos, a medio llenar", a.estado()["anillos"] == 3 and absf(float(a.estado()["relleno"]) - 0.5) < 0.1)
	await _esperar(1.6)
	_ok("13.2 el aviso se libera solo", not _vivo(a))


## 27/12/2026 · EL SELLO POR EL CAMINO DEL JUEGO: ChamanRitual con un Pj3D de verdad, la runa siguiendo la punta del bastón. Tras activar se mira la MALLA que se dibuja.
func _sello_real() -> void:
	for clips in [["trazar_bajo", "clavar_dos_manos"], ["trazar", "clavar"]]:
		await _nuevo_caso()
		var p := Pj3D.new()
		_raiz.add_child(p)
		p.cargar("goblin_chaman")
		p.set_alto(0.85)
		p.rotation.y = 0.6
		await process_frame
		var r: ChamanRitual = ChamanRitual.iniciar(p, _raiz, clips[0], clips[1])
		var runa: RunaSuelo3D = r.runa
		var n: int = 0
		while runa.estado == "dibujando" and n < 300:
			await process_frame
			n += 1
		var nombre: String = "%s + %s" % [clips[0], clips[1]]
		var puntos: int = 0
		for t in runa.trazos:
			puntos += (t as PackedVector3Array).size()
		_ok("30.1 camino real (%s): la punta ha trazado y se ha activado" % nombre, runa.estado == "activa" and puntos > 20, "(%d puntos)" % puntos)
		var centro: Vector3 = ChamanRitual.centro_clavado(p.global_position, r.yaw, p.scale.y, clips[1])
		var pedido: float = p.alto_modelo() * p.scale.y * ChamanRitual.SELLO_ACTIVO_ALTURAS
		_ok("30.2 centrado donde clava y con el radio pedido (%s)" % nombre, runa.global_position.distance_to(centro) < 0.001 and absf(runa.radio - pedido) < 0.001, "(radio %.3f, pedido %.3f)" % [runa.radio, pedido])
		await _esperar(RunaSuelo3D.T_EXPANDE + 0.05)
		_medir_sello(runa, pedido, nombre)
		await _esperar(1.5)


func _medir_sello(runa: RunaSuelo3D, pedido: float, nombre: String) -> void:
	var mi: MeshInstance3D = runa.get_node("Lineas") as MeshInstance3D
	var verts: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var esquinas: Array = []
	for k in 4:
		var a: float = runa.yaw_sello + PI * 0.5 * k
		esquinas.append(Vector2(sin(a), cos(a)) * pedido * TrazosRitual.RADIO_ROMBO)
	var margen: float = RunaSuelo3D.ANCHO * 2.0 + 0.006
	var fuera: int = 0
	var lejos: float = 0.0
	var cerca: float = INF
	var sectores: Dictionary = {}
	var planos := PackedVector2Array()
	for v in verts:
		var q := Vector2(v.x, v.z)
		var d: float = q.length()
		var a_circulo: float = absf(d - pedido)
		var a_rombo: float = INF
		for k in 4:
			a_rombo = minf(a_rombo, q.distance_to(Geometry2D.get_closest_point_to_segment(q, esquinas[k], esquinas[(k + 1) % 4])))
		if minf(a_circulo, a_rombo) > margen:
			fuera += 1
		if a_circulo <= margen:
			lejos = maxf(lejos, d)
			cerca = minf(cerca, d)
			sectores[int(fposmod(q.angle(), TAU) / TAU * 90.0) % 90] = true
		else:
			planos.append(q)
	var huecos: int = 0
	for k in 4:
		for j in 30:
			var s: Vector2 = (esquinas[k] as Vector2).lerp(esquinas[(k + 1) % 4], j / 30.0)
			var hay: bool = false
			for q in planos:
				if q.distance_to(s) < 0.09:
					hay = true
					break
			if not hay:
				huecos += 1
	var radio: float = (lejos + cerca) * 0.5
	_ok("30.3 círculo al radio pedido ±5 %% (%s)" % nombre, absf(radio - pedido) <= pedido * 0.05, "(%.3f de %.3f)" % [radio, pedido])
	_ok("30.4 forma cerrada: círculo y rombo sin huecos (%s)" % nombre, sectores.size() == 90 and huecos == 0, "(%d/90 sectores, %d huecos)" % [sectores.size(), huecos])
	_ok("30.5 ningún vértice fuera de la forma limpia (%s)" % nombre, fuera == 0, "(%d de %d)" % [fuera, verts.size()])
	_ok("30.6 línea fina, sin escalar (%s)" % nombre, lejos - cerca <= RunaSuelo3D.ANCHO * 4.0 + 0.006, "(%.3f u de ancho con halo)" % (lejos - cerca))


func _runa() -> RunaSuelo3D:
	var r: RunaSuelo3D = RunaSuelo3D.crear(_raiz, Vector3.ZERO, 0.0, 1.0, 0.55)
	for k in 41:
		var ang: float = float(k) / 40.0 * TAU
		r.punta_mundo(Vector3(cos(ang), 0, sin(ang)) * 0.55, true)
	r.punta_mundo(Vector3.ZERO, false)
	var v: Array = [Vector3(0, 0, 0.4), Vector3(0.4, 0, 0), Vector3(0, 0, -0.4), Vector3(-0.4, 0, 0), Vector3(0, 0, 0.4)]
	for k in 4:
		for j in 9:
			r.punta_mundo((v[k] as Vector3).lerp(v[k + 1], float(j) / 8.0), true)
	_cont = {"act": 0, "can": 0}
	r.activada.connect(func() -> void: _cont["act"] += 1)
	r.cancelada.connect(func() -> void: _cont["can"] += 1)
	return r


func _chaman() -> void:
	await _nuevo_caso()
	var obj := Node3D.new()
	_raiz.add_child(obj)
	var c: CuraVfx = CuraVfx.crear(_raiz, obj, 0.95)
	await _esperar(0.3)
	obj.position = Vector3(1.0, 0, 0.5)
	await _esperar(0.2)
	_ok("20.1 la cura sigue al objetivo", c.global_position.distance_to(obj.global_position) < 0.05)
	await _esperar(1.0)
	_ok("20.2 la cura se libera sola", not _vivo(c))
	var o: OndaHojas = OndaHojas.crear(_raiz, Vector3.ZERO, 1.2)
	await _esperar(0.4)
	_ok("21.1 onda: hojas en órbita", int(o.estado()["hojas"]) == OndaHojas.N_GRANDES + OndaHojas.N_PEQUENAS and float(o.estado()["expansion"]) > 0.7, str(o.estado()))
	await _esperar(1.0)
	_ok("21.2 onda se libera sola", not _vivo(o))
	for hojas in [true, false]:
		for frag in [true, false]:
			var rot: String = "hojas %s, fragmentos %s" % [hojas, frag]
			RunaSuelo3D.HOJAS_AL_ACTIVAR = hojas
			RunaSuelo3D.ROTURA_FRAGMENTOS = frag
			await _nuevo_caso()
			var r: RunaSuelo3D = _runa()
			await process_frame
			r.activar()
			r.activar()
			_ok("22.1 activada una vez (%s)" % rot, _cont["act"] == 1 and _cont["can"] == 0 and r.estado == "activa")
			_ok("22.2 la onda de hojas según el interruptor (%s)" % rot, (r.get_node_or_null("OndaHojas") != null) == hojas)
			await _esperar(1.4)
			_ok("22.3 la runa activa se libera (%s)" % rot, not _vivo(r))
			r = _runa()
			await process_frame
			r.cancelar(Vector3(0.2, 0.6, 0))
			r.cancelar()
			_ok("23.1 cancelada una vez (%s)" % rot, _cont["can"] == 1 and _cont["act"] == 0 and r.estado == "cancelada")
			_ok("23.2 trozos y chispazo según el interruptor (%s)" % rot, (r.fragmentos() > 8) == frag and (r.get_node_or_null("Chispazo") != null) == frag, "(%d trozos)" % r.fragmentos())
			await _esperar(RunaSuelo3D.T_ROMPE + 0.1)
			_ok("23.3 la runa rota se libera (%s)" % rot, not _vivo(r))
	RunaSuelo3D.HOJAS_AL_ACTIVAR = true
	RunaSuelo3D.ROTURA_FRAGMENTOS = true
	await _nuevo_caso()
	var b := EscudoBurbujaVfx.new()
	_raiz.add_child(b)
	b.montar(0.95)
	await _esperar(0.5)
	b.poner_vida(0.5)
	b.golpe()
	await _esperar(0.1)
	_ok("24.1 burbuja: 3 hojas a media vida y golpe contado", b.estado_vfx()["hojas"] == 3 and b.golpes_recibidos() == 1 and not b.terminada(), str(b.estado_vfx()))
	b.romper("fuego")
	await _esperar(3.0)
	_ok("24.2 burbuja quemada termina", b.estado == "quemado" and b.terminada(), str(b.estado_vfx()))
