class_name SombraPista3D
extends Node3D

## EL MOLDE DE SOMBRAS (8/12/2026, lámina 4 de fuego del bosque de Pablo, puzle 11 «el secreto de las sombras»). Va con un brasero:
## `; pieza <id> brasero <x> <y> sombra=e|o figuras=<celdas> molde=<celdas> flag=<flag>` (Puzle3D la monta al lado del brasero).
## Rehecho tras el playtest de Pablo del 8/12: «funciona lo de las sombras pero pediría que la resolución la produzcan las sombras: mover las estatuas
## para encajar sombras en un molde y, cuando lo ajustes todo, aparezca la flecha y mágicamente el cofre».
## - `figuras`: las casillas donde EMPIEZAN tres rocas empujables (`roca_empujable` de la plantilla). A cada una se le quita el aspecto de roca y se le
##   pone una figura de piedra, por orden: pirámide, bola en pedestal, bloques.
## - `molde`: tres casillas de la fila pegada al muro del norte, por el mismo orden. En la cara del muro, encima de cada una, va TALLADO el hueco con la
##   forma de su figura (más oscuro que la piedra: se ve siempre, es la pista).
## - Con el brasero ENCENDIDO cada figura echa su sombra en el muro, justo detrás de ella (más grande y más clara si está una fila más lejos).
##   Cuando las tres sombras caen en sus tres huecos (cada figura en su casilla del molde, quieta) el molde queda RESUELTO: aparece la flecha de
##   sombra que apunta a `sombra` (e/o) y baja hacia el suelo, y se pone `flag` (el cofre de la plantilla sale con `aparece_si=flag.<flag>`).
##   Resuelto se queda resuelto.
## Las sombras son de mentira (mallas oscuras pegadas al muro), no la luz del brasero: así se leen siempre igual, con cualquier ajuste de sombras.

const ALFA: float = 0.62
const T_APARECER: float = 0.6
const SEPARA_MURO: float = 0.03      ## u delante de la cara del muro (para no pelearse con él)
const COLOR_MURO: Color = Color(0.6, 0.57, 0.5)
const COLOR_MOLDE: Color = Color(0.3, 0.27, 0.23)
const COLOR_BORDE: Color = Color(0.86, 0.82, 0.72)
const CRECE_POR_FILA: float = 0.3    ## la sombra de una figura una fila más lejos del muro sale un 30 % más grande

var brasero: Node3D = null
var dir: String = "e"
var celda: Vector2i = Vector2i.ZERO
var figuras: Array = []          ## Vector2i: casillas de inicio de las tres rocas
var molde: Array = []            ## Vector2i: casilla de cada figura en el molde
var flag: String = ""
var resuelto: bool = false       ## (las pruebas)
var _estatuas: Array = []        ## BloqueEmpujable3D o null (se buscan en los primeros fotogramas: las rocas se montan después que el brasero)
var _sombras: Array = []         ## MeshInstance3D por figura
var _mat: StandardMaterial3D = null
var _mat_flecha: StandardMaterial3D = null
var _flecha: MeshInstance3D = null
var _z_cara: float = 0.0         ## z local de la cara del muro
var _k: float = 0.0
var _k_flecha: float = 0.0


func preparar(p_celda: Vector2i, p_dir: String, p_brasero: Node3D, p_figuras: Array = [], p_molde: Array = [], p_flag: String = "") -> void:
	celda = p_celda
	dir = p_dir if p_dir in ["e", "o"] else "e"
	brasero = p_brasero
	figuras = p_figuras.slice(0, 3)
	molde = p_molde.slice(0, 3)
	flag = p_flag
	position = Terreno3D.centro_de(celda, Terreno3D.alto_suelo)


func _local_x(c: Vector2i) -> float:
	return Terreno3D.centro_de(c, 0.0).x - position.x


