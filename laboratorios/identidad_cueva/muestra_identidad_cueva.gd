extends "res://laboratorios/piloto_cueva/piloto_cueva_v1.gd"
## SALA DE MUESTRA DE LA IDENTIDAD DE LA CUEVA DE TERRA FINA (7/12/2026).
## Pablo (chat, 7/12): «Sí, la sala de muestra» · «monta con los packs, pide assets solo si es necesario» · trajo su concepto de la sala
## (Documents\magic-symbols\revision_identidad_cueva_2026-12-07\00_concepto_sala_muestra.webp) y el rostro de Meshy.
## Propuesta: docs/IDENTIDAD_CUEVA_TERRAFINA_2026-12-07.md.
##
## QUÉ ES. El nivel de verdad Cueva_Terrafina (no se toca su mapa) con la luz del piloto de cueva V1, y encima, solo en la sala del cofre de la
## línea (casillas 61-68 × 14-17), la capa «pasadizo enterrado»:
##   · rostro dormido de Giamonios en la pared norte (Meshy, lo único generado), con su chorro de agua a una pila y vetas de savia en la barba;
##   · arco de sillería en la puerta norte (lost_minearch) y en la del oeste, farol, lienzo de sillares;
##   · arco tallado medio enterrado con su tapón de tierra en la pared este (lost_shrinearch);
##   · suelo de losas (lost_flatstone) en el paso, piedra con espirales junto a la pila, raíces de Lost Cave con savia, motas doradas.
## Teclas: Ctrl+F2 muestra / sin muestra · Ctrl+F1 piloto / base (luz) · Ctrl+F3 volver a la sala · Ins cámara · Esc suelta el ratón.
## (Ctrl+1…7 son los saltos de la cueva de prueba: aquí llevan a otro sitio.)

const LC := "res://arte/lostcave/piezas/"
const ROSTRO := "res://arte/identidad_cueva/rostro_giamonios.glb"
const TEX_ROCA := "res://arte/lostcave/texturas/M_Tunnel_roca.png"
const TEX_TIERRA := "res://arte/lostcave/texturas/suelo_lc_tierra.png"
const SAVIA := preload("res://laboratorios/identidad_cueva/savia_venas.gdshader")
const CHORRO := preload("res://laboratorios/identidad_cueva/chorro_boca.gdshader")

## Sala (casillas). Pared norte en la fila 13; puerta norte en (61, 13); puerta oeste en (60, 16); cofre del mapa en (64, 14).
const SALA_INICIO: Vector2i = Vector2i(63, 16)
## --- Rostro --- (x, z en u; el respaldo se mete ROSTRO_DENTRO en la pared)
## 7/12 (Pablo: «Revisa la colocación, fíjate en la muestra»): como en el concepto, el rostro va CENTRADO en la pared del fondo con la pila
## debajo; a la derecha el arco enterrado con el cofre delante; a la izquierda el arco con su farol y un lienzo de sillares hasta el rostro.
const ROSTRO_X: float = 149.5
const ROSTRO_DENTRO: float = 0.8
const ROSTRO_ESCALA: float = 1.0
## Zona de la barba (coordenadas del modelo: x a los lados, y arriba) donde van las vetas de savia.
const BARBA_ANCHO: float = 2.7
const BARBA_ALTO: float = 1.75
## --- Arco enterrado (pared norte, a la derecha del rostro) ---
const ENTERRADO_X: float = 155.7
const ENTERRADO_ESCALA: float = 0.6
const ENTERRADO_HUNDE: float = 0.8
## --- Agua ---
const PILA: Vector2 = Vector2(149.5, 34.65)
const PILA_RADIO: float = 0.85
const PILA_ALTO: float = 0.5
## Cascada de la boca (7/12, Pablo: «arregla la cascada de agua de la boca»). Antes era una varilla recta que nacía a la altura de la nariz
## (2,3 u) y flotaba 0,75 u por delante de la cara. Medido en el modelo (perfil central): la nariz asoma 0,99 u a 2,35 de alto; el hueco de
## la boca, bajo el bigote, está a 1,45 u de alto y 0,55 u por delante del respaldo; la barba vuelve a salir hasta 0,68 u a 1,05 de alto.
const BOCA_ALTO: float = 1.78          ## sobre el pie del modelo: justo bajo el bigote (más abajo la tapaban la barba y sus raíces desde la cámara)
const BOCA_FRENTE: float = 0.86        ## desde el respaldo: a ras del bigote (el perfil da 0,65-0,73 a esa altura; con menos, las raíces de la barba cortaban el chorro)
const CASCADA_G: float = 9.8           ## tiro parabólico: sale en horizontal y cae en la pila salvando la barba
const CASCADA_TRAMOS: int = 16
const CASCADA_RADIO: Vector4 = Vector4(0.06, 0.045, 0.095, 0.065)    ## (ancho, fondo) en la boca · (ancho, fondo) al caer: se abre como una cinta
const CASCADA_ANILLO_CADA: float = 0.55   ## s entre anillos en la pila
## Reguero que rebosa de la pila hacia delante (concepto): puntos del suelo (x, z).
const REGUERO: Array = [Vector2(149.55, 35.45), Vector2(149.47, 36.05), Vector2(149.55, 36.5)]     ## corto: largo se leía como un rayo
## --- Cofres del mapa, recolocados solo en la muestra (Ctrl+F2 los devuelve a su sitio) ---
const COFRE_LINEA: Vector2 = Vector2(153.9, 35.55)        ## el legendario: delante del arco enterrado, a la derecha de la pila
const COFRE_TESORO: Vector2 = Vector2(143.6, 34.4)        ## el pequeño: junto al lienzo de la izquierda
const LIENZO_X: float = 144.7                             ## lienzo de sillares entre el arco norte y el rostro
## --- Losas (lost_flatstone_a 7,3 u de largo a escala 1) ---
const LOSA_PASO: float = 1.4           ## 0,42-0,5 a 1,25 se solapaban en manchas sin juntas; así quedan juntas de tierra entre losas
const LOSA_ESCALA: Vector2 = Vector2(0.33, 0.37)
const ENLOSADO_CENTRO: Vector2 = Vector2(149.5, 37.0)     ## el enlosado es un corro en torno a la pila (concepto); fuera, tierra
const ENLOSADO_RADIO: Vector2 = Vector2(8.0, 4.3)
## --- Luz ---
const FAROL_COLOR: Color = Color(1.0, 0.55, 0.24)
const SAVIA_LUZ: Color = Color(0.85, 0.22, 0.24)
const AGUA_LUZ: Color = Color(0.22, 0.80, 0.85)
const ROSTRO_LUZ: Color = Color(1.0, 0.86, 0.70)          ## relleno cálido tenue desde delante y arriba: que el rostro se lea
const MOTAS_ORO: int = 60

