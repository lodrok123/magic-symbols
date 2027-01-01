class_name LibroCeremonia3D
extends Node3D
## Recurso articulado generado localmente. Tapas, páginas y destino en el mismo espacio 3D.
var izquierda: Node3D
var derecha: Node3D
var pagina: Marker3D
var inscripcion: MeshInstance3D
var apertura: float = 0.0

func preparar(nivel: int = 1) -> void:
	var colores := [Color(0.24, 0.15, 0.07), Color(0.06, 0.22, 0.42), Color(0.36, 0.08, 0.12)]
	var cuero: Color = colores[clampi(nivel - 1, 0, 2)]
	_parte(self, Vector3(0.08, 0.09, 0.72), Vector3.ZERO, cuero)
	izquierda = Node3D.new()
	derecha = Node3D.new()
	add_child(izquierda)
	add_child(derecha)
	for par: Array in [[izquierda, -1.0], [derecha, 1.0]]:
		var pivote: Node3D = par[0]
		var signo: float = par[1]
		_parte(pivote, Vector3(0.48, 0.045, 0.74), Vector3(signo * 0.24, -0.035, 0), cuero)
		_parte(pivote, Vector3(0.44, 0.055, 0.68), Vector3(signo * 0.24, 0.015, 0), Color(0.68, 0.59, 0.43))
		for z: float in [-0.32, 0.32]:
			_parte(pivote, Vector3(0.40, 0.006, 0.012), Vector3(signo * 0.24, 0.045, z), Color(0.65, 0.43, 0.15))
		# Filetes del papel; se mueven junto a cada tapa.
		for y: float in [0.0, 0.013, 0.026]:
			_parte(pivote, Vector3(0.44, 0.002, 0.66), Vector3(signo * 0.24, y, 0), Color(0.66, 0.55, 0.36))
	pagina = Marker3D.new()
	pagina.name = "DestinoRuna"
	derecha.add_child(pagina)
	pagina.position = Vector3(0.24, 0.052, 0)
	poner_apertura(0.0)

func _parte(padre: Node3D, tam: Vector3, pos: Vector3, col: Color) -> void:
	var m := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = tam
	m.mesh = caja
	m.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.roughness = 0.75
	m.material_override = mat
	padre.add_child(m)

func poner_apertura(v: float) -> void:
	apertura = clampf(v, 0, 1)
	izquierda.rotation.z = lerpf(-PI * 0.49, -0.06, apertura)
	derecha.rotation.z = lerpf(PI * 0.49, 0.06, apertura)

func inscribir(tex: Texture2D, progreso: float) -> void:
	if inscripcion == null:
		inscripcion = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.34, 0.43) * (ESCRITURA_LADO / 0.26)          # 7/12: crece con la caja del trazo, para que la tinta se funda con el glifo pintado en el mismo sitio
		inscripcion.mesh = q
		pagina.add_child(inscripcion)
		inscripcion.rotation.x = -PI / 2.0
		inscripcion.position.y = 0.003
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_texture = tex
		inscripcion.material_override = mat
	var material := inscripcion.material_override as StandardMaterial3D
	material.albedo_color = Color(0.20, 0.11, 0.035, clampf(progreso, 0, 1))
	material.emission_enabled = true
	material.emission = Color(1.0, 0.72, 0.18)
	material.emission_energy_multiplier = sin(clampf(progreso, 0, 1) * PI) * 0.8

## --- Escritura trazo a trazo (6.º encargo) ---
## `guia` = polilíneas del glifo en el orden en que el jugador lo traza (`TrazosRectos.guia_polilineas(TrazosRectos.texto_guia(id, false))`,
## cajas de 1x1 con la y hacia abajo). Se pintan sobre la página con la misma orientación que la textura de `inscribir`.
const ESCRITURA_LADO := 0.36                 ## m: lado de la caja del glifo en la página (7/12: antes 0,26, se leía poco; la página útil mide 0,44 de ancho)
const ESCRITURA_GROSOR := 0.023              ## m: ancho de la tinta (7/12: crece con la caja, antes 0,017)
const ESCRITURA_TINTA := Color(0.20, 0.11, 0.035)
const ESCRITURA_ESTELA := 0.10               ## fracción del recorrido que brilla detrás de la punta
var _tinta: MeshInstance3D = null
var _malla: ImmediateMesh = null
var _punta: MeshInstance3D = null
var _flash: MeshInstance3D = null
var _sup_abierta := false                    ## la superficie del ImmediateMesh se abre al añadir el primer vértice (sin vértices no se puede cerrar)


