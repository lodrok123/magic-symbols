extends "res://herramientas/escenario_base.gd"
## 13/12/2026 · Revisión de reactivos, espadaña (Pablo: «revisar que se pone cerca de zonas con agua»).
## Comprueba, con el mapa del muestrario cargado, que el reparto al azar del pantano (`RecolectablesAzar.sortear`) NUNCA deja una espadaña ni un nenúfar en un
## sitio sin agua pegada, que sí los deja en la orilla, y que la mata del sello de la espadaña se arrima al borde del agua.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_espadana_orilla.gd

const SEMILLAS: int = 300


func _escenario() -> void:
	kit_de_pruebas = false
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaMuestrarioReactivos.tscn", true, 3000)
	await avanzar_s(1.0)
	var pz: Node = maqueta.get_node_or_null("Puzles")
	var esp: Node3D = pz.call("nodo", "espadana") as Node3D
	_ok("el sello de la espadaña está montado", esp != null)
	if esp == null:
		return
	var c: Vector2i = esp.get("celda")
	var agua: Vector2i = RecolectablesAzar.agua_vecina(c)
	_ok("la espadaña del sello tiene agua pegada", agua != c, "%s -> %s" % [str(c), str(agua)])
	var vis: Node3D = esp.get("_visual") as Node3D
	var hacia: Vector3 = Vector3(float(agua.x - c.x), 0.0, float(agua.y - c.y))
	var corrida: float = vis.position.dot(hacia) / Terreno3D.casilla if vis != null else 0.0
	_ok("la mata se arrima al agua (entre 0,25 y 0,5 de casilla, sin meterse)", corrida > 0.25 and corrida < 0.5, "%.2f de casilla" % corrida)

	# Sitios para el sorteo: los SECOS (ninguna agua en las 4 direcciones) y los de ORILLA de alrededor del sello.
	var secos: Array = []
	var orilla: Array = []
	for dy in range(-6, 7):
		for dx in range(-6, 7):
			var s: Vector2i = c + Vector2i(dx * 2, dy * 2)
			if not Terreno3D.en_mapa(s) or Terreno3D.letra_de(s) != ".":
				continue
			if RecolectablesAzar.agua_vecina(s) == s:
				secos.append(s)
			else:
				orilla.append(s)
	_ok("hay sitios secos y de orilla para sortear", secos.size() >= 10 and orilla.size() >= 2, "%d secos, %d de orilla" % [secos.size(), orilla.size()])
	var sitios: Array = secos + orilla
	var en_seco: int = 0
	var en_orilla: int = 0
	var helechos: int = 0
	for sem in SEMILLAS:
		var dado := RandomNumberGenerator.new()
		dado.seed = sem + 1
		for r in RecolectablesAzar.sortear(sitios, "pantano", 4, 12, dado):
			var t: String = String((r as Dictionary)["tipo"])
			var donde: Vector2i = (r as Dictionary)["celda"]
			if t == "espadana" or t == "nenufar":
				if RecolectablesAzar.agua_vecina(donde) == donde:
					en_seco += 1
				else:
					en_orilla += 1
			elif t == "helecho":
				helechos += 1
	_ok("en %d repartos del pantano, NINGUNA espadaña ni nenúfar sin agua pegada" % SEMILLAS, en_seco == 0, "%d en seco" % en_seco)
	_ok("sí salen en la orilla", en_orilla > 0, "%d en la orilla" % en_orilla)
	_ok("en seco salen helechos en su lugar", helechos > 0, "%d helechos" % helechos)
