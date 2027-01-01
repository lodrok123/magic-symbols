@abstract
# HechizoVivo · materia: lo que llena cada tanda de casillas (sólido, líquido, energía) y la solidez que la protege.
extends "res://magia/hechizo_vivo/hechizo_vivo_zonas.gd"

## Cuándo entra el agua de un hechizo líquido: 0,4 s + 0,07 s por cada unidad de semieje Y, hasta 0,8 s (la caída de la masa del VFX por estado).
static func tiempo_caida(geo: Dictionary) -> float:
	return minf(T_CAIDA_BASE_V2 + T_CAIDA_POR_Y_V2 * float(geo.get("y", 0.0)), T_CAIDA_MAX_V2)

## Una tanda de casillas cobra vida: el estado del elemento la llena (MATERIA_V2) y, si hay `solidez`, un SolidezV2 la protege por encima.
func _vivir(ctx: Dictionary, solidez: float, refleja: bool) -> int:
	var vuelta: bool = bool(ctx.get("vuelta", false))
	if vuelta and seco:
		return 0                                           # R2: la previsión no cuenta la vuelta
	_golpes_del_camino(ctx)
	var sigue: bool = bool(ctx.get("sigue", false)) and solidez > 0.0
	if sigue and not seco:
		_solidez_sigue(ctx, solidez, refleja)              # R1: la solidez del volumen que viaja se mueve con él (también en un paso sin casillas nuevas)
	if (ctx["celdas"] as Array).is_empty():
		if sigue and not seco:
			_plantar_muro(ctx)                                 # 27/12/2026: el último paso casi nunca gana casillas nuevas
		return 0
	if CONTACTO_V2.has(String(ctx["estado"])) or vuelta:
		_contacto(ctx, GRUPOS_CONTACTO + [GRUPO_TOCA_AGUA] if String(ctx["estado"]) == "liquido" else GRUPOS_CONTACTO)                                    # R2: en la vuelta TODOS los estados golpean lo que cruzan (en la ida los de zona lo hacen por su pulso)
	if vuelta:
		return 0                                           # …pero sin repetir la materia
	if seco:
		return _materia_seca(ctx)
	var n: int = int(call(String(MATERIA_V2[String(ctx["estado"])]), ctx))
	if sigue:
		_plantar_muro(ctx)
	if solidez > 0.0 and not sigue:
		var s: Lanzador3D.SolidezV2 = _solidez(ctx, solidez, refleja)
		# 22/11 (A4 de PLAN_COMBATE, decisión de Pablo: «círculo de tierra alrededor, capa fina; así hay una debilidad en los ataques del suelo o explosiones»): la barrera de tierra
		# que nace en la casilla de la jugadora no puede levantar su bloque («estás encima») y no se veía nada, aunque su SolidezV2 sí la protegía. Ahora se ve como un ANILLO fino de
		# tierra a su alrededor mientras dura la protección, y cuenta como una manifestación (entra en el tope de barreras, C4). Solo para los PROYECTILES (lo único que consulta la
		# solidez: flechas, chorros); los golpes desde el suelo, el cuerpo a cuerpo y las explosiones la atraviesan.
		if n == 0 and s != null and (ctx["data"] as RuneData).pisable and String(ctx["estado"]) == "solido":
			_anillo_tierra(s, ctx)
			n = 1
	return n

func _plantar_muro(ctx: Dictionary) -> void:
	if not MURO_VIAJA_SE_PLANTA or h.retorna or lanz == null or String(ctx["estado"]) != "solido" or float(ctx["t_ev"]) < float(ctx["fin"]) - 0.001:
		return
	var cola: float = maxf(h.persiste + h.permanencia, VIDA_MIN_SOLIDEZ_V2)      # la misma cuenta que `_solidez_sigue`
	var ocupa: Array = ctx["ocupa"]
	for b in lanz._bloques:
		if bool(b.get("v2", false)) and String(b.get("elemento", "")) == String(ctx["elemento"]) and ocupa.has(b["celda"]):
			b["resta"] = maxf(float(b["resta"]), cola)

const ANILLO_RADIO_K: float = 0.46          ## radio del anillo, en casillas (rodea a la jugadora dentro de su casilla)

const ANILLO_ALTO_U: float = 0.75            ## alto de la capa de tierra

const ANILLO_GROSOR_U: float = 0.07          ## grosor: capa FINA

const ANILLO_SUBE_S: float = 0.15            ## lo que tarda en brotar del suelo

const ANILLO_BAJA_S: float = 0.25            ## y en hundirse al acabar

