extends "res://presentacion/agua_render_3d.gd"
## Conserva el shader oficial de color, flujo, hielo y refracción; cambia
## la alimentación de texturas y la geometría por regiones con presupuesto común.
const Orilla = preload("res://presentacion/elementos/orilla_dinamica.gd")
const Calidad = preload("res://nucleo/calidad_elementos.gd")
const Presupuesto = preload("res://presentacion/elementos/presupuesto_elementos.gd")
const Fondo = preload("res://presentacion/elementos/fondo_mallas.gd")
const SH_BASE = preload("res://presentacion/elementos/agua_base.gdshader")
const SH_REDONDO = preload("res://presentacion/elementos/agua_redonda.gdshader")
const SH_ORILLA_GPU = preload("res://presentacion/elementos/agua_orilla_gpu.gdshader")
const REGION: int = 3
## Orilla por shader (3/12/2026): profundidades (u) entre las que el peso de un trocito en el campo de cobertura sube de 0 a 1, y s que una región tarda en soltarse al secarse.
const ORILLA_P0: float = 0.02
const ORILLA_P1: float = 0.08
const SECO_SOLTAR_S: float = 2.0
var subidas: int = 0
var bytes_subidos: int = 0
var reconstrucciones: int = 0
var lecturas_banco: int = 0
var cpu_acumulada_us: int = 0
var fondo = Fondo.new()
var gestor: Node
var _material_redondo: ShaderMaterial
var _lista_uniformes: Array = []
var _mapa_regiones: Image
var _textura_regiones: ImageTexture
var _revision_calidad: int = -1
var redondear: bool = true
var presupuesto: int = 3
var firmas: Dictionary = {}
var _par_llave: Array = []                  ## lo que leyó la última pasada de `_reconstruir_paredes` (ver allí)
var _par_prof := PackedFloat32Array()
var _par_cerrado := PackedByteArray()
var _par_suelo := PackedFloat32Array()
var _par_helado := PackedByteArray()
var _par_topes := PackedFloat32Array()
var pendientes: Array[Vector2i] = []
var parches: Dictionary = {}
var firmas_contorno: Dictionary = {}
var mallas_superficie: int = 0
var ultimos_bytes := PackedByteArray()
var cambios_detectados: int = 0
var coste_geometria_us: int = 0
## true = el contorno de la orilla se calcula en el shader sobre una malla fija por región (agua_orilla_gpu.gdshader); false = se triangula en CPU (orilla_dinamica.gd), como antes.
## Su valor por defecto lo lee de `Calidad.orilla_gpu` (`-- orilla-cpu` lo apaga). Solo vale con `redondear`.
var orilla_gpu: bool = Calidad.orilla_en_gpu():
	set(v):
		if v == orilla_gpu: return
		orilla_gpu = v
		_cambiar_modo_orilla()
var tops_gpu: Dictionary = {}              ## Vector2i región -> MeshInstance3D con la rejilla fija de su superficie (solo modo GPU)
var coste_contorno_us: int = 0              ## de `coste_geometria_us`, lo que cuesta triangular el contorno en CPU (modo orilla_gpu = false)
var coste_paredes_us: int = 0               ## y lo que cuesta el faldón lateral (igual en los dos modos)
var _hash_pared: Dictionary = {}            ## Vector2i región -> firma de la malla del faldón que lleva su nodo (solo modo GPU)
var _hash_pared_actual: int = 0
var paredes_sin_cambio: int = 0             ## veces que la cola se saltó copiar un faldón idéntico (modo GPU)
var coste_pared_calculo_us: int = 0        ## de `coste_paredes_us`, lo que cuesta calcular la malla del faldón (el resto es copiarla al nodo)
var coste_orilla_gpu_us: int = 0          ## CPU que cuesta mantener las rejillas fijas (crear, soltar, marcar regiones); ya está incluido en `cpu_acumulada_us`
var parches_gpu_creados: int = 0
var parches_gpu_soltados: int = 0
var _seco_desde: Dictionary = {}
var _mallas_gpu: Dictionary = {}
var _cerrado_tex: ImageTexture
var _cerrado_prev := PackedByteArray()
var _regiones_sucias: bool = false


