extends RefCounted
## Montaje modular de Terra Fina. La cuadrícula determina la huella y la altura de cada pieza.
const Kit = preload("res://laboratorios/terra_fina_pueblo/conjuntos_pueblo.gd")
const MODULOS := preload("res://arte/meshy/terra_fina/modulos.glb")
const LADERA := preload("res://arte/meshy/terra_fina/ladera.glb")
const CHORRO := preload("res://laboratorios/identidad_cueva/chorro_boca.gdshader")
var parcelas: Dictionary = {}
var ocupadas: Dictionary = {}
var repisas: Dictionary = {}
var m: Node
var eje := 9
var radio_templo := 2
var semilla := 0
var subidas: Dictionary = {}
var mallas: Dictionary = {}
var _materiales: Dictionary = {}
var _piedra: StandardMaterial3D
var _modelos: Dictionary = {}


static func plano(nivel: String):
	var p = new()
	for linea in FileAccess.get_file_as_string(HorneadorNivel.ruta_mapa(nivel)).split("\n"):
		var campos := linea.strip_edges().split(" ", false)
		if campos.size() != 5 or campos[0] != ";":
			continue
		match campos[1]:
			"huerto", "cauce":
				var origen := Vector2i(int(campos[2]), int(campos[3]))
				var tam := Vector2i(int(campos[4]), 2 if campos[1] == "cauce" else 1)
				p.parcelas[origen] = Rect2i(origen, tam)
				for dx in tam.x:
					for dy in tam.y:
						p.ocupadas[origen + Vector2i(dx, dy)] = true
			"pueblo":
				p.eje = int(campos[2])
				p.radio_templo = maxi(1, int(campos[3]))
				p.semilla = int(campos[4])
			"escalera":
				var fila := int(campos[2])
				if not p.subidas.has(fila):
					p.subidas[fila] = []
				p.subidas[fila].append([int(campos[3]), int(campos[4])])
	return p


func montar(mundo: Node, raiz: Node3D, mapa: PackedStringArray, s: float, alto: float) -> void:
	m = mundo
	for conjunto: PackedScene in [MODULOS, LADERA]:
		var lote := conjunto.instantiate()
		for pieza in lote.find_children("*", "MeshInstance3D", true, false):
			mallas[String(pieza.name)] = pieza.mesh
		lote.free()
	_montar_ladera(raiz, s)
	for y in range(int(m.get("_alto"))):
		var x := 0
		while x < int(m.get("_ancho")):
			if mapa[y][x] == "H":
				if mapa[y].substr(x, 2) != "HH":
					push_error("Falta la segunda H en %s" % Vector2i(x, y))
				else:
					_poner_casa_cueva(Vector2i(x, y), s)
					x += 1
			elif mapa[y][x] == "b" and y + 1 < mapa.size() and mapa[y + 1][x] == "b" and (y == 0 or mapa[y - 1][x] != "b") and (y + 2 >= mapa.size() or mapa[y + 2][x] != "b"):
				_puente(x, y, s, alto)
			x += 1
	for modelo in _modelos.values():
		modelo.free()
	_modelos.clear()
	_templo(raiz, s)
	_escalinatas(raiz, s)
	_bancales(raiz, mapa, s)


func _templo(raiz: Node3D, s: float) -> void:
	var y_meseta := Terreno3D.y_pies(Vector2i(eje, 1))
	Kit.caja(raiz, Vector3((eje + 0.5) * s, y_meseta - 0.4, s * 0.5), Vector3((2 * radio_templo + 1) * s, 0.8, s), Color("766144"))
	for i in range(-radio_templo, radio_templo + 1):
		var pieza := Kit.crear("castillo_torre" if absi(i) == radio_templo else ("castillo_porton" if i == 0 else "castillo_lienzo"))
		pieza.position = Vector3((eje + 0.5) * s + i * s, y_meseta, s * 0.99)
		if absi(i) == radio_templo:
			for parte in pieza.get_children():
				if parte.has_meta("falta"):
					parte.free()
			_modulo(pieza, "Torre", Vector3(0, Kit.A * 3 - 0.18, -s/2), 2.92)
		raiz.add_child(pieza)


