extends RefCounted
## Cambia los nodos marcados de la maqueta (meta `pieza_meshy`) por el modelo de Meshy correspondiente, instanciado como ESCENA: el .scn
## exportado guarda solo la referencia, no los triángulos ni las texturas. Los nodos los pone la maqueta parcheada por `piezas_meshy.py`;
## quién decide a qué escena va cada uno es el exportador (igual que con el resto de la maqueta).

const CARPETA_PIEZAS := "res://arte/meshy/piezas/"
## Meshy entrega algunas piezas giradas sobre la vertical (medido en las caras de atrás): grados que las ponen de frente a +Z.
const GIRO := {
	"puerta_arco_ventanuco": -26.5,
	"puerta_arco_verde": -23.5,
	"porton_doble_trisquel": -12.0,
	"barandilla_balaustres": -4.0,
	"balcon_aspas": 10.0,
	"mensula_voluta": 6.0,
}

## Cara de atrás y de delante de la hoja de una puerta ya enderezada (medido), en unidades del modelo.
const HOJA_Z := Vector2(-0.033, 0.025)
## "pieza escena" -> cuántas se han colocado (lo imprime el ensayo).
static var cuenta: Dictionary = {}


## Instancia la pieza de `nodo` con la transformación global `t` bajo `destino`; `duena` es la raíz que se guarda (si no es `destino`).
static func colocar(nodo: Node3D, t: Transform3D, destino: Node3D, duena: Node = null) -> Node3D:
	var id: String = nodo.get_meta("pieza_meshy")
	var pieza := (load(CARPETA_PIEZAS + id + ".glb") as PackedScene).instantiate() as Node3D
	pieza.name = "Pieza_%s_%d" % [id, destino.get_child_count()]
	pieza.transform = t * _enderezo(id)
	destino.add_child(pieza)
	pieza.owner = duena if duena != null else destino
	var donde := String((duena if duena != null else destino).name) + ("/" + String(destino.name) if duena != null else "")
	var clave := "%s %s" % [id, donde]
	cuenta[clave] = int(cuenta.get(clave, 0)) + 1
	return pieza


static func _enderezo(id: String) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(GIRO.get(id, 0.0)))), Vector3.ZERO)


## Antes de medir el suelo en la maqueta: cada pieza estorba con su envolvente convexa (por exceso: nunca estorba menos que el modelo),
## en la capa de física del valle. Las puertas, solo con la hoja (caja hasta su cara, sin aldabas ni remaches): con la envolvente, el
## rellano del portón del templo se quedaba sin medir. Cuelga del nodo marcado, así que no se exporta.
static func fisica(raiz: Node) -> void:
	var formas: Dictionary = {}      ## id -> Array de [forma, transformación dentro del glb]
	var puestas := 0
	for nodo: Node in raiz.find_children("*", "Node3D", true, false):
		# El portón no: detrás lleva un tablero en el sitio de los tablones, y es ese el que estorba (ver piezas_meshy.py).
		if not nodo.has_meta("pieza_meshy") or nodo.get_meta("pieza_meshy") == "porton_doble_trisquel":
			continue
		var id: String = nodo.get_meta("pieza_meshy")
		if not formas.has(id):
			var modelo := (load(CARPETA_PIEZAS + id + ".glb") as PackedScene).instantiate() as Node3D
			var lista: Array = []
			var hoja := id.begins_with("puerta_")
			var limites := AABB()
			for mi: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
				var dentro := Transform3D.IDENTITY
				var n: Node3D = mi
				while n != modelo:
					dentro = n.transform * dentro
					n = n.get_parent() as Node3D
				limites = dentro * mi.mesh.get_aabb() if limites.size == Vector3.ZERO else limites.merge(dentro * mi.mesh.get_aabb())
				if not hoja:
					lista.append([mi.mesh.create_convex_shape(true, false), dentro])
			if hoja:
				var caja := BoxShape3D.new()
				caja.size = Vector3(limites.size.x * 0.9, limites.size.y, HOJA_Z.y - HOJA_Z.x)
				lista.append([caja, Transform3D(Basis.IDENTITY, Vector3(0.0, limites.get_center().y, (HOJA_Z.x + HOJA_Z.y) * 0.5))])
			modelo.free()
			formas[id] = lista
		var cuerpo := StaticBody3D.new()
		cuerpo.collision_layer = 1
		cuerpo.collision_mask = 0
		# La caja de una puerta ya está medida de frente: no lleva el giro que endereza el modelo.
		cuerpo.transform = Transform3D.IDENTITY if id.begins_with("puerta_") else _enderezo(id)
		nodo.add_child(cuerpo)
		for par: Array in formas[id]:
			var forma := CollisionShape3D.new()
			forma.shape = par[0]
			forma.transform = par[1]
			cuerpo.add_child(forma)
		puestas += 1
	print("FÍSICA de piezas: ", puestas)


