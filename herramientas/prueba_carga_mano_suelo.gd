extends "res://herramientas/escenario_base.gd"
## 31/12/2026 · LA CARGA DE LA MANO NO SOBREVIVE AL DISPARO (MS-1143; Pablo: la bola de tierra de Suelo + Flecha se iba con la jugadora unos 6 s).
## Conjuro de verdad, con sus fases: se entra a apuntar (nace la carga en la mano), se suelta y 1 s después no puede quedar nada en la mano.
## Tierra, fuego y agua + Suelo solo, + Flecha, + Haz (linea_x) y + Muro (linea_z), con `GlifoSuelo.SUELO_AVANZA` apagado y encendido.
## Y lo que nace TARDE (toque con Buscar, o cualquiera con Carga) no apaga ni se lleva la bola del conjuro que ya se está cargando.
## Controles: la flecha sola sigue llevándose la bola y el haz de fuego sigue haciéndola estallar en la boca.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_carga_mano_suelo.gd

const DESDE := Vector2i(6, 24)
const ELEMENTOS: Array = ["tierra", "fuego", "agua"]
const FORMAS: Array = [["suelo"], ["suelo", "flecha"], ["suelo", "linea_x"], ["suelo", "linea_z"]]

var tj: VfxToyJuego = null
var _hubo: bool = false          ## el último lanzamiento tuvo carga en la mano (un toy ya liberado compara como null)


func _escenario() -> void:
	await cargar()
	colocar_jugador(DESDE)
	await avanzar(5)
	tj = maqueta.get_node_or_null("VfxToyJuego") as VfxToyJuego
	_ok("0 el nivel tiene VfxToyJuego", tj != null)
	if tj == null:
		return
	for g in ["flecha", "suelo", "linea_x", "linea_z", "buscar", "retardo"]:
		var nombre: String = Sigils.repertorio_de(g)
		if not Repertoire.sigil_active(nombre):
			Repertoire.unlock_sigil(nombre)
	var antes: bool = GlifoSuelo.SUELO_AVANZA
	for avanza in [false, true]:
		GlifoSuelo.SUELO_AVANZA = avanza
		var modo: String = "avanza" if avanza else "quieto"
		for el in ELEMENTOS:
			for forma in FORMAS:
				await _caso("%s · %s + %s" % [modo, el, "+".join(PackedStringArray(forma))], String(el), forma, true)
			# Sin pasar por el apuntado: la carga nace en la fase «forma».
			await _caso("%s · %s + suelo+flecha, sin apuntar" % [modo, el], String(el), ["suelo", "flecha"], false)
	GlifoSuelo.SUELO_AVANZA = antes

	# --- controles: lo que no puede cambiar ---
	await _limpiar()
	var t: Node3D = await _lanzar("fuego", ["flecha"], true)
	await avanzar(3)
	_ok("control: con la flecha sola, la bola de la mano es la que sale volando", is_instance_valid(t) and bool(t.get("proyectil")) and tj._carga == null)
	await avanzar_s(2.5)
	await _limpiar()
	var estalladas: int = tj.cargas_estalladas
	t = await _lanzar("fuego", ["linea_x"], true)
	_ok("control: el haz de fuego sigue haciendo estallar la carga en la boca", _hubo and tj.cargas_estalladas == estalladas + 1 and tj._carga == null, "%d" % (tj.cargas_estalladas - estalladas))

	# --- lo que nace tarde, con otra carga ya en la mano ---
	for el in ["fuego", "agua"]:
		await _tarde("tarde · %s: toque con Buscar, sin blancos" % el, String(el), ["buscar"], true)
	await _tarde("tarde · fuego: toque con Buscar y Carga", "fuego", ["buscar", "retardo"], false)