static func longitud_guia(guia: Array) -> float:
	var total := 0.0
	for linea: PackedVector2Array in guia:
		for j in range(1, linea.size()):
			total += linea[j].distance_to(linea[j - 1])
	return total


func _pto(p: Vector2) -> Vector3:
	return Vector3((p.x - 0.5) * ESCRITURA_LADO, 0.0, (p.y - 0.5) * ESCRITURA_LADO)


func _cinta(a: Vector3, b: Vector3, ancho: float, c_a: Color, c_b: Color) -> void:
	var dir: Vector3 = b - a
	if dir.length() < 0.0001:
		return
	dir = dir.normalized()
	var n: Vector3 = Vector3(-dir.z, 0.0, dir.x) * (ancho * 0.5)
	var ex: Vector3 = dir * (ancho * 0.5)
	if not _sup_abierta:
		_malla.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		_sup_abierta = true
	var a0: Vector3 = a - ex
	var b0: Vector3 = b + ex
	for v: Array in [[a0 + n, c_a], [a0 - n, c_a], [b0 + n, c_b], [b0 + n, c_b], [a0 - n, c_a], [b0 - n, c_b]]:
		_malla.surface_set_color(v[1])
		_malla.surface_add_vertex(v[0])


## Dibuja la parte `progreso` (0..1) del recorrido: tinta detrás y, si `con_punta`, una punta luminosa de `color` con estela. Devuelve la posición de la punta (en mundo).
func escribir(guia: Array, progreso: float, color: Color, con_punta: bool, grosor: float = ESCRITURA_GROSOR, tinta: Color = ESCRITURA_TINTA) -> Vector3:
	if pagina == null or guia.is_empty():
		return Vector3.ZERO
	if _tinta == null:
		_malla = ImmediateMesh.new()
		_tinta = MeshInstance3D.new()
		_tinta.mesh = _malla
		pagina.add_child(_tinta)
		_tinta.position.y = 0.007
		_punta = MeshInstance3D.new()
		var esfera := SphereMesh.new()
		esfera.radius = 0.02                      # 7/12: antes 0,016 (la tinta es más gruesa)
		esfera.height = 0.04
		_punta.mesh = esfera
		var mp := StandardMaterial3D.new()
		mp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mp.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_punta.material_override = mp
		pagina.add_child(_punta)
	var total: float = longitud_guia(guia)
	var hasta: float = total * clampf(progreso, 0.0, 1.0)
	var estela: float = total * ESCRITURA_ESTELA
	_malla.clear_surfaces()
	var mat_tinta := StandardMaterial3D.new()
	mat_tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_tinta.vertex_color_use_as_albedo = true
	mat_tinta.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mat_brillo := mat_tinta.duplicate() as StandardMaterial3D
	mat_brillo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var punta_pos := Vector3.ZERO
	var recorrido := 0.0
	var tinta_alfa: float = 1.0
	# superficie 0: la tinta
	var brillos: Array = []
	_sup_abierta = false
	for linea: PackedVector2Array in guia:
		for j in range(1, linea.size()):
			var largo: float = linea[j].distance_to(linea[j - 1])
			if recorrido >= hasta:
				break
			var f: float = clampf((hasta - recorrido) / maxf(largo, 0.0001), 0.0, 1.0)
			var a: Vector3 = _pto(linea[j - 1])
			var b: Vector3 = a.lerp(_pto(linea[j]), f)
			_cinta(a, b, grosor, tinta, tinta)
			if con_punta and hasta - recorrido < estela + largo:
				brillos.append([a, b, recorrido, largo * f])
			punta_pos = b
			recorrido += largo
	var dibujada: bool = _sup_abierta
	if _sup_abierta:
		_malla.surface_end()
		_malla.surface_set_material(0, mat_tinta)
		_sup_abierta = false
	if dibujada and con_punta and not brillos.is_empty():
		for s: Array in brillos:
			var a: Vector3 = s[0]
			var b: Vector3 = s[1]
			var d0: float = hasta - float(s[2])                  # distancia (en recorrido) desde el inicio del tramo hasta la punta
			var d1: float = d0 - float(s[3])
			var ca := Color(color, clampf(1.0 - d0 / estela, 0.0, 1.0) * 0.9)
			var cb := Color(color, clampf(1.0 - d1 / estela, 0.0, 1.0) * 0.9)
			_cinta(a, b, grosor * 1.5, ca, cb)
		if _sup_abierta:
			_malla.surface_end()
			_malla.surface_set_material(1, mat_brillo)
			_sup_abierta = false
	_punta.visible = con_punta and progreso < 1.0 and progreso > 0.0
	(_punta.material_override as StandardMaterial3D).albedo_color = color
	_punta.position = punta_pos + Vector3(0, 0.012, 0)
	return pagina.to_global(punta_pos)


