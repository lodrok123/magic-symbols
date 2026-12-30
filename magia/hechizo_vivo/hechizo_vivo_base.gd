@abstract
# HechizoVivo · servicios comunes: retrasos, consultas de casillas, golpe a un objeto, contacto por casillas y marcas de suelo.
extends "res://magia/hechizo_vivo/hechizo_vivo_datos.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func disparar_evento(nombre: String, pos: Vector3, dir: Vector3, extra: Dictionary = {}) -> void

## Cuántos proyectiles salen de un hechizo: sus `copias` si es un PROYECTIL lanzado (velocidad > 0, profundidad 0), y 1 en cualquier otro caso (un volumen se reparte en `eventos_de`; un hijo no se multiplica).
static func copias_de_proyectil(hechizo: Hechizo) -> int:
	if not hechizo.proyectil or hechizo.profundidad > 0:
		return 1
	return maxi(hechizo.copias, 1)

## 26/12 (Fase 6): libera la casilla `c` dentro de `segundos`, aunque este nodo ya no exista, pero SOLO si el nivel sigue siendo el mismo: el reloj es del árbol y sobrevivía al viaje, así que
## abría la casilla de las mismas coordenadas en el nivel siguiente (una pared o una puerta).
func _liberar_luego(c: Vector2i, segundos: float) -> void:
	var de: int = _id_mundo()
	get_tree().create_timer(maxf(segundos, 0.001), false).timeout.connect(HechizoVivo._liberar_si_es.bind(de, c))

static func _id_mundo() -> int:
	return Terreno3D.mundo_s.get_instance_id() if is_instance_valid(Terreno3D.mundo_s) else 0

static func _liberar_si_es(de: int, c: Vector2i) -> void:
	if _id_mundo() == de:
		Lanzador3D.liberar_celda(c)

## Ejecuta `f` dentro de `t` s (de juego: respeta la pausa y el time_scale). El nodo no se borra hasta que se hayan cumplido todos sus retrasos.
func _despues(t: float, f: Callable) -> void:
	if t <= 0.001:
		f.call()
		return
	_pendientes += 1
	get_tree().create_timer(t, false).timeout.connect(HechizoVivo._tras_espera.bind(weakref(self), f))      # referencia DÉBIL (como `_olvidar`): una lambda que capture `self` da error en el motor si el nodo muere antes

## Cumple un retraso de `_despues`. Si el HechizoVivo ya no existe (pruebas, cambio de escena) no hace nada y `f` ni se llama (sus propias capturas apuntan a él).
static func _tras_espera(yo_ref: WeakRef, f: Callable) -> void:
	var yo: Variant = yo_ref.get_ref()
	if yo == null or not is_instance_valid(yo) or not (yo as HechizoVivo).is_inside_tree():
		return
	f.call()
	(yo as HechizoVivo)._pendientes -= 1
	(yo as HechizoVivo)._revisar_fin()

## Cuando ya nació y no le queda nada por cumplir, se borra (lo que dejó en el mundo sigue con su vida propia).
func _revisar_fin() -> void:
	if _nacido and _pendientes <= 0 and not activo and is_inside_tree() and not is_queued_for_deletion():
		queue_free()

## Los contactos de un paso se resuelven después de recortar la trayectoria.
## Sólo las piezas con la interfaz térmica reciben tiempo. La celda permite descartar
## un receptor que se aleje entre dos trazados sin repetir el barrido cada fotograma.
func _registrar_calor(obj: Node) -> void:
	if obj.has_method("llenar_chorro"):
		receptores_chorro[obj.get_instance_id()] = true          # 30/12: lo que este trazo puede llenar
	if not obj is Node3D or not obj.has_method("calentar") or obj.get_method_argument_count("calentar") != 2:
		return
	receptores_calor[obj.get_instance_id()] = Terreno3D.celda_de((obj as Node3D).global_position)

## ¿Este trazo apunta receptores de calor? Los pasos sostenidos, siempre; con `Hechizo.HAZ_MANTENIDO` (28/12) también el primer trazo del haz. En seco (previsión), nunca.
func _anota_calor() -> bool:
	return not seco and (not _haz_estado.is_empty() or (Hechizo.HAZ_MANTENIDO and h != null and h.haz))

