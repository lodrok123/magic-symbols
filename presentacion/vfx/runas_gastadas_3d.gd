class_name RunasGastadas3D
extends Node3D
## EL MUNDO ESTÁ ESCRITO CON LAS MISMAS RUNAS (22/12/2026, Pablo: «sí a reforzar la identidad»; docs/PROPUESTA_DIBUJO_IDENTIDAD_2026-12-22.md, idea 6). Trazos grabados y gastados en los muros de
## ruina, en el enlosado de Gondemunde y en el suelo de roca de la cueva. (En los cofres se probó: entre sus herrajes no se lee.) Son los MISMOS trazos que dibuja la jugadora en el libro: antes de aprender una ya la ha visto en una pared.
## SOLO AMBIENTAN: no se tocan, no brillan, no reaccionan y no resuelven nada. Por eso no van en los muros de rebote (`; muros_ruina`, que sí mandan) ni a menos de `LEJOS_DE_PUZLE` de una pieza.
## Van con `Decal`, que se pega a la piedra con su relieve; solo en la capa 1 y con poco fondo, para no pintarse sobre quien pase por delante.
## `MS_RUNAS_MUNDO=0` las quita (comparar o medir).

const LADO_PX: int = 96                         ## px del dibujo de una runa
## En piedra oscura, cal vieja con el canto en sombra; en piedra clara, solo la sombra del surco.
const COLOR_CAL := Color(0.62, 0.55, 0.40)
const COLOR_CANTO := Color(0.06, 0.05, 0.04)
const ALFA: float = 0.85
const GRUESO: float = 0.062                       ## medio ancho del trazo, en lados de runa
const LADO: float = 1.05                          ## u: lado de la runa en un muro
const FONDO: float = 0.40                         ## u: lo que entra el decal en la piedra
const MAX_MUROS: int = 14                         ## por nivel
const MAX_CUEVA: int = 5
const SEPARACION: float = 11.0                    ## u entre dos runas de muro
const LEJOS_DE_PUZLE: float = 7.0                 ## u
const MUROS: Array = ["ss_wall_04", "ss_wall_thick_04", "ss_wall_02", "ss_wall_thick_02"]          ## los tramos lisos y altos del pack
## La lengua del mundo: las runas de la ruta, y ninguna retirada (barrera, altura…). Muro y Haz son una sola raya: en una pared no se reconocen como runa.
const RUNAS: Array = ["fuego", "flecha", "agua", "tierra", "rebote", "buscar", "suelo"]
## Gondemunde no es de piezas (lo levanta escenas/gondemunde.gd): [runa, punto del enlosado en metros del estudio, lado]. En la cárcel, el agua que se gana allí; en el patio, camino de la torre, la tierra.
const GONDEMUNDE: Array = [
	["agua", Vector3(0.0, 0.05, 15.6), 1.9],
	["fuego", Vector3(0.0, 0.05, 2.6), 1.7],
	["agua", Vector3(0.0, 0.05, -12.3), 1.7],
	["tierra", Vector3(0.0, 0.05, -21.4), 2.0],
]

static var _dibujos: Dictionary = {}              ## «runa·color» -> [color, normal]

var puestas: Array = []                           ## [runa, Decal, "muro"|"suelo"] (las pruebas)


static func montar(mundo: Node3D) -> RunasGastadas3D:
	if OS.get_environment("MS_RUNAS_MUNDO") == "0":
		return null
	var r := RunasGastadas3D.new()
	r.name = "RunasGastadas3D"
	mundo.add_child(r)
	r._poner.call_deferred(mundo)
	return r


func _poner(mundo: Node3D) -> void:
	await get_tree().process_frame               # las piezas del puzle se montan con el nivel ya hecho
	if not is_instance_valid(mundo) or not is_inside_tree():
		return
	var piezas: Array = []                       # sitios de puzle que no hay que confundir
	for pz: Node in mundo.find_children("*", "Puzle3D", true, false):
		for p: Variant in (pz.get("_piezas") as Dictionary).values():
			piezas.append(Terreno3D.centro_de(p.celda, 0.0))
	if str(mundo.get("estilo")) == "cueva":        # str(): un mundo sin `estilo` da null y String(null) revienta
		_en_suelo_de_cueva(mundo, piezas)
	_en_muros(mundo, piezas)
	var estudio := mundo.get_node_or_null("Gondemunde") as Node3D
	if estudio != null:
		for g in GONDEMUNDE:
			var d: Decal = _decal(String(g[0]), float(g[2]), COLOR_CANTO)
			add_child(d)
			d.global_transform = Transform3D(Basis.IDENTITY, estudio.global_transform * (g[1] as Vector3))
			puestas.append([String(g[0]), d, "suelo"])


