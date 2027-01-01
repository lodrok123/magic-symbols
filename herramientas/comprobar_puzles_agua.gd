extends "res://herramientas/catalogo_jugar.gd"
## 26/11 · COMPROBADOR AUTOMÁTICO de los puzles del catálogo (sobre todo los de agua). Coge cada plantilla de `herramientas/generador_mapas/catalogo/*.txt` que tenga líneas
## `; prueba`, la monta en un mapa generado A VARIOS ANCHOS, aplica cada solución con hechizos de verdad (`Lanzador3D`, como el juego), comprueba que se resuelve y MIDE cuánto
## tarda. Una plantilla nueva se valida escribiendo unas líneas en su .txt: no hay código nuevo. Cada prueba recarga el mapa (lo resuelto no se deshace).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/comprobar_puzles_agua.gd            (todas las plantillas con pruebas)
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/comprobar_puzles_agua.gd -- puente_aliviadero   (solo esa; admite varias)
##   ... -- gotera_copia +catalogo=C:/ruta/a/una/carpeta/
##       28/12: medir una plantilla que aún no está en el juego. Lee las plantillas de esa carpeta (absoluta o res://) EN VEZ DEL catálogo de siempre,
##       así que allí tienen que estar todas las que se quieran medir. Sin la opción, el catálogo del juego. La heredan las herramientas que extienden esta.
##   ... -- gs_cubo +largo       29/12: con el haz de antes (4 casillas, `Hechizo.HAZ_CORTO` apagado) en esta pasada, para comparar; `+corto` lo enciende (es lo de serie). También la heredan.
## Imprime una línea OK/FALLO por plantilla × solución × ancho con el TIEMPO medido y, al final, una tabla resumen plantilla × solución × ancho. Sale con código 1 si algo falla.
##
## FORMATO (líneas de comentario de la plantilla, que el generador ignora; documentado también en `catalogo_puzles.gd`):
##   ; prueba anchos 5 8 12
##       Solo con `estira x`: los anchos de sala a los que se prueba (el generador los fuerza con el parámetro `ancho_puzle`; no pueden bajar de `ancho_min`). Sin esta línea,
##       o con una plantilla de ancho fijo, se prueba una sola vez al ancho natural.
##   ; prueba mapa <clave>=<valor> …
##       Parámetros del mapa generado donde se prueba (p. ej. `ancho=70 alto=60 sala_min=4 sala_max=7 estilo=cueva`), para plantillas grandes que no caben en el mapa por defecto.
##   ; prueba <nombre>: <paso> | <paso> | …
##       Una prueba. `solucion A:`, `solucion B:` … deben RESOLVER; cualquier otro nombre (p. ej. `nada:`) suele llevar un `nunca` y debe NO resolver.
##       Los pasos se hacen en orden. Se pueden usar los comodines de la plantilla `$XC`, `$X1` y `$Y1`. Las casillas se escriben `x:y` (locales de la plantilla; sirven sumas y restas sencillas, p. ej. `$XC-1:3`).
##   Pasos:
##     golpe <elemento> <pieza|x:y> [con <glifo>[+<glifo>…]] [desde x:y] [sostener <s> [barre x:y]] [, otro golpe …]
##         11/12: `sostener <s>` = HAZ SOSTENIDO: el haz sale en rápido y se mantiene la tecla `s` segundos (crece 4 casillas/s hasta 10; el golpe no termina hasta soltar: el tiempo de `espera` cuenta desde ahí).
##         31/12: `barre x:y` = EL CHORRO QUE GIRA (`Hechizo.HAZ_GIRA`): sale hacia el blanco y, mientras se sostiene, el ratón está en esa otra casilla.
##         20/12: con tierra + suelo + flecha, `sostener <s>` monta la LOSA QUE TE LLEVA (`Lanzador3D.montar_losa`) y espera `s` segundos.
##         Lanza ese hechizo (por defecto con el glifo `flecha`) a la casilla de la pieza, en orden y separados por `,`. `desde` fija la casilla de tiro (la orilla de entrada);
##         sin él se usa la casilla pisable más cercana al blanco (mejor ponerlo: si no, puede elegir una orilla que la jugadora no alcanza). Con el glifo `barrera` (la
##         tierra levantada en el blanco) el hechizo sale en el punto, como en la Cueva Resonante. 27/11: también salen en el punto `posicion` y la tierra/el hielo sin `flecha`;
##         `con ninguno` = el sello solo, sin glifos (7/12/2026: la tierra sola ya NO es una losa, es la piedra que levita y sigue a la jugadora; el escalón que «pesa» es `con suelo` (la casilla de delante del tirador, si el blanco es contiguo en línea recta) o `con suelo+posicion` (la casilla del blanco, a ≤ 3 casillas)); las rayas se piden con su nombre (`linea_x`, `linea_z`).
##     muro_geometria                   27/11: enciende `Hechizo.MURO_POR_GEOMETRIA` para esa prueba (cada prueba restaura el valor de serie al empezar y al acabar; con el de serie encendido es redundante): agua + `linea_z` = muro sin barrera.
##         REGLA DE TIRO: antes de cada golpe de FUEGO se mira que entre la casilla de tiro y el blanco no haya agua (la flecha de fuego se apaga al cruzar agua).
##         Si la hay, FALLO con explicación: es un error de diseño de la plantilla.
##     reposo <s>                       espera esos segundos (antes de todo ya se esperan 4 s para que el agua se asiente).
##     reinicia <pieza>                 28/11: pone un brasero con `ruta` (el farol que no para) en su casilla de salida; con un `reposo` después, el instante del tiro es siempre el mismo.
##     espera <condición>               espera a que se cumpla; el tiempo se mide desde el ÚLTIMO golpe.
##     nunca <condición>                comprueba que NO se cumple en ningún momento durante lo que dura `durante`.
##     max <s>                          tope para las `espera` (cuenta desde el último golpe). Si no se cumple a tiempo, FALLO (se sigue esperando hasta 3 × el tope solo para medir cuánto
##                                      tardaría de verdad y decirlo). Sin `max` el tope es de 60 s.
##     durante <s>                      lo que dura un `nunca`.
##     cruza x:y a x:y [sin_dano|con_dano] [corriendo]  la jugadora anda DE VERDAD (WASD) de una casilla a otra: tiene que llegar y SIN nadar (un cruce a nado no vale).
##                                      26/11 `sin_dano`: no puede perder vida por el camino (la trampa tiene que estar apagada o tapada) · `con_dano`: TIENE que perder (sin la solución la trampa hiere: prueba de «nada»).
##     empuja <pieza> n|e|s|o [veces]   26/11: un empujón (o varios) de verdad a una roca, un bloque o una vagoneta, desde la casilla de atrás (como `r.empujar(dir, true)`).
##     usa <pieza> [veces]              26/11: E de verdad junto a la pieza (girar un prisma, cambiar una aguja…).
##     lleva <pieza> x:y desde x:y      22/12: coge de verdad un jarrón o un barril pequeño (`CargarObjeto3D`), lo lleva a la casilla `desde` y lo DEJA en x:y (la de al lado).
##     lanza <pieza> x:y desde x:y      22/12: igual, pero lo LANZA desde esa casilla hacia x:y.
##     abre <cofre> [desde x:y]         26/11: la jugadora se pone junto al cofre y pulsa E de verdad; el cofre tiene que abrirse (sellado por `abre_si` o sin aparecer, no abre).
##     vida <n>                         30/11 (salas de combate): pone la vida de la jugadora en n (9999 = no se muere mientras la sala pelea; es lo mismo que hace `base_nivel_andado` al andar). Va antes de los demás pasos.
##     derrota todos                    30/11 (salas de combate): deja fuera de juego a todos los enemigos cuya casilla de partida cae dentro de la plantilla, con el daño de verdad (`receive_damage(10000)`, como
##                                      `prueba_sala_cerrada`); repite hasta 5 pasadas por si nacen hijos (limos); 30/11: también al JABALÍ (`verraco`, que no es un Combate3D); 1/12: el GOBLIN ASESINO (`asesino`) sí es un Combate3D y cae por el mismo camino que el guerrero (`receive_damage` no mira su sigilo). FALLO si no había ninguno. Es lo que sustituye a «pelear»: el comprobador mira el cerrojo, el vigía y el premio, no la pelea.
##     no_abre <cofre> [desde x:y]      30/11: lo contrario de `abre`: con E de verdad el cofre NO se abre (está sellado por `abre_si`, o sin aparecer). Para el cofre a la vista y sellado de una sala de combate.
##   Condiciones:
##     cuenca <pieza> <op> <u>          nivel de agua de las casillas de una pieza `cuenca` (sus `celdas`, o la suya), en u. Operadores: `bajo` / `sobre` (la MEDIA de sus casillas),
##                                      `todas_bajo` (TODAS por debajo: es la que dice si un cauce largo se pisa entero) y `alguna_sobre`. Con 0,25 u o más una casilla no se pisa.
##     alcanzable <pieza>               hay una casilla pisable a ≤ 2,7 u (el alcance de E) de la pieza (el cofre sobre la balsa que se mueve).
##     jugador herido | sano            26/11: la jugadora ha perdido vida (o no) desde que empezó la prueba (trampas, veneno).
##     trampa x:y armada                8/12: hay una trampa de suelo (agua + suelo…) plantada y sin disparar en esa casilla (se pierde al explotar o al caducar).
##     <pieza> [no] <estado>            el estado de una pieza por la tabla `CONDICIONES` de `escenas/puzle.gd`: `compuerta abierta`, `puente tendido`, `molino girando`, `balsa atracada`,
##                                      `nivel alcanzado`, `cofre abierto`, `cuerda rota`… `no` lo niega.
## EJEMPLOS:
##   ; prueba anchos 5 8 12
##   ; prueba solucion A: golpe fuego cuerda desde $XC-1:3 | espera puente tendido | max 6        (en las casillas valen sumas y restas sencillas: `$XC-1:3`)
##   ; prueba solucion B: golpe fuego tapon desde 1:3 | espera cuenca cauce todas_bajo 0.25 | max 20
##   ; prueba nada: golpe agua tapon desde 1:3 | nunca cuenca cauce bajo 0.25 | durante 15