func orillas_senda(raiz: Node3D, s: float, relieve: RefCounted) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91 + semilla
	var usados: Array[Vector3] = []
	for i in 560:
		var pie := Vector3(rng.randf_range(1.4, 17.6) * s, 0, rng.randf_range(1.8, 17.65) * s)
		var c := Terreno3D.celda_de(pie)
		if Terreno3D.altura_en(c) == 0 or ocupadas.has(c) or Terreno3D.bloqueada(c):
			continue
		var libre := true
		for fila: int in subidas:
			if c.y < fila or c.y > fila + 1:
				continue
			for tramo in subidas[fila]:
				if c.x >= tramo[0] and c.x < tramo[0] + tramo[1]:
					libre = false
		if not libre or not relieve.en_margen(pie):
			continue
		pie.y = Terreno3D.y_superficie(pie)
		for otro in usados:
			if pie.distance_squared_to(otro) < 3.8:
				libre = false
				break
		if not libre:
			continue
		usados.append(pie)
		if usados.size() % 3 == 0:
			var canto := _modulo(raiz, "Risco", pie - Vector3.UP * 0.27, rng.randf_range(1.35, 2.45))
			canto.rotation.y = rng.randf_range(-1.3, 1.3)
			canto.scale.y = rng.randf_range(0.9, 1.48)
		else:
			_jardin(raiz, pie, 471 + i)


func _bancales(raiz: Node3D, mapa: PackedStringArray, s: float) -> void:
	for fila in range(1, int(m.get("_alto")) - 1):
		for x in range(1, int(m.get("_ancho")) - 1):
			var norte := Vector2i(x, fila - 1)
			if mapa[fila][x] != "#" or Terreno3D.altura_en(norte) == 0:
				continue
			var y := Terreno3D.y_pies(norte)
			var base := Terreno3D.y_pies(Vector2i(x, fila + 1))
			var risco := _modulo(raiz, "Risco", Vector3((x + 0.5) * s, base - 0.18, (fila + 0.5) * s), s * 1.18)
			risco.scale.y = maxf(2.95, (y - base + 0.8 + 0.52 * sin(x * 1.8)) / 0.49)
			risco.scale.z = s / 0.42
			risco.rotation.y = 0.12 * sin(x * 3.7 + fila)
			risco.position.z += 0.22 * sin(x * 1.9)


func _montar_ladera(raiz: Node3D, s: float) -> void:
	var bloqueadas: Dictionary = m.get("_bloqueadas")
	for c: Vector2i in ocupadas:
		bloqueadas[c] = true
	for parcela: Rect2i in parcelas.values():
		var c := parcela.position
		var pie := Vector3((c.x + parcela.size.x * 0.5) * s, Terreno3D.y_pies(c) - 0.07, (c.y + parcela.size.y * 0.5) * s)
		pie.y += Terreno3D.relieve_terreno_en(pie)
		var ancho := s * parcela.size.x
		if parcela.size.y == 1:
			var respaldo := _modulo(raiz, "Risco", pie + Vector3(0, -0.85, -s * 0.51), ancho * 1.19)
			respaldo.scale = Vector3(ancho * 1.24, 10.1, 4.5)
			var huerto := _modulo(raiz, "Huerto", pie, ancho)
			huerto.scale = Vector3(ancho, 4.25, s / 0.977)
		else:
			var cauce := _modulo(raiz, "Cauce", pie, ancho)
			cauce.scale.z = s * parcela.size.y / 0.922
			_corriente(cauce)
	# Revestir los tres frentes visibles de cada saliente, incluidos los retornos laterales.
	for fila in range(1, 18):
		for x in range(1, int(m.get("_ancho")) - 1):
			var celda := Vector2i(x, fila)
			if ocupadas.has(celda) or Terreno3D.altura_en(celda) == 0:
				continue
			for dir: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
				var vec := celda + dir
				var salto := Terreno3D.y_pies(vec) - Terreno3D.y_pies(celda)
				if salto < 0.5:
					continue
				var paso := false
				for tramo in subidas.get(fila, []):
					if x >= tramo[0] and x < tramo[0] + tramo[1]:
						paso = true
				if paso:
					continue
				var centro := Terreno3D.centro_de(celda, Terreno3D.y_pies(celda) - 0.18)
				var normal := Vector3(-dir.x, 0, -dir.y)
				var fase := sin(x * 71.3 + fila * 19.7)
				var risco := _modulo(raiz, "Risco", centro - normal * (s * 0.46 + 0.12 * fase), s)
				risco.rotation.y = atan2(normal.x, normal.z) + 0.24 * fase
				risco.scale = Vector3(s * (1.22 + 0.09 * fase), (salto + 0.48 + Terreno3D.relieve_terreno_en(risco.position)) / 0.48, 3.0 + fase * 0.98)
	# Crestas asimétricas que cierran el valle y se funden con los flancos de las terrazas.
	for lado in [-1, 1]:
		for i in 12:
			var z := (i * 1.62 + 0.5) * s
			var x := -1.6 if lado < 0 else float(m.get("_ancho")) * s + 1.6
			var fase := sin(i * 2.8 + lado)
			var alto := maxf(4.0, 17.0 - i * 1.14 + 2.4 * fase)
			var roca := _modulo(raiz, "Risco", Vector3(x, -0.5, z), 6.4)
			roca.rotation.y = -lado * PI * 0.5 + 0.25 * fase
			roca.scale = Vector3(6.7 + fase, alto / 0.51, 14.0 + fase * 2.4)
	for i in 8:
		var roca := _modulo(raiz, "Risco", Vector3(i * 6.4, Terreno3D.y_pies(Vector2i(eje, 1)) - 1.0, -3.2 + sin(i * 4.0)), 9.0)
		roca.scale = Vector3(9.4, 10.0 + 5.0 * cos(i * 2.8), 13.0)