func _en_muros(mundo: Node3D, piezas: Array) -> void:
	var props := mundo.get("_props") as Node3D
	if props == null or not mundo.has_method("_en_muros_ruina"):
		return
	var sitios: Array = []
	var tapan: Array = []                            # hiedra y pilares pegados al muro
	for n: Node in props.get_children():
		var id: String = n.scene_file_path.get_file()
		if n is Node3D and (id.contains("ivy") or id.contains("pillar")):
			tapan.append(Vector3((n as Node3D).position.x, 0.0, (n as Node3D).position.z))
	for n: Node in props.get_children():
		var n3 := n as Node3D
		if n3 == null or not MUROS.has(n3.scene_file_path.get_file().get_basename()) or n3.position.y < Terreno3D.y_pies(Terreno3D.celda_de(n3.position)) - 0.4:
			continue                                 # los hundidos (la pared sur cortada) no
		var c: Vector2i = Terreno3D.celda_de(n3.position)
		if mundo.call("_en_muros_ruina", c):
			continue
		var cara: Vector3 = n3.basis.z.normalized()
		# La cara que da al suelo; si dan las dos, la que se ve de frente al avanzar (+Z).
		var a: bool = mundo.call("_suelo_de_cueva", Terreno3D.celda_de(n3.position + cara * Terreno3D.casilla))
		var b: bool = mundo.call("_suelo_de_cueva", Terreno3D.celda_de(n3.position - cara * Terreno3D.casilla))
		if not a and not b:
			continue
		if (b and not a) or (a and b and cara.z < -0.1):
			cara = -cara
		sitios.append([absi(hash(Vector2i(c.x * 31, c.y * 17))), n3.position, cara, String(n3.scene_file_path).contains("thick")])
	sitios.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])       # repartidas, y siempre las mismas en el mismo nivel
	var hechos: Array = []
	for t in sitios:
		if hechos.size() >= MAX_MUROS:
			break
		var p: Vector3 = t[1]
		var plano := Vector3(p.x, 0.0, p.z)
		if hechos.any(func(q: Vector3) -> bool: return q.distance_to(plano) < SEPARACION) or piezas.any(func(q: Vector3) -> bool: return q.distance_to(plano) < LEJOS_DE_PUZLE) \
				or tapan.any(func(q: Vector3) -> bool: return q.distance_to(plano) < 1.1):
			continue
		var runa: String = RUNAS[hechos.size() % RUNAS.size()]
		var d: Decal = _decal(runa, LADO)
		add_child(d)
		d.global_transform = Transform3D(_mirando(t[2]), p + Vector3(0.0, 1.02, 0.0) + (t[2] as Vector3) * (0.2875 if t[3] else 0.145))
		hechos.append(plano)
		puestas.append([runa, d, "muro"])