const REPOSO_INICIAL: float = 4.0
const MAX_DEFECTO: float = 60.0
const RADIO_TIRO: int = 4                              ## hasta dónde busca una casilla de tiro si no se da `desde`

var _resultados: Array = []
var _sin_sala: Dictionary = {}                         ## "plantilla/ancho" → por qué no se pudo montar (para no repetir la búsqueda)
var _n: int = 0
var _muro_defecto: bool = true                          ## el valor de serie de `Hechizo.MURO_POR_GEOMETRIA` (cada prueba lo restaura al empezar y al acabar)
var _guardias: bool = false                           ## 7/12 (`+guardias` en la línea de órdenes): cada plantilla se monta con `guardia_puzles` 1: la sala lleva su guardia y la solución tiene que seguir valiendo
var _vida_prueba: float = 100.0                        ## la vida de la jugadora al empezar la prueba (para `jugador herido|sano`)


func _escenario() -> void:
	_muro_defecto = Hechizo.MURO_POR_GEOMETRIA
	prefijo = "CatComp%d_" % (OS.get_process_id() % 100000)       # 26/11: único por proceso (se pueden lanzar varias pasadas a la vez sin pisarse los mapas temporales)
	_limpiar()
	_barrer_restos()
	var solo: PackedStringArray = _catalogo_aparte(OS.get_cmdline_user_args())
	_guardias = solo.has("+guardias")
	if _guardias:
		solo.remove_at(solo.find("+guardias"))
	var t0: float = Time.get_ticks_msec() * 0.001
	var cat: Dictionary = Catalogo.todos()
	var ids: Array = cat.keys()
	ids.sort()
	var hechas: int = 0
	for cid in ids:
		var e: Dictionary = cat[cid]
		if (e["pruebas"] as Array).is_empty() or (not solo.is_empty() and not solo.has(String(cid))):
			continue
		hechas += 1
		await _plantilla(String(cid), e)
	_ok("hay alguna plantilla con líneas `; prueba`%s" % ((" (filtro: %s)" % ", ".join(solo)) if not solo.is_empty() else ""), hechas > 0)
	_tabla()
	_limpiar()
	print("TIEMPO DE PARED: %.0f s" % (Time.get_ticks_msec() * 0.001 - t0))


## `+catalogo=<carpeta>` (cabecera): cambia la carpeta de la que se leen las plantillas; `+corto` y `+largo` ponen el haz de 2 casillas o el de 4. Devuelve los argumentos sin esas opciones.
func _catalogo_aparte(args: PackedStringArray) -> PackedStringArray:
	var resto := PackedStringArray()
	for a in args:
		if a in ["+corto", "+largo"]:
			Hechizo.HAZ_CORTO = a == "+corto"
			print("INFO  haz de %s en esta pasada" % ("2 casillas" if Hechizo.HAZ_CORTO else "4 casillas"))
			continue
		if not a.begins_with("+catalogo="):
			resto.append(a)
			continue
		var d: String = a.trim_prefix("+catalogo=").replace("\\", "/")
		if not d.ends_with("/"):
			d += "/"
		_ok("existe la carpeta de +catalogo: %s" % d, DirAccess.dir_exists_absolute(d))
		Catalogo.carpeta = d
		Catalogo.recargar()
	return resto


## 2/12: si una pasada se mata a medias (cierre de la ventana, fallo de Godot), sus mapas temporales `CatComp<pid>_P<n>` se quedaban para siempre en
## mapas/ y escenas/ (llegaron a ser 43 y salían en el menú «Abrir» del generador). Al empezar se borran los de más de dos horas: así no se pisan los de
## otra pasada que corra a la vez.
func _barrer_restos() -> void:
	var limite: int = int(Time.get_unix_time_from_system()) - 2 * 3600
	for carpeta in [Exportador.DIR_MAPAS, Exportador.DIR_ESCENAS]:
		var d: DirAccess = DirAccess.open(carpeta)
		if d == null:
			continue
		for f in d.get_files():
			if f.contains("CatComp") and (f.ends_with(".txt") or f.ends_with(".tscn") or f.ends_with(".uid")) and FileAccess.get_modified_time(carpeta + f) < limite:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(carpeta + f))