var muestra_activa := true
var _m: Node3D
var _motas_oro: GPUParticles3D
var _cuenta: Dictionary = {}


func _esperar_base() -> void:
	await super._esperar_base()
	if not piloto_listo:
		return
	_mi_quitar_flotantes()
	_m = Node3D.new()
	_m.name = "MuestraIdentidadCueva"
	add_child(_m)
	_mi_montar()
	poner_piedra_calida(piedra_calida)     # 7/12: las piezas del pack de la muestra, con la piedra de la cara (el rostro no está en la lista: no se toca)
	_mi_ir_a_sala()
	poner_muestra(true)
	print("MuestraIdentidadCueva: ", _cuenta)


## La cueva de prueba suelta troncos y cajas flotantes en casillas de SU mapa; en este caen en mitad de los pasillos.
func _mi_quitar_flotantes() -> void:
	for nd in find_children("*", "Flotador3D", true, false):
		nd.queue_free()


## Sin pozos de luz: los de la V1 van en casillas de otro mapa.
func _pozos_de_luz() -> void:
	pass


func poner_muestra(activo: bool) -> void:
	muestra_activa = activo
	if _m != null:
		_m.visible = activo
		for cuerpo in _m.find_children("*", "StaticBody3D", true, false):
			(cuerpo as StaticBody3D).process_mode = Node.PROCESS_MODE_INHERIT if activo else Node.PROCESS_MODE_DISABLED
	if _motas_oro != null:
		_motas_oro.emitting = activo
	if not _cofres_origen.is_empty():
		_mi_cofres(activo)
	if piloto_activo:
		_mi_luz_calida(activo)
	if _rotulo_pc != null:
		_rotulo_pc.text = ("SALA DE MUESTRA · identidad de la cueva" if activo else "SIN MUESTRA (nivel tal cual)") + \
			"  ·  " + ("luz del piloto V1" if piloto_activo else "luz base") + \
			"\nCtrl+F2 muestra / sin muestra · Ctrl+F1 luz piloto / base · Ctrl+F3 volver a la sala · Ins cámara"


func poner_piloto(activo: bool) -> void:
	super.poner_piloto(activo)
	poner_muestra(muestra_activa)


## LUZ DE PIEDRA CÁLIDA (7/12, Pablo: «iguala el color de la piedra gris cálida con el resto de la piedra de las paredes para evitar el
## contraste»). La piedra de los muros YA lleva el tono de la cara (`piedra_calida`), pero la luz del piloto V1 la volvía azul marino: ambiente
## verde azulado, relleno frío y una luz de contorno turquesa que solo da a los muros (CAPA_MUROS). La cara se libraba porque tiene su relleno
## cálido. Aquí esas tres luces pasan al gris cálido de la cara (misma energía: la cueva no se aclara; el tono sí), y la niebla, a pardo oscuro.
## Las antorchas, el agua y los cristales no cambian. Con la muestra apagada vuelve la luz del piloto tal cual.
const LUZ_CALIDA: Dictionary = {
	# Gris APENAS cálido: la piedra ya trae el tono de la cara; con luz tan cálida como ella las rocas salían terracota (doble calidez).
	"sol_color": Color(0.90, 0.89, 0.86),               # relleno de arriba (era 0.88, 0.90, 0.90)
	"ambiente_arriba": Color(0.47, 0.46, 0.44),          # misma luminancia que el verde azulado (0.34, 0.50, 0.58), gris neutro
	"ambiente_abajo": Color(0.26, 0.24, 0.22),
	"niebla_color": Color(0.065, 0.06, 0.055),           # era (0.035, 0.075, 0.095): lo lejano se hundía en azul
}
const CONTORNO_CALIDO: Color = Color(0.62, 0.60, 0.56)    ## contorno de los muros (era turquesa 0.36, 0.62, 0.74)
const CONTORNO_CALIDO_ENERGIA: float = 0.45     ## 0,26 en el piloto; más para que los muros del fondo, en sombra, no se hundan


func _mi_luz_calida(activo: bool) -> void:
	var v: Dictionary = LUZ_PILOTO.duplicate()
	if activo:
		v.merge(LUZ_CALIDA, true)
	LuzZona3D.aplicar_valores(get("_env") as Environment, get("_sol") as DirectionalLight3D, v)
	var env: Environment = get("_env") as Environment
	if env != null and env.fog_enabled:
		env.fog_light_color = v["niebla_color"]
	if _contorno != null:
		_contorno.light_color = CONTORNO_CALIDO if activo else CONTORNO_COLOR
		_contorno.light_energy = CONTORNO_CALIDO_ENERGIA if activo else CONTORNO_ENERGIA
	_mi_claridad_muros(activo)
	_mi_claridad_suelo(activo)


