extends RefCounted
## 12/12/2026 (Pablo: «Puedes crear corrales de animales fuera (incluso añadir un jabalí no agresivo para aprovechar el modelo)»).
## Después (Pablo, 12/12: «Mételo todo dentro del pueblo. Amplía el pueblo»): con la empalizada ampliada, los dos corrales van DENTRO:
##   · el grande, en la loma del sureste (planta 5), al sur del obrador: el jabalí manso que pasea, un cerdo, el abrevadero y el comedero;
##   · el pequeño, en la hondonada del suroeste (planta 3), al sur de Sabela: la vaca rubia tumbada y otro cerdo.
## La cerca es la de troncos y cuerdas de Meshy (arte/meshy/piezas/valla.glb), con el material del juego (Ocluso3D) y la madera parda de la
## fase 1. Cada lado lleva un cuerpo en la capa de lo sólido: los corrales están cerrados y la jugadora no entra.
## Se monta desde escenas/monte_sumicio_mundo.gd (_antes_de_cargar_partida). `ACTIVO = false` o `-- sumicio-sin-corrales`: sin corrales.

const JabaliManso = preload("res://escenas/jabali_manso.gd")

static var activo: bool = not OS.get_cmdline_user_args().has("sumicio-sin-corrales")

const VALLA := "res://arte/meshy/piezas/valla.glb"
const TRAMO := 1.55                 ## m que mide cada tramo de cerca (la pieza se escala igual en los tres ejes: no se deforma)
const ALTO_CHOQUE := 1.0
const GRUESO_CHOQUE := 0.3
const TINTE_MADERA := Color(0.80, 0.76, 0.78)   ## la cerca de Meshy es clara y anaranjada: la madera parda de la fase 1
const ATREZO := "res://arte/sh_assets/atrezo/sh_%s.glb"
const ESCALA_ATREZO := 0.42
const TINTE_ATREZO := Color(0.74, 0.61, 0.51)   ## TINTE «contenedor» del atrezo × ATREZO_TINTE de la fase 1

## Rectángulos en el plano (x, z) del mundo, dentro del círculo de la empalizada (centro (26,45; 26,45), radio 24,4 m) con más de 1 m de holgura
## para la hierba de su pie: el grande, casillas 17-19 × 14-17 (loma a planta 5); el pequeño, 2-4 × 13-15 (hondonada a planta 3).
## Casillas: floor(p / 2,3). Ninguna esquina sobre casilla vacía (lo comprueba herramientas/prueba_corrales_sumicio.gd).
const CORRALES := [
	{"nombre": "CorralGrande", "rect": Rect2(39.4, 33.4, 5.4, 7.0),
		"animales": [["jabali", Vector2(0.5, 0.45), 0.0], ["cerdo", Vector2(0.25, 0.8), 2.4]],
		"cosas": [["barril_bajo", Vector2(0.12, 0.14), 0.3], ["cajon_abierto", Vector2(0.86, 0.12), 1.2], ["troncos", Vector2(0.84, 0.88), 0.2]]},
	{"nombre": "CorralPequeno", "rect": Rect2(6.0, 31.5, 4.5, 5.0),
		"animales": [["vaca", Vector2(0.5, 0.42), 2.0], ["cerdo", Vector2(0.62, 0.82), -0.8]],
		"cosas": [["barril_bajo", Vector2(0.16, 0.85), 0.0]]},
]

static var recuento := {}


const LeccionAgua = preload("res://nucleo/leccion_agua.gd")

static func montar(mundo: Node3D) -> void:
	if not activo or not ResourceLoader.exists(VALLA):
		return
	var raiz := Node3D.new()
	raiz.name = "Corrales"
	mundo.add_child(raiz)
	recuento = {"tramos": 0, "animales": 0, "cosas": 0}
	var mats := {}
	for d in CORRALES:
		var r: Rect2 = d["rect"]
		var corral := Node3D.new()
		corral.name = String(d["nombre"])
		raiz.add_child(corral)
		var esquinas := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4:
			# 01/01/2027: en la lección de agua, el tramo central del lado sur del corral grande es el abrevadero (la pared de choque sigue entera).
			var hueco := 1 if LeccionAgua.activa and i == 2 and corral.name == "CorralGrande" else -1
			_lado(corral, esquinas[i], esquinas[(i + 1) % 4], mats, hueco)
		for a in d["animales"]:
			var p := _punto(r, a[1])
			if String(a[0]) == "jabali":
				JabaliManso.poner(corral, p, r.grow(-0.9), mundo)
			else:
				AnimalVivo.poner(corral, String(a[0]), p, float(a[2]))
			recuento["animales"] += 1
		for c in d["cosas"]:
			_cosa(corral, String(c[0]), _punto(r, c[1]), float(c[2]), mats)
	_despejar(mundo)


## Punto del suelo en las coordenadas relativas `f` (0..1) del rectángulo.
static func _punto(r: Rect2, f: Vector2) -> Vector3:
	var p := Vector3(r.position.x + r.size.x * f.x, 0.0, r.position.y + r.size.y * f.y)
	p.y = suelo(p)
	return p


static func suelo(p: Vector3) -> float:
	return Terreno3D.y_pies(Terreno3D.celda_de(p)) + Terreno3D.realce_en(p)


