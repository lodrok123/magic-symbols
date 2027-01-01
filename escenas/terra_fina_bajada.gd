extends Node3D
## LA BAJADA de Terra Fina (01/01/2027): la escalera que une el valle con la Mourindade en escenas/terra_fina_unida.gd. No se lanza solo.
##
## Todo va en METROS DE LA MAQUETA DE LA MOURINDADE («mm»): el nodo se coloca donde cae el (0, 0, 0) de la ciudad y se escala 1/2,2, igual
## que los bloques. Sube hacia el norte (z decreciente) por el eje x = 6:
##
##   pie: rellano de abajo       z −11,1 … −13,0    4,68 (la plaza alta)     ancho libre 3,70, con un pilono y su farol a cada lado
##   tramo B (25 peldaños)       z −13,0 … −19,5    de 4,68 a 8,98           ancho libre 2,42 de aquí al norte
##   rellano medio               z −19,5 … −21,3    8,98; al norte, la boca del túnel (solo se dibuja en la capa de la ciudad)
##   tramo A (25 peldaños)       z −21,3 … −27,8    de 8,98 a 13,28
##   rellano de arriba           z −27,8 … −29,7    13,28 (el umbral del muro del valle; la losa empieza en −29,55)
##
## Lo que se pisa es la recta que pasa por el centro de cada huella (`altura`), no los escalones: se separa ±3,9 cm de juego de la piedra.
## Los materiales son los de la maqueta (sombreadores procedurales en espacio del modelo) y el farol es el de la aldea del valle: los pasa el
## nivel en `montar`. Cada farol va de pie sobre una ménsula de piedra (los del pie, sobre su pilono).
## El tramo B va A LA VISTA desde la ciudad: muro alto escalonado al este; al oeste, un pretil bajo abierto a la garganta del río, con una
## repisa de roca que tapa la maqueta cortada (el corte lo hace el nivel), y muro alto arriba, contra el estribo del puente.
## `montar_boca` pone en `solo_ciudad` la pared que cierra el corte por el norte y la luz de día del túnel.

const ESCALA := 1.0 / 2.2
const Comun := preload("res://escenas/terra_fina_comun.gd")

const EJE_X := 6.0
const MEDIO_ANCHO := 1.21           ## ancho libre 2,42
const MEDIO_PIE := 1.85             ## ancho libre 3,70 en el pie
const GRUESO := 0.35
const Z_MARCO := -11.1              ## aquí empalma con la plaza
const Z_ESTRECHO := -13.0
const Z_MEDIO_SUR := -19.5
const Z_MEDIO_NORTE := -21.3
const Z_ARRIBA := -27.8
const Z_NORTE := -29.7              ## aquí empalma con el valle
const Z_LOSA := -29.55
const Z_MURO_NORTE := -29.42        ## la cara norte del muro del valle: los muros del foso no asoman por delante
## Dónde acaba, por el sur, el hueco abierto en el suelo del valle (z = 31,0 en la maqueta del valle): ahí va el bordillo.
const Z_HUECO_SUR := -22.45
const H_ABAJO := 4.68
const H_MEDIO := 8.98
const H_ARRIBA := 13.28
const CONTRAHUELLA := 0.172
const HUELLA := 0.26
const PELDANOS := 25
const TOPE_FOSO := 13.73            ## el bordillo: 0,45 sobre el umbral
## Del hueco al sur, los muros del foso van tapados por el suelo del valle. Lo más bajo del terreno del valle (`tfv_013`) en x 4 … 8,
## z -23 … -21 está medido en 12,58: el tope va 0,15 por debajo.
const TOPE_BAJO_TIERRA := 12.43
const ALTO_JAMBA := 3.0             ## el de los pilonos del pie
## El tramo B: paños escalonados de cinco peldaños, cada uno con su tope sobre la altura de su extremo sur.
const PANO := 1.3
const MURO_SOBRE := 3.2
const PRETIL_SOBRE := 1.1
const Z_PRETIL_NORTE := -18.6       ## de aquí al norte el lado oeste vuelve a ser muro alto
const REPISA_X := 3.0               ## hasta dónde sale la repisa por el oeste (hasta el pretil)
const REPISA_BAJO := 0.25
## La boca del túnel, en `Z_MEDIO_NORTE`: pared de roca del dintel a `BOCA_TOPE`, y dentro la luz fría de día.
const BOCA_DINTEL := 3.0            ## sobre el rellano medio
const BOCA_TOPE := 14.2             ## justo por encima del bordillo del foso (13,73): más alta era una columna oscura sobre el túnel
const BOCA_GRUESO := 0.35
const LUZ_DIA_EN := Vector3(6.0, 11.6, -22.6)
const LUZ_DIA_COLOR := Color(0.78, 0.88, 1.0)
const LUZ_DIA_ENERGIA := 1.6
const LUZ_DIA_ALCANCE := 5.0        ## mm
const SILLAR_LARGO := 1.2
const SILLAR_ALTO := 0.6
const JUNTA := 0.005                ## se recorta de cada lado de cada sillar (1 cm entre dos)
const MENSULA_VUELO := 0.4          ## lo que sale del muro
const MENSULA_LARGO := 0.4
const MENSULA_GRUESO := 0.14
const MENSULA_SOBRE_PELDANO := 1.75 ## la cara de arriba, sobre lo que se pisa
const LUZ_SOBRE_MENSULA := 0.3      ## por la escala del farol: a media altura de su modelo
const COLOR_FAROL := Color(1.0, 0.66, 0.32)
## [z, lado] de cada farol: dos por tramo. En el tramo B, los dos al este: al oeste quedarían flotando sobre el pretil.
const FAROLES: Array[Vector2] = [Vector2(-14.6, 1.0), Vector2(-17.9, 1.0), Vector2(-22.4, 1.0), Vector2(-24.8, -1.0)]
## Los materiales que hacen falta (`resource_name` en las mallas de la maqueta).
const MATERIALES: Array[String] = ["tfv_077", "tfv_078", "tfv_079", "tfv_080", "tf_023", "tf_000"]
## A cuánto llega el centro de Mid de una cara que se ve (u), y lo que la línea de la barrera va por fuera de ella (mm): como en la plaza.
const ARRIMO := 0.1
const METE := (Terreno3D.MARGEN_HUELLA - ARRIMO) / ESCALA
## Las líneas de barrera paran aquí por el norte (más cortas que los muros): así su punta no estorba al pasar por delante del muro del valle.
const Z_BARRERA_NORTE := -29.05

