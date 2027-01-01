extends "res://herramientas/escenario_base.gd"
## Terra Fina entera (escenas/PrototipoTerraFinaUnida.tscn): el valle y la Mourindade en un nivel, andando por la bajada. Carga y escala;
## de la plaza al valle y vuelta con las teclas, sin viaje ni saltos, con las dos capas y el oscurecimiento en su sitio; los pies sobre la
## geometría de la bajada; no se sale por ningún lado; qué se ve y con qué luz en cada capa; el corte de la maqueta de la ciudad (la
## escalera a la vista); un mirador; la casa de Mid (y se vuelve aquí); el Túnel de los custodios (abierto, solo con E) y el mapa de letras.
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_terrafina_unida -Segundos 900
## Para comprobar que la prueba se entera cuando algo se rompe (tiene que FALLAR):
##   ... tools\gd_claude.ps1 prueba_terrafina_unida -Extra "--romper=bajada"      (o barrera, capa, oscuro, tunel, corte)
## No escribe en la partida de Pablo: la carpeta de guardado se desvía.

const ESCENA := "res://escenas/PrototipoTerraFinaUnida.tscn"
const Rayo := preload("res://herramientas/rayo_maqueta.gd")
const Comun := preload("res://escenas/terra_fina_comun.gd")
const TutorialPlaza := preload("res://escenas/tutorial_terrafina_plaza.gd")
const Bajada := preload("res://escenas/terra_fina_bajada.gd")
const UMBRAL := -24.6
## Las regiones del corte (mm), escritas aquí aparte del nivel: x, z y la altura más baja desde la que se corta.
const REGIONES: Array = [[3.80, 8.10, -13.6, -10.85, 4.70], [1.20, 7.56, -18.6, -13.0, 4.40], [4.44, 7.56, -21.3, -18.6, 8.10],
	[4.44, 7.56, -27.8, -21.3, 8.70]]
## Puntos (mm) que el corte se lleva y puntos que no.
const SE_CORTA: Array[Vector3] = [Vector3(6.0, 9.0, -16.0), Vector3(6.0, 6.0, -12.0), Vector3(2.0, 9.0, -16.0), Vector3(6.0, 12.0, -20.4),
	Vector3(6.0, 10.5, -22.5)]
const NO_SE_CORTA: Array[Vector3] = [Vector3(6.0, 4.68, -9.0), Vector3(6.0, 4.5, -12.0), Vector3(3.4, 6.0, -11.5), Vector3(0.0, 10.5, -21.0),
	Vector3(9.5, 6.0, -11.5), Vector3(2.0, 9.0, -20.0), Vector3(6.0, 15.0, -24.0)]
const ESCALA := 1.0 / 2.2
const PISO_BASE := -0.05
const PISO_PLAZA := 4.68
const VX := 1.95
const VZ := -53.45
const HOLGURA_PIES := 0.05
const INICIO := Vector2(-11.45, -9.4)
## (x, z) en mm: rellanos y peldaños de la bajada.
const PIES: Array[Vector2] = [
	Vector2(6.0, -11.5), Vector2(6.4, -12.6), Vector2(6.0, -13.4), Vector2(5.4, -14.7), Vector2(6.6, -16.0), Vector2(6.0, -17.4),
	Vector2(5.4, -19.1), Vector2(6.0, -20.4), Vector2(6.5, -21.8), Vector2(6.0, -23.0), Vector2(5.4, -24.5), Vector2(6.6, -26.0),
	Vector2(6.0, -27.4), Vector2(6.0, -28.4), Vector2(5.5, -29.4),
]

var _romper := ""
var _capas_vistas: Array[int] = []
var _alfa_max := {UMBRAL: 0.0}
var _alfa_mal: Array[String] = []
var _salto_max := 0.0
var _hubo_viaje := false
var _antes := Vector3.INF
var _vigilar := false