func enlazar(p_sim: AguaSim3D) -> void:
	if is_instance_valid(gestor): gestor.cancelar(self)
	for nodos in parches.values():
		for nodo in nodos: fondo.soltar(nodo)
	parches.clear()
	_hash_pared.clear()
	_soltar_tops_gpu()
	firmas.clear()
	firmas_contorno.clear()
	pendientes.clear()
	if _gpu():
		# La primera lectura de `super.enlazar` no debe crear rejillas con el material y el mapa de regiones de la vinculación anterior.
		_material_redondo = null
		_mapa_regiones = null
	if gestor == null and is_inside_tree(): gestor = Presupuesto.obtener(self)
	super.enlazar(p_sim)
	if sim==null or sim.w<=0 or sim.h<=0: return
	_mat.shader = SH_BASE
	_material_redondo = _mat.duplicate() as ShaderMaterial
	_material_redondo.shader = SH_ORILLA_GPU if _gpu() else SH_REDONDO
	_material_redondo.set_shader_parameter("ruido_orilla", 0.0)
	_lista_uniformes = SH_BASE.get_shader_uniform_list()
	_mapa_regiones = Image.create(ceili(float(sim.w) / REGION), ceili(float(sim.h) / REGION), false, Image.FORMAT_R8)
	_mapa_regiones.fill(Color.BLACK)
	_textura_regiones = ImageTexture.create_from_image(_mapa_regiones)
	_mat.set_shader_parameter("regiones_listas", _textura_regiones)
	_mat.set_shader_parameter("tam_regiones", Vector2(_mapa_regiones.get_size()))
	_mat.set_shader_parameter("celdas_sim", Vector2(sim.w, sim.h))
	_mat.set_shader_parameter("descartar_regiones", redondear)
	_sincronizar_material()
	_revision_calidad = Calidad.revision
	_cerrado_tex = null
	_cerrado_prev = PackedByteArray()
	_mallas_gpu.clear()
	if _gpu():
		_preparar_material_gpu()
		_reconstruir_paredes()
		_pedir_pendientes()


func _process(delta: float) -> void:
	if _revision_calidad != Calidad.revision:
		firmas_contorno.clear()
		firmas.clear()
		_revision_calidad = Calidad.revision
		_recalidad_gpu()
	super._process(delta)
	if _material_redondo != null:
		for nombre in ["mezcla", "reloj", "hielo_activo"]:
			_material_redondo.set_shader_parameter(nombre, _mat.get_shader_parameter(nombre))


func _exit_tree() -> void:
	if is_instance_valid(gestor): gestor.cancelar(self)


func ajustar(nombre: String, valor: Variant) -> void:
	super.ajustar(nombre, valor)
	if _material_redondo != null: _material_redondo.set_shader_parameter(nombre, valor)


func _sincronizar_material() -> void:
	if _material_redondo == null: return
	_material_redondo.render_priority=_mat.render_priority
	for uniforme in _lista_uniformes:
		var n: String = uniforme.name
		if n in ["descartar_regiones", "regiones_listas", "ruido_orilla"]: continue
		_material_redondo.set_shader_parameter(n, _mat.get_shader_parameter(n))


func _leer(primera: bool) -> void:
	var inicio: int = Time.get_ticks_usec()
	var img: Image = sim.imagen()
	var datos: PackedByteArray = img.get_data()
	if _tex_b == null or primera or _tex_b.get_width() != img.get_width() or _tex_b.get_height() != img.get_height():
		_tex_a = ImageTexture.create_from_image(img)
		_tex_b = ImageTexture.create_from_image(img)
		subidas += 2
		bytes_subidos += datos.size() * 2
	elif datos != ultimos_bytes:
		var anterior: ImageTexture = _tex_a
		_tex_a = _tex_b
		_tex_b = anterior
		_tex_b.update(img)
		subidas += 1
		bytes_subidos += datos.size()
	else:
		# Al quedar estable no repetir la transición anterior indefinidamente.
		_mat.set_shader_parameter("datos_a", _tex_b)
		_mat.set_shader_parameter("datos_b", _tex_b)
		_finalizar_lectura(primera)
		lecturas_banco += 1
		cpu_acumulada_us += Time.get_ticks_usec() - inicio
		return
	ultimos_bytes = datos
	_img_b = img
	_mat.set_shader_parameter("datos_a", _tex_a)
	_mat.set_shader_parameter("datos_b", _tex_b)
	_mat.set_shader_parameter("mezcla", 1.0 if primera else 0.0)
	_mat.set_shader_parameter("lado_trocito", sim.l)
	# Estos consumidores guardan una referencia a la textura, no al nombre B.
	_aplicar_lecho()
	_finalizar_lectura(primera)
	lecturas_banco += 1
	cpu_acumulada_us += Time.get_ticks_usec() - inicio


