extends "res://herramientas/escenario_base.gd"
## 20/12/2026 · F5 DE LA TIERRA: LA LOSA QUE TE LLEVA (tanda tierra_identidad, lámina 7, aceptada por Pablo). En el nivel PtTierra (simas de F2 y la poza de la regla):
##   1 · tramo (tierra + suelo + flecha) y otra pulsación de la misma página: la losa nace bajo los pies y cruza la sima con la jugadora encima, que acaba en la otra orilla;
##   2 · pasada la ventana, volver a pulsar ya no la monta;
##   3 · hacia el agua la losa se hunde: la jugadora no cruza y vuelve a la orilla.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_tierra_losa.gd

const RUTA: String = "res://escenas/PruebaPtTierra.tscn"
const NORTE := Vector3(0, 0, -1)

var _orillas: Array[Vector2i] = []
var _agua_orilla: Vector2i = Vector2i(-1, -1)


func _firme(c: Vector2i) -> bool:
	return Terreno3D.en_mapa(c) and not Terreno3D.es_vacio(c) and not Terreno3D.es_agua(c) and not Terreno3D.bloqueada(c)


## Orillas al sur de una sima de 2 o más filas que acaba en suelo firme (lo que la losa puede cruzar).
func _buscar() -> void:
	for y in range(Terreno3D.mapa.size()):
		for x in range(Terreno3D.mapa[y].length()):
			var c := Vector2i(x, y)
			if not _firme(c):
				continue
			if Terreno3D.es_vacio(c + Vector2i(0, -1)) and Terreno3D.es_vacio(c + Vector2i(0, -2)) and Terreno3D.en_mapa(c + Vector2i(0, -1)):
				var k: int = 1
				while k < 9 and Terreno3D.es_vacio(c + Vector2i(0, -k)) and Terreno3D.en_mapa(c + Vector2i(0, -k)):
					k += 1
				if _firme(c + Vector2i(0, -k)):
					_orillas.append(c)
			if _agua_orilla.x < 0 and Terreno3D.es_agua(c + Vector2i(0, -1)) and Terreno3D.es_agua(c + Vector2i(0, -2)):
				_agua_orilla = c


func _tramo(desde: Vector2i) -> bool:
	colocar_jugador(desde)
	await avanzar(3)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element("tierra")
	lanzador.place_sigil("suelo")
	lanzador.place_sigil("flecha")
	lanzador.cooldown_left[0] = 0.0
	lanzador.tinta.actual = 100.0
	return lanzador.lanzar_pagina_ya(0, jugador.position, NORTE)


func _esperar_losa(max_s: float) -> float:
	var t: float = 0.0
	while t < max_s and lanzador.losa_montada != null and is_instance_valid(lanzador.losa_montada):
		await avanzar(3)
		t += 0.1
	return t


func _escenario() -> void:
	# Aquí se mira la regla ANTIGUA (la losa que se monta volviendo a pulsar la página): sin el suelo que avanza, de serie desde el 31/12/2026. Se restaura al acabar.
	var avanza_antes: bool = GlifoSuelo.SUELO_AVANZA
	GlifoSuelo.SUELO_AVANZA = false
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA)
	Repertoire.unlock_element("tierra")
	Repertoire.activate_all()
	if lanzador == null or jugador == null:
		_ok("escena preparada", false)
		return
	lanzador.lanzamiento_inteligente = false
	var j: Jugador3D = jugador as Jugador3D
	j.vida = 100000.0
	await avanzar_s(3.0)
	_buscar()
	_ok("0 hay una sima que cruzar y una poza", _orillas.size() >= 2 and _agua_orilla.x >= 0, "%s · agua %s" % [str(_orillas), str(_agua_orilla)])
	if _orillas.size() < 2 or _agua_orilla.x < 0:
		return

	# --- 1 · tramo y otra pulsación: cruza ---
	var o: Vector2i = _orillas[0]
	var y0: float = Terreno3D.y_pies(o)
	var salio: bool = await _tramo(o)
	await avanzar(2)
	lanzador.pulsar_pagina(0)
	var monto: bool = lanzador.losa_montada != null
	_ok("1.1 lanzado el tramo, volver a pulsar la página monta la losa", salio and monto)
	var subio: float = -9.0
	for i in range(6):
		await avanzar(3)
		subio = maxf(subio, j.position.y - y0)
	_ok("1.2 la losa sube bajo los pies con la jugadora", subio > LosaMontada.ALTO * 0.8, "sube %.2f" % subio)
	var l: LosaMontada = lanzador.losa_montada
	var t: float = await _esperar_losa(8.0)
	var cj: Vector2i = Terreno3D.celda_de(j.position)
	_ok("1.3 cruza la sima y la deja en la otra orilla", cj.x == o.x and cj.y < o.y - 1 and _firme(cj) and absf(j.position.y - Terreno3D.y_pies(cj)) < 0.1, "de %s a %s en %.1f s" % [str(o), str(cj), t])
	_ok("1.4 al llegar la losa se deshace y no deja casillas pisables sobre la sima", not is_instance_valid(l) and not Terreno3D.plataformas_tierra.has(o + Vector2i(0, -2)))

	# --- 2 · fuera de tiempo no se monta ---
	var o2: Vector2i = _orillas[1]
	await _tramo(o2)
	await avanzar_s(LosaMontada.T_SUBE + Lanzador3D.VENTANA_LOSA_S + 0.2)
	lanzador.cooldown_left[0] = 0.0
	var antes: bool = lanzador.losa_montada != null
	_ok("2.1 pasada la ventana ya no se puede montar", not antes and not lanzador.montar_losa())
	await avanzar_s(9.0)          # que caduque el tramo

	# --- 3 · hacia el agua se hunde ---
	var h0: int = TierraHundida.hundidas
	await _tramo(_agua_orilla)
	await avanzar(2)
	var monto3: bool = lanzador.montar_losa()
	var sobre_agua: bool = false
	var t3: float = 0.0
	while t3 < 6.0 and lanzador.losa_montada != null and is_instance_valid(lanzador.losa_montada):
		await avanzar(3)
		t3 += 0.1
		sobre_agua = sobre_agua or Terreno3D.celda_de(j.position) == _agua_orilla + Vector2i(0, -1)
	await avanzar_s(2.5)
	var c3: Vector2i = Terreno3D.celda_de(j.position)
	_ok("3.1 la losa entra en el agua con la jugadora y se hunde", monto3 and sobre_agua and TierraHundida.hundidas > h0, "sobre el agua %s · +%d" % [str(sobre_agua), TierraHundida.hundidas - h0])
	_ok("3.2 la jugadora no cruza el agua: sigue en la orilla", c3 == _agua_orilla and _firme(c3), "está en %s" % str(c3))
	GlifoSuelo.SUELO_AVANZA = avanza_antes