## Lanza algo que nace más tarde, empieza a cargar otro (flecha, del mismo elemento) y espera a que lo primero nazca: la bola nueva sigue en la mano, cargando.
## Con `conjuro` falso la Carga la espera el `HechizoVivo`, no la mano.
func _tarde(nombre: String, el: String, forma: Array, conjuro: bool) -> void:
	await _limpiar()
	if conjuro:
		await _lanzar(el, forma, true)
	else:
		_pagina(el, forma)
		lanzador.cast_page(0)
		await avanzar(3)
		var datos: Dictionary = lanzador._preparado
		lanzador._salir_modo(true)
		lanzador._preparado = {}
		lanzador.lanzar_ahora(datos, jugador.position, Vector3.RIGHT, false)
	var nacidos: Array = []
	var al_nacer: Callable = func(_e: String, _el: String, _g: Dictionary, _o: Vector3, _d: Vector3, _p: Dictionary) -> void: nacidos.append(1)
	lanzador.hechizo_v2.connect(al_nacer)
	await avanzar(3)
	var antes_de_cargar: int = nacidos.size()
	_pagina(el, ["flecha"])
	lanzador.cast_page(0)
	await avanzar(3)
	var nueva: Node3D = tj._carga
	var vueltas: int = 0
	while nacidos.size() == antes_de_cargar and vueltas < 400:
		await avanzar(3)
		vueltas += 1
	await avanzar(6)
	lanzador.hechizo_v2.disconnect(al_nacer)
	var sigue: bool = nueva != null and is_instance_valid(nueva) and tj._carga == nueva and bool(nueva.call("esta_cargando"))
	_ok(nombre + ": al nacer, la carga nueva sigue en la mano", antes_de_cargar == 0 and nacidos.size() > 0 and nueva != null and sigue,
		"nacidos antes %d, después %d · había carga nueva %s · sigue %s" % [antes_de_cargar, nacidos.size(), nueva != null, sigue])


func _pagina(el: String, forma: Array) -> void:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(el)
	for g in forma:
		lanzador.place_sigil(String(g))
	jugador.tinta.actual = 100.0
	lanzador.cooldown_left[0] = 0.0


func _caso(nombre: String, el: String, forma: Array, apuntando: bool) -> void:
	await _limpiar()
	var lanzados: Array = []
	var apuntar_n: Callable = func(_e: String, _f: String, n: int) -> void: lanzados.append(n)
	lanzador.lanzado.connect(apuntar_n)
	var t: Node3D = await _lanzar(el, forma, apuntando)
	lanzador.lanzado.disconnect(apuntar_n)
	var salio: bool = lanzados.size() == 1 and int(lanzados[0]) > 0
	await avanzar_s(1.0)
	var queda: bool = tj._carga != null and is_instance_valid(tj._carga)
	var vivo: bool = t != null and is_instance_valid(t) and bool(t.call("esta_cargando"))
	_ok(nombre + ": sale y 1 s después no queda nada en la mano", salio and _hubo and not queda and not vivo,
		"salió %s · hubo carga %s · queda %s" % [lanzados, _hubo, queda or vivo])


## Lanza con el conjuro entero. Devuelve la carga que ha habido en la mano (puede estar ya liberada).
func _lanzar(el: String, forma: Array, apuntando: bool) -> Node3D:
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(el)
	for g in forma:
		lanzador.place_sigil(String(g))
	jugador.tinta.actual = 100.0
	lanzador.cooldown_left[0] = 0.0
	lanzador.cast_page(0)
	await avanzar(3)
	var t: Node3D = tj._carga
	_hubo = t != null
	var datos: Dictionary = lanzador._preparado
	lanzador._salir_modo(true)
	lanzador._preparado = {}
	if not apuntando:
		tj._retirar_carga()
		t = null
		_hubo = false
		await avanzar_s(0.6)
	lanzador.lanzar_ahora(datos, jugador.position, Vector3.RIGHT, true)
	var tw: float = 0.0
	while lanzador.conjurando and tw < 4.0:
		if not _hubo and tj._carga != null:
			t = tj._carga
			_hubo = true
		tw += await avanzar_s(0.03)
	await avanzar(2)
	return t


func _limpiar() -> void:
	lanzador._cancelar_modo()
	lanzador.retirar_avances()
	for s in lanzador.suelos_vivos():
		(s as GlifoSuelo).retirar("prueba")
	for e in lanzador._plataformas_tierra:
		(e as Dictionary)["resta"] = 0.0
	tj._retirar_carga()
	colocar_jugador(DESDE)
	await avanzar_s(1.5)
