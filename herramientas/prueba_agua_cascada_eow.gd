extends "res://herramientas/escenario_base.gd"
## PRUEBA DE LA CASCADA Y LOS BORDES DEL AGUA (24/10, estilo Zelda: Echoes of Wisdom).
##     godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_agua_cascada_eow.gd
## Sin ventana no hay GPU: mide el cableado (constantes → uniformes, pies de caída detectados en la simulación, láminas de cortina, gotas con tope, nada donde no hay caída),
## NO cómo se ve (eso lo dicen las capturas: herramientas/captura_agua_cascada_eow.gd, con ventana).
##   · A  el sombreado y las constantes (tamaño de `pies[]`, crestas por pie, uniformes de la cascada y de los bordes).
##   · B  el banco de la cascada (un salto de agua normal: terraza con agua arriba que cae a una charca, sin piezas especiales): pies, lámina, gotas, interruptores.
##   · C  una charca sin salto: ni pies ni lámina ni gotas.
##   · D  el Bosque 01 (sin cascadas): lo mismo que C, con la simulación de verdad.

const BANCO: GDScript = preload("res://herramientas/banco_cascada_eow.gd")
const RUTA_B01: String = "res://escenas/PruebaBosque01.tscn"
const SEGUNDOS_BANCO: float = 8.0


func _escenario() -> void:
	reloj = Reloj.new()
	root.add_child(reloj)
	_sombreado()
	await _banco()
	await _caudal()
	await _sin_caida()
	await cargar(RUTA_B01, true)
	_bosque()


func _param(r: AguaRender3D, nombre: String) -> Variant:
	return r.material_agua().get_shader_parameter(nombre)


# ---------------------------------------------------------------------------------------------------------------------
#  A · sombreado y constantes
# ---------------------------------------------------------------------------------------------------------------------

func _sombreado() -> void:
	print("== A · sombreado ==")
	var cod: String = AguaRender3D.CODIGO
	_ok("A1 el sombreado declara pies[%d] y pies_dir[%d] (= PIES_MAX)" % [AguaRender3D.PIES_MAX, AguaRender3D.PIES_MAX],
			cod.contains("uniform vec4 pies[%d];" % AguaRender3D.PIES_MAX) and cod.contains("uniform vec4 pies_dir[%d];" % AguaRender3D.PIES_MAX))
	_ok("A2 las crestas por pie del sombreado son ONDAS_PIE_N (%d)" % AguaRender3D.ONDAS_PIE_N, cod.contains("const int ONDAS_PIE_N = %d;" % AguaRender3D.ONDAS_PIE_N))
	_ok("A3 el sombreado tiene la tercera capa de vetas, la espuma por celdas del pie, las ondas, la línea ondulada y las manchas orgánicas",
			cod.contains("veta3") and cod.contains("efectos_pie") and cod.contains("ondas_m") and cod.contains("ondula_linea") and cod.contains("mancha_o"))
	_ok("A4 la lámina de cortina tiene tres capas y labio", AguaRender3D.CODIGO_CORTINA.contains("v3") and AguaRender3D.CODIGO_CORTINA.contains("labio"))
	# 1/1 (cascada por caudal): la intensidad de la cortina sale del caudal por u de ancho.
	var i0: float = AguaRender3D.intensidad_caida(0.0)
	var i_poco: float = AguaRender3D.intensidad_caida(AguaRender3D.CAIDA_Q_NACE)
	var i_ref: float = AguaRender3D.intensidad_caida(AguaRender3D.CAIDA_Q_REF)
	var i_mucho: float = AguaRender3D.intensidad_caida(AguaRender3D.CAIDA_Q_TOPE * 2.0)
	_ok("A7 intensidad de la cortina: 0 sin caudal, hilos con poco (%.2f), 1 con CAIDA_Q_REF y CAIDA_INT_MAX de torrente (%.2f)" % [i_poco, i_mucho],
			is_zero_approx(i0) and i_poco > 0.02 and i_poco < 0.35 and is_equal_approx(i_ref, 1.0) and is_equal_approx(i_mucho, AguaRender3D.CAIDA_INT_MAX))
	_ok("A8 una película que ya no se ve en el labio solo deja hilos", AguaRender3D.intensidad_caida(AguaRender3D.CAIDA_Q_REF, 0.1) < 0.5)
	_ok("A9 la lámina de cortina lee intensidad, frente y cola del color del vértice", AguaRender3D.CODIGO_CORTINA.contains("COLOR.r") and AguaRender3D.CODIGO_CORTINA.contains("COLOR.g") and AguaRender3D.CODIGO_CORTINA.contains("COLOR.b"))
	_ok("A10 el agua se pega a la arista de los escalones (pegado_escalon) y el hielo no se contagia entre niveles (hielo_nivel)", AguaRender3D.CODIGO.contains("pegado_escalon") and AguaRender3D.CODIGO.contains("hielo_nivel"))
	_ok("A5 topes con nombre: gotas ≤ 64 (%d), pies ≤ 32 (%d)" % [AguaRender3D.GOTAS_MAX, AguaRender3D.PIES_MAX], AguaRender3D.GOTAS_MAX > 0 and AguaRender3D.GOTAS_MAX <= 64 and AguaRender3D.PIES_MAX <= 32)
	_ok("A6 tres capas de vetas a velocidades distintas (VEL_CAIDA %.1f, ×%.1f, ×%.1f)" % [AguaRender3D.VEL_CAIDA, AguaRender3D.CAIDA_VETA2_VEL, AguaRender3D.CAIDA_VETA3_VEL],
			not is_equal_approx(AguaRender3D.CAIDA_VETA2_VEL, AguaRender3D.CAIDA_VETA3_VEL) and not is_equal_approx(AguaRender3D.CAIDA_VETA3_VEL, 1.0))