## Compara el suelo medido y el mapa del ensayo (`ensayo`) y del control medido hoy sin piezas (`control`) con los del juego.
static func comparar(control: String, ensayo: String) -> void:
	var actual := "res://arte/terra_fina_pueblo/valle_suelo.res"
	var mapa_actual := "res://mundo/datos_nivel/mapas/TerraFinaValle.txt"
	_comparar_suelo("juego -> control (cajas, medido hoy)", actual, control + "valle_suelo.res")
	_comparar_suelo("control -> ensayo (efecto de las piezas)", control + "valle_suelo.res", ensayo + "valle_suelo.res")
	_comparar_suelo("juego -> ensayo", actual, ensayo + "valle_suelo.res")
	_comparar_mapa("juego -> control", mapa_actual, control + "TerraFinaValle.txt")
	_comparar_mapa("juego -> ensayo", mapa_actual, ensayo + "TerraFinaValle.txt")
	print("COMPARADO")


static func _comparar_suelo(titulo: String, a: String, b: String) -> void:
	var ra: Resource = load(a)
	var rb: Resource = load(b)
	var ha: PackedFloat32Array = ra.get_meta("alturas")
	var hb: PackedFloat32Array = rb.get_meta("alturas")
	var ancho: int = ra.get_meta("ancho")
	var grupos: Dictionary = {}      ## [qué, metro x, metro z] -> nodos
	var total := {"perdidos": 0, "ganados": 0, "cota": 0}
	var pisables := 0
	var hondos := 0          ## perdidos sin ningún vecino pisable: un mordisco de más de un nodo (un paso que se estrecha de verdad)
	var salto := 0.0
	for i in ha.size():
		var va := ha[i] > -999.0
		var vb := hb[i] > -999.0
		if vb:
			pisables += 1
		var que := ""
		if va and not vb:
			que = "perdidos"
		elif vb and not va:
			que = "ganados"
		elif va and absf(ha[i] - hb[i]) > 0.02:
			que = "cota"
		if que == "":
			continue
		if que == "cota":
			salto = maxf(salto, absf(ha[i] - hb[i]))
		if que == "perdidos" and not [i - 1, i + 1, i - ancho, i + ancho].any(func(v: int) -> bool: return v >= 0 and v < hb.size() and hb[v] > -999.0):
			hondos += 1
		total[que] += 1
		var x: float = float(ra.get_meta("x0")) + (i % ancho) * float(ra.get_meta("paso"))
		var z: float = float(ra.get_meta("z0")) + (i / ancho) * float(ra.get_meta("paso"))
		if que == "cota" and absf(ha[i] - hb[i]) > 0.3:
			print("   otra altura en x=", x, " z=", z, ": ", snappedf(ha[i], 0.01), " -> ", snappedf(hb[i], 0.01))
		if que == "perdidos" and not [i - 1, i + 1, i - ancho, i + ancho].any(func(v: int) -> bool: return v >= 0 and v < hb.size() and hb[v] > -999.0):
			print("   perdido sin vecino en x=", x, " z=", z, " cota ", snappedf(ha[i], 0.01))
		var clave := [que, roundi(x / 2.0) * 2, roundi(z / 2.0) * 2]
		grupos[clave] = int(grupos.get(clave, 0)) + 1
	print("SUELO ", titulo, ": pisables ", pisables, " · ", total, " · perdidos sin vecino pisable ", hondos, " · mayor cambio de cota ", snappedf(salto, 0.001), " · origen ", ra.get_meta("origen"), " -> ", rb.get_meta("origen"))
	for c: Array in grupos:
		print("   ", c[0], " cerca de x=", c[1], " z=", c[2], ": ", grupos[c])


static func _comparar_mapa(titulo: String, a: String, b: String) -> void:
	var fa := _filas(a)
	var fb := _filas(b)
	var cambios: PackedStringArray = []
	for y in maxi(fa.size(), fb.size()):
		var la: String = fa[y] if y < fa.size() else ""
		var lb: String = fb[y] if y < fb.size() else ""
		for x in maxi(la.length(), lb.length()):
			if la.substr(x, 1) != lb.substr(x, 1):
				cambios.append("(%d, %d) %s->%s" % [x, y, la.substr(x, 1), lb.substr(x, 1)])
	print("MAPA ", titulo, ": ", cambios.size(), " casillas cambiadas ", ", ".join(cambios))


static func _filas(ruta: String) -> PackedStringArray:
	var filas: PackedStringArray = []
	for linea in FileAccess.get_file_as_string(ruta).split("\n"):
		if linea != "" and not linea.begins_with(";"):
			filas.append(linea.strip_edges())
	return filas


static func imprimir() -> void:
	var claves := cuenta.keys()
	claves.sort()
	for c: String in claves:
		print("PIEZA ", c, " ", cuenta[c])