func _finalizar_lectura(primera: bool) -> void:
	_leer_hielo(primera)
	_actualizar_cauce()
	_lecturas += 1
	if _lecturas % 4 == 0:
		_buscar_caidas()
	if _gpu(): _subir_cerrado()
	_reconstruir_paredes()
	_sincronizar_material()
	_pedir_pendientes()


func _pedir_pendientes() -> void:
	if gestor != null:
		for clave in pendientes:
			gestor.pedir(self, "agua_%s" % clave, _procesar_region.bind(clave), 1.0)
		pendientes.clear()


func _reconstruir_paredes() -> void:
	if sim == null:
		return
	if _paredes != null:
		_paredes.mesh = null
	var gpu: bool = _gpu()
	var zona := Rect2i()
	if gpu:
		_actualizar_tops_gpu()
		_soltar_laterales_secos()
		# Fuera de la caja de trabajo de la simulación todo está seco: no recorrer el mapa entero.
		zona = sim.caja_trabajo().grow(REGION)
	# 6/12 (optimización): las firmas de las regiones solo leen esto. Si nada ha cambiado desde la última pasada, ninguna firma puede cambiar y no se
	# recorre nada (recorrerlas costaba de 1 a 11 ms en cada lectura, 12 veces por segundo, también con el agua quieta).
	var llave: Array = [sim.get_instance_id(), sim.w, sim.h, gpu, redondear, profundidad_minima, zona, firmas.size(), parches.size()]
	var igual: bool = llave == _par_llave and sim.prof == _par_prof and sim.cerrado == _par_cerrado and sim.suelo == _par_suelo \
			and sim.helado == _par_helado and _topes_cpu == _par_topes
	if igual and not AguaSim3D.COMPROBAR_IMAGEN:
		return
	var antes_cambios: int = cambios_detectados
	# 13/12 (atajos de la lectura, ver AguaRender3D.ATAJOS_LECTURA): la firma de una región solo lee sus trocitos, dos de margen y los vecinos de
	# estos (tres en total). Con la misma llave que la última pasada, solo pueden cambiar las regiones que tienen a tres trocitos o menos uno
	# distinto: se revisan esas y no las ~4.000 de la caja.
	var n_celdas: int = sim.w * sim.h
	# No hace falta la misma `zona` (fuera de ella todo está seco) ni el mismo número de parches (un parche nuevo es de una región ya firmada);
	# sí que no se haya borrado ninguna firma por fuera (cambio de calidad, región soltada): entonces, pasada entera.
	var parcial: bool = ATAJOS_LECTURA and not igual and _par_llave.size() == llave.size() and llave.slice(0, 6) == _par_llave.slice(0, 6) \
			and firmas.size() >= int(_par_llave[7]) and _par_prof.size() == n_celdas and _par_cerrado.size() == n_celdas \
			and _par_suelo.size() == n_celdas and _par_helado.size() == n_celdas and _topes_cpu.size() == _par_topes.size()
	if parcial:
		var tocadas: Dictionary = {}
		for lista: PackedInt32Array in [indices_distintos(sim.prof, _par_prof, sim.w), indices_distintos(sim.cerrado, _par_cerrado, sim.w),
				indices_distintos(sim.suelo, _par_suelo, sim.w), indices_distintos(sim.helado, _par_helado, sim.w), indices_distintos(_topes_cpu, _par_topes, sim.w)]:
			for i in lista:
				var px: int = i % sim.w
				var py: int = i / sim.w
				for ry in range(maxi(0, py - 3) / REGION, mini(sim.h - 1, py + 3) / REGION + 1):
					for rx in range(maxi(0, px - 3) / REGION, mini(sim.w - 1, px + 3) / REGION + 1):
						tocadas[Vector2i(rx * REGION, ry * REGION)] = true
		var orden: Array = tocadas.keys()
		orden.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return p.y < q.y or (p.y == q.y and p.x < q.x))      # el mismo orden que la pasada entera
		for clave: Vector2i in orden:
			_revisar_firma(clave, gpu, zona)
	if not parcial or comprobar_atajos:
		var antes_entera: int = cambios_detectados
		for y in range(0, sim.h, REGION):
			for x in range(0, sim.w, REGION):
				_revisar_firma(Vector2i(x, y), gpu, zona)
		if parcial and cambios_detectados != antes_entera:
			fallos_atajos += 1
			push_error("AguaBase3D._reconstruir_paredes: la pasada entera ha cambiado %d firmas que el atajo del 13/12 no vio" % (cambios_detectados - antes_entera))
	if igual and cambios_detectados != antes_cambios:
		push_error("AguaBase3D._reconstruir_paredes: con las entradas iguales han cambiado %d firmas (el atajo del 6/12 no vale)" % (cambios_detectados - antes_cambios))
	_par_llave = [sim.get_instance_id(), sim.w, sim.h, gpu, redondear, profundidad_minima, zona, firmas.size(), parches.size()]
	_par_prof = sim.prof.duplicate()
	_par_cerrado = sim.cerrado.duplicate()
	_par_suelo = sim.suelo.duplicate()
	_par_helado = sim.helado.duplicate()
	_par_topes = _topes_cpu.duplicate()