# ---------------------------------------------------------------------------------------------------------------------
#  B · banco de la cascada
# ---------------------------------------------------------------------------------------------------------------------

func _banco() -> void:
	print("== B · banco de la cascada ==")
	var b: Node3D = BANCO.new()
	root.add_child(b)
	b.call("montar", 2.0)
	await avanzar_s(SEGUNDOS_BANCO)
	var r: AguaRender3D = b.get("render")
	var n: int = int(_param(r, "pies_n"))
	var n_caras: int = int(r.call("caras_caida"))
	_ok("B1 hay caras de caída (%d: una por trocito del labio, 3 casillas × 3) y un solo pie: todo el labio es un tramo (%d)" % [n_caras, n], n_caras == 9 and n == 1)
	var pies: PackedVector4Array = _param(r, "pies")
	var dirs: PackedVector4Array = _param(r, "pies_dir")
	_ok("B2 los arrays del sombreado miden PIES_MAX", pies.size() == AguaRender3D.PIES_MAX and dirs.size() == AguaRender3D.PIES_MAX)
	var pie: Vector3 = b.call("pie_caida")
	var agua_b: AguaSim3D = b.get("agua")
	var cerca: bool = n > 0
	var dir_ok: bool = n > 0
	for i in range(mini(n, pies.size())):
		cerca = cerca and absf(pies[i].y - pie.z) < 1.2 and pies[i].x > 1.5 * BANCO.S and pies[i].x < 5.5 * BANCO.S
		dir_ok = dir_ok and dirs[i].y > 0.9 and dirs[i].z > 0.0 and dirs[i].z <= AguaRender3D.PIE_FUERZA_MAX       # la caída mira al sur: la charca queda hacia +z
		dir_ok = dir_ok and absf(dirs[i].w - float(n_caras - 1) * agua_b.l * 0.5) < 0.01                       # media longitud del tramo: de la primera cara a la última
	_ok("B3 los pies están en el borde de la caída (z ≈ %.1f, entre las columnas 2 y 5)" % pie.z, cerca)
	_ok("B4 su dirección apunta a la charca (+z), su fuerza está entre 0 y PIE_FUERZA_MAX y su media longitud es la del labio", dir_ok)
	_ok("B5 el sombreado sabe que hay lámina de cortina", is_equal_approx(float(_param(r, "cortina_geom")), 1.0))
	var cortinas: MeshInstance3D = r.get("_cortinas")
	_ok("B6 hay una lámina de cortina por cara (%d vértices = 4 × %d)" % [cortinas.mesh.surface_get_array_len(0) if cortinas != null and cortinas.mesh != null else -1, n_caras],
			cortinas != null and cortinas.visible and cortinas.mesh != null and cortinas.mesh.surface_get_array_len(0) == 4 * n_caras)
	var gotas: GPUParticles3D = r.get("_gotas")
	_ok("B7 un único emisor de gotas que emite desde las caras: GOTAS_MAX (%d) burbujas en esta caída, GOTAS_TOPE (%d) como mucho" % [AguaRender3D.GOTAS_MAX, AguaRender3D.GOTAS_TOPE],
			gotas != null and gotas.amount == AguaRender3D.GOTAS_TOPE and gotas.emitting and (gotas.process_material as ParticleProcessMaterial).emission_point_count == n_caras
			and absf(gotas.amount_ratio * float(AguaRender3D.GOTAS_TOPE) - maxf(float(n_caras) * AguaRender3D.GOTAS_POR_CARA, float(AguaRender3D.GOTAS_MAX))) < 0.6)
	var bruma: GPUParticles3D = r.get("_bruma")
	_ok("B7b la caída del banco (alta y con caudal) tiene bruma en el pie, y se apaga con `bruma_caida`", bruma != null and bruma.emitting)
	r.bruma_caida = false
	r.call("_buscar_caidas")
	_ok("B7c sin `bruma_caida` no hay bruma", bruma != null and not bruma.emitting)
	r.bruma_caida = true
	r.call("_buscar_caidas")
	_ok("B8 los uniformes de la cascada llegan con el valor de la constante",
			is_equal_approx(float(_param(r, "caida_veta3")), AguaRender3D.CAIDA_VETA3) and is_equal_approx(float(_param(r, "cortina_opacidad")), AguaRender3D.CORTINA_OPACIDAD)
			and is_equal_approx(float(_param(r, "pie_espuma_radio")), AguaRender3D.PIE_ESPUMA_RADIO) and is_equal_approx(float(_param(r, "onda_pie_rmax")), AguaRender3D.ONDA_PIE_RMAX))
	_ok("B9 los uniformes de los bordes llegan (línea %.2f, manchas %.2f)" % [AguaRender3D.ORILLA_LINEA_RUIDO, AguaRender3D.SOMBRA_ORG_FUERZA],
			is_equal_approx(float(_param(r, "orilla_linea_ruido")), AguaRender3D.ORILLA_LINEA_RUIDO) and is_equal_approx(float(_param(r, "sombra_org_fuerza")), AguaRender3D.SOMBRA_ORG_FUERZA))
	var mat_c: ShaderMaterial = r.get("_mat_cortina")
	_ok("B10 la lámina lleva las tres velocidades de vetas",
			mat_c != null and is_equal_approx(float(mat_c.get_shader_parameter("veta2_vel")), AguaRender3D.CAIDA_VETA2_VEL) and is_equal_approx(float(mat_c.get_shader_parameter("veta3_vel")), AguaRender3D.CAIDA_VETA3_VEL))
	# Interruptores: sin gotas no emite; con el agua estilizada no hay lámina.
	r.gotas_caida = false
	r.set("_gotas_firma", 0)
	r.call("_buscar_caidas")
	_ok("B11 con `gotas_caida` apagado el emisor se para", not gotas.emitting)
	r.gotas_caida = true
	r.agua_filtro = false
	r.set("_gotas_firma", 0)
	r.call("_buscar_caidas")
	_ok("B12 con el agua estilizada no hay lámina de cortina", not cortinas.visible and is_equal_approx(float(_param(r, "cortina_geom")), 0.0))
	# Si la caída desaparece (se corta el manantial y se vacía la meseta) los pies se van.
	r.agua_filtro = true
	var agua: AguaSim3D = b.get("agua")
	for c in [Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)]:
		agua.apagar_fuente(c)
	await avanzar_s(20.0)
	r.set("_gotas_firma", 0)
	r.call("_buscar_caidas")
	_ok("B13 sin manantial la meseta se seca y los pies y las caras desaparecen (%d, %d)" % [int(_param(r, "pies_n")), int(r.call("caras_caida"))], int(_param(r, "pies_n")) == 0 and int(r.call("caras_caida")) == 0)
	b.queue_free()
	await avanzar(5)