func _plantilla(cid: String, e: Dictionary) -> void:
	var anchos: Array = [0]
	if String(e["estira"]) == "x" and not (e["anchos"] as Array).is_empty():
		anchos = []
		for a in (e["anchos"] as Array):
			if int(a) < int(e["ancho_min"]):
				_ok("%s: el ancho %d de `prueba anchos` es menor que `ancho_min` %d" % [cid, int(a), int(e["ancho_min"])], false)
			else:
				anchos.append(int(a))
	for ancho in anchos:
		for texto in (e["pruebas"] as Array):
			_n += 1
			_resultados.append(await _una(cid, e, int(ancho), String(texto), "P%d" % _n))


# ---------------------------------------------------------------------------------------------------------------------
#  Una prueba
# ---------------------------------------------------------------------------------------------------------------------

func _una(cid: String, e: Dictionary, ancho: int, texto: String, etq: String) -> Dictionary:
	var i: int = texto.find(":")
	var cab: String = texto.substr(0, i).strip_edges() if i >= 0 else texto
	Hechizo.MURO_POR_GEOMETRIA = _muro_defecto
	var r: Dictionary = {"cid": cid, "sol": cab.trim_prefix("solucion").strip_edges(), "ancho": ancho, "ok": false, "t": -1.0, "nota": "", "nunca": false}
	var clave: String = "%s/%d" % [cid, ancho]
	if _sin_sala.has(clave):
		return _fin(r, false, String(_sin_sala[clave]))
	if i < 0:
		return _fin(r, false, "la línea no tiene «nombre: pasos»: «%s»" % texto)
	var montado: bool = await _caso(cid, etq, "", 0, 0, ancho, (e["mapa"] as Dictionary).merged({"guardia_puzles": 1.0}, true) if _guardias else e["mapa"])
	r["ancho"] = _tw if _tw > 0 else ancho
	if not montado or _z == null or not _z.avisos.is_empty():
		_sin_sala[clave] = _error_caso
		return _fin(r, false, _error_caso)
	if _o == Vector2i(-1, -1):
		return _fin(r, false, "no se pudo fijar dónde cae la plantilla (ninguna pieza con casilla numérica)")
	var cuerpo: String = texto.substr(i + 1).strip_edges().replace("$XC-1", str(int((_tw - 1) * 0.5) - 1)).replace("$XC+1", str(int((_tw - 1) * 0.5) + 1)).replace("$XC", str(int((_tw - 1) * 0.5))).replace("$X1", str(_tw - 1)).replace("$Y1", str(_th - 1))
	var plan: Dictionary = _parsear(cuerpo)
	if String(plan["err"]) != "":
		return _fin(r, false, "prueba mal escrita: " + String(plan["err"]))
	var segs: Array = plan["segs"]
	var tope: float = float(plan["max"])
	var durante: float = float(plan["durante"])
	r["nunca"] = segs.any(func(s: Dictionary) -> bool: return String(s["k"]) == "nunca")
	await avanzar_s(REPOSO_INICIAL)
	if _guardias:
		jugador.set("vida", 9999.0)                         # la guardia pega: que no mate a la jugadora mientras se prueba (como el paso `vida 9999`)
		var sala_g: Dictionary = {}
		for sg in _m["salas"]:
			if int(sg["id"]) == _sala_id:
				sala_g = sg
		print("   guardia: %s" % ("sala %d con %d enemigos" % [_sala_id, int(sala_g.get("enemigos", 0))] if bool(sala_g.get("mixta", false)) else "esta sala NO lleva guardia (excluida o sin sitio)"))
	_vida_prueba = float(jugador.get("vida"))
	var t_golpe: float = reloj.t
	var t_fin: float = -1.0
	for s in segs:
		match String(s["k"]):
			"golpe":
				for g in (s["golpes"] as Array):
					var err: String = await _golpear(g as Dictionary)
					if err != "":
						return _fin(r, false, err)
					t_golpe = reloj.t
					await avanzar_s(0.3)
			"muro_geometria":
				Hechizo.MURO_POR_GEOMETRIA = true             # 27/11: enciende el «muro por geometría» solo para esta prueba (se apaga al empezar y al acabar cada una)
			"reposo":
				await avanzar_s(float(s["s"]))
			"reinicia":
				# 28/11: pone la pieza móvil (el farol) en su casilla de salida: así el instante del tiro cuenta desde aquí y la prueba da lo mismo en cada pasada
				var movil: Node = _z.nodo(String(s["id"]))
				if movil == null or not movil.has_method("reiniciar_vaiven"):
					return _fin(r, false, "`reinicia`: la pieza «%s» no es una pieza móvil (brasero con `ruta`)" % String(s["id"]))
				movil.call("reiniciar_vaiven")
			"espera":
				var cond: Dictionary = s["cond"]
				var resta: float = tope - (reloj.t - t_golpe)
				var t: float = await _hasta(func() -> bool: return _cumple(cond), maxf(resta, 0.0))
				if t < 0.0:
					var extra: float = await _hasta(func() -> bool: return _cumple(cond), 2.0 * tope)
					var cuando: String = ("se cumple a los %.1f s" % (reloj.t - t_golpe)) if extra >= 0.0 else ("no se cumple ni a los %.0f s" % (3.0 * tope))
					r["t"] = (reloj.t - t_golpe) if extra >= 0.0 else -1.0
					return _fin(r, false, "«%s» no se cumple en %.0f s (max); %s" % [cond["txt"], tope, cuando])
				t_fin = reloj.t - t_golpe
				r["t"] = t_fin
			"nunca":
				var cond: Dictionary = s["cond"]
				var vista: float = 0.0
				while vista < durante:
					if _cumple(cond):
						return _fin(r, false, "«%s» se cumple a los %.1f s del golpe, y no debería" % [cond["txt"], reloj.t - t_golpe])
					vista += await avanzar_s(0.1)
				r["t"] = durante
				t_fin = durante
			"cruza":
				colocar_jugador(s["a"] as Vector2i)
				await avanzar_s(0.3)
				var vida0: float = float(jugador.get("vida"))
				if bool(s.get("corre", false)):
					Input.action_press("correr")
				var llego: bool = await _andar(s["b"] as Vector2i, 15.0)
				if bool(s.get("corre", false)):
					Input.action_release("correr")
				if not llego:
					return _fin(r, false, "la jugadora no llega andando de %s a %s (acaba en %s, vida %.0f de %.0f al empezar)" % [str(s["a"]), str(s["b"]), str(celda_jugador()), float(jugador.get("vida")), vida0])
				if _nado_s > 0.0:
					return _fin(r, false, "el cruce de %s a %s se hizo NADANDO (%.1f s): no vale" % [str(s["a"]), str(s["b"]), _nado_s])
				var perdio: float = vida0 - float(jugador.get("vida"))
				if String(s["dano"]) == "sin" and perdio > 0.01:
					return _fin(r, false, "el cruce de %s a %s hizo perder %.0f de vida y tenía que ser limpio" % [str(s["a"]), str(s["b"]), perdio])
				if String(s["dano"]) == "con" and perdio <= 0.01:
					return _fin(r, false, "el cruce de %s a %s no hizo perder vida y tenía que doler (la trampa no hace su efecto)" % [str(s["a"]), str(s["b"])])
			"no_cruza":
				# 20/12: lo contrario de `cruza`: de a NO se llega andando a b (una capilla cerrada, una ventana de sima…). Se da 15 s, como a `cruza`.
				colocar_jugador(s["a"] as Vector2i)
				await avanzar_s(0.3)
				if await _andar(s["b"] as Vector2i, 15.0):
					return _fin(r, false, "la jugadora llega andando de %s a %s y no debería" % [str(s["a"]), str(s["b"])])
			"empuja":
				var nodo: Node = _z.nodo(String(s["id"]))
				if nodo == null or not nodo.has_method("empujar"):
					return _fin(r, false, "`empuja`: la pieza «%s» no se puede empujar" % String(s["id"]))
				for paso_e in int(s["n"]):
					colocar_jugador((nodo.get("celda") as Vector2i) - (s["dir"] as Vector2i))
					await avanzar(3)
					var cedio: bool = bool(nodo.call("empujar", s["dir"], true))
					await _hasta(func() -> bool: return not bool(nodo.get("moviendo")), 12.0)
					await avanzar(2)
					if not cedio:
						return _fin(r, false, "`empuja`: la pieza «%s» no cede al empujón %d hacia %s (está en %s)" % [String(s["id"]), paso_e + 1, str(s["dir"]), str(nodo.get("celda"))])
			"lleva", "lanza":
				var err_c: String = await _cargar_pieza(s)
				if err_c != "":
					return _fin(r, false, err_c)
				t_golpe = reloj.t
			"usa":
				var pieza: Node = _z.nodo(String(s["id"]))
				if pieza == null:
					return _fin(r, false, "`usa`: no hay pieza «%s»" % String(s["id"]))
				var pp: Vector3 = (pieza as Node3D).global_position
				var zona_u: Array = []
				var cu: Vector2i = Terreno3D.celda_de(pp)
				for yy in range(cu.y - 2, cu.y + 3):
					for xx in range(cu.x - 2, cu.x + 3):
						zona_u.append(Vector2i(xx, yy))
				var junto: Vector2i = _mas_cerca(pp, zona_u)["c"] as Vector2i
				if junto == Vector2i(-1, -1):
					return _fin(r, false, "`usa`: no hay casilla pisable junto a «%s»" % String(s["id"]))
				for k_u in int(s["n"]):
					colocar_jugador(junto)
					await avanzar_s(0.4)
					_tecla(KEY_E, true)
					await avanzar(2)
					_tecla(KEY_E, false)
					await avanzar_s(0.6)
				t_golpe = reloj.t
			"abre":
				var cofre: Node = _z.nodo(String(s["id"]))
				if cofre == null:
					return _fin(r, false, "`abre`: no hay pieza «%s»" % String(s["id"]))
				var pc: Vector3 = (cofre as Node3D).global_position
				var mejor: Vector2i = s["desde"] as Vector2i
				if mejor == Vector2i(-1, -1):
					var zona: Array = []
					var cc: Vector2i = Terreno3D.celda_de(pc)
					for yy in range(cc.y - 3, cc.y + 4):
						for xx in range(cc.x - 3, cc.x + 4):
							zona.append(Vector2i(xx, yy))
					mejor = _mas_cerca(pc, zona)["c"] as Vector2i
				if mejor == Vector2i(-1, -1):
					return _fin(r, false, "`abre`: no hay casilla pisable junto al cofre «%s»" % String(s["id"]))
				colocar_jugador(mejor)
				await avanzar_s(0.3)
				if not await _pulsar_e_cofre(cofre, 6.0):
					return _fin(r, false, "`abre`: con E desde %s el cofre «%s» no se abre (alcance, sellado o sin aparecer)" % [str(mejor), String(s["id"])])
				t_fin = maxf(t_fin, 0.0)
			"no_abre":
				var cofre_n: Node = _z.nodo(String(s["id"]))
				if cofre_n == null:
					return _fin(r, false, "`no_abre`: no hay pieza «%s»" % String(s["id"]))
				var pc_n: Vector3 = (cofre_n as Node3D).global_position
				var junto_n: Vector2i = s["desde"] as Vector2i
				if junto_n == Vector2i(-1, -1):
					var zona_n: Array = []
					var cc_n: Vector2i = Terreno3D.celda_de(pc_n)
					for yy in range(cc_n.y - 3, cc_n.y + 4):
						for xx in range(cc_n.x - 3, cc_n.x + 4):
							zona_n.append(Vector2i(xx, yy))
					junto_n = _mas_cerca(pc_n, zona_n)["c"] as Vector2i
				if junto_n == Vector2i(-1, -1):
					return _fin(r, false, "`no_abre`: no hay casilla pisable junto al cofre «%s»" % String(s["id"]))
				colocar_jugador(junto_n)
				await avanzar_s(0.3)
				if await _pulsar_e_cofre(cofre_n, 3.0):
					return _fin(r, false, "`no_abre`: con E desde %s el cofre «%s» SE ABRE y tenía que seguir sellado" % [str(junto_n), String(s["id"])])
				t_fin = maxf(t_fin, 0.0)
			"vida":
				jugador.set("vida", float(s["n"]))
				_vida_prueba = float(s["n"])
			"derrota":
				var zona_d: Rect2i = Rect2i(_o, Vector2i(_tw, _th))
				var total_d: int = 0
				# 30/11: el jabalí (Verraco3D) no es un Combate3D: se le quita la vida con `recibir` (que no mira la barda), como a los demás con `receive_damage`.
				for nv in get_nodes_in_group("verraco"):
					if nv is Verraco3D and is_instance_valid(nv) and (nv as Verraco3D).fase != Verraco3D.Fase.MUERTO and zona_d.has_point((nv as Verraco3D).celda):
						(nv as Verraco3D).recibir(10000.0)
						total_d += 1
				for _pasada in range(5):
					var vivos: Array = []
					for grupo in ["combate3d", "goblins"]:
						for nd in get_nodes_in_group(grupo):
							if nd is Combate3D and is_instance_valid(nd) and not bool((nd as Combate3D).muerto) and zona_d.has_point(Terreno3D.celda_de((nd as Combate3D).casa)) and not vivos.has(nd):
								vivos.append(nd)
					if vivos.is_empty():
						break
					for nd in vivos:
						# 5/12 (`rojo_y_morado`): el GÓLEM de pie y armado es invulnerable (solo se le hiere con el núcleo a la vista: tras su mazazo o tumbado). El comprobador mira el cerrojo, el vigía y el
						# premio, no la pelea: se le deja en el estado «tumbado» (vulnerable) para que `receive_damage` cuente, igual que `derrota` ya hace con el jabalí y su barda.
						if nd is Golem3D and not (nd as Golem3D).vulnerable():
							(nd as Golem3D).g_estado = "tumbado"
						(nd as Combate3D).receive_damage(10000.0)
						total_d += 1
					await avanzar_s(0.6)
				if total_d == 0:
					return _fin(r, false, "`derrota`: no hay ningún enemigo vivo con su casilla de partida dentro de la plantilla (%s)" % str(zona_d))
				t_golpe = reloj.t
	if t_fin < 0.0 and not segs.any(func(s: Dictionary) -> bool: return String(s["k"]) in ["cruza", "no_cruza"]):
		return _fin(r, false, "la prueba no tiene ninguna `espera`, `nunca` ni `cruza`: no comprueba nada")
	r["t"] = t_fin
	var nota: String = ("sin cambio durante %.0f s" % durante) if bool(r["nunca"]) else ("%.1f s (max %.0f)" % [t_fin, tope] if t_fin >= 0.0 else "cruza andando sin nadar")
	return _fin(r, true, nota)


