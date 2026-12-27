extends Node3D

## BROCAL DE SILLARES (25/12/2026, Pablo: «rediseña lo que no se entiende por sus propiedades físicas»). Un estanque o una sima acababan en una raya: ahora los rodea un
## bordillo de piedra gastada (arte/gondemunde/go_brocal_*), con algún sillar caído. Solo dibujo: ni colisión ni reglas (asoma 0,12 u).
##   · En RUINAS lo llevan solas todas las cuencas (`; pieza … cuenca`), las simas de dentro (casillas « ») y, en interior, los estanques `~`.
##   · En los demás biomas, solo la cuenca que lo pide con `brocal=si`.
## No se pone donde llega un puente o una pasarela, ni hacia agua, cauce u otra casilla de hueco.

const RUTA: String = "res://arte/gondemunde/go_brocal_%s.glb"
const TRAMOS: Array = ["a", "b", "roto"]
const FUERA: float = 0.17             ## u que se aparta el eje del brocal del canto, hacia el suelo
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const PUENTES: Array = ["puente", "puente_tablas", "pasarela_raices", "compuerta", "balsa"]

var n_tramos: int = 0


## (Sin `class_name`: lo carga puzle.gd con preload.) Lo llama `Puzle3D.iniciar` con las piezas ya creadas. null si en este nivel no hace falta.
static func montar(mundo: Variant, cont: Node, piezas: Array) -> Node3D:
	if cont == null or not (mundo is Object) or not Terreno3D.hay_mundo() or not ResourceLoader.exists(RUTA % "a"):
		return null
	var estilo: Variant = (mundo as Object).get("estilo")        # 27/12/2026: un mundo sin `estilo` da null y String(null) revienta
	var ruinas: bool = ("" if estilo == null else String(estilo)) == "ruinas"
	var huecos: Dictionary = {}
	var pasos: Dictionary = {}
	for pz in piezas:
		var celdas: Array = pz.p.get("celdas", [pz.celda])
		if pz.tipo == "cuenca" and (ruinas or bool(pz.p.get("brocal", false))):
			for c in celdas:
				huecos[c] = true
		elif pz.tipo in PUENTES:
			pasos[pz.celda] = true
			for c in celdas:
				pasos[c] = true
	if ruinas:
		var pre: Variant = (mundo as Object).get("_precipicio")
		if pre is Precipicio3D:
			for c in (pre as Precipicio3D).celdas_hueco:
				huecos[c] = true
		# Los estanques de siempre (`~`), solo en las ruinas de interior: fuera, la orilla es la natural.
		if bool((mundo as Object).get("ruinas_interior")):
			var lado: int = int((mundo as Object).get("_lado"))
			for y in range(lado):
				for x in range(lado):
					if Terreno3D.letra_de(Vector2i(x, y)) == "~":
						huecos[Vector2i(x, y)] = true
	if huecos.is_empty():
		return null
	var b: Node3D = new()
	b.name = "BrocalPiedra"
	cont.add_child(b)
	b.call("_construir", huecos, pasos)
	return b


static func _es_hueco(c: Vector2i, huecos: Dictionary) -> bool:
	if huecos.has(c) or not Terreno3D.en_mapa(c):
		return true
	var l: String = Terreno3D.letra_de(c)
	return l == "~" or l == "c" or l == " " or l == "b"


func _construir(huecos: Dictionary, pasos: Dictionary) -> void:
	var s: float = Terreno3D.casilla
	var tfs: Dictionary = {}
	for h in huecos:
		var c: Vector2i = h
		var lados: Array[Vector2i] = []
		for d in DIRS:
			var n: Vector2i = c + d
			if _es_hueco(n, huecos):
				continue
			lados.append(d)
			if pasos.has(c) or pasos.has(n):
				continue
			var azar: int = absi(hash(Vector4i(c.x, c.y, d.x, d.y)))
			var tipo: String = TRAMOS[2] if azar % 5 == 0 else TRAMOS[azar % 2]
			var p: Vector3 = Terreno3D.centro_de(c, _alto_junto(n)) + Vector3(d.x, 0.0, d.y) * (s * 0.5 + FUERA)
			var giro: float = (0.0 if d.x == 0 else PI * 0.5) + (PI if (azar >> 4) % 2 == 0 else 0.0)
			_mete(tfs, tipo, Transform3D(Basis(Vector3.UP, giro), p))
			n_tramos += 1
		# La esquina de fuera: un sillar de cuña donde se juntan dos lados.
		for i in range(lados.size()):
			for j in range(i + 1, lados.size()):
				var e: Vector2i = lados[i] + lados[j]
				if e == Vector2i.ZERO:
					continue
				var pe: Vector3 = Terreno3D.centro_de(c, _alto_junto(c + lados[i])) + Vector3(e.x, 0.0, e.y) * (s * 0.5 + FUERA)
				_mete(tfs, "esquina", Transform3D(Basis(Vector3.UP, 0.09 * float((c.x * 7 + c.y * 3) % 5 - 2)), pe))
	for tipo in tfs:
		_lote(String(tipo), tfs[tipo] as Array)


static func _alto_junto(n: Vector2i) -> float:
	return Terreno3D.alto_suelo if Terreno3D.letra_de(n) == "#" else Terreno3D.y_pies(n)


static func _mete(tfs: Dictionary, tipo: String, t: Transform3D) -> void:
	if not tfs.has(tipo):
		tfs[tipo] = []
	(tfs[tipo] as Array).append(t)


func _lote(tipo: String, lista: Array) -> void:
	var paquete: PackedScene = load(RUTA % tipo) as PackedScene
	if paquete == null:
		return
	var modelo: Node = paquete.instantiate()
	for m in ([modelo] if modelo is MeshInstance3D else []) + modelo.find_children("*", "MeshInstance3D", true, false):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = (m as MeshInstance3D).mesh
		mm.instance_count = lista.size()
		for i in range(lista.size()):
			mm.set_instance_transform(i, lista[i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "brocal_" + tipo
		mi.multimesh = mm
		add_child(mi)
	modelo.free()