## Perfil local medido en el eje del cauce de Meshy, desde la fuente hasta el río.
## El agua se dibuja aparte, con el shader de la cascada de la cueva.
func _corriente(cauce: MeshInstance3D) -> void:
	var perfil := [
		Vector3(0.06, 0.52, -0.41), Vector3(0.04, 0.524, -0.26),
		Vector3(0.02, 0.51, -0.205), Vector3(0.01, 0.36, -0.153),
		Vector3(0, 0.35, 0.01), Vector3(0, 0.332, 0.044),
		Vector3(0, 0.18, 0.095), Vector3(-0.02, 0.169, 0.203),
		Vector3(-0.02, 0.15, 0.23), Vector3(0, 0.065, 0.285),
		Vector3(0.018, 0.057, 0.38), Vector3(0.01, 0.052, 0.446), Vector3(-0.02, 0.033, 0.51),
		Vector3(-0.028, 0.022, 0.57), Vector3(-0.014, -0.02, 0.63)]
	var anchos := [0.048, 0.062, 0.067, 0.104, 0.125, 0.084, 0.139, 0.128,
		0.093, 0.16, 0.183, 0.113, 0.102, 0.145, 0.18]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pasos := (perfil.size() - 1) * 5
	for i in range(pasos + 1):
		var j := mini(floori(i / 5.0), perfil.size() - 2)
		var t := i / 5.0 - j
		var a := maxi(0, j - 1)
		var b := mini(j + 2, perfil.size() - 1)
		var centro: Vector3 = perfil[j].cubic_interpolate(perfil[j+1], perfil[a], perfil[b], t)
		var ancho := cubic_interpolate(anchos[j], anchos[j+1], anchos[a], anchos[b], t)
		for lado in 2:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(lado, float(i) / pasos))
			var punto := centro + Vector3((2 * lado - 1) * ancho, 0, 0)
			punto.y -= 0.045 * smoothstep(0.52, 0.625, punto.z)
			st.add_vertex(punto)
		if i > 0:
			var k := 2 * i
			for indice in [k-2, k-1, k, k, k-1, k+1]:
				st.add_index(indice)
	var agua := MeshInstance3D.new()
	agua.name = "Corriente"
	agua.mesh = st.commit()
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.035
	tex.noise = ruido
	var mat := ShaderMaterial.new()
	mat.shader = CHORRO
	mat.set_shader_parameter("ruido", tex)
	mat.set_shader_parameter("largo", 5.3)
	mat.set_shader_parameter("color_agua", Color("3cbed3"))
	mat.set_shader_parameter("velocidad", 1.35)
	mat.set_shader_parameter("temblor", 0.002)
	agua.material_override = mat
	cauce.add_child(agua)


func _mat(color: Color) -> StandardMaterial3D:
	if not _materiales.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 1.0
		_materiales[color] = mat
	return _materiales[color]