## 22/12: coge la pieza (jarrón, barril pequeño) desde la casilla libre más cercana, se planta en `desde` mirando a `a` y la deja o la lanza. "" si ha ido bien.
func _cargar_pieza(s: Dictionary) -> String:
	var pieza: Node3D = _z.nodo(String(s["id"])) as Node3D
	var manos: CargarObjeto3D = null
	for n in jugador.find_children("*", "", true, false):
		if n is CargarObjeto3D:
			manos = n
	if pieza == null or manos == null:
		return "`%s`: no hay pieza «%s» o la jugadora no puede cargar" % [s["k"], s["id"]]
	var cerca: Array = []
	var cp: Vector2i = Terreno3D.celda_de(pieza.global_position)
	for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		cerca.append(cp + d)
	colocar_jugador(_mas_cerca(pieza.global_position, cerca)["c"] as Vector2i)
	await avanzar_s(0.4)
	await _hasta(func() -> bool: return manos.coger(pieza), 3.0)          # tras un hechizo la jugadora tarda un momento en tener las manos libres
	if await _hasta(func() -> bool: return manos.estado == CargarObjeto3D.Estado.CARGANDO, 4.0) < 0.0:
		return "`%s`: no se puede coger «%s»" % [s["k"], s["id"]]
	colocar_jugador(s["desde"] as Vector2i)
	await avanzar_s(0.3)
	(jugador as Jugador3D).mirar_hacia(Terreno3D.centro_de(s["a"] as Vector2i, 0.0) - Terreno3D.centro_de(s["desde"] as Vector2i, 0.0))
	await avanzar(2)
	if not (manos.lanzar() if String(s["k"]) == "lanza" else manos.soltar()):
		return "`%s`: no suelta «%s»" % [s["k"], s["id"]]
	var ultima: Array = [Vector3.ZERO]
	await _hasta(func() -> bool:
		if is_instance_valid(pieza):
			ultima[0] = pieza.global_position
		return manos.estado == CargarObjeto3D.Estado.LIBRE and (String(s["k"]) == "lleva" or not is_instance_valid(pieza) or bool(pieza.get("roto_ya"))), 4.0)
	print("   %s: «%s» acaba en %s (casillas desde el origen de la plantilla)" % [s["k"], s["id"], str(((ultima[0] as Vector3) - Terreno3D.centro_de(_o, 0.0)) / Terreno3D.casilla)])
	if String(s["k"]) == "lleva" and is_instance_valid(pieza) and Terreno3D.celda_de(pieza.global_position) != (s["a"] as Vector2i):
		return "`lleva`: «%s» acaba en %s y no en %s" % [s["id"], str(Terreno3D.celda_de(pieza.global_position)), str(s["a"])]
	return ""