# ---------------------------------------------------------------------------------------------------------------------
#  E · la cortina sigue al caudal (1/1): hielo, arranque y corte, caída ancha, esquina
# ---------------------------------------------------------------------------------------------------------------------

const MAPA_ANCHA: PackedStringArray = ["##############", "##MMMMMMMMMM##", "##2222222222##", "#rrrrrrrrrrrrs", "#rrrrrrrrrrrrs", "#rrrrrrrrrrrrs", "##############"]
const MAPA_ESQUINA: PackedStringArray = ["########", "#MMMM###", "#2222###", "#22rrrrs", "#22rrrrs", "#rrrrrrs", "#rrrrrrs", "########"]


func _cortinas_de(r: AguaRender3D) -> int:
	var m: MeshInstance3D = r.get("_cortinas")
	return m.mesh.surface_get_array_len(0) / 4 if m != null and m.visible and m.mesh != null else 0


func _caudal() -> void:
	print("== E · la cortina sigue al caudal ==")
	var b: Node3D = BANCO.new()
	root.add_child(b)
	b.call("montar", 2.0)
	await avanzar_s(SEGUNDOS_BANCO)
	var r: AguaRender3D = b.get("render")
	var agua: AguaSim3D = b.get("agua")
	_ok("E1 cae el agua: %d láminas de cortina" % _cortinas_de(r), _cortinas_de(r) == 9)
	# Se hiela la meseta: arriba sigue habiendo agua (helada) y abajo también, pero ya no corre. Antes la cortina, la espuma y las burbujas seguían.
	for y in [1, 2]:
		for x in [2, 3, 4]:
			agua.helar_casilla(Vector2i(x, y), true)
	await avanzar_s(3.0)
	var gotas: GPUParticles3D = r.get("_gotas")
	_ok("E2 con la meseta helada no hay cortina (%d), ni pies (%d), ni burbujas" % [_cortinas_de(r), int(_param(r, "pies_n"))],
			_cortinas_de(r) == 0 and int(_param(r, "pies_n")) == 0 and int(r.call("caras_caida")) == 0 and (gotas == null or not gotas.emitting))
	for y in [1, 2]:
		for x in [2, 3, 4]:
			agua.helar_casilla(Vector2i(x, y), false)
	await avanzar_s(4.0)
	_ok("E3 al deshelarse vuelve a caer (%d láminas)" % _cortinas_de(r), _cortinas_de(r) == 9)
	# Se corta el manantial: la cortina no desaparece de golpe; su cola cae (COLOR.b de los vértices sube de 0 a 1) y luego se van las caras.
	b.call("abrir_manantial", false)
	var vio_cola: bool = false
	var fin_s: float = -1.0
	for paso in range(90):
		await avanzar(2)
		var m: MeshInstance3D = r.get("_cortinas")
		if m != null and m.visible and m.mesh != null:
			var cols: PackedColorArray = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
			if cols.size() > 0 and cols[0].b > 0.05 and cols[0].b < 0.95:
				vio_cola = true
		if int(r.call("caras_caida")) == 0:
			fin_s = float(paso) * 2.0 / 30.0
			break
	_ok("E4 al cortarse el manantial la cola de la cortina cae (se la ve a media altura) y la caída termina (a los %.1f s)" % fin_s, vio_cola and fin_s > 0.3)
	# Se abre otra vez: nace desde el labio (COLOR.g, el frente, pasa por valores intermedios) y la espuma del pie espera a que llegue abajo.
	b.call("abrir_manantial", true)
	var vio_frente: bool = false
	var pie_antes_de_llegar: bool = false
	for paso in range(150):
		await avanzar(2)
		var m2: MeshInstance3D = r.get("_cortinas")
		if m2 != null and m2.visible and m2.mesh != null:
			var cols2: PackedColorArray = m2.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
			if cols2.size() > 0 and cols2[0].g > 0.05 and cols2[0].g < 0.6:
				vio_frente = true
				var dirs: PackedVector4Array = _param(r, "pies_dir")
				if int(_param(r, "pies_n")) > 0 and dirs[0].z > 0.3:
					pie_antes_de_llegar = true
		if vio_frente and _cortinas_de(r) == 9 and int(_param(r, "pies_n")) > 0 and (_param(r, "pies_dir") as PackedVector4Array)[0].z > 0.5:
			break
	_ok("E5 al abrirse el manantial la cortina baja desde el labio y la espuma del pie empieza cuando llega abajo", vio_frente and not pie_antes_de_llegar and _cortinas_de(r) == 9)
	b.queue_free()
	await avanzar(5)
	# Caída ancha: 10 casillas = 30 caras. Antes solo 16 tenían cortina (PIES_MAX) y el resto del labio quedaba como pared seca.
	var ba: Node3D = BANCO.new()
	ba.set("mapa", MAPA_ANCHA)
	root.add_child(ba)
	ba.call("montar", 2.0)
	await avanzar_s(10.0)
	var ra: AguaRender3D = ba.get("render")
	var dirs_a: PackedVector4Array = _param(ra, "pies_dir")
	_ok("E6 una caída de 10 casillas tiene sus 30 láminas de cortina (%d) y es UN pie (%d) con su media longitud" % [_cortinas_de(ra), int(_param(ra, "pies_n"))],
			_cortinas_de(ra) == 30 and int(_param(ra, "pies_n")) == 1 and absf(dirs_a[0].w - 29.0 * (ba.get("agua") as AguaSim3D).l * 0.5) < 0.01)
	var gotas_a: GPUParticles3D = ra.get("_gotas")
	_ok("E7 y más burbujas que una estrecha (%.0f)" % (gotas_a.amount_ratio * float(AguaRender3D.GOTAS_TOPE) if gotas_a != null else -1.0),
			gotas_a != null and gotas_a.amount_ratio * float(AguaRender3D.GOTAS_TOPE) > float(AguaRender3D.GOTAS_MAX) * 2.0)
	ba.queue_free()
	await avanzar(5)
	# Meseta en L: el trocito de la esquina interior tiene agua cayéndole por dos lados (dos caras); antes solo contaba el salto mayor.
	var be: Node3D = BANCO.new()
	be.set("mapa", MAPA_ESQUINA)
	root.add_child(be)
	be.call("montar", 2.0)
	await avanzar_s(12.0)
	var re: AguaRender3D = be.get("render")
	var caras: Dictionary = re.get("_caras_caida")
	var por_base: Dictionary = {}
	var lados: Dictionary = {}
	for clave in caras:
		por_base[int(clave) / 4] = int(por_base.get(int(clave) / 4, 0)) + 1
		lados[int(clave) % 4] = true
	var doble: bool = false
	for base in por_base:
		doble = doble or int(por_base[base]) >= 2
	_ok("E8 en una meseta en L hay cortina en los dos lados (%d lados, %d láminas) y el trocito de la esquina tiene dos" % [lados.size(), _cortinas_de(re)], lados.size() >= 2 and doble)
	be.queue_free()
	await avanzar(5)