## --- La runa punteada que repasa la jugadora (22/12/2026) ---
const PUNTOS_PASO := 0.055                   ## (cajas de 1×1) entre punto y punto
var _puntos: MeshInstance3D = null


## Los puntos de la guía sobre la página, con el primero de cada trazo más gordo (por ahí se empieza). `alfa` 0 los quita.
func puntear(guia: Array, alfa: float) -> void:
	if pagina == null:
		return
	if _puntos == null and alfa > 0.0:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for linea: PackedVector2Array in guia:
			var resto := 0.0
			for j in range(1, linea.size()):
				var largo: float = linea[j].distance_to(linea[j - 1])
				var d: float = resto
				while d <= largo:
					_disco(st, _pto(linea[j - 1].lerp(linea[j], d / maxf(largo, 0.0001))), 0.013 if j == 1 and d == 0.0 else 0.0055)
					d += PUNTOS_PASO
				resto = d - largo
		_puntos = MeshInstance3D.new()
		_puntos.mesh = st.commit()
		_puntos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_puntos.material_override = m
		pagina.add_child(_puntos)
		_puntos.position.y = 0.005
	if _puntos != null:
		_puntos.visible = alfa > 0.0
		(_puntos.material_override as StandardMaterial3D).albedo_color = Color(ESCRITURA_TINTA, 0.62 * alfa)


static func _disco(st: SurfaceTool, c: Vector3, r: float) -> void:
	for i in 10:
		var a: float = TAU * i / 10.0
		var b: float = TAU * (i + 1) / 10.0
		st.add_vertex(c)
		st.add_vertex(c + Vector3(cos(a), 0, sin(a)) * r)
		st.add_vertex(c + Vector3(cos(b), 0, sin(b)) * r)


## La punta luminosa en un sitio de la caja: dónde toca seguir. (Llamar después de `escribir`, que la apaga.)
func marcar(p: Vector2, color: Color, escala: float) -> void:
	if _punta == null:
		escribir([PackedVector2Array([p, p])], 0.0, color, false)
	_punta.visible = true
	_punta.scale = Vector3.ONE * escala
	(_punta.material_override as StandardMaterial3D).albedo_color = color
	_punta.position = _pto(p) + Vector3(0, 0.012, 0)


## Dónde cae en la caja 1×1 de la escritura un rayo del mundo (el del ratón); null si no toca el plano de la página.
func punto_de_rayo(origen: Vector3, dir: Vector3) -> Variant:
	var corte: Variant = Plane(pagina.global_basis.y.normalized(), pagina.global_position).intersects_ray(origen, dir)
	if corte == null:
		return null
	var l: Vector3 = pagina.to_local(corte)
	return Vector2(l.x, l.z) / ESCRITURA_LADO + Vector2(0.5, 0.5)


## Destello breve al cerrar el último trazo: f de 0 a 1 (0 = nada, se apaga solo al llegar a 1).
func destello(f: float, color: Color) -> void:
	if pagina == null:
		return
	if _flash == null:
		_flash = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.0, 1.0)
		_flash.mesh = q
		_flash.rotation.x = -PI / 2.0
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_flash.material_override = m
		pagina.add_child(_flash)
		_flash.position.y = 0.012
	_flash.visible = f > 0.0 and f < 1.0
	_flash.scale = Vector3.ONE * lerpf(0.22, 0.46, f) * (ESCRITURA_LADO / 0.26)          # 7/12: crece con la caja del trazo
	(_flash.material_override as StandardMaterial3D).albedo_color = Color(color, (1.0 - f) * 0.55)