## Mira si la firma de una región ha cambiado y, si es así, la deja pendiente de rehacer su faldón.
func _revisar_firma(clave: Vector2i, gpu: bool, zona: Rect2i) -> void:
	var rect := Rect2i(clave.x, clave.y, mini(REGION, sim.w - clave.x), mini(REGION, sim.h - clave.y))
	if gpu and not parches.has(clave) and not zona.intersects(rect): return
	# Un mapa grande suele tener pocas regiones mojadas. No crear nodos
	# ni trabajos para miles de regiones de terreno seco.
	if not parches.has(clave):
		var mojada: bool = false
		for yy in range(rect.position.y,rect.end.y):
			for xx in range(rect.position.x,rect.end.x):
				var i: int = yy*sim.w+xx
				if sim.cerrado[i]==0 and sim.prof[i]>=profundidad_minima: mojada=true
		if not mojada: return
	var firma: int = _firma(rect.grow(2).intersection(Rect2i(0, 0, sim.w, sim.h)))
	if not firmas.has(clave) or int(firmas[clave]) != firma:
		firmas[clave] = firma
		cambios_detectados += 1
		if not pendientes.has(clave):
			pendientes.append(clave)


func _firma(rect: Rect2i) -> int:
	var datos := PackedFloat32Array()
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var i: int = y * sim.w + x
			var mojada: bool = sim.prof[i]>=profundidad_minima and sim.cerrado[i]==0
			datos.append(1.0 if mojada else 0.0)
			# El nivel de la superficie ya viaja por textura. Solo las paredes
			# necesitan geometría por altura, con tolerancia visual de 0,02 u.
			var pared: bool = not redondear
			if mojada:
				for k in range(4):
					var j: int = sim.vecinos[i*4+k]
					if j>=0 and sim.cerrado[j]!=0: pared=true
			if pared: datos.append(snappedf(sim.prof[i],0.02))
			datos.append(sim.suelo[i])
			datos.append(float(sim.cerrado[i]) + float(sim.helado[i]) * 2.0)
			if _topes_cpu.size() == sim.w * sim.h:
				datos.append(_topes_cpu[i])
	return hash(datos)