## Un lado de la cerca: n tramos iguales de la pieza de Meshy (largo en su X local) y un cuerpo sólido de punta a punta.
static func _lado(padre: Node3D, a: Vector2, b: Vector2, mats: Dictionary, hueco: int = -1) -> void:
	var escena := load(VALLA) as PackedScene
	var largo := a.distance_to(b)
	var n := maxi(1, roundi(largo / TRAMO))
	var dir := (b - a) / largo
	var giro := -atan2(dir.y, dir.x)            # la X local de la pieza a lo largo del lado
	for i in n:
		if i == hueco:
			continue
		var m := (a + (b - a) * ((float(i) + 0.5) / float(n)))
		var pieza := escena.instantiate() as Node3D
		padre.add_child(pieza)
		var caja := _caja(pieza)
		var k := (largo / float(n)) / maxf(caja.size.x, 0.01)
		pieza.scale = Vector3.ONE * k
		pieza.rotation.y = giro + (PI if i % 2 == 1 else 0.0)     # uno de cada dos, del revés: que no se repita el mismo nudo
		var p := Vector3(m.x, 0.0, m.y)
		p.y = suelo(p)
		# El centro de su caja sobre el punto del lado y su base en el suelo, hundida un poco (los postes no flotan en la cuesta).
		pieza.global_position = p - pieza.global_basis * Vector3(caja.get_center().x, caja.position.y, caja.get_center().z) + Vector3.DOWN * 0.04
		_material(pieza, TINTE_MADERA, mats)
		recuento["tramos"] += 1
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "Solido"
	cuerpo.collision_layer = Terreno3D.CAPA_SOLIDO
	cuerpo.collision_mask = 0
	cuerpo.add_to_group("bloquea")
	var cs := CollisionShape3D.new()
	var caja_choque := BoxShape3D.new()
	caja_choque.size = Vector3(largo + GRUESO_CHOQUE, ALTO_CHOQUE, GRUESO_CHOQUE)
	cs.shape = caja_choque
	cuerpo.add_child(cs)
	padre.add_child(cuerpo)
	var centro := Vector3((a.x + b.x) * 0.5, 0.0, (a.y + b.y) * 0.5)
	centro.y = suelo(centro) + ALTO_CHOQUE * 0.5
	cuerpo.global_position = centro
	cuerpo.rotation.y = giro


static func _cosa(padre: Node3D, nombre: String, p: Vector3, giro: float, mats: Dictionary) -> void:
	var ruta := ATREZO % nombre
	if not ResourceLoader.exists(ruta):
		return
	var cosa := (load(ruta) as PackedScene).instantiate() as Node3D
	padre.add_child(cosa)
	cosa.scale = Vector3.ONE * ESCALA_ATREZO
	cosa.rotation.y = giro
	cosa.global_position = p
	_material(cosa, TINTE_ATREZO, mats)
	recuento["cosas"] += 1


static func _material(raiz: Node, tinte: Color, mats: Dictionary) -> void:
	for h in raiz.find_children("*", "MeshInstance3D", true, false):
		var mi := h as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var orig := mi.mesh.surface_get_material(s)
			if orig == null:
				continue
			var clave := [orig, tinte]
			if not mats.has(clave):
				var conv: Material = Ocluso3D.convertir(orig)
				if conv is ShaderMaterial and (conv as ShaderMaterial).get_shader_parameter("color") is Color:
					(conv as ShaderMaterial).set_shader_parameter("color", ((conv as ShaderMaterial).get_shader_parameter("color") as Color) * tinte)
				elif conv is StandardMaterial3D:
					conv = conv.duplicate()
					(conv as StandardMaterial3D).albedo_color *= tinte
				mats[clave] = conv
			mi.set_surface_override_material(s, mats[clave])


static func _caja(raiz: Node3D) -> AABB:
	var caja := AABB()
	var primera := true
	for h in raiz.find_children("*", "MeshInstance3D", true, false):
		var mi := h as MeshInstance3D
		var c: AABB = (raiz.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		caja = c if primera else caja.merge(c)
		primera = false
	return caja


## La vegetación y el atrezo del pueblo se siembran sin saber de los corrales: se quita lo que caiga dentro o encima de la cerca
## (rocas con choque, matorral, juncos). Las matas de hierba (MultiMesh) se quedan: un corral tiene hierba.
static func _despejar(mundo: Node3D) -> void:
	var quitados := 0
	for nombre in ["Vegetacion", "AtrezoSH"]:
		var r: Node = null
		for i in 120:
			r = mundo.find_child(nombre, true, false)
			if r != null and r.get_child_count() > 0:
				break
			await mundo.get_tree().process_frame
			if not is_instance_valid(mundo):
				return
		if r == null:
			continue
		for h in r.get_children():
			if not (h is Node3D) or h is MultiMeshInstance3D:
				continue
			var g := (h as Node3D).global_position
			for d in CORRALES:
				if (d["rect"] as Rect2).grow(0.6).has_point(Vector2(g.x, g.z)):
					h.queue_free()
					quitados += 1
					break
	recuento["despejados"] = quitados
	print("Corrales de Sumicio: ", recuento)