## La cueva no tiene muros de sillar: van en el suelo de roca, en sitios despejados (nueve casillas de suelo liso, sin nada encima) y lejos de los puzles.
func _en_suelo_de_cueva(mundo: Node3D, piezas: Array) -> void:
	var sitios: Array = []
	var mapa: Array = Terreno3D.mapa
	for y in range(1, mapa.size() - 1):
		for x in range(1, String(mapa[y]).length() - 1):
			var c := Vector2i(x, y)
			var lisa: bool = true
			for k in range(9):
				lisa = lisa and Terreno3D.letra_de(c + Vector2i(k % 3 - 1, k / 3 - 1)) == "."
			if lisa:
				sitios.append([absi(hash(Vector2i(x * 31, y * 17))), Terreno3D.centro_de(c, Terreno3D.y_pies(c))])
	sitios.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var encima: Array = []                           # cajas de lo que hay por el suelo (lo muy grande, como el propio suelo o los lotes, no cuenta)
	for g: Node in mundo.find_children("*", "MeshInstance3D", true, false):
		var gi := g as MeshInstance3D
		if gi.mesh != null and gi.is_visible_in_tree():
			var caja: AABB = gi.global_transform * gi.get_aabb()
			if maxf(caja.size.x, caja.size.z) < 9.0:
				encima.append(caja)
	var hechos: Array = []
	for t in sitios:
		if hechos.size() >= MAX_CUEVA:
			break
		var p: Vector3 = t[1]
		var plano := Vector3(p.x, 0.0, p.z)
		if hechos.any(func(q: Vector3) -> bool: return q.distance_to(plano) < SEPARACION * 1.5) or piezas.any(func(q: Vector3) -> bool: return q.distance_to(plano) < LEJOS_DE_PUZLE):
			continue
		var hueco := AABB(p + Vector3(-0.8, 0.05, -0.8), Vector3(1.6, 0.6, 1.6))
		if encima.any(func(q: AABB) -> bool: return q.intersects(hueco)):
			continue
		var runa: String = RUNAS[hechos.size() % RUNAS.size()]
		var d: Decal = _decal(runa, 1.7)
		add_child(d)
		d.position = p
		hechos.append(plano)
		puestas.append([runa, d, "suelo"])


## Un `Decal` proyecta hacia su -Y: su +Y sale de la piedra y su -Z es lo de arriba del dibujo.
static func _mirando(cara: Vector3) -> Basis:
	var x: Vector3 = Vector3.UP.cross(cara).normalized()          # la cara nunca es vertical: el suelo usa `Basis.IDENTITY`
	return Basis(x, cara, x.cross(cara))


static func _decal(runa: String, lado: float, fondo: Color = COLOR_CAL) -> Decal:
	var d := Decal.new()
	d.size = Vector3(lado, FONDO, lado)
	var t: Array = dibujo(runa, fondo)
	d.texture_albedo = t[0]
	d.texture_normal = t[1]
	d.albedo_mix = 1.0
	d.normal_fade = 0.35                         # no se dobla por los cantos
	d.upper_fade = 0.6
	d.lower_fade = 0.6
	d.cull_mask = 1
	d.distance_fade_enabled = true
	d.distance_fade_begin = 26.0
	d.distance_fade_length = 6.0
	return d


## El dibujo de una runa gastada: [color con alfa, normales del surco]. Se hace una vez por runa.
static func dibujo(runa: String, fondo: Color = COLOR_CAL) -> Array:
	var clave: String = "%s·%s" % [runa, fondo.to_html(false)]
	if _dibujos.has(clave):
		return _dibujos[clave]
	var polis: Array = LibroRojo.polilineas(runa)
	var ruido := FastNoiseLite.new()
	ruido.seed = hash(runa)
	ruido.frequency = 0.055
	var color := Image.create(LADO_PX, LADO_PX, false, Image.FORMAT_RGBA8)
	var alto := Image.create(LADO_PX, LADO_PX, false, Image.FORMAT_RGBA8)
	for y in range(LADO_PX):
		for x in range(LADO_PX):
			var q: Vector2 = (Vector2(x, y) + Vector2(0.5, 0.5)) / float(LADO_PX) * 1.25 - Vector2(0.625, 0.625)       # con margen: la runa ocupa el 80 %
			var dist: float = 10.0
			for l: PackedVector2Array in polis:
				for i in range(l.size() - 1):
					dist = minf(dist, q.distance_to(Geometry2D.get_closest_point_to_segment(q, l[i], l[i + 1])))
			var n: float = ruido.get_noise_2d(x, y)          # -1..1: donde baja, la piedra ha perdido el trazo
			var surco: float = smoothstep(GRUESO, GRUESO * 0.35, dist + n * 0.012) * smoothstep(-0.42, -0.02, n + 0.12)
			color.set_pixel(x, y, Color(COLOR_CANTO.lerp(fondo, smoothstep(0.75, 1.0, surco) * 0.9), surco * ALFA))
			var h: float = 1.0 - surco * 0.6
			alto.set_pixel(x, y, Color(h, h, h, 1.0))
	color.generate_mipmaps()
	alto.bump_map_to_normal_map(3.0)
	alto.generate_mipmaps()
	_dibujos[clave] = [ImageTexture.create_from_image(color), ImageTexture.create_from_image(alto)]
	return _dibujos[clave]