## Lo que el desplazamiento tocó por el camino (`trazar`: objetos que reaccionan y paran el trazo): un golpe a cada uno, una vez.
func _golpes_del_camino(ctx: Dictionary) -> void:
	var tocados: Dictionary = ctx["tocados"]
	for gp in ctx["golpes"]:
		if not is_instance_valid(gp["obj"]):          # 22/12: antes de asignarlo con tipo; la pieza puede haber desaparecido entre el trazo y el golpe
			continue
		var obj: Node = gp["obj"]
		if _anota_calor():
			_registrar_calor(obj)
		if tocados.has(obj.get_instance_id()):
			continue
		tocados[obj.get_instance_id()] = true
		_golpear(obj, gp["dir"], gp["punto"], gp["desde"], ctx.get("contactos_haz", {}).get(obj.get_instance_id(), Vector3.INF))

## 7/12/2026 («La fila que se apaga», `haz_fila_braseros`): la antorcha de pared (brasero `modelo=pared`, BraseroPack) está colgada DENTRO del muro, fuera
## de la recta del haz, pero su casilla del mapa (`celda`) es la de suelo que tiene delante. El haz que recorre esa casilla también la golpea, una vez: así
## una fila de antorchas a lo largo de un muro se prende con un haz pegado a la pared. Solo las de pared: al resto de reactivos ya los toca la recta.
func _haz_antorchas_pared(ctx: Dictionary) -> void:
	var tocados: Dictionary = ctx["tocados"]
	var celdas: Dictionary = {}
	for c in ctx["celdas"]:
		celdas[c] = true
	for obj in lanz.get_tree().get_nodes_in_group("reactivo3d"):
		if not is_instance_valid(obj) or tocados.has(obj.get_instance_id()) or String(obj.get_meta("modelo_pack", "")) != "pared":
			continue
		if not celdas.has(obj.get("celda")):
			continue
		tocados[obj.get_instance_id()] = true
		_golpear(obj, ctx["dir"], (obj as Node3D).global_position, ctx["origen"], ctx.get("contactos_haz", {}).get(obj.get_instance_id(), Vector3.INF))

## Golpe de contacto de los estados que no lo dan en su materia: a cada reactivo y enemigo de las casillas, una vez por hechizo.
func _contacto(ctx: Dictionary, grupos: Array = GRUPOS_CONTACTO) -> void:
	var tocados: Dictionary = ctx["tocados"]
	var celdas: Dictionary = {}
	for c in ctx["celdas"]:
		celdas[c] = true
	for grupo in grupos:
		for obj in nodos_en(lanz, grupo, celdas):
			if fuera_de_juego(obj) or ctx.get("omitidos_haz", {}).has(obj.get_instance_id()):
				continue
			if _anota_calor():
				_registrar_calor(obj)
			if tocados.has(obj.get_instance_id()):
				continue
			tocados[obj.get_instance_id()] = true
			_golpear(obj, ctx["dir"], (obj as Node3D).global_position, ctx["origen"], ctx.get("contactos_haz", {}).get(obj.get_instance_id(), Vector3.INF))

## Cuánto vive lo que nace en esta tanda (§0.3): la vida que calculó `_materializar`, o `defecto` si el hechizo no declara ninguna (persiste = permanencia = 0).
static func _vida(ctx: Dictionary, defecto: float) -> float:
	var v: float = float(ctx.get("vida", -1.0))
	return defecto if v < 0.0 else v

## Saca una zona o una solidez de las listas del lanzador cuando sale del árbol. Por una referencia DÉBIL: una lambda que captura el lanzador da error en el motor si el lanzador muere antes
## (cambio de escena, pruebas) aunque la lambda compruebe `is_instance_valid`, porque el error salta al llamarla.
static func _olvidar(lanzador_ref: WeakRef, nodo: Node) -> void:
	var l: Variant = lanzador_ref.get_ref()
	if l != null:
		(l as Lanzador3D)._zonas_v2.erase(nodo)
		(l as Lanzador3D).zonas_cruce.erase(nodo)
		(l as Lanzador3D)._solideces_v2.erase(nodo)

## 3/11 (diario 347): lo que ya no está en juego para un hechizo: un enemigo muerto o un reactivo CONSUMIDO. El consumido sigue ~1 s en escena disolviéndose, ya sin capa de
## colisión (el rayo de `_golpes_areas` no lo ve), pero los golpes POR GRUPO lo contaban: una flecha que salía de la casilla de una telaraña recién quemada moría ahí sin hacer nada.
static func fuera_de_juego(obj: Object) -> bool:
	if not is_instance_valid(obj):
		return true
	if obj.get("muerto") == true:
		return true
	return obj is Reactivo3D and (obj as Reactivo3D).estado == Reactivo3D.EstadoObj.CONSUMIDO