## CLARIDAD DEL SUELO (7/12, Pablo: «Sí, aclarar suelo»). Con los muros igual de claros que la cara, el suelo (0,19 en pantalla) quedaba más
## oscuro que ellos, al revés de la regla del piloto de cueva («suelo más claro que los muros»). Se sube el `brillo` del suelo del laboratorio
## (el piloto lo deja en SUELO_BRILLO) y el color de las losas de la muestra, que deben seguir leyéndose sobre él.
const SUELO_CLARIDAD: float = 5.0
const LOSAS_CLARIDAD: float = 1.6
var _losas_color: Dictionary = {}       ## material -> color original

func _mi_claridad_suelo(activo: bool) -> void:
	var mat: ShaderMaterial = _pc_lab.get("_mat") as ShaderMaterial if _pc_lab != null else null
	if mat != null:
		mat.set_shader_parameter("brillo", SUELO_BRILLO * (SUELO_CLARIDAD if activo else 1.0))
	_mi_aclarar("muestra_losa", LOSAS_CLARIDAD if activo else 1.0, _losas_color)
	_mi_aclarar("muestra_arco", ARCO_CLARIDAD if activo else 1.0, _arco_color)


## ARCO ENTERRADO (7/12, Pablo: «Tmb aclara el arco que quedó gris oscuro»): con los muros y el suelo aclarados, el arco tallado del este
## (lost_shrinearch y sus sillares caídos) era lo único que seguía gris oscuro. Mismo método que las losas.
const ARCO_CLARIDAD: float = 1.8
var _arco_color: Dictionary = {}


## Multiplica por `k` el color de los materiales de las piezas del grupo (guarda el original la primera vez; k = 1 lo devuelve).
func _mi_aclarar(grupo: String, k: float, guardados: Dictionary) -> void:
	if guardados.is_empty():
		for pieza in get_tree().get_nodes_in_group(grupo):
			for g in (pieza as Node).find_children("*", "MeshInstance3D", true, false):
				var mi := g as MeshInstance3D
				if mi.mesh == null:
					continue
				for s in mi.mesh.get_surface_count():
					var m: Material = mi.get_surface_override_material(s)
					if m == null:
						m = mi.mesh.surface_get_material(s)
					if m is ShaderMaterial and Ocluso3D.es_comun(m) and not guardados.has(m):
						var c = (m as ShaderMaterial).get_shader_parameter("color")
						guardados[m] = c if c is Color else Color.WHITE
					elif m is StandardMaterial3D and not guardados.has(m):
						guardados[m] = (m as StandardMaterial3D).albedo_color
		_cuenta["materiales_" + grupo] = guardados.size()
	for m in guardados:
		var c0: Color = guardados[m]
		var c1 := Color(c0.r * k, c0.g * k, c0.b * k, c0.a)
		if m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter("color", c1)
		else:
			(m as StandardMaterial3D).albedo_color = c1


## CLARIDAD DE LOS MUROS (7/12, Pablo: «Sí, igualar claridad»). Con el tono ya igualado, la cara (luz 0,46 en pantalla) seguía el doble de
## clara que los muros (0,15–0,29). Se aclara el COLOR de los materiales de las rocas de muro (las que el laboratorio de suelo lista en
## `_paredes`, las mismas de la luz de contorno) y se sube su contorno; no se toca la luz general, para que el suelo y las piezas sigan igual.
const MUROS_CLARIDAD: float = 1.45
var _muros_color: Dictionary = {}       ## ShaderMaterial -> color original

func _mi_claridad_muros(activo: bool) -> void:
	if _muros_color.is_empty() and _pc_lab != null:
		for mi in _pc_lab.get("_paredes"):
			if not is_instance_valid(mi) or not (mi is GeometryInstance3D):
				continue
			for g in ([mi] + (mi as Node).find_children("*", "GeometryInstance3D", true, false)):
				var gi := g as GeometryInstance3D
				var mats: Array = [gi.material_override]
				if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
					for s in (gi as MeshInstance3D).mesh.get_surface_count():
						var so: Material = (gi as MeshInstance3D).get_surface_override_material(s)
						mats.append(so if so != null else (gi as MeshInstance3D).mesh.surface_get_material(s))
				for m in mats:
					if m is ShaderMaterial and Ocluso3D.es_comun(m) and not _muros_color.has(m):
						var c = (m as ShaderMaterial).get_shader_parameter("color")
						_muros_color[m] = c if c is Color else Color.WHITE
		_cuenta["materiales_muro"] = _muros_color.size()
	for m in _muros_color:
		var c0: Color = _muros_color[m]
		var k: float = MUROS_CLARIDAD if activo else 1.0
		(m as ShaderMaterial).set_shader_parameter("color", Color(c0.r * k, c0.g * k, c0.b * k, c0.a))


func _mi_ir_a_sala() -> void:
	var lanzador: Node = get_tree().get_first_node_in_group("spellcaster")
	var jugador: Node3D = lanzador.get("jugador") as Node3D if lanzador != null else null
	if jugador == null:
		return
	var p: Vector3 = Terreno3D.centro_de(SALA_INICIO, Terreno3D.y_pies(SALA_INICIO))
	var pj: Node3D = jugador.get("pj") as Node3D
	if pj != null:
		pj.position = p
	jugador.position = p


func _unhandled_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k != null and k.pressed and not k.echo and k.ctrl_pressed:
		if k.keycode == KEY_F2:
			poner_muestra(not muestra_activa)
			get_viewport().set_input_as_handled()
			return
		if k.keycode == KEY_F3:
			_mi_ir_a_sala()
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(ev)