func _fin(r: Dictionary, ok: bool, nota: String) -> Dictionary:
	Hechizo.MURO_POR_GEOMETRIA = _muro_defecto
	r["ok"] = ok
	r["nota"] = nota
	_ok("%s %s ancho %d:" % [r["cid"], r["sol"], int(r["ancho"])], ok, nota)
	return r


# ---------------------------------------------------------------------------------------------------------------------
#  Leer los pasos
# ---------------------------------------------------------------------------------------------------------------------

## Casilla local `x:y` → casilla del mapa. (-1, -1) en `ok` falso si está mal escrita.
func _casilla(t: String) -> Variant:
	var p: PackedStringArray = t.split(":")
	if p.size() == 2:
		var x: Variant = _entero(p[0])
		var y: Variant = _entero(p[1])
		if x != null and y != null:
			return _c(int(x), int(y))
	return null


## Un número o una suma/resta sencilla («5-1», que sale de `$XC-1`). null si no se entiende.
func _entero(s: String) -> Variant:
	if s.is_valid_int():
		return s.to_int()
	var ex: Expression = Expression.new()
	if s == "" or ex.parse(s) != OK:
		return null
	var v: Variant = ex.execute([], null, false)
	return int(v) if (v is int or v is float) and not ex.has_execute_failed() else null


## El id completo de una pieza de la plantilla en el mapa ("" si no existe).
func _id_pieza(local: String) -> String:
	var t: PackedStringArray = _linea_local(local)
	return t[1] if t.size() >= 5 else ""


## Las casillas (ya del mapa: las líneas generadas vienen trasladadas) de una pieza `cuenca`: sus `celdas` (listas `x,y`, rangos `x,y..x,y` unidos con `+`) o la suya.
func _celdas_pieza(local: String) -> Array:
	var t: PackedStringArray = _linea_local(local)
	var res: Array = []
	if t.size() < 5:
		return res
	for k in range(5, t.size()):
		if t[k].begins_with("celdas="):
			for parte in t[k].substr(7).split("+", false):
				var ab: PackedStringArray = parte.split("..")
				var a: PackedStringArray = ab[0].split(",")
				var b: PackedStringArray = (ab[1] if ab.size() > 1 else ab[0]).split(",")
				for y in range(a[1].to_int(), b[1].to_int() + 1):
					for x in range(a[0].to_int(), b[0].to_int() + 1):
						res.append(Vector2i(x, y))
			return res
	res.append(Vector2i(t[3].to_int(), t[4].to_int()))
	return res