## Los nodos de un grupo cuya casilla está en `celdas` (Dictionary Vector2i -> true). Lo muerto y lo consumido no cuentan (`fuera_de_juego`).
static func nodos_en(lanzador: Lanzador3D, grupo: String, celdas: Dictionary) -> Array:
	var r: Array = []
	for n in lanzador.get_tree().get_nodes_in_group(grupo):
		if is_instance_valid(n) and not fuera_de_juego(n) and celdas.has(Lanzador3D.celda_de((n as Node3D).global_position)):
			r.append(n)
	return r

## B7: el daño de una zona o descarga de TU hechizo sobre ti, si estás dentro de sus `celdas` y ya pasó la gracia (`edad_s` desde que lanzaste). Va por `Jugador3D.dano_ambiental` (invulnerabilidad,
## defensa, viñeta, HUD; sin empujón ni hitstop). `con_rotulo`: el «¡Te quemas!» solo sale la primera vez por zona. Devuelve lo que te quitó (0 si nada).
static func golpe_propio(lanzador: Lanzador3D, celdas: Dictionary, elemento: String, edad_s: float, con_rotulo: bool = true) -> float:
	if not FUEGO_AMIGO or edad_s < GRACIA_PROPIA_S or lanzador == null or not is_instance_valid(lanzador):
		return 0.0
	var j: Node3D = lanzador.jugador
	if j == null or not is_instance_valid(j) or not j.has_method("dano_ambiental") or not celdas.has(Lanzador3D.celda_de(j.global_position)):
		return 0.0
	var quitado: float = float(j.call("dano_ambiental", DANO_PROPIO_POR_TIC, elemento))
	if quitado > 0.0 and con_rotulo:
		Combate3D.flotante(lanzador.mundo, j.global_position + Vector3(0.0, 2.1, 0.0), "¡Te quemas!" if elemento == "fuego" else "¡Te hiere tu hechizo!", Combate3D.COLORES.get(elemento, Color(1.0, 0.5, 0.2)), 0.9)
	return quitado

## El golpe del hechizo a un objeto: lo da el lanzador (con ESTE Hechizo, así un enemigo recibe sus campos) y después saltan `al_golpear` y, si lo mata, `al_matar`.
func _golpear(obj: Node, dir: Vector3, punto: Vector3, desde: Vector3, contacto_vfx: Vector3 = Vector3.INF) -> void:
	if seco:
		(prevision["golpes"] as Array).append({"obj": obj, "dir": dir, "punto": punto, "desde": desde})
		return
	var cuerpo := obj as Combate3D
	var anterior := Vector3.INF
	if cuerpo != null:
		anterior = cuerpo.contacto_haz
		cuerpo.contacto_haz = contacto_vfx if h.haz else Vector3.INF
	lanz._golpear(obj, data, dir, punto, 0, false, desde, h)
	if is_instance_valid(cuerpo):
		cuerpo.contacto_haz = anterior
	if not _juice_impacto and obj is Combate3D:
		_juice_impacto = true
		Sensacion3D.juice_hechizo(h.nivel_potencia, true, lanz)        # E1 (6/11): temblor e hitstop del impacto según su potencia, solo al dar a un enemigo
	_tras_golpe(obj, punto, dir, contacto_vfx)

## 28/10 · A2: marcar el suelo de una casilla con el estado de un elemento (`Lanzador3D.marcar_celda`); en seco solo se anota.
func _marcar(elemento_: String, c: Vector2i) -> void:
	if seco:
		(prevision["suelo"] as Array).append({"elemento": elemento_, "celda": c})
		return
	lanz.marcar_celda(elemento_, c)

func _tras_golpe(obj: Node, punto: Vector3, dir: Vector3, contacto_vfx: Vector3 = Vector3.INF) -> void:
	if h.efecto_impacto != "":
		lanz.vfx_hechizo.emit(h.efecto_impacto, contacto_vfx if contacto_vfx != Vector3.INF else punto, elemento)
	disparar_evento("al_golpear", punto, dir, {"obj": obj})
	if is_instance_valid(obj) and obj.get("muerto") == true:
		disparar_evento("al_matar", punto, dir, {"obj": obj})