## Lo negro del fondo del hueco, mirando desde el valle hacia el sur: sin él se vería el cielo por debajo del suelo. Solo tiene cara al
## norte, y el nivel solo lo enciende en la capa del valle.
var fondo: MeshInstance3D
var solo_ciudad: Node3D             ## la boca del túnel y su luz: en el valle asomaría por encima del césped
var _sts: Dictionary = {}           ## nombre del material -> SurfaceTool
var _materiales: Dictionary = {}


## La altura (mm) que se pisa a la z (mm) dada.
static func altura(z: float) -> float:
	if z <= Z_ARRIBA:
		return H_ARRIBA
	if z <= Z_MEDIO_NORTE:
		return lerpf(H_MEDIO, H_ARRIBA, (Z_MEDIO_NORTE - z) / (Z_MEDIO_NORTE - Z_ARRIBA))
	if z <= Z_MEDIO_SUR:
		return H_MEDIO
	if z <= Z_ESTRECHO:
		return lerpf(H_ABAJO, H_MEDIO, (Z_ESTRECHO - z) / (Z_ESTRECHO - Z_MEDIO_SUR))
	return H_ABAJO


## Los materiales de `MATERIALES` que haya en las mallas de `raices`, por su nombre. Los que falten se dicen.
static func buscar_materiales(raices: Array) -> Dictionary:
	var hallados: Dictionary = {}
	for raiz: Node in raices:
		for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null:
				continue
			for s in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(s)
				if m != null and MATERIALES.has(m.resource_name) and not hallados.has(m.resource_name):
					hallados[m.resource_name] = m
	for nombre in MATERIALES:
		if not hallados.has(nombre):
			push_error("Bajada de Terra Fina: no se encuentra el material «%s» en la maqueta" % nombre)
	return hallados


## Construye la escalera. El nodo ya tiene que estar colocado y escalado. Sin `farol` quedan las ménsulas y las luces.
func montar(materiales: Dictionary, farol: Mesh = null, farol_escala := 1.0) -> void:
	_materiales = materiales
	_peldanos()
	_muros()
	_mensulas()
	_volcar(self, "Bajada_")
	_faroles(farol, farol_escala)
	_fondo_oscuro()


## Pasa lo apuntado con `_caja` a una malla por material, colgada de `padre`.
func _volcar(padre: Node3D, prefijo: String) -> void:
	for nombre: String in _sts:
		var malla := MeshInstance3D.new()
		malla.name = prefijo + nombre
		var st: SurfaceTool = _sts[nombre]
		malla.mesh = st.commit()
		if _materiales.has(nombre):
			malla.mesh.surface_set_material(0, _materiales[nombre])
		padre.add_child(malla)
	_sts.clear()


