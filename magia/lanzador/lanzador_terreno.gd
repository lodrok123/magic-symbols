# Lanzador3D, capa 3 de 10: terreno: reenvíos estáticos de celda, altura, hielo, presos, agua y huellas.
extends "res://magia/lanzador/lanzador_clases.gd"

## Una casilla pasó a ser agua (o dejó de serlo) según la simulación. Para quien dependa de «es agua» y no pregunte cada vez.
signal agua_cambio(c: Vector2i, es_agua: bool)

static func configurar(p_mundo: Node3D) -> void:
	Terreno3D.configurar(p_mundo)
	Terreno3D.al_solidificar = soltar_presos
	ReaccionesAgua3D.efecto = _efecto_mundo
	ReaccionesSuelo3D.clasificar = _clase_de_casilla
	ReaccionesSuelo3D.prever_hierba = _prever_hierba
	ReaccionesSuelo3D.reiniciar()
	mundo_s = p_mundo                    # espejo M1
	agua_sim = null                      # espejo M1

## De qué clase es una casilla para el ESTADO del suelo (ReaccionesSuelo3D): las mismas tres ramas que `PruebaTest2._al_impactar` (agua, hierba,
## suelo no bloqueado), preguntándoselas a la maqueta para que las dos cosas decidan igual. «» = no recibe nada (bloqueada, o la maqueta está
## precalentando shaders: entonces `_al_impactar` tampoco marca el suelo). Sin esos métodos (una maqueta de mentira en una prueba) tampoco recibe nada.
static func _clase_de_casilla(c: Vector2i) -> String:
	var m: Node3D = mundo_s
	if m == null or not is_instance_valid(m) or not m.has_method("_es_agua") or not m.has_method("_es_hierba"):
		return ""
	if bool(m.get("_precalentando")):
		return ""
	if bool(m.call("_es_agua", m.call("_letra", c))):
		return "agua"
	if bool(m.call("_es_hierba", c)):
		return "hierba"
	var bl: Variant = m.get("_bloqueadas")
	if bl is Dictionary and (bl as Dictionary).has(c):
		return ""
	return "suelo"

## 28/10 · A2: lo que ese elemento le haría a la hierba de `c`, preguntándoselo a la maqueta (que es quien tiene el autómata). «» si no hay maqueta o no sabe.
static func _prever_hierba(elemento: String, c: Vector2i) -> String:
	var m: Node3D = mundo_s
	if m == null or not is_instance_valid(m) or not m.has_method("prever_hierba"):
		return ""
	return String(m.call("prever_hierba", elemento, c))

## --- Hechizos sobre el agua (Fase 11.4, 12/10) ---
## M3 (13/10): la lógica vive en ReaccionesAgua3D (mundo/), que recibe una AccionElemental. Aquí queda el reenvío y UN solo sitio
## con lo que no es del mundo (`_efecto_mundo`: vapor, avisar al render del hielo, atrapar, poner al día lo helado).
static func hechizo_sobre_agua(elemento: String, punto: Vector3) -> void:
	ReaccionesAgua3D.aplicar(AccionElemental.nueva(elemento, punto))    ## REENVÍO M3

## Lo que el mundo pide a la magia y a la presentación cuando el agua cambia. Lo recibe ReaccionesAgua3D.efecto (ver su cabecera).
static func _efecto_mundo(nombre: String, punto: Vector3, radio: float, segundos: float) -> void:
	match nombre:
		"vapor", "hielo_desde":
			# El dibujo no es del Juego: se avisa por la fachada y la maqueta (Pipeline) decide qué pintar (entrada 43 del diario).
			if Mundo3D.actual != null:
				Mundo3D.actual.avisar_impacto(punto, nombre, radio)
		"hielo_formado":
			atrapar(punto, radio, segundos)
		"hielo_cambios":
			procesar_cambios_hielo()

## Pone al día lo que depende del hielo de la simulación: `_helada` de la maqueta (la usan es_agua, y_pies, pisable, el rayo, el
## dibujo antiguo…) y lo que estaba preso. Se llama tras cada hechizo y cada fotograma (el hielo también se suelta solo al acabar
## su tiempo).
static func procesar_cambios_hielo() -> void:
	if Terreno3D.agua_sim == null or Terreno3D.mundo_s == null:
		return
	for cb in Terreno3D.agua_sim.cambios_hielo():
		_hielo_cambio(cb["c"] as Vector2i, bool(cb["helada"]))