func _parsear(cuerpo: String) -> Dictionary:
	var plan: Dictionary = {"err": "", "segs": [], "max": MAX_DEFECTO, "durante": 0.0}
	for parte in cuerpo.split("|"):
		var p: String = parte.strip_edges()
		if p == "":
			continue
		var t: PackedStringArray = p.split(" ", false)
		match t[0]:
			"golpe":
				var golpes: Array = []
				for gt in p.substr(5).split(","):
					var g: Dictionary = _parsear_golpe(gt.strip_edges())
					if String(g.get("err", "")) != "":
						plan["err"] = String(g["err"])
						return plan
					golpes.append(g)
				(plan["segs"] as Array).append({"k": "golpe", "golpes": golpes})
			"muro_geometria":
				(plan["segs"] as Array).append({"k": "muro_geometria"})
			"reposo":
				(plan["segs"] as Array).append({"k": "reposo", "s": t[1].to_float() if t.size() > 1 else 0.0})
			"max":
				plan["max"] = t[1].to_float() if t.size() > 1 else MAX_DEFECTO
			"reinicia":
				if t.size() < 2 or _id_pieza(t[1]) == "":
					plan["err"] = "«%s»: se escribe `reinicia <pieza>` (un brasero con `ruta` de la plantilla)" % p
					return plan
				(plan["segs"] as Array).append({"k": "reinicia", "id": _id_pieza(t[1])})
			"durante":
				plan["durante"] = t[1].to_float() if t.size() > 1 else 0.0
			"espera", "nunca":
				var c: Dictionary = _parsear_cond(t.slice(1))
				if String(c.get("err", "")) != "":
					plan["err"] = String(c["err"])
					return plan
				(plan["segs"] as Array).append({"k": t[0], "cond": c})
			"cruza":
				var a: Variant = _casilla(t[1]) if t.size() > 1 else null
				var b: Variant = _casilla(t[3]) if t.size() > 3 else null
				var corre: bool = t.size() > 4 and t[t.size() - 1] == "corriendo"       # 25/12: con la tecla de correr (las brasas de las cocinas)
				if corre:
					t.remove_at(t.size() - 1)
				if a == null or b == null or t[2] != "a" or (t.size() > 4 and not ["sin_dano", "con_dano"].has(t[4])):
					plan["err"] = "«%s»: se escribe `cruza x:y a x:y [sin_dano|con_dano]`" % p
					return plan
				(plan["segs"] as Array).append({"k": "cruza", "a": a, "b": b, "corre": corre, "dano": (t[4].trim_suffix("_dano") if t.size() > 4 else "")})
			"no_cruza":
				var na: Variant = _casilla(t[1]) if t.size() > 1 else null
				var nb: Variant = _casilla(t[3]) if t.size() > 3 else null
				if na == null or nb == null or t[2] != "a":
					plan["err"] = "«%s»: se escribe `no_cruza x:y a x:y`" % p
					return plan
				(plan["segs"] as Array).append({"k": "no_cruza", "a": na, "b": nb})
			"empuja":
				# empuja <pieza> <n|s|e|o> [veces]: un empujón andando contra una roca, un bloque o una vagoneta (como `r.empujar(dir, true)`), desde la casilla de atrás.
				var dirs: Dictionary = {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "e": Vector2i(1, 0), "o": Vector2i(-1, 0)}
				if t.size() < 3 or not dirs.has(t[2]) or _id_pieza(t[1]) == "":
					plan["err"] = "«%s»: se escribe `empuja <pieza> n|s|e|o [veces]` (con una pieza de la plantilla)" % p
					return plan
				(plan["segs"] as Array).append({"k": "empuja", "id": _id_pieza(t[1]), "dir": dirs[t[2]], "n": (t[3].to_int() if t.size() > 3 else 1)})
			"lleva", "lanza":
				var c_a: Variant = _casilla(t[2]) if t.size() > 2 else null
				var c_d: Variant = _casilla(t[4]) if t.size() > 4 else null
				if c_a == null or c_d == null or t[3] != "desde" or _id_pieza(t[1]) == "":
					plan["err"] = "«%s»: se escribe `%s <pieza> x:y desde x:y`" % [p, t[0]]
					return plan
				(plan["segs"] as Array).append({"k": t[0], "id": _id_pieza(t[1]), "a": c_a, "desde": c_d})
			"usa":
				# usa <pieza> [veces]: E de verdad junto a la pieza (girar un prisma, cambiar una aguja…).
				if t.size() < 2 or _id_pieza(t[1]) == "":
					plan["err"] = "«%s»: se escribe `usa <pieza> [veces]` (con una pieza de la plantilla)" % p
					return plan
				(plan["segs"] as Array).append({"k": "usa", "id": _id_pieza(t[1]), "n": (t[2].to_int() if t.size() > 2 else 1)})
			"abre":
				# abre <cofre> [desde x:y]: la jugadora se pone junto al cofre y pulsa E de verdad (el cofre sellado o sin aparecer no abre).
				var desde_c: Variant = Vector2i(-1, -1)
				if t.size() > 3 and t[2] == "desde":
					desde_c = _casilla(t[3])
				if t.size() < 2 or _id_pieza(t[1]) == "" or desde_c == null:
					plan["err"] = "«%s»: se escribe `abre <cofre> [desde x:y]` (con una pieza de la plantilla)" % p
					return plan
				(plan["segs"] as Array).append({"k": "abre", "id": _id_pieza(t[1]), "desde": desde_c})
			"no_abre":
				# no_abre <cofre> [desde x:y]: lo contrario de `abre` (30/11): el cofre sellado NO se abre con E.
				var desde_n: Variant = Vector2i(-1, -1)
				if t.size() > 3 and t[2] == "desde":
					desde_n = _casilla(t[3])
				if t.size() < 2 or _id_pieza(t[1]) == "" or desde_n == null:
					plan["err"] = "«%s»: se escribe `no_abre <cofre> [desde x:y]` (con una pieza de la plantilla)" % p
					return plan
				(plan["segs"] as Array).append({"k": "no_abre", "id": _id_pieza(t[1]), "desde": desde_n})
			"vida":
				# vida <n> (30/11): la vida de la jugadora, para que una sala de combate no la mate durante la prueba.
				if t.size() < 2 or not t[1].is_valid_float():
					plan["err"] = "«%s»: se escribe `vida <n>`" % p
					return plan
				(plan["segs"] as Array).append({"k": "vida", "n": t[1].to_float()})
			"derrota":
				# derrota todos (30/11): deja fuera de juego a los enemigos de la plantilla, con el daño de verdad.
				if t.size() < 2 or t[1] != "todos":
					plan["err"] = "«%s»: se escribe `derrota todos`" % p
					return plan
				(plan["segs"] as Array).append({"k": "derrota"})
			_:
				plan["err"] = "paso desconocido «%s» (golpe, reposo, reinicia, espera, nunca, max, durante, cruza, no_cruza, empuja, usa, abre, no_abre, vida, derrota, muro_geometria)" % t[0]
				return plan
	if (plan["segs"] as Array).any(func(s: Dictionary) -> bool: return String(s["k"]) == "nunca") and float(plan["durante"]) <= 0.0:
		plan["err"] = "un `nunca` necesita `durante <s>`"
	return plan


func _parsear_golpe(txt: String) -> Dictionary:
	var t: PackedStringArray = txt.split(" ", false)
	if t.size() < 2:
		return {"err": "«%s»: se escribe `golpe <elemento> <pieza|x:y>`" % txt}
	var g: Dictionary = {"elem": t[0], "glifos": ["flecha"], "fijo": false, "desde": Vector2i.ZERO, "txt": txt}
	var celda: Vector2i = Vector2i.ZERO
	if t[1].contains(":"):
		var c: Variant = _casilla(t[1])
		if c == null:
			return {"err": "«%s»: casilla mal escrita" % txt}
		celda = c
	else:
		var lin: PackedStringArray = _linea_local(t[1])
		if lin.size() < 5:
			return {"err": "«%s»: la plantilla no tiene la pieza «%s»" % [txt, t[1]]}
		celda = Vector2i(lin[3].to_int(), lin[4].to_int())
	g["celda"] = celda
	var k: int = 2
	while k < t.size():
		if t[k] == "con" and k + 1 < t.size():
			# 27/11: `con ninguno` = el sello solo, sin glifos (7/12/2026: la tierra sola es la piedra que levita; el escalón de una casilla es suelo + tierra)
			g["glifos"] = [] if t[k + 1] == "ninguno" else Array(t[k + 1].split("+", false))
			k += 2
		elif t[k] == "desde" and k + 1 < t.size():
			var d: Variant = _casilla(t[k + 1])
			if d == null:
				return {"err": "«%s»: `desde` mal escrito" % txt}
			g["desde"] = d
			g["fijo"] = true
			k += 2
		elif t[k] == "sostener" and k + 1 < t.size() and t[k + 1].is_valid_float():
			g["sostener"] = t[k + 1].to_float()            # 11/12: HAZ SOSTENIDO: tras lanzar el haz en rápido se mantiene la tecla esos segundos (ver `_lanzar_sostenido`)
			k += 2
		elif t[k] == "barre" and k + 1 < t.size() and _casilla(t[k + 1]) != null:
			g["barre"] = _casilla(t[k + 1])
			k += 2
		else:
			return {"err": "«%s»: no entiendo «%s»" % [txt, t[k]]}
	return g