## La pared de roca que cierra por el norte el corte de la maqueta, sobre el hueco de paso, y la luz de día que se ve al fondo. Se llama
## aparte, después de preparar el recorte: no se recorta. Cuelga de `solo_ciudad`, que enciende y apaga el nivel.
func montar_boca() -> void:
	solo_ciudad = Node3D.new()
	solo_ciudad.name = "SoloCiudad"
	add_child(solo_ciudad)
	var medio := MEDIO_ANCHO + GRUESO
	var roca: Array[String] = ["tf_000"]
	_sillares(roca, EJE_X - medio, EJE_X + medio, Z_MEDIO_NORTE - BOCA_GRUESO, Z_MEDIO_NORTE, H_MEDIO + BOCA_DINTEL, BOCA_TOPE)
	_volcar(solo_ciudad, "Boca_")
	var luz := OmniLight3D.new()
	luz.name = "LuzDeDia"
	luz.position = LUZ_DIA_EN
	luz.light_color = LUZ_DIA_COLOR
	luz.light_energy = LUZ_DIA_ENERGIA
	luz.light_specular = 0.1
	# El alcance de una luz no se escala con la raíz.
	luz.omni_range = LUZ_DIA_ALCANCE * ESCALA
	solo_ciudad.add_child(luz)


## En Godot la cara de fuera es la que se recorre en el sentido del reloj.
func _triangulo(st: SurfaceTool, p: Vector3, q: Vector3, r: Vector3, n: Vector3) -> void:
	if (r - p).cross(q - p).dot(n) < 0.0:
		var t := q
		q = r
		r = t
	for punto: Vector3 in [p, q, r]:
		st.set_normal(n)
		st.add_vertex(punto)


func _fondo_oscuro() -> void:
	var q := QuadMesh.new()
	var ancho := (MEDIO_ANCHO + GRUESO) * 2.0
	q.size = Vector2(ancho, TOPE_BAJO_TIERRA - (H_ABAJO - 0.3))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.012, 0.01, 0.014)
	m.disable_fog = true
	fondo = MeshInstance3D.new()
	fondo.name = "FondoOscuro"
	fondo.mesh = q
	fondo.material_override = m
	fondo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fondo.rotation.y = PI
	fondo.position = Vector3(EJE_X, (TOPE_BAJO_TIERRA + H_ABAJO - 0.3) * 0.5, Z_MEDIO_NORTE)
	add_child(fondo)


## Barreras (solo frenan a Mid) a lo largo de los dos muros, el pretil y los pilonos.
func cerrar() -> void:
	for lado: float in [-1.0, 1.0]:
		var ancho := EJE_X + lado * (MEDIO_ANCHO + METE)
		var pie := EJE_X + lado * (MEDIO_PIE + METE)
		_barrera(Vector2(ancho, Z_BARRERA_NORTE), Vector2(ancho, Z_ESTRECHO))
		_barrera(Vector2(ancho, Z_ESTRECHO), Vector2(pie, Z_ESTRECHO))
		_barrera(Vector2(pie, Z_ESTRECHO), Vector2(pie, Z_MARCO))


func _barrera(a: Vector2, b: Vector2) -> void:
	Comun.barrera(_mundo(a), _mundo(b), 0.0)


func _mundo(p: Vector2) -> Vector3:
	return Vector3(position.x + p.x * ESCALA, Terreno3D.alto_suelo, position.z + p.y * ESCALA)


func _peldanos() -> void:
	var x0 := EJE_X - MEDIO_ANCHO
	var x1 := EJE_X + MEDIO_ANCHO
	# El rellano de abajo llega hasta debajo de los pilonos.
	_caja("tf_023", Vector3(EJE_X - MEDIO_PIE - GRUESO, H_ABAJO - 0.3, Z_ESTRECHO), Vector3(EJE_X + MEDIO_PIE + GRUESO, H_ABAJO, Z_MARCO))
	for i in PELDANOS:
		var sur := Z_ESTRECHO - HUELLA * i
		_caja("tf_023", Vector3(x0, H_ABAJO - 0.3, sur - HUELLA), Vector3(x1, H_ABAJO + CONTRAHUELLA * (i + 0.5), sur))
		sur = Z_MEDIO_NORTE - HUELLA * i
		_caja("tf_023", Vector3(x0, H_MEDIO - 0.3, sur - HUELLA), Vector3(x1, H_MEDIO + CONTRAHUELLA * (i + 0.5), sur))
	_caja("tf_023", Vector3(x0, H_ABAJO - 0.3, Z_MEDIO_NORTE), Vector3(x1, H_MEDIO, Z_MEDIO_SUR))
	_caja("tf_023", Vector3(x0, H_MEDIO - 0.3, Z_LOSA), Vector3(x1, H_ARRIBA, Z_ARRIBA))