## 26/12 (el hueco de glifo nuevo): una lámina de color pegada a la página, con su centro en `en` (caja de 1 × 1, como las guías) y `lado` en cajas. Se crea la primera vez
## y después solo cambia su opacidad.
var _laminas: Dictionary = {}

func lamina(id: String, tex: Texture2D, en: Vector2, lado: float, alfa: float) -> void:
	if pagina == null:
		return
	var m: MeshInstance3D = _laminas.get(id)
	if m == null:
		m = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * lado * ESCRITURA_LADO
		m.mesh = q
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_texture = tex
		mat.render_priority = _laminas.size()                  # la última puesta, encima
		m.material_override = mat
		pagina.add_child(m)
		m.rotation.x = -PI / 2.0
		m.position = _pto(en) + Vector3.UP * (0.004 + 0.002 * _laminas.size())
		_laminas[id] = m
	m.visible = alfa > 0.0
	(m.material_override as StandardMaterial3D).albedo_color = Color(1.0, 1.0, 1.0, clampf(alfa, 0.0, 1.0))


## Un punto de la página (caja de 1 × 1) en el mundo.
func punto(en: Vector2) -> Vector3:
	return pagina.to_global(_pto(en) + Vector3.UP * 0.01)


## Quita la tinta provisional (cuando la textura ya ocupa su lugar).
func borrar_escritura() -> void:
	if _malla != null:
		_malla.clear_surfaces()
	if _punta != null:
		_punta.visible = false


## --- La hoja cosida (01/01/2027, MS-1145: `escenas/hoja_cosida_marimanta.gd`) ---
## Una hoja suelta que entra volando, se asienta sobre la página derecha y se cose al lomo con unas puntadas de hilo. Su origen es el canto del lomo: gira y cae sobre él.
const HOJA_TAM := Vector2(0.37, 0.58)        ## ancho (del lomo afuera) y alto
const HOJA_MARGEN := 0.034                   ## del lomo al canto de la hoja
const PUNTADAS := 6
const HILO := Color(0.62, 0.11, 0.07)
const HILO_RADIO := 0.0050
var _suelta: Node3D = null
var _suelta_sitio := Vector3.ZERO
var _hilos: Array[MeshInstance3D] = []
var _aguja: MeshInstance3D = null