## 22/11 (A4): el anillo de tierra fino de la barrera de tierra en la casilla de la jugadora. Cuelga de la SolidezV2 (se va con ella), brota del suelo y se hunde al final.
func _anillo_tierra(s: Lanzador3D.SolidezV2, ctx: Dictionary) -> void:
	var celdas: Array = ctx["celdas"]
	if celdas.is_empty() or not s.is_inside_tree():
		return
	var c: Vector2i = celdas[0]
	var cas: float = Terreno3D.casilla
	var r: float = cas * ANILLO_RADIO_K
	var malla := CylinderMesh.new()
	malla.top_radius = r
	malla.bottom_radius = r + ANILLO_GROSOR_U
	malla.height = ANILLO_ALTO_U
	malla.cap_top = false
	malla.cap_bottom = false
	malla.radial_segments = 24
	malla.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = (ctx["data"] as RuneData).color.darkened(0.15)
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "Malla"
	mi.mesh = malla
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# El pivote va a ras de suelo y la malla encima: al escalar en Y, el anillo BROTA del suelo (y se hunde en él), no crece desde el medio.
	var pivote := Node3D.new()
	pivote.name = "AnilloTierra"
	s.add_child(pivote)
	var y: float = Terreno3D.y_pies(c) if Terreno3D.en_mapa(c) else 0.0
	pivote.global_position = Vector3((float(c.x) + 0.5) * cas, y, (float(c.y) + 0.5) * cas)
	mi.position = Vector3(0.0, ANILLO_ALTO_U * 0.5, 0.0)
	pivote.add_child(mi)
	pivote.scale = Vector3(1.0, 0.05, 1.0)
	var tw: Tween = pivote.create_tween()
	tw.tween_property(pivote, "scale:y", 1.0, ANILLO_SUBE_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var espera: float = maxf(s.vida - ANILLO_SUBE_S - ANILLO_BAJA_S, 0.0)
	tw.tween_interval(espera)
	tw.tween_property(pivote, "scale:y", 0.05, ANILLO_BAJA_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

## SÓLIDO: un cuerpo con colisión por casilla × niveles. Pisable (`pisable`): el bloque de tierra de siempre, que sube `Terreno3D.alturas`
## y hace de presa del agua; si no, una casilla bloqueada. Dura `persiste` s (el hielo, por tanto, se «derrite» al acabar: el bloque se hunde). Si el
## elemento deja estado de suelo (`deja`: el hielo hiela el agua que cubre), se marca ANTES de construir (H4: con un bloque encima no se marca).
func _materia_solido(ctx: Dictionary) -> int:
	var rune: RuneData = ctx["data"]
	var persiste: float = _vida(ctx, Lanzador3D.DURACION_TIERRA)
	var puestos: int = 0
	for c in ctx["celdas"]:
		var cc: Vector2i = c
		if rune.deja != "":
			_marcar(String(ctx["elemento"]), cc)
		if rune.pisable:
			var opc: Dictionary = {"resta": persiste, "color": rune.color.darkened(0.15), "v2": true, "apilar": int(ctx["niveles"]), "elemento": String(ctx["elemento"])}
			opc["sfx_persistencia"] = true
			opc["sfx_linaje"] = linaje
			opc["sobre_cornisa"] = Lanzador3D.POSICION_SOBRE_CORNISA and h.glifos.has("posicion")      # 27/12/2026 (MS-1044): con Posición el bloque se puede levantar encima de una cornisa
			opc.merge(perfil_solido(cc, ctx))
			# 19/12/2026 (lámina 0 de tierra_identidad): la tierra no cuaja en el agua, SE HUNDE a la vista (una vez por casilla y hechizo: el muro que viaja pasa por muchas).
			# 19/12/2026 (lámina 2): sobre la SIMA el muro de tierra cae y la RELLENA: una losa pisable a la cota del borde, que dura lo que una losa del tramo.
			if String(ctx["elemento"]) == "tierra" and Lanzador3D.en_mapa(cc) and Terreno3D.es_vacio(cc) and not Terreno3D.plataformas_tierra.has(cc) and not lanz.losa_en_camino(cc):
				var cota: float = _cota_borde if _cota_borde != INF else ((lanz.jugador as Node3D).global_position.y if lanz.jugador != null else Terreno3D.alto_suelo)
				var una: Array[Vector2i] = [cc]
				lanz.levantar_plataforma_tierra(una, maxf(GlifoSuelo.vida_de(GlifoSuelo.Caso.PLATAFORMA_TIERRA, h), GlifoSuelo.RELLENO_SIMA_MIN_S), cota, GlifoSuelo.TRAMO_EMERGE_S)
				GlifoSuelo.efecto_asentar(lanz, cc, cota)
				if lanz.mundo is Node3D:
					VfxPuzle3D.polvo(lanz.mundo as Node3D, Terreno3D.centro_de(cc, cota) + Vector3(0.0, 0.1, 0.0), 0.8)
				PlayLog.event("muro_tierra_rellena_sima", {"celda": [cc.x, cc.y]})
				puestos += 1
				continue
			if String(ctx["elemento"]) == "tierra" and Lanzador3D.en_mapa(cc) and Lanzador3D.es_agua(cc) and not lanz.pozas_tapables.has(cc) and not Terreno3D.plataformas_tierra.has(cc):
				if not _hundidas.has(cc):
					_hundidas[cc] = true
					TierraHundida.hundir(lanz, cc, Terreno3D.casilla * 0.8, "losa")
				continue
			for _k in range(int(ctx["niveles"])):
				if lanz.construir_tierra(cc, true, opc):
					puestos += 1
		elif Lanzador3D.en_mapa(cc) and not Lanzador3D.es_agua(cc) and not Lanzador3D.bloqueada(cc):
			Lanzador3D.bloquear_celda(cc)
			_liberar_luego(cc, persiste)      # la casilla se libera aunque este nodo ya no exista
			puestos += int(ctx["niveles"])
	if puestos > 0 and not rune.pisable:
		SonidoPersistencia3D.temporal(lanz.mundo, String(ctx["elemento"]), ctx["origen"], persiste, linaje)
	return puestos

## 29/10 (Pablo, laboratorio de geometrías: «con el sólido crea formas que se parezcan a la geometría»): el DIBUJO de cada bloque sigue el perfil del elipsoide.
## Las casillas del centro, enteras; las del borde, más estrechas (hasta PERFIL_BORDE_XZ) y desplazadas hacia dentro, y un poco más bajas (PERFIL_BORDE_Y), así un
## muro ancho sale curvo y una losa larga, redondeada. La colisión y la altura que se pisa no cambian (la casilla sigue entera). Un volumen de una casilla no cambia.
const PERFIL_BORDE_XZ: float = 0.7

const PERFIL_BORDE_Y: float = 0.85

## {"escala": Vector3, "desplaza": Vector3} del bloque de la casilla `c` dentro del volumen de `ctx` (centro `origen`, dirección `dir`, semiejes `g` en casillas).
static func perfil_solido(c: Vector2i, ctx: Dictionary) -> Dictionary:
	var cas: float = Terreno3D.casilla
	var o: Vector3 = ctx["origen"]
	var d3: Vector3 = ctx["dir"]
	var d := Vector2(d3.x, d3.z)
	d = d.normalized() if d.length() > 0.001 else Vector2.RIGHT
	var g: Dictionary = ctx["g"]
	var sx: float = maxf(float(g["x"]), 0.5)
	var sz: float = maxf(float(g["z"]), 0.5)
	var rel: Vector2 = (Vector2((float(c.x) + 0.5) * cas, (float(c.y) + 0.5) * cas) - Vector2(o.x, o.z)) / cas
	# 31/10 (REV 01, Pablo: «la tierra, geometrías coherentes con los ejes X y Z»): el centro del elipsoide está `GeometriaV2.adelanto(g)` casillas por delante de `origen` (como en `celdas`);
	# antes se medía desde `origen` y una losa larga en Z salía con el fondo recortado como si fuera borde y la parte de atrás entera.
	# (Lo que aplica un proyectil al pararse ya va CENTRADO en el punto, `_celdas_en`: ahí no hay adelanto.)
	var lz: float = rel.dot(d) - (0.0 if bool(ctx.get("impacto", false)) else Lanzador3D.GeometriaV2.adelanto(g))
	var lx: float = rel.dot(d.orthogonal())
	# 27/12/2026 (MS-1021): un muro de ancho PAR en un punto tiene su centro ENTRE sus dos casillas centrales, no en el punto apuntado: sin esto un bloque salía entero y el otro recortado
	if Lanzador3D.GeometriaV2.es_muro_en_punto(g) and Lanzador3D.GeometriaV2.ancho_muro_casillas(float(g["x"])) % 2 == 0:
		var c0: Vector2i = Terreno3D.celda_de(o)
		var fwd: Vector2i = Vector2i(int(signf(d.x)), 0) if absf(d.x) >= absf(d.y) else Vector2i(0, int(signf(d.y)))
		var lat := Vector2i(-fwd.y, fwd.x)
		var medio: Vector2 = Vector2(c0) + Vector2(0.5, 0.5) + Vector2(lat) * (0.5 * Lanzador3D.GeometriaV2.lado_par_muro(Vector2(o.x, o.z) / cas, c0, lat))
		var rel_m: Vector2 = Vector2(float(c.x) + 0.5, float(c.y) + 0.5) - medio
		rel = rel_m
		lz = rel_m.dot(d)
		lx = rel_m.dot(d.orthogonal())
	var r2: float = (lx * lx) / (sx * sx) + (lz * lz) / (sz * sz)
	if r2 <= 0.0001 or (sx <= 0.5 and sz <= 0.5):
		return {}
	var k: float = sqrt(clampf(1.0 - r2, 0.0, 1.0))            # 1 en el centro, 0 en el borde del elipsoide
	var exz: float = lerpf(PERFIL_BORDE_XZ, 1.0, k)
	var ey: float = lerpf(PERFIL_BORDE_Y, 1.0, k)
	var hacia_centro: Vector2 = -rel.normalized() * cas * (1.0 - exz) * 0.5 * 0.94
	return {"escala": Vector3(exz, ey, exz), "desplaza": Vector3(hacia_centro.x, -Terreno3D.ALTO_NIVEL * (1.0 - ey) * 0.5, hacia_centro.y)}

## 23/12/2026 (Pablo: «No habría que tener miedo a que una solución a un puzzle no sea "usar el mecanismo del agua" que se ha preparado y directamente llenamos una piscina. Romper el juego
## también es divertido»; «Intentemos que el agua deje presencia en pozos de agua»). Todo hechizo de agua que cae en un pozo (`Terreno3D.es_hueco_cauce`: cuenca o cauce hondo) deja en él agua que
## se queda, según lo que ha costado: `POZO_U3_POR_TINTA` u³ por punto de tinta, y nunca menos que el agua de su volumen. Fuera de los pozos no cambia nada.
static var POZO_U3_POR_TINTA: float = 0.5

func _agua_por_tinta() -> float:
	return h.coste_tinta * POZO_U3_POR_TINTA / float(copias_de_proyectil(h))

static func echar_en_pozo(celdas: Array, volumen: float) -> void:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null or celdas.is_empty():
		return
	# El pozo entero (las casillas hundidas que se tocan por un lado) retiene el agua, no solo donde cae.
	var visto: Dictionary = {}
	var cola: Array = celdas.duplicate()
	while not cola.is_empty() and visto.size() < 400:
		var c: Vector2i = cola.pop_back()
		if visto.has(c) or not Terreno3D.en_mapa(c) or not Terreno3D.es_hueco_cauce(c):
			continue
		visto[c] = true
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			cola.append(c + d)
	sim.retener_pozo(visto.keys())
	for c in celdas:
		sim.anadir(Lanzador3D.centro_de(c as Vector2i, Terreno3D.alto_agua), volumen / float(celdas.size()), Terreno3D.casilla * 0.5)

## LÍQUIDO: agua en la simulación proporcional al volumen del elipsoide (`Sigils.volumen_agua_v2`, casillas³ × casilla³ = u³), repartido a partes iguales entre las casillas libres. Cada
## casilla echa su parte en T_LLENADO_V2 s y se apaga sola (fuente_en + limitar_fuente). Si la casilla ya tenía un manantial (un río, un surtidor) NO se
## pisa: ahí el agua se añade de golpe (anadir). El agua no se apila: los niveles no cuentan (el volumen ya los lleva), y H4 sigue: nada sobre tierra.
func _materia_liquido(ctx: Dictionary) -> int:
	var sim: AguaSim3D = Terreno3D.agua_sim
	if sim == null:
		return 0
	var libres: Array = []
	for c in ctx["celdas"]:
		if not Lanzador3D.bloqueada(c as Vector2i) and Terreno3D.altura_magia(c as Vector2i) < 1:
			libres.append(c)
	if libres.is_empty():
		return 0
	var volumen: float = Sigils.volumen_agua_v2(ctx["g"])
	if h.toque:
		volumen = Sigils.VOLUMEN_AGUA_BASE_V2      # 7/12/2026 (Pablo, D02): el toque de agua echa la cantidad base de siempre (la de la esfera sin glifos), aunque su volumen dibujado cubra la casilla
		if not h.glifos.is_empty():
			volumen *= h.potencia                 # 27/12/2026 (MS-1020): el toque con apoyo de Carga echa más agua (`potencia` vale 1 sin Carga). Sin glifos no se toca, tampoco con la sobrecarga
	if lanz != null and h.solidez > 0.0 and h.glifos_linea() > 0 and not h.viaja:
		volumen = minf(volumen, lanz.limite_agua_muro)
	var total: float = volumen * pow(Terreno3D.casilla, 3.0) * float(ctx.get("fraccion", 1.0)) * FACTOR_AGUA_HECHIZO   # R3: copias y tandas reparten el volumen
	var n_ocupa: int = libres.size()
	if MURO_AGUA_HACIA_DELANTE and lanz != null and h.solidez > 0.0 and h.glifos_linea() > 0 and not h.viaja:
		libres = _casillas_agua_delante(libres, ctx["dir"] as Vector3)      # 21/11: el muro moja hacia delante, no a los dos lados
	var parte: float = total / float(libres.size())
	var pozos: Array = libres.filter(func(c: Variant) -> bool: return Terreno3D.es_hueco_cauce(c as Vector2i))
	if not pozos.is_empty():
		var toca: float = float(pozos.size()) / float(libres.size())
		var al_pozo: float = maxf(total, _agua_por_tinta() * float(ctx.get("fraccion", 1.0))) * toca
		_despues(tiempo_caida(ctx["g"]), func() -> void: echar_en_pozo(pozos, al_pozo))
		libres = libres.filter(func(c: Variant) -> bool: return not pozos.has(c))
		if libres.is_empty():
			return n_ocupa
	# El agua entra en la simulación cuando la masa del VFX por estado ha caído (t_caida); la solidez, si hay, protege desde el principio.
	var echar: Callable = func() -> void:
		for c in libres:
			var cc: Vector2i = c
			if sim.caudal_en(cc) > 0.0 or sim.volumen_restante(cc) != INF:
				sim.anadir(Lanzador3D.centro_de(cc, Terreno3D.alto_agua), parte, Terreno3D.casilla * 0.5)
			else:
				sim.fuente_en(cc, parte / T_LLENADO_V2)
				sim.limitar_fuente(cc, parte)
				sim.marcar_hechizo(cc)             # solo donde NO había manantial: es agua de hechizo en suelo llano, la que se absorbe si queda en película
	_despues(tiempo_caida(ctx["g"]), echar)
	_registrar_charco(libres, tiempo_caida(ctx["g"]))
	return n_ocupa

## 21/11 (Pablo: «el muro de agua moja hacia delante»): el agua de un MURO (barrera + ᛁ) no cae en las casillas del propio muro, repartida a los dos lados: cae en la franja de delante, coherente con la
## lámina que rompe hacia delante. Cada casilla del muro se desplaza `MURO_AGUA_ADELANTO_CAS` casillas en la dirección del lanzamiento (sin repetir, solo casillas libres y en mapa; si delante no hay sitio,
## se queda la casilla original). Nunca hay MÁS casillas que las del muro (el tope de legibilidad: el mismo volumen de agua, ni más casillas mojadas ni más extensas) y el volumen total no cambia.
const MURO_AGUA_HACIA_DELANTE: bool = true

const MURO_AGUA_ADELANTO_CAS: int = 1       ## casillas que se desplaza hacia delante la casilla donde cae el agua del muro

func _casillas_agua_delante(libres: Array, dir: Vector3) -> Array:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.001:
		return libres
	d = d.normalized()
	var cas: float = Terreno3D.casilla
	var res: Array = []
	for c in libres:
		var p: Vector3 = Terreno3D.centro_de(c as Vector2i) + d * cas * float(MURO_AGUA_ADELANTO_CAS)
		var q: Vector2i = Terreno3D.celda_de(p)
		if not Lanzador3D.en_mapa(q) or Lanzador3D.bloqueada(q) or Terreno3D.altura_magia(q) >= 1:
			q = c as Vector2i
		if not res.has(q):
			res.append(q)
	return res

## B5: el charco que deja un hechizo de agua, como zona de cruce (fuego por agua = vapor, rayo por agua = descarga). Una ZonaV2 sin pulso (no es zona de `_zonas_v2`: las pruebas y el limo cuentan esas)
## guardada en `Lanzador3D.zonas_cruce`; dura lo que tarda el agua en caer más `ZONA_AGUA_S`. El agua real sigue siendo la simulación; esto es solo para que otro hechizo sepa que hay agua DE HECHIZO aquí.
func _registrar_charco(celdas: Array, t_caida: float) -> void:
	var z := Lanzador3D.ZonaV2.new()
	z.lanz = lanz
	z.elemento = "agua"
	z.vida = t_caida + ZONA_AGUA_S
	for c in celdas:
		z.celdas[c] = true
	var l: Lanzador3D = lanz
	l.mundo.add_child(z)
	l.zonas_cruce.append(z)
	SonidoPersistencia3D.registrar_despues(z, z.elemento, linaje, t_caida)
	z.tree_exited.connect(HechizoVivo._olvidar.bind(weakref(l), z))

## ENERGÍA: una descarga instantánea sobre el volumen que además RECORRE el agua y los conductores conectados a él (la búsqueda de EmisorRayo3D).
## Golpea una vez a todo lo que esté en esas casillas (enemigos y reactivos: un tótem de rayo se activa).
func _materia_energia(ctx: Dictionary) -> int:
	var area: Dictionary = {}
	return _descarga(ctx, area)

## DESCARGA: las casillas del volumen + el agua y los conductores conectados a ellas (la búsqueda de EmisorRayo3D, por las 4 vecinas). Un
## golpe a cada enemigo y reactivo que esté dentro. Instantánea: lo único que queda es el aviso al VFX (`hechizo_v2`) y el estado de suelo si lo hay.
func _descarga(ctx: Dictionary, area: Dictionary) -> int:
	var rune: RuneData = ctx["data"]
	var conduce := func(c: Vector2i) -> bool: return Lanzador3D.en_mapa(c) and Terreno3D.conduce(c)
	for c in ctx["celdas"]:
		area[c] = true
	var vistas: Dictionary = {}
	# C2 (3/11): la descarga de un rayo deja `electrificada` (2 s, `EstadosSuelo3D.DURA`) en el agua y los conductores que recorre. En seco solo se anota (no escribe estados). No cambia el daño ni la búsqueda.
	var electrifica: bool = not seco and String(ctx["elemento"]) == "rayo"
	var nodos: int = 0                                    # R3: casillas añadidas por conexión, fuera del volumen (ver MAX_NODOS_DESCARGA)
	for c in ctx["celdas"]:
		if vistas.has(c):
			continue
		for w in EmisorRayo3D.agua_conectada(c as Vector2i, conduce):
			if not area.has(w):
				if nodos >= MAX_NODOS_DESCARGA:
					break
				nodos += 1
			area[w] = true
			vistas[w] = true
			if electrifica:
				Terreno3D.estados.mantener(w as Vector2i, EstadosSuelo3D.ELECTRIFICADA)
	var d: Vector3 = ctx["dir"]
	var tocados: Dictionary = ctx["tocados"]
	for grupo in ["reactivo3d", "combate3d"]:
		for obj in nodos_en(lanz, grupo, area):
			if tocados.has(obj.get_instance_id()) or ctx.get("omitidos_haz", {}).has(obj.get_instance_id()):
				continue
			tocados[obj.get_instance_id()] = true
			_golpear(obj, d, (obj as Node3D).global_position, ctx["origen"], ctx.get("contactos_haz", {}).get(obj.get_instance_id(), Vector3.INF))
	if not seco and String(ctx["elemento"]) == "rayo" and not (linaje != null and linaje.ajeno):
		# B7: si pisas el agua o el conductor que recorre tu propia descarga, te llega (una vez: la descarga es instantánea)
		golpe_propio(lanz, area, "rayo", float(Time.get_ticks_msec() - _t_creado_ms) / 1000.0)
	if rune.deja != "":
		for c in ctx["celdas"]:
			_marcar(String(ctx["elemento"]), c as Vector2i)
	return (ctx["celdas"] as Array).size()

## 6. SOLIDEZ por encima de cualquier estado: las casillas de la tanda bloquean proyectiles y aguantan golpes (también el agua o el gas).
func _solidez(ctx: Dictionary, solidez: float, refleja: bool) -> Lanzador3D.SolidezV2:
	var s := Lanzador3D.SolidezV2.new()
	s.celdas = {}
	for c in ctx["celdas"]:
		s.celdas[c] = true
	s.niveles = int(ctx["niveles"])
	s.vida = maxf(_vida(ctx, 0.0), VIDA_MIN_SOLIDEZ_V2)
	if h.muro_geo:
		s.set_meta("muro_geo", true)
	s.aguante = h.resistencia
	s.refleja = refleja
	s.elemento = String(ctx["elemento"])
	if s.elemento == "viento" and maxf(h.semieje_x, h.semieje_z) >= 2.0 * minf(h.semieje_x, h.semieje_z) - 0.0001:
		var direccion: Vector3 = ctx.get("dir", Vector3.ZERO)
		if h.semieje_z > h.semieje_x:
			direccion = Vector3(-direccion.z, 0.0, direccion.x)
		s.normal_flecha = Vector3(direccion.x, 0.0, direccion.z).normalized()
	s.linaje = linaje                                       # de quién es: los proyectiles de este mismo lanzamiento no chocan con ella (ver `_avanzar`)
	var l: Lanzador3D = lanz                               # (ver _abrir_zona: el callback sobrevive a este nodo)
	# C2: «barrera + pulso» (`Hechizo.late`): la barrera nace entera y late (se retrae y vuelve) al ritmo del pulso de la zona; sin `intervalo` propio, `INTERVALO_LATIDO`.
	s.late = h.late
	s.periodo_late = h.intervalo if h.intervalo > 0.0 else INTERVALO_LATIDO
	l.mundo.add_child(s)
	l._solideces_v2.append(s)
	SonidoPersistencia3D.registrar(s, s.elemento, linaje)
	s.tree_exited.connect(HechizoVivo._olvidar.bind(weakref(l), s))
	return s

## 3/11/2026 · R1 (decisión de Pablo: «la solidez debe acompañar al volumen mientras se mueve»): el volumen sólido que viaja lleva UNA SolidezV2 por copia que ocupa, en cada paso de su ruta, justo las casillas donde está
## (`ctx["ocupa"]`): las casillas que deja se liberan y las nuevas bloquean. Vive hasta su último paso (`ctx["fin"]`) más la `permanencia` (o `COLA_SOLIDEZ_S`). Si la rompen a golpes (`aguante`) no se rehace.
## «Si es razonable se empuja»: lo que ya había en una casilla que el muro ocupa por primera vez (enemigos, que tienen `push`) sale arrastrado en la dirección del paso, con `EMPUJE_MURO_K` de la fuerza del viento.
func _solidez_sigue(ctx: Dictionary, solidez: float, refleja: bool) -> void:
	var copia: int = int(ctx.get("copia", 0))
	var ocupa: Array = ctx["ocupa"]
	# Tras su último paso: si vuelve (ᛃ) se deshace en cuanto llega (COLA_SOLIDEZ_S); si no, SE PLANTA donde llega como la barrera de ᛜ + ᛇ de siempre (§0.3): persiste + permanencia, mínimo VIDA_MIN_SOLIDEZ_V2
	var cola: float = COLA_SOLIDEZ_S if h.retorna else maxf(h.persiste + h.permanencia, VIDA_MIN_SOLIDEZ_V2)
	var vida: float = maxf(float(ctx["fin"]) - float(ctx["t_ev"]), 0.0) + cola
	var reg: Dictionary = _solideces_sigue.get(copia, {})
	var s: Lanzador3D.SolidezV2 = reg.get("nodo") as Lanzador3D.SolidezV2 if reg.has("nodo") and is_instance_valid(reg.get("nodo")) else null
	var antes: Dictionary = {}
	if s == null:
		if reg.has("nodo"):
			return                                          # la rompieron a golpes a mitad de camino: no se rehace
		s = _solidez({"data": ctx["data"], "elemento": ctx["elemento"], "niveles": ctx["niveles"],
			"celdas": ocupa, "vida": vida, "dir": ctx["dir"]}, solidez, refleja)
		_solideces_sigue[copia] = {"nodo": s}
	else:
		antes = s.celdas
	var nuevas: Dictionary = {}
	s.celdas = {}
	for c in ocupa:
		s.celdas[c] = true
		if not antes.has(c):
			nuevas[c] = true
	s.vida = vida
	var mueve: Vector3 = ctx.get("mueve", Vector3.ZERO)
	if mueve.length() > 0.01 and not nuevas.is_empty():
		for obj in nodos_en(lanz, "combate3d", nuevas):
			if obj.has_method("push"):
				obj.set("_empuje_ligero", Combate3D.golpe_ligero(h))      # 27/12 R2/R5
				if h.muro_geo and obj is Node3D:
					preload("res://presentacion/vfx/impactos_demo_b.gd").emitir(lanz.mundo, elemento, (obj as Node3D).global_position + Vector3.UP * 0.65, mueve, preload("res://presentacion/vfx/impactos_demo_b.gd").Tipo.MOVIL)
				obj.call("push", mueve.normalized(), Lanzador3D.FUERZA_EMPUJE * EMPUJE_MURO_K)
				obj.set("_empuje_ligero", false)


## =====================================================================================================
##  HC4: golpe con eventos, proyectil y catálogo de acciones
## =====================================================================================================

## 28/10 · A2: lo que haría la MATERIA del hechizo en una tanda de casillas, en seco: la energía descarga (agua y conductores incluidos); la zona de plasma golpea a quien esté dentro en su primer pulso;
## la de gas, solo a los reactivos (el empuje a los enemigos no es un golpe); y todo lo que deja un estado de suelo (`deja`) lo marca, salvo el líquido (que no marca casillas: echa agua a la simulación).
## No levanta tierra, no echa agua a la simulación, no crea zonas ni solideces.
func _materia_seca(ctx: Dictionary) -> int:
	var rune: RuneData = ctx["data"]
	match String(ctx["estado"]):
		"energia":
			return _descarga(ctx, {})                       # ya marca `deja` y golpea
		"plasma":
			_contacto(ctx)
		"gas":
			_contacto(ctx, ["reactivo3d", GRUPO_TOCABLE])
		"liquido":
			return (ctx["celdas"] as Array).size()         # el agua no marca casillas: va a la simulación del agua (`_materia_liquido`), que aquí no se corre
	if rune != null and rune.deja != "":
		for c in ctx["celdas"]:
			_marcar(String(ctx["elemento"]), c as Vector2i)
	return (ctx["celdas"] as Array).size()

const VaporRio = preload("res://mundo/vapor_material_3d.gd")

func _flecha_sobre_rio() -> bool:
	return elemento == "fuego" and h.glifos.has("flecha") and lanz.get_meta("flechas_sobre_rio",false)

## ESPEC §0.3 (regla de impacto, 19/10): al PARARSE (alcance, choque, suelo, golpe más allá de `perfora`, frenado) el proyectil aplica su MATERIA una vez en el sitio: el agua va a
## AguaSim y forma el charco, el fuego prende lo que arda y deja el suelo quemado, el hielo hiela, la tierra levanta su bloque, el rayo descarga… Es el EFECTO DEL IMPACTO, no
## permanencia: lo que dura lo decide la materia. Dura `persiste` + `permanencia` (como lo que nace quieto: el bloque de tierra vive su `persiste`; el fuego, su zona). La
## `permanencia` además deja el cuerpo del proyectil colgado ese tiempo (`quedandose`, en `_terminar`). Antes de parar ya fue golpeando reactivos y enemigos (`_golpes_del_paso`):
## a quien ya recibió el golpe NO se le repite (`tocados` parte de `golpeados`). Sin lanzador o sin mundo (pruebas del VFX) se salta, en vez de fallar.
## 28/10 (Pablo): la flecha de TIERRA solo golpea (pedrada + retroceso, en vuelo): sin ᛉ ni ᛜ no levanta bloque al pararse (ESPEC §0.3). Con `permanencia` o `solidez` > 0 sí.
func _aplicar_materia_en_el_sitio(pos: Vector3, dir: Vector3) -> void:
	if lanz == null or lanz.mundo == null or not lanz.is_inside_tree() or not MATERIA_V2.has(estado):
		return
	var props: Dictionary = g["props"]
	if elemento == "tierra" and h.permanencia <= 0.0 and float(props.get("solidez", 0.0)) <= 0.0:
		return
	var celdas: Array = _celdas_en(pos, dir)
	if _flecha_sobre_rio():
		# Si se agota el alcance en el aire, no depositar plasma en el cauce inferior.
		celdas = celdas.filter(func(c: Vector2i) -> bool: return Terreno3D.letra_de(c) != "~")
	if celdas.is_empty():
		return
	if estado == "liquido" and Lanzador3D.bloqueada(Terreno3D.celda_de(pos)):
		# 23/12: contra la pared de un pozo, el agua escurre al pozo.
		var antes: Vector2i = Terreno3D.celda_de(pos - dir.normalized() * Terreno3D.casilla)
		if Terreno3D.en_mapa(antes) and Terreno3D.es_hueco_cauce(antes) and not celdas.has(antes):
			celdas = [antes]
	var niveles: int = Lanzador3D.GeometriaV2.niveles(g)
	var vida: float = h.persiste + h.permanencia if (h.persiste + h.permanencia) > 0.0 else -1.0       # -1 = cada materia usa la suya de siempre
	var ctx: Dictionary = {"data": data, "elemento": elemento, "g": g, "celdas": celdas, "niveles": niveles, "vida": vida,
		"origen": pos, "dir": dir, "estado": estado, "fraccion": 1.0, "tocados": golpeados.duplicate(), "golpes": [], "impacto": true}
	_vivir(ctx, float(props.get("solidez", 0.0)), false)

## Las casillas que ocupa el volumen del hechizo CENTRADO en `pos` (el mismo elipsoide que `GeometriaV2.celdas`, sin adelantarlo: el proyectil ya está donde tiene que estar).
func _celdas_en(pos: Vector3, dir: Vector3) -> Array:
	var cas: float = Terreno3D.casilla
	var d := Vector2(dir.x, dir.z)
	d = d.normalized() if d.length() > 0.001 else Vector2.RIGHT
	var perp: Vector2 = d.orthogonal()
	var sx: float = float(g["x"])
	var sz: float = float(g["z"])
	var o := Vector2(pos.x, pos.z)
	var c0: Vector2i = Terreno3D.celda_de(pos)
	var n: int = int(ceilf(maxf(sx, sz * 2.0))) + 1
	var salida: Array = []
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			var c := Vector2i(c0.x + dx, c0.y + dz)
			if not Terreno3D.en_mapa(c):
				continue
			var rel: Vector2 = (Vector2((float(c.x) + 0.5) * cas, (float(c.y) + 0.5) * cas) - o) / cas
			var lz: float = rel.dot(d)
			var lx: float = rel.dot(perp)
			if (lz * lz) / (sz * sz) + (lx * lx) / (sx * sx) <= 1.0 or c == c0:
				salida.append(c)
	return salida