## La malla escalonada y la pendiente que pisan los pies comparten extremos.
## La altura de destino ya la aporta la casilla superior, por eso el tramo acaba antes del borde.
func _escalinatas(raiz: Node3D, s: float) -> void:
	for fila: int in subidas:
		for tramo in subidas[fila]:
			var celda := Vector2i(tramo[0], fila)
			var pie := Terreno3D.y_pies(celda)
			var desnivel := Terreno3D.y_pies(celda + Vector2i.UP) - pie
			var ancho: float = tramo[1] * s
			var x: float = tramo[0] * s + ancho * 0.5
			var z := fila * s
			var fondo := s * (1.32 if fila == 18 else 1.85)
			Terreno3D.rampas_acotadas.append({
				"inicio": Vector3(x, 0, z + fondo), "fin": Vector3(x, desnivel, z + 0.001),
				"semiancho": ancho * 0.5})
			var escalera := Node3D.new()
			escalera.name = "Escalera_%d_%d" % [fila, tramo[0]]
			escalera.position = Vector3(x, pie, z)
			raiz.add_child(escalera)
			# Las dimensiones incluyen pretiles. La última huella está al 84 % de la altura.
			for i in tramo[1]:
				var pos := Vector3((i + 0.54) * s - ancho / 2, -0.045, fondo * 0.45)
				var bloque := _modulo(escalera, "Escalera", pos, s)
				# Corregir el sesgo del escaneo para alinear los peldaños con el borde de la terraza.
				var ajuste := Basis(Vector3(1, 0, 0.14), Vector3.UP, Vector3(-0.09, 0, 1))
				bloque.basis = Basis.from_scale(Vector3(s * 1.11, (desnivel + 0.045) / 0.81, fondo / 1.72)) * ajuste
			if tramo[1] == 1:
				for lado in [-1, 1]:
					_jardin(escalera, Vector3(lado * (ancho / 2 + 0.45), 0, 0.56), fila * lado)