func _liso(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = col
	return m


func _papel(padre: Node3D, tam: Vector2, en: Vector3, col: Color) -> void:
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = tam
	m.mesh = q
	m.material_override = _liso(col)
	padre.add_child(m)
	m.position = en


## `dibujo` viene en una caja de 1 × 1 centrada, en su plano XY (y hacia arriba); se acuesta sobre la hoja a escala uniforme.
func hoja_nueva(dibujo: Node3D, papel: Color, canto: Color) -> void:
	if pagina == null or _suelta != null:
		return
	_suelta = Node3D.new()
	_suelta.name = "HojaNueva"
	pagina.add_child(_suelta)
	_suelta_sitio = Vector3(-pagina.position.x + HOJA_MARGEN, 0.012, 0.0)
	var medio := Vector3(HOJA_TAM.x * 0.5, 0.0, 0.0)
	_papel(_suelta, HOJA_TAM + Vector2(0.012, 0.012), medio, canto.lerp(papel, 0.25))
	_papel(_suelta, HOJA_TAM, medio + Vector3(0, 0.0015, 0), papel)
	_suelta.add_child(dibujo)
	dibujo.position = medio + Vector3(0.012, 0.004, 0.0)
	dibujo.rotation.x = -PI / 2.0
	dibujo.scale = Vector3.ONE * minf(HOJA_TAM.x / 0.66, HOJA_TAM.y / 0.94)
	poner_hoja(0.0)
	_suelta.visible = false


## 0 = aún fuera del libro (no se ve) … 1 = asentada en su sitio.
func poner_hoja(k: float) -> void:
	if _suelta == null:
		return
	_suelta.visible = k > 0.0
	var falta: float = 1.0 - clampf(k, 0.0, 1.0)
	_suelta.position = _suelta_sitio + Vector3(0.34, 0.14, -0.06) * falta + Vector3.UP * sin(falta * PI) * 0.05
	_suelta.rotation = Vector3(0.0, -0.35 * falta, 0.30 * falta)


func _tramo(m: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var largo: float = a.distance_to(b)
	m.visible = largo > 0.001
	if not m.visible:
		return
	(m.mesh as CylinderMesh).height = largo
	var y: Vector3 = (b - a) / largo
	var x: Vector3 = y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	m.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)


func _cilindro(radio: float, col: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radio
	c.bottom_radius = radio
	c.radial_segments = 10
	m.mesh = c
	m.material_override = _liso(col)
	pagina.add_child(m)
	return m


## `f` de 0 a 1: las puntadas en aspa, una tras otra de arriba abajo, con el hilo que pasa de una a la siguiente; la aguja va con la que se está dando y al final
## queda posada, con la hebra suelta.
func coser(f: float) -> void:
	if _suelta == null or f <= 0.0 and _hilos.is_empty():
		return
	var lomo: float = -pagina.position.x
	if _hilos.is_empty():
		for i in PUNTADAS * 3 + 1:                     # por puntada: dos brazos del aspa y el paso a la siguiente; y la hebra suelta del final
			_hilos.append(_cilindro(HILO_RADIO if i % 3 != 2 else HILO_RADIO * 0.6, HILO))
		_aguja = _cilindro(0.0042, Color(0.80, 0.83, 0.90))
	var punta := Vector3.ZERO
	var cosiendo := false
	for i in PUNTADAS:
		var z: float = lerpf(-0.232, 0.232, float(i) / float(PUNTADAS - 1))
		var izq: float = lomo - 0.022
		var der: float = lomo + HOJA_MARGEN + 0.038
		var tramos: Array = [[Vector3(izq, 0.022, z - 0.019), Vector3(der, 0.022, z + 0.019)], [Vector3(der, 0.025, z - 0.019), Vector3(izq, 0.025, z + 0.019)],
			[Vector3(izq, 0.022, z + 0.019), Vector3(izq, 0.022, z + 0.0928 - 0.019)]]
		var k: float = clampf(f * PUNTADAS - i, 0.0, 1.0)
		for j in 3:
			var kj: float = clampf(k * 2.4 - j, 0.0, 1.0) if j < 2 or i < PUNTADAS - 1 else 0.0
			var a: Vector3 = tramos[j][0]
			var b: Vector3 = tramos[j][1]
			_tramo(_hilos[i * 3 + j], a, a.lerp(b, kj))
			if j < 2 and kj > 0.0 and kj < 1.0:
				cosiendo = true
				punta = a.lerp(b, kj)
		if k > 0.0 and _suelta.get_node_or_null("agujero%d" % i) == null:
			for p: Vector3 in [tramos[0][0], tramos[0][1], tramos[1][0], tramos[1][1]]:
				var ojo: MeshInstance3D = _cilindro(0.0062, Color(0.20, 0.11, 0.06))
				(ojo.mesh as CylinderMesh).height = 0.003
				ojo.position = Vector3(p.x, 0.0185, p.z)
			var marca := Node.new()
			marca.name = "agujero%d" % i
			_suelta.add_child(marca)
	# La hebra que sobra, con la aguja posada sobre la hoja.
	var suelto: bool = f >= 1.0
	var cabo := Vector3(lomo - 0.022, 0.024, 0.251)
	var posada := Vector3(lomo + 0.115, 0.024, 0.305)
	_tramo(_hilos[PUNTADAS * 3], cabo, posada if suelto else cabo)
	_aguja.visible = cosiendo or suelto
	if cosiendo:
		_tramo(_aguja, punta, punta + Vector3(0.080, 0.055, -0.020))
	elif suelto:
		_tramo(_aguja, posada, posada + Vector3(0.095, 0.004, -0.028))


## Cuántas puntadas se ven ya (las pruebas).
func puntadas() -> int:
	var n := 0
	for i in (PUNTADAS if not _hilos.is_empty() else 0):
		if _hilos[i * 3].visible and _hilos[i * 3 + 1].visible:
			n += 1
	return n