static func _hielo_cambio(c: Vector2i, helada: bool) -> void:
	Terreno3D.poner_helada(c, helada)
	if helada:
		if Terreno3D.mundo_s.has_method("_liberar"):
			Terreno3D.mundo_s.call("_liberar", c)              # como hace la maqueta al helar: a pie se puede pisar
	else:
		if letra_de(c) == "~":
			bloquear_celda(c)                        # vuelve a ser agua: a pie no se pisa (se nada desde la orilla)
		# ajustes VFX: la placa de hielo se rompe. Se avisa por la fachada y VfxElemento3D (lo comparten la maqueta y el lab) dibuja VfxHielo.placa_rota.
		if Mundo3D.actual != null and is_instance_valid(Mundo3D.actual):
			Mundo3D.actual.avisar_impacto(Terreno3D.centro_de(c, Terreno3D.superficie_agua(c)), "hielo_roto", Terreno3D.casilla)
		# (El canal «helado» del suelo lo apaga la maqueta al oír casilla_cambio «hielo»: ya no se le llama por reflexión.)
		soltar_presos(c)

static func atrapar(punto: Vector3, radio: float, segundos: float) -> void:
	if Terreno3D.agua_sim == null:
		return
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	if arbol == null:
		return
	for f in arbol.get_nodes_in_group("flotador"):
		if is_instance_valid(f) and _dentro_del_hielo((f as Node3D).global_position, punto, radio):
			f.call("congelar")
	for g in arbol.get_nodes_in_group("combate3d"):
		if is_instance_valid(g) and g.get("inmune_hielo") != true and _dentro_del_hielo((g as Node3D).global_position, punto, radio):   # E3: el gólem de piedra no queda preso
			g.set("congelado", maxf(float(g.get("congelado")), segundos))
			g.set_meta("preso_hielo", true)
			if not _presos.has(g):
				_presos.append(g)
			if not g.has_meta("costra_hielo"):
				# La costra (Pipeline) se pone sobre el modelo del goblin; si no tiene `pj`, sobre el propio nodo.
				var modelo: Variant = g.get("pj")
				var raiz_m: Node = modelo as Node if modelo != null else g
				var costra := CostraHielo3D.new()
				raiz_m.add_child(costra)
				g.set_meta("costra_hielo", costra)

static func _dentro_del_hielo(p: Vector3, centro: Vector3, radio: float) -> bool:
	var d := Vector2(p.x - centro.x, p.z - centro.z)
	return d.length() <= radio + 0.5 * Terreno3D.casilla and Terreno3D.agua_sim.hielo_en(p) > -INF

## El hielo de la casilla se ha soltado: los goblins que estaban presos en ella quedan libres.
static func soltar_presos(c: Vector2i) -> void:
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	if arbol == null:
		return
	for g in arbol.get_nodes_in_group("combate3d"):
		if is_instance_valid(g) and g.has_meta("preso_hielo") and celda_de((g as Node3D).global_position) == c:
			_soltar_preso(g)

## Libera a un goblin preso: acaba su «congelado», quita la marca y la costra se deshace (derretir) en vez de desaparecer de golpe.
static func _soltar_preso(g: Node) -> void:
	g.set("congelado", 0.0)
	if g.has_meta("preso_hielo"):
		g.remove_meta("preso_hielo")
	if g.has_meta("costra_hielo"):
		var costra: Variant = g.get_meta("costra_hielo")
		if is_instance_valid(costra):
			(costra as CostraHielo3D).derretir()
		g.remove_meta("costra_hielo")
	_presos.erase(g)