func _jardin(padre: Node3D, pie: Vector3, semilla: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 315 + semilla
	for i in 5:
		var nombre := ["arbusto_1", "planta_1", "flor_blanca", "flor_amarilla", "piedra_rota_1"][i] as String
		var pos := pie + Vector3(rng.randf_range(-0.49, 0.49), -0.035, rng.randf_range(-0.5, 0.5))
		var escala: float = [0.46, 0.42, 0.18, 0.21, 0.6][i] * rng.randf_range(0.7, 1.2)
		var obj := Kit.pon(padre, "res://arte/sh_assets/atrezo/sh_%s.glb" % nombre, pos, rng.randf_range(0, 360), escala)
		var color: Color = [Color("477331"), Color("7a9c31"), Color("fff4db"), Color("efb441"), Color("857a65")][i]
		for parte in obj.find_children("*", "MeshInstance3D", true, false):
			parte.material_override = _mat(color)


## Los cuatro módulos comparten atlas. Blender dejó cada base centrada y de ancho 1.
func _modulo(padre: Node, tipo: String, pie: Vector3, ancho: float) -> MeshInstance3D:
	var pieza := MeshInstance3D.new()
	pieza.name = tipo
	pieza.mesh = mallas[tipo]
	if tipo == "Risco":
		if _piedra == null:
			_piedra = pieza.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
			_piedra.albedo_color = Color("b1beaf")
		pieza.material_override = _piedra
	pieza.position = pie
	pieza.scale = Vector3.ONE * ancho
	padre.add_child(pieza)
	return pieza


func _puente(columna: int, inicio: int, s: float, alto: float) -> void:
	var decorado := m.get("_props") as Node3D
	for fila in [inicio, inicio + 1]:
		var viejo := decorado.get_node_or_null("puente_%d_%d" % [columna, fila])
		if viejo != null:
			viejo.free()
		Terreno3D.fijar_y_puente(Vector2i(columna, fila), alto)
	var centro := Vector3((columna + 0.5) * s, alto, (inicio + 1) * s)
	var puente := _modulo(decorado, "Puente", centro - Vector3.UP * 1.07, 2.18 * s)
	puente.scale.y = 3.35
	puente.scale.z = 5.85
	puente.rotation_degrees = Vector3(0, 90, -3.4)
	for lado in [-1, 1]:
		for extremo in [-1, 1]:
			_jardin(decorado, centro + Vector3(lado * 1.77, 0, extremo * 2.75), lado * 3 + extremo)
	# El tablero arqueado se pisa a su altura, sin alterar el agua bajo las dos b.
	for lado in [-1, 1]:
		var base := Vector3(centro.x, 0, centro.z + lado * s)
		Terreno3D.rampas_acotadas.append({"inicio": base, "fin": Vector3(centro.x, 0.32, centro.z), "semiancho": s * 0.5})


func _poner_casa_cueva(c: Vector2i, s: float) -> void:
	var bloqueadas: Dictionary = m.get("_bloqueadas")
	bloqueadas[c] = true
	bloqueadas[c + Vector2i.RIGHT] = true
	var variante := posmod(c.x + c.y + semilla, 3)
	if not _modelos.has(variante):
		_modelos[variante] = _fachada(variante)
		var modelo: Node3D = _modelos[variante]
		modelo.set_meta("variante", variante)
	var casa: Node3D = _modelos[variante].duplicate()
	casa.name = "casa_cueva_%d_%d" % [c.x, c.y]
	casa.position = Terreno3D.centro_de(c, Terreno3D.y_pies(c)) + Vector3(s * 0.5, 0, 0.28)
	casa.position.y += Terreno3D.relieve_terreno_en(casa.position)
	casa.rotation.y = repisas[c].y if repisas.has(c) else signf(eje - c.x) * 0.28
	if c.y > 0:
		# La fachada queda retranqueada entre dos contrafuertes y bajo una cresta.
		var fase := sin(c.x * 17.0 + c.y)
		var fondo := _modulo(casa, "Risco", Vector3(0, -0.75, -1.88), 6.7)
		fondo.scale = Vector3(6.7 + fase, (11.4 if variante == 2 else 9.3) + fase * 1.5, 6.8 if c.y < 20 else 3.2)
		for lado in [-1, 1]:
			var costado := _modulo(casa, "Risco", Vector3(lado * 2.24, -0.74, -0.64), 1.76)
			costado.scale = Vector3(1.95, 5.2 + fase * lado * 1.45, 4.65)
			costado.rotation.y = -lado * 0.55
	_jardin(casa, Vector3(-2.04 if variante == 2 else -1.72, 0, -0.02), 30 * c.y + c.x)
	m.add_child(casa)


func _fachada(variante: int) -> Node3D:
	var balcon := variante == 2
	var casa := Kit.crear("casa_cueva_balcon") if balcon else Node3D.new()
	if balcon:
		for hijo in casa.get_children():
			if hijo.has_meta("falta"):
				hijo.free()
		for lado in [-1, 1]:
			_modulo(casa, "Alero", Vector3(lado * 1.15, 2.65, 0.0), 2.32)
			_modulo(casa, "Cueva", Vector3(lado * 1.12, -0.07, -1.02), 2.55).scale.y = 6.6
		Kit.pon(casa, Kit.ESTANDARTE, Vector3(1.05, 2.12, 0.58), 0, 0.78)
	else:
		_modulo(casa, "Cueva", Vector3(0, -0.08, -0.48), 4.56)
		Kit.pon(casa, "ss_wooddoor_double", Vector3(0, 0, -0.45), 0, 1.14)
		Kit.caja(casa, Vector3(0, 0.86, -0.65), Vector3(1.68, 1.96, 0.1), Color("36231c"))
		if variante == 1:
			_modulo(casa, "Alero", Vector3(0, 1.39, -0.03), 1.93)
		Kit.pon(casa, Kit.FAROL, Vector3(-0.88, 1.03, 0.17), 90, 0.75)
	var puerta := -1.15 if balcon else 0.0
	Kit.pon(casa, "ss_floor_2x2_01_topface", Vector3(puerta, 0.032, 0.17), 0, 1.06)
	for i in 3:
		var pie := Vector3(1.76 - i * 0.29, 0, 0.17 + i * 0.12)
		var modelo := "sh_arbusto_1" if i == 0 else ("sh_flor_amarilla" if i == 1 else "sh_cantaro_04")
		var obj := Kit.pon(casa, "res://arte/sh_assets/atrezo/%s.glb" % modelo, pie, variante * 32, [0.43, 0.26, 2.2][i])
		for mi in obj.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = _mat([Color("588636"), Color("efbd46"), Color("b36038")][i])
	return casa