# ---------------------------------------------------------------------------------------------------------------------
#  Montaje
# ---------------------------------------------------------------------------------------------------------------------

func _mi_y0() -> float:
	return Terreno3D.alto_suelo


func _mi_montar() -> void:
	var S: float = Terreno3D.casilla
	var muro_n: float = 14.0 * S                  # cara sur de la pared norte (z)
	_mi_rostro(muro_n)
	_mi_agua()
	# Arco de sillería en la puerta norte (61, 13) y en la oeste (60, 16), girado para mirar al pasillo.
	var arco_n := _mi_pieza(LC + "lost_minearch.tscn", Vector3(61.5 * S, _mi_y0(), muro_n - 0.15), 0.0, 1.0)
	var arco_o := _mi_pieza(LC + "lost_minearch.tscn", Vector3(61.0 * S + 0.15, _mi_y0(), 16.5 * S), 90.0, 1.0)
	for arco in [arco_n, arco_o]:          # sillares gris oscuro junto a los muros aclarados: se aclaran con el arco enterrado
		if arco != null:
			arco.add_to_group("muestra_arco")
	# Hiedra colgando del arco norte (concepto: arco con hiedra a la izquierda).
	if arco_n != null:
		var alto_arco: float = _mi_caja(arco_n).end.y
		_mi_pieza("res://arte/stylescape/piezas/ss_hangingivy_02.tscn", Vector3(61.5 * S - 0.9, alto_arco - 0.25, muro_n + 0.05), 0.0, 0.9)
	# Arco tallado medio enterrado en la pared norte, a la derecha del rostro (concepto), con su tapón de tierra y raíces.
	_mi_arco_enterrado(Vector3(ENTERRADO_X, _mi_y0(), muro_n - 0.1))
	# Farol colgado en la jamba derecha del arco norte (concepto: farol de pared junto al arco de la izquierda).
	_mi_atrezo("lost_lantern", Vector2(61.5 * S + 1.45, muro_n + 0.3), 0.0, 1.0, 1.25)
	_mi_luz(Vector3(61.5 * S + 1.45, _mi_y0() + 1.5, muro_n + 0.9), FAROL_COLOR, 2.2, 7.0, false)
	# Lienzo de sillares a la izquierda del rostro, entre el arco y el rostro, contra la pared (concepto).
	for k in 3:
		_mi_pieza(LC + "lost_stair_d.tscn", Vector3(LIENZO_X + float(k) * 0.04, _mi_y0() + 0.02 + float(k) * 0.34, muro_n - 0.1), 180.0 + float(k) * 4.0, 0.42, Vector3(-90.0, 0.0, 0.0))
	# Cofres del mapa a su sitio del concepto, enlosado en corro y el reguero de la pila.
	_mi_cofres(true)
	_mi_losas()
	# (7/12: sin reguero en el suelo: Pablo lo vio como una mancha que ensucia el suelo, no como agua)
	# Piedrecitas sueltas.
	var R := RandomNumberGenerator.new()
	R.seed = 7
	for k in 9:
		var q := Vector2(R.randf_range(143.0, 158.0), R.randf_range(33.3, 40.5))
		if q.distance_to(PILA) < PILA_RADIO + 0.4 or q.distance_to(COFRE_LINEA) < 1.0 or q.distance_to(COFRE_TESORO) < 0.9 or absf(q.x - PILA.x) < 0.5:
			continue
		_mi_pieza(LC + "lost_stonearray_c.tscn", Vector3(q.x, _mi_y0() - 0.03, q.y), R.randf() * 360.0, R.randf_range(0.09, 0.16))
	_mi_motas_doradas()


# ---------------------------------------------------------------------------------------------------------------------

func _mi_rostro(muro_n: float) -> void:
	var escena: PackedScene = load(ROSTRO) as PackedScene
	if escena == null:
		push_warning("MuestraIdentidadCueva: no encuentro %s" % ROSTRO)
		return
	var r: Node3D = escena.instantiate() as Node3D
	r.name = "RostroGiamonios"
	_m.add_child(r)
	r.scale = Vector3.ONE * ROSTRO_ESCALA
	# El modelo mira a +Z (hacia la cámara) con el respaldo en z = -1,325 · escala.
	var fondo: float = 1.325 * ROSTRO_ESCALA
	r.position = Vector3(ROSTRO_X, _mi_y0() - 0.05, muro_n - ROSTRO_DENTRO + fondo)
	# Vetas de savia solo en la barba de raíces (abajo y al centro del modelo).
	var mat := ShaderMaterial.new()
	mat.shader = SAVIA
	mat.set_shader_parameter("fuerza", 0.6)
	for mi in r.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		m3.material_overlay = _mi_overlay_barba(mat, m3, r)
	# Cuerpo: que la jugadora no se meta dentro.
	_mi_cuerpo_caja(Vector3(ROSTRO_X, _mi_y0() + 2.0, muro_n - ROSTRO_DENTRO + fondo * 0.9), Vector3(6.6, 4.0, fondo * 1.7))
	# Luces: relleno cálido desde delante, brillo granate bajo en la barba.
	var relleno := SpotLight3D.new()
	relleno.light_color = ROSTRO_LUZ
	relleno.light_energy = 1.6
	relleno.spot_range = 11.0
	relleno.spot_angle = 34.0
	relleno.spot_attenuation = 0.6
	relleno.shadow_enabled = false
	_m.add_child(relleno)
	relleno.global_position = Vector3(ROSTRO_X - 0.5, _mi_y0() + 5.5, muro_n + 5.5)
	relleno.look_at(Vector3(ROSTRO_X, _mi_y0() + 2.0, muro_n + 0.6), Vector3.UP)
	_mi_luz(Vector3(ROSTRO_X, _mi_y0() + 0.45, muro_n + 1.6), SAVIA_LUZ, 0.4, 3.2, false)
	_cuenta["rostro"] = 1