func _parsear_cond(t: PackedStringArray) -> Dictionary:
	var txt: String = " ".join(t)
	if t.is_empty():
		return {"err": "una condición vacía"}
	if t[0] == "cuenca":
		if t.size() < 4 or not ["bajo", "sobre", "todas_bajo", "alguna_sobre"].has(t[2]):
			return {"err": "«%s»: se escribe `cuenca <pieza> bajo|sobre|todas_bajo|alguna_sobre <u>`" % txt}
		var celdas: Array = _celdas_pieza(t[1])
		if celdas.is_empty():
			return {"err": "«%s»: la plantilla no tiene la pieza «%s»" % [txt, t[1]]}
		return {"k": "cuenca", "celdas": celdas, "op": t[2], "v": t[3].to_float(), "txt": txt}
	if t[0] == "jugador":
		# 26/11: `jugador herido` (ha perdido vida desde que empezó la prueba) | `jugador sano` (no ha perdido nada): para las trampas y el veneno.
		if t.size() < 2 or not ["herido", "sano"].has(t[1]):
			return {"err": "«%s»: se escribe `jugador herido|sano`" % txt}
		return {"k": "jugador", "estado": t[1], "txt": txt}
	if t[0] == "trampa" and (_id_pieza("trampa") == "" or (t.size() > 1 and _casilla(t[1]) != null)):        # 31/12 (MS-1069): si la plantilla tiene una pieza llamada «trampa», `trampa apagada` habla de ella
		# 8/12: `trampa x:y armada` = hay una TRAMPA de suelo (agua + suelo, fuego + suelo…) plantada y sin disparar en esa casilla (`GlifoSuelo`, caso TRAMPA, activa).
		var cel_t: Variant = _casilla(t[1]) if t.size() > 1 else null
		if cel_t == null or t.size() < 3 or t[2] != "armada":
			return {"err": "«%s»: se escribe `trampa x:y armada`" % txt}
		return {"k": "trampa", "celda": cel_t, "txt": txt}
	if t[0] == "alcanzable":
		var id: String = _id_pieza(t[1]) if t.size() > 1 else ""
		if id == "":
			return {"err": "«%s»: la plantilla no tiene esa pieza" % txt}
		return {"k": "alcanzable", "id": id, "txt": txt}
	var idp: String = _id_pieza(t[0])
	if idp == "" or _z.pieza(idp) == null:
		return {"err": "«%s»: la plantilla no tiene la pieza «%s»" % [txt, t[0]]}
	var neg: bool = t.size() > 2 and t[1] == "no"
	var estado: String = t[2] if neg else (t[1] if t.size() > 1 else "")
	var tipo: String = _z.pieza(idp).tipo
	var tabla: Dictionary = (Puzle3D.CONDICIONES.get(tipo, {}) as Dictionary)
	if not tabla.has(estado):
		return {"err": "«%s»: una pieza «%s» no tiene el estado «%s» (tiene: %s)" % [txt, tipo, estado, ", ".join(tabla.keys())]}
	return {"k": "pieza", "id": idp, "estado": estado, "neg": neg, "txt": txt}


# ---------------------------------------------------------------------------------------------------------------------
#  Hacer y mirar
# ---------------------------------------------------------------------------------------------------------------------

func _cumple(c: Dictionary) -> bool:
	match String(c["k"]):
		"cuenca":
			var celdas: Array = c["celdas"]
			var suma: float = 0.0
			var mx: float = 0.0
			for cc in celdas:
				var d: float = _prof(cc as Vector2i)
				suma += d
				mx = maxf(mx, d)
			var v: float = float(c["v"])
			match String(c["op"]):
				"bajo":
					return suma / float(celdas.size()) < v
				"sobre":
					return suma / float(celdas.size()) > v
				"todas_bajo":
					return mx < v
				_:
					return mx > v
		"jugador":
			var herido: bool = float(jugador.get("vida")) < _vida_prueba - 0.01
			return herido if String(c["estado"]) == "herido" else not herido
		"trampa":
			for s_t in lanzador.suelos_vivos():
				var gs: GlifoSuelo = s_t as GlifoSuelo
				if gs != null and gs.activo and not gs.disparada and gs.caso == GlifoSuelo.Caso.TRAMPA and gs.celda == (c["celda"] as Vector2i):
					return true
			return false
		"alcanzable":
			var nodo: Node3D = _z.nodo(String(c["id"])) as Node3D
			if nodo == null:
				return false
			var cel: Vector2i = Terreno3D.celda_de(nodo.global_position)
			var zona: Array = []
			for y in range(cel.y - 8, cel.y + 9):
				for x in range(cel.x - 8, cel.x + 9):
					zona.append(Vector2i(x, y))
			return float(_mas_cerca(nodo.global_position, zona)["d"]) <= Puzle3D.ALCANCE_COFRE
		_:
			return _z.cumple_expr([[{"tipo": "pieza", "id": c["id"], "cond": c["estado"], "neg": c["neg"]}]])


## Las casillas con agua entre dos casillas (sin contarlas).
func _agua_entre(a: Vector2i, b: Vector2i) -> Array:
	var res: Array = []
	var pasos: int = maxi(absi(b.x - a.x), absi(b.y - a.y))
	for k in range(1, pasos):
		var c: Vector2i = Vector2i(roundi(a.x + (b.x - a.x) * float(k) / pasos), roundi(a.y + (b.y - a.y) * float(k) / pasos))
		if Terreno3D.es_agua(c):
			res.append(c)
	return res


## La casilla pisable más cercana al blanco; con fuego prefiere la que no tiene agua por medio.
func _origen_auto(objetivo: Vector2i, fuego: bool) -> Vector2i:
	var cand: Array = []
	for dy in range(-RADIO_TIRO, RADIO_TIRO + 1):
		for dx in range(-RADIO_TIRO, RADIO_TIRO + 1):
			var c: Vector2i = objetivo + Vector2i(dx, dy)
			if c != objetivo and _pisa(c):
				cand.append(c)
	cand.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a - objetivo).length_squared() < Vector2(b - objetivo).length_squared())
	if cand.is_empty():
		return Vector2i(-1, -1)
	if fuego:
		for c in cand:
			if _agua_entre(c as Vector2i, objetivo).is_empty():
				return c
	return cand[0]