func _procesar_region(clave: Vector2i) -> void:
	var inicio: int = Time.get_ticks_usec()
	var rect := Rect2i(clave.x, clave.y, mini(REGION, sim.w - clave.x), mini(REGION, sim.h - clave.y))
	var gpu: bool = _gpu()
	if gpu and not parches.has(clave) and not _region_mojada(rect): return
	if not parches.has(clave):
		# En modo GPU la superficie vive en `tops_gpu` (rejilla fija); aquí solo el faldón lateral.
		var top: MeshInstance3D = null if gpu else fondo.tomar(self)
		var lateral: MeshInstance3D = fondo.tomar(self)
		parches[clave] = [top, lateral]
	var nodos: Array = parches[clave]
	var inicio_contorno: int = Time.get_ticks_usec()
	if redondear and not gpu:
		var mascara := PackedByteArray()
		var halo: Rect2i = rect.grow(2).intersection(Rect2i(0,0,sim.w,sim.h))
		for y in range(halo.position.y,halo.end.y):
			for x in range(halo.position.x,halo.end.x):
				var i: int = y*sim.w+x
				mascara.append(2 if sim.cerrado[i]!=0 else (1 if sim.prof[i]>=profundidad_minima else 0))
		var firma_contorno: int = hash(mascara)
		# Las alturas viven en las texturas interpoladas: una subida de nivel
		# que no mueve el contorno no necesita volver a triangular la orilla.
		if not firmas_contorno.has(clave) or int(firmas_contorno[clave])!=firma_contorno:
			var m: ArrayMesh = Orilla.crear(sim, rect, int(Calidad.valores().subdivision), nodos[0].mesh)
			nodos[0].visible = m.get_surface_count() > 0
			nodos[0].material_override = _material_redondo
			firmas_contorno[clave]=firma_contorno
			mallas_superficie+=1
			if _mapa_regiones != null:
				_mapa_regiones.set_pixel(clave.x / REGION, clave.y / REGION, Color.WHITE)
				_textura_regiones.update(_mapa_regiones)
	coste_contorno_us += Time.get_ticks_usec() - inicio_contorno
	var inicio_pared: int = Time.get_ticks_usec()
	var malla_pared: ArrayMesh = _pared_region(rect)
	coste_pared_calculo_us += Time.get_ticks_usec() - inicio_pared
	# En modo GPU, un faldón vacío sobre un nodo ya vacío no necesita copiar nada (limpiar una ArrayMesh ya dibujada cuesta ~3 ms).
	# Copiar una ArrayMesh ya dibujada a un nodo cuesta varios ms: en modo GPU (donde la cola ya no se frena con la triangulación del contorno) solo se copia si el faldón ha cambiado de verdad.
	var malla_actual: ArrayMesh = nodos[1].mesh as ArrayMesh
	var igual: bool = gpu and malla_actual != null and _hash_pared.get(clave, -1) == _hash_pared_actual \
			and malla_actual.get_surface_count() == malla_pared.get_surface_count()
	if not igual:
		if gpu:
			# `fondo.poner` copia leyendo de vuelta las matrices de la malla ya subida a la tarjeta (varios ms por llamada): el nodo toma directamente la malla nueva.
			nodos[1].mesh = malla_pared
		else:
			fondo.poner(nodos[1], malla_pared)
		_hash_pared[clave] = _hash_pared_actual
	else:
		paredes_sin_cambio += 1
	nodos[1].material_override = _mat_pared
	reconstrucciones += 1
	coste_paredes_us += Time.get_ticks_usec() - inicio_pared
	coste_geometria_us += Time.get_ticks_usec() - inicio


## --- Orilla por shader (3/12/2026) ---
## Una rejilla regular fija por región (la misma ArrayMesh para todas las del mismo tamaño, colocada con la transformación del nodo) que NO se retriangula nunca: el contorno lo
## calcula `agua_orilla_gpu.gdshader`. Hay rejilla en las regiones con algún trocito con agua (peso > 0 en el campo) a menos de un trocito de su borde, que es lo que alcanza el contorno.
## Las regiones secas no tienen nodo; las que llevan SECO_SOLTAR_S segundos sin agua se sueltan al fondo.
var _seco_lateral: Dictionary = {}


func _gpu() -> bool:
	return orilla_gpu and redondear


func _region_mojada(rect: Rect2i) -> bool:
	for yy in range(rect.position.y, rect.end.y):
		for xx in range(rect.position.x, rect.end.x):
			var i: int = yy * sim.w + xx
			if sim.cerrado[i] == 0 and sim.prof[i] >= profundidad_minima: return true
	return false


func _preparar_material_gpu() -> void:
	if _material_redondo == null: return
	_subir_cerrado()
	_material_redondo.set_shader_parameter("orilla_p0", ORILLA_P0)
	_material_redondo.set_shader_parameter("orilla_p1", ORILLA_P1)
	_ajustar_banda_gpu()


## La banda de recálculo por fragmento, por fuera del contorno, tiene que cubrir el error de interpolar el campo en una celda de la rejilla (crece con el cuadrado del lado de celda: 0,45 con subdivisión 3; el error medido a mitad de celda es 0,23).
func _ajustar_banda_gpu() -> void:
	if _material_redondo == null: return
	var sub: int = maxi(1, int(Calidad.valores().subdivision))
	_material_redondo.set_shader_parameter("orilla_banda_fuera", minf(2.0, 0.45 * 9.0 / float(sub * sub)))