## Copia del sombreador de savia limitada a la barba: se pasan los límites en coordenadas del mundo.
func _mi_overlay_barba(base: ShaderMaterial, _mi: MeshInstance3D, r: Node3D) -> ShaderMaterial:
	var mat: ShaderMaterial = base.duplicate() as ShaderMaterial
	var sh := Shader.new()
	sh.code = SAVIA.code.replace("uniform float latido_minimo = 0.35;",
		"uniform float latido_minimo = 0.35;\nuniform vec3 caja_min = vec3(-1e9);\nuniform vec3 caja_max = vec3(1e9);").replace(
		"	ALBEDO = c * fuerza;",
		"	vec3 dentro = step(caja_min, p_mundo) * step(p_mundo, caja_max);\n	float d = dentro.x * dentro.y * dentro.z;\n	float borde = smoothstep(caja_max.y, caja_max.y - 0.5, p_mundo.y);\n	ALBEDO = c * fuerza * d * borde;")
	mat.shader = sh
	var o: Vector3 = r.global_position
	mat.set_shader_parameter("caja_min", o + Vector3(-BARBA_ANCHO, -0.2, -5.0))
	mat.set_shader_parameter("caja_max", o + Vector3(BARBA_ANCHO, BARBA_ALTO, 5.0))
	return mat


func _mi_agua() -> void:
	var roca := _mi_mat_triplanar(TEX_ROCA, Color(1.0, 0.98, 0.93), 0.9)
	var p := Vector3(PILA.x, _mi_y0(), PILA.y)
	# Pila: aro grueso de piedra (toro aplastado) sobre una base, y el agua aprobada dentro.
	var aro := TorusMesh.new()
	aro.inner_radius = PILA_RADIO * 0.66
	aro.outer_radius = PILA_RADIO
	aro.rings = 40
	aro.ring_segments = 14
	var mi := MeshInstance3D.new()
	mi.name = "PilaAro"
	mi.mesh = aro
	mi.material_override = roca
	_m.add_child(mi)
	mi.global_position = p + Vector3(0.0, PILA_ALTO * 0.62, 0.0)
	mi.scale = Vector3(1.0, PILA_ALTO * 2.6, 1.0)
	var base := CylinderMesh.new()
	base.top_radius = PILA_RADIO * 0.86
	base.bottom_radius = PILA_RADIO * 0.95
	base.height = PILA_ALTO * 0.6
	base.radial_segments = 32
	var mb := MeshInstance3D.new()
	mb.mesh = base
	mb.material_override = roca
	_m.add_child(mb)
	mb.global_position = p + Vector3(0.0, PILA_ALTO * 0.3 - 0.05, 0.0)
	var agua := CylinderMesh.new()
	agua.top_radius = PILA_RADIO * 0.72
	agua.bottom_radius = PILA_RADIO * 0.72
	agua.height = 0.04
	agua.radial_segments = 36
	var ma := MeshInstance3D.new()
	ma.name = "PilaAgua"
	ma.mesh = agua
	ma.material_override = AcueductoMeshy.material_agua(false)
	ma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_m.add_child(ma)
	ma.global_position = p + Vector3(0.0, PILA_ALTO * 0.8, 0.0)
	_mi_cuerpo_cilindro(p + Vector3(0.0, PILA_ALTO * 0.5, 0.0), PILA_RADIO, PILA_ALTO)
	_mi_cascada()
	_mi_luz(Vector3(PILA.x, _mi_y0() + 0.9, PILA.y + 0.2), AGUA_LUZ, 0.35, 3.5, false)
	_cuenta["pila"] = 1