## Cada fotograma: a los presos a los que les queda menos del 15 % de hielo se les abren las grietas (aviso); a los que ya no
## están sobre hielo, o cuyo «congelado» ha acabado por su cuenta, se les quita la costra.
static func vigilar_presos() -> void:
	if _presos.is_empty():
		return
	for g in _presos.duplicate():
		if not is_instance_valid(g):
			_presos.erase(g)
			continue
		var f: float = -1.0
		if Terreno3D.agua_sim != null:
			f = Terreno3D.agua_sim.fraccion_hielo_en((g as Node3D).global_position)
		if f < 0.0 or float(g.get("congelado")) <= 0.0:
			_soltar_preso(g)
			continue
		var costra: Variant = g.get_meta("costra_hielo") if g.has_meta("costra_hielo") else null
		if costra != null and is_instance_valid(costra):
			(costra as CostraHielo3D).aviso(f < AVISO_HIELO)

## Un chorro de agua es un MANANTIAL mientras dura (ver ReaccionesAgua3D.abrir_caudal).
static func abrir_caudal(c: Vector2i, caudal: float, dura: float) -> void:
	ReaccionesAgua3D.abrir_caudal(c, caudal, dura)    ## REENVÍO M3

static func bloqueada(c: Vector2i) -> bool:
	return Terreno3D.bloqueada(c)    ## REENVÍO M1

static func bloquear_celda(c: Vector2i) -> void:
	Terreno3D.bloquear_celda(c)    ## REENVÍO M1

static func bloquear_celda_completa(c: Vector2i) -> void:
	Terreno3D.bloquear_celda_completa(c)    ## REENVÍO M1

static func liberar_celda(c: Vector2i) -> void:
	Terreno3D.liberar_celda(c)    ## REENVÍO M1

static func activar_fuente_nodos(p_mundo: Node3D) -> int:
	return Terreno3D.activar_fuente_nodos(p_mundo)    ## REENVÍO M1

static func activar_fuente_casillas() -> void:
	Terreno3D.activar_fuente_casillas()    ## REENVÍO M1

static func sobre_hielo(p: Vector3) -> bool:
	return Terreno3D.sobre_hielo(p)    ## REENVÍO M1

static func cubre_hielo(c: Vector2i) -> bool:
	return Terreno3D.cubre_hielo(c)    ## REENVÍO M1

static func celda_de(p: Vector3) -> Vector2i:
	return Terreno3D.celda_de(p)    ## REENVÍO M1

static func centro_de(c: Vector2i, y: float = 0.0) -> Vector3:
	return Terreno3D.centro_de(c, y)    ## REENVÍO M1

static func en_mapa(c: Vector2i) -> bool:
	return Terreno3D.en_mapa(c)    ## REENVÍO M1

static func letra_de(c: Vector2i) -> String:
	return Terreno3D.letra_de(c)    ## REENVÍO M1

static func es_agua(c: Vector2i) -> bool:
	return Terreno3D.es_agua(c)    ## REENVÍO M1

static func es_cauce_seco(c: Vector2i) -> bool:
	return Terreno3D.es_cauce_seco(c)    ## REENVÍO M1

static func es_canal_ruinas(c: Vector2i) -> bool:
	return Terreno3D.es_canal_ruinas(c)    ## REENVÍO M1

static func lados_de_canal(c: Vector2i) -> Array:
	return Terreno3D.lados_de_canal(c)    ## REENVÍO M1

static func altura_en(c: Vector2i) -> int:
	return Terreno3D.altura_en(c)    ## REENVÍO M1

static func fijar_altura(c: Vector2i, niveles: int) -> void:
	Terreno3D.fijar_altura(c, niveles)    ## REENVÍO M1

static func y_pies(c: Vector2i) -> float:
	return Terreno3D.y_pies(c)    ## REENVÍO M1

static func celda_solida(c: Vector2i, nivel: int) -> bool:
	return Terreno3D.celda_solida(c, nivel)    ## REENVÍO M1

static func calcular_huellas(p_mundo: Node3D) -> int:
	return Terreno3D.calcular_huellas(p_mundo)    ## REENVÍO M1

static func es_parcial(c: Vector2i) -> bool:
	return Terreno3D.es_parcial(c)    ## REENVÍO M1

static func choca_huella(c: Vector2i, p: Vector3) -> bool:
	return Terreno3D.choca_huella(c, p)    ## REENVÍO M1

static func pisable(c: Vector2i, nivel: int, sube: bool, max_nivel: int, nada: bool, ignora_bloqueo: bool = false) -> bool:
	return Terreno3D.pisable(c, nivel, sube, max_nivel, nada, ignora_bloqueo)    ## REENVÍO M1