# ---------------------------------------------------------------------------------------------------------------------
#  C · charca sin salto
# ---------------------------------------------------------------------------------------------------------------------

func _sin_caida() -> void:
	print("== C · sin caída ==")
	var b: Node3D = BANCO.new()
	root.add_child(b)
	b.call("montar", 2.0)
	var agua: AguaSim3D = b.get("agua")
	for c in [Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)]:
		agua.apagar_fuente(c)                              # la meseta no vierte nada: solo queda la charca llena
	await avanzar_s(25.0)
	var r: AguaRender3D = b.get("render")
	r.set("_gotas_firma", 0)
	r.call("_buscar_caidas")
	_ok("C1 sin caída no hay pies (%d), ni lámina, ni gotas" % int(_param(r, "pies_n")),
			int(_param(r, "pies_n")) == 0 and (r.get("_cortinas") == null or not (r.get("_cortinas") as MeshInstance3D).visible) and (r.get("_gotas") == null or not (r.get("_gotas") as GPUParticles3D).emitting))
	b.queue_free()
	await avanzar(5)


# ---------------------------------------------------------------------------------------------------------------------
#  D · Bosque 01
# ---------------------------------------------------------------------------------------------------------------------

func _bosque() -> void:
	print("== D · Bosque 01 ==")
	var r: AguaRender3D = maqueta.get("_agua_render") as AguaRender3D
	_ok("D0 el Bosque 01 tiene su dibujo del agua", r != null)
	if r == null:
		return
	_ok("D1 el Bosque 01 (sin cascadas) no tiene pies de caída ni gotas", int(_param(r, "pies_n")) == 0 and (r.get("_gotas") == null or not (r.get("_gotas") as GPUParticles3D).emitting))
	_ok("D2 los uniformes de bordes llegan al agua del Bosque", is_equal_approx(float(_param(r, "sombra_org_escala")), AguaRender3D.SOMBRA_ORG_ESCALA) and is_equal_approx(float(_param(r, "orilla_linea_escala")), AguaRender3D.ORILLA_LINEA_ESCALA))