## Cascada: tubo que sigue un tiro parabólico de la boca a la pila, más ancho abajo (se abre como una cinta), con el agua aprobada y
## franjas que corren hacia abajo; donde cae, salpicadura continua y anillos en el agua de la pila.
func _mi_cascada() -> void:
	var muro_n: float = 14.0 * Terreno3D.casilla
	var boca := Vector3(ROSTRO_X, _mi_y0() - 0.05 + BOCA_ALTO * ROSTRO_ESCALA, muro_n - ROSTRO_DENTRO + BOCA_FRENTE * ROSTRO_ESCALA)
	var cae := Vector3(PILA.x, _mi_y0() + PILA_ALTO * 0.8, PILA.y - 0.15)
	var h: float = boca.y - cae.y
	var t_total: float = sqrt(2.0 * h / CASCADA_G)
	var v: float = (cae.z - boca.z) / t_total
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados := 10
	var largo := 0.0
	var antes := boca
	for i in CASCADA_TRAMOS + 1:
		var f: float = float(i) / float(CASCADA_TRAMOS)
		var t: float = t_total * f
		var p := boca + Vector3(0.0, -0.5 * CASCADA_G * t * t, v * t)
		largo += p.distance_to(antes)
		antes = p
		var tang := Vector3(0.0, -CASCADA_G * t, v).normalized()
		var lado := Vector3.RIGHT
		var normal := lado.cross(tang).normalized()
		var rx: float = lerpf(CASCADA_RADIO.x, CASCADA_RADIO.z, f * f)
		var rz: float = lerpf(CASCADA_RADIO.y, CASCADA_RADIO.w, f)
		for k in lados + 1:
			var ang: float = TAU * float(k) / float(lados)
			st.set_uv(Vector2(float(k) / float(lados), f))
			st.set_normal((lado * cos(ang) + normal * sin(ang)).normalized())
			st.add_vertex(p + lado * (cos(ang) * rx) + normal * (sin(ang) * rz))
	for i in CASCADA_TRAMOS:
		for k in lados:
			var a0 := i * (lados + 1) + k
			var b0 := a0 + lados + 1
			st.add_index(a0)
			st.add_index(b0)
			st.add_index(a0 + 1)
			st.add_index(a0 + 1)
			st.add_index(b0)
			st.add_index(b0 + 1)
	var mi := MeshInstance3D.new()
	mi.name = "Cascada"
	mi.mesh = st.commit()
	# 7/12 (Pablo: «el agua no parece agua corriendo»): sombreado propio de chorro, como la cortina de las cascadas del juego (hebras que
	# bajan, transparente, borde por Fresnel, espuma al pie). El material de superficie del agua aprobada lo dejaba en un tubo liso que brillaba.
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.035
	ruido.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.generate_mipmaps = true
	tex.noise = ruido
	var mat := ShaderMaterial.new()
	mat.shader = CHORRO
	mat.set_shader_parameter("ruido", tex)
	mat.set_shader_parameter("largo", largo)
	mat.render_priority = 10      # el agua no escribe profundidad: sin esto, las vetas aditivas de la barba se pintaban encima (salía rosa)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_m.add_child(mi)
	# Gotas sueltas que se separan del chorro y caen con él (mismo tiro): lo que más dice «agua» en una caída.
	var gota := SphereMesh.new()      # bolitas, no cuadrados (los quads se leían como píxeles blancos)
	gota.radius = 0.018
	gota.height = 0.036
	gota.radial_segments = 8
	gota.rings = 4
	var mg := StandardMaterial3D.new()
	mg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mg.render_priority = 11
	mg.vertex_color_use_as_albedo = true
	gota.material = mg
	var gotas := CPUParticles3D.new()
	gotas.name = "GotasCascada"
	gotas.mesh = gota
	gotas.amount = 22
	gotas.lifetime = t_total
	gotas.local_coords = false
	gotas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	gotas.emission_sphere_radius = 0.04
	gotas.direction = Vector3(0.0, 0.0, 1.0)
	gotas.spread = 9.0
	gotas.initial_velocity_min = v * 0.85
	gotas.initial_velocity_max = v * 1.12
	gotas.gravity = Vector3(0.0, -CASCADA_G, 0.0)
	gotas.scale_amount_min = 0.5
	gotas.scale_amount_max = 1.2
	var rampa := Gradient.new()
	rampa.set_color(0, Color(0.93, 0.98, 1.0, 0.85))
	rampa.set_color(1, Color(0.70, 0.90, 0.92, 0.5))
	gotas.color_ramp = rampa
	_m.add_child(gotas)
	gotas.global_position = boca
	# Donde cae: salpicadura continua y un anillo cada poco.
	VfxPuzle3D.caida_chorro(_m, cae, 0.55, true)
	var reloj := Timer.new()
	reloj.wait_time = CASCADA_ANILLO_CADA
	reloj.autostart = true
	_m.add_child(reloj)
	reloj.timeout.connect(func() -> void:
		if _m.visible:
			VfxPuzle3D.anillo_caida(_m, cae, 0.42))
	_cuenta["cascada"] = CASCADA_TRAMOS


func _mi_arco_enterrado(pie: Vector3) -> void:
	var a := _mi_pieza(LC + "lost_shrinearch.tscn", pie - Vector3(0.0, ENTERRADO_HUNDE, 0.0), 0.0, ENTERRADO_ESCALA)
	if a == null:
		return
	a.add_to_group("muestra_arco")
	# Tapón de tierra: llena la luz del arco y se derrama hacia la sala (concepto: arco de la derecha).
	var tierra := _mi_mat_triplanar(TEX_TIERRA, Color(0.92, 0.80, 0.68), 0.5)
	for t in [[Vector3(0.0, 0.35, 0.05), Vector3(0.95, 1.45, 0.5)], [Vector3(0.0, -0.02, 0.6), Vector3(1.3, 0.35, 0.8)],
			[Vector3(0.95, -0.04, 1.15), Vector3(0.6, 0.2, 0.5)]]:
		var e := SphereMesh.new()
		e.radius = 1.0
		e.height = 2.0
		e.radial_segments = 24
		e.rings = 12
		var mi := MeshInstance3D.new()
		mi.mesh = e
		mi.material_override = tierra
		_m.add_child(mi)
		mi.global_position = pie + (t[0] as Vector3)
		mi.scale = t[1] as Vector3
	_mi_cuerpo_caja(pie + Vector3(0.0, 0.6, 0.5), Vector3(2.0, 1.2, 1.4))
	# Raíces (de las que cuelgan, en Lost Cave) que bajan del intradós del arco sobre el tapón, con savia.
	_mi_raiz(LC + "lost_smallroot_a.tscn", pie + Vector3(-0.35, 1.9, 0.15), Vector3(0.0, 20.0, 0.0), 0.8)
	_mi_raiz(LC + "lost_smallroot_c.tscn", pie + Vector3(0.4, 1.8, 0.2), Vector3(0.0, -30.0, 0.0), 0.75)
	# Sillares caídos junto al arco.
	var sillares := _mi_pieza(LC + "lost_stair_e.tscn", pie + Vector3(1.6, 0.0, 0.9), -30.0, 0.3)
	if sillares != null:
		sillares.add_to_group("muestra_arco")
	# Luz templada y baja delante: en el concepto el arco enterrado se lee; con solo la de la cueva quedaba negro.
	_mi_luz(pie + Vector3(0.0, 1.6, 1.8), Color(1.0, 0.82, 0.62), 0.9, 4.5, false)