static func linea_libre(a: Vector3, b: Vector3) -> bool:
	return Terreno3D.linea_libre(a, b)    ## REENVÍO M1

## Como `Terreno3D.linea_libre`, pero el glifo Posición «lanza por encima» de un muro bajo: tolera hasta `MURO_BAJO_MAX_CAS` casillas bloqueadas seguidas a nivel del suelo. La vista de los enemigos NO cambia
## (sigue siendo `Terreno3D.linea_libre`): solo es la regla del punto señalado con posición. El resto de reglas son las de siempre: salir del mapa, una casilla más alta que quien mira o hielo la cortan.
static func linea_libre_posicion(a: Vector3, b: Vector3) -> bool:
	if Terreno3D.linea_libre(a, b):
		return true
	var d: Vector3 = b - a
	d.y = 0.0
	var largo: float = d.length()
	var paso: float = Terreno3D.casilla * 0.25
	var u: Vector3 = d / largo
	var previa: Vector2i = Terreno3D.celda_de(a)
	var nivel_vista: int = maxi(Terreno3D.altura_en(previa), Terreno3D.altura_en(Terreno3D.celda_de(b)))
	var racha: int = 0
	var rec: float = paso
	while rec < largo:
		var c: Vector2i = Terreno3D.celda_de(a + u * rec)
		if c != previa:
			if not Terreno3D.en_mapa(c) or Terreno3D.altura_en(c) > nivel_vista or Terreno3D.cubre_hielo(c):
				return false
			if Terreno3D.letra_de(c) != "~" and Terreno3D.bloqueada(c):
				racha += 1
				if racha > MURO_BAJO_MAX_CAS:
					return false
			else:
				racha = 0
			previa = c
		rec += paso
	return true

static func montar_agua_sim(sub: int = 3) -> AguaSim3D:    ## REENVÍO M1 (y refresca el espejo agua_sim)
	agua_sim = Terreno3D.montar_agua_sim(sub)
	return agua_sim

## Nombre de elemento (el de Vfx3D) de una runa.
static func elemento_de(rune: RuneData) -> String:
	return Objetos.elemento_de(rune)


## =====================================================================================================
##  Arranque
## =====================================================================================================

## Pone una BarreraFuego en cada casilla "B" del plano. Busca la llama (Vfx3D.fuego_fijo) y la luz que la maqueta
## puso ahí para poder apagarlas. Las llama Jugador3D.montar() una vez montado el mundo.
static func colocar_barreras(p_mundo: Node3D) -> int:
	var n: int = 0
	var fx: Node = p_mundo.get("_fx")
	var lado: int = int(p_mundo.get("_lado"))
	for y in range(lado):
		for x in range(lado):
			var c := Vector2i(x, y)
			if String(p_mundo.call("_letra", c)) != "B":
				continue
			var centro: Vector3 = centro_de(c, Terreno3D.alto_suelo)
			var b := BarreraFuego.new()
			b.mundo = p_mundo
			b.celda = c
			b.position = centro + Vector3(0.0, Terreno3D.ALTO_NIVEL, 0.0)
			var cs := CollisionShape3D.new()
			var caja := BoxShape3D.new()
			caja.size = Vector3(Terreno3D.casilla * 0.95, Terreno3D.ALTO_NIVEL * 2.0, Terreno3D.casilla * 0.95)
			cs.shape = caja
			b.add_child(cs)
			b.collision_layer = CAPA_REACTIVO
			b.collision_mask = 0
			if fx != null:
				for h in fx.get_children():
					if h is Node3D and not (h is Light3D) \
							and Vector2((h as Node3D).position.x - centro.x, (h as Node3D).position.z - centro.z).length() < 0.1 \
							and absf((h as Node3D).position.y - centro.y) < 0.05:
						b.llama = h
						break
			for l in p_mundo.find_children("*", "OmniLight3D", true, false):
				var lp: Vector3 = (l as Node3D).global_position
				if Vector2(lp.x - centro.x, lp.z - centro.z).length() < 0.1 and lp.y > centro.y + 0.3 and lp.y < centro.y + 1.3:
					b.luz = l
					break
			p_mundo.add_child(b)
			n += 1
	return n