## Un golpe de hechizo real. Devuelve "" si salió o el motivo si no se pudo (error de diseño incluido).
func _golpear(g: Dictionary) -> String:
	var objetivo: Vector2i = g["celda"]
	var elem: String = String(g["elem"])
	var desde: Vector2i = (g["desde"] as Vector2i) if bool(g["fijo"]) else _origen_auto(objetivo, elem == "fuego")
	if desde == Vector2i(-1, -1):
		return "golpe «%s»: no hay ninguna casilla pisable a %d casillas del blanco %s desde la que lanzar" % [g["txt"], RADIO_TIRO, str(objetivo)]
	if not _pisa(desde):
		return "golpe «%s»: la casilla de tiro %s no se pisa (letra «%s», agua %.2f u, origen de la plantilla %s)" % [g["txt"], str(desde), Terreno3D.letra_de(desde), _prof(desde), str(_o)]
	if elem == "fuego":
		var medio: Array = _agua_entre(desde, objetivo)
		if not medio.is_empty():
			return "ERROR DE DISEÑO DE LA PLANTILLA en «%s»: entre la orilla de tiro %s y el blanco %s hay agua (%s) y la flecha de fuego se apaga al cruzar agua" % [g["txt"], str(desde), str(objetivo), str(medio)]
	var glifos: Array = g["glifos"]
	# 8/12/2026: el kit de pruebas no trae `posicion` (`add_sigil` rechaza un glifo inactivo y el golpe salía sin él): el comprobador da lo que pide el paso. La progresión de verdad la declara `; necesita` de la plantilla.
	# 18/12/2026: el libro del kit puede estar lleno (6 glifos) y el glifo del paso no entraba (buscar en b2_farol_ruina): el comprobador agranda el libro lo justo.
	if Repertoire.max_glifos > 0:
		Repertoire.max_glifos = maxi(Repertoire.max_glifos, Repertoire._sigils.size() + glifos.size())
	for gl in glifos:
		Repertoire.unlock_sigil(String(gl))
	var salio: bool = false
	# 27/11: sale «en el punto» lo que nace donde se apunta: la barrera, la posición y un sólido (tierra, hielo) sin flecha (escalón, bloque).
	# 18/12/2026: tierra + ᛁ horizontal (`linea_x`) es el HAZ DE PÚAS (`Hechizo.SOLIDOS_CON_HAZ`): sale de la mano, no en el punto.
	var puas: bool = elem == "tierra" and glifos.has("linea_x") and not glifos.has("barrera") and not glifos.has("suelo")
	var en_punto: bool = glifos.has("barrera") or glifos.has("posicion") or (["tierra", "hielo"].has(elem) and not glifos.has("flecha") and not puas)
	if en_punto:
		salio = await _lanzar_en_punto(elem, glifos, objetivo, desde)
	elif float(g.get("sostener", 0.0)) > 0.0:
		salio = await _lanzar_sostenido(elem, glifos, objetivo, desde, float(g["sostener"]), g.get("barre"))
	else:
		salio = lanzar_a_celda(elem, glifos, objetivo, desde)
	return "" if salio else "golpe «%s»: el hechizo no sale (desde %s al blanco %s)" % [g["txt"], str(desde), str(objetivo)]


## 11/12/2026 · HAZ SOSTENIDO (`golpe … sostener <s>`): lo mismo que hace la jugadora con la tecla de la página (mantener y soltar = lanzamiento RÁPIDO; volver a pulsar con el haz a la vista y MANTENER lo
## alarga 4 casillas/s hasta 10, 3 s como mucho: magia/lanzador_3d.gd, `_empezar_haz_sostenido`). Aquí se pasa por los mismos métodos del lanzador (sin teclado): el hechizo sale como en `lanzar_pagina_ya`
## pero marcado `haz_sostenible` (lo que pone `_soltar` en el modo rápido), se abre la ventana del sostén, se empieza a sostener y se espera `seg` s de reloj; luego se suelta. Devuelve true si salió el haz.
func _lanzar_sostenido(elem: String, glifos: Array, objetivo: Vector2i, desde: Vector2i, seg: float, barre: Variant = null) -> bool:
	var gira_antes: bool = Hechizo.HAZ_GIRA
	var puntero_antes: Callable = lanzador.puntero_externo
	if barre != null:
		Hechizo.HAZ_GIRA = true
	# Sin `barre`, el ratón se queda en el blanco: con el giro de serie, el puntero suelto de la prueba desviaba el chorro (gm_pozo_claustro).
	if Hechizo.HAZ_GIRA:
		var meta: Vector3 = Terreno3D.centro_de((objetivo if barre == null else barre) as Vector2i, 0.0)
		lanzador.puntero_externo = func() -> Vector2:
			return lanzador.camara.unproject_position(Vector3(meta.x, float(jugador.call("y_pies_actual")), meta.z))
	var salio: bool = await _sostener(elem, glifos, objetivo, desde, seg)
	Hechizo.HAZ_GIRA = gira_antes
	lanzador.puntero_externo = puntero_antes
	return salio


func _sostener(elem: String, glifos: Array, objetivo: Vector2i, desde: Vector2i, seg: float) -> bool:
	colocar_jugador(desde)
	var dir: Vector3 = Terreno3D.centro_de(objetivo, 0.0) - Terreno3D.centro_de(desde, 0.0)
	dir = Vector3(dir.x, 0.0, dir.z).normalized()
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elem)
	for gl in glifos:
		lanzador.place_sigil(String(gl))
	lanzador.cooldown_left[0] = 0.0
	var previos: Dictionary = lanzador.cambios_hechizo.duplicate()
	if not previos.has("gravedad"):
		lanzador.cambios_hechizo = previos.duplicate()
		lanzador.cambios_hechizo["gravedad"] = 0.0
	lanzador.cast_page(0)
	if not lanzador.modo_lanzar:
		lanzador.cambios_hechizo = previos
		return false
	var datos: Dictionary = lanzador._preparado
	datos["haz_sostenible"] = true
	lanzador._salir_modo(true)
	lanzador._preparado = {}
	var salio: bool = lanzador.lanzar_ahora(datos, jugador.position, dir, false)
	lanzador.cambios_hechizo = previos
	if not salio:
		return false
	# 20/12 (F5 de la tierra): con el TRAMO (tierra + suelo + flecha), «sostener» es volver a pulsar la página: la losa que te lleva. Se espera `seg` s.
	if not lanzador._losa_ventana.is_empty():
		if not lanzador.montar_losa():
			return false
		await avanzar_s(seg)
		return true
	var n: int = 0
	while lanzador._haz_sost.is_empty() and n < 120:
		await process_frame
		n += 1
	if lanzador._haz_sost.is_empty() or not lanzador._empezar_haz_sostenido():
		return false
	await avanzar_s(seg)
	lanzador._terminar_haz_sostenido("suelta")
	return true


# ---------------------------------------------------------------------------------------------------------------------
#  Resumen
# ---------------------------------------------------------------------------------------------------------------------

func _celda_tabla(r: Dictionary) -> String:
	if not bool(r["ok"]):
		return "FALLO" + ((" (%.1f s)" % float(r["t"])) if float(r["t"]) >= 0.0 else "")
	if bool(r["nunca"]):
		return "no resuelve"
	return "%.1f s" % float(r["t"]) if float(r["t"]) >= 0.0 else "ok"


func _tabla() -> void:
	print("")
	print("== RESUMEN: tiempo hasta resolver (desde el último golpe) por plantilla × solución × ancho · «no resuelve» = el golpe equivocado no resuelve, como debe ==")
	var cids: Array = []
	for r in _resultados:
		if not cids.has(r["cid"]):
			cids.append(r["cid"])
	for cid in cids:
		var anchos: Array = []
		var sols: Array = []
		for r in _resultados:
			if r["cid"] == cid:
				if not anchos.has(int(r["ancho"])):
					anchos.append(int(r["ancho"]))
				if not sols.has(r["sol"]):
					sols.append(r["sol"])
		anchos.sort()
		var cab: String = ("%s" % cid).rpad(22) + "solución".rpad(14)
		for a in anchos:
			cab += ("ancho %d" % int(a)).rpad(16)
		print(cab)
		for s in sols:
			var fila: String = "".rpad(22) + String(s).rpad(14)
			for a in anchos:
				var v: String = "-"
				for r in _resultados:
					if r["cid"] == cid and r["sol"] == s and int(r["ancho"]) == int(a):
						v = _celda_tabla(r)
				fila += v.rpad(16)
			print(fila)
	var mal: int = 0
	for r in _resultados:
		if not bool(r["ok"]):
			mal += 1
	print("%d pruebas, %d con FALLO" % [_resultados.size(), mal])