func _mi_raiz(ruta: String, pos: Vector3, giro: Vector3, esc: float) -> void:
	var n := _mi_pieza(ruta, pos, giro.y, esc, Vector3(giro.x, 0.0, giro.z))
	if n == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = SAVIA
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = mat


func _mi_losas() -> void:
	var S: float = Terreno3D.casilla
	var R := RandomNumberGenerator.new()
	R.seed = 3
	# Enlosado de la sala (concepto: losas grandes e irregulares con tierra y musgo en las juntas): rejilla al tresbolillo con huecos,
	# más tupida en el centro y rala hacia las paredes, sin pisar el pie del rostro, la pila, el arco enterrado ni el cofre.
	var libres: Array = [[Vector2(ROSTRO_X, 14.0 * S + 0.4), 3.4], [PILA, PILA_RADIO + 0.3], [Vector2(ENTERRADO_X, 14.0 * S + 0.6), 1.5],
		[COFRE_LINEA, 0.75], [COFRE_TESORO, 0.7]]
	var paso := LOSA_PASO
	var fila := 0
	var z := 14.0 * S + 0.55
	while z < 18.0 * S - 0.3:
		var x := 61.0 * S + 0.5 + (paso * 0.5 if fila % 2 == 1 else 0.0)
		while x < 69.0 * S - 0.4:
			var q := Vector2(x + R.randf_range(-0.2, 0.2), z + R.randf_range(-0.2, 0.2))
			var ok := true
			for l in libres:
				if q.distance_to(l[0]) < float(l[1]):
					ok = false
			# Corro de losas en torno a la pila (concepto): dentro de la elipse casi continuo; fuera, alguna suelta sobre la tierra.
			var e: Vector2 = (q - ENLOSADO_CENTRO) / ENLOSADO_RADIO
			if ok and R.randf() < (0.97 if e.length() < 1.0 else 0.3):
				var ruta: String = LC + ("lost_flatstone_a.tscn" if R.randf() < 0.6 else "lost_flatstone_b.tscn")
				var n := _mi_pieza(ruta, Vector3(q.x, _mi_y0(), q.y), R.randf() * 360.0, R.randf_range(LOSA_ESCALA.x, LOSA_ESCALA.y))
				if n != null:
					_mi_asentar(n, 0.02 + R.randf() * 0.015)     # alturas algo distintas: donde dos losas se pisan no parpadean
					n.add_to_group("muestra_losa")
			x += paso
		z += paso * 0.86
		fila += 1


## Los dos cofres del mapa (CofrePuzle: se abren por la distancia a su posición, así que siguen abriéndose donde se pongan). `activo` = a
## su sitio del concepto; false = de vuelta a su casilla del mapa.
var _cofres_origen: Dictionary = {}

func _mi_cofres(activo: bool) -> void:
	if _cofres_origen.is_empty():
		for n in get_tree().get_nodes_in_group("e_cofre"):
			var nd := n as Node3D
			var p := nd.global_position
			if p.x < 140.0 or p.x > 159.0 or p.z < 32.0 or p.z > 41.5:
				continue
			var legendario: bool = String(nd.get("glifo")) != "" or String(nd.get("calidad")) == "legendario"
			_cofres_origen[nd] = [p, COFRE_LINEA if legendario else COFRE_TESORO]
	for nd in _cofres_origen:
		if not is_instance_valid(nd):
			continue
		var o: Vector3 = _cofres_origen[nd][0]
		var d: Vector2 = _cofres_origen[nd][1]
		(nd as Node3D).global_position = Vector3(d.x, o.y, d.y) if activo else o
		var col = nd.get("columna")
		# Solo si la columna va suelta (fuera del cofre). El legendario lleva un hilo dorado COLGADO DE LA TAPA (BrilloTapa3D), que ya se
		# mueve con él: moverlo aparte lo sacaba del cofre (las líneas amarillas sobre el suelo que vio Pablo el 7/12).
		if col is Node3D and is_instance_valid(col) and not nd.is_ancestor_of(col):
			(col as Node3D).global_position = Vector3(d.x, (col as Node3D).global_position.y, d.y) if activo else Vector3(o.x, (col as Node3D).global_position.y, o.z)
		_mi_sombra_cofre(o, Vector3(d.x, o.y, d.y), activo)


## La sombra de base del cofre es una CALCA (Decal) que el suelo de la cueva (escenas/cueva_suelo_lab.gd, `_crear_sombras_base`) pone en
## `_props`, no un hijo del cofre: al moverlo se quedaba una mancha oscura redonda donde estaba (7/12). Se lleva con él la calca que cae
## bajo su sitio original (y se devuelve al apagar la muestra).
func _mi_sombra_cofre(origen: Vector3, destino: Vector3, activo: bool) -> void:
	var desde: Vector3 = origen if activo else destino
	var hacia: Vector3 = destino if activo else origen
	for dn in find_children("*", "Decal", true, false):
		var dec := dn as Decal
		var p := dec.global_position
		if Vector2(p.x - desde.x, p.z - desde.z).length() < 0.4:
			dec.global_position = Vector3(p.x + hacia.x - desde.x, p.y, p.z + hacia.z - desde.z)
			_cuenta["sombra_cofre"] = int(_cuenta.get("sombra_cofre", 0)) + 1


## Reguero que rebosa de la pila y corre por una junta del enlosado hacia delante (concepto): cinta plana del agua aprobada.
func _mi_reguero() -> void:
	var mat := AcueductoMeshy.material_agua(false)      # la honda: la somera brillaba como un rayo sobre el suelo oscuro
	for i in REGUERO.size() - 1:
		var a: Vector2 = REGUERO[i]
		var b: Vector2 = REGUERO[i + 1]
		var cinta := BoxMesh.new()
		cinta.size = Vector3(0.09 - 0.015 * float(i), 0.01, a.distance_to(b) + 0.06)
		var mi := MeshInstance3D.new()
		mi.name = "Reguero%d" % i
		mi.mesh = cinta
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_m.add_child(mi)
		var c := (a + b) * 0.5
		mi.global_position = Vector3(c.x, _mi_y0() + 0.045, c.y)
		mi.rotation.y = atan2(b.x - a.x, b.y - a.y)
	_cuenta["reguero"] = REGUERO.size() - 1