## Máscara R8 de trocitos cerrados para el shader. Solo se sube cuando cambia.
func _subir_cerrado() -> void:
	if sim == null or sim.cerrado.size() != sim.w * sim.h: return
	if _cerrado_tex != null and sim.cerrado == _cerrado_prev: return
	var img := Image.create_from_data(sim.w, sim.h, false, Image.FORMAT_R8, sim.cerrado)
	if _cerrado_tex == null or _cerrado_tex.get_width() != sim.w or _cerrado_tex.get_height() != sim.h:
		_cerrado_tex = ImageTexture.create_from_image(img)
	else:
		_cerrado_tex.update(img)
	# 15/12 (Pablo: «la tinaja no llena un cauce que llega al canal»): COPIA. Los arrays empaquetados se asignan por referencia: sin `duplicate()` esto era el mismo array que
	# `sim.cerrado`, la comparación de arriba salía siempre igual y el mapa no se volvía a subir. Un cauce que se abre después (el canal de una tinaja) seguía cerrado para el shader
	# y su agua se descartaba: el canal se veía seco con 0,4 u de agua dentro.
	_cerrado_prev = sim.cerrado.duplicate()
	if _material_redondo != null: _material_redondo.set_shader_parameter("cerrado_mapa", _cerrado_tex)


func _tam_region(clave: Vector2i) -> Vector2i:
	return Vector2i(mini(REGION, sim.w - clave.x), mini(REGION, sim.h - clave.y))