func _escenario() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--romper="):
			_romper = a.substr(9)
	Engine.set_meta("lab_sin_raton", true)
	Partida.carpeta = "user://prueba_terrafina_unida/"
	Flags.nuevo()
	Estado.nuevo()
	root.size = Vector2i(1280, 720)
	Flags.i().poner("terrafina.valle.presentacion")      # se prueba con el valle suelto
	if _romper == "tunel":
		Engine.set_meta("tfu_dejar_escalera", true)      # se lee al montar el nivel
	if _romper == "corte":
		Engine.set_meta("tfu_sin_corte", true)           # igual
	var t := Time.get_ticks_msec()
	await cargar(ESCENA)
	if jugador == null:
		return
	print("      carga del nivel unido: %.1f s · memoria de vídeo: %.0f MB" % [(Time.get_ticks_msec() - t) / 1000.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	jugador.vida = 9999.0
	await avanzar(10)
	var ambiente := _ambiente()

	_carga()
	_romper_algo()
	_mapa()
	await _pies()
	await _andar_arriba_y_abajo()
	await _umbrales()
	await _bordes()
	await _capas(ambiente)
	await _corte()
	await _mirador()
	await _casa()
	await _tunel()


## ---- Comprobaciones ----

func _carga() -> void:
	var raiz := maqueta.find_child("Valle", true, false) as Node3D
	var ciudad := maqueta.find_child("Mourindade", true, false) as Node3D
	var bajada := maqueta.find_child("Bajada", true, false) as Node3D
	for parte: String in ["ValleAldea", "ValleNaturaleza", "ValleTitan", "ValleHorizonte"]:
		_ok("1 %s cuelga y tiene geometría" % parte, _mallas(raiz, parte) > 20, "%d piezas" % _mallas(raiz, parte))
	for parte: String in ["MourindadePlaza", "MourindadeBaja", "MourindadeCierre", "MourindadeFondo"]:
		_ok("1 %s cuelga y tiene geometría" % parte, _mallas(ciudad, parte) > 5, "%d piezas" % _mallas(ciudad, parte))
	var triangulos := 0
	var nombres: Array[String] = []
	if bajada != null:
		for m: MeshInstance3D in bajada.find_children("Bajada_*", "MeshInstance3D", true, false):
			triangulos += m.mesh.get_faces().size() / 3
			var mat := m.mesh.surface_get_material(0)
			nombres.append("?" if mat == null else mat.resource_name)
	_ok("1 la bajada cuelga, con geometría y los materiales de la maqueta", triangulos > 1000 and nombres.size() == 6 and not nombres.has("?"),
		"%d triángulos, %s" % [triangulos, str(nombres)])
	_ok("1 la bajada lleva cuatro faroles con luz", bajada.find_children("Farol_*", "Node3D", false, false).size() == 4 and bajada.find_children("Luz_*", "OmniLight3D", false, false).size() == 4)
	for nodo: Node3D in [raiz, ciudad, bajada]:
		var e := nodo.global_transform.basis.get_scale()
		_ok("1 %s va a 1/2,2 y sin deformar" % nodo.name, absf(e.x - ESCALA) < 0.001 and absf(e.x - e.y) < 0.0001 and absf(e.x - e.z) < 0.0001, str(e))
	_ok("1 la jugadora empieza delante de la casa de Mid", _en_mm().distance_to(INICIO) < 0.3, str(_en_mm()))
	_ok("1 empieza en la capa de la ciudad, con el valle oculto y la escalera a la vista", int(maqueta.get("capa")) == 1 and not raiz.visible and ciudad.visible and bajada.is_visible_in_tree())
	_ok("1 no hay subida al valle con carga", maqueta.find_child("a_valle", true, false) == null and maqueta.find_child("PuertaValle", true, false) == null)


func _mallas(raiz: Node3D, parte: String) -> int:
	var nodo := raiz.find_child(parte, true, false) if raiz != null else null
	if nodo == null:
		return 0
	return nodo.find_children("*", "MeshInstance3D", true, false).size() + nodo.find_children("*", "MultiMeshInstance3D", true, false).size()


func _romper_algo() -> void:
	match _romper:
		"bajada":
			Terreno3D.perfil_relieve = func(p: Vector3) -> float:
				var z := _mm_de(p).y
				if z < -11.1 and z >= -29.7:
					return (PISO_PLAZA - PISO_BASE) * ESCALA
				return maqueta.call("_relieve", p)
		"barrera":
			Comun.quitar_barreras(func(p: Vector2) -> bool:
				var m := _mm_de(Vector3(p.x, 0.0, p.y))
				return m.y < -11.0 and m.y > -29.3 and absf(m.x - 6.0) > 1.25 and absf(m.x - 6.0) < 2.35)
		"capa":
			maqueta.set("capas_activas", false)
		"oscuro":
			(maqueta.get("negro") as Control).visible = false
	if _romper != "":
		print("      ROTO A PROPÓSITO: ", _romper)


## Cada nodo pisable de la rejilla del valle, y toda la bajada, caen en casillas R.
func _mapa() -> void:
	var valle: Node = maqueta.get("bloque_valle")
	var tam: Vector2i = valle.tamano_rejilla()
	var total := 0
	var fuera: Array[Vector2] = []
	for j in tam.y:
		for i in tam.x:
			if float(valle.altura_nodo(i, j)) < -100.0:
				continue
			total += 1
			var q: Vector2 = valle.nodo_xz(i, j)
			if Terreno3D.letra_de(Terreno3D.celda_de(valle.punto_maqueta(q.x, q.y))) != "R" and fuera.size() < 50:
				fuera.append(q)
	_ok("9 los %d nodos pisables del valle caen en casillas R" % total, total > 10000 and fuera.is_empty(), str(fuera.slice(0, 6)))
	var mal: Array[Vector2] = []
	var z := -29.7
	while z <= -11.1:
		var medio := 1.85 if z > -13.0 else 1.21
		for k in 9:
			var x := 6.0 - medio + medio * k / 4.0
			if Terreno3D.letra_de(Terreno3D.celda_de(maqueta.call("punto_maqueta", x, z))) != "R" and mal.size() < 20:
				mal.append(Vector2(x, z))
		z += 0.2
	_ok("9 toda la bajada cae en casillas R", mal.is_empty(), str(mal.slice(0, 6)))


func _pies() -> void:
	var bajada := maqueta.find_child("Bajada", true, false) as Node3D
	var rayo: RefCounted = null
	var mal: Array[String] = []
	var peor := 0.0
	_poner(6.0, -17.0)
	await avanzar(5)
	rayo = Rayo.new(bajada)
	for p in PIES:
		_poner(p.x, p.y)
		await avanzar(8)
		var golpe: Dictionary = rayo.primero(jugador.position + Vector3(0.0, 0.25, 0.0), jugador.position + Vector3(0.0, -0.7, 0.0))
		var dif := 99.0 if golpe.is_empty() else absf(jugador.position.y - (golpe["punto"] as Vector3).y)
		peor = maxf(peor, dif)
		if dif > HOLGURA_PIES:
			mal.append("%s: %.0f cm" % [p, dif * 100.0])
	_ok("3 en %d puntos de la bajada los pies van sobre la geometría (±5 cm)" % PIES.size(), mal.is_empty() and PIES.size() >= 12, "peor %.1f cm %s" % [peor * 100.0, str(mal)])
	for union: Array in [["el valle", -29.7], ["la plaza", -11.1]]:
		var escalon := 0.0
		var donde := ""
		for x: float in [5.3, 5.5, 6.0, 6.5, 6.7]:
			var a: Vector3 = maqueta.call("punto_maqueta", x, float(union[1]) - 0.01)
			var b: Vector3 = maqueta.call("punto_maqueta", x, float(union[1]) + 0.01)
			var d := absf(Terreno3D.relieve_terreno_en(a) - Terreno3D.relieve_terreno_en(b))
			if d > escalon:
				escalon = d
				donde = "x %.1f: de %.2f a %.2f m" % [x, Terreno3D.relieve_terreno_en(a) / ESCALA + PISO_BASE, Terreno3D.relieve_terreno_en(b) / ESCALA + PISO_BASE]
		_ok("3 en la unión con %s no hay escalón" % union[0], escalon <= HOLGURA_PIES, "%.1f cm, %s" % [escalon * 100.0, donde])


## De la plaza alta a la plaza del árbol del valle y vuelta, con las teclas y sin ningún teletransporte en medio.
func _andar_arriba_y_abajo() -> void:
	_poner(INICIO.x, INICIO.y)
	await avanzar(10)
	var viajes := Niveles.viajes.size()
	_capas_vistas = [int(maqueta.get("capa"))]
	_vigilar = true
	_antes = jugador.position
	var llego := true
	for punto: Vector2 in [Vector2(-5.5, -9.3), Vector2(-5.5, -5.0), Vector2(6.0, -5.0), Vector2(6.0, -9.5)]:
		llego = await _andar_mm(punto, 14.0) and llego
	_ok("2 anda de la casa de Mid al marco de la fachada norte", llego and _en_mm().distance_to(Vector2(6.0, -9.5)) < 0.4, str(_en_mm()))
	for punto: Vector2 in [Vector2(6.0, -14.0), Vector2(6.0, -20.4), Vector2(6.0, -28.0)]:
		llego = await _andar_mm(punto, 14.0) and llego
	_ok("2 sube la bajada andando", _en_mm().distance_to(Vector2(6.0, -28.0)) < 0.4, "%s, altura %.2f" % [_en_mm(), _altura_mm()])
	await _andar_mm(Vector2(6.0, 22.8 + VZ), 10.0)
	_ok("2 cruza la puerta del muro sur", _en_mv().y < 23.4 and absf(_en_mv().x - 4.05) < 0.5, str(_en_mv()))
	await _seguir(_camino(_en_mv(), Vector2(4.0, 6.5)))
	_ok("2 llega andando a la plaza del árbol", _en_mv().distance_to(Vector2(4.0, 6.5)) < 0.6, str(_en_mv()))
	_ok("2 la capa pasa ciudad → valle", _capas_vistas == ([1, 0] as Array[int]), str(_capas_vistas))
	_ok("2 el oscurecimiento llega en el umbral", _alfa_max[UMBRAL] > 0.75, str(_alfa_max))

	_capas_vistas = [int(maqueta.get("capa"))]
	_alfa_max = {UMBRAL: 0.0}
	await _seguir(_camino(_en_mv(), Vector2(4.05, 23.2)))
	for punto: Vector2 in [Vector2(6.0, -28.0), Vector2(6.0, -20.4), Vector2(6.0, -14.0), Vector2(6.0, -9.5), Vector2(6.0, -5.0)]:
		await _andar_mm(punto, 14.0)
	_ok("2 y vuelve andando a la plaza alta", _en_mm().distance_to(Vector2(6.0, -5.0)) < 0.5 and absf(_altura_mm() - PISO_PLAZA) < 0.4,
		"%s, altura %.2f" % [_en_mm(), _altura_mm()])
	_ok("2 la capa pasa valle → ciudad", _capas_vistas == ([0, 1] as Array[int]), str(_capas_vistas))
	_ok("2 el oscurecimiento llega también a la vuelta", _alfa_max[UMBRAL] > 0.75, str(_alfa_max))
	_vigilar = false
	_ok("2 a más de 1,1 m del umbral no hay oscurecimiento, y cerca va según la distancia", _alfa_mal.is_empty(), "%d: %s" % [_alfa_mal.size(), str(_alfa_mal.slice(0, 5))])
	_ok("2 ningún viaje en todo el camino", not _hubo_viaje and Niveles.viajes.size() == viajes)
	_ok("2 la posición no da saltos", _salto_max <= 0.6, "mayor paso en un fotograma %.2f u" % _salto_max)


func _umbrales() -> void:
	for u: float in [UMBRAL]:
		_poner(6.0, u)
		await avanzar(5)
		_ok("2 en el umbral %.2f la pantalla está en negro" % u, _alfa() > 0.97, "%.2f" % _alfa())
		var lejos := 0.0
		for d: float in [-1.25, 1.25]:
			_poner(6.0, u + d)
			await avanzar(5)
			lejos = maxf(lejos, _alfa())
		_ok("2 y a 1,25 m se ve del todo", lejos < 0.01, "%.2f" % lejos)


## Empujando con las teclas: ni por los muros de la bajada, ni junto a la puerta del muro, ni junto al pie, ni por la casa-cantera.
func _bordes() -> void:
	for caso: Array in [[-12.0, 1.44, 1.74], [-16.0, 0.8, 1.1], [-24.5, 0.8, 1.1], [-28.0, 0.8, 1.1]]:
		for lado: float in [-1.0, 1.0]:
			_poner(6.0, caso[0])
			await avanzar(8)
			await _empujar([KEY_D if lado > 0.0 else KEY_A], 3.0)
			var dx := (_en_mm().x - 6.0) * lado
			_ok("4 el muro %s de la bajada a z %.1f la para en su sitio" % ["este" if lado > 0.0 else "oeste", caso[0]],
				dx >= caso[1] and dx <= caso[2], "a %.2f m del eje (entre %.2f y %.2f)" % [dx, caso[1], caso[2]])
	for x: float in [1.4, 2.4, 5.9, 7.0]:
		_poner_mv(x, 22.6)
		await avanzar(8)
		await _empujar([KEY_S], 3.0)
		_ok("4 el muro sur del valle la para junto a la puerta (x %.1f)" % x, _en_mv().y <= 24.03, str(_en_mv()))
	for x: float in [2.9, 5.2]:
		_poner_mv(x, 22.6)
		await avanzar(8)
		await _empujar([KEY_S], 3.0)
		var m := _en_mv()
		_ok("4 empujando en la jamba (x %.1f) no se mete en el muro" % x, m.y <= 24.03 or (m.x > 2.84 and m.x < 5.26), str(m))
	# 4,0 y 8,0 dan de frente en los pilonos; 8,6, en la fachada de al lado (al oeste del pilono ya está el río).
	for x: float in [4.0, 8.0, 8.6]:
		_poner(x, -9.3)
		await avanzar(8)
		await _empujar([KEY_W], 3.0)
		_ok("4 el pilono o la fachada norte, al lado de la escalera, la paran (x %.1f)" % x, _en_mm().y >= -10.9, str(_en_mm()))
	_poner_mv(19.0, 15.0)
	await avanzar(8)
	await _empujar([KEY_W], 5.0)
	_ok("4 el hueco de la casa-cantera está cerrado", _en_mv().y >= 13.0 and _en_mv().y < 14.2 and not Niveles.en_curso, str(_en_mv()))


func _capas(ambiente: Dictionary) -> void:
	var raiz := maqueta.find_child("Valle", true, false) as Node3D
	var ciudad := maqueta.find_child("Mourindade", true, false) as Node3D
	var bajada := maqueta.find_child("Bajada", true, false) as Node3D
	var faroles := maqueta.find_child("FarolesMourindade", true, false) as Node3D
	var marca := maqueta.find_child("Marca_1", true, false) as Node3D
	_ok("5 los faroles de la ciudad van juntos", faroles != null and faroles.get_child_count() >= 4, "%d" % (0 if faroles == null else faroles.get_child_count()))
	var boca := bajada.get_node_or_null("SoloCiudad") as Node3D
	var fondo := bajada.get_node_or_null("FondoOscuro") as Node3D
	_ok("5 la bajada tiene su boca de túnel y su fondo negro", boca != null and fondo != null)
	if boca == null or fondo == null:
		return
	var recorte_bajada: RefCounted = maqueta.get("recorte_bajada")

	_poner_mv(4.0, 10.0)
	await avanzar(10)
	var e := _env()
	var sol := _sol()
	_ok("5 en el valle se ve el valle y la bajada, no la ciudad ni sus luces", raiz.visible and bajada.visible and not ciudad.visible and not faroles.visible and marca.visible)
	_ok("5 en el valle es de día", e.background_mode == Environment.BG_SKY and sol.shadow_enabled and e.fog_enabled)
	_ok("5 en el valle no se ve la boca del túnel y sí el fondo negro", not boca.is_visible_in_tree() and fondo.is_visible_in_tree())

	_poner(6.0, -18.0)
	await avanzar(10)
	_ok("5 subiendo la escalera se ven la ciudad y la bajada, no el valle", bajada.visible and ciudad.visible and faroles.visible and not raiz.visible and not marca.visible)
	_ok("5 en la escalera, luz de cueva", _ambiente() == ambiente, _diferencias(ambiente, _ambiente()))
	_ok("5 en la escalera se ve la boca del túnel y no el fondo negro", boca.is_visible_in_tree() and not fondo.is_visible_in_tree())
	_ok("5 en la ciudad los muros de la escalera no se abren", int(recorte_bajada.call("cuantos_abiertos")) == 0)
	_ok("5 subiendo, las paredes de la cámara no chocan", _paredes_solidas() == 0, "%d" % _paredes_solidas())

	_poner(6.0, -5.0)
	await avanzar(10)
	_ok("5 en la plaza se ve la ciudad y la escalera, no el valle", ciudad.visible and faroles.visible and bajada.visible and not raiz.visible and not marca.visible)
	_ok("5 al volver, fondo, sol y ambiente como al empezar", _ambiente() == ambiente, _diferencias(ambiente, _ambiente()))
	_ok("5 en la plaza, las paredes de la cámara chocan", _paredes_solidas() == 5, "%d" % _paredes_solidas())


func _paredes_solidas() -> int:
	var n := 0
	for pared: StaticBody3D in maqueta.get("_paredes"):
		n += 1 if pared.collision_layer == Terreno3D.CAPA_SOLIDO else 0
	return n


## La maqueta de la ciudad, cortada por encima de la escalera: el material, la regla, que nada sin cortar la tape y la boca del túnel.
func _corte() -> void:
	var ciudad := maqueta.find_child("Mourindade", true, false) as Node3D
	var bajada := maqueta.find_child("Bajada", true, false) as Node3D
	var origen: Vector3 = maqueta.get("origen")
	var piezas := 0
	var superficies := 0
	var sin: Array[String] = []
	for mi: MeshInstance3D in ciudad.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.find_parent("Vecino_*") != null:
			continue
		var caja := mi.global_transform * mi.get_aabb()
		caja = AABB((caja.position - origen) / ESCALA, caja.size / ESCALA)
		var toca := false
		for r: Array in REGIONES:
			toca = toca or caja.intersects(AABB(Vector3(r[0], r[4], r[2]), Vector3(r[1] - r[0], 1000.0, r[3] - r[2])))
		if not toca:
			continue
		piezas += 1
		for s in mi.mesh.get_surface_count():
			superficies += 1
			var mat := mi.get_active_material(s) as ShaderMaterial
			if mat == null or not mat.shader.code.contains("vec3 tfc"):
				var base_mat := mi.mesh.surface_get_material(s)
				sin.append("%s/%s" % [mi.name, "?" if base_mat == null else base_mat.resource_name])
	_ok("10 las %d piezas de la ciudad que tocan el corte (%d superficies) lo llevan en todas" % [piezas, superficies],
		sin.is_empty() and superficies > 100, "sin él %d: %s" % [sin.size(), str(sin.slice(0, 6))])

	var mal: Array[Vector3] = []
	for p in SE_CORTA:
		if not bool(maqueta.call("cortado", p)):
			mal.append(p)
	_ok("10 se corta la casa del arco, la roca sobre la escalera, la de la garganta y la de dentro del túnel", mal.is_empty(), str(mal))
	mal = []
	for p in NO_SE_CORTA:
		if bool(maqueta.call("cortado", p)):
			mal.append(p)
	_ok("10 no se cortan el suelo, el pilar del río, el puente, la casa vecina ni la roca del túnel", mal.is_empty(), str(mal))

	_poner(6.0, -5.0)
	await avanzar(5)
	_nada_tapa(ciudad, origen)

	var boca := bajada.get_node_or_null("SoloCiudad")
	var pared := boca.get_node_or_null("Boca_tf_000") as MeshInstance3D if boca != null else null
	var luz := boca.get_node_or_null("LuzDeDia") as OmniLight3D if boca != null else null
	_ok("10 la boca del túnel tiene su pared y su luz de día, y cuelgan de SoloCiudad", pared != null and pared.mesh.get_faces().size() > 0 and luz != null)
	_ok("10 hay dos faroles de pie con luz", bajada.find_children("FarolDePie_*", "Node3D", false, false).size() == 2
		and bajada.find_children("LuzDePie_*", "OmniLight3D", false, false).size() == 2)


## Rayos verticales desde y = 60 hasta 30 cm sobre la escalera: todo lo que corten de la maqueta de la ciudad tiene que estar cortado. Son
## los triángulos de `rayo_maqueta.gd`, recorridos una sola vez para todos los rayos (con `primero` uno a uno tardaba minutos).
func _nada_tapa(ciudad: Node3D, origen: Vector3) -> void:
	var rayo: RefCounted = Rayo.new(ciudad)
	var rayos: Array[Vector2] = []
	for x: float in [5.2, 6.0, 6.8]:
		for i in 16:
			rayos.append(Vector2(x, -13.5 - 0.5 * i))
	var volumen := AABB(origen + Vector3(5.2, 4.68, -21.0) * ESCALA, Vector3(1.6, 60.0 - 4.68, 7.5) * ESCALA)
	var choques := 0
	var mal: Array[String] = []
	for pieza: Dictionary in rayo.call("piezas_donde", func(caja: AABB) -> bool: return caja.intersects(volumen)):
		var a_mm: Transform3D = Transform3D(Basis.from_scale(Vector3.ONE / ESCALA), -origen / ESCALA) * (pieza["t"] as Transform3D)
		for s: Array in rayo.call("superficies", pieza["malla"]):
			var v: PackedVector3Array = a_mm * (s[0] as PackedVector3Array)
			var idx: PackedInt32Array = s[1]
			for i in range(0, idx.size(), 3):
				var a := v[idx[i]]
				var b := v[idx[i + 1]]
				var c := v[idx[i + 2]]
				var x0 := minf(a.x, minf(b.x, c.x))
				var x1 := maxf(a.x, maxf(b.x, c.x))
				var z0 := minf(a.z, minf(b.z, c.z))
				var z1 := maxf(a.z, maxf(b.z, c.z))
				if x1 < 5.2 or x0 > 6.8 or z1 < -21.0 or z0 > -13.5:
					continue
				for r in rayos:
					if r.x < x0 or r.x > x1 or r.y < z0 or r.y > z1:
						continue
					var g: Variant = Geometry3D.segment_intersects_triangle(Vector3(r.x, 60.0, r.y), Vector3(r.x, Bajada.altura(r.y) + 0.3, r.y), a, b, c)
					if g == null:
						continue
					choques += 1
					if not bool(maqueta.call("cortado", g)) and mal.size() < 20:
						mal.append("%s en %s" % [(pieza["nodo"] as Node).name, g])
	_ok("10 desde arriba nada sin cortar tapa la escalera (%d rayos, %d choques)" % [rayos.size(), choques], mal.is_empty() and choques > rayos.size() / 2,
		str(mal.slice(0, 6)))


func _mirador() -> void:
	var mir: Node = maqueta.get("miradores")
	var m: Array = mir.MIRADORES[0]
	_poner_mv((m[1] as Vector2).x, (m[1] as Vector2).y)
	await avanzar_s(1.0)
	var camara_a: Camera3D = root.get_camera_3d()
	var antes := camara_a.global_transform
	var sitio := jugador.position
	_ok("6 mirador «%s»: se ofrece «Mirar»" % m[0], mir.accion_pista() == "Mirar", mir.accion_pista())
	await _pulsar(KEY_E)
	await avanzar_s(1.0)
	var cam: Camera3D = mir.camara
	_ok("6 con E cambia el encuadre", cam.current and mir.accion_pista() == "Volver" and cam.global_position.distance_to(antes.origin) > 0.5)
	var cabeza: Vector3 = (maqueta.get("bloque_valle") as Node).call("de_maqueta", mir.CABEZA_TITAN)
	var en := cam.unproject_position(cabeza)
	_ok("6 la cabeza del titán cae dentro de la pantalla", not cam.is_position_behind(cabeza) and Rect2(80, 40, 1120, 520).has_point(en), str(en))
	await _pulsar(KEY_E)
	await avanzar_s(1.0)
	var vuelta := root.get_camera_3d()
	_ok("6 al salir vuelve la cámara A", vuelta == camara_a and vuelta.global_transform.origin.distance_to(antes.origin) < 0.03,
		"%.3f u" % vuelta.global_transform.origin.distance_to(antes.origin))
	_ok("6 y ella sigue en su sitio", jugador.position.distance_to(sitio) < 0.05 and not bool(jugador.get("bloqueado")))


func _casa() -> void:
	_poner(INICIO.x, INICIO.y)
	await avanzar(10)
	await _andar_mm(Vector2(-11.45, -12.0), 6.0)
	var dentro := await _esperar_nivel("TerraFinaCasaMid")
	_ok("7 andando por su puerta se entra en la casa de Mid", dentro)
	if not dentro:
		return
	await avanzar_s(1.0)
	var inicio: float = reloj.t
	_tecla(KEY_S, true)
	while reloj.t - inicio < 6.0 and not Niveles.en_curso:
		await process_frame
	_tecla(KEY_S, false)
	var fuera := await _esperar_nivel("TerraFinaUnida")
	_ok("7 al salir se vuelve a Terra Fina entera", fuera and maqueta.scene_file_path == ESCENA, _nivel() + " " + (maqueta.scene_file_path if fuera else ""))
	if not fuera:
		return
	_ok("7 delante de la casa de Mid, en la capa de la ciudad", _en_mm().distance_to(Vector2(-11.45, -9.3)) < 0.3 and int(maqueta.get("capa")) == 1, str(_en_mm()))
	await avanzar_s(1.0)
	_ok("7 no rebota dentro", _nivel() == "TerraFinaUnida" and not Niveles.en_curso)


func _tunel() -> void:
	var ciudad := maqueta.find_child("Mourindade", true, false) as Node3D
	var bajo := ciudad.find_child("MourindadeBaja", true, false) as Node3D
	var tablas := TutorialPlaza.recortar(bajo, ciudad, AABB(Vector3(20.0, -0.1, 9.08), Vector3(3.0, 3.16, 0.42)), false)
	# `recortar` deja un triángulo sin área en las superficies que se quedan vacías: se cuentan los que se ven.
	var quedan := 0
	for s in tablas.get_surface_count():
		var a := tablas.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in range(0, idx.size(), 3):
			if (v[idx[i + 1]] - v[idx[i]]).cross(v[idx[i + 2]] - v[idx[i]]).length() > 1.0e-6:
				quedan += 1
	_ok("8 la boca del túnel no tiene tablones", quedan == 0, "%d triángulos en el hueco" % quedan)
	# La escalera de madera de delante: ni un triángulo con área dentro de su caja, ni un vértice que asome (los largueros van cortados).
	var cierre := ciudad.find_child("MourindadeCierre", true, false) as Node3D
	var dentro := 0
	var asoman := 0
	for mi: MeshInstance3D in cierre.find_children("*", "MeshInstance3D", true, false):
		var t_mi := ciudad.global_transform.affine_inverse() * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = t_mi * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in range(0, idx.size(), 3):
				if (v[idx[i + 1]] - v[idx[i]]).cross(v[idx[i + 2]] - v[idx[i]]).length() <= 1.0e-6:
					continue
				var n := 0
				for k in 3:
					var p := v[idx[i + k]]
					if p.x >= 19.95 and p.x <= 22.40 and p.y >= -0.40 and p.y <= 2.60 and p.z >= 10.50 and p.z <= 13.27:
						n += 1
						if p.z < 13.2:
							asoman += 1
				if n == 3:
					dentro += 1
	# En la cara sur de la caja quedan los cortes de los largueros: tienen área, pero están en el plano del corte.
	_ok("8 no queda la escalera de madera delante de la boca", asoman == 0, "%d vértices dentro, %d triángulos enteros en la caja" % [asoman, dentro])
	_ok("8 lleva su arco", ciudad.find_child("ArcoEntrada", true, false) != null)
	var salida := maqueta.find_child("a_cueva", true, false) as SalidaNivel3D
	_ok("8 la salida a la cueva es de usar con E", salida != null and salida.modo == "usar" and salida.destino == "Cueva_Terrafina:inicio")
	if salida == null:
		return
	var viajes := Niveles.viajes.size()
	_poner(21.45, 12.0)
	await avanzar(10)
	await _empujar([KEY_W], 5.0)
	var m := _en_mm()
	_ok("8 andando llega hasta el fondo de la boca", m.y < 9.6 and m.y > 8.5 and absf(m.x - 21.45) < 0.4, str(m))
	_ok("8 sin E no hay viaje", not Niveles.en_curso and Niveles.viajes.size() == viajes)
	# Y desde el barrio bajo: al este hasta la altura de la boca y luego al norte.
	_poner(18.6, 10.8)
	await avanzar(10)
	var desde := _en_mm()
	_tecla(KEY_D, true)
	var t0: float = reloj.t
	while reloj.t - t0 < 4.0 and _en_mm().x < 21.3:
		await process_frame
	_tecla(KEY_D, false)
	await avanzar(3)
	var en_rincon := _en_mm()
	await _empujar([KEY_W], 5.0)
	m = _en_mm()
	_ok("8 andando desde el barrio bajo se llega al fondo de la boca", desde.x < 18.8 and m.y < 9.6 and m.y > 8.5 and absf(m.x - 21.45) < 0.5,
		"de %s por %s a %s" % [desde, en_rincon, m])
	var pista := maqueta.find_child("PistaTunel", true, false)
	_ok("8 la E dice a dónde lleva", pista != null and String(pista.call("accion_pista")) == "Entrar en el Túnel de los custodios")
	var tecla := InputEventKey.new()
	var eventos_e := InputMap.action_get_events("interactuar")
	for ev in eventos_e:
		if ev is InputEventKey:
			tecla = ev.duplicate() as InputEventKey
			break
	tecla.pressed = true
	Input.parse_input_event(tecla)
	var inicio: float = reloj.t
	while reloj.t - inicio < 2.0 and Niveles.viajes.size() == viajes:
		await process_frame
	_ok("8 con E arranca el viaje a la cueva", Niveles.viajes.size() > viajes and String(Niveles.viajes[-1]["a"]) == "Cueva_Terrafina",
		str(Niveles.viajes[-1] if Niveles.viajes.size() > viajes else {}))
	var t := Time.get_ticks_msec()
	while Niveles.en_curso and Time.get_ticks_msec() - t < 120000:
		await process_frame


## ---- Andar ----

func _vigila() -> void:
	if not _vigilar:
		return
	_hubo_viaje = _hubo_viaje or Niveles.en_curso
	if not is_instance_valid(jugador):
		return
	_salto_max = maxf(_salto_max, jugador.position.distance_to(_antes))
	_antes = jugador.position
	var capa := int(maqueta.get("capa"))
	if _capas_vistas.is_empty() or _capas_vistas[-1] != capa:
		_capas_vistas.append(capa)
	var z := _en_mm().y
	var alfa := _alfa()
	var cerca := 1.0e6
	for u: float in _alfa_max:
		cerca = minf(cerca, absf(z - u))
		if absf(z - u) < 1.1:
			_alfa_max[u] = maxf(_alfa_max[u], alfa)
	var debe := maxf(0.0, 1.0 - cerca / 1.1)
	# Un fotograma de retraso (unos 25 cm andando) como mucho.
	if absf(alfa - debe) > 0.25 or (cerca > 1.4 and alfa > 0.0) and _alfa_mal.size() < 200:
		_alfa_mal.append("z %.2f: %.2f (debía %.2f)" % [z, alfa, debe])


## Anda en línea recta hasta un punto (mm). true si llega.
func _andar_mm(punto: Vector2, max_s: float) -> bool:
	var inicio: float = reloj.t
	while reloj.t - inicio < max_s and not Niveles.en_curso:
		var d := punto - _en_mm()
		if d.length() < 0.25:
			break
		_tecla(KEY_W, d.y < -0.15)
		_tecla(KEY_S, d.y > 0.15)
		_tecla(KEY_A, d.x < -0.15)
		_tecla(KEY_D, d.x > 0.15)
		await process_frame
		_vigila()
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(k, false)
	await avanzar(2)
	return is_instance_valid(jugador) and punto.distance_to(_en_mm()) < 0.5


func _empujar(teclas: Array, segundos: float) -> void:
	for k: Key in teclas:
		_tecla(k, true)
	var inicio: float = reloj.t
	while reloj.t - inicio < segundos and not Niveles.en_curso:
		await process_frame
	for k: Key in teclas:
		_tecla(k, false)
	await avanzar(3)


## Camino por la rejilla medida del valle (mv), prefiriendo ir separado de los bordes.
func _camino(desde: Vector2, hasta: Vector2) -> Array[Vector2]:
	var valle: Node = maqueta.get("bloque_valle")
	var a := _nodo(desde)
	var b := _nodo(hasta)
	var coste := {a: 0}
	var padre := {}
	var cubos: Array = [[a]]
	var c := 0
	while c < cubos.size():
		for k: Vector2i in cubos[c]:
			if int(coste[k]) != c:
				continue
			if k == b:
				c = cubos.size()
				break
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				var v := k + d
				if not _pisa(v) or absf(float(valle.altura_nodo(v.x, v.y)) - float(valle.altura_nodo(k.x, k.y))) > 0.6:
					continue
				var en: Vector2 = valle.nodo_xz(v.x, v.y)
				if Terreno3D.choca_jamba(valle.punto_maqueta(en.x, en.y)):
					continue
				var paso := 7 if d.x != 0 and d.y != 0 else 5
				for r in [1, 2]:
					if not (_pisa(v + Vector2i(r, 0)) and _pisa(v + Vector2i(-r, 0)) and _pisa(v + Vector2i(0, r)) and _pisa(v + Vector2i(0, -r))):
						paso += 20 if r == 1 else 6
				var total := c + paso
				if not coste.has(v) or total < int(coste[v]):
					coste[v] = total
					padre[v] = k
					while cubos.size() <= total:
						cubos.append([])
					(cubos[total] as Array).append(v)
		c += 1
	var res: Array[Vector2] = []
	if not padre.has(b) and a != b:
		return res
	var k := b
	while k != a:
		res.push_front(valle.nodo_xz(k.x, k.y))
		k = padre[k]
	return res


func _nodo(m: Vector2) -> Vector2i:
	var valle: Node = maqueta.get("bloque_valle")
	var cero: Vector2 = valle.nodo_xz(0, 0)
	var k := Vector2i(roundi((m.x - cero.x) / 0.25), roundi((m.y - cero.y) / 0.25))
	for r in range(0, 8):
		for dj in range(-r, r + 1):
			for di in range(-r, r + 1):
				if _pisa(k + Vector2i(di, dj)):
					return k + Vector2i(di, dj)
	return k


func _pisa(k: Vector2i) -> bool:
	return float((maqueta.get("bloque_valle") as Node).call("altura_nodo", k.x, k.y)) > -100.0


func _seguir(ruta: Array[Vector2]) -> void:
	if ruta.is_empty():
		_ok("2 hay camino en la rejilla del valle", false, str(_en_mv()))
		return
	var i := 0
	var inicio: float = reloj.t
	var ultimo_avance: float = reloj.t
	var max_s := ruta.size() * 0.25 * ESCALA * 1.8 + 8.0
	while reloj.t - inicio < max_s and not Niveles.en_curso and reloj.t - ultimo_avance < 6.0:
		var aqui := _en_mv()
		for j in range(i, mini(i + 12, ruta.size())):
			if aqui.distance_to(ruta[j]) < 0.35 and j > i:
				i = j
				ultimo_avance = reloj.t
		if aqui.distance_to(ruta[-1]) < 0.3:
			break
		var d := ruta[mini(i + 3, ruta.size() - 1)] - aqui
		_tecla(KEY_W, d.y < -0.1)
		_tecla(KEY_S, d.y > 0.1)
		_tecla(KEY_A, d.x < -0.1)
		_tecla(KEY_D, d.x > 0.1)
		await process_frame
		_vigila()
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(k, false)
	await avanzar(3)


## ---- Utilidades ----

func _pulsar(tecla: Key) -> void:
	_tecla(tecla, true)
	await process_frame
	_tecla(tecla, false)
	await process_frame


func _mm_de(p: Vector3) -> Vector2:
	var cero: Vector3 = maqueta.call("punto_maqueta", 0.0, 0.0)
	return Vector2(p.x - cero.x, p.z - cero.z) / ESCALA


## Dónde está la jugadora: (x, z) en metros de la maqueta de la ciudad.
func _en_mm() -> Vector2:
	return _mm_de(jugador.position)


## Lo mismo en la del valle.
func _en_mv() -> Vector2:
	return _en_mm() - Vector2(VX, VZ)


## Su altura en metros de la maqueta de la ciudad.
func _altura_mm() -> float:
	return (jugador.position.y - (maqueta.get("origen") as Vector3).y) / ESCALA


func _poner(x: float, z: float) -> void:
	var p: Vector3 = maqueta.call("punto_maqueta", x, z)
	p.y += Terreno3D.relieve_terreno_en(p)
	(jugador.get("pj") as Node3D).position = p
	jugador.position = p


func _poner_mv(x: float, z: float) -> void:
	_poner(x + VX, z + VZ)


func _alfa() -> float:
	var negro := maqueta.get("negro") as Control
	return negro.modulate.a if negro != null and negro.visible else 0.0


func _env() -> Environment:
	return maqueta.get("_env")


func _sol() -> DirectionalLight3D:
	return maqueta.get("_sol")


## Fondo, sol y ambiente, para comparar.
func _ambiente() -> Dictionary:
	var d: Dictionary = {}
	for k: String in ["background_mode", "background_color", "ambient_light_source", "ambient_light_color", "ambient_light_energy", "fog_enabled",
			"fog_light_color", "fog_density", "fog_sky_affect", "tonemap_mode", "tonemap_exposure", "sky"]:
		d[k] = _env().get(k)
	for k: String in ["rotation", "light_color", "light_energy", "shadow_enabled", "directional_shadow_max_distance"]:
		d["sol " + k] = _sol().get(k)
	return d


func _diferencias(a: Dictionary, b: Dictionary) -> String:
	var res: Array[String] = []
	for k: String in a:
		if a[k] != b[k]:
			res.append("%s: %s → %s" % [k, a[k], b[k]])
	return str(res)


func _nivel() -> String:
	return String(maqueta.get("nivel")) if is_instance_valid(maqueta) else ""


## Espera a que termine el viaje y vuelve a coger la escena, la jugadora y el lanzador. false si no hubo viaje a ese nivel.
func _esperar_nivel(nombre: String) -> bool:
	var t := Time.get_ticks_msec()
	while Niveles.en_curso and Time.get_ticks_msec() - t < 120000:
		await process_frame
	for hijo in root.get_children():
		if not hijo.is_queued_for_deletion() and "nivel" in hijo and String(hijo.get("nivel")) == nombre:
			maqueta = hijo
			lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
			jugador = lanzador.jugador
			await avanzar(10)
			return true
	return false