func _muros() -> void:
	const FOSO: Array[String] = ["tfv_077", "tfv_078", "tfv_079", "tfv_080"]
	const ROCA: Array[String] = ["tf_000"]
	for lado: float in [-1.0, 1.0]:
		var dentro := EJE_X + lado * MEDIO_ANCHO
		var fuera := dentro + lado * GRUESO
		var x0 := minf(dentro, fuera)
		var x1 := maxf(dentro, fuera)
		# El foso: hasta el bordillo donde se ve desde el valle; tapado del hueco al sur.
		_sillares(FOSO, x0, x1, Z_MURO_NORTE, Z_HUECO_SUR, H_MEDIO - 0.3, TOPE_FOSO)
		_sillares(FOSO, x0, x1, Z_HUECO_SUR, Z_MEDIO_NORTE, H_MEDIO - 0.3, TOPE_BAJO_TIERRA)
		# Tramo B y rellano medio, escalonados: al este, muro alto entero; al oeste, pretil abierto a la garganta y muro arriba.
		var bajo: Array[Vector2] = _panos(Z_ESTRECHO, Z_MEDIO_SUR if lado > 0.0 else Z_PRETIL_NORTE)
		var sobre := MURO_SOBRE if lado > 0.0 else PRETIL_SOBRE
		for p in bajo:
			_sillares(ROCA, x0, x1, p.x, p.y, H_ABAJO - 0.3, altura(p.y) + sobre)
		if lado < 0.0:
			_sillares(ROCA, x0, x1, Z_MEDIO_SUR, Z_PRETIL_NORTE, H_ABAJO - 0.3, altura(Z_PRETIL_NORTE) + MURO_SOBRE)
			# La repisa de roca que tapa por arriba la maqueta cortada, entre la garganta y el pretil.
			for p in bajo:
				_caja("tf_000", Vector3(REPISA_X, H_ABAJO - 0.3, p.x), Vector3(x0, altura(p.y) - REPISA_BAJO, p.y))
		_sillares(ROCA, x0, x1, Z_MEDIO_NORTE, Z_MEDIO_SUR, H_ABAJO - 0.3, altura(Z_MEDIO_SUR) + MURO_SOBRE)
		# Los dos pilonos del pie.
		var j := EJE_X + lado * MEDIO_PIE
		var k := j + lado * GRUESO
		_sillares(ROCA, minf(j, k), maxf(j, k), Z_ESTRECHO, Z_MARCO, H_ABAJO - 0.3, H_ABAJO + ALTO_JAMBA)
	# El bordillo del sur del hueco: pasa por encima de la escalera y tapa el corte del suelo.
	var ancho := MEDIO_ANCHO + GRUESO
	var largo := ancho * 2.0
	var n := maxi(1, roundi(largo / SILLAR_LARGO))
	for i in n:
		var a := EJE_X - ancho + largo * i / n
		_caja(FOSO[(i + 1) % 4], Vector3(a + JUNTA, 13.0, Z_HUECO_SUR - GRUESO), Vector3(a + largo / n - JUNTA, TOPE_FOSO, Z_HUECO_SUR))


## Los paños de `PANO` de largo entre `sur` y `norte`, cada uno como (z norte, z sur), desde el sur; el último, lo que quede.
func _panos(sur: float, norte: float) -> Array[Vector2]:
	var res: Array[Vector2] = []
	for i in ceili((sur - norte) / PANO - 0.001):
		res.append(Vector2(maxf(norte, sur - PANO * (i + 1)), sur - PANO * i))
	return res


