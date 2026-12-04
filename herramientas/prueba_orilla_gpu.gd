extends SceneTree
## Comprobación numérica (sin ventana) de la orilla por shader. Replica en GDScript la fórmula del campo de `agua_orilla_gpu.gdshader` (misma función: núcleo cúbico 4×4
## de radio² `RADIO2_NUEVO`, umbral `UMBRAL_NUEVO`, peso LINEAL entre P0 y P1, recorte contra cerrados y límites) y la compara con el núcleo antiguo (el del modo CPU:
## radio² 1,21, umbral 0,45, peso binario / smoothstep) y con `orilla_dinamica.gd::muestra`.
## Umbrales de la prueba (4/12/2026), todos explícitos:
##   (a) desviación MÁXIMA del contorno respecto al borde real de los trocitos mojados <= DESVIACION_MAX (0,35 u); la media se informa.
##   (b) OBJETIVO_SALTO10 = 0,15 u por paso (10 pasos de 0 a p1): si no se cumple sale un AVISO con la cifra (no cuenta como fallo ni como OK). Lo que sí falla:
##       contorno no monótono, o salto con 200 pasos > 0,05 u (hay cierre topológico), o salto con 10 pasos no menor que la mitad del binario de la CPU.
##   (c) 0 muestras con campo >= 0 dentro de cerrados o fuera del mapa. (d) el centro de un hueco seco de un trocito queda fuera del agua.
##   (e) el campo interpolado entre vértices de la rejilla difiere del exacto menos que la banda de recálculo por fragmento (subdivisión 3 y 1).
const Orilla = preload("res://presentacion/elementos/orilla_dinamica.gd")
const Base = preload("res://presentacion/elementos/base_elementos.gd")
const Calidad = preload("res://nucleo/calidad_elementos.gd")
const RADIO2_NUEVO: float = 2.4
const UMBRAL_NUEVO: float = 0.9392
const RADIO2_VIEJO: float = 1.21
const UMBRAL_VIEJO: float = 0.45
const P0: float = 0.02
const P1: float = 0.08
const PERFIL_ANCHO: float = 0.42
const DESVIACION_MAX: float = 0.35
const OBJETIVO_SALTO10: float = 0.15
var fallos: int = 0
var avisos: int = 0
var comprobaciones: int = 0


func _initialize() -> void:
	call_deferred("ejecutar")


func verificar(si: bool, mensaje: String) -> void:
	comprobaciones += 1
	if not si:
		fallos += 1
		print("FALLO: ", mensaje)


func aviso(mensaje: String) -> void:
	avisos += 1
	print("AVISO: ", mensaje)


## Réplica del shader. suave = 0 peso lineal, 1 smoothstep. Devuelve (valor, grad.x, grad.y).
static func campo_gpu(sim: AguaSim3D, p: Vector2, r2: float = RADIO2_NUEVO, umbral: float = UMBRAL_NUEVO, suave: float = 0.0) -> Vector3:
	var l: float = sim.l
	var q: Vector2 = p / l - Vector2(0.5, 0.5)
	var centro := Vector2i(floori(q.x), floori(q.y))
	var suma: float = 0.0
	var grad := Vector2.ZERO
	for dy in range(-1, 3):
		for dx in range(-1, 3):
			var c: Vector2i = centro + Vector2i(dx, dy)
			if c.x < 0 or c.y < 0 or c.x >= sim.w or c.y >= sim.h: continue
			var i: int = c.y * sim.w + c.x
			if sim.cerrado[i] != 0: continue
			var lineal: float = clampf((sim.prof[i] - P0) / (P1 - P0), 0.0, 1.0)
			var w: float = lerpf(lineal, lineal * lineal * (3.0 - 2.0 * lineal), suave)
			if w <= 0.0: continue
			var d: Vector2 = q - Vector2(c)
			var peso: float = maxf(0.0, 1.0 - d.length_squared() / r2)
			suma += w * peso * peso * peso
			grad += w * d * (-6.0 * peso * peso / (r2 * l))
	var valor: float = suma - umbral
	var cel: Vector2 = p / l
	var celda := Vector2i(floori(cel.x), floori(cel.y))
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var c: Vector2i = celda + Vector2i(dx, dy)
			if c.x < 0 or c.y < 0 or c.x >= sim.w or c.y >= sim.h: continue
			if sim.cerrado[c.y * sim.w + c.x] == 0: continue
			var dif: Vector2 = cel - Vector2(c) - Vector2(0.5, 0.5)
			var dist: Vector2 = dif.abs() - Vector2(0.5, 0.5)
			var recorte: float = maxf(dist.x, dist.y) * 3.0
			if recorte < valor:
				valor = recorte
				grad = Vector2(signf(dif.x), 0.0) * 3.0 / l if dist.x > dist.y else Vector2(0.0, signf(dif.y)) * 3.0 / l
	if cel.x < valor:
		valor = cel.x
		grad = Vector2(1, 0) / l
	if cel.y < valor:
		valor = cel.y
		grad = Vector2(0, 1) / l
	if float(sim.w) - cel.x < valor:
		valor = float(sim.w) - cel.x
		grad = Vector2(-1, 0) / l
	if float(sim.h) - cel.y < valor:
		valor = float(sim.h) - cel.y
		grad = Vector2(0, -1) / l
	return Vector3(valor, grad.x, grad.y)