func _ready() -> void:
	if figuras.size() != 3 or molde.size() != 3:
		push_warning("SombraPista3D: hacen falta tres `figuras` y tres casillas de `molde` (hay %d y %d)" % [figuras.size(), molde.size()])
		set_process(false)
		return
	var cas: float = Terreno3D.casilla
	var fila: int = (molde[0] as Vector2i).y
	_z_cara = (Terreno3D.centro_de(Vector2i(0, fila), 0.0).z - position.z) - cas * 0.5 + SEPARA_MURO
	var s: float = 1.0 if dir == "e" else -1.0
	# El muro de piedra (en el bosque los `#` del plano son árboles, no pared): de una casilla antes del molde hasta la del premio (dos más allá).
	var xs: Array = []
	for c in molde:
		xs.append(_local_x(c as Vector2i))
	var x0: float = (xs.min() as float) - cas * 1.5
	var x1: float = (xs.max() as float) + cas * 1.5
	if s > 0.0:
		x1 += cas * 2.0
	else:
		x0 -= cas * 2.0
	var muro := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(x1 - x0, 3.4, 0.5)
	muro.mesh = bm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = COLOR_MURO
	mm.roughness = 0.95
	muro.material_override = mm
	muro.position = Vector3((x0 + x1) * 0.5, 1.7, _z_cara - SEPARA_MURO - 0.25)
	add_child(muro)
	# Los huecos tallados del molde.
	var mat_molde := StandardMaterial3D.new()
	mat_molde.albedo_color = COLOR_MOLDE
	mat_molde.roughness = 1.0
	mat_molde.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mat_borde := StandardMaterial3D.new()
	mat_borde.albedo_color = COLOR_BORDE
	mat_borde.roughness = 1.0
	mat_borde.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in range(3):
		# el hueco (oscuro) con un borde claro alrededor (la misma silueta algo más grande, detrás): se lee como tallado en la piedra
		var borde := MeshInstance3D.new()
		borde.mesh = _malla_forma(i)
		borde.material_override = mat_borde
		borde.scale = Vector3(1.12, 1.07, 1.0)
		borde.position = Vector3(xs[i] as float, -0.04, _z_cara - SEPARA_MURO * 0.8)
		borde.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(borde)
		var h := MeshInstance3D.new()
		h.mesh = _malla_forma(i)
		h.material_override = mat_molde
		h.position = Vector3(xs[i] as float, 0.0, _z_cara - SEPARA_MURO * 0.5)
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(h)
	# Las sombras (una por figura; se mueven con ella).
	_mat = _material_sombra()
	for i in range(3):
		var sm := MeshInstance3D.new()
		sm.mesh = _malla_forma(i)
		sm.material_override = _mat
		sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sm.visible = false
		add_child(sm)
		_sombras.append(sm)
		_estatuas.append(null)
	# La flecha: sale de encima del molde hacia `dir` y baja hasta casi el suelo en la segunda casilla después del molde (la del premio).
	_mat_flecha = _material_sombra()
	_flecha = MeshInstance3D.new()
	var x_fin: float = ((xs.max() as float) + cas * 2.0) if s > 0.0 else ((xs.min() as float) - cas * 2.0)
	var x_ini: float = xs[1] as float
	_flecha.mesh = _malla_flecha(x_ini, x_fin, s)
	_flecha.material_override = _mat_flecha
	_flecha.position = Vector3(0.0, 0.0, _z_cara + 0.01)
	_flecha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flecha)


func _material_sombra() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.04, 0.03, 0.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## La roca de la plantilla que hace de figura `i`: se le esconde la roca y se le pone la figura de piedra.
func _buscar_estatua(i: int) -> void:
	var b: BloqueEmpujable3D = BloqueEmpujable3D.en(figuras[i] as Vector2i)
	if b == null:
		return
	var cuerpo: Variant = b.get("_cuerpo")
	if cuerpo is Node3D:
		(cuerpo as Node3D).visible = false
	var piedra := StandardMaterial3D.new()
	piedra.albedo_color = Color(0.62, 0.58, 0.5)
	piedra.roughness = 0.9
	var fig := Node3D.new()
	fig.name = "figura"
	b.add_child(fig)
	match i:
		0: _figura_piramide(fig, piedra)
		1: _figura_bola(fig, piedra)
		_: _figura_bloques(fig, piedra)
	_estatuas[i] = b


func _process(delta: float) -> void:
	var lit: bool = brasero != null and is_instance_valid(brasero) and bool(brasero.get("is_lit"))
	_k = move_toward(_k, 1.0 if lit else 0.0, delta / T_APARECER)
	var parpadeo: float = 1.0 - 0.08 * (sin(Time.get_ticks_msec() * 0.011) * 0.5 + 0.5) if lit else 1.0
	var en_su_sitio: int = 0
	var fila: int = (molde[0] as Vector2i).y
	for i in range(3):
		if _estatuas[i] == null or not is_instance_valid(_estatuas[i]):
			_estatuas[i] = null
			_buscar_estatua(i)
		var b: BloqueEmpujable3D = _estatuas[i] as BloqueEmpujable3D
		var sm: MeshInstance3D = _sombras[i] as MeshInstance3D
		if b == null or b.hundido_en_lava:
			sm.visible = false
			continue
		var lejos: int = maxi(b.celda.y - fila, 0)
		var esc: float = 1.0 + CRECE_POR_FILA * float(lejos)
		sm.visible = _k > 0.0
		sm.position = Vector3(b.global_position.x - global_position.x, 0.0, _z_cara + 0.005 * float(i + 1))
		sm.scale = Vector3(esc, esc, 1.0)
		if b.celda == (molde[i] as Vector2i) and not b.moviendo:
			en_su_sitio += 1
	_mat.albedo_color.a = ALFA * _k * parpadeo
	if not resuelto and lit and en_su_sitio == 3:
		resuelto = true
		if flag != "":
			Flags.i().poner(flag)
	_k_flecha = move_toward(_k_flecha, 1.0 if resuelto else 0.0, delta / (T_APARECER * 2.0))
	_mat_flecha.albedo_color.a = ALFA * _k * _k_flecha * parpadeo