## Un paño de muro por sillares a tresbolillo, de `z0` (norte) a `z1` (sur) y de `y0` a `y1`, con la junta rehundida.
func _sillares(nombres: Array[String], x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
	# El alma, un centímetro metida, para que la junta no deje ver a través.
	_caja(nombres[nombres.size() - 1], Vector3(x0 + 0.01, y0, z0 + 0.01), Vector3(x1 - 0.01, y1 - 0.01, z1 - 0.01))
	# Las filas se cuentan desde arriba: el tope queda entero.
	var filas := ceili((y1 - y0) / SILLAR_ALTO)
	for f in filas:
		var arriba := y1 - SILLAR_ALTO * f
		var abajo := maxf(y0, arriba - SILLAR_ALTO)
		var z := z0
		var largo := SILLAR_LARGO * (0.5 if f % 2 == 1 else 1.0)
		var i := f
		while z < z1 - 0.02:
			var fin := minf(z + largo, z1)
			_caja(nombres[i % nombres.size()], Vector3(x0, abajo + (JUNTA if f < filas - 1 else 0.0), z + JUNTA), Vector3(x1, arriba - (JUNTA if f > 0 else 0.0), fin - JUNTA))
			z = fin
			largo = SILLAR_LARGO
			i += 1


## Caja maciza de `a` (mínimos) a `b` (máximos), en mm, en la malla del material `nombre`.
func _caja(nombre: String, a: Vector3, b: Vector3) -> void:
	if b.x <= a.x or b.y <= a.y or b.z <= a.z:
		return
	if not _sts.has(nombre):
		var nuevo := SurfaceTool.new()
		nuevo.begin(Mesh.PRIMITIVE_TRIANGLES)
		_sts[nombre] = nuevo
	var st: SurfaceTool = _sts[nombre]
	var v: Array[Vector3] = []
	for i in 8:
		v.append(Vector3(b.x if i & 1 else a.x, b.y if i & 2 else a.y, b.z if i & 4 else a.z))
	for cara: Array in [[Vector3.LEFT, 0, 2, 6, 4], [Vector3.RIGHT, 1, 5, 7, 3], [Vector3.DOWN, 0, 4, 5, 1],
			[Vector3.UP, 2, 3, 7, 6], [Vector3.FORWARD, 0, 1, 3, 2], [Vector3.BACK, 4, 6, 7, 5]]:
		var n: Vector3 = cara[0]
		for tri: Array in [[1, 2, 3], [1, 3, 4]]:
			_triangulo(st, v[cara[tri[0]]], v[cara[tri[1]]], v[cara[tri[2]]], n)


## Las repisas de los faroles, del material del muro de su tramo.
func _mensulas() -> void:
	for f in FAROLES:
		var pared := EJE_X + f.y * MEDIO_ANCHO
		var punta := pared - f.y * MENSULA_VUELO
		var arriba := altura(f.x) + MENSULA_SOBRE_PELDANO
		_caja("tf_000" if f.x >= Z_MEDIO_NORTE else "tfv_078", Vector3(minf(pared, punta), arriba - MENSULA_GRUESO, f.x - MENSULA_LARGO * 0.5),
			Vector3(maxf(pared, punta), arriba, f.x + MENSULA_LARGO * 0.5))


func _faroles(modelo: Mesh, escala: float) -> void:
	for i in FAROLES.size():
		var f := FAROLES[i]
		var x := EJE_X + f.y * (MEDIO_ANCHO - MENSULA_VUELO * 0.5)
		var arriba := altura(f.x) + MENSULA_SOBRE_PELDANO
		# El origen del modelo está en el centro de su base.
		var farol: Node3D = Node3D.new() if modelo == null else MeshInstance3D.new()
		farol.name = "Farol_%d" % (i + 1)
		if modelo != null:
			(farol as MeshInstance3D).mesh = modelo
			farol.scale = Vector3.ONE * escala
		farol.position = Vector3(x, arriba, f.x)
		add_child(farol)
		var luz := OmniLight3D.new()
		luz.name = "Luz_" + String(farol.name)
		luz.position = Vector3(x, arriba + LUZ_SOBRE_MENSULA * escala, f.x)
		luz.light_color = COLOR_FAROL
		luz.light_energy = 0.55
		luz.light_specular = 0.1
		# El alcance de una luz no se escala con la raíz.
		luz.omni_range = 4.29 * ESCALA
		add_child(luz)
	# Los de los pilonos del pie: otro nombre, que no son los de las ménsulas.
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		var en := Vector3(EJE_X + lado * (MEDIO_PIE + GRUESO * 0.5), H_ABAJO + ALTO_JAMBA, (Z_ESTRECHO + Z_MARCO) * 0.5)
		var farol: Node3D = Node3D.new() if modelo == null else MeshInstance3D.new()
		farol.name = "FarolDePie_%d" % (i + 1)
		if modelo != null:
			(farol as MeshInstance3D).mesh = modelo
			farol.scale = Vector3.ONE * escala
		farol.position = en
		add_child(farol)
		var luz := OmniLight3D.new()
		luz.name = "LuzDePie_%d" % (i + 1)
		luz.position = en + Vector3(0.0, LUZ_SOBRE_MENSULA * escala, 0.0)
		luz.light_color = COLOR_FAROL
		luz.light_energy = 0.55
		luz.light_specular = 0.1
		luz.omni_range = 4.29 * ESCALA
		add_child(luz)