func campo_viejo(sim: AguaSim3D, p: Vector2) -> Vector3:
	return campo_gpu(sim, p, RADIO2_VIEJO, UMBRAL_VIEJO, 1.0)


func crear_sim(cerradas: Array = []) -> AguaSim3D:
	var sim := AguaSim3D.new()
	sim.configurar(8, 8, 3, 2.3, func(_c: Vector2i) -> float: return 0.0, func(c: Vector2i) -> bool: return cerradas.has(c))
	return sim


func disco(sim: AguaSim3D, centro: Vector2, radio: float, profundidad: float) -> void:
	for y in range(sim.h):
		for x in range(sim.w):
			var i: int = y * sim.w + x
			if sim.cerrado[i] == 0 and Vector2(x + 0.5, y + 0.5).distance_to(centro) <= radio: sim.prof[i] = profundidad


## Distancia (u) de p al borde real de la unión de trocitos mojados (prof >= 0,05).
func dist_borde(sim: AguaSim3D, p: Vector2) -> float:
	var l: float = sim.l
	var cp := Vector2i(floori(p.x / l), floori(p.y / l))
	var mejor: float = 1.0e9
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			var c: Vector2i = cp + Vector2i(dx, dy)
			var m: bool = mojado(sim, c)
			for dir in dirs:
				if m == mojado(sim, c + dir): continue
				var a: Vector2
				var b: Vector2
				if dir.x != 0:
					var x: float = (c.x + (1 if dir.x > 0 else 0)) * l
					a = Vector2(x, c.y * l)
					b = Vector2(x, (c.y + 1) * l)
				else:
					var y: float = (c.y + (1 if dir.y > 0 else 0)) * l
					a = Vector2(c.x * l, y)
					b = Vector2((c.x + 1) * l, y)
				var ab: Vector2 = b - a
				var tt: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
				mejor = minf(mejor, (a + ab * tt).distance_to(p))
	return mejor