func _malla_region_gpu(tam: Vector2i) -> ArrayMesh:
	var sub: int = maxi(1, int(Calidad.valores().subdivision))
	var llave := Vector3i(tam.x, tam.y, sub)
	if _mallas_gpu.has(llave): return _mallas_gpu[llave]
	var paso: float = sim.l / sub
	var nvx: int = tam.x * sub + 1
	var nvy: int = tam.y * sub + 1
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	v.resize(nvx * nvy)
	n.resize(nvx * nvy)
	for y in range(nvy):
		for x in range(nvx):
			v[y * nvx + x] = Vector3(x * paso, 0.0, y * paso)
			n[y * nvx + x] = Vector3.UP
	for y in range(nvy - 1):
		for x in range(nvx - 1):
			var a: int = y * nvx + x
			var b: int = (y + 1) * nvx + x
			var c: int = (y + 1) * nvx + x + 1
			var d: int = y * nvx + x + 1
			idx.append_array(PackedInt32Array([a, b, c, a, c, d]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.custom_aabb = AABB(Vector3(0, -5, 0), Vector3(tam.x * sim.l, 20, tam.y * sim.l))
	_mallas_gpu[llave] = m
	return m


func _crear_top_gpu(clave: Vector2i) -> void:
	var nodo: MeshInstance3D = fondo.tomar(self)
	nodo.mesh = _malla_region_gpu(_tam_region(clave))
	nodo.transform = Transform3D(Basis.IDENTITY, Vector3(clave.x * sim.l, 0.0, clave.y * sim.l))
	nodo.material_override = _material_redondo
	nodo.visible = true
	tops_gpu[clave] = nodo
	_mapa_regiones.set_pixel(clave.x / REGION, clave.y / REGION, Color.WHITE)
	_regiones_sucias = true
	mallas_superficie += 1
	parches_gpu_creados += 1


func _soltar_top_gpu(clave: Vector2i) -> void:
	var nodo: MeshInstance3D = tops_gpu.get(clave)
	tops_gpu.erase(clave)
	_seco_desde.erase(clave)
	if nodo != null:
		nodo.mesh = ArrayMesh.new()      # el fondo reutiliza el nodo: no debe quedarse con la rejilla compartida
		fondo.soltar(nodo)
		parches_gpu_soltados += 1
	if _mapa_regiones != null:
		_mapa_regiones.set_pixel(clave.x / REGION, clave.y / REGION, Color.BLACK)
		_regiones_sucias = true


func _soltar_tops_gpu() -> void:
	for clave in tops_gpu.keys(): _soltar_top_gpu(clave)
	tops_gpu.clear()
	_seco_desde.clear()
	_seco_lateral.clear()


func _actualizar_tops_gpu() -> void:
	if _material_redondo == null or _mapa_regiones == null: return
	var inicio: int = Time.get_ticks_usec()
	var nx: int = _mapa_regiones.get_width()
	var ny: int = _mapa_regiones.get_height()
	var caja: Rect2i = sim.caja_trabajo().grow(1).intersection(Rect2i(0, 0, sim.w, sim.h))
	# 13/12 (atajos de la lectura, ver AguaRender3D.ATAJOS_LECTURA): la marca de una región solo depende de si hay agua de orilla
	# (`prof >= ORILLA_P0` y abierto) en ella o pegada a su borde. Se guarda, y en cada lectura se rehacen solo las regiones que tocan un trocito
	# que ha cruzado ese umbral; la caja entera no se recorre. (Sin la caja en la llave: todo trocito con agua está dentro de ella.)
	var tm_llave: Array = [sim.get_instance_id(), sim.w, sim.h, nx, ny]
	var tm_parcial: bool = ATAJOS_LECTURA and tm_llave == _tm_llave and _tm_marca.size() == nx * ny and _tm_prof.size() == sim.prof.size() and sim.cerrado == _tm_cerrado
	if tm_parcial:
		var regiones: Dictionary = {}
		for i in indices_distintos(sim.prof, _tm_prof, sim.w):
			if (sim.prof[i] < ORILLA_P0) != (_tm_prof[i] < ORILLA_P0):
				var px: int = i % sim.w
				var py: int = i / sim.w
				for ry in range(maxi(0, py - 1) / REGION, mini(sim.h - 1, py + 1) / REGION + 1):
					for rx in range(maxi(0, px - 1) / REGION, mini(sim.w - 1, px + 1) / REGION + 1):
						regiones[Vector2i(rx, ry)] = true
		for r: Vector2i in regiones:
			if r.x >= nx or r.y >= ny: continue
			var hay: int = 0
			for y in range(maxi(0, r.y * REGION - 1), mini(sim.h, (r.y + 1) * REGION + 1)):
				for x in range(maxi(0, r.x * REGION - 1), mini(sim.w, (r.x + 1) * REGION + 1)):
					if sim.prof[y * sim.w + x] >= ORILLA_P0 and sim.cerrado[y * sim.w + x] == 0: hay = 1
			_tm_marca[r.y * nx + r.x] = hay
	_tm_llave = tm_llave
	_tm_prof = sim.prof.duplicate()
	if not tm_parcial: _tm_cerrado = sim.cerrado.duplicate()
	if not tm_parcial or comprobar_atajos:
		var entera: PackedByteArray = _marca_tops(nx, ny, caja)
		if tm_parcial and entera != _tm_marca:
			fallos_atajos += 1
			push_error("AguaBase3D._actualizar_tops_gpu: la marca rehecha por partes (atajo del 13/12) no coincide con la entera")
		_tm_marca = entera
	var marca: PackedByteArray = _tm_marca
	var cx0: int = maxi(0, caja.position.x / REGION - 1)
	var cx1: int = mini(nx - 1, caja.end.x / REGION + 1)
	var cy0: int = maxi(0, caja.position.y / REGION - 1)
	var cy1: int = mini(ny - 1, caja.end.y / REGION + 1)
	for cy in range(cy0, cy1 + 1):
		for cx in range(cx0, cx1 + 1):
			if marca[cy * nx + cx] == 0: continue
			var clave := Vector2i(cx * REGION, cy * REGION)
			_seco_desde.erase(clave)
			if not tops_gpu.has(clave): _crear_top_gpu(clave)
	for clave in tops_gpu.keys():
		if marca[(clave.y / REGION) * nx + clave.x / REGION] == 1: continue
		if not _seco_desde.has(clave): _seco_desde[clave] = _reloj
		elif _reloj - float(_seco_desde[clave]) >= SECO_SOLTAR_S: _soltar_top_gpu(clave)
	if _regiones_sucias:
		_textura_regiones.update(_mapa_regiones)
		_regiones_sucias = false
	coste_orilla_gpu_us += Time.get_ticks_usec() - inicio


var _tm_llave: Array = []                   ## lo que leyó la última marca de `_actualizar_tops_gpu`
var _tm_prof := PackedFloat32Array()
var _tm_cerrado := PackedByteArray()
var _tm_marca := PackedByteArray()


## 1 en cada región con algún trocito con agua de orilla dentro o pegado a su borde (lo que alcanza el contorno).
func _marca_tops(nx: int, ny: int, caja: Rect2i) -> PackedByteArray:
	var marca := PackedByteArray()
	marca.resize(nx * ny)
	for y in range(caja.position.y, caja.end.y):
		var ry: int = y / REGION
		var ly: int = y % REGION
		var y0: int = maxi(0, ry - (1 if ly == 0 else 0))
		var y1: int = mini(ny - 1, ry + (1 if ly == REGION - 1 else 0))
		for x in range(caja.position.x, caja.end.x):
			var i: int = y * sim.w + x
			if sim.prof[i] < ORILLA_P0 or sim.cerrado[i] != 0: continue
			var rx: int = x / REGION
			var lx: int = x % REGION
			var x0: int = maxi(0, rx - (1 if lx == 0 else 0))
			var x1: int = mini(nx - 1, rx + (1 if lx == REGION - 1 else 0))
			for cy in range(y0, y1 + 1):
				for cx in range(x0, x1 + 1): marca[cy * nx + cx] = 1
	return marca


## Los faldones laterales de una región que lleva un rato sin agua se devuelven al fondo.
func _soltar_laterales_secos() -> void:
	for clave in parches.keys():
		if _region_mojada(Rect2i(clave, _tam_region(clave))):
			_seco_lateral.erase(clave)
			continue
		if not _seco_lateral.has(clave):
			_seco_lateral[clave] = _reloj
		elif _reloj - float(_seco_lateral[clave]) >= SECO_SOLTAR_S:
			for nodo in parches[clave]: fondo.soltar(nodo)
			parches.erase(clave)
			firmas.erase(clave)
			_hash_pared.erase(clave)
			_seco_lateral.erase(clave)


func _recalidad_gpu() -> void:
	_mallas_gpu.clear()
	if sim == null: return
	_ajustar_banda_gpu()
	for clave in tops_gpu:
		tops_gpu[clave].mesh = _malla_region_gpu(_tam_region(clave))


## Cambio en vivo entre contorno CPU y contorno por shader (la comparación de las capturas).
func _cambiar_modo_orilla() -> void:
	if sim == null or _material_redondo == null: return
	if is_instance_valid(gestor): gestor.cancelar(self)
	for nodos in parches.values():
		for nodo in nodos: fondo.soltar(nodo)
	parches.clear()
	_hash_pared.clear()
	_soltar_tops_gpu()
	firmas.clear()
	firmas_contorno.clear()
	pendientes.clear()
	if _mapa_regiones != null:
		_mapa_regiones.fill(Color.BLACK)
		_textura_regiones.update(_mapa_regiones)
	_material_redondo.shader = SH_ORILLA_GPU if _gpu() else SH_REDONDO
	_sincronizar_material()
	if _gpu(): _preparar_material_gpu()
	_reconstruir_paredes()
	_pedir_pendientes()


func _pared_region(rect: Rect2i) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var colores := PackedColorArray()
	var indices := PackedInt32Array()
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var i: int = y * sim.w + x
			if sim.prof[i] < profundidad_minima or sim.cerrado[i] != 0 or sim.helado[i] != 0:
				continue
			if _topes_cpu.size() == sim.w * sim.h and _topes_cpu[i] > 0.0:
				continue
			var cima: float = sim.suelo[i] + sim.prof[i] - bajada_para(sim.prof[i])
			for k in range(4):
				var j: int = sim.vecinos[i * 4 + k]
				if j >= 0 and sim.cerrado[j] == 0 and sim.prof[j] >= profundidad_minima:
					continue
				var base: float = maxf(sim.suelo[i], sim.suelo[j] if j >= 0 else sim.suelo[i])
				if cima - base < 0.012:
					continue
				# En charcos, la orilla redondeada ya baja al suelo; no añadir
				# otra pared cuadrada. Las caídas de terreno sí conservan faldón.
				if redondear and (j < 0 or sim.cerrado[j] == 0) and base >= sim.suelo[i] - 0.01:
					continue
				var c := Vector3((x + 0.5) * sim.l, 0, (y + 0.5) * sim.l)
				var normal: Vector3 = [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][k]
				var eje := Vector3(-normal.z, 0, normal.x) * sim.l * 0.5
				var a: Vector3 = c + normal * sim.l * 0.5 - eje
				var b: Vector3 = c + normal * sim.l * 0.5 + eje
				var primero: int = v.size()
				v.append_array(PackedVector3Array([Vector3(a.x, base, a.z), Vector3(b.x, base, b.z), Vector3(b.x, cima, b.z), Vector3(a.x, cima, a.z)]))
				for z in range(4):
					n.append(normal)
					colores.append(Color(1.0 if z >= 2 else 0.0, sim.prof[i], 0))
				indices.append_array(PackedInt32Array([primero, primero + 1, primero + 2, primero, primero + 2, primero + 3]))
	_hash_pared_actual = hash(v) ^ (hash(colores) * 31)
	var m := ArrayMesh.new()
	if v.is_empty(): return m
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = colores
	arrays[Mesh.ARRAY_INDEX] = indices
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