# ---------------------------------------------------------------------------------------------------------------------
#  Ayudas
# ---------------------------------------------------------------------------------------------------------------------

func _mi_pieza(ruta: String, pos: Vector3, giro_y: float, esc: float, giro_xz: Vector3 = Vector3.ZERO) -> Node3D:
	var ps: PackedScene = load(ruta) as PackedScene
	if ps == null:
		push_warning("MuestraIdentidadCueva: no encuentro %s" % ruta)
		return null
	var n: Node3D = ps.instantiate() as Node3D
	_m.add_child(n)
	n.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(giro_xz.x), deg_to_rad(giro_y), deg_to_rad(giro_xz.z))).scaled(Vector3.ONE * esc), pos)
	# Sin cuerpos propios: la muestra pone los suyos donde hacen falta.
	for c in n.find_children("*", "CollisionObject3D", true, false):
		(c as Node).queue_free()
	var tipo: String = ruta.get_file().get_basename()
	_cuenta[tipo] = int(_cuenta.get(tipo, 0)) + 1
	return n


## Pieza con emisión (farol): por el camino del atrezo del mapa, que respeta sus materiales y su luz.
func _mi_atrezo(id: String, q: Vector2, giro_g: float, esc: float, dy: float = 0.0) -> void:
	var props: Node3D = get("_props") as Node3D
	var c := Vector2i(int(floor(q.x / Terreno3D.casilla)), int(floor(q.y / Terreno3D.casilla)))
	var centro := Vector2((float(c.x) + 0.5) * Terreno3D.casilla, (float(c.y) + 0.5) * Terreno3D.casilla)
	var t := PackedStringArray(["atrezo", id, str(c.x), str(c.y), "giro=%.1f" % giro_g, "dx=%.3f" % (q.x - centro.x),
		"dz=%.3f" % (q.y - centro.y), "dy=%.3f" % dy, "escala=%.2f" % esc, "sombra=no"])
	var antes: int = props.get_child_count()
	call("_atrezo_del_mapa", t)
	if props.get_child_count() > antes:
		props.get_child(props.get_child_count() - 1).reparent(_m)
		_cuenta[id] = int(_cuenta.get(id, 0)) + 1
	else:
		push_warning("MuestraIdentidadCueva: no se puso «%s»" % id)


func _mi_caja(n: Node3D) -> AABB:
	var caja := AABB()
	var primera := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		if m3.mesh == null:
			continue
		var b: AABB = m3.global_transform * m3.mesh.get_aabb()
		caja = b if primera else caja.merge(b)
		primera = false
	return caja


## Hunde la pieza hasta que su cara de arriba quede `sobresale` u por encima del suelo.
func _mi_asentar(n: Node3D, sobresale: float) -> void:
	var b := _mi_caja(n)
	n.global_position.y += (_mi_y0() + sobresale) - b.end.y


func _mi_mat_triplanar(ruta: String, tinte: Color, escala_uv: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(ruta) as Texture2D
	m.albedo_color = tinte
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * escala_uv
	m.roughness = 0.95
	return m


func _mi_luz(pos: Vector3, color: Color, energia: float, alcance: float, sombra: bool) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energia
	l.omni_range = alcance
	l.omni_attenuation = 1.1
	l.shadow_enabled = sombra
	l.light_specular = 0.1
	_m.add_child(l)
	l.global_position = pos


func _mi_cuerpo_caja(centro: Vector3, tam: Vector3) -> void:
	var b := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = tam
	f.shape = s
	b.add_child(f)
	_m.add_child(b)
	b.global_position = centro


func _mi_cuerpo_cilindro(centro: Vector3, radio: float, alto: float) -> void:
	var b := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = radio
	s.height = alto
	f.shape = s
	b.add_child(f)
	_m.add_child(b)
	b.global_position = centro


## Motas doradas lentas en la sala (diap. 15: las hadas de la cámara moura). Las turquesa de la V1 siguen a la jugadora por toda la cueva.
func _mi_motas_doradas() -> void:
	_motas_oro = GPUParticles3D.new()
	_motas_oro.name = "MotasOro"
	_motas_oro.amount = MOTAS_ORO
	_motas_oro.lifetime = 8.0
	_motas_oro.preprocess = 8.0
	_motas_oro.visibility_aabb = AABB(Vector3(-10, -2, -6), Vector3(20, 8, 12))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(7.5, 1.4, 3.5)
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.08
	pm.gravity = Vector3(0.0, 0.015, 0.0)
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.0))
	curva.add_point(Vector2(0.3, 1.0))
	curva.add_point(Vector2(0.7, 1.0))
	curva.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = curva
	pm.alpha_curve = ct
	_motas_oro.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var punto := GradientTexture2D.new()
	punto.gradient = grad
	punto.fill = GradientTexture2D.FILL_RADIAL
	punto.fill_from = Vector2(0.5, 0.5)
	punto.fill_to = Vector2(1.0, 0.5)
	punto.width = 32
	punto.height = 32
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.0, 0.78, 0.42, 0.55)
	m.albedo_texture = punto
	q.material = m
	_motas_oro.draw_pass_1 = q
	_motas_oro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_m.add_child(_motas_oro)
	_motas_oro.global_position = Vector3(152.0, _mi_y0() + 1.8, 36.0)
