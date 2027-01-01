@abstract
# Reactivo3D · estados con reloj (mojado, congelado, enredado, conducción, al rojo) y lo que da al reaccionar (sacudir, helar, recoger).
extends "res://objetos/reactivo/reactivo_reaccion.gd"

# Funciones que implementa una capa superior (la firma es la misma que la de la original).
@abstract func _clave_carbonizacion() -> String
@abstract func _marcar_vapor() -> void
@abstract func _num_vapor() -> Array

const T_SACUDIR: float = 30.0                     ## s que el mismo árbol tarda en volver a soltar algo

## --- R2 (6/11/2026, docs/REACCIONES_ENTORNO_2026-11-06.md): relojes y dosis de los papeles `conduce`, `congelable` y del respaldo por material ---
const T_CONDUCE: float = 30.0              ## s que un objeto `conduce` mojado lleva la corriente (los mismos que el nexo: NexoRayo3D.T_MOJADO)

const CONGELADO_S: float = 6.0             ## s que el hielo deja congelado un `congelable`. 6 = lo que dura la helada del suelo en la práctica de un puzle: da tiempo a cruzar, no a quedarse

const ENREDADO_S: float = 8.0              ## s que la naturaleza traba lo activable y lo sacudible (más que el hielo: la enredadera no se rompe con calor suave, pero el fuego la libera)

const ESCARCHA_S: float = 6.0              ## s de escarcha del hielo sobre metal (no conduce ni se activa) o tela (la cuerda no cae aunque arda; ver Cuerda3D)

const CALIENTE_S: float = 3.0              ## s que el magma deja al rojo el metal: no se puede activar

const CONGELADO_VFX_ALTO: float = 1.0      ## m: alto y radio del efecto de congelado (CongeladoToy) sobre un objeto; a ojo, no sale del tamaño de cada objeto

const CONGELADO_VFX_RADIO: float = 0.45

## Suelta `lista` ([{que, n}]) en la casilla de esta pieza (cuelga del mismo padre que ella, que no se libera al consumirse). La anota en `soltado`.
func _soltar(lista: Array) -> void:
	soltado = lista
	if lista.is_empty():
		return
	var padre: Node3D = get_parent() as Node3D
	if padre == null:
		return
	Botin.soltar(padre, Terreno3D.centro_de(celda, Terreno3D.y_pies(celda)), lista)

## `sacudible`: el golpe F (o el atajo de las pruebas) sacude la pieza. Suelta la tabla `tronco_golpe` y devuelve la lista; [] si no es sacudible o aún no pasaron T_SACUDIR s desde la
## última vez (se sacude igual, pero no cae nada). `ahora` = reloj de juego en s (por defecto el del motor; las pruebas lo pasan).
func sacudir(ahora: float = -1.0) -> Array:
	if not tiene_papel(P_SACUDIBLE) or estado == EstadoObj.CONSUMIDO or _trabado():
		return []                                           # R2: congelado, enredado o con escarcha no se sacude
	var t: float = ahora if ahora >= 0.0 else Time.get_ticks_msec() / 1000.0
	if visual != null and is_instance_valid(visual) and is_inside_tree():
		var tw: Tween = create_tween()
		tw.tween_property(visual, "rotation:z", 0.05, 0.06)
		tw.tween_property(visual, "rotation:z", -0.05, 0.1)
		tw.tween_property(visual, "rotation:z", 0.0, 0.08)
	var fila: Dictionary = Botin.fila_reactivo("arbol", "golpe")           # lo que da y cada cuánto: reactivos_mapa.tsv (si no está, los valores de siempre)
	var espera: float = float(fila.get("cada_s", 0)) if float(fila.get("cada_s", 0)) > 0.0 else T_SACUDIR
	if t - _ultima_sacudida < espera:
		soltado = []
		return []
	_ultima_sacudida = t
	sacudidas += 1
	var texto: String = String(fila.get("botin", ""))
	var lista: Array = Botin.desde_texto(texto) if texto != "" else Botin.tirar(TABLA_SACUDIR)
	_soltar(lista)
	return lista