func mojado(sim: AguaSim3D, c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= sim.w or c.y >= sim.h: return false
	return sim.prof[c.y * sim.w + c.x] >= 0.05


## Desviación (media, máxima) del contorno de `f` respecto al borde real, en 72 rayos desde `origen`.
func desviacion(sim: AguaSim3D, f: Callable, origen: Vector2) -> Vector2:
	var suma: float = 0.0
	var mx: float = 0.0
	var n: int = 0
	for k in range(72):
		var ang: float = TAU * k / 72.0
		var dir := Vector2(cos(ang), sin(ang))
		var r: float = radio_contorno(f, origen, dir)
		if r < 0.0: continue
		var d: float = dist_borde(sim, origen + dir * r)
		suma += d
		mx = maxf(mx, d)
		n += 1
	return Vector2(suma / maxi(n, 1), mx)


## Distancia desde `origen` en la dirección `dir` hasta el primer cambio de signo del campo (-1 si el origen ya está fuera).
func radio_contorno(f: Callable, origen: Vector2, dir: Vector2, rmax: float = 12.0) -> float:
	if float(f.call(origen).x) < 0.0: return -1.0
	var r: float = 0.0
	while r < rmax and float(f.call(origen + dir * (r + 0.01)).x) >= 0.0: r += 0.01
	var a: float = r
	var b: float = r + 0.01
	for k in range(30):
		var m: float = (a + b) * 0.5
		if float(f.call(origen + dir * m).x) >= 0.0: a = m
		else: b = m
	return a


func ejecutar() -> void:
	var f_cpu_de := func(sim: AguaSim3D) -> Callable: return func(p: Vector2) -> Vector3: return Orilla.muestra(sim, p)
	var f_nuevo_de := func(sim: AguaSim3D) -> Callable: return func(p: Vector2) -> Vector3: return campo_gpu(sim, p)
	var f_viejo_de := func(sim: AguaSim3D) -> Callable: return func(p: Vector2) -> Vector3: return campo_viejo(sim, p)

	# (a) redondez: desviación del contorno respecto al borde real de los trocitos mojados, núcleo antiguo frente al nuevo.
	var sim := crear_sim([Vector2i(5, 3)])
	disco(sim, Vector2(12, 12), 4.5, 0.3)             # disco de 9 trocitos de diámetro (3 casillas)
	var origen := Vector2(12, 12) * sim.l
	var d_viejo: Vector2 = desviacion(sim, f_viejo_de.call(sim), origen)
	var d_nuevo: Vector2 = desviacion(sim, f_nuevo_de.call(sim), origen)
	var d_cpu: Vector2 = desviacion(sim, f_cpu_de.call(sim), origen)
	print("(a) disco de 3 casillas — desviación del contorno al borde real (media / máx, u): antiguo %.3f / %.3f · nuevo %.3f / %.3f · CPU orilla_dinamica %.3f / %.3f" % [d_viejo.x, d_viejo.y, d_nuevo.x, d_nuevo.y, d_cpu.x, d_cpu.y])
	var sim_x := crear_sim()
	for anillo in [[3.4, 0.03], [2.8, 0.03], [2.2, 0.03], [1.6, 0.03], [1.0, 0.03]]:
		sim_x.anadir(Vector3(6.2, 0, 6.9), PI * anillo[0] * anillo[0] * anillo[1], anillo[0])    # la forma «en cruz» de los anillos de la captura
	var o_x := Vector2(6.2, 6.9)
	var x_viejo: Vector2 = desviacion(sim_x, f_viejo_de.call(sim_x), o_x)
	var x_nuevo: Vector2 = desviacion(sim_x, f_nuevo_de.call(sim_x), o_x)
	print("(a) charco en cruz (anillos) — media / máx: antiguo %.3f / %.3f · nuevo %.3f / %.3f" % [x_viejo.x, x_viejo.y, x_nuevo.x, x_nuevo.y])
	verificar(d_nuevo.y <= DESVIACION_MAX and x_nuevo.y <= DESVIACION_MAX, "(a) el contorno nuevo no se separa más de %.2f u del borde real (disco %.3f, cruz %.3f)" % [DESVIACION_MAX, d_nuevo.y, x_nuevo.y])

	# (b) sube la profundidad de la columna de trocitos de borde de 0 a P1 en 10 y en 200 pasos.
	var sim_c := crear_sim()
	for y in range(9, 15):
		for x in range(6, 16): sim_c.prof[y * sim_c.w + x] = 0.4
	var origen_c := Vector2(10.5, 12.0) * sim_c.l
	var resultados: Dictionary = {}
	for nombre in ["nuevo", "viejo", "cpu"]:
		var f: Callable = (f_nuevo_de if nombre == "nuevo" else (f_viejo_de if nombre == "viejo" else f_cpu_de)).call(sim_c)
		for pasos in [10, 200]:
			var prev: float = -1.0
			var mayor: float = 0.0
			var monotona: bool = true
			var primero: float = 0.0
			var ultimo: float = 0.0
			for k in range(pasos + 1):
				for y in range(9, 15): sim_c.prof[y * sim_c.w + 16] = P1 * k / float(pasos)
				var r: float = radio_contorno(f, origen_c, Vector2.RIGHT)
				if k == 0: primero = r
				ultimo = r
				if prev >= 0.0:
					if r < prev - 0.0001: monotona = false
					mayor = maxf(mayor, absf(r - prev))
				prev = r
			resultados["%s_%d" % [nombre, pasos]] = {"salto": mayor, "monotona": monotona, "total": ultimo - primero}
	print("(b) salto máximo del contorno por paso (u) — con 10 pasos: nuevo %.4f, antiguo %.4f, CPU binario %.4f · con 200 pasos: nuevo %.4f, antiguo %.4f, CPU %.4f · desplazamiento total nuevo %.3f" % [resultados["nuevo_10"].salto, resultados["viejo_10"].salto, resultados["cpu_10"].salto, resultados["nuevo_200"].salto, resultados["viejo_200"].salto, resultados["cpu_200"].salto, resultados["nuevo_10"].total])
	verificar(resultados["nuevo_10"].monotona and resultados["nuevo_200"].monotona, "(b) el contorno nuevo avanza de forma monótona")
	verificar(resultados["nuevo_200"].salto <= 0.05, "(b) con 200 pasos no hay cierre topológico: salto máximo %.4f <= 0,05 u" % resultados["nuevo_200"].salto)
	verificar(resultados["nuevo_10"].salto < resultados["cpu_10"].salto * 0.5, "(b) con 10 pasos el salto es menos de la mitad del binario de la CPU (%.4f frente a %.4f)" % [resultados["nuevo_10"].salto, resultados["cpu_10"].salto])
	if resultados["nuevo_10"].salto <= OBJETIVO_SALTO10:
		print("(b) OBJETIVO CUMPLIDO: salto con 10 pasos %.4f u <= %.2f u" % [resultados["nuevo_10"].salto, OBJETIVO_SALTO10])
	else:
		aviso("(b) objetivo de %.2f u por paso (10 pasos) NO cumplido: %.4f u" % [OBJETIVO_SALTO10, resultados["nuevo_10"].salto])

	# (c) nunca campo >= 0 dentro de un trocito cerrado ni fuera del mapa.
	var sim_d := crear_sim([Vector2i(2, 2), Vector2i(5, 4), Vector2i(3, 2)])
	for i in range(sim_d.w * sim_d.h): sim_d.prof[i] = 0.5
	var malos: int = 0
	var muestras_c: int = 0
	var paso: float = 0.043
	var ancho: float = sim_d.w * sim_d.l
	var alto: float = sim_d.h * sim_d.l
	var yy: float = -1.7
	while yy < alto + 1.7:
		var xx: float = -1.7
		while xx < ancho + 1.7:
			var p := Vector2(xx + 0.00137, yy + 0.00091)
			var cx: int = floori(p.x / sim_d.l)
			var cy: int = floori(p.y / sim_d.l)
			var fuera: bool = cx < 0 or cy < 0 or cx >= sim_d.w or cy >= sim_d.h
			var cerrado: bool = (not fuera) and sim_d.cerrado[cy * sim_d.w + cx] != 0
			if fuera or cerrado:
				muestras_c += 1
				if campo_gpu(sim_d, p).x >= 0.0: malos += 1
			xx += paso
		yy += paso
	print("(c) %d muestras en cajas cerradas y fuera del mapa; con campo >= 0: %d" % [muestras_c, malos])
	verificar(muestras_c > 2000 and malos == 0, "(c) sin agua dentro de cerrados ni fuera del mapa")

	# (d) hueco seco de un trocito rodeado de agua.
	var sim_e := crear_sim()
	for i in range(sim_e.w * sim_e.h): sim_e.prof[i] = 0.5
	var hueco := Vector2i(12, 12)
	sim_e.prof[hueco.y * sim_e.w + hueco.x] = 0.0
	var centro_h := (Vector2(hueco) + Vector2(0.5, 0.5)) * sim_e.l
	var vg: float = campo_gpu(sim_e, centro_h).x
	print("(d) campo en el centro del hueco seco: nuevo %.4f, antiguo %.4f, CPU %.4f" % [vg, campo_viejo(sim_e, centro_h).x, Orilla.muestra(sim_e, centro_h).x])
	verificar(vg < 0.0, "(d) el centro del hueco seco queda fuera del agua (núcleo nuevo, %.4f)" % vg)

	# (e) el campo interpolado entre vértices de la rejilla frente al exacto: tiene que quedar dentro de la banda de recálculo por fragmento.
	for sub in [3, 1]:
		var banda: float = minf(2.0, 0.45 * 9.0 / float(sub * sub))
		var peor: float = 0.0
		var paso_v: float = sim.l / sub
		for fila in range(0, 24 * sub):
			var py: float = (3.0 + fila / float(sub)) * sim.l
			for k in range(0, 24 * sub):
				var x0: float = (3.0 + k / float(sub)) * sim.l
				var c0: float = campo_gpu(sim, Vector2(x0, py)).x
				var c1: float = campo_gpu(sim, Vector2(x0 + paso_v, py)).x
				var cm: float = campo_gpu(sim, Vector2(x0 + paso_v * 0.5, py)).x
				if cm > -1.0 and cm < 1.3:
					peor = maxf(peor, absf(cm - 0.5 * (c0 + c1)))
		print("(e) subdivisión %d: error máximo del campo interpolado a mitad de celda = %.4f (banda de recálculo %.2f)" % [sub, peor, banda])
		verificar(peor < banda, "(e) subdivisión %d: el error de interpolar el campo (%.4f) cabe en la banda (%.2f)" % [sub, peor, banda])

	# (f) vida de las rejillas fijas en AguaBase3D: se crean solo donde hay agua (más el halo), se sueltan al secarse, el conmutador CPU↔GPU las reparte bien y la calidad cambia su subdivisión.
	var sim_f := AguaSim3D.new()
	sim_f.configurar(7, 7, 1, 1.0, func(_c: Vector2i) -> float: return 0.0, func(c: Vector2i) -> bool: return c == Vector2i(1, 5))
	sim_f.llenar_casilla(Vector2i(3, 3), 0.5)
	var agua := Base.crear_agua()
	agua.orilla_gpu = true
	root.add_child(agua)
	agua.enlazar(sim_f)
	agua.set_process(false)
	agua._leer(false)
	for i in range(12): agua.gestor.procesar(0.1)
	verificar(agua.orilla_gpu and agua._gpu(), "(f) el modo GPU está activo")
	verificar(agua.tops_gpu.size() == 4 and agua.tops_gpu.has(Vector2i(3, 3)) and agua.tops_gpu.has(Vector2i(0, 0)) and not agua.tops_gpu.has(Vector2i(6, 6)), "(f) rejillas solo en la región mojada y su halo (%s)" % str(agua.tops_gpu.keys()))
	verificar(agua.parches.size() == 1, "(f) un solo faldón lateral (%d)" % agua.parches.size())
	verificar(agua._cerrado_tex != null and agua._cerrado_tex.get_width() == 7, "(f) la máscara de cerrados está subida")
	var nodo_top: MeshInstance3D = agua.tops_gpu[Vector2i(3, 3)]
	verificar(nodo_top.mesh.surface_get_array_len(0) == 100 and nodo_top.visible, "(f) rejilla de una región con calidad alta (subdivisión 3) = 10×10 vértices")
	verificar(agua._mapa_regiones.get_pixel(1, 1).r > 0.5 and agua._mapa_regiones.get_pixel(2, 2).r < 0.5, "(f) el mapa de regiones marca las que tienen rejilla")
	verificar(is_equal_approx(float(agua._material_redondo.get_shader_parameter("orilla_banda_fuera")), 0.45), "(f) banda de recálculo fuera del agua 0,45 con subdivisión 3")
	Calidad.elegir("bajo")
	agua._process(0.0)
	verificar(agua.tops_gpu[Vector2i(3, 3)].mesh.surface_get_array_len(0) == 16, "(f) con calidad baja vuelve a 16")
	verificar(is_equal_approx(float(agua._material_redondo.get_shader_parameter("orilla_banda_fuera")), 2.0), "(f) y la banda de recálculo pasa a 2,0 (subdivisión 1)")
	Calidad.elegir("alto")
	agua._process(0.0)
	agua.orilla_gpu = false
	for i in range(12): agua.gestor.procesar(0.1)
	verificar(agua.tops_gpu.is_empty() and agua.parches.size() == 1 and agua.mallas_superficie > 0, "(f) al volver a CPU no quedan rejillas y se reconstruye el contorno por la cola")
	verificar(agua.parches[Vector2i(3, 3)][0] != null, "(f) en CPU el parche vuelve a tener su malla de superficie")
	agua.orilla_gpu = true
	for i in range(12): agua.gestor.procesar(0.1)
	verificar(agua.tops_gpu.size() == 4, "(f) al volver a GPU reaparecen las 4 rejillas")
	var libres_antes: int = agua.fondo.libres.size()
	for i in range(sim_f.w * sim_f.h): sim_f.prof[i] = 0.0
	for i in range(4): agua._process(1.0)
	verificar(agua.tops_gpu.is_empty() and agua.parches.is_empty(), "(f) al secarse se sueltan las rejillas y los faldones (quedan %d / %d)" % [agua.tops_gpu.size(), agua.parches.size()])
	verificar(agua.fondo.libres.size() > libres_antes and agua._mapa_regiones.get_pixel(1, 1).r < 0.5, "(f) los nodos vuelven al fondo y el mapa de regiones se vacía")
	agua.free()

	print("Orilla por shader: ", comprobaciones, " comprobaciones, ", avisos, " AVISOS. TOTAL DE FALLOS: ", fallos)
	quit(1 if fallos > 0 else 0)
