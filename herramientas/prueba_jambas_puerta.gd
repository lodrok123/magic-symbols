extends "res://herramientas/escenario_base.gd"
## 7/12/2026 (Pablo, MS-174, opción A: «las jambas de las puertas del pack se cierran al paso»). Carga una escena de ruinas con `ruinas_completas` y mira, en
## cada puerta del pack (`RuinasCompletas.puerta_montada`), que:
##   1. la puerta tiene jambas (`Terreno3D.jambas`) y se montan en las mismas casillas que el marco;
##   2. la jugadora pasa por el centro del hueco, también cruzando la puerta de un lado a otro;
##   3. la jugadora NO entra en la piedra de las jambas (a 0,75 u del centro, a lo largo del muro), que antes atravesaba;
##   4. la casilla de la puerta sigue LIBRE para enemigos, rutas, agua y hechizos (`Terreno3D.bloqueada` = false).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_jambas_puerta.gd [-- PruebaCarcelSumicia]
## Acaba con «FALLOS: n».

const RC = preload("res://presentacion/ruinas_completas_3d.gd")
const ESCENAS: PackedStringArray = ["PruebaCarcelSumicia"]


func _escenario() -> void:
	var lista: PackedStringArray = OS.get_cmdline_user_args()
	if lista.is_empty():
		lista = ESCENAS
	for nombre in lista:
		await cargar("res://escenas/%s.tscn" % nombre, true)
		if maqueta == null or jugador == null:
			_ok("%s carga" % nombre, false)
			continue
		await avanzar(10)
		var S: float = float(maqueta.get("S")) if maqueta.get("S") != null else 2.3
		var puertas: Array = []
		for y in range(int(maqueta.get("_lado"))):
			for x in range(int(maqueta.get("_lado"))):
				var c := Vector2i(x, y)
				if RC.puerta_montada(maqueta, c) >= 0:
					puertas.append(c)
		_ok("%s: hay puertas del pack (%d)" % [nombre, puertas.size()], puertas.size() >= 1)
		var sin_jambas: int = 0
		var jambas_sueltas: int = 0
		for c in Terreno3D.jambas:
			if not puertas.has(c):
				jambas_sueltas += 1
		var mal_centro: Array = []
		var mal_jamba: Array = []
		var mal_cruce: Array = []
		var bloqueadas: Array = []
		for c in puertas:
			if not Terreno3D.jambas.has(c):
				sin_jambas += 1
				continue
			var o: int = RC.puerta_montada(maqueta, c)
			var eje := Vector3(1, 0, 0) if o == 0 else Vector3(0, 0, 1)
			var cruza := Vector3(0, 0, 1) if o == 0 else Vector3(1, 0, 0)
			var centro := Vector3((float(c.x) + 0.5) * S, jugador.position.y, (float(c.y) + 0.5) * S)
			if Terreno3D.choca_jamba(centro):
				mal_centro.append(c)
			for lado in [-1.0, 1.0]:
				if not Terreno3D.choca_jamba(centro + eje * (0.75 * float(lado))):
					mal_jamba.append(c)
			# cruzar de un lado al otro por el centro del hueco, a pasos de 0,1 u, sin tocar jamba
			var k: float = -S * 0.5 + 0.05
			while k < S * 0.5:
				if Terreno3D.choca_jamba(centro + cruza * k + eje * 0.15):
					mal_cruce.append(c)
					break
				k += 0.1
			if Terreno3D.bloqueada(c):
				bloqueadas.append(c)
		_ok("%s: cada puerta tiene sus jambas (%d sin ellas)" % [nombre, sin_jambas], sin_jambas == 0)
		_ok("%s: no hay jambas fuera de una puerta del pack (%d)" % [nombre, jambas_sueltas], jambas_sueltas == 0)
		_ok("%s: el centro del hueco se pisa" % nombre, mal_centro.is_empty(), str(mal_centro))
		_ok("%s: la piedra de las jambas no se atraviesa (a 0,75 u del centro)" % nombre, mal_jamba.is_empty(), str(mal_jamba))
		_ok("%s: se cruza la puerta de lado a lado (a 0,15 u del centro)" % nombre, mal_cruce.is_empty(), str(mal_cruce))
		_ok("%s: la casilla de la puerta sigue libre para enemigos, rutas y hechizos" % nombre, bloqueadas.is_empty(), str(bloqueadas))
		# Con la jugadora de verdad: en la jamba no puede estar; en el centro, sí.
		if not puertas.is_empty() and Terreno3D.jambas.has(puertas[0]):
			var c0: Vector2i = puertas[0]
			var o0: int = RC.puerta_montada(maqueta, c0)
			var eje0 := Vector3(1, 0, 0) if o0 == 0 else Vector3(0, 0, 1)
			colocar_jugador(c0)
			await avanzar(2)
			var p0: Vector3 = Vector3((float(c0.x) + 0.5) * S, jugador.position.y, (float(c0.y) + 0.5) * S)
			jugador.position = p0
			_ok("%s: Jugador3D._puede_estar en el centro de la puerta %s" % [nombre, str(c0)], bool(jugador.call("_puede_estar", p0 + eje0 * 0.1)))
			_ok("%s: Jugador3D._puede_estar NO en la jamba de la puerta %s" % [nombre, str(c0)], not bool(jugador.call("_puede_estar", p0 + eje0 * 0.75)))
		maqueta.queue_free()
		maqueta = null
		await avanzar(6)