## `helable`: el hielo hiela la pieza (la telaraña): deja de bloquear su casilla, se tiñe de azul claro, ya no arde y se coge con E.
func _helar() -> void:
	if helada or estado != EstadoObj.SANO:
		return
	helada = true
	Terreno3D.liberar_celda(celda)
	_pintar_tinte(1.0, Color(0.72, 0.9, 1.0))
	_reaccionar(Mundo3D.R_CONGELADO)
	set_process_unhandled_input(true)

## ¿Está la jugadora a menos de `alcance` u (en el suelo) de esta pieza? Se la busca como el resto del archivo: por el lanzador.
func _jugadora_junto(alcance: float) -> bool:
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster")
	var j: Node3D = lanz.get("jugador") as Node3D if lanz != null else null
	if j == null:
		return false
	var d: Vector3 = j.global_position - global_position
	d.y = 0.0
	return d.length() <= alcance

## Coge lo que da lo helado (`reactivos_mapa.tsv`: telaraña + hielo → `seda:1`) y la pieza desaparece. false si no está helada, ya se cogió o la bolsa está llena.
func recoger_helado() -> bool:
	if not helada or cogida:
		return false
	var fila: Dictionary = Botin.fila_reactivo(tipo, "hielo")
	var lista: Array = Botin.desde_texto(botin_helado if botin_helado != "" else String(fila.get("botin", "")))
	var lanz: Node = get_tree().get_first_node_in_group("spellcaster") if is_inside_tree() else null
	var metido: Array = []
	for it in lista:
		var pide: int = int((it as Dictionary)["n"])
		var entra: int = Estado.i().agregar(String((it as Dictionary)["que"]), pide)
		if entra < pide:
			# RF05 (14/12): o entra TODO el lote o no entra nada. Antes, con dos productos y sitio para uno, el primero se quedaba en la bolsa y la pieza seguía
			# sin coger: al reintentar se duplicaba. Se devuelve lo ya metido y la pieza espera entera.
			if entra > 0:
				Estado.i().quitar(String((it as Dictionary)["que"]), entra)
			for m in metido:
				Estado.i().quitar(String((m as Dictionary)["que"]), int((m as Dictionary)["n"]))
			if lanz != null and lanz.has_method("avisar"):
				lanz.call("avisar", "Mochila llena")
			return false
		AvisoObjeto.mostrar(lanz, String((it as Dictionary)["que"]), entra)
		metido.append({"que": String((it as Dictionary)["que"]), "n": entra})
	cogida = true
	soltado = metido
	collision_layer = 0
	set_process_unhandled_input(false)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(1.0, 0.05, 1.0), 0.25)
	tw.tween_callback(queue_free)
	return true

## El agua empapa la leña sana: no prende durante T_MOJADO s.
func _mojar_lena() -> void:
	_dosis_calor = 0
	if _mojado_s <= 0.0:
		_reaccionar(Mundo3D.R_MOJADO)                  # solo si estaba seco: regar lo ya mojado solo alarga el tiempo, no es un cambio
	_mojado_s = T_MOJADO
	PiezaFuego3D.mojado(visual, true)       # capa húmeda del Pipeline (diario 109); se quita al secarse, en `_process`
	set_process(true)

## 21/12 (tabla de lo vegetal: «crece»): el seto regado reverdece. Si se había apagado a medio quemar, pierde lo chamuscado y vuelve a tener toda su leña.
func _reverdecer() -> void:
	if _clave_carbonizacion() != "":
		Flags.i().quitar(_clave_carbonizacion())
	if _combustion != null and _combustion.progreso > 0.0:
		_combustion.reiniciar()
	_k = maxf(_k, _quemado_v)
	if _k > 0.0:
		_animar_k(0.0)
	_feedback_visual("hoja", Color(0.38, 0.68, 0.24), 8)

## R2: quita la humedad de la leña (el calor la seca; el magma, además, prende en el mismo golpe).
func _secar_lena() -> void:
	if _mojado_s <= 0.0:
		return
	_mojado_s = 0.0
	PiezaFuego3D.mojado(visual, false)
	_reaccionar(Mundo3D.R_SECADO)