## La silueta de la figura `i` en el plano XY (la cara del muro), centrada en x = 0 y con el suelo en y = 0: la sombra y el hueco del molde son la misma.
func _malla_forma(i: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match i:
		0:
			# pirámide sobre su pedestal
			_rect(st, Vector2(-0.4, 0.0), Vector2(0.4, 0.75))
			_tri(st, Vector2(-0.85, 0.75), Vector2(0.85, 0.75), Vector2(0.0, 2.3))
		1:
			# bola en una columna alta
			_rect(st, Vector2(-0.35, 0.0), Vector2(0.35, 1.25))
			_disco(st, Vector2(0.0, 1.7), 0.5)
		_:
			# tres bloques en escalera
			_rect(st, Vector2(-0.7, 0.0), Vector2(0.7, 0.6))
			_rect(st, Vector2(-0.58, 0.6), Vector2(0.58, 1.15))
			_rect(st, Vector2(-0.46, 1.15), Vector2(0.46, 1.65))
	st.generate_normals()
	return st.commit()


## La flecha: un trazo a 2,9 de alto desde encima de la figura del medio hasta pasado el molde, y luego en diagonal hasta casi el suelo en `x_fin`.
func _malla_flecha(x_ini: float, x_fin: float, s: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cas: float = Terreno3D.casilla
	var a: Vector2 = Vector2(x_fin - s * cas * 0.6, 2.9)
	var b: Vector2 = Vector2(x_fin, 1.0)
	var d: Vector2 = (b - a).normalized()
	var n: Vector2 = Vector2(-d.y, d.x) * 0.28
	var inicio: Vector2 = Vector2(x_ini, 2.9)
	_rect_libre(st, inicio - Vector2(0.0, 0.28), a - Vector2(0.0, 0.28), a + Vector2(0.0, 0.28), inicio + Vector2(0.0, 0.28))
	_rect_libre(st, a - n, b - n, b + n, a + n)
	var punta: Vector2 = b + d * 0.9
	_tri(st, b - n * 2.6, b + n * 2.6, punta)
	st.generate_normals()
	return st.commit()


func _v(st: SurfaceTool, p: Vector2) -> void:
	st.add_vertex(Vector3(p.x, p.y, 0.0))


func _tri(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2) -> void:
	_v(st, a)
	_v(st, b)
	_v(st, c)


func _rect(st: SurfaceTool, mn: Vector2, mx: Vector2) -> void:
	_rect_libre(st, mn, Vector2(mx.x, mn.y), mx, Vector2(mn.x, mx.y))


func _rect_libre(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
	_tri(st, a, b, c)
	_tri(st, a, c, d)


func _disco(st: SurfaceTool, c: Vector2, r: float) -> void:
	var n: int = 16
	for i in range(n):
		var a0: float = TAU * float(i) / float(n)
		var a1: float = TAU * float(i + 1) / float(n)
		_tri(st, c, c + Vector2(cos(a0), sin(a0)) * r, c + Vector2(cos(a1), sin(a1)) * r)


# Las figuras (hijas de la roca: se mueven con ella). Mismas proporciones que su silueta.
func _figura_piramide(padre: Node3D, mat: Material) -> void:
	_caja(padre, Vector3(0.6, 0.6, 0.6), 0.3, mat)
	var m := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(1.2, 1.15, 1.0)
	m.mesh = pm
	m.material_override = mat
	m.position = Vector3(0.0, 0.6 + 0.575, 0.0)
	padre.add_child(m)


func _figura_bola(padre: Node3D, mat: Material) -> void:
	_caja(padre, Vector3(0.5, 1.0, 0.5), 0.5, mat)
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.38
	sm.height = 0.76
	m.mesh = sm
	m.material_override = mat
	m.position = Vector3(0.0, 1.0 + 0.36, 0.0)
	padre.add_child(m)


func _figura_bloques(padre: Node3D, mat: Material) -> void:
	_caja(padre, Vector3(1.05, 0.45, 0.9), 0.225, mat)
	_caja(padre, Vector3(0.87, 0.42, 0.78), 0.45 + 0.21, mat)
	_caja(padre, Vector3(0.69, 0.38, 0.66), 0.87 + 0.19, mat)


func _caja(padre: Node3D, tam: Vector3, y: float, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	m.mesh = bm
	m.material_override = mat
	m.position = Vector3(0.0, y, 0.0)
	padre.add_child(m)