## R2: congela o descongela (`congelable`). Mientras dura no se activa, no se sacude y no arde; el reloj lo cuenta `_process`.
func _poner_congelado(si: bool) -> void:
	var antes: bool = _congelado_s > 0.0
	_congelado_s = CONGELADO_S if si else 0.0
	_tinte_estado()
	if si:
		set_process(true)
		_reaccionar(Mundo3D.R_CONGELADO)
		if not antes:
			CongeladoToy.poner(self, CONGELADO_VFX_ALTO, CONGELADO_VFX_RADIO, CONGELADO_S)      # 18/11: costra, cuadraditos celestes y vaho mientras dura (se quita solo si el calor lo descongela antes)
	else:
		_reaccionar(Mundo3D.R_DERRETIDO)
		if antes and get_parent() is Node3D:
			preload("res://presentacion/feedback_objeto_3d.gd").rafaga(get_parent(),global_position+Vector3.UP*0.5,"gota",Color(0.5,0.75,0.9),6)
	if antes != si:
		congelado_cambio.emit(si)

func _poner_enredado(si: bool) -> void:
	var antes: bool = _enredado_s > 0.0
	_enredado_s = ENREDADO_S if si else 0.0
	_tinte_estado()
	if si:
		set_process(true)
	if antes != si:
		enredado_cambio.emit(si)

## `conduce`: ¿debe estar en Terreno3D.conductores? Mojado y sin escarcha. Emite `conduce_cambio` solo al cambiar.
func _actualizar_conductor() -> void:
	var debe: bool = _conduce_s > 0.0 and _escarcha_s <= 0.0
	if debe == _conduciendo:
		return
	_conduciendo = debe
	NexoRayo3D.poner_conductor(celda, debe, self)
	conduce_cambio.emit(debe)

## ¿Está empapado (leña mojable regada hace menos de T_MOJADO s)? Mojado no prende, ni por hechizo ni por contagio.
func esta_mojado() -> bool:
	return _mojado_s > 0.0

## R2: cuenta atrás de los estados con reloj (conducción, congelado, enredado, escarcha, al rojo); al acabar cada uno avisa su señal y devuelve el color.
func _hay_relojes() -> bool:
	return (_humedad_visual>0.0 and not _lleno_agua) or _vapor_faltan > 0 or _conduce_s > 0.0 or _congelado_s > 0.0 or _enredado_s > 0.0 or _escarcha_s > 0.0 or _caliente_s > 0.0

func _avanzar_relojes(delta: float) -> void:
	if not _hay_relojes():
		return
	var cambio_tinte: bool = false
	if _vapor_faltan > 0:
		_vapor_s -= delta
		if _vapor_s <= 0.0:
			_vapor_faltan -= 1
			_vapor_s += float(_num_vapor()[1])
			_marcar_vapor()
	if _conduce_s > 0.0:
		_conduce_s = maxf(0.0, _conduce_s - delta)
		if _conduce_s <= 0.0:
			_actualizar_conductor()
	if _escarcha_s > 0.0:
		_escarcha_s = maxf(0.0, _escarcha_s - delta)
		if _escarcha_s <= 0.0:
			cambio_tinte = true
			_actualizar_conductor()                      # acabada la escarcha vuelve a conducir lo que le quedara de mojado
	if _caliente_s > 0.0:
		_caliente_s = maxf(0.0, _caliente_s - delta)
		cambio_tinte = cambio_tinte or _caliente_s <= 0.0
	if _congelado_s > 0.0:
		_congelado_s = maxf(0.0, _congelado_s - delta)
		if _congelado_s <= 0.0:
			cambio_tinte = true
			congelado_cambio.emit(false)
	if _enredado_s > 0.0:
		_enredado_s = maxf(0.0, _enredado_s - delta)
		if _enredado_s <= 0.0:
			cambio_tinte = true
			enredado_cambio.emit(false)
	if cambio_tinte:
		_tinte_estado()
